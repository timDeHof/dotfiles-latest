-- The dashboard uses doom with 8 buffer-local keys, keeps the global statusline, colors the logo
-- catppuccin yellow, and every entry's hint (global keymap + key) ends on one column.
vim.o.columns = 120
vim.cmd("Dashboard")
local o = require("dashboard").opts
local results, fail = {}, 0
local function report(name, ok, detail)
	if not ok then
		fail = fail + 1
	end
	results[#results + 1] = string.format("%-22s %s  %s", name, ok and "ok  " or "FAIL", detail)
end

report("theme and entries", o.theme == "doom" and #o.config.center == 8, o.theme .. " " .. #o.config.center)

local local_keys = 0
for _, k in ipairs({ "f", "r", "o", "e", "g", "c", "u", "q" }) do
	if vim.fn.maparg(k, "n", false, true).buffer == 1 then
		local_keys = local_keys + 1
	end
end
report("8 buffer-local keys", local_keys == 8, tostring(local_keys))
report("statusline kept", vim.o.laststatus == 3, "laststatus=" .. vim.o.laststatus)

local yellow = require("catppuccin.palettes").get_palette("macchiato").yellow
local fg = string.format("#%06x", vim.api.nvim_get_hl(0, { name = "DashboardHeader" }).fg or 0)
report("logo is yellow", fg == yellow, "DashboardHeader=" .. fg .. " yellow=" .. yellow)

local ns = vim.api.nvim_get_namespaces().DashboardDoom
local ends = {}
for _, m in ipairs(vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, { details = true })) do
	local line = vim.api.nvim_buf_get_lines(0, m[2], m[2] + 1, false)[1]
	local hint = ""
	for _, c in ipairs(m[4].virt_text) do
		hint = hint .. c[1]
	end
	ends[vim.api.nvim_strwidth(line) + vim.api.nvim_strwidth(hint)] = true
end
local end_cols = vim.tbl_keys(ends)
report("hints end on one column", #end_cols == 1, "columns=" .. table.concat(end_cols, ","))

print(table.concat(results, "\n"))
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of " .. #results))
vim.cmd(fail == 0 and "qa!" or "cq!")
