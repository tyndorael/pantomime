-- Loads addon files the way the WoW client does: each chunk receives (addonName, ns).
local loader = {}

loader.ADDON_NAME = "Pantomime"

--- Runs `paths` in order with a shared namespace table and returns it.
function loader.Load(paths, ns)
	ns = ns or {}
	for _, path in ipairs(paths) do
		local chunk = assert(loadfile(path))
		chunk(loader.ADDON_NAME, ns)
	end
	return ns
end

return loader
