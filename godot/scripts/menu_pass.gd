class_name MenuPass
extends RefCounted
## The Fear Pass and room cards on the dashboard for MainMenu (plans/16): what they owe you as it opens, the pass's
## plate in the top bar's free end (your level, the way to the next, how many rewards wait), the pass's screen, and
## the notice for a card that came back. Shared state stays on `m`; see ARCHITECTURE.md.

const PLATE := Vector2(186, 46)
const ICON := 26.0
const BAR_H := 4.0
const LEVEL_W := 26.0
const BADGE := 20.0
const GLOW_TIME := 1.1
const NOTICE_AFTER := 1.4
const NOTICE_TIME := 3.2
## Over the lobby's floor: clear of the body's face, the right side's plates and the lobby bar.
const NOTICE_FOOT := 118.0

var m: MainMenu
var plate: Button
var _glow: TextureRect
var _notice: PanelContainer


func _init(host: MainMenu) -> void:
	m = host


## Once a visit, before the pages are built: a card owed back, Monday's cards, a new season, and any mission whose week
## has opened since it was done.
func arrive() -> void:
	RoomCards.settle(Net.code)
	if RoomCards.on:
		var was := RoomCards.week
		RoomCards.refresh(Race.this_week())
		if RoomCards.week != was:
			MetaState.save()
	var season := SeasonPass.season
	SeasonPass.refresh()
	if not SeasonPass.check().is_empty() or SeasonPass.season != season:
		MetaState.save()


## The plate, first in the top bar: it holds the free left end, the pills keep the right.
func build() -> void:
	if not SeasonPass.open() or not Retention.shows("season"):  # with the season, after the first floor (audit U-02)
		return
	plate = Button.new()
	plate.name = "PassPlate"
	plate.flat = true
	plate.tooltip_text = "Your Fear Pass"
	plate.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	plate.custom_minimum_size = PLATE
	plate.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
	plate.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	plate.pivot_offset = PLATE * 0.5
	m._top_bar.add_child(plate)
	m._top_bar.move_child(plate, 0)
	_glow = m._image(plate, m._glow_texture(UiKit.GOLD, 64), TextureRect.STRETCH_SCALE)
	_glow.material = m._additive
	m._place(_glow, Vector2(-16, -14), PLATE + Vector2(32, 28))
	var content := m._holder(plate, "Content")
	plate.pressed.connect(open)
	m._hoverable(plate)
	plate.focus_entered.connect(m._grow.bind(plate, true))
	plate.focus_exited.connect(m._grow.bind(plate, false))
	plate.button_down.connect(m._press.bind(plate, true))
	plate.button_up.connect(m._press.bind(plate, false))
	m._plate(content, m._frame)
	paint()


## The plate as the pass stands now.
func paint() -> void:
	if plate == null:
		return
	plate.visible = SeasonPass.open()
	if not plate.visible:
		return
	var content := plate.get_node("Content") as Control
	for child in content.get_children():
		if not child is NinePatchRect:
			content.remove_child(child)
			child.queue_free()
	var clear := UiKit.safe_rect(PLATE, UiKit.ROW_SAFE)
	m._place(m._image(content, m._icon(MainMenu.Icon.COIN), TextureRect.STRETCH_KEEP_ASPECT_CENTERED),
			Vector2(clear.position.x, clear.get_center().y - ICON * 0.5), Vector2.ONE * ICON)
	var words := Rect2(clear.position.x + ICON + 7.0, clear.position.y, clear.size.x - ICON - LEVEL_W - 13.0, clear.size.y)
	var title := m._fit(m._label(content, "FEAR PASS", 15, UiKit.BONE), words.size.x)
	title.name = "Title"
	UiKit.stack([title], Rect2(words.position, Vector2(words.size.x, words.size.y - BAR_H - 3.0)))
	var into := SeasonPass.into()
	ProfileScreen.bar(m, content, Rect2(words.position.x, words.end.y - BAR_H, words.size.x, BAR_H), into.x, into.y)
	var level := m._label(content, str(SeasonPass.level()), 20, UiKit.GOLD)
	level.name = "Level"
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiKit.stack([level], Rect2(clear.end.x - LEVEL_W, clear.position.y, LEVEL_W, clear.size.y))
	level.size.x = LEVEL_W
	var waiting := SeasonPass.waiting()
	if waiting > 0:
		content.add_child(_badge(waiting))
	_glow.visible = waiting > 0
	_glow.modulate.a = 0.55
	var pulse := m._retarget(_glow)
	pulse.kill()
	if waiting > 0 and not Settings.reduce_motion:
		pulse = m._retarget(_glow).set_parallel(false).set_loops().set_trans(Tween.TRANS_SINE)
		pulse.tween_property(_glow, "modulate:a", 0.9, GLOW_TIME)
		pulse.tween_property(_glow, "modulate:a", 0.35, GLOW_TIME)


## How many rewards wait, in blood over the icon's corner.
func _badge(count: int) -> Panel:
	var badge := Panel.new()
	badge.name = "Waiting"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot := m._panel_style(Color(1.0, 0.7, 0.6), 1, UiKit.BLOOD.darkened(0.15))
	dot.set_corner_radius_all(roundi(BADGE * 0.5))
	badge.add_theme_stylebox_override("panel", dot)
	m._place(badge, Vector2(1, 0), Vector2.ONE * BADGE)
	var words := m._label(badge, str(count), 14, Color.WHITE)
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return badge


## The pass's screen, over the dashboard as the hub screens are.
func open() -> void:
	if m._screen != null or m._leaving or m._versus_starting or not SeasonPass.open():
		return
	RunState.log_event("screen_view", {"screen": "pass"})
	var screen := PassScreen.new()
	screen.menu = m
	screen.name = "FearPass"
	m._screen = screen
	m._screen_row = plate
	m.add_child(screen)
	m.move_child(screen, m._fade.get_index())  # under the fade, should a VERSUS room start meanwhile
	m._fence(screen)
	screen.tree_exited.connect(_closed)
	screen.modulate.a = 0.0
	m._retarget(screen).tween_property(screen, "modulate:a", 1.0, 0.2)
	screen.focus_first()


## Back from it: the dashboard's numbers and looks as they are now.
func _closed() -> void:
	if not m.is_inside_tree() or m._leaving:
		return
	m._shard_count.text = str(MetaState.shards)
	m._paint_profile_card()
	m._paint_versus()
	paint()


## A card that came back, or Monday's cards, said once when the dashboard has settled.
func say_note() -> void:
	if RoomCards.note.is_empty() or not RoomCards.on or Net.server().is_empty():
		return
	var words := RoomCards.note
	RoomCards.note = ""
	m.get_tree().create_timer(NOTICE_AFTER).timeout.connect(func() -> void:
		if m.is_inside_tree() and not m._leaving:
			notice(words))


## A short notice over the lobby's floor, with the room card beside its words.
func notice(words: String) -> void:
	if is_instance_valid(_notice):
		_notice.queue_free()
	_notice = PanelContainer.new()
	_notice.name = "CardNotice"
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look: StyleBox = UiKit.row_style(true)
	if look == null:
		look = m._panel_style(UiKit.GOLD, 1)
	_notice.add_theme_stylebox_override("panel", look)
	m.add_child(_notice)
	m.move_child(_notice, m._fade.get_index())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_notice.add_child(row)
	var picture := m._image(row, PassScreen.card_art(m), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	picture.custom_minimum_size = Vector2(22, 30)
	m._label(row, words, 17, UiKit.BONE).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.reset_size()
	var middle := m._lobby.position.x + m._lobby.size.x * m._lobby.scale.x * 0.5
	_notice.position = Vector2(minf(middle - _notice.size.x * 0.5, m._right.position.x - _notice.size.x - MainMenu.LOBBY_BAR_GAP),
			MainMenu.VIEW.y - NOTICE_FOOT - _notice.size.y * 0.5 + maxf(m.size.y - MainMenu.VIEW.y, 0.0) * 0.5)
	_notice.modulate.a = 0.0
	var shown := _notice
	var tween := shown.create_tween()
	tween.tween_property(shown, "modulate:a", 1.0, 0.2)
	tween.tween_interval(NOTICE_TIME)
	tween.tween_property(shown, "modulate:a", 0.0, 0.3)
	tween.tween_callback(shown.queue_free)


## Hosting with no room card: says how to get one, and that joining is free. True when it stopped the host.
func blocks_host() -> bool:
	if RoomCards.can_host(Net.code):
		return false
	RunState.log_event("room_card", {"why": "none_left", "held": RoomCards.held})
	m.cards.open_need_card(open if SeasonPass.open() else Callable())
	return true


## The level of the next room card on the pass not reached yet (0: none left).
static func next_card_level() -> int:
	if not SeasonPass.open():
		return 0
	var track := SeasonPass.rewards()
	for n in range(SeasonPass.level() + 1, track.size() + 1):
		if track[n - 1]["kind"] == "card":
			return n
	return 0
