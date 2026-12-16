-- ;f ;r ;w (normal and visual) and ;o open their picker with hidden = true.
-- The pickers are stubbed, so this checks the options each keymap passes, not the files found.
local got = {}
for _, name in ipairs({ "files", "grep", "grep_word", "smart" }) do
	Snacks.picker[name] = function(opts)
		got[#got + 1] = { name, opts and opts.hidden }
	end
end
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "hello world" })
local fail = 0
for _, case in ipairs({
	{ ";f", "files" },
	{ ";r", "grep" },
	{ ";w", "grep_word" },
	{ "v;w", "grep_word" },
	{ ";o", "smart" },
}) do
	got = {}
	vim.cmd("normal " .. case[1])
	vim.cmd("normal! \27")
	local call = got[1] or {}
	local ok = call[1] == case[2] and call[2] == true
	if not ok then
		fail = fail + 1
	end
	print(string.format("%-4s %-10s hidden=%s %s", case[1], tostring(call[1]), tostring(call[2]), ok and "ok" or "FAIL"))
end
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of 5"))
vim.cmd(fail == 0 and "qa!" or "cq!")
