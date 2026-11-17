# FearFlip: Microsoft Store submission sheet

Everything Partner Center asks for, in its order. Paste the text as it is.

## 1. Reserve the name, then build the package
1. Partner Center > Apps and games > **New product** > MSIX or PWA app > reserve **FearFlip**.
2. Product management > **Product identity**: copy *Package/Identity/Name*, *Package/Identity/Publisher* and
   *Package/Properties/PublisherDisplayName*.
3. From the worktree root:
   ```
   powershell -ExecutionPolicy Bypass -File store\build_msix.ps1 -Export -Name "<Identity/Name>" -Publisher "<Identity/Publisher>" -PublisherDisplayName "<PublisherDisplayName>"
   ```
4. Upload `build\msix\FearFlip_1.0.0.0_x64.msix` under **Packages**. For each update, raise `-Version` (1.0.1.0, ...; the last number stays 0).

## 2. Properties
- **Category:** Games > Action & adventure (secondary: Puzzle & trivia is a fit for the maze side; leave it off if unsure).
- **Privacy policy URL:** https://fearflip.pages.dev/privacy.html (open it once to check it's live).
- **Website:** https://fearflip.pages.dev
- **Support contact:** your support email.
- **Game settings:** single player only; no online multiplayer, no co-op, no cross-play in this build.
- **Product declarations:** no in-app purchases, no ads.

## 3. Age ratings (IARC questionnaire)
Answer for what this build does:
- Violence: fantasy horror. A demon chases you; when it catches you the screen cuts to GAME OVER. No dismemberment, no realistic gore shown in play.
- Fear: yes, horror themes, jump scares (the Devil's roar, wall breaches).
- Blood: blood-red art and splatter on menus (stylised, not on characters being hurt).
- Language, sex, drugs, gambling: none.
- User interaction / user-generated content / sharing location: **no** (VERSUS and player search are off in this build).
- Digital purchases: none.

## 4. Store listing (English)
**Description**
> Something woke up behind you.
>
> FearFlip is a first-person horror maze. Every floor is a dark labyrinth with keys hidden in boxes down its dead ends. Find them, open the chest, and get out before the clock runs dry. You are not alone: the Devil always knows where you are. It is faster when it's far, slower up close, and it walks through walls when the world flips.
>
> At random, after a warning, the maze flips into NIGHTMARE: the same corridors, redder, and your controls turn against you until it lets go. Read your paper map, sprint when you must, and stand in a safe circle when it gets too close.
>
> - Five acts of ten floors, then the endless Abyss
> - The world flips from WAKE to NIGHTMARE on its own: learn to ride it out
> - A hunter that reads your every move, and the Devil Cam to watch it come
> - Keys in boxes, a paper map, traps that creak before they break, safe circles that drain
> - Seasons: 50 fixed floors that everyone plays for eight weeks
> - The Daily Nightmare: one maze, one try, a new one every day
> - The Long Night: one weekly race maze, your ghost runs it beside you, four medals to earn
> - The Altar, the Mirror, the Bestiary and the Archive: omens to unlock, stars to earn, lore to read
> - Reduce Flashing and Reduce Motion options, mouse and gamepad

**Short description (for search):** A first-person horror maze where the world flips into NIGHTMARE and the Devil always finds you.

**Features (one per line, max 20):**
- First-person horror maze
- The world flips from WAKE to NIGHTMARE at random
- A hunter that always knows where you are
- Five acts, fifty floors, and the endless Abyss
- 8-week seasons of fixed floors
- The Daily Nightmare and the weekly Long Night race
- Unlock omens at the Altar, earn stars in the Mirror
- Keyboard + mouse and gamepad
- Comfort options: reduce flashing, reduce motion

**Keywords (max 7):** horror, maze, survival, first person, escape, demon, labyrinth

**Copyright:** © 2026 FearFlip

## 5. Images (all in this folder)
| Partner Center slot | File |
|---|---|
| Screenshots (1920x1080, add 4 to 10) | `screenshots/*.png` |
| 1:1 Box art | `box_art_1080x1080.png` |
| 2:3 Poster art | `poster_art_720x1080.png` |
| 16:9 Super hero art | `hero_art_1920x1080.png` |
| 1:1 App tile icon | `tile_icon_300x300.png` |

## 6. System requirements
- **Minimum:** Windows 10 version 1809 (x64), DirectX 11 or OpenGL 3.3 graphics, 4 GB RAM, 1 GB free space.
- **Recommended:** 8 GB RAM, a GPU from 2016 or later (GTX 1050 / RX 560 class).
- **Input:** keyboard + mouse, or an Xbox controller.

## 7. Before you press Submit
- Play one full floor in the packed build (`build\windows\FearFlip.exe`), including a pause and a death.
- Optional local certification: Windows App Cert Kit (`C:\Program Files (x86)\Windows Kits\10\App Certification Kit\appcert.exe`) against the installed package; needs Developer Mode and an admin prompt.
