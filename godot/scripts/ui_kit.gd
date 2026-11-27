class_name UiKit
extends RefCounted
## FearFlip's design system: the palette and the static widgets every screen dresses with (the dashboard,
## the floor's pause menu, endings, overlays, the profile, the wardrobe). Pulled out of MainMenu (ARCHITECTURE.md):
## take colours from here, never a new Color literal for an existing role.

## Menu art folder (UI kit slots: ui_corner.png, ui_divider.png, ui_button.png, icon_back.png).
const ART := "res://assets/images/menu/"
const UI_FONT := "res://assets/fonts/ui.ttf"
const BONE := Color(0.92, 0.88, 0.82)
const BLOOD := Color(0.95, 0.2, 0.15)
const DIM := Color(0.7, 0.68, 0.7)
const GOLD := Color(1.0, 0.76, 0.28)
const EMBER := Color(1.0, 0.42, 0.12)
const PANEL_FILL := Color(0.05, 0.03, 0.06, 0.8)
const PANEL_BORDER := Color(0.45, 0.3, 0.25)
## The UI kit (user, 24 Oct 2026: "top 1% UI"): one dark ink, brass for structure (rules, brackets, chip edges), gold
## for what you can act on, blood for danger and the one hero action. Art slots, each with a code stand-in until it
## lands (assets/new_assets_prompt.md): ui_corner.png (one ornate corner, mirrored to all four), ui_divider.png (the
## rule under titles), ui_button.png (a 3-slice chip), icon_back.png.
const INK := Color(0.035, 0.02, 0.035)
const BRASS := Color(0.78, 0.62, 0.42)
const CORNER := 44.0
const CHIP_H := 40.0
## ui_button.png's ornate ends, in its own pixels (640x160: 120 each side, the 400 between them plain and stretched).
const CHIP_CAP := 120

## A framed card's panel: deep ink, a brass hairline, a long soft shadow. Popups, the pause menu, the ending.
## A setting's slider (the Settings screen's, the pause card's): a blood track and the rules' diamond, lit gold under
## the pointer.
static func style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(DIM, 0.3)
	track.set_content_margin_all(2)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = BLOOD.darkened(0.35)
	var lit := track.duplicate() as StyleBoxFlat
	lit.bg_color = BLOOD
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", lit)
	slider.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	slider.add_theme_icon_override("grabber", diamond(BONE, 18))
	slider.add_theme_icon_override("grabber_highlight", diamond(GOLD, 18))
	slider.mouse_entered.connect(slider.grab_focus)  # one highlight for mouse and keys, like _hoverable


static func card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.028, 0.042, 0.96)
	style.border_color = Color(BRASS, 0.5)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 24
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 30
	style.content_margin_bottom = 30
	return style


## Ornate corners on `target`, drawn in `parent` (the modal or overlay the target sits in) and kept on its corners as it
## moves: ui_corner.png (a top-left corner) mirrored to all four, else brass L-brackets.
static func corners(parent: Control, target: Control, extent := CORNER) -> void:
	var art := Art.tex(ART + "ui_corner.png")
	var pieces: Array[Control] = []
	for i in 4:
		var flip := Vector2(-1.0 if i % 2 == 1 else 1.0, -1.0 if i >= 2 else 1.0)
		var piece: Control
		if art != null:
			var rect := TextureRect.new()
			rect.texture = art
			rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect.stretch_mode = TextureRect.STRETCH_SCALE
			rect.flip_h = flip.x < 0.0
			rect.flip_v = flip.y < 0.0
			piece = rect
		else:
			piece = Control.new()
			var arm := extent * 0.5
			for bar: Rect2 in [Rect2(0, 0, arm, 2), Rect2(0, 0, 2, arm)]:
				var stroke := ColorRect.new()
				stroke.mouse_filter = Control.MOUSE_FILTER_IGNORE
				stroke.color = BRASS
				stroke.position = Vector2(extent - bar.end.x if flip.x < 0.0 else bar.position.x,
						extent - bar.end.y if flip.y < 0.0 else bar.position.y)
				stroke.size = bar.size
				piece.add_child(stroke)
		piece.name = "Corner%d" % i
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		piece.size = Vector2.ONE * extent
		parent.add_child(piece)
		pieces.append(piece)
	var place := func() -> void:
		var rect := target.get_global_rect()
		var out := extent * (0.3 if art != null else 0.18)  # an ornate corner overhangs the edge; brackets sit just outside
		for i in 4:
			pieces[i].global_position = Vector2(rect.position.x - out if i % 2 == 0 else rect.end.x - extent + out,
					rect.position.y - out if i < 2 else rect.end.y - extent + out)
	target.item_rect_changed.connect(place)
	if parent != target:
		parent.item_rect_changed.connect(place)
	place.call()


## A Button dressed as a chip: ui_button.png once it lands, else ink with a brass edge (`primary`: a deep blood fill,
## the one action a screen wants). Hover and keyboard focus look the same: a gold edge, a little light. The art is a
## 3-slice drawn at one scale under the words (_plate's way): its ends keep their shape however wide the chip, and it
## brightens, darkens or greys with the button's state.
static func chip(button: Button, primary := false) -> void:
	button.flat = false  # a flat button draws no box at all
	var art := Art.tex(ART + "ui_button.png")
	var edge := BLOOD if primary else BRASS
	var fill := Color(BLOOD.darkened(0.55), 0.92) if primary else Color(0.06, 0.04, 0.06, 0.85)
	var states := {"normal": [fill, Color(edge, 0.7), Color.WHITE], "hover": [fill.lightened(0.12), GOLD, Color(1.25, 1.2, 1.1)],
			"pressed": [fill.darkened(0.3), GOLD, Color(0.85, 0.85, 0.85)], "disabled": [Color(0.04, 0.03, 0.04, 0.6),
			Color(DIM, 0.25), Color(0.55, 0.55, 0.55, 0.7)]}
	states["focus"] = states["hover"]
	states["hover_pressed"] = states["hover"]  # a toggle that's ON, under the pointer
	for state: String in states:
		var look: Array = states[state]
		var style: StyleBox = StyleBoxEmpty.new()  # with art, the plate below draws the button
		if art == null:
			var flat := StyleBoxFlat.new()
			flat.bg_color = look[0]
			flat.border_color = look[1]
			flat.set_border_width_all(1)
			flat.set_corner_radius_all(2)
			style = flat
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		button.add_theme_stylebox_override(state, style)
	if art != null:
		var plate := NinePatchRect.new()
		plate.name = "Plate"
		plate.texture = art
		plate.patch_margin_left = CHIP_CAP
		plate.patch_margin_right = CHIP_CAP
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.show_behind_parent = true  # under the button's words
		button.add_child(plate)
		var tint := Color(1.0, 0.72, 0.68) if primary else Color.WHITE
		var fit := func() -> void:
			var k := button.size.y / art.get_height()
			if k > 0.0:
				plate.scale = Vector2.ONE * k
				plate.size = button.size / k
		var paint := func() -> void:
			var mode := button.get_draw_mode()
			var state := "hover" if button.has_focus() or mode == BaseButton.DRAW_HOVER or mode == BaseButton.DRAW_HOVER_PRESSED else "normal"
			if mode == BaseButton.DRAW_PRESSED:
				state = "pressed"
			elif mode == BaseButton.DRAW_DISABLED:
				state = "disabled"
			plate.modulate = (states[state][2] as Color) * tint
		button.resized.connect(fit)
		button.draw.connect(paint)
		fit.call()
	button.add_theme_color_override("font_color", BONE)
	button.add_theme_color_override("font_pressed_color", BONE)
	for state: String in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, GOLD)
	button.add_theme_color_override("font_disabled_color", Color(DIM, 0.6))
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, TouchControls.TAP_HEIGHT if TouchControls.active() else CHIP_H)


## The rule under a title: ui_divider.png once it lands, else a brass hairline fading out to the right with a blood
## diamond at its start (`centred`: fading out both ways from a diamond in the middle, under centred words). Added to
## `parent` (a container lays it out); returns it.
static func rule(parent: Control, width := 0.0, centred := false) -> Control:
	var holder := Control.new()
	holder.name = "Rule"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(width, 14)
	parent.add_child(holder)
	# The painted divider is drawn at its own shape, so only under centred words; a section's rule stays a hairline.
	var art := Art.tex(ART + "ui_divider.png") if centred else null
	if art != null:
		holder.custom_minimum_size.y = 26
		var picture := TextureRect.new()
		picture.texture = art
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(picture)
		return holder
	var fade := GradientTexture2D.new()
	fade.width = 64
	fade.height = 2
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(BRASS, 0.0 if centred else 0.75))
	fade.gradient.set_color(1, Color(BRASS, 0.0))
	if centred:
		fade.gradient.add_point(0.5, Color(BRASS, 0.75))
	var line := TextureRect.new()
	line.texture = fade
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	line.stretch_mode = TextureRect.STRETCH_SCALE
	line.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	line.offset_left = 0 if centred else 10
	line.offset_top = -1
	line.offset_bottom = 1
	holder.add_child(line)
	var gem := ColorRect.new()  # a diamond on the line's left end (or its middle), centred on it however tall the row
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem.color = BLOOD
	gem.set_anchors_preset(Control.PRESET_CENTER if centred else Control.PRESET_CENTER_LEFT)
	gem.offset_left = -3.5 if centred else 1.0
	gem.offset_right = 3.5 if centred else 8.0
	gem.offset_top = -3.5
	gem.offset_bottom = 3.5
	gem.pivot_offset = Vector2(3.5, 3.5)
	gem.rotation = PI * 0.25
	holder.add_child(gem)
	return holder


## A list's scrollbar, thin: a dark track and a brass thumb that lights gold under the pointer.
static func scroll_bar(scroll: ScrollContainer) -> void:
	var bar := scroll.get_v_scroll_bar()
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.35)
	track.set_corner_radius_all(2)
	track.content_margin_left = 3
	track.content_margin_right = 3
	var thumb := track.duplicate() as StyleBoxFlat
	thumb.bg_color = Color(BRASS, 0.55)
	var lit := thumb.duplicate() as StyleBoxFlat
	lit.bg_color = GOLD
	for style: String in ["scroll", "scroll_focus"]:
		bar.add_theme_stylebox_override(style, track)
	bar.add_theme_stylebox_override("grabber", thumb)
	for style: String in ["grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(style, lit)


## A key on a keycap (hud/keycap.png, its wide one for longer keys), else a ringed ink chip: the key a button answers to.
static func keycap(parent: Node, key: String) -> Control:
	var wide := key.length() > 1
	var art := Art.tex(Art.HUD + ("keycap_wide.png" if wide else "keycap.png"))
	var holder: Control
	if art != null:
		var picture := TextureRect.new()
		picture.texture = art
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		holder = picture
	else:
		var panel := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.06, 0.08, 0.9)
		style.border_color = Color(BONE, 0.35)
		style.set_border_width_all(1)
		style.set_corner_radius_all(4)
		panel.add_theme_stylebox_override("panel", style)
		holder = panel
	holder.name = "Key" + key.to_pascal_case()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(maxf(34.0, 12.0 * key.length() + 26.0), 30)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label := Label.new()
	label.text = key
	label.add_theme_font_override("font", DeathScreen.ui_font())
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", BONE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(label)
	parent.add_child(holder)
	return holder


## BACK's arrow: icon_back.png once it lands, else a small bone chevron drawn into an image.
static func back_icon() -> Texture2D:
	var art := Art.tex(ART + "icon_back.png")
	if art != null:
		return art
	const SIDE := 24
	var image := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			# A chevron "<": distance to the two strokes from the tip (5, 12) to (16, 3) and (16, 21).
			var p := Vector2(x + 0.5, y + 0.5)
			var d := minf(_segment(p, Vector2(6, 12), Vector2(16, 3)), _segment(p, Vector2(6, 12), Vector2(16, 21)))
			image.set_pixel(x, y, Color(BONE, clampf(2.4 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


## A soft-edged diamond `side` px across in `color`, drawn into an image (slider grabbers).
static func diamond(color: Color, side: int) -> Texture2D:
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var half := side * 0.5
	for y in side:
		for x in side:
			var d := absf(x + 0.5 - half) + absf(y + 0.5 - half)  # 0 at the centre, `half` on the edge
			image.set_pixel(x, y, Color(color, clampf(half - 1.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


static func _segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a + (b - a) * t)
