extends Control
## An act's ten floors (user, 29 Nov 2026: "when I click those acts I should get 10 floor animations"): a dashboard act
## tile opens this page over the lobby. The floors run as a winding road of medallions, F1-F5 left to right and F6-F10
## back, popping in one after another while the gold road lights up to where you are. The Sanctuary (F5) and the Gate
## (F10) are named; floors still ahead wear a small padlock; a floor's best medal this season sits under it. PLAY or
## CONTINUE when this is the act the big button plays. Built fresh on every open and freed on close; a locked act never
## opens it (MainMenu._act_refused says which act to clear first).

const FLOORS := StageRule.FLOORS_PER_ACT
const NODE := 92.0
const ROAD := Vector2(1040, 330)
const ROW_Y: Array[float] = [64.0, 250.0]
const COL_STEP := 208.0
const ROAD_W := 6.0
const STEP_IN := 0.06
const POP_TIME := 0.42
const ROAD_TIME := 0.8
const PULSE_TIME := 1.2
const FADE_TIME := 0.18
const LOCK := Vector2(30, 30)
const SPECIAL := {4: "SANCTUARY", 9: "THE GATE"}

var menu: MainMenu
var act := 1
var states: Array[String] = []
var _road_lit: Line2D
var _centres := PackedVector2Array()
var _closing := false


## Each floor of `act` as "done", "next" or "ahead": a cleared act is all done; the act your run is in is done up to
## the floor it waits on; the act PLAY starts begins at its first floor; any other act is all ahead.
static func floor_states(of_act: int) -> Array[String]:
	var out: Array[String] = []
	var here := -1
	var cleared := MetaState.act_cleared(of_act)
	if not cleared:
		if RunState.has_progress():
			if RunState.act() == of_act:
				here = RunState.current_floor - StageRule.act_start(of_act)
		elif MetaState.play_act() == of_act:
			here = 0
	for i in FLOORS:
		out.append("done" if cleared or (here >= 0 and i < here) else ("next" if i == here else "ahead"))
	return out


## True when the big PLAY button plays this act: CONTINUE its run, or PLAY its first floor.
static func plays(of_act: int) -> bool:
	if MetaState.act_cleared(of_act):
		return false
	return RunState.act() == of_act if RunState.has_progress() else MetaState.play_act() == of_act


func open(owner: MainMenu, which: int) -> void:
	menu = owner
	act = which
	name = "ActFloors"
	states = floor_states(act)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_backdrop()
	var back := menu._page_bar(self, "ACT %s  ·  %s" % [MainMenu.ROMAN[act - 1], StageRule.ACT_NAMES[act - 1].to_upper()])
	back.pressed.connect(close)
	_build_heading()
	var map := _build_map()
	var action := _build_action()
	menu._fence(self)
	(action if action != null else back as Control).grab_focus()
	_enter(map)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	if _closing:
		return
	_closing = true
	name = "ActFloorsClosing"  # a tile may open a fresh page while this one fades
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu._unfence()
	var tile := menu._campaign.get_node_or_null("Stars%d" % act) as Control
	if tile != null:
		tile.grab_focus()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(queue_free)


# --- Build ----------------------------------------------------------------------------------------------------------

## The act's own art behind everything (the dashboard never shows through), darkened where the road runs.
func _build_backdrop() -> void:
	var base := ColorRect.new()
	base.color = UiKit.INK
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	var path := MainMenu.ART + "act_%d.png" % act
	if ResourceLoader.exists(path):
		menu._image(self, load(path), TextureRect.STRETCH_KEEP_ASPECT_COVERED, true).modulate.a = 0.5
	var tint: Color = MainMenu.ACT_TINTS[act - 1]
	var wash := menu._gradient(Color(tint.darkened(0.7), 0.35), Color(UiKit.INK, 0.92), Vector2(0, 1))
	menu._image(self, wash, TextureRect.STRETCH_SCALE, true)


## The act's stars and its floors under the bar.
func _build_heading() -> void:
	var line := HBoxContainer.new()
	line.name = "Heading"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 14)
	line.set_anchors_preset(Control.PRESET_CENTER_TOP)
	line.offset_left = -ROAD.x * 0.5
	line.offset_right = ROAD.x * 0.5
	line.offset_top = MainMenu.PAGE_BAR_H + 18
	line.offset_bottom = MainMenu.PAGE_BAR_H + 50
	add_child(line)
	var stars := HBoxContainer.new()
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.add_theme_constant_override("separation", 2)
	line.add_child(stars)
	menu._stars(stars, MetaState.stars_of(act))
	var first := StageRule.act_start(act)
	var words := "CLEARED  ·  GATE FALLEN" if MetaState.act_cleared(act) else "FLOORS %d-%d" % [first, first + FLOORS - 1]
	var caption := menu._label(line, words, UiKit.TYPE_CAPTION, UiKit.GOLD if MetaState.act_cleared(act) else UiKit.ASH, menu._caption)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _build_map() -> Control:
	var map := Control.new()
	map.name = "Map"
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.set_anchors_preset(Control.PRESET_CENTER_TOP)
	map.offset_left = -ROAD.x * 0.5
	map.offset_right = ROAD.x * 0.5
	map.offset_top = MainMenu.PAGE_BAR_H + 84
	map.offset_bottom = MainMenu.PAGE_BAR_H + 84 + ROAD.y
	add_child(map)
	for i in FLOORS:
		var row := 0 if i < 5 else 1
		var col := i % 5 if row == 0 else 4 - i % 5
		_centres.append(Vector2(104 + col * COL_STEP, ROW_Y[row]))
	# The road: a faint track through all ten, and the gold one over it up to where you are.
	var track := Line2D.new()
	track.points = _centres
	track.width = ROAD_W
	track.default_color = Color(UiKit.BONE, 0.12)
	track.joint_mode = Line2D.LINE_JOINT_ROUND
	map.add_child(track)
	_road_lit = Line2D.new()
	_road_lit.name = "Road"
	_road_lit.width = ROAD_W
	_road_lit.default_color = Color(UiKit.GOLD, 0.85)
	_road_lit.joint_mode = Line2D.LINE_JOINT_ROUND
	_road_lit.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_road_lit.end_cap_mode = Line2D.LINE_CAP_ROUND
	map.add_child(_road_lit)
	for i in FLOORS:
		_floor_node(map, i)
	return map


## One floor's medallion: its number in a ring (gold done, blood next, faint ahead), a padlock on the ones ahead, the
## Sanctuary's and Gate's names, NEXT under where you are, and its best medal this season.
func _floor_node(map: Control, i: int) -> void:
	var state := states[i]
	var node := Control.new()
	node.name = "Floor%d" % (i + 1)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size = Vector2.ONE * NODE
	node.position = _centres[i] - node.size * 0.5
	node.pivot_offset = node.size * 0.5
	map.add_child(node)
	var ring_color: Color = {"done": UiKit.GOLD, "next": UiKit.BLOOD, "ahead": Color(UiKit.BONE, 0.2)}[state]
	if state == "next":  # a halo that breathes out from where you are
		var halo := _disc(node, Color.TRANSPARENT, ring_color, 3)
		halo.name = "Halo"
	var fill: Color = {"done": Color(0.17, 0.11, 0.03, 0.95), "next": Color(0.24, 0.03, 0.03, 0.96), "ahead": Color(UiKit.INK, 0.88)}[state]
	var disc := _disc(node, fill, ring_color, 4 if state != "ahead" else 2)
	disc.name = "Disc"
	if state == "next":
		var look := disc.get_theme_stylebox("panel") as StyleBoxFlat
		look.shadow_color = Color(UiKit.BLOOD, 0.55)
		look.shadow_size = 18
	elif state == "done":
		var look := disc.get_theme_stylebox("panel") as StyleBoxFlat
		look.shadow_color = Color(UiKit.GOLD, 0.25)
		look.shadow_size = 8
	var number_color: Color = {"done": UiKit.GOLD, "next": Color.WHITE, "ahead": Color(UiKit.DIM, 0.55)}[state]
	var number := menu._label(node, str(i + 1), 36, number_color)
	number.name = "Number"
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	menu._place(number, Vector2.ZERO, node.size)
	if state == "ahead":
		menu._padlock(node, Rect2(Vector2(NODE - LOCK.x + 4, NODE - LOCK.y + 2), LOCK))
	var words: String = SPECIAL.get(i, "")
	if state == "next":
		words = "NEXT" if words.is_empty() else "NEXT  ·  " + words
	if not words.is_empty():
		var caption := menu._label(node, words, UiKit.TYPE_CAPTION, UiKit.BLOOD if state == "next" else UiKit.GOLD if state == "done" else UiKit.ASH, menu._caption)
		caption.name = "Caption"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		menu._place(caption, Vector2(-50, NODE + 8), Vector2(NODE + 100, 0))
	if Season.current() > 0 and act <= StageRule.ACT_COUNT:
		var best := Season.best(StageRule.act_start(act) + i)
		if not best.is_empty():
			var pip := _disc(node, MainMenu.MEDAL_TINTS[best], UiKit.INK, 2)
			pip.name = "Medal"
			menu._place(pip, Vector2(NODE * 0.5 - 8, -10), Vector2(16, 16))


func _disc(parent: Control, fill: Color, edge: Color, width: int) -> Panel:
	var disc := Panel.new()
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := StyleBoxFlat.new()
	look.bg_color = fill
	look.border_color = edge
	look.set_border_width_all(width)
	look.set_corner_radius_all(roundi(NODE))
	look.anti_aliasing = true
	disc.add_theme_stylebox_override("panel", look)
	parent.add_child(disc)
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	disc.pivot_offset = parent.size * 0.5
	return disc


## PLAY / CONTINUE when the big button plays this act, else a line saying why not.
func _build_action() -> Button:
	if plays(act):
		var button := Button.new()
		button.name = "PlayAct"
		button.text = "CONTINUE" if RunState.has_progress() else "PLAY"
		button.custom_minimum_size = Vector2(340, 64)
		button.add_theme_font_size_override("font_size", 26)
		_bottom(button, 64)  # placed and sized first: the chip's plate is cut to the button's size
		UiKit.chip(button, true)
		button.pressed.connect(menu._play_now)
		menu._hoverable(button)
		return button
	var words := "THE GATE HAS FALLEN  ·  THIS ACT IS DONE"
	if not MetaState.act_cleared(act):
		words = "YOUR RUN WAITS IN ACT %s" % MainMenu.ROMAN[RunState.act() - 1] if RunState.has_progress() else "PLAY ACT %s FIRST" % MainMenu.ROMAN[MetaState.play_act() - 1]
	var line := menu._label(self, words, UiKit.TYPE_CAPTION, UiKit.GOLD if MetaState.act_cleared(act) else UiKit.ASH, menu._caption)
	line.name = "Status"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bottom(line, 24)
	return null


func _bottom(node: Control, height: float) -> void:
	if node.get_parent() == null:
		add_child(node)
	node.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	node.offset_left = -180
	node.offset_right = 180
	node.offset_bottom = -54
	node.offset_top = -54 - height


# --- Motion ---------------------------------------------------------------------------------------------------------

## The page fades up; the medallions pop in one after another along the road, which lights gold behind them to where
## you are; then the floor you're on starts breathing. Reduce Motion: a short fade, everything in place.
func _enter(map: Control) -> void:
	modulate.a = 0.0
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, FADE_TIME)
	var lit_to := _lit_to()
	if Settings.reduce_motion:
		_light_road(lit_to)
		return
	_light_road(0.0)
	for i in FLOORS:
		var node := map.get_node("Floor%d" % (i + 1)) as Control
		node.scale = Vector2.ONE * 0.3
		node.modulate.a = 0.0
		var delay := 0.1 + i * STEP_IN
		tween.tween_property(node, "scale", Vector2.ONE, POP_TIME).set_delay(delay).set_trans(Tween.TRANS_BACK)
		tween.tween_property(node, "modulate:a", 1.0, 0.2).set_delay(delay)
	tween.tween_method(_light_road, 0.0, lit_to, ROAD_TIME * maxf(lit_to, 1.0) / (FLOORS - 1)).set_delay(0.2) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var here := states.find("next")
	if here >= 0:
		tween.tween_callback(_breathe.bind(map.get_node("Floor%d/Halo" % (here + 1)) as Control)).set_delay(0.1 + FLOORS * STEP_IN + POP_TIME)


## How far along the road (in floors from the first) the gold runs: to the floor you're on, or the whole act once done.
func _lit_to() -> float:
	var here := states.find("next")
	if here >= 0:
		return float(here)
	return float(FLOORS - 1) if states.count("done") == FLOORS else 0.0


func _light_road(t: float) -> void:
	var points := PackedVector2Array()
	if t > 0.0:
		var whole := int(t)
		for i in mini(whole + 1, FLOORS):
			points.append(_centres[i])
		if whole + 1 < FLOORS and t > whole:
			points.append(_centres[whole].lerp(_centres[whole + 1], t - whole))
	_road_lit.points = points


func _breathe(halo: Control) -> void:
	if halo == null or not is_instance_valid(halo):
		return
	var tween := halo.create_tween().set_loops()
	tween.tween_property(halo, "scale", Vector2.ONE * 1.32, PULSE_TIME).from(Vector2.ONE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(halo, "modulate:a", 0.0, PULSE_TIME).from(0.8)
