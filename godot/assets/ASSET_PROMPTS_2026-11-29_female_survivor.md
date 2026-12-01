# FearFlip 3D: a female survivor hero (29 Nov 2026)

The model in `godot/assets/female_character/woman-in-bikini-3d-model-ca7f6d1a.glb` doesn't fit the game. It's a
pin-up body in a bikini, and that risks the age rating on the stores the game ships to. Its long loose hair would
also stretch once rigged. It stays unused. This list makes a second playable hero who sits beside the Survivor: a
young woman in the same plain base layer, so the mythic suits can go on her later.

The game side is ready. A Mixamo-rigged FBX plus two Mixamo clips becomes a new "hero" row in Unlocks, and the Altar's
CHARACTERS section shows it, with no code change.

| Step | What | You make | File |
|---|---|---|---|
| 1 | The face and body, front view | 1 picture | `heroine_front.png` |
| 2 | The four-view sheet | 1 picture | `concept_heroine.png` |
| 3 | The 3D model | 1 Tripo model, **no rig needed** | `heroine_raw.glb` (or `.fbx`) |
| 4 | Mixamo rig + 2 clips | done by you on mixamo.com, after Claude's cut | `heroine.fbx`, `Kip Up.fbx`, `Unarmed Idle.fbx` |

Drop every file in `C:\flutter projects\fearflipgame\godot\assets\female_character\` and tell Claude.

---

## Step 1: the front view first (ChatGPT image / Gemini / any image tool)

Make the front view alone until the face is right. Faces are where 3D tools lose the most detail.

> Full-body front view of a young woman in her early twenties, the hero of a dark horror survival game,
> semi-realistic style like a modern AAA game character render. Face: strong and determined, defined cheekbones,
> straight nose, dark brown eyes, natural dark eyebrows, no make-up, a thin healed scar across the left eyebrow, calm
> focused expression, mouth closed. Hair: dark brown hair pulled back tight into a small high bun close to the head,
> nothing hanging loose, no fringe, no strands over the face or shoulders. Build: lean athletic like a sprinter or a
> climber, toned arms, realistic natural proportions about 7.5 heads tall, modest chest, NOT a pin-up or glamour
> figure. She wears a plain fitted black long-sleeve crew-neck top, slim dark grey compression trousers to the ankles
> and plain black socks; bare hands; no shoes, no logos, no jewellery, no straps, no pockets, no folds, nothing
> revealing. Strict A-pose: standing straight, arms straight and angled 45 degrees down and away from the body, a
> clear gap of a hand's width between each hand and the hips, hands open and relaxed with the fingers slightly apart,
> feet shoulder-width apart with a gap between the legs. Looking straight ahead. Flat even studio lighting, no
> shadows, no rim light, orthographic camera at chest height, plain white background, nothing else in the picture,
> no text.

Regenerate until:
- the face is **sharp** (eyes, nose and mouth crisp) and looks like a survivor, not a model;
- both hands have five clear fingers;
- the hair is a tight bun with nothing on the shoulders;
- the body is athletic and covered, about the same "realism" as the Survivor in the lobby.

## Step 2: the four-view sheet

Attach the front view you picked and ask for the sheet, `concept_heroine.png`, wide 2:1 (2048x1024):

> Character model reference sheet for a 3D game of the attached woman: the same person shown four times side by
> side, all at exactly the same scale and height, evenly spaced: front view, left side view, back view, right side
> view. Keep her face, hair bun, build, clothes, A-pose, arm angle, the gap between the hands and the hips and the gap
> between the legs exactly as in the attached picture. The bun must sit close to the back of the head in the side and
> back views, with no hair on the neck or shoulders. Flat even studio lighting with no shadows, orthographic camera at
> chest height, plain white background, no text, no labels.

Cut it into four 1024x1024 squares with the figure centred and the same height in each (`heroine_front.png`,
`heroine_left.png`, `heroine_back.png`, `heroine_right.png`), or send the sheet and Claude cuts it.

## Step 3: Tripo

| Setting | Value |
|---|---|
| Input | **Multiview**: the four views in their slots (the slot icons show which side is which) |
| Model | newest in the list |
| Face limit | **30,000** (enough for the face and fingers; Claude cuts it to the game's budget) |
| Topology | Quad, if offered. **Smart Low Poly off** (it throws away face and finger detail) |
| Texture | on, **HD / 4K**, PBR. "Texture alignment: original image", if offered |
| Rig | **none**: Mixamo rigs her for free in Step 4 |
| Export | **GLB** (or FBX), texture 4k, as `heroine_raw.glb` |

Before texturing, orbit the model. Any "no" means generate again: that costs less than repairing the model.
- Are the eyes, nose and mouth clean, not melted?
- Does each hand have separate fingers, not a mitten?
- Is there air between each hand and the hip, and between the thighs?
- Is the bun solid and close to the head, with no hair strands on the neck or shoulders?
- Is the top smooth: no folds, pockets or straps?

Send `heroine_raw.glb` to Claude first. **Don't upload the raw Tripo file to Mixamo.** The bikini model was 4.85M
triangles and 126 MB, which Mixamo won't take. Claude sends back `heroine_mixamo.fbx`:
- a single mesh of about 30,000 triangles;
- 2K textures embedded;
- facing front, feet on the floor, about 1.7 m tall;
- already checked with front, side and back renders and a face close-up.

## Step 4: Mixamo (mixamo.com, free with an Adobe account)

1. **Upload Character** → `heroine_mixamo.fbx`. If she shows up lying down or facing away, tell Claude. Don't rotate
   her in Mixamo.
2. Place the markers: **chin, both wrists, both elbows, both knees, groin**. Skeleton LOD: **Standard Skeleton (65)**.
   Then Next and let it rig.
3. Check the preview: the arms swing without pulling the waist, and the bun moves with the head.
4. Download her as **`heroine.fbx`**: FBX Binary, **With Skin**, T-pose / no animation.
5. Download the same two clips the Survivor uses, on **her** rig (search the name, pick it, Download):
   - **`Kip Up`**: FBX Binary, With Skin, 30 fps, no keyframe reduction → `Kip Up.fbx`
   - **`Unarmed Idle`**: FBX Binary, With Skin, 30 fps, no keyframe reduction, tick **In Place** if shown →
     `Unarmed Idle.fbx`

## What Claude does with them

1. Pose tests (walk, sprint, kneel, reach) with stretch measurements in front, side and back renders, and smooths any
   torn weights.
2. Bakes her lobby clips with `tools/retarget_mixamo.py`, as for the Survivor: kip-up once per launch, then idle.
3. Adds a `hero_<name>` row in Unlocks (the Altar's CHARACTERS section). `test_unlocks` checks it has a Mixamo rig,
   an idle and a kip-up.
4. Shows a lobby shot and a face close-up before calling her done.

Later: the mythic suits are fitted to the Survivor's body. Each suit needs a second fit for her
(`tools/fit_outfit.py`), so decide per outfit whether it ships for both heroes.
