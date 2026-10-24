class_name MainMenu
extends Control
## Title dashboard. Key art (lobby_bg.png: a terrace over the maze, flickering braziers; no demon over its sky, user
## 17 Oct 2026) under fog, embers and lightning, with your body in 3D standing on the terrace in the middle, BGMI-lobby
## style (LobbyStage: feet planted, a drag turns it, a tap makes it flinch); it rides the key art's parallax and zoom, so
## it never slides on the floor. The left column is the menu and the hub (plans/06 P5: Altar, Mirror, Bestiary,
## Archive); the right side, one column edge for everything, is the unfinished business: shards, the next unlock, the
## next shortcut, PLAY and each act's mastery stars.
## Focusing a play control wakes the demon: the fog reddens, the body tenses and the word FLIP turns upside down.
## Art lives in assets/images/menu/ (originals in src/, ignored by Godot); see PROMPTS.md there.

const GAME_SCENE := "res://scenes/main.tscn"
const LobbyStage := preload("res://scripts/lobby_stage.gd")
const ART := "res://assets/images/menu/"
const UI_FONT := "res://assets/fonts/ui.ttf"
## The menu theme: a 30 s seamless orchestral loop (ElevenLabs, 9 Oct 2026).
const MUSIC := "res://assets/audio/theme_main.mp3"
const FLIP_SFX := "res://assets/audio/sfx_flip.mp3"
const MUSIC_DB := -14.0
const SILENT_DB := -40.0

# Motion: anything answering the player stays under 200 ms on a strong ease-out (Quint);
# only ambient motion (drift, fog, embers, the intro) is allowed to be slow.
const FOCUS_TIME := 0.18
const PRESS_TIME := 0.1
const PRESS_SCALE := 0.97
const HOVER_SCALE := 1.05
const FLIP_IN_TIME := 0.16
const FLIP_OUT_TIME := 0.3
const WORD_FLIP_TIME := 0.36
const STAGGER := 0.06
const IDLE_ALPHA := 0.88
const FOCUS_SHIFT := 10.0
const ICON_POP := 1.15
const CARD_RISE := 6.0
const CARD_ZOOM := 1.08
const ENTER_SLIDE := 48.0
const LOGO_SLAM := 1.6
const BLEED := 40.0
const PARALLAX_PX := 14.0
const PARALLAX_FOLLOW := 4.0
const FLICKER_FOLLOW := 10.0
const INTRO_ZOOM := 1.12
const DRIFT_ZOOM := 1.04
const DRIFT_TIME := 26.0
const THUNDER_EVERY := Vector2(6.0, 13.0)
const PRELOAD_AFTER := 1.0

# Layout, in the 1280x720 design space.
const VIEW := Vector2(1280, 720)
const MARGIN := 24.0
const LOGO_H := 104.0  # centred over the body, BGMI's corner being your profile's
const LOGO_TOP := 12.0
const LOGO_SPLIT := 0.565  # x fraction of logo.png between FEAR and FLIP
const MENU_TOP := 146.0
const ROW_SIZE := Vector2(268, 60)  # eight rows (with SETTINGS) fit above QUIT
const ROW_GAP := 6
const RIGHT_W := 454.0
## BGMI's corner (user, 18 Oct 2026): your avatar, name, level and title over the menu column; it opens the profile.
const PROFILE_CARD := Rect2(24, 16, 268, 114)
## The right side's plates span it edge to edge, like the tabs, PLAY and the act cards under them.
const QUEST_TOP := 72.0
const QUEST_SIZE := Vector2(RIGHT_W, 82)
## ui_frame.png's ornate ends (px of the art each): a plate stretches only between them (_plate).
const FRAME_CAP := 96
## Shades over the key art behind the menu column and the right side (darkest at the edge, clear this far in).
const SHADE := Vector2(0.8, 0.45)
const RIGHT_SHADE := Vector2(0.6, 0.42)
const PLAY_TOP := 382.0
const PLAY_SIZE := Vector2(454, 151)
const CARD_TOP := 546.0
const CARD_SIZE := Vector2(146, 150)
const CARD_GAP := 8.0
## The mode tabs between the quests and PLAY (CAMPAIGN | THE LONG NIGHT), and the slide between the two pages: a drag
## of SWIPE_MIN px sideways (the page follows at DRAG_FOLLOW), a wheel tilt, or a tab.
const TABS_TOP := 344.0
const TABS_H := 32.0
const PAGE_SLIDE := 220.0
const PAGE_TIME := 0.35
const SWIPE_MIN := 70.0
const DRAG_FOLLOW := 0.6
## The 3D hero's view: centred in the gap between the menu column and the right side. A press that moves less than
## TAP_SLOP px on him is a tap.
const LOBBY := Rect2(268, 0, 560, 720)
## VERSUS's room: the key art sinks under this crimson dark (alpha ROOM_VEIL, over ROOM_VEIL_TIME s) while the Devil
## stands behind your body (LobbyStage.set_room).
const ROOM_DARK := Color(0.06, 0.0, 0.015)
const ROOM_VEIL := 0.72
const ROOM_VEIL_TIME := 0.8
const TAP_SLOP := 8.0
# Spots on menu_bg.png, as fractions of the image.
const PORTAL := Vector2(0.715, 0.40)
const PORTAL_SIZE := Vector2(0.16, 0.3)
const BRAZIERS := [Vector2(0.335, 0.565), Vector2(0.383, 0.565), Vector2(0.522, 0.625),
		Vector2(0.815, 0.695), Vector2(0.888, 0.53), Vector2(0.972, 0.64)]
## The same on lobby_bg.png (its two braziers on the parapet; it has no gate, so no portal glow).
const LOBBY_BRAZIERS := [Vector2(0.17, 0.435), Vector2(0.926, 0.435)]
const BRAZIER_SIZE := Vector2(0.06, 0.1)

const ICON_CELL := 160
const ICON_COLUMNS := 4
enum Icon { MAZE, HELMET, DEMON, CHART, GEAR, CHEST, TARGET, STAR, CROWN, MAIL, COIN, GEM }

const BONE := Color(0.92, 0.88, 0.82)
const BLOOD := Color(0.95, 0.2, 0.15)
const DIM := Color(0.7, 0.68, 0.7)
const GOLD := Color(1.0, 0.76, 0.28)
const EMBER := Color(1.0, 0.42, 0.12)
const PANEL_FILL := Color(0.05, 0.03, 0.06, 0.8)
const PANEL_BORDER := Color(0.45, 0.3, 0.25)
## Medal stand-ins until menu/medal_<id>.png lands: the star and demon icons, tinted.
const MEDAL_TINTS := {"bronze": Color(0.85, 0.52, 0.3), "silver": Color(0.82, 0.86, 0.92), "gold": GOLD, "devil": BLOOD}
const FOG_CALM := Color(0.5, 0.18, 0.42, 0.16)
const FOG_AWAKE := Color(0.7, 0.08, 0.05, 0.26)
const LIGHTNING := Color(0.55, 0.45, 1.0, 0.22)
## Act mastery stars (plans/06 D6) in the row under PLAY.
const STAR_SIZE := 22.0
## A season floor's medal pip on the act picker's cards (plans/14), and the season's words in the top bar's free corner
## (left of the shards pill and the two icon buttons).
const SEASON_PIP := 9.0
const SEASON_LINE_W := 236.0
const SEASON_TITLE_SIZE := 13
const UNEARNED := Color(0.3, 0.3, 0.32, 0.7)

# The hub screens (plans/06 P5): full-screen lists rebuilt from the profile each time they open. Art is optional:
# hub_<screen>.png behind a list and beast_<id>.png beside a bestiary entry (ART), card art from CardChoice.ART.
const SCREEN_SIZE := Vector2(960, 470)
const SIDE_W := 170.0
const ENTRY_ART := Vector2(120, 72)
## hub_entry.png, once it lands, frames every entry as a 9-slice with corners this wide.
const ENTRY_SLICE := 24.0
const HUB_ART_ALPHA := 0.3
## Settings sliders move in 5% steps (arrow keys and stick too).
const SETTING_STEP := 0.05
const ALTAR_SECTIONS := [
	["omen", "OMENS", "Each one joins the pool your omen picks draw from."],
	["slot", "OMEN SLOTS", "More omen picks at the start of every run."],
	["torch", "FLASHLIGHTS", "Carry one into every run. Trade-offs, not upgrades."],
	["light", "LIGHT COLOUR", "How your beam looks, nothing more."],
	["flash", "FLIP FLASH", "The colour of every flip."],
]
const STAR_RULES := "Three stars an act: clear it with no revives, with an S-grade average, and under a curse."
## The Daily's squares (plans/06 E2), drawn as tiles: the screen font has no emoji.
const SQUARE_COLORS := {"clean": Color(0.25, 0.5, 1.0), "chased": BLOOD, "s": GOLD, "died": Color(0.2, 0.2, 0.22)}
const SQUARE_SIZE := 20.0

# The act picker (plans/06 P1), the Abyss card beside the acts (P8). Art is optional: act_N.png (act_6.png = the
# Abyss) / act_locked.png in ART, see PROMPTS.md.
const ACT_CARD_SIZE := Vector2(180, 290)
const ACT_CARD_GAP := 14
const LOCK_SIZE := Vector2(110, 110)
## The same padlock on a locked act's star tile, the row under PLAY.
const TILE_LOCK_SIZE := Vector2(46, 46)
const LOCKED_TINT := Color(0.35, 0.33, 0.38)
## One numeral per act, the Abyss last.
const ROMAN: Array[String] = ["I", "II", "III", "IV", "V", "∞"]
## One colour per act (cold, blood, violet, ember, crimson; the Abyss's bruise): the card's border, numeral and art
## stand-in.
const ACT_TINTS: Array[Color] = [Color(0.35, 0.6, 1.0), Color(0.95, 0.2, 0.15), Color(0.65, 0.35, 1.0),
		Color(1.0, 0.5, 0.15), Color(0.8, 0.05, 0.1), Color(0.55, 0.3, 0.65)]

const HOW_TO := [
	["WASD  ·  MOUSE", "Move and look. Shift sprints, F toggles the flashlight."],
	["FLIPPING TIME", "At random, after a warning, the world flips to NIGHTMARE: the same maze, redder, and your controls invert until it lets go."],
	["KEYS", "Keys hide in boxes down dead ends; click a box to open it. Some are empty. Your map (M) shows every box. Find every key, then open the chest."],
	["THE DEVIL", "It always finds you. Slower in WAKE and slower up close: keep moving, or stand in a safe circle."],
	["THE DESCENT", "Five acts of ten floors. Escape floor 10, the Gate, to open the next act. Dying restarts the act."],
	["ESC  ·  R R", "Pause. Press R twice to restart the act on a new maze."],
]

const ATMOS_SHADER := """
shader_type canvas_item;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 fog_color : source_color;
uniform float vignette = 0.7;
uniform float grain = 0.035;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 drift = vec2(TIME * 0.012, TIME * 0.004);
	float fog = texture(noise, UV * vec2(1.4, 0.8) + drift).r * texture(noise, UV * 0.6 - drift * 1.7).r;
	fog *= smoothstep(0.1, 1.0, UV.y);
	float v = smoothstep(0.4, 1.05, distance(UV, vec2(0.5)) * 1.2) * vignette;
	float a = clamp(fog * fog_color.a * 3.0, 0.0, 1.0);
	vec3 col = mix(fog_color.rgb, vec3(0.0), v);
	a += v * (1.0 - a);
	col = mix(col, vec3(hash(floor(FRAGCOORD.xy * 0.5) + floor(TIME * 24.0) * 7.0)), grain);
	a += grain * (1.0 - a);
	COLOR = vec4(col, a);
}
"""

## A light band sweeping across the big PLAY button every couple of seconds.
const SWEEP_SHADER := """
shader_type canvas_item;
uniform float speed = 0.4;
uniform float strength = 0.5;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float t = fract(TIME * speed) * 2.6 - 0.8;
	float band = 1.0 - smoothstep(0.0, 0.07, abs(UV.x + UV.y * 0.3 - t));
	c.rgb += band * strength * c.a;
	COLOR = c * COLOR;
}
"""

var _body: Font
var _display: Font
var _additive: CanvasItemMaterial
var _frame: Texture2D
var _frame_active: Texture2D
var _icons: Texture2D
var _stage: Control
var _portal: TextureRect
var _glows: Array[TextureRect] = []
var _lobby: LobbyStage
var _veil: ColorRect
var _room_on := false
var _flash: ColorRect
var _atmos: ShaderMaterial
var _logo: Control
var _flip_word: TextureRect
var _menu: VBoxContainer
var _how_row: Button
var _quit: Button
var _right: Control
var _top_bar: HBoxContainer
var _profile_card: Button
var _quests: Array[Control] = []
var _play: Button
var _cards: Array[Button] = []
var _shard_count: Label
## The right side's pages (plans/11, plans/12): the campaign's (quests, PLAY, act stars, as it always was), the Long
## Night's (a weekly race beside it) and VERSUS's (a 1v1 room beside that). _page is the one showing; the tabs and a
## sideways slide switch them.
var _campaign: Control
var _pages: Array[Control] = []
var _page := 0
var _tab_bar: Control
var _tabs: Array[Button] = []
var _race_play: Button
## The Long Night's board tile: your place there once the server answers (plans/11 v2).
var _race_board: Control
## VERSUS (plans/12): its big button, the room tile (code and how it stands), the EASY/HARD tile, the code you type to
## join, and true once both are in and the round is loading (the floor's messages wait for it in Net's inbox).
var _versus_play: Button
var _versus_room: Control
var _versus_mode: Control
var _versus_code: LineEdit
var _versus_starting := false
## A short note over the room's state for a moment ("COPIED"), and when it went up (ms).
var _versus_note := ""
var _versus_note_at := 0
## The browser's answer to a copy, kept alive until it comes (a page's clipboard can refuse).
var _copy_js: Array[JavaScriptObject] = []
## An invite link opens its room once a launch (CrazyGames instant multiplayer), not every time the menu comes back.
static var _invite_taken := false
var _drag_from := Vector2.INF
## Where a press on the hero started (he turns while it's held), INF when none.
var _spin_from := Vector2.INF
var _page_tween: Tween
## The open hub screen (null when none) and the row focus returns to when it closes.
var _screen: Control
var _screen_row: Control
## Dashboard buttons that take no focus while a modal is up (_fence).
var _fenced: Array[Button] = []
var _how_to: Control
var _how_box: Control
var _how_back: Button
var _acts: Control
var _season_card: Control
var _rank_label: Label
var _rank_rule: Label
var _fade: ColorRect
var _music: AudioStreamPlayer
var _flip_sfx: AudioStreamPlayer
var _thunder: Timer
var _world_tween: Tween
var _parallax := Vector2.ZERO
var _nightmare_on := false
var _leaving := false


func _ready() -> void:
	RunState.load_save()
	Settings.load_settings()
	Settings.apply()
	var from_race := RunState.is_race()
	var from_versus := RunState.is_versus()
	if not RunState.is_campaign():
		RunState.leave_daily()  # the menu always holds the campaign (back from a race, its page shows)
	Net.leave()  # a room lives only through its match
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_body = _base_font()
	_display = _tracked(_body, 1)
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_frame = load(ART + "ui_frame.png")
	_frame_active = load(ART + "ui_frame_active.png")
	_icons = load(ART + "ui_icons.png")
	_build_stage()
	_build_column()
	_build_right()
	if from_race:
		_show_page(1, false)
	elif from_versus:
		_show_page(2, false)
	_take_invite()
	_build_how_to()
	_build_acts()
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)
	_build_audio()
	_intro()
	if Season.announce():
		MetaState.save()
		_open_season_card()


func _process(delta: float) -> void:
	# Decorative parallax trails the mouse with exponential smoothing, so it has weight, not a hard lock.
	var target := (get_local_mouse_position() / size - Vector2(0.5, 0.5)) * -2.0 * PARALLAX_PX
	_parallax = _parallax.lerp(target, 1.0 - exp(-PARALLAX_FOLLOW * delta))
	_stage.position = Vector2(-BLEED, -BLEED) + _parallax
	# The body rides the key art (parallax, intro zoom, drift), so its boots stay on one spot of the painted floor.
	_lobby.position = _stage.get_transform() * (LOBBY.position + Vector2.ONE * BLEED)
	_lobby.scale = _stage.scale
	_lobby.parallax = _parallax / PARALLAX_PX
	var flicker := 1.0 - exp(-FLICKER_FOLLOW * delta)
	for glow in _glows:
		glow.modulate.a = lerpf(glow.modulate.a, randf_range(0.45, 1.0), flicker)
	_portal.modulate.a = 0.75 + 0.2 * sin(Time.get_ticks_msec() * 0.0017)
	_tick_versus_room()


func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	if _screen != null:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			_close_screen()
			accept_event()
		return
	if is_instance_valid(_season_card) and _season_card.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			_close_season_card()
			accept_event()
		return
	if _how_to.visible or _acts.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			if _how_to.visible:
				_close_how_to()
			else:
				_close_acts()
			accept_event()
		return
	# Nothing is focused until asked (so the demon doesn't wake on load); the first nav key lands on top.
	if get_viewport().gui_get_focus_owner() == null and (event.is_action_pressed("ui_down")
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_accept")):
		(_menu.get_child(0) as Control).grab_focus()
		accept_event()


# --- Flow -------------------------------------------------------------------------------------

## One tap (plans/06 G1): resume the run in progress, else start the highest act unlocked.
func _play_now() -> void:
	if _leaving:
		return
	if not RunState.has_progress():
		RunState.start_run(MetaState.acts_unlocked)
	_start()


## Picking an act starts a fresh run there (abandoning any run in progress).
func _pick_act(act: int) -> void:
	if not _leaving and RunState.start_run(act):
		_start()


## Into the maze with whatever run RunState holds; `quiet` fades without the flip's flash and shake (VERSUS: the grab's
## tableau comes after the black).
func _start(quiet := false) -> void:
	if _leaving:
		return
	_leaving = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	_thunder.stop()
	if not quiet:
		_flip_sfx.play()
		_set_nightmare(true)
		_shake(10.0, 0.35)
		_flash.color = Color(BLOOD, 0.0)
		var hit := _retarget(_flash).set_parallel(false)
		hit.tween_property(_flash, "color:a", Settings.flash(0.45), 0.05)
		hit.tween_property(_flash, "color:a", 0.0, 0.5)
	if ResourceLoader.load_threaded_get_status(GAME_SCENE) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(GAME_SCENE)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_fade, "color:a", 1.0, 0.5).set_delay(0.2)
	tween.tween_property(_music, "volume_db", SILENT_DB, 0.7)
	await tween.finished
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(GAME_SCENE) as PackedScene)


## The picker is the second step before abandoning a run: nothing is lost until an act is picked.
func _open_acts() -> void:
	_acts.visible = true
	_acts.modulate.a = 0.0
	_retarget(_acts).tween_property(_acts, "modulate:a", 1.0, 0.2)
	var act := RunState.act() if RunState.has_progress() else MetaState.acts_unlocked
	_fence(_acts)
	(_acts.find_child("Act%d" % act, true, false) as Control).grab_focus()


func _close_acts() -> void:
	var tween := _retarget(_acts)
	tween.tween_property(_acts, "modulate:a", 0.0, 0.14)
	tween.chain().tween_callback(_acts.hide)
	_unfence()
	(_menu.get_node("NewRun") as Control).grab_focus()


func _open_how_to() -> void:
	_how_box.pivot_offset = _how_box.size * 0.5
	_how_to.visible = true
	_how_to.modulate.a = 0.0
	_how_box.scale = Vector2.ONE * PRESS_SCALE
	var tween := _retarget(_how_to)
	tween.tween_property(_how_to, "modulate:a", 1.0, 0.2)
	tween.tween_property(_how_box, "scale", Vector2.ONE, 0.2)
	_fence(_how_to)
	_how_back.grab_focus()


func _close_how_to() -> void:
	var tween := _retarget(_how_to)
	tween.tween_property(_how_to, "modulate:a", 0.0, 0.14)
	tween.chain().tween_callback(_how_to.hide)
	_unfence()
	_how_row.grab_focus()


## While `modal` is up, no button behind it takes focus: arrow keys and pads can't wander onto PLAY or QUIT.
func _fence(modal: Control) -> void:
	_unfence()
	for button: Button in find_children("*", "Button", true, false):
		if not modal.is_ancestor_of(button) and button.focus_mode != Control.FOCUS_NONE:
			button.focus_mode = Control.FOCUS_NONE
			_fenced.append(button)


func _unfence() -> void:
	for button in _fenced:
		if is_instance_valid(button):
			button.focus_mode = Control.FOCUS_ALL
	_fenced.clear()


# --- Motion -----------------------------------------------------------------------------------

## First impression (once per launch, so it may take its time): the camera settles out of a push-in,
## the hero rises, the logo slams down and shakes the screen, then both sides cascade in.
func _intro() -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tween.tween_property(_fade, "color:a", 0.0, 1.0).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_music, "volume_db", MUSIC_DB, 2.0)
	_stage.scale = Vector2.ONE * INTRO_ZOOM
	tween.tween_property(_stage, "scale", Vector2.ONE, 2.6).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_drift).set_delay(2.6)

	_logo.scale = Vector2.ONE * LOGO_SLAM
	_logo.modulate.a = 0.0
	tween.tween_property(_logo, "modulate:a", 1.0, 0.2).set_delay(0.45)
	tween.tween_property(_logo, "scale", Vector2.ONE, 0.32).set_delay(0.45).set_ease(Tween.EASE_IN)
	tween.tween_callback(_shake.bind(7.0, 0.3)).set_delay(0.77)

	_profile_card.modulate.a = 0.0
	tween.tween_property(_profile_card, "modulate:a", 1.0, 0.4).set_delay(0.7)
	tween.tween_property(_profile_card, "position:x", PROFILE_CARD.position.x, 0.5).from(PROFILE_CARD.position.x - ENTER_SLIDE).set_delay(0.7)

	var delay := 0.8
	for row: Control in _menu.get_children():
		var content: Control = row.get_node("Content")
		row.modulate.a = 0.0
		tween.tween_property(row, "modulate:a", 1.0, 0.4).set_delay(delay)
		tween.tween_property(content, "position:x", 0.0, 0.5).from(-ENTER_SLIDE).set_delay(delay)
		delay += STAGGER
	if _quit:
		_quit.modulate.a = 0.0
		tween.tween_property(_quit, "modulate:a", 1.0, 0.4).set_delay(delay)

	delay = 0.9
	for node: Control in [_top_bar] + _quests + [_tab_bar]:
		node.modulate.a = 0.0
		tween.tween_property(node, "modulate:a", 1.0, 0.4).set_delay(delay)
		tween.tween_property(node, "position:x", node.position.x, 0.5).from(node.position.x + ENTER_SLIDE).set_delay(delay)
		delay += STAGGER
	_play.modulate.a = 0.0
	tween.tween_property(_play, "modulate:a", 1.0, 0.3).set_delay(delay)
	tween.tween_property(_play, "scale", Vector2.ONE, 0.6).from(Vector2.ONE * 0.7).set_delay(delay).set_trans(Tween.TRANS_BACK)
	delay += STAGGER * 2.0
	for card in _cards:
		card.modulate.a = 0.0
		tween.tween_property(card, "modulate:a", 1.0, 0.4).set_delay(delay)
		tween.tween_property(card, "position:y", card.position.y, 0.5).from(card.position.y + ENTER_SLIDE).set_delay(delay)
		delay += STAGGER

	_flip_word.scale.y = -1.0
	tween.tween_property(_flip_word, "scale:y", 1.0, 0.5).set_delay(delay + 0.2).set_trans(Tween.TRANS_BACK)
	# The floor's GLBs are heavy: start loading them while the player is still reading the menu.
	tween.tween_callback(func() -> void: ResourceLoader.load_threaded_request(GAME_SCENE)).set_delay(PRELOAD_AFTER)
	_thunder.start(THUNDER_EVERY.x)


func _drift() -> void:
	var drift := _stage.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	drift.tween_property(_stage, "scale", Vector2.ONE * DRIFT_ZOOM, DRIFT_TIME)
	drift.tween_property(_stage, "scale", Vector2.ONE, DRIFT_TIME)


## The signature beat: the demon wakes under any play control. Fast in (the game answering), slower out.
func _set_nightmare(on: bool) -> void:
	if _leaving and not on:
		return
	_nightmare_on = on
	if _world_tween:
		_world_tween.kill()
	var time := FLIP_IN_TIME if on else FLIP_OUT_TIME
	_world_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_world_tween.tween_property(_atmos, "shader_parameter/fog_color", FOG_AWAKE if on else FOG_CALM, time)
	_world_tween.tween_property(_flip_word, "scale:y", -1.0 if on else 1.0, WORD_FLIP_TIME).set_trans(Tween.TRANS_BACK)
	_lobby.set_nightmare(on)


## Lightning: a double flicker over the key art that lights the body from behind. Gentle (low alpha, >= 6 s apart),
## not a strobe.
func _on_thunder() -> void:
	_thunder.start(randf_range(THUNDER_EVERY.x, THUNDER_EVERY.y))
	if _nightmare_on or _how_to.visible or _acts.visible or _leaving or Settings.reduce_flashing:
		return
	_flash.color = Color(LIGHTNING, 0.0)
	var flash := _retarget(_flash).set_parallel(false)
	flash.tween_property(_flash, "color:a", LIGHTNING.a, 0.04)
	flash.tween_property(_flash, "color:a", 0.04, 0.06)
	flash.tween_property(_flash, "color:a", LIGHTNING.a * 0.7, 0.04)
	flash.tween_property(_flash, "color:a", 0.0, 0.6)
	_lobby.thunder()


func _shake(strength: float, time: float) -> void:
	if Settings.reduce_motion:
		return
	const STEPS := 6
	var tween := _retarget(self).set_parallel(false)
	for i in STEPS:
		var jolt := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength * (1.0 - float(i) / STEPS)
		tween.tween_property(self, "position", jolt, time / (STEPS + 1))
	tween.tween_property(self, "position", Vector2.ZERO, time / (STEPS + 1))


func _highlight(content: Control, on: bool) -> void:
	var icon: Control = content.get_node("Icon")
	var tween := _retarget(content)
	tween.tween_property(content, "position:x", FOCUS_SHIFT if on else 0.0, FOCUS_TIME)
	tween.tween_property(content, "modulate:a", 1.0 if on else IDLE_ALPHA, FOCUS_TIME)
	tween.tween_property(icon, "scale", Vector2.ONE * (ICON_POP if on else 1.0), FOCUS_TIME)
	tween.tween_property(content.get_node("Title"), "theme_override_colors/font_color", Color.WHITE if on else BONE, FOCUS_TIME)
	if not content.has_meta("primary"):
		tween.tween_property(content.get_node("Active"), "modulate:a", 1.0 if on else 0.0, FOCUS_TIME)
	if on:
		var wiggle := _retarget(icon).set_parallel(false)
		for angle: float in [-0.2, 0.15, -0.07, 0.0]:
			wiggle.tween_property(icon, "rotation", angle, 0.07)


func _card_highlight(content: Control, on: bool) -> void:
	var tween := _retarget(content)
	tween.tween_property(content, "position:y", -CARD_RISE if on else 0.0, FOCUS_TIME)
	tween.tween_property(content.get_node("Border"), "modulate", Color(1.8, 1.8, 1.8) if on else Color.WHITE, FOCUS_TIME)
	tween.tween_property(content.get_node("Art"), "scale", Vector2.ONE * (CARD_ZOOM if on else 1.0), 0.4)


func _grow(node: Control, on: bool) -> void:
	_retarget(node).tween_property(node, "scale", Vector2.ONE * (HOVER_SCALE if on else 1.0), FOCUS_TIME)


func _press(node: Control, down: bool) -> void:
	var tween := node.create_tween().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", Vector2.ONE * (PRESS_SCALE if down else 1.0), PRESS_TIME)


## One live tween per node: a new state retargets from wherever the last one left off.
func _retarget(node: Node) -> Tween:
	if node.has_meta("tween"):
		(node.get_meta("tween") as Tween).kill()
	var tween := node.create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	node.set_meta("tween", tween)
	return tween


# --- Build: world -----------------------------------------------------------------------------

## Key art on an oversized, slowly drifting stage. The AspectRatioContainer gives the art its own
## aspect, so glows can be pinned to spots on the image as fractions.
func _build_stage() -> void:
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.offset_left = -BLEED
	_stage.offset_top = -BLEED
	_stage.offset_right = BLEED
	_stage.offset_bottom = BLEED
	_stage.resized.connect(func() -> void: _stage.pivot_offset = _stage.size * 0.5)
	add_child(_stage)
	# lobby_bg.png (a floor for the 3D hero to stand on, the maze beyond) replaces menu_bg.png once it exists.
	var lobby_bg := Art.tex(ART + "lobby_bg.png")
	var bg: Texture2D = lobby_bg if lobby_bg != null else load(ART + "menu_bg.png")
	var fit := AspectRatioContainer.new()
	fit.ratio = float(bg.get_width()) / bg.get_height()
	fit.stretch_mode = AspectRatioContainer.STRETCH_COVER
	fit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fit.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(fit)
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fit.add_child(art)
	_image(art, bg, TextureRect.STRETCH_SCALE, true)
	var glow := _glow_texture(EMBER, 64)
	_portal = _pin(art, glow, PORTAL, PORTAL_SIZE)
	_portal.visible = lobby_bg == null
	for spot: Vector2 in BRAZIERS if lobby_bg == null else LOBBY_BRAZIERS:
		_glows.append(_pin(art, glow, spot, BRAZIER_SIZE))

	var shade_texture := _gradient(Color(0, 0, 0, SHADE.x), Color(0, 0, 0, 0), Vector2(1, 0))
	shade_texture.gradient.set_offset(1, SHADE.y)
	_image(self, shade_texture, TextureRect.STRETCH_SCALE, true)
	var right_shade := _gradient(Color(0, 0, 0, 0), Color(0, 0, 0, RIGHT_SHADE.x), Vector2(1, 0))
	right_shade.gradient.set_offset(0, 1.0 - RIGHT_SHADE.y)
	_image(self, right_shade, TextureRect.STRETCH_SCALE, true)

	_flash = ColorRect.new()
	_flash.color = Color(LIGHTNING, 0.0)
	_flash.material = _additive
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)

	_veil = ColorRect.new()  # over the key art, under the body: VERSUS's room (_set_room)
	_veil.color = Color(ROOM_DARK, 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)

	_lobby = LobbyStage.new()
	_place(_lobby, LOBBY.position, LOBBY.size)
	add_child(_lobby)

	var embers := CPUParticles2D.new()
	embers.amount = 70
	embers.lifetime = 7.0
	embers.preprocess = 7.0
	embers.texture = _glow_texture(Color.WHITE, 16)
	embers.material = _additive
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(VIEW.x * 0.55, 20)
	embers.position = Vector2(VIEW.x * 0.5, VIEW.y + 20)
	embers.direction = Vector2.UP
	embers.spread = 18.0
	embers.gravity = Vector2(0, -12)
	embers.initial_velocity_min = 18.0
	embers.initial_velocity_max = 55.0
	embers.scale_amount_min = 0.3
	embers.scale_amount_max = 1.1
	var ramp := Gradient.new()
	ramp.set_color(0, Color(EMBER, 0.0))
	ramp.set_color(1, Color(BLOOD, 0.0))
	ramp.add_point(0.15, Color(1.0, 0.6, 0.25))
	embers.color_ramp = ramp
	add_child(embers)

	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.width = 512
	noise.height = 512
	var fast := FastNoiseLite.new()
	fast.frequency = 0.008
	noise.noise = fast
	var shader := Shader.new()
	shader.code = ATMOS_SHADER
	_atmos = ShaderMaterial.new()
	_atmos.shader = shader
	_atmos.set_shader_parameter("noise", noise)
	_atmos.set_shader_parameter("fog_color", FOG_CALM)
	var atmos := ColorRect.new()
	atmos.material = _atmos
	atmos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atmos.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(atmos)


## An additive sprite centred on a spot of the key art, sized as a fraction of it.
func _pin(art: Control, texture: Texture2D, center: Vector2, extent: Vector2) -> TextureRect:
	var rect := _image(art, texture, TextureRect.STRETCH_SCALE)
	rect.material = _additive
	# Far sides first: a near anchor set past its opposite one doesn't stick.
	rect.set_anchor_and_offset(SIDE_RIGHT, center.x + extent.x * 0.5, 0.0)
	rect.set_anchor_and_offset(SIDE_BOTTOM, center.y + extent.y * 0.5, 0.0)
	rect.set_anchor_and_offset(SIDE_LEFT, center.x - extent.x * 0.5, 0.0)
	rect.set_anchor_and_offset(SIDE_TOP, center.y - extent.y * 0.5, 0.0)
	return rect


# --- Build: left column -----------------------------------------------------------------------

func _build_column() -> void:
	_logo = _build_logo()
	_build_profile_card()
	_menu = VBoxContainer.new()
	_menu.position = Vector2(MARGIN, MENU_TOP)
	_menu.add_theme_constant_override("separation", ROW_GAP)
	add_child(_menu)
	if RunState.has_progress():
		var rule := StageRule.for_floor(RunState.current_floor)
		var where := "DEPTH %d" % rule.floor_in_act if rule.act == StageRule.ABYSS_ACT \
				else "FLOOR %d / %d" % [rule.floor_in_act, StageRule.FLOORS_PER_ACT]
		_row("CONTINUE", "%s  ·  %s" % [where, rule.act_name.to_upper()], Icon.MAZE, _start, true)
	else:
		var top := MetaState.acts_unlocked
		_row("PLAY", "ACT %d  ·  %s" % [top, StageRule.ACT_NAMES[top - 1].to_upper()], Icon.MAZE, _play_now, true)
	if RunState.has_progress() or MetaState.acts_unlocked > 1:
		_row("NEW RUN", "CHOOSE YOUR ACT", Icon.TARGET, _open_acts)
	_row("DAILY", _daily_sub(), Icon.CROWN, _open_daily)
	_row("ALTAR", _altar_sub(), Icon.GEM, _open_altar)
	var stars := 0
	for act in range(1, StageRule.ACT_COUNT + 1):
		stars += MetaState.stars_of(act).count(true)
	var done := Unlocks.CHALLENGES.filter(func(challenge: Dictionary) -> bool:
		return MetaState.stat(challenge["stat"]) >= challenge["goal"]).size()
	_row("MIRROR", "%d/%d STARS  ·  %d/%d DONE" % [stars, StageRule.ACT_COUNT * 3, done, Unlocks.CHALLENGES.size()],
			Icon.STAR, _open_mirror)
	var met := Lore.BESTIARY.filter(func(beast: Dictionary) -> bool: return MetaState.stat(beast["seen"]) > 0).size()
	_row("BESTIARY", "%d / %d MET" % [met, Lore.BESTIARY.size()], Icon.DEMON, _open_bestiary)
	_row("ARCHIVE", "%d / %d NOTES" % [mini(MetaState.notes_found, Lore.NOTES.size()), Lore.NOTES.size()], Icon.MAIL,
			_open_archive)
	_row("SETTINGS", "SOUND  ·  CONTROLS  ·  COMFORT", Icon.GEAR, _open_settings)
	if not OS.has_feature("web"):
		_quit = _text_button(self, "QUIT", 14)
		_quit.position = Vector2(MARGIN + 4, VIEW.y - 40)
		_quit.pressed.connect(get_tree().quit)


## logo.png split in two at the gap, so FLIP can turn over on its own.
func _build_logo() -> Control:
	var texture: Texture2D = load(ART + "logo.png")
	var logo := Control.new()
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.size = Vector2(LOGO_H * texture.get_width() / texture.get_height(), LOGO_H)
	logo.position = Vector2(LOBBY.get_center().x - logo.size.x * 0.5, LOGO_TOP)
	logo.pivot_offset = logo.size * 0.5
	add_child(logo)
	var split := roundf(texture.get_width() * LOGO_SPLIT)
	var fear := _image(logo, _atlas(texture, Rect2(0, 0, split, texture.get_height())), TextureRect.STRETCH_SCALE)
	fear.size = Vector2(logo.size.x * LOGO_SPLIT, LOGO_H)
	_flip_word = _image(logo, _atlas(texture, Rect2(split, 0, texture.get_width() - split, texture.get_height())),
			TextureRect.STRETCH_SCALE)
	_flip_word.position.x = fear.size.x
	_flip_word.size = Vector2(logo.size.x - fear.size.x, LOGO_H)
	_flip_word.pivot_offset = _flip_word.size * 0.5
	return logo


## A menu entry: a flat Button (focus + clicks) holding free-placed content we can slide and tint.
## The primary row (play) always wears the hot frame and lets it pulse.
func _row(title: String, sub: String, icon: Icon, action: Callable, primary := false) -> Button:
	var row := Button.new()
	row.name = title.to_pascal_case()
	row.flat = true
	row.custom_minimum_size = ROW_SIZE
	_menu.add_child(row)
	var content := _holder(row, "Content")
	content.modulate.a = IDLE_ALPHA
	content.pivot_offset = Vector2(0, ROW_SIZE.y * 0.5)  # press scales from the left edge
	_plate(content, _frame)
	var active := _plate(content, _frame_active)
	active.name = "Active"
	active.modulate.a = 0.0
	if primary:
		content.set_meta("primary", true)
		var pulse := active.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.tween_property(active, "modulate:a", 1.0, 0.9)
		pulse.tween_property(active, "modulate:a", 0.6, 0.9)
	var glyph := _image(content, _icon(icon), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	glyph.name = "Icon"
	glyph.position = Vector2(20, 7)
	glyph.size = Vector2(46, 46)
	glyph.pivot_offset = glyph.size * 0.5
	var big := _label(content, title, 22, BONE)
	big.name = "Title"
	big.position = Vector2(74, 6)
	var small := _label(content, sub, 11, DIM)
	small.name = "Sub"
	small.position = Vector2(75, 35)
	row.pressed.connect(action)
	_hoverable(row)
	row.focus_entered.connect(_highlight.bind(content, true))
	row.focus_exited.connect(_highlight.bind(content, false))
	row.button_down.connect(_press.bind(content, true))
	row.button_up.connect(_press.bind(content, false))
	if primary:
		row.focus_entered.connect(_set_nightmare.bind(true))
		row.focus_exited.connect(_set_nightmare.bind(false))
	return row


# --- Build: right side ------------------------------------------------------------------------

func _build_right() -> void:
	_right = Control.new()
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_right.offset_left = -RIGHT_W - MARGIN
	_right.offset_right = -MARGIN
	add_child(_right)

	_top_bar = HBoxContainer.new()
	_top_bar.alignment = BoxContainer.ALIGNMENT_END
	_top_bar.add_theme_constant_override("separation", 8)
	_top_bar.position = Vector2(0, 14)
	_top_bar.size = Vector2(RIGHT_W, 46)
	_right.add_child(_top_bar)
	_pill(Icon.GEM, MetaState.shards)
	_how_row = _icon_button(Icon.HELMET, "Guide", _open_how_to)
	_icon_button(Icon.MAIL, "Inbox", _open_archive)

	_campaign = _page_holder("Campaign")
	# Unfinished business (plans/06 E5): the next unlock, and how far the next act's shortcut is (once floor 50 has
	# fallen, how deep you've been: floor 100 is the bragging goal).
	_quests.append(_next_unlock_quest())
	if MetaState.abyss_open():
		var goal := StageRule.ABYSS_GOAL_FLOOR - StageRule.LAST_FLOOR
		_quests.append(_quest(QUEST_TOP + QUEST_SIZE.y + 10, "THE ABYSS", "DEEPEST %d  ·  FLOOR %d IS DEPTH %d" % [
				MetaState.abyss_best, StageRule.ABYSS_GOAL_FLOOR, goal], MetaState.abyss_best, goal, Icon.TARGET))
	else:
		var act := MetaState.acts_unlocked
		var reached := clampi(RunState.best_floor, StageRule.act_start(act), StageRule.act_start(act) + StageRule.GATE_FLOOR - 1)
		var left := StageRule.floors_to_gate(reached)
		_quests.append(_quest(QUEST_TOP + QUEST_SIZE.y + 10, "ACT %d SHORTCUT" % (act + 1) if act < StageRule.ACT_COUNT else "THE ESCAPE",
				"%d FLOOR%s TO GO" % [left, "" if left == 1 else "S"], StageRule.FLOORS_PER_ACT - left, StageRule.FLOORS_PER_ACT, Icon.TARGET))
	_quests.append(_daily_quest())
	_season_line()
	_build_play()
	for act_number in range(1, StageRule.ACT_COUNT + 1):
		_star_tile(act_number)
	_build_race_page()
	_build_versus_page()
	_build_tabs()


## NEXT UNLOCK: the cheapest Altar item you can't have yet, and how far your shards are from it.
func _next_unlock_quest() -> Control:
	var next := MetaState.next_unlock()
	if next.is_empty():
		return _quest(QUEST_TOP, "NEXT UNLOCK", "THE ALTAR IS EMPTY", 1, 1, Icon.STAR)
	var item := Unlocks.item(next)
	var hint: String = ("READY: " if MetaState.can_buy(next) else "") + item["name"]
	return _quest(QUEST_TOP, "NEXT UNLOCK", hint, MetaState.shards, item["cost"], Icon.STAR)


## The Daily on the dashboard (plans/06 E5): today's number, how the ranked try went, the quests done.
func _daily_quest() -> Control:
	var date := Daily.today()
	Daily.refresh_quests(date)
	var hint := "PLAY TODAY'S MAZE" if Daily.ranked_open(date) else _daily_score()
	return _quest(QUEST_TOP + 2 * (QUEST_SIZE.y + 10), "DAILY #%d" % Daily.number(date), hint + "  ·  QUESTS",
			Daily.quests_done.size(), Daily.QUEST_COUNT, Icon.CROWN)


## The season (plans/14) in the top bar's free corner, left of the pills: its name in its accent, and under it the time
## it has left and the medals won so far (before Season 1, when it opens).
func _season_line() -> void:
	if not Season.on:
		return
	var n := Season.current()
	var theme := Season.theme(maxi(n, 1))
	var unix := Season.now()
	var title := _label(_campaign, "SEASON %d  ·  %s" % [maxi(n, 1), theme["name"]], SEASON_TITLE_SIZE, theme["accent"])
	title.name = "Season"
	var sub := _label(_campaign, "%s LEFT  ·  MEDALS %d/%d" % [_span(Season.seconds_left(n, unix)), Season.medal_count(),
			StageRule.LAST_FLOOR * Race.MEDALS.size()] if n > 0 else "OPENS IN %s" % _span(Season.opens(1) - unix), 11, BONE)
	sub.name = "SeasonTime"
	for line: Label in [title, sub]:
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # never into the pills (every title fits: test_season)
	_place(title, Vector2(0, 14), Vector2(SEASON_LINE_W, 0))
	_place(sub, Vector2(1, 38), Vector2(SEASON_LINE_W, 0))


## A season act's ten floors as pips on its card, each in its best medal's colour this season (faint where none yet).
func _medal_strip(parent: Control, act: int, top: float, width: float) -> void:
	var strip := HBoxContainer.new()
	strip.name = "SeasonMedals"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 4)
	parent.add_child(strip)
	_place(strip, Vector2(0, top), Vector2(width, SEASON_PIP))
	var first := StageRule.act_start(act)
	for floor_number in range(first, first + StageRule.FLOORS_PER_ACT):
		var pip := ColorRect.new()
		pip.name = "F%d" % floor_number
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.custom_minimum_size = Vector2(SEASON_PIP, SEASON_PIP)
		var best := Season.best(floor_number)
		pip.color = MEDAL_TINTS[best] if not best.is_empty() else Color(1.0, 1.0, 1.0, 0.15)
		strip.add_child(pip)


## The first look at a new season (plans/14), once: its name, its 50 new floors and when they change, its twist, and the
## floor medals starting over.
func _open_season_card() -> void:
	var n := Season.current()
	var theme := Season.theme(n)
	var box := _modal("SEASON %d  ·  %s" % [n, theme["name"]])
	box.custom_minimum_size = Vector2(700, 0)
	_season_card = box.get_parent()
	_season_card.name = "SeasonCard"
	(box.get_child(0) as Label).add_theme_color_override("font_color", theme["accent"])
	var until := _month_day(Time.get_date_string_from_unix_time(int(Season.opens(n + 1))).substr(5, 5))
	for line: String in ["50 NEW FLOORS, the same mazes for everyone until %s: learn them, and they stay learned." % until,
			"FROM ACT II: " + str(theme["text"]),
			"Every floor's medal starts over: BRONZE to escape it, then SILVER, GOLD and DEVIL for pace."]:
		var words := _label(box, line, 17, BONE, _body)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gap(box, 6)
	var go := _text_button(box, "ENTER THE SEASON", 22)
	go.name = "EnterSeason"
	go.alignment = HORIZONTAL_ALIGNMENT_LEFT
	go.pressed.connect(_close_season_card)
	_season_card.visible = true
	_season_card.modulate.a = 0.0
	_retarget(_season_card).tween_property(_season_card, "modulate:a", 1.0, 0.3)
	_fence(_season_card)
	go.grab_focus()


func _close_season_card() -> void:
	var tween := _retarget(_season_card)
	tween.tween_property(_season_card, "modulate:a", 0.0, 0.14)
	tween.chain().tween_callback(_season_card.hide)
	_unfence()


func _daily_sub() -> String:
	var date := Daily.today()
	return "#%d  ·  %s" % [Daily.number(date), "PLAY TODAY'S MAZE" if Daily.ranked_open(date) else "STREAK %d" % Daily.streak]


## The ranked try's floors and time: "4 / 5  ·  6:41".
func _daily_score() -> String:
	var cleared := Daily.result.filter(func(square: String) -> bool: return square != "died").size()
	return "%d / %d  ·  %d:%02d" % [cleared, Daily.FLOORS, floori(Daily.result_time / 60.0), floori(Daily.result_time) % 60]


func _altar_sub() -> String:
	var next := MetaState.next_unlock()
	if next.is_empty():
		return "EVERYTHING IS YOURS"
	if MetaState.can_buy(next):
		return "UNLOCK READY"
	return "NEXT: " + Unlocks.item(next)["name"]


## Your card in the dashboard's top-left corner, where BGMI keeps it: avatar in its frame, name, level with its bar,
## title and FearFlip ID (lobby_card.png behind them once it exists). It opens the profile.
func _build_profile_card() -> void:
	_profile_card = Button.new()
	_profile_card.name = "Profile"
	_profile_card.tooltip_text = "Your profile"
	add_child(_profile_card)
	_place(_profile_card, PROFILE_CARD.position, PROFILE_CARD.size)
	_profile_card.pivot_offset = PROFILE_CARD.size * 0.5
	var idle: StyleBox = StyleBoxEmpty.new() if Art.tex(ProfileScreen.ART + "lobby_card.png") != null else _panel_style(PANEL_BORDER, 1)
	for state: String in ["normal", "hover", "pressed"]:
		_profile_card.add_theme_stylebox_override(state, idle)
	_profile_card.pressed.connect(_open_profile)
	_profile_card.button_down.connect(_press.bind(_profile_card, true))
	_profile_card.button_up.connect(_press.bind(_profile_card, false))
	_hoverable(_profile_card)
	_profile_card.add_theme_stylebox_override("focus", _panel_style(BLOOD, 2, Color.TRANSPARENT))
	_paint_profile_card()


func _paint_profile_card() -> void:
	for child in _profile_card.get_children():
		child.queue_free()
	var art := Art.tex(ProfileScreen.ART + "lobby_card.png")
	if art != null:
		_image(_profile_card, art, TextureRect.STRETCH_SCALE, true)
	var at := Profile.progress(Profile.xp())
	ProfileScreen.framed_avatar(self, _profile_card, Vector2(8, 11), 92, Profile.wearing("avatar")["id"], Profile.wearing("frame")["id"])
	var x := 110.0
	var width := PROFILE_CARD.size.x - x - 12.0
	var called := _label(_profile_card, Profile.shown_name(), 20, BONE)
	called.clip_text = true
	_place(called, Vector2(x, 10), Vector2(width, 0))
	_label(_profile_card, "LV %d" % at.x, 13, BONE).position = Vector2(x, 42)
	ProfileScreen.bar(self, _profile_card, Rect2(x + 44, 50, width - 44, 6), at.y, at.z)
	_label(_profile_card, Profile.wearing("title")["name"], 12, GOLD).position = Vector2(x, 64)
	_label(_profile_card, Profile.id, 11, DIM).position = Vector2(x, 86)


## The one currency, earned only by playing: no "+", shards are never sold.
func _pill(icon: Icon, amount: int) -> void:
	var pill := PanelContainer.new()
	var style := _panel_style(PANEL_BORDER, 1)
	style.content_margin_left = 8
	style.content_margin_right = 4
	pill.add_theme_stylebox_override("panel", style)
	_top_bar.add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	pill.add_child(row)
	_image(row, _icon(icon), TextureRect.STRETCH_KEEP_ASPECT_CENTERED).custom_minimum_size = Vector2(30, 30)
	_shard_count = _label(row, str(amount), 18, BONE)
	_shard_count.custom_minimum_size.x = 44
	_shard_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _icon_button(icon: Icon, button_name: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.icon = _icon(icon)
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(46, 46)
	button.add_theme_stylebox_override("normal", _panel_style(PANEL_BORDER, 1))
	button.add_theme_stylebox_override("hover", _panel_style(PANEL_BORDER, 1))
	button.add_theme_stylebox_override("pressed", _panel_style(BLOOD, 2, PANEL_FILL.darkened(0.5)))
	button.pressed.connect(action)
	_top_bar.add_child(button)
	_hoverable(button)
	button.add_theme_stylebox_override("focus", _panel_style(BLOOD, 2, Color.TRANSPARENT))
	return button


## A goal card: title, hint, and a bar of `done` out of `goal`.
func _quest(y: float, title: String, hint: String, done: int, goal: int, icon: Icon) -> Control:
	var panel := Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(RIGHT_W - QUEST_SIZE.x, y)
	panel.size = QUEST_SIZE
	_campaign.add_child(panel)
	_plate(panel, _frame)
	_place(_image(panel, _icon(icon), TextureRect.STRETCH_KEEP_ASPECT_CENTERED), Vector2(22, 15), Vector2(52, 52))
	_label(panel, title, 17, BONE).position = Vector2(86, 11)
	_label(panel, hint, 11, DIM).position = Vector2(87, 34)
	var chest_x := QUEST_SIZE.x - 72.0
	done = mini(done, goal)
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.max_value = goal
	bar.value = done
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.6)
	track.set_corner_radius_all(3)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = GOLD
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	panel.add_child(bar)
	_place(bar, Vector2(87, 56), Vector2(chest_x - 87 - 54, 7))
	var count := _label(panel, "%d/%d" % [done, goal], 11, BONE)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(count, Vector2(chest_x - 52, 50), Vector2(44, 0))
	_place(_image(panel, _icon(Icon.CHEST), TextureRect.STRETCH_KEEP_ASPECT_CENTERED), Vector2(chest_x, 15), Vector2(52, 52))
	return panel


func _build_play() -> void:
	_play = _big_button(_campaign, "BigPlay", "PLAY", "ENTER THE MAZE")
	_play.pressed.connect(_play_now)


## The big heartbeat button under the tabs (PLAY, or the Long Night's RACE): its art with a light sweep, an arrow and
## two lines of words. Focus wakes the demon.
func _big_button(parent: Control, id: String, title: String, sub: String) -> Button:
	var button := Button.new()
	button.name = id
	button.flat = true
	parent.add_child(button)
	_place(button, Vector2(0, PLAY_TOP), PLAY_SIZE)
	button.pivot_offset = PLAY_SIZE * 0.5
	var content := _holder(button, "Content")
	content.pivot_offset = PLAY_SIZE * 0.5
	var art := _image(content, load(ART + "ui_play_button.png"), TextureRect.STRETCH_SCALE, true)
	var sweep := ShaderMaterial.new()
	sweep.shader = Shader.new()
	sweep.shader.code = SWEEP_SHADER
	art.material = sweep

	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 16)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(line)
	var arrow := Control.new()
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.custom_minimum_size = Vector2(30, 36)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(arrow)
	var triangle := Polygon2D.new()
	triangle.polygon = PackedVector2Array([Vector2(0, 0), Vector2(30, 18), Vector2(0, 36)])
	triangle.color = Color.WHITE
	arrow.add_child(triangle)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", -8)
	line.add_child(words)
	_label(words, title, 54, Color.WHITE)
	_label(words, sub, 13, BONE, _tracked(_body, 3)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# A heartbeat: two quick swells, then rest.
	var beat := content.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	for step: Vector2 in [Vector2(1.04, 0.11), Vector2(1.0, 0.13), Vector2(1.025, 0.1), Vector2(1.0, 0.22)]:
		beat.tween_property(content, "scale", Vector2.ONE * step.x, step.y)
	beat.tween_interval(0.9)

	_hoverable(button)
	button.focus_entered.connect(_grow.bind(button, true))
	button.focus_exited.connect(_grow.bind(button, false))
	button.focus_entered.connect(_set_nightmare.bind(true))
	button.focus_exited.connect(_set_nightmare.bind(false))
	button.button_down.connect(_press.bind(button, true))
	button.button_up.connect(_grow.bind(button, true))
	return button


# --- The Long Night page (plans/11) ------------------------------------------------------------------------------

## A full-size page on the right side, laid out in the same coordinates as the campaign's always were.
func _page_holder(page_name: String) -> Control:
	var page := Control.new()
	page.name = page_name
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_right.add_child(page)
	_pages.append(page)
	return page


## This week's race: what it is and when it changes, your best, the board; RACE; the four medals and their times.
func _build_race_page() -> void:
	var page := _page_holder("LongNight")
	page.visible = false
	var week := Race.this_week()
	Race.refresh(week)
	var times := Race.medal_times(Race.par_of(week))
	var step := QUEST_SIZE.y + 10
	_race_tile(page, QUEST_TOP, Icon.CROWN, "THE LONG NIGHT  #%d" % week,
			"ONE MAZE FOR EVERYONE  ·  NEW MAZE IN %s" % _span(Race.seconds_left(week, Time.get_unix_time_from_system())), "")
	_race_tile(page, QUEST_TOP + step, Icon.TARGET, "YOUR BEST", "YOUR GHOST RUNS IT WITH YOU" if Race.best > 0.0
			else "ESCAPE ONCE TO SET A TIME", Race.format(Race.best) if Race.best > 0.0 else "--:--")
	_race_board = _race_tile(page, QUEST_TOP + 2 * step, Icon.CHART, "THE BOARD", "TOP 3 & TOP 1%, 5%, 10% WIN TROPHIES"
			if Portal.ready() or not Race.server.is_empty() else "ON CRAZYGAMES  ·  NOT IN THIS VERSION", "")
	Race.sync(_on_race_board)
	_race_play = _big_button(page, "RacePlay", "RACE", "THE LONG NIGHT  ·  %d KEYS" % Race.KEYS)
	_race_play.pressed.connect(_play_race)
	var count := Race.MEDALS.size()
	var extent := Vector2((RIGHT_W - CARD_GAP * (count - 1)) / count, CARD_SIZE.y)
	for i in count:
		var id := Race.MEDALS[i]
		_medal_tile(page, Rect2(Vector2(i * (extent.x + CARD_GAP), CARD_TOP), extent), id,
				"ESCAPE" if id == "bronze" else Race.format(times[id]))


## A quest-sized plate: icon, title, a hint under it ("Hint") and a big number on the right ("Value").
func _race_tile(parent: Control, y: float, icon: Icon, title: String, hint: String, value: String) -> Control:
	var panel := Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(RIGHT_W - QUEST_SIZE.x, y)
	panel.size = QUEST_SIZE
	parent.add_child(panel)
	_plate(panel, _frame)
	_place(_image(panel, _icon(icon), TextureRect.STRETCH_KEEP_ASPECT_CENTERED), Vector2(22, 15), Vector2(52, 52))
	_label(panel, title, 17, BONE).position = Vector2(86, 11)
	var under := _label(panel, hint, 11, DIM)
	under.name = "Hint"
	under.position = Vector2(87, 34)
	var big := _label(panel, value, 24, GOLD)
	big.name = "Value"
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(big, Vector2(QUEST_SIZE.x - 166, 20), Vector2(130, 34))
	return panel


## v2: your place on the server's board (where a guest's time would stand) and who has taken the place you held when
## you last looked.
func _on_race_board(board: Variant) -> void:
	if not is_instance_valid(_race_board):
		return
	var hint := _race_board.get_node("Hint") as Label
	var value := _race_board.get_node("Value") as Label
	if not board is Dictionary:
		hint.text = "THE BOARD IS OUT OF REACH RIGHT NOW"
		return
	var you: Variant = board.get("you")
	var rank: Variant = you.get("rank") if you is Dictionary else null
	value.text = "--" if not you is Dictionary else ("#%d" % int(rank) if rank != null else "1000+")
	var passed := Race.passed_line(board, Race.seen_rank)
	if not passed.is_empty():
		hint.text = passed
	elif Race.guest:
		hint.text = "LOG IN TO CRAZYGAMES TO GO ON IT"
	elif not Race.refused.is_empty():
		hint.text = "YOUR BEST WASN'T VERIFIED: " + Race.refused.to_upper()
	if not Race.guest and rank != null and int(rank) != Race.seen_rank:
		Race.seen_rank = int(rank)
		MetaState.save()


## One medal: its picture (gold-framed and lit once earned this week), its name and the time it asks for.
func _medal_tile(parent: Control, rect: Rect2, id: String, target: String) -> void:
	var earned := Race.medals.has(id)
	var tile := Panel.new()
	tile.name = "Medal_" + id
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", _panel_style(GOLD if earned else PANEL_BORDER, 2))
	parent.add_child(tile)
	_place(tile, rect.position, rect.size)
	var path := ART + "medal_%s.png" % id
	var picture := _image(tile, load(path) if ResourceLoader.exists(path) else _icon(Icon.DEMON if id == "devil" else Icon.STAR),
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	if not ResourceLoader.exists(path):
		picture.modulate = MEDAL_TINTS[id]
	if not earned:
		picture.modulate *= LOCKED_TINT
	_place(picture, Vector2((rect.size.x - 58) * 0.5, 14), Vector2(58, 58))
	var title := _label(tile, id.to_upper(), 16, BONE if earned else DIM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(title, Vector2(0, 80), Vector2(rect.size.x, 0))
	var time := _label(tile, target, 14, GOLD if earned else DIM)
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(time, Vector2(0, 104), Vector2(rect.size.x, 0))


# --- The VERSUS page (plans/12) ----------------------------------------------------------------------------------

## A 1v1 room beside the Long Night: the room (its code to share and how it stands; click it to copy), EASY or HARD
## (click to switch, before anyone joins), a friend's code to type; CREATE (LEAVE while in a room); the two roles.
func _build_versus_page() -> void:
	var page := _page_holder("Versus")
	page.visible = false
	var step := QUEST_SIZE.y + 10
	_versus_room = _race_tile(page, QUEST_TOP, Icon.DEMON, "VERSUS  ·  1v1", "", "")
	_tile_button(_versus_room, "CopyCode", _copy_code)
	_versus_mode = _race_tile(page, QUEST_TOP + step, Icon.TARGET, "MODE  ·  CLICK", "", "")
	_tile_button(_versus_mode, "SwitchMode", _switch_mode)
	var join := _race_tile(page, QUEST_TOP + 2 * step, Icon.MAIL, "JOIN A FRIEND", "TYPE IT, THEN ENTER", "")
	_versus_code = LineEdit.new()
	_versus_code.name = "Code"
	_versus_code.placeholder_text = "CODE"
	_versus_code.max_length = Net.CODE_LENGTH
	_versus_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_versus_code.add_theme_font_override("font", _display)
	_versus_code.add_theme_font_size_override("font_size", 22)
	_versus_code.add_theme_color_override("font_color", GOLD)
	_versus_code.add_theme_color_override("font_placeholder_color", DIM)
	_versus_code.add_theme_color_override("caret_color", GOLD)
	_versus_code.add_theme_stylebox_override("normal", _panel_style(PANEL_BORDER, 1))
	_versus_code.add_theme_stylebox_override("focus", _panel_style(GOLD, 1))
	join.add_child(_versus_code)
	_place(_versus_code, Vector2(QUEST_SIZE.x - 166, 20), Vector2(130, 40))
	_versus_code.text_changed.connect(func(text: String) -> void:
		var caret := _versus_code.caret_column
		_versus_code.text = text.to_upper()
		_versus_code.caret_column = caret)
	_versus_code.text_submitted.connect(_join_typed)
	_versus_play = _big_button(page, "VersusPlay", "CREATE", "")
	_versus_play.pressed.connect(_versus_pressed)
	var extent := Vector2((RIGHT_W - CARD_GAP) * 0.5, CARD_SIZE.y)
	_role_card(page, Rect2(Vector2(0, CARD_TOP), extent), Icon.HELMET, "RUNNER",
			"FIND THE KEYS IN THE BOXES\nREACH THE EXIT IN TIME\nEASY: THE MAP + DEVIL CAM")
	_role_card(page, Rect2(Vector2(extent.x + CARD_GAP, CARD_TOP), extent), Icon.DEMON, "DEVIL",
			"YOU SEE DOWN ONE CORRIDOR\nYOU HEAR STEPS AND THE MAP\nTHROUGH THE WALLS")
	_paint_versus()


## A see-through button over a whole tile.
func _tile_button(tile: Control, id: String, action: Callable) -> void:
	var button := Button.new()
	button.name = id
	button.flat = true
	button.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(action)
	tile.add_child(button)


## A role, laid out as a medal tile is: its icon, its name and three short lines.
func _role_card(parent: Control, rect: Rect2, icon: Icon, title: String, text: String) -> void:
	var card := Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _panel_style(PANEL_BORDER, 2))
	parent.add_child(card)
	_place(card, rect.position, rect.size)
	_place(_image(card, _icon(icon), TextureRect.STRETCH_KEEP_ASPECT_CENTERED), Vector2((rect.size.x - 40) * 0.5, 10), Vector2(40, 40))
	var head := _label(card, title, 17, GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(head, Vector2(0, 52), Vector2(rect.size.x, 0))
	var words := _label(card, text, 12, BONE, _tracked(_body, 1))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(words, Vector2(0, 82), Vector2(rect.size.x, 0))


## The room's state on the page: its code, who is in (or why the link closed), the mode, CREATE or LEAVE.
func _paint_versus() -> void:
	if _versus_room == null:
		return
	# A hint beside the big code stays short; a long one (idle, or why the link closed) gets the tile to itself.
	var in_room := not Net.code.is_empty()
	var hint := _versus_room.get_node("Hint") as Label
	(_versus_room.get_node("Value") as Label).text = Net.code if in_room and Net.problem.is_empty() else ""
	if not Net.problem.is_empty():
		hint.text = Net.problem
	elif _versus_starting:
		hint.text = "LOADING THE ROUND"
	elif in_room and Net.peer_here:
		hint.text = "%s IS IN" % Versus.peer().left(12)
	elif in_room and Net.connected():
		hint.text = "WAITING  ·  CLICK TO COPY" if Versus.host else "JOINING..."
	elif in_room:
		hint.text = "CONNECTING..."
	else:
		hint.text = "ONE OF YOU IS THE DEVIL  ·  ROLES SWAP"
	if Net.problem.is_empty() and not _versus_note.is_empty() and Time.get_ticks_msec() - _versus_note_at < 2000:
		hint.text = _versus_note
	var mode := "HARD" if Versus.hard else "EASY"
	(_versus_mode.get_node("Value") as Label).text = mode
	(_versus_mode.get_node("Hint") as Label).text = "NO MAP  ·  NO DEVIL CAM" if Versus.hard else "RUNNER HAS MAP + DEVIL CAM"
	var words := _versus_play.find_children("*", "Label", true, false)
	(words[0] as Label).text = "LEAVE" if in_room else "CREATE"
	(words[1] as Label).text = "THE ROOM  ·  %s" % Net.code if in_room else "A ROOM FOR YOU AND A FRIEND  ·  %s" % mode
	_set_room(in_room and Net.problem.is_empty())


## CREATE: a new room and its code to share (CrazyGames shows its Invite button meanwhile); LEAVE while in one.
func _versus_pressed() -> void:
	if _leaving or _versus_starting:
		return
	if Net.code.is_empty():
		_open_room(Net.new_code(), true)
	else:
		Net.leave()
		Portal.hide_invite()
		_paint_versus()


func _open_room(code: String, made: bool) -> void:
	Versus.reset()
	Versus.host = made
	if Net.join(code) and made:
		Portal.show_invite(code)
	_paint_versus()


func _join_typed(text: String) -> void:
	if _leaving or _versus_starting:
		return
	var code := Net.clean_code(text)
	if code.is_empty():
		_versus_note = "A CODE IS %d LETTERS" % Net.CODE_LENGTH
		_versus_note_at = Time.get_ticks_msec()
		_paint_versus()
		return
	_versus_code.release_focus()
	_open_room(code, false)


## The room's maker picks the mode, before anyone is in.
func _switch_mode() -> void:
	if Net.peer_here or _versus_starting or (not Net.code.is_empty() and not Versus.host):
		return
	Versus.hard = not Versus.hard
	_paint_versus()


func _copy_code() -> void:
	if Net.code.is_empty():
		return
	var link := Portal.invite_link(Net.code)
	var text := link if not link.is_empty() else Net.code
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(text)
		_copied([], true)
		return
	# A page may not write the clipboard (no permission, an iframe that doesn't allow it): say COPIED only once it did.
	var clipboard: Variant = JavaScriptBridge.get_interface("navigator").clipboard
	if clipboard == null:
		_copied([], false)
		return
	_copy_js = [JavaScriptBridge.create_callback(_copied.bind(true)), JavaScriptBridge.create_callback(_copied.bind(false))]
	clipboard.writeText(text).then(_copy_js[0], _copy_js[1])


func _copied(_args: Array, ok: bool) -> void:
	_versus_note = "COPIED  ·  SEND IT" if ok else "COPY BLOCKED  ·  READ IT OUT"
	_versus_note_at = Time.get_ticks_msec()
	_paint_versus()


## Opened from a CrazyGames invite link: straight into its room (instant multiplayer), once a launch.
func _take_invite() -> void:
	if Versus.my_name.is_empty():
		_fetch_name()
	if _invite_taken:
		return
	_invite_taken = true
	var code := Net.clean_code(Portal.invite_room())
	if not code.is_empty():
		_show_page(2, false)
		_open_room(code, false)


## Your name on the wire is the profile's (Profile.wire_name): your own pick until the CrazyGames username comes.
func _fetch_name() -> void:
	Versus.my_name = Profile.wire_name()
	Profile.portal_name = await Portal.username()
	Versus.my_name = Profile.wire_name()
	if is_inside_tree():
		_paint_profile_card()


## While in a room: say hello once both are in, then the maker deals the match (START) and both load round 1.
func _tick_versus_room() -> void:
	if Net.code.is_empty() or _versus_starting:
		return
	Net.poll()
	for msg in Net.drain():
		match msg[0]:
			Versus.PEER_JOINED:
				Net.send(Profile.card())  # before HELLO: the host deals the match on HELLO and reads no further
				Net.send([Versus.HELLO, Versus.PROTOCOL, Versus.my_name])
			Versus.CARD:
				Versus.peer_card = Profile.read_card(msg)
			Versus.HELLO:
				if msg[1] != Versus.PROTOCOL:
					Net.leave()
					Net.problem = "ANOTHER VERSION  ·  BOTH REFRESH THE PAGE"
					_paint_versus()
					return
				Versus.peer_name = msg[2]
				Profile.meet(Versus.peer_card, Versus.peer_name)
				if Versus.host:  # a room's first match opens with the grab, as long as the host deals it
					Versus.match_seed = Versus.new_seed()
					Versus.round_number = 1
					Net.send(Versus.deal(GrabScene.LENGTH))
					_begin_versus()
					return
			Versus.START:
				if not Versus.host:
					Versus.take_start(msg)
					_begin_versus()
					return
	_paint_versus()


## Into round 1: a quiet fade to black (no flash or shake), and the floor opens on the grab's tableau (VersusIntro).
func _begin_versus() -> void:
	_versus_starting = true
	Versus.dealt_at = Time.get_ticks_msec() / 1000.0
	Portal.hide_invite()
	_paint_versus()
	RunState.start_versus(Versus.round_seed())
	_start(true)


## VERSUS's room on the dashboard (user, 17 Oct 2026): the Devil behind your body with a claw on its shoulder
## (LobbyStage.set_room), the key art sunk into a crimson dark under it.
func _set_room(on: bool) -> void:
	if on == _room_on:
		return
	_room_on = on
	_lobby.set_room(on)
	_retarget(_veil).tween_property(_veil, "color:a", ROOM_VEIL if on else 0.0, ROOM_VEIL_TIME).set_trans(Tween.TRANS_SINE)


## CAMPAIGN | THE LONG NIGHT | VERSUS, between the quests and the big button: the one showing is gold and underlined.
func _build_tabs() -> void:
	_tab_bar = PanelContainer.new()
	_tab_bar.name = "ModeTabs"
	_tab_bar.add_theme_stylebox_override("panel", _panel_style(PANEL_BORDER, 1))
	_right.add_child(_tab_bar)
	_place(_tab_bar, Vector2(0, TABS_TOP), Vector2(RIGHT_W, TABS_H))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	_tab_bar.add_child(row)
	for i in 3:
		var tab := Button.new()
		tab.name = ["CampaignTab", "LongNightTab", "VersusTab"][i]
		# One word each, three equal segments: the pages say the rest (weekly, 1v1).
		tab.text = ["CAMPAIGN", "LONG NIGHT", "VERSUS"][i]
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.clip_text = true
		tab.add_theme_font_override("font", _tracked(_body, 2))
		tab.add_theme_font_size_override("font_size", 14)
		tab.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		tab.pressed.connect(_show_page.bind(i))
		row.add_child(tab)
		_tabs.append(tab)
	_paint_tabs()


func _paint_tabs() -> void:
	for i in _tabs.size():
		var on := i == _page
		var line := StyleBoxFlat.new()
		line.bg_color = Color(GOLD, 0.16) if on else Color.TRANSPARENT
		line.border_color = GOLD
		line.border_width_bottom = 2 if on else 0
		line.set_corner_radius_all(6)
		var hover := line.duplicate() as StyleBoxFlat
		if not on:
			hover.bg_color = Color(BONE, 0.07)
		for state: String in ["normal", "pressed"]:
			_tabs[i].add_theme_stylebox_override(state, line)
		_tabs[i].add_theme_stylebox_override("hover", hover)
		for color: String in ["font_color", "font_pressed_color"]:
			_tabs[i].add_theme_color_override(color, GOLD if on else DIM)
		_tabs[i].add_theme_color_override("font_hover_color", GOLD if on else BONE)
		_tabs[i].add_theme_color_override("font_focus_color", GOLD if on else BONE)


## Slides the right side to page `page` (0 campaign, 1 the Long Night, 2 VERSUS), from wherever a drag left it; a focused button
## on the page going away hands focus to the big button of the one coming in.
func _show_page(page: int, animate := true) -> void:
	page = clampi(page, 0, _pages.size() - 1)
	var from := _pages[_page]
	var to := _pages[page]
	if page == _page and is_zero_approx(to.position.x) and to.modulate.a >= 1.0:
		return
	var focus := get_viewport().gui_get_focus_owner()
	var hand_over := focus != null and from.is_ancestor_of(focus) and from != to
	var direction := signf(page - _page)
	_page = page
	_paint_tabs()
	if _page_tween != null:
		_page_tween.kill()
	if not animate:
		for i in _pages.size():
			_pages[i].visible = i == page
			_pages[i].position.x = 0.0
			_pages[i].modulate.a = 1.0
		return
	to.visible = true
	if from != to:
		to.position.x = direction * PAGE_SLIDE
		to.modulate.a = 0.0
	_page_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_page_tween.tween_property(to, "position:x", 0.0, PAGE_TIME)
	_page_tween.tween_property(to, "modulate:a", 1.0, PAGE_TIME * 0.6)
	if from != to:
		_page_tween.tween_property(from, "position:x", -direction * PAGE_SLIDE, PAGE_TIME)
		_page_tween.tween_property(from, "modulate:a", 0.0, PAGE_TIME * 0.5)
		_page_tween.chain().tween_callback(func() -> void:
			from.visible = false
			from.position.x = 0.0
			from.modulate.a = 1.0)
	if hand_over:
		([_play, _race_play, _versus_play][page] as Button).grab_focus()


## The dashboard slides: a sideways drag that starts off the buttons (they keep their clicks), or a wheel tilt. A drag
## that starts on the hero turns him round instead, and a tap makes him flinch.
func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		if _can_slide():
			_show_page(_page + (1 if mouse.button_index == MOUSE_BUTTON_WHEEL_RIGHT else -1))
		return
	if mouse != null and mouse.button_index == MOUSE_BUTTON_LEFT:
		if mouse.pressed:
			var free := not _on_button(mouse.position)
			var turns := free and (_can_slide() or _screen is ProfileScreen) and _lobby.grabs(mouse.position)
			_spin_from = mouse.position if turns else Vector2.INF
			_drag_from = mouse.position if free and _can_slide() and not turns else Vector2.INF
		elif _spin_from != Vector2.INF:
			if mouse.position.distance_to(_spin_from) < TAP_SLOP:
				_lobby.flinch()
			_spin_from = Vector2.INF
		elif _drag_from != Vector2.INF:
			var moved := mouse.position - _drag_from
			_drag_from = Vector2.INF
			var swiped := absf(moved.x) >= SWIPE_MIN and absf(moved.x) > absf(moved.y)
			_show_page(_page + (1 if moved.x < 0.0 else -1) if swiped else _page)
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _spin_from != Vector2.INF:
		_lobby.spin(motion.relative.x)
	elif motion != null and _drag_from != Vector2.INF:
		var dx := clampf(motion.position.x - _drag_from.x, -PAGE_SLIDE, PAGE_SLIDE)
		_pages[_page].position.x = dx * DRAG_FOLLOW
		_pages[_page].modulate.a = 1.0 - absf(dx) / PAGE_SLIDE * 0.5


func _can_slide() -> bool:
	return not _leaving and _screen == null and not _how_to.visible and not _acts.visible


func _on_button(at: Vector2) -> bool:
	for button: BaseButton in find_children("*", "BaseButton", true, false):
		if button.is_visible_in_tree() and button.get_global_rect().has_point(at):
			return true
	return false


## "4D 6H", "6H 12M", "12M".
func _span(seconds: float) -> String:
	var minutes := maxi(floori(seconds / 60.0), 0)
	var hours := floori(minutes / 60.0)
	if hours >= 24:
		return "%dD %dH" % [floori(hours / 24.0), hours % 24]
	if hours > 0:
		return "%dH %02dM" % [hours, minutes % 60]
	return "%dM" % minutes


## An act's mastery stars (plans/06 D6) in the row under PLAY, gold once earned. Opens the Mirror.
func _star_tile(act: int) -> void:
	var extent := Vector2((RIGHT_W - CARD_GAP * (StageRule.ACT_COUNT - 1)) / StageRule.ACT_COUNT, CARD_SIZE.y)
	var tile := Button.new()
	tile.name = "Stars%d" % act
	tile.flat = true
	_campaign.add_child(tile)
	_place(tile, Vector2((act - 1) * (extent.x + CARD_GAP), CARD_TOP), extent)
	_cards.append(tile)
	var content := _holder(tile, "Content")
	content.clip_contents = true
	var art := _act_face(content, act, extent)
	var stars_top := extent.y - STAR_SIZE - 16
	if not MetaState.is_act_unlocked(act):
		art.modulate = LOCKED_TINT
		# Just above the stars, clear of the numeral.
		_padlock(content, Rect2(Vector2((extent.x - TILE_LOCK_SIZE.x) * 0.5, stars_top - TILE_LOCK_SIZE.y - 4), TILE_LOCK_SIZE))
	var numeral := _label(content, ROMAN[act - 1], 34, ACT_TINTS[act - 1].lightened(0.35))
	numeral.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(numeral, Vector2(0, 18), Vector2(extent.x, 0))
	var stars := HBoxContainer.new()
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.add_theme_constant_override("separation", 2)
	content.add_child(stars)
	_place(stars, Vector2(0, stars_top), Vector2(extent.x, STAR_SIZE))
	_stars(stars, MetaState.stars_of(act))
	tile.pressed.connect(_open_mirror)
	_hoverable(tile)
	tile.focus_entered.connect(_card_highlight.bind(content, true))
	tile.focus_exited.connect(_card_highlight.bind(content, false))


## Three star icons, gold where earned.
func _stars(parent: Control, earned: Array) -> void:
	for i in earned.size():
		var star := _image(parent, _icon(Icon.STAR), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		star.name = "Star%d" % i
		star.custom_minimum_size = Vector2(STAR_SIZE, STAR_SIZE)
		star.modulate = GOLD if earned[i] else UNEARNED


func _build_how_to() -> void:
	var box := _modal("HOW TO SURVIVE")
	box.custom_minimum_size = Vector2(760, 0)
	_how_to = box.get_parent()
	_how_box = box
	_gap(box, 6)
	for line: Array in HOW_TO:
		var entry := HBoxContainer.new()
		entry.add_theme_constant_override("separation", 24)
		box.add_child(entry)
		var key := _label(entry, line[0], 14, BLOOD)
		# One body-line tall and centred, so the key sits on the first line of a wrapped rule.
		key.custom_minimum_size = Vector2(220, 22)
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var text := _label(entry, line[1], 17, BONE, _body)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gap(box, 8)
	_how_back = _text_button(box, "BACK   [ESC]", 20)
	_how_back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_how_back.pressed.connect(_close_how_to)


## Every act as a card, and the Abyss beside them. With a run in progress, a warning names the floor that picking an
## act abandons. Once floor 50 has fallen, the Nightmare Rank the next run plays sits under the cards.
func _build_acts() -> void:
	var box := _modal("CHOOSE YOUR ACT")
	_acts = box.get_parent()
	if RunState.has_progress():
		var floor_in_act := StageRule.for_floor(RunState.current_floor).floor_in_act
		_label(box, "Starting an act abandons your run on floor %d." % floor_in_act, 16, BLOOD, _body)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", ACT_CARD_GAP)
	box.add_child(cards)
	for act in range(1, StageRule.ABYSS_ACT + 1):
		_act_card(cards, act)
	if MetaState.ranks_open > 0:
		_build_ranks(box)
	var back := _text_button(box, "BACK   [ESC]", 20)
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	back.pressed.connect(_close_acts)


## One act: its art (a tinted panel until act_N.png lands), numeral, name and floors. Locked acts are
## dimmed, padlocked, and name the act whose Gate opens them.
func _act_card(parent: Control, act: int) -> void:
	var unlocked := MetaState.is_act_unlocked(act)
	var tint := ACT_TINTS[act - 1]
	var card := Button.new()
	card.name = "Act%d" % act
	card.flat = true
	card.disabled = not unlocked
	card.custom_minimum_size = ACT_CARD_SIZE
	parent.add_child(card)
	var content := _holder(card, "Content")
	content.clip_contents = true
	var art := _act_face(content, act, ACT_CARD_SIZE)
	var first := StageRule.act_start(act)
	var sub := "FLOORS %d-%d" % [first, first + StageRule.FLOORS_PER_ACT - 1] if unlocked \
			else "CLEAR ACT %d TO OPEN" % (act - 1)
	if act == StageRule.ABYSS_ACT and unlocked:
		sub = "DEEPEST %d" % MetaState.abyss_best
	elif act <= StageRule.ACT_COUNT and act > LiveOps.released_acts:
		sub = "COMING SOON"
	for line: Array in [[ROMAN[act - 1], 54, tint.lightened(0.35), 18.0],
			[StageRule.ACT_NAMES[act - 1].to_upper(), 20, Color.WHITE, ACT_CARD_SIZE.y - 74],
			[sub, 11, BONE if unlocked else BLOOD, ACT_CARD_SIZE.y - 40]]:
		var label := _label(content, line[0], line[1], line[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_place(label, Vector2(0, line[3]), Vector2(ACT_CARD_SIZE.x, 0))
	if not unlocked:
		art.modulate = LOCKED_TINT
		_padlock(content, Rect2((ACT_CARD_SIZE - LOCK_SIZE) * 0.5, LOCK_SIZE))
	elif act <= StageRule.ACT_COUNT and Season.current() > 0:
		_medal_strip(content, act, ACT_CARD_SIZE.y - 20.0, ACT_CARD_SIZE.x)
	card.pressed.connect(_pick_act.bind(act))
	_hoverable(card)
	card.focus_entered.connect(_card_highlight.bind(content, true))
	card.focus_exited.connect(_card_highlight.bind(content, false))


## A locked act's padlock fitted to `rect`: act_locked.png, or the word until it lands. It's gone once the act
## before is cleared, since the menu is rebuilt each time it opens.
func _padlock(parent: Control, rect: Rect2) -> void:
	var lock_path := ART + "act_locked.png"
	if ResourceLoader.exists(lock_path):
		var lock := _image(parent, load(lock_path), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		lock.name = "Lock"
		_place(lock, rect.position, rect.size)
	else:
		var word := _label(parent, "LOCKED", 18, DIM)
		word.name = "Lock"
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_place(word, rect.position + Vector2(0, rect.size.y * 0.5 - 12), Vector2(rect.size.x, 0))


## The Nightmare Rank the next run plays (plans/06 P8): ‹ › within the ranks open, its newest rule and what it pays.
func _build_ranks(box: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.name = "Ranks"
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var down := _text_button(row, "‹", 28)
	down.name = "RankDown"
	down.pressed.connect(_set_rank.bind(-1))
	_rank_label = _label(row, "", 20, GOLD)
	_rank_label.custom_minimum_size.x = 230
	_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var up := _text_button(row, "›", 28)
	up.name = "RankUp"
	up.pressed.connect(_set_rank.bind(1))
	_rank_rule = _label(row, "", 15, BONE, _body)
	_set_rank(0)


## Moves the picker's rank by `step` (kept for the next run, and the next launch).
func _set_rank(step: int) -> void:
	var rank := clampi(MetaState.chosen_rank() + step, 0, MetaState.ranks_open)
	if rank != MetaState.rank:
		MetaState.rank = rank
		MetaState.save()
	_rank_label.text = "NIGHTMARE RANK %d" % rank if rank > 0 else "NO RANK"
	_rank_rule.text = "Every rank adds one rule and pays more." if rank == 0 else "%s: %s  ·  SHARDS ×%.2f" % [
			Cards.RANKS[rank - 1]["name"], Cards.RANKS[rank - 1]["text"], Cards.fold(Cards.ranks(rank), "shards", 1.0)]


## An act card's face in `content`: its art (a tinted gradient until act_N.png lands), a dark fade under the
## words and a border in the act's colour. Returns the art.
func _act_face(content: Control, act: int, extent: Vector2) -> TextureRect:
	var tint := ACT_TINTS[act - 1]
	var art_path := ART + "act_%d.png" % act
	var art_texture: Texture2D = load(art_path) if ResourceLoader.exists(art_path) \
			else _gradient(tint.darkened(0.55), Color.BLACK, Vector2(0, 1))
	var art := _image(content, art_texture, TextureRect.STRETCH_KEEP_ASPECT_COVERED, true)
	art.name = "Art"
	art.pivot_offset = extent * 0.5
	var shade := _gradient(Color(0, 0, 0, 0), Color(0, 0, 0, 0.92), Vector2(0, 1))
	shade.gradient.set_offset(0, 0.45)
	_image(content, shade, TextureRect.STRETCH_SCALE, true)
	var border := Panel.new()
	border.name = "Border"
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outline := _panel_style(tint.darkened(0.25), 2, Color.TRANSPARENT)
	outline.set_corner_radius_all(6)
	border.add_theme_stylebox_override("panel", outline)
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(border)
	return art


## A full-screen dim with a titled, centred column, hidden until opened. Returns the column; its parent
## is the modal itself.
func _modal(title: String) -> VBoxContainer:
	var modal := Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.visible = false
	add_child(modal)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.94)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 16)
	modal.add_child(box)
	_label(box, title, 32, BONE)
	return box


# --- The hub (plans/06 P5) --------------------------------------------------------------------

func _open_daily() -> void:
	_open_screen("THE DAILY", _fill_daily, _menu.get_node("Daily"), "daily")


func _open_altar() -> void:
	_open_screen("THE ALTAR", _fill_altar, _menu.get_node("Altar"), "altar")


func _open_mirror() -> void:
	_open_screen("THE MIRROR", _fill_mirror, _menu.get_node("Mirror"), "mirror")


func _open_bestiary() -> void:
	_open_screen("THE BESTIARY", _fill_bestiary, _menu.get_node("Bestiary"), "bestiary")


func _open_archive() -> void:
	_open_screen("THE ARCHIVE", _fill_archive, _menu.get_node("Archive"), "archive")


func _open_settings() -> void:
	_open_screen("SETTINGS", _fill_settings, _menu.get_node("Settings"), "settings")


## The profile (ProfileScreen) is a hub screen too, but the dashboard steps aside for it instead of a dim, leaving your
## body standing between your card and your career. Esc or BACK brings the dashboard back (_close_screen).
func _open_profile() -> void:
	if _screen != null or _leaving:
		return
	var profile := ProfileScreen.new()
	profile.menu = self
	_screen = profile
	_screen_row = _profile_card
	add_child(profile)
	move_child(profile, _fade.get_index())  # under the fade, should a VERSUS room start meanwhile
	_show_chrome(false)
	_fence(profile)
	profile.modulate.a = 0.0
	_retarget(profile).tween_property(profile, "modulate:a", 1.0, 0.2)
	profile.focus_first()


func _show_chrome(on: bool) -> void:
	for node: Control in [_logo, _profile_card, _menu, _right, _quit]:
		if node == null:
			continue
		node.visible = true
		var tween := _retarget(node)
		tween.tween_property(node, "modulate:a", 1.0 if on else 0.0, 0.2)
		if not on:
			tween.chain().tween_callback(node.hide)


## A hub screen: a modal with a scrolling list that `fill` builds from the profile. It's rebuilt on every
## open (a purchase reopens the Altar), keeping focus on the same button when it's still there.
func _open_screen(title: String, fill: Callable, row: Control, art: String) -> void:
	var focus := get_viewport().gui_get_focus_owner()
	var keep := String(focus.name) if focus != null and _screen != null and _screen.is_ancestor_of(focus) else ""
	var reopening := _screen != null
	if reopening:
		_screen.queue_free()
	var box := _modal(title)
	_screen = box.get_parent()
	_screen_row = row
	var art_path := ART + "hub_%s.png" % art
	if ResourceLoader.exists(art_path):
		var backdrop := _image(_screen, load(art_path), TextureRect.STRETCH_KEEP_ASPECT_COVERED, true)
		backdrop.modulate.a = HUB_ART_ALPHA
		_screen.move_child(backdrop, 1)  # over the dim, under the list
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = SCREEN_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	fill.call(list)
	var back := _text_button(box, "BACK   [ESC]", 20)
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	back.pressed.connect(_close_screen)
	_screen.visible = true
	_fence(_screen)
	if not reopening:
		_screen.modulate.a = 0.0
		_retarget(_screen).tween_property(_screen, "modulate:a", 1.0, 0.2)
	var again: Button = list.find_child(keep, true, false) as Button if not keep.is_empty() else null
	(again if again != null and not again.disabled else back).grab_focus()


func _close_screen() -> void:
	if _screen == null:
		return
	if _screen is ProfileScreen:
		_show_chrome(true)
		_paint_profile_card()
	_screen.queue_free()
	_screen = null
	_unfence()
	if is_instance_valid(_screen_row):
		_screen_row.grab_focus()


## Today's Daily (plans/06 P6): the maze everyone plays, the ranked try or practice, the result to copy, the day's
## quests with their one free reroll, and the streak.
func _fill_daily(list: VBoxContainer) -> void:
	var date := Daily.today()
	Daily.refresh_quests(date)
	_label(list, "DAILY NIGHTMARE #%d  ·  %d FLOORS  ·  A NEW MAZE IN %s" % [Daily.number(date), Daily.FLOORS, _until_midnight()], 18, GOLD)
	var floors: Array[String] = []
	for daily_floor in range(1, Daily.FLOORS + 1):
		floors.append(" + ".join(PackedStringArray(Daily.cards(date, daily_floor).map(func(id: String) -> String: return Cards.find(id)["name"]))))
	var omen := Daily.omen(date)
	var maze := _entry(list, "TODAY'S MAZE", "The same for everyone, all day. Your omen: %s.\nFloors: %s." % [Cards.find(omen)["name"],
			"  ·  ".join(PackedStringArray(floors))], BLOOD, CardChoice.art(omen))
	if Daily.ranked_open(date):
		_action(maze, "PlayRanked", "PLAY RANKED", _play_daily.bind(false))
		_note(maze, "ONE TRY", DIM)
	else:
		_action(maze, "Practice", "PRACTICE", _play_daily.bind(true))
		_note(maze, "NOTHING BANKED", DIM)
		var mine := _entry(list, "YOUR RESULT", _daily_score() + "  ·  " + ("FINISHED" if not Daily.result.has("died") and Daily.result.size() == Daily.FLOORS else "TODAY'S TRY"), GOLD)
		var squares := HBoxContainer.new()
		squares.name = "Squares"
		squares.alignment = BoxContainer.ALIGNMENT_END
		mine.add_child(squares)
		for square in Daily.result:
			var tile := ColorRect.new()
			tile.color = SQUARE_COLORS[square]
			tile.custom_minimum_size = Vector2(SQUARE_SIZE, SQUARE_SIZE)
			squares.add_child(tile)
		_action(mine, "CopyResult", "COPY RESULT", _copy_daily)
	_section(list, "QUESTS  ·  %d / %d" % [Daily.quests_done.size(), Daily.QUEST_COUNT], "New ones every day; one free reroll.")
	for id in Daily.quest_ids:
		var quest := Daily.quest(id)
		var finished := Daily.quests_done.has(id)
		var side := _entry(list, String(quest["text"]).to_upper(), "+%d SHARDS" % quest["shards"], GOLD if finished else BONE)
		_note(side, "DONE" if finished else "%d / %d" % [Daily.progress(id), quest["goal"]], GOLD if finished else BONE)
		if Daily.rerolled.is_empty() and not finished:
			_action(side, "Reroll_" + id, "REROLL", _reroll.bind(id))
	_section(list, "STREAK", "Play the ranked Daily on following days. A missed day just starts it again.")
	var next := 0
	for milestone: int in Daily.STREAK_REWARDS:
		if milestone > Daily.best_streak and (next == 0 or milestone < next):
			next = milestone
	var reward := "Next reward at %d days: %s." % [next, Unlocks.item(Daily.STREAK_REWARDS[next])["name"]] if next > 0 else "Every streak reward is yours."
	_entry(list, "%d DAY%s IN A ROW" % [Daily.streak, "" if Daily.streak == 1 else "S"], "Best %d. Freezes %d: each covers a missed day, one more every %d days in a row (%d at most). %s" % [
			Daily.best_streak, Daily.freezes, Daily.FREEZE_EVERY, Daily.MAX_FREEZES, reward], EMBER)
	# Live ops (plans/06 P9): the week's cursed card and the event running, if any.
	var week := LiveOps.cursed_week()
	if week != "":
		var left := Cards.week_days_left(LiveOps.today())
		var card := Cards.find(week)
		_section(list, "CURSED WEEK  ·  %s  ·  %d DAY%s LEFT" % [card["name"], left, "" if left == 1 else "S"],
				"A new one every Monday. Take it as your curse when a run starts (once Act 1 is cleared).")
		_entry(list, card["name"], card["text"], BLOOD, CardChoice.art(week))
	var event := LiveOps.event()
	if not event.is_empty():
		_section(list, "%s  ·  UNTIL %s" % [event["name"], _month_day(event["to"])], event["text"])


## "01-07" -> "7 JAN".
func _month_day(month_day: String) -> String:
	var months := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	return "%d %s" % [month_day.substr(3, 2).to_int(), months[month_day.substr(0, 2).to_int() - 1]]


func _play_daily(practice: bool) -> void:
	if _leaving:
		return
	RunState.start_daily(practice)
	_start()


## RACE: this week's Long Night from the start (plans/11).
func _play_race() -> void:
	if _leaving:
		return
	RunState.start_race()
	_start()


func _copy_daily() -> void:
	Daily.copy(Daily.share_text(Daily.played, Daily.result, Daily.result_time))
	(_screen.find_child("CopyResult", true, false) as Button).text = "COPIED"


func _reroll(id: String) -> void:
	if Daily.reroll(id):
		_open_daily()


## Until the next UTC midnight, when the next Daily starts: "7H 12M".
func _until_midnight() -> String:
	var left := 86400 - int(Time.get_unix_time_from_system()) % 86400
	return "%dH %02dM" % [floori(left / 3600.0), floori((left % 3600) / 60.0)]


func _fill_altar(list: VBoxContainer) -> void:
	_label(list, "%d FEAR SHARDS  ·  SPENT HERE FOR GOOD" % MetaState.shards, 18, GOLD)
	for section: Array in ALTAR_SECTIONS:
		_section(list, section[1], section[2])
		for entry: Dictionary in Unlocks.ALTAR:
			# An event's cosmetics show while it runs, and for good once yours.
			if entry["kind"] == section[0] and (LiveOps.in_season(entry) or MetaState.owns(entry["id"])):
				_altar_item(list, entry["id"])


## An Altar item: BUY (greyed until you can), WEAR for gear you own, else OWNED / WORN.
func _altar_item(list: Control, id: String) -> void:
	var item := Unlocks.item(id)
	var owned := MetaState.owns(id)
	var side := _entry(list, item["name"], item["text"], GOLD if owned else BONE, CardChoice.art(id))
	if owned and Unlocks.EQUIP_KINDS.has(item["kind"]) and MetaState.wearing(item["kind"]) != id:
		_action(side, id, "WEAR", _wear.bind(id))
	elif owned:
		_note(side, "WORN" if Unlocks.EQUIP_KINDS.has(item["kind"]) else "OWNED", GOLD)
	elif item.has("after") and not MetaState.owns(item["after"]):
		_action(side, id, "AFTER " + Unlocks.item(item["after"])["name"], _buy.bind(id)).disabled = true
	else:
		_action(side, id, "BUY  ·  %d" % item["cost"], _buy.bind(id)).disabled = not MetaState.can_buy(id)


func _buy(id: String) -> void:
	if not MetaState.buy(id):
		return
	_shard_count.text = str(MetaState.shards)
	(_menu.get_node("Altar/Content/Sub") as Label).text = _altar_sub()
	var fresh := _next_unlock_quest()
	_quests[0].queue_free()
	_quests[0] = fresh
	_open_altar()


func _wear(id: String) -> void:
	MetaState.equip(id)
	_open_altar()


func _fill_mirror(list: VBoxContainer) -> void:
	_label(list, "BEST FLOOR %d / %d  ·  FLOORS %d  ·  DEATHS %d  ·  FLIPS %d  ·  CHESTS %d  ·  CLOSE CALLS %d" % [
			RunState.best_floor, StageRule.LAST_FLOOR, MetaState.stat("floors"), MetaState.stat("deaths"),
			MetaState.stat("flips"), MetaState.stat("chests"), MetaState.stat("close_calls")], 16, BONE)
	_section(list, "ACT MASTERY", STAR_RULES)
	for act in range(1, StageRule.ACT_COUNT + 1):
		var side := _entry(list, "ACT %s  ·  %s" % [ROMAN[act - 1], StageRule.ACT_NAMES[act - 1].to_upper()],
				"" if MetaState.is_act_unlocked(act) else "Locked.", ACT_TINTS[act - 1].lightened(0.35))
		var stars := HBoxContainer.new()
		stars.alignment = BoxContainer.ALIGNMENT_END
		side.add_child(stars)
		_stars(stars, MetaState.stars_of(act))
	var done := Unlocks.CHALLENGES.filter(func(challenge: Dictionary) -> bool:
		return MetaState.stat(challenge["stat"]) >= challenge["goal"]).size()
	_section(list, "CHALLENGES  ·  %d / %d" % [done, Unlocks.CHALLENGES.size()], "Each one pays out the moment its count gets there.")
	for challenge: Dictionary in Unlocks.CHALLENGES:
		var count := MetaState.stat(challenge["stat"])
		var finished: bool = count >= challenge["goal"]
		var side := _entry(list, challenge["name"], challenge["text"], GOLD if finished else BONE)
		_note(side, "DONE" if finished else "%d / %d" % [count, challenge["goal"]], GOLD if finished else BONE)
		var reward: String = Unlocks.item(challenge["item"])["name"] if challenge.has("item") else "+%d SHARDS" % challenge["shards"]
		_note(side, reward, DIM)


func _fill_bestiary(list: VBoxContainer) -> void:
	for beast: Dictionary in Lore.BESTIARY:
		if MetaState.stat(beast["seen"]) == 0:
			_entry(list, "???", "Not met yet.  " + beast["hint"], DIM)
			continue
		var side := _entry(list, beast["name"], beast["rule"] + "\n\n" + beast["lore"], BLOOD, Art.tex(ART + "beast_%s.png" % beast["id"]))
		for count: Array in beast["counts"]:
			_note(side, "%s  %d" % [count[0], MetaState.stat(count[1])], BONE)


func _fill_archive(list: VBoxContainer) -> void:
	_section(list, "ENDINGS", "Each act's ending plays the first time its Gate falls.")
	for act in range(1, StageRule.ACT_COUNT + 1):
		var title := "ACT %s  ·  %s" % [ROMAN[act - 1], StageRule.ACT_NAMES[act - 1].to_upper()]
		if MetaState.stat("clears_act_%d" % act) > 0:
			_entry(list, title, Lore.ACT_ENDINGS[act - 1], GOLD)
		else:
			_entry(list, title, "Unread. Clear this act's Gate.", DIM)
	if MetaState.stat("deep_runs") > 0:
		_entry(list, "THE TRUE ENDING", Lore.TRUE_ENDING, GOLD)
	else:
		_entry(list, "???", "Floor 1 to floor 50 in one night, without waking.", DIM)
	var found := mini(MetaState.notes_found, Lore.NOTES.size())
	_section(list, "NOTES  ·  %d / %d" % [found, Lore.NOTES.size()], "Left by the others. Found in chests and on each act's quiet fifth floor.")
	for i in found:
		_entry(list, "NOTE %d" % (i + 1), Lore.NOTES[i], BONE)


## The player's options (Settings). Every change is saved and applied at once, so the menu music answers its sliders.
func _fill_settings(list: VBoxContainer) -> void:
	_section(list, "SOUND", "Music is the score. Effects are everything else: steps, breath, his approach.")
	_slider_setting(list, "MASTER", "", Settings.master, Vector2(0, 1), func(at: float) -> void: Settings.master = at)
	_slider_setting(list, "MUSIC", "", Settings.music, Vector2(0, 1), func(at: float) -> void: Settings.music = at)
	_slider_setting(list, "EFFECTS", "", Settings.sfx, Vector2(0, 1), func(at: float) -> void: Settings.sfx = at)
	_section(list, "CONTROLS", "Mouse and gamepad stick alike.")
	_slider_setting(list, "LOOK SENSITIVITY", "", Settings.sensitivity, Settings.SENSITIVITY_RANGE,
			func(at: float) -> void: Settings.sensitivity = at)
	_toggle_setting(list, "INVERT LOOK", "Push up to look down.", Settings.invert_y,
			func(on: bool) -> void: Settings.invert_y = on)
	_section(list, "DISPLAY", "The maze is meant to be dark.")
	_slider_setting(list, "BRIGHTNESS", "Raise it until you can read the far walls, no further.", Settings.brightness,
			Settings.BRIGHTNESS_RANGE, func(at: float) -> void: Settings.brightness = at)
	if not OS.has_feature("web"):  # in a browser, the page's own fullscreen button does it
		_toggle_setting(list, "FULLSCREEN", "", Settings.fullscreen, func(on: bool) -> void: Settings.fullscreen = on)
	_section(list, "COMFORT", "For motion sickness and light sensitivity.")
	_toggle_setting(list, "REDUCE FLASHING", "Dims the full-screen flashes. No lightning on the menu.",
			Settings.reduce_flashing, func(on: bool) -> void: Settings.reduce_flashing = on)
	_toggle_setting(list, "REDUCE MOTION", "No camera roll on a flip. No tilt, shake or head-bob.",
			Settings.reduce_motion, func(on: bool) -> void: Settings.reduce_motion = on)


## A setting on a scale: a slider in the entry's side column under its value, as a percentage.
func _slider_setting(list: Control, title: String, text: String, value: float, limits: Vector2, set_to: Callable) -> void:
	var side := _entry(list, title, text, BONE)
	side.custom_minimum_size.x = SIDE_W
	var shown := _label(side, _percent(value), 15, DIM)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var slider := HSlider.new()
	slider.name = title.to_pascal_case()
	slider.min_value = limits.x
	slider.max_value = limits.y
	slider.step = SETTING_STEP
	slider.value = value
	slider.scrollable = false  # the wheel scrolls the list, not the setting under it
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
	slider.mouse_entered.connect(slider.grab_focus)  # one highlight for mouse and keys, like _hoverable
	slider.value_changed.connect(func(at: float) -> void:
		shown.text = _percent(at)
		set_to.call(at)
		_settings_changed()
	)
	side.add_child(slider)


## A setting that's on or off: the side button reads ON or OFF, and pressing it flips the setting.
func _toggle_setting(list: Control, title: String, text: String, on: bool, set_to: Callable) -> void:
	var side := _entry(list, title, text, BONE)
	side.custom_minimum_size.x = SIDE_W
	var button := _text_button(side, "ON" if on else "OFF", 17)
	button.name = title.to_pascal_case()
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.toggle_mode = true
	button.button_pressed = on
	button.toggled.connect(func(pressed: bool) -> void:
		button.text = "ON" if pressed else "OFF"
		set_to.call(pressed)
		_settings_changed()
	)


func _settings_changed() -> void:
	Settings.save()
	Settings.apply()


func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


func _section(list: Control, title: String, hint: String) -> void:
	_gap(list, 8)
	_label(list, title, 20, BLOOD)
	_label(list, hint, 14, DIM, _body).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## One framed line of a hub list: optional art (once it exists), the title in `tint`, the text, and a right-hand
## column for _note / _action (returned).
func _entry(list: Control, title: String, text: String, tint: Color, art: Texture2D = null) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _entry_style(tint))
	list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	if art != null:
		_image(row, art, TextureRect.STRETCH_KEEP_ASPECT_COVERED).custom_minimum_size = ENTRY_ART
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_label(words, title, 18, tint)
	if not text.is_empty():
		_label(words, text, 15, BONE, _body).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(side)
	return side


## An entry's frame: hub_entry.png as a tinted 9-slice once it exists, else a flat panel edged in `tint`.
func _entry_style(tint: Color) -> StyleBox:
	if ResourceLoader.exists(ART + "hub_entry.png"):
		var frame := StyleBoxTexture.new()
		frame.texture = load(ART + "hub_entry.png")
		frame.set_texture_margin_all(ENTRY_SLICE)
		frame.set_content_margin_all(14)
		frame.modulate_color = tint.lerp(Color.WHITE, 0.5)
		return frame
	var style := _panel_style(tint.darkened(0.45), 1)
	style.set_content_margin_all(12)
	return style


func _note(side: VBoxContainer, text: String, color: Color) -> void:
	side.custom_minimum_size.x = SIDE_W
	_label(side, text, 15, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## A button in an entry's side column, named after what it acts on (focus survives a rebuild).
func _action(side: VBoxContainer, id: String, text: String, action: Callable) -> Button:
	side.custom_minimum_size.x = SIDE_W
	var button := _text_button(side, text, 17)
	button.name = id
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.add_theme_color_override("font_disabled_color", DIM)
	button.pressed.connect(action)
	return button


func _build_audio() -> void:
	_music = AudioStreamPlayer.new()
	_music.stream = load(MUSIC)
	(_music.stream as AudioStreamMP3).loop = true
	_music.volume_db = SILENT_DB
	_music.bus = Settings.MUSIC_BUS
	add_child(_music)
	_music.play()
	_flip_sfx = AudioStreamPlayer.new()
	_flip_sfx.stream = load(FLIP_SFX)
	_flip_sfx.volume_db = -6.0
	_flip_sfx.bus = Settings.SFX_BUS
	add_child(_flip_sfx)
	_thunder = Timer.new()
	_thunder.one_shot = true
	_thunder.timeout.connect(_on_thunder)
	add_child(_thunder)


# --- Helpers ----------------------------------------------------------------------------------

## A dropped-in UI face wins; otherwise a condensed bold system face.
func _base_font() -> Font:
	if ResourceLoader.exists(UI_FONT):
		return load(UI_FONT)
	var system := SystemFont.new()
	system.font_names = PackedStringArray(["Oswald", "Bebas Neue", "Impact", "Arial Narrow", "sans-serif"])
	return system


func _tracked(base: Font, spacing: int) -> Font:
	var font := FontVariation.new()
	font.base_font = base
	font.spacing_glyph = spacing
	return font


func _label(parent: Node, text: String, font_size: int, color: Color, font: Font = null) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font if font else _display)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if font_size >= 16:  # big type sits on busy art; small type would just blur
		label.add_theme_constant_override("outline_size", floori(font_size / 6.0))
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	parent.add_child(label)
	return label


func _text_button(parent: Node, text: String, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.flat = true
	button.add_theme_font_override("font", _display)
	button.add_theme_font_size_override("font_size", font_size)
	for state in ["font_color", "font_pressed_color"]:
		button.add_theme_color_override(state, BONE)
	for state in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, BLOOD)
	parent.add_child(button)
	_hoverable(button)
	return button


## Hover grabs focus, so mouse and keyboard/gamepad share one highlighted state.
func _hoverable(button: Button) -> void:
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.mouse_entered.connect(button.grab_focus)
	button.mouse_exited.connect(func() -> void:
		if button.has_focus():
			button.release_focus()
	)


func _image(parent: Node, texture: Texture2D, stretch: TextureRect.StretchMode, fill := false) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = stretch
	if fill:
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(rect)
	return rect


## Frame art over the whole of `parent` as a 9-slice drawn at one scale (fitted to its height), so the ornate ends
## (FRAME_CAP px of the art each) keep their shape however wide the plate gets.
func _plate(parent: Control, texture: Texture2D) -> NinePatchRect:
	var plate := NinePatchRect.new()
	plate.texture = texture
	plate.patch_margin_left = FRAME_CAP
	plate.patch_margin_right = FRAME_CAP
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(plate)
	var fit := func() -> void:
		var k := parent.size.y / texture.get_height()
		if k > 0.0:
			plate.scale = Vector2.ONE * k
			plate.size = parent.size / k
	parent.resized.connect(fit)
	fit.call()
	return plate


func _holder(parent: Node, holder_name: String) -> Control:
	var holder := Control.new()
	holder.name = holder_name
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(holder)
	return holder


func _place(node: Control, at: Vector2, extent: Vector2) -> void:
	node.position = at
	node.size = extent


func _icon(index: Icon) -> AtlasTexture:
	return _atlas(_icons, Rect2(Vector2(index % ICON_COLUMNS, floori(index / float(ICON_COLUMNS))) * ICON_CELL,
			Vector2.ONE * ICON_CELL))


func _atlas(texture: Texture2D, region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = region
	return atlas


func _panel_style(border: Color, width: int, fill := PANEL_FILL) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(6)
	return style


func _gradient(from: Color, to: Color, fill_to: Vector2) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.fill_to = fill_to
	texture.gradient = Gradient.new()
	texture.gradient.set_color(0, from)
	texture.gradient.set_color(1, to)
	return texture


func _glow_texture(color: Color, pixels: int) -> GradientTexture2D:
	var texture := _gradient(color, Color(color, 0.0), Vector2(0.5, 0.0))
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.width = pixels
	texture.height = pixels
	return texture


func _gap(parent: Node, height: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(gap)
