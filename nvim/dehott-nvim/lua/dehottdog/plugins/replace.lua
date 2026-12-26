require("grug-far").setup({
	hooks = {
		-- grug-far edits files on disk, so an open buffer with unsaved edits would conflict with its own file.
		-- This runs for every file before any is written: one refusal stops the whole replace
		on_before_edit_file = vim.schedule_wrap(function(on_finish, file)
			local path = vim.uv.fs_realpath(file.path)
			for _, buf in ipairs(vim.fn.getbufinfo({ bufmodified = 1 })) do
				if not file.isBufferRange and path and vim.uv.fs_realpath(buf.name) == path then
					return on_finish("error", ("Save %s first: it has unsaved edits"):format(file.path))
				end
			end
			on_finish("success")
		end),
	},
})
