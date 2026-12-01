class_name Net
extends RefCounted
## VERSUS's link (plans/12): one WebSocket into a room of the relay (server/versus), which passes each binary message to
## the other player. Static, so it outlives the scene changes of a match; whoever shows the room calls poll() every
## frame (the menu, then VersusMatch). What arrives waits in an inbox until drained, so nothing is lost while a floor
## loads; the relay's notices come through it as Versus.PEER_JOINED / PEER_LEFT. Text on the socket is only ever the
## relay's own.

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
const PROBLEMS := {4001: "THAT ROOM IS FULL", 4002: "THE GAME SENT TOO MUCH", 4003: "THE GAME SENT TOO FAST",
		TAKEN: "THAT CODE IS TAKEN", 4005: "NO ROOM WITH THAT CODE  ·  IT MAY HAVE CLOSED", 4006: "THAT'S YOUR OWN ROOM"}
const OUT_OF_REACH := "THE VERSUS SERVER IS OUT OF REACH"
## A room that hasn't opened by now never will (s).
const CONNECT_LIMIT := 10.0
## The relay's {"error": ...} notices, by the close code that follows them.
const REFUSED := {"full": 4001, "taken": TAKEN, "closed": 4005, "self": 4006}

static var code := ""
static var peer_here := false
## Why the link closed ("" while it's fine).
static var problem := ""
## The relay said the room's code was someone else's room (TAKEN): whoever made it makes another.
static var taken := false
## A debug run asked for the local relay (1) or not (0); -1 until first asked (_local_relay).
static var _asked_local := -1
static var _socket: WebSocketPeer
static var _opened := false
static var _inbox: Array[Array] = []
static var _heard_at := 0.0
static var _sent_at := 0.0
static var _joined_at := 0.0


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
	_socket = WebSocketPeer.new()
	var url := "%s/room/%s?as=%s&id=%s" % [server(), room, "make" if making else "join", Profile.id.uri_encode()]
	if _socket.connect_to_url(url) != OK:
		_socket = null
		problem = OUT_OF_REACH
		return false
	code = room
	problem = ""
	_heard_at = _now()
	_joined_at = _now()
	return true


static func leave() -> void:
	if _socket != null:
		_socket.close(1000, "bye")
	_socket = null
	_opened = false
	code = ""
	peer_here = false
	_inbox.clear()


static func connected() -> bool:
	return _socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN


static func send(msg: Array) -> void:
	if connected() and Versus.valid(msg):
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
	if connected():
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
	if _socket == null:
		return
	_socket.poll()
	var state := _socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		_opened = true
		while _socket.get_available_packet_count() > 0:
			var packet := _socket.get_packet()
			if _socket.was_string_packet():
				_notice(packet.get_string_from_utf8())
				continue
			var msg := Versus.decode(packet)
			if not msg.is_empty():
				_heard_at = _now()
				_inbox.append(msg)
	elif _connect_late(state):
		_socket.close()
		_socket = null
		problem = OUT_OF_REACH
	elif state == WebSocketPeer.STATE_CLOSED:
		var why := _socket.get_close_code()
		taken = taken or why == TAKEN
		if problem.is_empty():  # else a refusal's notice already said why
			problem = PROBLEMS.get(why, "THE CONNECTION DROPPED" if _opened else OUT_OF_REACH)
		if peer_here:
			_inbox.append([Versus.PEER_LEFT])
		peer_here = false
		_socket = null
		_opened = false


static func _notice(text: String) -> void:
	var notice: Variant = JSON.parse_string(text)
	if not notice is Dictionary:
		return
	match notice.get("peer", ""):
		"joined":
			peer_here = true
			_heard_at = _now()
			_inbox.append([Versus.PEER_JOINED])
		"left":
			peer_here = false
			_inbox.append([Versus.PEER_LEFT])
	var refused: int = REFUSED.get(notice.get("error", ""), 0)
	if refused != 0:
		problem = PROBLEMS[refused]
		taken = taken or refused == TAKEN


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
