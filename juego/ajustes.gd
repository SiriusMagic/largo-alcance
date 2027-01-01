class_name Ajustes
extends RefCounted
## Lo que eliges en CONFIGURACIÓN y dónde pusiste los botones. Se guarda en el teléfono.

const ARCHIVO := "user://ajustes.cfg"
enum Apuntar { MANTEN, TOCAR, HIBRIDA, DOBLE }
const MODOS: Array[String] = ["MANTÉN", "TOCAR", "HÍBRIDA", "DOBLE TOQUE"]
const TIPOS: Array = [[&"rifle", "FRANCOTIRADOR"], [&"fusil", "FUSIL"], [&"subfusil", "SUBFUSIL"], [&"escopeta", "ESCOPETA"], [&"pistola", "PISTOLA"]]
## Resolución del valle, suavizado de bordes y si crece pasto alrededor de ti.
const GRAFICOS: Array = [["BAJA", 0.6, Viewport.MSAA_DISABLED, false], ["MEDIA", 0.75, Viewport.MSAA_DISABLED, true], ["ALTA", 1.0, Viewport.MSAA_2X, true], ["MUY ALTA", 1.0, Viewport.MSAA_4X, true]]
## Metros de pasto alrededor de ti, hasta dónde se curvan las briznas, cómo se mueve (0 quieto, 1 una ola, 2 ola y ráfaga), hasta dónde se ve la hierba sembrada
## y desde dónde árboles y arbustos pasan a ser una foto plana. En la selva, tras `bruma` metros no se dibujan.
const PAISAJE: Array[Dictionary] = [
	{"cesped": 0.0, "detalle": 0.0, "viento": 0, "hierba": 60.0, "arbol": 100.0, "arbol_selva": 60.0, "bruma": 260.0, "mata": 40.0, "matas_lejos": 200.0},
	{"cesped": 70.0, "detalle": 12.0, "viento": 1, "hierba": 100.0, "arbol": 120.0, "arbol_selva": 72.0, "bruma": 300.0, "mata": 52.0, "matas_lejos": 300.0},
	{"cesped": 110.0, "detalle": 20.0, "viento": 2, "hierba": 140.0, "arbol": 150.0, "arbol_selva": 78.0, "bruma": 340.0, "mata": 64.0, "matas_lejos": 400.0},
	{"cesped": 120.0, "detalle": 30.0, "viento": 2, "hierba": 160.0, "arbol": 190.0, "arbol_selva": 100.0, "bruma": 460.0, "mata": 80.0, "matas_lejos": 480.0}]
const CAMPO_NUEVO := 55                       ## con 64, lo lejano se veía un cuarto más chico y las distancias parecían mayores
const FPS: Array[int] = [30, 45, 60, 90, 120]


static var primera := true                    ## primera persona
static var apuntar := Apuntar.MANTEN
static var al_tiro := {}                      ## tipo de arma -> verdadero si FUEGO apunta solo
static var sin_acostarse := false             ## sin botón: AGACHARSE mantenido acuesta
static var auto_carrera := true               ## pasar el borde del joystick fija la carrera
static var carrera_suelo := false             ## correr desde el suelo te levanta
static var giroscopio := false
static var sensibilidad := 65
static var seguir_zoom := false
static var graficos := 1
static var fps := 30                          ## 30 calienta menos el teléfono
static var distribucion := 0                  ## 0 la nueva, 1 la clásica
static var opacidad_general := 0.75           ## de todos los botones a la vez
static var ocultos: Array = Mando.ESCONDIDOS.duplicate()       ## los que no se dibujan
static var perfil := 0                        ## cuál de las tres distribuciones guardadas está puesta
static var perfiles := {}                     ## las otras: número -> {distribucion, botones, opacidad_general, ocultos}
static var ofrecer := false                   ## avisar una vez que hay una distribución nueva
static var sabe_medir := false                ## ya abrió la ayuda de la mira con escala
static var botones := {}                      ## id -> [x, y, tamaño, opacidad], con x e y de 0 a 1

# Sensibilidad fina: cada una rinde como siempre en su valor de fábrica
static var rotacion := 0                      ## 0 acelera con el dedo, 1 fija
static var sens_ads := 48                     ## al encarar
static var sens_medio := 40                   ## con la mira, de 4 a 8 aumentos
static var sens_alto := 32                    ## con la mira, de 10 a 25
static var sens_disparo := 55                 ## con el dedo en FUEGO
static var usa_ads := true
static var usa_medio := true
static var usa_alto := true
static var usa_disparo := true
static var selector := 0                      ## 0 cambia al abrir la mira, 1 siempre la de la cámara
static var giro_h := 40
static var giro_v := 40
static var invertir_y := false
static var campo_vista := CAMPO_NUEVO         ## grados de alto en primera persona
static var campo_visto := true                ## el de fábrica ya pasó de 64 a 55
static var corporal := false                  ## la cámara corporal
static var por_modo := {}                     ## modo -> {ajuste: valor}: lo que cambia en el campo de tiro o en las operaciones
static var modo := &"campana"                 ## el que se está jugando; no se guarda

static var vol_maestro := 85
static var vol_inicio := 60
static var vol_combate := 90
static var vol_interfaz := 65
static var vol_ambiente := 70
static var vol_lluvia_fuera := 75
static var vol_lluvia_dentro := 80
static var vol_voz := 85
static var vol_radio := 90
static var voces := 1                         ## 0 apagadas, 1 las del teléfono, 2 las grabadas
static var charlas := true
static var oye_observador := true
static var oye_base := true
static var inicio_mudo := false               ## el parlante de la pantalla de inicio

static var pasto_vivo := true
static var rocas := 100                       ## por ciento de piedras y matas sueltas
static var bruma := 100                       ## por ciento de la niebla del día
static var periferia := 1                     ## alrededor de la mira: 0 una foto quieta, 1 en vivo
static var favoritos: Array = []              ## ids de FILAS con estrella
static var _leido := false

static var _de_fabrica := {}                  ## se llena sola la primera vez con lo de arriba

const _SUELTOS: Array[String] = ["primera", "apuntar", "al_tiro", "sin_acostarse", "auto_carrera", "carrera_suelo", "giroscopio", "sensibilidad", "seguir_zoom", "graficos", "fps", "botones", "distribucion", "opacidad_general", "ocultos", "perfil", "perfiles", "ofrecer",
	"rotacion", "sens_ads", "sens_medio", "sens_alto", "sens_disparo", "usa_ads", "usa_medio", "usa_alto", "usa_disparo", "selector", "giro_h", "giro_v", "invertir_y", "campo_vista", "campo_visto", "corporal", "por_modo",
	"vol_maestro", "vol_inicio", "vol_combate", "vol_interfaz", "vol_ambiente", "vol_lluvia_fuera", "vol_lluvia_dentro", "vol_voz", "vol_radio", "voces", "charlas", "oye_observador", "oye_base", "inicio_mudo",
	"pasto_vivo", "rocas", "bruma", "periferia", "favoritos", "sabe_medir"]

## Lo que se ve en el panel: [ajuste, categoría, nombre, tipo, datos, ayuda]. Una barra puede llevar un SÍ/NO en `usa`.
const FILAS: Array = [
	[&"rotacion", &"sensibilidad", "MODO DE ROTACIÓN", &"lista", {"de": ["ACELERACIÓN DE DISTANCIA (ESTÁNDAR)", "VELOCIDAD FIJA"]}, "Con aceleración, un gesto rápido gira más y uno lento es más fino."],
	[&"sensibilidad", &"sensibilidad", "SENSIBILIDAD DE CÁMARA", &"barra", {}, "Cuánto gira la vista al arrastrar el dedo."],
	[&"sens_ads", &"sensibilidad", "SENSIBILIDAD DE APUNTADO (ADS)", &"barra", {"usa": &"usa_ads"}, "Al encarar sin mira telescópica. En NO, usa la de cámara."],
	[&"sens_medio", &"sensibilidad", "SENSIBILIDAD MIRA TELESCÓPICA (ZOOM MEDIO 4-8×)", &"barra", {"usa": &"usa_medio"}, "Con la mira o el telémetro hasta 8 aumentos. En NO, usa la de cámara."],
	[&"sens_alto", &"sensibilidad", "SENSIBILIDAD MIRA TELESCÓPICA (.338 / ALTO ZOOM)", &"barra", {"usa": &"usa_alto"}, "Con la mira de 10 aumentos en adelante. En NO, usa la de cámara."],
	[&"programa", &"sensibilidad", "PROGRAMACIÓN DE SENSIBILIDAD", &"lista", {"de": ["LENTA", "MEDIA", "RÁPIDA", "PERSONALIZADO"]}, "Pone de una vez las cinco barras. Si mueves una, pasa a PERSONALIZADO."],
	[&"sens_disparo", &"sensibilidad", "SENSIBILIDAD DE DISPARO", &"barra", {"usa": &"usa_disparo"}, "Mientras tienes el dedo en FUEGO. En NO, no cambia al disparar."],
	[&"selector", &"sensibilidad", "SELECTOR DE SENSIBILIDAD", &"lista", {"de": ["CAMBIAR AL ABRIR MIRA (ADS)", "SIEMPRE LA DE CÁMARA"]}, "Cuándo entran las sensibilidades de apuntado y de mira."],
	[&"campo_vista", &"sensibilidad", "ALCANCE DE VISIÓN (FOV EN 1.ª PERSONA)", &"barra", {"min": 50, "max": 90, "fin": "°"}, "Con 55, las distancias se ven como son. Más grados: ves más a los lados, y todo parece más chico y más lejos."],
	[&"corporal", &"sensibilidad", "CÁMARA CORPORAL (1.ª PERSONA)", &"sino", {}, "Sin punto central: la bala sale del cañón y va a donde apunta el arma. Pruébala en CAMPO DE TIRO."],
	[&"seguir_zoom", &"sensibilidad", "SINCRONIZAR SENSIBILIDAD CON ZOOM", &"sino", {}, "El dedo mueve la imagen lo mismo a cualquier aumento."],
	[&"giroscopio", &"sensibilidad", "GIROSCOPIO", &"sino", {}, "Apuntas inclinando el teléfono."],
	[&"giro_h", &"sensibilidad", "GIROSCOPIO HORIZONTAL", &"barra", {"pide": &"giroscopio"}, "Cuánto gira hacia los lados."],
	[&"giro_v", &"sensibilidad", "GIROSCOPIO VERTICAL", &"barra", {"pide": &"giroscopio"}, "Cuánto sube y baja."],
	[&"invertir_y", &"sensibilidad", "INVERTIR EJE Y", &"sino", {}, "Bajar el dedo sube la vista."],
	[&"apuntar", &"controles", "MODO DE APUNTAR", &"lista", {"de": ["MANTENER", "TOCAR", "HÍBRIDA", "DOBLE TOQUE"]}, "Qué hace el botón MIRA."],
	[&"tiro_rifle", &"controles", "DISPARO: FRANCOTIRADOR", &"lista", {"de": ["DE CADERA", "APUNTA SOLO"]}, "Si FUEGO encara el arma antes de disparar."],
	[&"tiro_fusil", &"controles", "DISPARO: FUSIL", &"lista", {"de": ["DE CADERA", "APUNTA SOLO"]}, "Si FUEGO encara el arma antes de disparar."],
	[&"tiro_subfusil", &"controles", "DISPARO: SUBFUSIL", &"lista", {"de": ["DE CADERA", "APUNTA SOLO"]}, "Si FUEGO encara el arma antes de disparar."],
	[&"tiro_escopeta", &"controles", "DISPARO: ESCOPETA", &"lista", {"de": ["DE CADERA", "APUNTA SOLO"]}, "Si FUEGO encara el arma antes de disparar."],
	[&"tiro_pistola", &"controles", "DISPARO: PISTOLA", &"lista", {"de": ["DE CADERA", "APUNTA SOLO"]}, "Si FUEGO encara el arma antes de disparar."],
	[&"sin_acostarse", &"controles", "CUERPO A TIERRA", &"lista", {"de": ["BOTÓN PROPIO", "MANTENER AGACHARSE"]}, "Con lo segundo, desaparece el botón ACOSTARSE."],
	[&"auto_carrera", &"controles", "AUTOESPRINTAR", &"sino", {}, "Llevar el joystick a fondo deja la carrera fija."],
	[&"carrera_suelo", &"controles", "CARRERA DESDE EL SUELO", &"sino", {}, "Correr agachado o acostado te levanta de una vez."],
	[&"primera", &"controles", "VISTA", &"lista", {"de": ["TERCERA PERSONA", "PRIMERA PERSONA"]}, "También se cambia en la partida con el botón 1ª / 3ª."],
	[&"editor", &"controles", "EDITAR BOTONES (HUD)", &"accion", {"texto": "ABRIR EDITOR"}, "Mueve cada botón, cámbiale el tamaño y la opacidad."],
	[&"vol_maestro", &"sonido", "VOLUMEN MAESTRO", &"barra", {"min": 0}, "Todo el sonido del juego."],
	[&"vol_inicio", &"sonido", "PANTALLA DE INICIO", &"barra", {"min": 0, "bus": &"Inicio", "suena": &"fogata"}, "La fogata y el viento de la base."],
	[&"vol_combate", &"sonido", "COMBATE", &"barra", {"min": 0, "bus": &"Combate", "suena": &"tiro_308"}, "Disparos, explosiones, recargas e impactos."],
	[&"vol_interfaz", &"sonido", "INTERFAZ", &"barra", {"min": 0, "bus": &"Interfaz", "suena": &"clic"}, "Los toques en botones y menús."],
	[&"vol_ambiente", &"sonido", "AMBIENTE", &"barra", {"min": 0, "bus": &"Ambiente", "suena": &"aves"}, "Viento, aves, animales, arroyo y pasos."],
	[&"vol_lluvia_fuera", &"sonido", "LLUVIA EN EXTERIOR", &"barra", {"min": 0, "bus": &"LluviaFuera", "suena": &"lluvia_fuera"}, "Cuando estás a cielo abierto."],
	[&"vol_lluvia_dentro", &"sonido", "LLUVIA BAJO TECHO", &"barra", {"min": 0, "bus": &"LluviaDentro", "suena": &"lluvia_dentro"}, "Dentro de una casa o bajo la carpa: el golpe sordo sobre la lona."],
	[&"voces", &"sonido", "VOCES", &"lista", {"de": ["APAGADAS", "DEL TELÉFONO", "GRABADAS"]}, "Las del teléfono son las voces en español que ya tenga. Si no hay, suenan las grabadas."],
	[&"charlas", &"sonido", "CONVERSACIONES", &"sino", {}, "Tu escuadra conversa un poco cuando no hay peligro."],
	[&"vol_voz", &"sonido", "VOLUMEN DE VOZ", &"barra", {"min": 0, "bus": &"Voz", "suena": &"voz_radio_2"}, "Las voces de tu escuadra."],
	[&"vol_radio", &"sonido", "RADIO TÁCTICA", &"barra", {"min": 0, "bus": &"Radio", "suena": &"voz_radio_1"}, "La base, la estática y los chasquidos de la radio."],
	[&"oye_observador", &"sonido", "RADIO: OBSERVADOR", &"sino", {}, "Que se oiga cuando avisa. El texto sale siempre."],
	[&"oye_base", &"sonido", "RADIO: CHARLIE BRAVO", &"sino", {}, "Que se oiga cuando habla la base. El texto sale siempre."],
	[&"graficos", &"graficos", "CALIDAD GRÁFICA", &"lista", {"de": ["BAJA", "MEDIA", "ALTA", "MUY ALTA"]}, "Resolución del valle, bordes y cuánto paisaje se dibuja."],
	[&"fps", &"graficos", "CUADROS POR SEGUNDO", &"lista", {"de": ["30", "45", "60", "90", "120"]}, "Con 30 el teléfono calienta menos y la pila dura más."],
	[&"pasto_vivo", &"graficos", "PASTO ANIMADO", &"sino", {}, "El viento mueve el pasto. En NO se queda quieto."],
	[&"rocas", &"graficos", "DENSIDAD DE ROCAS Y MATAS", &"barra", {"min": 30}, "Cuántas matas nacen y hasta dónde se dibujan las piedras sueltas."],
	[&"bruma", &"graficos", "DENSIDAD DE NIEBLA", &"barra", {"min": 40, "max": 150}, "El aire de lejos. El clima sigue mandando sobre esto."],
	[&"periferia", &"graficos", "PERIFERIA DE LA MIRA", &"lista", {"de": ["ESTÁTICA", "EN VIVO"]}, "Lo que se ve alrededor del tubo. Quieta gasta menos."],
]
const CATEGORIAS: Array = [[&"favoritos", "FAVORITOS", "estrella"], [&"basico", "BÁSICO", "engranaje"], [&"controles", "CONTROLES", "mandos"], [&"sensibilidad", "SENSIBILIDAD", "barras"],
	[&"sonido", "SONIDO Y AUDIO", "altavoz"], [&"graficos", "GRÁFICOS", "monitor"], [&"cuenta", "CUENTA Y USUARIO", "credencial"]]
const BASICO: Array[StringName] = [&"sensibilidad", &"apuntar", &"primera", &"vol_maestro", &"giroscopio", &"graficos", &"fps"]
const PESTANAS: Array = [[&"favoritos", "FAVORITOS"], [&"campana", "MODO CAMPAÑA"], [&"campo", "CAMPO DE TIRO"], [&"escuadra", "MULTIJUGADOR / ESCUADRA"], [&"operaciones", "OPERACIONES"]]
const PROGRAMAS: Array = [{&"sensibilidad": 45, &"sens_ads": 34, &"sens_medio": 28, &"sens_alto": 22, &"sens_disparo": 40}, {&"sensibilidad": 65, &"sens_ads": 48, &"sens_medio": 40, &"sens_alto": 32, &"sens_disparo": 55},
	{&"sensibilidad": 85, &"sens_ads": 66, &"sens_medio": 54, &"sens_alto": 44, &"sens_disparo": 72}]


static func _guion() -> GDScript:
	return load("res://juego/ajustes.gd")


static func leer() -> void:
	if _leido:
		return
	_leido = true
	var guion := _guion()
	if _de_fabrica.is_empty():
		for cual in _SUELTOS:
			var v: Variant = guion.get(cual)
			_de_fabrica[cual] = v.duplicate(true) if v is Dictionary or v is Array else v
	var c := ConfigFile.new()
	# Con una partida empezada pero sin ajustes propios, valen los que traía el juego entonces
	if c.load(ARCHIVO) != OK and not FileAccess.file_exists(Campana.ARCHIVO):
		return
	if not c.has_section_key("ajustes", "vol_maestro"):
		_de_antes(c)
	for cual in _SUELTOS:
		var valor: Variant = c.get_value("ajustes", cual, guion.get(cual))
		if typeof(valor) == typeof(guion.get(cual)):
			guion.set(cual, valor)
	if not c.has_section_key("ajustes", "distribucion"):
		_a_perfiles()
	if not c.has_section_key("ajustes", "campo_visto"):
		_al_campo_nuevo()
	graficos = clampi(graficos, 0, GRAFICOS.size() - 1)
	fps = fps if fps in FPS else 60


# --- Distribuciones guardadas -----------------------------------------------------------

const DE_DISTRIBUCION: Array[String] = ["distribucion", "botones", "opacidad_general", "ocultos"]

## Como viene de fábrica: 0 la nueva, 1 la clásica.
static func distribucion_limpia(cual: int) -> Dictionary:
	return {"distribucion": cual, "botones": {}, "opacidad_general": 0.75 if cual == 0 else 1.0, "ocultos": Mando.ESCONDIDOS.duplicate() if cual == 0 else []}


static func _poner_distribucion(d: Dictionary) -> void:
	for cual in DE_DISTRIBUCION:
		var v: Variant = d[cual]
		_guion().set(cual, v.duplicate(true) if v is Dictionary or v is Array else v)


## La que está puesta, para guardarla o para volver a ella.
static func foto_distribucion() -> Dictionary:
	return {"distribucion": distribucion, "botones": botones.duplicate(true), "opacidad_general": opacidad_general, "ocultos": ocultos.duplicate()}


static func cambiar_perfil(i: int) -> void:
	if i == perfil:
		return
	perfiles[perfil] = foto_distribucion()
	perfil = i
	_poner_distribucion(perfiles.get(i, distribucion_limpia(1 if i == 1 else 0)))


## El 64 era el de fábrica: quien lo tiene no lo eligió, y pasa al nuevo. Otro número es suyo y se queda.
static func _al_campo_nuevo() -> void:
	if campo_vista == 64:
		campo_vista = CAMPO_NUEVO


## Quien ya jugaba estrena la distribución nueva y mantiene para apuntar; la que tenía queda entera en la segunda.
static func _a_perfiles() -> void:
	var suya := distribucion_limpia(1)
	suya.botones = botones.duplicate(true)
	_poner_distribucion(distribucion_limpia(0))
	apuntar = Apuntar.MANTEN
	perfil = 0
	perfiles = {1: suya, 2: distribucion_limpia(1)}
	ofrecer = true


## Quien ya jugaba sigue sintiendo y oyendo lo mismo: lo nuevo parte de lo que tenía, no de los valores de fábrica.
static func _de_antes(c: ConfigFile) -> void:
	var antes := {"graficos": 2, "fps": 60, "rotacion": 1, "campo_vista": 64}
	var suya: int = c.get_value("ajustes", "sensibilidad", 65)
	for par: Array in [["sens_ads", 48], ["sens_medio", 40], ["sens_alto", 32]]:
		antes[par[0]] = clampi(roundi(par[1] * suya / 65.0), 1, 100)
	antes["usa_disparo"] = false
	for cual: String in ["vol_maestro", "vol_inicio", "vol_combate", "vol_interfaz", "vol_ambiente", "vol_lluvia_fuera", "vol_lluvia_dentro", "vol_voz", "vol_radio"]:
		antes[cual] = 100
	for cual: String in antes:
		if not c.has_section_key("ajustes", cual):
			c.set_value("ajustes", cual, antes[cual])


## La calidad con la que se dibuja: la tuya, o la mínima si el juego abrió en modo seguro. La tuya no se toca.
static func nivel() -> int:
	return 0 if Arranque.seguro else graficos


static func guardar() -> void:
	var c := ConfigFile.new()
	var guion := _guion()
	for cual in _SUELTOS:
		c.set_value("ajustes", cual, guion.get(cual))
	c.save(ARCHIVO)


## A qué tipo pertenece un arma.
static func tipo(id: StringName) -> StringName:
	return {&"cerrojo": &"rifle", &"tirador": &"rifle", &"pistola": &"pistola", &"escopeta": &"escopeta", &"subfusil": &"subfusil"}.get(Armeria.clase(id), &"fusil")


static func apunta_solo(id: StringName) -> bool:
	return al_tiro.get(tipo(id), false)


# --- El panel ------------------------------------------------------------------------

static func fila(id: StringName) -> Array:
	for f: Array in FILAS:
		if f[0] == id:
			return f
	return []


## Lo que vale en la partida de ahora: lo del modo si lo cambiaste, o lo de siempre.
static func en(cual: StringName) -> Variant:
	return (por_modo.get(modo, {}) as Dictionary).get(cual, _guion().get(cual))


static func es_de_modo(id: StringName) -> bool:
	var f := fila(id)
	return (not f.is_empty() and f[1] == &"sensibilidad") or String(id).begins_with("usa_")


## `donde`: campana, campo u operaciones.
static func valor(id: StringName, donde := &"campana") -> Variant:
	var t := String(id)
	if t.begins_with("tiro_"):
		return 1 if al_tiro.get(StringName(t.trim_prefix("tiro_")), false) else 0
	match id:
		&"programa":
			for i in PROGRAMAS.size():
				if PROGRAMAS[i].keys().all(func(k: StringName) -> bool: return valor(k, donde) == PROGRAMAS[i][k]):
					return i
			return 3
		&"fps":
			return FPS.find(fps)
	var v: Variant = _guion().get(id)
	if donde != &"campana" and es_de_modo(id):
		v = (por_modo.get(donde, {}) as Dictionary).get(id, v)
	return v


static func poner(id: StringName, v: Variant, donde := &"campana") -> void:
	var t := String(id)
	if t.begins_with("tiro_"):
		al_tiro[StringName(t.trim_prefix("tiro_"))] = v == 1
		return
	match id:
		&"programa":
			if v < PROGRAMAS.size():
				for k: StringName in PROGRAMAS[v]:
					poner(k, PROGRAMAS[v][k], donde)
			return
		&"fps":
			fps = FPS[v]
			return
	if donde != &"campana" and es_de_modo(id):
		if not por_modo.has(donde):
			por_modo[donde] = {}
		por_modo[donde][id] = v
		return
	var guion := _guion()
	guion.set(id, (v == 1) if typeof(guion.get(id)) == TYPE_BOOL and typeof(v) == TYPE_INT else v)


## Todo como sale de fábrica, menos los botones que moviste y tus favoritos.
static func restaurar(categoria := &"") -> void:
	leer()
	for cual: String in _de_fabrica:
		if cual in ["botones", "favoritos", "inicio_mudo", "perfil", "perfiles", "ofrecer", "distribucion", "opacidad_general", "ocultos"]:
			continue
		var f := fila(StringName(cual))
		if categoria == &"" or (not f.is_empty() and f[1] == categoria) or (categoria == &"sensibilidad" and (cual.begins_with("usa_") or cual == "por_modo")) or (categoria == &"controles" and cual == "al_tiro"):
			var v: Variant = _de_fabrica[cual]
			_guion().set(cual, v.duplicate(true) if v is Dictionary or v is Array else v)


# --- Sensibilidad --------------------------------------------------------------------

## Por cuánto se multiplica el giro del dedo. `aumento` 0 si no hay lente.
static func factor(apunta: float, aumento: float, disparando: bool, rapidez: float) -> float:
	var camara: float = en(&"sensibilidad") / 65.0
	var f := camara
	if en(&"selector") == 0:
		if aumento > 0.0:
			var medio: float = en(&"sens_medio") / 40.0 if en(&"usa_medio") else camara
			var alto: float = en(&"sens_alto") / 32.0 if en(&"usa_alto") else camara
			f = lerpf(medio, alto, clampf((aumento - 8.0) / 2.0, 0.0, 1.0))
		elif apunta > 0.0:
			f = lerpf(camara, en(&"sens_ads") / 48.0 if en(&"usa_ads") else camara, apunta)
	if disparando and en(&"usa_disparo"):
		f *= en(&"sens_disparo") / 55.0
	if en(&"rotacion") == 0:
		# Despacio es más fino; de un tirón, gira más
		f *= clampf(0.82 + rapidez / 2600.0, 0.82, 1.6)
	return f


# --- Sonido --------------------------------------------------------------------------

const BUSES := {&"Inicio": "vol_inicio", &"Combate": "vol_combate", &"Interfaz": "vol_interfaz", &"Ambiente": "vol_ambiente", &"LluviaFuera": "vol_lluvia_fuera", &"LluviaDentro": "vol_lluvia_dentro", &"Voz": "vol_voz", &"Radio": "vol_radio"}

static func aplicar_sonido() -> void:
	for bus: StringName in BUSES:
		var i := AudioServer.get_bus_index(bus)
		if i < 0:
			AudioServer.add_bus()
			i = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, &"Master")
		AudioServer.set_bus_volume_db(i, _db(_guion().get(BUSES[bus])))
	AudioServer.set_bus_volume_db(0, _db(vol_maestro))
	# El parlante de la base calla también la lluvia sobre la carpa; en la partida no
	for bus: StringName in [&"Inicio", &"LluviaFuera", &"LluviaDentro"]:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), inicio_mudo and modo == &"inicio")


static func _db(cien: int) -> float:
	return linear_to_db(maxf(cien / 100.0, 0.0001))


const DE_INTERFAZ: Array[StringName] = [&"clic", &"pano", &"tapa", &"tender"]
const DE_COMBATE: Array[StringName] = [&"cerrojo", &"acero", &"polvo", &"recarga", &"vacio", &"golpe", &"corredera", &"cartucho", &"recarga_corta", &"tajo", &"explosion", &"vaina", &"impacto_roca", &"recarga_fusil", &"recarga_escopeta", &"bomba", &"alerta", &"bengala"]
const DE_RADIO: Array[StringName] = [&"estatica", &"clic_radio", &"laser"]

## Por dónde sale cada sonido.
static func bus_de(cual: StringName) -> StringName:
	var t := String(cual)
	if t.begins_with("disparo") or t.begins_with("tiro_") or cual in DE_COMBATE:
		return &"Combate"
	if cual in DE_INTERFAZ:
		return &"Interfaz"
	if cual in DE_RADIO:
		return &"Radio"
	if cual == &"lluvia_dentro":
		return &"LluviaDentro"
	if t.begins_with("lluvia"):
		return &"LluviaFuera"
	if cual == &"fogata":
		return &"Inicio"
	return &"Ambiente"
