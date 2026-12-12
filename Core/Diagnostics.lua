-- /panto debug (environment report) and /panto test (what the client really allows).
-- Results are printed and stored in PantomimeDB.debug so the user can paste them back.
local addonName, ns = ...
local L = ns.L

local Diagnostics = {}
ns.Diagnostics = Diagnostics

local TEST_TOKEN = "WAVE"
local ECHO_WINDOW = 3 -- seconds to wait for the chat echo of a test case
local CASE_DELAY = 1 -- seconds for the "timer" cases
local TEST_ALL_INTERVAL = 1 -- seconds between emotes in "test all"
local MAX_STORED_RESULTS = 30
local MAX_LISTED_TOKENS = 25
local MAX_ECHO_SAMPLES = 8

-- Not useful to replay in "test all" (needs a special mount).
local TEST_ALL_SKIP = { MOUNTSPECIAL = true }

local CASES = {
	EMOTE_CLICK = { kind = "emote", delayed = false, label = "TEST_CASE_EMOTE_CLICK" },
	EMOTE_TIMER = { kind = "emote", delayed = true, label = "TEST_CASE_EMOTE_TIMER" },
	TEXT_CLICK = { kind = "text", delayed = false, label = "TEST_CASE_TEXT_CLICK" },
	TEXT_TIMER = { kind = "text", delayed = true, label = "TEST_CASE_TEXT_TIMER" },
}
Diagnostics.CASES = CASES

local pending -- the single test case waiting for its echo
local pendingSerial = 0
local testAll -- the running "test all" pass
local eventsRegistered = false
local listenUntil = 0 -- GetTime() until which late chat echoes are still recorded

local function Yes(value)
	return value and L.YES or L.NO
end

local function Context()
	local inInstance, instanceType = IsInInstance()
	return {
		combat = InCombatLockdown() == true,
		instance = inInstance and instanceType or "none",
	}
end

--- Printable copy of a chat payload value. Payloads are secret values during chat messaging lockdown.
local function Inspect(value)
	if issecretvalue and issecretvalue(value) then
		return "<secret>"
	end
	return tostring(value)
end

--- Whether a chat event comes from the player: GUID first (payload arg 12), then the name.
--- Returns nil when the payload cannot be compared (secret values); callers accept the echo then.
local function SenderMatches(playerName, guid)
	if issecretvalue and (issecretvalue(playerName) or issecretvalue(guid)) then
		return nil
	end
	local ok, same = pcall(function()
		if type(guid) == "string" and guid ~= "" and guid == UnitGUID("player") then
			return true
		end
		return Ambiguate(playerName, "none") == UnitName("player")
	end)
	if not ok then
		return nil
	end
	return same
end

--- Who the player is, as the echo check sees it (stored with each test result).
local function SelfInfo()
	return {
		name = Inspect(UnitName("player")),
		guid = Inspect(UnitGUID("player")),
		chatLockdown = C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() or nil,
	}
end

local function ListTokens(tokens)
	if #tokens == 0 then
		return "-"
	end
	local shown = {}
	for i = 1, math.min(#tokens, MAX_LISTED_TOKENS) do
		shown[i] = tokens[i]
	end
	local text = table.concat(shown, ", ")
	if #tokens > MAX_LISTED_TOKENS then
		text = text .. " " .. L.AND_MORE:format(#tokens - MAX_LISTED_TOKENS)
	end
	return text
end

-- /panto debug ---------------------------------------------------------------------------------------

function Diagnostics:CollectInfo()
	local version, build, buildDate, interface = GetBuildInfo()
	local catalog = ns.catalog
	local uncategorized, withoutData, retailOnly = {}, {}, {}
	if catalog then
		for _, entry in ipairs(catalog.list) do
			if entry.category == ns.Catalog.DEFAULT_CATEGORY then
				uncategorized[#uncategorized + 1] = entry.token
			end
			if not entry.inData then
				withoutData[#withoutData + 1] = entry.token
			elseif entry.retailOnly then
				retailOnly[#retailOnly + 1] = entry.token
			end
		end
		table.sort(uncategorized)
		table.sort(withoutData)
		table.sort(retailOnly)
	end

	local info = {
		date = date("%Y-%m-%d %H:%M:%S"),
		version = version,
		build = build,
		buildDate = buildDate,
		interface = interface,
		projectID = WOW_PROJECT_ID,
		maxEmoteIndex = MAXEMOTEINDEX,
		tokenCount = catalog and catalog.tokenCount or 0,
		commandCount = catalog and catalog.commandCount or 0,
		tokensWithoutCommands = catalog and catalog.tokensWithoutCommands or {},
		uncategorized = uncategorized,
		withoutData = withoutData, -- tokens Data/EmoteFlags.lua does not know (regenerate it)
		retailOnly = retailOnly, -- tokens missing from the Forever DB2 tables: hidden, the server ignores them
		flagsBuild = ns.Data.EMOTE_FLAGS_SOURCE and ns.Data.EMOTE_FLAGS_SOURCE.build,
		api = {
			PerformEmote = type(C_ChatInfo) == "table" and type(C_ChatInfo.PerformEmote) == "function",
			SendChatMessage = type(C_ChatInfo) == "table" and type(C_ChatInfo.SendChatMessage) == "function",
			EmoteList = type(EmoteList) == "table",
			TextEmoteSpeechList = type(TextEmoteSpeechList) == "table",
			hash_EmoteTokenList = type(hash_EmoteTokenList) == "table",
			DoEmote = type(DoEmote) == "function",
		},
	}
	ns.db.debug.info = info
	return info
end

function Diagnostics:PrintDebug()
	local info = self:CollectInfo()
	ns.Print(L.DEBUG_HEADER)
	ns.Print(L.DEBUG_BUILD:format(tostring(info.version), tostring(info.build), tostring(info.interface)))
	ns.Print(L.DEBUG_PROJECT:format(tostring(info.projectID), tostring(info.maxEmoteIndex)))
	ns.Print(L.DEBUG_COUNTS:format(info.tokenCount, info.commandCount))
	ns.Print(L.DEBUG_NO_COMMANDS:format(ListTokens(info.tokensWithoutCommands)))
	ns.Print(L.DEBUG_UNCATEGORIZED:format(#info.uncategorized, ListTokens(info.uncategorized)))
	ns.Print(L.DEBUG_FLAGS:format(tostring(info.flagsBuild), #info.withoutData, ListTokens(info.withoutData)))
	ns.Print(L.DEBUG_RETAIL_ONLY:format(#info.retailOnly, ListTokens(info.retailOnly)))
	local api = info.api
	ns.Print(
		L.DEBUG_API:format(
			Yes(api.PerformEmote),
			Yes(api.SendChatMessage),
			Yes(api.EmoteList),
			Yes(api.TextEmoteSpeechList),
			Yes(api.hash_EmoteTokenList),
			Yes(api.DoEmote)
		)
	)
	ns.Print(L.DEBUG_LAST_RETURN:format(tostring(ns.db.debug.lastPerformReturn)))
	ns.Print(L.DEBUG_MINIMAP:format(ns.MinimapButton:GetMode()))
	ns.Print(L.DEBUG_SAVED)
end

-- /panto test: single cases ---------------------------------------------------------------------------

local function StoreResult(record)
	local debug = ns.db.debug
	debug.tests = debug.tests or {}
	table.insert(debug.tests, record)
	while #debug.tests > MAX_STORED_RESULTS do
		table.remove(debug.tests, 1)
	end
end

local function FinishPending(outcome, detail)
	if not pending then
		return
	end
	local record = pending.record
	pending = nil
	record.outcome = outcome
	record.detail = detail and tostring(detail) or nil
	StoreResult(record)

	local line = L.TEST_RESULT_LINE:format(
		L[CASES[record.case].label],
		L["TEST_OUTCOME_" .. outcome:upper()],
		Yes(record.context.combat),
		record.context.instance,
		tostring(record.ret)
	)
	if record.detail then
		line = line .. " - " .. record.detail
	end
	ns.Print(line)
	ns.Events:Fire("PANTOMIME_TEST_RESULT", record, line)
end

local function ExecuteCase(caseId)
	local case = CASES[caseId]
	pendingSerial = pendingSerial + 1
	local serial = pendingSerial
	local record = {
		case = caseId,
		context = Context(),
		date = date("%Y-%m-%d %H:%M:%S"),
		self = SelfInfo(),
		echoes = {},
	}
	pending = { kind = case.kind, record = record, serial = serial }
	listenUntil = GetTime() + ECHO_WINDOW * 3

	local result, ret
	if case.kind == "emote" then
		result, ret = ns.Performer:Emote(TEST_TOKEN, { diagnostic = true })
	else
		result, ret = ns.Performer:Text(L.TEST_TEXT_LINE, { diagnostic = true, fromHardwareEvent = not case.delayed })
	end
	record.result = result
	record.ret = ret

	if result == ns.Performer.Result.ERROR then
		FinishPending("error", ret)
		return
	end
	C_Timer.After(ECHO_WINDOW, function()
		if pending and pending.serial == serial then
			local seen = #pending.record.echoes
			FinishPending("no_echo", seen > 0 and L.TEST_ECHO_MISMATCH:format(seen) or nil)
		end
	end)
end

--- Keeps a raw copy of every emote chat event seen while a test runs, matched or not, so a failed
--- echo check can be diagnosed from the SavedVariables file.
local function RecordEcho(event, playerName, guid, match)
	local sample = {
		event = event,
		sender = Inspect(playerName),
		guid = Inspect(guid),
		match = tostring(match),
		late = pending == nil and testAll == nil,
		time = GetTime(),
	}
	if pending then
		local echoes = pending.record.echoes
		if #echoes < MAX_ECHO_SAMPLES then
			echoes[#echoes + 1] = sample
		end
	end
	local recent = ns.db.debug.recentEchoes or {}
	ns.db.debug.recentEchoes = recent
	table.insert(recent, sample)
	while #recent > MAX_ECHO_SAMPLES do
		table.remove(recent, 1)
	end
end

local function OnTextEmote(...)
	if not pending and not testAll and GetTime() > listenUntil then
		return
	end
	local _, playerName = ...
	local guid = select(12, ...)
	local match = SenderMatches(playerName, guid)
	RecordEcho("CHAT_MSG_TEXT_EMOTE", playerName, guid, match)
	if match == false then
		return
	end
	if pending and pending.kind == "emote" then
		FinishPending("success")
	end
	if testAll and testAll.current then
		testAll.echoed = true
	end
end

local function OnEmote(...)
	if not pending and not testAll and GetTime() > listenUntil then
		return
	end
	local _, playerName = ...
	local guid = select(12, ...)
	local match = SenderMatches(playerName, guid)
	RecordEcho("CHAT_MSG_EMOTE", playerName, guid, match)
	if match ~= false and pending and pending.kind == "text" then
		FinishPending("success")
	end
end

local function OnActionBlocked(taintedAddon, functionName)
	if pending and taintedAddon == addonName then
		FinishPending("blocked", functionName)
	end
end

local function EnsureEvents()
	if eventsRegistered then
		return
	end
	eventsRegistered = true
	ns.Events:On("CHAT_MSG_TEXT_EMOTE", OnTextEmote)
	ns.Events:On("CHAT_MSG_EMOTE", OnEmote)
	ns.Events:On("ADDON_ACTION_BLOCKED", OnActionBlocked)
	ns.Events:On("ADDON_ACTION_FORBIDDEN", OnActionBlocked)
end

--- Runs one test case. Must be called from the click handler so "click" cases carry a hardware event.
function Diagnostics:RunCase(caseId)
	if not CASES[caseId] then
		return
	end
	EnsureEvents()
	if pending then
		FinishPending("superseded")
	end
	if CASES[caseId].delayed then
		C_Timer.After(CASE_DELAY, function()
			ExecuteCase(caseId)
		end)
	else
		ExecuteCase(caseId)
	end
end

-- /panto test: "test all" ----------------------------------------------------------------------------

local function FinishTestAll(stopped)
	local run = testAll
	testAll = nil
	if not run then
		return
	end
	local summary = {
		date = date("%Y-%m-%d %H:%M:%S"),
		context = run.context,
		total = #run.queue,
		tested = run.tested,
		ok = run.ok,
		noEcho = run.noEcho,
		restricted = run.restricted,
		errors = run.errors,
		stopped = stopped == true,
	}
	ns.db.debug.testAll = summary
	ns.Print(L.TEST_ALL_SUMMARY:format(summary.tested, summary.total, summary.ok, #summary.noEcho, #summary.errors))
	ns.Print(L.TEST_ALL_NO_ECHO:format(ListTokens(summary.noEcho)))
	if #summary.restricted > 0 then
		ns.Print(L.TEST_ALL_RESTRICTED:format(ListTokens(summary.restricted)))
	end
	if #summary.errors > 0 then
		ns.Print(L.TEST_ALL_ERRORS:format(ListTokens(summary.errors)))
	end
	ns.Events:Fire("PANTOMIME_TEST_ALL_DONE", summary)
end

local function CloseCurrent(run)
	if not run.current then
		return
	end
	if run.echoed then
		run.ok = run.ok + 1
	else
		run.noEcho[#run.noEcho + 1] = run.current
	end
	run.current = nil
end

local function StepTestAll(run)
	if testAll ~= run then
		return -- stopped or replaced
	end
	CloseCurrent(run)
	run.index = run.index + 1
	local entry = run.queue[run.index]
	if not entry then
		FinishTestAll(false)
		return
	end

	run.tested = run.index
	run.current = entry.token
	run.echoed = false
	local result = ns.Performer:Emote(entry.token, { diagnostic = true })
	if result == ns.Performer.Result.ERROR then
		run.errors[#run.errors + 1] = entry.token
		run.current = nil
	elseif result == ns.Performer.Result.RESTRICTED then
		run.restricted[#run.restricted + 1] = entry.token
	end
	ns.Events:Fire("PANTOMIME_TEST_ALL_PROGRESS", run.index, #run.queue)

	C_Timer.After(TEST_ALL_INTERVAL, function()
		StepTestAll(run)
	end)
end

function Diagnostics:IsTestAllRunning()
	return testAll ~= nil
end

function Diagnostics:StartTestAll()
	if testAll or not ns.catalog then
		return
	end
	EnsureEvents()
	local queue = ns.Catalog.Filter(ns.catalog, function(entry)
		return not entry.posture and not TEST_ALL_SKIP[entry.token]
	end)
	testAll = {
		queue = queue,
		index = 0,
		tested = 0,
		ok = 0,
		noEcho = {},
		restricted = {},
		errors = {},
		context = Context(),
	}
	ns.Print(L.TEST_ALL_STARTED:format(#queue, math.ceil(#queue * TEST_ALL_INTERVAL / 60)))
	-- The first emote goes out from the click itself; the rest come from timers.
	StepTestAll(testAll)
end

--- Stops "test all". Returns true when something was running.
function Diagnostics:Stop()
	if not testAll then
		return false
	end
	CloseCurrent(testAll)
	FinishTestAll(true)
	return true
end
