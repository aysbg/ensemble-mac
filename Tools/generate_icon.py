#!/usr/bin/env python3
"""Generate Ensemble's app icon: a midnight squircle holding a four-pane
window, each pane a voice with a small cream equalizer."""
from PIL import Image, ImageDraw, ImageFilter
import math, os, sys

S = 2048          # working supersample
FINAL = 1024
OUT = sys.argv[1] if len(sys.argv) > 1 else "Ensemble/Resources/Assets.xcassets/AppIcon.appiconset/icon_1024.png"

def superellipse_mask(size, inset, n=4.6):
    w = size
    mask = Image.new("L", (w, w), 0)
    px = mask.load()
    c = w / 2
    r = w / 2 - inset
    for y in range(w):
        ny = (y - c) / r
        for x in range(w):
            nx = (x - c) / r
            v = abs(nx) ** n + abs(ny) ** n
            if v <= 1:
                # antialias edge roughly by coverage in a 1px band
                edge = (1 - v) * 1.8
                px[x, y] = 255 if edge > 1 else max(0, min(255, int(edge * 255)))
    return mask

# Background transparent
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
inset = int(0.085 * S)
mask = superellipse_mask(S, inset)

# Subtle vertical gradient in midnight ink
grad = Image.new("RGBA", (S, S), (0, 0, 0, 0))
gp = grad.load()
for y in range(S):
    t = y / S
    # top #172633 -> bottom #0A1118
    r = int(0x17 + (0x0A - 0x17) * t)
    g = int(0x26 + (0x11 - 0x26) * t)
    b = int(0x33 + (0x18 - 0x33) * t)
    for x in range(S):
        gp[x, y] = (r, g, b, 255)
# soft top-left highlight
light = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ld = ImageDraw.Draw(light)
ld.ellipse((int(S*0.02), int(S*0.02), int(S*0.72), int(S*0.72)), fill=(58, 91, 110, 42))
light = light.filter(ImageFilter.GaussianBlur(S*0.12))
grad = Image.alpha_composite(grad, light)
img.paste(grad, (0, 0), mask)

draw = ImageDraw.Draw(img)

def rr(box, radius, fill=None, outline=None, width=1):
    draw.rounded_rectangle(tuple(int(v) for v in box), radius=int(radius), fill=fill, outline=outline, width=int(width))

# Inner rim
rim = inset + int(0.017 * S)
rr((rim, rim, S-rim, S-rim), 0.235*S, outline=(53, 69, 83, 255), width=int(0.0075*S))

# Window shadow
shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
sd = ImageDraw.Draw(shadow)
win_box = (0.245*S, 0.245*S, 0.755*S, 0.755*S)
sd.rounded_rectangle(win_box, radius=int(0.058*S), fill=(0, 0, 0, 150))
shadow = shadow.filter(ImageFilter.GaussianBlur(0.035*S))
img = Image.alpha_composite(img, shadow)
draw = ImageDraw.Draw(img)

# Cream window frame
rr(win_box, 0.058*S, fill=(242, 234, 219, 255))

# Four panes
gap = 0.016 * S
pad = 0.030 * S
inner = (win_box[0] + pad, win_box[1] + pad, win_box[2] - pad, win_box[3] - pad)
pw = (inner[2] - inner[0] - gap) / 2
ph = (inner[3] - inner[1] - gap) / 2
colors = [
    (232, 100, 61),    # vermilion
    (47, 141, 132),    # teal
    (217, 164, 65),    # ochre
    (65, 98, 143),     # slate
]
pane_boxes = [
    (inner[0], inner[1], inner[0] + pw, inner[1] + ph),
    (inner[0] + pw + gap, inner[1], inner[2], inner[1] + ph),
    (inner[0], inner[1] + ph + gap, inner[0] + pw, inner[3]),
    (inner[0] + pw + gap, inner[1] + ph + gap, inner[2], inner[3]),
]
for box, col in zip(pane_boxes, colors):
    rr(box, 0.025*S, fill=col + (255,))
    # Cream voice bars (a tiny equalizer / score) centered in each pane
    cx = (box[0] + box[2]) / 2
    cy = (box[1] + box[3]) / 2
    # per-pane bar height patterns, in fractions of pane size
    patterns = [
        (0.34, 0.56, 0.44),
        (0.52, 0.36, 0.48),
        (0.40, 0.50, 0.64),
        (0.58, 0.42, 0.52),
    ]
    pattern = patterns[pane_boxes.index(box)]
    bar_w = 0.024 * S
    bar_gap = 0.017 * S
    total_w = 3 * bar_w + 2 * bar_gap
    x0 = cx - total_w / 2
    baseline = box[1] + ph * 0.80
    for i, hfrac in enumerate(pattern):
        h = hfrac * ph
        x = x0 + i * (bar_w + bar_gap)
        y1 = baseline
        y0 = y1 - h
        rr((x, y0, x + bar_w, y1), bar_w / 2, fill=(247, 242, 231, 240))

# Downsample with Lanczos
final = img.resize((FINAL, FINAL), Image.LANCZOS)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
final.save(OUT)
print("wrote", OUT, final.size)
