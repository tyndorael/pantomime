-- Small bar at the top of the screen while an animation chain plays: name, step and how to stop it.
-- It is listed in UISpecialFrames, so ESC hides it, and hiding it stops the chain.
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local COLOR = Theme.COLOR

local FRAME_NAME = "PantomimeSequenceToast"
local HEIGHT = 34

local frame

local function Create()
	local f = CreateFrame("Button", FRAME_NAME, UIParent)
	f:Hide()
	f:SetHeight(HEIGHT)
	f:SetPoint("TOP", UIParent, "TOP", 0, -120)
	f:SetFrameStrata("HIGH")
	Theme.CreateShadow(f)
	Theme.CreateBox(f, 8, COLOR.surface, COLOR.line)

	local icon = Theme.CreateIcon(f, "Play", 14, COLOR.accent)
	icon:SetPoint("LEFT", 12, 0)

	local text = Theme.CreateText(f, "bold", 12)
	text:SetPoint("LEFT", icon, "RIGHT", 8, 0)
	f.Text = text

	local hint = Theme.CreateText(f, "body", 11, COLOR.muted)
	hint:SetPoint("LEFT", text, "RIGHT", 10, 0)
	hint:SetText(L.TOAST_STOP_HINT)
	f.Hint = hint

	f:SetScript("OnClick", function(self)
		self:Hide()
	end)
	f:SetScript("OnHide", function()
		-- ESC, a click or the chain ending: Stop() is a no-op when nothing plays.
		ns.Runner:Stop()
	end)
	tinsert(UISpecialFrames, FRAME_NAME)
	return f
end

local function Update()
	local playing = ns.Runner:GetPlaying()
	if not playing then
		if frame then
			frame:Hide()
		end
		return
	end
	frame = frame or Create()
	frame.Text:SetText(L.TOAST_PLAYING:format(playing.entry.name, playing.index, playing.total))
	frame:SetWidth(12 + 14 + 8 + frame.Text:GetStringWidth() + 10 + frame.Hint:GetStringWidth() + 14)
	frame:Show()
end

ns.Events:On("PANTOMIME_SEQUENCE_CHANGED", Update)
