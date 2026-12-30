class_name Operaciones
extends RefCounted
## Los encargos del valle: qué pide cada uno, cuánto paga y cómo va.

const LISTA := {
	&"practica": {"nombre": "Campo de tiro", "tipo": "Práctica", "guardias": false, "pago": 150, "por_uno": true,
		"texto": "Cinco placas entre 400 y 2000 m, sin enemigos. Paga por cada placa y sales cuando quieras."},
	&"reconocer": {"nombre": "Ojos en el valle", "meta": 12, "tipo": "Reconocimiento", "guardias": true, "pago": 9000, "por_uno": false,
		"texto": "Marca con el láser a doce talibanes y vuelve al Mirador. Si te descubren, paga la mitad."},
	&"recuperar": {"nombre": "Radio perdida", "tipo": "Recuperación", "guardias": true, "pago": 8000, "por_uno": false,
		"texto": "Una mochila con la radio quedó junto a la aldea. Tráela al Mirador y llama al helicóptero."},
	&"despejar": {"nombre": "Camino libre", "meta": 15, "tipo": "Interdicción", "guardias": true, "pago": 12500, "por_uno": false,
		"texto": "Abate a quince talibanes y vuelve al Mirador. Algunos llevan placa."},
	&"selva_rio": {"nombre": "Río negro", "meta": 10, "mapa": &"selva", "clase": &"despejar", "tipo": "Interdicción en la selva", "guardias": true, "pago": 14500, "por_uno": false,
		"texto": "Amazonas. Abate a diez contrabandistas del campamento y del muelle. Los verás recién a 300 m: ve a cubierto entre los helechos."},
	&"selva_pista": {"nombre": "Pista perdida", "mapa": &"selva", "clase": &"recuperar", "tipo": "Recuperación en la selva", "guardias": true, "pago": 11000, "por_uno": false,
		"texto": "Amazonas. La mochila con la radio de un equipo caído está en el campamento junto al río. Entra, tómala y sal sin ruido."},
	&"infiltrar": {"nombre": "Luna baja", "tipo": "Infiltración nocturna", "guardias": true, "pago": 18000, "por_uno": false, "noche": true,
		"texto": "El helicóptero te deja a 2 km. Busca desde dónde verlo, abate al jefe junto a la fogata y vuelve al Mirador para llamar al helicóptero. Si tiras a menos de 1500 m, paga la mitad."},
}
## La salida de noche: dónde te deja el helicóptero, dónde está el jefe y desde dónde se lo ve a 2 km.
const ATERRIZAJE := Vector2(-48, 572)
const JEFE := Vector2(50, -1440)
const PUNTO_DE_TIRO := Vector2(-195, 540)
const LEJOS := 1500.0              ## metros desde los que paga completo
const RADIO_SALIDA := 80.0          ## metros alrededor del Mirador donde se llama al helicóptero


## Cómo se cumple: los de la selva copian a los del valle.
static func clase(cual: StringName) -> StringName:
	return LISTA[cual].get("clase", cual)


static func mapa(cual: StringName) -> StringName:
	return LISTA[cual].get("mapa", &"valle")


## Cómo se llama a los enemigos de ese mapa.
static func enemigo(varios := false) -> String:
	var en_selva := Principal.campana != null and mapa(Principal.campana.operacion) == &"selva" and not Principal.en_base
	return ("contrabandistas" if varios else "contrabandista") if en_selva else ("talibanes" if varios else "talibán")


## Cambia «talibán» por como se llame en ese mapa.
static func nombrar(texto: String) -> String:
	if enemigo() == "talibán":
		return texto
	return texto.replace("talibanes", "contrabandistas").replace("Talibanes", "Contrabandistas").replace("TALIBANES", "ENEMIGOS").replace("talibán", "contrabandista").replace("Talibán", "Contrabandista")


## [cuántos van, cuántos son, qué se cuenta]
static func avance(cual: StringName, juego: Principal) -> Array:
	var gente := juego.patrullas.del_encargo()
	var meta: int = mini(LISTA[cual].get("meta", 0), gente.size())
	match clase(cual):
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


## Salir con el rescate urgente: tres cuartos si ya habías cumplido y, si abortas, una parte de lo que llevabas hecho.
static func pago_urgente(cual: StringName, juego: Principal) -> int:
	if cumplida(cual, juego):
		return roundi(pago(cual, juego) * 0.75)
	var a := avance(cual, juego)
	return roundi(LISTA[cual].pago * 0.35 * a[0] / maxi(1, a[1]))


static func pago(cual: StringName, juego: Principal) -> int:
	var datos: Dictionary = LISTA[cual]
	if datos.por_uno:
		return datos.pago * mini(avance(cual, juego)[0], 10)
	if not cumplida(cual, juego):
		return 0
	if cual == &"infiltrar":
		return datos.pago if juego.metros_al_jefe >= LEJOS else datos.pago / 2
	return datos.pago / 2 if cual == &"reconocer" and juego.descubierto else datos.pago
