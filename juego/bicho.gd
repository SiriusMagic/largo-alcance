class_name Bicho
extends RefCounted
## Las mallas de los animales, hechas por código: una sola por especie, entre 150 y 350 triángulos, sin huesos ni texturas.

## Medidas en metros. `cuerpo`: largo, alto y ancho; `lomo`: a qué altura va el centro; `cuello` y `cabeza` salen del pecho.
const ESPECIES := {
	&"cabra": {"cuerpo": Vector3(0.95, 0.40, 0.32), "lomo": 0.62, "cuello": Vector2(0.28, 0.20), "cabeza": Vector3(0.12, 0.14, 0.28), "pata": 0.040, "color": Color("a08c72"), "vientre": Color("cdbda4"), "oscuro": Color("332a24"),
		"tonos": [Color(1, 1, 1), Color(0.50, 0.44, 0.40), Color(1.45, 1.5, 1.55), Color(0.78, 0.68, 0.58), Color(1.2, 1.05, 0.9)], "cuernos": 0.26, "orejas": 0.10, "cola": 0.12, "corre": 7.6, "anda": 0.9, "zancada": 5.4},
	&"reno": {"cuerpo": Vector3(1.45, 0.56, 0.44), "lomo": 0.98, "cuello": Vector2(0.44, 0.26), "cabeza": Vector3(0.15, 0.18, 0.40), "pata": 0.046, "color": Color("8a7866"), "vientre": Color("d3cabd"), "oscuro": Color("4a3e34"),
		"tonos": [Color(1, 1, 1), Color(0.78, 0.74, 0.72), Color(1.25, 1.22, 1.2)], "cuernos": 0.46, "orejas": 0.12, "cola": 0.10, "corre": 9.0, "anda": 1.0, "zancada": 3.8},
	&"lobo": {"cuerpo": Vector3(0.95, 0.38, 0.28), "lomo": 0.62, "cuello": Vector2(0.18, 0.18), "cabeza": Vector3(0.15, 0.16, 0.34), "pata": 0.036, "color": Color("8d9094"), "vientre": Color("cfd2d4"), "oscuro": Color("4a4c50"),
		"tonos": [Color(1, 1, 1), Color(0.62, 0.62, 0.64), Color(1.35, 1.35, 1.35)], "cuernos": 0.0, "orejas": 0.11, "cola": 0.36, "corre": 9.5, "anda": 1.3, "zancada": 5.6},
	&"liebre": {"cuerpo": Vector3(0.36, 0.20, 0.17), "lomo": 0.17, "cuello": Vector2(0.06, 0.05), "cabeza": Vector3(0.08, 0.09, 0.12), "pata": 0.018, "color": Color("d9dde0"), "vientre": Color("f0f2f4"), "oscuro": Color("6a6d72"),
		"tonos": [Color(1, 1, 1), Color(0.86, 0.84, 0.80)], "cuernos": 0.0, "orejas": 0.13, "cola": 0.04, "corre": 8.5, "anda": 0.8, "zancada": 13.0},
	&"perro": {"cuerpo": Vector3(0.70, 0.27, 0.21), "lomo": 0.46, "cuello": Vector2(0.17, 0.13), "cabeza": Vector3(0.11, 0.12, 0.25), "pata": 0.028, "color": Color("9a7d55"), "vientre": Color("c4ab82"), "oscuro": Color("4d3b28"),
		"tonos": [Color(1, 1, 1)], "cuernos": 0.0, "orejas": 0.10, "cola": 0.32, "corre": 6.5, "anda": 1.2, "zancada": 7.0},
	&"capibara": {"cuerpo": Vector3(0.98, 0.50, 0.44), "lomo": 0.42, "cuello": Vector2(0.10, 0.15), "cabeza": Vector3(0.19, 0.22, 0.34), "pata": 0.052, "color": Color("80603f"), "vientre": Color("9b7a52"), "oscuro": Color("4a3625"),
		"tonos": [Color(1, 1, 1), Color(0.82, 0.78, 0.74), Color(1.18, 1.1, 1.0)], "cuernos": 0.0, "orejas": 0.05, "cola": 0.0, "corre": 5.8, "anda": 0.7, "zancada": 7.5},
	&"jabali": {"cuerpo": Vector3(0.86, 0.44, 0.32), "lomo": 0.44, "cuello": Vector2(0.03, 0.14), "cabeza": Vector3(0.17, 0.21, 0.40), "pata": 0.034, "color": Color("4b443d"), "vientre": Color("5d554b"), "oscuro": Color("2a2521"),
		"tonos": [Color(1, 1, 1), Color(1.25, 1.18, 1.1)], "cuernos": 0.0, "orejas": 0.08, "cola": 0.10, "corre": 7.0, "anda": 1.0, "zancada": 7.5},
	&"tapir": {"cuerpo": Vector3(1.55, 0.72, 0.56), "lomo": 0.72, "cuello": Vector2(0.12, 0.26), "cabeza": Vector3(0.20, 0.26, 0.56), "pata": 0.072, "color": Color("4f4640"), "vientre": Color("6d6259"), "oscuro": Color("2f2925"),
		"tonos": [Color(1, 1, 1)], "cuernos": 0.0, "orejas": 0.10, "cola": 0.05, "corre": 6.2, "anda": 0.8, "zancada": 4.6},
	&"aguti": {"cuerpo": Vector3(0.44, 0.22, 0.17), "lomo": 0.20, "cuello": Vector2(0.05, 0.07), "cabeza": Vector3(0.08, 0.09, 0.15), "pata": 0.016, "color": Color("7d5126"), "vientre": Color("a77a45"), "oscuro": Color("3c2917"),
		"tonos": [Color(1, 1, 1), Color(0.8, 0.75, 0.7)], "cuernos": 0.0, "orejas": 0.045, "cola": 0.0, "corre": 6.4, "anda": 0.8, "zancada": 15.0}}

static var _mallas := {}


static func malla(especie: StringName) -> ArrayMesh:
	if not _mallas.has(especie):
		_mallas[especie] = _hacer(ESPECIES[especie])
	return _mallas[especie]


## A medio camino de lineal: los colores oscuros quedaban negros bajo el cielo nublado.
static func _a_luz(c: Color) -> Color:
	return Color(pow(c.r, 1.55), pow(c.g, 1.55), pow(c.b, 1.55))


static func _hacer(e: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c: Vector3 = e.cuerpo                     # largo, alto, ancho
	var largo := c.x * 0.5
	var y: float = e.lomo
	var color: Color = e.color
	var vientre: Color = e.vientre
	var oscuro: Color = e.oscuro
	# Tronco: cinco anillos, de la grupa al pecho
	_tubo(st, [[Vector3(0, y + c.y * 0.06, largo), c.z * 0.20, c.y * 0.26], [Vector3(0, y + c.y * 0.02, largo * 0.72), c.z * 0.46, c.y * 0.47],
		[Vector3(0, y - c.y * 0.04, 0.0), c.z * 0.50, c.y * 0.50], [Vector3(0, y, -largo * 0.62), c.z * 0.44, c.y * 0.48], [Vector3(0, y + c.y * 0.08, -largo), c.z * 0.24, c.y * 0.30]],
		8, color, vientre, Vector2.ZERO, Vector2.ZERO)
	# Cuello y cabeza giran juntos desde el pecho
	var pecho := Vector3(0, y + c.y * 0.14, -largo * 0.74)
	var eje := Vector2(pecho.y, pecho.z)
	var nuca := pecho + Vector3(0, (e.cuello as Vector2).x, -(e.cuello as Vector2).y)
	var k: Vector3 = e.cabeza                     # ancho, alto, largo
	_tubo(st, [[pecho, c.z * 0.30, c.y * 0.30], [nuca, k.x * 0.46, k.y * 0.50]], 6, color, vientre, Vector2(10.8, 0), eje, false)
	var hocico := nuca + Vector3(0, -k.y * 0.38, -k.z * 0.92)
	_tubo(st, [[nuca + Vector3(0, k.y * 0.08, k.z * 0.16), k.x * 0.30, k.y * 0.34], [nuca + Vector3(0, 0, -k.z * 0.18), k.x * 0.52, k.y * 0.52], [hocico, k.x * 0.30, k.y * 0.28]], 6, color, oscuro.lerp(color, 0.6), Vector2(11, 0), eje)
	for l: float in [-1.0, 1.0]:
		# Ojos y orejas
		var ojo := nuca + Vector3(l * k.x * 0.47, k.y * 0.10, -k.z * 0.34)
		var t := k.y * 0.13
		_cara(st, [ojo + Vector3(0, t, 0), ojo + Vector3(l * 0.004, 0, -t), ojo + Vector3(l * 0.004, -t * 0.6, t * 0.4)], Color("120e0b"), Vector3(l, 0, 0), Vector2(11, 0), eje)
		var oreja := nuca + Vector3(l * k.x * 0.34, k.y * 0.30, k.z * 0.04)
		var o: float = e.orejas
		_cara(st, [oreja + Vector3(0, 0, o * 0.35), oreja + Vector3(0, 0, -o * 0.35), oreja + Vector3(l * o * 0.75, o * 0.65, o * 0.15)], oscuro.lerp(color, 0.45), Vector3(l * 0.4, 0.6, -0.6), Vector2(11, 0), eje)
		if e.cuernos > 0.0:
			var q: float = e.cuernos
			var base := nuca + Vector3(l * k.x * 0.22, k.y * 0.44, -k.z * 0.02)
			_tubo(st, [[base, 0.022, 0.022], [base + Vector3(l * q * 0.15, q * 0.68, q * 0.22), 0.015, 0.015], [base + Vector3(l * q * 0.35, q * 0.82, q * 0.75), 0.003, 0.003]], 4, oscuro, oscuro, Vector2(11, 0), eje, false, Vector3.UP)
	# Patas: muslo, caña y pezuña
	var n := 0
	for z: float in [-0.66, 0.70]:
		for l: float in [-1.0, 1.0]:
			n += 1
			var arriba := Vector3(l * c.z * 0.27, y - c.y * 0.16, z * largo)
			var gorda: float = e.pata
			var codo := Vector3(arriba.x, y * 0.44, z * largo + (0.03 if z > 0.0 else -0.01))
			_tubo(st, [[arriba, gorda * 1.9, gorda * 2.3], [codo, gorda, gorda * 1.1], [Vector3(arriba.x, 0.0, z * largo), gorda * 0.80, gorda * 0.95]], 5, color.lerp(oscuro, 0.35), oscuro, Vector2(n, 0), Vector2(arriba.y, arriba.z), false, Vector3.UP, true)
	if e.cola > 0.0:
		var raiz := Vector3(0, y + c.y * 0.24, largo * 0.95)
		var q: float = e.cola
		_tubo(st, [[raiz, 0.020, 0.020], [raiz + Vector3(0, q * (0.55 if q > 0.2 else -0.6), q * 0.65), 0.008, 0.008]], 4, color.lerp(oscuro, 0.4), oscuro, Vector2.ZERO, Vector2.ZERO, false, Vector3.UP)
	return st.commit()


## Une anillos ovalados. Cada uno es [centro, medio ancho, medio alto]. `baja` oscurece hacia el último anillo.
static func _tubo(st: SurfaceTool, aros: Array, lados: int, color: Color, abajo: Color, uv: Vector2, eje: Vector2, tapas := true, arriba := Vector3.UP, baja := false) -> void:
	var puntos: Array = []
	for i in aros.size():
		var a: Vector3 = (aros[mini(i + 1, aros.size() - 1)][0] as Vector3) - (aros[maxi(i - 1, 0)][0] as Vector3)
		a = a.normalized()
		var u := Vector3.RIGHT
		var v := a.cross(u).normalized()
		if v.length() < 0.5:
			v = arriba
		var fila: Array = []
		for k in lados:
			var g := TAU * (k + 0.5) / lados
			var n := u * cos(g) + v * sin(g)
			fila.append([(aros[i][0] as Vector3) + u * cos(g) * (aros[i][1] as float) + v * sin(g) * (aros[i][2] as float), n])
		puntos.append(fila)
	var pon := func(p: Vector3, n: Vector3, i: int) -> void:
		var tono := abajo.lerp(color, smoothstep(-0.75, 0.15, n.y)) if not baja else color.lerp(abajo, float(i) / (aros.size() - 1))
		st.set_color(_a_luz(tono))
		st.set_normal(n)
		st.set_uv(uv)
		st.set_uv2(eje)
		st.add_vertex(p)
	for i in puntos.size() - 1:
		for k in lados:
			var j := (k + 1) % lados
			var cuatro := [[puntos[i][k], i], [puntos[i][j], i], [puntos[i + 1][j], i + 1], [puntos[i + 1][k], i + 1]]
			# Hacia afuera, sea cual sea el rumbo del tubo
			var fuera: Vector3 = puntos[i][k][1] + puntos[i][j][1]
			var cruz: Vector3 = (cuatro[2][0][0] - cuatro[0][0][0]).cross(cuatro[1][0][0] - cuatro[0][0][0])
			for q: int in ([0, 1, 2, 0, 2, 3] if cruz.dot(fuera) > 0.0 else [0, 2, 1, 0, 3, 2]):
				pon.call(cuatro[q][0][0], cuatro[q][0][1], cuatro[q][1])
	if not tapas:
		return
	for i: int in [0, puntos.size() - 1]:
		var centro: Vector3 = aros[i][0]
		var n: Vector3 = (centro - (aros[1 if i == 0 else i - 1][0] as Vector3)).normalized()
		for k in lados:
			var a: Vector3 = puntos[i][k][0]
			var b: Vector3 = puntos[i][(k + 1) % lados][0]
			var al_derecho := (b - centro).cross(a - centro).dot(n) > 0.0
			for p: Vector3 in ([centro, a, b] if al_derecho else [centro, b, a]):
				pon.call(p, n, i)


static func _cara(st: SurfaceTool, tri: Array, color: Color, normal: Vector3, uv: Vector2, eje: Vector2) -> void:
	# Por los dos lados: son finas
	for vuelta in 2:
		st.set_color(_a_luz(color))
		st.set_normal(normal.normalized())
		st.set_uv(uv)
		st.set_uv2(eje)
		for p: Vector3 in tri:
			st.add_vertex(p)
		tri.reverse()


# --- Aves ---------------------------------------------------------------------------------

## Unos treinta triángulos. `alas` es la envergadura de cada lado; la cola larga es de guacamayo.
static func ave(cuerpo: Color, ala: Color, punta: Color, alas: float, cuerda: float, cola: float, pico: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pon := func(p: Array, c: Color) -> void:
		st.set_color(_a_luz(c))
		st.set_normal(Vector3.UP)
		for v: Vector3 in p:
			st.add_vertex(v)
	var a := cuerda
	var pecho := Vector3(0, -a * 0.18, -a * 0.35)
	var lomo := Vector3(0, a * 0.24, -a * 0.10)
	var cuello := Vector3(0, a * 0.18, -a * 0.95)
	var grupa := Vector3(0, a * 0.06, a * 0.75)
	for l: float in [-1.0, 1.0]:
		var costado := Vector3(l * a * 0.24, 0.02, -a * 0.10)
		pon.call([cuello, costado, lomo], cuerpo.lightened(0.08))
		pon.call([lomo, costado, grupa], cuerpo)
		pon.call([cuello, pecho, costado], cuerpo.darkened(0.12))
		pon.call([pecho, grupa, costado], cuerpo.darkened(0.2))
		# Cabeza y pico
		var sien := Vector3(l * a * 0.13, a * 0.22, -a * 1.12)
		pon.call([cuello, sien, Vector3(0, a * 0.34, -a * 1.12)], cuerpo.lightened(0.05))
		pon.call([Vector3(0, a * 0.34, -a * 1.12), sien, Vector3(0, a * 0.20, -a * 1.32)], cuerpo)
		pon.call([sien, Vector3(0, a * 0.12, -a * 1.10), Vector3(0, a * 0.14, -a * 1.52)], pico)
		# Ala en dos tramos
		var r0 := Vector3(l * a * 0.16, a * 0.10, -a * 0.52)
		var r1 := Vector3(l * a * 0.16, a * 0.08, a * 0.42)
		var m0 := Vector3(l * alas * 0.52, a * 0.12, -a * 0.60)
		var m1 := Vector3(l * alas * 0.50, a * 0.10, a * 0.46)
		pon.call([r0, m0, r1], ala)
		pon.call([m0, m1, r1], ala.lerp(punta, 0.35))
		pon.call([m0, Vector3(l * alas, a * 0.12, a * 0.05), m1], punta)
		pon.call([m0, Vector3(l * alas * 0.94, a * 0.12, -a * 0.25), Vector3(l * alas, a * 0.12, a * 0.05)], punta.darkened(0.15))
		pon.call([grupa, Vector3(l * a * 0.22, a * 0.05, a * 0.75 + cola), Vector3(0, a * 0.05, a * 0.75 + cola * 0.9)], punta.lerp(cuerpo, 0.4))
	return st.commit()
