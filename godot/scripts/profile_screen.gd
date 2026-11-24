class_name ProfileScreen
extends SafeArea  # its card and panels hug the edges: clear of a phone's notch
## The profile (user, 18 Oct 2026: "like BGMI has"): your card on the left (avatar in its frame, name, FearFlip ID,
## level, title and the gear you wear), your body in the middle (the lobby's own, left standing in view: drag it to
## turn it round), and your career on the right under OVERVIEW (VERSUS and campaign numbers, your best badges), BADGES
## (every challenge), STYLE (avatar, frame, title) and RIVALS (VERSUS opponents compared side by side, and a room to
## invite a friend into). MainMenu._open_profile builds it as its hub screen and lends it its fonts and helpers.
## Every picture is a slot in images/profile/ (assets_for_profile.md) with a code stand-in until its file exists.

const ART := "res://assets/images/profile/"
const TABS: Array[String] = ["OVERVIEW", "BADGES", "STYLE", "RIVALS"]
## Your card (left) and your career (right); the body stands between them.
const CARD := Rect2(24, 92, 300, 452)
const SIDE := Rect2(776, 92, 480, 600)
const PAD := 12.0
const TABS_H := 34.0
const PAGE := Rect2(12, 54, 456, 534)
const AVATAR := 112.0
const TILE := Vector2(146, 64)
const BADGE := Vector2(108, 116)  # a two-line name and its progress under the disc
const CHOICE := Vector2(146, 146)
const GAP := 8.0
## An overview section: its heading and two rows of tiles.
const SECTION_H := 178.0
const ROW_H := 72.0
## RIVALS' player search: the FIND button (its height is the bar's), and what shows while there are no finds to list.
const SEARCH := Vector2(96, 40)
const LOOKING := "LOOKING..."
const NOBODY := "NOBODY GOES BY THAT NAME YET"
const OUT_OF_REACH := "THE PLAYER SEARCH IS OUT OF REACH"
const NO_SERVER := "PLAYER SEARCH HAS NO SERVER IN THIS BUILD YET"
const ED_TIP := "Escapes per death: the floors you cleared for every death"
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
## The rival RIVALS compares you with ({} shows the list).
var _rival := {}
## The last player search: what was asked ("" lists your rivals), what it found, and what to say instead of a list
## ("" once the finds are in).
var _query := ""
var _found: Array[Dictionary] = []
var _status := ""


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
	_tabs[_tab].grab_focus()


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
	match tab:
		0:
			_fill_overview()
		1:
			_fill_badges()
		2:
			_fill_style()
		3:
			if _rival.is_empty():
				_fill_rivals()
			else:
				_fill_compare()


# --- Your card ----------------------------------------------------------------------------------------------------

func _fill_card() -> void:
	framed_avatar(menu, _card, Vector2(16, 16), AVATAR, Profile.wearing("avatar")["id"], Profile.wearing("frame")["id"])
	_level_badge(_card, Vector2(16 + AVATAR - 46, 16 + AVATAR - 40))
	var x := 16.0 + AVATAR + 14.0
	var width := CARD.size.x - x - 12.0
	if Profile.can_rename():
		_name_edit(Rect2(x - 2, 12, width + 2, 36))
	else:
		var shown := menu._label(_card, Profile.shown_name(), 20, MainMenu.BONE)
		shown.clip_text = true
		menu._place(shown, Vector2(x, 16), Vector2(width, 0))
	menu._label(_card, Profile.id, 14, MainMenu.DIM).position = Vector2(x, 54)
	var copy := menu._text_button(_card, "COPY", 12)
	copy.name = "CopyId"
	copy.position = Vector2(x + 78, 50)
	copy.pressed.connect(_copy_id.bind(copy))
	menu._label(_card, Profile.wearing("title")["name"], 15, MainMenu.GOLD).position = Vector2(x, 80)
	var played := "%s PLAYED" % menu._span(Profile.play_time)
	var role := Profile.main_role()
	menu._label(_card, played if role.is_empty() else "%s\n%s" % [role, played], 11, MainMenu.DIM).position = Vector2(x, 104)

	var at := Profile.progress(Profile.xp())
	menu._label(_card, "LEVEL %d" % at.x, 14, MainMenu.BONE).position = Vector2(16, 142)
	var need := menu._label(_card, "%d / %d XP" % [at.y, at.z], 12, MainMenu.DIM)
	need.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu._place(need, Vector2(16, 144), Vector2(CARD.size.x - 32, 0))
	bar(menu, _card, Rect2(16, 166, CARD.size.x - 32, 8), at.y, at.z)

	# What you wear: the hero and outfit (the Wardrobe's), then three lights (torch, light and flash: the Altar's), a row
	# each above their buttons.
	menu._label(_card, "LOADOUT", 16, MainMenu.BRASS.lightened(0.25), menu._tracked(menu._body, 3)).position = Vector2(16, 186)
	for i in Unlocks.EQUIP_KINDS.size():
		var kind := Unlocks.EQUIP_KINDS[i]
		var item := Unlocks.item(MetaState.wearing(kind))
		var y := 212.0 + i * 37.0
		var art := Art.tex(item.get("card", "")) if item.has("card") else CardChoice.art(item["id"])
		var picture := menu._image(_card, art if art != null else _glyph(GEAR_GLYPHS[kind]), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		menu._place(picture, Vector2(16, y), Vector2(34, 34))
		menu._label(_card, kind.to_upper(), 10, MainMenu.DIM).position = Vector2(62, y)
		menu._label(_card, item["name"], 14, MainMenu.BONE).position = Vector2(62, y + 14)
	var half := (CARD.size.x - 32 - 8) * 0.5
	for i in 2:
		var button := menu._text_button(_card, ["WARDROBE", "ALTAR"][i], 14)
		button.name = ["Wardrobe", "Altar"][i]
		MainMenu.chip(button)
		menu._place(button, Vector2(16 + i * (half + 8), 400), Vector2(half, MainMenu.CHIP_H))
		button.pressed.connect(func() -> void:
			menu._close_screen()
			if i == 0:
				menu._open_wardrobe()
			else:
				menu._open_altar())


## Your own name (no portal username): typed in place, kept when you leave the field.
func _name_edit(rect: Rect2) -> void:
	var edit := _line_edit(_card, Profile.chosen_name, Profile.NAMELESS, Profile.NAME_LENGTH, 20)
	edit.name = "Name"
	edit.tooltip_text = "Your name, as your rivals see it"
	menu._place(edit, rect.position, rect.size)
	edit.text_submitted.connect(func(_text: String) -> void: edit.release_focus())
	edit.focus_exited.connect(func() -> void:
		Profile.rename(edit.text)
		edit.text = Profile.chosen_name)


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
		holder.add_child(disc(46, MainMenu.GOLD, 2))
	var number := menu._label(holder, str(Profile.level()), 18, MainMenu.GOLD)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	menu._place(number, Vector2.ZERO, Vector2(46, 46))


# --- The career ---------------------------------------------------------------------------------------------------

func _build_tabs(side: Control) -> void:
	var bar := PanelContainer.new()
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color(0, 0, 0, 0.35)
	strip.border_color = Color(MainMenu.BRASS, 0.3)
	strip.border_width_bottom = 1
	strip.set_content_margin_all(2)
	bar.add_theme_stylebox_override("panel", strip)
	side.add_child(bar)
	menu._place(bar, Vector2(PAD, PAD), Vector2(PAGE.size.x, TABS_H))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	bar.add_child(row)
	for i in TABS.size() - (0 if _online() else 1):  # RIVALS (search, invite) needs the relay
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


## The open tab gold and underlined, as the dashboard's are.
func _paint_tabs() -> void:
	for i in _tabs.size():
		var on := i == _tab
		var line := StyleBoxFlat.new()
		line.bg_color = Color(MainMenu.GOLD, 0.12) if on else Color.TRANSPARENT
		line.border_color = MainMenu.GOLD
		line.border_width_bottom = 2 if on else 0
		line.set_corner_radius_all(1)
		var hover := line.duplicate() as StyleBoxFlat
		if not on:
			hover.bg_color = Color(MainMenu.BONE, 0.07)
		for state: String in ["normal", "pressed"]:
			_tabs[i].add_theme_stylebox_override(state, line)
		_tabs[i].add_theme_stylebox_override("hover", hover)
		for color: String in ["font_color", "font_pressed_color"]:
			_tabs[i].add_theme_color_override(color, MainMenu.GOLD if on else MainMenu.DIM)
		for color: String in ["font_hover_color", "font_focus_color"]:
			_tabs[i].add_theme_color_override(color, MainMenu.GOLD if on else MainMenu.BONE)


func _fill_overview() -> void:
	var y := 0.0
	if _online():  # no VERSUS in a build without the relay: the campaign leads
		var matches := MetaState.stat("vs_matches")
		_heading(_page, y, "VERSUS", "%d ROUNDS PLAYED" % MetaState.stat("vs_rounds"))
		_tiles(_page, y + 28, [["MATCHES", str(matches)], ["WINS", str(MetaState.stat("vs_wins"))],
				["WIN RATE", Profile.rate(MetaState.stat("vs_wins"), matches)], ["ESCAPES", str(MetaState.stat("vs_escapes"))],
				["DEVIL WINS", str(MetaState.stat("vs_devil_wins"))], ["RIVALS MET", str(Profile.rivals.size())]])
		y += SECTION_H
	# E/D leads, beside the two numbers it's made of (as K/D sits by kills and deaths); S grades go up into the heading.
	var floors := MetaState.stat("floors")
	var deaths := MetaState.stat("deaths")
	_heading(_page, y, "CAMPAIGN", "%d S GRADES" % MetaState.stat("grade_s"))
	_tiles(_page, y + 28, [["E/D RATIO", Profile.ratio_text(Profile.escape_ratio({"floors": floors, "deaths": deaths})), ED_TIP],
			["FLOORS CLEARED", str(floors)], ["DEATHS", str(deaths)], ["BEST FLOOR", str(RunState.best_floor)],
			["KEYS FOUND", str(MetaState.stat("sigils"))], ["CLOSE CALLS", str(MetaState.stat("close_calls"))]])
	var best := Profile.showcase()
	_heading(_page, y + SECTION_H, "SHOWCASE", "YOUR BEST BADGES" if not best.is_empty() else "EARN A BADGE AND IT SHOWS HERE")
	for i in best.size():
		_badge(_page, Vector2(TILE.x, BADGE.y), best[i]).position = Vector2(i * (TILE.x + GAP), y + SECTION_H + 30)


## VERSUS, rivals and the player search all live on the relay; a build without one leaves them out.
static func _online() -> bool:
	return not Net.server().is_empty()


func _fill_badges() -> void:
	var done := Unlocks.CHALLENGES.filter(func(challenge: Dictionary) -> bool: return Profile.earned(challenge)).size()
	_heading(_page, 0, "BADGES  ·  %d / %d" % [done, Unlocks.CHALLENGES.size()], "POINT AT ONE FOR WHAT IT ASKS")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", int(GAP))
	grid.add_theme_constant_override("v_separation", int(GAP))
	_scroll(30).add_child(grid)
	for challenge: Dictionary in Unlocks.CHALLENGES:
		_badge(grid, BADGE, challenge)


func _fill_style() -> void:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", int(GAP))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll(0).add_child(list)
	for kind: String in ["avatar", "frame", "title"]:
		menu._label(list, kind.to_upper(), 18, MainMenu.BLOOD)
		var grid := GridContainer.new()
		grid.columns = 2 if kind == "title" else 3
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
			Vector2((PAGE.size.x - GAP) * 0.5, 56) if kind == "title" else CHOICE, MainMenu.GOLD if worn else MainMenu.PANEL_BORDER)
	button.pressed.connect(_wear.bind(kind, entry["id"]))
	var extent := button.custom_minimum_size
	var sub: String = "WORN" if worn else ("" if open else entry["need"])
	var tint := MainMenu.GOLD if worn else (MainMenu.BONE if open else MainMenu.DIM)
	if kind == "title":
		menu._label(button, entry["name"], 15, tint).position = Vector2(12, 8)
		menu._label(button, sub, 10, MainMenu.GOLD if worn else MainMenu.DIM).position = Vector2(12, 32)
		return
	var avatar_id: String = entry["id"] if kind == "avatar" else Profile.wearing("avatar")["id"]
	var frame_id: String = entry["id"] if kind == "frame" else Profile.wearing("frame")["id"]
	var face := framed_avatar(menu, button, Vector2((extent.x - 88) * 0.5, 8), 88, avatar_id, frame_id)
	if not open:
		face.modulate = LOCKED
	var title := menu._label(button, entry["name"], 12, tint)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(title, Vector2(0, 100), Vector2(extent.x, 0))
	var words := menu._label(button, sub, 10, MainMenu.GOLD if worn else MainMenu.DIM)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu._place(words, Vector2(6, 118), Vector2(extent.x - 12, 0))


func _wear(kind: String, entry_id: String) -> void:
	if not Profile.wear(kind, entry_id):
		return
	_refresh()
	var again := _page.find_child("%s_%s" % [kind, entry_id], true, false) as Control
	if again != null:
		again.grab_focus()


func _fill_rivals() -> void:
	_search_bar()
	if not _query.is_empty():
		_fill_found()
		return
	var top := SEARCH.y + GAP
	var invite := _framed_button(_page, "Invite", Vector2(PAGE.size.x, 60), MainMenu.GOLD)
	invite.position.y = top
	invite.pressed.connect(_invite)
	menu._label(invite, "INVITE A FRIEND", 22, MainMenu.GOLD).position = Vector2(16, 6)
	menu._label(invite, "A VERSUS ROOM FOR THE TWO OF YOU: SEND THEM ITS CODE", 11, MainMenu.BONE).position = Vector2(17, 36)
	_heading(_page, top + 76, "RIVALS  ·  %d" % Profile.rivals.size(), "THE LAST %d YOU FACED" % Profile.MAX_RIVALS)
	if Profile.rivals.is_empty():
		var hint := menu._label(_page, "Nobody yet. Play VERSUS with a friend: whoever you face shows up here, with your record against them.",
				15, MainMenu.BONE, menu._body)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu._place(hint, Vector2(0, top + 110), Vector2(PAGE.size.x, 0))
		return
	var list := _list(top + 106)
	for rival: Dictionary in Profile.rivals:
		var record := "W %d  L %d" % [rival.get("won", 0), rival.get("lost", 0)]
		if rival.get("drawn", 0) > 0:
			record += "  D %d" % rival["drawn"]
		var row := _player_row(list, "Rival_%s" % rival["id"], rival, record, rival.get("won", 0) > rival.get("lost", 0), "COMPARE")
		row.pressed.connect(func() -> void:
			_rival = rival
			_show_tab(3))


## FIND A PLAYER over your rivals (user, 20 Oct 2026: "people can search players by their username"): a name, how it
## starts, or a FearFlip ID, looked up in the player directory on Enter or FIND.
func _search_bar() -> void:
	var edit := _line_edit(_page, _query, "FIND A PLAYER  ·  NAME OR FF-ID", Versus.MAX_NAME, 18)
	edit.name = "Search"
	menu._place(edit, Vector2.ZERO, Vector2(PAGE.size.x - SEARCH.x - GAP, SEARCH.y))
	edit.text_submitted.connect(_search)
	var go := _framed_button(_page, "Find", SEARCH, MainMenu.GOLD)
	go.position.x = PAGE.size.x - SEARCH.x
	go.pressed.connect(func() -> void: _search(edit.text))
	var word := menu._label(go, "FIND", 16, MainMenu.GOLD)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	menu._place(word, Vector2.ZERO, SEARCH)


## A search from the bar; its finds come to _show_found. An empty one lists your rivals again.
func _search(text: String) -> void:
	_query = text.strip_edges().to_upper()
	_found.clear()
	_status = ""
	_rival = {}
	if not _query.is_empty():
		_status = LOOKING if not Net.http_server().is_empty() else NO_SERVER
	if _status == LOOKING:
		Profile.search(_query, _show_found.bind(_query))
	_show_tab(3)
	_focus_found()


## The finds for `asked`, listed while RIVALS still shows that search (an answer to an older one is dropped).
func _show_found(found: Variant, asked: String) -> void:
	if asked != _query:
		return
	_found.assign(found if found is Array else [])
	_status = OUT_OF_REACH if found == null else (NOBODY if _found.is_empty() else "")
	if _tab == 3 and _rival.is_empty():
		_show_tab(3)
		_focus_found()


## The last search's finds, each with its E/D (pressed: compared with you), or why there are none.
func _fill_found() -> void:
	var top := SEARCH.y + GAP
	_heading(_page, top, "FOUND  ·  %d" % _found.size() if _status.is_empty() else "FIND A PLAYER", "")
	var rivals := menu._text_button(_page, "YOUR RIVALS", 13)
	rivals.name = "YourRivals"
	rivals.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu._place(rivals, Vector2(PAGE.size.x - 160, top - 4), Vector2(160, 30))
	rivals.pressed.connect(_search.bind(""))
	if not _status.is_empty():
		var line := menu._label(_page, _status, 15, MainMenu.BONE, menu._body)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu._place(line, Vector2(0, top + 36), Vector2(PAGE.size.x, 0))
		return
	var list := _list(top + 32)
	for card: Dictionary in _found:
		var me: bool = card["id"] == Profile.id
		var row := _player_row(list, "Found_%s" % card["id"], card, "E/D " + Profile.ratio_text(Profile.escape_ratio(card)),
				false, "YOU" if me else "COMPARE")
		row.pressed.connect(_select.bind(0) if me else _compare.bind(card))


## A find compared with you; if you've met them in VERSUS, your record against them comes along.
func _compare(card: Dictionary) -> void:
	_rival = card
	for rival in Profile.rivals:
		if rival["id"] == card["id"]:
			_rival = rival.merged(card, true)
	_show_tab(3)


## The first find in focus, else FIND (after the page was built again).
func _focus_found() -> void:
	var first := _page.find_child("Found_*", true, false) as Control
	(first if first != null else _page.get_node("Find") as Control).grab_focus()


## You and a rival side by side, the better of each pair in gold, your record against them above.
func _fill_compare() -> void:
	var me := Profile.read_card(Profile.card())
	var rival := _rival
	var width := PAGE.size.x
	framed_avatar(menu, _page, Vector2.ZERO, 64, me["avatar"], me["frame"])
	menu._label(_page, Profile.shown_name(), 16, MainMenu.BONE).position = Vector2(74, 8)
	menu._label(_page, "LV %d" % me["level"], 12, MainMenu.GOLD).position = Vector2(75, 34)
	framed_avatar(menu, _page, Vector2(width - 64, 0), 64, rival["avatar"], rival["frame"])
	for line: Array in [[_rival_name(rival), 16, MainMenu.BONE, 8.0], ["LV %d" % rival["level"], 12, MainMenu.GOLD, 34.0]]:
		var label := menu._label(_page, line[0], line[1], line[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		menu._place(label, Vector2(0, line[3]), Vector2(width - 74, 0))
	var versus := menu._label(_page, "VS", 22, MainMenu.BLOOD)
	versus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(versus, Vector2(0, 16), Vector2(width, 0))
	var met := "YOUR RECORD AGAINST THEM  ·  W %d  L %d  D %d" % [rival.get("won", 0), rival.get("lost", 0), rival.get("drawn", 0)]
	var record := menu._label(_page, met if rival.has("met") else "YOU HAVEN'T MET IN VERSUS YET", 12, MainMenu.BONE)
	record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu._place(record, Vector2(0, 80), Vector2(width, 0))
	var rows := [["LEVEL", "level"], ["MATCHES", "vs_matches"], ["WINS", "vs_wins"], ["WIN RATE", ""], ["ESCAPES", "vs_escapes"],
			["DEVIL WINS", "vs_devil_wins"], ["BEST FLOOR", "best_floor"], ["FLOORS CLEARED", "floors"], ["E/D RATIO", ""],
			["TIME PLAYED", "minutes"]]
	for i in rows.size():
		var y := 112.0 + i * 38.0
		var caption: String = rows[i][0]
		var mine := _value(caption, me, rows[i][1])
		var theirs := _value(caption, rival, rows[i][1])
		var strip := Panel.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_theme_stylebox_override("panel", menu._panel_style(Color(MainMenu.PANEL_BORDER, 0.5), 1))
		_page.add_child(strip)
		menu._place(strip, Vector2(0, y), Vector2(width, 32))
		var middle := menu._label(strip, caption, 11, MainMenu.DIM)
		middle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		menu._place(middle, Vector2(0, 8), Vector2(width, 0))
		menu._label(strip, _shown(caption, mine), 16, MainMenu.GOLD if mine > theirs else MainMenu.BONE).position = Vector2(12, 3)
		var right := menu._label(strip, _shown(caption, theirs), 16, MainMenu.GOLD if theirs > mine else MainMenu.BONE)
		right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		menu._place(right, Vector2(0, 3), Vector2(width - 12, 0))
	var back := menu._text_button(_page, "ALL RIVALS" if _query.is_empty() else "BACK", 15)
	back.name = "AllRivals"
	back.position = Vector2(-4, PAGE.size.y - 30)
	back.pressed.connect(_select.bind(3))
	back.grab_focus()
	var rival_id := str(rival.get("id", ""))
	if not rival_id.is_empty() and rival_id != Profile.id and not Net.http_server().is_empty():
		# Into (or out of) your friends: the dashboard's drawer lists them, online or not (FriendsDrawer).
		var friend := Profile.is_friend(rival_id)
		var befriend := menu._text_button(_page, "FRIENDS  ·  REMOVE" if friend else "+ ADD FRIEND", 15)
		befriend.name = "Befriend"
		befriend.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if not friend:
			befriend.add_theme_color_override("font_color", MainMenu.GOLD)
		menu._place(befriend, Vector2(width - 200, PAGE.size.y - 30), Vector2(204, 30))
		befriend.pressed.connect(func() -> void:
			if Profile.is_friend(rival_id):
				Profile.remove_friend(rival_id)
			else:
				Profile.add_friend(rival)
			_show_tab(3)
			(_page.get_node("Befriend") as Control).grab_focus())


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


## INVITE A FRIEND: back on the dashboard's VERSUS page with a room made (its code to copy, CrazyGames' Invite button).
func _invite() -> void:
	menu._close_screen()
	menu._show_page(2)
	if Net.code.is_empty():
		menu._versus_pressed()


# --- Pieces -------------------------------------------------------------------------------------------------------

## A side's plate: the UI kit's framed card (a little see-through, so the lobby glows behind it) with its corners. The
## delivered card_bg/panel_bg frames are drawn too ornate for panels full of numbers: stretched to fit, their spikes and
## drapes ran over the words (user, 24 Oct 2026: no weird UI), so the ornament lives on the corners now.
func _plate(rect: Rect2) -> Control:
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := MainMenu.card_style()
	style.bg_color.a = 0.86
	plate.add_theme_stylebox_override("panel", style)
	add_child(plate)
	menu._place(plate, rect.position, rect.size)
	MainMenu.corners(self, plate)
	return menu._holder(plate, "Contents")


func _heading(parent: Control, y: float, title: String, hint: String) -> void:
	menu._label(parent, title, 16, MainMenu.BRASS.lightened(0.25), menu._tracked(menu._body, 3)).position = Vector2(0, y)
	var right := menu._label(parent, hint, 11, MainMenu.DIM)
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
		tile.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if art != null else menu._panel_style(MainMenu.PANEL_BORDER, 1))
		parent.add_child(tile)
		menu._place(tile, Vector2((i % 3) * (TILE.x + GAP), y + floori(i / 3.0) * (TILE.y + GAP)), TILE)
		if art != null:
			menu._image(tile, art, TextureRect.STRETCH_SCALE, true)
		# Both inside stat_tile.png's dark panel (y 17-46 of the tile), clear of its ornate border.
		var value := menu._label(tile, numbers[i][1], 20, MainMenu.BONE)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		menu._place(value, Vector2(0, 11), Vector2(TILE.x, 0))
		var caption := menu._fit(menu._label(tile, numbers[i][0], 10, MainMenu.DIM), TILE.x - 36)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		menu._place(caption, Vector2(0, 33), Vector2(TILE.x, 0))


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
	menu._place(words, Vector2(2, 70), Vector2(extent.x - 4, 0))
	var title := menu._label(words, challenge["name"], 11, MainMenu.BONE if won else MainMenu.DIM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var count := mini(MetaState.stat(challenge["stat"]), challenge["goal"])
	var how := menu._label(words, "DONE" if won else "%d / %d" % [count, challenge["goal"]], 10, MainMenu.GOLD if won else MainMenu.DIM)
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
	var style := menu._panel_style(edge, 2 if edge == MainMenu.GOLD else 1)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	parent.add_child(button)
	menu._hoverable(button)
	button.add_theme_stylebox_override("focus", menu._panel_style(MainMenu.BLOOD, 2, Color.TRANSPARENT))
	return button


## A player in a list (a rival, or a find): their face, name, level and title, and `score` on the right (gold when
## `lead`) over `action`.
func _player_row(list: Control, node_name: String, card: Dictionary, score: String, lead: bool, action: String) -> Button:
	var row := _framed_button(list, node_name, Vector2(PAGE.size.x - 12, ROW_H), MainMenu.PANEL_BORDER)
	framed_avatar(menu, row, Vector2(8, 8), 56, card["avatar"], card["frame"])
	menu._label(row, _rival_name(card), 16, MainMenu.BONE).position = Vector2(76, 10)
	menu._label(row, "LV %d  ·  %s" % [card["level"], Profile.find("title", card["title"])["name"]], 11,
			MainMenu.DIM).position = Vector2(77, 38)
	for line: Array in [[score, 16, MainMenu.GOLD if lead else MainMenu.BONE, 10.0], [action, 11, MainMenu.DIM, 40.0]]:
		var label := menu._label(row, line[0], line[1], line[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		menu._place(label, Vector2(0, line[3]), Vector2(row.custom_minimum_size.x - 14, 0))
	return row


## A line to type on, underlined faintly and gold while you type, in upper case as names are kept.
func _line_edit(parent: Control, text: String, placeholder: String, longest: int, font_size: int) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = text
	edit.placeholder_text = placeholder
	edit.max_length = longest
	edit.add_theme_font_override("font", menu._display)
	edit.add_theme_font_size_override("font_size", font_size)
	edit.add_theme_color_override("font_color", MainMenu.BONE)
	edit.add_theme_color_override("font_placeholder_color", MainMenu.DIM)
	edit.add_theme_color_override("caret_color", MainMenu.GOLD)
	var line := StyleBoxFlat.new()
	line.bg_color = Color.TRANSPARENT
	line.border_color = Color(MainMenu.BONE, 0.25)
	line.border_width_bottom = 1
	edit.add_theme_stylebox_override("normal", line)
	var focus := line.duplicate() as StyleBoxFlat
	focus.border_color = MainMenu.GOLD
	edit.add_theme_stylebox_override("focus", focus)
	parent.add_child(edit)
	edit.text_changed.connect(func(typed: String) -> void:
		var caret := edit.caret_column
		edit.text = typed.to_upper()
		edit.caret_column = caret)
	return edit


## A scrolling column of rows, from `y` down.
func _list(y: float) -> VBoxContainer:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", int(GAP))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll(y).add_child(list)
	return list


func _scroll(y: float) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	MainMenu.scroll_bar(scroll)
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
	fill.bg_color = MainMenu.GOLD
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
