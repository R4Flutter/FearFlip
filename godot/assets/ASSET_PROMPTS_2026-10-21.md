# FearFlip 3D: what to make next (21 Oct 2026)

One fresh list of **everything still to make**, nothing already in the game. Older lists (`ASSETS_NEEDED.md` and the
rest) are history now: you don't need to open them.

Order: images first, then sounds, 3D models last. Each file shows in the game as soon as it lands; until then the game
keeps its stand-in, so any order works.

| Part | What | Files |
|---|---|---|
| 1 | Redo: delivered, but not usable as it came | 2 images |
| 2 | Images still missing | 28 images (12 of them optional) |
| 3 | Sounds still missing | 5 sounds |
| 4 | 3D models still missing | 3 models |

## Rules (learned from the 21 Oct delivery)

1. **Save every file under the exact name given here** (`icon_devil.png`, not `a_highly_detailed_stylized...png`).
   Last time 30 of 77 files came with long automatic names and had to be matched by eye.
2. **"Transparent PNG" means a real alpha channel.** Three files came back with a grey checkerboard *painted into* the
   picture (`icon_open`, `icon_flip`, `title_keys_found`); Claude cut them out this time, but it's slow and can eat
   thin details. If your tool can't do real transparency, ask for **"on a flat solid pure green (#00FF00) background,
   nothing else"** instead and tell Claude.
3. **One image per prompt.** The tool skipped prompts it was given in a batch (the Roman numerals, `beast_the_clock`,
   `beast_ripper`, `ember_light`).
4. **Words only where asked.** Nothing in Parts 1-2 needs letters except the numerals.
5. Drop finished files in `C:\flutter projects\fearflipgame\godot\assets\new_again\` (where this round went; any
   folder works) and tell Claude, who cuts the game copies.

Style line (already inside every prompt below): dark fantasy horror, semi-realistic painterly, crimson red + deep
violet + ember orange, volumetric fog, no text, no UI, no watermark.

---

# 1. REDO (2 images)

### `hub_entry.png`: the frame around every line in the hub screens (Altar, Bestiary, Daily, Archive, Settings)
**Generate 1500x300 (5:1), transparent PNG**; Claude ships 600x120. The game stretches it to every line's size (a
9-slice): it keeps the four corners as drawn and stretches everything between them. The delivered frame had rivets
and ornaments **along** its straight edges, which smear when stretched, so it wasn't used. All the detail must sit in
the corners; the edges between them must be one plain, even band.
> A horizontal UI panel frame for a dark fantasy horror game, 5:1 wide, transparent background: a thin border of dark
> aged iron, the same thickness all the way round. Small ornaments only in the four corners: a rivet and a tiny curled
> iron thorn in each, the same in all four. The straight edges between the corners are completely plain, smooth and
> even, with no rivets, no runes, no studs and no pattern along them. Inside: a very dark translucent black-violet fill
> (about 60% opaque) with a faint ember-red glow along the inner edge. Symmetrical, front view, flat, no perspective,
> no text, no icons, no watermark.

### `hub_mirror.png` (optional): behind the Mirror screen
**Generate 1920x1080.** The delivered one is in the game now and works, but it mixed in the Archive's filing cabinets
on the left. Redo only if you want the cleaner hospital-ward look.
> Dark fantasy horror game background, semi-realistic painterly anime style, 16:9, full scene edge to edge: an
> abandoned hospital ward corridor, old iron beds and torn curtains along the left wall in cold blue moonlight, and on
> the right a tall cracked antique mirror on a stand, its glass showing the same corridor bathed in blood-red light
> with a faint horned silhouette far back in it, five small star-shaped candle holders on the ornate frame, two of
> them lit. No filing cabinets, no desk. The middle third stays dark and calm. Cold blue on the near side, blood red
> inside the glass, volumetric haze, no text, no UI, no watermark.

---

# 2. IMAGES STILL MISSING (28)

## 2a. HUD: `images/hud/icon_devil.png` (1 file)
**Generate 1024x1024, transparent PNG**; Claude ships 512x512. Drawn at about 40 px top left, beside the Devil's
distance; the game tints it amber, then red, as it closes in, so **keep it pale grey and white** (colour would muddy
the tint). Match the delivered `icon_wake`/`icon_nightmare` eyes: glossy, chunky, cracked grey stone.
> Game UI icon of a horned demon's head seen straight from the front, two long curved horns, hollow glowing eyes, a
> thin grin of sharp teeth, carved from pale ash-grey cracked stone with bone-white highlights and no other colour,
> dark fantasy horror mobile game icon, chunky bold silhouette that reads at 40 pixels, thick dark outline, glossy
> painted highlights, centred, transparent background, no text, no letters, no watermark.

## 2b. Altar pictures: 4 files, `images/cards/`
**Generate 1632x964 (or any 16:9-ish), no transparency**; Claude ships 880x520. Shown small beside the item in the
Altar, so one clear subject in the centre. Match the delivered `bone_light`/`blood_light` set: a gloved hand holding the
same battered flashlight out into the corridor.

**Beam colours.** Prompt (swap in the COLOUR):
> Dark fantasy horror mobile game card art, semi-realistic painterly anime style, wide 16:9: a gloved hand holding a
> battered metal flashlight out into a dark stone maze corridor, its beam shining COLOUR, the light pooling on wet
> stone and fading into fog, a horned silhouette barely visible far down the corridor, the beam's colour tints the
> whole picture, volumetric fog, glowing rim light, no text, no UI, no letters, no numbers, no watermark.

| File | COLOUR |
|---|---|
| `cold_light.png` | pale ice blue, cold and clean |
| `ember_light.png` | warm ember orange, like the last glow of a fire |

**Flip flashes.** Prompt (swap in the COLOUR). Match the delivered `world_flash`/`void_flash`:
> Dark fantasy horror mobile game card art, semi-realistic painterly anime style, wide 16:9: a stone maze corridor
> caught at the instant reality flips over, the whole view tilting and rolling, a blinding burst of COLOUR light
> flooding out from the centre, chips of stone hanging in the air, volumetric fog, no text, no UI, no letters, no
> numbers, no watermark.

| File | COLOUR |
|---|---|
| `gold_flash.png` | molten gold |
| `blood_moon_flash.png` | blood-moon red, with a huge red full moon glimpsed through the rolling ceiling |

## 2c. Bestiary portraits: 2 files, `images/menu/`
**Generate 1086x1448 (3:4 portrait)**, the subject in the middle (each Bestiary entry shows the portrait in a tall
box beside its text); Claude ships 300x400. Match the delivered six (`beast_devil`, `beast_phantom`...).
> Dark fantasy horror game illustration, semi-realistic painterly anime style, 3:4 portrait, the subject in the
> middle and readable when shown small, volumetric fog, no text, no UI, no watermark: SUBJECT

| File | SUBJECT |
|---|---|
| `beast_the_clock.png` | an old round hospital wall clock above a closed door at the end of a dark corridor, its hands bent and melting down the clock face like wax, pale grey morning light leaking under the door |
| `beast_ripper.png` | a long dark hospital corridor whose ceiling lights die one by one toward the viewer, and out of the dark a gaunt eyeless creature of black smoke rushing forward on all fours, very long arms ending in blade-like claws |

## 2d. Long Night medals: 4 files, `images/menu/`
**Generate 1024x1024, transparent PNG**; Claude ships 128x128. Shown on the dashboard's LONG NIGHT page at about 58
px, bright once earned that week and dimmed before, so each must read at a glance. Start every prompt with:
> A single round medal icon for a dark fantasy horror game, transparent background, centred and filling about 80% of
> the frame, readable at 60 pixels, a short torn ribbon at the top, chunky bold silhouette, thick dark outline, rim
> light, no text, no letters, no watermark:

then add the medal:

| File | Medal |
|---|---|
| `medal_bronze.png` | worn dark bronze stamped with a simple maze pattern, a dull crimson ribbon, faint ember glow on the rim |
| `medal_silver.png` | tarnished silver stamped with the maze and a small key, a deep violet ribbon, cold blue sheen |
| `medal_gold.png` | polished old gold stamped with the maze and a key, thin cracks leaking warm ember light, a crimson ribbon |
| `medal_devil.png` | blackened iron stamped with a horned skull, molten red light glowing from its cracks, tiny flames licking the rim, a burnt black ribbon |

## 2e. Profile avatar frames: 5 files, `images/profile/`
**Generate 1024x1024, transparent PNG**; Claude ships 256x256. A ring drawn over the player's round avatar: **the round
hole in the middle (76% of the width) must be fully transparent**, the band about 12% of the width. Each frame marks a
different level, so **each must look clearly different**: the nine frames delivered on 18 Oct all came out
crimson-and-black, and none fits these five. Start every prompt with:
> Circular avatar frame for a dark fantasy horror game, transparent background, an ornate ring about 12% of the width
> thick around a fully transparent round hole filling the middle 76%, symmetrical, readable at 40 pixels, rim light,
> no text, no watermark, NO RED unless the ring below says red:

then add the ring:

| File | Unlocked by | Ring |
|---|---|---|
| `frame_ash.png` | everyone | plain weathered grey stone with hairline cracks and a little drifting grey ash, no colour at all |
| `frame_bone.png` | level 5 | small carved ivory knuckle bones bound edge to edge with dark twine, bone white and brown |
| `frame_blood.png` | level 20 | dark red lacquer with thorny black vines wound round it and blood beading on the thorns |
| `frame_void.png` | level 30 | deep violet crystal with a starless swirling void inside the band and a faint purple glow, violet and black only |
| `frame_horned.png` | 10 VERSUS matches won | black iron edged in old gold, two curved devil horns rising from the top and a small gold skull at the bottom |

## 2f. Wall numerals (optional): 12 files, `textures/decals/`
`glyph_1.png` … `glyph_12.png` = I, II, III, IV, V, VI, VII, VIII, IX, X, XI, XII, painted on maze walls at junctions.
**Optional:** the game already paints its own numeral there. **Generate 1024x1024, transparent PNG**, about 10%
margin, **one numeral per image** (the batch failed last time). Check the spelling of each; regenerate any wrong one
(VIII and XII come out wrong most often). Prompt (swap `III` for each):
> The Roman numeral III hand-painted on a wall in thick dark dried-blood red paint with a wide brush, rough uneven
> strokes, drips running down from the bottom of each stroke, a few splatters around it, front view, flat, centred,
> transparent background, no wall texture, no shadow, no other text.

---

# 3. SOUNDS STILL MISSING (5), `audio/`

ElevenLabs Sound Effects, model `eleven_text_to_sound_v2`, prompt influence 0.6, loop off, MP3. Pitched placeholder
sounds play until these land.

| File | Length | Where |
|---|---|---|
| `sfx_devil_roar.mp3` | 2.5 s | the Devil tears out of the wall and roars (the game adds the echo) |
| `sfx_wall_slam.mp3` | 1.2 s | the Devil pounding on the far side of a thin wall before Flipping Time |
| `sfx_wall_break.mp3` | 2.5 s | the Devil smashing through that wall |
| `sfx_box_open.mp3` | 0.9 s | you force a key box's lid open |
| `sfx_box_empty.mp3` | 0.6 s | the box you opened is empty |

**sfx_devil_roar.mp3**
> A huge demonic creature's roar in a stone corridor, starting as a wet guttural snarl and swelling into a long furious
> bellow with a rasping animal edge, deep and inhuman, close and loud, dry room with no reverb, no music, no voice, no
> words

**sfx_wall_slam.mp3**
> One heavy blow on the far side of a thick stone wall, a deep muffled thud with a short crunch of grit and a low
> rumble that dies fast, heard from inside a dark corridor, something huge pounding to get through, dry room, no music,
> no voice

**sfx_wall_break.mp3**
> A thick stone wall bursting apart from a massive impact, a sharp crack then heavy chunks of masonry crashing onto a
> stone floor, grit and dust raining down after, close and loud, a monster smashing through, dry room, no music, no
> voice

**sfx_box_open.mp3**
> Old wooden box lid forced open: a stuck lid jerks, a short pause, then a long dry hinge creak as it swings up, close,
> dry room, no music, no voice

**sfx_box_empty.mp3**
> Empty wooden box: a hollow knock on bare planks and a soft puff of dust settling, disappointed silence after, close,
> dry room, no music, no voice

---

# 4. 3D MODELS STILL MISSING (3), `models/`

Make a concept image first (plain white background, three-quarter view), then image-to-3D (Meshy / Tripo): low-poly /
remesh on, PBR textures at 1K, real-world size, Y-up, pivot at the base centre, GLB. Keep to the triangle budget
(Claude can cut a heavy one down in Blender).

**key_box.glb**: the boxes the keys hide in (3 to 5 on every floor; a code-built crate stands in today). About 3k
triangles, 0.7 m wide, 0.48 m deep, 0.47 m tall, front faces +Z. The lid must be a separate object named `Lid`, hinged
on its back edge, with a hollow inside (the player kneels and looks in). Match the delivered `icon_open.png` box. It
must never look like the exit chest: no iron bands, no lock, no gold.
> Game asset concept, three-quarter front view: a small plain wooden storage box with a flat hinged lid, rough dark
> planks held by two darker wooden slats, a little rope handle on each side, dusty, cobwebbed, scratched, damp stains;
> no metal, no lock, no treasure; dark horror style, semi-realistic. Isolated on a plain white background, even studio
> lighting, no shadow on the background.

**landmark_statue.glb**: about 5k triangles, 2.0 m tall with its plinth, footprint 0.6 x 0.6 m at most, faces +Z. It
must read by its silhouette from 6 m away in fog (a grey capsule stands in today).
> Game asset concept, three-quarter front view: a weathered stone statue of a tall thin hooded figure standing on a
> plain square plinth, both hands covering its face as if weeping, long robe falling straight to the plinth, cracked
> grey stone with dark water stains and a little moss, bold simple silhouette, dark fantasy horror, semi-realistic.
> Isolated on a plain white background, even studio lighting, no shadow on the background.

**landmark_debris.glb**: about 4k triangles, 0.8 m tall, footprint 0.7 x 0.7 m at most, faces +Z (three brown boxes
stand in today).
> Game asset concept, three-quarter view: a small heap of broken old furniture piled in a corner: a smashed wooden
> chair on its side, two splintered crates stacked crookedly, a torn grey cloth draped over them and a rusty chain
> hanging off the top, dark grimy wood, dark horror style, semi-realistic. Isolated on a plain white background, even
> studio lighting.

---

## Don't make yet

These wait for features that aren't built; Claude gives their prompts when each one is:

- The new threats (Phantom, Sentinel, Void Ripper): their models and sounds. The delivered `frost_overlay.png` is kept
  for the Phantom in `new_assets/21oct/`.
- The hub screen redesign (about 100 pieces).
- `badge_phase_dodge.png`: PHASE DODGE is no longer in the game (it was the dodge-by-flipping move, gone with the
  flip button). The delivered one is kept in `new_assets/21oct/` in case it returns.
