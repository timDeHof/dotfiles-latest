-- The recent-files list (dashboard `o`, and inside ;o) hides .env and .env.* but keeps .env.example and .env.sample.
local dir = os.getenv("NVIM_TEST_DIR") .. "/envtest/"
local names = { ".env", ".env.local", ".env.production", ".env.example", ".env.sample", "notes.txt" }
vim.v.oldfiles = vim.tbl_map(function(n)
	return dir .. n
end, names)
local want = { [".env.example"] = true, [".env.sample"] = true, ["notes.txt"] = true }
local fail = 0
for _, run in ipairs({
	{
		"recent",
		function()
			return Snacks.picker.recent()
		end,
	},
	{
		"smart",
		function()
			return Snacks.picker.smart({ hidden = true })
		end,
	},
}) do
	local p = run[2]()
	vim.wait(3000, function()
		return #p:items() >= 3
	end)
	vim.wait(300)
	local seen = {}
	for _, i in ipairs(p:items()) do
		if i.file and i.file:find(dir, 1, true) then
			seen[vim.fs.basename(i.file)] = true
		end
	end
	p:close()
	for _, n in ipairs(names) do
		local ok = (seen[n] == true) == (want[n] == true)
		if not ok then
			fail = fail + 1
		end
		print(string.format("%-7s %-16s %-6s %s", run[1], n, seen[n] and "shown" or "hidden", ok and "ok" or "FAIL"))
	end
end
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of 12"))
vim.cmd(fail == 0 and "qa!" or "cq!")
