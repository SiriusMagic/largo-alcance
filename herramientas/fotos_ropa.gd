extends SceneTree
## Hoja con las fotos del ropero: xvfb-run -a godot --path . --resolution 1600x900 -s herramientas/fotos_ropa.gd -- <carpeta> <ids del vestuario...>

func _init() -> void:
	correr.call_deferred()


func correr() -> void:
	var a := OS.get_cmdline_user_args()
	var retratos := Retratos.new()
	root.add_child(retratos)
	var ids: Array = Array(a.slice(1)).map(func(id: String) -> StringName: return StringName(id if id.begins_with("=") else "ropa_" + id))
	ids = ids.map(func(id: StringName) -> StringName: return StringName(String(id).trim_prefix("=")))
	retratos.pedir(ids, Operador.TRAJE.duplicate())
	for k in 600:
		await process_frame
		if retratos.fotos.size() == ids.size():
			break
	var hoja := Image.create_empty(260 * mini(6, ids.size()), 260 * ceili(ids.size() / 6.0), false, Image.FORMAT_RGBA8)
	hoja.fill(Color("3a4046"))
	for i in ids.size():
		var foto: Image = (retratos.fotos[ids[i]] as Texture2D).get_image()
		foto.convert(Image.FORMAT_RGBA8)
		if foto.get_width() != 260:
			foto.resize(260, 260 * foto.get_height() / foto.get_width())
		hoja.blend_rect(foto, Rect2i(0, 0, 260, 260), Vector2i(i % 6, i / 6) * 260)
	hoja.save_png("%s/ropa.png" % a[0])
	quit()
