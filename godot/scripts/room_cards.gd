class_name RoomCards
extends RefCounted
## Room cards (plans/16 §5; user, 1 Dec 2026: "like BGMI have room cards ... only if it is there then they can play with
## friends"): hosting a VERSUS room takes one. Joining never does, by code, invite or link. The card is spent when the
## host starts the room's first match, not at CREATE, and covers that room for as many rematches as you like. It comes
## back if the first round never starts (settle), and from the first match with a player you haven't played before
## (began): bringing someone new into the game is never what costs.
## Kept on the device, like everything in the profile. Before a card is ever sold, the server must hold them and the
## relay must turn away a host without one.

const STARTER := 3
## Each Monday 09:00 UTC (the Long Night's week), the weeks you were away included, while you hold under FREE_CAP.
const WEEKLY := 2
const FREE_CAP := 10
const MET_KEPT := 200

## Off under the test runner unless a test turns it on: hosting is then free, as older tests expect.
static var on := RunState.is_game()
## The profile's cards (saved in profile.cfg): how many, the last week that gave some, whether one is spent on a match
## that hasn't begun, and the players you have played (FearFlip IDs, newest last).
static var held := STARTER
static var week := 0
static var owed := false
static var met: Array[String] = []
## The room this launch's last card paid for. Not saved: a room never outlives the launch.
static var paid := ""
## What to say about a card that came back, or Monday's cards: the dashboard shows it once (MenuPass).
static var note := ""


## Week `n`'s cards, once (and those of the weeks since the last visit). A new profile has its STARTER cards, so its
## first week only marks the calendar. Returns how many came.
static func refresh(n: int) -> int:
	if n <= week:
		return 0
	var weeks := 0 if week == 0 else n - week
	week = n
	if held >= FREE_CAP:
		return 0
	var before := held
	held = mini(FREE_CAP, held + WEEKLY * weeks)
	if held > before:
		note = "+%d ROOM CARD%s  ·  THIS WEEK'S" % [held - before, "" if held - before == 1 else "S"]
	return held - before


## You may host: a card in hand, or room `code` is already paid for.
static func can_host(code := "") -> bool:
	return not on or held > 0 or (not code.is_empty() and code == paid)


## The host starts room `code`'s first match: one card, once a room. False when there is none to spend.
static func spend(code: String) -> bool:
	if not can_host(code):
		return false
	if not on or code == paid:
		return true
	held -= 1
	owed = true
	paid = code
	MetaState.save()
	RunState.log_event("room_card", {"why": "spent", "held": held})
	return true


## A round has begun against `rival` (a FearFlip ID, "" when their game sent no card). Both games call it, so both
## remember who they've played. True when your card came back because they're new to you.
static func began(rival: String) -> bool:
	if not on:
		return false
	var is_new := not rival.is_empty() and not knows(rival)
	if not is_new and not owed:
		return false
	var back := owed and is_new
	owed = false
	if back:
		held += 1
		note = "A NEW FRIEND  ·  YOUR ROOM CARD CAME BACK"
	if is_new:
		met.append(rival)
		if met.size() > MET_KEPT:
			met = met.slice(met.size() - MET_KEPT)
	MetaState.save()
	if back:
		RunState.log_event("room_card", {"why": "new_friend", "held": held})
	return back


## Someone you've played: remembered here, or a rival with a match on record from before there were cards.
static func knows(rival: String) -> bool:
	if met.has(rival):
		return true
	for entry in Profile.rivals:
		if entry["id"] == rival:
			return int(entry.get("won", 0)) + int(entry.get("lost", 0)) + int(entry.get("drawn", 0)) > 0
	return false


## Back on the dashboard, or a new launch: a card spent on a match that never began comes back. True if one did.
## `kept` = the room you came back to (BACK TO ROOM): what paid for it still does, unless its card came back.
static func settle(kept := "") -> bool:
	if not owed:
		paid = paid if paid == kept else ""
		return false
	paid = ""
	owed = false
	held += 1
	note = "THE MATCH NEVER BEGAN  ·  ROOM CARD RETURNED"
	MetaState.save()
	RunState.log_event("room_card", {"why": "returned", "held": held})
	return true


static func load_state(cfg: ConfigFile) -> void:
	held = maxi(0, cfg.get_value("room_cards", "held", STARTER))
	week = cfg.get_value("room_cards", "week", 0)
	owed = cfg.get_value("room_cards", "owed", false)
	met.assign(cfg.get_value("room_cards", "met", []))
	paid = ""


static func save_state(cfg: ConfigFile) -> void:
	cfg.set_value("room_cards", "held", held)
	cfg.set_value("room_cards", "week", week)
	cfg.set_value("room_cards", "owed", owed)
	cfg.set_value("room_cards", "met", met)
