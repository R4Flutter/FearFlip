extends McpTestSuite
## Nothing runs out of its box (user, 30 Nov 2026). Suites run without a frame passing, so this holds what's placed by
## hand (the lobby's plates, the profile's card and tiles); tests/tools/check_ui_fit.gd lays out and checks every screen.

const UiFit := preload("res://tests/tools/ui_fit.gd")


func suite_name() -> String:
	return "ui_fit"


func setup() -> void:
	RunState.save_path = "user://test_run_state.cfg"
	MetaState.profile_path = "user://test_profile.cfg"
	Settings.settings_path = "user://test_settings.cfg"
	RunState._loaded = true
	MetaState._loaded = true
	MetaState.stats = {}
	Profile.portal_name = ""


func teardown() -> void:
	MetaState.stats = {}
	MetaState.shards = MetaState.STARTER_SHARDS
	MetaState.acts_unlocked = 1
	Profile.chosen_name = ""
	Profile.worn = {}


func _menu() -> MainMenu:
	var menu: MainMenu = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	return menu


func test_a_plates_clear_middle_scales_the_way_its_art_does() -> void:
	var row := UiKit.safe_rect(Vector2(300, 177), UiKit.ROW_SAFE)
	assert_eq(row, Rect2(66, 38, 168, 99), "at its art's height, px for px")
	var half := UiKit.safe_rect(Vector2(300, 88.5), UiKit.ROW_SAFE)
	assert_eq(half, Rect2(33, 19, 234, 49.5), "drawn at one scale: its ends shrink with its height")
	assert_eq(UiKit.safe_rect(Vector2(300, 400), UiKit.PANEL_SAFE), Rect2(22, 33, 256, 334), "margins in px stay")


func test_the_checker_sees_words_run_out_of_a_plate() -> void:
	var menu := _menu()
	var sub := menu._menu.get_node("Daily").find_child("Sub", true, false) as Label
	assert_eq(UiFit.problems(menu._menu), [] as Array[String])
	sub.position.y += 12.0
	assert_gt(UiFit.problems(menu._menu).size(), 0, "a line pushed over the edge is caught")


func test_the_lobby_holds_everything_in_its_plates() -> void:
	MetaState.acts_unlocked = 2  # NEW RUN too: the most rows there are
	Profile.chosen_name = "WWWWWWMMMMMMWWWW"
	Profile.worn = {"title": "nightmare_survivor"}
	MetaState.stats = {"nightmares": 999, "floors": 999}
	var menu := _menu()
	assert_eq(menu._menu.get_child_count(), 5)
	assert_eq(UiFit.problems(menu._menu), [] as Array[String])
	assert_eq(UiFit.problems(menu._profile_card), [] as Array[String])
	for quest: Control in menu._quests:
		assert_eq(UiFit.problems(quest), [] as Array[String])
	var rows := menu._menu.get_child_count()
	var tall := rows * MainMenu.ROW_SIZE.y + (rows - 1) * MainMenu.ROW_GAP
	assert_true(MainMenu.MENU_TOP + tall <= MainMenu.VIEW.y - 48.0, "the rows end above QUIT")


func test_the_profile_holds_everything_in_its_panels() -> void:
	Profile.chosen_name = "WWWWWWMMMMMMWWWW"
	MetaState.stats = {"vs_rounds": 1234, "vs_matches": 1234, "vs_wins": 1234, "floors": 1234, "deaths": 1}
	var menu := _menu()
	menu._open_profile()
	var profile := menu._screen as ProfileScreen
	assert_eq(UiFit.problems(profile._card.get_parent()), [] as Array[String])
	profile._select(0)
	var tiles := profile._page.get_children().filter(func(node: Node) -> bool: return node is Panel)
	assert_eq(tiles.size(), 12, "VERSUS and CAMPAIGN, six numbers each")
	for tile: Control in tiles:
		assert_eq(UiFit.problems(tile), [] as Array[String])
		assert_true(tile.position.x + tile.size.x <= ProfileScreen.PAGE.size.x, "inside the page")
	menu._close_screen()
