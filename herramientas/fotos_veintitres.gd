extends "res://herramientas/fotos_diecinueve.gd"
## Capturas de las miras, de la 0.23.0 en adelante


func _con(id: StringName, paso := 0) -> void:
	juego.apuntar(false)
	juego.inventario.puesto.mira = id
	juego.vestir()
	juego.empunar(&"rifle")
	juego._cambio = 0.0
	juego.apuntar(true)
	juego.jugador.aumento = paso
	juego.hud.aviso = ""
	await esperar(1.4)


func toma_aumentos() -> void:
	await _salir(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	for d: Array in [[&"mira_110", 0], [&"mira_110", 4], [&"mira_525", 0], [&"mira_525", 4], [&"mira_636", 0], [&"mira_636", 4]]:
		await _con(d[0], d[1])
		await guardar("23-%s-%d" % [d[0], d[1]])


func toma_taller() -> void:
	var b := await _en_la_base()
	b.ir(&"armero")
	b.ver_arma(juego.inventario.puesto)
	await create_timer(1.0).timeout
	b.tocar_pieza(&"mira")
	await create_timer(1.0).timeout
	await guardar("23-taller")


## Cada mira en tres aumentos, solo el vidrio, en una hoja.
func toma_reticulas() -> void:
	await _salir(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), 0.0)
	var hoja: Image = null
	var fila := 0
	for id: StringName in [&"mira_110", &"mira_525", &"mira_636"]:
		await _con(id, 0)
		juego.jugador.mirar_a(Vector3(-30, juego.mundo.altura(-30, 300), 300))
		for k in 3:
			juego.jugador.aumento = [0, 2, 4][k]
			await esperar(0.8)
			var im: Image = await _imagen()
			var lado := int(im.get_height() * 0.52)
			var v := juego.vista_mira.hueco * (im.get_height() / juego.hud.size.y)
			var r := Rect2i(int(v.x) - lado / 2, int(v.y) - lado / 2, lado, lado)
			if hoja == null:
				hoja = Image.create(lado * 3, lado * 3, false, im.get_format())
			hoja.blit_rect(im, r, Vector2i(lado * k, lado * fila))
		fila += 1
	hoja.save_png("res://salida/24-reticulas.png")


func toma_personalizar() -> void:
	var b := await _en_la_base()
	b.ir(&"armero")
	b.ver_arma(juego.inventario.puesto)
	await create_timer(1.0).timeout
	Principal.campana.vitrina.append(juego.inventario.puesto.id)
	b._tocar(&"lengueta_aspecto")
	b._tocar(&"aspecto_reticula")
	await create_timer(1.0).timeout
	await guardar("24-personalizar")
