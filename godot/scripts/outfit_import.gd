@tool
extends EditorScenePostImport
## Import script for the outfit GLBs from tools/fit_outfit.py (set as import_script/path in each
## assets/outfits/<id>/<id>.glb.import).
##
## Godot's glTF import drops KHR_materials_specular, so the suit comes in at metallic_specular 0.5, and its navy cloth
## renders grey (42, 45, 65) where the user picked deep navy (21, 29, 55): Keywarden variant gr3b, 23 Nov 2026,
## "keep this outfit color". The suit is the material with a metallic map; the hero's own skin is left alone.

const SUIT_SPECULAR := 0.2


func _post_import(scene: Node) -> Object:
	for node in scene.find_children("*", "", true, false):
		if node is MeshInstance3D and node.mesh != null:
			for i in node.mesh.get_surface_count():
				_dress(node.mesh.surface_get_material(i))
		elif node is ImporterMeshInstance3D and node.mesh != null:
			for i in node.mesh.get_surface_count():
				_dress(node.mesh.get_surface_material(i))
	return scene


func _dress(material: Material) -> void:
	var suit := material as StandardMaterial3D
	if suit != null and suit.metallic_texture != null:
		suit.metallic_specular = SUIT_SPECULAR
