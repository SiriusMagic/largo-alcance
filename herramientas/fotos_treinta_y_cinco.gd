extends "res://herramientas/fotos_treinta_y_cuatro.gd"
## Las capturas de la 0.35.0: -- vivac tableta contratos pronostico noche suelo


func _en_el_vivac(id: StringName) -> Territorio:
	var v := Vivac.datos(id)
	var p: Vector2 = v[2]
	await _alla(p.x, p.y, p + Vector2(0, -50))
	var t := juego.encargo as Territorio
	juego.clima.fijo = false
	t.vivac.poner_en(id)
	_sin_escuadra()
	await esperar(2.0)
	return t


func toma_vivac() -> void:
	var t := await _en_el_vivac(&"hondonada")
	juego.jugador.postura = Jugador.Postura.DE_PIE
	await esperar(1.0)
	await guardar("35-vivac")
	juego.hud.hide()
	juego.jugador.en_mano.hide()
	var c := Camera3D.new()
	c.fov = 45.0
	c.far = 6000.0
	juego.add_child(c)
	juego.jugador.otra_camara = c
	c.make_current()
	var p: Vector2 = Vivac.datos(&"hondonada")[2]
	var y := juego.mundo.altura(p.x, p.y)
	for k in 3:
		var de := p + Vector2.from_angle(k * 2.1 + 0.4) * 6.5
		c.global_position = Vector3(de.x, y + 2.2, de.y)
		c.look_at(Vector3(p.x, y + 0.5, p.y))
		await esperar(0.5)
		await guardar("35-vivac-%d" % k)
	t.vivac.esperar_hasta(21 * 60)


func toma_tableta() -> void:
	var t := await _en_el_vivac(&"hondonada")
	t.limpios.append(&"reten")
	t.tomar(t.ofrecen[0])
	t.tableta.abrir(&"mapa")
	await esperar(1.0)
	await guardar("35-tableta-mapa")
	t.tableta.pantalla.tocar(StringName("puesto_" + String(t.ofrecen[0].sitio)))
	await esperar(0.3)
	await guardar("35-tableta-puesto")
	t.tableta.pantalla.tocar(&"vivac_cornisa")
	await esperar(0.3)
	await guardar("35-tableta-viajar")
	t.tableta.pantalla.ir(&"contratos")
	await esperar(0.3)
	await guardar("35-tableta-contratos")
	t.tableta.pantalla.ir(&"vivac")
	await esperar(0.3)
	await guardar("35-tableta-vivac")


func toma_noche() -> void:
	var t := await _en_el_vivac(&"cornisa")
	t.vivac.esperar_hasta(21 * 60)
	await esperar(3.5)
	await guardar("35-noche")
	t.tableta.abrir(&"vivac")
	await esperar(1.0)
	await guardar("35-noche-tableta")


func toma_suelo() -> void:
	await _alla(-330, 250, Vector2(150, 50))
	_sin_escuadra()
	var x := juego.exposicion
	for i in 3000:
		var p := Vector2(-330, 250) + Vector2(i % 55 - 27, i / 55 - 27) * 3.0
		if x._hay_pasto(Vector3(p.x, 0, p.y)) and not juego.mundo._hay_casa(p.x, p.y, 4.0):
			await _ponerse(p.x, p.y, Vector2(150, 50))
			break
	juego.jugador.postura = Jugador.Postura.ACOSTADO
	await esperar(6.0)
	await guardar("35-suelo")
