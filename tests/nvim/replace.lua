-- Replaces across files through ;R: preview first, refuse over unsaved edits, then write.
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
local function panel()
	local buf = vim.api.nvim_get_current_buf()
	return vim.bo[buf].filetype == "grug-far" and table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
		or ""
end
local function panel_shows(...)
	local texts = { ... }
	return vim.wait(5000, function()
		local shown = panel()
		return vim.iter(texts):all(function(text)
			return shown:find(text, 1, true) ~= nil
		end)
	end, 20)
end
local function disk(name)
	return table.concat(vim.fn.readfile(name), "|")
end

press(";R")
local opened = vim.wait(5000, function()
	-- The input rows are drawn after the buffer opens
	return vim.bo.filetype == "grug-far" and vim.api.nvim_buf_line_count(0) > 5
end, 20)
vim.wait(200)
if opened then
	press("<Esc>")
	press("ioldName<Esc>")
	press("<Tab>")
	press("inewName<Esc>")
end
local previewed = panel_shows("oldName one", "newName one", "oldName two", "newName two")
report(";R previews every change", previewed, "shown=" .. tostring(previewed))
report("preview writes nothing", disk("[id].txt") == "oldName one|keep", disk("[id].txt"))

-- [id].txt is open in the first window
local buf = vim.api.nvim_win_get_buf(source)
vim.api.nvim_buf_set_lines(buf, 1, 2, false, { "unsaved" })
press("<leader>r")
local refused = panel_shows("Save [id].txt first")
report("refuses over unsaved edits", refused, "message=" .. tostring(refused))
report("refusal writes no file", disk("b.txt") == "oldName two", disk("b.txt"))

-- write! because a plain write would stop to ask if the refusal ever breaks
vim.api.nvim_buf_call(buf, function()
	vim.cmd("silent noautocmd write!")
end)
press("<leader>r")
vim.wait(5000, function()
	return disk("[id].txt") == "newName one|unsaved" and disk("b.txt") == "newName two"
end, 20)
report(
	"writes every file once saved",
	disk("[id].txt") == "newName one|unsaved" and disk("b.txt") == "newName two",
	disk("[id].txt") .. " / " .. disk("b.txt")
)
local reloaded = vim.wait(5000, function()
	return vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == "newName one"
end, 20)
report("open file reloads", reloaded, vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1])
report(
	"hidden and ignored files kept",
	disk(".env") == "oldName hidden" and disk("ignored.txt") == "oldName ignored",
	disk(".env") .. " / " .. disk("ignored.txt")
)

vim.api.nvim_set_current_win(source)
vim.api.nvim_win_set_cursor(source, { 1, 0 })
press("ve;R")
local prefilled = panel_shows("newName one", "newName two")
report("visual ;R searches the selection", prefilled, "shown=" .. tostring(prefilled))

print(table.concat(results, "\n"))
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of " .. #results))
vim.cmd(fail == 0 and "qa!" or "cq!")
