"""Dress the hero in an outfit suit, as a person wears clothes, and export him as a wearable hero GLB (same skeleton,
same clips).

The suit is a Tripo GLB: headless, gloved, unrigged, facing -Y, arms a little closer in than the hero's. The hero
(assets/character/body_base.glb, from tools/retarget_mixamo.py) faces +X with its idle and kipup clips. His whole body
stays; the suit goes on over it (user, 22 Nov 2026: "characters full body go inside that suit and it should perfectly
fit like how humans wear suits", after a first cut kept only his head on the suit). This:
  1. cuts the suit to TARGET_TRIS and its texture to 2048, gold read as metal, the glow colour as emission;
  2. turns it to the hero's front and scales it so its collar top sits COLLAR of the way up his neck, then trims the
     collar's ragged top (Tripo's capped neck stump) down to COLLAR_TRIM of the way;
  3. swings his upper arms (a temporary pose) until his hands sit in the suit's gloves;
  4. puts it on him: wherever his body is inside the suit or closer than MIN_GAP to it, the suit is pushed out over his
     skin in smooth rounds (push_out), so the armour moves with the cloth under it, keeps its relief, and the suit
     takes his shoulders, chest, arms and legs;
  5. gives every suit vertex the skin weights of the nearest point on his posed body, smoothed a little; finger
     weights fold into the hand bone, so a fist glove moves with his wrist;
  6. unposes the suit with those weights (inverse skinning) so it fits his rest pose exactly;
  7. hides only the skin the suit covers (a ray out from it meets the suit within COVER_REACH), below his neck, so
     nothing pokes through as he moves, and all his hand skin (the gloves are fists); his head and neck stay his own,
     joined in one mesh, exported.

  blender -b -P tools/fit_outfit.py -- <body.glb> <suit.glb> <out.glb> [glow_hex | grade name]

A grade name (a key of GRADES) repaints the suit in that outfit's chosen colours (grade()); a glow hex keeps the suit's
own colours and only masks that colour to emission.

Keywarden (22 Nov 2026): suit = main checkout's godot/assets/outfit/3e1db8ff-...-938a563fa191_2.glb, out =
godot/assets/outfits/keywarden/keywarden.glb, grade "keywarden" (23 Nov 2026, the user's pick, variant gr3b: "keep
this outfit color"; it was glow FFD54A before).

In Godot, each outfit GLB's .import needs import_script/path="res://scripts/outfit_import.gd" (its suit specular 0.2:
glTF's KHR_materials_specular is dropped on import, and at 0.5 the navy renders grey), and its three extracted suit
textures (<id>_texture_*.webp, <id>_outfit_orm.webp, <id>_outfit_glow.webp) need compress/high_quality=true: the
default DXT1 darkens the navy and turns the keyhole's gold rim white.
"""
import sys
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

TARGET_TRIS = 45000
TEX = 2048
COLLAR = 0.43
COLLAR_TRIM = 0.2
MIN_GAP = 0.004
PUSH_REACH = 0.08
FIT_ROUNDS = 80
FIT_BLUR = 40
FIT_GAIN = 2.0
FIT_DONE = 0.0015
COVER_REACH = 0.12
SUIT_FRONT = Vector((0.0, -1.0, 0.0))
SMOOTH_STEPS = 4
## Glow: texels this close (0..1 RGB distance) to the glow colour, and bright, shine.
GLOW_REACH = 0.22
UP = Vector((0.0, 0.0, 1.0))
## An outfit's chosen colours (grade()). Cloth: one hue, this saturated, its folds' value capped at cloth_cap (the
## baked white sparkles go) then scaled by cloth_value, this rough. Gold (found by hue, so its shadowed relief stays
## gold): one hue, at least this saturated, value scaled by gold_value, this rough, metal 0.9. Glow: the white-hot
## blobs (glow_hot bright, under glow_hot_sat saturated) at least glow_keep of the biggest one, grown glow_spread
## texels out through texels brighter than glow_min_bright; they keep their own colour and stay non-metal (metal shows
## black in the lobby, which reflects nothing).
GRADES = {
	"keywarden": {
		"cloth_hue": 224.0, "cloth_sat": 0.75, "cloth_value": 1.0, "cloth_cap": 0.32, "cloth_rough": 0.62,
		"gold_hue": 37.0, "gold_sat": 0.78, "gold_value": 0.82, "gold_rough": 0.32,
		"glow_hot": 0.9, "glow_hot_sat": 0.45, "glow_keep": 0.15, "glow_spread": 14, "glow_min_bright": 0.6,
	},
}


def override(obj):
	return bpy.context.temp_override(object=obj, active_object=obj, selected_objects=[obj], selected_editable_objects=[obj])


def facing(arm) -> Vector:
	bones = arm.data.bones
	pre = next(b.name for b in bones if b.name.endswith("Hips"))[: -len("Hips")]
	side = (arm.matrix_world @ bones[pre + "LeftUpLeg"].head_local) - (arm.matrix_world @ bones[pre + "RightUpLeg"].head_local)
	side.z = 0.0
	return side.normalized().cross(UP), pre


def apply_all(obj) -> None:
	obj.rotation_mode = "XYZ"
	with override(obj):
		bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def verts(obj) -> np.ndarray:
	co = np.empty(len(obj.data.vertices) * 3, dtype=np.float64)
	obj.data.vertices.foreach_get("co", co)
	return co.reshape(-1, 3)


def evaluated_verts(obj) -> np.ndarray:
	ev = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
	mesh = ev.to_mesh()
	co = np.empty(len(mesh.vertices) * 3, dtype=np.float64)
	mesh.vertices.foreach_get("co", co)
	ev.to_mesh_clear()
	mw = np.array(obj.matrix_world)
	co = co.reshape(-1, 3)
	return co @ mw[:3, :3].T + mw[:3, 3]


def weight_matrix(obj, names: list) -> np.ndarray:
	index = {vg.index: names.index(vg.name) for vg in obj.vertex_groups if vg.name in names}
	w = np.zeros((len(obj.data.vertices), len(names)), dtype=np.float32)
	for v in obj.data.vertices:
		for g in v.groups:
			if g.group in index:
				w[v.index, index[g.group]] = g.weight
	s = w.sum(1, keepdims=True)
	return w / np.where(s > 0, s, 1)


def decimate(obj) -> None:
	with override(obj):
		bpy.ops.object.mode_set(mode="EDIT")
		bpy.ops.mesh.select_all(action="SELECT")
		bpy.ops.mesh.remove_doubles(threshold=1e-5)
		bpy.ops.object.mode_set(mode="OBJECT")
		if obj.data.has_custom_normals:
			bpy.ops.mesh.customdata_custom_splitnormals_clear()
	tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
	if tris > TARGET_TRIS:
		mod = obj.modifiers.new("cut", "DECIMATE")
		mod.ratio = TARGET_TRIS / tris
		mod.use_collapse_triangulate = True
		with override(obj):
			bpy.ops.object.modifier_apply(modifier=mod.name)
	obj.data.shade_smooth()
	print("SUIT TRIS", tris, "->", sum(len(p.vertices) - 2 for p in obj.data.polygons))


def rgb_to_hsv(rgb):
	mx = rgb.max(-1)
	d = mx - rgb.min(-1)
	s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
	r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
	dd = np.maximum(d, 1e-6)
	h = np.where(mx == r, ((g - b) / dd) % 6, np.where(mx == g, (b - r) / dd + 2, (r - g) / dd + 4)) * 60.0
	return np.where(d > 0, h, 0), s, mx


def hsv_to_rgb(h, s, v):
	c = v * s
	hp = (h % 360) / 60.0
	x = c * (1 - np.abs(hp % 2 - 1))
	z = np.zeros_like(h)
	conds = [hp < 1, hp < 2, hp < 3, hp < 4, hp < 5, hp >= 5]
	r = np.select(conds, [c, x, z, z, x, c])
	g = np.select(conds, [x, c, c, x, z, z])
	b = np.select(conds, [z, z, x, c, c, x])
	m = v - c
	return np.stack([r + m, g + m, b + m], -1)


def components(mask) -> list:
	"""4-connected blobs of a sparse mask, as (rows, cols) arrays, biggest first."""
	h, w = mask.shape
	seen = np.zeros_like(mask)
	blobs = []
	for start in zip(*np.nonzero(mask)):
		if seen[start]:
			continue
		stack = [start]
		seen[start] = True
		rows, cols = [], []
		while stack:
			y, x = stack.pop()
			rows.append(y)
			cols.append(x)
			for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
				if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
					seen[ny, nx] = True
					stack.append((ny, nx))
		blobs.append((np.array(rows), np.array(cols)))
	blobs.sort(key=lambda b: -len(b[0]))
	return blobs


def grade(rgb, p: dict):
	"""An outfit's chosen colours (GRADES) on its texture (h, w, 3 in 0..1): albedo, ORM, emission (same shape, ORM
	with 4 channels) and the gold and glow masks. Matches the variant the user picked texel for texel."""
	h, s, v = rgb_to_hsv(rgb)
	hot = (v > p["glow_hot"]) & (s < p["glow_hot_sat"])
	blobs = components(hot)
	glow = np.zeros(hot.shape, dtype=bool)
	for rows, cols in blobs:
		if len(rows) < p["glow_keep"] * len(blobs[0][0]):
			break
		glow[rows, cols] = True
	bright = v > p["glow_min_bright"]
	core = glow.copy()
	for _ in range(p["glow_spread"]):
		n = glow.copy()
		n[1:] |= glow[:-1]
		n[:-1] |= glow[1:]
		n[:, 1:] |= glow[:, :-1]
		n[:, :-1] |= glow[:, 1:]
		glow = n & (bright | core)
	warm = np.clip(1 - np.abs(h - 40.0) / 30.0, 0, 1) ** 0.5
	gold = np.clip((s - 0.22) / 0.2, 0, 1) * warm * np.clip((v - 0.04) / 0.06, 0, 1)
	cloth = hsv_to_rgb(np.full_like(h, p["cloth_hue"]), np.full_like(s, p["cloth_sat"]),
		np.minimum(v, p["cloth_cap"]) * p["cloth_value"])
	gold_rgb = hsv_to_rgb(np.full_like(h, p["gold_hue"]), np.clip(np.maximum(s, p["gold_sat"]), 0, 0.95), v * p["gold_value"])
	out = cloth * (1 - gold[..., None]) + gold_rgb * gold[..., None]
	keep = glow | hot
	gold = np.where(keep, 0.0, gold)
	out = np.where(keep[..., None], rgb, out)
	orm = np.ones(rgb.shape[:2] + (4,), dtype=np.float32)
	orm[..., 1] = p["cloth_rough"] + (p["gold_rough"] - p["cloth_rough"]) * gold
	orm[..., 2] = 0.9 * gold * (1 - glow)
	em = np.where(glow[..., None], rgb, 0.0)
	return np.clip(out, 0, 1), orm, em, gold, glow


def dress_material(obj, glow) -> None:
	"""Texture to TEX. With a grade name: the outfit's chosen colours (grade()). Otherwise gold (saturated yellow)
	reads as metal and the glow colour as emission."""
	mat = obj.data.materials[0]
	nodes, links = mat.node_tree.nodes, mat.node_tree.links
	bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
	tex = next(n for n in nodes if n.type == "TEX_IMAGE")
	img = tex.image
	if img.size[0] > TEX:
		img.scale(TEX, TEX)
	w, h = img.size
	px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
	rgb = px[..., :3]
	graded = glow in GRADES
	if graded:
		albedo, orm, em_rgb, gold, glow_mask = grade(rgb, GRADES[glow])
		px[..., :3] = albedo
		img.pixels[:] = px.ravel()
		img.pack()
	else:
		mx, mn = rgb.max(-1), rgb.min(-1)
		sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
		hue_yellow = (rgb[..., 0] >= rgb[..., 2] * 1.4) & (rgb[..., 1] >= rgb[..., 2] * 1.2)
		gold = np.clip((sat - 0.35) / 0.25, 0, 1) * np.clip((mx - 0.25) / 0.2, 0, 1) * hue_yellow
		orm = np.zeros((h, w, 4), dtype=np.float32)
		orm[..., 0] = 1.0
		orm[..., 1] = 0.82 - 0.47 * gold  # cloth matte, gold polished
		orm[..., 2] = 0.9 * gold
		orm[..., 3] = 1.0
	rough_img = bpy.data.images.new(obj.name + "_orm", w, h)
	rough_img.pixels[:] = orm.ravel()
	rough_img.pack()
	orm_tex = nodes.new("ShaderNodeTexImage")
	orm_tex.image = rough_img
	rough_img.colorspace_settings.name = "Non-Color"
	sep = nodes.new("ShaderNodeSeparateColor")
	links.new(orm_tex.outputs["Color"], sep.inputs["Color"])
	links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
	links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
	print("GOLD SHARE", float(gold.mean()))
	if glow:
		em = np.zeros((h, w, 4), dtype=np.float32)
		em[..., 3] = 1.0
		if graded:
			mask = glow_mask.astype(np.float32)
			em[..., :3] = em_rgb
		else:
			g = np.array([int(glow[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32) ** 2.2
			near = np.linalg.norm(rgb - g, axis=-1) < GLOW_REACH
			bright = mx > 0.55
			mask = (near & bright).astype(np.float32)
			em[..., :3] = rgb * mask[..., None]
		em_img = bpy.data.images.new(obj.name + "_glow", w, h)
		em_img.pixels[:] = em.ravel()
		em_img.pack()
		em_tex = nodes.new("ShaderNodeTexImage")
		em_tex.image = em_img
		links.new(em_tex.outputs["Color"], bsdf.inputs["Emission Color"])
		bsdf.inputs["Emission Strength"].default_value = 1.0
		print("GLOW SHARE", float(mask.mean()))


def place(suit, arm, pre: str, front: Vector) -> None:
	"""Turned to the hero's front, collar top COLLAR up his neck, centred on his torso."""
	suit.rotation_mode = "QUATERNION"
	suit.rotation_quaternion = SUIT_FRONT.rotation_difference(front)
	apply_all(suit)
	neck = (arm.matrix_world @ arm.data.bones[pre + "Neck"].head_local).z
	head = (arm.matrix_world @ arm.data.bones[pre + "Head"].head_local).z
	top = verts(suit)[:, 2].max()
	s = (neck + COLLAR * (head - neck)) / top
	suit.scale = (s, s, s)
	apply_all(suit)
	hips = (arm.matrix_world @ arm.data.bones[pre + "Hips"].head_local).z
	shoulder = (arm.matrix_world @ arm.data.bones[pre + "LeftArm"].head_local).z
	side = front.cross(UP)

	def torso_centre(co):
		lateral = co @ np.array(side)
		band = (co[:, 2] > hips) & (co[:, 2] < shoulder) & (np.abs(lateral) < 0.08)
		return co[band].mean(0)

	body = next(o for o in bpy.data.objects if o.type == "MESH" and o.parent == arm)
	shift = torso_centre(verts_world(body)) - torso_centre(verts(suit))
	shift[2] = 0.0
	suit.location = Vector(shift)
	apply_all(suit)
	print("SUIT SCALE", s, "SHIFT", shift)


def verts_world(obj) -> np.ndarray:
	mw = np.array(obj.matrix_world)
	return verts(obj) @ mw[:3, :3].T + mw[:3, 3]


def match_arms(arm, body, suit, pre: str, front: Vector) -> None:
	"""Swing each upper arm (pose only) so the hero's hand sits in the suit's glove."""
	side_axis = np.array(front.cross(UP))
	names = [vg.name for vg in body.vertex_groups]
	w = weight_matrix(body, names)
	co_s = verts(suit)
	for side, sign in (("Left", -1.0), ("Right", 1.0)):
		hand_cols = [i for i, n in enumerate(names) if n.startswith(pre + side + "Hand")]
		is_hand = w[:, hand_cols].sum(1) > 0.6
		shoulder = arm.matrix_world @ arm.data.bones[pre + side + "Arm"].head_local
		lateral_s = co_s @ side_axis
		# The glove: the lowest stretch of the suit out past the hips on this side, above the coat's flare.
		out = (lateral_s * sign > 0.12 * (shoulder.z / 0.77)) & (co_s[:, 2] > 0.5 * shoulder.z) & (co_s[:, 2] < shoulder.z)
		low = co_s[out][:, 2].min()
		glove = co_s[out & (co_s[:, 2] < low + 0.07 * shoulder.z / 0.77)].mean(0)
		pb = arm.pose.bones[pre + side + "Arm"]
		for _ in range(3):
			bpy.context.view_layer.update()
			hand = evaluated_verts(body)[is_hand].mean(0)
			turn = (Vector(hand) - shoulder).rotation_difference(Vector(glove) - shoulder)
			world = arm.matrix_world @ pb.matrix
			rotated = Matrix.Translation(world.translation) @ turn.to_matrix().to_4x4() @ Matrix.Translation(-world.translation) @ world
			pb.matrix = arm.matrix_world.inverted() @ rotated
		bpy.context.view_layer.update()
		hand = evaluated_verts(body)[is_hand].mean(0)
		print("ARM", side, "glove", glove.round(3), "hand", hand.round(3))


def transfer_weights(arm, body, suit) -> tuple:
	"""Skin weights of the nearest point on the posed body, barycentric, smoothed over the suit's edges."""
	names = [vg.name for vg in body.vertex_groups]
	w = weight_matrix(body, names)
	posed = evaluated_verts(body)
	tris = [tuple(p.vertices) for p in body.data.polygons]
	tree = BVHTree.FromPolygons([Vector(v) for v in posed], tris)
	co = verts(suit)
	sw = np.zeros((len(co), len(names)), dtype=np.float32)
	for i, c in enumerate(co):
		hit, _normal, face, _dist = tree.find_nearest(Vector(c))
		ids = tris[face]
		a, b, d = (posed[j] for j in ids[:3])
		bary = barycentric(np.array(hit), a, b, d)
		for k in range(3):
			sw[i] += bary[k] * w[ids[k]]
	edges = np.array([tuple(e.vertices) for e in suit.data.edges])
	for _ in range(SMOOTH_STEPS):
		acc = sw.copy()
		count = np.ones(len(co), dtype=np.float32)
		np.add.at(acc, edges[:, 0], sw[edges[:, 1]])
		np.add.at(acc, edges[:, 1], sw[edges[:, 0]])
		np.add.at(count, edges[:, 0], 1)
		np.add.at(count, edges[:, 1], 1)
		sw = acc / count[:, None]
	# The gloves are fists: finger weights go to the hand, so a glove moves with his wrist and never crumples.
	pre = next(b.name for b in arm.data.bones if b.name.endswith("Hips"))[:-4]
	for side in ("Left", "Right"):
		hand = pre + side + "Hand"
		if hand not in names:
			continue
		fingers = [k for k, n in enumerate(names) if n.startswith(hand) and n != hand]
		sw[:, names.index(hand)] += sw[:, fingers].sum(1)
		sw[:, fingers] = 0
	# Four bones a vertex, as Godot skins them.
	keep = np.argsort(-sw, axis=1)[:, :4]
	top = np.take_along_axis(sw, keep, 1)
	top /= np.maximum(top.sum(1, keepdims=True), 1e-6)
	return names, keep, top


def barycentric(p, a, b, c):
	v0, v1, v2 = b - a, c - a, p - a
	d00, d01, d11 = v0 @ v0, v0 @ v1, v1 @ v1
	d20, d21 = v2 @ v0, v2 @ v1
	den = d00 * d11 - d01 * d01
	if abs(den) < 1e-14:
		return np.array([1.0, 0.0, 0.0])
	v = (d11 * d20 - d01 * d21) / den
	w = (d00 * d21 - d01 * d20) / den
	bary = np.clip(np.array([1.0 - v - w, v, w]), 0, 1)
	return bary / bary.sum()


def unpose(arm, suit, names, keep, top) -> None:
	"""The suit was fitted to the posed arms: take it back to the rest pose with its own weights."""
	deltas = np.zeros((len(names), 4, 4))
	for i, n in enumerate(names):
		pb = arm.pose.bones.get(n)
		deltas[i] = np.array(arm.matrix_world @ pb.matrix @ arm.data.bones[n].matrix_local.inverted() @ arm.matrix_world.inverted()) if pb else np.eye(4)
	blend = np.einsum("vk,vkij->vij", top, deltas[keep])
	co = verts(suit)
	homo = np.concatenate([co, np.ones((len(co), 1))], 1)
	rest = np.einsum("vij,vj->vi", np.linalg.inv(blend), homo)[:, :3]
	suit.data.vertices.foreach_set("co", rest.ravel())
	suit.data.update()


def bind(arm, suit, names, keep, top) -> None:
	for n in names:
		suit.vertex_groups.new(name=n)
	for v in range(len(keep)):
		for k in range(4):
			if top[v, k] > 1e-4:
				suit.vertex_groups[int(keep[v, k])].add([v], float(top[v, k]), "REPLACE")
	suit.parent = arm
	suit.matrix_parent_inverse = arm.matrix_world.inverted()
	mod = suit.modifiers.new("Armature", "ARMATURE")
	mod.object = arm


def trim_collar(suit, arm, pre: str) -> None:
	"""The collar's ragged top (Tripo capped the neck hole) goes: the collar stands COLLAR_TRIM up his neck."""
	neck = (arm.matrix_world @ arm.data.bones[pre + "Neck"].head_local).z
	head = (arm.matrix_world @ arm.data.bones[pre + "Head"].head_local).z
	cut = neck + COLLAR_TRIM * (head - neck)
	co = verts(suit)
	import bmesh
	bm = bmesh.new()
	bm.from_mesh(suit.data)
	bm.faces.ensure_lookup_table()
	bmesh.ops.delete(bm, geom=[f for f in bm.faces if any(co[v.index][2] > cut for v in f.verts)], context="FACES")
	bm.to_mesh(suit.data)
	bm.free()
	print("COLLAR TRIMMED AT", cut)


def push_out(body, suit) -> None:
	"""The suit goes on over his (posed) body: no part of it inside him or closer than MIN_GAP. The push is fitted in
	broad, smooth rounds (each round's push blurred over FIT_BLUR edge rings), so a plate and the cloth under it move
	as one piece and the armour keeps its relief; a last small snap catches what's left."""
	posed = evaluated_verts(body)
	tris = [tuple(p.vertices) for p in body.data.polygons]
	tree = BVHTree.FromPolygons([Vector(v) for v in posed], tris)
	edges = np.array([tuple(e.vertices) for e in suit.data.edges])
	co = verts(suit)
	degree = np.ones(len(co))
	np.add.at(degree, edges[:, 0], 1)
	np.add.at(degree, edges[:, 1], 1)

	def needed(points):
		need = np.zeros_like(points)
		for i, c in enumerate(points):
			hit, normal, _face, _dist = tree.find_nearest(Vector(c), PUSH_REACH)
			if hit is not None:
				gap = (Vector(c) - hit).dot(normal)
				if gap < MIN_GAP:
					need[i] = np.array(normal) * (MIN_GAP - gap)
		return need

	for round_number in range(FIT_ROUNDS):
		need = needed(co)
		worst = float(np.linalg.norm(need, axis=1).max())
		if worst < FIT_DONE:
			break
		for _ in range(FIT_BLUR):
			acc = need.copy()
			np.add.at(acc, edges[:, 0], need[edges[:, 1]])
			np.add.at(acc, edges[:, 1], need[edges[:, 0]])
			need = acc / degree[:, None]
		co = co + need * FIT_GAIN
	need = needed(co)
	print("FIT ROUNDS", round_number + 1, "worst before snap", float(np.linalg.norm(need, axis=1).max()))
	co = co + need
	suit.data.vertices.foreach_set("co", co.ravel())
	suit.data.update()


def hide_covered(body, suit, arm, pre: str) -> None:
	"""His skin under the suit goes (it would poke through as he moves); his head and neck stay."""
	neck = (arm.matrix_world @ arm.data.bones[pre + "Neck"].head_local).z
	co = verts_world(body)
	mw = body.matrix_world.to_3x3()
	normals = [(mw @ v.normal).normalized() for v in body.data.vertices]
	suit_co = verts_world(suit)
	tree = BVHTree.FromPolygons([Vector(v) for v in suit_co], [tuple(p.vertices) for p in suit.data.polygons])
	covered = np.zeros(len(co), dtype=bool)
	for i, c in enumerate(co):
		if c[2] > neck - 0.015:
			continue
		hit = tree.ray_cast(Vector(c) + normals[i] * 1e-4, normals[i], COVER_REACH)[0]
		covered[i] = hit is not None
	# The gloves are closed fists shorter than his open hand, so his hand skin always goes.
	names = [vg.name for vg in body.vertex_groups]
	hand = [k for k, n in enumerate(names) if n.startswith(pre + "LeftHand") or n.startswith(pre + "RightHand")]
	covered |= weight_matrix(body, names)[:, hand].sum(1) > 0.5
	import bmesh
	bm = bmesh.new()
	bm.from_mesh(body.data)
	bm.faces.ensure_lookup_table()
	bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(covered[v.index] for v in f.verts)], context="FACES")
	bm.to_mesh(body.data)
	bm.free()
	print("SKIN KEPT", len(body.data.vertices), "covered", int(covered.sum()))


def main() -> None:
	args = sys.argv[sys.argv.index("--") + 1:]
	body_path, suit_path, out_path = args[:3]
	glow = args[3] if len(args) > 3 else None
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=body_path)
	for o in list(bpy.data.objects):
		if o.type == "MESH" and o.parent is None:  # the importer's bone-shape icosphere
			bpy.data.objects.remove(o, do_unlink=True)
	arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
	body = next(o for o in bpy.data.objects if o.type == "MESH")
	actions = [a for a in bpy.data.actions]
	arm.animation_data.action = None
	for track in list(arm.animation_data.nla_tracks):
		arm.animation_data.nla_tracks.remove(track)
	for pb in arm.pose.bones:
		pb.matrix_basis = Matrix.Identity(4)
	bpy.context.view_layer.update()
	front, pre = facing(arm)

	before = set(bpy.data.objects)
	bpy.ops.import_scene.gltf(filepath=suit_path)
	suit = next(o for o in bpy.data.objects if o not in before and o.type == "MESH")
	for o in bpy.data.objects:
		if o not in before and o != suit:
			bpy.data.objects.remove(o, do_unlink=True)
	suit.parent = None
	apply_all(suit)
	suit.name = suit.data.name = "outfit"
	decimate(suit)
	dress_material(suit, glow)
	place(suit, arm, pre, front)
	trim_collar(suit, arm, pre)
	match_arms(arm, body, suit, pre, front)
	push_out(body, suit)
	names, keep, top = transfer_weights(arm, body, suit)
	unpose(arm, suit, names, keep, top)
	for pb in arm.pose.bones:
		pb.matrix_basis = Matrix.Identity(4)
	bpy.context.view_layer.update()
	hide_covered(body, suit, arm, pre)
	bind(arm, suit, names, keep, top)
	# One mesh (the head's surface and the suit's): the game's rig works on a body's first mesh.
	with bpy.context.temp_override(object=suit, active_object=suit, selected_objects=[suit, body], selected_editable_objects=[suit, body]):
		bpy.ops.object.join()

	for a in actions:
		track = arm.animation_data.nla_tracks.new()
		track.name = a.name
		track.strips.new(a.name, 0, a)
	bpy.context.scene.render.fps = 30
	bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_image_format="WEBP",
		export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_skins=True,
		export_yup=True, export_apply=False)
	print("EXPORTED", out_path)


main()
