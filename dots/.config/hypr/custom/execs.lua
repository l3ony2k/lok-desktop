-- put former exec commands outside the func and former exec-once commands inside
hl.on("hyprland.start", function()
    -- Magpie: tray at login. Its own "autostart" only writes an XDG .desktop,
    -- which this Hyprland/UWSM session never runs (xdg-desktop-autostart.target
    -- is not pulled in), so start it here instead.
    hl.exec_cmd("magpie tray")

    -- Scroll momentum plugin. Loaded after the session is up, never from the config: loading it while
    -- Hyprland starts can hang the login. It stays off by itself after a crash (see the script).
    hl.exec_cmd("sleep 4 && $HOME/.local/bin/kinetic-scroll load")

    -- Input method framework (rime / 雾凇拼音 runs inside it)
    hl.exec_cmd("fcitx5 -d --replace")

    -- Cursor: overrides the dots' default Bibata setcursor in hyprland/execs.lua
    hl.exec_cmd("hyprctl setcursor McMojave-cursors 40")
    hl.exec_cmd("sleep 2 && gsettings set org.gnome.desktop.interface cursor-theme McMojave-cursors && gsettings set org.gnome.desktop.interface cursor-size 40")
    -- X11 apps under XWayland are unscaled (force_zero_scaling); Xft.dpi 154 = 96 x 1.6
    -- lets apps that read it (Steam, Chromium/Electron on X11) draw at the screen scale.
    hl.exec_cmd("echo Xft.dpi: 154 | xrdb -merge")

end)
