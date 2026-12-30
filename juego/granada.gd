class_name Granada
extends Node3D
## Vuela, rebota en lo que toque y hace lo suyo: estallar, humo, gas, aturdir o cegar.

## id -> [segundos hasta que actúa, nombre corto, lo que hace, color del cuerpo, color de la franja]
const CUALES := {
	&"granada": [4.0, "EXPLOSIVA", "4 segundos", Color("4a5236"), Color("d8b23c")],
	&"granada_humo": [1.6, "HUMO", "no te ven a través", Color("7d8488"), Color("eef0ee")],
	&"granada_gas": [1.6, "GAS", "los saca de ahí", Color("6d6a35"), Color("d6d24a")],
	&"granada_conmocion": [2.2, "CONMOCIÓN", "aturde y frena", Color("3a4550"), Color("5fc9e8")],
	&"granada_cegadora": [1.8, "CEGADORA", "no ven ni apuntan", Color("2c2e31"), Color("ffffff")]}
const ATURDE := 9.0                ## metros de la conmoción
const CIEGA := 16.0                ## metros de la cegadora, si la tienen a la vista

var juego: Principal
var clase := &"granada"
var velocidad := Vector3.ZERO
var falta := 4.0
var _giro := Vector3(7, 3, 5)


func _ready() -> void:
	falta = CUALES[clase][0]
	var m := Molde.new()
	modelo(m, 1.0, clase)
	m.en(self)


## La misma forma, para la mano, el suelo y las fotos de la tienda. `t` = 1: tamaño de verdad.
static func modelo(m: Molde, t: float, cual := &"granada") -> void:
	var verde := Colores.liso(CUALES[cual][3], 0.7)
	if cual != &"granada":
		# Un bote recto con su franja de color
		m.poner(Molde.tubo([[-0.050 * t, 0.022 * t, 0.022 * t], [-0.047 * t, 0.026 * t, 0.026 * t], [0.040 * t, 0.026 * t, 0.026 * t], [0.044 * t, 0.018 * t, 0.018 * t]], 2.0, 20), verde)
		m.poner(Molde.tubo([[0.012 * t, 0.0268 * t, 0.0268 * t], [0.024 * t, 0.0268 * t, 0.0268 * t]], 2.0, 20), Colores.liso(CUALES[cual][4], 0.55))
		if cual in [&"granada_conmocion", &"granada_cegadora"]:
			for k in 6:
				var g := TAU * k / 6.0
				for y: float in [-0.030, -0.012]:
					m.poner(Molde.bola(0.0052 * t, 0.0052 * t, 0.0052 * t), Colores.liso(Color("101112"), 0.9), Transform3D(Basis(), Vector3(cos(g) * 0.0235, y, sin(g) * 0.0235) * t))
	else:
		m.poner(Molde.tubo([[-0.038 * t, 0.012 * t, 0.012 * t], [-0.030 * t, 0.026 * t, 0.026 * t], [0.0, 0.032 * t, 0.032 * t], [0.026 * t, 0.026 * t, 0.026 * t], [0.036 * t, 0.013 * t, 0.013 * t]], 2.0, 20), verde)
	m.poner(Molde.tubo([[(0.034 if cual == &"granada" else 0.042) * t, 0.011 * t, 0.011 * t], [0.052 * t, 0.012 * t, 0.012 * t]], 2.0, 14), Colores.metal())
	if cual == &"granada":
		m.poner(Molde.tubo([[0.004 * t, 0.0328 * t, 0.0328 * t], [0.010 * t, 0.0322 * t, 0.0322 * t]], 2.0, 20), Colores.liso(CUALES[cual][4], 0.6))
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
		_actuar()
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


func _actuar() -> void:
	var p := global_position + Vector3(0, 0.25, 0)
	match clase:
		&"granada":
			juego.estallar(p, 6.0, false)
		&"granada_humo", &"granada_gas":
			var n := Nube.new()
			n.juego = juego
			n.clase = &"humo" if clase == &"granada_humo" else &"gas"
			juego.add_child(n)
			n.global_position = global_position
			juego.sonar(&"bengala", -10.0 - p.distance_to(juego.jugador.global_position) * 0.12, 0.55)
		_:
			juego.aturdir(p, clase == &"granada_cegadora")
