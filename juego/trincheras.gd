class_name Trincheras
extends Node3D
## Los sacos de tierra: un anillo de parapetos alrededor del hospital, con troneras, sitios para tirar acostado, y postes con alambre por delante.
## Cada saco es una copia de la misma malla, repartidas por costados para dibujar solo los que se ven. Cuelga de la losa del hospital.

const FILA := 0.23                         ## alto de cada fila de sacos
const SACO := 0.54                         ## largo de cada saco
const FILAS := 6                           ## 1,38 m: agachado no asomas, de pie tiras por encima
const HONDO := 0.46

## Los tramos: [de, a, qué tiene en medio]. En planta, desde el centro del hospital. Los huecos entre tramos son las salidas.
const TRAMOS: Array = [
	[Vector2(-19.4, 17.5), Vector2(-13.0, 17.5), &"tronera"], [Vector2(-10.8, 17.5), Vector2(-4.4, 17.5), &"ametralladora"], [Vector2(5.0, 17.5), Vector2(11.4, 17.5), &"acostado"], [Vector2(13.4, 17.5), Vector2(19.4, 17.5), &"tronera"],
	[Vector2(21.4, 15.2), Vector2(21.4, 9.2), &"acostado"], [Vector2(21.4, 7.0), Vector2(21.4, 0.8), &"tronera"], [Vector2(21.4, -1.4), Vector2(21.4, -7.6), &""], [Vector2(21.4, -9.6), Vector2(21.4, -15.4), &"tronera"],
	[Vector2(19.4, -17.5), Vector2(13.4, -17.5), &"tronera"], [Vector2(11.2, -17.5), Vector2(5.0, -17.5), &"acostado"], [Vector2(2.8, -17.5), Vector2(-3.2, -17.5), &"tronera"], [Vector2(-5.2, -17.5), Vector2(-10.6, -17.5), &""],
	[Vector2(-21.4, -15.4), Vector2(-21.4, -9.6), &"tronera"], [Vector2(-21.4, -7.4), Vector2(-21.4, -1.2), &"acostado"], [Vector2(-21.4, 1.0), Vector2(-21.4, 7.0), &"tronera"], [Vector2(-21.4, 9.2), Vector2(-21.4, 15.2), &""]]

## Dónde ponerse: {"p": lugar en el mundo, "hacia": rumbo hacia afuera, "tipo": saco, tronera o acostado, "lado": 0 frente, 1 derecha, 2 fondo, 3 izquierda}
var puestos: Array[Dictionary] = []
var _sacos := {}                           ## costado -> transformaciones
var _molde := Molde.new()
var _azar := RandomNumberGenerator.new()
static var _malla: ArrayMesh
static var _tela: StandardMaterial3D


func _init() -> void:
	_azar.seed = 26


## Una almohada de arpillera: gorda en medio y fruncida en las puntas.
static func malla_de_saco() -> ArrayMesh:
	if _malla == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(Molde.tubo([[-0.300, 0.070, 0.165], [-0.215, 0.132, 0.225], [0.215, 0.132, 0.225], [0.300, 0.070, 0.165]], 3.4, 8), 0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO))
		# Más oscuro abajo y en las puntas: así se separa un saco del otro sin pedirle sombras al teléfono
		var a := st.commit().surface_get_arrays(0)
		var tono := PackedColorArray()
		for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
			var c := lerpf(0.42, 1.0, smoothstep(-0.13, 0.05, v.y)) * lerpf(1.0, 0.62, smoothstep(0.20, 0.30, absf(v.x)))
			tono.append(Color(c, c, c))
		a[Mesh.ARRAY_COLOR] = tono
		_malla = ArrayMesh.new()
		_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _malla


static func arpillera() -> StandardMaterial3D:
	if _tela == null:
		_tela = Colores.tela(Color("c2ab7e"), 4.0).duplicate()
		_tela.vertex_color_use_as_albedo = true
	return _tela


func _saco(donde: StringName, p: Vector3, giro: float) -> void:
	if not _sacos.has(donde):
		_sacos[donde] = []
	var t := Transform3D(Basis.from_euler(Vector3(_azar.randf_range(-0.05, 0.05), giro + _azar.randf_range(-0.07, 0.07), _azar.randf_range(-0.04, 0.04))).scaled_local(Vector3(_azar.randf_range(0.96, 1.04), _azar.randf_range(0.97, 1.06), _azar.randf_range(0.95, 1.08))), p)
	(_sacos[donde] as Array).append(t)


## Una pila corta y pareja: las de la azotea y las de bajo las ventanas. Solo se dibuja; el choque lo pone quien la pide.
func pila(p: Vector3, giro: float, largo: float, filas: int) -> void:
	var lado := Basis(Vector3.UP, giro) * Vector3(1, 0, 0)
	var donde := StringName("piso_%d" % roundi(p.y))
	for fila in filas:
		var n := roundi(largo / SACO) - fila % 2
		for k in n:
			_saco(donde, p + lado * ((k - (n - 1) * 0.5) * SACO) + Vector3(0, 0.115 + fila * FILA, 0), giro)


func rodear(h: Hospital) -> void:
	for t: Array in TRAMOS:
		_tramo(h, t[0], t[1], t[2])
	_alambrada(h)
	_molde.en(self)
	for donde: StringName in _sacos:
		var lista: Array = _sacos[donde]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = malla_de_saco()
		multi.instance_count = lista.size()
		for i in lista.size():
			multi.set_instance_transform(i, lista[i])
			var claro := _azar.randf_range(0.80, 1.08)
			multi.set_instance_color(i, Color(claro, claro * _azar.randf_range(0.96, 1.0), claro * _azar.randf_range(0.88, 1.0)))
		var nodo := MultiMeshInstance3D.new()
		nodo.multimesh = multi
		nodo.material_override = arpillera()
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nodo)
	_sacos.clear()


func _tramo(h: Hospital, a: Vector2, b: Vector2, medio: StringName) -> void:
	var largo := a.distance_to(b)
	var va := (b - a) / largo
	var lado := (0 if a.y > 0.0 else 2) if absf(va.y) < 0.1 else (1 if a.x > 0.0 else 3)
	var fuera: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][lado]
	var giro := atan2(-va.y, va.x)
	var donde := StringName("lado_%d" % lado)
	var c := (a + b) * 0.5
	var n := roundi(largo / SACO)
	# Hasta qué fila llega en ese sitio, y si hay un hueco para el cañón
	var bajo := func(s: float) -> bool: return medio == &"acostado" and absf(s) < 0.75
	var hueco := func(s: float) -> bool: return medio in [&"tronera", &"ametralladora"] and absf(s) < 0.42
	for fila in FILAS:
		var hay := n - fila % 2 - (2 if fila == FILAS - 1 else 0)
		for k in hay:
			var s := (k - (hay - 1) * 0.5) * SACO
			if (bajo.call(s) and fila > 0) or (hueco.call(s) and fila in [3, 4]):
				continue
			var q := c + va * s
			var y := h._piso(q.x, q.y) + 0.10 + fila * FILA
			if fila < 2:
				# Las de abajo van dobles: es lo que aguanta el muro
				_saco(donde, Vector3(q.x + fuera.x * 0.22, y, q.y + fuera.y * 0.22), giro)
				_saco(donde, Vector3(q.x - fuera.x * 0.22, y, q.y - fuera.y * 0.22), giro)
			else:
				_saco(donde, Vector3(q.x, y, q.y), giro)
	# El choque, a trozos cortos para seguir el terreno
	var trozos: Array = [[-largo * 0.5, -0.75, 0.0, FILAS], [-0.75, 0.75, 0.0, 1], [0.75, largo * 0.5, 0.0, FILAS]] if medio == &"acostado" else [[-largo * 0.5, largo * 0.5, 0.0, FILAS]]
	if medio in [&"tronera", &"ametralladora"]:
		trozos = [[-largo * 0.5, -0.45, 0.0, FILAS], [-0.45, 0.45, 0.0, 3], [-0.45, 0.45, 5.0, 1], [0.45, largo * 0.5, 0.0, FILAS]]
	for t: Array in trozos:
		var partes := maxi(1, roundi(((t[1] as float) - (t[0] as float)) / 1.6))
		for k in partes:
			var s0 := lerpf(t[0], t[1], k / float(partes))
			var s1 := lerpf(t[0], t[1], (k + 1.0) / partes)
			var q := c + va * (s0 + s1) * 0.5
			var alto: float = (t[3] as int) * FILA
			var base: float = h._piso(q.x, q.y) + (t[2] as float) * FILA
			var hunde := 0.4 if t[2] == 0.0 else 0.0
			h._chocar(Vector3(s1 - s0, alto + hunde, HONDO), Transform3D(Basis(Vector3.UP, giro), Vector3(q.x, base + (alto - hunde) * 0.5, q.y)), &"saco")
	h._estorba(4, c.x, c.y, absf(va.x) * largo + 0.9, absf(va.y) * largo + 0.9)
	# Tierra amontonada por fuera y tablas por dentro
	var talud := c + fuera * 0.62
	_molde.poner(Molde.tubo([[-0.40, largo * 0.5 + 0.55, 1.15], [0.04, largo * 0.5 + 0.40, 0.92], [0.20, largo * 0.5 + 0.12, 0.62], [0.30, largo * 0.5 - 0.35, 0.30]], 5.0, 22), Colores.tela(Color("7d6a49"), 1.2), Transform3D(Basis(Vector3.UP, giro), Vector3(talud.x, h._piso(talud.x, talud.y), talud.y)))
	for k in 5:
		var q := c + va * (k - 2) * 0.62 - fuera * 0.95
		_molde.poner(Molde.bloque(Vector3(0.50, 0.05, 1.05), 12.0), Colores.liso(Color("7b6343"), 0.9), Transform3D(Basis(Vector3.UP, giro + 0.03 * (k % 2)), Vector3(q.x, h._piso(q.x, q.y) + 0.02, q.y)))
	var hacia := atan2(-fuera.x, -fuera.y)
	if medio in [&"tronera", &"ametralladora"]:
		var q := c
		_molde.poner(Molde.bloque(Vector3(1.2, 0.06, 0.40), 12.0), Colores.madera(), Transform3D(Basis(Vector3.UP, giro), Vector3(q.x, h._piso(q.x, q.y) + 5.0 * FILA - 0.02, q.y)))
	if medio == &"ametralladora":
		_ametralladora(h, c, hacia)
	var al_lado: Array = [0.0] if medio == &"acostado" else ([-1.6, 1.6] if medio == &"ametralladora" else [0.9])
	for s: float in al_lado:
		var q := c + va * s - fuera * (1.15 if medio == &"acostado" else 0.85)
		puestos.append({"p": h.to_global(Vector3(q.x, h._piso(q.x, q.y), q.y)), "hacia": hacia, "tipo": &"acostado" if medio == &"acostado" else &"saco", "lado": lado})


## Una ametralladora de cinta sobre los sacos, con su caja abierta al lado. Es decorado: no se usa.
func _ametralladora(h: Hospital, c: Vector2, hacia: float) -> void:
	var y := h._piso(c.x, c.y) + 3.0 * FILA
	var base := Transform3D(Basis(Vector3.UP, hacia), Vector3(c.x, y, c.y))
	var arma := Forja.modelo(&"ametralladora_762", false)
	arma.transform = base * Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(0, 0.17, 0.12))
	add_child(arma)
	var fierro := Colores.metal()
	for x: float in [-1.0, 1.0]:
		var pata := Molde.barra(Vector3(0, 0.15, -0.34), Vector3(x * 0.15, 0.0, -0.40), 0.010, 0.010, 6)
		_molde.poner(pata[0], fierro, base * (pata[1] as Transform3D))
	var lata := base * Transform3D(Basis(Vector3.UP, 0.15), Vector3(-0.36, 0.09, 0.10))
	_molde.poner(Molde.bloque(Vector3(0.14, 0.18, 0.28), 12.0), Colores.liso(Color("4d5638"), 0.6), lata)
	# La cinta, de la caja a la recámara
	var laton := Colores.laton()
	for k in 15:
		var t := k / 14.0
		var p := Vector3(lerpf(-0.36, -0.05, t), 0.20 + 0.045 * sin(t * PI) + 0.012 * t, 0.10 - 0.04 * t)
		_molde.poner(Molde.tubo([[-0.028, 0.0055, 0.0055], [0.016, 0.0055, 0.0055], [0.034, 0.0022, 0.0022]], 2.0, 6), laton, base * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), p))


## Postes de madera con cuatro hilos de alambre y sus púas, por fuera de los sacos. No estorba: por los huecos se sale igual.
func _alambrada(h: Hospital) -> void:
	var madera := Colores.liso(Color("6f573a"), 0.92)
	var hilo := Colores.liso(Color("8d8a84"), 0.5, 0.3)
	for t: Array in TRAMOS:
		var a: Vector2 = t[0]
		var b: Vector2 = t[1]
		var va := (b - a).normalized()
		var fuera := Vector2(signf(a.x), 0) if absf(va.x) < 0.1 else Vector2(0, signf(a.y))
		var postes: Array[Vector3] = []
		for k in 3:
			var q := a.lerp(b, k * 0.5) + fuera * (2.7 + 0.25 * (k % 2))
			var p := Vector3(q.x, h._piso(q.x, q.y), q.y)
			postes.append(p)
			var palo := Molde.barra(p + Vector3(0, -0.4, 0), p + Vector3(_azar.randf_range(-0.07, 0.07), 1.25, _azar.randf_range(-0.07, 0.07)), 0.055, 0.045, 7)
			_molde.poner(palo[0], madera, palo[1])
		for k in 2:
			for alto: float in [0.30, 0.58, 0.86, 1.14]:
				var de := postes[k] + Vector3(0, alto, 0)
				var al := postes[k + 1] + Vector3(0, alto, 0)
				var medio := (de + al) * 0.5 - Vector3(0, 0.05, 0)
				for par: Array in [[de, medio], [medio, al]]:
					var linea := BoxMesh.new()
					linea.size = Vector3(0.011, 0.011, (par[0] as Vector3).distance_to(par[1]))
					_molde.poner(linea, hilo, Transform3D(Basis.looking_at(par[1] - par[0]), (par[0] + par[1]) * 0.5))
				for q in 5:
					var p := de.lerp(medio, (q + 0.5) / 2.5) if q < 2 else medio.lerp(al, (q - 1.5) / 3.0)
					var pua := BoxMesh.new()
					pua.size = Vector3(0.008, 0.060, 0.008)
					_molde.poner(pua, hilo, Transform3D(Basis.from_euler(Vector3(0.7, 0, 0.7 * (1 - 2 * (q % 2)))), p))
