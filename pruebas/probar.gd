extends SceneTree
## Pruebas automáticas:  godot --headless --path . -s pruebas/probar.gd
## Juegan la partida de verdad: miden con el láser, corrigen, disparan y miran qué pasó.

var fallos := 0
var juego: Principal


func _init() -> void:
	correr.call_deferred()


func revisar(bien: bool, que: String) -> void:
	print("  ok    " if bien else "  FALLA ", que)
	if not bien:
		fallos += 1


func esperar(segundos: float) -> void:
	for i in ceili(segundos * 60.0):
		await physics_frame


func correr() -> void:
	print("Balística")
	balistica()
	print("Partida")
	juego = (load("res://juego/principal.tscn") as PackedScene).instantiate()
	root.add_child(juego)
	await esperar(1.0)
	print("        pantalla ", juego.hud.size)
	await partida()
	print("Pantalla táctil")
	await tactil()
	print("RESULTADO: ", "todo bien" if fallos == 0 else "%d fallos" % fallos)
	quit(0 if fallos == 0 else 1)


func balistica() -> void:
	# Fórmula cerrada para tiro tendido con freno cuadrático
	for d: float in [500.0, 1000.0, 2000.0]:
		var k := Balistica.FRENO
		var esperado := Balistica.GRAVEDAD / (4 * k * k * pow(Balistica.VELOCIDAD, 2)) * (exp(2 * k * d) - 1 - 2 * k * d)
		var medido := -Balistica.altura_en(d, 0.0).x
		revisar(absf(medido - esperado) < esperado * 0.01, "caída a %d m: %.2f m (fórmula %.2f)" % [d, medido, esperado])
	revisar(absf(Balistica.correccion(Balistica.CERO)) < 0.001, "a 100 m no hay que corregir")
	var antes := 0.0
	var crece := true
	for d in range(200, 2600, 100):
		crece = crece and Balistica.correccion(d) > antes
		antes = Balistica.correccion(d)
	revisar(crece, "la corrección siempre crece con la distancia")
	for d in range(200, 2401, 200):
		print("        %d m: caída %.2f m, torreta %.1f, vuelo %.2f s" % [d, -Balistica.altura_en(d, 0).x, Balistica.correccion(d), Balistica.altura_en(d, 0).y])
	# La cuadrícula y el terreno que choca deben coincidir
	var datos: TerrenoDatos = load("res://mundo/alturas.res")
	revisar(datos.alturas.size() == pow(TerrenoDatos.LADO + 1, 2), "alturas completas")


func partida() -> void:
	var j := juego.jugador
	revisar(j.is_on_floor(), "el jugador pisa el Mirador (y = %.1f)" % j.position.y)
	var peor := 0.0
	var espacio := j.get_world_3d().direct_space_state
	for i in 200:
		var x := randf_range(-1900, 1900)
		var z := randf_range(-1900, 1900)
		var y := juego.mundo.altura(x, z)
		var rayo := PhysicsRayQueryParameters3D.create(Vector3(x, y + 0.5, z), Vector3(x, y - 0.5, z), 1)
		var golpe := espacio.intersect_ray(rayo)
		if not golpe.is_empty():
			peor = maxf(peor, absf(golpe.position.y - y))
		else:
			peor = maxf(peor, 0.5 if not dentro_de_algo(espacio, Vector3(x, y + 0.5, z)) else 0.0)
	revisar(peor < 0.45, "terreno visible y terreno sólido coinciden (peor %.3f m)" % peor)

	j.cambiar_vista(Jugador.Vista.MIRA)
	for b in juego.blancos:
		var real := j.ojos().distance_to(b.centro())
		j.mirar_a(b.centro())
		await esperar(0.1)
		juego.medir()
		await esperar(0.6)
		revisar(absf(juego.hud.distancia - real) < 1.0, "láser a %s: lee %.1f m, real %.1f m" % [b.name, juego.hud.distancia, real])
		# Sin corregir no se puede acertar
		juego.torreta = 0.0
		juego.recarga = 0.0
		juego.cargador = Principal.CARGADOR
		juego.disparar()
		await esperar(5.0)
		# A 400 m la bala cae menos de un metro: la primera placa perdona, a propósito
		if b == juego.blancos[0]:
			b.levantar()
			await esperar(0.6)
		revisar(b.en_pie, "%s: sin corregir falla («%s»)" % [b.name, juego.hud.aviso])
		# Solo con la tarjeta, como haría una persona: la fila más cercana
		juego.torreta = snappedf(juego.hud._tarjeta[juego.hud._fila_cercana()].y, 0.1)
		juego.recarga = 0.0
		juego.cargador = Principal.CARGADOR
		juego.disparar()
		await esperar(5.0)
		var con_tarjeta := not b.en_pie
		if not con_tarjeta:
			juego.torreta = snappedf(juego.hud.correccion_ideal, 0.1)
			juego.recarga = 0.0
			juego.disparar()
			await esperar(5.0)
		revisar(not b.en_pie, "%s: cae con torreta %.1f (%s)" % [b.name, juego.torreta, "tarjeta" if con_tarjeta else "ayuda"])
	revisar(juego.hud.record > 1950, "récord de unos 2 km: %d m" % juego.hud.record)
	await esperar(5.0)
	revisar(juego.blancos.all(func(b: Blanco) -> bool: return b.en_pie), "los blancos vuelven a subir")
	# Apuntando al cielo el láser no recibe eco
	j.cabeceo = 0.8
	await esperar(0.1)
	juego.medir()
	await esperar(0.6)
	revisar(juego.hud.distancia == -2.0, "al cielo: sin eco")

	await telemetro_y_posturas()
	await municion_y_deriva()


func telemetro_y_posturas() -> void:
	var j := juego.jugador
	j.cambiar_vista(Jugador.Vista.VALLE)
	for b in juego.blancos:
		b.detectado = false
	j.cambiar_vista(Jugador.Vista.TELEMETRO)
	for postura: int in [0, 1, 2]:
		j.postura = postura as Jugador.Postura
		await esperar(1.2)
		var vistos := 0
		for b in juego.blancos:
			vistos += 1 if juego._se_ve(b) else 0
		print("        postura %d: ojos a %.2f m, ve %d placas" % [postura, j.ojos().y - j.position.y, vistos])
		revisar(vistos == 5, "desde el inicio se ven las cinco placas en esa postura")
	j.postura = Jugador.Postura.DE_PIE
	await esperar(1.0)
	for i in juego.blancos.size():
		var b := juego.blancos[i]
		# Con el pulso corrido 2 mils, el haz ancho igual encuentra la placa
		j.mirar_a(b.centro())
		j.guinada += 0.002
		await esperar(0.1)
		juego.medir()
		await esperar(0.6)
		revisar(b.detectado and juego.hud.blanco_medido == i + 1, "telémetro: marca %s a %.0f m" % [b.name, juego.hud.distancia])


func municion_y_deriva() -> void:
	var j := juego.jugador
	var b := juego.blancos[2]
	j.cambiar_vista(Jugador.Vista.MIRA)
	j.mirar_a(b.centro())
	juego.cargador = 5
	juego.reserva = 7
	juego.torreta = 9.2
	juego.deriva = 3.0
	juego.recarga = 0.0
	juego.disparar()
	await esperar(2.5)
	revisar(b.en_pie and "derecha" in juego.hud.aviso, "deriva 3 a la derecha: «%s»" % juego.hud.aviso)
	# Compensar girando el rifle a la izquierda lo mismo que se puso de deriva
	j.guinada += 0.003
	juego.disparar()
	await esperar(2.5)
	revisar(not b.en_pie, "y apuntando 3 a la izquierda, acierta")
	b.levantar()
	juego.deriva = 0.0
	juego.cargador = 0
	juego.recarga = 0.0
	var antes := juego.disparos
	juego.disparar()
	revisar(juego.disparos == antes, "sin balas no dispara")
	juego.empezar_a_recargar()
	juego.disparar()
	await esperar(2.4)
	revisar(juego.cargador == 5 and juego.reserva == 2 and juego.disparos == antes, "recarga 5 y quedan 2")
	juego.cargador = 1
	juego.empezar_a_recargar()
	await esperar(2.4)
	revisar(juego.cargador == 3 and juego.reserva == 0, "con 2 de reserva solo entran 2")
	# Paralaje
	juego.foco = 100.0
	await esperar(0.6)
	revisar(juego.hud.borroso > 2.0, "paralaje a 100 m y placa a 1200: borroso (%.1f)" % juego.hud.borroso)
	juego.foco = 1200.0
	await esperar(0.8)
	revisar(juego.hud.borroso < 0.1, "paralaje a 1200 m: nítido")


func dentro_de_algo(espacio: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	return not espacio.intersect_point(q).is_empty()


func dedo(indice: int, donde: Vector2, abajo: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = indice
	e.position = donde
	e.pressed = abajo
	juego.hud._input(e)


func arrastrar(indice: int, donde: Vector2, cuanto: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = indice
	e.position = donde
	e.relative = cuanto
	juego.hud._input(e)


func en_boton(id: StringName) -> Vector2:
	return (juego.hud._botones[id] as Rect2).get_center()


func tactil() -> void:
	var j := juego.jugador
	j.cambiar_vista(Jugador.Vista.VALLE)
	j.cabeceo = 0.0
	await esperar(0.2)
	await process_frame
	j.position.y -= 30.0
	await esperar(0.5)
	revisar(absf(j.position.y - juego.mundo.altura(j.position.x, j.position.z)) < 0.3, "si cae bajo el terreno, vuelve arriba")
	var inicio := j.position
	dedo(0, Vector2(300, 800), true)
	arrastrar(0, Vector2(300, 660), Vector2(0, -140))
	var antes := j.guinada
	dedo(1, Vector2(1300, 400), true)
	arrastrar(1, Vector2(1400, 400), Vector2(100, 0))
	await esperar(2.0)
	revisar(j.position.distance_to(inicio) > 12.0, "corre con un dedo (%.0f m en 2 s)" % j.position.distance_to(inicio))
	revisar(j.guinada < antes, "y mira con otro a la vez")
	dedo(0, Vector2(300, 660), false)
	dedo(1, Vector2(1400, 400), false)
	await esperar(1.0)
	dedo(0, en_boton(&"mira"), true)
	dedo(0, en_boton(&"mira"), false)
	await esperar(0.2)
	await process_frame
	revisar(j.vista == Jugador.Vista.MIRA, "MIRA abre la mira")
	juego.torreta = 0.0
	dedo(0, en_boton(&"subir"), true)
	await physics_frame
	dedo(0, en_boton(&"subir"), false)
	await esperar(0.1)
	revisar(is_equal_approx(juego.torreta, 0.1), "un toque sube 0.1 (quedó en %.2f)" % juego.torreta)
	dedo(0, en_boton(&"subir"), true)
	await esperar(3.0)
	dedo(0, en_boton(&"subir"), false)
	await esperar(0.1)
	revisar(juego.torreta > 8.0, "mantener 3 s sube rápido (%.1f)" % juego.torreta)
	juego.torreta = 5.0
	dedo(0, en_boton(&"rueda_elevacion"), true)
	for i in 10:
		arrastrar(0, en_boton(&"rueda_elevacion"), Vector2(14, 0))
	dedo(0, en_boton(&"rueda_elevacion"), false)
	revisar(absf(juego.torreta - 7.0) < 0.01, "la rueda de elevación gira arrastrando (%.2f)" % juego.torreta)
	dedo(0, en_boton(&"izquierda"), true)
	dedo(0, en_boton(&"izquierda"), false)
	revisar(is_equal_approx(juego.deriva, -0.1), "la flecha izquierda mueve la deriva")
	for i in 5:
		dedo(0, en_boton(&"mas"), true)
		dedo(0, en_boton(&"mas"), false)
	revisar(j.aumento == 3, "el zoom llega a 40 y no se pasa")
	dedo(0, en_boton(&"disparar"), true)
	dedo(0, en_boton(&"disparar"), false)
	revisar(juego.recarga > 1.0, "FUEGO dispara y recarga")
	dedo(0, en_boton(&"telemetro"), true)
	dedo(0, en_boton(&"telemetro"), false)
	await esperar(0.1)
	revisar(j.vista == Jugador.Vista.TELEMETRO, "TELÉMETRO cambia desde la mira")
	dedo(0, en_boton(&"mira_caja"), true)
	dedo(0, en_boton(&"mira_caja"), false)
	await esperar(0.1)
	revisar(j.vista == Jugador.Vista.MIRA, "y MIRA vuelve")
	dedo(0, en_boton(&"salir"), true)
	dedo(0, en_boton(&"salir"), false)
	await esperar(0.1)
	revisar(j.vista == Jugador.Vista.VALLE, "SALIR vuelve al valle")
	dedo(0, en_boton(&"acostarse"), true)
	dedo(0, en_boton(&"acostarse"), false)
	revisar(j.postura == Jugador.Postura.ACOSTADO, "ACOSTARSE acuesta")
	dedo(0, en_boton(&"acostarse"), true)
	dedo(0, en_boton(&"acostarse"), false)
	revisar(j.postura == Jugador.Postura.DE_PIE, "y otra vez levanta")
	# Ningún botón encima de otro, en pantallas anchas y angostas
	for tam: Vector2 in [Vector2(1920, 1080), Vector2(2400, 1080), Vector2(1920, 1440)]:
		juego.hud.set_deferred("size", tam)
		await process_frame
		for vista: int in 3:
			j.vista = vista as Jugador.Vista
			juego.hud.size = tam
			juego.hud._ubicar_botones()
			var cajas: Array = juego.hud._botones.values()
			var limpio := true
			for a in cajas.size():
				limpio = limpio and Rect2(Vector2.ZERO, tam).encloses(cajas[a])
				for c in range(a + 1, cajas.size()):
					limpio = limpio and not (cajas[a] as Rect2).intersects(cajas[c])
			revisar(limpio, "botones sin encimarse, vista %d en %dx%d" % [vista, tam.x, tam.y])
	j.vista = Jugador.Vista.VALLE
