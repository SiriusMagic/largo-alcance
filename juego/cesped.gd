class_name Cesped
extends Node3D
## Pasto bajo alrededor del jugador, en cuadros de 18 m que se reciclan al caminar. Sale siempre en el mismo sitio.
## Cada cuadro es una sola llamada de dibujo; los lejanos llevan briznas de un triángulo y la mitad de mechones.

const LADO := 18.0                       ## metros de cada cuadro
const PASO := 0.72                       ## metros entre mechones
const EN_CUADRO := 25                    ## mechones por lado, como mucho
const TANDA := 7                         ## filas de mechones que se siembran por cuadro de imagen
var detalle := 26.0                      ## metros hasta donde las briznas se curvan
var mundo: Mundo
var material: ShaderMaterial
var radio := 70.0:
	set(r):
		if r != radio:
			radio = r
			_centro = Vector2.INF
var _centro := Vector2.INF
var _ruido := FastNoiseLite.new()
var _cuadros := {}                       ## Vector2i -> MultiMeshInstance3D
var _libres: Array[MultiMeshInstance3D] = []
var _faltan: Array[Vector2i] = []
var _de_cerca: ArrayMesh
var _de_lejos: ArrayMesh


func _init(m: Mundo, con: ShaderMaterial) -> void:
	mundo = m
	material = con
	_ruido.seed = Mundo.SEMILLA
	_ruido.frequency = 0.018
	_de_cerca = _mechon(true)
	_de_lejos = _mechon(false)


## De cerca, seis briznas de tres triángulos, para que se curven; de lejos, cuatro de uno, más anchas.
static func _mechon(fino: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var briznas := 6 if fino else 4
	for i in briznas:
		var a := TAU * i / briznas + sin(i * 5.0) * 0.5
		var fuera := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-fuera.z, 0, fuera.x) * (0.036 if fino else 0.070)
		var alto := 0.72 + 0.42 * absf(cos(i * 2.0))
		var abre := 0.34 + 0.36 * absf(sin(i * 3.0))
		var punta := fuera * abre + Vector3.UP * alto
		var medio := fuera * lerpf(0.11, abre, 0.40) + Vector3.UP * alto * 0.62
		var pie := fuera * 0.11
		var puntos: Array = [[pie - lado, 0.0], [punta, 1.0], [pie + lado, 0.0]]
		if fino:
			puntos = [[pie - lado, 0.0], [medio - lado * 0.72, 0.58], [pie + lado, 0.0], [pie + lado, 0.0], [medio - lado * 0.72, 0.58], [medio + lado * 0.72, 0.58], [medio - lado * 0.72, 0.58], [punta, 1.0], [medio + lado * 0.72, 0.58]]
		for p: Array in puntos:
			st.set_uv(Vector2(p[1], 0))
			st.set_normal((Vector3.UP * 2.0 + fuera).normalized())
			st.add_vertex(p[0])
	return st.commit()


func seguir(donde: Vector3) -> void:
	if not visible:
		return
	var c := Vector2(donde.x, donde.z)
	# Al cargar el mapa se adelanta casi todo; al aparecer en otro lado, lo más cercano
	var tandas := 240 if is_inf(_centro.x) else (60 if c.distance_to(_centro) > 60.0 else 1)
	if c.distance_to(_centro) > 4.0:
		_centro = c
		_repartir()
	# De a pocas filas por cuadro de imagen, para que caminar no dé tirones
	for i in maxi(tandas, 3 if _faltan.size() > 10 else 1):
		if not _sembrar_tanda():
			break


## Qué cuadros entran, cuáles salen y cuáles van con detalle.
func _repartir() -> void:
	var medio := ceili(radio / LADO)
	var aqui := Vector2i(floori(_centro.x / LADO), floori(_centro.y / LADO))
	for clave: Vector2i in _cuadros.keys():
		if _hasta(clave) > radio + 8.0:
			var nodo: MultiMeshInstance3D = _cuadros[clave]
			nodo.hide()
			_libres.append(nodo)
			_cuadros.erase(clave)
		else:
			_detallar(clave)
	_faltan.clear()
	for i in range(aqui.x - medio, aqui.x + medio + 1):
		for k in range(aqui.y - medio, aqui.y + medio + 1):
			var clave := Vector2i(i, k)
			if not _cuadros.has(clave) and clave != _va and _hasta(clave) < radio:
				_faltan.append(clave)
	# Se sacan del final: los más cercanos primero
	_faltan.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _hasta(a) > _hasta(b))


## Metros hasta el borde más cercano del cuadro.
func _hasta(clave: Vector2i) -> float:
	var p := _centro - (Vector2(clave) + Vector2(0.5, 0.5)) * LADO
	return Vector2(maxf(absf(p.x) - LADO * 0.5, 0.0), maxf(absf(p.y) - LADO * 0.5, 0.0)).length()


func _detallar(clave: Vector2i) -> void:
	var nodo: MultiMeshInstance3D = _cuadros[clave]
	var m := nodo.multimesh
	var d := _hasta(clave)
	var malla := _de_cerca if d < detalle else _de_lejos
	if m.mesh != malla:
		m.mesh = malla
	# Los que sobran están al final, y a 42 m ya se encogieron
	m.visible_instance_count = nodo.get_meta(&"todos") if d < 48.0 else nodo.get_meta(&"fijos")


var _va := Vector2i.MAX                   ## el cuadro que se está sembrando
var _fila := 0
var _fijos := PackedFloat32Array()
var _sobran := PackedFloat32Array()
var _bajo := INF
var _alto := -INF


## Siembra unas filas del cuadro que toca. Falso si no falta ninguno.
func _sembrar_tanda() -> bool:
	if _va == Vector2i.MAX or _hasta(_va) > radio + 8.0:
		if _faltan.is_empty():
			_va = Vector2i.MAX
			return false
		_va = _faltan.pop_back()
		_fila = 0
		_fijos.clear()
		_sobran.clear()
		_bajo = INF
		_alto = -INF
	var n := EN_CUADRO
	for i in range(_fila, mini(n, _fila + TANDA)):
		for k in n:
			var azar := absi(hash(Vector2i(_va.x * n + i, _va.y * n + k)))
			var x := _va.x * LADO + (i + (azar % 97) / 97.0) * PASO
			var z := _va.y * LADO + (k + (azar / 97 % 89) / 89.0) * PASO
			if not mundo.crece_pasto(x, z, _ruido.get_noise_2d(x, z), (azar / 8633 % 71) / 71.0):
				continue
			var y := mundo.altura(x, z)
			_bajo = minf(_bajo, y)
			_alto = maxf(_alto, y)
			var t := 0.17 + 0.25 * pow((azar / 613 % 53) / 53.0, 1.6)
			var g := float(azar % 628) / 100.0
			var c := cos(g) * t * 1.35
			var s := sin(g) * t * 1.35
			var sobra := azar / 31 % 100 < 48
			(_sobran if sobra else _fijos).append_array([c, 0.0, s, x, 0.0, t, 0.0, y - 0.02, -s, 0.0, c, z, 1.0 if sobra else 0.0, 0.0, 0.0, 0.0])
	_fila += TANDA
	if _fila >= n:
		_poner(_va, _fijos, _sobran, _bajo, _alto)
		_va = Vector2i.MAX
	return true


func _poner(clave: Vector2i, fijos: PackedFloat32Array, sobran: PackedFloat32Array, bajo: float, alto: float) -> void:
	var n := EN_CUADRO
	var nodo: MultiMeshInstance3D
	if _libres.is_empty():
		nodo = MultiMeshInstance3D.new()
		nodo.material_override = material
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.multimesh = MultiMesh.new()
		nodo.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		nodo.multimesh.use_custom_data = true
		nodo.multimesh.mesh = _de_lejos
		nodo.multimesh.instance_count = n * n
		add_child(nodo)
	else:
		nodo = _libres.pop_back()
	nodo.set_meta(&"fijos", fijos.size() / 16)
	nodo.set_meta(&"todos", (fijos.size() + sobran.size()) / 16)
	nodo.visible = nodo.get_meta(&"todos") > 0
	if nodo.visible:
		fijos.append_array(sobran)
		fijos.resize(n * n * 16)
		nodo.multimesh.buffer = fijos
		nodo.custom_aabb = AABB(Vector3(clave.x * LADO - 0.6, bajo - 0.2, clave.y * LADO - 0.6), Vector3(LADO + 1.4, alto - bajo + 1.2, LADO + 1.4))
	_cuadros[clave] = nodo
	_detallar(clave)
