# FearFlip 3D — UI/UX audit

**Date:** 2026-11-29
**Build:** worktree `.worktrees/android-landscape` (branch `feature/godot-3d-android`, 27 modified scripts uncommitted)
**Target:** Android landscape phones (primary), 4:3 / 16:10 tablets, desktop
**Engine:** Godot 4.7.2, `gl_compatibility`, canvas 1280x720, stretch `canvas_items` + `expand`

## How this was checked

- **Code read** — the whole menu layer (`main_menu.gd`, `menu_hub.gd`, `menu_versus.gd`, `profile_screen.gd`, `friends_drawer.gd`, `wardrobe_screen.gd`, `gift_card.gd`, `card_choice.gd`, `lobby_stage.gd`) and the whole in-game layer (`floor_hud.gd`, `death_screen.gd`, `main.gd`'s UI ranges, `touch_controls.gd`, `tutorial.gd`, `key_hud.gd`, `ui_kit.gd`, `safe_area.gd`, `settings.gd`).
- **Real renders** — the project was run under Godot 4.7.2 and screens captured at 1600x720, 1280x720 and 1280x960 canvases: the lobby, the floor HUD with the touch overlay, and the pause menu. Layout findings are measured off those renders, not guessed.
- **House rules applied** — from `fearflip-pro-ui` (one primary action per screen; painted kit via `UiKit`; HUD = icons + numbers, no word labels; 14 px text floor; honour `Settings.reduce_motion` / `reduce_flashing`) and `gd-ux-audit` (4.5:1 text contrast, 44-48 px touch targets, colour never the only carrier of state).

Every finding cites a file and a line. Anything I could not prove in code is marked **possible**.

---

## S2 — Major (completable, but with real hesitation, misclicks or missing information)

| # | Where | Symptom | Failure type | Fix |
|---|---|---|---|---|
| 1 | `main_menu.gd:1549` + `:2562`, `profile_screen.gd:224`, `wardrobe_screen.gd:116` | The mode tabs **CAMPAIGN / LONG NIGHT / VERSUS** are **20 px tall**. `TABS_H = 32` minus `_panel_style`'s 6 px top and bottom content margins = a 20 px row. The profile, wardrobe and friends tab strips have the same fault (34 px − 12 px = 22 px). The dashboard's main mode switcher is under half the 44 px floor — on the platform this build is for. | touch target | Give each tab `custom_minimum_size.y = TouchControls.TAP_HEIGHT` and zero the bar's vertical content margins so the painted frame still reads. |
| 2 | `main_menu.gd:937-939` + `:63` | **Every caption in the dashboard's left column is sliced by its own plate.** The row is 60 px (`ROW_SIZE`); the caption sits at `y = 35` and the painted `ui_frame.png` rim lands at ~y 51, so the lower ~40 % of every caption is cut by the rim. Measured in the render: "0 / 8 MET", "0 / 30 NOTES", "NEXT: SOUND SLEEPER" and "SOUND · CONTROLS · COMFORT" are all sliced through. Six of the seven rows. | legibility / visual bug | Move the caption up (`y = 35` -> `y = 31`) and grow the row (`ROW_SIZE.y` 60 -> 68), or inset the plate art so the rim clears the text. Highest visible damage per line of code in the whole UI. |
| 3 | `touch_controls.gd:216` vs `:148`, `:152` | The sprint chevrons are drawn at `STICK_RADIUS * SPRINT_PUSH + 10` = **146.5 px** from the stick centre, but the knob is clamped to `STICK_RADIUS` = 105 px and sprint fires at 136.5 px. The knob's centre can never reach the mark that tells you to push it through — **the on-screen instruction for the core movement verb is physically impossible to perform**. Visible in the floor render. | misleading affordance | Draw the chevrons at or inside the knob's travel (<= 105 px) and widen the sprint threshold, or let the knob travel to `SPRINT_PUSH`. Add a "SPRINT" caption on the first tutorial floor. |
| 4 | `profile_screen.gd:299`, `:633`, `:656` | What each of the 45 challenges asks for exists **only in `tooltip_text`**, and the section heading literally reads *"POINT AT ONE FOR WHAT IT ASKS"*. A Godot tooltip never fires on touch, so on the target platform the player is told to do something they physically cannot do, and the requirement is unreadable. | copy / inaccessible info | Print the requirement as a caption line on the badge tile itself; keep the tooltip as a desktop extra. |
| 5 | `main_menu.gd:1922`, `:1928` | The Nightmare Rank steppers `‹` and `›` are `_text_button`s holding a single glyph — the hit area is roughly **15 px wide**, on the screen that also carries the RunState settings. | touch target | `custom_minimum_size = Vector2(56, 56)` and a `tooltip_text` ("lower rank" / "raise rank"); a +/- label is cheaper to read than a chevron. |

## S3 — Minor (friction, slowness, missing polish)

| # | Where | Symptom | Failure type | Fix |
|---|---|---|---|---|
| 6 | `main_menu.gd:2461` + `:68` | `_fit()` shrinks a long label down to `MIN_FONT = 12`, **below the house floor `MIN_TEXT = 14`** that `_label()` and `UiKit.text()` enforce. The floor is silently broken for long names, and `_fit` can shrink a caption to 12 after `_label` already raised it. | legibility | Floor the shrink at `MIN_TEXT` (14) and ellipsize or wrap past that. |
| 7 | `main_menu.gd:2489-2495` | `_hoverable()` calls `release_focus()` on `mouse_exited`, so the focus ring **and keyboard focus vanish** as soon as the pointer leaves a control. Moving the mouse away from a button takes the keyboard with it. | focus loss | Only `grab_focus()` on `mouse_entered`; let focus stay where it is until another control takes it. |
| 8 | `floor_hud.gd:279-287` + `ui_kit.gd:146` | The pause card's sliders use an **18x18 diamond grabber**. Godot's HSlider only drags when the touch is near the grabber, so the phone hit target for VOLUME / MUSIC / EFFECTS / LOOK SPEED is about 18 px wide. | touch target | Use a >= 40 px grabber when `TouchControls.active()`, or make the whole track draggable. |
| 9 | `floor_hud.gd:274-293` vs `menu_hub.gd:253` | The pause menu's four sliders show **no value at all** — only the knob position. The same settings on the Settings screen print a percentage. One setting, two behaviours. | missing feedback | Reuse `_slider_setting`'s percentage label in the pause card. |
| 10 | `gift_card.gd:171` | `button.custom_minimum_size.y = 54 if i == 0 else 46` runs **after** `UiKit.chip()` raised it to `TouchControls.TAP_HEIGHT` (56). The season gift's CLAIM / LATER buttons land back under the touch minimum. | touch target | `maxf(..., TouchControls.TAP_HEIGHT)`; never lower a size `chip()` just set. |
| 11 | `main_menu.gd:105` | `LOBBY = Rect2(268, 0, 560, 720)` is a hardcoded design rect while `_right` is anchored to the live right edge. On a 1600-wide canvas (20:9 phone) the hero ends up **~250 px left of centre** with a dead band between him and the PLAY plate. Measured in the 1600x720 render. | layout | Anchor the lobby's right edge to `_right.offset_left` (or centre it on the live canvas), so the hero stays in the gap between the column and the right side. |
| 12 | `menu_hub.gd:226-230` -> `floor_world.gd:30`, `main.gd:1602` | BRIGHTNESS and FIELD OF VIEW have **no live preview**: brightness is only read when a floor builds (`env.tonemap_exposure`) and FOV only when the camera is set (`base_fov()`). Dragging the slider on the Settings screen changes nothing you can see, though the copy promises "raise it until you can read the far walls". | settings not live | Preview brightness on the menu's own environment and the FOV on the lobby camera, or say "applies in the maze". |
| 13 | `main_menu.gd:1278-1292` | The top-bar Guide and Inbox buttons are **46x46**, icon-only, with no `tooltip_text` and no text. Under the 48 px floor and unlabelled on touch. | touch target / copy | 56x56 with a tooltip, or a labelled chip. |
| 14 | `main_menu.gd:1334-1338` | When every act is cleared, PLAY is disabled and dimmed, and the only explanation ("ACT n · COMING SOON") is a `tooltip_text`. On touch the player sees a dead button with no reason. | missing feedback | Put the reason in the button's own sub line or in a caption under the plate. |
| 15 | `floor_hud.gd:565-568` | One bar, two opposite meanings: while sprinting it shows stamina draining, while resting it shows `1 - rest_left / recover` — so a **full red bar means "winded, rest just started"** and the bar empties as you *recover*. No numeric readout either way. | state confusion | Keep the bar as stamina and show the remaining rest in seconds, or invert the fill while resting. |
| 16 | `main.gd:976` vs `:981-984` | REDUCE MOTION stills the head-bob but **not** the FOV breathing (0.6° at 0.22 Hz) nor the sprint FOV boost (+4°) — continuous camera motion the comfort option exists to remove. | setting not wired | Zero the FOV amplitudes when `Settings.reduce_motion`. |
| 17 | `floor_hud.gd:561`, `:576`, `devil_cam.gd:196` | REDUCE FLASHING only dims the full-screen flashes (`Settings.flash()`). The Flipping-Time countdown pulse, the panic clock pulse and the devil-meter pulse keep pulsing. | setting not wired | Gate those pulses on `Settings.reduce_flashing` (hold a steady alpha when it is on). |
| 18 | `touch_controls.gd:28` | The pause button sits at (52, 52) with `BUTTON_REACH 1.2`, so its hit circle spans x 11-93 — **inside Android's left-edge back-swipe zone**. The same file keeps the stick clear of that zone (`STICK_INSET`) but not the pause button. | input conflict | Move it to x ~ 120, or rely on the already-wired Android back key. |
| 19 | `floor_hud.gd:627-631` vs `tutorial.gd:91-100` | The caption band (bottom centre, y 592-628) and the tutorial coach panel (bottom centre, growing upward from y 662) occupy the same corner — during the tutorial floor, "HEARTBEAT, HE'S CLOSE" and "HIS FOOTSTEPS" are covered by the coach panel. | overlap | Move the caption band above the coach panel, or the panel to the top third. |

## S4 — Polish

| # | Where | Symptom | Fix |
|---|---|---|---|
| 20 | `floor_hud.gd:157` | The omens/curse strip always prints the card name **in words**, even when its icon art exists — against the house rule "HUD = icons + numbers, no word labels". | Icon when the art exists, words as the fallback only. |
| 21 | `key_hud.gd:28`, `:53-56` | Key-slot state is carried by **brightness alone** (empty = 0.6 alpha grey, found = white) with no count. Colour-blind and low-contrast players cannot read how many keys remain. | Add a count to the plate row, or a hard outline on a found slot. |
| 22 | `ui_kit.gd:306-317` | `chip(..., painted = false)` is only honoured in the *fallback* branch. `ui_button.png` exists, so the lobby's chips get the painted plate anyway and "the lobby keeps its own look" (`main_menu.gd:2262`) is dead code. | When `painted` is false, skip the art and draw the code chip. |
| 23 | `friends_drawer.gd:224` | The drawer's handle is `visible = false`, so the panel has **no visible close control** — only a scrim tap, Esc or Android back. | Draw a close (X) button on the panel's open edge. |
| 24 | `menu_hub.gd:325` + `main_menu.gd:2351` | A hub entry's title has **no autowrap** and the list's horizontal scrolling is disabled, so a long title (or a ~30 % longer German string) widens the row and clips the right-hand BUY/WEAR column out of the ScrollContainer, unreachable. | Autowrap the title or allow horizontal scroll. |
| 25 | `main_menu.gd:883`, `:440`, `:92` | The dashboard's bottom row is pinned to the **design** bottom (`VIEW.y = 720`), not the live canvas bottom. On a taller canvas — 1280x800 on a 4:3 or 16:10 tablet, 1280x960 on a squat window — QUIT, the WARDROBE bar and the act tiles float 80-240 px above the bottom edge with dead key art below. | Anchor the bottom row to the live canvas height, or keep the design box and centre it vertically. |

---

## Top 3 to fix now

1. **The dashboard row captions are sliced by their own plates** (#2) — it is on every row of the main menu, visible in the render, and it is a two-line fix. Highest visible damage per line of code.
2. **The 20 px mode tabs** (#1) — the dashboard's primary mode switcher is a bad touch target on the platform the build is for. One line in three places.
3. **The sprint chevrons the knob cannot reach** (#3) — the core movement verb's on-screen instruction is impossible to follow. One constant.

Then, still on Android: the challenge requirements that live only in tooltips (#4), the rank steppers (#5) and the 18 px slider grabbers (#8).

## Checked, and NOT a bug (with the evidence, so nobody re-files these)

- **The canvas is never narrower than 1280 in landscape**, so nothing is clipped off the side. Measured under Godot 4.7.2 with `canvas_items` + `expand`:

  | OS window | game canvas |
  |---|---|
  | 1924x1050 (16:9 phone) | 1319x720 |
  | 2400x1080 (20:9 phone) | 1600x720 |
  | 1920x1200 (4:3 tablet) | 1280x800 |
  | 2560x1600 (16:10 tablet) | 1280x800 |
  | 960x720 (squat) | 1280x960 |
  | 800x1280 (portrait) | 1280x2048 |

  Consequences: the death screen's fixed 1280x720 stage (`death_screen.gd:344`) stays on screen at every size, and the tutorial panel (`tutorial.gd:93`, `min(680, viewport.x - 780)`) is 500 px wide at its narrowest, not 180 px.
- **The touch overlay does not starve the GUI.** `TouchControls._input` marks the emulated mouse handled (`touch_controls.gd:101-104`), which *would* make any Button under it untappable — but `main.gd:742-743` hides the touch controls whenever `game_state != "playing"`, the tree is paused or the pause menu is open, and `main.gd:572` keeps that line running while paused. The pause card, death screen and card picker are all real Buttons and all stay tappable. **Fragile though** — any Button added to the HUD layer during play will be dead on a phone. Worth a comment at the call site.
- **The keycap hints are stripped on touch.** The death screen's footer becomes words-alone (`death_screen.gd:579`) and the pause hint is hidden (`floor_hud.gd:255`) — no "[R]" typed at a phone player.
- **FULLSCREEN is hidden on phones in both places** (`menu_hub.gd:231`, `floor_hud.gd:294`).
- **The SafeArea inset is applied** (`safe_area.gd`), and the touch controls are added inside it (`floor_hud.gd:123`), so the notch never eats the stick or the buttons.
- **The HUD status plate under the pause veil** is dimmed to 28 % by the 0.72 black veil (`floor_hud.gd:194`) — still faintly legible, but not broken. It is only left fully bright over the omen pick (`card_choice.gd`), which has no full-screen scrim.

## Notes for whoever picks this up

- **Good, keep it:** the `TAP_HEIGHT` floor inside `UiKit.chip()` (`ui_kit.gd:375`), the 14 px text floor in `UiKit.text()` (`ui_kit.gd:108`), the `keyless()` / `strip_keys()` key-hint stripping, the wake cut hiding the whole HUD (`floor_devil.gd:475`), and the paper map as the only navigation aid.
- **The title screen's Settings is much better than the pause menu's** — percentages, sections (SOUND / CONTROLS / DISPLAY / COMFORT / HEARING / PRIVACY), FULLSCREEN hidden on phones. The pause menu's four sliders are the cheap copy; make it call the same builder.
- **Two visual languages are already in conflict** in the lobby render: the season plate at the top-right reads as a flat dark box while every plate around it is painted horned iron. Same for the `MIRROR 0/15 STARS` / `BESTIARY 0 / 8 MET` separator style (slash vs no slash). Small, but the house rule is one visual language per screen.
