class_name FiguraCivil
extends FiguraGuardia
## Un pastor o un niño: túnica, chaleco de lana y manto. Sin armas.

var nino := false
var manos_arriba := false
var sentado := false
var _sube := 0.0


func _tono() -> Dictionary:
	return Civil.ROPAS[variante % Civil.ROPAS.size()]


func _agarre(lado: float) -> Array[Vector3]:
	return [Vector3(lado * 0.262, -0.235, 0.045), Vector3(lado * 0.250, -0.480, -0.035)]


func _rifle() -> Node3D:
	return Node3D.new()


func _torso() -> void:
	var m := Molde.new()
	var tela := _ropa()
	m.poner(Molde.tubo([[-0.20, 0.196, 0.156], [-0.04, 0.180, 0.136], [0.20, 0.180, 0.130], [0.36, 0.195, 0.135], [0.47, 0.208, 0.130], [0.54, 0.190, 0.114], [0.60, 0.112, 0.086], [0.640, 0.072, 0.076]]), tela)
	m.poner(Molde.tubo([[0.02, 0.186, 0.142], [0.20, 0.188, 0.140], [0.44, 0.202, 0.140], [0.53, 0.150, 0.118]], 2.4), Colores.tela(Color(_tono().chaleco)))
	# Manto sobre los hombros
	var manto := Colores.tela(Color(_tono().tocado).darkened(0.15))
	m.poner(Molde.tubo([[0.40, 0.226, 0.150], [0.50, 0.222, 0.148], [0.57, 0.170, 0.124], [0.605, 0.120, 0.096]], 2.3), manto)
	m.poner(Molde.bloque(Vector3(0.12, 0.34, 0.03), 4.0), manto, Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(0.085, 0.30, -0.150)))
	m.en(_cuerpo)


func _cabeza() -> void:
	if not nino:
		super()
		return
	_cuello.position.y = 0.69
	_cuerpo.add_child(_cuello)
	var m := Molde.new()
	var piel := Colores.liso(_piel(), 0.75)
	var pelo := Colores.tela(Color("231b16"))
	m.poner(Molde.tubo([[-0.05, 0.050, 0.054], [-0.02, 0.066, 0.080, 0, -0.012], [0.04, 0.082, 0.096, 0, -0.010], [0.11, 0.086, 0.102, 0, -0.006], [0.17, 0.078, 0.092]], 2.1, 16), piel)
	m.poner(Molde.tubo([[0.026, 0.010, 0.007, 0, -0.106], [0.050, 0.008, 0.008, 0, -0.106]], 2.0, 8), piel)
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bola(0.010, 0.008, 0.004), Colores.liso(Color("1d1814"), 0.3), Transform3D(Basis(), Vector3(lado * 0.032, 0.058, -0.104)))
		m.poner(Molde.bloque(Vector3(0.028, 0.006, 0.010), 4.0), pelo, Transform3D(Basis(), Vector3(lado * 0.032, 0.080, -0.104)))
	m.poner(Molde.tubo([[0.070, 0.088, 0.096, 0, 0.016], [0.120, 0.092, 0.108, 0, 0.004], [0.150, 0.090, 0.106]], 2.1, 16), pelo)
	m.poner(Molde.tubo([[0.128, 0.093, 0.109], [0.175, 0.092, 0.107], [0.205, 0.080, 0.094], [0.212, 0.030, 0.036]], 2.0, 18), Colores.tela(Color(_tono().tocado)))
	m.en(_cuello)


func animar(rapidez: float, delta: float, postura := 0, ladear := 0.0, mirada := Vector2.ZERO) -> void:
	super(rapidez, delta, postura, ladear, mirada)
	_rifle_manos.visible = false
	_sube = lerpf(_sube, 1.0 if manos_arriba else 0.0, 1.0 - exp(-5.0 * delta))
	_brazos.rotation.x += 0.42 + _sube * 2.35


static var _enteras := {}

## De una sola pieza, de pie o en una cama.
static func entera(tono: int, chico: bool, echado: bool) -> ArrayMesh:
	var clave := tono % Civil.ROPAS.size() + (10 if chico else 0) + (100 if echado else 0)
	if _enteras.has(clave):
		return _enteras[clave]
	var t: Dictionary = Civil.ROPAS[tono % Civil.ROPAS.size()]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pie := Transform3D(Basis().scaled(Vector3.ONE * (0.70 if chico else 1.0)), Vector3.ZERO)
	if echado:                               # boca arriba, la cabeza hacia -Z
		pie = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.12, 0.90)) * pie
	var pon := func(malla: Mesh, color: Color, lugar: Transform3D) -> void:
		st.set_color(color.srgb_to_linear())
		var caras := malla.get_faces()
		for i in range(0, caras.size(), 3):
			var a := pie * lugar * caras[i]
			var b := pie * lugar * caras[i + 1]
			var c := pie * lugar * caras[i + 2]
			var n := (c - a).cross(b - a).normalized()
			for v: Vector3 in [a, b, c]:
				st.set_normal(n)
				st.add_vertex(v)
	var ropa := Color(t.ropa)
	for lado: float in [-1.0, 1.0]:
		pon.call(Molde.tubo([[0.0, 0.05, 0.10], [0.12, 0.075, 0.08], [0.52, 0.095, 0.105]], 2.0, 8), ropa.darkened(0.1), Transform3D(Basis(), Vector3(lado * 0.10, 0, 0)))
		var brazo := Molde.barra(Vector3(lado * 0.21, 1.42, 0), Vector3(lado * 0.26, 1.13, 0.02), 0.066, 0.055, 8)
		pon.call(brazo[0], ropa, brazo[1])
		var mano := Molde.barra(Vector3(lado * 0.26, 1.13, 0.02), Vector3(lado * 0.24, 0.86, -0.06), 0.052, 0.036, 8)
		pon.call(mano[0], ropa, mano[1])
	pon.call(Molde.tubo([[0.46, 0.215, 0.18], [0.90, 0.180, 0.14], [1.30, 0.195, 0.13], [1.46, 0.185, 0.11], [1.53, 0.08, 0.08]], 2.0, 12), ropa, Transform3D.IDENTITY)
	pon.call(Molde.tubo([[0.96, 0.190, 0.148], [1.36, 0.204, 0.148]], 2.4, 12), Color(t.chaleco), Transform3D.IDENTITY)
	pon.call(Molde.tubo([[1.52, 0.05, 0.06], [1.58, 0.068, 0.084], [1.66, 0.078, 0.094], [1.76, 0.070, 0.084]], 2.0, 12), Color("8f6a50"), Transform3D(Basis(), Vector3(0, 0, -0.01)))
	pon.call(Molde.tubo([[1.71, 0.086, 0.104], [1.76, 0.096, 0.114], [1.81, 0.084, 0.100], [1.84, 0.03, 0.04]], 2.0, 12), Color(t.tocado), Transform3D.IDENTITY)
	var malla := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	malla.surface_set_material(0, mat)
	_enteras[clave] = malla
	return malla
