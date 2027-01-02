extends "res://herramientas/fotos_treinta_y_cinco.gd"
## Capturas de la 0.41.0 jugando: -- moto cuatro patrulla noche
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 2576x1159 --fixed-fps 10 -s herramientas/fotos_ruedas.gd -- <toma> ...


func _por_el_camino(c: Camioneta, de: StringName, a: StringName, desde: int, segundos: float) -> void:
	var camino := Motorizadas.tramo_entre(de, a)
	c._apoyar(Vector3(camino[desde].x, 0, camino[desde].y), Vector3(camino[desde + 1].x - camino[desde].x, 0, camino[desde + 1].y - camino[desde].y))
	juego.volante.subir(c)
	var i := desde + 1
	for q in int(segundos * 10.0):
		for z in 6:
			while i < camino.size() - 1 and Vector2(c.global_position.x, c.global_position.z).distance_to(camino[i]) < 7.0:
				i += 1
		var va := Vector2(-c.global_basis.z.x, -c.global_basis.z.z).normalized()
		juego.hud.palanca = Vector2(clampf(va.angle_to(camino[i] - Vector2(c.global_position.x, c.global_position.z)) * 2.5, -1, 1), -1.0)
		await process_frame
	juego.jugador.guinada = c.global_rotation.y


func toma_moto() -> void:
	await _alla(-420, 1005, Vector2(-260, 520))
	juego.jugador.se_nota = 0.0
	var c: Camioneta = juego.volante.carros.filter(func(x: Camioneta) -> bool: return x.clase == &"moto")[0]
	juego.jugador.global_position = c.to_global(Vector3(2.2, 0.2, 3.0))
	juego.jugador.mirar_a(c.global_position + Vector3(0, 0.4, 0))
	await esperar(2.0)
	await guardar("41-moto-1-parada")
	await _por_el_camino(c, &"claro0", &"reten", 2, 5.0)
	await guardar("41-moto-2-andando")
	juego.jugador.guinada += 1.9
	await process_frame
	await guardar("41-moto-3-de-lado")


func toma_cuatro() -> void:
	await _alla(-20, 812, Vector2(-260, 520))
	juego.jugador.se_nota = 0.0
	var c: Camioneta = juego.volante.carros.filter(func(x: Camioneta) -> bool: return x.clase == &"cuatro")[0]
	juego.jugador.global_position = c.to_global(Vector3(3.0, 0.2, 3.6))
	juego.jugador.mirar_a(c.global_position + Vector3(0, 0.6, 0))
	await esperar(2.0)
	await guardar("41-cuatro-1-parado")
	await _por_el_camino(c, &"refugio", &"reten", 3, 6.0)
	await guardar("41-cuatro-2-andando")
	juego.jugador.guinada += 2.3
	await process_frame
	await guardar("41-cuatro-3-de-frente")


func _patrulla(nombre: String, quien: int, cerca: float, hora: int) -> void:
	await _alla(-420, 1005, Vector2(-260, 520), hora)
	_sin_escuadra()
	juego.jugador.se_nota = 0.0
	var g := juego.patrullas.motorizadas.grupos[quien]
	g.carro._apoyar(Vector3(g.ruta[40].x, 0, g.ruta[40].y), Vector3(g.ruta[41].x - g.ruta[40].x, 0, g.ruta[41].y - g.ruta[40].y))
	g.i = 41
	var va := (g.ruta[43] - g.ruta[42]).normalized()
	var p := g.ruta[42] + va * 14.0 + Vector2(-va.y, va.x) * 5.0
	juego.jugador.global_position = Vector3(p.x, juego.mundo.altura(p.x, p.y) + 0.2, p.y)
	for i in 120:
		juego.jugador.mirar_a(g.carro.global_position + Vector3(0, 0.8, 0))
		await process_frame
		if g.carro.global_position.distance_to(juego.jugador.global_position) < cerca:
			break
	await guardar("41-" + nombre + "-1")
	juego.jugador.se_nota = 30.0
	g.ve = 1.0
	juego.patrullas.motorizadas._parar(g, juego.jugador.global_position, true)
	for i in 24:
		juego.vida.salud = 100.0
		juego.jugador.mirar_a(g.carro.global_position + Vector3(0, 0.8, 0))
		await process_frame
	await guardar("41-" + nombre + "-2-bajan")


func toma_patrulla() -> void:
	await _patrulla("patrulla-4x4", 1, 15.0, 600)


func toma_patrulla_moto() -> void:
	await _patrulla("patrulla-moto", 0, 12.0, 600)


func toma_noche() -> void:
	await _patrulla("noche", 1, 26.0, 1380)


func toma_mapa() -> void:
	await _alla(-420, 1005, Vector2(-260, 520))
	for c in juego.volante.carros:
		c.conocido = true
	for c in juego.patrullas.motorizadas.carros():
		c.conocido = true
	(juego.encargo as Territorio).tableta.abrir()
	await esperar(1.0)
	await guardar("41-mapa")



func toma_vigia() -> void:
	await _alla(-420, 1005, Vector2(-260, 520))
	_sin_escuadra()
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	var v := juego.patrullas.vigias[2]
	var p := Vector2(v.global_position.x + 20, v.global_position.z + 14)
	juego.jugador.global_position = Vector3(p.x, juego.mundo.altura(p.x, p.y) + 0.2, p.y)
	for i in 14:
		juego.vida.salud = 100.0
		juego.jugador.mirar_a(v.global_position)
		await process_frame
	await guardar("41-vigia-1")
	juego._cambiar_vista(Jugador.Vista.MIRA)
	for i in 14:
		juego.vida.salud = 100.0
		juego.jugador.mirar_a(v.global_position)
		await process_frame
	await guardar("41-vigia-2-mira")
	juego._cambiar_vista(Jugador.Vista.VALLE)
	v.dar()
	for i in 14:
		juego.jugador.mirar_a(v.global_position)
		await process_frame
	await guardar("41-vigia-3-cae")


func toma_chico() -> void:
	await _alla(80, 330, Vector2(150, 50))
	_sin_escuadra()
	juego.jugador.se_nota = 0.0
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.inventario.guardar(Objeto.nuevo(&"dron_chico"))
	juego.hud.abrir_rueda(&"drones")
	for i in 6:
		await process_frame
	await guardar("41-chico-1-rueda")
	juego.hud.cerrar_rueda()
	Ruedas.elegir(juego, &"drones", &"chico")
	await process_frame
	var d := juego.chico
	d.lugar = Vector3(150, juego.mundo.altura(150, 120) + 34.0, 120)
	d.mira_a = Vector2(0.15, -0.5)
	for i in 30:
		juego.jugador.se_nota = 0.0
		d.lugar = Vector3(150, juego.mundo.altura(150, 130) + 46.0, 130)
		await process_frame
	await guardar("41-chico-2")
	d.cambiar_optica()
	d.cambiar_optica()
	for i in 15:
		d.lugar = Vector3(150, juego.mundo.altura(150, 130) + 46.0, 130)
		await process_frame
	await guardar("41-chico-3-termico")
