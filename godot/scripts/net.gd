class_name Net
extends RefCounted
## VERSUS's link (plans/12): one WebSocket into a room of the relay (server/versus), which passes each binary message to
## the other player. Static, so it outlives the scene changes of a match; whoever shows the room calls poll() every
## frame (the menu, then VersusMatch). What arrives waits in an inbox until drained, so nothing is lost while a floor
## loads; the relay's notices come through it as Versus.PEER_JOINED and the like. Text on the socket is only ever the
## relay's own.
## Seats (plans/18): the relay gives this game a secret token with its seat. When the connection drops, poll() comes back
## with the token (kept in memory only, sent as the first message, never in the address) for up to `back_limit` s. An
## older relay gives none, and a dropped connection ends the room, as it used to.

## The deployed relay (Cloudflare Workers free plan, `npm run deploy` in server/versus; user, 24 Nov 2026: "deploy
## it"): every real game uses it, a release or a debug run from the editor alike, so friends and rooms reach other PCs
## and phones. Tests and scratch `-s` scripts never do (they would put test players in the live directory), nor a debug
## run started with `-- --local-relay` (a web debug page: `?local-relay` in its address): those use the local one
## (`npm run dev` there; wrangler.jsonc's dev port: not wrangler's usual 8787, which another tool on this machine holds).
const SERVER := "wss://fearflip-versus.naikraj116.workers.dev"
const DEV_SERVER := "ws://127.0.0.1:8790"
## A room code: five of these (no 0/O or 1/I, which look alike read out), as the relay checks.
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CODE_LENGTH := 5
## Why the link closed, for the page to say. The relay refuses (server/versus rules.js refusal, user 24 Nov 2026:
## "people can create and join in their game only"): a room someone is in can't be made again (TAKEN: the menu makes
## another code), a room nobody is in can't be joined, and nobody joins a room their own profile is in.
const TAKEN := 4004
const FULL := 4001
const PROBLEMS := {FULL: "THAT ROOM IS FULL", 4002: "THE GAME SENT TOO MUCH", 4003: "THE GAME SENT TOO FAST",
		TAKEN: "THAT CODE IS TAKEN", 4005: "NO ROOM WITH THAT CODE  ·  IT MAY HAVE CLOSED", 4006: "YOU'RE ALREADY IN THAT ROOM",
		4007: "THE HOST CLOSED THE ROOM", 4008: "THE HOST LOST CONNECTION", 4009: "THE ROOM TIMED OUT", 4010: DROPPED,
		4011: "YOUR SEAT WAS TAKEN"}
const DROPPED := "THE CONNECTION DROPPED"
const OUT_OF_REACH := "THE VERSUS SERVER IS OUT OF REACH"
## A room that hasn't opened by now never will (s).
const CONNECT_LIMIT := 10.0
## The relay's {"error": ...} notices, by the close code that follows them.
const REFUSED := {"full": FULL, "taken": TAKEN, "closed": 4005, "self": 4006, "seat": 4010}
## How long a dropped connection tries to come back (s): the relay holds the seat this long in the lobby, less in a match.
const BACK_LOBBY := 20.0
const BACK_MATCH := 10.0
## Between tries, and how long one may take to open and be let in.
const BACK_EVERY := 1.0
const BACK_TRY := 4.0
## The text "ping" goes out this often (the relay answers "pong" in its sleep); after PONG_LIMIT without an answer the
## connection is dead, whatever the system says. A poll this late (a hidden tab, a paused phone) proves nothing.
const PING_TEXT := 10.0
const PONG_LIMIT := 25.0
const POLL_GAP := 2.0
## Asked out of turn (probe), the relay answers this soon or the connection is dead.
const PROBE_LIMIT := 3.0

static var code := ""
static var peer_here := false
## The other player's connection dropped: the relay holds their seat.
static var peer_away := false
## How long coming back may take now (BACK_LOBBY, or BACK_MATCH in a match).
static var back_limit := BACK_LOBBY
## Why the link closed ("" while it's fine).
static var problem := ""
## The relay said the room's code was someone else's room (TAKEN): whoever made it makes another.
static var taken := false
## A debug run asked for the local relay (1) or not (0); -1 until first asked (_local_relay).
static var _asked_local := -1
static var _socket: WebSocketPeer
static var _opened := false
static var _inbox: Array[Array] = []
## Tests read what's sent here, connected or not (null: off).
static var tap: Variant = null
## Tests: the link is up with no socket behind it.
static var stand_in := false
static var _heard_at := 0.0
static var _sent_at := 0.0
static var _joined_at := 0.0
## Your seat's secret and the other player's number (0: unknown, an older relay).
static var _token := ""
static var _peer_n := 0
## Coming back: when trying ends (INF: not coming back), the next try, and whether this one has shown its token.
static var _back_until := INF
static var _retry_at := 0.0
static var _shown := false
static var _pinged_at := -INF
## The last "pong" (INF: none yet, so an older relay is never called dead), and the last poll().
static var _ponged_at := INF
static var _polled_at := 0.0
static var _probe_until := INF


static func server() -> String:
	if _local_relay():
		return DEV_SERVER
	return SERVER if not SERVER.is_empty() else (DEV_SERVER if OS.is_debug_build() else "")


## A debug build on the local relay: under tests or a scratch script, or asked for (--local-relay, ?local-relay).
static func _local_relay() -> bool:
	if not OS.is_debug_build():
		return false
	if not RunState.is_game():
		return true
	if _asked_local < 0:
		var asked := OS.get_cmdline_user_args().has("--local-relay")
		if OS.has_feature("web"):  # JavaScriptBridge hands a JS boolean back as 0/1
			asked = asked or int(JavaScriptBridge.eval("location.search.indexOf('local-relay') >= 0")) == 1
		_asked_local = 1 if asked else 0
	return _asked_local == 1


## The relay's address for plain requests (the player directory: Profile.publish, Profile.search): https:// for its
## wss://, http:// for ws://, "" with no server.
static func http_server() -> String:
	var url := server()
	return "http" + url.substr(2) if url.begins_with("ws") else url


## One request, a GET or `body` POSTed as JSON: its JSON answer (a refusal included), or null when it can't be reached
## or failed. The Long Night's server (Race) and the player directory both go through it.
static func fetch_json(url: String, body: Variant = null) -> Variant:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame  # never mid-setup: a scene's _ready may have asked
	var http := HTTPRequest.new()
	http.timeout = 20.0
	tree.root.add_child(http)
	var result: Array = [HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray()]
	var sent_ok := OK
	if body == null:  # a plain GET: no headers, so the browser needs no CORS preflight for it
		sent_ok = http.request(url)
	else:
		sent_ok = http.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if sent_ok == OK:
		result = await http.request_completed
	http.queue_free()
	if result[0] != HTTPRequest.RESULT_SUCCESS or result[1] >= 500:
		return null
	return JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8())


static func new_code() -> String:
	var letters := ""
	for _i in CODE_LENGTH:
		letters += CODE_CHARS[randi() % CODE_CHARS.length()]
	return letters


## A code as typed (any case, spaces round it), or "" if it can't be one.
static func clean_code(text: String) -> String:
	var typed := text.strip_edges().to_upper()
	if typed.length() != CODE_LENGTH:
		return ""
	for letter in typed:
		if not CODE_CHARS.contains(letter):
			return ""
	return typed


## Into room `room`, leaving any other: one you `making` (CREATE: the relay refuses a code someone is in), else one
## someone made (it refuses a room nobody is in), as your FearFlip ID (it refuses a room your own profile is in).
## False (with `problem` saying why) if it can't even try.
static func join(room: String, making := false) -> bool:
	leave()
	taken = false
	if server().is_empty():
		problem = "VERSUS HAS NO SERVER IN THIS BUILD YET"
		return false
	if not _connect(room, "make" if making else "join"):
		problem = OUT_OF_REACH
		return false
	code = room
	problem = ""
	_heard_at = _now()
	_joined_at = _now()
	return true


static func _connect(room: String, as_what: String) -> bool:
	_socket = WebSocketPeer.new()
	_opened = false
	_shown = false
	_joined_at = _now()
	if _socket.connect_to_url("%s/room/%s?as=%s&id=%s&seats=1" % [server(), room, as_what, Profile.id.uri_encode()]) != OK:
		_socket = null
		return false
	return true


static func leave() -> void:
	if _socket != null:
		_socket.close(1000, "bye")
	_forget()
	code = ""
	_inbox.clear()


## Nothing of the link or the seat stays (the code and the inbox are the caller's to keep).
static func _forget() -> void:
	_socket = null
	_opened = false
	peer_here = false
	peer_away = false
	back_limit = BACK_LOBBY
	_token = ""
	_peer_n = 0
	_back_until = INF
	_pinged_at = -INF
	_ponged_at = INF
	_probe_until = INF


## The other player is quiet: ask the relay whether it's this link that's dead (a relay that has answered before).
static func probe() -> void:
	if connected() and _ponged_at != INF and _probe_until == INF:
		_probe_until = _now() + PROBE_LIMIT
		if _socket != null:
			_socket.send_text("ping")


## The link is up and the seat is yours.
static func connected() -> bool:
	return not reconnecting() and (stand_in or (_socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN))


## The link dropped and is coming back (problem stays "" meanwhile).
static func reconnecting() -> bool:
	return _back_until != INF


## Seconds left to come back (0 when not coming back).
static func back_left() -> float:
	return maxf(_back_until - _now(), 0.0) if reconnecting() else 0.0


## The relay holds this game's seat if its connection drops (an older relay doesn't).
static func seated() -> bool:
	return not _token.is_empty()


## The host tells the relay a match is on (dropped seats wait less, nobody new comes in) or over.
static func tell_match(on: bool) -> void:
	if _socket != null and connected() and seated():
		_socket.send_text(JSON.stringify({"match": on}))


static func send(msg: Array) -> void:
	if tap != null and Versus.valid(msg):
		(tap as Array).append(msg)
	if _socket != null and connected() and Versus.valid(msg):
		_socket.put_packet(Versus.encode(msg))
		_sent_at = _now()


## A PING when nothing else went out for `every` s: the peer knows this game still runs.
static func keep_alive(every := Versus.PING_EVERY) -> void:
	if _now() - _sent_at >= every:
		send([Versus.PING])


## Still opening, past CONNECT_LIMIT.
static func _connect_late(state: WebSocketPeer.State) -> bool:
	return state == WebSocketPeer.STATE_CONNECTING and _now() - _joined_at > CONNECT_LIMIT


## One line for the relay's logs (one a round: the dashboard's numbers).
static func log_line(data: Dictionary) -> void:
	if _socket != null and connected():
		_socket.send_text(JSON.stringify({"log": data}))


## Everything since the last call, oldest first.
static func drain() -> Array[Array]:
	var got := _inbox
	_inbox = []
	return got


## Seconds since the peer last sent anything.
static func silent_for() -> float:
	return _now() - _heard_at


## Every frame while a room is shown: reads the socket into the inbox, and notes it closing (and why).
static func poll() -> void:
	var now := _now()
	if now - _polled_at > POLL_GAP:  # this game stood still: hear the relay again before calling the link dead
		_ponged_at = now if _ponged_at != INF else INF
		_pinged_at = -INF
		_probe_until = INF
	_polled_at = now
	if reconnecting():
		_come_back(now)
	if _socket == null:
		return
	_socket.poll()
	var state := _socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		_opened = true
		if reconnecting() and not _shown:
			_shown = true
			_socket.send_text(JSON.stringify({"seat": _token}))
		if now - _pinged_at >= PING_TEXT and not reconnecting():
			_pinged_at = now
			_socket.send_text("ping")
		if now - _ponged_at > PONG_LIMIT or now > _probe_until:
			_dropped(now)
			return
		while _socket != null and _socket.get_available_packet_count() > 0:
			var packet := _socket.get_packet()
			if _socket.was_string_packet():
				_notice(packet.get_string_from_utf8())
				continue
			if reconnecting():
				continue
			var msg := Versus.decode(packet)
			if not msg.is_empty():
				_heard_at = _now()
				_inbox.append(msg)
	elif _connect_late(state) and not reconnecting():
		_end(OUT_OF_REACH)
	elif state == WebSocketPeer.STATE_CLOSED:
		_closed(_socket.get_close_code(), now)


## The socket closed. The relay's own reasons are final; anything else is a dropped connection, which comes back if the
## relay holds the seat.
static func _closed(why: int, now: float) -> void:
	taken = taken or why == TAKEN
	if reconnecting() and why == FULL:
		_socket = null  # too many at the door at once: try again
		_retry_at = now + BACK_EVERY
	elif not problem.is_empty() or PROBLEMS.has(why):  # a refusal's notice may have said why already
		_end(problem if not problem.is_empty() else PROBLEMS[why])
	elif reconnecting():
		_socket = null  # this try failed: another comes
		_retry_at = now + BACK_EVERY
	elif seated():
		_dropped(now)
	else:
		_end(DROPPED if _opened else OUT_OF_REACH)


## The link is over for good, for `why`. The other player is gone with it.
static func _end(why: String) -> void:
	problem = why
	if peer_here:
		_inbox.append([Versus.PEER_LEFT])
	if _socket != null:
		_socket.close()
	_forget()


## The connection is dead but the seat is held: come back for it.
static func _dropped(now: float) -> void:
	if not seated():
		_end(DROPPED)
		return
	if _socket != null:
		_socket.close()
	_socket = null
	_probe_until = INF
	_back_until = now + back_limit
	_retry_at = now
	_inbox.append([Versus.LINK_LOST])


## One try after another until the relay lets this game back in (_notice) or the time is up.
static func _come_back(now: float) -> void:
	if now > _back_until:
		_end(DROPPED)
	elif _socket == null and now >= _retry_at:
		if not _connect(code, "back"):
			_retry_at = now + BACK_EVERY
	elif _socket != null and now - _joined_at > BACK_TRY:
		_socket.close()
		_socket = null
		_retry_at = now


static func _notice(text: String) -> void:
	if text == "pong":
		_ponged_at = _now()
		_probe_until = INF
		return
	var notice: Variant = JSON.parse_string(text)
	if not notice is Dictionary:
		return
	var number := Profile._whole(notice.get("n"), 0)
	if notice.get("seat") is String and not (notice["seat"] as String).is_empty():
		_token = notice["seat"]
		if reconnecting() and notice.get("back", false) == true:
			_returned(notice.get("peer"))
		return
	# A notice names its seat (an older relay's doesn't): one about a player who already went says nothing about this one.
	var about_them := number == 0 or number == _peer_n
	match notice.get("peer", ""):
		"joined":
			_joined(number, notice.get("away", false) == true)
		"left":
			if about_them and peer_here:
				_left()
		"away":
			if about_them and peer_here:
				peer_away = true
				_inbox.append([Versus.PEER_AWAY])
		"back":
			if about_them and peer_here:
				peer_away = false
				_heard_at = _now()
				_inbox.append([Versus.PEER_BACK])
	var refused: int = REFUSED.get(notice.get("error", ""), 0)
	if refused != 0 and not (reconnecting() and refused == FULL):
		problem = PROBLEMS[refused]
		taken = taken or refused == TAKEN


static func _joined(number: int, away := false) -> void:
	peer_here = true
	peer_away = away
	_peer_n = number
	_heard_at = _now()
	_inbox.append([Versus.PEER_JOINED])


static func _left() -> void:
	peer_here = false
	peer_away = false
	_peer_n = 0
	_inbox.append([Versus.PEER_LEFT])


## Back in your seat. `peer` = who the relay has in the other one now ({n, away}, or null): they may have left, or
## someone new come, while this game heard nothing.
static func _returned(peer: Variant) -> void:
	_back_until = INF
	_ponged_at = INF
	_pinged_at = -INF
	var number := Profile._whole((peer as Dictionary).get("n"), 0) if peer is Dictionary else 0
	if peer_here and number != _peer_n:
		_left()
	if number != 0 and not peer_here:
		_joined(number)
	if number != 0:
		peer_away = (peer as Dictionary).get("away", false) == true
	_heard_at = _now()
	_inbox.append([Versus.LINK_BACK])


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
