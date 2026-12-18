local M = {}

local uv = vim.uv or vim.loop

local defaults = {
	transparent = true,
}

local state = {
	config = defaults,
	watcher = nil,
}

local function join(...)
	return table.concat({ ... }, "/")
end

local function normalize_hex(value)
	if type(value) ~= "string" then
		return nil
	end

	value = value:gsub("^#", ""):gsub("%s+", "")
	if value:match("^%x%x%x%x%x%x$") then
		return "#" .. value:lower()
	end
	return nil
end

local function hex_to_rgb(hex)
	hex = normalize_hex(hex)
	if not hex then
		return nil
	end

	return {
		r = tonumber(hex:sub(2, 3), 16),
		g = tonumber(hex:sub(4, 5), 16),
		b = tonumber(hex:sub(6, 7), 16),
	}
end

local function rgb_to_hex(rgb)
	return string.format("#%02x%02x%02x", rgb.r, rgb.g, rgb.b)
end

local function mix(a, b, amount)
	local ca = hex_to_rgb(a)
	local cb = hex_to_rgb(b)
	if not ca or not cb then
		return normalize_hex(a) or normalize_hex(b)
	end

	local function channel(x, y)
		return math.floor(x + (y - x) * amount + 0.5)
	end

	return rgb_to_hex({
		r = channel(ca.r, cb.r),
		g = channel(ca.g, cb.g),
		b = channel(ca.b, cb.b),
	})
end

local function luminance(hex)
	local rgb = hex_to_rgb(hex)
	if not rgb then
		return 0
	end

	local function linear(channel)
		channel = channel / 255
		if channel <= 0.03928 then
			return channel / 12.92
		end
		return ((channel + 0.055) / 1.055) ^ 2.4
	end

	return 0.2126 * linear(rgb.r) + 0.7152 * linear(rgb.g) + 0.0722 * linear(rgb.b)
end

local function read_file(path)
	local ok, lines = pcall(vim.fn.readfile, path)
	if not ok or not lines or #lines == 0 then
		return nil
	end
	return table.concat(lines, "\n")
end

local function read_json_scheme(path)
	local content = read_file(path)
	if not content then
		return nil
	end

	local ok, decoded = pcall(vim.json.decode, content)
	if not ok or type(decoded) ~= "table" or type(decoded.colours) ~= "table" then
		return nil
	end

	return {
		colours = decoded.colours,
		mode = decoded.mode,
		path = path,
	}
end

local function read_hypr_scheme(path)
	local content = read_file(path)
	if not content then
		return nil
	end

	local colours = {}
	for name, value in content:gmatch("%$([%w_]+)%s*=%s*(%x%x%x%x%x%x)") do
		colours[name] = value
	end

	if not colours.primary then
		return nil
	end

	local surface = colours.surface or colours.background or "000000"
	return {
		colours = colours,
		mode = luminance(surface) > 0.5 and "light" or "dark",
		path = path,
	}
end

local function scheme_candidates()
	local home = vim.env.HOME
	local xdg_state = vim.env.XDG_STATE_HOME or join(home, ".local", "state")
	local xdg_config = vim.env.XDG_CONFIG_HOME or join(home, ".config")

	return {
		{ path = vim.env.CAELESTIA_SCHEME_PATH or join(xdg_state, "caelestia", "scheme.json"), reader = read_json_scheme },
		{ path = join(xdg_config, "hypr", "scheme", "current.conf"), reader = read_hypr_scheme },
		{ path = join(xdg_config, "hypr", "scheme", "default.conf"), reader = read_hypr_scheme },
	}
end

local function read_scheme()
	for _, candidate in ipairs(scheme_candidates()) do
		local scheme = candidate.reader(candidate.path)
		if scheme then
			return scheme
		end
	end
	return nil
end

local function c(colours, name, fallback)
	return normalize_hex(colours[name]) or fallback
end

local function set(group, spec)
	vim.api.nvim_set_hl(0, group, spec)
end

local function apply_transparency()
	if not state.config.transparent then
		return
	end

	for _, group in ipairs({
		"Normal",
		"NormalNC",
		"EndOfBuffer",
		"SignColumn",
		"StatusLine",
		"StatusLineNC",
		"TabLine",
		"TabLineFill",
		"TabLineSel",
		"ColorColumn",
		"NvimTreeNormal",
		"NvimTreeNormalNC",
		"NvimTreeEndOfBuffer",
		"NvimTreeSignColumn",
	}) do
		set(group, { bg = "none" })
	end
end

function M.apply()
	local scheme = read_scheme()
	if not scheme then
		apply_transparency()
		return
	end

	local colours = scheme.colours
	local mode = scheme.mode == "light" and "light" or "dark"

	local surface = c(colours, "surface", mode == "light" and "#fff8f6" or "#131317")
	local surface_container = c(colours, "surfaceContainer", surface)
	local surface_high = c(colours, "surfaceContainerHigh", surface_container)
	local on_surface = c(colours, "onSurface", mode == "light" and "#231917" or "#e5e1e7")
	local on_surface_variant = c(colours, "onSurfaceVariant", on_surface)
	local outline = c(colours, "outline", on_surface_variant)
	local outline_variant = c(colours, "outlineVariant", outline)
	local primary = c(colours, "primary", "#c2c1ff")
	local on_primary = c(colours, "onPrimary", mode == "light" and "#ffffff" or "#2a2a60")
	local secondary = c(colours, "secondary", primary)
	local secondary_container = c(colours, "secondaryContainer", surface_high)
	local tertiary = c(colours, "tertiary", primary)
	local on_tertiary = c(colours, "onTertiary", on_primary)
	local error = c(colours, "error", "#ffb4ab")
	local success = c(colours, "success", "#b5ccba")
	local red = c(colours, "red", error)
	local peach = c(colours, "peach", tertiary)
	local yellow = c(colours, "yellow", tertiary)
	local green = c(colours, "green", success)
	local teal = c(colours, "teal", secondary)
	local blue = c(colours, "blue", primary)
	local mauve = c(colours, "mauve", primary)
	local pink = c(colours, "pink", tertiary)
	local overlay1 = c(colours, "overlay1", outline)

	local cursor_line = mix(surface, primary, mode == "light" and 0.11 or 0.18)
	local color_column = mix(surface, primary, mode == "light" and 0.06 or 0.09)
	local visual = mix(surface, secondary, mode == "light" and 0.22 or 0.27)
	local subtle = mix(surface, outline, mode == "light" and 0.14 or 0.18)

	set("Normal", { fg = on_surface, bg = state.config.transparent and "none" or surface })
	set("NormalNC", { fg = on_surface, bg = state.config.transparent and "none" or surface })
	set("EndOfBuffer", { fg = surface, bg = state.config.transparent and "none" or surface })
	set("SignColumn", { bg = state.config.transparent and "none" or surface })
	set("ColorColumn", { bg = color_column })

	set("CursorLine", { bg = cursor_line })
	set("CursorLineNr", { fg = primary, bg = cursor_line, bold = true })
	set("LineNr", { fg = outline })

	set("Visual", { bg = visual })
	set("Search", { fg = on_primary, bg = primary })
	set("IncSearch", { fg = on_tertiary, bg = tertiary })
	set("CurSearch", { fg = on_tertiary, bg = tertiary })

	set("Pmenu", { fg = on_surface, bg = surface_container })
	set("PmenuSel", { fg = on_primary, bg = primary })
	set("PmenuSbar", { bg = surface_high })
	set("PmenuThumb", { bg = primary })

	set("NormalFloat", { fg = on_surface, bg = surface_container })
	set("FloatBorder", { fg = outline_variant, bg = surface_container })
	set("FloatTitle", { fg = primary, bg = surface_container, bold = true })

	set("StatusLine", { fg = on_surface, bg = state.config.transparent and "none" or surface_high })
	set("StatusLineNC", { fg = outline, bg = state.config.transparent and "none" or surface_container })
	set("StatusLineBold", { fg = primary, bg = state.config.transparent and "none" or surface_high, bold = true })
	set("TabLineFill", { fg = outline, bg = state.config.transparent and "none" or surface })

	set("DiagnosticError", { fg = error })
	set("DiagnosticWarn", { fg = c(colours, "yellow", tertiary) })
	set("DiagnosticInfo", { fg = secondary })
	set("DiagnosticHint", { fg = success })
	set("DiagnosticOk", { fg = success })

	set("Comment", { fg = overlay1, italic = true })
	set("Constant", { fg = peach })
	set("String", { fg = green })
	set("Character", { fg = green })
	set("Number", { fg = peach })
	set("Boolean", { fg = peach })
	set("Float", { fg = peach })
	set("Identifier", { fg = on_surface })
	set("Function", { fg = blue })
	set("Statement", { fg = mauve })
	set("Keyword", { fg = mauve })
	set("PreProc", { fg = pink })
	set("Type", { fg = yellow })
	set("Special", { fg = teal })
	set("Error", { fg = error })
	set("Todo", { fg = on_primary, bg = primary, bold = true })
	set("Directory", { fg = primary })
	set("MatchParen", { fg = primary, bg = secondary_container, bold = true })

	set("@comment", { link = "Comment" })
	set("@constant", { link = "Constant" })
	set("@string", { link = "String" })
	set("@number", { link = "Number" })
	set("@boolean", { link = "Boolean" })
	set("@function", { link = "Function" })
	set("@keyword", { link = "Keyword" })
	set("@type", { link = "Type" })
	set("@variable", { fg = on_surface })
	set("@property", { fg = teal })
	set("@punctuation", { fg = outline })
	set("@tag", { fg = red })
	set("@markup.link", { fg = blue, underline = true })

	set("NvimTreeNormal", { fg = on_surface, bg = state.config.transparent and "none" or surface })
	set("NvimTreeNormalNC", { fg = on_surface_variant, bg = state.config.transparent and "none" or surface })
	set("NvimTreeWinSeparator", { fg = subtle, bg = "none" })
	set("NvimTreeCursorLine", { bg = cursor_line })
	set("NvimTreeFolderIcon", { fg = primary })
	set("NvimTreeOpenedFolderName", { fg = primary, bold = true })
	set("NvimTreeGitDirty", { fg = tertiary })
	set("NvimTreeGitNew", { fg = success })
	set("NvimTreeGitDeleted", { fg = error })

	vim.g.caelestia_nvim_scheme_path = scheme.path
	vim.g.caelestia_nvim_scheme_mode = mode
end

local function watch_scheme_file()
	if not uv or not uv.new_fs_event or state.watcher then
		return
	end

	local home = vim.env.HOME
	local xdg_state = vim.env.XDG_STATE_HOME or join(home, ".local", "state")
	local scheme_path = vim.env.CAELESTIA_SCHEME_PATH or join(xdg_state, "caelestia", "scheme.json")
	local scheme_dir = vim.fn.fnamemodify(scheme_path, ":h")
	local scheme_file = vim.fn.fnamemodify(scheme_path, ":t")

	if vim.fn.isdirectory(scheme_dir) == 0 then
		return
	end

	state.watcher = uv.new_fs_event()
	state.watcher:start(scheme_dir, {}, function(_, filename)
		if not filename or filename == scheme_file then
			vim.schedule(M.apply)
		end
	end)
end

function M.setup(opts)
	state.config = vim.tbl_deep_extend("force", defaults, opts or {})

	M.apply()
	watch_scheme_file()

	vim.api.nvim_create_user_command("CaelestiaThemeReload", M.apply, { force = true })
	vim.api.nvim_create_autocmd({ "ColorScheme", "FocusGained" }, {
		group = vim.api.nvim_create_augroup("CaelestiaTheme", { clear = true }),
		callback = M.apply,
	})
end

return M
