class_name Batalla
extends Node3D
## La guerra de al lado: trazadoras que cruzan el cielo, resplandores en el horizonte y el rumor del combate. No hay nadie ahí.

const CUANTAS := 14
var juego: Principal
var _trazas: Array[Dictionary] = []
var _malla := MultiMeshInstance3D.new()
var _luz := MeshInstance3D.new()
var _voz: AudioStreamPlayer
var _rafaga := 2.0
var _quedan := 0
var _de := Vector3.ZERO
var _va := Vector3.ZERO
var _reloj := 0.0
var _brillo := 0.0
var _prox := 4.0
var _fuerte := 1.0

func _ready() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = BoxMesh.new()
	(multi.mesh as BoxMesh).size = Vector3(0.35, 0.35, 13.0)
	multi.instance_count = CUANTAS
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.62, 0.28)
	m.disable_fog = true
	_malla.multimesh = multi
	_malla.material_override = m
	_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malla.custom_aabb = AABB(Vector3(-3000, -500, -3000), Vector3(6000, 2500, 6000))
	add_child(_malla)
	for i in CUANTAS:
		_trazas.append({"vive": 0.0, "p": Vector3.ZERO, "v": Vector3.ZERO})
		multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var q := QuadMesh.new()
	q.size = Vector2(520, 190)
	_luz.mesh = q
	var b := StandardMaterial3D.new()
	b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	b.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	b.disable_fog = true
	b.albedo_texture = Helicoptero._nube()
	b.albedo_color = Color(1.0, 0.55, 0.22, 0.0)
	_luz.material_override = b
	_luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_luz)
	var s := (load("res://sonidos/combate_lejos.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	_voz = AudioStreamPlayer.new()
	_voz.stream = s
	_voz.bus = &"Ambiente"
	_voz.volume_db = -60.0
	add_child(_voz)
	_voz.play()

func calmar() -> void:
	_fuerte = 0.0


func empezar() -> void:
	_fuerte = 1.0

func avanzar(delta: float) -> void:
	_voz.volume_db = move_toward(_voz.volume_db, -60.0 if _fuerte <= 0.0 else -19.0, delta * 12.0)
	_rafaga -= delta
	if _rafaga <= 0.0 and _fuerte > 0.0:
		_rafaga = randf_range(1.6, 5.5)
		_quedan = randi_range(3, 7)
		var a := randf() * TAU
		var c := juego.jugador.global_position
		_de = c + Vector3(cos(a), 0, sin(a)) * randf_range(520.0, 820.0)
		_de.y = juego.mundo.altura(_de.x, _de.z) + 3.0
		_va = Vector3(randf_range(-1, 1), randf_range(0.10, 0.42), randf_range(-1, 1)).normalized() * 260.0
	_reloj -= delta
	if _quedan > 0 and _reloj <= 0.0:
		_reloj = 0.11
		_quedan -= 1
		for t in _trazas:
			if t.vive <= 0.0:
				t.vive = 2.6
				t.p = _de
				t.v = _va + Vector3(randf_range(-6, 6), randf_range(-5, 5), randf_range(-6, 6))
				break
	for i in CUANTAS:
		var t := _trazas[i]
		if t.vive <= 0.0:
			continue
		t.vive -= delta
		t.v += Vector3(0, -9.0, 0) * delta
		t.p += (t.v as Vector3) * delta
		_malla.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO) if t.vive <= 0.0 else Transform3D(Basis.looking_at((t.v as Vector3).normalized()), t.p))
	_prox -= delta
	if _prox <= 0.0 and _fuerte > 0.0:
		_prox = randf_range(5.0, 14.0)
		_brillo = randf_range(0.5, 1.0)
		var a := randf() * TAU
		_luz.global_position = juego.jugador.global_position + Vector3(cos(a), 0, sin(a)) * 1500.0 + Vector3(0, 60, 0)
	_brillo = move_toward(_brillo, 0.0, delta * 1.5)
	_luz.visible = _brillo > 0.01
	(_luz.material_override as StandardMaterial3D).albedo_color.a = _brillo * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.05))
