class_name Caminante
extends Node3D
## Alguien que anda por el valle: sigue la cuesta y rodea rocas, troncos, casas y muros.

var mundo: Mundo
var moviendose := false
var _rodeo := 0.0
var _lado := 1.0
var _paso := 0.0
var _azar := RandomNumberGenerator.new()
var _camino := PackedVector3Array()      ## en el hospital, los puntos que le faltan
var _a_donde := Vector3.INF              ## y para qué destino se pidió
var _pedido := 0.0


## Cada uno mueve su figura a su manera.
func _mostrar(_rapidez: float, _delta: float) -> void:
	pass


func _rumbo(p: Vector3) -> float:
	return atan2(global_position.x - p.x, global_position.z - p.z)


func _quieto(delta: float, rumbo: float) -> void:
	rotation.y = lerp_angle(rotation.y, rumbo, 1.0 - exp(-6.0 * delta))
	_mostrar(0.0, delta)


## El alto de lo que pisa ahí: el terreno, o el piso del hospital en el que anda.
func _suelo(x: float, z: float) -> float:
	var piso := _piso(x, z)
	# Una sola fila de sacos se pisa; lo más alto se rodea
	return piso if mundo.sacos == null or mundo.sacos.vacio() else maxf(piso, mundo.sacos.alto_en(x, z, piso))


func _piso(x: float, z: float) -> float:
	if mundo.hospital != null and mundo.hospital.en_zona(Vector3(x, 0, z)):
		return mundo.hospital.suelo(x, z, position.y)
	var piso := mundo.piso_de_ruina(x, z, position.y) if mundo.tablas.is_empty() else mundo.piso_de_tablas(x, z, position.y)
	# En lo hondo no camina por el fondo: el agua le llega al pecho
	return piso if piso != INF else maxf(mundo.altura(x, z), mundo.nivel_del_agua(x, z) - 1.25)


## Camina hacia el punto y rodea lo que encuentre. Verdadero al llegar a `cerca` metros.
func _ir(p: Vector3, rapidez: float, delta: float, cerca := 1.5) -> bool:
	if mundo.sacos != null and not mundo.sacos.vacio():
		p = mundo.sacos.afuera(p)
	if mundo.hospital != null and mundo.hospital.pasos != null and mundo.hospital.en_zona(position):
		var de_paso := _por_la_malla(p, rapidez, delta, cerca)
		if de_paso != 2:
			return de_paso == 1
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
	position.y = _suelo(position.x, position.z)
	_mostrar(rapidez, delta)
	return false


## Dentro del hospital y su patio: pide el camino y va de punto en punto. 0 sigue, 1 llegó, 2 que siga por su cuenta (ya sale de la zona).
func _por_la_malla(p: Vector3, rapidez: float, delta: float, cerca: float) -> int:
	var h := mundo.hospital
	var sale := not h.en_zona(p)
	if not sale and Vector2(p.x - position.x, p.z - position.z).length() < cerca and absf(p.y - position.y) < 2.0:
		_camino.clear()
		_mostrar(0.0, delta)
		return 1
	_pedido -= delta
	if _a_donde == Vector3.INF or ((_camino.is_empty() or _a_donde.distance_to(p) > 1.2) and _pedido <= 0.0):
		_a_donde = p
		_pedido = 0.8 + _azar.randf() * 0.4
		_camino = h.pasos.camino(position, p)
	if _camino.is_empty():
		_mostrar(0.0, delta)
		return 2 if sale else 1             # está en lo más cerca que se puede
	var va := _camino[0]
	var falta := Vector2(va.x - position.x, va.z - position.z)
	if mundo.sacos != null and mundo.sacos.corta(position, position + Vector3(falta.x, 0, falta.y).limit_length(1.2)):
		_camino.clear()                      # unos sacos en medio: los rodea tanteando y luego pide otro camino
		_a_donde = Vector3.INF
		return 2
	var paso := rapidez * delta
	if falta.length() <= maxf(paso, 0.12):
		position.x = va.x
		position.z = va.z
		_camino.remove_at(0)
	else:
		falta = falta.normalized()
		rotation.y = lerp_angle(rotation.y, atan2(-falta.x, -falta.y), 1.0 - exp(-10.0 * delta))
		position.x += falta.x * paso
		position.z += falta.y * paso
	position.y = h.suelo(position.x, position.z, position.y)
	_mostrar(rapidez, delta)
	return 0


## Nada sólido en esa dirección, a la altura del pecho y siguiendo la cuesta: una ladera no es un muro.
func _libre(hacia: Vector3, lejos: float) -> bool:
	var desde := global_position + Vector3(0, 0.95, 0)
	var hasta := global_position + hacia * lejos
	hasta.y = maxf(_suelo(hasta.x, hasta.z), global_position.y - lejos) + 1.05
	if mundo.sacos != null and mundo.sacos.corta(global_position, hasta):
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, hasta, 1)).is_empty()


## Por qué lado rodear: el que esté despejado. Si los dos lo están, el de siempre.
func _elegir_lado(hacia: Vector3) -> void:
	if not _libre(hacia.rotated(Vector3.UP, _lado * 1.25), 3.0) and _libre(hacia.rotated(Vector3.UP, -_lado * 1.25), 3.0):
		_lado = -_lado
