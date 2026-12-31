extends SceneTree
## Los retratos de la foto de papel, tal como salen del estudio, uno al lado del otro.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . -s herramientas/estudio_retratos.gd

func _initialize() -> void:
	var van := [GenteDelLugar.BUSCADO[&"valle"].aspecto, GenteDelLugar.BUSCADO[&"selva"].aspecto]
	var v := []
	for a: Dictionary in van:
		v.append(FotoPapel.estudio(a))
		root.add_child(v[-1])
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var hoja := Image.create_empty(FotoPapel.RETRATO.x * v.size(), FotoPapel.RETRATO.y, false, Image.FORMAT_RGBA8)
	for i in v.size():
		var im: Image = v[i].get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		hoja.blit_rect(im, Rect2i(Vector2i.ZERO, FotoPapel.RETRATO), Vector2i(i * FotoPapel.RETRATO.x, 0))
	hoja.save_png("res://salida/retratos.png")
	quit()
