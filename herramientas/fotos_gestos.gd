extends SceneTree
## Tiras de cada gesto en primera persona:  godot --path . --resolution 640x360 -s herramientas/fotos_gestos.gd -- carpeta lata botella …

func _init() -> void:
	correr.call_deferred()


func correr() -> void:
	var a := OS.get_cmdline_user_args()
	var camara := Camera3D.new()
	camara.fov = 64.0
	camara.near = 0.03
	root.add_child(camara)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.9, 0.5, 0)
	root.add_child(sol)
	var mundo := WorldEnvironment.new()
	mundo.environment = Environment.new()
	mundo.environment.background_mode = Environment.BG_COLOR
	mundo.environment.background_color = Color("8a96a0")
	mundo.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	mundo.environment.ambient_light_color = Color("b8c0c8")
	mundo.environment.ambient_light_energy = 0.7
	root.add_child(mundo)
	var g := Gesto.new()
	camara.add_child(g)
	g.vestir(Vestuario.DE_SERIE)
	var momentos: Array[float] = [0.12, 0.18, 0.24, 0.32, 0.42, 0.50, 0.60, 0.68, 0.76, 0.88]
	for id in a.slice(1):
		g.empezar(StringName(id))
		var hoja: Image = null
		for k in momentos.size():
			g._posar(momentos[k])
			for i in 3:
				await process_frame
			var foto := root.get_texture().get_image()
			foto.resize(480, 270)
			if hoja == null:
				hoja = Image.create(480 * 5, 270 * 2, false, foto.get_format())
			hoja.blit_rect(foto, Rect2i(0, 0, 480, 270), Vector2i(k % 5 * 480, k / 5 * 270))
		hoja.save_png("%s/g_%s.png" % [a[0], id])
	quit()
