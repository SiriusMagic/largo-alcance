class_name Cobijo
extends RefCounted
## Disparar desde una ruina: cuánto te esconde la sombra según lo atrás que estés del boquete, y el cañón que choca con el muro aunque la
## mira pase por encima. Y el bípode, que se abre solo en cualquier parte: en el suelo al acostarte, y en la repisa, el muro bajo o la roca
## que tengas delante. Son números de juego: la bala no cambia.

enum En { NADA, ASOMADO, ADENTRO, SOMBRA }
enum Sobre { NADA, TRONERA, SUELO, BORDE }

const SOMBRA := Vector2(1.1, 2.6)         ## metros hacia adentro donde mejor se esconde uno
const HASTA := 3.2
const MURO := 0.16                        ## del centro del muro a su cara de afuera
const LARGO := {&"rifle": 1.05, &"larga": 1.05, &"pistola": 0.45}      ## de los ojos a la punta del cañón
const TAPA_FOGONAZO := 1.0                ## desde aquí el fogonazo no se ve de afuera
const BONO := {En.NADA: 0.0, En.ASOMADO: 0.08, En.ADENTRO: 0.25, En.SOMBRA: 0.45}
const SIN_TECHO := 0.5                    ## un muro suelto no da sombra: vale la mitad
const ALCANZA := 0.95                     ## metros del cuerpo al borde de la repisa para que llegue el bípode
const ALZA := 0.17                        ## los ojos quedan esto por encima de la repisa
const BAJO_LA_MIRA := 0.07                ## el cañón va 7 cm por debajo del lente
## El bípode fuera de las ruinas. Los ojos pueden quedar de 5 a 60 cm por encima del borde; con eso se levantan o bajan un poco
const BORDE := Vector2(0.05, 0.60)
const OJOS_SOBRE := Vector2(ALZA, 0.42)   ## entre esto y esto quedan al apoyarse
const AL_FRENTE: Array[float] = [0.80, 0.92, 0.62, 0.46]               ## metros por delante donde se busca el borde
const EN_EL_SUELO: Array[float] = [0.85, 0.60]
const DESDE_LOS_SACOS: Array[float] = [0.50, 0.60, 0.70, 0.82, 0.94]   ## acostado sobre una plataforma de sacos
const PAREJO := 0.82                      ## la normal del suelo: hasta unos 35 grados de cuesta
const REDONDO := 0.70                     ## y la del borde: el lomo de una roca cae hacia ti
const DESPEJADO := 1.5                    ## por encima del borde, hacia adelante, tiene que haber aire
const MIRA_CADA := 0.15                   ## segundos entre una búsqueda y otra, quieto
const REPASA_CADA := 0.30                 ## y ya apoyado
const SE_ALEJA := 0.35
const MUEVE := Vector2(0.10, 0.18)        ## metros por segundo para abrirlo y para recogerlo: a rastras, a 0,3, ya se recoge
const CORTO := 3.5                        ## hasta dónde se revisa que el muro no lo tape
const DICE := {En.ASOMADO: "ASOMADO", En.ADENTRO: "ADENTRO", En.SOMBRA: "EN LA SOMBRA"}

var juego: Principal
var en := En.NADA
var bono := 0.0                           ## 0 a 0,45: cuánto menos lejos te ven desde afuera
var tapa_fogonazo := false
var apoyado := false                      ## el bípode está abierto y apoyado
var sobre := Sobre.NADA                   ## en qué
var punto := Vector3.INF                  ## dónde tocan las patas
var rayos := 0                            ## cuántos lanzó en total: lo miran las pruebas
var _reloj_apoyo := 0.0
var _anclado := Vector3.ZERO
var bloqueado := false                    ## la mira pasa, pero el cañón da en el muro
var tronera: Ruina.Tronera
var _dicho := {}
var _tapado := 0.0


func avanzar(delta: float) -> void:
	var j := juego.jugador
	tronera = null
	en = En.NADA
	bono = 0.0
	tapa_fogonazo = false
	var hondo := 0.0
	if j.a_bordo == null:
		var p := j.global_position
		var hay: Array[Ruina.Tronera] = []
		for r: Ruina in juego.mundo.ruinas_en(p.x, p.z):
			hay.append_array(r.troneras)
		hay.append_array(juego.sacos.troneras)
		for t in hay:
			var d := t.donde(p)
			if absf(p.y - t.centro.y) < 1.1 and absf(d.y) < t.abre * 0.9 and d.x > -0.2 and d.x < HASTA:
				tronera = t
				hondo = d.x
	if tronera != null:
		# Si la punta del cañón pasa la cara de afuera, se ve: arrimado del todo a la repisa se pierde la sombra
		var punta := hondo - (LARGO.get(j.arma, 0.0) as float)
		en = En.ASOMADO if hondo < 0.35 or punta < -MURO else (En.SOMBRA if hondo > SOMBRA.x and hondo < SOMBRA.y else En.ADENTRO)
		bono = (BONO[en] as float) * (1.0 if tronera.techada else SIN_TECHO)
		tapa_fogonazo = hondo >= TAPA_FOGONAZO and tronera.techada
	j.poner_cobijo(tronera, bono)
	_apoyar(hondo, delta)
	_mirar_el_canon(delta)
	if en == En.SOMBRA and tronera.techada:
		_decir(&"sombra", "En la sombra: desde afuera te ven casi a la mitad de distancia y no ven tu fogonazo", Colores.VERDE)
	elif en == En.ASOMADO and _dicho.has(&"sombra"):
		_decir(&"asomado", "Tu cañón asoma por el boquete: perdiste casi todo el camuflaje", Hud.AMBAR)


## Si el arma de las manos tiene patas: las ametralladoras, siempre, y un rifle de precisión con la pieza puesta.
func lleva_bipode() -> bool:
	var o := juego.inventario.cargado(juego.arma)
	return o != null and Bipode.lo_lleva(o.id, o.bipode != &"")


## Quieto y con algo donde apoyarlas, las patas se abren solas. Correr, saltar o moverse las recoge.
func _apoyar(hondo: float, delta: float) -> void:
	var j := juego.jugador
	var antes := apoyado
	var era := sobre
	apoyado = false
	var puede := not juego.en_escena() and j.a_bordo == null and j.volando == null and not j.saltando and not juego.hud.carrera and not j.en_el_agua() and j.is_on_floor() \
		and not juego.sigilo.activo() and not juego.arrastre.activo() and not juego.por_el_dron() and not j.manos_ocupadas
	var quieto := Vector2(j.velocity.x, j.velocity.z).length() < (MUEVE.y if antes else MUEVE.x)
	if puede and tronera != null and (juego.de_mira() or lleva_bipode()):
		_en_la_tronera(hondo, antes, quieto)
	if not apoyado and puede and quieto and lleva_bipode():
		_donde_sea(delta, antes and era in [Sobre.SUELO, Sobre.BORDE], era)
	if not apoyado:
		sobre = Sobre.NADA
		punto = Vector3.INF
		j.alza = 0.0
	elif sobre == Sobre.TRONERA:
		j.alza = tronera.repisa + tronera.alza - Jugador.OJOS[j.postura]
	j.apoyo = punto
	if apoyado and not antes:
		juego.sonar(&"clic", -9.0, 0.7)
		match sobre:
			Sobre.TRONERA: _decir(&"apoyado", "Bípode apoyado en la repisa: el %s salta menos" % _cual(), Colores.VERDE)
			Sobre.SUELO: _decir(&"en_el_suelo", "Bípode abierto: el %s salta y se mueve menos" % _cual(), Colores.VERDE)
			Sobre.BORDE: _decir(&"en_el_borde", "Bípode apoyado en el borde: el %s salta menos" % _cual(), Colores.VERDE)


func _cual() -> String:
	return "rifle" if juego.de_mira() else "arma"


## Agachado frente a la repisa alta, o acostado frente a la baja, mirando hacia afuera y quieto.
func _en_la_tronera(hondo: float, antes: bool, quieto: bool) -> void:
	var j := juego.jugador
	var va := Basis(Vector3.UP, j.guinada) * Vector3.FORWARD
	var de_frente := Vector2(va.x, va.z).dot(tronera.sale) > 0.64
	var suya := Jugador.Postura.AGACHADO if tronera.repisa > 0.7 else Jugador.Postura.ACOSTADO
	var cerca := hondo > 0.1 and hondo < tronera.fondo + ALCANZA
	if not (de_frente and cerca):
		return
	if j.postura == suya:
		if not lleva_bipode():
			_decir(&"sin_bipode", "Con un bípode, el rifle se apoyaría en esta repisa", Hud.LETRA)
		elif quieto:
			apoyado = true
			sobre = Sobre.TRONERA
			# Las patas caen en la repisa, por delante de ti y sin pasarse del borde de afuera
			var adelante := clampf(0.80, hondo - tronera.fondo, hondo + MURO)
			punto = Vector3(j.global_position.x + va.x * adelante, tronera.centro.y + tronera.repisa, j.global_position.z + va.z * adelante)
	elif not antes:
		_decir(&"postura", "Repisa %s: %s y el bípode se apoya solo" % ["alta" if tronera.repisa > 0.7 else "baja", "agáchate" if tronera.repisa > 0.7 else "acuéstate"], Hud.LETRA)


## En cualquier mapa: el suelo si estás acostado, o el borde que tengas delante si no. Se busca cada tanto, no en cada cuadro.
func _donde_sea(delta: float, ya: bool, era: Sobre) -> void:
	var j := juego.jugador
	_reloj_apoyo -= delta
	if ya and Vector2(j.global_position.x - _anclado.x, j.global_position.z - _anclado.z).length() > SE_ALEJA:
		ya = false
		_reloj_apoyo = 0.0
	if _reloj_apoyo > 0.0:
		apoyado = ya and ((era == Sobre.SUELO) == (j.postura == Jugador.Postura.ACOSTADO) or (j.postura == Jugador.Postura.ACOSTADO and juego.sacos.encima(j.global_position) != null))
		sobre = era
		return
	_reloj_apoyo = REPASA_CADA if ya else MIRA_CADA
	var echado := j.postura == Jugador.Postura.ACOSTADO
	var va := Basis(Vector3.UP, j.guinada) * Vector3.FORWARD
	var ojos := j.global_position + Vector3(0, Jugador.OJOS[j.postura], 0)      # sin contar lo que ya se alzó
	if not echado and tronera != null:
		return                       # en una ruina manda su repisa
	if echado and juego.sacos.encima(j.global_position) != null:
		_sobre_los_sacos(ojos, va, ya)
		return
	for lejos in (EN_EL_SUELO if echado else AL_FRENTE):
		var de := ojos + va * lejos
		var toca := _rayo(de + Vector3(0, 0.06, 0), de - Vector3(0, 0.80 if echado else BORDE.y, 0))
		if toca.is_empty() or (toca.normal as Vector3).y < (PAREJO if echado else REDONDO):
			continue
		var baja: float = ojos.y - (toca.position as Vector3).y
		if baja < BORDE.x:
			continue
		if not echado and not _rayo(ojos + Vector3(0, 0.02, 0), ojos + Vector3(0, 0.02, 0) + va * DESPEJADO).is_empty():
			return                   # sobre el borde sigue habiendo pared
		apoyado = true
		sobre = Sobre.SUELO if echado else Sobre.BORDE
		punto = toca.position
		if not ya:
			_anclado = j.global_position
			_reloj_apoyo = REPASA_CADA
		j.alza = 0.0 if echado and baja > OJOS_SOBRE.x else clampf(baja, OJOS_SOBRE.x, OJOS_SOBRE.y) - baja
		return


## Acostado en una plataforma o una cama de sacos: lo más alto que haya justo delante, que es el borde del muro o el último saco.
func _sobre_los_sacos(ojos: Vector3, va: Vector3, ya: bool) -> void:
	var j := juego.jugador
	var mejor := Vector3.INF
	for lejos in DESDE_LOS_SACOS:
		var de := ojos + va * lejos
		var toca := _rayo(de + Vector3(0, 0.06, 0), de - Vector3(0, 0.62, 0))
		if toca.is_empty() or (toca.normal as Vector3).y < REDONDO or ojos.y - (toca.position as Vector3).y < BORDE.x:
			continue
		if mejor == Vector3.INF or (toca.position as Vector3).y > mejor.y + 0.02:
			mejor = toca.position
	if mejor == Vector3.INF:
		return
	apoyado = true
	sobre = Sobre.BORDE if mejor.y > j.global_position.y + 0.05 else Sobre.SUELO
	punto = mejor
	if not ya:
		_anclado = j.global_position
		_reloj_apoyo = REPASA_CADA
	var baja := ojos.y - mejor.y
	j.alza = maxf(0.0, OJOS_SOBRE.x - baja)


func _rayo(de: Vector3, hasta: Vector3) -> Dictionary:
	rayos += 1
	return juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, hasta, 1))


## Cada aviso, una vez por salida.
func _decir(cual: StringName, texto: String, color: Color) -> void:
	if _dicho.has(cual) or juego.en_escena():
		return
	_dicho[cual] = true
	juego.hud.avisar(texto, color, 4.0)


func _mirar_el_canon(delta: float) -> void:
	var j := juego.jugador
	var hay := false
	if juego.de_mira() and (j.vista == Jugador.Vista.MIRA or j.apuntando):
		hay = not canon_tapado(j.ojos(), j.direccion(), juego.hacia_el_tiro()).is_empty()
	# Un parpadeo al pasar por una esquina no cuenta
	_tapado = clampf(_tapado + (delta if hay else -delta * 2.0), 0.0, 0.2)
	bloqueado = _tapado > 0.1


## Lo construido que hay justo delante del cañón cuando la mira pasa libre. Vacío si el tiro sale limpio.
## `mira` es por donde se ve y `va` por donde sale la bala, que con la torreta puesta va un poco más arriba.
func canon_tapado(ojo: Vector3, mira: Vector3, va: Vector3) -> Dictionary:
	var espacio := juego.get_world_3d().direct_space_state
	if not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, ojo + mira * CORTO, 1)).is_empty():
		return {}
	var boca := ojo + bajo_la_mira(mira)
	var golpe := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(boca, boca + va * CORTO, 1))
	if golpe.is_empty() or not golpe.collider is Muralla or Muralla.material_de(golpe) in [&"", &"tela"]:
		return {}
	return golpe


static func bajo_la_mira(va: Vector3) -> Vector3:
	var lado := va.cross(Vector3.UP).normalized()
	return -lado.cross(va).normalized() * BAJO_LA_MIRA


## Lo que dice la franja bajo el camuflaje.
func texto() -> String:
	if apoyado:
		return ("%s · " % DICE[en] if en != En.NADA else "") + "BÍPODE APOYADO"
	return "%s  +%d %%" % [DICE[en], roundi(bono * 100.0)] if en != En.NADA else ""
