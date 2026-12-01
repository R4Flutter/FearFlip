extends Control
## The friends drawer (user, 24 Nov 2026: "friends list with slide in drawer ... keep LHS a > center of vertical ...
## from LHS to RHS ... show all friends, invite them, offline online and all their profiles"). A tab on the dashboard's
## left edge, its chevron at the screen's middle height; pressed (or tapped, or Esc to shut), a panel slides out from the
## left over the menu column, the tab riding its edge with the chevron turned round. In it: invites waiting for you
## (JOIN), who added you (ADD BACK, or × to wave it off: user, 24 Nov 2026, a friend list both sides see), your friends
## online first (a green dot, INVITE to your VERSUS room, PROFILE to compare), and a bar to find players and ADD them
## (Profile.friends). Its RIVALS tab (user, 30 Nov 2026: off the profile, "keep this in only" the friends list) holds
## a room to invite a friend into by its code, and the last VERSUS opponents with your record. The dashboard says
## "here" every Profile.HERE_EVERY s while it's open or you're in a room (every
## Profile.HERE_IDLE s otherwise, audit MP-05), so friends see you online and
## their invites and adds reach you; a new one nudges the tab and shows a toast beside it.
## Built by MainMenu (preloaded, like LobbyStage) only where VERSUS has a relay: no server, no friends.

const PANEL_W := 500.0  # a name and its status beside two painted buttons
## The panel's backdrop runs this far past the safe area's left edge (a phone's notch side), off screen.
const BLEED := 320.0
## The tab: as wide as the margin left of the menu column (MainMenu.MARGIN), so it never covers a row.
const HANDLE := Vector2(24, 136)
const CHEVRON := 30.0
const OPEN_TIME := 0.34
const CLOSE_TIME := 0.22
const SCRIM := 0.5
const PAD := 20.0
const LIST_TOP := 134.0
const ROW_H := 68.0
const AVATAR := 48.0
const DOT := 13.0
## A row's buttons: at least this wide (their words between the painted ends may need more: _line_up), this far apart
## and from the row's right end; its words start at TEXT_X.
const CHIP_W := 78.0
const CHIP_GAP := 4.0
const ROW_PAD := 8.0
const TEXT_X := AVATAR + 18.0
const BAR_H := 40.0
## Rows step in after the panel, this much apart (s), the first ROW_STAGGER_MAX of them.
const ROW_STAGGER := 0.03
const ROW_STAGGER_MAX := 8
## An INVITE reads SENT this long (ms) before it can be sent again.
const SENT_FOR := 30000
const TOAST_FOR := 5.0
const TOAST := Vector2(270, 54)
## The first "here" waits for the profile card to go up (MainMenu._paint_profile_card publishes it).
const FIRST_HERE := 1.5
const ONLINE := Color(0.35, 0.86, 0.47)
const OFFLINE := Color(0.45, 0.43, 0.47)
enum Tab { ALL, ONLINE, RIVALS }
const TAB_NODES: Array[String] = ["AllFriends", "OnlineFriends", "RivalFriends"]
const LOOKING := "LOOKING..."
const NOBODY := "NOBODY GOES BY THAT NAME YET"
const OUT_OF_REACH := "THE PLAYER SEARCH IS OUT OF REACH"
const NO_SERVER := "PLAYER SEARCH HAS NO SERVER IN THIS BUILD YET"
const NO_RIVALS := "NO RIVALS YET"
const NO_RIVALS_HINT := "Play VERSUS: whoever you face shows up here, with your record against them."
const EMPTY := "NO FRIENDS YET"
const EMPTY_HINT := "Find a player by name or FearFlip ID below, or add someone you faced in VERSUS. They show up here, online or not."
const NOBODY_ONLINE := "NOBODY'S ONLINE RIGHT NOW"
const NOBODY_ONLINE_HINT := "A friend on their dashboard shows up here with a green dot. Invite them then."

var menu: MainMenu
var is_open := false
var _scrim: ColorRect
var _panel: Control
var _handle: Button
var _chevron: Control
var _chevron_line: Line2D
var _handle_count: Label
var _handle_dot: Panel
var _badge: Control
var _badge_label: Label
var _online_label: Label
var _sub_label: Label
var _filters: Array[Button] = []
var _tab := Tab.ALL
var _scroll: ScrollContainer
var _list: VBoxContainer
var _note: Label
var _search: LineEdit
var _query := ""
var _found: Array[Dictionary] = []
var _status := ""
## A profile was opened from the list: the next open() finds its search as you left it.
var _keep_search := false
## Friend ID -> when INVITE was pressed (ms).
var _sent := {}
var _timer: Timer
var _tween: Tween
var _toast: Button
var _toast_tween: Tween
## What the list was last built from (Profile's friends, presence and invites): a "here" that changed nothing leaves it.
var _painted := ""
var _invites_seen: Array[String] = []
var _adds_seen: Array[String] = []
## When the last "here" went (ms); opening the drawer sends a fresh one unless one went within FRESH_MS.
var _last_here := -100000
const FRESH_MS := 5000


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim = ColorRect.new()
	_scrim.name = "Scrim"
	_scrim.color = Color(0, 0, 0, 0)
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.offset_left = -BLEED
	_scrim.offset_right = BLEED
	_scrim.gui_input.connect(func(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(_scrim)
	_build_panel()
	_build_handle()
	_build_toast()
	_place_panel(0.0)
	_timer = Timer.new()
	_timer.one_shot = true  # _say_here starts the next at here_every()
	_timer.timeout.connect(_say_here)
	add_child(_timer)
	get_tree().create_timer(FIRST_HERE).timeout.connect(_first_here)
	_paint_handle()
	resized.connect(func() -> void: _place_panel(1.0 if is_open else 0.0))


func _unhandled_input(event: InputEvent) -> void:
	if is_open and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		close()
		get_viewport().set_input_as_handled()


# --- Open and shut --------------------------------------------------------------------------------------------------

func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func open() -> void:
	if is_open or menu._leaving:
		return
	is_open = true
	_hide_toast()
	if not _keep_search:
		_query = ""
		_found.clear()
		_status = ""
		_search.text = ""
	_keep_search = false
	_paint_list(true)
	_slide(true)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	menu._fence(self)
	if Time.get_ticks_msec() - _last_here > FRESH_MS:  # a fresh look as it opens, unless one just came
		_say_here()
	else:
		_timer.start(minf(_timer.time_left, here_every()))  # open: back to the quick pace
	var first := _list.find_child("Friend_*", true, false) as Control
	(first if first != null else _search as Control).grab_focus()


## Shut, the panel sliding back off the left edge. `instant` for a screen that opens over the dashboard at once (a
## friend's profile).
func close(instant := false) -> void:
	if not is_open:
		return
	is_open = false
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu._unfence()
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null and is_ancestor_of(focus):
		focus.release_focus()
	if instant:
		if _tween != null:
			_tween.kill()
		_place_panel(0.0)
		_scrim.color.a = 0.0
		_chevron.rotation = 0.0
	else:
		_slide(false)


## The panel out (`opening`) or back, its tab riding its edge, the chevron turning round and the dashboard dimming.
func _slide(opening: bool) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	var time := OPEN_TIME if opening else CLOSE_TIME
	var from := (_panel.position.x + PANEL_W) / PANEL_W
	_tween.tween_method(_place_panel, from, 1.0 if opening else 0.0, time)
	_tween.tween_property(_scrim, "color:a", SCRIM if opening else 0.0, time * 0.8)
	_tween.tween_property(_chevron, "rotation", PI if opening else 0.0, time)
	if opening:  # the rows step in after the panel, top first
		var rows := _list.get_children()
		for i in mini(rows.size(), ROW_STAGGER_MAX):
			var row := rows[i] as Control
			row.modulate.a = 0.0
			_tween.tween_property(row, "modulate:a", 1.0, 0.22).set_delay(0.08 + i * ROW_STAGGER)


## `out` 0 = shut (off the left edge), 1 = open.
func _place_panel(out: float) -> void:
	_panel.position = Vector2(-PANEL_W + PANEL_W * out, 0.0)
	_panel.size = Vector2(PANEL_W, size.y)
	_handle.position = Vector2(_panel.position.x + PANEL_W, roundf((size.y - HANDLE.y) * 0.5))
	if _toast != null:
		_toast.position.y = _handle.position.y + (HANDLE.y - TOAST.y) * 0.5


# --- The tab on the edge --------------------------------------------------------------------------------------------

func _build_handle() -> void:
	_handle = Button.new()
	_handle.name = "FriendsHandle"
	_handle.size = HANDLE
	_handle.custom_minimum_size = HANDLE
	_handle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var looks := {"normal": [Color(UiKit.INK, 0.9), Color(UiKit.BRASS, 0.6)],
			"hover": [Color(0.09, 0.06, 0.08, 0.95), UiKit.GOLD], "pressed": [Color(0.03, 0.02, 0.03, 0.95), UiKit.GOLD]}
	looks["focus"] = looks["hover"]
	looks["hover_pressed"] = looks["hover"]
	for state: String in looks:
		var look := StyleBoxFlat.new()
		look.bg_color = looks[state][0]
		look.border_color = looks[state][1]
		look.set_border_width_all(1)
		look.border_width_left = 0
		look.corner_radius_top_right = 12
		look.corner_radius_bottom_right = 12
		look.shadow_color = Color(0, 0, 0, 0.45)
		look.shadow_size = 8
		_handle.add_theme_stylebox_override(state, look)
	_handle.pressed.connect(toggle)
	menu._hoverable(_handle)
	_handle.add_theme_stylebox_override("focus", _handle.get_theme_stylebox("hover"))  # keys light it as the pointer does
	add_child(_handle)
	# No tab on the edge (user, 29 Nov 2026: "remove this"): the lobby bar's friends chip opens the list. The node stays
	# hidden so the panel, toast and nudge code keep their anchor.
	_handle.visible = false
	# Who's on: a green dot and how many, at the top.
	_handle_dot = _dot(_handle, ONLINE, 8.0)
	_handle_dot.position = Vector2((HANDLE.x - 8.0) * 0.5, 13)
	_handle_count = menu._label(_handle, "", 12, ONLINE)
	_handle_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(_handle_count, Vector2(0, 22), Vector2(HANDLE.x, 0))
	# The chevron at the middle: > shut, < open.
	_chevron = Control.new()
	_chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chevron.size = Vector2.ONE * CHEVRON
	_chevron.pivot_offset = _chevron.size * 0.5
	_chevron.position = Vector2((HANDLE.x - CHEVRON) * 0.5, (HANDLE.y - CHEVRON) * 0.5)
	_handle.add_child(_chevron)
	_chevron_line = Line2D.new()
	_chevron_line.points = PackedVector2Array([Vector2(0.38, 0.22) * CHEVRON, Vector2(0.64, 0.5) * CHEVRON,
			Vector2(0.38, 0.78) * CHEVRON])
	_chevron_line.width = 3.0
	_chevron_line.default_color = UiKit.BONE
	_chevron_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_chevron_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_chevron_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_chevron.add_child(_chevron_line)
	# FRIENDS up the tab, under the chevron.
	var word := menu._label(_handle, "FRIENDS", 10, UiKit.DIM, menu._tracked(menu._body, 2))
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	word.size = Vector2(44, 14)
	word.pivot_offset = word.size * 0.5
	word.rotation = -PI * 0.5
	word.position = Vector2(HANDLE.x * 0.5 - 22.0, HANDLE.y - 32.0)
	# Invites waiting: a blood badge on the corner.
	_badge = Panel.new()
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var round := StyleBoxFlat.new()
	round.bg_color = UiKit.BLOOD
	round.border_color = UiKit.INK
	round.set_border_width_all(2)
	round.set_corner_radius_all(11)
	_badge.add_theme_stylebox_override("panel", round)
	_badge.size = Vector2(22, 22)
	_badge.pivot_offset = _badge.size * 0.5
	_badge.position = Vector2(HANDLE.x - 13.0, -9.0)
	_handle.add_child(_badge)
	_badge_label = menu._label(_badge, "", 11, Color.WHITE)
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	menu._place(_badge_label, Vector2.ZERO, _badge.size)
	_handle.mouse_entered.connect(_lift_handle.bind(true))
	_handle.mouse_exited.connect(_lift_handle.bind(false))
	_handle.focus_entered.connect(_lift_handle.bind(true))
	_handle.focus_exited.connect(_lift_handle.bind(false))


## Hovered or focused, the chevron lights gold and leans out a little.
func _lift_handle(on: bool) -> void:
	var tween := menu._retarget(_chevron_line)
	tween.tween_property(_chevron_line, "default_color", UiKit.GOLD if on else UiKit.BONE, MainMenu.FOCUS_TIME)
	tween.tween_property(_chevron_line, "position:x", 3.0 if on and not is_open else 0.0, MainMenu.FOCUS_TIME)


func _paint_handle() -> void:
	var online := Profile.friends.filter(func(friend: Dictionary) -> bool: return Profile.is_online(friend["id"])).size()
	_handle_count.text = str(online)
	_handle_count.visible = online > 0
	_handle_dot.visible = online > 0
	var waiting := Profile.invites.size() + Profile.added.size()  # invites, and players to add back
	_badge.visible = waiting > 0
	_badge_label.text = str(waiting)
	menu._paint_friends_button(online, waiting)


## A new invite came: the tab nudges out twice and its badge pops.
func _nudge() -> void:
	var tween := menu._retarget(_handle).set_parallel(false)
	var rest := _handle.position.x
	for step: float in [10.0, 0.0, 6.0, 0.0]:
		tween.tween_property(_handle, "position:x", rest + step, 0.09)
	var pop := menu._retarget(_badge).set_parallel(false)
	pop.tween_property(_badge, "scale", Vector2.ONE * 1.35, 0.1)
	pop.tween_property(_badge, "scale", Vector2.ONE, 0.18)


# --- The toast beside the tab ---------------------------------------------------------------------------------------

func _build_toast() -> void:
	_toast = Button.new()
	_toast.name = "InviteToast"
	_toast.size = TOAST
	_toast.visible = false
	UiKit.chip(_toast, true)
	_toast.pressed.connect(open)
	add_child(_toast)
	_toast.position = Vector2(-TOAST.x, 0)


## `card`'s name over `line` (what they did) beside the tab, for a few seconds; pressed, the drawer opens.
func _show_toast(card: Dictionary, line: String) -> void:
	if is_open:
		return
	for child in _toast.get_children():
		if child.name != "Plate":
			child.queue_free()
	var name_label := menu._fit(menu._label(_toast, _name(card), 16, Color.WHITE), TOAST.x - 28)
	name_label.position = Vector2(16, 6)
	menu._label(_toast, line, 11, UiKit.GOLD).position = Vector2(17, 30)
	_toast.visible = true
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_property(_toast, "position:x", HANDLE.x + 12.0, 0.4).from(-TOAST.x)
	_toast_tween.tween_interval(TOAST_FOR)
	_toast_tween.tween_property(_toast, "position:x", -TOAST.x - 20.0, 0.3).set_ease(Tween.EASE_IN)
	_toast_tween.tween_callback(_toast.hide)


func _hide_toast() -> void:
	if _toast_tween != null:
		_toast_tween.kill()
	_toast.visible = false


# --- The panel ------------------------------------------------------------------------------------------------------

func _build_panel() -> void:
	_panel = Control.new()
	_panel.name = "FriendsPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP  # clicks on it never reach the dashboard under it
	add_child(_panel)
	var back := Panel.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.04, 0.025, 0.038, 0.97)
	look.border_color = Color(UiKit.BRASS, 0.55)
	look.border_width_right = 1
	look.shadow_color = Color(0, 0, 0, 0.65)
	look.shadow_size = 30
	# The painted horned panel once its art is in (user, 29 Nov 2026), its left horns bled off-screen with the panel.
	back.add_theme_stylebox_override("panel", UiKit.panel_style(0.97) if UiKit.painted() else look)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.offset_left = -BLEED
	if UiKit.painted():  # the iron's top and bottom edges bleed off-screen too: only its open edge shows
		back.offset_top = -60
		back.offset_bottom = 60
	_panel.add_child(back)
	var glow := menu._image(_panel, menu._gradient(Color(UiKit.BLOOD, 0.0), Color(UiKit.BLOOD, 0.1), Vector2(1, 0)),
			TextureRect.STRETCH_SCALE)  # a faint ember along the open edge
	glow.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	glow.offset_left = -90
	# Heading: FRIENDS, how many are on, how many there are.
	var title := menu._label(_panel, "FRIENDS", 26, UiKit.BONE)
	title.position = Vector2(PAD, 18)
	_online_label = menu._label(_panel, "", 12, ONLINE)
	_online_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu._place(_online_label, Vector2(PAD, 30), Vector2(PANEL_W - PAD * 2.0, 0))
	_sub_label = menu._label(_panel, "", 11, UiKit.DIM)
	_sub_label.position = Vector2(PAD + 1, 56)
	var rule := UiKit.rule(_panel, PANEL_W - PAD * 2.0)
	rule.position = Vector2(PAD, 76)
	# ALL | ONLINE | RIVALS.
	var tab_w := (PANEL_W - PAD * 2.0) / TAB_NODES.size()
	for i in TAB_NODES.size():
		var tab := Button.new()
		tab.name = TAB_NODES[i]
		tab.flat = true
		tab.add_theme_font_override("font", menu._tracked(menu._body, 2))
		tab.add_theme_font_size_override("font_size", 13)
		_panel.add_child(tab)
		menu._place(tab, Vector2(PAD + i * tab_w, 90), Vector2(tab_w, 34))
		tab.pressed.connect(_set_filter.bind(i))
		menu._hoverable(tab)
		_filters.append(tab)
	_scroll = ScrollContainer.new()
	_scroll.name = "FriendsScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	UiKit.scroll_bar(_scroll)
	_panel.add_child(_scroll)
	_scroll.position = Vector2(PAD - 4.0, LIST_TOP)
	_list = VBoxContainer.new()
	_list.name = "FriendsList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	_scroll.add_child(_list)
	# Find and add: a name or FearFlip ID, looked up in the player directory on Enter or FIND.
	_search = LineEdit.new()
	_search.name = "FriendSearch"
	_search.placeholder_text = "ADD A FRIEND  ·  NAME OR FF-ID"
	_search.max_length = Versus.MAX_NAME
	_search.add_theme_font_override("font", menu._display)
	_search.add_theme_font_size_override("font_size", 15)
	_search.add_theme_color_override("font_color", UiKit.BONE)
	_search.add_theme_color_override("font_placeholder_color", UiKit.DIM)
	_search.add_theme_color_override("caret_color", UiKit.GOLD)
	var line := StyleBoxFlat.new()
	line.bg_color = Color(0, 0, 0, 0.35)
	line.border_color = Color(UiKit.BONE, 0.22)
	line.set_border_width_all(1)
	line.set_corner_radius_all(3)
	line.content_margin_left = 12
	line.content_margin_right = 8
	_search.add_theme_stylebox_override("normal", line)
	var lit := line.duplicate() as StyleBoxFlat
	lit.border_color = UiKit.GOLD
	_search.add_theme_stylebox_override("focus", lit)
	_search.text_changed.connect(func(typed: String) -> void:
		var caret := _search.caret_column
		_search.text = typed.to_upper()
		_search.caret_column = caret)
	_search.text_submitted.connect(_find)
	_panel.add_child(_search)
	var find := menu._text_button(_panel, "FIND", 15)
	find.name = "FriendFind"
	UiKit.chip(find)
	find.pressed.connect(func() -> void: _find(_search.text))
	_note = menu._label(_panel, "", 11, UiKit.GOLD)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lay_out := func() -> void:
		var bar_y := _panel.size.y - BAR_H - 18.0
		var find_size := find.get_combined_minimum_size()
		menu._place(_search, Vector2(PAD, bar_y), Vector2(PANEL_W - PAD * 2.0 - find_size.x - 8.0, BAR_H))
		menu._place(find, Vector2(PANEL_W - PAD - find_size.x, bar_y + (BAR_H - find_size.y) * 0.5), find_size)
		menu._place(_note, Vector2(PAD, bar_y - 22.0), Vector2(PANEL_W - PAD * 2.0, 0))
		_scroll.size = Vector2(PANEL_W - PAD * 2.0 + 8.0, bar_y - 30.0 - LIST_TOP)
	_panel.resized.connect(lay_out)
	lay_out.call()


func _set_filter(tab: Tab) -> void:
	_tab = tab
	_query = ""
	_found.clear()
	_status = ""
	_paint_list(true)


## Rebuilds the heading, the tabs and the list from Profile (`force`: even when nothing changed since the last build),
## keeping focus on the same row when it's still there.
func _paint_list(force := false) -> void:
	var online := Profile.friends.filter(func(friend: Dictionary) -> bool: return Profile.is_online(friend["id"])).size()
	_online_label.text = "%d ONLINE" % online if online > 0 else ""
	_sub_label.text = "%d FRIEND%s  ·  INVITE ONE TO A VERSUS ROOM" % [Profile.friends.size(), "" if Profile.friends.size() == 1 else "S"]
	_paint_filters(online)
	var key := "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [Profile.friends, Profile.presence, Profile.invites, Profile.added,
			Profile.rivals, _tab, _query, _found, _status, [menu._friend_in, Versus.peer_card.get("id", "")]]
	if not force and key == _painted:
		return
	_painted = key
	var focus := get_viewport().gui_get_focus_owner()
	var keep := String(focus.name) if focus != null and _list.is_ancestor_of(focus) else ""
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	if not _query.is_empty():
		_fill_found()
	elif _tab == Tab.RIVALS:
		_fill_rivals()
	else:
		_fill_friends()
	if not keep.is_empty():
		var again := _list.find_child(keep, true, false) as Control
		if again != null and again.focus_mode != Control.FOCUS_NONE:
			again.grab_focus.call_deferred()


func _paint_filters(online: int) -> void:
	var words := ["ALL  ·  %d" % Profile.friends.size(), "ONLINE  ·  %d" % online,
			"RIVALS  ·  %d" % Profile.rivals.size()]
	for i in _filters.size():
		var on := i == _tab and _query.is_empty()
		var tab := _filters[i]
		tab.text = words[i]
		for state: String in ["font_color", "font_pressed_color"]:
			tab.add_theme_color_override(state, UiKit.GOLD if on else UiKit.DIM)
		for state: String in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
			tab.add_theme_color_override(state, UiKit.GOLD if on else UiKit.BONE)
		var line := StyleBoxFlat.new()
		line.bg_color = Color.TRANSPARENT
		line.border_color = UiKit.GOLD if on else Color(UiKit.BRASS, 0.25)
		line.border_width_bottom = 2 if on else 1
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			tab.add_theme_stylebox_override(state, line)


func _fill_friends() -> void:
	if not Profile.invites.is_empty():
		_section("INVITES", UiKit.BLOOD)
		for invite: Dictionary in Profile.invites:
			_invite_row(invite)
	if not Profile.added.is_empty():
		_section("ADDED YOU", UiKit.GOLD)
		for card: Dictionary in Profile.added:
			_added_row(card)
	if not Profile.invites.is_empty() or not Profile.added.is_empty():
		_section("FRIENDS", UiKit.DIM)
	var shown := Profile.friends_by_status().filter(func(friend: Dictionary) -> bool:
		return _tab != Tab.ONLINE or Profile.is_online(friend["id"]))
	for friend: Dictionary in shown:
		_friend_row(friend)
	if Profile.friends.is_empty():
		_empty(EMPTY, EMPTY_HINT)
		var met := Profile.rivals.filter(func(rival: Dictionary) -> bool:
			return not Profile.is_friend(rival["id"]) and not Profile.added.any(func(card: Dictionary) -> bool:
				return card["id"] == rival["id"]))
		if not met.is_empty():
			_section("PLAYERS YOU FACED", UiKit.DIM)
			for rival: Dictionary in met:
				_found_row(rival)
	elif shown.is_empty():
		_empty(NOBODY_ONLINE, NOBODY_ONLINE_HINT)


## RIVALS: a room to invite someone into by its code, then the last Profile.MAX_RIVALS VERSUS opponents, newest first,
## with your record against each (gold when you lead).
func _fill_rivals() -> void:
	var invite := menu._text_button(_list, "INVITE A FRIEND BY CODE", 15)
	invite.name = "InviteByCode"
	invite.tooltip_text = "Makes a VERSUS room for the two of you: send them its code"
	UiKit.chip(invite, true)
	invite.custom_minimum_size = Vector2(_row_width(), maxf(BAR_H, invite.custom_minimum_size.y))
	invite.pressed.connect(_invite_by_code)
	if Profile.rivals.is_empty():
		_empty(NO_RIVALS, NO_RIVALS_HINT)
		return
	_section("THE LAST %d YOU FACED" % Profile.MAX_RIVALS, UiKit.DIM)
	for rival: Dictionary in Profile.rivals:
		var won := int(rival.get("won", 0))
		var lost := int(rival.get("lost", 0))
		var record := "W%d L%d" % [won, lost]
		if int(rival.get("drawn", 0)) > 0:
			record += " D%d" % int(rival["drawn"])
		_player_row("Rival_%s" % rival["id"], rival, "%s  ·  LV %d" % [record, int(rival.get("level", 0))],
				UiKit.GOLD if won > lost else UiKit.DIM)


func _fill_found() -> void:
	var heading := HBoxContainer.new()
	heading.name = "FoundHeading"
	_list.add_child(heading)
	var words := menu._label(heading, "FOUND  ·  %d" % _found.size() if _status.is_empty() else "FIND A PLAYER", 12, UiKit.DIM,
			menu._tracked(menu._body, 2))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back := menu._text_button(heading, "BACK TO RIVALS" if _tab == Tab.RIVALS else "BACK TO FRIENDS", 12)
	back.name = "BackToFriends"
	back.pressed.connect(_set_filter.bind(_tab))
	if not _status.is_empty():
		_empty(_status, "")
		return
	for card: Dictionary in _found:
		_found_row(card)


# --- Rows -----------------------------------------------------------------------------------------------------------

func _friend_row(friend: Dictionary) -> void:
	var friend_id: String = friend["id"]
	var online := Profile.is_online(friend_id)
	var row := _row("Friend_%s" % friend_id, friend, online, false)
	var status := HBoxContainer.new()
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_constant_override("separation", 8)
	status.position = Vector2(TEXT_X, 38)
	row.add_child(status)
	var seen := menu._label(status, Profile.status_text(friend_id), 11, ONLINE if online else UiKit.DIM)
	var level := menu._label(status, "LV %d" % int(friend.get("level", 0)), 11, UiKit.GOLD)
	var sent: bool = _sent.has(friend_id) and Time.get_ticks_msec() - int(_sent[friend_id]) < SENT_FOR
	var with_you: bool = menu._friend_in and Versus.peer_card.get("id", "") == friend_id  # already in your room
	var words := "IN ROOM" if with_you else ("SENT" if sent else "INVITE")
	var invite := _chip(row, "Invite_%s" % friend_id, words, online and not with_you)
	invite.disabled = not online or sent or with_you
	invite.pressed.connect(_invite.bind(friend))
	var profile := _chip(row, "Profile_%s" % friend_id, "PROFILE", false)
	profile.pressed.connect(_open_profile.bind(friend))
	var room := _line_up(row, [invite, profile])
	menu._fit(seen, room - level.get_combined_minimum_size().x - status.get_theme_constant("separation"))
	row.pressed.connect(_open_profile.bind(friend))


func _invite_row(invite: Dictionary) -> void:
	var row := _row("Invite_%s_%s" % [invite["id"], invite["room"]], invite, true, true)
	var ago: int = invite.get("ago", 0)
	var when := "JUST NOW" if ago < 60 else "%dM AGO" % floori(ago / 60.0)
	var join := _chip(row, "Join_%s" % invite["id"], "JOIN", true)
	join.pressed.connect(_join.bind(invite))
	var later := _cross(row, "Later_%s" % invite["id"])
	menu._fit(menu._label(row, "VERSUS INVITE  ·  %s" % when, 11, UiKit.GOLD), _line_up(row, [join, later])) \
			.position = Vector2(TEXT_X, 38)
	later.pressed.connect(func() -> void:
		Profile.answer_invite(invite)
		_paint_handle()
		_paint_list(true))
	row.pressed.connect(_join.bind(invite))


## Someone who added you: ADD BACK (your friend too then, both lists hold each other) or × (off this list for good).
func _added_row(card: Dictionary) -> void:
	var card_id: String = card["id"]
	var row := _row("Added_%s" % card_id, card, card.get("online", false) == true, false)
	var line := "ADDED YOU  ·  LV %d" % int(card.get("level", 0))
	var add := _chip(row, "AddBack_%s" % card_id, "ADD BACK", true)
	add.pressed.connect(func() -> void:
		if Profile.add_friend(card):
			_paint_handle()
			_paint_list(true)
			_say_here())
	var later := _cross(row, "Ignore_%s" % card_id)
	menu._fit(menu._label(row, line, 11, UiKit.GOLD), _line_up(row, [add, later])).position = Vector2(TEXT_X, 38)
	later.pressed.connect(func() -> void:
		Profile.ignore_add(card_id)
		_paint_handle()
		_paint_list(true))
	row.pressed.connect(_open_profile.bind(card))


## A find (or someone you faced, while you have no friends), with their level and E/D.
func _found_row(card: Dictionary) -> void:
	_player_row("Found_%s" % card["id"], card, "LV %d  ·  E/D %s" % [int(card.get("level", 0)),
			Profile.ratio_text(Profile.escape_ratio(card))], UiKit.DIM)


## A player over `line`: ADD (ADDED once they're a friend, YOU for yourself) and PROFILE.
func _player_row(row_name: String, card: Dictionary, line: String, tint: Color) -> void:
	var card_id: String = card["id"]
	var row := _row(row_name, card, Profile.is_online(card_id), false)
	var me := card_id == Profile.id
	var friend := Profile.is_friend(card_id)
	var add := _chip(row, "Add_%s" % card_id, "YOU" if me else ("ADDED" if friend else "ADD"), not me and not friend)
	add.disabled = me or friend
	add.pressed.connect(func() -> void:
		if Profile.add_friend(card):
			_paint_handle()
			_paint_list(true)
			_say_here())
	var profile := _chip(row, "Profile_%s" % card_id, "PROFILE", false)
	profile.pressed.connect(_open_profile.bind(card))
	menu._fit(menu._label(row, line, 11, tint), _line_up(row, [add, profile])).position = Vector2(TEXT_X, 38)
	row.pressed.connect(_open_profile.bind(card))


## A row's frame: a flat button (it opens what the row is about) with the avatar, its status dot and the name.
func _row(row_name: String, card: Dictionary, online: bool, invite: bool) -> Button:
	var row := Button.new()
	row.name = row_name
	row.flat = false
	row.custom_minimum_size = Vector2(_row_width(), ROW_H)
	var edge := Color(UiKit.GOLD, 0.7) if invite else Color(UiKit.BRASS, 0.18)
	var fill := Color(UiKit.GOLD, 0.07) if invite else Color(1, 1, 1, 0.025)
	var looks := {"normal": [fill, edge], "hover": [Color(fill, fill.a + 0.05), UiKit.GOLD],
			"pressed": [Color(fill, fill.a + 0.08), UiKit.GOLD]}
	looks["focus"] = looks["hover"]
	looks["hover_pressed"] = looks["hover"]
	for state: String in looks:
		var look := StyleBoxFlat.new()
		look.bg_color = looks[state][0]
		look.border_color = looks[state][1]
		look.set_border_width_all(1)
		look.set_corner_radius_all(4)
		row.add_theme_stylebox_override(state, look)
	_list.add_child(row)
	menu._hoverable(row)
	row.add_theme_stylebox_override("focus", row.get_theme_stylebox("hover"))
	var face := ProfileScreen.framed_avatar(menu, row, Vector2(8, (ROW_H - AVATAR) * 0.5), AVATAR,
			str(card.get("avatar", "")), str(card.get("frame", "")))
	if not invite:
		var dot := _dot(face, ONLINE if online else OFFLINE, DOT)
		dot.position = Vector2(AVATAR - DOT + 1.0, AVATAR - DOT + 1.0)
	var called := menu._label(row, _name(card), 17, UiKit.BONE)  # _line_up fits it beside the buttons
	called.name = "Name"
	called.position = Vector2(TEXT_X, 10)
	return row


func _chip(row: Control, chip_name: String, words: String, primary: bool) -> Button:
	var button := menu._text_button(row, words, 13)
	button.name = chip_name
	UiKit.chip(button, primary)
	button.custom_minimum_size.x = CHIP_W
	return button


func _cross(row: Control, cross_name: String) -> Button:
	var button := menu._text_button(row, "×", 22)
	button.name = cross_name
	button.custom_minimum_size.x = 32.0
	return button


## `buttons` side by side up to the row's right end, each the size it really needs (a painted one is wider than its
## words by its iron ends, and taller on a phone) and centred in the row's height, with the name fitted into what's left
## (user, 30 Nov 2026: PROFILE was cut off at the list's edge). Returns that width, for the row's second line.
func _line_up(row: Button, buttons: Array[Button]) -> float:
	var x := _row_width() - ROW_PAD
	for i in range(buttons.size() - 1, -1, -1):
		var extent := buttons[i].get_combined_minimum_size()
		x -= extent.x
		menu._place(buttons[i], Vector2(x, (ROW_H - extent.y) * 0.5), extent)
		x -= CHIP_GAP
	var room := x - TEXT_X
	menu._fit(row.get_node("Name") as Label, room)
	return room


func _section(title: String, color: Color) -> void:
	var words := menu._label(_list, title, 11, color, menu._tracked(menu._body, 3))
	words.name = "Section_%s" % title.to_pascal_case()
	words.custom_minimum_size.y = 22
	words.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


func _empty(title: String, hint: String) -> void:
	var box := VBoxContainer.new()
	box.name = "Empty"
	box.add_theme_constant_override("separation", 6)
	_list.add_child(box)
	_gap(box, 18)
	var big := menu._label(box, title, 18, UiKit.BONE)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	big.custom_minimum_size.x = _row_width()
	if not hint.is_empty():
		var small := menu._label(box, hint, 13, UiKit.DIM, menu._body)
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		small.custom_minimum_size.x = _row_width()
	_gap(box, 10)


func _gap(parent: Control, height: float) -> void:
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size.y = height
	parent.add_child(gap)


func _dot(parent: Control, color: Color, extent: float) -> Panel:
	var dot := Panel.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := StyleBoxFlat.new()
	look.bg_color = color
	look.border_color = UiKit.INK
	look.set_border_width_all(2 if extent > 10.0 else 0)
	look.set_corner_radius_all(ceili(extent * 0.5))
	if color == ONLINE:
		look.shadow_color = Color(ONLINE, 0.5)
		look.shadow_size = 4
	dot.add_theme_stylebox_override("panel", look)
	dot.size = Vector2.ONE * extent
	parent.add_child(dot)
	return dot


func _row_width() -> float:
	return PANEL_W - PAD * 2.0 - 6.0


func _name(card: Dictionary) -> String:
	var called := str(card.get("name", ""))
	return called.to_upper() if not called.is_empty() else Profile.NAMELESS


# --- What the rows do -----------------------------------------------------------------------------------------------

## INVITE: your VERSUS room (made now if you aren't in one) on the dashboard's VERSUS page, and the friend asked into it.
func _invite(friend: Dictionary) -> void:
	if menu._leaving or menu._versus_starting:
		return
	if menu._in_room() and Net.peer_here:
		_say("YOUR ROOM IS FULL")
		return
	if menu._in_room() and not Versus.host:
		_say("ONLY YOUR ROOM'S HOST INVITES")
		return
	if not menu._in_room():
		if not RoomCards.can_host():  # no room card: the notice needs the dashboard
			close()
			menu.pass_page.blocks_host()
			return
		menu._show_page(2)
		menu._open_room(Net.new_code(), true)
	if Net.code.is_empty():
		_say(Net.problem if not Net.problem.is_empty() else "VERSUS IS OUT OF REACH")
		return
	if not menu._room_invites.has(friend["id"]):  # asked again if the room has to move to another code
		menu._room_invites.append(friend["id"])
	_sent[friend["id"]] = Time.get_ticks_msec()
	_paint_list(true)
	Profile.invite(friend["id"], Net.code, _invited.bind(friend))


func _invited(why: String, friend: Dictionary) -> void:
	if not why.is_empty():
		_sent.erase(friend["id"])
		_say("THE INVITE DIDN'T GO  ·  " + why.to_upper())
		_paint_list(true)
		return
	menu._say_versus("INVITE SENT  ·  " + _name(friend))
	if is_open:  # your room is waiting on the VERSUS page: show it
		close()


## JOIN: into the friend's room on the VERSUS page (out of a room you wait in alone; not out of one a friend is in with
## you, which would leave them standing there). Already in that room: just the VERSUS page.
func _join(invite: Dictionary) -> void:
	if menu._leaving or menu._versus_starting:
		return
	var here_already: bool = menu._in_room() and Net.code == invite["room"]
	if menu._in_room() and menu._friend_in and not here_already:
		_say("LEAVE YOUR ROOM FIRST  ·  %s IS IN IT" % Versus.peer())
		return
	Profile.answer_invite(invite)
	_paint_handle()
	close()
	menu._show_page(2)
	if not here_already:
		menu._open_room(invite["room"], false)


## INVITE A FRIEND BY CODE: the VERSUS page with your room made (its code to copy, CrazyGames' Invite button), or the
## room you're already in.
func _invite_by_code() -> void:
	if menu._leaving or menu._versus_starting:
		return
	close()
	menu._show_page(2)
	if not menu._in_room():
		menu._versus_pressed()


## `card`'s player compared with you, or your own profile when it's you.
func _open_profile(card: Dictionary) -> void:
	_keep_search = true
	close(true)
	menu._open_profile({} if card.get("id", "") == Profile.id else card)


func _find(text: String) -> void:
	_query = text.strip_edges().to_upper()
	_found.clear()
	_status = ""
	if _query.is_empty():
		_paint_list(true)
		return
	_status = LOOKING if not Net.http_server().is_empty() else NO_SERVER
	_paint_list(true)
	if _status == LOOKING:
		Profile.search(_query, _show_found.bind(_query))


func _show_found(found: Variant, asked: String) -> void:
	if asked != _query or not is_inside_tree():
		return
	_found.assign(found if found is Array else [])
	_status = OUT_OF_REACH if found == null else (NOBODY if _found.is_empty() else "")
	_paint_list(true)
	var first := _list.find_child("Found_*", true, false) as Control
	if first != null and is_open:
		first.grab_focus()


## A short line over the add bar, gone after a few seconds.
func _say(words: String) -> void:
	_note.text = words
	_note.modulate.a = 1.0
	var tween := menu._retarget(_note).set_parallel(false)
	tween.tween_interval(3.0)
	tween.tween_property(_note, "modulate:a", 0.0, 0.4)


# --- "here" ---------------------------------------------------------------------------------------------------------

func _first_here() -> void:
	_say_here()


func _say_here() -> void:
	if not is_inside_tree():
		return
	_last_here = Time.get_ticks_msec()
	Profile.here(_heard)
	_timer.start(here_every())  # the next one: soon while you're looking or in a room, slower on an idle dashboard


## Seconds to the next "here" (audit MP-05): Profile.HERE_EVERY while the drawer is open or you're in a VERSUS room,
## else Profile.HERE_IDLE.
func here_every() -> float:
	return Profile.HERE_EVERY if is_open or (menu != null and menu._in_room()) else Profile.HERE_IDLE


func _heard(ok: bool) -> void:
	if not ok or not is_inside_tree():
		return
	_paint_handle()
	var fresh: Array[Dictionary] = []
	for invite: Dictionary in Profile.invites:
		var key := "%s:%s" % [invite["id"], invite["room"]]
		if not _invites_seen.has(key):
			_invites_seen.append(key)
			fresh.append(invite)
	var adds: Array[Dictionary] = []
	for card: Dictionary in Profile.added:
		if not _adds_seen.has(card["id"]):
			_adds_seen.append(card["id"])
			adds.append(card)
	if not fresh.is_empty():  # an invite comes first: it won't wait
		_nudge()
		_show_toast(fresh[0], "INVITES YOU TO VERSUS  ·  OPEN")
	elif not adds.is_empty():
		_nudge()
		_show_toast(adds[0], "ADDED YOU AS A FRIEND  ·  OPEN")
	if is_open:
		_paint_list()
