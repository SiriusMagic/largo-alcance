class_name Guardia
extends Node3D
## Un guardia que patrulla. Oye tus pasos y tus tiros, te ve según tu postura y la distancia, avisa a los suyos,
## te busca donde te oyó por última vez y dispara si te tiene a la vista.

enum Estado { PATRULLA, SOSPECHA, ALERTA, BUSCA, CAIDO }

signal vio(guardia: Guardia)            ## pasó a alerta
signal tiro(guardia: Guardia, dano: float)   ## disparó; daño 0 si falló
signal cayo(guardia: Guardia)

const CAPA := 4                          ## capa de física: el láser y la bala la ven; caminar no
const VISTA: Array[float] = [260.0, 150.0, 65.0]     ## metros a los que te ve de pie, agachado y acostado
const ALCANCE := 240.0                   ## del fusil
const OJOS := 1.55

var en_pie := true
var marcado := false                     ## lo marcó el telémetro
var estado := Estado.PATRULLA
var sospecha := 0.0                      ## 0 a 100
var ultimo := Vector3.ZERO               ## dónde cree que estás
var ruta := PackedVector2Array()
var mundo: Mundo
var jugador: Jugador
var companeros: Array[Guardia] = []
var te_ve := false
var moviendose := false
var resiste := 1.0
var placa := false                       ## lleva placa: aguanta una bala común

var es_jefe := false
var _figura := FiguraGuardia.new()
var _cuerpo := StaticBody3D.new()
var _capsula := CapsuleShape3D.new()
var _forma := CollisionShape3D.new()
var _tramo := 0
var _acude := false                      ## corre hacia el helicóptero
var _espera := 0.0
var _reloj := 0.0                        ## cuánto lleva en este estado
var _sin_verte := 0.0
var _mirar := 0.0                        ## turno de la vista: no todos los cuadros
var _gatillo := 0.0
var _rodeo := 0.0
var _lado := 1.0
var _postura := 0
var _paso := 0.0
var _azar := RandomNumberGenerator.new()


func preparar(camino: PackedVector2Array, semilla: int) -> void:
	ruta = camino
	_azar.seed = semilla
	_mirar = _azar.randf() * 0.2
	_lado = 1.0 if semilla % 2 == 0 else -1.0
	position = Vector3(ruta[0].x, 0, ruta[0].y)


func _ready() -> void:
	_figura.con_placa = placa
	_figura.es_jefe = es_jefe
	add_child(_figura)
	_capsula.radius = 0.30
	_capsula.height = 1.80
	_forma.shape = _capsula
	_forma.position.y = 0.90
	_cuerpo.collision_layer = CAPA
	_cuerpo.collision_mask = 0
	_cuerpo.set_meta(&"guardia", self)
	_cuerpo.add_child(_forma)
	add_child(_cuerpo)
	position.y = mundo.altura(position.x, position.z)


func centro() -> Vector3:
	return global_position + Vector3(0, 1.1 if _postura == 0 else 0.7, 0)


func ojos() -> Vector3:
	return global_position + Vector3(0, OJOS if _postura == 0 else 1.0, 0)


## `oido` son los metros a los que se oyen tus pasos, y `tapa` cuánto tapa la lluvia la vista (0 a 1).
func avanzar(delta: float, oido: float, tapa: float) -> void:
	if not en_pie:
		return
	_reloj += delta
	_mirar -= delta
	if _mirar <= 0.0:
		_sentir(0.2, oido, tapa)
		_mirar = 0.2
	match estado:
		Estado.PATRULLA:
			_patrullar(delta)
		Estado.SOSPECHA:
			_investigar(delta)
		Estado.ALERTA:
			_combatir(delta)
		Estado.BUSCA:
			_buscar(delta)


# --- Oír y ver ---------------------------------------------------------------

func _sentir(paso: float, oido: float, tapa: float) -> void:
	var d := global_position.distance_to(jugador.global_position)
	var antes := sospecha
	te_ve = _lo_ve(d, tapa)
	if te_ve:
		var limite := _limite(tapa)
		sospecha += paso * (8.0 + 115.0 * pow(1.0 - d / limite, 1.3))
		ultimo = jugador.global_position
		_sin_verte = 0.0
	else:
		_sin_verte += paso
	if d < oido:
		# Cuanto más lejos, peor calcula de dónde vino
		sospecha += paso * lerpf(90.0, 25.0, d / oido)
		if not te_ve:
			ultimo = _cerca_de(jugador.global_position, d * 0.15)
	if sospecha <= antes and estado == Estado.PATRULLA:
		sospecha -= paso * 9.0
	sospecha = clampf(sospecha, 0.0, 100.0)
	if sospecha >= 100.0 and estado != Estado.ALERTA:
		alertar(ultimo, true)
	elif sospecha > 35.0 and estado == Estado.PATRULLA:
		_pasar(Estado.SOSPECHA)


func _limite(tapa: float) -> float:
	var limite: float = VISTA[jugador.postura] * (1.0 - 0.25 * tapa) * jugador.se_nota
	if Vector2(jugador.velocity.x, jugador.velocity.z).length() > 6.0:
		limite *= 1.3
	return limite * (1.5 if estado == Estado.ALERTA else 1.0)


func _lo_ve(d: float, tapa: float) -> bool:
	if d > _limite(tapa):
		return false
	var hacia := jugador.global_position - global_position
	var frente := -global_basis.z
	var abierto := 1.9 if estado == Estado.ALERTA else 1.05      # radianes a cada lado
	if d > 4.0 and absf(Vector2(hacia.x, hacia.z).angle_to(Vector2(frente.x, frente.z))) > abierto:
		return false
	return hay_linea(jugador.ojos())


## Nada del valle entre sus ojos y ese punto.
func hay_linea(punto: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojos(), punto, 1)).is_empty()


func _cerca_de(p: Vector3, error: float) -> Vector3:
	return p + Vector3(_azar.randf_range(-error, error), 0, _azar.randf_range(-error, error))


## Un tiro que se oye, o una bala que pega cerca. `error` en metros.
func oir_tiro(origen: Vector3, error: float, cuanto: float) -> void:
	if not en_pie or estado == Estado.ALERTA:
		return
	sospecha = clampf(maxf(sospecha, cuanto), 0.0, 95.0)
	ultimo = _cerca_de(origen, error)
	_pasar(Estado.BUSCA if cuanto > 70.0 else Estado.SOSPECHA)


## Corre hacia un sitio, aunque esté lejos, y al llegar busca.
func acudir(donde: Vector3) -> void:
	if not en_pie or estado == Estado.ALERTA:
		return
	ultimo = _cerca_de(donde, 14.0)
	sospecha = maxf(sospecha, 45.0)
	_pasar(Estado.SOSPECHA)
	_acude = true


func alertar(donde: Vector3, avisar: bool) -> void:
	if not en_pie:
		return
	ultimo = donde
	sospecha = 100.0
	if estado == Estado.ALERTA:
		return
	_pasar(Estado.ALERTA)
	_gatillo = _azar.randf_range(1.3, 2.4)
	_sin_verte = 0.0
	if avisar:
		vio.emit(self)
		for c in companeros:
			if c != self and c.global_position.distance_to(global_position) < 140.0:
				c.alertar(_cerca_de(donde, 8.0), false)


# --- Qué hace en cada estado ---------------------------------------------------

func _pasar(nuevo: Estado) -> void:
	estado = nuevo
	_reloj = 0.0
	_espera = 0.0
	_acude = false


func _patrullar(delta: float) -> void:
	_postura = 0
	if _espera > 0.0:
		_espera -= delta
		# Parado, mira a los lados
		_quieto(delta, rotation.y + sin(_reloj * 0.9) * 0.010)
		return
	var meta := ruta[_tramo]
	if _ir(Vector3(meta.x, 0, meta.y), 1.35, delta):
		_tramo = (_tramo + 1) % ruta.size()
		_espera = _azar.randf_range(2.0, 6.0)


## Primero se queda mirando hacia el ruido; después va a ver.
func _investigar(delta: float) -> void:
	_postura = 0
	if _reloj < 1.6:
		_quieto(delta, _rumbo(ultimo))
	elif _ir(ultimo, 4.4 if _acude else 2.1, delta) or _reloj > (240.0 if _acude else 40.0):
		_pasar(Estado.BUSCA)


func _buscar(delta: float) -> void:
	if _reloj > 32.0:
		sospecha = 20.0
		_postura = 0
		_pasar(Estado.PATRULLA)
		return
	# Los primeros segundos se cubre; luego revisa alrededor del último lugar
	if _reloj < 4.0:
		_postura = 1
		_quieto(delta, _rumbo(ultimo))
		return
	_postura = 0
	if _espera > 0.0:
		_espera -= delta
		_quieto(delta, rotation.y + _lado * 0.8 * delta)
	elif _ir(ultimo, 2.6, delta):
		ultimo = _cerca_de(ultimo, 16.0)
		_espera = _azar.randf_range(1.2, 2.8)


func _combatir(delta: float) -> void:
	var d := global_position.distance_to(jugador.global_position)
	if _sin_verte > 7.0:
		sospecha = 80.0
		_pasar(Estado.BUSCA)
		return
	if te_ve and d < ALCANCE:
		_postura = 1
		_quieto(delta, _rumbo(jugador.global_position))
		_gatillo -= delta
		if _gatillo <= 0.0:
			_gatillo = _azar.randf_range(1.5, 2.7)
			_disparar(d)
	else:
		_postura = 0
		_ir(ultimo, 4.4, delta)


func punteria(d: float) -> float:
	var p := 0.60 * (1.0 - d / (ALCANCE * 1.15))
	p *= [1.0, 0.60, 0.35][jugador.postura]
	if Vector2(jugador.velocity.x, jugador.velocity.z).length() > 6.0:
		p *= 0.5
	if jugador.ladeo != 0.0:
		p *= 0.7
	return clampf(p, 0.03, 0.6)


func _disparar(d: float) -> void:
	tiro.emit(self, _azar.randf_range(12.0, 20.0) if _azar.randf() < punteria(d) else 0.0)


# --- Moverse --------------------------------------------------------------------

func _rumbo(p: Vector3) -> float:
	return atan2(global_position.x - p.x, global_position.z - p.z)


func _quieto(delta: float, rumbo: float) -> void:
	rotation.y = lerp_angle(rotation.y, rumbo, 1.0 - exp(-6.0 * delta))
	_mostrar(0.0, delta)


## Camina hacia el punto y rodea lo que encuentre. Verdadero al llegar.
func _ir(p: Vector3, rapidez: float, delta: float) -> bool:
	var falta := Vector2(p.x - position.x, p.z - position.z)
	if falta.length() < 1.5:
		_mostrar(0.0, delta)
		return true
	_paso -= delta
	if _paso <= 0.0:
		_paso = 0.25
		var hacia := Vector3(falta.x, 0, falta.y).normalized()
		var desde := global_position + Vector3(0, 0.9, 0)
		if _rodeo <= 0.0 and not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + hacia * minf(4.0, falta.length()) + Vector3(0, 0.8, 0), 1)).is_empty():
			_rodeo = _azar.randf_range(1.4, 2.6)
	_rodeo = maxf(0.0, _rodeo - delta)
	var rumbo := _rumbo(p) + (_lado * 1.25 if _rodeo > 0.0 else 0.0)
	rotation.y = lerp_angle(rotation.y, rumbo, 1.0 - exp(-7.0 * delta))
	var frente := -global_basis.z
	# Si aun así hay un muro pegado, gira más en vez de atravesarlo
	var pecho := global_position + Vector3(0, 0.9, 0)
	if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pecho, pecho + frente * 0.9 + Vector3(0, 0.3, 0), 1)).is_empty():
		rotation.y += _lado * 3.0 * delta
		_rodeo = maxf(_rodeo, 0.8)
		_mostrar(0.4, delta)
		return false
	position.x += frente.x * rapidez * delta
	position.z += frente.z * rapidez * delta
	position.y = mundo.altura(position.x, position.z)
	_mostrar(rapidez, delta)
	return false


func _mostrar(rapidez: float, delta: float) -> void:
	moviendose = rapidez > 0.3
	_figura.apunta = estado == Estado.ALERTA
	_figura.animar(rapidez, delta, _postura)
	_capsula.height = 1.80 if _postura == 0 else 1.25
	_forma.position.y = _capsula.height * 0.5


## Verdadero si lo abatió. La placa para la primera bala, menos si es perforante o si pega en la cabeza.
## `fuerza` 1 es la del rifle; las armas de apoyo necesitan varios tiros.
func recibir_bala(perforante: bool, fuerza := 1.0, a_la_cabeza := false) -> bool:
	if placa and not perforante and not a_la_cabeza:
		placa = false
		return false
	resiste -= 1.0 if a_la_cabeza else fuerza
	if resiste > 0.001:
		return false
	caer()
	return true


## Cae y se queda en el suelo. Sin sangre.
func caer() -> void:
	if not en_pie:
		return
	en_pie = false
	estado = Estado.CAIDO
	sospecha = 0.0
	te_ve = false
	_cuerpo.collision_layer = 0
	var t := create_tween().set_parallel()
	t.tween_property(_figura, "rotation:x", PI * 0.47, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_figura, "position:y", 0.16, 0.75)
	cayo.emit(self)
