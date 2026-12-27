-- Touchpad speed curves (2026-12-27).
-- The default below never changes from the GUI. Settings > Touchpad writes the user's own curves to
-- ~/.config/illogical-impulse/touchpad.lua; if that file is missing or broken the default is used.
-- Back to the default by hand: delete that file, then `hyprctl reload`.
--
-- The default is what the user settled on by feel, 2026-12-27: the MacBook curves below, with the pointer
-- curve reached at 1.7x the finger speed (SHIFT in asus/touchpad-curves.py) and 60 % of the Mac's glide.
--
-- Pointer and scroll curves of the user's MacBook (tracking speed 2.0, scroll speed 0.3125), measured there
-- 2026-12-27 and converted to this pad (31.15 units/mm) and panel (302 mm, scale 1.6). Pointer: a swipe
-- crosses the same share of the screen; scroll: the same number of text lines.
--   finger mm/s        10    40   120   250
--   cursor  mm/mm    0.76  1.28  2.69  5.03
--   content mm/mm    2.47  1.22  1.30  1.97
-- Custom profiles ignore `sensitivity`. Regenerate with asus/touchpad-curves.py points
-- (needed again if the panel scale changes).
local M = {}

M.default = {
    pointer = "0.2798 0.000000 0.034507 0.083978 0.148447 0.227946 0.322510 0.432172 0.556966 0.696922 0.852077 1.022462 1.208110 1.409057 1.625334 1.856975 2.104012 2.366480 2.644411 2.937840 3.246798 3.571319 3.911436 4.267185 4.638596 5.025705 5.428542 5.847143 6.281539 6.731765 7.197854 7.679840 8.177755 8.691633 9.221505 9.767408 10.329372 10.907431 11.501620 12.111973 12.738520 13.381295 14.040332 14.715666 15.407328 16.115351 16.839770 17.580616 18.337926 19.111728 19.902060 20.708953 21.532441 22.372558 23.229334 24.102806 24.993006 25.899966 26.823720 27.764303 28.721746 29.696085 30.687349 31.695568 32.711822",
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
        decel = 0.926 ^ (1 / c.glide), -- speed kept per 16 ms (Mac: 0.955); distance grows in step with glide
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
