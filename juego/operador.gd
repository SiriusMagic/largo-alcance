class_name Operador
extends Node3D
## El tirador: uniforme de camuflaje, casco con audífonos, mochila cargada y rifle al hombro.
## Todo es geometría y texturas calculadas, animado por código. Mira hacia -Z y mide 1,85 m.

const CADERA := 0.93
const MUSLO := 0.43
const CANILLA := 0.42

var _fase := 0.0
var _reposo := 0.0
var _marcha := 0.0
var _agachado := 0.0      ## 0 a 1, para pasar suave de una postura a otra
var _acostado := 0.0
var _cuerpo := Node3D.new()
var _brazos := Node3D.new()
var _cuello := Node3D.new()
var _muslos: Array[Node3D] = []
var _rodillas: Array[Node3D] = []
var _rifle_espalda: Node3D
var _rifle_manos: Node3D
var _aparato := Node3D.new()


func _ready() -> void:
	add_child(_cuerpo)
	_cuerpo.position.y = CADERA
	_torso()
	_mochila()
	_cabeza()
	_hacer_brazos()
	for lado: float in [-1.0, 1.0]:
		_pierna(lado)
	_rifle_espalda = _rifle()
	_rifle_espalda.position = Vector3(-0.285, 0.0, 0.17)
	_rifle_espalda.rotation = Vector3(0.05, 0.5, -0.07)
	_cuerpo.add_child(_rifle_espalda)
	_rifle_manos = _rifle()
	_rifle_manos.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI)    # boca al frente, mira arriba
	_rifle_manos.position = Vector3(0.07, -0.13, -0.42)
	_brazos.add_child(_rifle_manos)
	animar(0.0, 0.0)


func _torso() -> void:
	var m := Molde.new()
	var camo := Colores.camuflaje()
	var oliva := Colores.tela(Color("585640"))
	var correa := Colores.tela(Color("3d3c2e"))
	m.poner(Molde.tubo([[-0.10, 0.12, 0.10], [-0.04, 0.165, 0.125], [0.06, 0.168, 0.122], [0.20, 0.165, 0.118], [0.36, 0.185, 0.128],
		[0.47, 0.205, 0.128], [0.54, 0.190, 0.112], [0.60, 0.115, 0.085], [0.64, 0.066, 0.066]]), camo)
	m.poner(Molde.tubo([[0.58, 0.080, 0.080], [0.665, 0.064, 0.066]]), camo)
	# Chaleco con bolsillos al frente y a los lados
	m.poner(Molde.tubo([[0.14, 0.175, 0.140], [0.18, 0.190, 0.152], [0.46, 0.190, 0.152], [0.50, 0.160, 0.135]], 3.6), oliva)
	for x: float in [-0.10, 0.0, 0.10]:
		m.poner(Molde.bloque(Vector3(0.085, 0.15, 0.05)), oliva, Transform3D(Basis(), Vector3(x, 0.24, -0.17)))
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bloque(Vector3(0.06, 0.19, 0.12)), camo, Transform3D(Basis(), Vector3(lado * 0.205, 0.23, 0.02)))
		m.poner(Molde.bloque(Vector3(0.066, 0.05, 0.125)), oliva, Transform3D(Basis(), Vector3(lado * 0.206, 0.315, 0.02)))
		# Correas de la mochila sobre los hombros
		m.poner(Molde.bloque(Vector3(0.055, 0.035, 0.27)), correa, Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3(lado * 0.115, 0.555, 0.0)))
		# Hebillas y broches al frente
		m.poner(Molde.bloque(Vector3(0.034, 0.030, 0.018), 5.0), Colores.metal(), Transform3D(Basis(), Vector3(lado * 0.115, 0.485, -0.150)))
		m.poner(Molde.bloque(Vector3(0.030, 0.12, 0.012), 5.0), correa, Transform3D(Basis(), Vector3(lado * 0.115, 0.42, -0.154)))
	for y: float in [0.345, 0.375, 0.405]:
		m.poner(Molde.bloque(Vector3(0.20, 0.012, 0.010), 4.0), correa, Transform3D(Basis(), Vector3(0, y, -0.155)))
	for x: float in [-0.10, 0.0, 0.10]:
		m.poner(Molde.bloque(Vector3(0.088, 0.045, 0.056)), camo, Transform3D(Basis(), Vector3(x, 0.30, -0.17)))
		m.poner(Molde.bloque(Vector3(0.018, 0.075, 0.060), 5.0), correa, Transform3D(Basis(), Vector3(x, 0.265, -0.17)))
	# Cinturón con cartucheras
	m.poner(Molde.tubo([[-0.01, 0.178, 0.135], [0.045, 0.178, 0.135]], 2.6), correa)
	for sitio: Array in [[0.95, 0.13], [0.35, 0.12], [-0.35, 0.12], [-0.95, 0.13]]:
		var a: float = sitio[0]
		var alto: float = sitio[1]
		var donde := Vector3(sin(a) * 0.205, -0.045, cos(a) * 0.165)
		m.poner(Molde.bloque(Vector3(0.10, alto, 0.065)), camo, Transform3D(Basis(Vector3.UP, a), donde))
		m.poner(Molde.bloque(Vector3(0.105, 0.045, 0.072)), oliva, Transform3D(Basis(Vector3.UP, a), donde + Vector3(0, alto * 0.5 - 0.015, 0)))
	m.en(_cuerpo)
	var parche := MeshInstance3D.new()
	var tela := QuadMesh.new()
	tela.size = Vector2(0.080, 0.047)
	parche.mesh = tela
	parche.material_override = Colores.parche()
	parche.position = Vector3(0.0, 0.445, -0.1555)
	parche.rotation.y = PI
	_cuerpo.add_child(parche)


func _mochila() -> void:
	var m := Molde.new()
	var camo := Colores.camuflaje()
	var oliva := Colores.tela(Color("5c5a42"))
	var correa := Colores.tela(Color("38372a"))
	m.poner(Molde.tubo([[0.10, 0.150, 0.085, 0, 0.255], [0.13, 0.172, 0.105, 0, 0.255], [0.44, 0.172, 0.105, 0, 0.255], [0.58, 0.155, 0.090, 0, 0.245], [0.63, 0.110, 0.055, 0, 0.235]], 3.8, 20), camo)
	# Bolsillo grande abajo y otro arriba
	m.poner(Molde.tubo([[0.125, 0.125, 0.040, 0, 0.365], [0.145, 0.140, 0.055, 0, 0.365], [0.325, 0.140, 0.052, 0, 0.360], [0.355, 0.118, 0.032, 0, 0.355]], 4.5, 20), camo)
	m.poner(Molde.tubo([[0.385, 0.115, 0.025, 0, 0.355], [0.400, 0.130, 0.036, 0, 0.355], [0.525, 0.125, 0.032, 0, 0.345], [0.550, 0.100, 0.018, 0, 0.335]], 4.5, 20), camo)
	# Cierres, cintas y asa
	for y: float in [0.185, 0.225, 0.265]:
		m.poner(Molde.bloque(Vector3(0.262, 0.016, 0.012), 4.0), oliva, Transform3D(Basis(), Vector3(0, y, 0.418)))
	m.poner(Molde.bloque(Vector3(0.355, 0.022, 0.225), 5.0), correa, Transform3D(Basis(), Vector3(0, 0.372, 0.255)))
	m.poner(Molde.bloque(Vector3(0.24, 0.010, 0.012), 4.0), correa, Transform3D(Basis(), Vector3(0, 0.537, 0.374)))
	for x: float in [-0.075, 0.075]:
		m.poner(Molde.bloque(Vector3(0.024, 0.20, 0.014), 4.0), correa, Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(x, 0.285, 0.420)))
		m.poner(Molde.bloque(Vector3(0.034, 0.026, 0.022), 5.0), Colores.metal(), Transform3D(Basis(), Vector3(x, 0.335, 0.420)))
	var asa := Molde.barra(Vector3(-0.045, 0.62, 0.235), Vector3(0.045, 0.62, 0.235), 0.011, 0.011)
	m.poner(asa[0], correa, (asa[1] as Transform3D).translated(Vector3(0, 0.025, 0)))
	# Cartuchos en sus presillas
	for grupo: float in [-0.082, 0.082]:
		m.poner(Molde.bloque(Vector3(0.108, 0.052, 0.020), 5.0), oliva, Transform3D(Basis(), Vector3(grupo, 0.158, 0.420)))
		for i in 4:
			var x := grupo + (i - 1.5) * 0.025
			m.poner(Molde.tubo([[0.0, 0.0085, 0.0085], [0.058, 0.0085, 0.0085], [0.068, 0.0055, 0.0055]], 2.0, 8), Colores.laton(), Transform3D(Basis(), Vector3(x, 0.142, 0.434)))
			m.poner(Molde.tubo([[0.066, 0.0052, 0.0052], [0.084, 0.0035, 0.0035], [0.092, 0.0008, 0.0008]], 2.0, 8), Colores.cobre(), Transform3D(Basis(), Vector3(x, 0.142, 0.434)))
	# Cantimplora en su funda, del lado derecho
	m.poner(Molde.tubo([[0.13, 0.040, 0.052, 0.225, 0.26], [0.15, 0.050, 0.062, 0.225, 0.26], [0.27, 0.050, 0.062, 0.225, 0.26], [0.28, 0.046, 0.058, 0.225, 0.26]], 2.8), oliva)
	m.poner(Molde.tubo([[0.27, 0.044, 0.055, 0.225, 0.26], [0.33, 0.043, 0.053, 0.225, 0.26], [0.365, 0.020, 0.022, 0.225, 0.26]], 2.6), Colores.tela(Color("474a35")))
	m.poner(Molde.tubo([[0.36, 0.022, 0.022, 0.225, 0.26], [0.395, 0.022, 0.022, 0.225, 0.26]]), Colores.metal())
	# Colchoneta enrollada abajo, con dos correas
	var tumbada := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.225, 0.045, 0.30))
	m.poner(Molde.tubo([[0.0, 0.070, 0.070], [0.008, 0.078, 0.078], [0.442, 0.078, 0.078], [0.45, 0.070, 0.070]], 2.0, 18), Colores.tela(Color("4c5139")), tumbada)
	for r: float in [0.052, 0.034, 0.016]:
		m.poner(Molde.tubo([[-0.003, r, r], [0.0, r + 0.004, r + 0.004]], 2.0, 16), correa if r > 0.04 or r < 0.02 else Colores.tela(Color("4c5139")), tumbada)
	for x: float in [-0.12, 0.12]:
		m.poner(Molde.tubo([[0.0, 0.082, 0.082], [0.026, 0.082, 0.082]], 2.0, 18), correa, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + 0.013, 0.045, 0.30)))
	m.en(_cuerpo)
	# Parche de bandera
	var parche := MeshInstance3D.new()
	var tela := QuadMesh.new()
	tela.size = Vector2(0.105, 0.062)
	parche.mesh = tela
	parche.material_override = Colores.parche()
	parche.position = Vector3(0, 0.472, 0.3895)
	parche.rotation.x = -0.10
	_cuerpo.add_child(parche)


func _cabeza() -> void:
	_cuello.position.y = 0.695
	_cuerpo.add_child(_cuello)
	var m := Molde.new()
	var camo := Colores.camuflaje()
	var negro := Colores.metal()
	var oliva := Colores.tela(Color("4e4d39"))
	m.poner(Molde.tubo([[-0.05, 0.056, 0.060], [-0.03, 0.057, 0.066], [-0.015, 0.063, 0.080, 0, -0.014], [0.04, 0.074, 0.090, 0, -0.010], [0.11, 0.077, 0.094, 0, -0.008], [0.19, 0.079, 0.100, 0, -0.01]], 2.2, 18), Colores.liso(Color("8a654d"), 0.75))
	# Cara: barba, nariz, cejas, ojos y boca
	var piel := Colores.liso(Color("8f6a51"), 0.75)
	var pelo := Colores.tela(Color("2c211a"))
	m.poner(Molde.tubo([[-0.050, 0.034, 0.040, 0, -0.050], [-0.030, 0.060, 0.074, 0, -0.030], [0.005, 0.071, 0.088, 0, -0.014], [0.034, 0.0725, 0.0875, 0, -0.011]], 2.2, 18), pelo)
	m.poner(Molde.tubo([[0.000, 0.012, 0.004, 0, -0.1000], [0.006, 0.021, 0.004, 0, -0.1000], [0.012, 0.018, 0.003, 0, -0.0990]], 2.0, 12), Colores.liso(Color("85574a"), 0.7))
	m.poner(Molde.tubo([[0.026, 0.012, 0.008, 0, -0.101], [0.033, 0.0135, 0.013, 0, -0.103], [0.062, 0.008, 0.009, 0, -0.101]], 2.0, 10), piel)
	m.poner(Molde.tubo([[0.018, 0.028, 0.005, 0, -0.0975], [0.024, 0.021, 0.006, 0, -0.0975]], 2.0, 12), pelo)
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bola(0.0120, 0.0052, 0.005), Colores.liso(Color("b9b2a6"), 0.4), Transform3D(Basis(Vector3.UP, -lado * 0.25), Vector3(lado * 0.030, 0.058, -0.0945)))
		m.poner(Molde.bola(0.0055, 0.0054, 0.004), Colores.liso(Color("2b2420"), 0.3), Transform3D(Basis(), Vector3(lado * 0.029, 0.058, -0.0985)))
		m.poner(Molde.bloque(Vector3(0.030, 0.006, 0.012), 4.0), pelo, Transform3D(Basis(Vector3.BACK, lado * 0.10), Vector3(lado * 0.030, 0.0695, -0.097)))
	# Casco: cúpula, borde y corte alto en las orejas
	m.poner(Molde.tubo([[0.085, 0.102, 0.118, 0, 0.012], [0.12, 0.113, 0.135, 0, 0.006], [0.17, 0.116, 0.139, 0, 0.0], [0.215, 0.106, 0.127], [0.250, 0.080, 0.096], [0.272, 0.042, 0.052], [0.277, 0.010, 0.012]], 2.15, 20), camo)
	m.poner(Molde.tubo([[0.078, 0.104, 0.120, 0, 0.012], [0.094, 0.108, 0.126, 0, 0.010]], 2.15, 20), oliva)
	# Cintas y contrapeso atrás
	m.poner(Molde.bloque(Vector3(0.085, 0.05, 0.030), 5.0), oliva, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.155, 0.137)))
	m.poner(Molde.bloque(Vector3(0.150, 0.014, 0.020), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.118, 0.128)))
	m.poner(Molde.bloque(Vector3(0.05, 0.010, 0.15), 5.0), oliva, Transform3D(Basis(), Vector3(0, 0.274, 0.0)))
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bloque(Vector3(0.012, 0.022, 0.13), 5.0), negro, Transform3D(Basis(), Vector3(lado * 0.117, 0.152, -0.005)))
		# Audífonos
		m.poner(Molde.tubo([[0.0, 0.034, 0.042], [0.012, 0.040, 0.050], [0.038, 0.036, 0.046], [0.044, 0.026, 0.034]], 2.6), oliva,
			Transform3D(Basis(Vector3.BACK, -lado * PI * 0.5), Vector3(lado * 0.078, 0.072, 0.008)))
		m.poner(Molde.bloque(Vector3(0.012, 0.075, 0.016), 5.0), negro, Transform3D(Basis(), Vector3(lado * 0.118, 0.115, 0.018)))
	# Micrófono y soporte al frente
	var micro := Molde.barra(Vector3(-0.115, 0.05, -0.01), Vector3(-0.040, 0.000, -0.108), 0.004, 0.004, 6)
	m.poner(micro[0], negro, micro[1])
	m.poner(Molde.bloque(Vector3(0.045, 0.045, 0.025), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.165, -0.140)))
	m.en(_cuello)


## La tela de mangas y pantalón. Los guardias la cambian.
func _ropa() -> Material:
	return Colores.camuflaje()


## Codo y mano de cada brazo, desde los hombros.
func _agarre(lado: float) -> Array[Vector3]:
	return [Vector3(lado * 0.300, -0.255, 0.01), Vector3(lado * 0.095, -0.215, -0.265)]


func _hacer_brazos() -> void:
	_brazos.position.y = 0.50
	_cuerpo.add_child(_brazos)
	var m := Molde.new()
	var camo := _ropa()
	var guante := Colores.tela(Color("6b5c45"))
	for lado: float in [-1.0, 1.0]:
		var hombro := Vector3(lado * 0.200, 0.0, 0.0)
		var codo := _agarre(lado)[0]
		var mano := _agarre(lado)[1]
		m.poner(Molde.bola(0.078, 0.072, 0.078), camo, Transform3D(Basis(), hombro))
		for tramo: Array in [[hombro, codo, 0.070, 0.054], [codo, mano, 0.056, 0.037]]:
			var b := Molde.barra(tramo[0], tramo[1], tramo[2], tramo[3], 12)
			m.poner(b[0], camo, b[1])
		m.poner(Molde.bola(0.056, 0.056, 0.056), camo, Transform3D(Basis(), codo))
		m.poner(Molde.bola(0.040, 0.034, 0.050), guante, Transform3D(Basis(), mano + Vector3(-lado * 0.012, 0, -0.03)))
		# Bolsillo en la manga
		m.poner(Molde.bloque(Vector3(0.030, 0.105, 0.085), 5.0), Colores.tela(Color("5f5c44")), Transform3D(Basis(Vector3.BACK, lado * 0.34), Vector3(lado * 0.292, -0.095, 0.0)))
	m.en(_brazos)
	# Lo que lleva en las manos de pie: el telémetro
	var t := Molde.new()
	t.poner(Molde.bloque(Vector3(0.135, 0.085, 0.13), 5.0), Colores.metal())
	for x: float in [-0.036, 0.036]:
		t.poner(Molde.tubo([[0.0, 0.026, 0.026], [0.05, 0.030, 0.030]]), Colores.metal(), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, 0.008, -0.055)))
	t.en(_aparato)
	_aparato.position = Vector3(0, -0.19, -0.315)
	_brazos.add_child(_aparato)


## Para el retrato de la mochila: de pie, con el rifle cruzado al pecho y la boca hacia abajo.
func posar() -> void:
	var rifle := _rifle()
	var y := Vector3(0.70, 0.62, 0.12).normalized()          # de la boca a la culata
	var z := (Vector3(-0.45, 0.62, -0.62) - y * y.dot(Vector3(-0.45, 0.62, -0.62))).normalized()
	rifle.transform = Transform3D(Basis(y.cross(z), y, z), Vector3(-0.045, 0.17, -0.285))
	_cuerpo.add_child(rifle)
	_brazos.visible = false
	var m := Molde.new()
	var camo := Colores.camuflaje()
	var guante := Colores.tela(Color("6b5c45"))
	for datos: Array in [[1.0, Vector3(0.310, 0.245, -0.01), rifle.transform * Vector3(0.0, 0.33, -0.085)], [-1.0, Vector3(-0.300, 0.255, -0.04), rifle.transform * Vector3(0.0, -0.10, -0.045)]]:
		var hombro := Vector3((datos[0] as float) * 0.200, 0.50, 0.0)
		m.poner(Molde.bola(0.080, 0.074, 0.080), camo, Transform3D(Basis(), hombro))
		for tramo: Array in [[hombro, datos[1], 0.068, 0.051], [datos[1], datos[2], 0.052, 0.036]]:
			var b := Molde.barra(tramo[0], tramo[1], tramo[2], tramo[3], 14)
			m.poner(b[0], camo, b[1])
		m.poner(Molde.bola(0.052, 0.052, 0.052), camo, Transform3D(Basis(), datos[1]))
		var mano := Transform3D(rifle.basis, datos[2])
		m.poner(Molde.bola(0.042, 0.046, 0.036), guante, mano)
		for k in 4:
			var dedo := Molde.barra(Vector3(0.036, -0.030 + k * 0.021, -0.012), Vector3(0.026, -0.032 + k * 0.021, 0.034), 0.0115, 0.0095, 8)
			m.poner(dedo[0], guante, mano * (dedo[1] as Transform3D))
			var otro := Molde.barra(Vector3(-0.036, -0.030 + k * 0.021, -0.012), Vector3(-0.026, -0.032 + k * 0.021, 0.034), 0.0115, 0.0095, 8)
			m.poner(otro[0], guante, mano * (otro[1] as Transform3D))
	m.en(_cuerpo)
	_rifle_espalda.queue_free()
	_rifle_espalda = Node3D.new()
	_cuerpo.add_child(_rifle_espalda)


func _pierna(lado: float) -> void:
	var camo := _ropa()
	var correa := Colores.tela(Color("38372a"))
	var muslo := Node3D.new()
	muslo.position = Vector3(lado * 0.088, -0.05, 0)
	_cuerpo.add_child(muslo)
	var m := Molde.new()
	m.poner(Molde.tubo([[-MUSLO, 0.062, 0.068], [-0.30, 0.076, 0.082], [-0.12, 0.090, 0.098], [0.0, 0.092, 0.102], [0.05, 0.070, 0.085]]), camo)
	m.poner(Molde.bloque(Vector3(0.05, 0.15, 0.12)), camo, Transform3D(Basis(), Vector3(lado * 0.080, -0.24, 0.015)))
	if lado > 0.0:
		# Pistolera con dos correas al muslo
		for y: float in [-0.12, -0.215]:
			m.poner(Molde.tubo([[y - 0.014, 0.095, 0.103], [y + 0.014, 0.097, 0.105]]), correa)
		m.poner(Molde.tubo([[-0.29, 0.016, 0.028, 0.118, 0.01], [-0.26, 0.020, 0.040, 0.118, 0.01], [-0.10, 0.022, 0.048, 0.118, 0.01]], 4.0), Colores.metal())
		m.poner(Molde.bloque(Vector3(0.030, 0.085, 0.040), 5.0), Colores.metal(), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.118, -0.065, 0.050)))
	else:
		m.poner(Molde.tubo([[-0.175, 0.094, 0.101], [-0.150, 0.095, 0.103]]), correa)
	m.en(muslo)
	var rodilla := Node3D.new()
	rodilla.position.y = -MUSLO
	muslo.add_child(rodilla)
	var c := Molde.new()
	c.poner(Molde.tubo([[-0.33, 0.050, 0.056], [-0.27, 0.060, 0.066, 0, 0.006], [-0.13, 0.066, 0.074, 0, 0.012], [0.0, 0.062, 0.068], [0.05, 0.050, 0.055]]), camo)
	c.poner(Molde.tubo([[-0.055, 0.050, 0.030, 0, -0.050], [0.0, 0.058, 0.036, 0, -0.050], [0.055, 0.046, 0.026, 0, -0.046]], 3.0), Colores.tela(Color("4e4d39")))
	c.poner(Molde.tubo([[-0.045, 0.069, 0.073], [-0.030, 0.069, 0.073]]), correa)
	# Bota
	var bota := Colores.tela(Color("5a4936"))
	c.poner(Molde.tubo([[-CANILLA - 0.02, 0.046, 0.062, 0, -0.005], [-0.37, 0.050, 0.060], [-0.27, 0.056, 0.064, 0, 0.004]]), bota)
	c.poner(Molde.tubo([[-CANILLA - 0.045, 0.046, 0.128, 0, -0.050], [-CANILLA - 0.01, 0.047, 0.126, 0, -0.050], [-0.385, 0.040, 0.085, 0, -0.030]], 2.6), bota)
	c.poner(Molde.tubo([[-CANILLA - 0.062, 0.050, 0.134, 0, -0.050], [-CANILLA - 0.040, 0.050, 0.134, 0, -0.050]], 2.6), Colores.metal())
	c.en(rodilla)
	_muslos.append(muslo)
	_rodillas.append(rodilla)


## Rifle a lo largo de Y, con la boca hacia abajo. El origen queda en el cajón de mecanismos.
func _rifle() -> Node3D:
	var nodo := Node3D.new()
	var m := Molde.new()
	var negro := Colores.metal()
	var polimero := Colores.tela(Color("34372b"))
	m.poner(Molde.tubo([[0.05, 0.020, 0.034], [0.30, 0.022, 0.040], [0.36, 0.022, 0.044, 0, -0.005]], 4.5), polimero)          # cajón
	m.poner(Molde.tubo([[0.36, 0.017, 0.026, 0, 0.004], [0.50, 0.017, 0.026, 0, 0.004]], 4.5), polimero)
	m.poner(Molde.tubo([[0.49, 0.020, 0.055, 0, -0.018], [0.66, 0.021, 0.064, 0, -0.024]], 4.5), polimero)                      # culata
	m.poner(Molde.bloque(Vector3(0.045, 0.030, 0.135), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.672, -0.024)))
	m.poner(Molde.bloque(Vector3(0.036, 0.12, 0.034), 5.0), polimero, Transform3D(Basis(), Vector3(0, 0.57, 0.048)))             # apoyo de mejilla
	m.poner(Molde.bloque(Vector3(0.032, 0.050, 0.095), 5.0), polimero, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 0.33, -0.080)))  # empuñadura
	m.poner(Molde.bloque(Vector3(0.026, 0.085, 0.075), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.17, -0.068)))              # cargador
	m.poner(Molde.tubo([[-0.26, 0.019, 0.026], [0.06, 0.021, 0.031]], 4.0), polimero)                                           # guardamanos
	for y in 7:
		m.poner(Molde.bloque(Vector3(0.024, 0.014, 0.010), 5.0), negro, Transform3D(Basis(), Vector3(0, -0.22 + y * 0.085, 0.040)))
	m.poner(Molde.tubo([[-0.60, 0.0105, 0.0105], [-0.25, 0.0125, 0.0125]]), negro)                                              # cañón
	m.poner(Molde.tubo([[-0.80, 0.017, 0.017], [-0.795, 0.021, 0.021], [-0.585, 0.021, 0.021], [-0.58, 0.014, 0.014]]), negro)   # silenciador
	# Mira telescópica con sus torretas
	m.poner(Molde.tubo([[0.00, 0.030, 0.030, 0, 0.088], [0.075, 0.029, 0.029, 0, 0.088], [0.115, 0.0165, 0.0165, 0, 0.088], [0.285, 0.0165, 0.0165, 0, 0.088],
		[0.315, 0.023, 0.023, 0, 0.088], [0.375, 0.023, 0.023, 0, 0.088]], 2.0, 16), negro)
	m.poner(Molde.tubo([[0.0, 0.015, 0.015], [0.040, 0.015, 0.015]]), negro, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.200, 0.095)))
	m.poner(Molde.tubo([[0.0, 0.014, 0.014], [0.038, 0.014, 0.014]]), negro, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.010, 0.200, 0.088)))
	for y: float in [0.135, 0.265]:
		m.poner(Molde.bloque(Vector3(0.036, 0.020, 0.062), 5.0), negro, Transform3D(Basis(), Vector3(0, y, 0.065)))
	# Bípode plegado
	for lado: float in [-1.0, 1.0]:
		var pata := Molde.barra(Vector3(lado * 0.012, -0.22, -0.036), Vector3(lado * 0.024, -0.43, -0.040), 0.006, 0.005, 6)
		m.poner(pata[0], negro, pata[1])
	# Cerrojo
	var cerrojo := Molde.barra(Vector3(-0.018, 0.315, 0.012), Vector3(-0.060, 0.325, -0.010), 0.006, 0.006, 6)
	m.poner(cerrojo[0], negro, cerrojo[1])
	m.poner(Molde.bola(0.012, 0.012, 0.012), negro, Transform3D(Basis(), Vector3(-0.062, 0.326, -0.011)))
	m.en(nodo)
	return nodo


## `postura`: 0 de pie, 1 agachado, 2 acostado. `ladear` es asomarse (-1 a 1) y `mirada`, hacia dónde gira la cabeza.
func animar(rapidez: float, delta: float, postura := 0, ladear := 0.0, mirada := Vector2.ZERO) -> void:
	_fase += rapidez * delta * (1.45 if postura == 0 else 2.4)
	_reposo += delta
	var suave := 1.0 - exp(-10.0 * delta)
	_marcha = lerpf(_marcha, clampf(rapidez / 6.0, 0.0, 1.35), suave)
	_agachado = lerpf(_agachado, 1.0 if postura == 1 else 0.0, suave)
	_acostado = lerpf(_acostado, 1.0 if postura == 2 else 0.0, suave)
	var de_pie := maxf(0.0, 1.0 - _agachado - _acostado)
	var quieto := 1.0 - minf(_marcha * 2.5, 1.0)
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var giro := sin(_fase + PI * i)
		var doblar := maxf(0.0, cos(_fase + PI * i))
		var muslo := (giro * 0.62 * _marcha + (0.10 if i == 0 else -0.05) * (1.0 - minf(_marcha, 1.0))) * de_pie
		var rodilla := -doblar * 1.15 * _marcha * de_pie - 0.06 * de_pie
		# Agachado: una rodilla al suelo si está quieto, pasos cortos si avanza
		muslo += _agachado * lerpf(0.75 + giro * 0.5, 1.38 if i == 0 else -0.02, quieto)
		rodilla += _agachado * lerpf(-1.35 - doblar * 0.4, -1.38 if i == 0 else -1.5, quieto)
		muslo += _acostado * (-0.20 + giro * 0.4 * minf(_marcha * 4.0, 1.0))
		_muslos[i].rotation.x = muslo
		_muslos[i].rotation.z = _acostado * lado * 0.20 + de_pie * quieto * lado * 0.05
		_rodillas[i].rotation.x = rodilla
	_cuerpo.position.y = (CADERA - 0.03 * _marcha + absf(cos(_fase)) * 0.05 * _marcha) * de_pie + 0.56 * _agachado + 0.20 * _acostado
	var inclinar := 0.16 * _marcha * de_pie + 0.16 * _agachado + 1.36 * _acostado
	_cuerpo.rotation.x = -inclinar
	_cuerpo.rotation.z = -ladear * 0.30
	_cuerpo.position.x = ladear * 0.10
	_brazos.rotation.x = inclinar * (1.0 - 0.4 * de_pie) + 0.03 * _acostado + sin(_reposo * 1.6) * 0.012 * quieto
	_cuello.rotation.x = 1.12 * _acostado + 0.05 * _agachado
	_cuello.rotation.y = clampf(mirada.x, -1.3, 1.3) if mirada != Vector2.ZERO else sin(_reposo * 0.33) * 0.16 * quieto * de_pie
	_cuello.rotation.x += clampf(mirada.y, -0.5, 0.5)
	var en_manos := _agachado + _acostado > 0.5
	_rifle_manos.visible = en_manos
	_rifle_espalda.visible = not en_manos
	_aparato.visible = not en_manos
