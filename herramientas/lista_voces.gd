extends SceneTree
## Escribe en salida/voces.txt lo que hay que grabar: archivo<TAB>texto


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://salida")
	var f := FileAccess.open("res://salida/voces.txt", FileAccess.WRITE)
	for t in Frases.grabadas():
		f.store_line("%s\t%s" % [Frases.archivo(t).trim_prefix("res://"), t])
	quit()
