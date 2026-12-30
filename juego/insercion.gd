class_name Insercion
extends Node3D
## La entrada, de noche o de día: el helicóptero baja, te deja y se va. Un toque la salta.

const BAJA := 7.0           ## segundos hasta posarse
const SUELTA := 9.6         ## segundos hasta que tomas el control
const FIN := 26.0

var juego: Principal
var lugar := Vector3.ZERO   ## donde se posa
var tiempo := 0.0
var activa := true          ## mientras manda la cámara de la entrada
var heli := Helicoptero.new()
var _camara := Camera3D.new()


func _ready() -> void:
	add_child(heli)
	_camara.far = 6000.0
	_camara.fov = 52.0
	add_child(_camara)
	_camara.make_current()
	juego.hud.visible = false
	juego.jugador.visible = false
	if is_instance_valid(juego.escuadra):
		juego.escuadra.visible = false
		juego.escuadra.bajar_de(lugar)
	_poner(0.0)
	_mirar()


func saltar() -> void:
	if activa:
		tiempo = maxf(tiempo, SUELTA)


## Por dónde va: llega desde el sur, a baja altura, se posa y vuelve a irse hacia el sur.
func _poner(delta: float) -> void:
	var aqui := lugar
	if tiempo < BAJA:
		var t := tiempo / BAJA
		var falta := pow(1.0 - t, 2.0)
		aqui += Vector3(26.0 * falta, 46.0 * pow(1.0 - t, 1.7), 190.0 * falta)
		heli.rotation = Vector3(0.16 * smoothstep(0.35, 0.8, t) * (1.0 - smoothstep(0.85, 1.0, t)), 0.10 * falta, 0.05 * sin(tiempo * 1.7) * (1.0 - t))
	elif tiempo > SUELTA + 0.8:
		var t := (tiempo - SUELTA - 0.8) / (FIN - SUELTA - 0.8)
		aqui += Vector3(-60.0 * t * t, 60.0 * pow(t, 1.3), 900.0 * pow(t, 2.4))
		heli.rotation = Vector3(-0.22 * smoothstep(0.05, 0.3, t), PI * smoothstep(0.02, 0.34, t), 0.18 * sin(PI * smoothstep(0.02, 0.4, t)))
	else:
		heli.rotation = Vector3.ZERO
	if tiempo > SUELTA + 2.0:
		aqui.y = maxf(aqui.y, juego.mundo.altura(aqui.x, aqui.z) + minf(22.0, (tiempo - SUELTA - 2.0) * 9.0))   # pasa por encima de la loma
	if juego.mundo.selva != null:
		aqui.y += 16.0 * smoothstep(18.0, 60.0, Vector2(aqui.x - lugar.x, aqui.z - lugar.z).length())   # por encima de las copas
	heli.position = aqui
	heli.girar(delta, juego.mundo.altura(aqui.x, aqui.z))


func _process(delta: float) -> void:
	tiempo += delta
	_poner(delta)
	var oye := _camara.global_position if activa else juego.jugador.global_position
	heli.oir(oye, delta)
	if activa:
		_mirar()
		juego.jugador.visible = tiempo > BAJA + 0.7
		if is_instance_valid(juego.escuadra):
			juego.escuadra.visible = juego.jugador.visible
			juego.escuadra.quietos(delta)
		if tiempo >= SUELTA:
			_entregar()
	elif tiempo > FIN:
		queue_free()


## La cámara espera en el suelo y lo sigue con la mirada.
func _mirar() -> void:
	var desde := lugar + Vector3(10.5, 0, -12.5).lerp(Vector3(7.5, 0, -9.5), smoothstep(0.0, SUELTA, tiempo))
	desde.y = juego.mundo.altura(desde.x, desde.z) + 1.7
	var a := heli.position + Vector3(0, 2.2, 0)
	if tiempo > BAJA:
		a = a.lerp(juego.jugador.global_position + Vector3(0, 1.2, 0), smoothstep(BAJA, BAJA + 1.4, tiempo) * 0.6)
	_camara.global_position = desde
	_camara.look_at(a)


func _entregar() -> void:
	activa = false
	juego.jugador.visible = true
	if is_instance_valid(juego.escuadra):
		juego.escuadra.visible = true
		juego.escuadra.presentarse()
	juego.hud.visible = true
	juego.hud.soltar_todo()
	juego.jugador.camara_activa().make_current()
	juego.hud.avisar("Entra al hospital y sube a la azotea por la escalera de afuera" if juego.encargo is Protector else "El objetivo está al norte, a %s km: busca desde dónde verlo" % Hud.decimal(juego.falta_al_objetivo() / 1000.0), Hud.LETRA, 6.0)


func _input(evento: InputEvent) -> void:
	if activa and evento is InputEventScreenTouch and evento.pressed and tiempo > 0.6:
		saltar()
		get_viewport().set_input_as_handled()
