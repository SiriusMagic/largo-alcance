class_name Minimapa
extends Control
## El valle visto desde arriba, contigo al centro y el norte arriba. Se dibuja aparte para que nada se salga del cuadro.

const ANCHO := 520.0        ## metros que se ven de lado a lado

var hud: Hud
var juego: Principal


func _init() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if juego == null or size.x < 4.0:
		return
	var yo := Vector2(juego.jugador.global_position.x, juego.jugador.global_position.z)
	var por_metro := size.x / ANCHO
	var medio := size * 0.5
	var foto := juego.mapa()
	draw_rect(Rect2(Vector2.ZERO, size), Color("4a5a3a") if juego.mundo.selva != null else (Color("aab4bf") if juego.mundo.nevado else Color("8a7a5c")))
	if foto != null:
		var pixel := foto.get_width() / (TerrenoDatos.MITAD * 2.0)
		var esquina := yo + Vector2.ONE * TerrenoDatos.MITAD - medio / por_metro
		draw_texture_rect_region(foto, Rect2(Vector2.ZERO, size), Rect2(esquina * pixel, size / por_metro * pixel), Color(0.92, 0.94, 0.92))
	var en := func(p: Vector2) -> Vector2: return medio + (p - yo) * por_metro
	# El camino, o el río
	var linea := PackedVector2Array()
	var otra := PackedVector2Array()
	for k in 15:
		var z := yo.y + (k - 7) * 45.0
		linea.append(en.call(Vector2(Selva.rio(z) if juego.mundo.selva != null else (Nieve.senda(z) if juego.mundo.nevado else (Abierto.cauce(z) if Abierto.puesto else Mundo.camino(z))), z)))
		otra.append(en.call(Vector2(Mundo.pista(z), z)))
	if juego.mundo.selva != null:
		draw_polyline(linea, Color("5f8a92"), 2.0 * Selva.borde_del_agua() * por_metro, true)
	elif juego.mundo.nevado:
		draw_polyline(linea, Color("6d6f74", 0.85), 4, true)
	elif Abierto.puesto:
		draw_polyline(linea, Color("8fa5a0", 0.7), 7, true)
		_caminos(yo, en)
	else:
		draw_polyline(linea, Color("8fa5a0", 0.7), 7, true)
		draw_polyline(otra, Color("e0d2ab"), 4, true)
	for q in juego.mundo.sitios_de_casas():
		var p: Vector2 = en.call(q)
		if Rect2(Vector2.ZERO, size).grow(14).has_point(p):
			draw_rect(Rect2(p - Vector2(5.5, 4.5), Vector2(11, 9)), Color("d9cfb8"))
			draw_rect(Rect2(p - Vector2(5.5, 4.5), Vector2(11, 9)), Color(0.12, 0.11, 0.09, 0.8), false, 1.5)
	for f in juego.mundo.fuentes:
		draw_circle(en.call(Vector2(f.x, f.z)), 4, Color("7fc0e6"))
	if Abierto.puesto:
		for v: Array in Abierto.VIVACS:
			var p: Vector2 = en.call(v[2])
			if Rect2(Vector2.ZERO, size).grow(-8).has_point(p):
				draw_circle(p, 9, Color(0.03, 0.06, 0.05, 0.85))
				draw_polyline(PackedVector2Array([p + Vector2(-6, 4), p + Vector2(0, -6), p + Vector2(6, 4), p + Vector2(-6, 4)]), Color("7fd6a4"), 2, true)
	# Cono de lo que miras
	var a := -juego.jugador.guinada - juego.jugador.mirada.x
	var frente := Vector2(sin(a), -cos(a))
	var lado := Vector2(-frente.y, frente.x)
	draw_colored_polygon(PackedVector2Array([medio, medio + frente * 86 + lado * 46, medio + frente * 86 - lado * 46]), Color(1, 1, 1, 0.17))
	for b in juego.blancos:
		if b.detectado and b.en_pie:
			_punto(en.call(Vector2(b.global_position.x, b.global_position.z)), Lienzo.LED, "", hud)
	for g in juego.patrullas.guardias:
		if g.en_pie and (g.marcado or g.visto or g.estado == Guardia.Estado.ALERTA):
			_punto(en.call(Vector2(g.global_position.x, g.global_position.z)), Lienzo.LED if g.estado == Guardia.Estado.ALERTA else Lienzo.AMBAR, "", hud)
	if juego.patrullas.dormidos != null:
		for p in juego.patrullas.dormidos.marcados():
			_punto(en.call(Vector2(p.x, p.z)), Lienzo.AMBAR, "", hud)
	for v in juego.patrullas.vigias:
		if v.en_el_aire() and v.global_position.distance_to(juego.jugador.global_position) < Vigia.SE_OYE:
			var p: Vector2 = en.call(Vector2(v.global_position.x, v.global_position.z))
			if Rect2(Vector2.ZERO, size).grow(-10).has_point(p):
				draw_circle(p, 12.0, Color(0.03, 0.06, 0.05, 0.85))
				Iconos.cuadro(self, p, 8.0, Lienzo.LED if v.hace == Vigia.Hace.SIGUE else Lienzo.AMBAR)
	for c in juego.volante.todos():
		if c.conocido and not c.contigo and not c.tirada:
			var p: Vector2 = en.call(Vector2(c.global_position.x, c.global_position.z))
			if Rect2(Vector2.ZERO, size).grow(-10).has_point(p):
				Iconos.ruedas(self, p, 9.0, Color("7fd6a4") if c.libre() else Lienzo.LED, c.clase == &"moto")
	if hud.objetivo >= 0.0:
		var meta: Vector2 = Abierto.destino if Abierto.puesto else (Operaciones.PUNTO_DE_TIRO if hud.objetivo > 2060.0 else Operaciones.JEFE)
		_punto(en.call(meta), Lienzo.NARANJA, "", hud)
	if is_instance_valid(juego.recogida):
		_punto(en.call(Vector2(juego.recogida.lugar.x, juego.recogida.lugar.z)), Lienzo.VERDE, "H", hud)
	if is_instance_valid(juego.escuadra):
		for i in juego.escuadra.gente.size():
			var c: Companero = juego.escuadra.gente[i]
			_punto(en.call(Vector2(c.global_position.x, c.global_position.z)), Hud.color_de(i + 1), str(i + 2), hud)
	if juego.suelta.hay():
		_mochila(en.call(Vector2(juego.inventario.fuera.lugar.x, juego.inventario.fuera.lugar.z)))
	# Tú
	draw_colored_polygon(PackedVector2Array([medio + frente * 13, medio - frente * 9 + lado * 9, medio - frente * 4, medio - frente * 9 - lado * 9]), Color(0, 0, 0, 0.8))
	draw_colored_polygon(PackedVector2Array([medio + frente * 10, medio - frente * 6.5 + lado * 6.5, medio - frente * 3, medio - frente * 6.5 - lado * 6.5]), Color.WHITE)
	_letra("N", Vector2(size.x * 0.5, 12), 17)


## Los caminos del territorio abierto que pasan por aquí.
func _caminos(yo: Vector2, en: Callable) -> void:
	for camino in Abierto.caminos():
		var tramo := PackedVector2Array()
		for p in camino:
			if absf(p.x - yo.x) < ANCHO * 0.6 and absf(p.y - yo.y) < ANCHO * 0.6:
				tramo.append(en.call(p))
			elif tramo.size() > 1:
				draw_polyline(tramo, Color("e0d2ab"), 4, true)
				tramo = PackedVector2Array()
			else:
				tramo.clear()
		if tramo.size() > 1:
			draw_polyline(tramo, Color("e0d2ab"), 4, true)


## La tuya, donde la dejaste, con los metros que faltan.
func _mochila(p: Vector2) -> void:
	var dentro := Rect2(Vector2.ZERO, size).grow(-15)
	p = p.clamp(dentro.position, dentro.end)
	draw_circle(p, 12.5, Color(0, 0, 0, 0.8))
	draw_arc(p, 12.5, 0, TAU, 24, Lienzo.DORADO, 2.0, true)
	Iconos.mochila(self, p, 7.5, Lienzo.DORADO)
	var d := juego.suelta.lejos()
	if d > 8.0:
		var texto := "%s m" % Lienzo.miles(ceili(d))
		var ancho := get_theme_default_font().get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_letra(texto, Vector2(clampf(p.x, ancho * 0.5 + 4, size.x - ancho * 0.5 - 4), p.y + (22 if p.y < size.y * 0.7 else -22)), 16, Lienzo.DORADO)


## Lo que está lejos queda pegado al borde, en su dirección.
func _punto(p: Vector2, color: Color, texto: String, _de: Hud) -> void:
	var dentro := Rect2(Vector2.ZERO, size).grow(-11)
	var fuera := not dentro.has_point(p)
	p = p.clamp(dentro.position, dentro.end)
	var r := 9.0 if texto != "" else (6.0 if fuera else 7.0)
	draw_circle(p, r + 1.5, Color(0, 0, 0, 0.75))
	draw_circle(p, r, color)
	if texto != "":
		_letra(texto, p, 15, Color(0.08, 0.08, 0.08), false)


func _letra(texto: String, c: Vector2, tam: int, color := Color.WHITE, borde := true) -> void:
	var fuente := get_theme_default_font()
	var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var base := c + Vector2(-ancho * 0.5, (fuente.get_ascent(tam) - fuente.get_descent(tam)) * 0.5)
	if borde:
		draw_string_outline(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, 0.7))
	draw_string(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)
