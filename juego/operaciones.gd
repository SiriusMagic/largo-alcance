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
	&"escombros": {"nombre": "Valle de los Escombros", "meta": 10, "clase": &"despejar", "tipo": "Francotirador y sigilo", "guardias": true, "pago": 14500, "por_uno": false, "gente": "30 talibanes", "hora": 390, "cielo": Clima.Cielo.DESPEJADO, "sopla": 1.3,
		"texto": "Sales al alba. El helicóptero te deja a 2 km de un caserío en ruinas. Abate a diez talibanes desde los muros rotos de alrededor, metido en la sombra, y vuelve al Mirador. Si te descubren, paga el 70 %."},
	&"selva_rio": {"nombre": "Río negro", "meta": 10, "mapa": &"selva", "clase": &"despejar", "tipo": "Interdicción en la selva", "guardias": true, "pago": 14500, "por_uno": false,
		"texto": "Amazonas. El helicóptero te deja en un claro a 2 km. Abate a diez contrabandistas del campamento y del muelle. Los verás recién a 300 m: ve a cubierto entre los helechos."},
	&"selva_pista": {"nombre": "Pista perdida", "mapa": &"selva", "clase": &"recuperar", "tipo": "Recuperación en la selva", "guardias": true, "pago": 11000, "por_uno": false,
		"texto": "Amazonas. El helicóptero te deja en un claro a 2 km. La mochila con la radio de un equipo caído está en el campamento junto al río. Entra, tómala y sal sin ruido."},
	&"nieve_puesto": {"nombre": "Paso helado", "meta": 10, "mapa": &"nieve", "clase": &"despejar", "tipo": "Interdicción en la nieve", "guardias": true, "pago": 16000, "por_uno": false,
		"texto": "El helicóptero te deja a 2 km. Abate a diez milicianos del puesto del lago helado. Hace bajo cero: lleva ropa térmica y extiende la manta para tirar acostado."},
	&"nieve_radio": {"nombre": "Última señal", "mapa": &"nieve", "clase": &"recuperar", "tipo": "Recuperación en la nieve", "guardias": true, "pago": 12500, "por_uno": false,
		"texto": "El helicóptero te deja a 2 km. La radio de un equipo perdido está en el puesto, al otro lado del lago helado. Tráela al claro. Cuidado: dejas huellas."},
	&"infiltrar": {"nombre": "Luna baja", "tipo": "Infiltración nocturna", "guardias": true, "pago": 18000, "por_uno": false, "noche": true, "hora": 1380,
		"texto": "El helicóptero te deja a 2 km. Busca desde dónde verlo, abate al jefe junto a la fogata y vuelve al Mirador para llamar al helicóptero. Si tiras a menos de 1500 m, paga la mitad."},
	&"caceria": {"nombre": "Cacería", "tipo": "Buscar a una persona", "guardias": true, "pago": 50000, "por_uno": false, "gente": "200 hombres, de 20 en 20",
		"texto": "Un jefe de Al Qaeda duerme en el valle. Te dejan a 2 km: acércate a 1 km y abátelo. Si te ven pastores, tú decides qué hacer con ellos. Después, corre."},
	&"buscado": {"nombre": "El hombre de la foto", "clase": &"identificar", "tipo": "Identificar a un hombre", "guardias": true, "pago": 15000, "por_uno": false, "gente": "5 talibanes, entre civiles", "hora": 570, "cielo": Clima.Cielo.DESPEJADO,
		"texto": "Empiezas en un cuarto en ruinas frente a la aldea, con tu observador. Zarif Kandor sale y entra de las casas, y hay hombres que se le parecen. Compáralos con la foto de la repisa y sostén la mira 2 s en uno: el observador confirma o descarta. Si le das a otro, el buscado corre. Si le das a un civil, la misión falla."},
	&"finca": {"nombre": "La finca de Quimera", "mapa": &"selva", "clase": &"identificar", "tipo": "Identificar a un hombre", "guardias": true, "pago": 18000, "por_uno": false, "gente": "6 hombres armados, entre civiles", "hora": 540, "cielo": Clima.Cielo.DESPEJADO,
		"texto": "Amazonas. Empiezas en una loma, con tu observador, a 570 m de la finca de la banda Los Faros. Su jefe, Baltasar Quimera, sale cada 15 a 20 s. Compara con la foto y sostén la mira 2 s en uno: el observador confirma o descarta. Si fallas, la escolta echa humo y él huye en camioneta. Si le das a un civil, la misión falla."},
	&"duelo": {"nombre": "Contra-francotirador", "clase": &"duelo", "tipo": "Duelo a larga distancia", "guardias": true, "pago": 18000, "por_uno": false, "gente": "1 francotirador", "hora": 990, "cielo": Clima.Cielo.DESPEJADO,
		"texto": "Un francotirador te espera en la ladera de enfrente, de 1 500 a 2 300 m. No hay marcas: brilla su lente antes de tirar, su tiro levanta polvo y el estampido llega después del golpe, un segundo por cada 600 m. Tu observador solo dice por qué lado. Él se cambia de piedra tras uno o dos tiros. Si te quedas quieto, cada bala te cae más cerca: hay otro muro a tu izquierda."},
	&"orilla": {"nombre": "La casa de la orilla", "mapa": &"selva", "tipo": "Infiltración por el agua", "guardias": true, "pago": 18000, "por_uno": false, "noche": true, "gente": "10 hombres armados y un cocinero", "hora": 90, "cielo": Clima.Cielo.DESPEJADO,
		"texto": "Amazonas, 1:30 de la mañana, solo. Llegas nadando a la casa de Dámaso Quillabrava, el del sombrero y el puro. Búscalo detrás del vidrio con la mira térmica y dale de un tiro con silenciador. Si te sumerges antes de 1,5 s, buscan en la orilla y no dan la alarma. Tu bote espera río abajo. Si te descubren, paga el 60 %. Si le das al cocinero, la misión falla."},
	&"territorio": {"nombre": "Territorio abierto", "tipo": "Mundo abierto", "guardias": true, "pago": 5000, "por_uno": true, "por": "puesto", "gente": "125 talibanes en 10 puestos",
		"texto": "Dos kilómetros y medio de lado, sin cortes. Diez puestos y las patrullas de los caminos: ve a pie o repara una camioneta, y empieza por donde quieras. Cobras por cada puesto que limpias. Con uno ya puedes irte, desde cualquiera de los cinco claros. Los que limpias siguen limpios en la próxima salida; con los diez, vuelven. Toca el minimapa para abrir la tableta: contratos, destinos y seis vivacs. En el resumen de salida eliges si bajas en helicóptero, en paracaídas o con traje ardilla."},
	&"protector": {"nombre": "Protector", "tipo": "Defender un hospital", "guardias": true, "pago": 160000, "por_uno": false, "gente": "800 hombres, 20 a la vez",
		"texto": "Aguanta un día en un hospital de tres pisos y de noche saca a los 12 civiles del segundo. Van todos los tuyos, y puedes guardar a la mitad."},
}
## La salida de noche: dónde te deja el helicóptero, dónde está el jefe y desde dónde se lo ve a 2 km.
const ATERRIZAJE := Vector2(-48, 572)
const JEFE := Vector2(50, -1440)
const PUNTO_DE_TIRO := Vector2(-195, 540)
const CASERIO := Vector2(222, 131.6)   ## el centro de los Escombros: a 2 km justos de la misma bajada que Camino libre
const LEJOS := 1500.0              ## metros desde los que paga completo
## De día y en la selva también te deja a 2 km justos: [clase o encargo] -> [objetivo, dónde baja, hasta dónde se puede adelantar el tiempo]
const BAJADAS := {
	&"reconocer": [Vector2(-190, 120), Vector2(-40, 2114.4), 1130.0],
	&"despejar": [Vector2(-190, 120), Vector2(-40, 2114.4), 1130.0],
	&"escombros": [CASERIO, Vector2(-40, 2114.4), 990.0],
	&"recuperar": [Vector2(-118, 262), Vector2(-38, 2260.4), 990.0],
	&"infiltrar": [JEFE, ATERRIZAJE, 2080.0],
	&"caceria": [Caceria.CAMPAMENTO, ATERRIZAJE, 1580.0],
	&"protector": [Hospital.LUGAR, Protector.LZ, 99999.0],
	&"buscado": [Identificar.ALDEA, Identificar.PUESTO_DEL_VALLE, 99999.0],
	&"finca": [Selva.FINCA, Selva.POSTE, 99999.0],
	&"duelo": [Duelo.FRENTE, Duelo.PUESTO, 99999.0],
	&"orilla": [Selva.QUINTA, Selva.LLEGADA, 110.0],
	&"selva_rio": [Selva.CAMPO, Selva.BAJADA, 720.0],
	&"selva_pista": [Selva.CAMPO, Selva.BAJADA, 720.0],
	&"nieve_puesto": [Nieve.CAMPO, Nieve.BAJADA, 980.0],
	&"nieve_radio": [Nieve.CAMPO, Nieve.BAJADA, 980.0],
	&"territorio": [Vector2(-260, 520), Vector2(-420, 1010), 170.0],
}
## Dónde está cada una en el mapa del mundo: [latitud norte, longitud este, desde qué distancia se suele tirar, qué conviene saber]
const LUGARES := {
	&"practica": [35.05, 69.25, "400 – 2000 m", "Sin enemigos: cinco placas para probar rifle y mira."],
	&"reconocer": [34.90, 71.15, "600 – 1500 m", "Se cumple con el láser, sin tirar un solo tiro."],
	&"recuperar": [33.25, 70.05, "300 – 900 m", "Hay que entrar hasta la aldea: mejor con poca luz."],
	&"despejar": [31.61, 65.71, "600 – 1500 m", "Aldea y camino a la vista desde las lomas del sur."],
	&"escombros": [33.9391, 67.7100, "400 – 950 m", "Posiciones elevadas con muros en ruinas disponibles."],
	&"infiltrar": [32.37, 62.11, "1500 – 2000 m", "A menos de 1500 m paga la mitad. Lleva visión nocturna."],
	&"caceria": [32.35, 68.55, "600 – 1000 m", "Pastores cerca del campamento. Después, a correr."],
	&"buscado": [34.62, 65.05, "370 – 600 m", "Sin gorra, barba larga canosa, chaqueta oscura abierta y un escolta."],
	&"duelo": [34.95, 62.95, "1 500 – 2 300 m", "Destello, polvo, golpe y estampido. No tires dos veces desde el mismo muro."],
	&"territorio": [32.95, 66.40, "300 – 1750 m", "Mucho terreno: lleva agua, comida y munición de sobra."],
	&"finca": [-9.40, -64.30, "540 – 620 m", "Sin sombrero, perilla canosa, camisa oscura abierta, radio y dos escoltas."],
	&"orilla": [-3.45, -58.90, "40 – 80 m", "Mira térmica y silenciador. Pégate a la otra orilla: la luz del muelle llega al agua."],
	&"protector": [36.71, 67.11, "20 – 400 m", "Oleadas de hombres contra el hospital, de día y de noche."],
	&"nieve_puesto": [37.02, 73.35, "300 – 900 m", "Bajo cero. Hay muros en ruinas frente al lago."],
	&"nieve_radio": [36.45, 71.45, "300 – 900 m", "Dejas huellas en la nieve: pueden seguirte."],
	&"selva_rio": [-1.95, -61.45, "40 – 300 m", "Selva cerrada: los verás recién a 300 m."],
	&"selva_pista": [-5.60, -67.10, "40 – 300 m", "Campamento junto al río. Entra y sal sin ruido."],
}
const SECTORES := {&"asia": "AFGANISTÁN", &"sur": "SUDAMÉRICA"}
const PRIMERA := {&"asia": &"escombros", &"sur": &"selva_rio"}
const RADIO_SALIDA := 80.0          ## metros alrededor del Mirador donde se llama al helicóptero


## Los encargos que cambiaron de nombre o se juntaron con otro: las partidas viejas los traen con el de antes.
const ANTES := {&"hospital_noche": &"protector"}

static func de_ahora(id: StringName) -> StringName:
	return ANTES.get(id, id)


## Cómo se cumple: los de la selva copian a los del valle.
static func clase(cual: StringName) -> StringName:
	return LISTA[cual].get("clase", cual)


static func mapa(cual: StringName) -> StringName:
	return LISTA[cual].get("mapa", &"valle")


## Qué terreno se arma: la finca es otra cara del mapa de la selva.
static func terreno(cual: StringName) -> StringName:
	if clase(cual) == &"orilla":
		return &"ribera"
	if clase(cual) == &"territorio":
		return &"abierto"
	return &"finca" if clase(cual) == &"identificar" and mapa(cual) == &"selva" else mapa(cual)


## De qué lado del mapa del mundo está.
static func sector(cual: StringName) -> StringName:
	return &"sur" if mapa(cual) == &"selva" else &"asia"


## La latitud y la longitud como se leen: 33.9391° N, 67.7100° E
static func coordenadas(cual: StringName) -> String:
	var l: Array = LUGARES[cual]
	return "%.4f° %s, %.4f° %s" % [absf(l[0]), "N" if l[0] >= 0.0 else "S", absf(l[1]), "E" if l[1] >= 0.0 else "O"]


## A qué hora se baja: en unas, siempre a la misma; en el resto, veinte minutos después de salir de la base.
static func minutos(cual: StringName, c: Campana) -> int:
	return LISTA[cual].hora if LISTA[cual].has("hora") else (c.minutos + 20) % 1440


static func momento(m: int) -> String:
	for par: Array in [[300, "Noche"], [420, "Alba"], [690, "Mañana"], [840, "Mediodía"], [1080, "Tarde"], [1170, "Ocaso"]]:
		if m < (par[0] as int):
			return par[1]
	return "Noche"


## El tiempo con el que se empieza. Es el mismo que dice el informe.
static func cielo(cual: StringName, c: Campana) -> Clima.Cielo:
	if LISTA[cual].has("cielo"):
		return LISTA[cual].cielo
	if mapa(cual) == &"nieve":
		return Clima.Cielo.NEVADA if c.lluvia else Clima.Cielo.DESPEJADO
	return Clima.Cielo.LLUVIA if c.lluvia else Clima.Cielo.NUBLADO


## Metros por segundo del aire con el que se empieza.
static func sopla(cual: StringName, c: Campana) -> float:
	return (Clima.DATOS[cielo(cual, c)][0] as float) * (LISTA[cual].get("sopla", 1.0) as float)


static func gente(cual: StringName) -> String:
	if not LISTA[cual].guardias:
		return "Sin enemigos"
	return LISTA[cual].get("gente", {&"selva": "30 contrabandistas", &"nieve": "32 milicianos"}.get(mapa(cual), "50 talibanes"))


## Dónde está lo que se busca y dónde te deja el helicóptero.
static func objetivo(cual: StringName) -> Vector2:
	if Abierto.puesto and terreno(cual) == &"abierto":
		return Abierto.destino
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
	if clase(cual) == &"identificar" and mapa(cual) == &"valle":
		return Identificar.RECOGIDA_DEL_VALLE
	if clase(cual) == &"duelo":
		return Duelo.RECOGIDA
	if clase(cual) == &"orilla":
		return Selva.BOTE
	if terreno(cual) == &"abierto":
		return Abierto.recoge
	return bajada(cual) if clase(cual) == &"caceria" or clase(cual) in Hospital.EN else Recogida.LUGAR


## Cómo se llama a donde te recogen.
static func salida(cual: StringName) -> String:
	if clase(cual) == &"caceria":
		return "sitio donde bajaste"
	if clase(cual) in Hospital.EN:
		return "frente del hospital"
	if clase(cual) == &"orilla":
		return "bote"
	if terreno(cual) == &"abierto":
		return "claro más cercano"
	if clase(cual) in [&"identificar", &"duelo"]:
		return "claro detrás de tu puesto"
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
	if juego.encargo != null and juego.encargo.basta():
		return true
	return a[1] > 0 and a[0] >= a[1]


## Salir con el rescate urgente: tres cuartos si ya habías cumplido y, si abortas, una parte de lo que llevabas hecho.
static func pago_urgente(cual: StringName, juego: Principal) -> int:
	if cumplida(cual, juego):
		return roundi(pago(cual, juego) * 0.75)
	if juego.encargo != null and juego.encargo.cobra() >= 0:
		return roundi(pago(cual, juego) * 0.35)
	var a := avance(cual, juego)
	return roundi(LISTA[cual].pago * 0.35 * a[0] / maxi(1, a[1]) * Dificultad.de("paga"))


## La dificultad sube o baja lo que pagan, menos en el campo de tiro.
static func pago(cual: StringName, juego: Principal) -> int:
	return roundi(_pago(cual, juego) * (Dificultad.de("paga") if LISTA[cual].guardias else 1.0) * (1.15 if juego.campana.personaje == &"mando" else 1.0))


static func _pago(cual: StringName, juego: Principal) -> int:
	var datos: Dictionary = LISTA[cual]
	if juego.encargo != null and juego.encargo.cobra() >= 0:
		return juego.encargo.cobra()
	if datos.por_uno:
		return datos.pago * mini(avance(cual, juego)[0], 10)
	if not cumplida(cual, juego):
		return 0
	if juego.encargo != null:
		return roundi(datos.pago * juego.encargo.parte_del_pago())
	if cual == &"infiltrar":
		return datos.pago if juego.metros_al_jefe >= LEJOS else datos.pago / 2
	if cual == &"escombros" and juego.descubierto:
		return roundi(datos.pago * 0.7)
	return datos.pago / 2 if cual == &"reconocer" and juego.descubierto else datos.pago
