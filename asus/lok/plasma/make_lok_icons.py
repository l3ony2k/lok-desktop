#!/usr/bin/env python3
"""Build ~/.local/share/icons/lok and lok-light: Papirus with its own grey folders.

Papirus draws folders blue. These thin themes only hold links that point every blue
folder icon at the grey one Papirus also ships; everything else is inherited.
APPS gives a program another Papirus app icon, as it is or recoloured to black and white.
lok = Papirus-Dark (light small icons, for dark mode), lok-light = Papirus-Light.
Needs papirus-icon-theme. Rerunnable, output is generated; FOLDER picks another colour.
"""
import os, re, shutil, subprocess
from pathlib import Path

FOLDER = "grey"  # any Papirus folder colour: blue, black, bluegrey, ...
# icon name -> (Papirus icon to use, its main colour or None to keep the colours)
APPS = {
    "brave-origin": ("brave", "#ee5132"),
    "kitty": ("utilities-terminal", None),
    "dev.noctalia.luciole": ("system-file-manager", None),
}
# (main colour, white parts): the two pairs Papirus draws its own black and white icons with
LIGHT = ("#e4e4e4", "#3f3f3f")  # like Notion, stands out on a dark bar
DARK = ("#4f4f4f", "#ffffff")  # like GitHub, stands out on a light bar
SYSTEM = Path("/usr/share/icons")
USER = Path.home() / ".local/share/icons"


def recolour(svg, colour, pair):
    def tag(m):  # the faint white highlight along the top edge stays white
        return m[0] if "opacity" in m[0] else re.sub("#ffffff", pair[1], m[0], flags=re.I)
    svg = re.sub(r"<[^>]+>", tag, svg)
    return re.sub(colour, pair[0], svg, flags=re.I)


def build(name, label, base, pair):
    src, dst = SYSTEM / base, USER / name
    if dst.exists():
        shutil.rmtree(dst)
    count, dirs = 0, []
    for places in sorted(src.glob("*/places")):
        size = places.parent.name
        if places.parent.is_symlink() and size.endswith("@2x"):
            continue  # same files as the plain size
        made = 0
        for icon in sorted(places.glob("*.svg")):
            real = icon.resolve()  # folder-documents -> folder-blue-documents
            if "-blue" not in real.name or re.search(r"-blue(-|\.)", icon.name):
                continue
            grey = real.with_name(re.sub(r"-blue(?=-|\.)", f"-{FOLDER}", real.name))
            if grey == real or not grey.exists():
                continue
            out = dst / size / "places"
            out.mkdir(parents=True, exist_ok=True)
            (out / icon.name).symlink_to(grey)
            made += 1
        if made:
            dirs.append(f"{size}/places")
            count += made
            if (src / f"{size}@2x").exists():
                (dst / f"{size}@2x").symlink_to(size)
                dirs.append(f"{size}@2x/places")
    index = (src / "index.theme").read_text()
    apps = 0
    for new, (old, colour) in APPS.items():
        for icon in sorted(src.glob(f"*/apps/{old}.svg")):
            size = icon.parent.parent.name
            svg = icon.read_text()
            if f"[{size}/apps]" not in index or size.endswith("@2x"):
                continue
            if colour and colour not in svg.lower():
                print(f"{name}: {icon} no longer uses {colour}, skipped")
                continue
            out = dst / size / "apps"
            out.mkdir(parents=True, exist_ok=True)
            (out / f"{new}.svg").write_text(recolour(svg, colour, pair) if colour else svg)
            apps += 1
            for d in (size, f"{size}@2x"):
                if f"[{d}/apps]" in index and f"{d}/apps" not in dirs:
                    if not (dst / d).exists():
                        (dst / d).symlink_to(size)
                    dirs.append(f"{d}/apps")
    head = (f"[Icon Theme]\nName={label}\nComment={base} with {FOLDER} folders (generated)\n"
            f"Inherits={base},hicolor\nFollowsColorScheme=true\nDirectories={','.join(dirs)}\n")
    for d in dirs:
        head += "\n" + re.search(r"(?ms)^\[" + re.escape(d) + r"\]\n.*?(?=^\[|\Z)", index).group(0).strip() + "\n"
    (dst / "index.theme").write_text(head)
    subprocess.run(["gtk-update-icon-cache", "-qf", str(dst)], check=False)
    print(f"{name}: {count} folder icons, {apps} app icons, {len(dirs)} folders")


build("lok", "Lok", "Papirus-Dark", LIGHT)
build("lok-light", "Lok Light", "Papirus-Light", DARK)
