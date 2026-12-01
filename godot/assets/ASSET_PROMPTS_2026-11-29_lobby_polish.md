# FearFlip 3D: lobby polish round (29 Nov 2026)

A fresh list for one round only. It covers the pieces of the lobby (dashboard) that are still **code-drawn flat
boxes** or **borrowed icons** next to the painted plates, found on a render of today's build (1280x720):

| # | File | Where on the lobby | What it looks like now | Generate |
|---|---|---|---|---|
| 1 | `images/menu/tab_bar.png` | CAMPAIGN / LONG NIGHT / VERSUS strip above the big button | flat dark pill with a thin grey border | 1800x128, transparent |
| 2 | `images/menu/tab_active.png` | behind the tab that is showing | flat gold-tinted box + a 2 px gold underline | 600x128, transparent |
| 3 | `images/menu/bar_track.png` | the empty part of every progress bar (3 quest plates, the profile card's level bar) | plain black 7 px strip | 1200x64, transparent |
| 4 | `images/menu/bar_fill.png` | the filled part of those bars | plain flat yellow strip | 1200x64, transparent |
| 5 | `images/menu/act_tile_frame.png` | the five act tiles I-V bottom right | flat coloured rectangle border | 600x1050, transparent |
| 6 | `images/menu/act_chains.png` | over a locked act tile (II-V today) | the same red seal on four tiles, so they all look alike | 600x1050, transparent |
| 7 | `images/menu/chip_currency.png` | the gem counter top right (602) | flat dark rounded box | 640x200, transparent |
| 8 | `images/menu/button_square.png` | the two square buttons beside it (Guide, Inbox) | flat dark rounded boxes | 512x512, transparent |
| 9 | `images/menu/icon_guide.png` | the Guide button | a helmet, which reads as "profile/wardrobe", not "how to play" | 512x512, transparent |
| 10 | `images/menu/icon_new_run.png` | left column NEW RUN | a red target, the same icon as ACT 2 SHORTCUT on the right | 512x512, transparent |
| 11 | `images/menu/icon_mirror.png` | left column MIRROR | a gold star, the same icon as NEXT UNLOCK on the right | 512x512, transparent |
| 12 | `images/menu/icon_friends.png` | the small chip left of WARDROBE | a tiny white drawn glyph, hard to read | 512x512, transparent |
| 13 | `images/menu/icon_quit.png` | QUIT, bottom left | the word alone, floating with no plate | 512x512, transparent |
| 14 | `images/menu/star_empty.png` + `star_full.png` | the three stars under each act tile | tiny blurry stars that turn to mush at 22 px | 256x256 each, transparent |

**Priority:** 1-2 (the tabs sit right above the main button, the most-seen flat box), 5-6 (five tiles, biggest flat
area), 3-4 (four bars), 9-11 (duplicate icons confuse), then 7-8, 12-14.

Already fine, no new art needed: the background, the logo, the left column bars, the three quest plates, the
CONTINUE button, the profile card frame, the Keywarden suit.

## Rules

1. **Save every file under the exact name above.**
2. **Transparent means a real alpha channel.** If the tool can't, ask for "on a flat solid pure green (#00FF00)
   background, nothing else" and tell Claude; Claude cuts it.
3. **One image per prompt. No words, letters or numbers in any image.** The game writes all text.
4. Drop them anywhere (for example `godot/assets/new_assets/`) and tell Claude, who sizes, cuts and checks them
   before they go in. Until a file lands the lobby keeps today's look, so any order is fine.

## The family (match the lobby, not a new style)

Same as the 29 Nov kit: **blackened iron with sharp pointed ends, dark cracked stone with faint red-violet veins, thin
glowing ember-red edges**. Ornament only on the **ends and corners**; long middles stay plain so the game can stretch
them. Icons match the existing lobby icons (the gold crown on DAILY, the violet gem on ALTAR, the red target, the gold
star): **glossy painted game icons, one bold object, gold / crimson / violet, a soft rim light, readable at 32 px**.

Style line (already inside every prompt): dark fantasy horror, semi-realistic painterly, crimson red + deep violet +
ember orange accents, no text, no UI, no watermark.

---

### 1. `tab_bar.png`: the mode strip
**Generate 1800x128, transparent.** Claude ships 908x64; the game draws it 454x32 and keeps the outer **24 px** (at
454 wide) each side as drawn. Must stay quiet: it's under a loud red button.

> A long thin horizontal strip plate for a dark fantasy horror game menu, dark cracked stone inset framed by a thin
blackened iron rim, small sharp pointed iron end caps at the far left and far right, two faint vertical iron rivet
seams dividing it into three equal segments, the rest plain and even, subtle and dark, front view, flat orthographic,
isolated on a transparent background, dark fantasy horror, semi-realistic painterly, crimson red + deep violet +
ember orange accents, no text, no UI, no watermark

### 2. `tab_active.png`: the lit tab
**Generate 600x128, transparent.** Shown about 150x32 behind the gold word of the tab that is showing; it slides
between tabs. Warm gold, brighter than the strip, but no shape that competes with the word in front of it.

> A short horizontal glowing highlight plate for a dark fantasy horror game menu tab, a slab of dark polished stone
lit from below by a warm molten-gold glow, a thin bright gold ember line along the bottom edge with a few tiny floating
sparks, softly pointed iron tips at both ends, the centre plain and slightly darker so text can sit on it, front view,
flat orthographic, isolated on a transparent background, dark fantasy horror, semi-realistic painterly, crimson red +
deep violet + ember orange accents, no text, no UI, no watermark

### 3. `bar_track.png`: the empty bar
**Generate 1200x64, transparent.** Shipped 600x32 and drawn about 10 px tall (the game will thicken the bars from 7 to
10 px), any length; outer **16 px** each side kept as drawn. Keep detail large: tiny detail disappears at 10 px.

> A long thin empty progress bar channel for a dark fantasy horror game UI, a narrow groove carved into dark iron, a
blackened iron rim with one small rivet at each end, the inside of the groove deep black with a faint red-violet sheen,
completely plain and even along its length, front view, flat orthographic, isolated on a transparent background, dark
fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no
watermark

### 4. `bar_fill.png`: the filled bar
**Generate 1200x64, transparent**, same shape as `bar_track.png`'s inside so it sits in the groove. The game crops it
from the left as the bar fills, so the **right end is the bright leading edge**.

> A long thin glowing bar of molten gold liquid for a dark fantasy horror game progress bar, flowing molten gold with
darker ember-orange streaks, slightly brighter along the top edge, the far right end glowing hottest white-gold with a
few tiny sparks, even along its length, front view, flat orthographic, isolated on a transparent background, dark
fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no
watermark

### 5. `act_tile_frame.png`: the act tile frame
**Generate 600x1050 (4:7), transparent, with a transparent window in the middle** (the act's painting shows through).
Drawn about 84x148, five side by side; the game tints a glow round it in each act's colour (blue, red, violet, orange,
crimson), so draw the iron **neutral**, no colour of its own. Border about 8% of the width.

> A tall narrow gothic card frame for a dark fantasy horror game, a border of blackened wrought iron with a pointed
gothic arch at the top and a small sharp spike at each bottom corner, a tiny rivet in each corner, a thin inner bevel,
the whole middle a large empty fully transparent window, neutral dark iron grey with a faint ember edge, symmetric,
front view, flat orthographic, isolated on a transparent background, dark fantasy horror, semi-realistic painterly,
crimson red + deep violet + ember orange accents, no text, no UI, no watermark

### 6. `act_chains.png`: the locked-act overlay
**Generate 600x1050 (4:7), transparent**, same shape as #5. Locked tiles will then show **their own act painting**
darkened under these chains, so each of II-V looks different instead of four copies of the seal. Mostly transparent:
chains and lock only.

> Two heavy rusted iron chains crossing diagonally in an X over a tall narrow card, a large old iron padlock hanging
where they cross in the centre, a faint dull red glow in the padlock's keyhole, everything else fully transparent,
front view, isolated on a transparent background, dark fantasy horror, semi-realistic painterly, crimson red + deep
violet + ember orange accents, no text, no UI, no watermark

### 7. `chip_currency.png`: the gem counter
**Generate 640x200, transparent.** Shipped 320x100, drawn about 92x46; the gem icon sits on the left cap, the number in
the middle, so the left **35%** is the cap and the middle stays plain.

> A small horizontal counter plate for a dark fantasy horror game UI, a short bar of dark cracked stone in a blackened
iron rim, a round iron socket at the far left end big enough to hold a gem, a small pointed iron cap at the far right
end, the middle plain and dark for a number, front view, flat orthographic, isolated on a transparent background, dark
fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no
watermark

### 8. `button_square.png`: the square icon buttons
**Generate 512x512, transparent.** Shipped 128x128, drawn 46x46 with an icon on top, so the centre stays plain.

> A small square button plate for a dark fantasy horror game UI, a square of dark cracked stone in a thick blackened
iron frame with a short sharp spike at each corner, a faint ember-red line along the inner edge, the centre plain and
dark, symmetric, front view, flat orthographic, isolated on a transparent background, dark fantasy horror,
semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no watermark

---

## Icons (9-13)

**Generate 512x512, transparent**, shipped 128x128, drawn 28-46 px. One bold object filling about 75% of the square,
centred, matching the lobby's crown and gem.

### 9. `icon_guide.png`: how to play
> A glossy painted game icon of an old leather-bound book lying open with a small glowing brass lantern on its pages,
warm gold light, one bold readable silhouette, soft rim light, centred, isolated on a transparent background, dark
fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no
watermark

### 10. `icon_new_run.png`: start a new run
> A glossy painted game icon of a tall gothic iron gate standing half open with red ember light spilling through the
gap, a stone archway above it, one bold readable silhouette, soft rim light, centred, isolated on a transparent
background, dark fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text,
no UI, no watermark

### 11. `icon_mirror.png`: the Mirror challenges
> A glossy painted game icon of an ornate oval hand mirror with a dark gothic gold frame, its glass cracked and glowing
faint violet, one bold readable silhouette, soft rim light, centred, isolated on a transparent background, dark fantasy
horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no watermark

### 12. `icon_friends.png`: friends
> A glossy painted game icon of two hooded figures standing shoulder to shoulder in silhouette, a warm gold rim light
outlining their shapes, one bold readable silhouette, centred, isolated on a transparent background, dark fantasy
horror, semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no watermark

### 13. `icon_quit.png`: leave the game
> A glossy painted game icon of a heavy wooden door in a stone arch standing slightly open onto darkness, iron bands
and a ring handle, a thin red glow at the gap, one bold readable silhouette, soft rim light, centred, isolated on a
transparent background, dark fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange
accents, no text, no UI, no watermark

### 14. `star_empty.png` + `star_full.png`: act stars
**Generate 256x256 each, transparent**, shipped 64x64, drawn 22 px. Make the full one first, then ask the tool for
"the same star, unlit" so both share one shape.

> (full) A glossy painted game icon of a bold five-pointed star forged from molten gold with a small ember glow at its
heart, thick simple shape readable at 22 pixels, centred, isolated on a transparent background, dark fantasy horror,
semi-realistic painterly, crimson red + deep violet + ember orange accents, no text, no UI, no watermark

> (empty) The same bold five-pointed star shape in cold blackened iron, unlit, a faint grey rim light only, centred,
isolated on a transparent background, dark fantasy horror, semi-realistic painterly, no text, no UI, no watermark
