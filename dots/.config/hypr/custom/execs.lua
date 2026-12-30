-- put former exec commands outside the func and former exec-once commands inside
hl.on("hyprland.start", function()
    -- Programs in ~/.config/autostart (what "open at login" switches in apps write):
    -- Magpie, Twinnel, 1Password, ... This session never runs that folder by itself.
    hl.exec_cmd("$HOME/.local/bin/user-autostart")

    -- Scroll momentum plugin. Loaded after the session is up, never from the config: loading it while
    -- Hyprland starts can hang the login. It stays off by itself after a crash (see the script).
    hl.exec_cmd("sleep 4 && $HOME/.local/bin/kinetic-scroll load")

    -- Title bars on floating windows, the same way and after it.
    hl.exec_cmd("sleep 8 && $HOME/.local/bin/title-bars load")

    -- Input method framework (rime / 雾凇拼音 runs inside it)
    hl.exec_cmd("fcitx5 -d --replace")

    -- Cursor: overrides the dots' default Bibata setcursor in hyprland/execs.lua
    hl.exec_cmd("hyprctl setcursor McMojave-cursors 40")
    hl.exec_cmd("sleep 2 && gsettings set org.gnome.desktop.interface cursor-theme McMojave-cursors && gsettings set org.gnome.desktop.interface cursor-size 40")
    -- X11 apps under XWayland are unscaled (force_zero_scaling); Xft.dpi 154 = 96 x 1.6
    -- lets apps that read it (Steam, Chromium/Electron on X11) draw at the screen scale.
    hl.exec_cmd("echo Xft.dpi: 154 | xrdb -merge")

end)
