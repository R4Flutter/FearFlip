class_name Retention
extends RefCounted
## The session hooks (audit 27 Nov 2026, retention R-01/R-04 and UI U-01/U-02), as rules the dashboard reads:
## - what the dashboard reveals, by milestone (shows): a new player meets PLAY, the Daily, Settings and their card
##   first; the season plate and card after the first floor. The column's rows and the mode tabs always show (user,
##   29 Nov and 1 Dec 2026). "modes" (after Act I's Gate, or a Long Night or VERSUS played) only picks the weekly
##   missions. Once open, each stays open (every rule reads a counter that never falls).
## - the goal card shown on coming back from a floor (goal_lines): the next Gate, the Daily, the week. Never a timer
##   that punishes absence.
## - the welcome-back card after WELCOME_AFTER days away (welcome_lines): at most 3 lines.
## - the next three challenges for the profile (next_challenges).
## Pure rules plus two saved fields; the cards themselves are MenuCards.

## Days away before the welcome-back card.
const WELCOME_AFTER := 7
## Floors cleared before the Mirror shows.
const HUB_AFTER_FLOORS := 3

## Off under the test runner (every old dashboard test sees the whole dashboard) unless a test turns it on.
static var gating := RunState.is_game()
## The last UTC day the dashboard was seen ("" = never), saved in profile.cfg.
static var last_seen := ""
## A real floor was played since the dashboard last showed (memory only): the goal card is due.
static var floor_played := false


## True once `feature` is open: "season", "altar", "hub" (Mirror) or "modes" (weekly missions in the Long Night and
## VERSUS; the tabs themselves always show).
static func shows(feature: String) -> bool:
	if not gating:
		return true
	match feature:
		"season":
			return MetaState.stat("floors") >= 1
		"altar":
			var next := MetaState.next_unlock()
			return not MetaState.unlocked.is_empty() or MetaState.stat("floors") >= HUB_AFTER_FLOORS \
					or (not next.is_empty() and MetaState.can_buy(next))
		"hub":
			return MetaState.stat("floors") >= HUB_AFTER_FLOORS
		"modes":
			return MetaState.stat("clears_act_1") > 0 or MetaState.acts_unlocked > 1 or MetaState.stat("vs_matches") > 0 \
					or MetaState.stat("vs_runs") + MetaState.stat("vs_hunts") > 0 or Race.best > 0.0
	return true


static func days_between(from: String, to: String) -> int:
	if from.is_empty() or to.is_empty():
		return 0
	return Daily.day_index(to) - Daily.day_index(from)


## A player who has played before and stayed away WELCOME_AFTER days or more.
static func welcome_due(today: String) -> bool:
	return MetaState.stat("floors") > 0 and days_between(last_seen, today) >= WELCOME_AFTER


## The dashboard was seen today.
static func touch(today: String) -> void:
	if last_seen != today:
		var away := days_between(last_seen, today)
		last_seen = today
		if away > 0:
			RunState.log_event("return", {"away": away})
		MetaState.save()


## The goal you'd pick up next, in words: the next Gate's distance, or the Abyss.
static func next_goal() -> String:
	var act := RunState.act() if RunState.has_progress() else MetaState.play_act()
	if act <= 0:
		return "NEW ACTS ARE ON THE WAY"
	if act == StageRule.ABYSS_ACT:
		return "THE ABYSS  ·  YOUR DEEPEST IS %d" % MetaState.abyss_best
	var at := RunState.current_floor if RunState.has_progress() else StageRule.act_start(act)
	var left := StageRule.floors_to_gate(at)  # the floor you're on and the Gate both count
	return "ACT %s'S GATE IS %d FLOOR%s AWAY" % [_roman(act), left, "" if left == 1 else "S"]


## The goal card (R-01): [title, words] rows, at most 3. Shown on the dashboard after a floor: what's next, what opens
## tomorrow, what's left this week.
static func goal_lines(now_unix: float) -> Array[Array]:
	var today := Time.get_date_string_from_unix_time(int(now_unix))
	var rows: Array[Array] = [["NEXT", next_goal()]]
	var left := 86400 - int(now_unix) % 86400
	if Daily.ranked_open(today):
		rows.append(["DAILY #%d" % Daily.number(today), "TODAY'S MAZE IS WAITING  ·  ONE RANKED TRY"])
	else:
		var streak := Daily.streak + 1
		var extra := ""
		if Daily.STREAK_REWARDS.has(streak):
			extra = "  ·  DAY %d PAYS A REWARD" % streak
		elif streak % Daily.FREEZE_EVERY == 0:
			extra = "  ·  DAY %d EARNS A FREEZE" % streak
		rows.append(["TOMORROW", "DAILY #%d IN %s  ·  STREAK %d%s" % [Daily.number(today) + 1, _span(left), Daily.streak, extra]])
	Weekly.refresh(Race.this_week())
	if Weekly.done.size() < Weekly.ids.size():
		rows.append(["THIS WEEK", "%d / %d MISSIONS  ·  NEW ONES IN %s" % [Weekly.done.size(), Weekly.ids.size(),
				_span(Weekly.seconds_left())]])
	return rows


## The welcome-back card (R-04): at most 3 lines, then the one goal to pick up.
static func welcome_lines(today: String) -> Array[String]:
	var lines: Array[String] = []
	var away := days_between(last_seen, today)
	lines.append("%d DAYS AWAY. THE MAZE KEPT YOUR PLACE." % away)
	var n := Season.current()
	if n > 0:
		var seen := Season.number(Time.get_unix_time_from_datetime_string(last_seen + "T12:00:00"))
		if seen < n:
			lines.append("SEASON %d  ·  %s IS OPEN: 50 NEW FLOORS, THE SAME FOR EVERYONE." % [n, Season.theme(n)["name"]])
		if Season.dread > 0:
			lines.append("YOUR LADDER CARRIED OVER: %s." % Season.tier_name())
	if lines.size() < 3:
		lines.append("YOUR STREAK STARTS AGAIN WITH TODAY'S DAILY." if Daily.ranked_open(today) and Daily.streak > 0
				else "TODAY'S DAILY IS WAITING.")
	return lines.slice(0, 3)


## The `count` challenges closest to done (not done yet): {name, text, have, goal}, closest first.
static func next_challenges(count: int) -> Array[Dictionary]:
	var open: Array[Dictionary] = []
	for challenge: Dictionary in Unlocks.CHALLENGES:
		var have := MetaState.stat(challenge["stat"])
		if have < int(challenge["goal"]):
			open.append({"name": challenge["name"], "text": challenge["text"], "have": have, "goal": challenge["goal"]})
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var fa := float(a["have"]) / float(a["goal"])
		var fb := float(b["have"]) / float(b["goal"])
		return fa > fb if not is_equal_approx(fa, fb) else int(a["goal"]) < int(b["goal"]))
	return open.slice(0, count)


static func _roman(act: int) -> String:
	return ["I", "II", "III", "IV", "V"][clampi(act, 1, 5) - 1]


static func _span(seconds: float) -> String:
	var minutes := maxi(floori(seconds / 60.0), 0)
	var hours := floori(minutes / 60.0)
	if hours >= 24:
		return "%dD %dH" % [floori(hours / 24.0), hours % 24]
	if hours > 0:
		return "%dH %02dM" % [hours, minutes % 60]
	return "%dM" % minutes


static func load_state(cfg: ConfigFile) -> void:
	last_seen = cfg.get_value("retention", "last_seen", "")


static func save_state(cfg: ConfigFile) -> void:
	cfg.set_value("retention", "last_seen", last_seen)
