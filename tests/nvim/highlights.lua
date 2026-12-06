-- Spec 4.2: nvim-highlight-colors paints hex and \033[N;NNm ANSI codes but not named colors,
-- todo-comments marks only "KEYWORD:" inside comments, ;t opens the todo picker with hidden files,
-- and LSP document colors stay off.
local dir = os.getenv("NVIM_TEST_DIR") .. "/"
local results, fail = {}, 0
local function report(name, ok, detail)
	if not ok then
		fail = fail + 1
	end
	results[#results + 1] = string.format("%-38s %s  %s", name, ok and "ok  " or "FAIL", detail)
end
-- Returns a function giving the set of 0-indexed rows with a mark in the plugin's namespace
local function marked_rows(ns_name)
	local ns = vim.api.nvim_get_namespaces()[ns_name]
	return function()
		local rows = {}
		for _, m in ipairs(vim.api.nvim_buf_get_extmarks(0, ns or -1, 0, -1, {})) do
			rows[m[2]] = true
		end
		return rows
	end
end
-- A new tab per file: todo-comments skips a buffer swapped into the same window within one Lua chunk
local function open(name, lines)
	vim.fn.writefile(lines, dir .. name)
	vim.cmd("tabnew " .. vim.fn.fnameescape(dir .. name))
end

open("colors.sh", { [[printf "\033[1;31mred\033[0m"]], [[color="#ff0000"]], "echo red" })
local colors = marked_rows("nvim-highlight-colors")
vim.wait(2000, function()
	return colors()[1] ~= nil
end)
vim.wait(200)
local c = colors()
report("ANSI \\033[1;31m painted", c[0] == true, "row 1 marked=" .. tostring(c[0] == true))
report("hex #ff0000 painted", c[1] == true, "row 2 marked=" .. tostring(c[1] == true))
report("named color red not painted", c[2] == nil, "row 3 marked=" .. tostring(c[2] == true))

-- TODO: goes last, since a comment line right after it is marked as its continuation (multiline)
open("todo.lua", { "-- todo fix", "local TODO = 1", "-- TODO: fix" })
local todos = marked_rows("todo-comments")
vim.wait(2000, function()
	return todos()[2] ~= nil
end)
vim.wait(200)
local t = todos()
report("-- todo fix (no colon) not marked", t[0] == nil, "row 1 marked=" .. tostring(t[0] == true))
report("local TODO = 1 (code) not marked", t[1] == nil, "row 2 marked=" .. tostring(t[1] == true))
report("-- TODO: fix marked", t[2] == true, "row 3 marked=" .. tostring(t[2] == true))

-- todo-comments registers its snacks source in a vim.defer_fn after setup
local registered = vim.wait(2000, function()
	return Snacks.picker.sources.todo_comments ~= nil
end)
report("todo_comments picker source exists", registered, "registered=" .. tostring(registered))

local got
Snacks.picker.todo_comments = function(opts)
	got = opts or {}
end
vim.cmd("normal ;t")
report(
	";t opens todo picker with hidden",
	got ~= nil and got.hidden == true,
	"called=" .. tostring(got ~= nil) .. " hidden=" .. tostring(got and got.hidden)
)

local doc = vim.lsp.document_color.is_enabled()
report("LSP document colors off", doc == false, "is_enabled=" .. tostring(doc))

print(table.concat(results, "\n"))
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of " .. #results))
vim.cmd(fail == 0 and "qa!" or "cq!")
