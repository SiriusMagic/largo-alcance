class_name Mando
extends RefCounted
## Dónde va cada botón de la pantalla. Las posiciones son partes del ancho y del alto, para que queden igual en cualquier teléfono,
## y encima van las que tú eliges en AJUSTAR BOTONES.

## La clásica. x e y: [parte de la pantalla, píxeles que se corre]. Después, ancho, alto y nombre.
const SITIOS := {
	&"ajustes": [[0.0, 84], [0.0, 23], 168, 46, "Ajustes"],
	&"escuadra": [[0.0, 145], [0.0, 164], 290, 224, "Escuadra"],
	&"radio": [[0.0, 97], [0.0, 309], 194, 54, "Radio"],
	&"energia": [[0.0, 247], [0.0, 309], 86, 54, "Energía"],
	&"cuerpo": [[0.0, 145], [0.0, 369], 290, 54, "Oído y pulso"],
	&"senas": [[0.06, 0], [0.485, 0], 94, 94, "Señas a la escuadra"],
	&"saltar": [[0.20, 0], [0.18, 0], 134, 134, "Saltar"],
	&"fuego_izq": [[0.31, 0], [0.13, 0], 176, 176, "Disparo izquierdo"],
	&"mira": [[0.25, 0], [0.39, 0], 206, 206, "Mira"],
	&"aire": [[0.336, 0], [0.41, 0], 96, 96, "Aguantar aire"],
	&"pistola": [[0.06, 0], [0.58, 0], 92, 92, "Pistola"],
	&"persona": [[0.12, 8], [0.585, 0], 118, 52, "1ª / 3ª persona"],
	&"palanca": [[0.0, 210], [1.0, -188], 250, 250, "Joystick"],
	&"inclinar_izq": [[0.19, 12], [0.64, 0], 100, 64, "Inclinarse a la izquierda"],
	&"inclinar_der": [[0.255, 8], [0.64, 0], 100, 64, "Inclinarse a la derecha"],
	&"mochila": [[0.248, 0], [0.885, 0], 136, 136, "Mochila"],
	&"equipo": [[0.248, 150], [0.885, 0], 152, 136, "Chaleco, cargadores y granadas"],
	&"rapido": [[0.402, 0], [0.88, 0], 108, 138, "Uso rápido"],
	&"vida": [[0.50, 0], [0.925, 0], 246, 62, "Vida y placas"],
	&"arma_1": [[0.632, 0], [0.057, 0], 240, 114, "Arma 1"],
	&"arma_2": [[0.632, 0], [0.057, 122], 240, 114, "Arma 2"],
	&"botiquin": [[0.73, 0], [0.08, 0], 92, 92, "Botiquín"],
	&"reloj": [[1.0, -140], [0.0, 23], 262, 46, "Reloj, batería y señal"],
	&"minimapa": [[1.0, -140], [0.0, 212], 262, 324, "Mapa"],
	&"fuego": [[0.78, 0], [0.33, 0], 212, 212, "Disparo derecho"],
	&"granada": [[0.845, 0], [0.505, 0], 100, 100, "Granada"],
	&"bengala": [[0.785, 0], [0.520, 0], 84, 84, "Bengala"],
	&"recargar_valle": [[0.74, 0], [0.60, 0], 98, 98, "Recargar"],
	&"municion": [[0.645, 0], [0.925, 0], 262, 62, "Arma en la mano"],
	&"selector": [[0.645, 0], [0.925, -58], 262, 44, "Modo de disparo o vaina"],
	&"telemetro": [[0.895, 0], [0.665, 0], 120, 120, "Telémetro"],
	&"agacharse": [[0.82, 0], [0.80, 0], 114, 114, "Agacharse"],
	&"acostarse": [[0.92, 0], [0.88, 0], 114, 114, "Acostarse"],
	&"mirar": [[0.755, 0], [0.90, 0], 86, 86, "Mirar alrededor"],
	&"laser": [[0.80, 0], [0.655, 0], 86, 86, "Láser"],
	&"gafas": [[1.0, -96], [0.0, 424], 190, 52, "Nocturna"],
	&"dron": [[1.0, -96], [0.0, 595], 190, 52, "Dron"],
	&"curar": [[1.0, -96], [0.0, 481], 190, 52, "Médico"],
	&"trato": [[1.0, -96], [0.0, 538], 190, 52, "Dar y pedir"],
	&"placas": [[0.895, 0], [0.55, 0], 92, 92, "Placas"],
	&"jeringa": [[0.69, 0], [0.60, 0], 84, 84, "Inyector"],
	&"cambiar": [[0.135, 0], [0.50, 0], 84, 84, "Cambiar de arma"],
}
## La nueva: botones grandes y casi transparentes arriba a los dos lados, para jugar con cuatro dedos. Centro, ancho y alto en una pantalla
## de 2400 por 1080; en las demás se estira igual que la pantalla. No mira los márgenes: es para los dedos, no para leer.
const NUEVA := {
	&"agacharse": [193, 186, 317, 317], &"saltar": [522, 252, 270, 270], &"recargar_valle": [764, 135, 232, 232], &"mira": [629, 559, 316, 316], &"palanca": [650, 843, 250, 250],
	&"aire": [862, 600, 100, 100], &"fuego": [1859, 303, 316, 316], &"acostarse": [1999, 527, 205, 205], &"placas": [1815, 592, 146, 146], &"cambiar": [2235, 500, 200, 200],
	&"granada": [1650, 140, 140, 140], &"jeringa": [1622, 306, 128, 128], &"botiquin": [1622, 452, 100, 100], &"ajustes": [2160, 651, 56, 56],
	&"telemetro": [1990, 745, 124, 124], &"laser": [1855, 745, 84, 84], &"bengala": [1750, 735, 84, 84], &"mirar": [1990, 880, 86, 86],
	&"reloj": [2205, 32, 262, 46], &"minimapa": [2205, 222, 262, 324], &"gafas": [2240, 735, 190, 52], &"curar": [2240, 795, 190, 52], &"trato": [2240, 855, 190, 52], &"dron": [2288, 915, 184, 52],
	&"escuadra": [180, 474, 290, 224], &"senas": [398, 470, 94, 94], &"persona": [411, 612, 114, 50], &"radio": [132, 625, 194, 54], &"energia": [282, 625, 86, 54], &"cuerpo": [180, 690, 290, 54],
	&"inclinar_izq": [400, 830, 100, 64], &"inclinar_der": [400, 905, 100, 64], &"mochila": [880, 985, 126, 126], &"equipo": [1025, 985, 146, 126], &"vida": [1245, 1022, 246, 62],
	&"rapido": [1430, 985, 104, 126], &"municion": [1625, 1022, 262, 62], &"selector": [1625, 962, 262, 44], &"arma_1": [1452, 64, 236, 110], &"arma_2": [1452, 184, 236, 110],
	&"fuego_izq": [400, 740, 130, 130], &"pistola": [2140, 960, 92, 92],
}
const LIENZO := Vector2(2400, 1080)
## Los que en la nueva vienen escondidos: el editor los muestra.
const ESCONDIDOS: Array = [&"fuego_izq", &"pistola"]
## Los que se tocan como círculo, aunque su caja sea cuadrada.
const REDONDOS: Array[StringName] = [&"agacharse", &"saltar", &"recargar_valle", &"mira", &"aire", &"fuego", &"fuego_izq", &"acostarse", &"placas", &"cambiar", &"granada", &"jeringa", &"botiquin", &"telemetro", &"laser",
	&"bengala", &"mirar", &"senas", &"pistola", &"marcar", &"medir"]
const MENOR := 0.6
const MAYOR := 1.8


## Lo que se puede tocar sin caer en la cámara ni en las esquinas redondas.
static func area(pantalla: Vector2, margen: Vector2) -> Rect2:
	return Rect2(margen.x - 36, margen.y - 22, pantalla.x - 2.0 * (margen.x - 36), pantalla.y - 2.0 * (margen.y - 22))


static func escala(id: StringName) -> float:
	return Ajustes.botones[id][2] if Ajustes.botones.has(id) else 1.0


## De 0,2 a 1. Lo guardado antes de la 0.18.0 no la trae: es 1.
static func opacidad(id: StringName) -> float:
	return Ajustes.botones[id][3] if Ajustes.botones.has(id) and Ajustes.botones[id].size() > 3 else 1.0


static func aclarar(id: StringName, cuanto: float, pantalla: Vector2, margen: Vector2) -> void:
	var c := caja(id, pantalla, margen).get_center()
	mover(id, c, pantalla, margen)
	Ajustes.botones[id][3] = clampf(snappedf(Ajustes.botones[id][3] + cuanto, 0.1), 0.2, 1.0)


## Con la nueva puesta, las cajas salen de ella; con la clásica, de SITIOS.
static func es_nueva() -> bool:
	return Ajustes.distribucion == 0


## En pantallas menos alargadas todo se achica un poco para que no choque.
static func achica(pantalla: Vector2) -> float:
	return clampf(pantalla.x / pantalla.y / 2.222, 0.74, 1.0)


static func centro(id: StringName, a: Rect2) -> Vector2:
	if Ajustes.botones.has(id):
		return a.position + a.size * Vector2(Ajustes.botones[id][0], Ajustes.botones[id][1])
	var s: Array = SITIOS[id]
	return a.position + Vector2(a.size.x * s[0][0] + s[0][1], a.size.y * s[1][0] + s[1][1])


static func caja(id: StringName, pantalla: Vector2, margen: Vector2) -> Rect2:
	var a := area(pantalla, margen)
	if es_nueva():
		return caja_nueva(id, pantalla, a)
	var medida := Vector2(SITIOS[id][2], SITIOS[id][3]) * escala(id)
	# Más ancha en los teléfonos largos, donde sobra sitio
	if id in [&"arma_1", &"arma_2"] and escala(id) == 1.0:
		medida.x = clampf(a.size.x * 0.128, 236.0, 300.0)
	var c := centro(id, a)
	var lugar := c - medida * 0.5
	lugar.x = clampf(lugar.x, a.position.x, maxf(a.position.x, a.end.x - medida.x))
	lugar.y = clampf(lugar.y, a.position.y, maxf(a.position.y, a.end.y - medida.y))
	return Rect2(lugar, medida)


## Si dos botones se pisan de verdad: los redondos cuentan como círculos.
static func chocan(ida: StringName, a: Rect2, idb: StringName, b: Rect2) -> bool:
	if not a.intersects(b):
		return false
	var ra := ida in REDONDOS or ida == &"palanca"
	var rb := idb in REDONDOS or idb == &"palanca"
	if ra and rb:
		return a.get_center().distance_to(b.get_center()) < (a.size.x + b.size.x) * 0.5 - 3.0
	if ra or rb:
		var c := (a if ra else b).get_center()
		var caja := b if ra else a
		return c.distance_to(c.clamp(caja.position, caja.end)) < (a if ra else b).size.x * 0.5 - 3.0
	return a.grow(-1.5).intersects(b)


static func caja_nueva(id: StringName, pantalla: Vector2, a := Rect2()) -> Rect2:
	var s: Array = NUEVA[id]
	var medida := Vector2(s[2], s[3]) * escala(id) * achica(pantalla)
	var c := Vector2(s[0], s[1]) / LIENZO * pantalla
	if Ajustes.botones.has(id) and a.has_area():
		c = a.position + a.size * Vector2(Ajustes.botones[id][0], Ajustes.botones[id][1])
	var lugar := c - medida * 0.5
	lugar.x = clampf(lugar.x, 4.0, maxf(4.0, pantalla.x - 4.0 - medida.x))
	lugar.y = clampf(lugar.y, 4.0, maxf(4.0, pantalla.y - 4.0 - medida.y))
	return Rect2(lugar, medida)


static func mover(id: StringName, nuevo: Vector2, pantalla: Vector2, margen: Vector2) -> void:
	var a := area(pantalla, margen)
	var p := (nuevo - a.position) / a.size
	Ajustes.botones[id] = [snappedf(clampf(p.x, -0.1, 1.1), 0.0005), snappedf(clampf(p.y, -0.1, 1.1), 0.0005), escala(id), opacidad(id)]


static func agrandar(id: StringName, cuanto: float, pantalla: Vector2, margen: Vector2) -> void:
	var c := caja(id, pantalla, margen).get_center()
	mover(id, c, pantalla, margen)
	Ajustes.botones[id][2] = clampf(snappedf(Ajustes.botones[id][2] + cuanto, 0.05), MENOR, MAYOR)
