#!/usr/bin/env python3
"""Reads the colour sets in App/Assets.xcassets, plus the Apple system colours the app uses (values below), and checks WCAG 2.x contrast for every pairing the UI uses, in four
appearances: light, dark, and both with Increase Contrast. Text needs 4.5:1 (1.4.3), meaningful graphics 3:1 (1.4.11).
No exceptions: any miss fails (exit 1). Alpha colours are composited over the background they sit on."""
import json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "App/Assets.xcassets"
MODES = ("light", "dark", "light-hc", "dark-hc")

# Apple semantic colours as resolved on the iOS 27 simulator, in MODES order. "sheet" and "row" are what sheets and lists
# put behind text: the grouped background and the list row.
SYSTEM = {
    "tunerBackground": ("FFFFFF", "000000", "FFFFFF", "000000"),   # systemBackground
    "tunerInk": ("000000", "FFFFFF", "000000", "FFFFFF"),          # label
    "tunerSurface": ("E5E5EA", "2C2C2E", "D8D8DC", "363638"),      # systemGray5
    "systemGray": ("8E8E93", "8E8E93", "6C6C70", "AEAEB2"),        # meter ticks, inactive page dots
    "sheet": ("F2F2F7", "1C1C1E", "EBEBF0", "242426"),
    "row": ("FFFFFF", "2C2C2E", "FFFFFF", "363638"),
}

def load(name):
    if name in SYSTEM:
        return {mode: (tuple(bytes.fromhex(h)), 1.0) for mode, h in zip(MODES, SYSTEM[name])}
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
    ("tunerTextSecondary", "tunerBackground", TEXT), ("tunerTextSecondary", "sheet", TEXT), ("tunerTextSecondary", "row", TEXT),
    ("tunerInTune", "tunerBackground", TEXT),               # "In tune" label
    ("tunerOffPitchGraphic", "tunerBackground", GRAPHIC),   # needle and head
    ("systemGray", "tunerBackground", GRAPHIC),             # meter ticks, page dots
    ("tunerInk", "tunerBackground", GRAPHIC),               # control outlines, centre tick
]
# Pairings over the ±3 cent band: the needle and the centre tick. Minor ticks (every 5 cents) never sit inside it.
BAND = [("tunerOffPitchGraphic", GRAPHIC), ("tunerInTune", GRAPHIC), ("tunerInk", GRAPHIC)]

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
