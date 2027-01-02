class_name Sectores
extends Node3D
## Lo que entra y sale del territorio abierto mientras caminas: por sectores de 256 m, leídos en segundo plano y puestos por partes,
## para que ningún cuadro tarde de más. Entran los que tienes cerca y también el que miras con la mira, el telémetro o el dron.
## Los que no están cargados se siguen viendo: queda el suelo, la foto de cada árbol y la silueta de cada casa.

const CERCA := 210.0                      ## metros al borde del sector desde los que se carga
const SUELTA := 340.0                     ## y desde los que se quita
const MIRA := 2000.0                      ## hasta dónde pide sectores la mira
const AGUANTA := 9.0                      ## segundos que se queda uno que ya no miras
const CABEN := 18                         ## cuántos hay a la vez, como mucho: si sobran, sale el que menos falta hace
const A_LA_VEZ := 2                       ## cuántos se leen a la vez
const POR_CUADRO := 2.0                   ## milisegundos por cuadro para poner cosas
const MENUDO := 380.0                     ## hasta dónde se ven las piedras sin lente

enum Va { LEYENDO, PONIENDO, PUESTO }


class Sector:
	var c: Vector2i
	var va := Va.LEYENDO
	var datos: SectorDatos
	var nodo := Node3D.new()
	var pasos: Array[Callable] = []
	var plantas: Array = []                 ## [nodo, es matorral]
	var hierbas: Array[MultiMeshInstance3D] = []
	var piedras: Array[MultiMeshInstance3D] = []
	var matas: MultiMeshInstance3D
	var casas: Array[Casa] = []
	var visto := 0.0                        ## la última vez que hizo falta


var mundo: Mundo
var jugador: Jugador                      ## lo pone el encargo
var hay := {}                             ## Vector2i -> Sector
var todo_puesto := false                  ## para medir: carga los cien y no quita ninguno
var cargados := 0                         ## cuántos entraron en esta salida
var peor := 0.0                           ## lo más que tardó un paso, en milisegundos
var _t := 0.0
var _fotos := {}                          ## Vector2i -> MultiMeshInstance3D, siempre
var _lejanas: ShaderMaterial              ## las fotos de un sector sin cargar se ven también de cerca
var _casas := {}                          ## Vector2i -> [casas que se guardan fuera del árbol]
var _siluetas := {}                       ## Casa -> [nodo, choque]
var _mallas := {}
var _pide := {}                           ## Vector2i -> qué tan urgente, este cuadro
var _con_lente := false
var _reloj := 0.0


func preparar() -> void:
	_mallas = {&"cedro": Tarjetas.malla(Tarjetas.CEDRO), &"frondoso": Tarjetas.malla(Tarjetas.FRONDOSO), &"arbol": Tarjetas.malla(Tarjetas.ARBOL), &"arbusto": Tarjetas.malla(Tarjetas.ARBUSTO), &"hierba": mundo._mechon(), &"sombra": Mundo.malla_sombra()}
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 6
	esfera.rings = 3
	_mallas[&"roca"] = mundo._facetar(esfera, 0.22)
	_lejanas = Tarjetas.material().duplicate()
	_lejanas.set_shader_parameter("desde", 0.0)
	var plano := Tarjetas.plano()
	for c: Vector2i in Abierto.datos().fotos:
		var f: Array = Abierto.datos().fotos[c]
		if (f[0] as PackedFloat32Array).is_empty():
			continue
		_fotos[c] = _retratos(plano, f[0], f[1])
		_fotos[c].material_override = _lejanas
		add_child(_fotos[c])
	for casa in mundo.casas:
		var c := Abierto.en_que_sector(casa.position.x, casa.position.z)
		if not _casas.has(c):
			_casas[c] = []
		(_casas[c] as Array).append(casa)
		_hacer_silueta(casa)


## Lo de alrededor de donde se empieza, de una vez: es parte de la pantalla de carga.
func empezar_en(p: Vector3) -> void:
	for c in _alrededor(p, CERCA):
		_pide[c] = 0.0
		var s := _pedir(c)
		s.datos = load(Abierto.ARCHIVO % [c.x, c.y])
		_repartir(s)
		while not s.pasos.is_empty():
			(s.pasos.pop_front() as Callable).call()
		cargados += 1
	_guardar_casas()
	ver(false)


static func _alrededor(p: Vector3, r: float) -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	var a := Abierto.en_que_sector(p.x - r, p.z - r)
	var b := Abierto.en_que_sector(p.x + r, p.z + r)
	for i in range(a.x, b.x + 1):
		for j in range(a.y, b.y + 1):
			var c := Vector2i(i, j)
			if Abierto.hay_sector(c) and _hasta(c, p) <= r:
				lista.append(c)
	return lista


## Metros desde ese punto hasta el borde del sector: 0 adentro.
static func _hasta(c: Vector2i, p: Vector3) -> float:
	var medio := (Vector2(c) + Vector2(0.5, 0.5)) * Abierto.SECTOR - Vector2.ONE * Abierto.MEDIO
	var d := Vector2(absf(p.x - medio.x), absf(p.z - medio.y)) - Vector2.ONE * Abierto.SECTOR * 0.5
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length()


func puesto(c: Vector2i) -> bool:
	return hay.has(c) and (hay[c] as Sector).va == Va.PUESTO


# --- Cada cuadro ----------------------------------------------------------------------------------------

## `mira`: el punto del suelo que tienes en la mira o en la cámara del dron. INF si no hay lente.
func avanzar(delta: float, yo: Vector3, mira: Vector3) -> void:
	_t += delta
	_reloj -= delta
	if _reloj <= 0.0:
		_reloj = 0.15
		_decidir(yo, mira)
	_leer()
	_poner()


## Volando alto: nada de lo de abajo se ve de cerca, así que solo entra el sector donde vas a tocar suelo.
func avanzar_en_lo_alto(delta: float, yo: Vector3, mira: Vector3) -> void:
	_alto = true
	avanzar(delta, yo, mira)
	_alto = false


var _alto := false

func _decidir(yo: Vector3, mira: Vector3) -> void:
	_pide.clear()
	if todo_puesto:
		for i in Abierto.LADO:
			for j in Abierto.LADO:
				_pide[Vector2i(i, j)] = 0.0
	for c in _alrededor(yo, CERCA) if not _alto else ([] as Array[Vector2i]):
		_pide[c] = _hasta(c, yo) + 60.0
	if mira != Vector3.INF:
		for c in _alrededor(mira, 70.0):
			_pide[c] = _hasta(c, mira)       # lo que miras va primero
	for c: Vector2i in _pide:
		if hay.has(c):
			(hay[c] as Sector).visto = _t
	for c: Vector2i in hay.keys():
		var s: Sector = hay[c]
		if not _pide.has(c) and _hasta(c, yo) > SUELTA and _t - s.visto > AGUANTA and s.va != Va.LEYENDO:
			_quitar(s)
	if hay.size() > CABEN and not todo_puesto:
		var viejos: Array = hay.values().filter(func(s: Sector) -> bool: return not _pide.has(s.c) and s.va != Va.LEYENDO)
		viejos.sort_custom(func(a: Sector, b: Sector) -> bool: return a.visto < b.visto)
		for s: Sector in viejos.slice(0, hay.size() - CABEN):
			_quitar(s)
	var leyendo := hay.values().filter(func(s: Sector) -> bool: return s.va == Va.LEYENDO).size()
	var faltan: Array = _pide.keys().filter(func(c: Vector2i) -> bool: return not hay.has(c))
	faltan.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _pide[a] < _pide[b])
	for c: Vector2i in faltan.slice(0, maxi(0, (40 if todo_puesto else A_LA_VEZ) - leyendo)):
		_pedir(c)
		ResourceLoader.load_threaded_request(Abierto.ARCHIVO % [c.x, c.y], "", false, ResourceLoader.CACHE_MODE_IGNORE)


func _pedir(c: Vector2i) -> Sector:
	var s := Sector.new()
	s.c = c
	s.visto = _t
	hay[c] = s
	return s


func _leer() -> void:
	for s: Sector in hay.values():
		if s.va != Va.LEYENDO:
			continue
		var ruta := Abierto.ARCHIVO % [s.c.x, s.c.y]
		match ResourceLoader.load_threaded_get_status(ruta):
			ResourceLoader.THREAD_LOAD_LOADED:
				s.datos = ResourceLoader.load_threaded_get(ruta)
				_repartir(s)
				s.va = Va.PONIENDO
				return                         # uno por cuadro
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				hay.erase(s.c)
				s.nodo.free()
				return


## Pone lo que alcance en su tiempo. Primero lo más urgente.
func _poner() -> void:
	var lista: Array = hay.values().filter(func(s: Sector) -> bool: return s.va == Va.PONIENDO)
	if lista.is_empty():
		return
	lista.sort_custom(func(a: Sector, b: Sector) -> bool: return _pide.get(a.c, 9999.0) < _pide.get(b.c, 9999.0))
	var s: Sector = lista[0]
	var desde := Time.get_ticks_usec()
	while not s.pasos.is_empty():
		var antes := Time.get_ticks_usec()
		(s.pasos.pop_front() as Callable).call()
		peor = maxf(peor, (Time.get_ticks_usec() - antes) / 1000.0)
		if (Time.get_ticks_usec() - desde) / 1000.0 > POR_CUADRO:
			return
	cargados += 1


# --- Poner y quitar -------------------------------------------------------------------------------------

## En qué pasos se pone un sector: cada uno es un trabajo chico.
func _repartir(s: Sector) -> void:
	s.pasos.append(func() -> void: add_child(s.nodo))
	for clave: StringName in s.datos.copias:
		s.pasos.append(_poner_copias.bind(s, clave))
	s.pasos.append(func() -> void:
		if s.datos.matas.is_empty():
			return
		var medio := (Vector2(s.c) + Vector2(0.5, 0.5)) * Abierto.SECTOR - Vector2.ONE * Abierto.MEDIO
		s.matas = _retratos((_fotos.values()[0] as MultiMeshInstance3D).multimesh.mesh, s.datos.matas, AABB(Vector3(medio.x - 130, -20, medio.y - 130), Vector3(260, 480, 260)))
		s.matas.material_override = Tarjetas.material()
		s.nodo.add_child(s.matas))
	s.pasos.append(_poner_choques.bind(s))
	for casa: Casa in _casas.get(s.c, []):
		s.pasos.append(_sacar_casa.bind(s, casa))
	s.pasos.append(func() -> void:
		for i in range(0, s.datos.tapan.size(), 2):
			mundo._tapan[Vector2i(s.datos.tapan[i], s.datos.tapan[i + 1])] = true
		var p := s.datos.piedras
		for i in range(0, p.size(), 4):
			mundo.anotar_piedra(Vector3(p[i], p[i + 1], p[i + 2]), p[i + 3])
		s.datos = null
		_ver_uno(s)
		s.va = Va.PUESTO
		_ver_foto(s.c))


func _poner_copias(s: Sector, clave: StringName) -> void:
	var cual := StringName(String(clave).get_slice("_", 0))
	var lista: PackedFloat32Array = s.datos.copias[clave]
	if lista.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = _mallas[cual]
	multi.instance_count = lista.size() / 12
	multi.buffer = lista
	var n := MultiMeshInstance3D.new()
	n.multimesh = multi
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match cual:
		&"roca":
			n.material_override = Colores.roca()
			s.piedras.append(n)
		&"sombra":
			n.material_override = Mundo.material_sombra()
			s.piedras.append(n)
		&"hierba":
			n.material_override = mundo._material_hierba
			s.hierbas.append(n)
		_:
			n.material_override = Planta.material(&"mata" if cual == &"arbusto" else &"arbol")
			s.plantas.append([n, cual == &"arbusto"])
	n.visible = false                         # hasta que esté todo: un árbol no se ve dos veces
	s.nodo.add_child(n)


static func _retratos(plano: Mesh, lista: PackedFloat32Array, caja: AABB) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = plano
	multi.instance_count = lista.size() / 16
	multi.buffer = lista
	var n := MultiMeshInstance3D.new()
	n.multimesh = multi
	n.custom_aabb = caja
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static var _cilindros := {}
static var _esferas := {}

## Troncos y rocas, en un solo cuerpo y con pocas formas distintas.
func _poner_choques(s: Sector) -> void:
	var cuerpo := StaticBody3D.new()
	var t := s.datos.troncos
	for i in range(0, t.size(), 5):
		var medida := Vector2i(roundi(t[i + 3] / 0.06), roundi(t[i + 4] / 1.5))
		if not _cilindros.has(medida):
			var c := CylinderShape3D.new()
			c.radius = medida.x * 0.06
			c.height = medida.y * 1.5
			_cilindros[medida] = c
		var d := cuerpo.create_shape_owner(cuerpo)
		cuerpo.shape_owner_add_shape(d, _cilindros[medida])
		cuerpo.shape_owner_set_transform(d, Transform3D(Basis(), Vector3(t[i], t[i + 1] + t[i + 4] * 0.5, t[i + 2])))
	var p := s.datos.piedras
	for i in range(0, p.size(), 4):
		if p[i + 3] < 0.9:
			continue
		var r := roundi(p[i + 3] * 0.85 / 0.15)
		if not _esferas.has(r):
			var e := SphereShape3D.new()
			e.radius = r * 0.15
			_esferas[r] = e
		var d := cuerpo.create_shape_owner(cuerpo)
		cuerpo.shape_owner_add_shape(d, _esferas[r])
		cuerpo.shape_owner_set_transform(d, Transform3D(Basis(), Vector3(p[i], p[i + 1], p[i + 2])))
	s.nodo.add_child(cuerpo)


func _quitar(s: Sector) -> void:
	for casa in s.casas:
		_meter_casa(casa)
	var esquina := Vector2(s.c) * Abierto.SECTOR - Vector2.ONE * Abierto.MEDIO
	for u in 128:
		for v in 128:
			mundo._tapan.erase(Vector2i(int(esquina.x / 2.0) + u, int(esquina.y / 2.0) + v))
	for u in 32:
		for v in 32:
			mundo._piedras.erase(Vector2i(int(esquina.x / 8.0) + u, int(esquina.y / 8.0) + v))
	hay.erase(s.c)
	s.nodo.queue_free()
	_ver_foto(s.c)


# --- Casas ----------------------------------------------------------------------------------------------

## Las casas se arman una vez, al cargar el mapa, y luego entran y salen del árbol: así conservan los huecos, la puerta y lo de adentro.
func _guardar_casas() -> void:
	for c: Vector2i in _casas:
		if not puesto(c):
			for casa: Casa in _casas[c]:
				_meter_casa(casa)


func _meter_casa(casa: Casa) -> void:
	if casa.get_parent() == null:
		return
	mundo.casas.erase(casa)
	mundo.remove_child(casa)
	(_siluetas[casa][0] as Node3D).visible = true
	(_siluetas[casa][1] as CollisionShape3D).set_deferred(&"disabled", false)


func _sacar_casa(s: Sector, casa: Casa) -> void:
	s.casas.append(casa)
	(_siluetas[casa][0] as Node3D).visible = false
	(_siluetas[casa][1] as CollisionShape3D).set_deferred(&"disabled", true)
	if casa.get_parent() == null:
		mundo.add_child(casa)
		mundo.casas.append(casa)


## Las que están guardadas no cuelgan de nadie: se van con el mapa.
func _exit_tree() -> void:
	for casa: Casa in _siluetas:
		if is_instance_valid(casa) and casa.get_parent() == null:
			casa.queue_free()
	for s: Sector in hay.values():
		if s.nodo.get_parent() == null:
			s.nodo.queue_free()


## Lo que se ve de una casa desde lejos: el mismo tamaño y color, con la puerta y la ventana pintadas. Tapa los tiros igual.
func _hacer_silueta(casa: Casa) -> void:
	var m := Molde.new()
	var medida := Casa.MEDIDA
	var adobe := Colores.adobe(fposmod(casa.semilla * 0.37, 1.0))
	var oscuro := Colores.mate(Color("241a14"))
	mundo._caja(m, medida + Vector3(0, 1.9, 0), Vector3(0, medida.y * 0.5 - 0.70, 0), adobe)
	mundo._caja(m, Vector3(medida.x + 0.2, 0.2, medida.z + 0.2), Vector3(0, medida.y + 0.42, 0), adobe)
	mundo._caja(m, Vector3(Casa.PUERTA.y, Casa.ALTO_PUERTA, 0.06), Vector3(Casa.PUERTA.x, Casa.ALTO_PUERTA * 0.5, medida.z * 0.5), oscuro)
	mundo._caja(m, Vector3(1.2, 0.8, 0.06), Vector3(-1.5, 1.45, medida.z * 0.5), oscuro)
	mundo._caja(m, Vector3(0.9, 0.65, 0.06), Vector3(1.45, 1.57, -medida.z * 0.5), oscuro)
	var nodo := Node3D.new()
	nodo.transform = casa.transform
	nodo.visible = false
	m.en(nodo)
	add_child(nodo)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida + Vector3(0, 1.9, 0)
	forma.shape = caja
	forma.transform = casa.transform * Transform3D(Basis(), Vector3(0, medida.y * 0.5 - 0.70, 0))
	forma.set_meta(&"tipo", &"adobe")
	forma.disabled = true
	mundo._cuerpo.add_child(forma)
	_siluetas[casa] = [nodo, forma]


# --- Cuánto se dibuja -----------------------------------------------------------------------------------

## Con lente, los árboles de un sector cargado van enteros sin importar la distancia; los demás se quedan en foto.
func ver(con_lente: bool) -> void:
	_con_lente = con_lente
	_lejanas.set_shader_parameter("hasta", 20000.0)
	for s: Sector in hay.values():
		if s.va == Va.PUESTO or s.datos == null:
			_ver_uno(s)
	for c: Vector2i in _fotos:
		_ver_foto(c)


## La foto de los árboles de un sector: siempre, si no está cargado; si lo está, solo donde no llegan los árboles enteros.
func _ver_foto(c: Vector2i) -> void:
	if not _fotos.has(c):
		return
	var esta := puesto(c)
	_fotos[c].material_override = Tarjetas.material() if esta else _lejanas
	_fotos[c].visible = not (esta and _con_lente and mundo.lente_entero == Vector2.ZERO)


func _ver_uno(s: Sector) -> void:
	var todo := _con_lente and mundo.lente_entero == Vector2.ZERO
	var pocas := Ajustes.rocas / 100.0
	for par: Array in s.plantas:
		var n: MultiMeshInstance3D = par[0]
		n.visible = true
		n.visibility_range_end = 0.0 if todo else ((mundo.hasta_mata if par[1] else mundo.hasta_arbol) + 98.0)
	for n in s.hierbas:
		n.visible = true
		n.visibility_range_end = 0.0 if _con_lente else mundo._lejos_hierba + 98.0
		n.multimesh.visible_instance_count = -1 if pocas >= 1.0 else ceili(n.multimesh.instance_count * pocas)
	for n in s.piedras:
		n.visible = true
		n.visibility_range_end = 0.0 if _con_lente else MENUDO + 180.0
	if s.matas != null:
		s.matas.visible = not todo


## Nodos, copias y sectores que hay ahora: para medir.
func cuenta() -> Dictionary:
	var copias := 0
	for s: Sector in hay.values():
		for par: Array in s.plantas:
			copias += (par[0] as MultiMeshInstance3D).multimesh.instance_count
		for n in s.hierbas:
			copias += n.multimesh.instance_count
	return {"sectores": hay.values().filter(func(s: Sector) -> bool: return s.va == Va.PUESTO).size(), "plantas": copias}
