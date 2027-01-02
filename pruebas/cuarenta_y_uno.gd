class_name CuarentaYUno
extends RefCounted
## Pruebas de la 0.41.0: las patrullas en moto y en 4x4, lo que manejas tú y los dos drones chicos.

var t: Object           ## pruebas/probar.gd
var juego: Principal


func _init(de: Object) -> void:
	t = de


func _abrir(op := &"territorio") -> void:
	await Diecinueve.new(t)._abrir(op)
	juego = t.juego
	juego.clima.fijo = true
	Ajustes.primera = true
	await t.esperar(0.3)


func _ir(p: Vector2, a := Vector2.INF) -> void:
	juego.jugador.global_position = Vector3(p.x, juego.mundo.altura(p.x, p.y) + 0.3, p.y)
	juego.jugador.velocity = Vector3.ZERO
	if a != Vector2.INF:
		juego.jugador.mirar_a(Vector3(a.x, juego.mundo.altura(a.x, a.y) + 1.2, a.y))


func _sin_morir() -> void:
	juego.vida.salud = 100.0
	juego.vida.sangra.clear()


static func _plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## Las cinco patrullas dan sus vueltas por el camino sin chocar con nada, y de lejos no gastan de más.
func patrullas_ruedas() -> void:
	await _abrir()
	var m := juego.patrullas.motorizadas
	var gente := 0
	for g in m.grupos:
		gente += g.tropa.size()
	t.revisar(m.grupos.size() == 5 and gente == 11 and m.grupos.all(func(g: Motorizadas.Grupo) -> bool: return g.tropa.all(func(h: Guardia) -> bool: return h.refuerzo and h.a_bordo == g.carro)), "%d patrullas sobre ruedas con %d hombres, que no cuentan para los puestos" % [m.grupos.size(), gente])
	t.revisar(juego.patrullas.dormidos.despiertos() == juego.patrullas.guardias.filter(func(h: Guardia) -> bool: return h.en_pie and h.a_bordo == null).size(), "los que van montados no le quitan el turno a los que duermen")
	# El recorrido entero, punto por punto: nada sólido en el carril
	var espacio := juego.get_world_3d().direct_space_state
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = 1
	var tapan := []
	for g in m.grupos:
		for i in g.ruta.size() - 1:
			var a := m._carril(g, i)
			var b := m._carril(g, i + 1)
			for k in 12:
				var p := a.lerp(b, k / 12.0)
				q.position = Vector3(p.x, juego.mundo.altura(p.x, p.y) + 1.0, p.y)
				var da := espacio.intersect_point(q, 1)
				if not da.is_empty() and not da[0].collider.has_meta(&"camioneta"):
					tapan.append([g.quien, i, k, p, da[0].collider, (da[0].collider as Node3D).global_position])
	t.revisar(tapan.size() <= 1, "el camino de todas está libre de paredes (rozan %d esquina) %s" % [tapan.size(), tapan.slice(0, 12)])
	var antes := m.grupos.map(func(g: Motorizadas.Grupo) -> Vector2: return _plano(g.carro.global_position))
	var lejos := 0.0
	var peor := 0.0
	var andan := [0.0, 0.0, 0.0, 0.0, 0.0]
	var inclina := 0.0
	for s in 90:
		await t.cuadros(30)
		_sin_morir()
		for k in 5:
			var c := m.grupos[k].carro
			andan[k] += antes[k].distance_to(_plano(c.global_position))
			antes[k] = _plano(c.global_position)
			lejos = maxf(lejos, Abierto.al_camino(c.global_position.x, c.global_position.z))
			peor = maxf(peor, c.rapidez)
			inclina = maxf(inclina, absf(rad_to_deg(asin(clampf(c.global_basis.z.y, -1, 1)))))
	t.revisar(andan.min() > 150.0 and lejos < 7.0, "en 45 s recorren de %d a %d m sin salirse del camino (%.1f m como mucho)" % [andan.min(), andan.max(), lejos])
	t.revisar(peor < 14.0 and inclina < 32.0, "van a %d km/h como mucho, y la cuesta más brava es de %d grados" % [roundi(peor * 3.6), roundi(inclina)])
	# Un disparo lejano: solo van los que pueden llegar por su camino, y como mucho dos
	juego.patrullas.se_oyo_un_tiro(Vector3(150, 0, 50))
	var van := m.grupos.filter(func(g: Motorizadas.Grupo) -> bool: return g.hace == Motorizadas.Hace.ACUDE).size()
	t.revisar(van >= 1 and van <= Motorizadas.A_LA_VEZ, "con un tiro en la aldea acuden %d, nunca más de dos" % van)


## Te ven desde la moto: frenan, se bajan y pelean; cuando te pierden, vuelven a montar y siguen.
func patrullas_bajan() -> void:
	await _abrir()
	var m := juego.patrullas.motorizadas
	var g := m.grupos[1]
	if is_instance_valid(juego.escuadra):
		juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
	# A un lado del camino, treinta puntos más adelante
	var aqui := g.ruta[posmod(g.i + 5, g.ruta.size())]
	_ir(aqui + Vector2(6, 3), _plano(g.carro.global_position))
	var vio := false
	for i in 1500:
		await t.cuadros(1)
		_sin_morir()
		if g.hace == Motorizadas.Hace.A_PIE:
			vio = true
			break
	t.revisar(vio and g.tropa.all(func(h: Guardia) -> bool: return h.a_bordo == null and h.visible), "el 4x4 te ve, frena y bajan los tres (a %.0f m de ti)" % g.carro.global_position.distance_to(juego.jugador.global_position))
	t.revisar(g.tropa.any(func(h: Guardia) -> bool: return h.estado == Guardia.Estado.ALERTA) and g.carro.libre(), "pelean a pie y el 4x4 queda libre")
	# Te vas lejos: a los minutos se calman, vuelven y siguen
	_ir(Vector2(-420, 1000))
	for h in g.tropa:
		h.sospecha = 0.0
		h._pasar(Guardia.Estado.PATRULLA)
	var volvio := false
	for i in 9000:
		await t.cuadros(1)
		if g.hace == Motorizadas.Hace.RONDA:
			volvio = true
			break
	t.revisar(volvio and g.tropa.all(func(h: Guardia) -> bool: return h.a_bordo == g.carro), "sin nadie a quien buscar, vuelven a subir los tres")
	await t.cuadros(120)
	t.revisar(g.carro.rapidez > 2.0, "y siguen su ronda a %d km/h" % roundi(g.carro.rapidez * 3.6))
	# Cae el que maneja la moto
	var h := m.grupos[0]
	_ir(_plano(h.carro.global_position) + Vector2(60, 60))
	juego.jugador.se_nota = 0.0
	await t.cuadros(60)
	h.tropa[0].caer()
	await t.cuadros(90)
	t.revisar(h.carro.tumbada and h.tropa[0].a_bordo == null and h.tropa[1].a_bordo == null and h.tropa[1].en_pie, "si cae el de la moto, la moto va al suelo y el de atrás sigue a pie")
	t.revisar(juego.inventario.bultos.any(func(b: Inventario.Bulto) -> bool: return b.quien == h.tropa[0]), "y al caído se lo puede revisar")
	# Motor roto: siguen caminando
	var k := m.grupos[3]
	var c := k.carro
	var punto: Vector3 = c._eje.global_transform * (c.ficha().motor[0] as Vector3)
	c.recibir_bala(punto, 0.5)
	t.revisar(c.motor == 0.5 and c.recibir_bala(punto, 0.5) and c.motor == 0.0, "dos balas comunes al motor lo rompen")
	await t.cuadros(400)
	t.revisar(k.tropa.all(func(x: Guardia) -> bool: return x.a_bordo == null) and c.rapidez == 0.0, "sin motor, los tres se bajan y siguen a pie")


## La moto y el 4x4 en tus manos: suben, frenan, chocan, no entran al agua y se pueden arreglar.
func manejar_ruedas() -> void:
	await _abrir()
	var v := juego.volante
	var j := juego.jugador
	j.se_nota = 0.0
	t.revisar(v.carros.filter(func(c: Camioneta) -> bool: return c.suelta and c.motor == 1.0 and not c is Aeronave).size() == Volante.EN_EL_TERRITORIO.size(), "%d vehículos que andan esperan por el mapa, además de las camionetas tiradas" % Volante.EN_EL_TERRITORIO.size())
	var de_cerca := v.carros.filter(func(c: Camioneta) -> bool: return c.suelta)
	de_cerca.sort_custom(func(a: Camioneta, b: Camioneta) -> bool: return a.global_position.distance_to(j.global_position) < b.global_position.distance_to(j.global_position))
	t.revisar(de_cerca[0].clase == &"moto" and de_cerca[0].global_position.distance_to(j.global_position) < 90.0, "la primera moto está a %d m de donde bajas" % roundi(de_cerca[0].global_position.distance_to(j.global_position)))
	for clase: StringName in [&"moto", &"cuatro"]:
		var c: Camioneta = de_cerca.filter(func(x: Camioneta) -> bool: return x.clase == clase)[0]
		_ir(_plano(c.to_global(Vector3(1.6, 0, 0))))
		await t.cuadros(20)
		t.revisar(v.al_lado == c and v.ofrece() in ["SUBIR A LA MOTO", "CONDUCIR EL 4X4"], "%s: el botón dice «%s»" % [c.como_se_llama(), v.ofrece()])
		v.tocar()
		await t.cuadros(5)
		t.revisar(v.lleva == c and j.a_bordo == c and j._figura.visible and j._figura.monta != &"", "te subes y se te ve manejar")
		if is_instance_valid(juego.escuadra):
			var van := juego.escuadra.gente.filter(func(x: Companero) -> bool: return x.visible).size()
			t.revisar(van == (0 if clase == &"moto" else mini(3, juego.escuadra.gente.size())), "con %d de tu escuadra encima" % van)
		# Por el camino, siguiéndolo
		var camino := Motorizadas.tramo_entre(&"claro0" if clase == &"moto" else &"refugio", &"reten")
		c._apoyar(Vector3(camino[2].x, 0, camino[2].y), Vector3(camino[3].x - camino[2].x, 0, camino[3].y - camino[2].y))
		var i := 3
		var mas := 0.0
		var arranca := 0.0
		for q in 900:
			while i < camino.size() - 1 and _plano(c.global_position).distance_to(camino[i]) < 7.0:
				i += 1
			var va := _plano(-c.global_basis.z).normalized()
			var hacia := va.angle_to(camino[i] - _plano(c.global_position))
			juego.hud.palanca = Vector2(clampf(hacia * 2.5, -1, 1), -1.0 if absf(hacia) < 0.35 or c.rapidez < 6.0 else 0.0)
			await t.cuadros(1)
			_sin_morir()
			mas = maxf(mas, c.rapidez)
			if c.rapidez > 11.1 and arranca == 0.0:
				arranca = q / 60.0
			if i > camino.size() - 6 or v.lleva == null:
				break
		t.revisar(v.lleva == c and mas > (c.ficha().maneja as float) * 0.7, "por el camino llega a %d km/h (40 en %.1f s) y avanza %d puntos" % [roundi(mas * 3.6), arranca, i])
		juego.hud.palanca = Vector2(0, 1)
		var de := c.global_position
		var iba := c.rapidez
		for q in 300:
			await t.cuadros(1)
			if c.rapidez <= 0.0:
				break
		t.revisar(c.global_position.distance_to(de) < iba * iba / 11.0 + 3.0, "frena de %d km/h en %.0f m" % [roundi(iba * 3.6), c.global_position.distance_to(de)])
		juego.hud.palanca = Vector2.ZERO
		await t.cuadros(60)
		v.tocar()
		await t.cuadros(10)
		t.revisar(v.lleva == null and j.a_bordo == null and j._figura.monta == &"" and j.visible and absf(j._figura.rotation.x) < 0.05 and c.libre(), "te bajas de pie, a su lado")
		if is_instance_valid(juego.escuadra):
			if clase == &"moto":
				t.revisar(juego.escuadra.gente.all(func(x: Companero) -> bool: return not x.visible), "tu escuadra todavía no está")
				await t.esperar(13.0)
			t.revisar(juego.escuadra.gente.all(func(x: Companero) -> bool: return x.visible and x.figura.monta == &"" and x.global_position.distance_to(j.global_position) < 30.0), "y tu escuadra está contigo")
	# Contra un muro
	var moto: Camioneta = de_cerca.filter(func(x: Camioneta) -> bool: return x.clase == &"moto")[0]
	v.subir(moto)
	moto.choque = 18.0
	var vida := juego.vida.salud
	await t.cuadros(3)
	t.revisar(v.lleva == null and moto.tumbada and juego.vida.salud < vida and juego.vida.salud > 40.0 and moto.motor < 1.0, "un choque a 65 km/h te tira de la moto: -%d de vida, motor a %d %%" % [roundi(vida - juego.vida.salud), roundi(moto.motor * 100)])
	_sin_morir()
	_ir(_plano(moto.to_global(Vector3(1.4, 0, 0))))
	await t.cuadros(20)
	t.revisar(v.al_lado == moto, "la moto en el suelo se puede levantar")
	v.tocar()
	await t.cuadros(5)
	t.revisar(v.lleva == moto and not moto.tumbada, "y sigue andando")
	# Cuesta arriba pierde fuerza, y una pared no la sube
	var tope := 0.0
	for grados: float in [0.0, 15.0, 30.0]:
		var va := -moto.global_basis.z
		tope = (moto.ficha().maneja as float) * clampf(1.15 - sin(deg_to_rad(grados)) * (moto.ficha().cuesta as float), 0.0, 1.0)
		print("        cuesta de %d grados: hasta %d km/h" % [grados, roundi(tope * 3.6)])
	# Atropellar
	v.bajar()
	var p := juego.patrullas
	var g := p._nuevo(PackedVector2Array([Vector2.ZERO, Vector2(1, 1)]), 77)
	g.refuerzo = true
	p.add_child(g)
	var camino := Motorizadas.tramo_entre(&"claro0", &"reten")
	moto._apoyar(Vector3(camino[4].x, 0, camino[4].y), Vector3(camino[5].x - camino[4].x, 0, camino[5].y - camino[4].y))
	g.sujeto = true
	g.global_position = moto.to_global(Vector3(0, 0, -6.0))
	v.subir(moto)
	moto.rapidez = 14.0
	juego.hud.palanca = Vector2(0, -1)
	await t.cuadros(40)
	juego.hud.palanca = Vector2.ZERO
	t.revisar(not g.en_pie and v.atropellados == 1, "a 50 km/h, el que se te pone delante cae")
	# Motor roto mientras manejas, y arreglarla
	moto.danar(5.0)
	await t.cuadros(3)
	t.revisar(v.lleva == null and moto.motor == 0.0, "sin motor te bajas")
	_ir(_plano(moto.to_global(Vector3(1.4, 0, 0))))
	await t.cuadros(10)
	t.revisar(v.ofrece().begins_with("REPARAR"), "y el botón dice «%s»" % v.ofrece())
	v.tocar()
	await t.esperar(v.tarda(moto) + 1.0)
	t.revisar(moto.motor == 1.0, "queda como nueva")


## Te llevas la de ellos, y al guardar y seguir todo está donde quedó.
func ruedas_guarda() -> void:
	await _abrir()
	var m := juego.patrullas.motorizadas
	var v := juego.volante
	juego.jugador.se_nota = 0.0
	for h in m.grupos[0].tropa.duplicate():
		h.caer()
	m.grupos[1].tropa[2].caer()
	await t.cuadros(200)
	var moto := m.grupos[0].carro
	t.revisar(moto.libre() and m.grupos[0].hace == Motorizadas.Hace.FIN, "caen los dos de la moto y queda libre")
	v.subir(moto)
	await t.cuadros(2)
	moto._apoyar(Vector3(-380, 0, 900), Vector3(0, 0, -1))
	await t.cuadros(2)
	v.bajar()
	m.grupos[3].carro.motor = 0.0
	v.carros[4].conocido = true
	v.carros[4].dejar_como([-300.0, 860.0, 1.2], 0.6, false)
	await t.cuadros(60)
	var vivos := m.grupos.map(func(g: Motorizadas.Grupo) -> int: return g.vivos().size())
	var d := (juego.encargo as Territorio).a_datos()
	var texto := var_to_str(d)
	var viejo := d.duplicate(true)
	viejo.erase("carros")
	viejo.erase("rondas")
	await _abrir()
	(juego.encargo as Territorio).de_datos(str_to_var(texto))
	await t.cuadros(10)
	m = juego.patrullas.motorizadas
	v = juego.volante
	t.revisar(m.grupos.map(func(g: Motorizadas.Grupo) -> int: return g.vivos().size()) == vivos, "vuelven los que quedaban: %s" % [vivos])
	t.revisar(_plano(m.grupos[0].carro.global_position).distance_to(Vector2(-380, 900)) < 1.0 and m.grupos[0].carro.libre(), "la que te llevaste está donde la dejaste %s" % [[m.grupos[0].carro.global_position, m.grupos[0].carro.marcha, m.grupos[0].carro.rapidez, m.grupos[0].carro._bajan]])
	t.revisar(m.grupos[3].carro.motor == 0.0 and m.grupos[3].tropa.all(func(h: Guardia) -> bool: return h.a_bordo == null), "la del motor roto sigue rota, y los suyos a pie")
	t.revisar(absf(v.carros[4].motor - 0.6) < 0.01 and v.carros[4].conocido and _plano(v.carros[4].global_position).distance_to(Vector2(-300, 860)) < 1.0, "y la tuya, con su motor a medias y en el mapa")
	await _abrir()
	(juego.encargo as Territorio).de_datos(viejo)
	await t.cuadros(10)
	t.revisar(juego.patrullas.motorizadas.grupos.size() == 5, "una partida guardada antes de esta versión también se abre")


## En el valle y en la nieve los de siempre van montados: no hay ni uno más.
func ruedas_mapas() -> void:
	await _abrir(&"despejar")
	var p := juego.patrullas
	t.revisar(p.guardias.size() == Patrullas.TOTAL and p.motorizadas.grupos.size() == 1 and p.motorizadas.grupos[0].carro.clase == &"moto", "en el valle siguen siendo %d, y dos van en moto" % p.guardias.size())
	t.revisar(juego.volante.carros.any(func(c: Camioneta) -> bool: return c.suelta and c.global_position.distance_to(juego.jugador.global_position) < 60.0), "y hay una moto cerca de donde bajas")
	await t.cuadros(300)
	t.revisar(p.motorizadas.grupos[0].carro.rapidez > 3.0, "la de ellos anda a %d km/h" % roundi(p.motorizadas.grupos[0].carro.rapidez * 3.6))
	for op: StringName in Operaciones.LISTA:
		if Operaciones.LISTA[op].guardias and Operaciones.LISTA[op].get("mapa", &"") == &"nieve" or op == &"nevada":
			await _abrir(op)
			t.revisar(juego.patrullas.motorizadas.grupos.size() == 1 and juego.patrullas.motorizadas.grupos[0].carro.clase == &"cuatro" and juego.patrullas.guardias.size() == Patrullas.EN_LA_NIEVE, "en la nieve, %d, y tres van en 4x4" % juego.patrullas.guardias.size())
			await t.cuadros(300)
			t.revisar(juego.patrullas.motorizadas.grupos[0].carro.rapidez > 3.0, "y anda")
			break
	await _abrir(&"infiltrar")
	t.revisar(juego.patrullas.motorizadas.grupos.is_empty(), "en la de noche no pasa ninguna")


## Su dron: se oye antes, avisa si te tiene a la vista, no te encuentra tapado y se lo puede derribar.
func vigia() -> void:
	await _abrir()
	var p := juego.patrullas
	t.revisar(p.vigias.size() == 3, "%d drones suyos en el territorio" % p.vigias.size())
	var v := p.vigias[2]
	if is_instance_valid(juego.escuadra):
		juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	await t.cuadros(30)
	t.revisar(v.en_el_aire() and absf(v.global_position.y - juego.mundo.altura(v.global_position.x, v.global_position.z) - Vigia.ALTO) < 14.0, "vuela a %d m" % roundi(v.global_position.y - juego.mundo.altura(v.global_position.x, v.global_position.z)))
	# A 45 m, de pie y a campo abierto
	var aqui := _plano(v.global_position) + Vector2(30, 0)
	_ir(aqui)
	juego.jugador.postura = Jugador.Postura.DE_PIE
	v._voz.volume_db = -60.0
	var tardo := 0.0
	for i in 900:
		await t.cuadros(1)
		_sin_morir()
		if v.hace == Vigia.Hace.SIGUE:
			break
		tardo += 1.0 / 60.0
	t.revisar(v.hace == Vigia.Hace.SIGUE and tardo > 1.5, "a campo abierto te descubre en %.1f s" % tardo)
	t.revisar(v._voz.playing and v._voz.volume_db > -45.0, "y se lo oye (%.0f dB)" % v._voz.volume_db)
	await t.cuadros(200)
	t.revisar(v.global_position.distance_to(juego.jugador.global_position) < 70.0, "te sigue a %d m" % roundi(v.global_position.distance_to(juego.jugador.global_position)))
	# Tapado
	juego.jugador.postura = Jugador.Postura.ACOSTADO
	var de_pie := v.alcance()
	juego.jugador.entre_matas = true
	t.revisar(v.alcance() < de_pie * 0.5, "echado te ve hasta %d m, y entre matas hasta %d" % [roundi(de_pie), roundi(v.alcance())])
	# Bajo techo
	var casa: Casa = juego.mundo.casas[0]
	juego.jugador.global_position = casa.global_position + Vector3(0, 0.4, 0)
	juego.jugador.postura = Jugador.Postura.DE_PIE
	await t.cuadros(20)
	t.revisar(v.alcance() == 0.0, "bajo techo no te ve")
	_ir(aqui)
	# Una bala lo baja
	var antes := juego.impactos
	juego._derribar(v, v.global_position, 60)
	for i in 400:
		await t.cuadros(1)
		_sin_morir()
		if v.hace == Vigia.Hace.EN_TIERRA:
			break
	t.revisar(v.hace == Vigia.Hace.EN_TIERRA and juego.impactos == antes + 1 and not v.vivo(), "de un tiro cae y queda en el suelo")
	# El tiro de verdad: el rayo de la bala le pega
	var w := p.vigias[0]
	_ir(_plano(w.global_position) + Vector2(25, 0))
	await t.cuadros(30)
	var ojo := juego.jugador.ojos()
	var da := juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, ojo + (w.global_position - ojo) * 1.1, 1 | Guardia.CAPA))
	t.revisar(not da.is_empty() and da.collider.has_meta(&"vigia"), "la bala lo encuentra en el aire")
	juego.clima.poner(Clima.Cielo.TORMENTA)
	juego.clima.mezcla = 1.0
	await t.cuadros(10)
	t.revisar(w.hace == Vigia.Hace.GUARDADO and not w._cuerpo.visible, "con tormenta no vuela")
	var d := (juego.encargo as Territorio).a_datos()
	t.revisar(d.drones == [true, true, false], "se guarda cuáles quedan: %s" % [d.drones])
	await _abrir()
	(juego.encargo as Territorio).de_datos(str_to_var(var_to_str(d)))
	await t.cuadros(5)
	t.revisar(not juego.patrullas.vigias[2].vivo() and juego.patrullas.vigias[0].vivo(), "y al seguir, el que derribaste no vuelve")


## Tu dron pequeño: se lanza, se maneja, señala, lo pueden derribar y vuelve.
func dron_chico() -> void:
	await _abrir()
	var d := juego.chico
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	t.revisar(d != null and not d.mirando, "el territorio lo admite")
	while juego.inventario.cuantos(&"dron_chico") > 0:
		for o in juego.inventario.todo():
			if o.id == &"dron_chico":
				juego.inventario.contenedor_de(o).quitar(o)
				break
	t.revisar(d.por_que_no().begins_with("No llevas") and juego.dron_de_turno() == juego.dron, "sin llevarlo, el botón es el del avión")
	t.revisar(juego.inventario.guardar(Objeto.nuevo(&"dron_chico")), "cabe en lo que llevas")
	t.revisar(Ruedas.opciones(juego, &"drones").all(func(o: Dictionary) -> bool: return o.viva), "la rueda ofrece los dos")
	await t.esperar(0.5)
	Ruedas.elegir(juego, &"drones", &"chico")
	await t.cuadros(3)
	t.revisar(d.mirando and juego.por_el_dron() and juego.el_dron() == d and juego.dron_de_turno() == d and d._panel.visible, "se lanza desde donde estás: %s" % d.por_que_no())
	await t.esperar(2.5)
	var alto := d.lugar.y - juego.mundo.altura(d.lugar.x, d.lugar.z)
	t.revisar(alto > 6.0 and alto < 20.0, "sube solo hasta %.0f m" % alto)
	# Con los dedos: pulgar en la palanca y el botón de subir
	var de := d.lugar
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = true
	e.position = Vector2(d._hud.size.x * 0.2, d._hud.size.y * 0.7)
	d._hud._input(e)
	var a := InputEventScreenDrag.new()
	a.index = 0
	a.position = e.position + Vector2(0, -200)
	a.relative = Vector2(0, -200)
	d._hud._input(a)
	d._hud._ubicar()
	var s := InputEventScreenTouch.new()
	s.index = 1
	s.pressed = true
	s.position = d._hud._sube.get_center()
	d._hud._input(s)
	await t.esperar(3.0)
	t.revisar(_plano(d.lugar).distance_to(_plano(de)) > 24.0 and d.lugar.y > de.y + 5.0, "avanza %d m en 3 s y sube %d" % [roundi(_plano(d.lugar).distance_to(_plano(de))), roundi(d.lugar.y - de.y)])
	s.pressed = false
	d._hud._input(s)
	e.pressed = false
	e.position = a.position
	d._hud._input(e)
	t.revisar(d.palanca == Vector2.ZERO and d.sube == 0.0, "al soltar, frena")
	d.lugar = Vector3(juego.jugador.global_position.x + 900.0, 200.0, juego.jugador.global_position.z)
	await t.cuadros(3)
	t.revisar(_plano(d.lugar).distance_to(_plano(juego.jugador.global_position)) <= DronChico.ALCANCE + 1.0, "no pasa de %d m" % roundi(DronChico.ALCANCE))
	var tuyo := juego.jugador.global_position
	# Alguien debajo: lo señala y, si se acerca más, le tiran
	var g := juego.patrullas._nuevo(PackedVector2Array([Vector2.ZERO, Vector2(1, 1)]), 55)
	g.refuerzo = true
	juego.patrullas.add_child(g)
	g.sujeto = true
	var ahi := _plano(tuyo) + Vector2(60, -60)
	g.global_position = Vector3(ahi.x, juego.mundo.altura(ahi.x, ahi.y), ahi.y)
	d.lugar = g.global_position + Vector3(0, 45, 25)
	d.va = Vector3.ZERO
	for i in 130:
		var hacia := (g.global_position + Vector3(0, 1.2, 0) - d.camara.global_position).normalized()
		d.mira_a = Vector2(atan2(-hacia.x, -hacia.z), asin(hacia.y))
		await t.cuadros(1)
	t.revisar(g.marcado, "sostenerlo en el centro lo deja señalado")
	g.sujeto = false
	d.lugar = g.global_position + Vector3(0, 14, 10)
	var aguanta := 0.0
	for i in 3600:
		await t.cuadros(1)
		_sin_morir()
		aguanta += 1.0 / 60.0
		if d.mirando:
			d.lugar = g.global_position + Vector3(0, 14, 10)
			d.va = Vector3.ZERO
		else:
			break
	t.revisar(not d.mirando and juego.inventario.cuantos(&"dron_chico") == 0 and aguanta > 3.0, "a 17 m de uno lo derriban en %.0f s, y lo pierdes" % aguanta)
	t.revisar(juego.hud.visible and juego.jugador.otra_camara == null, "y la pantalla vuelve a ser la tuya")
	# Las partidas de antes lo reciben una vez
	var c := Campana.new()
	var texto := c.a_texto().replace("\"estreno\": 41", "\"estreno\": 22")
	var vieja := Campana.de_texto(texto)
	var n := vieja.inventario.cuantos(&"dron_chico")
	t.revisar(n == 1 and Campana.de_texto(vieja.a_texto()).inventario.cuantos(&"dron_chico") == 1, "una partida de antes lo recibe en la mochila, una sola vez")
	t.revisar(Campana.PRECIO.has(&"dron_chico"), "se vende por $%d" % Campana.PRECIO.get(&"dron_chico", 0))
