# FearFlip 3D: assets for the player profile (18 Oct 2026)

The profile (your card in the dashboard's top-left corner opens it, where BGMI keeps it) works today with code stand-ins: menu icons on dark
discs, coloured rings, flat dark panels. Each file below replaces its stand-in the moment it exists. No code change is
needed and any order works.

Put every file in **`godot/assets/images/profile/`** (make the folder) under the exact name given. Or drop the
originals in `godot/assets/new_assets/` and tell Claude, who cuts the ship copies.

| Part | What | Files | Where it shows |
|---|---|---|---|
| 1 | Avatars | 6 | the dashboard's corner card, the profile card, rival rows, the compare view |
| 2 | Avatar frames | 6 | around every avatar |
| 3 | Profile chrome (plates, stat tile, level emblem, corner card) | 5 | the cards, the career panel, every number tile, the level |
| 4 | Badge emblems | 21 | BADGES tab and the showcase (one picture per badge family) |
| | **Sounds** | 0 | none needed: the profile uses the menu's existing sounds |
| | **3D models** | 0 | none needed: the profile shows the lobby's own 3D body (`character2withrig.glb`) |

**Making order:** 1 and 2 first (your avatar is on the dashboard all the time), then 3, then 4.

## Ground rules (same as `ASSETS_NEEDED.md`)

- **Style line** (already in every prompt below): dark fantasy horror, semi-realistic painterly, crimson red + deep
  violet + ember orange, no text, no UI, no watermark.
- **Transparent PNG** where it says so. If your tool can't do transparency, paint on pure white and tell Claude.
- **Generate at** the size given (or bigger at the same aspect). Claude makes the ship copy.
- **No words in any picture.** The game writes every name and number itself.

---

## 1. Avatars: 6 files, `avatar_<id>.png`

**Generate 512x512, transparent PNG**, ship 256x256. The portrait must **fill a perfect circle edge to edge, fully
transparent outside the circle** (the game doesn't mask it). It sits inside the frame ring, so keep the face in the
middle 80%. It's shown at about 100 px on your profile card, 80 px in the dashboard's corner card and 50 px in rival
rows, so it must read small. Start every prompt with:

*"Circular avatar portrait for a dark fantasy horror game profile, 512x512 PNG, the picture fills a perfect circle edge
to edge with full transparency outside the circle, the subject centred and readable at 40 px, strong rim light,
semi-realistic painterly, crimson red, deep violet and ember orange palette, no frame, no text, no watermark:"*

then add the subject.

| File | Unlocked by | Subject |
|---|---|---|
| `avatar_runner.png` | everyone | the player character, a young woman with messy dark-brown hair in a loose bun, a smudged face and wide frightened eyes, a torn dark jacket over a cropped top, a flashlight glowing under her chin, maze walls dark behind her |
| `avatar_keeper.png` | 50 keys | a bony hand holding up a rusted iron ring of old keys, one key glowing ember-hot, dark stone behind |
| `avatar_sleeper.png` | 25 Flipping Times | a pale face half sunk in violet fog with the eyes closed, a cracked clock face reflected faintly on the skin |
| `avatar_gatebreaker.png` | clear Act I | a broken stone gate arch with a burning sigil on the keystone, red light pouring through the gap, rubble below |
| `avatar_devil.png` | one VERSUS round won as the Devil | the horned Devil's face in deep shadow, only two burning eyes and a grin of sharp teeth, long claws raised beside the face |
| `avatar_escaped.png` | clear Act V | a small figure silhouetted in a bright doorway at the end of a dark maze corridor, cold dawn light flooding in |

## 2. Avatar frames: 6 files, `frame_<id>.png`

**Generate 512x512, transparent PNG**, ship 256x256. A ring drawn over the avatar at the same size: the **round hole in
the middle (76% of the width) must be fully transparent**, and the band itself about 12% of the width. Once the file
exists the game drops its coloured stand-in ring. Start every prompt with:

*"Circular avatar frame for a dark fantasy horror game, 512x512 PNG with transparency, an ornate ring about 12% of the
width thick around a fully transparent round hole filling the middle 76%, symmetrical, readable at 40 px, rim light,
no text, no watermark:"*

then add the ring.

| File | Unlocked by | Ring |
|---|---|---|
| `frame_ash.png` | everyone | plain weathered grey stone with hairline cracks and a little drifting ash |
| `frame_bone.png` | level 5 | small carved knuckle bones bound edge to edge with dark twine |
| `frame_ember.png` | level 10 | blackened iron with glowing orange cracks and sparks lifting off it |
| `frame_blood.png` | level 20 | dark red lacquer with thorny black vines wound round it and blood beading on the thorns |
| `frame_void.png` | level 30 | deep violet crystal with a starless swirling void inside the band and a faint purple glow |
| `frame_horned.png` | 10 VERSUS matches won | black iron edged in old gold, two curved devil horns rising from the top and a small skull at the bottom |

## 3. Profile chrome: 5 files

Each is drawn **at its own shape** (never 9-sliced), so keep the aspect exactly.

### `card_bg.png`: your card (left side)
**600x904, transparent PNG** (shown 300x452). A tall plate behind your avatar, name, ID, level bar and loadout.
> A tall vertical UI plate for a dark fantasy horror game, 600x904 PNG with transparency: a thin aged-iron border with
> small rivets and engraved runes in the four corners, a faint crimson glow along the inner edge, a very dark
> translucent black-violet interior (about 75% opaque) that stays plain and even so white text reads on it anywhere.
> Symmetrical. No text, no icons, no watermark.

### `panel_bg.png`: your career (right side)
**960x1200, transparent PNG** (shown 480x600). Behind the tabs and every page (numbers, badges, style, rivals).
> A large vertical UI panel for a dark fantasy horror game, 960x1200 PNG with transparency: the same aged-iron border
> with rivets and corner runes as a matching card, a faint ember-orange glow along the top edge, a very dark translucent
> black-violet interior (about 75% opaque), plain and even with no pattern so text and icons read anywhere on it.
> Symmetrical. No text, no icons, no watermark.

### `stat_tile.png`: one number tile
**584x256, transparent PNG** (shown 146x64; every tile is the same size). Twelve of them on OVERVIEW.
> A small horizontal UI tile for a dark fantasy horror game, 584x256 PNG with transparency: a thin dark-bronze border
> with tiny notched corners, a dark translucent interior (about 70% opaque) slightly lighter at the top, plain in the
> middle where a big number and a small caption sit. No text, no icons, no watermark.

### `lobby_card.png`: your card in the dashboard's top-left corner
**536x228, transparent PNG** (shown 268x114, over the menu column, under the avatar, name, level bar, title and ID).
> A small horizontal UI plate for a dark fantasy horror game, 536x228 PNG with transparency: a thin aged-iron border
> with rivets in the corners, a round socket-shaped recess at the left third where a circular avatar will sit, a faint
> crimson glow along the bottom edge, a very dark translucent black-violet interior (about 75% opaque) that stays plain
> on the right two thirds where text goes. No text, no icons, no watermark.

### `level_badge.png`: the level emblem
**256x256, transparent PNG** (shown 46x46 at the avatar's lower right, the level number drawn over its middle).
> A small round emblem for a player level in a dark fantasy horror game, 256x256 PNG with transparency: a gold-edged
> dark iron medallion with a tiny pair of wings or horns at the sides, the centre a plain dark disc (no symbol) where a
> number will be written, readable at 40 px. No text, no watermark.

## 4. Badge emblems: 21 files, `badge_<family>.png`

**Generate 256x256, transparent PNG**, ship 128x128. The badges are the game's challenges. Each family (the thing
counted) shares one emblem, and the game rings it bronze, silver or gold by tier and greys it until earned. So the
emblem must be **neutral bone-white and dark iron, with no ring, border or background of its own**. It's shown at
about 56 px. Start every prompt with:

*"A single emblem icon for a dark fantasy horror game achievement badge, 256x256 PNG with transparency, an aged
bone-white and dark-iron emblem centred and filling about 75% of the frame, no ring, no border, no background,
readable at 48 px, a faint ember glow, no text, no watermark:"*

then add the emblem.

| File | Badges it serves | Emblem |
|---|---|---|
| `badge_floors.png` | First Light, Night Shift, Deep Sleeper, Insomniac, The Long Night | a square maze seen from above with a glowing exit gap |
| `badge_sigils.png` | Keyholder, Ring of Keys, Warden | an ornate old key, bit facing down |
| `badge_chests.png` | Finders Keepers, Chest Hunter, Hoarder | a small iron-bound chest with its lid ajar and light spilling out |
| `badge_close_calls.png` | Too Close, Nerves of Steel, Untouchable | three claw marks raking past a wide open eye |
| `badge_nightmares.png` | Wide Awake, Sleepwalker, Between Worlds | a cracked hourglass with violet sand falling upward |
| `badge_flips.png` | Blink, Flicker, World Weary | a circle split down the middle, one half cold blue one half red, two arrows chasing round it |
| `badge_grade_s.png` | Clean Escape, Perfectionist, Flawless | a single bright star inside a laurel wreath |
| `badge_clears_act.png` | Awakened, No Longer Hunted, Mind Unbroken, Steady Hands, The Breaker Broken | a stone gate arch broken open, light through the gap |
| `badge_acts_clean.png` | No Second Chances | an unbroken shield with a single heart engraved on it |
| `badge_acts_cursed.png` | Cursed and Alive | a skull wearing a thin crown of glowing curse runes |
| `badge_act1_no_sprint.png` | Soft Steps | one bare footprint beside a single feather |
| `badge_gate_s.png` | Gatecrasher | a gate arch with a star blazing above the keystone |
| `badge_descents.png` | Going Deeper, No Way Back | a spiral staircase winding down into darkness |
| `badge_deep_runs.png` | Deep Run | a deep square shaft with a ladder vanishing into the glow at the bottom |
| `badge_deaths.png` | Again and Again | a small skull with a lit candle on top, wax running down |
| `badge_cracks.png` | Light Feet | a floor tile split by glowing ember cracks |
| `badge_notes.png` | Reader, Archivist | a torn folded note closed with a cracked wax seal |
| `badge_circles.png` | Safe Haven | a ring of glowing protective runes on stone |
| `badge_vs_escapes.png` | First Escape, Escape Artist | a running figure leaping out through a doorway |
| `badge_vs_devil_wins.png` | First Hunt, Master Devil | a clawed demon hand closing round a lantern |
| `badge_vs_wins.png` | Head to Head | a demon claw and a flashlight crossed under a small crown |

---

## Not in this pass

- **Outfits and skins:** the game has one player body. Outfits would each need a rigged model variant (a 3D model per
  outfit, Mixamo bones like `character2withrig.glb`). Say so if you want them; the loadout row on your card shows the
  Altar's torch, light and flash meanwhile.
- **Friend requests:** they need player accounts on a server, which the game doesn't have yet. Nothing to draw.
