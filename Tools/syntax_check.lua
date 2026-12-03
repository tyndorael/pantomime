-- Quick local syntax check for machines without luacheck: compiles every file given as argument.
-- Usage: luajit Tools/syntax_check.lua $(git ls-files "*.lua")
local failed = 0
for i = 1, #arg do
	local chunk, err = loadfile(arg[i])
	if not chunk then
		failed = failed + 1
		io.stderr:write(err, "\n")
	end
end
print(("%d file(s) checked, %d with syntax errors"):format(#arg, failed))
os.exit(failed == 0 and 0 or 1)
