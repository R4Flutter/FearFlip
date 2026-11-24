# FearFlip 3D: MYTHIC outfits (22 Nov 2026)

The battle-royale "mythic" look: a glowing armoured suit, and pieces **floating in the air** around the body (crowns,
halos, wing blades, orbiting shards) that hover, spin and glow in the lobby. Six original FearFlip designs, each built
on the game's own world: the lava floor, the keys, the world flip, the maze, and the two events. This list replaces
the realistic skins, clothes and gear in `ASSET_PROMPTS_2026-11-22_hero_and_outfits.md` (not wanted).

## How a mythic outfit is built (why it looks right and fits)

Every outfit is **three kinds of picture**, made separately:

| # | What | Made with | Used for |
|---|---|---|---|
| A | **Splash art**: the hero in the full outfit, parts floating, glowing, dramatic | Image AI | Its Altar card + a reference for where each floating part sits |
| B | **The suit**: armour only, **nothing floating** | Image AI edits Claude's sheet, then Tripo (no rig) | Claude takes only the suit off the Tripo figure and dresses the Survivor in it |
| C | **Each floating part** on its own | Image AI, then Tripo | Claude hangs it in the air near a bone and makes it hover, spin, glow |

Why the floating parts are separate: welded to the body, a halo would bend when he turns his head and wings would
tear when he sprints. On their own they stay rigid and float free. The embers, snow, petals and mist around them are made in code: you make no art for those.

**The glow:** every outfit has ONE glow colour (given with each one). In the B and C pictures, every glowing line must
be painted in exactly that colour, flat, with no bloom or halo around it. Claude picks that colour out and makes it
shine in the dark, pulse and flare. In the A splash art, go full bloom.

**Start with #1 (Hellforged)** and send it before making the rest: it proves the whole chain once.

## The steps for each outfit

1. **A, splash art**: image AI (ChatGPT image or Gemini). Attach `survivor_ref_front.png` so the face stays his. 1536x1024.
2. **B, the suit sheet**: attach `survivor_ref_sheet.png`, paste the **suit opening** below and then the outfit's suit
   lines. Regenerate until all four views are the same height and the A-pose, the arm angle and the gaps between the
   hands and the body match the reference. The face doesn't matter here: it's thrown away.
3. **B into 3D**: send the sheet to Claude to cut into four 1024x1024 views. In **Tripo, Multiview**: newest model,
   face limit **30,000**, **Smart Low Poly off**, texture **HD + PBR**, **no rig**, export **GLB** as `suit.glb`.
   Tripo builds a whole figure with a head; that's fine, and its face doesn't matter.
4. **C, each floating part**: image AI with the **part opening** below and then the part's lines. In **Tripo, Image
   to 3D**: face limit **8,000**, texture on, no rig, export **GLB**.
5. Put it all into `C:\flutter projects\fearflipgame\godot\assets\outfits\<outfit id>\`: `splash.png`, `suit.glb`,
   `part_<name>.glb` for each part. Tell Claude.

**Your character is never made again.** No Mixamo for outfits. From `suit.glb`, Claude keeps only the suit: its head
is thrown away, and its hands too, with the Survivor's own hands dyed to match the gloves (fingers are where fitted
gloves break). Claude then sets the suit onto the Survivor (the same pose and size, because your sheet started from
his), pushes it out wherever his body would poke through, and copies his skin weights onto it, so it moves with his own
skeleton, kip-up, idle and every pose in the game. His body under the suit is cut away. You get the same Survivor, with
the same face and clips, wearing the outfit. Another hero of a similar build wears the same `suit.glb`, refitted by
Claude; a very different body (a woman, a giant) gets a suit made from its own sheet.

The reference pictures are in `godot/assets/new_assets/outfit_refs/` (this worktree), rendered from the Survivor
himself. For another hero, Claude renders the same set from their model, and every prompt here works for them too:
only swap "man" for who they are.

### Suit opening (paste first for every B)

> Edit the attached character sheet. Keep exactly as it is in all four views: the same person, the same face, hair
> and body shape, the A-pose, the arm angle, the gap between the hands and the body, the gap between the legs, the
> camera, the scale and the plain white background. Replace only his clothes with the armoured suit described below,
> worn close to the body: a fitted bodysuit with sculpted armour plates fixed flat onto it, as on a premium mythic
> outfit in a modern battle-royale game. Nothing floats and nothing hangs: no wings, no halo, no crown, no cape, no
> coat tails, no loose straps, no weapon. The face stays uncovered. Flat even studio light. Every glowing line is
> painted as a flat bright line in the one glow colour given, with no bloom, no halo and no light rays around it.
> No text, no logos. The suit:

### Part opening (paste first for every C)

> Game asset concept art for a 3D model, one single object, three-quarter view, the whole object inside the frame,
> highly detailed, semi-realistic dark fantasy style. Plain flat mid-grey background, even studio lighting, no shadow on
> the background, no character, no hands holding it. Glowing parts are painted as flat bright colour with no bloom,
> no halo, no sparkles and no light rays around them. The object:

---

# 1. HELLFORGED SOVEREIGN (mythic) · glow: molten orange `#FF5A1F`

Forged in the lava under the maze. Black obsidian armour split by molten cracks; a crown of horns floats above his
head; two blade-wings hover behind his back. Embers rise off him (code).

| Part | Floats at | Motion (Claude) |
|---|---|---|
| `part_horn_crown` | a hand above the head | turns slowly, bobs, cracks pulse |
| `part_blade_wing` (make ONE, Claude mirrors it) | behind each shoulder blade, a hand off the back | "breathes": opens and closes slowly |

**A, splash** (attach `survivor_ref_front.png`)
> Premium mythic outfit splash art for a dark horror survival game, like a battle-royale mythic outfit reveal. The
> attached man (same face, hair and build) stands in a confident hero pose, full body, front three-quarter view,
> wearing black obsidian plate armour over a dark crimson bodysuit, molten orange cracks glowing through the chest
> plate and along every plate edge, clawed black gauntlets, heavy black boots cracked with molten light. A crown of six
> curved black obsidian horns with glowing molten cracks floats in a ring above his head, not touching it. Two huge
> wings made of long jagged obsidian blades, each blade edged in molten orange, hover behind his shoulders with a clear
> gap from his back, spread wide. Embers and sparks rise around him, heat haze, a cracked lava floor under his feet
> glowing orange. Dark smoky background, strong orange rim light, cinematic, sharp focus on the face, ultra detailed,
> 3D game render. Landscape 1536x1024, the whole body and the wings inside the frame with space around them. No text,
> no logo, no UI.

**B, suit** (suit opening + this)
> black obsidian plate armour over a fitted dark crimson bodysuit. A sculpted black chest plate with one jagged molten
> crack running diagonally across it; layered black shoulder plates kept close to the shoulders; segmented black
> forearm guards; black gauntlets with five clawed fingers; black plates on the thighs and the knees; heavy black armoured
> boots. Thin molten orange (#FF5A1F) lines along every plate edge and in the cracks. Glow colour: #FF5A1F.

**C1, `part_horn_crown`** (part opening + this)
> a crown without a band: six curved black obsidian horns standing in a ring, each pointing up and slightly outward,
> joined at the base by a thin ring of black stone, rough volcanic surface, glowing molten orange (#FF5A1F) cracks running
> up each horn. Seen from slightly above, three-quarter view.

**C2, `part_blade_wing`** (part opening + this)
> ONE left wing with no body attached: a fan of seven long jagged blades of black obsidian spreading out from a single
> ornate black metal joint, the longest blade about twice the length of the shortest, the blades separate with gaps
> between them like a dragon's wing bones without the skin, each blade's cutting edge glowing molten orange (#FF5A1F).
> Seen from the back, three-quarter view.

---

# 2. KEYWARDEN (mythic) · glow: antique gold `#FFC83D`

The one the maze's locks obey. Midnight-navy armour with gold lock plates; six golden keys orbit his waist; a great
lock-face halo turns behind his head.

| Part | Floats at | Motion (Claude) |
|---|---|---|
| `part_key` (make ONE, Claude makes six) | a ring round the waist | orbit the hips; each key turns as it flies |
| `part_lock_halo` | behind the head, a hand off it | turns slowly like a dial, the keyhole glows |

**A, splash** (attach `survivor_ref_front.png`)
> Premium mythic outfit splash art for a dark horror survival game, like a battle-royale mythic outfit reveal. The
> attached man (same face, hair and build) stands in a calm, powerful pose, full body, front three-quarter view, wearing
> midnight-navy armour with ornate gold filigree lock plates on the chest and shoulders, a glowing golden keyhole in the
> centre of the chest, brass knuckles on navy gloves, navy trousers with gold knee plates and gold-capped boots. Six
> antique golden keys float in a ring around his waist like orbiting moons. Behind his head floats a large round gold
> halo shaped like the face of an ancient lock, gear teeth around its rim and a glowing keyhole in its centre. Golden
> dust drifts around him. Dark stone vault background, warm gold rim light, cinematic, sharp focus on the face, ultra
> detailed, 3D game render. Landscape 1536x1024, the whole figure and halo inside the frame. No text, no logo, no UI.

**B, suit** (suit opening + this)
> midnight-navy fitted armour coat ending at the belt (no tails), ornate gold filigree plates shaped like antique lock
> plates on the chest and on both shoulders, a keyhole cut-out in the centre of the chest plate glowing gold, gold
> rivets along the seams, navy gloves with brass knuckle plates and five clear fingers, navy trousers with gold knee
> plates, dark boots with gold toe caps. Thin glowing gold (#FFC83D) lines in the filigree and round the keyhole. Glow
> colour: #FFC83D.

**C1, `part_key`** (part opening + this)
> one large antique skeleton key, about a forearm long, ornate gold with an open filigree bow shaped like a horned
> skull, a long shaft and a complex toothed bit, worn and scratched, a small glowing gold (#FFC83D) gem in the centre of
> the bow. Lying flat, seen from three-quarter above.

**C2, `part_lock_halo`** (part opening + this)
> a flat round disc of ornate gold metal like the front of an ancient lock, a little wider than a man's shoulders, gear
> teeth all round the outer rim, engraved rings of filigree, a large keyhole cut through its centre glowing gold
> (#FFC83D), the disc thin like a halo, open filigree so light shows through. Seen from the front, slightly turned.

---

# 3. TWIN WORLDS (mythic) · glow: WAKE blue `#3FD0FF` on his left, NIGHTMARE red `#FF2A3A` on his right

The world flip, worn. Split down the middle: his left half is pale WAKE steel lit blue, his right half is cracked
NIGHTMARE black lit red. Two crystals hover over his shoulders; a ring of mirror shards turns behind him and **flips
over every few seconds**, like the world does.

| Part | Floats at | Motion (Claude) |
|---|---|---|
| `part_crystal` (make ONE clear one, Claude colours one blue, one red) | over each shoulder | bob out of step, spin slowly |
| `part_mirror_shard` (make ONE, Claude makes eight) | a ring behind the back | the ring turns; every 6 s it flips 180 degrees |

**A, splash** (attach `survivor_ref_front.png`)
> Premium mythic outfit splash art for a dark horror survival game, like a battle-royale mythic outfit reveal. The
> attached man (same face, hair and build) stands full body, front three-quarter view, in armour split exactly down his
> centre line: his left half pale white steel with glowing ice-blue lines, his right half cracked black armour with
> glowing blood-red lines, the seam between them a jagged crack, a round emblem on the chest half blue half red. Over his
> left shoulder floats a glowing blue crystal, over his right shoulder a glowing red crystal. Behind his back floats a
> large ring of eight sharp mirror shards, the left half of the ring reflecting cold blue light, the right half red.
> The background is split too: cold blue fog on one side, burning red on the other. Cinematic, sharp focus on the face,
> ultra detailed, 3D game render. Landscape 1536x1024, the whole figure and the ring inside the frame. No text, no
> logo, no UI.

**B, suit** (suit opening + this)
> armour split exactly down his centre line from the neck to the feet. His left half (on the right of the front view):
> pale white steel plates over a light grey bodysuit, with glowing ice-blue (#3FD0FF) lines along the plate edges. His
> right half: cracked black plates over a dark red bodysuit, with glowing blood-red (#FF2A3A) lines in the cracks and
> along the edges. The seam between the halves is a jagged crack. A round emblem on the centre of the chest, half blue,
> half red. Matching split gauntlets with five clear fingers and split armoured boots. Glow colours: #3FD0FF and
> #FF2A3A.

**C1, `part_crystal`** (part opening + this)
> one sharp clear quartz crystal as long as a forearm, a six-sided point at each end, a few smaller crystals growing
> from its middle, perfectly clear and colourless with a faint white glow inside. Standing upright.

**C2, `part_mirror_shard`** (part opening + this)
> one long jagged shard of a broken black-framed mirror, as long as an arm, narrow and pointed like a blade, its glass
> face reflective silver, a thin strip of ornate black iron frame along one edge. Seen from three-quarter front.

---

# 4. MAZE ARCHITECT (mythic) · glow: maze teal `#2FFFD0`

He drew the maze. Weathered stone armour carved with labyrinths that light up teal; three maze cubes orbit him; a
stone maze disc turns behind his head like a halo.

| Part | Floats at | Motion (Claude) |
|---|---|---|
| `part_maze_cube` (make ONE, Claude makes three sizes) | orbiting at chest height | orbit, each cube tumbles slowly |
| `part_maze_disc` | behind the head | turns slowly; its lines light up from the middle out |

**A, splash** (attach `survivor_ref_front.png`)
> Premium mythic outfit splash art for a dark horror survival game, like a battle-royale mythic outfit reveal. The
> attached man (same face, hair and build) stands full body, front three-quarter view, in armour of weathered grey stone
> plates carved all over with labyrinth patterns whose grooves glow teal, over a dark charcoal bodysuit, a stone collar,
> stone gauntlets and boots. Three stone cubes of different sizes, each face carved with a glowing teal maze, orbit
> around his chest. Behind his head floats a flat round stone disc carved with a circular labyrinth glowing teal. Dust and
> small stone chips hover in the air around him. Background: towering dark maze walls in fog, teal rim light, cinematic,
> sharp focus on the face, ultra detailed, 3D game render. Landscape 1536x1024, the whole figure and the disc inside
> the frame. No text, no logo, no UI.

**B, suit** (suit opening + this)
> armour of weathered dark grey stone plates over a fitted charcoal bodysuit: a stone chest plate, stone shoulder plates
> kept close to the shoulders, stone forearm guards, stone knee plates and heavy stone-plated boots, a low stone collar
> around the neck. Every plate is carved with thin labyrinth lines whose grooves glow teal (#2FFFD0). Charcoal gloves
> with five clear fingers and small stone plates on the backs of the hands. Glow colour: #2FFFD0.

**C1, `part_maze_cube`** (part opening + this)
> one weathered dark grey stone cube with chipped corners, each of its six faces carved with a different square
> labyrinth whose grooves glow teal (#2FFFD0). Seen from three-quarter above so three faces show.

**C2, `part_maze_disc`** (part opening + this)
> a flat round disc of weathered dark grey stone, a little wider than a man's shoulders and as thin as a plate, carved
> with a circular labyrinth from the rim to the centre whose grooves glow teal (#2FFFD0), a small rune circle in the
> very centre, chipped edges. Seen from the front, slightly turned.

---

# 5. FROST WRAITH (event: Frozen Nightmare) · glow: frost cyan `#9FF3FF`

Sold only while the Frozen Nightmare runs. Frosted silver armour grown over with ice; a crown of icicles floats above
him; three great ice shards circle behind his back like a broken wing; snow and cold mist round his feet (code).

| Part | Floats at | Motion (Claude) |
|---|---|---|
| `part_icicle_crown` | above the head | turns slowly; frost glints |
| `part_ice_shard` (make ONE, Claude makes three) | behind the back | circle slowly, tilt, catch the light |

**A, splash** (attach `survivor_ref_front.png`)
> Premium mythic outfit splash art for a dark horror survival game, like a battle-royale mythic outfit reveal. The
> attached man (same face, hair and build, frost on his eyebrows) stands full body, front three-quarter view, in frosted
> silver-blue armour with short ice crystals growing from the shoulders and forearms, a high frosted collar, white-blue
> bodysuit, ice-crusted boots, pale cyan light glowing in the cracks of the ice. A crown of seven long icicles floats in a
> ring above his head. Three huge jagged ice shards circle slowly behind his back like the bones of a frozen wing. Snow
> falls, cold mist rolls round his feet, his breath shows. Dark frozen maze background, icy cyan rim light, cinematic,
> sharp focus on the face, ultra detailed, 3D game render. Landscape 1536x1024, the whole figure inside the frame. No
> text, no logo, no UI.

**B, suit** (suit opening + this)
> frosted silver-blue armour over a fitted white-blue bodysuit: a frosted chest plate, shoulder plates with short ice
> crystals growing from them (shorter than a hand), forearm guards crusted with ice, a high frosted collar that leaves the
> face clear, ice-crusted knee plates and boots, silver gloves with five clear fingers. Pale cyan (#9FF3FF) light glowing
> in the cracks of the ice and along the plate edges. Glow colour: #9FF3FF.

**C1, `part_icicle_crown`** (part opening + this)
> a crown without a band: seven long sharp icicles standing in a ring, pointing up and slightly outward, joined at the
> base by a thin ring of clear blue ice, frosted surfaces, pale cyan (#9FF3FF) light inside the ice. Seen from slightly
> above.

**C2, `part_ice_shard`** (part opening + this)
> one huge jagged shard of clear blue glacier ice, as long as a man's arm, narrow and curved like a blade, frost on its
> edges, cracks inside glowing pale cyan (#9FF3FF). Seen from three-quarter front.

---

# 6. BLOOD MOON REAPER (event: Blood Moon) · glow: crimson `#FF1E3C`

Sold only while the Blood Moon runs. Black assassin armour with crimson trim; a giant crimson crescent hangs in the air
behind him; a broken iron halo tilts over his head; red mist and petals drift round him (code).

| Part | Floats at | Motion (Claude) |
|---|---|---|
| `part_crescent` | behind the back, points up | rocks slowly, glows and dims like a heartbeat |
| `part_broken_halo` | tilted above the head | turns slowly, wobbles |

**A, splash** (attach `survivor_ref_front.png`)
> Premium mythic outfit splash art for a dark horror survival game, like a battle-royale mythic outfit reveal. The
> attached man (same face, hair and build) stands full body, front three-quarter view, in sleek black leather and plate
> assassin armour with crimson trims and glowing crimson lines, a high black collar, a crimson crescent moon emblem on
> the chest, black gloves with crimson fingertips, black armoured boots. Behind his back floats a giant crimson crescent
> moon, points up, wider than his shoulders, glowing, its surface cracked like old stone. Above his head floats a tilted
> broken halo of black iron with a jagged gap. Red mist and dark red petals drift around him. A huge red moon in a
> black sky behind, crimson rim light, cinematic, sharp focus on the face, ultra detailed, 3D game render. Landscape
> 1536x1024, the whole figure and the crescent inside the frame. No text, no logo, no UI.

**B, suit** (suit opening + this)
> sleek black leather bodysuit with black armour plates on the chest, shoulders (kept close), forearms, thighs and knees,
> crimson trim along every plate edge, a crimson crescent moon emblem on the chest, a high black collar that leaves the
> face clear, black gloves with crimson fingertips and five clear fingers, black armoured boots. Thin glowing crimson
> (#FF1E3C) lines along the trims and the emblem. Glow colour: #FF1E3C.

**C1, `part_crescent`** (part opening + this)
> a giant crescent moon made of cracked dark red stone, a little taller than a man's torso, its two points sharp and
> curved, deep cracks across its face glowing crimson (#FF1E3C), the inner edge sharpened like a blade. Seen from the
> front, standing on its back with both points up.

**C2, `part_broken_halo`** (part opening + this)
> a thin ring of rough black iron about as wide as a man's shoulders, with a jagged broken gap in it, small spikes
> along the outer edge, a thin glowing crimson (#FF1E3C) line running round the inside of the ring. Seen from slightly
> above at an angle.

---

## What Claude builds when an outfit lands

- The suit fitted to the Survivor (above) and sold at the Altar as an outfit for him, with a **MYTHIC** rim on its
  row and the splash art cut to the row's card. Event ones are sold only while their event runs. Before showing you,
  Claude renders it through the kip-up, idle, walk, sprint, kneel and reach and checks that nothing pokes through or
  stretches.
- The floating parts: hung in the air near their bone, with the hover, spin and orbit in the tables, the glow colour
  made to shine and pulse, plus the code particles (embers, gold dust, stone chips, snow, petals). They show wherever the
  body does: the lobby, the profile, the VERSUS room, the Devil Cams, the race ghost.
- Each part cut to phone size (a few thousand triangles) so the lobby stays smooth on Android.

## Don't make yet

- Capes, coat tails, long hair, chains that hang: no cloth physics, they would stretch.
- Helmets that cover the face: the lobby's close-ups sell the face.
- Weapon skins: the game has no weapons.
