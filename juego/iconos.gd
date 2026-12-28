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
