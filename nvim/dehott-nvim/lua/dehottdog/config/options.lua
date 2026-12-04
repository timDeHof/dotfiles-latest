vim.g.mapleader = " "
vim.g.maplocalleader = " "

local options = {
	backup = false, -- creates a backup file
	mouse = "", -- allow the mouse to be used in neovim
	clipboard = "unnamedplus", -- allows neovim to access the system clipboard

	tabstop = 2, -- set how many spaces with a literal tab(\t) looks
	shiftwidth = 2, -- set the number of columns used for one indentation level
	softtabstop = 2, -- set how many columns the cursor moves when you press <Tab> or <BS> while editing
	expandtab = true, -- use spaces instead of tabs (equivalent to :set expandtab)
	smartindent = true, -- enables basic C-like automatic indentation

	number = true, -- set numbered lines
	relativenumber = true, -- set relative numbered lines
	cursorline = true, -- hightline the current line
	wrap = false, -- display lines as one long line
	scrolloff = 10, -- minimal number of screen lines to keep above and below the cursor
	sidescrolloff = 8, -- minimal number of screen columns either side of cursor if wrap is `false`
	signcolumn = "yes", -- always show the sign column, otherwise it would shift the test each time
	cmdheight = 0, -- more space in the neovim command line for displaying messages
	laststatus = 3, -- controls when and how the status line appears in Neovim
	winborder = "rounded", -- set the default border style("rounded", "single", "double", "solid", "shadow", "none") for floating windows across your editor
	pumheight = 10, -- set pop up menu height
	pumblend = 10, -- set pseudo-transparency for popup menus
	showmatch = true, -- makes the cursor briefly jump to the matching opening bracket ((, [, {) when you type a closing bracket in insert mode
	matchtime = 2, -- set the Jump duration in tenths of a second
	title = true, -- enables updating your terminal or window title with information about the current file

	ignorecase = true, -- ignore case in search patterns
	smartcase = true, -- smart case
	wildmode = "longest:full,full", -- controls how command-line completion behaves across repeated <Tab> presses
	wildignore = "*/node_modules/*,*.o,*.obj,*.pyc,*.class,*.jar", -- a global Neovim option (default "") that sets a comma-separated list of file and directory patterns to skip during wildcard expansion, filename completion, and functions like expand(), glob(), and globpath()
	swapfile = false, -- controls whether a swap file is used for the current buffer
	writebackup = false, -- if a file is being edited by another program (or was written to file while editing with another program), it is not allowed to be edited
	undofile = true, -- enable persistent undo
	undodir = vim.fn.expand("~/.cache/nvim/undodir"), -- set the directory where persistent undo files are stored
	updatetime = 300, -- set the global idle delay in milliseconds (default 4000)
	timeoutlen = 1000, -- set the timeout time (in milliseconds)
	ttimeoutlen = 0, -- set the wait time (in milliseconds)

	splitbelow = true, -- force all horizontal splits to go below current window
	splitright = true, -- force all vertical splits to go to the right of current window
	foldmethod = "expr", -- set the code folding method ("manual", "indent", "expr", "syntax", "diff", "marker")
	foldexpr = "v:lua.vim.treesitter.foldexpr()", -- evaluate the folds to get the foldlevel of a line
	foldlevel = 99, -- keeps folds open by default rather than auto-closing everything on change

	showtabline = 1, -- show the tabline only ehen there are atleast two tab pages open
	tabline = "%!v:lua.Dehottdog.tabline.render()", -- controls what appears across the bar of tab pages
}

for k, v in pairs(options) do
	vim.opt[k] = v
end

vim.opt.iskeyword:append("-")
vim.opt.fillchars:append({ diff = "/" })

vim.opt.path:append("**")

require("vim._core.ui2").enable({
	msg = {
		target = "msg",
		targets = {
			typed_cmd = "cmd",
			search_count = "cmd",
			search_cmd = "cmd",
			completion = "cmd",
			wildlist = "cmd",
			confirm = "cmd",
			emsg = "pager",
			echoerr = "pager",
			lua_error = "pager",
			rpc_error = "pager",
			list_cmd = "pager",
			verbose = "pager",
			shell_cmd = "pager",
			shell_out = "pager",
			shell_err = "pager",
			shell_ret = "pager",
			progress = "pager",
		},
		msg = { height = 0.3, timeout = 5000 },
		pager = { height = 0.5 },
	},
})
