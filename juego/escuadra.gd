class_name Escuadra
extends Node3D
## Los tres que van contigo: el observador marca y avisa, el de la radio sostiene la señal y el médico cura.

const ROLES: Array[StringName] = [&"observador", &"operador_radio", &"medico_campo"]
const NOMBRE := {&"observador": "Observador", &"operador_radio": "Radio", &"medico_campo": "Médico"}
## Sitio de cada uno respecto a hacia dónde avanza la escuadra: x a la derecha, z hacia atrás.
const PUESTOS := {&"observador": Vector3(-2.7, 0, -2.0), &"operador_radio": Vector3(4.0, 0, -3.2), &"medico_campo": Vector3(-1.2, 0, 4.8)}
const MIRA_HACIA := {&"observador": 0.25, &"operador_radio": -1.5, &"medico_campo": PI}
const SE_PIERDE := 70.0             ## más lejos que esto, reaparece en su puesto
const VE_DE_DIA := 1300.0
const VE_DE_NOCHE := 800.0          ## con sus gafas
const AVISA := 140.0                ## metros a los que avisa que uno se acerca
const VOZ := {&"observador": Color("e8c35a"), &"operador_radio": Color("8fd0e8"), &"medico_campo": Color("9fd58a"), &"base": Color("f0a35a")}

var juego: Principal
var gente: Array[Companero] = []
var espera := false                 ## se quedan donde están
var fuego_libre := false            ## si no, solo tiran cuando los descubren
var curas := 4                      ## lo que le queda al médico
var de_noche := false
var _rumbo := 0.0                   ## hacia dónde avanza la escuadra
var _mira := 0.0
var _vigila := 0.0
var _turno := 0
var _callado := 0.0
var _antes := {}                    ## guardia -> a cuántos metros estaba
var _avisado := {}                  ## guardia -> cuándo se avisó de él


static func traje_de(rol: StringName, noche: bool) -> Dictionary:
	var t := Operador.TRAJE.duplicate()
	t[&"larga"] = &"carabina"
	t[&"gafas"] = &"puestas" if noche else &"arriba"
	t[&"rol"] = rol
	for c: Dictionary in Retratos.CONTACTOS:
		if c.id == rol:
			t.merge(c.cara, true)
	return t


func _ready() -> void:
	_rumbo = juego.jugador.guinada
	for rol in ROLES:
		if rol in juego.campana.escuadra:
			var c := Companero.new()
			c.rol = rol
			c.escuadra = self
			c.jugador = juego.jugador
			c.mundo = juego.mundo
			gente.append(c)
			add_child(c)
	formar()


## Todos a su puesto de una vez.
func formar() -> void:
	_rumbo = juego.jugador.guinada
	for c in gente:
		c.poner(puesto_de(c.rol))
		c.rotation.y = _rumbo


func quien(rol: StringName) -> Companero:
	for c in gente:
		if c.rol == rol:
			return c
	return null


## El que cumple ese papel, si está y puede.
func activo(rol: StringName) -> Companero:
	var c := quien(rol)
	return c if c != null and c.en_forma() else null


func heridos() -> Array[Companero]:
	return gente.filter(func(c: Companero) -> bool: return not c.en_forma())


func puesto_de(rol: StringName) -> Vector3:
	var p: Vector3 = PUESTOS[rol]
	# Apuntando o en el suelo se ponen a los lados, para no cruzarse en el tiro
	if juego.jugador.apuntando or juego.jugador.postura != Jugador.Postura.DE_PIE or juego.jugador.con_lente():
		p.z = maxf(p.z, 0.8)
		p.x *= 1.15
	return juego.jugador.global_position + Basis(Vector3.UP, _rumbo) * p


func avanzar(delta: float) -> void:
	var j := juego.jugador
	var va := Vector2(j.velocity.x, j.velocity.z)
	if va.length() > 0.8:
		_rumbo = lerp_angle(_rumbo, atan2(-va.x, -va.y), 1.0 - exp(-1.6 * delta))
	elif j.con_lente() or j.apuntando:
		_rumbo = lerp_angle(_rumbo, j.guinada, 1.0 - exp(-0.8 * delta))
	var con_lente := j.con_lente()
	for c in gente:
		c.avanzar(delta)
		# Los que están pegados al lente o a la cámara no tapan la imagen
		c.visible = not (con_lente and c.global_position.distance_to(j.global_position) < 16.0) and (c.global_position + Vector3(0, 1.2, 0)).distance_to(j.camara_activa().global_position) > 1.5
	_callado -= delta
	_mira -= delta
	_vigila -= delta
	if _vigila <= 0.0:
		_vigila = 0.8
		_vigilar()
	if _mira <= 0.0:
		_mira = 1.5
		_observar()
	_atender_heridos()


func decir(rol: StringName, texto: String, urgente := false) -> void:
	juego.hud.hablar(NOMBRE.get(rol, "Charlie Bravo"), texto, VOZ[rol], urgente)


# --- El observador ---------------------------------------------------------------

func alcance_de_vista() -> float:
	return (VE_DE_NOCHE if de_noche else VE_DE_DIA) * (0.75 if juego.clima.lluvia != Clima.Lluvia.NADA else 1.0)


## Busca a los que faltan marcar, unos pocos por vez, y marca también a los que están con él.
func _observar() -> void:
	var o := activo(&"observador")
	if o == null:
		return
	var alcance := alcance_de_vista()
	var faltan := juego.patrullas.guardias.filter(func(g: Guardia) -> bool:
		return g.en_pie and not g.visto and not g.marcado and g.visible and g.global_position.distance_to(o.global_position) < alcance)
	if faltan.is_empty():
		return
	faltan.sort_custom(func(a: Guardia, b: Guardia) -> bool: return a.global_position.distance_squared_to(o.global_position) < b.global_position.distance_squared_to(o.global_position))
	# Los tres más cercanos siempre, y otros tres rotando por el resto
	var mirar: Array = faltan.slice(0, 3)
	for k in 3:
		_turno += 1
		var otro: Guardia = faltan[_turno % faltan.size()]
		if not mirar.has(otro):
			mirar.append(otro)
	for g: Guardia in mirar:
		if not o.hay_linea(g.centro()):
			continue
		var grupo := 0
		for x: Guardia in faltan:
			if x == g or (x.global_position.distance_to(g.global_position) < 45.0 and o.hay_linea(x.centro())):
				x.visto = true
				grupo += 1
		if _callado <= 0.0:
			decir(&"observador", "%s a %s, al %s" % ["Un talibán" if grupo == 1 else "%d talibanes" % grupo, metros_a(g, juego.jugador), rumbo_a(g, juego.jugador)])
			_callado = 5.0
		return


## Avisa de los que vienen, sobre todo por donde no estás mirando.
func _vigilar() -> void:
	var o := activo(&"observador")
	if o == null:
		return
	var j := juego.jugador
	var ahora := juego.clima.tiempo
	var elegido: Guardia = null
	var peor := INF
	for g in juego.patrullas.guardias:
		if not g.en_pie or not g.visible:
			continue
		var d := g.global_position.distance_to(j.global_position)
		if d > 260.0:
			_antes.erase(g)
			continue
		var acorta: float = (_antes.get(g, d) as float) - d
		_antes[g] = d
		var busca := g.estado == Guardia.Estado.SOSPECHA or g.estado == Guardia.Estado.BUSCA
		var viene := acorta > 0.5 and d < AVISA
		var atras := _atras(g)
		if g.estado == Guardia.Estado.ALERTA:
			if not atras:
				continue
		elif not (viene or busca):
			continue
		if ahora - (_avisado.get(g, -INF) as float) < 25.0:
			continue
		var pesa := d * (0.5 if atras else 1.0)
		if pesa < peor and o.hay_linea(g.centro()):
			peor = pesa
			elegido = g
	if elegido == null:
		return
	_avisado[elegido] = ahora
	elegido.visto = true
	_callado = 4.0
	var donde := "a %s, al %s" % [metros_a(elegido, juego.jugador), rumbo_a(elegido, juego.jugador)]
	if elegido.estado == Guardia.Estado.ALERTA:
		decir(&"observador", "¡Nos tiran por detrás! %s" % _mayuscula(donde), true)
	elif _atras(elegido):
		decir(&"observador", "¡Detrás de nosotros! Uno %s" % donde, true)
	elif elegido.estado != Guardia.Estado.PATRULLA:
		decir(&"observador", "Uno nos busca %s. Al suelo" % donde, true)
	else:
		decir(&"observador", "Uno se acerca, %s" % donde, true)


static func _mayuscula(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


func _atras(g: Guardia) -> bool:
	var j := juego.jugador
	var de := g.global_position - j.global_position
	return absf(angle_difference(j.guinada + j.mirada.x, atan2(-de.x, -de.z))) > 1.5


## Metros redondos, como se dicen por radio.
static func metros_a(g: Guardia, de_quien: Node3D) -> String:
	var d := g.global_position.distance_to(de_quien.global_position)
	return "%s m" % Lienzo.miles(maxi(10, roundi(d / 10.0) * 10 if d < 300.0 else roundi(d / 50.0) * 50))


static func rumbo_a(g: Guardia, de_quien: Node3D) -> String:
	var de := g.global_position - de_quien.global_position
	return ["norte", "noreste", "este", "sureste", "sur", "suroeste", "oeste", "noroeste"][posmod(roundi(atan2(de.x, -de.z) / (PI / 4.0)), 8)]


# --- Tiros -------------------------------------------------------------------------

## Solo tiran si ya los descubrieron, y nunca al jefe: ese es tuyo.
func a_quien_tira(c: Companero) -> Guardia:
	var mejor: Guardia = null
	var menor := Companero.ALCANCE
	for g in juego.patrullas.guardias:
		if g.en_pie and g.visible and not g.es_jefe and (g.estado == Guardia.Estado.ALERTA or (fuego_libre and g.visto)):
			var d := g.global_position.distance_to(c.global_position)
			if d < menor and c.hay_linea(g.centro()):
				menor = d
				mejor = g
	return mejor


func tira(c: Companero, g: Guardia) -> void:
	var d := g.global_position.distance_to(c.global_position)
	juego.deslumbrar(0.12)
	if fuego_libre:
		juego.patrullas.se_oyo_un_tiro(c.global_position, false, 0.8)
	juego.sonar(&"tiro_fusil", -11.0, randf_range(0.94, 1.06))
	juego._bola(c.ojos() + c.ojos().direction_to(g.centro()) * 0.9, 0.09, Color(1.0, 0.86, 0.5, 0.9), 0.07, 0.0)
	if randf() < clampf(0.48 * (1.0 - d / (Companero.ALCANCE * 1.2)), 0.05, 0.45):
		if g.recibir_bala(false, 0.5):
			decir(c.rol, "Cayó uno, al %s" % rumbo_a(g, juego.jugador))


## Un tiro que no te dio a ti puede darle a uno de ellos.
func les_tiran(g: Guardia) -> void:
	if randf() > 0.22:
		return
	var posibles := gente.filter(func(c: Companero) -> bool: return c.en_forma() and c.global_position.distance_to(juego.jugador.global_position) < 30.0 and g.hay_linea(c.ojos()))
	if posibles.is_empty():
		return
	var c: Companero = posibles.pick_random()
	if c.herir(randf_range(14.0, 24.0)):
		decir(c.rol, "¡Me dieron! No puedo caminar", true)


# --- El médico -----------------------------------------------------------------------

func hace_falta_curar() -> bool:
	var v := juego.vida
	return v.salud < 80.0 or v.torcedura > 30.0 or v.sucia > 25.0


## El botón CURAR sale si el médico puede venir.
func puede_curarte() -> bool:
	var m := activo(&"medico_campo")
	return m != null and curas > 0 and m.estado == Companero.Estado.SIGUE and hace_falta_curar()


func pedir_cura() -> void:
	if not puede_curarte():
		return
	var m := activo(&"medico_campo")
	m.paciente = null
	m.estado = Companero.Estado.ATIENDE
	decir(&"medico_campo", "Voy. Quédate quieto")


## Con los tiros en pausa, el médico va solo por los heridos.
func _atender_heridos() -> void:
	var m := activo(&"medico_campo")
	if m == null or m.estado != Companero.Estado.SIGUE or m.blanco != null or curas <= 0:
		return
	var caidos := heridos()
	if caidos.is_empty():
		return
	m.paciente = caidos[0]
	m.estado = Companero.Estado.ATIENDE
	decir(&"medico_campo", "Voy con %s" % ("el observador" if caidos[0].rol == &"observador" else "el de la radio"))


func curo(a: Companero) -> void:
	if a != null and a.en_forma():
		return
	curas -= 1
	if a != null:
		a.levantar()
		decir(a.rol, "Ya puedo seguir. Gracias")
		return
	var v := juego.vida
	v.salud = minf(100.0, v.salud + 45.0)
	v.torcedura = 0.0
	v.sucia = 0.0
	decir(&"medico_campo", "Listo: vida al %d %%. Me quedan %d curas" % [roundi(v.salud), curas] if curas != 1 else "Listo: vida al %d %%. Me queda una cura" % roundi(v.salud))


## El herido que tienes al lado, si el médico no puede con él.
func a_tu_lado() -> Companero:
	for c in heridos():
		if c.global_position.distance_to(juego.jugador.global_position) < 3.2:
			return c
	return null


## Lo atiendes tú, con lo que lleves. Falso si no llevas nada que sirva.
func atender(c: Companero) -> bool:
	for id: StringName in [&"botiquin", &"primeros_auxilios", &"kit_medico"]:
		if juego.inventario.gastar(id):
			c.levantar()
			decir(c.rol, "Gracias. Ya puedo seguir")
			return true
	return false


# --- Órdenes --------------------------------------------------------------------------

func ordenar(cual: StringName) -> void:
	var habla: StringName = &"observador" if activo(&"observador") != null else (gente[0].rol if not gente.is_empty() else &"observador")
	match cual:
		&"orden_seguir":
			espera = false
			decir(habla, "Vamos contigo, en silencio")
		&"orden_mantener":
			espera = true
			decir(habla, "Esperamos aquí")
		&"orden_fuego":
			fuego_libre = not fuego_libre
			decir(habla, "Fuego libre: tiramos a los que tengamos cerca" if fuego_libre else "Solo tiramos si nos ven")
		&"orden_curar":
			if puede_curarte():
				pedir_cura()
			elif activo(&"medico_campo") == null:
				juego.hud.avisar("No hay médico que pueda venir", Hud.AMBAR, 3.0)
			elif curas <= 0:
				decir(&"medico_campo", "Ya no me quedan curas")
			else:
				decir(&"medico_campo", "Estás bien, no hace falta")


# --- Escenas ----------------------------------------------------------------------------

## Al llegar, en fila junto al helicóptero.
func bajar_de(lugar: Vector3) -> void:
	for i in gente.size():
		gente[i].poner(lugar + [Vector3(5.6, 0, 1.4), Vector3(6.8, 0, -2.6), Vector3(4.4, 0, -4.8)][i])
		gente[i].rotation.y = [-0.4, -1.1, 0.2][i]


func quietos(delta: float) -> void:
	for c in gente:
		c.postura = 1
		c._quieto(delta, c.rotation.y)


func presentarse() -> void:
	var o := activo(&"observador")
	if o != null:
		decir(&"observador", "Estoy contigo. Te marco a los que vea")
