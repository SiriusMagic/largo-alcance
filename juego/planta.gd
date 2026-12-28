class_name Planta
extends RefCounted
## Arbustos y arbolitos del desierto, hechos por código: ramas que se dividen y hojas sueltas en las puntas.
## COLOR lleva el color; UV.y = 1 en las hojas, que son las que mueve el viento.

const CORTEZA := Color("55483a")
const HOJAS: Array[Color] = [Color("5a6440"), Color("6b7149"), Color("4a5539"), Color("7a7a56")]

static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://juego/planta.gdshader")
	return _material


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
