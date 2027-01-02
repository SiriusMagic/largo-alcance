class_name FiguraGuardia
extends Muneco
## Un talibán: túnica larga, chaleco con cargadores, turbante o pakol y fusil corto en las manos.

const TONOS: Array[Dictionary] = [
	{"ropa": "7f7862", "chaleco": "3a3f3a", "tocado": "1f1f21"},
	{"ropa": "4e5650", "chaleco": "5d4a35", "tocado": "8e8066", "boina": true},
	{"ropa": "34373a", "chaleco": "5a5a42", "tocado": "2b2a2c"},
	{"ropa": "6b5a45", "chaleco": "33362f", "tocado": "a39a86"},
	{"ropa": "8c877a", "chaleco": "2e2b27", "tocado": "4b3b2d", "boina": true},
	{"ropa": "56503f", "chaleco": "46382c", "tocado": "5c5f63"},
]
const EN_SELVA: Array[Dictionary] = [
	{"ropa": "4a5236", "chaleco": "2f3326", "tocado": "3c4a2c", "gorra": true},
	{"ropa": "5a4a34", "chaleco": "3d4030", "tocado": "7a2f26", "gorra": true},
	{"ropa": "39443a", "chaleco": "54452f", "tocado": "23282a", "gorra": true},
	{"ropa": "6a6446", "chaleco": "2b2f2a", "tocado": "4e5a34", "gorra": true},
]
## Milicianos de la nieve: parkas claras, chaleco y gorro de piel
const EN_NIEVE: Array[Dictionary] = [
	{"ropa": "c4cbd1", "chaleco": "5b625f", "tocado": "8d857a", "piel": true},
	{"ropa": "a7b0b8", "chaleco": "474c50", "tocado": "d5dade", "piel": true},
	{"ropa": "d9dee2", "chaleco": "6b6a5c", "tocado": "4e463f", "piel": true},
	{"ropa": "8b97a3", "chaleco": "3d4347", "tocado": "bfc5c9", "piel": true},
]
const JEFE := {"ropa": "b9ae95", "chaleco": "7d6a4c", "tocado": "ded8c8"}

var variante := 0
var de_selva := false      ## contrabandista: camisa, chaleco y gorra
var de_nieve := false      ## miliciano: parka y gorro de piel

var apunta := false        ## con el fusil al hombro; si no, lo lleva bajo
var con_placa := false     ## chaleco con placa, para reconocerlo con el telémetro
var es_jefe := false       ## ropa clara y turbante blanco: se lo reconoce de lejos
var sin_fusil := false     ## lo soltó y corre
var _alzado := 0.0


func _ready() -> void:
	super()
	_rifle_manos.position = Vector3(0.06, -0.10, -0.42)


## La derecha en la empuñadura y la izquierda en el guardamanos.
func _agarre(lado: float) -> Array[Vector3]:
	if lado > 0.0:
		return [Vector3(0.290, -0.250, 0.03), Vector3(0.078, -0.180, -0.100)]
	return [Vector3(-0.225, -0.235, -0.14), Vector3(0.030, -0.140, -0.400)]


func _ropa() -> Material:
	return Colores.tela(Color(_tono().ropa))


func _tela_mangas() -> Material:
	return _ropa()


func _tela_guante() -> Material:
	return Colores.liso(_piel(), 0.75)


func _tono() -> Dictionary:
	return tono_de(variante, es_jefe, de_selva, de_nieve)


static func tono_de(cual: int, jefe: bool, selva: bool, nieve: bool) -> Dictionary:
	if nieve:
		return EN_NIEVE[cual % EN_NIEVE.size()]
	return JEFE if jefe else (EN_SELVA[cual % EN_SELVA.size()] if selva else TONOS[cual % TONOS.size()])


func _piel() -> Color:
	return [Color("8a654d"), Color("9a7258"), Color("7a5641")][variante % 3]


func _cuchillo(_en: Node3D) -> void:
	pass


func _armas_de_apoyo() -> void:
	pass


## Túnica larga y chaleco con cargadores.
func _torso() -> void:
	var m := Molde.new()
	var tela := _ropa()
	var chaleco := Colores.tela(Color(_tono().chaleco))
	var correa := Colores.tela(Color("26282a"))
	m.poner(Molde.tubo([[-0.20, 0.190, 0.150], [-0.04, 0.178, 0.134], [0.20, 0.180, 0.130], [0.36, 0.195, 0.135], [0.47, 0.208, 0.130], [0.54, 0.190, 0.114], [0.60, 0.112, 0.086], [0.640, 0.072, 0.076]]), tela)
	m.poner(Molde.tubo([[0.06, 0.188, 0.142], [0.20, 0.190, 0.142], [0.44, 0.204, 0.142], [0.53, 0.150, 0.118]], 2.4), chaleco)
	if con_placa:
		m.poner(Molde.tubo([[0.12, 0.200, 0.156], [0.16, 0.210, 0.170], [0.47, 0.210, 0.170], [0.51, 0.180, 0.146]], 3.6), Colores.tela(Color("6d6650")))
	for x: float in [-0.12, -0.04, 0.04, 0.12]:
		m.poner(Molde.bloque(Vector3(0.066, 0.17, 0.045)), correa, Transform3D(Basis(), Vector3(x, 0.235, -0.186 if con_placa else -0.158)))
	m.poner(Molde.tubo([[-0.02, 0.184, 0.142], [0.025, 0.184, 0.142]], 2.4), correa)
	if variante % 3 == 1 and not es_jefe:
		# Manta cruzada al hombro
		m.poner(Molde.tubo([[-0.26, 0.050, 0.170], [0.0, 0.060, 0.185], [0.26, 0.050, 0.170]], 3.0), Colores.tela(Color(_tono().tocado).darkened(0.25)), Transform3D(Basis(Vector3.BACK, 0.62), Vector3(0.02, 0.30, 0.0)))
	m.en(_cuerpo)


func _mochila() -> void:
	pass


## Pantalón ancho, con el faldón de la túnica sobre el muslo, y sandalias.
func _pierna(lado: float) -> void:
	var tela := _ropa()
	var muslo := Node3D.new()
	muslo.position = Vector3(lado * 0.088, -0.05, 0)
	_cuerpo.add_child(muslo)
	var m := Molde.new()
	m.poner(Molde.tubo([[-MUSLO, 0.078, 0.084], [-0.30, 0.090, 0.098], [0.02, 0.092, 0.104]]), tela)
	m.poner(Molde.tubo([[-0.37, 0.112, 0.128], [-0.18, 0.104, 0.122], [0.03, 0.096, 0.112]]), tela)
	m.en(muslo)
	var rodilla := Node3D.new()
	rodilla.position.y = -MUSLO
	muslo.add_child(rodilla)
	var c := Molde.new()
	c.poner(Molde.tubo([[-0.36, 0.062, 0.068], [-0.31, 0.082, 0.088], [-0.12, 0.086, 0.092], [0.03, 0.076, 0.082]]), tela)
	c.poner(Molde.tubo([[-CANILLA - 0.045, 0.044, 0.122, 0, -0.048], [-CANILLA, 0.044, 0.115, 0, -0.045], [-0.36, 0.040, 0.050, 0, 0.0]], 2.6), Colores.liso(Color("3a2c21"), 0.8))
	c.en(rodilla)
	_muslos.append(muslo)
	_rodillas.append(rodilla)


func _cabeza() -> void:
	_cuello.position.y = 0.69
	_cuerpo.add_child(_cuello)
	var m := Molde.new()
	var piel := Colores.liso(_piel(), 0.75)
	var pelo := Colores.tela(Color("77716a") if es_jefe or variante % 7 == 3 else Color("231b16"))
	m.poner(Molde.tubo([[-0.05, 0.056, 0.060], [-0.015, 0.063, 0.080, 0, -0.014], [0.04, 0.074, 0.090, 0, -0.010], [0.11, 0.077, 0.094, 0, -0.008], [0.16, 0.074, 0.090, 0, -0.004]], 2.2, 16), piel)
	m.poner(Molde.tubo([[-0.085, 0.026, 0.026, 0, -0.066], [-0.045, 0.052, 0.050, 0, -0.050], [0.000, 0.073, 0.088, 0, -0.018], [0.040, 0.0765, 0.0900, 0, -0.012]], 2.2, 16), pelo)
	m.poner(Molde.tubo([[0.026, 0.012, 0.008, 0, -0.101], [0.033, 0.0135, 0.013, 0, -0.103], [0.062, 0.008, 0.009, 0, -0.101]], 2.0, 8), piel)
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bola(0.008, 0.006, 0.004), Colores.liso(Color("1d1814"), 0.3), Transform3D(Basis(), Vector3(lado * 0.029, 0.060, -0.098)))
		m.poner(Molde.bloque(Vector3(0.030, 0.007, 0.012), 4.0), pelo, Transform3D(Basis(Vector3.BACK, lado * 0.08), Vector3(lado * 0.030, 0.073, -0.098)))
	poner_tocado(m, _tono(), _ropa())
	m.en(_cuello)

## Lo que lleva en la cabeza según su tono: gorro de piel, gorra, pakol o turbante. El centro es la base del cráneo.
static func poner_tocado(m: Molde, tono: Dictionary, ropa: Material) -> void:
	var tocado := Colores.tela(Color(tono.tocado))
	if tono.get("piel", false):
		# Gorro de piel con orejeras y la capucha de la parka caída atrás
		m.poner(Molde.tubo([[0.075, 0.086, 0.104, 0, 0.004], [0.100, 0.104, 0.122, 0, 0.002], [0.160, 0.106, 0.124], [0.205, 0.092, 0.108], [0.225, 0.040, 0.048]], 2.4, 18), tocado)
		for lado: float in [-1.0, 1.0]:
			m.poner(Molde.tubo([[-0.055, 0.012, 0.030], [-0.02, 0.020, 0.044], [0.10, 0.022, 0.050]], 2.2, 10), tocado, Transform3D(Basis(Vector3.BACK, -lado * 0.10), Vector3(lado * 0.088, 0.0, 0.012)))
		m.poner(Molde.tubo([[-0.10, 0.110, 0.105, 0, 0.030], [-0.03, 0.125, 0.120, 0, 0.045], [0.03, 0.105, 0.085, 0, 0.075]], 2.2, 16), ropa)
	elif tono.get("gorra", false):
		m.poner(Molde.tubo([[0.098, 0.083, 0.100, 0, -0.004], [0.140, 0.086, 0.102, 0, -0.002], [0.185, 0.070, 0.084], [0.205, 0.030, 0.036]], 2.0, 18), tocado)
		m.poner(Molde.bloque(Vector3(0.150, 0.012, 0.100), 3.0), tocado, Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, 0.106, -0.140)))
	elif tono.get("boina", false):
		# Pakol: lana enrollada con la copa plana
		m.poner(Molde.tubo([[0.095, 0.088, 0.106], [0.110, 0.100, 0.118], [0.140, 0.101, 0.119], [0.155, 0.090, 0.108]], 2.0, 18), tocado)
		m.poner(Molde.tubo([[0.150, 0.088, 0.106], [0.196, 0.092, 0.110], [0.206, 0.060, 0.074]], 2.0, 18), tocado)
	else:
		# Turbante: vueltas de tela cruzadas y la punta que cae atrás
		for k in 3:
			m.poner(Molde.tubo([[-0.026, 0.086, 0.104], [-0.010, 0.106, 0.124], [0.014, 0.106, 0.124], [0.030, 0.082, 0.098]], 2.0, 18), tocado, Transform3D(Basis(Vector3(0.4 - 0.4 * k, 0, 0.35 * (k - 1.0)).normalized(), 0.20) if k != 1 else Basis(), Vector3(0, 0.118 + k * 0.032, 0)))
		m.poner(Molde.tubo([[0.17, 0.078, 0.094], [0.225, 0.050, 0.060], [0.236, 0.012, 0.015]], 2.0, 16), tocado)
		m.poner(Molde.bloque(Vector3(0.060, 0.26, 0.016), 4.0), tocado, Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0.045, 0.02, 0.122)))


static var _lejanas := {}

## La figura entera en una sola malla, para los que se ven chicos: un dibujo por persona y no treinta.
static func lejana(tono: int, jefe: bool, selva := false, nieve := false) -> ArrayMesh:
	var clave := -1 if jefe else (100 + tono % EN_SELVA.size() if selva else tono % TONOS.size())
	if nieve:
		clave = 200 + tono % EN_NIEVE.size()
	if _lejanas.has(clave):
		return _lejanas[clave]
	var t: Dictionary = EN_NIEVE[clave - 200] if nieve else (JEFE if jefe else (EN_SELVA[clave - 100] if selva else TONOS[clave]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pon := func(malla: Mesh, color: Color, lugar: Transform3D) -> void:
		st.set_color(color.srgb_to_linear())
		var caras := malla.get_faces()
		for i in range(0, caras.size(), 3):
			var a := lugar * caras[i]
			var b := lugar * caras[i + 1]
			var c := lugar * caras[i + 2]
			var n := (c - a).cross(b - a).normalized()
			for v: Vector3 in [a, b, c]:
				st.set_normal(n)
				st.add_vertex(v)
	var ropa := Color(t.ropa)
	for lado: float in [-1.0, 1.0]:
		pon.call(Molde.tubo([[0.0, 0.05, 0.10], [0.12, 0.075, 0.08], [0.52, 0.095, 0.105]], 2.0, 6), ropa, Transform3D(Basis(), Vector3(lado * 0.10, 0, 0)))
		var brazo := Molde.barra(Vector3(lado * 0.21, 1.42, 0), Vector3(lado * 0.24, 1.18, -0.08), 0.066, 0.055, 6)
		pon.call(brazo[0], ropa, brazo[1])
		var mano := Molde.barra(Vector3(lado * 0.24, 1.18, -0.08), Vector3(lado * 0.04, 1.16, -0.30), 0.052, 0.036, 6)
		pon.call(mano[0], ropa, mano[1])
	pon.call(Molde.tubo([[0.50, 0.205, 0.17], [0.90, 0.180, 0.14], [1.30, 0.195, 0.13], [1.46, 0.185, 0.11], [1.53, 0.08, 0.08]], 2.0, 9), ropa, Transform3D.IDENTITY)
	pon.call(Molde.tubo([[0.98, 0.192, 0.150], [1.36, 0.206, 0.150]], 2.4, 9), Color(t.chaleco), Transform3D.IDENTITY)
	pon.call(Molde.tubo([[1.55, 0.05, 0.06], [1.60, 0.07, 0.085], [1.74, 0.075, 0.09]], 2.0, 8), Color("7a5641"), Transform3D(Basis(), Vector3(0, 0, -0.01)))
	pon.call(Molde.tubo([[1.71, 0.09, 0.11], [1.76, 0.115, 0.13], [1.82, 0.10, 0.12], [1.86, 0.03, 0.04]], 2.0, 8), Color(t.tocado), Transform3D.IDENTITY)
	var fusil := Molde.barra(Vector3(0.20, 1.22, 0.10), Vector3(-0.10, 1.10, -0.62), 0.030, 0.014, 5)
	pon.call(fusil[0], Color("1c1b1a"), fusil[1])
	var malla := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	malla.surface_set_material(0, mat)
	_lejanas[clave] = malla
	return malla


## Lo mismo, sentado: para el que va en moto o en 4x4. El origen es el asiento.
static func lejana_sentada(tono: int, jefe: bool, selva := false, nieve := false) -> ArrayMesh:
	var clave := ["sentado", tono % 6, jefe, selva, nieve]
	if _lejanas.has(clave):
		return _lejanas[clave]
	var t := tono_de(tono, jefe, selva, nieve)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ropa := Color(t.ropa)
	for lado: float in [-1.0, 1.0]:
		for tramo: Array in [[Vector3(lado * 0.10, 0.06, 0), Vector3(lado * 0.24, 0.0, -0.38), 0.095, 0.075], [Vector3(lado * 0.24, 0.0, -0.38), Vector3(lado * 0.25, -0.42, -0.26), 0.075, 0.055], [Vector3(lado * 0.20, 0.55, -0.10), Vector3(lado * 0.30, 0.34, -0.26), 0.066, 0.055], [Vector3(lado * 0.30, 0.34, -0.26), Vector3(lado * 0.30, 0.22, -0.46), 0.052, 0.036]]:
			var b := Molde.barra(tramo[0], tramo[1], tramo[2], tramo[3], 6)
			Chapas._soldar(st, b[0], b[1], ropa)
	var echado := Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3.ZERO)
	Chapas._soldar(st, Molde.tubo([[-0.02, 0.190, 0.15], [0.30, 0.185, 0.14], [0.54, 0.195, 0.12], [0.62, 0.08, 0.08]], 2.0, 9), echado, ropa)
	Chapas._soldar(st, Molde.tubo([[0.10, 0.196, 0.152], [0.50, 0.206, 0.150]], 2.4, 9), echado, Color(t.chaleco))
	Chapas._soldar(st, Molde.tubo([[0.62, 0.05, 0.06], [0.68, 0.07, 0.085], [0.82, 0.075, 0.09]], 2.0, 8), Transform3D(Basis(), Vector3(0, 0, -0.15)), Color("7a5641"))
	Chapas._soldar(st, Molde.tubo([[0.79, 0.09, 0.11], [0.84, 0.115, 0.13], [0.90, 0.10, 0.12], [0.94, 0.03, 0.04]], 2.0, 8), Transform3D(Basis(), Vector3(0, 0, -0.14)), Color(t.tocado))
	var fusil := Molde.barra(Vector3(-0.20, 0.60, 0.10), Vector3(0.22, 0.05, 0.22), 0.030, 0.014, 5)
	Chapas._soldar(st, fusil[0], fusil[1], Color("1c1b1a"))
	var malla := st.commit()
	malla.surface_set_material(0, lejana(tono, jefe, selva, nieve).surface_get_material(0))
	_lejanas[clave] = malla
	return malla


## Fusil corto, sin mira ni silenciador. A lo largo de Y, con la boca hacia abajo.
func _rifle() -> Node3D:
	return hacer_carabina()


static func hacer_carabina() -> Node3D:
	var nodo := Node3D.new()
	var m := Molde.new()
	var negro := Colores.metal()
	var madera := Colores.liso(Color("5a3c25"), 0.7)
	m.poner(Molde.tubo([[0.06, 0.020, 0.032], [0.34, 0.021, 0.036]], 4.5), negro)
	m.poner(Molde.tubo([[0.34, 0.017, 0.030, 0, -0.004], [0.60, 0.020, 0.056, 0, -0.022]], 4.5), madera)
	m.poner(Molde.tubo([[-0.18, 0.020, 0.028], [0.06, 0.022, 0.032]], 4.0), madera)
	m.poner(Molde.tubo([[-0.42, 0.010, 0.010], [-0.17, 0.012, 0.012]]), negro)
	m.poner(Molde.bloque(Vector3(0.028, 0.075, 0.17), 5.0), negro, Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3(0, 0.12, -0.105)))
	m.poner(Molde.bloque(Vector3(0.030, 0.045, 0.085), 5.0), madera, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 0.30, -0.070)))
	m.poner(Molde.bloque(Vector3(0.010, 0.012, 0.045), 5.0), negro, Transform3D(Basis(), Vector3(0, -0.38, 0.030)))
	m.en(nodo)
	return nodo


var _al_mando := {}              ## cómo va sentado -> los brazos de esa postura

func animar(rapidez: float, delta: float, postura := 0, ladear := 0.0, mirada := Vector2.ZERO) -> void:
	super(rapidez, delta, postura, ladear, mirada)
	if monta != &"" and not _al_mando.has(monta):
		# Los brazos van en el pecho: se lleva la mano, que está medida desde el asiento
		var b := Node3D.new()
		b.position.y = 0.50
		_cuerpo.add_child(b)
		var en := (_cuerpo.transform * b.transform).affine_inverse()
		var manos: Array = [en * (MONTA[monta][4] as Vector3), en * (MONTA[monta][5] as Vector3)]
		var codo := func(i: int) -> Vector3:
			var hombro := Vector3(-0.20 if i == 0 else 0.20, 0, 0)
			return hombro.lerp(manos[i], 0.52) + Vector3(-0.07 if i == 0 else 0.07, -0.10, 0.03)
		_par_de_brazos(b, [codo.call(0), manos[0]], [codo.call(1), manos[1]], false)
		_al_mando[monta] = b
	for cual: StringName in _al_mando:
		(_al_mando[cual] as Node3D).visible = cual == monta
	if monta != &"":
		_rifle_espalda.visible = true
		return
	_rifle_manos.visible = not sin_fusil
	_rifle_espalda.visible = false
	_aparato.visible = false
	_alzado = lerpf(_alzado, 1.0 if apunta else 0.0, 1.0 - exp(-6.0 * delta))
	_brazos.rotation.x += lerpf(-0.42, 0.16, _alzado)
