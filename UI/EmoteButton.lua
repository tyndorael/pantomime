-- One row of the panel list: either an emote or a collapsible category header.
-- Rows are recycled by the ScrollBox; Init() is called every time a row shows new data.
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local COLOR = Theme.COLOR

local EmoteButton = {}
ns.EmoteButton = EmoteButton

EmoteButton.ROW_HEIGHT = 30

local FLAG_SIZE = 20
local FLAG_ICON_SIZE = 12
local FLAG_GAP = 4
local KEYCAP_SIZE = 20
local HEADER_NAME_X = 34
local GLYPH_X = 34
local GLYPH_SIZE = 16
local NAME_X = 58

local FACTION_LABEL_KEYS = { Alliance = "FACTION_ALLIANCE", Horde = "FACTION_HORDE" }

local function OnClick(self, mouseButton)
	ns.Panel:OnRowClick(self, mouseButton)
end

local function OnDragStart(self)
	ns.Panel:OnCellDragStart(self)
end

local function OnDragStop()
	ns.FavoriteDrag:Finish()
end

EmoteButton.OnDragStart = OnDragStart
EmoteButton.OnDragStop = OnDragStop

local function OnEnter(self)
	if ns.FavoriteDrag:IsActive() then
		return
	end
	EmoteButton.ShowTooltip(self)
	local data = self.data
	if data and data.kind == "emote" then
		ns.Preview:ShowEntry(data.entry)
	else
		ns.Preview:Hide()
	end
end

local function OnLeave()
	GameTooltip:Hide()
	ns.Preview:Hide()
end

--- Flag badge: tinted rounded square plus an icon in the same color (icon + color, never color alone).
local function CreateFlag(button, iconName, color)
	local flag = CreateFrame("Frame", nil, button)
	flag:SetSize(FLAG_SIZE, FLAG_SIZE)
	Theme.CreateRounded(flag, "ARTWORK", 0, 4, color, 0.16)
	local icon = Theme.CreateIcon(flag, iconName, FLAG_ICON_SIZE, color, "OVERLAY")
	icon:SetPoint("CENTER")
	flag.Icon = icon
	return flag
end

--- Rounded texture inset 1 px from the top and bottom of the row, so neighbouring rows never touch.
local function CreateRowShape(button, layer, subLevel, color, alpha, outline)
	local texture = button:CreateTexture(nil, layer, nil, subLevel)
	Theme.SetRounded(texture, 8, outline)
	Theme.SetColor(texture, color, alpha)
	texture:SetPoint("TOPLEFT", 0, -1)
	texture:SetPoint("BOTTOMRIGHT", 0, 1)
	return texture
end

--- The selection is two textures (fill + border); this gives them the SetShown/Hide calls of a region.
local function CreateSelection(button)
	local fill = CreateRowShape(button, "BACKGROUND", 0, COLOR.accent, 0.10)
	local border = CreateRowShape(button, "BACKGROUND", 1, COLOR.accent, 0.45, true)
	local selection = {}
	function selection.SetShown(_, shown)
		fill:SetShown(shown)
		border:SetShown(shown)
	end
	function selection.Hide(self)
		self:SetShown(false)
	end
	selection:Hide()
	return selection
end

local function Setup(button)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	-- Reorders the Favorites tab (UI/FavoriteDrag.lua); a drag that starts elsewhere does nothing.
	button:RegisterForDrag("LeftButton")

	CreateRowShape(button, "HIGHLIGHT", 0, COLOR.text, 0.05)
	button.Selected = CreateSelection(button)

	local keycap = CreateFrame("Frame", nil, button)
	keycap:SetSize(KEYCAP_SIZE, KEYCAP_SIZE)
	keycap:SetPoint("LEFT", 7, 0)
	Theme.CreateRounded(keycap, "ARTWORK", 0, 4, COLOR.ground)
	Theme.CreateRounded(keycap, "ARTWORK", 1, 4, COLOR.line, 1, true)
	local hotkey = Theme.CreateText(keycap, "mono", 11, COLOR.muted)
	hotkey:SetPoint("CENTER", 0, 0)
	keycap:Hide()
	button.Keycap = keycap
	button.Hotkey = hotkey

	button.Favorite = CreateFlag(button, "Star", COLOR.accent)
	button.Voice = CreateFlag(button, "Speaker", COLOR.voice)
	button.Animated = CreateFlag(button, "Pulse", COLOR.animated)
	-- Custom sequences (steps or chain); a playing chain swaps the icon for Play.
	button.Sequence = CreateFlag(button, "Sequence", COLOR.text)

	local chevron = Theme.CreateIcon(button, "Chevron", 12, COLOR.muted)
	chevron:SetPoint("LEFT", 10, 0)
	button.Chevron = chevron

	-- Emote glyph (Data/Icons.lua): the token's own or its category's, or the custom emote's choice.
	local glyph = Theme.CreateIcon(button, "GlyphBubble", GLYPH_SIZE, COLOR.muted)
	glyph:SetPoint("LEFT", GLYPH_X, 0)
	glyph:Hide()
	button.Glyph = glyph

	local name = Theme.CreateText(button, "bold", 13)
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	button.Name = name

	local alias = Theme.CreateText(button, "mono", 11, COLOR.muted)
	alias:SetPoint("LEFT", name, "RIGHT", 10, 0)
	alias:SetPoint("RIGHT", button, "RIGHT", -8, 0)
	alias:SetJustifyH("LEFT")
	alias:SetWordWrap(false)
	button.Alias = alias

	button:SetScript("OnClick", OnClick)
	button:SetScript("OnEnter", OnEnter)
	button:SetScript("OnLeave", OnLeave)
	button:SetScript("OnDragStart", OnDragStart)
	button:SetScript("OnDragStop", OnDragStop)
end

--- Lays out the visible flags from the right edge, so hidden ones leave no gap. Returns the leftmost.
local function LayoutFlags(button, flags)
	local previous
	for _, flag in ipairs(flags) do
		if flag:IsShown() then
			flag:ClearAllPoints()
			if previous then
				flag:SetPoint("RIGHT", previous, "LEFT", -FLAG_GAP, 0)
			else
				flag:SetPoint("RIGHT", button, "RIGHT", -8, 0)
			end
			previous = flag
		end
	end
	return previous
end

local function InitHeader(button, data)
	Theme.SetFont(button.Name, "display", 13)
	Theme.SetTextColor(button.Name, COLOR.muted)
	button.Name:ClearAllPoints()
	button.Name:SetPoint("LEFT", HEADER_NAME_X, 0)
	button.Name:SetText(L["CATEGORY_" .. data.category])
	button.Glyph:Hide()
	Theme.SetFont(button.Alias, "mono", 11)
	button.Alias:SetText(data.count)
	button.Alias:ClearAllPoints()
	button.Alias:SetPoint("LEFT", button.Name, "RIGHT", 8, 0)
	button.Chevron:SetRotation(data.collapsed and 0 or -math.pi / 2)
	button.Chevron:Show()
	EmoteButton.SetHotkey(button, nil)
	button.Selected:Hide()
	button.Favorite:Hide()
	button.Voice:Hide()
	button.Animated:Hide()
	button.Sequence:Hide()
end

--- Second column of a custom emote row: progress of a sequence, else the start of its text.
local function CustomDetail(entry)
	local playing = ns.Runner:GetPlaying()
	if playing and playing.key == entry.key then
		return L.ROW_PLAYING:format(playing.index, playing.total)
	end
	local nextStep = ns.Runner:PeekStep(entry)
	if nextStep then
		return L.ROW_NEXT_STEP:format(nextStep, entry.stepCount)
	end
	if entry.mode == ns.Custom.MODE.CHAIN then
		return L.ROW_CHAIN_STEPS:format(entry.stepCount)
	end
	return entry.preview or ""
end

local function InitEmote(button, data)
	local entry = data.entry
	local isCustom = entry.kind == "custom"
	-- Dimmed: refused by the game last time, hidden or missing in Forever (shown by search or "show hidden").
	local restricted = not isCustom and ns.db.debug.restricted and ns.db.debug.restricted[entry.token]
	restricted = restricted or ns.Usage.IsHiddenEntry(ns.db, entry)
	Theme.SetFont(button.Name, "bold", 13)
	Theme.SetTextColor(button.Name, restricted and COLOR.muted or COLOR.text, restricted and 0.6 or 1)
	button.Name:ClearAllPoints()
	button.Name:SetPoint("LEFT", NAME_X, 0)
	button.Name:SetText(entry.name)
	button.Glyph:SetTexture(Theme.TexturePath("Glyph" .. ns.Runner:IconFor(entry)))
	Theme.SetColor(button.Glyph, COLOR.muted, restricted and 0.5 or 1)
	button.Glyph:Show()
	if isCustom then
		Theme.SetFont(button.Alias, "body", 11)
		button.Alias:SetText(CustomDetail(entry))
	else
		Theme.SetFont(button.Alias, "mono", 11)
		button.Alias:SetText(entry.aliases[1] or "")
	end
	button.Chevron:Hide()
	EmoteButton.SetHotkey(button, nil)
	button.Selected:SetShown(ns.Panel:IsSelected(data))
	button.Favorite:SetShown(ns.Usage.IsFavorite(ns.db, entry.key))
	button.Voice:SetShown(entry.voice)
	button.Animated:SetShown(entry.animated)
	button.Sequence:SetShown(isCustom and entry.sequence)
	if isCustom and entry.sequence then
		button.Sequence.Icon:SetTexture(Theme.TexturePath(ns.Runner:IsPlaying(entry.key) and "Play" or "Sequence"))
	end

	local leftmost = LayoutFlags(button, { button.Favorite, button.Sequence, button.Voice, button.Animated })
	button.Alias:ClearAllPoints()
	button.Alias:SetPoint("LEFT", button.Name, "RIGHT", 10, 0)
	if leftmost then
		button.Alias:SetPoint("RIGHT", leftmost, "LEFT", -8, 0)
	else
		button.Alias:SetPoint("RIGHT", button, "RIGHT", -8, 0)
	end
end

function EmoteButton.Init(button, data)
	if not button.Name then
		Setup(button)
	end
	button.data = data
	if data.kind == "header" then
		InitHeader(button, data)
	else
		InitEmote(button, data)
	end
end

--- Shows the 1-9 keycap of a row, or hides it when `number` is nil.
function EmoteButton.SetHotkey(button, number)
	button.Hotkey:SetText(number or "")
	button.Keycap:SetShown(number ~= nil)
end

local function AddColoredLine(text, color, wrap)
	local r, g, b = color:GetRGB()
	GameTooltip:AddLine(text, r, g, b, wrap)
end

local function AddGameEmoteLines(entry)
	AddColoredLine(entry.command, COLOR.text)
	if #entry.aliases > 0 then
		AddColoredLine(L.TOOLTIP_ALIASES:format(table.concat(entry.aliases, ", ")), COLOR.muted, true)
	end
	if entry.faction then
		AddColoredLine(L.FLAG_FACTION_ONLY:format(L[FACTION_LABEL_KEYS[entry.faction]]), COLOR.muted)
	end
end

--- One line per step: "2. Bow · bows before %t." (chain steps also show their pause).
local function AddCustomLines(entry)
	local def = entry.def
	AddColoredLine(L["TOOLTIP_MODE_" .. def.mode:upper()], COLOR.muted)
	if (entry.lineCount or 0) > 1 then
		AddColoredLine(L.TOOLTIP_RANDOM_LINES:format(entry.lineCount), COLOR.muted)
	end
	local ctx = ns.Runner:TextContext()
	for index, step in ipairs(def.steps) do
		local parts = {}
		local emote = step.token and ns.catalog and ns.catalog.byToken[step.token]
		if emote then
			parts[#parts + 1] = emote.name
		end
		local sendsText = def.mode ~= ns.Custom.MODE.CHAIN or index == 1
		local text = sendsText and ns.Custom.ResolveText(step, ctx)
		if text then
			parts[#parts + 1] = text
		end
		local line = table.concat(parts, " · ")
		if def.mode == ns.Custom.MODE.CHAIN and step.delay then
			line = L.TOOLTIP_STEP_DELAY:format(step.delay, line)
		end
		if #def.steps > 1 then
			line = index .. ". " .. line
		end
		AddColoredLine(line, COLOR.text, true)
	end
end

function EmoteButton.ShowTooltip(button)
	local data = button.data
	if not data or data.kind ~= "emote" then
		return
	end
	local entry = data.entry
	local isCustom = entry.kind == "custom"
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	GameTooltip_SetTitle(GameTooltip, entry.name)
	if isCustom then
		AddCustomLines(entry)
	else
		AddGameEmoteLines(entry)
	end
	if entry.animated then
		AddColoredLine(L.FLAG_ANIMATED, COLOR.animated)
	end
	if entry.voice then
		AddColoredLine(L.FLAG_VOICE, COLOR.voice)
	end
	local position = ns.Usage.GetFavoritePosition(ns.db, entry.key)
	local keyText = ns.Bindings.GetFavoriteKeyText(position)
	if keyText then
		AddColoredLine(L.TOOLTIP_SHORTCUT:format(keyText), COLOR.accent)
	end
	local inWheels = {}
	for index = 1, ns.Wheels.COUNT do
		local wheel = ns.Wheels.Get(ns.db, index)
		if wheel and ns.Wheels.Find(wheel, entry.key) then
			inWheels[#inWheels + 1] = index
		end
	end
	if #inWheels > 0 then
		AddColoredLine(L.TOOLTIP_IN_WHEELS:format(table.concat(inWheels, ", ")), COLOR.accent)
	end
	if not isCustom and ns.db.debug.restricted and ns.db.debug.restricted[entry.token] then
		GameTooltip:AddLine(L.FLAG_RESTRICTED, 1, 0.3, 0.3, true)
	end
	if not isCustom and ns.Usage.IsUnavailable(entry) then
		AddColoredLine(L.TOOLTIP_NOT_IN_FOREVER, COLOR.warning, true)
	end
	if ns.Usage.IsHidden(ns.db, entry.key) then
		AddColoredLine(L.TOOLTIP_HIDDEN, COLOR.muted)
	end
	if ns.WheelEditor:IsShown() then
		local wheelIndex, slot = ns.WheelEditor:GetTarget()
		Theme.AddTooltipHint(GameTooltip, L.TOOLTIP_CLICK_ASSIGN:format(slot, wheelIndex))
		Theme.AddTooltipHint(GameTooltip, L.TOOLTIP_SHIFT_CLICK_PERFORM)
	elseif ns.Editor:IsShown() then
		if not isCustom then
			Theme.AddTooltipHint(GameTooltip, L.TOOLTIP_CLICK_STEP:format(ns.Editor:GetTargetStep()))
		end
		Theme.AddTooltipHint(GameTooltip, L.TOOLTIP_SHIFT_CLICK_PERFORM)
	else
		Theme.AddTooltipHint(GameTooltip, L.TOOLTIP_CLICK)
		Theme.AddTooltipHint(GameTooltip, L.TOOLTIP_SHIFT_CLICK)
	end
	if ns.Panel:CanReorder(data) then
		Theme.AddTooltipHint(GameTooltip, L.TOOLTIP_DRAG_REORDER)
	end
	Theme.AddTooltipHint(GameTooltip, L.TOOLTIP_RIGHT_CLICK)
	GameTooltip:Show()
end
