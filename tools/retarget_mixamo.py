"""Bake Mixamo clips onto the player body and export it as one GLB for Godot.

The clips come from Mixamo on its own dummy (T-pose rest, facing -Y); the body (Tripo's Mixamo rig) rests arms-down and
faces +X. Copying local bone rotations across would bend the arms into the body, so each bone is retargeted by
direction: the body's rest is swung bone by bone into the dummy's rest pose (the reference), then every frame's world
rotation change from the dummy's rest is applied to that reference. The hips' travel is scaled by hip height.

  blender -b -P tools/retarget_mixamo.py -- <body.fbx> <out.glb> <name>=<clip.fbx> [<name>=<clip.fbx> ...]

Each name becomes an animation in the GLB (Godot: the scene's AnimationPlayer). Texture cut to 2048, matte skin.
A clip the user downloaded from Mixamo for this very body (same rig) comes through unchanged, only turned round: Mixamo
plays every clip facing -Y, whichever way the uploaded rest faces.
The lobby body (22 Nov 2026), from the user's own Mixamo downloads (main checkout's godot/assets/): body =
final_new_chacrter/"Standing W_Briefcase Idle.fbx", out = godot/assets/character/body_base.glb,
idle = lobby_animtions/"Unarmed Idle.fbx" (since that evening; the briefcase idle before), kipup = final_new_chacrter/"Kip Up.fbx".
(lobby_animtions/"Standing Idle.fbx" is on Mixamo's own dummy, not this body: never bake it in.)
Another hero: the same with its own FBX and clips (keep the names idle and kipup), then a "hero" row in unlocks.gd.
After replacing the GLB with the editor open, delete its .godot/imported/body_base.glb-* files and rescan (or run
--headless --import), or the editor keeps the old import.
"""
import sys
import bpy
from mathutils import Matrix, Quaternion, Vector

UP = Vector((0.0, 0.0, 1.0))
## Where every Mixamo clip's motion faces (Blender, Z up), whichever way the uploaded body rests.
MIXAMO_FRONT = Vector((0.0, -1.0, 0.0))


def rot(m: Matrix) -> Quaternion:
	return m.to_3x3().normalized().to_quaternion()


def facing(arm, bone_prefix: str) -> Vector:
	left = arm.matrix_world @ arm.data.bones[bone_prefix + "LeftUpLeg"].head_local
	right = arm.matrix_world @ arm.data.bones[bone_prefix + "RightUpLeg"].head_local
	side = left - right
	side.z = 0.0
	return side.normalized().cross(UP)


def prefix_of(arm) -> str:
	hips = next(b.name for b in arm.data.bones if b.name.endswith("Hips"))
	return hips[: -len("Hips")]


def ordered(bones):
	out = []
	def walk(b):
		out.append(b)
		for c in b.children:
			walk(c)
	for b in bones:
		if b.parent is None:
			walk(b)
	return out


def bake(body, clip_path: str, name: str) -> None:
	before = set(bpy.data.objects)
	before_actions = set(bpy.data.actions)
	bpy.ops.import_scene.fbx(filepath=clip_path)
	added = [o for o in bpy.data.objects if o not in before]
	clip_actions = set(bpy.data.actions) - before_actions
	src = next(o for o in added if o.type == "ARMATURE")
	action = src.animation_data.action
	f0, f1 = (int(round(f)) for f in action.frame_range)
	tp, sp = prefix_of(body), prefix_of(src)
	align = facing(src, sp).rotation_difference(facing(body, tp))
	# The motion faces MIXAMO_FRONT whatever the rest faces: on a Y Bot clip turn == align, while a clip downloaded for this
	# very body keeps the body's rest (align = identity) and is only turned round to face the way that rest does.
	turn = MIXAMO_FRONT.rotation_difference(facing(body, tp))
	hips_ratio = body.data.bones[tp + "Hips"].head_local.z * body.matrix_world.to_scale().z / \
		(src.matrix_world @ src.data.bones[sp + "Hips"].head_local).z
	src_hips_rest = src.matrix_world @ src.data.bones[sp + "Hips"].head_local
	body_hips_rest = body.matrix_world @ body.data.bones[tp + "Hips"].head_local
	body_rot = rot(body.matrix_world)

	bones = ordered(list(body.data.bones))
	pairs = {}  # body bone -> (source bone name, reference world rotation, source rest world rotation)
	for b in bones:
		s_name = sp + b.name[len(tp):]
		if s_name not in src.data.bones:
			continue
		t_rest = rot(body.matrix_world @ b.matrix_local)
		s_rest = rot(src.matrix_world @ src.data.bones[s_name].matrix_local)
		d_t = t_rest @ Vector((0.0, 1.0, 0.0))
		d_s = align @ (s_rest @ Vector((0.0, 1.0, 0.0)))
		pairs[b.name] = (s_name, d_t.rotation_difference(d_s) @ t_rest, s_rest)

	out = bpy.data.actions.new(name)
	body.animation_data_create()
	body.animation_data.action = out
	for pb in body.pose.bones:
		pb.rotation_mode = "QUATERNION"
	last = {}
	for f in range(f0, f1 + 1):
		bpy.context.scene.frame_set(f)
		posed = {}  # armature-space pose matrices of the body, parents first
		for b in bones:
			rest_local = (b.parent.matrix_local.inverted() @ b.matrix_local) if b.parent else b.matrix_local
			parent = posed[b.parent.name] if b.parent else Matrix.Identity(4)
			head = (parent @ rest_local).translation
			if b.name in pairs:
				s_name, ref, s_rest = pairs[b.name]
				s_pose = rot(src.matrix_world @ src.pose.bones[s_name].matrix)
				world = turn @ s_pose @ s_rest.inverted() @ align.inverted() @ ref
				q = body_rot.inverted() @ world
			else:
				q = rot(parent @ rest_local)
			if b.parent is None:
				travel = turn @ ((src.matrix_world @ src.pose.bones[sp + "Hips"].head) - src_hips_rest) * hips_ratio
				head = body.matrix_world.inverted() @ (body_hips_rest + travel)
			posed[b.name] = Matrix.Translation(head) @ q.to_matrix().to_4x4()
			basis = rest_local.inverted() @ parent.inverted() @ posed[b.name]
			pb = body.pose.bones[b.name]
			bq = basis.to_quaternion()
			if b.name in last and bq.dot(last[b.name]) < 0.0:
				bq.negate()  # keep each track on one side, or the curve spins the long way between keys
			last[b.name] = bq
			pb.rotation_quaternion = bq
			pb.keyframe_insert("rotation_quaternion", frame=f - f0)
			if b.parent is None:
				pb.location = basis.translation
				pb.keyframe_insert("location", frame=f - f0)
	track = body.animation_data.nla_tracks.new()
	track.name = name
	track.strips.new(name, 0, out)
	body.animation_data.action = None
	for pb in body.pose.bones:
		pb.matrix_basis = Matrix.Identity(4)
	for o in added:
		bpy.data.objects.remove(o, do_unlink=True)
	for a in clip_actions:
		bpy.data.actions.remove(a)
	print(f"BAKED {name}: {f1 - f0 + 1} frames from {clip_path}")


def main() -> None:
	args = sys.argv[sys.argv.index("--") + 1:]
	body_path, out_path, clips = args[0], args[1], args[2:]
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.fbx(filepath=body_path)
	body = next(o for o in bpy.data.objects if o.type == "ARMATURE")
	for im in bpy.data.images:
		if im.size[0] > 2048:
			im.scale(2048, 2048)
	for m in bpy.data.materials:
		bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
		if bsdf:
			bsdf.inputs["Metallic"].default_value = 0.0
			bsdf.inputs["Roughness"].default_value = 0.85  # 0.6 read as plastic in the lobby (user, 22 Nov 2026)
	bpy.context.scene.render.fps = 30
	for clip in clips:
		name, path = clip.split("=", 1)
		bake(body, path, name)
	# WEBP, not JPEG: Godot 4.7 fails to decode the JPEGs Blender 5.3 writes (tiny EXIF block; the texture imports as nothing).
	bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_image_format="WEBP",
		export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_skins=True,
		export_yup=True, export_apply=False)
	print("EXPORTED", out_path)


main()
