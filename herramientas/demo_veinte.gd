extends "res://herramientas/fotos_veinte.gd"
## Tomas de video de la 0.20.0:
##   xvfb-run godot --path . --resolution 1288x580 --fixed-fps 15 --write-movie salida/x.avi -s herramientas/demo_veinte.gd -- v_pared|v_telemetro|v_mochila|v_evacua|v_apagon|v_escondido|v_ultimo


func _tiempo(s: float) -> void:
	for i in ceili(s * 15.0):
		await process_frame
		juego.vida.salud = maxf(juego.vida.salud, 96.0)
		juego.vida.sangra.clear()


func _quieto(si := true) -> void:
	for g in juego.patrullas.guardias:
		g.set_physics_process(not si)


## Dispara contra una pared de adobe hasta abrirla, con un enemigo del otro lado.
func toma_v_pared() -> void:
	await _llega(&"despejar")
	con_arma(&"fusil_viejo")
	var casa := juego.mundo.casas[1]
	var ojo := casa.to_global(Vector3(-10.5, 0, 1.6))
	ojo.y = juego.mundo.altura(ojo.x, ojo.z) + 0.1
	_parar(ojo, casa.to_global(Vector3(-3.8, 1.35, 1.2)))
	var g := juego.patrullas.guardias[0]
	var p := casa.to_global(Vector3(0.6, 0.1, 1.0))
	g.global_position = p
	g.visible = true
	juego.escuadra.sena = &"orden_sigilo"
	juego.escuadra.fuego_libre = false
	juego.hud.aviso = ""
	await _tiempo(1.0)
	juego.apuntar(true)
	await _tiempo(1.0)
	var j := juego.jugador
	var y0 := j.guinada
	var c0 := j.cabeceo
	for i in 24:
		j.guinada = y0 + sin(i * 1.9) * 0.035
		j.cabeceo = c0 + cos(i * 2.6) * 0.035
		juego.disparar()
		await _tiempo(0.16)
	juego.apuntar(false)
	j.guinada = y0
	j.cabeceo = c0
	await _tiempo(2.6)


func toma_v_telemetro() -> void:
	await _llega(&"despejar")
	poner(Vector2(-120, 420), Vector2(-170, 300), -0.04)
	await _tiempo(0.6)
	juego._cambiar_vista(Jugador.Vista.TELEMETRO)
	await _tiempo(1.0)
	juego.hud.palanca = Vector2(0.3, -1.0)
	await _tiempo(2.4)
	juego.jugador.postura = Jugador.Postura.AGACHADO
	await _tiempo(1.4)
	juego.hud.palanca = Vector2.ZERO
	juego.jugador.postura = Jugador.Postura.DE_PIE
	await _tiempo(0.8)


func toma_v_mochila() -> void:
	await _llega(&"despejar")
	var inv := juego.inventario
	inv.espaldar.objetos[0] = Objeto.nuevo(&"mochila_expedicion")
	inv.ajustar_chaleco()
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	juego._abrir_mochila(null)
	var p := juego.pantalla_mochila
	await _tiempo(0.4)
	p.corrido[&"equipo"] = p._puntos[&"mochila"]
	await _tiempo(0.6)
	for id: StringName in [&"carabina", &"placa_ceramica", &"granada", &"visor_mano", &"granada_humo", &"botiquin", &"cargador", &"bengala"]:
		inv.mochila.guardar(Objeto.nuevo(id).completar())
		p.queue_redraw()
		await _tiempo(0.35)
	await _tiempo(1.2)
	juego._cerrar_mochila() if juego.has_method("_cerrar_mochila") else p.cerrar()
	await _tiempo(0.4)
	juego.hud.abrir_rueda(&"armas")
	await _tiempo(0.8)
	for op in juego.hud._ops:
		if String(op.id).begins_with("guardada"):
			juego.hud._op = op.id
	await _tiempo(0.8)
	juego.hud._elegir_op()
	await _tiempo(2.0)


func _entra() -> Asedio:
	await llegar(&"hospital_noche", 38.0, 700.0, 23 * 60)
	Ajustes.primera = true
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await esperar(1.0)
	juego.patrullas.process_mode = Node.PROCESS_MODE_INHERIT
	var e := juego.encargo as Asedio
	e._contada = true
	e.decidido = true
	juego.hud.aviso = ""
	return e


## Los que acompañaban salen con el helicóptero, y tú cubres.
func toma_v_evacua() -> void:
	var e := await _entra()
	juego.escuadra.sena = &"orden_sigilo"
	e._pasar(Asedio.Fase.EVACUA)
	_parar(_tierra(Asedio.LZ + Vector2(-19, -10)) + Vector3(0, 0.1, 0), _tierra(Asedio.LZ) + Vector3(0, 3.4, 0))
	for i in 40:
		await process_frame
	while e.vuelo == null or e.vuelo.t < 11.0:
		e.vuelo.t = 11.0 if e.vuelo != null else 0.0
		await process_frame
	await _tiempo(16.0)
	_parar(e.hospital.to_global(Vector3(4.0, 7.0, 5.8)), _tierra(Asedio.LZ) + Vector3(0, 2.0, 0))
	await _tiempo(4.0)


func toma_v_apagon() -> void:
	var e := await _entra()
	_parar(e.hospital.to_global(Vector3(-4.0, 7.0, 5.6)), _tierra(Hospital.LUGAR + Vector2(-20, 60)))
	await _tiempo(1.6)
	e._pasar(Asedio.Fase.APAGON)
	e._bengala = 99.0
	_con_gente(e, 6, 46.0)
	for g in juego.patrullas.guardias:
		g.set_physics_process(true)
		g.linterna = true
	await _tiempo(3.0)
	if not juego.nocturna:
		juego.alternar_nocturna()
	await _tiempo(3.6)
	if juego.nocturna:
		juego.alternar_nocturna()
	juego.patrullas.lanzar_bengala(_tierra(Hospital.LUGAR + Vector2(-20, 50)))
	await _tiempo(4.5)


func toma_v_escondido() -> void:
	var e := await _entra()
	e.hospital.apagar()
	e._pasar(Asedio.Fase.SILENCIO)
	e._quedan = 6
	e._saldra = 99.0
	e._bengala = 99.0
	var p: Vector3 = e.escondites[5][0]
	_parar(p + Vector3(0, 0.3, 0), _tierra(Hospital.LUGAR) + Vector3(0, 1.6, 0))
	juego.jugador.postura = Jugador.Postura.ACOSTADO
	juego.hud._bajar_dedo(5, juego.hud._centro(&"acostarse"))
	await _tiempo(3.6)
	juego.hud._levantar_dedo(5)
	var yo := juego.jugador.global_position
	var a := juego.jugador.guinada
	var de := yo + Vector3(-sin(a), 0, -cos(a)) * 13.0
	var lado := Vector3(cos(a), 0, -sin(a))
	for k in 2:
		var q := de - lado * (9.0 + k * 5.0)
		e._quedan = 5
		var g := e._nace(Vector2(q.x, q.z))
		var f := de + lado * 30.0
		g.ruta = PackedVector2Array([Vector2(f.x, f.z), Vector2(q.x, q.z)])
		g._tramo = 0
		g.linterna = true
	await _tiempo(8.0)


func toma_v_ultimo() -> void:
	var e := await _entra()
	e.hospital.apagar()
	e.civiles.clear()
	e.a_salvo = 12
	e._pasar(Asedio.Fase.SILENCIO)
	e._quedan = 1
	e._saldra = 99.0
	_parar(_tierra(Hospital.LUGAR + Vector2(-8, 24)) + Vector3(0, 0.1, 0), _tierra(Hospital.LUGAR + Vector2(-20, 70)) + Vector3(0, 1.0, 0))
	var yo := juego.jugador.global_position
	var a := juego.jugador.guinada
	var q := yo + Vector3(-sin(a), 0, -cos(a)) * 14.0
	e._nace(Vector2(q.x, q.z))
	juego.alternar_nocturna()
	await _tiempo(4.0)
	var u := e.ultimo
	if is_instance_valid(u):
		u.global_position += (u.global_position - yo).normalized() * 175.0
	await _tiempo(4.0)
