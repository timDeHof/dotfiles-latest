require("oil").setup({
	default_file_explorer = true,
	columns = { "icon", "permissions", "size", "mtime" },
	view_options = {
		show_hidden = true,
		is_always_hidden = function(name)
			return name == ".DS_Store"
		end,
	},
	delete_to_trash = true,
	-- Agents create and rename files while oil is open
	watch_for_changes = true,
	lsp_file_methods = { enabled = true, autosave_changes = true },
	float = { max_width = 200, border = "rounded" },
})
