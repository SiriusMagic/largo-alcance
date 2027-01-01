class_name Treinta
extends RefCounted
## Pruebas de la 0.30.0: el hombre de la foto, en el valle y en la finca.

var t: Object           ## pruebas/probar.gd
var juego: Principal
var e: Identificar


func _init(de: Object) -> void:
	t = de


func _abrir(op: StringName, n := 7) -> void:
	Identificar.semilla = n
	await Diecinueve.new(t)._abrir(op, false, func(c: Campana) -> void:
		c.minutos = Operaciones.LISTA[op].hora
		c.dificultad = 1)
	juego = t.juego
	e = juego.encargo as Identificar
	juego.clima.fijo = true
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	Ajustes.primera = true
	await t.esperar(0.6)


func _apostarse() -> void:
	juego._al_tocar(&"agacharse")
	await t.esperar(1.0)
	juego.apuntar(true)
	await t.esperar(0.8)


## Lo hace salir ya, y espera a que se vea desde el puesto.
func _sacar(v: Vecino) -> void:
	if v.adentro():
		v._queda = 0.0
	for i in 60:
		await t.esperar(0.25)
		if v.afuera() and v.hace != Vecino.Hace.SALE and e.observador_ve_desde(juego.jugador.ojos(), v) and e.observador.ve(v.centro()):
			return


func _sostener(v: Vecino, segundos: float) -> void:
	for i in int(segundos * 60.0):
		juego.jugador.mirar_a(v.centro())
		await t.cuadros(1)


## Una bala que llega: el mismo camino que usa el tiro de verdad, desde el choque en adelante.
func _darle(v: Guardia, desvio := Vector3.ZERO) -> void:
	var bala := Bala.new()
	bala.origen = juego.jugador.ojos()
	bala.tipo = juego.inventario.cargado(&"rifle").tiros.back()
	bala.arma = &"rifle"
	var p := (v as Vecino).centro() + desvio if v is Vecino else v.global_position + Vector3.UP * 1.2
	if desvio == Vector3.ZERO:
		juego._al_chocar(bala, p, Vector3.BACK, v._cuerpo, "")
	else:
		juego._al_chocar(bala, p, Vector3.UP, juego.mundo._cuerpo, "")
	bala.free()


# --- El puesto ---------------------------------------------------------------------------------

func puesto_valle() -> void:
	await _puesto(&"buscado", 350.0, 610.0, 6)


func puesto_finca() -> void:
	await _puesto(&"finca", 400.0, 700.0, 5)


func _puesto(op: StringName, de: float, hasta: float, casas: int) -> void:
	await _abrir(op)
	var j := juego.jugador
	t.revisar(e != null and juego.escuadra == null and juego.insercion == null and not juego.en_escena(), "empieza ya en el puesto, sin helicóptero ni escuadra")
	t.revisar(e.ruina != null and e.tronera.donde(j.global_position).x > 0.5 and absf(j.global_position.y - e.tronera.centro.y) < 0.15, "de pie detrás del boquete")
	t.revisar(e.puertas.size() >= casas, "se ven %d casas desde ahí" % e.puertas.size())
	var nombres := {}
	for k in e.puertas:
		nombres[k.nombre] = true
	t.revisar(nombres.size() == e.puertas.size() or nombres.size() >= 6, "cada una con su nombre: %s" % ", ".join(nombres.keys()))
	# El letrero de arriba cabe entre los botones redondos, sea cual sea
	var h := juego.hud
	var libre := 9999.0
	for id: StringName in h._botones:
		var caja: Rect2 = h._botones[id]
		if caja.position.y < h.size.y * 0.276 + 21 and caja.end.y > h.size.y * 0.276 - 21:
			libre = minf(libre, minf(absf(caja.position.x - h.size.x * 0.5), absf(caja.end.x - h.size.x * 0.5)))
	var largo := 0.0
	for texto: String in [e.guia(), "¡Se va! Alcánzalo antes de que salga", "Confirmado: está frente a la casa de la izquierda", "Confirmado. Está adentro: espera a que salga"]:
		largo = maxf(largo, h._ancho(texto, 25) + 40.0)
	t.revisar(largo * 0.5 < libre, "el letrero de arriba cabe: %d de %d px" % [largo * 0.5, libre])
	await _apostarse()
	t.revisar(juego.cobijo.apoyado and juego.cobijo.tronera == e.tronera, "agachado, el bípode queda en la repisa")
	var lejos := []
	var tapadas := 0
	for k in e.puertas:
		for q: Vector2 in [k.p + k.sale * Vecino.AFUERA] + (k.plazas as Array):
			var p := Vector3(q.x, juego.mundo.altura(q.x, q.y) + 1.2, q.y)
			lejos.append(p.distance_to(j.ojos()))
			if not juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(j.ojos(), p, 1)).is_empty():
				tapadas += 1
	t.revisar(tapadas <= lejos.size() / 12, "desde la mira se ven los sitios donde se paran (%d de %d tapados)" % [tapadas, lejos.size()])
	t.revisar(lejos.min() >= de and lejos.max() <= hasta, "entre %d y %d m" % [lejos.min(), lejos.max()])
	var salida := Operaciones.recogida(op)
	var llano := juego.buscar_claro(Vector3(salida.x, 0, salida.y))
	t.revisar(Vector2(j.global_position.x, j.global_position.z).distance_to(salida) < 110.0 and llano != Vector3.INF, "la recogida queda a %d m" % Vector2(j.global_position.x, j.global_position.z).distance_to(salida))
	# Quiénes hay
	var de_cada := {}
	for v in e.vecinos:
		de_cada[v.papel] = de_cada.get(v.papel, 0) + 1
	t.revisar(de_cada[&"buscado"] == 1 and de_cada[&"parecido"] in [2, 3] and de_cada[&"civil"] >= 4, "un buscado, %d parecidos y %d civiles" % [de_cada[&"parecido"], de_cada[&"civil"]])
	t.revisar(e.hombres() >= 8 and e.hombres() <= 14, "%d personas en total" % e.hombres())
	t.revisar(juego.patrullas.guardias.size() == (6 if op == &"finca" else 5) and juego.patrullas.guardias.all(func(g: Guardia) -> bool: return not g is Vecino), "y %d armados" % juego.patrullas.guardias.size())
	# La rutina: entra y sale, siempre 15 a 20 s
	var b := e.buscado
	var salidas := 0
	var antes := b.adentro()
	var lleva := 0.0
	var tiempos := []
	for i in 60 * 14:
		await t.esperar(0.1)
		lleva += 0.1
		if b.adentro() != antes:
			tiempos.append([antes, snappedf(lleva, 0.1)])
			antes = b.adentro()
			lleva = 0.0
			salidas += 0 if antes else 1
	t.revisar(salidas >= 2, "el buscado salió %d veces en minuto y medio: %s" % [salidas, tiempos])
	var bien := true
	for k: Array in tiempos.slice(1):
		bien = bien and (k[1] as float) >= 14.5 and (k[1] as float) <= (21.0 if k[0] else 46.0)
	t.revisar(bien, "adentro pasa de 15 a 20 s y afuera algo más, mientras camina a la puerta")
	t.revisar(b.global_position.y - juego.mundo.altura(b.global_position.x, b.global_position.z) < 0.3, "camina sobre el suelo")
	t.revisar(not juego.descubierto and not e.alarma, "nadie se alarmó solo")


# --- Reconocerlo -------------------------------------------------------------------------------

func buscado_valle() -> void:
	await _cumplirla(&"buscado")


func buscado_finca() -> void:
	await _cumplirla(&"finca")


func _cumplirla(op: StringName) -> void:
	await _abrir(op)
	await _apostarse()
	var otro: Vecino = e.vecinos.filter(func(v: Vecino) -> bool: return v.papel == &"parecido")[0]
	await _sacar(otro)
	await _sostener(otro, 1.5)
	t.revisar(not otro.juzgado, "con segundo y medio en la mira todavía no dice nada")
	await _sostener(otro, 1.4)
	t.revisar(otro.juzgado and not e.confirmado and juego.hud.voz_quien == "Observador" and juego.hud.voz_texto.begins_with("Negativo"), "a los 2 s: «%s»" % juego.hud.voz_texto)
	var civil: Vecino = e.vecinos.filter(func(v: Vecino) -> bool: return v.papel == &"civil")[0]
	for i in 80:
		await t.esperar(0.25)
		var ve := e.vecinos.filter(func(v: Vecino) -> bool: return v.papel == &"civil" and v.hace in [Vecino.Hace.ESPERA, Vecino.Hace.CAMINA] and v._tope - v.visto_desde > 4.0 and e.observador_ve_desde(juego.jugador.ojos(), v) and e.observador.ve(v.centro()))
		if not ve.is_empty():
			civil = ve[0]
			break
	await _sostener(civil, 2.8)
	t.revisar(civil.juzgado and juego.hud.voz_texto.contains("No tires"), "con un civil: «%s»" % juego.hud.voz_texto)
	var b := e.buscado
	await _sacar(b)
	await _sostener(b, 2.8)
	t.revisar(e.confirmado and juego.hud.voz_texto.begins_with("Confirmado"), "con él: «%s»" % juego.hud.voz_texto)
	await t.esperar(3.0)
	var d := e.observador._tubo.global_basis.z.angle_to(e.observador._tubo.global_position - b.centro())
	t.revisar(d < 0.05, "y el telescopio lo sigue (a %.1f°)" % rad_to_deg(d))
	t.revisar(juego.hay_observador(), "se puede pedir MARCAR")
	juego.marcar()
	await t.esperar(Principal.TARDA_OBSERVADOR + 0.3)
	t.revisar(juego.hud.voz_texto.contains("metros") and not b.marcado, "MARCAR da la distancia y no le pone marca: «%s»" % juego.hud.voz_texto)
	t.revisar(not Operaciones.cumplida(op, juego), "aún no está cumplida")
	_darle(b)
	await t.esperar(0.3)
	t.revisar(not b.en_pie and Operaciones.cumplida(op, juego) and juego.metros_al_jefe > 300, "un tiro del torso hacia arriba lo tumba, a %d m" % juego.metros_al_jefe)
	t.revisar(e.fallo == &"" and juego.hud.hoja == &"", "y la misión sigue")
	await t.esperar(4.0)
	t.revisar(juego.hud.voz_texto.contains("helicóptero") or juego._guia().contains("helic"), "dice a dónde ir")
	# A la recogida
	var a := Operaciones.recogida(op)
	juego._cambiar_vista(Jugador.Vista.VALLE)
	for g in juego.patrullas.guardias:
		g.en_pie = false
	juego.jugador.position = Vector3(a.x, juego.mundo.altura(a.x, a.y) + 0.1, a.y)
	await t.esperar(0.6)
	t.revisar(juego.paso_de_salida() == &"llamar", "en el claro se puede llamar al helicóptero")
	juego.volver_a_base(true)
	t.revisar(Principal.campana.informe.cumplida and Principal.campana.informe.pago > 0, "cumplida: paga $%d" % Principal.campana.informe.pago)


# --- Lo que sale mal -----------------------------------------------------------------------------

func otro_hombre() -> void:
	await _abrir(&"buscado")
	await _apostarse()
	var otro: Vecino = e.vecinos.filter(func(v: Vecino) -> bool: return v.papel == &"parecido")[0]
	await _sacar(otro)
	_darle(otro)
	await t.esperar(0.5)
	t.revisar(e.alarma and e.fallo == &"", "darle a un parecido da la alarma, pero no termina la misión")
	var b := e.buscado
	t.revisar(b.hace == Vecino.Hace.CORRE and b.afuera(), "el buscado sale y corre")
	var desde := b.global_position
	await t.esperar(6.0)
	var rapidez := b.global_position.distance_to(desde) / 6.0
	t.revisar(rapidez > 3.0 or e.fallo == &"escapo", "a %.1f m por segundo" % rapidez)
	for i in 160:
		await t.esperar(0.5)
		if e.fallo != &"":
			break
	t.revisar(e.fallo == &"escapo", "si llega a la salida, escapa")
	await t.esperar(3.2)
	t.revisar(juego.hud.hoja == &"abatido" and juego.get_tree().paused, "y sale la hoja MISIÓN FALLIDA")
	t.revisar(not Operaciones.cumplida(&"buscado", juego), "sin cumplir")
	Principal.campana.operacion = &"buscado"
	juego._al_tocar(&"reiniciar")


func un_civil() -> void:
	await _abrir(&"finca")
	await _apostarse()
	var c: Vecino = e.vecinos.filter(func(v: Vecino) -> bool: return v.papel == &"civil")[0]
	await _sacar(c)
	_darle(c)
	await t.esperar(0.4)
	t.revisar(e.fallo == &"civil" and not c.visible and e._telon != null and e._telon.color.a > 0.9, "la pantalla se apaga: no se ve a nadie caer")
	await t.esperar(1.6)
	t.revisar(juego.hud.hoja == &"abatido", "misión fallida")
	t.revisar(Operaciones.pago(&"finca", juego) == 0, "sin pago")


func huye() -> void:
	await _abrir(&"finca")
	await _apostarse()
	var b := e.buscado
	await _sacar(b)
	var humos := juego.find_children("*", "Nube", true, false).size()
	_darle(b, Vector3(3, -1, 2))
	await t.esperar(0.4)
	t.revisar(e.alarma, "un tiro a 4 m lo alarma")
	t.revisar(e.find_children("*", "", true, false).any(func(n: Node) -> bool: return n is Nube), "la escolta echa humo (%d antes)" % humos)
	t.revisar(e.vecinos.all(func(v: Vecino) -> bool: return v == b or v.adentro() or v.hace == Vecino.Hace.ENTRA), "los demás se meten en las casas")
	var c := e.camioneta
	for i in 120:
		await t.esperar(0.5)
		if b.hace == Vecino.Hace.SUBIDO:
			break
	t.revisar(b.hace == Vecino.Hace.SUBIDO and c._se_va, "corre a la camioneta y arranca (%s, a %.0f m, faltan %s)" % [Vecino.Hace.keys()[b.hace], b.global_position.distance_to(c.global_position), b.huye_por])
	await t.esperar(2.5)
	t.revisar(c.rapidez > 3.0 and absf(c.global_position.y - juego.mundo.altura(c.global_position.x, c.global_position.z)) < 0.6, "rueda a %.0f km/h" % (c.rapidez * 3.6))
	# Con el motor roto se baja y sigue a pie
	c.motor = 0.0
	for i in 40:
		await t.esperar(0.25)
		if b.hace == Vecino.Hace.CORRE:
			break
	t.revisar(b.hace == Vecino.Hace.CORRE and b.afuera(), "si le dañas el motor, se baja y sigue a pie")
	t.revisar(e.fallo == &"", "y todavía le puedes dar")
	_darle(b)
	await t.esperar(0.3)
	t.revisar(not b.en_pie and Operaciones.cumplida(&"finca", juego), "abatido en la huida también cuenta")
	# Otra partida: se va
	await _abrir(&"finca", 12)
	e.alarmar("")
	for i in 240:
		await t.esperar(0.5)
		if e.fallo != &"":
			break
	t.revisar(e.fallo == &"escapo", "sin que nadie la pare, la camioneta se pierde en el monte")


# --- La foto -------------------------------------------------------------------------------------

func foto() -> void:
	await _abrir(&"buscado")
	var j := juego.jugador
	var f := e.foto
	t.revisar(FotoPapel.RETRATO == Vector2i(512, 682), "el retrato es de 512 × 682")
	t.revisar(f._papel.mesh.get_faces().size() / 3 == 72, "la hoja tiene 6 × 6 cuadros")
	t.revisar(absf(f.global_position.y - e.tronera.centro.y - e.tronera.repisa) < 0.05, "está en la repisa")
	t.revisar(f.aspecto == e.buscado.ficha.aspecto, "y es el mismo modelo que camina en la aldea")
	var c := j.camara_activa()
	var donde := c.unproject_position(f.global_position)
	t.revisar(not c.is_position_behind(f.global_position), "se ve al empezar, en %s" % donde.round())
	await t.cuadros(2)
	t.revisar(juego.hud._botones.has(&"ver_foto"), "hay un botón VER FOTO")
	juego._al_tocar(&"ver_foto")
	await t.esperar(0.6)
	var ojo := e._camara.global_position.distance_to(f.global_position)
	t.revisar(e._camara.current and ojo < 0.45 and juego.viendo_la_foto() and not juego.get_tree().paused, "la cámara baja al papel (a %.0f cm) sin abrir un menú ni parar el juego" % (ojo * 100.0))
	juego._al_tocar(&"ver_foto")
	await t.esperar(0.6)
	t.revisar(j.camara_activa().current and not juego.viendo_la_foto(), "y vuelve")
	# Tocando el papel
	j.mirar_a(f.global_position)
	await t.esperar(0.3)
	donde = j.camara_activa().unproject_position(f.global_position)
	t.revisar(e.toque(donde), "un toque en el papel también la abre")
	await t.esperar(0.6)
	t.revisar(e.toque(Vector2(5, 5)), "y otro, en cualquier parte, la cierra")
	await t.esperar(0.6)
	t.revisar(not e.toque(donde + Vector2(700, -300)), "tocar fuera del papel no hace nada")
	# Desde la mira, vuelve a la mira
	await _apostarse()
	juego._al_tocar(&"ver_foto")
	await t.esperar(0.6)
	t.revisar(juego.viendo_la_foto() and j.vista == Jugador.Vista.VALLE, "con el ojo en la mira también se puede")
	juego._al_tocar(&"ver_foto")
	await t.esperar(0.8)
	t.revisar(j.vista == Jugador.Vista.MIRA, "y después vuelve a la mira")
	# El viento: la fase se suma, no salta al cambiar el viento
	juego.clima.fijo = true
	var fase := f._fase
	f._process(1.0 / 60.0)
	var paso := f._fase - fase
	t.revisar(paso > 0.0 and paso < 0.4, "la esquina se mueve con el viento sin saltos (%.3f por cuadro)" % paso)


## Que cambien entre partidas, y que sus señas se distingan.
func parecidos() -> void:
	var primeras := {}
	for n: int in [1, 2, 3]:
		await _abrir(&"buscado", n)
		primeras["%s %s" % [e.buscado.puertas[0].nombre, e._parecidos]] = true
		t.revisar(e.vecinos.all(func(v: Vecino) -> bool: return v.papel != &"parecido" or (v.ficha.falta as String).length() > 5), "partida %d: el buscado empieza en %s y hay %d parecidos" % [n, e.buscado.puertas[0].nombre, e._parecidos])
	t.revisar(primeras.size() >= 2, "cambia de una partida a otra")
	for mapa: StringName in GenteDelLugar.PARECIDOS:
		var suyo: Dictionary = GenteDelLugar.BUSCADO[mapa].aspecto
		t.revisar(not suyo.has("sombrero") and suyo.has("cicatriz"), "%s: sin sombrero y con cicatriz" % GenteDelLugar.BUSCADO[mapa].nombre)
		for p: Dictionary in GenteDelLugar.PARECIDOS[mapa]:
			t.revisar(p.aspecto != suyo, "a otro lo delata: %s" % p.falta)

