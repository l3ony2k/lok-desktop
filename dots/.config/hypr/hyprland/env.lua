local home_dir = os.getenv("HOME")

-- Wayland
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Applications
-- Each directory once: this file runs again on every reload, with the value it set before. Upstream only
-- prepends, so the list grew by four per reload, and Quickshell rescans every .desktop file per entry.
local xdg_data_dirs, seen_dirs = {}, {}
for dir in (home_dir .. "/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:/usr/local/share:/usr/share:"
        .. (os.getenv("XDG_DATA_DIRS") or "")):gmatch("[^:]+") do
    if not seen_dirs[dir] then
        seen_dirs[dir] = true
        table.insert(xdg_data_dirs, dir)
    end
end
hl.env("XDG_DATA_DIRS", table.concat(xdg_data_dirs, ":"))

-- Themes
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("XDG_MENU_PREFIX", "plasma-")

-- Virtual environment
hl.env("ILLOGICAL_IMPULSE_VIRTUAL_ENV", home_dir .. "/.local/state/quickshell/.venv")
