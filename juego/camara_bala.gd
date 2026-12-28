class_name CamaraBala
extends Camera3D
## Sigue a la bala desde que sale hasta que llega. Solo mira: no cambia ni el tiro ni el resultado.

signal termino

const QUEDA := 1.9              ## segundos que se queda viendo el impacto

var bala: Bala
var _llegada := 0.0             ## segundos de vuelo hasta el choque previsto
var _queda := 0.0
var _mira := Vector3.ZERO
var _corrido := 0.0


func _ready() -> void:
	top_level = true
	near = 0.05
	far = 6000.0
	fov = 58.0


func seguir(cual: Bala, llegada: float) -> void:
	bala = cual
	_llegada = llegada
	bala.de_cerca()
	bala.choco.connect(func(_b: Bala, punto: Vector3, normal: Vector3, _c: Object) -> void: _llego(punto, normal))
	bala.se_perdio.connect(func(_b: Bala) -> void: _llego(global_position - global_basis.z * 30.0, Vector3.UP))
	_colocar()
	make_current()


func _colocar() -> void:
	var hacia := bala.velocidad.normalized()
	var derecha := hacia.cross(Vector3.UP).normalized()
	_corrido += 0.004
	var lugar := bala.global_position - hacia * 0.95 + derecha * (0.95 * cos(_corrido)) + Vector3.UP * 0.26
	_mira = bala.global_position + hacia * 1.9
	look_at_from_position(lugar, _mira)


func _physics_process(delta: float) -> void:
	if is_instance_valid(bala) and _queda <= 0.0:
		# Lento al salir y al llegar, y a velocidad real en el medio
		var falta := _llegada - bala.tiempo
		var salida := smoothstep(0.0, 0.10, bala.tiempo)
		bala.ritmo = maxf(0.05, minf(lerpf(0.10, 1.0, salida), lerpf(0.09, 1.0, smoothstep(0.03, 0.22, falta))))
		_colocar()
	elif _queda > 0.0:
		_queda -= delta
		if _queda <= 0.0:
			terminar()


## Se queda un poco antes del choque, de lado, para ver caer la placa.
func _llego(punto: Vector3, normal: Vector3) -> void:
	_queda = QUEDA
	var atras := Vector3(global_position.x - punto.x, 0, global_position.z - punto.z).normalized()
	if atras == Vector3.ZERO:
		atras = normal
	var lugar := punto + atras * 5.5 + atras.cross(Vector3.UP) * 2.2 + Vector3.UP * 0.9
	var ver := PhysicsRayQueryParameters3D.create(punto + atras * 0.6 + Vector3.UP * 0.5, lugar, 1)
	var pared := get_world_3d().direct_space_state.intersect_ray(ver)
	if not pared.is_empty():
		lugar = (pared.position as Vector3).lerp(punto, 0.15) + Vector3.UP * 0.4
	var t := create_tween()
	t.tween_property(self, "global_transform", Transform3D(Basis(), lugar).looking_at(punto), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func terminar() -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(bala):
		bala.ritmo = 1.0
		bala.de_lejos()
	termino.emit()
	queue_free()
