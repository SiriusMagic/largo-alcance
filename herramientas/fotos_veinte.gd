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


## La noche del hospital, momento por momento.
func _en_la_noche(nombre: String, prepara: Callable) -> void:
	await llegar(&"hospital_noche", 38.0, 700.0, 23 * 60)
	Ajustes.primera = true
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await esperar(1.0)
	await prepara.call(juego.encargo as Asedio)
	juego.vida.salud = 100.0
	juego.vida.sangra.clear()
	juego.hud.aviso = ""
	await esperar(0.2)
	await guardar(nombre)


func _parar(donde: Vector3, hacia: Vector3) -> void:
	var j := juego.jugador
	j.global_position = donde
	j.velocity = Vector3.ZERO
	var v := hacia - (donde + Vector3(0, 1.6, 0))
	j.guinada = atan2(-v.x, -v.z)
	j.cabeceo = atan2(v.y, Vector2(v.x, v.z).length())


func _tierra(l: Vector2) -> Vector3:
	return Vector3(l.x, juego.mundo.altura(l.x, l.y), l.y)


func toma_noche_evacua() -> void:
	await _en_la_noche("20-noche-1-evacuacion", func(e: Asedio) -> void:
		e.decidido = true
		e._contada = true
		juego.escuadra.metas[&"medico_campo"] = e._pie_de_rampa() if is_instance_valid(juego.escuadra) else Vector3.ZERO
		e._pasar(Asedio.Fase.EVACUA)
		var p := _tierra(Asedio.LZ + Vector2(-17, -9))
		_parar(p + Vector3(0, 0.1, 0), _tierra(Asedio.LZ) + Vector3(0, 2.0, 0))
		await esperar(28.0)
		juego.vida.salud = 100.0
		_parar(p + Vector3(0, 0.1, 0), _tierra(Asedio.LZ) + Vector3(-3, 2.0, 0)))


func toma_noche_radio() -> void:
	await llegar(&"hospital_noche", 38.0, 700.0, 23 * 60)
	Ajustes.primera = true
	juego.campana.escuadra = [&"observador", &"medico_campo", &"operador_radio"]
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await esperar(1.0)
	var e := juego.encargo as Asedio
	e.reloj = 7.0
	e.decidido = false
	await esperar(0.6)
	await guardar("20-noche-0-radio")


func _con_gente(e: Asedio, n: int, r: float) -> void:
	for g: Guardia in juego.patrullas.guardias.duplicate():
		juego.patrullas._borrar(g)
	var yo := juego.jugador.global_position
	for i in n:
		var a := juego.jugador.guinada + (i - (n - 1) * 0.5) * 0.17
		var p := yo + Vector3(-sin(a), 0, -cos(a)) * (r + (i % 3) * 6.0)
		e._quedan = n
		var g := e._nace(Vector2(p.x, p.z))
		g.linterna = i % 2 == 0
		g.set_physics_process(false)
		g.rotation.y = atan2(yo.x - p.x, yo.z - p.z) + PI + (0.35 if i % 4 == 0 else -0.25)


func toma_noche_apagon() -> void:
	await _en_la_noche("20-noche-2-linternas", func(e: Asedio) -> void:
		e.decidido = true
		e._pasar(Asedio.Fase.APAGON)
		e._quedan = 0
		var p := _tierra(Hospital.LUGAR + Vector2(-8, 24))
		_parar(p + Vector3(0, 0.1, 0), _tierra(Hospital.LUGAR + Vector2(-20, 70)) + Vector3(0, 1.0, 0))
		e._bengala = 99.0
		_con_gente(e, 5, 30.0)
		juego.patrullas.set_physics_process(false)
		await esperar(0.8))


func toma_noche_bengala() -> void:
	await _en_la_noche("20-noche-3-bengala", func(e: Asedio) -> void:
		e.decidido = true
		e._pasar(Asedio.Fase.APAGON)
		e._quedan = 0
		var p := _tierra(Hospital.LUGAR + Vector2(-8, 24))
		_parar(p + Vector3(0, 0.1, 0), _tierra(Hospital.LUGAR + Vector2(-20, 70)) + Vector3(0, 1.0, 0))
		e._bengala = 99.0
		_con_gente(e, 4, 44.0)
		juego.patrullas.set_physics_process(false)
		juego.patrullas.lanzar_bengala(p + Vector3(-9, 0, 26))
		juego.patrullas.bengala.process_mode = Node.PROCESS_MODE_ALWAYS
		juego.vida.sangra.clear()
		await esperar(3.2))


func toma_noche_escondido() -> void:
	await _en_la_noche("20-noche-4-escondido", func(e: Asedio) -> void:
		e.decidido = true
		e._pasar(Asedio.Fase.SILENCIO)
		e._quedan = 9
		e._saldra = 99.0
		var p: Vector3 = e.escondites[5][0]
		_parar(p + Vector3(0, 0.3, 0), _tierra(Hospital.LUGAR) + Vector3(0, 2.0, 0))
		juego.jugador.postura = Jugador.Postura.ACOSTADO
		e._bengala = 99.0
		await esperar(0.5)
		_con_gente(e, 3, 12.0)
		juego.hud._bajar_dedo(5, juego.hud._centro(&"acostarse"))
		await esperar(4.0)
		juego.hud._levantar_dedo(5)
		await esperar(0.4))


func toma_noche_adentro() -> void:
	await _en_la_noche("20-noche-5-adentro", func(e: Asedio) -> void:
		e.decidido = true
		_parar(e.hospital.to_global(Vector3(-1.0, 0.1, 4.6)), e.hospital.to_global(Vector3(-9.0, 0.6, -3.0)))
		await esperar(0.5)
		await guardar("20-noche-5-con-luz")
		e._pasar(Asedio.Fase.APAGON)
		e._quedan = 0
		await esperar(1.0))


func _cuesta(que: String) -> void:
	var vp := root.get_viewport_rid()
	for i in 6:
		await process_frame
	print("CUESTA %s: %d triángulos, %d llamadas, %d nodos" % [que,
		RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), get_node_count()])


## Cuánto cuesta la noche nueva al lado de Protector, desde la azotea, con todos delante.
func toma_medir_noche() -> void:
	for op: StringName in [&"hospital_noche", &"protector"]:
		await llegar(op, 38.0, 700.0, 23 * 60)
		Ajustes.primera = true
		if is_instance_valid(juego.insercion):
			juego.insercion.tiempo = 99.0
		await esperar(1.0)
		var h: Hospital = juego.encargo.hospital
		_parar(h.to_global(Vector3(-4.0, 7.0, 5.6)), _tierra(Hospital.LUGAR + Vector2(-20, 60)))
		await _cuesta("%s, sin enemigos" % op)
		var e := juego.encargo as Asedio
		if e != null:
			e.decidido = true
			e._pasar(Asedio.Fase.APAGON)
			_con_gente(e, 12, 34.0)
		else:
			var yo := juego.jugador.global_position
			for i in 20:
				var a := juego.jugador.guinada + (i - 9.5) * 0.09
				var p := yo + Vector3(-sin(a), 0, -cos(a)) * (34.0 + (i % 3) * 6.0)
				var g := juego.patrullas._nuevo(PackedVector2Array([Vector2(p.x, p.z), Vector2(p.x + 3, p.z), Vector2(p.x, p.z + 3)]), i)
				juego.patrullas.add_child(g)
				g.set_physics_process(false)
		await _cuesta("%s, con %d enemigos" % [op, 12 if e != null else 20])


## Cuánto cuesta cada enemigo con el modelo de huesos y con el simple: doce a la vista, de 0 a 12 finos.
func toma_medir_finos() -> void:
	await llegar(&"hospital_noche", 38.0, 700.0, 23 * 60)
	Ajustes.primera = true
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await esperar(1.0)
	var e := juego.encargo as Asedio
	e.decidido = true
	e.set_physics_process(false)
	_parar(_tierra(Hospital.LUGAR + Vector2(-8, 24)) + Vector3(0, 0.1, 0), _tierra(Hospital.LUGAR + Vector2(-20, 70)))
	_con_gente(e, 12, 16.0)
	juego.patrullas.set_physics_process(false)
	juego.patrullas.set_process(false)
	for n: int in [0, 5, 12]:
		for i in 12:
			var g := juego.patrullas.guardias[i]
			g.linterna = false
			g.pide_fina = i < n
			g.detallar(300.0, true)
		await _cuesta("%d finos de 12" % n)
