-- Custom emote editor: a drawer docked beside the panel, like the wheel editor.
-- Name, category and type on top; then one step at a time (step pills for sequences): its game emote
-- (picked by clicking an emote in the panel list), its /e text (up to Custom.MAX_LINES lines, one picked at
-- random per use) and the text used when there is no target.
-- A live preview shows the final lines; amber notes explain what the game would not allow.
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local COLOR = Theme.COLOR
local Custom = ns.Custom

local Editor = {}
ns.Editor = Editor

local WIDTH, HEIGHT = 320, 626
local PAD = 14
local PILL_SIZE = 22
local PILL_GAP = 4
local LINE_SIZE = 18 -- chips of the random /e lines
local LINE_GAP = 4
local CATEGORY_WIDTH = 112
local ICON_BUTTON_SIZE = 30

local MODE_INDEX = { single = 1, steps = 2, chain = 3 }

local frame
local state = {
	draft = nil, -- the emote being edited (plain table, saved through Custom.Normalize)
	step = 1, -- step being edited
	line = 1, -- /e line of that step being edited (1 = text, 2+ = random variants)
}

local function NewDraft()
	return {
		name = "",
		category = Custom.DEFAULT_CATEGORY,
		mode = Custom.MODE.SINGLE,
		resetAfter = Custom.DEFAULT_RESET,
		steps = { {} },
	}
end

local function CopyDraft(def)
	local draft = ns.DeepCopy(def)
	draft.steps = draft.steps or {}
	if #draft.steps == 0 then
		draft.steps[1] = {}
	end
	return draft
end

local function CurrentStep()
	return state.draft.steps[state.step]
end

local function IsSequence()
	return state.draft.mode ~= Custom.MODE.SINGLE
end

--- The /e lines of a step while editing: text, then its variants. Empty lines are kept so their chips stay
--- until saving (Custom.Normalize drops them).
local function DraftLines(step)
	local lines = { step.text or "" }
	for _, line in ipairs(step.variants or {}) do
		lines[#lines + 1] = line
	end
	return lines
end

local function StoreLines(step, lines)
	step.text = lines[1] ~= "" and lines[1] or nil
	local variants = {}
	for index = 2, #lines do
		variants[index - 1] = lines[index]
	end
	step.variants = #variants > 0 and variants or nil
end

--- The line being edited as a one-line step, for the preview.
local function PreviewStep()
	local step = CurrentStep()
	local line = DraftLines(step)[state.line] or ""
	return { text = line ~= "" and line or nil, altText = step.altText }
end

-- Refresh ---------------------------------------------------------------------------------------------

local function PaintPills()
	local count = #state.draft.steps
	local shown = IsSequence()
	for index, pill in ipairs(frame.Pills) do
		if shown and index <= count then
			local active = index == state.step
			local step = state.draft.steps[index]
			local filled = step.token ~= nil or step.text ~= nil or step.variants ~= nil
			Theme.SetColor(pill.Fill, active and COLOR.accent or COLOR.ground)
			Theme.SetColor(pill.Border, active and COLOR.accent or COLOR.line)
			Theme.SetTextColor(pill.Label, active and COLOR.ground or (filled and COLOR.text or COLOR.muted))
			pill:Show()
		else
			pill:Hide()
		end
	end
	local add = frame.AddStep
	add:SetShown(shown and count < Custom.MAX_STEPS)
	add:ClearAllPoints()
	add:SetPoint("LEFT", frame.Pills[1], "LEFT", count * (PILL_SIZE + PILL_GAP), 0)
end

local function EmoteFor(token)
	return token and ns.catalog and ns.catalog.byToken[token]
end

local function PaintPicker()
	local picker = frame.Picker
	local emote = EmoteFor(CurrentStep().token)
	if emote then
		picker.Name:SetText(emote.name)
		Theme.SetTextColor(picker.Name, COLOR.text)
		picker.Command:SetText(emote.command)
	else
		picker.Name:SetText(L.EDITOR_PICK_EMOTE)
		Theme.SetTextColor(picker.Name, COLOR.muted)
		picker.Command:SetText("")
	end
end

local function PaintStepper()
	local stepper = frame.Stepper
	local draft = state.draft
	if draft.mode == Custom.MODE.CHAIN and state.step > 1 then
		local step = CurrentStep()
		step.delay = step.delay or ns.db.settings.chainDelay or Custom.DEFAULT_DELAY
		stepper.Label:SetText(L.EDITOR_DELAY)
		stepper.Value:SetText(L.EDITOR_SECONDS:format(step.delay))
		stepper:Show()
	elseif draft.mode == Custom.MODE.STEPS then
		stepper.Label:SetText(L.EDITOR_RESET)
		stepper.Value:SetText(L.EDITOR_SECONDS:format(draft.resetAfter or Custom.DEFAULT_RESET))
		stepper:Show()
	else
		stepper:Hide()
	end
end

local function PreviewLine(prefix, step, ctx, player)
	local text = Custom.ResolveText(step, ctx)
	return prefix .. (text and (player .. " " .. text) or L.EDITOR_PREVIEW_NO_TEXT)
end

--- Chips of the random lines: one per line of the current step, plus "+" while there is room.
local function PaintLines()
	local lines = DraftLines(CurrentStep())
	for index, chip in ipairs(frame.Lines) do
		if index <= #lines then
			local active = index == state.line
			Theme.SetColor(chip.Fill, active and COLOR.accent or COLOR.ground)
			Theme.SetColor(chip.Border, active and COLOR.accent or COLOR.line)
			local filled = lines[index] ~= ""
			Theme.SetTextColor(chip.Label, active and COLOR.ground or (filled and COLOR.text or COLOR.muted))
			chip:Show()
		else
			chip:Hide()
		end
	end
	local add = frame.AddLine
	add:SetShown(#lines < Custom.MAX_LINES)
	add:ClearAllPoints()
	add:SetPoint("LEFT", frame.Lines[1], "LEFT", #lines * (LINE_SIZE + LINE_GAP), 0)
end

local function PaintPreview()
	local step = PreviewStep()
	local ctx = ns.Runner:TextContext()
	local player = ctx.player or ""
	local lines = {}
	if step.text then
		local withTarget = { player = player, target = ctx.target or L.EDITOR_SAMPLE_TARGET }
		lines[#lines + 1] = PreviewLine(L.EDITOR_PREVIEW_TARGET, step, withTarget, player)
		if Custom.UsesTarget(step.text) then
			lines[#lines + 1] = PreviewLine(L.EDITOR_PREVIEW_ALONE, step, { player = player }, player)
		end
	else
		lines[#lines + 1] = L.EDITOR_PREVIEW_EMPTY
	end
	frame.Preview:SetText(table.concat(lines, "\n"))

	local notes = {}
	for _, warning in ipairs(Custom.Warnings(state.draft)) do
		if warning.step == state.step then
			notes[#notes + 1] = L["EDITOR_WARNING_" .. warning.code]
		end
	end
	if state.error then
		table.insert(notes, 1, state.error)
	end
	frame.Notes:SetText(table.concat(notes, "\n"))
end

local function Refresh()
	if not frame or not state.draft then
		return
	end
	local draft = state.draft
	state.step = math.max(1, math.min(state.step, #draft.steps))
	if not IsSequence() then
		state.step = 1
	end

	frame.Title:SetText(draft.id and L.EDITOR_TITLE_EDIT or L.EDITOR_TITLE_NEW)
	frame.Category.Label:SetText(L["CATEGORY_" .. draft.category] or draft.category)
	-- Own glyph in full text color; the automatic one (the category's) in muted.
	local glyph = draft.icon or ns.Data.IconFor(nil, draft.category)
	frame.IconButton.Glyph:SetTexture(Theme.TexturePath("Glyph" .. glyph))
	Theme.SetColor(frame.IconButton.Glyph, draft.icon and COLOR.text or COLOR.muted)
	frame.ModeTabs:SetSelected(MODE_INDEX[draft.mode])
	frame.ModeHelp:SetText(L["EDITOR_MODE_HELP_" .. draft.mode:upper()])

	PaintPills()
	if IsSequence() then
		frame.StepTitle:SetText(L.EDITOR_STEP_N:format(state.step, #draft.steps))
		frame.RemoveStep:SetShown(#draft.steps > 1)
	else
		frame.StepTitle:SetText(L.EDITOR_WHAT_IT_DOES)
		frame.RemoveStep:Hide()
	end

	local step = CurrentStep()
	local lines = DraftLines(step)
	state.line = math.max(1, math.min(state.line, #lines))
	frame.TextBox:SetText(lines[state.line])
	frame.AltBox:SetText(step.altText or "")
	PaintLines()
	PaintPicker()
	PaintStepper()
	PaintPreview()
end

-- Actions ---------------------------------------------------------------------------------------------

local function SelectStep(index)
	state.step = index
	state.line = 1
	Refresh()
end

local function SelectLine(index)
	state.line = index
	Refresh()
end

local function AddLine()
	local step = CurrentStep()
	local lines = DraftLines(step)
	if #lines >= Custom.MAX_LINES then
		return
	end
	lines[#lines + 1] = ""
	StoreLines(step, lines)
	SelectLine(#lines)
	frame.TextBox:SetFocus()
end

local function RemoveLine(index)
	local step = CurrentStep()
	local lines = DraftLines(step)
	if #lines <= 1 then
		return
	end
	table.remove(lines, index)
	StoreLines(step, lines)
	state.error = nil
	SelectLine(math.min(state.line, #lines))
end

local function AddStep()
	local steps = state.draft.steps
	if #steps >= Custom.MAX_STEPS then
		return
	end
	steps[#steps + 1] = {}
	SelectStep(#steps)
end

local function RemoveStep()
	local steps = state.draft.steps
	if #steps <= 1 then
		return
	end
	table.remove(steps, state.step)
	SelectStep(math.min(state.step, #steps))
end

local function SetMode(index)
	state.draft.mode = Custom.MODES[index]
	state.error = nil
	Refresh()
end

local function Nudge(delta)
	local draft = state.draft
	if draft.mode == Custom.MODE.CHAIN and state.step > 1 then
		local step = CurrentStep()
		step.delay = math.max(
			Custom.MIN_DELAY,
			math.min(Custom.MAX_DELAY, (step.delay or ns.db.settings.chainDelay or Custom.DEFAULT_DELAY) + delta)
		)
	elseif draft.mode == Custom.MODE.STEPS then
		local value = (draft.resetAfter or Custom.DEFAULT_RESET) + delta
		draft.resetAfter = math.max(Custom.MIN_RESET, math.min(Custom.MAX_RESET, value))
	end
	PaintStepper()
end

local function Save()
	local draft = state.draft
	draft.name = frame.NameBox:GetText() or ""
	local def, errors = Custom.Normalize(draft, ns.Runner:ValidationOptions())
	if #errors > 0 then
		state.error = L["EDITOR_ERROR_" .. errors[1]]
		PaintPreview()
		return
	end
	local store = Custom.GetStore(ns.db)
	local saved
	if draft.id and Custom.Update(store, draft.id, def) then
		saved = def
	else
		saved = Custom.Add(store, def)
	end
	if not saved then
		state.error = L.EDITOR_ERROR_FULL
		PaintPreview()
		return
	end
	ns.Runner:RebuildCustom()
	ns.Print(L.EDITOR_SAVED:format(saved.name))
	Editor:Close()
	ns.Panel:SelectTab("CUSTOM")
end

local function OpenCategoryMenu(owner)
	MenuUtil.CreateContextMenu(owner, function(_, root)
		for _, category in ipairs(ns.Data.CATEGORY_ORDER) do
			root:CreateRadio(L["CATEGORY_" .. category], function()
				return state.draft.category == category
			end, function()
				state.draft.category = category
				Refresh()
			end)
		end
	end)
end

--- Menu label with the glyph drawn inline, tinted like the panel rows.
local function GlyphMenuText(icon, text)
	local r, g, b = COLOR.text:GetRGB()
	return ("|T%s:16:16:0:0:32:32:0:32:0:32:%d:%d:%d|t  %s"):format(
		Theme.TexturePath("Glyph" .. icon),
		math.floor(r * 255 + 0.5),
		math.floor(g * 255 + 0.5),
		math.floor(b * 255 + 0.5),
		text
	)
end

local function OpenIconMenu(owner)
	MenuUtil.CreateContextMenu(owner, function(_, root)
		local automatic = ns.Data.IconFor(nil, state.draft.category)
		root:CreateRadio(GlyphMenuText(automatic, L.ICON_AUTOMATIC), function()
			return state.draft.icon == nil
		end, function()
			state.draft.icon = nil
			Refresh()
		end)
		root:CreateDivider()
		for _, icon in ipairs(ns.Data.ICON_ORDER) do
			root:CreateRadio(GlyphMenuText(icon, L["ICON_" .. icon:upper()]), function()
				return state.draft.icon == icon
			end, function()
				state.draft.icon = icon
				Refresh()
			end)
		end
	end)
end

-- Frame -----------------------------------------------------------------------------------------------

local function CreatePill(parent, index)
	local pill = CreateFrame("Button", nil, parent)
	pill:SetSize(PILL_SIZE, PILL_SIZE)
	pill.Fill = Theme.CreateRounded(pill, "BACKGROUND", 0, 4, COLOR.ground)
	pill.Border = Theme.CreateRounded(pill, "BACKGROUND", 1, 4, COLOR.line, 1, true)
	pill.Label = Theme.CreateText(pill, "mono", 11, COLOR.muted)
	pill.Label:SetPoint("CENTER")
	pill.Label:SetText(index)
	pill:SetScript("OnClick", function()
		SelectStep(index)
	end)
	return pill
end

local function CreateHeader(f)
	local title = Theme.CreateText(f, "display", 16)
	title:SetPoint("TOPLEFT", PAD, -18)
	f.Title = title

	local close = Theme.CreateIconButton(f, "Close", 26, 14)
	close:SetPoint("TOPRIGHT", -12, -12)
	close:SetScript("OnClick", function()
		Editor:Close()
	end)

	local divider = f:CreateTexture(nil, "ARTWORK")
	divider:SetHeight(1)
	divider:SetPoint("TOPLEFT", 1, -50)
	divider:SetPoint("TOPRIGHT", -1, -50)
	divider:SetColorTexture(COLOR.line:GetRGBA())
end

local function CreateIdentity(f)
	local nameLabel = Theme.CreateLabel(f, L.EDITOR_NAME)
	nameLabel:SetPoint("TOPLEFT", PAD, -62)
	local icon = Theme.CreateButton(f, "", false)
	icon:SetSize(ICON_BUTTON_SIZE, ICON_BUTTON_SIZE)
	icon:SetPoint("TOPLEFT", PAD, -76)
	icon.Glyph = Theme.CreateIcon(icon, "GlyphBubble", 16, COLOR.muted, "OVERLAY")
	icon.Glyph:SetPoint("CENTER")
	icon:SetScript("OnClick", OpenIconMenu)
	icon:SetScript("OnEnter", function(button)
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		GameTooltip_SetTitle(GameTooltip, L.EDITOR_ICON)
		Theme.AddTooltipHint(GameTooltip, L.EDITOR_ICON_HINT)
		GameTooltip:Show()
	end)
	icon:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	f.IconButton = icon

	local name = Theme.CreateEditBox(f, Custom.MAX_NAME)
	name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 6, 0)
	name:SetPoint("TOPRIGHT", -PAD - CATEGORY_WIDTH - 8, -76)
	name.Placeholder:SetText(L.EDITOR_NAME_PLACEHOLDER)
	name.onChange = function(box, userInput)
		if userInput then
			state.draft.name = box:GetText()
		end
	end
	f.NameBox = name

	local categoryLabel = Theme.CreateLabel(f, L.EDITOR_CATEGORY)
	categoryLabel:SetPoint("TOPLEFT", f, "TOPRIGHT", -PAD - CATEGORY_WIDTH, -62)
	local category = Theme.CreateButton(f, "", false)
	category:SetSize(CATEGORY_WIDTH, 30)
	category:SetPoint("TOPRIGHT", -PAD, -76)
	Theme.SetFont(category.Label, "body", 12)
	category.Label:SetWidth(CATEGORY_WIDTH - 12)
	category.Label:SetWordWrap(false)
	category:SetScript("OnClick", OpenCategoryMenu)
	f.Category = category

	local typeLabel = Theme.CreateLabel(f, L.EDITOR_TYPE)
	typeLabel:SetPoint("TOPLEFT", PAD, -118)
	local modes = Theme.CreateSegmented(f, { L.MODE_SINGLE, L.MODE_STEPS, L.MODE_CHAIN }, SetMode)
	modes:SetPoint("TOPLEFT", PAD, -132)
	modes:SetPoint("TOPRIGHT", -PAD, -132)
	f.ModeTabs = modes

	local help = Theme.CreateText(f, "body", 11, COLOR.muted)
	help:SetPoint("TOPLEFT", PAD, -172)
	help:SetPoint("TOPRIGHT", -PAD, -172)
	help:SetJustifyH("LEFT")
	f.ModeHelp = help
end

local function CreateSteps(f)
	f.Pills = {}
	for index = 1, Custom.MAX_STEPS do
		local pill = CreatePill(f, index)
		pill:SetPoint("TOPLEFT", PAD + (index - 1) * (PILL_SIZE + PILL_GAP), -196)
		f.Pills[index] = pill
	end
	local add = Theme.CreateIconButton(f, "Plus", PILL_SIZE, 12)
	add:SetScript("OnClick", AddStep)
	add:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip_SetTitle(GameTooltip, L.EDITOR_ADD_STEP)
		GameTooltip:Show()
	end)
	add:HookScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	f.AddStep = add

	local stepTitle = Theme.CreateText(f, "bold", 12)
	stepTitle:SetPoint("TOPLEFT", PAD, -232)
	f.StepTitle = stepTitle

	local remove = CreateFrame("Button", nil, f)
	remove:SetSize(110, 18)
	remove:SetPoint("TOPRIGHT", -PAD, -230)
	local removeText = Theme.CreateText(remove, "body", 11, COLOR.muted)
	removeText:SetPoint("RIGHT")
	removeText:SetText(L.EDITOR_REMOVE_STEP)
	remove:SetScript("OnEnter", function()
		Theme.SetTextColor(removeText, COLOR.voice)
	end)
	remove:SetScript("OnLeave", function()
		Theme.SetTextColor(removeText, COLOR.muted)
	end)
	remove:SetScript("OnClick", RemoveStep)
	f.RemoveStep = remove
end

local function CreatePicker(f)
	local label = Theme.CreateLabel(f, L.EDITOR_EMOTE)
	label:SetPoint("TOPLEFT", PAD, -254)

	local picker = CreateFrame("Button", nil, f)
	picker:SetHeight(30)
	picker:SetPoint("TOPLEFT", PAD, -268)
	picker:SetPoint("TOPRIGHT", -PAD, -268)
	picker:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	Theme.CreateRounded(picker, "BACKGROUND", 0, 8, COLOR.ground)
	-- Mint outline: clicks in the panel list land here while the editor is open.
	Theme.CreateRounded(picker, "BACKGROUND", 1, 8, COLOR.accent, 0.6, true)
	picker.Name = Theme.CreateText(picker, "bold", 13)
	picker.Name:SetPoint("LEFT", 10, 0)
	picker.Command = Theme.CreateText(picker, "mono", 11, COLOR.muted)
	picker.Command:SetPoint("RIGHT", -10, 0)
	picker:SetScript("OnClick", function(_, mouseButton)
		if mouseButton == "RightButton" then
			CurrentStep().token = nil
			Refresh()
		end
	end)
	picker:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip_SetTitle(GameTooltip, L.EDITOR_EMOTE)
		Theme.AddTooltipHint(GameTooltip, L.EDITOR_PICK_HELP)
		Theme.AddTooltipHint(GameTooltip, L.EDITOR_PICK_CLEAR)
		GameTooltip:Show()
	end)
	picker:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	f.Picker = picker
end

local function HideTooltip()
	GameTooltip:Hide()
end

--- "Random lines: [1] [2] [+]" under the text box. Click a chip to edit that line, right-click to remove it.
local function CreateLineChips(f)
	local label = Theme.CreateText(f, "body", 11, COLOR.muted)
	label:SetPoint("TOPLEFT", PAD, -360)
	label:SetText(L.EDITOR_LINES)

	f.Lines = {}
	for index = 1, Custom.MAX_LINES do
		local chip = CreateFrame("Button", nil, f)
		chip:SetSize(LINE_SIZE, LINE_SIZE)
		chip:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		chip.Fill = Theme.CreateRounded(chip, "BACKGROUND", 0, 4, COLOR.ground)
		chip.Border = Theme.CreateRounded(chip, "BACKGROUND", 1, 4, COLOR.line, 1, true)
		chip.Label = Theme.CreateText(chip, "mono", 10, COLOR.muted)
		chip.Label:SetPoint("CENTER")
		chip.Label:SetText(index)
		chip:SetPoint("LEFT", label, "RIGHT", 8 + (index - 1) * (LINE_SIZE + LINE_GAP), 0)
		chip:SetScript("OnClick", function(_, mouseButton)
			if mouseButton == "RightButton" then
				RemoveLine(index)
			else
				SelectLine(index)
			end
		end)
		chip:SetScript("OnEnter", function(self)
			local count = #DraftLines(CurrentStep())
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip_SetTitle(GameTooltip, L.EDITOR_LINE_N:format(index, count))
			if count > 1 then
				Theme.AddTooltipHint(GameTooltip, L.EDITOR_LINE_REMOVE)
			end
			GameTooltip:Show()
		end)
		chip:SetScript("OnLeave", HideTooltip)
		f.Lines[index] = chip
	end

	local add = Theme.CreateIconButton(f, "Plus", LINE_SIZE, 10)
	add:SetScript("OnClick", AddLine)
	add:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip_SetTitle(GameTooltip, L.EDITOR_ADD_LINE)
		GameTooltip_AddColoredLine(GameTooltip, L.EDITOR_ADD_LINE_TOOLTIP, COLOR.text, true)
		GameTooltip:Show()
	end)
	add:HookScript("OnLeave", HideTooltip)
	f.AddLine = add
end

local function CreateTextFields(f)
	local textLabel = Theme.CreateLabel(f, L.EDITOR_TEXT)
	textLabel:SetPoint("TOPLEFT", PAD, -308)
	local text = Theme.CreateEditBox(f, Custom.MAX_TEXT)
	text:SetPoint("TOPLEFT", PAD, -322)
	text:SetPoint("TOPRIGHT", -PAD, -322)
	text.Placeholder:SetText(L.EDITOR_TEXT_PLACEHOLDER)
	f.TextBox = text

	CreateLineChips(f)

	local altLabel = Theme.CreateLabel(f, L.EDITOR_ALT_TEXT)
	altLabel:SetPoint("TOPLEFT", PAD, -388)
	local alt = Theme.CreateEditBox(f, Custom.MAX_TEXT)
	alt:SetPoint("TOPLEFT", PAD, -402)
	alt:SetPoint("TOPRIGHT", -PAD, -402)
	alt.Placeholder:SetText(L.EDITOR_ALT_PLACEHOLDER)
	f.AltBox = alt

	local function Bind(box, field)
		box.onChange = function(self, userInput)
			if not userInput then
				return
			end
			local value = self:GetText() or ""
			CurrentStep()[field] = value ~= "" and value or nil
			state.error = nil
			PaintPills()
			PaintPreview()
		end
	end
	-- The text box edits the selected random line (line 1 is the step's text).
	text.onChange = function(self, userInput)
		if not userInput then
			return
		end
		local step = CurrentStep()
		local lines = DraftLines(step)
		lines[state.line] = self:GetText() or ""
		StoreLines(step, lines)
		state.error = nil
		PaintPills()
		PaintLines()
		PaintPreview()
	end
	Bind(alt, "altText")

	-- Tab cycles name -> text -> no-target text.
	f.NameBox.onTab = function()
		text:SetFocus()
	end
	text.onTab = function()
		alt:SetFocus()
	end
	alt.onTab = function()
		f.NameBox:SetFocus()
	end
end

local function CreateStepper(f)
	local stepper = CreateFrame("Frame", nil, f)
	stepper:SetHeight(26)
	stepper:SetPoint("TOPLEFT", PAD, -442)
	stepper:SetPoint("TOPRIGHT", -PAD, -442)
	stepper.Label = Theme.CreateText(stepper, "body", 12, COLOR.muted)
	stepper.Label:SetPoint("LEFT")

	local plus = Theme.CreateButton(stepper, "+", false)
	plus:SetSize(26, 26)
	plus:SetPoint("RIGHT")
	plus:SetScript("OnClick", function()
		Nudge(1)
	end)
	stepper.Value = Theme.CreateText(stepper, "mono", 12)
	stepper.Value:SetPoint("RIGHT", plus, "LEFT", -8, 0)
	stepper.Value:SetWidth(36)
	local minus = Theme.CreateButton(stepper, "-", false)
	minus:SetSize(26, 26)
	minus:SetPoint("RIGHT", stepper.Value, "LEFT", -8, 0)
	minus:SetScript("OnClick", function()
		Nudge(-1)
	end)
	f.Stepper = stepper
end

local function CreatePreview(f)
	local label = Theme.CreateLabel(f, L.EDITOR_PREVIEW)
	label:SetPoint("TOPLEFT", PAD, -478)

	local well = Theme.CreateWell(f)
	well:SetPoint("TOPLEFT", PAD, -492)
	well:SetPoint("TOPRIGHT", -PAD, -492)
	well:SetHeight(58)
	local preview = Theme.CreateText(well, "body", 12)
	preview:SetPoint("TOPLEFT", 10, -9)
	preview:SetPoint("TOPRIGHT", -10, -9)
	preview:SetJustifyH("LEFT")
	preview:SetJustifyV("TOP")
	preview:SetSpacing(3)
	preview:SetMaxLines(3)
	f.Preview = preview

	local notes = Theme.CreateText(f, "body", 11, COLOR.warning)
	notes:SetPoint("TOPLEFT", well, "BOTTOMLEFT", 2, -6)
	notes:SetPoint("TOPRIGHT", well, "BOTTOMRIGHT", -2, -6)
	notes:SetJustifyH("LEFT")
	notes:SetSpacing(2)
	f.Notes = notes
end

local function CreateButtons(f)
	local save = Theme.CreateButton(f, L.EDITOR_SAVE, true)
	save:SetPoint("BOTTOMLEFT", PAD, PAD)
	save:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -4, PAD)
	save:SetScript("OnClick", Save)

	local cancel = Theme.CreateButton(f, L.EDITOR_CANCEL, false)
	cancel:SetPoint("BOTTOMLEFT", f, "BOTTOM", 4, PAD)
	cancel:SetPoint("BOTTOMRIGHT", -PAD, PAD)
	cancel:SetScript("OnClick", function()
		Editor:Close()
	end)
end

local function Create()
	local panel = ns.Panel:GetFrame()
	local f = CreateFrame("Frame", nil, panel)
	f:Hide()
	f:SetSize(WIDTH, HEIGHT)
	f:EnableMouse(true)
	Theme.CreateShadow(f)
	Theme.CreateBox(f, 16, COLOR.surface, COLOR.line)

	CreateHeader(f)
	CreateIdentity(f)
	CreateSteps(f)
	CreatePicker(f)
	CreateTextFields(f)
	CreateStepper(f)
	CreatePreview(f)
	CreateButtons(f)

	f:SetScript("OnShow", function(self)
		ns.Panel:DockDrawer(self, WIDTH)
	end)
	f:SetScript("OnHide", function(self)
		self.NameBox:ClearFocus()
		self.TextBox:ClearFocus()
		self.AltBox:ClearFocus()
		state.draft = nil
		state.error = nil
		ns.Panel:Refresh(true)
	end)
	return f
end

-- Public API -------------------------------------------------------------------------------------------

function Editor:IsShown()
	return frame ~= nil and frame:IsShown()
end

--- Opens the editor for a custom emote definition, or for a new one when `def` is nil.
--- opts.token prefills step 1 with a game emote ("New custom emote from this").
function Editor:Open(def, opts)
	if not ns.db or not ns.catalog then
		return
	end
	ns.WheelEditor:Close()
	if not ns.Panel:IsShown() then
		ns.Panel:Open()
	end
	frame = frame or Create()
	state.draft = def and CopyDraft(def) or NewDraft()
	state.step = 1
	state.line = 1
	state.error = nil
	if opts and opts.token then
		state.draft.steps[1].token = opts.token
	end
	frame:Show()
	frame.NameBox:SetText(state.draft.name or "")
	frame.NameBox:UpdateVisuals()
	Refresh()
	ns.Panel:Refresh(true)
	if not def then
		frame.NameBox:SetFocus()
	end
end

function Editor:Close()
	if frame then
		frame:Hide()
	end
end

--- Step that receives the next emote clicked in the panel list (for row tooltips).
function Editor:GetTargetStep()
	return state.step
end

--- Puts a game emote in the current step. Custom emotes cannot be steps: returns false for them.
function Editor:AssignEmote(entry)
	if not state.draft or entry.kind ~= "emote" then
		return false
	end
	CurrentStep().token = entry.token
	state.error = nil
	PaintPills()
	PaintPicker()
	PaintPreview()
	return true
end

ns.Events:On("PLAYER_TARGET_CHANGED", function()
	if Editor:IsShown() and state.draft then
		PaintPreview()
	end
end)
