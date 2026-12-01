class_name FloorEndings
extends RefCounted
## How a floor ends for FloorScene (main.gd): the win, season floors and the ladder, the Daily, Long Night, tutorial
## and VERSUS results, act endings, card picks before the next floor, and the act-cleared card.
## Shared state stays on `m`; see ARCHITECTURE.md.

var m: FloorScene

var race_tape := PackedFloat32Array()
var rival_ghost: RaceGhost


func _init(host: FloorScene) -> void:
	m = host


## Floor clear (2D): a short overlay, then the next floor with a new maze and a fresh clock.
## The Gate (F10) clears the act instead: the next act opens for good and the run ends at the menu.
func _win_game() -> void:
	if m.game_state == "won":
		return
	m.game_state = "won"
	m.win_player.play()
	m._stop_tension_audio()
	if RunState.is_race():
		_finish_race()
		return
	if RunState.is_tutorial():
		_finish_tutorial()
		return
	if m.moves != null:
		m.moves.stop()
		m.moves.hunt.escaped()
		return
	var grade := StageRule.grade(m.elapsed, m.tour_m, m.feel.walk_speed, m.floor_revives, m.chased_time)
	var pay := MetaState.floor_clear_shards(m.rule.floor_in_act, grade)
	if m.rule.is_gate:
		pay += MetaState.act_clear_shards(m.rule.act)
	m._earn(pay, "GRADE " + grade, Art.cell(Art.HUD + "grades.png", StageRule.GRADES.find(grade), 512))  # 2x2: S A / B C
	m._count("floors")
	if m.rule.act == StageRule.ABYSS_ACT:
		m._count("abyss_floors")  # a weekly mission's counter (Weekly)
	if grade == "S":
		m._count("grade_s")
	if m.rule.is_sanctuary:
		m.floor_finds.append("note")  # the Sanctuary's lore note (plans/06 A4)
		m._pop("+1  " + MetaState.CHEST_TEXT["note"])
	var last_daily := RunState.is_daily() and RunState.daily_floor == Daily.FLOORS
	if RunState.is_daily() and m.fixed_seed == 0:
		RunState.note_daily(Daily.mark(grade, m.chased_time), m.elapsed)
	elif m.fixed_seed == 0:
		MetaState.note_clear(m.rule.floor_number)
	if last_daily and RunState.mode == "daily":
		m._count("daily_clears")
		m._earn(Daily.CLEAR_SHARDS, "DAILY")
	var earned := "GRADE %s   ·   +%d SHARDS" % [grade, m.floor_shards]
	# Read before this clear is banked: an ending plays the first time only.
	var ending := _gate_ending() if m.rule.is_gate and m.fixed_seed == 0 else ""
	if m.fixed_seed == 0:
		RunState.note_floor(grade, m.sprinted)
		earned += _season_floor()
		RunState.log_event("floor", {"floor": m.rule.floor_number, "act": m.rule.act, "mode": RunState.mode, "grade": grade,
				"time": snappedf(m.elapsed, 0.1), "cards": RunState.floor_cards})
	m._bank()
	if last_daily:
		if m.fixed_seed == 0:
			RunState.end_run()
		m._show_message("%s\n%s" % [_daily_name(), earned], "floor_cleared")
		m.get_tree().create_timer(FloorScene.FLOOR_CLEAR_TIME).timeout.connect(_finish_daily)
		return
	# Save progress now (with the picks it owes), so quitting during the overlay still lands past this floor.
	if not m.rule.is_gate:
		if m.fixed_seed == 0:
			RunState.advance_floor()
		m._show_message("%s   ·   %s to spare\n%s" % [m._where(m.rule), m._format_time(m.time_left), earned], "floor_cleared")
		m.get_tree().create_timer(FloorScene.FLOOR_CLEAR_TIME).timeout.connect(_offer_picks)
		return
	if m.fixed_seed == 0:
		for line in RunState.master_act(grade):
			m._pop(line)
		RunState.clear_gate()
	if m.rule.act == StageRule.ACT_COUNT:
		m._show_message("YOU ESCAPED THE DESCENT\n" + earned)
	elif m.rule.act >= LiveOps.released_acts:
		m._show_message("ACT %d ARRIVES SOON\n%s" % [m.rule.act + 1, earned], "act_cleared")
	else:
		m._show_message("ACT %d  ·  %s  UNLOCKED\n%s" % [m.rule.act + 1, StageRule.ACT_NAMES[m.rule.act].to_upper(), earned], "act_cleared")
	_show_act_cleared()
	var title := "THE TRUE ENDING" if ending == Lore.TRUE_ENDING else "ACT %s  ·  %s" % [MainMenu.ROMAN[m.rule.act - 1], m.rule.act_name.to_upper()]
	m.get_tree().create_timer(FloorScene.ACT_CLEAR_TIME).timeout.connect(_offer_picks if ending.is_empty() else _show_ending.bind(title, ending))


## A floor escaped, for the season (plans/14 §3-4): a Daily's escape lights its Lantern; a ranked Daily floor pays its
## medal as the Daily's own date; a campaign floor pays when its season record climbs (a seal Gate's first escape breaks
## its seal). Returns the floor-clear line's season words ("" when nothing moved).
func _season_floor() -> String:
	var got := Season.medal(m.elapsed, m.tour_m / m.feel.walk_speed, m.floor_revives > 0)
	var was := Season.tier()
	var was_name := Season.tier_name()
	var day := Season.today()
	var paid := 0
	var words := ""
	if RunState.is_daily():
		day = RunState.daily_date
		_light_lantern("escape")
		if RunState.mode == "daily":
			paid = Season.daily(got, RunState.daily_floor == Daily.FLOORS, day)
	elif RunState.is_campaign():
		var first := Season.best(m.rule.floor_number).is_empty()
		paid = Season.record(RunState.run_season, m.rule.floor_number, got)
		if paid > 0:
			words = "   ·   SEASON " + Season.best(m.rule.floor_number).to_upper()
			if first and m.rule.floor_number in [Season.gate_floor(1), Season.gate_floor(3), Season.gate_floor(5)]:
				m._pop("SEAL BROKEN")
	if paid == 0:
		return words
	words += "   ·   +%d DREAD%s" % [paid, "  ×%s" % Season.LANTERN if Season.lit(day) else ""]
	if Season.tier() > was:
		m._pop("TIER UP  ·  " + Season.tier_name())
	elif Season.tier_name() != was_name:
		m._pop(Season.tier_name())
	return words


## The Lantern (plans/14 §1): real play lights it once a day, in any mode (audit R-03, 28 Nov 2026: the campaign,
## the Long Night and VERSUS count, not only the Daily). A Daily owns its date; everything else lights today's.
func _light_lantern(by: String) -> void:
	if m.fixed_seed != 0 or RunState.is_tutorial() or RunState.is_hunt():
		return  # the Hunt pays nothing on any ladder (plans/15 §2)
	var day := RunState.daily_date if RunState.is_daily() else Season.today()
	if Season.light(day, by, m.elapsed):
		m._pop("LANTERN LIT  ·  ×%s TODAY" % Season.LANTERN)


## The season under a death (plans/14 §4): your tier, the way to the next one (or the seal in the way), today's dread and
## the Lantern.
func _season_status() -> String:
	var line := Season.tier_name()
	if not Season.next_words().is_empty():
		line += "   ·   " + Season.next_words()
	line += "   ·   TODAY %+d DREAD" % Season.gained_today()
	if Season.lit(RunState.daily_date if RunState.is_daily() else Season.today()):
		line += "   ·   LANTERN ×%s" % Season.LANTERN
	return line


## The ladder's move since a result page last showed it (Season.take_move: what each road landed, rank by rank), played
## once by LeagueProgress over `parent`: the VERSUS round's page, an ending's page, the death screen. Nothing when the
## ladder hasn't moved. It only shows: the dread was paid where it was earned.
func _show_ladder(parent: Node) -> Control:
	var move := Season.take_move()
	if move.is_empty() or not is_instance_valid(parent):
		return null
	if int(move["from"].get("dread", 0)) == int(move["to"].get("dread", 0)) and (move["notes"] as Array).is_empty():
		return null  # the ladder only when dread actually moved (audit U-04): a +0 death goes straight to TRY AGAIN
	var screen := FloorScene.LeagueProgress.new()
	screen.move = move
	parent.add_child(screen)
	return screen


## The run's ladder over the death screen once its verdict has landed: not if you've already revived or gone.
func _ladder_over_death() -> void:
	if m.game_state == "lost" and m.death_screen.visible:
		_show_ladder(m.get_node("Overlays"))


## The ending this Gate plays (plans/06 §2): the true one on a first run from floor 1 through the last Gate, else
## the act's own the first time it falls ("" once seen).
func _gate_ending() -> String:
	if m.rule.act == StageRule.ACT_COUNT and RunState.start_floor == 1 and MetaState.stat("deep_runs") == 0:
		return Lore.TRUE_ENDING
	return Lore.ACT_ENDINGS[m.rule.act - 1] if MetaState.stat("clears_act_%d" % m.rule.act) == 0 else ""


## An ending on a dark page (its art behind, once it exists): read it, then carry on to the Gate's choice.
func _daily_name() -> String:
	return "DAILY #%d" % Daily.number(RunState.daily_date)


## The Daily's last floor is cleared: a ranked run ends on its result, ready to copy and paste anywhere.
func _finish_daily() -> void:
	if RunState.mode != "daily":
		_show_ending(_daily_name() + "  ·  PRACTICE", "Practice cleared. Today's ranked result stands, and tomorrow brings a new maze.")
		return
	var cleared := Daily.result.filter(func(square: String) -> bool: return square != "died").size()
	_show_ending(_daily_name() + "  ·  CLEARED", "%d / %d floors in %s. Copy your result and paste it anywhere: Discord, X, a group chat. Tomorrow brings a new maze." % [
			cleared, Daily.FLOORS, m._format_time(Daily.result_time)], Daily.share_text(RunState.daily_date, Daily.result, Daily.result_time))


## The tutorial's chest: what the real floors add, then the dashboard (the menu marks it done).
func _finish_tutorial() -> void:
	RunState.end_run()
	RunState.log_event("tutorial_done", {"s": snappedf(m.elapsed, 1.0)})  # the FTUE funnel (audit H-01)
	m._show_message("YOU ESCAPED")
	m.get_tree().create_timer(FloorScene.FLOOR_CLEAR_TIME).timeout.connect(_show_ending.bind("TUTORIAL COMPLETE",
			"That's a floor: read the map, open the boxes, take every key, then reach the chest. Real floors add a " +
			"clock (top right): escape before it runs out. Each act is ten floors. In Act I a death sends you back to " +
			"the start of that floor; from Act II on it starts the act over. " +
			"Press PLAY to begin Act I. The Guide (the helmet, top right of the menu) plays this again."))


## The Long Night (plans/11): the medals' par, and the week's best run walking beside you once there is one.
## VERSUS (plans/12): the round's glue on both machines; it holds the floor until both players are in.
func _start_versus() -> void:
	m.versus = VersusMatch.new()
	m.versus.name = "Versus"
	m.add_child(m.versus)
	m.versus.begin(m)


func _start_race() -> void:
	m.race_par = Race.par(m.layout, m.feel.walk_speed)
	Race.fetch_rival(RunState.race_week, _on_rival)
	var samples := Race.load_ghost(RunState.race_week)
	if not samples.is_empty():
		m.race_ghost = _add_ghost("RaceGhost", samples, RaceGhost.LOOK)


## v2: the run just ahead of yours on the board runs with you too, ember red under its name and time.
func _on_rival(rival: Variant) -> void:
	var samples := Race.tape_of(rival)
	if samples.is_empty() or m.game_state not in ["playing", "waking"]:
		return  # the run ended before the rival arrived
	rival_ghost = _add_ghost("RivalGhost", samples, RaceGhost.RIVAL_LOOK)
	var line := "%s  %s" % [str(rival["name"]).to_upper(), Race.format(float(rival["ms"]) / 1000.0)]
	rival_ghost.tag(line, FloorScene.WALL_HEIGHT * FloorScene.PLAYER_HEIGHT_RATIO, FloorScene.HANDS_LAYER)
	if m.state_label != null and m.state_label.text.is_empty():
		m._flash_message("YOUR RIVAL RUNS WITH YOU:  " + line)


## A pale copy of your body that walks `samples` (RaceGhost): you see it, the Devil Cams never do.
func _add_ghost(ghost_name: String, samples: PackedFloat32Array, look: Color) -> RaceGhost:
	var ghost := RaceGhost.new()
	ghost.name = ghost_name
	ghost.samples = samples
	ghost.look = look
	ghost.position.y = FloorScene.PLAYER_HEIGHT
	m.add_child(ghost)
	ghost.build(m.player_model, FloorScene.WALL_HEIGHT * FloorScene.PLAYER_HEIGHT_RATIO, FloorScene.PLAYER_MESH_Y, FloorScene.PLAYER_MESH_YAW, m.feel.walk_speed,
			m.feel.walk_speed * m.feel.sprint_multiplier, FloorScene.HANDS_LAYER)
	return ghost


## Every race frame: this run's ghost sample when one is due, and the ghosts where their runs were by now.
func _tick_race(delta: float) -> void:
	if RaceGhost.due(race_tape.size(), m.elapsed):
		race_tape.append_array([m.player.global_position.x, m.player.global_position.z, m.yaw + m.body_turn])
	for ghost: RaceGhost in [m.race_ghost, rival_ghost]:
		if ghost != null:
			ghost.seek(m.elapsed, delta, m.player.global_position)


## A key taken in the Long Night: its split, against the best run's at the same key (the last one under the exit's call).
func _race_split() -> void:
	m.race_splits.append(m.elapsed)
	var n := m.race_splits.size()
	var line := "%d/%d   %s" % [n, m.layout.sigils.size(), Race.format(m.elapsed)]
	if Race.splits.size() >= n:
		line += "   %+.1f" % (m.elapsed - Race.splits[n - 1])
	if m.exit_open:
		m._show_message("GET TO THE CHEST\n" + line, "keys_found")
	else:
		m._flash_message(line)


## Out of the Long Night: the time and medal kept (Race.finish), a new best's ghost saved and sent to the board (with
## a server, sent there to be verified first), then its page once the chest has opened.
func _finish_race() -> void:
	race_tape.append_array([m.player.global_position.x, m.player.global_position.z, m.yaw + m.body_turn])
	var was := Race.best
	var had := Race.medals.duplicate()
	var result := Race.finish(RunState.race_week, m.elapsed, m.race_splits, m.race_par, m.race_breach)
	# Each medal new to this week pays the season once, and the first breaks the Diamond seal (plans/14 §4).
	result["dread"] = Season.night(Race.medals.filter(func(id: String) -> bool: return not had.has(id)))
	for line in Weekly.check():  # a Long Night medal may finish a weekly mission
		m._pop(line)
	if result["best"]:
		Race.save_ghost(RunState.race_week, race_tape)
		if RunState.race_week == Race.this_week():  # a run begun before Monday's reset stays off the new board
			if Race.server.is_empty():
				Portal.submit_time(roundi(m.elapsed * 1000.0))
			else:
				Race.sync(Callable())
	RunState.end_run()
	RunState.log_event("race", {"week": RunState.race_week, "time": snappedf(m.elapsed, 0.1), "medal": result["medal"],
			"best": result["best"], "keys": m.layout.sigils.size()})
	m._show_message("ESCAPED  ·  %s" % Race.format(m.elapsed))
	m.get_tree().create_timer(FloorScene.FLOOR_CLEAR_TIME).timeout.connect(_show_race_result.bind(result, was))


func _show_race_result(result: Dictionary, was: float) -> void:
	var got: String = result["medal"]
	var lines: Array[String] = []
	if not result["best"]:
		lines.append("%s. Your best this week stands: %s." % [Race.format(m.elapsed), Race.format(Race.best)])
	elif was > 0.0:
		lines.append("%s: a new best, %.1f s faster." % [Race.format(m.elapsed), was - m.elapsed])
	else:
		lines.append("%s: your first time this week." % Race.format(m.elapsed))
	lines.append("%s medal%s." % [got.to_upper(), ": +%d shards" % result["shards"] if result["shards"] > 0 else ""])
	if int(result.get("dread", 0)) > 0:
		lines.append("+%d dread for your season: %s." % [result["dread"], Season.tier_name()])
	var times := Race.medal_times(m.race_par)
	for id: String in ["silver", "gold", "devil"]:
		if m.elapsed > times[id]:
			lines.append("Next: %s at %s." % [id.to_upper(), Race.format(times[id])])
			break
	if result["best"] and not Race.server.is_empty():
		lines.append(Race.board_note())
	elif result["best"] and Portal.ready():
		lines.append("On the CrazyGames board: the top 3 and the top 1%, 5% and 10% earn trophies when the week ends.")
	lines.append("Your ghost runs your best with you next time. A new maze opens every Monday.")
	_show_ending("THE LONG NIGHT  #%d  ·  %s" % [RunState.race_week, got.to_upper()], "\n".join(lines),
			Race.share_text(RunState.race_week, Race.best, Race.top_medal()), m._restart_game)


## `again` (optional) adds RUN IT AGAIN (or `again_words`), focused first: the Long Night's next try, the Hunt's next level.
func _show_ending(title: String, text: String, share := "", again := Callable(), again_words := "RUN IT AGAIN") -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	m._show_message("")
	# A cinematic page (user, 24 Oct 2026: top-tier UI): the ending art under ink, letterbox bars, and the words on a
	# framed card in the game's own face (it fell back to the engine's default font before).
	var page := ColorRect.new()
	page.name = "Ending"
	page.color = Color(UiKit.INK, 0.96)
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.get_node("Overlays").add_child(page)
	if ResourceLoader.exists(FloorScene.ENDING_ART):
		var art := TextureRect.new()
		art.texture = load(FloorScene.ENDING_ART)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.modulate.a = 0.5
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		page.add_child(art)
	for edge: Control.LayoutPreset in [Control.PRESET_TOP_WIDE, Control.PRESET_BOTTOM_WIDE]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_and_offsets_preset(edge)
		if edge == Control.PRESET_TOP_WIDE:
			bar.offset_bottom = FloorScene.ENDING_LETTERBOX
		else:
			bar.offset_top = -FloorScene.ENDING_LETTERBOX
		page.add_child(bar)
	var card := PanelContainer.new()
	card.name = "Card"
	card.add_theme_stylebox_override("panel", UiKit.panel_style(0.92, 52.0))  # the painted horned panel (29 Nov 2026)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	page.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	card.add_child(column)
	# The page's one display line in the gothic face, title case; the ending itself is what the world says, so it reads
	# in the Fell italic (UiKit type system).
	var heading := UiKit.text(column, title.capitalize().replace(" Of ", " of ").replace(" The ", " the "),
			UiKit.Face.DISPLAY, 44, FloorScene.GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.rule(column, 0.0, true)
	var words := UiKit.text(column, text, UiKit.Face.LORE, 22, UiKit.BONE)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.custom_minimum_size.x = FloorScene.ENDING_WIDTH
	words.add_theme_constant_override("line_spacing", 6)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	var carry_on := _ending_button(buttons, "CarryOn", "CARRY ON   [ENTER]", not again.is_valid())
	carry_on.pressed.connect(func() -> void:
		page.queue_free()
		_offer_picks())
	if not share.is_empty():
		var copy := _ending_button(buttons, "CopyResult", "COPY RESULT", false)
		copy.pressed.connect(func() -> void:
			Daily.copy(share)
			copy.text = "COPIED")
		buttons.move_child(copy, 0)
	carry_on.grab_focus()
	if again.is_valid():
		var retry := _ending_button(buttons, "RunAgain", again_words, true)
		retry.pressed.connect(func() -> void:
			page.queue_free()
			again.call())
		buttons.move_child(retry, carry_on.get_index())
		retry.grab_focus()
	if not UiKit.painted():
		UiKit.corners(page, card)
	page.modulate.a = 0.0
	page.create_tween().tween_property(page, "modulate:a", 1.0, 0.6)
	_show_ladder(page)  # the run's ladder first (a Long Night medal, a Daily, a Gate's seal), then this page


## A button on the ending's card: a UI-kit chip (`primary` lit in blood), the pointer's hover its focus.
func _ending_button(parent: Control, node_name: String, text: String, primary: bool) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = TouchControls.strip_keys(text).strip_edges()  # the key rides a keycap at the chip's end instead
	button.custom_minimum_size.x = 260
	button.add_theme_font_override("font", UiKit.face(UiKit.Face.UI, 2))
	button.add_theme_font_size_override("font_size", 19)
	UiKit.chip(button, primary)
	var key := RegEx.create_from_string("\\[([^\\]]+)\\]").search(text)
	if key != null and not TouchControls.active():
		var cap := UiKit.keycap(button, key.get_string(1))
		# The words are centred, so each side gets the keycap's room: ENTER used to cover half of CARRY ON.
		var words := UiKit.face(UiKit.Face.UI, 2).get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		button.custom_minimum_size.x = maxf(300.0, words + 2.0 * (cap.custom_minimum_size.x + 20.0 + 12.0))
		cap.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		cap.offset_left = -cap.custom_minimum_size.x - 20.0
		cap.offset_right = -20.0
		cap.offset_top = -cap.custom_minimum_size.y * 0.5
		cap.offset_bottom = cap.custom_minimum_size.y * 0.5
	button.mouse_entered.connect(button.grab_focus)
	parent.add_child(button)
	return button


## What the run owes before the next floor, one card picker at a time (plans/06 P4): an omen after a
## Shrine or the Sanctuary, the next floor's door (A2), RETURN or DESCEND after a Gate, a run's curse and
## start kit. Then on to the next floor, or the menu once the run is over. A debug floor just reloads.
func _offer_picks() -> void:
	if m.fixed_seed != 0:
		if m.rule.is_gate:
			_to_menu()
		else:
			_next_floor()
		return
	if RunState.picks.is_empty():
		if RunState.run_over:
			_to_menu()
		else:
			_next_floor()
		return
	var ids := RunState.pick_options()
	if ids.is_empty():
		RunState.take("")  # every omen in the pool is already yours
		_offer_picks()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	m._show_message("")
	m.card_choice.offer(_pick_title(), ids)


func _take_pick(id: String) -> void:
	RunState.take(id)
	_offer_picks()


func _pick_title() -> String:
	if RunState.picks[0] == "door":
		return "CHOOSE YOUR DOOR  ·  " + m._where(StageRule.for_floor(RunState.current_floor))
	return FloorScene.PICK_TITLES.get(RunState.picks[0], "")


## Picks owed before this floor plays (a run's curse and start kit, or one a quit left open): offered on a
## dark screen; the floor then loads with them.
func _choose_before_floor() -> void:
	m.game_state = "choosing"
	var overlays := CanvasLayer.new()
	overlays.name = "Overlays"
	overlays.layer = 10
	m.add_child(overlays)
	var dark := ColorRect.new()
	dark.color = Color.BLACK
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlays.add_child(dark)
	m.card_choice = CardChoice.new()
	m.card_choice.name = "CardChoice"
	m.card_choice.picked.connect(_take_pick)
	overlays.add_child(m.card_choice)
	_offer_picks()


func _next_floor() -> void:
	m.get_tree().reload_current_scene()


func _to_menu() -> void:
	if RunState.is_versus() and not Versus.returning:
		Net.leave()  # the other player hears you left (the relay tells them)
	m.get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	m.get_tree().change_scene_to_file(DeathScreen.MENU_SCENE)


## The act-clear moment in gold; the burst art (once it lands in assets/images/menu/) flares behind it.
func _show_act_cleared() -> void:
	m.state_label.add_theme_color_override("font_color", FloorScene.GOLD)
	if not ResourceLoader.exists(FloorScene.ACT_CLEARED_ART):
		return
	var burst := TextureRect.new()
	burst.name = "ActClearedBurst"
	burst.texture = load(FloorScene.ACT_CLEARED_ART)
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burst.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	burst.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD  # painted on black: the black vanishes
	burst.material = additive
	burst.set_anchors_preset(Control.PRESET_CENTER_TOP)
	burst.offset_left = -480
	burst.offset_right = 480
	burst.offset_top = 10
	burst.offset_bottom = 330
	burst.pivot_offset = Vector2(480, 160)
	m.state_label.add_sibling(burst)
	m.state_label.get_parent().move_child(burst, m.title_art.get_index())  # behind the title and the words
	var tween := burst.create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tween.tween_property(burst, "modulate:a", 1.0, 0.3).from(0.0)
	tween.tween_property(burst, "scale", Vector2.ONE, 0.6).from(Vector2.ONE * 1.4)
