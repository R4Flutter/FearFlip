extends McpTestSuite
## The phone controls (TouchControls): the stick walks through the same actions as WASD and sprints past its ring, a
## drag off it looks, a button holds its action until let go, nothing stays held once they hide, and key hints come
## off the menus' text.

const SIZE := Vector2(1600, 720)


func suite_name() -> String:
	return "touch_controls"


func _controls() -> TouchControls:
	var controls := TouchControls.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(controls)
	track(controls)
	controls.size = SIZE  # a 20:9 phone
	return controls


func _touch(controls: TouchControls, index: int, at: Vector2, down := true) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.position = at
	touch.pressed = down
	controls._touch(touch)


func _drag(controls: TouchControls, index: int, at: Vector2, relative := Vector2.ZERO) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = index
	drag.position = at
	drag.relative = relative
	controls._drag(drag)


func test_the_stick_walks_and_sprints_through_the_move_actions() -> void:
	var controls := _controls()
	var center := controls._stick_center()
	_touch(controls, 0, center + Vector2(0, -TouchControls.STICK_RADIUS * 0.4))
	assert_eq(Input.get_action_strength("move_forward"), 0.5, "full speed at 0.8 of the radius")
	assert_false(Input.is_action_pressed("sprint"))
	_drag(controls, 0, center + Vector2(0, -TouchControls.STICK_RADIUS * 1.5))
	assert_eq(Input.get_action_strength("move_forward"), 1.0)
	assert_true(Input.is_action_pressed("sprint"), "pushed through the chevrons, forward")
	_drag(controls, 0, center + Vector2(TouchControls.STICK_RADIUS * 1.5, 0))
	assert_false(Input.is_action_pressed("sprint"), "only a forward push sprints")
	assert_eq(Input.get_action_strength("move_right"), 1.0)
	assert_eq(Input.get_action_strength("move_forward"), 0.0)
	_touch(controls, 0, Vector2.ZERO, false)
	assert_eq(Input.get_vector("move_left", "move_right", "move_forward", "move_back"), Vector2.ZERO, "let go: standing")


func test_a_drag_off_the_stick_looks() -> void:
	var controls := _controls()
	var looks: Array = []
	controls.looked.connect(func(drag: Vector2) -> void: looks.append(drag))
	_touch(controls, 0, SIZE * 0.5)
	_drag(controls, 0, SIZE * 0.5 + Vector2(30, -4), Vector2(30, -4))
	assert_eq(looks, [Vector2(30, -4)])
	assert_eq(Input.get_action_strength("move_forward"), 0.0, "a look never walks")


func test_a_button_holds_its_action_until_let_go() -> void:
	var controls := _controls()
	_touch(controls, 1, controls._button_center("map"))
	assert_true(Input.is_action_pressed("map"))
	_touch(controls, 1, Vector2.ZERO, false)
	assert_false(Input.is_action_pressed("map"))
	_touch(controls, 2, controls._button_center("interact"))
	assert_false(Input.is_action_pressed("interact"), "no box in reach: no open button")
	_touch(controls, 2, Vector2.ZERO, false)
	controls.can_open = true
	_touch(controls, 3, controls._button_center("interact"))
	assert_true(Input.is_action_pressed("interact"))
	_touch(controls, 3, Vector2.ZERO, false)
	controls.runner = false
	_touch(controls, 4, controls._button_center("flashlight"))
	assert_false(Input.is_action_pressed("flashlight"), "VERSUS's Devil keeps its glare")
	_touch(controls, 4, Vector2.ZERO, false)


func test_hiding_lets_go_of_everything() -> void:
	var controls := _controls()
	_touch(controls, 0, controls._stick_center() + Vector2(0, -TouchControls.STICK_RADIUS * 1.4))
	_touch(controls, 1, controls._button_center("flashlight"))
	assert_true(Input.is_action_pressed("sprint"))
	assert_true(Input.is_action_pressed("flashlight"))
	controls.hide()  # the pause menu, the death screen
	assert_false(Input.is_action_pressed("sprint"))
	assert_false(Input.is_action_pressed("flashlight"))
	assert_eq(Input.get_action_strength("move_forward"), 0.0)


func test_key_hints_come_off_on_a_touch_screen() -> void:
	assert_eq(TouchControls.strip_keys("RESUME   [ESC]"), "RESUME")
	assert_eq(TouchControls.strip_keys("NEW RUN  ·  ACT 2  ·  [R]"), "NEW RUN  ·  ACT 2")
	assert_eq(TouchControls.strip_keys("WAITING  ·  CLICK TO COPY"), "WAITING  ·  TAP TO COPY")
	assert_eq(TouchControls.keyless("BACK   [ESC]"), "BACK   [ESC]", "a desktop keeps its keys")
