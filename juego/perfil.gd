class_name Perfil
extends RefCounted
## Piezas con la silueta que haga falta: se dibuja el contorno de costado y se le da grueso, con el canto rebajado.
## El canto lleva un tono más claro (en el color de los vértices): es el filo gastado, y lo que hace que una pieza se lea como metal.

enum Eje { X, Y, Z }
const BASE := Color(0.62, 0.62, 0.62)
const CANTO := Color(1.0, 1.0, 1.0)
const HONDO := Color(0.30, 0.30, 0.30)


## Un contorno con las esquinas redondeadas. Cada punto: [a, b, radio].
static func redondo(puntos: Array, tramos := 4) -> PackedVector2Array:
	var lista := PackedVector2Array()
	var n := puntos.size()
	for i in n:
		var p := Vector2(puntos[i][0], puntos[i][1])
		var r: float = puntos[i][2] if puntos[i].size() > 2 else 0.0
		if r <= 0.0:
			lista.append(p)
			continue
		var antes := Vector2(puntos[(i + n - 1) % n][0], puntos[(i + n - 1) % n][1])
		var luego := Vector2(puntos[(i + 1) % n][0], puntos[(i + 1) % n][1])
		var a := p.direction_to(antes)
		var b := p.direction_to(luego)
		var medio := a.angle_to(b) * 0.5
		var corre := minf(r / maxf(absf(tan(medio)), 0.05), minf(p.distance_to(antes), p.distance_to(luego)) * 0.49)
		for k in tramos + 1:
			var t := k / float(tramos)
			# Curva de tres puntos: basta para un filo redondeado
			lista.append((p + a * corre).lerp(p, t).lerp(p.lerp(p + b * corre, t), t))
	return lista


## Le da grueso a un contorno, a los dos lados del plano. Con el eje X, el contorno va en (y, z); con el eje Y, en (x, z).
static func extruir(contorno: PackedVector2Array, grueso: float, bisel := 0.0012, eje := Eje.X, tono := BASE, vivo := 34.0) -> ArrayMesh:
	var c := PackedVector2Array()
	for p in contorno:
		if c.is_empty() or c[-1].distance_to(p) > 0.00002:
			c.append(p)
	if c.size() > 1 and c[0].distance_to(c[-1]) < 0.00002:
		c.remove_at(c.size() - 1)
	if Geometry2D.is_polygon_clockwise(c):
		c.reverse()
	var n := c.size()
	var fuera := PackedVector2Array()          # la normal de cada tramo
	for i in n:
		var d := c[i].direction_to(c[(i + 1) % n])
		fuera.append(Vector2(d.y, -d.x))
	if _area(c) < 0.0:
		for i in n:
			fuera[i] = -fuera[i]
	var medio := grueso * 0.5
	var b := minf(bisel, medio * 0.9)
	var dentro := PackedVector2Array()
	for i in n:
		var a := fuera[(i + n - 1) % n]
		var s := (a + fuera[i])
		s = s.normalized() if s.length() > 0.01 else fuera[i]
		dentro.append(c[i] - s * b / maxf(s.dot(fuera[i]), 0.45))
	var t := _Tela.new()
	t.eje = eje
	var tope := cos(deg_to_rad(vivo))
	for i in n:
		var j := (i + 1) % n
		var na := (fuera[i] + fuera[(i + n - 1) % n]).normalized() if fuera[i].dot(fuera[(i + n - 1) % n]) > tope else fuera[i]
		var nb := (fuera[i] + fuera[j]).normalized() if fuera[i].dot(fuera[j]) > tope else fuera[i]
		var A := Vector3(na.x, na.y, 0)
		var B := Vector3(nb.x, nb.y, 0)
		var h := medio - b
		t.cuatro([Vector3(c[i].x, c[i].y, -h), Vector3(c[j].x, c[j].y, -h), Vector3(c[j].x, c[j].y, h), Vector3(c[i].x, c[i].y, h)], [A, B, B, A], tono)
		if b > 0.0:
			# Un canto chico es un corte plano que brilla; uno grande se redondea en tres pasos
			var pasos := 3 if b > 0.0038 else 1
			for lado: float in [-1.0, 1.0]:
				var z := Vector3(0, 0, lado)
				for k in pasos:
					var u := PI * 0.5 * k / pasos
					var v := PI * 0.5 * (k + 1) / pasos
					var q := func(p: Vector2, q2: Vector2, w: float) -> Vector3:
						var s2 := p.lerp(q2, 1.0 - cos(w))
						return Vector3(s2.x, s2.y, lado * (h + b * sin(w)))
					var normal := func(de: Vector3, w: float) -> Vector3: return (de * cos(w) + z * sin(w)).normalized() if pasos > 1 else (de + z).normalized()
					t.cuatro([q.call(c[i], dentro[i], u), q.call(c[j], dentro[j], u), q.call(c[j], dentro[j], v), q.call(c[i], dentro[i], v)],
						[normal.call(A, u), normal.call(B, u), normal.call(B, v), normal.call(A, v)], CANTO if tono == BASE and pasos == 1 else tono)
	var tapa := Geometry2D.triangulate_polygon(c)          # el de afuera: el rebajado puede cruzarse en las esquinas chicas
	for k in range(0, tapa.size(), 3):
		for lado: float in [-1.0, 1.0]:
			var tres: Array = []
			for m in 3:
				tres.append(Vector3(dentro[tapa[k + m]].x, dentro[tapa[k + m]].y, lado * medio))
			var z := Vector3(0, 0, lado)
			t.tres(tres, [z, z, z], tono)
	return t.hecha()


static func _area(c: PackedVector2Array) -> float:
	var s := 0.0
	for i in c.size():
		s += c[i].cross(c[(i + 1) % c.size()])
	return s


## Una cinta que sigue una línea: guardamontes, asas, varillas planas.
static func tira(puntos: PackedVector2Array, ancho: float, grueso: float, bisel := 0.0006, tono := BASE) -> ArrayMesh:
	var izq := PackedVector2Array()
	var der := PackedVector2Array()
	for i in puntos.size():
		var a := puntos[maxi(i - 1, 0)].direction_to(puntos[i]) if i > 0 else puntos[0].direction_to(puntos[1])
		var b := puntos[i].direction_to(puntos[mini(i + 1, puntos.size() - 1)]) if i < puntos.size() - 1 else a
		var d := (a + b).normalized()
		var s := Vector2(-d.y, d.x) * grueso * 0.5 / maxf(d.dot(a), 0.5)
		izq.append(puntos[i] + s)
		der.append(puntos[i] - s)
	der.reverse()
	izq.append_array(der)
	return extruir(izq, ancho, bisel, Eje.X, tono)


## Una línea quebrada con las esquinas redondas, para `tira`. Cada punto: [a, b, radio].
static func linea(puntos: Array, tramos := 5) -> PackedVector2Array:
	var lista := PackedVector2Array()
	for i in puntos.size():
		var p := Vector2(puntos[i][0], puntos[i][1])
		var r: float = puntos[i][2] if puntos[i].size() > 2 else 0.0
		if r <= 0.0 or i == 0 or i == puntos.size() - 1:
			lista.append(p)
			continue
		var antes := Vector2(puntos[i - 1][0], puntos[i - 1][1])
		var luego := Vector2(puntos[i + 1][0], puntos[i + 1][1])
		var a := p + p.direction_to(antes) * minf(r, p.distance_to(antes) * 0.49)
		var b := p + p.direction_to(luego) * minf(r, p.distance_to(luego) * 0.49)
		for k in tramos + 1:
			var t := k / float(tramos)
			lista.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	return lista


## Lo que sale del torno, a lo largo de Y y con los filos vivos: [y, radio]. `ovalo` lo aplasta en X.
static func torno(anillos: Array, lados := 18, centro := Vector2.ZERO, ovalo := 1.0, tono := BASE) -> ArrayMesh:
	var t := _Tela.new()
	t.eje = -1
	var n := anillos.size()
	for i in n + 1:
		# Las tapas son tramos que llegan al centro
		var a: Array = anillos[i - 1] if i > 0 else [anillos[0][0], 0.0]
		var b: Array = anillos[i] if i < n else [anillos[n - 1][0], 0.0]
		var d := Vector2(b[0] - a[0], b[1] - a[1])
		if d.length() < 0.000001:
			continue
		var s := Vector2(-d.y, d.x).normalized()        # (y, hacia afuera)
		if i > 0 and i < n and s.y < 0.0:
			s = -s
		elif i == 0:
			s = Vector2(-1, 0)
		elif i == n:
			s = Vector2(1, 0)
		var color := CANTO if tono == BASE and i > 0 and i < n and absf(d.x) < 0.0022 and absf(d.y) < 0.0022 else tono
		for k in lados:
			var u := TAU * k / lados
			var v := TAU * (k + 1) / lados
			var cu := Vector2(cos(u) * ovalo, sin(u))
			var cv := Vector2(cos(v) * ovalo, sin(v))
			var p := func(q: Array, w: Vector2) -> Vector3: return Vector3(centro.x + w.x * (q[1] as float), q[0], centro.y + w.y * (q[1] as float))
			var m := func(w: Vector2) -> Vector3: return Vector3(w.x * s.y, s.x, w.y * s.y).normalized()
			t.cuatro([p.call(a, cu), p.call(b, cu), p.call(b, cv), p.call(a, cv)], [m.call(cu), m.call(cu), m.call(cv), m.call(cv)], color)
	return t.hecha()


## Un aro o un tubo hueco: el contorno [y, radio] se cierra sobre sí mismo. Se ve a través.
static func aro(contorno: Array, lados := 22, centro := Vector2.ZERO, tono := BASE) -> ArrayMesh:
	var t := _Tela.new()
	t.eje = -1
	for i in contorno.size():
		var a := Vector2(contorno[i][0], contorno[i][1])
		var b := Vector2(contorno[(i + 1) % contorno.size()][0], contorno[(i + 1) % contorno.size()][1])
		var d := (b - a).normalized()
		for k in lados:
			var u := TAU * k / lados
			var v := TAU * (k + 1) / lados
			var p: Array = []
			var m: Array = []
			for par: Array in [[a, u], [b, u], [b, v], [a, v]]:
				var q: Vector2 = par[0]
				p.append(Vector3(centro.x + cos(par[1]) * q.y, q.x, centro.y + sin(par[1]) * q.y))
				m.append(Vector3(cos(par[1]) * d.x, -d.y, sin(par[1]) * d.x))
			t.cuatro(p, m, CANTO if tono == BASE and a.distance_to(b) < 0.0022 else tono)
	return t.hecha()


## Un riel con sus dientes, a lo largo de Y. `alto`: donde se apoya.
static func riel(desde: float, hasta: float, alto: float, ancho := 0.0205, paso := 0.0102) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := ancho * 0.5
	var pie := PackedVector2Array([Vector2(-w * 0.72, alto), Vector2(w * 0.72, alto), Vector2(w * 0.72, alto + 0.0035), Vector2(-w * 0.72, alto + 0.0035)])
	s.append_from(extruir(pie, hasta - desde, 0.0, Eje.Y, HONDO), 0, Transform3D(Basis(), Vector3(0, (desde + hasta) * 0.5, 0)))
	var diente := PackedVector2Array([Vector2(-w * 0.72, alto + 0.0030), Vector2(w * 0.72, alto + 0.0030), Vector2(w, alto + 0.0052), Vector2(w * 0.80, alto + 0.0078), Vector2(-w * 0.80, alto + 0.0078), Vector2(-w, alto + 0.0052)])
	var uno := extruir(diente, paso * 0.56, 0.0005, Eje.Y)
	for k in floori((hasta - desde) / paso):
		s.append_from(uno, 0, Transform3D(Basis(), Vector3(0, desde + (k + 0.5) * paso, 0)))
	return s.commit()


## Junta triángulos con su normal y su tono, y los pone del derecho.
class _Tela extends RefCounted:
	var eje: int = Eje.X
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()

	func _va(p: Vector3) -> Vector3:
		match eje:
			Eje.X: return Vector3(p.z, p.x, p.y)       # el contorno en (y, z) y el grueso en x
			Eje.Y: return Vector3(p.x, p.z, p.y)       # el contorno en (x, z) y el grueso en y
		return p

	func tres(p: Array, m: Array, tono: Color) -> void:
		var q := [_va(p[0]), _va(p[1]), _va(p[2])]
		var w := [_va(m[0]), _va(m[1]), _va(m[2])]
		var cara: Vector3 = ((q[1] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0])
		if cara.length_squared() < 1e-18:
			return
		var orden := [0, 1, 2] if cara.dot(w[0] + w[1] + w[2]) < 0.0 else [0, 2, 1]
		for k: int in orden:
			v.append(q[k])
			n.append(w[k])
			c.append(tono)

	func cuatro(p: Array, m: Array, tono: Color) -> void:
		tres([p[0], p[1], p[2]], [m[0], m[1], m[2]], tono)
		tres([p[0], p[2], p[3]], [m[0], m[2], m[3]], tono)

	func hecha() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return malla
