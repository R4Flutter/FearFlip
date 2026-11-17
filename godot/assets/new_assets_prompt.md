# FearFlip 3D: the UI polish round (24 Oct 2026)

A fresh list for one round only: the art that finishes the **top-tier UI pass**. The code side is already done and
ships today with drawn stand-ins, so the game looks finished without these files and better with them. Each file
shows up in the game the moment it lands; nothing needs a code change, and any order works.

| Part | What | Files |
|---|---|---|
| 1 | The UI kit: corner, button, divider, back arrow | 4 images |
| 2 | Page backdrops: the guide, the act picker, your season | 3 images |

Older lists (`ASSET_PROMPTS_2026-10-21.md` and the rest) stay as they are; nothing here repeats them.

## The direction (what the research settled on)

Top games in this genre (Diablo IV, Elden Ring, Dead by Daylight, Hunt: Showdown, Bloodborne) and the BGMI lobby you
like share the same rules, and the game now follows them:

1. **Ornament lives on edges and corners, never under words.** Panels are dark glass; the gothic detail sits on their
   corners, the end caps of buttons and the rules under titles. (The old profile frames had spikes and drapes over the
   numbers: that was the "weird" look.)
2. **One top bar on every page**: BACK with its key, the title, your shards. No more lists floating over a ghost of
   the dashboard.
3. **Four colours with jobs**: ink `#090509` (panels), brass `#C79E6B` (lines, frames, edges), gold `#FFC247` (what you
   can press, rewards), blood `#F23326` (danger and the one hero button per screen). Bone `#EBE0D1` for text. No mint
   green or steel blue anywhere.
4. **Art is neutral and gets tinted by the game.** The button and corner should be dark iron and aged bronze, not red:
   the game lights them gold on hover and blood-red for the main button.

## Rules (the 21 Oct ones, still true)

1. **Save every file under the exact name given here** (`ui_corner.png`, not a long automatic name).
2. **"Transparent PNG" means a real alpha channel.** If your tool can't do real transparency, ask for **"on a flat
   solid pure green (#00FF00) background, nothing else"** instead, and tell Claude.
3. **One image per prompt.**
4. **No words, letters or numbers in any of these images.** The game writes all text itself.
5. Drop the files in `C:\flutter projects\fearflipgame\godot\assets\new_again\` (any folder works) and tell Claude,
   who cuts the game copies into `godot/assets/images/menu/`.

Style line (already inside every prompt below): dark fantasy horror, semi-realistic painterly, crimson red + deep
violet + ember orange accents, no text, no UI, no watermark.

---

# 1. The UI kit (4 images), `images/menu/`

These four pieces repeat on every screen, so they matter more than any single picture. Keep them **quiet**: thin,
dark and crafted, like the trim on a Diablo IV panel, not a poster.

### `ui_corner.png`: the ornate corner on every framed card
**Generate 1024x1024, transparent PNG**; Claude ships 256x256. The game draws it small (44 px; 28 px on the Devil Cam
monitors) on all four corners of the season card, the pause menu, the ending card, both profile panels and the Devil
Cam, **mirrored** for the other three corners. So:
- It is the **top-left** corner only: two short arms meeting in the top-left of the canvas, each running about 60% of
  the canvas along the top edge and down the left edge. Everything else is transparent.
- Light from straight above (no strong side light), so it still looks right flipped left-right and upside down.
- One bold readable shape at thumbnail size: no hair-thin filigree that vanishes at 44 px.

> A single ornate corner piece for a dark fantasy horror game UI, the top-left corner of a frame only: two short arms
of wrought blackened iron with aged bronze edges meeting at a right angle in the top-left of the image, a small
pointed gothic spike at the elbow set with one tiny blood-red gem, the arms tapering to fine points, bold readable
silhouette for a small icon-sized frame corner, soft light from directly above, isolated on a transparent background,
dark fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no
watermark

### `ui_button.png`: every button that isn't the big PLAY
**Generate 640x160 exactly (4:1), transparent PNG**; Claude ships it at that size. BACK, BUY, REROLL, PLAY RANKED,
the toggles in Settings, RESUME / QUIT on the pause menu, CARRY ON on the ending, ENTER THE SEASON. The game keeps the
**left 120 px and right 120 px** exactly as drawn and stretches the **400 px between them** sideways to any width, so:
- All decoration (end caps, rivets, small spikes) sits inside the left and right 120 px.
- The middle 400 px is a plain dark plate with the same thin rim top and bottom: no rivets, no cracks, no shapes,
  nothing that would smear when stretched. A fine even grain is fine.
- Neutral dark iron and bronze, **not red**: the game tints it (gold glow on hover, blood-red for the main button).
- The plate fills the canvas edge to edge (a few px of transparency at the very ends is fine).

> A wide horizontal button plate for a dark fantasy horror game UI, a long flat bar of dark blackened iron with a thin
aged bronze rim along the top and bottom edges, ornate gothic end caps only at the far left and far right ends (small
pointed bronze finials and one tiny dark-red gem each), the long middle section completely plain and even with no
decorations, neutral dark grey and bronze tones, front view, flat orthographic, isolated on a transparent background,
dark fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no
watermark

### `ui_divider.png`: the rule under centred titles
**Generate 1200x96 exactly, transparent PNG**; Claude ships it at that size. It sits under the ending's title and
inside the omen / curse cards, about 26 px tall (so roughly 325 px wide on screen): drawn whole, never stretched.
- A thin horizontal line that **fades to nothing at both ends**, with one small emblem in the exact centre.
- The emblem must read at 26 px tall: a simple bold shape (a tiny maze-knot, a closed eye, or a diamond with two
  spikes), bronze with a blood-red gem.

> A thin ornamental horizontal divider line for a dark fantasy horror game UI, a fine aged bronze line that tapers and
fades out to nothing at both the left and right ends, with one small bold gothic emblem in the exact centre (a diamond
with two short spikes and a tiny blood-red gem), symmetric, front view, isolated on a transparent background, dark
fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no
watermark

### `icon_back.png`: the arrow on every BACK button
**Generate 512x512, transparent PNG**; Claude ships 128x128. Shown at 18 px next to the word BACK, so one bold shape,
centred, filling about 70% of the square.

> A bold simple "back" arrow icon for a dark fantasy horror game UI, a chevron pointing left shaped like a single bone
claw, bone-white with a faint warm edge, bold readable silhouette for a tiny 18 pixel icon, centred, isolated on a
transparent background, dark fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange
accents, no text, no UI, no watermark

---

# 2. Page backdrops (3 images), `images/menu/`

Every page now opens full-screen over its own painting at about half strength, with a dark band down the middle
where the list sits. Daily, Altar, Mirror, Bestiary, Archive and Settings already have theirs (`hub_*.png`); these
three pages still borrow the lobby painting.

For all three: **generate 1920x1080 (16:9), plain PNG** (no transparency); Claude ships 1280x720. Keep the **middle
60% of the width calm and dark** (the game's list covers it); put the interesting detail and light in the **left and
right thirds**. No characters' faces in the centre, nothing bright at the top edge (the top bar sits there).

### `hub_guide.png`: HOW TO SURVIVE
> A dark candle-lit study deep inside a haunted stone labyrinth, a torn hand-drawn map of the maze pinned to a stone
wall on the left, chalk arrows and scratched tally marks, an old brass lantern and scattered notes on a table on the
right, the middle of the image dim and empty, volumetric dust in the candlelight, cinematic wide shot, dark fantasy
horror, semi-realistic painterly, crimson red + deep violet + ember orange, volumetric fog, no text, no UI, no
watermark

### `hub_acts.png`: CHOOSE YOUR ACT
> A vast gothic underground gallery with a row of tall dark stone archways receding into mist, each archway glowing
faintly in a different colour (cold blue, blood red, violet, ember orange, deep crimson), cracked stone floor with red
embers in the cracks, broken chains hanging on the left and right, the middle of the image dim and calm, cinematic
wide shot, dark fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange, volumetric fog, no
text, no UI, no watermark

### `hub_season.png`: YOUR SEASON
Used for every season, so nothing season-specific (no numbers, no dates).
> A colossal cracked bronze bell hanging in a ruined gothic belfry high above an endless stone labyrinth at night, a
blood-red moon behind storm clouds, the labyrinth stretching to the horizon far below on the left and right, ember
light leaking from the bell's cracks, the middle of the image dark and calm, cinematic wide shot, dark fantasy horror,
semi-realistic painterly, crimson red + deep violet + ember orange, volumetric fog, no text, no UI, no watermark

---

## What's already done in code (no art needed)

So you know what changed, and what these files will dress up:

- **Every page** (Daily, Altar, Mirror, Bestiary, Archive, Settings, Your Season, the act picker, the guide, the
  profile): the shared top bar (BACK + key, title, shards), an opaque page over its painting, entries on dark glass with
  a coloured edge, section heads with a brass rule, real buttons instead of loose words, a thin brass scrollbar, and a
  diamond slider handle.
- **The season card, pause menu and ending**: framed cards with corners (`ui_corner.png` replaces the brass brackets),
  blood-red main buttons; the ending uses the game's own font now (it fell back to the engine default), with letterbox
  bars.
- **The profile**: the ornate `card_bg` / `panel_bg` frames are no longer stretched under the stats (their spikes and
  drapes covered the numbers); the panels are framed cards now. The files themselves are untouched.
- **The omen / curse picker**: the words sit inside the card frame's window, centred, with the number key on a keycap
  under each card.
- **In the maze**: centre messages in warm bone instead of mint green, quiet words in ash instead of steel blue, the
  tutorial's caption plate in the new style, and both Devil Cams framed as monitors with a pulsing red light.
