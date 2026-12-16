local M = {}

function M.open()
	-- Read back by lazygit's edit command to open files in this window
	vim.g.dehottdog_lazygit_win = vim.api.nvim_get_current_win()
	Snacks.lazygit()
end

return M
