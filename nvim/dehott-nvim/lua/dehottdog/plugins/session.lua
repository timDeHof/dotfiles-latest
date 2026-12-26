-- Without these two, a restore runs saved terminals again (Claude included) and reopens panels as empty windows
vim.opt.sessionoptions:remove({ "blank", "terminal" })

local persistence = require("persistence")
persistence.setup()

-- `nvim file` is a one-off edit: quitting it must not replace the project's saved layout
if vim.fn.argc() > 0 and vim.fn.isdirectory(vim.fn.argv(0)) == 0 then
	persistence.stop()
end
