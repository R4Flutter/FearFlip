# FearFlip 3D: the post-match ladder's sounds (24 Nov 2026)

A fresh list for one new thing only: the four sounds of the **ladder screen** that plays after a match
(`scripts/league_progress.gd`: VERSUS rounds, the Long Night, the Daily, act endings, the death screen). It already plays
with stand-ins, so nothing waits on these:

| Slot | When it plays | Stand-in until it lands |
|---|---|---|
| `sfx_rank_reveal.mp3` | the crest rises out of the dark | `sfx_flip.mp3`, pitched down, quiet |
| `sfx_rank_tick.mp3` | each point the counter climbs (pitched up as the ring fills) | a code-made bronze ping |
| `sfx_rank_up.mp3` | a promotion: the ring bursts, the crest turns to the new rank | `sfx_sigil.mp3` (the key chime) |
| `sfx_rank_down.mp3` | a demotion: the ring drains, the crest turns down | `sfx_bone_creak.mp3`, pitched down |

The tier crests themselves are already asked for in `ASSET_PROMPTS_2026-10-24.md` (`crest_<tier>.png`); until they land
the screen draws metal shields in code.

1. **Save each file under the exact name above** and drop it in `godot/assets/audio/`. Nothing else to wire.
2. Short and dry: the game adds no reverb. Peak around -3 dBFS, no silence before the hit.
3. Dark fantasy, never sci-fi: struck bronze, old bells, stone, embers. No synth bleeps, no "level up" arcade chimes.

---

### `sfx_rank_reveal.mp3` (about 0.8 s)
> A low cinematic swell rising from silence into a soft metallic shimmer, like a heavy bronze medallion turning in
> candlelight, a faint breath of wind and a distant bell overtone at the end, dark fantasy, restrained, no whoosh
> cliché, no music.

### `sfx_rank_tick.mp3` (about 0.05 s)
> A single tiny dry tick of a small bronze coin tapped on stone, bright but soft, very short, clean attack, no tail,
> suitable for rapid repetition in a counting animation.

### `sfx_rank_up.mp3` (about 1.5 s)
> A triumphant dark fantasy rank-up hit: a deep struck bronze bell layered with a short choir breath and a burst of
> crackling embers, a satisfying low thump on the attack, then a warm shimmering tail, ominous rather than cheerful.

### `sfx_rank_down.mp3` (about 1.0 s)
> A heavy descending dark fantasy hit: cracking old metal and a low dull bell struck once and choked, a short downward
> groan, dust and grit settling, somber and final, no comedy, no "fail" trombone.
