extends SceneTree
## Opens every dashboard screen, laid out for real, and lists whatever runs out of its box (ui_fit.gd); exits 1 if
## anything does. `busy` fills the profile with the longest name and big numbers: run it both ways after a UI change.
##   godot --headless --path godot -s res://tests/tools/check_ui_fit.gd [-- busy] [only=lobby,profile0]
## Windowed with out=<folder>, it saves a picture of each screen too. Its saves are its own (user://shot_*).

var out := ""
var only: PackedStringArray = []
var menu
var fit
var total := 0

func _initialize() -> void:
	_go.call_deferred()

func wait(n: int) -> void:
	for i in n:
		await process_frame

func shot(name: String, node: Control = null) -> void:
	if not only.is_empty() and not only.has(name):
		return
	await wait(50)
	var list: Array = fit.problems(node if node != null else menu)
	total += list.size()
	print("== %s: %d" % [name, list.size()])
	for p in list:
		print("   ", p)
	if not out.is_empty() and DisplayServer.get_name() != "headless":
		RenderingServer.force_draw()  # a covered window stops drawing: the picture would be an older screen's
		root.get_texture().get_image().save_png(out + "/" + name + ".png")

func scroll_down(node: Node) -> void:
	for s in node.find_children("*", "ScrollContainer", true, false):
		s.scroll_vertical = 100000

func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var busy := args.has("busy")
	for arg in args:
		if arg.begins_with("out="):
			out = arg.substr(4)
		elif arg.begins_with("only="):
			only = arg.substr(5).split(",")
	fit = load("res://tests/tools/ui_fit.gd")
	var MS = load("res://scripts/meta_state.gd"); var RS = load("res://scripts/run_state.gd")
	var ST = load("res://scripts/settings.gd"); var TL = load("res://scripts/telemetry.gd")
	var PR = load("res://scripts/profile.gd"); var RC = load("res://scripts/race.gd"); var SE = load("res://scripts/season.gd")
	MS.profile_path = "user://shot_profile.cfg"; RS.save_path = "user://shot_save.cfg"; ST.settings_path = "user://shot_settings.cfg"
	RC.ghost_path = "user://shot_ghost.bin"; TL.config_path = "user://shot_tel.cfg"; TL.queue_path = "user://shot_q.jsonl"; RS.events_path = "user://shot_ev.jsonl"
	for f in ["shot_profile.cfg","shot_save.cfg","shot_settings.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
	RS.load_save()
	MS.tutorial_done = true
	SE.on = true
	var SP = load("res://scripts/season_pass.gd"); var RK = load("res://scripts/room_cards.gd")
	SP.on = true; RK.on = true
	SP.refresh()
	ST.reduce_motion = false
	PR.chosen_name = "RAJ"
	MS.stats = {"floors": 3, "sigils": 4, "chests": 1, "deaths": 2}
	if busy:
		PR.chosen_name = "WWWWWWMMMMMMWWWW"
		MS.acts_unlocked = 3
		RS.current_floor = 12; RS.best_floor = 34
		MS.shards = 12450
		MS.notes_found = 12
		PR.play_time = 3600.0 * 127
		for k in ["floors","sigils","chests","deaths","close_calls","nightmares","grade_s","vs_rounds","vs_matches","vs_wins","vs_escapes","vs_devil_wins","descents"]:
			MS.stats[k] = 1234
		MS.stats["clears_act_1"] = 1
		var HU = load("res://scripts/hunt.gd")
		HU.open_level = 20; HU.best = {20: 3599.9}; HU.clears = 1234; HU.perfects = 12345; HU.catches = 1234
		HU.passed.assign(["duel", "route", "fear"])
		PR.worn = {"title": "nightmare_survivor", "frame": "horned", "avatar": "escaped"}
	SP.embers = 999 if not busy else SP.full() + 199
	if busy:
		RK.held = 999
	menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await wait(150)
	menu._close_season_card(); await wait(30)
	await shot("lobby")
	menu._show_page(1, false); await shot("race")
	menu._show_page(2, false); await shot("versus")
	if menu._pages.size() > 3:  # the HUNT tab, when it's shown
		menu._show_page(3, false); await shot("hunt")
	menu._show_page(0, false)
	if menu._menu.has_node("NewRun"):
		menu._open_acts(); await shot("acts", menu._acts); menu._close_acts(); await wait(20)
	menu._open_how_to(); await shot("howto", menu._how_to); menu._close_how_to(); await wait(20)
	menu._act_refused(5); await shot("toast"); await wait(160)
	for s in ["daily","altar","mirror","archive","settings","season"]:
		menu.call("_open_" + s)
		await shot(s, menu._screen)
		scroll_down(menu._screen)
		await shot(s + "_end", menu._screen)
		menu._close_screen(); await wait(20)
	menu.pass_page.open()  # the Fear Pass (plans/16): both tabs, every reward on the left, the reveals
	await shot("pass", menu._screen)
	for n in SP.LEVELS:
		menu._screen._select(n + 1)
		menu._screen._scroll_to(n + 1, false)
		if [1, 2, 5, 8, 10, 23, 35, 40].has(n + 1):
			await shot("pass_%d" % (n + 1), menu._screen)
	menu._screen._show_tab(1); await shot("pass_missions", menu._screen)
	scroll_down(menu._screen); await shot("pass_missions_end", menu._screen)
	menu._screen._collect_all(); await shot("pass_reveal", menu._screen._reveal)
	menu._screen._close_reveal(); await shot("pass_collected", menu._screen)
	var suit: Array[Dictionary] = [SP.PASSES[1][39]]
	menu._screen._open_reveal(suit); await shot("pass_suit", menu._screen._reveal)
	menu._screen._close_reveal(); menu._close_screen(); await wait(30)
	menu.cards.open_need_card(menu.pass_page.open); await shot("needcard", menu.cards.need_card); menu.cards.dismiss(); await wait(30)
	menu.pass_page.notice("THE MATCH NEVER BEGAN  ·  ROOM CARD RETURNED"); await shot("cardnotice"); await wait(230)
	menu._open_profile()
	for t in 3:
		menu._screen._select(t)
		await shot("profile%d" % t, menu._screen)
		scroll_down(menu._screen)
		if t > 0: await shot("profile%d_end" % t, menu._screen)
	menu._screen._compare(PR.read_card(PR.card()).merged({"id": "FF-123456", "name": "WIDOWMAKERWWWWWW", "won": 12, "lost": 10, "drawn": 4, "met": 1}, true))
	await shot("compare", menu._screen)
	menu._close_screen(); await wait(30)
	for k in ["hero", "outfit"]:
		menu._open_wardrobe(k); await shot("wardrobe_" + k, menu._screen); menu._close_screen(); await wait(30)
	if menu._friends != null:
		menu._friends.open(); await shot("friends", menu._friends)
		menu._friends._set_filter(2); await shot("friends_rivals", menu._friends)
		menu._friends.close(true); await wait(20)
	menu._open_act_floors(1); await wait(90); await shot("actfloors", menu.get_node_or_null("ActFloors"))
	if menu.has_node("ActFloors"): menu.get_node("ActFloors").close(); await wait(40)
	menu.cards.open_consent(func(): pass); await shot("consent", menu.cards.consent_card); menu.cards._close(menu.cards.consent_card, Callable()); await wait(20)
	var lines: Array[String] = ["Season 1 has opened: fifty new mazes.", "Your Lantern is unlit today."]
	menu.cards.open_welcome(lines, func(): pass); await shot("welcome", menu.cards.welcome_card); menu.cards._close(menu.cards.welcome_card, Callable()); await wait(20)
	menu.cards.show_goal(); await wait(60); await shot("goal"); menu.cards.hide_goal(); await wait(30)
	if menu.cards.has_method("open_name"):
		menu.cards.open_name(func(): pass); await shot("name", menu.cards.name_card); menu.cards.dismiss(); await wait(20)
	menu._open_season_card(); await shot("seasoncard"); 
	print("DONE: %d problems" % total)
	quit(0 if total == 0 else 1)
