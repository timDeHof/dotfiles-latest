local logo = {
	"██████╗ ███████╗██╗  ██╗ ██████╗ ████████╗████████╗██████╗  ██████╗  ██████╗ ",
	"██╔══██╗██╔════╝██║  ██║██╔═══██╗╚══██╔══╝╚══██╔══╝██╔══██╗██╔═══██╗██╔════╝ ",
	"██║  ██║█████╗  ███████║██║   ██║   ██║      ██║   ██║  ██║██║   ██║██║  ███╗",
	"██║  ██║██╔══╝  ██╔══██║██║   ██║   ██║      ██║   ██║  ██║██║   ██║██║   ██║",
	"██████╔╝███████╗██║  ██║╚██████╔╝   ██║      ██║   ██████╔╝╚██████╔╝╚██████╔╝",
	"╚═════╝ ╚══════╝╚═╝  ╚═╝ ╚═════╝    ╚═╝      ╚═╝   ╚═════╝  ╚═════╝  ╚═════╝ ",
	"",
	"",
}

-- This file loads before plugins/ui.lua sets up mini.icons, so use the module, not the MiniIcons global
local icons = require("mini.icons")

-- `keymap` is only shown next to the entry. `key` is the dashboard-local key that runs it
local function entry(key, icon, desc, keymap, action)
	local glyph, hl = icons.get(icon[1], icon[2])
	return {
		key = key,
		icon = glyph .. "  ",
		icon_hl = hl,
		desc = desc,
		keymap = keymap and (keymap .. "  ") or nil,
		action = action,
	}
end

require("dashboard").setup({
	theme = "doom",
	-- Keep the global statusline. The tabline only shows with 2+ tabs anyway
	hide = { statusline = false, tabline = false },
	config = {
		header = logo,
		vertical_center = true,
		center = {
			entry("f", { "lsp", "file" }, "Find files", ";f", function()
				Snacks.picker.files({ hidden = true })
			end),
			entry("r", { "lsp", "text" }, "Live grep", ";r", function()
				Snacks.picker.grep({ hidden = true })
			end),
			entry("o", { "lsp", "reference" }, "Recent files", nil, function()
				Snacks.picker.recent()
			end),
			entry("e", { "filetype", "oil" }, "File explorer", "sf", function()
				require("oil").open_float(nil, { preview = {} })
			end),
			entry("g", { "filetype", "git" }, "Lazygit", ";g", Dehottdog.lazygit.open),
			entry("c", { "default", "lsp" }, "Claude Code", "<leader>ac", "ClaudeCode"),
			entry("u", { "lsp", "package" }, "Update plugins", nil, function()
				vim.pack.update()
			end),
			entry("q", { "lsp", "null" }, "Quit", nil, "qa"),
		},
		footer = function()
			local now = os.time()
			-- Day without a leading zero, since %-d is not portable
			local day = tonumber(os.date("%d", now))
			return { "", os.date("%A, %b ", now) .. day .. os.date(" %Y · %H:%M", now) }
		end,
	},
})
