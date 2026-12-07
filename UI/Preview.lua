-- Animated preview (Phase 4 spike): while the cursor is over an emote row, a small card beside the panel
-- shows your own character playing that emote's animation. The animation id comes from the game data
-- (Data/EmoteFlags.lua, Emotes.AnimID); emotes without one (postures, text-only) show no card.
-- The model is created on the first hover and released (ClearModel) when the panel closes.
-- No OnUpdate: the model's own OnAnimFinished replays one-shot animations.
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local COLOR = Theme.COLOR

local Preview = {}
ns.Preview = Preview

local WIDTH, HEIGHT = 200, 260
local GAP = 8
local PAD = 8
local CAPTION_HEIGHT = 44

local frame
local state = {
	animID = nil, -- animation being shown
	unitLoaded = false, -- SetUnit("player") done since the panel opened
}

--- Animation id for an entry: a game emote's own, or the first animated step of a custom emote.
local function AnimFor(entry)
	if not entry then
		return nil
	end
	if entry.kind ~= "custom" then
		return entry.animID, entry
	end
	for _, step in ipairs(entry.def.steps) do
		local emote = step.token and ns.catalog and ns.catalog.byToken[step.token]
		if emote and emote.animID then
			return emote.animID, emote
		end
	end
	return nil
end

-- TODO(verify): SetAnimation right after SetUnit may be ignored until the model loads; we apply it
-- again from OnModelLoaded. Also verify which AnimationData ids the Forever player models have.
local function PlayCurrent()
	local model = frame.Model
	if not state.animID then
		return
	end
	if model:HasAnimation(state.animID) then
		model:SetAnimation(state.animID)
		frame.Missing:Hide()
	else
		model:SetAnimation(0) -- stand
		frame.Missing:Show()
	end
end

local function OnModelLoaded()
	PlayCurrent()
end

-- TODO(verify): OnAnimFinished fires on a PlayerModel when SetAnimation's animation ends. Looping
-- animations (DANCE) do not need it; one-shots (WAVE) replay while the card is shown.
local function OnAnimFinished()
	if frame:IsShown() then
		PlayCurrent()
	end
end

--- Left of the panel when there is room (drawers prefer the right), otherwise right.
local function Dock()
	local panel = ns.Panel:GetFrame()
	frame:ClearAllPoints()
	local scale = frame:GetEffectiveScale()
	local panelLeft = (panel:GetLeft() or 0) * panel:GetEffectiveScale()
	if panelLeft - (WIDTH + GAP) * scale >= 0 then
		frame:SetPoint("TOPRIGHT", panel, "TOPLEFT", -GAP, 0)
	else
		frame:SetPoint("TOPLEFT", panel, "TOPRIGHT", GAP, 0)
	end
end

local function Create()
	local panel = ns.Panel:GetFrame()
	local f = CreateFrame("Frame", nil, panel)
	f:Hide()
	f:SetSize(WIDTH, HEIGHT)
	Theme.CreateShadow(f)
	Theme.CreateBox(f, 16, COLOR.surface, COLOR.line)

	local stage = CreateFrame("Frame", nil, f)
	stage:SetPoint("TOPLEFT", PAD, -PAD)
	stage:SetPoint("BOTTOMRIGHT", -PAD, PAD + CAPTION_HEIGHT)
	Theme.CreateBox(stage, 8, COLOR.ground, COLOR.line)

	local model = CreateFrame("PlayerModel", nil, stage)
	model:SetPoint("TOPLEFT", 2, -2)
	model:SetPoint("BOTTOMRIGHT", -2, 2)
	model:SetScript("OnModelLoaded", OnModelLoaded)
	if model:HasScript("OnAnimFinished") then
		model:SetScript("OnAnimFinished", OnAnimFinished)
	end
	f.Model = model

	local missing = Theme.CreateText(stage, "body", 11, COLOR.muted, "OVERLAY")
	missing:SetPoint("BOTTOMLEFT", 8, 8)
	missing:SetPoint("BOTTOMRIGHT", -8, 8)
	missing:SetText(L.PREVIEW_NO_ANIMATION)
	missing:Hide()
	f.Missing = missing

	local name = Theme.CreateText(f, "display", 14, COLOR.text)
	name:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", 4, -8)
	name:SetPoint("TOPRIGHT", stage, "BOTTOMRIGHT", -4, -8)
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	f.Name = name

	local detail = Theme.CreateText(f, "mono", 11, COLOR.animated)
	detail:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -4)
	detail:SetPoint("TOPRIGHT", name, "BOTTOMRIGHT", 0, -4)
	detail:SetJustifyH("LEFT")
	detail:SetWordWrap(false)
	f.Detail = detail

	return f
end

-- Public API -------------------------------------------------------------------------------------------

function Preview:IsEnabled()
	return ns.db ~= nil and ns.db.settings.showPreview ~= false
end

--- Shows the card for an entry (row hover). Hides it when the entry has no animation.
function Preview:ShowEntry(entry)
	if not self:IsEnabled() or not ns.Panel:IsShown() then
		return
	end
	local animID, source = AnimFor(entry)
	if not animID then
		self:Hide()
		return
	end
	if not frame then
		frame = Create()
	end
	state.animID = animID
	frame.Name:SetText(entry.name)
	frame.Detail:SetText(source and source.command or "")
	frame.Missing:Hide()
	Dock()
	frame:Show()
	if not state.unitLoaded then
		frame.Model:SetUnit("player")
		frame.Model:SetPortraitZoom(0)
		frame.Model:SetCamDistanceScale(1.1)
		state.unitLoaded = true
	end
	PlayCurrent()
end

function Preview:Hide()
	if frame then
		frame:Hide()
	end
	state.animID = nil
end

--- Frees the model when the panel closes; the next hover loads the character again (gear may change).
function Preview:Release()
	if not frame then
		return
	end
	self:Hide()
	frame.Model:ClearModel()
	state.unitLoaded = false
end

function Preview:Toggle()
	local settings = ns.db.settings
	settings.showPreview = not self:IsEnabled()
	if not settings.showPreview then
		self:Release()
	end
	ns.Print(settings.showPreview and L.PREVIEW_ON or L.PREVIEW_OFF)
end
