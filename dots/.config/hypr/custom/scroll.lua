-- One touchpad scroll speed for every program (2026-12-27).
-- The pad's curve (scroll_points in general.lua) already gives the logical px the content should
-- move. Toolkits then multiply that by their own constant; this file cancels it, so all programs
-- move the same distance. The toolkit is recognised when a window opens, from the libraries its
-- process has mapped: new programs need no entry here.
-- Tune the speed of everything: `speed`. One odd program: `class`.
local M = {}

M.speed = 1.0

-- How much each toolkit amplifies a touchpad pixel, measured with a synthetic finger scroll.
-- First match wins (Chromium also maps GTK, Flutter and WebKitGTK sit on GTK3).
M.toolkits = {
    { "chromium", { "chrome_100_percent.pak", "v8_context_snapshot", "libcef.so" }, 12 },
    { "firefox",  { "libxul.so" }, 4 },
    { "flutter",  { "libflutter_linux_gtk.so" }, 5.3 },
    { "webkit",   { "libwebkit2gtk", "libwebkitgtk" }, 4 },
    -- Qt before GTK: with XDG_CURRENT_DESKTOP=gnome (ii Settings) Qt loads its GTK3 platform theme,
    -- so a Qt program maps libgtk-3 too and would get 1/9 of the speed.
    -- Every Qt program here maps both Qt Quick and Qt Widgets (platform theme); only real
    -- Qt Quick programs load QML modules. Classic Qt scrolls by lines: about 5 px in text views.
    { "qtquick",  { "/qt6/qml/" }, 1 },
    { "qtwidgets", { "libQt6Widgets.so", "libQt5Widgets.so" }, 5.5 },
    { "gtk4",     { "libgtk-4.so" }, 2.5 },
    -- grows with the view: height^(2/3) / 10, so 8.6 at 800 px and 10 at 1000 px
    { "gtk3",     { "libgtk-3.so" }, 9 },
}
M.other = 1 -- kitty (touch_scroll_multiplier 1), winit, gpui...

-- Amplification by window class (lower case, Lua pattern), for programs with their own scrolling
-- code or whose process cannot be inspected.
M.class = {
    ["telegram"] = 2.5, -- its own factor on Wayland (from its source, not measured)
    ["1password"] = 12, -- Electron, but the process may hide its memory map
    ["onepassword"] = 12,
    ["twinnel"] = 5, -- MyGo: a GTK3 window with its own scrolling, 50 px per GDK step of 10
    ["dolphin"] = 10, -- its own icon view, faster than other Qt lists
}

function M.toolkit(pid)
    local f = pid and pid > 0 and io.open("/proc/" .. pid .. "/maps", "r")
    if not f then return nil end
    local maps = f:read("a") or ""
    f:close()
    for _, t in ipairs(M.toolkits) do
        for _, lib in ipairs(t[2]) do
            if maps:find(lib, 1, true) then return t[1], t[3] end
        end
    end
    return "other", M.other
end

function M.amplification(w)
    local class = (w.initial_class ~= "" and w.initial_class or w.class or ""):lower()
    for pattern, a in pairs(M.class) do
        if class:find(pattern) then return a, "class" end
    end
    local kit, a = M.toolkit(w.pid)
    return a or M.other, kit or "unreadable"
end

function M.apply(w)
    if not w or not w.address then return end
    hl.dispatch(hl.dsp.window.set_prop({
        window = "address:" .. w.address,
        prop = "scroll_touchpad",
        value = string.format("%.4f", M.speed / (M.amplification(w))),
    }))
end

function M.setup()
    hl.on("window.open", function(w) pcall(M.apply, w) end)
    hl.on("config.reloaded", function()
        for _, w in ipairs(hl.get_windows()) do pcall(M.apply, w) end
    end)
end

return M
