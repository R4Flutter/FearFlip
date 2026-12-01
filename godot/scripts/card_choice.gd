class_name CardChoice
extends Control
## The one card picker (plans/06 §6): doors, omens, curses and the Gate's RETURN / DESCEND. It also
## flashes a floor's cards for a moment as the floor starts. Click a card or press its number.
## A card's art loads from ART/<id>.png once it exists (prompts in ART/PROMPTS.md); until then each
## card is a panel edged in its kind's colour, with its name and rule.

signal picked(id: String)

const ART := "res://assets/images/cards/"
## Delivered picker art: the card body, the table behind a pick, and the 4x4 omen sigil sheet (Cards.OMENS order).
const FRAME := ART + "card_frame.png"
const BACKDROP := ART + "pick_backdrop.png"
const SIGILS := ART + "omen_sigils.png"
const SIGIL_CELL := 256
const CARD_SIZE := Vector2(250, 375)  # tall enough for a three-line rule over the frame's ring
## The words' margins inside card_frame.png (left, top, right, bottom): its border, the skull, the ring.
const FRAME_INSET := Vector4(24, 42, 24, 50)
const CARD_GAP := 28
const ART_HEIGHT := 104.0
## A label's lines stand a little further apart than the font's own height (its line spacing).
const TEXT_LEADING := 1.15
const SHOW_TIME := 2.0
const FADE_TIME := 0.4
const HOVER_SCALE := 1.05
const FOCUS_TIME := 0.15
const KIND_COLORS := {"rule": UiKit.EMBER, "door": UiKit.GOLD, "gate": UiKit.BLOOD, "sanctuary": Color(0.35, 0.6, 1.0),
		"omen": Color(0.66, 0.45, 1.0), "curse": Color(0.75, 0.1, 0.4), "choice": UiKit.BONE}
const KIND_TAGS := {"rule": "RULE", "door": "DOOR", "gate": "THE GATE", "sanctuary": "SANCTUARY", "omen": "OMEN",
		"curse": "CURSE", "choice": "THE WAY ON"}

var _backdrop: TextureRect
var _title: Label
var _row: HBoxContainer
var _ids: Array[String] = []
var _pickable := false
var _font: Font
var _fade: Tween


func _ready() -> void:
	# Offsets too: set_anchors_preset() alone keeps an in-tree node at its current (zero) size.
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_font = DeathScreen.ui_font()
	_backdrop = TextureRect.new()
	_backdrop.texture = Art.tex(BACKDROP)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	_backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_backdrop)
	var column := VBoxContainer.new()
	column.mouse_filter = MOUSE_FILTER_IGNORE
	column.set_anchors_preset(PRESET_CENTER)
	column.grow_horizontal = GROW_DIRECTION_BOTH
	column.grow_vertical = GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 22)
	add_child(column)
	# The picker's one display line (UiKit type system): the gothic face, title case (set in show()).
	_title = UiKit.text(column, "", UiKit.Face.DISPLAY, 44, UiKit.BONE)
	_title.mouse_filter = MOUSE_FILTER_IGNORE
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_row = HBoxContainer.new()
	_row.mouse_filter = MOUSE_FILTER_IGNORE
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", CARD_GAP)
	column.add_child(_row)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _pickable or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var index: int = (event as InputEventKey).keycode - KEY_1
	if index >= 0 and index < _ids.size():
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		_pick(index)


## True while it waits for a pick (not during a floor's opening flash).
func is_picking() -> bool:
	return visible and _pickable


## Cards to pick from (up to three): emits picked(id) once, then hides.
func offer(title: String, ids: Array) -> void:
	_show(title, ids, true)


## Cards shown for SHOW_TIME, then faded out: nothing to pick, and the game plays on underneath.
func flash(title: String, ids: Array) -> void:
	_show(title, ids, false)
	_fade = create_tween()
	_fade.tween_interval(SHOW_TIME)
	_fade.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	_fade.tween_callback(hide)


func _show(title: String, ids: Array, pickable: bool) -> void:
	if _fade != null:
		_fade.kill()
	_ids.assign(ids)
	_pickable = pickable
	mouse_filter = MOUSE_FILTER_STOP if pickable else MOUSE_FILTER_IGNORE
	_title.text = title.capitalize().replace(" A ", " a ").replace(" The ", " the ").replace(" Of ", " of ")
	_title.visible = title != ""
	_backdrop.visible = pickable and _backdrop.texture != null
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	for i in _ids.size():
		_row.add_child(_card(_ids[i], i))
	modulate.a = 1.0
	visible = true
	if pickable:
		(_row.get_child(0) as Control).grab_focus()


func _pick(index: int) -> void:
	if not _pickable:
		return
	_pickable = false
	visible = false
	picked.emit(_ids[index])


func _card(id: String, index: int) -> Button:
	var card := Cards.find(id)
	var kind := Cards.kind(id)
	var color: Color = KIND_COLORS.get(kind, UiKit.BONE)
	var button := Button.new()
	button.name = "Card%d" % index
	button.custom_minimum_size = CARD_SIZE
	button.pivot_offset = CARD_SIZE * 0.5
	button.focus_mode = FOCUS_ALL if _pickable else FOCUS_NONE
	button.mouse_filter = MOUSE_FILTER_STOP if _pickable else MOUSE_FILTER_IGNORE
	var frame := Art.tex(FRAME)
	var style: StyleBox
	if frame != null:
		var framed := StyleBoxTexture.new()
		framed.texture = frame
		framed.set_meta(UiKit.SAFE, {"inset": FRAME_INSET, "art": Vector2.ZERO})
		framed.modulate_color = Color.WHITE.lerp(color, 0.3)
		style = framed
	else:
		var flat := StyleBoxFlat.new()
		flat.bg_color = UiKit.PANEL_FILL
		flat.border_color = color
		flat.set_border_width_all(2)
		flat.set_corner_radius_all(6)
		style = flat
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	var body := VBoxContainer.new()
	body.mouse_filter = MOUSE_FILTER_IGNORE
	body.set_anchors_preset(PRESET_FULL_RECT)
	# Inside card_frame.png's window: clear of its border, the skull on top and the ring at the bottom.
	var inset := FRAME_INSET if frame != null else Vector4(16, 14, 16, 14)
	body.offset_left = inset.x
	body.offset_top = inset.y
	body.offset_right = -inset.z
	body.offset_bottom = -inset.w
	body.add_theme_constant_override("separation", 8)
	button.add_child(body)
	var tag := _label(body, 14, color)
	tag.text = KIND_TAGS.get(kind, "")
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tracked := FontVariation.new()
	tracked.base_font = _font
	tracked.spacing_glyph = 3
	tag.add_theme_font_override("font", tracked)
	var picture := art(id)
	if picture != null:
		var band := TextureRect.new()
		band.name = "Art"
		band.mouse_filter = MOUSE_FILTER_IGNORE
		band.texture = picture
		band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		band.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		band.custom_minimum_size = Vector2(0, ART_HEIGHT)
		if kind == "omen":
			# A sigil is drawn on black: added in the omen's violet, so only the glowing lines show.
			band.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			band.modulate = color.lightened(0.2)
			var additive := CanvasItemMaterial.new()
			additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			band.material = additive
		body.add_child(band)
	var title := _label(body, 22, Color.WHITE)
	title.text = card.get("name", id)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.rule(body, 0.0, true)
	var text := _label(body, 15, UiKit.BONE)
	text.add_theme_font_override("font", UiKit.face(UiKit.Face.UI_LIGHT))  # a card's rule: running text, Oswald Regular
	text.text = card.get("text", "")
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.size_flags_vertical = SIZE_EXPAND_FILL
	# A three-line rule ran onto the frame's bottom ring: shrink it until it fits what's left of the window.
	var width := CARD_SIZE.x - inset.x - inset.z
	var room := CARD_SIZE.y - inset.y - inset.w - body.get_theme_constant("separation") * (body.get_child_count() - 1)
	for child: Control in body.get_children():
		if child == title:  # wrapped words have no height until laid out: measure them
			room -= _font.get_multiline_string_size(title.text, HORIZONTAL_ALIGNMENT_CENTER, width, 22).y * TEXT_LEADING
		elif child != text:
			room -= child.get_combined_minimum_size().y
	var font_size := 15
	while font_size > MainMenu.MIN_FONT and _font.get_multiline_string_size(text.text, HORIZONTAL_ALIGNMENT_CENTER, width,
			font_size).y * TEXT_LEADING > room:
		font_size -= 1
	text.add_theme_font_size_override("font_size", font_size)
	if _pickable:
		if not TouchControls.active():  # its number key, on a keycap under the card
			var key := UiKit.keycap(button, str(index + 1))
			key.position = Vector2((CARD_SIZE.x - key.custom_minimum_size.x) * 0.5, CARD_SIZE.y + 12.0)
			key.size = key.custom_minimum_size
		button.pressed.connect(_pick.bind(index))
		button.mouse_entered.connect(button.grab_focus)
		button.focus_entered.connect(_grow.bind(button, true))
		button.focus_exited.connect(_grow.bind(button, false))
	return button


## A card's picture: its own (ART/<id>.png), a curse its twin rule's, an omen its cell of the sigil sheet. Null
## until the art exists.
static func art(id: String) -> Texture2D:
	if Cards.kind(id) == "omen":
		var sheet := Art.tex(SIGILS)
		var index := Cards.OMENS.map(func(omen: Dictionary) -> String: return omen["id"]).find(id)
		if sheet == null or index < 0:
			return null
		var cell := AtlasTexture.new()
		cell.atlas = sheet
		cell.region = Rect2((index % 4) * SIGIL_CELL, (index / 4) * SIGIL_CELL, SIGIL_CELL, SIGIL_CELL)
		return cell
	var card := Cards.find(id)
	return Art.tex(ART + String(card.get("art", card.get("rule", id))) + ".png")


func _grow(node: Control, on: bool) -> void:
	node.create_tween().tween_property(node, "scale", Vector2.ONE * (HOVER_SCALE if on else 1.0), FOCUS_TIME)


func _label(parent: Node, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if font_size >= 16:
		label.add_theme_constant_override("outline_size", floori(font_size / 6.0))
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	parent.add_child(label)
	return label
