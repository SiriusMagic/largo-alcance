class_name Operaciones
extends RefCounted
## Los encargos del valle: qué pide cada uno, cuánto paga y cómo va.

const LISTA := {
	&"practica": {"nombre": "Campo de tiro", "tipo": "Práctica", "guardias": false, "pago": 150, "por_uno": true,
		"texto": "Cinco placas entre 400 y 2000 m, sin guardias. Paga por cada placa y sales cuando quieras."},
	&"reconocer": {"nombre": "Ojos en el valle", "tipo": "Reconocimiento", "guardias": true, "pago": 3200, "por_uno": false,
		"texto": "Marca con el láser a los seis guardias y vuelve al Mirador. Si te descubren, paga la mitad."},
	&"recuperar": {"nombre": "Radio perdida", "tipo": "Recuperación", "guardias": true, "pago": 2600, "por_uno": false,
		"texto": "Una mochila con la radio quedó junto a la aldea. Tráela al Mirador sin que te abatan."},
	&"despejar": {"nombre": "Camino libre", "tipo": "Interdicción", "guardias": true, "pago": 4500, "por_uno": false,
		"texto": "Abate a los seis guardias del valle y vuelve al Mirador. Dos llevan placa."},
}
const RADIO_SALIDA := 80.0          ## metros alrededor del Mirador donde se puede extraer


## [cuántos van, cuántos son, qué se cuenta]
static func avance(cual: StringName, juego: Principal) -> Array:
	var guardias := juego.patrullas.guardias
	match cual:
		&"reconocer":
			return [guardias.filter(func(g: Guardia) -> bool: return g.marcado or not g.en_pie).size(), guardias.size(), "marcados"]
		&"recuperar":
			return [mini(1, juego.inventario.cuantos(&"radio")), 1, "radio recuperada"]
		&"despejar":
			return [guardias.size() - juego.patrullas.en_pie(), guardias.size(), "abatidos"]
	return [juego.placas_caidas, 5, "placas"]


static func cumplida(cual: StringName, juego: Principal) -> bool:
	var a := avance(cual, juego)
	return a[1] > 0 and a[0] >= a[1]


static func pago(cual: StringName, juego: Principal) -> int:
	var datos: Dictionary = LISTA[cual]
	if datos.por_uno:
		return datos.pago * mini(avance(cual, juego)[0], 10)
	if not cumplida(cual, juego):
		return 0
	return datos.pago / 2 if cual == &"reconocer" and juego.descubierto else datos.pago
