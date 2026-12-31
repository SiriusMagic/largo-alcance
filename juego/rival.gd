class_name Rival
extends Guardia
## El otro francotirador. Espera tras una piedra, apunta (y si el sol le da en el lente, brilla), tira y se cambia de sitio.
## No hay marca que lo señale: solo lo que haría de verdad.

enum Hace { ACECHA, APUNTA, CAMBIA }

signal disparo_lejano(quien: Rival)
signal se_movio(quien: Rival)

const APUNTA_DURA := Vector2(1.2, 2.0)    ## segundos que brilla antes de tirar
const ENTRE_TIROS := Vector2(5.0, 8.0)
const ACECHA_DURA := Vector2(11.0, 17.0)  ## recién llegado a un sitio, lo que tarda en volver a encontrarte
const ANDA := 1.7
const BRILLA_HASTA := deg_to_rad(68.0)    ## entre el lente y el sol
const POLVO_DURA := 2.7

static var _malla_quieto: ArrayMesh

var hace := Hace.ACECHA
var sitios: Array[Vector2] = []           ## los del nido, a 8 a 15 m uno de otro
var sitio := 0
var sol := Vector3.UP                     ## hacia el sol
var luz := 1.0                            ## cuánto sol dejan pasar las nubes
var aire := Vector3.ZERO
var tiros_aqui := 0
var tope_aqui := 1                        ## uno o dos tiros y se va
var queda := 25.0
var brillo := MeshInstance3D.new()
var polvo := MeshInstance3D.new()
var _brilla: ShaderMaterial
var _empolva: ShaderMaterial
var _edad_polvo := 1.0
var _latido := 0.0


func _ready() -> void:
	super()
	_lejos.mesh = malla()
	_brilla = _poner_marca(brillo, false, 0.9, 11.0, Color(1.0, 0.97, 0.88))
	_empolva = _poner_marca(polvo, true, 1.6, 8.0, Color("ecdfc2"))
	polvo.top_level = true
	_postura = 1
	hace = Hace.ACECHA


func _poner_marca(nodo: MeshInstance3D, de_polvo: bool, metros: float, minimo: float, tinte: Color) -> ShaderMaterial:
	var cara := QuadMesh.new()
	cara.size = Vector2.ONE
	cara.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))      # de lejos el cuadro se agranda solo
	var m := ShaderMaterial.new()
	m.shader = preload("res://juego/brillo_lejano.gdshader")
	m.set_shader_parameter("de_polvo", de_polvo)
	m.set_shader_parameter("metros", metros)
	m.set_shader_parameter("minimo", minimo)
	m.set_shader_parameter("tinte", tinte)
	nodo.mesh = cara
	nodo.material_override = m
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.visible = false
	add_child(nodo)
	return m


## Una rodilla en tierra, el rifle sobre la piedra y una red del color del cerro. Una sola malla: a esa distancia no hace falta más.
static func malla() -> ArrayMesh:
	if _malla_quieto != null:
		return _malla_quieto
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pon := func(pieza: Array, color: Color) -> void:
		st.set_color(color.srgb_to_linear())
		var caras := (pieza[0] as Mesh).get_faces()
		var lugar: Transform3D = pieza[1]
		for i in range(0, caras.size(), 3):
			var p := lugar * caras[i]
			var q := lugar * caras[i + 1]
			var r := lugar * caras[i + 2]
			st.set_normal((r - p).cross(q - p).normalized())
			for v: Vector3 in [p, q, r]:
				st.add_vertex(v)
	var red := Color("8d7a58")
	var oscuro := Color("5d5140")
	var piel := Color("a98265")
	var negro := Color("24231f")
	for b: Array in [[Vector3(0.10, 0.07, 0.36), Vector3(0.10, 0.10, -0.04), 0.06, 0.07, oscuro], [Vector3(0.10, 0.10, -0.02), Vector3(0.08, 0.50, 0.14), 0.085, 0.10, oscuro],
			[Vector3(-0.12, 0.04, -0.30), Vector3(-0.12, 0.50, -0.34), 0.055, 0.075, oscuro], [Vector3(-0.12, 0.50, -0.34), Vector3(-0.06, 0.52, 0.12), 0.085, 0.10, oscuro],
			[Vector3(0, 0.44, 0.15), Vector3(0, 0.98, 0.0), 0.185, 0.205, red], [Vector3(0, 0.96, 0.01), Vector3(0.02, 1.10, -0.06), 0.13, 0.08, red],
			[Vector3(0.18, 0.94, 0.0), Vector3(0.27, 0.76, -0.18), 0.065, 0.055, red], [Vector3(0.27, 0.76, -0.18), Vector3(0.07, 0.97, -0.30), 0.052, 0.042, red],
			[Vector3(-0.18, 0.94, 0.0), Vector3(-0.15, 0.76, -0.30), 0.065, 0.055, red], [Vector3(-0.15, 0.76, -0.30), Vector3(0.03, 0.97, -0.55), 0.052, 0.042, red],
			[Vector3(0.05, 1.00, 0.10), Vector3(0.05, 1.00, -0.42), 0.034, 0.030, negro], [Vector3(0.05, 1.02, -0.40), Vector3(0.05, 1.03, -1.02), 0.013, 0.013, negro], [Vector3(0.05, 1.09, -0.04), Vector3(0.05, 1.09, -0.36), 0.026, 0.032, negro]]:
		pon.call(Molde.barra(b[0], b[1], b[2], b[3], 7), b[4])
	pon.call([Molde.tubo([[0.0, 0.05, 0.06], [0.08, 0.085, 0.10], [0.19, 0.088, 0.105], [0.25, 0.05, 0.06]], 2.0, 9), Transform3D(Basis(), Vector3(0.03, 1.08, -0.10))], piel)
	# La capucha de red, y lo que cuelga a la espalda
	pon.call([Molde.tubo([[0.0, 0.20, 0.17], [0.10, 0.125, 0.135], [0.20, 0.125, 0.14], [0.27, 0.07, 0.08]], 2.0, 9), Transform3D(Basis(), Vector3(0.03, 1.06, -0.055))], red.lightened(0.08))
	pon.call([Molde.tubo([[0.0, 0.26, 0.10], [0.40, 0.23, 0.09], [0.62, 0.15, 0.06]], 2.0, 9), Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 0.40, 0.24))], red.darkened(0.12))
	_malla_quieto = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malla_quieto.surface_set_material(0, mat)
	return _malla_quieto


## Desde dónde mira y tira: el lente, por encima de la piedra.
func lente() -> Vector3:
	return global_transform * Vector3(0.05, 1.09, -0.40)


func ojos() -> Vector3:
	return lente()


func centro() -> Vector3:
	return global_position + Vector3(0, 0.88, 0)


func detallar(alto: float, _a_la_vista: bool) -> void:
	_lejos.visible = alto > 0.6


## Los tiros que da por fallados ya vienen con su error: nada de azar encima.
func desvio(_d: float) -> Vector2:
	return Vector2.ZERO


func bala() -> StringName:
	return &"c308"


func ponerse(cual: int) -> void:
	sitio = cual
	global_position = Vector3(sitios[cual].x, mundo.altura(sitios[cual].x, sitios[cual].y), sitios[cual].y)
	tiros_aqui = 0
	tope_aqui = 1 if _azar.randf() < 0.5 else 2


## Cuánto brilla su lente: solo apuntando, con sol y con el lente vuelto hacia él.
func cuanto_brilla() -> float:
	if hace != Hace.APUNTA or not en_pie:
		return 0.0
	var angulo := (-global_basis.z).angle_to(sol)
	return luz * smoothstep(BRILLA_HASTA, BRILLA_HASTA * 0.6, angulo)


func avanzar(delta: float, _oido := 0.0, _tapa := 0.0) -> void:
	_las_marcas(delta)
	if not en_pie:
		return
	var va := jugador.global_position - global_position
	match hace:
		Hace.ACECHA:
			rotation.y = atan2(-va.x, -va.z)
			_pose.position.y = lerpf(_pose.position.y, -0.16, 1.0 - exp(-4.0 * delta))       # entre tiros baja la cabeza
			queda -= delta
			if queda <= 0.0:
				hace = Hace.APUNTA
				queda = _azar.randf_range(APUNTA_DURA.x, APUNTA_DURA.y)
		Hace.APUNTA:
			rotation.y = atan2(-va.x, -va.z)
			_pose.position.y = lerpf(_pose.position.y, 0.0, 1.0 - exp(-7.0 * delta))
			queda -= delta
			if queda <= 0.0:
				_tirar()
		Hace.CAMBIA:
			_pose.position.y = lerpf(_pose.position.y, -0.10, 1.0 - exp(-7.0 * delta))
			var aqui := Vector2(global_position.x, global_position.z)
			var falta := sitios[sitio] - aqui
			var paso := ANDA * (0.6 if pierna_mal else 1.0) * delta
			if falta.length() <= paso:
				ponerse(sitio)
				hace = Hace.ACECHA
				queda = _azar.randf_range(ACECHA_DURA.x, ACECHA_DURA.y)
				se_movio.emit(self)
			else:
				aqui += falta.normalized() * paso
				global_position = Vector3(aqui.x, mundo.altura(aqui.x, aqui.y), aqui.y)
				rotation.y = lerp_angle(rotation.y, atan2(-falta.x, -falta.y), 1.0 - exp(-8.0 * delta))
				_lejos.rotation.z = sin(Time.get_ticks_msec() * 0.009) * 0.05


func _tirar() -> void:
	gastadas += 1
	tiros_aqui += 1
	_edad_polvo = 0.0
	polvo.global_position = global_transform * Vector3(0.05, 0.45, -1.3)
	hace = Hace.ACECHA
	queda = _azar.randf_range(ENTRE_TIROS.x, ENTRE_TIROS.y)
	_las_marcas(0.0)
	disparo_lejano.emit(self)
	if tiros_aqui >= tope_aqui:
		cambiar()


## A otra piedra del mismo nido, de 8 a 15 m más allá.
func cambiar() -> void:
	if hace == Hace.CAMBIA or not en_pie or sitios.size() < 2:
		return
	var otras: Array[int] = []
	for i in sitios.size():
		var d := sitios[i].distance_to(sitios[sitio])
		if i != sitio and d >= 8.0 and d <= 15.0:
			otras.append(i)
	if otras.is_empty():
		return
	sitio = otras[_azar.randi() % otras.size()]
	hace = Hace.CAMBIA


func _las_marcas(delta: float) -> void:
	_latido += delta
	var k := cuanto_brilla()
	brillo.visible = k > 0.02
	if brillo.visible:
		brillo.position = Vector3(0.05, 1.09, -0.44)
		_brilla.set_shader_parameter("fuerza", k * (0.72 + 0.28 * sin(_latido * 9.0) * sin(_latido * 5.3)))
	if _edad_polvo < 1.0:
		_edad_polvo = minf(1.0, _edad_polvo + delta / POLVO_DURA)
		polvo.global_position += aire * 0.22 * delta
		_empolva.set_shader_parameter("edad", _edad_polvo)
		_empolva.set_shader_parameter("metros", lerpf(1.4, 5.2, sqrt(_edad_polvo)))
		_empolva.set_shader_parameter("fuerza", smoothstep(0.0, 0.04, _edad_polvo) * (1.0 - smoothstep(0.45, 1.0, _edad_polvo)))
	polvo.visible = _edad_polvo < 1.0


func caer() -> void:
	brillo.visible = false
	hace = Hace.ACECHA
	super()
	_pose.rotation.y = 0.0


# --- Lo que hace un guardia y él no --------------------------------------------------------------

func oir_tiro(_origen: Vector3, _error: float, _cuanto: float, _tope_e := 45.0) -> void:
	pass


func asustar(_cuanto: float, _desde: Vector3, _segundos: float) -> void:
	pass


func alertar(_donde: Vector3, _avisar: bool) -> void:
	pass


func acudir(_donde: Vector3) -> void:
	pass


func huir(_de: Vector3, _segundos: float) -> void:
	pass


func cubrirse(_desde: Vector3, _segundos: float) -> void:
	pass
