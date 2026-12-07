local loader = require("helpers.loader")

describe("Core/Sequence.lua", function()
	local Sequence, Custom

	before_each(function()
		local ns = loader.Load({ "Core/Custom.lua", "Core/Sequence.lua" })
		Sequence, Custom = ns.Sequence, ns.Custom
	end)

	local function StepsDef()
		return {
			mode = "steps",
			resetAfter = 10,
			steps = { { token = "WAVE", text = "waves." }, { token = "BOW" }, { text = "leaves." } },
		}
	end

	describe("step sequences", function()
		it("advances one step per press and wraps around", function()
			local def, state = StepsDef(), {}
			local seen = {}
			for i = 1, 4 do
				seen[i] = Sequence.NextStep(state, def, i)
			end
			assert.are.same({ 1, 2, 3, 1 }, seen)
		end)

		it("starts over after the reset time without presses", function()
			local def, state = StepsDef(), {}
			Sequence.NextStep(state, def, 0)
			Sequence.NextStep(state, def, 5)
			assert.are.equal(3, Sequence.PeekStep(state, def, 15))
			assert.are.equal(1, Sequence.PeekStep(state, def, 15.5))
			assert.are.equal(1, Sequence.NextStep(state, def, 16))
		end)

		it("peeks without changing the state and resets on demand", function()
			local def, state = StepsDef(), {}
			Sequence.NextStep(state, def, 0)
			assert.are.equal(2, Sequence.PeekStep(state, def, 1))
			assert.are.equal(2, Sequence.PeekStep(state, def, 1))
			Sequence.Reset(state)
			assert.are.equal(1, Sequence.PeekStep(state, def, 1))
		end)

		it("plans only the chosen step, with its text allowed", function()
			local actions = Sequence.Plan(StepsDef(), 3)
			assert.are.same({ { step = 3, delay = 0, allowText = true } }, actions)
		end)

		it("returns nothing for an emote without steps", function()
			assert.is_nil(Sequence.PeekStep({}, { mode = "steps", steps = {} }, 0))
			assert.are.same({}, Sequence.Plan({ mode = "steps", steps = {} }, 1))
		end)
	end)

	describe("single emotes", function()
		it("always run step 1", function()
			local def = { mode = "single", steps = { { token = "WAVE", text = "hi" } } }
			local state = {}
			assert.are.equal(1, Sequence.NextStep(state, def, 0))
			assert.are.equal(1, Sequence.NextStep(state, def, 1))
			assert.are.same({ { step = 1, delay = 0, token = "WAVE", allowText = true } }, Sequence.Plan(def))
		end)
	end)

	describe("animation chains", function()
		local function ChainDef()
			return {
				mode = "chain",
				steps = {
					{ token = "WAVE", text = "waves." },
					{ token = "BOW", delay = 3 },
					{ text = "only text: never sent", delay = 2 },
					{ token = "SIT", delay = 0.1 },
					{ token = "DANCE" },
				},
			}
		end

		it("runs step 1 at once with text, then later emotes without text", function()
			local actions = Sequence.Plan(ChainDef())
			assert.are.same({
				{ step = 1, delay = 0, token = "WAVE", allowText = true },
				{ step = 2, delay = 3, token = "BOW", allowText = false },
				{ step = 4, delay = Custom.MIN_DELAY, token = "SIT", allowText = false },
				{ step = 5, delay = Custom.DEFAULT_DELAY, token = "DANCE", allowText = false },
			}, actions)
		end)

		it("adds up the duration", function()
			assert.are.equal(3 + Custom.MIN_DELAY + Custom.DEFAULT_DELAY, Sequence.Duration(ChainDef()))
			assert.are.equal(0, Sequence.Duration({ mode = "single", steps = { { token = "WAVE" } } }))
		end)

		it("is not affected by the step-sequence state", function()
			local def, state = ChainDef(), {}
			assert.are.equal(1, Sequence.NextStep(state, def, 0))
			assert.are.equal(1, Sequence.NextStep(state, def, 1))
		end)
	end)
end)
