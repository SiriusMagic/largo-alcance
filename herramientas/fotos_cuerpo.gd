extends SceneTree
## El operador entero, de frente, de costado y caminando: ... -s herramientas/fotos_cuerpo.gd -- <carpeta> ranura=id ranura=id ...

func _init() -> void:
	correr.call_deferred()


func correr() -> void:
	var a := OS.get_cmdline_user_args()
	var t := Operador.TRAJE.duplicate()
	for par in a.slice(1):
		t[StringName(par.get_slice("=", 0))] = StringName(par.get_slice("=", 1))
	var mundo := Node3D.new()
	root.add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 0.5, 0)
	sol.light_energy = 1.3
	mundo.add_child(sol)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("9aa3aa")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.78, 0.82)
	mundo.add_child(we)
	var camara := Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 2.1
	camara.position = Vector3(0, 0.95, 5)
	mundo.add_child(camara)
	var todos: Array = []
	for i in 4:
		var o := Operador.new()
		o.traje = t
		mundo.add_child(o)
		o.position.x = -1.45 + i * 0.95
		o.rotation.y = [PI, PI + 1.35, PI + 0.6, PI + 0.9][i]
		if i < 2:
			o.posar(true)
		else:
			o.arma = &"manos" if i == 3 else &"rifle"
			o.alzada = i == 2
		todos.append(o)
	for k in 34:
		(todos[2] as Operador).animar(0.0, 0.03, 1)
		(todos[3] as Operador).animar(4.5, 0.03, 0)
		await process_frame
	root.get_texture().get_image().save_png("%s/cuerpo.png" % a[0])
	quit()
