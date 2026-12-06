"""Builds a game hero from a MetaHuman (UE 5.8 MetaHuman Creator) as one Mixamo-rigged GLB with the lobby's clips.

  blender -b -P tools/build_metahuman_hero.py -- <src dir> <out.glb> kipup=<clip.fbx> idle=<clip.fbx>

<src dir> is the MetaHuman "export to DCC" folder (Maps/ with Head_*, Body_*, Eyes_*, Teeth_*, Eyelashes_*) with an
fbx/ folder beside it of what Unreal exports from the same character without assembling it (this machine's Intel GPU
crashes Unreal's assembly; 5 Dec 2026):
  Hero__<name>_Head.fbx, Hero__<name>_Body.fbx  (MetaHumanCharacterExportBlueprintLibrary.export_geometry -> FBX)
  Hair__<groom>_CardsMesh_Group0_LOD1.fbx + _CardsAtlas_Attribute.png  (the groom's own cards and strand atlas)
  Eyebrows__<brows>_baked.png  (painted onto the face)
  SrcGarment__mtd_m_srt2_*__SM_Mesh.fbx + SrcGarmentTex__T_mtd_m_srt2_{diffuse,normal}_*.png  (the default garment
  as Epic fitted it to its short male body: the closest of its shapes to a short hero)
The shirt is pushed out over the body, the skin under it removed, the hair cards are fitted onto the skull by casting
rays from inside the head, and every Unreal bone's weight goes to the nearest Mixamo bone above it. The Mixamo bones'
rolls are copied from the Survivor's own Mixamo rig (ROLL_RIG), so DevilRig turns them the same way. Faces +X and is
scaled to the Survivor's height, as body_base.glb is; clips are baked by tools/retarget_mixamo.py's bake().
Export stays WEBP: Godot can't read the JPEGs Blender 5.3 writes.
"""
import glob
import math
import os
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROLL_RIG = os.path.join(HERE, "..", "..", "..", "godot", "assets", "final_new_chacrter", "Standing W_Briefcase Idle.fbx")
HEIGHT = 0.962  # body_base.glb's height (ModelFit sizes it in game anyway)
HEAD_TRIS = 16000
BODY_TRIS = 9000
SHIRT_TRIS = 9000
TEETH_TRIS = 1200
SHIRT_GAP = 0.004  # m the shirt stands off the skin
HAIR_GAP = 0.004  # m from the scalp to the innermost card
SHIRT_GREY = (0.80, 0.80, 0.79)  # sRGB: the light grey the Creator's preview wears (the source cloth is olive)
HAIR_ROOT = (0.075, 0.055, 0.045)  # sRGB
HAIR_TIP = (0.21, 0.155, 0.115)
BROW = (0.11, 0.08, 0.065)

SIDES = {"l": "Left", "r": "Right"}
CORE = {"pelvis": "Hips", "spine_01": "Spine", "spine_03": "Spine1", "spine_05": "Spine2", "neck_01": "Neck",
		"head": "Head"}
LIMB = {"clavicle": "Shoulder", "upperarm": "Arm", "lowerarm": "ForeArm", "hand": "Hand", "thigh": "UpLeg",
		"calf": "Leg", "foot": "Foot", "ball": "ToeBase"}
FINGERS = {"thumb": "HandThumb", "index": "HandIndex", "middle": "HandMiddle", "ring": "HandRing", "pinky": "HandPinky"}
P = "mixamorig:"


def ue_to_mixamo() -> dict:
	out = {k: P + v for k, v in CORE.items()}
	for s, side in SIDES.items():
		for k, v in LIMB.items():
			out[f"{k}_{s}"] = P + side + v
		for k, v in FINGERS.items():
			for i in (1, 2, 3):
				out[f"{k}_0{i}_{s}"] = P + side + v + str(i)
	return out


MAP = ue_to_mixamo()


def log(*a):
	print("HERO", *a, flush=True)


def load_fbx(path):
	before = set(bpy.data.objects)
	bpy.ops.import_scene.fbx(filepath=path)
	new = [o for o in bpy.data.objects if o not in before]
	for o in [o for o in new if o.name.startswith("UCX_")]:
		new.remove(o)
		bpy.data.objects.remove(o)
	return new


def bake_mesh(o):
	"""The mesh in world space, unparented, no modifiers: its rest shape."""
	for m in list(o.modifiers):
		o.modifiers.remove(m)
	mw = o.matrix_world.copy()
	o.parent = None
	o.data.transform(mw)
	o.matrix_world = Matrix.Identity(4)
	return o


def activate(o):
	for x in bpy.data.objects:
		if x.name in bpy.context.view_layer.objects:
			x.select_set(False)
	o.select_set(True)
	bpy.context.view_layer.objects.active = o


def decimate(o, tris):
	have = sum(len(p.vertices) - 2 for p in o.data.polygons)
	if have <= tris:
		return
	m = o.modifiers.new("dec", "DECIMATE")
	m.ratio = tris / have
	m.use_collapse_triangulate = True
	activate(o)
	bpy.ops.object.modifier_apply(modifier=m.name)
	log("decimated", o.name, have, "->", sum(len(p.vertices) - 2 for p in o.data.polygons))


def split_by_material(o):
	activate(o)
	bpy.ops.object.mode_set(mode="EDIT")
	bpy.ops.mesh.select_all(action="SELECT")
	bpy.ops.mesh.separate(type="MATERIAL")
	bpy.ops.object.mode_set(mode="OBJECT")
	parts = {}
	for x in bpy.context.selected_objects:
		used = {p.material_index for p in x.data.polygons}
		if used:
			parts[x.data.materials[used.pop()].name] = x
		else:
			bpy.data.objects.remove(x)
	return parts


def bvh(o):
	me = o.data
	return BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])


def coords(o):
	a = np.empty(len(o.data.vertices) * 3)
	o.data.vertices.foreach_get("co", a)
	return a.reshape(-1, 3)


def set_coords(o, a):
	o.data.vertices.foreach_set("co", a.ravel())
	o.data.update()


def neighbours(o):
	n = len(o.data.vertices)
	e = np.empty(len(o.data.edges) * 2, dtype=np.int64)
	o.data.edges.foreach_get("vertices", e)
	e = e.reshape(-1, 2)
	return n, e


def smooth_field(o, f, rounds):
	n, e = neighbours(o)
	deg = np.bincount(e.ravel(), minlength=n).astype(float)
	deg[deg == 0] = 1
	for _ in range(rounds):
		acc = np.zeros_like(f)
		np.add.at(acc, e[:, 0], f[e[:, 1]])
		np.add.at(acc, e[:, 1], f[e[:, 0]])
		f = 0.5 * f + 0.5 * acc / deg[:, None]
	return f


def spread(v, disp, radius, full):
	"""Each vertex takes the pushes of the pushed vertices near it in space, full strength within `full`: layers that
	lie on top of each other (hem over waistband, a pocket on the shorts) move together instead of into each other."""
	from mathutils.kdtree import KDTree
	pushed = np.nonzero(np.linalg.norm(disp, axis=1) > 0)[0]
	if len(pushed) == 0:
		return disp
	kd = KDTree(len(pushed))
	for k, i in enumerate(pushed):
		kd.insert(Vector(v[i]), k)
	kd.balance()
	out = np.zeros_like(disp)
	for i, p in enumerate(v):
		near = kd.find_range(Vector(p), radius)
		if not near:
			continue
		ws = np.array([min(1.0, (radius - d) / (radius - full)) for _, _, d in near])
		ds = disp[pushed[[k for _, k, _ in near]]]
		out[i] = (ds * ws[:, None]).sum(0) / ws.sum() * ws.max()
	return out


def push_out(o, skin_tree, gap, rounds=14, radius=0.025, full=0.008):
	"""Moves `o` out of the skin to `gap` in smooth, low-frequency steps (per-vertex snapping crumples detail)."""
	for r in range(rounds):
		v = coords(o)
		disp = np.zeros_like(v)
		inside = 0
		for i, p in enumerate(v):
			loc, nrm, _, _ = skin_tree.find_nearest(Vector(p), 0.08)
			if loc is None:
				continue
			d = (Vector(p) - loc).dot(nrm)
			if d < gap:
				disp[i] = np.array(nrm) * (gap - d)
				inside += 1
		log("push", o.name, "round", r, "inside", inside)
		if inside == 0:
			break
		sm = spread(v, disp, radius, full)
		need = np.linalg.norm(disp, axis=1)
		got = np.linalg.norm(sm, axis=1)
		scale = np.where((need > 0) & (got < need), need / np.maximum(got, 1e-9), 1.0)
		set_coords(o, v + sm * scale[:, None])


def delete_covered(body, cover, reach=0.05):
	"""Removes the skin a ray along its normal finds under `cover`, one ring in from the edge."""
	tree = bvh(cover)
	me = body.data
	n = len(me.vertices)
	hit = np.zeros(n, dtype=bool)
	for v in me.vertices:
		loc, _, _, _ = tree.ray_cast(v.co + v.normal * 0.0005, v.normal, reach)
		hit[v.index] = loc is not None
	_, e = neighbours(body)
	keep_out = ~hit
	ring = np.zeros(n, dtype=bool)
	ring[e[:, 0][keep_out[e[:, 1]]]] = True
	ring[e[:, 1][keep_out[e[:, 0]]]] = True
	covered = hit & ~ring
	bm = bmesh.new()
	bm.from_mesh(me)
	bm.verts.ensure_lookup_table()
	gone = [f for f in bm.faces if all(covered[v.index] for v in f.verts)]
	bmesh.ops.delete(bm, geom=gone, context="FACES_ONLY")
	loose = [v for v in bm.verts if not v.link_faces]
	bmesh.ops.delete(bm, geom=loose, context="VERTS")
	bm.to_mesh(me)
	bm.free()
	log("skin under the shirt removed:", len(gone), "faces")


# ---------------------------------------------------------------- images

def image(path, size=None, srgb=True):
	im = bpy.data.images.load(path, check_existing=True)
	im.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
	if size and im.size[0] != size:
		im.scale(size, size)
	return im


def pixels(im):
	a = np.empty(im.size[0] * im.size[1] * 4, dtype=np.float32)
	im.pixels.foreach_get(a)
	return a.reshape(im.size[1], im.size[0], 4)


def new_image(name, a, srgb=True):
	h, w = a.shape[:2]
	im = bpy.data.images.new(name, w, h, alpha=True)
	im.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
	im.pixels.foreach_set(np.ascontiguousarray(a, dtype=np.float32).ravel())
	im.file_format = "PNG"
	im.pack()
	return im


def flip_green(path, name, size):
	a = pixels(image(path, size, srgb=False)).copy()
	a[..., 1] = 1.0 - a[..., 1]  # Unreal's normals are DirectX (green down); glTF's are OpenGL
	return new_image(name, a, srgb=False)


def roughness_from_srmf(path, name, size):
	a = pixels(image(path, size, srgb=False))
	out = np.zeros_like(a)
	out[..., 1] = 0.5 + 0.45 * a[..., 1]  # matte (user, 22 Nov 2026: shiny skin read as plastic)
	out[..., 3] = 1.0
	return new_image(name, out, srgb=False)


def material(name, base=None, normal=None, rough_img=None, rough=0.85, alpha=False, double=False, metal=0.0):
	m = bpy.data.materials.new(name)
	m.use_nodes = True
	nt = m.node_tree
	bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
	bsdf.inputs["Metallic"].default_value = metal
	bsdf.inputs["Roughness"].default_value = rough
	if base is not None:
		t = nt.nodes.new("ShaderNodeTexImage")
		t.image = base
		nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
		if alpha:
			rnd = nt.nodes.new("ShaderNodeMath")
			rnd.operation = "ROUND"  # glTF alphaMode MASK, cutoff 0.5
			nt.links.new(t.outputs["Alpha"], rnd.inputs[0])
			nt.links.new(rnd.outputs[0], bsdf.inputs["Alpha"])
	if normal is not None:
		t = nt.nodes.new("ShaderNodeTexImage")
		t.image = normal
		nm = nt.nodes.new("ShaderNodeNormalMap")
		nt.links.new(t.outputs["Color"], nm.inputs["Color"])
		nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
	if rough_img is not None:
		t = nt.nodes.new("ShaderNodeTexImage")
		t.image = rough_img
		sep = nt.nodes.new("ShaderNodeSeparateColor")
		nt.links.new(t.outputs["Color"], sep.inputs["Color"])
		nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
	m.use_backface_culling = not double
	return m


def assign(o, mat):
	o.data.materials.clear()
	o.data.materials.append(mat)
	for p in o.data.polygons:
		p.material_index = 0


# ---------------------------------------------------------------- hair fit

def directions(face: Vector):
	out = []
	for el in range(-10, 90, 10):
		for az in range(0, 360, 12):
			e, a = math.radians(el), math.radians(az)
			d = Vector((math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)))
			flat = Vector((d.x, d.y, 0.0))
			if flat.length > 1e-6 and flat.normalized().dot(face) > 0.5 and el < 40:
				continue  # the face and the fringe hanging over it
			out.append(d)
	out.append(Vector((0, 0, 1)))
	return out


def fit_hair(hair, skin):
	sv = coords(skin)
	top = sv[:, 2].max()
	skull = sv[sv[:, 2] > top - 0.09]
	centre = Vector((skull[:, 0].mean(), skull[:, 1].mean(), top - 0.09))
	skin_tree = bvh(skin)
	face = Vector((0, -1, 0))
	dirs = directions(face)
	r_s = []
	for d in dirs:
		loc, _, _, dist = skin_tree.ray_cast(centre, d, 0.5)
		r_s.append(dist if loc is not None else None)
	hv = coords(hair)
	h0 = Vector(((hv[:, 0].min() + hv[:, 0].max()) / 2, (hv[:, 1].min() + hv[:, 1].max()) / 2, hv[:, 2].max()))
	hair_tree = bvh(hair)

	def cost(s, t):
		origin = h0 + (centre - h0 - t) / s
		gaps = []
		for d, rs in zip(dirs, r_s):
			if rs is None:
				continue
			loc, _, _, dist = hair_tree.ray_cast(origin, d, 0.6)
			if loc is None:
				continue
			gaps.append(s * dist - rs)
		if len(gaps) < 20:
			return 1e9, 0
		g = np.array(gaps)
		return float(np.mean(np.abs(g - HAIR_GAP)) + 8.0 * np.mean(np.maximum(0.0, -g)) +
			0.002 * (len(dirs) - len(g))), len(g)

	s = 1.0
	t = Vector((centre.x - h0.x, centre.y - h0.y, (top + 0.02) - h0.z))
	best, _ = cost(s, t)
	steps = [0.04, 0.02, 0.01, 0.005, 0.0025, 0.00125]
	for st in steps:
		improved = True
		while improved:
			improved = False
			for ds, dt in ((st, None), (-st, None), (0, Vector((st, 0, 0))), (0, Vector((-st, 0, 0))),
					(0, Vector((0, st, 0))), (0, Vector((0, -st, 0))), (0, Vector((0, 0, st))), (0, Vector((0, 0, -st)))):
				s2 = s + (ds or 0) * 2.5
				t2 = t + (dt if dt is not None else Vector())
				c, _ = cost(s2, t2)
				if c < best - 1e-7:
					best, s, t, improved = c, s2, t2, True
	c, used = cost(s, t)
	log("hair fit: scale", round(s, 4), "move", tuple(round(x, 4) for x in t), "cost", round(c, 5), "rays", used)
	set_coords(hair, (hv - np.array(h0)) * s + np.array(h0) + np.array(t))
	push_out(hair, skin_tree, 0.002, rounds=4)


def hair_image(src):
	"""The cards' strand atlas: red = strand coverage, green = along the strand (root -> tip), blue = each strand's seed."""
	at = pixels(image(glob.glob(src + "Hair__*_CardsAtlas_Attribute.png")[0], 2048, srgb=False))
	u = np.clip(at[..., 1], 0, 1)
	seed = at[..., 2]
	root, tip = np.array(HAIR_ROOT), np.array(HAIR_TIP)
	rgb = (root[None, None] * (1 - u[..., None]) + tip[None, None] * u[..., None]) * (0.75 + 0.5 * seed[..., None])
	alpha = np.clip(at[..., 0] * 1.7, 0, 1)  # glTF MASK cuts at 0.5: keep strands down to 0.3 coverage
	out = np.concatenate([np.clip(rgb, 0, 1), alpha[..., None]], axis=2)
	return new_image("hero_hair", out)


def shirt_image(path):
	a = pixels(image(path, 1024)).copy()
	r, g, b = a[..., 0], a[..., 1], a[..., 2]
	olive = (g > b + 0.04) & (g > 0.12)
	lum = 0.3 * r + 0.59 * g + 0.11 * b
	ref = np.median(lum[olive]) if olive.any() else 1.0
	k = np.clip(lum / ref, 0.0, 1.25)
	for c in range(3):
		a[..., c] = np.where(olive, np.clip(SHIRT_GREY[c] * k, 0, 1), a[..., c])
	return new_image("hero_shirt", a)


def head_image(maps, src):
	a = pixels(image(maps + "Head_Basecolor.png", 2048)).copy()
	brows = glob.glob(src + "Eyebrows__*_baked.png")
	if brows:
		bw = pixels(image(brows[0], 2048, srgb=False))
		k = np.clip(bw[..., 3] * 0.9, 0, 1)[..., None]
		a[..., :3] = a[..., :3] * (1 - k) + np.array(BROW)[None, None] * k
	a[..., 3] = 1.0
	return new_image("hero_head_color", a)


# ---------------------------------------------------------------- rig

def rest_frames(path):
	"""World rest frames of a Mixamo rig's bones (mixamorig:<name> -> (y axis, z axis))."""
	new = load_fbx(path)
	arm = next(o for o in new if o.type == "ARMATURE")
	out = {}
	for b in arm.data.bones:
		m = (arm.matrix_world @ b.matrix_local).to_3x3().normalized()
		out[b.name] = (m.col[1].normalized(), m.col[2].normalized())
	for o in new:
		bpy.data.objects.remove(o, do_unlink=True)
	return out


def build_armature(joints, ue_parent, frames):
	"""joints: UE bone -> world head (already turned and scaled)."""
	arm_data = bpy.data.armatures.new("Armature")
	arm = bpy.data.objects.new("Armature", arm_data)
	bpy.context.scene.collection.objects.link(arm)
	activate(arm)
	bpy.ops.object.mode_set(mode="EDIT")
	eb = arm_data.edit_bones
	heads = {mx: joints[ue] for ue, mx in MAP.items() if ue in joints}
	parent_of = {}
	for ue, mx in MAP.items():
		if ue not in joints:
			continue
		p = ue_parent.get(ue)
		while p is not None and p not in MAP:
			p = ue_parent.get(p)
		parent_of[mx] = MAP[p] if p else None
	children = {}
	for mx, p in parent_of.items():
		children.setdefault(p, []).append(mx)
	up = Vector((0, 0, 1))
	fwd = Vector((1, 0, 0))
	tails = {}
	main_child = {P + "Hips": P + "Spine", P + "Spine2": P + "Neck", P + "LeftHand": P + "LeftHandMiddle1",
			P + "RightHand": P + "RightHandMiddle1"}
	for mx in heads:
		kids = children.get(mx, [])
		if mx in main_child and main_child[mx] in heads:
			tails[mx] = heads[main_child[mx]]
		elif len(kids) == 1:
			tails[mx] = heads[kids[0]]
	ends = {}
	skin_top = joints["__top"]
	ends[P + "HeadTop_End"] = (P + "Head", Vector((heads[P + "Head"].x, heads[P + "Head"].y, skin_top)))
	tails[P + "Head"] = ends[P + "HeadTop_End"][1]
	for side in ("Left", "Right"):
		toe = heads[P + side + "ToeBase"]
		ends[P + side + "Toe_End"] = (P + side + "ToeBase", toe + fwd * 0.06 * joints["__scale"])
		tails[P + side + "ToeBase"] = ends[P + side + "Toe_End"][1]
		for f in FINGERS.values():
			a, b = heads[P + side + f + "2"], heads[P + side + f + "3"]
			tip = b + (b - a) * 0.85
			ends[P + side + f + "4"] = (P + side + f + "3", tip)
			tails[P + side + f + "3"] = tip
	for mx, h in heads.items():
		t = tails.get(mx)
		if t is None or (t - h).length < 1e-4:
			t = h + up * 0.03
		bone = eb.new(mx)
		bone.head, bone.tail = h, t
	for mx, (par, h) in ends.items():
		bone = eb.new(mx)
		src = eb[par]
		d = (src.tail - src.head).normalized()
		bone.head = h
		bone.tail = h + d * max(0.01, (src.tail - src.head).length * 0.5)
		parent_of[mx] = par
	for mx, p in parent_of.items():
		if p:
			eb[mx].parent = eb[p]
	# rolls as the Survivor's Mixamo rig has them, bent with each bone's direction
	for bone in eb:
		fr = frames.get(bone.name)
		if fr is None:
			continue
		y_old, z_old = fr
		y_new = (bone.tail - bone.head).normalized()
		q = y_old.rotation_difference(y_new)
		bone.align_roll(q @ z_old)
	bpy.ops.object.mode_set(mode="OBJECT")
	return arm


def remap_weights(o, ue_parent):
	"""Every Unreal bone's weight to the nearest Mixamo bone at or above it; 4 per vertex, normalised."""
	names = {g.index: g.name for g in o.vertex_groups}

	def target(n):
		while n is not None and n not in MAP:
			n = ue_parent.get(n)
		return MAP[n] if n else P + "Hips"
	tmap = {i: target(n) for i, n in names.items()}
	per = []
	for v in o.data.vertices:
		acc = {}
		for g in v.groups:
			t = tmap.get(g.group)
			if t:
				acc[t] = acc.get(t, 0.0) + g.weight
		top = sorted(acc.items(), key=lambda kv: -kv[1])[:4]
		s = sum(w for _, w in top)
		per.append([(t, w / s) for t, w in top] if s > 0 else [(P + "Head", 1.0)])
	o.vertex_groups.clear()
	groups = {}
	for i, ws in enumerate(per):
		for t, w in ws:
			g = groups.get(t) or o.vertex_groups.new(name=t)
			groups[t] = g
			g.add([i], w, "REPLACE")


def all_to(o, bone):
	o.vertex_groups.clear()
	g = o.vertex_groups.new(name=bone)
	g.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")


def transfer_weights(src, dst):
	activate(dst)
	m = dst.modifiers.new("dt", "DATA_TRANSFER")
	m.object = src
	m.use_vert_data = True
	m.data_types_verts = {"VGROUP_WEIGHTS"}
	m.vert_mapping = "POLYINTERP_NEAREST"
	m.layers_vgroup_select_src = "ALL"
	m.layers_vgroup_select_dst = "NAME"
	bpy.ops.object.datalayout_transfer(modifier=m.name)
	bpy.ops.object.modifier_apply(modifier=m.name)
	bpy.ops.object.vertex_group_limit_total(limit=4)
	bpy.ops.object.vertex_group_normalize_all(lock_active=False)


# ---------------------------------------------------------------- main

def main() -> None:
	args = sys.argv[sys.argv.index("--") + 1:]
	src_dir, out_path = args[0].rstrip("/\\") + "/", args[1]
	clips = [a.split("=", 1) for a in args[2:]]
	maps, fbx = src_dir + "Maps/", src_dir + "fbx/"
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.context.scene.render.fps = 30
	frames = rest_frames(ROLL_RIG)

	body_objs = load_fbx(glob.glob(fbx + "Hero__*_Body.fbx")[0])
	head_objs = load_fbx(glob.glob(fbx + "Hero__*_Head.fbx")[0])
	ue_parent = {}
	joints = {}
	for arm in [o for o in body_objs + head_objs if o.type == "ARMATURE"]:
		for b in arm.data.bones:
			ue_parent.setdefault(b.name, b.parent.name if b.parent else None)
			joints.setdefault(b.name, arm.matrix_world @ b.head_local)
	body = bake_mesh(next(o for o in body_objs if o.type == "MESH"))
	head = bake_mesh(next(o for o in head_objs if o.type == "MESH"))
	for o in body_objs + head_objs:
		if o.type == "ARMATURE":
			bpy.data.objects.remove(o, do_unlink=True)

	# head parts: skin, teeth, eyes, lashes; the other shells (tear line, occlusion, saliva) need Unreal's shaders
	parts = split_by_material(head)
	lash_img = image(maps + "Eyelashes_Color.png", srgb=True)
	la = pixels(lash_img)
	lashes = None
	best = 0.0
	for name, o in parts.items():
		if not name.startswith("M_Hide"):
			continue
		uv = o.data.uv_layers[0].data
		hits = n = 0
		for p in list(o.data.polygons)[::3]:
			c = sum((uv[i].uv for i in p.loop_indices), Vector((0, 0))) / p.loop_total
			x = min(la.shape[1] - 1, max(0, int(c.x * la.shape[1])))
			y = min(la.shape[0] - 1, max(0, int(c.y * la.shape[0])))
			hits += la[y, x, 3] > 0.15
			n += 1
		frac = hits / max(n, 1)
		log("shell", name, "lash coverage", round(frac, 2))
		if frac > best:
			best, lashes = frac, o
	if best < 0.1:
		lashes = None
	skin = parts["M_GrayTexture_Head"]
	teeth = parts.get("M_GrayTexture_Teeth")
	eyes = [o for n, o in parts.items() if n.startswith("M_GrayTexture_Eyes")]
	for n, o in parts.items():
		if o not in [skin, teeth, lashes] + eyes:
			bpy.data.objects.remove(o, do_unlink=True)

	skin_tree_full = BVHTree.FromPolygons(
		[v.co.copy() for v in body.data.vertices] + [v.co.copy() for v in skin.data.vertices],
		[tuple(p.vertices) for p in body.data.polygons] +
		[tuple(i + len(body.data.vertices) for i in p.vertices) for p in skin.data.polygons])

	# the shirt and shorts, decimated, pushed out over the skin
	shirt = bake_mesh(next(o for o in load_fbx(glob.glob(fbx + "SrcGarment__mtd_m_srt2*__SM_Mesh.fbx")[0]) if o.type == "MESH"))
	push_out(shirt, skin_tree_full, SHIRT_GAP)
	decimate(shirt, SHIRT_TRIS)

	# hair cards on the skull
	hair = bake_mesh(next(o for o in load_fbx(glob.glob(fbx + "Hair__*_CardsMesh_Group0_LOD1.fbx")[0]) if o.type == "MESH"))
	log("hair uv layers", [u.name for u in hair.data.uv_layers])
	while len(hair.data.uv_layers) > 1:  # channel 0 is the cards' atlas (Unreal names it LightMapUV)
		hair.data.uv_layers.remove(hair.data.uv_layers[-1])
	fit_hair(hair, skin)

	# weights (before decimating the skin, so the shirt borrows the full body's)
	remap_weights(body, ue_parent)
	for o in [skin, teeth, lashes] + eyes:
		if o is not None:
			remap_weights(o, ue_parent)
	transfer_weights(body, shirt)
	all_to(hair, P + "Head")
	delete_covered(body, shirt)
	decimate(body, BODY_TRIS)
	decimate(skin, HEAD_TRIS)
	if teeth:
		decimate(teeth, TEETH_TRIS)

	# materials
	assign(skin, material("hero_skin_head", head_image(maps, fbx), flip_green(maps + "Head_Normal.png", "hero_head_n", 2048),
			roughness_from_srmf(maps + "Head_SRMF.png", "hero_head_r", 1024)))
	assign(body, material("hero_skin_body", image(maps + "Body_Basecolor.png", 1024),
			flip_green(maps + "Body_Normal.png", "hero_body_n", 1024), roughness_from_srmf(maps + "Body_SRMF.png", "hero_body_r", 1024)))
	eye_mat = material("hero_eyes", image(maps + "Eyes_Color.png", 1024), rough=0.2)
	for o in eyes:
		assign(o, eye_mat)
	if teeth:
		assign(teeth, material("hero_teeth", image(maps + "Teeth_Color.png", 512), rough=0.5))
	if lashes:
		assign(lashes, material("hero_lashes", image(maps + "Eyelashes_Color.png", 512), alpha=True, double=True))
	diff = glob.glob(fbx + "SrcGarmentTex__T_mtd_m_srt2_diffuse_*.png")[0]
	nrm = glob.glob(fbx + "SrcGarmentTex__T_mtd_m_srt2_normal_*.png")[0]
	assign(shirt, material("hero_shirt", shirt_image(diff), flip_green(nrm, "hero_shirt_n", 1024), rough=0.9, double=True))
	assign(hair, material("hero_hair", hair_image(fbx), rough=0.6, alpha=True, double=True))

	# one mesh, turned to face +X and scaled to the Survivor's height
	skin_top = float(coords(skin)[:, 2].max())
	pieces = [o for o in [body, skin, teeth, lashes, shirt, hair] + eyes if o is not None]
	activate(pieces[0])
	for o in pieces:
		while len(o.data.uv_layers) > 1:
			o.data.uv_layers.remove(o.data.uv_layers[-1])
		o.data.uv_layers[0].name = "UVMap"  # join merges UV layers by name
		o.select_set(True)
	bpy.ops.object.join()
	mesh = bpy.context.view_layer.objects.active
	mesh.name = "hero"
	v = coords(mesh)
	scale = HEIGHT / (v[:, 2].max() - v[:, 2].min())
	turn = Matrix.Rotation(math.radians(90), 4, "Z")  # -Y (Unreal's front here) -> +X
	M = Matrix.Diagonal((scale, scale, scale, 1.0)) @ turn @ Matrix.Translation((0, 0, -v[:, 2].min()))
	mesh.data.transform(M)
	tj = {k: M @ p for k, p in joints.items()}
	tj["__top"] = (M @ Vector((0, 0, skin_top))).z
	tj["__scale"] = scale
	arm = build_armature(tj, ue_parent, frames)
	mesh.parent = arm
	mod = mesh.modifiers.new("Armature", "ARMATURE")
	mod.object = arm
	log("tris", sum(len(p.vertices) - 2 for p in mesh.data.polygons), "bones", len(arm.data.bones), "scale", round(scale, 4))

	if clips:
		ns = {}
		code = open(os.path.join(HERE, "retarget_mixamo.py"), encoding="utf-8").read()
		code = code[: code.rstrip().rfind("main()")]
		exec(compile(code, "retarget_mixamo.py", "exec"), ns)
		for name, path in clips:
			ns["bake"](arm, path, name)

	bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_image_format="WEBP", export_image_quality=88,
		export_animations=bool(clips), export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_skins=True,
		export_yup=True, export_apply=False)
	log("EXPORTED", out_path, os.path.getsize(out_path))


main()
