-- Sequence planning for custom emotes.
-- PURE MODULE: no WoW API calls. Times are passed in (GetTime() values), so tests can drive them.
--
-- Hardware-event rule (CLAUDE.md): an /e line is only sent from the click or key press itself.
--   "steps": every press runs one whole step (emote and text) inside that press.
--   "chain": the press runs step 1 (emote and text); later steps are emotes only, played on a timer.
--            PerformEmote from a 1 s timer was confirmed in game out of combat (build 71139).
local _, ns = ...

local Sequence = {}
ns.Sequence = Sequence

local MODE = ns.Custom.MODE

--- Index of the step the next press will run, without changing anything.
--- state = { index = last step run, at = time of that press } (or empty).
function Sequence.PeekStep(state, def, now)
	local count = #def.steps
	if count == 0 then
		return nil
	end
	if def.mode ~= MODE.STEPS or not state.index or not state.at then
		return 1
	end
	local resetAfter = def.resetAfter or ns.Custom.DEFAULT_RESET
	if now - state.at > resetAfter then
		return 1
	end
	return state.index % count + 1
end

--- Advances a step sequence for one press and returns the step index to run.
function Sequence.NextStep(state, def, now)
	local index = Sequence.PeekStep(state, def, now)
	state.index = index
	state.at = now
	return index
end

--- Forgets the progress of a step sequence (it starts again at step 1).
function Sequence.Reset(state)
	state.index = nil
	state.at = nil
end

--- What one press does, as a list of actions run in order:
---   { step = index, delay = seconds after the previous action, token = token|nil, allowText = bool }.
--- Only the first action may send text, and it always has delay 0 (it runs inside the press).
--- stepIndex: for "steps" mode, the step chosen by NextStep.
function Sequence.Plan(def, stepIndex)
	local actions = {}
	local steps = def.steps or {}
	if def.mode == MODE.CHAIN then
		for index, step in ipairs(steps) do
			if index == 1 then
				actions[1] = { step = 1, delay = 0, token = step.token, allowText = true }
			elseif step.token then
				local delay = step.delay or ns.Custom.DEFAULT_DELAY
				delay = math.max(ns.Custom.MIN_DELAY, math.min(ns.Custom.MAX_DELAY, delay))
				actions[#actions + 1] = { step = index, delay = delay, token = step.token, allowText = false }
			end
		end
	else
		local index = def.mode == MODE.STEPS and (stepIndex or 1) or 1
		local step = steps[index]
		if step then
			actions[1] = { step = index, delay = 0, token = step.token, allowText = true }
		end
	end
	return actions
end

--- Seconds from the press to the last action of a chain (0 for other modes).
function Sequence.Duration(def)
	local total = 0
	for _, action in ipairs(Sequence.Plan(def)) do
		total = total + action.delay
	end
	return total
end
