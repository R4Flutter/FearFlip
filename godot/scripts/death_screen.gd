class_name DeathScreen
extends Control
## Death screen (plans/05 §3.8): what killed you and the rule that beats it, how close you were,
## then TRY AGAIN (a new run from the act's first floor, plans/06, or its Sanctuary once you've reached it,
## plans/10 §4) or REVIVE (back to the last safe circle you used; a rewarded ad first where the page has an ad SDK, Ads).
## Impact first (red flash, glass cracks, shake), then GAME OVER slams down and the choices rise.
## Art: assets/images/menu/ (shares the dashboard's frames, demon and sweep shader).

signal retry_pressed
signal revive_pressed

const ART := "res://assets/images/menu/"
const MENU_SCENE := "res://scenes/main_menu.tscn"
const GLASS_SFX := "res://assets/audio/glass_break.mp3"
const HEART_SFX := "res://assets/audio/sfx_heartbeat.mp3"
const VIEW := Vector2(1280, 720)
const TITLE_H := 124.0
const TITLE_TOP := 62.0
const TITLE_SPLIT := 0.513  # x fraction of gameover_title.png between GAME and OVER
const BUTTON_SIZE := Vector2(340, 110)
const BUTTON_TOP := 420.0
## The rows (user, 29 Nov 2026: "lots of small text makes it ugly"; references Resident Evil Requiem and Phantom
## Blade Zero on interfaceingame.com): ONE hero (GAME OVER), the cause as a quiet tracked line under it (never a second
## headline), the Voice, the numbers as tiles, the lesson as a tip. Each row has one face (UiKit type system).
const CAUSE_TOP := 194.0
const VOICE_TOP := 226.0
const STATS_TOP := 270.0
const STAT_W := 200.0
const STAT_H := 76.0
const RULE_TOP := 360.0
const FOOTER_SIDE := 48.0
const FOOTER_BOTTOM := 24.0
const COUNT_TIME := 0.8
const BUTTON_GAP := 30.0
const ICON_CELL := 160
enum Icon { HEART, RETRY, HOME, SKULL, AD, HOURGLASS }

const DIM_ALPHA := 0.8
const CRACK_ALPHA := 0.3
const DEMON_ALPHA := 0.5
const HOVER_SCALE := 1.06
const FOCUS_TIME := 0.18
const LEAVE_TIME := 0.25
const GOLD := Color(1.0, 0.78, 0.3)
const SPENT := Color(0.4, 0.4, 0.42)
## Unfinished business (plans/06 E5) sits under the menu link: what this run banked, the unlock bar,
## and how far the next shortcut is.
const BUSINESS_TOP := 640.0
const UNLOCK_BAR_SIZE := Vector2(320, 4)

var _stage: Control
var _dim: ColorRect
var _flash: ColorRect
var _cracks: TextureRect
var _demon: TextureRect
var _pool: TextureRect
var _title: Control
var _over: TextureRect
var _cause: Label
var _rule: Label
## The Voice's line (Lore.voice), in the lore face under the numbers.
var _detail: Label
## How close you were, as tiles: [figure, caption] each (main.gd builds them per mode).
var _stats: HBoxContainer
var _stat_values: Array = []
var _retry: Button
var _retry_sub: Label
var _revive: Button
var _revive_sub: Label
var _heart: TextureRect
var _menu: Button
## The bottom bar: every way out as a keycap and its word (R TRY AGAIN, V REVIVE, ESC MAIN MENU, C COPY RESULT).
var _footer: HBoxContainer
var _revive_hint: Button
## A Daily's result line (plans/06 F1), copied to the clipboard for pasting anywhere.
var _share: Button
var _share_text := ""
var _business_box: VBoxContainer
var _business: Label
var _unlock_bar: ProgressBar
var _glass: AudioStreamPlayer
var _heartbeat: AudioStreamPlayer
var _additive: CanvasItemMaterial
var _icons: Texture2D
var _font: Font
var _leaving := false
## REVIVE's ad is loading or playing: every key waits (an R restart under it would put the ad over the new run).
var _waiting_ad := false


## Long enough for a dodge pressed too late (hold_focus).
const DODGE_GUARD := 0.9


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ui_font()
	_icons = load(ART + "gameover_icons.png")
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_dim = _rect(Color(0.05, 0.0, 0.01, 0.0))
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)  # the 1280x720 design space, centred at _home()
	add_child(_stage)
	# Both painted on black and added on: the black vanishes.
	# The burst covers the whole screen (a phone wider than 16:9, a taller tablet): at VIEW's size its edges showed.
	var screen := get_viewport_rect().size
	var cover := VIEW * maxf(maxf(screen.x / VIEW.x, screen.y / VIEW.y), 1.0)
	_cracks = _image(_stage, load(ART + "gameover_cracks.png"), (VIEW - cover) * 0.5, cover)
	_cracks.pivot_offset = cover * 0.5
	_cracks.material = _additive
	_demon = _image(_stage, load(ART + "menu_demon.png"), Vector2(320, -40), Vector2(640, 427))
	_demon.material = _additive
	_demon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# A dark pool behind the words so the burst never fights the text.
	var pool := GradientTexture2D.new()
	pool.fill = GradientTexture2D.FILL_RADIAL
	pool.fill_from = Vector2(0.5, 0.5)
	pool.fill_to = Vector2(0.5, 0.0)
	pool.gradient = Gradient.new()
	pool.gradient.set_color(0, Color(0, 0, 0, 0.85))
	pool.gradient.set_color(1, Color(0, 0, 0, 0))
	_pool = _image(_stage, pool, Vector2(90, 40), Vector2(1100, 640))
	_pool.stretch_mode = TextureRect.STRETCH_SCALE
	_build_title()
	_build_text()
	_retry = _big_button(load(ART + "ui_play_button.png"), Icon.RETRY, "TRY AGAIN", "NEW RUN  ·  [R]", 0)
	_retry_sub = _retry.get_node("Content/Sub")
	_revive = _big_button(load(ART + "ui_revive_button.png"), Icon.HEART, "REVIVE", "", 1)
	_revive_sub = _revive.get_node("Content/Sub")
	_heart = _revive.get_node("Content/Line/Icon")
	_retry.pressed.connect(_leave.bind(false))
	_revive.pressed.connect(_leave.bind(true))
	_build_footer()
	_build_business()
	_flash = _rect(Color(1, 0.1, 0.05, 0.0))
	_glass = _sound(GLASS_SFX, -4.0)
	_heartbeat = _sound(HEART_SFX, -8.0)
	_loops()
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and _waiting_ad:
		accept_event()
	if not visible or _leaving:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V and not _revive.disabled:
			_leave(true)
			accept_event()
		elif event.keycode == KEY_ESCAPE:
			_to_menu()
			accept_event()
		elif event.keycode == KEY_C and _share.visible:
			_copy_result()
			accept_event()


func show_death(title: String, rule: String, detail: String, revive_text: String, can_revive: bool,
		retry_text := "NEW RUN  ·  [R]", business := "", share := "", stats: Array = []) -> void:
	_share_text = share
	_share.visible = not share.is_empty()
	_hint_words(_share, "COPY RESULT")
	_revive_hint.visible = can_revive
	_cause.text = title
	_rule.text = rule
	_detail.text = "“%s”" % detail if not detail.is_empty() else ""
	_fill_stats(stats)
	_business.text = business
	# The strip grows upward from the bottom edge, so extra lines (season, news) never run off the screen.
	_business_box.reset_size()
	var strip := _business_box.get_combined_minimum_size()
	_business_box.size = Vector2(maxf(strip.x, UNLOCK_BAR_SIZE.x), strip.y)
	# Bottom right, across from the footer's keys: what the run banked is a footnote, not a headline.
	_business_box.position = Vector2(VIEW.x - FOOTER_SIDE - _business_box.size.x, VIEW.y - FOOTER_BOTTOM - strip.y)
	_unlock_bar.value = MetaState.unlock_progress()
	# The keys live in the footer's keycaps (Resident Evil's footer, not "[R]" typed into a line): the line under a
	# plate only says where it takes you.
	_retry_sub.text = TouchControls.strip_keys(retry_text).strip_edges().trim_suffix("·").strip_edges()
	_revive_sub.text = TouchControls.strip_keys(revive_text).strip_edges().trim_suffix("·").strip_edges()
	_revive.disabled = not can_revive
	_stage.position = _home()
	_revive.modulate = Color.WHITE if can_revive else SPENT
	# A revive that can't run is hidden, not greyed (audit U-04, 29 Nov 2026): TRY AGAIN stands alone, centred.
	_revive.visible = can_revive
	_retry.position.x = VIEW.x * 0.5 - BUTTON_SIZE.x - BUTTON_GAP * 0.5 if can_revive else (VIEW.x - BUTTON_SIZE.x) * 0.5
	_heart.texture = _icon(Icon.AD if can_revive and Ads.on_page() else Icon.HEART)  # says it costs an ad
	_leaving = false
	visible = true
	_retry.grab_focus()
	_impact()


## TRY AGAIN takes the focus (so Space or A presses it) only `seconds` from now: the Hunt's Dodge is the same key.
func hold_focus(seconds: float) -> void:
	_retry.release_focus()
	get_tree().create_timer(seconds, true, false, true).timeout.connect(func() -> void:
		if visible and not _leaving and get_viewport().gui_get_focus_owner() == null:
			_retry.grab_focus())


# --- Motion -----------------------------------------------------------------------------------

func _copy_result() -> void:
	Daily.copy(_share_text)
	_hint_words(_share, "COPIED")


## The hit, then the verdict, then the way back. Seen every death, so it's over in ~1.5 s.
func _impact() -> void:
	_glass.play()
	var tween := _retarget(self)
	_flash.color.a = Settings.flash(0.65)
	tween.tween_property(_flash, "color:a", 0.0, 0.45)
	tween.tween_property(_dim, "color:a", DIM_ALPHA, 0.6).from(0.0)
	tween.tween_property(_pool, "modulate:a", 1.0, 0.6).from(0.0).set_delay(0.25)
	tween.tween_property(_cracks, "scale", Vector2.ONE, 0.18).from(Vector2.ONE * 1.3)
	tween.tween_property(_cracks, "modulate:a", CRACK_ALPHA, 0.9).from(1.0).set_delay(0.1)
	tween.tween_property(_demon, "modulate:a", DEMON_ALPHA, 1.2).from(0.0).set_delay(0.3)
	_shake(12.0, 0.3)

	_title.modulate.a = 0.0
	tween.tween_property(_title, "modulate:a", 1.0, 0.15).set_delay(0.35)
	tween.tween_property(_title, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * 1.8).set_delay(0.35).set_ease(Tween.EASE_IN)
	tween.tween_callback(_shake.bind(8.0, 0.25)).set_delay(0.65)

	# The verdict lands like a stamp (in, big, settles), the lesson types out, then each number rises and counts up.
	var verdict := _cause.get_parent() as Control
	verdict.pivot_offset = verdict.size * 0.5
	verdict.modulate.a = 0.0
	tween.tween_property(verdict, "modulate:a", 1.0, 0.2).set_delay(0.7)
	if not Settings.reduce_motion:
		tween.tween_property(verdict, "scale", Vector2.ONE, 0.35).from(Vector2.ONE * 1.25).set_delay(0.7)
	_rule.modulate.a = 0.0
	tween.tween_property(_rule, "modulate:a", 1.0, 0.3).set_delay(0.85)
	tween.tween_property(_rule, "visible_ratio", 1.0, 0.6).from(0.0).set_delay(0.85).set_trans(Tween.TRANS_LINEAR)
	var delay := 0.95
	for tile: Control in _stats.get_children():
		tile.modulate.a = 0.0
		tween.tween_property(tile, "modulate:a", 1.0, 0.3).set_delay(delay)
		if not Settings.reduce_motion and tile.get_child_count() > 0:
			var body: Control = tile.get_child(0)
			tween.tween_property(body, "position:y", 0.0, 0.45).from(18.0).set_delay(delay).set_trans(Tween.TRANS_BACK)
		delay += 0.07
	for entry: Array in _stat_values:
		_count_up(entry[0], entry[1], entry[2], 1.0)
	_detail.modulate.a = 0.0
	tween.tween_property(_detail, "modulate:a", 1.0, 0.5).set_delay(1.25)

	delay = 1.1
	for button: Button in [_retry, _revive]:
		button.scale = Vector2.ONE
		var content: Control = button.get_node("Content")
		content.modulate.a = 0.0
		tween.tween_property(content, "modulate:a", 1.0, 0.3).set_delay(delay)
		tween.tween_property(content, "position:y", 0.0, 0.55).from(60.0).set_delay(delay).set_trans(Tween.TRANS_BACK)
		delay += 0.1
	if not _revive.disabled:
		tween.tween_callback(_heartbeat.play).set_delay(delay)
	for node: Control in [_footer, _business_box]:
		node.modulate.a = 0.0
		tween.tween_property(node, "modulate:a", 1.0, 0.4).set_delay(delay)


## Ambient loops, built once: REVIVE beats like a heart, the retry arrow turns, OVER flickers,
## the demon breathes. They idle harmlessly while the screen is hidden.
func _loops() -> void:
	var beat := _revive.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	for step: Vector2 in [Vector2(1.05, 0.11), Vector2(1.0, 0.13), Vector2(1.03, 0.1), Vector2(1.0, 0.22)]:
		beat.tween_property(_heart, "scale", Vector2.ONE * (1.0 + (step.x - 1.0) * 4.0), step.y)
		beat.parallel().tween_property(_revive.get_node("Content"), "scale", Vector2.ONE * step.x, step.y)
	beat.tween_interval(0.8)
	var arrow: Control = _retry.get_node("Content/Line/Icon")
	var turn := arrow.create_tween().set_loops()
	turn.tween_property(arrow, "rotation", TAU, 4.0).from(0.0)
	var flicker := _over.create_tween().set_loops()
	flicker.tween_interval(2.4)
	for alpha: float in [0.35, 1.0, 0.6, 1.0]:
		flicker.tween_property(_over, "modulate:a", alpha, 0.05)
	var breath := _demon.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_demon.pivot_offset = _demon.size * 0.5
	breath.tween_property(_demon, "scale", Vector2.ONE * 1.04, 3.0)
	breath.tween_property(_demon, "scale", Vector2.ONE, 3.0)


func _leave(revive: bool) -> void:
	if _leaving or (revive and _revive.disabled):
		return
	_leaving = true
	if revive and Ads.on_page():
		_waiting_ad = true
		_revive_sub.text = "LOADING AD..."
		Ads.rewarded(_after_ad)
	else:
		_go(revive)


## The ad's answer: watched (or no ads after all: Basic Launch) revives; nothing to show keeps the revive for another
## try; an ad blocker closes REVIVE and says why (CrazyGames: never a reward button that does nothing).
func _after_ad(result: int) -> void:
	_waiting_ad = false
	if result == Ads.WATCHED or result == Ads.OFF:
		_go(true)
		return
	_leaving = false
	_revive_sub.text = "TURN OFF THE AD BLOCKER TO REVIVE" if result == Ads.BLOCKED else "NO AD RIGHT NOW  ·  TRY AGAIN SOON"
	_revive.disabled = result == Ads.BLOCKED
	_revive.modulate = SPENT if _revive.disabled else Color.WHITE


## Answer the press visually, then hand over: revive bursts gold, retry pulls the cracks back.
func _go(revive: bool) -> void:
	var tween := _retarget(self)
	if revive:
		_flash.color = Color(GOLD, 0.0)
		tween.tween_property(_flash, "color:a", Settings.flash(0.6), LEAVE_TIME)
		_heart.pivot_offset = _heart.size * 0.5
		tween.tween_property(_heart, "scale", Vector2.ONE * 3.0, LEAVE_TIME)
	else:
		tween.tween_property(_cracks, "scale", Vector2.ONE * 1.4, LEAVE_TIME).set_ease(Tween.EASE_IN)
		tween.tween_property(_cracks, "modulate:a", 0.0, LEAVE_TIME)
		tween.tween_property(_dim, "color:a", 1.0, LEAVE_TIME)
	await tween.finished
	_flash.color.a = 0.0
	_heart.scale = Vector2.ONE
	(revive_pressed if revive else retry_pressed).emit()


func _to_menu() -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().paused = false
	var tween := _retarget(self)
	tween.tween_property(_dim, "color:a", 1.0, LEAVE_TIME)
	await tween.finished
	get_tree().change_scene_to_file(MENU_SCENE)


func _shake(strength: float, time: float) -> void:
	if Settings.reduce_motion:
		return
	const STEPS := 6
	var tween := _retarget(_stage).set_parallel(false)
	for i in STEPS:
		var jolt := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength * (1.0 - float(i) / STEPS)
		tween.tween_property(_stage, "position", _home() + jolt, time / (STEPS + 1))
	tween.tween_property(_stage, "position", _home(), time / (STEPS + 1))


## Where the design space rests: centred, so a phone wider than 16:9 (or a taller tablet) keeps it in the middle.
func _home() -> Vector2:
	return (get_viewport_rect().size - VIEW) * 0.5


func _grow(node: Control, on: bool) -> void:
	_retarget(node).tween_property(node, "scale", Vector2.ONE * (HOVER_SCALE if on else 1.0), FOCUS_TIME)


func _retarget(node: Node) -> Tween:
	if node.has_meta("tween"):
		(node.get_meta("tween") as Tween).kill()
	var tween := node.create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	node.set_meta("tween", tween)
	return tween


# --- Build ------------------------------------------------------------------------------------

## gameover_title.png split at the gap, so OVER can flicker on its own.
func _build_title() -> void:
	var texture: Texture2D = load(ART + "gameover_title.png")
	var width := TITLE_H * texture.get_width() / texture.get_height()
	_title = Control.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.position = Vector2((VIEW.x - width) * 0.5, TITLE_TOP)
	_title.size = Vector2(width, TITLE_H)
	_title.pivot_offset = _title.size * 0.5
	_stage.add_child(_title)
	var split := roundf(texture.get_width() * TITLE_SPLIT)
	_image(_title, _atlas(texture, Rect2(0, 0, split, texture.get_height())), Vector2.ZERO,
			Vector2(width * TITLE_SPLIT, TITLE_H))
	_over = _image(_title, _atlas(texture, Rect2(split, 0, texture.get_width() - split, texture.get_height())),
			Vector2(width * TITLE_SPLIT, 0), Vector2(width * (1.0 - TITLE_SPLIT), TITLE_H))


func _build_text() -> void:
	# The cause, under GAME OVER: small, widely tracked caps between two fading hairlines (RE Requiem's title rhythm).
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.position = Vector2(0, CAUSE_TOP)
	row.size = Vector2(VIEW.x, 26)
	_stage.add_child(row)
	row.add_child(_side_rule(false))
	_cause = UiKit.text(row, "", UiKit.Face.UI, 18, UiKit.BLOOD, 7)
	_cause.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_side_rule(true))
	_rule = UiKit.text(_stage, "", UiKit.Face.UI_LIGHT, 16, Color(UiKit.BONE, 0.8), 1)
	_rule.position = Vector2(260, RULE_TOP)
	_rule.size = Vector2(VIEW.x - 520, 0)
	_stats = HBoxContainer.new()
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats.alignment = BoxContainer.ALIGNMENT_CENTER
	_stats.add_theme_constant_override("separation", 0)
	_stats.position = Vector2(0, STATS_TOP)
	_stats.size = Vector2(VIEW.x, STAT_H)
	_stage.add_child(_stats)
	_detail = UiKit.text(_stage, "", UiKit.Face.LORE, UiKit.TYPE_BODY + 2, Color(UiKit.GOLD, 0.9))
	_detail.position = Vector2(200, VOICE_TOP)
	_detail.size = Vector2(VIEW.x - 400, 0)
	for label: Label in [_rule, _detail]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## The numbers as tiles: a big figure over a quiet caption, brass hairlines between them. A figure that starts with a
## whole number ("374 M", "3 / 10") counts up to it.
func _fill_stats(stats: Array) -> void:
	for child in _stats.get_children():
		_stats.remove_child(child)
		child.queue_free()
	_stat_values.clear()
	for i in stats.size():
		if i > 0:
			var rule := TextureRect.new()
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rule.texture = _hairline()
			rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rule.stretch_mode = TextureRect.STRETCH_SCALE
			rule.custom_minimum_size = Vector2(2, STAT_H - 14)
			rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_stats.add_child(rule)
		var tile := Control.new()
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.custom_minimum_size = Vector2(STAT_W, STAT_H)
		_stats.add_child(tile)
		var body := VBoxContainer.new()  # what rises in; the tile holds its place in the row
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.alignment = BoxContainer.ALIGNMENT_CENTER
		body.add_theme_constant_override("separation", -2)
		body.size = Vector2(STAT_W, STAT_H)
		tile.add_child(body)
		var figure := UiKit.text(body, str(stats[i][0]), UiKit.Face.UI, UiKit.TYPE_NUMBER, UiKit.BONE)
		figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		figure.set_meta("final", figure.text)  # what it counts up to
		var caption := UiKit.text(body, str(stats[i][1]), UiKit.Face.UI_LIGHT, UiKit.TYPE_CAPTION, UiKit.ASH, 2)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var lead := RegEx.create_from_string("^(\\d+)(.*)$").search(figure.text)
		if lead != null:
			_stat_values.append([figure, int(lead.get_string(1)), lead.get_string(2)])


func _count_up(label: Label, target: int, rest: String, delay: float) -> void:
	if Settings.reduce_motion or target <= 1:
		label.text = str(target) + rest
		return
	label.text = "0" + rest
	var tween := label.create_tween()
	tween.tween_interval(delay)
	tween.tween_method(func(v: float) -> void: label.text = str(roundi(v)) + rest, 0.0, float(target), COUNT_TIME) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	label.pivot_offset = label.size * 0.5
	tween.tween_property(label, "scale", Vector2.ONE * 1.08, 0.08)
	tween.tween_property(label, "scale", Vector2.ONE, 0.14)


## A horizontal hairline beside the cause, fading out away from the words.
func _side_rule(right: bool) -> TextureRect:
	var line := GradientTexture2D.new()
	line.width = 120
	line.height = 2
	line.gradient = Gradient.new()
	line.gradient.set_color(0, Color(UiKit.BLOOD, 0.7) if right else Color(UiKit.BLOOD, 0.0))
	line.gradient.set_color(1, Color(UiKit.BLOOD, 0.0) if right else Color(UiKit.BLOOD, 0.7))
	var rect := TextureRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture = line
	rect.custom_minimum_size = Vector2(120, 2)
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return rect


## A vertical brass hairline that fades out at both ends.
func _hairline() -> Texture2D:
	var line := GradientTexture2D.new()
	line.width = 2
	line.height = 64
	line.fill_from = Vector2(0.5, 0.0)
	line.fill_to = Vector2(0.5, 1.0)
	line.gradient = Gradient.new()
	line.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	line.gradient.colors = PackedColorArray([Color(UiKit.BRASS, 0.0), Color(UiKit.BRASS, 0.6), Color(UiKit.BRASS, 0.0)])
	return line


## Every figure as one line ("374 M TO THE EXIT  ·  3 / 10 FLOOR"), for tests and anything that wants it as text.
func stat_text() -> String:
	var parts: Array[String] = []
	for tile in _stats.get_children():
		var labels := tile.find_children("*", "Label", true, false)
		if labels.size() == 2:
			parts.append("%s %s" % [labels[0].get_meta("final"), (labels[1] as Label).text])
	return "  ·  ".join(parts)


## A framed art button: icon + title + hint centred on the panel; hover grows it, focus follows the mouse.
func _big_button(art: Texture2D, icon: Icon, title: String, sub: String, slot: int) -> Button:
	var button := Button.new()
	button.flat = true
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.position = Vector2(VIEW.x * 0.5 - BUTTON_SIZE.x - BUTTON_GAP * 0.5 + slot * (BUTTON_SIZE.x + BUTTON_GAP), BUTTON_TOP)
	button.size = BUTTON_SIZE
	button.pivot_offset = BUTTON_SIZE * 0.5
	_stage.add_child(button)
	var content := Control.new()
	content.name = "Content"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.pivot_offset = BUTTON_SIZE * 0.5
	button.add_child(content)
	var panel := _image(content, art, Vector2.ZERO, BUTTON_SIZE)
	var sweep := ShaderMaterial.new()
	sweep.shader = Shader.new()
	sweep.shader.code = MainMenu.SWEEP_SHADER
	panel.material = sweep
	var line := HBoxContainer.new()
	line.name = "Line"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 12)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	# The panel's glowing middle sits above the art's centre (spikes hang below): lift the words onto it, as PLAY does.
	line.offset_top = -MainMenu.PLAY_WORDS_LIFT
	line.offset_bottom = -MainMenu.PLAY_WORDS_LIFT
	content.add_child(line)
	var glyph := _image(line, _icon(icon), Vector2.ZERO, Vector2.ZERO)
	glyph.name = "Icon"
	glyph.custom_minimum_size = Vector2(44, 44)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	glyph.pivot_offset = Vector2(22, 22)
	# The plate holds one thing: the action (user, 29 Nov 2026: a small sub line inside it ran off its glow and read
	# as clutter). Its context ("NEW RUN · ACT 1 · [R]") sits under the plate, on the dark, where it can be read.
	var word := UiKit.text(line, title, UiKit.Face.UI, 32, Color.WHITE, 1)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var hint := UiKit.text(content, sub, UiKit.Face.UI_LIGHT, UiKit.TYPE_CAPTION + 1, UiKit.BONE, 2)
	hint.name = "Sub"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, BUTTON_SIZE.y - 6)
	hint.size = Vector2(BUTTON_SIZE.x, 0)
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(_grow.bind(button, true))
	button.focus_exited.connect(_grow.bind(button, false))
	return button


## The footer, bottom left: each way out as its keycap and a word, clickable (and tappable: a phone gets the words
## alone, at a fingertip's height). The references (Resident Evil Requiem, Phantom Blade Zero) keep keys here and
## nowhere else.
func _build_footer() -> void:
	_footer = HBoxContainer.new()
	_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer.add_theme_constant_override("separation", 26)
	_footer.position = Vector2(FOOTER_SIDE - 6.0, VIEW.y - FOOTER_BOTTOM - 40.0)
	_stage.add_child(_footer)
	_hint("R", "TRY AGAIN").pressed.connect(_leave.bind(false))
	_revive_hint = _hint("V", "REVIVE")
	_revive_hint.pressed.connect(_leave.bind(true))
	_menu = _hint("ESC", "MAIN MENU")
	_menu.pressed.connect(_to_menu)
	_share = _hint("C", "COPY RESULT")
	_share.pressed.connect(_copy_result)
	_share.visible = false


func _hint(key: String, words: String) -> Button:
	var button := Button.new()
	button.flat = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_footer.add_child(button)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 10)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(line)
	if not TouchControls.active():
		# keycap.png's plate fills only the middle ~60% of its square: drawn at 30 px it was a sliver, so it gets room.
		var cap := UiKit.keycap(line, key)
		cap.custom_minimum_size = Vector2(maxf(52.0, 15.0 * key.length() + 34.0), 46)
		var letter := cap.get_child(0) as Label
		letter.add_theme_font_override("font", UiKit.face(UiKit.Face.UI))
		letter.add_theme_font_size_override("font_size", 15)
	var label := UiKit.text(line, words, UiKit.Face.UI, 16, UiKit.BONE, 2)
	label.name = "Words"
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_FILL
	var fit := func() -> void: button.custom_minimum_size = Vector2(line.get_combined_minimum_size().x,
			TouchControls.TAP_HEIGHT if TouchControls.active() else 46.0)
	line.minimum_size_changed.connect(fit)
	fit.call()
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(func() -> void: label.add_theme_color_override("font_color", UiKit.BLOOD))
	button.focus_exited.connect(func() -> void: label.add_theme_color_override("font_color", UiKit.BONE))
	return button


func _hint_words(button: Button, words: String) -> void:
	(button.find_child("Words", true, false) as Label).text = words


func _build_business() -> void:
	_business_box = VBoxContainer.new()
	_business_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_business_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_business_box.add_theme_constant_override("separation", 6)
	_business_box.position = Vector2(240, BUSINESS_TOP)
	_business_box.size = Vector2(800, 40)
	_stage.add_child(_business_box)
	_business = UiKit.text(_business_box, "", UiKit.Face.UI_LIGHT, UiKit.TYPE_CAPTION, UiKit.ASH, 2)
	_business.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_business.add_theme_constant_override("line_spacing", 2)
	_unlock_bar = ProgressBar.new()
	_unlock_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unlock_bar.show_percentage = false
	_unlock_bar.max_value = 1.0
	_unlock_bar.step = 0.0
	_unlock_bar.custom_minimum_size = UNLOCK_BAR_SIZE
	_unlock_bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.6)
	track.set_corner_radius_all(3)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = GOLD
	_unlock_bar.add_theme_stylebox_override("background", track)
	_unlock_bar.add_theme_stylebox_override("fill", fill)
	_business_box.add_child(_unlock_bar)


func _rect(color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(rect)
	return rect


func _image(parent: Node, texture: Texture2D, at: Vector2, extent: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parent.add_child(rect)
	rect.position = at
	rect.size = extent
	return rect


func _sound(path: String, volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.volume_db = volume_db
	player.bus = Settings.SFX_BUS
	add_child(player)
	return player


func _icon(index: Icon) -> AtlasTexture:
	return _atlas(_icons, Rect2(Vector2(index % 3, floori(index / 3.0)) * ICON_CELL, Vector2.ONE * ICON_CELL))


func _atlas(texture: Texture2D, region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = region
	return atlas


## Same face as the dashboard: a dropped-in UI font, else a condensed bold system face (CardChoice too).
static func ui_font() -> Font:
	if ResourceLoader.exists(UiKit.UI_FONT):
		return load(UiKit.UI_FONT)
	var system := SystemFont.new()
	system.font_names = PackedStringArray(["Oswald", "Bebas Neue", "Impact", "Arial Narrow", "sans-serif"])
	return system
