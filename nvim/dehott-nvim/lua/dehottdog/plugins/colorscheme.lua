require("catppuccin").setup({
	flavour = "macchiato",
	transparent_background = true,
	custom_highlights = function(colors)
		return { DashboardHeader = { fg = colors.yellow } }
	end,
})
vim.cmd.colorscheme("catppuccin-nvim")
