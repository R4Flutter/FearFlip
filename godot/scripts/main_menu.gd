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
const FriendsDrawer := preload("res://scripts/friends_drawer.gd")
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
## Room for a row's words between its icon and the frame's right ornament.
const ROW_TEXT_W := 165.0
## Smallest size _fit shrinks a label to.
const MIN_FONT := 8
const RIGHT_W := 454.0
## BGMI's corner (user, 18 Oct 2026): your avatar, name, level and title over the menu column; it opens the profile.
const PROFILE_CARD := Rect2(24, 16, 268, 114)
## The card's words, inside lobby_card.png's dark panel (card coordinates).
const CARD_TEXT := Rect2(110, 31, 128, 54)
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
## The big button's two lines fit inside ui_play_button.png's glowing panel (~313x63 at PLAY_SIZE) beside the arrow.
const PLAY_WORDS_W := 250.0
const PLAY_WORDS_GAP := -9
## Lifts the words: a label's line box has more room under the caps than over them.
const PLAY_WORDS_LIFT := 7.0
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
## VERSUS's room: the key art sinks under this crimson dark (alpha ROOM_VEIL, over ROOM_VEIL_TIME s) while a room is
## open (LobbyStage.set_room); the Devil only stands behind your body once your friend is in (set_friend).
const ROOM_DARK := Color(0.06, 0.0, 0.015)
## A room made on a code the relay says is taken moves to a new code, at most this many times in a row.
const ROOM_TRIES := 3
## The room's name plates (BGMI's squad plates): yours and the Devil's (your friend), each this big, PLATE_GAP px apart,
## PLATE_DROP px under your platter's near rim.
const PLATE_SIZE := Vector2(200, 62)
const PLATE_GAP := 14.0
const PLATE_DROP := 10.0
const ROOM_VEIL := 0.72
const ROOM_VEIL_TIME := 0.8
const TAP_SLOP := 8.0
## Under the body (user, 22 Nov 2026: "a room for changing character ... outfit"): WARDROBE, and beside it while a
## season's gift waits, its glowing button. Its foot sits this far above the screen's (design px); the gift's glow pulses
## this fast (rad/s); the gift card opens on its own once a launch, this long after the dashboard comes in.
const LOBBY_BAR_LIFT := 22.0
const LOBBY_CHIP := Vector2(200, 46)
const GIFT_PULSE := 3.2
const GIFT_AFTER := 1.6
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
const SCREEN_SIZE := Vector2(980, 556)
const SIDE_W := 170.0
const ENTRY_ART := Vector2(120, 72)
## hub_entry.png, once it lands, frames every entry as a 9-slice with corners this wide.
const ENTRY_SLICE := 24.0
## A page (hub screens, the act picker, the guide, the profile) opens over its art at this strength, under a top bar
## this tall: BACK, the title, your shards (_page_bar). Pop-ups (the season card) keep the dashboard dimmed behind.
const PAGE_ART_ALPHA := 0.55
const PAGE_BAR_H := 76.0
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
## Settings sliders move in 5% steps (arrow keys and stick too).
const SETTING_STEP := 0.05
const ALTAR_SECTIONS := [
	["hero", "CHARACTERS", "Who you play: in the lobby, in every maze, in VERSUS."],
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
## A cleared act's card art, under its gold seal: done, not locked, so lighter than LOCKED_TINT.
const CLEARED_TINT := Color(0.5, 0.48, 0.5)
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
## HOW_TO's rows that name keys, as a phone has them (TouchControls).
const HOW_TO_TOUCH := {
	0: ["STICK  ·  DRAG", "Walk with the stick, look with a drag anywhere else. Push the stick up past its ring to sprint; the torch button is your flashlight."],
	2: ["KEYS", "Keys hide in boxes down dead ends; by a box, tap the chest button to open it. Some are empty. Your map shows every box. Find every key, then open the chest."],
	5: ["PAUSE", "The button top left. Restart the act from there."],
}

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
var _lobby_bar: HBoxContainer
var _gift_chip: Button
var _gift_glow: TextureRect
var _gift_card: GiftCard
## The gift card has shown itself this launch (it never pops up twice; its button stays).
static var _gift_offered := false
var _flash: ColorRect
var _atmos: ShaderMaterial
var _logo: Control
var _safe: SafeArea
var _flip_word: TextureRect
var _menu: VBoxContainer
var _how_row: Button
var _quit: Button
var _embers: CPUParticles2D
var _right: Control
var _top_bar: HBoxContainer
var _profile_card: Button
## The friends drawer on the left edge (null in a build with no VERSUS relay).
var _friends: FriendsDrawer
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
## The third tile (JOIN A FRIEND; LEAVE THE ROOM while in one), and true once your friend's HELLO came: the Devil behind
## you is them, and the host's big button reads PLAY.
var _versus_join: Control
var _friend_in := false
## The friends asked into the room you made (FriendsDrawer._invite): asked again if the relay says its code was taken
## and the room moves to another.
var _room_invites: Array[String] = []
## Rooms made in a row whose code the relay said was taken: past ROOM_TRIES, it stops trying.
var _room_tries := 0
## The room's name plates under the platters (_paint_plates), and what they were last painted from.
var _plates: Control
var _plate_key := ""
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
	if RunState.is_tutorial():
		MetaState.tutorial_done = true  # played through, skipped or left after a death: it never plays on its own again
		MetaState.save()
	if not RunState.is_campaign():
		RunState.leave_daily()  # the menu always holds the campaign (back from a race, its page shows)
	Net.leave()  # a room lives only through its match
	Season.take_move()  # the season plate shows the ladder as it stands: a move no result page played is old news
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_body = _base_font()
	_display = _tracked(_body, 1)
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_frame = load(ART + "ui_frame.png")
	_frame_active = load(ART + "ui_frame_active.png")
	_icons = load(ART + "ui_icons.png")
	_build_stage()
	_safe = SafeArea.new()  # the columns and corners, clear of a phone's notch; the key art fills the screen
	add_child(_safe)
	_build_column()
	_build_right()
	_build_lobby_bar()
	_build_friends()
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
	# A first launch goes straight into the tutorial, out of the black (user, 21 Oct 2026); an invite link opens its room.
	if RunState.is_game() and Tutorial.due() and Portal.invite_room().is_empty():
		RunState.start_tutorial()
		_start(true)
	else:
		_intro()
		if Season.announce():
			MetaState.save()
			_open_season_card()
		else:
			_offer_gift(GIFT_AFTER)


func _process(delta: float) -> void:
	# Decorative parallax trails the mouse with exponential smoothing, so it has weight, not a hard lock.
	var target := (get_local_mouse_position() / size - Vector2(0.5, 0.5)) * -2.0 * PARALLAX_PX
	_parallax = _parallax.lerp(target, 1.0 - exp(-PARALLAX_FOLLOW * delta))
	_stage.position = Vector2(-BLEED, -BLEED) + _parallax
	# The body rides the key art (parallax, intro zoom, drift), so its boots stay on one spot of the painted floor.
	# A taller screen (a 16:10 laptop, a 4:3 tablet) keeps the 720-high design in its middle, not against its top.
	var drop := maxf(size.y - VIEW.y, 0.0) * 0.5
	_menu.position.y = MENU_TOP + drop
	_profile_card.position.y = PROFILE_CARD.position.y + drop
	_right.offset_top = drop
	_logo.position.y = LOGO_TOP + drop
	if _quit != null:
		_quit.position.y = VIEW.y - 40 + drop
	_embers.position = Vector2(size.x * 0.5, size.y + 20)  # off the bottom edge of any screen, across all of it
	_embers.emission_rect_extents.x = size.x * 0.55
	_lobby.position = _stage.get_transform() * (LOBBY.position + Vector2(BLEED, BLEED + drop))
	_lobby.scale = _stage.scale
	_lobby.parallax = _parallax / PARALLAX_PX
	_lobby_bar.visible = _screen == null and not _room_on  # a hub screen has the floor; a room's plates hang there
	_lobby_bar.position = Vector2(_lobby.position.x + _lobby.size.x * _lobby.scale.x * 0.5 - _lobby_bar.size.x * 0.5,
			VIEW.y - LOBBY_CHIP.y - LOBBY_BAR_LIFT + drop)
	if _gift_glow != null and _gift_chip.visible:
		_gift_glow.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.001 * GIFT_PULSE)
	_plates.visible = _room_on and _lobby.in_room() and _can_slide()
	for plate: Control in _plates.get_children():  # side by side under the pair, wherever the camera has it
		var slot: int = plate.get_meta("slot")
		plate.position = _lobby.plate_point() + Vector2((slot - 1) * PLATE_SIZE.x + (slot - 0.5) * PLATE_GAP, PLATE_DROP)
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
	# Nothing is focused until asked (so the demon doesn't wake on load); the first nav key lands on the page's big
	# button (PLAY on the campaign's), the one PLAY there is.
	if get_viewport().gui_get_focus_owner() == null and (event.is_action_pressed("ui_down")
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_accept")):
		var big := [_play, _race_play, _versus_play][_page] as Button
		(big if big != null and not big.disabled else _menu.get_child(0) as Control).grab_focus()
		accept_event()


# --- Flow -------------------------------------------------------------------------------------

## One tap (plans/06 G1): resume the run in progress, else start the act PLAY names (MetaState.play_act: the newest act
## not cleared yet, the Abyss once they all are; never a cleared act).
func _play_now() -> void:
	if _leaving:
		return
	if not RunState.has_progress() and not RunState.start_run(MetaState.play_act()):
		return
	_start()


## The Guide's PLAY THE TUTORIAL: the guided floor again (Tutorial). A run in progress waits in its save.
func _play_tutorial() -> void:
	if not _leaving:
		RunState.start_tutorial()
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
	var act := RunState.act() if RunState.has_progress() else MetaState.play_act()
	_fence(_acts)
	var card := _acts.find_child("Act%d" % act, true, false) as Button
	(card if card != null and not card.disabled else _acts.get_meta("back") as Control).grab_focus()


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
	_plates = _holder(self, "Plates")

	var embers := CPUParticles2D.new()
	_embers = embers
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
	_safe.add_child(_menu)
	# One PLAY (user, 24 Nov 2026: "two play button options"): the big button on the right is it, and it reads CONTINUE
	# while a run waits (_play_words); the column starts at NEW RUN.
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
		_quit = _text_button(_safe, "QUIT", 14)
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
	var big := _fit(_label(content, title, 22, BONE), ROW_TEXT_W)
	big.name = "Title"
	big.position = Vector2(74, 6)
	var small := _fit(_label(content, sub, 11, DIM), ROW_TEXT_W)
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
	_safe.add_child(_right)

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
	if not Net.server().is_empty():  # a build with no relay (a Store build before the server is up) has no VERSUS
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


## The season (plans/14) in the top bar's free corner, left of the pills, a button into YOUR SEASON: its name in its
## accent; your tier and the way up, with the bar through this tier; the Lantern. Before Season 1: when it opens.
func _season_line() -> void:
	if not Season.on:
		return
	var n := Season.current()
	var theme := Season.theme(maxi(n, 1))
	var plate := Button.new()
	plate.name = "SeasonPlate"
	plate.tooltip_text = "Your season"
	# A quiet ink plate (drawn just outside the words, so they keep their places) that lights gold under the pointer:
	# the season reads as a button, not loose words in the corner.
	for state: String in ["normal", "pressed", "disabled", "hover", "focus"]:
		var look := StyleBoxFlat.new()
		look.bg_color = Color(INK, 0.55)
		look.border_color = Color(GOLD, 0.8) if state in ["hover", "focus"] else Color(BRASS, 0.3)
		look.set_border_width_all(1)
		look.set_corner_radius_all(2)
		look.expand_margin_left = 10
		look.expand_margin_right = 6
		look.expand_margin_top = 4
		look.expand_margin_bottom = 2
		look.draw_center = state != "focus"  # focus draws over the hover box: its edge only
		plate.add_theme_stylebox_override(state, look)
	_campaign.add_child(plate)
	_place(plate, Vector2(0, 8), Vector2(SEASON_LINE_W, 58))
	plate.pressed.connect(_open_season)
	_hoverable(plate)
	var lines: Array[Label] = [_label(plate, "SEASON %d  ·  %s" % [maxi(n, 1), theme["name"]], SEASON_TITLE_SIZE, theme["accent"])]
	lines[0].name = "Season"
	if n <= 0:
		lines.append(_label(plate, "OPENS IN %s" % _span(Season.opens(1) - Season.now()), 11, BONE))
		lines[1].name = "SeasonTime"
	else:
		var way := Season.next_words()
		lines.append(_label(plate, Season.tier_name() + ("" if way.is_empty() else "  ·  " + way), 11, Season.TIERS[Season.tier()]["color"]))
		lines[1].name = "SeasonTier"
		var lit := Season.lit(Season.today())
		lines.append(_label(plate, ("LANTERN LIT  ·  ×%s TODAY" if lit else "TODAY'S DAILY LIGHTS ×%s") % Season.LANTERN, 10, GOLD if lit else DIM))
		lines[2].name = "SeasonLantern"
		ProfileScreen.bar(self, plate, Rect2(1, 37, SEASON_LINE_W * 0.6, 4), float(Season.progress().get("done", 1.0)), 1.0)
	for i in lines.size():
		lines[i].text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # never into the pills (every title fits: test_season)
		_place(lines[i], Vector2(0 if i == 0 else 1, [0.0, 19.0, 42.0][i]), Vector2(SEASON_LINE_W, 0))


## Your tier's crest at `at`, `extent` wide: crest_<tier>.png once it lands (Season.ART), else a disc edged in the tier's
## colour; the sub-tier's numeral over it (MINOTAUR, the top, has none).
func _crest(parent: Control, at: Vector2, extent: float) -> Control:
	var tier: Dictionary = Season.TIERS[Season.tier()]
	var art := Art.tex(Season.ART + "crest_%s.png" % tier["id"])
	var crest: Control
	if art == null:
		crest = ProfileScreen.disc(extent, tier["color"], 2)
		parent.add_child(crest)
	else:
		crest = _image(parent, art, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	crest.name = "Crest"
	_place(crest, at, Vector2.ONE * extent)
	if Season.tier() < Season.TIERS.size() - 1:
		var mark := _label(crest, Season.SUB_NUMERALS[Season.sub_tier()], roundi(extent * 0.36), tier["color"] if art == null else BONE)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_place(mark, Vector2.ZERO, Vector2.ONE * extent)
	return crest


func _open_season() -> void:
	_open_screen("YOUR SEASON", _fill_season, _campaign.find_child("SeasonPlate", true, false) as Control, "season")


## YOUR SEASON (plans/14): yours alone until the server checks every road, so no board and no places. The season, your
## tier and the way up, the Lantern, the seals, what pays, your record, seasons before, and a line to copy.
func _fill_season(list: VBoxContainer) -> void:
	var n := Season.current()
	var theme := Season.theme(maxi(n, 1))
	if n <= 0:
		_label(list, "SEASON 1  ·  %s  ·  OPENS IN %s" % [theme["name"], _span(Season.opens(1) - Season.now())], 18, theme["accent"])
		_entry(list, "50 NEW FLOORS, ONE LADDER", "Season 1 opens on %s at 09:00 UTC: the same 50 mazes for everyone for 8 weeks, and every road (the Daily, the 50 floors, the Long Night, VERSUS) pays dread toward your tier." % _month_day(
				Time.get_date_string_from_unix_time(int(Season.opens(1))).substr(5, 5)), BONE)
		return
	_label(list, "SEASON %d  ·  %s  ·  %s LEFT" % [n, theme["name"], _span(Season.seconds_left(n, Season.now()))], 18, theme["accent"])
	var way := Season.next_words()
	var mine := _entry(list, Season.tier_name(), "%d dread this season%s. Only you see your ladder until the server checks every road." % [
			Season.dread, "" if way.is_empty() else "  ·  " + way], Season.TIERS[Season.tier()]["color"])
	_action(mine, "CopySeason", "COPY", _copy_season)
	var lit := Season.lit(Season.today())
	_entry(list, "LANTERN LIT  ·  ×%s TODAY" % Season.LANTERN if lit else "THE LANTERN IS OUT",
			"Real play on today's Daily lights it, ranked or practice: take a key, escape a floor or explore %d cells. Lit, all you earn until 00:00 UTC counts ×%s. %d lit day%s in a row; every %d gives a Ward, which takes your next VERSUS loss.%s" % [
			Season.LANTERN_CELLS, Season.LANTERN, Season.lantern_streak, "" if Season.lantern_streak == 1 else "s", Season.WARD_DAYS,
			"  WARD READY." if Season.ward else ""], GOLD if lit else DIM)
	_section(list, "SEALS", "The top tiers open only once their seal is broken this season.")
	for t: Dictionary in Season.TIERS:
		if t.has("seal"):
			var broken := Season.seal_broken(t["seal"])
			_note(_entry(list, "%s  ·  FROM %d" % [t["name"], t["from"]], Season.SEALS[t["seal"]], t["color"] if broken else DIM),
					"BROKEN" if broken else "SEALED", GOLD if broken else DIM)
	_section(list, "WHAT PAYS", "Only progress that can't repeat: a ranked Daily floor (its medal), a better season record on any of the 50 floors (a Gate's first escape pays more), each Long Night medal new this week, and a VERSUS round (%d a day count, %d against one rival). From PLATINUM up a lost round costs %d, and you never drop a tier." % [
			Season.VERSUS_ROUNDS, Season.VERSUS_RIVAL_ROUNDS, Season.VERSUS_LOSS])
	_entry(list, "YOUR RECORD  ·  MEDALS %d / %d" % [Season.medal_count(), StageRule.LAST_FLOOR * Race.MEDALS.size()],
			"%d of %d floors escaped this season." % [Season.medals.size(), StageRule.LAST_FLOOR], GOLD)
	for past: Dictionary in Season.history:
		_entry(list, "SEASON %d  ·  %s" % [past["season"], str(past.get("tier", "bronze")).to_upper()],
				"%d dread  ·  %d medals" % [past.get("dread", 0), past["medals"]], DIM)


func _copy_season() -> void:
	Daily.copy(Season.share_text())
	(_screen.find_child("CopySeason", true, false) as Button).text = "COPIED"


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
	var box := _modal("SEASON %d  ·  %s" % [n, theme["name"]], "", true)
	box.custom_minimum_size = Vector2(700, 0)
	_season_card = box.get_meta("modal")
	_season_card.name = "SeasonCard"
	(box.get_child(0) as Label).add_theme_color_override("font_color", theme["accent"])
	var until := _month_day(Time.get_date_string_from_unix_time(int(Season.opens(n + 1))).substr(5, 5))
	for line: String in ["50 NEW FLOORS, the same mazes for everyone until %s: learn them, and they stay learned." % until,
			"FROM ACT II: " + str(theme["text"]),
			"Every floor's medal starts over: BRONZE to escape it, then SILVER, GOLD and DEVIL for pace."]:
		var words := _label(box, line, 17, BONE, _body)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gap(box, 6)
	var go := _text_button(box, "ENTER THE SEASON", 20)
	go.name = "EnterSeason"
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.custom_minimum_size.x = 280
	go.pressed.connect(_close_season_card)
	chip(go, true)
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
	_offer_gift(0.4)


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
## and title (lobby_card.png behind them once it exists). It opens the profile.
## No hover on it (user, 24 Nov 2026: "remove profile hover & red color box"): the pointer neither focuses it nor pops
## a tooltip, and focus draws no box; a press still squeezes it.
func _build_profile_card() -> void:
	_profile_card = Button.new()
	_profile_card.name = "Profile"
	_safe.add_child(_profile_card)
	_place(_profile_card, PROFILE_CARD.position, PROFILE_CARD.size)
	_profile_card.pivot_offset = PROFILE_CARD.size * 0.5
	var idle: StyleBox = StyleBoxEmpty.new() if Art.tex(ProfileScreen.ART + "lobby_card.png") != null else _panel_style(PANEL_BORDER, 1)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		_profile_card.add_theme_stylebox_override(state, idle)
	_profile_card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_profile_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_profile_card.pressed.connect(_open_profile)
	_profile_card.button_down.connect(_press.bind(_profile_card, true))
	_profile_card.button_up.connect(_press.bind(_profile_card, false))
	_paint_profile_card()


func _paint_profile_card() -> void:
	for child in _profile_card.get_children():
		child.queue_free()
	var art := Art.tex(ProfileScreen.ART + "lobby_card.png")
	if art != null:
		_image(_profile_card, art, TextureRect.STRETCH_SCALE, true)
	var at := Profile.progress(Profile.xp())
	ProfileScreen.framed_avatar(self, _profile_card, Vector2(8, 11), 92, Profile.wearing("avatar")["id"], Profile.wearing("frame")["id"])
	if Season.current() > 0:
		_crest(_profile_card, Vector2(72, 75), 30)  # your tier at the avatar's corner, where BGMI shows it (yours alone, plans/14)
	# Everything sits in lobby_card.png's dark panel (CARD_TEXT); the ID is on the profile screen, there's no room here.
	var x := CARD_TEXT.position.x
	var width := CARD_TEXT.size.x
	_fit(_label(_profile_card, Profile.shown_name(), 17, BONE), width).position = Vector2(x, CARD_TEXT.position.y)
	_label(_profile_card, "LV %d" % at.x, 12, BONE).position = Vector2(x, CARD_TEXT.position.y + 22)
	ProfileScreen.bar(self, _profile_card, Rect2(x + 40, CARD_TEXT.position.y + 30, width - 40, 6), at.y, at.z)
	_fit(_label(_profile_card, Profile.wearing("title")["name"], 11, GOLD), width).position = Vector2(x, CARD_TEXT.position.y + 38)
	Profile.publish()  # the player directory's copy of your card, as it now reads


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
	var chest_x := QUEST_SIZE.x - 72.0
	_fit(_label(panel, title, 17, BONE), chest_x - 94).position = Vector2(86, 11)
	_fit(_label(panel, hint, 11, DIM), chest_x - 95).position = Vector2(87, 34)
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
	var words := _play_words()
	_play = _big_button(_campaign, "BigPlay", words[0], words[1])
	_play.pressed.connect(_play_now)
	if words[0] == "PLAY" and MetaState.play_act() == 0:  # every act out is cleared and the Abyss isn't open
		_play.disabled = true
		(_play.get_node("Content") as CanvasItem).modulate.a = 0.55


## The big button's two lines: CONTINUE and where the run waits, else PLAY and the act it starts (MetaState.play_act:
## a cleared act never starts again).
func _play_words() -> Array[String]:
	if RunState.has_progress():
		var rule := StageRule.for_floor(RunState.current_floor)
		var where := "DEPTH %d" % rule.floor_in_act if rule.act == StageRule.ABYSS_ACT \
				else "FLOOR %d / %d" % [rule.floor_in_act, StageRule.FLOORS_PER_ACT]
		return ["CONTINUE", "%s  ·  %s" % [where, rule.act_name.to_upper()]]
	var act := MetaState.play_act()
	if act == 0:
		var next := mini(MetaState.acts_unlocked + 1, StageRule.ACT_COUNT)
		return ["PLAY", "ACT %d  ·  COMING SOON" % next]
	if act == StageRule.ABYSS_ACT:
		return ["PLAY", "THE ABYSS  ·  DEEPEST %d" % MetaState.abyss_best]
	return ["PLAY", "ACT %d  ·  %s" % [act, StageRule.ACT_NAMES[act - 1].to_upper()]]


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
	line.offset_top = -PLAY_WORDS_LIFT
	line.offset_bottom = -PLAY_WORDS_LIFT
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
	words.add_theme_constant_override("separation", PLAY_WORDS_GAP)
	line.add_child(words)
	_fit(_label(words, title, 42, Color.WHITE), PLAY_WORDS_W)
	var under := _fit(_label(words, sub, 12, BONE, _tracked(_body, 3)), PLAY_WORDS_W)
	under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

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
	if Portal.ready() or not Race.server.is_empty():
		_race_board = _race_tile(page, QUEST_TOP + 2 * step, Icon.CHART, "THE BOARD", "TOP 3 & TOP 1%, 5%, 10% WIN TROPHIES", "")
		Race.sync(_on_race_board)
	else:  # no board in this build (desktop): this week's medals in its place, never a "not in this version"
		_race_tile(page, QUEST_TOP + 2 * step, Icon.STAR, "THIS WEEK'S MEDALS", "BEAT %s FOR THE DEVIL'S OWN"
				% Race.format(times["devil"]), "%d / %d" % [Race.medals.size(), Race.MEDALS.size()])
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
	var head := _fit(_label(panel, title, 17, BONE), QUEST_SIZE.x - 130)
	head.name = "Title"
	head.position = Vector2(86, 11)
	var under := _fit(_label(panel, hint, 11, DIM), QUEST_SIZE.x - 130)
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
## (click to switch, before anyone joins), a friend's code to type (LEAVE THE ROOM while in one); the big button, as
## BGMI's lobby has it (user, 15 Nov 2026): CREATE, INVITE while you wait, PLAY once your friend is in (the host starts
## the match; the friend's reads READY); the two roles.
func _build_versus_page() -> void:
	var page := _page_holder("Versus")
	page.visible = false
	var step := QUEST_SIZE.y + 10
	_versus_room = _race_tile(page, QUEST_TOP, Icon.DEMON, "VERSUS  ·  1v1", "", "")
	_tile_button(_versus_room, "CopyCode", _copy_code)
	_versus_mode = _race_tile(page, QUEST_TOP + step, Icon.TARGET, TouchControls.keyless("MODE  ·  CLICK"), "", "")
	_tile_button(_versus_mode, "SwitchMode", _switch_mode)
	var join := _race_tile(page, QUEST_TOP + 2 * step, Icon.MAIL, "JOIN A FRIEND", "TYPE IT, THEN ENTER", "")
	_versus_join = join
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
	_tile_button(join, "Leave", _leave_room)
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


## The room's state on the page: its code, who is in (or why the link closed), the mode, what the big button does now
## (_versus_pressed), the way out, and the squad on the lobby floor (_paint_plates).
func _paint_versus() -> void:
	if _versus_room == null:
		return
	# A hint beside the big code stays short; a long one (idle, or why the link closed) gets the tile to itself.
	var in_room := _in_room()
	var friend := in_room and _friend_in
	var hint := _versus_room.get_node("Hint") as Label
	(_versus_room.get_node("Value") as Label).text = Net.code if in_room else ""
	if not Net.problem.is_empty():
		hint.text = Net.problem
	elif _versus_starting:
		hint.text = "LOADING THE ROUND"
	elif in_room and Net.peer_here:
		hint.text = "%s IS IN" % Versus.peer().left(12)
	elif in_room and Net.connected():
		hint.text = TouchControls.keyless("WAITING  ·  CLICK TO COPY") if Versus.host else "JOINING..."
	elif in_room:
		hint.text = "CONNECTING..."
	else:
		hint.text = "ONE OF YOU IS THE DEVIL  ·  ROLES SWAP"
	if Net.problem.is_empty() and not _versus_note.is_empty() and Time.get_ticks_msec() - _versus_note_at < 2000:
		hint.text = _versus_note
	var mode := "HARD" if Versus.hard else "EASY"
	var guest := in_room and not Versus.host  # the host's pick comes with the deal
	(_versus_mode.get_node("Value") as Label).text = "" if guest else mode
	(_versus_mode.get_node("Hint") as Label).text = "THE HOST PICKS IT" if guest else ("NO MAP  ·  NO DEVIL CAM"
			if Versus.hard else "RUNNER HAS MAP + DEVIL CAM")
	(_versus_join.get_node("Title") as Label).text = "LEAVE THE ROOM" if in_room else "JOIN A FRIEND"
	(_versus_join.get_node("Hint") as Label).text = "IT CLOSES BEHIND YOU" if in_room else "TYPE IT, THEN ENTER"
	(_versus_join.get_node("Leave") as Button).visible = in_room
	_versus_code.visible = not in_room
	var words := _versus_play.find_children("*", "Label", true, false)
	var says: Array[String] = ["CREATE", "PRIVATE ROOM  ·  %s" % mode]
	if guest:
		says = ["READY", "THE HOST STARTS THE MATCH" if friend else "JOINING  ·  %s" % Net.code]
	elif friend:
		says = ["PLAY", "VS %s  ·  %s" % [Versus.peer().left(12), mode]]
	elif in_room:
		says = ["INVITE", "SEND THE CODE  ·  %s" % Net.code]
	(words[0] as Label).text = says[0]
	(words[1] as Label).text = says[1]
	(_versus_play.get_node("Content") as CanvasItem).modulate.a = 0.55 if guest else 1.0  # not theirs to press
	_set_room(in_room)
	_paint_plates()


## In a room whose link holds (one that closed reads as none: CREATE makes another).
func _in_room() -> bool:
	return not Net.code.is_empty() and Net.problem.is_empty()


## The big button: CREATE a room (CrazyGames shows its Invite button meanwhile), INVITE (its code to send) while you
## wait in it, PLAY once your friend is in: the host deals the match, and its first round opens with the grab.
func _versus_pressed() -> void:
	if _leaving or _versus_starting:
		return
	if not _in_room():
		_open_room(Net.new_code(), true)
	elif not Versus.host:
		_say_versus("ONLY THE HOST STARTS")
	elif not _friend_in:
		_copy_code()
	elif Net.peer_here and Net.connected():
		Versus.match_seed = Versus.new_seed()
		Versus.round_number = 1
		Net.send(Versus.deal(GrabScene.LENGTH))
		_begin_versus()


## The third tile while in a room: out of it (the Devil lets go, the platters go dark).
func _leave_room() -> void:
	if _leaving or _versus_starting:
		return
	Net.leave()
	_friend_in = false
	Portal.hide_invite()
	_paint_versus()


## A short note over the room's state.
func _say_versus(note: String) -> void:
	_versus_note = note
	_versus_note_at = Time.get_ticks_msec()
	_paint_versus()


## The squad on the lobby floor (user, 15 Nov 2026: "players can see other people's profiles"; "second player will be
## devil"): your friend is the Devil behind you, its platter red once they are in, and two name plates under the pair
## open their player's profile (yours; theirs compared with you). The Devil's invites until someone comes. Built again
## only when what they show changes.
func _paint_plates() -> void:
	var friend := _room_on and _friend_in
	_lobby.set_friend(friend)
	var mine := Profile.card()
	var key := str([Versus.host, friend, Versus.peer_name, Versus.peer_card, mine, Profile.shown_name()]) if _room_on else ""
	if key == _plate_key:
		return
	_plate_key = key
	for child in _plates.get_children():
		_plates.remove_child(child)  # out now: the next plate takes its name
		child.queue_free()
	if not _room_on:
		return
	_name_plate(0, Profile.shown_name(), Profile.read_card(mine), Versus.host).pressed.connect(_open_profile)
	if not friend:
		_name_plate(1, "INVITE A DEVIL" if Versus.host else "JOINING...", {}, false).pressed.connect(_copy_code)
		return
	var plate := _name_plate(1, Versus.peer(), Versus.peer_card, not Versus.host)
	if Versus.peer_card.is_empty():  # an older game sends no card: a name, and nothing to open
		plate.disabled = true
	else:
		plate.pressed.connect(_open_profile.bind(Versus.peer_card.merged({"name": Versus.peer_name})))


## One name plate for slot `slot` (0 you, 1 your friend): the avatar in its frame, the name, level and title off
## `card` (Profile.read_card; {} = nobody yet: a + and what a press does), HOST on the one who starts the match.
func _name_plate(slot: int, title: String, card: Dictionary, leads: bool) -> Button:
	var edge: Color = DIM if card.is_empty() and slot == 1 else [GOLD, BLOOD][slot]
	var plate := Button.new()
	plate.name = "Plate%d" % slot
	plate.set_meta("slot", slot)
	_plates.add_child(plate)
	plate.size = PLATE_SIZE
	plate.pivot_offset = PLATE_SIZE * 0.5
	var idle := _panel_style(edge, 2, Color(0.05, 0.03, 0.06, 0.92))
	idle.shadow_color = Color(edge, 0.3)
	idle.shadow_size = 12
	var lit := idle.duplicate() as StyleBoxFlat
	lit.border_color = Color.WHITE
	lit.shadow_color = Color(edge, 0.6)
	for state: String in ["normal", "pressed", "disabled"]:
		plate.add_theme_stylebox_override(state, idle)
	plate.add_theme_stylebox_override("hover", lit)
	_hoverable(plate)
	plate.add_theme_stylebox_override("focus", lit)
	plate.button_down.connect(_press.bind(plate, true))
	plate.button_up.connect(_press.bind(plate, false))
	var text_x := 64.0
	var text_w := PLATE_SIZE.x - text_x - 10.0
	var under := "COPY THE ROOM CODE" if Versus.host else "ROOM %s" % Net.code
	if card.is_empty() and slot == 1:
		var plus := ProfileScreen.disc(46.0, edge, 2)
		plus.position = Vector2(8, 8)
		plate.add_child(plus)
		var cross := _label(plus, "+", 30, edge)
		cross.set_anchors_preset(Control.PRESET_FULL_RECT)
		cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	else:
		ProfileScreen.framed_avatar(self, plate, Vector2(6, 6), 50, card.get("avatar", ""), card.get("frame", ""))
		under = "LV %d  ·  %s" % [card["level"], Profile.find("title", card["title"])["name"]] if not card.is_empty() else ""
	var role := "HOST" if leads else ("DEVIL" if slot == 1 else "")
	if not role.is_empty():  # the corner tag: who starts the match, else who it is that stands behind you
		var tag := _label(plate, role, 10, GOLD if leads else edge, _tracked(_body, 2))
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_place(tag, Vector2(0, 5), Vector2(PLATE_SIZE.x - 10, 0))
		text_w -= 40.0
	_fit(_label(plate, title, 16, BONE), text_w).position = Vector2(text_x, 9)
	_fit(_label(plate, under, 11, edge), PLATE_SIZE.x - text_x - 10.0).position = Vector2(text_x, 36)
	plate.modulate.a = 0.0  # it rises into place
	plate.scale = Vector2.ONE * 0.8
	var rise := plate.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_property(plate, "modulate:a", 1.0, 0.25).set_delay(0.3 + 0.12 * slot)
	rise.tween_property(plate, "scale", Vector2.ONE, 0.35).set_delay(0.3 + 0.12 * slot)
	return plate


## Into room `code`: one you `made` (CREATE, INVITE: you host it), else a friend's (their code or invite). `again`: the
## relay said the last code you made was taken, so the friends you'd asked in are asked into this one instead.
func _open_room(code: String, made: bool, again := false) -> void:
	Versus.reset()
	_friend_in = false
	Versus.host = made
	if not again:
		_room_invites.clear()
		_room_tries = 0
	if Net.join(code, made) and made:
		Portal.show_invite(code)
		for friend_id in _room_invites:
			Profile.invite(friend_id, code)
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
	if not code.is_empty() and _versus_room != null:
		_show_page(2, false)
		_open_room(code, false)


## Your name on the wire is the profile's (Profile.wire_name): your own pick until the CrazyGames username comes.
func _fetch_name() -> void:
	Versus.my_name = Profile.wire_name()
	Profile.portal_name = await Portal.username()
	Versus.my_name = Profile.wire_name()
	if is_inside_tree():
		_paint_profile_card()


## While in a room: say hello once both are in (the Devil behind you is your friend now); the host's PLAY deals the match
## (START, _versus_pressed) and both load round 1. If one leaves, whoever stays holds the room for the next one in.
func _tick_versus_room() -> void:
	if Net.code.is_empty() or _versus_starting:
		return
	Net.poll()
	if Net.taken and Versus.host and _room_tries < ROOM_TRIES:  # someone already plays on that code: make another
		_room_tries += 1
		_open_room(Net.new_code(), true, true)
		return
	for msg in Net.drain():
		match msg[0]:
			Versus.PEER_JOINED:
				Net.send(Profile.card())  # before HELLO: the host deals the match on HELLO and reads no further
				Net.send([Versus.HELLO, Versus.PROTOCOL, Versus.my_name])
			Versus.CARD:
				Versus.peer_card = Profile.read_card(msg)
				if Versus.peer_card["id"] == Profile.id:  # your own profile in another window (an older relay let it in)
					Net.leave()
					Net.problem = Net.PROBLEMS[4006]
					Versus.reset()
					_friend_in = false
					Portal.hide_invite()
					_paint_versus()
					return
			Versus.HELLO:
				if msg[1] != Versus.PROTOCOL:
					Net.leave()
					Net.problem = "ANOTHER VERSION  ·  BOTH REFRESH THE PAGE"
					_paint_versus()
					return
				Versus.peer_name = msg[2]
				Profile.meet(Versus.peer_card, Versus.peer_name)
				_friend_in = true
				_lobby.thunder()  # they take the Devil on a flash of lightning, and you flinch
			Versus.PEER_LEFT:
				Versus.peer_name = ""
				Versus.peer_card = {}
				_friend_in = false
				Versus.host = true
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
	for i in _pages.size():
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
			var turns := free and (_can_slide() or _screen is ProfileScreen or _screen is WardrobeScreen) and _lobby.grabs(mouse.position)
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


## Android's Back: Esc's job on a screen or a modal; on the dashboard itself it leaves the game, as Back does.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _can_slide():
			get_tree().quit()
		else:
			TouchControls.escape()


func _can_slide() -> bool:
	return not _leaving and _screen == null and not _how_to.visible and not _acts.visible \
			and not (_friends != null and _friends.is_open)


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
	var box := _modal("HOW TO SURVIVE", "hub_guide.png")
	box.custom_minimum_size = Vector2(860, 0)
	box.add_theme_constant_override("separation", 10)
	_how_to = box.get_meta("modal")
	_how_box = box
	for i in HOW_TO.size():
		var line: Array = HOW_TO_TOUCH.get(i, HOW_TO[i]) if TouchControls.active() else HOW_TO[i]
		_entry(box, line[0], line[1], GOLD)
	_gap(box, 4)
	var tutorial := _text_button(box, "PLAY THE TUTORIAL", 18)
	tutorial.name = "PlayTutorial"
	tutorial.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tutorial.custom_minimum_size.x = 240
	tutorial.pressed.connect(_play_tutorial)
	chip(tutorial, true)
	_how_back = _how_to.get_meta("back")
	_how_back.pressed.connect(_close_how_to)


## Every act as a card, and the Abyss beside them. With a run in progress, a warning names the floor that picking an
## act abandons. Once floor 50 has fallen, the Nightmare Rank the next run plays sits under the cards.
func _build_acts() -> void:
	var box := _modal("CHOOSE YOUR ACT", "hub_acts.png")
	_acts = box.get_meta("modal")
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
	(_acts.get_meta("back") as Button).pressed.connect(_close_acts)


## One act: its art (a tinted panel until act_N.png lands), numeral, name and floors. Locked acts are
## dimmed, padlocked, and name the act whose Gate opens them.
func _act_card(parent: Control, act: int) -> void:
	var unlocked := MetaState.is_act_unlocked(act)
	var cleared := MetaState.act_cleared(act)
	var tint := ACT_TINTS[act - 1]
	var card := Button.new()
	card.name = "Act%d" % act
	card.flat = true
	card.disabled = not unlocked or cleared
	card.custom_minimum_size = ACT_CARD_SIZE
	parent.add_child(card)
	var content := _holder(card, "Content")
	content.clip_contents = true
	var art := _act_face(content, act, ACT_CARD_SIZE)
	var first := StageRule.act_start(act)
	var sub := "FLOORS %d-%d" % [first, first + StageRule.FLOORS_PER_ACT - 1] if unlocked \
			else "CLEAR ACT %d TO OPEN" % (act - 1)
	if cleared:
		sub = "CLEARED  ·  GATE FALLEN"
	elif act == StageRule.ABYSS_ACT and unlocked:
		sub = "DEEPEST %d" % MetaState.abyss_best
	elif act <= StageRule.ACT_COUNT and act > LiveOps.released_acts:
		sub = "COMING SOON"
	for line: Array in [[ROMAN[act - 1], 54, tint.lightened(0.35), 18.0],
			[StageRule.ACT_NAMES[act - 1].to_upper(), 20, Color.WHITE, ACT_CARD_SIZE.y - 74],
			[sub, 11, GOLD if cleared else (BONE if unlocked else BLOOD), ACT_CARD_SIZE.y - 40]]:
		var label := _label(content, line[0], line[1], line[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_place(label, Vector2(0, line[3]), Vector2(ACT_CARD_SIZE.x, 0))
	if not unlocked:
		art.modulate = LOCKED_TINT
		_padlock(content, Rect2((ACT_CARD_SIZE - LOCK_SIZE) * 0.5, LOCK_SIZE))
	elif cleared:
		art.modulate = CLEARED_TINT
		_cleared_seal(content, Rect2((ACT_CARD_SIZE - LOCK_SIZE) * 0.5, LOCK_SIZE))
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


## A cleared act's seal fitted to `rect`: a gold ring with a tick, where a locked act wears its padlock. The act is
## done for good (MetaState.act_cleared), so its card can't be picked.
func _cleared_seal(parent: Control, rect: Rect2) -> void:
	var seal := Control.new()
	seal.name = "Cleared"
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(seal)
	var side := minf(rect.size.x, rect.size.y) * 0.78
	_place(seal, rect.position + (rect.size - Vector2.ONE * side) * 0.5, Vector2.ONE * side)
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := _panel_style(GOLD, 4, Color(INK, 0.78))
	look.set_corner_radius_all(roundi(side * 0.5))
	look.shadow_color = Color(GOLD, 0.35)
	look.shadow_size = 10
	ring.add_theme_stylebox_override("panel", look)
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	seal.add_child(ring)
	var tick := Line2D.new()
	tick.points = PackedVector2Array([Vector2(0.28, 0.52) * side, Vector2(0.44, 0.68) * side, Vector2(0.73, 0.36) * side])
	tick.width = side * 0.1
	tick.default_color = GOLD
	tick.joint_mode = Line2D.LINE_JOINT_ROUND
	tick.begin_cap_mode = Line2D.LINE_CAP_ROUND
	tick.end_cap_mode = Line2D.LINE_CAP_ROUND
	seal.add_child(tick)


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


## A page, hidden until opened: opaque ink (the dashboard never shows through) under menu/<art> (else the lobby's key
## art), darkened down the middle where the words go, the top bar (_page_bar), and a column centred below it. With
## `popup`, a framed card over the dimmed dashboard instead, its title the column's first child. Returns the column;
## the modal is its "modal" meta, and a page's BACK button the modal's "back" meta.
func _modal(title: String, art := "", popup := false) -> VBoxContainer:
	var modal := Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.visible = false
	add_child(modal)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.set_meta("modal", modal)
	if popup:
		var dim := ColorRect.new()
		dim.color = Color(0.0, 0.0, 0.0, 0.82)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		modal.add_child(dim)
		var card := PanelContainer.new()
		card.name = "Card"
		card.add_theme_stylebox_override("panel", card_style())
		card.set_anchors_preset(Control.PRESET_CENTER)
		card.grow_horizontal = Control.GROW_DIRECTION_BOTH
		card.grow_vertical = Control.GROW_DIRECTION_BOTH
		modal.add_child(card)
		card.add_child(box)
		_label(box, title, 30, BONE, _tracked(_body, 2))
		rule(box)
		corners(modal, card)
		return box
	var base := ColorRect.new()
	base.color = INK
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(base)
	var path := ART + art
	if art.is_empty() or not ResourceLoader.exists(path):
		path = ART + "lobby_bg.png"
	if ResourceLoader.exists(path):
		_image(modal, load(path), TextureRect.STRETCH_KEEP_ASPECT_COVERED, true).modulate.a = PAGE_ART_ALPHA
	var band := _gradient(Color(INK, 0.35), Color(INK, 0.35), Vector2(1, 0))
	band.gradient.add_point(0.22, Color(INK, 0.86))
	band.gradient.add_point(0.78, Color(INK, 0.86))
	_image(modal, band, TextureRect.STRETCH_SCALE, true)
	var body := Control.new()  # everything under the bar; the column is centred in it
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_top = PAGE_BAR_H
	modal.add_child(body)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	body.add_child(box)
	modal.set_meta("back", _page_bar(modal, title))
	return box


## A page's top bar (BGMI's and Diablo's place for it): BACK with its key, the title, and your shards on the right, over
## a brass hairline and a shade that keeps it readable on any art. Returns BACK for the page to wire (Esc does the same
## through _unhandled_input). `safe` false: `page` already keeps clear of a notch (the profile is a SafeArea).
func _page_bar(page: Control, title: String, safe := true) -> Button:
	var shade := TextureRect.new()
	shade.name = "BarShade"
	shade.texture = _gradient(Color(INK, 0.95), Color(INK, 0.0), Vector2(0, 1))
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	shade.offset_bottom = PAGE_BAR_H + 40.0
	page.add_child(shade)
	var line := ColorRect.new()
	line.name = "BarLine"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.color = Color(BRASS, 0.35)
	line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	line.offset_top = PAGE_BAR_H - 1.0
	line.offset_bottom = PAGE_BAR_H
	page.add_child(line)
	var holder: Control = page
	if safe:
		holder = SafeArea.new()
		holder.name = "Bar"
		page.add_child(holder)
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = MARGIN
	bar.offset_right = -MARGIN
	bar.offset_top = (PAGE_BAR_H - CHIP_H) * 0.5
	bar.offset_bottom = bar.offset_top + CHIP_H
	bar.add_theme_constant_override("separation", 14)
	holder.add_child(bar)
	var back := Button.new()
	back.name = "Back"
	back.text = "BACK"
	back.icon = back_icon()
	back.add_theme_constant_override("icon_max_width", 18)
	back.add_theme_constant_override("h_separation", 8)
	back.add_theme_font_override("font", _tracked(_body, 2))
	back.add_theme_font_size_override("font_size", 16)
	back.custom_minimum_size = Vector2(118, CHIP_H)
	bar.add_child(back)
	_hoverable(back)
	chip(back)  # after _hoverable: its gold edge is the keyboard focus too
	if not TouchControls.active():
		keycap(bar, "ESC")
	var gap := Control.new()
	gap.custom_minimum_size.x = 6
	bar.add_child(gap)
	var heading := _label(bar, title, 30, BONE, _tracked(_body, 3))
	heading.name = "Title"
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.clip_text = true
	var pill := PanelContainer.new()
	pill.name = "Shards"
	var style := _panel_style(PANEL_BORDER, 1)
	style.content_margin_left = 8
	style.content_margin_right = 12
	pill.add_theme_stylebox_override("panel", style)
	bar.add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	pill.add_child(row)
	_image(row, _icon(Icon.GEM), TextureRect.STRETCH_KEEP_ASPECT_CENTERED).custom_minimum_size = Vector2(28, 28)
	_label(row, str(MetaState.shards), 18, BONE).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return back


# --- The UI kit (static: the floor's pause menu, ending and overlays dress themselves with it too) ----------------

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
## With `rival` (a card with its name: a room's name plate), it opens on them compared with you.
func _open_profile(rival := {}) -> void:
	if _screen != null or _leaving:
		return
	var profile := ProfileScreen.new()
	profile.menu = self
	_screen = profile
	_screen_row = _profile_card
	add_child(profile)
	if not rival.is_empty():
		profile._compare(rival)
	move_child(profile, _fade.get_index())  # under the fade, should a VERSUS room start meanwhile
	_show_chrome(false)
	_fence(profile)
	profile.modulate.a = 0.0
	_retarget(profile).tween_property(profile, "modulate:a", 1.0, 0.2)
	profile.focus_first()


## The Wardrobe (WardrobeScreen) steps the dashboard aside as the profile does, on `kind`'s tab with `pick` picked.
func _open_wardrobe(kind := "outfit", pick := "") -> void:
	if _leaving or _room_on:
		return
	if _screen != null:
		_close_screen()
	var wardrobe := WardrobeScreen.new()
	wardrobe.menu = self
	wardrobe.name = "Wardrobe"
	wardrobe.open_on(kind, pick)
	_screen = wardrobe
	_screen_row = _lobby_bar.get_node("Wardrobe")
	add_child(wardrobe)
	move_child(wardrobe, _fade.get_index())
	_show_chrome(false)
	_fence(wardrobe)
	wardrobe.modulate.a = 0.0
	_retarget(wardrobe).tween_property(wardrobe, "modulate:a", 1.0, 0.2)
	wardrobe.focus_first()


## The friends drawer (FriendsDrawer): its tab on the left edge at mid height, over the menu column. Friends live on the
## VERSUS relay (who's online, invites), so a build without one has none, as it has no VERSUS.
func _build_friends() -> void:
	if Net.server().is_empty():
		return
	_friends = FriendsDrawer.new()
	_friends.name = "Friends"
	_friends.menu = self
	add_child(_friends)  # over the logo (added after _safe), under the pages and the fade that come later
	var follow := func() -> void:  # inside the safe area, as _safe's columns are
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			_friends.set_offset(side, _safe.get_offset(side))
	_safe.item_rect_changed.connect(follow)
	follow.call()


## WARDROBE under the body, and the season gift's button beside it while one waits.
func _build_lobby_bar() -> void:
	_lobby_bar = HBoxContainer.new()
	_lobby_bar.name = "LobbyBar"
	_lobby_bar.add_theme_constant_override("separation", 12)
	_lobby_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_safe.add_child(_lobby_bar)
	var holder := Control.new()  # the gift's glow breathes behind its button
	holder.custom_minimum_size = LOBBY_CHIP
	_lobby_bar.add_child(holder)
	_gift_glow = _image(holder, _glow_texture(GOLD, 64), TextureRect.STRETCH_SCALE)
	_gift_glow.material = _additive
	_place(_gift_glow, Vector2(-28, -22), LOBBY_CHIP + Vector2(56, 44))
	_gift_chip = _lobby_chip(holder, "Gift", "SEASON %d GIFT" % maxi(Season.current(), 1), Icon.CHEST, _open_gift, true)
	_gift_chip.add_theme_color_override("font_color", GOLD)
	var wardrobe := _lobby_chip(_lobby_bar, "Wardrobe", "WARDROBE", Icon.HELMET, _open_wardrobe.bind("outfit", ""), false)
	wardrobe.custom_minimum_size = LOBBY_CHIP
	_paint_gift()


func _lobby_chip(parent: Control, chip_name: String, words: String, icon: Icon, action: Callable, primary: bool) -> Button:
	var button := _text_button(parent, words, 17)
	button.name = chip_name
	button.icon = _icon(icon)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 26)
	button.add_theme_font_override("font", _tracked(_body, 2))
	chip(button, primary)
	button.size = LOBBY_CHIP
	button.pressed.connect(action)
	return button


## The gift's button shows while a season gift waits.
func _paint_gift() -> void:
	var waiting := not MetaState.gift_waiting().is_empty()
	_gift_chip.get_parent().visible = waiting
	_gift_chip.visible = waiting


## The gift card opens on its own once a launch, `after` s from now, if a gift waits and nothing else is up.
func _offer_gift(after: float) -> void:
	if _gift_offered or not RunState.is_game() or MetaState.gift_waiting().is_empty():
		return
	_gift_offered = true
	get_tree().create_timer(after).timeout.connect(func() -> void:
		if _screen == null and not _leaving and not _room_on and not _acts.visible and not _how_to.visible:
			_open_gift())


func _open_gift() -> void:
	var id := MetaState.gift_waiting()
	if id.is_empty() or is_instance_valid(_gift_card) or _leaving:
		return
	_gift_card = GiftCard.new()
	_gift_card.menu = self
	_gift_card.id = id
	add_child(_gift_card)
	move_child(_gift_card, _fade.get_index())


## A gift was claimed (on its card or in the Wardrobe): its button goes.
func _gift_claimed() -> void:
	_paint_gift()


func _show_chrome(on: bool) -> void:
	for node: Control in [_logo, _profile_card, _menu, _right, _quit, _friends]:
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
	var box := _modal(title, "hub_%s.png" % art)
	_screen = box.get_meta("modal")
	_screen_row = row
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = SCREEN_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll_bar(scroll)
	box.add_child(scroll)
	var pad := MarginContainer.new()  # the entries keep clear of the scrollbar
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_bottom", 12)
	scroll.add_child(pad)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	pad.add_child(list)
	fill.call(list)
	var back: Button = _screen.get_meta("back")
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
	if _screen is ProfileScreen or _screen is WardrobeScreen:
		_show_chrome(true)
		_paint_profile_card()
	if _screen is WardrobeScreen:
		_lobby.wear_hero()  # off with what was only tried on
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
	_lobby.wear_hero()  # a hero worn steps into the lobby behind the Altar
	_open_altar()


func _fill_mirror(list: VBoxContainer) -> void:
	_label(list, "BEST FLOOR %d / %d  ·  FLOORS %d  ·  DEATHS %d  ·  FLIPS %d  ·  CHESTS %d  ·  CLOSE CALLS %d" % [
			RunState.best_floor, StageRule.LAST_FLOOR, MetaState.stat("floors"), MetaState.stat("deaths"),
			MetaState.stat("flips"), MetaState.stat("chests"), MetaState.stat("close_calls")], 16, BONE)
	_section(list, "ACT MASTERY", STAR_RULES)
	for act in range(1, StageRule.ACT_COUNT + 1):
		var side := _entry(list, "ACT %s  ·  %s" % [ROMAN[act - 1], StageRule.ACT_NAMES[act - 1].to_upper()],
				"%d of 3 stars." % MetaState.stars_of(act).count(true) if MetaState.is_act_unlocked(act) else "Locked.",
				ACT_TINTS[act - 1].lightened(0.35))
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
	if not OS.has_feature("web") and not OS.has_feature("mobile"):  # a browser has its own button; a phone is always full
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
	style_slider(slider)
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
	var button := _text_button(side, "ON" if on else "OFF", 15)
	button.name = title.to_pascal_case()
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.custom_minimum_size.x = 84
	button.toggle_mode = true
	button.button_pressed = on
	chip(button)  # pressed = ON: its gold edge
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


## A section's head: its title in light brass, tracked wide, with the rule running on beside it; the hint under it.
func _section(list: Control, title: String, hint: String) -> void:
	_gap(list, 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	list.add_child(head)
	_label(head, title, 17, BRASS.lightened(0.25), _tracked(_body, 3))
	rule(head).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not hint.is_empty():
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
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	_label(words, title, 18, tint)
	if not text.is_empty():
		_label(words, text, 15, BONE.darkened(0.08), _body).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	# Dark glass with a hairline in the entry's colour, thicker down its left edge, and a soft drop.
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.035, 0.05, 0.9)
	style.border_color = Color(tint.darkened(0.25), 0.6)
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_corner_radius_all(2)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 2)
	style.content_margin_left = 18
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


func _note(side: VBoxContainer, text: String, color: Color) -> void:
	side.custom_minimum_size.x = SIDE_W
	_label(side, text, 15, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## A button in an entry's side column, named after what it acts on (focus survives a rebuild).
func _action(side: VBoxContainer, id: String, text: String, action: Callable) -> Button:
	side.custom_minimum_size.x = SIDE_W
	var button := _text_button(side, text, 15)
	button.name = id
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.custom_minimum_size.x = 110
	button.pressed.connect(action)
	chip(button)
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


## Keeps a label inside `width` px of its frame: its font steps down from the size it was made with until the text
## fits, and again whenever the text changes (names, item names, board lines can be any length).
func _fit(label: Label, width: float) -> Label:
	var full := label.get_theme_font_size("font_size")
	var shrink := func() -> void:
		var font := label.get_theme_font("font")
		var font_size := full
		while font_size > MIN_FONT and font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				font_size).x > width:
			font_size -= 1
		if font_size != label.get_theme_font_size("font_size"):
			label.add_theme_font_size_override("font_size", font_size)
	label.minimum_size_changed.connect(shrink)
	shrink.call()
	return label


func _text_button(parent: Node, text: String, font_size: int) -> Button:
	var button := Button.new()
	button.text = TouchControls.keyless(text)
	button.flat = true
	button.add_theme_font_override("font", _display)
	button.add_theme_font_size_override("font_size", font_size)
	if TouchControls.active():
		button.custom_minimum_size.y = TouchControls.TAP_HEIGHT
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
	node.update_minimum_size()  # a label wrapped after _label added it still holds its one-line width as its minimum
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
