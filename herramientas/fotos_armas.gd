extends SceneTree
## Hojas para mirar los modelos: xvfb-run -a godot --path . --resolution 1600x900 -s herramientas/fotos_armas.gd -- <carpeta> <qué> [ids...]
## qué: catalogo (la foto de la tienda, grande) o mano (en primera persona, desde la cadera y apuntando).

func _init() -> void:
	correr.call_deferred()


func correr() -> void:
	var a := OS.get_cmdline_user_args()
	var mundo := Node3D.new()
	root.add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.9, 0.6, 0)
	sol.light_energy = 1.3
	mundo.add_child(sol)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("8d949a") if a[1] == "catalogo" else Color("9aa6ae")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.78, 0.82)
	mundo.add_child(we)
	var camara := Camera3D.new()
	mundo.add_child(camara)
	if a[1] == "catalogo":
		camara.projection = Camera3D.PROJECTION_ORTHOGONAL
		camara.size = 4.5
		camara.position = Vector3(3.6, -2.2, 6)
		var i := 0
		for id in a.slice(2):
			var base := Node3D.new()
			mundo.add_child(base)
			var dentro := Node3D.new()
			base.add_child(dentro)
			dentro.rotation_degrees = Maquetas.armar(StringName(id), id.begins_with("rifle"), dentro)
			var caja := AABB()
			var uno := true
			for n: MeshInstance3D in base.find_children("*", "MeshInstance3D", true, false):
				var t := base.global_transform.affine_inverse() * n.global_transform
				var b := t * n.mesh.get_aabb()
				caja = b if uno else caja.merge(b)
				uno = false
			var f := minf(2.2 / caja.size.x, 1.0 / caja.size.y)
			base.scale = Vector3.ONE * f
			base.position = Vector3(0.0 + (i % 3) * 2.6 + 1.0 - caja.get_center().x * f, -0.7 - (i / 3) * 1.12 - caja.get_center().y * f, 0)
			i += 1
		camara.position.x = 3.6
	else:
		camara.fov = 60
	await process_frame
	if a[1] == "catalogo":
		for k in 4:
			await process_frame
		root.get_texture().get_image().save_png("%s/armas_catalogo.png" % a[0])
		quit()
		return
	for id in a.slice(2):
		var mano := EnMano.new()
		camara.add_child(mano)
		var corta: bool = Armeria.ARMAS[StringName(id)].ranura == &"pistola"
		var t := Operador.TRAJE.duplicate()
		t.merge({&"rifle": &"rifle", &"larga": &"" if corta else StringName(id), &"pistola": StringName(id) if corta else &""}, true)
		mano.rehacer(t)
		mano.set_process(false)
		var ranura := &"pistola" if corta else &"larga"
		for k: StringName in mano._armas:
			(mano._armas[k].nodo as Node3D).visible = k == ranura
		var d: Dictionary = mano._armas[ranura]
		for modo in 2:
			camara.fov = [60.0, 42.0][modo]
			(d.nodo as Node3D).transform = Transform3D(Basis.from_euler(Vector3(0.035, 0.05, 0)), EnMano.CADERA_PISTOLA if corta else EnMano.CADERA) if modo == 0 else Transform3D(Basis(), Vector3(0, -(d.agarre.alza as float), -(d.agarre.ojo as float)))
			for k in 3:
				await process_frame
			root.get_texture().get_image().save_png("%s/mano_%s_%d.png" % [a[0], id, modo])
		mano.free()
	quit()
