extends "res://herramientas/demo_tienda.gd"
## Video y capturas de la escuadra, las gafas nocturnas, Charlie Bravo y los escondidos, en cuatro partes:
##   godot --path . --fixed-fps 30 --write-movie salida/escuadra1.avi -s herramientas/demo_escuadra.gd -- capturas 1


func correr() -> void:
	var parte := int(OS.get_cmdline_user_args()[-1])
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	seed(4)
	var c := Campana.new()
	c.lluvia = false
	c.operacion = &"infiltrar" if parte == 1 else &"despejar"
	c.minutos = (23 if parte == 1 else 16) * 60
	Principal.campana = c
	Principal.en_base = false
	Principal.con_guardias = true
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	if parte == 1:
		juego.insercion.tiempo = 4.6
	await process_frame
	await process_frame
	var j := juego.jugador
	var p := juego.patrullas
	var e := juego.escuadra
	match parte:
		1:   # Llegan los cuatro de noche y se pone las gafas
			while juego.insercion_activa():
				if juego.insercion.tiempo > 8.9 and juego.insercion.tiempo < 8.95:
					await foto("escuadra-1-llegada")
				await process_frame
			juego.hud.avisar("", Hud.LETRA, 0.01)
			j.guinada = 0.15
			juego.hud.palanca = Vector2(0, -0.9)
			await esperar(1.6)
			juego._al_tocar(&"gafas")
			await esperar(3.4)
			await foto("escuadra-2-gafas")
			await esperar(0.6)
		2:   # El observador canta y la escuadra camina
			poner(Vector2(Mundo.camino(720.0) + 40.0, 760), Vector2(Mundo.camino(560.0) + 20.0, 540), -0.05)
			e.formar()
			juego.hud.palanca = Vector2(0, -0.9)
			await esperar(3.0)
			await foto("escuadra-3-observador")
			await esperar(1.4)
			juego.hud.palanca = Vector2.ZERO
			juego._al_tocar(&"ordenes")
			await esperar(1.3)
			await foto("escuadra-4-ordenes")
			juego._al_tocar(&"orden_mantener")
			await esperar(1.6)
		3:   # Reporte a Charlie Bravo
			poner(Vector2(6, 1066), Vector2(-20, 860), -0.10)
			e.formar()
			for i in 3:
				p.guardias[i].caer()
			await esperar(0.8)
			juego._al_tocar(&"radio")
			await esperar(1.4)
			await foto("escuadra-5-charlie-bravo")
			juego._al_tocar(&"radio_reportar")
			await esperar(2.2)
			juego._al_tocar(&"radio")
			await esperar(0.7)
			juego._al_tocar(&"radio_coordenadas")
			await esperar(2.2)
		4:   # Uno escondido tras la roca, y los descubren
			var g: Guardia = p.guardias.filter(func(x: Guardia) -> bool: return x.escondido)[2]
			var a := Vector2(g.position.x, g.position.z)
			var hacia := (a - g.vigila).normalized()
			poner(a - hacia.rotated(0.9) * 30.0, a, -0.05)
			e.formar()
			g._tramo = 1
			g._espera = 0.6
			await esperar(1.6)
			await foto("escuadra-6-roca")
			await esperar(1.0)
			g.alertar(j.global_position, true)
			juego._al_tocar(&"agacharse")
			for i in 110:
				if g.en_pie:
					j.mirar_a(g.centro())
				if i == 45:
					await foto("escuadra-7-combate")
				await process_frame
			juego.vida.salud = 46.0
			await esperar(0.5)
			juego._al_tocar(&"curar")
			await esperar(4.6)
			await foto("escuadra-8-medico")
	quit()
