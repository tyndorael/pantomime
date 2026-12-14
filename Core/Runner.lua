-- Runs what the player picked: a game emote or a custom emote (single, step sequence or animation chain).
-- Also resolves the keys stored in favorites, wheels and recents: a token ("WAVE") or "custom:<id>".
-- Every chat action still goes through Performer. The only timer here plays the EMOTES of a chain;
-- text is only ever sent from inside the click or key press (opts.fromHardwareEvent).
local _, ns = ...
local L = ns.L
local Custom = ns.Custom
local Sequence = ns.Sequence

local Runner = {}
ns.Runner = Runner

local customList, customByKey = {}, {}
local stepStates = {} -- custom id -> { index, at } for step sequences (not saved)
local lastLines = {} -- "<custom id>:<step>" -> random line sent last, so it is not repeated (not saved)
local playing -- the running chain: { key, entry, index, total, serial, aim }
local serial = 0

-- Lookup ----------------------------------------------------------------------------------------------

--- Rebuilds the custom emote entries from PantomimeDB.custom. Call after any change to the store.
function Runner:RebuildCustom()
	if not ns.db then
		return
	end
	customList, customByKey = Custom.BuildEntries(Custom.GetStore(ns.db), ns.catalog)
	ns.Events:Fire("PANTOMIME_CUSTOM_CHANGED")
end

function Runner:GetCustomList()
	return customList
end

--- Entry for a stored key: a catalog entry for a token, a custom entry for "custom:<id>". nil if unknown.
function Runner:Get(key)
	if type(key) ~= "string" then
		return nil
	end
	if Custom.IsKey(key) then
		return customByKey[key]
	end
	return ns.catalog and ns.catalog.byToken[key] or nil
end

--- Entries for a list of keys, skipping unknown ones.
function Runner:ForKeys(keys)
	local entries = {}
	for _, key in ipairs(keys or {}) do
		local entry = self:Get(key)
		if entry then
			entries[#entries + 1] = entry
		end
	end
	return entries
end

--- Validation options for Custom.Normalize and Share.Parse, from the live catalog and category list.
function Runner:ValidationOptions()
	local categories = {}
	for _, category in ipairs(ns.Data.CATEGORY_ORDER) do
		categories[category] = true
	end
	local icons = {}
	for _, icon in ipairs(ns.Data.ICON_ORDER) do
		icons[icon] = true
	end
	local wheelSizes = {}
	for _, size in ipairs(ns.Wheels.SIZES) do
		wheelSizes[size] = true
	end
	return {
		isToken = function(token)
			return ns.catalog ~= nil and ns.catalog.byToken[token] ~= nil
		end,
		categories = categories,
		icons = icons,
		wheelSizes = wheelSizes,
	}
end

--- `value`, or nil when it is a secret value (Midnight restrictions): secrets cannot even be tested.
local function Plain(value)
	if issecretvalue and issecretvalue(value) then
		return nil
	end
	return value
end

--- Names for %t, %n and %f. A secret or missing target name counts as "no target".
--- aim (from Runner:MouseoverPlayer) replaces the current target.
function Runner:TextContext(aim)
	local target
	if aim then
		target = aim.name
	elseif Plain(UnitExists("target")) then
		local name = Plain(UnitName("target"))
		if type(name) == "string" and name ~= "" then
			target = name
		end
	end
	return { target = target, player = UnitName("player") }
end

--- The player under the mouse when a shortcut or wheel key is pressed: { name, fullName = "Name-Realm" for
--- other realms }, or nil when the option is off, the mouse is not on another player or a value is secret.
--- C_ChatInfo.PerformEmote takes a player name like a typed "/wave Name" (Blizzard's chat edit box passes the
--- typed text). TODO(verify): names from another realm ("Name-Realm") in game.
function Runner:MouseoverPlayer()
	if not ns.db.settings.mouseoverTarget then
		return nil
	end
	if not Plain(UnitExists("mouseover")) or not Plain(UnitIsPlayer("mouseover")) then
		return nil
	end
	if Plain(UnitIsUnit("mouseover", "player")) ~= false then
		return nil -- yourself, or unknown
	end
	local name, realm = UnitName("mouseover")
	name, realm = Plain(name), Plain(realm)
	if type(name) ~= "string" or name == "" then
		return nil
	end
	local fullName = name
	if type(realm) == "string" and realm ~= "" then
		fullName = name .. "-" .. realm
	end
	return { name = name, fullName = fullName }
end

--- Glyph name for any entry: a custom emote's own glyph, else the token's or its category's.
function Runner:IconFor(entry)
	return entry.icon or ns.Data.IconFor(entry.token, entry.category)
end

-- Progress --------------------------------------------------------------------------------------------

local function StepState(id)
	local state = stepStates[id]
	if not state then
		state = {}
		stepStates[id] = state
	end
	return state
end

--- Step the next press of a step sequence runs (for "step 2/4" labels), or nil for other emotes.
function Runner:PeekStep(entry)
	if entry.kind ~= "custom" or entry.mode ~= Custom.MODE.STEPS then
		return nil
	end
	return Sequence.PeekStep(StepState(entry.id), entry.def, GetTime())
end

--- The chain being played, or nil: { key, entry, index, total }.
function Runner:GetPlaying()
	return playing
end

function Runner:IsPlaying(key)
	return playing ~= nil and (key == nil or playing.key == key)
end

--- Stops a running chain. Returns true when one was running.
function Runner:Stop()
	if not playing then
		return false
	end
	playing = nil
	serial = serial + 1 -- pending timer callbacks see a stale serial and do nothing
	ns.Events:Fire("PANTOMIME_SEQUENCE_CHANGED")
	return true
end

-- Performing ------------------------------------------------------------------------------------------

local Result = ns.Performer.Result

--- Feedback for one emote of a custom emote. Returns true when it went through.
local function PerformToken(token, entry, aim)
	local result = ns.Performer:Emote(token, { noRecord = true, target = aim and aim.fullName })
	if result == Result.RESTRICTED then
		local emote = ns.catalog and ns.catalog.byToken[token]
		ns.Print(L.EMOTE_RESTRICTED:format(emote and emote.name or token))
	elseif result == Result.BLOCKED then
		local emote = ns.catalog and ns.catalog.byToken[token]
		ns.Performer:WarnBlocked(emote and emote.command)
	elseif result == Result.ERROR then
		ns.Print(L.CUSTOM_STEP_FAILED:format(entry.name))
	end
	return result == Result.OK, result
end

--- The /e line of a step for this press: one of its lines at random, not the one sent last time.
local function StepText(entry, stepIndex, step, aim)
	local memoryKey = entry.id .. ":" .. stepIndex
	local line = Custom.PickLine(#Custom.TextLines(step), lastLines[memoryKey])
	lastLines[memoryKey] = line
	return Custom.ResolveText(step, Runner:TextContext(aim), line)
end

--- Runs one planned action. Text only when the action allows it (first action, inside the press).
--- aim: the player under the mouse (Runner:MouseoverPlayer), or nil for the current target.
local function RunAction(entry, action, fromHardwareEvent, aim)
	local step = entry.def.steps[action.step]
	local anyOk = false
	if action.allowText and step then
		local text = StepText(entry, action.step, step, aim)
		if text then
			local result = ns.Performer:Text(text, { fromHardwareEvent = fromHardwareEvent })
			anyOk = result == Result.OK
		end
	end
	if action.token then
		local ok, result = PerformToken(action.token, entry, aim)
		anyOk = anyOk or ok
		if result == Result.RESTRICTED or result == Result.BLOCKED or result == Result.ERROR then
			return anyOk, true
		end
	end
	return anyOk, false
end

local function NeedsText(entry, action)
	local step = entry.def.steps[action.step]
	return action.allowText and step ~= nil and step.text ~= nil
end

local function Record(entry)
	ns.Usage.Record(ns.charDB, entry.key)
	ns.Events:Fire("PANTOMIME_EMOTE_PERFORMED", entry.key)
end

--- Plays the timed part of a chain: action i runs `delay` seconds after action i - 1.
local function ScheduleNext(actions, index, mySerial)
	local action = actions[index]
	if not action then
		Runner:Stop()
		return
	end
	C_Timer.After(action.delay, function()
		if serial ~= mySerial or not playing then
			return
		end
		playing.index = index
		ns.Events:Fire("PANTOMIME_SEQUENCE_CHANGED")
		local _, failed = RunAction(playing.entry, action, false, playing.aim)
		if failed then
			-- TODO(verify): emotes from a timer in combat and in instances. Stop at the first refusal.
			ns.Print(L.SEQUENCE_STOPPED:format(playing.entry.name))
			Runner:Stop()
			return
		end
		ScheduleNext(actions, index + 1, mySerial)
	end)
end

local function PerformCustom(entry, opts)
	local def = entry.def
	if def.mode == Custom.MODE.CHAIN and Runner:IsPlaying(entry.key) then
		-- Pressing a playing chain again stops it.
		Runner:Stop()
		return Result.OK
	end
	Runner:Stop()

	local now = GetTime()
	local state = StepState(entry.id)
	local stepIndex = Sequence.PeekStep(state, def, now)
	if not stepIndex then
		return Result.INVALID
	end
	local actions = Sequence.Plan(def, stepIndex)
	local first = actions[1]
	if not first then
		return Result.INVALID
	end
	if not ns.Performer:IsReady(first.token ~= nil, NeedsText(entry, first)) then
		return Result.THROTTLED -- too fast: keep the step for the next press
	end
	Sequence.NextStep(state, def, now)

	local ok, failed = RunAction(entry, first, opts.fromHardwareEvent, opts.aim)
	if ok then
		Record(entry)
	end
	if def.mode == Custom.MODE.CHAIN and #actions > 1 and not failed then
		serial = serial + 1
		playing = { key = entry.key, entry = entry, index = 1, total = #actions, serial = serial, aim = opts.aim }
		ns.Events:Fire("PANTOMIME_SEQUENCE_CHANGED")
		ScheduleNext(actions, 2, serial)
	elseif def.mode == Custom.MODE.STEPS then
		ns.Events:Fire("PANTOMIME_SEQUENCE_CHANGED")
	end
	return ok and Result.OK or (failed and Result.ERROR or Result.INVALID)
end

--- Performs an entry from a click or key press. opts.fromHardwareEvent must be true when called from one.
--- opts.aim (Runner:MouseoverPlayer) aims the emotes and %t at that player instead of the current target.
--- Any new emote stops a running chain first.
function Runner:Perform(entry, opts)
	opts = opts or {}
	if not entry then
		return Result.INVALID
	end
	if entry.kind == "custom" then
		return PerformCustom(entry, opts)
	end
	self:Stop()
	return ns.Performer:EmoteWithFeedback(entry, {
		fromHardwareEvent = opts.fromHardwareEvent,
		target = opts.aim and opts.aim.fullName,
	})
end

-- Lifecycle -------------------------------------------------------------------------------------------

ns.Events:On("PANTOMIME_READY", function()
	Runner:RebuildCustom()
end)

-- Logging out or reloading ends the chain; leaving the world (loading screens) as well.
ns.Events:On("PLAYER_LEAVING_WORLD", function()
	Runner:Stop()
end)
