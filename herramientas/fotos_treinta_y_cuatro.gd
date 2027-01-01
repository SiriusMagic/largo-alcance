extends "res://herramientas/fotos_treinta_y_dos.gd"
## Capturas de la 0.34.0: el territorio abierto.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 2576x1159 --fixed-fps 10 -s herramientas/fotos_treinta_y_cuatro.gd -- <toma> ...


func _alla(x: float, z: float, a: Vector2, hora := 600) -> void:
	await llegar(&"territorio", x, z, hora)
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	Ajustes.primera = true
	await esperar(0.5)
	await _ponerse(x, z, a)


func _ponerse(x: float, z: float, a: Vector2, sube := 3.0) -> void:
	juego.jugador.global_position = Vector3(x, juego.mundo.altura(x, z) + 0.2, z)
	juego.jugador.velocity = Vector3.ZERO
	juego.jugador.mirar_a(Vector3(a.x, juego.mundo.altura(a.x, a.y) + sube, a.y))
	await esperar(3.0)


func _sin_escuadra() -> void:
	if is_instance_valid(juego.escuadra):
		juego.escuadra.hide()
		juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED


func toma_llegada() -> void:
	await _alla(-420, 1005, Vector2(-260, 520))
	await guardar("34-llegada")


func toma_puestos() -> void:
	await _alla(-420, 1005, Vector2(-260, 520))
	_sin_escuadra()
	juego.hud.hide()
	juego.patrullas.retirar()
	var c := Camera3D.new()
	c.fov = 50.0
	c.far = 6000.0
	juego.add_child(c)
	for s: Array in Abierto.SITIOS:
		var p: Vector2 = s[2]
		juego.jugador.global_position = Vector3(p.x, juego.mundo.altura(p.x, p.y) + 0.2, p.y)
		juego.jugador.otra_camara = c
		c.make_current()
		var de := p + Vector2(0.5, 1.0).normalized() * ((s[3] as float) * 1.5 + 25.0)
		c.global_position = Vector3(de.x, juego.mundo.altura(p.x, p.y) + (s[3] as float) * 0.75 + 12.0, de.y)
		c.look_at(Vector3(p.x, juego.mundo.altura(p.x, p.y), p.y))
		await esperar(3.0)
		await guardar("34-puesto-" + String(s[0]))


## Desde unos muros en ruinas: la aldea a simple vista y por la mira.
func toma_ruina() -> void:
	await _alla(-161, 233, Vector2(150, 50))
	_sin_escuadra()
	var r: Ruina = juego.mundo.ruinas[1]
	var tr := r.troneras[0]
	juego.jugador.global_position = tr.centro - Vector3(tr.sale.x, 0, tr.sale.y) * 1.0 + Vector3(0, 0.2, 0)
	juego.jugador.mirar_a(Vector3(150, juego.mundo.altura(150, 50) + 2.0, 50))
	await esperar(3.0)
	await guardar("34-ruina-1")
	var d := juego.patrullas.dormidos
	var f: Dormidos.Ficha = null
	for x in d.fichas:
		if x.sitio == &"aldea" and (f == null or x.p.distance_to(Vector3(150, x.p.y, 50)) < f.p.distance_to(Vector3(150, f.p.y, 50))):
			f = x
	juego._cambiar_vista(Jugador.Vista.MIRA)
	for i in 30:
		juego.jugador.mirar_a((f.guardia.position if f.despierto else f.p) + Vector3(0.6, 1.0, 0))
		await process_frame
	await guardar("34-ruina-2-mira")


## De lejos: el fuerte desde 660 m, a simple vista y por la mira.
func toma_lejos() -> void:
	await _alla(-190, 14, Vector2(-190, -650))
	_sin_escuadra()
	var r: Ruina = juego.mundo.ruinas[6]
	var tr := r.troneras[0]
	juego.jugador.global_position = tr.centro + Vector3(tr.sale.x, 0, tr.sale.y) * 3.0 + Vector3(0, 0.4, 0)
	juego.jugador.mirar_a(Vector3(-190, juego.mundo.altura(-190, -650), -650))
	await esperar(2.0)
	await guardar("34-lejos-1")
	juego._cambiar_vista(Jugador.Vista.MIRA)
	for i in 30:
		juego.jugador.mirar_a(Vector3(-170, juego.mundo.altura(-170, -623) + 2.0, -623))
		await process_frame
	await guardar("34-lejos-2-mira")


func toma_dron() -> void:
	await _alla(-420, 1005, Vector2(-260, 520))
	_sin_escuadra()
	(juego.encargo as Territorio).elegir(&"fuerte")
	await esperar(1.5)
	juego.dron.centro = Abierto.destino
	juego.dron.foco = Abierto.destino
	juego.dron._suelo = juego.mundo.altura(-190, -650)
	juego.dron.paso = 0
	juego.dron.mirar(true)
	await esperar(3.0)
	await guardar("34-dron")


func toma_mapa() -> void:
	await _alla(-420, 1005, Vector2(-260, 520))
	(juego.encargo as Territorio).limpios.append(&"reten")
	await esperar(1.0)
	juego._abrir_mochila(null)
	await esperar(0.5)
	juego.pantalla_mochila._tocar(&"pestana_mapa")
	await esperar(1.0)
	await guardar("34-mapa")


## Para el mapa del mundo: 16:9 desde una loma.
func toma_sitio() -> void:
	await _alla(-119, -239, Vector2(400, -540))
	_sin_escuadra()
	juego.hud.hide()
	juego.jugador.en_mano.hide()
	var c := Camera3D.new()
	c.fov = 48.0
	c.far = 6000.0
	juego.add_child(c)
	juego.jugador.otra_camara = c
	c.make_current()
	c.global_position = Vector3(-20, juego.mundo.altura(-20, 130) + 26.0, 130)
	c.look_at(Vector3(260, juego.mundo.altura(260, -60), -60))
	await esperar(2.0)
	await guardar("34-sitio")


func toma_base() -> void:
	var b := await _en_la_base()
	Principal.campana.operacion = &"territorio"
	b.ir(&"operaciones")
	await create_timer(1.6).timeout
	await guardar("34-mundo")
	b._tocar(&"ver_terreno")
	await create_timer(0.8).timeout
	await guardar("34-terreno")


func toma_fuerte() -> void:
	await _alla(-420, 1005, Vector2(-260, 520))
	_sin_escuadra()
	juego.hud.hide()
	juego.jugador.en_mano.hide()
	var c := Camera3D.new()
	c.fov = 50.0
	c.far = 6000.0
	juego.add_child(c)
	juego.jugador.otra_camara = c
	juego.jugador.global_position = Vector3(-190, juego.mundo.altura(-190, -610) + 0.3, -610)
	c.make_current()
	c.global_position = Vector3(-130, juego.mundo.altura(-190, -650) + 16.0, -585)
	c.look_at(Vector3(-190, juego.mundo.altura(-190, -650), -655))
	await esperar(3.0)
	await guardar("34-fuerte")
