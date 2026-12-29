class_name Recogida
extends Node3D
## La salida: lo llamas por radio, aguantas en el Mirador, aterriza, subes y te saca del valle.
## Si no subes a tiempo se va, y hay que llamarlo otra vez.

const LLEGA := 110.0                     ## segundos desde la llamada hasta posarse
const SE_OYE := 15.0                     ## segundos desde la llamada hasta que los guardias lo oyen
const CAMIONETA := 21.0                  ## segundos desde la llamada hasta que sale la camioneta
const VUELO := 30.0                      ## lo que se lo ve venir
const ESPERA := 45.0                     ## lo que aguanta en el suelo
const SALIDA := 9.0                      ## la escena final
const LUGAR := Vector2(0, 1096)          ## lo plano del Mirador, sin rocas ni árboles
const PUERTA := 5.5                      ## metros desde los que se sube
enum Fase { VIENE, POSADO, SUBES, SE_VA }

var juego: Principal
var fase := Fase.VIENE
var tiempo := 0.0                        ## en esta fase
var lugar := Vector3.ZERO
var heli := Helicoptero.new()
var _camara := Camera3D.new()
var _humo := CPUParticles3D.new()
var _choque := StaticBody3D.new()
var _baliza := OmniLight3D.new()
var _telon := ColorRect.new()
var _avisado := false
var _mandada := false
var _desde := Vector3.ZERO               ## donde estaba al empezar a irse


func _ready() -> void:
	lugar = Vector3(LUGAR.x, juego.mundo.altura(LUGAR.x, LUGAR.y), LUGAR.y)
	add_child(heli)
	_camara.far = 6000.0
	_camara.fov = 52.0
	add_child(_camara)
	# Humo verde que marca dónde se posa
	_humo.position = lugar + Vector3(-9, 0.1, -9)
	_humo.position.y = juego.mundo.altura(_humo.position.x, _humo.position.z) + 0.1
	_humo.amount = 44
	_humo.lifetime = 5.5
	_humo.direction = Vector3.UP
	_humo.spread = 14.0
	_humo.gravity = juego.clima.viento() * 0.22 + Vector3(0, 0.25, 0)
	_humo.initial_velocity_min = 1.4
	_humo.initial_velocity_max = 2.4
	_humo.scale_amount_min = 1.0
	_humo.scale_amount_max = 2.6
	_humo.mesh = Helicoptero.bruma()
	var tinte := Gradient.new()
	tinte.set_color(0, Color(0.30, 0.72, 0.36, 0.55))
	tinte.set_color(1, Color(0.42, 0.66, 0.45, 0.0))
	_humo.color_ramp = tinte
	add_child(_humo)
	# Baliza infrarroja: solo se ve con las gafas nocturnas
	_baliza.light_color = Color(0.9, 1.0, 0.9)
	_baliza.omni_range = 16.0
	_baliza.position = _humo.position + Vector3(0, 0.6, 0)
	var foco := MeshInstance3D.new()
	foco.mesh = Molde.bola(0.16, 0.16, 0.16)
	var brillo := StandardMaterial3D.new()
	brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brillo.albedo_color = Color(1, 1, 1)
	brillo.disable_fog = true
	foco.material_override = brillo
	_baliza.add_child(foco)
	add_child(_baliza)
	# Posado, no se lo atraviesa, y sirve para cubrirse
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(2.3, 2.2, 7.6)
	forma.shape = caja
	forma.position = Vector3(0, 1.75, -0.6)
	_choque.add_child(forma)
	_choque.position = lugar
	_choque.collision_layer = 0
	_choque.collision_mask = 0
	add_child(_choque)
	_telon.color = Color(0, 0, 0, 0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var capa := CanvasLayer.new()
	capa.layer = 5
	capa.add_child(_telon)
	add_child(capa)
	_poner(0.0)


## Segundos que faltan para que aterrice, o para que se vaya si ya está posado.
func falta() -> int:
	return ceili((LLEGA if fase == Fase.VIENE else ESPERA) - tiempo)


func en_escena() -> bool:
	return fase == Fase.SUBES


func se_puede_subir() -> bool:
	if fase != Fase.POSADO:
		return false
	var d := juego.jugador.global_position - lugar
	return Vector2(maxf(0.0, absf(d.x) - 1.2), d.z + 0.6).length() < PUERTA


func subir() -> void:
	if not se_puede_subir():
		return
	_pasar(Fase.SUBES)
	_choque.collision_layer = 0
	juego.hud.soltar_todo()
	juego.hud.visible = false
	juego.jugador.visible = false
	if is_instance_valid(juego.escuadra):
		juego.escuadra.visible = false
	juego.jugador.velocity = Vector3.ZERO
	juego.sonar(&"recarga_corta", -12.0, 0.7)
	_camara.make_current()
	_mirar()


func saltar() -> void:
	if fase == Fase.SUBES:
		tiempo = maxf(tiempo, SALIDA - 0.8)


func _pasar(nueva: Fase) -> void:
	fase = nueva
	tiempo = 0.0
	_desde = heli.position


## Llega desde el sur, baja sobre el humo y vuelve a irse por donde vino.
func _poner(delta: float) -> void:
	match fase:
		Fase.VIENE:
			var t := clampf((tiempo - (LLEGA - VUELO)) / VUELO, 0.0, 1.0)
			var lejos := pow(1.0 - t, 2.2)
			heli.position = lugar + Vector3(-140.0 * lejos, 105.0 * pow(1.0 - t, 1.6), 1500.0 * lejos)
			heli.rotation = Vector3(-0.10 * (1.0 - smoothstep(0.4, 0.6, t)) + 0.17 * smoothstep(0.55, 0.8, t) * (1.0 - smoothstep(0.90, 1.0, t)), 0.09 * lejos, 0.05 * sin(tiempo * 1.7) * (1.0 - t))
			heli.visible = tiempo > LLEGA - VUELO
		Fase.POSADO:
			heli.position = lugar
			heli.rotation = Vector3.ZERO
		_:
			# Sube derecho, gira y se va hacia el sur
			var s := maxf(0.0, tiempo - 0.7)
			var gira := smoothstep(1.2, 5.0, s)
			heli.position = _desde + Vector3(-7.0 * smoothstep(1.0, 6.0, s) * s, 3.6 * pow(s, 1.25), 2.1 * pow(maxf(0.0, s - 2.2), 2.1))
			heli.rotation = Vector3(-0.20 * smoothstep(1.6, 4.0, s), PI * gira, 0.20 * sin(PI * gira))
	heli.girar(delta, juego.mundo.altura(heli.position.x, heli.position.z))


func _process(delta: float) -> void:
	tiempo += delta
	_poner(delta)
	_baliza.visible = juego.nocturna and fase <= Fase.POSADO and fposmod(tiempo, 1.1) < 0.35
	_baliza.light_energy = 6.0
	var oye := _camara.global_position if en_escena() else juego.jugador.global_position
	heli.oir(oye, delta if tiempo < SALIDA or not en_escena() else 0.0)
	match fase:
		Fase.VIENE:
			if not _avisado and tiempo > SE_OYE:
				_avisado = true
				var van := juego.patrullas.oyeron_el_helicoptero(lugar)
				juego.hud.avisar("Se oye el helicóptero: vienen %d talibanes hacia aquí" % van if van > 1 else ("Se oye el helicóptero: viene un talibán hacia aquí" if van == 1 else "Se oye el helicóptero. Nadie más lo oyó"), Hud.AMBAR if van > 0 else Hud.LETRA, 5.0)
			if not _mandada and tiempo > CAMIONETA:
				_mandada = true
				juego.patrullas.mandar_camioneta(lugar)
			if tiempo >= LLEGA:
				_pasar(Fase.POSADO)
				_humo.emitting = false
				_apartar()
				_choque.collision_layer = 1
				juego.hud.avisar("En tierra. Sube por la puerta", Colores.VERDE, 5.0)
		Fase.POSADO:
			if tiempo >= ESPERA:
				_pasar(Fase.SE_VA)
				_choque.collision_layer = 0
				juego.hud.avisar("El helicóptero se fue. Llámalo otra vez", Hud.LED, 6.0)
		Fase.SUBES:
			_mirar()
			_telon.color.a = smoothstep(SALIDA - 1.6, SALIDA - 0.2, tiempo)
			if tiempo >= SALIDA:
				set_process(false)
				juego.volver_a_base(true)
		Fase.SE_VA:
			if tiempo > 16.0:
				queue_free()


## Si estabas justo donde se posa, te corre a un lado.
func _apartar() -> void:
	var j := juego.jugador
	var d := j.global_position - lugar
	if absf(d.x) < 1.7 and absf(d.z + 0.6) < 4.4:
		var x := lugar.x + (2.4 if d.x >= 0.0 else -2.4)
		j.global_position = Vector3(x, juego.mundo.altura(x, j.global_position.z) + 0.1, j.global_position.z)


func _mirar() -> void:
	var desde := lugar + Vector3(14.0, 0, -15.0)
	desde.y = juego.mundo.altura(desde.x, desde.z) + 1.8
	_camara.global_position = desde
	_camara.look_at(heli.position + Vector3(0, 2.2, 0))


func _input(evento: InputEvent) -> void:
	if en_escena() and evento is InputEventScreenTouch and evento.pressed and tiempo > 0.8:
		saltar()
		get_viewport().set_input_as_handled()
