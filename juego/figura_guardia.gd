class_name FiguraGuardia
extends Operador
## Un guardia del valle: ropa gris sin insignias, pasamontañas y fusil corto en las manos.

var apunta := false        ## con el fusil al hombro; si no, lo lleva bajo
var con_placa := false     ## chaleco con placa, para reconocerlo con el telémetro
var es_jefe := false       ## abrigo claro y boina: se lo reconoce de lejos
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
	return Colores.tela(Color("8a7f68") if es_jefe else Color("4a4c4e"))


func _tela_mangas() -> Material:
	return _ropa()


func _cuchillo(_m: Molde) -> void:
	pass


func _armas_de_apoyo() -> void:
	pass


func _torso() -> void:
	var m := Molde.new()
	var abrigo := Colores.tela(Color("b3a688") if es_jefe else Color("3b4044"))
	var correa := Colores.tela(Color("26282a"))
	m.poner(Molde.tubo([[-0.16, 0.165, 0.125], [-0.04, 0.180, 0.135], [0.20, 0.180, 0.130], [0.36, 0.195, 0.135], [0.47, 0.210, 0.132], [0.54, 0.192, 0.115], [0.60, 0.118, 0.090], [0.655, 0.078, 0.082]]), abrigo)
	if con_placa:
		m.poner(Molde.tubo([[0.12, 0.196, 0.152], [0.16, 0.206, 0.166], [0.47, 0.206, 0.166], [0.51, 0.176, 0.142]], 3.6), Colores.tela(Color("6d6650")))
	# Pechera con cargadores
	m.poner(Molde.tubo([[0.14, 0.190, 0.146], [0.34, 0.196, 0.148]], 3.0), correa)
	for x: float in [-0.12, -0.04, 0.04, 0.12]:
		m.poner(Molde.bloque(Vector3(0.068, 0.17, 0.045)), correa, Transform3D(Basis(), Vector3(x, 0.245, -0.182 if con_placa else -0.160)))
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bloque(Vector3(0.040, 0.030, 0.28)), correa, Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3(lado * 0.115, 0.555, 0.0)))
	m.poner(Molde.tubo([[-0.01, 0.186, 0.142], [0.035, 0.186, 0.142]], 2.4), correa)
	m.en(_cuerpo)


## Solo un bolso chico, para distinguirlo de lejos del operador.
func _mochila() -> void:
	var m := Molde.new()
	m.poner(Molde.tubo([[0.16, 0.12, 0.05, 0, 0.18], [0.20, 0.13, 0.06, 0, 0.18], [0.42, 0.13, 0.06, 0, 0.18], [0.47, 0.10, 0.04, 0, 0.17]], 3.5), Colores.tela(Color("33302a")))
	m.en(_cuerpo)


func _cabeza() -> void:
	_cuello.position.y = 0.69
	_cuerpo.add_child(_cuello)
	var m := Molde.new()
	var tejido := Colores.tela(Color("202224"))
	m.poner(Molde.tubo([[-0.05, 0.062, 0.070], [0.0, 0.066, 0.082, 0, -0.012], [0.05, 0.080, 0.099, 0, -0.010], [0.13, 0.085, 0.104, 0, -0.004], [0.19, 0.070, 0.085], [0.222, 0.036, 0.044], [0.230, 0.008, 0.010]], 2.1, 18), tejido)
	m.poner(Molde.bloque(Vector3(0.098, 0.026, 0.016), 4.0), Colores.liso(Color("8a654d"), 0.75), Transform3D(Basis(), Vector3(0, 0.082, -0.104)))
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bola(0.007, 0.006, 0.004), Colores.liso(Color("1d1814"), 0.3), Transform3D(Basis(), Vector3(lado * 0.028, 0.082, -0.112)))
	m.poner(Molde.tubo([[0.118, 0.087, 0.107, 0, -0.004], [0.150, 0.087, 0.107, 0, -0.004]], 2.1, 18), Colores.tela(Color("2f3336")))
	if es_jefe:
		m.poner(Molde.tubo([[0.170, 0.094, 0.112], [0.196, 0.128, 0.136, 0.016, 0], [0.226, 0.122, 0.128, 0.022, 0], [0.246, 0.060, 0.064, 0.018, 0]], 2.0, 20), Colores.tela(Color("8c2f2a")))
	m.en(_cuello)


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


func animar(rapidez: float, delta: float, postura := 0, ladear := 0.0, mirada := Vector2.ZERO) -> void:
	super(rapidez, delta, postura, ladear, mirada)
	_rifle_manos.visible = true
	_rifle_espalda.visible = false
	_aparato.visible = false
	_alzado = lerpf(_alzado, 1.0 if apunta else 0.0, 1.0 - exp(-6.0 * delta))
	_brazos.rotation.x += lerpf(-0.42, 0.16, _alzado)
