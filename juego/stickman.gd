class_name Stickman
extends Node3D
## Personaje de palitos: negro, limpio y animado por código, sin modelos ni texturas.

const GROSOR := 0.055

var _fase := 0.0
var _marcha := 0.0
var _cuerpo := Node3D.new()
var _muslos: Array[Node3D] = []
var _rodillas: Array[Node3D] = []


func _ready() -> void:
	add_child(_cuerpo)
	_cuerpo.position.y = 0.88
	var cabeza := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.15
	esfera.height = 0.30
	esfera.radial_segments = 16
	esfera.rings = 8
	cabeza.mesh = esfera
	cabeza.position.y = 0.80
	cabeza.material_override = Colores.mate(Colores.TINTA)
	_cuerpo.add_child(cabeza)
	_cuerpo.add_child(_palo(Vector3.ZERO, Vector3(0, 0.68, 0)))
	# Brazos sosteniendo el rifle
	var hombro := Vector3(0, 0.56, 0)
	_cuerpo.add_child(_palo(hombro, Vector3(0.22, 0.34, -0.10)))
	_cuerpo.add_child(_palo(Vector3(0.22, 0.34, -0.10), Vector3(0.10, 0.40, -0.30)))
	_cuerpo.add_child(_palo(hombro, Vector3(-0.20, 0.36, -0.20)))
	_cuerpo.add_child(_palo(Vector3(-0.20, 0.36, -0.20), Vector3(0.06, 0.44, -0.58)))
	_cuerpo.add_child(_palo(Vector3(0.13, 0.42, 0.02), Vector3(0.07, 0.46, -0.45), 0.05))
	_cuerpo.add_child(_palo(Vector3(0.07, 0.46, -0.45), Vector3(0.0, 0.50, -1.05), 0.022))
	_cuerpo.add_child(_palo(Vector3(0.12, 0.54, -0.10), Vector3(0.08, 0.565, -0.40), 0.035))
	for lado: float in [-1.0, 1.0]:
		var muslo := Node3D.new()
		muslo.position.x = 0.03 * lado
		_cuerpo.add_child(muslo)
		muslo.add_child(_palo(Vector3.ZERO, Vector3(0, -0.44, 0)))
		var rodilla := Node3D.new()
		rodilla.position.y = -0.44
		muslo.add_child(rodilla)
		rodilla.add_child(_palo(Vector3.ZERO, Vector3(0, -0.42, 0)))
		_muslos.append(muslo)
		_rodillas.append(rodilla)
	animar(0.0, 0.0)


func animar(rapidez: float, delta: float) -> void:
	_fase += rapidez * delta * 1.45
	_marcha = lerpf(_marcha, clampf(rapidez / 6.0, 0.0, 1.35), 1.0 - exp(-10.0 * delta))
	for i in 2:
		var giro := sin(_fase + PI * i)
		_muslos[i].rotation.x = giro * 0.62 * _marcha + (0.14 if i == 0 else -0.14) * (1.0 - minf(_marcha, 1.0))
		_rodillas[i].rotation.x = -maxf(0.0, cos(_fase + PI * i)) * 1.15 * _marcha
	_cuerpo.position.y = 0.88 - 0.03 * _marcha + absf(cos(_fase)) * 0.05 * _marcha
	_cuerpo.rotation.x = -0.16 * _marcha


func _palo(a: Vector3, b: Vector3, radio := GROSOR) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	var malla := CapsuleMesh.new()
	malla.radius = radio
	malla.height = a.distance_to(b) + radio * 2.0
	malla.radial_segments = 8
	malla.rings = 2
	nodo.mesh = malla
	nodo.material_override = Colores.mate(Colores.TINTA)
	nodo.position = (a + b) * 0.5
	nodo.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return nodo
