class_name Tarjetas
extends RefCounted
## Árboles y arbustos de lejos: una foto plana de cada uno que gira hacia la cámara, cuatro triángulos por planta.
## Las fotos las hace herramientas/hornear_plantas.gd y están juntas en mundo/plantas.png.

enum { CEDRO, ARBOL, FRONDOSO, ARBUSTO, GIGANTE, GIGANTE_2, PALMERA, MATA }
const COLUMNAS := 4
const MARCO := 1.16                 ## cuánto abarca cada foto, con la planta de 1 m de alto
const BAJO := 0.03                  ## lo que asoma por debajo del suelo
## Nombre y cuánto se estira a lo ancho al ponerla.
const CUALES: Array = [["cedro", 0.52], ["árbol", 1.25], ["frondoso", 1.15], ["arbusto", 1.05], ["gigante", 0.62], ["gigante 2", 0.72], ["palmera", 0.74], ["mata", 1.12]]

static var _material: ShaderMaterial


static func malla(cual: int) -> ArrayMesh:
	match cual:
		CEDRO: return Planta.cedro(5)
		ARBOL: return Planta.arbol(3)
		FRONDOSO: return Planta.arbol(8)
		ARBUSTO: return Planta.arbusto(12)
		GIGANTE: return PlantaSelva.gigante(3)
		GIGANTE_2: return PlantaSelva.gigante(9)
		PALMERA: return PlantaSelva.palmera(4)
	return PlantaSelva.mata(7)


## En el mapa nevado son las mismas plantas con nieve encima, retratadas aparte.
static func nevadas(si: bool) -> void:
	material().set_shader_parameter("fotos", load("res://mundo/plantas_nieve.png" if si else "res://mundo/plantas.png"))


static func malla_nevada(cual: int) -> ArrayMesh:
	return Planta.nevar(malla(cual), 0.86 if cual == CEDRO else 0.62) if cual in [CEDRO, ARBUSTO] else null


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://juego/tarjeta.gdshader")
		_material.set_shader_parameter("fotos", preload("res://mundo/plantas.png"))
	return _material


## Las dos piezas que se repiten. UV.y dice cuál esquina es: 0 y 1, la copa; 2 y 3, el tronco. El tamaño lo pone el shader.
static func plano() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pieza: float in [0.0, 2.0]:
		for p: Vector2 in [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
			st.set_uv(Vector2(p.x, p.y + pieza))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x - 0.5, 1.0 - (p.y + pieza) / 3.0, 0))
	return st.commit()


## Lo que lleva cada copia: qué foto, si es matorral, si va al revés y su tono.
static func datos(cual: int, lugar: Vector3) -> Color:
	var azar := absi(hash(Vector2i(roundi(lugar.x * 10.0), roundi(lugar.z * 10.0))))
	return Color(cual, 1.0 if cual in [ARBUSTO, MATA] else 0.0, azar % 2, (0.86 + 0.28 * (azar / 7 % 41) / 41.0) * (1.18 if cual in [ARBOL, FRONDOSO, ARBUSTO] else 1.0))
