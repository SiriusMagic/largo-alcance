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
