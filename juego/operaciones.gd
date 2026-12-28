class_name Operaciones
extends RefCounted
## Los encargos del valle: qué pide cada uno, cuánto paga y cómo va.

const LISTA := {
	&"practica": {"nombre": "Campo de tiro", "tipo": "Práctica", "guardias": false, "pago": 150, "por_uno": true,
		"texto": "Cinco placas entre 400 y 2000 m, sin enemigos. Paga por cada placa y sales cuando quieras."},
	&"reconocer": {"nombre": "Ojos en el valle", "meta": 12, "tipo": "Reconocimiento", "guardias": true, "pago": 3200, "por_uno": false,
		"texto": "Marca con el láser a doce talibanes y vuelve al Mirador. Si te descubren, paga la mitad."},
	&"recuperar": {"nombre": "Radio perdida", "tipo": "Recuperación", "guardias": true, "pago": 2600, "por_uno": false,
		"texto": "Una mochila con la radio quedó junto a la aldea. Tráela al Mirador y llama al helicóptero."},
	&"despejar": {"nombre": "Camino libre", "meta": 15, "tipo": "Interdicción", "guardias": true, "pago": 4500, "por_uno": false,
		"texto": "Abate a quince talibanes y vuelve al Mirador. Algunos llevan placa."},
	&"infiltrar": {"nombre": "Luna baja", "tipo": "Infiltración nocturna", "guardias": true, "pago": 8200, "por_uno": false, "noche": true,
		"texto": "El helicóptero te deja a 5 km. Camina hasta los 2 km, abate al jefe junto a la fogata y vuelve al Mirador para llamar al helicóptero. Si tiras a menos de 1500 m, paga la mitad."},
}
## La salida de noche: dónde te deja el helicóptero, dónde está el jefe y desde dónde se lo ve a 2 km.
const ATERRIZAJE := Vector2(-20, 3558)
const JEFE := Vector2(50, -1440)
const PUNTO_DE_TIRO := Vector2(-195, 540)
const LEJOS := 1500.0              ## metros desde los que paga completo
const RADIO_SALIDA := 80.0          ## metros alrededor del Mirador donde se llama al helicóptero


## [cuántos van, cuántos son, qué se cuenta]
static func avance(cual: StringName, juego: Principal) -> Array:
	var gente := juego.patrullas.del_encargo()
	var meta: int = mini(LISTA[cual].get("meta", 0), gente.size())
	match cual:
		&"reconocer":
			return [mini(meta, gente.filter(func(g: Guardia) -> bool: return g.marcado or not g.en_pie).size()), meta, "marcados"]
		&"recuperar":
			return [mini(1, juego.inventario.cuantos(&"radio")), 1, "radio recuperada"]
		&"despejar":
			return [mini(meta, gente.filter(func(g: Guardia) -> bool: return not g.en_pie).size()), meta, "abatidos"]
		&"infiltrar":
			var jefe := juego.patrullas.jefe
			return [0 if jefe == null or jefe.en_pie else 1, 1, "objetivo abatido"]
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
	if cual == &"infiltrar":
		return datos.pago if juego.metros_al_jefe >= LEJOS else datos.pago / 2
	return datos.pago / 2 if cual == &"reconocer" and juego.descubierto else datos.pago
