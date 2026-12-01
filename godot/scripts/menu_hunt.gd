class_name MenuHunt
extends RefCounted
## The dashboard's HUNT page for MainMenu (plans/15): the level to play, your best there, what you've caught, the big
## button, and the five drills where the Long Night has its medals.

const PAGE := "Hunt"
## Off since 1 Dec 2026 (user: its fights belong in the campaign, as the Devil's Agents). The mode itself still works.
static var shown := false
## Each drill tile's one word and icon (its full name heads the drill itself).
const TILES: Array[Array] = [["DUEL", MainMenu.Icon.DEMON], ["ROUTE", MainMenu.Icon.MAZE], ["FAKES", MainMenu.Icon.TARGET],
		["BURN", MainMenu.Icon.STAR], ["FEAR", MainMenu.Icon.CROWN]]
const ICON_SIDE := 48.0
const TICK := 13.0

var m: MainMenu
var level := 1
var play: Button
var _level_tile: Control
var _best_tile: Control


func _init(host: MainMenu) -> void:
	m = host


func build() -> void:
	var page := m._page_holder(PAGE)
	page.visible = false
	level = Hunt.open_level
	var step := MainMenu.QUEST_SIZE.y
	_level_tile = m._race_tile(page, MainMenu.QUEST_TOP, MainMenu.Icon.DEMON, "THE HUNT", "", "")
	if Hunt.open_level > 1:  # a click goes round the levels you've opened, as VERSUS's mode tile does
		m.versus_page._tile_button(_level_tile, "HuntLevel", _next_level)
	_best_tile = m._race_tile(page, MainMenu.QUEST_TOP + step, MainMenu.Icon.TARGET, "YOUR BEST", "", "")
	m._race_tile(page, MainMenu.QUEST_TOP + 2 * step, MainMenu.Icon.CROWN, "DEVILS CAUGHT",
			"%d PERFECT DODGES  ·  %d ESCAPES" % [Hunt.perfects, Hunt.clears], str(Hunt.catches))
	play = m._big_button(page, "HuntPlay", "HUNT", "A NEW MAZE  ·  %d WOUNDS" % Hunt.WOUNDS)
	play.pressed.connect(_play.bind(-1))
	var count := Hunt.DRILLS.size()
	var extent := Vector2((MainMenu.RIGHT_W - MainMenu.CARD_GAP * (count - 1)) / count, MainMenu.CARD_SIZE.y)
	for i in count:
		_drill_tile(page, Rect2(Vector2(i * (extent.x + MainMenu.CARD_GAP), MainMenu.CARD_TOP), extent), i)
	_paint()


func _paint() -> void:
	(_level_tile.get_node("Value") as Label).text = "%d / %d" % [level, Moves.MAX_LEVEL]
	(_level_tile.get_node("Hint") as Label).text = TouchControls.keyless("CLICK TO CHANGE LEVEL") if Hunt.open_level > 1 \
			else "DODGE IT, BURN IT, THEN HUNT IT"
	var best: float = Hunt.best.get(level, 0.0)
	(_best_tile.get_node("Value") as Label).text = Race.format(best) if best > 0.0 else "--:--"
	(_best_tile.get_node("Hint") as Label).text = "LEVEL %d" % level if best > 0.0 else "ESCAPE ONCE TO SET A TIME"


func _next_level() -> void:
	level = level % Hunt.open_level + 1
	_paint()


## One drill: its icon and word, gold with a tick once passed. A tap starts it.
func _drill_tile(parent: Control, rect: Rect2, drill: int) -> void:
	var done := Hunt.passed.has(Hunt.DRILLS[drill]["id"])
	var tile := Button.new()
	tile.name = "Drill_%s" % Hunt.DRILLS[drill]["id"]
	for state: String in ["normal", "pressed"]:
		tile.add_theme_stylebox_override(state, m._panel_style(UiKit.GOLD if done else UiKit.PANEL_BORDER, 2))
	for state: String in ["hover", "focus"]:
		tile.add_theme_stylebox_override(state, m._panel_style(UiKit.BONE, 2))
	parent.add_child(tile)
	m._place(tile, rect.position, rect.size)
	tile.pivot_offset = rect.size * 0.5
	var picture := m._image(tile, m._icon(TILES[drill][1]), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	m._place(picture, Vector2((rect.size.x - ICON_SIDE) * 0.5, 22), Vector2(ICON_SIDE, ICON_SIDE))
	var title := m._label(tile, TILES[drill][0], 16, UiKit.GOLD if done else UiKit.BONE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m._place(title, Vector2(0, 80), Vector2(rect.size.x, 0))
	var number := m._label(tile, str(drill + 1), 14, UiKit.GOLD if done else UiKit.DIM)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m._place(number, Vector2(0, 108), Vector2(rect.size.x, 0))
	if done:
		number.text = ""
		var tick := Line2D.new()
		var at := Vector2(rect.size.x * 0.5, 120.0)
		tick.points = PackedVector2Array([at + Vector2(-TICK, 0), at + Vector2(-TICK * 0.3, TICK * 0.65), at + Vector2(TICK, -TICK * 0.65)])
		tick.width = 4.0
		tick.default_color = UiKit.GOLD
		tile.add_child(tick)
	tile.button_down.connect(m._press.bind(tile, true))
	tile.button_up.connect(m._press.bind(tile, false))
	tile.mouse_entered.connect(tile.grab_focus)
	tile.pressed.connect(_play.bind(drill))


func _play(drill: int) -> void:
	if m._leaving or m.versus_page.guards(_play.bind(drill)):
		return
	RunState.start_hunt(level, drill)
	m._start()
