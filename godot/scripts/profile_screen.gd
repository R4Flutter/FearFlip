class_name ProfileScreen
extends SafeArea  # its card and panels hug the edges: clear of a phone's notch
## The profile (user, 18 Oct 2026: "like BGMI has"): your card on the left (avatar in its frame, name, FearFlip ID,
## level, title and the gear you wear), your body in the middle (the lobby's own, left standing in view: drag it to
## turn it round), and your career on the right under OVERVIEW (VERSUS and campaign numbers, your best badges), BADGES
## (every challenge) and STYLE (avatar, frame, title). Another player's PROFILE (the friends list, a room's name plate)
## opens it on them compared with you; rivals, the player search and invites live in the friends list alone (user,
## 30 Nov 2026). MainMenu._open_profile builds it as its hub screen and lends it its fonts and helpers.
## Every picture is a slot in images/profile/ (assets_for_profile.md) with a code stand-in until its file exists.

const ART := "res://assets/images/profile/"
const TABS: Array[String] = ["OVERVIEW", "BADGES", "STYLE"]
## Your card (left) and your career (right); the body stands between them.
## Both are the painted panel's rect; everything on them is laid out from UiKit.PANEL_PAD in (_plate), clear of its
## iron frame and horns (user, 30 Nov 2026: "content is going out of box").
const CARD := Rect2(12, 80, 336, 568)
const SIDE := Rect2(764, 80, 504, 632)
## What's left for content: the card's width, and the side's page under its tabs.
const CARD_W := 280.0
const TABS_H := 34.0
const PAGE := Rect2(0, 46, 448, 506)
const AVATAR := 112.0
const TILE := Vector2(144, 70)
## A scrolling tab's grids leave SCROLL_W for the scroll bar.
const SCROLL_W := 14.0
const BADGE := Vector2(102, 116)  # a name and its progress under the disc
const CHOICE := Vector2(139, 168)  # a face, its name and up to two lines of what it takes
const TITLE_H := 56.0
const GAP := 8.0
## An overview section: its heading and two rows of tiles.
const SECTION_H := 180.0
const ED_TIP := "Escapes per death: the floors you cleared for every death"
## Under a compared card (audit H-02): every game builds its own card, so nothing on it is checked yet.
const SELF_REPORTED := "SELF-REPORTED  ·  NO SERVER CHECKS THESE YET"
## In your name's place once the player directory refused it (Profile.name_refused, audit H-05).
const NAME_REFUSED_SHORT := "NAME NOT ALLOWED"
## Bronze, silver, gold.
const TIER_TINTS: Array[Color] = [Color(0.85, 0.52, 0.3), Color(0.82, 0.86, 0.92), Color(1.0, 0.76, 0.28)]
const LOCKED := Color(0.5, 0.5, 0.54, 0.5)
## Stand-in glyphs (MainMenu.Icon names) until a picture exists: per badge family, avatar and gear kind.
const BADGE_GLYPHS := {"floors": "MAZE", "sigils": "GEM", "chests": "CHEST", "close_calls": "DEMON", "nightmares": "STAR",
		"flips": "GEAR", "grade_s": "CROWN", "clears_act": "CROWN", "acts_clean": "HELMET", "acts_cursed": "DEMON",
		"act1_no_sprint": "HELMET", "gate_s": "CROWN", "descents": "TARGET", "deep_runs": "TARGET", "deaths": "DEMON",
		"cracks": "MAZE", "notes": "MAIL", "circles": "TARGET", "vs_escapes": "HELMET", "vs_devil_wins": "DEMON",
		"vs_wins": "CROWN"}
const AVATAR_GLYPHS := {"runner": "HELMET", "keeper": "GEM", "sleeper": "STAR", "gatebreaker": "CROWN", "devil": "DEMON",
		"escaped": "MAZE"}
const GEAR_GLYPHS := {"hero": "HELMET", "outfit": "HELMET", "torch": "STAR", "light": "TARGET", "flash": "COIN"}

var menu: MainMenu
var _tab := 0
var _tabs: Array[Button] = []
var _card: Control
var _page: Control
## The player compared with you, in place of a tab ({}: the open tab shows).
var _rival := {}
## The players you reported this visit (a second press would count for nothing).
var _reported: Array[String] = []


func _ready() -> void:
	super()
	menu._page_bar(self, "PROFILE", false).pressed.connect(menu._close_screen)
	_card = _plate(CARD)
	# The tabs keep to the right edge on a wider screen (a 20:9 phone), as the dashboard's right side does.
	var side := _plate(Rect2(SIDE.position + Vector2(maxf(size.x - MainMenu.VIEW.x, 0.0), 0.0), SIDE.size))
	_build_tabs(side)
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(_page)
	menu._place(_page, PAGE.position, PAGE.size)
	_refresh()


func focus_first() -> void:
	(_tabs[_tab] if _rival.is_empty() else _page.get_node("ToFriends") as Button).grab_focus()


## Your card and the open tab, built again (after a rename or a change of style).
func _refresh() -> void:
	_clear(_card)
	_fill_card()
	_show_tab(_tab)


func _select(tab: int) -> void:
	_rival = {}
	_show_tab(tab)


func _show_tab(tab: int) -> void:
	_tab = tab
	_paint_tabs()
	_clear(_page)
	if not _rival.is_empty():
		_fill_compare()
		return
	match tab:
		0:
			_fill_overview()
		1:
			_fill_badges()
		2:
			_fill_style()


# --- Your card ----------------------------------------------------------------------------------------------------

func _fill_card() -> void:
	framed_avatar(menu, _card, Vector2.ZERO, AVATAR, Profile.wearing("avatar")["id"], Profile.wearing("frame")["id"])
	_level_badge(_card, Vector2(AVATAR - 46, AVATAR - 40))
	var x := AVATAR + 14.0
	var width := CARD_W - x
	# The name is only read here: it's picked once, after the tutorial, and changed on its own card (_name_button).
	var refused := Profile.name_refused and Profile.portal_name.is_empty()
	var shown := menu._fit(menu._label(_card, NAME_REFUSED_SHORT if refused else Profile.shown_name(), 20,
			UiKit.BLOOD if refused else UiKit.BONE), width)
	shown.name = "Name"
	shown.position = Vector2(x, 0)
	menu._label(_card, Profile.id, 14, UiKit.DIM).position = Vector2(x, 34)
	var copy := menu._text_button(_card, "COPY", 12)
	copy.name = "CopyId"
	copy.position = Vector2(x + 78, 30)
	copy.pressed.connect(_copy_id.bind(copy))
	menu._fit(menu._label(_card, Profile.wearing("title")["name"], 15, UiKit.GOLD), width).position = Vector2(x, 60)
	var played := menu._span(Profile.play_time)
	var role := Profile.main_role()
	menu._fit(menu._label(_card, played + " PLAYED" if role.is_empty() else "%s  ·  %s" % [role, played], 14, UiKit.DIM), width).position = Vector2(x, 84)

	var at := Profile.progress(Profile.xp())
	menu._label(_card, "LEVEL %d" % at.x, 14, UiKit.BONE).position = Vector2(0, 124)
	var need := menu._label(_card, "%d / %d XP" % [at.y, at.z], 12, UiKit.DIM)
	need.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu._place(need, Vector2(0, 124), Vector2(CARD_W, 0))
	bar(menu, _card, Rect2(0, 148, CARD_W, 8), at.y, at.z)

	# What you wear: the hero and outfit (the Wardrobe's), then three lights (torch, light and flash: the Altar's), a row
	# each above their buttons.
	menu._label(_card, "LOADOUT", 16, UiKit.BRASS.lightened(0.25), menu._tracked(menu._body, 3)).position = Vector2(0, 168)
	for i in Unlocks.EQUIP_KINDS.size():
		var kind := Unlocks.EQUIP_KINDS[i]
		var item := Unlocks.item(MetaState.wearing(kind))
		var y := 198.0 + i * 37.0
		var art := Art.tex(item.get("card", "")) if item.has("card") else CardChoice.art(item["id"])
		var picture := menu._image(_card, art if art != null else _glyph(GEAR_GLYPHS[kind]), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		menu._place(picture, Vector2(0, y), Vector2(34, 34))
		menu._label(_card, kind.to_upper(), 14, UiKit.DIM, menu._tracked(menu._body, 2)).position = Vector2(46, y - 3)
		menu._fit(menu._label(_card, item["name"], 15, UiKit.BONE), CARD_W - 46).position = Vector2(46, y + 15)
	var half := (CARD_W - 8) * 0.5
	for i in 2:
		var button := menu._text_button(_card, ["WARDROBE", "ALTAR"][i], 14)
		button.name = ["Wardrobe", "Altar"][i]
		UiKit.chip(button)
		menu._place(button, Vector2(i * (half + 8), 392), Vector2(half, UiKit.PAINTED_CHIP_H))
		button.pressed.connect(func() -> void:
			menu._close_screen()
			if i == 0:
				menu._open_wardrobe()
			else:
				menu._open_altar())
	if Profile.portal_name.is_empty():  # a CrazyGames username isn't changed here
		_name_button()


## CHANGE NAME, or how long until you can (Profile.RENAME_DAYS): a name is who your friends look for, so it isn't
## typed over at will (user, 30 Nov 2026).
func _name_button() -> void:
	var wait := Profile.rename_wait()
	var button := menu._text_button(_card, "CHANGE NAME" if wait == 0 else "NEW NAME IN %d DAY%s" % [wait, "" if wait == 1 else "S"], 14)
	button.name = "Rename"
	button.disabled = wait > 0
	UiKit.chip(button)
	menu._place(button, Vector2(0, 442), Vector2(CARD_W, UiKit.PAINTED_CHIP_H))
	button.pressed.connect(func() -> void: menu.cards.open_name(_renamed))


## Back from the name card, saved or not: the fence and focus are this screen's again.
func _renamed() -> void:
	menu._fence(self)
	_refresh()
	var button := _card.get_node_or_null("Rename") as Button
	if button != null and not button.disabled:
		button.grab_focus()
	else:
		focus_first()


func _copy_id(button: Button) -> void:
	DisplayServer.clipboard_set(Profile.id)
	button.text = "COPIED"
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if is_instance_valid(button):
			button.text = "COPY")


## The level on a small emblem: level_badge.png, else a gold-edged disc.
func _level_badge(parent: Control, at: Vector2) -> void:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	menu._place(holder, at, Vector2(46, 46))
	var art := Art.tex(ART + "level_badge.png")
	if art != null:
		menu._image(holder, art, TextureRect.STRETCH_KEEP_ASPECT_CENTERED, true)
	else:
		holder.add_child(disc(46, UiKit.GOLD, 2))
	var number := menu._label(holder, str(Profile.level()), 18, UiKit.GOLD)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	menu._place(number, Vector2.ZERO, Vector2(46, 46))


# --- The career ---------------------------------------------------------------------------------------------------

func _build_tabs(side: Control) -> void:
	var bar := PanelContainer.new()
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color(0, 0, 0, 0.35)
	strip.border_color = Color(UiKit.BRASS, 0.3)
	strip.border_width_bottom = 1
	strip.set_content_margin_all(2)
	bar.add_theme_stylebox_override("panel", strip)
	side.add_child(bar)
	menu._place(bar, Vector2.ZERO, Vector2(PAGE.size.x, TABS_H))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	bar.add_child(row)
	for i in TABS.size():
		var tab := Button.new()
		tab.name = TABS[i].capitalize() + "Tab"
		tab.text = TABS[i]
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_override("font", menu._tracked(menu._body, 2))
		tab.add_theme_font_size_override("font_size", 14)
		tab.pressed.connect(_select.bind(i))
		row.add_child(tab)
		menu._hoverable(tab)
		_tabs.append(tab)


## The open tab gold and underlined, as the dashboard's are (none while a player is compared with you).
func _paint_tabs() -> void:
	for i in _tabs.size():
		var on := i == _tab and _rival.is_empty()
		var line := StyleBoxFlat.new()
		line.bg_color = Color(UiKit.GOLD, 0.12) if on else Color.TRANSPARENT
		line.border_color = UiKit.GOLD
		line.border_width_bottom = 2 if on else 0
		line.set_corner_radius_all(1)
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


func _fill_overview() -> void:
	var y := 0.0
	if _online():  # no VERSUS in a build without the relay: the campaign leads
		var matches := MetaState.stat("vs_matches")
		_heading(_page, y, "VERSUS", "%d ROUNDS PLAYED" % MetaState.stat("vs_rounds"))
		_tiles(_page, y + 26, [["MATCHES", str(matches)], ["WINS", str(MetaState.stat("vs_wins"))],
				["WIN RATE", Profile.rate(MetaState.stat("vs_wins"), matches)], ["ESCAPES", str(MetaState.stat("vs_escapes"))],
				["DEVIL WINS", str(MetaState.stat("vs_devil_wins"))], ["RIVALS MET", str(Profile.rivals.size())]])
		y += SECTION_H
	# E/D leads, beside the two numbers it's made of (as K/D sits by kills and deaths); S grades go up into the heading.
	var floors := MetaState.stat("floors")
	var deaths := MetaState.stat("deaths")
	_heading(_page, y, "CAMPAIGN", "%d S GRADES" % MetaState.stat("grade_s"))
	_tiles(_page, y + 26, [["E/D RATIO", Profile.ratio_text(Profile.escape_ratio({"floors": floors, "deaths": deaths})), ED_TIP],
			["FLOORS CLEARED", str(floors)], ["DEATHS", str(deaths)], ["BEST FLOOR", str(RunState.best_floor)],
			["KEYS FOUND", str(MetaState.stat("sigils"))], ["CLOSE CALLS", str(MetaState.stat("close_calls"))]])
	var best := Profile.showcase()
	_heading(_page, y + SECTION_H, "SHOWCASE", "YOUR BEST BADGES" if not best.is_empty() else "EARN A BADGE AND IT SHOWS HERE")
	for i in best.size():
		_badge(_page, Vector2(TILE.x, BADGE.y), best[i]).position = Vector2(i * (TILE.x + GAP), y + SECTION_H + 28)


## VERSUS lives on the relay; a build without one leaves it out.
static func _online() -> bool:
	return not Net.server().is_empty()


func _fill_badges() -> void:
	var done := Unlocks.CHALLENGES.filter(func(challenge: Dictionary) -> bool: return Profile.earned(challenge)).size()
	# The three closest to done lead (audit 27 Nov 2026, retention §5): a next goal you can name, not 45 at once.
	var next := Retention.next_challenges(3)
	var top := 0.0
	if not next.is_empty():
		_heading(_page, 0, "NEXT UP", "THE CLOSEST TO DONE")
		_tiles(_page, 28, next.map(func(c: Dictionary) -> Array:
			return [c["name"], "%d / %d" % [mini(c["have"], c["goal"]), c["goal"]], c["text"]]))
		top = 28 + TILE.y + 14
	_heading(_page, top, "BADGES  ·  %d / %d" % [done, Unlocks.CHALLENGES.size()], "POINT AT ONE FOR WHAT IT ASKS")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", int(GAP))
	grid.add_theme_constant_override("v_separation", int(GAP))
	_scroll(top + 30).add_child(grid)
	for challenge: Dictionary in Unlocks.CHALLENGES:
		_badge(grid, BADGE, challenge)


func _fill_style() -> void:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", int(GAP))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll(0).add_child(list)
	for kind: String in ["avatar", "frame", "title"]:
		menu._label(list, kind.to_upper(), 18, UiKit.BLOOD)
		var grid := GridContainer.new()
		grid.columns = 1 if kind == "title" else 3  # a title's row holds its name and what it takes side by side
		grid.add_theme_constant_override("h_separation", int(GAP))
		grid.add_theme_constant_override("v_separation", int(GAP))
		list.add_child(grid)
		for entry: Dictionary in Profile.STYLE[kind]:
			_choice(grid, kind, entry)


## One avatar, frame or title: gold-edged while worn, greyed with what it takes while locked.
func _choice(grid: Control, kind: String, entry: Dictionary) -> void:
	var open := Profile.is_open(entry)
	var worn: bool = Profile.wearing(kind)["id"] == entry["id"]
	var button := _framed_button(grid, "%s_%s" % [kind, entry["id"]],
			Vector2(PAGE.size.x - SCROLL_W, TITLE_H) if kind == "title" else CHOICE, UiKit.GOLD if worn else UiKit.PANEL_BORDER)
	button.pressed.connect(_wear.bind(kind, entry["id"]))
	var extent := button.custom_minimum_size
	var sub: String = "WORN" if worn else ("" if open else entry["need"])
	var tint := UiKit.GOLD if worn else (UiKit.BONE if open else UiKit.DIM)
	if kind == "title":
		var inset := UiKit.ENTRY_SLICE if button.get_theme_stylebox("normal") is StyleBoxTexture else 12.0  # clear of the bar's ends
		var room := Rect2(inset, 0, extent.x - inset * 2.0, extent.y)
		var need := menu._fit(menu._label(button, sub, 14, UiKit.GOLD if worn else UiKit.DIM), room.size.x * 0.56)
		var need_w := need.get_minimum_size().x
		UiKit.stack([menu._fit(menu._label(button, entry["name"], 15, tint), room.size.x - need_w - 12.0)], room)
		UiKit.stack([need], Rect2(room.end.x - need_w, 0, need_w, extent.y))
		return
	var avatar_id: String = entry["id"] if kind == "avatar" else Profile.wearing("avatar")["id"]
	var frame_id: String = entry["id"] if kind == "frame" else Profile.wearing("frame")["id"]
	var face := framed_avatar(menu, button, Vector2((extent.x - 88) * 0.5, 8), 88, avatar_id, frame_id)
	if not open:
		face.modulate = LOCKED
	var title := menu._fit(menu._label(button, entry["name"], 14, tint), extent.x - 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(title, Vector2(6, 98), Vector2(extent.x - 12, 0))
	var words := menu._label(button, sub, 14, UiKit.GOLD if worn else UiKit.DIM)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_constant_override("line_spacing", -3)
	menu._place(words, Vector2(6, 117), Vector2(extent.x - 12, 0))


func _wear(kind: String, entry_id: String) -> void:
	if not Profile.wear(kind, entry_id):
		return
	_refresh()
	var again := _page.find_child("%s_%s" % [kind, entry_id], true, false) as Control
	if again != null:
		again.grab_focus()


## `card`'s player compared with you; if you've met them in VERSUS, your record against them comes along.
func _compare(card: Dictionary) -> void:
	_rival = card
	for rival in Profile.rivals:
		if rival["id"] == card["id"]:
			_rival = rival.merged(card, true)
	_show_tab(_tab)


## You and a rival side by side, the better of each pair in gold, your record against them above.
func _fill_compare() -> void:
	var me := Profile.read_card(Profile.card())
	var rival := _rival
	var width := PAGE.size.x
	framed_avatar(menu, _page, Vector2.ZERO, 64, me["avatar"], me["frame"])
	menu._fit(menu._label(_page, Profile.shown_name(), 16, UiKit.BONE), width * 0.5 - 74 - 24).position = Vector2(74, 8)
	menu._label(_page, "LV %d" % me["level"], 12, UiKit.GOLD).position = Vector2(75, 34)
	framed_avatar(menu, _page, Vector2(width - 64, 0), 64, rival["avatar"], rival["frame"])
	for line: Array in [[_rival_name(rival), 16, UiKit.BONE, 8.0], ["LV %d" % rival["level"], 12, UiKit.GOLD, 34.0]]:
		var label := menu._fit(menu._label(_page, line[0], line[1], line[2]), width * 0.5 - 74 - 24)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		menu._place(label, Vector2(width * 0.5 + 24, line[3]), Vector2(width * 0.5 - 74 - 24, 0))
	var versus := menu._label(_page, "VS", 22, UiKit.BLOOD)
	versus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(versus, Vector2(0, 16), Vector2(width, 0))
	var met := "YOUR RECORD AGAINST THEM  ·  W %d  L %d  D %d" % [rival.get("won", 0), rival.get("lost", 0), rival.get("drawn", 0)]
	var record := menu._label(_page, met if rival.has("met") else "YOU HAVEN'T MET IN VERSUS YET", 12, UiKit.BONE)
	record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(record, Vector2(0, 70), Vector2(width, 0))
	var honest := menu._label(_page, SELF_REPORTED, 10, UiKit.DIM)  # audit H-02: no server checks these numbers yet
	honest.name = "SelfReported"
	honest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(honest, Vector2(0, 88), Vector2(width, 0))
	var rows := [["LEVEL", "level"], ["MATCHES", "vs_matches"], ["WINS", "vs_wins"], ["WIN RATE", ""], ["ESCAPES", "vs_escapes"],
			["DEVIL WINS", "vs_devil_wins"], ["BEST FLOOR", "best_floor"], ["FLOORS CLEARED", "floors"], ["E/D RATIO", ""],
			["TIME PLAYED", "minutes"]]
	for i in rows.size():
		var y := 112.0 + i * 35.0
		var caption: String = rows[i][0]
		var mine := _value(caption, me, rows[i][1])
		var theirs := _value(caption, rival, rows[i][1])
		var strip := Panel.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_theme_stylebox_override("panel", menu._panel_style(Color(UiKit.PANEL_BORDER, 0.5), 1))
		_page.add_child(strip)
		menu._place(strip, Vector2(0, y), Vector2(width, 31))
		var middle := menu._label(strip, caption, 11, UiKit.DIM)
		middle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		menu._place(middle, Vector2(0, 5), Vector2(width, 0))
		menu._label(strip, _shown(caption, mine), 16, UiKit.GOLD if mine > theirs else UiKit.BONE).position = Vector2(12, 3)
		var right := menu._label(strip, _shown(caption, theirs), 16, UiKit.GOLD if theirs > mine else UiKit.BONE)
		right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		menu._place(right, Vector2(0, 3), Vector2(width - 12, 0))
	var back := menu._text_button(_page, "FRIENDS LIST", 15)
	back.name = "ToFriends"
	back.position = Vector2(0, PAGE.size.y - 32)
	back.pressed.connect(_to_friends)
	back.grab_focus()
	var rival_id := str(rival.get("id", ""))
	if not rival_id.is_empty() and rival_id != Profile.id and not Net.http_server().is_empty():
		# Into (or out of) your friends: the dashboard's drawer lists them, online or not (FriendsDrawer).
		var friend := Profile.is_friend(rival_id)
		var befriend := menu._text_button(_page, "FRIENDS  ·  REMOVE" if friend else "+ ADD FRIEND", 15)
		befriend.name = "Befriend"
		befriend.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if not friend:
			befriend.add_theme_color_override("font_color", UiKit.GOLD)
		menu._place(befriend, Vector2(width - 180, PAGE.size.y - 32), Vector2(180, 32))
		befriend.pressed.connect(func() -> void:
			if Profile.is_friend(rival_id):
				Profile.remove_friend(rival_id)
			else:
				Profile.add_friend(rival)
			_show_tab(_tab)
			(_page.get_node("Befriend") as Control).grab_focus())
		_safety_buttons(rival_id, width)


## REPORT and BLOCK between FRIENDS LIST and + ADD FRIEND (audit H-05). REPORT asks the relay once per player (it reads
## REPORTED after); BLOCK drops them from your friends and invites, and reads UNBLOCK while it holds.
func _safety_buttons(rival_id: String, width: float) -> void:
	var report := menu._text_button(_page, "REPORTED" if _reported.has(rival_id) else "REPORT", 13)
	report.name = "Report"
	report.disabled = _reported.has(rival_id)
	report.tooltip_text = "Report a name or card that breaks the rules"
	menu._place(report, Vector2(width * 0.5 - 92.0, PAGE.size.y - 32), Vector2(80, 32))
	report.pressed.connect(func() -> void:
		_reported.append(rival_id)
		report.text = "REPORTED"
		report.disabled = true
		Profile.report(rival_id))
	var blocked := Profile.is_blocked(rival_id)
	var block := menu._text_button(_page, "UNBLOCK" if blocked else "BLOCK", 13)
	block.name = "Block"
	block.tooltip_text = "Their invites and adds stop reaching you" if not blocked else "Let them reach you again"
	menu._place(block, Vector2(width * 0.5 - 8.0, PAGE.size.y - 32), Vector2(80, 32))
	block.pressed.connect(func() -> void:
		Profile.block(rival_id, not Profile.is_blocked(rival_id))
		_show_tab(_tab)
		(_page.get_node("Block") as Control).grab_focus())


func _rival_name(rival: Dictionary) -> String:
	var called: String = rival.get("name", "")
	return called.to_upper() if not called.is_empty() else Profile.NAMELESS


## Wins per match in whole percent; -1 before a match.
func _win_rate(card: Dictionary) -> int:
	var matches := int(card.get("vs_matches", 0))
	return roundi(100.0 * int(card.get("vs_wins", 0)) / matches) if matches > 0 else -1


## A compared row's number, below 0 when it isn't known: the win rate in whole percent, E/D in hundredths, else the
## count.
func _value(caption: String, card: Dictionary, key: String) -> int:
	if caption == "WIN RATE":
		return _win_rate(card)
	if caption == "E/D RATIO":
		return roundi(100.0 * Profile.escape_ratio(card))
	return int(card.get(key, 0))


func _shown(caption: String, value: int) -> String:
	if value < 0:
		return "-"
	if caption == "WIN RATE":
		return "%d%%" % value
	if caption == "E/D RATIO":
		return "%.2f" % (value / 100.0)
	if caption == "TIME PLAYED":
		return menu._span(value * 60.0)
	return str(value)


## FRIENDS LIST: back on the dashboard with the friends list out, where you left it.
func _to_friends() -> void:
	menu._close_screen()
	if menu._friends != null:
		menu._friends.open()


# --- Pieces -------------------------------------------------------------------------------------------------------

## A side's plate: the UI kit's framed card (a little see-through, so the lobby glows behind it) with its corners. The
## delivered card_bg/panel_bg frames are drawn too ornate for panels full of numbers: stretched to fit, their spikes and
## drapes ran over the words (user, 24 Oct 2026: no weird UI), so the ornament lives on the corners now.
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


func _heading(parent: Control, y: float, title: String, hint: String) -> void:
	menu._label(parent, title, 16, UiKit.BRASS.lightened(0.25), menu._tracked(menu._body, 3)).position = Vector2(0, y)
	var right := menu._label(parent, hint, 11, UiKit.DIM)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu._place(right, Vector2(0, y + 7), Vector2(PAGE.size.x, 0))


## Numbers in rows of three, [caption, value] each (a third entry: what pointing at it says): the value large over its
## caption, on stat_tile.png once it exists.
func _tiles(parent: Control, y: float, numbers: Array) -> void:
	var art := Art.tex(ART + "stat_tile.png")
	for i in numbers.size():
		var tile := Panel.new()
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if numbers[i].size() > 2:
			tile.tooltip_text = numbers[i][2]
			tile.mouse_filter = Control.MOUSE_FILTER_PASS
		tile.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if art != null else menu._panel_style(UiKit.PANEL_BORDER, 1))
		parent.add_child(tile)
		menu._place(tile, Vector2((i % 3) * (TILE.x + GAP), y + floori(i / 3.0) * (TILE.y + GAP)), TILE)
		if art != null:
			menu._image(tile, art, TextureRect.STRETCH_SCALE, true).set_meta(UiKit.SAFE, UiKit.TILE_SAFE)
		# Both inside stat_tile.png's dark panel, clear of its ornate border (UiKit.TILE_SAFE).
		var value := menu._label(tile, numbers[i][1], 20, UiKit.BONE)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var caption := menu._fit(menu._label(tile, numbers[i][0], 14, UiKit.DIM), TILE.x - 30)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiKit.stack([value, caption], UiKit.safe_rect(TILE, UiKit.TILE_SAFE), 5.0)
		for line: Label in [value, caption]:
			line.position.x = 0.0
			line.size.x = TILE.x


## A badge `extent` in size: badge_<family>.png (else its glyph) on a disc ringed in its tier's colour, its name, and
## DONE or how far; greyed until earned. Pointing at it shows what it asks.
func _badge(parent: Control, extent: Vector2, challenge: Dictionary) -> Control:
	var won := Profile.earned(challenge)
	var tile := Control.new()
	tile.custom_minimum_size = extent
	tile.size = extent
	tile.tooltip_text = challenge["text"]
	parent.add_child(tile)
	var plate := disc(64, TIER_TINTS[Profile.tier(challenge)], 3)
	tile.add_child(plate)
	plate.position = Vector2((extent.x - 64) * 0.5, 4)
	var family := Profile.family(challenge)
	var art := Art.tex(ART + "badge_%s.png" % family)
	var inset := 4.0 if art != null else 16.0
	var picture := menu._image(plate, art if art != null else _glyph(BADGE_GLYPHS.get(family, "STAR")), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	menu._place(picture, Vector2.ONE * inset, Vector2.ONE * (64 - 2 * inset))
	if not won:
		plate.modulate = LOCKED
	var words := VBoxContainer.new()  # the progress right under the name, however many lines it wraps to
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 0)
	tile.add_child(words)
	menu._place(words, Vector2((4 - GAP) * 0.5, 70), Vector2(extent.x + GAP - 4, 0))  # up to 4 px from its neighbour's
	# One line each (a wrapped name ran into the next row at the 14 px floor): long names step down to fit.
	var title := menu._fit(menu._label(words, challenge["name"], 14, UiKit.BONE if won else UiKit.DIM), extent.x + GAP - 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var count := mini(MetaState.stat(challenge["stat"]), challenge["goal"])
	var how := menu._label(words, "DONE" if won else "%d / %d" % [count, challenge["goal"]], 10, UiKit.GOLD if won else UiKit.DIM)
	how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return tile


## A dark round plate edged in `edge` (the stand-in behind avatars, badges and the level).
static func disc(extent: float, edge: Color, width: int) -> Panel:
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var circle := StyleBoxFlat.new()
	circle.bg_color = Color(0.03, 0.02, 0.04, 0.9)
	circle.border_color = edge
	circle.set_border_width_all(width)
	circle.set_corner_radius_all(ceili(extent * 0.5))
	plate.add_theme_stylebox_override("panel", circle)
	plate.size = Vector2.ONE * extent
	return plate


## A button framed like the hub's panels, `edge` on its border, named for focus to find again after a rebuild.
func _framed_button(parent: Control, id: String, extent: Vector2, edge: Color) -> Button:
	var button := Button.new()
	button.name = id
	button.custom_minimum_size = extent
	# A wide row wears the painted list bar (gold-washed for `edge` gold), lit warm under the pointer; squares keep a frame.
	var painted := UiKit.entry_style(Color(1.0, 0.86, 0.6) if edge == UiKit.GOLD else Color.WHITE) if extent.x >= extent.y * 3.0 else null
	var style: StyleBox = painted if painted != null else menu._panel_style(edge, 2 if edge == UiKit.GOLD else 1)
	for state: String in ["normal", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	var lit: StyleBox = UiKit.entry_style(Color(1.35, 1.15, 0.95)) if painted != null else style
	button.add_theme_stylebox_override("hover", lit)
	parent.add_child(button)
	menu._hoverable(button)
	button.add_theme_stylebox_override("focus", lit if painted != null else menu._panel_style(UiKit.BLOOD, 2, Color.TRANSPARENT))
	return button


func _scroll(y: float) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	UiKit.scroll_bar(scroll)
	_page.add_child(scroll)
	menu._place(scroll, Vector2(0, y), Vector2(PAGE.size.x, PAGE.size.y - y))
	return scroll


## A gold progress bar (the level's experience), shared with the dashboard's card.
static func bar(ui: MainMenu, parent: Control, rect: Rect2, value: float, most: float) -> void:
	var progress := ProgressBar.new()
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.show_percentage = false
	progress.max_value = most
	progress.value = value
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.6)
	track.set_corner_radius_all(3)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = UiKit.GOLD
	progress.add_theme_stylebox_override("background", track)
	progress.add_theme_stylebox_override("fill", fill)
	parent.add_child(progress)
	ui._place(progress, rect.position, rect.size)


func _glyph(icon: String) -> Texture2D:
	return menu._icon(MainMenu.Icon[icon])


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


## An avatar in its frame, `extent` square at `at` in `parent`: avatar_<id>.png (a round portrait) or its glyph, inside
## frame_<id>.png or a ring in the frame's colour. The dashboard's chip draws yours with it too.
static func framed_avatar(ui: MainMenu, parent: Control, at: Vector2, extent: float, avatar_id: String, frame_id: String) -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	ui._place(holder, at, Vector2.ONE * extent)
	var frame := Profile.find("frame", frame_id)
	var frame_art := Art.tex(ART + "frame_%s.png" % frame["id"])
	var inner := extent * 0.88
	var plate := disc(inner, frame["color"], 0 if frame_art != null else maxi(2, roundi(extent / 28.0)))
	holder.add_child(plate)
	plate.position = Vector2.ONE * (extent - inner) * 0.5
	var avatar := Profile.find("avatar", avatar_id)
	var picture := Art.tex(ART + "avatar_%s.png" % avatar["id"])
	var inset := inner * (0.04 if picture != null else 0.24)
	var face := ui._image(plate, picture if picture != null else ui._icon(MainMenu.Icon[AVATAR_GLYPHS[avatar["id"]]]),
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	ui._place(face, Vector2.ONE * inset, Vector2.ONE * (inner - 2.0 * inset))
	if frame_art != null:
		ui._image(holder, frame_art, TextureRect.STRETCH_KEEP_ASPECT_CENTERED, true)
	return holder
