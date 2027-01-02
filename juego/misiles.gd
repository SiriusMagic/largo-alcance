class_name Misiles
extends Node3D
## El apoyo con misiles, solo en el territorio abierto: marcas el sitio, esperas y cae. Hay dos maneras de marcar: un punto en el mapa de la
## tableta, o la luz del marcador, que se sostiene sobre el objetivo desde los binoculares hasta que llega. Es un apoyo de juego: no calcula
## nada, solo cuenta los segundos.

const LLEVA := 3                          ## por salida
const CUESTA := 2500
const POR_EL_MAPA := 14.0                 ## segundos desde que lo pides
const FIJA := 3.0                         ## lo que hay que sostener la luz para que lo lancen
const POR_LA_LUZ := 9.0                   ## y lo que tarda después
const ENTRE := 60.0                       ## segundos hasta poder pedir otro
const RADIO := 14.0
const PELIGRO := 55.0                     ## más cerca que esto de ti o de los tuyos, avisa
const ALCANZA := 1800.0                   ## hasta dónde llega la luz
const SE_VE := 2.6                        ## los últimos segundos se ve venir

var juego: Principal
var quedan := LLEVA
var espera := 0.0
var falta := -1.0                         ## segundos para que caiga, o -1
var punto := Vector3.INF                  ## dónde va a caer
var por_luz := false
var fijo := 0.0                           ## de 0 a 1, cuánto llevas sosteniendo la luz
var alumbra := false
var _suelta := 0.0
var _peligro_dicho := false
var _salud := 0.0
var _luz := MeshInstance3D.new()
var _cuerpo := Node3D.new()
var _estela := CPUParticles3D.new()
var _silba := false


func _ready() -> void:
	top_level = true
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 2.0
	bola.radial_segments = 10
	bola.rings = 6
	var rojo := StandardMaterial3D.new()
	rojo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rojo.albedo_color = Color(1.0, 0.12, 0.08)
	rojo.no_depth_test = true
	_luz.mesh = bola
	_luz.material_override = rojo
	_luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_luz.visible = false
	add_child(_luz)
	var m := Molde.new()
	var gris := Colores.liso(Color("8b8f8a"), 0.5, 0.3)
	m.poner(Molde.tubo([[-1.6, 0.16, 0.16], [1.1, 0.16, 0.16], [1.55, 0.10, 0.10], [1.75, 0.02, 0.02]], 2.0, 12), gris, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))
	for k in 4:
		m.poner(Molde.bloque(Vector3(0.03, 0.55, 0.5), 3.0), gris, Transform3D(Basis(Vector3.BACK, k * PI * 0.5), Basis(Vector3.BACK, k * PI * 0.5) * Vector3(0, 0.36, 1.25)))
	m.en(_cuerpo)
	_cuerpo.visible = false
	add_child(_cuerpo)
	_estela.amount = 70
	_estela.lifetime = 2.4
	_estela.emitting = false
	_estela.local_coords = false
	_estela.spread = 8.0
	_estela.gravity = Vector3(0, 0.4, 0)
	_estela.initial_velocity_max = 1.5
	_estela.scale_amount_min = 1.2
	_estela.scale_amount_max = 2.6
	_estela.mesh = Helicoptero.bruma(true)
	var tinte := Gradient.new()
	tinte.set_color(0, Color(0.86, 0.86, 0.86, 0.75))
	tinte.set_color(1, Color(0.8, 0.8, 0.8, 0.0))
	_estela.color_ramp = tinte
	add_child(_estela)


# --- Pedirlo --------------------------------------------------------------------------------------------

## Vacío si se puede.
func por_que_no() -> String:
	if falta >= 0.0:
		return "Ya viene uno en camino"
	if quedan <= 0:
		return "No quedan misiles en esta salida"
	if espera > 0.0:
		return "El siguiente, en %d s" % ceili(espera)
	if juego.campana.presupuesto < CUESTA:
		return "No te alcanza: cuesta %s" % Hud.dolares(CUESTA)
	return ""


## Quién de los tuyos está demasiado cerca de ahí; vacío, nadie.
func peligro(p: Vector3) -> String:
	if p.distance_to(juego.jugador.global_position) < PELIGRO:
		return "Estás a %d m de ahí" % roundi(p.distance_to(juego.jugador.global_position))
	if is_instance_valid(juego.escuadra) and not juego.volante.sin_escuadra():
		for x in juego.escuadra.gente:
			if x.visible and x.global_position.distance_to(p) < PELIGRO:
				return "Hay uno de los tuyos a %d m de ahí" % roundi(x.global_position.distance_to(p))
	return ""


## Con las coordenadas del mapa.
func pedir(donde: Vector2) -> bool:
	var no := por_que_no()
	if no != "":
		juego.hud.avisar(no, Hud.AMBAR, 2.5)
		return false
	_lanzar(Vector3(donde.x, juego.mundo.altura(donde.x, donde.y), donde.y), POR_EL_MAPA, false)
	return true


func _lanzar(p: Vector3, tarda: float, luz: bool) -> void:
	quedan -= 1
	juego.campana.presupuesto -= CUESTA
	punto = p
	falta = tarda
	por_luz = luz
	_suelta = 0.0
	_silba = false
	juego.sonar(&"clic_radio", -6.0)
	juego.charlie_bravo("Recibido. Cae en %d segundos" % roundi(tarda) + (". No muevas la luz" if luz else ""))


# --- Cada cuadro ----------------------------------------------------------------------------------------

func avanzar(delta: float) -> void:
	espera = maxf(0.0, espera - delta)
	_alumbrar(delta)
	if falta < 0.0:
		return
	falta -= delta
	if por_luz:
		_suelta = 0.0 if alumbra else _suelta + delta
		if _suelta > 1.5:                   # sin la luz cae por ahí cerca
			por_luz = false
			var a := randf() * TAU
			var lejos := randf_range(14.0, 24.0)
			punto += Vector3(cos(a), 0, sin(a)) * lejos
			punto.y = juego.mundo.altura(punto.x, punto.z)
			juego.hud.avisar("Se perdió la luz: va a caer desviado", Hud.LED, 4.0)
	_verlo()
	if falta <= 0.0:
		_cae()


## Binoculares en los ojos y el dedo en MARCADOR.
func _alumbrar(delta: float) -> void:
	var j := juego.jugador
	var antes := _salud
	_salud = juego.vida.salud
	alumbra = false
	if j.vista == Jugador.Vista.TELEMETRO and juego.hud.tocando(&"misil_luz") and not juego.en_escena():
		if _salud < antes - 1.0:
			fijo = 0.0
			juego.hud.avisar("Te dieron: se movió la luz", Hud.AMBAR, 2.0)
		elif falta >= 0.0 and not por_luz:
			pass
		else:
			var de := j.ojos()
			var eco := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + j.direccion() * ALCANZA, 1 | Guardia.CAPA))
			if not eco.is_empty():
				alumbra = true
				_con_luz(eco.position, delta)
	_luz.visible = alumbra
	if not alumbra and falta < 0.0:
		fijo = move_toward(fijo, 0.0, delta * 3.0)
		if fijo <= 0.0:
			_peligro_dicho = false


func _con_luz(p: Vector3, delta: float) -> void:
	_luz.global_position = p
	_luz.scale = Vector3.ONE * clampf(p.distance_to(juego.jugador.ojos()) * 0.0011, 0.03, 0.9)
	if falta >= 0.0:
		punto = punto.lerp(p, 1.0 - exp(-4.0 * delta))
		fijo = 1.0
		return
	if por_que_no() != "":
		if fijo <= 0.0:
			juego.hud.avisar(por_que_no(), Hud.AMBAR, 1.0)
		return
	# Si la paseas, empieza de nuevo
	if punto == Vector3.INF or p.distance_to(punto) > 9.0:
		fijo = 0.0
		punto = p
		_peligro_dicho = false
	punto = punto.lerp(p, 1.0 - exp(-4.0 * delta))
	var cerca := peligro(punto)
	if cerca != "" and not _peligro_dicho:
		_peligro_dicho = true
		juego.hud.avisar("¡Cuidado! %s. Suelta si no lo quieres ahí" % cerca, Hud.LED, 4.0)
	fijo = minf(1.0, fijo + delta / (FIJA if cerca == "" else FIJA * 2.0))       # con alguien cerca, el doble: da tiempo a soltar
	if fijo >= 1.0:
		_lanzar(punto, POR_LA_LUZ, true)


## Baja casi de punta, con su estela y su silbido.
func _verlo() -> void:
	if falta > SE_VE:
		return
	if not _silba:
		_silba = true
		juego.sonar(&"silbido", -4.0 - juego.jugador.global_position.distance_to(punto) / 60.0)
	var viene := Vector3(0.28, 1.0, 0.22).normalized()
	_cuerpo.visible = true
	_cuerpo.global_position = punto + viene * maxf(0.0, falta) * 260.0
	_cuerpo.look_at(punto - viene, Vector3.RIGHT)
	_estela.global_position = _cuerpo.global_position + viene * 2.0
	_estela.emitting = true


func _cae() -> void:
	falta = -1.0
	fijo = 0.0
	espera = ENTRE
	por_luz = false
	_cuerpo.visible = false
	_estela.emitting = false
	var p := punto
	punto = Vector3.INF
	# Los de un puesto lejano no están armados del todo: primero despiertan
	var d := juego.patrullas.dormidos
	if d != null:
		for f in d.fichas:
			if not f.despierto and Dormidos.vivo(f) and f.p.distance_to(p) < RADIO:
				d.despertar(f)
	juego.estallar(p + Vector3(0, 0.3, 0), RADIO, true)
	# Más grande que una granada: una bola ancha y una columna que se ve de lejos
	for i in 8:
		juego._bola(p + Vector3(randf_range(-4, 4), randf_range(0.5, 4.5), randf_range(-4, 4)), randf_range(4.0, 7.0), Color(1.0, randf_range(0.45, 0.72), 0.18, 0.95), randf_range(0.7, 1.3), 3.0)
	for i in 14:
		juego._bola(p + Vector3(randf_range(-3, 3), randf_range(1, 9), randf_range(-3, 3)), randf_range(4.5, 8.0), Color(0.20, 0.18, 0.16, 0.85), randf_range(8.0, 14.0), randf_range(12.0, 46.0))
	for i in 10:
		var a := i * TAU / 10.0
		juego._bola(p + Vector3(cos(a) * 5.0, 0.8, sin(a) * 5.0), randf_range(3.6, 5.4), Color(0.58, 0.49, 0.37, 0.7), randf_range(2.0, 3.5), 1.5)
	# A ti y a los tuyos también
	var yo := p.distance_to(juego.jugador.global_position)
	if yo < RADIO + 6.0 and yo >= 9.0:
		juego.hud.recibir_golpe(p - juego.jugador.global_position)
		if juego.vida.herir(juego.inventario.aliviar_explosion(50.0 * (1.0 - yo / (RADIO + 8.0))), &"torax"):
			juego._caer()
	if is_instance_valid(juego.escuadra) and not juego.volante.sin_escuadra():
		for x in juego.escuadra.gente:
			var lejos := x.global_position.distance_to(p)
			if x.visible and lejos < RADIO + 4.0:
				x.herir(90.0 * (1.0 - lejos / (RADIO + 6.0)), true)


## Lo que se lee arriba mientras viene.
func guia() -> String:
	if falta >= 0.0:
		return "Misil en %d s%s" % [ceili(falta), ": sostén la luz" if por_luz else ", a %s m de ti" % Hud.miles(roundi(punto.distance_to(juego.jugador.global_position)))]
	if fijo > 0.0:
		return "Sostén la luz: %d %%" % roundi(fijo * 100.0)
	return ""
