#!/usr/bin/env python3
"""Write the Winc themes "Lok Dark" and "Lok Light" from lok_palette.py.

  winc_themes.py [DIR]     default ~/.config/winc/themes

Run by apply-lok.sh. Both files are written every time (Winc switches between them itself), only when
their content changes, and as real files: Winc refuses symlinks.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lok_palette import DARK, LIGHT, TERM

ANSI = ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"]


def theme(mode):
    dark = mode == "dark"
    p, t = (DARK if dark else LIGHT), TERM[mode]
    text, muted, dim = p["on_surface"], p["on_surface_variant"], p["outline"]
    green, yellow, blue, purple, cyan = t[2], t[3], t[4], t[5], t[6]
    quiet = muted if dark else dim
    git = {"modified": blue, "added": green, "deleted": p["error"]}
    return {
        "name": f"Lok {mode.capitalize()}", "base": "winc-night" if dark else "winc-day", "dark": dark,
        "tintedTab": True, "tintedRows": True,
        "colors": {
            "frame": "#1a1a1a" if dark else p["background"],
            "card": p["surface_container_low"],
            "popup": p["surface_container"] if dark else "#ffffff",
            "text": text, "textMuted": muted, "textDim": dim, "accent": p["primary"],
            # dark: a mid grey, not the inverted accent, so button labels stay readable
            "accentFill": p["primary_container"] if dark else p["primary"],
            "selection": p["surface_container_highest"], "error": p["error"], "warning": p["warning"],
            "gutter": {"normal": "#777777" if dark else "#8f8f8f", "current": text},
            "git": {**git, "conflict": purple, "untracked": yellow},
            "diff": git,
            "syntax": {
                "text": text, "keyword": purple, "type": cyan, "string": green, "number": yellow, "comment": dim,
                "function": blue, "decorator": dim, "property": muted, "interpolation": yellow, "variable": text,
                "parameter": muted, "constant": cyan, "namespace": quiet, "builtin": cyan, "operator": quiet,
                "tag": purple, "attribute": muted, "escape": yellow, "macro": blue,
            },
            "ansi": {**{n: t[i] for i, n in enumerate(ANSI)},
                     **{"bright" + n.capitalize(): t[i + 8] for i, n in enumerate(ANSI)}},
        },
    }


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
        os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "winc", "themes")
    os.makedirs(out, exist_ok=True)
    for mode in ("dark", "light"):
        path = os.path.join(out, f"lok-{mode}.json")
        new = "// Written by quickshell ii scripts/colors/lok/winc_themes.py. Edits here are lost.\n" + json.dumps(theme(mode), indent=2) + "\n"
        try:
            old = open(path).read()
        except OSError:
            old = ""
        if new != old:
            with open(path, "w") as f:
                f.write(new)
            print("wrote", path)


main()
