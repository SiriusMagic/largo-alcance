class_name Vela
extends Node3D
## La vela del paracaídas, abierta en el aire o caída en el suelo, y las telas del traje ardilla. Todo se hace con pocas caras.
## El origen es donde se juntan las cuerdas, en los hombros; la vela queda ALTO metros arriba y mira hacia -Z.

const ALTO := 6.6
const ANCHO := 8.4                        ## metros, estirada
const CUERDA := 2.9                       ## de adelante a atrás
const CELDAS := 9
const ARENA := Color("8d7f5c")
const OSCURA := Color("4d4a35")
const ROJA := Color("8e2f26")

static var _mallas := {}
var _tela := MeshInstance3D.new()
var _hilos := MeshInstance3D.new()
var abierta := 0.0                        ## de 0, un atado de tela, a 1
var reserva := false
var _t := 0.0


func _init(de_reserva := false) -> void:
	reserva = de_reserva


func _ready() -> void:
	_tela.mesh = _malla(&"reserva" if reserva else &"vela")
	_tela.material_override = tela_material()
	_hilos.mesh = _malla(&"hilos_r" if reserva else &"hilos")
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.13, 0.13, 0.12)
	_hilos.material_override = m
	for n: MeshInstance3D in [_tela, _hilos]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	poner(0.0, 0.0, 0.0)


static func tela_material() -> StandardMaterial3D:
	if not _mallas.has(&"material"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.92
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mallas[&"material"] = m
	return _mallas[&"material"]


## `cuanto`: qué tan abierta. `freno`: baja el borde de atrás. Mientras abre, sube desde los hombros y tiembla.
func poner(cuanto: float, freno: float, delta: float) -> void:
	_t += delta
	abierta = cuanto
	var ancho := lerpf(0.10, 1.0, smoothstep(0.25, 1.0, cuanto))
	var sube := lerpf(0.12, 1.0, smoothstep(0.0, 0.45, cuanto))
	var tiembla := (1.0 - cuanto) * 0.10 * sin(_t * 31.0)
	scale = Vector3(maxf(ancho + tiembla, 0.05), sube, maxf(lerpf(0.16, 1.0, smoothstep(0.1, 0.8, cuanto)) - tiembla, 0.05))
	_tela.rotation.x = -0.10 * freno + 0.006 * sin(_t * 5.1)


## Un punto de la vela: `u` de lado a lado (-1 a 1), `v` de adelante a atrás (0 a 1), por arriba o por abajo.
static func _punto(u: float, v: float, arriba: bool) -> Vector3:
	var a := u * 0.62
	var radio := ANCHO * 0.5 / 0.62
	var gordo := 0.34 * (1.0 - absf(u) * 0.35) * (sin(pow(v, 0.55) * PI) * 0.5 + (0.28 if v < 0.02 else 0.0))
	var celda := absf(sin((u * 0.5 + 0.5) * CELDAS * PI))
	var y := radio * cos(a) - radio + (gordo * (0.72 + 0.28 * celda) if arriba else -0.06 * celda * sin(v * PI))
	return Vector3(radio * sin(a), ALTO + y - 0.16 * v, (v - 0.38) * CUERDA * (1.0 - 0.16 * u * u))


static func _malla(cual: StringName) -> ArrayMesh:
	if _mallas.has(cual):
		return _mallas[cual]
	var st := SurfaceTool.new()
	match cual:
		&"vela":
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var columnas := CELDAS * 3
			var filas := 5
			for cara in 2:
				for i in columnas:
					var celda := i / 3
					var tono := ROJA if celda in [1, CELDAS - 2] else (OSCURA if celda % 2 == 0 else ARENA)
					if cara == 1:
						tono = tono.darkened(0.25)
					for k in filas:
						var p: Array[Vector3] = []
						for d: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
							p.append(_punto((i + d.x) / columnas * 2.0 - 1.0, (k + d.y) / filas, cara == 0))
						for q: int in ([0, 1, 2, 0, 2, 3] if cara == 0 else [0, 2, 1, 0, 3, 2]):
							st.set_color(tono)
							st.add_vertex(p[q])
		&"reserva":
			# Redonda: media naranja de gajos
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 16:
				for k in 5:
					var p: Array[Vector3] = []
					for d: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
						var a := (i + d.x) / 16.0 * TAU
						var b := (0.06 + 0.94 * (k + d.y) / 5.0) * PI * 0.47
						p.append(Vector3(cos(a) * sin(b) * 2.9, ALTO - 1.2 + cos(b) * 1.9, sin(a) * sin(b) * 2.9))
					for q: int in [0, 1, 2, 0, 2, 3]:
						st.set_color(Color("c9c6b8") if i % 2 == 0 else Color("b06a2c"))
						st.add_vertex(p[q])
		&"hilos", &"hilos_r":
			st.begin(Mesh.PRIMITIVE_LINES)
			if cual == &"hilos_r":
				for i in 16:
					var a := i / 16.0 * TAU
					st.add_vertex(Vector3(signf(cos(a)) * 0.18, 0.15, 0))
					st.add_vertex(Vector3(cos(a) * 2.89, ALTO - 1.2 + cos(PI * 0.47) * 1.9, sin(a) * 2.89))
			else:
				for i in range(0, CELDAS + 1, 1):
					var u := i / float(CELDAS) * 2.0 - 1.0
					var lado := -1.0 if u < 0.0 else 1.0
					var junta := Vector3(lado * lerpf(0.5, 1.15, absf(u)), 1.7 + 1.1 * (1.0 - absf(u)), 0)
					for v: float in [0.06, 0.5, 0.94]:
						st.add_vertex(junta + Vector3(0, 0, (v - 0.4) * 0.5))
						st.add_vertex(_punto(u, v, false))
					st.add_vertex(Vector3(lado * 0.20, 0.10, 0.02))
					st.add_vertex(junta)
		&"caida":
			# En el suelo: un montón de tela arrugada, más largo que alto
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var alto := func(x: int, z: int) -> Vector3:
				var u := x / 14.0 * 2.0 - 1.0
				var v := z / 6.0 * 2.0 - 1.0
				var borde := clampf((1.0 - absf(u)) * 3.0, 0.0, 1.0) * clampf((1.0 - absf(v)) * 2.0, 0.0, 1.0)
				return Vector3(u * 2.7 + 0.16 * sin(z * 2.1), 0.03 + borde * (0.17 + 0.13 * sin(x * 2.4 + z) * cos(z * 1.9 - x * 0.7)), v * 1.25 + 0.20 * sin(x * 1.3))
			for x in 14:
				for z in 6:
					var p: Array[Vector3] = [alto.call(x, z), alto.call(x + 1, z), alto.call(x + 1, z + 1), alto.call(x, z + 1)]
					for q: int in [0, 1, 2, 0, 2, 3]:
						st.set_color(ROJA if x / 2 in [1, 5] else (OSCURA if (x / 2) % 2 == 0 else ARENA))
						st.add_vertex(p[q])
	if cual != &"hilos" and cual != &"hilos_r":
		st.generate_normals()
	_mallas[cual] = st.commit()
	return _mallas[cual]


## La que quedó en el suelo, acostada sobre la pendiente.
static func caida(mundo: Mundo, p: Vector3, giro: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = _malla(&"caida")
	n.material_override = tela_material()
	var y := mundo.altura(p.x, p.z)
	var normal := Vector3(mundo.altura(p.x - 1.5, p.z) - mundo.altura(p.x + 1.5, p.z), 3.0, mundo.altura(p.x, p.z - 1.5) - mundo.altura(p.x, p.z + 1.5)).normalized()
	var x := Vector3(cos(giro), 0, -sin(giro))
	var z := x.cross(normal).normalized()
	n.transform = Transform3D(Basis(normal.cross(z).normalized(), normal, z), Vector3(p.x, maxf(y, p.y) + 0.02, p.z))
	n.visibility_range_end = 260.0
	return n


# --- El traje ardilla -----------------------------------------------------------------------------------

const TELA_TRAJE := Color("3a3c38")
const PANO_TRAJE := Color("8e2f26")

## Las tres alas, para el cuerpo parado con los brazos y las piernas abiertos: de la muñeca al tobillo de cada lado, y entre las piernas.
## Son dobles y abombadas: las infla el aire que entra por delante.
static func alas(hombro: Vector3, muneca: Vector3, rodilla: Vector3, ingle: Vector3, tobillo: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lado: float in [-1.0, 1.0]:
		var e := Vector3(lado, 1, 1)
		for cara: float in [-1.0, 1.0]:
			_pano(st, hombro * e, muneca * e, hombro * e, rodilla * e, cara * 0.07, lado * cara > 0.0)
			_pano(st, ingle, ingle, ingle + Vector3(0, tobillo.y - ingle.y + 0.10, 0), tobillo * e, cara * 0.06, lado * cara > 0.0)
	st.generate_normals()
	return st.commit()


## Un paño entre dos bordes: de `a0` a `a1` y de `b0` a `b1`.
static func _pano(st: SurfaceTool, a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3, infla: float, al_reves: bool) -> void:
	const N := 6
	var en := func(i: int, k: int) -> Vector3:
		var u := i / float(N)
		var v := k / float(N)
		var p := a0.lerp(a1, u).lerp(b0.lerp(b1, u), v)
		p.z += infla * sin(v * PI) * sin(u * PI * 0.72 + 0.12)
		return p
	for i in N:
		for k in N:
			var p: Array[Vector3] = [en.call(i, k), en.call(i + 1, k), en.call(i + 1, k + 1), en.call(i, k + 1)]
			for q: int in ([0, 1, 2, 0, 2, 3] if not al_reves else [0, 2, 1, 0, 3, 2]):
				st.set_color(PANO_TRAJE if i in [3, 4] else TELA_TRAJE)
				st.add_vertex(p[q])
