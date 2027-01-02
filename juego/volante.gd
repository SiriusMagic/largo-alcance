class_name Volante
extends Node
## Arreglar y manejar lo que tiene ruedas: las camionetas tiradas, las motos y los 4x4, tuyos o quitados. Cualquiera puede repararlos; con un
## mecánico, tú o el que va contigo, tarda la mitad.

const CERCA := 3.6                 ## metros al costado para poder tocarla
const LEJOS_AYUDA := 30.0          ## hasta dónde viene el mecánico de tu escuadra a ayudar
const TE_TIRA := 3.5               ## puntos de daño por cada metro por segundo de más al caerte de la moto
const ATROPELLA := 6.0             ## metros por segundo desde los que derribas a alguien
const LOS_SIGUE := Vector2(3.0, 12.0)   ## segundos que tarda en llegar tu escuadra cuando vas en moto

## Los que esperan en el territorio abierto, a un lado del camino: [clase, de, a, qué parte del camino, pintura]
const EN_EL_TERRITORIO: Array = [
	[&"moto", &"claro0", &"reten", 0.04, 0], [&"cuatro", &"refugio", &"reten", 0.06, 1], [&"cuatro", &"reten", &"aldea", 0.09, 2], [&"moto", &"aldea", &"deposito", 0.13, 3],
	[&"moto", &"huertos", &"antena", 0.10, 1], [&"cuatro", &"deposito", &"cantera", 0.10, 3], [&"moto", &"molino", &"caserio", 0.10, 2], [&"cuatro", &"cantera", &"caserio", 0.90, 0]]

## Y los helicópteros, en claros: [sitio, giro]. Uno te lo presta la base, cerca de donde bajas; el otro está al este
const HELICOPTEROS: Array = [[Vector2(-456, 1046), 0.3], [Vector2(905, 835), 1.9]]

var juego: Principal
var carros: Array[Camioneta] = []
var flota: Array[Camioneta] = []       ## los que puso `dejar`, también los que ya se perdieron: así se guardan en orden
var posan: Aeronave                    ## del que saltaste: lo aterriza uno de los tuyos, o cae solo
var al_lado: Camioneta             ## la que tienes al alcance, si se puede arreglar o manejar
var lleva: Camioneta               ## la que estás manejando
var reparando: Camioneta
var _sin_ellos := false                ## saltaste y ellos siguen en el helicóptero
var _baja_en := Vector3.INF
var _quedo := Vector3.ZERO
var llegan := 0.0                  ## segundos hasta que tu escuadra te alcance, después de ir en moto
var atropellados := 0
var _reloj := 0.0
var _recorrido := 0.0
var _mudo := 0.0                   ## segundos sin volver a avisar de un golpe


func de_mecanico() -> bool:
	return juego.campana.personaje == &"mecanico"


## Lo que se tarda: normal; la mitad con un mecánico, y algo menos si lo eres y además te ayuda otro. La moto es más sencilla.
func tarda(c: Camioneta = null) -> float:
	var ayuda := is_instance_valid(juego.escuadra) and juego.escuadra.activo(&"mecanico") != null and juego.escuadra.activo(&"mecanico").global_position.distance_to(juego.jugador.global_position) < LEJOS_AYUDA
	return Camioneta.TARDA_REPARAR * (0.5 if de_mecanico() or ayuda else 1.0) * ({&"moto": 0.6, &"helicoptero": 1.6}.get(c.clase, 1.0) if c != null else 1.0)


## Lo que dice el botón, o nada.
func ofrece() -> String:
	if lleva != null:
		return "BAJAR" if not lleva is Aeronave else ("ATERRIZA PARA SALIR" if lleva.en_el_aire() else "SALIR")
	if al_lado == null or juego.usando():
		return ""
	if al_lado.motor > 0.0:
		return {&"moto": "SUBIR A LA MOTO", &"cuatro": "CONDUCIR EL 4X4", &"helicoptero": "PILOTAR EL HELICÓPTERO"}.get(al_lado.clase, "CONDUCIR")
	return "REPARAR • %d s" % roundi(tarda(al_lado))


func tocar() -> void:
	if lleva != null:
		if lleva.en_el_aire():
			juego.hud.avisar("Aterriza primero: mantén BAJAR", Hud.AMBAR, 2.0)
			return
		if absf(lleva.rapidez) > 7.0:
			juego.hud.avisar("Frena antes de bajarte", Hud.AMBAR, 1.5)
			return
		bajar()
	elif al_lado != null:
		if al_lado.motor > 0.0:
			subir(al_lado)
		else:
			_reparar(al_lado)


func _reparar(c: Camioneta) -> void:
	if not juego._uso.is_empty() or not juego._pase.is_empty():
		juego.hud.avisar("Termina lo que estás haciendo", Hud.AMBAR, 1.5)
		return
	juego._bajar_visor()
	juego.jugador.apuntando = false
	juego.hud.carrera = false
	juego.jugador.en_mano.gesto.parar()
	reparando = c
	_reloj = 0.0
	var dura := tarda(c)
	juego._uso = {"falta": dura, "tarda": dura, "texto": "Reparando", "hacer": func() -> void:
		reparando = null
		c.arreglar()
		juego.sonar(&"cerrojo", -6.0, 0.6)
		juego.hud.avisar("Listo: ya puedes llevarte %s" % c.como_se_llama() if c.clase != &"camioneta" else "Reparada: ya puedes conducirla", Colores.VERDE, 4.0)}


# --- Subir y bajar --------------------------------------------------------------------------------------

func subir(c: Camioneta) -> void:
	var j := juego.jugador
	if j.con_lente():
		juego._cambiar_vista(Jugador.Vista.VALLE)
	juego.dejar_uso("")
	juego.cancelar_recarga()
	j.apuntando = false
	j.postura = Jugador.Postura.DE_PIE
	juego.hud.carrera = false
	juego.hud.soltar_todo()
	lleva = c
	_recorrido = 0.0
	c.tomar(true)
	j.subir_a(c)
	_sentar_escuadra(0.0)
	juego.sonar(&"clic", -4.0, 0.7)
	juego.hud.avisar("Mantén SUBIR para despegar. La palanca lo lleva y lo gira" if c is Aeronave else "La palanca acelera, frena y gira" + (". Tu escuadra te sigue" if c.clase == &"moto" and is_instance_valid(juego.escuadra) and not juego.escuadra.gente.is_empty() else ""), Hud.LETRA, 3.5)


func bajar() -> void:
	if lleva == null:
		return
	var c := lleva
	var volaba := c.en_el_aire()
	lleva = null
	c.tomar(false)
	if volaba:                                  # te sacaron en pleno vuelo: cae sin ti
		posan = c as Aeronave
		posan.vuela = true
		_baja_en = Vector3.INF
	# Por el lado que tenga sitio
	var espacio := c.get_world_3d().direct_space_state
	var m: Vector2 = c.ficha().mide
	var sale := c.to_global(Vector3(0, 0, m.y + 0.9))
	for lado: float in [-m.x - 0.85, m.x + 0.85]:
		var p := c.to_global(Vector3(lado, 0, -0.1))
		if espacio.intersect_ray(PhysicsRayQueryParameters3D.create(c.to_global(Vector3(signf(lado) * (m.x + 0.05), 0.9, -0.1)), p + Vector3(0, 0.9, 0), 1)).is_empty():
			sale = p
			break
	juego.jugador.bajar_en(Vector3(sale.x, juego.mundo.altura(sale.x, sale.z) + 0.05, sale.z))
	if is_instance_valid(juego.escuadra):
		if c.clase == &"moto":
			llegan = clampf(_recorrido / 30.0, LOS_SIGUE.x, LOS_SIGUE.y)
		else:
			_que_baje_la_escuadra()
	juego.sonar(&"clic", -4.0, 0.6)


## En el 4x4 van sentados contigo; en la camioneta, adentro; en la moto no caben y vienen detrás.
func _sentar_escuadra(delta: float) -> void:
	if not is_instance_valid(juego.escuadra):
		return
	var k := 0
	for x in juego.escuadra.gente:
		k += 1
		var cabe := lleva.clase == &"cuatro" and k < lleva.cuantos_caben() and x.en_forma()
		x.visible = cabe
		x._sombra.visible = false
		if cabe:
			x.global_transform = lleva.asiento(k)
			x.figura.monta = lleva.como_va(k)
			x.figura.animar(0.0, delta)


func _que_baje_la_escuadra() -> void:
	for x in juego.escuadra.gente:
		x.figura.monta = &""
		x.rotation = Vector3.ZERO
	juego.escuadra.formar()
	for x in juego.escuadra.gente:
		x.visible = true
		x._sombra.visible = true


# --- Saltar del helicóptero -----------------------------------------------------------------------------

const DESDE := 110.0                    ## metros de alto para que dé tiempo a abrir

## Con el paracaídas o el traje puesto y altura de sobra.
func puede_saltar() -> bool:
	return lleva is Aeronave and lleva.en_el_aire() and (lleva as Aeronave).alto() >= DESDE and Salto.puesto(juego.inventario) != &"" and not juego.inventario.salto_abierto


func saltar() -> void:
	if not puede_saltar():
		return
	var h := lleva as Aeronave
	var iba := h.vel
	lleva = null
	h.tomar(false)
	h.vuela = true
	h.vel = iba
	h.sube = 0.0
	posan = h
	_sin_ellos = is_instance_valid(juego.escuadra) and juego.escuadra.gente.any(func(x: Companero) -> bool: return x.en_forma())
	_baja_en = Aeronave.claro(juego, h.global_position, h.global_position + iba, 40.0) if _sin_ellos and h.motor > 0.0 else Vector3.INF
	juego.jugador.bajar_en(h.to_global(Vector3(-3.4, 0.6, -0.4)))
	juego.salto.desde_tu_helicoptero(h._rumbo, iba)
	juego.hud.avisar("Uno de los tuyos lo aterriza" if _baja_en != Vector3.INF else "Nadie lo lleva: se va a caer", Hud.LETRA if _baja_en != Vector3.INF else Hud.AMBAR, 4.0)


func _llevar_el_otro(delta: float) -> void:
	if _baja_en != Vector3.INF and posan.motor > 0.0:
		var d := Vector2(posan.global_position.x - _baja_en.x, posan.global_position.z - _baja_en.z).length()
		posan.llevar_a(_baja_en, 30.0 if d > 30.0 else 0.0, 22.0, delta)
	else:
		posan.caer_solo(delta)
	if posan.vuela and not posan.destruida:
		return
	_quedo = posan.global_position
	if posan.destruida:
		carros.erase(posan)
		if _sin_ellos:                          # salieron antes de que cayera
			juego.hud.avisar("El helicóptero se perdió; los tuyos saltaron a tiempo", Hud.AMBAR, 4.0)
	posan = null


## Mientras vienes de la moto, todavía no están.
func sin_escuadra() -> bool:
	return lleva != null or llegan > 0.0 or _sin_ellos


# --- Cada cuadro ----------------------------------------------------------------------------------------

func avanzar(palanca: Vector2, delta: float) -> void:
	var yo := juego.jugador.global_position
	_mudo = maxf(0.0, _mudo - delta)
	if posan != null:
		_llevar_el_otro(delta)
	elif _sin_ellos and juego.jugador.volando == null and lleva == null:
		_sin_ellos = false                      # los dos en tierra: vienen hacia ti
		llegan = clampf(yo.distance_to(_quedo) / 30.0, LOS_SIGUE.x, LOS_SIGUE.y)
	if llegan > 0.0 and lleva == null and juego.jugador.volando == null:
		llegan -= delta
		if llegan <= 0.0 and is_instance_valid(juego.escuadra):
			_que_baje_la_escuadra()
			if juego.escuadra.gente.size() > 0:
				juego.hud.avisar("Tu escuadra te alcanzó", Hud.LETRA, 2.5)
	if lleva != null:
		if juego.en_escena():
			bajar()
			return
		_conducir(palanca, delta, yo)
		return
	if reparando != null:
		if not juego.usando():
			reparando = null
		elif yo.distance_to(reparando.global_position) > CERCA + 1.2:
			juego.dejar_uso("Te alejaste: la reparación quedó a medias")
			reparando = null
		else:
			_reloj -= delta
			if _reloj <= 0.0:
				_reloj = randf_range(0.7, 1.5)
				juego.sonar([&"clic", &"cerrojo", &"roce"][randi() % 3], randf_range(-14.0, -8.0), randf_range(0.5, 0.9))
	al_lado = null
	var cerca := INF
	for c in todos():
		if c.libre() and _al_costado(c, yo) and c.global_position.distance_to(yo) < cerca:
			cerca = c.global_position.distance_to(yo)
			al_lado = c


## Todo lo que tiene ruedas en el mapa y se podría manejar.
func todos() -> Array[Camioneta]:
	var lista := carros.duplicate()
	if is_instance_valid(juego.patrullas.camioneta):
		lista.append(juego.patrullas.camioneta)
	if is_instance_valid(juego.patrullas.motorizadas):
		lista.append_array(juego.patrullas.motorizadas.carros())
	if is_instance_valid(juego.patrullas.rondin) and juego.patrullas.rondin.vivo():
		lista.append(juego.patrullas.rondin.nave)
	return lista


func _conducir(palanca: Vector2, delta: float, yo: Vector3) -> void:
	if lleva is Aeronave:
		(lleva as Aeronave).sube = (1.0 if juego.hud.tocando(&"heli_sube") else 0.0) - (1.0 if juego.hud.tocando(&"heli_baja") else 0.0)
	var iba := lleva.rapidez
	var giro := lleva.manejar(palanca, delta, 1.25 if de_mecanico() else 1.0)
	juego.jugador.acompanar(giro, lleva.global_rotation.y, absf(lleva.rapidez), delta)
	_recorrido += absf(lleva.rapidez) * delta
	if lleva.bulto != null:
		lleva.bulto.lugar = lleva.to_global(Vector3(0, 0.4, 0))
	_sentar_escuadra(delta)
	if lleva is Aeronave and (lleva as Aeronave).destruida:
		_salir_de_los_restos()
		return
	if lleva.choque > 0.0:
		var fuerte := lleva.choque
		lleva.choque = 0.0
		if _chocar(fuerte):
			return
	if not lleva.en_el_aire():
		_atropellar(iba)
	if lleva.motor <= 0.0 and not lleva.en_el_aire():
		juego.hud.avisar("Motor roto: bájate y repáralo", Hud.LED, 4.0)
		bajar()
		return
	_reloj -= delta
	if _reloj <= 0.0:
		_reloj = 1.6
		_oyen(yo)


## Verdadero si te bajó a la fuerza.
func _chocar(iba: float) -> bool:
	var c := lleva
	if iba > 9.0:
		c.danar((iba - 8.0) * 0.032)
	var dano := 0.0
	if c.clase == &"moto" and iba > Camioneta.LOS_TOMBA:
		dano = 4.0 + (iba - Camioneta.LOS_TOMBA) * TE_TIRA
		c.rapidez = 0.0
		bajar()
		c.tumbar(true)
		juego.hud.avisar("Te caíste de la moto", Hud.LED, 3.0)
	elif iba > 12.0:
		dano = (iba - 11.0) * 0.9
	if dano > 0.0:
		juego.sonar(&"golpe", -2.0, 0.8)
		juego.hud.recibir_golpe(-c.global_basis.z)
		if juego.vida.herir(dano, [&"pierna_izq", &"pierna_der", &"brazo_izq", &"brazo_der", &"torax"].filter(func(z: StringName) -> bool: return juego.vida.zonas.has(z)).pick_random()):
			juego._caer()
	if lleva != null and c.motor > 0.0 and iba > 9.0 and _mudo <= 0.0:
		_mudo = 4.0
		juego.hud.avisar("El golpe dañó el motor: queda %d %%" % roundi(c.motor * 100.0), Hud.AMBAR, 3.0)
	return lleva == null


## Se estrelló: sales despedido y muy mal. Lo que queda ya no sirve.
func _salir_de_los_restos() -> void:
	var c := lleva
	bajar()
	carros.erase(c)
	juego.hud.avisar("El helicóptero se estrelló", Hud.LED, 5.0)
	juego.hud.recibir_golpe(-c.global_basis.z)
	var cae := false
	for z: StringName in juego.vida.zonas:
		cae = juego.vida.herir(20.0 if z != &"cabeza" else 6.0, z) or cae
	if cae:
		juego._caer()


## Los que tienes delante del parachoques: los enemigos caen; a la gente se le frena encima, nunca se la atropella.
func _atropellar(iba: float) -> void:
	if absf(iba) < 2.0:
		return
	var m: Vector2 = lleva.ficha().mide
	var quienes: Array = juego.patrullas.guardias.duplicate()
	if juego.encargo != null:
		quienes.append_array(juego.encargo.con_calor())
	for q: Node in quienes:
		var g := q as Guardia
		if g == null or not g.en_pie or g.a_bordo != null or not g.visible:
			continue
		var l := lleva.to_local(g.global_position)
		if absf(l.x) > m.x + 0.35 or absf(l.y) > 1.8 or l.z * signf(iba) > 0.0 or absf(l.z) > m.y + 0.45 + (absf(iba) * 0.25 if g is Vecino else 0.0):
			continue
		if g is Vecino:
			lleva.rapidez = 0.0
			return
		if absf(iba) < ATROPELLA:
			lleva.rapidez = 0.0
			g.alertar(juego.jugador.global_position, true)
			return
		atropellados += 1
		lleva.rapidez *= 0.82
		lleva.danar(0.03)
		juego.sonar(&"golpe", -4.0, 0.7)
		g.caer()
		juego._a_mi_cuaderno(1, &"", Cuaderno.En.CUERPO)
		juego.hud.avisar("Talibán atropellado", Colores.VERDE, 2.5)


## Una bala que venía para ti la paró la chapa.
func la_paro() -> bool:
	if lleva == null or randf() > (lleva.ficha().chapa as float):
		return false
	lleva.danar(0.07 if not lleva is Aeronave else 0.035)
	juego.sonar(&"acero", -7.0, randf_range(0.6, 0.8))
	return true


func _al_costado(c: Camioneta, yo: Vector3) -> bool:
	var p := c.to_local(yo)
	var m: Vector2 = c.ficha().mide
	return absf(p.x) < m.x + 1.3 and absf(p.z) < m.y + 1.1 and absf(p.y) < 2.5


func _oyen(yo: Vector3) -> void:
	var hasta: float = (lleva.ficha().oye as float) * (0.45 + 0.55 * absf(lleva.rapidez) / (lleva.ficha().maneja as float)) * (0.7 if juego.clima.lluvia != Clima.Lluvia.NADA else 1.0)
	for g in juego.patrullas.guardias:
		var d := g.global_position.distance_to(yo)
		if g.en_pie and d < hasta:
			g.oir_tiro(yo, d * 0.12, 62.0)
	if juego.fauna != null:
		juego.fauna.ruido_fuerte(yo, 120.0)


# --- Las que esperan ------------------------------------------------------------------------------------

## Una que anda, parada ahí o en el sitio libre más cercano.
func dejar(clase: StringName, p: Vector2, rumbo: float, tono: int) -> Camioneta:
	var c: Camioneta = Aeronave.new() if clase == &"helicoptero" else Camioneta.new()
	c.juego = juego
	c.clase = clase
	c.tono = tono
	c.suelta = true
	p = _sitio_libre(p, Camioneta.FICHAS[clase].mide)
	c.position = Vector3(p.x, juego.mundo.altura(p.x, p.y), p.y)
	c.rotation.y = rumbo
	juego.add_child(c)
	carros.append(c)
	flota.append(c)
	return c


func _sitio_libre(p: Vector2, mide: Vector2) -> Vector2:
	var espacio := juego.get_world_3d().direct_space_state
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = 1
	for k in 60:
		var a := p + Vector2.from_angle(k * 2.4) * (0.55 * sqrt(k) * 1.9)
		var alto := juego.mundo.altura(a.x, a.y)
		var bien := juego.mundo.nivel_del_agua(a.x, a.y) < alto - 0.1
		for c in carros:
			bien = bien and Vector2(c.position.x, c.position.z).distance_to(a) > 3.6
		for g in juego.mundo.guaridas:
			bien = bien and Vector2(g.x, g.y).distance_to(a) > g.z * 1.3 + mide.y
		for lado: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			if not bien:
				break
			var e := a + lado * (mide.y + 0.4)
			var y := juego.mundo.altura(e.x, e.y)
			q.position = Vector3(e.x, y + 0.9, e.y)
			bien = absf(y - alto) < 0.9 and espacio.intersect_point(q, 1).is_empty()
		if bien:
			return a
	return p


## Las de este mapa. En las de ir callado o sin salir del puesto no hay.
func repartir() -> void:
	var m := juego.mundo
	if m.abierto != null:
		for d: Array in EN_EL_TERRITORIO:
			var camino := Motorizadas.tramo_entre(d[1], d[2])
			var i := clampi(roundi((d[3] as float) * camino.size()), 1, camino.size() - 2)
			var va := (camino[i + 1] - camino[i - 1]).normalized()
			dejar(d[0], camino[i] + Vector2(-va.y, va.x) * 3.4, atan2(-va.x, -va.y), d[4])
		for h: Array in HELICOPTEROS:
			dejar(&"helicoptero", h[0], h[1], 0)
		return
	var aqui := Vector2(juego.jugador.position.x, juego.jugador.position.z)
	if juego.campana.operacion == &"practica" or not juego.en_encargo():
		if juego.campana.operacion == &"practica":
			dejar(&"moto", aqui + Vector2(-7, 5), 0.3, 0)
			dejar(&"cuatro", aqui + Vector2(8, 6), -0.2, 2)
		return
	if m.selva != null or (juego.encargo != null and juego.encargo.solo()) or juego.encargo is Protector:
		return
	var z := aqui.y - 16.0
	var x := m.via(z)
	dejar(&"moto", Vector2(x + 3.4, z) if absf(x - aqui.x) < 50.0 else aqui + Vector2(9, -9), 0.15, 1)


# --- Guardar y seguir -----------------------------------------------------------------------------------

func a_datos() -> Array:
	return flota.map(func(c: Camioneta) -> Dictionary:
		return {"perdido": c is Aeronave and (c as Aeronave).destruida, "clase": c.clase, "donde": [c.global_position.x, c.global_position.z, c.rotation.y], "motor": c.motor, "tirada": c.tirada, "conocido": c.conocido, "tumbada": c.tumbada})


func de_datos(lista: Array) -> void:
	for k in mini(lista.size(), flota.size()):
		var d: Dictionary = lista[k]
		var c := flota[k]
		if d.clase != c.clase:
			continue
		if d.get("perdido", false):
			carros.erase(c)
			(c as Aeronave).perder()
			continue
		c.conocido = d.conocido
		if c.tirada and not d.tirada:
			c.arreglar()
		if c.tirada:
			continue
		c.dejar_como(d.donde, d.motor, d.tumbada)
		if c.bulto != null:
			c.bulto.lugar = c.to_global(Vector3(0, 0.4, 0))
