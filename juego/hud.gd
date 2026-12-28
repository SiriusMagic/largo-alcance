class_name Hud
extends Control
## Todo lo que se toca y se lee en pantalla. Maneja varios dedos a la vez.

signal boton(id: StringName)

const LETRA := Color("f6ecd9")
const PANEL := Color(0.05, 0.05, 0.05, 0.55)
const NEGRO := Color("080808")
const LED := Color("ff5a3c")

var jugador: Jugador
var blancos: Array[Blanco] = []

# Lo que escribe el juego y la pantalla muestra
var torreta := 0.0
var distancia := -1.0            ## última lectura del láser; -1 = nada, -2 = fuera de alcance
var midiendo := false
var cargando := 0.0              ## 1 = recién disparado, 0 = lista
var ayuda := false
var correccion_ideal := NAN
var derribados := 0
var record := 0
var guia := ""
var aviso := ""
var aviso_color := LETRA
var _aviso_tiempo := 0.0

# Lo que lee el juego
var palanca := Vector2.ZERO
var giro := Vector2.ZERO
var girar_torreta := 0           ## -1, 0 o 1 mientras se mantiene el dedo

var _dedos := {}                 ## índice del dedo -> qué está tocando
var _palanca_centro := Vector2.ZERO
var _botones := {}               ## id -> Rect2
var _margen := Vector2(48, 36)
var _tarjeta: Array[Vector2] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_medir_margen)
	_medir_margen()


## Deja libre el agujero de la cámara y las esquinas redondeadas.
func _medir_margen() -> void:
	var ventana := DisplayServer.window_get_size()
	var segura := DisplayServer.get_display_safe_area()
	_margen = Vector2(48, 36)
	if OS.has_feature("mobile") and ventana.x > 0:
		var escala := get_viewport_rect().size.x / float(ventana.x)
		var lado := maxf(segura.position.x, ventana.x - segura.end.x) * escala
		_margen.x = clampf(lado + 24.0, 48.0, 180.0)


func avisar(texto: String, color := LETRA, segundos := 4.0) -> void:
	aviso = texto
	aviso_color = color
	_aviso_tiempo = segundos


func poner_tarjeta(filas: Array[Vector2]) -> void:
	_tarjeta = filas


func radio_mira() -> float:
	return size.y * 0.475


func _process(delta: float) -> void:
	_aviso_tiempo -= delta
	if _aviso_tiempo <= 0.0:
		aviso = ""
	_ubicar_botones()
	queue_redraw()


func _ubicar_botones() -> void:
	var w := size.x
	var h := size.y
	var m := _margen
	_botones.clear()
	if not jugador.apuntando:
		_botones[&"mira"] = Rect2(w - m.x - 250, h - m.y - 250, 230, 230)
		return
	_botones[&"salir"] = Rect2(m.x, m.y, 190, 92)
	_botones[&"ayuda"] = Rect2(m.x, m.y + 108, 190, 92)
	_botones[&"medir"] = Rect2(m.x, h - m.y - 210, 210, 210)
	_botones[&"disparar"] = Rect2(w - m.x - 240, h - m.y - 240, 240, 240)
	_botones[&"menos"] = Rect2(w - m.x - 300, m.y, 96, 92)
	_botones[&"mas"] = Rect2(w - m.x - 96, m.y, 96, 92)
	_botones[&"subir"] = Rect2(w - m.x - 200, h * 0.5 - 330, 200, 120)
	_botones[&"bajar"] = Rect2(w - m.x - 200, h * 0.5 - 110, 200, 120)


func _input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		if evento.pressed:
			_bajar_dedo(evento.index, evento.position)
		else:
			_levantar_dedo(evento.index)
	elif evento is InputEventScreenDrag:
		_arrastrar(evento.index, evento.position, evento.relative)


func _bajar_dedo(dedo: int, donde: Vector2) -> void:
	for id: StringName in _botones:
		if (_botones[id] as Rect2).grow(14).has_point(donde):
			_dedos[dedo] = id
			if id == &"subir":
				girar_torreta = 1
			elif id == &"bajar":
				girar_torreta = -1
			boton.emit(id)
			return
	if not jugador.apuntando and donde.x < size.x * 0.42 and not _dedos.values().has(&"palanca"):
		_dedos[dedo] = &"palanca"
		_palanca_centro = donde
		palanca = Vector2.ZERO
	else:
		_dedos[dedo] = &"vista"


func _levantar_dedo(dedo: int) -> void:
	var que: StringName = _dedos.get(dedo, &"")
	_dedos.erase(dedo)
	if que == &"palanca":
		palanca = Vector2.ZERO
	elif que == &"subir" or que == &"bajar":
		girar_torreta = 0


func _arrastrar(dedo: int, donde: Vector2, cuanto: Vector2) -> void:
	match _dedos.get(dedo, &""):
		&"palanca":
			palanca = ((donde - _palanca_centro) / 130.0).limit_length(1.0)
		&"vista":
			giro += cuanto


## Al entrar o salir de la mira cambian los botones: ningún dedo debe seguir mandando.
func soltar_todo() -> void:
	for dedo: int in _dedos.keys():
		_dedos[dedo] = &"vista"
	palanca = Vector2.ZERO
	giro = Vector2.ZERO
	girar_torreta = 0


# --- Dibujo ---------------------------------------------------------------

func _draw() -> void:
	if _botones.is_empty():
		return
	if jugador.apuntando:
		_dibujar_mira()
	else:
		_dibujar_valle()
	if guia != "":
		_cartel(guia, Vector2(size.x * 0.5, _margen.y + 34), 32, LETRA)
	if aviso != "":
		_cartel(aviso, Vector2(size.x * 0.5, size.y * 0.27), 40, aviso_color)


func _dibujar_valle() -> void:
	# Marcas de los blancos que siguen en pie. No dicen la distancia: eso lo mide el láser
	var camara := jugador.camara_activa()
	for i in blancos.size():
		var b := blancos[i]
		if not b.en_pie or camara.is_position_behind(b.centro()):
			continue
		var p := camara.unproject_position(b.centro()) - Vector2(0, 34)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, 14), p + Vector2(-11, -4), p + Vector2(11, -4)]), LED)
		_texto(str(i + 1), p - Vector2(0, 26), 30, LETRA, true)
	_cruz_pequena(size * 0.5)
	_texto_izq("Blancos  %d / %d" % [derribados, blancos.size()], Vector2(_margen.x, _margen.y + 40), 40, LETRA)
	if record > 0:
		_texto_izq("Récord  %s m" % miles(record), Vector2(_margen.x, _margen.y + 88), 32, LETRA)
	# Palanca
	var centro := _palanca_centro if _dedos.values().has(&"palanca") else Vector2(_margen.x + 190, size.y - _margen.y - 190)
	draw_circle(centro, 130, Color(1, 1, 1, 0.10))
	draw_arc(centro, 130, 0, TAU, 64, Color(1, 1, 1, 0.45), 4, true)
	draw_circle(centro + palanca * 130, 54, Color(1, 1, 1, 0.55 if palanca == Vector2.ZERO else 0.8))
	_boton_redondo(&"mira", "MIRA", Colores.TINTA)


func _dibujar_mira() -> void:
	var c := size * 0.5
	var r := radio_mira()
	# Todo negro menos el círculo
	var ancho := size.length()
	draw_arc(c, r + ancho * 0.5, 0, TAU, 128, NEGRO, ancho)
	draw_arc(c, r - 5, 0, TAU, 128, Color(0, 0, 0, 0.35), 16, true)
	draw_arc(c, r, 0, TAU, 128, Color("2c2c2c"), 5, true)
	_reticula(c, r)
	_lectura(c, r)
	_panel_izquierdo()
	_panel_derecho()


func pixeles_por_mil() -> float:
	return size.y * 0.5 / tan(jugador.campo() * 0.5) * Balistica.MIL


func _reticula(c: Vector2, r: float) -> void:
	var tinta := Color(0.04, 0.04, 0.04, 0.95)
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + eje * 14, c + eje * r, tinta, 2.5, true)
		draw_line(c + eje * r * 0.86, c + eje * r, tinta, 9)
	draw_circle(c, 3.0, LED)
	# Una raya por mil; con mucho campo, solo cada 5 o cada 10
	var ppm := pixeles_por_mil()
	var salto := 1
	for s: int in [1, 5, 10]:
		salto = s
		if ppm * s > 22.0:
			break
	var i := salto
	while i * ppm < r * 0.84:
		var largo := 22.0 if (i / salto) % 5 == 0 else 12.0
		for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var p := c + eje * i * ppm
			var cruz := Vector2(-eje.y, eje.x) * largo
			draw_line(p - cruz, p + cruz, tinta, 2.5, true)
		if (i / salto) % 5 == 0 or salto > 1 and ppm * salto > 60.0:
			_texto(str(i), c + Vector2(44, i * ppm), 24, tinta)
		i += salto


func _lectura(c: Vector2, r: float) -> void:
	var texto := "- - - -"
	if midiendo:
		texto = "· · ·"
	elif distancia == -2.0:
		texto = "SIN ECO"
	elif distancia >= 0.0:
		texto = "%s m" % miles(roundi(distancia))
	var p := c + Vector2(0, r * 0.70)
	var fondo := Rect2(p - Vector2(150, 38), Vector2(300, 76))
	draw_style_box(_caja_estilo(Color(0, 0, 0, 0.72), 16), fondo)
	_texto(texto, p, 48, LED)


func _panel_izquierdo() -> void:
	_boton_caja(&"salir", "SALIR", false)
	_boton_caja(&"ayuda", "AYUDA", ayuda)
	# Tarjeta de tiro: distancia y corrección
	var arriba := _margen.y + 222
	var x := _margen.x
	var filas := _tarjeta.size()
	var alto := (size.y - _margen.y - 226 - arriba - 46) / maxf(filas, 1)
	alto = minf(alto, 48.0)
	draw_style_box(_caja_estilo(Color("efe2c6"), 10), Rect2(x, arriba, 250, 46 + alto * filas + 8))
	_texto("metros", Vector2(x + 70, arriba + 24), 24, Color("6b5a40"))
	_texto("torreta", Vector2(x + 180, arriba + 24), 24, Color("6b5a40"))
	for i in filas:
		var y := arriba + 46 + alto * (i + 0.5)
		var cerca := distancia > 0.0 and i == _fila_cercana()
		if cerca:
			draw_rect(Rect2(x + 6, y - alto * 0.5, 238, alto), Color("ffcf6b"))
		_texto(miles(roundi(_tarjeta[i].x)), Vector2(x + 70, y), 30, Colores.TINTA)
		_texto(decimal(_tarjeta[i].y), Vector2(x + 180, y), 30, Colores.TINTA)
	_boton_redondo(&"medir", "MEDIR", Color("7a1f14"))


func _fila_cercana() -> int:
	var mejor := 0
	for i in _tarjeta.size():
		if absf(_tarjeta[i].x - distancia) < absf(_tarjeta[mejor].x - distancia):
			mejor = i
	return mejor


func _panel_derecho() -> void:
	_boton_caja(&"menos", "−", false)
	_boton_caja(&"mas", "+", false)
	var zoom := (_botones[&"menos"] as Rect2).get_center().lerp((_botones[&"mas"] as Rect2).get_center(), 0.5)
	_texto("%d×" % int(Jugador.AUMENTOS[jugador.aumento]), zoom, 42, LETRA)
	for id: StringName in [&"subir", &"bajar"]:
		var caja: Rect2 = _botones[id]
		draw_style_box(_caja_estilo(Color("3b3b3b") if _dedos.values().has(id) else Color("1f1f1f"), 18), caja)
		var s := -1.0 if id == &"subir" else 1.0
		var c := caja.get_center()
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, 24 * s), c + Vector2(-32, -18 * s), c + Vector2(32, -18 * s)]), LETRA)
	var medio := (_botones[&"subir"] as Rect2).get_center().lerp((_botones[&"bajar"] as Rect2).get_center(), 0.5)
	_texto(decimal(torreta), medio - Vector2(0, 14), 58, LETRA)
	_texto("torreta", medio + Vector2(0, 30), 24, Color(LETRA, 0.65))
	if ayuda and not is_nan(correccion_ideal):
		var debajo := (_botones[&"bajar"] as Rect2)
		_texto("Pon " + decimal(correccion_ideal), Vector2(debajo.get_center().x, debajo.end.y + 40), 38, Color("ffcf6b"))
	_boton_redondo(&"disparar", "FUEGO", Color("b3271a"))
	if cargando > 0.0:
		var caja: Rect2 = _botones[&"disparar"]
		draw_circle(caja.get_center(), caja.size.x * 0.5, Color(0, 0, 0, 0.6))
		draw_arc(caja.get_center(), caja.size.x * 0.5 - 8, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - cargando), 48, LETRA, 8, true)


func _cruz_pequena(c: Vector2) -> void:
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + eje * 6, c + eje * 16, Color(1, 1, 1, 0.8), 3, true)


func _boton_redondo(id: StringName, texto: String, color: Color) -> void:
	var caja: Rect2 = _botones[id]
	var c := caja.get_center()
	var r := caja.size.x * 0.5
	var tocado := _dedos.values().has(id)
	draw_circle(c, r, Color(color.lightened(0.25) if tocado else color, 0.92))
	draw_arc(c, r, 0, TAU, 64, Color(LETRA, 0.8), 5, true)
	_texto(texto, c, int(r * 0.42), LETRA)


func _boton_caja(id: StringName, texto: String, encendido: bool) -> void:
	var caja: Rect2 = _botones[id]
	draw_style_box(_caja_estilo(Color("ffcf6b") if encendido else Color("1f1f1f"), 18), caja)
	_texto(texto, caja.get_center(), 34 if texto.length() > 1 else 60, Colores.TINTA if encendido else LETRA)


func _cartel(texto: String, c: Vector2, tam: int, color: Color) -> void:
	var fuente := get_theme_default_font()
	var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_style_box(_caja_estilo(Color(0.04, 0.04, 0.04, 0.78), 16), Rect2(c - Vector2(ancho * 0.5 + 26, tam * 0.82), Vector2(ancho + 52, tam * 1.64)))
	_texto(texto, c, tam, color)


## Texto centrado en `c`.
func _texto(texto: String, c: Vector2, tam: int, color: Color, borde := false) -> void:
	var fuente := get_theme_default_font()
	var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var base := c + Vector2(-ancho * 0.5, (fuente.get_ascent(tam) - fuente.get_descent(tam)) * 0.5)
	if borde:
		draw_string_outline(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(0, 0, 0, 0.6))
	draw_string(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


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


## 19.8 -> "19,8"
static func decimal(n: float) -> String:
	return ("%.1f" % n).replace(".", ",")
