class_name MiraLigera
extends RefCounted
## La mira, sus anillas y el riel del rifle de precisión que se ve en la partida. Salen de aquí y no de rifle_ligero.glb: al aligerar ese
## archivo las anillas se deshacían a tres pasos de distancia y la mira quedaba flotando sobre el arma. Aquí son pocas caras, siempre las mismas.

const EJE := Vector2(0, 0.088)            ## el centro del tubo
## El tubo, del objetivo al ocular: [a lo largo, radio]. El hueco de las puntas es el vidrio
const TUBO := {
	&"mira_525": [[0.000, 0.0310], [0.072, 0.0310], [0.086, 0.0285], [0.114, 0.0185], [0.122, 0.0170], [0.172, 0.0170], [0.178, 0.0210], [0.228, 0.0210], [0.234, 0.0170], [0.284, 0.0170], [0.298, 0.0225], [0.318, 0.0240], [0.345, 0.0240], [0.377, 0.0228]],
	&"mira_636": [[0.000, 0.0325], [0.074, 0.0325], [0.088, 0.0300], [0.114, 0.0185], [0.122, 0.0170], [0.172, 0.0170], [0.178, 0.0210], [0.228, 0.0210], [0.234, 0.0170], [0.284, 0.0170], [0.298, 0.0225], [0.318, 0.0240], [0.345, 0.0240], [0.377, 0.0228]],
	&"mira_110": [[0.045, 0.0235], [0.072, 0.0240], [0.086, 0.0215], [0.108, 0.0188], [0.120, 0.0170], [0.172, 0.0170], [0.178, 0.0210], [0.228, 0.0210], [0.234, 0.0170], [0.284, 0.0170], [0.298, 0.0225], [0.318, 0.0240], [0.345, 0.0240], [0.377, 0.0228]]}
## Las torretas: hasta dónde sube la de arriba y hasta dónde salen las de los lados
const TORRETA := {&"mira_525": Vector2(0.134, 0.040), &"mira_636": Vector2(0.140, 0.045), &"mira_110": Vector2(0.128, 0.039)}
const ARENA := &"mira_636"               ## la del tubo color arena, igual que en el taller
const ANILLAS: Array[float] = [0.140, 0.260]
const RIEL := Vector2(-0.262, 0.366)      ## de dónde a dónde va, y su alto
const ALTO_RIEL := 0.0402

static var _hechas := {}


static func _negro() -> Material:
	return Forja._de(&"pavon", [Color("26282a"), 0.52, 0.30])


static func mira(cual: StringName) -> MeshInstance3D:
	return _pieza(cual, func(m: Molde) -> void:
		var tubo := _negro() if cual != ARENA else Soldado.duro(Color("7d6a50"), {"aspereza": 0.55})
		var anillos: Array = TUBO[cual]
		var listo := func(malla: Mesh) -> Mesh: return _para_pintar(malla) if cual == ARENA else malla
		m.poner(listo.call(Perfil.torno(anillos, 16, EJE)), tubo)
		for punta: Array in [anillos[0], anillos[-1]]:
			var va := -1.0 if punta == anillos[0] else 1.0
			var y: float = punta[0]
			m.poner(Perfil.torno([[minf(y, y + va * 0.0006), (punta[1] as float) * 0.84], [maxf(y, y + va * 0.0006), (punta[1] as float) * 0.84]], 16, EJE), Soldado.lente())
		var t: Vector2 = TORRETA[cual]
		var sube := Basis(Vector3.RIGHT, PI * 0.5)
		m.poner(listo.call(Perfil.torno([[0.0, 0.0125], [t.x - EJE.y - 0.002, 0.0125], [t.x - EJE.y, 0.0110]], 12)), tubo, Transform3D(sube, Vector3(0, 0.203, EJE.y)))
		m.poner(listo.call(Perfil.torno([[-t.y, 0.0105], [-t.y + 0.002, 0.0120], [t.y - 0.002, 0.0120], [t.y, 0.0105]], 12)), tubo, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.203, EJE.y))))


## El material pintado lee sombra y filo en los vértices, no el tono: sin sombra y con un poco de filo. Y las manchas, por metro.
static func _para_pintar(malla: Mesh) -> Mesh:
	var a := malla.surface_get_arrays(0)
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for p in a[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		c.append(Color(1.0, 0.78, 1.0))
		uv.append(Vector2(p.x + p.z, p.y))
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	var otra := ArrayMesh.new()
	otra.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return otra


## Dos anillas que abrazan el tubo y la base que las une al riel.
static func montura() -> MeshInstance3D:
	return _pieza(&"montura", func(m: Molde) -> void:
		for y in ANILLAS:
			m.poner(Perfil.torno([[y - 0.011, 0.0215], [y - 0.010, 0.0225], [y + 0.010, 0.0225], [y + 0.011, 0.0215]], 16, EJE), _negro())
			m.poner(Molde.bloque(Vector3(0.026, 0.022, 0.030), 6.0), _negro(), Transform3D(Basis(), Vector3(0, y, 0.057)))
			for lado: float in [-1.0, 1.0]:
				m.poner(Molde.bloque(Vector3(0.008, 0.018, 0.010), 6.0), _negro(), Transform3D(Basis(), Vector3(lado * 0.0235, y, EJE.y)))
		m.poner(Molde.bloque(Vector3(0.024, 0.162, 0.014), 6.0), _negro(), Transform3D(Basis(), Vector3(0, 0.200, 0.046))))


static func riel() -> MeshInstance3D:
	return _pieza(&"riel", func(m: Molde) -> void:
		m.poner(Molde.bloque(Vector3(0.021, RIEL.y - RIEL.x, 0.012), 6.0), _negro(), Transform3D(Basis(), Vector3(0, (RIEL.x + RIEL.y) * 0.5, ALTO_RIEL - 0.006))))


## Una sola malla por pieza, con sus materiales, compartida por todos los que la llevan.
static func _pieza(cual: StringName, hacer: Callable) -> MeshInstance3D:
	if not _hechas.has(cual):
		var m := Molde.new()
		hacer.call(m)
		var junta := ArrayMesh.new()
		for material: Material in m._partes:
			(m._partes[material] as SurfaceTool).commit(junta)
			junta.surface_set_material(junta.get_surface_count() - 1, material)
		_hechas[cual] = junta
	var pieza := MeshInstance3D.new()
	pieza.name = cual
	pieza.mesh = _hechas[cual]
	pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pieza
