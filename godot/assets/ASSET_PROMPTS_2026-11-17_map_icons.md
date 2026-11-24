# FearFlip 3D — asset prompts, 17 Nov 2026 (paper map symbols)

The paper map (M) draws its markers in code today: a chest, an arched door, glowing lamp dots, blue ward rings, a
hooded statue, rubble, a floor crack and the Devil. Drop a painted symbol in and it replaces its code drawing by
itself (`minimap.gd::_icon`); no code change needed. Any you skip keep the code drawing.

**Where:** `godot/assets/images/hud/map_icon_<name>.png` (put originals in `godot/assets/new_assets/`, I cut them in)
**Deliver:** 512 x 512 PNG, real transparent background. I trim each one and fit it to **64 x 64** for the map.
**Shown at:** about 50 px on the parchment sheet, inside a maze corridor, next to dark ink walls. So: one bold
silhouette, a thick dark outline, no fine detail that disappears small.

**Style line (paste into every prompt):**
> Small map symbol for a dark gothic horror game's hand-inked parchment map, painted like an icon in an old
> cartographer's atlas or an illuminated manuscript: bold dark-brown iron-gall ink outline (thick, clean, slightly
> rough brush edge), muted watercolour washes, a touch of gold leaf, one strong simple silhouette that still reads at
> 48 px, centred, filling about 85% of a square canvas, isolated on a fully transparent background, no backdrop, no
> parchment behind it, no ground shadow, no text, no letters, no numbers, no frame, no watermark. Same mood as a
> blood-stained demonic map with thorny iron ornaments.

| File | What it marks in the game | Prompt (after the style line) |
|---|---|---|
| `map_icon_box.png` | A key box (some hold a key, some are empty; the game fades it and crosses it out once found empty) | A small sturdy wooden treasure chest seen from the front and slightly above, domed lid, dark iron bands and corner studs, a glowing gold keyhole lock plate at the front, warm brown wood. |
| `map_icon_exit.png` | The exit, still locked (keys not found) | A narrow gothic arched dungeon door seen from the front, dark iron-studded wood, closed, two heavy chains crossing it in an X with a big iron padlock in the middle, a faint red glow in the cracks. |
| `map_icon_exit_open.png` | The exit, open (all keys found) | The same narrow gothic arched dungeon door, now swung open, the broken chains hanging loose, pale green ghostly light pouring out of the doorway, a soft green glow round the arch. Same size and outline as the locked one so they swap cleanly. |
| `map_icon_lamp.png` | A coloured lamp landmark (the game tints it red, green, amber or violet, and makes one kind flicker) | A small hanging iron lantern seen from the front, black wrought-iron cage and hook, its glass panes and the flame inside painted **pure white / very pale grey** (the game colours them), a soft white glow round the glass. No other colour on it. |
| `map_icon_circle.png` | A safe circle (stand in it and the Devil can't take you; the game fades it as its charge runs out) | A round warding circle seen from straight above: two thin concentric rings with six small rune marks between them, a tiny protective sigil in the centre, glowing cold sapphire blue light on dark ink lines. Keep the middle mostly empty. |
| `map_icon_statue.png` | The statue landmark | A small hooded weeping stone statue on a square plinth, seen from the front, praying hands, cracked grey stone with moss in the cracks. |
| `map_icon_debris.png` | The debris landmark (a heap of fallen stone) | A small pile of broken stone blocks and rubble with one cracked skull among them, seen from the front and slightly above, grey-brown stone. |
| `map_icon_crack.png` | A cracked floor trap (it can collapse) | A jagged crack in a stone floor tile seen from straight above, splitting into two forks, glowing ember orange from deep inside the fissure, a few loose chips round it. |
| `map_icon_devil.png` | The Devil, once it's awake and hunting you (the game pulses a red ring behind it) | The Devil's head as a map token, seen from the front: a snarling demon face with two long curved horns, burning eyes, sharp teeth, blood red and black, inside a rough round blood-red seal. Menacing, readable as "the monster" at a glance. |

**Not needed:** the "you are here" arrow (`map_marker.png`, already in), the lamp colours (the game tints one
lantern), the roman numeral glyphs (drawn as text so they match the walls in the maze), the empty-box cross (code).

**Rules learned from earlier rounds**
- Real transparency, not a painted checkerboard. If your generator can't do transparency, use a flat pure magenta
  (#FF00FF) background instead and I'll key it out.
- One symbol per file, nothing touching the canvas edges (~40 px empty margin all round).
- No glow or smoke spreading wider than the object; a wide haze turns into a grey square at 64 px.
- Keep the lamp's glass and flame white: a coloured lantern can't be tinted to the other three colours.
