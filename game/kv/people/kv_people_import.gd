@tool
extends EditorScenePostImport
## A person's file comes without materials of its own: KvBody puts skin, cloth and hair on. Left in, they cost loading
## time, and the engine could lock itself up over them (D-1831, see KvShaders).


func _post_import(scene: Node) -> Object:
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			m.mesh.surface_set_material(i, null)
	return scene
