-- Title bars on floating windows: drag to move, buttons to minimize / maximize / close (2026-12-30).
-- Plugin hyprbars, loaded after login by ~/.local/bin/title-bars, which calls setup() once it is in;
-- custom/general.lua calls it again on every config reload (the plugin forgets its buttons then).
local M = {}

-- These draw their own top bar, which can already be dragged.
local own_bar = {
    "brave-.*", "librewolf", "steam", "spotify", "org.quickshell", "dev.noctalia.*",
    "org.gnome.*", "xdg-desktop-portal-gtk",
}

local function colors()
    local c = { surface_container = "#262626", on_surface = "#ededed", on_surface_variant = "#b4b4b4" }
    local f = io.open((os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state")
        .. "/quickshell/user/generated/colors.json")
    if f then
        local s = f:read("a")
        f:close()
        for k in pairs(c) do c[k] = s:match('"' .. k .. '"%s*:%s*"(#%x%x%x%x%x%x)"') or c[k] end
    end
    for k, v in pairs(c) do c[k] = "rgb(" .. v:sub(2) .. ")" end
    return c
end

function M.setup()
    if not (hl.plugin and hl.plugin.hyprbars) then return end -- the options do not exist yet
    local c = colors()
    hl.config({ plugin = { hyprbars = {
        enabled = true,
        bar_height = 24,
        bar_color = c.surface_container,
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
            bg_color = c.surface_container, fg_color = c.on_surface, size = 16,
            icon = b[1], action = "~/.local/bin/title-bars " .. b[2],
        })
    end
    hl.window_rule({ name = "bars-not-tiled", match = { float = false }, ["hyprbars:no_bar"] = true })
    hl.window_rule({ name = "bars-own", match = { class = "^(" .. table.concat(own_bar, "|") .. ")$" }, ["hyprbars:no_bar"] = true })
    hl.window_rule({ name = "bars-pip", match = { title = "^([Pp]icture.in.[Pp]icture)$" }, ["hyprbars:no_bar"] = true })
end

return M
