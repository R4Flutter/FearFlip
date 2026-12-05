class_name PcLook
extends RefCounted
## The PC build's modern look (branch feature/godot-3d-pc). Everything here runs only when the game renders with
## Forward+, so the same scripts still look exactly as before under gl_compatibility (Android, web, and a PC
## started with --rendering-method gl_compatibility for an A/B check).
##
## What Forward+ adds that compatibility can't do: screen-space ambient occlusion (contact shadows in every corner
## and under the hero's chin), screen-space indirect light (a lamp's colour bleeding onto the floor and walls next
## to it), volumetric fog (the flashlight and ceiling lamps cut visible beams through the air), shadows from
## every ceiling lamp, and subsurface scattering on skin.

## Ambient occlusion in the maze: corridor-sized, strong enough to ground walls and boxes in a dark scene.
const FLOOR_SSAO := Vector3(1.4, 2.2, 1.6)  # radius (m), intensity, power
## Volumetric fog in the maze: thin enough that a corridor 10 m away still reads, thick enough to show beams.
const FLOOR_VFOG_DENSITY := 0.008
const FLOOR_VFOG_ALBEDO := Color(0.22, 0.25, 0.32)
const FLOOR_VFOG_LENGTH := 40.0
## Forward+ lights in linear space, so the maze's mid-tones (tuned on gl_compatibility) come out darker: lift the
## exposure to match the Android look, then let occlusion and fog add depth on top.
const FLOOR_EXPOSURE_GAIN := 1.45
## Forward+ draws the same depth-fog density much thicker than gl_compatibility (it fogs in linear space), so the
## maze's per-world fog is scaled down here; the volumetric fog then brings the air back as light shafts.
const FLOOR_FOG_SCALE := 0.45
## The lobby: small-radius occlusion only (chin, armpits, between fingers, the suit's seams), no fog.
const LOBBY_SSAO := Vector3(0.35, 1.3, 1.5)
## Ceiling lamps: (light fade starts, shadow fade starts) in metres from the camera.
const LAMP_FADE := Vector2(30.0, 14.0)
## Skin: subsurface scattering strength for the hero's body materials.
const SKIN_SSS := 0.35


static func active() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


## The maze's WorldEnvironment.
static func dress_floor(env: Environment) -> void:
	if not active():
		return
	env.tonemap_exposure *= FLOOR_EXPOSURE_GAIN
	_ssao(env, FLOOR_SSAO)
	env.ssil_enabled = true
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.8
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = FLOOR_VFOG_DENSITY
	env.volumetric_fog_albedo = FLOOR_VFOG_ALBEDO
	env.volumetric_fog_length = FLOOR_VFOG_LENGTH
	env.volumetric_fog_detail_spread = 1.5
	env.volumetric_fog_temporal_reprojection_enabled = true


## The lobby / Altar / wardrobe hero stage.
static func dress_lobby(env: Environment) -> void:
	if not active():
		return
	_ssao(env, LOBBY_SSAO)


## The VERSUS intro set: both occlusion kinds, and its fog becomes volumetric too.
static func dress_intro(env: Environment) -> void:
	if not active():
		return
	_ssao(env, FLOOR_SSAO)
	env.ssil_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = FLOOR_VFOG_DENSITY * 0.6
	env.volumetric_fog_albedo = env.fog_light_color


## The scale for the maze's depth fog (1 on gl_compatibility).
static func fog_scale() -> float:
	return FLOOR_FOG_SCALE if active() else 1.0


## Ceiling lamps cast shadows on PC (the Android build keeps them off for speed).
static func lamp_shadows(default_on: bool) -> bool:
	return default_on or active()


## A maze has dozens of ceiling lamps: past LAMP_FADE.y their shadows stop being drawn, past LAMP_FADE.x the
## light itself fades out (behind fog and walls nobody sees it), so only the lamps around you cost anything.
static func fade_lamp(light: Light3D) -> void:
	if not active():
		return
	light.distance_fade_enabled = true
	light.distance_fade_begin = LAMP_FADE.x
	light.distance_fade_shadow = LAMP_FADE.y
	light.distance_fade_length = 6.0


## Subsurface scattering on every skin-looking surface of a hero model: light passing through ears, nose and
## fingers reads as flesh instead of painted plastic. Only standard materials named like skin are touched.
static func dress_skin(root: Node) -> void:
	if not active() or root == null:
		return
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface) as StandardMaterial3D
			if material == null or not _is_skin(material, mesh_instance):
				continue
			var copy := material.duplicate() as StandardMaterial3D
			copy.subsurf_scatter_enabled = true
			copy.subsurf_scatter_strength = SKIN_SSS
			copy.subsurf_scatter_skin_mode = true
			mesh_instance.set_surface_override_material(surface, copy)


static func _is_skin(material: StandardMaterial3D, mesh_instance: MeshInstance3D) -> bool:
	var names := (material.resource_name + " " + mesh_instance.name).to_lower()
	for word in ["skin", "body", "head", "face", "hand", "tripo"]:
		if word in names:
			return true
	return false


static func _ssao(env: Environment, ssao: Vector3) -> void:
	env.ssao_enabled = true
	env.ssao_radius = ssao.x
	env.ssao_intensity = ssao.y
	env.ssao_power = ssao.z
	env.ssao_detail = 0.5
