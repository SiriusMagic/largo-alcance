class_name Mando
extends RefCounted
## Dónde va cada botón de la pantalla. Las posiciones son partes del ancho y del alto, para que queden igual en cualquier teléfono,
## y encima van las que tú eliges en AJUSTAR BOTONES.

## x e y: [parte de la pantalla, píxeles que se corre]. Después, ancho, alto y nombre.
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
	&"curar": [[1.0, -96], [0.0, 481], 190, 52, "Médico"],
	&"trato": [[1.0, -96], [0.0, 538], 190, 52, "Dar y pedir"],
}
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


static func centro(id: StringName, a: Rect2) -> Vector2:
	if Ajustes.botones.has(id):
		return a.position + a.size * Vector2(Ajustes.botones[id][0], Ajustes.botones[id][1])
	var s: Array = SITIOS[id]
	return a.position + Vector2(a.size.x * s[0][0] + s[0][1], a.size.y * s[1][0] + s[1][1])


static func caja(id: StringName, pantalla: Vector2, margen: Vector2) -> Rect2:
	var a := area(pantalla, margen)
	var medida := Vector2(SITIOS[id][2], SITIOS[id][3]) * escala(id)
	# Más ancha en los teléfonos largos, donde sobra sitio
	if id in [&"arma_1", &"arma_2"] and escala(id) == 1.0:
		medida.x = clampf(a.size.x * 0.128, 236.0, 300.0)
	var c := centro(id, a)
	var lugar := c - medida * 0.5
	lugar.x = clampf(lugar.x, a.position.x, maxf(a.position.x, a.end.x - medida.x))
	lugar.y = clampf(lugar.y, a.position.y, maxf(a.position.y, a.end.y - medida.y))
	return Rect2(lugar, medida)


static func mover(id: StringName, nuevo: Vector2, pantalla: Vector2, margen: Vector2) -> void:
	var a := area(pantalla, margen)
	var p := (nuevo - a.position) / a.size
	Ajustes.botones[id] = [snappedf(clampf(p.x, 0.0, 1.0), 0.0005), snappedf(clampf(p.y, 0.0, 1.0), 0.0005), escala(id), opacidad(id)]


static func agrandar(id: StringName, cuanto: float, pantalla: Vector2, margen: Vector2) -> void:
	var c := caja(id, pantalla, margen).get_center()
	mover(id, c, pantalla, margen)
	Ajustes.botones[id][2] = clampf(snappedf(Ajustes.botones[id][2] + cuanto, 0.05), MENOR, MAYOR)
