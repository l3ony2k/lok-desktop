-- Touchpad speed curves (2026-12-27).
-- The default below never changes from the GUI. Settings > Touchpad writes the user's own curves to
-- ~/.config/illogical-impulse/touchpad.lua; if that file is missing or broken the default is used.
-- Back to the default by hand: delete that file, then `hyprctl reload`.
--
-- Pointer and scroll curves of the user's MacBook (tracking speed 2.0, scroll speed 0.3125), measured there
-- 2026-12-27 and converted to this pad (31.15 units/mm) and panel (302 mm, scale 1.6). Pointer: a swipe
-- crosses the same share of the screen; scroll: the same number of text lines.
--   finger mm/s        10    40   120   250
--   cursor  mm/mm    0.87  1.76  4.19  8.25
--   content mm/mm    2.47  1.22  1.30  1.97
-- Custom profiles ignore `sensitivity`. Regenerate with asus/touchpad-curves.py points
-- (needed again if the panel scale changes).
local M = {}

M.default = {
    pointer = "0.1646 0.000000 0.020298 0.049399 0.087322 0.134086 0.189712 0.254219 0.327627 0.409954 0.501222 0.601448 0.710653 0.828857 0.956079 1.092338 1.237654 1.392047 1.555536 1.728141 1.909881 2.100776 2.300845 2.510109 2.728586 2.956297 3.193260 3.439496 3.695023 3.959862 4.234032 4.517553 4.810444 5.112725 5.424415 5.745534 6.076101 6.416136 6.765659 7.124690 7.493247 7.871350 8.259019 8.656274 9.063134 9.479618 9.905747 10.341539 10.787015 11.242193 11.707094 12.181737 12.666142 13.160328 13.664314 14.178121 14.701768 15.235274 15.778659 16.331943 16.895145 17.468285 18.051382 18.644452 19.242248",
    scroll = "0.1646 0.000000 0.069148 0.134819 0.163957 0.185119 0.209994 0.231006 0.248806 0.270981 0.301600 0.331877 0.361846 0.391536 0.420970 0.450168 0.479146 0.520299 0.564083 0.608511 0.653546 0.699156 0.745314 0.791992 0.839167 0.886817 0.934923 0.983466 1.040064 1.104948 1.170758 1.237461 1.305026 1.373428 1.442638 1.512633 1.583389 1.654886 1.727101 1.800017 1.873614 1.947875 2.022783 2.104717 2.198638 2.293566 2.389478 2.486353 2.584168 2.682906 2.782545 2.883068 2.984457 3.086695 3.189765 3.293653 3.398342 3.503819 3.610069 3.717078 3.824835 3.933325 4.047888 4.170085 4.293175",
}

local function valid(s)
    if type(s) ~= "string" then return false end
    local n = 0
    for word in s:gmatch("%S+") do
        local x = tonumber(word)
        if not x or x ~= x or x < 0 or x > 1000 then return false end
        n = n + 1
    end
    return n == 65 -- step + 64 points
end

function M.current()
    local dir = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
    local ok, user = pcall(dofile, dir .. "/illogical-impulse/touchpad.lua")
    if not ok or type(user) ~= "table" then user = {} end
    return {
        pointer = valid(user.pointer) and user.pointer or M.default.pointer,
        scroll = valid(user.scroll) and user.scroll or M.default.scroll,
        momentum = user.momentum ~= false,
        glide = type(user.glide) == "number" and user.glide >= 0.3 and user.glide <= 3 and user.glide or 1,
    }
end

-- Scroll momentum, one glide for every program (plugin loaded by ~/.local/bin/kinetic-scroll, which
-- calls this again once it is in). Decay and launch speed fitted to the user's MacBook, 2026-12-27.
-- Off = programs that have their own momentum use that again.
function M.momentum(c)
    if not (hl.plugin and hl.plugin.kinetic_scroll) then return end -- the options do not exist yet
    c = c or M.current()
    hl.config({ plugin = { kinetic_scroll = {
        enabled = c.momentum and 1 or 0,
        decel = 0.955 ^ (1 / c.glide), -- speed kept per 16 ms; distance grows in step with glide
        delta_multiplier = 1.6,
        disable_in_browser = 0, -- browsers too, so all programs glide alike
    } } })
end

function M.apply(name)
    local c = M.current()
    hl.device({
        name = name or "elan-touchpad",
        accel_profile = "custom " .. c.pointer,
        scroll_points = c.scroll,
    })
    pcall(M.momentum, c)
end

return M
