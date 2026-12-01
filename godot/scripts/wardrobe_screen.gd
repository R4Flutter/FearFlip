class_name WardrobeScreen
extends SafeArea  # its panels hug the edges: clear of a phone's notch
## The Wardrobe (user, 22 Nov 2026: "a room for changing character, change outfit, available outfits"): the dashboard
## steps aside as it does for the profile and your body stands in the middle, wearing whatever card you pick (tried on:
## LobbyStage.wear_hero) until you EQUIP it; BACK puts back what you wear. Left: the card picked, as BGMI shows it (its
## rarity, name, where it comes from, its words, what comes with it, and EQUIP, CLAIM for a season gift waiting, or
## how to get it). Right: CHARACTER | OUTFIT, and every one of that kind as a card (its portrait on its rarity's glow,
## WORN / GIFT / a padlock). A drag on the body turns it. MainMenu._open_wardrobe builds it and lends it its helpers.

const TABS: Array[Array] = [["hero", "CHARACTER"], ["outfit", "OUTFIT"]]
## Both panels' rects, as the profile's: content starts UiKit.PANEL_PAD in, clear of the iron frame (_plate).
const INFO := Rect2(12, 80, 336, 620)
const SIDE := Rect2(764, 80, 504, 620)
const INFO_INNER := Vector2(280, 540)
const TABS_H := 34.0
const GRID := Rect2(0, 72, 448, 468)
const CARD := Vector2(138, 190)  # three and the scroll bar across GRID
const GAP := 9.0
const NAME_H := 40.0
const ACTION_H := 54.0
## A card's rarity glow, from its foot up (share of its height), and its strength.
const GLOW_RISE := 0.75
const GLOW_ALPHA := 0.55
const LOCKED := Color(0.55, 0.55, 0.6, 0.75)
const CLAIM_SFX := "res://assets/audio/sfx_gift_claim.mp3"
const CLAIM_SFX_STAND_IN := "res://assets/audio/sfx_sigil.mp3"

var menu: MainMenu
var _kind := "outfit"
var _pick := ""
var _tabs: Array[Button] = []
var _info: Control
var _grid: GridContainer
var _count: Label


## Opens on `kind`'s tab with `pick` picked (none: what you wear).
func open_on(kind: String, pick := "") -> void:
	_kind = kind
	_pick = pick if not pick.is_empty() else MetaState.wearing(kind)


func _ready() -> void:
	super()
	menu._page_bar(self, "WARDROBE", false).pressed.connect(menu._close_screen)
	_info = _plate(INFO)
	var wide := maxf(size.x - MainMenu.VIEW.x, 0.0)  # the grid keeps to the right edge on a 20:9 phone
	var side := _plate(Rect2(SIDE.position + Vector2(wide, 0.0), SIDE.size))
	_build_tabs(side)
	_count = menu._label(side, "", 12, UiKit.DIM)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu._place(_count, Vector2(0, TABS_H + 10), Vector2(GRID.size.x, 0))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	UiKit.scroll_bar(scroll)
	side.add_child(scroll)
	menu._place(scroll, GRID.position, GRID.size)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", int(GAP))
	_grid.add_theme_constant_override("v_separation", int(GAP))
	scroll.add_child(_grid)
	var hint := menu._label(self, "DRAG TO TURN", 14, Color(UiKit.BONE, 0.72), menu._tracked(menu._body, 3))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(hint, Vector2(INFO.end.x, MainMenu.VIEW.y - 44), Vector2(SIDE.position.x + wide - INFO.end.x, 0))
	if _pick.is_empty():
		_pick = MetaState.wearing(_kind)
	_refresh()


func focus_first() -> void:
	var card := _grid.get_node_or_null(_pick) as Button
	(card if card != null else _tabs[0]).grab_focus()


func _refresh() -> void:
	_paint_tabs()
	_fill_grid()
	_fill_info()
	_try_on()


func _select_tab(i: int) -> void:
	_kind = TABS[i][0]
	_pick = MetaState.wearing(_kind)
	_refresh()
	focus_first()


func _select(id: String) -> void:
	if id == _pick:
		menu._lobby.show_off()  # picked again: its halo and keys rise once more
		return
	_pick = id
	_paint_cards()
	_fill_info()
	_try_on()


## The body shows the outfit picked (a hero picked shows in the outfit worn).
func _try_on() -> void:
	menu._lobby.wear_hero(_pick if _kind == "outfit" else "")


# --- The tabs and the cards ---------------------------------------------------------------------------------------

func _build_tabs(side: Control) -> void:
	var bar := PanelContainer.new()
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color(0, 0, 0, 0.35)
	strip.border_color = Color(UiKit.BRASS, 0.3)
	strip.border_width_bottom = 1
	strip.set_content_margin_all(2)
	bar.add_theme_stylebox_override("panel", strip)
	side.add_child(bar)
	menu._place(bar, Vector2.ZERO, Vector2(GRID.size.x, TABS_H))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	bar.add_child(row)
	for i in TABS.size():
		var tab := Button.new()
		tab.name = String(TABS[i][1]).capitalize() + "Tab"
		tab.text = TABS[i][1]
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_override("font", menu._tracked(menu._body, 2))
		tab.add_theme_font_size_override("font_size", 14)
		tab.pressed.connect(_select_tab.bind(i))
		row.add_child(tab)
		menu._hoverable(tab)
		_tabs.append(tab)


## The open tab gold and underlined, as the profile's are.
func _paint_tabs() -> void:
	for i in _tabs.size():
		var on: bool = TABS[i][0] == _kind
		var line := StyleBoxFlat.new()
		line.bg_color = Color(UiKit.GOLD, 0.12) if on else Color.TRANSPARENT
		line.border_color = UiKit.GOLD
		line.border_width_bottom = 2 if on else 0
		var hover := line.duplicate() as StyleBoxFlat
		if not on:
			hover.bg_color = Color(UiKit.BONE, 0.07)
		for state: String in ["normal", "pressed"]:
			_tabs[i].add_theme_stylebox_override(state, line)
		_tabs[i].add_theme_stylebox_override("hover", hover)
		for color: String in ["font_color", "font_pressed_color"]:
			_tabs[i].add_theme_color_override(color, UiKit.GOLD if on else UiKit.DIM)
		for color: String in ["font_hover_color", "font_focus_color"]:
			_tabs[i].add_theme_color_override(color, UiKit.GOLD if on else UiKit.BONE)


func _fill_grid() -> void:
	_clear(_grid)
	var rows := _rows()
	var owned := rows.filter(func(entry: Dictionary) -> bool: return MetaState.owns(entry["id"])).size()
	_count.text = "%d / %d OWNED" % [owned, rows.size()]
	for entry: Dictionary in rows:
		_card(entry)
	_paint_cards()


## This tab's rows: a gift or a Fear Pass look shows once its season has opened.
func _rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for entry: Dictionary in Unlocks.of_kind(_kind):
		if Season.current() >= int(entry.get("gift", entry.get("pass", 0))) or MetaState.owns(entry["id"]):
			rows.append(entry)
	return rows


## One card: its portrait on its rarity's glow, its name on a dark band edged in that colour, and a corner tag.
func _card(entry: Dictionary) -> void:
	var id: String = entry["id"]
	var tint := rarity_color(entry)
	var owned := MetaState.owns(id)
	var card := Button.new()
	card.name = id
	card.custom_minimum_size = CARD
	card.clip_contents = true
	card.tooltip_text = entry["name"]
	card.pressed.connect(_select.bind(id))
	_grid.add_child(card)
	menu._hoverable(card)
	var glow := menu._gradient(Color(tint, GLOW_ALPHA), Color(tint, 0.0), Vector2(0.5, 1.0 - GLOW_RISE))
	glow.fill_from = Vector2(0.5, 1.0)
	menu._image(card, glow, TextureRect.STRETCH_SCALE, true)
	var portrait := Art.tex(entry.get("card", ""))
	var face := menu._image(card, portrait if portrait != null else menu._icon(MainMenu.Icon.HELMET),
			TextureRect.STRETCH_KEEP_ASPECT_COVERED if portrait != null else TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	menu._place(face, Vector2(0, 4), Vector2(CARD.x, CARD.y - NAME_H - 2))
	if not owned:
		face.modulate = LOCKED
	var band := ColorRect.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.color = Color(0.02, 0.01, 0.02, 0.88)
	card.add_child(band)
	menu._place(band, Vector2(0, CARD.y - NAME_H), Vector2(CARD.x, NAME_H))
	var stripe := ColorRect.new()
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stripe.color = tint
	card.add_child(stripe)
	menu._place(stripe, Vector2(0, CARD.y - NAME_H - 2), Vector2(CARD.x, 2))
	var title := menu._fit(menu._label(card, entry["name"], 14, UiKit.BONE if owned else UiKit.DIM), CARD.x - 16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(title, Vector2(0, CARD.y - NAME_H + 3), Vector2(CARD.x, 0))
	var grade := menu._label(card, String(entry.get("rarity", "COMMON")), 10, tint, menu._tracked(menu._body, 2))
	grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(grade, Vector2(0, CARD.y - NAME_H + 22), Vector2(CARD.x, 0))
	var tag := _tag(entry)
	if not tag.is_empty():
		var corner := _pill(card, tag[0], tag[1])
		corner.position = Vector2(6, 6)
	if not owned and not _claimable(id):
		menu._padlock(card, Rect2(CARD.x - 38, 4, 34, 34))


## The corner tag: [words, colour], or [] for none.
func _tag(entry: Dictionary) -> Array:
	var id: String = entry["id"]
	if MetaState.wearing(_kind) == id:
		return ["WORN", UiKit.GOLD]
	if _claimable(id):
		return ["GIFT", UiKit.BLOOD]
	return []


## The picked card gold-edged, the rest edged in their rarity's colour, dimly.
func _paint_cards() -> void:
	for card: Button in _grid.get_children():
		var entry := Unlocks.item(String(card.name))
		var on := String(card.name) == _pick
		var edge := UiKit.GOLD if on else Color(rarity_color(entry), 0.45)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.03, 0.02, 0.035, 0.95)
		style.border_color = edge
		style.set_border_width_all(2 if on else 1)
		style.set_corner_radius_all(3)
		if on:
			style.shadow_color = Color(UiKit.GOLD, 0.35)
			style.shadow_size = 8
		var hover := style.duplicate() as StyleBoxFlat
		hover.border_color = UiKit.GOLD if on else Color(UiKit.BONE, 0.7)
		for state: String in ["normal", "pressed", "disabled"]:
			card.add_theme_stylebox_override(state, style)
		card.add_theme_stylebox_override("hover", hover)
		card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


# --- The card picked ----------------------------------------------------------------------------------------------

func _fill_info() -> void:
	_clear(_info)
	var entry := Unlocks.item(_pick)
	if entry.is_empty():
		return
	var tint := rarity_color(entry)
	var width := INFO_INNER.x
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_info.add_child(column)
	menu._place(column, Vector2.ZERO, Vector2(width, 0))
	var grade := "%s %s" % [entry.get("rarity", "COMMON"), "OUTFIT" if _kind == "outfit" else "CHARACTER"]
	var pill := _pill(column, grade, tint, 12)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var title := menu._fit(menu._label(column, entry["name"], 34, tint.lerp(UiKit.BONE, 0.35)), width)
	title.add_theme_constant_override("outline_size", 6)
	menu._label(column, _source(entry), 13, UiKit.BRASS.lightened(0.25), menu._tracked(menu._body, 2))
	UiKit.rule(column, width)
	var words := menu._label(column, entry["text"], 15, UiKit.BONE, menu._body)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = width
	var parts: Array = entry.get("includes", [])
	if not parts.is_empty():
		menu._gap(column, 4)
		menu._label(column, "INCLUDES", 12, UiKit.DIM, menu._tracked(menu._body, 3))
		for part: String in parts:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 10)
			column.add_child(line)
			var dot := menu._image(line, UiKit.diamond(tint, 10), TextureRect.STRETCH_KEEP_CENTERED)
			dot.custom_minimum_size = Vector2(10, 18)
			menu._label(line, part, 14, UiKit.BONE)
	var action := _action_button()
	menu._place(action, Vector2(0, INFO_INNER.y - ACTION_H), Vector2(width, ACTION_H))


## Where it comes from, in a few words.
func _source(entry: Dictionary) -> String:
	if entry.has("gift"):
		return "SEASON %d GIFT" % entry["gift"]
	if entry.has("pass"):
		return "SEASON %d PASS  ·  LEVEL %d" % [entry["pass"], entry["pass_level"]]
	if entry["cost"] == 0:
		return "YOURS FROM THE START"
	return "THE ALTAR  ·  %d SHARDS" % entry["cost"]


## EQUIP, EQUIPPED, CLAIM GIFT, or what it takes.
func _action_button() -> Button:
	var id := _pick
	var item := Unlocks.item(id)
	var button := menu._text_button(_info, "", 20)
	button.name = "Action"
	button.add_theme_font_override("font", menu._tracked(menu._body, 3))
	UiKit.chip(button, _claimable(id) or (MetaState.owns(id) and MetaState.wearing(_kind) != id))
	if _claimable(id):
		button.text = "CLAIM GIFT"
		button.pressed.connect(_claim.bind(id))
	elif not MetaState.owns(id):
		button.text = "SEASON %d GIFT" % item["gift"] if item.has("gift") else "AT THE ALTAR"
		button.disabled = true
		if Season.current() <= int(item.get("pass", -1)):
			button.text = "PASS LEVEL %d" % item["pass_level"]
		elif _kind == "outfit" and item["cost"] > 0:  # the Altar lists no outfits: a past season's suit is bought here
			button.text = "BUY  ·  %d" % item["cost"]
			button.disabled = not MetaState.can_buy(id)
			button.pressed.connect(_buy.bind(id))
	elif MetaState.wearing(_kind) == id:
		button.text = "EQUIPPED"
		button.disabled = true
		button.add_theme_color_override("font_disabled_color", UiKit.GOLD)  # worn: a state to read, not a dead button
	else:
		button.text = "EQUIP"
		button.pressed.connect(_equip.bind(id))
	return button


func _claimable(id: String) -> bool:
	return MetaState.gift_waiting() == id


func _equip(id: String) -> void:
	if not MetaState.equip(id):
		return
	menu._lobby.wear_hero()
	menu._lobby.show_off()
	_refresh()
	var action := _info.get_node_or_null("Action") as Button
	if action != null:
		action.grab_focus()
	_flash(UiKit.GOLD, 0.25)


func _buy(id: String) -> void:
	if not MetaState.buy(id):
		return
	menu._shard_count.text = str(MetaState.shards)
	play_claim(self)
	_flash(rarity_color(Unlocks.item(id)), 0.5)
	_refresh()
	var action := _info.get_node_or_null("Action") as Button
	if action != null:
		action.grab_focus()


func _claim(id: String) -> void:
	if not MetaState.claim_gift(id):
		return
	menu._gift_claimed()
	play_claim(self)
	_flash(rarity_color(Unlocks.item(id)), 0.5)
	_refresh()
	var action := _info.get_node_or_null("Action") as Button
	if action != null:
		action.grab_focus()


## A colour wash over the whole screen, fading out over `time` s.
func _flash(color: Color, time: float) -> void:
	var wash := ColorRect.new()
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.color = Color(color, 0.35)
	wash.material = menu._additive
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(wash)
	var fade := wash.create_tween()
	fade.tween_property(wash, "color:a", 0.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_callback(wash.queue_free)


# --- Shared -------------------------------------------------------------------------------------------------------

## A row's rarity colour (COMMON when it names none).
static func rarity_color(entry: Dictionary) -> Color:
	return Unlocks.RARITY.get(entry.get("rarity", "COMMON"), Unlocks.RARITY["COMMON"])


## The claim chime: sfx_gift_claim.mp3 once it exists, the key pickup's until then.
static func play_claim(parent: Node) -> void:
	var path := CLAIM_SFX if ResourceLoader.exists(CLAIM_SFX) else CLAIM_SFX_STAND_IN
	if not ResourceLoader.exists(path):
		return
	var chime := AudioStreamPlayer.new()
	chime.stream = load(path)
	chime.bus = Settings.SFX_BUS
	parent.add_child(chime)
	chime.play()
	chime.finished.connect(chime.queue_free)


## Small words on a tinted plate edged in `tint`.
func _pill(parent: Control, words: String, tint: Color, font_size := 10) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(tint.darkened(0.6), 0.85)
	style.border_color = tint
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	pill.add_theme_stylebox_override("panel", style)
	parent.add_child(pill)
	menu._label(pill, words, font_size, tint.lightened(0.35), menu._tracked(menu._body, 2))
	return pill


func _plate(rect: Rect2) -> Control:
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UiKit.panel_style(0.94))  # the painted horned panel (29 Nov 2026)
	add_child(plate)
	menu._place(plate, rect.position, rect.size)
	if not UiKit.painted():
		UiKit.corners(self, plate)
	var contents := menu._holder(plate, "Contents")
	contents.offset_left = UiKit.PANEL_PAD.x
	contents.offset_top = UiKit.PANEL_PAD.y
	contents.offset_right = -UiKit.PANEL_PAD.x
	contents.offset_bottom = -UiKit.PANEL_PAD.y
	return contents


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
