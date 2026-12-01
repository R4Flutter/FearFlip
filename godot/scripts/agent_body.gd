extends Node3D
## The Devil's Agent's body (user, 1 Dec 2026): a smaller demon that crawls out of the floor or a wall, or comes running
## from behind, then strikes. Its moves are Mixamo clips on one skeleton, built by tools/build_agent.py: 2 m tall, in
## metres, the moves standing it on the floor (its rest pose, never shown, is 1 m lower). None of them travels, so
## whoever owns it moves it. This node faces +Z with its feet at y 0. Preload it (no class_name).

const Rules := preload("res://scripts/agent_rules.gd")
## Where it comes from, and so how it moves in: on all fours out of stone, at a run from behind.
const From := Rules.From

const MODEL := preload("res://assets/character/devil_agent.glb")
const APPROACH := {From.FLOOR: &"crawl", From.WALL: &"crawl", From.BEHIND: &"run"}
const STRIKE := {From.FLOOR: &"swipe", From.WALL: &"jump", From.BEHIND: &"swipe"}
## Each approach's own speed (m/s, printed by build_agent.py): at another speed the clip plays that much
## faster or slower, so its feet and claws don't slide.
const OWN_SPEED := {&"crawl": 2.65, &"run": 6.93}
## When each strike's blow lands, in its clip (s).
const BLOW := {&"swipe": 1.33, &"jump": 1.5}
## How long before its blow each strike starts (s): the swipe from its wind-up, the jump from its crouch on the floor
## (any later and it would pop into mid-air).
const WIND_UP := {&"swipe": 0.45, &"jump": 1.1}
const BLEND := 0.12
## How far in front of it each blow lands (m), how long the jump is in the air before its blow, and the slow reel after.
const REACH := {&"swipe": 1.4, &"jump": 0.6}
const JUMP_AIR := 0.9
const REEL := 0.5
## An approach never plays slower or faster than this, whatever its body does.
const PACE := Vector2(0.25, 2.2)
## The climb out: how long (s), how deep it starts (m), how far back, and how steeply its head points up. The floor or
## the wall itself hides what isn't out yet.
const EMERGE_TIME := 0.9
const FLOOR_DEPTH := 1.7
const FLOOR_BACK := 0.6
const FLOOR_PITCH := 1.2
const WALL_DEPTH := 1.8
## The slit and the cracks must read in a dark corridor.
const GLOW := 4.0

var from := From.FLOOR
var model: Node3D
var player: AnimationPlayer


func _init() -> void:
	model = MODEL.instantiate()
	add_child(model)
	player = model.find_children("*", "AnimationPlayer", true, false)[0]
	for move: StringName in OWN_SPEED:
		player.get_animation(move).loop_mode = Animation.LOOP_LINEAR
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		(mesh.mesh.surface_get_material(0) as BaseMaterial3D).emission_energy_multiplier = GLOW


## It starts coming, `speed` m/s: crawling out of the floor or a wall, or running up behind you.
func approach(where: From, speed: float) -> void:
	from = where
	var move: StringName = APPROACH[from]
	player.stop()  # never out of its last attack's pose: nobody has seen it yet
	player.play(move)
	pace(speed)


## Its feet keep up with `speed` m/s while it crawls or runs.
func pace(speed: float) -> void:
	var own: float = OWN_SPEED.get(StringName(player.current_animation), 0.0)
	if own > 0.0:
		player.speed_scale = clampf(speed / own, PACE.x, PACE.y)


## It missed, and reels.
func reel() -> void:
	player.speed_scale = REEL


## Down on all fours again, to dig itself away.
func dig() -> void:
	player.play(&"crawl", BLEND * 2.0)
	player.speed_scale = 1.0


## It strikes. Returns the seconds until the blow lands, so the caller starts it that long before contact.
func strike() -> float:
	var move: StringName = STRIKE[from]
	player.speed_scale = 1.0
	player.play(move, BLEND)
	player.seek(BLOW[move] - WIND_UP[move])
	return WIND_UP[move]


## Where its body is, `t` seconds into coming out, beside the spot it ends up on.
static func emerge(where: From, t: float) -> Transform3D:
	var out := smoothstep(0.0, 1.0, clampf(t / EMERGE_TIME, 0.0, 1.0))
	match where:
		From.FLOOR:
			var level := smoothstep(0.35, 1.0, out)  # head first, then it tips down onto its hands
			return Transform3D(Basis(Vector3.RIGHT, -FLOOR_PITCH * (1.0 - level)),
					Vector3(0.0, -FLOOR_DEPTH * (1.0 - out), -FLOOR_BACK * (1.0 - out)))
		From.WALL:
			return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -WALL_DEPTH * (1.0 - out)))
	return Transform3D.IDENTITY
