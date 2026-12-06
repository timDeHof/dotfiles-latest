-- Reads a captured tmux screen of the dashboard: every icon starts on one column and every hint ends on one column.
-- Run with `nvim --clean`, since it only measures text.
local lines = vim.fn.readfile(os.getenv("NVIM_TEST_SCREEN"))
local labels = { "Find files", "Live grep", "Recent files", "File explorer", "Lazygit", "Claude Code", "Update plugins", "Quit" }
local icon_cols, end_cols, rows = {}, {}, 0
for _, l in ipairs(lines) do
	for _, label in ipairs(labels) do
		local s = l:find(label, 1, true)
		if s and l:match("%[%a%]%s*$") then
			local before = l:sub(1, s - 1)
			local icon_col = vim.fn.strwidth(before:sub(1, before:find("%S") - 1))
			local end_col = vim.fn.strwidth((l:gsub("%s+$", "")))
			icon_cols[icon_col], end_cols[end_col], rows = true, true, rows + 1
			print(string.format("%-15s icon_col=%d end_col=%d", label, icon_col, end_col))
		end
	end
end
local ic, ec = vim.tbl_keys(icon_cols), vim.tbl_keys(end_cols)
local ok = rows == 8 and #ic == 1 and #ec == 1
print(string.format("rows=%d icon columns=%s end columns=%s", rows, table.concat(ic, ","), table.concat(ec, ",")))
print(ok and "PASS" or "FAIL")
vim.cmd(ok and "qa!" or "cq!")
