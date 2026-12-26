-- Runs Vitest through the <leader>t keys: one test, the whole file, the summary, and a test under the debugger.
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
local source, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
local function on(line)
	vim.api.nvim_set_current_win(source)
	vim.api.nvim_win_set_cursor(source, { line, 0 })
end
-- The neotest sign in the gutter of a line, such as "neotest_passed"
local function sign(line)
	for _, s in ipairs(vim.fn.sign_getplaced(buf, { group = "*", lnum = line })[1].signs) do
		if s.name:find("^neotest_") then
			return s.name
		end
	end
	return "none"
end
local function becomes(line, name)
	return vim.wait(15000, function()
		return sign(line) == name
	end, 20)
end

local PASSES, FAILS, FAILED_EXPECT = 5, 9, 10

on(PASSES)
press("<leader>tt")
local passed = becomes(PASSES, "neotest_passed")
report("<leader>tt runs a passing test", passed, "sign=" .. sign(PASSES))
report("<leader>tt runs only that test", sign(FAILS) ~= "neotest_failed", "other test sign=" .. sign(FAILS))

on(PASSES)
press("<leader>tf")
local failed = becomes(FAILS, "neotest_failed")
report(
	"<leader>tf runs the whole file",
	failed and sign(PASSES) == "neotest_passed",
	"signs=" .. sign(PASSES) .. "," .. sign(FAILS)
)

local errors = {}
vim.wait(5000, function()
	errors = vim.tbl_filter(function(d)
		return d.message:find("expected 3 to be 4", 1, true) ~= nil
	end, vim.diagnostic.get(buf))
	return #errors > 0
end, 20)
local at = errors[1] and errors[1].lnum + 1
report("failure shown on its line", at == FAILED_EXPECT, "line=" .. tostring(at))

press("<leader>ts")
local listed = vim.wait(5000, function()
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		local b = vim.api.nvim_win_get_buf(win)
		local text = table.concat(vim.api.nvim_buf_get_lines(b, 0, -1, false), "\n")
		if vim.bo[b].filetype == "neotest-summary" and text:find("adds wrongly", 1, true) then
			return true
		end
	end
	return false
end, 20)
report("<leader>ts lists the tests", listed, "listed=" .. tostring(listed))
press("<leader>ts")

-- The sign can appear just before Vitest exits, and the output only exists after, so press until it opens
local output = vim.wait(10000, function()
	local win = vim.api.nvim_get_current_win()
	if win == source then
		on(FAILS)
		press("<leader>to")
		return false
	end
	local text = table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false), "\n")
	return text:find("Failed Tests 1", 1, true) ~= nil
end, 200)
report("<leader>to shows the output", output, "shown=" .. tostring(output))
-- Without the check, a missing output window would quit Neovim with exit 0
if output then
	press("<C-w>q")
end

local dap = require("dap")
on(PASSES + 1)
press(";db")
press("<leader>td")
local stopped = vim.wait(15000, function()
	local s = dap.session()
	return s ~= nil and s.current_frame ~= nil
end, 20)
local line = stopped and dap.session().current_frame.line
report("<leader>td stops in the test", line == PASSES + 1, "line=" .. tostring(line))
press(";dc")
local ended = vim.wait(10000, function()
	return dap.session() == nil
end, 20)
report(";dc finishes the test", ended, "ended=" .. tostring(ended))

print(table.concat(results, "\n"))
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of " .. #results))
vim.cmd(fail == 0 and "qa!" or "cq!")
