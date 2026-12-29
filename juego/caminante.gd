class_name Caminante
extends Node3D
## Alguien que anda por el valle: sigue la cuesta y rodea rocas, troncos, casas y muros.

var mundo: Mundo
var moviendose := false
var _rodeo := 0.0
var _lado := 1.0
var _paso := 0.0
var _azar := RandomNumberGenerator.new()


## Cada uno mueve su figura a su manera.
func _mostrar(_rapidez: float, _delta: float) -> void:
	pass


func _rumbo(p: Vector3) -> float:
	return atan2(global_position.x - p.x, global_position.z - p.z)


func _quieto(delta: float, rumbo: float) -> void:
	rotation.y = lerp_angle(rotation.y, rumbo, 1.0 - exp(-6.0 * delta))
	_mostrar(0.0, delta)


## Camina hacia el punto y rodea lo que encuentre. Verdadero al llegar a `cerca` metros.
func _ir(p: Vector3, rapidez: float, delta: float, cerca := 1.5) -> bool:
	var falta := Vector2(p.x - position.x, p.z - position.z)
	if falta.length() < cerca:
		_mostrar(0.0, delta)
		return true
	_paso -= delta
	if _paso <= 0.0:
		_paso = 0.25
		var hacia := Vector3(falta.x, 0, falta.y).normalized()
		if _rodeo <= 0.0 and not _libre(hacia, minf(4.0, falta.length())):
			_rodeo = _azar.randf_range(1.4, 2.6)
			_elegir_lado(hacia)
	_rodeo = maxf(0.0, _rodeo - delta)
	var rumbo := _rumbo(p) + (_lado * 1.25 if _rodeo > 0.0 else 0.0)
	rotation.y = lerp_angle(rotation.y, rumbo, 1.0 - exp(-7.0 * delta))
	var frente := -global_basis.z
	# Si aun así hay un muro pegado, gira más en vez de atravesarlo
	if not _libre(frente, 0.9):
		if _rodeo <= 0.0:
			_elegir_lado(frente)
		rotation.y += _lado * 3.0 * delta
		_rodeo = maxf(_rodeo, 0.8)
		_mostrar(0.4, delta)
		return false
	position.x += frente.x * rapidez * delta
	position.z += frente.z * rapidez * delta
	position.y = mundo.altura(position.x, position.z)
	_mostrar(rapidez, delta)
	return false


## Nada sólido en esa dirección, a la altura del pecho y siguiendo la cuesta: una ladera no es un muro.
func _libre(hacia: Vector3, lejos: float) -> bool:
	var desde := global_position + Vector3(0, 0.95, 0)
	var hasta := global_position + hacia * lejos
	hasta.y = maxf(mundo.altura(hasta.x, hasta.z), global_position.y - lejos) + 1.05
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, hasta, 1)).is_empty()


## Por qué lado rodear: el que esté despejado. Si los dos lo están, el de siempre.
func _elegir_lado(hacia: Vector3) -> void:
	if not _libre(hacia.rotated(Vector3.UP, _lado * 1.25), 3.0) and _libre(hacia.rotated(Vector3.UP, -_lado * 1.25), 3.0):
		_lado = -_lado
