class_name GrabScene
extends Node3D
## VERSUS's intro pair (user, 17 Oct 2026, "the Devil's neck-grab intro"): the runner's body (main.gd's player_model, the hero worn)
## frozen with dread while the Devil, as much taller than it as on the floor, looms behind it with one claw resting on
## its shoulder (the room's tableau on the dashboard: pose() with t < 0), and the grab that opens a match (VersusIntro:
## t = seconds into it). The claw slides from the shoulder to the throat, snaps shut and lifts the body off its feet and
## back against the Devil; the body gasps, claws at the wrist and kicks while the grip tightens, weakens, and the Devil
## turns its head to stare out at you. Every pose is procedural (DevilRig) and a function of t, so both players see the
## same beat at the same time. Faces +Z: put the camera on that side.

## body_base faces +X; this turns it to +Z (as LobbyStage does). The runner's height (metres) on the sets.
const FACE_YAW := -90.0
const HEIGHT := 1.75
## The Devil's height over the body's (main.gd: 0.9 and 0.6 of the wall) and how far behind the body it stands (metres).
const DEVIL_SCALE := 1.5
const DEVIL_BEHIND := 0.7
## Beats, seconds into the grab: the claw slides from the shoulder to the throat, closes on it over GRIP_TIME, lifts the
## body; the struggle rises, holds and fades (KICK: x..y up, z..w down) while the grip tightens at TIGHTEN; it turns to
## stare at STARE (x..y). LENGTH holds the last beat before the match takes over.
const SLIDE := Vector2(0.5, 2.3)
const GRIP_AT := 2.3
const GRIP_TIME := 0.12
const LIFT := Vector2(2.35, 3.3)
const KICK := Vector4(2.5, 3.0, 5.6, 7.2)
const TIGHTEN: Array[float] = [4.0, 5.0, 5.9]
const STARE := Vector2(6.6, 7.1)
## The last beat: its face lunges at you (LUNGE..CUT, its hunch deepening LUNGE_HUNCH degrees), and the screen cuts
## to black on CUT; the black holds to LENGTH.
const LUNGE := 8.05
const LUNGE_HUNCH := 28.0
const CUT := 8.4
const LENGTH := 9.0
## The lift: up and back toward the Devil (metres), and the body swinging from the throat (radians at a full kick).
const LIFT_UP := 0.24
const LIFT_BACK := 0.06
const SWING := 0.07
## The Devil stands taller over its prey than its prowl's hunch (DevilRig.hunch, crouch; degrees), so its head is
## above the lifted body's, not in it.
const DEVIL_HUNCH := 10.0
const DEVIL_CROUCH := 8.0
## The claw: curl (degrees a joint) resting on the shoulder, while it slides, round the throat, each tightening's extra;
## the flutter on the shoulder (fingers drumming) and in the grip (straining).
const CLAW_REST := 24.0
const CLAW_SLIDE := 30.0
const CLAW_GRIP := 56.0
const CLAW_TIGHTEN := 6.0
const CLAW_FLUTTER := Vector2(5.0, 3.0)
## Where the claw lies, in the body's frame: on the shoulder, SHOULDER of the way from the shoulder joint to the neck and
## SHOULDER_UP above it; round the throat, NECK_AT of the way from the neck joint to the head, NECK_RADIUS off its middle
## on the right and GRIP_BACK behind it: the palm (a third of a metre long) against the side and back of the neck, so the
## knuckles meet the front of the throat and the claws wrap across it.
const SHOULDER := 0.0
const SHOULDER_UP := 0.04
const NECK_AT := 0.2
const NECK_RADIUS := 0.065
const GRIP_BACK := 0.09
## The body's fear in the tableau (DevilRig.flee: tense, shivering; under COWER_FEAR) and its head turned toward the claw.
const DREAD_FEAR := 0.6
const DREAD_TURN := -0.25

var runner: Node3D
var devil: Node3D
var runner_rig: DevilRig
var devil_rig: DevilRig
## Where the Devil stares once it turns at STARE (world): the camera. Vector3.INF = keeps its eyes on the body.
var stare_at := Vector3.INF
## The body's frame (+Z its front): moved by the lift and the swing; the model turned inside it.
var _frame: Node3D
var _runner_feet := 0.0
var _devil_feet := 0.0
## The throat in the frame's own space at rest: the swing's pivot (found on the first pose, once in the tree).
var _pivot := Vector3.INF
var _last_t := -INF


## Builds both bodies; `height` is the runner's (metres).
func build(runner_scene: PackedScene, devil_scene: PackedScene, height: float) -> void:
	_frame = Node3D.new()
	_frame.name = "Runner"
	add_child(_frame)
	runner = runner_scene.instantiate()
	runner.rotation_degrees.y = FACE_YAW
	ModelFit.fit_height(runner, height, 0.0)
	_runner_feet = runner.position.y
	_frame.add_child(runner)
	runner_rig = DevilRig.new(runner, false)
	runner_rig.unstick_hands()
	devil = devil_scene.instantiate()
	devil.name = "Devil"
	ModelFit.fit_height(devil, height * DEVIL_SCALE, 0.0)
	_devil_feet = devil.position.y
	add_child(devil)
	devil_rig = DevilRig.new(devil)
	devil_rig.hunch = DEVIL_HUNCH
	devil_rig.crouch = DEVIL_CROUCH
	devil.rotation.y = -devil_rig.facing_yaw()
	devil.position.z = -DEVIL_BEHIND


## Poses both for `t` seconds into the grab (t < 0: the room's tableau), `delta` seconds after the last call.
func pose(t: float, delta: float) -> void:
	if runner_rig == null:
		return
	if t >= 0.0 and _last_t < 0.0:
		devil_rig.twitch_every = Vector2.ONE * INF  # no random jerks through the grab: the beats move it
		runner_rig.startle(0.0)
	_last_t = t
	if not _pivot.is_finite():
		runner_rig.flee(0.0, 0.0, DREAD_FEAR, 0.0)
		_pivot = _frame.to_local(runner_rig.joint("Neck").lerp(runner_rig.joint("Head"), NECK_AT))
	var grab := maxf(t, 0.0)
	var lift := _ease(LIFT.x, LIFT.y, grab)
	var kick := smoothstep(KICK.x, KICK.y, grab) * (1.0 - smoothstep(KICK.z, KICK.w, grab))
	var weak := smoothstep(KICK.z, KICK.w, grab)
	var choke := smoothstep(GRIP_AT, LIFT.y, grab)
	var slide := 0.0 if t < 0.0 else smoothstep(SLIDE.x, SLIDE.y, grab)
	var snap := smoothstep(GRIP_AT, GRIP_AT + 0.2, grab)  # the head jerks back the moment the claw closes
	# The body first (the claw goes where its throat is), swinging from the throat while it kicks.
	var swing := Basis.from_euler(Vector3(SWING * kick * sin(grab * 3.4), 0.0, SWING * 0.6 * kick * sin(grab * 2.3 + 1.0)))
	_frame.transform = Transform3D(swing, _pivot - swing * _pivot + Vector3(0.0, LIFT_UP * lift, -LIFT_BACK * lift))
	runner_rig.flee(0.0, delta, DREAD_FEAR * (1.0 - choke), 0.0)
	# As the claw climbs its neck the head comes up and away from it, eyes front.
	var stand := runner_rig.dread(1.0 - choke, DREAD_TURN * (1.0 - slide * 0.6), slide)
	runner_rig.choked(grab, kick + 0.25 * choke * (1.0 - weak), choke, snap)
	runner.position.y = _runner_feet + stand
	# The Devil: its standing prowl, its eyes on the body's face, then on you.
	var look := runner_rig.joint("Head")
	if stare_at.is_finite() and grab >= STARE.x:
		look = stare_at
	devil_rig.hunch = DEVIL_HUNCH + LUNGE_HUNCH * smoothstep(LUNGE, CUT, grab)
	devil.position.y = _devil_feet + devil_rig.prowl(0.0, delta, look, 0.0)
	_place_claw(grab, t < 0.0)
	_place_hands(grab, weak)


## The Devil's right claw: resting on the shoulder, sliding up to the throat, closing round it and tightening.
func _place_claw(t: float, resting: bool) -> void:
	var b := _frame.global_basis.orthonormalized()
	var front := b.z
	var left := b.x
	var shoulder := runner_rig.joint("RightArm").lerp(runner_rig.joint("Neck"), SHOULDER) + b.y * SHOULDER_UP
	var neck := runner_rig.joint("Neck").lerp(runner_rig.joint("Head"), NECK_AT)
	var throat := neck - left * NECK_RADIUS - front * GRIP_BACK
	var slide := 0.0 if resting else smoothstep(SLIDE.x, SLIDE.y, t)
	# Up over the shoulder's slope, not through it: the path bows upward on the way.
	var point := shoulder.lerp(throat, slide) + b.y * 0.04 * sin(slide * PI)
	var along := (front * 0.4 - b.y).normalized().slerp(front, slide)
	var palm := (-b.y).slerp(left, slide)
	devil_rig.clasp("Right", point, along, palm, -left * 0.5 - b.y - front * 0.6, 1.0)
	var curl := CLAW_REST
	var flutter := CLAW_FLUTTER.x
	if not resting:
		var grip := smoothstep(GRIP_AT, GRIP_AT + GRIP_TIME, t)
		curl = lerpf(lerpf(CLAW_REST, CLAW_SLIDE, slide), CLAW_GRIP, grip)
		flutter = lerpf(CLAW_FLUTTER.x, CLAW_FLUTTER.y, grip)
		for at: float in TIGHTEN:
			curl += CLAW_TIGHTEN * smoothstep(at, at + 0.1, t)
	devil_rig.clench("Right", curl, flutter, 1.0)


## The body's hands fly up to the claw at its throat, the right on the Devil's wrist, the left prying at its claws,
## pulling with the kicks; they weaken and the left falls away.
func _place_hands(t: float, weak: float) -> void:
	var up := smoothstep(GRIP_AT + 0.05, GRIP_AT + 0.45, t)
	if up <= 0.0:
		return
	var b := _frame.global_basis.orthonormalized()
	var arm := devil_rig.forearm("Right")
	var axis := (arm[1] - arm[0]).normalized()
	var on_wrist := arm[0].lerp(arm[1], 0.8 + 0.06 * sin(t * 7.0) * (1.0 - weak))
	var from := runner_rig.joint("RightArm")
	var toward := on_wrist - from
	toward = (toward - axis * toward.dot(axis)).normalized()
	var over := axis.cross(toward)
	over = over if over.dot(b.y) > 0.0 else -over
	runner_rig.clasp("Right", on_wrist - toward * 0.05, over, toward, -b.x - b.y, up * (1.0 - 0.3 * weak))
	runner_rig.clench("Right", 55.0, 6.0 * (1.0 - weak), up)
	var neck := runner_rig.joint("Neck").lerp(runner_rig.joint("Head"), NECK_AT)
	var pry := neck + b.z * (NECK_RADIUS + 0.04) + b.x * 0.02 + b.z * 0.03 * sin(t * 9.0) * (1.0 - weak)
	runner_rig.clasp("Left", pry, (b.y - b.x * 0.5).normalized(), -b.z, b.x - b.y, up * (1.0 - weak))
	runner_rig.clench("Left", 45.0, 8.0 * (1.0 - weak), up * (1.0 - weak))


## 0 before a, easing out to 1 at b: a quick start that settles (the lift).
static func _ease(a: float, b: float, t: float) -> float:
	var x := clampf((t - a) / (b - a), 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)
