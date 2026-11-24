# FearFlip 3D: the hero, take 2, and his outfits (22 Nov 2026)

The Tripo fighter that's in the game now (`body_base.glb`) looks rough up close: it was a 6k-face text-to-3D model, so
the hands are blocky, the build is a bodybuilder's and the face is soft. A better model needs a better **picture** to
start from. The game side is already done: any Mixamo-rigged FBX goes through `tools/retarget_mixamo.py`, gets the lobby
clips (idle, terrified) and drops in with no code change.

| Part | What | You make | File |
|---|---|---|---|
| 1 | The hero: one handsome body in a plain base layer | 1 concept sheet, 1 Tripo model, **rigged** | `hero_v2.fbx` |
| 2 | Skins: the same body repainted (cheap, no fitting) | 1 texture prompt each | `skin_<name>.fbx` |
| 3 | Clothes: real 3D jackets, trousers, boots (mix and match) | 1 concept each, 1 Tripo model each, no rig | `outfit_<name>.glb` |
| 4 | Gear: masks, backpacks (sit on one bone) | 1 concept each, 1 Tripo model each | `gear_<name>.glb` |

**Make Part 1 first and send it.** Parts 2-4 are built on it. Claude renders the reference sheet for Part 3 from your
new hero, so the clothes fit his exact body.

Drop every file in `C:\flutter projects\fearflipgame\godot\assets\male_charcter\` and tell Claude.

Tripo note: on the free plan Export opens the upgrade screen (seen 22 Nov 2026). You need a paid month (Starter) to
export, and a paid plan is also what lets you sell clothes for the model.

---

# 1. THE HERO

## Step 1: the face first (ChatGPT image / Gemini / any image tool)

Make the front view alone until the face is right. Faces are where 3D tools lose the most, so start with a strong one.

> Full-body front view of a handsome young man in his early twenties, the hero of a dark horror survival game,
> semi-realistic style like a modern AAA game character render. Face: sharp defined jawline, high cheekbones,
> straight nose, dark brown eyes, thick dark eyebrows, light stubble, calm and determined expression, mouth closed.
> Hair: medium-length messy dark brown hair swept back, a few strands over the forehead, kept close to the head (no
> long loose strands). Build: lean athletic like a runner or swimmer, broad shoulders, narrow waist, NOT a bodybuilder,
> realistic proportions about 7.5 heads tall. He wears a plain fitted black crew-neck short-sleeve T-shirt, slim
> dark grey compression pants to the ankles and plain black socks; bare arms and bare hands; no shoes, no logos, no
> jewellery, no straps, no pockets, no folds. Strict A-pose: standing straight, arms straight and angled 45 degrees
> down and away from the body, a clear gap of a hand's width between each hand and the hips, hands open and relaxed
> with the fingers slightly apart, feet shoulder-width apart with a gap between the legs. Looking straight ahead.
> Flat even studio lighting, no shadows, no rim light, orthographic camera at chest height, plain white background,
> nothing else in the picture, no text.

Regenerate until: the face is handsome and **sharp** (eyes, nose and mouth crisp), both hands have five clear
fingers, and the body is lean, not huge.

## Step 2: the four-view sheet

Attach the front view you picked and ask for the sheet, `concept_hero_v2.png`, wide 2:1 (2048x1024):

> Character model reference sheet for a 3D game of the attached man: the same person shown four times side by side,
> all at exactly the same scale and height, evenly spaced: front view, left side view, back view, right side view.
> Keep his face, hair, build, clothes, A-pose, arm angle, the gap between the hands and the hips and the gap between
> the legs exactly as in the attached picture. Flat even studio lighting with no shadows, orthographic camera at chest
> height, plain white background, no text, no labels.

Cut it into four 1024x1024 squares with the figure centred and the same height in each (`hero_front.png`,
`hero_left.png`, `hero_back.png`, `hero_right.png`), or send the sheet and Claude cuts it.

## Step 3: Tripo

| Setting | Value |
|---|---|
| Input | **Multiview**: the four views in their slots (the slot icons show which side is which) |
| Model | newest in the list |
| Face limit | **30,000** (the old hero had 6,000; Claude cuts it to the game's budget) |
| Topology | Quad, if offered. **Smart Low Poly off** (it throws away face and finger detail) |
| Texture | on, **HD / 4K**, PBR. "Texture alignment: original image", if offered |
| Rig | **Biped**, skeleton **Mixamo** |
| Export | **FBX**, preset **Mixamo**, **Export Skeleton on**, texture 4k |

Before texturing, orbit the model. Any "no" means generate again: that costs less than repairing the model.
- Are the eyes, nose and mouth clean, not melted?
- Does each hand have separate fingers, not a mitten?
- Is there air between each hand and the hip, and between the thighs?
- Is the T-shirt smooth: no folds, pockets or straps?

Rig, then play the walk and the run in Tripo's preview: the armpits, hips and crotch must bend, not tear. Export as
`hero_v2.fbx`.

**If Tripo's rig is bad or costs too much:** export the model without the rig (FBX or OBJ) and rig it free on Mixamo
(mixamo.com, Adobe account). Upload it, put the markers on the chin, wrists, elbows, knees and groin, choose the
standard skeleton, and download the FBX "with skin". Its bones have the same names, so it works the same.

## What Claude does with `hero_v2.fbx`

1. Pose tests (walk, sprint, kneel, reach, fists) with stretch measurements; smooths any torn weights.
2. Bakes the lobby clips onto him and swaps him in for the current body: lobby, maze, Devil Cams, race ghost, VERSUS.
3. Renders `concept_body_base.png`, the four-view A-pose sheet that Part 3 starts from, **from the model itself**.

---

# 2. SKINS (repaints: quick wins for the shop)

A skin is the same hero repainted with new clothes printed on. It's the same mesh and skeleton, so it works at once
with no fitting. The catch: nothing hangs loose (no coat tails, no hood), because the silhouette stays the hero's. Good
for the first shop items.

**How:** in Tripo open `hero_v2` → **Texture** again (same settings as Step 3) with one prompt below, check the face is
still his, then rig and export exactly as in Step 3 as `skin_<name>.fbx`.

**`skin_survivor`**
> The same young man, same face and hair. He wears a fitted dark brown leather jacket closed over a black shirt with
> a small red diamond patch on the left shoulder, a red scarf wrapped tight around the neck, fingerless black gloves,
> dark cargo trousers with side pockets and red-and-black combat boots. Worn, a little dirty, horror survivor look.
> Even lighting, no shadows painted on.

**`skin_night_runner`**
> The same young man, same face and hair. He wears a black technical running top with thin glowing red seams, black
> compression trousers with red reflective stripes down the sides, black running shoes and black gloves. Clean, sharp,
> athletic. Even lighting, no shadows painted on.

**`skin_bloodied`**
> The same young man, same face and hair. A torn white T-shirt stained with dried blood and dirt, ripped grey jeans,
> scuffed black boots, bandages wrapped around both forearms, a few scratches on the face. Even lighting, no shadows
> painted on.

---

# 3. CLOTHES (real 3D garments: mix and match)

Real garments sit on the hero and swing (coat tails, scarf), and players mix a jacket from one set with trousers from
another. They need a fitting step in Blender, which Claude does. **Start only after Claude sends
`concept_body_base.png`** (made from your `hero_v2`), because every concept below is an **edit** of that sheet.

**Rules**
1. Attach `concept_body_base.png` first, then any reference picture. Never draw a fresh figure: the same person, pose,
   arm angle, camera, scale and light is what makes the pieces fit.
2. The hands stay a hand's width from the clothes, and loose cloth hangs straight down (no wind, no flutter).
3. Clean edges: sleeves end at a clear line, the top ends at the belt, trousers end inside the boots.
4. Tripo: Multiview with the four cut views, face limit 40,000, **Generate in Parts on** (or Segment afterwards),
   texture HD + PBR, **no rig**. Export GLB as `outfit_<name>.glb`.

**`outfit_survivor`**: Claude cuts out `top_survivor_jacket`, `neck_red_scarf` (the tail swings),
`gloves_survivor`, `bottom_cargo`, `shoes_combat`.
> Edit the first attached sheet. Keep everything else exactly as it is in all four views: the same person, face,
> hair, body, A-pose, arm angle, the gap between the hands and the body, the gap between the legs, the camera, the
> scale, the light and the plain white background. Change only his clothes: a short-sleeved dark leather jacket with
> red trim on the sleeve ends and a small red diamond patch on the left shoulder, closed at the front over a black
> shirt and ending at the belt; a long red scarf wrapped once around the neck, one tail hanging straight down his back
> to the waist (no wind); fingerless black gloves with brown leather bracers on the forearms; a brown leather belt
> with small pouches; dark baggy cargo trousers with big side pockets, the hems tucked into chunky red-and-black
> combat boots. The hands stay a hand's width away from the jacket, the pouches and the trousers. No bag, no weapon.

**`outfit_exorcist`**: `top_exorcist_coat` (the tails swing), `bottom_black_trousers`, `shoes_leather_boots`.
> Edit the attached sheet. Keep everything else exactly as it is in all four views: the same person, face, hair,
> body, A-pose, arm angle, the gap between the hands and the body, the gap between the legs, the camera, the scale,
> the light and the plain white background. Change only his clothes: a black knee-length priest's coat of worn wool,
> buttoned from a white clerical collar down to the belt line, then falling open below the waist with a deep slit at
> the back and one at each side, the coat tails hanging straight down (no wind), long sleeves ending at the wrists, a
> frayed hem with a few dark stains; black straight trousers; scuffed black leather boots to mid-shin. Bare hands, a
> hand's width away from the coat. No hat, no bag, no cross.

**`outfit_hoodie`**: `top_hoodie` (the hood down on the back), `bottom_jeans`, `shoes_sneakers`.
> Edit the attached sheet. Keep everything else exactly as it is in all four views: the same person, face, hair,
> body, A-pose, arm angle, the gap between the hands and the body, the gap between the legs, the camera, the scale,
> the light and the plain white background. Change only his clothes: a dark charcoal zip-up hoodie, zipped to the
> chest, the hood down and resting on his upper back, sleeves ending at the wrists, the hem ending at the hips; slim
> washed black jeans; worn dark red high-top sneakers. Bare hands, a hand's width away from the hoodie. No logos, no
> bag.

---

# 4. GEAR (one hard item on one bone)

Tripo **Image to 3D** from one concept (1024x1024, three-quarter view, white background), face limit 5,000, texture
on, no rig. Claude sizes each piece to the hero and hangs it on its bone.

**`gear_gasmask`** (head):
> Game asset concept, three-quarter front view: an old military gas mask, dark cracked rubber, two round glass
> eyepieces with dirty brass rims, one round filter canister at the mouth, worn canvas head straps, scratched and
> grimy, dark horror style, semi-realistic. Isolated on a plain white background, even studio lighting, no shadow on the
> background, no head or face inside it.

**`gear_backpack`** (upper back; Claude makes the lantern swing):
> Game asset concept, three-quarter back view: a small worn canvas survival backpack, dark olive with brown leather
> straps and buckles, a rolled grey blanket strapped on top and a small rusty oil lantern hanging from a hook on its
> right side, patched and dirty, dark horror style, semi-realistic. Isolated on a plain white background, even studio
> lighting, no shadow on the background, nobody wearing it.

---

## The shop (Claude builds it once the first piece works)

A wardrobe beside the Altar: buy with Fear Shards, then wear. Skins swap the whole body; clothes and gear go on slots
(top, bottom, shoes, neck, face, back). What you wear shows in the lobby, the Devil Cams, the race ghost and VERSUS.

## Don't make yet

- Hairstyles and hats: they need a hair slot and a rule for hats over hair.
- More clothes before `outfit_survivor` works in the game: it proves the fitting end to end.
