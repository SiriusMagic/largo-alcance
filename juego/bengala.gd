class_name Bengala
extends Node3D
## La lanzan de noche cuando oyen un tiro y no saben de dónde salió: alumbra el sitio y quema las gafas.

const DURA := 26.0
const DE_ELLOS := 15.0           ## las que lanzan los enemigos duran menos
const RADIO := 130.0             ## metros dentro de los que te ven más
var dura := DURA
var _tiempo := 0.0
var _luz := OmniLight3D.new()
var _alto := 0.0
var suelo := 0.0


func _ready() -> void:
	suelo = position.y
	_luz.light_color = Color(1.0, 0.90, 0.72)
	_luz.omni_range = 230.0
	_luz.omni_attenuation = 0.7
	add_child(_luz)
	var foco := MeshInstance3D.new()
	foco.mesh = Molde.bola(0.55, 0.55, 0.55)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.96, 0.86)
	m.disable_fog = true
	foco.material_override = m
	add_child(foco)


func alumbra(p: Vector3) -> bool:
	return _tiempo > 2.0 and _tiempo < dura and Vector2(p.x - position.x, p.z - position.z).length() < RADIO


## Cuánto alumbra ahora, de 0 a 1.
func fuerza() -> float:
	return smoothstep(1.2, 2.4, _tiempo) * (1.0 - smoothstep(dura - 4.0, dura, _tiempo))


func _process(delta: float) -> void:
	_tiempo += delta
	# Sube en dos segundos y cae despacio con su paracaídas
	_alto = 105.0 * smoothstep(0.0, 2.2, _tiempo) - 3.1 * maxf(0.0, _tiempo - 2.2)
	position.y = suelo + maxf(2.0, _alto)
	_luz.light_energy = 11.0 * fuerza() * (0.92 + 0.08 * sin(_tiempo * 31.0))
	if _tiempo > dura:
		queue_free()
