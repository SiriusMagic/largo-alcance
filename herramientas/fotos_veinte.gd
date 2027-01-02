extends "res://herramientas/fotos_diecinueve.gd"
## Capturas de la 0.20.0. Igual que las de la 0.19.0: xvfb-run ... -s herramientas/fotos_veinte.gd -- <toma> ...


func _llega(op: StringName, minutos := 10 * 60) -> void:
	await llegar(op, 38.0, 700.0, minutos)
	Ajustes.primera = true
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	juego.patrullas.set_physics_process(false)
	for g in juego.patrullas.guardias:
		g.set_physics_process(false)
		g.position.y -= 300.0
	await esperar(1.0)


## Una pared recibiendo: adobe por fuera, por dentro y con el boquete.
func toma_paredes() -> void:
	await _llega(&"despejar")
	var casa := juego.mundo.casas[1]
	var espacio := casa.get_world_3d().direct_space_state
	soltar_ojo()
	var de := casa.to_global(Vector3(-9.0, 1.6, 3.4))
	var a := casa.to_global(Vector3(-3.8, 1.3, 0.9))
	var tira := func(n: int, bala: StringName, y: float, z: float, abre: float) -> void:
		for i in n:
			var p := casa.to_global(Vector3(-20.0, y + randf_range(-abre, abre), z + randf_range(-abre, abre)))
			Muralla.seguir(espacio, p, (casa.global_basis.x).normalized(), 26.0, bala, 1)
			await physics_frame
	seed(5)
	mirar(de, a)
	await tira.call(9, &"c39", 1.5, 1.2, 0.5)
	await esperar(0.2)
	await guardar("20-pared-polvo")
	await esperar(2.0)
	await guardar("20-pared-huecos")
	await tira.call(9, &"c39", 1.5, 1.2, 0.35)
	await esperar(2.5)
	await guardar("20-pared-boquete")
	await tira.call(26, &"c39", 1.4, 0.9, 0.7)
	await esperar(2.5)
	await guardar("20-pared-rota")
	mirar(casa.to_global(Vector3(0.6, 1.6, 0.2)), a)
	await esperar(0.5)
	await guardar("20-pared-adentro")
	juego.estallar(casa.to_global(Vector3(-4.6, 0.8, -1.4)), 5.0, false)
	await esperar(3.0)
	mirar(de, a)
	await esperar(0.3)
	await guardar("20-pared-granada")


func toma_telemetro() -> void:
	await _llega(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	juego._cambiar_vista(Jugador.Vista.TELEMETRO)
	await esperar(1.0)
	await guardar("20-telemetro")
	Ajustes._poner_distribucion(Ajustes.distribucion_limpia(1))
	await esperar(0.6)
	await guardar("20-telemetro-clasica")


## La mochila sin sitios reservados y su vitrina en la tienda.
func toma_mochila() -> void:
	var b := await _en_la_base()
	var inv := juego.inventario
	inv.espaldar.objetos[0] = Objeto.nuevo(&"mochila_grande")
	inv.ajustar_chaleco()
	for id: StringName in [&"placa_ceramica", &"granada", &"granada_humo", &"visor_mano", &"carabina", &"botiquin"]:
		inv.mochila.guardar(Objeto.nuevo(id).completar())
	b.ir(&"suministros", &"comprar")
	b.categoria = &"mochilas"
	b.en_vitrina = &"mochila_grande"
	await create_timer(1.5).timeout
	await guardar("20-tienda-mochilas")


func toma_mochila_campo() -> void:
	await _llega(&"despejar")
	var inv := juego.inventario
	inv.espaldar.objetos[0] = Objeto.nuevo(&"mochila_grande")
	inv.ajustar_chaleco()
	for id: StringName in [&"placa_ceramica", &"granada", &"granada_humo", &"visor_mano", &"carabina", &"botiquin", &"cargador"]:
		inv.mochila.guardar(Objeto.nuevo(id).completar())
	juego._abrir_mochila(null)
	var p := juego.pantalla_mochila
	for k in 8:
		await process_frame
	p.corrido[&"equipo"] = p._puntos[&"mochila"]
	for k in 8:
		await process_frame
	await guardar("20-mochila")


## De la 0.38.2: el equipo de Misión imposible sin balas y con la mochila vacía, y el desglose del peso.
func toma_peso() -> void:
	await _llega(&"despejar")
	var inv := juego.inventario
	for c in inv.sitios():
		c.objetos.clear()
	for ranura: StringName in Imposible.PUESTO:
		if ranura != &"filo":
			(inv.get(ranura) as Contenedor).objetos.append(Objeto.nuevo(Imposible.PUESTO[ranura]))
	inv.ajustar_chaleco()
	for ranura: StringName in [&"arnes", &"colgada"]:
		var o := Objeto.nuevo(Imposible.ARMAS[ranura][0])
		o.montado = Imposible.ARMAS[ranura][1]
		o.tiros.clear()
		if ranura == &"arnes":
			o.mira = &"mira_525"
			o.montura = &"montura_34"
			o.bipode = &"bipode"
		(inv.get(ranura) as Contenedor).objetos.append(o)
	juego.vestir()
	juego._abrir_mochila(null)
	for k in 10:
		await process_frame
	await guardar("38-peso")


func _parar(donde: Vector3, hacia: Vector3) -> void:
	var j := juego.jugador
	j.global_position = donde
	j.velocity = Vector3.ZERO
	var v := hacia - (donde + Vector3(0, 1.6, 0))
	j.guinada = atan2(-v.x, -v.z)
	j.cabeceo = atan2(v.y, Vector2(v.x, v.z).length())


func _tierra(l: Vector2) -> Vector3:
	return Vector3(l.x, juego.mundo.altura(l.x, l.y), l.y)


func _cuesta(que: String) -> void:
	var vp := root.get_viewport_rid()
	for i in 6:
		await process_frame
	print("CUESTA %s: %d triángulos, %d llamadas, %d nodos" % [que,
		RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), get_node_count()])
