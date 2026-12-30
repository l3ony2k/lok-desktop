#!/usr/bin/env python3
"""Identify the song that is playing, with songrec (Shazam).

recognize-music.py [-s monitor|input] [-t SECONDS] [-i SECONDS]

Records in memory and sends short clips to `songrec recognize`: `songrec listen` 0.8.3 gets the
answers but prints nothing when its output is not a terminal.
Prints one JSON object per line: {"event": "sound"} when it first hears something, then the last one,
{"event": "found", "track": {...}} or {"event": "failed", "reason": "silent|nomatch|offline|setup|device"}.
"""
import argparse
import array
import json
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
import wave

RATE = 16000
FIRST = 4   # seconds before the first try
LONGEST = 12  # seconds sent at most
QUIET = 60  # peak of a 16-bit sample below this counts as silence


def say(event, **more):
    print(json.dumps({"event": event, **more}), flush=True)


def fail(reason):
    say("failed", reason=reason)
    sys.exit(0)


def device(source):
    kind = "get-default-sink" if source == "monitor" else "get-default-source"
    name = subprocess.run(["pactl", kind], capture_output=True, text=True).stdout.strip()
    if not name:
        return ""
    return name + ".monitor" if source == "monitor" else name


def recognize(pcm):
    """-> (track or None, reason)"""
    fd, path = tempfile.mkstemp(suffix=".wav", dir=os.environ.get("XDG_RUNTIME_DIR"))  # private, in memory
    try:
        with os.fdopen(fd, "wb") as f, wave.open(f, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(pcm)
        r = subprocess.run(["songrec", "recognize", path, "--json"], capture_output=True, text=True, timeout=12)
    except subprocess.TimeoutExpired:
        return None, "offline"
    finally:
        os.unlink(path)
    if r.returncode != 0:
        return None, "nomatch" if "No match" in r.stderr else "offline"
    try:
        t = json.loads(r.stdout)["track"]
    except (ValueError, KeyError):
        return None, "nomatch"
    meta = {m.get("title"): m.get("text") for s in t.get("sections", []) for m in s.get("metadata", [])}
    return {"title": t.get("title", ""), "artist": t.get("subtitle", ""), "url": t.get("url", ""),
            "cover": (t.get("images") or {}).get("coverart", ""),
            "album": meta.get("Album") or "", "year": meta.get("Released") or ""}, ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("-s", choices=["monitor", "input"], default="monitor")
    ap.add_argument("-t", type=float, default=16)
    ap.add_argument("-i", type=float, default=4)
    a = ap.parse_args()
    if not shutil.which("songrec") or not shutil.which("parec"):
        fail("setup")
    dev = os.environ.get("RECOGNIZE_DEVICE") or device(a.s)
    if not dev:
        fail("device")

    rec = subprocess.Popen(["parec", "-d", dev, "--raw", "--format=s16le", f"--rate={RATE}", "--channels=1",
                            "--latency-msec=100", "--client-name=Identify music"],
                           stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))  # runs the finally below
    pcm = bytearray()
    heard = threading.Event()

    def read():
        while chunk := rec.stdout.read(RATE // 5 * 2):
            pcm.extend(chunk)
            if not heard.is_set() and max(map(abs, array.array("h", chunk[:len(chunk) // 2 * 2])), default=0) > QUIET:
                heard.set()
                say("sound")

    try:
        threading.Thread(target=read, daemon=True).start()
        start = time.monotonic()
        reason = "nomatch"
        due = min(FIRST, a.t)
        while True:
            time.sleep(max(0, start + due - time.monotonic()))
            if rec.poll() is not None:
                fail("device")
            if heard.is_set():
                track, reason = recognize(bytes(pcm[-LONGEST * RATE * 2:]))
                if track:
                    say("found", track=track)
                    return
            if due >= a.t:
                fail(reason if heard.is_set() else "silent")
            due = min(a.t, max(due + a.i, time.monotonic() - start))
    finally:
        rec.kill()


main()
