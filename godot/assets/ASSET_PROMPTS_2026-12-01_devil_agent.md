# FearFlip 3D: the Devil's Agent (1 Dec 2026)

A smaller demon that digs up through the floor, breaks out of walls or attacks from behind. One body does all three.

| | The Devil (in the game now) | The Agent |
|---|---|---|
| Height | about 2.5 m | about 2.0 m |
| Outline | long red tendrils, huge body | **no tendrils**, lean, big digging forearms and claws |
| Colour | crimson | pale bone-ash plates on charcoal, thin crimson cracks |
| Face | smooth pointed mask, glowing V | smooth cracked mask, **one glowing vertical slit** |

The pale mask and plates should be easy to spot in a torch beam. Having no tendrils also avoids the problem that made
the Devil's arms stretch: its tendrils were fused to its limbs.

Put every file in `C:\flutter projects\fearflipgame\godot\assets\devil_agent\` and tell Claude. The Devil reference
picture, `devil_reference.png`, is already there.

Don't add the word "agent" to the prompts: image tools may draw a man in a suit.

## Step 1: front view

Attach `devil_reference.png`. Portrait, 1024x1536 or larger. Save as `agent_front.png`.

> Full-body front view character concept of an original lesser demon for a dark fantasy horror game, made as a clean
> reference for a 3D model. Use the attached demon only for its material: hard, bark-like layers of sinew and sharp,
> organic armour. Do not copy its body, face, colour or tendrils. This is a smaller, faster creature that digs through
> stone. Semi-realistic, high-end modern game character quality, sharp sculpted detail.
> Head: a smooth, eyeless, bone-white mask like cracked stone, narrow at the chin, with one thin glowing crimson
> vertical slit down the middle from forehead to chin. No eyes, nose or mouth. Four short, broken, blunt horns sweep
> back close to the skull.
> Body: about 2 metres tall, lean and wiry with human proportions, broad bony shoulders, a narrow waist and a visible
> ribcage. Dark charcoal sinew is partly covered by pale bone-ash plates on the chest, shoulders, forearms and shins.
> Thin cracks in the chest and forearms glow deep crimson. Stone dust is worn into the plates.
> Arms: slightly longer than a human's, reaching mid-thigh, with thick, heavy forearms built for digging. Each large
> hand has exactly five separate fingers, each ending in one short, thick, chipped stone claw. Legs: strong, normal
> human knees, not backward-bent animal legs. Feet: solid, each with three short, thick claws.
> Pose: strict symmetrical A-pose, standing upright and not hunched, head facing straight ahead. Arms straight and
> angled 45 degrees down and away from the body, palms facing the body, fingers slightly spread. Leave a clear gap
> wider than a hand between each hand and the thighs. Feet shoulder-width apart, with a clear gap between the legs.
> The whole body is in frame from horns to feet, with space around it.
> Flat, even studio lighting so every part is clear; the red cracks are coloured but cast no light on the body.
> Orthographic camera at chest height, plain light grey background. One creature only. No tendrils, tentacles, wings,
> tail, cape, cloth, hair, chains, weapons, loose or floating parts, long spikes, smoke, fire, blood, rubble, ground
> shadow, scenery, text, logo or watermark.

**Make it again unless all of these are true:**
- It looks frightening even when the picture is very small, and nobody would mistake it for the Devil.
- The face has one vertical slit and no eyes or mouth.
- Each hand has five separate fingers, and nothing touches the thighs.
- There are no tendrils or loose parts, and you can see both feet in full.

## Step 2: four-view sheet

Attach the front view you chose. Wide 2:1, 2048x1024 or larger. Save as `agent_sheet.png`.

> Character model reference sheet for a 3D game showing the exact creature in the attached image four times side by
> side, evenly spaced and at exactly the same scale and height, in this order: front view, the creature's left side
> view, back view, the creature's right side view. Keep the mask, vertical slit, four horns, plates, cracks, five
> clawed fingers on each hand, three claws on each foot, body proportions and colours identical in every view. Design
> the back to match: charcoal sinew, a low ridge of small bone plates along the spine that stays close to the body,
> and pale plates on the shoulder blades. Keep the same strict upright A-pose in every view, with the arms 45 degrees
> down to the sides. In the side views, the arms naturally overlap the body; do not move them forwards or backwards.
> Full body in every view. Flat, even studio lighting, no shadows, orthographic camera at chest height, plain light
> grey background. No tendrils, loose parts, smoke, extra creatures, text, labels or watermark.

Check that the horns, plates and claws match in all four views. Claude can cut the sheet into four pictures.

## Step 3: 3D model (Tripo)

Use the same steps as the hero:

| Setting | Value |
|---|---|
| Input | **Multiview**, with each view in its matching slot |
| Face limit | **30,000** (Claude reduces it for phones) |
| Topology | Quad, if offered. **Smart Low Poly off** |
| Texture | HD / 4K, PBR |
| Rig | **Biped**, skeleton **Mixamo** |
| Export | **FBX**, preset **Mixamo**, skeleton on: `devil_agent.fbx` |

Before rigging, check that the fingers are separate, the hands are clear of the thighs, there's a gap between the legs,
and the mask's slit is clean. After rigging, play a walk and a run: the shoulders and hips must bend without tearing.

Tripo's free plan didn't allow export when checked on 22 Nov 2026. If you can export only the model without a rig, rig
it for free on mixamo.com and download the FBX **with skin**. Keep the finger bones: the claws need them.

Claude will then reduce the model, test its poses for stretching, make the cracks glow in the game and animate it
climbing out of the floor, breaking out of walls, charging and stumbling. You don't need separate pictures for those.
