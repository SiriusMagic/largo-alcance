class_name Blindaje
extends RefCounted
## Qué parte del cuerpo cubre cada chaleco y con qué nivel, cuántas placas sostiene, y cuánto entra en cada mochila.

## Cuánto para la tela según su nivel, de 0 a 6. Las placas van aparte y paran más.
const PARA := [0.0, 0.10, 0.15, 0.25, 0.36, 0.45, 0.55]

const ZONAS := [&"cuello", &"pecho", &"estomago", &"brazo_alto", &"brazo_bajo", &"piernas"]
const NOMBRE := {&"cuello": "CUELLO", &"pecho": "PECHO", &"estomago": "ESTÓMAGO", &"brazo_alto": "HOMBROS", &"brazo_bajo": "ANTEBRAZOS", &"piernas": "PIERNAS"}
## chaleco -> [nivel de cada zona, en el orden de arriba]
const NIVELES := {
	&"chaleco": [0, 2, 2, 0, 0, 0], &"chaleco_ligero": [0, 0, 0, 0, 0, 0], &"chaleco_pesado": [2, 5, 5, 2, 0, 0],
	&"pechera_cuatro": [0, 0, 0, 0, 0, 0], &"pechera_alforjas": [0, 0, 0, 0, 0, 0],
	&"blindado_oculto": [0, 1, 1, 0, 0, 0], &"blindado_liso": [2, 4, 4, 0, 0, 0], &"blindado_asalto": [4, 6, 6, 4, 0, 0],
	&"porta_minimo": [0, 1, 0, 0, 0, 0], &"porta_cuatro": [0, 3, 3, 0, 0, 0], &"blindado_mangas": [3, 4, 4, 4, 3, 0],
	&"blindado_completo": [4, 5, 5, 4, 3, 4], &"blindado_explosivos": [6, 6, 6, 5, 5, 5]}
const PLACAS := {&"pechera_cuatro": 0, &"pechera_alforjas": 0, &"porta_cuatro": 4, &"blindado_completo": 4, &"blindado_explosivos": 4}
## Los nuevos usan el cuerpo de uno que ya está en el modelo, más sus propias piezas
const CUERPO := {&"porta_minimo": &"chaleco_ligero", &"porta_cuatro": &"chaleco", &"blindado_mangas": &"blindado_asalto", &"blindado_completo": &"blindado_asalto", &"blindado_explosivos": &"blindado_liso"}

## Cuánto entra: [clave, nombre, dibujo, medida de una de esas cosas]. En cualquier hueco va cualquier cosa; cada fila es si la llenas solo de eso.
const CARGA: Array = [[&"general", "Espacio, en celdas", "maletin", Vector2i(1, 1)], [&"arma", "Armas largas", "rifle", Vector2i(7, 2)], [&"blindaje", "Chalecos de repuesto", "chaleco", Vector2i(3, 3)], [&"cargador", "Cargadores de fusil", "cargador", Vector2i(1, 2)],
	[&"placas", "Placas", "placa", Vector2i(2, 2)], [&"arrojadizos", "Granadas o bengalas", "granada", Vector2i(1, 1)], [&"medicina", "Botiquines", "cruz", Vector2i(2, 2)], [&"comida", "Raciones y comida", "botella", Vector2i(1, 2)], [&"kilos", "Peso que aguantas, en kg", "mochila", Vector2i.ZERO]]


static func placas(chaleco: StringName) -> int:
	return 0 if chaleco == &"" else PLACAS.get(chaleco, 2)


static func nivel(chaleco: StringName, zona: StringName) -> int:
	return NIVELES.get(chaleco, [0, 0, 0, 0, 0, 0])[ZONAS.find(zona)]


static func modelo(chaleco: StringName) -> StringName:
	return CUERPO.get(chaleco, chaleco)


## La zona de la vida, dicha como zona de blindaje. El brazo y la cabeza se reparten al azar.
static func de_vida(zona: StringName, azar := randf()) -> StringName:
	match zona:
		&"torax": return &"pecho"
		&"estomago": return &"estomago"
		&"brazo_izq", &"brazo_der": return &"brazo_alto" if azar < 0.55 else &"brazo_bajo"
		&"pierna_izq", &"pierna_der": return &"piernas"
	return &"cabeza" if azar < 0.65 else &"cuello"


## Cuántas cosas de esa medida entran en un rectángulo, puestas todas igual.
static func entran(sitio: Vector2i, cosa: Vector2i) -> int:
	return maxi((sitio.x / cosa.x) * (sitio.y / cosa.y), (sitio.x / cosa.y) * (sitio.y / cosa.x))


## Cuánto entra de cada cosa: [lo tuyo sin mochila, lo que suma esa mochila].
static func capacidad(inv: Inventario, mochila: StringName) -> Dictionary:
	var c := {}
	var suyos: Array[Vector2i] = [Vector2i(inv.bolsillos.ancho, inv.bolsillos.alto)]
	for b: Array in inv.chaleco.bloques:
		suyos.append((b[0] as Rect2i).size)
	if inv.chaleco.bloques.is_empty() and inv.chaleco.ancho * inv.chaleco.alto > 0:
		suyos.append(Vector2i(inv.chaleco.ancho, inv.chaleco.alto))
	for k: Array in CARGA:
		if k[0] == &"kilos":
			var suma: float = Inventario.LIMITE if mochila == &"" else Objeto.CATALOGO[mochila].limite
			c[k[0]] = [roundi(Inventario.LIMITE), roundi(suma - Inventario.LIMITE)]
			continue
		var tuyo := 0
		for m in suyos:
			tuyo += entran(m, k[3])
		c[k[0]] = [tuyo, 0 if mochila == &"" else entran(Objeto.CATALOGO[mochila].bolsas, k[3])]
	return c


static func color(n: int) -> Color:
	return Color("55606a") if n <= 0 else Color("4d7f96").lerp(Color("7fe0ff"), (n - 1) / 5.0)


## El dibujo del cuerpo con lo que protege. `alto` es de la coronilla a los pies.
static func dibujar(d: CanvasItem, c: Vector2, alto: float, niveles: Array, cabeza := 0) -> void:
	var u := alto / 100.0
	var formas: Array = [
		[-1, [Vector2(0, -50), Vector2(4.4, -48.6), Vector2(5.9, -44), Vector2(5.2, -39), Vector2(3.2, -36), Vector2(0, -35.4)]],
		[0, [Vector2(0, -35.0), Vector2(3.4, -35.4), Vector2(3.8, -32.6), Vector2(8.4, -30.4), Vector2(0, -28.8)]],
		[1, [Vector2(0, -28.2), Vector2(8.8, -29.8), Vector2(12.2, -28.0), Vector2(12.2, -18), Vector2(10.6, -12.4), Vector2(0, -11.6)]],
		[2, [Vector2(0, -11.0), Vector2(10.5, -11.8), Vector2(9.6, -4), Vector2(10.6, 4.4), Vector2(0, 5.6)]],
		[3, [Vector2(12.8, -27.8), Vector2(16.4, -25.6), Vector2(17.8, -20), Vector2(19.0, -11.6), Vector2(14.8, -10.2), Vector2(12.9, -18)]],
		[4, [Vector2(19.2, -11.0), Vector2(21.8, 1.4), Vector2(23.6, 7), Vector2(21.8, 10.4), Vector2(19.0, 7.4), Vector2(17.2, 0), Vector2(15.0, -9.6)]],
		[5, [Vector2(0.7, 6.2), Vector2(10.6, 5.0), Vector2(10.6, 19), Vector2(8.7, 29), Vector2(8.5, 42), Vector2(10.2, 48.6), Vector2(3.8, 50), Vector2(3.9, 42), Vector2(3.0, 30)]]]
	for forma: Array in formas:
		var n: int = cabeza if forma[0] < 0 else niveles[forma[0]]
		var tinte := color(n)
		for lado: float in [-1.0, 1.0]:
			var p := PackedVector2Array()
			for q: Vector2 in forma[1]:
				p.append(c + Vector2(q.x * lado, q.y) * u)
			d.draw_colored_polygon(p, Color(tinte, 0.78 if n > 0 else 0.42))
			if n > 0:
				p.append(p[0])
				d.draw_polyline(p, Color(tinte.lightened(0.25), 0.8), u * 0.35, true)


## Lo que se le agrega al modelo de base. `m` es del torso: Y arriba, el frente a -Z.
static func piezas(m: Molde, cual: StringName, tela: Material, bolsa: Material) -> void:
	var correa := Colores.tela(Color("33332a"))
	match cual:
		&"porta_cuatro":
			# Las dos placas de los costados, en su funda
			for lado: float in [-1.0, 1.0]:
				m.poner(Molde.bloque(Vector3(0.036, 0.190, 0.185), 6.0), tela, Transform3D(Basis(), Vector3(lado * 0.205, 0.265, 0.0)))
				for y: float in [0.215, 0.265, 0.315]:
					m.poner(Molde.bloque(Vector3(0.040, 0.016, 0.190), 5.0), correa, Transform3D(Basis(), Vector3(lado * 0.206, y, 0.0)))
		&"blindado_mangas", &"blindado_completo", &"blindado_explosivos":
			for lado: float in [-1.0, 1.0]:
				var hombro := Transform3D(Basis(Vector3.BACK, -lado * 0.42), Vector3(lado * 0.250, 0.430, 0.0))
				m.poner(Molde.tubo([[-0.165, 0.052, 0.070], [-0.030, 0.090, 0.100], [0.050, 0.070, 0.084]], 2.8, 18), tela, hombro)
				for y: float in [-0.150, -0.075]:
					m.poner(Molde.tubo([[y, 0.066 + (y + 0.15) * 0.2, 0.084 + (y + 0.15) * 0.2], [y + 0.016, 0.068 + (y + 0.15) * 0.2, 0.086 + (y + 0.15) * 0.2]], 2.8, 18), correa, hombro)
			if cual == &"blindado_explosivos":
				# Cuello alto y peto grueso
				m.poner(Molde.tubo([[0.520, 0.150, 0.140], [0.610, 0.142, 0.136], [0.676, 0.138, 0.132], [0.680, 0.120, 0.114]], 2.3, 22), tela)
				m.poner(Molde.tubo([[0.110, 0.140, 0.030, 0, -0.172], [0.140, 0.160, 0.044, 0, -0.176], [0.430, 0.150, 0.044, 0, -0.176], [0.490, 0.100, 0.028, 0, -0.168]], 4.6, 22), bolsa)
	if cual in [&"blindado_completo", &"blindado_explosivos"]:
		m.poner(Molde.tubo([[-0.215, 0.085, 0.026, 0, -0.150], [-0.060, 0.128, 0.032, 0, -0.166], [0.080, 0.130, 0.028, 0, -0.166]], 4.0, 18), tela)


## La protección de un muslo. Y hacia abajo desde la cadera.
static func muslera(m: Molde, tela: Material, lado: float) -> void:
	m.poner(Molde.tubo([[-0.340, 0.066, 0.074, lado * 0.010, -0.014], [-0.310, 0.078, 0.086, lado * 0.012, -0.014], [-0.110, 0.094, 0.102, lado * 0.014, -0.008], [-0.080, 0.086, 0.094, lado * 0.014, -0.008]], 3.0, 18), tela)
	var correa := Colores.tela(Color("33332a"))
	for y: float in [-0.285, -0.160]:
		m.poner(Molde.tubo([[y, 0.090 + (y + 0.285) * 0.09, 0.098 + (y + 0.285) * 0.09, lado * 0.012, -0.011], [y + 0.022, 0.092 + (y + 0.285) * 0.09, 0.100 + (y + 0.285) * 0.09, lado * 0.012, -0.011]], 3.0, 18), correa)
