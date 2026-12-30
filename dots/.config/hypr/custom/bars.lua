-- Title bars on floating windows: drag to move, buttons to minimize / maximize / close (2026-12-30).
-- Plugin hyprbars, loaded after login by ~/.local/bin/title-bars, which calls setup() once it is in;
-- custom/general.lua calls it again on every config reload (the plugin forgets its buttons then).
local M = {}

-- Programs that say they draw their own title bar (Winc, Brave, GTK) are skipped by the plugin itself, a local
-- change in asus/src/hyprbars. The others are listed in title-bar-exceptions.txt, one window class per line, * matches
-- anything: Settings > Interface > Title bars writes it through `title-bars exceptions`.
local here = debug.getinfo(1, "S").source:match("^@(.*/)") or (os.getenv("HOME") .. "/.config/hypr/custom/")

function M.exceptions()
    local names = {}
    local f = io.open(here .. "title-bar-exceptions.txt")
    if f then
        for line in f:lines() do
            if line ~= "" and line:sub(1, 1) ~= "#" then
                names[#names + 1] = (line:gsub("[^%w%s_\128-\255]", "\\%0"):gsub("\\%*", ".*"))
            end
        end
        f:close()
    end
    local class = #names > 0 and "^(?i:" .. table.concat(names, "|") .. ")$" or "^(no program)$"
    hl.window_rule({ name = "bars-own", match = { float = true, class = class }, ["hyprbars:no_bar"] = true })
end

local function colors()
    local c = { background = "#111111", on_surface = "#f0f0f0", on_surface_variant = "#c2c2c2" }
    local f = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state")
        .. "/quickshell/user/generated/colors.json")
    if f then
        local s = f:read("a")
        f:close()
        for k in pairs(c) do c[k] = s:match('"' .. k .. '"%s*:%s*"(#%x%x%x%x%x%x)"') or c[k] end
    end
    c.bar = c.background == "#111111" and "#1a1a1a" or c.background -- the shell bar's colour (--lok-bar)
    for k, v in pairs(c) do c[k] = "rgb(" .. v:sub(2) .. ")" end
    return c
end

function M.setup()
    if not (hl.plugin and hl.plugin.hyprbars) then return end -- the options do not exist yet
    -- Once per config load: loading the plugin reloads the config, and a second call would add every button twice.
    if M.done then return end
    M.done = true
    local c = colors()
    hl.config({ plugin = { hyprbars = {
        enabled = true,
        bar_height = 30,
        bar_color = c.bar,
        ["col.text"] = c.on_surface_variant,
        bar_text_font = "IoskeleyMonoTerm Nerd Font",
        bar_text_size = 10,
        bar_part_of_window = true,
        bar_precedence_over_border = true,
        bar_padding = 8,
        bar_button_padding = 8,
        on_double_click = "~/.local/bin/title-bars maximize",
    } } })
    -- right to left
    for _, b in ipairs({ { "󰖭", "close" }, { "󰖯", "maximize" }, { "󰖰", "minimize" } }) do
        hl.plugin.hyprbars.add_button({
            bg_color = c.bar, fg_color = c.on_surface, size = 16,
            icon = b[1], action = "~/.local/bin/title-bars " .. b[2],
        })
    end
    hl.window_rule({ name = "bars-not-tiled", match = { float = false }, ["hyprbars:no_bar"] = true })
    M.exceptions()
    hl.window_rule({ name = "bars-pip", match = { float = true, title = "^([Pp]icture.in.[Pp]icture)$" }, ["hyprbars:no_bar"] = true })
end

return M
