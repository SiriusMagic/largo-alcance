extends Control
## Lo primero que se ve al abrir la app: tu imagen y una barra mientras se arma el valle. Si la vez pasada se cerró a medias, lo dice.

const JUEGO := "res://juego/principal.tscn"

var _avance := 0.0
var _listo := false
var _pregunta := &""              ## nada, &"fallo" o &"apartada": una hoja antes de abrir
var _copiado := false
var _botones: Dictionary[StringName, Rect2] = {}
var _imagen: Texture2D = preload("res://pantallas/carga.jpg")


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if Arranque.empezar():
		_pregunta = &"fallo"
		Arranque.esperar()
	elif Arranque.hay_apartada() and Arranque.version_antes != Arranque.version():
		_pregunta = &"apartada"
		Arranque.en_pausa(true)
	else:
		_abrir()


func _abrir() -> void:
	_pregunta = &""
	_botones.clear()
	Arranque.paso("Cargar las piezas del juego%s" % (" (modo seguro)" if Arranque.seguro else ""))
	ResourceLoader.load_threaded_request(JUEGO)
	set_process(true)


func _notification(que: int) -> void:
	if _pregunta != &"":
		return
	if que == NOTIFICATION_APPLICATION_PAUSED:
		Arranque.en_pausa(true)
	elif que == NOTIFICATION_APPLICATION_RESUMED:
		Arranque.en_pausa(false)


func _process(delta: float) -> void:
	if _pregunta != &"":
		return
	var cuanto := []
	var estado := ResourceLoader.load_threaded_get_status(JUEGO, cuanto)
	var meta: float = 0.9 if estado == ResourceLoader.THREAD_LOAD_LOADED else cuanto[0] * 0.85
	_avance = move_toward(_avance, meta, delta * 1.4)
	queue_redraw()
	if estado == ResourceLoader.THREAD_LOAD_FAILED or estado == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		Arranque.se_quedo = "Cargar las piezas del juego"
		_pregunta = &"fallo"
		return
	if _listo:
		# Armar el valle detiene la pantalla un momento: la imagen y la barra se quedan puestas
		Arranque.paso("Armar el valle")
		get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(JUEGO))
		set_process(false)
	elif estado == ResourceLoader.THREAD_LOAD_LOADED and _avance >= 0.899:
		_listo = true


## La imagen entra completa de arriba abajo; en los teléfonos largos se ven los bordes alargados.
func _draw() -> void:
	var medida := _imagen.get_size()
	var e := minf(size.y / medida.y, size.x / (medida.y * 16.0 / 9.0))
	draw_rect(Rect2(Vector2.ZERO, size), Color("090a0a"))
	draw_texture_rect(_imagen, Rect2((size - medida * e) * 0.5, medida * e), false)
	if _pregunta != &"":
		_hoja()
		return
	var alto := size.y * 0.962
	var ancho := minf(size.x, size.y * 16.0 / 9.0)
	var x := (size.x - ancho) * 0.5 + ancho * 0.037
	var largo := ancho * 0.926
	draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.86), Vector2(size.x, size.y * 0.86), size, Vector2(0, size.y)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.8), Color(0, 0, 0, 0.8)]))
	draw_rect(Rect2(x, alto, largo, 7), Color(1, 1, 1, 0.22))
	draw_rect(Rect2(x, alto, largo * _avance, 7), Color("e3d9b8"))
	var fuente := ThemeDB.fallback_font
	draw_string(fuente, Vector2(x, alto - 14), "Preparando el valle", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("f1ece0"))
	draw_string(fuente, Vector2(x, alto - 14), "%d %%" % roundi(_avance * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, largo, 26, Color("f1ece0"))


# --- La hoja de cuando la vez pasada se cerró ----------------------------------------------

const HUESO := Color("f1ece0")
const NARANJA := Color("e8782f")

func _hoja() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.045, 0.86))
	var u := minf(size.x / 1920.0, size.y / 1080.0)
	var marco := Rect2(size * 0.5 - Vector2(780, 400) * u, Vector2(1560, 800) * u)
	draw_style_box(_caja(Color("12181b"), Color(1, 1, 1, 0.16)), marco)
	var x := marco.position.x + 60 * u
	var y := marco.position.y + 100 * u
	var fallo := _pregunta == &"fallo"
	_letra("La vez pasada el juego se cerró al abrir" if fallo else "Tienes una partida guardada aparte", Vector2(x, y), 52 * u, HUESO)
	y += 78 * u
	var lineas: Array[String] = []
	if fallo:
		lineas = ["Se quedó en: %s" % (Arranque.se_quedo if Arranque.se_quedo != "" else "sin dato"), "Tu partida sigue guardada, y hay una copia." if FileAccess.file_exists(Arranque.PARTIDA) else "Todavía no hay una partida guardada.",
			"El modo seguro abre con los gráficos al mínimo, solo esta vez."]
	else:
		lineas = ["La apartaste porque el juego se cerraba al abrir.", "Si la recuperas, la que juegas ahora queda en una copia."]
	for l in lineas:
		_letra(l, Vector2(x, y), 34 * u, Color(HUESO, 0.82))
		y += 54 * u
	_botones.clear()
	var filas: Array = []
	if fallo:
		filas = [[[&"seguro", "ABRIR EN MODO SEGURO"], [&"normal", "ABRIR NORMAL"]], [[&"copiar", "INFORME COPIADO" if _copiado else "COPIAR INFORME"]]]
		if Arranque.fallos >= 2 and FileAccess.file_exists(Arranque.PARTIDA):
			filas[1].append([&"apartar", "APARTAR MI PARTIDA Y EMPEZAR OTRA"])
	else:
		filas = [[[&"recuperar", "RECUPERARLA"], [&"normal", "SEGUIR CON LA DE AHORA"]]]
	var alto := 112 * u
	var by := marco.end.y - 60 * u - filas.size() * alto - (filas.size() - 1) * 24 * u
	for fila: Array in filas:
		var ancho := (marco.size.x - 120 * u - (fila.size() - 1) * 24 * u) / fila.size()
		for k in fila.size():
			var r := Rect2(x + k * (ancho + 24 * u), by, ancho, alto)
			var primero: bool = fila[k][0] in [&"seguro", &"recuperar"]
			_botones[fila[k][0]] = r
			draw_style_box(_caja(Color("4a2a18") if primero else Color("1c2529"), NARANJA if primero else Color(1, 1, 1, 0.22)), r)
			draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.get_center().y + 11 * u), fila[k][1], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, roundi(32 * u), HUESO)
		by += alto + 24 * u


func _letra(texto: String, donde: Vector2, tam: float, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(tam), color)


func _caja(fondo: Color, borde: Color) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = fondo
	c.border_color = borde
	c.set_border_width_all(2)
	c.set_corner_radius_all(6)
	return c


func _gui_input(que: InputEvent) -> void:
	if _pregunta == &"" or not que is InputEventMouseButton or not que.pressed or que.button_index != MOUSE_BUTTON_LEFT:
		return
	for id in _botones:
		if _botones[id].has_point(que.position):
			tocar(id)
			return


func tocar(id: StringName) -> void:
	match id:
		&"copiar":
			DisplayServer.clipboard_set(Arranque.informe())
			_copiado = true
			queue_redraw()
			return
		&"seguro": Arranque.seguro = true
		&"apartar":
			Arranque.apartar()
			Arranque.seguro = true
		&"recuperar": Arranque.recuperar()
	_abrir()
