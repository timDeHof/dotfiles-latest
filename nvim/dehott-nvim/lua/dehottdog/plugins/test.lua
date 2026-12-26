require("neotest").setup({
	adapters = { require("neotest-vitest") },
	-- The popup covers the failing code and repeats the error already shown on its line
	output = { open_on_run = false },
})
