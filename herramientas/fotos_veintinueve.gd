extends "res://herramientas/fotos_veintitres.gd"
## Capturas de la 0.29.0: la cámara corporal.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 2576x1159 --fixed-fps 10 -s herramientas/fotos_veintinueve.gd -- <toma> ...


func _campo(si := true) -> void:
	await _salir(&"practica")
	Ajustes.corporal = si
	Ajustes.graficos = 2
	juego.aplicar_ajustes()
	juego.clima.fijo = true
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)


## Lleva el arma `lado` y `alto` grados fuera del centro, arrastrando como un dedo.
func arrastrar(lado: float, alto: float) -> void:
	for i in 4:
		juego.jugador._apuntar_mas(deg_to_rad(lado) / 4.0, deg_to_rad(alto) / 4.0)
		await process_frame


func toma_cadera() -> void:
	await _campo()
	con_arma(&"carabina")
	juego.jugador.set_physics_process(true)
	await esperar(1.5)
	await guardar("29-centrada")
	await arrastrar(9.0, 4.0)
	await guardar("29-izquierda")
	await esperar(2.0)
	await arrastrar(-11.0, 2.0)
	juego.disparar_apoyo(true)
	await process_frame
	await guardar("29-tiro")


func toma_antes() -> void:
	await _campo(false)
	con_arma(&"carabina")
	await esperar(1.5)
	await guardar("29-antes")


func toma_cara() -> void:
	await _campo()
	con_arma(&"carabina")
	await esperar(1.0)
	juego.apuntar(true)
	await esperar(1.0)
	await guardar("29-cara")
	juego.apuntar(false)
	juego.empunar(&"rifle")
	juego._cambio = 0.0
	await esperar(1.5)
	await guardar("29-rifle")


func toma_ajuste() -> void:
	await _campo()
	juego.panel_ajustes.abrir()
	juego.panel_ajustes.categoria = &"sensibilidad"
	juego.panel_ajustes.pestana = &"campo"
	juego.panel_ajustes._busca.text = "corporal"
	await esperar(1.0)
	await guardar("29-ajuste")


## Cuánto dibuja de más el gran angular: triángulos y llamadas, apagada y encendida, en dos sitios.
func toma_medir() -> void:
	await _salir(&"despejar")
	Ajustes.graficos = 1
	juego.aplicar_ajustes()
	var vp := root.get_viewport_rid()
	for s: Array in [["Mirador", Vector2(0, 1080), Vector2(-60, 400)], ["Aldea", Vector2(-110, 300), Vector2(-190, 120)]]:
		for si: bool in [false, true]:
			Ajustes.corporal = si
			poner(s[1], s[2], -0.04)
			await esperar(1.0)
			var tri := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
			var lla := RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			print("foto MEDIDA %s corporal=%s %d triángulos %d llamadas" % [s[0], si, tri, lla])
