class_name Pasos
extends RefCounted
## Por dónde se camina en el hospital: una malla de puntos en los tres pisos, la azotea y el anillo de afuera, unida por puertas y escaleras.
## Se arma una vez. Quien camina pide el camino y lo sigue de punto en punto, sin tantear con rayos.

const ADENTRO := 0.8
const AFUERA := 1.5
const CUERPO := 0.34                       ## lo que ocupa quien camina, a cada lado

var h: Hospital
var _red := AStar3D.new()
var _n := 0


func _init(hospital: Hospital) -> void:
	h = hospital
	var w := Hospital.TAMANO.x * 0.5
	var f := Hospital.TAMANO.z * 0.5
	# Los tres pisos y la azotea
	for k in 4:
		_cuadricula(k, Rect2(-w + 0.75, -f + 0.75, w * 2.0 - 1.5, f * 2.0 - 1.5), ADENTRO)
	_cuadricula(4, Rect2(-Hospital.ZONA.x, -Hospital.ZONA.y, Hospital.ZONA.x * 2.0, Hospital.ZONA.y * 2.0), AFUERA)
	# Las dos puertas: derecho por el umbral y la rampa
	_puente([_en(0, 0.0, f - 1.0), _en(4, 0.0, f + 0.4), _en(4, 0.0, f + 2.2)], 0, 4)
	_puente([_en(0, -w + 3.7, -f + 1.0), _en(4, -w + 3.7, -f - 0.4), _en(4, -w + 3.7, -f - 2.2)], 0, 4)
	# Los tres tramos de adentro y el de afuera
	var x := -11.70 + Hospital.ESCALERA * 0.5
	for k in 3:
		_puente([_en(k, x, Hospital.ABAJO + 0.7), _en(k + 1, x, Hospital.ARRIBA - 0.7)], k, k + 1)
	var xa := -w - 0.10 - Hospital.ESCALERA * 0.5
	_puente([_en(4, xa, -f - Hospital.PIE_DE_AFUERA - 1.0), Vector3(xa, Hospital.TAMANO.y, f - 1.0), _en(3, -w + 0.9, f - 1.0)], 4, 3)


func _en(k: int, x: float, z: float) -> Vector3:
	return Vector3(x, h._piso(x, z) if k == 4 else Hospital.PISOS[k], z)


func libre(k: int, x: float, z: float) -> bool:
	if k < 4:
		if x < Hospital.HUECO_X + CUERPO and z > Hospital.ARRIBA - 0.1 and z < Hospital.ABAJO + 0.1:
			return false
	else:
		var w := Hospital.TAMANO.x * 0.5
		var f := Hospital.TAMANO.z * 0.5
		if absf(x) < w + 0.6 and absf(z) < f + 0.6:
			return false
		if x < -w and x > -w - 2.4 and z > -f - Hospital.PIE_DE_AFUERA - 0.4 and z < f + 0.6:
			return false
	for r: Rect2 in h._estorbos[k]:
		if r.grow(CUERPO).has_point(Vector2(x, z)):
			return false
	return true


func _cuadricula(k: int, area: Rect2, paso: float) -> void:
	var nx := int(area.size.x / paso) + 1
	var nz := int(area.size.y / paso) + 1
	var ids := PackedInt32Array()
	ids.resize(nx * nz)
	ids.fill(-1)
	for iz in nz:
		for ix in nx:
			var x := area.position.x + ix * paso
			var z := area.position.y + iz * paso
			if not libre(k, x, z):
				continue
			ids[iz * nx + ix] = _n
			_red.add_point(_n, _en(k, x, z))
			for q: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1)]:
				var jx := ix + q.x
				var jz := iz + q.y
				if jx < 0 or jz < 0 or jx >= nx or ids[jz * nx + jx] < 0:
					continue
				var v := Vector2(x + q.x * paso * 0.5, z + q.y * paso * 0.5)
				if libre(k, v.x, v.y):
					_red.connect_points(_n, ids[jz * nx + jx])
			_n += 1


## Una cadena de puntos sueltos que une dos pisos.
func _puente(cadena: Array, de: int, a: int) -> void:
	var primero := _n
	for p: Vector3 in cadena:
		_red.add_point(_n, p)
		if _n > primero:
			_red.connect_points(_n - 1, _n)
		_n += 1
	for punta: Array in [[primero, de], [_n - 1, a]]:
		var p := _red.get_point_position(punta[0])
		var cerca := 1.7 if punta[1] < 4 else 2.4
		for id in primero:
			var q := _red.get_point_position(id)
			if absf(q.y - p.y) < 0.6 and Vector2(q.x - p.x, q.z - p.z).length() < cerca and _recto(punta[1], p, q):
				_red.connect_points(punta[0], id)


## Verdadero si de un punto a otro del mismo piso se va derecho.
func _recto(k: int, a: Vector3, b: Vector3) -> bool:
	var largo := Vector2(b.x - a.x, b.z - a.z).length()
	var n := ceili(largo / 0.35)
	for i in range(1, n):
		var p := a.lerp(b, i / float(n))
		if not libre(k, p.x, p.z):
			return false
	return true


## Qué malla pisa ese punto (local): 0 a 3 adentro, 4 afuera.
func _malla_de(l: Vector3) -> int:
	if absf(l.x) > Hospital.TAMANO.x * 0.5 or absf(l.z) > Hospital.TAMANO.z * 0.5:
		return 4 if l.y < 8.0 or l.x > -Hospital.TAMANO.x * 0.5 else 3
	var k := 0
	while k < 3 and l.y + 0.8 >= Hospital.PISOS[k + 1]:
		k += 1
	return k


## De un punto a otro del mundo, ya sin vueltas de más. Vacío si no hay cómo.
func camino(de: Vector3, a: Vector3) -> PackedVector3Array:
	var la := h.to_local(de)
	var lb := h.to_local(a)
	lb.x = clampf(lb.x, -Hospital.ZONA.x + 0.5, Hospital.ZONA.x - 0.5)
	lb.z = clampf(lb.z, -Hospital.ZONA.y + 0.5, Hospital.ZONA.y - 0.5)
	var ka := _malla_de(la)
	var kb := _malla_de(lb)
	if ka == kb and _recto(ka, la, lb) and libre(kb, lb.x, lb.z):
		return PackedVector3Array([h.to_global(Vector3(lb.x, _en(kb, lb.x, lb.z).y, lb.z))])
	# La altura pesa más que la distancia: si no, el más cercano puede ser el del piso de al lado
	la.y = _en(ka, la.x, la.z).y
	lb.y = _en(kb, lb.x, lb.z).y
	var ids := _red.get_id_path(_red.get_closest_point(la), _red.get_closest_point(lb))
	if ids.is_empty():
		return PackedVector3Array()
	var todos := PackedVector3Array()
	for id in ids:
		todos.append(_red.get_point_position(id))
	if libre(kb, lb.x, lb.z):
		todos.append(lb)
	# Se quitan los puntos de paso cuando se puede ir derecho
	var corto := PackedVector3Array()
	var i := 0
	var desde := la
	while i < todos.size():
		var j := i
		var k := _malla_de(desde)
		while j + 1 < todos.size() and j - i < 14 and absf(todos[j + 1].y - desde.y) < 0.5 and _malla_de(todos[j + 1]) == k and _recto(k, desde, todos[j + 1]):
			j += 1
		corto.append(h.to_global(todos[j]))
		desde = todos[j]
		i = j + 1
	return corto
