extends McpTestSuite
## plans/18 phases 1 and 2: the friend room. A way out you can find on every page, invites from inside a room, no other
## mode with a room left open behind it, a JOIN button, what the host picks seen by both, and the same room after a match.

const PROFILE := "user://test_profile.cfg"
const SAVE := "user://test_run_state.cfg"
const CODE := "K7QMX"


func suite_name() -> String:
	return "friends_room"


func suite_setup(_ctx: Dictionary) -> void:
	MetaState.profile_path = PROFILE
	RunState.save_path = SAVE
	Settings.settings_path = "user://test_settings.cfg"


func setup() -> void:
	_clear()


func teardown() -> void:
	_clear()
	RunState.mode = "campaign"
	RunState.current_floor = 1
	RunState.run_over = false


func _clear() -> void:
	Net.leave()
	Net.problem = ""
	Net.taken = false
	Versus.host = true
	Versus.hard = false
	Versus.host_first = true
	Versus.peer_in_lobby = false
	Versus.returning = false
	Versus.reset()
	Versus.muted = false
	Versus._said_at = -INF
	Versus._heard_line_at = -INF
	Net.tap = null
	RoomCards.on = false
	RoomCards.owed = false
	RoomCards.paid = ""


func _spawn_menu() -> MainMenu:
	RunState._loaded = true
	MetaState._loaded = true
	RunState.current_floor = 1
	RunState.run_over = false
	MetaState.acts_unlocked = 1
	var menu: MainMenu = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	return menu


## In room CODE, as its host or its guest, with a friend in it or not.
func _enter(menu: MainMenu, as_host := true, friend := false) -> void:
	Versus.host = as_host
	Net.code = CODE
	Net.problem = ""
	if friend:
		Net.peer_here = true
		Net._inbox.append([Versus.HELLO, Versus.PROTOCOL, "AMAN"])
	menu._tick_versus_room()


func _texts(root: Node) -> Array:
	return root.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)


func _chip(menu: MainMenu) -> Button:
	return menu._lobby_bar.get_node("LeaveRoom") as Button


func _esc() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	return event


# --- The way out (B1, B8) ---------------------------------------------------------------------------------------

func test_the_way_out_shows_on_every_page() -> void:
	var menu := _spawn_menu()
	assert_false(_chip(menu).visible, "no room, nothing to cancel")
	_enter(menu)
	menu._process(0.016)
	assert_eq(_chip(menu).text, "CANCEL ROOM")
	for page in menu._pages.size():
		menu._show_page(page, false)
		menu._process(0.016)
		assert_true(_chip(menu).is_visible_in_tree(), "page %d" % page)
	_chip(menu).pressed.emit()
	assert_true(Net.code.is_empty(), "alone, it closes at once")
	menu._process(0.016)
	assert_false(_chip(menu).visible)
	assert_true((menu._lobby_bar.get_node("Wardrobe") as Control).visible, "WARDROBE is back")


func test_a_guest_leaves_and_a_host_cancels() -> void:
	var menu := _spawn_menu()
	_enter(menu, false, true)
	menu._process(0.016)
	assert_eq(_chip(menu).text, "LEAVE ROOM")


func test_esc_leaves_a_room_and_asks_first_with_a_friend_in() -> void:
	var menu := _spawn_menu()
	_enter(menu)
	menu._unhandled_input(_esc())
	assert_true(Net.code.is_empty(), "alone: out at once")
	_enter(menu, true, true)
	menu._unhandled_input(_esc())
	assert_eq(Net.code, CODE, "a friend is in: asked first")
	assert_true(menu.cards.leave_up())
	menu._unhandled_input(_esc())
	assert_eq(Net.code, CODE, "Esc on the question keeps the room")
	assert_false(menu.cards.leave_up())
	menu.versus_page.ask_leave()
	(menu.cards.leave_card.find_child("LeaveYes", true, false) as Button).pressed.emit()
	assert_true(Net.code.is_empty())
	assert_false(menu._friend_in)


func test_androids_back_leaves_the_room_before_the_game() -> void:
	var menu := _spawn_menu()
	_enter(menu)
	menu._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_true(Net.code.is_empty(), "Back left the room (it used to quit the game)")


func test_the_question_goes_when_the_room_does() -> void:
	var menu := _spawn_menu()
	_enter(menu, false, true)
	menu.versus_page.ask_leave()
	assert_true(menu.cards.leave_up())
	Net.problem = "THE CONNECTION DROPPED"
	menu._tick_versus_room()
	assert_false(menu.cards.leave_up(), "nothing left to leave")


# --- Friends from inside a room (B2) ----------------------------------------------------------------------------

func test_the_friends_button_stays_in_a_room() -> void:
	var menu := _spawn_menu()
	_enter(menu)
	menu._process(0.016)
	assert_true(menu._friends_button.is_visible_in_tree())
	assert_false((menu._lobby_bar.get_node("Wardrobe") as Control).visible, "its place holds the way out")


# --- No other mode with a room open behind it (B3) --------------------------------------------------------------

func test_every_other_mode_asks_about_the_room_first() -> void:
	var menu := _spawn_menu()
	var starts := {"play": menu._play_now, "act": menu._pick_act.bind(1), "tutorial": menu._play_tutorial,
			"daily": menu.hub._play_daily.bind(false), "race": menu.hub._play_race, "hunt": menu.hunt_page._play.bind(-1)}
	for id: String in starts:
		_enter(menu)
		(starts[id] as Callable).call()
		assert_false(menu._leaving, "%s: nothing starts" % id)
		assert_true(menu.cards.leave_up(), "%s: asked first" % id)
		assert_eq(Net.code, CODE, id)
		assert_eq(RunState.mode, "campaign", "%s: the run in progress isn't touched" % id)
		menu.cards.dismiss()
		menu._leave_room()


func test_a_yes_closes_the_room_and_then_starts() -> void:
	var menu := _spawn_menu()
	var started := []
	_enter(menu, true, true)
	assert_true(menu.versus_page.guards(func() -> void: started.append(Net.code)))
	assert_true(started.is_empty())
	(menu.cards.leave_card.find_child("LeaveYes", true, false) as Button).pressed.emit()
	assert_eq(started, [""], "out of the room before the mode starts")
	assert_false(menu.versus_page.guards(func() -> void: pass), "no room: straight in")


# --- Joining (B10, B11, B12) ------------------------------------------------------------------------------------

func test_a_typed_code_joins_from_its_button_or_the_big_one() -> void:
	var menu := _spawn_menu()
	var page := menu.versus_page
	var words := menu._versus_play.find_children("*", "Label", true, false)
	assert_true(page._join_button.disabled, "nothing typed")
	page._versus_code.text = "abcde"
	page._versus_code.text_changed.emit("abcde")
	assert_false(page._join_button.disabled)
	assert_eq((words[0] as Label).text, "JOIN", "the big button joins too: it made a new room")
	var asked := page._big_action()
	assert_eq(asked, "join")
	page._versus_code.text = ""
	page._versus_code.text_changed.emit("")
	assert_eq(page._big_action(), "create")


func test_a_failed_join_leaves_the_mode_yours_to_pick() -> void:
	var menu := _spawn_menu()
	_enter(menu, false)
	Net.problem = Net.PROBLEMS[4005]
	menu._tick_versus_room()
	assert_true(Net.code.is_empty(), "that room isn't yours")
	assert_true(_texts(menu._versus_room).has(Net.PROBLEMS[4005]), "it says why")
	menu.versus_page._switch_mode()
	assert_true(Versus.hard, "EASY / HARD answers again")


func test_connecting_gives_up_after_a_while() -> void:
	Net._socket = WebSocketPeer.new()
	Net.code = CODE
	Net._joined_at = Net._now() - Net.CONNECT_LIMIT - 0.1
	assert_true(Net._connect_late(WebSocketPeer.STATE_CONNECTING))
	assert_false(Net._connect_late(WebSocketPeer.STATE_OPEN))
	Net._joined_at = Net._now()
	assert_false(Net._connect_late(WebSocketPeer.STATE_CONNECTING), "not yet")
	var menu := _spawn_menu()
	Net.problem = Net.OUT_OF_REACH
	Net.code = CODE
	menu._tick_versus_room()
	assert_eq((menu._versus_play.find_children("*", "Label", true, false)[0] as Label).text, "TRY AGAIN")


func test_a_friend_who_stops_answering_cannot_be_dealt_a_match() -> void:
	var menu := _spawn_menu()
	_enter(menu, true, true)
	Net._heard_at = Net._now()
	assert_true(menu.versus_page._friend_ready())
	Net._heard_at = Net._now() - Versus.LOBBY_SILENT - 0.5
	assert_false(menu.versus_page._friend_ready(), "quiet too long")
	menu._paint_versus()
	assert_true(_texts(menu._versus_room).has("AMAN ISN'T ANSWERING"), str(_texts(menu._versus_room)))


# --- What the host picks (B13, the first Devil) -----------------------------------------------------------------

func test_the_host_picks_until_play_and_the_guest_sees_it() -> void:
	var menu := _spawn_menu()
	_enter(menu, true, true)
	menu.versus_page._switch_mode()
	assert_true(Versus.hard, "still the host's to change with a friend in")
	menu.versus_page._switch_first()
	assert_false(Versus.host_first, "the host is the Devil first")
	assert_false(Versus.i_run())
	Versus.round_number = 2
	assert_true(Versus.i_run(), "the roles swap")
	Versus.round_number = 1
	menu._leave_room()
	Versus.hard = false
	Versus.host_first = true
	_enter(menu, false, true)
	menu.versus_page._switch_mode()
	menu.versus_page._switch_first()
	assert_true(not Versus.hard and Versus.host_first, "never the guest's")
	Net._inbox.append([Versus.ROOM, 1, 0, 0, 0])
	menu._tick_versus_room()
	assert_true(Versus.hard and not Versus.host_first, "the host's picks")
	assert_true(_texts(menu.versus_page._versus_mode).has("HARD"), "and the guest sees them")
	assert_true(Versus.i_run(), "the host is the Devil first, so the guest runs")


func test_a_host_takes_nobodys_picks() -> void:
	var menu := _spawn_menu()
	_enter(menu, true, true)
	Net._inbox.append([Versus.ROOM, 1, 0, 9, 9])
	menu._tick_versus_room()
	assert_true(not Versus.hard and Versus.host_first)
	assert_eq(Versus.wins, [0, 0], "nor their score")


func test_start_carries_who_runs_first() -> void:
	Versus.match_seed = 77
	Versus.host_first = false
	var msg := Versus.deal(0.0)
	assert_eq(msg, [Versus.START, 77, 0, 1, 0.0, 0])
	assert_true(Versus.valid(msg))
	Versus.host_first = true
	Versus.host = false
	Versus.take_start(msg)
	assert_false(Versus.host_first)
	assert_true(Versus.i_run(), "the guest runs round 1")


# --- Plates (B17) -----------------------------------------------------------------------------------------------

func test_the_plates_say_who_is_who() -> void:
	var menu := _spawn_menu()
	_enter(menu, true)
	assert_true(_texts(menu._plates).has("INVITE A FRIEND"), str(_texts(menu._plates)))
	assert_false(_texts(menu._plates.get_node("Plate1")).has("DEVIL"), "no tag over the words")
	menu._leave_room()
	_enter(menu, true, true)
	assert_true(str(_texts(menu._plates.get_node("Plate0"))).contains("RUNNER"), str(_texts(menu._plates.get_node("Plate0"))))
	menu.versus_page._switch_first()
	assert_true(str(_texts(menu._plates.get_node("Plate0"))).contains("DEVIL"), str(_texts(menu._plates.get_node("Plate0"))))


# --- After a match (B14), and a guest never becomes the host (B6) -----------------------------------------------

func test_the_room_outlives_the_match() -> void:
	RoomCards.on = true
	RoomCards.held = 2
	assert_true(RoomCards.spend(CODE))
	RoomCards.began("")
	Net.code = CODE
	Net.peer_here = true
	Versus.host = true
	Versus.peer_name = "AMAN"
	Versus.returning = true
	RunState.mode = "versus"
	var menu := _spawn_menu()
	assert_eq(Net.code, CODE, "the same room")
	assert_eq(RoomCards.paid, CODE, "already paid for")
	assert_eq(RoomCards.held, 1)
	assert_false(Versus.returning, "once")
	assert_true(menu._friend_in, "your friend is still in it")
	assert_false(menu.versus_page._friend_ready(), "but still on the results")
	Net._heard_at = Net._now()
	Net._inbox.append([Versus.HELLO, Versus.PROTOCOL, "AMAN"])
	menu._tick_versus_room()
	assert_true(menu.versus_page._friend_ready(), "back too: PLAY")


func test_a_visit_without_a_room_leaves_the_link() -> void:
	Net.code = CODE
	_spawn_menu()
	assert_true(Net.code.is_empty())


func test_a_guest_never_becomes_the_host() -> void:
	var menu := _spawn_menu()
	_enter(menu, false, true)
	Net.peer_here = false
	Net._inbox.append([Versus.PEER_LEFT])
	menu._tick_versus_room()
	assert_false(Versus.host)
	assert_false(menu._friend_in)
	assert_eq(Net.code, CODE, "an older relay says no more: the guest waits a little for the host")
	menu.versus_page._host_gone_at -= MenuVersus.HOST_GONE_LIMIT + 1.0
	menu._tick_versus_room()
	assert_true(Net.code.is_empty(), "then leaves")
	assert_eq(Net.problem, MenuVersus.HOST_LEFT)


# --- Seats (phase 2: B4, B5, B6, B9) -----------------------------------------------------------------------------

## A seated link, as the relay's first notices make it.
func _seat(friend := 2) -> void:
	Net.code = CODE
	Net._socket = WebSocketPeer.new()
	Net._opened = true
	Net._notice('{"seat":"%s","n":1}' % "ab".repeat(16))
	if friend > 0:
		Net._notice('{"peer":"joined","n":%d}' % friend)


func _drained() -> Array:
	return Net.drain().map(func(msg: Array) -> int: return msg[0])


func test_a_late_left_is_never_about_the_next_player() -> void:
	_seat(2)
	Net._notice('{"peer":"left","n":2}')
	Net._notice('{"peer":"joined","n":3}')
	_drained()
	for _i in 4:
		Net._notice('{"peer":"left","n":2}')
	Net._notice('{"peer":"away","n":2}')
	assert_true(Net.peer_here and not Net.peer_away, "the new friend stays")
	assert_eq(_drained(), [])
	Net._notice('{"peer":"left","n":3}')
	Net._notice('{"peer":"left","n":3}')
	assert_eq(_drained(), [Versus.PEER_LEFT], "theirs, once")
	Net._notice('{"peer":"joined"}')
	Net._notice('{"peer":"left"}')
	assert_eq(_drained(), [Versus.PEER_JOINED, Versus.PEER_LEFT], "an older relay's notices have no number")


func test_a_dropped_link_comes_back_for_its_seat() -> void:
	_seat()
	_drained()
	Net._closed(1006, Net._now())
	assert_true(Net.reconnecting(), "the seat is held")
	assert_true(Net.problem.is_empty() and not Net.connected() and Net.code == CODE, "still your room")
	assert_eq(_drained(), [Versus.LINK_LOST])
	Net._closed(-1, Net._now())
	assert_true(Net.reconnecting(), "a try that failed isn't the end")
	assert_eq(_drained(), [], "lost once")
	Net._notice('{"seat":"%s","n":1,"back":true,"peer":{"n":2,"away":true}}' % "ab".repeat(16))
	assert_false(Net.reconnecting())
	assert_true(Net.peer_here and Net.peer_away, "and your friend dropped meanwhile")
	assert_eq(_drained(), [Versus.LINK_BACK])
	Net._notice('{"peer":"back","n":2}')
	assert_false(Net.peer_away)
	assert_eq(_drained(), [Versus.PEER_BACK])


func test_coming_back_finds_who_is_there_now() -> void:
	_seat(2)
	_drained()
	Net._closed(1006, Net._now())
	Net._notice('{"seat":"%s","n":1,"back":true,"peer":null}' % "ab".repeat(16))
	assert_eq(_drained(), [Versus.LINK_LOST, Versus.PEER_LEFT, Versus.LINK_BACK], "your friend left")
	assert_false(Net.peer_here)
	Net._closed(1006, Net._now())
	Net._notice('{"seat":"%s","n":1,"back":true,"peer":{"n":5,"away":false}}' % "ab".repeat(16))
	assert_eq(_drained(), [Versus.LINK_LOST, Versus.PEER_JOINED, Versus.LINK_BACK], "someone new came")
	Net._closed(1006, Net._now())
	Net._notice('{"seat":"%s","n":1,"back":true,"peer":{"n":6,"away":false}}' % "ab".repeat(16))
	assert_eq(_drained(), [Versus.LINK_LOST, Versus.PEER_LEFT, Versus.PEER_JOINED, Versus.LINK_BACK], "another one")


func test_coming_back_ends() -> void:
	_seat()
	_drained()
	Net._closed(1006, Net._now())
	Net._come_back(Net._now() + Net.BACK_LOBBY + 1.0)
	assert_false(Net.reconnecting())
	assert_eq(Net.problem, Net.DROPPED)
	assert_eq(_drained(), [Versus.LINK_LOST, Versus.PEER_LEFT])
	for why: int in [4007, 4008, 4009, 4010, 4011]:
		Net.problem = ""
		_seat()
		Net._closed(why, Net._now())
		assert_eq(Net.problem, Net.PROBLEMS[why], "the relay's own reasons are final")
		assert_false(Net.reconnecting() or Net.seated())
	Net.problem = ""
	Net.code = CODE
	Net._socket = WebSocketPeer.new()
	Net._opened = true
	Net._closed(1006, Net._now())
	assert_eq(Net.problem, Net.DROPPED, "an older relay holds no seat")


func test_a_silent_relay_is_a_dead_link_but_a_sleeping_game_is_not() -> void:
	_seat()
	assert_eq(Net._ponged_at, INF, "an older relay never says pong: never called dead")
	Net._notice("pong")
	assert_true(Net._ponged_at != INF)
	Net._ponged_at = Net._now() - Net.PONG_LIMIT - 5.0
	Net._polled_at = Net._now() - 60.0  # the tab was hidden for a minute
	Net._socket = null
	Net.poll()
	assert_true(Net._now() - Net._ponged_at < 1.0, "hear it again before giving up on it")


func test_the_lobby_says_who_is_coming_back() -> void:
	var menu := _spawn_menu()
	_enter(menu, true, true)
	Net._heard_at = Net._now()
	Net.peer_away = true
	assert_false(menu.versus_page._friend_ready(), "no match for someone who is away")
	menu._paint_versus()
	assert_true(_texts(menu._versus_room).has("AMAN IS RECONNECTING"), str(_texts(menu._versus_room)))
	Net.peer_away = false
	Net._token = "ab".repeat(16)
	Net._dropped(Net._now())
	menu._tick_versus_room()
	assert_true(menu._in_room(), "still in the room")
	assert_true(menu._friend_in)
	assert_true(str(_texts(menu._versus_room)).contains("RECONNECTING"), str(_texts(menu._versus_room)))
	assert_false(menu.versus_page._friend_ready())
	assert_true(_chip(menu).visible, "and you can still leave")


func test_a_host_keeps_the_room_when_the_guest_leaves_a_match() -> void:
	var main := _spawn_versus(true)
	_seat()
	assert_true(main.versus.runner)
	main.versus._peer_left(true)
	assert_eq(Net.code, CODE, "the room stays")
	assert_true(main.versus._page != null and main.versus._page.find_child("BackToRoom", true, false) != null, "and so does the way back to it")
	var other := _spawn_versus(true)
	_seat()
	other.versus._peer_left()
	assert_true(Net.code.is_empty(), "gone quiet with no word from the relay: the link closes")


# --- More reasons to play again (phase 4) -----------------------------------------------------------------------

func _round_of(host_ran: bool, result: int, seconds: float, more := {}) -> Dictionary:
	return {"host_ran": host_ran, "result": result, "seconds": seconds, "disputed": false}.merged(more, true)


func test_the_running_score_counts_each_match_once() -> void:
	Versus.results.assign([_round_of(true, Versus.Result.ESCAPED, 90.0)])
	Versus.count_match()
	assert_eq(Versus.wins, [0, 0], "one round is no match")
	Versus.results.append(_round_of(false, Versus.Result.CAUGHT, 50.0))
	Versus.count_match()
	Versus.count_match()
	assert_eq(Versus.wins, [1, 0], "the host's, once")
	Versus.new_match()
	Versus.results.assign([_round_of(true, Versus.Result.CAUGHT, 20.0), _round_of(false, Versus.Result.CAUGHT, 50.0)])
	Versus.count_match()
	assert_eq(Versus.wins, [1, 1])
	Versus.new_match()
	Versus.results.assign([_round_of(true, Versus.Result.CAUGHT, 50.0), _round_of(false, Versus.Result.CAUGHT, 50.0)])
	Versus.count_match()
	assert_eq(Versus.wins, [1, 1], "a draw is nobody's")
	Versus.new_match()
	Versus.results.assign([_round_of(true, Versus.Result.CAUGHT, 50.0, {"disputed": true}), _round_of(false, Versus.Result.CAUGHT, 60.0)])
	Versus.count_match()
	assert_eq(Versus.wins, [1, 1], "nor a disputed one")
	Versus.host = true
	assert_eq(Versus.score_line("RAJ", "AMAN"), "RAJ 1  ·  1 AMAN")
	Versus.wins.assign([2, 0])
	Versus.host = false
	assert_eq(Versus.score_line("AMAN", "RAJ"), "AMAN 0  ·  2 RAJ", "your own first")
	Versus.reset()
	assert_eq(Versus.wins, [0, 0], "another friend starts again")


func test_the_hosts_score_is_the_score() -> void:
	Versus.host = false
	Versus.wins.assign([1, 1])
	Versus.take_room([Versus.ROOM, 0, 1, 2, 1])
	assert_eq(Versus.wins, [2, 1])
	Versus.take_room([Versus.ROOM, 0, 1, -5, 1])
	assert_eq(Versus.wins, [0, 1], "never below nothing")


func test_the_score_shows_in_the_room_once_there_is_one() -> void:
	var menu := _spawn_menu()
	_enter(menu, true, true)
	assert_false(str(_texts(menu._versus_room)).contains("AMAN 0"), "nothing to show yet")
	Versus.wins.assign([2, 1])
	menu._paint_versus()
	assert_true(str(_texts(menu._versus_room)).contains("2  ·  1 AMAN"), str(_texts(menu._versus_room)))
	Net.peer_here = false
	Net._inbox.append([Versus.PEER_LEFT])
	menu._tick_versus_room()
	assert_eq(Versus.wins, [0, 0], "it was with them")


func test_quick_lines_are_four_numbers_one_every_three_seconds() -> void:
	assert_eq(Versus.LINES.size(), 4)
	assert_true(Versus.say(0, 100.0))
	assert_false(Versus.say(1, 100.0 + Versus.LINE_EVERY - 0.1), "too soon")
	assert_true(Versus.say(1, 100.0 + Versus.LINE_EVERY))
	assert_false(Versus.say(4, 200.0) or Versus.say(-1, 200.0), "no such line")
	assert_eq(Versus.hear(2, 100.0), Versus.LINES[2])
	assert_eq(Versus.hear(2, 101.0), "", "a game that sends faster is heard no faster")
	assert_eq(Versus.hear(7, 300.0), "", "nothing but the four")
	assert_eq(Versus.hear(-1, 300.0), "")
	Versus.muted = true
	assert_eq(Versus.hear(1, 400.0), "", "muted")
	assert_true(Versus.valid([Versus.LINE, 2]))


func test_lines_are_said_and_heard_in_the_room() -> void:
	var menu := _spawn_menu()
	_enter(menu, true, true)
	var talk := menu._lobby_bar.get_node("Talk") as Button
	menu._process(0.016)
	assert_true(talk.visible, "a friend to talk to")
	Net.tap = []
	talk.pressed.emit()
	assert_true(menu.cards.talk_up())
	(menu.cards.talk_card.find_child("Line2", true, false) as Button).pressed.emit()
	assert_eq(Net.tap, [[Versus.LINE, 2]])
	assert_false(menu.cards.talk_up(), "said, and shut")
	Net._inbox.append([Versus.LINE, 1])
	menu._tick_versus_room()
	assert_true(_texts(menu._plates).has(Versus.LINES[1]), str(_texts(menu._plates)))
	talk.pressed.emit()
	(menu.cards.talk_card.find_child("Mute", true, false) as Button).pressed.emit()
	assert_true(Versus.muted)
	menu._leave_room()
	menu._process(0.016)
	assert_false(talk.visible, "nobody to talk to")


func test_lines_only_cross_out_of_play() -> void:
	var main := _spawn_versus(true)
	main.versus._take([Versus.READY, 1])
	main.versus._take([Versus.LINE, 1])
	assert_eq(main.versus._heard_line, "", "never in a round: it would say where you are")
	assert_false(main.versus.say(1))
	main.elapsed = 30.0
	main._lose_game("devil")
	main.versus._show_round()
	main.versus._take([Versus.LINE, 1])
	assert_eq(main.versus._heard_line, Versus.LINES[1])
	Net.tap = []
	assert_true(main.versus.say(3))
	assert_eq(Net.tap, [[Versus.LINE, 3]])
	assert_true(main.versus._page.find_child("Line0", true, false) != null, "the four are on the page")


func test_the_round_report_is_the_same_on_both_sides() -> void:
	var Attacks = load("res://scripts/versus_attacks.gd")
	var stats := {"sent": 3, "hits": 1, "dodges": 2, "perfects": 2, "pounces": 1}
	assert_eq(Attacks.report(stats), "3 agents  ·  1 pounce  ·  1 hit  ·  2 dodged  ·  2 perfect")
	assert_eq(Attacks.report({"sent": 1, "hits": 2, "dodges": 0, "perfects": 0, "pounces": 0}), "1 agent  ·  2 hits")
	assert_eq(Attacks.report({"sent": 0, "hits": 0, "dodges": 0, "perfects": 0, "pounces": 0}), "", "no attacks, no report")
	assert_eq(Attacks.title(true, stats), "PERFECT NERVES")
	assert_eq(Attacks.title(true, stats.merged({"perfects": 1}, true)), "BY A CLAW")
	assert_eq(Attacks.title(true, {"sent": 2, "hits": 0, "dodges": 2, "perfects": 0, "pounces": 0}), "UNTOUCHED")
	assert_eq(Attacks.title(false, {"sent": 6, "hits": 1, "dodges": 5, "perfects": 0, "pounces": 0}), "THE HORDE")
	assert_eq(Attacks.title(false, {"sent": 1, "hits": 0, "dodges": 0, "perfects": 0, "pounces": 0}), "")
	var main := _spawn_versus(false)
	main.versus._take([Versus.GO, 1])
	main.versus._event(Versus.Event.WAKE, 0.0, 0.0)
	var told: Array = [[1, 1, 2, 1], [1, 1, 6, 1], [1, -1, 10, 1], [2, 0, 4, 1], [2, 0, 8, 1], [2, 0, 8, 1], [2, -1, 10, 1]]
	for word: Array in told:  # id, kind, state, sent: an agent that hit, a pounce dodged perfectly (said twice)
		main.versus._take([Versus.ATTACK, 1, word[0], word[1], word[2], 1, word[3], 1, -1, 0, 0.0, 0.0])
	assert_eq(main.versus.stats(), {"sent": 1, "hits": 1, "dodges": 1, "perfects": 1, "pounces": 1})


func test_a_match_is_scored_as_its_page_shows() -> void:
	MetaState.stats = {}
	var main := _spawn_versus(true)
	Versus.round_number = 2
	Versus.results.assign([_round_of(true, Versus.Result.CAUGHT, 20.0)])
	main.versus.started = true
	main.game_state = "playing"
	main.versus.runner = false
	Versus.results.append(_round_of(false, Versus.Result.CAUGHT, 10.0))
	main.versus.over = true
	main.versus._show_round()
	assert_eq(Versus.wins, [1, 0])
	assert_true(str(_texts(main.versus._page)).contains(" 1  ·  0 "), str(_texts(main.versus._page)))


# --- A match you can leave (B7), and a Devil who quit (B16) -----------------------------------------------------

func test_esc_leaves_a_match_that_has_not_started() -> void:
	for intro: float in [0.0, GrabScene.LENGTH]:
		var main := _spawn_versus(true, intro)
		assert_eq(main.game_state, "waiting")
		var leave := main.versus.find_child("LeaveWaiting", true, false) as Button
		assert_true(leave != null and leave.is_visible_in_tree(), "a button to leave by")
		assert_true(main.versus.leaves_on(_esc()), "and Esc")
		main.versus._take([Versus.READY, 1])
		if intro > 0.0:
			assert_true(main.versus.leaves_on(_esc()), "in the opening scene too")
			main.versus._start()
		assert_false(main.versus.leaves_on(_esc()), "in the round, Esc opens its menu")
		assert_false(is_instance_valid(leave) and not leave.is_queued_for_deletion() and leave.is_visible_in_tree(), "the button is gone")


func test_beating_the_ai_after_your_devil_quit_pays_nothing() -> void:
	MetaState.stats = {}
	var main := _spawn_versus(true)
	main.versus._take([Versus.READY, 1])
	main.versus._take([Versus.PEER_LEFT])
	assert_false(main.versus.remote_devil, "the AI hunts you now")
	main.versus.round_over(Versus.Result.ESCAPED)
	assert_eq(MetaState.stat("vs_rounds"), 0)
	assert_eq(MetaState.stat("vs_escapes"), 0, "no win")
	assert_true(Versus.results[-1]["unscored"])
	assert_eq(Versus.winner(Versus.results + Versus.results), "", "nor a match")


func _spawn_versus(as_runner: bool, intro := 0.0) -> Node3D:
	Versus.reset()
	Versus.host = as_runner
	Versus.intro_time = intro
	RunState.start_versus(42)
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.fixed_seed = 42
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	track(main)
	return main
