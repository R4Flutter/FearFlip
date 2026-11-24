class_name GiftCard
extends Control
## A season's gift waiting on the dashboard (user, 22 Nov 2026: "shown as a season 1 gift, player will claim it"): its
## splash art on the left with light turning behind the card, its rarity, name, words and what comes with it on the
## right, and CLAIM. Claimed, a flash and a CLAIMED stamp, then WEAR IT NOW (equips it and opens the Wardrobe on it) or
## CLOSE. LATER / Esc leaves it waiting: the dashboard's gift button opens it again. MainMenu._open_gift builds it.

const CARD := Vector2(900, 470)
const ART_W := 500.0
const PAD := 26.0
const RAYS_SIZE := 1300.0
const RAYS_SHADER := """
shader_type canvas_item;
render_mode blend_add;
uniform vec4 tint : source_color = vec4(1.0, 0.7, 0.3, 1.0);
uniform float strength = 0.35;
uniform float spin = 0.06;
void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0;
	float a = atan(p.y, p.x) + TIME * spin;
	float beams = pow(0.5 + 0.5 * cos(a * 12.0), 5.0) * 0.8 + pow(0.5 + 0.5 * cos(a * 5.0 - TIME * spin * 3.0), 8.0) * 0.5;
	float fade = smoothstep(1.0, 0.1, r);
	COLOR = vec4(tint.rgb, (beams + 0.18) * fade * strength);
}
"""

var menu: MainMenu
var id := ""
var _card: PanelContainer
var _art: Control
var _rays: ColorRect
var _buttons: HBoxContainer
var _claimed := false


func _ready() -> void:
	var item := Unlocks.item(id)
	var tint := WardrobeScreen.rarity_color(item)
	name = "GiftCard"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.84)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_rays = ColorRect.new()
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rays := ShaderMaterial.new()
	rays.shader = Shader.new()
	rays.shader.code = RAYS_SHADER
	rays.set_shader_parameter("tint", tint.lerp(MainMenu.GOLD, 0.5))
	_rays.material = rays
	_rays.size = Vector2.ONE * RAYS_SIZE
	add_child(_rays)

	_card = PanelContainer.new()
	var style := MainMenu.card_style()
	style.set_content_margin_all(0)
	style.border_color = Color(tint, 0.7)
	style.shadow_color = Color(tint, 0.25)
	style.shadow_size = 40
	_card.add_theme_stylebox_override("panel", style)
	_card.custom_minimum_size = CARD
	_card.size = CARD
	_card.pivot_offset = CARD * 0.5
	add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	_card.add_child(row)
	_build_art(row, item, tint)
	_build_words(row, item, tint)
	MainMenu.corners(self, _card)
	resized.connect(_centre)
	_centre()
	# In: the card rises out of the dark, a touch large, and settles.
	modulate.a = 0.0
	_card.scale = Vector2.ONE * 0.92
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.25)
	tween.tween_property(_card, "scale", Vector2.ONE, 0.45)
	_focus_first.call_deferred()


func _focus_first() -> void:
	if is_inside_tree() and _buttons.get_child_count() > 0:
		(_buttons.get_child(0) as Button).grab_focus()


func _centre() -> void:
	_card.position = (size - CARD) * 0.5
	_rays.position = (size - _rays.size) * 0.5


func _build_art(row: Control, item: Dictionary, tint: Color) -> void:
	_art = Control.new()
	_art.custom_minimum_size = Vector2(ART_W, CARD.y)
	_art.clip_contents = true
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.pivot_offset = Vector2(ART_W, CARD.y) * 0.5
	row.add_child(_art)
	var splash := Art.tex(item.get("splash", ""))
	if splash == null:
		splash = Art.tex(item.get("card", ""))
	if splash != null:
		menu._image(_art, splash, TextureRect.STRETCH_KEEP_ASPECT_COVERED, true)
	# Its foot and right edge fade into the card, so the words read as one piece with the picture.
	var foot := menu._gradient(Color(MainMenu.INK, 0.0), Color(MainMenu.INK, 0.9), Vector2(0, 1))
	foot.fill_from = Vector2(0, 0.6)
	menu._image(_art, foot, TextureRect.STRETCH_SCALE, true)
	var edge := menu._gradient(Color(MainMenu.INK, 0.0), Color(0.045, 0.028, 0.042, 1.0), Vector2(1, 0))
	edge.fill_from = Vector2(0.78, 0)
	menu._image(_art, edge, TextureRect.STRETCH_SCALE, true)
	var ribbon := _plate(_art, "SEASON %d GIFT" % item["gift"], MainMenu.BLOOD, 14)
	ribbon.position = Vector2(18, 18)
	var stamp := menu._label(_art, "", 54, MainMenu.GOLD, menu._tracked(menu._body, 6))
	stamp.name = "Stamp"
	stamp.add_theme_constant_override("outline_size", 10)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(stamp, Vector2(0, CARD.y - 120), Vector2(ART_W, 70))
	stamp.pivot_offset = Vector2(ART_W, 70) * 0.5
	stamp.modulate.a = 0.0


func _build_words(row: Control, item: Dictionary, tint: Color) -> void:
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, int(PAD))
	pad.add_theme_constant_override("margin_top", int(PAD + 4))
	pad.add_theme_constant_override("margin_bottom", int(PAD))
	row.add_child(pad)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	pad.add_child(column)
	var width := CARD.x - ART_W - 2 * PAD
	menu._label(column, "A GIFT FOR SEASON %d" % item["gift"], 13, MainMenu.BRASS.lightened(0.25), menu._tracked(menu._body, 3))
	var title := menu._fit(menu._label(column, item["name"], 46, tint.lerp(MainMenu.GOLD, 0.6)), width)
	title.add_theme_constant_override("outline_size", 8)
	_plate(column, "%s OUTFIT" % item.get("rarity", "COMMON"), tint, 12).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	MainMenu.rule(column, width)
	var words := menu._label(column, item["text"], 15, MainMenu.BONE, menu._body)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = width
	for part: String in item.get("includes", []):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		column.add_child(line)
		menu._image(line, MainMenu.diamond(tint, 10), TextureRect.STRETCH_KEEP_CENTERED).custom_minimum_size = Vector2(10, 18)
		menu._label(line, part, 14, MainMenu.BONE)
	var room := Control.new()
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(room)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 12)
	column.add_child(_buttons)
	_offer(["CLAIM", _claim], ["LATER", close])


## The buttons along the foot: the first the big one.
func _offer(main: Array, other: Array) -> void:
	for button in _buttons.get_children():
		_buttons.remove_child(button)
		button.queue_free()
	for i in 2:
		var pick: Array = main if i == 0 else other
		var button := menu._text_button(_buttons, pick[0], 22 if i == 0 else 16)
		button.name = String(pick[0]).capitalize().replace(" ", "")
		button.add_theme_font_override("font", menu._tracked(menu._body, 3))
		MainMenu.chip(button, i == 0)
		button.custom_minimum_size.y = 54 if i == 0 else 46
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if i == 0 else Control.SIZE_SHRINK_END
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(pick[1])
	menu._fence(self)


func _claim() -> void:
	if _claimed or not MetaState.claim_gift(id):
		return
	_claimed = true
	menu._gift_claimed()
	WardrobeScreen.play_claim(self)
	var tint := WardrobeScreen.rarity_color(Unlocks.item(id))
	var wash := ColorRect.new()
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.color = Color(tint.lerp(Color.WHITE, 0.4), 0.7)
	wash.material = menu._additive
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(wash)
	var flash := create_tween()
	flash.tween_property(wash, "color:a", 0.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flash.tween_callback(wash.queue_free)
	var punch := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	punch.tween_property(_art, "scale", Vector2.ONE * 1.05, 0.08)
	punch.tween_property(_art, "scale", Vector2.ONE, 0.35)
	(_rays.material as ShaderMaterial).set_shader_parameter("strength", 0.6)
	(_rays.material as ShaderMaterial).set_shader_parameter("spin", 0.16)
	var stamp := _art.get_node("Stamp") as Label
	stamp.text = "CLAIMED"
	stamp.rotation = -0.12
	stamp.scale = Vector2.ONE * 1.8
	var drop := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	drop.tween_property(stamp, "modulate:a", 1.0, 0.18)
	drop.tween_property(stamp, "scale", Vector2.ONE, 0.4)
	_offer(["WEAR IT NOW", _wear], ["CLOSE", close])
	_focus_first.call_deferred()


func _wear() -> void:
	MetaState.equip(id)
	close()
	menu._lobby.wear_hero()
	menu._open_wardrobe("outfit", id)


func close() -> void:
	if is_queued_for_deletion():
		return
	menu._unfence()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, 0.18)
	out.tween_callback(queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


## Words on a small plate edged in `tint` (the ribbon, the rarity).
func _plate(parent: Control, words: String, tint: Color, font_size: int) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(tint.darkened(0.6), 0.9)
	style.border_color = tint
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	plate.add_theme_stylebox_override("panel", style)
	parent.add_child(plate)
	menu._label(plate, words, font_size, tint.lightened(0.4), menu._tracked(menu._body, 2))
	return plate
