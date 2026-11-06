#!/usr/bin/env python3
"""Reads the colour sets in App/Assets.xcassets and checks WCAG 2.x contrast for every pairing the UI uses, in four
appearances: light, dark, and both with Increase Contrast. Text needs 4.5:1 (1.4.3), meaningful graphics 3:1 (1.4.11).
No exceptions: any miss fails (exit 1). Alpha colours are composited over the background they sit on."""
import json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "App/Assets.xcassets"
MODES = ("light", "dark", "light-hc", "dark-hc")

def load(name):
    out = {}
    for c in json.load((ROOT / f"{name}.colorset/Contents.json").open())["colors"]:
        values = {a["value"] for a in c.get("appearances", [])}
        mode = ("dark" if "dark" in values else "light") + ("-hc" if "high" in values else "")
        v = c["color"]["components"]
        out[mode] = (tuple(int(v[k], 16) for k in ("red", "green", "blue")), float(v["alpha"]))
    for mode in MODES:  # a colour without a high-contrast variant uses its normal one
        out.setdefault(mode, out[mode.replace("-hc", "")])
    return out

def colour(name, mode, over=None):
    rgb, alpha = load(name)[mode]
    if alpha < 1 and over:
        base = colour(over, mode)
        rgb = tuple(round(alpha * f + (1 - alpha) * b) for f, b in zip(rgb, base))
    return rgb

def lum(rgb):
    f = lambda c: c / 255 / 12.92 if c / 255 <= 0.03928 else ((c / 255 + 0.055) / 1.055) ** 2.4
    r, g, b = map(f, rgb)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b

def ratio(a, b):
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)

TEXT, GRAPHIC = 4.5, 3
# (foreground, background, minimum)
CHECKS = [
    ("tunerInk", "tunerBackground", TEXT), ("tunerInk", "tunerSurface", TEXT),
    ("tunerTextSecondary", "tunerBackground", TEXT), ("tunerTextSecondary", "tunerSurface", TEXT),
    ("tunerTextTertiary", "tunerSurface", TEXT), ("tunerInTuneText", "tunerBackground", TEXT),
    ("tunerOnInTune", "tunerInTune", TEXT), ("tunerOnOffPitch", "tunerOffPitch", TEXT),
    ("tunerInTune", "tunerBackground", GRAPHIC), ("tunerInTuneText", "tunerBackground", GRAPHIC),
    ("tunerOffPitchGraphic", "tunerBackground", GRAPHIC),   # needle and head
    ("tunerTickMinor", "tunerBackground", GRAPHIC),         # meter ticks
    ("tunerInactive", "tunerBackground", GRAPHIC),          # page dots
    ("tunerInk", "tunerBackground", GRAPHIC),               # control outlines, centre tick
]
# Pairings over the ±3 cent band: the needle and the centre tick. Minor ticks (every 5 cents) never sit inside it.
BAND = [("tunerOffPitchGraphic", GRAPHIC), ("tunerInTuneText", GRAPHIC), ("tunerInk", GRAPHIC)]

failed = False
for mode in MODES:
    results = [(fg, bg, minimum, ratio(colour(fg, mode), colour(bg, mode))) for fg, bg, minimum in CHECKS]
    for fg, minimum in BAND:
        band = colour("tunerInTuneBand", mode, over="tunerBackground")
        results.append((fg, "tunerInTuneBand", minimum, ratio(colour(fg, mode), band)))
    for fg, bg, minimum, r in results:
        if r < minimum:
            print(f"FAIL  {mode:8} {fg} on {bg}: {r:.2f} < {minimum}")
            failed = True
print("contrast: FAIL" if failed else "contrast: all pairings pass in light, dark and high-contrast variants")
sys.exit(1 if failed else 0)
