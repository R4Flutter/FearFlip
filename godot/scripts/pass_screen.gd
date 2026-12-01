class_name PassScreen
extends Control
## The Fear Pass's screen (plans/16 §8). Left: the reward picked, large, on turning light in its colour, with what it is
## and its one action (COLLECT, EQUIP, or how far off it is). Right: your level and the way to the next, then REWARDS
## (the 40-level road: every reward a card, a rail of levels under them that fills as you climb) or MISSIONS (today's,
## this week's, and each week opened so far). COLLECT ALL takes what waits; looks come up in a reveal. Picking a ready
## card collects it. The keys and pads walk the road; the wheel, a drag or the arrows page it.
## MenuPass.open builds it as a hub screen, so MainMenu closes it (BACK, Esc).

const GROUP := "res://assets/images/pass/"
const CARD_ART := GROUP + "room_card.png"
const EMBLEM_ART := GROUP + "room_card_emblem.png"
const FRAME_ART := "res://assets/images/cards/card_frame.png"
const SHARDS_ART := "res://assets/images/hud/icon_shards.png"
const BACKDROP := "res://assets/images/menu/hub_season.png"
const FULL := Vector2(1280, 720)
const TOP := 84.0
const TALL := 622.0
const LEFT := Vector2(22, 338)  # x and width
const GAP := 10.0
const INNER := Vector2(282, 542)  # the left panel's inside
const PICTURE := Vector2(282, 232)
const ACTION_H := 56.0
const HEAD_H := 78.0
const BADGE := 74.0
const CARD := Vector2(186, 253)
const CARD_GAP := 12.0
const RAIL_H := 42.0
const NODE := 15.0
const PAGE_CARDS := 4
const FACE := Rect2(26, 34, 134, 136)
const SUIT_CROP := Rect2(0.22, 0.055, 0.54, 0.935)  # of a suit's Wardrobe card
const ROW_H := 62.0
const REVEAL_TILE := Vector2(150, 204)
const REVEAL_SMALL := Vector2(112, 152)
const REVEAL_FEW := 6
const REVEAL_WIDTH := 1160.0  # a whole season collected at once still takes two rows
const SCROLL_TIME := 0.4
const FILL_TIME := 0.8
const REVEAL_STAGGER := 0.05
enum Tab { REWARDS, MISSIONS }

var menu: MainMenu
var _tab := Tab.REWARDS
var _pick := 0
var _body: Control
var _left: PanelContainer
var _right: PanelContainer
var _info: Control
var _head: Control
var _tabs: Array[Button] = []
var _content: Control
var _footer: HBoxContainer
var _road: ScrollContainer
var _rail: Rail
var _cards: Array[Button] = []
var _shard_count: Label
var _card_count: Label
var _reveal: Control
var _scroll_tween: Tween
var _back: Button


## The levels under the road's cards: a track from 1 to the last, gold as far as you've climbed, and a ring per level.
class Rail extends Control:
	var level := 1
	var count := 0
	var step := 1.0
	var first := 0.0
	var font: Font
	## How far the gold runs, in levels (1.5 = halfway from level 1 to 2).
	var fill := 1.0:
		set(value):
			fill = value
			queue_redraw()

	func _x(n: float) -> float:
		return first + (n - 1.0) * step

	func _draw() -> void:
		var y := size.y * 0.5
		draw_line(Vector2(_x(1), y), Vector2(_x(count), y), Color(0, 0, 0, 0.75), 8.0)
		draw_line(Vector2(_x(1), y), Vector2(_x(count), y), Color(UiKit.BRASS, 0.28), 4.0)
		if fill > 1.0:
			draw_line(Vector2(_x(1), y), Vector2(_x(minf(fill, count)), y), UiKit.GOLD, 4.0)
		for n in range(1, count + 1):
			var at := Vector2(_x(n), y)
			var reached := n <= floori(fill)
			draw_circle(at, PassScreen.NODE + 1.5, Color(0, 0, 0, 0.8))
			draw_circle(at, PassScreen.NODE, UiKit.GOLD.darkened(0.62) if reached else UiKit.INK)
			draw_arc(at, PassScreen.NODE, 0.0, TAU, 40, UiKit.GOLD if reached else Color(UiKit.BRASS, 0.5), 2.5 if n == level else 1.5, true)
			var words := str(n)
			var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string(font, at + Vector2(-wide * 0.5, 14 * UiKit.CAP * 0.5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
					UiKit.GOLD if reached else UiKit.ASH)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var base := ColorRect.new()
	base.color = UiKit.INK
	base.set_anchors_preset(PRESET_FULL_RECT)
	add_child(base)
	var art := Art.tex(BACKDROP)
	if art != null:
		menu._image(self, art, TextureRect.STRETCH_KEEP_ASPECT_COVERED, true)
	_body = SafeArea.new()
	add_child(_body)
	_back = menu._page_bar(self, "FEAR PASS")
	_back.pressed.connect(menu._close_screen)
	_build_pills()
	_left = _panel("Pick")
	_info = Control.new()
	_info.custom_minimum_size = INNER
	_left.add_child(_info)
	_right = _panel("Pass")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_right.add_child(column)
	_head = Control.new()
	_head.custom_minimum_size.y = HEAD_H
	column.add_child(_head)
	_build_tabs(column)
	_content = Control.new()
	_content.name = "Content"
	_content.clip_contents = true
	_content.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(_content)
	_footer = HBoxContainer.new()
	_footer.custom_minimum_size.y = ACTION_H
	_footer.add_theme_constant_override("separation", 10)
	column.add_child(_footer)
	resized.connect(_layout)
	_layout()
	_pick = _first_ready()
	if _pick == 0:
		_pick = SeasonPass.rewards().size()  # nothing waits: the one everyone is climbing for
	_head.resized.connect(_paint_head)
	_show_tab(Tab.REWARDS)
	_fill_info()


func focus_first() -> void:
	var ready := _first_ready()
	if ready > 0 and ready <= _cards.size():
		_cards[ready - 1].grab_focus()
	else:
		_back.grab_focus()


## Two painted panels: the picked reward at a fixed width, the pass across the rest. A taller screen keeps the 720-high
## design in its middle, as the dashboard does.
func _layout() -> void:
	var drop := maxf(size.y - FULL.y, 0.0) * 0.5
	_left.position = Vector2(LEFT.x, TOP + drop)
	_left.size = Vector2(LEFT.y, TALL)
	var x := LEFT.x + LEFT.y + GAP
	_right.position = Vector2(x, TOP + drop)
	_right.size = Vector2(_body.size.x - x - LEFT.x, TALL)


func _panel(panel_name: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = panel_name
	var style := UiKit.panel_style(0.96, UiKit.PANEL_PAD.x)
	style.content_margin_top = UiKit.PANEL_PAD.y
	style.content_margin_bottom = UiKit.PANEL_PAD.y
	panel.add_theme_stylebox_override("panel", style)
	_body.add_child(panel)
	return panel


## Your room cards beside the shards in the page's bar, both kept up to date as rewards come.
func _build_pills() -> void:
	var shards := find_child("Shards", true, false) as PanelContainer
	_shard_count = shards.find_children("*", "Label", true, false)[0]
	var pill := PanelContainer.new()
	pill.name = "RoomCards"
	pill.tooltip_text = "Room cards: one hosts a VERSUS room"
	pill.add_theme_stylebox_override("panel", shards.get_theme_stylebox("panel"))
	shards.get_parent().add_child(pill)
	shards.get_parent().move_child(pill, shards.get_index())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	pill.add_child(row)
	menu._image(row, card_art(menu), TextureRect.STRETCH_KEEP_ASPECT_CENTERED).custom_minimum_size = Vector2(21, 28)
	_card_count = menu._label(row, str(RoomCards.held), 18, UiKit.BONE)
	_card_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _paint_pills() -> void:
	_shard_count.text = str(MetaState.shards)
	_card_count.text = str(RoomCards.held)


# --- The way up ---------------------------------------------------------------------------------------------------

## Your level on its badge; the season and what's left of it; the bar to the next level; the next look to come.
func _paint_head() -> void:
	_clear(_head)
	var width := _head.size.x
	var theme_now := Season.theme(SeasonPass.season)
	var level := SeasonPass.level()
	var badge := ProfileScreen.disc(BADGE, UiKit.GOLD, 3)
	_head.add_child(badge)
	badge.position = Vector2(0, (HEAD_H - BADGE) * 0.5)
	var number := UiKit.text(badge, str(level), UiKit.Face.UI, 34, UiKit.GOLD)
	number.name = "Level"
	number.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var x := BADGE + 18.0
	var span := width - x
	var left := menu._label(_head, "%s LEFT" % menu._span(Season.seconds_left(SeasonPass.season, Season.now())), 15, UiKit.ASH, menu._caption)
	left.reset_size()
	left.position = Vector2(width - left.size.x, 4)
	var title := menu._fit(menu._label(_head, "SEASON %d  ·  %s" % [SeasonPass.season, theme_now["name"]], 22, theme_now["accent"]),
			span - left.size.x - 16.0)
	title.position = Vector2(x, -2)
	var into := SeasonPass.into()
	ProfileScreen.bar(menu, _head, Rect2(x, 36, span, 11), into.x, into.y)
	var last := level >= SeasonPass.LEVELS
	var counted := HBoxContainer.new()
	counted.add_theme_constant_override("separation", 7)
	_head.add_child(counted)
	counted.position = Vector2(x, 50)
	_ember(counted, 14)
	menu._label(counted, "%d / %d" % [into.x, into.y], 16, UiKit.BONE)
	menu._label(counted, "TO A BONUS ROOM CARD" if last else "TO LEVEL %d" % (level + 1), 14, UiKit.DIM)
	counted.reset_size()
	var next := _next_look()
	if next > 0:
		var ahead := menu._fit(menu._label(_head, "%s  ·  LEVEL %d" % [SeasonPass.describe(SeasonPass.rewards()[next - 1])["name"], next],
				15, UiKit.GOLD), span - counted.size.x - 24.0)
		ahead.reset_size()
		ahead.position = Vector2(width - ahead.size.x, 51)


## The next look not reached yet (0: none).
func _next_look() -> int:
	var track := SeasonPass.rewards()
	for n in range(SeasonPass.level() + 1, track.size() + 1):
		if _is_look(track[n - 1]):
			return n
	return 0


func _first_ready() -> int:
	for n in range(1, SeasonPass.rewards().size() + 1):
		if SeasonPass.ready(n):
			return n
	return 0


# --- Tabs ---------------------------------------------------------------------------------------------------------

func _build_tabs(column: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	for i in Tab.size():
		var button := menu._text_button(row, ["REWARDS", "MISSIONS"][i], 16)
		button.name = "Tab%d" % i
		button.toggle_mode = true
		button.custom_minimum_size.x = 172
		button.add_theme_font_override("font", menu._tracked(menu._body, 2))
		UiKit.chip(button)
		button.pressed.connect(_show_tab.bind(i))
		_tabs.append(button)


func _show_tab(tab: Tab) -> void:
	_tab = tab
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == tab)
		_tabs[i].add_theme_color_override("font_pressed_color", UiKit.GOLD)
		_tabs[i].self_modulate = Color.WHITE if i == tab else Color(0.62, 0.6, 0.62)
		var plate := _tabs[i].get_node_or_null("Plate") as CanvasItem
		if plate != null:
			plate.self_modulate = Color(1.5, 1.25, 0.8) if i == tab else Color(0.62, 0.6, 0.62)
	_clear(_content)
	_cards.clear()
	if tab == Tab.REWARDS:
		_fill_road()
	else:
		_fill_missions()
	_fill_footer()


# --- The road -----------------------------------------------------------------------------------------------------

func _fill_road() -> void:
	var track := SeasonPass.rewards()
	_road = ScrollContainer.new()
	_road.name = "Road"
	_road.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_road.set_anchors_preset(PRESET_FULL_RECT)
	UiKit.scroll_bar(_road)
	_content.add_child(_road)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 2)
	_road.add_child(stack)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(CARD_GAP))
	stack.add_child(row)
	for n in range(1, track.size() + 1):
		_cards.append(_reward_card(row, n, track[n - 1]))
	_rail = Rail.new()
	_rail.mouse_filter = MOUSE_FILTER_IGNORE
	_rail.custom_minimum_size = Vector2(0, RAIL_H)
	_rail.font = menu._body
	_rail.level = SeasonPass.level()
	_rail.count = track.size()
	_rail.step = CARD.x + CARD_GAP
	_rail.first = CARD.x * 0.5
	stack.add_child(_rail)
	var to := float(SeasonPass.level())
	if SeasonPass.level() < track.size():
		to += float(SeasonPass.into().x) / SeasonPass.LEVEL_EMBERS
	if Settings.reduce_motion:
		_rail.fill = to
	else:
		_rail.fill = maxf(1.0, to - 2.0)
		_rail.create_tween().tween_property(_rail, "fill", to, FILL_TIME).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_paint_picks()
	var ready := _first_ready()
	_scroll_to.call_deferred(ready if ready > 0 else SeasonPass.level(), false)


## One level's card: the painted frame, the reward on its colour's light, its name, and what it is or how it stands.
func _reward_card(row: Control, n: int, reward: Dictionary) -> Button:
	var words := SeasonPass.describe(reward)
	var ready := SeasonPass.ready(n)
	var got := SeasonPass.claimed.has(n)
	var card := Button.new()
	card.name = "Level%d" % n
	card.flat = true
	card.custom_minimum_size = CARD
	card.mouse_filter = MOUSE_FILTER_PASS  # a drag that starts on a card still moves the road
	card.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	card.tooltip_text = words["name"]
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	row.add_child(card)
	var content := menu._holder(card, "Content")
	content.pivot_offset = CARD * 0.5
	if ready:
		var glow := menu._image(content, menu._glow_texture(UiKit.GOLD, 64), TextureRect.STRETCH_SCALE)
		glow.material = menu._additive
		menu._place(glow, Vector2(4, 4), CARD - Vector2(8, 8))
		if not Settings.reduce_motion:
			var pulse := glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			pulse.tween_property(glow, "modulate:a", 0.45, 0.9)
			pulse.tween_property(glow, "modulate:a", 1.0, 0.9)
	tile(menu, content, Rect2(Vector2.ZERO, CARD), reward, got)
	var name_label := menu._fit(menu._label(content, _short(reward, words), 16, UiKit.BONE if not got else UiKit.DIM), CARD.x - 46.0)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var state_label := menu._fit(menu._label(content, "COLLECT" if ready else ("COLLECTED" if got else str(words["kind"])), 14,
			UiKit.GOLD if ready else UiKit.ASH, menu._body if ready else menu._caption), CARD.x - 46.0)
	state_label.name = "State"
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.stack([name_label, state_label], Rect2(23, FACE.end.y + 4.0, CARD.x - 46.0, CARD.y - FACE.end.y - 34.0), 8.0)
	for label: Label in [name_label, state_label]:
		label.size.x = CARD.x - 46.0
	if got:
		menu._cleared_seal(content, Rect2(CARD.x - 64, 22, 44, 44))
	elif not ready:
		menu._padlock(content, Rect2(CARD.x - 58, 24, 36, 36))
	card.focus_entered.connect(_select.bind(n, true))
	card.button_down.connect(menu._press.bind(content, true))
	card.button_up.connect(menu._press.bind(content, false))
	card.pressed.connect(_card_pressed.bind(n))
	return card


## A reward's name on its card: a count reads as a count.
func _short(reward: Dictionary, words: Dictionary) -> String:
	return "× %d" % reward["n"] if reward.has("n") else str(words["name"])


func _card_pressed(n: int) -> void:
	if SeasonPass.ready(n):
		_collect(n)
	else:
		_select(n)


## `n`'s reward goes up on the left. `follow`: the road brings its card into view (the keys).
func _select(n: int, follow := false) -> void:
	if follow and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_scroll_to(n, true)
	if n == _pick:
		return
	_pick = n
	_paint_picks()
	_fill_info()


## The picked card stands out: full size, lit; the others a touch back.
func _paint_picks() -> void:
	for i in _cards.size():
		var content := _cards[i].get_node("Content") as Control
		var on := i + 1 == _pick
		var look := Color(1.18, 1.12, 1.05) if on else Color(0.86, 0.84, 0.86)
		if Settings.reduce_motion:
			content.modulate = look
			content.scale = Vector2.ONE if on else Vector2.ONE * 0.96
			continue
		var tween := menu._retarget(content)
		tween.tween_property(content, "modulate", look, MainMenu.FOCUS_TIME)
		tween.tween_property(content, "scale", Vector2.ONE if on else Vector2.ONE * 0.96, MainMenu.FOCUS_TIME)


## Brings level `n` to the middle of the road.
func _scroll_to(n: int, animate: bool) -> void:
	if not is_instance_valid(_road) or n < 1:
		return
	var at := int((n - 1) * (CARD.x + CARD_GAP) + CARD.x * 0.5 - _road.size.x * 0.5)
	_glide(at, animate)


func _page(way: int) -> void:
	_glide(_road.scroll_horizontal + way * int((CARD.x + CARD_GAP) * PAGE_CARDS), true)


func _glide(to: int, animate: bool) -> void:
	if _scroll_tween != null:
		_scroll_tween.kill()
	var most := maxi(int(_road.get_h_scroll_bar().max_value - _road.size.x), 0)
	to = clampi(to, 0, most)
	if not animate or Settings.reduce_motion:
		_road.scroll_horizontal = to
		return
	_scroll_tween = create_tween()
	_scroll_tween.tween_property(_road, "scroll_horizontal", to, SCROLL_TIME).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)


# --- Missions -----------------------------------------------------------------------------------------------------

## Today's and this week's sources of embers, then each week's missions opened so far (newest first: all of them stay
## open to the season's end), and when the next week opens.
func _fill_missions() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Missions"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.set_anchors_preset(PRESET_FULL_RECT)
	UiKit.scroll_bar(scroll)
	_content.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 16)
	scroll.add_child(pad)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	pad.add_child(list)
	Daily.refresh_quests(Daily.today())
	_heading(list, "TODAY", "NEW AT 00:00 UTC")
	_mission(list, "Finish the day's quests.", Daily.quests_done.size(), Daily.QUEST_COUNT, SeasonPass.QUEST_EMBERS, true)
	_mission(list, "Clear floors or play VERSUS rounds.", SeasonPass.plays_today(), SeasonPass.PLAYS_A_DAY, SeasonPass.PLAY_EMBERS, true)
	Weekly.refresh(Race.this_week())
	_heading(list, "THIS WEEK", "NEW IN %s" % menu._span(Weekly.seconds_left()))
	for id in Weekly.ids:
		_mission(list, Weekly.mission(id)["text"], Weekly.progress(id), Weekly.mission(id)["goal"], SeasonPass.WEEKLY_EMBERS)
	var week := SeasonPass.week()
	for n in range(week, 0, -1):
		_heading(list, "PASS WEEK %d" % n, "OPEN ALL SEASON")
		for mission: Dictionary in SeasonPass.MISSIONS[n - 1]:
			var at: int = mission["goal"] if SeasonPass.done.has(mission["id"]) else SeasonPass.progress(mission)
			_mission(list, mission["text"], at, mission["goal"], SeasonPass.MISSION_EMBERS)
	if week < SeasonPass.MISSIONS.size():
		_heading(list, "PASS WEEK %d" % (week + 1), "OPENS IN %s" % menu._span(SeasonPass.opens_in(week + 1)))


func _heading(list: Control, title: String, hint: String) -> void:
	menu._gap(list, 2)
	var row := HBoxContainer.new()
	list.add_child(row)
	var words := menu._label(row, title, 17, UiKit.GOLD, menu._tracked(menu._body, 3))
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	menu._label(row, hint, 14, UiKit.DIM).size_flags_vertical = SIZE_SHRINK_END


## One mission: its words over its bar, how far along, and the embers it pays (`each`: for every one of them).
func _mission(list: Control, text: String, at: int, goal: int, pays: int, each := false) -> void:
	var finished := at >= goal
	var row := PanelContainer.new()
	row.custom_minimum_size.y = ROW_H
	var style := UiKit.entry_style(Color(1.15, 1.05, 0.8) if finished else Color.WHITE)
	if style == null:
		style = menu._panel_style(UiKit.PANEL_BORDER, 1)
	row.add_theme_stylebox_override("panel", style)
	list.add_child(row)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	row.add_child(line)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 1)
	line.add_child(left)
	menu._label(left, text, 17, UiKit.DIM if finished else UiKit.BONE, menu._body)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 5)
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	left.add_child(bar)
	ProfileScreen.bar(menu, bar, Rect2(0, 0, 0, 5), at, goal)
	(bar.get_child(0) as Control).set_anchors_preset(PRESET_FULL_RECT)
	(bar.get_child(0) as Control).set_offsets_preset(PRESET_FULL_RECT)
	var count := menu._label(line, "DONE" if finished else "%d / %d" % [at, goal], 16, UiKit.GOLD if finished else UiKit.ASH)
	count.custom_minimum_size.x = 76
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.size_flags_vertical = SIZE_SHRINK_CENTER
	var pay := HBoxContainer.new()
	pay.custom_minimum_size.x = 96
	pay.alignment = BoxContainer.ALIGNMENT_END
	pay.add_theme_constant_override("separation", 6)
	line.add_child(pay)
	var tint := UiKit.DIM if finished else UiKit.GOLD
	menu._label(pay, "+%d" % pays, 18, tint).size_flags_vertical = SIZE_SHRINK_CENTER
	_ember(pay, 13)
	if each:
		menu._label(pay, "EACH", 14, UiKit.DIM).size_flags_vertical = SIZE_SHRINK_CENTER


## The ember's mark wherever embers are counted.
func _ember(parent: Control, side: int) -> void:
	var mark := menu._image(parent, UiKit.diamond(UiKit.EMBER, side), TextureRect.STRETCH_KEEP_CENTERED)
	mark.custom_minimum_size = Vector2(side, side)
	mark.size_flags_vertical = SIZE_SHRINK_CENTER
	mark.tooltip_text = "Embers"


# --- The foot -----------------------------------------------------------------------------------------------------

## The road's arrows, a line that nothing reached is lost, and COLLECT ALL while anything waits.
func _fill_footer() -> void:
	_clear(_footer)
	if _tab == Tab.REWARDS:
		for way: int in [-1, 1]:
			var arrow := menu._text_button(_footer, "‹" if way < 0 else "›", 26)
			arrow.name = "Earlier" if way < 0 else "Later"
			arrow.tooltip_text = "Earlier levels" if way < 0 else "Later levels"
			arrow.custom_minimum_size.x = 84
			arrow.size_flags_vertical = SIZE_SHRINK_CENTER
			UiKit.chip(arrow)
			arrow.pressed.connect(_page.bind(way))
	var line := menu._label(_footer, "Rewards you reach are kept. Any left when the season ends are collected for you."
			if _tab == Tab.REWARDS else "Missed a week? Its missions stay open until the season ends.", 15, UiKit.ASH, UiKit.face(UiKit.Face.UI_LIGHT))
	line.size_flags_horizontal = SIZE_EXPAND_FILL
	line.size_flags_vertical = SIZE_SHRINK_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var waiting := SeasonPass.waiting()
	if waiting > 0:
		var all := menu._text_button(_footer, "COLLECT ALL  ·  %d" % waiting if waiting > 1 else "COLLECT", 19)
		all.name = "CollectAll"
		all.custom_minimum_size.x = 250
		all.size_flags_vertical = SIZE_SHRINK_CENTER
		UiKit.chip(all, true)
		all.pressed.connect(_collect_all)


# --- The reward picked --------------------------------------------------------------------------------------------

func _fill_info() -> void:
	_clear(_info)
	var track := SeasonPass.rewards()
	if _pick < 1 or _pick > track.size():
		return
	var reward: Dictionary = track[_pick - 1]
	var words := SeasonPass.describe(reward)
	var tint: Color = words["color"]
	var stage := Control.new()
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	stage.clip_contents = true
	_info.add_child(stage)
	menu._place(stage, Vector2.ZERO, PICTURE)
	rays(stage, tint, PICTURE * 0.5, PICTURE.x * 1.3, 0.45)
	var picture := face(menu, stage, Rect2(Vector2(16, 6), PICTURE - Vector2(32, 12)), reward)
	if not Settings.reduce_motion:
		picture.pivot_offset = picture.size * 0.5
		picture.scale = Vector2.ONE * 0.92
		picture.modulate.a = 0.0
		var tween := picture.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(picture, "scale", Vector2.ONE, 0.28)
		tween.tween_property(picture, "modulate:a", 1.0, 0.16)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	_info.add_child(column)
	menu._place(column, Vector2(0, PICTURE.y + 12), Vector2(INNER.x, 0))
	menu._label(column, "LEVEL %d  ·  %s" % [_pick, words["kind"]], 14, tint.lerp(UiKit.BONE, 0.2), menu._tracked(menu._body, 2))
	menu._fit(menu._label(column, String(words["name"]).capitalize(), 34, UiKit.BONE, UiKit.face(UiKit.Face.DISPLAY)), INNER.x)
	UiKit.rule(column, INNER.x)
	var text := menu._label(column, words["text"], 16, UiKit.BONE, UiKit.face(UiKit.Face.UI_LIGHT))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = INNER.x
	var row := VBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 6)
	_info.add_child(row)
	menu._place(row, Vector2(0, INNER.y - 2 * ACTION_H - 6), Vector2(INNER.x, 2 * ACTION_H + 6))
	_actions(row, reward)


## What you can do with the picked reward, its main action last.
func _actions(row: Control, reward: Dictionary) -> void:
	var is_suit: bool = reward["kind"] == "item" and Unlocks.item(reward["id"])["kind"] == "outfit"
	if is_suit and not menu._room_on:  # tried on in the Wardrobe, owned or not
		_action(row, "TryOn", "SEE IT ON YOU", false, menu._open_wardrobe.bind("outfit", reward["id"]))
	if SeasonPass.ready(_pick):
		_action(row, "Collect", "COLLECT", true, _collect.bind(_pick))
	elif not SeasonPass.claimed.has(_pick):
		var to_go := (_pick - 1) * SeasonPass.LEVEL_EMBERS - SeasonPass.embers
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.custom_minimum_size.y = ACTION_H
		line.add_theme_constant_override("separation", 8)
		row.add_child(line)
		menu._label(line, str(to_go), 22, UiKit.GOLD).size_flags_vertical = SIZE_SHRINK_CENTER
		_ember(line, 14)
		menu._label(line, "TO GO", 15, UiKit.DIM).size_flags_vertical = SIZE_SHRINK_CENTER
	elif not _is_look(reward):
		_action(row, "Got", "COLLECTED", false, Callable())
	elif _worn(reward):
		_action(row, "Worn", "EQUIPPED", false, Callable())
	else:
		_action(row, "Equip", "EQUIP", true, func() -> void:
			_wear(reward)
			_fill_info()
			(_info.find_child("Worn", true, false) as Button).grab_focus())


## A chip across the panel. With no `action` it's a state to read, in gold.
func _action(row: Control, id: String, words: String, primary: bool, action: Callable) -> void:
	var button := menu._text_button(row, words, 18)
	button.name = id
	button.add_theme_font_override("font", menu._tracked(menu._body, 2))
	UiKit.chip(button, primary)
	if action.is_valid():
		button.pressed.connect(action)
	else:
		button.disabled = true
		button.add_theme_color_override("font_disabled_color", UiKit.GOLD)


static func _is_look(reward: Dictionary) -> bool:
	return reward["kind"] == "item" or reward["kind"] == "style"


static func _worn(reward: Dictionary) -> bool:
	if reward["kind"] == "item":
		return MetaState.wearing(Unlocks.item(reward["id"])["kind"]) == reward["id"]
	return reward["kind"] == "style" and Profile.wearing(reward["style"])["id"] == reward["id"]


func _wear(reward: Dictionary) -> void:
	if reward["kind"] == "style":
		Profile.wear(reward["style"], reward["id"])
	elif MetaState.equip(reward["id"]):
		menu._lobby.wear_hero()


# --- Collecting ---------------------------------------------------------------------------------------------------

func _collect(n: int) -> void:
	var reward := SeasonPass.claim(n)
	if reward.is_empty():
		return
	_pick = n
	var got: Array[Dictionary] = [reward]
	_collected(got)


func _collect_all() -> void:
	var got := SeasonPass.claim_all()
	if not got.is_empty():
		_collected(got)


## The road, the foot and the counts as they are now. One or more looks, or a whole haul, open the reveal; a single
## count (shards, a room card) punches on its card instead, so collecting one by one stays quick.
func _collected(got: Array[Dictionary]) -> void:
	WardrobeScreen.play_claim(self)
	_paint_pills()
	var keep := _road.scroll_horizontal if _tab == Tab.REWARDS and is_instance_valid(_road) else 0
	_show_tab(Tab.REWARDS)
	_put_back.call_deferred(keep)
	_fill_info()
	if got.size() > 1 or _is_look(got[0]):
		_open_reveal(got)
		return
	if _pick >= 1 and _pick <= _cards.size():
		var card := _cards[_pick - 1]
		card.grab_focus()
		if not Settings.reduce_motion:
			var content := card.get_node("Content") as Control
			var punch := menu._retarget(content).set_parallel(false).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			punch.tween_property(content, "scale", Vector2.ONE * 1.06, 0.08)
			punch.tween_property(content, "scale", Vector2.ONE, 0.3)


func _put_back(scroll: int) -> void:
	if is_instance_valid(_road):
		_glide(scroll, false)


## Everything just collected, counts added up, popping in over turning light. The best look can go straight on.
func _open_reveal(got: Array[Dictionary]) -> void:
	var tiles := _tally(got)
	var best := _best_look(got)
	var tint: Color = SeasonPass.describe(best)["color"] if not best.is_empty() else UiKit.GOLD
	_reveal = Control.new()
	_reveal.name = "Reveal"
	_reveal.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_reveal)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.005, 0.01, 0.95)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	_reveal.add_child(dim)
	rays(_reveal, tint, size * 0.5, maxf(size.x, size.y) * 1.05, 0.4)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(PRESET_FULL_RECT)
	_reveal.add_child(centre)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	centre.add_child(column)
	var single := tiles.size() == 1 and not best.is_empty()
	var title := UiKit.text(column, String(SeasonPass.describe(best)["name"]).capitalize() if single else "Collected",
			UiKit.Face.DISPLAY, UiKit.TYPE_HERO, UiKit.BONE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 16)
	flow.add_theme_constant_override("v_separation", 10)
	column.add_child(flow)
	var extent := REVEAL_TILE * (1.5 if single else 1.0) if tiles.size() <= REVEAL_FEW else REVEAL_SMALL
	flow.custom_minimum_size.x = minf(tiles.size() * (extent.x + 16.0), REVEAL_WIDTH)
	for i in tiles.size():
		_reveal_tile(flow, tiles[i], extent, i, single)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	column.add_child(buttons)
	var go := menu._text_button(buttons, "CONTINUE", 20)
	go.name = "Continue"
	go.custom_minimum_size.x = 240
	UiKit.chip(go, best.is_empty() or _worn(best))
	go.pressed.connect(_close_reveal)
	if not best.is_empty() and not _worn(best):
		var wear := menu._text_button(buttons, "EQUIP" if single else "EQUIP %s" % SeasonPass.describe(best)["name"], 20)
		wear.name = "Wear"
		wear.custom_minimum_size.x = 240
		UiKit.chip(wear, true)
		wear.pressed.connect(func() -> void:
			_wear(best)
			_fill_info()
			_close_reveal())
	menu._fence(_reveal)
	_reveal.modulate.a = 0.0
	_reveal.create_tween().tween_property(_reveal, "modulate:a", 1.0, 0.18)
	go.grab_focus()


func _reveal_tile(flow: Control, reward: Dictionary, extent: Vector2, index: int, single: bool) -> void:
	var words := SeasonPass.describe(reward)
	var holder := Control.new()
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = extent + Vector2(0, 0 if single else 26)
	flow.add_child(holder)
	var content := Control.new()
	content.mouse_filter = MOUSE_FILTER_IGNORE
	holder.add_child(content)
	menu._place(content, Vector2.ZERO, extent)
	content.pivot_offset = extent * 0.5
	tile(menu, content, Rect2(Vector2.ZERO, extent), reward, false)
	if not single:
		var label := menu._fit(menu._label(holder, _short(reward, words), 16, UiKit.GOLD if reward.has("n") else UiKit.BONE), extent.x + 12.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		menu._place(label, Vector2(-6, extent.y), Vector2(extent.x + 12.0, 24))
	if Settings.reduce_motion:
		return
	content.scale = Vector2.ONE * 0.6
	holder.modulate.a = 0.0
	var tween := holder.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(content, "scale", Vector2.ONE, 0.36).set_delay(0.12 + index * REVEAL_STAGGER)
	tween.tween_property(holder, "modulate:a", 1.0, 0.12).set_delay(0.12 + index * REVEAL_STAGGER)


func _close_reveal() -> void:
	if not is_instance_valid(_reveal) or _reveal.is_queued_for_deletion():
		return
	_reveal.queue_free()
	_reveal = null
	menu._fence(self)
	if _pick >= 1 and _pick <= _cards.size():
		_cards[_pick - 1].grab_focus()
	else:
		_back.grab_focus()


## What was collected with its counts added up: the best look first, then shards, room cards and the other looks.
static func _tally(got: Array[Dictionary]) -> Array[Dictionary]:
	var tiles: Array[Dictionary] = []
	var best := _best_look(got)
	if not best.is_empty():
		tiles.append(best)
	for kind: String in ["shards", "card"]:
		var total := 0
		for reward in got:
			total += int(reward["n"]) if reward["kind"] == kind else 0
		if total > 0:
			tiles.append({"kind": kind, "n": total})
	for reward in got:
		if _is_look(reward) and reward != best:
			tiles.append(reward)
	return tiles


## The look worth putting on now: a suit first, then the highest level's.
static func _best_look(got: Array[Dictionary]) -> Dictionary:
	var best := {}
	for reward in got:
		if _is_look(reward):
			if reward["kind"] == "item" and Unlocks.item(reward["id"])["kind"] == "outfit":
				return reward
			best = reward
	return best


func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_reveal):
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_close_reveal()
		get_viewport().set_input_as_handled()


# --- Pictures (shared with the dashboard and the out-of-cards notice) ---------------------------------------------

## The room card's picture, or a stand-in icon until it's there.
static func card_art(ui: MainMenu) -> Texture2D:
	var art := Art.tex(CARD_ART)
	return art if art != null else ui._icon(MainMenu.Icon.MAIL)


## Slow light turning behind `at` in `tint` (GiftCard's).
static func rays(parent: Control, tint: Color, at: Vector2, extent: float, strength: float) -> void:
	var light := ColorRect.new()
	light.mouse_filter = MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = Shader.new()
	look.shader.code = GiftCard.RAYS_SHADER
	look.set_shader_parameter("tint", tint.lerp(UiKit.GOLD, 0.3))
	look.set_shader_parameter("strength", strength)
	look.set_shader_parameter("spin", 0.0 if Settings.reduce_motion else 0.06)
	light.material = look
	parent.add_child(light)
	light.size = Vector2.ONE * extent
	light.position = at - Vector2.ONE * extent * 0.5


## A reward in the painted card frame, over light in its colour; dimmed once collected. Off the road, a room card is its
## own whole card; on it, its key and lock leave the foot free for words.
static func tile(ui: MainMenu, parent: Control, rect: Rect2, reward: Dictionary, got: bool) -> void:
	var k := rect.size / CARD
	var emblem := Art.tex(EMBLEM_ART)
	if reward["kind"] == "card" and (rect.size != CARD or emblem == null):
		ui._place(ui._image(parent, card_art(ui), TextureRect.STRETCH_KEEP_ASPECT_CENTERED), rect.position, rect.size)
		return
	var frame := ui._image(parent, Art.tex(FRAME_ART), TextureRect.STRETCH_SCALE)
	ui._place(frame, rect.position, rect.size)
	var tint: Color = SeasonPass.describe(reward)["color"]
	var spot := Rect2(rect.position + FACE.position * k, FACE.size * k)
	if rect.size != CARD:  # no words on it: the picture takes the card
		spot = Rect2(rect.position + Vector2(20, 28) * k, (CARD - Vector2(40, 58)) * k)
	var light := ui._image(parent, ui._glow_texture(Color(tint, 0.6 if _is_look(reward) else 0.35), 64), TextureRect.STRETCH_SCALE)
	ui._place(light, spot.position, spot.size)
	var picture: Control
	if reward["kind"] == "card":
		picture = ui._image(parent, emblem, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		ui._place(picture, spot.position, spot.size)
	else:
		picture = face(ui, parent, spot, reward)
	if got:
		picture.modulate = Color(0.5, 0.5, 0.54)


## A reward's picture alone, fitted to `rect`.
static func face(ui: MainMenu, parent: Control, rect: Rect2, reward: Dictionary) -> Control:
	var holder := Control.new()
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	ui._place(holder, rect.position, rect.size)
	var whole := Rect2(Vector2.ZERO, rect.size)
	match reward["kind"]:
		"shards":
			_fitted(ui, holder, Art.tex(SHARDS_ART), MainMenu.Icon.GEM, whole.grow(-rect.size.x * 0.06))
		"card":
			_fitted(ui, holder, card_art(ui), MainMenu.Icon.MAIL, whole)
		"item":
			var item := Unlocks.item(reward["id"])
			if item["kind"] == "outfit":
				var portrait := Art.tex(item["card"])
				if portrait != null:  # the Wardrobe's render has room round the body; here the body fills the place
					var body := AtlasTexture.new()
					body.atlas = portrait
					body.region = Rect2(SUIT_CROP.position * portrait.get_size(), SUIT_CROP.size * portrait.get_size())
					portrait = body
				_fitted(ui, holder, portrait, MainMenu.Icon.HELMET, whole)
			else:
				_window(ui, holder, CardChoice.art(reward["id"]), item["color"], whole)
		"style":
			if reward["style"] == "frame":
				var side := minf(rect.size.x, rect.size.y)
				ProfileScreen.framed_avatar(ui, holder, (rect.size - Vector2.ONE * side) * 0.5, side,
						Profile.wearing("avatar")["id"], reward["id"])
			else:
				_title(ui, holder, Profile.find("title", reward["id"])["name"], whole)
	return holder


static func _fitted(ui: MainMenu, parent: Control, art: Texture2D, stand_in: MainMenu.Icon, rect: Rect2) -> void:
	var picture := ui._image(parent, art if art != null else ui._icon(stand_in), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	ui._place(picture, rect.position, rect.size)


## A wide painting cropped square, edged in its look's colour.
static func _window(ui: MainMenu, parent: Control, art: Texture2D, tint: Color, rect: Rect2) -> void:
	var side := minf(rect.size.x, rect.size.y)
	var at := rect.position + (rect.size - Vector2.ONE * side) * 0.5
	if art == null:
		ui._place(ui._image(parent, ui._glow_texture(tint, 128), TextureRect.STRETCH_SCALE), at, Vector2.ONE * side)
		return
	ui._place(ui._image(parent, art, TextureRect.STRETCH_KEEP_ASPECT_COVERED), at, Vector2.ONE * side)
	var edge := Panel.new()
	edge.mouse_filter = MOUSE_FILTER_IGNORE
	edge.add_theme_stylebox_override("panel", ui._panel_style(Color(tint, 0.75), 2, Color.TRANSPARENT))
	parent.add_child(edge)
	ui._place(edge, at, Vector2.ONE * side)


## A title as it's worn: its words in the gothic face, under a crown.
static func _title(ui: MainMenu, parent: Control, words: String, rect: Rect2) -> void:
	var crown := minf(rect.size.y * 0.36, 92.0)
	ui._place(ui._image(parent, ui._icon(MainMenu.Icon.CROWN), TextureRect.STRETCH_KEEP_ASPECT_CENTERED),
			Vector2(rect.position.x + (rect.size.x - crown) * 0.5, rect.position.y + rect.size.y * 0.08), Vector2.ONE * crown)
	var font_size := clampi(roundi(rect.size.x * 0.17), 18, 42)
	var lines := words.capitalize()
	if lines.length() > 10 and lines.contains(" "):
		var at := lines.rfind(" ")
		lines = lines.left(at) + "\n" + lines.substr(at + 1)
	var label := ui._fit(UiKit.text(parent, lines, UiKit.Face.DISPLAY, font_size, UiKit.GOLD), rect.size.x)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("line_spacing", -roundi(font_size * 0.35))
	ui._place(label, rect.position + Vector2(0, rect.size.y * 0.44), Vector2(rect.size.x, rect.size.y * 0.54))


static func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
