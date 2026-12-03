-- Main emote panel. Built lazily the first time it is opened.
-- Phase 0: empty native window (title, portrait, close button, drag, saved position, ESC, scale).
local _, ns = ...
local L = ns.L

local Panel = {}
ns.Panel = Panel

local FRAME_NAME = "PantomimeFrame"
local DEFAULT_WIDTH = 420
local DEFAULT_HEIGHT = 480

local frame -- created on first use

local function Clamp(value, minValue, maxValue)
	return math.max(minValue, math.min(maxValue, value))
end

local function SavePosition(self)
	local point, _, relativePoint, x, y = self:GetPoint(1)
	if point then
		ns.db.panel.point = { point, relativePoint, x, y }
	end
end

local function RestorePosition(self)
	self:ClearAllPoints()
	local saved = ns.db.panel.point
	if saved then
		self:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
	else
		self:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end
end

local function MoveToCursor(self)
	local x, y = GetCursorPosition()
	local scale = self:GetEffectiveScale()
	self:ClearAllPoints()
	self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
end

local function OnDragStart(self)
	self:StartMoving()
end

local function OnDragStop(self)
	self:StopMovingOrSizing()
	SavePosition(self)
end

local function OnShow()
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN)
end

local function OnHide()
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE)
end

local function Create()
	local f = CreateFrame("Frame", FRAME_NAME, UIParent, "ButtonFrameTemplate")
	f:Hide()
	f:SetSize(DEFAULT_WIDTH, DEFAULT_HEIGHT)
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	-- We persist the position ourselves in PantomimeDB; keep the client's layout cache out of it.
	f:SetDontSavePosition(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", OnDragStart)
	f:SetScript("OnDragStop", OnDragStop)
	f:SetScript("OnShow", OnShow)
	f:SetScript("OnHide", OnHide)

	-- The template's close button calls HideUIPanel, which does nothing in combat for addon frames.
	-- UIPanelCloseButton_OnClick honors onCloseCallback: hide ourselves and skip HideUIPanel.
	f.onCloseCallback = function()
		f:Hide()
		return false
	end

	f:SetTitle(L.ADDON_TITLE)
	f:SetPortraitToAsset(ns.ICON)
	ButtonFrameTemplate_HideButtonBar(f)

	local empty = f.Inset:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	empty:SetPoint("CENTER")
	empty:SetText(L.PANEL_EMPTY)
	f.EmptyText = empty

	-- ESC closes the panel.
	tinsert(UISpecialFrames, FRAME_NAME)

	return f
end

local function GetFrame()
	if not frame then
		frame = Create()
		RestorePosition(frame)
		Panel:ApplyScale()
	end
	return frame
end

function Panel:IsShown()
	return frame ~= nil and frame:IsShown()
end

--- Opens the panel. opts.atCursor (or the "open at cursor" setting) centers it on the mouse.
function Panel:Open(opts)
	local f = GetFrame()
	local atCursor = (opts and opts.atCursor) or ns.db.settings.openAtCursor
	if atCursor then
		MoveToCursor(f)
	else
		RestorePosition(f)
	end
	f:Show()
end

function Panel:Close()
	if frame then
		frame:Hide()
	end
end

function Panel:Toggle(opts)
	if self:IsShown() then
		self:Close()
	else
		self:Open(opts)
	end
end

function Panel:ApplyScale()
	local scale = Clamp(tonumber(ns.db.settings.scale) or 1, ns.SCALE_MIN, ns.SCALE_MAX)
	ns.db.settings.scale = scale
	if frame then
		frame:SetScale(scale)
	end
end

--- Forgets the saved position and scale.
function Panel:ResetLayout()
	ns.db.panel.point = nil
	ns.db.settings.scale = 1
	if frame then
		self:ApplyScale()
		RestorePosition(frame)
	end
end
