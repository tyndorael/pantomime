-- The ONLY gateway to chat. Every token emote and every /e line goes through Performer.
-- Rules (CLAUDE.md): /e text needs a hardware event outside instances, so it must be sent synchronously
-- from a click/key handler (opts.fromHardwareEvent = true). Token emotes get our own rate limit on top of
-- the ~0.25 s server throttle.
local _, ns = ...
local L = ns.L

local Performer = {}
ns.Performer = Performer

local Result = {
	OK = "ok",
	THROTTLED = "throttled",
	RESTRICTED = "restricted",
	NEEDS_HARDWARE = "needs_hardware",
	INVALID = "invalid",
	ERROR = "error",
}
Performer.Result = Result

local EMOTE_MIN_INTERVAL = 0.3 -- seconds between token emotes
local TEXT_MIN_INTERVAL = 1.0 -- seconds between /e lines

-- Blizzard's chat edit box treats the return of C_ChatInfo.PerformEmote as "restricted" (true = not allowed),
-- while the API documentation names it "success".
-- Confirmed in game (build 71139): it returns false when the emote works, which matches "restricted".
-- What a true return looks like is not observed yet; /panto test records the raw value.
ns.PERFORM_EMOTE_RETURNS_RESTRICTED = true

local MAX_ERROR_LENGTH = 200

local lastEmoteAt = -math.huge
local lastTextAt = -math.huge
local warnedNeedsHardware = false

local function IsInInstanceNow()
	local inInstance = IsInInstance()
	return inInstance == true
end

local function RecordError(key, err)
	local debug = ns.db.debug
	debug.errors = debug.errors or {}
	debug.errors[key] = tostring(err):sub(1, MAX_ERROR_LENGTH)
end

--- Marks or clears `token` in debug.restricted (rows and tiles dim marked tokens). A refusal can depend on
--- the situation (combat, instance...), so the next success clears the mark. Fires
--- PANTOMIME_RESTRICTED_CHANGED only when the mark actually changes.
local function SetRestricted(token, isRestricted)
	local debug = ns.db.debug
	local marked = debug.restricted ~= nil and debug.restricted[token] == true
	if marked == isRestricted then
		return
	end
	if isRestricted then
		debug.restricted = debug.restricted or {}
		debug.restricted[token] = true
	else
		debug.restricted[token] = nil
	end
	ns.Events:Fire("PANTOMIME_RESTRICTED_CHANGED", token, isRestricted)
end

local function InterpretReturn(ret)
	if ret == nil then
		return false
	end
	if ns.PERFORM_EMOTE_RETURNS_RESTRICTED then
		return ret == true
	end
	return ret == false
end

--- Whether our own rate limit would let an emote (wantsEmote) and/or an /e line (wantsText) through now.
--- Lets a sequence check before it advances, so a too-fast press does not skip a step.
function Performer:IsReady(wantsEmote, wantsText)
	local now = GetTime()
	if wantsEmote and now - lastEmoteAt < EMOTE_MIN_INTERVAL then
		return false
	end
	if wantsText and now - lastTextAt < TEXT_MIN_INTERVAL then
		return false
	end
	return true
end

--- Performs a token emote ("WAVE").
--- opts.target: optional player name; nil hits the current target (unit IDs misbehave with NPCs).
--- opts.diagnostic: used only by /panto test; skips our rate limit and the usage record.
--- opts.noRecord: part of a custom emote; the Runner records the custom emote instead of the token.
--- @return string result one of Performer.Result
--- @return any raw the raw return value (or the error message)
function Performer:Emote(token, opts)
	opts = opts or {}
	if type(token) ~= "string" or token == "" then
		return Result.INVALID
	end

	local now = GetTime()
	if not opts.diagnostic and now - lastEmoteAt < EMOTE_MIN_INTERVAL then
		return Result.THROTTLED
	end
	lastEmoteAt = now

	local suppressMoveError = ns.Catalog.POSTURE_TOKENS[token] == true
	local ok, ret = pcall(C_ChatInfo.PerformEmote, token, opts.target, suppressMoveError)
	if not ok then
		RecordError(token, ret)
		return Result.ERROR, ret
	end

	ns.db.debug.lastPerformReturn = tostring(ret)
	if InterpretReturn(ret) then
		SetRestricted(token, true)
		return Result.RESTRICTED, ret
	end
	SetRestricted(token, false)

	if not opts.diagnostic and not opts.noRecord then
		ns.Usage.Record(ns.charDB, token)
		ns.Events:Fire("PANTOMIME_EMOTE_PERFORMED", token)
	end
	return Result.OK, ret
end

--- Emote(entry.token) plus a chat line when the game refuses it or it errors. For player actions.
function Performer:EmoteWithFeedback(entry, opts)
	local result, raw = self:Emote(entry.token, opts)
	if result == Result.RESTRICTED then
		ns.Print(L.EMOTE_RESTRICTED:format(entry.name))
	elseif result == Result.ERROR then
		ns.Print(L.EMOTE_FAILED:format(entry.name))
	end
	return result, raw
end

--- Sends one /e line. Outside instances the client requires a hardware event, so callers must pass
--- opts.fromHardwareEvent = true from inside the click/key handler that triggered it.
--- opts.diagnostic: /panto test only; skips the guard so the test can observe what the client does.
function Performer:Text(text, opts)
	opts = opts or {}
	text = strtrim(tostring(text or ""))
	if text == "" then
		return Result.INVALID
	end

	if not opts.fromHardwareEvent and not opts.diagnostic and not IsInInstanceNow() then
		if not warnedNeedsHardware then
			warnedNeedsHardware = true
			ns.Print(L.WARN_TEXT_NEEDS_HARDWARE)
		end
		return Result.NEEDS_HARDWARE
	end

	local now = GetTime()
	if not opts.diagnostic and now - lastTextAt < TEXT_MIN_INTERVAL then
		return Result.THROTTLED
	end
	lastTextAt = now

	local ok, err = pcall(C_ChatInfo.SendChatMessage, text, "EMOTE")
	if not ok then
		RecordError("/e", err)
		return Result.ERROR, err
	end
	return Result.OK
end
