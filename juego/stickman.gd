class_name Stickman
extends Node3D
## Personaje de palitos: negro, limpio y animado por código, sin modelos ni texturas.

const GROSOR := 0.055

var _fase := 0.0
var _marcha := 0.0
var _cuerpo := Node3D.new()
var _brazos := Node3D.new()
var _cuello := Node3D.new()
var _agachado := 0.0      ## 0 a 1, para pasar suave de una postura a otra
var _acostado := 0.0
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
	cabeza.position.y = 0.12
	cabeza.material_override = Colores.mate(Colores.TINTA)
	_cuello.position.y = 0.68
	_cuerpo.add_child(_cuello)
	_cuello.add_child(cabeza)
	_cuerpo.add_child(_palo(Vector3.ZERO, Vector3(0, 0.68, 0)))
	# Brazos sosteniendo el rifle. Giran aparte del torso, para que el cañón siga horizontal
	_brazos.position.y = 0.56
	_cuerpo.add_child(_brazos)
	for tramo: Array in [
		[Vector3.ZERO, Vector3(0.22, -0.22, -0.10), GROSOR],
		[Vector3(0.22, -0.22, -0.10), Vector3(0.10, -0.16, -0.30), GROSOR],
		[Vector3.ZERO, Vector3(-0.20, -0.20, -0.20), GROSOR],
		[Vector3(-0.20, -0.20, -0.20), Vector3(0.06, -0.12, -0.58), GROSOR],
		[Vector3(0.13, -0.14, 0.02), Vector3(0.07, -0.10, -0.45), 0.05],
		[Vector3(0.07, -0.10, -0.45), Vector3(0.0, -0.06, -1.05), 0.022],
		[Vector3(0.12, -0.02, -0.10), Vector3(0.08, 0.005, -0.40), 0.035],
	]:
		_brazos.add_child(_palo(tramo[0], tramo[1], tramo[2]))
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


## `postura`: 0 de pie, 1 agachado, 2 acostado.
func animar(rapidez: float, delta: float, postura := 0) -> void:
	_fase += rapidez * delta * (1.45 if postura == 0 else 2.4)
	var suave := 1.0 - exp(-10.0 * delta)
	_marcha = lerpf(_marcha, clampf(rapidez / 6.0, 0.0, 1.35), suave)
	_agachado = lerpf(_agachado, 1.0 if postura == 1 else 0.0, suave)
	_acostado = lerpf(_acostado, 1.0 if postura == 2 else 0.0, suave)
	var de_pie := maxf(0.0, 1.0 - _agachado - _acostado)
	var quieto := 1.0 - minf(_marcha * 2.5, 1.0)
	for i in 2:
		var giro := sin(_fase + PI * i)
		var doblar := maxf(0.0, cos(_fase + PI * i))
		var muslo := (giro * 0.62 * _marcha + (0.14 if i == 0 else -0.14) * (1.0 - minf(_marcha, 1.0))) * de_pie
		var rodilla := -doblar * 1.15 * _marcha * de_pie
		# Agachado: una rodilla al suelo si está quieto, pasos cortos si avanza
		muslo += _agachado * lerpf(0.75 + giro * 0.5, 1.38 if i == 0 else -0.02, quieto)
		rodilla += _agachado * lerpf(-1.35 - doblar * 0.4, -1.38 if i == 0 else -1.5, quieto)
		muslo += _acostado * ((0.10 if i == 0 else -0.02) + giro * 0.5 * minf(_marcha * 4.0, 1.0))
		_muslos[i].rotation.x = muslo
		_muslos[i].rotation.z = _acostado * (0.16 if i == 0 else -0.16)
		_rodillas[i].rotation.x = rodilla
	_cuerpo.position.y = (0.88 - 0.03 * _marcha + absf(cos(_fase)) * 0.05 * _marcha) * de_pie + 0.52 * _agachado + 0.13 * _acostado
	var inclinar := 0.16 * _marcha * de_pie + 0.12 * _agachado + 1.32 * _acostado
	_cuerpo.rotation.x = -inclinar
	_brazos.rotation.x = inclinar * (1.0 - 0.2 * de_pie) + 0.20 * _acostado
	_cuello.rotation.x = 1.0 * _acostado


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
