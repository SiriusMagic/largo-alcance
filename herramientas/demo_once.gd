extends "res://herramientas/demo_tienda.gd"
## Video y capturas de la 0.11.0: la selva, una casa, abortar y la base, en cuatro partes:
##   godot --path . --fixed-fps 30 --write-movie salida/once1.avi -s herramientas/demo_once.gd -- capturas 1


func correr() -> void:
	var parte := int(OS.get_cmdline_user_args()[-1])
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	seed(4)
	var c := Campana.new()
	c.lluvia = false
	c.presupuesto = Campana.DINERO_DE_PRUEBA
	c.operacion = [&"reconocer", &"selva_rio", &"despejar", &"despejar"][parte - 1]
	c.minutos = 11 * 60
	Principal.campana = c
	Principal.en_base = parte == 1
	Principal.con_guardias = true
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	await process_frame
	await process_frame
	var j := juego.jugador
	var p := juego.patrullas
	match parte:
		1:   # La base: misiones y los dos mapas
			juego.base.ir(&"operaciones", &"misiones")
			await esperar(1.8)
			await foto("once-1-misiones")
			juego.base._tocar(&"lugar_amazonas")
			await esperar(2.2)
			await foto("once-2-mapas")
		2:   # A pie por la selva, hasta ver el campamento
			juego.clima.poner(Clima.Cielo.LLUVIA)
			juego.clima.mezcla = 1.0
			juego.poner_lluvia(Clima.Lluvia.LIGERA)
			juego.poner_hora(c.hora())
			poner(Vector2(38, 610), Selva.CAMPO, -0.04)
			juego.escuadra.formar()
			juego.hud.palanca = Vector2(0, -0.9)
			await esperar(3.4)
			await foto("once-3-selva")
			await esperar(1.4)
			juego.hud.palanca = Vector2.ZERO
			juego._al_tocar(&"agacharse")
			await esperar(1.6)
			await foto("once-4-campamento")
		3:   # Abre la puerta, entra y revisa
			p.process_mode = Node.PROCESS_MODE_DISABLED
			var casa := juego.mundo.casas[0]
			var frente := casa.global_basis.z.normalized()
			var puerta := casa.puerta()
			var fuera := puerta + frente * 3.6
			poner(Vector2(fuera.x, fuera.z), Vector2(puerta.x, puerta.z), -0.03)
			await esperar(0.5)
			juego.hud.palanca = Vector2(0, -0.8)
			await esperar(1.0)
			juego.hud.palanca = Vector2.ZERO
			await foto("once-5-puerta")
			juego._al_tocar(&"puerta")
			await esperar(0.9)
			juego.hud.palanca = Vector2(0, -0.8)
			await esperar(1.1)
			juego.hud.palanca = Vector2.ZERO
			var m := casa.lugar_de(&"cajones")
			var hacia := casa.global_position - m
			hacia.y = 0.0
			var q := m + hacia.normalized() * 1.2
			j.position = Vector3(q.x, j.position.y, q.z)
			j.guinada = atan2(-(m.x - q.x), -(m.z - q.z))
			await esperar(0.7)
			await foto("once-6-adentro")
			juego._al_tocar(&"registrar")
			await esperar(5.4)
			await foto("once-7-cajones")
			juego.pantalla_mochila._tocar(&"ventana_todo")
			await esperar(0.8)
		4:   # ABORTAR: el helicóptero entra bajo y los espanta
			var x := Mundo.camino(700.0)
			poner(Vector2(x, 700), Vector2(x - 20.0, 640), 0.02)
			juego.escuadra.formar()
			await esperar(0.4)
			juego.senal = 80.0
			juego.hud.canal = true
			await esperar(0.7)
			juego._al_tocar(&"radio_abortar")
			await esperar(0.7)
			await foto("once-8-abortar")
			juego.senal = 80.0
			juego._al_tocar(&"radio_abortar")
			await esperar(1.0)
			juego.hud.canal = false
			if not is_instance_valid(juego.recogida):
				quit()
				return
			var r := juego.recogida
			var n := 0
			for g in p.guardias.slice(0, 6):
				var a := TAU * n / 6.0
				g.position = r.lugar + Vector3(cos(a) * 46.0, 0, sin(a) * 46.0)
				g.position.y = juego.mundo.altura(g.position.x, g.position.z)
				n += 1
			r.tiempo = r.llega - 12.0
			for i in 30 * 12:
				var va := r.heli.position + Vector3(0, 1, 0) - j.ojos()
				j.guinada = lerp_angle(j.guinada, atan2(-va.x, -va.z), 0.10)
				j.cabeceo = lerpf(j.cabeceo, clampf(atan2(va.y, Vector2(va.x, va.z).length()), -0.1, 0.35), 0.10)
				juego.vida.salud = 100.0
				if i == 30 * 6:
					await foto("once-9-helicoptero")
				await process_frame
	quit()
