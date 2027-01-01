class_name Voces
extends Node
## Las voces de tu escuadra y de la base. Dos maneras: la del teléfono, con las voces en español que ya tenga, o las grabadas del juego.
## Una a la vez: lo urgente corta, y lo demás espera callado. El texto sale siempre, aunque la voz esté apagada.

enum {APAGADAS, DEL_TELEFONO, GRABADAS}
const CERCA := 24.0                    ## metros: hasta aquí la voz sale de donde está; más lejos, por la radio
## papel -> [voz de mujer, tono con la del teléfono, rapidez, tono de la grabada, cuál de las voces del teléfono]
const TIMBRE := {
	&"francotirador": [false, 0.92, 1.00, 0.80, 0], &"observador": [false, 1.08, 1.10, 0.88, 1], &"operador_radio": [false, 1.00, 1.06, 0.84, 2], &"medico_campo": [false, 0.84, 0.98, 0.76, 0],
	&"mecanico": [false, 0.78, 1.02, 0.72, 1], &"mando": [false, 0.88, 0.96, 0.78, 2], &"medico": [false, 0.96, 0.94, 0.82, 1], &"intendente": [true, 1.08, 1.06, 1.04, 0],
	&"armero": [false, 0.74, 0.92, 0.70, 0], &"intel": [false, 1.04, 0.98, 0.86, 2], &"apoyo": [false, 1.12, 1.12, 0.91, 0], &"temporada": [false, 0.90, 1.08, 0.79, 1],
	&"meteorologo": [false, 1.02, 0.90, 0.83, 0], &"base": [false, 0.94, 1.08, 0.77, 2]}
const DE_HOMBRE := ["-esd", "-esf", "-eed", "-eef", "smtm"]        ## cómo se llaman las de hombre en los motores más comunes
const DE_MUJER := ["-esc", "-sfb", "-eea", "-eec", "-eee", "smtf", "female"]
const CADA_CHARLA := Vector2(60.0, 110.0)

var juego: Principal
var hombres: Array[String] = []
var mujeres: Array[String] = []
var ultima := ""                       ## lo último que sonó: no se repite seguido
var habla_hasta := 0.0
var _urge := false
var _reloj := 0.0
var _busca := 0.0
var _intentos := 0
var _charla: Array = []                ## [[papel, texto]] que faltan por decir
var _falta_charla := 45.0
var _dichas: Array[int] = []           ## charlas ya usadas en esta salida
var _quejado := {}                     ## a quién le oíste quejarse y cuándo
var _cerca := AudioStreamPlayer3D.new()
var _radio := AudioStreamPlayer.new()
var _queja := AudioStreamPlayer3D.new()
var _por_radio := false
var _sigue: AudioStream                ## el rumbo que va detrás de la frase grabada


func _ready() -> void:
	for v: AudioStreamPlayer3D in [_cerca, _queja]:
		v.unit_size = 9.0
		v.max_distance = 90.0
		v.bus = &"Voz"
		add_child(v)
	_radio.bus = &"Radio"
	add_child(_radio)
	_cerca.finished.connect(_seguir_frase)
	_radio.finished.connect(_seguir_frase)


func _exit_tree() -> void:
	callar()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_PAUSED and is_inside_tree():
		callar()


static func hay_telefono() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and OS.has_feature("mobile")


## Las del teléfono tardan un momento en estar listas: se piden varias veces, sin apuro. Si no hay en español, quedan las grabadas.
func _buscar_voces() -> void:
	_intentos += 1
	ordenar_voces(DisplayServer.tts_get_voices())


func ordenar_voces(todas: Array) -> void:
	var de: Array = todas.filter(func(v: Dictionary) -> bool:
		return (v.get("language", "") as String).to_lower().begins_with("es") and not "network" in (v.get("id", "") as String).to_lower())
	# Primero las de América
	de.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ea: bool = (a.language as String).to_lower().ends_with("es")
		var eb: bool = (b.language as String).to_lower().ends_with("es")
		return not ea and eb if ea != eb else String(a.id) < String(b.id))
	hombres.clear()
	mujeres.clear()
	var otras: Array[String] = []
	for v: Dictionary in de:
		var id := (v.id as String).to_lower()
		if DE_MUJER.any(func(p: String) -> bool: return p in id):
			mujeres.append(v.id)
		elif DE_HOMBRE.any(func(p: String) -> bool: return p in id):
			hombres.append(v.id)
		else:
			otras.append(v.id)
	if hombres.is_empty():
		hombres = otras.duplicate() if not otras.is_empty() else mujeres.duplicate()
	if mujeres.is_empty():
		mujeres = otras.duplicate() if not otras.is_empty() else hombres.duplicate()


## Cuál de las dos toca ahora.
func manera() -> int:
	if Ajustes.voces == DEL_TELEFONO and hombres.is_empty():
		return GRABADAS
	return Ajustes.voces


func hablando() -> bool:
	return _reloj < habla_hasta


func callar() -> void:
	habla_hasta = 0.0
	_sigue = null
	_charla.clear()
	_cerca.stop()
	_radio.stop()
	if not hombres.is_empty():
		DisplayServer.tts_stop()


func _process(delta: float) -> void:
	_reloj += delta
	if Ajustes.voces == DEL_TELEFONO and hombres.is_empty() and _intentos < 8 and hay_telefono():
		_busca -= delta
		if _busca <= 0.0:
			_busca = 1.5
			_buscar_voces()
	_charlar(delta)


## Dice algo en voz alta. Verdadero si se va a oír.
func decir(rol: StringName, texto: String, urgente := false, donde: Node3D = null) -> bool:
	if urgente and not _charla.is_empty():
		_charla.clear()
	if Ajustes.voces == APAGADAS or "kshh" in texto or (texto == ultima and _reloj < habla_hasta + 20.0):
		return false
	if (rol == &"base" and not Ajustes.oye_base) or (rol == &"observador" and not Ajustes.oye_observador):
		return false
	if hablando() and not (urgente and not _urge):
		return false
	var lejos := 0.0 if donde == null else donde.global_position.distance_to(juego.jugador.global_position)
	var por_radio := rol == &"base" or lejos > CERCA
	var t: Array = TIMBRE.get(rol, TIMBRE[&"observador"])
	_sigue = null
	_por_radio = por_radio
	_cerca.stop()
	_radio.stop()
	ultima = texto
	_urge = urgente
	if manera() == DEL_TELEFONO:
		var lista: Array[String] = mujeres if t[0] else hombres
		var vol := (Ajustes.vol_maestro / 100.0) * (Ajustes.vol_radio if por_radio else Ajustes.vol_voz) * (0.80 if por_radio else lerpf(1.0, 0.55, clampf(lejos / CERCA, 0.0, 1.0)))
		if por_radio:
			juego.sonar(&"clic_radio", -14.0)
		var rapido: float = t[2] * (1.18 if urgente else 1.04)
		DisplayServer.tts_speak(Frases.hablado(texto), lista[(t[4] as int) % lista.size()], roundi(vol), t[1], rapido, 0, true)
		habla_hasta = _reloj + 0.6 + texto.length() * 0.066 / rapido
		return true
	var suena: Array[AudioStream] = Voces.grabada(texto.replace(Operaciones.enemigo(true), "talibanes").replace(Operaciones.enemigo(), "talibán"))
	if suena.is_empty():
		# Nadie grabó eso: un murmullo por la radio, y el texto dice lo demás
		juego.murmurar(rol == &"base")
		habla_hasta = _reloj + 1.4
		return true
	var tono: float = t[3]
	_sigue = suena[1] if suena.size() > 1 else null
	var dura := (suena[0] as AudioStream).get_length() + (0.0 if _sigue == null else _sigue.get_length())
	habla_hasta = _reloj + dura / tono + 0.25
	if por_radio:
		_radio.stream = suena[0]
		_radio.pitch_scale = tono
		_radio.play()
	else:
		if donde != null:
			_cerca.global_position = donde.global_position + Vector3(0, 1.6, 0)
		else:
			_cerca.global_position = juego.jugador.camara_activa().global_position
		_cerca.stream = suena[0]
		_cerca.pitch_scale = tono
		_cerca.bus = Acustica.VOZ_TAPADA if donde != null and juego.acustica.tapado(_cerca.global_position) else &"Voz"
		_cerca.play()
	return true


func _seguir_frase() -> void:
	if _sigue == null:
		return
	var v: Node = _radio if _por_radio else _cerca
	v.set("stream", _sigue)
	_sigue = null
	v.call("play")


## [frase] o [frase, rumbo]; vacío si no hay nada parecido.
static func grabada(texto: String) -> Array[AudioStream]:
	var lista: Array[AudioStream] = []
	if ResourceLoader.exists(Frases.archivo(texto)):
		lista.append(load(Frases.archivo(texto)))
		return lista
	for p: Array in Frases.PARECIDAS:
		if p[0] in texto and ResourceLoader.exists(Frases.archivo(p[1])):
			lista.append(load(Frases.archivo(p[1])))
			for k in Frases.RUMBOS.size():
				if texto.ends_with(Frases.RUMBOS[k]) and ResourceLoader.exists(Frases.archivo(Frases.RUMBOS[k])):
					lista.append(load(Frases.archivo(Frases.RUMBOS[k])))
			break
	return lista


## Un enemigo herido se queja, si lo tienes cerca. Es un quejido corto, no una frase.
func grito(g: Guardia) -> void:
	if Ajustes.voces == APAGADAS or _queja.playing or _reloj - (_quejado.get(g, -INF) as float) < 6.0 or g.global_position.distance_to(juego.jugador.global_position) > 80.0:
		return
	var cual: String = "¡Ah, mi pierna!" if g.pierna_mal and randf() < 0.4 else ("¡Ah, mi brazo!" if g.brazo_mal and randf() < 0.4 else ["¡Ay!", "¡Me hirieron!"].pick_random())
	if not ResourceLoader.exists(Frases.archivo(cual)):
		return
	_quejado[g] = _reloj
	_queja.global_position = g.global_position + Vector3(0, 1.5, 0)
	_queja.stream = load(Frases.archivo(cual))
	_queja.pitch_scale = 0.68 + 0.05 * (absi(g.get_instance_id()) % 4)
	_queja.bus = Acustica.VOZ_TAPADA if juego.acustica.tapado(_queja.global_position) else &"Voz"
	_queja.play()


# --- Charlas -----------------------------------------------------------------------------------

## Si no hay peligro: nadie los busca, no apuntas, no van en silencio y nadie está hablando.
func hay_calma() -> bool:
	var e := juego.escuadra
	if not is_instance_valid(e) or not Ajustes.charlas or (juego.encargo is Protector and (juego.encargo as Protector).fase > Protector.Fase.LLEGADA) or e.sena in [&"orden_sigilo", &"orden_emboscada", &"orden_francotirar", &"orden_retirada"]:
		return false
	if juego.jugador.apuntando or juego.jugador.con_lente() or juego.hud.canal or juego.en_escena() or juego.hud.voz_puesta() or juego.vida.salud < 40.0:
		return false
	var yo := juego.jugador.global_position
	return not juego.patrullas.guardias.any(func(g: Guardia) -> bool:
		return g.en_pie and g.visible and (g.estado != Guardia.Estado.PATRULLA or g.global_position.distance_to(yo) < 160.0))


func _charlar(delta: float) -> void:
	if juego == null or not is_instance_valid(juego.escuadra):
		return
	if not _charla.is_empty():
		if hablando() or juego.hud.voz_puesta():
			return
		if not hay_calma():
			_charla.clear()
			return
		var va: Array = _charla.pop_front()
		if juego.escuadra.activo(va[0]) != null:
			juego.escuadra.decir(va[0], va[1])
		return
	_falta_charla -= delta
	if _falta_charla > 0.0 or hablando():
		return
	if not hay_calma():
		_falta_charla = 8.0
		return
	_falta_charla = randf_range(CADA_CHARLA.x, CADA_CHARLA.y)
	_charla = elegir_charla(juego.escuadra.gente.filter(func(c: Companero) -> bool: return c.en_forma()).map(func(c: Companero) -> StringName: return c.rol))


## Una que no se haya dicho hoy y que puedan decir los que van.
func elegir_charla(van: Array) -> Array:
	if van.is_empty():
		return []
	if van.size() == 1:
		return [[van[0], Frases.variar(Frases.SOLOS.filter(func(t: String) -> bool: return t != ultima).pick_random(), "")]]
	var pueden: Array[int] = []
	for i in Frases.CHARLAS.size():
		var c: Array = Frases.CHARLAS[i]
		if not i in _dichas and (c[0] == &"" or c[0] in van) and (c[1] == &"" or c[1] in van):
			pueden.append(i)
	if pueden.is_empty():
		_dichas.clear()
		return []
	# Las propias de quien va salen más que las de cualquiera
	var propias := pueden.filter(func(i: int) -> bool: return Frases.CHARLAS[i][0] != &"")
	var i: int = propias.pick_random() if not propias.is_empty() and randf() < 0.6 else pueden.pick_random()
	_dichas.append(i)
	var c: Array = Frases.CHARLAS[i]
	var a: StringName = c[0] if c[0] != &"" else van.filter(func(r: StringName) -> bool: return r != c[1]).pick_random()
	var b: StringName = c[1] if c[1] != &"" else van.filter(func(r: StringName) -> bool: return r != a).pick_random()
	var lineas: Array = []
	for k in (c[2] as Array).size():
		lineas.append([a if k % 2 == 0 else b, c[2][k]])
	return lineas
