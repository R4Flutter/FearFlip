# Plan 19: The Steam business model (what the top sellers do, and what FearFlip does)

Researched 3 Dec 2026 from store pages, Valve's own documentation, GameDiscoverCo, Zukowski's How To Market A Game
surveys, and the dev-side write-ups behind each title. Every figure below carries its source at the end.

## The judgment

The games that actually made money in FearFlip's exact genre — co-op horror and extraction horror, sold on Steam —
do **not** monetise with DLC, passes, currency or subscriptions. They monetise with one price, free content updates,
and distribution that the players create for them. Lethal Company has no DLC. R.E.P.O. has no DLC and no premium
currency; its 500+ cosmetics are all earned in play. Phasmophobia has one edition, no DLC, no deluxe and no season
pass, and its studio deliberately refused the live-service trap. The only one of the three with a paid DLC business
is nobody.

FearFlip is the mirror image of that. It has more monetisation machinery than any of them — the Fear Pass
(`season_pass.gd`), shards, gift cards (`gift_card.gd`), the dread ladder (`season.gd`), the Altar (`unlocks.gd`), a
daily, a weekly race, league promotion and demotion, a wardrobe, and a versus relay. None of that machinery is what
made the genre's leaders, and shipping it inside a $9.99 Steam purchase is the single largest business risk on the
table. The plan below strips the Steam build back to one price and free updates, and reuses FearFlip's existing
systems as the free-update cadence that actually drives the genre's long tail.

## What the top sellers actually do

| Game | List price | Model | Paid DLC | Scale (estimates) |
|---|---|---|---|---|
| Lethal Company | $9.99 | Early Access since Oct 2023, still EA in 2026 | None | ~10M copies, >$100M gross |
| R.E.P.O. | $9.99 | Early Access since Feb 2025, price may rise at 1.0 | None — 500+ cosmetics earned in play | ~446K reviews, 96% positive |
| Content Warning | $7.99 | Free for the first 24 hours, then paid | None | 6.2M free claims, 700K→1M+ paid |
| PEAK | $7.99 (~$8) | ~$5 at launch with a 38% launch discount | None | 100K units in 24h, 4.5M in ~3 weeks, budget <$200K, 4-week jam build |
| Phasmophobia | $19.99 (EA launch $14) | One-time, one edition | None | ~845K reviews, ~22–25M sales |
| The Outlast Trials | $39.99 | Premium, expensive | — | ~131K reviews |
| Dead by Daylight | $19.99 | Free to try, per-character DLC + cosmetics | Yes | ~932K reviews |

Three patterns fall out of that table, and they matter more than the individual prices.

**The band is $8–$10, and it is set by the genre.** PEAK's developers priced it at $8 because "Content Warning was
$8". Four people on a Discord call each have to clear the impulse threshold in the same conversation, so the price
that survives the group is low and the volume has to come from elsewhere. Phasmophobia's $19.99 is the outlier, and it
got there by growing into a 25-million-copy live-service hybrid over five years — not a launch strategy.

**Growth is free content, paid for out of margin.** Phasmophobia's map reworks (6 Tanglewood Drive, Bleasdale,
Grafton Farmhouse) shipped as free updates. Lethal Company ships large, infrequent patches (V80, April 2026) and its
developer said updates should be "bigger and less frequent". R.E.P.O. shipped Sunstone Valley Resort, a new monster,
18 new rooms and 21 languages in the Oct 2026 update, all free, plus a free weekend alongside it. That free weekend
plus a Discord quest is the template for FearFlip's seasons.

**Distribution is the players' job.** Every one of these games is designed to be watched: proximity voice, emergent
chaos, physics that ruins the plan. Kinematic Games optimised for watchability explicitly instead of buying ads, and
the resulting CAC is effectively zero.

The DLC-heavy model exists in games with a visible, expressive body, and even there the DLC is small and cosmetic:
Dome Keeper's $2.99 Engineer Gear Pack at launch, Cult of the Lamb's $4.99–$6.99 packs, DREDGE's $4.99 soundtrack and
$3.99 artbook, Brotato's $3.99 expansion shipped the same day as a free co-op update. The best documented number is
The Riftbreaker's $10 Metal Terror DLC: 41,145 units in its first month. That is the ceiling for a content DLC in a
$30 game, not for a $9.99 one.

## The DLC economics, so the DLC decision is arithmetic rather than taste

Zukowski's March 2026 benchmark of DLC attached to games, by the base game's lifetime gross:

| Base game tier | Base lifetime gross | Median revenue per DLC |
|---|---|---|
| Bronze | $1K–$10K | **$80** |
| Silver | $10K–$149K | $11,639 |
| Gold | $150K–$999K | $8,600 |
| Diamond | $1M+ | $1,069,000 |

Only **7.1%** of 5,860 paid indie games launched in 2020–2022 sell any paid DLC at all, and half of those added it a
year or more after launch. Zukowski's threshold for preparing DLC is around **$150,000 gross**; the sensible retail
price is about a third of the base game.

This kills the plan I floated earlier — a cosmetics DLC at launch. If FearFlip lands in Bronze, its DLC earns about
$80, which is less than the Steam Direct fee and not worth anyone's build time. The DLC is a phase-two decision that
earns its place only after the base game proves itself, and it is priced at roughly a third of the game.

One correction to something I said earlier: Steam Trading Cards are not a revenue line. The developer takes 10% of
each market sale, but developers report that totals landing at roughly 0.1%–1% of game revenue — one measured a $5
fee against $75K of gross. Cards are a community feature, not money.

## What FearFlip ships on Steam

**Strip.** Ads, the paid Fear Pass track, gift cards, any purchase path for shards, currency, and the streak-gated
progression. None of the genre's leaders ship them, and a paid pass inside a $9.99 purchase is the classic Steam
review-bomb trigger.

**Keep, and re-purpose as free content.** The season structure is FearFlip's equivalent of Phasmophobia's map reworks:
new rule cards, a new threat, a new act, dropped free on a schedule. `cards.gd` already has rule cards, omens and
event cards; `season.gd` already has the ladder and the seals. The change is that a season on Steam is a **free
content drop for everyone**, and the ladder stays a personal mastery track with no daily-streak gating — a paying
customer who logs in twice a month should not feel punished.

**Keep the cosmetics earned.** R.E.P.O.'s 500+ cosmetic parts are unlocked through Cosmetic Boxes in play, and
Labyrinthine's most cosmetics are earned in the maze. FearFlip's Altar already prices every hero, outfit and torch in
shards with no purchase path (`unlocks.gd`), which is exactly this model. The paid part should be **exclusives** — a
supporter DLC in the Labyrinthine $4.99 shape: cosmetics nobody else can get, a name in the credits, a soundtrack
or artbook, and nothing that touches gameplay. When the base game clears $150K gross, that DLC is worth building;
before then it earns $80.

**Keep the fear systems, because they are the distribution.** `versus_match.gd` already streams a sound's ripple
across the walls with the loudness scaled by the sound (`RIPPLE_WIDE`, `HEARD_DB`), and the Devil Cam shows the
hunter's own eyes. Proximity voice is what makes Phasmophobia watchable; FearFlip's proximity-sound language is the
same idea without a microphone, and the hidden-Devil co-op mode is a social-deduction engine built on it. That is the
"friends bring friends" mechanic, and it is worth more than any DLC.

**One price, one edition.** No deluxe edition, no premium tier, no subscription. Phasmophobia, R.E.P.O. and Lethal
Company all refuse the extra purchase option, and they sell at volume because of it.

## The price and the raise

FearFlip launches at **$9.99** with a **10% launch discount** (Valve's guidance for the launch window is 10–15%, up to
40% maximum, configured 7–14 days before release and never after). That puts FearFlip in the band the genre's
leaders occupy, which matters more than the absolute number: the median gross for a $5–$9.99 game is about $1,000 and
7.4% of them reach $100K, against a median of $11.5K and 14.5% for $10–$14.99 and $43K and 35.8% for $15–$19.99.
Price bands are not a judgement of quality; they are the market's traffic tier.

The raise ladder, which the Steam rules force you to plan backwards:

1. **Launch at $9.99**, 10% off, co-op included. No Early Access — only 21% of EA graduates in 2026 earned more in
   their first 30 days at 1.0 than at EA launch, and EA reviews carry over with an Early Access tag, so EA locks in
   your score while the game is unfinished.
2. **At 30+ days and "Very Positive", raise to $14.99** and announce it alongside a content update. A price increase
   blocks all discounts for 30 days, so the raise must land at least 30 days before the Steam Scream discount.
3. **Steam Scream (late October) at -50%**, then the Winter Sale. Horror is the genre that discounts hardest and
   converts hardest, and those two sales are where a back catalogue earns.

If FearFlip ever sustains a genuine live-ops engine — seasons every eight weeks with real new threats — then
Deep Rock Galactic's path ($29.99 with eight years of live service, 8M copies from 90K in week one) becomes reachable.
That is a phase-three decision, and it requires the maintenance budget that a premium price is supposed to buy you the
right not to spend.

## The launch calendar

| When | Move |
|---|---|
| Now → Jan 2027 | Store page live as "Coming Soon"; capsule art, trailer, screenshots; demo published early (the demo should be out **at least a month** before the fest — Zukowski's top earners all did) |
| Demo | 15–30 minutes of play, core appeal proven in the first 5. A demo converts 16–20% of its players into wishlists; 30+ minutes of play converts 19.4% to purchase versus 4.1% for under 10 minutes |
| 25 Apr 2027 | Next Fest registration closes (June 14–21, 2027; February's edition was cancelled) |
| 14–21 Jun 2027 | Next Fest, demo up, keep patching. Expect the wishlist spike to decay within a week |
| Late Aug / early Sep 2027 | **Launch at $9.99, 10% off**, ≥30 days before Steam Scream so the discount is legal |
| Oct / Dec 2027 | Steam Scream -50%, then Winter Sale. Mid-season free weekend (R.E.P.O.'s Monster Update pattern) |

Enter the fest with at least 2,000 wishlists; 7,000–10,000 is the "Popular Upcoming" threshold. Convert the fest halo
into launch sales inside a couple of weeks, not a season later.

## Decision triggers

| Event | Action |
|---|---|
| Base game passes $10K gross | A $2.99–$3.99 cosmetics supporter pack becomes worth building (Silver-tier median DLC: $11,639) |
| Base game passes $150K gross | Real content DLC territory; price it near a third of the base game |
| "Very Positive" + 30 days | Raise $9.99 → $14.99, announced with a content update |
| Season 3 ships | Evaluate Deep Rock Galactic's tier: sustained live ops → $19.99–$24.99 |
| Demo wishlist conversion below 10% | The demo is the problem, not the store page — 9 of Zukowski's 10 top earners had their demo out a month+ early |
| Co-op not solid at launch | Delay 4–6 weeks. A laggy co-op launch costs the tier; a six-week delay costs almost nothing |

## What would change this plan

If FearFlip's co-op turns out to be the hook that carries the game, the DLC decision inverts: visible cosmetics become
central and a supporter pack is worth building early, because the revenue lands in the DLC tier rather than the base
tier. If the co-op flops and the game lives as a solo maze, then FearFlip is competing against a $4.99–$9.99 band of
procedural horror with no social graph, and the honest answer is that the free web and mobile builds are the business
and the Steam release is a portfolio piece.

## Sources

- Steam Direct fee: https://partner.steamgames.com/doc/gettingstarted/appfee
- Content Survey (mature content, generative AI): https://partner.steamgames.com/doc/gettingstarted/contentsurvey
- Steamworks distribution rules, third-party code: https://partner.steamgames.com/doc/features/multiplayer
- GodotSteam 4.24 / SDK 1.65 on Godot 4.7.2: https://godotsteam.com/tutorials/stats_achievements/ , https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/
- Co-op horror prices and review counts (checked 27 Nov–2 Dec 2026): https://gamerempire.com/blog/best-co-op-horror-games-steam , https://horrorgameplay.com/5-best-co-op-horror-games-on-steam/
- Genre pricing band and DLC attach rates: https://teemo.dev/game-design/coop-extraction/systems/go-to-market-pricing-and-community/ , https://striketwo.games/blog
- DLC revenue by base tier, attach rate, $150K threshold, launch-day supporter pack: https://www.steampageanalyzer.com/blog/steam-dlc-strategy , https://www.trapster.gg/blog/dlc-strategy-indie-games
- Indie release distribution (47.5% under 100 copies; 65.9% under $1,000; 40% under $100): https://www.trapster.gg/blog/how-many-copies-do-indie-games-sell , https://pokeindie.com/blog/afraid-of-copycats-most-indie-games-fail-from-silence-not-clones
- January 2026 cohort (a third sold zero copies; median ~100 copies): https://egmatic.com/blog/how-many-copies-does-the-median-indie-game-sell
- Steam discount rules, 30-day lockout, launch discount: https://www.steampageanalyzer.com/blog/indie-game-pricing-psychology , https://www.mutop100.com/zh/guides/how-to-price-your-indie-game
- Lethal Company (solo dev, no DLC, in-game cosmetics, patch cadence): https://en.wikipedia.org/wiki/Lethal_Company , https://indiemakerlist.com/p/zeekerss/
- R.E.P.O. (no DLC, 500+ earned cosmetics, free weekend): https://togame.io/b/repo/ , https://games.gg/news/repo-cosmetics-update-patch-notes/
- Phasmophobia (one edition, no DLC, free reworks, price raise): https://ntgame.com/en/phasmophobia/price/ , https://www.solounicorn.club/blog/day-64-phasmophobia
- Content Warning free-for-24-hours and PEAK's pricing: https://teemo.dev/game-design/coop-extraction/systems/go-to-market-pricing-and-community/
- Trading card revenue share (10% of market sales, 0.1–1% of revenue): https://www.gamedeveloper.com/business/steam-trading-cards-a-guide-for-developers-2020- , https://www.reddit.com/r/gamedev/comments/cwzio8/steam_trading_card_dev_revenue/
- Wishlist conversion and demo benchmarks: https://www.steampageanalyzer.com/blog/after-steam-next-fest , https://www.immutable.com/insights , https://recognizingpatterns.substack.com/p/a-guide-to-steam-demos
- Early Access graduation (21%): https://www.steampageanalyzer.com/blog/steam-early-access-graduation
