class_name Vigia
extends Node3D
## El dron chico de los talibanes: cuatro hélices y una cámara, sin armas. Da vueltas sobre su puesto. Primero se oye el zumbido; si te
## tiene a la vista un rato, avisa por radio a los de cerca y te sigue desde arriba. Se lo puede derribar, o esquivar bajo techo, entre matas
## o tapado. Con lluvia fuerte o mucho viento no sale.

enum Hace { RONDA, MIRA, SIGUE, CAE, EN_TIERRA, GUARDADO }

const ALTO := 34.0                        ## metros sobre el suelo
const ANDA := 9.0                         ## metros por segundo
const VE := 95.0                          ## hasta dónde distingue a alguien de pie
const DE_NOCHE := 0.55
const SE_OYE := 150.0                     ## metros a los que se siente el zumbido
const AVISA := 180.0                      ## los que se enteran cuando te ve
const TARDA := 3.2                        ## segundos teniéndote a medio camino de su alcance
const SIGUE := 25.0                       ## lo que te sigue sin volver a verte
const VIENTO := 11.0                      ## m/s con los que no vuela

## En el territorio abierto, uno en cada uno de estos puestos; en el valle, de día, uno sobre la aldea
const EN_EL_TERRITORIO: Array[StringName] = [&"antena", &"fuerte", &"deposito"]

var juego: Principal
var sitio := &""
var centro := Vector2.ZERO
var radio := 110.0
var hace := Hace.RONDA
var ve := 0.0                             ## de 0 a 1: cuánto le falta para avisar
var te_mira := false
var _angulo := 0.0
var _cae := Vector3.ZERO
var _giro := Vector3.ZERO
var _t := 0.0
var _cuadro := 0
var _sin_verte := 0.0
var _reloj := 0.0
var _oido := -99.0                        ## cuándo se dijo que se oye
var _otra := 0.0                          ## segundos hasta volver a avisar
var _ultimo := Vector3.ZERO
var _tapa := 0.0
var _cuerpo := Node3D.new()
var _helices: Array[Node3D] = []
var _luz: MeshInstance3D
var _choca := StaticBody3D.new()
var _voz := AudioStreamPlayer.new()
var _humo: CPUParticles3D


func _ready() -> void:
	_helices = modelo(_cuerpo, 1.5)          # tres cuartos de metro
	add_child(_cuerpo)
	_luz = MeshInstance3D.new()
	_luz.mesh = Molde.bola(0.035, 0.035, 0.035)
	_luz.material_override = Colores.mate(Color(1.0, 0.12, 0.06), true)
	_luz.position = Vector3(0, -0.02, 0.24)
	_cuerpo.add_child(_luz)
	var forma := CollisionShape3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 0.42                    # algo más que él: es chico y se mueve
	forma.shape = bola
	_choca.add_child(forma)
	_choca.collision_layer = Guardia.CAPA
	_choca.collision_mask = 0
	_choca.set_meta(&"vigia", self)
	add_child(_choca)
	_voz.stream = Vigia.zumbido()
	_voz.volume_db = -60.0
	_voz.bus = &"Ambiente"
	add_child(_voz)
	_angulo = randf() * TAU
	position = _en_la_ronda()


static func zumbido() -> AudioStreamWAV:
	var s := (load("res://sonidos/dron.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


## Cuatro brazos, cuatro hélices y una cámara colgada. Con tamaño 1, medio metro de punta a punta. Mira hacia -Z. Devuelve las hélices.
static func modelo(en: Node3D, tam: float, piel := Color("3a3d3e")) -> Array[Node3D]:
	var gris := Colores.liso(piel, 0.55, 0.1)
	var negro := Colores.liso(Color("151718"), 0.4, 0.2)
	var m := Molde.new()
	m.poner(Molde.bloque(Vector3(0.11, 0.062, 0.24) * tam, 4.0), gris)
	m.poner(Molde.bloque(Vector3(0.085, 0.030, 0.13) * tam, 4.0), negro, Transform3D(Basis(), Vector3(0, 0.040, 0.02) * tam))
	m.poner(Molde.bola(0.034 * tam, 0.034 * tam, 0.034 * tam), negro, Transform3D(Basis(), Vector3(0, -0.045, -0.105) * tam))
	m.poner(Molde.tubo([[0.0, 0.018 * tam, 0.018 * tam], [0.012 * tam, 0.016 * tam, 0.016 * tam]], 2.0, 12), Colores.liso(Color("2c4a63"), 0.08, 0.6), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, -0.045, -0.134) * tam))
	var helices: Array[Node3D] = []
	for k in 4:
		var x := -1.0 if k % 2 == 0 else 1.0
		var z := -1.0 if k < 2 else 1.0
		var punta := Vector3(x * 0.185, 0.018, z * 0.165) * tam
		var b := Molde.barra(Vector3(x * 0.045, 0.005, z * 0.085) * tam, punta, 0.013 * tam, 0.010 * tam, 8)
		m.poner(b[0], gris, b[1])
		m.poner(Molde.tubo([[-0.020 * tam, 0.019 * tam, 0.019 * tam], [0.022 * tam, 0.018 * tam, 0.018 * tam]], 2.0, 12), negro, Transform3D(Basis(), punta))
		if k >= 2:
			var pata := Molde.barra(punta, punta + Vector3(0, -0.085, 0.01) * tam, 0.007 * tam, 0.006 * tam, 6)
			m.poner(pata[0], negro, pata[1])
		var h := Node3D.new()
		h.position = punta + Vector3(0, 0.028, 0) * tam
		var p := Molde.new()
		for lado: float in [-1.0, 1.0]:
			p.poner(Molde.bloque(Vector3(0.115, 0.004, 0.018) * tam, 4.0), negro, Transform3D(Basis(Vector3.RIGHT, 0.22 * lado), Vector3(lado * 0.060, 0, 0) * tam))
		p.en(h)
		en.add_child(h)
		helices.append(h)
	m.en(en)
	return helices


func vivo() -> bool:
	return hace in [Hace.RONDA, Hace.MIRA, Hace.SIGUE, Hace.GUARDADO]


func en_el_aire() -> bool:
	return hace in [Hace.RONDA, Hace.MIRA, Hace.SIGUE]


func _piso(p: Vector3) -> float:
	return juego.mundo.altura(p.x, p.z)


func _en_la_ronda() -> Vector3:
	var p := Vector3(centro.x + cos(_angulo) * radio, 0, centro.y + sin(_angulo) * radio)
	p.y = _piso(p) + ALTO
	return p


## Si el tiempo lo deja volar.
func _hay_como() -> bool:
	return juego.clima.agua() < 0.75 and juego.clima.viento().length() < VIENTO and not juego.clima.cielo in [Clima.Cielo.ARENA, Clima.Cielo.VENTISCA]


# --- Cada cuadro ----------------------------------------------------------------------------------------

func avanzar(delta: float) -> void:
	_t += delta
	_cuadro += 1
	var yo := juego.jugador.global_position
	var d := global_position.distance_to(yo)
	if hace == Hace.EN_TIERRA:
		return
	if hace == Hace.CAE:
		_caer(delta)
		return
	var puede := _hay_como() and not (juego.encargo is Territorio and sitio in (juego.encargo as Territorio).limpios)
	if hace == Hace.GUARDADO:
		if puede and d > 200.0:
			_guardar(false)
		return
	if not puede:
		_guardar(true)
		return
	for h in _helices:
		h.rotate_y(delta * 47.0)
	if d > 900.0:
		_angulo = wrapf(_angulo + ANDA / radio * delta, 0.0, TAU)
		if _cuadro % 30 == 0:
			global_position = _en_la_ronda()
		_cuerpo.visible = false
		_voz.stop()
		return
	_mirar(delta, d)
	_volar(delta, yo, d)
	_oir(delta, d)
	_cuerpo.visible = true
	_luz.visible = fmod(_t, 1.0) < (0.5 if juego.campana.es_noche() or juego.de_noche() else 0.15)


func _guardar(si: bool) -> void:
	hace = Hace.GUARDADO if si else Hace.RONDA
	_cuerpo.visible = not si
	_choca.collision_layer = 0 if si else Guardia.CAPA
	_voz.stop()
	ve = 0.0
	te_mira = false
	if not si:
		global_position = _en_la_ronda()


func _volar(delta: float, yo: Vector3, d: float) -> void:
	var meta := global_position
	var rapido := ANDA
	match hace:
		Hace.RONDA:
			_angulo = wrapf(_angulo + ANDA / radio * delta, 0.0, TAU)
			meta = _en_la_ronda()
		Hace.MIRA:
			rapido = 0.0
		Hace.SIGUE:
			var va := Vector3(global_position.x - _ultimo.x, 0, global_position.z - _ultimo.z)
			meta = _ultimo + va.normalized() * 32.0
			rapido = 12.0
	meta.y = maxf(_piso(meta), _piso(global_position)) + ALTO * (1.0 if hace != Hace.SIGUE else 0.8)
	var antes := global_position
	global_position = antes.move_toward(meta, maxf(rapido, 1.5) * delta * 1.25) + Vector3(0, sin(_t * 1.7) * 0.15 * delta, 0)
	var iba := (global_position - antes) / maxf(delta, 0.001)
	var hacia := Vector3(iba.x, 0, iba.z)
	if hace != Hace.RONDA:
		hacia = yo - global_position
	if hacia.length() > 0.5:
		_cuerpo.rotation.y = lerp_angle(_cuerpo.rotation.y, atan2(-hacia.x, -hacia.z), 1.0 - exp(-3.0 * delta))
	_cuerpo.rotation.x = lerpf(_cuerpo.rotation.x, -clampf(Vector2(iba.x, iba.z).length() * 0.022, 0.0, 0.3), 1.0 - exp(-4.0 * delta))


## Cuánto alcanza a distinguirte ahora mismo.
func alcance() -> float:
	return Vigia.distingue(juego, VE)


## Lo mismo para cualquiera que mire desde arriba: `lejos_`, a cuánto distingue a alguien de pie en un día claro.
static func distingue(juego: Principal, lejos_: float) -> float:
	var j := juego.jugador
	if juego.nado.bajo_el_agua() or juego.bajo_techo() > 0.5:
		return 0.0
	var lejos: float = lejos_ * [1.0, 0.80, 0.62][j.postura] * j.se_nota * clampf(juego.clima.vista(), 0.3, 1.0) * (0.45 if j.entre_matas else 1.0) * (1.0 - j.pegado) * (Dificultad.de("vista") as float)
	if juego.campana.es_noche() or juego.de_noche():
		lejos *= DE_NOCHE
	if Vector2(j.velocity.x, j.velocity.z).length() > Jugador.CORRE_DESDE:
		lejos *= 1.25
	return minf(lejos, maxf(j.tope_oculto, 0.0)) if j.tope_oculto < 20.0 else lejos


func _mirar(delta: float, d: float) -> void:
	_otra = maxf(0.0, _otra - delta)
	_reloj += delta
	if _reloj < 0.2:
		return
	var paso := _reloj
	_reloj = 0.0
	var lejos := alcance() * (1.25 if hace == Hace.SIGUE else 1.0)
	te_mira = false
	if d < lejos and not juego.en_escena():
		var ojo := juego.jugador.ojos()
		te_mira = not Nube.tapa(global_position, ojo) and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position - Vector3(0, 0.5, 0), ojo, 1)).is_empty()
	if te_mira:
		_sin_verte = 0.0
		_ultimo = juego.jugador.global_position
		ve = minf(1.0, ve + paso / TARDA * (0.5 + 1.1 * (1.0 - d / lejos)))
	else:
		_sin_verte += paso
		ve = maxf(0.0, ve - paso * 0.14)
	match hace:
		Hace.RONDA:
			if ve > 0.22:
				hace = Hace.MIRA
				juego.hud.avisar("Un dron te está mirando: busca techo o túmbate entre las matas", Hud.AMBAR, 3.5)
				juego.sonar(&"clic_radio", -14.0, 1.4)
		Hace.MIRA:
			if ve >= 1.0:
				hace = Hace.SIGUE
				_avisar()
			elif ve <= 0.0:
				hace = Hace.RONDA
		Hace.SIGUE:
			if te_mira and _otra <= 0.0:
				_avisar()
			if _sin_verte > SIGUE:
				hace = Hace.RONDA
				ve = 0.0
				_angulo = atan2(global_position.z - centro.y, global_position.x - centro.x)
				if d < SE_OYE * 1.5:
					juego.hud.avisar("El dron te perdió", Colores.VERDE, 3.0)


## Por radio: todos los de cerca corren hacia donde te vio.
func _avisar() -> void:
	_otra = 14.0
	var p := juego.patrullas
	for g in p.guardias:
		if g.en_pie and g.a_bordo == null and not g.es_jefe and g.global_position.distance_to(_ultimo) < AVISA:
			g.acudir(_ultimo)
	if p.dormidos != null:
		p.dormidos.oyeron(_ultimo, AVISA * 1.3)
	if p.motorizadas != null:
		p.motorizadas.acudan(_ultimo)
	juego.hud.avisar("El dron te vio y avisó por radio", Hud.LED, 4.0)
	juego.sonar(&"alerta", -12.0, 1.1)


func _oir(delta: float, d: float) -> void:
	var meta := clampf(-13.0 - 22.0 * maxf(0.0, log(maxf(d, 12.0) / 12.0) / log(10.0)) - d / 30.0, -60.0, -10.0) if d < 320.0 else -60.0
	if _cuadro % 20 == 0:
		_tapa = 7.0 if juego.bajo_techo() > 0.5 else 0.0
	if meta <= -59.0 and _voz.volume_db < -55.0:
		_voz.stop()
		return
	if not _voz.playing:
		_voz.volume_db = -50.0
		_voz.play()
	_voz.volume_db = lerpf(_voz.volume_db, meta - _tapa, 1.0 - exp(-3.0 * delta))
	_voz.pitch_scale = 1.0 + 0.05 * sin(_t * 0.9) + (0.08 if hace == Hace.SIGUE else 0.0)
	if d < SE_OYE and hace == Hace.RONDA and _t - _oido > 90.0 and not juego.en_escena():
		juego.hud.avisar("Se oye un zumbido: hay un dron sobre la zona", Hud.AMBAR, 4.0)
	if d < SE_OYE * 1.2:
		_oido = _t


# --- Derribarlo -----------------------------------------------------------------------------------------

func dar() -> void:
	if not en_el_aire():
		return
	hace = Hace.CAE
	ve = 0.0
	te_mira = false
	_voz.stop()
	_choca.collision_layer = 0
	_luz.visible = false
	_cae = Vector3(randf_range(-2, 2), 0.5, randf_range(-2, 2))
	_giro = Vector3(randf_range(-5, 5), randf_range(4, 9), randf_range(-5, 5))
	_humo = CPUParticles3D.new()
	_humo.amount = 30
	_humo.lifetime = 2.4
	_humo.local_coords = false
	_humo.direction = Vector3.UP
	_humo.spread = 25.0
	_humo.gravity = juego.clima.viento() * 0.2 + Vector3(0, 0.5, 0)
	_humo.initial_velocity_max = 0.8
	_humo.scale_amount_min = 0.25
	_humo.scale_amount_max = 0.9
	_humo.mesh = Helicoptero.bruma(true)
	var tinte := Gradient.new()
	tinte.set_color(0, Color(0.16, 0.16, 0.17, 0.6))
	tinte.set_color(1, Color(0.16, 0.16, 0.17, 0.0))
	_humo.color_ramp = tinte
	add_child(_humo)


## Lo habías derribado antes de guardar.
func quitar() -> void:
	_guardar(true)
	hace = Hace.EN_TIERRA


func _caer(delta: float) -> void:
	_cae.y -= 9.8 * delta
	_cae.y = maxf(_cae.y, -24.0)
	global_position += _cae * delta
	_cuerpo.rotation += _giro * delta
	var piso := _piso(global_position)
	if global_position.y > piso + 0.06:
		return
	global_position.y = piso + 0.06
	_cuerpo.rotation = Vector3(0.35, _cuerpo.rotation.y, 2.6)
	hace = Hace.EN_TIERRA
	juego.sonar_en(&"golpe", global_position, -10.0 - global_position.distance_to(juego.jugador.global_position) / 12.0, 1.4)
	get_tree().create_timer(12.0, false).timeout.connect(func() -> void:
		if is_instance_valid(_humo):
			_humo.emitting = false)
