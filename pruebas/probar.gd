extends SceneTree
## Pruebas automáticas:  godot --headless --path . -s pruebas/probar.gd
## Con  -- partida | telemetro | municion | tactil | inicio | mochila | guardias | base | tienda | apoyo | noche | completa | camioneta | escuadra | nocturna | abortar | heridas | casas | selva | misiones | equipar | trece | senas | catorce | quince | paisaje | animales | mover | deposito | salida | francotirar | marcar | panel | sentir | lluvia | pausa | bajada | soldado | ruedas | inteligente | blindaje | gente | nevada | caceria | protector | paredes | caminar | sin_bloqueos | desde_la_mochila | punteria | escondite | arranque | modelos | agarre | junto  corre solo esa parte (cada una con su propio XDG_DATA_HOME, se pueden correr a la vez).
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


func cuadros(n: int) -> void:
	for i in n:
		await process_frame


func correr() -> void:
	var partes := OS.get_cmdline_user_args()
	if partes.is_empty():
		partes = ["partida", "telemetro", "municion", "tactil", "inicio", "mochila", "guardias", "base", "tienda", "apoyo", "noche", "completa", "camioneta", "escuadra", "nocturna", "abortar", "heridas", "casas", "selva", "misiones", "equipar", "trece", "senas", "catorce", "quince", "paisaje", "animales", "mover", "deposito", "salida", "francotirar", "marcar", "equipo", "gestos", "cama", "roca", "panel", "sentir", "lluvia", "pausa", "bajada", "soldado", "ruedas", "inteligente", "blindaje", "gente", "nevada", "caceria", "paredes", "caminar", "sin_bloqueos", "desde_la_mochila", "punteria", "escondite", "arranque", "modelos", "agarre", "junto", "mira", "vida", "cargar_armas", "placas", "faltas", "personajes", "voces", "aumentos", "reticulas", "vidrio", "pisos", "cubrirse", "medico", "cajas", "dia", "noche_nueva", "silencio", "derribo", "arrastrar", "a_medias", "imposible", "compatibles", "operadores", "ruinas", "ruinas_nieve", "ruinas_selva", "sombra", "repisa", "escombros", "mapa_mundo", "mapa_dedos", "escala", "escala_ayuda", "corporal", "agua", "ventana", "ribera", "vidrio_casa", "orilla", "orilla_mal", "bote", "dron_vuelo", "dron_camara", "dron_senala", "dron_enlace", "dron_mapas", "de_lejos", "territorio_mapa", "territorio_sectores", "territorio_dormidos", "territorio_ruido", "territorio_encargo", "vivac", "tableta", "contratos", "territorio_guarda", "suelo", "acustica", "aire", "campo", "medir_lejos", "tiro_largo", "pasos", "cuestas", "cansancio", "kilos", "anemometro", "miras_de_cada", "miras_taller", "punto_fijo", "fusil_con_lente", "bipode_suelo", "bipode_bordes", "bipode_mapas", "sin_flotar", "diadema", "peso", "cara", "mochila_suelo", "mochila_te_vas", "sacos_plan", "sacos_armar", "sacos_tiro", "sacos_tronera", "sacos_pasar", "sacos_guarda", "sacos_cama", "sacos_casas", "salto_numeros", "salto_vela", "salto_ardilla", "salto_tarde", "salto_tierra", "salto_ladera", "salto_compra", "salto_escuadra", "salto_visto", "patrullas_ruedas", "patrullas_bajan", "manejar_ruedas", "ruedas_guarda", "ruedas_mapas", "vigia", "dron_chico", "helicoptero_vuela", "helicoptero_cae", "helicoptero_enemigo", "helicoptero_salta", "misil_mapa", "misil_luz"]
	if "partida" in partes:
		print("Balística")
		balistica()
	Principal.con_guardias = false    # solo salen en su parte
	Principal.campana = Campana.new()
	Principal.en_base = "base" in partes or "tienda" in partes or "deposito" in partes or "salida" in partes or "equipo" in partes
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
			"mochila": await mochila()
			"guardias": await guardias()
			"base": await base()
			"tienda": await tienda()
			"apoyo": await apoyo()
			"noche": await noche()
			"completa": await completa()
			"camioneta": await camioneta()
			"escuadra": await escuadra()
			"nocturna": await nocturna()
			"abortar": await abortar()
			"heridas": await heridas()
			"casas": await casas()
			"selva": await selva()
			"mover", "deposito", "salida", "francotirar", "marcar", "equipo", "gestos", "cama", "roca": await Diecisiete.new(self).call(parte)
			"panel", "sentir", "lluvia", "pausa", "bajada", "soldado": await Dieciocho.new(self).call(parte)
			"ruedas", "inteligente", "blindaje", "gente", "nevada", "caceria": await Diecinueve.new(self).call(parte)
			"paredes", "caminar", "sin_bloqueos", "desde_la_mochila", "punteria", "escondite": await Veinte.new(self).call(parte)
			"arranque": await PruebaAbrir.new(self).arranque()
			"modelos": await Veintiuno.new(self).modelos()
			"agarre": await Veintiuno.new(self).nieve()
			"junto": await Veintiuno.new(self).junto()
			"mira", "vida", "cargar_armas", "placas", "faltas", "personajes", "voces": await Veintidos.new(self).call(parte)
			"aumentos", "reticulas", "vidrio": await Veintitres.new(self).call(parte)
			"pisos", "cubrirse", "medico", "cajas", "dia", "noche_nueva", "silencio", "derribo", "arrastrar", "a_medias", "imposible", "compatibles", "operadores": await Veintiseis.new(self).call(parte)
			"ruinas", "ruinas_nieve", "ruinas_selva", "sombra", "repisa", "escombros", "mapa_mundo", "mapa_dedos": await Veintisiete.new(self).call(parte)
			"escala", "escala_ayuda": await Veintiocho.new(self).call(parte)
			"corporal": await Veintinueve.new(self).call(parte)
			"puesto_valle", "puesto_finca", "buscado_valle", "buscado_finca", "otro_hombre", "un_civil", "huye", "foto", "parecidos": await Treinta.new(self).call(parte)
			"nidos", "pistas", "te_afina", "duelo": await TreintaYUno.new(self).call(parte)
			"agua", "ventana", "ribera", "vidrio_casa", "orilla", "orilla_mal", "bote": await TreintaYDos.new(self).call(parte)
			"dron_vuelo", "dron_camara", "dron_senala", "dron_enlace", "dron_mapas", "de_lejos": await TreintaYTres.new(self).call(parte)
			"aire", "campo", "medir_lejos", "tiro_largo": await TreintaYSeis.new(self).call(parte)
			"pasos", "cuestas", "cansancio", "kilos", "anemometro": await TreintaYSiete.new(self).call(parte)
			"mochila_suelo", "mochila_te_vas", "sacos_plan", "sacos_armar", "sacos_tiro", "sacos_tronera", "sacos_pasar", "sacos_guarda", "sacos_cama", "sacos_casas": await TreintaYNueve.new(self).call(parte)
			"vivac", "tableta", "contratos", "territorio_guarda", "suelo", "acustica": await TreintaYCinco.new(self).call(parte)
			"territorio_mapa", "territorio_sectores", "territorio_dormidos", "territorio_ruido", "territorio_encargo": await TreintaYCuatro.new(self).call(parte)
			"miras_de_cada", "miras_taller", "punto_fijo", "fusil_con_lente", "bipode_suelo", "bipode_bordes", "bipode_mapas", "sin_flotar", "diadema", "peso", "cara": await TreintaYOcho.new(self).call(parte)
			"salto_numeros", "salto_vela", "salto_ardilla", "salto_tarde", "salto_tierra", "salto_ladera", "salto_compra", "salto_escuadra", "salto_visto": await Cuarenta.new(self).call(parte)
			"patrullas_ruedas", "patrullas_bajan", "manejar_ruedas", "ruedas_guarda", "ruedas_mapas", "vigia", "dron_chico": await CuarentaYUno.new(self).call(parte)
			"helicoptero_vuela", "helicoptero_cae", "helicoptero_enemigo", "helicoptero_salta", "misil_mapa", "misil_luz": await CuarentaYDos.new(self).call(parte)
			"misiones": await misiones()
			"equipar": await equipar()
			"trece": await trece()
			"senas": await senas()
			"catorce": await catorce()
			"quince": await quince()
			"paisaje": await paisaje()
			"animales": await animales()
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
	revisar(datos.alturas.size() == (TerrenoDatos.LADO + 1) * (TerrenoDatos.LARGO + 1), "alturas completas")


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
		juego.cargador = juego.inventario.puesto.caben()
		juego.disparar()
		await esperar(5.0)
		# A 400 m la bala cae menos de un metro: la primera placa perdona, a propósito
		if b == juego.blancos[0]:
			b.levantar()
			await esperar(0.6)
		revisar(b.en_pie, "%s: sin corregir falla («%s»)" % [b.name, juego.hud.aviso])
		# Solo con la tarjeta, como haría una persona: la fila más cercana
		juego.torreta = snappedf(juego.hud._tarjeta[_fila()].y, 0.1)
		juego.recarga = 0.0
		juego.cargador = juego.inventario.puesto.caben()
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
	revisar(juego.cargador == 2 and juego.reserva == 1, "cambia por el cargador más lleno: 2 en el rifle y 1 de reserva")
	# Sin otro cargador mejor, las sueltas entran de una en una y en orden
	juego.reserva = 0
	juego.inventario.guardar(Objeto.nuevo(&"caja_perforante", 2))
	juego.empezar_a_recargar()
	await esperar(2.0)
	revisar(juego.cargador == 4 and juego.reserva == 0 and juego.inventario.puesto.tiros.back() == &"perforante", "sueltas: entran de una en una, y la última sale primero")
	# La mira solo lleva zoom, elevación y deriva
	juego.hud._ubicar_botones()
	revisar(not juego.hud._botones.has(&"rueda_paralaje") and juego.hud._botones.has(&"rueda_elevacion") and juego.hud._botones.has(&"rueda_deriva") and not juego.desenfoque.visible, "mira simple: zoom, elevación y deriva")


## La fila de la tarjeta de tiro más cercana a lo último que se midió.
func _fila() -> int:
	var mejor := 0
	for i in juego.hud._tarjeta.size():
		if absf(juego.hud._tarjeta[i].x - juego.hud.distancia) < absf(juego.hud._tarjeta[mejor].x - juego.hud.distancia):
			mejor = i
	return mejor


func dentro_de_algo(espacio: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	return not espacio.intersect_point(q).is_empty()


func dedo(indice: int, donde: Vector2, abajo: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = indice
	e.position = donde
	e.pressed = abajo
	_llega(e)


## Con AJUSTES abierto, el toque se queda ahí.
func _llega(e: InputEvent) -> void:
	if juego.panel_ajustes.visible:
		juego.panel_ajustes._input(e)
	else:
		juego.hud._input(e)


func arrastrar(indice: int, donde: Vector2, cuanto: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = indice
	e.position = donde
	e.relative = cuanto
	_llega(e)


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
	# Poca palanca: paso silencioso
	var base := juego.hud.palanca_base()
	dedo(0, base, true)
	arrastrar(0, base + Vector2(0, -50), Vector2(0, -50))
	await esperar(1.5)
	var lento := Vector2(j.velocity.x, j.velocity.z).length()
	var ruido_lento := juego.vida.ruido
	arrastrar(0, base + Vector2(0, -125), Vector2(0, -75))
	await esperar(1.5)
	var normal := Vector2(j.velocity.x, j.velocity.z).length()
	revisar(lento > 0.5 and lento < 1.8 and normal > 2.2 and normal < 3.3, "paso silencioso %.1f m/s y normal %.1f m/s" % [lento, normal])
	# Más arriba del borde: carrera fija, y sigue al soltar
	arrastrar(0, base + Vector2(0, -200), Vector2(0, -75))
	dedo(0, base + Vector2(0, -200), false)
	var antes := j.guinada
	dedo(1, Vector2(1100, 400), true)
	arrastrar(1, Vector2(1200, 400), Vector2(100, 0))
	await esperar(2.0)
	var rapido := Vector2(j.velocity.x, j.velocity.z).length()
	revisar(juego.hud.carrera and rapido > 3.8, "carrera fija sin el pulgar: %.1f m/s" % rapido)
	revisar(j.guinada < antes, "y mira con otro dedo a la vez")
	revisar(juego.vida.ruido > ruido_lento + 0.15 and juego.vida.pulso > 80.0, "correr hace más ruido y sube el pulso (%d)" % roundi(juego.vida.pulso))
	revisar(j.position.distance_to(inicio) > 8.0, "avanzó %.0f m" % j.position.distance_to(inicio))
	dedo(1, Vector2(1200, 400), false)
	dedo(0, base, true)
	arrastrar(0, base + Vector2(0, 80), Vector2(0, 80))
	revisar(not juego.hud.carrera, "stick abajo corta la carrera")
	dedo(0, base, false)
	juego.hud.carrera = true
	dedo(0, en_boton(&"acostarse"), true)
	dedo(0, en_boton(&"acostarse"), false)
	revisar(not juego.hud.carrera and j.postura == Jugador.Postura.ACOSTADO, "ACOSTARSE corta la carrera")
	j.postura = Jugador.Postura.DE_PIE
	await esperar(1.0)
	# Inclinarse corre la cabeza, y mirar libre no mueve el cuerpo
	var ojo := j.ojos()
	dedo(0, en_boton(&"inclinar_der"), true)
	dedo(0, en_boton(&"inclinar_der"), false)
	await esperar(1.0)
	var corrido := (j.ojos() - ojo).dot(Basis(Vector3.UP, j.guinada).x)
	revisar(absf(corrido - Jugador.ASOMO) < 0.05, "inclinarse a la derecha asoma %.2f m" % corrido)
	dedo(0, en_boton(&"inclinar_der"), true)
	dedo(0, en_boton(&"inclinar_der"), false)
	antes = j.guinada
	dedo(0, en_boton(&"mirar"), true)
	arrastrar(0, en_boton(&"mirar") + Vector2(-200, 0), Vector2(-200, 0))
	await esperar(0.2)
	revisar(j.mirada.x > 0.5 and j.guinada == antes, "MIRAR gira la cabeza %.0f grados y no el cuerpo" % rad_to_deg(j.mirada.x))
	dedo(0, en_boton(&"mirar"), false)
	await esperar(1.0)
	revisar(j.mirada == Vector2.ZERO, "y al soltar vuelve al frente")
	dedo(0, en_boton(&"aire"), true)
	await esperar(1.0)
	revisar(juego.vida.aire < 95.0, "AGUANTAR AIRE gasta aire (%d %%)" % roundi(juego.vida.aire))
	dedo(0, en_boton(&"aire"), false)
	await esperar(1.0)
	await modos_de_mira()
	juego._al_tocar(&"mira")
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
	revisar(j.aumento == 4 and j.zoom() == 25.0, "el zoom de la 5-25 llega a 25 y no se pasa")
	dedo(0, en_boton(&"fuego"), true)
	dedo(0, en_boton(&"fuego"), false)
	revisar(juego.recarga > 1.0, "FUEGO dispara y recarga")
	dedo(0, en_boton(&"telemetro"), true)
	dedo(0, en_boton(&"telemetro"), false)
	await esperar(0.1)
	revisar(j.vista == Jugador.Vista.TELEMETRO, "TELÉMETRO cambia desde la mira")
	dedo(0, en_boton(&"mira_caja"), true)
	dedo(0, en_boton(&"mira_caja"), false)
	await esperar(0.1)
	revisar(j.vista == Jugador.Vista.MIRA, "y MIRA vuelve")
	dedo(0, en_boton(&"mira"), true)
	dedo(0, en_boton(&"mira"), false)
	await esperar(0.1)
	revisar(j.vista == Jugador.Vista.VALLE, "la X vuelve al valle")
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
			var todas: Dictionary = juego.hud._botones.merged(juego.hud._pasivos)
			var limpio := sin_encimar(todas, [], Rect2(Vector2.ZERO, tam))
			revisar(limpio, "botones sin encimarse, vista %d en %dx%d" % [vista, tam.x, tam.y])
	j.vista = Jugador.Vista.VALLE
	j.vista = Jugador.Vista.VALLE
	juego.hud.bulto_cerca = juego.inventario.bultos[0]
	juego.hud.eligiendo = true
	juego.hud._ubicar_botones()
	revisar(sin_encimar(juego.hud._botones, ["rapido"], Rect2(Vector2.ZERO, juego.hud.size)), "acceso rápido abierto y REGISTRAR sin encimarse")
	juego.hud.eligiendo = false
	juego.hud.hoja = &"menu"
	juego.hud._ubicar_botones()
	revisar(juego.hud._botones.size() == Hud.MENU.size() + Hud.MENU_CHICO.size() and sin_encimar(juego.hud._botones, [], juego.hud._marco_hoja()), "menú: botones dentro y sin encimarse")
	for hoja: StringName in [&"dejar", &"editor"]:
		juego.hud.hoja = hoja
		juego.hud._ubicar_botones()
		var botones: Dictionary = juego.hud._botones if hoja == &"dejar" else juego.hud._ed
		revisar(botones.size() >= (2 if hoja == &"dejar" else 7) and sin_encimar(botones, [], juego.hud._marco_hoja() if hoja == &"dejar" else juego.hud._marco_editor()), "%s: botones dentro y sin encimarse" % hoja)
	juego.hud.hoja = &""
	await editor()


## Los cuatro modos del botón MIRA, con dedos de verdad.
func modos_de_mira() -> void:
	var j := juego.jugador
	var donde := en_boton(&"mira")
	var de_antes := Ajustes.apuntar
	Ajustes.apuntar = Ajustes.Apuntar.MANTEN
	dedo(0, donde, true)
	await esperar(0.5)
	revisar(j.vista == Jugador.Vista.MIRA, "MANTÉN: con el dedo puesto, mira")
	var libre := juego.hud.centro_mira()
	dedo(1, libre, true)
	var iba := j.guinada
	arrastrar(1, libre + Vector2(60, 0), Vector2(60, 0))
	await physics_frame
	await physics_frame
	revisar(j.guinada != iba and j.vista == Jugador.Vista.MIRA, "y con el otro dedo se mueve la mira")
	dedo(1, libre + Vector2(60, 0), false)
	dedo(0, donde, false)
	await esperar(0.1)
	revisar(j.vista == Jugador.Vista.VALLE, "al soltar, vuelve a la cadera")
	dedo(0, donde, true)
	await esperar(0.1)
	await process_frame
	dedo(1, en_boton(&"fijar_mira"), true)
	dedo(1, en_boton(&"fijar_mira"), false)
	dedo(0, donde, false)
	await esperar(0.1)
	revisar(j.vista == Jugador.Vista.MIRA, "FIJAR la deja puesta al soltar")
	await process_frame
	dedo(1, en_boton(&"mira"), true)
	dedo(1, en_boton(&"mira"), false)
	await esperar(0.1)
	revisar(j.vista == Jugador.Vista.VALLE, "y la X la quita")
	# Con un arma de apoyo sube a la cara
	juego.empunar(&"pistola")
	await esperar(0.6)
	dedo(0, donde, true)
	await esperar(0.4)
	revisar(j.apuntando and j._apunta > 0.95 and j.vista == Jugador.Vista.VALLE, "con la pistola, el arma sube a la cara")
	dedo(0, donde, false)
	await esperar(0.1)
	revisar(not j.apuntando, "y baja al soltar")
	Ajustes.apuntar = Ajustes.Apuntar.TOCAR
	dedo(0, donde, true); dedo(0, donde, false)
	await esperar(0.3)
	var fija := j.apuntando
	dedo(0, donde, true); dedo(0, donde, false)
	await esperar(0.1)
	revisar(fija and not j.apuntando, "TOCAR: un toque la sube y otro la baja")
	Ajustes.apuntar = Ajustes.Apuntar.HIBRIDA
	dedo(0, donde, true)
	await esperar(0.1)
	dedo(0, donde, false)
	await esperar(0.2)
	fija = j.apuntando
	dedo(0, donde, true)
	await esperar(0.1)
	dedo(0, donde, false)
	await esperar(0.1)
	var baja := not j.apuntando
	dedo(0, donde, true)
	await esperar(0.5)
	var sostiene := j.apuntando
	dedo(0, donde, false)
	await esperar(0.1)
	revisar(fija and baja and sostiene and not j.apuntando, "HÍBRIDA: toque corto la deja fija, mantener la suelta")
	Ajustes.apuntar = Ajustes.Apuntar.DOBLE
	dedo(0, donde, true); dedo(0, donde, false)
	await esperar(0.5)
	var uno := j.apuntando
	dedo(0, donde, true); dedo(0, donde, false)
	await esperar(0.08)
	dedo(0, donde, true); dedo(0, donde, false)
	await esperar(0.1)
	revisar(not uno and j.apuntando, "DOBLE TOQUE: hacen falta dos seguidos")
	j.apuntando = false
	Ajustes.apuntar = de_antes
	# FUEGO que apunta solo: tira al soltar y luego baja la mira
	juego.empunar(&"rifle")
	Ajustes.al_tiro[&"rifle"] = true
	await esperar(0.6)
	juego.cargador = 5
	juego.recarga = 0.0
	dedo(0, en_boton(&"fuego"), true)
	await esperar(0.4)
	var mira := j.vista == Jugador.Vista.MIRA and juego.cargador == 5
	dedo(0, donde, false)
	await esperar(0.1)
	var salio := juego.cargador == 4
	await esperar(0.7)
	revisar(mira and salio and j.vista == Jugador.Vista.VALLE, "APUNTA SOLO: FUEGO mira, al soltar tira y vuelve")
	Ajustes.al_tiro.erase(&"rifle")
	juego.recarga = 0.0
	juego._al_tocar(&"fuego")
	await esperar(0.1)
	revisar(juego.cargador == 3 and j.vista == Jugador.Vista.VALLE, "DE CADERA: tira sin mirar")
	juego.recarga = 0.0
	# Tarjetas: la otra arma, y la puesta recarga
	await tocar(&"arma_2")
	revisar(juego.arma == &"pistola" and juego._cambio > 0.3, "tocar la otra tarjeta cambia de arma")
	await esperar(0.6)
	juego._al_tocar(&"pistola")
	revisar(juego.arma == &"rifle", "el botón de la pistola vuelve a la que tenías")
	await esperar(0.6)
	await tocar(&"arma_1")
	revisar(juego.recargando > 0.0, "tocar la tarjeta puesta recarga")
	juego._al_tocar(&"pistola")
	revisar(juego.recargando == 0.0, "y cambiar de arma corta la recarga")
	await esperar(0.6)
	juego._al_tocar(&"pistola")
	await esperar(0.6)
	# Primera y tercera persona, y el salto
	Ajustes.primera = true
	await esperar(0.5)
	revisar(absf(j._camara.global_position.y - j.position.y - 1.62) < 0.05 and not j._figura._cuello.visible and j.en_mano.visible, "primera persona: ojos a 1,62 m, sin cabeza y con el arma en la mano")
	j.postura = Jugador.Postura.AGACHADO
	await esperar(0.5)
	var bajo := j._camara.global_position.y - j.position.y
	j.postura = Jugador.Postura.ACOSTADO
	await esperar(0.6)
	revisar(absf(bajo - 1.10) < 0.05 and absf(j._camara.global_position.y - j.position.y - 0.42) < 0.05, "agachado a 1,10 y acostado a 0,42")
	await tocar(&"persona")
	await esperar(0.2)
	revisar(not Ajustes.primera and j._figura.visible and not j.en_mano.visible, "3ª PERSONA vuelve a mostrar el cuerpo")
	await tocar(&"persona")
	await tocar(&"saltar")
	await esperar(0.3)
	revisar(j.postura == Jugador.Postura.AGACHADO and not j.saltando, "acostado, SALTAR primero te incorpora")
	juego.vida.piernas = 100.0
	var suelo := j.position.y
	var ruido := juego.vida.ruido
	await tocar(&"saltar")
	var alto := 0.0
	var oido := 0.0
	for i in 60:
		await physics_frame
		alto = maxf(alto, j.position.y - suelo)
		oido = maxf(oido, juego.vida.ruido)
	revisar(alto > 0.55 and alto < 1.0 and not j.saltando and j.is_on_floor(), "salta %.2f m y cae" % alto)
	revisar(juego.vida.piernas < 95.0 and oido > ruido + 0.25, "saltar cansa y se oye al caer")
	juego.vida.piernas = 3.0
	await tocar(&"saltar")
	await esperar(0.1)
	revisar(not j.saltando, "sin aliento no salta")
	juego.vida.piernas = 100.0
	# Botiquín rápido y granada
	juego.vida.herir(30.0, &"torax")
	var salud := juego.vida.salud
	await tocar(&"botiquin")
	revisar(juego.usando(), "empieza a curarse")
	await esperar(5.0)
	revisar(juego.vida.salud > salud, "el botón + cura (%d a %d)" % [roundi(salud), roundi(juego.vida.salud)])
	juego.vida.usar(&"kit_medico")
	juego.inventario.guardar(Objeto.nuevo(&"granada", 1))
	await tocar(&"granada")
	var volando := juego.get_children().filter(func(n: Node) -> bool: return n is Granada)
	revisar(volando.size() == 1 and juego.inventario.cuantos(&"granada") == 0, "lanza la granada y la gasta")
	await esperar(3.0)
	var lejos := (volando[0] as Granada).global_position.distance_to(j.global_position)
	await esperar(1.4)
	revisar(lejos > 9.0 and not is_instance_valid(volando[0]), "cae a %.0f m y estalla" % lejos)
	j.cabeceo = 0.0


## Mover y agrandar botones, y que se guarde.
func editor() -> void:
	var hud := juego.hud
	Ajustes.botones = {}
	juego._al_tocar(&"editor")
	hud._ubicar_botones()
	var antes := Mando.caja(&"saltar", hud.size, hud._margen)
	dedo(0, antes.get_center(), true)
	arrastrar(0, antes.get_center() + Vector2(120, 200), Vector2(120, 200))
	dedo(0, antes.get_center() + Vector2(120, 200), false)
	var ahora := Mando.caja(&"saltar", hud.size, hud._margen)
	revisar(hud.elegido == &"saltar" and ahora.get_center().distance_to(antes.get_center() + Vector2(120, 200)) < 2.0, "arrastrar mueve el botón")
	for i in 3:
		dedo(0, (hud._ed[&"ed_mas"] as Rect2).get_center(), true)
		dedo(0, (hud._ed[&"ed_mas"] as Rect2).get_center(), false)
	revisar(is_equal_approx(Mando.caja(&"saltar", hud.size, hud._margen).size.x, antes.size.x * 1.3), "+ lo agranda al 130 %")
	dedo(0, (hud._ed[&"ed_guardar"] as Rect2).get_center(), true)
	dedo(0, (hud._ed[&"ed_guardar"] as Rect2).get_center(), false)
	revisar(hud.hoja == &"" and not paused, "GUARDAR vuelve al juego")
	Ajustes.botones = {}
	Ajustes._leido = false
	Ajustes.leer()
	revisar(Ajustes.botones.has(&"saltar") and is_equal_approx(Ajustes.botones[&"saltar"][2], 1.3), "y queda guardado para la próxima vez")
	juego._al_tocar(&"editor")
	hud._ubicar_botones()
	dedo(0, (hud._ed[&"ed_todo"] as Rect2).get_center(), true)
	dedo(0, (hud._ed[&"ed_todo"] as Rect2).get_center(), false)
	revisar(Ajustes.botones.is_empty(), "RESTABLECER los devuelve a su sitio")
	dedo(0, (hud._ed[&"ed_salir"] as Rect2).get_center(), true)
	dedo(0, (hud._ed[&"ed_salir"] as Rect2).get_center(), false)
	revisar(Ajustes.botones.has(&"saltar"), "y CANCELAR deja lo que había")
	Ajustes.botones = {}
	juego._al_tocar(&"menu")
	juego._al_tocar(&"config")
	await cuadros(3)
	var panel := juego.panel_ajustes
	panel.tocar(&"pes_campana")
	panel._ubicar()
	var barra := panel._barra_de(panel._filas[1][1], panel._filas[1][0][4])
	dedo(0, Vector2(barra.position.x + barra.size.x * 0.5, barra.get_center().y), true)
	arrastrar(0, barra.end - Vector2(0, barra.size.y * 0.5), Vector2(50, 0))
	dedo(0, barra.end - Vector2(0, barra.size.y * 0.5), false)
	await cuadros(2)
	revisar(panel.visible and Ajustes.sensibilidad == 100, "la barra de sensibilidad llega a 100")
	Ajustes.sensibilidad = 65
	panel.tocar(&"guardar")
	revisar(not panel.visible and hud.hoja == &"menu" and paused, "GUARDAR Y SALIR vuelve a la pausa")
	await tocar(&"seguir")
	Ajustes.guardar()


func sin_encimar(botones: Dictionary, _nada: Array, marco: Rect2) -> bool:
	var cajas: Array = botones.values()
	var ids: Array = botones.keys()
	var bien := true
	for a in cajas.size():
		if not marco.encloses(cajas[a]):
			print("        se sale: ", ids[a], " ", cajas[a])
			bien = false
		for c in range(a + 1, cajas.size()):
			if Mando.chocan(ids[a], cajas[a], ids[c], cajas[c]):
				print("        se enciman: ", ids[a], " y ", ids[c])
				bien = false
	return bien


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
	# Menú: detiene el juego de verdad
	await tocar(&"menu")
	revisar(paused and hud.hoja == &"menu", "MENÚ detiene el juego")
	var agua := vida.agua
	var tiempo := juego.clima.tiempo
	await esperar(0.5)
	revisar(vida.agua == agua and juego.clima.tiempo == tiempo, "en pausa no pasa el tiempo")
	var cielos := {}
	var calla := true
	for i in 6:
		await tocar(&"lluvia")
		cielos[juego.clima.cielo] = true
		juego._llueve = juego.clima.agua()
		juego._oir_lluvia(0.5)
		calla = calla and (juego._lluvia_fuera.volume_db > -45.0) == (juego.clima.lluvia != Clima.Lluvia.NADA)
	revisar(cielos.size() == 6 and calla and juego.clima.fijo, "CIELO pasa por los seis y la lluvia suena solo cuando llueve")
	juego.clima.fijo = false
	juego.clima.poner(Clima.Cielo.LLUVIA)
	juego.poner_lluvia(Clima.Lluvia.LIGERA)
	await tocar(&"sonido")
	revisar(AudioServer.is_bus_mute(0), "SONIDO silencia")
	await tocar(&"sonido")
	await tocar(&"seguir")
	revisar(not paused and hud.hoja == &"", "CONTINUAR sigue la partida")
	# Acceso rápido
	vida.agua = 50.0
	await tocar(&"rapido")
	await esperar(4.0)
	revisar(vida.agua > 84.0 and juego.inventario.cuantos(&"agua") == 1, "uso rápido: beber sube 35 y gasta una cantimplora")
	await tocar(&"rapido_mas")
	revisar(hud.eligiendo and hud.opciones_rapidas().size() >= 5, "▲ abre la lista con %d cosas" % hud.opciones_rapidas().size())
	await tocar(&"elegir_racion")
	revisar(juego.inventario.rapido == &"racion" and not hud.eligiendo, "y se elige otra")
	# Cuerpo
	vida.descanso = 0.0
	revisar(vida.velocidad(0.7) < 0.55, "sin descanso se anda más lento")
	vida.descanso = 80.0
	revisar(vida.velocidad(0.6) - vida.velocidad(0.9) > (vida.velocidad(0.3) - vida.velocidad(0.6)) * 1.15, "pasado el 60 %% de carga, cada kilo pesa más (%d %% con la mitad, %d %% casi lleno)" % [roundi(vida.velocidad(0.5) * 100), roundi(vida.velocidad(0.95) * 100)])
	revisar(not vida.puede_correr(1.05), "con sobrecarga no se corre")
	j.postura = Jugador.Postura.ACOSTADO
	await esperar(1.0)
	revisar(vida.descanso > 80.0, "acostado y quieto se descansa")
	j.postura = Jugador.Postura.DE_PIE
	temperatura()
	# Pila del telémetro
	vida.pila = 1.0
	j.cambiar_vista(Jugador.Vista.TELEMETRO)
	j.mirar_a(juego.blancos[0].centro())
	await esperar(0.2)
	juego.energia._falta = 5.0          # que el cargador portátil no la llene justo ahora
	vida.pila = 1.0
	juego.medir()
	await esperar(0.6)
	revisar(vida.pila == 0.0 and juego.hud.distancia > 0.0, "cada medida gasta 1 %% de pila (%s, %s)" % [vida.pila, juego.hud.distancia])
	juego.medir()
	revisar("pila" in juego.hud.aviso, "sin pila avisa: «%s»" % juego.hud.aviso)
	revisar(not juego.lluvia.visible, "con el telémetro no se dibuja lluvia encima")


## El cuerpo en distintos ambientes, adelantando minutos.
func temperatura() -> void:
	var llueve := {"lluvia": 1.0, "viento": 6.0, "grados": 18.0, "cota": 1420.0}
	var seco := {"lluvia": 0.0, "viento": 3.0, "grados": 18.0, "cota": 1420.0}
	var casos: Array = [
		["15 min quieto bajo la lluvia", 0.0, 0.71, llueve, 15, false], ["15 min quieto en seco", 0.0, 0.71, seco, 15, false],
		["5 min corriendo en seco", 11.0, 0.71, seco, 5, false], ["15 min con abrigo bajo la lluvia", 0.0, 0.71, llueve, 9, true]]
	var grados: Array[float] = []
	for c: Array in casos:
		var v := Supervivencia.new()
		if c[5]:
			v.usar(&"abrigo")
		for i in (c[4] as int) * 60 * 5:
			v.avanzar(c[1], 0, c[2], 0.0, c[3], 0.2)
		grados.append(v.temperatura)
		print("        %s: %.1f °C %s, pulso %d, agua %d" % [c[0], v.temperatura, v.texto_temperatura(), v.pulso, v.agua])
	revisar(grados[0] < 35.9 and grados[1] > 35.9 and grados[2] > 37.2 and grados[3] > 35.9, "la lluvia enfría, correr calienta y el abrigo protege")


# --- Mochila -----------------------------------------------------------------

func ver_todo(c: Contenedor) -> bool:
	for a in c.objetos:
		if not c.cabe(a, a.celda):
			return false
	return true


func mochila() -> void:
	var inv := juego.inventario
	var p := juego.pantalla_mochila
	revisar(is_equal_approx(snappedf(inv.kilos(), 0.1)  , 31.3), "empieza con %s kg" % Hud.decimal(inv.kilos()))
	revisar(inv.balas() == 40, "40 balas de reserva: cargadores y caja")
	revisar(inv.propios().all(ver_todo), "nada se encima al empezar")
	for tam: Vector2 in [Vector2(1920, 1080), Vector2(2400, 1080), Vector2(1920, 1440)]:
		p.abrir(inv.bultos[0])
		p.size = tam
		p._ubicar()
		var marco := p._marco_ventana()
		var botones := {}
		for id: StringName in p._botones:
			botones[id] = p._botones[id]
		revisar(sin_encimar(botones, [], Rect2(Vector2.ZERO, tam)) and marco.end.x <= p._derecha().position.x and marco.position.x >= p._izquierda() + p._ancho_panel(),
			"mochila en %dx%d: botones libres y la ventana no tapa el panel vital" % [tam.x, tam.y])
	p.size = juego.hud.size
	p.cerrar()
	# Abrir desde el botón detiene el juego
	await tocar(&"mochila")
	revisar(paused and p.visible, "MOCHILA abre y detiene el juego")
	p._ubicar()
	var caja := inv.mochila
	var rollo: Objeto = null
	for o in caja.objetos:
		if o.id == &"mochila_simple":
			rollo = o
	# La última fila, libre para mover cosas
	var aparte: Array = []
	for o in caja.objetos.duplicate():
		if o.id in [&"manta", &"pila_aa", &"libreta", &"bateria_externa"]:
			caja.quitar(o)
			aparte.append(o)
	# Arrastrar con el dedo: el rollo a la última fila, a la derecha
	arrastrar_celda(p, caja, rollo.celda, caja, Vector2i(1, 6))
	revisar(rollo.celda == Vector2i(1, 6), "arrastrar mueve la cosa")
	# Tocar y después tocar el destino
	p.elegido = null
	tocar_en(p, celda_de(p, caja, Vector2i(2, 6)))
	revisar(p.elegido == rollo, "tocar elige")
	tocar_en(p, celda_de(p, caja, Vector2i(0, 6)))
	revisar(rollo.celda == Vector2i(0, 6), "y tocar un hueco la lleva")
	arrastrar_celda(p, caja, rollo.celda, caja, Vector2i(0, 0))
	print("        ", rollo.celda, rollo.girado, p._aviso)
	revisar(ver_todo(caja) and caja.objetos.has(rollo), "encima de otra cosa se cambian de lugar si caben, sin encimarse")
	arrastrar_celda(p, caja, rollo.celda, caja, Vector2i(0, 6))
	# Plegar
	var pesa := rollo.kilos()
	var linterna: Objeto = inv.chaleco.objetos.filter(func(o: Objeto) -> bool: return o.id == &"linterna")[0]
	revisar(p.mover(linterna, caja, Vector2i(3, 6), Vector2i(3, 6)), "del chaleco a la mochila")
	for o: Objeto in aparte:
		caja.guardar(o)
	# Hasta llenarla: en la 0.20.0 la mochila es más grande y sobraba sitio para desdoblar
	var relleno: Array[Objeto] = []
	while true:
		var r := Objeto.nuevo(&"linterna")
		if not caja.guardar(r):
			break
		relleno.append(r)
	p.elegido = rollo
	p.hacer(&"desdoblar")
	revisar(rollo.plegado and "espacio" in p._aviso, "sin sitio no se desdobla")
	for r in relleno:
		caja.quitar(r)
	for id: StringName in [&"botiquin", &"kit_medico"]:
		inv.soltar(caja.objetos.filter(func(o: Objeto) -> bool: return o.id == id)[0], Vector3.ZERO)
	p.hacer(&"desdoblar")
	revisar(not rollo.plegado and rollo.medida().x * rollo.medida().y == 6 and rollo.kilos() == pesa, "con sitio pasa de 3 a 6 celdas y pesa lo mismo")
	revisar(p.mover(linterna, caja, rollo.celda, rollo.celda) and rollo.dentro.objetos.has(linterna), "soltar una cosa sobre la mochila la mete adentro")
	p.elegido = rollo
	p.hacer(&"doblar")
	revisar(not rollo.plegado, "con cosas adentro no se dobla")
	revisar(not rollo.dentro.cabe(rollo, Vector2i.ZERO), "una mochila no entra en sí misma")
	# Munición
	var cargador := inv.chaleco.en(Vector2i(0, 0))
	p.elegido = cargador
	p.hacer(&"quitar_municion")
	await esperar(1.0)
	revisar(cargador.balas in [2, 3], "se vacía bala a bala (van %d)" % cargador.balas)
	await esperar(1.6)
	revisar(cargador.balas == 0 and inv.balas() == 40, "quitar balas: pasan a la caja y no se pierde ninguna")
	# La ventana del cargador: mezclar tipos
	inv.guardar(Objeto.nuevo(&"caja_trazadora", 3))
	p.hacer(&"cargar")
	p._ubicar()
	revisar(sin_encimar(p._botones, [], Rect2(Vector2.ZERO, p.size)), "ventana del cargador: botones libres")
	for toque: StringName in [&"bala_match", &"bala_trazadora", &"bala_match"]:
		p._tocar(toque)
		await esperar(0.5)
	revisar(cargador.tiros == ([&"match", &"trazadora", &"match"] as Array[StringName]) and inv.sueltas(&"trazadora") == 2, "tres toques: match, trazadora, match")
	p._tocar(&"cargador_sacar")
	await esperar(0.5)
	revisar(cargador.balas == 2 and cargador.tiros.back() == &"trazadora", "SACAR UNA saca la de arriba")
	p._tocar(&"cargador_llenar")
	await esperar(1.6)
	revisar(cargador.balas == 5 and inv.balas() == 43, "LLENAR lo completa sin perder balas")
	p._tocar(&"cargador_x")
	while inv.gastar(&"caja_trazadora"):
		pass
	inv.poner_balas(40)
	# Placas: cambiar, gastar y romper
	var golpe := inv.parar_golpe(20.0, 1.0)
	revisar(golpe[0] < 5.0 and inv.frente.objetos[0].estado < 80.0, "placa sana: de 20 pasan %.1f, y queda al %d %%" % [golpe[0], inv.frente.objetos[0].estado])
	revisar(absf(inv.parar_golpe(20.0, 0.0)[0] - 17.0) < 0.1 and inv.espalda.objetos[0].estado == 100.0, "de costado solo para la tela del chaleco")
	for i in 5:
		golpe = inv.parar_golpe(20.0, 1.0)
	revisar(golpe[0] == 20.0 and "rota" in golpe[1], "se gasta y se rompe: «%s»" % golpe[1])
	var nueva: Objeto = null
	for o: Objeto in inv.bultos[0].dentro.objetos:
		if o.id == &"placa_ceramica":
			nueva = o
	p.elegido = nueva
	p.hacer(&"al_frente")
	revisar(inv.frente.objetos[0] != nueva, "cambiarla toma unos segundos")
	await esperar(2.6)
	revisar(inv.frente.objetos == ([nueva] as Array[Objeto]) and inv.bultos[0].dentro.objetos.any(func(o: Objeto) -> bool: return o.id == &"placa_ceramica" and o.estado <= 0.0), "la nueva queda puesta y la rota en su lugar")
	revisar(inv.sacar_balas(3) == 3 and inv.balas() == 37, "recargar el rifle saca balas de la mochila")
	# Ordenar no pierde nada y respeta la prioridad
	var antes := inv.todo().size()
	var kilos := inv.kilos()
	p.hacer(&"ordenar")
	revisar(inv.todo().size() == antes and is_equal_approx(inv.kilos(), kilos) and inv.propios().all(ver_todo), "ordenar no pierde ni encima nada")
	# Registrar lo ajeno: con pausa
	var ajena: Contenedor = inv.bultos[0].dentro
	p.ventana = ajena
	p.ventana_bulto = inv.bultos[0]
	p.buscando = true
	await esperar(1.6)
	revisar(ajena.vistos == 1 and not ajena.buscado, "registrar descubre una cosa a la vez")
	p.buscando = false
	await esperar(2.0)
	revisar(ajena.vistos == 1, "PAUSA detiene la búsqueda")
	p.buscando = true
	await esperar(14.0)
	revisar(ajena.buscado, "y al final se ve todo")
	var habia := ajena.objetos.size()
	p._ubicar()
	p._tocar(&"ventana_todo")
	print("        ", p._aviso)
	revisar(p.ventana == null or ajena.objetos.size() < habia, "TOMAR TODO guarda lo que cabe")
	# Sobrecarga
	for i in 40:
		inv.mochila.objetos.append(Objeto.nuevo(&"kit_medico"))
	revisar(inv.carga() > 1.0 and not juego.vida.puede_correr(inv.carga()), "con %s kg hay sobrecarga" % Hud.decimal(inv.kilos()))
	p.cerrar()
	await process_frame
	revisar(not paused, "cerrar sigue la partida")


func celda_de(p: PantallaMochila, c: Contenedor, celda: Vector2i) -> Vector2:
	p.ver(c)
	for zona: Array in p._zonas:
		if zona[0] == c:
			return (zona[1] as Vector2) + (Vector2(celda) + Vector2.ONE * 0.5) * p._celda
	return Vector2.ZERO


func en_mochila(p: PantallaMochila, tipo: String, donde: Vector2, cuanto := Vector2.ZERO) -> void:
	var e: InputEvent
	if tipo == "arrastra":
		e = InputEventScreenDrag.new()
		e.relative = cuanto
	else:
		e = InputEventScreenTouch.new()
		e.pressed = tipo == "baja"
	e.index = 0
	e.position = donde
	p._input(e)


func tocar_en(p: PantallaMochila, donde: Vector2) -> void:
	en_mochila(p, "baja", donde)
	en_mochila(p, "sube", donde)


func arrastrar_celda(p: PantallaMochila, de: Contenedor, desde: Vector2i, a: Contenedor, hasta: Vector2i) -> void:
	var a_punto := celda_de(p, a, hasta)
	en_mochila(p, "baja", celda_de(p, de, desde))
	p._apretado = 1.0                 # el dedo quieto un momento
	en_mochila(p, "arrastra", a_punto, Vector2(30, 0))
	en_mochila(p, "sube", a_punto)


# --- Guardias ------------------------------------------------------------------

## Pone a uno solo, mirando hacia `rumbo`, sin ruta que lo distraiga.
func guardia_en(lugar: Vector3, hacia: Vector3) -> Guardia:
	var g := juego.patrullas.guardias[0]
	g.position = Vector3(lugar.x, juego.mundo.altura(lugar.x, lugar.z), lugar.z)
	g.rotation.y = g._rumbo(hacia)
	g.estado = Guardia.Estado.PATRULLA
	g.sospecha = 0.0
	g._espera = 0.0
	return g


## Lo que siente en `segundos` sin moverse del sitio.
func sentir(g: Guardia, segundos: float, oido: float, tapa: float) -> float:
	for i in roundi(segundos / 0.2):
		g._sentir(0.2, oido, tapa)
		if g.estado != Guardia.Estado.PATRULLA:
			break
	return g.sospecha


func guardias() -> void:
	var j := juego.jugador
	var p := juego.patrullas
	p.desplegar(juego)
	revisar(p.guardias.size() == Patrullas.TOTAL and p.en_pie() == Patrullas.TOTAL, "salen %d talibanes" % p.guardias.size())
	var antes: Array = p.guardias.map(func(g: Guardia) -> Vector3: return g.global_position)
	# Dos minutos de patrulla sin tocar nada
	var adentro := 0
	for i in 20:
		await esperar(6.0)
		var espacio := j.get_world_3d().direct_space_state
		for g in p.guardias:
			var q := PhysicsPointQueryParameters3D.new()
			q.position = g.global_position + Vector3(0, 1.2, 0)
			q.collision_mask = 1
			if not espacio.intersect_point(q).is_empty():
				adentro += 1
	var andado := 9999.0
	for i in 6:
		andado = minf(andado, p.guardias[i].global_position.distance_to(antes[i]))
	revisar(p.guardias.all(func(g: Guardia) -> bool: return g.estado == Guardia.Estado.PATRULLA), "en dos minutos quieto en el Mirador nadie sospecha")
	revisar(adentro == 0, "ninguno atraviesa casas ni rocas (%d)" % adentro)
	print("        el que menos se alejó: %.0f m" % andado)
	revisar(p.guardias.all(func(g: Guardia) -> bool: return g.escondido or g._tramo > 0 or g.global_position.distance_to(Vector3(g.ruta[0].x, g.global_position.y, g.ruta[0].y)) > 5.0), "todos recorren su ruta")

	# Oído: los metros salen del ruido que haces de verdad
	var v := Supervivencia.new()
	var lluvia := {"lluvia": 1.0, "viento": 6.0, "grados": 18.0, "cota": 1420.0}
	var seco := {"lluvia": 0.0, "viento": 2.0, "grados": 18.0, "cota": 1420.0}
	var metros := {}
	for caso: Array in [["quieto", 0.0, 0, seco], ["despacio", 1.3, 0, seco], ["andando", 2.7, 0, seco], ["corriendo", 4.6, 0, seco], ["corriendo con lluvia", 4.6, 0, lluvia], ["acostado", 0.6, 2, seco]]:
		for i in 100:
			v.avanzar(caso[1], caso[2], 0.71, 0.0, caso[3], 0.05)
		metros[caso[0]] = v.alcance_ruido()
		print("        %s: te oyen a %.0f m" % [caso[0], v.alcance_ruido()])
	revisar(metros["quieto"] < 6 and metros["despacio"] < metros["andando"] and metros["andando"] < metros["corriendo"] and metros["corriendo con lluvia"] < metros["corriendo"] * 0.8, "más paso, más ruido; la lluvia lo tapa")

	# Un guardia de espaldas, a 30 m
	var yo := j.global_position
	var atras := yo + Vector3(0, 0, -30)
	revisar(sentir(guardia_en(atras, atras + Vector3(0, 0, -50)), 10.0, metros["despacio"], 1.0) < 1.0, "de espaldas a 30 m y tú despacio: no se entera")
	var g := guardia_en(atras, atras + Vector3(0, 0, -50))
	sentir(g, 10.0, metros["corriendo"], 0.0)
	revisar(g.estado == Guardia.Estado.SOSPECHA, "de espaldas a 30 m y tú corriendo: sospecha")
	revisar(g.ultimo.distance_to(yo) < 8.0, "y sabe más o menos dónde (%.0f m de error)" % g.ultimo.distance_to(yo))
	# Vista según postura, a 70 m y de frente, en el llano
	j.position = Vector3(Mundo.camino(880.0) + 25.0, 0, 880.0)
	j.position.y = juego.mundo.altura(j.position.x, j.position.z) + 0.1
	await esperar(0.5)
	var llano := j.global_position
	var frente := llano + Vector3(0, 0, -70)
	var vistos: Array[float] = []
	for postura: int in 3:
		j.postura = postura as Jugador.Postura
		await esperar(1.0)
		g = guardia_en(frente, llano)
		var tardo := 0.0
		while tardo < 20.0 and g.estado != Guardia.Estado.ALERTA:
			g._sentir(0.2, 2.0, 1.0)
			tardo += 0.2
		vistos.append(tardo)
	print("        a 70 m te descubre en %.1f s de pie, %.1f agachado, %.1f acostado (20 es nunca)" % [vistos[0], vistos[1], vistos[2]])
	revisar(vistos[0] < vistos[1] and vistos[1] < 20.0 and vistos[2] >= 20.0, "acostado a 70 m no te ve")
	j.postura = Jugador.Postura.DE_PIE
	j.position = yo
	await esperar(1.0)

	# Tiros: cerca se oyen, lejos no
	for otro in p.guardias:
		otro.position = Vector3(0, 0, -900)
		otro.estado = Guardia.Estado.PATRULLA
		otro.sospecha = 0.0
	g = guardia_en(yo + Vector3(20, 0, -300), yo + Vector3(20, 0, -600))
	p.se_oyo_un_tiro(yo)
	revisar(g.estado != Guardia.Estado.PATRULLA and p.guardias[1].estado == Guardia.Estado.PATRULLA, "un tiro alarma a 300 m y no a 2 km")

	# El láser lo marca y una bala lo baja
	for otro in p.guardias:
		otro.set_process(false)
	juego.set_physics_process(false)
	g = guardia_en(Vector3(-40, 0, 780), Vector3(-40, 0, 700))
	await esperar(0.1)
	j.cambiar_vista(Jugador.Vista.TELEMETRO)
	j.mirar_a(g.centro())
	juego.medir()
	await esperar(0.6)
	revisar(g.marcado and absf(juego.hud.distancia - j.ojos().distance_to(g.centro())) < 3.0, "el telémetro lo marca a %.0f m" % juego.hud.distancia)
	j.cambiar_vista(Jugador.Vista.MIRA)
	j.mirar_a(g.centro())
	juego.torreta = snappedf(juego.hud.correccion_ideal, 0.1)
	juego.recarga = 0.0
	juego.cargador = 5
	juego.disparar()
	await esperar(1.5)
	revisar(not g.en_pie and "abatido" in juego.hud.aviso, "y cae: «%s»" % juego.hud.aviso)
	revisar(p.en_pie() == Patrullas.TOTAL - 1, "queda uno menos")
	var blindado := p.guardias[1]
	revisar(blindado.placa and not blindado.recibir_bala(&"torso", 60.0).cayo and blindado.vida == blindado.vida_llena and blindado.placa_rota and not blindado.recibir_bala(&"torso", 60.0).cayo and (blindado.recibir_bala(&"torso", 60.0).cayo or blindado.recibir_bala(&"torso", 60.0).cayo), "el que lleva placa aguanta una bala común, y sin ella cae a los dos o tres tiros")
	revisar(p.guardias[4].placa and p.guardias[4].recibir_bala(&"torso", 60.0, false, true).placa == false and p.guardias[4].vida < p.guardias[4].vida_llena, "la perforante atraviesa la placa")
	p.retirar()
	p.desplegar(juego)
	juego.set_physics_process(true)
	j.cambiar_vista(Jugador.Vista.VALLE)

	# Combate de verdad: dos te ven a 60 m y avisan
	var a := p.guardias[1]
	var b := p.guardias[2]
	for par: Array in [[a, Vector3(-12, 0, -60)], [b, Vector3(15, 0, -75)]]:
		var q: Vector3 = yo + (par[1] as Vector3)
		(par[0] as Guardia).position = Vector3(q.x, juego.mundo.altura(q.x, q.z), q.z)
	a.rotation.y = a._rumbo(yo)
	b.rotation.y = b._rumbo(b.global_position + Vector3(0, 0, -50))
	a.alertar(yo, true)
	revisar(b.estado == Guardia.Estado.ALERTA, "el que te descubre avisa al compañero")
	var salud := juego.vida.salud
	var segundos := 0.0
	while not paused and segundos < 90.0:
		await esperar(0.5)
		segundos += 0.5
		if salud == 100.0 and juego.vida.salud < 100.0:
			salud = juego.vida.salud
			print("        primer impacto a los %.1f s: vida %.0f" % [segundos, salud])
	revisar(paused and juego.hud.hoja == &"abatido" and juego.vida.salud <= 0.0, "de pie y a la vista te abaten en %.0f s" % segundos)
	juego.hud._ubicar_botones()
	revisar(juego.hud._botones.has(&"reiniciar") and sin_encimar(juego.hud._botones, [], juego.hud._marco_hoja()), "y sale REINTENTAR")
	Principal.con_guardias = true
	juego._al_tocar(&"guardias")
	revisar(p.guardias.is_empty() and not Principal.con_guardias, "GUARDIAS: NO los quita, para practicar con las placas")
	paused = false


# --- Base de operaciones ----------------------------------------------------------

## Quita la escena de prueba y abre la del juego de cero.
func _abrir_escena() -> void:
	if is_instance_valid(juego):
		juego.queue_free()
	await process_frame
	await process_frame
	paused = false
	change_scene_to_file("res://juego/principal.tscn")
	await _otra_escena()


func _otra_escena() -> void:
	await esperar(0.2)
	while current_scene == null or not current_scene is Principal or not (current_scene as Principal).is_node_ready():
		await process_frame
	juego = current_scene
	if desde_el_mirador and juego.insercion != null and Principal.campana.operacion != &"infiltrar":
		# Casi todas las pruebas de día parten del Mirador; la bajada a 2 km tiene la suya
		juego.insercion.tiempo = Insercion.FIN + 1.0
		juego.jugador.global_position = juego._inicio
		juego.jugador.guinada = 0.0
		if is_instance_valid(juego.escuadra):
			juego.escuadra.formar()
	await esperar(0.5)


var desde_el_mirador := true

func _hay(id: StringName) -> int:
	var n := 0
	for o in Principal.campana.deposito.todo():
		if o.id == id:
			n += o.cantidad
	return n


func _pulsar(id: StringName) -> void:
	await process_frame
	await process_frame
	var b := juego.base
	if not b._botones.has(id):
		revisar(false, "no está el botón %s en %s %s" % [id, b.seccion, b.sub])
		return
	var p: Vector2 = (b._botones[id] as Rect2).get_center()
	b._bajar(p)
	b._soltar(p)
	await process_frame
	await process_frame


## Dos botones encimados: se tocaría el que no es.
func _encimados() -> String:
	var b := juego.base
	var ids := b._botones.keys()
	for i in ids.size():
		var a: Rect2 = b._botones[ids[i]]
		if a.position.x < 0:
			continue
		if not Rect2(Vector2.ZERO, b.size).grow(1).encloses(a) and not b._recortes.has(ids[i]):
			return "%s se sale" % ids[i]
		for k in range(i + 1, ids.size()):
			var otro: Rect2 = b._botones[ids[k]]
			if String(ids[k]).begins_with("favorito_") or String(ids[k]).begins_with("vitrina_") or String(ids[k]).begins_with("va_") or otro.position.x < 0 or b._recortes.has(ids[i]) or b._recortes.has(ids[k]):
				continue
			if a.grow(-2).intersects(otro.grow(-2)):
				return "%s con %s" % [ids[i], ids[k]]
	return ""


## Todo lo que se vende: que tenga foto, sección, precio, y que cada arma tenga su munición, su cargador y su sonido.
func tienda() -> void:
	Principal.campana = Campana.new()
	Principal.en_base = true
	await _abrir_escena()
	var c := Principal.campana
	var b := juego.base
	c.presupuesto = 9000000
	var secciones := PantallaBase.CATEGORIAS.map(func(x: Array) -> StringName: return x[0])
	var mal: Array[String] = []
	var fotos := juego.pantalla_mochila._fotos
	for id: StringName in Campana.PRECIO:
		var o := Objeto.nuevo(id)
		if not o.seccion() in secciones:
			mal.append("%s sin sección" % id)
		if fotos.region_de(id).size.x < 1.0:
			mal.append("%s sin foto" % id)
		c.deposito.objetos.clear()
		var antes := c.presupuesto
		if not c.comprar(id) or c.presupuesto != antes - c.precio(id):
			mal.append("%s no se compra" % id)
			continue
		var gasto := antes - c.presupuesto
		var suyo: Objeto = c.deposito.objetos[0]
		antes = c.presupuesto
		var vuelve := Campana.reembolso(suyo)
		if vuelve <= 0 and gasto > 5 or vuelve > gasto:
			mal.append("%s devuelve %d de %d" % [id, vuelve, gasto])
	revisar(mal.is_empty(), "%d artículos se compran, se devuelven y tienen foto y estante %s" % [Campana.PRECIO.size(), mal])
	mal.clear()
	for id: StringName in Armeria.ARMAS:
		var a: Dictionary = Armeria.ARMAS[id]
		if a.ranura == &"filo":
			continue
		if not juego._voces.has(a.sonido):
			mal.append("%s sin sonido" % id)
		for t: StringName in a.tipos:
			if not Campana.PRECIO.has(Armeria.BALAS[t].caja):
				mal.append("%s: no se vende %s" % [id, t])
		var suyos := Armeria.CARGADORES.keys().filter(func(k: StringName) -> bool: return id in Armeria.CARGADORES[k].armas)
		if suyos.is_empty() != ("escopeta" in String(id) or id in [&"carabina_palanca", &"revolver"]):
			mal.append("%s: cargadores %s" % [id, suyos])
		for k: StringName in suyos:
			if (Armeria.CARGADORES[k].caben != a.caben and k == Armeria.cargador_de(id)) or Armeria.CARGADORES[k].tipos != a.tipos:
				mal.append("%s y %s no calzan" % [id, k])
	revisar(mal.is_empty(), "cada arma tiene su munición, su cargador y su sonido %s" % [mal])
	# Cada estante, sin botones encimados
	b.ir(&"suministros")
	for x: Array in PantallaBase.CATEGORIAS:
		b.categoria = x[0]
		await process_frame
		await process_frame
		if _encimados() != "":
			mal.append("%s: %s" % [x[0], _encimados()])
		if x[0] != &"favorito" and b._articulos().is_empty():
			mal.append("%s vacío" % x[0])
	for id: StringName in Campana.PRECIO:
		b.articulo = id
		b.modal = &"ficha"
		await process_frame
	b.modal = &""
	revisar(mal.is_empty(), "todos los estantes tienen cosas y se ven bien %s" % [mal])
	# Lo que va puesto se cambia
	c.deposito.objetos.clear()
	var inv := c.inventario
	for par: Array in [[&"rifle_50", inv.arnes], [&"escopeta", inv.colgada], [&"pistola_sil", inv.pistolera], [&"machete", inv.filo], [&"telemetro_500", inv.visor], [&"casco_pesado", inv.cabeza], [&"chaleco_pesado", inv.torso], [&"placa_acero", inv.frente]]:
		c.comprar(par[0])
		var o: Objeto = c.deposito.objetos.filter(func(q: Objeto) -> bool: return q.id == par[0])[0]
		if par[0] == &"placa_acero":
			inv.cambiar_pieza(o, par[1])
		else:
			b.ponerse(o)
		if Inventario.en_ranura(par[1]) != par[0]:
			mal.append(par[0])
	revisar(mal.is_empty() and inv.chaleco.alto == 5, "rifle, escopeta, pistola, machete, telémetro, casco, chaleco y placa se cambian %s" % [mal])
	var el50 := inv.puesto
	var copia := Campana.de_texto(c.a_texto())
	revisar(copia.inventario.puesto.id == &"rifle_50" and copia.inventario.chaleco.alto == 5, "y se guarda con la partida")
	revisar(b.al_deposito(el50) and inv.arnes.objetos.is_empty() and Campana.de_texto(c.a_texto()).inventario.arnes.objetos.is_empty(), "el rifle se puede quitar, y la ranura vacía se guarda")
	b.ponerse(el50)
	# Volver al chaleco chico con el grande lleno
	for o: Objeto in c.deposito.objetos.duplicate():
		if o.id == &"chaleco":
			b.ponerse(o)
	revisar(inv.chaleco.alto == 4, "el chaleco anterior vuelve y las celdas también")
	# Protección: el acero dura más, el casco pesado quita más
	var acero := Objeto.nuevo(&"placa_acero")
	var fibra := Objeto.nuevo(&"placa_ligera")
	for i in 3:
		inv._para(acero, 20.0)
		inv._para(fibra, 20.0)
	revisar(acero.estado > 70.0 and fibra.estado <= 0.0, "tres tiros: acero al %d %%, ligera rota" % acero.estado)
	revisar(inv.aliviar_casco(20.0) < 15.0, "el casco reforzado quita una cuarta parte")
	# Medicina, comida y agua
	var v := juego.vida
	v.sucia = 50.0
	v.torcedura = 60.0
	revisar(v.usar(&"analgesico")[0] and v.cojera() < 20.0 and v.usar(&"desinfectante")[0] and v.sucia == 0.0, "el analgésico quita la cojera y el desinfectante limpia")
	v.agua = 40.0
	v.comida = 40.0
	revisar(v.usar(&"snack")[0] and v.comida == 48.0 and v.usar(&"racion")[0] and v.comida == 78.0, "los frutos secos dan 8 y la ración 30")
	inv.mochila.objetos.clear()
	inv.mochila.guardar(Objeto.nuevo(&"botella"))
	juego.usar(inv.mochila.objetos[0])
	revisar(v.agua == 60.0 and inv.cuantos(&"botella_vacia") == 1, "beber la botella deja el envase vacío")
	juego.llenar_agua()
	revisar(inv.cuantos(&"botella_sucia") == 1 and inv.cuantos(&"botella_vacia") == 0, "la botella vacía se rellena")
	inv.mochila.guardar(Objeto.nuevo(&"purificador"))
	c.deposito.objetos.clear()
	juego.usar(inv.mochila.objetos.filter(func(o: Objeto) -> bool: return o.id == &"purificador")[0])
	revisar(inv.cuantos(&"botella") == 1 and inv.cuantos(&"purificador") == 1, "el purificador la limpia y se queda")
	v.usar(&"botella_sucia")
	revisar(v.estomago > 0.0, "sin purificar, cae mal")
	revisar(is_equal_approx(c.reposo(), 72.0), "sin colchoneta se duerme peor")
	c.comprar(&"colchon_inflable")
	revisar(is_equal_approx(c.reposo(), 100.0), "con colchón inflable, completo")


## Las armas en el valle: cambiar, disparar, recargar, cuchillo y telémetro según su alcance.
func apoyo() -> void:
	Principal.campana = Campana.new()
	Principal.en_base = false
	Principal.con_guardias = true
	var inv := Principal.campana.inventario
	inv.colgada.poner(Objeto.nuevo(&"escopeta"), Vector2i.ZERO)
	inv.mochila.objetos.clear()
	inv.mochila.guardar(Objeto.nuevo(&"caja_perdigon", 20))
	await _abrir_escena()
	inv = juego.inventario
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	var g: Guardia = juego.patrullas.guardias[0]
	var j := juego.jugador
	g.process_mode = Node.PROCESS_MODE_ALWAYS
	for arma: StringName in [&"larga", &"pistola"]:
		g = juego.patrullas.guardias[0 if arma == &"larga" else 2]
		g.process_mode = Node.PROCESS_MODE_ALWAYS
		juego.empunar(arma)
		j.apuntando = true
		for i in 60:
			await physics_frame
		var antes := inv.cargado(arma).balas
		g.en_pie = true
		g.placa = false
		var frente := j.position + Basis(Vector3.UP, j.guinada) * Vector3(0, 0, -14)
		g.global_position = Vector3(frente.x, juego.mundo.altura(frente.x, frente.z), frente.z)
		await physics_frame
		await physics_frame
		j.mirar_a(g.centro())
		var impactos := juego.impactos
		for k in 6:
			juego.recarga = 0.0
			j.golpe_retroceso = 0.0
			for q in 4:     # la cámara va corrida del hombro: se centra sobre él
				var d := g.centro() - j.camara_activa().global_position
				j.guinada = atan2(-d.x, -d.z)
				j.cabeceo = atan2(d.y, Vector2(d.x, d.z).length())
				await physics_frame
			juego.disparar_apoyo(true)
			await physics_frame
		revisar(inv.cargado(arma).balas < antes and juego.impactos > impactos, "%s: gasta balas y da en el guardia a 14 m (%d de 6)" % [inv.cargado(arma).nombre(), juego.impactos - impactos])
		var tenia := inv.cargado(arma).balas
		juego._al_tocar(&"recargar")
		for i in 900:
			await physics_frame
		revisar(inv.cargado(arma).balas > tenia, "%s: se recarga (%d)" % [inv.cargado(arma).nombre(), inv.cargado(arma).balas])
	# Cuchillo por la espalda
	g = juego.patrullas.guardias[1]
	g.estado = Guardia.Estado.PATRULLA
	g.global_position = j.global_position + Vector3(0, 0, -1.4)
	g.rotation.y = 0.0
	revisar(juego.al_alcance_del_filo() == g, "por la espalda, el cuchillo lo alcanza")
	g.rotation.y = PI
	revisar(juego.al_alcance_del_filo() == null, "de frente, no")
	g.rotation.y = 0.0
	juego.recarga = 0.0
	juego.usar_filo()
	for i in 90:
		await physics_frame
	revisar(not g.en_pie, "y lo neutraliza en silencio")
	# Telémetro
	revisar(juego.alcance_laser() == 3000.0, "el telémetro militar llega a 3000 m")
	inv.visor.objetos.assign([Objeto.nuevo(&"telemetro_500")])
	revisar(juego.alcance_laser() == 500.0, "el chico, a 500 m")


## La infiltración completa: helicóptero, caminata, agua, disparo a 2 km y salida.
func noche() -> void:
	var c := Campana.new()
	c.operacion = &"infiltrar"
	Principal.campana = c
	Principal.en_base = true
	await _abrir_escena()
	juego.base.ir(&"entrada")
	await _pulsar(&"desplegar")
	await _pulsar(&"confirmar")
	await _otra_escena()
	var j := juego.jugador
	revisar(c.es_noche() and c.texto_hora() == "23:00", "sale a las 23:00")
	revisar(juego.insercion_activa() and not juego.hud.visible, "el helicóptero manda la cámara al llegar")
	revisar(juego.patrullas.guardias.size() == Patrullas.TOTAL and juego.patrullas.jefe != null and juego.blancos.is_empty(), "unos 50 talibanes, uno es el jefe, y sin placas de práctica")
	await esperar(10.0)
	revisar(not juego.insercion_activa() and juego.hud.visible and j.visible, "a los diez segundos tomas el control")
	revisar(absf(juego.falta_al_objetivo() - 2000.0) < 40.0, "el helicóptero te deja a %d m del objetivo" % roundi(juego.falta_al_objetivo()))
	# De vuelta hacia el Mirador, lejos de todos, se puede adelantar el tiempo
	j.position = Vector3(-40, juego.mundo.altura(-40, 3000) + 0.2, 3000)
	# Marcha rápida
	j.guinada = 0.0
	juego.hud.carrera = true
	await esperar(0.5)
	juego._al_tocar(&"marcha")
	var antes := juego.falta_al_objetivo()
	await esperar(5.0)
	revisar(Engine.time_scale == 4.0 and antes - juego.falta_al_objetivo() > 40.0 and juego.vida.piernas > 50.0, "la marcha ×4 avanza %d m en 5 s" % roundi(antes - juego.falta_al_objetivo()))
	juego.hud.palanca = Vector2(0, -0.6)
	await esperar(0.3)
	juego.hud.palanca = Vector2.ZERO
	await esperar(0.3)
	revisar(Engine.time_scale == 1.0, "al parar, el tiempo vuelve a su ritmo")
	# El camino se puede andar: sin paredes en todo el cauce
	var peor := 0.0
	for z in range(560, 1500, 10):
		if Vector2(Mundo.camino(z), z - 1100.0).length() < 190.0:
			continue       # la loma del Mirador se rodea
		peor = maxf(peor, absf(juego.mundo.altura(Mundo.camino(z), z) - juego.mundo.altura(Mundo.camino(z + 10), z + 10)) / 10.0)
	revisar(peor < 0.7, "el cauce se camina entero: pendiente máxima %.2f" % peor)
	revisar(juego.mundo.fuentes.size() == 6, "un pozo y cinco charcas")
	var f: Vector3 = juego.mundo.fuentes[1]
	j.position = Vector3(f.x, juego.mundo.altura(f.x, f.z) + 0.2, f.z)
	juego.inventario.mochila.guardar(Objeto.nuevo(&"botella_vacia"))
	await esperar(0.2)
	revisar(juego.hud._botones.has(&"llenar"), "junto a la charca sale LLENAR")
	juego._al_tocar(&"llenar")
	revisar(juego.inventario.cuantos(&"botella_sucia") == 1, "y la botella se llena")
	# El tiro
	var p := Operaciones.PUNTO_DE_TIRO
	j.position = Vector3(p.x, juego.mundo.altura(p.x, p.y) + 0.1, p.y)
	j.cambiar_postura(Jugador.Postura.ACOSTADO)
	await esperar(1.5)
	var g := juego.patrullas.jefe
	var d := g.global_position.distance_to(j.position)
	revisar(absf(d - 2000.0) < 25.0 and not juego.hud.puede_marchar, "el punto de tiro está a %d m" % roundi(d))
	var ve := 0
	for i in 12:
		ve += 1 if g.hay_linea(j.ojos()) else 0
		await esperar(1.0)
	revisar(ve >= 9, "acostado se ve al jefe (%d de 12)" % ve)
	revisar(not juego.en_salida(), "todavía no se puede salir")
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	g.process_mode = Node.PROCESS_MODE_ALWAYS
	g._espera = 60.0      # parado junto al fuego
	juego._cambiar_vista(Jugador.Vista.MIRA)
	juego.empunar(&"rifle")
	d = g.centro().distance_to(j.ojos())
	juego.torreta = Balistica.correccion(d)
	await esperar(0.6)
	j.mirar_a(g.centro())
	juego.vida.aire = 100.0
	juego.disparar()
	await esperar(8.0)
	revisar(not g.en_pie and juego.metros_al_jefe > 1900, "un tiro con la torreta en %.1f lo abate a %d m" % [juego.torreta, juego.metros_al_jefe])
	if g.en_pie:
		juego.metros_al_jefe = 1996
		g.caer()
	juego._cambiar_vista(Jugador.Vista.VALLE)
	j.position = juego._inicio
	await esperar(0.3)
	revisar(juego.hud.salida == &"llamar", "con el jefe abatido, en el Mirador la RADIO puede llamar")
	var tenia := c.presupuesto
	juego._al_tocar(&"radio")
	var rec := juego.recogida
	revisar(is_instance_valid(rec) and juego.paso_de_salida() == &"", "se lo llama una sola vez")
	juego.patrullas.process_mode = Node.PROCESS_MODE_INHERIT
	await esperar(Recogida.SE_OYE + 1.0)
	var van := juego.patrullas.guardias.filter(func(x: Guardia) -> bool: return x._acude)
	revisar(van.size() >= 1, "%d guardias corren hacia el helicóptero" % van.size())
	for x: Guardia in juego.patrullas.guardias:
		x.en_pie = false       # aquí solo se mide el helicóptero
	await esperar(Recogida.LLEGA - Recogida.SE_OYE)
	revisar(rec.fase == Recogida.Fase.POSADO and rec.heli.position.distance_to(rec.lugar) < 0.1, "a los %d s está en tierra" % Recogida.LLEGA)
	j.position = rec.lugar + Vector3(20, 0.2, 0)
	await esperar(0.2)
	revisar(juego.hud.salida == &"", "de lejos no se puede subir")
	for x: Guardia in juego.patrullas.guardias:
		x.en_pie = false       # los que trajo la camioneta tampoco
	await esperar(Recogida.ESPERA)
	revisar(rec.fase == Recogida.Fase.SE_VA and juego.hud.salida == &"llamar", "si no subes se va, y se puede llamar otra vez")
	juego._al_tocar(&"radio")
	rec = juego.recogida
	rec.tiempo = Recogida.LLEGA - 1.0
	await esperar(1.5)
	j.position = rec.lugar + Vector3(3.4, 0.2, 0)
	await esperar(0.2)
	revisar(juego.hud.salida == &"abordar", "junto a la puerta sale SUBIR")
	juego._al_tocar(&"abordar")
	revisar(juego.en_escena() and not juego.hud.visible, "la cámara lo ve despegar")
	await esperar(Recogida.SALIDA + 0.3)
	await _otra_escena()
	revisar(Principal.en_base and c.presupuesto == tenia + 18000 and c.informe.salvo, "vuelves a la base y paga 18000")
	DirAccess.remove_absolute(Campana.ARCHIVO)


## La radio, la camioneta que trae a cuatro, la maleza y los turnos de disparo.
func camioneta() -> void:
	var c := Campana.new()
	c.operacion = &"despejar"
	c.lluvia = false
	Principal.campana = c
	Principal.en_base = false
	Principal.con_guardias = true
	await _abrir_escena()
	var p := juego.patrullas
	var j := juego.jugador
	var cam := p.camioneta
	revisar(cam != null and cam.marcha == Camioneta.Marcha.QUIETA and p.guardias.size() == Patrullas.TOTAL, "%d talibanes y la camioneta estacionada junto a la aldea" % p.guardias.size())
	# La radio antes de tiempo
	juego._al_tocar(&"radio")
	revisar(juego.hud.canal, "la radio abre el canal con Charlie Bravo")
	juego._al_tocar(&"radio_extraccion")
	revisar("cuando cumplas" in juego.hud.voz_texto and juego.recogida == null, "y no manda el helicóptero antes: «%s»" % juego.hud.voz_texto)
	for i in 15:
		p.guardias[i].caer()
	await esperar(0.2)
	revisar(Operaciones.cumplida(&"despejar", juego) and juego.hud.salida == &"llamar", "con 15 abatidos ya se puede llamar")
	juego.vida.pila_radio = 0.0
	juego._al_tocar(&"radio")
	revisar(juego.recogida == null and "sin batería" in juego.hud.aviso, "sin batería no llama")
	revisar(juego.vida.usar(&"pila_aa")[0] and juego.vida.pila_radio == 100.0, "las Pilas AA la cargan")
	juego._al_tocar(&"radio")
	revisar(juego.recogida != null and juego.vida.pila_radio < 90.0, "llama al helicóptero y gasta batería")
	# Los demás no estorban en esta parte, y acostado no te ven bajar
	for g in p.guardias:
		g.en_pie = false
	juego._al_tocar(&"acostarse")
	juego._al_soltar(&"acostarse")
	await esperar(Recogida.CAMIONETA + 1.0)
	revisar(cam.marcha == Camioneta.Marcha.ANDA and p.guardias.size() == 50 and cam.tropa.size() == 4, "sale la camioneta con cuatro: ya son %d" % p.guardias.size())
	revisar(Operaciones.cumplida(&"despejar", juego), "los que trae no deshacen el encargo")
	var tardo := 0.0
	var tope := 0.0
	while cam.marcha == Camioneta.Marcha.ANDA and tardo < 150.0:
		await esperar(1.0)
		tardo += 1.0
		tope = maxf(tope, cam.rapidez)
	revisar(absf(cam._z - Camioneta.HASTA) < 1.0, "llega al pie del Mirador en %d s, a %d km/h como mucho" % [tardo, tope * 3.6])
	await esperar(4.0)
	revisar(cam.tropa.all(func(g: Guardia) -> bool: return g.a_bordo == null and g._acude), "bajan los cuatro y corren hacia el Mirador")
	var antes: float = cam.tropa[1].global_position.distance_to(juego.recogida.lugar)
	await esperar(10.0)
	revisar(cam.tropa[1].global_position.distance_to(juego.recogida.lugar) < antes - 25.0, "en 10 s ya están %d m más cerca" % roundi(antes - cam.tropa[1].global_position.distance_to(juego.recogida.lugar)))

	# Otra vez, con un tiro al motor en marcha
	juego.set_process(true)
	Principal.campana = Campana.new()
	Principal.campana.operacion = &"despejar"
	await _abrir_escena()
	p = juego.patrullas
	j = juego.jugador
	cam = p.camioneta
	for g in p.guardias:
		g.en_pie = false
	cam.arrancar(juego._inicio)
	while cam._z < 420.0:
		await physics_frame
	var lugar := cam.to_global(Vector3(0, 1.0, -2.2))
	revisar(not cam.recibir_bala(cam.to_global(Vector3(0, 1.0, 1.0)), 1.0) and cam.motor == 1.0, "un tiro a la caja no la detiene")
	revisar(not cam.recibir_bala(lugar, 0.5) and cam.recibir_bala(lugar, 0.5), "dos balas comunes al motor la rompen")
	await esperar(8.0)
	revisar(cam.marcha == Camioneta.Marcha.PARADA and cam._z < 480.0 and cam.tropa.all(func(g: Guardia) -> bool: return g.a_bordo == null), "se queda a %d m y siguen a pie" % roundi(cam.global_position.distance_to(j.global_position)))
	# La bala de verdad la encuentra
	juego.set_physics_process(false)
	var antes_i := juego.impactos
	j.cambiar_vista(Jugador.Vista.MIRA)
	var blanco := cam.to_global(Vector3(0, 0.95, -1.7))
	j.mirar_a(blanco)
	juego.torreta = Balistica.correccion(blanco.distance_to(j.ojos()))
	juego.recarga = 0.0
	juego.disparar()
	await esperar(2.5)
	revisar(juego.impactos == antes_i + 1, "la bala le pega a la chapa a %d m" % roundi(blanco.distance_to(j.ojos())))
	juego.set_physics_process(true)
	j.cambiar_vista(Jugador.Vista.VALLE)

	# Maleza: agachado entre arbustos te ven a la mitad
	var g := cam.tropa[0]
	j.postura = Jugador.Postura.AGACHADO
	j.entre_matas = false
	var abierto := g._limite(0.0)
	j.entre_matas = true
	revisar(is_equal_approx(g._limite(0.0), abierto * 0.5), "entre la maleza te ven a %d m y no a %d" % [roundi(g._limite(0.0)), roundi(abierto)])
	revisar(juego.mundo._tapan.size() > 3000, "hay %d rincones con maleza" % juego.mundo._tapan.size())
	# Detalle: chico a simple vista, entero por el telémetro
	var x0 := p.guardias[12]
	x0.position = Vector3(-30, juego.mundo.altura(-30, 820), 820)
	p.detallar()
	var simple := x0._figura == null or not x0._figura.visible
	j.cambiar_vista(Jugador.Vista.TELEMETRO)
	j.aumento = 2
	j.mirar_a(x0.centro())
	await esperar(0.3)
	p.detallar()
	revisar(simple and ((x0._figura != null and x0._figura.visible) or x0.pide_fina), "a %d m es un bulto, y por el telémetro se ve entero" % roundi(x0.global_position.distance_to(j.position)))
	j.cambiar_vista(Jugador.Vista.VALLE)
	# Turnos: aunque te vean diez, tiran cuatro
	for i in 10:
		var x := p.guardias[20 + i]
		x.en_pie = true
		x.estado = Guardia.Estado.ALERTA
		x.te_ve = true
	p._repartir_turnos(j.global_position)
	revisar(p.guardias.filter(func(x: Guardia) -> bool: return x.turno).size() == 4, "si te ven diez, disparan cuatro a la vez")
	DirAccess.remove_absolute(Campana.ARCHIVO)


## Los tres compañeros: siguen, marcan, avisan, disparan, caen y se curan.
func _salida_con(operacion: StringName) -> void:
	var c := Campana.new()
	c.operacion = operacion
	c.lluvia = false
	Principal.campana = c
	Principal.en_base = false
	Principal.con_guardias = true
	await _abrir_escena()


func escuadra() -> void:
	await _salida_con(&"practica")
	revisar(juego.escuadra == null and juego.blancos.size() == 5, "en el campo de tiro vas solo, con las cinco placas")
	await _salida_con(&"despejar")
	var e := juego.escuadra
	var j := juego.jugador
	var p := juego.patrullas
	revisar(e.gente.size() == 3 and juego.blancos.is_empty(), "en un encargo van tres contigo y no hay placas")
	var vistos := p.guardias.filter(func(g: Guardia) -> bool: return g.visto).size()
	await esperar(20.0)
	var luego := p.guardias.filter(func(g: Guardia) -> bool: return g.visto).size()
	revisar(luego > vistos and luego > 5, "en 20 s el observador señala a %d: «%s»" % [luego, juego.hud.voz_texto])
	revisar(p.guardias.all(func(g: Guardia) -> bool: return not g.marcado) and Operaciones.avance(&"reconocer", juego)[0] == 0, "señalar no cuenta como marcar con el láser")
	# Caminar un trecho con curvas
	var peor := 0.0
	var quietos := 0
	for tramo: float in [0.0, 1.2, 2.4, -1.0]:
		j.guinada = tramo
		for i in 60:
			juego.hud.palanca = Vector2(0, -1)
			await esperar(0.1)
			for c in e.gente:
				peor = maxf(peor, c.global_position.distance_to(j.global_position))
	juego.hud.palanca = Vector2.ZERO
	await esperar(5.0)
	for c in e.gente:
		if Vector2(c.position.x - e.puesto_de(c.rol).x, c.position.z - e.puesto_de(c.rol).z).length() < 3.0:
			quietos += 1
	revisar(peor < 30.0 and quietos == 3, "te siguen sin quedarse (el más lejos, %.0f m) y vuelven a su puesto" % peor)
	juego._al_tocar(&"acostarse")
	juego._al_soltar(&"acostarse")
	await esperar(4.0)
	revisar(e.gente.all(func(c: Companero) -> bool: return c.postura == 2), "si te acuestas, se acuestan")
	juego._al_tocar(&"acostarse")
	juego._al_soltar(&"acostarse")
	# Órdenes
	juego._al_tocar(&"ordenes")
	juego.hud._ubicar_botones()
	revisar(juego.hud._botones.has(&"orden_alto") and juego.hud._botones.has(&"orden_curar"), "SEÑAS abre la rueda")
	juego._al_tocar(&"orden_alto")
	var sitio := e.gente[0].global_position
	j.guinada = 0.0
	juego.hud.palanca = Vector2(0, -1)
	await esperar(5.0)
	juego.hud.palanca = Vector2.ZERO
	revisar(not juego.hud.ordenes and e.gente[0].global_position.distance_to(sitio) < 1.0, "con ALTO se quedan")
	juego._al_tocar(&"orden_agrupar")
	await esperar(6.0)
	revisar(e.gente[0].global_position.distance_to(j.global_position) < 8.0, "con AGRUPARSE vuelven")
	# Uno por detrás
	for g in p.guardias:
		g.en_pie = false
	j.postura = Jugador.Postura.DE_PIE
	var yo := j.global_position
	var atras := p.guardias[7]
	atras.en_pie = true
	atras.placa = false
	var elegido := Vector3.ZERO
	for a in 24:
		var q := yo + Vector3(sin(a * TAU / 24.0), 0, cos(a * TAU / 24.0)) * 95.0
		q.y = juego.mundo.altura(q.x, q.z)
		if e.gente[0].hay_linea(q + Vector3(0, 1.1, 0)) and e.gente[2].hay_linea(q + Vector3(0, 1.1, 0)):
			elegido = q
			break
	atras.global_position = elegido
	atras.process_mode = Node.PROCESS_MODE_DISABLED
	j.guinada = atan2(elegido.x - yo.x, elegido.z - yo.z)       # le damos la espalda
	atras.estado = Guardia.Estado.SOSPECHA
	atras.ultimo = yo
	juego.hud._voz_tiempo = 0.0
	e._avisado.clear()
	await esperar(1.8)
	revisar("etrás" in juego.hud.voz_texto, "avisa del que viene por la espalda: «%s»" % juego.hud.voz_texto)
	atras.estado = Guardia.Estado.SOSPECHA
	atras.sospecha = 40.0
	revisar(e.a_quien_tira(e.gente[0]) == null, "no disparan si nadie los descubrió")
	juego._al_tocar(&"orden_fuego")
	revisar(e.gente.any(func(c: Companero) -> bool: return e.a_quien_tira(c) == atras), "con FUEGO LIBRE sí")
	juego._al_tocar(&"orden_fuego")
	atras.process_mode = Node.PROCESS_MODE_INHERIT
	juego.vida.salud = 100.0
	var s := 0.0
	while atras.en_pie and s < 60.0:
		atras.estado = Guardia.Estado.ALERTA
		atras._sin_verte = 0.0
		juego.vida.salud = 100.0
		atras.ultimo = atras.global_position
		await esperar(0.5)
		s += 0.5
	revisar(not atras.en_pie, "descubiertos, entre los tres lo abaten en %.0f s" % s)
	# Heridos y curas
	for g in p.guardias:
		g.en_pie = false
	for c in e.gente:
		c.vida = 100.0
		c.estado = Companero.Estado.SIGUE
	revisar(not e.gente[0].herir(120.0) and e.gente[0].en_forma() and e.gente[0].placas[0] == 0.0, "la placa de un compañero para el primer golpe")
	for c in e.gente:
		c.vida = 100.0
		c.placas = [0.0, 0.0] as Array[float]
	revisar(e.gente[0].herir(120.0) and not e.gente[0].en_forma() and e.activo(&"observador") == null, "un compañero puede caer")
	await esperar(12.0)
	revisar(e.gente[0].en_forma() and e.curas == 3, "el médico va y lo levanta")
	juego.vida.salud = 40.0
	juego.vida.sucia = 50.0
	await esperar(0.2)
	juego.hud._ubicar_botones()
	revisar(juego.hud._botones.has(&"curar"), "herido, sale el botón MÉDICO")
	juego._al_tocar(&"curar")
	await esperar(10.0)
	revisar(juego.vida.salud > 80.0 and juego.vida.sucia < 1.0 and e.curas == 2, "y te cura: vida %d %%" % roundi(juego.vida.salud))
	e.gente[2].placas = [0.0, 0.0] as Array[float]
	e.gente[2].herir(200.0)
	j.position = e.gente[2].global_position + Vector3(1.5, 0.3, 0)
	await esperar(0.4)
	juego.hud._ubicar_botones()
	revisar(juego.hud._botones.has(&"atender"), "si cae el médico, lo atiendes tú")
	juego._al_tocar(&"atender")
	revisar(e.gente[2].en_forma(), "con un botiquín de la mochila")
	juego.hud.canal = true
	juego.hud.ordenes = true
	juego.hud._ubicar_botones()
	revisar(juego.hud._botones.has(&"radio_reportar") and sin_encimar(juego.hud._botones, [], Rect2(Vector2.ZERO, juego.hud.size)), "los botones nuevos no se enciman")
	juego.hud.canal = false
	juego.hud.ordenes = false
	# Partidas viejas
	var vieja: Dictionary = str_to_var(Principal.campana.a_texto())
	vieja.erase("escuadra")
	vieja.cuerpo.erase("pila_gafas")
	vieja.equipo.resize(vieja.equipo.size() - 1)
	var leida := Campana.de_texto(var_to_str(vieja))
	revisar(leida.escuadra.size() == 3 and leida.vida.pila_gafas == 100.0 and Inventario.en_ranura(leida.inventario.nocturnas) == &"gafas_verdes", "una partida de la 0.9.0 se abre con escuadra y gafas")
	DirAccess.remove_absolute(Campana.ARCHIVO)


## Gafas nocturnas, señal, Charlie Bravo y los escondidos.
func nocturna() -> void:
	await _salida_con(&"infiltrar")
	juego.insercion.tiempo = 27.0
	await esperar(0.4)
	var j := juego.jugador
	var p := juego.patrullas
	revisar(juego.escuadra.visible and juego.escuadra.gente.all(func(c: Companero) -> bool: return c.global_position.distance_to(j.global_position) < 15.0), "la escuadra baja contigo")
	juego.energia.enchufado[&"gafas"] = false    # sin el cargador
	juego._al_tocar(&"gafas")
	await esperar(1.0)
	revisar(juego.nocturna and juego.gafas.visible, "GAFAS las enciende")
	var antes := juego.vida.pila_gafas
	await esperar(10.0)
	var dura := 100.0 / ((antes - juego.vida.pila_gafas) / 10.0) / 60.0
	revisar(absf(dura - 45.0) < 1.5, "la batería dura %.0f minutos" % dura)
	juego.vida.pila_gafas = 0.01
	await esperar(0.5)
	revisar(not juego.nocturna and not juego.gafas.visible, "sin batería se apagan")
	revisar(juego.vida.usar(&"pila_aa")[0] and juego.vida.pila_gafas == 100.0, "y las Pilas AA las cargan")
	var casco: Objeto = juego.inventario.cabeza.objetos[0]
	casco.id = &"casco_pesado"
	juego._al_tocar(&"gafas")
	revisar(not juego.nocturna and "montura" in juego.hud.aviso, "el casco reforzado no tiene montura")
	casco.id = &"casco"
	# Señal: alta en el Mirador, baja en lo hondo
	var medir := func(x: float, z: float) -> float:
		j.position = Vector3(x, juego.mundo.altura(x, z) + 0.1, z)
		juego.escuadra.formar()
		return juego.medir_senal()
	var solo := func(x: float, z: float) -> float:
		var r: Companero = juego.escuadra.quien(&"operador_radio")
		r.estado = Companero.Estado.HERIDO
		var s: float = medir.call(x, z)
		r.estado = Companero.Estado.SIGUE
		return s
	revisar(solo.call(0.0, 1078.0) >= 60.0, "en el Mirador hay %d %% de señal sin ayuda" % roundi(solo.call(0.0, 1078.0)))
	var menor := 100.0
	for k in 24:
		var lejos := Vector2(sin(k * TAU / 24.0), cos(k * TAU / 24.0)) * (30.0 + 45.0 * (k % 2))
		menor = minf(menor, solo.call(lejos.x, 1078.0 + lejos.y))
	revisar(menor >= 30.0, "y alrededor, donde se pide el helicóptero, nunca baja de 30 %% (mínimo %d)" % roundi(menor))
	var bajas := 0
	var suma := 0
	for z in range(-1400, 3500, 100):
		for x: float in [-200.0, 0.0, 200.0]:
			suma += 1
			if solo.call(Mundo.camino(z) + x, z) < 30.0:
				bajas += 1
	print("        sin señal en %d de %d puntos del valle" % [bajas, suma])
	revisar(bajas > suma * 0.08 and bajas < suma * 0.5, "hay sombras de señal, pero no en todas partes")
	# Reporte
	var hondo := Vector2.ZERO
	for z in range(800, -1400, -40):
		if solo.call(Mundo.camino(z), z) < 25.0:
			hondo = Vector2(Mundo.camino(z), z)
			break
	var r: Companero = juego.escuadra.quien(&"operador_radio")
	revisar(hondo != Vector2.ZERO and medir.call(hondo.x, hondo.y) > solo.call(hondo.x, hondo.y) + 20.0, "el de la radio suma señal en lo hondo (%d %% y %d %%)" % [roundi(solo.call(hondo.x, hondo.y)), roundi(medir.call(hondo.x, hondo.y))])
	p.guardias[3].caer()
	p.guardias[4].caer()
	r.estado = Companero.Estado.HERIDO
	juego.senal = 12.0
	juego._al_tocar(&"radio_reportar")
	revisar(juego.reportados == 0 and "Señal" in juego.hud.aviso, "con poca señal solo hay estática: «%s»" % juego.hud.aviso)
	juego.senal = 80.0
	var carga := juego.vida.pila_radio
	juego._al_tocar(&"radio_reportar")
	revisar(juego.reportados == 2 and juego.vida.pila_radio < carga, "con señal confirma: «%s»" % juego.hud.voz_texto)
	r.estado = Companero.Estado.SIGUE
	juego._al_tocar(&"radio_coordenadas")
	revisar("Te tengo" in juego.hud.voz_texto, "y da coordenadas: «%s»" % juego.hud.voz_texto)
	# Escondidos
	var ocultos := p.guardias.filter(func(g: Guardia) -> bool: return g.escondido)
	revisar(ocultos.size() == Patrullas.ESCONDIDOS, "%d esperan tras las rocas" % ocultos.size())
	await _salida_con(&"despejar")
	p = juego.patrullas
	ocultos = p.guardias.filter(func(g: Guardia) -> bool: return g.escondido)
	var tapados := 0
	var asomados := 0
	var dentro := 0
	var fuera := {}
	for k in 45:
		await esperar(1.0)
		for g: Guardia in ocultos:
			var espacio := g.get_world_3d().direct_space_state
			var q := PhysicsPointQueryParameters3D.new()
			q.position = g.global_position + Vector3(0, 1.0, 0)
			q.collision_mask = 1
			if not espacio.intersect_point(q).is_empty():
				dentro += 1
			if g._espera > 0.0 and g._tramo == 1:
				tapados += 1 if g._postura == 1 else 0
			elif g._espera > 0.0 and g._tramo == 3:
				asomados += 1
				fuera[g] = true
	print("        dentro %d tapados %d asomados %d" % [dentro, tapados, asomados])
	revisar(dentro == 0 and tapados > asomados and fuera.size() >= 8, "agachados tras la roca, se asoman %d de %d en 45 s" % [fuera.size(), ocultos.size()])
	# Ajustes de imagen
	Ajustes.poner(&"fps", 0)
	juego.aplicar_ajustes()
	revisar(Engine.max_fps == 30, "FPS baja a 30")
	Ajustes.poner(&"fps", 2)
	Ajustes.poner(&"graficos", 0)
	juego.aplicar_ajustes()
	revisar(is_equal_approx(juego.get_viewport().scaling_3d_scale, 0.6) and not juego.mundo.cesped.visible, "gráficos en BAJA: menos resolución y sin hierba")
	Ajustes.graficos = 2
	juego.aplicar_ajustes()
	DirAccess.remove_absolute(Campana.ARCHIVO)
	DirAccess.remove_absolute(Ajustes.ARCHIVO)


## Un robot juega la salida de noche de principio a fin, solo con los controles: palanca, giro y botones.
func completa() -> void:
	var c := Campana.new()
	c.operacion = &"infiltrar"
	Principal.campana = c
	Principal.en_base = true
	await _abrir_escena()
	juego.base.ir(&"entrada")
	await _pulsar(&"desplegar")
	await _pulsar(&"confirmar")
	await _otra_escena()
	await esperar(10.5)
	var j := juego.jugador
	# Del helicóptero al punto de tiro hay 150 m
	var ruta: Array[Vector2] = [Vector2(-110, 565), Operaciones.PUNTO_DE_TIRO]
	var reloj := [0.0]
	var bien := await _caminar(ruta, reloj, 3600.0)
	revisar(bien, "camina del helicóptero al punto de tiro en %d min de juego, a %d m del objetivo; vida %d %%, agua %d %%" % [roundi(reloj[0] / 60.0), roundi(juego.falta_al_objetivo()), roundi(juego.vida.salud), roundi(juego.vida.agua)])
	revisar(not juego.descubierto, "sin que nadie lo vea")
	juego.hud.palanca = Vector2.ZERO
	juego._al_tocar(&"acostarse")
	juego._al_soltar(&"acostarse")
	await esperar(1.5)
	# Mide, pone la torreta de la tarjeta y tira cuando el jefe se detiene
	var g := juego.patrullas.jefe
	juego._al_tocar(&"mira")
	var tiros := 0
	while g.en_pie and tiros < 5:
		while g.moviendose or g._espera < 4.2:
			await physics_frame
		j.mirar_a(g.centro())
		await physics_frame
		juego._al_tocar(&"medir")
		await esperar(0.6)
		juego.torreta = snappedf(juego.hud._tarjeta[_fila()].y, 0.1)
		j.mirar_a(g.centro())
		juego._al_tocar(&"fuego")
		tiros += 1
		await esperar(7.0)
	revisar(not g.en_pie and juego.metros_al_jefe > 1900, "abate al jefe a %d m con %d tiros" % [juego.metros_al_jefe, tiros])
	juego._al_tocar(&"salir")
	juego._al_tocar(&"acostarse")
	juego._al_soltar(&"acostarse")
	bien = await _caminar([Vector2(-60, 760), Vector2(-20, 1000), Vector2(0, 1070)] as Array[Vector2], reloj, 900.0)
	revisar(bien and juego.hud.salida == &"llamar", "vuelve al Mirador")
	juego._al_tocar(&"radio")
	juego._al_tocar(&"acostarse")
	juego._al_soltar(&"acostarse")
	for i in ceili(Recogida.LLEGA + 1.0):
		await esperar(1.0)
	var cerca := juego.patrullas.guardias.filter(func(x: Guardia) -> bool: return x.en_pie and x.global_position.distance_to(j.position) < 330.0).size()
	print("        al aterrizar: vida %d %%, guardias a menos de 330 m: %d, visto: %s" % [roundi(juego.vida.salud), cerca, juego.descubierto])
	juego._al_tocar(&"acostarse")
	juego._al_soltar(&"acostarse")
	var puerta := Recogida.LUGAR + Vector2(3.0, -0.5)
	bien = await _caminar([puerta + Vector2(2, -9), puerta] as Array[Vector2], reloj, 40.0)
	revisar(juego.hud.salida == &"abordar", "llega a la puerta a tiempo")
	juego._al_tocar(&"abordar")
	await esperar(Recogida.SALIDA + 0.3)
	await _otra_escena()
	revisar(Principal.en_base and c.informe.cumplida, "y vuelve a la base con el encargo cumplido: +%d" % c.informe.pago)
	DirAccess.remove_absolute(Campana.ARCHIVO)


## Sigue los puntos empujando la palanca. Usa MARCHA cuando el juego la ofrece.
func _caminar(ruta: Array[Vector2], reloj: Array, tope: float) -> bool:
	var j := juego.jugador
	var inicio: float = reloj[0]
	for p in ruta:
		while Vector2(j.position.x, j.position.z).distance_to(p) > 1.6 * Engine.time_scale:
			if juego.hud.hoja == &"abatido" or reloj[0] - inicio > tope:
				print("        se quedó en ", j.position, " yendo a ", p, " ", juego.hud.hoja, juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.en_pie and g.global_position.distance_to(j.position) < 260.0).map(func(g: Guardia) -> Array: return [g.get_index(), g.ruta[0], g.estado, g.escondido]))
				return false
			var d := p - Vector2(j.position.x, j.position.z)
			j.guinada = atan2(-d.x, -d.y)
			juego.hud.palanca = Vector2(0, -1)
			if juego.hud.puede_marchar and not juego.marcha:
				juego._al_tocar(&"marcha")
				juego.hud.carrera = false
			await physics_frame
			reloj[0] += Engine.time_scale / 60.0
	juego.hud.palanca = Vector2.ZERO
	return true


func base() -> void:
	# Con change_scene la escena es la actual, como en el teléfono
	juego.queue_free()
	await process_frame
	paused = false
	change_scene_to_file("res://juego/principal.tscn")
	await _otra_escena()
	var b := juego.base
	var c := Principal.campana
	revisar(b != null and b.visible and paused, "el juego abre en la base, con el valle en pausa")
	# Todas las pantallas, sin botones encimados
	var malas: Array[String] = []
	for s: Array in [[&"entrada", &""], [&"personaje", &"rapido"], [&"personaje", &"ropa"], [&"personaje", &"vida"], [&"personaje", &"paquetes"], [&"contactos", &""], [&"operaciones", &""], [&"armero", &"mantenimiento"], [&"armero", &"recarga"], [&"armero", &"libreta"],
			[&"suministros", &"comprar"], [&"suministros", &"devolver"], [&"suministros", &"historial"], [&"suministros", &"ropa"], [&"personaje", &"elegir"]]:
		b.ir(s[0], s[1])
		await process_frame
		await process_frame
		var mal := _encimados()
		if mal != "":
			malas.append("%s/%s: %s" % [s[0], s[1], mal])
	b.ir(&"personaje", &"rapido")
	b._tocar(&"lado_tienda")
	await process_frame
	await process_frame
	if _encimados() != "":
		malas.append("tienda al lado: %s" % _encimados())
	b._tocar(&"lado_deposito")
	b.ir(&"personaje", &"ropa")
	await process_frame
	for d: Array in Ropero.CUADROS:
		await _pulsar(StringName("cuadro_" + d[0]))
		if _encimados() != "":
			malas.append("cuadro %s: %s" % [d[0], _encimados()])
		await _pulsar(&"cerrar_cuadro")
	for modal: StringName in [&"salida", &"informe", &"ficha"]:
		b.ir(&"entrada")
		b.articulo = &"casco"
		b.modal = modal
		await process_frame
		await process_frame
		if _encimados() != "":
			malas.append("%s: %s" % [modal, _encimados()])
	revisar(malas.is_empty(), "ningún botón encimado ni fuera de la pantalla %s" % [malas])
	# Pedir y devolver
	b.ir(&"entrada")
	await _pulsar(&"ir_suministros")
	await _pulsar(&"categoria_g_equipo")
	await _pulsar(&"categoria_placas")
	revisar(b._articulos().has(&"placa_acero") and not b._articulos().has(&"casco") and not b._articulos().has(&"agua"), "las categorías filtran el catálogo")
	b._busca.text = "PLACA"
	revisar(b._articulos().size() == 8 and b._articulos().has(&"placa_chica"), "la búsqueda encuentra por nombre")
	b._busca.text = ""
	await _pulsar(&"articulo_placa_ceramica")
	revisar(b.modal == &"ficha" and c.presupuesto == 18500, "la tarjeta abre la ficha antes de pedir")
	var habia := _hay(&"placa_ceramica")
	var cuesta := c.precio(&"placa_ceramica")
	await _pulsar(&"pedir")
	revisar(_hay(&"placa_ceramica") == habia + 1 and c.presupuesto == 18500 - cuesta, "pedir una placa la deja en el depósito y descuenta %d" % cuesta)
	await _pulsar(&"cerrar_modal")
	await _pulsar(&"sub_devolver")
	var cual: Objeto = c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"placa_ceramica")[0]
	b._al_tocar_objeto(cual)
	var antes := c.presupuesto
	await _pulsar(&"confirmar_devolver")
	revisar(c.presupuesto == antes + 475 and _hay(&"placa_ceramica") == habia, "devolverla entera regresa la mitad")
	c.presupuesto = 100
	revisar(not c.comprar(&"casco") and c.presupuesto == 100, "sin presupuesto no se pide")
	c.presupuesto = 18500
	# Depósito: filtro, arrastrar, llevar y dejar
	b.ir(&"personaje", &"equipamiento")
	await _pulsar(&"filtro_municion")
	revisar(b._vista.size() == 5, "el filtro Munición deja las cinco cajas (%d)" % b._vista.size())
	await _pulsar(&"filtro_todo")
	var gorra: Objeto = c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"gorra")[0]
	var zona: Array = b._zonas.filter(func(z: Array) -> bool: return z[0] == c.deposito)[0]
	var de: Vector2 = zona[1] + (Vector2(gorra.celda) + Vector2(gorra.medida()) * 0.5) * (zona[2] as float)
	var hacia: Vector2 = b._caja_ranura(EquipoRapido.datos_de(&"casco")).get_center()
	b._bajar(de)
	b._apretado = 1.0
	b._dedo = 0
	for k in 10:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = de.lerp(hacia, (k + 1) / 10.0)
		e.relative = (hacia - de) / 10.0
		b._input(e)
	b._soltar(hacia)
	b._dedo = -1
	revisar(Inventario.en_ranura(c.inventario.cabeza) == &"gorra" and _hay(&"casco") == 1, "arrastrar la gorra a la cabeza la cambia por el casco")
	b.elegido = c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"torniquete")[0]
	var llevaba := c.inventario.cuantos(&"torniquete")
	b.hacer(&"llevar")
	revisar(c.inventario.cuantos(&"torniquete") == llevaba + 1 and _hay(&"torniquete") == 0, "LLEVAR pasa una cosa del depósito a tu equipo")
	var balas: Objeto = c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"caja_balas")[0]
	var todas := _hay(&"caja_balas")
	b.elegido = balas
	b.hacer(&"separar")
	revisar(_hay(&"caja_balas") == todas and c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"caja_balas").size() == 2, "SEPARAR parte la pila sin perder balas")
	# Paquetes
	b.ir(&"personaje", &"paquetes")
	await _pulsar(&"guardar_kit")
	revisar(c.kits.size() == 1 and c.falta(c.kits[0]).is_empty(), "se guarda un paquete y está completo")
	var kilos := c.inventario.kilos()
	c.vaciar_equipo()
	revisar(c.inventario.todo().is_empty() and c.inventario.cabeza.objetos.is_empty(), "vaciar el equipo lo deja todo en el depósito")
	await _pulsar(&"kit_0")
	revisar(absf(c.inventario.kilos() - kilos) < 0.02 and Inventario.en_ranura(c.inventario.cabeza) == &"gorra", "equipar el paquete lo deja igual: %.2f y %.2f kg" % [kilos, c.inventario.kilos()])
	# Recarga y taller
	b.ir(&"armero", &"recarga")
	var lista := b._cargadores()
	for i in lista.size():
		if lista[i].id == &"cargador" and lista[i].balas > 0:
			b.cargando = lista[i]
			await process_frame
			break
	var o1 := b.cargando
	revisar(o1 != null and o1 != c.inventario.puesto, "se elige un cargador de la lista")
	await _pulsar(&"cargador_vaciar")
	for i in 400:
		b._avanzar_tarea(0.1)
	revisar(o1.balas == 0, "el cargador se vacía en el taller")
	await _pulsar(&"bala_perforante")
	for i in 100:
		b._avanzar_tarea(0.1)
	revisar(o1.balas == 1 and o1.tiros[0] == &"perforante", "una perforante del depósito entra al cargador")
	await _pulsar(&"cargador_llenar")
	for i in 400:
		b._avanzar_tarea(0.1)
	revisar(o1.balas == 5, "y se llena")
	b.ir(&"armero")
	c.canon = 20.0
	await _pulsar(&"limpiar")
	for i in 60:
		b._avanzar_tarea(0.1)
	revisar(c.canon == 100.0 and _hay(&"kit_limpieza") == 1, "limpiar el rifle gasta un kit")
	# Dormir adelanta el reloj y cambia la luz
	b.ir(&"personaje", &"vida")
	juego.vida.descanso = 20.0
	var reloj := c.minutos
	var luz := (juego.get_node("Sol") as DirectionalLight3D).light_energy
	await _pulsar(&"dormir")
	for i in 40:
		b._avanzar_tarea(0.1)
	revisar(c.minutos == reloj and juego.vida.descanso == 20.0, "sin saco de dormir no se duerme")
	c.deposito.guardar(Objeto.nuevo(&"saco"))
	await _pulsar(&"dormir")
	for i in 40:
		b._avanzar_tarea(0.1)
	revisar(c.minutos == reloj + 480 and juego.vida.descanso == 95.0, "con el saco pasa 8 horas y deja el descanso en 95: son las %s" % c.texto_hora())
	revisar((juego.get_node("Sol") as DirectionalLight3D).light_energy < luz * 0.5, "y afuera ya es de noche")
	# Ropa: efecto y guardar
	juego.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	revisar(b.seccion == &"entrada", "el botón Atrás del teléfono vuelve a la entrada")
	b.ir(&"personaje", &"ropa")
	await _pulsar(&"cuadro_patron")
	var se_ve := c.vestuario.se_ve(&"arido")
	var tenia := c.presupuesto
	b.tocar_ropa(&"patron_noche")
	revisar(c.vestuario.se_ve(&"arido") > se_ve and c.vestuario.se_ve(&"noche") < c.vestuario.se_ve(&"arido"), "el patrón de noche se ve más de día en lo árido")
	await _pulsar(&"cerrar_cuadro")
	revisar(c.vestuario.puesto[&"patron"] == &"arido" and c.presupuesto == tenia, "probarse ropa sin comprarla no la cambia ni cobra")
	await _pulsar(&"cuadro_torso")
	c.presupuesto += 2000
	b.tocar_ropa(&"impermeable")
	await process_frame
	await _pulsar(&"comprar_probado")
	await _pulsar(&"cerrar_cuadro")
	revisar(c.vestuario.es_mia(&"impermeable") and c.presupuesto == tenia + 2000 - c.vestuario.precio(&"impermeable"), "comprar la capa la deja puesta y descuenta %d" % c.vestuario.precio(&"impermeable"))
	c.presupuesto = tenia
	revisar(c.vestuario.puesto[&"torso"] == &"impermeable" and c.vestuario.moja() < 1.0 and c.vestuario.ruido() > 1.0, "la capa impermeable moja menos y suena más")
	# Guardar y cargar
	var copia := Campana.de_texto(c.a_texto())
	var uno := c.a_texto().split("\n")
	var dos := copia.a_texto().split("\n")
	revisar(uno == dos, "la partida guardada vuelve igual")
	for i in mini(uno.size(), dos.size()):
		if uno[i] != dos[i]:
			print("        ", uno[i].left(200), "  |  ", dos[i].left(200))
			break
	revisar(Campana.de_texto("basura").presupuesto == 18500, "un archivo dañado empieza de nuevo en vez de fallar")
	# Alertas
	b.ir(&"entrada")
	c.operacion = &"recuperar"
	revisar(b._alertas().is_empty() or not "Sin agua" in b._alertas(), "sin alertas falsas: %s" % [b._alertas()])
	for id: StringName in [&"agua", &"botella"]:
		while c.inventario.gastar(id):
			pass
	c.inventario.frente.objetos[0].estado = 0.0
	revisar("Sin agua" in b._alertas() and "Placa del frente rota" in b._alertas(), "avisa sin agua y con placa rota: %s" % [b._alertas()])
	# Salir, recuperar la radio y volver
	c.alijo = true
	antes = c.presupuesto
	await _pulsar(&"desplegar")
	revisar(b.modal == &"salida", "DESPLEGAR muestra el resumen antes de salir")
	await _pulsar(&"confirmar")
	await _otra_escena()
	revisar(not Principal.en_base and juego.patrullas.guardias.size() == Patrullas.TOTAL and not paused, "se despliega en el valle con los talibanes")
	revisar(juego.jugador.ambiente_mira() != null and Principal.campana == c, "el equipo es el mismo de la base")
	var bultos := juego.inventario.bultos.filter(func(x: Inventario.Bulto) -> bool: return x.mueble == &"").map(func(x: Inventario.Bulto) -> String: return x.dentro.nombre)
	revisar("Alijo" in bultos and not c.alijo and bultos.size() == 2, "el alijo espera en el valle: %s" % [bultos])
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	var radio: Objeto = null
	for x: Inventario.Bulto in juego.inventario.bultos:
		for o in x.dentro.objetos:
			if o.id == &"radio":
				radio = o
				x.dentro.quitar(o)
				break
	revisar(radio != null and juego.inventario.guardar(radio), "la radio está en la mochila perdida y se puede tomar")
	juego.jugador.position += Vector3(0, 0, -300)
	revisar(not juego.en_salida(), "lejos del Mirador no se puede extraer")
	juego.jugador.position += Vector3(0, 0, 300)
	revisar(juego.en_salida(), "en el Mirador sí")
	juego._al_tocar(&"radio")
	juego.recogida.tiempo = Recogida.LLEGA
	await esperar(0.2)
	juego.jugador.position = juego.recogida.lugar + Vector3(3.4, 0.2, 0)
	await esperar(0.2)
	juego._al_tocar(&"abordar")
	await esperar(Recogida.SALIDA + 0.3)
	await _otra_escena()
	b = juego.base
	revisar(Principal.en_base and c.informe.get("cumplida", false) and c.presupuesto == antes + 8000, "volver con la radio cumple y paga 8000")
	revisar(b.modal == &"informe" and c.confianza[&"mando"] == 1 and c.inventario.cuantos(&"radio") == 0, "se lee el informe, sube la confianza y se entrega la radio")
	await _pulsar(&"cerrar_modal")
	# El valle no se queda con cosas viejas
	c.operacion = &"practica"
	await _pulsar(&"desplegar")
	await _pulsar(&"confirmar")
	await _otra_escena()
	revisar(juego.patrullas.guardias.is_empty() and juego.inventario.bultos.filter(func(x: Inventario.Bulto) -> bool: return x.mueble == &"").size() == 1, "la práctica sale sin guardias y con un solo bulto")
	revisar(juego.inventario.bultos[0].dentro.objetos.all(func(o: Objeto) -> bool: return o.id != &"radio"), "la radio solo aparece en su encargo")
	juego.placas_caidas = 2
	juego._al_tocar(&"a_la_base")
	await _otra_escena()
	revisar(Principal.en_base and c.presupuesto == antes + 8000 + 300, "cada placa del campo de tiro paga 150")
	DirAccess.remove_absolute(Campana.ARCHIVO)


# --- 0.11.0 ---------------------------------------------------------------------

func _poner_en(p: Vector3) -> void:
	juego.jugador.position = p
	juego.jugador.velocity = Vector3.ZERO


## ABORTAR: dos toques, llega donde estés, espanta y se cobra una parte.
func abortar() -> void:
	await _salida_con(&"despejar")
	var j := juego.jugador
	var p := juego.patrullas
	juego.vida.set("salud", 100.0)
	_poner_en(Vector3(Mundo.camino(700.0), juego.mundo.altura(Mundo.camino(700.0), 700.0) + 0.2, 700.0))
	juego.escuadra.formar()
	await esperar(0.5)
	juego.senal = 80.0
	juego.hud.canal = true
	for g in p.guardias.slice(0, 5):
		g.caer()
	juego._al_tocar(&"radio_abortar")
	revisar(not is_instance_valid(juego.recogida), "un toque en ABORTAR solo pide confirmar")
	juego.senal = 80.0
	juego._al_tocar(&"radio_abortar")
	revisar(is_instance_valid(juego.recogida) and juego.recogida.urgente, "el segundo toque llama al rescate")
	if not is_instance_valid(juego.recogida):
		return
	var r := juego.recogida
	var lejos := Vector2(r.lugar.x - j.position.x, r.lugar.z - j.position.z).length()
	revisar(r.llega >= 90.0 and r.llega <= 150.0 and lejos < 130.0, "llega en %d s a un claro a %d m, sin volver al Mirador" % [roundi(r.llega), roundi(lejos)])
	# Unos cuantos cerca, para ver que huyan
	var cerca: Array = p.guardias.filter(func(g: Guardia) -> bool: return g.en_pie).slice(0, 6)
	r.tiempo = r.llega - Recogida.RASANTE
	var bajo := INF
	var choca := false
	var huyen := {}
	for i in 60 * 60:
		await physics_frame
		juego.vida.salud = 100.0
		for k in cerca.size():
			if i >= 60 and i % 30 == 0 and not r._paso and cerca[k].en_pie:
				cerca[k].position = r.lugar + Vector3(cos(k), 0, sin(k)) * 38.0
				cerca[k].position.y = juego.mundo.altura(cerca[k].position.x, cerca[k].position.z)
		for g: Guardia in cerca:
			if g.estado == Guardia.Estado.HUYE or g.estado == Guardia.Estado.CUBRE:
				huyen[g] = true
		if r.heli.visible and r.fase == Recogida.Fase.VIENE and Vector2(r.heli.position.x - r.lugar.x, r.heli.position.z - r.lugar.z).length() > 60.0:
			var alto := r.heli.position.y - juego.mundo.altura(r.heli.position.x, r.heli.position.z)
			bajo = minf(bajo, alto)
			choca = choca or alto < 3.0
		if r.fase == Recogida.Fase.POSADO:
			break
	revisar(r.fase == Recogida.Fase.POSADO, "aterriza")
	revisar(bajo < 40.0 and not choca, "pasa bajo, a %d m del suelo, sin chocar" % roundi(bajo))
	revisar(huyen.size() >= mini(3, cerca.filter(func(g: Guardia) -> bool: return g.en_pie or huyen.has(g)).size()), "espanta a %d de %d que estaban cerca" % [huyen.size(), cerca.size()])
	_poner_en(r.lugar + Vector3(1.7, 0.3, -0.6))
	await esperar(0.3)
	revisar(r.se_puede_subir(), "se sube por la puerta")
	var antes := Principal.campana.presupuesto
	r.subir()
	r.saltar()
	await esperar(2.0)
	await _otra_escena()
	var i := Principal.campana.informe
	revisar(Principal.en_base and i.abortada and i.salvo and i.pago > 0 and i.pago < 12500 * 0.35 and Principal.campana.presupuesto > antes, "vuelves a salvo y cobras una parte: %s de 12500" % i.pago)
	# La inteligencia: un tiro cerca los manda a cubrirse, a huir o a rodear
	await _salida_con(&"despejar")
	juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
	_poner_en(Vector3(0, juego.mundo.altura(0, 1078) + 0.2, 1078))
	var visto := {}
	for ronda in 3:
		for g in juego.patrullas.guardias:
			if g.en_pie and not g.escondido:
				juego.patrullas.pego_una_bala(g.global_position + Vector3(2, 0, 1), juego.jugador.ojos())
				break
		juego.patrullas.se_oyo_un_tiro(juego.jugador.global_position + Vector3(0, 0, -300), false, 1.6)
		for f in 60 * 8:
			await physics_frame
			juego.vida.salud = 100.0
			for g in juego.patrullas.guardias:
				visto[g.estado] = true
	revisar(visto.has(Guardia.Estado.CUBRE), "con los tiros, alguno se cubre")
	var g2: Guardia = juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.en_pie)[4]
	var desde := g2.global_position
	g2.huir(juego.jugador.global_position, 12.0)
	await esperar(5.0)
	revisar(g2.estado == Guardia.Estado.HUYE and g2.global_position.distance_to(juego.jugador.global_position) > desde.distance_to(juego.jugador.global_position), "y si huye, se aleja")


## Zonas, sangrado, energía, cuerpos, dar y pedir, clima.
func heridas() -> void:
	var v := Supervivencia.new()
	var suma := 0.0
	for z: StringName in v.zonas:
		suma += v.zonas[z]
	revisar(is_equal_approx(suma, 445.0) and v.zonas.size() == 7, "siete zonas y 445 puntos")
	v.herir(10.0, &"brazo_izq")
	revisar(v.zonas[&"brazo_izq"] < 60.0 and v.zonas[&"torax"] == 88.0, "el golpe baja solo su zona")
	v.sangra.clear()
	var sin: Array = v.usar(&"torniquete")
	revisar(not sin[0], "sin hemorragia grave el torniquete no se gasta: «%s»" % sin[1])
	v.sangra[&"pierna_der"] = Supervivencia.Sangra.GRAVE
	v.usar(&"venda", &"pierna_der")
	revisar(v.sangra.has(&"pierna_der"), "una venda no corta una hemorragia grave")
	revisar(v.usar(&"torniquete", &"pierna_der")[0] and v.sangra.is_empty(), "el torniquete sí")
	v.zonas[&"torax"] = 40.0
	v.usar(&"venda", &"torax")
	revisar(is_equal_approx(v.zonas[&"torax"], 70.0), "la venda cura 30 puntos donde la pones")
	v.usar(&"kit_medico")
	v.terminar_cura()
	revisar(v.salud > 99.9, "el kit médico cura todo")
	revisar(v.herir(80.0, &"cabeza"), "la cabeza sin puntos te tumba")
	await _salida_con(&"despejar")
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	# Energía
	var inv := juego.inventario
	var e := juego.energia
	var b := inv.bateria()
	b.estado = 40.0
	juego.vida.pila_radio = 50.0
	e.modo = Energia.Modo.AL_SOL
	for k in 20:
		e.tick(3.0, inv, juego.vida, 12.0, 1.0, 1.0, false)
	revisar(e.entra > 2.0 and e.ritmo > 0.0, "a mediodía entran %s W, +%s %% por minuto" % [Hud.decimal(e.entra), Hud.decimal(e.ritmo)])
	revisar(juego.vida.pila_radio > 50.5, "el cargador llena la radio: %s %%" % Hud.decimal(juego.vida.pila_radio))
	e.tick(3.0, inv, juego.vida, 1.0, 1.0, 1.0, false)
	revisar(e.entra < 0.01, "de noche el panel no da nada")
	e.modo = Energia.Modo.CUBIERTO
	e.tick(3.0, inv, juego.vida, 12.0, 1.0, 1.0, false)
	revisar(e.entra < 0.01 and e.destello == 0.0, "tapado no carga ni brilla")
	# Cuerpos
	var g: Guardia = juego.patrullas.guardias[3]
	g.caer()
	await esperar(0.3)
	_poner_en(g.global_position + Vector3(0.8, 0.3, 0.8))
	await esperar(0.4)
	revisar(juego.hud.bulto_cerca != null and juego.hud.bulto_cerca.cuerpo != &"", "junto a un caído sale REVISAR")
	juego._al_tocar(&"registrar")
	await esperar(1.0)
	revisar(not juego.pantalla_mochila.visible, "revisar toma su tiempo")
	await esperar(3.0)
	revisar(juego.pantalla_mochila.visible and not paused and juego.revisados[0] == 1, "se abre sin detener el juego")
	juego.pantalla_mochila._tocar(&"cerrar")
	# Dar y pedir
	var c: Companero = juego.escuadra.gente[2]
	_poner_en(Vector3(0, juego.mundo.altura(0, 1078) + 0.2, 1078))
	juego.escuadra.formar()
	var vendas := inv.cuantos(&"venda")
	revisar(juego.escuadra.pedir(c, &"venda")[0] and inv.cuantos(&"venda") > vendas, "el médico te pasa vendas")
	vendas = inv.cuantos(&"venda")
	revisar(juego.escuadra.dar(c, &"venda")[0] and inv.cuantos(&"venda") < vendas, "y se las puedes devolver")
	# Clima
	var clima := juego.clima
	clima.fijo = false
	clima.falta = 0.5
	var antes := clima.cielo
	await esperar(1.0)
	revisar(clima.cielo != antes and clima.falta > 470.0, "a los 8 minutos cambia el cielo: %s" % clima.texto())
	clima.poner(Clima.Cielo.NIEBLA)
	clima.mezcla = 1.0
	var ve := clima.vista()
	clima.poner(Clima.Cielo.DESPEJADO)
	clima.mezcla = 1.0
	revisar(ve < clima.vista() * 0.7, "con niebla te ven bastante menos")
	# Hojarasca y malla
	inv.capa.objetos.assign([Objeto.nuevo(&"ghillie_arido")])
	juego.jugador.velocity = Vector3.ZERO
	juego.jugador.cambiar_postura(Jugador.Postura.ACOSTADO)
	var bien := juego._hojarasca()
	inv.capa.objetos.assign([Objeto.nuevo(&"ghillie_selva")])
	revisar(bien < 0.5 and juego._hojarasca() > 1.0, "la hojarasca del valle esconde y la de selva delata")
	# Animales
	juego.fauna.espantar_aves(true)
	revisar(not juego.fauna._posadas and juego.fauna.cabras.size() == 5, "hay cabras y las aves levantan vuelo")
	# Guardar y leer
	juego.vida.sangra[&"pierna_izq"] = 1
	var otra := Campana.de_texto(Principal.campana.a_texto())
	revisar(otra.vida.sangra.get(&"pierna_izq", 0) == 1 and otra.inventario.capa.objetos.size() == 1 and otra.inventario.panel.objetos.size() == inv.panel.objetos.size(), "se guardan heridas, traje y panel")


func casas() -> void:
	await _salida_con(&"despejar")
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	# Aquí solo se miran las casas: que no cuenten los guardias, que oyen la puerta y tiran
	for g: Guardia in juego.patrullas.guardias:
		g.en_pie = false
	juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
	var lista := juego.mundo.casas
	revisar(lista.size() == 5, "cinco casas abiertas")
	var con_llave := lista.filter(func(c: Casa) -> bool: return c.llave != &"")
	revisar(con_llave.size() == 2 and con_llave[0].llave == &"llave_bodega" and con_llave[1].llave == &"llave_cuartel", "dos casas están con llave")
	# Sin llave no abre; corriendo se tumba y se oye
	var cerrada: Casa = con_llave[0]
	var ante := cerrada.puerta() + cerrada.global_basis.z.normalized() * 1.2
	_poner_en(Vector3(ante.x, juego.mundo.altura(ante.x, ante.z) + 0.3, ante.z))
	await esperar(0.4)
	juego._al_tocar(&"puerta")
	revisar(not cerrada.abierta and "llave" in juego.hud.aviso, "sin la llave no abre: «%s»" % juego.hud.aviso)
	juego.inventario.guardar(Objeto.nuevo(&"llave_bodega"))
	juego.inventario.guardar(Objeto.nuevo(&"llave_cuartel"))
	revisar(juego.inventario.llavero.objetos.size() == 2 and not juego.inventario.llavero.guardar(Objeto.nuevo(&"venda")), "las llaves van solas al llavero, y nada más cabe ahí")
	juego.vida.ruido = 0.0
	juego._al_tocar(&"puerta")
	revisar(cerrada.abierta and juego.inventario.llavero.objetos.size() == 2, "con la llave abre, y la llave se conserva")
	cerrada.mover_puerta(false, true)
	cerrada.llave = &"llave_taller"
	juego.usar_puerta(true)
	revisar(cerrada.abierta and juego.vida.ruido == 1.0, "corriendo se tumba, y se oye")
	cerrada.mover_puerta(false, true)
	cerrada.llave = &"llave_bodega"
	await esperar(0.5)
	var trae := juego.inventario.bultos.filter(func(b: Inventario.Bulto) -> bool: return b.dentro.objetos.any(func(o: Objeto) -> bool: return o.dato("abre") != null))
	revisar(trae.size() >= 2, "hay llaves en el valle para encontrar (%d)" % trae.size())
	var muebles := juego.inventario.bultos.filter(func(b: Inventario.Bulto) -> bool: return b.mueble != &"")
	revisar(muebles.size() >= 12, "%d muebles para revisar" % muebles.size())
	for n in lista.size():
		var c := lista[n]
		var puerta := c.puerta()
		var frente := c.global_basis.z.normalized()
		var fuera := puerta + frente * 1.4
		fuera.y = juego.mundo.altura(fuera.x, fuera.z) + 0.3
		_poner_en(fuera)
		juego.jugador.guinada = atan2(frente.x, frente.z)
		await esperar(0.5)
		juego.hud.palanca = Vector2(0, -1)
		await esperar(1.2)
		var paso := c.adentro(juego.jugador.global_position)
		juego.hud.palanca = Vector2.ZERO
		_poner_en(fuera)
		await esperar(0.3)
		var hay := juego.hud.puerta
		juego._al_tocar(&"puerta")
		await esperar(1.0)
		juego.hud.palanca = Vector2(0, -1)
		await esperar(1.6)
		juego.hud.palanca = Vector2.ZERO
		if paso or hay != &"ABRIR" or not c.adentro(juego.jugador.global_position):
			print("        ", paso, " ", hay, " fuera ", c.to_local(fuera), " quedó ", c.to_local(juego.jugador.global_position), " puerta ", c.to_local(puerta), " abierta ", c.abierta)
		revisar(not paso and hay == &"ABRIR" and c.adentro(juego.jugador.global_position), "casa %d: cerrada no pasas, abierta entras" % (n + 1))
		if n == 0:
			revisar(juego.cobertura(juego.jugador.global_position) < 0.3, "bajo techo no da el sol")
		var alcanza := 0
		for cual in c.lleva:
			var m := c.lugar_de(cual)
			var hacia := c.global_position - m
			hacia.y = 0.0
			_poner_en(m + hacia.normalized() * 1.1)
			await esperar(0.35)
			if juego.hud.bulto_cerca != null and juego.hud.bulto_cerca.mueble != &"":
				alcanza += 1
		revisar(alcanza == c.lleva.size(), "casa %d: se revisan sus %d muebles" % [n + 1, alcanza])
	for g: Guardia in juego.patrullas.guardias:
		g.en_pie = true
	var con_gas := lista.filter(func(c: Casa) -> bool: return c.con_gas)
	revisar(not con_gas.is_empty(), "hay casas con cilindro de gas")
	var gas: Node3D = null
	for s: Node in con_gas[0].find_children("*", "StaticBody3D", true, false):
		if s.has_meta(&"explosivo"):
			gas = s
	var g: Guardia = juego.patrullas.guardias[2]
	g.position = gas.global_position + Vector3(3, 0, 0)
	var alla := gas.global_position + Vector3(30, 0, 0)
	_poner_en(Vector3(alla.x, juego.mundo.altura(alla.x, alla.z) + 0.2, alla.z))
	juego.vida.salud = 100.0
	await esperar(0.5)
	juego.explotar(gas)
	await esperar(0.3)
	revisar(not g.en_pie and not is_instance_valid(gas), "el gas explota y alcanza al que está al lado")
	revisar(juego.vida.salud > 99.0, "a 30 m no te pasa nada")


func selva() -> void:
	await _salida_con(&"selva_rio")
	var j := juego.jugador
	revisar(juego.mundo.selva != null and juego.patrullas.guardias.size() == Patrullas.EN_LA_SELVA, "el Amazonas carga con %d contrabandistas" % juego.patrullas.guardias.size())
	revisar(j.is_on_floor() and juego.mundo.casas.size() == 7, "pisas el claro y hay siete chozas")
	revisar(Operaciones.nombrar("Talibán abatido") == "Contrabandista abatido", "se les llama por su nombre")
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	var espacio := j.get_world_3d().direct_space_state
	var peor := 0.0
	var n := 0
	for i in 200:
		var x := randf_range(-400, 400)
		var z := randf_range(200, 1200)
		var y := juego.mundo.altura(x, z)
		var golpe := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y + 0.5, z), Vector3(x, y - 0.5, z), 1))
		if not golpe.is_empty():
			# En la barranca del río, que baja de golpe, se admite el doble
			peor = maxf(peor, absf(golpe.position.y - y) * (0.42 if absf(x - Selva.rio(z)) < 22.0 else 1.0))
			n += 1
	revisar(peor < 0.3 and n > 150, "el suelo que se ve es el que se pisa (peor %.2f m)" % peor)
	_poner_en(Vector3(-10, juego.mundo.altura(-10, 800) + 0.3, 800))
	await esperar(0.5)
	revisar(juego.senal < 90.0 and juego.senal > 15.0, "la selva come señal: %d %%" % roundi(juego.senal))
	revisar(juego.fauna.cabras.size() == 4 and juego.fauna.perro.is_empty(), "hay animales de la selva")
	_poner_en(Vector3(0, juego.mundo.altura(0, 1040) + 0.3, 1040))
	# Caminar al norte entre los árboles
	juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
	var desde := j.global_position
	j.guinada = 0.0
	juego.hud.palanca = Vector2(0, -1)
	await esperar(20.0)
	juego.hud.palanca = Vector2.ZERO
	revisar(desde.distance_to(j.global_position) > 40.0, "se avanza entre los troncos: %d m en 20 s" % roundi(desde.distance_to(j.global_position)))
	# Agua del río y recogida
	var orilla := Vector3(Selva.rio(700.0) + Selva.ANCHO + 1.0, 0, 700.0)
	_poner_en(Vector3(orilla.x, juego.mundo.altura(orilla.x, orilla.z) + 0.4, orilla.z))
	await esperar(0.5)
	revisar(juego.hay_agua_cerca(), "en la orilla se puede recolectar agua")
	for g in juego.patrullas.guardias.slice(0, 10):
		g.caer()
	revisar(Operaciones.cumplida(&"selva_rio", juego), "con diez abatidos se cumple")
	_poner_en(Vector3(0, juego.mundo.altura(0, 1078) + 0.3, 1078))
	await esperar(0.5)
	juego.senal = 90.0
	juego.pedir_extraccion()
	revisar(is_instance_valid(juego.recogida), "el helicóptero viene al claro")
	if is_instance_valid(juego.recogida):
		var r := juego.recogida
		r.tiempo = r.llega - 0.2
		await esperar(0.6)
		_poner_en(r.lugar + Vector3(1.7, 0.3, -0.6))
		await esperar(0.3)
		r.subir()
		r.saltar()
		await esperar(2.0)
		await _otra_escena()
		revisar(Principal.campana.informe.cumplida and Principal.campana.informe.pago == 14500, "vuelves y cobras %s" % Principal.campana.informe.pago)
		revisar(Misiones.lleva(&"amazonas", Principal.campana) == 1 and Misiones.lleva(&"ev_rio", Principal.campana) == 10, "y cuenta para las misiones del Amazonas")


func misiones() -> void:
	var c := Campana.new()
	revisar(Misiones.CATEGORIAS.size() == 4 and Misiones.CATEGORIAS.all(func(k: Array) -> bool: return Misiones.de(k[0], c).size() >= 1), "cuatro categorías con misiones")
	revisar(Misiones.LISTA.values().all(func(d: Array) -> bool: return Operaciones.LISTA.has(d[6])), "cada una dice dónde se hace")
	Misiones.contar(c, &"cumplidas", 2)
	revisar(Misiones.lleva(&"primera", c) == 1 and Misiones.lleva(&"sem_cumplir", c) == 2 and not Misiones.cobrar(&"sem_cumplir", c), "la cuenta avanza y no se cobra antes de tiempo")
	Misiones.contar(c, &"cumplidas")
	var antes := c.presupuesto
	revisar(Misiones.cobrar(&"sem_cumplir", c) and c.presupuesto == antes + 5000 and not Misiones.cobrar(&"sem_cumplir", c), "se cobra una sola vez")
	c = Campana.de_texto(c.a_texto())
	revisar(Misiones.cobrada(&"sem_cumplir", c), "y queda guardado")
	c.minutos += 7 * 1440
	revisar(not Misiones.cobrada(&"sem_cumplir", c) and Misiones.lleva(&"sem_cumplir", c) == 0 and Misiones.lleva(&"cinco", c) == 3, "a la semana la semanal empieza de cero y la campaña sigue")
	Misiones.contar(c, &"metros", 1200)
	Misiones.contar(c, &"metros", 800)
	revisar(Misiones.lleva(&"dos_mil", c) == 1200, "el tiro más largo es una marca, no una suma")
	# Tienda y panel
	revisar(Campana.DINERO_DE_PRUEBA == 999999 and Campana.cargar().presupuesto >= 999999, "la partida abre con 999 999 para probar")
	c.presupuesto = 99999
	revisar(c.comprar(&"rifle_308") and c.deposito.todo().any(func(o: Objeto) -> bool: return o.id == &"rifle_308" and o.balas == 10), "un arma comprada trae su cargador lleno")
	await process_frame


func _leer(cual: String) -> Campana:
	return Campana.de_texto(FileAccess.get_file_as_string("res://pruebas/partidas/%s.txt" % cual))


func _cuenta(c: Campana) -> int:
	var n := 0
	for s in c.inventario.sitios() + [c.deposito]:
		for o in s.todo():
			n += o.cantidad + o.balas
	return n


## Mochila en una lista, caja fuerte, llavero, partidas viejas y Equipar rápido.
func equipar() -> void:
	# Partidas de la 0.11.0
	var vieja := _leer("0.11.0")
	revisar(vieja.presupuesto == 4321 and vieja.kits.size() == 1 and Inventario.en_ranura(vieja.inventario.capa) == &"ghillie_arido" and vieja.inventario.cuantos(&"notas") == 2, "una partida de la 0.11.0 abre con todo en su sitio")
	revisar(vieja.inventario.fuerte.objetos.is_empty() and vieja.inventario.chaleco.ancho == 5 and vieja.inventario.mochila.alto == 8 and vieja.falta(vieja.kits[0]).is_empty(), "y su paquete sigue completo")
	vieja = _leer("0.11.0_sin_chaleco")
	revisar(vieja.inventario.chaleco.ancho == 0 and vieja.inventario.mochila.ancho == 0, "sin chaleco ni mochila no hay celdas")
	var vendas := 0
	var pilas := 0
	for o in vieja.inventario.todo() + vieja.deposito.todo():
		vendas += o.cantidad if o.id == &"venda" else 0
		pilas += o.cantidad if o.id == &"pila_aa" else 0
	var antes := Campana.new()
	for o in antes.deposito.todo():
		vendas -= o.cantidad if o.id == &"venda" else 0
		pilas -= o.cantidad if o.id == &"pila_aa" else 0
	revisar(vendas == 2 and pilas == 3, "y lo que había en ellas no se perdió (%d y %d)" % [vendas, pilas])
	# En el valle
	await _salida_con(&"reconocer")
	var inv := juego.inventario
	var p := juego.pantalla_mochila
	juego._al_tocar(&"mochila")
	await process_frame
	revisar(p.visible and p.parte_a_la_vista() == &"puesto", "la mochila abre arriba, en lo puesto (%s, %s, %s)" % [p.visible, p.parte_a_la_vista(), p._caja_lista])
	var malas: Array[String] = []
	for s: Array in PantallaMochila.SECCIONES:
		p._tocar(StringName("riel_" + s[0]))
		await esperar(0.35)
		if p._viaje.is_empty() and p.parte_a_la_vista() == s[0] and (absf(p.corrido[&"equipo"] - p._puntos[s[0]]) < 1.0 or p.corrido[&"equipo"] >= p._alto_lista - p._caja_lista.size.y - 1.0):
			continue
		malas.append(String(s[0]))
	revisar(malas.is_empty(), "cada icono del riel lleva a su parte %s" % [malas])
	p.corrido[&"equipo"] = 0.0
	p._parte = &""
	p._ubicar()
	var medio := p._caja_lista.get_center()
	en_mochila(p, "baja", medio)
	for k in 5:
		en_mochila(p, "arrastra", medio - Vector2(0, 80 * (k + 1)), Vector2(0, -80))
		await process_frame
	en_mochila(p, "sube", medio - Vector2(0, 400))
	revisar(p.corrido[&"equipo"] > 250.0 and p.elegido == null, "un tirón mueve la lista, no las cosas (%d px)" % p.corrido[&"equipo"])
	revisar(p.parte_a_la_vista() != &"puesto", "y el riel marca la parte que se ve: %s" % p.parte_a_la_vista())
	# Quitarse la mochila con cosas adentro
	var habia := _cuenta(Principal.campana)
	p.elegido = inv.espaldar.objetos[0]
	p.hacer(&"soltar")
	var fuera := inv.fuera
	revisar(inv.espaldar.objetos.is_empty() and fuera != null and p.ventana == fuera.dentro and not fuera.dentro.todo().is_empty(), "con la mochila llena se deja en el suelo con todo, y se ve lo que tiene: «%s»" % p._aviso)
	revisar(juego.suelta.ya() and _cuenta(Principal.campana) == habia and inv.mochila.alto == 8, "y al ponértela vuelve igual")
	p.elegido = inv.torso.objetos[0]
	p.hacer(&"guardar")
	revisar(not inv.torso.objetos.is_empty() and ("Libera o mueve" in p._aviso or Inventario.NO_CABE in p._aviso) and inv.propios().all(ver_todo) and _cuenta(Principal.campana) == habia, "ni el chaleco: «%s»" % p._aviso)
	var chica := Objeto.nuevo(&"mochila_ligera")
	inv.colgada.objetos.clear()
	inv.soltar(chica, juego.jugador.global_position)
	habia = _cuenta(Principal.campana)
	p.ponerse(chica)
	revisar(Inventario.en_ranura(inv.espaldar) == &"mochila_ligera" or "Libera o mueve" in p._aviso, "a una mochila más chica: cabe todo o avisa («%s»)" % p._aviso)
	revisar(inv.propios().all(ver_todo), "y nada queda fuera de su celda")
	# Vacía, sí
	for o: Objeto in inv.mochila.objetos.duplicate():
		inv.mochila.quitar(o)
	p.elegido = inv.espaldar.objetos[0]
	p.hacer(&"soltar")
	revisar(inv.espaldar.objetos.is_empty() and inv.mochila.ancho == 0 and inv.fuera != null, "vacía se suelta y sus celdas desaparecen")
	p._ubicar()
	revisar(not p._casillas.any(func(k: Array) -> bool: return k[0] == inv.mochila), "la lista solo muestra la silueta")
	# Cargadores: sin chaleco van a los bolsillos, y de la mochila se recarga más lento
	p.cerrar()
	paused = false
	# Caja fuerte: lo encontrado se pierde al abandonar, menos eso
	await _salida_con(&"reconocer")
	inv = juego.inventario
	var halladas: Array[Objeto] = []
	for id: StringName in [&"notas", &"bateria_chica", &"analgesico"]:
		var o := Objeto.nuevo(id)
		o.hallado = true
		halladas.append(o)
	inv.fuerte.guardar(halladas[0])
	inv.guardar(halladas[1])
	inv.guardar(halladas[2])
	var mias := inv.cuantos(&"venda") + inv.cuantos(&"cargador")
	juego.volver_a_base(false)
	await _otra_escena()
	inv = Principal.campana.inventario
	revisar(inv.cuantos(&"notas") == 1 and inv.cuantos(&"bateria_chica") == 0 and inv.cuantos(&"analgesico") == 0 and Principal.campana.informe.perdido == 2, "al abandonar se pierde lo recogido, menos la caja fuerte")
	revisar(inv.cuantos(&"venda") + inv.cuantos(&"cargador") == mias and inv.fuerte.objetos[0].hallado == false, "lo tuyo no se toca")
	var c := Principal.campana
	revisar(Campana.de_texto(c.a_texto()).inventario.fuerte.objetos.size() == 1, "la caja fuerte se guarda con la partida")
	# Morir y reintentar
	c.informe = {}
	c.operacion = &"reconocer"
	juego.base.modal = &""
	juego.base.ir(&"personaje")
	juego.desplegar()
	await _otra_escena()
	var llave := Objeto.nuevo(&"llave_taller")
	llave.hallado = true
	juego.inventario.guardar(llave)
	var suelta := Objeto.nuevo(&"notas", 1)
	suelta.hallado = true
	juego.inventario.mochila.guardar(suelta)
	juego.reintentar()
	await _otra_escena()
	revisar(juego.inventario.cuantos(&"llave_taller") == 1 and juego.inventario.cuantos(&"notas") == 1, "al reintentar quedan la llave y la caja fuerte, y lo demás como saliste")
	# Equipar rápido
	Principal.campana = Campana.new()
	Principal.campana.operacion = &"reconocer"
	Principal.en_base = true
	await _abrir_escena()
	var b := juego.base
	c = Principal.campana
	inv = c.inventario
	b.ir(&"entrada")
	await _pulsar(&"ir_personaje")
	revisar(b.sub == &"rapido", "PERSONAJE abre en Equipar rápido")
	malas.clear()
	for tam: Vector2 in [Vector2(1920, 1080), Vector2(2400, 1080), Vector2(1920, 1440)]:
		b.size = tam
		for r: Array in EquipoRapido.RANURAS:
			b.ranura_abierta = r[0]
			b._abierto = 1.0
			for e: StringName in [&"deposito", &"tienda"]:
				b.estante = e
				await process_frame
				await process_frame
				# Las casillas de la izquierda siguen a la vista y no chocan con el panel
				if _encimados() != "":
					malas.append("%s %s: %s" % [r[0], tam, _encimados()])
	b.size = juego.hud.size
	b.ranura_abierta = &""
	b._abierto = 0.0
	b.estante = &"deposito"
	revisar(malas.is_empty(), "catorce ranuras en tres pantallas, sin botones encimados %s" % [malas.slice(0, 3)])
	await _pulsar(&"ranura_casco")
	await esperar(0.1)
	var a_medias := b._abierto
	await esperar(0.2)
	revisar(a_medias > 0.1 and a_medias < 1.0 and b._abierto == 1.0, "tocar el casco desliza el panel")
	await _pulsar(&"ranura_mascara")
	await esperar(0.25)
	revisar(b.ranura_abierta == &"mascara" and b._abierto == 1.0 and b._luz == 1.0, "otra ranura cambia el contenido sin cerrarlo")
	await _pulsar(&"saltar_casco")
	await esperar(0.25)
	revisar(b.ranura_abierta == &"casco", "y el riel de iconos también")
	var gorra := b.tengo(&"casco").map(func(o: Objeto) -> StringName: return o.id).find(&"gorra")
	await _pulsar(StringName("tengo_%d" % gorra))
	revisar(Inventario.en_ranura(inv.cabeza) == &"gorra" and _hay(&"casco") == 1, "tocar la gorra la pone, y el casco va al depósito")
	await _pulsar(&"tengo_0")
	revisar(inv.cabeza.objetos.is_empty() and _hay(&"gorra") == 1, "tocar lo puesto lo quita")
	await _pulsar(&"conviene_casco_pesado")
	revisar(b.modal == &"ficha" and b.articulo == &"casco_pesado", "un recomendado que no tienes abre su ficha para pedirlo")
	c.presupuesto = 20000
	await _pulsar(&"pedir")
	await _pulsar(&"cerrar_modal")
	await _pulsar(&"conviene_casco_pesado")
	revisar(Inventario.en_ranura(inv.cabeza) == &"casco_pesado" and c.presupuesto < 20000, "pedido, y puesto con otro toque")
	await _pulsar(&"estante_tienda")
	revisar(b._botones.has(&"venta_casco_ligero") and not b._botones.has(&"venta_carabina"), "la Tienda muestra solo lo de esa ranura")
	await _pulsar(&"estante_deposito")
	await _pulsar(&"favorito_casco")
	revisar(&"casco" in c.favoritos and b.tengo(&"casco")[1].id == &"casco", "un favorito sube en la lista")
	await _pulsar(&"saltar_primaria")
	await esperar(0.25)
	c.vitrina.append(inv.arnes.objetos[0].id)          # sin estrella, al quitarlo deja de salir en la lista
	await _pulsar(&"tengo_0")
	revisar(inv.arnes.objetos.is_empty(), "un toque quita también el rifle")
	await _pulsar(&"tengo_0")
	revisar(not inv.arnes.objetos.is_empty(), "y otro lo vuelve a poner")
	await _pulsar(&"saltar_armadura")
	await esperar(0.25)
	inv.frente.objetos[0].estado = 20.0
	var buena := b.tengo(&"armadura").filter(func(o: Objeto) -> bool: return o.id == &"placa_ceramica" and o.estado == 100.0 and c.deposito.objetos.has(o))
	b.equipar(buena[0])
	revisar(inv.frente.objetos[0].estado == 100.0 and inv.espalda.objetos[0].estado == 100.0, "la placa nueva reemplaza a la gastada")
	await _pulsar(&"saltar_pecho")
	await esperar(0.25)
	habia = _cuenta(c)
	await _pulsar(&"tengo_0")
	revisar(inv.torso.objetos.is_empty() and inv.chaleco.ancho == 0 and _cuenta(c) == habia and inv.propios().all(ver_todo), "quitar el chaleco pasa lo suyo a otro lado, sin perder nada")
	await _pulsar(&"tengo_0")
	revisar(inv.chaleco.ancho == 5, "y al ponerlo vuelven sus celdas")
	juego.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await esperar(0.3)
	revisar(b.ranura_abierta == &"" and b.seccion == &"personaje", "Atrás cierra el panel y no la pantalla")
	# Lo recomendado depende del mapa
	revisar(b.conviene(&"ghillie") == [&"ghillie_arido"], "en Afganistán conviene el ghillie árido")
	c.operacion = &"selva_rio"
	revisar(b.conviene(&"ghillie") == [&"ghillie_selva"] and &"pila_aa" in b.conviene(&"mochila"), "en el Amazonas, el de selva y pilas de más")
	c.operacion = &"reconocer"
	c.comprar(&"ghillie_arido")
	inv.oidos.objetos.clear()
	c.comprar(&"auricular")
	await _pulsar(&"rapido_conviene")
	revisar(b.modal == &"faltas" and Inventario.en_ranura(inv.capa) == &"", "si falta algo, lo enseña antes")
	await _pulsar(&"faltas_sin")
	revisar(Inventario.en_ranura(inv.capa) == &"ghillie_arido" and Inventario.en_ranura(inv.oidos) == &"auricular", "lo recomendado se pone de un toque: «%s»" % b._aviso)
	# Lo anterior: se recuerda al salir y vuelve solo
	await _pulsar(&"rapido_anterior")
	revisar("no hay" in b._aviso, "sin salidas no hay configuración anterior")
	await _pulsar(&"auto_equipar")
	revisar(c.auto_equipar, "la casilla se marca")
	juego.vida.salud = 100.0
	juego.vida.descanso = 100.0
	c.canon = 90.0
	if inv.kilos() > 35.0:
		for o: Objeto in inv.mochila.objetos.duplicate():
			if inv.kilos() > 34.0 and o.id != &"agua":
				b.al_deposito(o)
	print("        avisos: ", b._alertas())
	await _pulsar(&"siguiente")
	if b != null and is_instance_valid(b) and b.modal == &"salida":
		revisar(not b._alertas().is_empty(), "Siguiente avisa antes de salir si algo falta")
		juego.desplegar()
	await _otra_escena()
	revisar(not Principal.en_base and not Principal.campana.anterior.is_empty(), "Siguiente lleva directo a la inserción")
	inv = juego.inventario
	inv.capa.objetos.clear()
	Principal.campana.deposito.guardar(Objeto.nuevo(&"ghillie_arido"))
	juego.volver_a_base(true)
	await _otra_escena()
	revisar(Inventario.en_ranura(Principal.campana.inventario.capa) == &"ghillie_arido", "al volver se equipa solo como la vez anterior")
	revisar(Campana.de_texto(Principal.campana.a_texto()).auto_equipar, "y la casilla queda guardada")


## Lo de la 0.13.0: visores, láser, térmica, modos de disparo, cargadores grandes, equipo roto, ropa y partidas viejas.
func trece() -> void:
	# Una partida de la 0.12.0
	var texto := FileAccess.get_file_as_string("res://pruebas/partidas/0.12.0.txt")
	var vieja := _leer("0.12.0")
	revisar(vieja.presupuesto == 777, "una partida de la 0.12.0 abre")
	var pide := {&"agua": 4, &"racion": 5, &"botiquin": 4, &"manta": 2, &"granada": 2, &"caja_perforante": 20, &"rifle_50": 1, &"carabina": 1, &"boonie": 1, &"linterna": 1, &"cargador": 4, &"cargador_carabina": 2, &"cargador_50": 1}
	var falta: Array[String] = []
	for id: StringName in pide:
		var hay := vieja.inventario.cuantos(id)
		for o in vieja.deposito.todo():
			hay += o.cantidad if o.id == id else 0
		if hay < pide[id]:
			falta.append("%s %d/%d" % [id, hay, pide[id]])
	revisar(falta.is_empty() and texto.length() > 1000, "y no pierde nada %s" % [falta])
	revisar(roundi(vieja.canon) == 41 and roundi(vieja.cerrojo) == 52 and roundi(vieja.supresor) == 63, "la suciedad del rifle pasa a su arma: %d, %d, %d" % [vieja.canon, vieja.cerrojo, vieja.supresor])
	revisar(vieja.vestuario.es_mia(&"impermeable") and vieja.vestuario.puesto[&"torso"] == &"impermeable", "y la ropa de antes sigue siendo tuya")
	var de_regalo := [&"clip_termico", &"clip_verde", &"clip_blanco", &"visor_mano", &"laser_rojo", &"laser_ir"].filter(func(id: StringName) -> bool: return vieja.deposito.todo().any(func(o: Objeto) -> bool: return o.id == id))
	revisar(de_regalo.size() == 6, "recibe los visores y láseres nuevos")
	var otra := Campana.de_texto(vieja.a_texto())
	revisar(otra.a_texto() == vieja.a_texto(), "y se vuelve a guardar igual")
	# Elegir personaje
	var c := Campana.new()
	var malos: Array[String] = []
	for rol: StringName in [&"observador", &"operador_radio", &"medico_campo", &"francotirador"]:
		c.elegir_personaje(rol)
		if c.personaje != rol or rol in c.escuadra or c.escuadra.size() != 3:
			malos.append("%s %s" % [rol, c.escuadra])
	revisar(malos.is_empty(), "juegas con cualquiera de los cuatro y los otros tres van contigo %s" % [malos])
	# Modos y cargadores
	var barrett := Objeto.nuevo(&"rifle_50_auto")
	revisar(Armeria.modos(&"rifle_50_auto") == "Semi y automática" and Armeria.modos(&"rifle") == "De cerrojo", "la .50 tiene selector y la de cerrojo no")
	var chicos: Array[String] = []
	for id: StringName in Armeria.CARGADORES:
		var d: Dictionary = Armeria.CARGADORES[id]
		if d.has("de") and (d.caben <= Armeria.CARGADORES[d.de].caben or d.kilos <= Armeria.CARGADORES[d.de].kilos):
			chicos.append(String(id))
	revisar(chicos.is_empty() and barrett != null, "los cargadores grandes llevan más balas y pesan más %s" % [chicos])
	# En el valle
	await _salida_con(&"reconocer")
	var inv := juego.inventario
	var j := juego.jugador
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	_al(inv.clip, &"clip_termico")
	inv.nocturnas.objetos.clear()
	juego._al_tocar(&"gafas")
	revisar(not juego.nocturna, "el visor de mira no sirve a ojo")
	juego._al_tocar(&"mira")
	await esperar(0.4)
	juego._al_tocar(&"gafas")
	await esperar(0.9)
	revisar(juego.nocturna and juego.termica() and juego._tibios.size() > 20, "la térmica se enciende en la mira y marca %d piezas tibias" % juego._tibios.size())
	_al(inv.clip, &"clip_verde")
	await esperar(0.2)
	revisar(juego.nocturna and not juego.termica() and juego._tibios.is_empty(), "con el de fósforo verde ya no marca calor")
	juego._al_tocar(&"salir")
	await esperar(0.5)
	revisar(j.vista != Jugador.Vista.MIRA and not juego.nocturna, "al dejar la mira se apaga")
	_al(inv.nocturnas, &"visor_mano")
	inv.cabeza.objetos.clear()
	juego._al_tocar(&"gafas")
	await esperar(0.2)
	revisar(juego.nocturna, "el visor de mano sirve sin casco")
	juego._al_tocar(&"gafas")
	_al(inv.laser, &"laser_rojo")
	revisar(not inv.laser.objetos.is_empty(), "el láser entra en su riel")
	# La .50 con selector
	inv.arnes.objetos.clear()
	inv.arnes.guardar(barrett)
	var mag := Objeto.nuevo(&"tambor_50")
	mag.llenar_de(&"c50")
	inv.mochila.objetos.clear()
	inv.mochila.guardar(mag)
	inv.cambiar_cargador(mag, &"rifle")
	juego.vestir()
	revisar(inv.puesto.balas == 25, "el tambor deja 25 balas en la .50: %d" % inv.puesto.balas)
	revisar(not inv.puesto.auto, "sale en semi")
	juego._al_tocar(&"selector")
	revisar(inv.puesto.auto, "y el selector la pasa a automática")
	# Lo roto desaparece
	_al(inv.cabeza, &"casco")
	_al(inv.torso, &"chaleco")
	inv.ajustar_chaleco()
	inv.chaleco.guardar(Objeto.nuevo(&"venda", 2))
	var vendas := inv.cuantos(&"venda")
	inv.cabeza.objetos[0].estado = 0.0
	juego._perder_lo_roto()
	revisar(inv.cabeza.objetos.is_empty() and inv.cuantos(&"casco") == 0, "el casco roto desaparece")
	var antes := inv.todo().size()
	inv.torso.objetos[0].estado = 0.0
	juego._perder_lo_roto()
	var suelo := 0
	for b in inv.bultos:
		if b.mueble == &"" and b.lugar.distance_to(j.global_position) < 4.0:
			for o in b.dentro.todo():
				suelo += o.cantidad if o.id == &"venda" else 0
	revisar(inv.torso.objetos.is_empty() and inv.chaleco.ancho == 0 and inv.cuantos(&"venda") + suelo == vendas and antes > 3, "el chaleco roto también, y sus vendas quedan (%d + %d de %d)" % [inv.cuantos(&"venda"), suelo, vendas])
	var golpes := 0
	_al(inv.torso, &"chaleco")
	inv.ajustar_chaleco()
	while not inv.torso.objetos.is_empty() and golpes < 60:
		inv.parar_golpe(30.0, 1.0)
		juego._perder_lo_roto()
		golpes += 1
	revisar(golpes > 2 and golpes < 60, "a tiros, el chaleco se rompe en %d" % golpes)
	# La niebla no crece entre salidas
	var nieblas: Array[float] = []
	for op: StringName in [&"reconocer", &"selva_rio", &"reconocer", &"reconocer"]:
		await _salida_con(op)
		nieblas.append(((juego.get_node("Ambiente") as WorldEnvironment).environment).fog_density)
	Principal.campana = Campana.new()
	Principal.en_base = true
	await _abrir_escena()
	var de_base := ((juego.get_node("Ambiente") as WorldEnvironment).environment).fog_density
	revisar(nieblas[2] == nieblas[3] and nieblas.max() < 0.01 and de_base < 0.002, "la niebla no se acumula al salir y volver: %s, base %.5f" % [nieblas, de_base])
	# Las grabaciones, si están (no van en el repositorio)
	if ResourceLoader.exists(Principal.TUYOS % "arroyo"):
		await _salida_con(&"selva_rio")
		var agua: Vector3 = juego.mundo.fuentes[juego.mundo.fuentes.size() / 2]
		juego.jugador.position = Vector3(agua.x + agua.y, juego.mundo.altura(agua.x + agua.y, agua.z) + 0.2, agua.z)
		await esperar(2.5)
		var cerca := juego._arroyo.volume_db
		juego.jugador.position.x += 40.0
		await esperar(2.0)
		var a_40 := juego._arroyo.volume_db
		juego.jugador.position.x += 120.0
		await esperar(2.0)
		revisar(cerca > -16.0 and a_40 < cerca - 10.0 and juego._arroyo.volume_db < -55.0 and juego._arroyo.playing, "el arroyo se apaga al alejarse: %.0f, %.0f y %.0f dB" % [cerca, a_40, juego._arroyo.volume_db])
		revisar(juego._bosque.playing and juego._bosque.volume_db > -20.0, "y el bosque suena en la selva a %.0f dB" % juego._bosque.volume_db)
	for voz: StringName in [&"cerrojo", &"recarga", &"recarga_fusil", &"recarga_escopeta", &"bomba", &"vacio", &"tiro_308"]:
		juego.sonar(voz)
	Principal.campana = Campana.new()
	Principal.en_base = true
	await _abrir_escena()
	# Armería y ropa
	var b2 := juego.base
	c = Principal.campana
	b2.ir(&"personaje", &"rapido")
	await _pulsar(&"ranura_primaria")
	revisar(b2.seccion == &"armero", "tocar el arma abre su armería")
	await _pulsar(&"pieza_cargador")
	c.presupuesto = 5000
	await _pulsar(&"opcion_tambor_338")
	await _pulsar(&"comprar_opcion")
	revisar(c.inventario.puesto.montado == &"tambor_338" and c.presupuesto == 5000 - Objeto.CATALOGO[&"tambor_338"].precio, "comprar el tambor lo deja montado: %s, %d" % [c.inventario.puesto.montado, c.presupuesto])
	b2.ir(&"suministros", &"ropa")
	await _pulsar(&"ocasion_frio")
	var para := b2._botones.keys().filter(func(id: StringName) -> bool: return String(id).begins_with("prenda_"))
	revisar(para.size() >= 3 and _encimados() == "", "la tienda junta %d prendas para el frío %s" % [para.size(), _encimados()])


func _al(donde: Contenedor, id: StringName) -> void:
	donde.objetos.clear()
	var o := Objeto.nuevo(id)
	o.estado = 100.0
	donde.guardar(o)


## Las ocho señas mueven de verdad a la escuadra.
func senas() -> void:
	await _salida_con(&"despejar")
	var e := juego.escuadra
	var j := juego.jugador
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	for g in juego.patrullas.guardias:
		g.en_pie = false
	j.guinada = 0.0
	await esperar(3.0)
	juego._al_tocar(&"ordenes")
	juego.hud._ubicar_botones()
	var hay := Hud.SENAS.filter(func(s: Array) -> bool: return juego.hud._botones.has(s[0])).size()
	revisar(hay == 9, "SEÑAS abre la rueda de nueve: %d" % hay)
	var lejos := func() -> float:
		var s := 0.0
		for c in e.gente:
			s += Vector2(c.global_position.x - j.global_position.x, c.global_position.z - j.global_position.z).length() / e.gente.size()
		return s
	var delante := func() -> float:
		var s := 0.0
		for c in e.gente:
			s += (c.global_position - j.global_position).dot(Basis(Vector3.UP, e.cara) * Vector3(0, 0, -1)) / e.gente.size()
		return s
	juego._al_tocar(&"orden_avanzar")
	revisar(not juego.hud.ordenes and e.sena == &"orden_avanzar", "tocar una seña cierra la rueda")
	await esperar(14.0)
	revisar(delante.call() > 25.0, "AVANZAR: van %.0f m por delante" % delante.call())
	juego._al_tocar(&"orden_agrupar")
	await esperar(16.0)
	revisar(lejos.call() < 9.0, "AGRUPARSE: vuelven a %.1f m" % lejos.call())
	juego._al_tocar(&"orden_retirada")
	await esperar(14.0)
	revisar(delante.call() < -25.0, "RETIRADA: se van %.0f m atrás" % -delante.call())
	juego._al_tocar(&"orden_agrupar")
	await esperar(16.0)
	juego._al_tocar(&"orden_alto")
	var sitio := e.gente[0].global_position
	juego.hud.palanca = Vector2(0, -1)
	await esperar(4.0)
	juego.hud.palanca = Vector2.ZERO
	revisar(e.gente[0].global_position.distance_to(sitio) < 1.2, "ALTO: se quedan donde están")
	juego._al_tocar(&"orden_cubrirse")
	await esperar(8.0)
	revisar(e.gente.all(func(c: Companero) -> bool: return c.postura > 0), "CUBRIRSE: agachados o en el suelo %s, con %d rocas" % [e.gente.map(func(c: Companero) -> int: return c.postura), e.tapados.size()])
	juego._al_tocar(&"orden_agrupar")
	await esperar(8.0)
	juego._al_tocar(&"orden_sigilo")
	await esperar(3.0)
	revisar(e.sena == &"orden_sigilo" and not e.fuego_libre and e.gente.all(func(c: Companero) -> bool: return c.postura > 0) and e.puesto_de(&"observador").distance_to(j.global_position) < 5.0, "SIGILO: agachados y pegados a ti")
	juego._al_tocar(&"orden_agrupar")
	await esperar(3.0)
	j.guinada = 0.0
	juego._al_tocar(&"orden_flanquear")
	await esperar(20.0)
	var al_lado := 0.0
	for c in e.gente:
		if c.rol != &"observador":
			al_lado = maxf(al_lado, absf(c.global_position.x - j.global_position.x))
	revisar(al_lado > 35.0 and e.activo(&"observador").global_position.distance_to(j.global_position) < 10.0, "FLANQUEAR: abren %.0f m a un lado y el observador se queda" % al_lado)
	juego._al_tocar(&"orden_agrupar")
	await esperar(20.0)
	# Emboscada: callados hasta que entra uno
	var g := juego.patrullas.guardias[7]
	var yo := j.global_position
	juego._al_tocar(&"orden_emboscada")
	await esperar(2.0)
	revisar(e.gente.all(func(c: Companero) -> bool: return e.a_quien_tira(c) == null and c.postura > 0), "EMBOSCADA: agachados y sin disparar")
	for a in 24:
		var q := yo + Vector3(sin(a * TAU / 24.0), 0, cos(a * TAU / 24.0)) * 42.0
		q.y = juego.mundo.altura(q.x, q.z)
		if e.gente.any(func(c: Companero) -> bool: return c.hay_linea(q + Vector3(0, 1.1, 0))):
			g.global_position = q
			break
	g.en_pie = true
	g.visible = true
	await esperar(3.0)
	revisar(e._suelta > 0.0 or not g.en_pie, "y salta cuando alguien entra a %.0f m" % g.global_position.distance_to(yo))


## Lo de la 0.14.0: una sola cuenta de balas, la deriva sin saltos y el zoom digital de la térmica.
func catorce() -> void:
	await _salida_con(&"reconocer")
	var hud := juego.hud
	var inv := juego.inventario
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	# Balas: la misma cuenta para cada arma, en todos los sitios
	juego.cargador = 3
	juego.reserva = 8
	var b := hud.balas_de(&"rifle")
	revisar(b == Vector3i(3, inv.puesto.caben(), 8) and Hud.texto_cargador(b) == "3/5" and Hud.texto_reserva(b) == "RES. 8", "rifle: %s y %s" % [Hud.texto_cargador(b), Hud.texto_reserva(b)])
	for ranura: StringName in [&"rifle", &"pistola", &"larga"]:
		var o := inv.cargado(ranura)
		if o == null:
			continue
		juego.empunar(ranura)
		await esperar(0.8)
		revisar(hud.arma == ranura and hud.cargador == o.balas and hud.cargador_lleno == o.caben() and hud.reserva == inv.balas(ranura), "%s: la mano y la tarjeta leen lo mismo (%d/%d y %d)" % [ranura, hud.cargador, hud.cargador_lleno, hud.reserva])
	juego.empunar(&"rifle")
	await esperar(0.8)
	juego._al_tocar(&"mira")
	await esperar(0.4)
	juego.recarga = 0.0
	juego.disparar()
	revisar(hud.cargador == 2 and hud.reserva == 8, "un tiro baja el cargador y no la reserva (%d y %d)" % [hud.cargador, hud.reserva])
	# Deriva
	var rueda := en_boton(&"rueda_deriva")
	juego.deriva = 10.0
	dedo(0, rueda, true)
	arrastrar(0, rueda, Vector2(-120, 0))
	revisar(juego.deriva > 7.0, "un arrastre brusco no la lleva de 10 a 0 (quedó en %.2f)" % juego.deriva)
	var antes := juego.deriva
	var salto := 0.0
	for i in 60:
		arrastrar(0, rueda, Vector2(-14, 0))
		salto = maxf(salto, antes - juego.deriva)
		antes = juego.deriva
	dedo(0, rueda, false)
	await esperar(0.1)
	revisar(salto < 0.25 and absf(juego.deriva + 4.6) < 0.01, "baja de a poco y cruza el cero (paso mayor %.2f, quedó en %.1f)" % [salto, juego.deriva])
	revisar(hud.lado_de_deriva() == "I", "a la izquierda dice I")
	juego.deriva = 1.2
	await esperar(0.1)
	revisar(hud.lado_de_deriva() == "D", "a la derecha dice D")
	var elevacion := juego.torreta
	dedo(0, en_boton(&"deriva_cero"), true)
	dedo(0, en_boton(&"deriva_cero"), false)
	await esperar(0.1)
	revisar(juego.deriva == 0.0 and juego.torreta == elevacion and hud.lado_de_deriva() == "", "DERIVA A 0 la vuelve a cero y no toca la elevación")
	juego.deriva = 1.2
	await esperar(0.1)
	var choca := []
	for id: StringName in hud._botones:
		if id != &"deriva_cero" and (hud._botones[id] as Rect2).intersects(hud._botones[&"deriva_cero"]):
			choca.append(id)
	revisar(choca.is_empty(), "su botón no tapa a otro %s" % [choca])
	juego.deriva = 0.0
	# Térmica
	_al(inv.clip, &"clip_termico")
	juego.vida.pila_gafas = 100.0
	juego.energia.enchufado[&"gafas"] = false    # sin el cargador, para medir solo lo que gasta
	juego._al_tocar(&"gafas")
	await esperar(0.3)
	revisar(juego.termica() and is_equal_approx(juego.zoom_digital(), 1.0), "en el primer aumento la térmica no usa zoom digital")
	var gastos := []
	for i: int in [0, 1, 2, 4]:
		juego.jugador.aumento = i
		await esperar(0.1)
		var pila := juego.vida.pila_gafas
		await esperar(5.0)
		gastos.append(pila - juego.vida.pila_gafas)
	revisar(gastos[0] > 0.0 and gastos[1] > gastos[0] * 1.2 and gastos[2] > gastos[1] * 1.1 and gastos[3] > gastos[2] * 1.05 and gastos[3] < gastos[0] * 1.8, "a más zoom, más batería en 5 s: %s" % [gastos.map(func(g: float) -> String: return "%.3f %%" % g)])
	_al(inv.clip, &"clip_verde")
	await esperar(0.2)
	revisar(juego.zoom_digital() == 1.0, "el de fósforo no gasta más con el zoom")
	juego._al_tocar(&"salir")
	await esperar(0.3)


## La vista por la mira, las piezas del rifle, los precios y lo que se cae o se ensucia.
func quince() -> void:
	# Una partida de la 0.14.0 conserva lo que traían sus rifles
	var vieja := _leer("0.14.0")
	var suyo := vieja.inventario.puesto
	revisar(vieja.presupuesto == 4140 and suyo.mira == &"mira_525" and suyo.montura != &"" and suyo.bipode != &"" and suyo.boca == &"supresor" and roundi(suyo.supresor) == 37, "el rifle de una partida de la 0.14.0 sigue con mira, montura, bípode y supresor")
	var otros := vieja.deposito.todo().filter(func(o: Objeto) -> bool: return o.id in [&"rifle_308", &"rifle_50"])
	revisar(otros.size() == 2 and otros.all(func(o: Objeto) -> bool: return o.mira != &"" and o.bipode != &"" and o.boca == &""), "y los guardados, con mira y bípode")
	revisar(absf(suyo.kilos() - suyo.balas * 0.045 - 6.90) < 0.02, "y pesa lo mismo que antes: %.2f kg" % suyo.kilos())
	var texto := vieja.a_texto()
	revisar(Campana.de_texto(texto).a_texto() == texto, "y se vuelve a guardar igual")
	# La tienda
	var c := Campana.new()
	c.presupuesto = 30000
	for d: Array in [[&"rifle", 5500, 6985], [&"rifle_308", 500, 1000], [&"carabina", 1556, 2528], [&"fusil_viejo", 1049, 1289], [&"mira_525", 2750, 5200], [&"supresor", 1196, 1329], [&"gafas_blancas", 2799, 5449],
			[&"cargador", 108, 141], [&"grande_338", 181, 181], [&"cargador_308", 29, 40], [&"cargador_carabina", 10, 15], [&"caja_balas", 6.0, 7.25], [&"caja_carabina", 0.55, 0.66], [&"caja_308", 1.25, 1.50]]:
		if Campana.PRECIO[d[0]] < d[1] or Campana.PRECIO[d[0]] > d[2]:
			revisar(false, "%s cuesta %s, fuera de %s a %s" % [d[0], Campana.PRECIO[d[0]], d[1], d[2]])
	revisar(c.precio(&"caja_balas") == 132 or c.oferta() == &"caja_balas", "veinte balas .338 cuestan %d" % c.precio(&"caja_balas"))
	c.comprar(&"rifle")
	var nuevo: Objeto = c.deposito.todo().filter(func(o: Objeto) -> bool: return o.id == &"rifle")[0]
	revisar(nuevo.piezas().is_empty() and nuevo.balas == 5 and nuevo.kilos() < suyo.kilos() - 2.0, "un rifle comprado viene sin piezas y con su cargador (%.2f kg)" % nuevo.kilos())
	revisar(Armeria.se_oye(nuevo) > 1.4 and absf(Armeria.se_oye(suyo) - 1.0) < 0.01, "sin supresor se oye más lejos: %.2f y %.2f" % [Armeria.se_oye(nuevo), Armeria.se_oye(suyo)])
	revisar(not Armeria.admite(&"rifle_50", &"boca") and Armeria.admite(&"rifle_308", &"boca"), "el .50 no admite supresor")
	revisar(Operaciones.LISTA.keys().all(func(k: StringName) -> bool: return k in [&"practica", &"caceria", &"protector", &"territorio"] or (Operaciones.LISTA[k].pago >= 8000 and Operaciones.LISTA[k].pago <= 18000)) and Operaciones.LISTA[&"caceria"].pago == 50000 and Operaciones.LISTA[&"protector"].pago == 160000 and Operaciones.LISTA[&"territorio"].pago == 5000, "los encargos pagan de $8 000 a $18 000, los grandes, $50 000 y $160 000, y el territorio, $5 000 por puesto")
	# Armar un rifle en la armería
	c = Campana.new()
	c.presupuesto = 20000
	Principal.campana = c
	Principal.en_base = true
	await _abrir_escena()
	var b := juego.base
	c.deposito.guardar(Objeto.nuevo(&"rifle_308"))
	c.vitrina.append(&"rifle_308")
	await _pulsar(&"ir_armero")
	var pelado: Objeto = c.deposito.todo().filter(func(o: Objeto) -> bool: return o.id == &"rifle_308")[0]
	b.ver_arma(pelado)
	await _pulsar(&"pieza_mira")
	var tenia := c.presupuesto
	await _pulsar(&"opcion_mira_110")
	await _pulsar(&"comprar_opcion")
	revisar(pelado.mira == &"" and c.presupuesto == tenia - c.precio(&"mira_110") and _hay(&"mira_110") == 1, "sin montura, la mira comprada queda en el depósito")
	await _pulsar(&"cerrar_pieza")
	await _pulsar(&"pieza_montura")
	await _pulsar(&"opcion_montura_34")
	await _pulsar(&"comprar_opcion")
	await _pulsar(&"cerrar_pieza")
	await _pulsar(&"pieza_mira")
	await _pulsar(&"opcion_mira_110")
	revisar(pelado.montura == &"montura_34" and pelado.mira == &"mira_110" and _hay(&"mira_110") == 0, "con montura, se pone")
	await _pulsar(&"cerrar_pieza")
	await _pulsar(&"pieza_montura")
	await _pulsar(&"opcion_nada")
	revisar(pelado.montura != &"", "no deja quitar la montura con la mira puesta")
	await _pulsar(&"cerrar_pieza")
	await _pulsar(&"pieza_boca")
	await _pulsar(&"opcion_supresor")
	await _pulsar(&"comprar_opcion")
	pelado.supresor = 40.0
	await _pulsar(&"opcion_nada")
	var suelto: Objeto = b.tengo_suelto(&"supresor")
	revisar(pelado.boca == &"" and suelto != null and roundi(suelto.estado) == 60, "un supresor quitado recuerda su desgaste")
	await _pulsar(&"opcion_supresor")
	revisar(pelado.boca == &"supresor" and roundi(pelado.supresor) == 40, "y al ponerlo otra vez sigue igual")
	revisar(_encimados() == "", "nada se encima en la armería %s" % _encimados())
	# Sin mira no se abre la mira
	await _salida_con(&"despejar")
	var hud := juego.hud
	var inv := juego.inventario
	var v := juego.vista_mira
	var j := juego.jugador
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
	juego.poner_lluvia(Clima.Lluvia.NADA)
	juego.clima.fijo = true
	inv.puesto.mira = &""
	juego._al_tocar(&"mira")
	await esperar(0.2)
	revisar(j.vista == Jugador.Vista.VALLE, "un rifle sin mira no la abre")
	inv.puesto.mira = &"mira_525"
	# El lente deja ver alrededor, y acercarlo no mueve la puntería
	juego._al_tocar(&"mira")
	await esperar(1.0)
	var parte := hud.radio_mira() * 2.0 / hud.size.y
	revisar(v.visible and parte > 0.42 and parte < 0.50 and v._hay, "el lente ocupa el %d %% del alto" % roundi(parte * 100))
	var iba := [j.guinada, j.cabeceo, hud.centro_mira(), j.desvio, hud.pixeles_por_mil()]
	dedo(5, en_boton(&"aire"), true)
	await esperar(1.0)
	var cerca := hud.radio_mira() * 2.0 / hud.size.y
	revisar(cerca > 0.54 and cerca < 0.58, "aguantando el aire, el %d %%" % roundi(cerca * 100))
	revisar(iba == [j.guinada, j.cabeceo, hud.centro_mira(), j.desvio, hud.pixeles_por_mil()], "y el centro no se mueve ni un punto")
	dedo(5, en_boton(&"aire"), false)
	await esperar(1.0)
	revisar(v.ojo.length() < 0.15, "quieto, la sombra vuelve al centro (%.2f)" % v.ojo.length())
	for i in 10:
		j.guinada += 0.004
		await process_frame
	revisar(v.ojo.length() > 0.3, "al girar, se corre (%.2f)" % v.ojo.length())
	Ajustes.graficos = 0
	Ajustes.periferia = 0
	await esperar(0.2)
	var tomada := v._tomada
	j.guinada += 0.01
	await esperar(0.1)
	var quieta := v._tomada == tomada
	j.guinada += 0.4
	await esperar(0.1)
	revisar(quieta and v._tomada != tomada, "con la periferia ESTÁTICA usa una sola imagen, y toma otra si giras mucho")
	Ajustes.periferia = 1
	Ajustes.graficos = 2
	# Lente sucio
	juego.poner_lluvia(Clima.Lluvia.LIGERA)
	juego.clima.mezcla = 1.0
	await esperar(16.0)
	revisar(v.gotas > VistaMira.SUCIO and hud._botones.has(&"limpiar_lente"), "con lluvia el lente se moja (%.2f) y sale LIMPIAR LENTE" % v.gotas)
	var choca := []
	for id: StringName in hud._botones:
		for otro: StringName in hud._botones:
			if id < otro and (hud._botones[id] as Rect2).intersects(hud._botones[otro]):
				choca.append([id, otro])
	revisar(choca.is_empty(), "ningún botón de la mira tapa a otro %s" % [choca])
	juego._al_tocar(&"limpiar_lente")
	await esperar(0.5)
	var antes := juego.cargador
	juego.recarga = 0.0
	juego.disparar()
	revisar(juego.cargador == antes, "limpiando no se dispara")
	await esperar(1.3)
	revisar(v.sucio() < 0.1, "en un segundo y medio queda limpio (%.2f)" % v.sucio())
	juego.poner_lluvia(Clima.Lluvia.NADA)
	# Vainas
	juego.recarga = 0.0
	juego.disparar()
	var normal := juego.recarga
	await esperar(3.0)
	var suelo := juego.vainas.cerca(j.global_position, 6.0)
	juego._al_tocar(&"selector")
	juego.recarga = 0.0
	juego.disparar()
	revisar(juego.guarda_vaina and juego.recarga > normal * 1.4, "guardar la vaina tarda más: %.1f s contra %.1f" % [juego.recarga, normal])
	await esperar(3.0)
	revisar(suelo == 1 and juego.vainas.cerca(j.global_position, 6.0) == 1, "la primera cayó y la segunda no (%d y %d)" % [suelo, juego.vainas.cerca(j.global_position, 6.0)])
	# Recarga normal y de apuro
	juego._al_tocar(&"salir")
	await esperar(0.3)
	var mios := func() -> int: return inv.todo().filter(func(o: Objeto) -> bool: return o.es_cargador() and o.entra_en(&"rifle")).size()
	var habia: int = mios.call()
	juego.empezar_a_recargar()
	var largo := juego.recargando
	await esperar(largo + 0.3)
	revisar(mios.call() == habia and juego.cargadores_tirados().x == 0, "la recarga normal guarda el cargador")
	juego.cargador = 1
	for o in inv.todo():
		if o.entra_en(&"rifle"):
			o.llenar_de(&"match")
	Ruedas.recargar(juego, &"apuro")
	var corta := juego.recargando
	await esperar(corta + 0.3)
	revisar(corta < largo * 0.62 and juego.cargador == 5, "de apuro tarda %.1f s en vez de %.1f" % [corta, largo])
	revisar(mios.call() == habia - 1 and juego.cargadores_tirados() == Vector2i(1, 125), "y el cargador queda en el suelo: %s" % juego.cargadores_tirados())
	await esperar(0.2)
	juego._al_tocar(&"registrar")
	revisar(mios.call() == habia and juego.cargadores_tirados().x == 0, "un toque lo recoge")
	# Arena
	juego.clima.poner(Clima.Cielo.ARENA)
	juego.clima.mezcla = 1.0
	juego.polvo_cerrojo = 0.48
	await esperar(4.0)
	revisar(juego.cerrojo_sucio() and hud._botones.has(&"limpiar_cerrojo"), "la arena ensucia el cerrojo (%.2f)" % juego.polvo_cerrojo)
	juego._al_tocar(&"limpiar_cerrojo")
	await esperar(2.8)
	revisar(juego.polvo_cerrojo < 0.1, "y se limpia ahí mismo")


## Pasto, árboles lejanos y rocas: qué cambia con cada calidad, y que el viento siga siendo solo adorno.
func paisaje() -> void:
	await _salida_con(&"despejar")
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	var m := juego.mundo
	var antes := Ajustes.graficos
	var pasto := m._material_cesped
	for q in 4:
		Ajustes.graficos = q
		juego.aplicar_ajustes()
		await esperar(0.3)
		var c: Dictionary = Ajustes.PAISAJE[q]
		revisar(m.cesped.visible == (q > 0) and pasto.get_shader_parameter("nivel") == c.viento and (q == 0 or is_equal_approx(m.cesped.radio, c.cesped)), "%s: pasto a %d m, viento %d" % [Ajustes.GRAFICOS[q][0], c.cesped, c.viento])
	revisar(Ajustes.PAISAJE[0].arbol < Ajustes.PAISAJE[1].arbol and Ajustes.PAISAJE[1].arbol < Ajustes.PAISAJE[2].arbol, "cada calidad ve los árboles enteros más lejos que la anterior")
	# El pasto sale siempre en el mismo sitio y no se acumula al caminar
	Ajustes.graficos = 2
	juego.aplicar_ajustes()
	await esperar(3.0)
	var aqui := juego.jugador.global_position
	var clave: Vector2i = m.cesped._cuadros.keys().filter(func(k: Vector2i) -> bool: return m.cesped._hasta(k) < 1.0)[0]
	var primero: PackedFloat32Array = m.cesped._cuadros[clave].multimesh.buffer.duplicate()
	var cuantos := m.cesped._cuadros.size()
	revisar(m.cesped._faltan.is_empty() and cuantos > 90, "ya creció alrededor: %d cuadros" % cuantos)
	_poner_en(aqui + Vector3(0, 0, -600))
	await esperar(2.5)
	revisar(not m.cesped._cuadros.has(clave) and m.cesped._cuadros.size() < cuantos * 1.3, "al irte, esos cuadros se reciclan")
	_poner_en(aqui)
	await esperar(2.5)
	revisar(m.cesped._cuadros[clave].multimesh.buffer == primero, "y al volver está el mismo pasto")
	var adentro := 0
	for c in m.casas:
		adentro += 1 if m.crece_pasto(c.position.x, c.position.z, 1.0, 0.0) else 0
	revisar(adentro == 0, "dentro de las casas no crece")
	# Árboles: cada uno tiene su foto y con la mira se ven enteros
	var fotos := 0
	for f in m._fotos:
		fotos += f.multimesh.instance_count
	var enteros := 0
	for par: Array in m._dobles:
		enteros += (par[0] as MultiMeshInstance3D).multimesh.instance_count
	revisar(fotos == enteros and fotos > 3000, "los %d árboles y arbustos tienen su foto" % fotos)
	revisar(Tarjetas.plano().get_faces().size() == 12, "y de lejos son cuatro triángulos")
	juego._cambiar_vista(Jugador.Vista.MIRA)
	revisar(not m._fotos[0].visible and Planta.material(&"arbol").get_shader_parameter("hasta") == 0.0, "por la mira se ve el árbol entero, no la foto")
	juego._cambiar_vista(Jugador.Vista.VALLE)
	revisar(m._fotos[0].visible and Planta.material(&"arbol").get_shader_parameter("hasta") > 100.0, "y al bajarla vuelve la foto")
	# El viento mueve el pasto y nada más
	var llega: Array[Vector3] = []
	for cual: Clima.Cielo in [Clima.Cielo.NIEBLA, Clima.Cielo.TORMENTA]:
		juego.clima.poner(cual)
		juego.clima.mezcla = 1.0
		await esperar(0.1)
		var bala := Bala.new()
		juego.add_child(bala)
		bala.disparar(aqui + Vector3(0, 60, 0), Vector3(0, 0, -Balistica.VELOCIDAD))
		await esperar(0.5)
		llega.append(bala.global_position)
		bala.queue_free()
	revisar(llega[0].distance_to(llega[1]) < 0.001, "con brisa o tormenta la bala pasa por el mismo punto")
	Ajustes.graficos = antes
	juego.aplicar_ajustes()
	# Rocas del Amazonas
	await _salida_con(&"selva_rio")
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	m = juego.mundo
	var caras: Array = [1, 2, 3].map(func(k: int) -> int: return Selva.piedra(k).get_faces().size() / 3)
	revisar(caras.all(func(n: int) -> bool: return n >= 40 and n <= 80), "tres piedras de %s triángulos" % [caras])
	var grandes: Array = m.guaridas.filter(func(r: Vector3) -> bool: return r.z > 0.56)
	revisar(m.selva.rocas > 900 and grandes.size() > 120, "%d rocas, y %d sirven para cubrirse" % [m.selva.rocas, grandes.size()])
	var espacio := juego.jugador.get_world_3d().direct_space_state
	var firmes := 0
	var estorban := 0
	for r: Vector3 in grandes:
		var y := m.altura(r.x, r.y)
		var golpe := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(r.x, y + 6.0, r.y), Vector3(r.x, y - 1.0, r.y), 1))
		firmes += 1 if not golpe.is_empty() and golpe.position.y > y + 0.45 else 0
		for c: Array in Selva.CLAROS:
			estorban += 1 if Vector2(r.x, r.y).distance_to(c[0]) < (c[1] as float) else 0
		estorban += 1 if m._hay_casa(r.x, r.y, 0.0) else 0
	revisar(firmes > grandes.size() * 0.95, "son sólidas y sobresalen: %d de %d" % [firmes, grandes.size()])
	revisar(estorban == 0, "ninguna tapa los claros ni las cabañas")
	revisar(m.crece_pasto(Selva.CLARO.x, Selva.CLARO.y, 0.0, 0.3) and not m.crece_pasto(Selva.rio(700.0), 700.0, 1.0, 0.0), "hay pasto en el claro y no en el río")


## Cabras, capibaras y aves: pastan, se asustan, huyen a donde toca y delatan.
func animales() -> void:
	await _salida_con(&"despejar")
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
	juego.set_physics_process(false)         # aquí el reloj lo lleva la prueba
	var f := juego.fauna
	var yo := juego.jugador.global_position
	for e: StringName in Bicho.ESPECIES:
		var n := Bicho.malla(e).get_faces().size() / 3
		revisar(n >= 150 and n <= 350, "%s: %d triángulos" % [e, n])
	var total := 0
	for m in f.manadas:
		total += m.bichos.size()
	revisar(total >= 6 and total <= 10, "%d animales a la vez en el valle" % total)
	# Tranquilas: alguna camina y ninguna se va lejos
	juego.vida.ruido = 0.0
	var manada: Dictionary = f.manadas[0]
	for b: Dictionary in manada.bichos:
		b.donde = f._suelo(yo + Vector3(60 + randf() * 6.0, 0, -70 + randf() * 6.0))
		b.estado = &"quieta"
		b.reloj = randf()
	var de: Vector3 = manada.bichos[0].donde
	var anduvo := false
	for i in 1200:
		f.avanzar(1.0 / 60.0)
		anduvo = anduvo or manada.bichos.any(func(b: Dictionary) -> bool: return b.estado == &"anda")
	revisar(anduvo and de.distance_to(manada.bichos[0].donde) < 45.0, "pastan y dan pasos sin irse")
	revisar(manada.bichos.all(func(b: Dictionary) -> bool: return absf((b.donde as Vector3).y - juego.mundo.altura(b.donde.x, b.donde.z)) < 0.01), "siempre sobre el suelo")
	# Un tiro: corren cuesta abajo y lejos
	var cota := 0.0
	var antes := 0.0
	for b: Dictionary in manada.bichos:
		b.donde = f._suelo(Vector3(330 + randf() * 5.0, 0, 520 + randf() * 5.0))
		cota += b.donde.y / 5.0
	var tiro: Vector3 = manada.bichos[0].donde + Vector3(30, 0, 0)
	antes = (manada.bichos[0].donde as Vector3).distance_to(tiro)
	f.ruido_fuerte(tiro, 200.0)
	revisar(manada.bichos.all(func(b: Dictionary) -> bool: return b.estado == &"huye"), "con un tiro huye toda la manada")
	for i in 420:
		f._mover(manada, 1.0 / 60.0)
	var baja := 0.0
	for b: Dictionary in manada.bichos:
		baja += b.donde.y / 5.0
	revisar(baja < cota - 1.0 and (manada.bichos[0].donde as Vector3).distance_to(tiro) > antes + 15.0, "cuesta abajo: de %.0f a %.0f m de cota" % [cota, baja])
	# Lejos se reciclan
	for b: Dictionary in manada.bichos:
		b.donde = f._suelo(yo + Vector3(0, 0, -400))
	f._pensar(manada, yo, 2.0)
	revisar((manada.bichos[0].donde as Vector3).distance_to(yo) < Fauna.RECICLA, "a más de 260 m aparecen en otro sitio, cerca de ti")
	# Las aves delatan tu tiro si están cerca; el de otro, no
	var g: Guardia = juego.patrullas.guardias.filter(func(x: Guardia) -> bool: return x.en_pie and x.a_bordo == null)[0]
	for caso: Array in [[true, 60.0, true], [false, 60.0, false], [true, 180.0, false]]:
		g._pasar(Guardia.Estado.PATRULLA)
		g.sospecha = 0.0
		f._posar(g.global_position + Vector3(40, 0, 0))
		f.ruido_fuerte(f._nido + Vector3(caso[1], 0, 0), 260.0, caso[0])
		revisar(not f._posadas and (g.estado != Guardia.Estado.PATRULLA) == caso[2], "tiro %s a %d m: vuelan y %s" % ["tuyo" if caso[0] else "ajeno", caso[1], "te delatan" if caso[2] else "nadie va a mirar"])
	for i in 28 * 60:
		f._volar(1.0 / 60.0)
	revisar(f._posadas, "y al rato se posan en otro sitio")
	f.poner_calor(true)
	revisar((manada.nodo as MultiMeshInstance3D).material_overlay != null, "la térmica los marca")
	f.poner_calor(false)
	juego.set_physics_process(true)
	# En la selva: capibaras al agua, guacamayos en la copa y ranas que se callan
	await _salida_con(&"selva_rio")
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
	juego.set_physics_process(false)
	f = juego.fauna
	total = 0
	for m in f.manadas:
		total += m.bichos.size()
	revisar(total >= 6 and total <= 10, "%d animales a la vez en la selva" % total)
	manada = f.manadas[0]
	for b: Dictionary in manada.bichos:
		b.donde = f._suelo(Vector3(Selva.rio(700.0) + 22.0 + randf() * 3.0, 0, 700.0 + randf() * 4.0))
	f._espantar(manada, manada.bichos[0].donde + Vector3(20, 0, 0))
	for i in 480:
		f._mover(manada, 1.0 / 60.0)
	revisar(manada.bichos.all(func(b: Dictionary) -> bool: return absf(b.donde.x - Selva.rio(b.donde.z)) < Selva.ANCHO), "las capibaras se meten al río")
	f._posar(Vector3(38, 0, 700))
	revisar(f._nido.y > juego.mundo.altura(f._nido.x, f._nido.z) + 8.0, "los guacamayos se posan en la copa, a %d m" % roundi(f._nido.y - juego.mundo.altura(f._nido.x, f._nido.z)))
	var orilla := Vector3(Selva.rio(700.0) + 30.0, 0, 700.0)
	f._croan.position = Vector3(0, -900, 0)
	for i in 30:
		f._croar(orilla, 2.0, true)
	var canta := f._croan.volume_db
	revisar(canta > -10.0 and absf(f._croan.position.x - Selva.rio(f._croan.position.z)) < Selva.ANCHO + 1.0, "las ranas croan en la orilla")
	for i in 6:
		f._croar(f._croan.position + Vector3(5, 0, 0), 30.0, true)
	revisar(f._croan.volume_db < -50.0, "y se callan si llegas haciendo ruido")
	juego.set_physics_process(true)
