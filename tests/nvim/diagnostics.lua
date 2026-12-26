-- Spec 5.2: the vim.diagnostic.config values, gutter and lualine icons from Dehottdog.icons, and the
-- note's TSX example with real servers (vtsls and oxlint): a ts error and an oxc warning on line 1,
-- the error sign outranking the warning sign, and inline text starting with ●.
local results, fail = {}, 0
local function report(name, ok, detail)
	if not ok then
		fail = fail + 1
	end
	results[#results + 1] = string.format("%-36s %s  %s", name, ok and "ok  " or "FAIL", detail)
end
local S = vim.diagnostic.severity

local c = vim.diagnostic.config()
local vt, fl = c.virtual_text or {}, type(c.float) == "table" and c.float or {}
report(
	"underline, no insert updates, sorted",
	c.underline == true and c.update_in_insert == false and c.severity_sort == true,
	string.format("underline=%s update_in_insert=%s severity_sort=%s", c.underline, c.update_in_insert, c.severity_sort)
)
report(
	"inline text ● with source if_many",
	vt.prefix == "●" and vt.source == "if_many",
	"prefix=" .. tostring(vt.prefix) .. " source=" .. tostring(vt.source)
)
report("virtual_lines off", not c.virtual_lines, "virtual_lines=" .. tostring(c.virtual_lines))
report("float source if_many", fl.source == "if_many", "float.source=" .. tostring(fl.source))

local icons = Dehottdog.icons.diagnostics
local text = (c.signs or {}).text or {}
local signs_ok = text[S.ERROR] == icons.Error
	and text[S.WARN] == icons.Warn
	and text[S.HINT] == icons.Hint
	and text[S.INFO] == icons.Info
local lualine_symbols
for _, section in pairs(require("lualine").get_config().sections) do
	for _, component in ipairs(section) do
		if type(component) == "table" and component[1] == "diagnostics" then
			lualine_symbols = component.symbols
		end
	end
end
local s = lualine_symbols or {}
local lualine_ok = s.error == icons.Error and s.warn == icons.Warn and s.hint == icons.Hint and s.info == icons.Info
report("gutter and lualine share icons", signs_ok and lualine_ok, "signs=" .. tostring(signs_ok) .. " lualine=" .. tostring(lualine_ok))

local dir = os.getenv("NVIM_TEST_DIR") .. "/tsxproject/"
vim.fn.mkdir(dir, "p")
vim.fn.writefile({ "{}" }, dir .. ".oxlintrc.json")
vim.fn.writefile({ "const x: number = 'a'" }, dir .. "t.tsx")
vim.cmd("edit " .. vim.fn.fnameescape(dir .. "t.tsx"))
local function by_source()
	local found = {}
	for _, d in ipairs(vim.diagnostic.get(0, { lnum = 0 })) do
		found[d.source or "?"] = d.severity
	end
	return found
end
vim.wait(20000, function()
	local f = by_source()
	return f.ts ~= nil and f.oxc ~= nil
end, 200)
vim.wait(1000)
local found = by_source()
report(
	"ts error and oxc warning on line 1",
	found.ts == S.ERROR and found.oxc == S.WARN,
	"ts=" .. tostring(found.ts) .. " oxc=" .. tostring(found.oxc)
)

local prio, first_text = {}, nil
for _, m in ipairs(vim.api.nvim_buf_get_extmarks(0, -1, { 0, 0 }, { 0, -1 }, { details = true })) do
	local d = m[4]
	if d.sign_hl_group then
		prio[d.sign_hl_group] = d.priority
	end
	if d.virt_text and not first_text then
		local t = ""
		for _, chunk in ipairs(d.virt_text) do
			t = t .. chunk[1]
		end
		first_text = vim.trim(t)
	end
end
local e, w = prio.DiagnosticSignError, prio.DiagnosticSignWarn
report("error sign outranks warning sign", e ~= nil and w ~= nil and e > w, "error=" .. tostring(e) .. " warn=" .. tostring(w))
report(
	"inline text starts with ●",
	first_text ~= nil and vim.startswith(first_text, "●"),
	"text=" .. tostring(first_text and first_text:sub(1, 40))
)

for _, client in ipairs(vim.lsp.get_clients()) do
	client:stop()
end
print(table.concat(results, "\n"))
print(fail == 0 and "PASS" or ("FAIL: " .. fail .. " of " .. #results))
vim.cmd(fail == 0 and "qa!" or "cq!")
