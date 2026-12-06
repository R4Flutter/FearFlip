# Asset prompts: strike, jump, dodge (6 Dec 2026)

The new fight moves work today with stand-ins (a code-built club, borrowed sounds). Each file below replaces its
stand-in the moment it lands at the path given; nothing else needs changing. Rules: `godot/plans/17-devils-agents.md` §7.

## 1. The stick (model)

**File:** `godot/assets/models/weapon_stick.glb`. Grip at the origin, the shaft up +Y, about 0.9 m long, under 3k
triangles, one 1K texture (WEBP if it comes through Blender 5.3).

**Image prompt (front view on plain grey, then Tripo):**

> A crude survival club made from a splintered branch of dark old wood, about 90 cm long, thicker and knotted at the
> striking end with the bark half torn off, the head charred black with faint glowing ember cracks, the handle wrapped
> tightly in dirty cloth strips and frayed rope. Hand-made, worn, heavy. Isolated object, straight vertical, three-quarter
> view, plain neutral grey background, soft even studio light, realistic PBR materials, game asset.

If you'd rather have a blade, swap the first sentence for: "A short rusted iron sword, notched and pitted, a cloth-wrapped
grip, the edge darkened with soot". Keep the rest.

## 2. Sounds (ElevenLabs sound effects, about 1 s each)

Each goes in `godot/assets/audio/`, MP3.

| File | Prompt | Stand-in today |
|---|---|---|
| `sfx_stick_swing.mp3` | Fast heavy wooden club swung through the air, a deep short whoosh, close to the microphone, no impact, 0.4 seconds | map close, pitched up |
| `sfx_stick_hit.mp3` | A thick wooden club smashing into a creature's bony chest, a hard crack of wood on bone with a wet thud, short and punchy, cinematic | floor crack |
| `sfx_agent_burn.mp3` | A demonic creature's body crumbling into burning ash, crackling embers and a fading hiss, a low dying rasp underneath, 1.5 seconds | claw scrape, pitched down |
| `sfx_jump.mp3` | A person leaping up quickly in a stone corridor, a short sharp breath and a scuff of boots pushing off stone | gasp |
| `sfx_land.mp3` | Boots landing hard on a stone floor after a jump, a heavy thud with grit, close perspective | footstep, pitched down |
| `sfx_devil_leap.mp3` | A huge demon gathering itself to pounce, a guttural rising snarl that breaks into a roar, claws scraping stone, behind the listener | Devil wakes, pitched up |
