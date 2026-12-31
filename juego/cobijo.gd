class_name Cobijo
extends RefCounted
## Disparar desde una ruina: cuánto te esconde la sombra según lo atrás que estés del boquete, el bípode que se apoya solo en la
## repisa y el cañón que choca con el muro aunque la mira pase por encima. Son números de juego: la bala no cambia.

enum En { NADA, ASOMADO, ADENTRO, SOMBRA }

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
const CORTO := 3.5                        ## hasta dónde se revisa que el muro no lo tape
const DICE := {En.ASOMADO: "ASOMADO", En.ADENTRO: "ADENTRO", En.SOMBRA: "EN LA SOMBRA"}

var juego: Principal
var en := En.NADA
var bono := 0.0                           ## 0 a 0,45: cuánto menos lejos te ven desde afuera
var tapa_fogonazo := false
var apoyado := false                      ## el bípode está en la repisa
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
		for r: Ruina in juego.mundo.ruinas_en(p.x, p.z):
			for t in r.troneras:
				var d := t.donde(p)
				if absf(p.y - t.centro.y) < 1.1 and absf(d.y) < Ruina.ABRE * 0.9 and d.x > -0.2 and d.x < HASTA:
					tronera = t
					hondo = d.x
	if tronera != null:
		# Si la punta del cañón pasa la cara de afuera, se ve: arrimado del todo a la repisa se pierde la sombra
		var punta := hondo - (LARGO.get(j.arma, 0.0) as float)
		en = En.ASOMADO if hondo < 0.35 or punta < -MURO else (En.SOMBRA if hondo > SOMBRA.x and hondo < SOMBRA.y else En.ADENTRO)
		bono = (BONO[en] as float) * (1.0 if tronera.techada else SIN_TECHO)
		tapa_fogonazo = hondo >= TAPA_FOGONAZO and tronera.techada
	j.poner_cobijo(tronera, bono)
	_apoyar(hondo)
	_mirar_el_canon(delta)
	if en == En.SOMBRA and tronera.techada:
		_decir(&"sombra", "En la sombra: desde afuera te ven casi a la mitad de distancia y no ven tu fogonazo", Colores.VERDE)
	elif en == En.ASOMADO and _dicho.has(&"sombra"):
		_decir(&"asomado", "Tu cañón asoma por el boquete: perdiste casi todo el camuflaje", Hud.AMBAR)


## Agachado frente a la repisa alta, o acostado frente a la baja, mirando hacia afuera y quieto: el bípode se engancha solo.
func _apoyar(hondo: float) -> void:
	var j := juego.jugador
	var antes := apoyado
	apoyado = false
	if tronera != null and juego.de_mira() and not juego.en_escena():
		var va := Basis(Vector3.UP, j.guinada) * Vector3.FORWARD
		var de_frente := Vector2(va.x, va.z).dot(tronera.sale) > 0.64
		var suya := Jugador.Postura.AGACHADO if tronera.repisa > 0.7 else Jugador.Postura.ACOSTADO
		var cerca := hondo > 0.1 and hondo < Ruina.HONDO_REPISA + ALCANZA
		if de_frente and cerca and j.postura == suya:
			if juego.inventario.puesto.bipode == &"":
				_decir(&"sin_bipode", "Con un bípode, el rifle se apoyaría en esta repisa", Hud.LETRA)
			else:
				apoyado = Vector2(j.velocity.x, j.velocity.z).length() < (1.0 if antes else 0.5)
		elif de_frente and cerca and not antes:
			_decir(&"postura", "Repisa %s: %s y el bípode se apoya solo" % ["alta" if tronera.repisa > 0.7 else "baja", "agáchate" if tronera.repisa > 0.7 else "acuéstate"], Hud.LETRA)
	j.alza = tronera.repisa + tronera.alza - Jugador.OJOS[j.postura] if apoyado else 0.0
	if apoyado and not antes:
		juego.sonar(&"clic", -9.0, 0.7)
		_decir(&"apoyado", "Bípode apoyado en la repisa: el rifle salta menos", Colores.VERDE)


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
		return "%s · BÍPODE APOYADO" % DICE[en]
	return "%s  +%d %%" % [DICE[en], roundi(bono * 100.0)] if en != En.NADA else ""
