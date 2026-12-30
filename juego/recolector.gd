class_name Recolector
extends Node3D
## Recolector de lluvia: una lona entre cuatro varas que lleva el agua a un bidón plegable. Se arma en el suelo, a cielo abierto;
## con lluvia, tormenta o nevada se llena solo, y de ahí salen botellas de agua limpia.

const CABE := 6.0                       ## medios litros
const POR_SEGUNDO := 1.0 / 22.0         ## con lluvia común: una botella cada 22 s
var agua := 0.0
var objeto: Objeto
var _nivel := MeshInstance3D.new()
var _gotas := CPUParticles3D.new()


func _init(o: Objeto = null) -> void:
	objeto = o
	var lona := Colores.tela(Color("5a6b52"), 1.4)
	var vara := Colores.metal()
	var m := Molde.new()
	# Las varas, dos altas y dos bajas para que el agua corra hacia el embudo
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var alto := 1.02 if z < 0.0 else 0.82
			var b := Molde.barra(Vector3(x * 0.66, 0, z * 0.60), Vector3(x * 0.58, alto, z * 0.54), 0.014, 0.012, 8)
			m.poner(b[0], vara, b[1])
	m.en(self)
	var malla := MeshInstance3D.new()
	malla.mesh = _lona()
	malla.material_override = lona
	add_child(malla)
	var bidon := Molde.new()
	bidon.poner(Molde.tubo([[0.0, 0.10, 0.10], [0.02, 0.15, 0.15], [0.24, 0.15, 0.15], [0.29, 0.06, 0.06], [0.33, 0.045, 0.045]], 2.6, 18), Colores.liso(Color(0.62, 0.74, 0.80), 0.35), Transform3D.IDENTITY)
	bidon.en(self)
	var cinta := CylinderMesh.new()
	cinta.top_radius = 0.156
	cinta.bottom_radius = 0.156
	cinta.height = 1.0
	cinta.radial_segments = 18
	_nivel.mesh = cinta
	_nivel.material_override = Colores.liso(Color("3f86b8"), 0.2)
	_nivel.visible = false
	add_child(_nivel)
	_gotas.amount = 10
	_gotas.lifetime = 0.32
	_gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINT
	_gotas.position = Vector3(0, 0.55, 0)
	_gotas.direction = Vector3.DOWN
	_gotas.spread = 3.0
	_gotas.initial_velocity_min = 0.4
	_gotas.initial_velocity_max = 0.6
	var gota := SphereMesh.new()
	gota.radius = 0.010
	gota.height = 0.034
	gota.radial_segments = 5
	gota.rings = 2
	gota.material = Colores.liso(Color("a9d3e8"), 0.1)
	_gotas.mesh = gota
	_gotas.emitting = false
	add_child(_gotas)


## Lona que cuelga hacia el centro.
static func _lona() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := func(i: int, k: int) -> Vector3:
		var u := i / 8.0 * 2.0 - 1.0
		var v := k / 8.0 * 2.0 - 1.0
		var r := clampf(Vector2(u, v).length(), 0.0, 1.0)
		return Vector3(u * 0.60, lerpf(0.55, 0.92 - v * 0.10, pow(r, 0.62)), v * 0.56)
	for i in 8:
		for k in 8:
			for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				st.set_uv(Vector2(q[0], q[1]) / 8.0)
				st.add_vertex(p.call(q[0], q[1]))
	# La cara de abajo también se ve
	for i in 8:
		for k in 8:
			for q: Array in [[i + 1, k + 1], [i + 1, k], [i, k], [i, k + 1], [i + 1, k + 1], [i, k]]:
				st.set_uv(Vector2(q[0], q[1]) / 8.0)
				st.add_vertex((p.call(q[0], q[1]) as Vector3) - Vector3(0, 0.006, 0))
	st.generate_normals()
	return st.commit()


## `cae`: cuánta agua cae ahora, 0 bajo techo.
func avanzar(delta: float, cae: float) -> void:
	agua = minf(CABE, agua + delta * POR_SEGUNDO * cae)
	_gotas.emitting = cae > 0.0 and agua < CABE
	_nivel.visible = agua > 0.15
	var alto := 0.20 * agua / CABE
	_nivel.scale.y = maxf(alto, 0.005)
	_nivel.position.y = 0.03 + alto * 0.5


## Botellas enteras listas para sacar.
func botellas() -> int:
	return floori(agua)
