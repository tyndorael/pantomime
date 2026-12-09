-- Export / import dialog: a text box with the JSON from Core/Share.lua, plus a checkbox per part.
-- Export: the text is rebuilt when a checkbox changes and selected so Ctrl+C copies it.
-- Import: paste, pick the parts, press Import. Custom emotes are added; favorites and wheels are replaced.
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local COLOR = Theme.COLOR

local ShareDialog = {}
ns.ShareDialog = ShareDialog

local FRAME_NAME = "PantomimeShareFrame"
local WIDTH, HEIGHT = 520, 440
local PAD = 16
local PARTS = { "custom", "favorites", "wheels" }

local frame
local state = {
	mode = "export",
	parts = { custom = true, favorites = true, wheels = true },
}

local function SetStatus(text, color)
	frame.Status:SetText(text or "")
	Theme.SetTextColor(frame.Status, color or COLOR.muted)
end

local function RefreshExport()
	local text = ns.Share.Export(ns.db, state.parts)
	frame.Text:SetText(text)
	frame.Text:SetCursorPosition(0)
	frame.Text:SetFocus()
	frame.Text:HighlightText()
	SetStatus(L.SHARE_EXPORT_HINT)
end

local function DoImport()
	local text = frame.Text:GetText() or ""
	local payload, err = ns.Share.Parse(text, ns.Runner:ValidationOptions())
	if not payload then
		SetStatus(L["SHARE_ERROR_" .. err] or L.SHARE_ERROR_NOT_JSON, COLOR.warning)
		return
	end
	local summary = ns.Share.Apply(ns.db, payload, state.parts)
	ns.Runner:RebuildCustom()
	ns.Panel:Refresh(true)
	local message = L.SHARE_IMPORTED:format(summary.custom, summary.favorites, summary.wheels)
	if payload.skipped > 0 then
		message = message .. " " .. L.SHARE_SKIPPED:format(payload.skipped)
	end
	ns.Print(message)
	ShareDialog:Close()
end

local function Refresh()
	local isExport = state.mode == "export"
	frame.Title:SetText(isExport and L.SHARE_EXPORT_TITLE or L.SHARE_IMPORT_TITLE)
	frame.Intro:SetText(isExport and L.SHARE_EXPORT_INTRO or L.SHARE_IMPORT_INTRO)
	frame.Action.Label:SetText(isExport and L.SHARE_SELECT_ALL or L.SHARE_IMPORT_BUTTON)
	for _, part in ipairs(PARTS) do
		frame.Checks[part]:SetChecked(state.parts[part])
	end
	if isExport then
		RefreshExport()
	else
		frame.Text:SetText("")
		frame.Text:SetFocus()
		SetStatus(L.SHARE_IMPORT_HINT)
	end
end

local function CreateTextArea(f)
	local area = CreateFrame("Frame", nil, f)
	area:SetPoint("TOPLEFT", PAD, -112)
	area:SetPoint("BOTTOMRIGHT", -PAD, 96)
	Theme.CreateBox(area, 8, COLOR.ground, COLOR.line)

	local scroll = CreateFrame("ScrollFrame", nil, area)
	scroll:SetPoint("TOPLEFT", 10, -8)
	scroll:SetPoint("BOTTOMRIGHT", -22, 8)

	local scrollBar = CreateFrame("EventFrame", nil, area, "MinimalScrollBar")
	scrollBar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, 0)
	scrollBar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 0)
	Theme.SkinScrollBar(scrollBar)

	local text = CreateFrame("EditBox", nil, scroll)
	text:SetMultiLine(true)
	text:SetAutoFocus(false)
	text:SetMaxBytes(ns.Share.MAX_TEXT)
	text:SetWidth(WIDTH - 2 * PAD - 34)
	Theme.SetFont(text, "mono", 11)
	text:SetTextColor(COLOR.text:GetRGB())
	text:SetScript("OnEscapePressed", text.ClearFocus)
	-- Keep the caret visible while typing or pasting.
	text:SetScript("OnCursorChanged", function(_, _, y, _, height)
		local top = scroll:GetVerticalScroll()
		local bottom = top + scroll:GetHeight()
		if -y < top then
			scroll:SetVerticalScroll(-y)
		elseif -y + height > bottom then
			scroll:SetVerticalScroll(math.max(0, -y + height - scroll:GetHeight()))
		end
	end)
	scroll:SetScrollChild(text)
	ScrollUtil.InitScrollFrameWithScrollBar(scroll, scrollBar)

	-- Clicking anywhere in the box focuses the text.
	area:EnableMouse(true)
	area:SetScript("OnMouseDown", function()
		text:SetFocus()
	end)
	f.Text = text
end

local function Create()
	local f = CreateFrame("Frame", FRAME_NAME, UIParent)
	f:Hide()
	f:SetSize(WIDTH, HEIGHT)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:SetDontSavePosition(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	Theme.CreateShadow(f)
	Theme.CreateBox(f, 16, COLOR.surface, COLOR.line)

	local title = Theme.CreateText(f, "display", 16)
	title:SetPoint("TOPLEFT", PAD, -18)
	f.Title = title

	local close = Theme.CreateIconButton(f, "Close", 26, 14)
	close:SetPoint("TOPRIGHT", -12, -12)
	close:SetScript("OnClick", function()
		ShareDialog:Close()
	end)

	local intro = Theme.CreateText(f, "body", 12, COLOR.muted)
	intro:SetPoint("TOPLEFT", PAD, -54)
	intro:SetPoint("TOPRIGHT", -PAD, -54)
	intro:SetJustifyH("LEFT")
	intro:SetSpacing(3)
	f.Intro = intro

	f.Checks = {}
	local previous
	for _, part in ipairs(PARTS) do
		local check = Theme.CreateCheckbox(f, L["SHARE_PART_" .. part:upper()], function(checked)
			state.parts[part] = checked
			if state.mode == "export" then
				RefreshExport()
			end
		end)
		if previous then
			check:SetPoint("LEFT", previous, "RIGHT", 18, 0)
		else
			check:SetPoint("TOPLEFT", PAD, -84)
		end
		f.Checks[part] = check
		previous = check
	end

	CreateTextArea(f)

	local status = Theme.CreateText(f, "body", 11, COLOR.muted)
	status:SetPoint("BOTTOMLEFT", PAD, 62)
	status:SetPoint("BOTTOMRIGHT", -PAD, 62)
	status:SetJustifyH("LEFT")
	status:SetSpacing(2)
	f.Status = status

	local action = Theme.CreateButton(f, "", true)
	action:SetPoint("BOTTOMLEFT", PAD, PAD)
	action:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -4, PAD)
	action:SetScript("OnClick", function()
		if state.mode == "export" then
			f.Text:SetFocus()
			f.Text:HighlightText()
		else
			DoImport()
		end
	end)
	f.Action = action

	local cancel = Theme.CreateButton(f, L.SHARE_CLOSE, false)
	cancel:SetPoint("BOTTOMLEFT", f, "BOTTOM", 4, PAD)
	cancel:SetPoint("BOTTOMRIGHT", -PAD, PAD)
	cancel:SetScript("OnClick", function()
		ShareDialog:Close()
	end)

	f:SetScript("OnHide", function(self)
		self.Text:ClearFocus()
		self.Text:SetText("")
	end)

	tinsert(UISpecialFrames, FRAME_NAME)
	return f
end

--- mode: "export" or "import".
function ShareDialog:Open(mode)
	if not ns.db or not ns.catalog then
		return
	end
	frame = frame or Create()
	state.mode = mode == "import" and "import" or "export"
	frame:Show()
	Refresh()
end

function ShareDialog:Close()
	if frame then
		frame:Hide()
	end
end
