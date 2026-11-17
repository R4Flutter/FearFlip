# FearFlip 3D: Come Back Every Day, Leagues, and Status Worth Paying For

Research from 23 Oct 2026. You asked: how do I make people come back every day (leagues), what makes people buy
cosmetics for status and emotion, what should I add so FearFlip is as hard to put down as BGMI, and can this game
make me rich.

This builds on plans/06 (Daily, streak, quests: built), plans/08 (maze events, skins, Labyrinth Pass: not built),
plans/10 (LUCID premium: not built), plans/11 (Long Night: built) and plans/12 (VERSUS: built, not deployed), plus the
outfit wardrobe being built now (`godot/assets/ASSET_PROMPTS_2026-10-22.md`). Everything here is a layer on top: the
campaign, the Devil, the flip and the dashboard stay as they are. Every idea lives in the maze or comes out of it.
The old guardrails stay: no paid randomness, no power for money, no fake scarcity, ads only at breaks.

Effort: S = 1 day or less · M = 2–4 days · L = 1–2 weeks. Impact runs from ● (small) to ●●● (big).
Sources: [D#] daily habits, [P#] psychology, [G#] growth and money, [R#] rules, listed at the end.

## 0. The answer on one page

**Why people come back every day.** Three things, and the best apps use all three:
1. **Something that's only there today** (Wordle's one puzzle for everyone; FearFlip's Daily).
2. **People like you to beat this week.** Duolingo's weekly leagues raised learning time 17% and tripled its most
   engaged learners [D1].
3. **Something you'd lose.** Duolingo users with a 7-day streak are 2.4x more likely to come back the next day [D3].

FearFlip has 1 and 3 (the Daily, its streak and freezes). It's missing 2: the Long Night board is one list for the
whole world, which only the top 10 care about. And nobody ever sees your streak.

**Why people buy cosmetics.** They buy what **other people see and recognize**, and what says something about them:
being unique, looking good, showing status, belonging to a group [P2]. The strongest status symbols are **earned, not
bought**: BGMI's Conqueror frame (top 500 only), Dead by Daylight's bloody outfits (only from hours played), a CS
StatTrak counter. The bought items sell because those earned ones stand beside them. In FearFlip today almost every
cosmetic is seen only by you: your own beam, in first person.

**Build these, in this order:**

| # | What | Why | Effort |
|---|---|---|---|
| 1 | Streak flame, streak repair, Blood Oath, first escape of the day, a better last screen (§4.1, §4.4) | Uses what exists; makes the streak a thing others see | S each |
| 2 | Free starter outfits + **outfits that remember** (§4.3 S1, S3) | Turns the coming wardrobe into status: earned marks no one can buy | M |
| 3 | **Others see you**: rival ghosts, found players and board rows wear outfit + crest (§4.3 S2) | The first places other players actually see your look | S–M |
| 4 | **Dread Leagues**: weekly groups of 20 (§4.2) | The missing hook: people like you, this week, a promotion to fight for | M–L |
| 5 | **Beat my ghost** links on the Daily share (§4.1 D5) | Wordle's share line, plus a race your friend can feel | M |
| 6 | **Devil Cam clips** as vertical videos (§4.4 G1) | Your scares become free ads on Shorts/Reels | M (web) |
| 7 | VERSUS flex: Devil skins with catch finishers, escape flourish (§4.3 S4, S5) | What players pay most for in chase horror | M–L + art |
| 8 | Hunting Hour, Blood Bond, Android reminders (§4.1) | Once there are enough players / Android ships | M each |

**The money truth.** Most games earn very little, and a few explode (§5). The ones that explode share a pattern:
friends playing together, scary or funny moments that are easy to clip, cheap or free to start, new things all the
time. Duolingo found that keeping its current players moved daily users about 5x more than its next best lever [D1].
So the order is: **keep players** first, **get shared** second, **sell** third.

## 1. Why people come back every day: the research

| Source | What they found | What it means for FearFlip |
|---|---|---|
| Duolingo leagues [D1][D2] | Weekly groups of 30, ten tiers (Bronze to Diamond), the top few move up and the bottom few move down, the week ends Sunday. Groups are matched by pace, so a casual learner never faces a 100-lessons-a-week one. Learning time +17%, highly engaged learners tripled | A league needs a **group you can win**, not one global board |
| Duolingo streaks [D3][D5] | A 7-day streak means 2.4x more likely to return the next day. The **Streak Wager** (bet gems you'll keep it 7 days) raised day-7 retention 14%. The **Weekend Amulet** made learners 4% more likely to return a week later and 5% less likely to lose the streak. Retention is most fragile in the first 7 days. Tying the streak to XP confused people; "one lesson a day" worked | Keep the rule simple (FearFlip's is: start the ranked Daily). Add a wager and a way back |
| Streak research [D4] | People add a "keep the streak" goal on top of their real reason to play. Researchers suggest celebrating intact streaks, playing down broken ones, and offering repair | Repair beats shame: a broken streak should have a way back |
| Duolingo notifications [D1][D8] | Duolingo's rule: "protect the channel". No extra notifications without strong proof. Game notifications get the lowest click rates of any kind of app | One reminder a day at most, and only on Android |
| Wordle [D7] | One puzzle a day for everyone and a spoiler-free emoji share: 90 players in Nov 2021, over 300,000 by early Jan 2022, about 2 million by the end of that month | FearFlip's Daily line has the emojis. It needs a link that opens something |
| Trackmania [D9] | Track of the Day, plus a **Cup of the Day** three times a day on it (15 minutes of time attack, then knockouts). Friends' ghosts, medals, a prestige skin for Track of the Day medals | Fixed times bring players together; ghosts make racing felt |
| BGMI tiers [D10] | Conqueror is the top 500. Every tier drops at a season's start. Rewards (frames, name tags) go by the highest tier reached | A tier you hold is status, and dropping one gives a reason to climb again |
| GameAnalytics 2026 [D6] | Mobile games in 2025: the top quarter kept just over 30% on day 1, 6–7% on day 7 and 1.6–1.8% on day 30 (median day 30: about 0.7%) | Our targets (§8) |

What FearFlip has, and the gaps:

| Hook | FearFlip today | Gap |
|---|---|---|
| Something new today | The Daily: 5 floors, seeded by date ✔ | – |
| Something to lose | Streak, freezes, rewards at 3/7/14/30 days ✔ | Nobody sees it. No repair, no wager |
| People like you this week | Long Night board: one list for everyone | Most players need a group they can win |
| A rival with a face | Rival ghost, "VEX TOOK YOUR 3RD PLACE" ✔ | The ghost is a pale copy of **your own** body |
| A reason to share | The Daily's emoji line ✔ | The line opens nothing |
| A reminder | None | Android only, later |

## 2. Why people buy cosmetics: the research

| Source | What they found |
|---|---|
| Hamari et al. 2017, 519 players [P1] | Three of 19 purchase reasons predicted how much people spent: unobstructed play, social interaction, and economic rationale (good value) |
| Li, Freeman & Wohn 2020, Fortnite [P2] | Five reasons skins drive spending: wanting to be unique, feeling present as yourself, looks, status as a strategy (signal skill, unsettle opponents), and showing which community you belong to |
| Fortnite "default" [P3] | Players in the free starting skin got mocked; "default" became an insult in schools. Visible cosmetics are social signals, whether you plan it or not |
| CS StatTrak [P4] | A kill counter on the weapon skin that opponents can see. A high count reads as experience, "a trophy" |
| Dead by Daylight bloody prestige [P5] | Bloody outfits only come from levelling one character many times. Players wear them to show the hours |
| BGMI Druvaen X-Suits, Aug–Sep 2026 [P6] | The suits come from a crate, but their new upgrade path uses a material that "cannot be bought, traded, or farmed" elsewhere: growth earned by play |
| Goal gradient and endowed progress [P8] | People push harder as a reward gets close, and finish more often when they start with some progress |

**The five rules of a status item**, from the research above:
1. **Others see it.**
2. **It's recognized at a glance** (a shape, a colour, a mark).
3. **It's hard to get**, by skill, time or money.
4. **It tells a story**: a count, a mark, a date.
5. **The very best ones can't be bought**, which is what makes the bought ones feel worth having.

**Where other players see you in FearFlip:**

| Place | Who sees you | Today | Next |
|---|---|---|---|
| VERSUS (the maze, the opening grab) | Your opponent | The default body, the Devil | Outfits (the wardrobe), Devil skins, finishers |
| Long Night rival ghost | The runner just behind you | A pale copy of **their** own body | The ghost wears its owner's outfit, crest and flame |
| Player search and compare | Anyone who finds you | Name, E/D, frame, title, avatar | Your 3D body in your outfit |
| Board rows | Everyone | Name and time | Crest, frame, flame |
| Devil Cam replay and share | Friends, social media | A text share line | A video clip |
| Lobby | Only you | Your body | Fine as it is: BGMI's lobby is also a mirror, and it sells |

## 3. The emotions, and where FearFlip makes them

| Emotion | What drives it | Where in FearFlip |
|---|---|---|
| Pride | "I did that" | An escape, an S grade, a Long Night medal, a VERSUS win. Offer moments (plan 10), earned marks, clips |
| Relief | Fear ending | The exit, a safe circle, Flipping Time ending: the best moment to hand out a reward |
| Rivalry | Someone just ahead of you | Rival ghost, the passed-by line, the league group |
| Fear of losing | Something you built up | Streak flame, the league's drop zone. Show it; don't nag |
| Belonging | A group of people like me | League group, friend VERSUS, Blood Bond |
| Self-expression | "This is me" | Outfits, colours, Indian styles (the mehendi hands from plan 08 K3) |
| Curiosity | What's next | A new Daily, the weekly maze, events |
| Fear itself | The sweet spot | Enjoyment of fear is an inverted U: too little or too much and it drops [P7]. The Director's job |

**Peak-end rule** [P9]: people remember an experience by its best moment and its last one. A FearFlip session
usually ends on a death, so the last screen must also show what you gained today (G3).

## 4. What to build

### 4.1 Come back daily

| # | What | How it plays | Reuses | Fair because | Effort | Impact |
|---|---|---|---|---|---|---|
| D1 | **Streak flame** | The streak becomes a flame you carry: a flame icon + number beside your name on the profile card, VERSUS card, league rows and board rows. Once the wardrobe has gear, a lantern charm on your belt burns in your streak's colour, seen by opponents and in Devil Cams. Colours change at 7 / 30 / 100 / 365 days: ember, blue, violet, black | `Daily.streak/best_streak`, `Profile.CARD_KEYS`, the wardrobe's gear slot | Earned only | S (+ charm art) | ●● |
| D2 | **Streak repair** | A broken streak shows "MEND IT" for 48 h: one rewarded ad (or LUCID) brings it back, once every 30 days [D4] | `Ads`, `Daily.next_streak` | Freezes stay free; the ad is optional | S | ●● |
| D3 | **Blood Oath** (Duolingo's Streak Wager [D3]) | On the Daily screen: swear to play 7 days in a row and stake 20 shards. Keep it: 50 back and an oath mark on your card. Freezes count | `Daily`, `MetaState.shards` | Shards can only be earned (plan 10 §6.3), so no money goes in or out | S | ●● |
| D4 | **Dread Leagues** | §4.2 | | | M–L | ●●● |
| D5 | **Beat my ghost** | The Daily share line gets a link. It opens that day's maze (as practice: the ranked try is once a day) with the sender's run as a ghost. At the end: "YOU BEAT VEX BY 12.4 S", and your own share line to send back | `RaceGhost`, the Long Night server's tapes and `GET /ghost`, `Daily.seed_of`, `Daily.share_text` | Needs the Daily's ranked tapes on the server, as the Long Night has | M | ●●● |
| D6 | **First escape of the day** | The day's first floor escaped pays x2 shards and x2 dread (league points) | `RunState.bank` | – | S | ●● |
| D7 | **The Hunting Hour** (Trackmania's Cup of the Day [D9]) | Every evening at one fixed time (21:00 IST to start) for an hour: public VERSUS quick match opens, so everyone queues at once and matches fill. Plus a 15-minute **Night Cup** on a fresh 25x25 seed; the best time wears the Night's Crown for 24 h | `Race` (seed, board), `Versus`, `Net` | The crown is earned only. Only after VERSUS is deployed and passes plans/12's kill criteria | M | ●● |
| D8 | **Blood Bond** (Duolingo friend streaks: over half its daily users follow a friend [D3]) | Bind with up to 3 friends: when you both play the Daily on the same day, your bond's count grows. Both cards show it ("BOND 23 · VEX") | The player directory (`server/versus`), `Daily` | Needs friend links on the server (plans to accounts) | M–L | ●●● |
| D9 | **Android reminders** | At most one a day: your streak is at risk (20:00 local, only if you haven't played), the league week ends tomorrow, a rival passed you. One switch turns them off | `Daily`, `Race.passed_line` | Duolingo's "protect the channel" [D1] | S–M + a plugin (asks for your OK) | ●● |

### 4.2 Dread Leagues: weekly groups

- **A league** is a group of up to 20 players in the same tier. **A week** is the CrazyGames board week: Monday
  09:00 UTC (14:30 IST), the same moment the Long Night maze changes.
- **Seven tiers**, plan 08 P2's names (P2 folds into this, weekly instead of seasonal): 1 Lost · 2 Wanderers ·
  3 Trackers · 4 Pathfinders · 5 Cartographers · 6 Minotaurs · 7 Labyrinth Lords.
- **Dread** (the points) comes only from the maze: a floor escaped 10 (+5 for an S grade), a key 2, a close call 1,
  the Daily's ranked try 20, a Long Night medal 10/15/25/40 (each once a week), a VERSUS round 8 won / 4 lost.
  **A daily cap of 120**, so seven short days beat one long night. That's what brings people back every day.
- **Week's end**: the top 5 move up a tier, the bottom 4 move down (nobody drops out of Lost; Labyrinth Lords have no
  promotion). One move a week.
- **Rewards**: the tier crest on your card, rows and VERSUS card, and as a mark on your body while you hold it
  (Minotaur horns on a shoulder clasp, a Lord's crown of thorns), seen by opponents and in ghosts. **Never sold.**
  An end-of-week chest (shards + a cosmetic fragment), bigger for a group's top 3.
- **Dashboard**: a league plate on the right side (crest, "4TH · 186", time left, "VEX PASSED YOU BY 6"). Tapping it
  opens the group: 20 rows, the move-up zone in gold, the drop zone in red, each row with crest, frame and flame. The
  campaign page stays the default.
- **The moment**: moving up plays a short cut on the dashboard: your body walks down into the dark, the new crest
  burns in.
- **Few players**: groups hold real players only. A week with fewer than 8 in a tier merges it with the tier next to
  it for that week. No bots, no fake names: if players ever find one, no board is trusted again.
- **Server**: a `/league` route on the Long Night Worker (D1, free tier): join (CrazyGames token, or FearFlip ID +
  secret as the player directory does), add dread, read the group. The Worker's existing cron settles the week.
- **Known ceiling**: the game reports its own dread, so a cheater can fake it. The daily cap and a per-hour rate check
  limit the damage; only Long Night dread is verified. Verify runs (as the Long Night does) once crests matter.

### 4.3 Status people see

| # | What | How | Reuses | Effort | Impact |
|---|---|---|---|---|---|
| S1 | **Outfits that remember** (StatTrak [P4] + bloody prestige [P5] + BGMI's earned upgrades [P6]) | Each outfit counts escapes while worn. At 25 / 100 / 500 it gains marks you can't buy: scorch at the hem, claw tears across the back, a burned sigil. The count shows on your card ("SURVIVOR · 312 ESCAPES") and in VERSUS. A bought outfit becomes *yours*, and veterans look different from newcomers | The wardrobe (other session), `MetaState.record`, the `floors` stat | M + 3 decals an outfit | ●●● |
| S2 | **Others see you** | The Long Night rival ghost wears its owner's outfit, tinted ember, with crest and flame over its name (your own ghost too). Player search shows the found player's body in their outfit. Board rows get crest + frame | `RaceGhost`, `Race.fetch_rival`, `ProfileScreen._compare`, `lobby_stage.gd`, `Profile.CARD_KEYS` | S–M | ●●● |
| S3 | **Nobody is "default"** [P3] | After the tutorial, every new player picks one of 3 free outfits that look good. Status comes from marks and crests, not from whether you paid | The wardrobe, `Tutorial` | S | ●● |
| S4 | **The Devil's look and its finisher** (plan 08 K2 + Dead by Daylight's Mori [P10]) | Devil skins for the VERSUS Devil: material and face only; the silhouette, red glow and sounds stay, so every tell stays fair. Each premium skin brings its own catch finisher, the short grab the runner sees when caught (`GrabScene` already does the opening grab) | `DevilRig`, `GrabScene`, `VersusMatch` | M–L + art | ●●● |
| S5 | **Escape flourish** | The runner who escapes picks a 2-second pose that the Devil player sees on the result screen: tips the lantern, bows, holds up the key. Only on the result screen, never in the maze | Body poses (`DevilRig.showcase`), the VERSUS result | S–M | ●● |
| S6 | **Indian folklore Devils** | Vetala, Pishach, Chudail (backward feet), Brahmarakshas as Devil skins and event themes. India's biggest gaming YouTuber's most-watched videos include the Indian horror game Kamla [G5] | S4 | Art | ●● |
| S7 | **Earned-only crowns** | League crests, the Night's Crown, the streak flame, the Long Night champion's carving (plan 11). Never in the shop. They're why the shop's items feel worth having | Above | S each | ●● |

Selling rules stay plan 10's: a real-money price on every item, no crates, items come back later (no fake "last
chance" timers), and the best things can't be bought. Starting prices to test: ₹19 First Night (plan 10), an outfit
₹49–99, a Devil skin with its finisher ₹149–199.

### 4.4 Growth: let the scares travel

| # | What | How | Reuses | Effort | Impact |
|---|---|---|---|---|---|
| G1 | **Devil Cam clips** | On a death or an escape: SAVE CLIP saves the last 10 s of the Devil Cam replay as a vertical video with FEARFLIP and the game's link on it. Web: the canvas's `captureStream()` + `MediaRecorder`, called through JavaScriptBridge (no addon). Android: needs a plugin (asks for your OK). Content Warning's in-game camera made its players its marketing: 6.2M free claims in 24 h, then over 1M copies sold [G3] | `main.gd::_record_tape/_start_devil_cam/_replay`, JavaScriptBridge | M (web), L (Android) | ●●● |
| G2 | **Streamer kit** | A short press page, a trailer, and a seed creators can give their chat. India's biggest gaming YouTuber (50M subscribers) gets some of his biggest views from horror games (Granny 3, Choo-Choo Charles, Kamla), several past 100M views [G5] | – | S | ●● |
| G3 | **End on a high** (peak-end [P9]) | The death screen gets a strip: "TODAY +34 DREAD · STREAK 12 · QUESTS 2/3", next to the rule that killed you and the distance to the exit | `DeathScreen`, `Daily` | S | ●● |

## 5. The money truth (you asked about becoming a billionaire)

- **Most games earn very little.** Of 2025's Steam games, the median earned about $249; 66% earned under $1,000;
  about 0.5% passed $1 million (third-party estimates) [G6].
- **A few explode**, and they look alike: Peak (made in a month-long jam, 10M+ copies by mid-August 2025, estimate)
  [G1]; R.E.P.O. (about 14M Steam copies by May 2025, estimate) [G2]; Content Warning (6.2M free claims in a day)
  [G3]; Granny (listed at 500M Google Play downloads) and 99 Nights in the Forest (a Roblox horror game that peaked at
  14.2M players at once) [G4]. Friends together, scary-funny moments that get clipped, cheap or free to start.
- **BGMI's owner**, Krafton, had about $2.28B in revenue in 2025, and BGMI's paying users grew 27% [G7]. That's a company of
  thousands, years in. Not the first target.
- **Where FearFlip's money comes from**: ads at breaks (now); LUCID and cosmetics (plan 10), Android first.
  CrazyGames' in-game purchases are invite-only, through Xsolla, for signed-in players only [G8].

The realistic path: (1) keep players: D1 30%+, which is the top quarter of mobile games [D6]; (2) get shared: ghost
links, clips, creators; (3) sell looks people see. Nobody can promise a billion. A game that keeps a third of its new
players the next day and gets clipped by big creators can earn a living, and the rare hit earns far more.

## 6. Hard nos (these get games fined, refunded or delisted)

| Don't | Why |
|---|---|
| Paid crates, spins or any paid random reward | Belgium treats them as gambling (CrazyGames is Belgian). Brazil bans them in any game minors can reach from March 2026, with fines up to R$50M or 10% of Brazil revenue [R4]. The FTC fined HoYoverse $20M (Jan 2025) over loot boxes sold to kids and misleading odds [R1] |
| Buy buttons that are easy to hit by mistake | Epic paid $245M in refunds over one-press purchases and confusing buttons [R2]. Every purchase gets a clear confirm |
| Hidden real prices, several currencies, countdown pressure | EU consumer authorities' principles (21 Mar 2025): show the real-money price, avoid stacks of currencies, no time-limited pressure on children [R3] |
| Cash prizes or paid entry | India's Online Gaming Act 2025 bans online money games, of skill or chance, and their payments and ads [R5]. Leagues and the Night Cup pay crests, cosmetics and shards only |
| Selling shards | plan 10 §6.3. It also keeps Blood Oath a bet on yourself, not on money |
| Fake players in leagues | Found once, it kills trust in every board |

## 7. Build order

1. **This week (all S, client only):** D1 streak flame, D2 repair, D3 Blood Oath, D6 first escape, G3 end on a high.
2. **When the wardrobe lands:** S3 free starter outfits, S1 outfits that remember.
3. S2 others see you (rival ghost first, then search and rows).
4. D4 Dread Leagues (Worker route + dashboard plate).
5. D5 beat-my-ghost links.
6. G1 clips, web first. G2 streamer kit.
7. **After VERSUS is deployed:** S4 Devil skins + finishers, S5 escape flourish, S6 folklore art with them.
8. **Once there are players / Android ships:** D7 Hunting Hour, D8 Blood Bond, D9 reminders.

The payment layer stays plan 08 P1 (Labyrinth Pass) and plan 10 (LUCID). Art for each step goes in a fresh dated
prompts file when it's built, with stand-ins until it lands. One branch/PR per step.

## 8. Measure (P0 event log, `RunState.log_event`)

Log: `streak_flame` (colour), `streak_repair`, `oath_start/kept/broken`, `league_join/points/week` (rank, up/down/stay),
`league_view`, `ghost_link_open/finish`, `clip_saved`, `outfit_mark`, `finisher_seen`.

Targets: D1 30%+, D7 8%+, D30 2%+ (the 2025 top quarter: just over 30% / 6–7% / 1.6–1.8% [D6]). More than a quarter
of daily players holding a 7+ day streak (Duolingo got that to over half its daily users [D1]).

Red flags: league views fall after week 2 (groups too hard: smaller groups or a gentler cap); players quit after two
drops in a row (soften the drop zone); "pay to look good" complaints (more free and earned looks); reminders turned
off by most players (send fewer).

## Sources

**Daily habits**
- [D1] Jorge Mazal on Duolingo's growth (leaderboards +17% learning time, 3x highly engaged learners, current-user retention 5x the next lever, "protect the channel", 7+ day streaks to over half of DAU): https://www.lennysnewsletter.com/p/how-duolingo-reignited-user-growth
- [D2] Duolingo leagues, how they work: https://duolingo.deconstructoroffun.com/mechanics/leagues
- [D3] Duolingo streak experiments (Streak Wager, Weekend Amulet): https://blog.duolingo.com/how-streaks-keep-duolingo-learners-committed-to-their-language-goals · 7-day streak 2.4x: https://blog.duolingo.com/how-duolingo-streak-builds-habit · friend streaks (Q2 2024 shareholder letter): https://duolingo.gcs-web.com/static-files/4e06bcf5-20f4-44a1-a751-6389e82f3467
- [D4] Streak research (Jackie Silverman, University of Delaware): https://pocketcasts.com/podcasts/35f14df0-e276-0135-c259-7d73a919276a/cef26964-b0ba-4439-a057-6cf555fe30fc
- [D5] Behind the product: Duolingo streaks (600+ experiments, first 7 days, simplest rule): https://www.lennysnewsletter.com/p/behind-the-product-duolingo-streaks
- [D6] GameAnalytics benchmarks: https://gamedevreports.substack.com/p/gameanalytics-mobile-and-pc-game · https://investgame.net/wp-content/uploads/2025/02/2025-GameAnalytics-Mobile-Gaming-Benchmarks.pdf
- [D7] Wordle's growth: https://en.wikipedia.org/wiki/Wordle · https://pressbooks.cuny.edu/inspire/part/the-wordle-effect-how-five-letters-changed-the-internet/
- [D8] Game push notifications: https://www.pushwoosh.com/he/blog/game-apps-metrics/ · https://venturebeat.com/mobile/after-delivering-100b-push-messages-urban-airship-releases-its-deepest-push-analytics-report-yet
- [D9] Trackmania Track/Cup of the Day: https://en.wikipedia.org/wiki/Trackmania_(2020_video_game) · https://traxion.gg/a-beginners-guide-to-trackmania/
- [D10] BGMI tiers and resets: https://www.sportskeeda.com/bgmi/bgmi-tier-ranking-system-explained · https://www.sportskeeda.com/bgmi/bgmi-new-season-c4s11-rewards-tier-reset

**Psychology**
- [P1] Hamari et al., Why do players buy in-game content? (2017): https://trepo.tuni.fi/bitstream/10024/118211/2/why_do_players_buy_in_game_content_2017.pdf
- [P2] Li, Freeman & Wohn, Power in Skin (CHI Play 2020): https://digitalcommons.njit.edu/fac_pubs/4853
- [P3] Fortnite "default" skins: https://www.thegamer.com/fortnite-default-insult-kids/ · https://gigazine.net/gsc_news/en/20190514-fortnite-kids-spending-money
- [P4] StatTrak: https://csdb.gg/blog/insights/whats-the-difference-between-a-stattrak-and-a-normal-skin · https://www.gamewatcher.com/counter-strike-source/guides/the-psychology-behind-counter-strike-skins
- [P5] Dead by Daylight bloody prestige: https://www.ginx.tv/en/how-to-get-bloody-clothes-dead-by-daylight · https://steamcommunity.com/app/381210/discussions/0/1741090651244616808
- [P6] BGMI Druvaen X-Suits (2026): https://digitalterminal.in/gaming/bgmi-introduces-new-7-star-druvaen-x-suits-with-gameplay-based-upgrades
- [P7] Andersen et al., Playing with Fear (Psychological Science, 2020): https://pure.au.dk/portal/en/publications/playing-with-fear-a-field-study-in-recreational-horror/ · https://bps.org.uk/psychologist/sweet-spot-fear
- [P8] Endowed progress and goal gradient: https://msbfile03.usc.edu/digitalmeasures/jnunes/intellcont/Endowed%20Progress%20Effect-1.pdf · https://www.psychologyofgames.com/2019/07/the-psychology-of-fortnites-battle-pass/
- [P9] Peak–end rule: https://en.wikipedia.org/wiki/Peak%E2%80%93end_rule
- [P10] Dead by Daylight Moris: https://deadbydaylight.wiki.gg/wiki/Killing · https://progameguides.com/dead-by-daylight/dead-by-daylight-finisher-mori-mechanic-explained/

**Growth and money**
- [G1] Peak: https://respawn.outlookindia.com/gaming/gaming-news/from-game-jam-to-10-million-units-indie-hit-peak-success · https://www.vgchartz.com/article/465072/co-op-climbing-game-peak-sales-top-2-million-units-in-9-days/
- [G2] R.E.P.O.: https://alineaanalytics.com/blog/steam_may_2025/
- [G3] Content Warning: https://www.pcgamesn.com/content-warning/sales · https://sg.news.yahoo.com/steam-smash-hit-content-warning-194557877.html
- [G4] Granny: https://en.wikipedia.org/wiki/Granny_(video_game_series) · 99 Nights in the Forest: https://www.avclub.com/roblox-99-nights-in-the-forest-movie · https://en.wikipedia.org/wiki/List_of_Roblox_games
- [G5] Techno Gamerz's horror videos: https://respawn.outlookindia.com/gaming/gaming-news/techno-gamerz-becomes-first-asian-gamer-to-hit-50m-youtube-subs
- [G6] Steam revenue in 2025: https://ziva.sh/blogs/indie-game-revenue · https://mp1st.com/news/40-of-steam-games-in-2025-earned-less-than-100
- [G7] Krafton 2025 and BGMI payers: https://respawn.outlookindia.com/gaming/gaming-news/bgmi-paying-users-jump-27-yoy-as-krafton-hits-record-revenue · https://sportsdigest.in/krafton-2025-financial-results-bgmi-pubg/180011/amp/
- [G8] CrazyGames purchases: https://docs.crazygames.com/sdk/in-game-purchases/ · revenue share (third-party, unverified 60% ads / 70% purchases): https://app.cinevva.com/guides/publish-game-crazygames

**Rules**
- [R1] FTC and HoYoverse (Jan 2025): https://ftc.gov/business-guidance/blog/2025/01/level-tips-businesses-ftcs-settlement-genshin-impact-developer-hoyoverse
- [R2] FTC and Epic ($245M): https://www.ftc.gov/node/80648 · https://www.cbsnews.com/amp/news/epic-games-fortnite-ftc-refund
- [R3] EU key principles on in-game currencies (Mar 2025): https://www.twobirds.com/en/insights/2025/european-move-towards-protecting-users-from-harmful-practices-in-video-games-eu-consumer-protection · https://www.reedsmith.com/articles/qas-on-the-eu-consumer-protection-authorities-joint-guidance-paper/
- [R4] Brazil's Digital ECA: https://www.mayerbrown.com/en/insights/publications/2026/04/enforcement-of-brazils-eca-digital-introduces-new-obligations-for-companies · https://www.demarest.com.br/en/eca-digital-nova-lei-de-protecao-de-criancas-e-adolescentes-no-ambiente-digital/
- [R5] India's Online Gaming Act 2025: https://www.barandbench.com/law-firms/view-point/online-gaming-in-india-opportunities-and-challenges-under-promotion-and-regulation-of-online-gaming-act-2025 · https://static.pib.gov.in/WriteReadData/specificdocs/documents/2025/aug/doc2025821618101.pdf
