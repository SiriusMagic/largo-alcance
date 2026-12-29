extends "res://herramientas/demo_tienda.gd"
## Capturas de la 0.14.0: la cuenta de balas, la mira limpia, la deriva con su botón y el zoom digital de la térmica:
##   godot --path . --fixed-fps 30 -s herramientas/demo_catorce.gd -- capturas


func correr() -> void:
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	seed(4)
	Ajustes.leer()
	Ajustes.botones = {}
	var c := Campana.new()
	c.lluvia = false
	c.presupuesto = Campana.DINERO_DE_PRUEBA
	c.operacion = &"despejar"
	c.minutos = 21 * 60
	Principal.campana = c
	Principal.en_base = false
	Principal.con_guardias = true
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	await process_frame
	await process_frame
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	juego.cargador = 3
	juego.reserva = 8
	var gs := juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.en_pie)
	var g: Guardia = gs[0]
	var de := g.global_position
	for x: Guardia in gs:
		if x.global_position.distance_to(de) > 25.0:
			x.global_position += Vector3(0, 0, -900)
	# Un sitio desde donde se lo vea sin nada delante
	for k in 24:
		var lado := Vector2.from_angle(TAU * k / 24.0) * 110.0
		poner(Vector2(de.x, de.z) + lado, Vector2(de.x, de.z))
		await esperar(0.4)
		if g.hay_linea(juego.jugador.ojos()):
			break
	await esperar(0.6)
	await foto("catorce-1-balas")
	juego._al_tocar(&"mira")
	await esperar(1.0)
	juego.jugador.mirar_a(g.centro())
	juego.deriva = -1.3
	await esperar(0.4)
	await foto("catorce-2-mira")
	juego.deriva = 0.0
	var clip := c.inventario.clip
	clip.objetos.clear()
	clip.guardar(Objeto.nuevo(&"clip_termico"))
	juego._al_tocar(&"gafas")
	await esperar(3.4)
	for i in 4:
		juego.jugador.aumento = i
		juego.jugador.mirar_a(g.centro())
		await esperar(0.4)
		await foto("catorce-%d-termica" % (3 + i))
	quit()
