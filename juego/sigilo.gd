class_name Sigilo
extends RefCounted
## Neutralizar por la espalda, en primera persona. Pide estar cerca, en el mismo piso, a su espalda, mirándolo y agachado o andando despacio, y que él no
## esté peleando. Mientras dura, él no puede tirar ni avisar y tú no te mueves ni disparas. Hace un poco de ruido: más sobre vidrio o cascajo.
## Si te dan a la mitad, se corta: recuperas el control y él queda alerta. Sin sangre.

const LEJOS := 2.0                         ## metros en el plano, con un cuchillo normal; los filos largos llegan un poco más
const ALTURA := 1.2                        ## así no sale el botón con el del piso de arriba
const ESPALDA := -0.5                      ## 120° a su espalda
const MIRANDO := 0.35
const DESPACIO := 1.9                      ## de pie, andando así o menos
const TARDA := 1.4
const TARDA_JEFE := 2.0                    ## a un jefe también lo neutraliza, pero cuesta más
const RUIDO := 3.5                         ## metros a los que lo oyen los demás
const FUERTE := 1.7                        ## por cuánto, sobre vidrio o cascajo
const CAE_EN := 0.80                       ## en qué parte de la animación cae

var juego: Principal
var quien: Guardia
var tiempo := 0.0
var dura := TARDA
var _postura := 0
var _cayo := false


func _init(de: Principal) -> void:
	juego = de


func activo() -> bool:
	return quien != null


## De 0 a 1.
func parte() -> float:
	return clampf(tiempo / dura, 0.0, 1.0) if activo() else 0.0


## A quién podrías neutralizar ahora mismo, o nadie.
func objetivo() -> Guardia:
	var j := juego.jugador
	if activo() or juego.inventario.filo.objetos.is_empty() or j.con_lente() or j.a_bordo != null or j.saltando:
		return null
	if j.postura == Jugador.Postura.DE_PIE and Vector2(j.velocity.x, j.velocity.z).length() > DESPACIO:
		return null
	var llega := maxf(LEJOS, minf(2.6, Armeria.ARMAS[juego.inventario.filo.objetos[0].id].alcance))
	var yo := j.global_position
	var miro := Vector2(-sin(j.guinada), -cos(j.guinada))
	var mejor: Guardia = null
	var cerca := INF
	for g in juego.patrullas.guardias:
		if not g.en_pie or g.a_bordo != null or not g.visible or g.estado in [Guardia.Estado.ALERTA, Guardia.Estado.CUBRE]:
			continue
		var va := g.global_position - yo
		var d := Vector2(va.x, va.z)
		var largo := d.length()
		if largo > llega or largo < 0.1 or largo >= cerca or absf(va.y) > ALTURA:
			continue
		d /= largo
		var frente := Vector2(-g.global_basis.z.x, -g.global_basis.z.z).normalized()
		if frente.dot(-d) > ESPALDA or miro.dot(d) < MIRANDO:
			continue
		mejor = g
		cerca = largo
	# Que no haya una pared de por medio
	if mejor != null and not juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(yo + Vector3(0, 1.0, 0), mejor.global_position + Vector3(0, 1.0, 0), 1)).is_empty():
		return null
	return mejor


func empezar() -> bool:
	var g := objetivo()
	if g == null or juego.recarga > 0.0:
		return false
	quien = g
	tiempo = 0.0
	_cayo = false
	dura = TARDA_JEFE if g.es_jefe else TARDA
	g.sujetar()
	var j := juego.jugador
	_postura = j.postura
	j.postura = Jugador.Postura.DE_PIE
	j.apuntando = false
	j.ladeo = 0.0
	j.a_la_fuerza = true
	juego.hud.carrera = false
	juego.cancelar_recarga()
	j.en_mano.derribar(juego.inventario.filo.objetos[0].id, dura)
	juego.sonar(&"pano", -13.0, 0.9)
	_hacer_ruido()
	return true


## Lo oyen los que están pegados y en el mismo piso, menos él. Van a ver qué fue.
func _hacer_ruido() -> void:
	var r := radio()
	for g in juego.patrullas.guardias:
		var d := g.global_position - quien.global_position
		if g != quien and Vector2(d.x, d.z).length() <= r and absf(d.y) < 2.6:
			g.oir_tiro(quien.global_position, 0.6, 62.0)


func radio() -> float:
	return RUIDO * (FUERTE if juego._que_pisas() != &"" else 1.0)


func avanzar(delta: float) -> void:
	if not activo():
		return
	if not is_instance_valid(quien) or (not quien.en_pie and not _cayo):
		_soltar()                         # lo bajó otro mientras tanto
		return
	tiempo += delta
	var j := juego.jugador
	if not _cayo:
		# Te pegas a su espalda y lo miras
		var frente := -quien.global_basis.z
		var sitio := quien.global_position - Vector3(frente.x, 0, frente.z).normalized() * 0.80
		var va := sitio - j.global_position
		va.y = 0.0
		j.move_and_collide(va.limit_length(2.6 * delta))
		var cara := quien.global_position - j.global_position
		j.guinada = lerp_angle(j.guinada, atan2(-cara.x, -cara.z), 1.0 - exp(-11.0 * delta))
		j.cabeceo = lerpf(j.cabeceo, -0.16, 1.0 - exp(-9.0 * delta))
		quien.vencer(smoothstep(0.18, 0.75, parte()))
		if parte() >= CAE_EN:
			_cayo = true
			juego.al_neutralizar(quien)
	if tiempo >= dura:
		_soltar()


## Te dieron: lo sueltas y se da vuelta.
func cancelar() -> void:
	if not activo():
		return
	if is_instance_valid(quien) and quien.en_pie:
		quien.soltar(juego.jugador.global_position)
		juego.hud.avisar("Se te soltó", Hud.LED, 2.5)
	_soltar()


func _soltar() -> void:
	quien = null
	var j := juego.jugador
	j.a_la_fuerza = false
	j.postura = _postura as Jugador.Postura
	j.en_mano.terminar_derribo()
