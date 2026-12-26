-- Debugs a TypeScript file through the ;d keys: breakpoint, stop, inspect, step, continue to the end.
-- Needs js-debug-adapter from Mason and a Node that runs .ts files (22.18 or later).
local dap = require("dap")
local results, fail = {}, 0
local function report(name, ok, detail)
	if not ok then
		fail = fail + 1
	end
	results[#results + 1] = string.format("%-34s %s  %s", name, ok and "ok  " or "FAIL", detail)
end

local function press(keys)
	vim.api.nvim_feedkeys(vim.keycode(keys), "mx", false)
end
local source = vim.api.nvim_get_current_win()
local function line()
	return vim.api.nvim_win_get_cursor(source)[1]
end
-- Waits until a window other than the source shows `text`, as the user would see it
local function shows(text)
	return vim.wait(10000, function()
		for _, win in ipairs(vim.api.nvim_list_wins()) do
			local lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
			if win ~= source and table.concat(lines, "\n"):find(text, 1, true) then
				return true
			end
		end
		return false
	end, 20)
end

local stdout, stops = {}, 0
dap.listeners.after.event_output.test = function(_, body)
	if body.category == "stdout" then
		stdout[#stdout + 1] = vim.trim(body.output)
	end
end
dap.listeners.after.event_stopped.test = function()
	stops = stops + 1
end

vim.api.nvim_win_set_cursor(source, { 4, 0 })
press(";db")
press("gg")
press(";dc")
local seen = shows("sum = 0")
report(";db ;dc stop on the breakpoint", seen and line() == 4, "line=" .. line() .. " stops=" .. stops)
report("panel shows locals", seen, "sum = 0: " .. tostring(seen))

vim.api.nvim_win_set_cursor(source, { 4, 0 })
vim.fn.search("item")
press(";dh")
local hovered = shows("price = 3")
report(";dh inspects under the cursor", hovered, "price = 3: " .. tostring(hovered))
press("q")

press(";dn")
seen = shows("sum = 3")
report(";dn steps over one line", seen and line() == 3, "line=" .. line() .. " sum = 3: " .. tostring(seen))

press(";dc")
seen = shows("price: 9")
report(";dc continues to the next hit", seen and line() == 4, "line=" .. line() .. " price: 9: " .. tostring(seen))

press(";db")
press(";dc")
local ended = vim.wait(10000, function()
	return dap.session() == nil
end, 20)
local out = table.concat(stdout, "|")
report(";dc runs to the end", ended and out == "total 12", "ended=" .. tostring(ended) .. " stdout=" .. out)
-- Floats are left out: incline keeps its filename label open
local function splits()
	return #vim.tbl_filter(function(win)
		return vim.api.nvim_win_get_config(win).relative == ""
	end, vim.api.nvim_list_wins())
end
local closed = vim.wait(5000, function()
	return splits() == 1
end, 20)
report("panel closes at the end", closed, "splits=" .. splits())

print(table.concat(results, "\n"))
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of " .. #results))
vim.cmd(fail == 0 and "qa!" or "cq!")
