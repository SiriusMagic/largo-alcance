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
const FPS: Array[int] = [30, 60, 90, 120]

static var primera := true                    ## primera persona
static var apuntar := Apuntar.MANTEN
static var al_tiro := {}                      ## tipo de arma -> verdadero si FUEGO apunta solo
static var sin_acostarse := false             ## sin botón: AGACHARSE mantenido acuesta
static var auto_carrera := true               ## pasar el borde del joystick fija la carrera
static var carrera_suelo := false             ## correr desde el suelo te levanta
static var giroscopio := false
static var sensibilidad := 65
static var seguir_zoom := false
static var graficos := 2
static var fps := 60                          ## 30 calienta menos el teléfono
static var botones := {}                      ## id -> [x, y, tamaño], con x e y de 0 a 1
static var _leido := false

const _SUELTOS: Array[String] = ["primera", "apuntar", "al_tiro", "sin_acostarse", "auto_carrera", "carrera_suelo", "giroscopio", "sensibilidad", "seguir_zoom", "graficos", "fps", "botones"]


static func leer() -> void:
	if _leido:
		return
	_leido = true
	var c := ConfigFile.new()
	if c.load(ARCHIVO) != OK:
		return
	var guion: GDScript = load("res://juego/ajustes.gd")
	for cual in _SUELTOS:
		var valor: Variant = c.get_value("ajustes", cual, guion.get(cual))
		if typeof(valor) == typeof(guion.get(cual)):
			guion.set(cual, valor)
	graficos = clampi(graficos, 0, GRAFICOS.size() - 1)
	fps = fps if fps in FPS else 60


static func guardar() -> void:
	var c := ConfigFile.new()
	var guion: GDScript = load("res://juego/ajustes.gd")
	for cual in _SUELTOS:
		c.set_value("ajustes", cual, guion.get(cual))
	c.save(ARCHIVO)


## A qué tipo pertenece un arma.
static func tipo(id: StringName) -> StringName:
	var n := String(id)
	if n.begins_with("rifle"):
		return &"rifle"
	if n.begins_with("pistola"):
		return &"pistola"
	if n.begins_with("escopeta"):
		return &"escopeta"
	return &"subfusil" if id == &"subfusil" else &"fusil"


static func apunta_solo(id: StringName) -> bool:
	return al_tiro.get(tipo(id), false)
