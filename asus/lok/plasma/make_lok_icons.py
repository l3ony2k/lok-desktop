#!/usr/bin/env python3
"""Build ~/.local/share/icons/lok and lok-light: Papirus with its own grey folders.

Papirus draws folders blue. These thin themes only hold links that point every blue
folder icon at the grey one Papirus also ships; everything else is inherited.
lok = Papirus-Dark (light small icons, for dark mode), lok-light = Papirus-Light.
Needs papirus-icon-theme. Rerunnable, output is generated; FOLDER picks another colour.
"""
import os, re, shutil, subprocess
from pathlib import Path

FOLDER = "grey"  # any Papirus folder colour: blue, black, bluegrey, ...
SYSTEM = Path("/usr/share/icons")
USER = Path.home() / ".local/share/icons"


def build(name, label, base):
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
    head = (f"[Icon Theme]\nName={label}\nComment={base} with {FOLDER} folders (generated)\n"
            f"Inherits={base},hicolor\nFollowsColorScheme=true\nDirectories={','.join(dirs)}\n")
    for d in dirs:
        head += "\n" + re.search(r"(?ms)^\[" + re.escape(d) + r"\]\n.*?(?=^\[|\Z)", index).group(0).strip() + "\n"
    (dst / "index.theme").write_text(head)
    subprocess.run(["gtk-update-icon-cache", "-qf", str(dst)], check=False)
    print(f"{name}: {count} folder icons, {len(dirs)} sizes")


build("lok", "Lok", "Papirus-Dark")
build("lok-light", "Lok Light", "Papirus-Light")
