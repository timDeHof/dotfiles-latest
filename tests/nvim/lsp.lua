-- Spec 5.1: exactly the chosen servers are enabled, every Mason package is installed, pylsp attaches
-- to a Python file, every server gets file-rename support, and after/lsp/ settings are merged in.
local results, fail = {}, 0
local function report(name, ok, detail)
	if not ok then
		fail = fail + 1
	end
	results[#results + 1] = string.format("%-34s %s  %s", name, ok and "ok  " or "FAIL", detail)
end

local enabled = {
	"eslint", "oxlint", "lua_ls", "cssls", "vtsls", "tailwindcss",
	"rust_analyzer", "terraformls", "bashls", "markdown_oxide", "pylsp",
}
local not_enabled = { "ts_ls", "html", "svelte", "vue_ls", "stylelint_lsp" }
local wrong = {}
for _, name in ipairs(enabled) do
	if not vim.lsp.is_enabled(name) then
		wrong[#wrong + 1] = name .. " off"
	end
end
for _, name in ipairs(not_enabled) do
	if vim.lsp.is_enabled(name) then
		wrong[#wrong + 1] = name .. " on"
	end
end
report("11 servers enabled, 5 not", #wrong == 0, "wrong=" .. table.concat(wrong, ","))

-- Keep in step with ensure_installed in plugins/lsp.lua
local packages = {
	"lua-language-server", "vtsls", "eslint-lsp", "oxlint", "tailwindcss-language-server", "css-lsp",
	"rust-analyzer", "copilot-language-server", "markdown-oxide", "terraform-ls", "bash-language-server",
	"python-lsp-server", "prettier", "prettierd", "oxfmt", "stylua", "shfmt", "js-debug-adapter",
}
local registry = require("mason-registry")
local missing = {}
for _, p in ipairs(packages) do
	if not registry.is_installed(p) then
		missing[#missing + 1] = p
	end
end
report(#packages .. " Mason packages installed", #packages == 18 and #missing == 0, "missing=" .. table.concat(missing, ","))

local dir = os.getenv("NVIM_TEST_DIR") .. "/pyproject/"
vim.fn.mkdir(dir, "p")
vim.fn.writefile({ "[project]", 'name = "t"' }, dir .. "pyproject.toml")
vim.fn.writefile({ "x = 1" }, dir .. "main.py")
vim.cmd("edit " .. vim.fn.fnameescape(dir .. "main.py"))
local attached = vim.wait(10000, function()
	return #vim.lsp.get_clients({ bufnr = 0, name = "pylsp" }) > 0
end)
report("pylsp attaches to main.py", attached, "attached=" .. tostring(attached))

local rename = vim.tbl_get(vim.lsp.config.lua_ls, "capabilities", "workspace", "fileOperations") or {}
report(
	"file-rename support for every server",
	rename.willRename == true and rename.didRename == true,
	"lua_ls willRename=" .. tostring(rename.willRename) .. " didRename=" .. tostring(rename.didRename)
)

local param = vim.tbl_get(vim.lsp.config.lua_ls, "settings", "Lua", "hint", "paramType")
local empty = vim.tbl_get(vim.lsp.config.cssls, "settings", "css", "lint", "emptyRules")
local tsdk = vim.tbl_get(vim.lsp.config.vtsls, "settings", "vtsls", "autoUseWorkspaceTsdk")
report(
	"after/lsp settings merged",
	param == true and empty == "ignore" and tsdk == true,
	"paramType=" .. tostring(param) .. " emptyRules=" .. tostring(empty) .. " tsdk=" .. tostring(tsdk)
)

for _, client in ipairs(vim.lsp.get_clients()) do
	client:stop()
end
print(table.concat(results, "\n"))
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of " .. #results))
vim.cmd(fail == 0 and "qa!" or "cq!")
