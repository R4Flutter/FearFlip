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
## The painted kit (user, 29 Nov 2026: "assets make the game look better"; the flat glass mock was "simple"): until
## ui_button.png and hub_entry.png land, every screen but the lobby wears the dashboard's own plates. ROW_ART is a
## stone bar with pointed iron ends (720x177), ROW_ART_ON the same bar lit red (hover, focus, ON), HERO_ART the horned
## blood plate under PLAY (1000x333, the one action a screen wants), PANEL_ART the horned iron panel (720x400).
const ROW_ART := ART + "ui_frame.png"
const ROW_ART_ON := ART + "ui_frame_active.png"
const HERO_ART := ART + "ui_play_button.png"
const PANEL_ART := "res://assets/images/hud/hud_plate.png"
## Each plate's ornate ends in its own pixels: they keep their shape, only the plain middle stretches.
const ROW_CAP := 96
const HERO_CAP := 220
const PANEL_SLICE := 104
## Panels and rows are drawn at this fraction of their art (a StyleBoxTexture draws its margins 1:1, so the art is
## scaled once at load): a panel's horns stay ~52 px whatever its size, a row's ends ~43 px.
const PANEL_SCALE := 0.5
const ROW_SCALE := 0.45
const PAINTED_CHIP_H := 46.0
## A hero chip needs more height than the rest (only 39% of its art is its band), and its band sits above its middle.
const HERO_CHIP_H := 54.0
const HERO_LIFT := 4.0
## The purpose-made list bar (ASSET_PROMPTS_2026-11-29_ui_kit.md #1) and its pointed ends' width.
const ENTRY_ART := ART + "hub_entry.png"
const ENTRY_SLICE := 48.0
static var _scaled := {}
## Each plate's clear middle (user, 30 Nov 2026: "content is going out of box"): a plate's rect is bigger than the stone
## you see, its iron frame and horns eat the edge, so words laid out by the rect run over the border. How far in the
## frame comes is measured off the art, {"inset": left, top, right, bottom, "art": what they scale with}: an "art" of
## ZERO is px as drawn (a style box's 1:1 margins), a height alone is a plate drawn at one scale (MainMenu._plate,
## chip()), and a full size is a picture stretched to fit. safe_rect() turns one into px; the plate drawn carries it
## under the SAFE meta, which tests/tools/ui_fit.gd holds every word, button and list to.
const SAFE := &"safe"
## A capital's height as a share of its font size (Oswald's own, both weights): what stack() centres by.
const CAP := 0.81
const ROW_SAFE := {"inset": Vector4(66, 38, 66, 40), "art": Vector2(0, 177)}  # ui_frame.png
const CHIP_SAFE := {"inset": Vector4(60, 42, 60, 41), "art": Vector2(0, 160)}  # ui_button.png
const HERO_SAFE := {"inset": Vector4(150, 92, 150, 112), "art": Vector2(0, 333)}  # ui_play_button.png
const ENTRY_SAFE := {"inset": Vector4(46, 15, 46, 15), "art": Vector2.ZERO}  # hub_entry.png
const PANEL_SAFE := {"inset": Vector4(22, 33, 22, 33), "art": Vector2.ZERO}  # hud_plate.png at PANEL_SCALE
## Where a panel's content starts, in from its rect: PANEL_SAFE and a little air.
const PANEL_PAD := Vector2(28, 40)
const TILE_SAFE := {"inset": Vector4(22, 27, 22, 27), "art": Vector2(292, 120)}  # profile/stat_tile.png
const CARD_SAFE := {"inset": Vector4(190, 62, 64, 59), "art": Vector2(536, 228)}  # profile/lobby_card.png

## Type system (user, 29 Nov 2026: "lots of small text makes it ugly", "typography professional"). Three faces, each
## with one job, the same three the pre-registration site wears (fearflip.pages.dev), all SIL OFL (assets/fonts/OFL_*):
##   DISPLAY  Grenze Gotisch ExtraBold: verdicts and screen titles, the few words a screen is about. Never a list.
##   UI       Oswald SemiBold (UI_FONT): labels, buttons, names, numbers. Caps.
##   UI_LIGHT Oswald Regular: the caption under a label (a row's sub line, a stat's name): same family, lighter, ash.
##   LORE     IM Fell English Italic: what the world says (the Voice, a death's lesson), sentence case, never caps.
## Hierarchy comes from face, weight and colour before size; captions stay at the 14 px floor in ASH and recede.
const DISPLAY_FONT := "res://assets/fonts/display.woff2"
const UI_LIGHT_FONT := "res://assets/fonts/ui_regular.woff2"
const LORE_FONT := "res://assets/fonts/lore_italic.woff2"
enum Face { UI, UI_LIGHT, DISPLAY, LORE }
## The scale (1280x720 canvas): one size per role, no in-between sizes.
const TYPE_HERO := 52  ## a screen's verdict in DISPLAY (THE DEVIL GOT YOU)
const TYPE_TITLE := 30  ## a screen or panel title
const TYPE_NUMBER := 40  ## a stat's figure
const TYPE_HEADING := 22  ## a row or card's name
const TYPE_BODY := 20  ## LORE lines and running text
const TYPE_CAPTION := 14  ## the floor: sub lines, stat names, hints
## Captions' colour: warm grey, a step under BONE, so the label above always wins.
const ASH := Color(0.66, 0.6, 0.57)
static var _faces := {}


## The clear middle of a plate `extent` in size, in its own px (`safe`: one of the *_SAFE measures).
static func safe_rect(extent: Vector2, safe: Dictionary) -> Rect2:
	var art: Vector2 = safe["art"]
	var inset: Vector4 = safe["inset"]
	var k := Vector2.ONE
	if art.y > 0.0:
		k.y = extent.y / art.y
		k.x = extent.x / art.x if art.x > 0.0 else k.y
	return Rect2(inset.x * k.x, inset.y * k.y, extent.x - (inset.x + inset.z) * k.x, extent.y - (inset.y + inset.w) * k.y)


## Stacks one-line `labels` down the middle of `rect`, `gap` px between one's capitals and the next's: centred by the
## letters you see. A line box is nearly twice as tall, so lines laid out by it look low and run over a plate's edge.
static func stack(labels: Array[Label], rect: Rect2, gap := 7.0) -> void:
	var tall := gap * (labels.size() - 1)
	for label in labels:
		tall += label.get_theme_font_size("font_size") * CAP
	var y := rect.position.y + (rect.size.y - tall) * 0.5
	for label in labels:
		var font_size := label.get_theme_font_size("font_size")
		var caps := font_size * CAP
		label.position = Vector2(rect.position.x, y - (label.get_theme_font("font").get_ascent(font_size) - caps))
		y += caps + gap


## One shared Font per face (and tracking): `tracking` adds px between glyphs, which caps captions want (2) and display
## type never does. Each falls back to Oswald, then a condensed system face, so a missing file costs looks, not text.
static func face(kind: Face, tracking := 0) -> Font:
	var key := "%d/%d" % [kind, tracking]
	if _faces.has(key):
		return _faces[key]
	var path: String = [UI_FONT, UI_LIGHT_FONT, DISPLAY_FONT, LORE_FONT][kind]
	var base: Font = null
	if ResourceLoader.exists(path):
		base = load(path)
	elif ResourceLoader.exists(UI_FONT):
		base = load(UI_FONT)
	else:
		var system := SystemFont.new()
		system.font_names = PackedStringArray(["Oswald", "Bebas Neue", "Impact", "Arial Narrow", "sans-serif"])
		base = system
	if kind != Face.UI and ResourceLoader.exists(UI_FONT) and base is FontFile:
		# The web subsets carry Latin only: an arrow or a symbol falls through to Oswald instead of a box.
		var fallback: Font = load(UI_FONT)
		if fallback != base:
			(base as FontFile).fallbacks = [fallback]
	var font := base
	if tracking != 0:
		var tracked := FontVariation.new()
		tracked.base_font = base
		tracked.spacing_glyph = tracking
		font = tracked
	_faces[key] = font
	return font


## A label in the type system: `face`'s font at `size` (never under TYPE_CAPTION), in `color`. Big type gets a dark
## outline plus a soft drop under it (lifts it off painted art like a raised letter); small type a hard 1 px drop.
static func text(parent: Node, words: String, kind: Face, size: int, color: Color, tracking := 0) -> Label:
	var label := Label.new()
	label.text = words
	size = maxi(size, TYPE_CAPTION)
	label.add_theme_font_override("font", face(kind, tracking))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	depth(label, size)
	parent.add_child(label)
	return label


## The raised-letter treatment, by size: an outline and a soft offset shadow on big type, a crisp 1 px drop on small.
static func depth(label: Control, size: int) -> void:
	if size >= 20:
		label.add_theme_constant_override("outline_size", maxi(floori(size / 7.0), 3))
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", maxi(roundi(size / 14.0), 2))
		label.add_theme_constant_override("shadow_outline_size", maxi(floori(size / 4.0), 4))
	else:
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 1)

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


## True once the painted panel art is in: framed cards then skip corners() (the plate has its own horns).
static func painted() -> bool:
	return Art.tex(PANEL_ART) != null


## A framed panel: hud_plate.png's horned iron at PANEL_SCALE, its stone middle and edges stretched (tiling showed
## seams every 256 px), else card_style(). `alpha` lets the scene glow through; `pad` is the words' distance from the iron.
static func panel_style(alpha := 1.0, pad := 40.0) -> StyleBox:
	var art := _at_scale(PANEL_ART, PANEL_SCALE)
	if art == null:
		var flat := card_style()
		flat.bg_color.a *= alpha
		return flat
	var style := StyleBoxTexture.new()
	style.texture = art
	style.set_meta(SAFE, PANEL_SAFE)
	style.set_texture_margin_all(PANEL_SLICE * PANEL_SCALE)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.modulate_color = Color(1, 1, 1, alpha)
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = pad * 0.85
	style.content_margin_bottom = pad * 0.85
	return style


## One line of a list: ui_frame.png's stone bar at ROW_SCALE (`on`: the red-lit one), its pointed ends kept, the middle
## tiled; else null (the caller keeps its flat stand-in). `tint` washes the iron toward a line's colour.
static func row_style(on := false, tint := Color.WHITE) -> StyleBox:
	var art := _at_scale(ROW_ART_ON if on else ROW_ART, ROW_SCALE)
	if art == null:
		return null
	var style := StyleBoxTexture.new()
	style.texture = art
	style.set_meta(SAFE, {"inset": ROW_SAFE["inset"] * ROW_SCALE, "art": Vector2.ZERO})
	style.texture_margin_left = ROW_CAP * ROW_SCALE
	style.texture_margin_right = ROW_CAP * ROW_SCALE
	style.texture_margin_top = 30 * ROW_SCALE
	style.texture_margin_bottom = 30 * ROW_SCALE
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.modulate_color = tint
	style.content_margin_left = 40
	style.content_margin_right = 36
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	return style


## `path`'s art scaled to `k` once (kept for the session), or null until the file exists.
static func _at_scale(path: String, k: float) -> Texture2D:
	var key := "%s@%s" % [path, k]
	if _scaled.has(key):
		return _scaled[key]
	var art := Art.tex(path)
	if art == null:
		return null
	var image := art.get_image()
	if image == null:
		return art
	if image.is_compressed():
		image.decompress()
	image.resize(maxi(1, roundi(image.get_width() * k)), maxi(1, roundi(image.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	var scaled := ImageTexture.create_from_image(image)
	_scaled[key] = scaled
	return scaled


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


## One wide line or framed row: hub_entry.png (shipped 600x63, cut tight to the bar) as a 9-slice, its pointed ends
## ENTRY_SLICE wide and kept as drawn, the plain stone middle stretched; `tint` washes the iron toward a line's colour.
## Null until the art exists (callers keep their flat stand-in).
static func entry_style(tint := Color.WHITE) -> StyleBox:
	var art := Art.tex(ENTRY_ART)
	if art == null:
		return null
	var frame := StyleBoxTexture.new()
	frame.texture = art
	frame.set_meta(SAFE, ENTRY_SAFE)
	frame.texture_margin_left = ENTRY_SLICE
	frame.texture_margin_right = ENTRY_SLICE
	frame.texture_margin_top = 15
	frame.texture_margin_bottom = 15
	frame.content_margin_left = ENTRY_SLICE + 2
	frame.content_margin_right = ENTRY_SLICE + 4
	frame.content_margin_top = 15
	frame.content_margin_bottom = 18  # a line box has far more air over its letters than under them
	frame.modulate_color = tint
	return frame


## A Button dressed as a chip: ui_button.png once it lands, else ink with a brass edge (`primary`: a deep blood fill,
## the one action a screen wants). Hover and keyboard focus look the same: a gold edge, a little light. The art is a
## 3-slice drawn at one scale under the words (_plate's way): its ends keep their shape however wide the chip, and it
## brightens, darkens or greys with the button's state.
## `painted` false keeps the code-drawn chip (the lobby's own chips, user 29 Nov 2026: "except lobby"); true wears
## ui_frame.png (lit ui_frame_active.png under the pointer, in focus, or ON) and, for `primary`, ui_play_button.png.
static func chip(button: Button, primary := false, painted := true) -> void:
	button.flat = false  # a flat button draws no box at all
	var art := Art.tex(ART + "ui_button.png")
	var art_on: Texture2D = null
	var cap := CHIP_CAP
	if art != null and primary and painted and Art.tex(HERO_ART) != null:
		# The one action a screen wants keeps the horned blood plate; ui_button.png dresses all the others (29 Nov 2026).
		art = Art.tex(HERO_ART)
		art_on = art
		cap = HERO_CAP
	elif art == null and painted and Art.tex(ROW_ART) != null:
		art = Art.tex(HERO_ART if primary else ROW_ART)
		art_on = art if primary else Art.tex(ROW_ART_ON)
		cap = HERO_CAP if primary else ROW_CAP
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
		var side := 16.0 if art == null else (34.0 if primary else 30.0)  # clear of a painted plate's iron ends
		style.content_margin_left = side
		style.content_margin_right = side
		style.content_margin_top = 6
		style.content_margin_bottom = 6 + (HERO_LIFT if cap == HERO_CAP else 0.0)
		button.add_theme_stylebox_override(state, style)
	if art != null:
		var plate := NinePatchRect.new()
		plate.name = "Plate"
		plate.texture = art
		plate.set_meta(SAFE, {HERO_CAP: HERO_SAFE, ROW_CAP: ROW_SAFE}.get(cap, CHIP_SAFE))
		plate.patch_margin_left = cap
		plate.patch_margin_right = cap
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.show_behind_parent = true  # under the button's words
		button.add_child(plate)
		var tint := Color(1.0, 0.72, 0.68) if primary and art_on == null else Color.WHITE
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
			if art_on != null:  # the painted kit: the red-lit bar for hover, focus, a press and a toggle that's ON
				plate.texture = art_on if state == "hover" or state == "pressed" else art
			plate.modulate = (states[state][2] as Color) * tint
		button.resized.connect(fit)
		button.draw.connect(paint)
		fit.call()
	button.add_theme_color_override("font_color", BONE)
	button.add_theme_color_override("font_pressed_color", BONE)
	for state: String in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, GOLD)
	button.add_theme_color_override("font_disabled_color", Color(DIM, 0.6))
	var tall := (HERO_CHIP_H if cap == HERO_CAP else PAINTED_CHIP_H) if art != null else CHIP_H  # a painted bar needs the height for its band and ends
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, TouchControls.TAP_HEIGHT if TouchControls.active() else tall)
	if art != null:
		button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))  # words stay sharp on the lit bar
		button.add_theme_constant_override("outline_size", 4)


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
	# keycap.png's plate fills only the middle ~60% of its square canvas: at 30 px tall it drew as a sliver with a
	# 13 px letter (29 Nov 2026), so the cap gets the room its plate needs and a 15 px key.
	holder.custom_minimum_size = Vector2(maxf(48.0, 14.0 * key.length() + 34.0), 44) if art != null \
			else Vector2(maxf(34.0, 12.0 * key.length() + 26.0), 30)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label := Label.new()
	label.text = key
	label.add_theme_font_override("font", face(Face.UI))
	label.add_theme_font_size_override("font_size", 15 if art != null else 13)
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
