class_name Planta
extends RefCounted
## Arbustos y arbolitos del desierto, hechos por código: ramas que se dividen y hojas sueltas en las puntas.
## COLOR lleva el color; UV.y = 1 en las hojas, que son las que mueve el viento.

const CORTEZA := Color("55483a")
const HOJAS: Array[Color] = [Color("5a6440"), Color("6b7149"), Color("4a5539"), Color("7a7a56")]

const CEDROS: Array[Color] = [Color("3d4a33"), Color("46533a"), Color("354230")]

static var _materiales := {}


## &"suelta" se ve siempre entera; &"arbol" y &"mata" dejan su sitio a la foto a cierta distancia.
static func material(cual := &"suelta") -> ShaderMaterial:
	if not _materiales.has(cual):
		var m := ShaderMaterial.new()
		m.shader = preload("res://juego/planta.gdshader")
		_materiales[cual] = m
	return _materiales[cual]


## Arbusto de 1 m de alto, con las ramas saliendo del suelo.
static func arbusto(semilla: int) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ramas := 8
	for i in ramas:
		var a := TAU * i / ramas + azar.randf_range(-0.3, 0.3)
		var abre := azar.randf_range(0.25, 0.85)
		var punta := Vector3(cos(a) * abre, azar.randf_range(0.55, 0.95), sin(a) * abre) * azar.randf_range(0.7, 0.95)
		var medio := punta * 0.5 + Vector3(cos(a), 0, sin(a)) * 0.07
		_rama(st, Vector3.ZERO, medio, 0.020, 0.013)
		_rama(st, medio, punta, 0.013, 0.004)
		_follaje(st, azar, punta, 0.22, 20)
		_follaje(st, azar, medio + Vector3(0, 0.10, 0), 0.20, 9)
	return st.commit()


## Árbol de 1 m de alto (se escala al sembrarlo): tronco torcido y copa ancha y rala.
static func arbol(semilla: int) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var horqueta := Vector3(0.03, 0.30, -0.02)
	_rama(st, Vector3.ZERO, horqueta, 0.034, 0.024)
	for i in 4:
		var a := TAU * i / 4.0 + azar.randf_range(-0.4, 0.4)
		var codo := horqueta + Vector3(cos(a) * 0.20, azar.randf_range(0.16, 0.26), sin(a) * 0.20)
		_rama(st, horqueta, codo, 0.019, 0.012)
		for k in 3:
			var b := a + (k - 1) * 0.75 + azar.randf_range(-0.2, 0.2)
			var punta := codo + Vector3(cos(b) * 0.24, azar.randf_range(0.10, 0.30), sin(b) * 0.24)
			_rama(st, codo, punta, 0.010, 0.004)
			_follaje(st, azar, punta, 0.17, 26)
	return st.commit()


## Cedro de 1 m de alto: tronco recto y pisos de ramas caídas. Barato, porque va por cientos en las laderas.
static func cedro(semilla: int) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rama(st, Vector3.ZERO, Vector3(0, 0.95, 0), 0.022, 0.004)
	for piso in 9:
		var alto := 0.16 + 0.092 * piso
		var largo := 0.235 * pow(1.0 - piso / 10.0, 0.85)
		for i in 13:
			var a := TAU * (i + 0.5 * (piso % 2)) / 13.0 + azar.randf_range(-0.12, 0.12)
			var fuera := Vector3(cos(a), 0, sin(a))
			var lado := Vector3(-fuera.z, 0, fuera.x) * largo * 0.23
			var l := largo * (1.0 if i % 2 == 0 else 0.74) * azar.randf_range(0.85, 1.15)
			var base := Vector3(0, alto + 0.055, 0)
			var medio := fuera * l * 0.6 + Vector3(0, alto + 0.02, 0)
			var punta := fuera * l + Vector3(0, alto - 0.045 + azar.randf_range(-0.015, 0.02), 0)
			st.set_color(CEDROS[azar.randi() % CEDROS.size()] * (0.72 + 0.045 * piso))
			st.set_normal((fuera + Vector3(0, 0.9, 0)).normalized())
			st.set_uv(Vector2(0, 1))
			for p: Vector3 in [base, medio + lado, punta, base, punta, medio - lado]:
				st.add_vertex(p)
	return st.commit()


## La misma planta cargada de nieve: blanca hacia afuera y arriba, verde hacia el tronco. No agrega ningún triángulo.
static func nevar(malla: ArrayMesh, cuanto: float) -> ArrayMesh:
	var partes := malla.surface_get_arrays(0)
	var puntos: PackedVector3Array = partes[Mesh.ARRAY_VERTEX]
	var colores: PackedColorArray = partes[Mesh.ARRAY_COLOR]
	var tiembla: PackedVector2Array = partes[Mesh.ARRAY_TEX_UV]
	var blanco := Color(0.80, 0.85, 0.92)
	for i in puntos.size():
		if tiembla[i].y < 0.5:
			continue                     # tronco y ramas
		var p := puntos[i]
		var azar := fposmod(sin(p.x * 91.7 + p.y * 57.3 + p.z * 133.1) * 4375.5, 1.0)
		var fuera := smoothstep(0.02, 0.10, Vector2(p.x, p.z).length())
		colores[i] = colores[i].lerp(blanco, cuanto * fuera * (0.50 + 0.50 * azar))
	partes[Mesh.ARRAY_COLOR] = colores
	var nueva := ArrayMesh.new()
	nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	return nueva


static func _rama(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var eje := (b - a).normalized()
	var u := eje.cross(Vector3(0.3, 0.2, 0.9)).normalized()
	var v := eje.cross(u)
	st.set_color(CORTEZA)
	st.set_uv(Vector2.ZERO)
	for i in 3:
		var n1 := u * cos(TAU * i / 3.0) + v * sin(TAU * i / 3.0)
		var n2 := u * cos(TAU * (i + 1) / 3.0) + v * sin(TAU * (i + 1) / 3.0)
		for p: Array in [[n1, a + n1 * ra], [n2, b + n2 * rb], [n1, b + n1 * rb], [n1, a + n1 * ra], [n2, a + n2 * ra], [n2, b + n2 * rb]]:
			st.set_normal(p[0])
			st.add_vertex(p[1])


static func _follaje(st: SurfaceTool, azar: RandomNumberGenerator, centro: Vector3, radio: float, hojas: int) -> void:
	for i in hojas:
		var hacia := Vector3(azar.randfn(), azar.randfn() * 0.8, azar.randfn()).normalized()
		var c := centro + hacia * radio * sqrt(azar.randf())
		var largo := (hacia + Vector3(0, 0.6, 0)).normalized() * radio * azar.randf_range(0.34, 0.62)
		var ancho := largo.cross(Vector3(azar.randfn(), azar.randfn(), azar.randfn())).normalized() * radio * azar.randf_range(0.10, 0.17)
		# Más claras arriba, como si les llegara el cielo
		st.set_color(HOJAS[azar.randi() % HOJAS.size()] * (0.78 + 0.34 * clampf(hacia.y * 0.5 + 0.5, 0.0, 1.0)))
		st.set_normal((hacia + Vector3(0, 0.7, 0)).normalized())
		st.set_uv(Vector2(0, 1))
		for p: Vector3 in [c - largo * 0.5, c + ancho, c + largo * 0.5, c - largo * 0.5, c + largo * 0.5, c - ancho]:
			st.add_vertex(p)
