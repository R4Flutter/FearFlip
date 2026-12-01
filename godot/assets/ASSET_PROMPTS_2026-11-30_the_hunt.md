# The Hunt: assets to make (30 Nov 2026, plans/15)

All optional. Each file replaces a stand-in as soon as it's there; no code changes. Sounds go in `assets/audio/` as MP3:
mono, peak at -1 dB, and **no silence at the start** (these are timing cues). The shadow, ring, meters, screen edge and
footprints are drawn in code and need no art.

## Sounds

| File | Length | Stand-in now | Prompt |
|---|---|---|---|
| `sfx_hunt_coil.mp3` | 1.0 s | Devil growl, slowed | Huge demon drawing breath and coiling to pounce, low chest growl building steadily, sinew creaking, dry and close, no hit, no music |
| `sfx_hunt_real.mp3` | 0.6 s | Approach sound, sped up | Demon growl snapping up into a rising snarl, claws scraping open on stone, attacking now, dry |
| `sfx_hunt_fake.mp3` | 0.6 s | Bone creak, slowed | Demon growl dying away into a low mocking breath, falling pitch, clearly no attack, dry |
| `sfx_hunt_lock.mp3` | 0.25 s | Claw scrape, sped up | One very short, sharp, bright metallic claw ring, instant start, warning cue |
| `sfx_hunt_dodge.mp3` | 0.3 s | Whoosh made in code | Fast cloth and air whoosh of a body sidestepping, close, dry |
| `sfx_hunt_perfect.mp3` | 0.7 s | Key pickup, lowered | Deep impact swell with a single bright glassy ring on top, heroic and brief |
| `sfx_hunt_hit.mp3` | 0.6 s | Neck grab | Heavy claw slash with a low body thud, brutal, no scream |
| `sfx_hunt_burn.mp3` | 0.8 s loop | Sizzle made in code | Seamless loop of searing hot light on demon skin, sizzle and crackle, steady |
| `sfx_hunt_fear.mp3` | 1.5 s | World flip, slowed | The world turning over: reversed demon roar collapsing into a frightened howl, deep sub drop |
| `sfx_hunt_caught.mp3` | 1.2 s | Devil waking, sped up | Demon shriek of terror cut off as it's torn away into stone, rubble |

`sfx_hunt_coil` is used for real attacks **and** fakes, so it must not hint at which one is coming. Players learn that
from `real` and `fake`, so those two must be easy to tell apart on a phone speaker: one rises, the other falls.

## Pictures (drill tiles)

Use 256x256 transparent PNGs in the same painted style as `ui_icons.png`. The tiles use menu icons now; send me these
and I'll add a slot for each.

| Drill | Picture |
|---|---|
| Duel | Clawed demon hand and a human hand facing off in a stone dead end |
| Route | A maze path with one claw slash across it |
| Fakes | A demon mask, half solid, half smoke |
| Burn | A torch beam searing a horned silhouette |
| Fear | A horned demon running away, one burning footprint behind it |
