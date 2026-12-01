# FearFlip 3D: the league crests (30 Nov 2026)

The seven league crests, plus one optional crest for later. **This replaces the crest prompts in
`ASSET_PROMPTS_2026-10-24.md`** (plain rounded shields, never made). The file names are the same, so the game needs no
code change: each crest replaces its code-drawn stand-in once Claude has cut it into `godot/assets/images/season/`.

## The look

Your reference sets the bar for metal quality and for how clearly each league beats the last. Its helmet-like shapes
belong to another game, so these crests have their own shape:

- **The gate stone:** every crest has the same tall six-sided stone with a labyrinth carved round its rim.
- **The flip:** the top of the rim is the living world. The bottom is its upside-down nightmare reflection, cracked and
  burning. In NIGHTMARE, the nightmare takes the whole rim.
- **The story:** each league adds one big new shape, so you can tell the crests apart even at 30 px.

| # | League | New shape | File | Background |
|---|---|---|---|---|
| 1 | BRONZE | bare stone, worn and dented | `crest_bronze.png` | green |
| 2 | SILVER | three gate spikes and side blades | `crest_silver.png` | green |
| 3 | GOLD | two giant crossed keys | `crest_gold.png` | green |
| 4 | PLATINUM | open gate doors as wings, teal lantern | `crest_platinum.png` | magenta |
| 5 | DIAMOND | crescent moon and crystal crown | `crest_diamond.png` | magenta |
| 6 | NIGHTMARE | Devil claws, thorns and one burning eye | `crest_nightmare.png` | green |
| 7 | MINOTAUR | gold-tipped horns and a beast skull | `crest_minotaur.png` | green |
| later | LABYRINTH LORD | two skulls, one upside down | `crest_labyrinth_lord.png` | green |

The game draws the V, IV, III, II and I over the crest, so each league from BRONZE to NIGHTMARE needs **one** image, not
five. Their centres must stay dark and empty. MINOTAUR has no numeral, so its skull can fill the centre.

## How to make them match

1. **Make GOLD first**, and retry until you love it. It sets the gate stone for the whole set.
2. **Attach your finished GOLD crest to every other prompt** and add this line at the end:
   `Match the attached crest's gate stone shape, size, camera angle, lighting and painting style. Replace its metal, keys, ruby and thorns with what this prompt describes.`
   For MINOTAUR and LABYRINTH LORD, also add: `Fill the empty centre as this prompt describes.`
   If the prompt asks for magenta, also add: `Use a magenta background, not the attached crest's green.`
3. **Don't attach the reference picture from the other game.** The tool would copy its emblems, which could cause
   copyright or store problems.
4. Shrink each result to about 30 px. If two leagues look alike, retry the weaker one.

## Rules

1. **Save each file under the exact name in the table**, one image per prompt, 1024x1024.
2. **Keep the flat background colour.** Claude cuts it out. PLATINUM and DIAMOND use magenta because green would spoil
   their teal and blue. If your tool makes real transparent PNGs (not a painted checkerboard), replace the last sentence
   with `Transparent background.`
3. **No glow, smoke or sparks outside the crest**, because they leave a coloured edge when cut. The ladder screen adds
   its own glow and sparks.
4. Put the files in any folder and tell Claude where. Claude cuts them, sizes them and checks them at 30, 46 and
   150 px, with the numerals on top.

---

### 1. BRONZE: `crest_bronze.png`

```text
Game league crest emblem for a dark fantasy horror maze game. The core is a tall six-sided gate stone, pointed at the top and bottom with straight vertical sides, inside a thick raised rim carved with a square-cornered labyrinth pattern. Its centre is a plain, smooth, near-black panel, about 40% of the image width, left completely empty. The rim shows two worlds: its upper half is intact, and its lower half is an upside-down nightmare reflection in cracked black iron with ember-red light in the cracks. Lowest of seven tiers. The upper rim is heavy, dull, hammered bronze with brown tarnish, dents and small chips. Two short, blunt bronze brackets are bolted to the sides, and a small rusted keyhole plate sits on the top point. Compact and plain, with almost no ornament and only faint ember light. Single emblem, front view, left-right symmetrical, centred, filling 85% of a square 1024x1024 image. Hand-painted semi-realistic premium game art, bevelled edges, bright highlights, deep shadows, thick bold shapes that read clearly at 30 pixels. No helmet, visor, mask or knight's shield. No text, letters, numbers or watermark. No outer glow, smoke, loose sparks or drop shadow. Flat solid pure green (#00FF00) background, nothing else.
```

### 2. SILVER: `crest_silver.png`

```text
Game league crest emblem for a dark fantasy horror maze game. The core is a tall six-sided gate stone, pointed at the top and bottom with straight vertical sides, inside a thick raised rim carved with a square-cornered labyrinth pattern. Its centre is a plain, smooth, near-black panel, about 40% of the image width, left completely empty. The rim shows two worlds: its upper half is intact, and its lower half is an upside-down nightmare reflection in cracked black iron with ember-red light in the cracks. Second of seven tiers. The upper rim is cold polished silver with dark steel edges and pale moonlit highlights. Three gothic gate spikes rise behind the top point, the middle one tallest, and one short curved steel blade sweeps upward from each side. Sharp, clean and clearly richer than plain bronze, with thin lines of ember light. Single emblem, front view, left-right symmetrical, centred, filling 85% of a square 1024x1024 image. Hand-painted semi-realistic premium game art, bevelled edges, bright highlights, deep shadows, thick bold shapes that read clearly at 30 pixels. No helmet, visor, mask or knight's shield. No text, letters, numbers or watermark. No outer glow, smoke, loose sparks or drop shadow. Flat solid pure green (#00FF00) background, nothing else.
```

### 3. GOLD: `crest_gold.png`

```text
Game league crest emblem for a dark fantasy horror maze game. The core is a tall six-sided gate stone, pointed at the top and bottom with straight vertical sides, inside a thick raised rim carved with a square-cornered labyrinth pattern. Its centre is a plain, smooth, near-black panel, about 40% of the image width, left completely empty. The rim shows two worlds: its upper half is intact, and its lower half is an upside-down nightmare reflection in cracked black iron with ember-red light in the cracks. Third of seven tiers. The upper rim is rich, deep gold with engraved filigree. Two large ornate antique gold keys cross behind the stone in a bold X, their round handles at the upper corners and their toothed ends at the lower corners. A large faceted blood-red ruby sits on the top point between two pointed gold thorns. Warm and regal, with strong ember light. Single emblem, front view, left-right symmetrical, centred, filling 85% of a square 1024x1024 image. Hand-painted semi-realistic premium game art, bevelled edges, bright highlights, deep shadows, thick bold shapes that read clearly at 30 pixels. No helmet, visor, mask or knight's shield. No text, letters, numbers or watermark. No outer glow, smoke, loose sparks or drop shadow. Flat solid pure green (#00FF00) background, nothing else.
```

### 4. PLATINUM: `crest_platinum.png`

```text
Game league crest emblem for a dark fantasy horror maze game. The core is a tall six-sided gate stone, pointed at the top and bottom with straight vertical sides, inside a thick raised rim carved with a square-cornered labyrinth pattern. Its centre is a plain, smooth, near-black panel, about 40% of the image width, left completely empty. The rim shows two worlds: its upper half is intact, and its lower half is an upside-down nightmare reflection in cracked black iron with ember-red light in the cracks. Fourth of seven tiers. The upper rim is pale brushed platinum with antique gold edges, and its labyrinth lines are inlaid with glowing teal. Two heavy gothic iron gate doors, trimmed in platinum, stand open behind the stone like a pair of wings, with thick bars and pointed outer tips. A small ornate lantern holding a bright teal flame crowns the top point. Elegant and haunted. Single emblem, front view, left-right symmetrical, centred, filling 85% of a square 1024x1024 image. Hand-painted semi-realistic premium game art, bevelled edges, bright highlights, deep shadows, thick bold shapes that read clearly at 30 pixels. No helmet, visor, mask or knight's shield. No text, letters, numbers or watermark. No outer glow, smoke, loose sparks or drop shadow. Flat solid pure magenta (#FF00FF) background, nothing else.
```

### 5. DIAMOND: `crest_diamond.png`

```text
Game league crest emblem for a dark fantasy horror maze game. The core is a tall six-sided gate stone, pointed at the top and bottom with straight vertical sides, inside a thick raised rim carved with a square-cornered labyrinth pattern. Its centre is a plain, smooth, near-black panel, about 40% of the image width, left completely empty. The rim shows two worlds: its upper half is intact, and its lower half is an upside-down nightmare reflection in cracked black iron with ember-red light in the cracks. Fifth of seven tiers. The upper rim is cut from faceted ice-blue diamond set in dark steel, with cold light glowing inside its labyrinth lines. A large pale silver crescent moon curves beneath and behind the stone, both tips pointing up. Five big diamond shards rise above the stone between the tips like a crown, the middle one tallest. Glossy facets, crisp white highlights, cold and precious. Single emblem, front view, left-right symmetrical, centred, filling 85% of a square 1024x1024 image. Hand-painted semi-realistic premium game art, bevelled edges, bright highlights, deep shadows, thick bold shapes that read clearly at 30 pixels. No helmet, visor, mask or knight's shield. No text, letters, numbers or watermark. No outer glow, smoke, loose sparks or drop shadow. Flat solid pure magenta (#FF00FF) background, nothing else.
```

### 6. NIGHTMARE: `crest_nightmare.png`

```text
Game league crest emblem for a dark fantasy horror maze game. The core is a tall six-sided gate stone, pointed at the top and bottom with straight vertical sides, inside a thick raised rim carved with a square-cornered labyrinth pattern. Its centre is a plain, smooth, near-black panel, about 40% of the image width, left completely empty. The nightmare has taken both halves of the rim: jagged black obsidian split by blood-red light, with one last sliver of pale silver surviving at the top point. Sixth of seven tiers. Three huge hooked demon claws grip the stone from behind on each side, their sharp tips curling over the rim. Above the stone, one burning red eye with a slit pupil stares out from a crown of thick black thorns. Black obsidian and deep crimson with white-hot red in the deepest cracks. Savage, menacing and much more dangerous than the polished metal tiers. Single emblem, front view, left-right symmetrical, centred, filling 85% of a square 1024x1024 image. Hand-painted semi-realistic premium game art, bevelled edges, bright highlights, deep shadows, thick bold shapes that read clearly at 30 pixels. No helmet, visor, mask or knight's shield. No text, letters, numbers or watermark. No outer glow, smoke, loose sparks or drop shadow. Flat solid pure green (#00FF00) background, nothing else.
```

### 7. MINOTAUR: `crest_minotaur.png`

```text
Game league crest emblem for a dark fantasy horror maze game. The core is a tall six-sided gate stone, pointed at the top and bottom with straight vertical sides, inside a thick raised rim carved with a square-cornered labyrinth pattern. The rim shows two worlds: its upper half is intact, and its lower half is an upside-down nightmare reflection in cracked black iron with violet fire in the cracks. Highest of seven tiers and the most majestic. The upper rim is royal gold over black iron. An ancient minotaur skull in dark bone fills the centre of the stone, its eyes burning ember orange. Two enormous curved bull horns sweep out and up from behind the stone, ridged black at the base, with gold bands and sharp gold tips. They are the widest shape in the set. A large violet gem sits between the horns. Royal, ancient and terrifying. Single emblem, front view, left-right symmetrical, centred, filling 85% of a square 1024x1024 image. Hand-painted semi-realistic premium game art, bevelled edges, bright highlights, deep shadows, thick bold shapes that read clearly at 30 pixels. No helmet, visor, mask or knight's shield. No text, letters, numbers or watermark. No outer glow, smoke, loose sparks or drop shadow. Flat solid pure green (#00FF00) background, nothing else.
```

---

## Optional, for later

The game doesn't show LABYRINTH LORD yet. It needs the server-checked ladder (plans/14 Phase 2). Making its crest
now helps it match the rest.

### LABYRINTH LORD: `crest_labyrinth_lord.png`

```text
Game league crest emblem for a dark fantasy horror maze game. The core is a tall six-sided gate stone, pointed at the top and bottom with straight vertical sides, inside a thick raised rim carved with a square-cornered labyrinth pattern. A legendary emblem above every normal tier, designed like a playing card so its outline looks the same when turned upside down. Two crowned minotaur skulls meet at the middle of the stone. The upper skull is upright, in pale bone and royal gold with ember-orange eyes. The lower skull is upside down, in black obsidian and crimson with violet eyes. Four great gold-tipped horns sweep out to the four corners, and tall crown spikes point straight up and straight down. A large gem, half crimson and half violet, glows where the skulls meet. The upper rim is radiant gold, and the lower rim is cracked obsidian lit by violet and crimson fire. Single emblem, front view, left-right symmetrical, centred, filling 85% of a square 1024x1024 image. Hand-painted semi-realistic premium game art, bevelled edges, bright highlights, deep shadows, thick bold shapes that read clearly at 30 pixels. No helmet, visor, mask or knight's shield. No text, letters, numbers or watermark. No outer glow, smoke, loose sparks or drop shadow. Flat solid pure green (#00FF00) background, nothing else.
```
