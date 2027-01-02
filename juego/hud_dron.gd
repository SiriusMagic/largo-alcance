class_name HudDron
extends Control
## Lo que se ve sobre la cámara del dron. Solo SALIR, ÓPTICA y ZOOM se quedan con el toque: todo lo demás mueve la cámara.

const LINEA := Color(0.92, 0.94, 0.95, 0.80)
const CLARO := Color(0.95, 0.96, 0.97, 0.94)
const AMBAR := Color("eb9e47")
const LISTO := Color("f5bf59")
const POCO := Color("eb6e47")
const RUMBOS: Array[String] = ["N", "NE", "E", "SE", "S", "SO", "O", "NO"]

var dron: Dron
var _salir := Rect2()
var _optica := Rect2()
var _zoom := Rect2()
var _dedos := {}                          ## cada dedo: el botón que tocó, o vacío si mueve la cámara
var _bajo := &""
var _sube := Rect2()                      ## solo con el dron pequeño: subir, bajar y la palanca
var _baja := Rect2()
var _palo := Vector2.ZERO                 ## dónde se apoyó el pulgar
var _pulgar := -1
var _chapa := StyleBoxFlat.new()
var _fuente: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_chapa.set_border_width_all(2)
	_chapa.set_corner_radius_all(8)
	_fuente = dron.juego.hud.get_theme_font(&"font", &"Label")


func soltar() -> void:
	_dedos.clear()
	_bajo = &""
	_soltar_palo()


func _chico() -> DronChico:
	return dron as DronChico


func _soltar_palo() -> void:
	_pulgar = -1
	if _chico() != null:
		_chico().palanca = Vector2.ZERO
		_chico().sube = 0.0


func _ubicar() -> void:
	var u := size.y / 1080.0
	var m := _margen()
	_salir = Rect2(size.x - m.x - 24 * u - 170 * u, m.y + 34 * u, 170 * u, 66 * u)
	var y := size.y - m.y - 34 * u - 66 * u
	_zoom = Rect2(size.x - m.x - 24 * u - 150 * u, y, 150 * u, 66 * u)
	_optica = Rect2(_zoom.position.x - 172 * u, y, 156 * u, 66 * u)
	_sube = Rect2(size.x - m.x - 24 * u - 150 * u, size.y * 0.5 - 20 * u, 150 * u, 96 * u)
	_baja = Rect2(_sube.position.x, _sube.end.y + 18 * u, 150 * u, 96 * u)


func _margen() -> Vector2:
	var u := size.y / 1080.0
	return Vector2(maxf(dron.juego.hud._margen.x, 48 * u), 46 * u)


func _boton_en(p: Vector2) -> StringName:
	_ubicar()
	for b: Array in [[&"salir", _salir], [&"optica", _optica], [&"zoom", _zoom]] + ([[&"subir", _sube], [&"bajar", _baja]] if _chico() != null else []):
		if (b[1] as Rect2).grow(14).has_point(p):
			return b[0]
	return &""


func _input(evento: InputEvent) -> void:
	if not visible or dron == null or not dron.mirando:
		return
	if evento is InputEventScreenTouch:
		if evento.pressed:
			var id := _boton_en(evento.position)
			_dedos[evento.index] = id
			_bajo = id
			if _chico() != null:
				if id in [&"subir", &"bajar"]:
					_chico().sube = 1.0 if id == &"subir" else -1.0
				elif id == &"" and _pulgar < 0 and evento.position.x < size.x * 0.40 and evento.position.y > size.y * 0.35:
					_pulgar = evento.index
					_palo = evento.position
		elif _dedos.has(evento.index):
			var id: StringName = _dedos[evento.index]
			_dedos.erase(evento.index)
			_bajo = &""
			if _chico() != null:
				if id in [&"subir", &"bajar"]:
					_chico().sube = 0.0
				if evento.index == _pulgar:
					_pulgar = -1
					_chico().palanca = Vector2.ZERO
			if id != &"" and _boton_en(evento.position) == id:
				tocar(id)
		get_viewport().set_input_as_handled()
	elif evento is InputEventScreenDrag:
		if evento.index == _pulgar:
			_chico().palanca = ((evento.position - _palo) / (120.0 * size.y / 1080.0)).limit_length(1.0)
		elif _dedos.get(evento.index, &"nada") == &"":
			dron.mover(evento.relative, size.y)
		get_viewport().set_input_as_handled()


func tocar(id: StringName) -> void:
	match id:
		&"salir": dron.mirar(false)
		&"optica": dron.cambiar_optica()
		&"zoom": dron.cambiar_zoom()


# --- Dibujo ---------------------------------------------------------------------------------------------

func _texto(que: String, p: Vector2, tam: float, color: Color, donde := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var t := int(tam)
	var ancho := _fuente.get_string_size(que, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
	var x := p.x - (ancho * 0.5 if donde == HORIZONTAL_ALIGNMENT_CENTER else (ancho if donde == HORIZONTAL_ALIGNMENT_RIGHT else 0.0))
	var y := p.y + (_fuente.get_ascent(t) - _fuente.get_descent(t)) * 0.5
	draw_string_outline(_fuente, Vector2(x, y), que, HORIZONTAL_ALIGNMENT_LEFT, -1, t, maxi(3, t / 7), Color(0, 0, 0, 0.55))
	draw_string(_fuente, Vector2(x, y), que, HORIZONTAL_ALIGNMENT_LEFT, -1, t, color)


func _caja(r: Rect2, fuerte := false, abajo := false) -> void:
	_chapa.bg_color = Color(0.05, 0.07, 0.09, 0.62) if not abajo else Color(0.92, 0.62, 0.28, 0.35)
	_chapa.border_color = Color(0.92, 0.94, 0.95, 0.85 if fuerte else 0.45)
	draw_style_box(_chapa, r)


func _esquinas(r: Rect2, largo: Vector2, color: Color, grueso: float) -> void:
	for x: float in [0.0, 1.0]:
		for y: float in [0.0, 1.0]:
			var p := r.position + r.size * Vector2(x, y)
			var va := Vector2(1.0 - 2.0 * x, 1.0 - 2.0 * y)
			draw_polyline(PackedVector2Array([p + Vector2(va.x * largo.x, 0), p, p + Vector2(0, va.y * largo.y)]), color, grueso)


func _draw() -> void:
	if dron == null or not dron.mirando:
		return
	_ubicar()
	var u := size.y / 1080.0
	var m := _margen()
	var c := size * 0.5
	_esquinas(Rect2(m, size - m * 2.0), Vector2(54, 54) * u, Color(LINEA, 0.55), 2.5 * u)
	_cinta(u)
	# Enlace, batería y salir
	var e := Vector2(m.x + 40 * u, _salir.get_center().y)
	for k in 3:
		draw_arc(e + Vector2(14 * u, 10 * u), (5 + 8 * k) * u, -PI * 0.78, -PI * 0.22, 14, CLARO, 2.5 * u, true)
	_texto(dron.titulo(), e + Vector2(40 * u, 0), 27 * u, CLARO, HORIZONTAL_ALIGNMENT_LEFT)
	_caja(_salir, true, _bajo == &"salir")
	_texto("SALIR", _salir.get_center() - Vector2(14 * u, 0), 28 * u, CLARO)
	var f := _salir.get_center() + Vector2(48 * u, 0)
	draw_polyline(PackedVector2Array([f + Vector2(-5, -10) * u, f + Vector2(5, 0) * u, f + Vector2(-5, 10) * u]), CLARO, 2.5 * u, true)
	var parte := dron.bateria / dron.dura()
	var tinta := POCO if parte < 0.2 else CLARO
	_texto("%d s" % ceili(dron.bateria), Vector2(_salir.position.x - 24 * u, _salir.get_center().y), 28 * u, tinta, HORIZONTAL_ALIGNMENT_RIGHT)
	var pila := Rect2(_salir.position.x - 206 * u, _salir.get_center().y - 12 * u, 92 * u, 24 * u)
	draw_rect(pila, tinta, false, 2.0 * u)
	draw_rect(Rect2(pila.end.x + 1, pila.position.y + 7 * u, 4 * u, 10 * u), tinta)
	draw_rect(Rect2(pila.position + Vector2(4, 4) * u, Vector2((pila.size.x - 8 * u) * parte, pila.size.y - 8 * u)), tinta)
	_centro(c, u)
	_etiquetas(u)
	# Abajo: qué óptica, cuánto zoom y a cuántos metros de ti
	var x := m.x + 24 * u
	for ch: Array in [[Dron.NOMBRE_OPTICA[dron.optica], 160.0, true], ["%d×" % int(dron.aumento()), 82.0, false], ["DIST %s m" % Hud.miles(dron.metros_al_punto()), 220.0, false]]:
		var r := Rect2(x, _zoom.position.y, (ch[1] as float) * u, _zoom.size.y)
		_caja(r, ch[2])
		_texto(ch[0], r.get_center(), 27 * u, CLARO)
		x = r.end.x + 18 * u
	for b: Array in [[&"optica", _optica, "ÓPTICA"], [&"zoom", _zoom, "ZOOM"]]:
		_caja(b[1], true, _bajo == b[0])
		_texto(b[2], (b[1] as Rect2).get_center(), 28 * u, CLARO)
	if _chico() != null:
		_mandos(u)
	_peligro(u)


## El rumbo y su cinta: 45 grados a cada lado, rayas cada 2 y más largas cada 10.
func _cinta(u: float) -> void:
	var g := dron.rumbo()
	var medio := size.x * 0.5
	var y := 100.0 * u
	_texto("%03d° %s" % [roundi(g) % 360, RUMBOS[int((g + 22.5) / 45.0) % 8]], Vector2(medio, 62 * u), 40 * u, CLARO)
	var paso := size.x * 0.40 / 90.0
	for k in range(ceili((g - 45.0) / 2.0) * 2, floori(g + 45.0) + 1, 2):
		var lejos := absf(k - g) / 45.0
		var alto := (12.0 if k % 10 == 0 else 7.0) * u
		draw_line(Vector2(medio + (k - g) * paso, y - alto), Vector2(medio + (k - g) * paso, y + alto), Color(LINEA, 0.85 * (1.0 - lejos * lejos)), 2.0 * u if k % 10 != 0 else 2.6 * u)
	draw_line(Vector2(medio, y - 18 * u), Vector2(medio, y + 20 * u), AMBAR, 4.0 * u)


## Corchetes, cruz abierta y el anillo que se llena al sostener a alguien.
func _centro(c: Vector2, u: float) -> void:
	var medio := Vector2(245, 230) * u
	_esquinas(Rect2(c - medio, medio * 2.0), Vector2(112, 112) * u, CLARO, 3.2 * u)
	for va: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var tope := medio.x if va.y == 0.0 else medio.y
		draw_line(c + va * (tope + 8 * u), c + va * (tope - 70 * u), Color(CLARO, 0.85), 2.4 * u)
		draw_line(c + va * 24 * u, c + va * 46 * u, Color(CLARO, 0.75), 2.4 * u)
		draw_line(c + va * 76 * u, c + va * 100 * u, Color(CLARO, 0.55), 2.4 * u)
	var r := 150.0 * u
	draw_arc(c, r, 0, TAU, 72, Color(0.86, 0.89, 0.91, 0.35), 2.5 * u, true)
	if dron.progreso > 0.01:
		var lleno := dron.progreso >= 1.0
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * dron.progreso, 72, LISTO if lleno else AMBAR, (6.0 if lleno else 5.0) * u, true)
		if lleno:
			_texto("SEÑALADO", c + Vector2(0, medio.y + 34 * u), 26 * u, LISTO)


## Los señalados llevan los metros y el rumbo desde donde estás tú. Quien solo se dejó ver, un punto.
func _etiquetas(u: float) -> void:
	var puestas: Array[Rect2] = [_salir, _optica, _zoom]
	for g in dron.juego.patrullas.guardias:
		if not g.en_pie or not g.marcado or dron.camara.is_position_behind(g.global_position):
			continue
		var p := dron.camara.unproject_position(g.global_position + Vector3(0, 2.0, 0))
		if not Rect2(Vector2.ZERO, size).grow(-30 * u).has_point(p):
			continue
		draw_circle(p, 5.0 * u, LISTO, true, -1.0, true)
		var d := dron.datos_de(g)
		var r := Rect2(p + Vector2(-86, -52) * u, Vector2(172, 36) * u)
		if puestas.any(func(q: Rect2) -> bool: return q.intersects(r)):
			continue
		puestas.append(r)
		_caja(r)
		_texto("%s m · %03d°" % [Hud.miles(d[0]), d[1]], r.get_center(), 22 * u, LISTO)
	# Tú, para ubicarte
	var yo := dron.juego.jugador.global_position + Vector3(0, 2.0, 0)
	if not dron.camara.is_position_behind(yo):
		var p := dron.camara.unproject_position(yo)
		if Rect2(Vector2.ZERO, size).grow(-40 * u).has_point(p):
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(-9, -16) * u, p + Vector2(9, -16) * u]), Color("8fd0ee"))
			_texto("TÚ", p - Vector2(0, 32 * u), 24 * u, Color("8fd0ee"))


## La palanca, subir y bajar, y lo cerca que están de derribarlo.
func _mandos(u: float) -> void:
	for b: Array in [[&"subir", _sube, "SUBIR"], [&"bajar", _baja, "BAJAR"]]:
		_caja(b[1], true, _bajo == b[0])
		_texto(b[2], (b[1] as Rect2).get_center(), 28 * u, CLARO)
	var c := _palo if _pulgar >= 0 else Vector2(size.x * 0.17, size.y * 0.66)
	draw_circle(c, 118 * u, Color(0.05, 0.07, 0.09, 0.22), true, -1.0, true)
	draw_arc(c, 118 * u, 0, TAU, 64, Color(LINEA, 0.6), 2.5 * u, true)
	draw_circle(c + _chico().palanca * 78 * u, 44 * u, Color(CLARO, 0.30), true, -1.0, true)
	if _chico().peligro > 0.05:
		_texto("LE ESTÁN TIRANDO", Vector2(size.x * 0.5, 200 * u), 30 * u, POCO)
		draw_rect(Rect2(size.x * 0.5 - 140 * u, 222 * u, 280 * u * _chico().peligro, 8 * u), POCO)
		draw_rect(Rect2(size.x * 0.5 - 140 * u, 222 * u, 280 * u, 8 * u), Color(POCO, 0.5), false, 1.5 * u)


## Mientras miras por el dron, abajo siguen buscándote.
func _peligro(u: float) -> void:
	var j := dron.juego
	var peor := 0.0
	var alerta := false
	for g in j.patrullas.guardias:
		if g.en_pie:
			peor = maxf(peor, g.sospecha)
			alerta = alerta or (g.estado == Guardia.Estado.ALERTA and g.te_ve)
	if not alerta and peor < 45.0:
		return
	var texto := "TE DESCUBRIERON" if alerta else "ALGUIEN SOSPECHA"
	var color := Color(POCO, 0.7 + 0.3 * sin(j.clima.tiempo * 8.0)) if alerta else AMBAR
	_texto(texto, Vector2(size.x * 0.5, 158 * u), 30 * u, color)
