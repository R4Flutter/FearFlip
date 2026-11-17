class_name SafeArea
extends Control
## A full-screen Control kept clear of a phone's notch or punch-hole camera. The edge-hugging UI goes in it (the HUD's
## corners, the stick and buttons, the menu's columns) while backdrops and the 3D world still fill the screen: in
## immersive mode Godot draws edge to edge on Android and pads nothing, so the game must. Turned round, the phone moves
## its notch to the other side with no resize to say so, hence the check every CHECK_FRAMES.

const CHECK_FRAMES := 30
## A safe area smaller than this share of the window is a passing state (the system bars swiped in), not a notch.
const MIN_SHARE := 0.75


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(OS.has_feature("mobile"))
	fit()


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % CHECK_FRAMES == 0:
		fit()


## DisplayServer's safe area (window pixels) as this Control's offsets, in the viewport's units. None off a phone.
func fit() -> void:
	if not OS.has_feature("mobile"):
		return
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if window.x <= 0.0 or safe.size.x < window.x * MIN_SHARE or safe.size.y < window.y * MIN_SHARE:
		return
	var to_view := get_viewport_rect().size / window
	offset_left = maxf(safe.position.x * to_view.x, 0.0)
	offset_top = maxf(safe.position.y * to_view.y, 0.0)
	offset_right = minf((safe.end.x - window.x) * to_view.x, 0.0)
	offset_bottom = minf((safe.end.y - window.y) * to_view.y, 0.0)
