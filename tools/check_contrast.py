#!/usr/bin/env python3
"""Reads the colour sets in App/Assets.xcassets and checks WCAG contrast for the pairings the UI uses, in light and dark.
Known light-mode exceptions come straight from DESIGN.md §1 (offPitch and tickMinor on Off-white); state is never colour-only."""
import json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "App/Assets.xcassets"

def load(name):
    out = {}
    for c in json.load((ROOT / f"{name}.colorset/Contents.json").open())["colors"]:
        mode = "dark" if c.get("appearances") else "light"
        v = c["color"]["components"]
        out[mode] = tuple(int(v[k], 16) for k in ("red", "green", "blue"))
    return out

def lum(rgb):
    f = lambda c: c / 255 / 12.92 if c / 255 <= 0.03928 else ((c / 255 + 0.055) / 1.055) ** 2.4
    r, g, b = map(f, rgb)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b

def ratio(a, b):
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)

# (foreground, background, minimum, modes to skip with a reason)
CHECKS = [
    ("tunerInk", "tunerBackground", 7, {}), ("tunerInk", "tunerSurface", 7, {}),
    ("tunerTextSecondary", "tunerBackground", 4.5, {}), ("tunerTextSecondary", "tunerSurface", 4.5, {}),
    ("tunerTextTertiary", "tunerSurface", 4.5, {}), ("tunerInTuneText", "tunerBackground", 4.5, {}),
    ("tunerOnInTune", "tunerInTune", 4.5, {}), ("tunerOnOffPitch", "tunerOffPitch", 4.5, {}),
    ("tunerInTune", "tunerBackground", 3, {}), ("tunerInTuneText", "tunerBackground", 3, {}),
    ("tunerOffPitch", "tunerBackground", 3, {"light": "DESIGN.md palette"}),
    ("tunerTickMinor", "tunerBackground", 3, {"light": "DESIGN.md palette"}),
    ("tunerInactive", "tunerBackground", 3, {}),
]
failed = False
for mode in ("light", "dark"):
    for fg, bg, minimum, skips in CHECKS:
        r = ratio(load(fg)[mode], load(bg)[mode])
        if r < minimum:
            if mode in skips:
                print(f"note  {mode:5} {fg} on {bg}: {r:.2f} (< {minimum}, {skips[mode]})")
            else:
                print(f"FAIL  {mode:5} {fg} on {bg}: {r:.2f} < {minimum}")
                failed = True
sys.exit(1 if failed else 0)
