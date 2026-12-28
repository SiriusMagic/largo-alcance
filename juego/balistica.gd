class_name Balistica
extends RefCounted
## Física de la bala. Solo dos cosas, a propósito: la gravedad la baja y el aire la frena.
## El freno hace que la caída crezca cada vez más rápido con la distancia, y por eso
## un tiro de 2 km no es "el doble" de uno de 1 km. Sin viento todavía.
##
## El mismo integrador mueve la bala en el juego y calcula la tarjeta de tiro,
## así que la tarjeta nunca puede mentir.

const VELOCIDAD := 900.0        ## m/s al salir del cañón
const FRENO := 0.00035          ## por metro; a 2 km la bala conserva la mitad de su velocidad
const GRAVEDAD := 9.81
const PASO := 1.0 / 240.0       ## segundos por paso
const CERO := 100.0             ## metros a los que la mira viene ajustada
const VIDA_MAXIMA := 8.0        ## segundos
const MIL := 0.001              ## 1 mil = 1 milésima de radián = 1 m a 1000 m


static func aceleracion(vel: Vector3) -> Vector3:
	return Vector3(0, -GRAVEDAD, 0) - vel * (vel.length() * FRENO)


## Avanza un paso y devuelve [posición, velocidad]. Método del punto medio.
static func avanzar(pos: Vector3, vel: Vector3) -> Array[Vector3]:
	var vel_media := vel + aceleracion(vel) * (PASO * 0.5)
	return [pos + vel_media * PASO, vel + aceleracion(vel_media) * PASO]


## Vuelo en el plano: qué altura y qué tiempo lleva la bala al recorrer `distancia` metros
## horizontales, saliendo con `angulo` radianes sobre el horizonte.
## Devuelve Vector2(altura, tiempo); altura es -INF si no llega.
static func altura_en(distancia: float, angulo: float) -> Vector2:
	var pos := Vector3.ZERO
	var vel := Vector3(cos(angulo), sin(angulo), 0) * VELOCIDAD
	var tiempo := 0.0
	while tiempo < VIDA_MAXIMA:
		var sig := avanzar(pos, vel)
		if sig[0].x >= distancia:
			var f := (distancia - pos.x) / (sig[0].x - pos.x)
			return Vector2(lerpf(pos.y, sig[0].y, f), tiempo + PASO * f)
		pos = sig[0]
		vel = sig[1]
		tiempo += PASO
	return Vector2(-INF, tiempo)


## Ángulo de salida (radianes) para dar en un punto a `horizontal` metros y `vertical` de desnivel.
static func angulo_para(horizontal: float, vertical: float) -> float:
	var directo := atan2(vertical, horizontal)
	var angulo := directo
	for i in 8:
		var llegada := altura_en(horizontal, angulo)
		if llegada.x == -INF:
			return NAN
		var error := vertical - llegada.x
		angulo += error / horizontal * cos(directo) * cos(directo)
		if absf(error) < 0.001:
			break
	return angulo


static var _cero := NAN

## Cuánto apunta el cañón por encima de la mira con la torreta en 0.
static func angulo_cero() -> float:
	if is_nan(_cero):
		_cero = angulo_para(CERO, 0.0)
	return _cero


## Corrección en mils que hay que poner en la torreta para dar en ese punto.
static func correccion(horizontal: float, vertical := 0.0) -> float:
	return (angulo_para(horizontal, vertical) - atan2(vertical, horizontal) - angulo_cero()) / MIL
