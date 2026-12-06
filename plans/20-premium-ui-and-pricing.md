# Plan 20: Premium UI/UX and the ₹4,000-per-download question

Researched 5 Dec 2026 from the live FearFlip 3D code, Steam's own pricing documentation,
storefront price trackers, GameDiscoverCo wishlist-conversion data, MarketYourIndie's
playtime/price study, and published UI teardowns of the games in FearFlip's genre.

This is the companion to `plans/19-steam-business-model.md`. Plan 19 asked "what should we
charge?" and answered **$9.99**. This plan asks the harder question the user actually asked:
**"how do we make ₹4,000+ per download real, and what does a premium UI look like to get
there?"** Where the two disagree, this plan explains the disagreement instead of hiding it.

---

## PART 0 — THE VERDICT (read this first)

**₹4,000 per download is not a price you set. It is a price you earn, and the arithmetic says
you cannot earn it from FearFlip's genre at the price the genre pays.**

Three numbers decide everything. Steam takes 30%, so net = gross × 0.70. The dollar is
₹93.08 (3 Dec 2026, Steam India storefront scrape).

| What the player pays (US/EU) | Gross per copy in ₹ | **Your net per copy in ₹** |
|---|---|---|
| $9.99 | ₹930 | ₹651 |
| $19.99 | ₹1,861 | ₹1,302 |
| $39.99 | ₹3,721 | ₹2,606 |
| $49.99 | ₹4,653 | ₹3,257 |
| $59.99 | ₹5,583 | ₹3,909 |
| $69.99 | ₹6,514 | ₹4,560 |

To net ₹4,000 from a single copy sold at the US/EU price, **you need a $69.99 base price**.
That is the price of a AAA survival-horror title. No game in FearFlip's genre has ever
launched there: The Outlast Trials, the most expensive game in co-op horror, launched at
**$39.99** (₹1,600 in India — the highest price any co-op horror game has ever charged an
Indian player, and 57% below its US price).

The other way in is attach rate. At a $19.99 base (net ₹1,302), you need **₹2,698 more per
download** from add-ons. Even with a paid Fear Pass tier at ₹799 (net ₹559) *and* a ₹999
supporter DLC (net ₹699) both attaching to **40%** of buyers, you land at ₹1,805 — 55% short.
At a (never-seen) 60% attach on both: ₹2,057. Attach rate cannot carry this goal.

### So there are exactly three honest routes

**Route A — Price it like a premium horror title.** $59.99–$69.99, sold as a complete edition
with all seasons, the full campaign, and the cosmetics vault included. Blended across a
realistic mix (25% India at a manually-set ₹4,499, 75% rest-of-world): **$59.99 → ₹3,719
net/download, $69.99 → ₹4,207.** This route works *only* if the content justifies it, and
Part 3 shows FearFlip does not yet.

**Route B — Sell the same game twice at two price points.** $14.99–$19.99 on Steam for the
public release, and a **₹4,000+ "Founders Edition"** at ~$69.99 (₹6,499) that bundles the
campaign, every season, the cosmetics vault, the soundtrack and an artbook, limited to a
capped window. Same build, two SKUs. This is how you collect a premium price from a
conversion of buyers who are used to a $19.99 price point, without pricing the whole game
out of its audience.

**Route C — Volume instead of price.** Keep the price at the genre band and let the units
carry it. At $14.99 gross (₹1,395/copy) a ₹40 lakh gross outcome needs ~2,867 copies; at
$19.99 it needs ~2,150; at $49.99 it needs only 860. Lower price = more copies needed, but
the genre's leaders prove the volume exists (Lethal Company ~10M copies at $9.99).

**Recommendation: Route B, executed as Route C for the first 12 months.** Launch at
$14.99 (above Plan 19's $9.99, justified in Part 3), accumulate reviews and content, then
open a capped Founders Edition at $59.99–$69.99 once the content supports it. Do not launch
at $49.99+ — Part 3 shows it fails the value-per-hour test and the review-score test.

**The uncomfortable truth:** the ₹4,000/download goal and the genre's $8–$20 band are in
direct conflict, because the goal is set by AAA production values (26 median hours, 15–25%
refund tolerance, 30% Steam cut) and the band is set by group-purchase psychology (four
friends must each clear their impulse threshold in the same conversation). You can have
either a premium price or a large audience, and the second one is what Lethal Company,
R.E.P.O., PEAK and Content Warning all chose. Part 5 gives the specific content bar that
makes Route B honest rather than a fantasy.

---

## PART 1 — WHAT "PREMIUM UI" ACTUALLY LOOKS LIKE (the reference bar)

Premium is not decoration. It is **predictable motion, one obvious action, and a settled
visual language**, so that a player who has never seen the screen still knows what to press
in under two seconds and never has to read a paragraph.

### 1.1 The benchmark set

| Game | What to steal from it | What to refuse |
|---|---|---|
| **PUBG Mobile / BGMI** | The lobby's three-zone split (game / social / store), the one giant primary action, the mode tabs beside it, the event centre, the BGM player in the lobby | The clutter. The BGMI community explicitly rejected the PUBG Mobile 4.3 redesign ("cluttered", "chaotic", "resembles the design of many other mobile games") and the older 4.2 lobby was preferred as "simple, clean, ideal for gameplay" |
| **Call of Duty Mobile** | Loadout screen as a hero object, the battle-pass tier ladder as a reward road, operator/collection cards, the post-match reward strip | The notification storm — same complaint, different skin |
| **Dead by Daylight** | The skill-check circle (a shrinking wedge is a beautiful, readable tension device) | Its busy top-bar |
| **Alien: Isolation / Dead Space** | Horror-specific: diegetic UI, no HUD bar, information carried by the flashlight, the hands, the world | The "no UI at all" extreme — FearFlip needs a HUD |
| **Destiny 2** | "The HUD focuses on design being useful first... contextual elements disappear when no longer relevant... a careful color design means necessary information is easy to see and the lack of decoration keeps the player immersed" | Its density |
| **The Long Dark** | Survival stats that read as one visual unit | — |

### 1.2 The nine traits of a premium lobby

1. **One hero.** Exactly one element on screen owns the attention: the character, or the
   one big action. Never two. FearFlip's rule (hero body on the terrace floor, no dais, no
   ring) is already correct.
2. **One primary action.** One big button, bottom-right, one tap to play. Not "PLAY" plus
   "CONTINUE" plus "FREE".
3. **Everything else is a chip.** Secondary destinations are small, icon-led, and live on the
   screen's edges. The player never hunts for them.
4. **Numbers big, words small.** Hierarchy comes from face, weight and colour before size.
   FearFlip's `UiKit` type scale already does this (`TYPE_NUMBER` 40, `TYPE_CAPTION` 14).
5. **Motion is choreographed, not random.** Every transition has a number and a curve.
   Press = scale down 0.94 in 0.1 s. Page = slide 220 px over 0.35 s on a Quint out. Rows
   stagger 30–60 ms. Counters roll over 0.6–0.9 s then pop 1.08.
6. **The screen explains itself in one glance.** Identity (avatar + name + level), state
   (online dot, ring), and value (what the next thing gives you) are visible without
   scrolling or tapping.
7. **No dead space.** An empty region gets art and one line, or the layout collapses around it.
8. **Every list has variety.** Distinct avatars, long names, zero counts, big counts.
   Placeholder sameness makes a real layout look fake.
9. **The interface belongs to the world.** Painted 9-slice plates, not flat boxes next to
   painted art — a code-drawn `StyleBoxFlat` beside a painted plate is the single thing that
   reads as cheap.

### 1.3 Horror-specific: the interface can be a threat

FearFlip is a horror game, and horror interfaces have their own tradition:

- **Alien: Isolation's motion tracker** — the tool you need blinds you to what's in front of
  you. FearFlip already has the equivalent mechanic (the Devil's sound ripples across walls
  with loudness scaled by the sound, the Devil Cam showing the hunter's eyes). Surface it
  in the UI, don't leave it in the code.
- **Silent Hill 2's inventory doesn't pause the game.** Time keeps ticking. Every FearFlip
  menu opened mid-run should cost something.
- **Dead by Daylight's skill check** — a shrinking wedge. Readable in a glance, terrifying.

**Rule for FearFlip:** in-run menus (pause, map, wardrobe) get a live threat layer. Hub
menus (lobby, profile, store) are safe and generous. Never mix the two.

---

## PART 2 — WHERE FEARFLIP LAGS (the audit, from the live code)

Audited against the live tree at `.worktrees/android-landscape` (branch
`feature/godot-3d-android`, commit `c71fa9e`, plus 12 uncommitted modified scripts).

**First, the good news: this is not a beginner's UI.** The design system is real and it is
strong. `UiKit` (573 lines) has 17 public functions, a 3-face type system with 4 shipped OFL
fonts, a 6-step type scale, a `safe_rect` contract so text never overflows a painted plate,
and 60+ painted UI art files in `assets/images/menu/` and `assets/images/hud/`. The lobby
already has a staged intro (fade 1.0 s + zoom 1.12→1.0 over 2.6 s), a logo slam (1.6→1.0 in
0.32 s with a 7.0-strength shake), staggered row slides (48 px, 0.06 s stagger), a PLAY
scale-in on a Back ease (0.7→1.0 over 0.6 s), a heartbeat idle loop on the primary button, a
sweep shader on the primary CTA, and a Parallax/drift-zoom lobby. The Fear Pass screen has 19
tweens and a real reveal flow. The friends drawer has a 0.34 s Quint-out slide with row
stagger. **That is premium-adjacent already.** The gaps below are about *coverage and
consistency*, not about a missing foundation.

### 2.1 The blocker: zero localization

`grep` across `godot/scripts/**` finds **no `TranslationServer`, no `tr()`, no `.translation`
files, no `locale/` directory.** Every player-facing string is a hard-coded English
literal: `main_menu.gd:209-222` (HOW_TO), `main_menu.gd:180-186` (ALTAR_SECTIONS),
`main_menu.gd:187` (STAR_RULES), `friends_drawer.gd:49-58`, `profile_screen.gd:32-36`,
`menu_hub.gd:208-235` (the whole settings copy), `pass_screen.gd`, `death_screen.gd`.

For a $14.99–$19.99 global Steam release this is the single most damaging gap in the
project, and it is a hard blocker for a **premium** price: buyers in Germany, Japan, Brazil,
Turkey, Poland and Russia each pay a different currency and expect their own language. It is
also the cheapest gap to fix relative to its value, and it must land *before* the screen
polish work, or every string touched later gets re-extracted.

Note that `server/versus/src/names.js` already runs English/Hindi/Spanish word lists — the
backend thinks in three languages. The client should too.

### 2.2 Missing premium staples (grep-verified across `godot/scripts/**`)

| Feature | Status | Why it matters at a premium price |
|---|---|---|
| Graphics quality settings | **ABSENT.** `settings.gd` is 105 lines: master/music/sfx/sensitivity/invert/brightness/fullscreen/reduce_flashing/reduce_motion/fov/captions. No quality preset, no resolution scale, no shadow/AA/texture quality, no FPS cap, no UI scale | Every premium launcher has one. Its absence is the single most visible "this is a small game" signal |
| Paid battle-pass tier | **ABSENT.** `season_pass.gd:3` says "one free track … for season 1 only free". No premium-buy button anywhere | The Fear Pass already has a road, rail, missions tab and reveal flow — it's the cheapest place to add a paid track, and paid tiers are what justifies a premium edition |
| Gift-code redemption UI | **ABSENT** (`redeem|promo|code` → 0 hits) | `room_cards.gd` grants weekly rewards but there's no way to type a code. Premium players expect a redeem field |
| Real store / currency purchase | **ABSENT** (`purchase|iap` → 0 hits). The Altar spends soft Fear Shards only | A premium edition's storefront lives here |
| Loadout / inventory / backpack | **ABSENT.** `Unlocks.EQUIP_KINDS` = hero/outfit/torch/light/flash only | The BGMI backpack is a signature screen. A wardrobe with 5 equip slots and no inventory reads thin |
| Achievements (Steam) | **ABSENT** (0 hits). GodotSteam 4.24 is already validated for this | Steam achievements are 2 weeks of work and they are the thing that makes a store page convert |
| Party / voice chat | **ABSENT** | Co-op horror lives or dies on the friend group |
| Leaderboard podium | **ABSENT.** The Long Night board is a single tile (`main_menu.gd:1561`) | A podium is the cheapest "premium" screen to add |
| Daily-reward chest animation | **ABSENT.** The daily is a text list of quests (`menu_hub.gd:43-59`). `treasure_chest.gd` is a 3D maze chest, unrelated | The daily-reward chest is the most-imitated retention screen in mobile |
| Notification / badge system | **ABSENT.** `main_menu.gd:1747` `_notification` is only the OS window-close handler | Red dots on the pass/altar/friends icons are how premium lobbies signal return value |
| In-HUD mission tracker | **ABSENT.** Pass missions live only in `pass_screen.gd:442` | BGMI shows 3 live missions in the lobby |

### 2.3 The flat screens

**`menu_hub.gd` (290 lines) holds five of the game's screens** — Daily, Altar, Mirror,
Archive, Settings — and all five are pure `VBoxContainer` text lists (`menu_hub.gd:118-235`).
No per-row art, no icons, no count-ups, no progress rings. Quest progress is a bare
`"%d / %d"` string (`menu_hub.gd:48`). `_note` uses a raw `Label` with no plate
(`menu_hub.gd:360-363`) so secondary text sits flat on the panel while everything else is
painted. And `menu_hub.gd:337` is a dead branch: `ResourceLoader.exists("hub_entry.png")` is
always true, so the `row_style` path never runs.

This is the biggest single visual gap in the game, and it is fixable with the art that
already ships (`hub_entry.png`, `ui_frame.png`, `hub_*.png` backdrops — all present).

### 2.4 The consistency debt

- **The hero button is built twice.** `main_menu.gd:1429` `_big_button` and
  `death_screen.gd:512` `_big_button` implement the same sweep-shader pattern separately,
  and `death_screen.gd:529` reaches into `MainMenu.SWEEP_SHADER` — one screen reaching
  into another's private constant.
- **Two label builders.** `UiKit.text` (`ui_kit.gd:151`) vs `MainMenu._label`
  (`main_menu.gd:2530`), with *different outline math* — `size/7` at `ui_kit.gd:166` vs
  `size/6` at `main_menu.gd:2548`. `main_menu.gd:2532-2541` also invents a "has lowercase →
  UI_LIGHT" heuristic that `UiKit` has no concept of. Two type systems in one codebase means
  the type scale is really two type scales.
- **265 `add_theme_*_override` calls across 25 files.** `floor_hud.gd:36`,
  `versus_match.gd:10` and `card_choice.gd:8` bypass `UiKit` entirely; `menu_cards.gd`,
  `menu_versus.gd`, `friends_drawer.gd`, `profile_screen.gd`, `wardrobe_screen.gd` all
  hand-roll label styling.
- **Tabs are bespoke.** `main_menu.gd:1653` `_paint_tabs` hand-builds a `StyleBoxFlat` plus
  four colour overrides instead of using `UiKit.chip` — the only tab bar in the game.
- **`ui_corner.png` does not exist.** `UiKit.corners()` (`ui_kit.gd:283`) checks
  `Art.tex(ART + "ui_corner.png")` at `ui_kit.gd:284`, and that file is missing from
  `assets/` entirely, so all 7 call sites (`floor_hud.gd:251`, `floor_endings.gd:392`,
  `gift_card.gd:72`, `main_menu.gd:2082`, `profile_screen.gd:521`, `wardrobe_screen.gd:429`,
  `devil_cam.gd:111`) silently fall back to brass L-brackets. Either ship the art or delete
  the branch.
- **Truncation is inconsistent.** `main_menu.gd:2560` `_fit` (shrink-to-fit + ellipsis) is
  applied 18 times in `main_menu.gd` and 12 times in `profile_screen.gd`, but only 3 times
  in `wardrobe_screen.gd` and 3 in `menu_hub.gd` — long item names in the Altar and Daily
  overflow un-truncated. `UiKit.chip` sets content margins but never shrinks or truncates
  its label, so a long button word (e.g. `"AFTER " + name` at `menu_hub.gd:141`) spills.
- **Modals fade in but not out.** Hub screens fade in over 0.2 s (`main_menu.gd:2435`) but
  close with `queue_free()` and no fade (`main_menu.gd:2476-2488`). A screen that dissolves
  in and blinks out is the cheapest thing in the game to feel.

### 2.5 The missing art

| Slot | File | Status |
|---|---|---|
| Ornate corners | `menu/ui_corner.png` | **MISSING** (7 call sites degrade) |
| UI divider | `menu/ui_divider.png` | ✅ shipped |
| Chip | `menu/ui_button.png` | ✅ shipped |
| Hero button | `menu/ui_play_button.png` | ✅ shipped |
| Row / frame | `menu/ui_frame.png`, `ui_frame_active.png` | ✅ shipped |
| List entry | `menu/hub_entry.png` | ✅ shipped |
| Panel | `hud/hud_plate.png` | ✅ shipped |
| Fonts | `ui.ttf`, `display.woff2`, `ui_regular.woff2`, `lore_italic.woff2` | ✅ all shipped |
| Hub backdrops | `hub_acts / altar / archive / bestiary / daily / guide / mirror / season / settings.png` | ✅ 9 shipped |
| HUD iconography | `hud/icon_*.png` (chest, curse, flip, floor, nightmare, open, shards, wake) | ✅ 8 shipped |
| Title art | `hud/title_*.png` (floor_cleared, act_cleared, keys_found, flipping_time, paused) | ✅ 5 shipped |

**Art is the one area FearFlip is ahead of its price point.** The gap is not more art; it is
art being applied consistently (the `menu_hub.gd` lists) and the code agreeing with itself.

### 2.6 What FearFlip has that the genre leaders don't

Worth stating plainly, because it changes the pricing argument:

- **The Fear Pass** — a battle pass with a reward road, a rail, a missions tab and a reveal
  flow (`pass_screen.gd`, 39 KB, 19 tweens). Lethal Company, R.E.P.O., Content Warning and
  Phasmophobia all ship **no pass, no DLC, no premium currency**. FearFlip's only premium
  machinery is already built.
- **The post-match league ladder** (`league_progress.gd`) with a crest that rises, a ring
  that fills, promote/demote animation, SKIP/CONTINUE and keyboard/gamepad focus handling.
  This is a BGMI-grade post-match screen.
- **Proximity-sound as a social mechanic** — a sound's ripple crossing walls with loudness
  scaled by the sound (`RIPPLE_WIDE`, `HEARD_DB`), plus the Devil Cam showing the hunter's
  own eyes. This is Phasmophobia's proximity voice without a microphone, and it is the
  "friends bring friends" hook.
- **The Ghost Watch**, Act I checkpoints, the weekly race, the Daily, the Abyss, VERSUS.

**Conclusion:** FearFlip has more live-ops machinery than the genre's biggest sellers, and
less content and less polish coverage. A premium edition is therefore *defensible for
FearFlip specifically* in a way it isn't for a generic indie — but only once the content
and the polish catch up.

---

## PART 3 — THE PRICE PLAN (what to charge, and why it's defensible)

### 3.1 The ₹4,000+ list — every game that actually sells above that line

You asked which games in FearFlip's genre price above ₹4,000 per download. Here is the
complete answer, from the live Steam India storefront (verified 3 Dec 2026, 521 games
tracked daily).

**In FearFlip's genre — survival horror, co-op horror, extraction horror — exactly three
games sit above ₹4,000 in India:**

| Game | Genre | Price in India | ≈ USD | Note |
|---|---|---|---|---|
| Resident Evil Requiem | Survival horror | **₹4,399** | $47.26 | Capcom AAA, full price, released Feb 2026 |
| Hellblade II: Senua's Saga | Action / psychological horror | **₹4,399** | $47.26 | Nolla Games |
| Onimusha: Way of the Sword | Action-horror | **₹4,399** | $47.26 | Capcom, Oct 2026 |

**Just under the line, same genre:**

| Game | Price in India | ≈ USD |
|---|---|---|
| Silent Hill: Townfall | ₹3,889 | $41.78 |
| Pragmata | ₹3,799 | $41.12 |
| Silent Hill f | ₹3,200 | $34.38 |
| Wuchang: Fallen Feathers | ₹3,150 | $33.84 |
| Dying Light 2: Stay Human | ₹2,999 | $32.22 |
| Dead Island 2 | ₹2,800 | $30.08 |
| Silent Hill 2 | ₹2,800 | $30.08 |
| The Alters | ₹1,500 | $16.12 |

**In co-op horror specifically the ceiling is ₹1,600** — The Outlast Trials at $39.99 US.
Nothing else in the genre has ever charged an Indian player more.

**The whole ₹4,000+ shelf on Steam India, any genre** — this is what a ₹4,000 price
actually sits next to in a store browser:

| Game | Price in India | ≈ USD |
|---|---|---|
| Doom: The Dark Ages | ₹5,999 | $64.45 |
| Call of Duty: Black Ops 6 | ₹5,599 | $60.15 |
| Call of Duty: WWII | ₹5,399 | $58.00 |
| Forza Horizon 6 | ₹5,499 | $59.08 |
| The Outer Worlds 2 | ₹5,499 | $59.08 |
| Fable | ₹5,499 | $59.52 |
| Red Dead Redemption 2 | ₹4,999 | $53.71 |
| Death Stranding 2: On the Beach | ₹4,999 | $53.71 |
| Indiana Jones and the Great Circle | ₹4,999 | $53.71 |
| Star Wars Outlaws | ₹4,899 | $52.63 |
| Assassin's Creed Shadows | ₹4,899 | $52.63 |
| Stellar Blade | ₹4,799 | $51.56 |
| Phantom Blade Zero | ₹4,299 | $46.19 |
| Assassin's Creed Black Flag Resynced | ₹4,199 | $45.11 |
| Marvel Tokon: Fighting Souls | ₹3,999 | $42.96 |
| Hogwarts Legacy / Horizon Forbidden West / Borderlands 4 | ₹3,999 | $42.96 |
| Elden Ring | ₹3,599 | $38.67 |

**Context for the shelf:** the median Steam India price across all 521 tracked games is
**₹1,720.63**. The most expensive game on Steam India is ₹5,999 (Doom: The Dark Ages) and
the cheapest tracked is ₹77. So ₹4,000 is the **top ~5%** of the Indian store by price —
a AAA shelf.

**What this means for FearFlip.** The three same-genre games above ₹4,000 are all
large-studio, full-price survival horror with 10–20 hour campaigns. FearFlip's actual
content is 5 acts × 10 floors at 5–15 minutes ≈ **4–12 hours** of campaign. To sit on that
shelf honestly, Part 5's content bar has to be met first.

Note also that those ₹4,000 prices are a *consequence* of a $50–$70 US price, not a
separate decision. Valve's own recommendation for a $59.99 game in India is about ₹3,300,
and for $69.99 about ₹3,844 — so a ₹4,000 India price sits **above Valve's own suggestion
for anything under ~$70 US**. Charging ₹4,000 in India is a manual override of Valve's
pricing, and it must be justified by a matching US/EU price so it doesn't read as a
regional markup.

**And on mobile the goal is off the table entirely.** The premium mobile ceiling in India
is ₹999 — Hitman: Absolution ₹999, Don't Starve Together ₹999, GTA: San Andreas ₹699,
Balatro ₹455, A Little to the Left ₹599, Specimen Zero (horror) ₹199. The average premium
mobile game sells for $4.99. A ₹4,000 mobile download would need the game to be priced
above every paid app in the Indian Play Store.

### 3.2 The genre's actual price band

| Game | US price | Price in India | Model | Scale |
|---|---|---|---|---|
| Lethal Company | $9.99 | ~₹480 | Early Access since Oct 2023, still EA | ~10M copies, >$100M gross |
| R.E.P.O. | $9.99 | ~₹480 | EA since Feb 2025 | ~446K reviews, 96% positive |
| Content Warning | $7.99 | ~₹400 | Free for first 24 h, then paid | 6.2M free claims → 700K–1M+ paid |
| PEAK | $7.99 | ~₹400 | ~$5 at launch with 38% off | 100K in 24 h, 4.5M in ~3 weeks |
| Phasmophobia | $19.99 | ~₹1,099 | One-time, one edition | ~845K reviews, ~22–25M sales |
| DEVOUR | $9.99 | ~₹480 | — | — |
| Labyrinthine | $9.99 | ~₹480 | — | — |
| Shift At Midnight (2026) | $9.99 | — | — | 94% of ~5,200 |
| Invokyr (2026, EA) | $12.99 | — | EA | 93% of ~1,300 |
| **The Outlast Trials** | **$39.99** | **₹1,600** | Premium | ~131K reviews |
| GTFO | $39.99 | — | Hardcore co-op | ~84% positive |
| Hunt: Showdown 1896 | $29.99 | — | PvPvE | ~277K reviews |
| Sons Of The Forest | $29.99 | — | — | ~89% positive |

**The band is $8–$10 and the genre set it.** PEAK's developers priced at $8 because
"Content Warning was $8". Four people on a Discord call each have to clear the impulse
threshold in the same conversation, so the price that survives the group is low. Phasmophobia
reached $19.99 only by growing into a 25-million-copy live-service hybrid over five years.

**$39.99 is the ceiling and Outlast Trials owns it.** FearFlip has to justify a number
against Outlast Trials, and Outlast Trials has a full 3D production studio behind it.

### 3.3 Why $49.99+ fails the value test

MarketYourIndie's 2026 study of 6,954 paid Steam games found the market prices an hour of
play at a near-constant rate above $10:

| Base price | Median hours at review time | Median ₹/hour |
|---|---|---|
| Under $5 | 3.3 h | $1.12 |
| $5–$9.99 | 5.7 h | $1.52 |
| $10–$14.99 | 7.2 h | $1.96 |
| $15–$19.99 | 10.3 h | $1.90 |
| $20–$29.99 | 13.2 h | $2.03 |
| $30–$39.99 | 19.6 h | $1.94 |
| **$40 and up** | **26 h** | **$2.06** |

**A $49.99 game is expected to deliver ~26 hours.** FearFlip today: 5 acts × 10 floors,
5–15 min per floor ≈ **4–12 hours** for a full campaign. Even with the Daily, the weekly
race, VERSUS, the Abyss and 8-week seasons of replay, reaching 26 recorded hours is a
stretch, and 26 hours of *recorded* hours is a high bar when your content is procedural
mazes (a player beats a floor and moves on).

Two more penalties land on the same price band:
- **Refund rate.** Under $5: 8–12%. $5–$15: 10–15%. $15–$30: 12–18%. **$30+: 15–25%.**
  A $50 game with a stuttery first hour gets refunded. "Premium prices, premium expectations."
- **Wishlist conversion.** Above $10, first-week sales per launch wishlist fall to a median
  **0.10×**, from 0.15× for all prices. You need more wishlists for the same week.

### 3.4 The recommended ladder

| When | Price | Why |
|---|---|---|
| **Launch** | **$14.99**, 10% launch discount | Above Plan 19's $9.99. Justified: FearFlip ships 5 acts × 10 floors + 4 modes, a battle pass, a ladder and a wardrobe — that is more than a $9.99 game. At $14.99 the expected value is ~7 hours, which FearFlip clears with 4–12 campaign hours + modes. Still inside the $10–$14.99 band where the median indie lives, so wishlist conversion is only mildly hurt |
| **Day 30+ and "Very Positive"** | **$19.99** | Announce it with a content update. A price raise blocks discounts for 30 days, so land it at least 30 days before Steam Scream |
| **Steam Scream (late Oct) / Winter Sale** | −50% | Horror discounts hardest and converts hardest. This is where a back catalogue earns |
| **Month 12+** | **$24.99–$29.99** | Only with a sustained live-ops engine and real 13+ hour content |
| **Month 18+, capped** | **Founders Edition $59.99–$69.99** | Route B. All seasons + cosmetics vault + soundtrack + artbook + name in credits. Cap the window and the count so it reads as an edition, not a discount |

### 3.5 Regional pricing (this is where ₹4,000 actually gets charged)

Steam has 37 currencies plus 4 USD region groups; you set every price; Valve only suggests.
Since March 2026 there are three conversion methods: exchange rate only, purchasing power
only, and multi-variable (purchasing power + comparable-entertainment cost + exchange rate).
Valve's own recommended table (Oct 2026) puts a $19.99 game at **₹1,099 in India** — about
51–55% of the US price. A $59.99 game suggests at roughly **₹3,300** in India.

**To charge an Indian buyer ₹4,000+, you must manually override Valve's suggestion.** That is
allowed (many publishers do it) but it puts you above Valve's own recommendation and it is
visible to reviewers and press.

**Never leave a currency group blank.** A blank currency makes the game unavailable in that
whole market. South Asia USD (Pakistan, Bangladesh, Sri Lanka, Nepal, Bhutan) and MENA USD
must be filled or you lose those buyers entirely.

Pricing decisions must be made **per region** with the country-level wishlist data in hand.
Steam has no price A/B testing, so the method is sequential: change one region group, hold
everything else for 5 weeks, then compare units, revenue per unit and wishlist-to-purchase
against an unchanged region.

### 3.6 The launch calendar (unchanged from Plan 19, with the price changed)

| When | Move |
|---|---|
| Now → Jan 2027 | Store page live "Coming Soon"; capsule art, trailer, screenshots; **demo published at least a month before the fest** |
| 25 Apr 2027 | Next Fest registration closes (14–21 Jun 2027; the Feb 2027 fest was cancelled) |
| 14–21 Jun 2027 | Next Fest, demo up, keep patching |
| Late Aug / early Sep 2027 | **Launch at $14.99, 10% off**, ≥30 days before Steam Scream |
| Oct / Dec 2027 | Steam Scream −50%, then Winter Sale. A free weekend alongside a content update (R.E.P.O.'s Monster Update pattern) |
| 2028 | Founders Edition opens, $59.99–$69.99, capped |

Demo benchmarks: a demo converts 16–20% of its players into wishlists; **30+ minutes of play
converts 19.4% to purchase vs 4.1% for under 10 minutes**. Enter the fest with ≥2,000
wishlists; 7,000–10,000 is "Popular Upcoming".

### 3.7 Decision triggers

| Event | Action |
|---|---|
| Base game passes $10K gross | A $2.99–$3.99 supporter pack becomes worth building |
| Base game passes $150K gross | Real content DLC territory; price it near a third of the base game |
| "Very Positive" + 30 days | Raise $14.99 → $19.99, announced with a content update |
| Campaign + modes reach 20 recorded hours | Raise to $29.99; the Founders Edition becomes defensible |
| Demo wishlist conversion below 10% | The demo is the problem, not the store page |
| Co-op not solid at launch | Delay 4–6 weeks. A laggy co-op launch costs the tier; a six-week delay costs almost nothing |

---

## PART 4 — HOW TO BUILD PREMIUM UI IN FEARFLIP (the implementation guide)

This part is for a coding agent. Godot **4.7**, renderer **`gl_compatibility`**, canvas
**1280×720** with `canvas_items` + `expand` (a 20:9 phone is a 1600×720 canvas). UI is
100% code-built at runtime — `scenes/main_menu.tscn` is one `Control` root plus a script;
`scenes/main.tscn` is one `Node3D` root plus a script. **Every script indents with tabs.**

### 4.0 The house rules (do not break these)

- HUD = icons + numbers, no word labels. Art comes through `Art.tex()` / `ResourceLoader.exists`
  fallbacks; every element keeps a code-built stand-in.
- New modes are a secondary page (tabs + slide) beside the campaign, never a replacement.
  Keep every existing feature.
- Canvas 1280×720, `canvas_items` + `expand`: anchor to edges, keep edge UI inside `SafeArea`.
- Code-built UI with tab indentation. Reuse `main_menu.gd`'s motion constants: `FOCUS_TIME`
  0.18, `PRESS_TIME` 0.1, `PAGE_TIME` 0.35, `FLIP_IN_TIME` 0.16, `FLIP_OUT_TIME` 0.3.
- Honour `Settings.reduce_motion` (skip slides, parallax, shimmer; keep fades short) and
  `Settings.reduce_flashing`.
- Adding a Godot addon needs the user's yes first.
- New art goes in a **fresh dated** `assets/ASSET_PROMPTS_<date>.md`, never an old list.
- One hero per screen. Keys on keycaps, never `"[R]"` typed into words.
- Text floor is 14 px (`UiKit.TYPE_CAPTION`); single-line names use `_fit`, never autowrap
  inside fixed tiles.

### 4.1 The motion vocabulary (use these numbers; don't invent new ones)

| Interaction | Value | Where it already lives |
|---|---|---|
| Press | scale 1 → 0.94 in `PRESS_TIME` (0.1 s), back with `TRANS_BACK` out ~0.16 s | `main_menu.gd` |
| Focus / hover | 0.15–0.2 s; colour + a 2–4 px lift, never a layout jump | `main_menu.gd` |
| Page | 220 px slide, `PAGE_TIME` 0.35 s, `TRANS_QUINT` out | `main_menu.gd` |
| Panel open | 0.28–0.36 s Quint/Expo out; close ~0.2 s ease in out | — |
| Row stagger | 30–50 ms per row | `main_menu.gd` (0.06 s) |
| Counter | roll over 0.6–0.9 s Quart out, then a 1.08 scale pop | `death_screen.gd` (0.8 s) |
| Primary CTA idle | one sweep every 3–5 s, ~0.6 s each. **Nothing else idles.** | `main_menu.gd` heartbeat |
| Screen usable | under 0.4 s. Kill the previous tween before starting another | — |

**Compatibility-safe press scale inside containers** (containers set position/size, never
scale):

```gdscript
btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
btn.button_down.connect(func() -> void:
	create_tween().tween_property(btn, "scale", Vector2.ONE * 0.94, PRESS_TIME))
btn.button_up.connect(func() -> void:
	create_tween().tween_property(btn, "scale", Vector2.ONE, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
```

**Count-up:**

```gdscript
create_tween().tween_method(func(v: float) -> void: label.text = str(int(v)),
	float(old_value), float(new_value), 0.7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
```

**Shine sweep** — a `ColorRect` child (full rect, `mouse_filter = IGNORE`, parent
`clip_contents = true`) with this shader, tweened `shader_parameter/progress` from −0.3 to 1.3:

```glsl
shader_type canvas_item;
uniform float progress = -0.3;
uniform float width = 0.12;
uniform float slant = 0.35;
uniform vec4 tint : source_color = vec4(1.0, 0.9, 0.65, 0.5);
void fragment() {
	float x = UV.x + (UV.y - 0.5) * slant;
	float band = 1.0 - smoothstep(0.0, width, abs(x - progress));
	COLOR = vec4(tint.rgb, tint.a * band);
}
```

**Frosted panels:** `lobby_bg.png` is static, so sample a pre-blurred copy of it (shrink and
regrow the `Image` once at load, or bake it offline) under the panel. That costs nothing per
frame. Live `hint_screen_texture` blur costs frames and on Android has sampled the whole
screen instead of the area behind the panel. Profile it on the phone first. Plain fallback:
`StyleBoxFlat` near-black at ~0.72 alpha with a 1 px lighter top border.

### 4.2 Task 1 — The localization layer (do this FIRST; everything else depends on it)

Create `godot/scripts/strings.gd` as an autoload-safe static helper. Do not use Godot's
`TranslationServer` for the string table — it forces a `.csv` + `.translation` pipeline and
the repo has no locale infrastructure. A plain dictionary keeps it code-built, greppable and
consistent with the rest of the codebase.

```gdscript
class_name Strings
extends RefCounted
## Every player-facing word lives here. No literals in screen scripts.
## Key shape: "<screen>.<element>". Add a language by adding a dictionary, not by
## editing 25 files.

const EN := {
	"hub.play": "PLAY",
	"hub.continue": "CONTINUE",
	"altar.section.hero": "THE DEVIL",
	"altar.section.omens": "OMENS",
	"settings.graphics": "GRAPHICS",
	"settings.quality": "QUALITY",
	"settings.quality.low": "LOW",
	"settings.quality.medium": "MEDIUM",
	"settings.quality.high": "HIGH",
	"settings.quality.ultra": "ULTRA",
	"settings.render_scale": "RENDER SCALE",
	"settings.fps_cap": "FRAME LIMIT",
	"settings.ui_scale": "UI SCALE",
	"settings.language": "LANGUAGE",
}

const HI := {}   # Hindi
const ES := {}   # Spanish

static var lang := "en"

static func t(key: String) -> String:
	var table: Dictionary = {"en": EN, "hi": HI, "es": ES}.get(lang, EN)
	return table.get(key, EN.get(key, key))
```

Then sweep the screens and replace literals. The audit found the string clusters at
`main_menu.gd:180-222`, `friends_drawer.gd:49-58`, `profile_screen.gd:32-36`,
`menu_hub.gd:208-235`, `pass_screen.gd`, `death_screen.gd`.

**Acceptance:** `grep -r 'add_theme_font\|text = "' godot/scripts/*.gd` shows no player-facing
literal outside `strings.gd`. A test asserts every key used by `t()` exists in `EN`.

### 4.3 Task 2 — Graphics & accessibility settings (highest visible gap per line of code)

`settings.gd` is 105 lines and is the most obviously "below BGMI" screen in the game. It
needs: a quality preset (Low/Medium/High/Ultra), render scale, shadow quality, AA, texture
quality, FPS cap, VSync, UI scale, a language picker, colourblind mode, subtitle size, high
contrast, camera-shake amount, and a blood/gore toggle.

Wire it to the renderer: on `gl_compatibility`, quality maps to shadow distance, the number
of unshadowed omni lights (`world_light_spacing`, default 4 — already a tunable on the
`FearFlip3D` root), and the fog/glow pass in `main.gd::_apply_world`. Quality changes must
apply live, not on restart — a premium launcher lets you drag a slider and see the frame rate
move.

**Rule:** one quality preset, four options, a live FPS readout next to it, and a "reset to
default" line. Do not expose 14 individual toggles — that's what a settings *dump* looks
like, and it is the opposite of premium.

### 4.4 Task 3 — Rebuild the five flat hub screens on painted rows

`menu_hub.gd` (Daily, Altar, Mirror, Archive, Settings) is the biggest visual gap. Fix it
with the art that already exists.

Build **one shared row widget** and use it everywhere:

```gdscript
## A painted list line: hub_entry.png as a 9-slice, a name, a status line, and an
## optional value on the right. One widget for every list in the game.
static func hub_row(parent: Control, title: String, sub: String, value := "",
		icon_path := "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.entry_style())
	...
```

Rules for every row (from the house rules, and from what makes BGMI's lists read well):
- The **name is the largest text** in the row; the status line under it is caption size.
- **Say each count once.** Not "5 FRIENDS" in the header *and* "ALL · 5" in the tab.
- One primary action per row; secondary actions are icon buttons; hide actions that can't run
  and don't show disabled buttons.
- Identity on the avatar: a level badge on its corner, a status ring or dot.
- Quest progress replaces the bare `"%d / %d"` (`menu_hub.gd:48`) with a thin progress bar
  under the row plus a count-up when it ticks.
- Every list needs real variety to judge it: distinct avatars, long names, zero and big
  numbers.

### 4.5 Task 4 — Unify the two label builders and the duplicated hero button

- Fold `MainMenu._label` (`main_menu.gd:2530`) into `UiKit.text`. The two disagree on
  outline size (`size/7` vs `size/6`) and `main_menu.gd:2532-2541` invents a
  "has lowercase → UI_LIGHT" rule that `UiKit` doesn't have. Pick one: face is chosen by
  **role**, not by inspecting the string.
- Move the sweep shader from `MainMenu.SWEEP_SHADER` into `UiKit` (it's a kit concern) and
  delete `death_screen.gd:512`'s duplicate `_big_button`. One hero button, one
  implementation, both call sites use it.
- Route `main_menu.gd:1653` `_paint_tabs` through `UiKit.chip` so the only tab bar in the
  game uses the kit.
- Replace the 265 scattered `add_theme_*_override` calls in the 25 files with kit calls,
  starting with `floor_hud.gd:36`, `versus_match.gd:10`, `card_choice.gd:8`, which bypass
  `UiKit` entirely today.

### 4.6 Task 5 — Fit and truncation everywhere

`UiKit.chip` sets content margins but never truncates. Add a `_fit`-equivalent to the chip
and to every label the kit builds:

```gdscript
## Shrink to fit, then ellipsize. Never autowrap inside a fixed tile.
static func fit(label: Label, max_width: float) -> void:
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	var size := label.get_theme_font_size("font_size")
	while size > UiKit.TYPE_CAPTION and label.get_minimum_size().x > max_width:
		size -= 1
		label.add_theme_font_size_override("font_size", size)
```

Apply it in `wardrobe_screen.gd` (3 sites today) and `menu_hub.gd` (3 sites), and to every
chip label. A long player name on a fixed chip must not spill.

### 4.7 Task 6 — Modal close transition + screen transitions

Hub screens fade in over 0.2 s (`main_menu.gd:2435`) but close with `queue_free()` and no
fade (`main_menu.gd:2476-2488`). Make the close symmetric: fade out over 0.2 s, then free.
Use the page slide (220 px, 0.35 s Quint) for a tab change and a fade for a modal.

### 4.8 Task 7 — Ship `ui_corner.png` or delete `UiKit.corners()`

`ui_corner.png` is missing, so all 7 call sites silently draw brass L-brackets. Either add
it to a **fresh dated** `assets/ASSET_PROMPTS_<date>.md` and ship it, or delete the branch
(`ui_kit.gd:284-307`) and accept the brackets as the look. Do not leave a branch that can
never fire.

### 4.9 Task 8 — The premium screens to add, in order

Each is a copy of an existing FearFlip screen turned up to the BGMI bar. The Fear Pass and
the league ladder already exist, so most of this is extension, not invention.

1. **Paid Fear Pass tier** — extend `pass_screen.gd` (road, rail, missions tab, reveal flow
   already there): a second rail above the free one, a premium-buy button, and a "collect
   all" chest animation. Cheapest high-impact work in the project.
2. **Founders Edition store page** — a new tab on the Altar: the edition, what's in it, the
   price, the buy button, the cap counter. This is where Route B is sold.
3. **Post-match reward strip** — `death_screen.gd` already has count-ups; add a strip
   showing shards, pass XP, room card and the ladder delta together. The BGMI post-match
   screen is the template.
4. **Loadout / backpack** — a real inventory grid with Owned / Equipped / Claimable filters,
   sort and search. This is the classic BGMI backpack gap.
5. **Leaderboard podium** — the Long Night board is a single tile (`main_menu.gd:1561`).
6. **Daily-reward chest** — a chest that opens with a burst and a reward strip.
7. **Notification dots** — red dots on the pass, altar, friends and daily icons when
   something is claimable. Cheap, and the clearest "premium live-ops" signal.
8. **Gift-code redemption** — a text field in the profile or the Friends drawer.
9. **Steam achievements** — GodotSteam 4.24 is already validated for this project.
10. **In-HUD mission tracker** — the pass missions live only in `pass_screen.gd:442`; show
    three live in the lobby.

### 4.10 Task 9 — The horror-specific touch (this is what makes FearFlip *itself*)

The genre's premium signature is a hostile interface. FearFlip already owns one mechanic
that no competitor has: the **proximity-sound ripple** (a sound crossing walls with
loudness scaled by the sound) and the **Devil Cam** (the hunter's own eyes).

- The in-run map (`paper_map.gd`) should show the last sound's direction as a fading ripple
  on the paper, scaled by loudness. It is already in the code (`RIPPLE_WIDE`, `HEARD_DB`) —
  it just never reaches the screen.
- The pause menu should not pause the world silently. Give it a visible cost: the Devil
  keeps moving, slowly, behind the veil. This is Silent Hill 2's inventory trick and it
  costs nothing.
- The Devil Cam's threshold should be a visible meter in the corner during play, so the
  player can read *how close* it is — the same job Dead by Daylight's skill check does.

Do this before any of the ten screens in 4.9. It is the thing that makes the game premium
rather than merely polished.

### 4.11 Verify before saying done

Render the real screen: a windowed scratch `-s` script saving
`root.get_texture().get_image()`, with `MetaState.profile_path` and `RunState.save_path`
pointed at test files first. Shoot **1280×720 and 1600×720**. (`root` is the Window, not a
Viewport — use `root.get_visible_rect().size`; `root.get_viewport_rect()` does not exist.
`process_frame` takes no arguments.) Wait ~2.5 s after any window resize before capturing.

The repo keeps studio scripts out of the tree — write the scratch script to a temp path
outside the repo and delete it after.

Godot binary on this machine: `C:\Users\rajna\.minimax\godot-bin\Godot_v4.7.2-stable_win64_console.exe`
(the copy in `Downloads\Godot_v4.7.2-stable_win64.exe` is a folder holding only a 193 KB
console wrapper that fails to launch).

Check which build the user is looking at before comparing. Don't add `@tool` autoloads via
`godot-ai autoload_manage` while the editor is open — on 24 Nov 2026 that closed the Godot
4.7.2 editor. With the editor closed, edit `project.godot` with the Edit tool, never with
PowerShell `Set-Content`.

---

## PART 5 — THE CONTENT BAR (what a ₹4,000 download is made of)

The price is the receipt, not the cause. To charge $59.99–$69.99 for FearFlip, the following
have to be true on the store page and in the build:

| Requirement | The number | Source |
|---|---|---|
| Recorded hours at review time | **~26 h** (the $40+ band) | MarketYourIndie, 6,954 games |
| Campaign length | **20+ h** — FearFlip needs ~4× its current 4–12 h | same |
| Modes with real depth | The Daily, the weekly race, VERSUS, the Abyss and 8-week seasons must each be worth 2–4 h | — |
| Content depth at review | A 3-hour vertical slice reads as a $24.99 game; a 30-minute slice reads as a $14.99 game | Crewforge, 2026 |
| Refund tolerance | At $30+ the refund rate is 15–25%. A premium price demands zero tolerance for a rough first hour | SteamPageAnalyzer, 2026 |
| Review score | Games with 25K+ wishlists and a $10+ price convert at 0.10×/wishlist/week. A higher price with a mediocre score halves the audience again | GameDiscoverCo, Oct 2025 |
| Wishlists | 2,000 minimum to enter the fest; 7,000–10,000 for "Popular Upcoming" | presskit.gg |
| Demo | 30+ minutes converts 19.4% to purchase vs 4.1% under 10 minutes | Zukowski |

**A 26-hour FearFlip is buildable, and it is the right long-term goal.** The season system
(`season.gd`, 8-week cycles, permanent calendar, seeded mazes that never move), the ladder
(`league_progress.gd`), the weekly race and the Daily are already the machinery for it.
What is missing is *volume of authored content per season* — new rule cards, new threats,
new acts — and that is a production plan, not a UI task.

**This is why the sequence matters: premium UI first (it is cheap and it lifts conversion),
then content depth (it is expensive and it lifts price), then the Founders Edition (it
collects the premium price from the audience you built).** Doing the price first, without
the content, is the exact failure mode of the many indies that launch at $39.99 and die at
2,000 copies.

---

## PART 6 — THE PRIORITY QUEUE

Ordered by visible impact per unit of work. Each is independently shippable.

| # | Task | Impact | Effort | Blocked by |
|---|---|---|---|---|
| 1 | Localization layer + string sweep | **Critical** for a global premium release | M | — |
| 2 | Graphics/quality settings screen | Highest visible gap in the game | S | — |
| 3 | Shared painted row widget; rebuild Daily/Altar/Mirror/Archive/Settings on it | Biggest visual gap | M | 2 (for the settings page) |
| 4 | Fold `_label` into `UiKit.text`; one hero button; tabs via `UiKit.chip` | Makes every later change land everywhere | M | — |
| 5 | Fit/truncation in chips, wardrobe, hub lists | Stops the ugly overflow | S | 4 |
| 6 | Modal close fade + screen transitions | Cheap, felt everywhere | S | — |
| 7 | Ship `ui_corner.png` or delete the branch | Closes a silent degradation | S | — |
| 8 | Paid Fear Pass tier + collect-all chest | The premium revenue hook | M | 1 |
| 9 | **Sound-ripple on the map + visible Devil meter** | The FearFlip-specific premium signature | M | — |
| 10 | Post-match reward strip | Retention | S | 4 |
| 11 | Loadout / backpack | The BGMI gap | L | 4 |
| 12 | Steam achievements | Conversion | S | — |
| 13 | Notification dots, daily chest, podium, gift-code field | Retention polish | M | 4 |
| 14 | Store page + Founders Edition (₹4,000/download) | The price | M | 8, and Part 5 |

---

## PART 7 — SOURCES

**Pricing**
- Steamworks regional pricing (37 currencies, 4 USD region groups, 3 conversion methods, blank currency = unavailable): https://partner.steamgames.com/doc/store/pricing
- Steamworks pricing practice (exchange rate / purchasing power / multi-variable): https://www.trapster.gg/blog/steam-regional-pricing , https://blog.playio.co/steam-regional-pricing-guide , https://www.steampagechecker.com/blog/steam-regional-pricing-2026
- Steam India prices (521 games, scraped daily; INR 93.08/USD, verified 3 Dec 2026): https://thegameextras.com/game-prices/india/
- The Outlast Trials $39.99 US / ₹1,600 India by country + price history: https://honestlyranked.com/gaming/steam/the-outlast-trials/ , https://steamdb.info/sub/984895/
- Co-op horror price band and review counts: https://horrorgameplay.com/5-best-co-op-horror-games-on-steam/ , https://horrorgameplay.com/multiplayer-horror-games-pc/ , https://gameofreview.com/blog/top-games/10-best-co-op-horror-games-on-steam-2026
- 2026 indie co-op horror releases and prices: https://horrorgameplay.com/best-co-op-horror-indie-games/
- Steam discount rules, 30-day price-raise lockout, launch discount guidance: https://www.steampageanalyzer.com/blog/indie-game-pricing-psychology , https://www.mutop100.com/zh/guides/how-to-price-your-indie-game
- Price-per-hour study (6,954 games, hours per price band, $1.90–$2.06/h above $10): https://marketyourindie.com/research/playtime-and-price/2026
- Wishlist conversion (0.15× overall, 0.10× above $10; 0.22× month-one): https://manalens.dev/blog/good-wishlist-conversion-rate , https://www.rocketbrush.com/blog/steam-wishlist-conversion-rate
- Median launch prices by tier and revenue medians: https://www.trapster.gg/blog/how-to-price-your-indie-game , https://www.crewforge.games/en/blog/pricing-your-indie-game-what-the-steam-data-actually-says-in-2026
- Refund rates by price point (15–25% at $30+): https://www.steampageanalyzer.com/blog/steam-refund-rates-data
- DLC attach rate (7.1%), revenue by base tier, $150K threshold: https://www.steampageanalyzer.com/blog/steam-dlc-strategy , https://www.trapster.gg/blog/dlc-strategy-indie-games
- Demo→wishlist and demo→purchase benchmarks: https://www.steampageanalyzer.com/blog/after-steam-next-fest , https://recognizingpatterns.substack.com/p/a-guide-to-steam-demos
- Steam Direct fee ($100, recoupable after $1,000 AGR): https://partner.steamgames.com/doc/gettingstarted/appfee
- AI-content disclosure (mandatory, visible on the store page): https://partner.steamgames.com/doc/gettingstarted/contentsurvey
- Next Fest dates (Feb 2027 cancelled; 14–21 Jun 2027): Plan 19 sources

**Mobile**
- App Store India top paid games (GTA SA ₹699, Hitman Absolution ₹999, Don't Starve Together ₹999): https://storeranks.app/in/top-paid/games-action
- Google Play India top paid: https://www.appbrain.com/stats/google-play-rankings/top_paid/game/in
- Premium mobile price sweet spot ($2.99–$9.99, average $4.99, $9.99+ needs exceptional quality and marketing): https://earnifyhub.com/gaming/mobile-game-revenue-2026
- Revenue per install, India vs North America ($0.11 vs $0.55 at 60 days): https://pricepush.app/blog/why-is-my-app-too-expensive-in-india
- Mobile revenue-per-download ranges: https://www.ptolemay.com/post/how-much-money-do-apps-make-per-download-complete-guide

**UI/UX**
- Premium mobile shooter UI (PUBG Mobile: visibility, fast interaction, map awareness, combat readability; customisable HUD): https://pixune.com/blog/best-examples-mobile-game-ui-design/
- Mobile game UX — thumb zones, safe areas, interruptible sessions, flat home screens: https://gamedesign.gg/articles/mobile-game-ux-design/
- PUBG Mobile UX report (clutter, pop-ups, overwhelming notifications): https://www.scribd.com/document/866545445/PUBG-MOBILE-UX-Report
- BGMI player rejection of the 4.3 redesign / preference for 4.2's simplicity: https://www.reddit.com/r/BGMI/comments/1rve2gq/dont_bring_the_new_ui/
- BGMI 1.8.0 official lobby simplification notes: https://help.battlegroundsmobileindia.com/hc/en/6-bgmi/faq/546-what-are-the-screen-improvements-1-8-0-update/
- Destiny 2's HUD ("useful first", contextual, careful colour, decorationless): https://www.gamedeveloper.com/design/6-game-ui-you-should-study
- Alien: Isolation's retro-terminal UI (practicality, limitation, no decoration, modern UX): https://www.gamedeveloper.com/design/6-game-ui-you-should-study
- Horror UI — diegetic, minimal, Dead Space's spine lights, Alien: Isolation's motion tracker, Silent Hill 2's unpausing inventory, Dead by Daylight's skill check: https://www.iabdi.com/designblog/2025/5/22/menu-anxiety-how-horror-games-weaponize-interface-design-against-players , https://www.argentics.io/game-hud-design , https://crafting-play.vercel.app/game-design/genre-dissection/game-genres/horror/
- Diegetic HUD design and its production cost: https://www.gamesradar.com/how-dead-spaces-innovative-ideas-and-design-created-one-of-the-most-distinctive-horror-games-of-recent-time/

**Project-internal**
- `plans/19-steam-business-model.md` — the Steam business model this plan extends
- `plans/10-fair-twists-and-premium.md`, `plans/03-ui-viral-upgrade.md` — earlier UI passes
- `godot/ARCHITECTURE.md` — layers, dependency rules, the module contract
- `CLAUDE.md` — the house rules and credit-saving rules (read it before touching code)
- `godot/scripts/ui_kit.gd`, `main_menu.gd`, `menu_hub.gd`, `settings.gd`, `pass_screen.gd`,
  `league_progress.gd`, `profile_screen.gd`, `wardrobe_screen.gd`, `friends_drawer.gd`,
  `death_screen.gd` — the audited sources in Part 2
