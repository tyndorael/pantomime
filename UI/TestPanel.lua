-- Small window for /panto test. Every button runs its case from the click handler itself,
-- so the "click" cases carry a hardware event and the "timer" cases show what happens without one.
local _, ns = ...
local L = ns.L

local TestPanel = {}
ns.TestPanel = TestPanel

local FRAME_NAME = "PantomimeTestFrame"
local WIDTH, HEIGHT = 380, 360
local BUTTON_WIDTH, BUTTON_HEIGHT = 160, 24

local frame

local function AddButton(parent, label, x, y, onClick)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetSize(BUTTON_WIDTH, BUTTON_HEIGHT)
	button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	button:SetText(label)
	button:SetScript("OnClick", onClick)
	return button
end

local function SetStatus(text)
	if frame then
		frame.Status:SetText(text)
	end
end

local function Create()
	local f = CreateFrame("Frame", FRAME_NAME, UIParent, "ButtonFrameTemplate")
	f:Hide()
	f:SetSize(WIDTH, HEIGHT)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:SetDontSavePosition(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f.onCloseCallback = function()
		f:Hide()
		return false
	end
	f:SetTitle(L.TEST_TITLE)
	ButtonFrameTemplate_HidePortrait(f)
	ButtonFrameTemplate_HideButtonBar(f)

	local inset = f.Inset
	local warning = inset:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	warning:SetPoint("TOPLEFT", 12, -10)
	warning:SetPoint("TOPRIGHT", -12, -10)
	warning:SetJustifyH("LEFT")
	warning:SetText(L.TEST_WARNING)

	local left, right = 14, 14 + BUTTON_WIDTH + 12
	local top = -96
	local step = BUTTON_HEIGHT + 8
	local diagnostics = ns.Diagnostics
	AddButton(inset, L.TEST_CASE_EMOTE_CLICK, left, top, function()
		diagnostics:RunCase("EMOTE_CLICK")
	end)
	AddButton(inset, L.TEST_CASE_EMOTE_TIMER, right, top, function()
		diagnostics:RunCase("EMOTE_TIMER")
	end)
	AddButton(inset, L.TEST_CASE_TEXT_CLICK, left, top - step, function()
		diagnostics:RunCase("TEXT_CLICK")
	end)
	AddButton(inset, L.TEST_CASE_TEXT_TIMER, right, top - step, function()
		diagnostics:RunCase("TEXT_TIMER")
	end)
	AddButton(inset, L.TEST_ALL_BUTTON, left, top - step * 2, function()
		diagnostics:StartTestAll()
	end)
	AddButton(inset, L.TEST_STOP_BUTTON, right, top - step * 2, function()
		diagnostics:Stop()
	end)

	local status = inset:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	status:SetPoint("TOPLEFT", 12, top - step * 3 - 6)
	status:SetPoint("BOTTOMRIGHT", -12, 10)
	status:SetJustifyH("LEFT")
	status:SetJustifyV("TOP")
	status:SetText(L.TEST_STATUS_IDLE)
	f.Status = status

	tinsert(UISpecialFrames, FRAME_NAME)
	return f
end

function TestPanel:Toggle()
	if not frame then
		frame = Create()
	end
	frame:SetShown(not frame:IsShown())
end

ns.Events:On("PANTOMIME_TEST_RESULT", function(_, line)
	SetStatus(line)
end)

ns.Events:On("PANTOMIME_TEST_ALL_PROGRESS", function(index, total)
	SetStatus(L.TEST_ALL_PROGRESS:format(index, total))
end)

ns.Events:On("PANTOMIME_TEST_ALL_DONE", function(summary)
	SetStatus(L.TEST_ALL_SUMMARY:format(summary.tested, summary.total, summary.ok, #summary.noEcho, #summary.errors))
end)
