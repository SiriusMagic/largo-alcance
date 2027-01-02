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


## Un vehículo en el mapa: dos ruedas, o cuatro con su cabina.
static func ruedas(d: CanvasItem, c: Vector2, t: float, color: Color, moto: bool) -> void:
	d.draw_circle(c, t * 1.3, Color(0.03, 0.06, 0.05, 0.85))
	if not moto:
		d.draw_rect(Rect2(c + Vector2(-t * 0.95, -t * 0.25), Vector2(t * 1.9, t * 0.5)), color)
		d.draw_rect(Rect2(c + Vector2(-t * 0.45, -t * 0.65), Vector2(t * 0.85, t * 0.5)), color)
	else:
		d.draw_polyline(PackedVector2Array([c + Vector2(-t * 0.6, t * 0.35), c + Vector2(-t * 0.1, -t * 0.15), c + Vector2(t * 0.35, -t * 0.2), c + Vector2(t * 0.6, t * 0.35)]), color, t * 0.24, true)
		d.draw_line(c + Vector2(t * 0.35, -t * 0.2), c + Vector2(t * 0.15, -t * 0.6), color, t * 0.2, true)
	for x: float in [-0.6, 0.6]:
		d.draw_arc(c + Vector2(x * t, t * 0.38), t * 0.27, 0, TAU, 14, color, t * 0.2, true)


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


## Dos olas; con la flecha hacia arriba si estás debajo.
static func olas(d: CanvasItem, c: Vector2, t: float, color: Color, sube := false) -> void:
	for fila in 2:
		var p := PackedVector2Array()
		for k in 13:
			var x := lerpf(-t, t, k / 12.0)
			p.append(c + Vector2(x, (fila * 0.55 + 0.15) * t + sin(k / 12.0 * TAU * 1.5) * t * 0.16))
		d.draw_polyline(p, color, maxf(2.0, t * 0.14), true)
	var va := -1.0 if sube else 1.0
	var punta := c + Vector2(0, -0.55 * t + va * 0.34 * t)
	d.draw_line(punta - Vector2(0, va * 0.8 * t), punta, color, maxf(2.0, t * 0.16), true)
	d.draw_polyline(PackedVector2Array([punta + Vector2(-0.30 * t, -va * 0.30 * t), punta, punta + Vector2(0.30 * t, -va * 0.30 * t)]), color, maxf(2.0, t * 0.16), true)


## El avión visto desde arriba: ala larga, cuerpo fino y cola en V.
static func dron(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_line(c + Vector2(0, -t * 0.80), c + Vector2(0, t * 0.75), color, t * 0.22, true)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-t * 1.15, t * 0.02), c + Vector2(0, -t * 0.26), c + Vector2(t * 1.15, t * 0.02), c + Vector2(0, t * 0.10)]), color)
	for s: float in [-1.0, 1.0]:
		d.draw_line(c + Vector2(0, t * 0.52), c + Vector2(s * t * 0.44, t * 0.86), color, t * 0.14, true)
	d.draw_circle(c + Vector2(0, -t * 0.80), t * 0.17, color, true, -1.0, true)


## El pequeño, visto desde arriba: cuerpo y cuatro hélices.
static func cuadro(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for k in 4:
		var p := c + Vector2(-1 if k % 2 == 0 else 1, -1 if k < 2 else 1) * t * 0.62
		d.draw_line(c, p, color, t * 0.17, true)
		d.draw_arc(p, t * 0.36, 0, TAU, 20, color, t * 0.11, true)
	d.draw_rect(Rect2(c - Vector2(0.24, 0.38) * t, Vector2(0.48, 0.76) * t), color)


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


## Una bengala con su paracaídas.
static func bengala(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var cielo := PackedVector2Array()
	for k in 13:
		var a := PI + PI * k / 12.0
		cielo.append(c + Vector2(cos(a) * t * 0.62, -t * 0.28 + sin(a) * t * 0.52))
	d.draw_colored_polygon(cielo, color)
	for x: float in [-0.58, 0.0, 0.58]:
		d.draw_line(c + Vector2(x, -0.28) * t, c + Vector2(0, 0.34) * t, color, t * 0.06, true)
	d.draw_circle(c + Vector2(0, 0.48) * t, t * 0.17, color)
	for k in 7:
		var va := Vector2.from_angle(TAU * k / 7.0 + 0.25)
		d.draw_line(c + Vector2(0, 0.48) * t + va * t * 0.26, c + Vector2(0, 0.48) * t + va * t * 0.42, color, t * 0.07, true)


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


static func lupa(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_arc(c + Vector2(-0.18, -0.18) * t, t * 0.58, 0, TAU, 28, color, t * 0.20, true)
	d.draw_line(c + Vector2(0.27, 0.27) * t, c + Vector2(0.86, 0.86) * t, color, t * 0.26, true)


## Una caja que se acuesta.
static func girar(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c + Vector2(-0.80, 0.10) * t, Vector2(1.6, 0.66) * t), color)
	d.draw_rect(Rect2(c + Vector2(-0.74, -0.86) * t, Vector2(0.62, 0.86) * t), Color(color, 0.55), false, t * 0.10)
	d.draw_arc(c + Vector2(0.05, 0.0) * t, t * 0.68, -PI * 0.42, -PI * 0.06, 12, color, t * 0.13, true)
	_flecha(d, c + Vector2(0.72, -0.08) * t, Vector2(0.12, 1.0).normalized(), t * 0.20, color)


static func soltar(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_line(c + Vector2(0, -0.86) * t, c + Vector2(0, 0.10) * t, color, t * 0.22, true)
	_flecha(d, c + Vector2(0, 0.22) * t, Vector2.DOWN, t * 0.36, color)
	d.draw_line(c + Vector2(-0.70, 0.84) * t, c + Vector2(0.70, 0.84) * t, color, t * 0.16, true)


## Una cajita con su rayo y el punto donde cae.
static func laser(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c + Vector2(-t, -t * 0.32), Vector2(t * 0.80, t * 0.64)), color)
	d.draw_line(c + Vector2(-t * 0.14, 0), c + Vector2(t * 0.52, 0), color, t * 0.13, true)
	d.draw_circle(c + Vector2(t * 0.74, 0), t * 0.20, color, true, -1.0, true)
	for a: float in [-0.9, 0.9]:
		d.draw_line(c + Vector2(t * 0.74, 0) + Vector2.from_angle(a) * t * 0.32, c + Vector2(t * 0.74, 0) + Vector2.from_angle(a) * t * 0.50, color, t * 0.11, true)


# --- Señas de mano ---------------------------------------------------------------

const _TINTA := Color(0.07, 0.08, 0.09)

## Trazo grueso de puntas redondas: un dedo, un antebrazo.
static func _trazo(d: CanvasItem, puntos: Array, grueso: float, color: Color) -> void:
	for i in puntos.size():
		d.draw_circle(puntos[i], grueso * 0.5, color, true, -1.0, true)
		if i > 0:
			d.draw_line(puntos[i - 1], puntos[i], color, grueso, true)


static func _flecha(d: CanvasItem, punta: Vector2, hacia: Vector2, t: float, color: Color) -> void:
	var lado := hacia.orthogonal()
	d.draw_colored_polygon(PackedVector2Array([punta + hacia * t, punta - hacia * t * 0.55 + lado * t * 0.85, punta - hacia * t * 0.55 - lado * t * 0.85]), color)


## Mano abierta vista por la palma. `giro` la inclina.
static func _palma(d: CanvasItem, c: Vector2, t: float, color: Color, giro := 0.0) -> void:
	var en := func(x: float, y: float) -> Vector2: return c + Vector2(x, y).rotated(giro) * t
	var palma := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.44, -0.02), Vector2(0.44, -0.04), Vector2(0.45, 0.42), Vector2(0.30, 0.74), Vector2(0.26, 1.0), Vector2(-0.24, 1.0), Vector2(-0.28, 0.72), Vector2(-0.45, 0.36)]:
		palma.append(en.call(q.x, q.y))
	d.draw_colored_polygon(palma, color)
	var dedos: Array = [[-0.34, 0.02, -0.46, -0.58], [-0.115, -0.02, -0.15, -0.88], [0.115, -0.02, 0.14, -0.90], [0.34, 0.02, 0.42, -0.66]]
	for q: Array in dedos:
		_trazo(d, [en.call(q[0], q[1]), en.call(q[2], q[3])], t * 0.195, color)
	_trazo(d, [en.call(-0.30, 0.52), en.call(-0.66, 0.24), en.call(-0.86, -0.08)], t * 0.21, color)


## Palma arriba: alto.
static func sena_alto(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_palma(d, c, t, color)


## La mano en alto, con la vuelta que llama a juntarse.
static func sena_agrupar(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_palma(d, c + Vector2(0, t * 0.18), t * 0.66, color)
	d.draw_arc(c, t * 1.02, -PI * 1.12, PI * 0.16, 40, color, t * 0.13, true)
	var a := PI * 0.16
	_flecha(d, c + Vector2.from_angle(a) * t * 1.02, Vector2.from_angle(a + PI * 0.5), t * 0.24, color)


## Puño cerrado, de frente.
static func sena_emboscada(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.66, -0.35) * t, c + Vector2(0.62, -0.35) * t, c + Vector2(0.66, 0.30) * t, c + Vector2(0.34, 0.62) * t, c + Vector2(0.32, 1.0) * t, c + Vector2(-0.32, 1.0) * t, c + Vector2(-0.36, 0.62) * t, c + Vector2(-0.68, 0.28) * t]), color)
	for i in 4:
		var x := -0.49 + i * 0.325
		_trazo(d, [c + Vector2(x, -0.46) * t, c + Vector2(x, 0.02) * t], t * 0.33, color)
		if i > 0:
			d.draw_line(c + Vector2(x - 0.1625, -0.66) * t, c + Vector2(x - 0.1625, 0.16) * t, _TINTA, t * 0.055, true)
	_trazo(d, [c + Vector2(-0.62, 0.16) * t, c + Vector2(-0.30, 0.34) * t, c + Vector2(0.22, 0.30) * t], t * 0.36, _TINTA)
	_trazo(d, [c + Vector2(-0.66, 0.10) * t, c + Vector2(-0.30, 0.34) * t, c + Vector2(0.22, 0.30) * t], t * 0.25, color)


## Una retícula sobre el puño: cada uno a su rifle.
static func sena_francotirar(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_arc(c, t * 0.72, 0, TAU, 40, color, t * 0.14, true)
	for k in 4:
		var va := Vector2.from_angle(PI * 0.5 * k)
		d.draw_line(c + va * t * 0.30, c + va * t * 1.05, color, t * 0.13, true)
	d.draw_circle(c, t * 0.11, color)


## La mano plana que baja.
static func sena_cubrirse(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_trazo(d, [c + Vector2(1.0, -0.88) * t, c + Vector2(0.42, -0.52) * t], t * 0.36, color)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(0.50, -0.72) * t, c + Vector2(0.10, -0.66) * t, c + Vector2(-0.30, -0.54) * t, c + Vector2(-0.30, -0.26) * t, c + Vector2(0.26, -0.24) * t, c + Vector2(0.58, -0.38) * t]), color)
	_trazo(d, [c + Vector2(-0.25, -0.41) * t, c + Vector2(-0.95, -0.28) * t], t * 0.22, color)
	_trazo(d, [c + Vector2(0.16, -0.30) * t, c + Vector2(-0.18, -0.06) * t], t * 0.19, color)
	for i in 2:
		var y := 0.28 + i * 0.40
		d.draw_polyline(PackedVector2Array([c + Vector2(-0.52, y) * t, c + Vector2(-0.06, y + 0.30) * t, c + Vector2(0.40, y) * t]), color, t * 0.15, true)


## La mano barre hacia atrás.
static func sena_retirada(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_palma(d, c + Vector2(-0.34, -0.10) * t, t * 0.72, color, PI * 0.90)
	d.draw_arc(c + Vector2(0.44, -0.24) * t, t * 0.42, PI * 1.05, TAU, 24, color, t * 0.15, true)
	d.draw_line(c + Vector2(0.86, -0.26) * t, c + Vector2(0.86, 0.50) * t, color, t * 0.15, true)
	_flecha(d, c + Vector2(0.86, 0.62) * t, Vector2.DOWN, t * 0.30, color)


## La mano que dibuja la curva por el costado.
static func sena_flanquear(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_palma(d, c + Vector2(0.38, 0.14) * t, t * 0.72, color, 0.34)
	var p := PackedVector2Array()
	for i in 21:
		var a := lerpf(PI * 0.62, PI * 1.36, i / 20.0)
		p.append(c + Vector2(0.10, 0.04) * t + Vector2(cos(a) * 1.02, sin(a) * 0.98) * t)
	d.draw_polyline(p, color, t * 0.15, true)
	_flecha(d, p[20], (p[20] - p[18]).normalized(), t * 0.29, color)


## El índice sobre los labios.
static func sena_sigilo(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	# La cara: solo el contorno, la nariz y los labios
	d.draw_arc(c + Vector2(0, -0.10) * t, t * 0.92, PI * 0.80, PI * 2.20, 40, color, t * 0.12, true)
	for lado: float in [-1.0, 1.0]:
		_trazo(d, [c + Vector2(lado * 0.52, -0.42) * t, c + Vector2(lado * 0.28, -0.40) * t], t * 0.12, color)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.46, 0.16) * t, c + Vector2(-0.14, 0.02) * t, c + Vector2(0.14, 0.02) * t, c + Vector2(0.46, 0.16) * t, c + Vector2(0.14, 0.32) * t, c + Vector2(-0.14, 0.32) * t]), color)
	_trazo(d, [c + Vector2(0, -0.24) * t, c + Vector2(0, 0.6) * t], t * 0.40, _TINTA)
	_trazo(d, [c + Vector2(0, -0.24) * t, c + Vector2(0, 0.6) * t], t * 0.23, color)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.16, 0.52) * t, c + Vector2(0.42, 0.50) * t, c + Vector2(0.46, 0.86) * t, c + Vector2(0.26, 1.06) * t, c + Vector2(-0.22, 1.06) * t]), color)


## La mano que manda ir adelante.
static func sena_avanzar(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_palma(d, c + Vector2(-0.30, 0.16) * t, t * 0.76, color, 0.30)
	for i in 2:
		var q := c + Vector2(0.46 + i * 0.26, -0.06 - i * 0.26) * t
		d.draw_polyline(PackedVector2Array([q + Vector2(-0.30, -0.34) * t, q + Vector2(0.20, -0.20) * t, q + Vector2(0.34, 0.30) * t]), color, t * 0.15, true)


## Guante táctico: nudillos duros y correa.
static func guante_tactico(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_palma(d, c, t, color)
	for i in 4:
		d.draw_line(c + Vector2(-0.34 + i * 0.225 - 0.075, 0.08) * t, c + Vector2(-0.34 + i * 0.225 + 0.075, 0.08) * t, _TINTA, t * 0.13, true)
	d.draw_line(c + Vector2(-0.24, 0.34) * t, c + Vector2(0.24, 0.34) * t, _TINTA, t * 0.08, true)
	d.draw_line(c + Vector2(-0.40, 0.72) * t, c + Vector2(0.40, 0.72) * t, _TINTA, t * 0.09, true)
	d.draw_rect(Rect2(c + Vector2(-0.10, 0.62) * t, Vector2(0.34, 0.20) * t), color)
	for i in 4:
		for y: float in [-0.30, -0.56]:
			var x := -0.34 + i * 0.225
			d.draw_line(c + Vector2(x * (1.0 - y * 0.35) - 0.08, y) * t, c + Vector2(x * (1.0 - y * 0.35) + 0.08, y) * t, _TINTA, t * 0.05, true)


static func reloj_pulsera(en: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for lado: float in [-1.0, 1.0]:
		en.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.42, lado * 0.45) * t, c + Vector2(0.42, lado * 0.45) * t, c + Vector2(0.30, lado * 1.15) * t, c + Vector2(-0.30, lado * 1.15) * t]), color)
	en.draw_arc(c, t * 0.58, 0, TAU, 28, color, t * 0.20, true)
	en.draw_line(c, c + Vector2(0, -0.34) * t, color, t * 0.10, true)
	en.draw_line(c, c + Vector2(0.24, 0.10) * t, color, t * 0.10, true)


## Una fila de sacos terreros.
static func _fila(d: CanvasItem, c: Vector2, t: float, color: Color, n: int, ancho := 0.62, alto := 0.34) -> void:
	for i in n:
		var p := c + Vector2((i - (n - 1) * 0.5) * (ancho + 0.07), 0) * t
		for lado: float in [-1.0, 1.0]:
			d.draw_circle(p + Vector2(lado * (ancho - alto) * 0.5, 0) * t, alto * 0.5 * t, color, true, -1.0, true)
		d.draw_rect(Rect2(p - Vector2((ancho - alto) * 0.5, alto * 0.5) * t, Vector2(ancho - alto, alto) * t), color)


static func saco(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_fila(d, c + Vector2(0, t * 0.2), t, color, 1, 1.7, 0.95)
	d.draw_line(c + Vector2(-0.55, 0.2) * t, c + Vector2(0.55, 0.2) * t, _TINTA, t * 0.07, true)


static func sacos(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_fila(d, c + Vector2(0, 0.42) * t, t, color, 3)
	_fila(d, c + Vector2(0, 0.02) * t, t, color, 2)
	_fila(d, c + Vector2(0, -0.38) * t, t, color, 1)


static func parapeto(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_fila(d, c + Vector2(0, 0.55) * t, t, color, 3)
	_fila(d, c + Vector2(0, 0.15) * t, t, color, 2)
	_fila(d, c + Vector2(0, -0.25) * t, t, color, 3)


static func tronera(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_fila(d, c + Vector2(0, 0.60) * t, t, color, 3)
	for lado: float in [-0.69, 0.69]:
		_fila(d, c + Vector2(lado, 0.20) * t, t, color, 1)
		_fila(d, c + Vector2(lado, -0.20) * t, t, color, 1)
	_fila(d, c + Vector2(0, -0.60) * t, t, color, 3)


static func cama_de_sacos(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_fila(d, c + Vector2(0, 0.55) * t, t, color, 3)
	_echado(d, c + Vector2(0, 0.10) * t, t * 0.9, color)


static func plataforma(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c + Vector2(0.88, -0.28) * t, Vector2(0.22, 1.10) * t), color)
	for k in 3:
		_fila(d, c + Vector2(-0.08, 0.66 - k * 0.32) * t, t * 0.82, color, 2)
	_echado(d, c + Vector2(-0.16, -0.45) * t, t * 0.8, color)


## Alguien acostado, de lado, con su rifle hacia la derecha.
static func _echado(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_line(c + Vector2(-0.95, 0.12) * t, c + Vector2(0.20, 0.0) * t, color, t * 0.26, true)
	d.draw_circle(c + Vector2(0.42, -0.14) * t, t * 0.19, color, true, -1.0, true)
	d.draw_line(c + Vector2(0.20, 0.10) * t, c + Vector2(1.45, -0.02) * t, color, t * 0.09, true)


static func mochila_baja(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_con_flecha(d, c, t, color, 1.0)


static func mochila_sube(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_con_flecha(d, c, t, color, -1.0)


static func _con_flecha(d: CanvasItem, c: Vector2, t: float, color: Color, va: float) -> void:
	mochila(d, c - Vector2(t * 0.30, 0), t * 0.85, color)
	var p := c + Vector2(t * 0.95, 0)
	d.draw_line(p - Vector2(0, va * t * 0.55), p + Vector2(0, va * t * 0.2), color, t * 0.18, true)
	d.draw_colored_polygon(PackedVector2Array([p + Vector2(-t * 0.34, va * t * 0.15), p + Vector2(t * 0.34, va * t * 0.15), p + Vector2(0, va * t * 0.65)]), color)


static func estrella_llena(en: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	estrella(en, c, t, color, true)


## La mochila de la entrada, llena y con sus bolsillos.
static func morral(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var hueco := Color(0.09, 0.085, 0.08)
	var p := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		p.append(c + Vector2(cos(a) * t * 0.64, -t * 0.30 + sin(a) * t * 0.50))
	p.append(c + Vector2(t * 0.64, t * 0.92))
	p.append(c + Vector2(-t * 0.64, t * 0.92))
	d.draw_colored_polygon(p, color)
	d.draw_arc(c + Vector2(0, -t * 0.80), t * 0.20, PI, TAU, 12, color, t * 0.13, true)
	for lado: float in [-1.0, 1.0]:
		d.draw_rect(Rect2(c + Vector2(lado * t * 0.84 - t * 0.12, t * 0.12), Vector2(t * 0.24, t * 0.66)), color)
	d.draw_rect(Rect2(c + Vector2(-t * 0.40, t * 0.22), Vector2(t * 0.80, t * 0.46)), hueco, false, t * 0.10)
	d.draw_line(c + Vector2(-t * 0.30, -t * 0.18), c + Vector2(t * 0.30, -t * 0.18), hueco, t * 0.12)


## Una pesa, para los kilos.
static func pesa(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_arc(c + Vector2(0, -t * 0.52), t * 0.28, 0, TAU, 20, color, t * 0.17, true)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-t * 0.52, -t * 0.28), c + Vector2(t * 0.52, -t * 0.28), c + Vector2(t * 0.86, t * 0.86), c + Vector2(-t * 0.86, t * 0.86)]), color)


static func trio(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	persona(d, c + Vector2(-t * 0.95, t * 0.10), t * 0.58, color)
	persona(d, c + Vector2(t * 0.95, t * 0.10), t * 0.58, color)
	d.draw_circle(c + Vector2(0, -t * 0.48), t * 0.50, Color(0.10, 0.095, 0.09))
	persona(d, c + Vector2(0, 0), t * 0.82, color)


## El borde de unas montañas, para el fondo de una tarjeta.
static func sierra(d: CanvasItem, caja: Rect2, color: Color) -> void:
	var dibuja := func(puntos: Array, tono: Color) -> void:
		var p := PackedVector2Array()
		for q: Vector2 in puntos:
			p.append(caja.position + q * caja.size)
		p.append(caja.position + Vector2(1, 1) * caja.size)
		p.append(caja.position + Vector2(0, 1) * caja.size)
		d.draw_colored_polygon(p, tono)
	dibuja.call([Vector2(0, 0.86), Vector2(0.10, 0.62), Vector2(0.16, 0.66), Vector2(0.27, 0.36), Vector2(0.33, 0.44), Vector2(0.40, 0.30), Vector2(0.52, 0.62), Vector2(0.62, 0.50), Vector2(0.74, 0.24), Vector2(0.80, 0.34), Vector2(0.86, 0.28), Vector2(1, 0.66)], Color(color, color.a * 0.55))
	dibuja.call([Vector2(0, 0.98), Vector2(0.14, 0.80), Vector2(0.22, 0.84), Vector2(0.36, 0.52), Vector2(0.41, 0.56), Vector2(0.50, 0.10), Vector2(0.56, 0.22), Vector2(0.60, 0.18), Vector2(0.72, 0.60), Vector2(0.78, 0.56), Vector2(0.90, 0.80), Vector2(1, 0.88)], color)
	for q: Array in [[Vector2(0.50, 0.10), Vector2(0.47, 0.34), Vector2(0.50, 0.30), Vector2(0.52, 0.44), Vector2(0.55, 0.30), Vector2(0.56, 0.22)], [Vector2(0.60, 0.18), Vector2(0.58, 0.36), Vector2(0.62, 0.32), Vector2(0.64, 0.42), Vector2(0.66, 0.36)]]:
		var p := PackedVector2Array()
		for v: Vector2 in q:
			p.append(caja.position + v * caja.size)
		d.draw_colored_polygon(p, Color(color.lightened(0.5), color.a * 0.55))


## Pila acostada, con lo que le queda.
static func bateria(d: CanvasItem, c: Vector2, t: float, color: Color, cuanto: float) -> void:
	d.draw_rect(Rect2(c - Vector2(t, t * 0.55), Vector2(t * 1.86, t * 1.10)), color, false, t * 0.13)
	d.draw_rect(Rect2(c + Vector2(t * 0.92, -t * 0.22), Vector2(t * 0.14, t * 0.44)), color)
	d.draw_rect(Rect2(c - Vector2(t * 0.82, t * 0.37), Vector2(t * 1.50 * clampf(cuanto, 0.0, 1.0), t * 0.74)), color)


## Una puerta con la flecha hacia afuera.
static func puerta(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_polyline(PackedVector2Array([c + Vector2(0.10, -0.42) * t, c + Vector2(0.10, -0.85) * t, c + Vector2(-0.85, -0.85) * t, c + Vector2(-0.85, 0.85) * t, c + Vector2(0.10, 0.85) * t, c + Vector2(0.10, 0.42) * t]), color, t * 0.24)
	d.draw_line(c + Vector2(-0.35, 0) * t, c + Vector2(0.62, 0) * t, color, t * 0.26)
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(0.48, -0.46) * t, c + Vector2(1.02, 0) * t, c + Vector2(0.48, 0.46) * t]), color)


# --- 0.19.0: ruedas y botones nuevos -----------------------------------------------

## Placa balística: cuerpo con las esquinas de arriba cortadas y sus dos remaches.
static func placa(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.40, -0.88), Vector2(0.40, -0.88), Vector2(0.68, -0.50), Vector2(0.68, 0.72), Vector2(0.52, 0.88), Vector2(-0.52, 0.88), Vector2(-0.68, 0.72), Vector2(-0.68, -0.50)]:
		p.append(c + q * t)
	d.draw_colored_polygon(p, Color(color, color.a * 0.30))
	p.append(p[0])
	d.draw_polyline(p, color, t * 0.13, true)
	d.draw_line(c + Vector2(-0.38, -0.30) * t, c + Vector2(0.38, -0.30) * t, color, t * 0.10)
	d.draw_line(c + Vector2(-0.38, 0.45) * t, c + Vector2(0.38, 0.45) * t, color, t * 0.10)


## Jeringa en diagonal: émbolo, cuerpo con marcas y aguja.
static func jeringa(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var va := Vector2(-1, 1).normalized()
	var lado := va.orthogonal()
	d.draw_line(c + va * t * 0.52, c + va * t * 1.12, color, t * 0.07, true)
	d.draw_colored_polygon(PackedVector2Array([c - va * t * 0.42 + lado * t * 0.25, c + va * t * 0.52 + lado * t * 0.25, c + va * t * 0.52 - lado * t * 0.25, c - va * t * 0.42 - lado * t * 0.25]), Color(color, color.a * 0.35))
	d.draw_polyline(PackedVector2Array([c - va * t * 0.42 + lado * t * 0.25, c + va * t * 0.52 + lado * t * 0.25, c + va * t * 0.52 - lado * t * 0.25, c - va * t * 0.42 - lado * t * 0.25, c - va * t * 0.42 + lado * t * 0.25]), color, t * 0.09, true)
	d.draw_line(c - va * t * 0.42, c - va * t * 0.90, color, t * 0.11, true)
	d.draw_line(c - va * t * 0.90 + lado * t * 0.24, c - va * t * 0.90 - lado * t * 0.24, color, t * 0.13, true)
	for k in 3:
		var p := c + va * t * (0.30 - k * 0.24)
		d.draw_line(p + lado * t * 0.25, p + lado * t * 0.06, color, t * 0.06)


static func gafas_nocturnas(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for lado: float in [-1.0, 1.0]:
		var p := c + Vector2(lado * 0.42, 0.12) * t
		d.draw_circle(p, t * 0.36, Color(color, color.a * 0.28), true, -1.0, true)
		d.draw_arc(p, t * 0.36, 0, TAU, 28, color, t * 0.12, true)
		d.draw_circle(p, t * 0.12, color, true, -1.0, true)
	d.draw_line(c + Vector2(-0.10, 0.02) * t, c + Vector2(0.10, 0.02) * t, color, t * 0.14)
	d.draw_line(c + Vector2(-0.55, -0.42) * t, c + Vector2(0.55, -0.42) * t, color, t * 0.15)
	d.draw_line(c + Vector2(0, -0.42) * t, c + Vector2(0, -0.02) * t, color, t * 0.15)


## Calor: una persona dentro de ondas.
static func calor(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	persona(d, c + Vector2(0, t * 0.06), t * 0.62, color)
	for lado: float in [-1.0, 1.0]:
		for k in 2:
			var x := lado * t * (0.66 + k * 0.28)
			var p := PackedVector2Array()
			for i in 9:
				p.append(c + Vector2(x + sin(i * 0.9 + k) * t * 0.08, t * (-0.62 + i * 0.155)))
			d.draw_polyline(p, Color(color, color.a * (0.9 - k * 0.4)), t * 0.10, true)


static func brujula(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_arc(c, t * 0.88, 0, TAU, 40, color, t * 0.11, true)
	var va := Vector2(0.42, -0.62) * t
	var lado := va.orthogonal().normalized() * t * 0.20
	d.draw_colored_polygon(PackedVector2Array([c + va, c + lado, c - lado]), color)
	d.draw_colored_polygon(PackedVector2Array([c - va, c - lado, c + lado]), Color(color, color.a * 0.45))


## El anemómetro: el aro con sus palas sobre el mango.
static func helice(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var eje := c - Vector2(0, t * 0.30)
	d.draw_arc(eje, t * 0.58, 0, TAU, 32, color, t * 0.10, true)
	for k in 3:
		var va := Vector2.from_angle(TAU * k / 3.0 - 0.9) * t * 0.46
		var lado := va.orthogonal() * 0.30
		d.draw_colored_polygon(PackedVector2Array([eje, eje + va * 0.75 + lado, eje + va, eje + va * 0.55 - lado * 0.35]), color)
	d.draw_rect(Rect2(c + Vector2(-0.27, 0.36) * t, Vector2(0.54, 0.62) * t), color)


static func linterna(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.95, -0.20) * t, c + Vector2(-0.05, -0.20) * t, c + Vector2(0.18, -0.38) * t, c + Vector2(0.34, -0.38) * t, c + Vector2(0.34, 0.38) * t, c + Vector2(0.18, 0.38) * t, c + Vector2(-0.05, 0.20) * t, c + Vector2(-0.95, 0.20) * t]), color)
	for y: float in [-0.42, 0.0, 0.42]:
		d.draw_line(c + Vector2(0.50, y * 0.6) * t, c + Vector2(0.98, y * 1.25) * t, color, t * 0.10, true)


static func mano(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	_palma(d, c - Vector2(0, t * 0.05), t * 0.86, color)


## Copo de seis puntas.
static func copo(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	for k in 6:
		var va := Vector2.from_angle(TAU * k / 6.0 - PI * 0.5)
		d.draw_line(c, c + va * t * 0.95, color, t * 0.10, true)
		for lado: float in [-0.75, 0.75]:
			d.draw_line(c + va * t * 0.55, c + va * t * 0.55 + va.rotated(lado) * t * 0.30, color, t * 0.08, true)


static func cuaderno(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	d.draw_rect(Rect2(c + Vector2(-0.62, -0.85) * t, Vector2(1.30, 1.70) * t), color, false, t * 0.12)
	for k in 5:
		d.draw_line(c + Vector2(-0.80, -0.62 + k * 0.31) * t, c + Vector2(-0.46, -0.62 + k * 0.31) * t, color, t * 0.09)
	for k in 3:
		d.draw_line(c + Vector2(-0.22, -0.40 + k * 0.38) * t, c + Vector2(0.44, -0.40 + k * 0.38) * t, color, t * 0.09)


## Una vela con sus cuerdas y alguien colgado.
static func paracaidas(d: CanvasItem, c: Vector2, t: float, color: Color) -> void:
	var arriba := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		arriba.append(c + Vector2(cos(a) * t, -t * 0.15 + sin(a) * t * 0.78))
	for i in range(12, -1, -1):
		var u := i / 12.0 * 2.0 - 1.0
		arriba.append(c + Vector2(u * t, -t * 0.15 - absf(sin(i / 12.0 * PI * 3.0)) * t * 0.14))
	d.draw_colored_polygon(arriba, color)
	for x: float in [-0.95, -0.34, 0.34, 0.95]:
		d.draw_line(c + Vector2(x * t, -t * 0.15), c + Vector2(0, t * 0.62), color, maxf(1.5, t * 0.05), true)
	d.draw_circle(c + Vector2(0, t * 0.70), t * 0.14, color)
	d.draw_line(c + Vector2(0, t * 0.80), c + Vector2(0, t * 1.08), color, t * 0.16)
