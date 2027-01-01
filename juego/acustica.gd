class_name Acustica
extends RefCounted
## Cómo suena el lugar: el cuarto devuelve tus tiros, los cerros los repiten más tarde, y lo que está detrás de un muro llega apagado.
## Un solo efecto de cuarto, que se apaga a cielo abierto; el eco son dos copias más suaves del tiro, a la distancia de verdad.

const TAPADO := &"Tapado"                 ## lo que suena detrás de algo sólido
const VOZ_TAPADA := &"VozTapada"
const ECO := &"Eco"
const PIERDE := 7.0                       ## decibelios que se come la pared
const CADA := 0.4
const PARED := 11.0                       ## metros hasta donde cuenta una pared
const LEJOS := 950.0                      ## hasta qué cerro se busca el eco
const SE_ALZA := 24.0                     ## y cuánto más alto que tú tiene que ser

var juego: Principal
var encierro := 0.0                       ## 0 a cielo abierto, 1 entre cuatro paredes
var ecos: Array[float] = []               ## metros a los que rebotó el último tiro
var _cuarto: AudioEffectReverb
var _reloj := 0.0
var _turno := 0
var _paredes := PackedFloat32Array()


func preparar() -> void:
	_paredes.resize(8)
	_paredes.fill(1.0)
	for b: Array in [[TAPADO, &"Combate", 620.0, 0.0], [VOZ_TAPADA, &"Voz", 850.0, -PIERDE], [ECO, &"Combate", 1500.0, 0.0]]:
		if AudioServer.get_bus_index(b[0]) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_send(i, b[1])
		AudioServer.set_bus_volume_db(i, b[3])
		var f := AudioEffectLowPassFilter.new()
		f.cutoff_hz = b[2]
		f.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(i, f)
	var combate := AudioServer.get_bus_index(&"Combate")
	for k in AudioServer.get_bus_effect_count(combate):
		if AudioServer.get_bus_effect(combate, k) is AudioEffectReverb:
			_cuarto = AudioServer.get_bus_effect(combate, k)
	if _cuarto == null:
		_cuarto = AudioEffectReverb.new()
		_cuarto.hipass = 0.15
		_cuarto.dry = 1.0
		AudioServer.add_bus_effect(combate, _cuarto)
	_poner_cuarto(0.0)


func _poner_cuarto(cuanto: float) -> void:
	encierro = cuanto
	var i := AudioServer.get_bus_index(&"Combate")
	for k in AudioServer.get_bus_effect_count(i):
		if AudioServer.get_bus_effect(i, k) == _cuarto:
			AudioServer.set_bus_effect_enabled(i, k, cuanto > 0.05)
	if cuanto <= 0.05:
		return
	var media := 0.0
	for p in _paredes:
		media += p / _paredes.size()
	_cuarto.room_size = clampf(0.25 + media * 0.55, 0.2, 0.8)
	_cuarto.damping = 0.55
	_cuarto.wet = 0.26 * cuanto


## Dos rayos cada vez: en menos de dos segundos dio la vuelta entera.
func avanzar(delta: float) -> void:
	_reloj -= delta
	if _reloj > 0.0:
		return
	_reloj = CADA
	var ojo := juego.jugador.ojos()
	for k in 2:
		_turno = (_turno + 1) % 8
		var a := TAU * _turno / 8.0
		var hasta := ojo + Vector3(cos(a), 0.06, sin(a)) * PARED
		var toca := _rayo(ojo, hasta)
		_paredes[_turno] = 1.0 if toca.is_empty() else ojo.distance_to(toca.position) / PARED
	var con_pared := 0.0
	for p in _paredes:
		con_pared += (1.0 if p < 1.0 else 0.0) / _paredes.size()
	var techo := juego.bajo_techo()
	var va := clampf(con_pared * (1.0 if techo > 0.0 else 0.45), 0.0, 1.0) if con_pared > 0.35 or techo > 0.0 else 0.0
	if absf(va - encierro) > 0.03:
		_poner_cuarto(move_toward(encierro, va, 0.4))


func _rayo(de: Vector3, a: Vector3) -> Dictionary:
	return juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, a, 1))


## Verdadero si hay un muro o un cerro entre tú y ese punto.
func tapado(p: Vector3) -> bool:
	var ojo := juego.jugador.ojos()
	var toca := _rayo(ojo, p)
	return not toca.is_empty() and (toca.position as Vector3).distance_to(p) > 1.2


## Los dos cerros más cercanos devuelven el tiro. Bajo techo, en la selva y con lluvia fuerte se oye menos.
func tiro(cual: StringName, volumen: float, tono: float) -> void:
	ecos.clear()
	var yo := juego.jugador.global_position
	if juego.en_base or juego.nado.bajo_el_agua():
		return
	var suave := 16.0 + 9.0 * juego.bajo_techo() + (9.0 if juego.mundo.selva != null else 0.0) + 3.0 * juego.clima.agua()
	var hallados: Array[float] = []
	for k in 8:
		var va := Vector2.from_angle(TAU * k / 8.0 + 0.3)
		var d := 70.0
		while d < LEJOS:
			if juego.mundo.altura(yo.x + va.x * d, yo.z + va.y * d) > yo.y + SE_ALZA + d * 0.04:
				hallados.append(d)
				break
			d += 22.0 + d * 0.06
	hallados.sort()
	for d in hallados:
		if ecos.size() >= 2 or (not ecos.is_empty() and d - ecos[0] < 60.0):
			continue
		ecos.append(d)
		var baja := volumen - suave - d / 75.0
		juego.get_tree().create_timer(2.0 * d / Principal.SONIDO, false).timeout.connect(func() -> void:
			if is_instance_valid(juego):
				juego.sonar_eco(cual, baja, tono * 0.93))
