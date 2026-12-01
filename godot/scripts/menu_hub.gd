class_name MenuHub
extends RefCounted
## The dashboard's hub screens for MainMenu: the Daily, the Altar, the Mirror, the Archive and
## Settings lists, with their rows (section, entry, note, action).
## Shared state stays on `m`; see ARCHITECTURE.md.

var m: MainMenu


func _init(host: MainMenu) -> void:
	m = host


## Today's Daily (plans/06 P6): the maze everyone plays, the ranked try or practice, the result to copy, the day's
## quests with their one free reroll, and the streak.
func _fill_daily(list: VBoxContainer) -> void:
	var date := Daily.today()
	Daily.refresh_quests(date)
	m._label(list, "DAILY NIGHTMARE #%d  ·  %d FLOORS  ·  A NEW MAZE IN %s" % [Daily.number(date), Daily.FLOORS, _until_midnight()], 18, UiKit.GOLD)
	var floors: Array[String] = []
	for daily_floor in range(1, Daily.FLOORS + 1):
		floors.append(" + ".join(PackedStringArray(Daily.cards(date, daily_floor).map(func(id: String) -> String: return Cards.find(id)["name"]))))
	var omen := Daily.omen(date)
	var maze := _entry(list, "TODAY'S MAZE", "The same for everyone, all day. Your omen: %s.\nFloors: %s." % [Cards.find(omen)["name"],
			"  ·  ".join(PackedStringArray(floors))], UiKit.BLOOD, CardChoice.art(omen))
	if Daily.ranked_open(date):
		_action(maze, "PlayRanked", "PLAY RANKED", _play_daily.bind(false))
		_note(maze, "ONE TRY", UiKit.DIM)
	else:
		_action(maze, "Practice", "PRACTICE", _play_daily.bind(true))
		_note(maze, "NOTHING BANKED", UiKit.DIM)
		var mine := _entry(list, "YOUR RESULT", m._daily_score() + "  ·  " + ("FINISHED" if not Daily.result.has("died") and Daily.result.size() == Daily.FLOORS else "TODAY'S TRY"), UiKit.GOLD)
		var squares := HBoxContainer.new()
		squares.name = "Squares"
		squares.alignment = BoxContainer.ALIGNMENT_END
		mine.add_child(squares)
		for square in Daily.result:
			var tile := ColorRect.new()
			tile.color = MainMenu.SQUARE_COLORS[square]
			tile.custom_minimum_size = Vector2(MainMenu.SQUARE_SIZE, MainMenu.SQUARE_SIZE)
			squares.add_child(tile)
		_action(mine, "CopyResult", "COPY RESULT", _copy_daily)
	_section(list, "QUESTS  ·  %d / %d" % [Daily.quests_done.size(), Daily.QUEST_COUNT], "New ones every day; one free reroll.")
	for id in Daily.quest_ids:
		var quest := Daily.quest(id)
		var finished := Daily.quests_done.has(id)
		var side := _entry(list, String(quest["text"]).to_upper(), "+%d SHARDS" % quest["shards"], UiKit.GOLD if finished else UiKit.BONE)
		_note(side, "DONE" if finished else "%d / %d" % [Daily.progress(id), quest["goal"]], UiKit.GOLD if finished else UiKit.BONE)
		if Daily.rerolled.is_empty() and not finished:
			_action(side, "Reroll_" + id, "REROLL", _reroll.bind(id))
	# Weekly missions (audit 27 Nov 2026): three a week, each pointing at a different way to play.
	Weekly.refresh(Race.this_week())
	_section(list, "THIS WEEK  ·  %d / %d" % [Weekly.done.size(), Weekly.ids.size()],
			"New ones every Monday at 09:00 UTC (in %s). A missed week costs nothing." % m._span(Weekly.seconds_left()))
	for id in Weekly.ids:
		var mission := Weekly.mission(id)
		var finished := Weekly.done.has(id)
		var side := _entry(list, String(mission["text"]).to_upper(), "+%d SHARDS" % mission["shards"], UiKit.GOLD if finished else UiKit.BONE)
		_note(side, "DONE" if finished else "%d / %d" % [Weekly.progress(id), mission["goal"]], UiKit.GOLD if finished else UiKit.BONE)
	_section(list, "STREAK", "Play the ranked Daily on following days. A missed day just starts it again.")
	var next := 0
	for milestone: int in Daily.STREAK_REWARDS:
		if milestone > Daily.best_streak and (next == 0 or milestone < next):
			next = milestone
	var reward := "Next reward at %d days: %s." % [next, Unlocks.item(Daily.STREAK_REWARDS[next])["name"]] if next > 0 else "Every streak reward is yours."
	_entry(list, "%d DAY%s IN A ROW" % [Daily.streak, "" if Daily.streak == 1 else "S"], "Best %d. Freezes %d: each covers a missed day, one more every %d days in a row (%d at most). %s" % [
			Daily.best_streak, Daily.freezes, Daily.FREEZE_EVERY, Daily.MAX_FREEZES, reward], UiKit.EMBER)
	# Live ops (plans/06 P9): the week's cursed card and the event running, if any.
	var week := LiveOps.cursed_week()
	if week != "":
		var left := Cards.week_days_left(LiveOps.today())
		var card := Cards.find(week)
		_section(list, "CURSED WEEK  ·  %s  ·  %d DAY%s LEFT" % [card["name"], left, "" if left == 1 else "S"],
				"A new one every Monday. Take it as your curse when a run starts (once Act 1 is cleared).")
		_entry(list, card["name"], card["text"], UiKit.BLOOD, CardChoice.art(week))
	var event := LiveOps.event()
	if not event.is_empty():
		_section(list, "%s  ·  UNTIL %s" % [event["name"], _month_day(event["to"])], event["text"])


## "01-07" -> "7 JAN".
func _month_day(month_day: String) -> String:
	var months := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	return "%d %s" % [month_day.substr(3, 2).to_int(), months[month_day.substr(0, 2).to_int() - 1]]


func _play_daily(practice: bool) -> void:
	if m._leaving or m.versus_page.guards(_play_daily.bind(practice)):
		return
	RunState.start_daily(practice)
	m._start()


## RACE: this week's Long Night from the start (plans/11).
func _play_race() -> void:
	if m._leaving or m.versus_page.guards(_play_race):
		return
	RunState.start_race()
	m._start()


func _copy_daily() -> void:
	Daily.copy(Daily.share_text(Daily.played, Daily.result, Daily.result_time))
	(m._screen.find_child("CopyResult", true, false) as Button).text = "COPIED"


func _reroll(id: String) -> void:
	if Daily.reroll(id):
		m._open_daily()


## Until the next UTC midnight, when the next Daily starts: "7H 12M".
func _until_midnight() -> String:
	var left := 86400 - int(Time.get_unix_time_from_system()) % 86400
	return "%dH %02dM" % [floori(left / 3600.0), floori((left % 3600) / 60.0)]


func _fill_altar(list: VBoxContainer) -> void:
	m._label(list, "%d FEAR SHARDS  ·  SPENT HERE FOR GOOD" % MetaState.shards, 18, UiKit.GOLD)
	for section: Array in MainMenu.ALTAR_SECTIONS:
		_section(list, section[1], section[2])
		for entry: Dictionary in Unlocks.ALTAR:
			# An event's cosmetics show while it runs, a Fear Pass look from its season on, and both for good once yours.
			var out: bool = LiveOps.in_season(entry) and Season.current() >= int(entry.get("pass", 0))
			if entry["kind"] == section[0] and (out or MetaState.owns(entry["id"])):
				_altar_item(list, entry["id"])


## An Altar item: BUY (greyed until you can), WEAR for gear you own, else OWNED / WORN.
func _altar_item(list: Control, id: String) -> void:
	var item := Unlocks.item(id)
	var owned := MetaState.owns(id)
	var side := _entry(list, item["name"], item["text"], UiKit.GOLD if owned else UiKit.BONE, CardChoice.art(id))
	if owned and Unlocks.EQUIP_KINDS.has(item["kind"]) and MetaState.wearing(item["kind"]) != id:
		_action(side, id, "WEAR", _wear.bind(id))
	elif owned:
		_note(side, "WORN" if Unlocks.EQUIP_KINDS.has(item["kind"]) else "OWNED", UiKit.GOLD)
	elif Season.current() <= int(item.get("pass", -1)):  # won on the Fear Pass; sold here from the next season
		_action(side, id, "PASS LEVEL %d" % item["pass_level"], _buy.bind(id)).disabled = true
	elif item.has("after") and not MetaState.owns(item["after"]):
		_action(side, id, "AFTER " + Unlocks.item(item["after"])["name"], _buy.bind(id)).disabled = true
	else:
		_action(side, id, "BUY  ·  %d" % item["cost"], _buy.bind(id)).disabled = not MetaState.can_buy(id)


func _buy(id: String) -> void:
	if not MetaState.buy(id):
		return
	m._shard_count.text = str(MetaState.shards)
	(m._menu.get_node("Altar/Content/Sub") as Label).text = m._altar_sub()
	var fresh := m._next_unlock_quest()
	m._quests[0].queue_free()
	m._quests[0] = fresh
	m._open_altar()


func _wear(id: String) -> void:
	MetaState.equip(id)
	m._lobby.wear_hero()  # a hero worn steps into the lobby behind the Altar
	m._open_altar()


func _fill_mirror(list: VBoxContainer) -> void:
	m._label(list, "BEST FLOOR %d / %d  ·  FLOORS %d  ·  DEATHS %d  ·  FLIPS %d  ·  CHESTS %d  ·  CLOSE CALLS %d" % [
			RunState.best_floor, StageRule.LAST_FLOOR, MetaState.stat("floors"), MetaState.stat("deaths"),
			MetaState.stat("flips"), MetaState.stat("chests"), MetaState.stat("close_calls")], 16, UiKit.BONE)
	_section(list, "ACT MASTERY", MainMenu.STAR_RULES)
	for act in range(1, StageRule.ACT_COUNT + 1):
		var side := _entry(list, "ACT %s  ·  %s" % [MainMenu.ROMAN[act - 1], StageRule.ACT_NAMES[act - 1].to_upper()],
				"%d of 3 stars." % MetaState.stars_of(act).count(true) if MetaState.is_act_unlocked(act) else "Locked.",
				MainMenu.ACT_TINTS[act - 1].lightened(0.35))
		var stars := HBoxContainer.new()
		stars.alignment = BoxContainer.ALIGNMENT_END
		side.add_child(stars)
		m._stars(stars, MetaState.stars_of(act))
	var done := Unlocks.CHALLENGES.filter(func(challenge: Dictionary) -> bool:
		return MetaState.stat(challenge["stat"]) >= challenge["goal"]).size()
	_section(list, "CHALLENGES  ·  %d / %d" % [done, Unlocks.CHALLENGES.size()], "Each one pays out the moment its count gets there.")
	for challenge: Dictionary in Unlocks.CHALLENGES:
		var count := MetaState.stat(challenge["stat"])
		var finished: bool = count >= challenge["goal"]
		var side := _entry(list, challenge["name"], challenge["text"], UiKit.GOLD if finished else UiKit.BONE)
		_note(side, "DONE" if finished else "%d / %d" % [count, challenge["goal"]], UiKit.GOLD if finished else UiKit.BONE)
		var reward: String = Unlocks.item(challenge["item"])["name"] if challenge.has("item") else "+%d SHARDS" % challenge["shards"]
		_note(side, reward, UiKit.DIM)


func _fill_archive(list: VBoxContainer) -> void:
	_section(list, "ENDINGS", "Each act's ending plays the first time its Gate falls.")
	for act in range(1, StageRule.ACT_COUNT + 1):
		var title := "ACT %s  ·  %s" % [MainMenu.ROMAN[act - 1], StageRule.ACT_NAMES[act - 1].to_upper()]
		if MetaState.stat("clears_act_%d" % act) > 0:
			_entry(list, title, "", UiKit.GOLD, null, Lore.ACT_ENDINGS[act - 1])
		else:
			_entry(list, title, "Unread. Clear this act's Gate.", UiKit.DIM)
	if MetaState.stat("deep_runs") > 0:
		_entry(list, "THE TRUE ENDING", "", UiKit.GOLD, null, Lore.TRUE_ENDING)
	else:
		_entry(list, "???", "Floor 1 to floor 50 in one night, without waking.", UiKit.DIM)
	var found := mini(MetaState.notes_found, Lore.NOTES.size())
	_section(list, "NOTES  ·  %d / %d" % [found, Lore.NOTES.size()], "Left by the others. Found in chests and on each act's quiet fifth floor.")
	for i in found:
		_entry(list, "NOTE %d" % (i + 1), "", UiKit.BONE, null, Lore.NOTES[i])


## The player's options (Settings). Every change is saved and applied at once, so the menu music answers its sliders.
func _fill_settings(list: VBoxContainer) -> void:
	_section(list, "SOUND", "Music is the score. Effects are everything else: steps, breath, his approach.")
	_slider_setting(list, "MASTER", "", Settings.master, Vector2(0, 1), func(at: float) -> void: Settings.master = at)
	_slider_setting(list, "MUSIC", "", Settings.music, Vector2(0, 1), func(at: float) -> void: Settings.music = at)
	_slider_setting(list, "EFFECTS", "", Settings.sfx, Vector2(0, 1), func(at: float) -> void: Settings.sfx = at)
	_section(list, "CONTROLS", "Mouse and gamepad stick alike.")
	_slider_setting(list, "LOOK SENSITIVITY", "", Settings.sensitivity, Settings.SENSITIVITY_RANGE,
			func(at: float) -> void: Settings.sensitivity = at)
	_toggle_setting(list, "INVERT LOOK", "Push up to look down.", Settings.invert_y,
			func(on: bool) -> void: Settings.invert_y = on)
	_section(list, "DISPLAY", "The maze is meant to be dark.")
	_slider_setting(list, "BRIGHTNESS", "Raise it until you can read the far walls, no further.", Settings.brightness,
			Settings.BRIGHTNESS_RANGE, func(at: float) -> void: Settings.brightness = at)
	_slider_setting(list, "FIELD OF VIEW", "Wider sees more of the corridor; narrower feels closer.",
			Settings.fov if Settings.fov > 0.0 else Settings.DEFAULT_FOV, Settings.FOV_RANGE,
			func(at: float) -> void: Settings.fov = at, 1.0, func(at: float) -> String: return "%d°" % roundi(at))
	if not OS.has_feature("web") and not OS.has_feature("mobile"):  # a browser has its own button; a phone is always full
		_toggle_setting(list, "FULLSCREEN", "", Settings.fullscreen, func(on: bool) -> void: Settings.fullscreen = on)
	_section(list, "COMFORT", "For motion sickness and light sensitivity.")
	_toggle_setting(list, "REDUCE FLASHING", "Dims the full-screen flashes. No lightning on the menu.",
			Settings.reduce_flashing, func(on: bool) -> void: Settings.reduce_flashing = on)
	_toggle_setting(list, "REDUCE MOTION", "No camera roll on a flip. No tilt, shake or head-bob.",
			Settings.reduce_motion, func(on: bool) -> void: Settings.reduce_motion = on)
	_section(list, "HEARING", "For playing with the sound low or off.")
	_toggle_setting(list, "CAPTIONS", "Words for the warnings you'd hear, and which side: pounding, his heartbeat and steps, a creaking floor.",
			Settings.captions, func(on: bool) -> void: Settings.captions = on)
	_section(list, "PRIVACY", "Anonymous: a random install number, never your name or FearFlip ID.")
	_toggle_setting(list, "SHARE PLAY STATS", "Floors, deaths and screens opened, to find what's too hard or confusing.",
			Telemetry.consent == "yes", func(on: bool) -> void: Telemetry.set_consent(on))


## A setting on a scale: a slider in the entry's side column under its value, as a percentage.
func _slider_setting(list: Control, title: String, text: String, value: float, limits: Vector2, set_to: Callable,
		step := MainMenu.SETTING_STEP, words := Callable()) -> void:
	if not words.is_valid():
		words = _percent
	var side := _entry(list, title, text, UiKit.BONE)
	side.custom_minimum_size.x = MainMenu.SIDE_W
	var shown := m._label(side, words.call(value), 15, UiKit.DIM)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var slider := HSlider.new()
	slider.name = title.to_pascal_case()
	slider.min_value = limits.x
	slider.max_value = limits.y
	slider.step = step
	slider.value = value
	slider.scrollable = false  # the wheel scrolls the list, not the setting under it
	UiKit.style_slider(slider)
	slider.value_changed.connect(func(at: float) -> void:
		shown.text = words.call(at)
		set_to.call(at)
		_settings_changed()
	)
	side.add_child(slider)


## A setting that's on or off: the side button reads ON or OFF, and pressing it flips the setting.
func _toggle_setting(list: Control, title: String, text: String, on: bool, set_to: Callable) -> void:
	var side := _entry(list, title, text, UiKit.BONE)
	side.custom_minimum_size.x = MainMenu.SIDE_W
	var button := m._text_button(side, "ON" if on else "OFF", 15)
	button.name = title.to_pascal_case()
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.custom_minimum_size.x = 84
	button.toggle_mode = true
	button.button_pressed = on
	UiKit.chip(button)  # pressed = ON: its gold edge
	button.toggled.connect(func(pressed: bool) -> void:
		button.text = "ON" if pressed else "OFF"
		set_to.call(pressed)
		_settings_changed()
	)


func _settings_changed() -> void:
	Settings.save()
	Settings.apply()


func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


## A section's head: its title in light brass, tracked wide, with the rule running on beside it; the hint under it.
func _section(list: Control, title: String, hint: String) -> void:
	m._gap(list, 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	list.add_child(head)
	m._label(head, title, 19, UiKit.GOLD, m._tracked(m._body, 3))
	UiKit.rule(head).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not hint.is_empty():
		m._label(list, hint, 15, UiKit.ASH, UiKit.face(UiKit.Face.UI_LIGHT)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## One framed line of a hub list: optional art (once it exists), the title in `tint`, the text, and a right-hand
## column for _note / _action (returned).
func _entry(list: Control, title: String, text: String, tint: Color, art: Texture2D = null, lore := "") -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _entry_style(tint))
	list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	if art != null:
		m._image(row, art, TextureRect.STRETCH_KEEP_ASPECT_COVERED).custom_minimum_size = MainMenu.ENTRY_ART
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER  # a name alone sits in its bar's middle, not under its top edge
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	m._label(words, title, 20, tint)
	# Rules and descriptions in Oswald Regular; what the world says (lore, endings, notes) in the Fell italic, a size up
	# (UiKit type system).
	if not text.is_empty():
		m._label(words, text, 16, Color(UiKit.BONE, 0.88), UiKit.face(UiKit.Face.UI_LIGHT)).autowrap_mode = \
				TextServer.AUTOWRAP_WORD_SMART
	if not lore.is_empty():
		m._gap(words, 4)
		m._label(words, lore, 18, Color(UiKit.GOLD.lerp(UiKit.BONE, 0.55), 0.92), UiKit.face(UiKit.Face.LORE)) \
				.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(side)
	return side


## An entry's frame: hub_entry.png as a tinted 9-slice once it exists, else a flat panel edged in `tint`.
func _entry_style(tint: Color) -> StyleBox:
	# Until hub_entry.png lands, the dashboard's stone bar, washed a little toward the line's colour (user, 29 Nov 2026).
	var row := UiKit.row_style(false, tint.lerp(Color.WHITE, 0.72) * Color(0.78, 0.76, 0.76)) if not ResourceLoader.exists(MainMenu.ART + "hub_entry.png") else null
	if row != null:
		return row
	var frame := UiKit.entry_style(tint.lerp(Color.WHITE, 0.72))
	if frame != null:
		return frame
	# Dark glass with a hairline in the entry's colour, thicker down its left edge, and a soft drop.
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.035, 0.05, 0.9)
	style.border_color = Color(tint.darkened(0.25), 0.6)
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_corner_radius_all(2)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 2)
	style.content_margin_left = 18
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


func _note(side: VBoxContainer, text: String, color: Color) -> void:
	side.custom_minimum_size.x = MainMenu.SIDE_W
	m._label(side, text, 15, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## A button in an entry's side column, named after what it acts on (focus survives a rebuild).
func _action(side: VBoxContainer, id: String, text: String, action: Callable) -> Button:
	side.custom_minimum_size.x = MainMenu.SIDE_W
	var button := m._text_button(side, text, 15)
	button.name = id
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.custom_minimum_size.x = 110
	button.pressed.connect(action)
	UiKit.chip(button)
	return button
