-- Oil deletes to ~/.Trash, refreshes on disk changes, always hides .DS_Store, and the snacks tree shows dotfiles.
-- The Trash check moves one uniquely named file into the real ~/.Trash, then removes it.
local T = os.getenv("NVIM_TEST_DIR") .. "/oiltest/"
local results, fail = {}, 0
local function report(name, ok, detail)
	if not ok then
		fail = fail + 1
	end
	results[#results + 1] = string.format("%-24s %s  %s", name, ok and "ok  " or "FAIL", detail)
end
local function open_oil(dir, want)
	vim.cmd("Oil " .. vim.fn.fnameescape(dir))
	local buf = vim.api.nvim_get_current_buf()
	vim.wait(3000, function()
		return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n"):find(want, 1, true) ~= nil
	end)
	return buf
end
local function has(buf, name)
	for _, l in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
		if l:match("%s" .. vim.pesc(name) .. "$") then
			return true
		end
	end
	return false
end

-- 1. Delete goes to ~/.Trash
local name = "oil-trash-test-" .. vim.fn.getpid() .. ".txt"
local src, dest = T .. "trash/" .. name, vim.fn.expand("~/.Trash/") .. name
io.open(src, "w"):close()
local buf = open_oil(T .. "trash", name)
for i, l in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
	if l:find(name, 1, true) then
		vim.api.nvim_buf_set_lines(buf, i - 1, i, false, {})
		break
	end
end
local done = false
require("oil").save({ confirm = false }, function()
	done = true
end)
vim.wait(5000, function()
	return done
end)
local gone, in_trash = vim.uv.fs_stat(src) == nil, vim.uv.fs_stat(dest) ~= nil
report("delete goes to Trash", gone and in_trash, "removed=" .. tostring(gone) .. " in ~/.Trash=" .. tostring(in_trash))
if in_trash then
	os.remove(dest)
end
os.remove(src)

-- 2. Oil refreshes when a file appears on disk
buf = open_oil(T .. "watch", "existing.txt")
io.open(T .. "watch/new-on-disk.txt", "w"):close()
local seen = vim.wait(3000, function()
	return has(buf, "new-on-disk.txt")
end)
report("oil watches disk", seen, "new file listed=" .. tostring(seen))

-- 3. .DS_Store always hidden, other dotfiles shown
buf = open_oil(T .. "hidden", "visible.txt")
local ds, dot = has(buf, ".DS_Store"), has(buf, ".dotfile")
report(".DS_Store hidden", dot and not ds, ".dotfile=" .. tostring(dot) .. " .DS_Store=" .. tostring(ds))

-- 4. Tree shows dotfiles
vim.cmd("cd " .. vim.fn.fnameescape(T .. "tree"))
local p = Snacks.explorer()
vim.wait(3000, function()
	return #p:items() >= 2
end)
vim.wait(300)
local tree_dot = false
for _, i in ipairs(p:items()) do
	if i.file and vim.fs.basename(i.file) == ".dotfile" then
		tree_dot = true
	end
end
p:close()
report("tree shows dotfiles", tree_dot, ".dotfile=" .. tostring(tree_dot))

print(table.concat(results, "\n"))
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of 4"))
vim.cmd(fail == 0 and "qa!" or "cq!")
