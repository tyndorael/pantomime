-- Main emote panel: tabs, search, ScrollBox list, keyboard control and target header.
-- Built lazily the first time it is opened.
--
-- Keyboard model: the search box takes focus when the panel opens (so keys do not move the character).
--   typing filters | Up/Down move the selection | Enter performs it (Shift+Enter keeps the panel open)
--   1-9 perform the numbered visible rows (emote names never contain digits) | ESC closes.
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local COLOR = Theme.COLOR

local Grid = ns.Grid

local Panel = {}
ns.Panel = Panel

local FRAME_NAME = "PantomimeFrame"
local DEFAULT_WIDTH, DEFAULT_HEIGHT = 460, 560
local MIN_WIDTH, MIN_HEIGHT = 400, 380
local PAD = 14 -- inner margin
local TITLE_HEIGHT = 50
local FOOTER_HEIGHT = 32
local MAX_WIDTH, MAX_HEIGHT = 800, 1000
local MAX_HOTKEYS = 9

local TABS = {
	{ id = "FAVORITES", label = "TAB_FAVORITES", empty = "EMPTY_FAVORITES" },
	{ id = "RECENT", label = "TAB_RECENT", empty = "EMPTY_RECENT" },
	{ id = "ANIMATED", label = "TAB_ANIMATED", empty = "EMPTY_LIST" },
	{ id = "VOICE", label = "TAB_VOICE", empty = "EMPTY_LIST" },
	{ id = "ALL", label = "TAB_ALL", empty = "EMPTY_LIST" },
	{ id = "CUSTOM", label = "TAB_CUSTOM", empty = "EMPTY_CUSTOM" },
}
local TAB_INDEX = {}
for index, tab in ipairs(TABS) do
	TAB_INDEX[tab.id] = index
end

local frame -- created on first use
local state = {
	tab = "FAVORITES",
	query = "",
	selected = 0, -- rowIndex of the selected emote row
	rowEntries = {}, -- rowIndex -> catalog entry
	hotkeys = {}, -- 1..9 -> catalog entry of the numbered visible rows
	elements = {}, -- what the ScrollBox shows: list rows, or headers + tile rows in the grid view
	stride = 1, -- tiles per row in the grid view
}

local function IsGrid()
	return ns.db.settings.viewMode == "grid"
end

local function Clamp(value, minValue, maxValue)
	return math.max(minValue, math.min(maxValue, value))
end

-- Position and size ------------------------------------------------------------------------------------

local function SavePosition(self)
	local point, _, relativePoint, x, y = self:GetPoint(1)
	if point then
		ns.db.panel.point = { point, relativePoint, x, y }
	end
end

local function SaveSize(self)
	ns.db.panel.width, ns.db.panel.height = self:GetSize()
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

local function RestoreSize(self)
	local width = tonumber(ns.db.panel.width) or DEFAULT_WIDTH
	local height = tonumber(ns.db.panel.height) or DEFAULT_HEIGHT
	self:SetSize(Clamp(width, MIN_WIDTH, MAX_WIDTH), Clamp(height, MIN_HEIGHT, MAX_HEIGHT))
end

local function MoveToCursor(self)
	local x, y = GetCursorPosition()
	local scale = self:GetEffectiveScale()
	self:ClearAllPoints()
	self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
end

-- List contents ----------------------------------------------------------------------------------------

--- Applies the "sort by" setting to a browsing list (favorites, recents and search keep their own order).
local function Sorted(entries)
	if ns.db.settings.sortMode == "usage" then
		return ns.Usage.SortByUse(ns.charDB, entries)
	end
	return entries
end

--- Browsing tabs (Animated, Voice, All) leave hidden emotes out unless the player shows them.
local function Browsable(entries)
	if ns.db.settings.showHidden then
		return entries
	end
	return ns.Usage.WithoutHidden(ns.db, entries)
end

local function AddEntries(elements, entries)
	for _, entry in ipairs(entries) do
		elements[#elements + 1] = { kind = "emote", entry = entry }
	end
end

--- "All" tab: game emotes by category, each category followed by the custom emotes filed under it.
local function BuildAllTab(elements, catalog)
	local byCategory = {}
	local function File(entry)
		local list = byCategory[entry.category]
		if not list then
			list = {}
			byCategory[entry.category] = list
		end
		list[#list + 1] = entry
	end
	for _, entry in ipairs(Browsable(catalog.list)) do
		File(entry)
	end
	for _, entry in ipairs(ns.Runner:GetCustomList()) do
		File(entry)
	end
	for _, category in ipairs(ns.Data.CATEGORY_ORDER) do
		local entries = byCategory[category]
		if entries then
			local collapsed = ns.db.panel.collapsed[category] == true
			elements[#elements + 1] = { kind = "header", category = category, count = #entries, collapsed = collapsed }
			if not collapsed then
				AddEntries(elements, Sorted(entries))
			end
		end
	end
end

local function IsAnimated(entry)
	return entry.animated
end

local function IsVoice(entry)
	return entry.voice
end

local function BuildElements()
	local elements = {}
	local catalog = ns.catalog
	if catalog then
		if state.query ~= "" then
			-- Custom emotes first: the player named them, so a match is most likely what they want.
			AddEntries(elements, ns.Custom.Search(ns.Runner:GetCustomList(), state.query))
			AddEntries(elements, ns.Catalog.Search(catalog, state.query))
		elseif state.tab == "FAVORITES" then
			AddEntries(elements, ns.Runner:ForKeys(ns.db.favorites))
		elseif state.tab == "RECENT" then
			AddEntries(elements, ns.Runner:ForKeys(ns.charDB.recent))
		elseif state.tab == "CUSTOM" then
			AddEntries(elements, Sorted(ns.Runner:GetCustomList()))
		elseif state.tab == "ANIMATED" then
			AddEntries(elements, Sorted(Browsable(ns.Catalog.Filter(catalog, IsAnimated))))
		elseif state.tab == "VOICE" then
			AddEntries(elements, Sorted(Browsable(ns.Catalog.Filter(catalog, IsVoice))))
		else
			BuildAllTab(elements, catalog)
		end
	end

	wipe(state.rowEntries)
	for _, element in ipairs(elements) do
		if element.kind == "emote" then
			local rowIndex = #state.rowEntries + 1
			element.rowIndex = rowIndex
			state.rowEntries[rowIndex] = element.entry
		end
	end
	return elements
end

local function UpdateEmptyText(count)
	if count > 0 then
		frame.EmptyText:Hide()
		return
	end
	local text
	if not ns.catalog then
		text = L.EMPTY_NOT_READY
	elseif state.query ~= "" then
		text = L.EMPTY_SEARCH:format(state.query)
	else
		text = L[TABS[TAB_INDEX[state.tab]].empty]
	end
	frame.EmptyText:SetText(text)
	frame.EmptyText:Show()
end

--- Calls func(cell) for every emote shown: list rows, or the tiles of the grid rows.
local function ForEachCell(func)
	frame.ScrollBox:ForEachFrame(function(element)
		if element.tiles then
			if element.data and element.data.kind == "tiles" then
				ns.EmoteTile.ForEachTile(element, func)
			end
		elseif element.data and element.data.kind == "emote" then
			func(element)
		end
	end)
end

--- Numbers the first fully visible emotes 1..9 and remembers which entry each number runs.
local function UpdateHotkeys()
	wipe(state.hotkeys)
	if not frame then
		return
	end
	local box = frame.ScrollBox
	local top, bottom = box:GetTop(), box:GetBottom()
	local visible = {}
	ForEachCell(function(button)
		ns.EmoteButton.SetHotkey(button, nil)
		local rowTop, rowBottom = button:GetTop(), button:GetBottom()
		if top and rowTop and rowTop <= top + 1 and rowBottom >= bottom - 1 then
			visible[#visible + 1] = button
		end
	end)
	table.sort(visible, function(a, b)
		return a.data.rowIndex < b.data.rowIndex
	end)
	for i = 1, math.min(MAX_HOTKEYS, #visible) do
		ns.EmoteButton.SetHotkey(visible[i], i)
		state.hotkeys[i] = visible[i].data.entry
	end
end

local function UpdateSelectionVisuals()
	ForEachCell(function(button)
		button.Selected:SetShown(Panel:IsSelected(button.data))
	end)
end

local function UpdateTarget()
	if not frame then
		return
	end
	if UnitExists("target") then
		Theme.SetTextColor(frame.TargetName, COLOR.text)
		frame.TargetName:SetText(UnitName("target"))
	else
		Theme.SetTextColor(frame.TargetName, COLOR.muted)
		frame.TargetName:SetText(L.NO_TARGET)
	end
end

-- Context menu -----------------------------------------------------------------------------------------

--- The favorites (their order, or whether one is hidden) changed: the list and the emote bar show them.
local function FavoritesChanged()
	Panel:Refresh(true)
	ns.Events:Fire("PANTOMIME_FAVORITES_CHANGED")
end

--- "Favorite shortcut" submenu: favorite shortcut N performs favorites[N], so assigning = moving there.
local function AddShortcutMenu(root, entry)
	local Usage = ns.Usage
	local submenu = root:CreateButton(L.MENU_SHORTCUT)
	local isFavorite = Usage.IsFavorite(ns.db, entry.key)
	local reachable = #ns.db.favorites + (isFavorite and 0 or 1)
	for position = 1, math.min(ns.Bindings.FAVORITE_COUNT, reachable) do
		local keyText = ns.Bindings.GetFavoriteKeyText(position)
		local label = keyText and L.MENU_SHORTCUT_N_KEY:format(position, keyText) or L.MENU_SHORTCUT_N:format(position)
		submenu:CreateRadio(label, function()
			return Usage.GetFavoritePosition(ns.db, entry.key) == position
		end, function()
			Usage.SetFavoritePosition(ns.db, entry.key, position)
			FavoritesChanged()
		end)
	end
end

--- "Wheels" submenu: per wheel, toggle this emote, pick the slot count, open or empty the wheel.
local function AddWheelsMenu(root, entry)
	local Wheels = ns.Wheels
	local submenu = root:CreateButton(L.MENU_WHEELS)
	for index = 1, Wheels.COUNT do
		local wheelMenu = submenu:CreateButton(L.WHEEL_TITLE:format(index))
		wheelMenu:CreateCheckbox(L.MENU_IN_THIS_WHEEL, function()
			local wheel = Wheels.Get(ns.db, index)
			return wheel ~= nil and Wheels.Find(wheel, entry.key) ~= nil
		end, function()
			local wheel = Wheels.Get(ns.db, index, true)
			if Wheels.Find(wheel, entry.key) then
				Wheels.Remove(wheel, entry.key)
			elseif not Wheels.Add(wheel, entry.key) then
				ns.Print(L.WHEEL_FULL:format(index))
			end
		end)
		wheelMenu:CreateDivider()
		wheelMenu:CreateTitle(L.MENU_WHEEL_SLOTS)
		for _, size in ipairs(Wheels.SIZES) do
			wheelMenu:CreateRadio(tostring(size), function()
				local wheel = Wheels.Get(ns.db, index)
				return (wheel and wheel.size or Wheels.DEFAULT_SIZE) == size
			end, function()
				Wheels.SetSize(Wheels.Get(ns.db, index, true), size)
			end)
		end
		wheelMenu:CreateDivider()
		wheelMenu:CreateButton(L.MENU_WHEEL_OPEN, function()
			ns.Wheel:Open(index, "click")
		end)
		wheelMenu:CreateButton(L.MENU_WHEEL_CLEAR, function()
			local wheel = Wheels.Get(ns.db, index)
			if wheel then
				Wheels.Clear(wheel)
			end
		end)
	end
	submenu:CreateDivider()
	submenu:CreateButton(L.MENU_EDIT_WHEELS, function()
		ns.WheelEditor:Open()
	end)
end

--- Edit / duplicate / delete for a custom emote. Deleting needs a second click in a submenu.
local function AddCustomMenu(root, entry)
	local Custom = ns.Custom
	root:CreateButton(L.MENU_EDIT_CUSTOM, function()
		ns.Editor:Open(entry.def)
	end)
	root:CreateButton(L.MENU_DUPLICATE_CUSTOM, function()
		local copy = Custom.Duplicate(Custom.GetStore(ns.db), entry.id, L.CUSTOM_COPY_NAME:format(entry.name))
		if copy then
			ns.Runner:RebuildCustom()
		else
			ns.Print(L.EDITOR_ERROR_FULL)
		end
	end)
	local delete = root:CreateButton(L.MENU_DELETE_CUSTOM)
	delete:CreateButton(L.MENU_DELETE_CONFIRM:format(entry.name), function()
		if ns.Runner:IsPlaying(entry.key) then
			ns.Runner:Stop()
		end
		Custom.Remove(Custom.GetStore(ns.db), entry.id)
		Custom.ForgetKey(ns.db, ns.charDB, entry.key)
		ns.Runner:RebuildCustom()
		ns.Print(L.CUSTOM_DELETED:format(entry.name))
	end)
end

local function OpenContextMenu(owner, entry)
	local key = entry.key
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(entry.name)
		if entry.kind == "custom" then
			AddCustomMenu(root, entry)
			root:CreateDivider()
		end
		local isFavorite = ns.Usage.IsFavorite(ns.db, key)
		root:CreateButton(isFavorite and L.MENU_REMOVE_FAVORITE or L.MENU_ADD_FAVORITE, function()
			ns.Usage.SetFavorite(ns.db, key, not isFavorite)
			FavoritesChanged()
		end)
		if isFavorite and state.tab == "FAVORITES" and state.query == "" then
			root:CreateButton(L.MENU_MOVE_UP, function()
				if ns.Usage.MoveFavorite(ns.db, key, -1) then
					FavoritesChanged()
				end
			end)
			root:CreateButton(L.MENU_MOVE_DOWN, function()
				if ns.Usage.MoveFavorite(ns.db, key, 1) then
					FavoritesChanged()
				end
			end)
		end
		AddShortcutMenu(root, entry)
		AddWheelsMenu(root, entry)
		if entry.kind == "emote" then
			root:CreateDivider()
			root:CreateButton(L.MENU_NEW_CUSTOM_FROM, function()
				ns.Editor:Open(nil, { token = entry.token })
			end)
			root:CreateButton(L.MENU_PUT_IN_CHAT, function()
				ChatFrameUtil.OpenChat(entry.command .. " ")
			end)
			local isHidden = ns.Usage.IsHidden(ns.db, key)
			root:CreateButton(isHidden and L.MENU_UNHIDE or L.MENU_HIDE, function()
				ns.Usage.SetHidden(ns.db, key, not isHidden)
				if not isHidden then
					ns.Print(L.HIDDEN_DONE:format(entry.name))
				end
				FavoritesChanged()
			end)
		end
	end)
end

-- Search box -------------------------------------------------------------------------------------------

local function OnSearchTextChanged(editBox, userInput)
	local text = editBox:GetText() or ""
	if userInput then
		local digit = text:match("[1-9]")
		if digit then
			-- Digits are hotkeys, never part of a search: strip them and run the numbered row.
			editBox:SetText((text:gsub("[1-9]", "")))
			local entry = state.hotkeys[tonumber(digit)]
			if entry then
				Panel:PerformEntry(entry, IsShiftKeyDown())
			end
			return
		end
	end
	if text ~= state.query then
		state.query = text
		state.selected = 1
		Panel:Refresh(false)
	end
end

local function OnSearchEnterPressed()
	Panel:PerformSelected(IsShiftKeyDown())
end

local function OnSearchEscapePressed(editBox)
	editBox:ClearFocus()
	Panel:Close()
end

local function OnSearchArrowPressed(_, key)
	if key == "UP" then
		Panel:MoveSelection(-1)
	elseif key == "DOWN" then
		Panel:MoveSelection(1)
	elseif IsGrid() and key == "LEFT" then
		-- The search box cursor moves as well; harmless, and the selection is what the grid needs.
		Panel:MoveSelectionBy(-1)
	elseif IsGrid() and key == "RIGHT" then
		Panel:MoveSelectionBy(1)
	end
end

-- Frame construction -----------------------------------------------------------------------------------

local function OnDragStart(self)
	self:StartMoving()
end

local function OnDragStop(self)
	self:StopMovingOrSizing()
	SavePosition(self)
end

local function OnShow(self)
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN)
	self.SearchBox:SetText("")
	state.query = ""
	state.selected = 1
	UpdateTarget()
	Panel:Refresh(false)
	self.SearchBox:SetFocus()
end

local function OnHide(self)
	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE)
	self.SearchBox:ClearFocus()
	ns.FavoriteDrag:Cancel()
	GameTooltip:Hide()
	-- The editors change what a click does; never leave them silently on for the next time.
	ns.WheelEditor:Close()
	ns.Editor:Close()
	ns.Preview:Release()
end

--- Square title bar button with a tooltip (title + instruction line).
local function CreateTitleButton(f, iconName, iconSize, title, instruction, onClick)
	local button = Theme.CreateIconButton(f, iconName, 26, iconSize)
	button:SetScript("OnClick", onClick)
	button:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip_SetTitle(GameTooltip, title)
		Theme.AddTooltipHint(GameTooltip, instruction)
		GameTooltip:Show()
	end)
	button:HookScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	return button
end

local function CreateTitleBar(f)
	local badge = CreateFrame("Frame", nil, f)
	badge:SetSize(26, 26)
	badge:SetPoint("TOPLEFT", PAD, -12)
	Theme.CreateRounded(badge, "ARTWORK", 0, 8, COLOR.accent)
	local logo = Theme.CreateIcon(badge, "Logo", 18, COLOR.ground, "OVERLAY")
	logo:SetPoint("CENTER")

	local title = Theme.CreateText(f, "display", 16)
	title:SetPoint("LEFT", badge, "RIGHT", 10, 0)
	title:SetText(L.ADDON_TITLE)

	local close = Theme.CreateIconButton(f, "Close", 26, 14)
	close:SetPoint("TOPRIGHT", -12, -12)
	close:SetScript("OnClick", function()
		Panel:Close()
	end)

	-- Opens the wheel editor drawer. The icon stays mint while the editor is open.
	local wheels = Theme.CreateIconButton(f, "Wheel", 26, 16)
	wheels:SetPoint("RIGHT", close, "LEFT", -6, 0)
	wheels:SetScript("OnClick", function()
		ns.WheelEditor:Toggle()
	end)
	wheels:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip_SetTitle(GameTooltip, L.WHEEL_EDITOR_TITLE)
		Theme.AddTooltipHint(GameTooltip, L.WHEEL_EDITOR_BUTTON_TOOLTIP)
		GameTooltip:Show()
	end)
	wheels:HookScript("OnLeave", function(self)
		GameTooltip:Hide()
		Panel:UpdateWheelsButton()
	end)
	f.WheelsButton = wheels

	-- Shows or hides the emote bar. The icon stays mint while the bar is on.
	local bar = CreateTitleButton(f, "Bar", 16, L.BAR_TITLE, L.BINDING_TOGGLE_BAR, function()
		ns.EmoteBar:SetEnabled(not ns.EmoteBar:IsEnabled()) -- no chat line: the icon shows the state
	end)
	bar:SetPoint("RIGHT", wheels, "LEFT", -6, 0)
	bar:HookScript("OnLeave", function()
		Panel:UpdateBarButton()
	end)
	f.BarButton = bar

	local share = CreateTitleButton(f, "Share", 15, L.SHARE_BUTTON_TITLE, L.SHARE_BUTTON_TOOLTIP, function(self)
		MenuUtil.CreateContextMenu(self, function(_, root)
			root:CreateButton(L.SHARE_EXPORT_TITLE, function()
				ns.ShareDialog:Open("export")
			end)
			root:CreateButton(L.SHARE_IMPORT_TITLE, function()
				ns.ShareDialog:Open("import")
			end)
		end)
	end)
	share:SetPoint("RIGHT", bar, "LEFT", -6, 0)

	local new = CreateTitleButton(f, "Plus", 14, L.EDITOR_TITLE_NEW, L.NEW_CUSTOM_TOOLTIP, function()
		ns.Editor:Open()
	end)
	new:SetPoint("RIGHT", share, "LEFT", -6, 0)

	-- List/grid toggle: the icon shows the view a click switches to.
	local view = Theme.CreateIconButton(f, "ViewGrid", 26, 15)
	view:SetPoint("RIGHT", new, "LEFT", -6, 0)
	view:SetScript("OnClick", function()
		Panel:SetViewMode(IsGrid() and "list" or "grid")
	end)
	view:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip_SetTitle(GameTooltip, IsGrid() and L.VIEW_LIST or L.VIEW_GRID)
		Theme.AddTooltipHint(GameTooltip, L.VIEW_TOGGLE_TOOLTIP)
		GameTooltip:Show()
	end)
	view:HookScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	f.ViewButton = view

	local divider = f:CreateTexture(nil, "ARTWORK")
	divider:SetHeight(1)
	divider:SetPoint("TOPLEFT", 1, -TITLE_HEIGHT)
	divider:SetPoint("TOPRIGHT", -1, -TITLE_HEIGHT)
	divider:SetColorTexture(COLOR.line:GetRGBA())
end

local function CreateTargetHeader(f)
	local dot = Theme.CreateCircle(f, 7, "ARTWORK", 0, COLOR.voice)
	dot:ClearAllPoints()
	dot:SetPoint("TOPLEFT", PAD + 1, -TITLE_HEIGHT - 15)

	local label = Theme.CreateText(f, "body", 12, COLOR.muted)
	label:SetPoint("LEFT", dot, "RIGHT", 8, 0)
	label:SetText(L.TARGET_LABEL)
	f.TargetLabel = label

	local name = Theme.CreateText(f, "bold", 12)
	name:SetPoint("LEFT", label, "RIGHT", 6, 0)
	name:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	f.TargetName = name
end

local function UpdateSearchVisuals(search)
	local hasText = (search:GetText() or "") ~= ""
	search.Instructions:SetShown(not hasText)
	search.ClearButton:SetShown(hasText)
	local focused = search:HasFocus()
	Theme.SetColor(search.Border, focused and COLOR.accent or COLOR.line)
end

local function CreateSearchBox(f)
	local search = CreateFrame("EditBox", nil, f)
	search:SetHeight(34)
	search:SetPoint("TOPLEFT", PAD, -TITLE_HEIGHT - 32)
	search:SetPoint("TOPRIGHT", -PAD, -TITLE_HEIGHT - 32)
	search:SetAutoFocus(false)
	search:SetMaxLetters(40)
	search:SetTextInsets(34, 34, 0, 0)
	Theme.SetFont(search, "body", 13)
	search:SetTextColor(COLOR.text:GetRGB())
	local fill, border = Theme.CreateBox(search, 8, COLOR.ground, COLOR.line)
	search.Fill = fill
	search.Border = border

	local icon = Theme.CreateIcon(search, "Search", 16, COLOR.muted)
	icon:SetPoint("LEFT", 11, 0)

	local instructions = Theme.CreateText(search, "body", 13, COLOR.muted)
	instructions:SetPoint("LEFT", 34, 0)
	instructions:SetPoint("RIGHT", -34, 0)
	instructions:SetJustifyH("LEFT")
	instructions:SetWordWrap(false)
	instructions:SetText(L.SEARCH_PLACEHOLDER)
	search.Instructions = instructions

	local clear = Theme.CreateIconButton(search, "Close", 22, 12)
	clear:SetPoint("RIGHT", -6, 0)
	clear:SetScript("OnClick", function()
		search:SetText("")
		search:SetFocus()
	end)
	search.ClearButton = clear

	search:SetScript("OnTextChanged", function(self, userInput)
		OnSearchTextChanged(self, userInput)
		UpdateSearchVisuals(self)
	end)
	search:SetScript("OnEditFocusGained", UpdateSearchVisuals)
	search:SetScript("OnEditFocusLost", UpdateSearchVisuals)
	search:SetScript("OnEnterPressed", OnSearchEnterPressed)
	search:SetScript("OnEscapePressed", OnSearchEscapePressed)
	search:SetScript("OnArrowPressed", OnSearchArrowPressed)
	UpdateSearchVisuals(search)
	f.SearchBox = search
end

local function UpdateTabs()
	frame.TabTrack:SetSelected(TAB_INDEX[state.tab])
end

local function CreateTabs(f)
	local labels = {}
	for index, tab in ipairs(TABS) do
		labels[index] = L[tab.label]
	end
	local track = Theme.CreateSegmented(f, labels, function(index)
		Panel:SelectTab(TABS[index].id)
	end)
	track:SetPoint("TOPLEFT", f.SearchBox, "BOTTOMLEFT", 0, -10)
	track:SetPoint("TOPRIGHT", f.SearchBox, "BOTTOMRIGHT", 0, -10)
	f.TabTrack = track
end

local function CreateList(f)
	local area = CreateFrame("Frame", nil, f)
	area:SetPoint("TOPLEFT", f.TabTrack, "BOTTOMLEFT", 0, -10)
	area:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD + 4, FOOTER_HEIGHT)
	f.ListArea = area

	local scrollBox = CreateFrame("Frame", nil, area, "WowScrollBoxList")
	scrollBox:SetPoint("TOPLEFT")
	scrollBox:SetPoint("BOTTOMRIGHT", -14, 0)

	local scrollBar = CreateFrame("EventFrame", nil, area, "MinimalScrollBar")
	scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 4, 0)
	scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 4, 0)
	Theme.SkinScrollBar(scrollBar)

	-- One linear view for both layouts: list rows and headers are Buttons, a grid row is a Frame of tiles.
	local view = CreateScrollBoxListLinearView()
	view:SetElementFactory(function(factory, data)
		if data.kind == "tiles" then
			factory("Frame", ns.EmoteTile.InitRow)
		else
			factory("Button", ns.EmoteButton.Init)
		end
	end)
	view:SetElementExtentCalculator(function(_, data)
		if data.kind == "tiles" then
			return ns.EmoteTile.HEIGHT + Grid.GAP
		end
		return ns.EmoteButton.ROW_HEIGHT
	end)
	ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)

	-- Resizing the panel: re-chunk when the number of columns changes, else just stretch the tiles.
	scrollBox:HookScript("OnSizeChanged", function(self, width)
		if not IsGrid() or not Panel:IsShown() then
			return
		end
		if Grid.Stride(width) ~= state.stride then
			Panel:Refresh(true)
		else
			self:ForEachFrame(ns.EmoteTile.LayoutRow)
		end
	end)

	local events = ScrollBoxListMixin.Event
	for _, event in ipairs({ events.OnLayout, events.OnScroll, events.OnDataRangeChanged }) do
		scrollBox:RegisterCallback(event, UpdateHotkeys, Panel)
	end

	local empty = Theme.CreateText(area, "body", 13, COLOR.muted)
	empty:SetPoint("TOPLEFT", 20, -36)
	empty:SetPoint("TOPRIGHT", -20, -36)
	empty:SetJustifyH("CENTER")
	empty:SetSpacing(4)
	empty:Hide()

	f.ScrollBox = scrollBox
	f.ScrollBar = scrollBar
	f.EmptyText = empty
end

local function CreateFooter(f)
	local hint = Theme.CreateText(f, "body", 11, COLOR.muted)
	hint:SetPoint("BOTTOMLEFT", PAD, 11)
	hint:SetPoint("BOTTOMRIGHT", -30, 11)
	hint:SetJustifyH("LEFT")
	hint:SetWordWrap(false)
	f.Hint = hint
end

--- Footer hint and title bar icon for the current view.
local function UpdateViewVisuals()
	frame.Hint:SetText(IsGrid() and L.PANEL_HINT_GRID or L.PANEL_HINT)
	frame.ViewButton.Icon:SetTexture(Theme.TexturePath(IsGrid() and "ViewList" or "ViewGrid"))
end

local function CreateResizeGrip(f)
	local grip = CreateFrame("Button", nil, f)
	grip:SetSize(18, 18)
	grip:SetPoint("BOTTOMRIGHT", -5, 5)
	grip:SetFrameLevel(f:GetFrameLevel() + 10)
	local icon = Theme.CreateIcon(grip, "Grip", 16, COLOR.line)
	icon:SetPoint("CENTER")
	grip:SetScript("OnEnter", function()
		Theme.SetColor(icon, COLOR.muted)
	end)
	grip:SetScript("OnLeave", function()
		Theme.SetColor(icon, COLOR.line)
	end)
	grip:SetScript("OnMouseDown", function()
		f:StartSizing("BOTTOMRIGHT")
	end)
	grip:SetScript("OnMouseUp", function()
		f:StopMovingOrSizing()
		SaveSize(f)
		SavePosition(f)
	end)
end

local function Create()
	local f = CreateFrame("Frame", FRAME_NAME, UIParent)
	f:Hide()
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:SetResizable(true)
	f:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT, MAX_WIDTH, MAX_HEIGHT)
	f:EnableMouse(true)
	-- We persist position and size ourselves in PantomimeDB; keep the client's layout cache out of it.
	f:SetDontSavePosition(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", OnDragStart)
	f:SetScript("OnDragStop", OnDragStop)

	Theme.CreateShadow(f)
	Theme.CreateBox(f, 16, COLOR.surface, COLOR.line)

	CreateTitleBar(f)
	CreateTargetHeader(f)
	CreateSearchBox(f)
	CreateTabs(f)
	CreateList(f)
	CreateFooter(f)
	CreateResizeGrip(f)

	f:SetScript("OnShow", OnShow)
	f:SetScript("OnHide", OnHide)

	-- ESC closes the panel when the search box is not focused.
	tinsert(UISpecialFrames, FRAME_NAME)

	return f
end

local function GetFrame()
	if not frame then
		frame = Create()
		RestoreSize(frame)
		RestorePosition(frame)
		Panel:ApplyScale()
		state.tab = TAB_INDEX[ns.db.settings.lastTab] and ns.db.settings.lastTab or "FAVORITES"
		UpdateTabs()
		UpdateViewVisuals()
		Panel:UpdateBarButton()
	end
	return frame
end

-- Public API -------------------------------------------------------------------------------------------

function Panel:IsShown()
	return frame ~= nil and frame:IsShown()
end

function Panel:IsSelected(data)
	return data.rowIndex ~= nil and data.rowIndex == state.selected
end

--- Rebuilds the list. retainScroll keeps the scroll position (e.g. after toggling a favorite).
function Panel:Refresh(retainScroll)
	if not frame then
		return
	end
	local elements = BuildElements()
	if IsGrid() then
		state.stride = Grid.Stride(frame.ScrollBox:GetWidth())
		elements = Grid.Chunk(elements, state.stride)
	end
	state.elements = elements
	local count = #state.rowEntries
	state.selected = Clamp(state.selected, math.min(1, count), count)
	local scrollMode = retainScroll and ScrollBoxConstants.RetainScrollPosition
		or ScrollBoxConstants.DiscardScrollPosition
	frame.ScrollBox:SetDataProvider(CreateDataProvider(elements), scrollMode)
	UpdateEmptyText(#elements)
	UpdateHotkeys()
end

--- "list" or "grid". Keeps the selected emote and scrolls back to it.
function Panel:SetViewMode(mode)
	if mode ~= "grid" then
		mode = "list"
	end
	ns.db.settings.viewMode = mode
	if not frame then
		return
	end
	UpdateViewVisuals()
	self:Refresh(false)
	self:MoveSelectionBy(0)
end

function Panel:SelectTab(id)
	if not TAB_INDEX[id] then
		id = "FAVORITES"
	end
	state.tab = id
	ns.db.settings.lastTab = id
	if not frame then
		return
	end
	UpdateTabs()
	ns.FavoriteDrag:Cancel()
	state.query = ""
	state.selected = 1
	frame.SearchBox:SetText("")
	self:Refresh(false)
end

--- Selects rowIndex `index` and scrolls its row (or its tile row) into view.
local function Select(index)
	local count = #state.rowEntries
	if not frame or count == 0 then
		return
	end
	state.selected = Clamp(index, 1, count)
	UpdateSelectionVisuals()
	local selected = state.selected
	frame.ScrollBox:ScrollToElementDataByPredicate(function(data)
		if data.kind == "tiles" then
			return selected >= data.first and selected <= data.last
		end
		return data.rowIndex == selected
	end, ScrollBoxConstants.AlignNearest)
end

--- Up (-1) / Down (+1): the previous or next row; in the grid, the same column of the next tile row.
function Panel:MoveSelection(delta)
	if IsGrid() then
		Select(Grid.MoveVertical(state.elements, state.selected, delta))
	else
		Select(state.selected + delta)
	end
end

--- Moves the selection by `delta` emotes in keyboard order (Left/Right in the grid).
function Panel:MoveSelectionBy(delta)
	Select(state.selected + delta)
end

-- Reordering favorites by drag and drop (UI/FavoriteDrag.lua) ----------------------------------------

--- Only the Favorites tab, unfiltered, shows the favorites in their own order.
function Panel:CanReorder(data)
	return frame ~= nil and state.tab == "FAVORITES" and state.query == "" and data ~= nil and data.kind == "emote"
end

function Panel:OnCellDragStart(cell)
	if not self:CanReorder(cell.data) then
		return
	end
	GameTooltip:Hide()
	ns.Preview:Hide()
	ns.FavoriteDrag:Start(frame, cell)
end

function Panel:ForEachVisibleCell(func)
	if frame then
		ForEachCell(func)
	end
end

function Panel:GetScrollBox()
	return frame and frame.ScrollBox
end

function Panel:IsGridView()
	return IsGrid()
end

--- Moves favorite `key` next to `targetKey` and keeps it selected. Favorite shortcut N follows the order.
function Panel:DropFavorite(key, targetKey, after)
	if not ns.Usage.MoveFavoriteTo(ns.db, key, targetKey, after) then
		return
	end
	ns.Events:Fire("PANTOMIME_FAVORITES_CHANGED")
	if not self:IsShown() then
		return
	end
	self:Refresh(true)
	for rowIndex, entry in ipairs(state.rowEntries) do
		if entry.key == key then
			Select(rowIndex)
			break
		end
	end
end

--- Performs an emote from a click or key press (hardware event). keepOpen comes from Shift.
-- While the wheel editor is open, the same click/Enter/1-9 put the emote in the selected wheel slot
-- instead; Shift still performs it.
-- The custom emote editor works the same way: a click puts the game emote in the current step.
-- A step sequence keeps the panel open, since the next press runs its next step.
function Panel:PerformEntry(entry, keepOpen)
	if ns.WheelEditor:IsShown() and not keepOpen then
		ns.WheelEditor:Assign(entry)
		return
	end
	if ns.Editor:IsShown() and not keepOpen then
		if not ns.Editor:AssignEmote(entry) then
			ns.Print(L.EDITOR_CUSTOM_NOT_STEP)
		end
		return
	end
	local Result = ns.Performer.Result
	local result = ns.Runner:Perform(entry, { fromHardwareEvent = true })
	local isStepSequence = entry.kind == "custom" and entry.mode == ns.Custom.MODE.STEPS
	if result == Result.OK and ns.db.settings.closeAfterPerform and not keepOpen and not isStepSequence then
		self:Close()
	elseif result == Result.OK or result == Result.RESTRICTED then
		self:Refresh(true)
	end
end

function Panel:PerformSelected(keepOpen)
	local entry = state.rowEntries[state.selected]
	if entry then
		self:PerformEntry(entry, keepOpen)
	end
end

function Panel:OnRowClick(button, mouseButton)
	local data = button.data
	if not data then
		return
	end
	if data.kind == "header" then
		local collapsed = ns.db.panel.collapsed
		collapsed[data.category] = not collapsed[data.category] or nil
		self:Refresh(true)
	elseif mouseButton == "RightButton" then
		OpenContextMenu(button, data.entry)
	else
		state.selected = data.rowIndex
		self:PerformEntry(data.entry, IsShiftKeyDown())
	end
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

--- Paints the title bar wheel button mint while the editor is open.
function Panel:UpdateWheelsButton()
	if frame then
		Theme.SetColor(frame.WheelsButton.Icon, ns.WheelEditor:IsShown() and COLOR.accent or COLOR.muted)
	end
end

--- Paints the title bar emote bar button mint while the bar is on (EmoteBar:Update calls it on every change).
function Panel:UpdateBarButton()
	if frame then
		Theme.SetColor(frame.BarButton.Icon, ns.EmoteBar:IsEnabled() and COLOR.accent or COLOR.muted)
	end
end

--- Frame the editor drawers dock to (created on demand).
function Panel:GetFrame()
	return GetFrame()
end

local DRAWER_GAP = 8

--- Docks a drawer to the panel's right side, or to its left when the right side would run off the screen.
function Panel:DockDrawer(drawer, width)
	local panel = GetFrame()
	drawer:ClearAllPoints()
	local panelRight = (panel:GetRight() or 0) * panel:GetEffectiveScale()
	local needed = (width + DRAWER_GAP) * drawer:GetEffectiveScale()
	local screenRight = UIParent:GetRight() * UIParent:GetEffectiveScale()
	if panelRight + needed <= screenRight then
		drawer:SetPoint("TOPLEFT", panel, "TOPRIGHT", DRAWER_GAP, 0)
	else
		drawer:SetPoint("TOPRIGHT", panel, "TOPLEFT", -DRAWER_GAP, 0)
	end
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

--- Forgets the saved position, size and scale.
function Panel:ResetLayout()
	ns.db.panel.point = nil
	ns.db.panel.width = nil
	ns.db.panel.height = nil
	ns.db.settings.scale = 1
	if frame then
		self:ApplyScale()
		RestoreSize(frame)
		RestorePosition(frame)
	end
end

ns.Events:On("PLAYER_TARGET_CHANGED", function()
	if Panel:IsShown() then
		UpdateTarget()
	end
end)

local function RefreshIfShown()
	if Panel:IsShown() then
		Panel:Refresh(true)
	end
end

ns.Events:On("PANTOMIME_READY", RefreshIfShown)
ns.Events:On("PANTOMIME_CUSTOM_CHANGED", RefreshIfShown)
-- An emote was refused (dimmed) or worked again after a refusal (undimmed).
ns.Events:On("PANTOMIME_RESTRICTED_CHANGED", RefreshIfShown)
-- Step labels ("step 2/4") and the playing marker of chains.
ns.Events:On("PANTOMIME_SEQUENCE_CHANGED", RefreshIfShown)
