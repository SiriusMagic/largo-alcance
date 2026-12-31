class_name Exposicion
extends RefCounted
## Cuánta luz te cae encima y cuánto se te nota. De noche, estar a oscuras vale tanto como estar lejos. También el escondite en el suelo:
## acostado junto a escombros, arena o un caído, mantén ACOSTARSE y te tapas. Moverte, disparar o recargar te destapa.

const CADA := 0.2                         ## segundos entre una medida y otra: cada una tira un rayo o dos
const A_OSCURAS := 0.08
const ALCANZA := 2.4                      ## metros hasta aquello con lo que te tapas
const TARDA := {&"escombros": 0.9, &"cuerpo": 0.9, &"arena": 2.2, &"nieve": 2.2, &"hojarasca": 1.8}
const DICE := {&"escombros": "ENTRE ESCOMBROS", &"cuerpo": "JUNTO A UN CAÍDO", &"arena": "BAJO LA ARENA", &"nieve": "BAJO LA NIEVE", &"hojarasca": "BAJO LAS HOJAS"}
## A cuántos metros te descubren si estás quieto y tapado. Una patrulla pasa a 8 o 15 sin verte.
const TE_HALLAN := {&"escombros": 6.0, &"cuerpo": 5.5, &"arena": 7.5, &"nieve": 7.5, &"hojarasca": 7.0}

var juego: Principal
var luz := 1.0                            ## de 0 a 1
var con_bengala := false                  ## te alumbra una bengala y nada te hace sombra
var camuflaje := 0.0                      ## de 0 a 1: cuánto te ayuda lo que haces a que no te vean
var escondido := &""                      ## con qué te tapaste
var tapandose := 0.0                      ## de 0 a 1, mientras mantienes el botón
var hay_con_que := &""                    ## lo que tienes al lado para taparte
var _meta := 1.0
var _reloj := 0.0
var _fogonazo := 0.0
var _aviso := false


func disparaste() -> void:
	_fogonazo = 0.5 if not juego.cobijo.tapa_fogonazo else 0.06
	destaparse("Disparaste: ya saben dónde estás")


func avanzar(delta: float) -> void:
	_reloj -= delta
	_fogonazo = maxf(0.0, _fogonazo - delta)
	if _reloj <= 0.0:
		_reloj = CADA
		_meta = medir()
		hay_con_que = _con_que()
	luz = move_toward(luz, maxf(_meta, _fogonazo * 1.6), delta * 4.0)
	juego.jugador.luz = clampf(luz, 0.0, 1.0)
	_esconderse(delta)
	var j := juego.jugador
	var se_ve: float = Guardia.VISTA[j.postura] / Guardia.VISTA[0] * j.se_nota * j.delata * (0.5 if j.entre_matas else 1.0) * (1.0 - juego.cobijo.bono)
	if escondido != &"":
		se_ve = minf(se_ve, 0.05 + 0.10 * luz)
	if juego.nado.bajo_el_agua():
		se_ve = 0.05
	else:
		se_ve *= 1.0 - juego.nado.bono()
	camuflaje = clampf(1.0 - se_ve, 0.0, 0.99)


## La luz del lugar donde están tus ojos.
func medir() -> float:
	var ojo := juego.jugador.ojos()
	var noche := juego.campana.es_noche()
	var hay := A_OSCURAS
	if not noche:
		hay = lerpf(0.40, 1.0, clampf(Energia.sol(juego.campana.hora()) * 1.6, 0.0, 1.0)) * lerpf(1.0, 0.55, juego.bajo_techo()) * (0.6 if juego.cobijo.en == Cobijo.En.SOMBRA and juego.cobijo.tapa_fogonazo else 1.0)
	con_bengala = false
	var b := juego.patrullas.bengala
	if is_instance_valid(b) and b.alumbra(juego.jugador.global_position):
		# Con una pared o una roca en medio, quedas en su sombra
		con_bengala = _llega(b.global_position, ojo)
		hay = maxf(hay, clampf(b.fuerza(), 0.0, 1.0) * (0.95 if con_bengala else 0.22))
	if juego.linterna_puesta:
		hay = maxf(hay, 0.62)
	if juego._fogata != null:
		hay = maxf(hay, 0.85 * (1.0 - smoothstep(3.0, 16.0, juego._fogata.global_position.distance_to(ojo))))
	var carro := juego.patrullas.camioneta
	if noche and is_instance_valid(carro) and carro.marcha == Camioneta.Marcha.ANDA:
		hay = maxf(hay, _haz_en(carro.global_position + Vector3(0, 1.0, 0), -carro.global_basis.z, ojo, 60.0, 0.45))
	for g in juego.patrullas.guardias:
		if g.linterna and g.en_pie:
			hay = maxf(hay, _haz_en(g.ojos() - Vector3(0, 0.25, 0), g.hacia_la_luz(), ojo, Guardia.HAZ, Guardia.ABRE_HAZ))
	if juego.encargo != null:
		hay = maxf(hay, juego.encargo.alumbra(ojo))
	return clampf(hay, 0.0, 1.0)


## Cuánto te da un haz que sale de ahí.
func _haz_en(de: Vector3, hacia: Vector3, a: Vector3, llega: float, abre: float) -> float:
	var va := a - de
	var d := va.length()
	if d > llega or hacia.angle_to(va) > abre or not _llega(de, a):
		return 0.0
	return 0.95 * (1.0 - 0.7 * d / llega)


func _llega(de: Vector3, a: Vector3) -> bool:
	return juego.jugador.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, a, 1)).is_empty()


## Cuánto más lejos te ven de noche por estar a la luz: 1 a oscuras, 1,6 alumbrado del todo.
func delata() -> float:
	if not juego.campana.es_noche():
		return 1.0
	return 1.0 + 0.6 * smoothstep(0.20, 0.90, maxf(_meta, _fogonazo))


# --- Taparse en el suelo ------------------------------------------------------------------

## Qué hay al lado para taparse, si estás en el suelo.
func _con_que() -> StringName:
	var p := juego.jugador.global_position
	if juego.jugador.a_bordo != null or not juego.jugador.is_on_floor() or juego.nado.en_agua():
		return &""
	if juego.rotura.montones.any(func(m: Vector3) -> bool: return m.distance_to(p) < ALCANZA):
		return &"escombros"
	if juego.encargo != null:
		for e: Array in juego.encargo.escondites:
			if (e[0] as Vector3).distance_to(p) < ALCANZA + 0.4:
				return e[1]
	for g in juego.patrullas.guardias:
		if not g.en_pie and g.a_bordo == null and g.global_position.distance_to(p) < ALCANZA:
			return &"cuerpo"
	# La tierra suelta sirve en cualquier parte, menos bajo techo, en la roca o en una ladera
	if juego.bajo_techo() > 0.0 or absf(p.y - juego.mundo.altura(p.x, p.z)) > 0.5 or juego.jugador.get_floor_normal().y < 0.93:
		return &""
	return &"nieve" if juego.mundo.nevado else (&"hojarasca" if juego.mundo.selva != null else &"arena")


func sostiene_el_boton() -> bool:
	return juego.hud.tocando(&"acostarse") or (Ajustes.sin_acostarse and juego.hud.tocando(&"agacharse") and juego.jugador.postura == Jugador.Postura.ACOSTADO)


func _esconderse(delta: float) -> void:
	var j := juego.jugador
	var quieto := Vector2(j.velocity.x, j.velocity.z).length() < 0.35 and j.postura == Jugador.Postura.ACOSTADO
	if escondido != &"":
		if j.postura != Jugador.Postura.ACOSTADO:
			destaparse("Te levantaste: ya no estás escondido")
		elif not quieto:
			destaparse("Te moviste: ya no estás escondido")
		elif juego.recargando > 0.0:
			destaparse("Recargar te delata: ya no estás escondido")
		elif juego.linterna_puesta:
			destaparse("La linterna te delata")
		return
	if not quieto or hay_con_que == &"" or not sostiene_el_boton():
		tapandose = maxf(0.0, tapandose - delta * 3.0)
		return
	tapandose += delta / (TARDA[hay_con_que] as float)
	if tapandose >= 1.0:
		tapandose = 0.0
		escondido = hay_con_que
		juego.sonar(&"tender", -12.0, 0.8)
		juego.hud.avisar("Escondido %s. Quieto: si te mueves, disparas o recargas te ven" % (DICE[escondido] as String).to_lower().replace("caído", "caído"), Colores.VERDE, 4.0)


func destaparse(por := "") -> void:
	if escondido == &"":
		return
	escondido = &""
	if por != "":
		juego.hud.avisar(por, Hud.AMBAR, 2.5)


## A cuántos metros como mucho te descubre alguien mientras estás tapado. INF si no lo estás.
func tope() -> float:
	return INF if escondido == &"" else (TE_HALLAN[escondido] as float) * (1.0 + 0.9 * smoothstep(0.35, 0.95, luz))
