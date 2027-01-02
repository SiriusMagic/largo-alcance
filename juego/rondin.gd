class_name Rondin
extends Node3D
## El helicóptero de ellos, solo en el territorio abierto: uno. Da una vuelta larga entre los puestos y se lo oye venir desde lejos. Si te
## ve, da vueltas a tu alrededor mientras uno tira desde la puerta; si te descubren abajo, trae a cuatro y los deja cerca. Cae si le rompen
## el motor o le dan al piloto.

enum Hace { RONDA, RODEA, TRAE, DEJA, CAE, FUERA }

const ALTO := 62.0
const SE_OYE := 620.0
const VE := 190.0                         ## hasta dónde distingue a alguien de pie
const TARDA := 3.0
const RODEA_ := 42.0                      ## segundos que se queda sobre ti
const LEJOS := 78.0                       ## a cuántos metros te rodea
const OTRA_VEZ := 210.0                   ## segundos hasta poder traer más gente
const TRAE_ := 4
const DEJA_A := 120.0                     ## metros de ti a los que los baja
const VUELTA: Array[StringName] = [&"campamento", &"fuerte", &"antena", &"huertos", &"antena", &"fuerte", &"molino", &"caserio", &"fuerte"]

var juego: Principal
var nave: Aeronave
var artillero: Guardia
var hace := Hace.RONDA
var ve := 0.0
var te_mira := false
var _i := 0
var _t := 0.0
var _reloj := 0.0
var _queda := 0.0
var _trajo := -OTRA_VEZ
var _sin_verte := 0.0
var _ultimo := Vector3.ZERO
var _claro := Vector3.INF
var _bajan := 0
var _rafaga := 0
var _gatillo := 2.0
var _dicho := -200.0
var _giro := 0.0


func _ready() -> void:
	nave = Aeronave.new()
	nave.juego = juego
	nave.clase = &"helicoptero"
	nave.suelta = true
	nave.tripulado = true
	var p := Abierto.donde(VUELTA[0])
	nave.position = Vector3(p.x, juego.mundo.altura(p.x, p.y), p.y)
	add_child(nave)
	nave.vuela = true
	nave.rotor = 1.0
	nave.global_position.y += ALTO
	nave.cayo_en.connect(func(_donde: Vector3) -> void: _se_estrello())
	artillero = juego.patrullas._nuevo(PackedVector2Array([p, p + Vector2(3, 3)]), 301)
	artillero.refuerzo = true
	artillero.a_bordo = nave
	juego.patrullas.add_child(artillero)
	nave.tropa = [artillero]
	nave._bajan = 1


func vivo() -> bool:
	return not hace in [Hace.CAE, Hace.FUERA]


func quitar() -> void:
	hace = Hace.FUERA
	juego.patrullas.guardias.erase(artillero)
	artillero.queue_free()
	nave.perder()


# --- Cada cuadro ----------------------------------------------------------------------------------------

func avanzar(delta: float) -> void:
	if hace == Hace.FUERA:
		return
	_t += delta
	var yo := juego.jugador.global_position
	var d := nave.global_position.distance_to(yo)
	if hace != Hace.CAE and nave.motor <= 0.0:
		_le_dieron()
	match hace:
		Hace.CAE:
			_caer(delta)
			return
		Hace.RONDA:
			var p := Abierto.donde(VUELTA[_i])
			nave.llevar_a(Vector3(p.x, 0, p.y), ALTO, 24.0, delta)
			if Vector2(nave.global_position.x - p.x, nave.global_position.z - p.y).length() < 60.0:
				_i = (_i + 1) % VUELTA.size()
			_mirar(delta, d)
			if ve >= 1.0:
				_rodear()
		Hace.RODEA:
			_queda -= delta
			_giro += delta * 0.19
			nave.llevar_a(_ultimo + Vector3(cos(_giro), 0, sin(_giro)) * LEJOS, 42.0, 17.0, delta, yo)
			_mirar(delta, d)
			_tirar(delta, d)
			if te_mira:
				_sin_verte = 0.0
			else:
				_sin_verte += delta
			if _queda <= 0.0 or _sin_verte > 16.0:
				hace = Hace.RONDA
				ve = 0.0
				juego.hud.avisar("El helicóptero de ellos se aleja", Hud.LETRA, 3.0)
		Hace.TRAE:
			nave.llevar_a(_claro, 30.0 if nave.global_position.distance_to(_claro) > 90.0 else 0.0, 30.0 if nave.global_position.distance_to(_claro) > 160.0 else 9.0, delta)
			if not nave.vuela:
				hace = Hace.DEJA
				_queda = 0.8
		Hace.DEJA:
			nave._girar_el_rotor(delta)
			_queda -= delta
			if _queda <= 0.0 and _bajan < TRAE_:
				_bajar_uno()
				_queda = 0.7
			elif _queda <= -1.2:
				nave.vuela = true
				nave.vel = Vector3(0, 2, 0)
				hace = Hace.RONDA
				ve = 0.0
	_llevar(delta, yo)
	if d < SE_OYE and _t - _dicho > 120.0 and not juego.en_escena():
		juego.hud.avisar("Se oye un helicóptero, y no es de los tuyos", Hud.AMBAR, 5.0)
	if d < SE_OYE * 1.1:
		_dicho = _t


func _llevar(delta: float, yo: Vector3) -> void:
	if not is_instance_valid(artillero) or artillero.a_bordo != nave:
		return
	if not artillero.en_pie:
		if _bajan >= 0 and not artillero.has_meta(&"cayo"):
			artillero.set_meta(&"cayo", true)
			artillero.visible = false                   # queda adentro, tirado en el piso
		return
	var puerta := nave.global_transform * Vector3(1.05, 0.92, -0.62)
	var va := yo - puerta
	var rumbo := atan2(-va.x, -va.z) if hace == Hace.RODEA else nave.global_rotation.y - PI * 0.5
	artillero.viajar(puerta, rumbo, false, delta)
	nave.alumbrar(juego.campana.es_noche() or juego.de_noche(), nave.global_position.distance_to(yo) < 260.0)


# --- Verte y tirar --------------------------------------------------------------------------------------

func _mirar(delta: float, d: float) -> void:
	_reloj += delta
	if _reloj < 0.25:
		return
	var paso := _reloj
	_reloj = 0.0
	var lejos := Vigia.distingue(juego, VE) * (1.3 if hace == Hace.RODEA else 1.0) * (1.25 if juego.jugador.a_bordo != null else 1.0)
	te_mira = false
	if d < lejos and not juego.en_escena():
		var ojo := juego.jugador.ojos()
		var de := nave.global_transform * Vector3(0, -0.4, -4.0)
		var q := PhysicsRayQueryParameters3D.create(de, ojo, 1)
		q.exclude = [nave._cuerpo.get_rid()]
		te_mira = not Nube.tapa(de, ojo) and get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	if te_mira:
		_ultimo = juego.jugador.global_position
		ve = minf(1.0, ve + paso / TARDA * (0.5 + 1.1 * (1.0 - d / lejos)))
	elif hace == Hace.RONDA:
		ve = maxf(0.0, ve - paso * 0.12)


func _rodear() -> void:
	hace = Hace.RODEA
	_queda = RODEA_
	_sin_verte = 0.0
	_gatillo = 3.0
	var va := nave.global_position - _ultimo
	_giro = atan2(va.z, va.x)
	juego.hud.avisar("El helicóptero te vio: cúbrete bajo techo o tírale al motor", Hud.LED, 5.0)
	juego.sonar(&"alerta", -9.0)
	for g in juego.patrullas.guardias:
		if g.en_pie and g.a_bordo == null and not g.es_jefe and g.global_position.distance_to(_ultimo) < 200.0:
			g.acudir(_ultimo)


## Ráfagas desde la puerta: casi todas pegan cerca, alguna te alcanza.
func _tirar(delta: float, d: float) -> void:
	if not is_instance_valid(artillero) or not artillero.en_pie or not te_mira or d > 170.0:
		return
	_gatillo -= delta
	if _gatillo > 0.0:
		return
	if _rafaga <= 0:
		_rafaga = randi_range(4, 7)
	_rafaga -= 1
	_gatillo = 0.13 if _rafaga > 0 else randf_range(2.4, 3.8)
	var da := randf() < artillero.punteria(d) * 0.45
	artillero.tiro.emit(artillero, randf_range(10.0, 16.0) * (Dificultad.de("dano") as float) if da else 0.0, Vector3.INF)


# --- Traer gente ----------------------------------------------------------------------------------------

## Te descubrieron abajo: si está cerca y hace rato que no viene, trae a cuatro. Falso si no puede.
func llamar(donde: Vector3) -> bool:
	if hace != Hace.RONDA or _t - _trajo < OTRA_VEZ or nave.global_position.distance_to(donde) > 1600.0:
		return false
	if juego.patrullas.dormidos != null and juego.patrullas.dormidos.despiertos() > juego.patrullas.dormidos.tope() - 6:
		return false
	_claro = Aeronave.claro(juego, donde, nave.global_position, DEJA_A)
	if _claro == Vector3.INF:
		return false
	_trajo = _t
	_bajan = 0
	_ultimo = donde
	hace = Hace.TRAE
	juego.hud.avisar("Piden refuerzos: viene un helicóptero con %d" % TRAE_, Hud.LED, 5.0)
	return true


func _bajar_uno() -> void:
	var lado := 1.0 if _bajan % 2 == 0 else -1.0
	var p := nave.to_global(Vector3(lado * 2.6, 0, -0.5 + 0.8 * (_bajan / 2)))
	var g := juego.patrullas._nuevo(PackedVector2Array([Vector2(p.x, p.z), Vector2(p.x + lado * 14.0, p.z + 9.0), Vector2(p.x - 8.0, p.z + 16.0)]), 311 + _bajan + int(_t))
	g.refuerzo = true
	g.rol = &"lider" if _bajan == 0 else &"fusilero"
	juego.patrullas.add_child(g)
	g.global_position = Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)
	g.acudir(_ultimo)
	_bajan += 1


# --- Derribarlo -----------------------------------------------------------------------------------------

func _le_dieron() -> void:
	hace = Hace.CAE
	nave.vuela = true
	nave._humo.emitting = true
	_giro = 0.0
	juego.hud.avisar("¡Le diste! El helicóptero cae", Colores.VERDE, 5.0)


func _caer(delta: float) -> void:
	nave.caer_solo(delta)
	if not nave.destruida and is_instance_valid(artillero) and artillero.en_pie:
		artillero.viajar(nave.global_transform * Vector3(1.05, 0.92, -0.62), nave.global_rotation.y, true, delta)


func _se_estrello() -> void:
	hace = Hace.FUERA
	if is_instance_valid(artillero):
		if artillero.en_pie:
			artillero.caer()
		juego.patrullas.guardias.erase(artillero)
		artillero.queue_free()
	nave.tropa.clear()
	juego._a_mi_cuaderno(roundi(nave.global_position.distance_to(juego.jugador.global_position)), &"", Cuaderno.En.EXPLOSION)
	juego.hud.avisar("Helicóptero derribado", Colores.VERDE, 5.0)
