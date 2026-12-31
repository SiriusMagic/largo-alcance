class_name Operaciones
extends RefCounted
## Los encargos del valle: qué pide cada uno, cuánto paga y cómo va.

const LISTA := {
	&"practica": {"nombre": "Campo de tiro", "tipo": "Práctica", "guardias": false, "pago": 150, "por_uno": true,
		"texto": "Cinco placas entre 400 y 2000 m, sin enemigos. Paga por cada placa y sales cuando quieras."},
	&"reconocer": {"nombre": "Ojos en el valle", "meta": 12, "tipo": "Reconocimiento", "guardias": true, "pago": 9000, "por_uno": false,
		"texto": "El helicóptero te deja a 2 km de la aldea. Marca con el láser a doce talibanes y vuelve al Mirador. Si te descubren, paga la mitad."},
	&"recuperar": {"nombre": "Radio perdida", "tipo": "Recuperación", "guardias": true, "pago": 8000, "por_uno": false,
		"texto": "El helicóptero te deja a 2 km. Una mochila con la radio quedó junto a la aldea: tráela al Mirador y llama al helicóptero."},
	&"despejar": {"nombre": "Camino libre", "meta": 15, "tipo": "Interdicción", "guardias": true, "pago": 12500, "por_uno": false,
		"texto": "El helicóptero te deja a 2 km de la aldea. Abate a quince talibanes y vuelve al Mirador. Algunos llevan placa."},
	&"selva_rio": {"nombre": "Río negro", "meta": 10, "mapa": &"selva", "clase": &"despejar", "tipo": "Interdicción en la selva", "guardias": true, "pago": 14500, "por_uno": false,
		"texto": "Amazonas. El helicóptero te deja en un claro a 2 km. Abate a diez contrabandistas del campamento y del muelle. Los verás recién a 300 m: ve a cubierto entre los helechos."},
	&"selva_pista": {"nombre": "Pista perdida", "mapa": &"selva", "clase": &"recuperar", "tipo": "Recuperación en la selva", "guardias": true, "pago": 11000, "por_uno": false,
		"texto": "Amazonas. El helicóptero te deja en un claro a 2 km. La mochila con la radio de un equipo caído está en el campamento junto al río. Entra, tómala y sal sin ruido."},
	&"nieve_puesto": {"nombre": "Paso helado", "meta": 10, "mapa": &"nieve", "clase": &"despejar", "tipo": "Interdicción en la nieve", "guardias": true, "pago": 16000, "por_uno": false,
		"texto": "El helicóptero te deja a 2 km. Abate a diez milicianos del puesto del lago helado. Hace bajo cero: lleva ropa térmica y extiende la manta para tirar acostado."},
	&"nieve_radio": {"nombre": "Última señal", "mapa": &"nieve", "clase": &"recuperar", "tipo": "Recuperación en la nieve", "guardias": true, "pago": 12500, "por_uno": false,
		"texto": "El helicóptero te deja a 2 km. La radio de un equipo perdido está en el puesto, al otro lado del lago helado. Tráela al claro. Cuidado: dejas huellas."},
	&"infiltrar": {"nombre": "Luna baja", "tipo": "Infiltración nocturna", "guardias": true, "pago": 18000, "por_uno": false, "noche": true,
		"texto": "El helicóptero te deja a 2 km. Busca desde dónde verlo, abate al jefe junto a la fogata y vuelve al Mirador para llamar al helicóptero. Si tiras a menos de 1500 m, paga la mitad."},
	&"caceria": {"nombre": "Cacería", "tipo": "Buscar a una persona", "guardias": true, "pago": 50000, "por_uno": false, "gente": "200 hombres, de 20 en 20",
		"texto": "Un jefe de Al Qaeda duerme en el valle. Te dejan a 2 km: acércate a 1 km y abátelo. Si te ven pastores, tú decides qué hacer con ellos. Después, corre."},
	&"protector": {"nombre": "Protector", "tipo": "Defender un hospital", "guardias": true, "pago": 100000, "por_uno": false, "gente": "500 hombres, de 20 en 20",
		"texto": "Doce civiles en un hospital rodeado. Aguanta un día entero: el reloj corre rápido. Cobras según cuántos queden a salvo. Adentro hay suministros."},
	&"hospital_noche": {"nombre": "Última guardia", "clase": &"asedio", "tipo": "El hospital, de noche", "guardias": true, "noche": true, "pago": 60000, "por_uno": false, "gente": "68 hombres, de 8 a 12 a la vez",
		"texto": "Cubre la evacuación de doce personas, aguanta el apagón y termina a oscuras, con la munición contada. Lleva visión nocturna y cuchillo."},
}
## La salida de noche: dónde te deja el helicóptero, dónde está el jefe y desde dónde se lo ve a 2 km.
const ATERRIZAJE := Vector2(-48, 572)
const JEFE := Vector2(50, -1440)
const PUNTO_DE_TIRO := Vector2(-195, 540)
const LEJOS := 1500.0              ## metros desde los que paga completo
## De día y en la selva también te deja a 2 km justos: [clase o encargo] -> [objetivo, dónde baja, hasta dónde se puede adelantar el tiempo]
const BAJADAS := {
	&"reconocer": [Vector2(-190, 120), Vector2(-40, 2114.4), 1130.0],
	&"despejar": [Vector2(-190, 120), Vector2(-40, 2114.4), 1130.0],
	&"recuperar": [Vector2(-118, 262), Vector2(-38, 2260.4), 990.0],
	&"infiltrar": [JEFE, ATERRIZAJE, 2080.0],
	&"caceria": [Caceria.CAMPAMENTO, ATERRIZAJE, 1580.0],
	&"protector": [Hospital.LUGAR, Hospital.LUGAR + Vector2(26, 46), 99999.0],
	&"hospital_noche": [Hospital.LUGAR, Asedio.LZ, 99999.0],
	&"selva_rio": [Selva.CAMPO, Selva.BAJADA, 720.0],
	&"selva_pista": [Selva.CAMPO, Selva.BAJADA, 720.0],
	&"nieve_puesto": [Nieve.CAMPO, Nieve.BAJADA, 980.0],
	&"nieve_radio": [Nieve.CAMPO, Nieve.BAJADA, 980.0],
}
const RADIO_SALIDA := 80.0          ## metros alrededor del Mirador donde se llama al helicóptero


## Cómo se cumple: los de la selva copian a los del valle.
static func clase(cual: StringName) -> StringName:
	return LISTA[cual].get("clase", cual)


static func mapa(cual: StringName) -> StringName:
	return LISTA[cual].get("mapa", &"valle")


## Dónde está lo que se busca y dónde te deja el helicóptero.
static func objetivo(cual: StringName) -> Vector2:
	return BAJADAS[cual][0] if BAJADAS.has(cual) else JEFE


static func bajada(cual: StringName) -> Vector2:
	return BAJADAS[cual][1] if BAJADAS.has(cual) else ATERRIZAJE


static func cerca(cual: StringName) -> float:
	return BAJADAS[cual][2] if BAJADAS.has(cual) else 2080.0


## Cerca de donde baja un helicóptero no hay árboles ni piedras.
static func en_una_bajada(p: Vector2, metros: float) -> bool:
	return p.distance_to(ATERRIZAJE) < metros or p.distance_to(BAJADAS[&"despejar"][1]) < metros or p.distance_to(BAJADAS[&"recuperar"][1]) < metros


## Cómo se llama a los enemigos de ese mapa.
static func enemigo(varios := false) -> String:
	var donde := &"valle" if Principal.campana == null or Principal.en_base else mapa(Principal.campana.operacion)
	return ENEMIGOS[donde][1 if varios else 0]


const ENEMIGOS := {&"valle": ["talibán", "talibanes"], &"selva": ["contrabandista", "contrabandistas"], &"nieve": ["miliciano", "milicianos"]}


## La temperatura de allá: la selva es más caliente que la base y el paso está siempre bajo cero, más todavía de noche.
static func grados(cual: StringName, c: Campana) -> int:
	match mapa(cual):
		&"selva": return c.grados + 9
		&"nieve": return -11 + (c.grados - 14) / 2 - (5 if c.es_noche() else 0)
	return c.grados


## Dónde se recupera la radio y dónde dejan el alijo, en cada mapa.
static func donde_esta_la_radio(cual: StringName) -> Vector3:
	return {&"valle": Vector3(-118.0, 0, 262.0), &"selva": Vector3(Selva.CAMPO.x + 6.0, 0, Selva.CAMPO.y - 6.0), &"nieve": Vector3(Nieve.CAMPO.x + 9.0, 0, Nieve.CAMPO.y - 10.0)}[mapa(cual)]


static func donde_esta_el_alijo(cual: StringName) -> Vector3:
	return {&"valle": Vector3(Mundo.camino(700.0) - 14.0, 0, 700.0), &"selva": Vector3(182.0, 0, 768.0), &"nieve": Vector3(88.0, 0, 1690.0)}[mapa(cual)]


## Dónde baja a recogerte: en el Mirador, salvo en los encargos que tienen su propio sitio.
static func recogida(cual: StringName) -> Vector2:
	return bajada(cual) if clase(cual) == &"caceria" or clase(cual) in Hospital.EN else Recogida.LUGAR


## Cómo se llama a donde te recogen.
static func salida(cual: StringName) -> String:
	if clase(cual) == &"caceria":
		return "sitio donde bajaste"
	if clase(cual) in Hospital.EN:
		return "frente del hospital"
	return "Mirador" if mapa(cual) == &"valle" else "claro de extracción"


## Cambia «talibán» por como se llame en ese mapa.
static func nombrar(texto: String) -> String:
	if enemigo() == "talibán":
		return texto
	return texto.replace("talibanes", enemigo(true)).replace("Talibanes", enemigo(true).capitalize()).replace("TALIBANES", "ENEMIGOS").replace("talibán", enemigo()).replace("Talibán", enemigo().capitalize())


## [cuántos van, cuántos son, qué se cuenta]
static func avance(cual: StringName, juego: Principal) -> Array:
	if juego.encargo != null:
		return juego.encargo.avance()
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
	return roundi(LISTA[cual].pago * 0.35 * a[0] / maxi(1, a[1]) * Dificultad.de("paga"))


## La dificultad sube o baja lo que pagan, menos en el campo de tiro.
static func pago(cual: StringName, juego: Principal) -> int:
	return roundi(_pago(cual, juego) * (Dificultad.de("paga") if LISTA[cual].guardias else 1.0) * (1.15 if juego.campana.personaje == &"mando" else 1.0))


static func _pago(cual: StringName, juego: Principal) -> int:
	var datos: Dictionary = LISTA[cual]
	if datos.por_uno:
		return datos.pago * mini(avance(cual, juego)[0], 10)
	if not cumplida(cual, juego):
		return 0
	if juego.encargo != null:
		return roundi(datos.pago * juego.encargo.parte_del_pago())
	if cual == &"infiltrar":
		return datos.pago if juego.metros_al_jefe >= LEJOS else datos.pago / 2
	return datos.pago / 2 if cual == &"reconocer" and juego.descubierto else datos.pago
