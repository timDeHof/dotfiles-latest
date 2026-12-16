-- `e` in lazygit: quit lazygit, focus the window `;g` was pressed in, then open the file there.
-- POSIX sh syntax, since lazygit runs it with $SHELL (zsh here)
local lazygit_edit = table.concat({
	'[ -z "$NVIM" ] && (nvim -- {{filename}}) || (',
	'nvim --server "$NVIM" --remote-send "q"',
	' && nvim --server "$NVIM" --remote-send "<Cmd>lua pcall(vim.api.nvim_set_current_win, vim.g.dehottdog_lazygit_win)<CR>"',
	' && nvim --server "$NVIM" --remote {{filename}})',
})

-- Recent files and open buffers skip gitignore, so hide secrets like .env and .env.local from those lists and their preview
local hide_env = {
	filter = function(item)
		local name = vim.fs.basename(item.file or "")
		if name == ".env.example" or name == ".env.sample" then
			return true
		end
		return name ~= ".env" and not vim.startswith(name, ".env.")
	end,
}

require("snacks").setup({
	notifier = { enabled = true },
	indent = { enabled = true },
	statuscolumn = { enabled = true },
	words = { enabled = true },
	picker = {
		enabled = true,
		sources = {
			recent = { filter = hide_env },
			buffers = { filter = hide_env },
			explorer = { hidden = true },
		},
	},
	-- oil owns directory buffers. With replace_netrw = true, the tree fails to open after `nvim <dir>`
	explorer = { enabled = true, replace_netrw = false },
	scroll = { enabled = false },
	lazygit = {
		theme = { activeBorderColor = { fg = "WarningMsg" } },
		config = { os = { edit = lazygit_edit } },
	},
})
