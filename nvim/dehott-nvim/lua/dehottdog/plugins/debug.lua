local dap = require("dap")

dap.adapters["pwa-node"] = {
	type = "server",
	host = "localhost",
	port = "${port}",
	executable = { command = "js-debug-adapter", args = { "${port}" } },
}

-- Node runs .ts files itself. A project that needs a build or tsx can add its own .vscode/launch.json
dap.configurations.typescript = {
	{
		type = "pwa-node",
		request = "launch",
		name = "Launch file",
		program = "${file}",
		cwd = "${workspaceFolder}",
		skipFiles = { "<node_internals>/**" },
	},
}

require("dap-view").setup({
	auto_toggle = true,
	winbar = { default_section = "scopes" },
	virtual_text = { enabled = true, position = "eol" },
})
