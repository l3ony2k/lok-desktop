#!/usr/bin/env python3
"""qt_theme.py [dark|light]: lok colours, fonts and icons for Qt programs, without Plasma.

Writes ~/.config/qt6ct (plain Qt programs) and merges the lok colour scheme into kdeglobals (programs
built on KDE's libraries, e.g. EasyEffects, read their colours there). Without an argument the mode in
use is kept. Fonts and the icon theme come from kdeglobals, which system-font writes.
"""
import configparser
import os
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lok_palette import DARK, LIGHT, kde_scheme

CONFIG = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
QT = CONFIG / "qt6ct"
GLOBALS = CONFIG / "kdeglobals"


def read(path):
    # Section names such as "Colors:Header][Inactive" survive configparser as they are
    ini = configparser.RawConfigParser(strict=False, delimiters=("=",), comment_prefixes=("#",), interpolation=None)
    ini.optionxform = str
    if path.exists():
        ini.read_string(path.read_text())
    return ini


def write(path, text):
    path = path.resolve()  # keep symlinks into ~/.dotfiles
    if path.exists() and path.read_text() == text:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_text(text)
    if path.exists():
        tmp.chmod(path.stat().st_mode & 0o777)
    tmp.replace(path)


def dump(ini):
    return "\n".join(f"[{s}]\n" + "".join(f"{k}={v}\n" for k, v in ini.items(s)) for s in ini.sections())


def colours(mode):
    p = DARK if mode == "dark" else LIGHT
    dark = mode == "dark"
    text, dim = p["on_surface"], p["outline"]
    window = "#1a1a1a" if dark else "#f0f0f0"
    base = p["surface_container_low"] if dark else p["surface_container_lowest"]
    button = p["surface_container_high"] if dark else "#fafafa"
    line = p["outline_variant"]
    select = "#525252" if dark else "#bdbdbd"

    def group(fg, hi_text):
        # QPalette::ColorRole order; NoRole (17) is unused
        return [fg, button, p["surface_container_highest"], button, line, line, fg, fg, fg, base, window,
                "#000000", select, hi_text, p["link"], p["visited"], "#191919" if dark else "#fafafa", "#000000",
                p["surface_container_highest"] if dark else "#ffffff", text, dim, select]

    row = lambda c: ", ".join("#ff" + x.lstrip("#") for x in c)
    return ("[ColorScheme]\n" f"active_colors={row(group(text, text))}\n"
            f"inactive_colors={row(group(text, text))}\n" f"disabled_colors={row(group(dim, dim))}\n")


def main():
    ini = read(GLOBALS)
    mode = sys.argv[1] if len(sys.argv) > 1 else (
        "light" if ini.get("General", "ColorScheme", fallback="") == "LokLight" else "dark")
    if mode not in ("dark", "light"):
        sys.exit("usage: qt_theme.py [dark|light]")

    name, text = kde_scheme(mode)
    new = configparser.RawConfigParser(strict=False, delimiters=("=",), interpolation=None)
    new.optionxform = str
    new.read_string(text)
    for s in new.sections():
        if not ini.has_section(s):
            ini.add_section(s)
        for k, v in new.items(s):
            if (s, k) not in (("General", "Name"), ("General", "shadeSortColumn")):
                ini.set(s, k, v)
    if ini.has_section("KDE"):
        ini.set("KDE", "widgetStyle", "Fusion")
    ini.remove_option("General", "ColorSchemeHash")
    write(GLOBALS, dump(ini))

    font = ini.get("General", "font", fallback="IBM Plex Sans,10.5,-1,5,400,0,0,0,0,0,0,0,0,0,0,1")
    fixed = ini.get("General", "fixed", fallback=font)
    icons = ini.get("Icons", "Theme", fallback="Papirus-Dark")
    # Small monochrome icons are drawn for one background; "<theme>-light" holds the dark-on-light ones
    if mode == "light" and (Path.home() / ".local/share/icons" / f"{icons}-light").is_dir():
        icons += "-light"
    scheme = QT / "colors" / f"lok-{mode}.conf"
    write(scheme, colours(mode))
    # qt6ct watches its folder: running programs follow
    write(QT / "qt6ct.conf", f"""[Appearance]
color_scheme_path={scheme}
custom_palette=true
icon_theme={icons}
standard_dialogs=xdgdesktopportal
style=Fusion

[Fonts]
fixed="{fixed}"
general="{font}"

[Interface]
activate_item_on_single_click=0
buttonbox_layout=0
cursor_flash_time=1000
dialog_buttons_have_icons=0
double_click_interval=400
gui_effects=@Invalid()
keyboard_scheme=2
menus_have_icons=true
show_shortcuts_in_context_menus=true
stylesheets=@Invalid()
toolbutton_style=4
underline_shortcut=1
wheel_scroll_lines=3
""")


if __name__ == "__main__":
    main()
