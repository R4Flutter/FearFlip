extends McpTestSuite
## The profile (Profile, ProfileScreen): an ID minted once and kept, names cleaned, the level read off the stats, style
## worn only once open, VERSUS rounds banked (forfeits not), the card fits the wire, rivals kept newest first with your
## record against them, badges and their showcase, and the screen with every tab giving the dashboard back.

const PROFILE := "user://test_profile.cfg"
const SAVE := "user://test_run_state.cfg"


func suite_name() -> String:
	return "profile"


func suite_setup(_ctx: Dictionary) -> void:
	MetaState.profile_path = PROFILE
	RunState.save_path = SAVE


func setup() -> void:
	_reset()


func teardown() -> void:
	_reset()


func _reset() -> void:
	MetaState.stats = {}
	Profile.id = "FF-000001"
	Profile.worn = {}
	Profile.rivals.clear()
	Profile.friends.clear()
	Profile.presence = {}
	Profile.invites.clear()
	Profile.added.clear()
	Profile.ignored.clear()
	Profile.chosen_name = ""
	Profile.named_at = 0
	Profile.name_refused = false
	Profile.portal_name = ""
	Profile.play_time = 0.0
	Versus.reset()
	Versus.host = true


## A rival's card as it would arrive, under `id`.
func _card(id: String) -> Dictionary:
	var msg := Profile.card()
	msg[1] = id
	return Profile.read_card(msg)


func test_a_new_profile_mints_its_id_once() -> void:
	var cfg := ConfigFile.new()
	assert_true(Profile.load_state(cfg), "a new profile gets an ID (and the caller saves it)")
	var id := Profile.id
	assert_true(id.begins_with("FF-") and id.length() == 9 and id.substr(3).is_valid_int(), id)
	Profile.save_state(cfg)
	assert_false(Profile.load_state(cfg), "a saved profile keeps it")
	assert_eq(Profile.id, id)


## The player directory's key: an older profile (ID, no key) gets one and is saved at once; kept from then on.
func test_a_profile_mints_its_directory_key_once() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "id", "FF-123456")
	assert_true(Profile.load_state(cfg), "an older profile gets its key (and the caller saves it)")
	var key := Profile.secret
	assert_eq(key.length(), 32, key)
	Profile.save_state(cfg)
	assert_false(Profile.load_state(cfg), "kept")
	assert_eq(Profile.secret, key)
	assert_eq(Profile.id, "FF-123456", "the ID it had")


## E/D, escapes per death (user, 20 Oct 2026: a ratio of floors cleared to deaths "like BGMI has K/D"): every floor
## counts until the first death, as K/D counts every kill; a card from before deaths were on it shows none.
func test_e_d_is_floors_cleared_per_death() -> void:
	assert_eq(Profile.ratio_text(Profile.escape_ratio({"floors": 37, "deaths": 20})), "1.85")
	assert_eq(Profile.ratio_text(Profile.escape_ratio({"floors": 4, "deaths": 0})), "4.00", "no deaths yet")
	assert_eq(Profile.ratio_text(Profile.escape_ratio({"floors": 0, "deaths": 0})), "0.00")
	assert_eq(Profile.ratio_text(Profile.escape_ratio({"floors": 9})), "-", "an older card")
	MetaState.stats = {"floors": 6, "deaths": 4}
	assert_eq(Profile.read_card(Profile.card())["deaths"], 4, "your card carries your deaths")


## A search's answer as the screen lists it: cards shaped as rivals' are (every CARD_KEYS field, whole numbers where
## JSON hands back floats), anything without an ID dropped, null for no answer at all.
func test_a_search_answer_reads_like_rival_cards() -> void:
	var answer: Variant = JSON.parse_string(JSON.stringify({"players": [
			{"id": "FF-424242", "name": "RUSTY", "level": 3, "title": "survivor", "floors": 30, "deaths": 12},
			"junk", {"name": "NO ID"}]}))
	var found: Variant = Profile.found(answer)
	assert_true(found is Array and found.size() == 1, "only cards with an ID: %s" % [found])
	var rusty: Dictionary = found[0]
	assert_eq(typeof(rusty["level"]), TYPE_INT, "whole numbers")
	assert_eq(rusty["level"], 3)
	assert_eq(rusty["name"], "RUSTY")
	assert_eq(rusty["vs_wins"], 0, "a count it lacks reads 0")
	assert_eq(rusty["frame"], "", "a style it lacks reads as the first (Profile.find)")
	assert_eq(Profile.found(null), null, "out of reach")
	assert_eq(Profile.found({"error": "not found"}), null)


func test_names_are_cleaned_and_a_portal_name_wins() -> void:
	assert_eq(Profile.clean_name("  dark<b>Runner!! "), "DARKBRUNNER")
	assert_eq(Profile.clean_name("x".repeat(40)).length(), Profile.NAME_LENGTH)
	assert_eq(Profile.shown_name(), Profile.NAMELESS, "nothing picked")
	assert_eq(Profile.wire_name(), "", "and nothing sent: the other side says YOUR FRIEND")
	Profile.rename("rusty cake")
	assert_eq(Profile.shown_name(), "RUSTY CAKE")
	assert_eq(Versus.my_name, "RUSTY CAKE", "VERSUS sends the new name")
	Profile.portal_name = "CgUser42"
	assert_false(Profile.can_rename(), "CrazyGames names stay CrazyGames'")
	assert_eq(Profile.shown_name(), "CGUSER42")


## User, 30 Nov 2026: the name is picked after the tutorial, and "should not be changed a lot".
func test_a_name_is_picked_once_then_changes_once_a_month() -> void:
	var day := 86400.0
	var now := 1_800_000_000.0
	assert_true(Profile.name_due(), "no name yet: the dashboard asks")
	assert_false(Profile.rename("ab", now), "too short")
	assert_false(Profile.rename("  <!>  ", now), "nothing left once cleaned")
	assert_true(Profile.rename("raj", now), "the first pick is free")
	assert_false(Profile.name_due())
	assert_eq(Profile.rename_wait(now), Profile.RENAME_DAYS)
	assert_false(Profile.rename("other", now + day), "not the next day")
	assert_false(Profile.rename("", now + day), "nor emptied, which would make the next pick free")
	assert_eq(Profile.chosen_name, "RAJ")
	assert_eq(Profile.rename_wait(now + 29.5 * day), 1)
	assert_eq(Profile.rename_wait(now - 400 * day), Profile.RENAME_DAYS, "a clock turned back adds nothing to the wait")
	var cfg := ConfigFile.new()
	Profile.save_state(cfg)
	Profile.named_at = 0
	Profile.load_state(cfg)
	assert_eq(Profile.named_at, int(now), "a restart keeps the wait")
	assert_false(Profile.rename("raj", now + 31 * day), "the same name uses nothing up")
	assert_eq(Profile.rename_wait(now + 31 * day), 0)
	assert_true(Profile.rename("rusty", now + 31 * day))
	assert_eq(Profile.rename_wait(now + 31 * day), Profile.RENAME_DAYS, "and the wait starts over")
	Profile.name_refused = true
	assert_true(Profile.rename("rusty two", now + 32 * day), "a name the directory refused can always be replaced")
	Profile.chosen_name = ""
	Profile.portal_name = "CgUser42"
	assert_false(Profile.name_due(), "a CrazyGames player has theirs already")


func test_the_name_card_asks_once_and_the_profile_only_shows_the_name() -> void:
	Settings.settings_path = "user://test_settings.cfg"
	RunState._loaded = true
	MetaState._loaded = true
	var menu: MainMenu = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	var after := [0]
	menu.cards.open_name(func() -> void: after[0] += 1)
	var edit := menu.cards.name_card.find_child("NameEdit", true, false) as LineEdit
	var save := menu.cards.name_card.find_child("NameSave", true, false) as Button
	assert_false(menu._can_slide(), "Back on a phone doesn't quit the game under the card")
	assert_true(save.disabled, "nothing typed")
	menu.cards.dismiss()
	assert_true(menu.cards.name_up(), "the first name can't be waved off")
	edit.text = "raj<9"
	edit.text_changed.emit(edit.text)
	assert_eq(edit.text, "RAJ9", "only what a name can hold goes in")
	assert_false(save.disabled)
	save.pressed.emit()
	assert_eq(Profile.chosen_name, "RAJ9")
	assert_false(menu.cards.name_up())
	assert_eq(after[0], 1, "the cards behind it carry on")
	menu._open_profile()
	var profile := menu._screen as ProfileScreen
	assert_eq(profile.find_children("*", "LineEdit", true, false).size(), 0, "no name field left open to type over")
	var rename := profile._card.get_node("Rename") as Button
	assert_true(rename.disabled, "just named: " + rename.text)
	assert_eq(rename.text, "NEW NAME IN %d DAYS" % Profile.RENAME_DAYS)
	Profile.named_at = 0
	profile._refresh()
	rename = profile._card.get_node("Rename") as Button
	assert_eq(rename.text, "CHANGE NAME")
	rename.pressed.emit()
	assert_true(menu.cards.name_up(), "a change opens the same card")
	menu.cards.dismiss()
	assert_false(menu.cards.name_up(), "and can be cancelled")
	assert_eq(menu._screen, profile, "back on the profile")
	assert_eq(Profile.chosen_name, "RAJ9")
	assert_true(profile._card.has_node("Rename"))
	menu._close_screen()


func test_the_level_is_read_off_the_stats() -> void:
	assert_eq(Profile.level(), 1, "nothing played")
	assert_eq(Profile.progress(Profile.LEVEL_STEP - 1), Vector3i(1, Profile.LEVEL_STEP - 1, Profile.LEVEL_STEP))
	assert_eq(Profile.progress(Profile.LEVEL_STEP).x, 2)
	assert_eq(Profile.progress(Profile.LEVEL_STEP * 3), Vector3i(3, 0, Profile.LEVEL_STEP * 3), "level 3 takes 400 + 800")
	MetaState.stats = {"floors": 12, "deaths": 50}
	assert_eq(Profile.xp(), 1200, "floors pay, deaths don't")
	assert_eq(Profile.level(), 3)


func test_a_level_gained_is_announced_with_the_floor() -> void:
	MetaState.stats = {"floors": 3}
	var news := MetaState.record({"floors": 1})
	assert_true(news.has("LEVEL UP  ·  2"), str(news))


func test_style_is_worn_only_once_open() -> void:
	assert_eq(Profile.wearing("title")["id"], "lost_soul", "everyone starts on the first")
	assert_false(Profile.wear("title", "master_devil"), "locked")
	assert_false(Profile.wear("title", "no_such_title"))
	MetaState.stats = {"vs_devil_wins": 25}
	assert_true(Profile.wear("title", "master_devil"))
	assert_eq(Profile.wearing("title")["id"], "master_devil")
	MetaState.stats = {}
	assert_eq(Profile.wearing("title")["id"], "lost_soul", "a save naming one not open shows the first")
	for kind: String in Profile.STYLE:
		assert_eq(int(Profile.STYLE[kind][0]["goal"]), 1, "%s: the first is everyone's" % kind)


func test_versus_rounds_bank_into_the_career_and_forfeits_dont() -> void:
	Versus.results.append({"host_ran": true, "result": Versus.Result.ESCAPED, "seconds": 90.0})
	var news := Profile.note_round(true, Versus.Result.ESCAPED)
	assert_eq(MetaState.stat("vs_escapes"), 1)
	assert_eq(MetaState.stat("vs_runs"), 1)
	assert_eq(MetaState.stat("vs_matches"), 0, "one round isn't a match")
	assert_true(news.has("CHALLENGE  ·  FIRST ESCAPE"), str(news))
	assert_eq(Profile.main_role(), "RUNNER MAIN")
	Versus.results.append({"host_ran": false, "result": Versus.Result.CAUGHT, "seconds": 60.0})
	Profile.note_round(false, Versus.Result.CAUGHT)
	assert_eq(MetaState.stat("vs_devil_wins"), 1, "the host was the Devil in round 2 and caught them")
	assert_eq(MetaState.stat("vs_matches"), 1)
	assert_eq(MetaState.stat("vs_wins"), 1, "escaped beats caught: the host wins the match")
	Profile.note_round(true, Versus.Result.DEVIL_LEFT)
	Profile.note_round(false, Versus.Result.RUNNER_LEFT)
	assert_eq(MetaState.stat("vs_rounds"), 2, "a round someone left banks nothing")


func test_the_card_crosses_the_wire_and_fits() -> void:
	Profile.id = "FF-123456"
	MetaState.stats = {"vs_matches": 12345, "floors": 999999, "deaths": 999999}
	Profile.play_time = 1.0e7
	var msg := Profile.card()
	assert_true(Versus.valid(msg), "its shape is CARD's")
	assert_eq(Versus.decode(Versus.encode(msg)), msg)
	assert_true(Versus.encode(msg).size() <= Versus.MAX_BYTES, "%d bytes" % Versus.encode(msg).size())
	assert_eq(Profile.read_card(msg)["vs_matches"], 12345)
	assert_false(Versus.valid([Versus.CARD, "FF-123456", 3]), "a short card is dropped")
	for kind: String in Profile.STYLE:
		for entry: Dictionary in Profile.STYLE[kind]:
			assert_true(String(entry["id"]).length() <= Versus.MAX_NAME, "%s fits the wire" % entry["id"])


func test_rivals_are_kept_newest_first_with_your_record() -> void:
	for i in Profile.MAX_RIVALS + 2:
		Profile.meet(_card("FF-1000%02d" % i), "Rival%d" % i)
	assert_eq(Profile.rivals.size(), Profile.MAX_RIVALS, "the oldest drop off")
	assert_eq(Profile.rivals[0]["name"], "Rival%d" % (Profile.MAX_RIVALS + 1), "newest first")
	Profile.meet(_card(Profile.id), "Me")
	assert_ne(Profile.rivals[0]["id"], Profile.id, "your own card in a second tab isn't a rival")
	Profile.meet({}, "OldGame")
	assert_eq(Profile.rivals.size(), Profile.MAX_RIVALS, "an older game sends no card")

	var rival_id: String = Profile.rivals[0]["id"]
	Versus.peer_card = _card(rival_id)
	Versus.results.assign([{"host_ran": true, "result": Versus.Result.CAUGHT, "seconds": 50.0},
			{"host_ran": false, "result": Versus.Result.ESCAPED, "seconds": 80.0}])
	Profile.note_round(false, Versus.Result.ESCAPED)
	assert_eq(Profile.rivals[0]["lost"], 1, "caught vs escaped: the guest won the match we hosted")
	Profile.meet(_card(rival_id), "Renamed")
	assert_eq(Profile.rivals[0]["lost"], 1, "the record outlives a new card")
	assert_eq(Profile.rivals[0]["name"], "Renamed")


func test_badges_are_the_challenges_with_tiers_and_a_showcase() -> void:
	assert_eq(Profile.showcase().size(), 0)
	MetaState.stats = {"floors": 100, "sigils": 10}
	var best := Profile.showcase()
	assert_eq(best.map(func(challenge: Dictionary) -> String: return challenge["id"]),
			["the_long_night", "deep_sleeper", "insomniac"], "worth the most first")
	assert_eq(Profile.tier(Unlocks.challenge("first_light")), 0)
	assert_eq(Profile.tier(Unlocks.challenge("ring_of_keys")), 1)
	assert_eq(Profile.tier(Unlocks.challenge("the_long_night")), 2)
	assert_eq(Profile.family(Unlocks.challenge("awakened")), "clears_act")


func test_the_screen_opens_every_tab_and_gives_the_dashboard_back() -> void:
	Settings.settings_path = "user://test_settings.cfg"
	RunState._loaded = true
	MetaState._loaded = true
	MetaState.stats = {"vs_matches": 3, "vs_wins": 2, "floors": 30}
	Profile.meet(_card("FF-424242"), "Rusty")
	var menu: MainMenu = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	assert_true(menu._safe.has_node("Profile") and menu._profile_card.position.y < MainMenu.MENU_TOP,
			"your card sits in the top-left corner, over the menu column (BGMI's place)")
	menu._open_profile()
	var profile := menu._screen as ProfileScreen
	assert_true(profile != null, "the profile is the open hub screen")
	for tab in ProfileScreen.TABS.size():
		profile._select(tab)
		assert_gt(profile._page.get_child_count(), 0, ProfileScreen.TABS[tab])
	assert_eq(profile._tabs.map(func(tab: Button) -> String: return tab.text), ["OVERVIEW", "BADGES", "STYLE"],
			"no RIVALS: that's the friends list's (user, 30 Nov 2026)")
	profile._compare(Profile.rivals[0])
	assert_true(profile._page.has_node("ToFriends"), "a rival compared, with the way to the friends list")
	profile._select(2)
	assert_false(profile._page.has_node("ToFriends"), "a tab goes back to your own profile")
	profile._wear("title", "survivor")
	assert_eq(Profile.wearing("title")["id"], "survivor", "30 floors cleared opens SURVIVOR")
	menu._close_screen()
	assert_true(menu._screen == null)
	assert_true(menu._menu.visible and menu._right.visible, "the dashboard comes back")


## Rivals live in the friends list alone (user, 30 Nov 2026: "remove this rivals from profile page keep this in only"
## the friends list): its RIVALS tab has the invite by code and your record against each, friends or not.
func test_the_friends_list_keeps_your_rivals() -> void:
	var menu := _open_menu()
	var drawer := menu._friends
	drawer.open()
	drawer._set_filter(drawer.Tab.RIVALS)
	assert_true(drawer._list.has_node("InviteByCode"), "a room to invite a friend into")
	assert_true(_shows(drawer._list, drawer.NO_RIVALS), "nobody faced yet")
	Profile.meet(_card("FF-424242"), "Rusty")
	Profile.rivals[0].merge({"won": 3, "lost": 1, "drawn": 1}, true)
	Profile.add_friend(_card("FF-600001").merged({"name": "IVY"}, true))
	drawer._paint_list()
	assert_eq(drawer._filters[drawer.Tab.RIVALS].text, "RIVALS  ·  1")
	var row := drawer._list.find_child("Rival_FF-424242", true, false) as Button
	assert_true(row != null and _shows(row, "W3 L1 D1  ·  LV 1"), "still listed once you have friends, with your record")
	assert_eq(drawer._list.find_child("Friend_FF-600001", true, false), null, "only rivals under RIVALS")
	(row.find_child("Profile_FF-424242", true, false) as Button).pressed.emit()
	var profile := menu._screen as ProfileScreen
	assert_eq(profile._rival.get("won"), 3, "compared, your record along")
	(profile._page.get_node("ToFriends") as Button).pressed.emit()
	assert_true(menu._screen == null and drawer.is_open, "back to the friends list")
	assert_true(drawer._list.find_child("Rival_FF-424242", true, false) != null, "on RIVALS, where you left it")
	(drawer._list.find_child("Add_FF-424242", true, false) as Button).pressed.emit()
	assert_true(Profile.is_friend("FF-424242"), "a rival added as a friend")
	drawer.close(true)


## The friends list finds players by name (user, 20 Oct 2026: "people can search players by their username"): the finds
## listed with their E/D, one compared side by side and back to the finds, a stale answer ignored, and an empty search
## showing the list again. OVERVIEW leads the campaign with your E/D.
func test_the_friends_list_finds_players_and_compares_them() -> void:
	MetaState.stats = {"floors": 37, "deaths": 20}
	var menu := _open_menu()
	menu._open_profile()
	assert_true(_shows((menu._screen as ProfileScreen)._page, "E/D RATIO") and _shows((menu._screen as ProfileScreen)._page, "1.85"),
			"E/D on OVERVIEW")
	menu._close_screen()
	var drawer := menu._friends
	drawer.open()
	drawer._find("  ru ")
	assert_eq(drawer._query, "RU", "asked in upper case, as names are kept")
	var answer: Variant = JSON.parse_string(JSON.stringify({"players": [
			{"id": "FF-424242", "name": "RUSTY", "level": 3, "title": "survivor", "floors": 30, "deaths": 12},
			{"id": Profile.id, "name": "RUNNER ME"}]}))
	drawer._show_found(Profile.found(answer), "RU")
	var row := drawer._list.find_child("Found_FF-424242", true, false) as Button
	assert_true(row != null and _shows(row, "LV 3  ·  E/D 2.50"), "a find, with its E/D")
	assert_eq((drawer._list.find_child("Add_" + Profile.id, true, false) as Button).text, "YOU", "you, if your name fits")
	row.pressed.emit()
	var profile := menu._screen as ProfileScreen
	assert_eq(profile._rival.get("id"), "FF-424242", "compared side by side")
	assert_true(_shows(profile._page, "E/D RATIO") and _shows(profile._page, "2.50"), "E/D compared too")
	(profile._page.get_node("ToFriends") as Button).pressed.emit()
	var me := drawer._list.find_child("Found_" + Profile.id, true, false) as Button
	assert_true(drawer.is_open and me != null, "back to the finds")
	me.pressed.emit()
	assert_true((menu._screen as ProfileScreen)._rival.is_empty(), "yourself: your own profile, nothing to compare")
	menu._close_screen()
	drawer.open()
	drawer._show_found([], "RU")
	assert_true(_shows(drawer._list, drawer.NOBODY), "nobody by that name")
	drawer._show_found(null, "RU")
	assert_true(_shows(drawer._list, drawer.OUT_OF_REACH), "no answer")
	drawer._show_found(Profile.found(answer), "OLDER")
	assert_true(_shows(drawer._list, drawer.OUT_OF_REACH), "an answer to an older search is dropped")
	drawer._find("")
	assert_true(drawer._query.is_empty() and _shows(drawer._list, drawer.EMPTY), "the list again")
	drawer.close(true)


func _open_menu() -> MainMenu:
	Settings.settings_path = "user://test_settings.cfg"
	RunState._loaded = true
	MetaState._loaded = true
	var menu: MainMenu = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	return menu


## A label under `root` reading `text`.
func _shows(root: Node, text: String) -> bool:
	return root != null and root.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text == text)


## The friends drawer's list (user, 24 Nov 2026): one-sided adds kept in the profile, a "here" answer read into who's
## online, how long ago the others were, and the invites waiting.
func test_friends_are_kept_and_a_here_answer_says_who_is_on() -> void:
	assert_true(Profile.add_friend(_card("FF-600001").merged({"name": "IVY"}, true)))
	assert_false(Profile.add_friend(_card("FF-600001")), "once")
	assert_false(Profile.add_friend(_card(Profile.id)), "never yourself")
	assert_true(Profile.add_friend(_card("FF-600002").merged({"name": "ASH"}, true)))
	MetaState.load_profile()
	assert_eq(Profile.friends.map(func(friend: Dictionary) -> String: return friend["id"]), ["FF-600001", "FF-600002"],
			"saved with the profile")
	assert_false(Profile.take_here({"friends": "nope"}), "not an answer: nothing changes")
	var answer := {"friends": [_card("FF-600002").merged({"name": "ASH", "level": 9.0, "online": true, "ago": 4.0}, true),
			_card("FF-600001").merged({"name": "IVY", "online": false, "ago": 90061.0}, true)],
			"invites": [_card("FF-600002").merged({"name": "ASH", "room": "K7QMX", "ago": 30.0}, true),
				_card("FF-600003").merged({"room": "OOPS1"}, true)]}
	assert_true(Profile.take_here(answer))
	assert_true(Profile.is_online("FF-600002"))
	assert_eq(Profile.friends[1]["level"], 9, "their newest card")
	assert_eq(Profile.status_text("FF-600002"), "ONLINE")
	assert_eq(Profile.status_text("FF-600001"), "OFFLINE  ·  1D AGO")
	assert_eq(Profile.friends_by_status()[0]["id"], "FF-600002", "online first")
	assert_eq(Profile.invites.size(), 1, "a room code that can't be one is dropped")
	Profile.answer_invite(Profile.invites[0])
	assert_true(Profile.invites.is_empty())
	assert_true(Profile.take_here(answer))
	assert_true(Profile.invites.is_empty(), "an answered invite stays gone while it waits on the relay")
	Profile.remove_friend("FF-600002")
	assert_false(Profile.is_friend("FF-600002"))
	assert_false(Profile.is_online("FF-600002"))


## User, 24 Nov 2026: a friend list both sides see. A "here" answer's `added` (players whose list holds you) waits
## under ADDED YOU, minus friends, yourself and anyone you waved off (kept with the profile); ADD BACK takes them off it.
func test_who_added_you_waits_until_you_add_back_or_wave_it_off() -> void:
	Profile.add_friend(_card("FF-600011").merged({"name": "ROOK"}, true))
	var answer := {"friends": [], "invites": [], "added": [_card("FF-600011").merged({"name": "ROOK"}, true),
			_card(Profile.id), _card("FF-600012").merged({"name": "SAGE", "online": true, "ago": 2.0}, true),
			_card("FF-600013").merged({"name": "TERN"}, true)]}
	assert_true(Profile.take_here(answer))
	assert_eq(Profile.added.map(func(card: Dictionary) -> String: return card["id"]), ["FF-600012", "FF-600013"],
			"not a friend already, not yourself")
	assert_true(Profile.added[0]["online"])
	Profile.ignore_add("FF-600013")
	MetaState.load_profile()
	assert_true(Profile.ignored.has("FF-600013"), "kept with the profile")
	assert_true(Profile.take_here(answer))
	assert_eq(Profile.added.size(), 1, "waved off for good")
	assert_true(Profile.add_friend(Profile.added[0]))
	assert_true(Profile.added.is_empty(), "added back")
	assert_true(Profile.is_online("FF-600012"), "online at once, as the answer said")
	assert_true(Profile.take_here({"friends": [], "invites": []}), "an older relay sends no `added`")
	assert_true(Profile.added.is_empty())
