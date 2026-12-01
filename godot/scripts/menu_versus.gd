class_name MenuVersus
extends RefCounted
## The dashboard's VERSUS page for MainMenu (plans/12): role cards, name plates, making and joining rooms by code
## or invite, the room tick and the start of a match.
## Shared state stays on `m`; see ARCHITECTURE.md.

## Your room cards' place on the first tile.
const CARD_COUNT := Vector2(100, 42)
## The room closes on a player you blocked (Profile.block); it doesn't say who.
const BLOCKED_ROOM := "THE ROOM CLOSED"

var m: MainMenu

var _versus_mode: Control
var _versus_code: LineEdit
var _card_count: HBoxContainer
## The third tile (JOIN A FRIEND; LEAVE THE ROOM while in one), and true once your friend's HELLO came: the Devil behind
## you is them, and the host's big button reads PLAY.
var _versus_join: Control
var _plate_key := ""
## A short note over the room's state for a moment ("COPIED"), and when it went up (ms).
var _versus_note := ""
var _versus_note_at := 0
## The browser's answer to a copy, kept alive until it comes (a page's clipboard can refuse).
var _copy_js: Array[JavaScriptObject] = []


func _init(host: MainMenu) -> void:
	m = host


## A 1v1 room beside the Long Night: the room (its code to share and how it stands; click it to copy), EASY or HARD
## (click to switch, before anyone joins), a friend's code to type (LEAVE THE ROOM while in one). Out of a room the first
## tile counts your room cards: hosting takes one (RoomCards), spent at PLAY, and joining is free. The big button, as
## BGMI's lobby has it (user, 15 Nov 2026): CREATE, INVITE while you wait, PLAY once your friend is in (the host starts
## the match; the friend's reads READY); the two roles.
func _build_versus_page() -> void:
	var page := m._page_holder("Versus")
	page.visible = false
	var step := MainMenu.QUEST_SIZE.y
	m._versus_room = m._race_tile(page, MainMenu.QUEST_TOP, MainMenu.Icon.DEMON, "VERSUS  ·  1v1", "", "")
	_tile_button(m._versus_room, "CopyCode", _copy_code)
	_build_card_count()
	_versus_mode = m._race_tile(page, MainMenu.QUEST_TOP + step, MainMenu.Icon.TARGET, TouchControls.keyless("MODE  ·  CLICK"), "", "")
	_tile_button(_versus_mode, "SwitchMode", _switch_mode)
	var join := m._race_tile(page, MainMenu.QUEST_TOP + 2 * step, MainMenu.Icon.MAIL, "JOIN A FRIEND", "TYPE IT, THEN ENTER", "")
	_versus_join = join
	_versus_code = LineEdit.new()
	_versus_code.name = "Code"
	_versus_code.placeholder_text = "CODE"
	_versus_code.max_length = Net.CODE_LENGTH
	_versus_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_versus_code.add_theme_font_override("font", m._display)
	_versus_code.add_theme_font_size_override("font_size", 22)
	_versus_code.add_theme_color_override("font_color", UiKit.GOLD)
	_versus_code.add_theme_color_override("font_placeholder_color", UiKit.DIM)
	_versus_code.add_theme_color_override("caret_color", UiKit.GOLD)
	_versus_code.add_theme_stylebox_override("normal", m._panel_style(UiKit.PANEL_BORDER, 1))
	_versus_code.add_theme_stylebox_override("focus", m._panel_style(UiKit.GOLD, 1))
	join.add_child(_versus_code)
	var clear := UiKit.safe_rect(MainMenu.QUEST_SIZE, UiKit.ROW_SAFE)
	m._place(_versus_code, Vector2(clear.end.x - MainMenu.TILE_VALUE_W, clear.get_center().y - 20.0),
			Vector2(MainMenu.TILE_VALUE_W, 40))
	_versus_code.text_changed.connect(func(text: String) -> void:
		var caret := _versus_code.caret_column
		_versus_code.text = text.to_upper()
		_versus_code.caret_column = caret)
	_versus_code.text_submitted.connect(_join_typed)
	_tile_button(join, "Leave", _leave_room)
	m._versus_play = m._big_button(page, "VersusPlay", "CREATE", "")
	m._versus_play.pressed.connect(_versus_pressed)
	var extent := Vector2((MainMenu.RIGHT_W - MainMenu.CARD_GAP) * 0.5, MainMenu.CARD_SIZE.y)
	_role_card(page, Rect2(Vector2(0, MainMenu.CARD_TOP), extent), MainMenu.Icon.HELMET, "RUNNER",
			"FIND THE KEYS IN THE BOXES\nREACH THE EXIT IN TIME\nEASY: THE MAP + DEVIL CAM")
	_role_card(page, Rect2(Vector2(extent.x + MainMenu.CARD_GAP, MainMenu.CARD_TOP), extent), MainMenu.Icon.DEMON, "DEVIL",
			"YOU SEE DOWN ONE CORRIDOR\nYOU HEAR STEPS AND THE MAP\nTHROUGH THE WALLS")
	_paint_versus()


## Your room cards, at the first tile's right end while you're in no room (its code goes there).
func _build_card_count() -> void:
	_card_count = HBoxContainer.new()
	_card_count.name = "RoomCards"
	_card_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_count.alignment = BoxContainer.ALIGNMENT_END
	_card_count.add_theme_constant_override("separation", 8)
	m._versus_room.add_child(_card_count)
	var clear := UiKit.safe_rect(MainMenu.QUEST_SIZE, UiKit.ROW_SAFE)
	m._place(_card_count, Vector2(clear.end.x - CARD_COUNT.x, clear.get_center().y - CARD_COUNT.y * 0.5), CARD_COUNT)
	m._image(_card_count, PassScreen.card_art(m), TextureRect.STRETCH_KEEP_ASPECT_CENTERED).custom_minimum_size = Vector2(30, CARD_COUNT.y)
	var count := m._label(_card_count, "", 24, UiKit.GOLD)
	count.name = "Count"
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## A see-through button over a whole tile.
func _tile_button(tile: Control, id: String, action: Callable) -> void:
	var button := Button.new()
	button.name = id
	button.flat = true
	button.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(action)
	tile.add_child(button)


## A role, laid out as a medal tile is: its icon, its name and three short lines.
func _role_card(parent: Control, rect: Rect2, icon: MainMenu.Icon, title: String, text: String) -> void:
	var card := Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", m._panel_style(UiKit.PANEL_BORDER, 2))
	parent.add_child(card)
	m._place(card, rect.position, rect.size)
	# Icon and name side by side, so three 14 px lines fit under them (the stacked layout ran off the tile, audit 5).
	m._place(m._image(card, m._icon(icon), TextureRect.STRETCH_KEEP_ASPECT_CENTERED), Vector2(rect.size.x * 0.5 - 52, 8), Vector2(34, 34))
	var head := m._label(card, title, 17, UiKit.GOLD)
	m._place(head, Vector2(rect.size.x * 0.5 - 12, 12), Vector2(rect.size.x * 0.5, 0))
	var words := m._label(card, text, 14, UiKit.BONE, m._body)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_constant_override("line_spacing", -2)
	m._place(words, Vector2(4, 48), Vector2(rect.size.x - 8, 0))


## The room's state on the page: its code, who is in (or why the link closed), the mode, what the big button does now
## (_versus_pressed), the way out, and the squad on the lobby floor (_paint_plates).
func _paint_versus() -> void:
	if m._versus_room == null:
		return
	# A hint beside the big code stays short; a long one (idle, or why the link closed) gets the tile to itself.
	var in_room := _in_room()
	var friend := in_room and m._friend_in
	var hint := m._versus_room.get_node("Hint") as Label
	(m._versus_room.get_node("Value") as Label).text = Net.code if in_room else ""
	if not Net.problem.is_empty():
		hint.text = Net.problem
	elif m._versus_starting:
		hint.text = "LOADING THE ROUND"
	elif in_room and Net.peer_here:
		hint.text = "%s IS IN" % Versus.peer().left(12)
	elif in_room and Net.connected():
		hint.text = TouchControls.keyless("WAITING  ·  CLICK TO COPY") if Versus.host else "JOINING..."
	elif in_room:
		hint.text = "CONNECTING..."
	else:
		hint.text = "ONE CARD HOSTS  ·  JOINING IS FREE" if RoomCards.on else "ONE OF YOU IS THE DEVIL  ·  ROLES SWAP"
	if Net.problem.is_empty() and not _versus_note.is_empty() and Time.get_ticks_msec() - _versus_note_at < 2000:
		hint.text = _versus_note
	_card_count.visible = RoomCards.on and not in_room and Net.problem.is_empty()
	var held := _card_count.get_node("Count") as Label
	held.text = str(RoomCards.held)
	held.add_theme_color_override("font_color", UiKit.GOLD if RoomCards.held > 0 else UiKit.BLOOD)
	var mode := "HARD" if Versus.hard else "EASY"
	var guest := in_room and not Versus.host  # the host's pick comes with the deal
	(_versus_mode.get_node("Value") as Label).text = "" if guest else mode
	(_versus_mode.get_node("Hint") as Label).text = "THE HOST PICKS IT" if guest else ("NO MAP  ·  NO DEVIL CAM"
			if Versus.hard else "RUNNER HAS MAP + DEVIL CAM")
	(_versus_join.get_node("Title") as Label).text = "LEAVE THE ROOM" if in_room else "JOIN A FRIEND"
	(_versus_join.get_node("Hint") as Label).text = "IT CLOSES BEHIND YOU" if in_room else "TYPE IT, THEN ENTER"
	(_versus_join.get_node("Leave") as Button).visible = in_room
	_versus_code.visible = not in_room
	var words := m._versus_play.find_children("*", "Label", true, false)
	var says: Array[String] = ["CREATE", "PRIVATE ROOM  ·  %s" % mode]
	if guest:
		says = ["READY", "THE HOST STARTS THE MATCH" if friend else "JOINING  ·  %s" % Net.code]
	elif friend:
		says = ["PLAY", "VS %s  ·  %s" % [Versus.peer().left(12), "1 ROOM CARD" if RoomCards.on and Net.code != RoomCards.paid else mode]]
	elif in_room:
		says = ["INVITE", "SEND THE CODE  ·  %s" % Net.code]
	(words[0] as Label).text = says[0]
	(words[1] as Label).text = says[1]
	(m._versus_play.get_node("Content") as CanvasItem).modulate.a = 0.55 if guest else 1.0  # not theirs to press
	_set_room(in_room)
	_paint_plates()


## In a room whose link holds (one that closed reads as none: CREATE makes another).
func _in_room() -> bool:
	return not Net.code.is_empty() and Net.problem.is_empty()


## The big button: CREATE a room (CrazyGames shows its Invite button meanwhile), INVITE (its code to send) while you
## wait in it, PLAY once your friend is in: the host deals the match, and its first round opens with the grab.
func _versus_pressed() -> void:
	if m._leaving or m._versus_starting:
		return
	if not _in_room():
		_open_room(Net.new_code(), true)  # needs a room card (RoomCards), which only PLAY spends
	elif not Versus.host:
		_say_versus("ONLY THE HOST STARTS")
	elif not m._friend_in:
		_copy_code()
	elif Net.peer_here and Net.connected():
		if m.pass_page.blocks_host():  # the host left and the room is yours now, but you have no card
			return
		RoomCards.spend(Net.code)
		Versus.match_seed = Versus.new_seed()
		Versus.round_number = 1
		Net.send(Versus.deal(GrabScene.LENGTH))
		_begin_versus()


## The third tile while in a room: out of it (the Devil lets go, the platters go dark).
func _leave_room() -> void:
	if m._leaving or m._versus_starting:
		return
	Net.leave()
	m._friend_in = false
	Portal.hide_invite()
	_paint_versus()


## A short note over the room's state.
func _say_versus(note: String) -> void:
	_versus_note = note
	_versus_note_at = Time.get_ticks_msec()
	_paint_versus()


## The squad on the lobby floor (user, 15 Nov 2026: "players can see other people's profiles"; "second player will be
## devil"): your friend is the Devil behind you, its platter red once they are in, and two name plates under the pair
## open their player's profile (yours; theirs compared with you). The Devil's invites until someone comes. Built again
## only when what they show changes.
func _paint_plates() -> void:
	var friend := m._room_on and m._friend_in
	m._lobby.set_friend(friend)
	var mine := Profile.card()
	var key := str([Versus.host, friend, Versus.peer_name, Versus.peer_card, mine, Profile.shown_name()]) if m._room_on else ""
	if key == _plate_key:
		return
	_plate_key = key
	for child in m._plates.get_children():
		m._plates.remove_child(child)  # out now: the next plate takes its name
		child.queue_free()
	if not m._room_on:
		return
	_name_plate(0, Profile.shown_name(), Profile.read_card(mine), Versus.host).pressed.connect(m._open_profile)
	if not friend:
		_name_plate(1, "INVITE A DEVIL" if Versus.host else "JOINING...", {}, false).pressed.connect(_copy_code)
		return
	var plate := _name_plate(1, Versus.peer(), Versus.peer_card, not Versus.host)
	if Versus.peer_card.is_empty():  # an older game sends no card: a name, and nothing to open
		plate.disabled = true
	else:
		plate.pressed.connect(m._open_profile.bind(Versus.peer_card.merged({"name": Versus.peer_name})))


## One name plate for slot `slot` (0 you, 1 your friend): the avatar in its frame, the name, level and title off
## `card` (Profile.read_card; {} = nobody yet: a + and what a press does), HOST on the one who starts the match.
func _name_plate(slot: int, title: String, card: Dictionary, leads: bool) -> Button:
	var edge: Color = UiKit.DIM if card.is_empty() and slot == 1 else [UiKit.GOLD, UiKit.BLOOD][slot]
	var plate := Button.new()
	plate.name = "Plate%d" % slot
	plate.set_meta("slot", slot)
	m._plates.add_child(plate)
	plate.size = MainMenu.PLATE_SIZE
	plate.pivot_offset = MainMenu.PLATE_SIZE * 0.5
	var idle := m._panel_style(edge, 2, Color(0.05, 0.03, 0.06, 0.92))
	idle.shadow_color = Color(edge, 0.3)
	idle.shadow_size = 12
	var lit := idle.duplicate() as StyleBoxFlat
	lit.border_color = Color.WHITE
	lit.shadow_color = Color(edge, 0.6)
	for state: String in ["normal", "pressed", "disabled"]:
		plate.add_theme_stylebox_override(state, idle)
	plate.add_theme_stylebox_override("hover", lit)
	m._hoverable(plate)
	plate.add_theme_stylebox_override("focus", lit)
	plate.button_down.connect(m._press.bind(plate, true))
	plate.button_up.connect(m._press.bind(plate, false))
	var text_x := 64.0
	var text_w := MainMenu.PLATE_SIZE.x - text_x - 10.0
	var under := "COPY THE ROOM CODE" if Versus.host else "ROOM %s" % Net.code
	if card.is_empty() and slot == 1:
		var plus := ProfileScreen.disc(46.0, edge, 2)
		plus.position = Vector2(8, 8)
		plate.add_child(plus)
		var cross := m._label(plus, "+", 30, edge)
		cross.set_anchors_preset(Control.PRESET_FULL_RECT)
		cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		ProfileScreen.framed_avatar(m, plate, Vector2(6, 6), 50, card.get("avatar", ""), card.get("frame", ""))
		under = "LV %d  ·  %s" % [card["level"], Profile.find("title", card["title"])["name"]] if not card.is_empty() else ""
	var role := "HOST" if leads else ("DEVIL" if slot == 1 else "")
	if not role.is_empty():  # the corner tag: who starts the match, else who it is that stands behind you
		var tag := m._label(plate, role, 10, UiKit.GOLD if leads else edge, m._tracked(m._body, 2))
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		m._place(tag, Vector2(0, 5), Vector2(MainMenu.PLATE_SIZE.x - 10, 0))
		text_w -= 40.0
	m._fit(m._label(plate, title, 16, UiKit.BONE), text_w).position = Vector2(text_x, 9)
	m._fit(m._label(plate, under, 11, edge), MainMenu.PLATE_SIZE.x - text_x - 10.0).position = Vector2(text_x, 36)
	plate.modulate.a = 0.0  # it rises into place
	plate.scale = Vector2.ONE * 0.8
	var rise := plate.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_property(plate, "modulate:a", 1.0, 0.25).set_delay(0.3 + 0.12 * slot)
	rise.tween_property(plate, "scale", Vector2.ONE, 0.35).set_delay(0.3 + 0.12 * slot)
	return plate


## Into room `code`: one you `made` (CREATE, INVITE: you host it), else a friend's (their code or invite). `again`: the
## relay said the last code you made was taken, so the friends you'd asked in are asked into this one instead.
## A room you make needs a room card in hand; with none, a notice says how to get one and no room is made.
func _open_room(code: String, made: bool, again := false) -> void:
	if made and not again and m.pass_page.blocks_host():
		return
	Versus.reset()
	m._friend_in = false
	Versus.host = made
	if not again:
		m._room_invites.clear()
		m._room_tries = 0
	if Net.join(code, made) and made:
		Portal.show_invite(code)
		for friend_id in m._room_invites:
			Profile.invite(friend_id, code)
	_paint_versus()


func _join_typed(text: String) -> void:
	if m._leaving or m._versus_starting:
		return
	var code := Net.clean_code(text)
	if code.is_empty():
		_versus_note = "A CODE IS %d LETTERS" % Net.CODE_LENGTH
		_versus_note_at = Time.get_ticks_msec()
		_paint_versus()
		return
	_versus_code.release_focus()
	_open_room(code, false)


## The room's maker picks the mode, before anyone is in.
func _switch_mode() -> void:
	if Net.peer_here or m._versus_starting or (not Net.code.is_empty() and not Versus.host):
		return
	Versus.hard = not Versus.hard
	_paint_versus()


func _copy_code() -> void:
	if Net.code.is_empty():
		return
	var link := Portal.invite_link(Net.code)
	var text := link if not link.is_empty() else Net.code
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(text)
		_copied([], true)
		return
	# A page may not write the clipboard (no permission, an iframe that doesn't allow it): say COPIED only once it did.
	var clipboard: Variant = JavaScriptBridge.get_interface("navigator").clipboard
	if clipboard == null:
		_copied([], false)
		return
	_copy_js = [JavaScriptBridge.create_callback(_copied.bind(true)), JavaScriptBridge.create_callback(_copied.bind(false))]
	clipboard.writeText(text).then(_copy_js[0], _copy_js[1])


func _copied(_args: Array, ok: bool) -> void:
	_versus_note = "COPIED  ·  SEND IT" if ok else "COPY BLOCKED  ·  READ IT OUT"
	_versus_note_at = Time.get_ticks_msec()
	_paint_versus()


## Opened from a CrazyGames invite link: straight into its room (instant multiplayer), once a launch.
func _take_invite() -> void:
	if Versus.my_name.is_empty():
		_fetch_name()
	if MainMenu._invite_taken:
		return
	MainMenu._invite_taken = true
	var code := Net.clean_code(Portal.invite_room())
	if not code.is_empty() and m._versus_room != null:
		m._show_page(2, false)
		_open_room(code, false)


## Your name on the wire is the profile's (Profile.wire_name): your own pick until the CrazyGames username comes.
func _fetch_name() -> void:
	Versus.my_name = Profile.wire_name()
	Profile.portal_name = await Portal.username()
	Versus.my_name = Profile.wire_name()
	if m.is_inside_tree():
		m._paint_profile_card()


## While in a room: say hello once both are in (the Devil behind you is your friend now); the host's PLAY deals the match
## (START, _versus_pressed) and both load round 1. If one leaves, whoever stays holds the room for the next one in.
func _tick_versus_room() -> void:
	if Net.code.is_empty() or m._versus_starting:
		return
	Net.poll()
	if Net.taken and Versus.host and m._room_tries < MainMenu.ROOM_TRIES:  # someone already plays on that code: make another
		m._room_tries += 1
		_open_room(Net.new_code(), true, true)
		return
	for msg in Net.drain():
		match msg[0]:
			Versus.PEER_JOINED:
				Net.send(Profile.card())  # before HELLO: the host deals the match on HELLO and reads no further
				Net.send([Versus.HELLO, Versus.PROTOCOL, Versus.my_name])
			Versus.CARD:
				Versus.peer_card = Profile.read_card(msg)
				var own: bool = Versus.peer_card["id"] == Profile.id  # your profile in another window (an older relay let it in)
				if own or Profile.is_blocked(str(Versus.peer_card["id"])):  # or a player you blocked (audit H-05)
					Net.leave()
					Net.problem = Net.PROBLEMS[4006] if own else BLOCKED_ROOM
					Versus.reset()
					m._friend_in = false
					Portal.hide_invite()
					_paint_versus()
					return
			Versus.HELLO:
				if msg[1] != Versus.PROTOCOL:
					Net.leave()
					Net.problem = "ANOTHER VERSION  ·  BOTH REFRESH THE PAGE"
					_paint_versus()
					return
				Versus.peer_name = msg[2]
				Profile.meet(Versus.peer_card, Versus.peer_name)
				m._friend_in = true
				m._lobby.thunder()  # they take the Devil on a flash of lightning, and you flinch
			Versus.PEER_LEFT:
				Versus.peer_name = ""
				Versus.peer_card = {}
				m._friend_in = false
				Versus.host = true
			Versus.START:
				if not Versus.host:
					Versus.take_start(msg)
					_begin_versus()
					return
	_paint_versus()


## Into round 1: a quiet fade to black (no flash or shake), and the floor opens on the grab's tableau (VersusIntro).
func _begin_versus() -> void:
	m._versus_starting = true
	Versus.dealt_at = Time.get_ticks_msec() / 1000.0
	Portal.hide_invite()
	_paint_versus()
	RunState.start_versus(Versus.round_seed())
	m._start(true)


## VERSUS's room on the dashboard (user, 17 Oct 2026): the Devil behind your body with a claw on its shoulder
## (LobbyStage.set_room), the key art sunk into a crimson dark under it.
func _set_room(on: bool) -> void:
	if on == m._room_on:
		return
	m._room_on = on
	m._lobby.set_room(on)
	m._retarget(m._veil).tween_property(m._veil, "color:a", MainMenu.ROOM_VEIL if on else 0.0, MainMenu.ROOM_VEIL_TIME).set_trans(Tween.TRANS_SINE)
