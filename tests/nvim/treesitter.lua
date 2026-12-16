-- Treesitter indent only where an indents query exists, the 40 listed parsers load,
-- highlighting starts for .ts and .mdx, and PackChanged runs :TSUpdate on update only.
local D = os.getenv("NVIM_TEST_DIR") .. "/tstest/"
local results, fail = {}, 0
local function report(name, ok, detail)
	if not ok then
		fail = fail + 1
	end
	results[#results + 1] = string.format("%-40s %s  %s", name, ok and "ok  " or "FAIL", detail)
end
local TS_INDENT = "v:lua.require'nvim-treesitter'.indentexpr()"

for _, case in ipairs({ { "t.vim", false }, { "t.diff", false }, { "t.lua", true }, { "t.ts", true } }) do
	vim.cmd("edit " .. D .. case[1])
	local is_ts = vim.bo.indentexpr == TS_INDENT
	report(
		"indent " .. case[1] .. (case[2] and " uses TS" or " not TS"),
		is_ts == case[2],
		"ft=" .. vim.bo.filetype .. " indentexpr=" .. vim.bo.indentexpr
	)
end

-- Keep in step with the install() list in plugins/syntax.lua
local langs = {
	"astro", "bash", "c", "cmake", "cpp", "css", "diff", "fish", "gitignore", "go",
	"graphql", "hcl", "html", "http", "java", "javascript", "jsdoc", "json", "lua", "luadoc",
	"luap", "markdown", "markdown_inline", "php", "printf", "python", "query", "regex", "rust", "scss",
	"sql", "svelte", "terraform", "toml", "tsx", "typescript", "vim", "vimdoc", "xml", "yaml",
}
local missing = {}
for _, l in ipairs(langs) do
	if not vim.treesitter.language.add(l) then
		missing[#missing + 1] = l
	end
end
report(#langs .. " parsers load", #langs == 40 and #missing == 0, "missing=" .. table.concat(missing, ","))

for _, f in ipairs({ "t.ts", "t.mdx" }) do
	vim.cmd("edit " .. D .. f)
	local active = vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] ~= nil
	report("highlight active " .. f, active, "ft=" .. vim.bo.filetype)
end

-- A fake :TSUpdate, so nothing downloads
local calls = 0
vim.api.nvim_create_user_command("TSUpdate", function()
	calls = calls + 1
end, { force = true })
local function fire(kind)
	vim.api.nvim_exec_autocmds("PackChanged", {
		data = { kind = kind, active = true, spec = { name = "nvim-treesitter" } },
	})
end
fire("install")
local after_install = calls
fire("update")
report(
	"PackChanged runs TSUpdate on update only",
	after_install == 0 and calls == 1,
	"install->" .. after_install .. " update->" .. calls - after_install
)

print(table.concat(results, "\n"))
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of " .. #results))
vim.cmd(fail == 0 and "qa!" or "cq!")
