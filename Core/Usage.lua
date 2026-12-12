-- Recent emotes and usage counts (per character, PantomimeCharDB), favorites and hidden emotes (PantomimeDB).
-- PURE MODULE: functions take the DB table explicitly so they can be tested without the client.
local _, ns = ...

local Usage = {}
ns.Usage = Usage

Usage.MAX_RECENT = 20

--- Records one successful use of `token`: moves it to the front of the recents and bumps its count.
function Usage.Record(charDB, token, maxRecent)
	maxRecent = maxRecent or Usage.MAX_RECENT
	charDB.recent = charDB.recent or {}
	charDB.usage = charDB.usage or {}

	local recent = charDB.recent
	for i = #recent, 1, -1 do
		if recent[i] == token then
			table.remove(recent, i)
		end
	end
	table.insert(recent, 1, token)
	for i = #recent, maxRecent + 1, -1 do
		recent[i] = nil
	end

	charDB.usage[token] = (tonumber(charDB.usage[token]) or 0) + 1
end

function Usage.GetCount(charDB, token)
	return charDB.usage and tonumber(charDB.usage[token]) or 0
end

--- Favorites are an ordered list of tokens (PantomimeDB.favorites).
function Usage.IsFavorite(db, token)
	for _, favorite in ipairs(db.favorites or {}) do
		if favorite == token then
			return true
		end
	end
	return false
end

function Usage.SetFavorite(db, token, isFavorite)
	db.favorites = db.favorites or {}
	local favorites = db.favorites
	for i = #favorites, 1, -1 do
		if favorites[i] == token then
			table.remove(favorites, i)
		end
	end
	if isFavorite then
		favorites[#favorites + 1] = token
	end
end

--- Puts `token` at favorites position `position` (adding it if needed). Favorite shortcut N performs
--- favorites[N], so this is how an emote gets assigned to a shortcut. Returns the final position.
function Usage.SetFavoritePosition(db, token, position)
	Usage.SetFavorite(db, token, false)
	local favorites = db.favorites
	position = math.max(1, math.min(#favorites + 1, math.floor(position)))
	table.insert(favorites, position, token)
	return position
end

--- Position of `token` in the favorites, or nil.
function Usage.GetFavoritePosition(db, token)
	for i, favorite in ipairs(db.favorites or {}) do
		if favorite == token then
			return i
		end
	end
	return nil
end

--- Moves a favorite by `delta` positions (-1 up, +1 down). Returns true when it moved.
function Usage.MoveFavorite(db, token, delta)
	local favorites = db.favorites or {}
	for i, favorite in ipairs(favorites) do
		if favorite == token then
			local target = i + delta
			if target < 1 or target > #favorites then
				return false
			end
			favorites[i], favorites[target] = favorites[target], favorites[i]
			return true
		end
	end
	return false
end

--- Drag and drop: puts favorite `token` just before `targetToken` (or just after it when `after`).
--- Both must already be favorites. Returns true when the order changed.
function Usage.MoveFavoriteTo(db, token, targetToken, after)
	local favorites = db.favorites or {}
	local from, target
	for i, favorite in ipairs(favorites) do
		if favorite == token then
			from = i
		elseif favorite == targetToken then
			target = i
		end
	end
	if not from or not target then
		return false
	end
	table.remove(favorites, from)
	if from < target then
		target = target - 1
	end
	local position = after and target + 1 or target
	table.insert(favorites, position, token)
	return position ~= from
end

--- Hidden emotes (PantomimeDB.hidden, key -> true) stay out of the browsing tabs (Animated, Voice, All).
--- Search, favorites, recents and wheels still show them: hiding is about the lists, not the emote.
function Usage.IsHidden(db, key)
	return type(db.hidden) == "table" and db.hidden[key] == true
end

function Usage.SetHidden(db, key, isHidden)
	if type(db.hidden) ~= "table" then
		db.hidden = {}
	end
	db.hidden[key] = isHidden and true or nil
end

function Usage.HiddenCount(db)
	local count = 0
	for _, isHidden in pairs(type(db.hidden) == "table" and db.hidden or {}) do
		if isHidden == true then
			count = count + 1
		end
	end
	return count
end

--- Puts every hidden emote back in the lists. Returns how many there were.
function Usage.UnhideAll(db)
	local count = Usage.HiddenCount(db)
	db.hidden = {}
	return count
end

--- Game emotes missing from Forever's own data (Data/EmoteFlags.lua marks them `retail`): the server
--- ignores them without a word, and PerformEmote still returns false (seen in game for FORTHEALLIANCE,
--- QUACK and LEAN). They count as hidden for the lists and the dimming, but not for HiddenCount or
--- UnhideAll: only "show hidden emotes" brings them back, and new data drops the mark once Forever has them.
function Usage.IsUnavailable(entry)
	return entry.retailOnly == true
end

--- Hidden by the player, or unavailable in Forever.
function Usage.IsHiddenEntry(db, entry)
	return Usage.IsHidden(db, entry.key) or Usage.IsUnavailable(entry)
end

--- Copy of `entries` without the hidden or unavailable ones (same order).
function Usage.WithoutHidden(db, entries)
	local visible = {}
	for _, entry in ipairs(entries) do
		if not Usage.IsHiddenEntry(db, entry) then
			visible[#visible + 1] = entry
		end
	end
	return visible
end

--- Copy of `entries` ordered by use on this character (most used first). Ties keep their input order,
--- so an alphabetical list stays alphabetical among emotes used the same number of times.
function Usage.SortByUse(charDB, entries)
	local ranked = {}
	for index, entry in ipairs(entries) do
		ranked[index] = { entry = entry, index = index, count = Usage.GetCount(charDB, entry.key) }
	end
	table.sort(ranked, function(a, b)
		if a.count ~= b.count then
			return a.count > b.count
		end
		return a.index < b.index
	end)
	local sorted = {}
	for index, item in ipairs(ranked) do
		sorted[index] = item.entry
	end
	return sorted
end
