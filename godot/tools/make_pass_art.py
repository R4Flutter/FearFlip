"""Builds the Fear Pass's stand-in art (plans/16) from paintings the game already has.

    python tools/make_pass_art.py        (run from godot/)

images/pass/room_card.png: the card frame, with the Keywarden's lock and the horned key over a red glow.
images/pass/room_card_emblem.png: the lock and key alone, for the pass's road (its cards have frames of their own).
images/cards/<look>.png: the six pass lights and flashes, painted light and flash cards turned to each look's colour.
Every one is a slot: a painted replacement saved under the same name takes its place, so a file that already exists is
kept unless it is named on the command line (python tools/make_pass_art.py room_card).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ASSETS = Path("assets")
# look -> (its source card, the hue it turns to in degrees, saturation x, brightness x)
LOOKS = {
    "tolling_light": ("spectral_light", 42, 1.0, 1.1),
    "grave_light": ("spectral_light", 176, 1.0, 1.0),
    "dusk_light": ("spectral_light", 268, 0.95, 1.1),
    "bell_flash": ("void_flash", 40, 1.0, 1.1),
    "grave_flash": ("void_flash", 178, 1.0, 1.0),
    "dusk_flash": ("frostbite_flash", 286, 1.6, 0.95),
}


def to_hue(image, hue, sat, value):
    hsv = np.asarray(image.convert("RGB").convert("HSV")).astype(np.float32)
    hsv[..., 0] = hue * 255 / 360
    hsv[..., 1] = np.clip(hsv[..., 1] * sat, 0, 255)
    hsv[..., 2] = np.clip(hsv[..., 2] * value, 0, 255)
    bands = [Image.fromarray(hsv[..., i].astype(np.uint8)) for i in range(3)]
    return Image.merge("HSV", bands).convert("RGB")


def glow(size, centre, radius, colour, alpha):
    y, x = np.mgrid[0:size[1], 0:size[0]]
    d = np.hypot(x - centre[0], y - centre[1]) / radius
    out = np.zeros((size[1], size[0], 4), np.uint8)
    out[..., :3] = colour
    out[..., 3] = (np.clip(1 - d, 0, 1) ** 2 * alpha * 255).astype(np.uint8)
    return Image.fromarray(out)


def emblem(size):
    """The lock and the key across it, centred on a clear picture `size` px."""
    w, h = size
    inner = Image.new("RGBA", size, (0, 0, 0, 0))
    lock = Image.open(ASSETS / "outfits/keywarden/part_halo.png").convert("RGBA")
    lock.thumbnail((350, 350), Image.LANCZOS)
    dim = np.asarray(lock).copy()
    dim[..., :3] = (dim[..., :3] * 0.62).astype(np.uint8)  # behind the key, not against it
    lock = Image.fromarray(dim)
    inner.alpha_composite(lock, ((w - lock.width) // 2, (h - lock.height) // 2))
    key = Image.open(ASSETS / "images/hud/key_icon.png").convert("RGBA")
    key = key.crop(key.getbbox())
    key = key.resize((round(key.width * 450 / key.height), 450), Image.LANCZOS).rotate(-18, Image.BICUBIC, expand=True)
    at = ((w - key.width) // 2, (h - key.height) // 2)
    shadow = Image.new("RGBA", size, (0, 0, 0, 0))
    shadow.paste((0, 0, 0, 220), (at[0] + 8, at[1] + 14), key.getchannel("A"))
    inner.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(12)))
    inner.alpha_composite(key, at)
    return inner


def room_card():
    card = Image.open(ASSETS / "images/cards/card_frame.png").convert("RGBA")
    w, h = card.size
    inner = glow(card.size, (w / 2, h / 2), 330, (214, 30, 22), 0.95)
    inner.alpha_composite(glow(card.size, (w / 2, h / 2), 190, (255, 150, 60), 0.6))
    inner.alpha_composite(emblem(card.size))
    # The picture stays on the stone: it fades out before the frame's iron border.
    border = 46
    mask = Image.new("L", card.size, 0)
    mask.paste(255, (border, border, w - border, h - border))
    mask = np.asarray(mask.filter(ImageFilter.GaussianBlur(8))).astype(np.float32) / 255
    inner.putalpha(Image.fromarray((np.asarray(inner.getchannel("A")) * mask).astype(np.uint8)))
    card.alpha_composite(inner)
    return card


def main(redo):
    (ASSETS / "images/pass").mkdir(exist_ok=True)
    target = ASSETS / "images/pass/room_card.png"
    if not target.exists() or "room_card" in redo:
        room_card().save(target, optimize=True)
        print("made", target)
    target = ASSETS / "images/pass/room_card_emblem.png"
    if not target.exists() or "room_card_emblem" in redo:
        art = emblem((500, 680))
        art.crop(art.getbbox()).save(target, optimize=True)
        print("made", target)
    for look, (source, hue, sat, value) in LOOKS.items():
        target = ASSETS / f"images/cards/{look}.png"
        if not target.exists() or look in redo:
            art = Image.open(ASSETS / f"images/cards/{source}.png")
            to_hue(art, hue, sat, value).save(target, optimize=True)
            print("made", target)


if __name__ == "__main__":
    main(sys.argv[1:])
