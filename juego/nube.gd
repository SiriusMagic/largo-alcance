class_name Nube
extends Node3D
## El humo o el gas de una granada. Crece, se queda un rato y se deshace con el viento. A través de ella nadie ve a nadie;
## la de gas, además, hace toser y salir corriendo a quien no lleve máscara.

const DURA := {&"humo": 24.0, &"gas": 17.0}
const RADIO := {&"humo": 7.0, &"gas": 5.5}
const TINTE := {&"humo": Color(0.86, 0.87, 0.86, 0.80), &"gas": Color(0.72, 0.74, 0.42, 0.62)}

static var vivas: Array[Nube] = []

var juego: Principal
var clase := &"humo"
var tiempo := 0.0
var _humo := CPUParticles3D.new()
var _turno := 0.0


## Si entre esos dos puntos hay humo o gas de por medio.
static func tapa(de: Vector3, a: Vector3) -> bool:
	for n in vivas:
		if not is_instance_valid(n):
			continue
		var r := n.radio()
		if r < 1.5:
			continue
		var c := n.global_position + Vector3(0, r * 0.35, 0)
		if Geometry3D.get_closest_point_to_segment(c, de, a).distance_to(c) < r * 0.82:
			return true
	return false


func radio() -> float:
	var dura: float = DURA[clase]
	return (RADIO[clase] as float) * smoothstep(0.0, 2.6, tiempo) * (1.0 - 0.75 * smoothstep(dura - 5.0, dura, tiempo))


func contiene(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < radio() and absf(p.y - global_position.y) < 5.0


func _ready() -> void:
	vivas.append(self)
	var r: float = RADIO[clase]
	_humo.amount = 34 if Ajustes.graficos >= 1 else 24
	_humo.lifetime = 7.0
	_humo.explosiveness = 0.3
	_humo.local_coords = false
	_humo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_humo.emission_sphere_radius = r * 0.45
	_humo.direction = Vector3.UP
	_humo.spread = 80.0
	_humo.gravity = juego.clima.viento() * 0.05 + Vector3(0, 0.05, 0)
	_humo.initial_velocity_min = 0.3
	_humo.initial_velocity_max = 1.1
	_humo.damping_min = 0.15
	_humo.damping_max = 0.3
	_humo.scale_amount_min = r * 0.75
	_humo.scale_amount_max = r * 1.15
	var crece := Curve.new()
	crece.add_point(Vector2(0, 0.25))
	crece.add_point(Vector2(0.35, 0.85))
	crece.add_point(Vector2(1, 1.0))
	_humo.scale_amount_curve = crece
	_humo.angle_max = 360.0
	_humo.mesh = _copo()
	var color: Color = TINTE[clase]
	color = Color(color * juego.clima.luz(), color.a) if juego.de_noche() else color
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.0))
	g.add_point(0.12, color)
	g.add_point(0.70, Color(color, color.a * 0.8))
	g.set_color(g.get_point_count() - 1, Color(color, 0.0))
	_humo.color_ramp = g
	_humo.position.y = 1.0
	add_child(_humo)


static var _malla: QuadMesh

## Un copo de humo con el borde roto, siempre de cara a la cámara.
static func _copo() -> QuadMesh:
	if _malla != null:
		return _malla
	var ruido := FastNoiseLite.new()
	ruido.seed = 5
	ruido.frequency = 0.045
	ruido.fractal_octaves = 4
	var im := Image.create_empty(64, 64, false, Image.FORMAT_LA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			var v := ruido.get_noise_2d(x, y) * 0.5 + 0.5
			im.set_pixel(x, y, Color(0.80 + 0.35 * (v - 0.35), 0, 0, clampf((1.0 - d) * 1.9 * (0.35 + v), 0.0, 1.0) * smoothstep(1.0, 0.72, d)))
	im.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = ImageTexture.create_from_image(im)
	_malla = QuadMesh.new()
	_malla.material = m
	return _malla


func _exit_tree() -> void:
	vivas.erase(self)


func _physics_process(delta: float) -> void:
	tiempo += delta
	var dura: float = DURA[clase]
	if tiempo > dura - 6.0:
		_humo.emitting = false
	if tiempo > dura:
		queue_free()
		return
	if clase != &"gas":
		return
	_turno -= delta
	if _turno > 0.0:
		return
	_turno = 0.5
	for g in juego.patrullas.guardias:
		if g.en_pie and contiene(g.global_position):
			g.ahogar(global_position)
	if juego.jugador.a_bordo == null and contiene(juego.jugador.global_position):
		juego.respirar_gas()
