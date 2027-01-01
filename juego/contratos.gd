class_name Contratos
extends RefCounted
## Los contratos del territorio abierto: un puesto y una manera de hacerlo, con su paga aparte. Hay cuatro a la vez y se lleva uno.
## Los que se ofrecen cambian con cada salida que terminas.

const LEJOS := 400.0                      ## metros, para el del jefe
const A_MARCAR := 6
const TIPOS := {
	&"callado": ["Sin ruido", "Límpialo sin que nadie de ahí te descubra", 3000],
	&"noche": ["De noche", "Termina de limpiarlo entre las 19:30 y las 5:30", 2000],
	&"tiempo": ["Mal tiempo", "Termina de limpiarlo con lluvia, tormenta, niebla o arena", 2500],
	&"jefe": ["El jefe, de lejos", "Abate a su jefe desde 400 m o más", 3500],
	&"ojos": ["Solo mirar", "Señala a 6 de sus hombres sin que te descubran", 1500]}
const MAL_TIEMPO: Array = [Clima.Cielo.LLUVIA, Clima.Cielo.TORMENTA, Clima.Cielo.NIEBLA, Clima.Cielo.ARENA]


## Los de esta salida: [{id, tipo, sitio}]. Con la misma tanda, siempre los mismos.
static func de_la_tanda(tanda: int, limpios: Array) -> Array[Dictionary]:
	var azar := RandomNumberGenerator.new()
	azar.seed = 9100 + tanda * 37
	var sitios := []
	for s: Array in Abierto.SITIOS:
		if not s[0] in limpios:
			sitios.append(s[0])
	var tipos := TIPOS.keys()
	for lista: Array in [sitios, tipos]:
		for i in range(lista.size() - 1, 0, -1):
			var k := azar.randi() % (i + 1)
			var x: StringName = lista[i]
			lista[i] = lista[k]
			lista[k] = x
	var salen: Array[Dictionary] = []
	for i in mini(4, sitios.size()):
		salen.append({"id": StringName("%s_%s" % [tipos[i], sitios[i]]), "tipo": tipos[i], "sitio": sitios[i]})
	return salen


static func paga(c: Dictionary) -> int:
	return TIPOS[c.tipo][2]


static func nombre(c: Dictionary) -> String:
	return "%s: %s" % [Abierto.sitio(c.sitio)[1], (TIPOS[c.tipo][0] as String).to_lower()]
