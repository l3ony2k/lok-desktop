#!/usr/bin/env python3
"""Draw the images of the "lok" Plymouth theme. Usage: make-images.py THEME_DIR [NOTE_FILE]
NOTE_FILE holds the one line shown at the bottom of the screen (default /etc/plymouth/lok-note; it has
an e-mail address in it, so neither it nor note.png belongs in the public repo).
Sizes are device pixels for the 2560x1600 panel (scale 1.6). Colours: lok_palette.py, dark."""
import sys, os
from PIL import Image, ImageDraw, ImageFont
out = sys.argv[1]
note_file = sys.argv[2] if len(sys.argv) > 2 else "/etc/plymouth/lok-note"
F = os.path.expanduser("~leon/.local/share/fonts/ioskeley-term-nf/IoskeleyMonoTermNerdFont-%s.ttf")
reg, bold, small = ImageFont.truetype(F % "Regular", 28), ImageFont.truetype(F % "Bold", 28), ImageFont.truetype(F % "Regular", 24)
BG, TEXT, SUB, FRAME, FIELD, ERR, WARN = "#121212", "#ededed", "#8f8f8f", "#5e5e5e", "#1c1c1c", "#ff6e64", "#e3c16f"
W, H = 800, 280
def text(name, s, col, font=reg):
    im = Image.new("RGB", (int(font.getlength(s)) + 2, 40), BG)
    ImageDraw.Draw(im).text((0, 30), s, fill=col, font=font, anchor="ls")
    im.save(f"{out}/{name}.png")
im = Image.new("RGB", (W, H), BG); d = ImageDraw.Draw(im)
top = 20
d.rectangle((0, top, W - 1, H - 1), outline=FRAME, width=2)
def title(x, s, col, font):
    w = int(font.getlength(s)); d.rectangle((x, top, x + w + 23, top + 1), fill=BG)
    d.text((x + 12, top + 10), s, fill=col, font=font, anchor="ls")
title(28, "leon's asus", TEXT, bold)
title(W - 28 - 24 - int(reg.getlength("disk locked")), "disk locked", SUB, reg)
d.text((40, 92), "password", fill=SUB, font=reg, anchor="ls")
d.rectangle((40, 112, W - 41, 167), fill=FIELD, outline=FRAME, width=2)
im.save(f"{out}/box.png")
Image.new("RGB", (14, 24), TEXT).save(f"{out}/block.png")
Image.new("RGB", (3, 32), TEXT).save(f"{out}/cursor.png")
text("enter", "enter  unlock", SUB); text("esc", "esc  show log", SUB)
text("busy", "unlocking ...", TEXT); text("start", "starting ...", SUB)
text("wrong", "wrong password, try again", ERR); text("caps", "caps lock is on", WARN)
note = open(note_file).read().strip() if os.path.exists(note_file) else " "
text("note", note, "#7a7a7a", small)
