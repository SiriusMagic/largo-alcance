extends "res://herramientas/fotos_ruedas.gd"
## Capturas de los helicópteros de la 0.42.0: -- tuyo volando de_ellos rodea trae


func _el_tuyo() -> Aeronave:
	await _alla(-440, 1052, Vector2(-260, 520))
	juego.jugador.se_nota = 0.0
	var h: Aeronave = juego.volante.carros.filter(func(c: Camioneta) -> bool: return c is Aeronave)[0]
	juego.jugador.global_position = h.to_global(Vector3(4.5, 0.2, -2.0))
	juego.jugador.mirar_a(h.global_position + Vector3(0, 1.5, 0))
	return h


func toma_tuyo() -> void:
	var h: Aeronave = await _el_tuyo()
	juego.jugador.global_position = h.to_global(Vector3(9, 0.2, -10.0))
	juego.jugador.mirar_a(h.global_position + Vector3(0, 1.5, 0))
	await esperar(2.0)
	await guardar("42-heli-1-en-tierra")


func toma_volando() -> void:
	var h: Aeronave = await _el_tuyo()
	juego.inventario.salto.poner(Objeto.nuevo(&"paracaidas"), Vector2i.ZERO)
	juego.volante.subir(h)
	juego.hud._dedos[7] = &"heli_sube"
	for i in 70:
		await process_frame
	await guardar("42-heli-2-despega")
	for i in 250:
		await process_frame
		if h.alto() > 120.0:
			break
	juego.hud._dedos.erase(7)
	juego.hud.palanca = Vector2(0.25, -1)
	for i in 40:
		await process_frame
	await guardar("42-heli-3-vuela")
	juego.jugador.guinada += 2.3
	await process_frame
	await guardar("42-heli-4-de-frente")
	juego.hud.palanca = Vector2.ZERO
	juego.volante.saltar()
	for i in 6:
		await process_frame
	juego.jugador.mirar_a(h.global_position)
	await process_frame
	await guardar("42-heli-5-saltas")


func toma_rodea() -> void:
	await _alla(-440, 1052, Vector2(-260, 520))
	_sin_escuadra()
	var r := juego.patrullas.rondin
	var yo := juego.jugador.global_position
	r.nave.global_position = yo + Vector3(70, 45, -70)
	r.ve = 1.0
	r._ultimo = yo
	juego.jugador.se_nota = 30.0
	r._rodear()
	for i in 60:
		juego.vida.salud = 100.0
		juego.jugador.mirar_a(r.nave.global_position)
		await process_frame
	await guardar("42-ellos-1-rodea")
	juego.jugador.camara_de_afuera().fov = 14.0
	juego.jugador.mirar_a(r.nave.global_position)
	await guardar("42-ellos-2-cerca")


func toma_trae() -> void:
	await _alla(-440, 1052, Vector2(-260, 520))
	_sin_escuadra()
	juego.jugador.se_nota = 0.0
	var r := juego.patrullas.rondin
	var yo := juego.jugador.global_position
	r.nave.global_position = yo + Vector3(150, 45, -150)
	r._t = 500.0
	r.llamar(yo)
	r._claro = Aeronave.claro(juego, yo, r.nave.global_position, 34.0)
	for i in 400:
		juego.vida.salud = 100.0
		juego.jugador.mirar_a(r.nave.global_position + Vector3(0, 1, 0))
		await process_frame
		if r._bajan >= 3:
			break
	await guardar("42-ellos-3-trae")
	r.nave.motor = 0.0
	for i in 200:
		juego.vida.salud = 100.0
		juego.jugador.mirar_a(r.nave.global_position + Vector3(0, 1, 0))
		await process_frame
		if r.hace == Rondin.Hace.FUERA:
			break
	await process_frame
	await guardar("42-ellos-4-estalla")
