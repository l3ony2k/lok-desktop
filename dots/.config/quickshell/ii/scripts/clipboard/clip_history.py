#!/usr/bin/env python3
"""Clipboard history on top of cliphist: leaves keys and tokens out, forgets old clips.

  clip_history.py store    save stdin (called by wl-paste --watch), unless it looks like a secret
  clip_history.py expire   delete clips older than the days set in Settings > Services > Clipboard
  clip_history.py check    exit 0 and name the reason if stdin looks like a secret, else exit 1

cliphist keeps no times, but its ids only grow: TIMES holds "id epoch" lines, so everything up to the last
id saved before the limit is old. Clips from before this file existed count as saved when it was created.
"""
import fcntl, json, math, os, re, subprocess, sys, time
from collections import Counter
from pathlib import Path

HOME = Path.home()
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config")) / "illogical-impulse/config.json"
STATE = Path(os.environ.get("XDG_STATE_HOME", HOME / ".local/state")) / "quickshell/user"
TIMES = Path(os.environ.get("CLIP_TIMES", STATE / "clipboard-times.txt"))
CLIPHIST = ["cliphist"] + (["-db-path", os.environ["CLIP_DB"]] if "CLIP_DB" in os.environ else [])

B, E = r"(?<![A-Za-z0-9])", r"(?![A-Za-z0-9])"
KNOWN = [
    ("private key", r"-----BEGIN [A-Z ]*PRIVATE KEY( BLOCK)?-----|AGE-SECRET-KEY-1[A-Z0-9]{20,}"),
    ("API key", B + r"(sk|pk|rk)[-_](live|test|proj|ant|or|svcacct)[-_][A-Za-z0-9_-]{16,}"),
    ("API key", B + r"sk-[A-Za-z0-9]{20,}" + E),
    ("GitHub token", B + r"(gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,})"),
    ("GitLab token", B + r"gl(pat|dt|rt)-[A-Za-z0-9_-]{18,}"),
    ("Slack token", B + r"xox[abeoprs]-[A-Za-z0-9-]{10,}|hooks\.slack\.com/services/\w+/\w+/\w+"),
    ("AWS key", B + r"(AKIA|ASIA)[0-9A-Z]{16}" + E),
    ("Google key", B + r"(AIza[0-9A-Za-z_-]{35}|GOCSPX-[A-Za-z0-9_-]{20,}|ya29\.[A-Za-z0-9_-]{20,})"),
    ("service token", B + r"(hf_|npm_|gsk_|r8_|xai-|nvapi-|pypi-|dop_v1_|shp(at|ss|ca)_|lin_api_|ntn_|whsec_|phx_"
                      r"|figd_|tskey-[a-z]+-|SG\.)[A-Za-z0-9_.-]{20,}"),
    ("login token (JWT)", B + r"eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}"),
    ("two-factor code setup", r"otpauth(-migration)?://"),
    ("password in a link", r"\b[a-z][a-z0-9+.-]*://[^\s/:@]+:[^\s/:@]{4,}@"),
]
KNOWN = [(n, re.compile(p)) for n, p in KNOWN]
NAMED = re.compile(r"""(?ix) (?:api[_-]?key|access[_-]?key|secret|token|passw(?:or)?d|bearer) ["']? \s*[:=\s]\s* ["']?
                       ([A-Za-z0-9_\-+/=.~]{16,})""")


def random_looking(s):
    """Mixed upper case, lower case and digits, jumping between them the way words and file names do not."""
    if not (re.search("[a-z]", s) and re.search("[A-Z]", s) and len(re.findall("[0-9]", s)) >= 2):
        return False
    kinds = ["d" if c.isdigit() else "u" if c.isupper() else "l" if c.islower() else "-" for c in s]
    jumps = sum(a != b for a, b in zip(kinds, kinds[1:]) if "-" not in (a, b))
    entropy = -sum(n / len(s) * math.log2(n / len(s)) for n in Counter(s).values())
    return jumps / len(s) > 0.42 and entropy > 3.5


def secret(text):
    for name, pattern in KNOWN:
        if pattern.search(text):
            return name
    for m in NAMED.finditer(text):
        v = m.group(1)
        if random_looking(v) or re.fullmatch(r"[0-9a-f]{32,}", v):
            return "named key or password"
    word = text.strip()
    if 20 <= len(word) <= 200 and re.fullmatch(r"[A-Za-z0-9_\-+=~]+", word) and random_looking(word):
        return "random-looking text"
    return None


def options():
    try:
        return json.loads(CONFIG.read_text()).get("clipboard", {})
    except (OSError, ValueError):
        return None


def listing():
    out = subprocess.run(CLIPHIST + ["list"], capture_output=True, check=True).stdout
    return [line for line in out.split(b"\n") if line.partition(b"\t")[0].isdigit()]


def newest(lines):
    return max((int(line.partition(b"\t")[0]) for line in lines), default=0)


def read_times():
    try:
        return [(int(a), int(b)) for a, b in (line.split() for line in TIMES.read_text().splitlines())]
    except (OSError, ValueError):
        return []


def write_times(times):
    tmp = TIMES.with_suffix(".tmp")
    tmp.write_text("".join(f"{i} {t}\n" for i, t in times))
    tmp.replace(TIMES)


def note(lines):
    """Remember when the newest clip came in."""
    top, times = newest(lines), read_times()
    if times and top < times[-1][0]:
        if top == 0 or top > times[0][0]:  # newest clips deleted, the numbering goes on
            return times
        times = []  # a new database, numbered from 1 again
    if top and (not times or top > times[-1][0]):
        times.append((top, int(time.time())))
        write_times(times)
    return times


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    if mode == "check":
        why = secret(sys.stdin.buffer.read().decode("utf-8", "replace"))
        print(why or "no secret found")
        return 0 if why else 1
    if mode not in ("store", "expire"):
        print(__doc__)
        return 2
    TIMES.parent.mkdir(parents=True, exist_ok=True)
    opts = options()
    if mode == "store":
        data = sys.stdin.buffer.read()
        if (opts or {}).get("skipSecrets", True) and b"\0" not in data[:4096] \
                and secret(data[:200_000].decode("utf-8", "replace")):
            return 0
        subprocess.run(CLIPHIST + ["store"], input=data, check=True)
    with open(TIMES.with_suffix(".lock"), "w") as lock:  # text and image copies can come in together
        fcntl.flock(lock, fcntl.LOCK_EX)
        lines = listing()
        times = note(lines)
        if mode == "expire" and opts is not None:  # unreadable settings: delete nothing
            days = int(opts.get("keepDays", 7))
            old = [i for i, t in times if t <= time.time() - days * 86400] if days > 0 else []
            if old:
                gone = [line for line in lines if int(line.partition(b"\t")[0]) <= old[-1]]
                if gone:
                    subprocess.run(CLIPHIST + ["delete"], input=b"\n".join(gone) + b"\n", check=True)
                write_times([(i, t) for i, t in times if i >= old[-1]])
                print(f"deleted {len(gone)} clips older than {days} days")
    return 0


sys.exit(main())
