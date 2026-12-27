-- The picker, explorer and oil keymaps resolve to plugins/keymaps.lua.
-- Needs Neovim started with -V1, so "Last set from" records the file each keymap came from.
local fail, out = 0, {}
local function check(mode, lhs, buffer)
	local src = vim.fn.execute(mode .. "map " .. (buffer and "<buffer> " or "") .. lhs)
	local ok = src:find("plugins/keymaps.lua", 1, true) ~= nil
	if not ok then
		fail = fail + 1
	end
	out[#out + 1] = string.format("%s %-10s %s", mode, lhs, ok and "plugins/keymaps.lua" or "FAIL")
end
for _, k in ipairs({ ";f", ";r", ";;", "\\\\", ";e", ";n", ";h", ";H", ";k", ";w", ";s", ";S", ";o", ";u", ";t", "sf", "<leader>e", ";db", ";dc", ";dn", ";di", ";do", ";dh", ";dq", "<leader>tt", "<leader>tf", "<leader>ts", "<leader>to", "<leader>td", ";R", "<leader>s" }) do
	check("n", k)
end
check("x", ";w")
check("x", ";R")
vim.cmd("Oil " .. vim.fn.fnameescape(os.getenv("NVIM_TEST_DIR") .. "/oiltest/hidden"))
vim.wait(2000, function()
	return vim.bo.filetype == "oil"
end)
check("n", "h", true)
check("n", "q", true)
print(table.concat(out, "\n"))
print(fail == 0 and ("PASS: " .. #out .. " of " .. #out) or ("FAIL: " .. fail .. " of " .. #out))
vim.cmd(fail == 0 and "qa!" or "cq!")
