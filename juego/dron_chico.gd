class_name DronChico
extends Dron
## Tu dron de mochila: cuatro hélices y una cámara, sin armas. Sale de donde estás, vuela bajo y cerca, y lo llevas tú con la palanca. Usa la
## misma pantalla del avión. Lo que tiene en contra: poca batería, no vuela con lluvia fuerte, y si pasa cerca de ellos le tiran.

const BATERIA := 120.0
const CARGA := 0.55                       ## lo que recupera por segundo, guardado
const ALCANCE := 450.0                    ## metros desde ti
const SUBE_HASTA := 60.0
const BAJA_HASTA := 1.6
const RAPIDO := 12.0
const LE_TIRAN := 48.0                    ## metros desde los que un enemigo le acierta
const LO_OYEN := 70.0
const ACERCA: Array[float] = [1.0, 2.0, 4.0]

var lugar := Vector3.ZERO
var va := Vector3.ZERO                    ## cómo se mueve
var mira_a := Vector2.ZERO                ## guiñada y cabeceo de la cámara
var palanca := Vector2.ZERO
var sube := 0.0                           ## -1 baja, 1 sube
var peligro := 0.0                        ## de 0 a 1: cuánto le falta para que lo derriben
var _sale := 0.0                          ## los primeros segundos sube solo
var _lejos := 0.0
var _oyeron := {}
var _voz := AudioStreamPlayer.new()


## Donde tiene sentido: donde hay avión y en el campo de tiro, para aprender.
static func sirve(op: StringName) -> bool:
	return op == &"practica" or Dron.disponible(op)


func dura() -> float:
	return BATERIA


func zooms() -> Array[float]:
	return ACERCA


func titulo() -> String:
	return "DRON PEQUEÑO · %d m DE ALTO" % roundi(lugar.y - juego.mundo.altura(lugar.x, lugar.z))


func lo_llevas() -> bool:
	return juego.inventario.cuantos(&"dron_chico") > 0


func colocar(de: Principal, pantalla: Node) -> void:
	optica = Optica.OPTICO
	paso = 0
	bateria = BATERIA
	super(de, pantalla)
	camara.near = 0.12
	_voz.stream = Vigia.zumbido()
	_voz.bus = &"Ambiente"
	_voz.volume_db = -19.0
	add_child(_voz)


func _hacer_avion() -> void:
	_torreta = Node3D.new()
	_avion.add_child(_torreta)
	_helice = Vigia.modelo(_avion, 0.8, Color("6a6f68"))[0]
	_avion.visible = false


func avanzar(delta: float) -> void:
	if not mirando:
		bateria = minf(BATERIA, bateria + delta * CARGA)
		return
	if juego.en_escena() or juego.vida.abatido() or juego.jugador.a_bordo != null:
		mirar(false)
		return
	bateria = maxf(0.0, bateria - delta)
	if bateria <= 0.0:
		mirar(false)
		juego.hud.avisar("Sin batería: el dron volvió solo", Hud.AMBAR, 4.0)
		return
	if bateria < BATERIA * 0.2 and not _aviso:
		_aviso = true
		juego.sonar(&"clic", -10.0, 0.6)
	_enlace = move_toward(_enlace, clampf(1.0 - (_lejos - ALCANCE * 0.85) / (ALCANCE * 0.2), 0.35, 1.0), delta * 2.6)
	_pilotar(delta)
	_apuntar_la_camara()
	_sostener(delta)
	_que_no_lo_oigan(delta)
	if mirando:
		_pintar(delta)


func _volar(_delta: float) -> void:
	pass


## La palanca lo lleva hacia donde mira la cámara; frena solo al soltarla y no atraviesa nada.
func _pilotar(delta: float) -> void:
	_sale = maxf(0.0, _sale - delta)
	var rumbo_ := Basis(Vector3.UP, mira_a.x)
	var quiere := rumbo_ * Vector3(palanca.x, 0, palanca.y) * RAPIDO
	quiere.y = 5.0 if _sale > 0.0 else sube * 5.0
	va = va.lerp(quiere, 1.0 - exp(-2.6 * delta)) + juego.clima.viento() * 0.04 * delta
	var paso_ := va * delta
	if paso_.length() > 0.001:
		var golpe := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(lugar, lugar + paso_ + paso_.normalized() * 0.5, 1))
		if not golpe.is_empty():
			va = va.slide(golpe.normal) * 0.4
			paso_ = Vector3.ZERO
	lugar += paso_
	var yo := juego.jugador.global_position
	var de_ti := Vector2(lugar.x - yo.x, lugar.z - yo.z)
	_lejos = de_ti.length()
	if _lejos > ALCANCE:
		de_ti = de_ti.limit_length(ALCANCE)
		lugar.x = yo.x + de_ti.x
		lugar.z = yo.z + de_ti.y
	var piso := juego.mundo.altura(lugar.x, lugar.z)
	lugar.y = clampf(lugar.y, piso + BAJA_HASTA, piso + SUBE_HASTA)
	_avion.position = lugar
	_voz.pitch_scale = lerpf(_voz.pitch_scale, 1.0 + 0.12 * va.length() / RAPIDO + 0.08 * maxf(0.0, sube), 1.0 - exp(-5.0 * delta))


func _apuntar_la_camara() -> void:
	camara.global_transform = Transform3D(Basis.from_euler(Vector3(mira_a.y, mira_a.x, -va.dot(Basis(Vector3.UP, mira_a.x).x) * 0.008)), lugar + Vector3(0, -0.1, 0))
	camara.fov = 62.0 / aumento()
	camara.set_cull_mask_value(Guardia.CAPA_HAZ, optica != Optica.TERMICO)


func mover(px: Vector2, alto: float) -> void:
	var por := deg_to_rad(camara.fov) / maxf(alto, 1.0) * 1.15
	mira_a = Vector2(wrapf(mira_a.x - px.x * por, -PI, PI), clampf(mira_a.y - px.y * por, -1.50, 0.35))


## Lo que mira: dónde toca el suelo el centro de la imagen.
func punto() -> Vector3:
	var p := camara.global_position
	var hacia := -camara.global_basis.z * 6.0
	for k in 160:
		p += hacia
		if p.y < juego.mundo.altura(p.x, p.z):
			return p
	return p


func metros_al_punto() -> int:
	return roundi(_lejos)


func por_que_no() -> String:
	var j := juego.jugador
	if not lo_llevas():
		return "No llevas el dron pequeño: está en la tienda, en equipo táctico"
	if bateria < 15.0:
		return "El dron se está cargando: %d s" % ceili((15.0 - bateria) / CARGA)
	if juego.clima.agua() > 0.75 or juego.clima.viento().length() > Vigia.VIENTO + 2.0:
		return "Con este tiempo no vuela"
	if juego.bajo_techo() > 0.5:
		return "Sal de bajo techo para lanzarlo"
	if juego.nado.en_agua():
		return "En el agua no puedes lanzar el dron"
	if j.a_bordo != null or not j.is_on_floor() or juego.arrastre.activo():
		return "Detente para lanzar el dron"
	return ""


func mirar(si: bool) -> void:
	if si and not mirando and por_que_no() == "":
		var j := juego.jugador
		lugar = j.ojos() + Basis(Vector3.UP, j.guinada) * Vector3(0, 0.1, -0.8)
		va = Vector3.ZERO
		mira_a = Vector2(j.guinada, -0.25)
		palanca = Vector2.ZERO
		sube = 0.0
		_sale = 2.2
		_lejos = 0.0
		peligro = 0.0
		_oyeron.clear()
	super(si)
	if mirando:
		_voz.play()
	else:
		_voz.stop()


## Los de abajo lo oyen y miran hacia él; si te ven el dron de cerca y nada lo tapa, le tiran.
func _que_no_lo_oigan(delta: float) -> void:
	_reloj_tiro -= delta
	if _reloj_tiro > 0.0:
		return
	_reloj_tiro = 0.25
	var le_dan := 0.0
	for g in juego.patrullas.guardias:
		if not g.en_pie or g.sujeto or g.a_bordo != null:
			continue
		var d := g.global_position.distance_to(lugar)
		if d < LO_OYEN and not _oyeron.has(g):
			_oyeron[g] = true
			g.sospechar_de(Vector3(lugar.x, juego.mundo.altura(lugar.x, lugar.z), lugar.z), 42.0)
		if d < LE_TIRAN and not g.estado in [Guardia.Estado.CUBRE, Guardia.Estado.HUYE] and g.hay_linea(lugar):
			le_dan = maxf(le_dan, 1.0 - d / LE_TIRAN * 0.7)
			if randf() < 0.30:
				juego.sonar_en(&"disparo", g.ojos(), -12.0 - d / 20.0, 1.35)
				g.gastadas += 1
	var antes := peligro
	peligro = clampf(peligro + (le_dan * 0.09 if le_dan > 0.0 else -0.03), 0.0, 1.0)
	if antes < 0.12 and peligro >= 0.12:
		juego.sonar(&"alerta", -12.0, 1.3)
	if peligro >= 1.0:
		_perder()


var _reloj_tiro := 0.0


func _perder() -> void:
	mirar(false)
	for o in juego.inventario.todo():
		if o.id == &"dron_chico":
			juego.inventario.contenedor_de(o).quitar(o)
			break
	bateria = BATERIA
	juego.hud.avisar("Te derribaron el dron pequeño", Hud.LED, 5.0)
