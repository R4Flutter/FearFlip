extends McpTestSuite
## The post-match ladder (plans/14 §4): the move a result page plays (Season.snapshot/steps/take_move) and the screen
## that plays it (scripts/league_progress.gd). A gain fills one rank's ring; a promotion fills it and carries the
## overflow into the next rank; several ranks pass one by one; a loss runs it back and may drop a sub-tier, never a tier;
## a seal holds the ring full. A move is shown once, a VERSUS round pays once, and showing never pays.

const LeagueProgress := preload("res://scripts/league_progress.gd")
const SAVE := "user://test_league_save.cfg"
const PROFILE := "user://test_league_profile.cfg"


func suite_name() -> String:
	return "league_progress"


func setup() -> void:
	MetaState.profile_path = PROFILE
	RunState.save_path = SAVE
	for path in [PROFILE, SAVE]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	MetaState._loaded = false
	RunState._loaded = false
	RunState.load_save()
	Season.on = true
	Season.at = Season.opens(1) + 3600.0
	Season.saving = false
	_ladder(0)


func teardown() -> void:
	_ladder(0)
	Season.held = 0
	Season.on = false
	Season.at = 0.0
	Season.saving = true
	for path in [PROFILE, SAVE]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	MetaState._loaded = false
	RunState._loaded = false
	RunState.load_save()


## Season 1, `points` dread, no medals, seals or Ward, nothing counted today, no move waiting.
func _ladder(points: int) -> void:
	Season.held = 1
	Season.dread = points
	Season.start_dread = 0
	Season.medals = {}
	Season.night_seal = false
	Season.ward = false
	Season.lantern_day = ""
	Season.lantern_streak = 0
	Season.gain_day = ""
	Season.gained = 0
	Season.versus_day = ""
	Season.versus_rounds = 0
	Season.versus_rivals = {}
	Season.versus_paid = []
	Season.take_move()


## Every seal broken: ACT I's, ACT III's and ACT V's Gates and a Long Night medal.
func _unseal() -> void:
	for act in [1, 3, 5]:
		Season.medals[Season.gate_floor(act)] = 1
	Season.night_seal = true


func _step(step: Dictionary, rank: String, ring_from: float, ring_to: float, end: String) -> void:
	assert_eq(Season.rank_name(int(step["tier"]), int(step["sub"])), rank)
	assert_true(is_equal_approx(float(step["ring_from"]), ring_from), "%s's ring starts at %s, not %s" % [rank, ring_from, step["ring_from"]])
	assert_true(is_equal_approx(float(step["ring_to"]), ring_to), "%s's ring ends at %s, not %s" % [rank, ring_to, step["ring_to"]])
	assert_eq(step["end"], end)


# --- The move (Season) ----------------------------------------------------------------------------------------------

func test_a_gain_inside_one_rank_fills_part_of_its_ring() -> void:
	_ladder(1020)
	assert_eq(Season.pay("daily", 33), 33)
	var move := Season.take_move()
	assert_eq(move["from"]["name"], "GOLD V")
	assert_eq(move["to"]["dread"], 1053)
	assert_eq(move["to"]["next"], "GOLD IV")
	assert_eq(move["to"]["need"], 47, "the way to the next rank")
	assert_eq(move["roads"], {"daily": 33})
	var steps := Season.steps(move["from"], move["to"])
	assert_eq(steps.size(), 1)
	_step(steps[0], "GOLD V", 0.2, 0.53, "")


func test_a_promotion_fills_the_ring_and_carries_the_overflow() -> void:
	_ladder(1080)
	Season.pay("versus", 70)
	var move := Season.take_move()
	var steps := Season.steps(move["from"], move["to"])
	assert_eq(steps.size(), 2)
	_step(steps[0], "GOLD V", 0.8, 1.0, "up")
	assert_eq([steps[0]["points_from"], steps[0]["points_to"]], [1080.0, 1100.0])
	_step(steps[1], "GOLD IV", 0.0, 0.5, "")
	assert_eq([steps[1]["points_from"], steps[1]["points_to"]], [1100.0, 1150.0], "the overflow counts on in the new rank")


func test_several_ranks_pass_one_by_one_across_a_tier() -> void:
	_ladder(950)
	Season.pay("floors", 260)
	var move := Season.take_move()
	assert_eq(move["from"]["name"], "SILVER I")
	assert_eq(move["to"]["name"], "GOLD III")
	var steps := Season.steps(move["from"], move["to"])
	assert_eq(steps.size(), 4)
	_step(steps[0], "SILVER I", 0.5, 1.0, "up")
	_step(steps[1], "GOLD V", 0.0, 1.0, "up")
	_step(steps[2], "GOLD IV", 0.0, 1.0, "up")
	_step(steps[3], "GOLD III", 0.0, 0.1, "")


func test_a_loss_runs_the_ring_back_and_can_drop_a_sub_tier() -> void:
	_ladder(1601)
	_unseal()
	assert_eq(Season.tier_name(), "PLATINUM IV")
	assert_eq(Season.versus(false, "FF-100001", "9/1"), -Season.VERSUS_LOSS)
	var move := Season.take_move()
	assert_eq(move["roads"], {"versus": -3})
	var steps := Season.steps(move["from"], move["to"])
	assert_eq(steps.size(), 2)
	_step(steps[0], "PLATINUM IV", 0.01, 0.0, "down")
	_step(steps[1], "PLATINUM V", 1.0, 0.98, "")


func test_you_never_drop_a_tier_and_the_screen_says_why() -> void:
	_ladder(1501)
	_unseal()
	assert_eq(Season.versus(false, "FF-100002", "9/1"), -1, "down to PLATINUM's floor, no further")
	assert_eq(Season.versus(false, "FF-100003", "9/2"), 0)
	assert_eq(Season.dread, 1500)
	assert_eq(Season.tier_name(), "PLATINUM V")
	var move := Season.take_move()
	assert_contains(move["notes"], "floor")


func test_a_seal_holds_the_ring_full_and_names_the_way_through() -> void:
	_ladder(1540)
	Season.pay("floors", 10)
	var move := Season.take_move()
	assert_eq(move["to"]["name"], "GOLD I", "held under PLATINUM until ACT I's Gate falls")
	assert_eq(move["to"]["need"], 0)
	assert_eq(move["to"]["seal"], Season.SEALS["act1"])
	_step(Season.steps(move["from"], move["to"])[0], "GOLD I", 1.0, 1.0, "")


func test_breaking_a_seal_promotes_through_the_ranks_it_held_back() -> void:
	_ladder(1590)
	var paid := Season.record(1, Season.gate_floor(1), "gold")
	assert_eq(paid, Season.RECORD_DREAD[3] + Season.GATE_DREAD)
	var move := Season.take_move()
	assert_eq(move["from"]["name"], "GOLD I", "the move starts before the seal broke")
	assert_eq(move["to"]["name"], "PLATINUM IV")
	var steps := Season.steps(move["from"], move["to"])
	assert_eq(steps.size(), 3)
	_step(steps[0], "GOLD I", 1.0, 1.0, "up")
	_step(steps[1], "PLATINUM V", 0.9, 1.0, "up")
	_step(steps[2], "PLATINUM IV", 0.0, 0.16, "")


func test_the_top_of_the_ladder_has_no_rank_above() -> void:
	_ladder(3050)
	_unseal()
	Season.pay("night", 25)
	var move := Season.take_move()
	assert_eq(move["to"]["name"], "MINOTAUR")
	assert_eq(move["to"]["next"], "")
	assert_true(Season.rank_above(Season.top_tier(), 0).is_empty())
	_step(Season.steps(move["from"], move["to"])[0], "MINOTAUR", 1.0, 1.0, "")


func test_a_move_is_shown_once() -> void:
	_ladder(1020)
	Season.versus(true, "FF-100004", "5/1")
	var move := Season.take_move()
	assert_eq(move["roads"], {"versus": Season.VERSUS_WIN})
	assert_eq(Season.take_move(), {}, "taken: no screen plays it again")


func test_a_move_from_a_season_that_ended_is_dropped() -> void:
	_ladder(1020)
	Season.pay("daily", 10)
	Season.held = 2
	assert_eq(Season.take_move(), {})


func test_a_round_pays_once_however_often_it_is_reported() -> void:
	_ladder(1020)
	assert_eq(Season.versus(true, "FF-100005", "77/1"), Season.VERSUS_WIN)
	assert_eq(Season.versus(true, "FF-100005", "77/1"), 0, "the same round again")
	assert_eq(Season.dread, 1020 + Season.VERSUS_WIN)
	assert_eq(Season.versus_rounds, 1, "and it used one of the day's counted rounds once")
	var cfg := ConfigFile.new()
	Season.save_state(cfg)
	Season.versus_paid = []
	Season.load_state(cfg)
	assert_contains(Season.versus_paid, "77/1", "kept in the profile, so a reload can't pay it again")
	assert_eq(Season.versus(true, "FF-100005", "77/2"), Season.VERSUS_WIN, "the next round is its own")


func test_a_round_that_moves_nothing_still_says_why() -> void:
	_ladder(1020)
	Season.versus(false, "FF-100006", "1/1")
	assert_contains(Season.take_move()["notes"], "safe", "no loss below PLATINUM")
	_ladder(1601)
	_unseal()
	Season.ward = true
	assert_eq(Season.versus(false, "FF-100007", "2/1"), 0)
	assert_false(Season.ward)
	assert_contains(Season.take_move()["notes"], "ward")
	_ladder(1020)
	Season.versus_day = Season.today()
	Season.versus_rounds = Season.VERSUS_ROUNDS
	assert_eq(Season.versus(true, "FF-100008", "3/1"), 0)
	assert_contains(Season.take_move()["notes"], "capped")


func test_tier_names_are_unchanged() -> void:
	for points: int in [0, 99, 100, 499, 500, 1250, 1499]:
		_ladder(points)
		var t := Season.tier()
		assert_eq(Season.tier_name(), Season.TIERS[t]["name"] + " " + Season.SUB_NUMERALS[Season.sub_tier()])
	_ladder(3400)
	_unseal()
	assert_eq(Season.tier_name(), "MINOTAUR")


# --- The screen (league_progress.gd) ----------------------------------------------------------------------------

func _screen(move: Dictionary) -> LeagueProgress:
	var screen := LeagueProgress.new()
	screen.move = move
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	track(screen)
	return screen


func test_skip_lands_the_last_rank_and_continue_closes() -> void:
	_ladder(1080)
	Season.pay("versus", 70)
	var screen := _screen(Season.take_move())
	assert_eq(screen._name.text, "GOLD V", "it opens on the rank you had")
	assert_eq(screen._gain.text, "+0")
	assert_true(is_equal_approx(screen._ring.fill, 0.8))
	assert_true(screen._skip.has_focus(), "SKIP takes the focus from the page under it")
	screen._press()
	assert_eq(screen._name.text, "GOLD IV")
	assert_eq(screen._numeral.text, "IV")
	assert_eq(screen._gain.text, "+70")
	assert_eq(screen._total.text, "1,150 TOTAL   ·   50 TO GOLD III")
	assert_eq(screen._banner.text, "PROMOTED")
	assert_true(is_equal_approx(screen._ring.fill, 0.5))
	assert_true(screen._continue.visible and not screen._skip.visible)
	screen._press()
	assert_false(screen._closing, "a second press inside PRESS_GAP is the same tap")
	var closed := [false]
	screen.finished.connect(func() -> void: closed[0] = true)
	screen._pressed_at = -LeagueProgress.PRESS_GAP * 10
	screen._press()
	assert_true(screen._closing)
	screen._close()
	assert_true(closed[0])
	assert_eq(Season.dread, 1150, "showing the move paid nothing")


func test_the_screen_names_tier_ups_demotions_seals_and_the_top() -> void:
	_ladder(950)
	Season.pay("floors", 60)
	var screen := _screen(Season.take_move())
	screen._press()
	assert_eq(screen._banner.text, "TIER UP")
	assert_eq(screen._name.text, "GOLD V")
	_ladder(1601)
	_unseal()
	Season.versus(false, "FF-100009", "4/1")
	screen = _screen(Season.take_move())
	screen._press()
	assert_eq(screen._banner.text, "DEMOTED")
	assert_eq(screen._gain.text, "-3")
	assert_eq(screen._name.text, "PLATINUM V")
	_ladder(1540)
	Season.pay("floors", 10)
	screen = _screen(Season.take_move())
	screen._press()
	assert_eq(screen._total.text, "1,550 TOTAL   ·   SEALED: " + Season.SEALS["act1"])
	assert_eq(screen._banner.text, "", "no rank changed")
	_ladder(3050)
	_unseal()
	Season.pay("night", 25)
	screen = _screen(Season.take_move())
	screen._press()
	assert_eq(screen._numeral.text, "", "MINOTAUR has no sub-tier")
	assert_eq(screen._total.text, "3,075 TOTAL   ·   TOP OF THE LADDER")


func test_the_screen_says_where_the_dread_came_from() -> void:
	_ladder(1020)
	Season.pay("floors", 16)
	Season.versus(true, "FF-100010", "6/1")
	var screen := _screen(Season.take_move())
	assert_eq(screen._roads.text, "VERSUS +6   ·   SEASON FLOORS +16")
	assert_eq(screen._total.text, "1,020 TOTAL   ·   80 TO GOLD IV", "it opens where the ladder stood")


func test_every_animation_track_finds_its_node_and_property() -> void:
	for calm: bool in [false, true]:
		Settings.reduce_motion = calm
		_ladder(1080)
		Season.pay("versus", 70)
		var screen := _screen(Season.take_move())
		for anim_name: String in ["reveal", "promote", "demote"]:
			var anim: Animation = screen._anim.get_animation(anim_name)
			assert_true(anim != null, anim_name)
			for t in anim.get_track_count():
				var path := anim.track_get_path(t)
				var node := screen.get_node_or_null(NodePath(path.get_concatenated_names()))
				assert_true(node != null, "%s: %s" % [anim_name, path])
				if node == null:
					continue
				if anim.track_get_type(t) == Animation.TYPE_VALUE:
					assert_true(node.get_indexed(NodePath(":" + path.get_concatenated_subnames())) != null, "%s: %s" % [anim_name, path])
				else:
					for k in anim.track_get_key_count(t):
						assert_true(node.has_method(anim.method_track_get_name(t, k)), "%s: %s" % [anim_name, anim.method_track_get_name(t, k)])
		var beats: Animation = screen._anim.get_animation("promote")
		var calls := 0
		for t in beats.get_track_count():
			if beats.track_get_type(t) == Animation.TYPE_METHOD:
				calls += beats.track_get_key_count(t)
		assert_eq(calls, 3 if calm else 4, "the swap's calls on one beat all survive (advance, sound, burst, shake)")
	Settings.reduce_motion = false


func test_a_promotion_swap_moves_the_crest_to_the_next_rank() -> void:
	_ladder(950)
	Season.pay("floors", 260)
	var screen := _screen(Season.take_move())
	screen._fill(1.0, 0)
	assert_eq(screen._gain.text, "+50", "the counter follows the ring")
	screen._advance()
	assert_eq(screen._name.text, "GOLD V")
	assert_eq(screen._banner.text, "TIER UP")
	assert_eq(screen._ring.fill, 0.0, "the overflow starts a fresh ring")
	screen._fill(1.0, 1)
	screen._advance()
	assert_eq(screen._banner.text, "PROMOTED")
	assert_eq(screen._total.text, "1,100 TOTAL   ·   100 TO GOLD III")
	screen._burst()
	screen._shake_now(1.0)
	screen._settle(false)
	assert_eq(screen._name.text, "GOLD III")
	assert_eq(screen._gain.text, "+260")
