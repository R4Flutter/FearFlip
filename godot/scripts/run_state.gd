class_name RunState
extends RefCounted
## The act-run (plans/06 §2): one run = one act. It holds the floor, the run seed, revives used and
## whether the run already ended. Death ends it (a revive brings it back); beating the act's Gate (F10)
## unlocks the next act and ends it too. Static so it survives reload_current_scene(); mirrored to a
## ConfigFile so a relaunch resumes.

const REVIVES_PER_ACT := 3
## Act mastery (plans/06 D6): a floor's grade in points; the second star wants an S average.
const GRADE_POINTS := {"S": 3, "A": 2, "B": 1, "C": 0}
const S_AVERAGE := 2.5
## Bumped when the save's meaning changes: an older save starts a fresh run.
const SAVE_VERSION := 2

static var save_path := "user://save.cfg"
static var current_floor := 1
static var run_seed := 0
## The season whose floors this campaign run plays (plans/14; 0 = none: preseason, the Abyss, every side mode). Its
## floors are Season.floor_seed's mazes, so a retry is the same maze all season; saved, so a run that crosses the
## season line finishes on its own mazes.
static var run_season := 0
static var best_floor := 1
static var revives_used := 0
## Shards banked since this run started: the death screen's "dying still pays".
static var run_shards := 0
## This floor's cards (Cards ids, plans/06 P3): what mod() folds. Dealt from the floor seed and its door.
static var floor_cards: Array[String] = []
## The door taken into this floor ("" on an act's first floor; a Mystery keeps the door it turned out to
## be) and the one into the floor before (doors never offer a Shrine twice running).
static var door := ""
static var last_door := ""
## The cards of the floor just cleared: a door picked afterwards never deals one of them again.
static var _cleared_cards: Array[String] = []
## The run's own cards (plans/06 P4): the omens picked, the curse taken and one "descend" per Gate
## descended. mod() folds them into every floor of the run.
static var run_cards: Array[String] = []
## Choices owed before the next floor plays, oldest first: "curse", "omen", "door" or "gate". Saved, so
## quitting at a picker offers the same choice again on relaunch.
static var picks: Array[String] = []
## The start kit (plans/09): the curse and omens a run of `kit_act` opened with. A retry of that act (main.gd
## _restart_game) plays them again instead of offering the picks; a run started from the menu offers them anew.
static var kit: Array[String] = []
static var kit_act := 0
## This act's record for its stars (reset by start_run and descend): revives used, the grade points and count
## of its floors cleared, and whether you sprinted on any of them.
static var act_revives := 0
static var act_points := 0
static var act_floors := 0
static var act_sprinted := false
## The run's Nightmare Rank (plans/06 P8), fixed as it starts: mod() folds Cards.ranks(rank) into every floor.
static var rank := 0
## The floor this run started on: there is something to continue once you're past it.
static var start_floor := 1
## The run's checkpoint (plans/10 §4): what it held once it stood on its act's Sanctuary with every pick settled, so
## a death past it restarts there (restart_at_sanctuary). Empty until then; a new run or a new act starts without one.
static var sanctuary := {}
## Act I checkpoints every floor (audit G-01; _mark_sanctuary).
static var act_one_checkpoints := true
## True once the run has ended (death or act clear): playing again starts a new run, never resumes it.
static var run_over := false
## The run's kind (plans/06 §6): "campaign" (saved), "daily" (today's ranked try), "practice" (the Daily again,
## for nothing), "race" (the Long Night, plans/11), "versus" (a 1v1 round, plans/12) or "hunt" (the skill moves,
## plans/15). Only a campaign saves mid-run,
## so the others never touch it; leave_daily() reloads the campaign.
static var mode := "campaign"
## In a Daily: its floor (1..Daily.FLOORS) and the date it belongs to.
static var daily_floor := 0
static var daily_date := ""
## In the Long Night: the week whose maze it is.
static var race_week := 0
## In the Hunt: its level, or the drill being practised (-1: none, the real thing).
static var hunt_level := 1
static var hunt_drill := -1
## The playtest log (plans/06 P0, read for the §7 KPIs): one JSON line per event. Only the game writes it: a -s script
## (the test runner) or the editor's own test runner leaves it off unless a test turns it on with its own path.
static var events_path := "user://events.jsonl"
static var log_events := is_game()
static var _session := 0
static var _loaded := false


## Once per process: read the profile and the save, or start a fresh run.
static func load_save() -> void:
	if _loaded:
		return
	_loaded = true
	MetaState.load_profile()
	if _session == 0:
		_session = int(Time.get_unix_time_from_system())
		log_event("session", {"acts": MetaState.acts_unlocked, "shards": MetaState.shards})
	var cfg := ConfigFile.new()
	Portal.pull(save_path)
	if cfg.load(save_path) == OK and cfg.get_value("run", "version", 1) == SAVE_VERSION:
		current_floor = clampi(cfg.get_value("run", "floor", 1), 1, StageRule.MAX_FLOOR)
		run_seed = cfg.get_value("run", "seed", 0)
		run_season = cfg.get_value("run", "season", 0)
		best_floor = cfg.get_value("run", "best_floor", 1)
		revives_used = cfg.get_value("run", "revives_used", 0)
		run_over = cfg.get_value("run", "run_over", false)
		run_shards = cfg.get_value("run", "shards", 0)
		floor_cards.assign(cfg.get_value("run", "cards", []))
		door = cfg.get_value("run", "door", "")
		last_door = cfg.get_value("run", "last_door", "")
		_cleared_cards.assign(cfg.get_value("run", "cleared", []))
		run_cards.assign(cfg.get_value("run", "run_cards", []))
		picks.assign(cfg.get_value("run", "picks", []))
		start_floor = cfg.get_value("run", "start_floor", StageRule.act_start(act()))
		act_revives = cfg.get_value("run", "act_revives", 0)
		act_points = cfg.get_value("run", "act_points", 0)
		act_floors = cfg.get_value("run", "act_floors", 0)
		act_sprinted = cfg.get_value("run", "act_sprinted", false)
		rank = cfg.get_value("run", "rank", 0)
		kit.assign(cfg.get_value("run", "kit", []))
		kit_act = cfg.get_value("run", "kit_act", 0)
		sanctuary = cfg.get_value("run", "sanctuary", {})
	# No floor past the Gate of the last act opened was ever reached (a profile reset or a test save left it behind).
	if not MetaState.abyss_open():
		best_floor = mini(best_floor, StageRule.act_start(MetaState.acts_unlocked) + StageRule.GATE_FLOOR - 1)
	if run_seed == 0 or not MetaState.is_act_unlocked(act()):
		start_run(1, false)


static func save() -> void:
	if not is_campaign():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("run", "version", SAVE_VERSION)
	cfg.set_value("run", "floor", current_floor)
	cfg.set_value("run", "seed", run_seed)
	cfg.set_value("run", "season", run_season)
	cfg.set_value("run", "best_floor", best_floor)
	cfg.set_value("run", "revives_used", revives_used)
	cfg.set_value("run", "run_over", run_over)
	cfg.set_value("run", "shards", run_shards)
	cfg.set_value("run", "cards", floor_cards)
	cfg.set_value("run", "door", door)
	cfg.set_value("run", "last_door", last_door)
	cfg.set_value("run", "cleared", _cleared_cards)
	cfg.set_value("run", "run_cards", run_cards)
	cfg.set_value("run", "picks", picks)
	cfg.set_value("run", "start_floor", start_floor)
	cfg.set_value("run", "act_revives", act_revives)
	cfg.set_value("run", "act_points", act_points)
	cfg.set_value("run", "act_floors", act_floors)
	cfg.set_value("run", "act_sprinted", act_sprinted)
	cfg.set_value("run", "rank", rank)
	cfg.set_value("run", "kit", kit)
	cfg.set_value("run", "kit_act", kit_act)
	cfg.set_value("run", "sanctuary", sanctuary)
	cfg.save(save_path)
	Portal.push(save_path)


## A fresh run from the first floor of `act_number` (StageRule.ABYSS_ACT: the Abyss) at the rank the act picker
## holds, full revives: in a season, Acts I-V play the season's mazes (plans/14), else (and in the Abyss) a new maze.
## Locked acts refuse. Once Act 1 is cleared it opens on a curse offer, and a later act's start owes one omen pick per
## act skipped (the shortcut start kit) plus one per Altar omen slot. `played` = false for the run a fresh profile is
## handed at load: nobody's run yet, so the playtest log doesn't count it.
## `retry` = straight back into the same act (death screen, R R): it plays that act's kit again, no picks.
## A cleared act refuses too (MetaState.act_cleared: no replays), retries included.
static func start_run(act_number: int, played := true, retry := false) -> bool:
	if not MetaState.is_act_unlocked(act_number) or (played and MetaState.act_cleared(act_number)):
		return false
	run_season = Season.current() if act_number <= StageRule.ACT_COUNT else 0
	run_seed = Season.seed_of(run_season) if run_season > 0 else randi() | 1
	current_floor = StageRule.act_start(act_number)
	start_floor = current_floor
	best_floor = maxi(best_floor, current_floor)
	revives_used = 0
	run_over = false
	run_shards = 0
	rank = MetaState.chosen_rank()
	door = ""
	last_door = ""
	_cleared_cards.clear()
	run_cards.clear()
	picks.clear()
	sanctuary = {}
	_new_act()
	if retry and kit_act == act_number:
		run_cards.assign(kit)
	else:
		kit_act = 0  # picked anew; take() keeps the kit once the last start pick is in
		if MetaState.acts_unlocked > 1:
			picks.append("curse")
		for _i in act_number - 1 + MetaState.slots():
			picks.append("omen")
	_deal()
	save()
	if played:
		log_event("run", {"act": act_number, "mode": mode, "kit": run_cards.duplicate()})
	return true


## Today's Daily from its first floor: the ranked try while it's open (unless `practice`), else practice. One
## life, the day's omen and cards, no picks.
static func start_daily(practice: bool) -> void:
	var date := Daily.today()
	mode = "daily" if not practice and Daily.ranked_open(date) else "practice"
	if mode == "daily":
		Daily.begin_ranked(date)
	daily_date = date
	daily_floor = 1
	_start_side_run(Daily.seed_of(date), Daily.STAGE_FLOORS[0], [Daily.omen(date)])


## This week's Long Night (plans/11), again from the start: the week's maze and card, one life, no picks, the same
## kit as everyone (mod() leaves the Altar's torches out).
static func start_race() -> void:
	mode = "race"
	race_week = Race.this_week()
	Race.refresh(race_week)
	_start_side_run(Race.seed_of(race_week), Race.STAGE_FLOOR, [])


## The tutorial (Tutorial: a first launch, or the Guide's PLAY THE TUTORIAL): Act 1's first floor on one maze for
## everyone, no revives, nothing banked or saved.
static func start_tutorial() -> void:
	mode = "tutorial"
	_start_side_run(Tutorial.SEED, 1, [])


## A VERSUS round (plans/12) on the room's seed for it: the same floor on both players' screens, nothing folded in.
static func start_versus(seed_value: int) -> void:
	mode = "versus"
	_start_side_run(seed_value, Versus.STAGE_FLOOR, [])


## The Hunt (plans/15): a level on a new maze, or a drill (Hunt.Drill) on the one they share. Nothing folded in.
static func start_hunt(level: int, drill := -1) -> void:
	mode = "hunt"
	hunt_level = clampi(level, 1, Hunt.open_level)
	hunt_drill = drill
	_start_side_run(Hunt.DRILL_SEED if drill >= 0 else randi_range(1, 0x7FFFFFFE), Hunt.STAGE_FLOOR, [])


## A Daily, a Long Night, a Hunt or a versus round, beside the campaign: its own seed and floor, no revives, nothing owed.
static func _start_side_run(seed_value: int, floor_number: int, cards: Array) -> void:
	run_seed = seed_value
	run_season = 0
	current_floor = floor_number
	rank = 0
	revives_used = REVIVES_PER_ACT
	run_over = false
	run_shards = 0
	door = ""
	last_door = ""
	_cleared_cards.clear()
	run_cards.assign(cards)
	picks.clear()
	_new_act()
	_deal()
	log_event("run", {"act": 0, "mode": mode})


## Back from the Daily or the Long Night: the campaign as its save left it (a fresh run if it never had one).
static func leave_daily() -> void:
	mode = "campaign"
	run_seed = 0
	_loaded = false
	load_save()


static func is_campaign() -> bool:
	return mode == "campaign"


static func is_daily() -> bool:
	return mode == "daily" or mode == "practice"


static func is_race() -> bool:
	return mode == "race"


static func is_versus() -> bool:
	return mode == "versus"


static func is_tutorial() -> bool:
	return mode == "tutorial"


static func is_hunt() -> bool:
	return mode == "hunt"


## One floor on its own, with no time limit: the clock counts up, and R R runs it again.
static func is_one_floor() -> bool:
	return is_race() or is_tutorial() or is_hunt()


## A floor banks its shards and counters: not in practice or the Long Night, where the same maze again would be a farm
## (the Long Night pays its medals once a week instead).
static func banks() -> bool:
	return mode == "campaign" or mode == "daily"


## True in the game itself; false under a -s script (the test runner) or the editor's own test runner.
static func is_game() -> bool:
	var loop := Engine.get_main_loop()
	return loop != null and loop.get_script() == null and not Engine.is_editor_hint()


## One line of the playtest log: `data` plus the event's kind ("e"), unix time ("t") and session ("s").
static func log_event(kind: String, data := {}) -> void:
	if not log_events:
		return
	var line := data.duplicate()
	line.merge({"e": kind, "t": int(Time.get_unix_time_from_system()), "s": _session})
	Telemetry.record(line)  # opt-in remote analytics (audit H-01): queued here, sent only after a yes
	var file := FileAccess.open(events_path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(events_path, FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_line(JSON.stringify(line))


## A Daily floor is over, cleared or died on: its square on the share line. Only the ranked try keeps it.
static func note_daily(square: String, seconds: float) -> void:
	if mode == "daily":
		Daily.add_result(square, seconds)


## Banked shards are kept for good, dead or alive, and counted toward this run.
static func bank(amount: int) -> void:
	run_shards += amount
	MetaState.earn(amount)
	save()


## Death ends the run; use_revive() brings it back. A run that's over owes no more choices.
static func end_run() -> void:
	run_over = true
	picks.clear()
	save()
	log_event("run_end", {"floor": current_floor, "act": act(), "mode": mode, "shards": run_shards})


## The Gate is beaten: the next act opens for good and this run is over (RETURN).
static func clear_act() -> void:
	MetaState.unlock_act(act() + 1)
	end_run()


## The Gate is beaten: the next act opens for good, and the run owes the RETURN / DESCEND choice (below the last
## Gate, DESCEND leads into the Abyss). Before an act that isn't out yet (LiveOps.released_acts), the run just ends.
static func clear_gate() -> void:
	if act() < StageRule.ACT_COUNT and act() >= LiveOps.released_acts:
		clear_act()
		return
	MetaState.unlock_act(act() + 1)
	picks.assign(["gate"])
	save()


## DESCEND: on into the next act's first floor, keeping the omens and the revives left (no refill).
## Every descent pays half again, and the Gate's omen pick comes first.
static func descend() -> void:
	MetaState.unlock_act(act() + 1)
	run_cards.append("descend")
	current_floor = mini(current_floor + 1, StageRule.MAX_FLOOR)
	if current_floor > StageRule.LAST_FLOOR and run_season > 0:
		run_season = 0  # the Abyss below the season's 50 floors stays endless and new every run
		run_seed = randi() | 1
	best_floor = maxi(best_floor, current_floor)
	door = ""
	last_door = ""
	_cleared_cards.clear()
	sanctuary = {}
	_new_act()
	_deal()
	picks.append("omen")
	MetaState.record({"descents": 1})
	save()


## A floor cleared: its grade and whether you sprinted count toward this act's stars; in the Abyss, its depth.
static func note_floor(grade: String, sprinted: bool) -> void:
	if act() == StageRule.ABYSS_ACT:
		MetaState.note_depth(current_floor - StageRule.LAST_FLOOR)
	act_points += GRADE_POINTS.get(grade, 0)
	act_floors += 1
	act_sprinted = act_sprinted or sprinted
	save()


## This act so far: [no revive, S-grade average, under a curse] (plans/06 D6).
static func act_stars() -> Array:
	var cursed := run_cards.any(func(id: String) -> bool: return Cards.kind(id) == "curse")
	return [act_revives == 0, act_floors > 0 and float(act_points) / act_floors >= S_AVERAGE, cursed]


## The Gate is beaten: this act's stars are kept for good, its clear counted for the challenges (a deep run is the
## last Gate on a run from the first floor) and the Nightmare Ranks climb (MetaState.open_ranks). Returns what to
## announce.
static func master_act(gate_grade: String) -> Array[String]:
	var earned := act_stars()
	MetaState.award_stars(act(), earned)
	var counts := {"acts": 1, "clears_act_%d" % act(): 1}
	Season.clear_act(run_season, act())
	if earned[0]:
		counts["acts_clean"] = 1
	if earned[2]:
		counts["acts_cursed"] = 1
	if act() == 1 and not act_sprinted:
		counts["act1_no_sprint"] = 1
	if gate_grade == "S":
		counts["gate_s"] = 1
	if act() == StageRule.ACT_COUNT and start_floor == 1:
		counts["deep_runs"] = 1
	var news := MetaState.record(counts)
	news.append_array(MetaState.open_ranks(rank, act() == StageRule.ACT_COUNT))
	return news


static func _new_act() -> void:
	act_revives = 0
	act_points = 0
	act_floors = 0
	act_sprinted = false


static func act() -> int:
	return StageRule.act_of(current_floor)


## A run worth resuming: still alive and past the floor it started on.
static func has_progress() -> bool:
	return not run_over and current_floor > start_floor


## Same run + same floor = same maze: bug reports replay exactly. A season run's floors are the season's (plans/14).
static func floor_seed() -> int:
	if is_hunt():
		return run_seed  # the drills' one maze must be the same for everyone: never through hash()
	return Season.floor_seed(run_season, current_floor) if run_season > 0 else hash([run_seed, current_floor])


## On to the next floor, through the normal door until choose_door() picks another. It owes an omen
## pick if the floor cleared promised one (Shrine, Sanctuary), then the door choice where there is one.
static func advance_floor() -> void:
	if is_daily():
		daily_floor = mini(daily_floor + 1, Daily.FLOORS)
		current_floor = Daily.STAGE_FLOORS[daily_floor - 1]
		_deal()
		picks.clear()
		return
	var omen_owed := mod("omen_pick", 0.0) > 0.0
	_cleared_cards = floor_cards.duplicate()
	last_door = door
	door = "normal"
	current_floor = mini(current_floor + 1, StageRule.MAX_FLOOR)
	best_floor = maxi(best_floor, current_floor)
	_deal()
	picks.clear()
	if omen_owed:
		picks.append("omen")
	if Cards.offers_doors(StageRule.for_floor(current_floor)):
		picks.append("door")
	_mark_sanctuary()
	save()


## The door picked into this floor (just advanced to): its cards are dealt again through it.
static func choose_door(id: String) -> void:
	door = id
	_deal()
	if id == "mystery" and floor_cards.size() > 1:
		door = floor_cards[1]
	save()


## What the oldest owed pick offers: the same cards on every relaunch (drawn from the run and the floor).
static func pick_options() -> Array[String]:
	var ids: Array[String] = []
	if picks.is_empty():
		return ids
	var draw_seed := hash([run_seed, current_floor, run_cards.size()])
	match picks[0]:
		"curse":
			ids = Cards.curses(draw_seed)
			var week := LiveOps.cursed_week()
			if week != "":
				ids[-1] = week  # the Cursed Week takes the last place (plans/06 E6)
		"omen":
			ids = Cards.omens(draw_seed, MetaState.omen_pool(), run_cards)
		"door":
			ids = Cards.doors(floor_seed(), StageRule.for_floor(current_floor), last_door)
		"gate":
			ids.assign(["return", "descend"])
	return ids


## Settles the oldest owed pick with `id`, one of pick_options() ("" passes: no omen left to offer).
static func take(id: String) -> void:
	if picks.is_empty():
		return
	log_event("pick", {"kind": picks[0], "id": id, "offered": pick_options(), "floor": current_floor})
	var kind: String = picks.pop_front()
	match kind:
		"door":
			choose_door(id)
		"gate":
			if id == "descend":
				descend()
			else:
				clear_act()
		_:
			if id != "" and id != "no_curse":
				run_cards.append(id)
				_deal()  # a curse keeps its twin rule card off the floors
			if picks.is_empty() and current_floor == start_floor:
				kit = run_cards.duplicate()  # the start kit is in: a retry of this act plays it again
				kit_act = act()
	_mark_sanctuary()
	save()


## One mod for this floor: `base` folded through its cards, the run's, the gear worn (MetaState.gear), the run's
## rank and hidden mercy (a campaign floor that keeps killing you), held inside the fairness limits (Cards.fold).
## The Long Night folds only its card: the same kit for everyone on one board. A versus round folds nothing (Versus.mod).
static func mod(key: String, base: float) -> float:
	if is_versus():
		return Versus.mod(key, base)
	if is_hunt():  # the same kit for everyone: a level changes timing only. A drill stages everything itself
		if hunt_drill >= 0 and key in ["traps", "circles", "devil"]:
			return 0.0
		return base * Hunt.FLIP_INTERVAL if key == "flip_interval" else base
	if is_race():
		return Cards.fold(floor_cards + run_cards, key, base)
	var ids: Array[String] = floor_cards + run_cards + MetaState.gear() + Cards.ranks(rank)
	if is_campaign() and MetaState.mercy_on(current_floor):
		ids.append(Cards.MERCY["id"])
	var twist := Season.twist(run_season, current_floor)
	if is_campaign() and not twist.is_empty():
		ids.append(twist)
	return Cards.fold(ids, key, base)


static func _deal() -> void:
	if is_versus() or is_hunt():
		floor_cards.clear()
		return
	if is_race():
		floor_cards = Race.cards(race_week)
		return
	if is_daily():
		floor_cards = Daily.cards(daily_date, daily_floor)
		return
	var exclude: Array = _cleared_cards.duplicate()
	for id in run_cards:
		exclude.append(Cards.find(id).get("rule", ""))
	floor_cards = Cards.deal(floor_seed(), StageRule.for_floor(current_floor), door, exclude, LiveOps.event().get("id", ""))


static func revives_left() -> int:
	return REVIVES_PER_ACT - revives_used


static func use_revive() -> bool:
	if revives_left() <= 0:
		return false
	revives_used += 1
	act_revives += 1
	run_over = false
	save()
	log_event("revive", {"floor": current_floor, "left": revives_left()})  # the run_end logged at the death didn't stick
	return true


## Standing on the act's Sanctuary with nothing owed: the checkpoint is set, once per act. In Act I every floor past the
## first is one (audit G-01: a new player who dies on floor 2 retries floor 2, not the whole act); from Act II on, the
## Sanctuary rule holds.
static func _mark_sanctuary() -> void:
	if not picks.is_empty() or not is_campaign():
		return
	var rule := StageRule.for_floor(current_floor)
	var act_one := act_one_checkpoints and rule.act == 1 and current_floor > StageRule.act_start(1)
	if act_one or (sanctuary.is_empty() and rule.is_sanctuary):
		sanctuary = {"cards": run_cards.duplicate(), "revives_used": revives_used, "act_revives": act_revives,
				"act_points": act_points, "act_floors": act_floors, "act_sprinted": act_sprinted, "floor": current_floor}


## The floor TRY AGAIN goes back to (0: none): the act's Sanctuary, or an Act I floor.
static func checkpoint_floor() -> int:
	if not has_sanctuary():
		return 0
	return int(sanctuary.get("floor", StageRule.act_start(act()) + StageRule.SANCTUARY_FLOOR - 1))


static func has_sanctuary() -> bool:
	return not sanctuary.is_empty() and is_campaign()


## TRY AGAIN after a death past the Sanctuary (plans/10 §4): back onto this act's Sanctuary on a new maze (in a season,
## the season's same mazes: plans/14), holding what the run held when it first got there (cards, revives, the act's star
## record). Shards banked since stay banked.
static func restart_at_sanctuary() -> bool:
	if not has_sanctuary():
		return false
	if run_season == 0:
		run_seed = randi() | 1
	current_floor = checkpoint_floor()
	run_cards.assign(sanctuary["cards"])
	revives_used = sanctuary["revives_used"]
	act_revives = sanctuary["act_revives"]
	act_points = sanctuary["act_points"]
	act_floors = sanctuary["act_floors"]
	act_sprinted = sanctuary["act_sprinted"]
	run_over = false
	door = "normal"
	last_door = ""
	_cleared_cards.clear()
	picks.clear()
	_deal()
	save()
	log_event("sanctuary_restart", {"act": act(), "floor": current_floor})
	return true
