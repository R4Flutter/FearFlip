"""Builds the Devil's Agent (godot/assets/character/devil_agent.glb) from its Mixamo downloads: one body, every move.

blender -b -P tools/build_agent.py -- OUT.glb HEIGHT_M TOP_M name=move.fbx [name:loop=move.fbx ...]

The first file gives the body; every file must share its skeleton (they do when they come from one Mixamo upload).
A move that leaves the floor is lowered, in the air only, until its highest point is under TOP_M for a HEIGHT_M body,
and the ground it covers is taken out while it is in the air (the feet can't slide there): the game moves the body.
A :loop move (a crawl, a run) has its travel taken out evenly, and its own speed is printed: play it at (the game's
speed / that speed) and the feet don't slide.
The detail lost with the triangles is baked into a normal map, and the red cracks become the glow map.
Export stays WEBP: Godot can't read the JPEGs Blender 5.3 writes.
"""
import sys

import bpy
import numpy as np
from mathutils import Matrix

TRIS = 18000
NORMAL_SIZE = 1024
GLOW_SIZE = 1024
AIR = 0.01  # the lowest point this far off the floor (share of the body's height) = in the air
LEAP = 0.1  # a move is a leap if it gets this far off the floor
UNDER = 0.02  # spare room left under TOP_M (m)


def load(path):
    objects, actions = set(bpy.data.objects), set(bpy.data.actions)
    bpy.ops.import_scene.fbx(filepath=path)
    new = [o for o in bpy.data.objects if o not in objects]
    arm = next(o for o in new if o.type == "ARMATURE")
    mesh = next(o for o in new if o.type == "MESH")
    return arm, mesh, next(a for a in bpy.data.actions if a not in actions)


def spans(mesh, frames):
    """(lowest, highest) point of the posed body on each frame, in Blender units."""
    out = []
    for f in frames:
        bpy.context.scene.frame_set(f)
        posed = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
        data = posed.to_mesh()
        co = np.empty(len(data.vertices) * 3)
        data.vertices.foreach_get("co", co)
        world = np.array(posed.matrix_world)
        z = co.reshape(-1, 3) @ world[2, :3] + world[2, 3]
        posed.to_mesh_clear()
        out.append((z.min(), z.max()))
    return np.array(out)


def shift_point(point, by):
    point.co.y += by
    point.handle_left.y += by
    point.handle_right.y += by


def ground(name, arm, mesh, action, rest_height, height_m, top_m, loop):
    """Lowers a leap under the ceiling and takes its travel out, in the air only; a loop loses its travel evenly."""
    fps = bpy.context.scene.render.fps
    first, last = (round(f) for f in action.frame_range)
    frames = list(range(first, last + 1))
    low, top = spans(mesh, frames).T / rest_height
    print(f"AGENT {name}: {(last - first) / fps:.2f} s, top {top.max() * height_m:.2f} m")
    if low.max() < LEAP and not loop:
        return
    air = np.flatnonzero(low > AIR)
    limit = (top_m - UNDER) / height_m
    over = top > limit
    keep = min(1.0, float(np.min((limit - (top - low))[over] / low[over]))) if over.any() else 1.0
    assert keep > 0.0, "the tucked body alone is taller than the ceiling"
    hips = next(b.name for b in arm.data.bones if b.name.endswith("Hips"))
    curves = {c.array_index: c for c in action.layers[0].strips[0].channelbags[0].fcurves
            if c.data_path == f'pose.bones["{hips}"].location'}
    unit = rest_height / arm.matrix_world.to_scale()[2]  # one body height, in bone units
    axes = arm.matrix_world.to_3x3().normalized() @ arm.data.bones[hips].matrix_local.to_3x3()
    up = max(range(3), key=lambda i: abs(axes.col[i].z))
    ahead = max(range(3), key=lambda i: abs(axes.col[i].y))
    sign = 1.0 if axes.col[up].z > 0 else -1.0
    travel = curves[ahead].evaluate(last) - curves[ahead].evaluate(first)
    if loop:
        for point in curves[ahead].keyframe_points:
            shift_point(point, -travel * (point.co.x - first) / (last - first))
        curves[ahead].update()
        print(f"AGENT {name}: loop, {abs(travel) / unit * height_m / ((last - first) / fps):.2f} m/s of its own, "
                f"lowest {low.min() * height_m * 100:.1f} cm")
        return
    start, end = frames[air[0]], frames[air[-1]]
    for point in curves[up].keyframe_points:
        i = int(np.clip(round(point.co.x) - first, 0, len(frames) - 1))
        shift_point(point, -sign * (1.0 - keep) * max(low[i], 0.0) * unit)
    for point in curves[ahead].keyframe_points:
        shift_point(point, -travel * float(np.clip((point.co.x - start) / max(end - start, 1), 0.0, 1.0)))
    for i in (up, ahead):
        curves[i].update()
    low, top = spans(mesh, frames).T / rest_height
    print(f"AGENT {name}: in the air {(start - first) / fps:.2f}-{(end - first) / fps:.2f} s, lift kept {keep:.2f}, "
            f"{abs(travel) / unit * height_m:.2f} m of travel out, top now {top.max() * height_m:.2f} m, "
            f"lowest {low.min() * height_m * 100:.1f} cm")
    assert top.max() * height_m <= top_m, "still through the ceiling"


def to_metres(arm, body, actions, rest_height, height_m):
    """Mixamo's 0.01 and 100 object scales and its quarter turn go into the rig itself, at HEIGHT_M tall: Godot reads a
    skinned mesh's own size, not its parents'. Turning the rest pose leaves the moves alone; scaling it doesn't."""
    arm.data.pose_position = "REST"
    arm.matrix_world = Matrix.Scale(height_m / rest_height, 4) @ arm.matrix_world
    bpy.context.view_layer.update()
    scale = arm.matrix_world.to_scale()[0]
    pick(body)
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    pick(body, arm)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    body.parent = arm
    for action in actions:
        for curve in action.layers[0].strips[0].channelbags[0].fcurves:
            if curve.data_path.endswith(".location"):
                for point in curve.keyframe_points:
                    point.co.y *= scale
                    point.handle_left.y *= scale
                    point.handle_right.y *= scale
                curve.update()
    z = [v.co.z for v in body.data.vertices]
    print(f"AGENT stands {max(z) - min(z):.3f} m tall, its feet at {min(z):.3f} m")


def pick(obj, *others):
    bpy.ops.object.select_all(action="DESELECT")
    for o in (obj, *others):
        o.select_set(True)
    bpy.context.view_layer.objects.active = obj


def image_node(nodes, image):
    node = nodes.new("ShaderNodeTexImage")
    node.image = image
    return node


def glow_map(colour):
    """The saturated reds of the painted skin, the rest black."""
    small = colour.copy()
    small.scale(GLOW_SIZE, GLOW_SIZE)
    px = np.empty(GLOW_SIZE * GLOW_SIZE * 4, np.float32)
    small.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    red = px[:, 0] - np.maximum(px[:, 1], px[:, 2])
    mask = np.clip((red - 0.22) / 0.3, 0.0, 1.0)
    out = np.ones_like(px)
    out[:, 0], out[:, 1], out[:, 2] = mask, mask * 0.08, mask * 0.05
    image = bpy.data.images.new("agent_glow", GLOW_SIZE, GLOW_SIZE)
    image.pixels.foreach_set(out.ravel())
    image.pack()
    bpy.data.images.remove(small)
    print(f"AGENT glow covers {100.0 * (mask > 0.1).mean():.1f}% of the skin texture")
    return image


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out, height_m, top_m = args[0], float(args[1]), float(args[2])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    arm = body = None
    rest_height = 0.0
    moves = []
    for pair in args[3:]:
        name, path = pair.split("=", 1)
        loop = name.endswith(":loop")
        name = name.removesuffix(":loop")
        its_arm, its_mesh, action = load(path)
        action.name = name
        if arm is None:
            arm, body = its_arm, its_mesh
            co = np.array([body.matrix_world @ v.co for v in body.data.vertices])
            rest_height = float(np.ptp(co[:, 2]))
        else:
            bones = {b.name: b.head_local for b in arm.data.bones}
            same = all(b.name in bones and (b.head_local - bones[b.name]).length < 0.01 for b in its_arm.data.bones)
            assert same, f"{path} has another skeleton: download it for the same Mixamo character"
        ground(name, its_arm, its_mesh, action, rest_height, height_m, top_m, loop)
        moves.append((name, action))
        if its_arm is not arm:
            bpy.data.objects.remove(its_mesh)
            bpy.data.objects.remove(its_arm)

    arm.animation_data.action = None  # it would animate the rig while its transforms are applied
    to_metres(arm, body, [action for _, action in moves], rest_height, height_m)
    body.name = "Agent"
    detailed = body.copy()
    detailed.data = body.data.copy()
    scene.collection.objects.link(detailed)
    pick(body)
    cut = body.modifiers.new("cut", "DECIMATE")
    body.data.calc_loop_triangles()
    cut.ratio = min(1.0, TRIS / len(body.data.loop_triangles))
    cut.use_collapse_triangulate = True
    bpy.ops.object.modifier_move_to_index(modifier="cut", index=0)
    bpy.ops.object.modifier_apply(modifier="cut")
    bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
    bpy.ops.object.shade_smooth()
    body.data.calc_loop_triangles()
    print(f"AGENT body: {len(body.data.loop_triangles)} triangles")

    colour = next(i for i in bpy.data.images if i.size[0] > 0)
    material = bpy.data.materials.new("agent")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Roughness"].default_value = 0.72
    normal = image_node(nodes, bpy.data.images.new("agent_normal", NORMAL_SIZE, NORMAL_SIZE, is_data=True))
    body.data.materials.clear()
    body.data.materials.append(material)
    nodes.active = normal
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 8
    pick(body, detailed)
    size = max(body.dimensions)
    bpy.ops.object.bake(type="NORMAL", use_selected_to_active=True, cage_extrusion=size * 0.01,
            max_ray_distance=size * 0.02, margin=8)
    normal.image.pack()
    bpy.data.objects.remove(detailed)

    links.new(image_node(nodes, colour).outputs["Color"], shader.inputs["Base Color"])
    bump = nodes.new("ShaderNodeNormalMap")
    links.new(normal.outputs["Color"], bump.inputs["Color"])
    links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    links.new(image_node(nodes, glow_map(colour)).outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 1.0

    arm.data.pose_position = "POSE"
    for name, action in moves:
        track = arm.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, round(action.frame_range[0]), action)
        strip.action_slot = action.slots[0]
    pick(body, arm)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_image_format="WEBP",
            export_image_quality=90, export_animation_mode="NLA_TRACKS")
    print("AGENT wrote", out)


main()
