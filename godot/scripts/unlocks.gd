class_name Unlocks
extends RefCounted
## The meta hub's tables (plans/06 P5). The Altar (D2) sells options, never raw power: more omens in the pool,
## starting omen slots, flashlights (side-grades; their mods live in Cards.TORCHES) and the colour of your light
## and of your flip. Challenges (D5) are lifetime counters (MetaState.stats, banked with each floor) that pay
## shards or an Altar item. MetaState holds what a profile owns and has done; this holds what there is.

const KINDS: Array[String] = ["hero", "outfit", "omen", "slot", "torch", "light", "flash"]
## Gear: one of each kind is worn (MetaState.equip); the free one until you pick another.
const EQUIP_KINDS: Array[String] = ["hero", "outfit", "torch", "light", "flash"]
## The only kinds real money may ever buy (ARCHITECTURE.md rule 7, audit E-01): looks. Omens, slots and torches change
## a run's odds (RunState.mod folds them), so they stay shards-only, and shards are never sold. A store item ("sku")
## on any other kind fails test_unlocks.
const SELLABLE_KINDS: Array[String] = ["hero", "outfit", "light", "flash"]
## Altar items. Omens and torches take their name, text and mods from Cards. "after" = owned first; cost 0 = yours
## from the start; "event" = sold only while that event runs (Cards.EVENTS, plans/06 P9), kept for good once bought.
## Prices climb gently: for a new profile the next unlock is never more than 2 runs away (P5 gate).
## Heroes ("hero", user 22 Nov 2026: more characters to come): the body you play in the lobby, every maze, VERSUS and
## the race ghost. A new one = a Mixamo-rigged FBX baked by tools/retarget_mixamo.py with its idle and kipup clips
## (test_unlocks checks every row) to a GLB in assets/character/, then one row here with its "model"; a portrait at
## assets/images/cards/<id>.png shows on its Altar row if it's there. "card" = its Wardrobe portrait (a render of the body).
## Outfits ("outfit", user 22 Nov 2026: mythic suits, never real clothes): what the hero wears, changed in the Wardrobe
## (WardrobeScreen). "model" = the hero in it, fitted by tools/fit_outfit.py on the same skeleton and clips; "hero" =
## the only hero it fits (none: any); "parts" = pictures floating round the body (OutfitAura); "glow" its colour;
## "rarity" a RARITY key. "gift" = a season's gift: never sold, yours once claimed (MetaState.claim_gift) from the day
## that season opens. "pass" = a season's Fear Pass look (SeasonPass), won at level "pass_level" that season and bought
## with shards (its "cost") from the next one.
const RARITY := {"COMMON": Color(0.62, 0.66, 0.72), "MYTHIC": Color(1.0, 0.56, 0.16)}
const ALTAR: Array[Dictionary] = [
	{"id": "hero_survivor", "kind": "hero", "cost": 0, "name": "THE SURVIVOR", "text": "Woke up in the maze. Means to leave it.", "model": "res://assets/character/body_base.glb",
			"card": "res://assets/character/body_base_card.png"},
	# The user's MetaHuman (5 Dec 2026), in its grey shirt and shorts: built by tools/build_metahuman_hero.py.
	{"id": "hero_fearflip", "kind": "hero", "cost": 300, "name": "FEARFLIP HERO", "text": "Grey shirt, bare feet, hair in his eyes. He runs the maze the way he woke in it.",
			"model": "res://assets/character/hero_fearflip.glb", "card": "res://assets/character/hero_fearflip_card.png"},
	{"id": "outfit_waking", "kind": "outfit", "cost": 0, "name": "WAKING CLOTHES", "text": "What he woke up in: a black shirt, nothing for the cold.",
			"rarity": "COMMON", "card": "res://assets/character/body_base_card.png"},
	{"id": "outfit_keywarden", "kind": "outfit", "cost": 0, "gift": 1, "hero": "hero_survivor", "name": "KEYWARDEN",
			"text": "Navy and gold, sealed with the vault's own lock. The maze's keys circle him, and every door knows his name.",
			"rarity": "MYTHIC", "glow": Color(1.0, 0.8, 0.32), "model": "res://assets/outfits/keywarden/keywarden.glb",
			"card": "res://assets/outfits/keywarden/card.png", "splash": "res://assets/outfits/keywarden/splash.png",
			"parts": {"halo": "res://assets/outfits/keywarden/part_halo.png", "key": "res://assets/outfits/keywarden/part_key.png"},
			"includes": ["THE KEYWARDEN SUIT", "GEAR-LOCK HALO", "ORBITING KEYS", "GOLDEN EMBERS"]},
	{"id": "outfit_crimson_keywarden", "kind": "outfit", "cost": 1200, "pass": 1, "pass_level": 40, "hero": "hero_survivor", "name": "CRIMSON KEYWARDEN",
			"text": "The Keywarden's coat, dyed crimson. The bell tolls once for whoever wears it.",
			"rarity": "MYTHIC", "glow": Color(1.0, 0.42, 0.2), "model": "res://assets/outfits/crimson_keywarden/crimson_keywarden.tscn",
			"card": "res://assets/outfits/crimson_keywarden/card.png",
			"parts": {"halo": "res://assets/outfits/keywarden/part_halo.png", "key": "res://assets/outfits/keywarden/part_key.png"},
			"includes": ["THE CRIMSON SUIT", "GEAR-LOCK HALO", "ORBITING KEYS", "RED EMBERS"]},
	{"id": "twin_flip", "kind": "omen", "cost": 70},
	{"id": "feather_step", "kind": "omen", "cost": 90},
	{"id": "cartographer", "kind": "omen", "cost": 110},
	{"id": "locksmith", "kind": "omen", "cost": 130},
	{"id": "blood_pact", "kind": "omen", "cost": 150},
	{"id": "ghost_sight", "kind": "omen", "cost": 170},
	{"id": "last_breath", "kind": "omen", "cost": 200},
	{"id": "lantern_heart", "kind": "omen", "cost": 220},
	{"id": "echo_step", "kind": "omen", "cost": 240},
	{"id": "soft_soles", "kind": "omen", "cost": 260},
	{"id": "slot_1", "kind": "slot", "cost": 180, "name": "OMEN SLOT I", "text": "Every run starts with an omen pick."},
	{"id": "slot_2", "kind": "slot", "cost": 300, "after": "slot_1", "name": "OMEN SLOT II", "text": "Every run starts with a second omen pick."},
	{"id": "old_torch", "kind": "torch", "cost": 0},
	{"id": "lantern", "kind": "torch", "cost": 100},
	{"id": "uv_light", "kind": "torch", "cost": 160, "after": "lantern"},
	{"id": "camera_flash", "kind": "torch", "cost": 240, "after": "uv_light"},
	{"id": "cold_light", "kind": "light", "cost": 0, "name": "COLD LIGHT", "text": "The torch's own pale blue.", "color": Color(0.68, 0.82, 1.0)},
	{"id": "ember_light", "kind": "light", "cost": 80, "name": "EMBER LIGHT", "text": "A warm orange beam, like the last of a fire.", "color": Color(1.0, 0.72, 0.45)},
	{"id": "bone_light", "kind": "light", "cost": 120, "name": "BONE LIGHT", "text": "Plain white, the colour of old paper.", "color": Color(1.0, 0.96, 0.88)},
	{"id": "blood_light", "kind": "light", "cost": 140, "name": "BLOOD LIGHT", "text": "Red, so you see the maze the way he does.", "color": Color(1.0, 0.42, 0.38)},
	{"id": "spectral_light", "kind": "light", "cost": 180, "name": "SPECTRAL LIGHT", "text": "A sickly green glow, cold as a ghost story.", "color": Color(0.6, 1.0, 0.72)},
	{"id": "world_flash", "kind": "flash", "cost": 0, "name": "WORLD FLASH", "text": "Each flip flashes the colour of the world you land in."},
	{"id": "gold_flash", "kind": "flash", "cost": 100, "name": "GOLD FLASH", "text": "Each flip flashes gold.", "color": Color(1.0, 0.78, 0.3)},
	{"id": "void_flash", "kind": "flash", "cost": 150, "name": "VOID FLASH", "text": "Each flip blinks violet-black, like falling asleep.", "color": Color(0.3, 0.0, 0.45)},
	{"id": "tolling_light", "kind": "light", "cost": 160, "pass": 1, "pass_level": 5, "name": "TOLLING LIGHT", "text": "Old brass, the colour of a bell just struck.", "color": Color(1.0, 0.82, 0.42)},
	{"id": "grave_light", "kind": "light", "cost": 180, "pass": 1, "pass_level": 15, "name": "GRAVE LIGHT", "text": "Cold teal, like water at the bottom of a well.", "color": Color(0.42, 0.95, 0.9)},
	{"id": "dusk_light", "kind": "light", "cost": 200, "pass": 1, "pass_level": 25, "name": "DUSK LIGHT", "text": "Deep violet, the last of the sky before it shuts.", "color": Color(0.74, 0.56, 1.0)},
	{"id": "bell_flash", "kind": "flash", "cost": 160, "pass": 1, "pass_level": 8, "name": "BELL FLASH", "text": "Each flip rings out in bright brass.", "color": Color(1.0, 0.85, 0.5)},
	{"id": "grave_flash", "kind": "flash", "cost": 180, "pass": 1, "pass_level": 18, "name": "GRAVE FLASH", "text": "Each flip floods with cold teal.", "color": Color(0.2, 0.85, 0.8)},
	{"id": "dusk_flash", "kind": "flash", "cost": 200, "pass": 1, "pass_level": 28, "name": "DUSK FLASH", "text": "Each flip blooms violet.", "color": Color(0.62, 0.35, 1.0)},
	{"id": "moonblood_light", "kind": "light", "cost": 120, "event": "blood_moon", "name": "MOONBLOOD LIGHT", "text": "A deep rose beam under the red moon. Sold during the Blood Moon only.", "color": Color(1.0, 0.3, 0.45)},
	{"id": "blood_moon_flash", "kind": "flash", "cost": 150, "event": "blood_moon", "name": "BLOOD MOON FLASH", "text": "Each flip flashes the red of the moon. Sold during the Blood Moon only.", "color": Color(0.85, 0.08, 0.05)},
	{"id": "frost_light", "kind": "light", "cost": 120, "event": "frozen_nightmare", "name": "FROST LIGHT", "text": "An icy cyan beam. Sold during the Frozen Nightmare only.", "color": Color(0.7, 0.95, 1.0)},
	{"id": "frostbite_flash", "kind": "flash", "cost": 150, "event": "frozen_nightmare", "name": "FROSTBITE FLASH", "text": "Each flip flashes snow-white. Sold during the Frozen Nightmare only.", "color": Color(0.92, 0.97, 1.0)},
]

## Challenges (the profile's badges): once MetaState.stat(stat) reaches goal they pay "shards" or "item" (an Altar item; its price in
## shards if you own it already). The counters are MetaState.record()'s keys.
const CHALLENGES: Array[Dictionary] = [
	{"id": "first_light", "name": "FIRST LIGHT", "text": "Clear a floor.", "stat": "floors", "goal": 1, "shards": 10},
	{"id": "night_shift", "name": "NIGHT SHIFT", "text": "Clear 10 floors.", "stat": "floors", "goal": 10, "shards": 25},
	{"id": "deep_sleeper", "name": "DEEP SLEEPER", "text": "Clear 25 floors.", "stat": "floors", "goal": 25, "item": "bone_light"},
	{"id": "insomniac", "name": "INSOMNIAC", "text": "Clear 50 floors.", "stat": "floors", "goal": 50, "shards": 80},
	{"id": "the_long_night", "name": "THE LONG NIGHT", "text": "Clear 100 floors.", "stat": "floors", "goal": 100, "shards": 150},
	{"id": "keyholder", "name": "KEYHOLDER", "text": "Pick up 10 keys.", "stat": "sigils", "goal": 10, "shards": 15},
	{"id": "ring_of_keys", "name": "RING OF KEYS", "text": "Pick up 50 keys.", "stat": "sigils", "goal": 50, "shards": 40},
	{"id": "warden", "name": "WARDEN", "text": "Pick up 200 keys.", "stat": "sigils", "goal": 200, "shards": 100},
	{"id": "finders_keepers", "name": "FINDERS KEEPERS", "text": "Open 10 chests.", "stat": "chests", "goal": 10, "shards": 20},
	{"id": "chest_hunter", "name": "CHEST HUNTER", "text": "Open 25 chests.", "stat": "chests", "goal": 25, "item": "locksmith"},
	{"id": "hoarder", "name": "HOARDER", "text": "Open 75 chests.", "stat": "chests", "goal": 75, "shards": 80},
	{"id": "too_close", "name": "TOO CLOSE", "text": "Survive 5 Close Calls.", "stat": "close_calls", "goal": 5, "shards": 20},
	{"id": "nerves_of_steel", "name": "NERVES OF STEEL", "text": "Survive 25 Close Calls.", "stat": "close_calls", "goal": 25, "item": "gold_flash"},
	{"id": "untouchable", "name": "UNTOUCHABLE", "text": "Survive 75 Close Calls.", "stat": "close_calls", "goal": 75, "shards": 120},
	{"id": "slip_away", "name": "WIDE AWAKE", "text": "Ride out Flipping Time 10 times.", "stat": "nightmares", "goal": 10, "shards": 20},
	{"id": "phase_walker", "name": "SLEEPWALKER", "text": "Ride out Flipping Time 50 times.", "stat": "nightmares", "goal": 50, "item": "echo_step"},
	{"id": "between_worlds", "name": "BETWEEN WORLDS", "text": "Ride out Flipping Time 150 times.", "stat": "nightmares", "goal": 150, "shards": 100},
	{"id": "blink", "name": "BLINK", "text": "Live through 50 flips.", "stat": "flips", "goal": 50, "shards": 15},
	{"id": "flicker", "name": "FLICKER", "text": "Live through 250 flips.", "stat": "flips", "goal": 250, "item": "void_flash"},
	{"id": "world_weary", "name": "WORLD WEARY", "text": "Live through 1,000 flips.", "stat": "flips", "goal": 1000, "shards": 100},
	{"id": "clean_escape", "name": "CLEAN ESCAPE", "text": "Earn an S grade.", "stat": "grade_s", "goal": 1, "shards": 15},
	{"id": "perfectionist", "name": "PERFECTIONIST", "text": "Earn 10 S grades.", "stat": "grade_s", "goal": 10, "shards": 50},
	{"id": "flawless", "name": "FLAWLESS", "text": "Earn 30 S grades.", "stat": "grade_s", "goal": 30, "shards": 120},
	{"id": "awakened", "name": "AWAKENED", "text": "Clear Act 1.", "stat": "clears_act_1", "goal": 1, "shards": 50},
	{"id": "no_longer_hunted", "name": "NO LONGER HUNTED", "text": "Clear Act 2.", "stat": "clears_act_2", "goal": 1, "shards": 75},
	{"id": "mind_unbroken", "name": "MIND UNBROKEN", "text": "Clear Act 3.", "stat": "clears_act_3", "goal": 1, "shards": 100},
	{"id": "steady_hands", "name": "STEADY HANDS", "text": "Clear Act 4.", "stat": "clears_act_4", "goal": 1, "shards": 125},
	{"id": "breaker_broken", "name": "THE BREAKER BROKEN", "text": "Clear Act 5 and escape.", "stat": "clears_act_5", "goal": 1, "shards": 200},
	{"id": "no_second_chances", "name": "NO SECOND CHANCES", "text": "Clear an act without a revive.", "stat": "acts_clean", "goal": 1, "shards": 60},
	{"id": "cursed_and_alive", "name": "CURSED AND ALIVE", "text": "Clear an act with a curse.", "stat": "acts_cursed", "goal": 1, "shards": 80},
	{"id": "soft_steps", "name": "SOFT STEPS", "text": "Clear Act 1 without sprinting.", "stat": "act1_no_sprint", "goal": 1, "item": "soft_soles"},
	{"id": "gatecrasher", "name": "GATECRASHER", "text": "Earn an S grade on a Gate.", "stat": "gate_s", "goal": 1, "shards": 60},
	{"id": "going_deeper", "name": "GOING DEEPER", "text": "Descend from a Gate.", "stat": "descents", "goal": 1, "shards": 40},
	{"id": "no_way_back", "name": "NO WAY BACK", "text": "Descend 3 times.", "stat": "descents", "goal": 3, "shards": 100},
	{"id": "deep_run", "name": "DEEP RUN", "text": "Floor 1 to floor 50 in one run.", "stat": "deep_runs", "goal": 1, "shards": 300},
	{"id": "again_and_again", "name": "AGAIN AND AGAIN", "text": "Die 10 times. It's how you learn.", "stat": "deaths", "goal": 10, "shards": 25},
	{"id": "light_feet", "name": "LIGHT FEET", "text": "Crack 10 floors under you and keep walking.", "stat": "cracks", "goal": 10, "shards": 20},
	{"id": "reader", "name": "READER", "text": "Find 5 lore notes.", "stat": "notes", "goal": 5, "shards": 25},
	{"id": "archivist", "name": "ARCHIVIST", "text": "Find all 30 lore notes.", "stat": "notes", "goal": 30, "shards": 150},
	{"id": "safe_haven", "name": "SAFE HAVEN", "text": "Step into 20 safe circles.", "stat": "circles", "goal": 20, "shards": 15},
	# VERSUS (plans/12), counted by Profile.note_round: a round someone left counts for nothing.
	{"id": "first_escape", "name": "FIRST ESCAPE", "text": "Escape a VERSUS round as the runner.", "stat": "vs_escapes", "goal": 1, "shards": 15},
	{"id": "escape_artist", "name": "ESCAPE ARTIST", "text": "Escape 10 VERSUS rounds.", "stat": "vs_escapes", "goal": 10, "shards": 60},
	{"id": "first_hunt", "name": "FIRST HUNT", "text": "Win a VERSUS round as the Devil.", "stat": "vs_devil_wins", "goal": 1, "shards": 15},
	{"id": "master_devil", "name": "MASTER DEVIL", "text": "Win 25 VERSUS rounds as the Devil.", "stat": "vs_devil_wins", "goal": 25, "shards": 120},
	{"id": "head_to_head", "name": "HEAD TO HEAD", "text": "Win 10 VERSUS matches.", "stat": "vs_wins", "goal": 10, "shards": 80},
]


## An Altar item with its card's name, text and mods ({} for an unknown id).
static func item(id: String) -> Dictionary:
	for entry: Dictionary in ALTAR:
		if entry["id"] == id:
			return Cards.find(id).merged(entry)
	return {}


static func challenge(id: String) -> Dictionary:
	for entry: Dictionary in CHALLENGES:
		if entry["id"] == id:
			return entry
	return {}


## The free item of a gear kind: worn until you equip another.
static func default_gear(kind: String) -> String:
	for entry: Dictionary in ALTAR:
		if entry["kind"] == kind and entry["cost"] == 0 and not entry.has("gift"):
			return entry["id"]
	return ""


## The rows of one kind, in Altar order.
static func of_kind(kind: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for entry: Dictionary in ALTAR:
		if entry["kind"] == kind:
			rows.append(entry)
	return rows
