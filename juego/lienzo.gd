class_name Lienzo
extends Control
## Lo que comparten las pantallas: letra, colores, paneles y textos bien centrados.

const LETRA := Color("f1ece0")
const NEGRO := Color("080808")
const LED := Color("ff5a3c")
const HUESO := Color("d3c9a6")
const APAGADO := Color("b3b5ac")
const PANEL := Color(0.085, 0.105, 0.125, 0.84)
const BORDE := Color(0.62, 0.66, 0.68, 0.42)
const DORADO := Color("ffcf6b")
const AMBAR := Color("d99a35")
const NARANJA := Color("e5762f")
const VERDE := Color("7fc06b")
const AZUL := Color("6fb1dc")
const TAN := Color("d59a4c")

var _margen := Vector2(48, 36)


func _preparar() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().size_changed.connect(_medir_margen)
	theme = Theme.new()
	theme.default_font = letra()
	_medir_margen()


static var _letras := {}

## Roboto Condensed (Apache 2.0). `gruesa` para los títulos. Lo que no trae, sale de la letra del motor.
static func letra(gruesa := false) -> Font:
	if not _letras.has(gruesa):
		var f := FontVariation.new()
		f.base_font = load("res://letras/RobotoCondensed-%s.ttf" % ("Bold" if gruesa else "Medium"))
		f.fallbacks = [ThemeDB.fallback_font]
		_letras[gruesa] = f
	return _letras[gruesa]


## Título en negrita que empieza en `p`, centrado en alto.
func _titulo(texto: String, p: Vector2, tam: int, color: Color, al_centro := false) -> float:
	var f := letra(true)
	var ancho := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(f, p + Vector2(-ancho * 0.5 if al_centro else 0.0, (f.get_ascent(tam) - f.get_descent(tam)) * 0.5), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)
	return ancho


## Deja libre el agujero de la cámara y las esquinas redondeadas.
func _medir_margen() -> void:
	var ventana := DisplayServer.window_get_size()
	var segura := DisplayServer.get_display_safe_area()
	_margen = Vector2(48, 36)
	if OS.has_feature("mobile") and ventana.x > 0:
		var escala := get_viewport_rect().size.x / float(ventana.x)
		var lado := maxf(segura.position.x, ventana.x - segura.end.x) * escala
		_margen.x = clampf(lado + 24.0, 48.0, 180.0)


## Panel oscuro con borde fino. Encendido, se pone ámbar.
func _panel(caja: Rect2, encendido := false, radio := 10) -> void:
	var clave := ["panel", encendido, radio]
	if not _estilos.has(clave):
		var e := StyleBoxFlat.new()
		e.bg_color = Color(0.29, 0.215, 0.095, 0.92) if encendido else PANEL
		e.border_color = AMBAR if encendido else BORDE
		e.set_border_width_all(2)
		e.set_corner_radius_all(radio)
		_estilos[clave] = e
	draw_style_box(_estilos[clave], caja)


## Latido corriendo: `fase` viene de Supervivencia.
func _electro(caja: Rect2, fase: float, color: Color) -> void:
	for k in 7:
		draw_line(caja.position + Vector2(0, 5 + k * 4), Vector2(caja.end.x, caja.position.y + 5 + k * 4), Color(color, 0.26 - k * 0.032), 1)
	var puntos := PackedVector2Array()
	var n := 110
	for i in n + 1:
		var x := float(i) / n
		puntos.append(Vector2(caja.position.x + caja.size.x * x, caja.position.y + caja.size.y * (0.74 - 0.66 * Supervivencia.latido(x * 2.0 + fase))))
	draw_polyline(puntos, Color(color, 0.22), 9)
	draw_polyline(puntos, color, 3.0, true)


func _ancho(texto: String, tam: int) -> float:
	return get_theme_default_font().get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x


## Texto que empieza en `p`, centrado en alto.
func _texto_en(texto: String, p: Vector2, tam: int, color: Color, borde := false) -> void:
	_texto(texto, p + Vector2(_ancho(texto, tam) * 0.5, 0), tam, color, borde)


## Texto que termina en `p`.
func _texto_der(texto: String, p: Vector2, tam: int, color: Color, borde := false) -> void:
	_texto(texto, p - Vector2(_ancho(texto, tam) * 0.5, 0), tam, color, borde)


## Texto centrado en `c`.
func _texto(texto: String, c: Vector2, tam: int, color: Color, borde := false) -> void:
	var fuente := get_theme_default_font()
	var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var base := c + Vector2(-ancho * 0.5, (fuente.get_ascent(tam) - fuente.get_descent(tam)) * 0.5)
	if borde:
		draw_string_outline(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8 if tam > 22 else 5, Color(0, 0, 0, 0.6 * color.a))
	draw_string(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


## Centrado, y más chico si no cabe en `ancho`.
func _texto_max(texto: String, c: Vector2, tam: int, color: Color, ancho: float) -> void:
	while tam > 13 and _ancho(texto, tam) > ancho:
		tam -= 1
	_texto(texto, c, tam, color)


func _texto_max_izq(texto: String, p: Vector2, tam: int, color: Color, ancho: float) -> void:
	while tam > 13 and _ancho(texto, tam) > ancho:
		tam -= 1
	_texto_en(texto, p, tam, color)


func _texto_izq(texto: String, base: Vector2, tam: int, color: Color) -> void:
	var fuente := get_theme_default_font()
	draw_string_outline(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(0, 0, 0, 0.55))
	draw_string(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


static var _estilos := {}

static func _caja_estilo(color: Color, radio: int) -> StyleBoxFlat:
	var clave := [color, radio]
	if not _estilos.has(clave):
		var e := StyleBoxFlat.new()
		e.bg_color = color
		e.set_corner_radius_all(radio)
		_estilos[clave] = e
	return _estilos[clave]


## 1998 -> "1 998"
static func miles(n: int) -> String:
	return "%d %03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)


## 1998 -> "$1 998"
static func dolares(n: int) -> String:
	return "$" + miles(n)


## 19.8 -> "19,8"
static func decimal(n: float) -> String:
	return ("%.1f" % n).replace(".", ",")
