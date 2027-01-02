class_name Helicoptero
extends Node3D
## El helicóptero que te deja de noche. Mira hacia -Z y su origen está en las ruedas.

const COLOR := Color("2b3128")
var de_ellos := false                     ## pintado de arena, sin la luz roja
var _rotor := Node3D.new()
var _cola := Node3D.new()
var _polvo := CPUParticles3D.new()
var _luz := OmniLight3D.new()
var _tiempo := 0.0
var _voz := AudioStreamPlayer.new()


func _ready() -> void:
	var m := Molde.new()
	var chapa := Colores.liso(COLOR if not de_ellos else Color("7d6c4c"), 0.75, 0.15)
	var oscuro := Colores.liso(Color("171a19"), 0.8)
	var vidrio := Colores.liso(Color("0d1418"), 0.12, 0.3)
	# De la cola a la nariz: el tubo se acuesta para que su eje quede en -Z
	var a := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 1.75, 0))
	m.poner(Molde.tubo([[-3.4, 0.55, 0.60, 0, 0.45], [-2.4, 1.02, 0.95, 0, 0.12], [-0.8, 1.18, 1.05], [1.8, 1.18, 1.05], [2.9, 1.10, 0.95, 0, -0.06], [3.9, 0.92, 0.72, 0, -0.22], [4.7, 0.60, 0.42, 0, -0.38], [5.05, 0.22, 0.16, 0, -0.46]], 3.2, 28), chapa, a)
	# Motores encima y mástil
	for x: float in [-0.55, 0.55]:
		m.poner(Molde.tubo([[-2.6, 0.24, 0.24], [-2.4, 0.34, 0.32], [0.6, 0.38, 0.34], [1.2, 0.26, 0.24]], 2.4, 18), chapa, a.translated(Vector3(x, 1.18, 0)))
		m.poner(Molde.tubo([[-2.95, 0.20, 0.20], [-2.5, 0.24, 0.24]], 2.0, 16), oscuro, a.translated(Vector3(x, 1.18, 0)))
	m.poner(Molde.tubo([[0.9, 0.42, 0.9], [1.45, 0.24, 0.42], [1.95, 0.13, 0.13], [2.35, 0.11, 0.11]], 2.4, 18), chapa, Transform3D(Basis(), Vector3(0, 1.75, -0.2)))
	# Cola, estabilizador y deriva
	m.poner(Molde.tubo([[-10.6, 0.17, 0.20, 0, 0.95], [-8.0, 0.24, 0.30, 0, 0.78], [-3.2, 0.52, 0.58, 0, 0.46]], 2.4, 20), chapa, a)
	m.poner(Molde.bloque(Vector3(0.14, 2.3, 0.95), 5.0), chapa, Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 3.5, 10.7)))
	m.poner(Molde.bloque(Vector3(3.6, 0.09, 0.75), 5.0), chapa, Transform3D(Basis(), Vector3(0, 2.75, 10.1)))
	# Vidrios de la cabina y puerta abierta a cada lado
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bloque(Vector3(0.70, 0.62, 0.05), 5.0), vidrio, Transform3D(Basis(Vector3.UP, -lado * 0.30) * Basis(Vector3.RIGHT, 0.72), Vector3(lado * 0.44, 2.22, -3.98)))
		m.poner(Molde.bloque(Vector3(0.05, 0.66, 0.90), 5.0), vidrio, Transform3D(Basis(Vector3.UP, lado * 0.10), Vector3(lado * 1.10, 2.15, -2.85)))
		m.poner(Molde.bloque(Vector3(0.06, 1.42, 1.75), 6.0), oscuro, Transform3D(Basis(), Vector3(lado * 1.165, 1.78, -0.65)))
		m.poner(Molde.bloque(Vector3(0.07, 1.40, 1.55), 6.0), chapa, Transform3D(Basis(), Vector3(lado * 1.24, 1.78, 1.10)))
		# Ruedas del frente con su brazo
		var brazo := Molde.barra(Vector3(lado * 0.95, 0.95, -1.9), Vector3(lado * 1.45, 0.42, -2.0), 0.08, 0.07)
		m.poner(brazo[0], oscuro, brazo[1])
		m.poner(Molde.tubo([[-0.13, 0.30, 0.30], [-0.09, 0.40, 0.40], [0.09, 0.40, 0.40], [0.13, 0.30, 0.30]], 2.0, 20), oscuro, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(lado * 1.50, 0.40, -2.0)))
	m.poner(Molde.tubo([[-0.10, 0.20, 0.20], [-0.06, 0.28, 0.28], [0.06, 0.28, 0.28], [0.10, 0.20, 0.20]], 2.0, 18), oscuro, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.80, 9.2)))
	var poste := Molde.barra(Vector3(0, 0.8, 9.2), Vector3(0, 2.4, 8.9), 0.06, 0.08)
	m.poner(poste[0], oscuro, poste[1])
	m.en(self)
	# Rotor principal: cuatro palas y el disco borroso que dejan al girar
	var p := Molde.new()
	for k in 4:
		p.poner(Molde.bloque(Vector3(7.4, 0.05, 0.46), 5.0), oscuro, Transform3D(Basis(Vector3.UP, k * PI * 0.5) * Basis(Vector3.BACK, 0.025), Basis(Vector3.UP, k * PI * 0.5) * Vector3(4.0, 0.09, 0)))
	p.poner(Molde.tubo([[-0.14, 0.34, 0.34], [0.16, 0.26, 0.26]], 2.0, 16), oscuro)
	p.en(_rotor)
	_rotor.position = Vector3(0, 4.15, -0.2)
	_rotor.add_child(_disco(7.7, 0.16))
	add_child(_rotor)
	var c := Molde.new()
	for k in 2:
		c.poner(Molde.bloque(Vector3(2.9, 0.04, 0.22), 5.0), oscuro, Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO))
	c.en(_cola)
	_cola.position = Vector3(0.24, 4.35, 11.05)
	_cola.rotation.z = PI * 0.5
	_cola.add_child(_disco(1.5, 0.22))
	add_child(_cola)
	# Luz roja de cabina: apenas se ve desde fuera
	_luz.light_color = Color(1.0, 0.18, 0.10)
	_luz.light_energy = 1.6
	_luz.omni_range = 5.0
	_luz.position = Vector3(1.7, 1.9, -0.6)
	add_child(_luz)
	_polvo.amount = 90
	_polvo.lifetime = 1.6
	_polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_polvo.emission_ring_axis = Vector3.UP
	_polvo.emission_ring_radius = 7.0
	_polvo.emission_ring_inner_radius = 3.0
	_polvo.emission_ring_height = 0.3
	_polvo.direction = Vector3.UP
	_polvo.spread = 70.0
	_polvo.gravity = Vector3(0, 0.6, 0)
	_polvo.radial_accel_min = 9.0
	_polvo.radial_accel_max = 16.0
	_polvo.initial_velocity_min = 1.0
	_polvo.initial_velocity_max = 3.0
	_polvo.scale_amount_min = 1.2
	_polvo.scale_amount_max = 3.4
	_polvo.top_level = true
	_polvo.mesh = bruma()
	var tinte := Gradient.new()
	tinte.set_color(0, Color(0.66, 0.60, 0.50, 0.55))
	tinte.set_color(1, Color(0.62, 0.55, 0.45, 0.0))
	_polvo.color_ramp = tinte
	add_child(_polvo)
	# Un sonido corto que se repite sin corte
	var sonido := (load("res://sonidos/helicoptero.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	sonido.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sonido.loop_end = int(sonido.get_length() * sonido.mix_rate)
	_voz.stream = sonido
	_voz.bus = &"Ambiente"
	_voz.volume_db = -60.0
	add_child(_voz)
	_voz.play()


## Más fuerte cuanto más cerca. De lejos llega sobre todo el golpe de las palas, más grave.
func oir(desde: Vector3, delta: float) -> void:
	var d := global_position.distance_to(desde)
	var meta := clampf(-4.0 - 20.0 * maxf(0.0, log(maxf(d, 12.0) / 12.0) / log(10.0)) - d / 90.0, -60.0, -4.0) if visible else -60.0
	_voz.volume_db = lerpf(_voz.volume_db, meta, 1.0 - exp(-4.0 * delta))
	_voz.pitch_scale = lerpf(1.0, 0.86, clampf(d / 900.0, 0.0, 1.0))


## Una bocanada blanda que siempre mira a la cámara: polvo o humo, según su color.
static func bruma(con_tamano := false) -> QuadMesh:
	var malla := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://juego/bruma.gdshader")
	mat.set_shader_parameter("mancha", _nube())
	mat.set_shader_parameter("con_tamano", 1.0 if con_tamano else 0.0)
	malla.material = mat
	return malla


static func _nube() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	return t


func _disco(radio: float, fuerza: float) -> MeshInstance3D:
	var disco := MeshInstance3D.new()
	var malla := CylinderMesh.new()
	malla.top_radius = radio
	malla.bottom_radius = radio
	malla.height = 0.01
	malla.radial_segments = 40
	disco.mesh = malla
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.05, 0.06, 0.07, fuerza)
	disco.material_override = mat
	return disco


## `suelo`: altura del terreno debajo. El polvo solo sube cuando está cerca.
func girar(delta: float, suelo: float) -> void:
	_tiempo += delta
	_rotor.rotation.y = fposmod(_rotor.rotation.y - 27.0 * delta, TAU)
	_cola.rotate_object_local(Vector3.UP, 60.0 * delta)
	var alto := global_position.y - suelo
	_polvo.emitting = alto < 14.0
	_polvo.global_position = Vector3(global_position.x, suelo + 0.2, global_position.z)
