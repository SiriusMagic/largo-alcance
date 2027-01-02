class_name CuarentaYDos
extends CuarentaYUno
## Pruebas de la 0.42.0: el helicóptero que pilotas, el de ellos y el apoyo con misiles.


func _heli() -> Aeronave:
	return juego.volante.carros.filter(func(c: Camioneta) -> bool: return c is Aeronave)[0]


func _subir_a(h: Aeronave) -> void:
	_ir(_plano(h.to_global(Vector3(2.3, 0, 0))))
	await t.cuadros(20)
	juego.volante.tocar()
	await t.cuadros(3)


## Con los dedos de verdad sobre los botones de subir y bajar.
func _dedo(id: StringName, si: bool) -> void:
	if si:
		juego.hud._dedos[7] = id
	else:
		juego.hud._dedos.erase(7)


func helicoptero_vuela() -> void:
	await _abrir()
	var v := juego.volante
	var j := juego.jugador
	j.se_nota = 0.0
	var hay := v.carros.filter(func(c: Camioneta) -> bool: return c is Aeronave)
	t.revisar(hay.size() == 2 and hay[0].global_position.distance_to(j.global_position) < 90.0, "dos helicópteros en el mapa, uno a %d m de donde bajas" % roundi(hay[0].global_position.distance_to(j.global_position)))
	var h := _heli()
	await _subir_a(h)
	t.revisar(v.lleva == h and juego.hud._botones.has(&"heli_sube") and juego.hud._botones.has(&"heli_baja"), "te subes y salen SUBIR y BAJAR (%s)" % v.ofrece())
	_dedo(&"heli_sube", true)
	var tarda := 0.0
	for i in 1200:
		await t.cuadros(1)
		tarda += 1.0 / 60.0
		if h.alto() > 30.0:
			break
	_dedo(&"heli_sube", false)
	t.revisar(h.vuela and h.alto() > 29.0 and tarda < 12.0, "despega y llega a 30 m en %.1f s" % tarda)
	await t.esperar(2.0)
	var de := h.global_position
	await t.esperar(3.0)
	t.revisar(h.global_position.distance_to(de) < 1.5, "suelto, se queda quieto en el aire (%.1f m)" % h.global_position.distance_to(de))
	v.tocar()
	await t.cuadros(2)
	t.revisar(v.lleva == h, "en el aire no te deja salir")
	juego.hud.palanca = Vector2(0, -1)
	await t.esperar(9.0)
	t.revisar(h.rapidez * 3.6 > 130.0, "adelante llega a %d km/h" % roundi(h.rapidez * 3.6))
	juego.hud.palanca = Vector2(1, -1)
	var rumbo := h._rumbo
	await t.esperar(1.0)
	t.revisar(absf(angle_difference(rumbo, h._rumbo)) > 0.4, "y dobla %d grados por segundo" % roundi(rad_to_deg(absf(angle_difference(rumbo, h._rumbo)))))
	# Contra las lomas: cruza el mapa sin tocar el suelo
	juego.hud.palanca = Vector2(0, -1)
	var minimo := INF
	var pasos := 0
	for i in 1500:
		await t.cuadros(1)
		if h.rapidez > 10.0:
			minimo = minf(minimo, h.alto())
		if not h.vuela or absf(h.global_position.x) > 1100.0 or absf(h.global_position.z) > 1100.0:
			break
		pasos += 1
	t.revisar(h.vuela and minimo > 4.0, "cruza el mapa y lo más bajo que pasa es %.0f m" % minimo)
	# Frena y se posa
	juego.hud.palanca = Vector2.ZERO
	h.global_position = Vector3(-420, juego.mundo.altura(-420, 1010) + 40.0, 1010)
	h.vel = Vector3.ZERO
	_dedo(&"heli_baja", true)
	tarda = 0.0
	for i in 2400:
		await t.cuadros(1)
		tarda += 1.0 / 60.0
		if not h.vuela:
			break
	_dedo(&"heli_baja", false)
	t.revisar(not h.vuela and h.motor == 1.0, "se posa desde 40 m en %.0f s sin un rasguño" % tarda)
	v.tocar()
	await t.cuadros(5)
	t.revisar(v.lleva == null and j.a_bordo == null and h.libre() and j.visible, "y sales")
	if is_instance_valid(juego.escuadra):
		t.revisar(juego.escuadra.gente.all(func(x: Companero) -> bool: return x.visible), "con tu escuadra")


func helicoptero_cae() -> void:
	await _abrir()
	var v := juego.volante
	var h := _heli()
	juego.jugador.se_nota = 0.0
	await _subir_a(h)
	_dedo(&"heli_sube", true)
	await t.esperar(9.0)
	_dedo(&"heli_sube", false)
	var desde := h.alto()
	h.motor = 0.0
	var tarda := 0.0
	for i in 2400:
		await t.cuadros(1)
		tarda += 1.0 / 60.0
		if not h.vuela:
			break
	await t.cuadros(3)
	t.revisar(not h.destruida and v.lleva == null and juego.vida.salud > 90.0, "sin motor a %d m baja planeando en %.0f s y sales entero (%d)" % [roundi(desde), tarda, roundi(juego.vida.salud)])
	_ir(_plano(h.to_global(Vector3(2.3, 0, 0))))
	await t.cuadros(20)
	t.revisar(v.ofrece().begins_with("REPARAR"), "y se puede reparar: %s" % v.ofrece())
	h.arreglar()
	await _subir_a(h)
	_dedo(&"heli_sube", true)
	await t.esperar(6.0)
	_dedo(&"heli_sube", false)
	h.vel = Vector3(0, -18, 0)
	h.mover_a(Vector3(0, -18, 0), 0.0, 0.016)
	for i in 200:
		if h.destruida:
			break
		h.mover_a(Vector3(0, -18, 0), 0.0, 0.016)
	await t.cuadros(5)
	t.revisar(h.destruida and v.lleva == null and not v.carros.has(h) and juego.vida.salud < 70.0, "en picada se estrella, explota y quedas muy mal (%d de vida)" % roundi(juego.vida.salud))
	_sin_morir()
	var otro := _heli()
	# Una casa por delante
	otro.tomar(true)
	otro.vuela = true
	var casa: Casa = juego.mundo.casas[0]
	otro.global_position = casa.global_position + Vector3(0, 0.5, 30)
	otro._rumbo = 0.0
	otro.rotor = 1.0
	otro.vel = Vector3(0, 0, -12)
	var choco := false
	for i in 200:
		otro.mover_a(Vector3(0, 0, -12), 0.0, 0.016)
		if otro.choque > 0.0:
			choco = true
			break
	t.revisar(choco and otro.global_position.distance_to(casa.global_position) > 3.0, "no atraviesa las casas")
	otro.tomar(false)


## El de ellos: se oye, te encuentra, tira desde la puerta, trae gente y se puede derribar.
func helicoptero_enemigo() -> void:
	await _abrir()
	var r := juego.patrullas.rondin
	t.revisar(r != null and r.vivo() and r.artillero.a_bordo == r.nave and r.artillero.refuerzo, "hay uno, con su artillero")
	if is_instance_valid(juego.escuadra):
		juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.jugador.se_nota = 0.0
	var de := r.nave.global_position
	var minimo := INF
	for i in 1500:
		await t.cuadros(1)
		minimo = minf(minimo, r.nave.alto())
	t.revisar(r.nave.global_position.distance_to(de) > 250.0 and minimo > 15.0, "en 25 s recorre %d m y no baja de %d" % [roundi(r.nave.global_position.distance_to(de)), roundi(minimo)])
	# Te ve en campo abierto
	juego.jugador.se_nota = 1.0
	r._trajo = r._t                       # que esta vez no lo llamen los de abajo
	var aqui := _plano(r.nave.global_position) + Vector2(60, 20)
	_ir(aqui)
	var vio := false
	for i in 900:
		await t.cuadros(1)
		_sin_morir()
		if r.hace == Rondin.Hace.RODEA:
			vio = true
			break
	t.revisar(vio, "a campo abierto te encuentra")
	var tiros := [0]
	r.artillero.tiro.connect(func(_g: Guardia, _d: float, _h: Vector3) -> void: tiros[0] += 1)
	var cerca := INF
	var lejos := 0.0
	for i in 1200:
		await t.cuadros(1)
		_sin_morir()
		if i > 500:
			var d := _plano(r.nave.global_position).distance_to(_plano(juego.jugador.global_position))
			cerca = minf(cerca, d)
			lejos = maxf(lejos, d)
	t.revisar(tiros[0] > 8 and cerca > 35.0 and lejos < 130.0, "te rodea entre %d y %d m y tira %d veces en 20 s" % [roundi(cerca), roundi(lejos), tiros[0]])
	# Trae gente
	r.hace = Rondin.Hace.RONDA
	r.ve = 0.0
	r._trajo = -999.0
	juego.jugador.se_nota = 0.0
	var antes := juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.refuerzo).size()
	var viene := r.llamar(juego.jugador.global_position)
	t.revisar(viene, "lo llaman y encuentra dónde posarse, a %d m de ti" % roundi(r._claro.distance_to(juego.jugador.global_position)))
	var tarda := 0.0
	for i in 4800:
		await t.cuadros(1)
		_sin_morir()
		tarda += 1.0 / 60.0
		if r.hace == Rondin.Hace.RONDA:
			break
	t.revisar(juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.refuerzo).size() == antes + Rondin.TRAE_ and r.hace == Rondin.Hace.RONDA, "deja a cuatro y se va, en %.0f s" % tarda)
	await t.esperar(6.0)
	t.revisar(r.nave.alto() > 20.0 and not r.nave.destruida, "vuelve a su altura (%d m)" % roundi(r.nave.alto()))
	t.revisar(not r.llamar(juego.jugador.global_position), "y no trae más hasta dentro de un rato")
	# Derribarlo: cuatro balas comunes al motor
	var motor := r.nave.to_global(Vector3(0, 2.9, 0.6))
	var balas := 0
	while r.nave.motor > 0.0 and balas < 10:
		r.nave.recibir_bala(r.nave.to_global(Vector3(0, 2.9, 0.6)), 0.5)
		balas += 1
	tarda = 0.0
	for i in 2400:
		await t.cuadros(1)
		_sin_morir()
		tarda += 1.0 / 60.0
		if r.hace == Rondin.Hace.FUERA:
			break
	t.revisar(r.hace == Rondin.Hace.FUERA and r.nave.destruida and balas == 4, "con %d balas al motor cae y se estrella en %.0f s" % [balas, tarda])
	var d := (juego.encargo as Territorio).a_datos()
	await _abrir()
	(juego.encargo as Territorio).de_datos(str_to_var(var_to_str(d)))
	await t.cuadros(10)
	t.revisar(not juego.patrullas.rondin.vivo(), "y al seguir la partida no vuelve")
	# Al piloto
	await _abrir()
	r = juego.patrullas.rondin
	t.revisar(r.nave.recibir_bala(r.nave.to_global(Vector3(0.4, 2.2, -3.9)), 0.5), "una bala al piloto también lo baja")


## Saltas con el paracaídas; uno de los tuyos lo aterriza y luego te alcanzan. Solo, se cae. Lo perdido sigue perdido al volver a la partida.
func helicoptero_salta() -> void:
	await _abrir()
	var v := juego.volante
	juego.jugador.se_nota = 0.0
	juego.patrullas.rondin.quitar()
	var h := _heli()
	await _subir_a(h)
	_dedo(&"heli_sube", true)
	for i in 2400:
		await t.cuadros(1)
		if h.alto() > 150.0:
			break
	t.revisar(h.alto() > 149.0 and not juego.hud._botones.has(&"heli_salta"), "a %d m, sin paracaídas no sale SALTAR" % roundi(h.alto()))
	juego.inventario.salto.poner(Objeto.nuevo(&"paracaidas"), Vector2i.ZERO)
	await t.cuadros(4)
	t.revisar(juego.hud._botones.has(&"heli_salta"), "con paracaídas, sí")
	_dedo(&"heli_sube", false)
	juego._al_tocar(&"heli_salta")
	t.revisar(juego.salto.volando() and v.lleva == null and juego.jugador.a_bordo == null and h.vuela and v.sin_escuadra(), "saltas y el helicóptero sigue con ellos")
	await t.esperar(1.0)
	juego._al_tocar(&"abrir_vela")
	var tarda := 0.0
	while (juego.salto.volando() or v.sin_escuadra()) and tarda < 90.0:
		await t.cuadros(1)
		_sin_morir()
		tarda += 1.0 / 60.0
	t.revisar(not juego.salto.volando() and not h.destruida and not h.vuela and h.libre(), "tú tocas suelo y ellos lo dejan en tierra, entero, a %d m" % roundi(h.global_position.distance_to(juego.jugador.global_position)))
	t.revisar(not v.sin_escuadra() and juego.escuadra.gente.all(func(x: Companero) -> bool: return x.visible and x.global_position.distance_to(juego.jugador.global_position) < 40.0), "y te alcanzan, a los %.0f s de saltar" % tarda)
	# Solo: nadie lo lleva
	for x in juego.escuadra.gente:
		x.queue_free()
	juego.escuadra.gente.clear()
	juego.inventario.salto_abierto = false
	await t.esperar(6.0)
	await _subir_a(h)
	_dedo(&"heli_sube", true)
	for i in 2400:
		await t.cuadros(1)
		if h.alto() > 130.0:
			break
	_dedo(&"heli_sube", false)
	juego._al_tocar(&"heli_salta")
	await t.esperar(1.0)
	juego._al_tocar(&"abrir_vela")
	tarda = 0.0
	while v.posan != null and tarda < 40.0:
		await t.cuadros(1)
		_sin_morir()
		tarda += 1.0 / 60.0
	t.revisar(h.destruida and not v.carros.has(h), "si vas solo, se cae y se pierde")
	var d := (juego.encargo as Territorio).a_datos()
	await _abrir()
	(juego.encargo as Territorio).de_datos(str_to_var(var_to_str(d)))
	await t.cuadros(5)
	var quedan := juego.volante.carros.filter(func(c: Camioneta) -> bool: return c is Aeronave)
	t.revisar(quedan.size() == 1 and juego.volante.flota.size() == juego.volante.carros.size() + 1, "al seguir la partida, ese ya no está y el otro sí")
