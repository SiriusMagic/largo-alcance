extends "res://herramientas/demo_tienda.gd"
## Cuánto cuesta dibujar el paisaje: triángulos y llamadas de dibujo desde sitios fijos, en cada calidad.
##   xvfb-run godot --path . --fixed-fps 30 -s herramientas/medir.gd -- valle|selva|nieve [q0 q1 q2 q3] [partes] [foto]

const SITIOS := {
	&"valle": [["Mirador", Vector2(0, 1080), Vector2(-60, 400)], ["Cauce", Vector2(-70, 640), Vector2(-150, 200)], ["Ladera", Vector2(230, 420), Vector2(-120, 60)], ["Aldea", Vector2(-110, 300), Vector2(-190, 120)], ["Escombros", Vector2(262, 172), Vector2(224, 126)], ["Adentro", Vector2(523, 729), Vector2(222, 135)]],
	&"selva": [["Claro", Vector2(0, 1088), Vector2(-20, 470)], ["Bosque", Vector2(38, 700), Vector2(-20, 470)], ["Río", Vector2(-165, 610), Vector2(-150, 300)], ["Campamento", Vector2(-20, 500), Vector2(-20, 400)]],
	&"nieve": [["Claro", Vector2(0, 1088), Vector2(-40, 420)], ["Pinar", Vector2(60, 1500), Vector2(-40, 420)], ["Lago", Vector2(40, 830), Vector2(-40, 420)], ["Puesto", Vector2(-40, 480), Vector2(-40, 380)]],
	&"abierto": [["Llegada", Vector2(-420, 1005), Vector2(-260, 520)], ["Loma", Vector2(-161, 230), Vector2(150, 50)], ["Aldea", Vector2(100, 110), Vector2(150, 50)], ["Cauce", Vector2(330, 120), Vector2(400, -540)], ["Fuerte", Vector2(-190, -590), Vector2(150, 50)], ["Pinar", Vector2(-560, 330), Vector2(-890, 440)]]}


func medir() -> Array:
	var vp := root.get_viewport_rid()
	for i in 4:
		await process_frame
	var tri := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	var lla := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	return [tri, lla]


func correr() -> void:
	var que := OS.get_cmdline_user_args()
	var mapa: StringName = &"selva" if "selva" in que else (&"nieve" if "nieve" in que else (&"abierto" if "abierto" in que else &"valle"))
	DirAccess.make_dir_recursive_absolute("res://salida")
	seed(4)
	Ajustes.leer()
	var c := Campana.new()
	c.lluvia = false
	c.operacion = {&"selva": &"selva_rio", &"nieve": &"nieve_puesto", &"valle": &"despejar", &"abierto": &"territorio"}[mapa]
	c.minutos = 11 * 60
	Principal.campana = c
	Principal.en_base = false
	Principal.con_guardias = mapa == &"abierto"
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	await process_frame
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	juego.clima.fijo = true
	if is_instance_valid(juego.escuadra):
		juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
		juego.escuadra.hide()
	juego.fauna.hide()
	juego.hud.hide()
	if mapa == &"abierto":
		if "cpu" in que:
			await _cpu_abierto()
		else:
			await _abierto("todo" in que)
		quit()
		return
	if "tiempos" in que:
		await _tiempos(mapa)
		quit()
		return
	if "cpu" in que:
		await _cpu()
		quit()
		return
	var pedidas := range(4).filter(func(k: int) -> bool: return "q%d" % k in que)
	for q: int in (pedidas if not pedidas.is_empty() else range(4)):
		Ajustes.graficos = q
		juego.aplicar_ajustes()
		for s: Array in SITIOS[mapa].filter(func(x: Array) -> bool: return (not "claro" in que or x[0] in ["Claro", "Cauce"]) and (not "ruinas" in que or x[0] in ["Mirador", "Escombros", "Adentro"])):
			poner(s[1], s[2], -0.04)
			await esperar(0.8)
			poner(s[1], s[2], -0.04)
			var m: Array = await medir()
			var t0 := Time.get_ticks_usec()
			for i in 5:
				await process_frame
			print("MEDIDA|%s|%s|%s|%d|%d|%.0f ms" % [mapa, Ajustes.GRAFICOS[q][0], s[0], m[0], m[1], (Time.get_ticks_usec() - t0) / 5000.0])
			if "foto" in que:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://salida/%s_%s_%s_%d.png" % [ProjectSettings.get_setting("application/config/version"), mapa, s[0], q])
			if "partes" in que and q == 2:
				_partes(m)
				for tipo: Array in _grupos().filter(func(g: Array) -> bool: return not "ruinas" in que or g[0] == "ruinas"):
					for n: Node3D in tipo[1]:
						n.set_meta(&"antes", n.visible)
						n.hide()
					var sin: Array = await medir()
					for n: Node3D in tipo[1]:
						n.visible = n.get_meta(&"antes")
					print("   PARTE|%s|%s|%d|%d" % [s[0], tipo[0], m[0] - sin[0], m[1] - sin[1]])
	quit()


## El territorio con sectores y enemigos dormidos, o (`todo`) con los cien sectores puestos y los 125 despiertos.
func _abierto(todo: bool) -> void:
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await esperar(0.6)
	var s := juego.mundo.abierto.sectores
	var d := juego.patrullas.dormidos
	s.todo_puesto = todo
	d.todos_despiertos = todo
	for q: int in ([0, 2] if not "q0" in OS.get_cmdline_user_args() else [0]):
		Ajustes.graficos = q
		juego.aplicar_ajustes()
		for l: Array in SITIOS[&"abierto"]:
			poner(l[1], l[2], -0.04)
			for i in 900:
				await physics_frame
				var falta := s.hay.values().any(func(x: Sectores.Sector) -> bool: return x.va != Sectores.Va.PUESTO) or (todo and (s.hay.size() < 100 or d.fichas.any(func(f: Dormidos.Ficha) -> bool: return not f.despierto)))
				if i > 30 and not falta:
					break
			poner(l[1], l[2], -0.04)
			juego.vida.salud = 100.0
			var m: Array = await medir()
			var t0 := Time.get_ticks_usec()
			var cpu := 0.0
			for i in 8:
				await process_frame
				cpu += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			print("ABIERTO|%s|%s|%s|%d tri|%d llam|%.0f ms cuadro|%.1f ms física|%d despiertos|%d sectores|%d nodos|%.0f MB|%.0f MB de video" % ["todo" if todo else "sectores", Ajustes.GRAFICOS[q][0], l[0], m[0], m[1], (Time.get_ticks_usec() - t0) / 8000.0, cpu / 8.0, d.despiertos(), s.cuenta().sectores,
				Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


## Milisegundos por cuadro que cuestan los enemigos: con 125 despiertos y con los lejanos dormidos. Desde cuatro sitios.
func _cpu_abierto() -> void:
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await esperar(0.5)
	Ajustes.graficos = 0
	juego.aplicar_ajustes()
	var p := juego.patrullas
	for todos: bool in [false, true]:
		p.dormidos.todos_despiertos = todos
		for l: Array in SITIOS[&"abierto"].slice(0, 4):
			poner(l[1], l[2], -0.04)
			for i in 90:
				await physics_frame
			juego.vida.salud = 100.0
			for g in p.guardias:
				if g.estado == Guardia.Estado.PATRULLA:
					g.detallar(10.0, true)
			var t0 := Time.get_ticks_usec()
			for i in 240:
				p.avanzar(1.0 / 60.0)
			print("CPU|%s|%s|%.2f ms por cuadro|%d despiertos" % ["125 despiertos" if todos else "con dormidos", l[0], (Time.get_ticks_usec() - t0) / 240000.0, p.dormidos.despiertos()])


## Qué parte del cuadro se va en las fotos de los árboles, el pasto y lo demás. Dibujando sin tarjeta gráfica:
## exagera lo que cuesta cada píxel, así que sirve para comparar y no para saber los cuadros por segundo de un teléfono.
func _tiempos(mapa: StringName) -> void:
	Ajustes.graficos = 2
	juego.aplicar_ajustes()
	var s: Array = SITIOS[mapa][0 if mapa == &"selva" else 1]
	poner(s[1], s[2], -0.04)
	await esperar(1.0)
	juego.process_mode = Node.PROCESS_MODE_DISABLED
	var fotos: Array = juego.mundo.get("_fotos") if juego.mundo.get("_fotos") != null else []
	var rocas: Array = juego.mundo.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D and n.material_override != null and n.material_override == juego.mundo.get("_material_roca"))
	for caso: Array in [["todo", []], ["sin fotos", fotos], ["sin pasto", [juego.mundo.cesped]], ["sin rocas", rocas], ["todo", []]]:
		for n: Node3D in caso[1]:
			n.hide()
		await process_frame
		await process_frame
		var t0 := Time.get_ticks_usec()
		for i in 12:
			await process_frame
		print("TIEMPO|%s|%s|%.0f ms" % [mapa, caso[0], (Time.get_ticks_usec() - t0) / 12000.0])
		for n: Node3D in caso[1]:
			n.show()


## Lo que tarda el procesador: animales y pasto mientras caminas a 5 m/s en ALTA.
func _cpu() -> void:
	Ajustes.graficos = 2
	juego.aplicar_ajustes()
	juego.set_physics_process(false)
	var suma := 0
	for i in 600:
		var t0 := Time.get_ticks_usec()
		juego.fauna.avanzar(1.0 / 60.0)
		suma += Time.get_ticks_usec() - t0
	print("CPU|animales|%.0f us por cuadro" % (suma / 600.0))
	var yo := juego.jugador.global_position
	for i in 60:
		juego.mundo.cesped.seguir(yo)
	suma = 0
	var peor := 0
	for i in 1200:
		yo.z -= 5.0 / 60.0
		var t0 := Time.get_ticks_usec()
		juego.mundo.cesped.seguir(yo)
		var va := Time.get_ticks_usec() - t0
		suma += va
		peor = maxi(peor, va)
	print("CPU|pasto|%.0f us por cuadro, el peor %.1f ms" % [suma / 1200.0, peor / 1000.0])


func _partes(_m: Array) -> void:
	pass


## Los nodos del mundo, juntos por la malla que repiten.
func _grupos() -> Array:
	var por := {}
	for n in juego.mundo.get_children():
		if n is VisualInstance3D:
			var clave := "suelto"
			if n.has_meta(&"ruina"):
				clave = "ruinas"
			elif n is MultiMeshInstance3D and n.multimesh.mesh != null:
				clave = "multi %d tri" % (n.multimesh.mesh.get_faces().size() / 3)
			elif n is MeshInstance3D:
				clave = "malla"
			if not por.has(clave):
				por[clave] = []
			por[clave].append(n)
		elif n is Node3D and n.find_children("*", "VisualInstance3D", true, false).size() > 0:
			por["casas"] = por.get("casas", []) + [n]
	var hecho: Array = []
	for k: String in por:
		hecho.append([k, por[k]])
	return hecho
