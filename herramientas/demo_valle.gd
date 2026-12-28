extends "res://herramientas/demo_tienda.gd"
## Video y capturas de la vegetación, los talibanes, la radio y la camioneta, en cuatro partes:
##   godot --path . --fixed-fps 30 --write-movie salida/valle1.avi -s herramientas/demo_valle.gd -- capturas 1


func correr() -> void:
	var parte := int(OS.get_cmdline_user_args()[-1])
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	var c := Campana.new()
	c.lluvia = false
	c.operacion = &"despejar" if parte < 3 else &"infiltrar"
	c.minutos = (16 if parte < 3 else 23) * 60
	Principal.campana = c
	Principal.en_base = false
	Principal.con_guardias = true
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	if parte >= 3:
		juego.insercion.tiempo = Insercion.FIN + 1.0
		juego.metros_al_jefe = 1994
	await process_frame
	await process_frame
	juego.hud.avisar("", Hud.LETRA, 0.01)
	var j := juego.jugador
	var p := juego.patrullas
	match parte:
		1:   # El valle más verde, y agacharse entre la maleza
			p.process_mode = Node.PROCESS_MODE_DISABLED
			juego.patrullas = Patrullas.new()     # aquí nadie estorba
			juego.patrullas.principal = juego
			juego.add_child(juego.patrullas)
			poner(Vector2(Mundo.camino(700.0) + 36.0, 770), Vector2(Mundo.camino(560.0) + 24.0, 540), -0.05)
			await esperar(0.8)
			juego.hud.palanca = Vector2(0, -0.8)
			await esperar(3.4)
			await foto("valle-1-verde")
			juego.hud.palanca = Vector2.ZERO
			# La mata más cercana al frente
			var mejor := Vector2i.ZERO
			for m: Vector2i in juego.mundo._tapan:
				var q := Vector2(m) * 2.0 + Vector2.ONE
				if q.distance_to(Vector2(j.position.x, j.position.z - 14.0)) < (Vector2(mejor) * 2.0 + Vector2.ONE).distance_to(Vector2(j.position.x, j.position.z - 14.0)):
					mejor = m
			var alla := Vector2(mejor) * 2.0 + Vector2.ONE
			poner(alla, alla + Vector2(-6, -60), -0.05)
			juego._al_tocar(&"agacharse")
			await esperar(2.4)
			await foto("valle-2-maleza")
		2:   # Una cuadrilla por el telémetro
			poner(Vector2(6, 1050), Vector2(-20, 820), -0.12)
			juego._al_tocar(&"acostarse")
			await esperar(0.9)
			juego._al_tocar(&"telemetro")
			j.aumento = 1
			var lugar := Vector2(-34.0, 812.0)
			for i in 6:
				var g := p.guardias[14 + i]
				var a := lugar + Vector2(i * 2.6 - 6.0, (i % 2) * 2.2)
				g.ruta = PackedVector2Array([a, a + Vector2(60, 26)])
				g._tramo = 1
				g._espera = 0.0
				g.position = Vector3(a.x, juego.mundo.altura(a.x, a.y), a.y)
				g.estado = Guardia.Estado.PATRULLA
			for i in 165:
				j.mirar_a(p.guardias[16].centro() + Vector3(1.0, 0.2, 0))
				if i == 60:
					j.aumento = 2
				if i == 130:
					await foto("valle-3-talibanes")
				await process_frame
		3:   # La radio avisa que ya se puede, y llama
			p.jefe.caer()
			poner(Vector2(4, 1080), Vector2(-20, 860), -0.10)
			await esperar(1.6)
			await foto("valle-4-radio")
			juego._al_tocar(&"radio")
			await esperar(2.6)
			juego.recogida.tiempo = Recogida.CAMIONETA - 0.2
			juego.recogida._avisado = true
			await esperar(0.4)
			p.camioneta._z = 560.0
			p.camioneta.rapidez = 12.0
			poner(Vector2(10, 1058), Vector2(60, 700), -0.10)
			juego._al_tocar(&"acostarse")
			await esperar(3.6)
			await foto("valle-5-camioneta")
			juego._al_tocar(&"telemetro")
			j.aumento = 1
			for i in 110:
				j.mirar_a(p.camioneta.global_position + Vector3(0, 1.4, 0))
				if i == 80:
					await foto("valle-6-camioneta-cerca")
				await process_frame
		4:   # Se detiene, bajan cuatro y corren
			p.jefe.caer()
			poner(Vector2(10, 1052), Vector2(26, 868), -0.10)
			juego._al_tocar(&"acostarse")
			p.camioneta._z = 838.0
			p.camioneta.arrancar(Vector3(0, 74, 1096))
			p.camioneta.rapidez = 9.0
			await esperar(0.9)
			juego._al_tocar(&"telemetro")
			j.aumento = 1
			for i in 240:
				j.mirar_a(p.camioneta.tropa[0].centro() if i > 150 else p.camioneta.global_position + Vector3(0, 1.4, 0))
				if i == 205:
					await foto("valle-7-bajan")
				await process_frame
	quit()
