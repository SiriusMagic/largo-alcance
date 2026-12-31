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
		&"mira_636": return _escalera(en, c, r, u, fino, tinta, filas)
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


## Cómo se ve, dentro de un lente chico: para elegirla en ARMERÍA.
static func muestra(en: CanvasItem, c: Vector2, r: float, mira: StringName) -> void:
	en.draw_circle(c, r + 3.0, Color("15181a"), true, -1.0, true)
	en.draw_circle(c, r, Color("a9a68f"), true, -1.0, true)
	var pasos := Armeria.aumentos(mira)
	dibujar(en, c, r, mira, pasos[-1] * 0.55, Color(0.04, 0.04, 0.04, 0.95), Color("ff5a3c"), PackedFloat32Array([r * 0.30, r * 0.48, r * 0.66]))
