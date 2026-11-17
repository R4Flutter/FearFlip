# FearFlip 3D: outfits round (22 Oct 2026)

Clothes that swap on your one body, as in BGMI: **one base body with one skeleton**, and every outfit piece fitted to
that same body and skeleton. Tripo makes the shapes. Claude fits them to the body in Blender (weights, physics bones,
size) and builds the wardrobe in the game. This file holds only the outfit round; `ASSET_PROMPTS_2026-10-21.md` still
lists the other missing art.

| Part | What | You make | File |
|---|---|---|---|
| 1 | Base body: the one body every outfit goes on | 1 concept sheet, 1 Tripo model, **rigged** | `body_base.glb` |
| 2 | Outfit "Survivor": today's hero, cut into pieces | 1 concept sheet, 1 Tripo model, no rig | `outfit_survivor.glb` |
| 3 | Outfit "Exorcist": a long coat that swings | 1 concept sheet, 1 Tripo model, no rig | `outfit_exorcist.glb` |
| 4 | Gear: hard items that ride on one bone | 2 concepts, 2 Tripo models, no rig | `gear_gasmask.glb`, `gear_backpack.glb` |

**Make Part 1 first and send it before the rest.** Every outfit is drawn over its concept sheet, and Claude checks its
rig before you spend credits on outfits.

## Rules (learned from today's hero)

1. **The hands never touch the body or the clothes.** `character2withrig.glb` was made with its hands resting on the
   jacket hem, so Tripo fused them together: raise an arm and the hem stretches like rope (the game cuts it apart at
   load to hide that). Every concept here is a strict A-pose with a hand's width of air between each hand and the
   body, and air between the legs.
2. **Every outfit concept is an edit of the base concept sheet**, never a fresh drawing: same person, pose, arm angle,
   camera, scale and light. That is what makes the pieces fit the body.
3. **Same Tripo settings for Parts 1-3** (table below). Change nothing between them.
4. **Only the base body is rigged**: Biped, skeleton preset **Mixamo** (the game's animation code drives the Mixamo
   bone names). Outfits and gear get no rig; Claude moves every piece onto the base skeleton.
5. **Outfits come out in parts** (Generate in Parts, or Segment afterwards), so jacket, scarf, gloves, trousers and
   boots are separate pieces.
6. **Clean clothing edges**: sleeves end at a clear line, the top ends at the belt, trousers end inside the boots, and
   loose cloth hangs straight down (no wind, no flutter). Claude gives it physics later; a cloth shape modelled
   mid-flutter can't swing back to rest.
7. **Exact file names.** GLB (FBX is fine if Tripo only offers that). Drop the files in
   `C:\flutter projects\fearflipgame\godot\assets\new_assets\outfits\` and tell Claude.

Style line (already inside every prompt): semi-realistic anime-inspired dark horror hero, matching
`images/menu/menu_hero.png`.

### Tripo settings

| Setting | Base body | Outfits | Gear |
|---|---|---|---|
| Input | Multiview: the 4 views | Multiview: the 4 views | Image to 3D: the one concept |
| Model | newest in the list | same as the base | same |
| Topology | Quad, if offered | Quad, if offered | Smart Low Poly, if offered |
| Face limit | 20,000 | 40,000 (Claude cuts each piece) | 5,000 |
| Generate in Parts | off | **on** (or Segment afterwards: Balanced) | off |
| Texture | on, PBR | on, PBR | on, PBR |
| Rig | **Biped, Mixamo** | none | none |
| Export | GLB | GLB | GLB |

Tripo renames things between versions. If a setting isn't on your screen, skip it: Claude can remesh, cut and split in
Blender. Put each view in the matching Multiview slot (the slot icons show which side is which).

---

# 1. BASE BODY

**`body_base.glb`**: the hero from `menu_hero.png` in a plain tight base layer, A-pose, rigged. About 1.75 m tall (the
game resizes it anyway). He keeps his own messy hair; hairstyles come later.

**Step 1: the concept sheet** `concept_body_base.png`, wide 2:1 (e.g. 2048x1024). In your image tool, attach
`godot/assets/images/menu/menu_hero.png` so the face and hair match.
> Character model reference sheet for a 3D game: the same young man shown four times side by side, all at exactly the
> same scale and height, evenly spaced: front view, left side view, back view, right side view. Use the attached
> picture for his face, his messy spiky dark hair and his slim athletic build. Strict A-pose in every view: standing
> straight, arms straight and angled 45 degrees down and away from the body, a clear gap of a hand's width between each
> hand and the hips, hands open and relaxed with the fingers slightly apart, feet shoulder-width apart with a clear gap
> between the legs. Neutral calm face, mouth closed, eyes open, looking straight ahead. He wears only a plain skin-tight
> black short-sleeve T-shirt, plain skin-tight dark grey compression tights down to the ankles and plain black socks;
> bare arms and bare hands; no shoes, no belt, no pockets, no straps, no scarf, no gloves, no logos, no jewelry, no
> accessories, no loose fabric, no folds. Semi-realistic anime-inspired style, dark horror game hero. Flat even studio
> lighting with no shadows and no rim light, orthographic camera at chest height, plain white background, nothing else
> in the picture, no text, no labels.

**Step 2: cut the sheet** into four square images (1024x1024), the figure centred and the same height in each:
`body_front.png`, `body_left.png`, `body_back.png`, `body_right.png`. Or send the sheet and Claude cuts them.

**Step 3: Tripo.** Multiview, the four images in their slots, the "Base body" column above. Before texturing, orbit
the model and check:
- each hand stands clear of the hip (look from below and from the side);
- the fingers are separate, not a mitten (slightly merged is OK);
- there is air between the thighs;
- the face is clean: eyes, nose and mouth not melted;
- the shirt and tights are smooth: no folds, pockets or straps.

Any "no": generate again or fix the concept. That costs less than repairing the model.

**Step 4: rig.** Biped, skeleton **Mixamo**. Play a walk and a run in the preview: armpits, hips and crotch must bend,
not tear, and the hands must follow the wrists.

**Step 5: export** GLB as `body_base.glb`. Keep the concept sheet: Parts 2 and 3 start from it.

---

# 2. OUTFIT "SURVIVOR" (today's hero, in pieces)

**`outfit_survivor.glb`**: the menu hero's own clothes, generated on the base body so each piece fits it. Claude cuts
out five pieces: `top_survivor_jacket`, `neck_red_scarf` (its tail swings with physics), `gloves_survivor`,
`bottom_cargo`, `shoes_combat`.

**Concept** `concept_outfit_survivor.png`: an **edit** of `concept_body_base.png`. Attach the sheet first, then
`menu_hero.png` for the clothes.
> Edit the first attached sheet. Keep everything else exactly as it is in all four views: the same person, face, hair,
> body, A-pose, arm angle, the gap between the hands and the body, the gap between the legs, the camera, the scale, the
> light and the plain white background. Change only his clothes, to the outfit in the second attached picture: a
> short-sleeved dark leather jacket with red trim on the sleeve ends and a small red diamond patch on the left
> shoulder, closed at the front over a black shirt and ending at the belt; a long red scarf wrapped once around the
> neck like a loose hood at the back, with one long tail hanging straight down his back to the waist (no wind, no
> flutter); fingerless black gloves with brown leather bracers on the forearms; a brown leather belt with small
> pouches; dark baggy cargo trousers with big side pockets, the hems tucked into chunky red-and-black combat boots. The
> hands stay a hand's width away from the jacket, the pouches and the trousers. No shoulder strap, no bag, no weapon,
> no flashlight.

**Tripo**: cut the sheet into `survivor_front/left/back/right.png`, then Multiview with the "Outfits" column (Generate
in Parts on, **no rig**). Check: the scarf tail is one strip hanging straight down the back, the jacket ends at the
belt, the hands stand clear, and the boots are separate from the trouser hems. Export GLB as `outfit_survivor.glb`.

---

# 3. OUTFIT "EXORCIST" (the coat swings)

**`outfit_exorcist.glb`**: three pieces: `top_exorcist_coat` (its tails swing with physics), `bottom_black_trousers`,
`shoes_leather_boots`. The long sleeves hide the arms, so this outfit also tests body hiding.

**Concept** `concept_outfit_exorcist.png`: an **edit** of `concept_body_base.png` (attach it).
> Edit the attached sheet. Keep everything else exactly as it is in all four views: the same person, face, hair, body,
> A-pose, arm angle, the gap between the hands and the body, the gap between the legs, the camera, the scale, the light
> and the plain white background. Change only his clothes: a black knee-length priest's coat of worn wool, buttoned
> from a white clerical collar down to the belt line, then falling open below the waist with a deep slit at the back
> and one at each side so the legs move freely, the coat tails hanging straight down (no wind), long sleeves ending at
> the wrists, a frayed hem with a few dark stains; black straight trousers; scuffed black leather boots to mid-shin.
> Bare hands, a hand's width away from the coat. No hat, no bag, no cross, no belt pouches.

**Tripo**: as for Survivor (`exorcist_front/left/back/right.png`, "Outfits" column, no rig). Check from the back view
that the slits are open, not filled in. Export GLB as `outfit_exorcist.glb`.

---

# 4. GEAR (hard items on one bone)

Image to 3D from one concept image (1024x1024, three-quarter view, white background), "Gear" column, no rig. The game
hangs each item on one bone (the mask on the head, the pack on the upper back), and Claude sizes it to the base body.

**`gear_gasmask.glb`**: about 3k triangles, worn over the face (face slot).
> Game asset concept, three-quarter front view: an old military gas mask, dark cracked rubber, two round glass
> eyepieces with dirty brass rims, one round filter canister at the mouth, worn canvas head straps, scratched and
> grimy, dark horror style, semi-realistic. Isolated on a plain white background, even studio lighting, no shadow on the
> background, no head or face inside it.

**`gear_backpack.glb`**: about 4k triangles, 0.45 m tall (back slot). Claude ties its straps to the shoulders and makes
the lantern swing.
> Game asset concept, three-quarter back view: a small worn canvas survival backpack, dark olive with brown leather
> straps and buckles, a rolled grey blanket strapped on top and a small rusty oil lantern hanging from a hook on its
> right side, patched and dirty, dark horror style, semi-realistic. Isolated on a plain white background, even studio
> lighting, no shadow on the background, nobody wearing it.

---

## What Claude does with them

1. **Base body**: checks the rig, then cuts the body into six parts (head, torso, arms, hands, legs, feet). A garment
   hides the part it covers, so skin never pokes through and the hidden part costs nothing to draw.
2. **Each outfit**: lays it over the base body, deletes the generated body and keeps the garments. Each garment gets
   the skin weights of the body under it, so it moves exactly like that skin. Then: pushed a few millimetres off the
   body, made double-sided (no see-through sleeves), cut to budget (top ~8k, trousers ~6k, boots ~3k, scarf ~2k
   triangles) with 1K textures, and exported as one GLB per piece on the base skeleton.
3. **Physics**: short bone chains inside the loose cloth (scarf tail, coat tails, lantern), driven in Godot by
   `SpringBoneSimulator3D`, with capsule colliders on the legs and body so cloth slides over them instead of through.
4. **In the game**: every piece goes on the player's one skeleton (bound by bone name), and the lobby body, the Devil
   Cams, the race ghost and VERSUS show what you wear.

## Fitting it yourself in Blender (optional)

1. Import `body_base.glb` and the outfit GLB. Move and scale the outfit until it sits exactly on the body: feet,
   shoulders and head line up.
2. In the outfit, delete everything that isn't clothing (the body, face and hands).
3. Select a garment and add a **Data Transfer** modifier: Source = the base body mesh, tick Vertex Data, choose Vertex
   Groups, mapping **Nearest Face Interpolated**. Click **Generate Data Layers**, then Apply.
4. Add an **Armature** modifier that points at the base armature, and parent the garment to that armature (keep
   transform).
5. Test in Pose Mode by bending the arms and legs. Fix tears with Weight Paint, Smooth.
6. In each garment material, untick Backface Culling.
7. Export: select the armature and one garment, then File > Export > glTF 2.0 (.glb), Limit to Selected Objects,
   skinning on, animation off. One GLB per piece, named as above.

Never rename, move or re-pose the base bones: every piece must come from the same armature.

## Don't make yet

- **More outfits**: wait until Survivor works in the game, since it proves the fit end to end.
- **Hairstyles and hats**: they need a hair slot and a hat-hair rule. The base keeps the hero's hair for now.
- **Full-body skins** (a whole dressed character, rigged by Tripo, swapped as one): simpler, with no Blender step, but
  there's no mix-and-match, the face drifts a little every time, and every skin brings its own AI weight bugs (like
  today's jacket). Tell Claude if you'd rather go that way: the same concept sheets work for both.
