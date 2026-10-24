extends SceneTree
## Writes tests/season_golden.json (plans/14 §2.2): the fingerprint of every floor of a season and the two after it, as
## Season.layout builds them. test_season fails if one of them ever moves, and when the open season isn't in the file.
## Refresh it the day a season opens, never for a season that's already open (its players have learned those mazes):
##   godot --headless --path godot -s res://tests/tools/export_season_golden.gd -- [first season]
## (default: the season open now, or Season 1 before it opens).

const SEASONS := 3


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() > 0 else maxi(Season.number(Time.get_unix_time_from_system()), 1)
	var seasons := {}
	for n in range(first, first + SEASONS):
		var prints: Array[int] = []
		for floor_number in range(1, StageRule.LAST_FLOOR + 1):
			prints.append(Season.fingerprint(Season.layout(n, floor_number)))
		seasons[str(n)] = prints
	var path := ProjectSettings.globalize_path("res://tests/season_golden.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("can't write %s" % path)
	else:
		file.store_string(JSON.stringify({"maze": Season.rules(first)["maze"], "seasons": seasons}, "\t"))
		print("Seasons %d..%d pinned in %s" % [first, first + SEASONS - 1, path])
	quit()
