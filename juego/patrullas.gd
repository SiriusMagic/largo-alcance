class_name Patrullas
extends Node3D
## Los talibanes del valle: dónde están, qué oyen y qué pasa cuando te descubren.

const TOTAL := 46                ## con los cuatro de la camioneta son 50
const ESCONDIDOS := 12           ## esperan tras las rocas

const OIDO_TIRO := 620.0         ## metros a los que se oye el rifle con silenciador, sin lluvia
const OIDO_HELICOPTERO := 1100.0
const OIDO_IMPACTO := 45.0       ## metros a los que alarma una bala que pega

var guardias: Array[Guardia] = []
var principal: Principal
var _cuadro := 0
var _reloj := 0.0
var camioneta: Camioneta
var bengala: Bengala
var _otra_bengala := 0.0         ## segundos hasta poder lanzar la siguiente
var _desde_que_vieron := INF     ## segundos desde la última vez que te descubrieron
var _reloj_cuerpos := 0.0
var jefe: Guardia                ## el objetivo de la salida de noche
var dormidos: Dormidos           ## los que están lejos, en el territorio abierto
var motorizadas: Motorizadas     ## las patrullas en moto y en 4x4
var vigias: Array[Vigia] = []    ## sus drones
var rondin: Rondin               ## y su helicóptero


func desplegar(juego: Principal) -> void:
	motorizadas = Motorizadas.new()
	motorizadas.patrullas = self
	motorizadas.juego = juego
	add_child(motorizadas)
	if juego.encargo != null:
		juego.encargo.desplegar(self)
		return
	if juego.mundo.nevado:
		_en_la_nieve()
		# Los tres de la senda van en 4x4
		motorizadas.en_el_camino(&"cuatro", 430.0, 800.0, 0.3, 1, guardias.slice(16, 19))
		return
	if juego.mundo.selva != null:
		_en_la_selva()
		return
	if campana_de(juego) == &"escombros":
		_en_los_escombros()
		return
	var aldea := Vector2(-190, 120)
	var rutas: Array[PackedVector2Array] = []
	# Tres dan vueltas a la aldea, dos recorren el camino y uno vigila más al norte
	for i in 3:
		var vuelta := PackedVector2Array()
		for k in 6:
			var a := TAU * (k / 6.0 + i / 3.0) * (1.0 if i != 1 else -1.0)
			vuelta.append(aldea + Vector2(cos(a) * (96 + i * 14), sin(a) * (118 + i * 12)))
		rutas.append(vuelta)
	for i in 2:
		var tramo := PackedVector2Array()
		for z: float in [600.0, 520.0, 440.0, 360.0, 440.0, 520.0]:
			tramo.append(Vector2(Mundo.camino(z) + 9.0 + i * 5.0, z + i * 7.0))
		rutas.append(tramo)
	rutas.append(PackedVector2Array([Vector2(95, -330), Vector2(120, -400), Vector2(70, -430)]))
	var con_jefe := campana_de(juego) == &"infiltrar"
	if con_jefe:
		# Deja libre el punto de tiro y donde baja el helicóptero: unos van al sur del Mirador y otros entre la aldea y el jefe
		rutas[3] = _tramo_del_camino(1330.0, 1610.0, 11.0)
		rutas[4] = _tramo_del_camino(-40.0, -330.0, -13.0)
		var c := Operaciones.JEFE
		rutas.append(PackedVector2Array([c, c + Vector2(4.5, 1.5), c + Vector2(1.0, 4.0)]))
		for k in 3:
			var vuelta := PackedVector2Array()
			for q in 5:
				var a := TAU * (q / 5.0 + k / 3.0) * (1.0 if k != 1 else -1.0)
				vuelta.append(c + Vector2(cos(a), sin(a)) * (20.0 + k * 9.0))
			rutas.append(vuelta)
		rutas.append(_tramo_del_camino(-700.0, -420.0, 10.0))
	rutas.append_array(_mas(con_jefe))
	for i in rutas.size():
		var g := _nuevo(rutas[i], 31 + i)
		g.placa = i in [1, 4, 8] or (i > 10 and i % 6 == 0)
		if con_jefe and i == 6:
			jefe = g
			g.es_jefe = true
		g.rol = &"lider" if g.es_jefe or i % 9 == 1 else (&"tirador" if i % 7 == 5 else &"fusilero")
		add_child(g)
	if not con_jefe:
		# De día, los dos del camino van en moto
		motorizadas.en_el_camino(&"moto", 300.0, 640.0, 0.4, 2, guardias.slice(3, 5))
		vigilar(&"aldea", aldea, 120.0)
	_esconder(con_jefe, 31 + rutas.size())
	if juego.campana.operacion != &"" and Operaciones.LISTA[juego.campana.operacion].guardias:
		camioneta = Camioneta.new()
		camioneta.juego = juego
		add_child(camioneta)


## Los del caserío en ruinas: rondas entre los muros, otras por fuera, parejas en los dos accesos, centinelas asomados a los boquetes y
## algunos tras las rocas. Lejos de los muros de donde se tira no hay nadie esperando.
func _en_los_escombros() -> void:
	var c := Operaciones.CASERIO
	var rutas: Array[PackedVector2Array] = []
	for r: Array in [[0.0, 47.0, 5], [0.0, 66.0, 5], [0.0, 92.0, 4]]:
		for k: int in r[2]:
			var vuelta := PackedVector2Array()
			for q in 7:
				var a := TAU * (q / 7.0 + float(k) / (r[2] as int)) * (1.0 if k % 2 == 0 else -1.0)
				vuelta.append(c + Vector2(cos(a), sin(a) * 0.9) * ((r[1] as float) + (k % 3) * 3.0))
			rutas.append(vuelta)
	# Los que cruzan por el medio, entre un muro y otro
	rutas.append(PackedVector2Array([c + Vector2(-2, -6), c + Vector2(0, 14), c + Vector2(-4, 26), c + Vector2(0, 14)]))
	rutas.append(PackedVector2Array([c + Vector2(26, 0), c + Vector2(4, 0), c + Vector2(-4, -4), c + Vector2(4, 0)]))
	rutas.append(PackedVector2Array([c + Vector2(-34, 6), c + Vector2(-26, 20), c + Vector2(-12, 32), c + Vector2(-26, 20)]))
	for d: Vector2 in [Vector2(-150, 40), Vector2(70, 140)]:
		for k in 2:
			var tramo := PackedVector2Array()
			for f: float in [0.0, 0.33, 0.66, 1.0, 0.66, 0.33]:
				tramo.append(c + d * (0.72 + f * 0.5) + d.orthogonal().normalized() * k * 3.0)
			rutas.append(tramo)
	for i in rutas.size():
		var g := _nuevo(rutas[i], 31 + i)
		g.placa = i % 6 == 4
		g.rol = &"lider" if i in [1, 8] else (&"tirador" if i % 7 == 5 else &"fusilero")
		add_child(g)
	# Los centinelas miran por el boquete, metidos en la sombra: se ven poco
	for r in principal.mundo.ruinas:
		if guardias.size() >= 25 or Vector2(r.position.x, r.position.z).distance_to(c) > 60.0 or r.forma == &"muro":
			continue
		var t := r.troneras[0]
		var ruta := PackedVector2Array()
		for hondo: float in [2.9, 2.1, 1.35, 2.1]:
			ruta.append(Vector2(t.centro.x, t.centro.z) - t.sale * hondo)
		var g := _nuevo(ruta, 60 + guardias.size())
		g.escondido = true
		g.vigila = Vector2(t.centro.x, t.centro.z) + t.sale * 200.0
		g.rol = &"tirador"
		add_child(g)
	var azar := RandomNumberGenerator.new()
	azar.seed = 27
	var rocas := principal.mundo.guaridas.duplicate()
	var puestos: Array[Vector2] = []
	while guardias.size() < EN_LOS_ESCOMBROS and not rocas.is_empty():
		var k := azar.randi_range(0, rocas.size() - 1)
		var p := Vector2(rocas[k].x, rocas[k].y)
		var radio: float = rocas[k].z * 1.35 + 0.35
		rocas.remove_at(k)
		if p.distance_to(c) < 55.0 or p.distance_to(c) > 300.0 or puestos.any(func(q: Vector2) -> bool: return q.distance_to(p) < 60.0):
			continue
		var fuera := (p - Recogida.LUGAR).normalized()
		var ruta := PackedVector2Array()
		for giro: float in [0.0, 0.8, 1.5, 0.8]:
			ruta.append(p + fuera.rotated(giro) * radio)
		if not _cabe(ruta):
			continue
		puestos.append(p)
		var g := _nuevo(ruta, 80 + puestos.size())
		g.escondido = true
		g.vigila = Recogida.LUGAR
		add_child(g)
	camioneta = Camioneta.new()
	camioneta.juego = principal
	add_child(camioneta)


const EN_LOS_ESCOMBROS := 26
const EN_LA_NIEVE := 32

## Milicianos: rondas en el puesto y el aserradero, parejas por la senda, centinelas en los parapetos y otros tras las rocas y los pinos.
func _en_la_nieve() -> void:
	var rutas: Array[PackedVector2Array] = []
	for r: Array in [[Nieve.CAMPO, 26.0, 4], [Nieve.CAMPO, 66.0, 4], [Nieve.ASERRADERO, 30.0, 4], [Vector2(150, 250), 24.0, 2], [Vector2(-260, 300), 24.0, 2]]:
		for k: int in r[2]:
			var vuelta := PackedVector2Array()
			for q in 7:
				var a := TAU * (q / 7.0 + float(k) / (r[2] as int)) * (1.0 if k % 2 == 0 else -1.0)
				vuelta.append((r[0] as Vector2) + Vector2(cos(a), sin(a)) * ((r[1] as float) + (k % 3) * 3.0))
			rutas.append(vuelta)
	for t: Array in [[520.0, 790.0, 3], [330.0, 80.0, 2]]:
		for k: int in t[2]:
			var tramo := PackedVector2Array()
			for f: float in [0.0, 0.33, 0.66, 1.0, 0.66, 0.33]:
				var z := lerpf(t[0], t[1], f)
				tramo.append(Vector2(Nieve.senda(z) + 1.5 + k * 1.2, z))
			for giro in k * 2:
				tramo.append(tramo[0])
				tramo.remove_at(0)
			rutas.append(tramo)
	for i in rutas.size():
		var g := _nuevo(rutas[i], 31 + i)
		g.placa = i % 7 == 3
		g.rol = &"lider" if i in [1, 9] else (&"tirador" if i % 6 == 5 else &"fusilero")
		add_child(g)
	var azar := RandomNumberGenerator.new()
	azar.seed = 23
	var sitios := principal.mundo.guaridas.duplicate()
	var puestos: Array[Vector2] = []
	while guardias.size() < EN_LA_NIEVE and not sitios.is_empty():
		var k := azar.randi_range(0, sitios.size() - 1)
		var c := Vector2(sitios[k].x, sitios[k].y)
		var radio: float = sitios[k].z * 1.35 + 0.35
		sitios.remove_at(k)
		if c.distance_to(Nieve.CLARO) < 210.0 or c.distance_to(Nieve.CAMPO) > 420.0 or c.y > 900.0 or puestos.any(func(p: Vector2) -> bool: return p.distance_to(c) < 60.0):
			continue
		var fuera := (c - Nieve.CLARO).normalized()
		var ruta := PackedVector2Array()
		for giro: float in [0.0, 0.8, 1.5, 0.8]:
			ruta.append(c + fuera.rotated(giro) * radio)
		if not _cabe(ruta):
			continue
		puestos.append(c)
		var g := _nuevo(ruta, 80 + puestos.size())
		g.escondido = true
		g.vigila = Nieve.CLARO
		g.rol = &"tirador" if puestos.size() % 3 == 0 else &"fusilero"
		add_child(g)
	camioneta = Camioneta.new()
	camioneta.juego = principal
	add_child(camioneta)


const EN_LA_SELVA := 30

## Contrabandistas: el campamento, el muelle, los senderos junto al río y varios quietos tras los troncos.
func _en_la_selva() -> void:
	var rutas: Array[PackedVector2Array] = []
	# [centro, radio, cuántos]
	for r: Array in [[Selva.CAMPO, 33.0, 5], [Selva.CAMPO, 47.0, 4], [Selva.MUELLE + Vector2(12, 0), 22.0, 4], [Vector2(190, 760), 20.0, 2], [Vector2(150, 330), 20.0, 2]]:
		for k: int in r[2]:
			var vuelta := PackedVector2Array()
			for q in 7:
				var a := TAU * (q / 7.0 + float(k) / (r[2] as int)) * (1.0 if k % 2 == 0 else -1.0)
				vuelta.append((r[0] as Vector2) + Vector2(cos(a), sin(a)) * ((r[1] as float) + (k % 3) * 3.0))
			rutas.append(vuelta)
	for t: Array in [[430.0, 660.0, 3], [720.0, 900.0, 2]]:
		for k: int in t[2]:
			var tramo := PackedVector2Array()
			for f: float in [0.0, 0.33, 0.66, 1.0, 0.66, 0.33]:
				var z := lerpf(t[0], t[1], f)
				tramo.append(Vector2(Selva.rio(z) + Selva.ANCHO + 14.0 + k * 3.0, z))
			for giro in k * 2:
				tramo.append(tramo[0])
				tramo.remove_at(0)
			rutas.append(tramo)
	for i in rutas.size():
		var g := _nuevo(rutas[i], 31 + i)
		g.de_selva = true
		g.placa = i % 9 == 4
		g.rol = &"lider" if i in [2, 9, 14] else &"fusilero"
		add_child(g)
	var azar := RandomNumberGenerator.new()
	azar.seed = 12
	var troncos := principal.mundo.guaridas.duplicate()
	var puestos: Array[Vector2] = []
	while puestos.size() < EN_LA_SELVA - rutas.size() and not troncos.is_empty():
		var k := azar.randi_range(0, troncos.size() - 1)
		var c := Vector2(troncos[k].x, troncos[k].y)
		troncos.remove_at(k)
		if c.distance_to(Selva.CLARO) < 190.0 or c.distance_to(Selva.CAMPO) > 330.0 or puestos.any(func(p: Vector2) -> bool: return p.distance_to(c) < 48.0):
			continue
		var fuera := (c - Selva.CLARO).normalized()
		var ruta := PackedVector2Array()
		for giro: float in [0.0, 0.8, 1.5, 0.8]:
			ruta.append(c + fuera.rotated(giro) * 1.25)
		if not _cabe(ruta):
			continue
		puestos.append(c)
		var g := _nuevo(ruta, 80 + puestos.size())
		g.escondido = true
		g.de_selva = true
		g.vigila = Selva.CLARO
		g.rol = &"tirador" if puestos.size() % 4 == 0 else &"fusilero"
		add_child(g)


## El resto, hasta 50: rondas alrededor de un punto y parejas por el camino, en cuadrillas.
func _mas(de_noche: bool) -> Array[PackedVector2Array]:
	var lista: Array[PackedVector2Array] = []
	var aldea := Vector2(-190, 120)
	# [centro, radio, cuántos]
	var rondas: Array = [[aldea, 62.0, 5], [aldea + Vector2(-70, -150), 30.0, 4], [Vector2(150, -350), 26.0, 4], [Vector2(-330, -760), 34.0, 3], [Vector2(260, -1010), 30.0, 3]]
	# [desde z, hasta z, a cuántos metros del eje, cuántos]
	var tramos: Array = [[20.0, -230.0, 8.0, 4], [-900.0, -1180.0, 9.0, 4]]
	if de_noche:
		rondas.append_array([[Operaciones.JEFE, 46.0, 4]])
		tramos.append_array([[1360.0, 1640.0, -9.0, 3], [-480.0, -760.0, 14.0, 3]])
	else:
		rondas.append_array([[Operaciones.JEFE, 22.0, 4], [aldea + Vector2(60, 190), 24.0, 3]])
		tramos.append_array([[-420.0, -700.0, 10.0, 4], [560.0, 330.0, -10.0, 2]])
	for r: Array in rondas:
		for k: int in r[2]:
			var vuelta := PackedVector2Array()
			var lejos: float = r[1] + (k % 3) * 7.0
			for q in 6:
				var a := TAU * (q / 6.0 + float(k) / (r[2] as int)) * (1.0 if k % 2 == 0 else -1.0)
				vuelta.append((r[0] as Vector2) + Vector2(cos(a), sin(a)) * lejos)
			lista.append(vuelta)
	for t: Array in tramos:
		for k: int in t[3]:
			var tramo := _tramo_del_camino(t[0], t[1], t[2] + (k % 2) * 4.0)
			# Van de a dos, cada pareja por su lado del tramo
			for giro in (k / 2) * 3:
				tramo.append(tramo[0])
				tramo.remove_at(0)
			lista.append(tramo)
	while lista.size() + (11 if de_noche else 6) > TOTAL - ESCONDIDOS:
		lista.pop_back()
	return lista


## Los que no patrullan: cada uno tras una roca grande, del lado que no se ve desde donde llegas.
func _esconder(de_noche: bool, semilla: int) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 5 if de_noche else 6
	var desde := Operaciones.PUNTO_DE_TIRO if de_noche else Vector2(0, 1078)
	var lejos_de: Array[Vector2] = [Vector2(0, 1078), Operaciones.PUNTO_DE_TIRO, Operaciones.ATERRIZAJE]   # de día se baja al sur del Mirador: allá no hay nadie
	var elegidas: Array[Vector2] = []
	var rocas := principal.mundo.guaridas.duplicate()
	var faltan := ESCONDIDOS
	while faltan > 0 and not rocas.is_empty():
		var k := azar.randi_range(0, rocas.size() - 1)
		var r: Vector3 = rocas[k]
		rocas.remove_at(k)
		var c := Vector2(r.x, r.y)
		if (c.y > 860.0 if not de_noche else c.y > 160.0) or lejos_de.any(func(p: Vector2) -> bool: return p.distance_to(c) < 170.0) or elegidas.any(func(p: Vector2) -> bool: return p.distance_to(c) < 95.0):
			continue
		var fuera := (c - desde).normalized()
		var radio := r.z * 1.35 + 0.35
		var lado := 1.0 if faltan % 2 == 0 else -1.0
		var ruta := PackedVector2Array()
		for giro: float in [0.0, 0.95, 1.85, 0.95]:
			ruta.append(c + fuera.rotated(giro * lado) * radio)
		if not _cabe(ruta):
			continue
		elegidas.append(c)
		var g := _nuevo(ruta, semilla + ESCONDIDOS - faltan)
		g.escondido = true
		g.rol = &"tirador" if faltan % 3 == 0 else &"fusilero"
		g.vigila = desde
		add_child(g)
		faltan -= 1


## Que no haya otra roca, un árbol o un barranco en el sitio.
func _cabe(ruta: PackedVector2Array) -> bool:
	var espacio := principal.get_world_3d().direct_space_state
	var alto := principal.mundo.altura(ruta[0].x, ruta[0].y)
	for p in ruta:
		var y := principal.mundo.altura(p.x, p.y)
		if absf(y - alto) > 1.3:
			return false
		var q := PhysicsPointQueryParameters3D.new()
		q.position = Vector3(p.x, y + 1.0, p.y)
		q.collision_mask = 1
		if not espacio.intersect_point(q, 1).is_empty():
			return false
	return true


func _nuevo(ruta: PackedVector2Array, semilla: int) -> Guardia:
	var g := Guardia.new()
	g.mundo = principal.mundo
	g.jugador = principal.jugador
	g.companeros = guardias
	g.preparar(ruta, semilla)
	g.variante = semilla
	g.de_nieve = principal.mundo.nevado
	if principal.campana.temor:
		# Oyeron hablar de ti: caminan más rápido, paran menos y miran más
		g.nervioso = 1.4
		g.vista = 1.12
	guardias.append(g)
	g.vio.connect(func(quien: Guardia) -> void:
		_desde_que_vieron = 0.0
		if dormidos != null:
			dormidos.oyeron(quien.global_position, 140.0)
		if motorizadas != null:
			motorizadas.acudan(quien.ultimo)
		if rondin != null:
			rondin.llamar(quien.ultimo)
		if quien.oleada and (principal.descubierto or principal.encargo is Protector):
			return                             # con la orden de francotirar ya se sabe que vienen
		principal.descubierto = true
		principal.hud.avisar("¡Te descubrieron!", Hud.LED, 3.0)
		principal.sonar(&"alerta", -9.0))
	g.tiro.connect(_al_disparar)
	g.cayo.connect(func(caido: Guardia) -> void: _al_caer(caido))
	return g


## Uno de los que trae la camioneta. Si no te encuentra, se queda dando vueltas al Mirador.
func refuerzo(i: int) -> Guardia:
	var vuelta := PackedVector2Array()
	for k in 5:
		var a := TAU * (k / 5.0 + i / 4.0) * (1.0 if i % 2 == 0 else -1.0)
		vuelta.append(Recogida.LUGAR + Vector2(cos(a), sin(a)) * (42.0 + i * 9.0))
	var g := _nuevo(vuelta, 71 + i)
	g.refuerzo = true
	g.placa = i == 0
	add_child(g)
	return g


## Los del encargo, sin contar a los que trajo la camioneta.
func del_encargo() -> Array[Guardia]:
	return guardias.filter(func(g: Guardia) -> bool: return not g.refuerzo)


static func campana_de(juego: Principal) -> StringName:
	return juego.campana.operacion


static func _tramo_del_camino(desde: float, hasta: float, corrido: float) -> PackedVector2Array:
	var tramo := PackedVector2Array()
	for t: float in [0.0, 0.33, 0.66, 1.0, 0.66, 0.33]:
		var z := lerpf(desde, hasta, t)
		tramo.append(Vector2(Mundo.camino(z) + corrido, z))
	return tramo


## Un dron suyo sobre ese sitio.
func vigilar(sitio: StringName, centro: Vector2, radio: float) -> void:
	var v := Vigia.new()
	v.juego = principal
	v.sitio = sitio
	v.centro = centro
	v.radio = radio
	add_child(v)
	vigias.append(v)


func retirar() -> void:
	jefe = null
	if is_instance_valid(dormidos):
		dormidos.queue_free()
		dormidos = null
	if is_instance_valid(motorizadas):
		motorizadas.queue_free()
		motorizadas = null
	if is_instance_valid(rondin):
		rondin.queue_free()
		rondin = null
	for v in vigias:
		v.queue_free()
	vigias.clear()
	if is_instance_valid(camioneta):
		camioneta.queue_free()
	for g in guardias:
		g.queue_free()
	guardias.clear()


func en_pie() -> int:
	return guardias.filter(func(g: Guardia) -> bool: return g.en_pie).size()


## Los que caminan a menos de esos metros: el auricular los deja oír.
func pasos_cerca(oye := 45.0) -> Array[Vector3]:
	var lista: Array[Vector3] = []
	for g in guardias:
		if g.en_pie and g.moviendose and g.global_position.distance_to(principal.jugador.global_position) < oye:
			lista.append(g.global_position)
	return lista


## El que más cerca está de encontrarte.
func peor() -> Guardia:
	var mejor: Guardia = null
	for g in guardias:
		if g.en_pie and (mejor == null or g.sospecha > mejor.sospecha):
			mejor = g
	return mejor


## Los que están lejos y tranquilos se actualizan uno de cada cuatro cuadros, para no cargar al teléfono.
func avanzar(delta: float) -> void:
	var tapa := 1.0 if principal.clima.lluvia != Clima.Lluvia.NADA else 0.0
	var oido: float = principal.vida.alcance_ruido() * Dificultad.de("oido")
	var yo := principal.jugador.global_position
	_cuadro += 1
	if dormidos != null:
		dormidos.avanzar(delta)
	for i in guardias.size():
		var g := guardias[i]
		g.debe += delta
		if i % 4 == _cuadro % 4 or g.estado == Guardia.Estado.ALERTA or g.global_position.distance_squared_to(yo) < 450.0 * 450.0:
			g.avanzar(g.debe, oido, tapa)
			g.debe = 0.0
	if motorizadas != null:
		motorizadas.avanzar(delta)
	for v in vigias:
		v.avanzar(delta)
	if rondin != null:
		rondin.avanzar(delta)
	_otra_bengala = maxf(0.0, _otra_bengala - delta)
	_desde_que_vieron += delta
	_avanzar_oleada(delta)
	_reloj_cuerpos -= delta
	if _reloj_cuerpos <= 0.0:
		_reloj_cuerpos = 0.6
		_mirar_cuerpos()
	_reloj -= delta
	if _reloj <= 0.0:
		_reloj = 0.2
		_repartir_turnos(yo)
		detallar()
	_linternas(yo)


const FOCOS := 2                 ## luces de verdad para sus linternas: las demás son solo el haz dibujado
var _focos: Array[SpotLight3D] = []

## Las linternas de los dos más cercanos alumbran de verdad; las otras solo se ven.
func _linternas(yo: Vector3) -> void:
	var con: Array[Guardia] = []
	for g in guardias:
		if g.linterna and g.en_pie and g.global_position.distance_squared_to(yo) < 90.0 * 90.0:
			con.append(g)
	if con.is_empty() and _focos.is_empty():
		return
	con.sort_custom(func(a: Guardia, b: Guardia) -> bool: return a.global_position.distance_squared_to(yo) < b.global_position.distance_squared_to(yo))
	while _focos.size() < FOCOS:
		var f := SpotLight3D.new()
		f.spot_range = Guardia.HAZ
		f.spot_angle = 17.0
		f.spot_attenuation = 0.9
		f.light_energy = 5.5
		f.light_color = Color(0.93, 0.96, 1.0)
		f.shadow_enabled = false
		add_child(f)
		_focos.append(f)
	for i in FOCOS:
		_focos[i].visible = i < con.size()
		if i < con.size():
			var de := con[i].global_position + Vector3(0, 1.25, 0)
			_focos[i].look_at_from_position(de, de + con[i].hacia_la_luz())


func _repartir_turnos(yo: Vector3) -> void:
	# Los que ya no te ven pero saben dónde estabas: unos pocos tiran ahí, para que no asomes
	var cubren := 0
	for g in guardias:
		var puede := g.en_pie and not g.te_ve and g.estado == Guardia.Estado.ALERTA and g.puede_suprimir() and cubren < (Dificultad.de("suprimen") as int)
		g.suprime = puede
		cubren += 1 if puede else 0
	var tiran := guardias.filter(func(g: Guardia) -> bool: return g.en_pie and g.te_ve and g.estado == Guardia.Estado.ALERTA)
	tiran.sort_custom(func(a: Guardia, b: Guardia) -> bool: return a.global_position.distance_squared_to(yo) < b.global_position.distance_squared_to(yo))
	for i in tiran.size():
		tiran[i].turno = i < Dificultad.de("tiran")


## Cuánto detalle necesita cada uno según lo grande que se ve.
func detallar() -> void:
	var camara := principal.jugador.camara_activa()
	# La mira y el telémetro no usan el `fov` de la cámara sino su propio campo
	var campo := principal.jugador.campo() if principal.jugador.con_lente() else deg_to_rad(camara.fov)
	var por_metro := 1080.0 / (2.0 * tan(campo * 0.5))
	var grandes: Array = []
	if motorizadas != null:
		motorizadas.detallar(camara, por_metro)
	for g in guardias:
		var d := camara.global_position.distance_to(g.global_position)
		var alto := 1.8 * por_metro / maxf(d, 0.5)
		var se_ve := d < 6.0 or camara.is_position_in_frustum(g.global_position + Vector3.UP) or camara.is_position_in_frustum(g.global_position + Vector3(0, 1.8, 0))
		if se_ve and alto > (50.0 if g.pide_fina else 60.0):
			grandes.append([alto, g, se_ve])
		else:
			g.pide_fina = false
			g.detallar(alto, se_ve)
	# El modelo bueno es solo para los que se ven más grandes
	if grandes.size() > FINOS[Ajustes.nivel()]:
		grandes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in grandes.size():
		var g: Guardia = grandes[i][1]
		g.pide_fina = i < (FINOS[Ajustes.nivel()] as int)
		g.detallar(grandes[i][0], true)


const FINOS := [3, 5, 8, 12]       ## cuántos enemigos llevan el modelo con huesos a la vez, según la calidad. Dibujarlo cuesta casi lo mismo que el simple


## Tu tiro: quien esté cerca lo oye y calcula mal de dónde vino, peor cuanto más lejos.
## `fuerte` 1 es el rifle con silenciador.
## `a_ciegas`: salió de la sombra de una ruina. Lo oyen, pero sin fogonazo calculan peor de dónde vino.
func se_oyo_un_tiro(lugar: Vector3, trazadora := false, fuerte := 1.0, a_ciegas := false) -> void:
	var radio := OIDO_TIRO * fuerte * (0.75 if principal.clima.lluvia != Clima.Lluvia.NADA else 1.0)
	var oyeron: Array[Guardia] = []
	if dormidos != null:
		dormidos.oyeron(lugar, radio)
	if motorizadas != null and not principal.nado.engana():
		motorizadas.oyeron(lugar, radio)
	for g in guardias:
		if not g.en_pie:
			continue
		var d := g.global_position.distance_to(lugar)
		if d < radio and principal.nado.engana():
			g.sospechar_de(principal.nado.lo_que_creen(g.global_position), 60.0)
			continue
		if d < radio:
			g.oir_tiro(lugar, d * (0.03 if trazadora else (0.26 if a_ciegas else 0.12)), lerpf(92.0, 45.0, d / radio), 90.0 if a_ciegas and not trazadora else 45.0)
			oyeron.append(g)
	# Uno de cada tres, si está cerca, da la vuelta para llegarte por detrás
	oyeron.sort_custom(func(a: Guardia, b: Guardia) -> bool: return a.global_position.distance_squared_to(lugar) < b.global_position.distance_squared_to(lugar))
	for i in mini(9, oyeron.size()):
		if i % 3 == 2 and oyeron[i].global_position.distance_to(lugar) < 330.0:
			oyeron[i].rodear(oyeron[i].ultimo, 1.0 if i % 2 == 0 else -1.0)
	_pedir_bengala(oyeron, lugar)


## El helicóptero no se puede esconder: los que lo oyen corren hacia donde baja. Devuelve cuántos van.
func oyeron_el_helicoptero(lugar: Vector3) -> int:
	var radio := OIDO_HELICOPTERO * (0.75 if principal.clima.lluvia != Clima.Lluvia.NADA else 1.0)
	var van := 0
	if dormidos != null:
		dormidos.oyeron(lugar, minf(radio, 700.0))
	if motorizadas != null:
		motorizadas.acudan(lugar, radio * 0.8)
	for g in guardias:
		if g.en_pie and g.a_bordo == null and not g.es_jefe and g.global_position.distance_to(lugar) < radio:
			g.acudir(lugar)
			van += 1
	return van


## También sale la camioneta, si todavía puede andar.
func mandar_camioneta(lugar: Vector3) -> void:
	if not is_instance_valid(camioneta) or camioneta.marcha != Camioneta.Marcha.QUIETA:
		return
	if camioneta.arrancar(lugar):
		principal.hud.avisar("Se oye un motor: viene una camioneta por el camino", Hud.AMBAR, 5.0)
	else:
		principal.hud.avisar("La camioneta no arranca", Colores.VERDE, 5.0)


## Una bala que pega cerca los pone a cubierto, mirando más o menos hacia ti.
func pego_una_bala(punto: Vector3, desde: Vector3) -> void:
	for g in guardias:
		if principal.nado.engana():
			if g.en_pie and g.global_position.distance_to(punto) < OIDO_IMPACTO:
				g.sospechar_de(principal.nado.lo_que_creen(g.global_position), 70.0)
			continue
		if g.global_position.distance_to(punto) < OIDO_IMPACTO:
			g.oir_tiro(desde, desde.distance_to(punto) * 0.18, 80.0)
			g.asustar(0.22, desde, randf_range(4.0, 7.0))


# --- Francotirar: cada uno que cae trae a otros ---------------------------------------------------

const TOPE_ACTIVOS := 12          ## los que pueden estar viniendo a la vez, por el teléfono
const TOPE_CAIDOS := 8            ## cuerpos de las oleadas que se dejan en el suelo
var oleada := false
var meta_oleada := Vector3.INF    ## a dónde van si no es hacia ti: el hospital
var caidos_oleada := 0
var _deben := 0.0                 ## cuántos faltan por salir
var _reloj_oleada := 0.0
var _reloj_empuje := 0.0
var _frente := 0.0                ## hacia dónde miraba la escuadra al empezar


## Empieza: salen los primeros cuatro y, por cada uno que caiga, vienen uno o dos más.
func empezar_oleada(frente: float) -> void:
	if principal.encargo != null:
		return                          # ese encargo ya manda sus propias oleadas
	oleada = true
	caidos_oleada = 0
	_deben = 5.0
	_reloj_oleada = 5.0
	_frente = frente


## Termina: los que quedaban dejan de venir, y los que no te ven se van.
func terminar_oleada() -> void:
	if principal.encargo != null:
		return
	oleada = false
	_deben = 0.0
	for g in guardias:
		if g.oleada and g.en_pie and not g.te_ve:
			g.huir(principal.jugador.global_position, 45.0)


func activos() -> int:
	return guardias.filter(func(g: Guardia) -> bool: return g.oleada and g.en_pie).size()


func _avanzar_oleada(delta: float) -> void:
	_reloj_empuje -= delta
	if _reloj_empuje <= 0.0:
		_reloj_empuje = 0.5
		_empujar()
	if not oleada or _deben < 1.0:
		return
	_reloj_oleada -= delta
	if _reloj_oleada > 0.0:
		return
	_reloj_oleada = randf_range(3.0, 6.0)
	var cuantos := mini(mini(int(_deben), 3), TOPE_ACTIVOS - activos())
	if cuantos <= 0:
		return
	var donde := _por_donde_vienen()
	if donde == Vector3.INF:
		return
	_deben -= cuantos
	for i in cuantos:
		var c := Vector2(donde.x, donde.z) + Vector2.from_angle(TAU * i / 3.0) * 4.0
		var g := _nuevo(PackedVector2Array([c, c + Vector2(9, 0), c + Vector2(4, 8)]), 400 + randi() % 900)
		g.oleada = true
		g.refuerzo = true                      # no cuentan para el encargo
		g.de_selva = principal.mundo.selva != null
		g.placa = caidos_oleada > 5 and randf() < 0.25
		g.rol = &"tirador" if randf() < 0.2 else &"fusilero"
		add_child(g)
		g.acudir(principal.jugador.global_position)
	if is_instance_valid(principal.escuadra):
		principal.escuadra.decir(principal.escuadra._quien_habla(), "Viene%s, al %s" % ["n %d más" % cuantos if cuantos > 1 else " uno más", Escuadra.rumbo_de(donde - principal.jugador.global_position)])


## Un sitio llano, delante y a media distancia, que no se vea desde donde estás.
func _por_donde_vienen() -> Vector3:
	var yo := principal.jugador.global_position
	var ojos := principal.jugador.ojos()
	var espacio := principal.get_world_3d().direct_space_state
	var selva := principal.mundo.selva != null
	var cerca := 130.0 if selva else 250.0
	var lejos := 230.0 if selva else 450.0
	var sirve := Vector3.INF
	for i in 26:
		var a := _frente + randf_range(-1.25, 1.25)
		var p := yo + Vector3(-sin(a), 0, -cos(a)) * randf_range(cerca, lejos)
		if absf(p.x) > 700.0 or p.z < (Selva.NORTE + 190.0 if selva else -1600.0) or p.z > (Selva.SUR - 190.0 if selva else 1600.0):
			continue
		p.y = principal.mundo.altura(p.x, p.z)
		if selva and p.y < Selva.AGUA + 0.4:
			continue
		if not _cabe(PackedVector2Array([Vector2(p.x, p.z), Vector2(p.x + 4.0, p.z), Vector2(p.x - 2.0, p.z + 3.4)])):
			continue
		if not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(ojos, p + Vector3(0, 1.4, 0), 1)).is_empty():
			return p
		if p.distance_to(yo) > lejos * 0.8:
			sirve = p
	return sirve


## Avanzan por tramos: corren, se cubren unos segundos tras lo que haya cerca y siguen. También recoge a los que ya no hacen falta.
func _empujar() -> void:
	var yo := principal.jugador.global_position if meta_oleada == Vector3.INF else meta_oleada
	var tirados: Array[Guardia] = []
	for g: Guardia in guardias.duplicate():
		if not g.oleada:
			continue
		if not g.en_pie:
			tirados.append(g)
			continue
		if not oleada:
			if g.estado == Guardia.Estado.PATRULLA and g.global_position.distance_to(yo) > 200.0:
				_borrar(g)
			continue
		if g.te_ve or g.estado in [Guardia.Estado.ALERTA, Guardia.Estado.HUYE, Guardia.Estado.CUBRE]:
			continue
		g.relevo -= 0.5
		if g.relevo > 0.0:
			continue
		if g.corriendo:
			g.corriendo = false
			g.relevo = 0.5
			g.cubrirse(yo, randf_range(2.0, 4.0))
		else:
			g.corriendo = true
			g.relevo = randf_range(5.0, 9.0)
			g.acudir(yo if meta_oleada == Vector3.INF else principal.encargo.meta())
	for k in tirados.size() - TOPE_CAIDOS:
		if tirados[k].global_position.distance_to(yo) > 60.0:
			_borrar(tirados[k])


func _borrar(g: Guardia) -> void:
	guardias.erase(g)
	for b: Inventario.Bulto in principal.inventario.bultos.duplicate():
		if b.quien == g and principal.pantalla_mochila.ventana_bulto != b:
			principal.inventario.bultos.erase(b)
	g.queue_free()


func _al_caer(caido: Guardia) -> void:
	if oleada and caido.a_bordo == null and principal.encargo == null:
		caidos_oleada += 1
		_deben = minf(_deben + (1.5 if caidos_oleada > 6 else 1.0), TOPE_ACTIVOS)
	if dormidos != null:
		dormidos.oyeron(caido.global_position, 60.0)
	for g in guardias:
		if g.en_pie and g.a_bordo == null and g.global_position.distance_to(caido.global_position) < 60.0 and g.hay_linea(caido.global_position + Vector3(0, 0.8, 0)) and (not caido.callado or g._mira_hacia(caido.global_position)):
			if principal.nado.engana():
				g.sospechar_de(principal.nado.lo_que_creen(g.global_position), 80.0)
				continue
			g.oir_tiro(principal.jugador.global_position, 45.0, 85.0)
			g.asustar(0.36 if caido.rol == &"lider" else 0.24, principal.jugador.global_position, randf_range(5.0, 9.0))
	if caido.a_bordo == null:
		principal.dejar_cuerpo(caido)
		caido.se_ve_a = Arrastre.TAPA[Arrastre.que_lo_tapa(principal, caido.global_position)][0]


## Quien ve un cuerpo se pone a buscar y avisa por radio a los que están cerca.
func _mirar_cuerpos() -> void:
	for c in guardias:
		if c.en_pie or c.hallado or c.a_bordo != null or principal.arrastre.quien == c and principal.jugador.entre_matas:
			continue
		for g in guardias:
			if not g.en_pie or g.a_bordo != null or not g.estado in [Guardia.Estado.PATRULLA, Guardia.Estado.SOSPECHA]:
				continue
			var de := c.global_position - g.global_position
			if de.length() > (maxf(c.se_ve_a, 24.0) if g.linterna else c.se_ve_a) or (de.length() > 4.0 and absf(Vector2(de.x, de.z).angle_to(Vector2(-g.global_basis.z.x, -g.global_basis.z.z))) > 1.1) or not g.hay_linea(c.global_position + Vector3(0, 0.5, 0)):
				continue
			c.hallado = true
			for otro in guardias:
				if principal.nado.engana():
					if otro.en_pie and otro.global_position.distance_to(g.global_position) < 60.0:
						otro.sospechar_de(principal.nado.lo_que_creen(otro.global_position), 70.0)
				elif otro == g or (otro.en_pie and otro.global_position.distance_to(g.global_position) < 160.0):
					otro.oir_tiro(c.global_position, 25.0 if otro == g else 40.0, 75.0 if otro == g else 60.0)
			if g.global_position.distance_to(principal.jugador.global_position) < 700.0:
				principal.hud.avisar("Encontraron un cuerpo y avisan por radio", Hud.AMBAR, 4.0)
			break


const TE_VIERON := 90.0           ## segundos que dura saber que estás ahí, después de perderte de vista

## Mientras no te descubran, nadie lanza bengalas: un tiro que solo se oye no alcanza.
func te_descubrieron() -> bool:
	return _desde_que_vieron < TE_VIERON or guardias.any(func(g: Guardia) -> bool: return g.en_pie and g.estado == Guardia.Estado.ALERTA)


## De noche, si ya te descubrieron, oyen un tiro cerca y ahora nadie te ve, uno lanza una bengala hacia donde cree que estás.
func _pedir_bengala(oyeron: Array[Guardia], lugar: Vector3) -> void:
	if not te_descubrieron() or oyeron.is_empty() or _otra_bengala > 0.0 or not principal.campana.es_noche() or oyeron[0].global_position.distance_to(lugar) > 420.0 or guardias.any(func(g: Guardia) -> bool: return g.en_pie and g.te_ve):
		return
	_otra_bengala = 55.0
	var donde := oyeron[0].ultimo
	get_tree().create_timer(3.0, false).timeout.connect(func() -> void: lanzar_bengala(donde))


func lanzar_bengala(donde: Vector3) -> void:
	if is_instance_valid(bengala):
		return                            # ya hay una arriba
	_encender(donde, Bengala.DE_ELLOS)
	principal.sonar(&"bengala", -9.0, 0.9)
	principal.hud.avisar("¡Bengala! Quieto o fuera de la luz", Hud.AMBAR, 4.0)


func _encender(donde: Vector3, dura := Bengala.DURA) -> void:
	if is_instance_valid(bengala):
		bengala.queue_free()              # una sola a la vez: la luz cuesta
	bengala = Bengala.new()
	bengala.dura = dura
	bengala.position = Vector3(donde.x, principal.mundo.altura(donde.x, donde.z), donde.z)
	add_child(bengala)


## La tuya: alumbra ese sitio, deja a la vista a los que estén debajo y atrae a los que la vean. Devuelve a cuántos alumbra.
func tu_bengala(donde: Vector3) -> int:
	_encender(donde)
	var bajo_la_luz := 0
	var yo := principal.jugador.global_position
	for g in guardias:
		if not g.en_pie or g.a_bordo != null:
			continue
		var d := Vector2(g.global_position.x - donde.x, g.global_position.z - donde.z).length()
		if d < Bengala.RADIO:
			g.visto = true
			bajo_la_luz += 1
		if d < 260.0:
			g.oir_tiro(donde, 10.0, 60.0)          # van a mirar qué la encendió, no a donde estás tú
		if g.global_position.distance_to(yo) < 90.0:
			g.oir_tiro(yo, 14.0, 75.0)             # a los de al lado no los engañas: oyeron salir el cohete
	return bajo_la_luz


## El rescate urgente pasa rasante: los de cerca huyen y los demás se cubren. Devuelve cuántos huyen.
func espantar(lugar: Vector3) -> int:
	var huyen := 0
	for g in guardias:
		var d := g.global_position.distance_to(lugar)
		if not g.en_pie or g.a_bordo != null or d > 300.0:
			continue
		g.moral = maxf(0.0, g.moral - 0.65)
		if (d < 160.0 or g.moral < 0.30) and not g.es_jefe:
			g.huir(lugar, 32.0)
			huyen += 1
		else:
			g.cubrirse(lugar, randf_range(18.0, 28.0))
	return huyen


## Quiénes le pueden tirar ahora: armados, cerca, a la vista y sin miedo.
func tiran_al_helicoptero(blanco: Vector3) -> Array[Guardia]:
	var lista: Array[Guardia] = []
	for g in guardias:
		if g.en_pie and g.a_bordo == null and not g.estado in [Guardia.Estado.CUBRE, Guardia.Estado.HUYE] and g.global_position.distance_to(blanco) < 220.0 and lista.size() < 6 and randf() < 0.5 and g.hay_linea(blanco):
			lista.append(g)
			g.gastadas += 2
	return lista


func _al_disparar(g: Guardia, dano: float, hacia := Vector3.INF) -> void:
	var d := g.global_position.distance_to(principal.jugador.global_position)
	if dano <= 0.0 and is_instance_valid(principal.escuadra):
		principal.escuadra.les_tiran(g)
	if d < 120.0 and not principal.jugador.camara_activa().is_position_behind(g.centro()):
		principal.deslumbrar(0.35 * (1.0 - d / 150.0))
	# La bala llega antes que el estampido
	get_tree().create_timer(d / 700.0, false).timeout.connect(func() -> void: principal.recibir_tiro(g, dano, hacia))
	var boca := g.ojos()
	get_tree().create_timer(d / Principal.SONIDO, false).timeout.connect(func() -> void: principal.sonar_en(&"disparo", boca, -10.0 - d / 22.0, 1.35))
