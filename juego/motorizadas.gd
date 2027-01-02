class_name Motorizadas
extends Node3D
## Las patrullas sobre ruedas: motos de uno o dos y 4x4 de tres. Dan vueltas por los caminos; si te ven, oyen un tiro o les avisan, van, se
## bajan a pelear y, cuando se calman, vuelven a subir. Sin motor o sin chofer, siguen a pie. Lo que dejan sirve: te lo puedes llevar.

enum Hace { RONDA, ACUDE, BAJAN, A_PIE, VUELVEN, FIN }

const VE_A := 0.85                        ## desde un vehículo que salta se ve algo menos que a pie
const OYEN := 0.62                        ## y el motor les tapa los tiros
const SE_BAJAN_A := 95.0                  ## metros a los que paran de donde les dijeron
const VAN_HASTA := 900.0                  ## metros desde los que acuden
const A_LA_VEZ := 2                       ## grupos que acuden juntos
const CALMA := 9.0                        ## segundos tranquilos antes de volver a subir
const AVISA := 230.0                      ## metros a los que se te avisa del motor
const FOCOS := 2                          ## con luz de verdad a la vez; los demás solo brillan

## En el territorio abierto: [clase, por qué puestos pasa, cuántos, en qué parte empieza, si da la vuelta entera o va y viene]
const EN_EL_TERRITORIO: Array = [
	[&"moto", [&"aldea", &"reten", &"huertos", &"antena", &"fuerte"], 2, 0.55, true],
	[&"cuatro", [&"aldea", &"deposito", &"cantera", &"caserio", &"molino"], 3, 0.30, true],
	[&"moto", [&"aldea", &"molino", &"caserio", &"cantera", &"deposito"], 1, 0.45, true],
	[&"cuatro", [&"aldea", &"fuerte", &"campamento"], 3, 0.80, false],
	[&"moto", [&"refugio", &"deposito", &"aldea", &"reten"], 2, 0.45, true]]


class Grupo:
	var carro: Camioneta
	var tropa: Array[Guardia] = []
	var ruta := PackedVector2Array()
	var cerrada := true
	var i := 0                            ## hacia qué punto de la ruta va
	var va := 1                           ## y en qué sentido
	var hace := Hace.RONDA
	var lugar := Vector3.INF              ## a dónde acuden
	var meta := 0                         ## en qué punto de la ruta se bajan
	var te_vio := false
	var ve := 0.0
	var reloj := 0.0
	var bajan := 0
	var calma := 0.0
	var avisado := 0.0
	var repasa := 0.0
	var cerca: Array[Guardia] = []        ## los de a pie que tiene al lado
	var quien := -1                       ## el número con que se guarda

	func vivos() -> Array[Guardia]:
		return tropa.filter(func(g: Guardia) -> bool: return is_instance_valid(g) and g.en_pie)

	func chofer() -> Guardia:
		return tropa[0] if is_instance_valid(tropa[0]) else null


var patrullas: Patrullas
var juego: Principal
var grupos: Array[Grupo] = []
var _t := 0.0
var _cuadro := 0
var _reloj_luz := 0.0


# --- Ponerlas -------------------------------------------------------------------------------------------

## Con gente que ya está en el encargo (`quienes`), o nueva que no cuenta para él.
func poner(clase: StringName, ruta: PackedVector2Array, cerrada: bool, cuantos: int, parte: float, tono: int, quienes: Array[Guardia] = []) -> Grupo:
	var g := Grupo.new()
	ruta = _por_donde_cabe(ruta, cerrada)
	g.ruta = ruta
	g.cerrada = cerrada
	g.i = clampi(int(parte * ruta.size()), 1, ruta.size() - 2)
	g.va = 1 if tono % 2 == 0 or cerrada else -1
	g.quien = grupos.size()
	var c := Camioneta.new()
	c.juego = juego
	c.clase = clase
	c.tono = tono
	c.suelta = true
	c.tripulado = true
	var p := ruta[g.i - g.va]
	var hacia := (ruta[g.i] - p).normalized()
	c.position = Vector3(p.x, juego.mundo.altura(p.x, p.y), p.y)
	c.rotation.y = atan2(-hacia.x, -hacia.y)
	add_child(c)
	g.carro = c
	for k in cuantos:
		var h: Guardia
		if k < quienes.size():
			h = quienes[k]
		else:
			h = patrullas._nuevo(PackedVector2Array([p, p + Vector2(6, 2), p + Vector2(-3, 7)]), 211 + grupos.size() * 7 + k)
			h.refuerzo = true
			h.rol = &"lider" if k == cuantos - 1 and cuantos > 2 else &"fusilero"
			h.de_selva = juego.mundo.selva != null
			patrullas.add_child(h)
		h.a_bordo = c
		g.tropa.append(h)
	c.tropa = g.tropa
	c._bajan = g.tropa.size()
	_sentar(g, 0.0)
	grupos.append(g)
	return g


## El mismo camino por el carril de la derecha y rodeando lo que haya: en medio de algunos puestos hay una casa o una torre.
func _por_donde_cabe(ruta: PackedVector2Array, cerrada: bool) -> PackedVector2Array:
	var n := ruta.size()
	var via: Array[Vector2] = []
	for i in n:
		var d := (ruta[posmod(i + 1, n) if cerrada else mini(n - 1, i + 1)] - ruta[posmod(i - 1, n) if cerrada else maxi(0, i - 1)]).normalized()
		var p := ruta[i] + Vector2(-d.y, d.x) * (1.3 if cerrada else 0.0)
		if _pasa(p, p):
			via.append(p)
	var todo := PackedVector2Array()
	for k in via.size():
		todo.append(via[k])
		if k == via.size() - 1 and not cerrada:
			break
		var b := via[(k + 1) % via.size()]
		if not _pasa(via[k], b):
			todo.append_array(_rodeo(via[k], b))
	return todo


## Los puntos de en medio para ir de ahí hasta allá sin tocar nada: busca en una cuadrícula de un metro y se queda con las esquinas.
func _rodeo(a: Vector2, b: Vector2) -> PackedVector2Array:
	var de := a.min(b).floor() - Vector2(22, 22)
	var red := AStarGrid2D.new()
	red.region = Rect2i(Vector2i.ZERO, Vector2i((a.max(b).ceil() + Vector2(22, 22) - de)))
	red.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	red.update()
	for x in red.region.size.x:
		for y in red.region.size.y:
			var p := de + Vector2(x, y)
			if not _pasa(p, p):
				red.set_point_solid(Vector2i(x, y))
	var pasos := red.get_point_path(Vector2i((a - de).round()), Vector2i((b - de).round()), true)
	var salen := PackedVector2Array()
	var k := 0
	var aqui := a
	while k < pasos.size() - 1:
		var mas := k + 1
		for q in range(pasos.size() - 1, k, -1):
			if _pasa(aqui, pasos[q] + de):
				mas = q
				break
		k = mas
		aqui = pasos[k] + de
		if k < pasos.size() - 1:
			salen.append(aqui)
	return salen


## Si cabe un vehículo de ahí hasta allá.
func _pasa(a: Vector2, b: Vector2) -> bool:
	var espacio := juego.get_world_3d().direct_space_state
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = 1
	var costado := (b - a).orthogonal().normalized() * 1.0 if a != b else Vector2(1.0, 0)
	for k in ceili(a.distance_to(b) / 0.45) + 1:
		var p := a.move_toward(b, k * 0.45)
		for c: Vector2 in ([Vector2.ZERO, costado, -costado, costado * 0.5, costado * -0.5] if a != b else [Vector2.ZERO, costado, -costado, costado.orthogonal(), -costado.orthogonal(), costado * 0.5, costado * -0.5, costado.orthogonal() * 0.5, costado.orthogonal() * -0.5]):
			q.position = Vector3(p.x + c.x, juego.mundo.altura(p.x + c.x, p.y + c.y) + 1.0, p.y + c.y)
			if not espacio.intersect_point(q, 1).is_empty():
				return false
	return true


## Los caminos que unen esos puestos, uno tras otro.
static func ruta_por(sitios: Array, cerrada: bool) -> PackedVector2Array:
	var todo := PackedVector2Array()
	for k in sitios.size() - (0 if cerrada else 1):
		var tramo := tramo_entre(sitios[k], sitios[(k + 1) % sitios.size()])
		todo.append_array(tramo if todo.is_empty() else tramo.slice(1))
	if cerrada:
		todo.remove_at(todo.size() - 1)
	return todo


static func tramo_entre(a: StringName, b: StringName) -> PackedVector2Array:
	for i in Abierto.UNEN.size():
		if Abierto.UNEN[i] == [a, b]:
			return Abierto.caminos()[i].duplicate()
		if Abierto.UNEN[i] == [b, a]:
			var c := Abierto.caminos()[i].duplicate()
			c.reverse()
			return c
	return PackedVector2Array([Abierto.donde(a), Abierto.donde(b)])


func en_el_territorio() -> void:
	for k in EN_EL_TERRITORIO.size():
		var d: Array = EN_EL_TERRITORIO[k]
		poner(d[0], ruta_por(d[1], d[4]), d[4], d[2], d[3], k)


## En el valle y en la nieve: los que ya recorrían el camino a pie van sobre ruedas.
func en_el_camino(clase: StringName, desde: float, hasta: float, parte: float, tono: int, quienes: Array[Guardia]) -> void:
	var ruta := PackedVector2Array()
	var n := maxi(4, int(absf(hasta - desde) / 9.0))
	for k in n + 1:
		var z := lerpf(desde, hasta, float(k) / n)
		ruta.append(Vector2(juego.mundo.via(z), z))
	poner(clase, ruta, false, quienes.size(), parte, tono, quienes)


# --- Cada cuadro ----------------------------------------------------------------------------------------

func carros() -> Array[Camioneta]:
	var lista: Array[Camioneta] = []
	for g in grupos:
		lista.append(g.carro)
	return lista


func avanzar(delta: float) -> void:
	_t += delta
	_cuadro += 1
	var yo := juego.jugador.global_position
	var tapa := 1.0 if juego.clima.lluvia != Clima.Lluvia.NADA else 0.0
	for g in grupos:
		if g.hace == Hace.FIN:
			continue
		if g.carro.contigo and g.carro.tripulado == false and g.hace in [Hace.A_PIE, Hace.VUELVEN]:
			_a_pie_del_todo(g)            # te la llevaste
			continue
		var d := g.carro.global_position.distance_to(yo)
		# Lejos y sin que la mires, avanza a saltos: no se nota y no cuesta
		g.reloj += delta
		var cada := 1 if d < 520.0 or g.carro._fino.visible or g.carro._lejos.visible else 5
		if (_cuadro + g.quien) % cada != 0:
			continue
		_vivir(g, delta * cada, d, yo, tapa)
	_reloj_luz -= delta
	if _reloj_luz <= 0.0:
		_reloj_luz = 0.25
		_luces(yo)


func _vivir(g: Grupo, delta: float, d: float, yo: Vector3, tapa: float) -> void:
	match g.hace:
		Hace.RONDA, Hace.ACUDE:
			if not _en_marcha(g):
				return
			_mirar(g, delta, d, tapa)
			_conducir(g, delta, yo)
			_sentar(g, delta)
			if d < AVISA and _t > g.avisado and g.carro.rapidez > 2.0 and not juego.en_escena():
				g.avisado = _t + 75.0
				juego.hud.avisar("Se oye un motor: viene %s por el camino" % g.carro.como_se_llama("una"), Hud.AMBAR, 4.0)
		Hace.BAJAN:
			_bajar(g, delta)
		Hace.A_PIE:
			_a_pie(g, delta)
		Hace.VUELVEN:
			_volver(g, delta)


func _sentar(g: Grupo, delta: float) -> void:
	for k in g.tropa.size():
		var h := g.tropa[k]
		if is_instance_valid(h) and h.a_bordo == g.carro:
			h.sentar(g.carro.asiento(k), g.carro.como_va(k), delta)


## Falso si ya no puede seguir: cayó el chofer o se rompió el motor.
func _en_marcha(g: Grupo) -> bool:
	var c := g.chofer()
	if c != null and c.en_pie and g.carro.motor > 0.0:
		# Cayó uno de los que iban: los demás paran y se bajan. En la moto, además, el caído no se queda sentado
		for k in range(1, g.tropa.size()):
			var h := g.tropa[k]
			if is_instance_valid(h) and not h.en_pie and h.a_bordo == g.carro:
				if g.carro.clase == &"moto":
					g.carro.sacar(h, k)
				_parar(g, juego.jugador.global_position, false)
				return false
		return true
	var iba := g.carro.rapidez
	g.lugar = juego.jugador.global_position
	g.te_vio = false
	g.bajan = 0
	if c == null or not c.en_pie:
		if g.carro.clase == &"moto":
			# Se va al suelo con los dos
			g.carro.rapidez = 0.0
			g.carro.tumbar(true)
			g.carro._polvo.emitting = false
			for k in g.tropa.size():
				var h := g.tropa[k]
				if not is_instance_valid(h) or h.a_bordo != g.carro:
					continue
				if h.en_pie:
					h.bajar(g.carro.to_global(Vector3(1.2, 0, 0.6)))
					h.aturdir(1.6 if iba > 4.0 else 0.5, 3.0)
				else:
					g.carro.sacar(h, k)
			g.bajan = g.tropa.size()
			if iba > 2.0:
				juego.sonar_en(&"golpe", g.carro.global_position, -6.0 - g.carro.global_position.distance_to(juego.jugador.global_position) / 16.0, 0.7)
	g.hace = Hace.BAJAN
	g.reloj = 0.0
	g.avisado = _t + 30.0
	return false


## De qué tan rápido puede ir: menos en las curvas, en las cuestas y al llegar.
func _conducir(g: Grupo, delta: float, yo: Vector3) -> void:
	var c := g.carro
	var aqui := Vector2(c.global_position.x, c.global_position.z)
	var n := g.ruta.size()
	var tope: float = (c.ficha().ronda as float) * (1.0 if g.hace == Hace.RONDA else 1.45) * ((c.ficha().nieve as float) if juego.mundo.nevado else 1.0)
	# El punto que sigue, corrido a su derecha; si algo estorba, por el otro lado
	var guarda := 0
	while aqui.distance_to(_carril(g, g.i)) < 5.5 + c.rapidez * 0.35 and guarda < 4:
		guarda += 1
		if g.hace == Hace.ACUDE and g.i == g.meta:
			_parar(g, g.lugar, g.te_vio)
			return
		_sigue(g, n)
	var p := _carril(g, g.i)
	var frente := Vector2(-c.global_basis.z.x, -c.global_basis.z.z).normalized()
	var giro := absf(frente.angle_to(p - aqui))
	var otro := _carril(g, _el_de_despues(g, n))
	giro = maxf(giro, absf((p - aqui).angle_to(otro - p)) * 0.7)
	tope *= clampf(1.25 - giro * 0.95, 0.30, 1.0) * clampf(1.1 - absf(c.global_basis.z.y) * 1.1, 0.5, 1.0)
	# Te tiene delante, a ti o a uno de los suyos: frena
	if _estorba(c, yo):
		tope = 0.0
	g.repasa -= delta
	if g.repasa <= 0.0:                     # quiénes andan cerca, dos veces por segundo
		g.repasa = 0.5
		g.cerca.assign(patrullas.guardias.filter(func(h: Guardia) -> bool: return h.en_pie and h.a_bordo == null and h.global_position.distance_squared_to(c.global_position) < 900.0))
	for h in g.cerca:
		if is_instance_valid(h) and h.en_pie and h.a_bordo == null and _estorba(c, h.global_position):
			tope = 0.0
	if g.hace == Hace.ACUDE and c.global_position.distance_to(g.lugar) < SE_BAJAN_A * 0.6:
		_parar(g, g.lugar, g.te_vio)
		return
	c.marcha = Camioneta.Marcha.ANDA
	c.rodar(p, tope, delta)


static func _estorba(c: Camioneta, q: Vector3) -> bool:
	var l := c.to_local(q)
	return l.z < 0.0 and l.z > -5.0 - c.rapidez * 0.9 and absf(l.x) < 1.4 and absf(l.y) < 3.0


## El punto al que va; si hay una parada ahí, por el otro lado.
func _carril(g: Grupo, i: int) -> Vector2:
	var p := g.ruta[i]
	for c: Camioneta in juego.volante.carros:
		var q := Vector2(c.global_position.x, c.global_position.z)
		if not c.contigo and q.distance_to(p) < 4.0:
			return p + ((p - q).normalized() if p != q else Vector2.RIGHT) * 3.2
	return p


func _el_de_despues(g: Grupo, n: int) -> int:
	return posmod(g.i + g.va, n) if g.cerrada else clampi(g.i + g.va, 0, n - 1)


func _sigue(g: Grupo, n: int) -> void:
	if g.cerrada:
		g.i = posmod(g.i + g.va, n)
		return
	if g.i + g.va < 0 or g.i + g.va >= n:
		g.va = -g.va
	g.i += g.va


# --- Ver, oír y avisar ----------------------------------------------------------------------------------

func _mirar(g: Grupo, delta: float, d: float, tapa: float) -> void:
	if d > 340.0 or juego.en_escena():
		g.ve = maxf(0.0, g.ve - delta * 0.2)
		return
	if (_cuadro + g.quien) % 9 != 0:
		return
	var ven := false
	var limite := 1.0
	for h in g.vivos():
		limite = maxf(1.0, h._limite(tapa) * VE_A)
		if d < limite and h._lo_ve(d / VE_A, tapa):
			ven = true
			break
	g.ve = clampf(g.ve + (0.15 * (0.35 + 3.0 * pow(maxf(0.0, 1.0 - d / limite), 1.2)) if ven else -0.03), 0.0, 1.0)
	for h in g.tropa:
		if is_instance_valid(h) and h.en_pie:
			h.sospecha = g.ve * 99.0       # para que el HUD lo diga
	if g.ve >= 1.0:
		_parar(g, juego.jugador.global_position, true)


## Algo pasó ahí: los dos grupos más cercanos que puedan llegar por su camino van a ver. Devuelve cuántos van.
func acudan(lugar: Vector3, radio := VAN_HASTA, te_vio := false) -> int:
	var van := grupos.filter(func(g: Grupo) -> bool: return g.hace == Hace.ACUDE).size()
	var libres := grupos.filter(func(g: Grupo) -> bool: return g.hace == Hace.RONDA and g.carro.global_position.distance_to(lugar) < radio)
	libres.sort_custom(func(a: Grupo, b: Grupo) -> bool: return a.carro.global_position.distance_squared_to(lugar) < b.carro.global_position.distance_squared_to(lugar))
	var salen := 0
	for g: Grupo in libres:
		if van >= A_LA_VEZ:
			break
		var k := _mas_cerca(g, Vector2(lugar.x, lugar.z))
		if g.ruta[k].distance_to(Vector2(lugar.x, lugar.z)) > 330.0:
			continue                       # su camino no pasa por ahí
		g.lugar = lugar
		g.te_vio = te_vio
		g.meta = k
		g.hace = Hace.ACUDE
		g.va = _por_donde(g, k)
		van += 1
		salen += 1
	# Los que ya iban saben el sitio nuevo
	for g in grupos:
		if g.hace == Hace.ACUDE and g.lugar.distance_to(lugar) > 40.0 and g.lugar.distance_to(lugar) < 260.0:
			g.lugar = lugar
			g.meta = _mas_cerca(g, Vector2(lugar.x, lugar.z))
			g.va = _por_donde(g, g.meta)
	return salen


func oyeron(lugar: Vector3, radio: float) -> void:
	acudan(lugar + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20)), radio * OYEN)


func _mas_cerca(g: Grupo, p: Vector2) -> int:
	var k := 0
	for q in g.ruta.size():
		if g.ruta[q].distance_squared_to(p) < g.ruta[k].distance_squared_to(p):
			k = q
	return k


func _por_donde(g: Grupo, k: int) -> int:
	if not g.cerrada:
		return 1 if k >= g.i else -1
	var n := g.ruta.size()
	return 1 if posmod(k - g.i, n) <= n / 2 else -1


# --- Bajar, pelear y volver -----------------------------------------------------------------------------

func _parar(g: Grupo, lugar: Vector3, te_vio: bool) -> void:
	g.lugar = lugar
	g.te_vio = te_vio
	g.hace = Hace.BAJAN
	g.bajan = 0
	g.reloj = 0.0


func _bajar(g: Grupo, delta: float) -> void:
	var c := g.carro
	if c.rapidez > 0.0:
		var va := Vector2(-c.global_basis.z.x, -c.global_basis.z.z)
		c.rodar(Vector2(c.global_position.x, c.global_position.z) + va * 20.0, 0.0, delta)
		_sentar(g, delta)
		if c.rapidez > 0.05:
			g.reloj = 0.0
			return
		c.rapidez = 0.0
		c._polvo.emitting = false
	_sentar(g, delta)
	while g.bajan < g.tropa.size() and g.reloj > 0.25 + 0.4 * g.bajan:
		var h := g.tropa[g.bajan]
		if is_instance_valid(h) and h.a_bordo == c:
			if h.en_pie:
				var m: Vector2 = c.ficha().mide
				h.bajar(c.to_global(Vector3((m.x + 0.7) * (-1.0 if g.bajan % 2 == 0 else 1.0), 0, -0.2 + 1.0 * (g.bajan / 2))))
			else:
				c.sacar(h, g.bajan)
		g.bajan += 1
	if g.bajan < g.tropa.size():
		return
	c.marcha = Camioneta.Marcha.PARADA
	c.tripulado = false
	g.hace = Hace.A_PIE
	g.calma = 0.0
	g.ve = 0.0
	var vivos := g.vivos()
	for k in vivos.size():
		vivos[k].sospecha = maxf(vivos[k].sospecha, 30.0)
		if g.te_vio:
			vivos[k].alertar(g.lugar, k == 0)
		elif g.lugar != Vector3.INF:
			vivos[k].acudir(g.lugar)
	if vivos.is_empty() and c.motor > 0.0 and c.global_position.distance_to(juego.jugador.global_position) < 260.0:
		juego.hud.avisar("%s quedó sin nadie: te %s puedes llevar" % [c.como_se_llama("La"), "lo" if c.clase == &"cuatro" else "la"], Colores.VERDE, 5.0)


func _a_pie(g: Grupo, delta: float) -> void:
	var vivos := g.vivos()
	if vivos.is_empty():
		g.hace = Hace.FIN
		return
	var tranquilos := vivos.all(func(h: Guardia) -> bool: return h.estado == Guardia.Estado.PATRULLA and h.sospecha < 15.0)
	g.calma = g.calma + delta if tranquilos else 0.0
	if g.calma < CALMA:
		return
	if g.carro.motor <= 0.0 or g.carro.contigo:
		_a_pie_del_todo(g)
		return
	g.hace = Hace.VUELVEN
	g.reloj = 0.0
	for k in vivos.size():
		var p := g.carro.to_global(Vector3(-1.1 if k % 2 == 0 else 1.1, 0, 0.2))
		vivos[k].ruta = PackedVector2Array([Vector2(p.x, p.z), Vector2(p.x, p.z)])
		vivos[k]._tramo = 0
		vivos[k]._espera = 0.0
		vivos[k].nervioso = maxf(vivos[k].nervioso, 1.8)


func _volver(g: Grupo, delta: float) -> void:
	var vivos := g.vivos()
	if vivos.is_empty():
		g.hace = Hace.FIN
		return
	for h in vivos:
		if h.a_bordo == null and h.estado != Guardia.Estado.PATRULLA:
			# Algo los inquietó otra vez: los que ya estaban arriba se bajan
			for o in vivos:
				if o.a_bordo == g.carro:
					o.bajar(g.carro.to_global(Vector3(1.2, 0, 0)))
			g.carro.tripulado = false
			g.hace = Hace.A_PIE
			g.calma = 0.0
			return
	if g.carro.motor <= 0.0:
		_a_pie_del_todo(g)
		return
	# El primero que llega toma el volante
	var faltan := 0
	for h in vivos:
		if h.a_bordo == g.carro:
			continue
		var d := Vector2(h.global_position.x - g.carro.global_position.x, h.global_position.z - g.carro.global_position.z).length()
		if d < 3.2 or (g.reloj > 80.0 and h.global_position.distance_to(juego.jugador.global_position) > 150.0):
			h.a_bordo = g.carro
			g.carro.tripulado = true
		else:
			faltan += 1
	var en_orden: Array[Guardia] = []
	en_orden.assign(vivos.filter(func(h: Guardia) -> bool: return h.a_bordo == g.carro))
	en_orden.append_array(vivos.filter(func(h: Guardia) -> bool: return h.a_bordo != g.carro))
	g.tropa = en_orden
	g.carro.tropa = en_orden
	g.carro._bajan = en_orden.size()
	_sentar(g, delta)
	if faltan > 0:
		if g.reloj > 150.0:
			_a_pie_del_todo(g)
		return
	g.carro.tumbar(false)
	g.hace = Hace.RONDA
	g.lugar = Vector3.INF
	g.i = _mas_cerca(g, Vector2(g.carro.global_position.x, g.carro.global_position.z))


## Ya no tienen en qué: siguen caminando por su camino, y de lejos duermen como los demás.
func _a_pie_del_todo(g: Grupo) -> void:
	g.hace = Hace.FIN
	g.carro.tripulado = false
	var k := _mas_cerca(g, Vector2(g.carro.global_position.x, g.carro.global_position.z))
	var tramo := PackedVector2Array()
	for q in range(-6, 7, 3):
		var j := k + q
		if g.cerrada:
			j = posmod(j, g.ruta.size())
		elif j < 0 or j >= g.ruta.size():
			continue
		tramo.append(g.ruta[j] + Vector2(2.2, 1.0))
	var vuelta := tramo.duplicate()
	vuelta.reverse()
	tramo.append_array(vuelta.slice(1, -1))
	for h in g.vivos():
		if h.a_bordo == g.carro:
			h.bajar(g.carro.to_global(Vector3(1.3, 0, 0.3)))
		h.nervioso = minf(h.nervioso, 1.4)
		if tramo.size() > 1:
			h.ruta = tramo
			h._tramo = 0
		if patrullas.dormidos != null:
			var f := Dormidos.Ficha.new()
			f.ruta = h.ruta
			f.semilla = h.variante
			f.sitio = &"camino"
			f.rol = h.rol
			f.guardia = h
			f.despierto = true
			f.p = h.global_position
			f.visto = patrullas.dormidos._t
			patrullas.dormidos.fichas.append(f)


# --- Cómo se ven ----------------------------------------------------------------------------------------

## Cuánto detalle lleva cada una, según lo grande que se ve. Lo llama Patrullas con los demás.
func detallar(camara: Camera3D, por_metro: float) -> void:
	for c: Camioneta in carros() + juego.volante.carros:
		var p := c.global_position + Vector3(0, 0.8, 0)
		var d := camara.global_position.distance_to(p)
		c.detallar(1.6 * por_metro / maxf(d, 0.5), d < 9.0 or camara.is_position_in_frustum(p) or camara.is_position_in_frustum(p + Vector3(0, 1.4, 0)) or camara.is_position_in_frustum(p - c.global_basis.z * 2.0) or camara.is_position_in_frustum(p + c.global_basis.z * 2.0))
		if d < 60.0 and not c.conocido and c.libre() and not juego.en_escena():
			c.conocido = true


func _luces(yo: Vector3) -> void:
	var noche := juego.de_noche() or juego.campana.es_noche()
	var encienden: Array[Camioneta] = []
	for g in grupos:
		if noche and g.hace in [Hace.RONDA, Hace.ACUDE, Hace.BAJAN] and g.carro.tripulado:
			encienden.append(g.carro)
		elif not g.carro.contigo:
			g.carro.alumbrar(false, false)
	encienden.sort_custom(func(a: Camioneta, b: Camioneta) -> bool: return a.global_position.distance_squared_to(yo) < b.global_position.distance_squared_to(yo))
	for k in encienden.size():
		encienden[k].alumbrar(true, k < FOCOS and encienden[k].global_position.distance_to(yo) < 170.0)


# --- Guardar y seguir -----------------------------------------------------------------------------------

func a_datos() -> Array:
	return grupos.map(func(g: Grupo) -> Dictionary:
		var c := g.carro
		return {"vivos": g.vivos().size(), "fin": g.hace == Hace.FIN, "motor": c.motor, "donde": [c.global_position.x, c.global_position.z, c.rotation.y], "i": g.i, "va": g.va, "tumbada": c.tumbada, "conocido": c.conocido})


## Los que quedaban siguen su ronda desde ahí; los que ya no tenían en qué andar, a pie.
func de_datos(lista: Array) -> void:
	for k in mini(lista.size(), grupos.size()):
		var d: Dictionary = lista[k]
		var g := grupos[k]
		var c := g.carro
		c.conocido = d.conocido
		c.dejar_como(d.donde, d.motor, d.tumbada)
		g.i = clampi(d.i, 0, g.ruta.size() - 1)
		g.va = d.va
		# Los que cayeron antes de guardar no vuelven
		while g.tropa.size() > maxi(d.vivos, 0):
			var h: Guardia = g.tropa.pop_back()
			patrullas.guardias.erase(h)
			h.queue_free()
		c.tropa = g.tropa
		c._bajan = g.tropa.size()
		if g.tropa.is_empty() or d.fin or c.motor <= 0.0:
			c.tripulado = false
			c.marcha = Camioneta.Marcha.PARADA
			if g.tropa.is_empty():
				g.hace = Hace.FIN
			else:
				_a_pie_del_todo(g)
		else:
			_sentar(g, 0.0)
