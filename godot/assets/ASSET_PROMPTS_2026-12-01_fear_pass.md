# FearFlip 3D: the Fear Pass and room card (1 Dec 2026)

**Nothing here is missing.** The pass is finished and looks finished. Claude made these pictures from paintings you had
already delivered (`tools/make_pass_art.py`), so each one is an optional upgrade. A new picture saved under the same
name replaces the old one with no code change. Make them in this order and stop whenever you like.

| # | Picture | File | Size | Background |
|---|---|---|---|---|
| 1 | Room card | `images/pass/room_card.png` | 1000x1360, cut to 500x680 | green |
| 2 | Room card emblem (from picture 1) | `images/pass/room_card_emblem.png` | 1024x1024 | green |
| 3 | Tolling Light | `images/cards/tolling_light.png` | 1760x1040, cut to 880x520 | none: full picture |
| 4 | Bell Flash | `images/cards/bell_flash.png` | 1760x1040 | none: full picture |
| 5 | Grave Light, Grave Flash, Dusk Light, Dusk Flash | `images/cards/<name>.png` | 1760x1040 | none: full picture |

Put them all in one folder, `godot/assets/1-DEC-PASS/`. Claude cuts, sizes and imports them.

**Rules for every picture:** no words, letters or numbers (the game writes them). No logos, and nothing that looks like
another game's cards. On green backgrounds, use one flat green (#00FF00), with no green light on the subject and no
shadow on the background.

## 1. Room card
Players see it as a small icon and as a large card, so the shape in the middle has to be clear at 30 px tall.

> A single ornate collectible key card for a dark gothic horror game, seen straight on, tall portrait shape, filling
> the frame with a thin margin. A heavy frame of black iron and worn antique gold, with small thorns, a horned beast
> skull at the top centre and an empty round socket at the bottom centre. Inside, dark cracked red stone with a deep
> crimson glow from behind. In the middle, one large antique-gold key tilted slightly to the left, its handle a horned
> skull with a single red gem. Behind the key, a round gold gear-shaped lock with fine engraving, darker than the key
> so the key stands out. Painted game art, rich metal detail, strong rim light, high contrast. No text, no letters, no
> numbers. Flat solid #00FF00 green background.

## 2. Room card emblem
Attach picture 1 to this prompt so the key and lock match.

> Using the attached card, paint only its key and the round gold gear lock behind it, exactly the same design, colours
> and tilt. Remove the frame, the stone and the glow. Centred, filling most of the square. No text. Flat solid #00FF00
> green background.

## 3. Tolling Light
> First-person view down a long gothic stone corridor, a gloved hand holding an old metal flashlight at the lower left.
> Its beam is warm brass gold, the colour of a church bell just struck, and lights drifting dust and wet flagstones. A
> huge cracked bronze bell hangs in the darkness at the far end. Everything outside the beam is near black. Painted
> game art, cinematic, wide 22:13 picture. No text.

## 4. Bell Flash
> A maze of stone arches and floating rubble being torn upside down by a burst of brass-gold light that rings outward
> in circles, like the sound of a great bell. Bright gold at the centre, deep black at the edges. Painted game art, a
> strong feeling of motion, wide 22:13 picture. No text.

## 5. The other four
Use prompt 3 for the lights and prompt 4 for the flashes, and change only these parts:

| Picture | Colour | Replace the bell with |
|---|---|---|
| Grave Light, Grave Flash | cold teal, like deep well water | a flooded crypt; for the flash, water thrown up by the burst |
| Dusk Light, Dusk Flash | deep violet, the last light before night | a broken window onto a violet sky; for the flash, shards of violet glass |

## The level 40 suit
The Crimson Keywarden needs no new art. It is your Keywarden model with crimson cloth, and the navy original hasn't
changed. A Season 2 suit would need a new design: follow `ASSET_PROMPTS_2026-11-22_mythic_outfits.md`.
