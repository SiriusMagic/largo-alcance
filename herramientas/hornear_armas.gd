extends SceneTree
## Hornea los modelos de Forja en modelos/armas:  godot --headless --path . -s herramientas/hornear_armas.gd [-- ids...]
## Hay que correrlo cada vez que cambie juego/forja.gd o juego/perfil.gd.

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://modelos/armas")
	var ids: Array = OS.get_cmdline_user_args()
	if ids.is_empty():
		ids = Forja.todas() + Miras.MODELOS
	for id: String in ids:
		var e := Forja.hornear(StringName(id))
		var error := ResourceSaver.save(e, "res://modelos/armas/%s.scn" % id, ResourceSaver.FLAG_COMPRESS)
		var n := e.instantiate()
		var k := 0
		for p: MeshInstance3D in n.get_children():
			k += p.mesh.get_faces().size() / 3
		print("%s: %s, %d triángulos, %d piezas, %d KB" % [id, error_string(error), k, n.get_child_count(), FileAccess.get_file_as_bytes("res://modelos/armas/%s.scn" % id).size() / 1024])
		n.free()
	quit()
