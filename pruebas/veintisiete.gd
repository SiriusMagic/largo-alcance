class_name Veintisiete
extends RefCounted
## Las pruebas de la 0.27.0: las ruinas, la sombra y el fogonazo, el bípode en la repisa, el cañón tapado, los Escombros y el mapa del mundo.
##   godot --headless --path . --fixed-fps 60 -s pruebas/probar.gd -- ruinas ruinas_nieve ruinas_selva sombra repisa escombros mapa_mundo mapa_dedos

var t: Object
var juego: Principal


func _init(de: Object) -> void:
	t = de
	juego = t.juego


func abrir(op: StringName, base := false, cambia := Callable()) -> void:
	await Diecinueve.new(t)._abrir(op, base, func(c: Campana) -> void:
		c.escuadra = []
		if cambia.is_valid():
			cambia.call(c))
	juego = t.juego


func _sin_guardias() -> void:
	juego.patrullas.set_physics_process(false)
	for g in juego.patrullas.guardias:
		g.position.y -= 400.0
		g.set_physics_process(false)


## Detrás de ese boquete, a `hondo` metros, en esa postura.
func _tras(b: Ruina.Tronera, hondo: float, postura: int, espera := 0.35) -> void:
	var j := juego.jugador
	j.global_position = b.centro - Vector3(b.sale.x, 0, b.sale.y) * hondo + Vector3(0, 0.05, 0)
	j.velocity = Vector3.ZERO
	j.postura = postura as Jugador.Postura
	j.guinada = atan2(-b.sale.x, -b.sale.y)
	j.cabeceo = 0.0
	await t.esperar(espera)


# --- Las ruinas -------------------------------------------------------------------------------------------

func ruinas() -> void:
	await abrir(&"escombros")
	await _repasar(21)
	# Desde las de alrededor se ve el caserío
	var ven := 0
	var son := 0
	for i in 7:
		var b := juego.mundo.ruinas[i].troneras[-1]
		var ojo := b.centro - Vector3(b.sale.x, 0, b.sale.y) * 1.3 + Vector3.UP * (b.repisa + Cobijo.ALZA)
		for d: Vector2 in [Vector2(0, 0), Vector2(47, 0), Vector2(-47, 0), Vector2(0, 45), Vector2(0, -45), Vector2(30, 30)]:
			var p := Operaciones.CASERIO + d
			var a := Vector3(p.x, juego.mundo.altura(p.x, p.y) + 1.5, p.y)
			var golpe := juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, a, 1))
			son += 1
			ven += 1 if golpe.is_empty() or golpe.position.distance_to(a) < 12.0 else 0
	t.revisar(ven >= son * 0.6, "desde las siete de alrededor se ve el caserío: %d de %d puntos" % [ven, son])


func ruinas_nieve() -> void:
	await abrir(&"nieve_puesto")
	await _repasar(4)


func ruinas_selva() -> void:
	await abrir(&"selva_rio")
	await _repasar(3)


func _repasar(cuantas: int) -> void:
	_sin_guardias()
	var m := juego.mundo
	t.revisar(m.ruinas.size() == cuantas, "hay %d ruinas" % m.ruinas.size())
	var piezas := {}
	for n in m.find_children("*", "MultiMeshInstance3D", true, false):
		if n.has_meta(&"ruina") and not n.get_meta(&"ruina"):
			piezas[(n as MultiMeshInstance3D).multimesh.mesh] = true
	t.revisar(piezas.size() >= 4 and piezas.size() <= 5, "hechas con %d piezas que se repiten" % piezas.size())
	var firmes := 0
	var troneras := 0
	for r: Ruina in m.ruinas:
		for b in r.troneras:
			troneras += 1
			await _tras(b, 1.9, Jugador.Postura.AGACHADO, 0.25)
			if absf(juego.jugador.global_position.y - b.centro.y) < (0.12 if r.forma != &"muro" else 0.45) and juego.cobijo.tronera == b:
				firmes += 1
			else:
				print("        ", r.forma, " en ", r.position.snapped(Vector3.ONE), " pisa en ", r.to_local(juego.jugador.global_position).snapped(Vector3.ONE * 0.1))
	t.revisar(firmes == troneras, "en las %d troneras se pisa firme (%d)" % [troneras, firmes])
	# Se entra caminando desde atrás, por donde quedó el paso
	var entra := 0
	var cerradas := 0
	for r: Ruina in m.ruinas:
		if r.forma == &"muro":
			continue
		cerradas += 1
		var j := juego.jugador
		var pasa := -0.95 if r.forma != &"torre" else 0.95
		if r.forma == &"doble":
			pasa = 0.6
		var de := r.to_global(Vector3(pasa, 0, -5.5))
		j.global_position = Vector3(de.x, m.altura(de.x, de.z) + 0.1, de.z)
		j.postura = Jugador.Postura.DE_PIE
		j.velocity = Vector3.ZERO
		var va := r.global_basis.z
		for k in 130:
			j.velocity.x = va.x * 3.0
			j.velocity.z = va.z * 3.0
			j.move_and_slide()
			await t.physics_frame
		var l := r.to_local(j.global_position)
		if l.z > -1.2 and absf(l.y) < 0.4:
			entra += 1
		else:
			print("        ", r.forma, " en ", r.position.snapped(Vector3.ONE), " quedó en ", l.snapped(Vector3.ONE * 0.1))
	t.revisar(entra == cerradas, "a las %d con cuarto se entra caminando (%d)" % [cerradas, entra])


# --- Lo que esconde la sombra --------------------------------------------------------------------------------

func sombra() -> void:
	await abrir(&"escombros")
	_sin_guardias()
	var c := juego.cobijo
	var b := juego.mundo.ruinas[3].troneras[0]
	var salio: Array = []
	for d: float in [-1.2, 0.86, 1.0, 1.9, 2.95]:
		await _tras(b, d, Jugador.Postura.DE_PIE, 0.3)
		salio.append([c.en, c.bono, c.tapa_fogonazo])
	t.revisar(salio[0][0] == Cobijo.En.NADA and salio[0][1] == 0.0, "delante del muro no hay ayuda")
	t.revisar(salio[1][0] == Cobijo.En.ASOMADO and is_equal_approx(salio[1][1], 0.08) and not salio[1][2], "con el cañón asomado: +8 % y el fogonazo se ve")
	t.revisar(salio[2][0] == Cobijo.En.ADENTRO and is_equal_approx(salio[2][1], 0.25), "a un metro: +25 %")
	t.revisar(salio[3][0] == Cobijo.En.SOMBRA and is_equal_approx(salio[3][1], 0.45) and salio[3][2], "a 1,9 m, en la sombra: +45 % y sin fogonazo")
	t.revisar(salio[4][0] == Cobijo.En.ADENTRO, "más atrás vuelve a bajar")
	# Lo que ve un guardia de frente, y uno de atrás
	var g := juego.patrullas.guardias[0]
	var mide := func(lado: float) -> float:
		g.global_position = b.centro + Vector3(b.sale.x, 0, b.sale.y) * lado
		return g._limite(0.0)
	await _tras(b, 1.9, Jugador.Postura.DE_PIE)
	var tapado: float = mide.call(120.0)
	var atras: float = mide.call(-120.0)
	await _tras(b, 0.86, Jugador.Postura.DE_PIE)
	var asomado: float = mide.call(120.0)
	t.revisar(tapado < asomado * 0.65, "de frente te ven a %.0f m en la sombra y a %.0f asomado" % [tapado, asomado])
	t.revisar(atras > tapado * 1.4, "por atrás no tapa: %.0f m" % atras)
	# El fogonazo
	var brillo := func(d: float) -> float:
		await _tras(b, d, Jugador.Postura.DE_PIE, 2.5)
		juego.recarga = 0.0
		juego.disparar()
		return juego.exposicion._fogonazo
	var afuera: float = await brillo.call(0.86)
	juego.inventario.puesto.completar()
	var dentro: float = await brillo.call(1.9)
	t.revisar(afuera > 0.4 and dentro < 0.1, "el fogonazo te delata %.2f asomado y %.2f en la sombra" % [afuera, dentro])


# --- El bípode y el cañón ---------------------------------------------------------------------------------------

func repisa() -> void:
	await abrir(&"escombros")
	_sin_guardias()
	juego.empunar(&"rifle")
	await t.esperar(1.5)
	var c := juego.cobijo
	var j := juego.jugador
	var inv := juego.inventario
	if inv.puesto.bipode == &"":
		inv.puesto.bipode = &"bipode"
	var alta := juego.mundo.ruinas[3].troneras[0]
	var baja := juego.mundo.ruinas[2].troneras[0]
	await _tras(alta, 1.35, Jugador.Postura.DE_PIE, 0.6)
	t.revisar(not c.apoyado, "de pie no se apoya")
	await _tras(alta, 1.35, Jugador.Postura.AGACHADO, 0.8)
	t.revisar(c.apoyado, "agachado frente a la repisa de un metro, el bípode se apoya solo")
	var alto := j.ojos().y - alta.centro.y
	t.revisar(absf(alto - alta.repisa - Cobijo.ALZA) < 0.06, "los ojos quedan a %.2f m, encima de la repisa" % alto)
	j.guinada += PI
	await t.esperar(0.4)
	t.revisar(not c.apoyado, "de espaldas a la repisa se suelta")
	await _tras(baja, 1.35, Jugador.Postura.AGACHADO, 0.8)
	t.revisar(not c.apoyado, "agachado frente a la baja, no")
	await _tras(baja, 1.35, Jugador.Postura.ACOSTADO, 0.8)
	t.revisar(c.apoyado, "acostado frente a la de 45 cm, sí")
	var suyo := inv.puesto.bipode
	inv.puesto.bipode = &""
	await t.esperar(0.4)
	t.revisar(not c.apoyado, "sin bípode en el rifle no hay apoyo")
	inv.puesto.bipode = suyo
	# El salto del rifle
	var salta := func(b: Ruina.Tronera, d: float) -> float:
		await _tras(b, d, Jugador.Postura.AGACHADO, 0.6)
		juego._cambiar_vista(Jugador.Vista.MIRA)
		await t.esperar(2.5)
		juego.recarga = 0.0
		juego.disparar()
		return j.golpe_retroceso / j.campo()
	var con: float = await salta.call(alta, 1.35)
	var sin: float = await salta.call(alta, 2.7)
	t.revisar(con < sin * 0.5, "apoyado salta %.3f y suelto %.3f" % [con, sin])
	# El cañón
	inv.puesto.completar()
	await _tras(alta, 1.35, Jugador.Postura.AGACHADO, 1.0)
	juego._cambiar_vista(Jugador.Vista.MIRA)
	await t.esperar(0.5)
	t.revisar(not c.bloqueado, "derecho, el tiro sale limpio")
	var hallo := INF
	for k in 60:
		j.cabeceo = -0.02 - k * 0.004
		if not c.canon_tapado(j.ojos(), j.direccion(), juego.hacia_el_tiro()).is_empty():
			hallo = j.cabeceo
			break
	t.revisar(hallo < 0.0, "bajando la mira, el muro tapa el cañón antes que el lente (%.3f)" % hallo)
	await t.esperar(0.4)
	t.revisar(c.bloqueado, "y sale el aviso")
	juego.recarga = 0.0
	var golpes: Array = []
	juego.child_entered_tree.connect(func(n: Node) -> void:
		if n is Bala:
			(n as Bala).choco.connect(func(_b: Variant, _x: Variant = null, _y: Variant = null, _z: Variant = null) -> void: golpes.append((n as Bala).global_position)))
	juego.disparar()
	await t.esperar(0.5)
	t.revisar(golpes.size() == 1 and (golpes[0] as Vector3).distance_to(j.global_position) < 6.0, "la bala se queda en la piedra (%s)" % ["%.1f m" % (golpes[0] as Vector3).distance_to(j.global_position) if not golpes.is_empty() else "no chocó"])


# --- La misión nueva -----------------------------------------------------------------------------------------------

func escombros() -> void:
	# Sale de la base a media tarde y con lluvia: igual se baja al alba y despejado
	var c := Campana.new()
	c.operacion = &"escombros"
	c.minutos = 15 * 60
	c.lluvia = true
	c.escuadra = []
	Principal.campana = c
	Principal.en_base = true
	t.desde_el_mirador = false
	await t._abrir_escena()
	juego = t.juego
	var dice := [Operaciones.minutos(&"escombros", c), Operaciones.cielo(&"escombros", c), Operaciones.sopla(&"escombros", c)]
	juego.desplegar()
	await t._otra_escena()
	juego = t.juego
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = Insercion.SUELTA
	await t.esperar(1.5)
	c = Principal.campana
	t.revisar(absi(c.minutos % 1440 - 390) <= 2 and dice[0] == 390, "se baja a las 06:30: son las %s" % c.texto_hora())
	t.revisar(juego.clima.cielo == dice[1] and dice[1] == Clima.Cielo.DESPEJADO, "despejado, como dice el informe")
	t.revisar(absf(juego.clima.viento().length() - (dice[2] as float)) < 1.0 and absf((dice[2] as float) - 6.0) < 0.05, "viento de %.1f m/s, y ahora %.1f" % [dice[2], juego.clima.viento().length()])
	var baja := Operaciones.bajada(&"escombros")
	t.revisar(absf(baja.distance_to(Operaciones.CASERIO) - 2000.0) < 3.0, "te dejan a %.0f m" % baja.distance_to(Operaciones.CASERIO))
	var todos := juego.patrullas.guardias
	t.revisar(todos.size() == Patrullas.EN_LOS_ESCOMBROS and is_instance_valid(juego.patrullas.camioneta), "%d talibanes y la camioneta" % todos.size())
	var cerca := 0
	for i in 9:
		var r := juego.mundo.ruinas[i].position
		for g in todos:
			cerca += 1 if Vector2(g.position.x - r.x, g.position.z - r.z).distance_to(Vector2.ZERO) < 90.0 else 0
	t.revisar(cerca == 0, "nadie espera dentro de los muros de donde se tira (%d)" % cerca)
	var centinelas := todos.filter(func(g: Guardia) -> bool: return juego.mundo.ruinas.any(func(r: Ruina) -> bool: return r.position.distance_to(g.position) < 3.5))
	t.revisar(centinelas.size() >= 3, "%d vigilan desde adentro del caserío" % centinelas.size())
	var antes := todos.map(func(g: Guardia) -> Vector3: return g.position)
	await t.esperar(6.0)
	var andan := 0
	var hundidos := 0
	for i in todos.size():
		andan += 1 if todos[i].position.distance_to(antes[i]) > 1.0 else 0
		hundidos += 1 if todos[i].position.y < juego.mundo.altura(todos[i].position.x, todos[i].position.z) - 0.4 else 0
	t.revisar(andan >= 12 and hundidos == 0, "%d patrullan" % andan)
	t.revisar(not Operaciones.cumplida(&"escombros", juego), "al llegar no está cumplida")
	for i in 10:
		todos[i].en_pie = false
	t.revisar(Operaciones.cumplida(&"escombros", juego) and Operaciones.pago(&"escombros", juego) == 14500, "con diez abatidos paga $14 500")
	juego.descubierto = true
	t.revisar(Operaciones.pago(&"escombros", juego) == 10150, "y descubierto, el 70 %%: %d" % Operaciones.pago(&"escombros", juego))
	t.revisar(Operaciones.salida(&"escombros") == "Mirador", "se sale por el Mirador")


# --- El mapa del mundo ------------------------------------------------------------------------------------------------

func _mapa() -> PantallaBase:
	await abrir(&"escombros", true)
	juego.base.modal = &""
	await t._pulsar(&"ir_operaciones")
	await t.esperar(0.3)
	return juego.base


func mapa_mundo() -> void:
	var b := await _mapa()
	var p := b.planeta
	t.revisar(b.seccion == &"operaciones" and p._costas != null and p._mundo.get_size() == Vector2(2048, 1024), "OPERACIONES abre el mapa del mundo, de %s" % p._mundo.get_size())
	t.revisar(Operaciones.LISTA.size() == 15 and Operaciones.LISTA.keys().all(func(k: StringName) -> bool: return Operaciones.LUGARES.has(k) and ResourceLoader.exists("res://fondos/sitios/%s.webp" % k)), "las %d misiones tienen lugar y foto" % Operaciones.LISTA.size())
	# No se sale del borde ni se pasa de lejos o de cerca
	var fuera := 0
	for z: float in [0.01, 1.0, 3.0, 400.0]:
		for va: Vector2 in [Vector2(9e5, 9e5), Vector2(-9e5, -9e5), Vector2(9e5, -9e5), Vector2(-9e5, 9e5)]:
			p.poner(Vector2(0.5, 0.5), p.lejos() * z)
			p.mover(va)
			var a := p.a_pantalla(Vector2.ZERO)
			var f := p.a_pantalla(Vector2.ONE)
			fuera += 1 if a.x > 0.5 or a.y > 0.5 or f.x < b.size.x - 0.5 or f.y < b.size.y - 0.5 or p.ancho > MapaMundo.CERCA + 1.0 else 0
	t.revisar(fuera == 0, "el arrastre y el zoom paran en los bordes")
	# Acercar deja quieto lo de abajo del dedo
	p.poner(MapaMundo.de(&"escombros"), p.lejos() * 2.0)
	var dedo := Vector2(700, 500)
	var bajo := p.a_mundo(dedo)
	p.acercar(1.7, dedo)
	t.revisar(p.a_pantalla(bajo).distance_to(dedo) < 1.0, "acercar no corre lo que está bajo los dedos")
	# Al acercar, todas quedan separadas y a la vista
	for lado: StringName in [&"asia", &"sur"]:
		var ids := Operaciones.LISTA.keys().filter(func(k: StringName) -> bool: return Operaciones.sector(k) == lado)
		Principal.campana.operacion = ids[0]
		var suma := Vector2.ZERO
		for k: StringName in ids:
			suma += MapaMundo.de(k)
		p.poner(suma / ids.size(), p.ancho_para(ids))
		var solos := p.pines(ids[0]).filter(func(g: Dictionary) -> bool: return g.ids.size() == 1 and g.ids[0] in ids)
		var dentro := ids.filter(func(k: StringName) -> bool: return Rect2(0, 60, b.size.x - PantallaBase.ANCHO_INFORME, b.size.y - 120).has_point(p.a_pantalla(MapaMundo.de(k))))
		t.revisar(solos.size() == ids.size() - 1 and dentro.size() == ids.size(), "%s: %d pines separados y %d de %d a la vista" % [lado, solos.size() + 1, dentro.size(), ids.size()])
	# El informe dice lo mismo con lo que empieza la misión
	var c := Principal.campana
	c.operacion = &"nieve_puesto"
	c.lluvia = true
	t.revisar(Operaciones.cielo(&"nieve_puesto", c) == Clima.Cielo.NEVADA and Operaciones.gente(&"nieve_puesto") == "32 milicianos" and Operaciones.sector(&"nieve_puesto") == &"asia", "las de nieve, con su clima, en el mismo sector")
	t.revisar(Operaciones.minutos(&"infiltrar", c) == 1380 and Operaciones.momento(1380) == "Noche" and Operaciones.momento(390) == "Alba", "Luna baja, a las 23:00")
	t.revisar(Operaciones.coordenadas(&"escombros") == "33.9391° N, 67.7100° E" and Operaciones.coordenadas(&"selva_rio").ends_with("O"), Operaciones.coordenadas(&"escombros"))


func _toque(b: PantallaBase, abajo: bool, p: Vector2, dedo := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = dedo
	e.pressed = abajo
	e.position = p
	b._input(e)


func _corre(b: PantallaBase, p: Vector2, de: Vector2, dedo := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = dedo
	e.position = p
	e.relative = p - de
	b._input(e)


func mapa_dedos() -> void:
	var b := await _mapa()
	var p := b.planeta
	var c := Principal.campana
	# Un dedo mueve, dos acercan
	var antes := p.a_pantalla(Vector2(0.6, 0.4))
	_toque(b, true, Vector2(600, 500))
	for k in 10:
		_corre(b, Vector2(600 + (k + 1) * 20, 500), Vector2(600 + k * 20, 500))
	_toque(b, false, Vector2(800, 500))
	t.revisar(absf(p.a_pantalla(Vector2(0.6, 0.4)).x - antes.x - 200.0) < 22.0 and c.operacion == &"escombros", "un dedo arrastra el mapa y no elige nada")
	var ancho := p.ancho
	_toque(b, true, Vector2(600, 500), 0)
	_toque(b, true, Vector2(800, 500), 1)
	for k in 10:
		_corre(b, Vector2(800 + (k + 1) * 20, 500), Vector2(800 + k * 20, 500), 1)
	_toque(b, false, Vector2(1000, 500), 1)
	_toque(b, false, Vector2(600, 500), 0)
	t.revisar(absf(p.ancho / ancho - 2.0) < 0.1 and c.operacion == &"escombros", "dos dedos lo acercan ×%.2f" % (p.ancho / ancho))
	await t._pulsar(&"reiniciar_mapa")
	await t.esperar(1.2)
	t.revisar(absf(p.zoom() - MapaMundo.AL_ABRIR) < 0.02, "REINICIAR vuelve al principio")
	# Tocar el pin que junta varias acerca hasta separarlas; tocar una la elige
	var vistas := {}
	for vuelta in 4:
		await t.cuadros(2)
		var juntas: Array = b._pines.filter(func(k: Array) -> bool: return k[1].size() > 1)
		if juntas.is_empty():
			break
		_toque(b, true, juntas[0][0])
		_toque(b, false, juntas[0][0])
		await t.esperar(1.2)
	for k in Operaciones.LISTA.size():
		var id: StringName = Operaciones.LISTA.keys()[k]
		await t._pulsar(StringName("sector_" + Operaciones.sector(id))) if Operaciones.sector(id) != Operaciones.sector(c.operacion) else await t.cuadros(1)
		await t.esperar(1.0)
		var ids := Operaciones.LISTA.keys().filter(func(o: StringName) -> bool: return Operaciones.sector(o) == Operaciones.sector(id))
		p.poner(MapaMundo.de(id), p.ancho_para(ids))
		await t.cuadros(3)
		for pin: Array in b._pines:
			if id in pin[1] and pin[1].size() == 1 and id != c.operacion:
				_toque(b, true, pin[0])
				_toque(b, false, pin[0])
		await t.cuadros(2)
		if c.operacion == id:
			vistas[id] = true
	t.revisar(vistas.size() == Operaciones.LISTA.size(), "las %d se eligen tocando su pin (%d)" % [Operaciones.LISTA.size(), vistas.size()])
	# Los botones
	c.operacion = &"escombros"
	await t._pulsar(&"mision_luego")
	t.revisar(c.operacion == &"selva_rio", "la flecha pasa a la siguiente")
	await t._pulsar(&"mision_antes")
	await t._pulsar(&"sector_sur")
	t.revisar(Operaciones.sector(c.operacion) == &"sur" and p.viajando(), "SECTOR SUDAMÉRICA salta al Amazonas")
	await t.esperar(1.2)
	await t._pulsar(&"sector_asia")
	t.revisar(c.operacion == &"escombros", "y SECTOR AFGANISTÁN, de vuelta")
	await t._pulsar(&"dificultad_%d" % ((c.dificultad + 1) % 4))
	t.revisar(c.dificultad == 2, "la dificultad se cambia en el informe")
	await t._pulsar(&"ver_terreno")
	t.revisar(b.modal == &"terreno", "la foto abre el terreno")
	await t._pulsar(&"cerrar_modal")
	await t._pulsar(&"desplegar")
	t.revisar(b.modal == &"salida", "DESPLEGAR MISIÓN abre el RESUMEN DE SALIDA")
	b.atras()
	await t._pulsar(&"sub_misiones")
	t.revisar(b.sub == &"misiones", "las metas siguen a un toque")
	await t._pulsar(&"sub_encargos")
	t.revisar(b.sub == &"encargos" and b._botones.has(&"zoom_mas"), "y se vuelve al mapa")
