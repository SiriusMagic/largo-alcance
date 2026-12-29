class_name Granada
extends Node3D
## Vuela, rebota en lo que toque y estalla a los cuatro segundos.

const MECHA := 4.0

var juego: Principal
var velocidad := Vector3.ZERO
var falta := MECHA
var _giro := Vector3(7, 3, 5)


func _ready() -> void:
	var m := Molde.new()
	modelo(m, 1.0)
	m.en(self)


## La misma forma, para la mano, el suelo y las fotos de la tienda. `t` = 1: tamaño de verdad.
static func modelo(m: Molde, t: float) -> void:
	var verde := Colores.liso(Color("4a5236"), 0.7)
	m.poner(Molde.tubo([[-0.038 * t, 0.012 * t, 0.012 * t], [-0.030 * t, 0.026 * t, 0.026 * t], [0.0, 0.032 * t, 0.032 * t], [0.026 * t, 0.026 * t, 0.026 * t], [0.036 * t, 0.013 * t, 0.013 * t]], 2.0, 20), verde)
	m.poner(Molde.tubo([[0.034 * t, 0.011 * t, 0.011 * t], [0.052 * t, 0.012 * t, 0.012 * t]], 2.0, 14), Colores.metal())
	m.poner(Molde.tubo([[0.004 * t, 0.0328 * t, 0.0328 * t], [0.010 * t, 0.0322 * t, 0.0322 * t]], 2.0, 20), Colores.liso(Color("d8b23c"), 0.6))
	for tramo: Array in [[Vector3(0.004, 0.052, 0), Vector3(0.026, 0.044, 0)], [Vector3(0.026, 0.044, 0), Vector3(0.037, -0.006, 0)]]:
		var b := Molde.barra((tramo[0] as Vector3) * t, (tramo[1] as Vector3) * t, 0.004 * t, 0.004 * t, 6)
		m.poner(b[0], Colores.metal(), b[1])
	for k in 10:
		var a := TAU * k / 10.0
		var c := TAU * (k + 1) / 10.0
		var p := Vector3(-0.022, 0.048, 0)
		var b := Molde.barra((p + Vector3(cos(a), sin(a), 0) * 0.011) * t, (p + Vector3(cos(c), sin(c), 0) * 0.011) * t, 0.0016 * t, 0.0016 * t, 5)
		m.poner(b[0], Colores.laton(), b[1])


func _physics_process(delta: float) -> void:
	falta -= delta
	if falta <= 0.0:
		juego.estallar(global_position + Vector3(0, 0.25, 0), 6.0, false)
		queue_free()
		return
	velocidad.y -= 9.8 * delta
	var va := velocidad * delta
	if va.length() > 0.0005:
		var choca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + va + va.normalized() * 0.04, 1))
		if choca.is_empty():
			global_position += va
		else:
			var n: Vector3 = choca.normal
			global_position = choca.position + n * 0.045
			if velocidad.length() > 2.0:
				juego.sonar(&"polvo", -20.0 - global_position.distance_to(juego.jugador.global_position) * 0.4, 1.5)
			# Rebota poco y rueda hasta parar
			velocidad = velocidad.bounce(n) * 0.36
			if velocidad.length() < 0.5:
				velocidad = Vector3.ZERO
	rotation += _giro * delta * minf(1.0, velocidad.length() * 0.3)
