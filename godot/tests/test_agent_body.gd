extends McpTestSuite
## The Devil's Agent's body (agent_body.gd): its four moves, at the game's size, standing where their owner puts them.

const AgentBody := preload("res://scripts/agent_body.gd")
const From := preload("res://scripts/agent_rules.gd").From
const CEILING := 2.85
const STEP := 1.0 / 30.0


func suite_name() -> String:
	return "agent_body"


func _agent() -> Node3D:
	var agent: Node3D = AgentBody.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(agent)
	track(agent)
	agent.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return agent


func _bone(agent: Node3D, bone: String) -> Vector3:
	var skeleton: Skeleton3D = agent.model.find_children("*", "Skeleton3D", true, false)[0]
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).ends_with(bone):
			return skeleton.global_transform * skeleton.get_bone_global_pose(i).origin
	return Vector3.INF


func _top(agent: Node3D) -> float:
	var skeleton: Skeleton3D = agent.model.find_children("*", "Skeleton3D", true, false)[0]
	var top := -INF
	for i in skeleton.get_bone_count():
		top = maxf(top, (skeleton.global_transform * skeleton.get_bone_global_pose(i).origin).y)
	return top


func test_it_is_two_metres_tall_with_every_move() -> void:
	var agent := _agent()
	assert_true(absf(ModelFit.mesh_bounds(agent.model).size.y - 2.0) < 0.01, "2 m tall, in metres, not Mixamo's units")
	for move: StringName in [&"crawl", &"run", &"swipe", &"jump"]:
		assert_true(agent.player.has_animation(move), "it has its %s" % move)


func test_it_crawls_out_of_stone_and_runs_from_behind() -> void:
	var agent := _agent()
	var moves := {From.FLOOR: &"crawl", From.WALL: &"crawl", From.BEHIND: &"run"}
	for from: int in moves:
		agent.approach(from, 3.0)
		assert_eq(StringName(agent.player.current_animation), moves[from])
		assert_eq(agent.player.get_animation(moves[from]).loop_mode, Animation.LOOP_LINEAR)


func test_a_new_approach_never_starts_in_the_last_attacks_pose() -> void:
	var fresh := _agent()
	fresh.approach(From.BEHIND, 6.93)
	fresh.player.advance(STEP)
	var used := _agent()
	used.approach(From.WALL, 2.65)
	used.strike()
	for i in 45:
		used.player.advance(STEP)
	used.approach(From.BEHIND, 6.93)
	used.player.advance(STEP)
	assert_true(_bone(fresh, "Head").distance_to(_bone(used, "Head")) < 0.01, "already upright and running")


func test_its_moves_never_travel_or_reach_the_ceiling() -> void:
	var agent := _agent()
	for move: StringName in [&"crawl", &"run", &"swipe", &"jump"]:
		var length: float = agent.player.get_animation(move).length
		agent.player.play(move)
		agent.player.seek(0.0, true)
		var start := _bone(agent, "Hips")
		var t := 0.0
		while t < length:
			agent.player.seek(t, true)
			assert_true(_top(agent) < CEILING, "%s stays under the ceiling at %.2f s" % [move, t])
			t += STEP
		agent.player.seek(length - 0.001, true)
		var moved := _bone(agent, "Hips") - start
		assert_true(absf(moved.z) < 0.05, "%s doesn't travel ahead" % move)
		assert_true(absf(moved.x) < 0.2, "%s: no more than the jump's last step out, its foot planted" % move)


func test_a_strike_starts_its_wind_up_before_the_blow() -> void:
	var agent := _agent()
	for from: int in [From.FLOOR, From.WALL, From.BEHIND]:
		agent.approach(from, 3.0)
		agent.player.advance(STEP)
		var lead: float = agent.strike()
		var move: StringName = AgentBody.STRIKE[from]
		assert_eq(StringName(agent.player.current_animation), move)
		assert_true(absf(agent.player.current_animation_position + lead - AgentBody.BLOW[move]) < 0.01, "%s lands on time" % move)
		if move == &"jump":
			agent.player.seek(agent.player.current_animation_position, true)
			assert_true(_bone(agent, "Hips").y < 1.1, "a jump starts from the floor, never in mid-air")


func test_it_starts_out_of_sight_and_ends_on_its_spot() -> void:
	var agent := _agent()
	agent.approach(From.FLOOR, 2.65)
	agent.player.advance(STEP)
	agent.transform = AgentBody.emerge(From.FLOOR, 0.0)
	assert_true(_top(agent) < 0.0, "all of it is under the floor")
	assert_true(AgentBody.emerge(From.WALL, 0.0).origin.z < -1.2, "deep inside the wall")
	for from: int in [From.FLOOR, From.WALL, From.BEHIND]:
		assert_true(AgentBody.emerge(from, AgentBody.EMERGE_TIME).is_equal_approx(Transform3D.IDENTITY), "out, on its spot")
