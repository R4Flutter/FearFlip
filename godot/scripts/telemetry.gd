class_name Telemetry
extends RefCounted
## Remote analytics (audit 27 Nov 2026, H-01): the playtest log's events (RunState.log_event), batched and sent to the
## free Cloudflare Worker in server/analytics (Workers + D1 free tier: no bill, at its cap a send just fails and waits).
## Opt-in: the dashboard asks once (MenuCards.open_consent), Settings can change it. Until a yes, events wait on this
## device only (so a first session's tutorial still counts once you agree); a no deletes them and keeps nothing more.
## Anonymous: a random install number, never the FearFlip ID, a name or a CrazyGames login.
## Exactly once: every event carries its own number (`q`); a batch is the queue's oldest events, the server answers
## the last number it took, and only then do they leave the queue. A lost answer sends the same head again, which the
## server merges (server/analytics README).
## A crash: if the last session left error lines in its Godot log and didn't quit cleanly, the next launch sends them
## (paths cut) as one "unclean_exit" event.

## The Worker's address ("" until it's deployed: events still queue, nothing is sent).
const SERVER := ""
## `npx wrangler dev` in server/analytics (port 8791), used by debug runs with `-- --local-analytics` and by tests.
const DEV_SERVER := "http://127.0.0.1:8791"
const ROUTE := "/v1/events"
const BATCH := 100
## Past this many waiting events the newest are dropped (a long offline spell never fills the disk).
const MAX_QUEUE := 3000
## Seconds between sends while events are waiting (each send is ~3 of D1's 100k free row writes a day).
const SEND_EVERY := 300.0
const LOG_ERRORS := 20

static var on := RunState.is_game()
static var config_path := "user://telemetry.cfg"
static var queue_path := "user://telemetry_queue.jsonl"
static var server := DEV_SERVER if OS.is_debug_build() and "--local-analytics" in OS.get_cmdline_user_args() else SERVER
## "" not asked yet, "yes", "no".
static var consent := ""
static var install := ""
## The last event number given, and the last the server took.
static var seq := 0
static var took := 0
static var _queued := 0
static var _loaded := false
static var _sending := false
static var _last_send := -INF


## Once per process (RunState.log_event's first line calls it): the install number, minted once; a crash report from the
## last session if it left one.
static func load_state() -> void:
	if _loaded or not on:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	cfg.load(config_path)
	consent = cfg.get_value("telemetry", "consent", "")
	install = cfg.get_value("telemetry", "install", "")
	seq = cfg.get_value("telemetry", "seq", 0)
	took = cfg.get_value("telemetry", "took", 0)
	var was_running: bool = cfg.get_value("telemetry", "running", false)
	_queued = _count_lines()
	var fresh := install.is_empty()
	if fresh:
		install = Crypto.new().generate_random_bytes(16).hex_encode()
	_save(true)
	if fresh:
		record({"e": "install", "t": int(Time.get_unix_time_from_system()), "os": OS.get_name(),
				"v": str(ProjectSettings.get_setting("application/config/version", ""))})
	elif was_running:
		var errors := last_log_errors()
		if not errors.is_empty():
			record({"e": "unclean_exit", "t": int(Time.get_unix_time_from_system()), "errors": errors})


## A clean quit: the next launch sends no crash report.
static func quit_cleanly() -> void:
	if _loaded:
		_save(false)


static func asked() -> bool:
	return not consent.is_empty()


## The player's answer: a yes sends what's waiting; a no deletes it.
static func set_consent(yes: bool) -> void:
	load_state()
	consent = "yes" if yes else "no"
	if not yes:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(queue_path))
		_queued = 0
	_save(true)
	if yes:
		pump(true)


## One event (RunState.log_event's line, with "e", "t", "s"): numbered and kept until sent. Nothing after a no.
static func record(line: Dictionary) -> void:
	if not on:
		return
	load_state()
	if consent == "no" or _queued >= MAX_QUEUE:
		return
	seq += 1
	var event := line.duplicate()
	event["q"] = seq
	var file := FileAccess.open(queue_path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(queue_path, FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_line(JSON.stringify(event))
	file.close()
	_queued += 1
	_save(true)
	if _queued >= BATCH:
		pump()


## Sends the oldest waiting events if there's a yes, a server and SEND_EVERY has passed (`now`: at once).
static func pump(now := false) -> void:
	if not on or consent != "yes" or server.is_empty() or _sending or _queued == 0:
		return
	var clock := Time.get_ticks_msec() / 1000.0
	if not now and clock - _last_send < SEND_EVERY:
		return
	_sending = true
	_last_send = clock
	var events := head(BATCH)
	var reply: Variant = await Net.fetch_json(server + ROUTE, batch(events))
	_sending = false
	if reply is Dictionary and (reply as Dictionary).has("took"):
		accept(int(reply["took"]))


## The body of one send.
static func batch(events: Array) -> Dictionary:
	return {"install": install, "v": str(ProjectSettings.get_setting("application/config/version", "")),
			"os": OS.get_name(), "events": events}


## The `count` oldest waiting events.
static func head(count: int) -> Array:
	var out: Array = []
	var file := FileAccess.open(queue_path, FileAccess.READ)
	if file == null:
		return out
	while out.size() < count and not file.eof_reached():
		var text := file.get_line()
		var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
		if parsed is Dictionary:
			out.append(parsed)
	return out


## The server took every event up to number `last`: they leave the queue.
static func accept(last: int) -> void:
	took = maxi(took, last)
	var keep: PackedStringArray = []
	var file := FileAccess.open(queue_path, FileAccess.READ)
	if file != null:
		while not file.eof_reached():
			var text := file.get_line()
			var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
			if parsed is Dictionary and int((parsed as Dictionary).get("q", 0)) > took:
				keep.append(text)
		file.close()
	var out := FileAccess.open(queue_path, FileAccess.WRITE)
	if out != null:
		for text in keep:
			out.store_line(text)
	_queued = keep.size()
	_save(true)


## Error lines from the last session's Godot log (newest rotated file), paths cut to res:// or "<path>".
static func last_log_errors() -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open("user://logs")
	if dir == null:
		return out
	var files: Array = Array(dir.get_files()).filter(func(f: String) -> bool:
		return f.begins_with("godot") and f.ends_with(".log") and f != "godot.log")
	if files.is_empty():
		return out
	files.sort()
	var text := FileAccess.get_file_as_string("user://logs/" + str(files[-1]))
	var paths := RegEx.create_from_string("[A-Za-z]:[\\\\/][^\\s\"']*|/(home|Users|data|storage)/[^\\s\"']*")
	for line in text.split("\n"):
		if out.size() >= LOG_ERRORS:
			break
		var trimmed := line.strip_edges()
		if trimmed.begins_with("ERROR") or trimmed.begins_with("SCRIPT ERROR") or trimmed.begins_with("at: "):
			out.append(paths.sub(trimmed, "<path>", true).left(300))
	return out


static func _count_lines() -> int:
	var file := FileAccess.open(queue_path, FileAccess.READ)
	if file == null:
		return 0
	var lines := 0
	while not file.eof_reached():
		if not file.get_line().is_empty():
			lines += 1
	return lines


static func _save(running: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("telemetry", "consent", consent)
	cfg.set_value("telemetry", "install", install)
	cfg.set_value("telemetry", "seq", seq)
	cfg.set_value("telemetry", "took", took)
	cfg.set_value("telemetry", "running", running)
	cfg.save(config_path)
