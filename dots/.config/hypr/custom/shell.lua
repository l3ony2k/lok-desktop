-- ii <-> Noctalia (asus-arch-ops 2026-12-06, task noctalia-coexist)
--
-- One shell runs at a time; ~/.local/bin/lok-shell switches (Ctrl+Super+P) and keeps the
-- choice in ~/.local/state/lok-shell/current. This file:
--   1. autostart: the dots start ii with hl.exec_cmd("qs -c $qsConfig") at hyprland.start
--      (hyprland/shellOverrides/main.lua). wrap_autostart() rewrites exactly that command to
--      `lok-shell autostart`, which starts the saved shell. Called from custom/env.lua, which
--      loads before the dots' exec lists. If upstream ever changes the string, ii simply
--      starts as before.
--   2. keybinds: bind_keys() (called at the end of custom/keybinds.lua) rebinds every shell
--      key to one function that reads the state file on each press and sends the key to the
--      current shell: ii keeps its exact dots/custom dispatcher, Noctalia gets `noctalia msg`.
--      The ii-alive fallbacks the dots bind on the same keys (fuzzel, hyprshot, ...) are
--      dropped with them: they would also fire while Noctalia runs, since ii is not alive.

local M = {}

local stateFile = (os.getenv("XDG_STATE_HOME") or (HOME .. "/.local/state")) .. "/lok-shell/current"
local lokShell = HOME .. "/.local/bin/lok-shell"

function M.current()
    local f = io.open(stateFile, "r")
    if not f then return "ii" end
    local s = f:read("*l")
    f:close()
    if s == "noctalia" then return "noctalia" end
    return "ii"
end

function M.wrap_autostart()
    if M._wrapped then return end
    M._wrapped = true
    local exec = hl.exec_cmd
    hl.exec_cmd = function(cmd, ...)
        if cmd == "qs -c $qsConfig" then cmd = lokShell .. " autostart" end
        return exec(cmd, ...)
    end
end

-- Remove every bind on a key combo (the dots bind some combos twice: ii global + fallback).
local function unbind_all(key)
    for _ = 1, 4 do pcall(hl.unbind, key) end
end

local function as_dsp(d)
    if type(d) == "string" then return hl.dsp.exec_cmd(d) end
    return d
end

-- ii: dispatcher or command used while ii is the shell
-- noct: command (or dispatcher) used while Noctalia is the shell; nil = do nothing
local function shell_bind(key, ii, noct, opts)
    unbind_all(key)
    local iiDsp, noctDsp = as_dsp(ii), noct and as_dsp(noct)
    hl.bind(key, function()
        if M.current() == "noctalia" then
            if noctDsp then hl.dispatch(noctDsp) end
        else
            hl.dispatch(iiDsp)
        end
    end, opts)
end

local function only_in_ii(what)
    return "noctalia msg notification-show '{\"app_name\":\"Shell\",\"summary\":\"" .. what ..
        "\",\"body\":\"Only in ii. Ctrl+Super+P switches back.\",\"urgency\":\"low\",\"timeout_ms\":2500}'"
end

function M.bind_keys()
    local n = "noctalia msg "
    local g = function(name) return hl.dsp.global("quickshell:" .. name) end
    local qsScripts = "$HOME/.config/quickshell/ii/scripts"

    -- Launcher / overview / clipboard / emoji
    shell_bind("SUPER + Space", g("searchOnlyToggle"), n .. "panel-toggle launcher", { description = "Shell: Search" })
    shell_bind("SUPER + Tab", g("overviewWorkspacesToggle"), n .. "window-switcher", { description = "Shell: Overview" })
    shell_bind("XF86LaunchA", g("overviewWorkspacesToggle"), n .. "window-switcher")
    shell_bind("SUPER + V", g("overviewClipboardToggle"), n .. "panel-toggle clipboard", { description = "Utilities: Clipboard history" })
    shell_bind("SUPER + Period", g("overviewEmojiToggle"), n .. "panel-toggle launcher /emo", { description = "Utilities: Emoji picker" })

    -- Sidebars: ii's left sidebar is the system/scratchpad side, right is toggles + notifications
    for _, k in ipairs({ "SUPER + A", "SUPER + B", "SUPER + O" }) do
        shell_bind(k, g("sidebarLeftToggle"), n .. "panel-toggle control-center system", k == "SUPER + A" and { description = "Shell: Left sidebar" } or nil)
    end
    shell_bind("SUPER + ALT + A", g("sidebarLeftToggleDetach"), n .. "panel-toggle control-center system")
    shell_bind("SUPER + N", g("sidebarRightToggle"), n .. "panel-toggle control-center", { description = "Shell: Right sidebar" })
    shell_bind("SUPER + M", g("mediaControlsToggle"), n .. "panel-toggle control-center media", { description = "Shell: Media controls" })
    shell_bind("SUPER + J", g("barToggle"), n .. "bar-toggle", { description = "Shell: Show or hide the bar" })
    shell_bind("CTRL + ALT + Delete", g("sessionToggle"), n .. "panel-toggle session", { description = "Session: Session menu" })

    -- ii-only surfaces: say so instead of doing nothing
    shell_bind("SUPER + Slash", g("cheatsheetToggle"), only_in_ii("Cheatsheet"), { description = "Shell: This cheatsheet" })
    shell_bind("SUPER + K", g("oskToggle"), only_in_ii("On-screen keyboard"), { description = "Shell: On-screen keyboard" })
    shell_bind("SUPER + G", g("overlayToggle"), only_in_ii("Widget overlay"), { description = "Shell: Widget overlay" })
    -- Every key above and below carries a description: the cheatsheet (Super + /) only lists binds that have one.
    unbind_all("SUPER + SHIFT + T") -- screen translation removed (2026-12-26): it uploaded the screen to uguu.se

    -- Brightness (volume keys use wpctl in both shells and stay as they are)
    shell_bind("XF86MonBrightnessUp", "qs -c ii ipc call brightness increment || brightnessctl s 5%+",
        n .. "brightness-up", { locked = true, repeating = true })
    shell_bind("XF86MonBrightnessDown", "qs -c ii ipc call brightness decrement || brightnessctl s 5%-",
        n .. "brightness-down", { locked = true, repeating = true })

    -- Wallpaper and theme
    shell_bind("CTRL + SUPER + T", g("wallpaperSelectorToggle"), n .. "panel-toggle wallpaper", { description = "Shell: Change wallpaper" })
    shell_bind("CTRL + SUPER + ALT + T", g("wallpaperSelectorRandom"), n .. "wallpaper-random", { description = "Shell: Random wallpaper" })
    shell_bind("CTRL + SUPER + SHIFT + D", g("toggleLightDark"), n .. "theme-mode-toggle", { description = "Shell: Light or dark mode" })

    -- Screenshots, OCR, recording (ii's fallbacks work without ii)
    shell_bind("SUPER + ALT + S", g("regionScreenshot"), n .. "screenshot-region", { description = "Utilities: Screen snip" })
    -- F5 position (KEY_SYSRQ = Print): the snip tool instead of a silent full-screen copy (2026-12-26).
    -- Ctrl + F5 (Ctrl + Print) still takes the full screen: file + clipboard.
    shell_bind("Print", g("regionScreenshot"), n .. "screenshot-region", { description = "Utilities: Screen snip (F5 key)" })
    unbind_all("SUPER + SHIFT + A") -- Google Lens removed (2026-12-26): it uploaded the snip to uguu.se
    shell_bind("SUPER + SHIFT + X", g("regionOcr"),
        [[pidof slurp || (grim -g "$(slurp $SLURP_ARGS)" /tmp/ocr_image.png && tesseract /tmp/ocr_image.png stdout -l "$(tesseract --list-langs | awk 'NR>1{print $1}' | paste -sd+)" | wl-copy; rm -f /tmp/ocr_image.png)]], { description = "Utilities: Text recognition >> clipboard" })
    shell_bind("SUPER + SHIFT + R", g("regionRecord"), qsScripts .. "/videos/record.sh", { locked = true, description = "Utilities: Record region (no sound)" })
    shell_bind("SUPER + ALT + R", g("regionRecord"), qsScripts .. "/videos/record.sh", { locked = true })

    -- Settings: ii's settings app vs. Noctalia's settings window
    shell_bind("SUPER + I", settingsApp, n .. "settings-toggle", { description = "Shell: Settings" })

    -- Restart the current shell (ii still goes through the ii-restart check)
    unbind_all("CTRL + SUPER + R")
    hl.bind("CTRL + SUPER + R", hl.dsp.exec_cmd(lokShell .. " restart"),
        { description = "Shell: Restart widgets (checked)" })
end

return M
