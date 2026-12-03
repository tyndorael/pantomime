-- Main emote panel: tabs, search, ScrollBox list, keyboard control and target header.
-- Built lazily the first time it is opened.
--
-- Keyboard model: the search box takes focus when the panel opens (so keys do not move the character).
--   typing filters | Up/Down move the selection | Enter performs it (Shift+Enter keeps the panel open)
--   1-9 perform the numbered visible rows (emote names never contain digits) | ESC closes.
local _, ns = ...
local L = ns.L

local Panel = {}
ns.Panel = Panel

local FRAME_NAME = "PantomimeFrame"
local DEFAULT_WIDTH, DEFAULT_HEIGHT = 460, 520
local MIN_WIDTH, MIN_HEIGHT = 400, 360
local MAX_WIDTH, MAX_HEIGHT = 800, 1000
local MAX_HOTKEYS = 9

local TABS = {
	{ id = "FAVORITES", label = "TAB_FAVORITES", empty = "EMPTY_FAVORITES" },
	{ id = "RECENT", label = "TAB_RECENT", empty = "EMPTY_RECENT" },
	{ id = "ANIMATED", label = "TAB_ANIMATED", empty = "EMPTY_LIST" },
	{ id = "VOICE", label = "TAB_VOICE", empty = "EMPTY_LIST" },
	{ id = "ALL", label = "TAB_ALL", empty = "EMPTY_LIST" },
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
}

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

local function AddEntries(elements, entries)
	for _, entry in ipairs(entries) do
		elements[#elements + 1] = { kind = "emote", entry = entry }
	end
end

local function BuildAllTab(elements, catalog)
	local byCategory = {}
	for _, entry in ipairs(catalog.list) do
		local list = byCategory[entry.category]
		if not list then
			list = {}
			byCategory[entry.category] = list
		end
		list[#list + 1] = entry
	end
	for _, category in ipairs(ns.Data.CATEGORY_ORDER) do
		local entries = byCategory[category]
		if entries then
			local collapsed = ns.db.panel.collapsed[category] == true
			elements[#elements + 1] = { kind = "header", category = category, count = #entries, collapsed = collapsed }
			if not collapsed then
				AddEntries(elements, entries)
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
			AddEntries(elements, ns.Catalog.Search(catalog, state.query))
		elseif state.tab == "FAVORITES" then
			AddEntries(elements, ns.Catalog.EntriesForTokens(catalog, ns.db.favorites))
		elseif state.tab == "RECENT" then
			AddEntries(elements, ns.Catalog.EntriesForTokens(catalog, ns.charDB.recent))
		elseif state.tab == "ANIMATED" then
			AddEntries(elements, ns.Catalog.Filter(catalog, IsAnimated))
		elseif state.tab == "VOICE" then
			AddEntries(elements, ns.Catalog.Filter(catalog, IsVoice))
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

--- Numbers the first fully visible emote rows 1..9 and remembers which entry each number runs.
local function UpdateHotkeys()
	wipe(state.hotkeys)
	if not frame then
		return
	end
	local box = frame.ScrollBox
	local top, bottom = box:GetTop(), box:GetBottom()
	local visible = {}
	box:ForEachFrame(function(button)
		local data = button.data
		if data and data.kind == "emote" then
			button.Hotkey:SetText("")
			local rowTop, rowBottom = button:GetTop(), button:GetBottom()
			if top and rowTop and rowTop <= top + 1 and rowBottom >= bottom - 1 then
				visible[#visible + 1] = button
			end
		end
	end)
	table.sort(visible, function(a, b)
		return a.data.rowIndex < b.data.rowIndex
	end)
	for i = 1, math.min(MAX_HOTKEYS, #visible) do
		visible[i].Hotkey:SetText(i)
		state.hotkeys[i] = visible[i].data.entry
	end
end

local function UpdateSelectionVisuals()
	frame.ScrollBox:ForEachFrame(function(button)
		if button.data and button.data.kind == "emote" then
			button.Selected:SetShown(Panel:IsSelected(button.data))
		end
	end)
end

local function UpdateTarget()
	if not frame then
		return
	end
	if UnitExists("target") then
		frame.TargetName:SetFontObject("GameFontHighlightSmall")
		frame.TargetName:SetText(UnitName("target"))
	else
		frame.TargetName:SetFontObject("GameFontDisableSmall")
		frame.TargetName:SetText(L.NO_TARGET)
	end
end

-- Context menu -----------------------------------------------------------------------------------------

--- "Favorite shortcut" submenu: favorite shortcut N performs favorites[N], so assigning = moving there.
local function AddShortcutMenu(root, entry)
	local Usage = ns.Usage
	local submenu = root:CreateButton(L.MENU_SHORTCUT)
	local isFavorite = Usage.IsFavorite(ns.db, entry.token)
	local reachable = #ns.db.favorites + (isFavorite and 0 or 1)
	for position = 1, math.min(ns.Bindings.FAVORITE_COUNT, reachable) do
		local keyText = ns.Bindings.GetFavoriteKeyText(position)
		local label = keyText and L.MENU_SHORTCUT_N_KEY:format(position, keyText) or L.MENU_SHORTCUT_N:format(position)
		submenu:CreateRadio(label, function()
			return Usage.GetFavoritePosition(ns.db, entry.token) == position
		end, function()
			Usage.SetFavoritePosition(ns.db, entry.token, position)
			Panel:Refresh(true)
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
			return wheel ~= nil and Wheels.Find(wheel, entry.token) ~= nil
		end, function()
			local wheel = Wheels.Get(ns.db, index, true)
			if Wheels.Find(wheel, entry.token) then
				Wheels.Remove(wheel, entry.token)
			elseif not Wheels.Add(wheel, entry.token) then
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
end

local function OpenContextMenu(owner, entry)
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(entry.name)
		local isFavorite = ns.Usage.IsFavorite(ns.db, entry.token)
		root:CreateButton(isFavorite and L.MENU_REMOVE_FAVORITE or L.MENU_ADD_FAVORITE, function()
			ns.Usage.SetFavorite(ns.db, entry.token, not isFavorite)
			Panel:Refresh(true)
		end)
		if isFavorite and state.tab == "FAVORITES" and state.query == "" then
			root:CreateButton(L.MENU_MOVE_UP, function()
				if ns.Usage.MoveFavorite(ns.db, entry.token, -1) then
					Panel:Refresh(true)
				end
			end)
			root:CreateButton(L.MENU_MOVE_DOWN, function()
				if ns.Usage.MoveFavorite(ns.db, entry.token, 1) then
					Panel:Refresh(true)
				end
			end)
		end
		AddShortcutMenu(root, entry)
		AddWheelsMenu(root, entry)
		root:CreateDivider()
		root:CreateButton(L.MENU_PUT_IN_CHAT, function()
			ChatFrameUtil.OpenChat(entry.command .. " ")
		end)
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
	GameTooltip:Hide()
end

local function CreateSearchBox(f)
	local search = CreateFrame("EditBox", nil, f, "SearchBoxTemplate")
	search:SetSize(190, 20)
	search:SetPoint("TOPLEFT", f, "TOPLEFT", 70, -33)
	search:HookScript("OnTextChanged", OnSearchTextChanged)
	search:SetScript("OnEnterPressed", OnSearchEnterPressed)
	search:SetScript("OnEscapePressed", OnSearchEscapePressed)
	search:SetScript("OnArrowPressed", OnSearchArrowPressed)
	f.SearchBox = search
end

local function CreateTargetHeader(f)
	local name = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	name:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -38)
	name:SetJustifyH("RIGHT")
	name:SetWordWrap(false)
	name:SetWidth(120)
	f.TargetName = name

	local label = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	label:SetPoint("RIGHT", name, "LEFT", -4, 0)
	label:SetText(L.TARGET_LABEL)
	f.TargetLabel = label
end

local function CreateList(f)
	local scrollBox = CreateFrame("Frame", nil, f.Inset, "WowScrollBoxList")
	scrollBox:SetPoint("TOPLEFT", 4, -4)
	scrollBox:SetPoint("BOTTOMRIGHT", -18, 4)

	local scrollBar = CreateFrame("EventFrame", nil, f.Inset, "MinimalScrollBar")
	scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 6, -2)
	scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 6, 14)

	local view = CreateScrollBoxListLinearView()
	view:SetElementExtent(ns.EmoteButton.ROW_HEIGHT)
	view:SetElementInitializer("Button", ns.EmoteButton.Init)
	ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)

	local events = ScrollBoxListMixin.Event
	for _, event in ipairs({ events.OnLayout, events.OnScroll, events.OnDataRangeChanged }) do
		scrollBox:RegisterCallback(event, UpdateHotkeys, Panel)
	end

	local empty = f.Inset:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	empty:SetPoint("TOPLEFT", 20, -40)
	empty:SetPoint("TOPRIGHT", -20, -40)
	empty:SetJustifyH("CENTER")
	empty:Hide()

	f.ScrollBox = scrollBox
	f.ScrollBar = scrollBar
	f.EmptyText = empty
end

local function CreateTabs(f)
	local tabSystem = CreateFrame("Frame", nil, f, "TabSystemTemplate")
	tabSystem:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 22, 2)
	tabSystem:SetTabSelectedCallback(function(tabID)
		Panel:SelectTab(TABS[tabID].id)
		return false -- let the tab system draw the selection
	end)
	for _, tab in ipairs(TABS) do
		tabSystem:AddTab(L[tab.label])
	end
	f.TabSystem = tabSystem
end

local function CreateResizeGrip(f)
	local grip = CreateFrame("Button", nil, f)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", -3, 3)
	grip:SetFrameLevel(f:GetFrameLevel() + 10)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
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
	local f = CreateFrame("Frame", FRAME_NAME, UIParent, "ButtonFrameTemplate")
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

	-- The template's close button calls HideUIPanel, which does nothing in combat for addon frames.
	-- UIPanelCloseButton_OnClick honors onCloseCallback: hide ourselves and skip HideUIPanel.
	f.onCloseCallback = function()
		f:Hide()
		return false
	end

	f:SetTitle(L.ADDON_TITLE)
	f:SetPortraitToAsset(ns.ICON)
	ButtonFrameTemplate_HideButtonBar(f)

	CreateSearchBox(f)
	CreateTargetHeader(f)
	CreateList(f)
	CreateTabs(f)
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
		local tab = TAB_INDEX[ns.db.settings.lastTab] and ns.db.settings.lastTab or "FAVORITES"
		state.tab = tab
		frame.TabSystem:SetTabVisuallySelected(TAB_INDEX[tab])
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
	local count = #state.rowEntries
	state.selected = Clamp(state.selected, math.min(1, count), count)
	local scrollMode = retainScroll and ScrollBoxConstants.RetainScrollPosition
		or ScrollBoxConstants.DiscardScrollPosition
	frame.ScrollBox:SetDataProvider(CreateDataProvider(elements), scrollMode)
	UpdateEmptyText(#elements)
	UpdateHotkeys()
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
	frame.TabSystem:SetTabVisuallySelected(TAB_INDEX[id])
	state.query = ""
	state.selected = 1
	frame.SearchBox:SetText("")
	self:Refresh(false)
end

function Panel:MoveSelection(delta)
	local count = #state.rowEntries
	if not frame or count == 0 then
		return
	end
	state.selected = Clamp(state.selected + delta, 1, count)
	UpdateSelectionVisuals()
	local selected = state.selected
	frame.ScrollBox:ScrollToElementDataByPredicate(function(data)
		return data.rowIndex == selected
	end, ScrollBoxConstants.AlignNearest)
end

--- Performs an emote from a click or key press (hardware event). keepOpen comes from Shift.
function Panel:PerformEntry(entry, keepOpen)
	local Result = ns.Performer.Result
	local result = ns.Performer:EmoteWithFeedback(entry, { fromHardwareEvent = true })
	if result == Result.OK and ns.db.settings.closeAfterPerform and not keepOpen then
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

ns.Events:On("PANTOMIME_READY", function()
	if Panel:IsShown() then
		Panel:Refresh(true)
	end
end)
