class_name Ruina
extends Node3D
## Una construcción en ruinas para esconderse y disparar. El frente, con el boquete, mira hacia +Z; se entra por atrás.
## Se arma con cinco piezas que se repiten en todo el mapa (`Kit`): el muro con boquete, el muro mordido, la repisa de escombros, el techo
## con su abertura y el piso. Cada pieza se dibuja de una sola vez para todas las ruinas de un cuadro. No se rompen: la bala deja su hueco.

const LADO := 4.0                         ## cada pieza cubre 4 x 4 m
const ALTO := 3.0
const PLANTA := 3.24                      ## de un piso al otro
const GROSOR := 0.32
const BAJA := 0.45                        ## alto de la repisa para tirar acostado
const ALTA := 1.0                         ## y agachado
const HONDO_REPISA := 0.55                ## cuánto entra la repisa desde el centro del muro
const HUNDE := 1.6                        ## cuánto entra en la tierra
const ABRE := 1.4                         ## ancho útil del boquete

## Qué hay en cada mapa: [sitio, hacia dónde mira el boquete, forma, alto de la repisa]
## Formas: cuarto (4 x 4), doble (8 x 4, con las dos repisas), torre (dos pisos) y muro (suelto, sin techo).
const EN_EL_VALLE: Array = [
	# Frente al caserío de los Escombros, de 416 a 922 m
	[Vector2(550, 538), Vector2(222, 135), &"torre", ALTA], [Vector2(417, 525), Vector2(222, 135), &"doble", ALTA], [Vector2(323, 703), Vector2(222, 135), &"cuarto", BAJA],
	[Vector2(523, 729), Vector2(222, 135), &"cuarto", ALTA], [Vector2(352, 1033), Vector2(222, 135), &"doble", ALTA], [Vector2(492, -181), Vector2(222, 135), &"cuarto", ALTA],
	[Vector2(-470, 446), Vector2(222, 135), &"torre", ALTA],
	# Frente a la aldea
	[Vector2(-531, 487), Vector2(-190, 120), &"cuarto", ALTA], [Vector2(495, -290), Vector2(-190, 120), &"cuarto", BAJA],
	# Frente al campamento del norte
	[Vector2(407, -668), Vector2(50, -1440), &"doble", ALTA], [Vector2(535, -952), Vector2(50, -1440), &"cuarto", ALTA],
	# El caserío: lo que queda en pie
	[Vector2(200, 108), Vector2(150, 250), &"cuarto", ALTA], [Vector2(230, 98), Vector2(222, 300), &"muro", ALTA], [Vector2(252, 116), Vector2(420, 160), &"cuarto", BAJA], [Vector2(206, 142), Vector2(60, 180), &"doble", ALTA],
	[Vector2(238, 150), Vector2(330, 420), &"torre", ALTA], [Vector2(262, 146), Vector2(400, 60), &"muro", ALTA], [Vector2(184, 124), Vector2(20, 60), &"muro", BAJA], [Vector2(220, 172), Vector2(180, 420), &"muro", ALTA],
	# El duelo: dos puestos en la ladera del oeste, con la otra ladera a dos kilómetros
	[Vector2(-764, 1298), Vector2(509, 25), &"cuarto", ALTA], [Vector2(-790, 1315), Vector2(509, 25), &"muro", ALTA]]
const EN_LA_NIEVE: Array = [[Vector2(-340, 316), Vector2(-40, 420), &"cuarto", ALTA], [Vector2(472, 366), Vector2(-40, 420), &"doble", ALTA], [Vector2(-357, 749), Vector2(-40, 420), &"torre", ALTA], [Vector2(394, 758), Vector2(-40, 420), &"cuarto", BAJA]]
const EN_LA_SELVA: Array = [[Vector2(119, 573), Vector2(-20, 470), &"cuarto", ALTA], [Vector2(134, 446), Vector2(-20, 470), &"doble", ALTA], [Vector2(123, 277), Vector2(-20, 470), &"cuarto", BAJA]]
const TONOS := {&"valle": Color("cdbfa6"), &"nieve": Color("c3c8cc"), &"selva": Color("a3ab86")}


## Un sitio desde donde se tira: el centro del boquete y hacia dónde sale.
class Tronera:
	var centro: Vector3                     ## a la altura del piso, en el mundo
	var sale: Vector2                       ## hacia afuera, en planta (x, z)
	var repisa := 0.0                       ## alto de la repisa sobre el piso
	var techada := true
	var abre := ABRE                        ## ancho útil
	var fondo := HONDO_REPISA               ## cuánto entra la repisa
	var alza := Cobijo.ALZA                 ## cuánto quedan los ojos por encima de la repisa: más, si lo de abajo está muy abajo

	## Metros hacia adentro (negativos afuera) y corrido de lado.
	func donde(p: Vector3) -> Vector2:
		var d := Vector2(p.x - centro.x, p.z - centro.z)
		return Vector2(-d.dot(sale), d.dot(Vector2(-sale.y, sale.x)))


var forma := &"cuarto"
var repisa := ALTA
var medio := Vector2(2.0, 2.0)            ## medio ancho y medio fondo
var pisos := 1
var troneras: Array[Tronera] = []
var _muros := Muralla.new()
var _piezas: Dictionary                   ## pieza -> lugares, en el mundo


# --- Ponerlas en el mapa -----------------------------------------------------------------------

static func de(mapa: StringName) -> Array:
	if mapa == &"valle" and Abierto.puesto:
		return Abierto.RUINAS
	if mapa == &"selva" and Selva.con_ribera:
		return []
	if mapa == &"selva" and Selva.con_finca:
		return [[Selva.POSTE, Selva.FINCA, &"cuarto", ALTA]]
	return {&"valle": EN_EL_VALLE, &"nieve": EN_LA_NIEVE, &"selva": EN_LA_SELVA}[mapa]


## La levanta en ese sitio. El piso va a la altura de lo más alto que pisa, que es por donde se entra.
static func levantar(m: Mundo, datos: Array, piezas: Dictionary) -> Ruina:
	var r := Ruina.new()
	var p: Vector2 = datos[0]
	var va := (datos[1] as Vector2) - p
	r.forma = datos[2]
	r.repisa = datos[3]
	r.medio = Vector2(4.0 if r.forma == &"doble" else 2.0, 2.0)
	r.pisos = 2 if r.forma == &"torre" else 1
	r._piezas = piezas
	r.rotation.y = atan2(va.x, va.y)
	var alto := -INF
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.0, 0.0, 1.0]:
			var q := p + Vector2(x * r.medio.x, z * r.medio.y).rotated(-r.rotation.y)
			alto = maxf(alto, m.altura(q.x, q.y))
	r.position = Vector3(p.x, alto + 0.04 if r.forma != &"muro" else m.altura(p.x, p.y), p.y)
	m.add_child(r)
	r._armar(m)
	return r


func _poner(pieza: StringName, lugar: Transform3D) -> void:
	(_piezas[pieza] as Array).append(transform * lugar)


func _armar(m: Mundo) -> void:
	add_child(_muros)
	var d := LADO * 0.5
	match forma:
		&"muro":
			_boquete(Vector3(0, 0, 0), repisa, false)
			_cimiento(Vector3.ZERO, 0.08)
			# Un pedazo del costado, para que no quede solo como un cartón
			_mordido(Transform3D(Basis(Vector3.UP, PI * 0.5).scaled_local(Vector3(0.6, 0.8, 1.0)), Vector3(-1.84, 0, -1.35)))
		&"cuarto":
			_boquete(Vector3(0, 0, d - 0.16), repisa)
			_cuarto(m, 0.0, 0.0, true)
		&"doble":
			for lado: float in [-1.0, 1.0]:
				_boquete(Vector3(lado * d, 0, d - 0.16), ALTA if lado < 0.0 else BAJA)
				_poner(&"piso", Transform3D(Basis(), Vector3(lado * d, 0, 0)))
				_cimiento(Vector3(lado * d, 0, 0))
				_techo(Vector3(lado * d, ALTO, 0))
			_costados(4.0, 0.0)
			_mordido(Transform3D(Basis().scaled_local(Vector3(0.85, 1, 1)), Vector3(-2.2, 0, -d + 0.16)))
			_mordido(Transform3D(Basis().scaled_local(Vector3(0.45, 1, 1)), Vector3(3.0, 0, -d + 0.16)))
			_muros.bulto(Vector3(8.1, 1.8, 4.1), Transform3D(Basis(), Vector3(0, -0.9, 0)), &"hormigon")
			_losa(m, Vector3(0.8, 0.0, -2.0), 1.7, 2.3)
		&"torre":
			_boquete(Vector3(0, 0, d - 0.16), BAJA)
			_cuarto(m, 0.0, 0.0, false)
			_boquete(Vector3(0, PLANTA, d - 0.16), ALTA)
			_cuarto(m, PLANTA, 0.0, true)
			_rampa(m)
	# Escombros alrededor, sin choque
	var azar := RandomNumberGenerator.new()
	azar.seed = hash(position)
	for k in 3:
		var a := azar.randf_range(-0.5, PI + 0.5)
		var p := Vector3(cos(a) * (medio.x + azar.randf_range(0.7, 1.9)), 0, sin(a) * (medio.y + azar.randf_range(0.7, 1.9)))
		var q := transform * p
		p.y = m.altura(q.x, q.z) - position.y - 0.12
		_poner(&"repisa", Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled_local(Vector3(azar.randf_range(0.4, 0.75), azar.randf_range(0.55, 0.85), azar.randf_range(0.6, 1.0))), p))


## Piso, costados, el pedazo de atrás que deja el paso y, si toca, el techo con su abertura.
func _cuarto(m: Mundo, y: float, x: float, techado: bool) -> void:
	_poner(&"piso", Transform3D(Basis(), Vector3(x, y, 0)))
	if y == 0.0:
		_cimiento(Vector3(x, 0, 0))
		_muros.bulto(Vector3(4.1, 1.8, 4.1), Transform3D(Basis(), Vector3(x, -0.9, 0)), &"hormigon")
		_losa(m, Vector3(x + (0.88 if forma == &"torre" else -0.88), 0.0, -2.0), 1.7, 1.5)
	else:
		_muros.bulto(Vector3(4.1, 0.24, 4.1), Transform3D(Basis(), Vector3(x, y - 0.12, 0)), &"hormigon")
	_costados(2.0, y)
	# En la torre se entra por la derecha abajo y por la izquierda arriba, que es donde llega la rampa
	var lado := 1.0 if y > 0.0 or forma != &"torre" else -1.0
	_mordido(Transform3D(Basis().scaled_local(Vector3(0.52, 1, 1)), Vector3(x + lado * 0.94, y, -1.84)))
	if techado:
		_techo(Vector3(x, y + ALTO, 0))


func _costados(w: float, y: float) -> void:
	for lado: float in [-1.0, 1.0]:
		# Un poco más cortos y metidos, para que sus caras no se peleen con las del frente
		_mordido(Transform3D(Basis(Vector3.UP, lado * PI * 0.5).scaled_local(Vector3(0.92, 1, 1)), Vector3(lado * (w - 0.175), y, 0)))


func _boquete(p: Vector3, alto: float, techada := true) -> void:
	_poner(&"boquete", Transform3D(Basis(), p))
	for c: AABB in Kit.choques_boquete():
		_muros.bulto(c.size, Transform3D(Basis(), p + c.get_center()), &"hormigon")
	var fondo := HONDO_REPISA / 0.85       # la pieza mide 85 cm; aquí entra menos, para poder arrimarse
	_poner(&"repisa", Transform3D(Basis.from_scale(Vector3(1.0, 1.0 if alto == BAJA else 1.22, fondo)), p))
	if alto > BAJA:
		_poner(&"repisa", Transform3D(Basis(Vector3.UP, PI).scaled_local(Vector3(1, 1, fondo)), p + Vector3(0, ALTA - BAJA, -0.55 * fondo)))
	_muros.bulto(Vector3(2.3, alto + 0.6, HONDO_REPISA + 0.20), Transform3D(Basis(), p + Vector3(0, (alto - 0.6) * 0.5, (0.20 - HONDO_REPISA) * 0.5)), &"hormigon")
	var t := Tronera.new()
	t.centro = transform * p
	var va := basis * Vector3(0, 0, 1)
	t.sale = Vector2(va.x, va.z).normalized()
	t.repisa = alto
	t.techada = techada
	troneras.append(t)


## Lo que va del piso al terreno: el mismo piso, de cabeza y estirado hacia abajo.
func _cimiento(p: Vector3, fondo := 1.0) -> void:
	_poner(&"piso", Transform3D(Basis(Vector3.BACK, PI).scaled_local(Vector3(1.0, (HUNDE - Kit.ZOCALO) / 0.24, fondo)), p - Vector3(0, HUNDE, 0)))
	_muros.bulto(Vector3(4.0, HUNDE - Kit.ZOCALO, 4.0 * fondo), Transform3D(Basis(), p - Vector3(0, (HUNDE + Kit.ZOCALO) * 0.5, 0)), &"hormigon")


func _mordido(lugar: Transform3D) -> void:
	_poner(&"mordido", lugar)
	for c: AABB in Kit.choques_mordido():
		# La medida va en la caja, no en el nodo: los choques no admiten escala
		var escala := lugar.basis.get_scale()
		var medida := c.size * escala
		_muros.bulto(medida, Transform3D(lugar.basis.orthonormalized(), lugar * c.get_center()), &"hormigon")


func _techo(p: Vector3) -> void:
	_poner(&"techo", Transform3D(Basis(), p))
	for c: AABB in Kit.choques_techo():
		_muros.bulto(c.size, Transform3D(Basis(), p + c.get_center()), &"hormigon")


## Una losa inclinada desde `arriba` hasta el terreno, `largo` metros hacia atrás. Devuelve dónde toca abajo.
func _losa(m: Mundo, arriba: Vector3, largo: float, ancho: float) -> Vector3:
	var q := transform * Vector3(arriba.x, 0, arriba.z - largo)
	var abajo := Vector3(arriba.x, minf(arriba.y - 0.05, m.altura(q.x, q.z) - position.y - 0.08), arriba.z - largo)
	var va := abajo - arriba
	var giro := Basis(Vector3.RIGHT, -atan2(-va.y, largo))
	var centro := (arriba + abajo) * 0.5
	_poner(&"piso", Transform3D(giro.scaled_local(Vector3(ancho / 4.1, 1.0, va.length() / 4.1)), centro))
	_muros.bulto(Vector3(ancho, 0.24, va.length()), Transform3D(giro, centro - giro.y * 0.12), &"hormigon")
	return abajo


## Una losa caída por la que se sube al segundo piso.
func _rampa(m: Mundo) -> void:
	var arriba := Vector3(-1.15, PLANTA, -2.0)
	var abajo := _losa(m, arriba, 5.6, 1.45)
	for k in 2:
		_poner(&"repisa", Transform3D(Basis(Vector3.UP, PI * 0.5 * (1 + k * 2)).scaled_local(Vector3(0.8, 1.5 - k * 0.7, 0.7)), arriba.lerp(abajo, 0.30 + 0.30 * k) * Vector3(1, 0, 1) + Vector3(0, abajo.y * (0.3 + 0.3 * k), 0)))


# --- Preguntas -------------------------------------------------------------------------------------

## Verdadero si ese punto está bajo su techo. Por la abertura entra el cielo.
func adentro(p: Vector3) -> bool:
	if forma == &"muro":
		return false
	var l := to_local(p)
	if absf(l.x) > medio.x or absf(l.z) > medio.y or l.y < -0.6 or l.y > ALTO + (pisos - 1) * PLANTA:
		return false
	if l.y > ALTO * 0.98 or pisos == 1:
		var c := Vector2(l.x if forma != &"doble" else absf(l.x) - 2.0, l.z) - Kit.ABERTURA
		return c.length() > Kit.RADIO * 0.85
	return true


## A qué altura se pisa ahí, para quien camina sin física: el piso si está adentro, o INF.
func suelo(x: float, z: float, y: float) -> float:
	if forma == &"muro":
		return INF
	var l := to_local(Vector3(x, position.y, z))
	if absf(l.x) > medio.x + 0.05 or absf(l.z) > medio.y + 0.05:
		return INF
	return position.y + (PLANTA if pisos == 2 and y > position.y + PLANTA * 0.7 else 0.0)


# --- El kit: cinco mallas livianas -----------------------------------------------------------------

class Kit:
	const PIEZAS: Array[StringName] = [&"boquete", &"mordido", &"repisa", &"techo", &"piso"]
	const ABERTURA := Vector2(0.0, -0.75)    ## centro del hueco del techo, en planta
	const RADIO := 0.78
	const FILAS := 8                         ## hiladas de bloques a los lados del boquete
	const FILA := 0.27
	const PIE := 0.30                        ## dónde empieza el boquete
	const ZOCALO := 0.24                     ## lo que baja cada muro del nivel del piso: lo de más abajo es el cimiento
	const YESO := Color(0.97, 0.90, 0.79)
	const BLOQUE := Color(0.72, 0.70, 0.66)
	const HIERRO := Color(0.30, 0.17, 0.11)
	const SOMBRA := 0.40                     ## lo de adentro, a oscuras

	static var _mallas := {}

	## `lejos`: la misma pieza sin bloques sueltos, hierros ni cascotes, para cuando se ve a cientos de metros sin lente.
	static func malla(cual: StringName, lejos := false) -> ArrayMesh:
		var clave := StringName(cual + "_lejos") if lejos else cual
		if not _mallas.has(clave):
			var o := Obra.new()
			o.lejos = lejos
			match cual:
				&"boquete": _boquete(o)
				&"mordido": _mordido(o)
				&"repisa": _repisa(o)
				&"techo": _techo(o)
				&"piso": _piso(o)
			_mallas[clave] = o.malla()
		return _mallas[clave]


	static var _material: StandardMaterial3D

	## Hormigón gastado. El color va en los vértices, y el tono de cada ruina, en la copia.
	static func material() -> StandardMaterial3D:
		if _material == null:
			_material = Colores._pbr("ruina", Color.WHITE, 0.95, 0.30, 3.4, 0.95, 0.0).duplicate()
			_material.vertex_color_use_as_albedo = true
			_material.vertex_color_is_srgb = true
		return _material


	## El borde del boquete en cada hilada: [izquierda, derecha]. Más ancho en el medio y a escalones, como se parte un muro de bloques.
	static func borde(fila: int) -> Vector2:
		var t := (fila + 0.5) / FILAS
		var w := 1.22 * pow(1.0 - pow(absf(t * 2.0 - 0.86) / 1.16, 2.6), 0.5)
		return Vector2(-w - 0.13 * sin(fila * 2.7 + 0.4), w + 0.13 * sin(fila * 3.9 + 1.7))


	static func choques_boquete() -> Array:
		var cajas: Array = [AABB(Vector3(-2, -ZOCALO, -0.16), Vector3(4, ZOCALO + PIE, 0.32))]
		var tope := PIE + FILAS * FILA
		cajas.append(AABB(Vector3(-2, tope, -0.16), Vector3(4, 3.0 - tope, 0.32)))
		for k in FILAS / 2:
			var a := borde(k * 2)
			var b := borde(k * 2 + 1)
			var x0 := minf(a.x, b.x)
			var x1 := maxf(a.y, b.y)
			var y := PIE + k * 2 * FILA
			cajas.append(AABB(Vector3(-2, y, -0.16), Vector3(x0 + 2.0, FILA * 2.0, 0.32)))
			cajas.append(AABB(Vector3(x1, y, -0.16), Vector3(2.0 - x1, FILA * 2.0, 0.32)))
		return cajas


	const MORDIDA: Array[float] = [3.0, 2.95, 2.45, 1.75, 1.45, 1.95, 2.80, 3.0]

	static func choques_mordido() -> Array:
		var cajas: Array = []
		for k in 4:
			cajas.append(AABB(Vector3(-2.0 + k, -ZOCALO, -0.16), Vector3(1.0, ZOCALO + minf(MORDIDA[k * 2], MORDIDA[k * 2 + 1]), 0.32)))
		return cajas


	static func choques_techo() -> Array:
		var r := RADIO * 0.80
		var c := ABERTURA
		return [AABB(Vector3(-2.05, 0, -2.05), Vector3(4.1, 0.24, 2.05 + c.y - r)), AABB(Vector3(-2.05, 0, c.y + r), Vector3(4.1, 0.24, 2.05 - c.y - r)),
			AABB(Vector3(-2.05, 0, c.y - r), Vector3(2.05 + c.x - r, 0.24, r * 2.0)), AABB(Vector3(c.x + r, 0, c.y - r), Vector3(2.05 - c.x - r, 0.24, r * 2.0))]


	## El yeso del muro es una chapa con su propio borde roto; detrás asoman los bloques y los hierros.
	static func _boquete(o: Obra) -> void:
		var arriba := PIE + FILAS * FILA
		# Contorno del yeso, por cada lado, de abajo hacia arriba
		for lado: float in [-1.0, 1.0]:
			var orilla := PackedVector2Array([Vector2(0, PIE - 0.16)])
			for k in FILAS + 1:
				var e := borde(clampi(k, 0, FILAS - 1))
				var x := (absf(e.x) if lado < 0.0 else e.y) + 0.21 + 0.13 * sin(k * 1.9 + lado * 1.3)
				orilla.append(Vector2(lado * minf(x, 1.72), PIE - 0.05 + k * FILA + 0.07 * sin(k * 2.3 + lado * 2.0)))
			orilla.append(Vector2(lado * 0.55, arriba + 0.30))
			orilla.append(Vector2(0, arriba + 0.22))
			var contorno := orilla.duplicate()
			contorno.append_array(PackedVector2Array([Vector2(0, 3.0), Vector2(lado * 2.0, 3.0), Vector2(lado * 2.0, 1.5), Vector2(lado * 2.0, -ZOCALO), Vector2(0, -ZOCALO)]))
			o.chapa(contorno, 0.16, YESO)
			o.canto(orilla, 0.16, 0.10, Vector2(0, 1.35), YESO * 0.62)
		o.lado(Vector3(-2, -ZOCALO, -0.16), Vector3(-2, 3, 0.16), Vector3.LEFT, YESO * 0.8)
		o.lado(Vector3(2, -ZOCALO, -0.16), Vector3(2, 3, 0.16), Vector3.RIGHT, YESO * 0.8)
		# Los bloques a los lados. Cada hilada corre su junta
		for k in FILAS:
			var e := borde(k)
			var y := PIE + k * FILA
			for lado: float in [-1.0, 1.0]:
				var x := absf(e.x) if lado < 0.0 else e.y
				var parte := 0.30 + 0.14 * absf(sin(k * 1.9 + lado))
				for q: Array in [[x, x + parte], [x + parte + 0.012, minf(1.9, x + parte + 0.42)]]:
					if (q[1] as float) - (q[0] as float) < 0.05:
						continue
					var a: float = q[0]
					var b: float = q[1]
					o.caja(Vector3(minf(lado * a, lado * b), y + 0.006, -0.125), Vector3(maxf(lado * a, lado * b), y + FILA - 0.006, 0.125), BLOQUE * (0.86 + 0.26 * absf(sin(k * 7.3 + a * 9.0))), 0.0, 0.035 * sin(k * 5.0 + lado))
		# El dintel, partido en tres, y el pie
		for q: Array in [[-0.95, -0.36, 0.0], [-0.34, 0.27, -0.09], [0.29, 0.98, 0.02]]:
			o.caja(Vector3(q[0], arriba + 0.005 + (q[2] as float), -0.12), Vector3(q[1], arriba + 0.36, 0.12), BLOQUE * 0.95, 0.0, 0.03)
		o.caja(Vector3(-1.25, PIE - 0.22, -0.13), Vector3(1.3, PIE - 0.01, 0.13), BLOQUE * 0.9)
		for q: Array in [[-1.62, 0.42, 0.26], [1.60, 2.52, 0.25], [-1.55, 2.62, 0.20], [1.70, 0.30, 0.18]]:
			o.pelada(Vector2(q[0], q[1]), q[2], BLOQUE * 0.92)
		# Varillas dobladas
		for v: Array in [[Vector3(-0.72, 2.50, 0.03), Vector3(-0.70, 2.24, 0.05), Vector3(-0.60, 2.05, 0.12)], [Vector3(-0.40, 2.46, -0.02), Vector3(-0.41, 2.30, 0.0), Vector3(-0.36, 2.14, 0.06)],
				[Vector3(0.52, 2.46, 0.02), Vector3(0.55, 2.22, 0.05), Vector3(0.47, 2.02, 0.10)], [Vector3(0.80, 2.36, -0.03), Vector3(0.82, 2.10, 0.0), Vector3(0.86, 1.94, 0.05)],
				[Vector3(-1.30, 1.92, 0.0), Vector3(-0.98, 1.93, 0.03), Vector3(-0.80, 1.86, 0.10)], [Vector3(-1.38, 1.08, 0.03), Vector3(-1.08, 1.07, 0.05), Vector3(-0.92, 1.12, 0.10)],
				[Vector3(1.40, 1.62, 0.02), Vector3(1.06, 1.63, 0.02), Vector3(0.90, 1.58, 0.06)], [Vector3(1.40, 1.10, -0.02), Vector3(1.10, 1.11, 0.0), Vector3(0.95, 1.07, 0.04)]]:
			o.varilla(v)
		# Una larga, vencida, a la derecha del hueco
		o.varilla([Vector3(1.13, 2.20, 0.02), Vector3(1.06, 1.75, 0.03), Vector3(1.12, 1.30, 0.05), Vector3(1.02, 0.85, 0.05), Vector3(1.05, 0.32, 0.02)])


	static func _mordido(o: Obra) -> void:
		var tope := PackedVector2Array()
		for k in 8:
			tope.append(Vector2(-2.0 + k * 0.5, MORDIDA[k] - (0.0 if MORDIDA[k] > 2.9 else 0.24) - 0.05 * absf(sin(k * 3.0))))
			tope.append(Vector2(-1.5 + k * 0.5 - (0.0 if k == 7 else 0.02), MORDIDA[k] - (0.0 if MORDIDA[k] > 2.9 else 0.30) - 0.05 * absf(sin(k * 5.0))))
		tope[15].x = 2.0
		var contorno := tope.duplicate()
		contorno.append_array(PackedVector2Array([Vector2(2, -ZOCALO), Vector2(-2, -ZOCALO)]))
		o.oscuro = 0.62
		o.chapa(contorno, 0.16, YESO * 0.96)
		o.canto(tope, 0.16, 0.10, Vector2(0, 6), YESO * 0.66)
		o.lado(Vector3(-2, -ZOCALO, -0.16), Vector3(-2, 3, 0.16), Vector3.LEFT, YESO * 0.8)
		o.lado(Vector3(2, -ZOCALO, -0.16), Vector3(2, 3, 0.16), Vector3.RIGHT, YESO * 0.8)
		for k in 8:
			if MORDIDA[k] > 2.9:
				continue
			o.caja(Vector3(-2.0 + k * 0.5 + 0.012, MORDIDA[k] - 0.62, -0.125), Vector3(-1.5 + k * 0.5 - 0.012, MORDIDA[k] - 0.06 * absf(sin(k * 2.0)), 0.125), BLOQUE * (0.9 + 0.2 * absf(sin(k * 4.0))), 0.0, 0.05 * sin(k * 3.0))
		for q: Array in [[-1.35, 0.75, 0.38], [1.25, 0.45, 0.34], [0.25, 0.55, 0.27], [1.70, 2.0, 0.22], [-1.75, 2.2, 0.20]]:
			o.pelada(Vector2(q[0], q[1]), q[2], BLOQUE * 0.92)
		for v: Array in [[Vector3(-0.30, 1.6, 0), Vector3(-0.32, 1.98, 0.02), Vector3(-0.20, 2.20, 0.12)], [Vector3(0.18, 1.3, 0), Vector3(0.20, 1.70, 0.0), Vector3(0.10, 1.94, -0.12)], [Vector3(0.9, 1.8, 0.02), Vector3(0.62, 2.10, 0.02), Vector3(0.46, 2.12, 0.08)]]:
			o.varilla(v)


	## Un pedazo de losa sobre cascotes, de 1 m de fondo. Arriba queda parejo: ahí se apoya el bípode.
	static func _repisa(o: Obra) -> void:
		o.oscuro = 0.80
		var losa := PackedVector2Array([Vector2(-1.12, -0.70), Vector2(-0.60, -0.84), Vector2(0.10, -0.80), Vector2(0.75, -0.85), Vector2(1.14, -0.62), Vector2(1.08, 0.05), Vector2(1.15, 0.24), Vector2(0.30, 0.30), Vector2(-0.45, 0.24), Vector2(-1.06, 0.29)])
		o.losa(losa, 0.33, BAJA, BLOQUE * 1.12)
		# El montón de abajo, para que la losa no parezca una mesa
		for q: Array in [[-0.62, -0.30, 1.05, 0.86, 0.12], [0.10, -0.28, 0.98, 0.94, -0.18], [0.68, -0.27, 0.90, 0.88, 0.22]]:
			o.cascote(Vector3(q[0], 0.0, q[1]), Vector3(q[2], 0.44, q[3]), q[4], BLOQUE * (0.62 + 0.10 * (q[0] as float)))
		for q: Array in [[-0.95, -0.55, 0.34, 0.36, 0.5], [-0.45, -0.62, 0.42, 0.32, -0.3], [0.12, -0.55, 0.40, 0.36, 0.2], [0.68, -0.60, 0.44, 0.34, -0.6], [-0.75, 0.08, 0.40, 0.32, 0.9], [-0.05, 0.12, 0.44, 0.34, 0.1], [0.62, 0.06, 0.42, 0.36, -0.2], [1.12, -0.25, 0.30, 0.28, 0.7], [-1.18, -0.20, 0.28, 0.24, 0.3]]:
			o.cascote(Vector3(q[0], 0.0, q[1]), Vector3(q[2], q[3], (q[2] as float) * 0.82), q[4], BLOQUE * (0.80 + 0.30 * absf(sin((q[0] as float) * 7.0))))
		for q: Array in [[-1.45, 0.25, 0.17], [-1.30, -0.75, 0.13], [1.45, 0.05, 0.15], [1.36, -0.72, 0.18], [0.35, 0.55, 0.16], [-0.55, 0.52, 0.12], [0.95, 0.50, 0.11]]:
			o.cascote(Vector3(q[0], 0.0, q[1]), Vector3(q[2], (q[2] as float) * 0.7, q[2]), (q[0] as float) * 5.0, YESO * 0.8)


	static func _techo(o: Obra) -> void:
		o.oscuro = 0.33
		var orilla: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
		for lado in 2:
			var s := -1.0 if lado == 0 else 1.0
			for k in 8:
				var a := -PI * 0.5 + PI * k / 7.0
				var r := RADIO * (1.0 + (0.0 if k in [0, 7] else 0.17 * sin(k * 3.3 + lado * 1.4)))
				orilla[lado].append(ABERTURA + Vector2(s * cos(a) * r, sin(a) * r))
			orilla[lado][0].x = 0.0
			orilla[lado][7].x = 0.0
			var contorno := orilla[lado].duplicate()
			contorno.append_array(PackedVector2Array([Vector2(0, 2.05), Vector2(s * 2.05, 2.05), Vector2(s * 2.05, -2.05), Vector2(0, -2.05)]))
			o.plancha(contorno, 0.0, 0.24, YESO * 0.92)
			for k in 7:
				var a := orilla[lado][k]
				var b := orilla[lado][k + 1]
				var n := Vector3(ABERTURA.x - (a.x + b.x) * 0.5, 0, ABERTURA.y - (a.y + b.y) * 0.5).normalized()
				o.cuadro(Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x * 0.96, 0.24, b.y), Vector3(a.x * 0.96, 0.24, a.y), n, BLOQUE * 0.8)
		for n: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var t := n.cross(Vector3.UP) * 2.05
			var c := n * 2.05
			o.cuadro(c - t, c + t, c + t + Vector3(0, 0.24, 0), c - t + Vector3(0, 0.24, 0), n, YESO * 0.8)
		for k in 7:
			var a := TAU * k / 7.0 + 0.3
			var de := Vector3(ABERTURA.x + cos(a) * RADIO * 1.05, 0.11, ABERTURA.y + sin(a) * RADIO * 1.05)
			var va := Vector3(-cos(a), 0, -sin(a))
			o.varilla([de - va * 0.1, de + va * (0.14 + 0.10 * (k % 3)), de + va * (0.24 + 0.14 * (k % 2)) + Vector3(0, -0.16 - 0.05 * (k % 3), 0)])


	## Losa con baldosas rotas. Clara junto al boquete y oscura hacia el fondo.
	static func _piso(o: Obra) -> void:
		var n := 5 if not o.lejos else 1
		var luz := func(x: float, z: float) -> Color:
			var cerca := smoothstep(-0.9, 2.0, z) * (1.0 - 0.45 * absf(x) / 2.0)
			return YESO * lerpf(0.36, 0.80, cerca) * (0.90 + 0.14 * sin(x * 5.0 + z * 3.0))
		for i in n:
			for j in n:
				var x0 := lerpf(-1.985, 1.985, float(i) / n)
				var x1 := lerpf(-1.985, 1.985, (i + 1.0) / n)
				var z0 := lerpf(-1.985, 1.985, float(j) / n)
				var z1 := lerpf(-1.985, 1.985, (j + 1.0) / n)
				o.cuadro_de(Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1), Vector3.UP, [luz.call(x0, z0), luz.call(x1, z0), luz.call(x1, z1), luz.call(x0, z1)])
		o.cuadro(Vector3(-1.985, -0.24, -1.985), Vector3(1.985, -0.24, -1.985), Vector3(1.985, -0.24, 1.985), Vector3(-1.985, -0.24, 1.985), Vector3.DOWN, YESO * 0.30)
		for m: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var t := m.cross(Vector3.UP) * 1.985
			var c := m * 1.985
			o.cuadro(c - t, c + t, c + t - Vector3(0, 0.24, 0), c - t - Vector3(0, 0.24, 0), m, BLOQUE * 0.8)
		for q: Array in [[-1.5, 1.2, 0.26], [1.45, 0.9, 0.22], [-1.6, -1.2, 0.30], [1.55, -1.4, 0.24], [-0.4, -1.5, 0.13], [0.9, 0.2, 0.11], [-1.1, 0.1, 0.14], [0.3, -0.6, 0.08]]:
			o.cascote(Vector3(q[0], 0.0, q[1]), Vector3(q[2], (q[2] as float) * 0.55, (q[2] as float) * 0.8), (q[0] as float) * 4.0, BLOQUE * lerpf(0.42, 0.85, smoothstep(-0.9, 1.6, q[1])))


## Va juntando caras planas con su color. Lo que mira hacia -Z o hacia abajo queda a oscuras: es lo de adentro.
class Obra:
	var oscuro := Kit.SOMBRA
	var lejos := false
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()

	func _luz(n: Vector3) -> float:
		return oscuro if n.z < -0.5 or n.y < -0.5 else 1.0

	func tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, ca: Color, cb: Color, cc: Color) -> void:
		var al_reves := (b - a).cross(c - a).dot(n) > 0.0
		puntos.append_array(PackedVector3Array([a, c, b] if al_reves else [a, b, c]))
		colores.append_array(PackedColorArray([ca, cc, cb] if al_reves else [ca, cb, cc]))
		for k in 3:
			normales.append(n)

	func cuadro_de(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, tonos: Array) -> void:
		tri(a, b, c, n, tonos[0], tonos[1], tonos[2])
		tri(a, c, d, n, tonos[0], tonos[2], tonos[3])

	func cuadro(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, color: Color) -> void:
		var t := color * _luz(n)
		cuadro_de(a, b, c, d, n, [t, t, t, t])

	## Una cara del costado, de `a` a `b`, con ese lado hacia afuera.
	func lado(a: Vector3, b: Vector3, n: Vector3, color: Color) -> void:
		cuadro(a, Vector3(a.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), n, color)

	## Una caja sin las caras que no se ven. `gira` la tuerce un poco sobre su frente.
	func caja(a: Vector3, b: Vector3, color: Color, _nada := 0.0, sale := 0.0) -> void:
		if lejos:
			return
		a.z += sale
		b.z += sale
		var p := func(x: int, y: int, z: int) -> Vector3: return Vector3(b.x if x else a.x, b.y if y else a.y, b.z if z else a.z)
		cuadro(p.call(0, 0, 1), p.call(1, 0, 1), p.call(1, 1, 1), p.call(0, 1, 1), Vector3.BACK, color)
		cuadro(p.call(0, 0, 0), p.call(1, 0, 0), p.call(1, 1, 0), p.call(0, 1, 0), Vector3.FORWARD, color)
		cuadro(p.call(0, 0, 0), p.call(0, 0, 1), p.call(0, 1, 1), p.call(0, 1, 0), Vector3.LEFT, color * 0.8)
		cuadro(p.call(1, 0, 0), p.call(1, 0, 1), p.call(1, 1, 1), p.call(1, 1, 0), Vector3.RIGHT, color * 0.8)
		cuadro(p.call(0, 1, 0), p.call(1, 1, 0), p.call(1, 1, 1), p.call(0, 1, 1), Vector3.UP, color)
		cuadro(p.call(0, 0, 0), p.call(1, 0, 0), p.call(1, 0, 1), p.call(0, 0, 1), Vector3.DOWN, color * 0.9)

	## Las dos caras de un muro con ese contorno, en el plano XY. Más sucio abajo y arriba.
	func chapa(contorno: PackedVector2Array, z: float, color: Color) -> void:
		var t := Geometry2D.triangulate_polygon(contorno)
		for lado_z: float in [1.0, -1.0]:
			var n := Vector3(0, 0, lado_z)
			for i in range(0, t.size(), 3):
				var p: Array[Vector3] = []
				var c: Array[Color] = []
				for k in 3:
					var q := contorno[t[i + k]]
					p.append(Vector3(q.x, q.y, z * lado_z))
					c.append(color * _luz(n) * (0.94 + 0.05 * sin(q.x * 5.0 + q.y * 7.0)))
				tri(p[0], p[1], p[2], n, c[0], c[1], c[2])

	## Donde se cayó el yeso y se ve el bloque, por las dos caras.
	func pelada(c: Vector2, r: float, color: Color) -> void:
		if lejos:
			return
		for s: float in [1.0, -1.0]:
			var n := Vector3(0, 0, s)
			var tono := color * _luz(n)
			for k in 7:
				var p: Array[Vector3] = [Vector3(c.x, c.y, 0.163 * s)]
				for j in 2:
					var a := TAU * (k + j) / 7.0
					var lejos := r * (0.75 + 0.45 * absf(sin((k + j) % 7 * 2.1 + c.x * 3.0)))
					p.append(Vector3(c.x + cos(a) * lejos * 1.25, c.y + sin(a) * lejos, 0.163 * s))
				tri(p[0], p[1], p[2], n, tono, tono * 0.86, tono * 0.86)

	## El canto del yeso roto: baja desde la cara hasta los bloques, por los dos lados.
	func canto(orilla: PackedVector2Array, z: float, hasta: float, hacia: Vector2, color: Color) -> void:
		if lejos:
			return
		for i in orilla.size() - 1:
			var a := orilla[i]
			var b := orilla[i + 1]
			var va := hacia - (a + b) * 0.5
			var n := Vector3(va.x, va.y, 0).normalized()
			for s: float in [1.0, -1.0]:
				var c := color * (oscuro if s < 0.0 else 1.0)
				cuadro_de(Vector3(a.x, a.y, z * s), Vector3(b.x, b.y, z * s), Vector3(b.x, b.y, hasta * s), Vector3(a.x, a.y, hasta * s), n, [c, c, c, c])

	## Una plancha acostada (plano XZ), sin sus cantos.
	func plancha(contorno: PackedVector2Array, y0: float, y1: float, color: Color) -> void:
		var t := Geometry2D.triangulate_polygon(contorno)
		for i in range(0, t.size(), 3):
			for arriba: bool in [true, false]:
				var n := Vector3.UP if arriba else Vector3.DOWN
				var y := y1 if arriba else y0
				var a := contorno[t[i]]
				var b := contorno[t[i + 1]]
				var c := contorno[t[i + 2]]
				var tono := color * _luz(n)
				tri(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), n, tono, tono * 0.92, tono * 1.04)

	func losa(contorno: PackedVector2Array, y0: float, y1: float, color: Color) -> void:
		plancha(contorno, y0, y1, color)
		for i in contorno.size():
			var a := contorno[i]
			var b := contorno[(i + 1) % contorno.size()]
			var m := (a + b) * 0.5 - Vector2(0, -0.28)
			cuadro(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), Vector3(m.x, 0, m.y).normalized(), color * 0.75)

	## Un pedazo de muro caído: una caja torcida, con la tapa más chica que la base.
	func cascote(p: Vector3, medida: Vector3, giro: float, color: Color) -> void:
		if lejos and medida.x < 0.8:
			return
		var g := Basis(Vector3.UP, giro)
		var pie: Array[Vector3] = []
		var tapa: Array[Vector3] = []
		for k in 4:
			var x := -1.0 if k in [0, 3] else 1.0
			var z := -1.0 if k < 2 else 1.0
			pie.append(p + g * Vector3(x * medida.x * 0.5, -0.05, z * medida.z * 0.5))
			var corta := 0.72 + 0.2 * absf(sin(giro * 3.0 + k * 2.0))
			tapa.append(p + g * Vector3(x * medida.x * 0.5 * corta, medida.y * (0.80 + 0.2 * absf(sin(giro + k * 1.7))), z * medida.z * 0.5 * corta))
		for k in 4:
			var j := (k + 1) % 4
			var n := (pie[j] - pie[k]).cross(tapa[k] - pie[k]).normalized()
			if n.dot((pie[k] + pie[j]) * 0.5 - p) < 0.0:
				n = -n
			cuadro_de(pie[k], pie[j], tapa[j], tapa[k], n, [color * 0.7, color * 0.7, color * 0.95, color * 0.95])
		cuadro_de(tapa[0], tapa[1], tapa[2], tapa[3], Vector3.UP, [color, color * 0.94, color * 1.05, color])

	func varilla(puntas: Array, grueso := 0.0085) -> void:
		if lejos:
			return
		for i in puntas.size() - 1:
			var a: Vector3 = puntas[i]
			var b: Vector3 = puntas[i + 1]
			var va := (b - a).normalized()
			var u := va.cross(Vector3.UP if absf(va.y) < 0.9 else Vector3.RIGHT).normalized()
			var v := va.cross(u)
			for k in 3:
				var p := (u * cos(TAU * k / 3.0) + v * sin(TAU * k / 3.0)) * grueso
				var q := (u * cos(TAU * (k + 1) / 3.0) + v * sin(TAU * (k + 1) / 3.0)) * grueso
				cuadro_de(a + p, b + p, b + q, a + q, (p + q).normalized(), [Kit.HIERRO, Kit.HIERRO * 0.8, Kit.HIERRO * 0.8, Kit.HIERRO])

	func malla() -> ArrayMesh:
		for i in colores.size():
			colores[i] = Color(clampf(colores[i].r, 0, 1), clampf(colores[i].g, 0, 1), clampf(colores[i].b, 0, 1), 1.0)
		var datos := []
		datos.resize(Mesh.ARRAY_MAX)
		datos[Mesh.ARRAY_VERTEX] = puntos
		datos[Mesh.ARRAY_NORMAL] = normales
		datos[Mesh.ARRAY_COLOR] = colores
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
		return m
