extends "res://herramientas/demo_tienda.gd"
## Video y capturas de la salida en helicóptero, en tres partes que se pueden grabar a la vez:
##   godot --path . --fixed-fps 30 --write-movie salida/recogida1.avi -s herramientas/demo_recogida.gd -- capturas 1


func correr() -> void:
	var parte := int(OS.get_cmdline_user_args()[-1])
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	var c := Campana.new()
	c.lluvia = false
	c.operacion = &"infiltrar"
	c.minutos = 23 * 60
	Principal.campana = c
	Principal.en_base = false
	Principal.con_guardias = true
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	juego.insercion.tiempo = Insercion.FIN + 1.0
	await process_frame
	await process_frame
	juego.hud.avisar("", Hud.LETRA, 0.01)
	juego.metros_al_jefe = 1994
	juego.patrullas.jefe.caer()
	var j := juego.jugador
	var lugar := Vector3(Recogida.LUGAR.x, 0, Recogida.LUGAR.y)
	match parte:
		1:   # Lo llama desde el Mirador y se ve el humo
			poner(Vector2(8, 1084), Vector2(-9, 1087))
			await esperar(1.2)
			await foto("recogida-1-llamar")
			juego._al_tocar(&"llamar")
			await esperar(4.6)
			await foto("recogida-2-humo")
		2:   # Se oye venir: un guardia corre hacia el Mirador
			poner(Vector2(6, 1062), Vector2(-20, 800))
			juego._al_tocar(&"acostarse")
			juego.llamar_helicoptero()
			juego.recogida.tiempo = Recogida.SE_OYE - 0.6
			var g: Guardia
			for x in juego.patrullas.guardias:
				if x.en_pie and (g == null or x.global_position.distance_to(j.position) < g.global_position.distance_to(j.position)):
					g = x
			g.position = Vector3(-40, juego.mundo.altura(-40, 790), 790)
			await esperar(1.6)
			juego._al_tocar(&"telemetro")
			j.aumento = 1
			for i in 150:
				j.mirar_a(g.centro() + Vector3(5, 2, 0))
				if i == 110:
					await foto("recogida-3-guardia")
				await process_frame
		3:   # Llega, baja, subes y se va
			poner(Vector2(7, 1080), Vector2(-14, 1200), -0.02)
			juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
			juego.llamar_helicoptero()
			juego.recogida.tiempo = Recogida.LLEGA - 11.0
			juego.recogida._avisado = true
			juego.hud.avisar("", Hud.LETRA, 0.01)
			await esperar(6.0)
			await foto("recogida-4-llega")
			await esperar(6.0)
			await foto("recogida-5-tierra")
			j.position = lugar + Vector3(8.0, juego.mundo.altura(8, 1094) + 0.1, -2.0)
			j.guinada = PI * 0.5
			juego.hud.palanca = Vector2(0, -1)
			await esperar(1.6)
			juego.hud.palanca = Vector2.ZERO
			await esperar(0.6)
			await foto("recogida-6-subir")
			juego._al_tocar(&"abordar")
			await esperar(3.0)
			await foto("recogida-7-despega")
			await esperar(Recogida.SALIDA - 2.7)
			await escena()
			await esperar(3.0)
			await foto("recogida-8-base")
	quit()
