class_name FloorHud
extends RefCounted
## The floor's HUD for FloorScene (main.gd): the status plate (icons + numbers), hints, stamina, the open prompt,
## the pause menu and its settings card, and the per-frame HUD/tension-audio updates.
## Shared state stays on `m`; see ARCHITECTURE.md.

var m: FloorScene
## The key strip along the bottom goes once this many floors are cleared (audit U-03): the controls are learnt.
const HINTS_FLOORS := 3
## How long a caption stays before it fades.
const CAPTION_TIME := 2.6

var omens_label: RichTextLabel
## Shown while a closed box is in reach (_box_in_reach).
var open_prompt: TextureRect
var stamina_bar: ProgressBar
## Captions (Settings.captions, audit U-06): one line above the stamina bar, and the tween fading it out.
var caption_label: Label
var _caption_fade: Tween
var devil_approach_playing := false


func _init(host: FloorScene) -> void:
	m = host


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	m.add_child(hud)
	m.has_map = RunState.mod("minimap", 1.0) > 0.0
	m.paper_map = PaperMap.new(_new_map(), m.base_fov())
	m.paper_map.name = "PaperMap"
	hud.add_child(m.paper_map)
	# The corners, the stick and the buttons stay clear of a phone's notch; full-screen overlays stay on the layer.
	var safe := SafeArea.new()
	safe.name = "Safe"
	hud.add_child(safe)
	_build_status(safe)
	m._build_devil_corner(safe)
	_build_caption(safe)
	stamina_bar = ProgressBar.new()  # bottom centre, only while you're short of breath
	stamina_bar.name = "Stamina"
	stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamina_bar.show_percentage = false
	stamina_bar.max_value = 1.0
	stamina_bar.step = 0.0
	stamina_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	stamina_bar.offset_left = -90
	stamina_bar.offset_right = 90
	stamina_bar.offset_top = -48
	stamina_bar.offset_bottom = -42
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.5)
	track.set_corner_radius_all(3)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = UiKit.BONE
	stamina_bar.add_theme_stylebox_override("background", track)
	stamina_bar.add_theme_stylebox_override("fill", fill)
	stamina_bar.visible = false
	safe.add_child(stamina_bar)
	# Just under the centre while a closed box is in reach (_update_hud): the delivered icon, else the menu's chest.
	open_prompt = _hud_image(hud, "OpenPrompt", _hud_art("icon_open.png", Art.cell(MainMenu.ART + "ui_icons.png", MainMenu.Icon.CHEST, MainMenu.ICON_CELL)))
	open_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	open_prompt.offset_left = -22
	open_prompt.offset_right = 22
	open_prompt.offset_top = 40
	open_prompt.offset_bottom = 84
	open_prompt.visible = false
	var smoke :=Art.tex(Art.HUD + "banner.png")
	if smoke != null:
		# Smoke behind the centre messages, multiplied in (its white vanishes); shown with a message.
		m.banner = _hud_image(hud, "Banner", smoke)
		var multiply := CanvasItemMaterial.new()
		multiply.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
		m.banner.material = multiply
		m.banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
		m.banner.offset_left = -560
		m.banner.offset_right = 560
		m.banner.offset_top = 40
		m.banner.offset_bottom = 260
		m.banner.visible = false

	m.title_art = _hud_image(hud, "Title", null)  # a message's picture title (_show_message), the words below it
	m.title_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	m.title_art.set_anchors_preset(Control.PRESET_CENTER_TOP)
	m.title_art.offset_left = -FloorScene.TITLE_SIZE.x * 0.5
	m.title_art.offset_right = FloorScene.TITLE_SIZE.x * 0.5
	m.title_art.offset_top = 36
	m.title_art.offset_bottom = 36 + FloorScene.TITLE_SIZE.y
	m.title_art.visible = false

	m.state_label = _hud_label(hud, "Message", 30, Control.PRESET_CENTER_TOP, HORIZONTAL_ALIGNMENT_CENTER)
	m.state_label.offset_left = -560
	m.state_label.offset_right = 560
	m.state_label.offset_top = FloorScene.MESSAGE_TOP
	m.state_label.add_theme_color_override("font_color", FloorScene.MESSAGE_COLOR)
	m.state_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	m.state_label.add_theme_constant_override("outline_size", 8)

	m.warning_label = _hud_label(hud, "FlippingTime", 44, Control.PRESET_CENTER, HORIZONTAL_ALIGNMENT_CENTER)
	m.warning_label.offset_left = -400
	m.warning_label.offset_right = 400
	m.warning_label.offset_top = -120
	m.warning_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.15))
	m.warning_label.visible = false
	var flip_title := Art.tex(Art.HUD + "title_flipping_time.png")
	if flip_title != null:  # the words become a picture over the countdown, pulsing with it
		var art := _plate_icon(flip_title, Vector2(440, 137))
		art.position = Vector2(400 - 220, -137)
		art.size = art.custom_minimum_size
		m.warning_label.add_child(art)
		m.warning_label.offset_top = 50  # the picture clears a titled centre message above it
		m.warning_words = ""

	if TouchControls.active():  # no keys to name on a phone: the stick and buttons instead
		m.touch_controls = TouchControls.new()
		m.touch_controls.name = "TouchControls"
		m.touch_controls.open_icon = open_prompt.texture
		m.touch_controls.runner = not RunState.is_versus() or Versus.i_run()
		m.touch_controls.devil = not m.touch_controls.runner
		m.touch_controls.hunt = Hunt.on()
		m.touch_controls.looked.connect(func(drag: Vector2) -> void:
			m._apply_look(-drag.x * TouchControls.LOOK_SPEED, -drag.y * TouchControls.LOOK_SPEED))
		safe.add_child(m.touch_controls)
		m.devil_corner.position.x += 84.0  # clear of the pause button
	else:
		_build_hints(safe)
	if RunState.is_tutorial():
		m.tutorial = Tutorial.new()
		safe.add_child(m.tutorial)
		m.tutorial.begin(m)

	# The run's build: its omens, curse and descents (plans/06 P4).
	omens_label = RichTextLabel.new()
	omens_label.name = "Omens"
	omens_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	omens_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	omens_label.offset_left = 330 if m.touch_controls != null else 24  # right of the stick
	omens_label.offset_top = -80
	omens_label.offset_bottom = -46
	omens_label.add_theme_font_override("normal_font", DeathScreen.ui_font())
	omens_label.add_theme_font_size_override("normal_font_size", 16)
	omens_label.add_theme_color_override("default_color", FloorScene.OMEN_COLOR)
	safe.add_child(omens_label)
	var curse_icon := Art.tex(Art.HUD + "icon_curse.png")  # stands in for the word CURSED
	for i in RunState.run_cards.size():
		var id := RunState.run_cards[i]
		if i > 0:
			omens_label.add_text("   ")
		var cursed := Cards.kind(id) == "curse"
		var sigil := CardChoice.art(id) if Cards.kind(id) == "omen" else null
		if sigil != null:
			omens_label.add_image(sigil, 24, 24, FloorScene.OMEN_COLOR)
			omens_label.add_text(" ")
		elif cursed and curse_icon != null:
			omens_label.add_image(curse_icon, 26, 26)
			omens_label.add_text(" ")
		omens_label.add_text(("CURSED: " if cursed and curse_icon == null else "") + Cards.find(id)["name"])

	var dread := Art.tex(Art.HUD + "nightmare_overlay.png")
	if dread != null:
		m.nightmare_overlay = _hud_overlay(hud, "NightmareOverlay", dread)
	var warning_art := Art.tex(Art.HUD + "flip_warning_overlay.png")
	if warning_art != null:
		m.warning_overlay = _hud_overlay(hud, "WarningOverlay", warning_art)

	m.flash_rect = ColorRect.new()
	m.flash_rect.name = "FlipFlash"
	m.flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.flash_rect.color = Color(1, 1, 1, 0)
	hud.add_child(m.flash_rect)

	var overlays := CanvasLayer.new()
	overlays.name = "Overlays"
	overlays.layer = 10
	m.add_child(overlays)
	m.death_screen = DeathScreen.new()
	m.death_screen.name = "DeathScreen"
	m.death_screen.retry_pressed.connect(m._restart_game)
	m.death_screen.revive_pressed.connect(m._revive)
	overlays.add_child(m.death_screen)
	m.card_choice = CardChoice.new()
	m.card_choice.name = "CardChoice"
	m.card_choice.picked.connect(m._take_pick)
	overlays.add_child(m.card_choice)
	_build_pause_menu(overlays)


## Esc: the floor stops under a dark veil with RESUME and QUIT TO MENU (Esc and Q do the same). Quitting banks nothing:
## the floor replays when the run resumes.
func _build_pause_menu(overlays: CanvasLayer) -> void:
	var veil := ColorRect.new()
	veil.name = "PauseMenu"
	veil.color = Color(0.0, 0.0, 0.0, 0.72)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.visible = false
	overlays.add_child(veil)
	m.pause_menu = veil
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 14)
	veil.add_child(column)
	var paused_art := Art.tex(Art.HUD + "title_paused.png") if not RunState.is_versus() else null
	if paused_art != null:
		column.add_child(_plate_icon(paused_art, Vector2(400, 136)))
	else:
		var title := UiKit.text(column, "The Match Goes On" if RunState.is_versus() else "Paused", UiKit.Face.DISPLAY, 56,
				UiKit.BONE)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var quit := "LEAVE THE MATCH   [Q]" if RunState.is_versus() else "QUIT TO MENU   [Q]"
	if RunState.is_tutorial():
		quit = "SKIP THE TUTORIAL   [Q]"
	var entries := [["Resume", "RESUME   [ESC]", m._toggle_pause], ["Quit", quit, m._to_menu]]
	if TouchControls.active() and not RunState.is_versus():  # R twice's job, with no R key to press
		entries.insert(1, ["Restart", "RUN IT AGAIN" if RunState.is_one_floor() else "RESTART ACT %d" % m.rule.act, m._restart_from_pause])
	# The choices on a framed card (the UI kit's), RESUME the one lit in blood: what nearly everyone pauses for.
	var card := PanelContainer.new()
	card.name = "Card"
	card.add_theme_stylebox_override("panel", UiKit.panel_style(1.0, 48.0))  # the painted horned panel (29 Nov 2026)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(card)
	var choices := VBoxContainer.new()
	choices.add_theme_constant_override("separation", 12)
	card.add_child(choices)
	for entry: Array in entries:
		var button := Button.new()
		button.name = entry[0]
		# The word alone on the chip; its key on a keycap at the chip's right end (never "[ESC]" typed into it).
		button.text = TouchControls.strip_keys(entry[1]).strip_edges()
		button.custom_minimum_size.x = 340
		button.add_theme_font_override("font", UiKit.face(UiKit.Face.UI, 2))
		button.add_theme_font_size_override("font_size", 21)
		UiKit.chip(button, entry[0] == "Resume")
		var key := RegEx.create_from_string("\\[([^\\]]+)\\]").search(entry[1])
		if key != null and not TouchControls.active():
			var cap := UiKit.keycap(button, key.get_string(1))
			cap.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
			cap.offset_left = -cap.custom_minimum_size.x - 22.0
			cap.offset_right = -22.0
			cap.offset_top = -cap.custom_minimum_size.y * 0.5
			cap.offset_bottom = cap.custom_minimum_size.y * 0.5
		button.mouse_entered.connect(button.grab_focus)  # one highlight for the pointer and the keys
		button.pressed.connect(entry[2])
		choices.add_child(button)
	_pause_settings(choices)
	if not UiKit.painted():
		UiKit.corners(veil, card)
	column = choices  # the hint closes the card
	var hint := Label.new()
	hint.text = "R TWICE RUNS IT AGAIN FROM THE START" if RunState.is_one_floor() else "R TWICE RESTARTS THE ACT " + ("ON THE SAME MAZE" if RunState.run_season > 0 else "ON A NEW MAZE")  # a season's mazes hold (audit U-10)
	if RunState.is_versus():
		hint.text = "LEAVING ENDS THE MATCH FOR YOU BOTH"
	hint.visible = RunState.is_versus() or not TouchControls.active()  # a phone has RESTART above instead
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_override("font", UiKit.face(UiKit.Face.UI_LIGHT, 1))  # a caption (UiKit type system)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", UiKit.ASH)
	column.add_child(hint)


## Sound, look and the window on the pause card: nobody should quit a run to turn the music down (the title screen's
## SETTINGS has the rest). Each change is saved and applied at once.
func _pause_settings(column: VBoxContainer) -> void:
	UiKit.rule(column, 0.0, true)
	var grid := GridContainer.new()
	grid.name = "Settings"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	var unit := Vector2(0, 1)
	for row: Array in [["VOLUME", Settings.master, unit, func(at: float) -> void: Settings.master = at],
			["MUSIC", Settings.music, unit, func(at: float) -> void: Settings.music = at],
			["EFFECTS", Settings.sfx, unit, func(at: float) -> void: Settings.sfx = at],
			["LOOK SPEED", Settings.sensitivity, Settings.SENSITIVITY_RANGE, func(at: float) -> void: Settings.sensitivity = at]]:
		grid.add_child(_pause_word(row[0]))
		var slider := HSlider.new()
		slider.name = String(row[0]).to_pascal_case()
		slider.min_value = row[2].x
		slider.max_value = row[2].y
		slider.step = MainMenu.SETTING_STEP
		slider.value = row[1]
		slider.custom_minimum_size = Vector2(FloorScene.PAUSE_SLIDER_W, 26)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UiKit.style_slider(slider)
		var set_to: Callable = row[3]
		slider.value_changed.connect(func(at: float) -> void:
			set_to.call(at)
			Settings.save()
			Settings.apply())
		grid.add_child(slider)
	if not OS.has_feature("web") and not OS.has_feature("mobile"):  # as the title screen: a browser and a phone own it
		grid.add_child(_pause_word("FULLSCREEN"))
		var full := Button.new()
		full.name = "Fullscreen"
		full.toggle_mode = true
		full.button_pressed = Settings.fullscreen
		full.text = "ON" if Settings.fullscreen else "OFF"
		full.custom_minimum_size = Vector2(84, 30)
		full.size_flags_horizontal = Control.SIZE_SHRINK_END
		full.add_theme_font_override("font", DeathScreen.ui_font())
		full.add_theme_font_size_override("font_size", 15)
		UiKit.chip(full)
		full.mouse_entered.connect(full.grab_focus)
		full.toggled.connect(func(on: bool) -> void:
			full.text = "ON" if on else "OFF"
			Settings.fullscreen = on
			Settings.save()
			Settings.apply())
		grid.add_child(full)


func _pause_word(text: String) -> Label:
	var word := Label.new()
	word.text = text
	word.add_theme_font_override("font", UiKit.face(UiKit.Face.UI_LIGHT, 2))  # a setting's name: a caption beside its slider
	word.add_theme_font_size_override("font_size", 15)
	word.add_theme_color_override("font_color", Color(UiKit.BONE, 0.85))
	return word


## The key bar. VERSUS (plans/12) never pauses or restarts; the runner reads a map only in Easy; the Devil has its legs.
func _key_hints() -> Array:
	if RunState.is_hunt():
		return [["SPACE", "DODGE"], ["C", "LOOK BACK"], ["RMB", "BURN"]] + FloorScene.HINTS
	if not RunState.is_versus():
		return FloorScene.HINTS
	if not Versus.i_run():
		return [["WASD", "MOVE"], ["SHIFT", "CHARGE"], ["ESC", "MENU"]]
	var keys := [["WASD", "MOVE"], ["SHIFT", "SPRINT"], ["F", "FLASHLIGHT"], ["M", "MAP"], ["ESC", "MENU"]]
	return keys.filter(func(hint: Array) -> bool: return hint[0] != "M" or not Versus.hard)


func _hud_label(hud: Node, node_name: String, font_size: int, preset: Control.LayoutPreset, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.name = node_name
	label.set_anchors_preset(preset)
	label.horizontal_alignment = align
	label.add_theme_font_override("font", DeathScreen.ui_font())
	label.add_theme_font_size_override("font_size", font_size)
	hud.add_child(label)
	return label


## A minimap of this floor, for the sheet of the paper map: the real layout, boxes, circles, traps and landmarks.
func _new_map() -> Control:
	var map: Control = preload("res://scripts/minimap.gd").new()
	map.layout = m.layout
	map.fog_colors = m.fog_colors
	map.glow_colors = m.glow_colors
	map.box_opened = m.box_opened
	map.circles = m.circles
	map.traps = m.traps
	map.landmarks = m.landmarks
	map.crack_reveal = roundi(RunState.mod("crack_reveal", 0.0))
	return map


func _hud_image(hud: Node, node_name: String, texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(rect)
	return rect


## A full-screen glow painted on black (added, so the black vanishes), hidden until its moment.
func _hud_overlay(hud: CanvasLayer, node_name: String, texture: Texture2D) -> TextureRect:
	var overlay := _hud_image(hud, node_name, texture)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	overlay.material = additive
	overlay.visible = false
	return overlay


## The status plate (top right), icons instead of words: the floor count and its rule cards; the world and the
## clock, the flip; the keys (then the chest they open) and the shards. Each icon is the delivered images/hud/ art
## (assets/MISSING_ASSETS.md), else one of the menu's icons standing in.
func _build_status(hud: Node) -> void:
	var plate_art := Art.tex(Art.HUD + "hud_plate.png")
	if plate_art != null:
		var plate := _hud_image(hud, "Plate", plate_art)
		plate.modulate.a = 0.85
		_on_plate(plate, Vector4.ZERO)
	var rows := VBoxContainer.new()
	rows.name = "Status"
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.grow_horizontal = Control.GROW_DIRECTION_BEGIN  # a floor with many cards grows left, never off-screen
	hud.add_child(rows)
	_on_plate(rows, FloorScene.PLATE_INSET)
	var menu_icons := MainMenu.ART + "ui_icons.png"
	var death_icons := DeathScreen.ART + "gameover_icons.png"

	m.floor_label = _plate_label(20, UiKit.BONE)
	m.floor_label.text = "%d/%d" % [m.rule.floor_in_act, StageRule.FLOORS_PER_ACT]
	if RunState.is_daily():
		m.floor_label.text = "%d/%d" % [RunState.daily_floor, Daily.FLOORS]
	elif RunState.is_race():
		m.floor_label.text = "#%d" % RunState.race_week
	elif RunState.is_hunt():
		m.floor_label.text = "%d/%d" % [RunState.hunt_level, Moves.MAX_LEVEL]
	elif RunState.is_versus():
		m.floor_label.text = "%d/2" % Versus.round_number  # the match's round
	elif RunState.is_tutorial():
		m.floor_label.text = "0/%d" % StageRule.FLOORS_PER_ACT  # before the first floor
	elif m.rule.act == StageRule.ABYSS_ACT:
		m.floor_label.text = str(m.rule.floor_in_act)  # the depth
	var stairs := _hud_art("icon_floor.png", Art.cell(menu_icons, MainMenu.Icon.MAZE, MainMenu.ICON_CELL))
	var chips: Array = []  # the floor's rule cards (its opening flash names them)
	for id in RunState.floor_cards:
		var card := CardChoice.art(id)
		if card != null:
			chips.append(_plate_icon(card, FloorScene.CARD_CHIP))
	_plate_row(rows, [_plate_icon(stairs, Vector2.ONE * FloorScene.FLOOR_ICON), m.floor_label], chips)

	var hourglass := Art.cell(death_icons, DeathScreen.Icon.HOURGLASS, DeathScreen.ICON_CELL)
	m.world_icons.assign([_hud_art("icon_wake.png", hourglass), _hud_art("icon_nightmare.png", hourglass)])
	m.world_icon = _plate_icon(m.world_icons[FloorScene.WAKE], Vector2.ONE * FloorScene.PLATE_ICON)
	m.clock_label = _plate_label(28, Color.WHITE)
	# Red, and only while Flipping Time holds you (_update_hud): there is no flip button to show.
	m.flip_icon = _plate_icon(_hud_art("icon_flip.png", Art.cell(death_icons, DeathScreen.Icon.RETRY, DeathScreen.ICON_CELL)), Vector2.ONE * FloorScene.PLATE_ICON)
	m.flip_icon.modulate = FloorScene.FLIP_BLOCKED
	m.flip_icon.visible = false
	m.flip_label = _plate_label(22, UiKit.BONE)
	_plate_row(rows, [m.world_icon, m.clock_label], [m.flip_icon, m.flip_label])

	m.key_hud = KeyHud.new()
	m.key_hud.name = "Keys"
	m.key_hud.build(m.layout.sigils.size())
	var chest := _hud_art("icon_chest.png", Art.cell(menu_icons, MainMenu.Icon.CHEST, MainMenu.ICON_CELL))
	m.chest_icon = _plate_icon(chest, Vector2.ONE * FloorScene.PLATE_ICON)
	m.chest_icon.visible = false
	var gem := _hud_art("icon_shards.png", Art.cell(menu_icons, MainMenu.Icon.GEM, MainMenu.ICON_CELL))
	m.shard_label = _plate_label(24, FloorScene.SHARD_COLOR)
	_plate_row(rows, [m.key_hud, m.chest_icon], [_plate_icon(gem, Vector2.ONE * FloorScene.PLATE_ICON * 0.8), m.shard_label])


## Pins `control` to the status plate's rect (top right), shrunk by `inset` (left, top, right, bottom).
func _on_plate(control: Control, inset: Vector4) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	control.offset_left = -FloorScene.PLATE_MARGIN.x - FloorScene.PLATE_SIZE.x + inset.x
	control.offset_top = FloorScene.PLATE_MARGIN.y + inset.y
	control.offset_right = -FloorScene.PLATE_MARGIN.x - inset.z
	control.offset_bottom = FloorScene.PLATE_MARGIN.y + FloorScene.PLATE_SIZE.y - inset.w


## The delivered images/hud/<file>, else `stand_in` until it arrives.
func _hud_art(file: String, stand_in: Texture2D) -> Texture2D:
	var art := Art.tex(Art.HUD + file)
	return art if art != null else stand_in


## An icon on the status plate, kept to its own shape inside `side`.
func _plate_icon(texture: Texture2D, side: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = side
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## A number on the status plate, outlined so it reads over the plate's smoke.
func _plate_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", DeathScreen.ui_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 6)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


## One row of the status plate: `left` from its left edge, `right` against its right edge.
func _plate_row(rows: VBoxContainer, left: Array, right: Array) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	rows.add_child(row)
	for item: Control in left:
		row.add_child(item)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	for item: Control in right:
		row.add_child(item)


## The controls along the bottom: each key on a keycap (once the art exists), then what it does.
func _build_hints(hud: Node) -> void:
	var row := HBoxContainer.new()
	row.name = "Hints"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	row.offset_left = 24
	row.offset_top = -42
	row.offset_bottom = -10
	row.add_theme_constant_override("separation", 8)
	hud.add_child(row)
	# Taught by then (audit U-03): past HINTS_FLOORS cleared floors the strip stays down; the pause card still has it.
	row.visible = RunState.is_versus() or RunState.is_tutorial() or (RunState.is_hunt() and Hunt.clears < HINTS_FLOORS) or MetaState.stat("floors") < HINTS_FLOORS
	var cap := Art.tex(Art.HUD + "keycap.png")
	var wide_cap := Art.tex(Art.HUD + "keycap_wide.png")
	for hint: Array in _key_hints():
		var key: String = hint[0]
		var label := Label.new()
		label.text = key
		label.add_theme_font_override("font", DeathScreen.ui_font())
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", UiKit.BONE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if cap != null:
			var art := TextureRect.new()
			art.texture = wide_cap if key.length() > 1 else cap
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode = TextureRect.STRETCH_SCALE
			art.custom_minimum_size = Vector2(maxf(32.0, 13.0 * key.length() + 26.0), 32)
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			art.add_child(label)
			row.add_child(art)
		else:
			row.add_child(label)
		var word: String = "RUN IT AGAIN" if key == "R R" and RunState.is_one_floor() else hint[1]
		var icon := Art.cell(Art.HUD + "hint_icons.png", FloorScene.HINT_CELLS[word], 256) if FloorScene.HINT_CELLS.has(word) else null
		if icon != null:  # the icon instead of the word (user: HUD = icons + numbers)
			row.add_child(_plate_icon(icon, FloorScene.HINT_ICON))
			continue
		var action := Label.new()
		action.text = word + "   "
		action.add_theme_font_override("font", DeathScreen.ui_font())
		action.add_theme_font_size_override("font_size", 15)
		action.add_theme_color_override("font_color", FloorScene.QUIET_COLOR)
		action.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(action)


func _format_time(seconds: float) -> String:
	var total := int(seconds)
	@warning_ignore("integer_division")
	return "%d:%02d" % [total / 60, total % 60]


func _update_hud() -> void:
	# The paper map in your hands: the status plate steps back so the sheet's right edge reads (audit U-03).
	var reading := m.paper_map != null and m.paper_map.is_up()
	var step := m.get_process_delta_time() * 5.0
	for part: Array in [["Plate", 0.85], ["Status", 1.0]]:
		var node := m.get_node_or_null("HUD/Safe/" + String(part[0])) as CanvasItem
		if node != null:
			node.modulate.a = move_toward(node.modulate.a, 0.2 if reading else float(part[1]), step)
	m.clock_label.text = Race.format(m.elapsed) if RunState.is_one_floor() else _format_time(maxf(m.time_left, 0.0))
	m.clock_label.modulate = Color(1.0, 0.35, 0.3, 0.6 + 0.4 * absf(sin(m.elapsed * 6.0))) if m.panic else Color.WHITE
	# The flip icon shows only while Flipping Time holds you, red, with the seconds until your controls come back.
	m.flip_icon.visible = m.flip.forced_active
	m.flip_label.text = str(ceili(maxf(m.flip.forced_left, 0.0))) if m.flip.forced_active else ""
	var winded := m.rest_left > 0.0  # red, refilling over the rest
	stamina_bar.value = 1.0 - m.rest_left / m.feel.sprint_recover_time if winded else m.stamina
	stamina_bar.visible = m.stamina < 1.0
	stamina_bar.modulate = FloorScene.FLIP_BLOCKED if winded else Color.WHITE
	m.chest_icon.visible = m.exit_open
	open_prompt.visible = m._box_in_reach() >= 0
	if m.touch_controls != null:
		m.touch_controls.can_open = open_prompt.visible
	m.shard_label.text = str(MetaState.shards + m.floor_shards)
	if m.warning_label.visible:
		m.warning_label.text = "%s%d\nCONTROLS WILL INVERT" % [m.warning_words, maxi(ceili(m.flip.next_forced_in), 0)]
		m.warning_label.modulate.a = 0.55 + 0.45 * sin(m.elapsed * 18.0)


## Heartbeat inside heartbeat_tiles (louder as it closes), its breath inside DEVIL_NEAR_DISTANCE.
func _update_devil_audio() -> void:
	var d := m._devil_distance() if m.devil_active else 999
	if m.nightmare_overlay != null:
		m.nightmare_overlay.modulate.a = lerpf(FloorScene.NIGHTMARE_OVERLAY_ALPHA.y, FloorScene.NIGHTMARE_OVERLAY_ALPHA.x, clampf(float(d) / m.heartbeat_tiles, 0.0, 1.0))
	if d <= m.heartbeat_tiles:
		m.heartbeat_player.volume_db = lerpf(-4.0, -22.0, float(d) / m.heartbeat_tiles)
		if not m.heartbeat_player.playing:
			m.heartbeat_player.play()
			caption("HEARTBEAT, HE'S CLOSE", m.devil.global_position)
	elif m.heartbeat_player.playing:
		m.heartbeat_player.stop()
	var should_play := d <= FloorScene.DEVIL_NEAR_DISTANCE
	if should_play and not devil_approach_playing:
		m.devil_approach_player.play()
		devil_approach_playing = true
		caption("HIS FOOTSTEPS", m.devil.global_position)
	elif not should_play and devil_approach_playing:
		m.devil_approach_player.stop()
		devil_approach_playing = false


## Your breath, low unless you sprint (user, 20 Oct 2026): the calm loop at a walk, panting while you sprint, and that
## panting at the calm loop's level once you stop, while your breath comes back. Each fade takes feel.breath_fade_time.
func _update_breath(delta: float) -> void:
	var winded := m.stamina < 1.0
	var sprinting := winded and m.rest_left <= 0.0  # stamina only drains mid-sprint
	var low := db_to_linear(m.feel.breath_volume_db)
	var panting := db_to_linear(m.feel.breath_heavy_volume_db)
	var step := panting * delta / m.feel.breath_fade_time
	m.breath_calm.volume_linear = move_toward(m.breath_calm.volume_linear, 0.0 if winded else low, step)
	m.breath_heavy.volume_linear = move_toward(m.breath_heavy.volume_linear, (panting if sprinting else low) if winded else 0.0, step)


func _stop_tension_audio() -> void:
	for audio in [m.devil_approach_player, m.heartbeat_player, m.alarm_player, m.breath_calm, m.breath_heavy]:
		audio.stop()
	devil_approach_playing = false
	m.warning_label.visible = false
	if m.warning_overlay != null:
		m.warning_overlay.visible = false


## The caption line: bottom centre over a dark band, hidden until a cue speaks.
func _build_caption(hud: Node) -> void:
	caption_label = Label.new()
	caption_label.name = "Caption"
	caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	caption_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caption_label.offset_top = -128
	caption_label.offset_bottom = -92
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption_label.add_theme_font_override("font", DeathScreen.ui_font())
	caption_label.add_theme_font_size_override("font_size", 22)
	caption_label.add_theme_color_override("font_color", UiKit.BONE)
	caption_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	caption_label.add_theme_constant_override("outline_size", 5)
	var band := StyleBoxFlat.new()
	band.bg_color = Color(UiKit.INK, 0.72)
	band.set_corner_radius_all(3)
	band.content_margin_left = 18
	band.content_margin_right = 18
	caption_label.add_theme_stylebox_override("normal", band)
	caption_label.visible = false
	hud.add_child(caption_label)


## Shows "[WORDS · SIDE]" for CAPTION_TIME, the side worked out from where you look to `at` (none for Vector3.INF).
func caption(words: String, at := Vector3.INF) -> void:
	if not Settings.captions or caption_label == null:
		return
	var text := words
	if at != Vector3.INF and m.camera != null:
		var local := m.camera.global_transform.basis.inverse() * (at - m.camera.global_position)
		var angle := rad_to_deg(atan2(local.x, -local.z))
		text += "  ·  " + ("AHEAD" if absf(angle) < 45.0 else ("BEHIND" if absf(angle) > 135.0 else ("RIGHT" if angle > 0.0 else "LEFT")))
	caption_label.text = "[ %s ]" % text
	caption_label.visible = true
	caption_label.modulate.a = 1.0
	if _caption_fade != null:
		_caption_fade.kill()
	_caption_fade = m.create_tween()
	_caption_fade.tween_interval(CAPTION_TIME)
	_caption_fade.tween_property(caption_label, "modulate:a", 0.0, 0.4)
	_caption_fade.tween_callback(caption_label.hide)
