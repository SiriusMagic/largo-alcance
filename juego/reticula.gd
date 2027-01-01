class_name Reticula
extends RefCounted
## El dibujo grabado en el vidrio de cada mira. Son dibujos propios y las medidas son de juego.
## Va fijo al centro, crece con el aumento y arriba de la cruz no hay nada, para ver limpio el blanco.
## El centro (forma y color) lo elige cada quien en la personalización y va encima.

## Lo que mide todo cuando la mira está en su aumento más alto, en radios del vidrio. Con menos aumento se achica en la misma proporción.
static func escala(mira: StringName, zoom: float) -> float:
	return zoom / Armeria.aumentos(mira)[-1]


## `filas`: a cuántos píxeles por debajo del centro van las distancias escritas; el dibujo de abajo se arma sobre ellas.
## Devuelve, para cada una, dónde empieza a la derecha el sitio libre para su número.
static func dibujar(en: CanvasItem, c: Vector2, r: float, mira: StringName, zoom: float, tinta: Color, luz: Color, filas: PackedFloat32Array) -> PackedFloat32Array:
	var u := r * escala(mira, zoom)
	var fino := clampf(1.2 + 0.8 * u / r, 1.2, 2.0) * maxf(1.0, r / 300.0)
	match mira:
		&"mira_110": return _herradura(en, c, r, u, fino, tinta, luz if zoom <= 2.0 else tinta, filas)
		CON_ESCALA:
			con_escala(en, c, r, r / RADIO_MIL, tinta, luz)
			return filas
		&"mira_636": return _escalera(en, c, r, u, fino, tinta, filas)
		&"mira_14": return _aro_abierto(en, c, r, u, fino, tinta, luz if zoom <= 2.0 else tinta, filas)
	return _rama(en, c, r, u, fino, tinta, filas)


static func _lados(en: CanvasItem, c: Vector2, de: float, hasta: float, tinta: Color, grueso: float) -> void:
	if de >= hasta:
		return
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]:
		en.draw_line(c + eje * de, c + eje * hasta, tinta, grueso, true)


## Un poste que entra desde el borde y termina en punta.
static func _postes(en: CanvasItem, c: Vector2, r: float, de: float, medio: float, tinta: Color) -> void:
	var hasta := r * 0.965
	if de >= hasta - 6.0:
		return
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]:
		var lado := Vector2(-eje.y, eje.x) * medio
		var punta := minf(de + medio * 3.0, hasta - 1.0)
		en.draw_colored_polygon(PackedVector2Array([c + eje * de, c + eje * punta + lado, c + eje * hasta + lado, c + eje * hasta - lado, c + eje * punta - lado]), tinta)


## 5-25: cruz fina, postes que guían el ojo con poco aumento y, por debajo, ramas de puntos que se abren.
static func _rama(en: CanvasItem, c: Vector2, r: float, u: float, fino: float, tinta: Color, filas: PackedFloat32Array) -> PackedFloat32Array:
	var libre := PackedFloat32Array()
	_lados(en, c, maxf(10.0, u * 0.07), r * 0.97, tinta, fino)
	_postes(en, c, r, u * 3.3, maxf(2.6, r * 0.014), tinta)
	var paso := u * 0.11
	while paso < 13.0:
		paso *= 2.0
	for y in filas:
		var hasta := 12.0
		for lado: float in [-1.0, 1.0]:
			for n in range(1, 6):
				var x := paso * n
				if x > y * 0.75 + paso * 0.5 or Vector2(x + minf(50.0, r * 0.16), y).length() > r * 0.96:
					break
				hasta = x
				en.draw_circle(c + Vector2(x * lado, y), fino * (1.35 if n % 2 == 0 else 1.0), tinta, true, -1.0, true)
		libre.append(hasta)
	return libre


## 6-36: el centro abierto, líneas dobles hacia el borde y peldaños que se ensanchan hacia abajo.
static func _escalera(en: CanvasItem, c: Vector2, r: float, u: float, fino: float, tinta: Color, filas: PackedFloat32Array) -> PackedFloat32Array:
	var libre := PackedFloat32Array()
	_lados(en, c, maxf(13.0, u * 0.12), r * 0.97, tinta, fino * 0.9)
	var de := u * 3.6
	var aparta := maxf(3.0, r * 0.016)
	if de < r * 0.90:
		for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]:
			for lado: float in [-1.0, 1.0]:
				var corre := Vector2(-eje.y, eje.x) * aparta * lado
				en.draw_line(c + eje * de + corre, c + eje * sqrt(r * r * 0.93 - aparta * aparta) + corre, tinta, fino * 1.6, true)
	for i in filas.size():
		var y := filas[i]
		var medio := minf(maxf(u * (0.10 + 0.055 * i), 11.0 + 4.0 * i), sqrt(maxf(0.0, r * r * 0.72 - y * y)))
		for lado: float in [-1.0, 1.0]:
			en.draw_line(c + Vector2(lado * 6.0, y), c + Vector2(lado * medio, y), tinta, fino, true)
			en.draw_line(c + Vector2(lado * medio, y - 1.0), c + Vector2(lado * medio, y + 6.0), tinta, fino, true)
		libre.append(medio)
	return libre


## 1-10: media herradura por debajo del centro. Con 1 y 2 aumentos se enciende, para encontrarla rápido de cerca.
static func _herradura(en: CanvasItem, c: Vector2, r: float, u: float, fino: float, tinta: Color, luz: Color, filas: PackedFloat32Array) -> PackedFloat32Array:
	var aro := maxf(13.0, u * 0.50)
	# De lejos se abre un poco más, para no tapar los números de los lados
	var abre := maxf(0.10, asin(clampf(40.0 / aro, 0.0, 1.0)) if aro > 70.0 else 0.10)
	en.draw_arc(c, aro, abre, PI - abre, 40, luz, clampf(aro * 0.09, 2.6, 7.0), true)
	_lados(en, c, aro * 1.18, r * 0.97, tinta, fino)
	_postes(en, c, r, maxf(u * 1.3, r * 0.50), maxf(4.0, r * 0.022), tinta)
	# Los números que caerían sobre el arco se corren afuera de él
	var libre := PackedFloat32Array()
	for y in filas:
		libre.append(maxf(12.0, sqrt(maxf(0.0, aro * aro - (y - 14.0) * (y - 14.0))) + 4.0) if y > aro * 0.70 and y < aro + 20.0 else 12.0)
	return libre


## 1-4: un aro partido en tres que se enciende con 1 y 2 aumentos, para encontrarlo rápido de cerca. Arriba queda abierto.
static func _aro_abierto(en: CanvasItem, c: Vector2, r: float, u: float, fino: float, tinta: Color, luz: Color, filas: PackedFloat32Array) -> PackedFloat32Array:
	var aro := maxf(15.0, u * 0.34)
	for k: float in [0.0, PI * 0.5, PI]:
		en.draw_arc(c, aro, k - 0.52, k + 0.52, 20, luz, clampf(aro * 0.10, 2.4, 6.0), true)
	_lados(en, c, aro * 1.25, r * 0.97, tinta, fino)
	_postes(en, c, r, maxf(u * 1.1, r * 0.55), maxf(3.4, r * 0.018), tinta)
	var libre := PackedFloat32Array()
	for y in filas:
		libre.append(aro + 6.0)
	return libre


# --- La mira con escala -------------------------------------------------------------------------------
# Todo va en milésimas (1 de alto a 1000 m), así que mide lo mismo que el mundo que se ve detrás.

const CON_ESCALA := &"mira_4"
const RADIO_MIL := 38.5              ## lo que cabe del centro al borde con 4 aumentos
const ALTO_ENEMIGO := 1.87           ## de los pies al turbante o la gorra, medido sobre los del juego (1,84 a 1,92)
const PASO_LADO := 4.0               ## de raya a raya, a los lados
const BASE_Y := 18.6                 ## la línea donde van los pies
const DESDE := 200.0
const HASTA := 700.0
const PUNTAS: Array[int] = [600, 1000, 1400, 1800, 2200]       ## metros de las puntas de abajo; se ven tres


## Un punto de la curva, en milésimas desde el centro: de los pies en la línea a la cabeza de un enemigo de pie a esa distancia.
static func en_la_curva(metros: float) -> Vector2:
	return Vector2(-6.0 * PASO_LADO + (metros - DESDE) / 100.0 * PASO_LADO, BASE_Y - ALTO_ENEMIGO / metros / Balistica.MIL)


## Si ese punto, en milésimas desde el centro, cae entre la línea de los pies y los números.
static func sobre_la_escala(p: Vector2) -> bool:
	return p.x > -6.5 * PASO_LADO and p.x < -0.5 * PASO_LADO and p.y > 3.0 and p.y < BASE_Y + 4.0


## `por_mil`: píxeles por milésima. `puntas`: [metros, milésimas por debajo del centro] de las tres de abajo.
static func con_escala(en: CanvasItem, c: Vector2, r: float, por_mil: float, tinta: Color, luz: Color, puntas: Array = []) -> void:
	var fino := clampf(por_mil * 0.24, 1.0, 2.6)
	var letra := roundi(clampf(por_mil * 3.0, 8.0, 26.0))
	var con_letra := por_mil > 3.0
	var suave := Color(tinta, tinta.a * 0.55)
	# El anillo graduado, contra el borde
	en.draw_arc(c, r * 0.955, 0, TAU, 96, suave, fino, true)
	for k in 60:
		var va := Vector2.from_angle(TAU * k / 60.0)
		if k % 15 != 0:
			en.draw_line(c + va * r * (0.895 if k % 5 == 0 else 0.925), c + va * r * 0.975, tinta if k % 5 == 0 else suave, fino, true)
	# Las cuatro líneas que entran desde el borde
	for v: Array in [[Vector2.RIGHT, 25.8], [Vector2.LEFT, 25.8], [Vector2.UP, 18.2], [Vector2.DOWN, 21.0]]:
		en.draw_line(c + v[0] * v[1] * por_mil, c + v[0] * r * 0.97, tinta, fino * 1.3, true)
	# Las rayas de los lados y las de arriba
	for lado: float in [-1.0, 1.0]:
		en.draw_line(c + Vector2(lado * PASO_LADO, 0) * por_mil, c + Vector2(lado * PASO_LADO * 6.0, 0) * por_mil, tinta, fino, true)
		for k in range(1, 7):
			var alto := 1.75 if k % 2 == 0 else 1.0
			en.draw_line(c + Vector2(lado * k * PASO_LADO, -alto) * por_mil, c + Vector2(lado * k * PASO_LADO, alto) * por_mil, tinta, fino, true)
	en.draw_line(c + Vector2(0, -PASO_LADO) * por_mil, c + Vector2(0, -PASO_LADO * 4.0) * por_mil, tinta, fino, true)
	for k in range(1, 5):
		var medio := 1.75 if k % 2 == 0 else 1.0
		en.draw_line(c + Vector2(-medio, -k * PASO_LADO) * por_mil, c + Vector2(medio, -k * PASO_LADO) * por_mil, tinta, fino, true)
	escala_de_alto(en, c, por_mil, tinta, fino, letra if con_letra else 0)
	# Las puntas de abajo
	if puntas.is_empty():
		puntas = [[0, 5.0], [0, 10.0], [0, 15.0]]
	for p: Array in puntas:
		var y: float = p[1]
		en.draw_polyline(PackedVector2Array([c + Vector2(-1.35, y + 2.0) * por_mil, c + Vector2(0, y) * por_mil, c + Vector2(1.35, y + 2.0) * por_mil]), tinta, fino * 1.15, true)
		if p[0] > 0 and con_letra:
			_numero(en, str(p[0]), c + Vector2(2.4, y + 1.0) * por_mil, letra - 2, tinta, 0.0)
	# La del centro, encendida: se apunta con el pico
	var tip := PackedVector2Array([c + Vector2(-1.9, 2.7) * por_mil, c, c + Vector2(1.9, 2.7) * por_mil])
	en.draw_polyline(tip, Color(luz, 0.16), fino * 5.0, true)
	en.draw_polyline(tip, Color(luz, 0.30), fino * 2.9, true)
	en.draw_polyline(tip, luz, fino * 1.5, true)


## Solo la línea de los pies, la curva y sus números: también la usa la ayuda.
static func escala_de_alto(en: CanvasItem, c: Vector2, por_mil: float, tinta: Color, fino: float, letra: int) -> void:
	var de := en_la_curva(DESDE)
	var a := en_la_curva(HASTA)
	en.draw_line(c + Vector2(de.x, BASE_Y) * por_mil, c + Vector2(a.x, BASE_Y) * por_mil, tinta, fino * 1.15, true)
	var curva := PackedVector2Array()
	for k in 51:
		curva.append(c + en_la_curva(lerpf(DESDE, HASTA, k / 50.0)) * por_mil)
	en.draw_polyline(curva, tinta, fino * 1.15, true)
	for cien in range(2, 7):
		var p := c + en_la_curva(cien * 100.0) * por_mil
		var sube := (1.25 if cien % 2 == 0 else 0.9) * por_mil
		en.draw_line(p, p - Vector2(0, sube), tinta, fino, true)
		if cien % 2 == 0 and letra > 0:
			_numero(en, str(cien), p - Vector2(0, sube + letra * 0.52), letra, tinta, 0.5)
	if letra > 0:
		_numero(en, "1,9 m", c + Vector2(de.x, BASE_Y) * por_mil + Vector2(0, letra * 0.62), letra - 3, tinta, 0.0)


## `parte`: 0 empieza en ese punto, 0.5 centrado.
static func _numero(en: CanvasItem, texto: String, p: Vector2, tam: int, color: Color, parte: float) -> void:
	var fuente := ThemeDB.fallback_font if not en is Control else (en as Control).get_theme_default_font()
	var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	en.draw_string(fuente, p + Vector2(-ancho * parte, (fuente.get_ascent(tam) - fuente.get_descent(tam)) * 0.5), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


## Las tres puntas que tocan con la torreta como está: las mismas distancias y la misma cuenta que las demás miras.
static func puntas_de(caidas: PackedFloat32Array, torreta: float) -> Array:
	var van := []
	for metros in PUNTAS:
		var i := metros / 100 - 1
		if i >= caidas.size() or van.size() == 3:
			break
		var y := caidas[i] - torreta
		if y >= 3.4 and y <= 18.6 and (van.is_empty() or y - (van[-1][1] as float) >= 2.8):
			van.append([metros, y])
	return van


## Cómo se ve, dentro de un lente chico: para elegirla en ARMERÍA.
static func muestra(en: CanvasItem, c: Vector2, r: float, mira: StringName) -> void:
	en.draw_circle(c, r + 3.0, Color("15181a"), true, -1.0, true)
	en.draw_circle(c, r, Color("a9a68f"), true, -1.0, true)
	if not Miras.de_aumento(mira):
		var roja := Color("ff5a3c")
		if mira == Miras.HIERRO:
			# El guion dentro de la muesca del alza
			var negro := Color(0.06, 0.06, 0.06)
			en.draw_rect(Rect2(c + Vector2(-0.07, 0.0) * r, Vector2(0.14, 0.9) * r), negro)
			for lado: float in [-1.0, 1.0]:
				en.draw_rect(Rect2(c + Vector2(lado * 0.42 - 0.20, 0.0) * r, Vector2(0.40, 0.62) * r), negro)
			return
		if mira == Miras.HOLO:
			en.draw_arc(c, r * 0.52, 0, TAU, 32, roja, 1.8, true)
			for v: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				en.draw_line(c + v * r * 0.44, c + v * r * 0.70, roja, 1.8, true)
		en.draw_circle(c, 2.6, roja, true, -1.0, true)
		return
	var pasos := Armeria.aumentos(mira)
	dibujar(en, c, r, mira, pasos[-1] * 0.55, Color(0.04, 0.04, 0.04, 0.95), Color("ff5a3c"), PackedFloat32Array([r * 0.30, r * 0.48, r * 0.66]))
