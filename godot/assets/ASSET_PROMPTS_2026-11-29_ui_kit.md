# FearFlip 3D: the painted UI kit round (29 Nov 2026)

> **Delivered 29 Nov 2026, all 7.** Originals in the main checkout's `godot/assets/29-NOV-ASSETS/`; Claude cut them into
> `images/menu/`: `hub_entry.png` trimmed to the bar (the original carried a ~50 px empty band under it, which made
> every row draw half-empty) and shipped 600x63 (ends 48 px, rim 15 px: `UiKit.entry_style`), `ui_button.png` 640x160
> as is (every chip; each screen's one main button keeps `ui_play_button.png`), `ui_divider.png` 1200x96 as is,
> `icon_back.png` 128x128, and the three backdrops cover-cropped to 1280x720 (`hub_acts.png` from the 2752x1536
> gallery, `hub_season.png` from the bell). Nothing in this list is still owed.

A fresh list for one round only. You said the flat glass mock looked "simple" and that the art is what makes the game
look good, so every screen except the lobby now wears the dashboard's own painted plates:

- `hud/hud_plate.png` (the horned iron panel) frames every hub list, the profile and wardrobe panels, the pause menu,
  the floor ending, the season and welcome cards and the friends drawer.
- `menu/ui_frame.png` / `ui_frame_active.png` (the stone bar, lit red on hover/focus) dress every list line and every
  button; `menu/ui_play_button.png` (the horned blood plate) dresses each screen's one main button.

That already works and ships today. The files below are **made-for-purpose** pieces in the same family. Each one
replaces a borrowed plate the moment it lands, with no code change, in any order.

| # | File | What it replaces | Size to generate |
|---|---|---|---|
| 1 | `images/menu/hub_entry.png` | the dashboard bar under every list line (Daily quests, Altar items, Bestiary, Settings rows...) | 1200x240, transparent |
| 2 | `images/menu/ui_button.png` | the dashboard bar under BACK, REROLL, BUY, RESUME, toggles... | 640x160 exactly, transparent |
| 3 | `images/menu/ui_divider.png` | the thin brass line under centred titles (endings, cards) | 1200x96 exactly, transparent |
| 4 | `images/menu/icon_back.png` | the drawn chevron on BACK | 512x512, transparent |
| 5 | `images/menu/hub_guide.png` | HOW TO SURVIVE borrows the lobby painting | 1920x1080, plain |
| 6 | `images/menu/hub_acts.png` | CHOOSE YOUR ACT borrows the lobby painting | 1920x1080, plain |
| 7 | `images/menu/hub_season.png` | YOUR SEASON borrows the lobby painting | 1920x1080, plain |

Priority: 1 and 2 matter most (they repeat dozens of times per screen), then 5-7, then 3-4.

## Rules

1. **Save every file under the exact name above.**
2. **Transparent means a real alpha channel.** If the tool can't, ask for "on a flat solid pure green (#00FF00)
   background, nothing else" and tell Claude; Claude cuts it.
3. **One image per prompt. No words, letters or numbers in any image.** The game writes all text.
4. Drop them anywhere (for example `godot/assets/new_assets/`) and tell Claude, who sizes, cuts and checks them
   (alpha, edges, 9-slice at three sizes) before they go in.

## The family (match the dashboard, not a new style)

Look at the dashboard's left column bars and the horned panel behind the pause menu: **blackened iron with sharp
pointed ends, dark cracked stone with faint red-violet veins inside, thin glowing ember-red edges**. New pieces must
sit beside those without looking like a different game: same iron, same stone, same ember. Keep the ornament on the
**ends and corners**; the long middle stays plain so the game can stretch it without smearing.

Style line (already inside every prompt): dark fantasy horror, semi-realistic painterly, crimson red + deep violet +
ember orange accents, no text, no UI, no watermark.

---

### 1. `hub_entry.png`: the bar under every list line
**Generate 1200x240 (5:1), transparent PNG.** Claude ships 600x120. The game keeps the outer **48 px** (at 600x120) on
every side as drawn and stretches the middle, so lines can be 70 to 120 px tall and any width. It repeats 5 to 10 times
on one screen, so it must be **quieter than the dashboard bar**: less red glow, more dark stone, so the one lit line
(the focused one) stands out.
- Pointed iron ends left and right, like the dashboard bar, but smaller.
- Thin iron rim along the top and bottom with only a faint ember line, no sparks.
- The middle: dark cracked stone, even and plain (it gets stretched).

> A long horizontal panel bar for a dark fantasy horror game menu list, a plate of dark cracked stone with faint
red-violet veins framed by a thin blackened iron rim, small sharp pointed iron end caps at the far left and far right
with one tiny dull red gem each, a very faint ember-red line along the inner edge of the rim, the long middle section
plain and even, subtle and quiet, front view, flat orthographic, isolated on a transparent background, dark fantasy
horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no watermark

### 2. `ui_button.png`: every button but the big ones
**Generate 640x160 exactly (4:1), transparent PNG**, shipped at that size. The game keeps the **left 120 px and right
120 px** as drawn and stretches the **400 px between**. It tints the art itself (gold glow on hover, blood-red for the
main button), so draw it **neutral iron and stone, not red**.
- All decoration (pointed caps, rivets, a small gem) inside the left and right 120 px.
- The middle 400 px: plain dark stone with the same thin iron rim top and bottom.

> A wide horizontal button plate for a dark fantasy horror game UI, a long flat bar of dark cracked stone with a thin
blackened iron rim along the top and bottom edges, sharp pointed gothic iron end caps only at the far left and far
right ends with one tiny dark-red gem each, the long middle section completely plain and even with no decorations,
neutral dark grey iron and stone tones, front view, flat orthographic, isolated on a transparent background, dark
fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no
watermark

### 3. `ui_divider.png`: the rule under centred titles
**Generate 1200x96 exactly, transparent PNG**, shipped at that size and drawn whole about 26 px tall (never stretched).
A thin iron line fading to nothing at both ends, one small bold emblem in the exact centre that still reads at 26 px.

> A thin ornamental horizontal divider for a dark fantasy horror game UI, a fine blackened iron line with a faint
ember-red glow that tapers and fades to nothing at both the left and right ends, one small bold gothic emblem in the
exact centre (a diamond with two short sharp spikes and a tiny blood-red gem), symmetric, front view, isolated on a
transparent background, dark fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange
accents, no text, no UI, no watermark

### 4. `icon_back.png`: the arrow on BACK
**Generate 512x512, transparent PNG**, shipped 128x128, shown at 18 px beside the word BACK: one bold centred shape
filling about 70% of the square.

> A bold simple back arrow icon for a dark fantasy horror game UI, a chevron pointing left shaped like a single curved
bone claw, bone-white with a faint ember-red edge glow, bold readable silhouette for a tiny 18 pixel icon, centred,
isolated on a transparent background, dark fantasy horror, semi-realistic painterly, crimson red + deep violet + ember
orange accents, no text, no UI, no watermark

---

## Page backdrops (5-7)

**Generate 1920x1080 (16:9), plain PNG**, shipped 1280x720. These pages now show their painting strongly round the
horned panel, so the panel covers the **middle 75% of the width**: put the interesting detail and light in the **outer
edges**, keep the middle dim, nothing bright along the top (the top bar sits there).

### 5. `hub_guide.png`: HOW TO SURVIVE
> A dark candle-lit study deep inside a haunted stone labyrinth, a torn hand-drawn map of the maze pinned to a stone
wall at the far left, chalk arrows and scratched tally marks, an old brass lantern and scattered notes on a table at the
far right, the middle of the image dim and empty, volumetric dust in the candlelight, cinematic wide shot, dark fantasy
horror, semi-realistic painterly, crimson red + deep violet + ember orange, volumetric fog, no text, no UI, no
watermark

### 6. `hub_acts.png`: CHOOSE YOUR ACT
> A vast gothic underground gallery with a row of tall dark stone archways receding into mist, each archway glowing
faintly in a different colour (cold blue, blood red, violet, ember orange, deep crimson), cracked stone floor with red
embers in the cracks, broken chains hanging at the far left and far right, the middle of the image dim and calm,
cinematic wide shot, dark fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange,
volumetric fog, no text, no UI, no watermark

### 7. `hub_season.png`: YOUR SEASON
Used for every season, so nothing season-specific (no numbers, no dates).
> A colossal cracked bronze bell hanging in a ruined gothic belfry high above an endless stone labyrinth at night, a
blood-red moon behind storm clouds, the labyrinth stretching to the horizon at the far left and far right, ember light
leaking from the bell's cracks, the middle of the image dark and calm, cinematic wide shot, dark fantasy horror,
semi-realistic painterly, crimson red + deep violet + ember orange, volumetric fog, no text, no UI, no watermark
