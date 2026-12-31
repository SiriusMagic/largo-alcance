class_name TreintaYUno
extends RefCounted
## Pruebas de la 0.31.0: el duelo contra otro francotirador.

var t: Object           ## pruebas/probar.gd
var juego: Principal
var e: Duelo


func _init(de: Object) -> void:
	t = de


func _abrir(nido := -1, n := 7) -> void:
	EnPuesto.semilla = n
	Duelo.fijo = nido
	await Diecinueve.new(t)._abrir(&"duelo", false, func(c: Campana) -> void:
		c.minutos = Operaciones.LISTA[&"duelo"].hora
		c.dificultad = 1)
	juego = t.juego
	e = juego.encargo as Duelo
	juego.clima.fijo = true
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	Ajustes.primera = true
	await t.esperar(0.5)


func _libre(de: Vector3, a: Vector3) -> bool:
	return juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, a, 1)).is_empty()


## Los siete nidos, vistos desde los dos puestos.
func nidos() -> void:
	await _abrir()
	t.revisar(e != null and juego.escuadra == null and juego.insercion == null, "empieza ya en el puesto")
	var ruinas := juego.mundo.ruinas.slice(-2)
	var ojos: Array[Vector3] = []
	for r: Ruina in ruinas:
		var b := r.troneras[0]
		ojos.append(b.centro - Vector3(b.sale.x, 0, b.sale.y) * 1.4 + Vector3.UP * (b.repisa + b.alza))
	t.revisar(ojos[0].distance_to(ojos[1]) > 25.0 and ojos[0].distance_to(ojos[1]) < 40.0, "los dos puestos están a %d m" % ojos[0].distance_to(ojos[1]))
	var cerca := INF
	var lejos := 0.0
	for i in Duelo.NIDOS.size():
		var s := Duelo.sitios_de(i)
		var ve := 0
		for q in s:
			var p := Vector3(q.x, juego.mundo.altura(q.x, q.y), q.y)
			for o in ojos:
				cerca = minf(cerca, o.distance_to(p))
				lejos = maxf(lejos, o.distance_to(p))
				if _libre(o, p + Vector3.UP * 1.12) and _libre(o, p + Vector3.UP * 0.92):
					ve += 1
		t.revisar(ve == 8, "nido %d: el que está ahí asoma del pecho arriba en %d de 8 líneas" % [i, ve])
		for k in 3:
			var d := s[k].distance_to(s[k + 1])
			if d < 8.0 or d > 15.0:
				t.revisar(false, "entre piedras hay %.1f m" % d)
	t.revisar(cerca >= 1500.0 and lejos <= 2500.0, "de %d a %d m" % [cerca, lejos])
	var a := Operaciones.recogida(&"duelo")
	t.revisar(juego.buscar_claro(Vector3(a.x, 0, a.y)) != Vector3.INF, "el helicóptero tiene dónde bajar")
	var empieza := {}
	for n in [1, 2, 3, 4, 5]:
		await _abrir(-1, n)
		empieza[e.nido] = true
	t.revisar(empieza.size() >= 3, "empieza en sitios distintos: %s" % [empieza.keys()])


## El destello, el polvo, el golpe y el sonido, en su orden.
func pistas() -> void:
	await _abrir(3)
	var r := e.rival
	juego._al_tocar(&"agacharse")
	await t.esperar(0.6)
	r.tope_aqui = 2
	r.queda = 0.1
	var d := r.ojos().distance_to(juego.jugador.ojos())
	await t.esperar(0.3)
	t.revisar(r.hace == Rival.Hace.APUNTA and r.brillo.visible and r.cuanto_brilla() > 0.5, "apuntando, su lente brilla (%.2f)" % r.cuanto_brilla())
	var brillo := 0.0
	while r.gastadas == 0:
		await t.cuadros(1)
		brillo += 1.0 / 60.0
	t.revisar(brillo > 0.8 and brillo < 2.1, "1 a 2 s antes de tirar")
	t.revisar(not r.brillo.visible and r.polvo.visible, "al tirar se apaga y levanta polvo")
	var golpe := -1.0
	var va := 0.0
	var son := -1.0
	var polvo := 0.0
	var decia := juego.hud.voz_texto
	var dijo := ""
	var nubes := juego.get_child_count()
	while va < d / 343.0 + 2.0:
		await t.cuadros(1)
		va += 1.0 / 60.0
		if golpe < 0.0 and juego.get_child_count() > nubes + 1:
			golpe = va
		if son < 0.0 and e.oidos == 1:
			son = va
		if r.polvo.visible:
			polvo = va
		if dijo == "" and juego.hud.voz_texto.begins_with("Tiro de allá"):
			dijo = juego.hud.voz_texto
	t.revisar(polvo > 2.0 and polvo < 3.0, "el polvo dura %.1f s" % polvo)
	t.revisar(absf(son - d / 343.0) < 0.1, "a %d m el estampido tarda %.2f s" % [d, son])
	t.revisar(son - d / Duelo.BALA > 2.0, "y la bala llega %.1f s antes" % (son - d / Duelo.BALA))
	t.revisar(dijo != "", "el observador, después: «%s»" % dijo)
	var n := dijo.replace(" ", "").to_int()
	t.revisar(not dijo.contains(Hud.miles(roundi(d))) and dijo.contains("entre"), "da una franja, no el sitio")
	# El destello depende del sol y de hacia dónde mira
	r.hace = Rival.Hace.APUNTA
	r.queda = 50.0
	await t.cuadros(2)
	var con := r.cuanto_brilla()
	r.luz = 0.2
	var nublado := r.cuanto_brilla()
	r.luz = 1.0
	r.rotation.y += PI
	t.revisar(con > 0.5 and nublado < con * 0.4 and r.cuanto_brilla() == 0.0, "sin sol casi no brilla, y de espaldas al sol, nada")
	r.hace = Rival.Hace.ACECHA
	r.queda = 60.0
	# Nada lo señala
	t.revisar(not juego.patrullas.guardias.has(r) and not r.marcado, "no sale en el radar ni lleva marca")
	juego.apuntar(true)
	await t.esperar(0.8)
	juego.jugador.mirar_a(r.centro() + Vector3.UP * 0.15)
	await t.cuadros(3)
	juego.marcar()
	await t.esperar(Principal.TARDA_OBSERVADOR + 0.4)
	t.revisar(not r.marcado, "MARCAR tampoco se la pone: «%s»" % juego.hud.voz_texto)
	# Cambia de piedra
	var antes := r.global_position
	juego.encargo.pego_cerca(r.global_position + Vector3(6, 0, 0))
	t.revisar(r.hace == Rival.Hace.CAMBIA, "una bala a 6 m lo hace moverse")
	for i in 60:
		await t.esperar(0.25)
		if r.hace != Rival.Hace.CAMBIA:
			break
	var paso := antes.distance_to(r.global_position)
	t.revisar(paso >= 8.0 and paso <= 15.5, "a otra piedra, a %.1f m" % paso)
	r.tope_aqui = 1
	r.queda = 0.0
	r.hace = Rival.Hace.APUNTA
	await t.cuadros(3)
	t.revisar(r.hace == Rival.Hace.CAMBIA, "y tras tirar también")


## Quieto, cada tiro cae más cerca; si te mueves, empieza de nuevo.
func te_afina() -> void:
	await _abrir(2)
	var r := e.rival
	r.queda = 999.0
	var errores: Array[float] = []
	for i in 4:
		e._te_tiro(r)
		errores.append(e._error)
	t.revisar(errores[1] < errores[0] and errores[3] < errores[2] and errores[3] < 1.7, "errores en metros: %s" % [errores.map(func(x: float) -> float: return snappedf(x, 0.1))])
	juego.jugador.position += Vector3(-9, 0, 0)
	e._te_tiro(r)
	t.revisar(e._error > 5.0, "a 9 m de ahí vuelve a empezar: %.1f" % e._error)
	# A campo abierto termina por darte; tras el muro, no
	await t.esperar(8.0)
	var vida := juego.vida.salud
	juego.jugador.postura = Jugador.Postura.DE_PIE
	var b := e.tronera
	juego.jugador.position = b.centro + Vector3(b.sale.x, 0, b.sale.y) * 5.0
	juego.jugador.position.y = juego.mundo.altura(juego.jugador.position.x, juego.jugador.position.z) + 0.1
	await t.esperar(0.3)
	e._creia = juego.jugador.ojos()
	e._error = 0.5
	e._te_tiro(r)
	await t.esperar(3.6)
	t.revisar(juego.vida.salud < vida or juego.inventario.frente.objetos.any(func(o: Objeto) -> bool: return o.estado < 100.0) or juego.inventario.torso.estado_minimo() < 100.0, "de pie al descubierto, te da")


## De principio a fin, con la bala de verdad.
func duelo() -> void:
	await _abrir(0)
	var r := e.rival
	var j := juego.jugador
	r.queda = 999.0
	juego._al_tocar(&"agacharse")
	await t.esperar(1.0)
	juego.apuntar(true)
	await t.esperar(0.8)
	t.revisar(juego.cobijo.apoyado, "bípode en la repisa")
	var metros := j.ojos().distance_to(r.centro())
	t.revisar(not Operaciones.cumplida(&"duelo", juego), "sin cumplir todavía")
	# Con la elevación que da el juego para esa distancia
	juego.torreta = clampf(snappedf(Balistica.correccion(metros), 0.1), 0.0, Principal.TORRETA_MAXIMA)
	j.mirar_a(r.global_position + Vector3.UP * 0.95)
	var resto := (Balistica.correccion(metros) - juego.torreta) * Balistica.MIL
	j.cabeceo += resto
	juego.vida.aguantando = true
	juego.recarga = 0.0
	for i in 8:
		var bala: Bala = null
		juego.recarga = 0.0
		j.mirar_a(r.global_position + Vector3.UP * 0.95)
		j.cabeceo += resto
		juego.disparar(true)
		await t.esperar(7.0)
		if not r.en_pie:
			break
		if r.hace == Rival.Hace.CAMBIA:
			await t.esperar(9.0)
		r.queda = 999.0
	t.revisar(not r.en_pie and juego.metros_al_jefe > 1500, "cae a %d m con el cálculo de siempre, en %d tiros" % [juego.metros_al_jefe, juego.disparos])
	t.revisar(Operaciones.cumplida(&"duelo", juego), "cumplida")
	t.revisar(not r.brillo.visible, "ya no brilla nada")
	var a := Operaciones.recogida(&"duelo")
	juego._cambiar_vista(Jugador.Vista.VALLE)
	j.position = Vector3(a.x, juego.mundo.altura(a.x, a.y) + 0.1, a.y)
	await t.esperar(0.6)
	t.revisar(juego.paso_de_salida() == &"llamar", "y se puede llamar al helicóptero")
	juego.volver_a_base(true)
	t.revisar(Principal.campana.informe.cumplida and Principal.campana.informe.pago > 0, "paga $%d" % Principal.campana.informe.pago)
