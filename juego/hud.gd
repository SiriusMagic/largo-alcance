class_name Hud
extends Control
## Todo lo que se toca y se lee en pantalla. Maneja varios dedos a la vez.

signal boton(id: StringName)
signal rueda(id: StringName, pixeles: float)

const LETRA := Color("f6ecd9")
const NEGRO := Color("080808")
const LED := Color("ff5a3c")
const HUESO := Color("d3c9a6")
const APAGADO := Color("b3b5ac")
const PANEL := Color(0.085, 0.105, 0.125, 0.84)
const BORDE := Color(0.62, 0.66, 0.68, 0.42)
const DORADO := Color("ffcf6b")
const TINTA_MIRA := Color(0.04, 0.04, 0.04, 0.95)

var jugador: Jugador
var clima: Clima
var vida: Supervivencia
var blancos: Array[Blanco] = []

# Lo que escribe el juego y la pantalla muestra
var torreta := 0.0
var deriva := 0.0                ## positiva = derecha
var foco := 400.0                ## rueda de paralaje, en metros
var borroso := 0.0               ## píxeles de desenfoque
var distancia := -1.0            ## última lectura del láser; -1 = nada, -2 = fuera de alcance
var blanco_medido := 0           ## número del blanco de la última lectura; 0 = ninguno
var midiendo := false
var cargando := 0.0              ## 1 = recién disparado, 0 = lista
var recargando := 0.0            ## 1 = empezando a recargar, 0 = lista
var cargador := 0
var cargador_lleno := 5
var reserva := 0
var ayuda := false
var correccion_ideal := NAN
var derribados := 0
var record := 0
var guia := ""
var aviso := ""
var aviso_color := LETRA
var hoja := &""               ## qué está abierto encima: nada, menu o provisiones
var con_sonido := true
var a_la_vista: Array[Blanco] = []   ## blancos que el telémetro puede ver sin nada delante
var caidas := PackedFloat32Array()   ## corrección para 100, 200, 300 m...
var _aviso_tiempo := 0.0

# Lo que lee el juego
var palanca := Vector2.ZERO
var giro := Vector2.ZERO
var mantenido := &""             ## flecha que se mantiene apretada

var _dedos := {}                 ## índice del dedo -> qué está tocando
var _palanca_centro := Vector2.ZERO
var _botones := {}               ## id -> Rect2
var _margen := Vector2(48, 36)
var _tarjeta: Array[Vector2] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().size_changed.connect(_medir_margen)
	var angosta := FontVariation.new()
	angosta.base_font = ThemeDB.fallback_font
	angosta.variation_transform = Transform2D(Vector2(0.86, 0), Vector2(0, 1), Vector2.ZERO)
	angosta.variation_embolden = 0.2
	angosta.spacing_glyph = -2
	theme = Theme.new()
	theme.default_font = angosta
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


## El círculo deja arriba una franja para las torretas, como en una mira de verdad.
func radio_mira() -> float:
	return (size.y - _margen.y - 104 - 16 - 20) * 0.5


func centro_mira() -> Vector2:
	return Vector2(size.x * 0.5, size.y - 20 - radio_mira())


func _process(delta: float) -> void:
	_aviso_tiempo -= delta
	if _aviso_tiempo <= 0.0:
		aviso = ""
	jugador.desvio = (centro_mira().y - size.y * 0.5) / size.y
	_ubicar_botones()
	queue_redraw()


func _ubicar_botones() -> void:
	var w := size.x
	var h := size.y
	var m := _margen
	_botones.clear()
	if jugador.vista == Jugador.Vista.VALLE:
		if hoja != &"":
			_ubicar_hoja()
			return
		_botones[&"menu"] = Rect2(m.x, m.y, 262, 68)
		_botones[&"mira"] = Rect2(w - m.x - 232, h - m.y - 232, 232, 232)
		_botones[&"telemetro"] = Rect2(w - m.x - 440, h - m.y - 184, 176, 176)
		_botones[&"provisiones"] = Rect2(w - m.x - 722, h - m.y - 92, 262, 84)
		_botones[&"agacharse"] = Rect2(w - m.x - 262, h - m.y - 446, 262, 82)
		_botones[&"acostarse"] = Rect2(w - m.x - 262, h - m.y - 350, 262, 82)
		return
	_botones[&"salir"] = Rect2(m.x, m.y, 190, 92)
	_botones[&"medir"] = Rect2(m.x, h - m.y - 210, 210, 210)
	# Arriba: zoom a la izquierda, elevación al centro y deriva a la derecha
	var c := w * 0.5
	_botones[&"menos"] = Rect2(c - 640, m.y, 92, 92)
	_botones[&"mas"] = Rect2(c - 400, m.y, 92, 92)
	if jugador.vista == Jugador.Vista.TELEMETRO:
		_botones[&"mira_caja"] = Rect2(m.x, h - m.y - 320, 230, 92)
		return
	_botones[&"telemetro"] = Rect2(m.x, h - m.y - 320, 230, 92)
	_botones[&"ayuda"] = Rect2(m.x, m.y + 108, 190, 92)
	_botones[&"bajar"] = Rect2(c - 270, m.y, 92, 104)
	_botones[&"rueda_elevacion"] = Rect2(c - 172, m.y, 344, 104)
	_botones[&"subir"] = Rect2(c + 178, m.y, 92, 104)
	var d := minf(c + 330, w - m.x - 510)
	_botones[&"izquierda"] = Rect2(d, m.y, 92, 104)
	_botones[&"rueda_deriva"] = Rect2(d + 98, m.y, 314, 104)
	_botones[&"derecha"] = Rect2(d + 418, m.y, 92, 104)
	_botones[&"rueda_paralaje"] = Rect2(w - m.x - 190, m.y + 150, 190, 330)
	_botones[&"recargar"] = Rect2(w - m.x - 240, h - m.y - 354, 240, 88)
	_botones[&"disparar"] = Rect2(w - m.x - 240, h - m.y - 240, 240, 240)


const MENU: Array = [[&"seguir", "CONTINUAR"], [&"lluvia", "LLUVIA"], [&"sonido", "SONIDO"], [&"reiniciar", "EMPEZAR DE NUEVO"]]

func _marco_hoja() -> Rect2:
	var medida := Vector2(620, 660) if hoja == &"menu" else Vector2(860, 720)
	return Rect2((size - medida) * 0.5, medida)


func _ubicar_hoja() -> void:
	var marco := _marco_hoja()
	if hoja == &"menu":
		for i in MENU.size():
			_botones[MENU[i][0]] = Rect2(marco.position + Vector2(50, 130 + i * 124), Vector2(marco.size.x - 100, 100))
		return
	var i := 0
	for cual: StringName in Supervivencia.PROVISIONES:
		_botones[StringName("usar_" + cual)] = Rect2(marco.position + Vector2(marco.size.x - 234, 128 + i * 116), Vector2(194, 88))
		i += 1
	_botones[&"seguir"] = Rect2(marco.position + Vector2(40, marco.size.y - 116), Vector2(marco.size.x - 80, 84))


func _input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		if evento.pressed:
			_bajar_dedo(evento.index, evento.position)
		else:
			_levantar_dedo(evento.index)
	elif evento is InputEventScreenDrag:
		_arrastrar(evento.index, evento.position, evento.relative)


const FLECHAS: Array[StringName] = [&"subir", &"bajar", &"izquierda", &"derecha"]

func _bajar_dedo(dedo: int, donde: Vector2) -> void:
	for id: StringName in _botones:
		if (_botones[id] as Rect2).grow(3 if id in FLECHAS or String(id).begins_with("rueda") else 12).has_point(donde):
			_dedos[dedo] = id
			if id in FLECHAS:
				mantenido = id
			boton.emit(id)
			return
	if hoja != &"":
		_dedos[dedo] = &"nada"
	elif jugador.vista == Jugador.Vista.VALLE and donde.x < size.x * 0.42 and not _dedos.values().has(&"palanca"):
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
	elif que == mantenido:
		mantenido = &""


func _arrastrar(dedo: int, donde: Vector2, cuanto: Vector2) -> void:
	var que: StringName = _dedos.get(dedo, &"")
	match que:
		&"palanca":
			palanca = ((donde - _palanca_centro) / 130.0).limit_length(1.0)
		&"vista":
			giro += cuanto
		&"rueda_elevacion", &"rueda_deriva":
			rueda.emit(que, cuanto.x)
		&"rueda_paralaje":
			rueda.emit(que, -cuanto.y)


## Al cambiar de vista cambian los botones: ningún dedo debe seguir mandando.
func soltar_todo() -> void:
	for dedo: int in _dedos.keys():
		_dedos[dedo] = &"nada"
	palanca = Vector2.ZERO
	giro = Vector2.ZERO
	mantenido = &""


# --- Dibujo ---------------------------------------------------------------

func _draw() -> void:
	if _botones.is_empty():
		return
	match jugador.vista:
		Jugador.Vista.VALLE:
			_dibujar_valle()
		Jugador.Vista.MIRA:
			_dibujar_mira()
		Jugador.Vista.TELEMETRO:
			_dibujar_telemetro()
	var con_mira := jugador.vista == Jugador.Vista.MIRA
	if guia != "" and jugador.con_lente():
		_cartel(guia, Vector2(size.x * 0.5, centro_mira().y - radio_mira() + 78 if con_mira else _margen.y + 154.0), 30 if con_mira else 32, LETRA)
	if aviso != "" and hoja != &"":
		_cartel(aviso, Vector2(size.x * 0.5, _marco_hoja().end.y + 58), 34, aviso_color)
	elif aviso != "":
		_cartel(aviso, Vector2(size.x * 0.5, centro_mira().y - radio_mira() * 0.55 if jugador.con_lente() else size.y * 0.27), 40, aviso_color)


func _dibujar_valle() -> void:
	# Solo se marcan los blancos que ya encontró el láser. No dicen la distancia
	var camara := jugador.camara_activa()
	for i in blancos.size():
		var b := blancos[i]
		if not b.en_pie or not b.detectado or camara.is_position_behind(b.centro()):
			continue
		var p := camara.unproject_position(b.centro()) - Vector2(0, 34)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, 14), p + Vector2(-11, -4), p + Vector2(11, -4)]), LED)
		_texto(str(i + 1), p - Vector2(0, 26), 30, LETRA, true)
	_cruz_pequena(size * 0.5)
	_barra_superior()
	_panel_vida()
	_palanca()
	_accion(&"agacharse", "AGACHARSE", Iconos.agachado, jugador.postura == Jugador.Postura.AGACHADO)
	_accion(&"acostarse", "ACOSTARSE", Iconos.acostado, jugador.postura == Jugador.Postura.ACOSTADO)
	_accion(&"provisiones", "PROVISIONES", Iconos.mochila, false)
	_circulo(&"telemetro", "TELÉMETRO", 25)
	Iconos.binoculares(self, _centro(&"telemetro") - Vector2(0, 18), 40, HUESO)
	_circulo(&"mira", "MIRA", 36)
	draw_arc(_centro(&"mira"), 108, 0, TAU, 72, Color(HUESO, 0.35), 2, true)
	Iconos.reticula(self, _centro(&"mira") - Vector2(0, 24), 54, HUESO)
	if hoja == &"menu":
		_hoja_menu()
	elif hoja == &"provisiones":
		_hoja_provisiones()


func _centro(id: StringName) -> Vector2:
	return (_botones[id] as Rect2).get_center() if _botones.has(id) else Vector2(-900, -900)


func _panel(caja: Rect2, encendido := false) -> void:
	var clave := &"panel_claro" if encendido else &"panel"
	if not _estilos.has(clave):
		var e := StyleBoxFlat.new()
		e.bg_color = Color(0.33, 0.33, 0.24, 0.92) if encendido else PANEL
		e.border_color = HUESO if encendido else BORDE
		e.set_border_width_all(2)
		e.set_corner_radius_all(10)
		_estilos[clave] = e
	draw_style_box(_estilos[clave], caja)


func _barra_superior() -> void:
	var m := _margen
	if _botones.has(&"menu"):
		var caja: Rect2 = _botones[&"menu"]
		_panel(caja, _dedos.values().has(&"menu"))
		Iconos.menu(self, caja.position + Vector2(38, 34), 14, LETRA)
		_texto("MENÚ / PAUSA", caja.position + Vector2(156, 34), 26, LETRA)
	# Pila del telémetro y señal de radio: baja al alejarse del Mirador
	Iconos.pila(self, Vector2(m.x + 30, m.y + 96), 21, LETRA if vida.pila > 15.0 else LED, vida.pila / 100.0)
	var lejos := Vector2(jugador.position.x, jugador.position.z - 1078.0).length()
	Iconos.senal(self, Vector2(m.x + 86, m.y + 94), 17, LETRA, clampi(5 - int(lejos / 420.0), 1, 5))
	_brujula()
	var linea := "%sPosición actual: Cota %s m" % [guia + "  •  " if guia != "" else "", miles(cota())]
	var ancho := _ancho(linea, 24) + 40
	_panel(Rect2(size.x * 0.5 - ancho * 0.5, m.y + 90, ancho, 48))
	_texto(linea, Vector2(size.x * 0.5, m.y + 114), 24, LETRA)
	# Blancos y balas
	var derecha := size.x - m.x
	_panel(Rect2(derecha - 258, m.y, 258, 106))
	_texto_der("BLANCOS: %d / %d" % [derribados, blancos.size()], Vector2(derecha - 20, m.y + 34), 32, LETRA)
	_texto_der("BALAS: %d / %d" % [cargador, reserva], Vector2(derecha - 20, m.y + 78), 27, HUESO)
	var tiempo := clima.texto()
	var largo := _ancho(tiempo, 23) + 84
	_panel(Rect2(derecha - largo, m.y + 122, largo, 48))
	Iconos.nube(self, Vector2(derecha - largo + 34, m.y + 146), 17, LETRA, clima.lluvia != Clima.Lluvia.NADA)
	_texto_der(tiempo, Vector2(derecha - 18, m.y + 146), 23, LETRA)


## Metros sobre el nivel del mar. El Mirador queda a unos 1420.
func cota() -> int:
	return roundi(jugador.position.y + 1347.0)


const RUMBOS := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}

## Rumbo hacia donde mira, en grados: 0 es el norte y crecen hacia el este.
func rumbo() -> float:
	return fposmod(-rad_to_deg(jugador.guinada), 360.0)


## Brújula: grados y puntos cardinales en orden, cada 15 grados, con el rumbo actual al centro.
func _brujula() -> void:
	var c := Vector2(size.x * 0.5, _margen.y + 38)
	var medio := 400.0
	var por_grado := 7.4
	var fondo := Color(0.12, 0.14, 0.16, 0.42)
	var nada := Color(fondo, 0.0)
	for lado: float in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([c + Vector2(0, -32), c + Vector2(lado * medio * 0.6, -32), c + Vector2(lado * medio * 0.6, 32), c + Vector2(0, 32)]), PackedColorArray([fondo, fondo, fondo, fondo]))
		draw_polygon(PackedVector2Array([c + Vector2(lado * medio * 0.6, -32), c + Vector2(lado * medio * 1.12, -32), c + Vector2(lado * medio * 1.12, 32), c + Vector2(lado * medio * 0.6, 32)]), PackedColorArray([fondo, nada, nada, fondo]))
	var ahora := rumbo()
	var g := ceili((ahora - medio / por_grado) / 5.0) * 5
	while g <= ahora + medio / por_grado:
		var x := (g - ahora) * por_grado
		var luz := 1.0 - smoothstep(medio * 0.62, medio, absf(x))
		var grado := posmod(g, 360)
		var p := c + Vector2(x, 4)
		if RUMBOS.has(grado):
			_texto(RUMBOS[grado], p, 34, Color(LETRA, luz))
		elif grado % 15 == 0:
			_texto("%03d" % grado, p, 27, Color(APAGADO, luz))
		else:
			draw_circle(p, 2.4, Color(APAGADO, luz * 0.8))
		g += 5
	draw_colored_polygon(PackedVector2Array([c + Vector2(-11, -34), c + Vector2(11, -34), c + Vector2(0, -19)]), LETRA)


func _panel_vida() -> void:
	var caja := Rect2(_margen.x, size.y * 0.5 - 118, 284, 214)
	_panel(caja)
	var filas: Array = [
		["DESCANSO", vida.descanso, Color("8fb274"), Iconos.cama],
		["AGUA", vida.agua, Color("6fb1dc"), Iconos.gota],
		["COMIDA", vida.comida, Color("d59a4c"), Iconos.muslo],
	]
	for i in filas.size():
		var y := caja.position.y + 30 + i * 51.0
		var valor: float = filas[i][1]
		var color: Color = filas[i][2] if valor > 20.0 else LED
		(filas[i][3] as Callable).call(self, Vector2(caja.position.x + 32, y + 4), 15.0, color)
		_texto_en("%s: %d %%" % [filas[i][0], roundi(valor)], Vector2(caja.position.x + 58, y - 5), 23, LETRA)
		var barra := Rect2(caja.position.x + 58, y + 14, 204, 6)
		draw_rect(barra, Color(1, 1, 1, 0.20))
		draw_rect(Rect2(barra.position, Vector2(barra.size.x * valor / 100.0, 6)), color)
	var base := Vector2(caja.position.x + 32, caja.end.y - 26)
	Iconos.mochila(self, base, 15, HUESO)
	_texto_en("MOCHILA: %s kg" % decimal(vida.kilos(cargador + reserva)), Vector2(caja.position.x + 58, base.y), 23, LETRA)


func _palanca() -> void:
	var centro := _palanca_centro if _dedos.values().has(&"palanca") else Vector2(_margen.x + 178, size.y - _margen.y - 158)
	draw_circle(centro, 124, Color(0.10, 0.11, 0.12, 0.42))
	draw_arc(centro, 124, 0, TAU, 72, Color(1, 1, 1, 0.42), 3, true)
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var lado := Vector2(-eje.y, eje.x)
		draw_colored_polygon(PackedVector2Array([centro + eje * 106, centro + eje * 92 + lado * 13, centro + eje * 92 - lado * 13]), Color(1, 1, 1, 0.75))
	draw_circle(centro + palanca * 88, 52, Color(0.62, 0.64, 0.65, 0.42 if palanca == Vector2.ZERO else 0.7))
	draw_arc(centro + palanca * 88, 52, 0, TAU, 48, Color(1, 1, 1, 0.45), 3, true)


func _accion(id: StringName, texto: String, icono: Callable, encendido: bool) -> void:
	if not _botones.has(id):
		return
	var caja: Rect2 = _botones[id]
	_panel(caja, encendido or _dedos.values().has(id))
	icono.call(self, Vector2(caja.position.x + 44, caja.get_center().y), 25.0, HUESO)
	_texto(texto, Vector2(caja.position.x + 80 + (caja.size.x - 92) * 0.5, caja.get_center().y), 26, LETRA)


func _circulo(id: StringName, texto: String, tam: int) -> void:
	if not _botones.has(id):
		return
	var r := (_botones[id] as Rect2).size.x * 0.5
	var c := _centro(id)
	draw_circle(c, r, Color(0.22, 0.21, 0.18, 0.92) if _dedos.values().has(id) else Color(0.10, 0.095, 0.085, 0.88))
	draw_arc(c, r - 2, 0, TAU, 72, HUESO if id == &"mira" else Color(HUESO, 0.5), 5 if id == &"mira" else 3, true)
	_texto(texto, c + Vector2(0, r * 0.52), tam, LETRA)


func _fondo_hoja(titulo: String) -> Rect2:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.04, 0.55))
	var marco := _marco_hoja()
	_panel(marco)
	_panel(marco)
	_texto(titulo, marco.position + Vector2(marco.size.x * 0.5, 62), 38, LETRA)
	return marco


func _hoja_menu() -> void:
	_fondo_hoja("PAUSA")
	for fila: Array in MENU:
		if not _botones.has(fila[0]):
			return
		var caja: Rect2 = _botones[fila[0]]
		var texto: String = fila[1]
		if fila[0] == &"lluvia":
			texto += ": %s" % ("LIGERA" if clima.lluvia != Clima.Lluvia.NADA else "NO")
		elif fila[0] == &"sonido":
			texto += ": %s" % ("SÍ" if con_sonido else "NO")
		_panel(caja, fila[0] == &"seguir" or _dedos.values().has(fila[0]))
		_texto(texto, caja.get_center(), 30, LETRA)


func _hoja_provisiones() -> void:
	var marco := _fondo_hoja("PROVISIONES")
	var iconos := {&"agua": Iconos.gota, &"racion": Iconos.muslo, &"manta": Iconos.cama, &"pila": Iconos.rayo}
	var i := 0
	for cual: StringName in Supervivencia.PROVISIONES:
		var datos: Dictionary = Supervivencia.PROVISIONES[cual]
		var y := marco.position.y + 172 + i * 116
		(iconos[cual] as Callable).call(self, Vector2(marco.position.x + 76, y), 26.0, HUESO)
		_texto_en("%s  ×%d" % [datos.nombre, vida.cantidad[cual]], Vector2(marco.position.x + 128, y - 18), 32, LETRA)
		_texto_en("%s  •  %s kg" % [datos.hace, ("%.2f" % datos.kilos).replace(".", ",")], Vector2(marco.position.x + 128, y + 22), 24, APAGADO)
		var id := StringName("usar_" + cual)
		if _botones.has(id):
			_panel(_botones[id], _dedos.values().has(id))
			_texto("DESCANSAR" if cual == &"manta" else "USAR", _centro(id), 27, LETRA if vida.cantidad[cual] > 0 else Color(LETRA, 0.35))
		i += 1
	if _botones.has(&"seguir"):
		_panel(_botones[&"seguir"], true)
		_texto("CERRAR", _centro(&"seguir"), 30, LETRA)


func _dibujar_mira() -> void:
	var c := centro_mira()
	var r := radio_mira()
	# Todo negro menos el círculo
	var ancho := size.length()
	draw_arc(c, r + ancho * 0.5, 0, TAU, 128, NEGRO, ancho)
	draw_arc(c, r - 5, 0, TAU, 128, Color(0, 0, 0, 0.35), 16, true)
	draw_arc(c, r, 0, TAU, 128, Color("2c2c2c"), 5, true)
	_reticula(c, r)
	_lectura(c, r)
	_panel_izquierdo()
	_panel_superior()
	_panel_derecho()


## Telémetro: ventana ancha, poco aumento y marcas rojas. Sirve para barrer el valle y encontrar blancos.
func _dibujar_telemetro() -> void:
	var c := centro_mira()
	var medio := Vector2(minf(size.x * 0.5 - _margen.x - 250, 640), radio_mira())
	var ventana := Rect2(c - medio, medio * 2.0)
	var marco := StyleBoxFlat.new()
	marco.draw_center = false
	marco.border_color = NEGRO
	marco.set_border_width_all(1600)
	marco.set_corner_radius_all(1600 + 90)
	marco.corner_detail = 16
	draw_style_box(marco, ventana.grow(1600))
	var camara := jugador.camara_activa()
	for b in a_la_vista:
		var p := camara.unproject_position(b.centro())
		if not ventana.has_point(p):
			continue
		var medida := Blanco.ALTO_REAL / b.centro().distance_to(jugador.ojos()) / Balistica.MIL * pixeles_por_mil()
		_esquinas(p, Vector2(maxf(medida * 0.5, 22), maxf(medida * 0.8, 28)), 12, 4)
	_esquinas(c, Vector2(74, 54), 26, 5)
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + eje * 8, c + eje * 26, LED, 3, true)
	_lectura(c, radio_mira())
	if blanco_medido > 0 and distancia > 0.0 and not midiendo:
		_cartel("Blanco %d" % blanco_medido, c + Vector2(0, radio_mira() * 0.70 - 72), 30, LED)
	_boton_caja(&"salir", "SALIR", false)
	_boton_caja(&"mira_caja", "MIRA", false)
	_boton_redondo(&"medir", "MEDIR", Color("7a1f14"))
	_selector_zoom()


func _esquinas(c: Vector2, medio: Vector2, largo: float, grueso: float) -> void:
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var e := c + Vector2(medio.x * sx, medio.y * sy)
			for capa: Array in [[Color(0, 0, 0, 0.45), grueso + 4.0], [LED, grueso]]:
				draw_line(e + Vector2(grueso * 0.5 * sx, 0), e - Vector2(largo * sx, 0), capa[0], capa[1])
				draw_line(e + Vector2(0, grueso * 0.5 * sy), e - Vector2(0, largo * sy), capa[0], capa[1])


func pixeles_por_mil() -> float:
	return size.y * 0.5 / tan(jugador.campo() * 0.5) * Balistica.MIL


## Tres reglas en metros, de 100 en 100:
##  - hacia arriba, el alto: la base de la placa en el centro, y su borde superior marca la distancia
##  - hacia los lados, el ancho: un canto en el centro, y el otro marca la distancia
##  - hacia abajo, la caída: dónde pega la bala a cada distancia con la torreta como está ahora
func _reticula(c: Vector2, r: float) -> void:
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + eje * 14, c + eje * r, TINTA_MIRA, 2.5, true)
		draw_line(c + eje * r * 0.93, c + eje * r, TINTA_MIRA, 9)
	draw_circle(c, 3.0, LED)
	var alto := PackedFloat32Array()
	var ancho := PackedFloat32Array()
	var caida := PackedFloat32Array()
	for i in caidas.size():
		var d := (i + 1) * 100.0
		alto.append(Blanco.ALTO_REAL / d / Balistica.MIL)
		ancho.append(Blanco.ANCHO_REAL / d / Balistica.MIL)
		caida.append(caidas[i] - torreta)
	_regla(c, r, Vector2.UP, alto)
	_regla(c, r, Vector2.RIGHT, ancho)
	_regla(c, r, Vector2.LEFT, ancho)
	_regla(c, r, Vector2.DOWN, caida)


func _regla(c: Vector2, r: float, eje: Vector2, mils: PackedFloat32Array) -> void:
	var ppm := pixeles_por_mil()
	var ultima := INF
	var ultimo_texto := INF
	var vertical := eje.x == 0.0
	var hueco := 30.0 if vertical else 66.0
	for i in mils.size():
		var x := mils[i] * ppm
		# De lejos las rayas se juntan: pasados los 1000 m quedan solo las de 500 en 500
		var redonda := i < 10 or (i + 1) % 5 == 0 or eje == Vector2.DOWN
		if x < 22.0 or x > r * 0.88 or absf(x - ultima) < 11.0 or not redonda:
			continue
		ultima = x
		var p := c + eje * x
		var con_texto := absf(x - ultimo_texto) >= hueco and x > 24.0
		# La lectura del láser tapa el pie de la regla de caída
		if eje == Vector2.DOWN and x > r * 0.56 and x < r * 0.84:
			con_texto = false
		var cruz := Vector2(-eje.y, eje.x) * (17.0 if con_texto else 9.0)
		draw_line(p - cruz, p + cruz, TINTA_MIRA, 2.5, true)
		if con_texto:
			ultimo_texto = x
			_texto(str((i + 1) * 100), p + (Vector2(48, 0) if vertical else Vector2(0, 32)), 23, TINTA_MIRA)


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
	_boton_caja(&"telemetro", "TELÉMETRO", false)
	_boton_caja(&"ayuda", "AYUDA", ayuda)
	# Tarjeta de tiro: distancia y corrección
	var arriba := _margen.y + 222
	var x := _margen.x
	var filas := _tarjeta.size()
	var alto := (size.y - _margen.y - 334 - arriba - 54) / maxf(filas, 1)
	alto = minf(alto, 48.0)
	draw_style_box(_caja_estilo(Color("efe2c6"), 10), Rect2(x, arriba, 250, 46 + alto * filas + 8))
	_texto("metros", Vector2(x + 70, arriba + 24), 24, Color("6b5a40"))
	_texto("torreta", Vector2(x + 180, arriba + 24), 24, Color("6b5a40"))
	for i in filas:
		var y := arriba + 46 + alto * (i + 0.5)
		var cerca := distancia > 0.0 and i == _fila_cercana()
		if cerca:
			draw_rect(Rect2(x + 6, y - alto * 0.5, 238, alto), DORADO)
		_texto(miles(roundi(_tarjeta[i].x)), Vector2(x + 70, y), 30, Colores.TINTA)
		_texto(decimal(_tarjeta[i].y), Vector2(x + 180, y), 30, Colores.TINTA)
	_boton_redondo(&"medir", "MEDIR", Color("7a1f14"))


func _fila_cercana() -> int:
	var mejor := 0
	for i in _tarjeta.size():
		if absf(_tarjeta[i].x - distancia) < absf(_tarjeta[mejor].x - distancia):
			mejor = i
	return mejor


func _selector_zoom() -> void:
	_boton_caja(&"menos", "−", false)
	_boton_caja(&"mas", "+", false)
	var zoom := (_botones[&"menos"] as Rect2).get_center().lerp((_botones[&"mas"] as Rect2).get_center(), 0.5)
	_texto("%d×" % int(jugador.zoom()), zoom, 42, LETRA)


func _panel_superior() -> void:
	_selector_zoom()
	_flecha(&"bajar", Vector2.DOWN)
	_flecha(&"subir", Vector2.UP)
	_flecha(&"izquierda", Vector2.LEFT)
	_flecha(&"derecha", Vector2.RIGHT)
	_dial(&"rueda_elevacion", torreta * 0.6, false, decimal(torreta), "elevación")
	var lado := "" if absf(deriva) < 0.05 else ("D " if deriva > 0 else "I ")
	_dial(&"rueda_deriva", deriva * 0.6, false, lado + decimal(absf(deriva)), "deriva")
	if ayuda and not is_nan(correccion_ideal):
		_texto("Pon " + decimal(correccion_ideal), Vector2(size.x - _margen.x - 95, _margen.y + 150 + 360), 34, DORADO)


func _panel_derecho() -> void:
	_dial(&"rueda_paralaje", log(foco) * 6.0, true, "%s m" % miles(roundi(foco)), "paralaje")
	# Balas: las del cargador dibujadas, y las de reserva en número
	var caja: Rect2 = _botones[&"recargar"]
	var y := caja.position.y - 58
	var x := caja.position.x
	for i in cargador_lleno:
		_bala(Vector2(x + 14 + i * 26, y), i < cargador)
	_texto("%d / %d" % [cargador, reserva], Vector2(caja.end.x - 48, y), 34, LETRA)
	_boton_caja(&"recargar", "RECARGAR", cargador == 0 and recargando <= 0.0)
	if recargando > 0.0:
		draw_rect(Rect2(caja.position + Vector2(16, caja.size.y - 14), Vector2((caja.size.x - 32) * (1.0 - recargando), 6)), DORADO)
	_boton_redondo(&"disparar", "FUEGO", Color("b3271a"))
	var espera := maxf(cargando, recargando)
	if espera > 0.0:
		var fuego: Rect2 = _botones[&"disparar"]
		draw_circle(fuego.get_center(), fuego.size.x * 0.5, Color(0, 0, 0, 0.6))
		draw_arc(fuego.get_center(), fuego.size.x * 0.5 - 8, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - espera), 48, LETRA, 8, true)


func _bala(c: Vector2, llena: bool) -> void:
	var color := DORADO if llena else Color(1, 1, 1, 0.16)
	draw_rect(Rect2(c.x - 7, c.y - 8, 14, 30), color)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -11), c + Vector2(-3, -25), c + Vector2(3, -25), c + Vector2(7, -11)]), color)


## Rueda estriada: las estrías corren cuando gira, como en una torreta de verdad.
func _dial(id: StringName, fase: float, vertical: bool, valor: String, nombre: String) -> void:
	var caja: Rect2 = _botones[id]
	draw_style_box(_caja_estilo(Color("2f2f2f") if _dedos.values().has(id) else Color("1f1f1f"), 18), caja)
	var largo := caja.size.y if vertical else caja.size.x
	var paso := 0.15
	var k := ceili((-1.35 - fase) / paso)
	while fase + k * paso < 1.35:
		var a := fase + k * paso
		var en := sin(a) * largo * 0.49 + largo * 0.5
		var luz := Color(LETRA, 0.10 + 0.34 * cos(a))
		if vertical:
			var y := caja.position.y + largo - en
			draw_line(Vector2(caja.position.x + 8, y), Vector2(caja.position.x + 44, y), luz, 3)
			draw_line(Vector2(caja.end.x - 44, y), Vector2(caja.end.x - 8, y), luz, 3)
		else:
			var x := caja.position.x + en
			draw_line(Vector2(x, caja.position.y + 5), Vector2(x, caja.position.y + 21), luz, 3)
			draw_line(Vector2(x, caja.end.y - 21), Vector2(x, caja.end.y - 5), luz, 3)
		k += 1
	var c := caja.get_center()
	if vertical:
		_texto(valor, c - Vector2(0, 14), 30 if valor.length() < 7 else 27, LETRA, true)
		_texto(nombre, c + Vector2(0, 22), 23, Color(LETRA, 0.65), true)
	else:
		_texto(valor, c - Vector2(0, 12), 44, LETRA, true)
		_texto(nombre, c + Vector2(0, 24), 21, Color(LETRA, 0.65), true)


func _flecha(id: StringName, hacia: Vector2) -> void:
	var caja: Rect2 = _botones[id]
	draw_style_box(_caja_estilo(Color("3b3b3b") if _dedos.values().has(id) else Color("1f1f1f"), 18), caja)
	var c := caja.get_center()
	var lado := Vector2(-hacia.y, hacia.x)
	draw_colored_polygon(PackedVector2Array([c + hacia * 20, c - hacia * 16 + lado * 26, c - hacia * 16 - lado * 26]), LETRA)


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
	draw_style_box(_caja_estilo(DORADO if encendido else Color("1f1f1f"), 18), caja)
	_texto(texto, caja.get_center(), (34 if texto.length() < 8 else 32) if texto.length() > 1 else 60, Colores.TINTA if encendido else LETRA)


func _cartel(texto: String, c: Vector2, tam: int, color: Color) -> void:
	var fuente := get_theme_default_font()
	var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_style_box(_caja_estilo(Color(0.04, 0.04, 0.04, 0.78), 16), Rect2(c - Vector2(ancho * 0.5 + 26, tam * 0.82), Vector2(ancho + 52, tam * 1.64)))
	_texto(texto, c, tam, color)


func _ancho(texto: String, tam: int) -> float:
	return get_theme_default_font().get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x


## Texto que empieza en `p`, centrado en alto.
func _texto_en(texto: String, p: Vector2, tam: int, color: Color) -> void:
	_texto(texto, p + Vector2(_ancho(texto, tam) * 0.5, 0), tam, color)


## Texto que termina en `p`.
func _texto_der(texto: String, p: Vector2, tam: int, color: Color) -> void:
	_texto(texto, p - Vector2(_ancho(texto, tam) * 0.5, 0), tam, color)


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
