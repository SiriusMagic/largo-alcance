class_name Recogida
extends Node3D
## La salida: lo llamas por radio, aguantas en el Mirador, aterriza, subes y te saca del valle.
## Si no subes a tiempo se va, y hay que llamarlo otra vez.
## La urgente baja cerca de donde estés, después de una pasada rasante que espanta a los talibanes.

const LLEGA := 110.0                     ## segundos desde la llamada hasta posarse
const SE_OYE := 15.0                     ## segundos desde la llamada hasta que los guardias lo oyen
const CAMIONETA := 21.0                  ## segundos desde la llamada hasta que sale la camioneta
const VUELO := 30.0                      ## lo que se lo ve venir
const ESPERA := 80.0                     ## lo que aguanta en el suelo
const SALIDA := 9.0                      ## la escena final
const LUGAR := Vector2(0, 1096)          ## lo plano del Mirador, sin rocas ni árboles
const PUERTA := 5.5                      ## metros desde los que se sube
const RASANTE := 34.0                    ## la urgente: segundos que se la ve, desde que asoma hasta que se posa
const PASA := 13.0                       ## y cuánto tarda en pasarte por encima
enum Fase { VIENE, POSADO, SUBES, SE_VA }

var juego: Principal
var fase := Fase.VIENE
var tiempo := 0.0                        ## en esta fase
var urgente := false                     ## abortar: baja donde estés
var llega := LLEGA                       ## segundos desde la llamada hasta posarse
var aguanta := 100.0                     ## lo que resiste si le tiran; solo cuenta en la urgente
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
var _paso := false                       ## ya hizo la pasada
var _rafaga := 0.0
var _reloj_tiros := 0.0
var _le_tiran := false


func _ready() -> void:
	if not urgente:
		var l := Operaciones.recogida(juego.campana.operacion) if juego.en_encargo() else LUGAR
		lugar = Vector3(l.x, juego.mundo.altura(l.x, l.y), l.y)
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
	return ceili((llega if fase == Fase.VIENE else ESPERA) - tiempo)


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
		Fase.VIENE when urgente:
			_volar_rasante(maxf(0.0, tiempo - (llega - RASANTE)))
			heli.visible = tiempo > llega - RASANTE
		Fase.VIENE:
			var t := clampf((tiempo - (llega - VUELO)) / VUELO, 0.0, 1.0)
			var lejos := pow(1.0 - t, 2.2)
			heli.position = lugar + Vector3(-140.0 * lejos, 105.0 * pow(1.0 - t, 1.6), 1500.0 * lejos)
			heli.rotation = Vector3(-0.10 * (1.0 - smoothstep(0.4, 0.6, t)) + 0.17 * smoothstep(0.55, 0.8, t) * (1.0 - smoothstep(0.90, 1.0, t)), 0.09 * lejos, 0.05 * sin(tiempo * 1.7) * (1.0 - t))
			heli.visible = tiempo > llega - VUELO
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
				var van: int = juego.patrullas.oyeron_el_helicoptero(lugar)
				juego.hud.avisar("Se oye el helicóptero: vienen %d talibanes hacia aquí" % van if van > 1 else ("Se oye el helicóptero: viene un talibán hacia aquí" if van == 1 else "Se oye el helicóptero. Nadie más lo oyó"), Hud.AMBAR if van > 0 else Hud.LETRA, 5.0)
			if urgente:
				_espantar(delta)
				_recibir_tiros(delta)
			elif not _mandada and tiempo > CAMIONETA:
				_mandada = true
				juego.patrullas.mandar_camioneta(lugar)
			if tiempo >= llega and fase == Fase.VIENE:
				_pasar(Fase.POSADO)
				_humo.emitting = false
				_apartar()
				_choque.collision_layer = 1
				juego.hud.avisar("En tierra. Sube por la puerta", Colores.VERDE, 5.0)
		Fase.POSADO:
			if urgente:
				_recibir_tiros(delta)
			if tiempo >= ESPERA and fase == Fase.POSADO:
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


## La urgente: asoma por el sur, te pasa por encima bajo y rápido, da la vuelta por el norte y se posa.
## [segundos, posición respecto al lugar]
const VUELTA: Array = [[0.0, Vector3(30, 120, 1350)], [7.0, Vector3(16, 52, 560)], [PASA, Vector3(0, 27, 0)], [17.0, Vector3(-34, 36, -300)], [21.5, Vector3(-190, 52, -420)], [26.0, Vector3(-230, 44, -170)], [30.0, Vector3(-92, 20, 34)], [32.6, Vector3(-10, 5.5, 14)], [RASANTE, Vector3.ZERO]]

func _en_la_vuelta(t: float) -> Vector3:
	var i := 0
	while i < VUELTA.size() - 2 and t > (VUELTA[i + 1][0] as float):
		i += 1
	var a: Array = VUELTA[i]
	var b: Array = VUELTA[i + 1]
	var antes: Array = VUELTA[maxi(0, i - 1)]
	var luego: Array = VUELTA[mini(VUELTA.size() - 1, i + 2)]
	var p := (a[1] as Vector3).cubic_interpolate_in_time(b[1], antes[1], luego[1], clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0), b[0] - a[0], antes[0] - a[0] if i > 0 else -1.0, luego[0] - a[0] if i + 2 < VUELTA.size() else b[0] - a[0] + 1.0)
	p += lugar
	# Nunca más bajo que las lomas, salvo al posarse
	var libre := 16.0 * (1.0 - smoothstep(29.0, 32.0, t))
	p.y = maxf(p.y, juego.mundo.altura(p.x, p.z) + libre)
	return p


func _volar_rasante(t: float) -> void:
	heli.position = _en_la_vuelta(t)
	var v := _en_la_vuelta(minf(RASANTE, t + 0.25)) - _en_la_vuelta(maxf(0.0, t - 0.25))
	var plano := Vector2(v.x, v.z)
	var rumbo := atan2(-v.x, -v.z) if plano.length() > 0.6 else heli.rotation.y
	var posa := smoothstep(30.5, 33.5, t)
	rumbo = lerp_angle(rumbo, 0.0, posa)
	var gira := wrapf(rumbo - heli.rotation.y, -PI, PI)
	# Se inclina hacia donde dobla y baja la nariz cuando va rápido
	heli.rotation = Vector3(lerpf(-0.16 * clampf(plano.length() / 25.0, 0.0, 1.0), 0.0, posa), rumbo, lerpf(heli.rotation.z, clampf(gira * 14.0, -0.5, 0.5) * (1.0 - posa), 0.08))


## La pasada: ráfaga desde la puerta, polvo, y los que están cerca corren o se tiran al suelo.
func _espantar(delta: float) -> void:
	var t := tiempo - (llega - RASANTE)
	if t > PASA - 4.0 and not _paso:
		_paso = true
		_rafaga = 4.6
		var van := juego.patrullas.espantar(lugar)
		juego.charlie_bravo("Pasada rasante. ¡Cúbranse!")
		if van > 0:
			juego.hud.avisar("%s del helicóptero" % ("Un talibán huye" if van == 1 else "%d talibanes huyen" % van), Colores.VERDE, 5.0)
	if _rafaga <= 0.0:
		return
	var antes := int(_rafaga * 9.0)
	_rafaga -= delta
	if int(_rafaga * 9.0) == antes:
		return
	var d := heli.position.distance_to(juego.jugador.global_position)
	juego.sonar(&"tiro_762", -13.0 - d / 60.0, randf_range(0.92, 1.05))
	# Las balas levantan tierra lejos de ti y de los tuyos
	var donde := lugar + Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)).normalized() * randf_range(55.0, 130.0)
	donde.y = juego.mundo.altura(donde.x, donde.z) + 0.1
	juego._polvo(donde, 220)
	juego.deslumbrar(0.10)


## Los que siguen firmes le tiran cuando está bajo o en tierra. Si recibe demasiado, se va.
func _recibir_tiros(delta: float) -> void:
	if fase == Fase.VIENE and tiempo < llega - 9.0:
		return
	_reloj_tiros -= delta
	if _reloj_tiros > 0.0:
		return
	_reloj_tiros = 1.0
	var tiran := juego.patrullas.tiran_al_helicoptero(heli.global_position + Vector3(0, 2.4, 0))
	if tiran.is_empty():
		return
	aguanta -= 2.2 * tiran.size()
	var cerca := tiran[0].global_position.distance_to(juego.jugador.global_position)
	juego.sonar_en(&"disparo", tiran[0].ojos(), -9.0 - cerca / 22.0, 1.35)
	if not _le_tiran:
		_le_tiran = true
		juego.hud.avisar("Le tiran al helicóptero: cubre el aterrizaje", Hud.LED, 4.0)
	if aguanta <= 0.0:
		_pasar(Fase.SE_VA)
		_humo.emitting = false
		_choque.collision_layer = 0
		juego.charlie_bravo("Mucho fuego en la zona, me retiro. Límpiala y llama otra vez")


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
