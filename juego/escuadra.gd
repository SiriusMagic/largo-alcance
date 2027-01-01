class_name Escuadra
extends Node3D
## Los que van contigo, hasta tres, o todos en Protector: el observador marca y avisa, el de la radio sostiene la señal, el médico cura y el mecánico ayuda a reparar.

## Los cinco de siempre y los contactos de la base: cualquiera puede ir.
const ROLES: Array[StringName] = [&"francotirador", &"observador", &"operador_radio", &"medico_campo", &"mecanico", &"mando", &"medico", &"intendente", &"armero", &"intel", &"apoyo", &"temporada", &"meteorologo"]
const NOMBRE := {&"francotirador": "Tirador", &"observador": "Observador", &"operador_radio": "Radio", &"medico_campo": "Médico", &"mecanico": "Mecánico",
	&"mando": "Mando",
	&"medico": "Doctor",
	&"intendente": "Intendente",
	&"armero": "Armero",
	&"intel": "Inteligencia",
	&"apoyo": "Apoyo",
	&"temporada": "Suministros",
	&"meteorologo": "Meteorólogo"}
## Sitio de cada uno respecto a hacia dónde avanza la escuadra: x a la derecha, z hacia atrás.
const PUESTOS := {&"francotirador": Vector3(-5.0, 0, 1.2), &"observador": Vector3(-2.7, 0, -2.0), &"operador_radio": Vector3(4.0, 0, -3.2), &"medico_campo": Vector3(-1.2, 0, 4.8), &"mecanico": Vector3(2.4, 0, 3.0),
	&"mando": Vector3(3.4, 0, -0.6),
	&"medico": Vector3(-3.4, 0, 3.6),
	&"intendente": Vector3(1.0, 0, 5.4),
	&"armero": Vector3(4.6, 0, 2.0),
	&"intel": Vector3(-4.4, 0, -0.4),
	&"apoyo": Vector3(3.0, 0, -4.2),
	&"temporada": Vector3(-2.0, 0, 2.6),
	&"meteorologo": Vector3(5.2, 0, -1.0)}
const MIRA_HACIA := {&"francotirador": 0.10, &"observador": 0.25, &"operador_radio": -1.5, &"medico_campo": PI, &"mecanico": 1.6, &"mando": 0.6, &"medico": 2.6, &"intendente": 2.9, &"armero": 1.2, &"intel": 0.4, &"apoyo": -1.0, &"temporada": 1.8, &"meteorologo": -0.6}
const SE_PIERDE := 70.0             ## más lejos que esto, reaparece en su puesto
const SENAS_LEJOS := 130.0          ## con una seña dada: si te alejas más, vuelven contigo
const SE_ALEJA := 30.0              ## taparse no los separa de ti más que esto
const BUSCA_A: Array[float] = [2.6, 5.0, 8.0, 12.0, 16.5]     ## a qué distancias tantea una cubierta
const LE_TIRAN_A := 175.0           ## metros a los que ellos le tiran a la escuadra
const EMBOSCA := 85.0               ## metros a los que salta la emboscada
const VE_DE_DIA := 1300.0
const VE_DE_NOCHE := 800.0          ## con sus gafas
const PRECISION := 950.0            ## hasta dónde tiran con el rifle de precisión, de día y en el valle
const AVISA := 140.0                ## metros a los que avisa que uno se acerca
const VOZ := {&"francotirador": Color("d9a27c"), &"observador": Color("e8c35a"), &"operador_radio": Color("8fd0e8"), &"medico_campo": Color("9fd58a"), &"mecanico": Color("d8b0e0"),
	&"mando": Color("e2b48a"),
	&"medico": Color("8fd6b0"),
	&"intendente": Color("f0a8b4"),
	&"armero": Color("c9c07a"),
	&"intel": Color("9fb8f0"),
	&"apoyo": Color("f0c07a"),
	&"temporada": Color("a8dcd8"),
	&"meteorologo": Color("b8c8d8"), &"base": Color("f0a35a")}

## Lo que lleva cada uno al salir, y lo mínimo que se guarda para sí.
const LLEVA := {
	&"francotirador": {&"municion": 40, &"venda": 2, &"torniquete": 1, &"comida": 2, &"agua": 2, &"analgesico": 1, &"energia": 18.5},
	&"observador": {&"municion": 40, &"venda": 2, &"torniquete": 1, &"comida": 2, &"agua": 2, &"analgesico": 0, &"energia": 18.5},
	&"operador_radio": {&"municion": 90, &"venda": 2, &"torniquete": 1, &"comida": 2, &"agua": 2, &"analgesico": 0, &"energia": 37.0},
	&"medico_campo": {&"municion": 90, &"venda": 6, &"torniquete": 3, &"comida": 3, &"agua": 2, &"analgesico": 6, &"energia": 18.5},
	&"mecanico": {&"municion": 90, &"venda": 2, &"torniquete": 1, &"comida": 2, &"agua": 2, &"analgesico": 0, &"energia": 37.0},
	&"mando": {&"municion": 90, &"venda": 2, &"torniquete": 1, &"comida": 2, &"agua": 2, &"analgesico": 0, &"energia": 18.5},
	&"medico": {&"municion": 60, &"venda": 5, &"torniquete": 2, &"comida": 2, &"agua": 2, &"analgesico": 5, &"energia": 18.5},
	&"intendente": {&"municion": 180, &"venda": 5, &"torniquete": 2, &"comida": 5, &"agua": 5, &"analgesico": 2, &"energia": 37.0},
	&"armero": {&"municion": 90, &"venda": 2, &"torniquete": 1, &"comida": 2, &"agua": 2, &"analgesico": 0, &"energia": 18.5},
	&"intel": {&"municion": 90, &"venda": 2, &"torniquete": 1, &"comida": 2, &"agua": 2, &"analgesico": 0, &"energia": 18.5},
	&"apoyo": {&"municion": 90, &"venda": 2, &"torniquete": 1, &"comida": 2, &"agua": 2, &"analgesico": 0, &"energia": 37.0},
	&"temporada": {&"municion": 90, &"venda": 2, &"torniquete": 1, &"comida": 2, &"agua": 2, &"analgesico": 0, &"energia": 18.5},
	&"meteorologo": {&"municion": 90, &"venda": 2, &"torniquete": 1, &"comida": 2, &"agua": 2, &"analgesico": 0, &"energia": 37.0}}
const TOPE_WH := {&"francotirador": 18.5, &"observador": 18.5, &"operador_radio": 37.0, &"medico_campo": 18.5, &"mecanico": 37.0, &"mando": 18.5, &"medico": 18.5, &"intendente": 37.0, &"armero": 18.5, &"intel": 18.5, &"apoyo": 37.0, &"temporada": 18.5, &"meteorologo": 37.0}
const CALIBRE := {&"francotirador": &"c308", &"observador": &"c308", &"operador_radio": &"ligera", &"medico_campo": &"ligera", &"mecanico": &"ligera", &"mando": &"ligera", &"medico": &"ligera", &"intendente": &"ligera", &"armero": &"ligera", &"intel": &"ligera", &"apoyo": &"ligera", &"temporada": &"ligera", &"meteorologo": &"ligera"}
## [qué, letrero, objeto, cuánto por vez]
const RECURSOS: Array = [[&"municion", "Munición", &"", 10], [&"venda", "Vendas", &"venda", 1], [&"torniquete", "Torniquetes", &"torniquete", 1], [&"analgesico", "Analgésicos", &"analgesico", 1], [&"comida", "Raciones", &"racion", 1], [&"agua", "Agua", &"botella", 1], [&"energia", "Energía, Wh", &"", 5]]
const CON_ARTICULO := {&"operador_radio": "el de la radio", &"francotirador": "el tirador", &"observador": "el observador", &"medico_campo": "el médico", &"mecanico": "el mecánico", &"mando": "Tomás", &"medico": "Elías",
	&"intendente": "Inés", &"armero": "Ramiro", &"intel": "Darío", &"apoyo": "Gonzalo", &"temporada": "Mateo", &"meteorologo": "Julián"}
const TARDA_EL_PASE := 2.0

var juego: Principal
var gente: Array[Companero] = []
## La última seña que diste
var sena := &"orden_agrupar":
	set(v):
		var antes := sena
		sena = v
		if (antes == &"orden_francotirar") != (v == &"orden_francotirar"):
			for c in gente:
				c.armar(v == &"orden_francotirar")
			if v != &"orden_francotirar":
				juego.patrullas.terminar_oleada()
var metas := {}                     ## papel -> a dónde lo mandó la seña. Sin meta, va en su puesto
var tapados := {}                   ## papel -> encontró una roca donde cubrirse
var cara := 0.0                     ## hacia dónde miran al llegar
var fuego_libre := false            ## si no, solo tiran cuando los descubren
var curas := 4                      ## lo que le queda al médico
var de_noche := false
var _rumbo := 0.0                   ## hacia dónde avanza la escuadra
var _suelta := 0.0                  ## segundos de fuego que quedan de una emboscada
var _mira := 0.0
var _vigila := 0.0
var _turno := 0
var _callado := 0.0
var defiende := false               ## cada uno en su puesto del hospital
var perdidos: Array[StringName] = []     ## los que no se salvaron: vuelven en la próxima misión
var _busco_en := -1                 ## el cuadro en que alguien buscó cubierta: uno por cuadro
var _fuego := 1.0
var _cambia_ropa: Array[Companero] = []
var _antes := {}                    ## guardia -> a cuántos metros estaba
var _avisado := {}                  ## guardia -> cuándo se avisó de él


static func traje_de(rol: StringName, noche: bool, nevado := false) -> Dictionary:
	var t := Operador.TRAJE.duplicate()
	t[&"larga"] = &"carabina" if rol != &"francotirador" else &"fusil_762"
	t[&"gafas"] = &"puestas" if noche else &"arriba"
	t[&"rol"] = rol
	for c: Dictionary in Retratos.CONTACTOS:
		if c.id == rol:
			t.merge(c.cara, true)
	if nevado:
		# Al paso helado van de blanco y abrigados
		t.merge({&"patron": &"nieve", &"torso": &"parka", &"pantalon": &"termico", &"guantes": &"nieve_g", &"botas": &"nieve"}, true)
	return t


func _el_medico() -> StringName:
	var m := medico()
	return m.rol if m != null else &"medico_campo"


func _ready() -> void:
	_rumbo = juego.jugador.guinada
	var c4: bool = juego.campana.viene(&"medico_campo")
	var c2: bool = juego.campana.viene(&"medico")
	curas = (4 if c4 or not c2 else 0) + (2 if c2 else 0)
	for rol in ROLES:
		if rol in juego.campana.grupo():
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
	sena = &"orden_agrupar"
	metas.clear()
	tapados.clear()
	for c in gente:
		c.poner(_suelo_libre(juego.jugador.global_position, puesto_de(c.rol)) if juego.mundo.hospital == null else puesto_de(c.rol))      # nunca dentro de un muro
		c.rotation.y = _rumbo


func a_datos() -> Dictionary:
	return {"curas": curas, "perdidos": perdidos.duplicate(), "gente": gente.filter(func(c: Companero) -> bool: return not c.de_escolta).map(func(c: Companero) -> Dictionary:
		return {"rol": c.rol, "vida": c.vida if c.en_forma() else 25.0, "placas": c.placas.duplicate(), "repuestos": c.repuestos, "caidas": c.caidas, "cosas": c.cosas.duplicate(), "p": c.global_position})}


## Los que ya no estaban, se fueron con la gente o se perdieron, no vuelven a aparecer.
func de_datos(d: Dictionary) -> void:
	curas = d.get("curas", curas)
	perdidos.assign(d.get("perdidos", []))
	var suyos := {}
	for k: Dictionary in d.get("gente", []):
		suyos[k.rol] = k
	for c in gente.duplicate():
		if not suyos.has(c.rol):
			gente.erase(c)
			c.queue_free()
			continue
		var k: Dictionary = suyos[c.rol]
		c.vida = k.vida
		c.placas.assign(k.placas)
		c.repuestos = k.repuestos
		c.caidas = k.caidas
		c.cosas = k.cosas
		c.poner(k.p)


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
	var p: Vector3 = PUESTOS[rol] * (0.62 if sena == &"orden_sigilo" else 1.0)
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
	for c: Companero in gente.duplicate():
		c.avanzar(delta)
		var camara := j.camara_activa()
		var d := c.global_position.distance_to(camara.global_position)
		c.cada = 5 if d > 5.0 and not con_lente and not camara.is_position_in_frustum(c.global_position + Vector3(0, 1.0, 0)) else (2 if d > 28.0 else 1)
		# Los que están pegados al lente o a la cámara no tapan la imagen
		c.visible = not (con_lente and c.global_position.distance_to(j.global_position) < 16.0) and (c.global_position + Vector3(0, 1.2, 0)).distance_to(j.camara_activa().global_position) > 1.5
	_suelta -= delta
	if not metas.is_empty() and gente.all(func(c: Companero) -> bool: return not metas.has(c.rol) or c.global_position.distance_to(j.global_position) > SENAS_LEJOS):
		_agruparse()
		decir(_quien_habla(), "Te alejas mucho. Volvemos contigo", true)
	if sena == &"orden_emboscada" and _suelta <= 0.0:
		_ver_si_salta()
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
	_fuego -= delta
	if _fuego <= 0.0:
		_fuego_enemigo()
	if not _cambia_ropa.is_empty():
		var c: Companero = _cambia_ropa.pop_back()      # uno por cuadro: rehacer a todos juntos traba
		if is_instance_valid(c):
			c.armar(sena == &"orden_francotirar")


## Cae la noche, o amanece, en plena misión: se ponen o se levantan las gafas.
func cambiar_de_hora(noche: bool) -> void:
	if noche != de_noche:
		de_noche = noche
		_cambia_ropa.assign(gente)


## En sigilo solo se habla de lo urgente.
func decir(rol: StringName, texto: String, urgente := false) -> void:
	if sena == &"orden_sigilo" and not urgente:
		return
	var dice := Frases.variar(texto, juego.voces.ultima)
	if juego.hud.hablar(NOMBRE.get(rol, "Charlie Bravo"), dice, VOZ[rol], urgente):
		juego.voces.decir(rol, juego.hud.voz_texto, urgente, quien(rol))


# --- El observador ---------------------------------------------------------------

func alcance_de_vista() -> float:
	return (VE_DE_NOCHE if de_noche else VE_DE_DIA) * (0.75 if juego.clima.lluvia != Clima.Lluvia.NADA else 1.0)


## Busca a los que faltan marcar, unos pocos por vez, y marca también a los que están con él.
func _observar() -> void:
	var o: Node3D = activo(&"observador")
	var eres_tu: bool = juego.campana.personaje == &"observador"
	if eres_tu:
		o = juego.jugador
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
		if not _linea_de(o, g.centro()) or (eres_tu and not _de_frente(g)):
			continue
		var grupo := 0
		for x: Guardia in faltan:
			if x == g or (x.global_position.distance_to(g.global_position) < 45.0 and _linea_de(o, x.centro())):
				x.visto = true
				grupo += 1
		if eres_tu:
			return
		if _callado <= 0.0:
			decir(&"observador", "%s a %s, al %s" % ["Un talibán" if grupo == 1 else "%d talibanes" % grupo, metros_a(g, juego.jugador), rumbo_a(g, juego.jugador)])
			_callado = 5.0
		return


func _linea_de(quien_mira: Node3D, punto: Vector3) -> bool:
	if quien_mira is Companero:
		return (quien_mira as Companero).hay_linea(punto)
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(juego.jugador.ojos(), punto, 1)).is_empty()


## Si eres el observador, marcas a los que tienes delante.
func _de_frente(g: Guardia) -> bool:
	var de := g.global_position - juego.jugador.global_position
	return absf(angle_difference(juego.jugador.guinada + juego.jugador.mirada.x, atan2(-de.x, -de.z))) < 0.75


## Avisa de los que vienen, sobre todo por donde no estás mirando.
func _vigilar() -> void:
	var o := activo(&"observador")
	var avisa_a := AVISA
	if o == null and juego.campana.personaje == &"observador":
		# Los demás también avisan, pero ven menos lejos
		o = activo(_quien_habla())
		avisa_a = 80.0
	if o == null:
		return
	var quien_avisa := o.rol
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
		var viene := acorta > 0.5 and d < avisa_a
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
		decir(quien_avisa, "¡Nos tiran por detrás! %s" % _mayuscula(donde), true)
	elif _atras(elegido):
		decir(quien_avisa, "¡Detrás de nosotros! Uno %s" % donde, true)
	elif elegido.estado != Guardia.Estado.PATRULLA:
		decir(quien_avisa, "Uno nos busca %s. Al suelo" % donde, true)
	else:
		decir(quien_avisa, "Uno se acerca, %s" % donde, true)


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
	return rumbo_de(g.global_position - de_quien.global_position)


static func rumbo_de(de: Vector3) -> String:
	return ["norte", "noreste", "este", "sureste", "sur", "suroeste", "oeste", "noroeste"][posmod(roundi(atan2(de.x, -de.z) / (PI / 4.0)), 8)]


# --- Tiros -------------------------------------------------------------------------

## Solo tiran si ya los descubrieron, y nunca al jefe: ese es tuyo.
func a_quien_tira(c: Companero) -> Guardia:
	# En sigilo solo se defienden de cerca; replegándose, primero llegan
	if sena == &"orden_retirada" and c.va_en_camino():
		return null
	if sena == &"orden_francotirar":
		return _blanco_de_precision(c)
	var mejor: Guardia = null
	var menor := 80.0 if sena == &"orden_sigilo" else c.alcance()
	var libre := fuego_libre or _suelta > 0.0 or defiende
	for g in juego.patrullas.guardias:
		if g.en_pie and g.visible and not g.es_jefe and not g.en_panico and (g.estado == Guardia.Estado.ALERTA or (libre and (g.visto or (defiende and g.oleada)))):
			var d := g.global_position.distance_to(c.global_position)
			if d < menor and c.hay_linea(g.centro()):
				menor = d
				mejor = g
	return mejor


## Con el rifle de precisión: primero el que ya apuntaba, luego los más cercanos. Mira solo unos pocos por vez.
func _blanco_de_precision(c: Companero) -> Guardia:
	var sirve := func(g: Guardia) -> bool: return is_instance_valid(g) and g.en_pie and g.visible and not g.es_jefe and g.global_position.distance_to(c.global_position) < c.alcance()
	if c.blanco != null and sirve.call(c.blanco) and c.hay_linea(c.blanco.centro()):
		return c.blanco
	var otros := gente.map(func(x: Companero) -> Guardia: return x.blanco if x != c else null)
	var lista := juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return sirve.call(g) and (g.oleada or g.visto or g.marcado or g.estado == Guardia.Estado.ALERTA) and not g in otros)
	lista.sort_custom(func(a: Guardia, b: Guardia) -> bool: return a.global_position.distance_squared_to(c.global_position) < b.global_position.distance_squared_to(c.global_position))
	for g: Guardia in lista.slice(0, 6):
		if c.hay_linea(g.centro()):
			g.visto = true
			return g
	return null


## Dónde pegan ellos: casi siempre al torso.
func _zona_al_azar() -> StringName:
	var a := randf()
	return &"torso" if a < 0.76 else (&"cabeza" if a < 0.86 else (&"brazo" if a < 0.93 else &"pierna"))


## Con Tomás al mando se reparten los blancos y fallan menos.
func _con_mando() -> float:
	return (1.2 if juego.campana.viene(&"mando") else 1.0) * sqrt(3.0 / maxf(3.0, gente.size()))     # muchos juntos se estorban: si no, no te dejan nada


## Al llegar, Darío marca en el mapa a los jefes y a los más cercanos.
func informe_de_intel() -> void:
	if not juego.campana.viene(&"intel"):
		return
	var vivos := juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.en_pie and g.visible)
	vivos.sort_custom(func(a: Guardia, b: Guardia) -> bool: return a.global_position.distance_squared_to(juego.jugador.global_position) < b.global_position.distance_squared_to(juego.jugador.global_position))
	var n := 0
	for g: Guardia in vivos:
		if g.es_jefe or n < 4:
			n += int(not g.es_jefe)
			g.visto = true
	if n > 0 and activo(&"intel") != null:
		decir(&"intel", "Tengo a %d en el mapa. Son los más cercanos" % n)


## Julián avisa antes de que cambie el tiempo.
func aviso_del_tiempo(viene: Clima.Cielo) -> void:
	if activo(&"meteorologo") != null:
		decir(&"meteorologo", {Clima.Cielo.DESPEJADO: "En dos minutos se despeja: nos van a ver mejor", Clima.Cielo.NUBLADO: "En dos minutos se nubla", Clima.Cielo.LLUVIA: "En dos minutos llueve: tapará los pasos", Clima.Cielo.TORMENTA: "En dos minutos hay tormenta", Clima.Cielo.NIEBLA: "En dos minutos baja la niebla", Clima.Cielo.ARENA: "En dos minutos entra arena: tápate la cara",
			Clima.Cielo.NEVADA: "En dos minutos nieva", Clima.Cielo.VENTISCA: "En dos minutos entra la ventisca: busca refugio"}[viene])


func tira(c: Companero, g: Guardia) -> void:
	var d := g.global_position.distance_to(c.global_position)
	if not c.hay_linea(g.centro()):
		return                             # se metió detrás de algo justo ahora
	if sena == &"orden_francotirar":
		juego.sonar(&"tiro_308", -9.0, randf_range(0.95, 1.05))
		juego._bola(c.ojos() + c.ojos().direction_to(g.centro()) * 1.1, 0.12, Color(1.0, 0.86, 0.5, 0.9), 0.07, 0.0)
		juego.patrullas.se_oyo_un_tiro(c.global_position, false, 0.9)
		if randf() < clampf((0.80 if c.rol == &"francotirador" else 0.62) * (1.0 - d / 1500.0), 0.18, 0.80) * _con_mando():
			if g.recibir_bala(_zona_al_azar(), 62.0, true).cayo:
				decir(c.rol, "Cayó uno, a %s" % metros_a(g, juego.jugador))
		else:
			juego.patrullas.pego_una_bala(g.global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), c.global_position)
		return
	juego.deslumbrar(0.12)
	if fuego_libre or _suelta > 0.0:
		juego.patrullas.se_oyo_un_tiro(c.global_position, false, 0.8)
	juego.sonar(&"tiro_fusil", -11.0, randf_range(0.94, 1.06))
	juego._bola(c.ojos() + c.ojos().direction_to(g.centro()) * 0.9, 0.09, Color(1.0, 0.86, 0.5, 0.9), 0.07, 0.0)
	# Desde una emboscada tiran apoyados y con el blanco elegido
	var tino := (1.4 if sena == &"orden_emboscada" else 1.0) * (1.35 if c.rol == &"francotirador" else 1.0) * _con_mando()
	if randf() < clampf(0.48 * (1.0 - d / (c.alcance() * 1.2)), 0.05, 0.45) * tino:
		if g.recibir_bala(_zona_al_azar(), 50.0).cayo:
			decir(c.rol, "Cayó uno, al %s" % rumbo_a(g, juego.jugador))


## Se le rompió una placa: lo dice, y la lista lo marca.
func sin_placa(c: Companero) -> void:
	decir(c.rol, "Me rompieron la placa" if c.placas[1] > 0.0 else "¡Me quedé sin placas!", c.placas[1] <= 0.0)


## Un tiro que no te dio a ti puede darle a uno de ellos.
func les_tiran(g: Guardia) -> void:
	if randf() > 0.22:
		return
	var posibles := gente.filter(func(c: Companero) -> bool: return c.en_forma() and c.global_position.distance_to(juego.jugador.global_position) < 30.0 and lo_ven(g, c.ojos()))
	if not posibles.is_empty():
		_le_tira(g, posibles.pick_random(), 1.0)


## Los que atacan también les tiran a ellos, no solo a ti: unos pocos a la vez, y se paran a hacerlo.
func _fuego_enemigo() -> void:
	var tiran := juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.en_pie and not g.sujeto and g.visible and g.a_bordo == null and not g.en_panico and not (g.te_ve and g.turno) \
			and (g.estado == Guardia.Estado.ALERTA or (g.oleada and juego.patrullas.oleada)) and not g.estado in [Guardia.Estado.HUYE, Guardia.Estado.CUBRE])
	# Cuantos más son, más seguido; con un tope para que no sea una lluvia
	_fuego = randf_range(0.7, 1.3) / clampf(tiran.size() * 0.16, 0.35, 2.2 + 0.5 * Dificultad.nivel())
	if tiran.is_empty() or gente.is_empty():
		return
	for intento in 3:
		var g: Guardia = tiran.pick_random()
		var cerca := gente.filter(func(c: Companero) -> bool: return c.en_forma() and c.global_position.distance_to(g.global_position) < LE_TIRAN_A)
		if cerca.is_empty():
			continue
		var c: Companero = cerca.pick_random()
		# Escondido no le ven más que el sitio: a veces tiran ahí para que no se asome
		if not lo_ven(g, c.ojos()) and (randf() > 0.4 or not lo_ven(g, c.global_position + Vector3(0, 1.7, 0))):
			continue
		var d := g.global_position.distance_to(c.global_position)
		g.tirar_a(c)
		juego.sonar_en(&"tiro_762", g.ojos(), clampf(-10.0 - g.global_position.distance_to(juego.jugador.global_position) / 14.0, -30.0, -10.0), randf_range(0.93, 1.05))
		juego._bola(g.ojos() + g.ojos().direction_to(c.ojos()) * 0.9, 0.09, Color(1.0, 0.82, 0.45, 0.9), 0.07, 0.0)
		_le_tira(g, c, g.TINO.reduce(func(p: float, t: Array) -> float: return minf(p, t[1]) if d >= (t[0] as float) else p, 0.68) * 0.80 * (Dificultad.de("punteria") as float))
		return


func _le_tira(g: Guardia, c: Companero, tino: float) -> void:
	c.susto = randf_range(2.4, 4.2)
	c.quien_tira = g
	if randf() > tino * (1.0 - protegido(c)):
		return
	# Una de cada once entra por donde no hay placa
	if c.herir(randf_range(14.0, 22.0) * (Dificultad.de("dano") as float), randf() < 0.09):
		decir(c.rol, "¡Me dieron!", true)
		juego.hud.avisar("%s cayó: tienes %d s para salvarlo" % [NOMBRE[c.rol], roundi(c.agonia)], Hud.LED, 5.0)
	elif randf() < 0.35:
		decir(c.rol, Frases.LE_DIERON.pick_random(), true)


func lo_ven(g: Guardia, punto: Vector3) -> bool:
	return is_instance_valid(g) and not Nube.tapa(g.ojos(), punto) and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g.ojos(), punto, 1)).is_empty()


## Qué parte de los tiros se salva por estar cubierto o pegado al suelo.
func protegido(c: Companero) -> float:
	if c.en_cubierta():
		return 0.62 if c.asomado else 0.93
	if not metas.has(c.rol) or c.va_en_camino():
		return 0.35 if c._andando and not c.cubierta.is_empty() else (0.30 if c.postura == 2 and c.en_forma() else 0.0)
	if tapados.has(c.rol):
		return 0.75
	return 0.45 if c.postura == 2 else 0.0


# --- Cubrirse solos -------------------------------------------------------------------

## Tantea alrededor: una roca, un muro, unos sacos, lo que haya entre él y quien le tira. Lo mejor es algo bajo, para tirar por encima;
## detrás de algo alto se asoma por un lado. Uno por cuadro, que cuesta varios rayos.
func buscar_cubierta(c: Companero) -> bool:
	if _busco_en == Engine.get_physics_frames():
		return false
	_busco_en = Engine.get_physics_frames()
	c._otra_vez = 2.2
	var g := c.quien_tira if is_instance_valid(c.quien_tira) and c.quien_tira.en_pie and c.susto > 0.0 else c.blanco
	if g == null:
		g = amenaza()
	if g == null:
		return false
	var de := g.global_position + Vector3(0, 1.5, 0)
	var yo := c.global_position
	var centro: Vector3 = metas[c.rol] if metas.has(c.rol) else juego.jugador.global_position
	var hasta := 12.0 if metas.has(c.rol) else SE_ALEJA - 5.0
	var espacio := get_world_3d().direct_space_state
	var mejor := {}
	var menos := INF
	for k in BUSCA_A.size() + 1:
		if menos < BUSCA_A[mini(k, BUSCA_A.size() - 1)] and k > 0:
			break                              # más lejos ya no compensa
		var puntos: Array[Vector3] = []
		if k == 0:
			puntos.append(yo)
			puntos.append_array(_sitios_hechos(yo, de))
		else:
			var a0 := randf() * TAU
			for q in 8:
				puntos.append(yo + Vector3(cos(a0 + TAU * q / 8.0), 0, sin(a0 + TAU * q / 8.0)) * BUSCA_A[k - 1])
		for p in puntos:
			p.y = c._suelo(p.x, p.z) if k > 0 else p.y
			if absf(p.y - yo.y) > 3.0 and k > 0:
				continue
			var d := p.distance_to(yo)
			if d > menos or p.distance_to(centro) > hasta or gente.any(func(x: Companero) -> bool: return x != c and not x.cubierta.is_empty() and (x.cubierta.p as Vector3).distance_to(p) < 1.7):
				continue
			# Dentro de una casa no: la puerta puede estar cerrada o al otro lado. Tampoco donde hace un rato no pudo llegar
			if p.distance_to(c.no_llega) < 3.0 or juego.mundo.casas.any(func(x: Casa) -> bool: return not x is Hospital and p.distance_to(x.global_position) < 6.0 and x.adentro(p + Vector3(0, 0.5, 0))):
				continue
			var tapa := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(de, p + Vector3(0, 0.80, 0), 1))
			if tapa.is_empty() or not _cabe_uno(espacio, p):
				continue
			var hacia := _hacia(de - p)
			var asoma := Vector3.INF
			var tira_de_ahi := true
			if espacio.intersect_ray(PhysicsRayQueryParameters3D.create(de, p + Vector3(0, 1.55, 0), 1)).is_empty():
				asoma = Vector3.ZERO
			else:
				d += 2.5
				var lado := Basis(Vector3.UP, hacia) * Vector3(1, 0, 0)
				for s: float in [1.15, -1.15, 2.3, -2.3, 3.4, -3.4]:
					if _cabe_uno(espacio, p + lado * s) and espacio.intersect_ray(PhysicsRayQueryParameters3D.create(de, p + lado * s + Vector3(0, 1.5, 0), 1)).is_empty():
						asoma = lado * s
						d += absf(s) * 0.6
						break
				if asoma == Vector3.INF:
					# Tapa, pero desde ahí no se tira: solo vale para quien va mal
					d += 9.0 if c.vida > 55.0 else 1.0
					asoma = Vector3.ZERO
					tira_de_ahi = false
			if not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(yo + Vector3(0, 0.95, 0), p + Vector3(0, 0.95, 0), 1)).is_empty():
				d += 4.0                          # hay que rodear algo para llegar
			if d < menos:
				menos = d
				mejor = {"p": p, "asoma": asoma, "tira": tira_de_ahi, "fija": false, "hacia": hacia, "tipo": &"saco"}
	if mejor.is_empty():
		return false
	c.taparse(mejor)
	if randf() < 0.5:
		decir(c.rol, "¡Me cubro!")
	return true


## Las rocas de los alrededores y los puestos del hospital, que ya se sabe que tapan.
func _sitios_hechos(yo: Vector3, de: Vector3) -> Array[Vector3]:
	var lista: Array[Vector3] = []
	for r in juego.mundo.guaridas:
		if Vector2(r.x - yo.x, r.y - yo.z).length() < 18.0 and lista.size() < 5:
			var fuera := Vector2(r.x - de.x, r.y - de.z).normalized() * (r.z * 0.85 + 0.8)
			lista.append(Vector3(r.x + fuera.x, juego.mundo.altura(r.x + fuera.x, r.y + fuera.y), r.y + fuera.y))
	# Detrás de cada casa, a lo ancho
	for x in juego.mundo.casas:
		if not x is Hospital and Vector2(x.global_position.x - yo.x, x.global_position.z - yo.z).length() < 20.0:
			var va := Vector2(x.global_position.x - de.x, x.global_position.z - de.z).normalized()
			for s: Vector2 in [Vector2(5.0, -2.2), Vector2(5.0, 0.0), Vector2(5.0, 2.2), Vector2(4.2, 3.6), Vector2(4.2, -3.6)]:
				var c := Vector2(x.global_position.x, x.global_position.z) + va * s.x + va.orthogonal() * s.y
				lista.append(Vector3(c.x, juego.mundo.altura(c.x, c.y), c.y))
	if juego.mundo.hospital != null:
		for q in juego.mundo.hospital.puestos(false):
			if (q.p as Vector3).distance_to(yo) < 14.0 and (Basis(Vector3.UP, q.hacia) * Vector3(0, 0, -1)).dot((de - (q.p as Vector3)).normalized()) > 0.3:
				lista.append(q.p)
	return lista


## Desde donde está escondido ya no alcanza a ver a quien le tira: busca otro lado por donde asomarse. Falso si no hay.
func otro_lado(c: Companero) -> bool:
	var g := c.quien_tira
	if not is_instance_valid(g) or not g.en_pie:
		return true
	var p: Vector3 = c.cubierta.p
	var de := g.ojos()
	var espacio := get_world_3d().direct_space_state
	var lado := Basis(Vector3.UP, _hacia(de - p)) * Vector3(1, 0, 0)
	for s: float in [0.0, 1.15, -1.15, 2.3, -2.3, 3.4, -3.4]:
		var q := p + lado * s
		q.y = c._suelo(q.x, q.z)
		if espacio.intersect_ray(PhysicsRayQueryParameters3D.create(de, q + Vector3(0, 1.5, 0), 1)).is_empty() and _cabe_uno(espacio, q):
			c.cubierta.asoma = lado * s
			c.cubierta.tira = true
			return true
	return false


## Que no quede metido en una roca o en un muro.
static func _cabe_uno(espacio: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 0.26
	q.shape = bola
	q.transform.origin = p + Vector3(0, 0.75, 0)
	q.collision_mask = 1
	return espacio.intersect_shape(q, 1).is_empty()


# --- Los puestos del hospital ------------------------------------------------------------

## Cada uno a una ventana o a una trinchera. De noche, todos adentro. Los médicos se quedan en el piso de la gente.
func defender(noche := false) -> void:
	var h := juego.mundo.hospital
	if h == null:
		return
	if sena != &"orden_agrupar":
		sena = &"orden_agrupar"
	metas.clear()
	tapados.clear()
	_suelta = 0.0
	defiende = true
	var hay := h.puestos(noche)
	var quienes: Array[Companero] = gente.filter(func(c: Companero) -> bool: return not c.de_escolta)
	hay = hay.slice(0, maxi(quienes.size(), 1))
	for c in quienes:
		var mejor := {}
		var menos := INF
		for q: Dictionary in hay:
			var d := (q.p as Vector3).distance_to(c.global_position) + (60.0 if es_medico(c.rol) and q.afuera else 0.0) - (40.0 if c.rol in [&"francotirador", &"observador"] and q.piso >= 2 else 0.0)
			if d < menos:
				menos = d
				mejor = q
		hay.erase(mejor)
		if mejor.is_empty():
			continue
		c.puesto = {"p": mejor.p, "asoma": Vector3.ZERO, "tira": true, "fija": true, "hacia": mejor.hacia, "tipo": mejor.tipo, "afuera": mejor.afuera}
		c.taparse(c.puesto)


## Vuelven a ir contigo.
func dejar_puestos() -> void:
	if not defiende:
		return
	defiende = false
	for c in gente:
		c.puesto = {}
		c.soltar_cubierta()


## Un rincón de la planta baja, lejos de las ventanas, donde curarse.
func resguardo(c: Companero) -> Dictionary:
	var h := juego.mundo.hospital
	var p := h.to_global([Vector3(-8.0, 0, -2.0), Vector3(-4.4, 0, 2.0), Vector3(-1.6, 0, -2.6), Vector3(7.6, 0, 1.6), Vector3(5.0, 0, -2.4), Vector3(8.6, 0, -1.8)][gente.find(c) % 6])
	return {"p": p, "asoma": Vector3.ZERO, "tira": true, "fija": true, "hacia": randf() * TAU, "tipo": &"saco", "afuera": false, "adentro": true}


## Sin vendas o sin placas, y hay de dónde sacar: la caja a la que tiene que ir.
func caja_para(que: StringName) -> Cajas.Caja:
	var e := juego.encargo as Protector
	return e.cajas.con(que) if e != null and e.cajas != null else null


func saca_de_la_caja(c: Companero, que: StringName) -> void:
	var caja := caja_para(que)
	if caja == null:
		return
	var n := mini(2, caja.quedan)
	caja.quedan -= n
	if que == &"curas":
		c.cosas[&"venda"] += n
	else:
		c.repuestos += n


## Tu disparo: suelta a los que esperan en emboscada o por el flanco.
func dispaste() -> void:
	if sena in [&"orden_emboscada", &"orden_flanquear"]:
		_suelta = 20.0


## La emboscada salta sola cuando uno entra en la zona.
func _ver_si_salta() -> void:
	for g in juego.patrullas.guardias:
		if not g.en_pie or not g.visible or g.es_jefe:
			continue
		for c in gente:
			if c.en_forma() and g.global_position.distance_to(c.global_position) < EMBOSCA and c.hay_linea(g.centro()):
				g.visto = true
				_suelta = 20.0
				decir(_quien_habla(), "¡Ahora!", true)
				return


# --- El médico -----------------------------------------------------------------------

## El que cura: el médico de la escuadra, o el doctor de la base si es el que vino.
func medico() -> Companero:
	var m := activo(&"medico_campo")
	return m if m != null else activo(&"medico")


## Tú curas, si juegas con uno de los dos médicos.
func curas_tu() -> bool:
	return juego.campana.personaje in [&"medico_campo", &"medico"]


func hace_falta_curar() -> bool:
	var v := juego.vida
	return v.salud < 80.0 or not v.sangra.is_empty() or v.torcedura > 30.0 or v.sucia > 25.0


## El botón CURAR sale si el médico puede venir.
func puede_curarte() -> bool:
	if curas_tu():
		return curas > 0 and hace_falta_curar()
	var m := medico()
	return m != null and curas > 0 and m.estado == Companero.Estado.SIGUE and hace_falta_curar()


func pedir_cura() -> void:
	if not puede_curarte():
		return
	if curas_tu():
		juego.pasar_cosas("Curándote", func() -> void: curo(null))
		return
	var m := medico()
	m.paciente = null
	m.estado = Companero.Estado.ATIENDE
	decir(m.rol, "Voy. Quédate quieto")


static func es_medico(rol: StringName) -> bool:
	return rol in [&"medico_campo", &"medico"]


## Alguien ya está arrodillado a su lado: mientras tanto no se muere.
func lo_atienden(c: Companero) -> bool:
	return gente.any(func(x: Companero) -> bool: return x.estado == Companero.Estado.ATIENDE and x.paciente == c and x.global_position.distance_to(c.global_position) < 2.0)


## El médico va por los heridos aunque estén tirando: no tienen mucho tiempo. Si no hay médico o está ocupado, va el más cercano que tenga vendas.
func _atender_heridos() -> void:
	for h in heridos():
		if gente.any(func(x: Companero) -> bool: return x.estado == Companero.Estado.ATIENDE and x.paciente == h):
			continue
		var quien: Companero = null
		var menos := INF
		for x in gente:
			if not x.estado in [Companero.Estado.SIGUE, Companero.Estado.CARGA] or (x.tarea != Companero.Tarea.NADA and not (es_medico(x.rol) and x.tarea == Companero.Tarea.PLACA)) or x.de_escolta or x.vida < 25.0:
				continue
			var de_oficio := es_medico(x.rol) and curas > 0
			if not de_oficio and (x.cosas[&"venda"] as float) < 1.0:
				continue
			var d := x.global_position.distance_to(h.global_position) - (45.0 if de_oficio else 0.0)
			if d < menos and d < 75.0:
				menos = d
				quien = x
		if quien == null:
			continue
		quien.soltar_carga()
		quien.tarea = Companero.Tarea.NADA
		quien.asomado = false
		quien.blanco = null
		quien.paciente = h
		quien.estado = Companero.Estado.ATIENDE
		decir(quien.rol, "Voy con %s" % (CON_ARTICULO.get(h.rol, "el de la radio")))


## No llegó nadie a tiempo: por esta misión se acabó. En la próxima vuelve.
func se_pierde(c: Companero) -> void:
	gente.erase(c)
	perdidos.append(c.rol)
	metas.erase(c.rol)
	tapados.erase(c.rol)
	c.blanco = null
	juego.hud.avisar("Perdiste a %s por esta misión. Vuelve en la próxima" % NOMBRE[c.rol], Hud.LED, 7.0)
	if not gente.is_empty():
		decir(_quien_habla(), "Lo perdimos", true)


func curo(a: Companero, por: Companero = null) -> void:
	if a != null and a.en_forma():
		return
	if a != null and por != null and not (es_medico(por.rol) and curas > 0):
		por.cosas[&"venda"] = maxf(0.0, (por.cosas[&"venda"] as float) - 1.0)
	else:
		curas -= 1
	if a != null:
		a.levantar()
		decir(a.rol, "Ya puedo seguir. Gracias")
		return
	var v := juego.vida
	v.salud = minf(100.0, v.salud + 45.0)
	v.sangra.clear()
	v.torcedura = 0.0
	v.sucia = 0.0
	if curas_tu():
		juego.hud.avisar("Vida al %d %%. Te quedan %d curas" % [roundi(v.salud), curas], Colores.VERDE, 3.0)
		return
	decir(_el_medico(), "Listo: vida al %d %%. Me quedan %d curas" % [roundi(v.salud), curas] if curas != 1 else "Listo: vida al %d %%. Me queda una cura" % roundi(v.salud))


## El herido que tienes al lado, si el médico no puede con él.
func a_tu_lado() -> Companero:
	for c in heridos():
		if c.global_position.distance_to(juego.jugador.global_position) < 3.2:
			return c
	return null


## Lo atiendes tú, con lo que lleves. Falso si no llevas nada que sirva.
func atender(c: Companero) -> bool:
	if curas_tu() and curas > 0:
		curas -= 1
		c.levantar()
		decir(c.rol, "Gracias, doc. Ya puedo seguir")
		return true
	for id: StringName in [&"botiquin", &"primeros_auxilios", &"kit_medico", &"venda"]:
		if juego.inventario.gastar(id):
			c.levantar()
			decir(c.rol, "Gracias. Ya puedo seguir")
			return true
	return false


# --- Órdenes --------------------------------------------------------------------------

func _quien_habla() -> StringName:
	for c in gente:
		if c.en_forma():
			return c.rol
	return &"observador"


func ordenar(cual: StringName) -> void:
	var habla := _quien_habla()
	match cual:
		&"orden_fuego":
			fuego_libre = not fuego_libre
			if fuego_libre and sena in [&"orden_sigilo", &"orden_emboscada"]:
				_agruparse()
			decir(habla, "Fuego libre: tiramos a los que tengamos cerca" if fuego_libre else "Solo tiramos si nos ven", true)
			return
		&"orden_curar":
			if puede_curarte():
				pedir_cura()
			elif medico() == null and not curas_tu():
				juego.hud.avisar("No hay médico que pueda venir", Hud.AMBAR, 3.0)
			elif curas_tu():
				juego.hud.avisar("No te quedan curas" if curas <= 0 else "Estás bien, no hace falta", Hud.AMBAR, 2.5)
			elif curas <= 0:
				decir(_el_medico(), "Ya no me quedan curas", true)
			else:
				decir(_el_medico(), "Estás bien, no hace falta", true)
			return
	if cual == &"orden_cubrirse" and juego.mundo.hospital != null and juego.mundo.hospital.en_zona(juego.jugador.global_position):
		defender(de_noche)
		decir(habla, "Cada uno a su puesto", true)
		return
	dejar_puestos()
	for c in gente:
		c.soltar_cubierta()
	var otra_vez := sena == cual and not metas.is_empty()
	var enemigo := amenaza()
	var j := juego.jugador
	sena = cual
	_suelta = 0.0
	tapados.clear()
	cara = j.guinada + j.mirada.x
	if enemigo != null:
		cara = _hacia(enemigo.global_position - j.global_position)
	for c in gente:
		c.nueva_meta()
	match cual:
		&"orden_agrupar":
			_agruparse()
			decir(habla, "Vamos contigo", true)
		&"orden_alto":
			_quedarse()
			decir(habla, "Alto. Esperamos aquí", true)
		&"orden_emboscada":
			fuego_libre = false
			_quedarse()
			decir(habla, "Emboscada. Tiramos cuando entren o cuando tú dispares", true)
		&"orden_sigilo":
			fuego_libre = false
			metas.clear()
			decir(habla, "En silencio, pegados a ti", true)
		&"orden_avanzar":
			cara = j.guinada + j.mirada.x
			_avanzar_grupo(otra_vez, habla)
		&"orden_retirada":
			var de := j.global_position
			var atras := Basis(Vector3.UP, cara) * Vector3(0, 0, 45.0)
			_repartir(de + atras)
			decir(habla, "¡Nos replegamos al %s!" % rumbo_de(atras), true)
		&"orden_cubrirse":
			_quedarse()
			var rocas := 0
			for c in gente:
				rocas += 1 if _buscar_roca(c, enemigo) else 0
			decir(habla, "¡A cubierto!" if rocas > 0 else "No hay dónde cubrirse. ¡Al suelo!", true)
		&"orden_flanquear":
			fuego_libre = false
			_flanquear(enemigo, habla)
		&"orden_francotirar":
			_en_linea()
			if not j.con_lente():
				juego.empunar_la_de_mira()
			juego.patrullas.empezar_oleada(cara)
			decir(habla, "Todos con el rifle de precisión. Que vengan", true)


## Acostados uno al lado del otro, mirando al frente.
func _en_linea() -> void:
	metas.clear()
	var lado := Basis(Vector3.UP, cara) * Vector3(1, 0, 0)
	var i := 0
	for c in gente:
		var x := (4.5 + 4.0 * (i / 2)) * (-1.0 if i % 2 == 0 else 1.0)
		metas[c.rol] = _suelo_libre(c.global_position, juego.jugador.global_position + lado * x)
		i += 1


func _agruparse() -> void:
	sena = &"orden_agrupar"
	metas.clear()
	tapados.clear()
	_suelta = 0.0


func _quedarse() -> void:
	metas.clear()
	for c in gente:
		metas[c.rol] = c.global_position


## El que conocen y tienen más cerca. Nada si no han visto a nadie.
func amenaza() -> Guardia:
	var mejor: Guardia = null
	var menor := 600.0
	for g in juego.patrullas.guardias:
		if g.en_pie and g.visible and (g.visto or g.marcado or g.estado == Guardia.Estado.ALERTA):
			var d := g.global_position.distance_to(juego.jugador.global_position)
			if d < menor:
				menor = d
				mejor = g
	return mejor


static func _hacia(v: Vector3) -> float:
	return atan2(-v.x, -v.z)


## Reparte al grupo alrededor de un punto, mirando hacia `cara`.
func _repartir(centro: Vector3, quienes: Array[Companero] = gente) -> void:
	const ABIERTOS := {&"francotirador": Vector3(-0.5, 0, -7.0), &"observador": Vector3(-6.0, 0, -1.0), &"operador_radio": Vector3(6.5, 0, 0.0), &"medico_campo": Vector3(0.5, 0, 6.0), &"mecanico": Vector3(4.0, 0, 5.0), &"mando": Vector3(4.5, 0, -3.0), &"medico": Vector3(-4.5, 0, 4.5), &"intendente": Vector3(3.0, 0, 6.5), &"armero": Vector3(7.0, 0, 3.0), &"intel": Vector3(-6.5, 0, 2.5), &"apoyo": Vector3(3.5, 0, -6.0), &"temporada": Vector3(-3.0, 0, -5.0), &"meteorologo": Vector3(6.0, 0, -4.0)}
	for c in quienes:
		metas[c.rol] = _suelo_libre(c.global_position, centro + Basis(Vector3.UP, cara) * (ABIERTOS[c.rol] as Vector3))


func _avanzar_grupo(otra_vez: bool, habla: StringName) -> void:
	var j := juego.jugador
	var desde := j.global_position
	if otra_vez:
		desde = Vector3.ZERO
		for r: StringName in metas:
			desde += (metas[r] as Vector3) / metas.size()
	var frente := Basis(Vector3.UP, cara) * Vector3(0, 0, -1)
	if (desde + frente * 45.0).distance_to(j.global_position) > SENAS_LEJOS - 25.0:
		decir(habla, "Más lejos te perdemos. Acércate", true)
		return
	_repartir(desde + frente * 45.0)
	decir(habla, "Avanzamos al %s" % rumbo_de(frente), true)


## Dos abren por un costado y esperan tu disparo; el observador se queda contigo.
func _flanquear(enemigo: Guardia, habla: StringName) -> void:
	var j := juego.jugador
	metas.clear()
	var van: Array[Companero] = gente.filter(func(c: Companero) -> bool: return c.en_forma() and c.rol != &"observador")
	if van.is_empty():
		van = gente.filter(func(c: Companero) -> bool: return c.en_forma())
	if van.is_empty():
		return
	var frente := Basis(Vector3.UP, cara) * Vector3(0, 0, -1)
	var lejos := 120.0 if enemigo == null else enemigo.global_position.distance_to(j.global_position)
	var lado := 1.0
	if _peligro(j.global_position + frente * lejos * 0.6 + _al_lado(frente) * 70.0) > _peligro(j.global_position + frente * lejos * 0.6 - _al_lado(frente) * 70.0):
		lado = -1.0
	var punto := j.global_position + frente * minf(lejos * 0.45, 55.0) + _al_lado(frente) * lado * 65.0
	var mira_a := j.global_position + frente * lejos
	cara = _hacia(mira_a - punto)
	_repartir(punto, van)
	decir(habla, "Abrimos por el %s. Tiramos cuando tú dispares" % rumbo_de(_al_lado(frente) * lado), true)


static func _al_lado(frente: Vector3) -> Vector3:
	return Vector3(-frente.z, 0, frente.x)


## Cuántos conocidos hay cerca de un punto.
func _peligro(p: Vector3) -> int:
	return juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.en_pie and (g.visto or g.marcado) and Vector2(g.global_position.x - p.x, g.global_position.z - p.z).length() < 70.0).size()


## La roca más cercana que tape a uno agachado, por el lado contrario del enemigo.
func _buscar_roca(c: Companero, enemigo: Guardia) -> bool:
	var yo := Vector2(c.global_position.x, c.global_position.z)
	var mejor := Vector3.ZERO
	var menor := 28.0
	for r in juego.mundo.guaridas:
		var d := yo.distance_to(Vector2(r.x, r.y))
		if d < menor and not tapados.values().has(r):
			menor = d
			mejor = r
	if menor >= 28.0:
		return false
	var roca := Vector3(mejor.x, 0, mejor.y)
	var de := (enemigo.global_position if enemigo != null else c.global_position + Basis(Vector3.UP, cara) * Vector3(0, 0, -200)) - roca
	de.y = 0.0
	var p := roca - de.normalized() * (mejor.z * 0.85 + 0.9)
	p.y = juego.mundo.altura(p.x, p.z)
	metas[c.rol] = p
	tapados[c.rol] = mejor
	return true


## El punto pedido, o uno más cerca si ahí hay una roca, una casa o una cuesta muy brava.
func _suelo_libre(desde: Vector3, hasta: Vector3) -> Vector3:
	var espacio := get_world_3d().direct_space_state
	for k: float in [1.0, 0.9, 0.8, 0.65, 0.5, 0.35]:
		var p := desde.lerp(hasta, k)
		p.y = juego.mundo.altura(p.x, p.z)
		var brava := absf(juego.mundo.altura(p.x + 1.5, p.z) - juego.mundo.altura(p.x - 1.5, p.z)) > 3.0 or absf(juego.mundo.altura(p.x, p.z + 1.5) - juego.mundo.altura(p.x, p.z - 1.5)) > 3.0
		var toca := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 9, 0), p + Vector3(0, 0.6, 0), 1))
		if not brava and toca.is_empty():
			return p
	return desde


# --- Escenas ----------------------------------------------------------------------------

## Al llegar, en fila junto al helicóptero.
func bajar_de(lugar: Vector3) -> void:
	for i in gente.size():
		# De a cuatro; si van más, en filas detrás
		gente[i].poner(lugar + [Vector3(5.6, 0, 1.4), Vector3(6.8, 0, -2.6), Vector3(4.4, 0, -4.8), Vector3(7.6, 0, 0.6)][i % 4] + Vector3(2.6, 0, 1.2) * (i / 4))
		gente[i].rotation.y = [-0.4, -1.1, 0.2, -0.8][i % 4]


func quietos(delta: float) -> void:
	for c in gente:
		c.postura = 1
		c._quieto(delta, c.rotation.y)


func presentarse() -> void:
	informe_de_intel.call_deferred()
	var o := activo(&"observador")
	if o != null:
		decir(&"observador", "Estoy contigo. Te marco a los que vea")
	elif not gente.is_empty():
		decir(_quien_habla(), "Aquí estamos, contigo")


# --- Dar y pedir ----------------------------------------------------------------------

## El que tienes al lado, de pie, para pasarse cosas.
func para_tratar() -> Companero:
	var mejor: Companero = null
	for c in gente:
		var d := c.global_position.distance_to(juego.jugador.global_position)
		if c.en_forma() and c.blanco == null and d < 3.4 and (mejor == null or d < mejor.global_position.distance_to(juego.jugador.global_position)):
			mejor = c
	return mejor


func reserva(c: Companero, que: StringName) -> float:
	match que:
		&"municion":
			return 5.0 if c.rol == &"observador" else 15.0
		&"energia":
			return 3.0 if c.rol == &"operador_radio" else 1.0
		&"venda":
			return 1.0 if c.vida < 60.0 else 0.0
	return 0.0


## Cuánto llevas tú de eso que a él le sirva.
func tienes(c: Companero, que: StringName) -> float:
	var inv := juego.inventario
	match que:
		&"municion":
			return inv.sueltas(CALIBRE[c.rol])
		&"energia":
			var b := inv.bateria()
			return 0.0 if b == null else b.estado / 100.0 * (b.dato("wh") as float)
		&"agua":
			return inv.cuantos(&"botella") + inv.cuantos(&"agua")
	return inv.cuantos(_objeto(que))


static func _objeto(que: StringName) -> StringName:
	for r: Array in RECURSOS:
		if r[0] == que:
			return r[2]
	return &""


## Verdadero si alguna de tus armas dispara lo que él lleva.
func calibre_sirve(c: Companero) -> bool:
	for arma in juego.armas():
		if CALIBRE[c.rol] in juego.inventario.tipos_de(arma):
			return true
	return false


## Devuelve lo que contesta. Falso primero si no se pudo.
func pedir(c: Companero, que: StringName) -> Array:
	var inv := juego.inventario
	var por_vez: float = RECURSOS.filter(func(r: Array) -> bool: return r[0] == que)[0][3]
	if que == &"municion" and not calibre_sirve(c):
		return [false, "La mía es %s: no entra en tus armas" % Objeto.BALAS[CALIBRE[c.rol]].nombre]
	var libre: float = c.cosas[que] - reserva(c, que)
	if libre < 0.5:
		return [false, "Negativo, estoy sin reservas" if c.cosas[que] > 0 else "No me queda"]
	var va := minf(por_vez, libre)
	if que == &"energia":
		var b := inv.bateria()
		if b == null:
			return [false, "No llevas cargador donde pasarla"]
		var cabe: float = (b.dato("wh") as float) * (1.0 - b.estado / 100.0)
		va = minf(va, cabe)
		if va < 0.2:
			return [false, "Tu cargador ya está lleno"]
		b.estado += va / (b.dato("wh") as float) * 100.0
	else:
		var o := Objeto.nuevo(Objeto.BALAS[CALIBRE[c.rol]].caja if que == &"municion" else _objeto(que), roundi(va))
		if not inv.guardar(o):
			return [false, "No tienes dónde llevarlo"]
	c.cosas[que] -= va
	if que == &"municion":
		return [true, "Toma %d balas" % roundi(va)]
	if que == &"energia":
		return [true, "Te pasé %s Wh" % Hud.decimal(va)]
	return [true, "Toma, es lo último que tengo" if c.cosas[que] - reserva(c, que) < 0.5 else "Toma. Me quedan %d" % roundi(c.cosas[que])]


func dar(c: Companero, que: StringName) -> Array:
	var inv := juego.inventario
	var por_vez: float = RECURSOS.filter(func(r: Array) -> bool: return r[0] == que)[0][3]
	var va := minf(por_vez, tienes(c, que))
	if va < 0.5:
		return [false, "No tienes de eso para darle"]
	match que:
		&"energia":
			va = minf(va, (TOPE_WH[c.rol] as float) - c.cosas[que])
			if va < 0.2:
				return [false, "Voy lleno, guárdala"]
			var b := inv.bateria()
			b.estado -= va / (b.dato("wh") as float) * 100.0
		&"municion":
			for i in roundi(va):
				inv.gastar(Objeto.BALAS[CALIBRE[c.rol]].caja)
		&"agua":
			if not inv.gastar(&"botella"):
				inv.gastar(&"agua")
		_:
			inv.gastar(_objeto(que))
	c.cosas[que] += va
	if que == &"venda" and c.vida < 100.0:
		c.cosas[que] -= 1
		c.vida = minf(100.0, c.vida + 30.0)
		return [true, "Gracias, me la pongo ahora"]
	return [true, "Recibido, gracias"]


## El panel pasa de tu mochila a la del operador de radio, o vuelve.
func pasar_panel(c: Companero) -> Array:
	var inv := juego.inventario
	if c.con_panel:
		if not inv.panel.objetos.is_empty() or inv.espaldar.objetos.is_empty():
			return [false, "Tu mochila no puede llevarlo ahora"]
		c.con_panel = false
		inv.panel.poner(Objeto.nuevo(&"panel_solar"), Vector2i.ZERO)
		return [true, "Ahí tienes tu panel"]
	if not inv.traer(inv.panel) or juego.energia.modo == Energia.Modo.AL_SOL:
		return [false, "No llevas el panel contigo"]
	inv.panel.quitar(inv.panel.objetos[0])
	c.con_panel = true
	return [true, "Con esto la radio aguanta: sube la señal"]
