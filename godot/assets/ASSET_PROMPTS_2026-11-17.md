# FearFlip 3D — asset prompts, 17 Nov 2026 (act title cards)

The floor title card (`main.gd::_show_floor_card`) now shows **ACT I · AWAKENING · FLOOR 1 / 10** as styled text.
Drop a painted title here and it replaces the big act name by itself; no code change needed.

**Where:** `godot/assets/images/hud/title_act_<n>.png`
**Size:** 1200 x 404 px, PNG with a transparent background (the same canvas as `title_paused.png`).
**Shown at:** 520 x 170 in the middle of the screen, top third, over a dark maze.

**Style line (paste into every prompt):**
> Gothic horror game title lettering, the single word or words centred, heavy carved metal letters (aged bone and
> tarnished silver) with glowing molten cracks inside them, small thorny spikes and a few embers around the edges, dark
> outline, strong rim light, high contrast, readable at small size, isolated on a fully transparent background, no
> backdrop, no frame, no extra text, no watermark. Match the look of the game's PAUSED and ALL KEYS FOUND titles.

| File | Words | Accent (the glow inside the cracks) |
|---|---|---|
| `title_act_1.png` | AWAKENING | cold moonlight blue |
| `title_act_2.png` | HUNTED | blood red |
| `title_act_3.png` | MIND BREAK | violet, letters slightly split and offset like a fracture |
| `title_act_4.png` | PRECISION HELL | ember orange |
| `title_act_5.png` | THE BREAKER | deep crimson, chains on the ends |
| `title_act_6.png` | THE ABYSS | bruised purple, letters fading into black smoke at the bottom |

**Rules learned from earlier rounds**
- Real transparency, not a painted checkerboard (three of the 21 Oct deliveries had one and had to be cut by hand).
- Keep the words fully inside the canvas with ~40 px of empty margin all round; no ornaments wider than the words.
- One title per file; spelling exactly as in the table, all capitals.
