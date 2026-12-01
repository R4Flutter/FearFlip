# FearFlip 3D: the season crests (24 Oct 2026)

> **Replaced 30 Nov 2026:** use `ASSET_PROMPTS_2026-11-30_league_crests.md` instead (same file names).

A fresh list for one new thing only: the **tier crests** of the season ladder (plans/14 Phase 1b). Nothing else is
needed for seasons yet. Until a crest lands, the game draws a stand-in, a dark disc ringed in the tier's colour with the
sub-tier's numeral, so any order works.

| Part | What | Files |
|---|---|---|
| 1 | Tier crests | 7 images |

## Rules (the 21 Oct ones, still true)

1. **Save every file under the exact name given here** (`crest_gold.png`, not a long automatic name).
2. **"Transparent PNG" means a real alpha channel.** If your tool can't do real transparency, ask for **"on a flat
   solid pure green (#00FF00) background, nothing else"** instead, and tell Claude.
3. **One image per prompt.**
4. **No words or numbers in any crest.** The game puts the sub-tier's numeral (V to I) over the crest itself.
5. Drop finished files in `C:\flutter projects\fearflipgame\godot\assets\new_again\` (any folder works) and tell
   Claude, who cuts the game copies into `godot/assets/images/season/`.

Style line (already inside every prompt below): dark fantasy horror, semi-realistic painterly, crimson red + deep violet
+ ember orange, no text, no UI, no watermark.

---

# 1. Tier crests (7 images), `images/season/`

**Generate each 1024x1024, transparent PNG**; Claude ships 256x256. They show small: 30 px on your profile card (at the
avatar's corner, where BGMI shows your tier), larger on YOUR SEASON. So each needs **one bold, readable silhouette** at
thumbnail size, centred, filling about 85% of the square, with no thin details that vanish when small. The seven must
read as one family (the same shield-and-maze base shape), climbing in richness: the metals get brighter and more ornate
tier by tier, then the last three turn from metal to nightmare.

### `crest_bronze.png`: BRONZE
> A heraldic crest emblem for a dark fantasy horror maze game, a small rounded shield of worn dull bronze with a simple
engraved labyrinth pattern in its centre, scratched and tarnished, faint ember glow in the engraving, bold readable
silhouette for a tiny icon, centred, transparent background, dark fantasy horror, semi-realistic painterly, crimson red
+ deep violet + ember orange accents, no text, no numbers, no UI, no watermark

### `crest_silver.png`: SILVER
> A heraldic crest emblem for a dark fantasy horror maze game, the same rounded shield in cold polished silver with a
sharper engraved labyrinth and two small wing-like flourishes at its sides, faint moonlit glint, bold readable
silhouette for a tiny icon, centred, transparent background, dark fantasy horror, semi-realistic painterly, crimson red
+ deep violet + ember orange accents, no text, no numbers, no UI, no watermark

### `crest_gold.png`: GOLD
> A heraldic crest emblem for a dark fantasy horror maze game, the same shield in rich warm gold with a deep engraved
labyrinth, wing flourishes and a small key crossed behind it, warm ember glow, bold readable silhouette for a tiny icon,
centred, transparent background, dark fantasy horror, semi-realistic painterly, crimson red + deep violet + ember orange
accents, no text, no numbers, no UI, no watermark

### `crest_platinum.png`: PLATINUM
> A heraldic crest emblem for a dark fantasy horror maze game, the same shield in pale platinum with a faint teal sheen,
the labyrinth inlaid in glowing teal lines, wings fuller and a lantern hanging below the shield, bold readable
silhouette for a tiny icon, centred, transparent background, dark fantasy horror, semi-realistic painterly, crimson red
+ deep violet + ember orange accents, no text, no numbers, no UI, no watermark

### `crest_diamond.png`: DIAMOND
> A heraldic crest emblem for a dark fantasy horror maze game, the same shield cut from pale blue crystal like a faceted
diamond, the labyrinth glowing inside the crystal, sharp crystal shards rising behind it like a crown, cold blue light,
bold readable silhouette for a tiny icon, centred, transparent background, dark fantasy horror, semi-realistic
painterly, crimson red + deep violet + ember orange accents, no text, no numbers, no UI, no watermark

### `crest_nightmare.png`: NIGHTMARE
> A heraldic crest emblem for a dark fantasy horror maze game, the same shield turned dark obsidian and blood red,
cracked open with red light bleeding through the labyrinth lines, thorned black wings, dripping red glow, menacing,
bold readable silhouette for a tiny icon, centred, transparent background, dark fantasy horror, semi-realistic
painterly, crimson red + deep violet + ember orange, no text, no numbers, no UI, no watermark

### `crest_minotaur.png`: MINOTAUR (the top of the ladder)
> A heraldic crest emblem for a dark fantasy horror maze game, the same shield crowned by the great curved horns of a
minotaur, deep violet obsidian with the labyrinth burning in violet and ember light, a horned skull silhouette set into
the shield, majestic and terrifying, the most ornate of a set of seven crests, bold readable silhouette for a tiny icon,
centred, transparent background, dark fantasy horror, semi-realistic painterly, crimson red + deep violet + ember
orange, no text, no numbers, no UI, no watermark

## Don't make yet

- **Labyrinth Lord**, the top 1%: it comes with the server-checked ladder (plans/14 Phase 2).
- Lantern, seal and Ward icons, and season banners: the game shows them in words for now. They get prompts the round the
  code has a place for them.
