extends "res://herramientas/fotos_ruedas.gd"
## Capturas del apoyo con misiles de la 0.42.0: -- tableta luz


func toma_tableta() -> void:
	await _alla(-440, 1052, Vector2(-260, 520))
	juego.jugador.se_nota = 0.0
	juego.campana.presupuesto = 20000
	var t := juego.encargo as Territorio
	t.tableta.abrir()
	await esperar(1.0)
	t.tableta.pantalla.tocar(&"puesto_reten")
	await esperar(0.3)
	await guardar("42-misil-1-puesto")
	t.tableta.pantalla.tocar(&"apuntar_ahi")
	t.tableta.pantalla.tocar(&"mueve_e")
	await esperar(0.3)
	await guardar("42-misil-2-coordenadas")


func toma_luz() -> void:
	await _alla(-330, 700, Abierto.donde(&"reten"))
	_sin_escuadra()
	# Un sitio desde donde se vea el puesto
	var al := Abierto.donde(&"reten")
	var blanco := Vector3(al.x, juego.mundo.altura(al.x, al.y) + 1.0, al.y)
	for k in range(14, 104):
		var q := al + Vector2.from_angle(k * 0.7) * (190.0 + 12.0 * (k % 9))
		var de := Vector3(q.x, juego.mundo.altura(q.x, q.y) + 1.6, q.y)
		var eco := juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, blanco, 1))
		if eco.is_empty() or (eco.position as Vector3).distance_to(blanco) < 14.0:
			juego.jugador.global_position = de - Vector3(0, 1.5, 0)
			break
	await process_frame
	juego.jugador.se_nota = 0.0
	juego.campana.presupuesto = 20000
	var m := juego.misiles()
	var p := Abierto.donde(&"reten")
	var ojo := juego.jugador.ojos()
	var meta := Vector3(p.x, juego.mundo.altura(p.x, p.y) + 1.0, p.y)
	juego.jugador.mirar_a(meta)
	juego._cambiar_vista(Jugador.Vista.TELEMETRO)
	juego.hud._dedos[7] = &"misil_luz"
	for i in 18:
		juego.jugador.mirar_a(meta)
		await process_frame
	await guardar("42-misil-3-luz")
	for i in 220:
		juego.jugador.mirar_a(meta)
		await process_frame
		if m.falta > 0.0 and m.falta < 0.65:
			break
	juego._cambiar_vista(Jugador.Vista.VALLE)
	juego.jugador.mirar_a(m.punto + Vector3(0, 30, 0))
	await process_frame
	await guardar("42-misil-4-cae")
	for i in 30:
		juego.jugador.mirar_a(meta + Vector3(0, 6, 0))
		await process_frame
		if m.falta < 0.0:
			break
	for i in 5:
		await process_frame
	await guardar("42-misil-5-explota")
	for i in 20:
		juego.jugador.mirar_a(meta + Vector3(0, 9, 0))
		await process_frame
	await guardar("42-misil-6-humo")
