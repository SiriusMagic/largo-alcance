extends SceneTree
## Pruebas automáticas:  godot --headless --path . -s pruebas/probar.gd
## Con  -- partida | telemetro | municion | tactil | inicio  corre solo esa parte (cada una con su propio XDG_DATA_HOME, se pueden correr a la vez).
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
	var partes := OS.get_cmdline_user_args()
	if partes.is_empty():
		partes = ["partida", "telemetro", "municion", "tactil", "inicio"]
	if "partida" in partes:
		print("Balística")
		balistica()
	juego = (load("res://juego/principal.tscn") as PackedScene).instantiate()
	root.add_child(juego)
	await esperar(1.0)
	print("        pantalla ", juego.hud.size)
	for parte in partes:
		print("Parte: ", parte)
		match parte:
			"partida": await partida()
			"telemetro": await telemetro_y_posturas()
			"municion": await municion_y_deriva()
			"tactil": await tactil()
			"inicio": await inicio()
			_: revisar(false, "no hay una parte con ese nombre")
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
	for hoja: StringName in [&"menu", &"provisiones"]:
		juego.hud.hoja = hoja
		juego.hud._ubicar_botones()
		var cajas: Array = juego.hud._botones.values()
		var limpio := cajas.size() >= 4
		for a in cajas.size():
			limpio = limpio and juego.hud._marco_hoja().encloses(cajas[a])
			for c in range(a + 1, cajas.size()):
				limpio = limpio and not (cajas[a] as Rect2).intersects(cajas[c])
		revisar(limpio, "hoja de %s: botones dentro y sin encimarse" % hoja)
	juego.hud.hoja = &""


func tocar(id: StringName) -> void:
	juego.hud._ubicar_botones()
	dedo(0, en_boton(id), true)
	dedo(0, en_boton(id), false)
	await process_frame


## Pantalla inicial: brújula, estado, clima, menú y provisiones.
func inicio() -> void:
	var j := juego.jugador
	var hud := juego.hud
	var vida := juego.vida
	j.cambiar_vista(Jugador.Vista.VALLE)
	revisar(absi(hud.cota() - 1420) <= 3, "el Mirador está a la cota %d" % hud.cota())
	# Brújula: girar a la derecha pasa por N, E, S y W, y cada rumbo coincide con hacia dónde mira de verdad
	var bien := true
	for grados in range(0, 360, 5):
		j.guinada = -deg_to_rad(grados)
		var frente := Basis(Vector3.UP, j.guinada) * Vector3.FORWARD
		var real := fposmod(rad_to_deg(atan2(frente.x, -frente.z)), 360.0)
		bien = bien and absf(angle_difference(deg_to_rad(hud.rumbo()), deg_to_rad(real))) < 0.001
	revisar(bien, "la brújula marca el rumbo real en toda la vuelta")
	var orden: Array = Hud.RUMBOS.keys()
	revisar(orden == [0, 45, 90, 135, 180, 225, 270, 315] and Hud.RUMBOS.values() == ["N", "NE", "E", "SE", "S", "SW", "W", "NW"], "puntos cardinales en orden, cada 45 grados")
	j.guinada = 0.0
	revisar(juego.clima.texto().contains(",") and not juego.clima.texto().contains("."), "clima con coma: «%s»" % juego.clima.texto())
	revisar(is_equal_approx(snappedf(Supervivencia.new().kilos(45), 0.1), 12.4), "la mochila empieza en %s kg" % Hud.decimal(Supervivencia.new().kilos(45)))
	# Menú: detiene el juego de verdad
	await tocar(&"menu")
	revisar(paused and hud.hoja == &"menu", "MENÚ detiene el juego")
	var agua := vida.agua
	var tiempo := juego.clima.tiempo
	await esperar(0.5)
	revisar(vida.agua == agua and juego.clima.tiempo == tiempo, "en pausa no pasa el tiempo")
	await tocar(&"lluvia")
	revisar(juego.clima.lluvia == Clima.Lluvia.NADA and not juego._voces[&"lluvia"].playing, "la lluvia se apaga")
	await tocar(&"lluvia")
	revisar(juego.clima.lluvia == Clima.Lluvia.LIGERA, "y vuelve")
	await tocar(&"sonido")
	revisar(AudioServer.is_bus_mute(0), "SONIDO silencia")
	await tocar(&"sonido")
	await tocar(&"seguir")
	revisar(not paused and hud.hoja == &"", "CONTINUAR sigue la partida")
	# Provisiones
	vida.agua = 50.0
	var kilos := vida.kilos(45)
	await tocar(&"provisiones")
	revisar(paused, "PROVISIONES detiene el juego")
	await tocar(&"usar_agua")
	revisar(is_equal_approx(vida.agua, 85.0) and vida.cantidad[&"agua"] == 2, "beber sube 35 y gasta una botella")
	revisar(is_equal_approx(kilos - vida.kilos(45), 0.75), "y la mochila pesa 0,75 kg menos")
	vida.cantidad[&"racion"] = 0
	vida.comida = 10.0
	await tocar(&"usar_racion")
	revisar(vida.comida == 10.0 and vida.cantidad[&"racion"] == 0, "sin raciones no se come")
	await tocar(&"seguir")
	# Cansancio
	vida.descanso = 0.0
	revisar(vida.aguante() < 0.6, "sin descanso se corre menos")
	vida.descanso = 80.0
	vida.comida = 80.0
	revisar(vida.aguante() == 1.0, "descansado corre normal")
	j.postura = Jugador.Postura.ACOSTADO
	await esperar(1.0)
	revisar(vida.descanso > 80.0, "acostado y quieto se descansa")
	j.postura = Jugador.Postura.DE_PIE
	# Pila del telémetro
	vida.pila = 1.0
	j.cambiar_vista(Jugador.Vista.TELEMETRO)
	j.mirar_a(juego.blancos[0].centro())
	await esperar(0.2)
	juego.medir()
	await esperar(0.6)
	revisar(vida.pila == 0.0 and juego.hud.distancia > 0.0, "cada medida gasta 1 % de pila")
	juego.medir()
	revisar("pila" in juego.hud.aviso, "sin pila avisa: «%s»" % juego.hud.aviso)
	revisar(not juego.lluvia.visible, "con el telémetro no se dibuja lluvia encima")
