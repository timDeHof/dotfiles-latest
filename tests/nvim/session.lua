-- Restores a project with <leader>s: two files in splits, without the terminal and file tree that were open.
-- Other Neovims, started from here with the same config, do the saving when they quit.
local results, fail = {}, 0
local function report(name, ok, detail)
	if not ok then
		fail = fail + 1
	end
	results[#results + 1] = string.format("%-34s %s  %s", name, ok and "ok  " or "FAIL", detail)
end
local function nvim(...)
	local res = vim.system({ vim.v.progpath, "--headless", ... }, { text = true, timeout = 20000 }):wait()
	return res.code == 0, vim.trim(res.stderr):gsub("\n", " ")
end
local function files()
	local shown = {}
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if vim.api.nvim_win_get_config(win).relative == "" then
			local buf = vim.api.nvim_win_get_buf(win)
			local name = vim.fs.basename(vim.api.nvim_buf_get_name(buf))
			shown[#shown + 1] = ("%s:%d"):format(name, vim.api.nvim_win_get_cursor(win)[1])
		end
	end
	table.sort(shown)
	return table.concat(shown, " ")
end

local saved, err = nvim(
	"-c",
	"edit a.ts",
	"-c",
	"3",
	"-c",
	"vsplit b.ts",
	"-c",
	"2",
	"-c",
	"split | terminal echo started >> terminal.log; cat",
	"-c",
	"lua Snacks.explorer()",
	"-c",
	"lua vim.wait(1500)",
	"-c",
	"qa!"
)
report("a project quits cleanly", saved, saved and "exit 0" or err)

local one_off, one_off_err = nvim("c.ts", "-c", "qa!")
report("a one-off edit quits cleanly", one_off, one_off and "exit 0" or one_off_err)

vim.api.nvim_feedkeys(vim.keycode("<leader>s"), "mx", false)
vim.wait(1000)
report("<leader>s restores files and lines", files() == "a.ts:3 b.ts:2", files())

local leftovers = vim.tbl_filter(function(buf)
	return vim.bo[buf].buflisted and vim.bo[buf].buftype ~= ""
end, vim.api.nvim_list_bufs())
local starts = #vim.fn.readfile("terminal.log")
report("terminal is not run again", #leftovers == 0 and starts == 1, "leftovers=" .. #leftovers .. " starts=" .. starts)

local attached = vim.wait(10000, function()
	return #vim.lsp.get_clients({ bufnr = 0, name = "vtsls" }) > 0
end, 50)
report("restored file gets its LSP", attached, "vtsls=" .. tostring(attached))

for _, client in ipairs(vim.lsp.get_clients()) do
	client:stop()
end
print(table.concat(results, "\n"))
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of " .. #results))
vim.cmd(fail == 0 and "qa!" or "cq!")
