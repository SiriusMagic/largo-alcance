class_name PlantaSelva
extends RefCounted
## Las plantas de la selva, hechas por código y sin transparencias. Miden 1 m de alto y se escalan al sembrarlas.

const VERDES: Array[Color] = [Color("3f5f28"), Color("4f7432"), Color("345022"), Color("61843a"), Color("2c451e")]


## Tronco recto con raíces anchas y copa en pisos, arriba del todo.
static func gigante(semilla: int) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var st := _nueva()
	var arriba := Vector3(azar.randf_range(-0.02, 0.02), 0.70, azar.randf_range(-0.02, 0.02))
	Planta._rama(st, Vector3.ZERO, arriba, 0.024, 0.013)
	for i in 4:
		var a := TAU * i / 4.0 + azar.randf_range(-0.3, 0.3)
		var fuera := Vector3(cos(a), 0, sin(a))
		_hoja(st, [Vector3(0, 0.12, 0) + fuera * 0.012, fuera * 0.062, Vector3(0, -0.01, 0)], Planta.CORTEZA * 0.85, fuera.rotated(Vector3.UP, 0.8), false)
	for i in 7:
		var a := TAU * i / 7.0 + azar.randf_range(-0.35, 0.35)
		var codo := Vector3(cos(a) * azar.randf_range(0.10, 0.21), azar.randf_range(0.70, 0.90), sin(a) * azar.randf_range(0.10, 0.21))
		if i < 5:
			Planta._rama(st, arriba - Vector3(0, 0.06 * (i % 3), 0), codo, 0.008, 0.003)
		_copa(st, azar, codo, azar.randf_range(0.095, 0.135), 24)
		# Lianas que cuelgan de algunas ramas
		if i % 3 == 0:
			var q := codo * Vector3(0.8, 1, 0.8)
			var baja := azar.randf_range(0.30, 0.55)
			_hoja(st, [q, q - Vector3(0.004, baja, 0.0), q - Vector3(-0.002, baja, 0.002)], Color("4a4a2a"), Vector3(cos(a), 0.3, sin(a)))
	return st.commit()


## Un montón de hojas grandes que caen hacia afuera.
static func _copa(st: SurfaceTool, azar: RandomNumberGenerator, centro: Vector3, radio: float, hojas: int) -> void:
	for i in hojas:
		var d := Vector3(azar.randfn(), absf(azar.randfn()) * 0.75 - 0.15, azar.randfn()).normalized()
		var base := centro + d * radio * 0.35
		var punta := centro + d * radio * azar.randf_range(0.95, 1.4) - Vector3(0, radio * 0.18, 0)
		var lado := d.cross(Vector3.UP).normalized() * radio * azar.randf_range(0.22, 0.36)
		var medio := (base + punta) * 0.5 + Vector3(0, radio * 0.10, 0)
		_hoja(st, [base, medio + lado, punta, base, punta, medio - lado], VERDES[azar.randi() % 5] * (0.70 + 0.55 * clampf(d.y * 0.6 + 0.4, 0.0, 1.0)), d + Vector3(0, 0.7, 0))


static func palmera(semilla: int) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var st := _nueva()
	var p := Vector3.ZERO
	for i in 4:
		var q := p + Vector3(0.022, 0.19, 0.008 * (i % 2))
		Planta._rama(st, p, q, 0.017 - i * 0.002, 0.015 - i * 0.002)
		p = q
	for i in 13:
		var a := TAU * i / 13.0 + azar.randf_range(-0.15, 0.15)
		var fuera := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-fuera.z, 0, fuera.x) * 0.052
		var sube := azar.randf_range(0.02, 0.17)
		var c1 := p + fuera * 0.13 + Vector3(0, sube, 0)
		var c2 := p + fuera * 0.30 + Vector3(0, sube - 0.15, 0)
		var tono := VERDES[azar.randi() % 4] * azar.randf_range(0.85, 1.15)
		_hoja(st, [p, c1 + lado, c1 - lado], tono, fuera + Vector3(0, 1, 0))
		_hoja(st, [c1 + lado, c2, c1 - lado], tono * 0.85, fuera + Vector3(0, 0.6, 0))
	return st.commit()


static func helecho(semilla: int) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var st := _nueva()
	for i in 11:
		var a := TAU * i / 11.0 + azar.randf_range(-0.2, 0.2)
		var fuera := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-fuera.z, 0, fuera.x) * 0.11
		var largo := azar.randf_range(0.65, 1.0)
		var c1 := fuera * 0.42 * largo + Vector3(0, azar.randf_range(0.45, 0.75), 0)
		var c2 := fuera * 0.95 * largo + Vector3(0, azar.randf_range(0.15, 0.45), 0)
		var tono := VERDES[azar.randi() % 5] * azar.randf_range(0.9, 1.25)
		_hoja(st, [Vector3.ZERO, c1 + lado, c1 - lado], tono * 0.75, fuera + Vector3(0, 1.0, 0))
		_hoja(st, [c1 + lado, c2, c1 - lado], tono, fuera + Vector3(0, 0.8, 0))
	return st.commit()


## Matorral de hojas anchas, a la altura del pecho.
static func mata(semilla: int) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var st := _nueva()
	for i in 26:
		var a := azar.randf() * TAU
		var fuera := Vector3(cos(a), 0, sin(a))
		var base := fuera * azar.randf_range(0.0, 0.25) + Vector3(0, azar.randf_range(0.0, 0.55), 0)
		var punta := base + fuera * azar.randf_range(0.25, 0.48) + Vector3(0, azar.randf_range(0.10, 0.45), 0)
		var lado := Vector3(-fuera.z, 0, fuera.x) * azar.randf_range(0.09, 0.15)
		var medio := (base + punta) * 0.5 + Vector3(0, 0.05, 0)
		_hoja(st, [base, medio + lado, punta, base, punta, medio - lado], VERDES[azar.randi() % 5] * azar.randf_range(0.8, 1.2), fuera + Vector3(0, 0.9, 0))
	return st.commit()


static func _nueva() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _hoja(st: SurfaceTool, puntos: Array, color: Color, normal: Vector3, mueve := true) -> void:
	st.set_color(color)
	st.set_normal(normal.normalized())
	st.set_uv(Vector2(0, 1 if mueve else 0))
	for p: Vector3 in puntos:
		st.add_vertex(p)
