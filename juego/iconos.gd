class_name Iconos
extends RefCounted
## Iconos dibujados con líneas y figuras. `t` es la mitad del tamaño.


static func menu(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for i in 3:
		var y := (i - 1) * t * 0.62
		d.draw_line(c + Vector2(-t, y), c + Vector2(t, y), color, t * 0.2)


static func pila(d: CanvasItem, c: Vector2, t: float, color: Color, cuanto: float) -> void:
	d.draw_rect(Rect2(c - Vector2(t, t * 0.5), Vector2(t * 1.9, t)), color, false, t * 0.12)
	d.draw_rect(Rect2(c + Vector2(t * 0.98, -t * 0.2), Vector2(t * 0.14, t * 0.4)), color)
	d.draw_rect(Rect2(c - Vector2(t * 0.84, t * 0.34), Vector2(t * 1.58 * clampf(cuanto, 0.0, 1.0), t * 0.68)), color)


static func senal(d: CanvasItem, c: Vector2, t: float, color: Color, barras: int) -> void:
	for i in 5:
		var alto := t * (0.35 + 0.33 * i)
		d.draw_rect(Rect2(c + Vector2((i - 2.5) * t * 0.44, t * 0.8 - alto), Vector2(t * 0.28, alto)), color if i < barras else Color(color, 0.28))


static func cama(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_line(c + Vector2(-t, -t * 0.7), c + Vector2(-t, t * 0.7), color, t * 0.2)
	d.draw_rect(Rect2(c + Vector2(-t, 0), Vector2(t * 2, t * 0.36)), color)
	d.draw_line(c + Vector2(t * 0.92, 0), c + Vector2(t * 0.92, t * 0.7), color, t * 0.2)
	d.draw_circle(c + Vector2(-t * 0.58, -t * 0.28), t * 0.24, color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.22, -t * 0.46), Vector2(t * 1.2, t * 0.5)), color)


static func gota(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var p := PackedVector2Array([c + Vector2(0, -t)])
	for i in 13:
		var a := lerpf(-0.45, PI + 0.45, i / 12.0)
		p.append(c + Vector2(cos(a) * t * 0.62, t * 0.32 + sin(a) * t * 0.62))
	d.draw_colored_polygon(p, color)


static func muslo(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var p := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		p.append(c + Vector2(t * 0.28, -t * 0.28) + Vector2(cos(a) * t * 0.72, sin(a) * t * 0.52).rotated(-0.78))
	d.draw_colored_polygon(p, color)
	d.draw_line(c + Vector2(-t * 0.1, t * 0.1), c + Vector2(-t * 0.62, t * 0.62), color, t * 0.26)
	d.draw_circle(c + Vector2(-t * 0.80, t * 0.56), t * 0.2, color)
	d.draw_circle(c + Vector2(-t * 0.56, t * 0.80), t * 0.2, color)


static func mochila(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_arc(c + Vector2(0, -t * 0.72), t * 0.26, PI, TAU, 10, color, t * 0.14)
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.66, 0.95), Vector2(-0.66, -0.25), Vector2(-0.46, -0.66), Vector2(0.46, -0.66), Vector2(0.66, -0.25), Vector2(0.66, 0.95)]:
		p.append(c + q * t)
	d.draw_colored_polygon(p, color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.92, t * 0.1), Vector2(t * 0.18, t * 0.62)), color)
	d.draw_rect(Rect2(c + Vector2(t * 0.74, t * 0.1), Vector2(t * 0.18, t * 0.62)), color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.38, t * 0.2), Vector2(t * 0.76, t * 0.5)), Color(0.09, 0.11, 0.13), false, t * 0.11)
	d.draw_line(c + Vector2(-t * 0.38, -t * 0.2), c + Vector2(t * 0.38, -t * 0.2), Color(0.09, 0.11, 0.13), t * 0.11)


static func nube(d: CanvasItem, c: Vector2, t: float, color: Color, llueve: bool) -> void:
	d.draw_circle(c + Vector2(-t * 0.45, -t * 0.1), t * 0.36, color)
	d.draw_circle(c + Vector2(t * 0.05, -t * 0.36), t * 0.5, color)
	d.draw_circle(c + Vector2(t * 0.55, -t * 0.08), t * 0.34, color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.45, -t * 0.14), Vector2(t, t * 0.40)), color)
	if llueve:
		for i in 4:
			var p := c + Vector2((i - 1.5) * t * 0.36, t * 0.48)
			d.draw_line(p, p + Vector2(-t * 0.13, t * 0.36), Color("6fb1dc"), t * 0.13)


static func agachado(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_circle(c + Vector2(-t * 0.12, -t * 0.72), t * 0.2, color)
	var g := t * 0.27
	d.draw_polyline(PackedVector2Array([c + Vector2(-t * 0.2, -t * 0.45), c + Vector2(-t * 0.34, t * 0.16)]), color, g * 1.15)
	d.draw_polyline(PackedVector2Array([c + Vector2(-t * 0.34, t * 0.16), c + Vector2(t * 0.24, t * 0.18), c + Vector2(t * 0.22, t * 0.80), c + Vector2(t * 0.42, t * 0.84)]), color, g * 0.8)
	d.draw_polyline(PackedVector2Array([c + Vector2(-t * 0.34, t * 0.16), c + Vector2(-t * 0.26, t * 0.78), c + Vector2(-t * 0.82, t * 0.84)]), color, g * 0.8)
	d.draw_polyline(PackedVector2Array([c + Vector2(-t * 0.16, -t * 0.38), c + Vector2(t * 0.14, -t * 0.12), c + Vector2(t * 0.42, -t * 0.42)]), color, g * 0.6)
	d.draw_line(c + Vector2(t * 0.02, -t * 0.46), c + Vector2(t, -t * 0.56), color, t * 0.12)


static func acostado(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_circle(c + Vector2(-t * 0.62, -t * 0.16), t * 0.18, color)
	d.draw_polyline(PackedVector2Array([c + Vector2(-t * 0.44, t * 0.06), c + Vector2(t * 0.22, t * 0.16), c + Vector2(t, t * 0.24)]), color, t * 0.25)
	d.draw_polyline(PackedVector2Array([c + Vector2(-t * 0.40, t * 0.06), c + Vector2(-t * 0.56, t * 0.30), c + Vector2(-t, t * 0.28)]), color, t * 0.14)
	d.draw_polyline(PackedVector2Array([c + Vector2(t * 0.24, t * 0.10), c + Vector2(t * 0.52, -t * 0.12), c + Vector2(t * 0.80, t * 0.16)]), color, t * 0.16)


static func binoculares(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for lado: float in [-1.0, 1.0]:
		var p := PackedVector2Array()
		for q: Vector2 in [Vector2(0.16, -0.52), Vector2(0.52, -0.52), Vector2(0.96, 0.22), Vector2(0.10, 0.22)]:
			p.append(c + Vector2(q.x * lado, q.y) * t)
		d.draw_colored_polygon(p, color)
		d.draw_rect(Rect2(c + Vector2(lado * t * 0.34 - t * 0.2, -t * 0.72), Vector2(t * 0.4, t * 0.15)), color)
		d.draw_circle(c + Vector2(lado * t * 0.53, t * 0.24), t * 0.44, color)
		d.draw_circle(c + Vector2(lado * t * 0.53, t * 0.24), t * 0.28, Color(0.10, 0.10, 0.09))
		d.draw_arc(c + Vector2(lado * t * 0.53, t * 0.24), t * 0.17, PI, PI * 1.6, 8, color, t * 0.07)
	d.draw_rect(Rect2(c - Vector2(t * 0.14, t * 0.3), Vector2(t * 0.28, t * 0.5)), color)


static func reticula(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_arc(c, t * 0.72, 0, TAU, 48, color, t * 0.07, true)
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		d.draw_line(c + eje * t * 0.10, c + eje * t, color, t * 0.055, true)
		var cruz := Vector2(-eje.y, eje.x) * t * 0.09
		for r: float in [0.28, 0.46]:
			d.draw_line(c + eje * t * r - cruz, c + eje * t * r + cruz, color, t * 0.05, true)


static func rayo(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(0.15, -0.95), Vector2(-0.55, 0.12), Vector2(-0.08, 0.12), Vector2(-0.2, 0.95), Vector2(0.55, -0.2), Vector2(0.06, -0.2)]:
		p.append(c + q * t)
	d.draw_colored_polygon(p, color)


static func casco(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var p := PackedVector2Array([c + Vector2(-t * 0.9, t * 0.25)])
	for i in 13:
		var a := PI + PI * i / 12.0
		p.append(c + Vector2(cos(a) * t * 0.82, t * 0.1 + sin(a) * t * 0.85))
	p.append(c + Vector2(t * 0.9, t * 0.25))
	d.draw_colored_polygon(p, color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.66, t * 0.32), Vector2(t * 0.34, t * 0.42)), color)
	d.draw_rect(Rect2(c + Vector2(t * 0.32, t * 0.32), Vector2(t * 0.34, t * 0.42)), color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.16, -t * 0.32), Vector2(t * 0.32, t * 0.26)), Color(0.09, 0.11, 0.13))


static func rifle(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_line(c + Vector2(-t * 0.1, -t * 0.08), c + Vector2(t, -t * 0.08), color, t * 0.13)
	d.draw_rect(Rect2(c + Vector2(-t * 0.42, -t * 0.18), Vector2(t * 0.9, t * 0.24)), color)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-t * 0.42, -t * 0.14), c + Vector2(-t, -t * 0.02), c + Vector2(-t, t * 0.38), c + Vector2(-t * 0.42, t * 0.10)]), color)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-t * 0.34, 0), c + Vector2(-t * 0.14, 0), c + Vector2(-t * 0.24, t * 0.42), c + Vector2(-t * 0.44, t * 0.38)]), color)
	d.draw_rect(Rect2(c + Vector2(t * 0.02, 0), Vector2(t * 0.2, t * 0.36)), color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.26, -t * 0.42), Vector2(t * 0.62, t * 0.15)), color)


static func chaleco(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.62, 0.85), Vector2(-0.70, -0.10), Vector2(-0.46, -0.85), Vector2(-0.22, -0.85), Vector2(0, -0.42), Vector2(0.22, -0.85), Vector2(0.46, -0.85), Vector2(0.70, -0.10), Vector2(0.62, 0.85)]:
		p.append(c + q * t)
	d.draw_colored_polygon(p, color)
	for x: float in [-0.44, -0.14, 0.16]:
		d.draw_rect(Rect2(c + Vector2(x, 0.18) * t, Vector2(0.24, 0.48) * t), Color(0.09, 0.11, 0.13), false, t * 0.08)


static func botella(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c + Vector2(-t * 0.62, -t * 0.92), Vector2(t * 0.34, t * 0.22)), color)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-t * 0.62, -t * 0.62), c + Vector2(-t * 0.28, -t * 0.62), c + Vector2(-t * 0.06, -t * 0.28), c + Vector2(-t * 0.06, t * 0.9), c + Vector2(-t * 0.84, t * 0.9), c + Vector2(-t * 0.84, -t * 0.28)]), color)
	gota(d, c + Vector2(t * 0.46, t * 0.34), t * 0.52, color)


static func maletin(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c + Vector2(-t * 0.88, -t * 0.42), Vector2(t * 1.76, t * 1.22)), color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.34, -t * 0.72), Vector2(t * 0.68, t * 0.34)), color, false, t * 0.15)
	d.draw_rect(Rect2(c + Vector2(-t * 0.10, -t * 0.16), Vector2(t * 0.20, t * 0.70)), Color(0.09, 0.11, 0.13))
	d.draw_rect(Rect2(c + Vector2(-t * 0.35, t * 0.09), Vector2(t * 0.70, t * 0.20)), Color(0.09, 0.11, 0.13))


static func herramientas(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_line(c + Vector2(-t * 0.68, t * 0.68), c + Vector2(t * 0.40, -t * 0.40), color, t * 0.24)
	d.draw_arc(c + Vector2(t * 0.52, -t * 0.52), t * 0.30, -0.15, PI * 1.5 + 0.15, 14, color, t * 0.22)
	d.draw_line(c + Vector2(t * 0.70, t * 0.70), c + Vector2(-t * 0.30, -t * 0.30), color, t * 0.20)
	d.draw_line(c + Vector2(-t * 0.80, -t * 0.40), c + Vector2(-t * 0.34, -t * 0.86), color, t * 0.36)


static func ojo(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var p := PackedVector2Array()
	for i in 13:
		p.append(c + Vector2(lerpf(-t, t, i / 12.0), -sin(PI * i / 12.0) * t * 0.62))
	for i in range(1, 12):
		p.append(c + Vector2(lerpf(t, -t, i / 12.0), sin(PI * i / 12.0) * t * 0.62))
	d.draw_colored_polygon(p, color)
	d.draw_circle(c, t * 0.42, Color(0.10, 0.11, 0.13))
	d.draw_circle(c, t * 0.27, color)
	d.draw_circle(c, t * 0.12, Color(0.10, 0.11, 0.13))


static func corredor(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_circle(c + Vector2(t * 0.36, -t * 0.76), t * 0.20, color)
	for tramo: Array in [[[Vector2(0.18, -0.48), Vector2(-0.10, 0.12)], 0.32], [[Vector2(-0.08, 0.10), Vector2(0.34, 0.34), Vector2(0.18, 0.88)], 0.20],
			[[Vector2(-0.12, 0.12), Vector2(-0.36, 0.52), Vector2(-0.90, 0.58)], 0.20], [[Vector2(0.16, -0.44), Vector2(-0.38, -0.42), Vector2(-0.56, -0.06)], 0.15],
			[[Vector2(0.20, -0.40), Vector2(0.46, -0.08), Vector2(0.82, -0.20)], 0.15]]:
		var p := PackedVector2Array()
		for q: Vector2 in tramo[0]:
			p.append(c + q * t)
		d.draw_polyline(p, color, (tramo[1] as float) * t)


static func parlante(d: CanvasItem, c: Vector2, t: float, color: Color, ondas: int) -> void:
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-t * 0.9, -t * 0.28), c + Vector2(-t * 0.5, -t * 0.28), c + Vector2(-t * 0.05, -t * 0.70), c + Vector2(-t * 0.05, t * 0.70), c + Vector2(-t * 0.5, t * 0.28), c + Vector2(-t * 0.9, t * 0.28)]), color)
	for i in 3:
		d.draw_arc(c + Vector2(-t * 0.05, 0), t * (0.36 + i * 0.27), -0.85, 0.85, 10, color if i < ondas else Color(color, 0.25), t * 0.13)


static func chevrones(d: CanvasItem, c: Vector2, t: float, color: Color, encendidos: int) -> void:
	for i in 3:
		var y := t * (0.62 - i * 0.55)
		d.draw_polyline(PackedVector2Array([c + Vector2(-t * 0.72, y), c + Vector2(0, y - t * 0.58), c + Vector2(t * 0.72, y)]), Color(color, 1.0 if i < encendidos else 0.35 + 0.2 * i), t * 0.22)


## Cuerpo visto de frente. Cada zona se pinta sola: solo cambia de color la que está mal.
## `zonas`: cabeza, torso, brazos, piernas y corazon.
static func silueta(d: CanvasItem, c: Vector2, alto: float, zonas: Dictionary) -> void:
	var u := alto / 100.0
	var borde := Color(0.86, 0.88, 0.88, 0.75)
	var formas: Array = [
		["cabeza", [Vector2(0, -50), Vector2(5, -48), Vector2(6.2, -42), Vector2(4.4, -36.5), Vector2(3, -34), Vector2(3, -31)]],
		["torax", [Vector2(3, -31), Vector2(12, -28), Vector2(12, -18), Vector2(10, -8), Vector2(0, -8)]],
		["estomago", [Vector2(10, -8), Vector2(9.4, 0), Vector2(10.6, 6), Vector2(0, 8), Vector2(0, -8)]],
		["brazo", [Vector2(12, -28), Vector2(16, -26), Vector2(18.4, -14), Vector2(21, 0), Vector2(23.5, 7), Vector2(21, 10), Vector2(18.6, 7), Vector2(16.6, 0), Vector2(13.6, -12), Vector2(12, -18)]],
		["pierna", [Vector2(10.6, 6), Vector2(10.4, 20), Vector2(8.6, 30), Vector2(8.4, 42), Vector2(10, 49), Vector2(4, 50), Vector2(3.8, 42), Vector2(3, 30), Vector2(0.6, 10), Vector2(0.6, 8)]],
	]
	for lado: float in [-1.0, 1.0]:
		for forma: Array in formas:
			var p := PackedVector2Array()
			for q: Vector2 in forma[1]:
				p.append(c + Vector2(q.x * lado, q.y) * u)
			if forma[0] == "cabeza":
				p.append(c + Vector2(0, -31) * u)
			elif forma[0] == "torax":
				p.append(c + Vector2(0, -31) * u)
			d.draw_colored_polygon(p, Color(zonas[StringName(forma[0] + (("_izq" if lado < 0 else "_der") if forma[0] in ["brazo", "pierna"] else ""))], 0.55))
			d.draw_polyline(p, borde, u * 0.7, true)
	# Costillas, columna, pelvis y huesos largos, como en una radiografía
	var hueso := Color(0.92, 0.93, 0.90, 0.62)
	d.draw_line(c + Vector2(0, -32) * u, c + Vector2(0, 2) * u, hueso, u * 1.3)
	for k in 5:
		for lado: float in [-1.0, 1.0]:
			d.draw_polyline(PackedVector2Array([c + Vector2(0, -26 + k * 3.6) * u, c + Vector2(lado * 5.4, -27 + k * 3.6) * u, c + Vector2(lado * 7.6, -23.6 + k * 3.6) * u]), hueso, u * 0.7)
	for lado: float in [-1.0, 1.0]:
		d.draw_line(c + Vector2(lado * 1.5, 3) * u, c + Vector2(lado * 7.2, 0) * u, hueso, u * 2.0)
		d.draw_line(c + Vector2(lado * 14, -25) * u, c + Vector2(lado * 16.4, -11) * u, hueso, u * 1.0)
		d.draw_line(c + Vector2(lado * 16.6, -9) * u, c + Vector2(lado * 20, 3) * u, hueso, u * 1.0)
		d.draw_line(c + Vector2(lado * 6.4, 7) * u, c + Vector2(lado * 6.0, 26) * u, hueso, u * 1.2)
		d.draw_circle(c + Vector2(lado * 6.0, 28.5) * u, u * 1.6, hueso)
		d.draw_line(c + Vector2(lado * 6.0, 31) * u, c + Vector2(lado * 6.2, 46) * u, hueso, u * 1.1)
	d.draw_circle(c + Vector2(1.6, -20) * u, u * 2.5, zonas["corazon"])


static func persona_corazon(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_circle(c + Vector2(-t * 0.40, -t * 0.28), t * 0.46, color)
	d.draw_circle(c + Vector2(t * 0.40, -t * 0.28), t * 0.46, color)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-t * 0.80, -t * 0.06), c + Vector2(t * 0.80, -t * 0.06), c + Vector2(0, t * 0.86)]), color)


static func termometro(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_line(c + Vector2(0, -t * 0.80), c + Vector2(0, t * 0.40), color, t * 0.34)
	d.draw_circle(c + Vector2(0, -t * 0.80), t * 0.17, color)
	d.draw_circle(c + Vector2(0, t * 0.58), t * 0.36, color)
	d.draw_line(c + Vector2(0, -t * 0.55), c + Vector2(0, t * 0.5), Color(0.09, 0.11, 0.13), t * 0.10)


static func atras(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_polyline(PackedVector2Array([c + Vector2(t * 0.4, -t * 0.8), c + Vector2(-t * 0.4, 0), c + Vector2(t * 0.4, t * 0.8)]), color, t * 0.36)


static func tablero(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c + Vector2(-t * 0.62, -t * 0.75), Vector2(t * 1.24, t * 1.65)), color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.28, -t * 0.98), Vector2(t * 0.56, t * 0.36)), color)
	for i in 4:
		d.draw_line(c + Vector2(-t * 0.38, -t * 0.28 + i * t * 0.28), c + Vector2(t * (0.38 if i < 3 else 0.05), -t * 0.28 + i * t * 0.28), Color(0.09, 0.11, 0.13), t * 0.09)


static func radio(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c + Vector2(-t * 0.45, -t * 0.35), Vector2(t * 0.9, t * 1.3)), color)
	d.draw_line(c + Vector2(-t * 0.28, -t * 0.35), c + Vector2(-t * 0.28, -t), color, t * 0.16)
	d.draw_rect(Rect2(c + Vector2(-t * 0.27, -t * 0.18), Vector2(t * 0.54, t * 0.34)), Color(0.09, 0.11, 0.13))
	for y in 3:
		for x in 3:
			d.draw_circle(c + Vector2((x - 1) * t * 0.22, t * 0.36 + y * t * 0.2), t * 0.065, Color(0.09, 0.11, 0.13))


static func cumbres(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-t, t * 0.7), c + Vector2(-t * 0.25, -t * 0.55), c + Vector2(t * 0.45, t * 0.7)]), color)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(t * 0.1, t * 0.7), c + Vector2(t * 0.55, -t * 0.05), c + Vector2(t, t * 0.7)]), color)
	d.draw_circle(c + Vector2(t * 0.55, -t * 0.55), t * 0.24, color)
	d.draw_circle(c + Vector2(t * 0.25, -t * 0.48), t * 0.17, color)


static func candado(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_arc(c + Vector2(0, -t * 0.25), t * 0.42, PI, TAU, 16, color, t * 0.18)
	d.draw_rect(Rect2(c + Vector2(-t * 0.65, -t * 0.22), Vector2(t * 1.3, t * 1.05)), color)
	d.draw_circle(c + Vector2(0, t * 0.22), t * 0.17, Color(0.07, 0.08, 0.10))
	d.draw_line(c + Vector2(0, t * 0.22), c + Vector2(0, t * 0.55), Color(0.07, 0.08, 0.10), t * 0.13)


static func estrella(d: CanvasItem, c: Vector2, t: float, color: Color, llena := true) -> void:
	var p := PackedVector2Array()
	for i in 11:
		var r := t if i % 2 == 0 else t * 0.44
		p.append(c + Vector2(sin(PI * i / 5.0), -cos(PI * i / 5.0)) * r)
	if llena:
		p.remove_at(10)
		d.draw_colored_polygon(p, color)
	else:
		d.draw_polyline(p, color, t * 0.13, true)


## Un fajo, para el presupuesto.
static func billete(d: CanvasItem, c: Vector2, t: float) -> void:
	d.draw_set_transform(c, -0.32)
	for i in 3:
		d.draw_rect(Rect2(Vector2(-t, -t * 0.42 + (2 - i) * t * 0.17), Vector2(t * 2, t * 0.86)), Color("8d927c").darkened(0.10 * (2 - i)))
	d.draw_rect(Rect2(Vector2(-t, -t * 0.42), Vector2(t * 2, t * 0.86)), Color("e6e4d6"), false, t * 0.08)
	d.draw_circle(Vector2.ZERO, t * 0.26, Color("4d5743"))
	d.draw_rect(Rect2(Vector2(-t * 0.80, -t * 0.42), Vector2(t * 0.24, t * 0.86)), Color("c9b98a"))
	d.draw_set_transform(Vector2.ZERO)


static func cargador(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-t * 0.18, -t), c + Vector2(t * 0.55, -t * 0.9), c + Vector2(t * 0.30, t), c + Vector2(-t * 0.55, t * 0.82)]), color)
	for x: float in [-0.12, 0.12]:
		d.draw_line(c + Vector2(t * (x + 0.10), -t * 0.6), c + Vector2(t * (x - 0.10), t * 0.65), Color(0.09, 0.11, 0.13), t * 0.08)


static func balas(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for i in 3:
		var x := c.x + (i - 1) * t * 0.62
		d.draw_rect(Rect2(x - t * 0.2, c.y - t * 0.25, t * 0.4, t * 1.1), color)
		d.draw_colored_polygon(PackedVector2Array([Vector2(x - t * 0.2, c.y - t * 0.34), Vector2(x - t * 0.10, c.y - t * 0.80), Vector2(x, c.y - t), Vector2(x + t * 0.10, c.y - t * 0.80), Vector2(x + t * 0.2, c.y - t * 0.34)]), color)


static func cuadros(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for p: Vector2 in [Vector2(-0.8, -0.8), Vector2(0.1, -0.8), Vector2(-0.8, 0.1), Vector2(0.1, 0.1)]:
		d.draw_rect(Rect2(c + p * t, Vector2.ONE * t * 0.7), color)


static func casa(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-t, 0), c + Vector2(0, -t * 0.9), c + Vector2(t, 0)]), color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.68, -t * 0.05), Vector2(t * 1.36, t * 0.88)), color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.2, t * 0.28), Vector2(t * 0.4, t * 0.55)), Color(0.09, 0.11, 0.13))


static func camisa(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.35, -0.9), Vector2(0.35, -0.9), Vector2(0.72, -0.68), Vector2(1.0, 0.45), Vector2(0.72, 0.55), Vector2(0.52, -0.05), Vector2(0.52, 0.95), Vector2(-0.52, 0.95), Vector2(-0.52, -0.05), Vector2(-0.72, 0.55), Vector2(-1.0, 0.45), Vector2(-0.72, -0.68)]:
		p.append(c + q * t)
	d.draw_colored_polygon(p, color)
	d.draw_line(c + Vector2(0, -t * 0.7), c + Vector2(0, t * 0.92), Color(0.09, 0.11, 0.13), t * 0.07)
	for x: float in [-0.28, 0.28]:
		d.draw_rect(Rect2(c + Vector2((x - 0.15) * t, -t * 0.32), Vector2(t * 0.3, t * 0.3)), Color(0.09, 0.11, 0.13), false, t * 0.06)


static func pantalon(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.5, -0.95), Vector2(0.5, -0.95), Vector2(0.66, 0.95), Vector2(0.16, 0.95), Vector2(0.0, -0.2), Vector2(-0.16, 0.95), Vector2(-0.66, 0.95)]:
		p.append(c + q * t)
	d.draw_colored_polygon(p, color)
	d.draw_line(c + Vector2(-t * 0.5, -t * 0.72), c + Vector2(t * 0.5, -t * 0.72), Color(0.09, 0.11, 0.13), t * 0.07)


static func bota(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.55, -0.95), Vector2(0.15, -0.95), Vector2(0.18, 0.0), Vector2(0.85, 0.3), Vector2(0.95, 0.68), Vector2(-0.6, 0.68)]:
		p.append(c + q * t)
	d.draw_colored_polygon(p, color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.62, t * 0.74), Vector2(t * 1.6, t * 0.18)), color)
	for i in 3:
		d.draw_line(c + Vector2(-t * 0.1, -t * 0.62 + i * t * 0.26), c + Vector2(t * 0.2, -t * 0.52 + i * t * 0.26), Color(0.09, 0.11, 0.13), t * 0.08)


static func guante(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c + Vector2(-t * 0.45, -t * 0.05), Vector2(t * 0.85, t * 0.95)), color)
	for i in 4:
		d.draw_line(c + Vector2(-t * 0.35 + i * t * 0.215, 0), c + Vector2(-t * 0.40 + i * t * 0.25, -t * [0.70, 0.92, 0.88, 0.62][i]), color, t * 0.18)
	d.draw_line(c + Vector2(-t * 0.35, t * 0.55), c + Vector2(-t * 0.85, t * 0.02), color, t * 0.22)


static func navaja(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.95, -0.95), Vector2(-0.55, -0.78), Vector2(0.28, 0.08), Vector2(0.08, 0.28), Vector2(-0.70, -0.45)]:
		p.append(c + q * t)
	d.draw_colored_polygon(p, color)
	d.draw_line(c + Vector2(-t * 0.02, t * 0.42), c + Vector2(t * 0.42, -t * 0.02), color, t * 0.13)
	d.draw_line(c + Vector2(t * 0.28, t * 0.28), c + Vector2(t * 0.86, t * 0.86), color, t * 0.28)


static func caja(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c + Vector2(-t * 0.9, -t * 0.65), Vector2(t * 1.8, t * 0.45)), color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.8, -t * 0.10), Vector2(t * 1.6, t * 0.90)), color)
	d.draw_line(c + Vector2(-t * 0.3, t * 0.18), c + Vector2(t * 0.3, t * 0.18), Color(0.09, 0.11, 0.13), t * 0.12)


static func persona(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_circle(c + Vector2(0, -t * 0.45), t * 0.42, color)
	var p := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		p.append(c + Vector2(cos(a) * t * 0.85, t * 0.9 + sin(a) * t * 0.85))
	d.draw_colored_polygon(p, color)


static func personas(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	persona(d, c + Vector2(-t * 0.45, -t * 0.08), t * 0.66, Color(color, 0.65))
	persona(d, c + Vector2(t * 0.32, t * 0.06), t * 0.82, color)


static func blanco(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_arc(c, t * 0.85, 0, TAU, 32, color, t * 0.14, true)
	d.draw_arc(c, t * 0.48, 0, TAU, 24, color, t * 0.14, true)
	d.draw_circle(c, t * 0.18, color)


## Alguien en pleno salto.
static func saltar(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_circle(c + Vector2(t * 0.10, -t * 0.78), t * 0.19, color)
	for tramo: Array in [[[Vector2(0.04, -0.50), Vector2(-0.06, 0.08)], 0.32], [[Vector2(-0.02, 0.06), Vector2(0.40, 0.14), Vector2(0.24, 0.62)], 0.20],
			[[Vector2(-0.08, 0.08), Vector2(-0.30, 0.46), Vector2(-0.72, 0.40)], 0.20], [[Vector2(0.06, -0.46), Vector2(0.44, -0.62), Vector2(0.62, -0.96)], 0.15], [[Vector2(-0.02, -0.46), Vector2(-0.40, -0.34), Vector2(-0.66, -0.60)], 0.15]]:
		var p := PackedVector2Array()
		for q: Vector2 in tramo[0]:
			p.append(c + q * t)
		d.draw_polyline(p, color, (tramo[1] as float) * t)
	d.draw_line(c + Vector2(-t * 0.5, t * 0.92), c + Vector2(t * 0.45, t * 0.92), Color(color, color.a * 0.6), t * 0.09)


## Una bala inclinada, para los botones de disparo.
static func bala(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var giro := Transform2D(PI * 0.25, c)
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.17, 0.86), Vector2(-0.17, -0.12), Vector2(-0.12, -0.26), Vector2(-0.105, -0.50), Vector2(-0.045, -0.80), Vector2(0, -0.95), Vector2(0.045, -0.80), Vector2(0.105, -0.50), Vector2(0.12, -0.26), Vector2(0.17, -0.12), Vector2(0.17, 0.86)]:
		p.append(giro * (q * t))
	d.draw_colored_polygon(p, color)
	for y: float in [0.70, -0.30]:
		d.draw_line(giro * (Vector2(-0.2, y) * t), giro * (Vector2(0.2, y) * t), Color(0.06, 0.06, 0.06, color.a * 0.8), t * 0.05)


## Cargador con una flecha que da la vuelta.
static func recargar(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.24, -0.46) * t, c + Vector2(0.22, -0.46) * t, c + Vector2(0.30, 0.46) * t, c + Vector2(-0.16, 0.50) * t]), color)
	for k in 3:
		d.draw_line(c + Vector2(-0.14 + k * 0.03, -0.20 + k * 0.22) * t, c + Vector2(0.18 + k * 0.03, -0.22 + k * 0.22) * t, Color(0.06, 0.06, 0.06, color.a * 0.7), t * 0.07)
	d.draw_arc(c, t * 0.84, -PI * 0.30, PI * 0.42, 24, color, t * 0.10, true)
	d.draw_arc(c, t * 0.84, PI * 0.70, PI * 1.42, 24, color, t * 0.10, true)
	for a: float in [PI * 0.42, PI * 1.42]:
		var p := c + Vector2.from_angle(a) * t * 0.84
		var va := Vector2.from_angle(a + PI * 0.5)
		var lado := Vector2.from_angle(a)
		d.draw_colored_polygon(PackedVector2Array([p + va * t * 0.26, p + lado * t * 0.20, p - lado * t * 0.20]), color)


static func granada(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_circle(c + Vector2(0, t * 0.20), t * 0.56, color)
	for k in 3:
		d.draw_line(c + Vector2(-t * 0.5, t * (-0.02 + k * 0.22)), c + Vector2(t * 0.5, t * (-0.02 + k * 0.22)), Color(0.06, 0.06, 0.06, 0.5), t * 0.05)
	d.draw_rect(Rect2(c + Vector2(-t * 0.17, -t * 0.62), Vector2(t * 0.34, t * 0.28)), color)
	d.draw_polyline(PackedVector2Array([c + Vector2(-t * 0.05, -t * 0.62), c + Vector2(t * 0.34, -t * 0.66), c + Vector2(t * 0.62, -t * 0.12)]), color, t * 0.12)
	d.draw_arc(c + Vector2(-t * 0.36, -t * 0.58), t * 0.17, 0, TAU, 16, color, t * 0.08, true)


static func engranaje(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for k in 8:
		var a := TAU * k / 8.0
		var va := Vector2.from_angle(a)
		d.draw_line(c + va * t * 0.60, c + va * t * 0.98, color, t * 0.30)
	d.draw_arc(c, t * 0.56, 0, TAU, 32, color, t * 0.34, true)


## Una cruz de botiquín.
static func cruz(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c - Vector2(t * 0.24, t * 0.72), Vector2(t * 0.48, t * 1.44)), color)
	d.draw_rect(Rect2(c - Vector2(t * 0.72, t * 0.24), Vector2(t * 1.44, t * 0.48)), color)


static func escudo(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.70, -0.70) * t, c + Vector2(0, -0.92) * t, c + Vector2(0.70, -0.70) * t, c + Vector2(0.62, 0.20) * t, c + Vector2(0, 0.92) * t, c + Vector2(-0.62, 0.20) * t]), color)


## Dos flechas que se cruzan.
static func cambio(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for lado: float in [-1.0, 1.0]:
		var y := c.y + lado * t * 0.36
		d.draw_line(Vector2(c.x - t * 0.8, y), Vector2(c.x + t * 0.8, y), color, t * 0.20)
		var p := Vector2(c.x + lado * t, y)
		d.draw_colored_polygon(PackedVector2Array([p, p + Vector2(-lado * t * 0.5, -t * 0.34), p + Vector2(-lado * t * 0.5, t * 0.34)]), color)


static func corazon(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_circle(c + Vector2(-t * 0.36, -t * 0.22), t * 0.42, color)
	d.draw_circle(c + Vector2(t * 0.36, -t * 0.22), t * 0.42, color)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.74, -0.04) * t, c + Vector2(0, -0.30) * t, c + Vector2(0.74, -0.04) * t, c + Vector2(0, 0.80) * t]), color)


static func nada(_d: CanvasItem, _c: Vector2, _t: float, _color: Color) -> void:
	pass


## Aire que entra: tres ráfagas.
static func aire(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for k in 3:
		var y := c.y + (k - 1) * t * 0.48
		var largo := t * ([0.55, 0.85, 0.40][k] as float)
		d.draw_line(Vector2(c.x - t * 0.85, y), Vector2(c.x + largo - t * 0.2, y), color, t * 0.13)
		d.draw_arc(Vector2(c.x + largo - t * 0.2, y - t * 0.2), t * 0.2, -PI * 0.8, PI * 0.5, 14, color, t * 0.13, true)


static func llave(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_arc(c + Vector2(-t * 0.45, 0), t * 0.36, 0, TAU, 24, color, t * 0.18, true)
	d.draw_line(c + Vector2(-t * 0.1, 0), c + Vector2(t * 0.95, 0), color, t * 0.18)
	for x: float in [0.60, 0.86]:
		d.draw_line(c + Vector2(t * x, 0), c + Vector2(t * x, t * 0.36), color, t * 0.16)


static func auricular(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_arc(c + Vector2(0, t * 0.05), t * 0.72, PI, TAU, 24, color, t * 0.15, true)
	for lado: float in [-1.0, 1.0]:
		d.draw_rect(Rect2(c + Vector2(lado * t * 0.70 - t * 0.19, 0), Vector2(t * 0.38, t * 0.66)), color)
	d.draw_polyline(PackedVector2Array([c + Vector2(-t * 0.70, t * 0.6), c + Vector2(-t * 0.52, t * 0.88), c + Vector2(-t * 0.08, t * 0.88)]), color, t * 0.11)


## Pañuelo que tapa de la nariz para abajo.
static func mascara(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_arc(c + Vector2(0, -t * 0.20), t * 0.62, PI, TAU, 24, color, t * 0.12, true)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.68, -0.12) * t, c + Vector2(0, -0.28) * t, c + Vector2(0.68, -0.12) * t, c + Vector2(0.58, 0.46) * t, c + Vector2(0, 0.95) * t, c + Vector2(-0.58, 0.46) * t]), color)
	for y: float in [0.16, 0.44]:
		d.draw_line(c + Vector2(-t * 0.42, t * (y - 0.06)), c + Vector2(t * 0.42, t * (y + 0.06)), Color(0.09, 0.11, 0.13), t * 0.07)


static func pistola(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c + Vector2(-t * 0.78, -t * 0.50), Vector2(t * 1.62, t * 0.36)), color)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.62, -0.14) * t, c + Vector2(-0.14, -0.14) * t, c + Vector2(-0.34, 0.80) * t, c + Vector2(-0.86, 0.80) * t]), color)
	d.draw_arc(c + Vector2(t * 0.06, -t * 0.02), t * 0.26, 0, PI, 14, color, t * 0.10, true)


static func hoja(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for a: Array in [[-0.75, 0.80], [0.0, 1.0], [0.75, 0.80]]:
		var va := Vector2(sin(a[0]), -cos(a[0])) * t * (a[1] as float) * 1.5
		var ancho := Vector2(-va.y, va.x) * 0.17
		var pie := c + Vector2(0, t * 0.75)
		d.draw_colored_polygon(PackedVector2Array([pie, pie + va * 0.5 + ancho, pie + va, pie + va * 0.5 - ancho]), color)


static func sol(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_circle(c, t * 0.42, color)
	for k in 8:
		var va := Vector2.from_angle(TAU * k / 8.0)
		d.draw_line(c + va * t * 0.60, c + va * t * 0.95, color, t * 0.16)


static func visto(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_polyline(PackedVector2Array([c + Vector2(-0.62, 0.02) * t, c + Vector2(-0.16, 0.48) * t, c + Vector2(0.68, -0.50) * t]), color, t * 0.24, true)


static func equis(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for lado: float in [-1.0, 1.0]:
		d.draw_line(c + Vector2(-t * 0.6 * lado, -t * 0.6), c + Vector2(t * 0.6 * lado, t * 0.6), color, t * 0.2, true)
