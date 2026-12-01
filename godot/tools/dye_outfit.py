"""Dyes an outfit's cloth into a second colourway, leaving its gold, its glow and the hero's skin alone.

    python tools/dye_outfit.py <in.webp|png> <out.webp|png>

Only texels whose hue sits near the Keywarden's navy (HUE, degrees) move, softly by hue and saturation, so the gold
trim (hue 37) and the white-hot keyhole never shift. The Keywarden's own files are never written. Used for the
Season 1 pass suit (plans/16): its texture, and its Wardrobe card cut from the navy render.
"""
import sys

import numpy as np
from PIL import Image

HUE = 228.0
HUE_REACH = 60.0
HUE_SOFT = 25.0
SAT_FROM = 0.12
SAT_SOFT = 0.15
LIFT = 1.5
DYE = (0.86, 0.075, 0.10)


def dye(rgb: np.ndarray) -> np.ndarray:
    a = rgb.astype(np.float32) / 255.0
    high, low = a.max(-1), a.min(-1)
    spread = high - low + 1e-6
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    hue = np.where(high == r, ((g - b) / spread) % 6, np.where(high == g, (b - r) / spread + 2, (r - g) / spread + 4)) * 60
    sat = spread / (high + 1e-6)
    w = np.clip((HUE_REACH - np.abs(hue - HUE)) / HUE_SOFT, 0, 1) * np.clip((sat - SAT_FROM) / SAT_SOFT, 0, 1)
    value = np.clip(high * LIFT, 0, 1)
    cloth = np.stack([value * c for c in DYE], -1)
    out = a * (1 - w[..., None]) + cloth * w[..., None]
    return (np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)


def main(source: str, target: str) -> None:
    image = Image.open(source)
    alpha = image.getchannel("A") if "A" in image.getbands() else None
    out = Image.fromarray(dye(np.asarray(image.convert("RGB"))))
    if alpha is not None:
        out.putalpha(alpha)
    if target.endswith(".webp"):
        out.save(target, quality=92, method=6)
    else:
        out.save(target, optimize=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
