extends Control
## Lo primero que se ve al abrir la app: tu imagen y una barra mientras se arma el valle.

const JUEGO := "res://juego/principal.tscn"

var _avance := 0.0
var _listo := false
var _imagen: Texture2D = preload("res://pantallas/carga.jpg")


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	ResourceLoader.load_threaded_request(JUEGO)


func _process(delta: float) -> void:
	var cuanto := []
	var estado := ResourceLoader.load_threaded_get_status(JUEGO, cuanto)
	var meta: float = 0.9 if estado == ResourceLoader.THREAD_LOAD_LOADED else cuanto[0] * 0.85
	_avance = move_toward(_avance, meta, delta * 1.4)
	queue_redraw()
	if _listo:
		# Armar el valle detiene la pantalla un momento: la imagen y la barra se quedan puestas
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
