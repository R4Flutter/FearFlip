class_name MenuCards
extends RefCounted
## The dashboard's session cards for MainMenu (audit 27 Nov 2026): the goal card on coming back from a floor (R-01), the
## welcome-back card after a week away (R-04) and the one-time ask to share anonymous play stats (Telemetry, H-01), and
## the name card (user, 30 Nov 2026).
## The rules live in Retention and Telemetry; this module only draws them. Shared state stays on `m`; see
## ARCHITECTURE.md.

## The goal card: how long it holds before it fades by itself (a click fades it at once), and its size.
const GOAL_HOLD := 9.0
const GOAL_SIZE := Vector2(500, 0)
const GOAL_LIFT := 84.0

var m: MainMenu
var goal_card: PanelContainer
var welcome_card: Control
var consent_card: Control
var name_card: Control
var need_card: Control
var leave_card: Control
var talk_card: Control


func _init(host: MainMenu) -> void:
	m = host


## The goal card (R-01): non-blocking, over the bottom of the stage, above the lobby bar. What's next, what opens
## tomorrow, what's left this week. No timer that punishes being away.
func show_goal() -> void:
	goal_card = PanelContainer.new()
	goal_card.name = "GoalCard"
	goal_card.add_theme_stylebox_override("panel", UiKit.card_style())
	goal_card.custom_minimum_size = GOAL_SIZE
	goal_card.mouse_filter = Control.MOUSE_FILTER_STOP
	goal_card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			hide_goal())
	m._safe.add_child(goal_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	goal_card.add_child(box)
	for row: Array in Retention.goal_lines(Time.get_unix_time_from_system()):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		box.add_child(line)
		var title := m._label(line, str(row[0]), 14, UiKit.GOLD, m._tracked(m._body, 2))
		title.custom_minimum_size.x = 104
		var words := m._label(line, str(row[1]), 15, UiKit.BONE, m._body)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goal_card.reset_size()
	place_goal()
	goal_card.modulate.a = 0.0
	var tween := m._retarget(goal_card).set_parallel(false)
	tween.tween_property(goal_card, "modulate:a", 1.0, 0.35).set_delay(0.6)
	tween.tween_interval(GOAL_HOLD)
	tween.tween_property(goal_card, "modulate:a", 0.0, 0.6)
	tween.tween_callback(goal_card.queue_free)
	RunState.log_event("goal_card", {"rows": goal_card.get_child(0).get_child_count()})


## Under the hero, over the stage's floor (MainMenu._process keeps the lobby there).
func place_goal() -> void:
	if not is_instance_valid(goal_card):
		return
	var drop := maxf(m.size.y - MainMenu.VIEW.y, 0.0) * 0.5
	var mid := MainMenu.LOBBY.position.x + MainMenu.LOBBY.size.x * 0.5
	goal_card.position = Vector2(mid - goal_card.size.x * 0.5,
			MainMenu.VIEW.y - goal_card.size.y - MainMenu.LOBBY_CHIP.y - GOAL_LIFT + drop)


func hide_goal() -> void:
	if not is_instance_valid(goal_card) or goal_card.is_queued_for_deletion():
		return
	var card := goal_card
	var tween := m._retarget(card)
	tween.tween_property(card, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(card.queue_free)


## The welcome-back card (R-04): at most three lines and one way in.
func open_welcome(lines: Array[String], then: Callable) -> void:
	var box := m._modal("WELCOME BACK", "", true)
	box.custom_minimum_size = Vector2(640, 0)
	welcome_card = box.get_meta("modal")
	welcome_card.name = "WelcomeCard"
	for line in lines:
		var words := m._label(box, line, 17, UiKit.BONE, m._body)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m._gap(box, 6)
	m._label(box, "NEXT: " + Retention.next_goal(), 16, UiKit.GOLD, m._tracked(m._body, 1))
	var go := m._text_button(box, "BACK IN", 20)
	go.name = "BackIn"
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.custom_minimum_size.x = 260
	go.pressed.connect(func() -> void: _close(welcome_card, then))
	UiKit.chip(go, true)
	_open(welcome_card, go)


## The one-time ask (Telemetry, H-01): anonymous play stats, opt-in, changeable in Settings. Nothing leaves the device
## before a yes; a no deletes what was kept.
func open_consent(then: Callable) -> void:
	var box := m._modal("HELP SHAPE FEARFLIP", "", true)
	box.custom_minimum_size = Vector2(660, 0)
	consent_card = box.get_meta("modal")
	consent_card.name = "ConsentCard"
	for line: String in ["Send anonymous play stats: floors cleared, where you died, which screens you open. They show us where the game is too hard or confusing.",
			"No name, no FearFlip ID, no account, no advertising. A random install number only.",
			"You can change this any time in SETTINGS."]:
		var words := m._label(box, line, 16, UiKit.BONE, m._body)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m._gap(box, 6)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var yes := m._text_button(row, "YES, SEND", 18)
	yes.name = "ConsentYes"
	yes.custom_minimum_size.x = 210
	UiKit.chip(yes, true)
	var no := m._text_button(row, "NO THANKS", 18)
	no.name = "ConsentNo"
	no.custom_minimum_size.x = 210
	UiKit.chip(no)
	yes.pressed.connect(func() -> void:
		Telemetry.set_consent(true)
		_close(consent_card, then))
	no.pressed.connect(func() -> void:
		Telemetry.set_consent(false)
		_close(consent_card, then))
	_open(consent_card, yes)


## Out of room cards (RoomCards): what hosting takes, when the next cards come, and that a friend can host while you
## join free. `to_pass` opens the Fear Pass (none: no such button).
func open_need_card(to_pass := Callable()) -> void:
	if is_instance_valid(need_card) and not need_card.is_queued_for_deletion():
		return
	var box := m._modal("OUT OF ROOM CARDS", "", true)
	need_card = box.get_meta("modal")
	need_card.name = "NeedCard"
	m.move_child(need_card, m._fade.get_index())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	box.add_child(row)
	var picture := m._image(row, PassScreen.card_art(m), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	picture.custom_minimum_size = Vector2(150, 204)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	column.custom_minimum_size.x = 430
	row.add_child(column)
	var lines: Array[Array] = [["Hosting a room takes one card. It covers every rematch in that room.", UiKit.BONE]]
	lines.append(["Joining is always free: ask your friend to host, then type their code.", UiKit.GOLD])
	if RoomCards.held < RoomCards.FREE_CAP:
		lines.append(["%d free cards in %s, and every Monday after." % [RoomCards.WEEKLY,
				m._span(Race.seconds_left(Race.this_week(), Time.get_unix_time_from_system()))], UiKit.BONE])
	var next := MenuPass.next_card_level()
	if next > 0:
		lines.append(["The Fear Pass gives your next card at level %d." % next, UiKit.BONE])
	for line in lines:
		var words := m._label(column, line[0], 17, line[1], m._body)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	box.add_child(buttons)
	var first: Button = null
	if to_pass.is_valid():
		first = m._text_button(buttons, "FEAR PASS", 18)
		first.name = "NeedPass"
		first.custom_minimum_size.x = 230
		UiKit.chip(first, true)
		first.pressed.connect(func() -> void: _close(need_card, to_pass))
	var close := m._text_button(buttons, "CLOSE", 18)
	close.name = "NeedClose"
	close.custom_minimum_size.x = 200
	UiKit.chip(close, first == null)
	close.pressed.connect(func() -> void: _close(need_card, Callable()))
	_open(need_card, first if first != null else close)


## Leaving a room (plans/18): `title` and `line` say what ends, `yes` is its button, KEEP THE ROOM (and Esc) the way back.
func open_leave(title: String, line: String, yes: String, then: Callable) -> void:
	if leave_up():
		return
	var box := m._modal(title, "", true)
	leave_card = box.get_meta("modal")
	leave_card.name = "LeaveCard"  # last of all: over a hub screen too, where the Daily and the acts start
	var words := m._label(box, line, 17, UiKit.BONE, m._body)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = 520
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	box.add_child(buttons)
	var keep := m._text_button(buttons, "KEEP THE ROOM", 18)
	keep.name = "LeaveNo"
	keep.custom_minimum_size.x = 250
	UiKit.chip(keep)
	keep.pressed.connect(func() -> void: _close(leave_card, Callable()))
	var go := m._text_button(buttons, yes, 18)
	go.name = "LeaveYes"
	go.custom_minimum_size.x = 250
	UiKit.chip(go, true)
	go.pressed.connect(func() -> void: _close(leave_card, then))
	_open(leave_card, keep)


## The lines you can say to the friend in your room (Versus.LINES): `say` gets the one picked. MUTE is for theirs.
func open_talk(say: Callable) -> void:
	if talk_up():
		return
	var box := m._modal("SAY IT", "", true)
	talk_card = box.get_meta("modal")
	talk_card.name = "TalkCard"
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	var first: Button = null
	for i in Versus.LINES.size():
		var button := m._text_button(grid, Versus.LINES[i], 18)
		button.name = "Line%d" % i
		button.custom_minimum_size.x = 230
		UiKit.chip(button)
		button.pressed.connect(func() -> void: _close(talk_card, say.bind(i)))
		first = button if first == null else first
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	box.add_child(buttons)
	var mute := m._text_button(buttons, "UNMUTE THEM" if Versus.muted else "MUTE THEM", 16)
	mute.name = "Mute"
	mute.pressed.connect(func() -> void:
		Versus.muted = not Versus.muted
		mute.text = "UNMUTE THEM" if Versus.muted else "MUTE THEM")
	var close := m._text_button(buttons, "CLOSE", 16)
	close.name = "TalkClose"
	close.pressed.connect(func() -> void: _close(talk_card, Callable()))
	_open(talk_card, first)


func talk_up() -> bool:
	return is_instance_valid(talk_card) and talk_card.visible and not talk_card.is_queued_for_deletion()


func leave_up() -> bool:
	return is_instance_valid(leave_card) and leave_card.visible and not leave_card.is_queued_for_deletion()


## Your name (user, 30 Nov 2026: "after the tutorial, enter your name"): asked for once, when you have none and the
## tutorial is behind you, then changed from the profile once every Profile.RENAME_DAYS. The first ask has no way past
## it but a name; a change can be cancelled. `then` runs either way.
func open_name(then: Callable) -> void:
	if name_up():
		return
	var first := Profile.chosen_name.is_empty()
	var box := m._modal("ENTER YOUR NAME" if first else "CHANGE YOUR NAME", "", true)
	box.custom_minimum_size = Vector2(560, 0)
	name_card = box.get_meta("modal")
	name_card.name = "NameCard"
	if TouchControls.active():  # clear of a phone's keyboard
		var card := name_card.get_node("Card") as Control
		card.set_anchors_preset(Control.PRESET_CENTER_TOP)
		card.grow_vertical = Control.GROW_DIRECTION_END
		card.offset_top = 12.0
	var edit := _line_edit(box, Profile.chosen_name)
	edit.name = "NameEdit"
	var hint := m._label(box, "%d to %d letters, numbers, spaces, - or _. Friends find you by it." % [
			Profile.NAME_SHORTEST, Profile.NAME_LENGTH], 16, UiKit.BONE, m._body)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var once := m._label(box, "You can change it once every %d days." % Profile.RENAME_DAYS, 16, UiKit.GOLD, m._body)
	once.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m._gap(box, 6)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var save := m._text_button(row, "CONFIRM", 18)
	save.name = "NameSave"
	save.custom_minimum_size.x = 210
	UiKit.chip(save, true)
	var check := func(_typed := "") -> void:
		var cleaned := Profile.clean_name(edit.text)
		save.disabled = cleaned.length() < Profile.NAME_SHORTEST or cleaned == Profile.chosen_name
	var keep := func(_typed := "") -> void:
		if not save.disabled and Profile.rename(edit.text):
			m._paint_profile_card()
			_close(name_card, then)
	edit.text_changed.connect(check)
	edit.text_submitted.connect(keep)
	save.pressed.connect(keep)
	if not first:
		var cancel := m._text_button(row, "CANCEL", 18)
		cancel.name = "NameCancel"
		cancel.custom_minimum_size.x = 210
		UiKit.chip(cancel)
		cancel.pressed.connect(func() -> void: _close(name_card, then))
	check.call()
	_open(name_card, edit)
	edit.edit()
	edit.caret_column = edit.text.length()


## A line to type a name on, underlined faintly and gold while you type; only what a name can hold goes in, in capitals.
func _line_edit(parent: Control, text: String) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = text
	edit.placeholder_text = "YOUR NAME"
	edit.max_length = Profile.NAME_LENGTH
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.add_theme_font_override("font", m._display)
	edit.add_theme_font_size_override("font_size", 28)
	edit.add_theme_color_override("font_color", UiKit.BONE)
	edit.add_theme_color_override("font_placeholder_color", Color(UiKit.DIM, 0.6))
	edit.add_theme_color_override("caret_color", UiKit.GOLD)
	var line := StyleBoxFlat.new()
	line.bg_color = Color(0, 0, 0, 0.35)
	line.border_color = Color(UiKit.BONE, 0.25)
	line.border_width_bottom = 2
	line.set_content_margin_all(6)
	edit.add_theme_stylebox_override("normal", line)
	var focus := line.duplicate() as StyleBoxFlat
	focus.border_color = UiKit.GOLD
	edit.add_theme_stylebox_override("focus", focus)
	parent.add_child(edit)
	edit.text_changed.connect(func(typed: String) -> void:
		var kept := ""
		for letter in typed.to_upper():
			if Profile.NAME_CHARACTERS.contains(letter):
				kept += letter
		if kept != edit.text:
			var caret := edit.caret_column - (typed.length() - kept.length())
			edit.text = kept
			edit.caret_column = maxi(caret, 0))
	return edit


func name_up() -> bool:
	return is_instance_valid(name_card) and name_card.visible and not name_card.is_queued_for_deletion()


func need_up() -> bool:
	return is_instance_valid(need_card) and need_card.visible and not need_card.is_queued_for_deletion()


## True while one of these modal cards is up (Esc closes it like its main button).
func modal_up() -> bool:
	return name_up() or need_up() or leave_up() or talk_up() or (is_instance_valid(welcome_card) and welcome_card.visible) or (is_instance_valid(consent_card) and consent_card.visible)


func dismiss() -> void:
	if name_up():
		var cancel := name_card.find_child("NameCancel", true, false) as Button
		if cancel != null:
			cancel.pressed.emit()
	elif need_up():
		(need_card.find_child("NeedClose", true, false) as Button).pressed.emit()
	elif leave_up():
		(leave_card.find_child("LeaveNo", true, false) as Button).pressed.emit()
	elif talk_up():
		(talk_card.find_child("TalkClose", true, false) as Button).pressed.emit()
	elif is_instance_valid(welcome_card) and welcome_card.visible:
		(welcome_card.find_child("BackIn", true, false) as Button).pressed.emit()
	elif is_instance_valid(consent_card) and consent_card.visible:
		(consent_card.find_child("ConsentNo", true, false) as Button).pressed.emit()


func _open(card: Control, focus: Control) -> void:
	card.visible = true
	card.modulate.a = 0.0
	m._retarget(card).tween_property(card, "modulate:a", 1.0, 0.3)
	m._fence(card)
	focus.grab_focus()


func _close(card: Control, then: Callable) -> void:
	if card == null:
		return
	var tween := m._retarget(card)
	tween.tween_property(card, "modulate:a", 0.0, 0.14)
	tween.chain().tween_callback(card.queue_free if card in [name_card, need_card, leave_card, talk_card] else card.hide)
	if card == name_card:
		name_card = null  # built fresh each time; a second press on its way out does nothing
	elif card == need_card:
		need_card = null
	elif card == leave_card:
		leave_card = null
	elif card == talk_card:
		talk_card = null
	m._unfence()
	for under: Control in [m._screen, m._acts, m._how_to]:
		if is_instance_valid(under) and under.visible:
			m._fence(under)  # the card was over it: the keys stay on it
	if then.is_valid():
		then.call()
