class_name Aeronave
extends Camioneta
## Un helicóptero que se pilota. Se sube y se baja de él igual que de una moto (Volante). La palanca lo lleva adelante, atrás y lo gira; con
## SUBIR y BAJAR cambia de altura. Si sueltas todo, se queda quieto en el aire. Pasa solo por encima de las lomas.
## Sin motor no cae a plomo: baja planeando, y de ti depende dónde.

const ALTO_TOPE := 180.0                  ## metros sobre el suelo
const ACELERA_ := 8.5
const SUBE := 7.0                         ## metros por segundo
const BAJA := 5.5
const ENCIENDE := 3.0                     ## segundos hasta que el rotor lo levanta
const LIBRA := 13.0                       ## metros que deja sobre las lomas
const PLANEA := 7.5                       ## lo que baja por segundo sin motor
const POSA := 4.6                         ## más rápido que esto, al tocar el suelo se daña
const REVIENTA := 13.0                    ## y más que esto, se destruye
const PENDIENTE := 0.36                   ## ladera en la que no se puede posar: unos 20 grados

signal cayo_en(donde: Vector3)            ## el de ellos, al estrellarse

var vuela := false
var sube := 0.0                           ## -1 baja, 1 sube; lo pone Volante con los botones
var vel := Vector3.ZERO
var heli := Helicoptero.new()
var rotor := 0.0                          ## de 0 a 1
var destruida := false
var _rumbo := 0.0
var _alabea := 0.0
var _cabecea := 0.0
var _avisado := false
var _suelta_giro := 0.0


func _otro_modelo() -> void:
	add_child(_eje)
	heli.de_ellos = tripulado
	_eje.add_child(heli)
	heli._luz.visible = false
	_luces([Vector3(0, 1.02, -4.85)], [Vector3(-0.3, 2.8, 11.3), Vector3(0.3, 2.8, 11.3)], 0.10)
	_foco.spot_range = 130.0
	_foco.spot_angle = 20.0
	_foco.rotation.x = -0.42


func _ready() -> void:
	super()
	_rumbo = global_rotation.y
	_mancha.top_level = true
	_sombrear()


func en_el_aire() -> bool:
	return vuela


func piso(p := global_position) -> float:
	return maxf(juego.mundo.altura(p.x, p.z), juego.mundo.nivel_del_agua(p.x, p.z))


func alto() -> float:
	return global_position.y - piso()


func tomar(si: bool) -> void:
	super(si)
	_rumbo = global_rotation.y
	sube = 0.0
	vel = Vector3.ZERO
	vuela = false


func se_les_ve() -> bool:
	return false


## Si puede dejar gente o bajar: quieto y en tierra.
func manejar(palanca: Vector2, delta: float, _freno: float) -> float:
	rotor = move_toward(rotor, 1.0 if motor > 0.0 else 0.45, delta / ENCIENDE)
	if not vuela:
		rapidez = 0.0
		if motor > 0.0 and sube > 0.2 and rotor >= 1.0:
			vuela = true
			vel = Vector3(0, 1.2, 0)
			_rumbo = global_rotation.y
		_girar_el_rotor(delta)
		return 0.0
	var f := ficha()
	var tope: float = (f.maneja as float) * (1.0 if motor > 0.0 else 0.55)
	var gira := -palanca.x * lerpf((f.gira as Vector2).x, (f.gira as Vector2).y, clampf(rapidez / tope, 0.0, 1.0)) * delta
	_rumbo = wrapf(_rumbo + gira, -PI, PI)
	var va := Vector3(-sin(_rumbo), 0, -cos(_rumbo))
	var quiere := va * (-palanca.y * tope * (1.0 if palanca.y < 0.0 else 0.30))
	var plano := Vector3(vel.x, 0, vel.z).move_toward(quiere, ACELERA_ * delta * (1.0 if quiere.length() > 0.5 else 0.75))
	var y := sube * (SUBE if sube > 0.0 else BAJA)
	# Cerca del suelo baja despacio: así posarlo es fácil
	var a := alto()
	if y < 0.0:
		y *= clampf(0.22 + a / 22.0, 0.0, 1.0)
	# Delante viene una loma: sube solo
	if plano.length() > 5.0 and motor > 0.0:
		for s: float in [0.4, 1.0, 1.8, 3.0, 4.5]:
			var falta := piso(global_position + plano * s) + LIBRA - global_position.y
			if falta > 0.0 and (sube >= 0.0 or s < 1.5):
				y = maxf(y, minf(20.0, falta / s * 1.15))
	if a > ALTO_TOPE:
		y = minf(y, 0.0)
	if motor <= 0.0:
		y = -PLANEA if a > 9.0 else -POSA + 0.6 - (1.6 if plano.length() > 14.0 else 0.0)
	mover_a(Vector3(plano.x, lerpf(vel.y, y, 1.0 - exp(-2.4 * delta)), plano.z), gira / maxf(delta, 0.001), delta)
	return gira


## Lo lleva otro hacia ese punto, a tantos metros del suelo; con 0, se posa ahí. `mira`: a quién le pone la puerta derecha; si no, la nariz
## va por delante.
func llevar_a(p: Vector3, a_lo_alto: float, rapido: float, delta: float, mira := Vector3.INF) -> void:
	rotor = 1.0
	if not vuela:
		return
	var aqui := global_position
	var falta := Vector3(p.x - aqui.x, 0, p.z - aqui.z)
	var quiere := falta.normalized() * minf(rapido, falta.length() * 0.55)
	var plano := Vector3(vel.x, 0, vel.z).move_toward(quiere, 6.0 * delta)
	var y := piso() + a_lo_alto
	if a_lo_alto > 1.0:
		for s: float in [1.5, 3.5]:
			y = maxf(y, piso(aqui + plano * s) + minf(a_lo_alto, 26.0))
	var v := clampf((y - aqui.y) * 0.7, -5.0, 9.0)
	if a_lo_alto < 1.0:
		v = -minf(4.0, 1.4 + alto() * 0.25) if falta.length() < 7.0 else maxf(v, -alto() + 16.0) * 0.3
	var hacia := falta if mira == Vector3.INF else mira - aqui
	var gira := 0.0
	if Vector2(hacia.x, hacia.z).length() > 3.0:
		var a := atan2(-hacia.x, -hacia.z) + (PI * 0.5 if mira != Vector3.INF else 0.0)
		gira = clampf(angle_difference(_rumbo, a) * 1.4, -0.9, 0.9)
	_rumbo = wrapf(_rumbo + gira * delta, -PI, PI)
	mover_a(Vector3(plano.x, lerpf(vel.y, v, 1.0 - exp(-2.0 * delta)), plano.z), gira, delta)
	choque = 0.0


## Un sitio llano y sin nada encima, a esos metros de un punto y del lado desde donde viene.
static func claro(juego_: Principal, donde: Vector3, viene: Vector3, lejos: float) -> Vector3:
	var espacio := juego_.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 6.5
	q.shape = bola
	q.collision_mask = 1
	var base := atan2(viene.z - donde.z, viene.x - donde.x)
	var borde: float = juego_.mundo.limite - 24.0
	for k in 52:
		var a := base + (0.24 * ceilf((k % 26) / 2.0)) * (1.0 if k % 2 == 0 else -1.0)
		var p := donde + Vector3(cos(a), 0, sin(a)) * (lejos + 12.0 * (k % 3) + (30.0 if k >= 26 else 0.0))
		if absf(p.x) > borde or absf(p.z) > borde:
			continue
		var y := juego_.mundo.altura(p.x, p.z)
		if juego_.mundo.nivel_del_agua(p.x, p.z) > y:
			continue
		var llano := true
		for lado: Vector3 in [Vector3(6, 0, 0), Vector3(-6, 0, 0), Vector3(0, 0, 6), Vector3(0, 0, -6)]:
			llano = llano and absf(juego_.mundo.altura(p.x + lado.x, p.z + lado.z) - y) < 1.5
		q.transform = Transform3D(Basis(), Vector3(p.x, y + 8.6, p.z))
		if llano and espacio.intersect_shape(q, 1).is_empty():
			return Vector3(p.x, y, p.z)
	return Vector3.INF


## Sin nadie a los mandos: cae dando vueltas.
func caer_solo(delta: float) -> void:
	if destruida:
		return
	_suelta_giro = minf(_suelta_giro + delta * 1.3, 3.4)
	_rumbo = wrapf(_rumbo + _suelta_giro * delta, -PI, PI)
	mover_a(Vector3(vel.x * (1.0 - 0.2 * delta), maxf(vel.y - 6.5 * delta, -26.0), vel.z * (1.0 - 0.2 * delta)), _suelta_giro, delta)
	if not vuela and not destruida:
		reventar()                                      # cayó desde muy bajo: igual se acaba


## Ya no está, de una partida guardada.
func perder() -> void:
	destruida = true
	motor = 0.0
	vuela = false
	visible = false
	marcha = Marcha.PARADA
	_cuerpo.collision_layer = 0
	_humo.emitting = false
	_mancha.visible = false
	heli._voz.stop()
	set_process(false)


## Un paso con esa velocidad: choca, se posa o sigue.
func mover_a(nueva: Vector3, gira: float, delta: float) -> void:
	vel = nueva
	var paso := vel * delta
	var golpe := _toca(paso)
	if not golpe.is_empty():
		choque = vel.length()
		vel = (golpe.normal as Vector3) * 3.0
		paso = vel * delta
		if choque > 22.0:
			reventar()
			return
	var p := global_position + paso
	var lejos: float = juego.mundo.limite - 6.0
	p.x = clampf(p.x, -lejos, lejos)
	p.z = clampf(p.z, -lejos, lejos) if Abierto.puesto else clampf(p.z, -Jugador.LIMITE + 6.0, TerrenoDatos.SUR - 96.0)
	rapidez = Vector2(vel.x, vel.z).length()
	if p.y <= piso(p) + 0.03 and vel.y <= 0.0:
		_posarse(p)
		return
	global_position = p
	var frente := -vel.dot(Vector3(sin(_rumbo), 0, cos(_rumbo)))
	_cabecea = lerpf(_cabecea, -clampf(frente / (ficha().maneja as float), -0.6, 1.0) * 0.26, 1.0 - exp(-3.0 * delta))
	_alabea = lerpf(_alabea, clampf(gira * rapidez * 0.018, -0.45, 0.45), 1.0 - exp(-3.0 * delta))
	global_basis = Basis.from_euler(Vector3(_cabecea, _rumbo, _alabea))
	_girar_el_rotor(delta)


## Casas, rocas, árboles y antenas: el fuselaje y hasta donde llegan las palas.
func _toca(paso: Vector3) -> Dictionary:
	if paso.length() < 0.001:
		return {}
	var espacio := get_world_3d().direct_space_state
	var va := paso.normalized()
	var lado := Vector3(-va.z, 0, va.x).normalized() if absf(va.y) < 0.95 else Vector3.RIGHT
	for d: Array in [[1.6, 0.0, 4.6], [3.9, 0.0, 7.2], [3.9, -5.2, 5.0], [3.9, 5.2, 5.0]]:
		var de := global_position + Vector3(0, d[0], 0) + lado * (d[1] as float)
		var q := PhysicsRayQueryParameters3D.create(de, de + va * (paso.length() + (d[2] as float) * (1.0 if absf(va.y) < 0.7 else 0.1)), 1)
		q.exclude = [_cuerpo.get_rid()]
		var g := espacio.intersect_ray(q)
		# El suelo no cuenta: de eso se ocupa la altura
		if not g.is_empty() and absf((g.position as Vector3).y - juego.mundo.altura(g.position.x, g.position.z)) > 0.6:
			return g
	return {}


func _posarse(p: Vector3) -> void:
	var cae := -vel.y
	var corre := rapidez
	var n := Vector3(juego.mundo.altura(p.x - 2.0, p.z) - juego.mundo.altura(p.x + 2.0, p.z), 4.0, juego.mundo.altura(p.x, p.z - 2.0) - juego.mundo.altura(p.x, p.z + 2.0)).normalized()
	var ladera := tan(acos(clampf(n.y, 0.0, 1.0)))
	vel = Vector3.ZERO
	rapidez = 0.0
	vuela = false
	_cabecea = 0.0
	_alabea = 0.0
	if cae > REVIENTA or corre > 26.0 or juego.mundo.nivel_del_agua(p.x, p.z) > juego.mundo.altura(p.x, p.z) + 0.8:
		global_position = p
		reventar()
		return
	_apoyar(p, Vector3(-sin(_rumbo), 0, -cos(_rumbo)))
	var duele := maxf(0.0, cae - POSA) * 1.6 + maxf(0.0, corre - 9.0) * 0.5 + (6.0 if ladera > PENDIENTE else 0.0)
	if duele > 0.5:
		choque = 8.0 + duele
		juego.sonar(&"golpe", -3.0, 0.6)
	elif contigo:
		juego.hud.avisar("En tierra", Colores.VERDE, 1.5)


func reventar() -> void:
	if destruida:
		return
	perder()
	rapidez = 0.0
	juego.estallar(global_position + Vector3(0, 1.0, 0), 9.0, true)
	cayo_en.emit(global_position)


func libre() -> bool:
	return not destruida and not vuela and super()


## El piloto, tras los vidrios de adelante, o el motor, sobre el techo.
func recibir_bala(punto: Vector3, fuerza: float) -> bool:
	if tripulado and motor > 0.0 and to_local(punto).distance_to(Vector3(0, 2.15, -3.4)) < 1.25:
		motor = 0.0
		_humo.emitting = true
		return true
	return super(punto, fuerza * (0.5 if tripulado else 0.34))


func al_motor(punto: Vector3) -> bool:
	return to_local(punto).distance_to(Vector3(0, 2.95, 0.6)) < 1.9


func _girar_el_rotor(delta: float) -> void:
	if rotor < 0.02:
		heli._polvo.emitting = false
		return
	heli.girar(delta * rotor, piso())
	heli._polvo.emitting = rotor > 0.7 and alto() < 14.0
	_sombrear()


func _sombrear() -> void:
	var p := global_position
	_mancha.global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y) * Basis.from_scale(Vector3(5.5, 1, 15.0)), Vector3(p.x, piso() + 0.08, p.z) + Basis(Vector3.UP, global_rotation.y) * Vector3(0, 0, 2.5))
	_mancha.visible = alto() < 60.0


func _oir(delta: float) -> void:
	if not contigo and not tripulado:
		rotor = move_toward(rotor, 0.0, delta / 9.0)
		_girar_el_rotor(delta)
	if rotor < 0.02:
		if heli._voz.playing:
			heli._voz.stop()
		return
	if not heli._voz.playing:
		heli._voz.play()
	heli.oir(juego.jugador.global_position, delta)
	heli._voz.volume_db = minf(heli._voz.volume_db, -9.0 if contigo else 0.0) + (linear_to_db(maxf(rotor, 0.02)) if rotor < 1.0 else 0.0) * 0.2
	heli._voz.pitch_scale = lerpf(0.55, 1.0 + 0.05 * clampf(vel.y / SUBE, -1.0, 1.0), rotor)
	if contigo and motor < 0.4 and not _avisado:
		_avisado = true
		_humo.emitting = true
		juego.hud.avisar("El motor está dañado: aterriza pronto", Hud.LED, 4.0)


func detallar(_alto: float, a_la_vista: bool) -> void:
	heli.visible = a_la_vista or contigo or global_position.distance_to(juego.jugador.global_position) < 40.0


func arreglar() -> void:
	super()
	_avisado = false


func dejar_como(donde: Array, queda: float, en_el_suelo: bool) -> void:
	super(donde, queda, en_el_suelo)
	_rumbo = global_rotation.y
	vuela = false
	_sombrear()
