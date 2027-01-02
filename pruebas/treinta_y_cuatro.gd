class_name TreintaYCuatro
extends RefCounted
## Pruebas de la 0.34.0: el territorio abierto, sus sectores y los enemigos que duermen lejos.

var t: Object           ## pruebas/probar.gd
var juego: Principal


func _init(de: Object) -> void:
	t = de


func _abrir() -> Territorio:
	await Diecinueve.new(t)._abrir(&"territorio")
	juego = t.juego
	juego.clima.fijo = true
	Ajustes.primera = true
	await t.esperar(0.3)
	return juego.encargo as Territorio


func _ir(p: Vector2, a := Vector2.INF) -> void:
	juego.jugador.global_position = Vector3(p.x, juego.mundo.altura(p.x, p.y) + 0.3, p.y)
	juego.jugador.velocity = Vector3.ZERO
	if a != Vector2.INF:
		juego.jugador.mirar_a(Vector3(a.x, juego.mundo.altura(a.x, a.y) + 1.2, a.y))


func _fuera_la_escuadra() -> void:
	if is_instance_valid(juego.escuadra):
		juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
		juego.escuadra.global_position.y = -500.0
	juego.vida.salud = 100.0


## Espera a que no quede ningún sector a medias.
func _cargar(segundos := 8.0) -> void:
	var s := juego.mundo.abierto.sectores
	for i in int(segundos * 60.0):
		await t.cuadros(1)
		if i > 12 and s.hay.values().all(func(x: Sectores.Sector) -> bool: return x.va == Sectores.Va.PUESTO):
			return


## El mapa: lo que se pisa es lo que choca, los puestos son llanos, los caminos llegan y los muros en ruinas ven su puesto.
func territorio_mapa() -> void:
	var e := await _abrir()
	var m := juego.mundo
	var espacio := juego.get_world_3d().direct_space_state
	t.revisar(m.abierto != null and m.selva == null and not m.nevado and e != null, "se arma el territorio abierto")
	var peor := 0.0
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	for i in 400:
		var x := azar.randf_range(-1180, 1180)
		var z := azar.randf_range(-1180, 1180)
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 700, z), Vector3(x, -50, z), 1)
		var toca := espacio.intersect_ray(q)
		if toca.is_empty():
			peor = 999.0
		elif (toca.position as Vector3).y < m.altura(x, z) + 0.3:
			peor = maxf(peor, absf((toca.position as Vector3).y - m.altura(x, z)))
	t.revisar(peor < 0.02, "el suelo que choca es el que dice el relieve (error %.3f m en 400 puntos)" % peor)
	for s: Array in Abierto.SITIOS:
		var c: Vector2 = s[2]
		var lomo := 0.0
		for k in 12:
			var p := c + Vector2.from_angle(TAU * k / 12.0) * (s[3] as float) * 0.7
			lomo = maxf(lomo, absf(m.altura(p.x, p.y) - m.altura(c.x, c.y)))
		t.revisar(lomo < 7.0, "%s: desnivel de %.1f m" % [s[1], lomo])
	var malo := 0.0
	var largo := 0.0
	for c in Abierto.caminos():
		for i in c.size() - 1:
			var d := c[i].distance_to(c[i + 1])
			largo += d
			malo = maxf(malo, absf(m.altura(c[i].x, c[i].y) - m.altura(c[i + 1].x, c[i + 1].y)) / maxf(d, 1.0))
	t.revisar(malo < 0.42, "los caminos suman %.1f km y su cuesta más dura es de %.0f %%" % [largo / 1000.0, malo * 100.0])
	# Las de tiro largo se prueban una por una, con su gente, en la parte `tiro_largo`
	var ven := 0
	var cortas: Array = m.ruinas.filter(func(r: Ruina) -> bool: return (Abierto.RUINAS[m.ruinas.find(r)][0] as Vector2).distance_to(Abierto.RUINAS[m.ruinas.find(r)][1]) <= Abierto.LARGO)
	for r: Ruina in cortas:
		var tr := r.troneras[0]
		var a: Vector2 = Abierto.RUINAS[m.ruinas.find(r)][1]
		var ojo := tr.centro + Vector3(tr.sale.x, 0, tr.sale.y) * 0.6 + Vector3(0, 1.35, 0)
		var antes := ven
		for k in 9:
			var p := a + (Vector2.ZERO if k == 8 else Vector2.from_angle(TAU * k / 8.0) * 24.0)
			var hacia := Vector3(p.x, m.altura(p.x, p.y) + 1.5, p.y)
			var q := PhysicsRayQueryParameters3D.create(ojo, hacia, 1)
			if espacio.intersect_ray(q).is_empty():
				ven += 1
				break
		if ven == antes:
			print("        no lo ve: ", Abierto.RUINAS[m.ruinas.find(r)], " ", r.nombre if "nombre" in r else "")
	t.revisar(ven >= cortas.size() - 1, "%d de %d ruinas ven su puesto desde el boquete" % [ven, cortas.size()])
	for c in Abierto.CLAROS:
		var q := PhysicsShapeQueryParameters3D.new()
		var cil := CylinderShape3D.new()
		cil.radius = 8.0
		cil.height = 3.0
		q.shape = cil
		q.collision_mask = 1
		q.transform = Transform3D(Basis(), Vector3(c.x, m.altura(c.x, c.y) + 3.4, c.y))
		t.revisar(espacio.intersect_shape(q, 1).is_empty(), "en el claro (%d, %d) cabe el helicóptero" % [c.x, c.y])
	juego.jugador.global_position = Vector3(5000, 50, 5000)
	await t.cuadros(3)
	t.revisar(absf(juego.jugador.position.x) <= Abierto.BORDE and absf(juego.jugador.position.z) <= Abierto.BORDE, "no se sale del territorio")


## Los sectores entran y salen, ninguno a medias, y lo lejano no desaparece.
func territorio_sectores() -> void:
	await _abrir()
	_fuera_la_escuadra()
	juego.patrullas.retirar()
	var s := juego.mundo.abierto.sectores
	var n := s.hay.size()
	t.revisar(n >= 4 and n <= 12 and s.hay.values().all(func(x: Sectores.Sector) -> bool: return x.va == Sectores.Va.PUESTO), "se empieza con %d sectores puestos, de cien" % n)
	t.revisar(s._fotos.size() >= 95 and s._fotos.values().all(func(f: MultiMeshInstance3D) -> bool: return f.visible), "los árboles de todos los sectores se ven de lejos")
	# Cruzar el mapa a pie, a saltos cortos
	s.peor = 0.0
	var antes := s.cargados
	var mas := 0
	for i in 45:
		_ir(Vector2(-420, 1005).lerp(Vector2(150, 50), i / 45.0))
		await t.cuadros(16)
		mas = maxi(mas, s.hay.size())
	await _cargar()
	var yo := juego.jugador.global_position
	t.revisar(Sectores._alrededor(yo, 150.0).all(func(c: Vector2i) -> bool: return s.puesto(c)), "al llegar está todo lo de alrededor")
	t.revisar(mas <= 26, "nunca hubo más de %d sectores a la vez; entraron %d" % [mas, s.cargados - antes])
	t.revisar(s.peor < 30.0, "el paso más largo al poner un sector tardó %.1f ms (en esta computadora)" % s.peor)
	await t.esperar(11.0)
	t.revisar(not s.hay.has(Abierto.en_que_sector(-420, 1005)), "el de la llegada ya salió")
	t.revisar(s.hay.size() <= 12, "quedan %d" % s.hay.size())
	# Los choques: un tronco cercano choca, y los de un sector que salió, no
	var espacio := juego.get_world_3d().direct_space_state
	var d: SectorDatos = load(Abierto.ARCHIVO % [5, 5])
	var tr := d.troncos
	var toca := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(tr[0] - 2, tr[1] + 1, tr[2]), Vector3(tr[0] + 2, tr[1] + 1, tr[2]), 1))
	t.revisar(not toca.is_empty(), "los troncos de aquí paran una bala")
	t.revisar(juego.mundo.hay_maleza(Vector3(d.tapan[0] * 2.0 + 1.0, 0, d.tapan[1] * 2.0 + 1.0)), "el pasto alto de aquí esconde")
	var otro: SectorDatos = load(Abierto.ARCHIVO % [0, 0])
	t.revisar(not juego.mundo.hay_maleza(Vector3(otro.tapan[0] * 2.0 + 1.0, 0, otro.tapan[1] * 2.0 + 1.0)), "y el de lejos no pesa en memoria")
	# Con la mira se carga lo que miras
	_ir(Vector2(-161, 238), Vector2(400, -540))
	juego.jugador.cambiar_vista(Jugador.Vista.MIRA)
	juego.mundo.ver_detalle_lejano(true)
	await t.cuadros(6)
	var mira := Abierto.punto_mirado(juego)
	await _cargar()
	var c := Abierto.en_que_sector(mira.x, mira.z)
	t.revisar(mira != Vector3.INF and s.puesto(c), "con la mira se carga el sector que miras, a %.0f m" % mira.distance_to(juego.jugador.global_position))
	t.revisar(not s._fotos[c].visible, "y sus árboles se ven enteros")
	var lejos: Array = s._fotos.keys().filter(func(q: Vector2i) -> bool: return not s.hay.has(q))
	t.revisar(lejos.size() > 60 and lejos.all(func(q: Vector2i) -> bool: return s._fotos[q].visible and s._fotos[q].material_override == s._lejanas), "en los otros %d queda la foto, también con lente" % lejos.size())
	# Una casa conserva lo que le hiciste
	_ir(Abierto.donde(&"molino") + Vector2(16, 22))
	juego.jugador.cambiar_vista(Jugador.Vista.VALLE)
	juego.mundo.ver_detalle_lejano(false)
	await _cargar()
	var casa: Casa = juego.mundo.casas.filter(func(h: Casa) -> bool: return Vector2(h.position.x, h.position.z).distance_to(Abierto.donde(&"molino")) < 40.0)[0]
	casa.mover_puerta(true, true)
	var muros := casa._muros.panos.size()
	_ir(Vector2(-420, 1005))
	await _cargar()
	await t.esperar(10.0)
	t.revisar(casa.get_parent() == null and not casa in juego.mundo.casas and (s._siluetas[casa][0] as Node3D).visible and not (s._siluetas[casa][1] as CollisionShape3D).disabled, "lejos queda la silueta de la casa, que también para las balas")
	_ir(Abierto.donde(&"molino") + Vector2(16, 22))
	await _cargar()
	t.revisar(casa.get_parent() != null and casa.abierta and casa._muros.panos.size() == muros and not (s._siluetas[casa][0] as Node3D).visible, "al volver es la misma casa, con la puerta como la dejaste")


## Dormidos: cuántos despiertan, cuándo, y que nada se pierda al volver a dormir.
func territorio_dormidos() -> void:
	await _abrir()
	_fuera_la_escuadra()
	Ajustes.graficos = 0
	var d := juego.patrullas.dormidos
	t.revisar(d.fichas.size() == 125, "%d enemigos en el territorio" % d.fichas.size())
	t.revisar(d.despiertos() == 0 and juego.patrullas.guardias.all(func(g: Guardia) -> bool: return g.a_bordo != null), "al bajar, a medio kilómetro del primer puesto, todos duermen")
	# Caminan sobre el terreno
	var antes := d.fichas.map(func(f: Dormidos.Ficha) -> Vector3: return f.p)
	await t.esperar(12.0)
	var movidos := 0
	var hundido := 0.0
	for i in d.fichas.size():
		movidos += 1 if d.fichas[i].p.distance_to(antes[i]) > 2.0 else 0
		hundido = maxf(hundido, absf(d.fichas[i].p.y - juego.mundo.altura(d.fichas[i].p.x, d.fichas[i].p.z)))
	t.revisar(movidos > 70 and hundido < 0.01, "%d siguieron su ronda dormidos, pisando el suelo" % movidos)
	# De cerca
	_ir(Vector2(-260, 860), Vector2(-260, 520))
	await _cargar()
	await t.esperar(1.0)
	var cerca := d.fichas.filter(func(f: Dormidos.Ficha) -> bool: return f.p.distance_to(juego.jugador.global_position) < Dormidos.DESPIERTA - 8.0)
	t.revisar(not cerca.is_empty() and cerca.all(func(f: Dormidos.Ficha) -> bool: return f.despierto), "a menos de 420 m están los %d despiertos" % cerca.size())
	# Con la mira, a más de un kilómetro
	_ir(Vector2(-190, 10), Vector2(-190, -650))
	await t.esperar(1.0)
	var f0: Dormidos.Ficha = null
	for f in d.fichas:
		var l := f.p.distance_to(juego.jugador.global_position)
		if f.sitio == &"fuerte" and not f.despierto and l > 620.0:
			f0 = f
	juego.jugador.cambiar_vista(Jugador.Vista.MIRA)
	var tardo := 0
	for i in 40:
		juego.jugador.mirar_a(f0.p + Vector3(0, 1.1, 0))
		await t.cuadros(1)
		tardo = i + 1
		if f0.despierto:
			break
	t.revisar(f0.despierto and f0.guardia.is_inside_tree() and tardo <= 12, "en la mira, a %.0f m, despierta en %d cuadros" % [f0.p.distance_to(juego.jugador.global_position), tardo])
	for i in 60 * 13:
		juego.jugador.mirar_a(f0.guardia.position + Vector3(0, 1.1, 0))
		await t.cuadros(1)
		if not f0.despierto:
			break
	t.revisar(f0.despierto, "mientras lo apuntas no se duerme ni desaparece")
	t.revisar(d.despiertos() <= d.tope(), "despiertos: %d de %d que caben" % [d.despiertos(), d.tope()])
	# Lo que le pasó se conserva
	var g := f0.guardia
	g.vida = 41.0
	g.pierna_mal = true
	g.marcado = true
	juego.jugador.cambiar_vista(Jugador.Vista.VALLE)
	juego.jugador.mirar_a(Vector3(-1200, 100, 0))
	await t.esperar(14.0)
	t.revisar(not f0.despierto and not g.is_inside_tree() and not g in juego.patrullas.guardias, "al dejar de mirarlo vuelve a dormir")
	t.revisar(d.marcados().size() >= 1, "el mapa sigue enseñando al que marcaste")
	d.despertar(f0)
	t.revisar(f0.guardia == g and is_equal_approx(g.vida, 41.0) and g.pierna_mal and g.marcado, "al despertar es el mismo: herido y marcado")
	# En medio de la aldea, con la alarma dada
	_ir(Vector2(150, 50))
	juego.jugador.cambiar_vista(Jugador.Vista.VALLE)
	for i in 90:
		juego.vida.salud = 100.0
		await t.cuadros(1)
	t.revisar(d.despiertos() <= 22, "en calidad baja, %d despiertos como mucho 22" % d.despiertos())
	juego.patrullas.retirar()
	await t.cuadros(3)
	t.revisar(juego.patrullas.dormidos == null, "se van todos sin dejar nada colgado")


## El dron despierta a los que enseña, y un tiro a los que lo oyen.
func territorio_ruido() -> void:
	await _abrir()
	_fuera_la_escuadra()
	var d := juego.patrullas.dormidos
	var e := juego.encargo as Territorio
	e.elegir(&"antena")
	t.revisar(Abierto.destino == Abierto.donde(&"antena"), "puedes elegir a cuál ir")
	for i in 60 * 24:
		await t.cuadros(1)
		if juego.dron.centro.distance_to(Abierto.destino) < 1.0:
			break
	t.revisar(juego.dron.centro.distance_to(Abierto.destino) < 1.0, "el dron vuela hasta ese puesto")
	juego.dron.paso = 0
	juego.dron.mirar(true)
	await t.esperar(1.5)
	var ahi := d.fichas.filter(func(f: Dormidos.Ficha) -> bool: return f.sitio == &"antena")
	var ven := ahi.filter(func(f: Dormidos.Ficha) -> bool: return f.despierto)
	t.revisar(juego.dron.mirando and ven.size() >= 5, "en su cámara despiertan %d de %d" % [ven.size(), ahi.size()])
	juego.dron.mirar(false)
	await t.cuadros(3)
	# Un tiro a 560 m del retén
	_ir(Vector2(-260, 1060))
	await t.esperar(13.0)
	var lugar := juego.jugador.global_position
	var oyen := d.fichas.filter(func(f: Dormidos.Ficha) -> bool: return not f.despierto and f.p.distance_to(lugar) < 600.0)
	juego.patrullas.se_oyo_un_tiro(lugar)
	await t.esperar(1.0)
	t.revisar(oyen.size() >= 3 and oyen.all(func(f: Dormidos.Ficha) -> bool: return f.despierto and f.guardia.sospecha > 35.0), "un tiro despierta a los %d que lo oyen, y van a ver" % oyen.size())
	await t.esperar(14.0)
	t.revisar(oyen.any(func(f: Dormidos.Ficha) -> bool: return f.despierto and f.guardia.estado != Guardia.Estado.PATRULLA), "mientras te buscan no vuelven a dormir")


## Limpiar, cobrar e irse.
func territorio_encargo() -> void:
	var e := await _abrir()
	_fuera_la_escuadra()
	var d := juego.patrullas.dormidos
	t.revisar(Operaciones.terreno(&"territorio") == &"abierto" and Operaciones.mapa(&"territorio") == &"valle", "es otra cara del valle")
	t.revisar(e.avance() == [0, 10, "puestos limpios"] and not Operaciones.cumplida(&"territorio", juego), "empieza en 0 de 10 y todavía no puedes irte cobrando")
	t.revisar(juego._guia().begins_with("Retén del cruce: a "), "la guía dice a dónde y a cuánto: %s" % juego._guia())
	t.revisar(juego.puede_marchar(), "lejos de todos se puede adelantar el tiempo")
	_ir(Vector2(-260, 700))
	await _cargar()
	await t.esperar(0.6)
	var ahi := d.fichas.filter(func(f: Dormidos.Ficha) -> bool: return f.sitio == &"reten")
	t.revisar(ahi.size() == 8, "el retén tiene 8")
	for f: Dormidos.Ficha in ahi.slice(0, 7):
		if not f.despierto:
			d.despertar(f)
		f.guardia.caer()
	await t.esperar(1.0)
	t.revisar(e.limpios == ([&"reten"] as Array[StringName]), "con uno solo en pie el puesto cuenta como limpio")
	t.revisar((ahi[7].guardia == null or ahi[7].guardia.estado == Guardia.Estado.HUYE) and juego.caidos() == 7, "y ese huye; van %d abatidos" % juego.caidos())
	t.revisar(Operaciones.cumplida(&"territorio", juego) and Operaciones.pago(&"territorio", juego) == roundi(5000 * Dificultad.de("paga")), "ya puedes irte: pagan %d" % Operaciones.pago(&"territorio", juego))
	t.revisar(Abierto.destino != Abierto.donde(&"reten"), "la guía pasa al siguiente puesto")
	for c in Abierto.CLAROS:
		_ir(c + Vector2(20, 0))
		await t.esperar(0.7)
		t.revisar(Abierto.recoge == c and juego.en_salida() and juego.paso_de_salida() == &"llamar", "desde el claro (%d, %d) se puede llamar al helicóptero" % [c.x, c.y])
	juego.llamar_helicoptero()
	await t.cuadros(3)
	t.revisar(is_instance_valid(juego.recogida) and Vector2(juego.recogida.lugar.x, juego.recogida.lugar.z) == Abierto.CLAROS[4], "baja en ese claro")
	_ir(Vector2(-420, 1005))
	await t.esperar(0.8)
	t.revisar(Abierto.recoge == Abierto.CLAROS[4], "y no cambia de sitio si te alejas")
	# Guardar y volver
	var antes := juego.campana.presupuesto
	juego.volver_a_base(true)
	await t.cuadros(20)
	juego = t.current_scene as Principal
	t.revisar(Principal.campana.presupuesto - antes >= roundi(5000 * Dificultad.de("paga")) and not Abierto.puesto, "de vuelta en la base, con la paga y con el mapa de siempre")
	var c2 := Campana.de_texto(Principal.campana.a_texto())
	t.revisar(c2.presupuesto == Principal.campana.presupuesto, "la partida se guarda y se lee")
