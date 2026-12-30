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
var _de_apoyo := {}        ## pistola y carabina: los brazos que las sostienen
var _colgada: Node3D       ## el fusil de apoyo a la espalda
var _culata: Node3D        ## la pistola en su funda
var arma := &"rifle"       ## la que tiene lista
var alzada := false        ## apuntando o recién disparada; si no, la lleva baja
var solo_apoyo := false    ## los de tu escuadra: solo llevan el fusil, sin rifle largo ni telémetro en la mano
var sin_cabeza := false    ## en primera persona: ni cabeza, ni brazos, ni armas del cuerpo
var apunte := 0.0          ## cuánto sube o baja la vista, en radianes
var _alza := 0.0
var _posado := false       ## en un retrato: los brazos son los de `posar`
var _saque := 1.0          ## 0 recién sacada, 1 lista


## Lo que lleva puesto. Se cambia con `rehacer`.
const TRAJE := {&"patron": &"arido", &"torso": &"combate", &"guantes": &"finos", &"pantalon": &"reforzado", &"botas": &"montana", &"cuchillo": &"pavonado",
	&"arma": &"fabrica", &"parche": &"bandera", &"chaleco": &"oliva", &"rejilla": false, &"cabeza": &"casco", &"oidos": &"auricular", &"cara": &"", &"rifle": &"rifle", &"pistola": &"pistola", &"larga": &"", &"portaplacas": &"chaleco", &"filo": &"cuchillo"}
var traje: Dictionary = TRAJE


func _ready() -> void:
	_armar()


## Lo desarma y lo vuelve a armar con otra ropa.
func rehacer(nuevo: Dictionary) -> void:
	traje = nuevo
	for hijo in get_children():
		remove_child(hijo)
		hijo.queue_free()
	_cuerpo = Node3D.new()
	_brazos = Node3D.new()
	_cuello = Node3D.new()
	_aparato = Node3D.new()
	_muslos.clear()
	_rodillas.clear()
	_de_apoyo.clear()
	_posado = false
	_sentado = false
	_colgada = null
	_culata = null
	_brazos_usa = null
	_armar()


func _armar() -> void:
	add_child(_cuerpo)
	_cuerpo.position.y = CADERA
	_torso()
	_mochila()
	_de_rol()
	_panel_en_la_tapa()
	_cabeza()
	_hojarasca()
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
	_armas_de_apoyo()
	animar(0.0, 0.0)


func _torso() -> void:
	var m := Molde.new()
	var camo := _tela_torso()
	var bolsa := _camo()
	var oliva := _tela_chaleco()
	var correa := Colores.tela(Color("3d3c2e"))
	m.poner(Molde.tubo([[-0.10, 0.12, 0.10], [-0.04, 0.165, 0.125], [0.06, 0.168, 0.122], [0.20, 0.165, 0.118], [0.36, 0.185, 0.128],
		[0.47, 0.205, 0.128], [0.54, 0.190, 0.112], [0.60, 0.115, 0.085], [0.64, 0.066, 0.066]]), camo)
	m.poner(Molde.tubo([[0.58, 0.080, 0.080], [0.665, 0.064, 0.066]]), camo)
	_chaleco(m)
	# Cinturón con cartucheras
	m.poner(Molde.tubo([[-0.01, 0.178, 0.135], [0.045, 0.178, 0.135]], 2.6), correa)
	for sitio: Array in [[0.95, 0.13], [0.35, 0.12], [-0.35, 0.12], [-0.95, 0.13]]:
		var a: float = sitio[0]
		var alto: float = sitio[1]
		var donde := Vector3(sin(a) * 0.205, -0.045, cos(a) * 0.165)
		m.poner(Molde.bloque(Vector3(0.10, alto, 0.065)), bolsa, Transform3D(Basis(Vector3.UP, a), donde))
		m.poner(Molde.bloque(Vector3(0.105, 0.045, 0.072)), oliva, Transform3D(Basis(Vector3.UP, a), donde + Vector3(0, alto * 0.5 - 0.015, 0)))
	Prendas.cuello(m, traje, 0.0 if traje.get(&"portaplacas", &"chaleco") == &"" else (0.012 if traje.get(&"portaplacas") in [&"blindado_oculto", &"pechera_cuatro", &"pechera_alforjas"] else 0.030))
	m.en(_cuerpo)
	if not traje[&"cara"] in ([&""] as Array[StringName]) + Prendas.MASCARAS:
		var b := Molde.new()
		_buff(b)
		b.en(_cuerpo)
	_parche(Vector2(0.080, 0.047), Vector3(0.0, 0.445, -0.1555), Vector3(0, PI, 0))


func _chaleco(m: Molde) -> void:
	var tipo: StringName = traje.get(&"portaplacas", &"chaleco")
	if tipo == &"":
		return
	var bolsa := _camo()
	var oliva := _tela_chaleco()
	var correa := Colores.tela(Color("3d3c2e"))
	if tipo in Prendas.NUEVOS_CHALECOS:
		Prendas.chaleco(m, tipo, oliva, bolsa)
		return
	# Chaleco con bolsillos al frente y a los lados
	m.poner(Molde.tubo([[0.14, 0.175, 0.140], [0.18, 0.190, 0.152], [0.46, 0.190, 0.152], [0.50, 0.160, 0.135]], 3.6), oliva)
	if tipo == &"chaleco_pesado":
		# Hombreras, cuello y faldón
		for lado: float in [-1.0, 1.0]:
			m.poner(Molde.tubo([[-0.085, 0.060, 0.078], [0.0, 0.088, 0.098], [0.060, 0.060, 0.075]], 2.6, 16), oliva, Transform3D(Basis(Vector3.BACK, -lado * 0.35), Vector3(lado * 0.232, 0.455, 0.0)))
		m.poner(Molde.tubo([[0.545, 0.125, 0.115], [0.625, 0.112, 0.108], [0.632, 0.100, 0.096]], 2.2, 20), oliva)
		m.poner(Molde.tubo([[-0.13, 0.100, 0.020, 0, -0.150], [0.08, 0.110, 0.022, 0, -0.158]], 4.0, 18), oliva)
	for x: float in [-0.10, 0.0, 0.10]:
		m.poner(Molde.bloque(Vector3(0.085, 0.15, 0.05)), oliva, Transform3D(Basis(), Vector3(x, 0.24, -0.17)))
	for lado: float in [-1.0, 1.0]:
		if tipo != &"chaleco_ligero":
			m.poner(Molde.bloque(Vector3(0.06, 0.19, 0.12)), bolsa, Transform3D(Basis(), Vector3(lado * 0.205, 0.23, 0.02)))
			m.poner(Molde.bloque(Vector3(0.066, 0.05, 0.125)), oliva, Transform3D(Basis(), Vector3(lado * 0.206, 0.315, 0.02)))
		# Correas de la mochila sobre los hombros
		m.poner(Molde.bloque(Vector3(0.055, 0.035, 0.27)), correa, Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3(lado * 0.115, 0.555, 0.0)))
		# Hebillas y broches al frente
		m.poner(Molde.bloque(Vector3(0.034, 0.030, 0.018), 5.0), Colores.metal(), Transform3D(Basis(), Vector3(lado * 0.115, 0.485, -0.150)))
		m.poner(Molde.bloque(Vector3(0.030, 0.12, 0.012), 5.0), correa, Transform3D(Basis(), Vector3(lado * 0.115, 0.42, -0.154)))
	for y: float in [0.345, 0.375, 0.405]:
		m.poner(Molde.bloque(Vector3(0.20, 0.012, 0.010), 4.0), correa, Transform3D(Basis(), Vector3(0, y, -0.155)))
	for x: float in [-0.10, 0.0, 0.10]:
		m.poner(Molde.bloque(Vector3(0.088, 0.045, 0.056)), bolsa, Transform3D(Basis(), Vector3(x, 0.30, -0.17)))
		m.poner(Molde.bloque(Vector3(0.018, 0.075, 0.060), 5.0), correa, Transform3D(Basis(), Vector3(x, 0.265, -0.17)))


func _buff(m: Molde) -> void:
	# Buff bajado al cuello
	m.poner(Molde.tubo([[0.575, 0.098, 0.096], [0.600, 0.104, 0.102], [0.640, 0.090, 0.096], [0.690, 0.080, 0.092], [0.715, 0.074, 0.088, 0, -0.004]], 2.0, 20), Colores.tela(Color("4c4b38")))
	for k in 3:
		m.poner(Molde.tubo([[0.600 + k * 0.032, 0.103 - k * 0.007, 0.103 - k * 0.003], [0.610 + k * 0.032, 0.106 - k * 0.007, 0.106 - k * 0.003], [0.620 + k * 0.032, 0.101 - k * 0.007, 0.101 - k * 0.003]], 2.0, 20), Colores.tela(Color("5a5943")), Transform3D(Basis(Vector3.RIGHT, 0.03 - 0.03 * k), Vector3(0, 0, 0.018 - k * 0.018)))


## El parche elegido, en su sitio.
func _parche(medida: Vector2, lugar: Vector3, giro: Vector3) -> void:
	if traje[&"parche"] == &"sin_parche":
		return
	var parche := MeshInstance3D.new()
	var tela := QuadMesh.new()
	tela.size = medida if traje[&"parche"] == &"bandera" else Vector2.ONE * (medida.y * 1.45)
	parche.mesh = tela
	parche.material_override = Colores.parche_propio(traje[&"parche"])
	parche.position = lugar
	parche.rotation = giro
	_cuerpo.add_child(parche)


func _camo() -> StandardMaterial3D:
	return Colores.camuflaje(2.6, traje[&"patron"])


func _tela_torso() -> Material:
	return tela_torso(traje)


static func tela_torso(con: Dictionary) -> Material:
	match con[&"torso"]:
		&"polar":
			return Colores.tela(Color(Vestuario.PATRONES[con[&"patron"]].tonos[1]).lerp(Color("5a5a4c"), 0.4), 3.0)
		&"impermeable":
			return Colores.liso(Color(Vestuario.PATRONES[con[&"patron"]].tonos[1]).darkened(0.12), 0.66)
		&"camiseta":
			return Colores.tela(Color("8c8567"), 3.0)
		&"negra":
			return Colores.tela(Color("24282c"), 3.0)
		&"parka":
			return Colores.tela(Color("d5dadd"), 4.0)
	return Colores.camuflaje(2.6, con[&"patron"])


func _tela_chaleco() -> Material:
	match traje[&"chaleco"]:
		&"coyote":
			return Colores.tela(Color("84693f"))
		&"carbon":
			return Colores.tela(Color("34363a"))
		&"funda":
			return Colores.camuflaje(3.4, traje[&"patron"])
	return Colores.tela(Color("585640"))


func _tela_guante() -> Material:
	return tela_guante(traje)


static func tela_guante(con: Dictionary) -> Material:
	if con[&"guantes"] == &"sin_guantes":
		return Colores.liso(con.get(&"piel", Color("8a654d")), 0.75)
	return Colores.tela({&"gruesos": Color("33342f"), &"nieve_g": Color("c9cfd3")}.get(con[&"guantes"], Color("6b5c45")))


## Correa y caja de cada reloj.
static func tela_reloj(cual: StringName) -> Array:
	match cual:
		&"digital":
			return [Colores.tela(Color("9a8760"), 6.0), Colores.liso(Color("7d6d4b"), 0.6)]
		&"altimetro":
			return [Colores.liso(Color("20262b"), 0.7), Colores.liso(Color("c46a2a"), 0.4, 0.3)]
		&"acero_r":
			return [Colores.liso(Color("aeb4b8"), 0.3, 0.7), Colores.liso(Color("d5dadd"), 0.2, 0.8)]
	return [Colores.tela(Color("26272a")), Colores.metal()]


## El reloj de la muñeca izquierda, a lo largo del antebrazo.
func _reloj(m: Molde, codo: Vector3, mano: Vector3) -> void:
	var cual: StringName = traje.get(&"reloj", &"tactico")
	if cual == &"sin_reloj":
		return
	var par := tela_reloj(cual)
	var hacia := (codo - mano).normalized()
	var eje := Transform3D(Basis(Quaternion(Vector3.UP, hacia)), mano + hacia * 0.055)
	m.poner(Molde.tubo([[-0.011, 0.044, 0.044], [0.011, 0.045, 0.045]], 2.0, 16), par[0], eje)
	var sale := (Vector3(-0.8, 0.35, -0.5) - hacia * hacia.dot(Vector3(-0.8, 0.35, -0.5))).normalized()
	m.poner(Molde.tubo([[0.0, 0.019, 0.019], [0.010, 0.019, 0.019], [0.011, 0.015, 0.015]], 2.0, 16), par[1], Transform3D(Basis(Quaternion(Vector3.UP, sale)), eje.origin + sale * 0.040))


func _mochila() -> void:
	if traje.get(&"mochila", &"mochila_media") == &"":
		return
	var m := Molde.new()
	var camo := _camo()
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
	_parche(Vector2(0.105, 0.062), Vector3(0, 0.472, 0.3895), Vector3(-0.10, 0, 0))


## Lo que distingue a los de tu escuadra: la radio con su antena, la cruz del médico o el catalejo del observador.
var _panel: Node3D

func _panel_en_la_tapa() -> void:
	_panel = null
	if traje.get(&"panel", &"") == &"" or traje.get(&"mochila", &"mochila_media") == &"":
		return
	_panel = Node3D.new()
	_cuerpo.add_child(_panel)
	_panel.transform = Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 0.655, 0.285))
	var m := Molde.new()
	m.poner(Molde.bloque(Vector3(0.30, 0.016, 0.21), 8.0), Colores.polimero())
	for i in 4:
		for k in 3:
			m.poner(Molde.bloque(Vector3(0.064, 0.006, 0.058), 6.0), Colores.liso(Color("16294a"), 0.18, 0.4), Transform3D(Basis(), Vector3((i - 1.5) * 0.070, 0.011, (k - 1) * 0.064)))
	m.en(_panel)


func mostrar_panel(si: bool) -> void:
	if is_instance_valid(_panel):
		_panel.visible = si


## Traje de hojarasca: hebras de tela sobre la espalda, los hombros y la cabeza.
func _hojarasca() -> void:
	var cual: StringName = traje.get(&"capa", &"")
	if cual == &"":
		return
	var tonos: Array = [Color("8a7b52"), Color("6e6242"), Color("a3946a")] if cual == &"ghillie_arido" else [Color("4a6030"), Color("35491f"), Color("6a7d3f")]
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	for parte: Array in [[_cuerpo, 170, 0.02, 0.62], [_cuello, 46, 0.10, 0.30]]:
		var m := Molde.new()
		for i: int in parte[1]:
			var a := azar.randf_range(-0.35, PI + 0.35)
			var y := azar.randf_range(parte[2], parte[3])
			var r := Vector2(0.235, 0.41 if y < 0.60 else 0.30) if parte[0] == _cuerpo else Vector2(0.125, 0.145)
			var p := Vector3(cos(a) * r.x, y, sin(a) * r.y * (1.0 if sin(a) > 0.0 else 0.45))
			var cae := Vector3(azar.randf_range(-0.05, 0.05) + p.x * 0.18, -azar.randf_range(0.10, 0.21), azar.randf_range(-0.01, 0.05))
			var hebra := Molde.barra(p, p + cae, 0.013, 0.004, 3)
			m.poner(hebra[0], Colores.liso(tonos[i % 3], 0.95), hebra[1])
		m.en(parte[0])


func _de_rol() -> void:
	var rol: StringName = traje.get(&"rol", &"")
	if rol == &"":
		return
	var m := Molde.new()
	var negro := Colores.metal()
	match rol:
		&"operador_radio":
			m.poner(Molde.bloque(Vector3(0.20, 0.26, 0.09), 6.0), Colores.liso(Color("3c4232"), 0.7), Transform3D(Basis(), Vector3(0.02, 0.50, 0.415)))
			m.poner(Molde.bloque(Vector3(0.17, 0.04, 0.07), 6.0), negro, Transform3D(Basis(), Vector3(0.02, 0.645, 0.415)))
			var antena := Molde.barra(Vector3(0.09, 0.62, 0.40), Vector3(0.13, 1.45, 0.52), 0.007, 0.003, 6)
			m.poner(antena[0], negro, antena[1])
			m.poner(Molde.tubo([[0.0, 0.014, 0.014], [0.09, 0.012, 0.012]], 2.0, 8), negro, Transform3D(Basis(), Vector3(0.09, 0.62, 0.40)))
		&"medico_campo":
			var tela := Colores.tela(Color("8d8a78"))
			m.poner(Molde.bloque(Vector3(0.22, 0.22, 0.05), 5.0), tela, Transform3D(Basis(), Vector3(0, 0.45, 0.385)))
			for medida: Vector3 in [Vector3(0.13, 0.042, 0.012), Vector3(0.042, 0.13, 0.012)]:
				m.poner(Molde.bloque(medida, 8.0), Colores.liso(Color("9c2f28"), 0.8), Transform3D(Basis(), Vector3(0, 0.45, 0.413)))
		&"observador":
			m.poner(Molde.tubo([[0.0, 0.040, 0.040], [0.05, 0.036, 0.036], [0.30, 0.036, 0.036], [0.33, 0.046, 0.046], [0.42, 0.046, 0.046]], 2.0, 16), Colores.liso(Color("4a4a38"), 0.6), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-0.235, 0.16, 0.27)))
	m.en(_cuerpo)


## Las gafas nocturnas en el casco: levantadas, o sobre los ojos.
func _gafas(m: Molde) -> void:
	var como: StringName = traje.get(&"gafas", &"")
	if como == &"" or not traje[&"cabeza"] in Inventario.CON_MONTURA:
		return
	var negro := Colores.polimero()
	var giro := Basis(Vector3.RIGHT, 0.0 if como == &"puestas" else 1.15)
	var eje := Vector3(0, 0.165, -0.150)
	var base := Transform3D(giro, eje)
	m.poner(Molde.bloque(Vector3(0.030, 0.085, 0.022), 5.0), negro, base * Transform3D(Basis(), Vector3(0, -0.040, -0.008)))
	for x: float in [-0.031, 0.031]:
		m.poner(Molde.tubo([[-0.028, 0.016, 0.016], [-0.022, 0.021, 0.021], [0.030, 0.020, 0.020], [0.036, 0.025, 0.025], [0.066, 0.025, 0.025]], 2.0, 14), negro, base * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, -0.100, 0.0)))
		m.poner(Molde.tubo([[0.066, 0.019, 0.019], [0.067, 0.018, 0.018]], 2.0, 14), Colores.liso(Color("2f6b45"), 0.15, 0.4), base * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, -0.100, 0.0)))


func _cabeza() -> void:
	_cuello.position.y = 0.695
	_cuerpo.add_child(_cuello)
	var m := Molde.new()
	var piel := Colores.liso(traje.get(&"piel", Color("8a654d")), 0.75)
	var pelo := Colores.tela(traje.get(&"pelo", Color("2c211a")))
	var barba: bool = traje.get(&"barba", true)
	var camo := _camo()
	var negro := Colores.metal()
	var oliva := Colores.tela(Color("4e4d39"))
	m.poner(Molde.tubo([[-0.05, 0.056, 0.060], [-0.03, 0.057, 0.066], [-0.015, 0.063, 0.080, 0, -0.014], [0.04, 0.074, 0.090, 0, -0.010], [0.11, 0.077, 0.094, 0, -0.008], [0.15, 0.077, 0.094, 0, -0.006], [0.188, 0.066, 0.080], [0.210, 0.043, 0.053], [0.219, 0.012, 0.015]], 2.2, 18), piel)
	if traje[&"oidos"] == &"" and not traje[&"cabeza"] in [&"casco", &"casco_ligero", &"casco_pesado", &"capucha"]:
		for lado: float in [-1.0, 1.0]:
			m.poner(Molde.bola(0.011, 0.027, 0.018), piel, Transform3D(Basis(Vector3.UP, lado * 0.35), Vector3(lado * 0.080, 0.052, 0.006)))
	# Cara: barba, nariz, cejas, ojos y boca
	if barba:
		m.poner(Molde.tubo([[-0.050, 0.034, 0.040, 0, -0.050], [-0.030, 0.060, 0.074, 0, -0.030], [0.005, 0.071, 0.088, 0, -0.014], [0.034, 0.0725, 0.0875, 0, -0.011]], 2.2, 18), pelo)
	m.poner(Molde.tubo([[0.000, 0.012, 0.004, 0, -0.1000], [0.006, 0.021, 0.004, 0, -0.1000], [0.012, 0.018, 0.003, 0, -0.0990]], 2.0, 12), Colores.liso(Color("85574a"), 0.7))
	m.poner(Molde.tubo([[0.026, 0.012, 0.008, 0, -0.101], [0.033, 0.0135, 0.013, 0, -0.103], [0.062, 0.008, 0.009, 0, -0.101]], 2.0, 10), piel)
	if barba:
		m.poner(Molde.tubo([[0.018, 0.028, 0.005, 0, -0.0975], [0.024, 0.021, 0.006, 0, -0.0975]], 2.0, 12), pelo)
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bola(0.0120, 0.0052, 0.005), Colores.liso(Color("b9b2a6"), 0.4), Transform3D(Basis(Vector3.UP, -lado * 0.25), Vector3(lado * 0.030, 0.058, -0.0945)))
		m.poner(Molde.bola(0.0055, 0.0054, 0.004), Colores.liso(Color("2b2420"), 0.3), Transform3D(Basis(), Vector3(lado * 0.029, 0.058, -0.0985)))
		m.poner(Molde.bloque(Vector3(0.030, 0.006, 0.012), 4.0), pelo, Transform3D(Basis(Vector3.BACK, lado * 0.10), Vector3(lado * 0.030, 0.0695, -0.097)))
	if traje.get(&"lentes", false):
		var aro := Colores.liso(Color("17181a"), 0.4)
		for lado: float in [-1.0, 1.0]:
			for k in 12:
				var a := TAU * k / 12.0
				var b := TAU * (k + 1) / 12.0
				var c := Vector3(lado * 0.031, 0.058, -0.112)
				var arco := Molde.barra(c + Vector3(cos(a) * 0.022, sin(a) * 0.016, 0), c + Vector3(cos(b) * 0.022, sin(b) * 0.016, 0), 0.0024, 0.0024, 6)
				m.poner(arco[0], aro, arco[1])
			var pata := Molde.barra(Vector3(lado * 0.053, 0.060, -0.110), Vector3(lado * 0.082, 0.062, 0.0), 0.0022, 0.0022, 6)
			m.poner(pata[0], aro, pata[1])
		m.poner(Molde.bloque(Vector3(0.018, 0.004, 0.004), 4.0), aro, Transform3D(Basis(), Vector3(0, 0.062, -0.113)))
	var con_casco: bool = traje[&"cabeza"] != &""
	Prendas.bajo_casco(m, traje.get(&"bajo_casco", &""), camo, con_casco)
	if con_casco or traje.get(&"bajo_casco", &"") in [&"", &"nada_bajo"]:
		_sombrero(m)
	if traje[&"cara"] in Prendas.MASCARAS:
		Prendas.mascara(m, traje[&"cara"])
	else:
		Prendas.accesorio(m, traje.get(&"accesorio", &""))
	_gafas(m)
	if traje[&"oidos"] != &"":
		Prendas.auriculares(m, traje[&"oidos"])
	m.en(_cuello)


func _sombrero(m: Molde) -> void:
	var camo := _camo()
	var oliva := Colores.tela(Color("4e4d39"))
	var pelo := Colores.tela(traje.get(&"pelo", Color("2c211a")))
	match traje[&"cabeza"]:
		&"casco", &"casco_ligero", &"casco_pesado":
			_casco(m, traje[&"cabeza"])
		&"gorra":
			m.poner(Molde.tubo([[0.085, 0.087, 0.108, 0, 0.0], [0.13, 0.090, 0.112, 0, 0.0], [0.18, 0.085, 0.106], [0.215, 0.062, 0.078], [0.228, 0.015, 0.02]], 2.2, 20), camo)
			m.poner(Molde.tubo([[0.0, 0.074, 0.060, 0, -0.140], [0.010, 0.076, 0.064, 0, -0.140]], 2.6, 20), oliva, Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.082, 0.0)))
		&"boonie":
			m.poner(Molde.tubo([[0.095, 0.088, 0.110], [0.15, 0.090, 0.112], [0.205, 0.084, 0.104], [0.222, 0.060, 0.076], [0.226, 0.015, 0.02]], 2.2, 20), camo)
			m.poner(Molde.tubo([[0.080, 0.158, 0.180], [0.086, 0.160, 0.182], [0.112, 0.088, 0.110]], 2.0, 26), camo)
			m.poner(Molde.tubo([[0.112, 0.092, 0.114], [0.130, 0.092, 0.114]], 2.2, 20), oliva)
		&"gorro":
			m.poner(Molde.tubo([[0.090, 0.086, 0.108, 0, -0.002], [0.125, 0.089, 0.111, 0, -0.002], [0.128, 0.085, 0.106, 0, -0.002], [0.20, 0.074, 0.092], [0.238, 0.040, 0.050], [0.248, 0.010, 0.012]], 2.1, 20), Colores.tela(Color("3d3d36"), 14.0))
		&"capucha":
			m.poner(Molde.tubo([[-0.06, 0.115, 0.110, 0, 0.040], [0.04, 0.112, 0.108, 0, 0.036], [0.14, 0.108, 0.112, 0, 0.022], [0.22, 0.088, 0.100, 0, 0.004], [0.265, 0.030, 0.040, 0, 0.01]], 2.2, 22), _tela_torso())
		&"rizos":
			for k in 46:
				var a := k * 2.399
				var h := 0.105 + 0.125 * (k / 45.0)
				var r := 0.088 * sqrt(maxf(0.05, 1.0 - pow((h - 0.12) / 0.125, 2.0)))
				if sin(a) < -0.45 and h < 0.15:
					continue
				m.poner(Molde.bola(0.024, 0.022, 0.024), pelo, Transform3D(Basis(), Vector3(cos(a) * r, h, sin(a) * r * 1.2 + 0.004)))
		&"coleta":
			m.poner(Molde.tubo([[0.02, 0.078, 0.070, 0, 0.034], [0.095, 0.082, 0.098, 0, 0.010], [0.15, 0.085, 0.104, 0, 0.004], [0.20, 0.072, 0.088], [0.224, 0.038, 0.046], [0.230, 0.010, 0.012]], 2.1, 20), pelo)
			m.poner(Molde.bola(0.035, 0.045, 0.040), pelo, Transform3D(Basis(), Vector3(0, 0.09, 0.125)))
		_:
			m.poner(Molde.tubo([[0.095, 0.080, 0.100, 0, 0.006], [0.15, 0.083, 0.103, 0, 0.004], [0.20, 0.070, 0.086], [0.222, 0.036, 0.044], [0.228, 0.010, 0.012]], 2.1, 18), pelo)


func _casco(m: Molde, cual := &"casco") -> void:
	var camo: Material = _camo() if cual == &"casco" else Colores.tela(Color("6d6a4d") if cual == &"casco_ligero" else Color("3f4238"))
	var negro := Colores.metal()
	var oliva := Colores.tela(Color("4e4d39"))
	# Casco: cúpula, borde y corte alto en las orejas
	m.poner(Molde.tubo([[0.085, 0.102, 0.118, 0, 0.012], [0.12, 0.113, 0.135, 0, 0.006], [0.17, 0.116, 0.139, 0, 0.0], [0.215, 0.106, 0.127], [0.250, 0.080, 0.096], [0.272, 0.042, 0.052], [0.277, 0.010, 0.012]], 2.15, 20), camo)
	m.poner(Molde.tubo([[0.078, 0.104, 0.120, 0, 0.012], [0.094, 0.108, 0.126, 0, 0.010]], 2.15, 20), oliva)
	if cual == &"casco_pesado":
		# Refuerzo de acero al frente y sobre las orejas
		m.poner(Molde.tubo([[0.110, 0.114, 0.140, 0, 0.002], [0.200, 0.116, 0.141, 0, 0.000], [0.206, 0.108, 0.132, 0, 0.000]], 2.4, 20), Colores.liso(Color("4b4f50"), 0.45, 0.4))
		for lado: float in [-1.0, 1.0]:
			m.poner(Molde.tubo([[0.0, 0.052, 0.058], [0.020, 0.046, 0.052]], 2.6, 18), camo, Transform3D(Basis(Vector3.BACK, -lado * PI * 0.5), Vector3(lado * 0.108, 0.075, 0.012)))
	if cual == &"casco_ligero":
		for k in 3:
			m.poner(Molde.bloque(Vector3(0.016, 0.006, 0.090), 4.0), negro, Transform3D(Basis(), Vector3((k - 1) * 0.045, 0.262 - absf(k - 1.0) * 0.012, 0.0)))
	# Cintas y contrapeso atrás
	m.poner(Molde.bloque(Vector3(0.085, 0.05, 0.030), 5.0), oliva, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.155, 0.137)))
	m.poner(Molde.bloque(Vector3(0.150, 0.014, 0.020), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.118, 0.128)))
	m.poner(Molde.bloque(Vector3(0.05, 0.010, 0.15), 5.0), oliva, Transform3D(Basis(), Vector3(0, 0.274, 0.0)))
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bloque(Vector3(0.012, 0.022, 0.13), 5.0), negro, Transform3D(Basis(), Vector3(lado * 0.117, 0.152, -0.005)))
	m.poner(Molde.bloque(Vector3(0.045, 0.045, 0.025), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.165, -0.140)))


## La tela de mangas y pantalón. Los guardias la cambian.
func _ropa() -> Material:
	return _camo()


func _tela_mangas() -> Material:
	return _tela_torso()


## Codo y mano de cada brazo, desde los hombros.
func _agarre(lado: float) -> Array[Vector3]:
	return [Vector3(lado * 0.300, -0.255, 0.01), Vector3(lado * 0.095, -0.215, -0.265)]


func _hacer_brazos() -> void:
	_brazos.position.y = 0.50
	_cuerpo.add_child(_brazos)
	_par_de_brazos(_brazos, _agarre(-1.0), _agarre(1.0))
	# Lo que lleva en las manos de pie: el telémetro
	var t := Molde.new()
	t.poner(Molde.bloque(Vector3(0.135, 0.085, 0.13), 5.0), Colores.metal())
	for x: float in [-0.036, 0.036]:
		t.poner(Molde.tubo([[0.0, 0.026, 0.026], [0.05, 0.030, 0.030]]), Colores.metal(), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, 0.008, -0.055)))
	t.en(_aparato)
	_aparato.position = Vector3(0, -0.19, -0.315)
	_brazos.add_child(_aparato)


## Pistola y fusil de apoyo: a la espalda y en la funda, y otra vez en las manos con sus propios brazos.
func _armas_de_apoyo() -> void:
	var al_frente := Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI)
	if traje.get(&"larga", &"") != &"":
		_colgada = Armeria.del_sitio(traje, &"larga")
		_colgada.position = Vector3(0.265, 0.02, 0.20)
		_colgada.rotation = Vector3(0.05, -0.5, 0.10)
		_cuerpo.add_child(_colgada)
	for cual: StringName in [&"pistola", &"larga"]:
		if traje.get(cual, &"") == &"":
			continue
		var modelo := Armeria.del_sitio(traje, cual)
		var brazos := Node3D.new()
		brazos.position.y = 0.50
		_cuerpo.add_child(brazos)
		if cual == &"pistola":
			_par_de_brazos(brazos, [Vector3(-0.215, -0.150, -0.235), Vector3(-0.020, -0.050, -0.455)], [Vector3(0.235, -0.150, -0.215), Vector3(0.028, -0.045, -0.470)])
			modelo.position = Vector3(0.012, 0.030, -0.545)
		else:
			_par_de_brazos(brazos, [Vector3(-0.225, -0.235, -0.14), Vector3(0.030, -0.140, -0.400)], [Vector3(0.290, -0.250, 0.03), Vector3(0.078, -0.180, -0.100)])
			modelo.position = Vector3(0.06, -0.10, -0.42)
		modelo.basis = al_frente
		brazos.add_child(modelo)
		_de_apoyo[cual] = brazos


func _par_de_brazos(en: Node3D, izquierdo: Array, derecho: Array, con_bolsillo := true) -> void:
	var m := Molde.new()
	var camo := _tela_mangas()
	var guante := _tela_guante()
	for lado: float in [-1.0, 1.0]:
		var hombro := Vector3(lado * 0.200, 0.0, 0.0)
		var codo: Vector3 = (izquierdo if lado < 0.0 else derecho)[0]
		var mano: Vector3 = (izquierdo if lado < 0.0 else derecho)[1]
		m.poner(Molde.bola(0.078, 0.072, 0.078), camo, Transform3D(Basis(), hombro))
		for tramo: Array in [[hombro, codo, 0.070, 0.054], [codo, mano, 0.056, 0.037]]:
			var b := Molde.barra(tramo[0], tramo[1], tramo[2], tramo[3], 12)
			m.poner(b[0], camo, b[1])
		m.poner(Molde.bola(0.056, 0.056, 0.056), camo, Transform3D(Basis(), codo))
		if lado < 0.0:
			_reloj(m, codo, mano)
		m.poner(Molde.bola(0.040, 0.034, 0.050), guante, Transform3D(Basis(), mano + Vector3(-lado * 0.012, 0, -0.03)))
		# Bolsillo en la manga
		if con_bolsillo:
			m.poner(Molde.bloque(Vector3(0.030, 0.105, 0.085), 5.0), Colores.tela(Color("5f5c44")), Transform3D(Basis(Vector3.BACK, lado * 0.34), Vector3(lado * 0.292, -0.095, 0.0)))
	m.en(en)


## Para el retrato de la mochila: de pie, con el rifle cruzado al pecho y la boca hacia abajo.
## Sin rifle, parado con los brazos a los lados.
func posar(con_rifle := true) -> void:
	var rifle := _rifle()
	var y := Vector3(0.70, 0.62, 0.12).normalized()          # de la boca a la culata
	var z := (Vector3(-0.45, 0.62, -0.62) - y * y.dot(Vector3(-0.45, 0.62, -0.62))).normalized()
	rifle.transform = Transform3D(Basis(y.cross(z), y, z), Vector3(-0.045, 0.17, -0.285))
	var base := rifle.basis
	_brazos.visible = false
	_posado = true
	for b: Node3D in _de_apoyo.values():
		b.visible = false
	var m := Molde.new()
	var camo := _tela_mangas()
	var guante := _tela_guante()
	var brazos: Array = [[1.0, Vector3(0.310, 0.245, -0.01), rifle.transform * Vector3(0.0, 0.33, -0.085)], [-1.0, Vector3(-0.300, 0.255, -0.04), rifle.transform * Vector3(0.0, -0.10, -0.045)]]
	if con_rifle:
		_cuerpo.add_child(rifle)
	else:
		rifle.free()
		brazos = [[1.0, Vector3(0.285, 0.225, 0.02), Vector3(0.300, -0.030, -0.075)], [-1.0, Vector3(-0.285, 0.225, 0.02), Vector3(-0.300, -0.030, -0.075)]]
	for datos: Array in brazos:
		var hombro := Vector3((datos[0] as float) * 0.200, 0.50, 0.0)
		m.poner(Molde.bola(0.080, 0.074, 0.080), camo, Transform3D(Basis(), hombro))
		for tramo: Array in [[hombro, datos[1], 0.068, 0.051], [datos[1], datos[2], 0.052, 0.036]]:
			var b := Molde.barra(tramo[0], tramo[1], tramo[2], tramo[3], 14)
			m.poner(b[0], camo, b[1])
		m.poner(Molde.bola(0.052, 0.052, 0.052), camo, Transform3D(Basis(), datos[1]))
		if datos[0] < 0.0:
			_reloj(m, datos[1], datos[2])
		var mano := Transform3D(base if con_rifle else Basis(Vector3.RIGHT, -0.25), datos[2])
		m.poner(Molde.bola(0.042, 0.046, 0.036) if con_rifle else Molde.bola(0.036, 0.058, 0.044), guante, mano)
		if not con_rifle:
			for k in 4:
				var suelto := Molde.barra(Vector3(0, -0.040, -0.030 + k * 0.019), Vector3(-0.010 * (datos[0] as float), -0.098, -0.024 + k * 0.016), 0.0115, 0.0085, 8)
				m.poner(suelto[0], guante, mano * (suelto[1] as Transform3D))
			continue
		for k in 4:
			var dedo := Molde.barra(Vector3(0.036, -0.030 + k * 0.021, -0.012), Vector3(0.026, -0.032 + k * 0.021, 0.034), 0.0115, 0.0095, 8)
			m.poner(dedo[0], guante, mano * (dedo[1] as Transform3D))
			var otro := Molde.barra(Vector3(-0.036, -0.030 + k * 0.021, -0.012), Vector3(-0.026, -0.032 + k * 0.021, 0.034), 0.0115, 0.0095, 8)
			m.poner(otro[0], guante, mano * (otro[1] as Transform3D))
	m.en(_cuerpo)
	_rifle_espalda.queue_free()
	_rifle_espalda = Node3D.new()
	_cuerpo.add_child(_rifle_espalda)


var _sentado := false
var usando := 0.0                 ## cuánto subió la mano con lo que come, bebe o se pone
var _usa := &""
var _brazos_usa: Node3D

## Los brazos con algo en la mano: comer y beber van a la boca; lo demás, al otro brazo.
func tomar(forma: StringName) -> void:
	_usa = forma
	if _brazos_usa != null:
		_brazos_usa.queue_free()
	_brazos_usa = Node3D.new()
	_brazos_usa.position.y = 0.50
	_cuerpo.add_child(_brazos_usa)
	var a_la_boca := forma in [&"lata", &"racion", &"bocado", &"botella", &"cantimplora", &"pastillas"]
	var suelta := [Vector3(-0.285, -0.255, 0.00), Vector3(-0.150, -0.240, -0.265)] if a_la_boca else [Vector3(-0.270, -0.200, -0.10), Vector3(-0.040, -0.150, -0.330)]
	var mano := Vector3(0.050, 0.075, -0.265) if a_la_boca else Vector3(0.020, -0.075, -0.340)
	_par_de_brazos(_brazos_usa, suelta, [Vector3(0.385, -0.055, -0.140) if a_la_boca else Vector3(0.300, -0.190, -0.130), mano], false)
	var m := Molde.new()
	match forma:
		&"botella":
			m.poner(Molde.tubo([[-0.10, 0.030, 0.030], [0.05, 0.030, 0.030], [0.10, 0.012, 0.012]], 2.0, 14), Colores.liso(Color("a9cfe0"), 0.2), Transform3D(Basis(Vector3.RIGHT, 2.0), mano + Vector3(-0.030, 0.030, 0.010)))
		&"cantimplora":
			m.poner(Molde.tubo([[-0.09, 0.044, 0.030], [0.05, 0.044, 0.030], [0.09, 0.016, 0.016]], 2.4, 14), Colores.liso(Color("55603c"), 0.7), Transform3D(Basis(Vector3.RIGHT, 2.0), mano + Vector3(-0.030, 0.030, 0.010)))
		&"lata", &"racion":
			m.poner(Molde.tubo([[-0.055, 0.038, 0.038], [0.055, 0.038, 0.038]], 2.0, 16), Colores.liso(Color("5d6b3a"), 0.5), Transform3D(Basis(), (suelta[1] as Vector3) + Vector3(0.045, 0.035, -0.030)))
			m.poner(Molde.bloque(Vector3(0.008, 0.13, 0.008), 3.0), Colores.liso(Color("b4b8bb"), 0.35, 0.6), Transform3D(Basis(Vector3.BACK, 1.0), mano + Vector3(-0.045, 0.005, -0.015)))
		&"bocado", &"pastillas":
			m.poner(Molde.bloque(Vector3(0.045, 0.080, 0.018), 4.0), Colores.liso(Color("a8743c"), 0.7), Transform3D(Basis(Vector3.RIGHT, 0.5), mano + Vector3(-0.030, 0.025, 0.000)))
		_:
			m.poner(Molde.tubo([[-0.030, 0.028, 0.028], [0.030, 0.028, 0.028]], 2.0, 14), Colores.tela(Color("e9e4d4"), 1.4), Transform3D(Basis(Vector3.BACK, PI * 0.5), mano + Vector3(-0.030, 0.0, -0.020)))
	m.en(_brazos_usa)

## En el banco, con un palo largo y un malvavisco en la punta. `position` queda a la altura del asiento.
func sentar() -> MeshInstance3D:
	_sentado = true
	_posado = true
	_brazos.visible = false
	for b: Node3D in _de_apoyo.values():
		b.visible = false
	var m := Molde.new()
	var camo := _tela_mangas()
	var guante := _tela_guante()
	var punta := Vector3(0.20, 0.27, -1.06)
	var palo := Molde.barra(Vector3(0.14, 0.10, -0.24), punta, 0.0075, 0.0045, 7)
	m.poner(palo[0], Colores.madera(), palo[1])
	# La derecha sostiene el palo; la izquierda lo acompaña más adelante
	for datos: Array in [[1.0, Vector3(0.315, 0.235, -0.10), Vector3(0.140, 0.105, -0.27)], [-1.0, Vector3(-0.265, 0.240, -0.13), Vector3(0.105, 0.110, -0.44)]]:
		var hombro := Vector3((datos[0] as float) * 0.200, 0.50, 0.0)
		m.poner(Molde.bola(0.080, 0.074, 0.080), camo, Transform3D(Basis(), hombro))
		for tramo: Array in [[hombro, datos[1], 0.068, 0.051], [datos[1], datos[2], 0.052, 0.036]]:
			var b := Molde.barra(tramo[0], tramo[1], tramo[2], tramo[3], 14)
			m.poner(b[0], camo, b[1])
		m.poner(Molde.bola(0.052, 0.052, 0.052), camo, Transform3D(Basis(), datos[1]))
		if datos[0] < 0.0:
			_reloj(m, datos[1], datos[2])
		m.poner(Molde.bola(0.040, 0.038, 0.048), guante, Transform3D(Basis(), datos[2]))
		for k in 4:
			var d: Vector3 = datos[2] + Vector3(0, -0.006, -0.030 + k * 0.019)
			var dedo := Molde.barra(d + Vector3(-0.030, 0.018, 0), d + Vector3(0.026, -0.022, 0), 0.0110, 0.0095, 8)
			m.poner(dedo[0], guante, dedo[1])
	m.en(_cuerpo)
	var dulce := MeshInstance3D.new()
	dulce.mesh = Molde.tubo([[-0.026, 0.016, 0.016], [-0.020, 0.024, 0.024], [0.020, 0.024, 0.024], [0.026, 0.016, 0.016]], 2.0, 14)
	dulce.material_override = Colores.liso(Color("f6f0e4"), 0.85).duplicate()
	dulce.position = punta
	dulce.rotation = Vector3(PI * 0.5, 0, 0)
	_cuerpo.add_child(dulce)
	animar(0.0, 0.0)
	return dulce


func _tela_pantalon() -> Material:
	if traje[&"pantalon"] == &"lluvia":
		return Colores.liso(Color(Vestuario.PATRONES[traje[&"patron"]].tonos[1]).darkened(0.18), 0.42)
	if traje[&"pantalon"] == &"termico":
		return Colores.tela(Color(Vestuario.PATRONES[traje[&"patron"]].tonos[2]).lerp(Color("4a4d50"), 0.5), 3.0)
	if traje[&"pantalon"] == &"negro_p":
		return Colores.tela(Color("1f2327"), 3.0)
	return _ropa()


func _pierna(lado: float) -> void:
	var camo := _tela_pantalon()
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
		if traje.get(&"pistola", &"") != &"":
			_culata = Node3D.new()
			var g := Molde.new()
			g.poner(Molde.bloque(Vector3(0.030, 0.085, 0.040), 5.0), Colores.metal(), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.118, -0.065, 0.050)))
			g.en(_culata)
			muslo.add_child(_culata)
	else:
		m.poner(Molde.tubo([[-0.175, 0.094, 0.101], [-0.150, 0.095, 0.103]]), correa)
		_cuchillo(m)
	m.en(muslo)
	var rodilla := Node3D.new()
	rodilla.position.y = -MUSLO
	muslo.add_child(rodilla)
	var c := Molde.new()
	if traje[&"pantalon"] == &"corto":
		var piel := Colores.liso(traje.get(&"piel", Color("8a654d")), 0.75)
		c.poner(Molde.tubo([[-0.33, 0.040, 0.046], [-0.27, 0.050, 0.056, 0, 0.006], [-0.13, 0.057, 0.064, 0, 0.012], [0.0, 0.054, 0.060], [0.05, 0.046, 0.050]]), piel)
		c.poner(Molde.tubo([[-0.03, 0.070, 0.077], [0.05, 0.066, 0.072]]), camo)
	else:
		c.poner(Molde.tubo([[-0.33, 0.050, 0.056], [-0.27, 0.060, 0.066, 0, 0.006], [-0.13, 0.066, 0.074, 0, 0.012], [0.0, 0.062, 0.068], [0.05, 0.050, 0.055]]), camo)
	if traje[&"pantalon"] == &"reforzado":
		c.poner(Molde.tubo([[-0.055, 0.050, 0.030, 0, -0.050], [0.0, 0.058, 0.036, 0, -0.050], [0.055, 0.046, 0.026, 0, -0.046]], 3.0), Colores.tela(Color("4e4d39")))
		c.poner(Molde.tubo([[-0.045, 0.069, 0.073], [-0.030, 0.069, 0.073]]), correa)
	# Bota
	var bota := Colores.tela({&"montana": Color("5a4936"), &"suaves": Color("6f654d"), &"nieve": Color("2e2f2e"), &"selva_b": Color("4a5038")}[traje[&"botas"]])
	if traje[&"botas"] == &"nieve":
		c.poner(Molde.tubo([[-0.30, 0.066, 0.074, 0, 0.006], [-0.21, 0.074, 0.082, 0, 0.010], [-0.20, 0.068, 0.076, 0, 0.010]]), bota)
	c.poner(Molde.tubo([[-CANILLA - 0.02, 0.046, 0.062, 0, -0.005], [-0.37, 0.050, 0.060], [-0.27, 0.056, 0.064, 0, 0.004]]), bota)
	c.poner(Molde.tubo([[-CANILLA - 0.045, 0.046, 0.128, 0, -0.050], [-CANILLA - 0.01, 0.047, 0.126, 0, -0.050], [-0.385, 0.040, 0.085, 0, -0.030]], 2.6), bota)
	c.poner(Molde.tubo([[-CANILLA - 0.062, 0.050, 0.134, 0, -0.050], [-CANILLA - 0.040, 0.050, 0.134, 0, -0.050]], 2.6), Colores.metal())
	c.en(rodilla)
	_muslos.append(muslo)
	_rodillas.append(rodilla)


## Cuchillo en su funda, en el muslo izquierdo.
func _cuchillo(m: Molde) -> void:
	if traje.get(&"filo", &"cuchillo") in [&"", &"navaja"]:
		return
	var funda := Colores.liso(Color("23262a"), 0.6)
	var hoja: Color = {&"pavonado": Color("2a2c2f"), &"arena": Color("8d7a55"), &"satinado": Color("c4c8cb")}[traje[&"cuchillo"]]
	m.poner(Molde.tubo([[-0.33, 0.012, 0.022, -0.108, 0.0], [-0.30, 0.016, 0.030, -0.108, 0.0], [-0.17, 0.017, 0.033, -0.108, 0.0]], 4.0), funda)
	m.poner(Molde.bloque(Vector3(0.030, 0.010, 0.070), 4.0), Colores.liso(hoja, 0.35, 0.5), Transform3D(Basis(), Vector3(-0.108, -0.163, 0)))
	m.poner(Molde.tubo([[-0.158, 0.012, 0.016, -0.108, 0.0], [-0.10, 0.014, 0.019, -0.108, 0.0], [-0.05, 0.012, 0.017, -0.108, 0.0]], 2.6), Colores.liso(Color("8d7a55") if traje[&"cuchillo"] == &"arena" else Color("3b3a30"), 0.8))


## Rifle a lo largo de Y, con la boca hacia abajo. El origen queda en el cajón de mecanismos.
func _rifle() -> Node3D:
	return Armeria.del_sitio(traje, &"rifle")


## `bipode` lo abre, para apoyarlo en la mesa del taller.
static func hacer_rifle(con: Dictionary, bipode := false) -> Node3D:
	var nodo := Node3D.new()
	var m := Molde.new()
	var acabado: StringName = con[&"arma"]
	var negro: Material = Colores.metal()
	var forma: Dictionary = Armeria.FORMAS[con.get(&"rifle", &"rifle")]
	# Lo que no diga, lo lleva puesto: así salen los rifles de los demás
	var mira: StringName = con.get(&"mira", &"mira_525")
	var con_montura: bool = con.get(&"montura", &"montura_34") != &""
	var con_bipode: bool = con.get(&"bipode", &"bipode") != &""
	var suprime: bool = con.get(&"boca", &"supresor" if forma.sil else &"") != &""
	var polimero: Material = Colores.tela(forma.tono)
	if acabado == &"pintura":
		polimero = Colores.camuflaje(5.0, con[&"patron"])
		negro = Colores.tela(Color(Vestuario.PATRONES[con[&"patron"]].tonos[1]).darkened(0.15), 9.0)
	elif acabado != &"fabrica" and acabado != &"arpillera":
		var par := Armeria.pintura(acabado, con[&"patron"])
		polimero = par[0]
		negro = par[1]
	if acabado == &"arpillera":
		# Vendas con hilos sueltos en el cañón, el guardamanos, la culata y la mira
		var venda := Colores.tela(Color("a08a5e"), 12.0)
		for zona: Array in [[-0.56, -0.29, 0.019, 0.019, 0.0], [-0.24, 0.04, 0.026, 0.037, 0.0], [0.53, 0.64, 0.026, 0.068, -0.022], [0.115, 0.29 if mira != &"" else 0.0, 0.0215, 0.0215, 0.088]]:
			var y: float = zona[0]
			var k := 0
			while y < zona[1]:
				var g := 1.0 + 0.10 * sin(k * 2.3)
				m.poner(Molde.tubo([[0.0, zona[2] * 0.96 * g, zona[3] * 0.96 * g], [0.012, zona[2] * 1.06 * g, zona[3] * 1.06 * g], [0.030, zona[2] * 0.98 * g, zona[3] * 0.98 * g]], 2.6, 12), venda,
					Transform3D(Basis(Vector3.RIGHT, 0.20 * sin(k * 1.7)) * Basis(Vector3.BACK, 0.16 * cos(k * 2.1)), Vector3(0, y, zona[4])))
				if k % 3 == 0:
					var hilo := Molde.barra(Vector3(zona[2] * 0.9, y + 0.01, zona[4]), Vector3(zona[2] * 1.5, y - 0.02, (zona[4] as float) - zona[3] * 1.25), 0.0022, 0.0012, 4)
					m.poner(hilo[0], venda, hilo[1])
				y += 0.026
				k += 1
	if con[&"rejilla"] and mira != &"":
		m.poner(Molde.tubo([[-0.035, 0.0305, 0.0305, 0, 0.088], [0.0, 0.0305, 0.0305, 0, 0.088]], 2.0, 16), Colores.metal())
		for k in 5:
			m.poner(Molde.bloque(Vector3(0.056, 0.004, 0.003), 5.0), Colores.liso(Color("6e7276"), 0.6), Transform3D(Basis(), Vector3(0, -0.036, 0.088 + (k - 2) * 0.011)))
	m.poner(Molde.tubo([[0.05, 0.020, 0.034], [0.30, 0.022, 0.040], [0.36, 0.022, 0.044, 0, -0.005]], 4.5), polimero)          # cajón
	m.poner(Molde.tubo([[0.36, 0.017, 0.026, 0, 0.004], [0.50, 0.017, 0.026, 0, 0.004]], 4.5), polimero)
	m.poner(Molde.tubo([[0.49, 0.020, 0.055, 0, -0.018], [0.66, 0.021, 0.064, 0, -0.024]], 4.5), polimero)                      # culata
	m.poner(Molde.bloque(Vector3(0.045, 0.030, 0.135), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.672, -0.024)))
	m.poner(Molde.bloque(Vector3(0.036, 0.12, 0.034), 5.0), polimero, Transform3D(Basis(), Vector3(0, 0.57, 0.048)))             # apoyo de mejilla
	m.poner(Molde.bloque(Vector3(0.032, 0.050, 0.095), 5.0), polimero, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 0.33, -0.080)))  # empuñadura
	var caja_c: Vector3 = forma.caja
	var puesto: StringName = con.get(&"cargador_rifle", &"")
	if puesto != &"":
		caja_c.z *= 1.0 if String(puesto).begins_with("tambor") else 1.65
	m.poner(Molde.bloque(caja_c, 5.0), negro, Transform3D(Basis(), Vector3(0, 0.17, -0.030 - caja_c.z * 0.5)))              # cargador
	if String(puesto).begins_with("tambor"):
		for lado: float in [-1.0, 1.0]:
			m.poner(Molde.tubo([[-0.040, 0.050, 0.050], [-0.034, 0.056, 0.056], [0.034, 0.056, 0.056], [0.040, 0.050, 0.050]], 2.0, 18), negro, Transform3D(Basis(), Vector3(lado * 0.050, 0.17, -0.055 - caja_c.z * 0.5)))
	m.poner(Molde.tubo([[-0.26, 0.019, 0.026], [0.06, 0.021, 0.031]], 4.0), polimero)                                           # guardamanos
	for y in 7:
		m.poner(Molde.bloque(Vector3(0.024, 0.014, 0.010), 5.0), negro, Transform3D(Basis(), Vector3(0, -0.22 + y * 0.085, 0.040)))
	var boca: float = forma.boca
	var grueso: float = forma.grueso
	m.poner(Molde.tubo([[boca, 0.0105 * grueso, 0.0105 * grueso], [-0.25, 0.0125 * grueso, 0.0125 * grueso]]), negro)            # cañón
	if suprime:
		m.poner(Molde.tubo([[boca - 0.20, 0.017, 0.017], [boca - 0.195, 0.021, 0.021], [boca + 0.015, 0.021, 0.021], [boca + 0.02, 0.014, 0.014]]), negro)   # silenciador
	else:
		# Freno de boca, con sus ranuras
		for k in 3:
			m.poner(Molde.bloque(Vector3(0.042 * grueso, 0.014, 0.026 * grueso), 5.0), negro, Transform3D(Basis(), Vector3(0, boca - 0.004 - k * 0.022, 0)))
		m.poner(Molde.tubo([[boca - 0.062, 0.012 * grueso, 0.012 * grueso], [boca, 0.012 * grueso, 0.012 * grueso]]), negro)
	# Mira telescópica con sus torretas
	var gris := negro
	if mira == &"mira_636" and acabado != &"pintura":
		gris = Colores.liso(Color("6d5a44"), 0.55, 0.3)
	var frente := 0.021 if mira == &"mira_110" else 0.030
	var alta := 0.048 if mira == &"mira_636" else (0.032 if mira == &"mira_110" else 0.040)
	if mira != &"":
		m.poner(Molde.tubo([[0.00, frente, frente, 0, 0.088], [0.075, frente - 0.001, frente - 0.001, 0, 0.088], [0.115, 0.0165, 0.0165, 0, 0.088], [0.285, 0.0165, 0.0165, 0, 0.088],
			[0.315, 0.023, 0.023, 0, 0.088], [0.375, 0.023, 0.023, 0, 0.088]], 2.0, 16), gris)
		m.poner(Molde.tubo([[0.0, 0.015, 0.015], [alta, 0.015, 0.015]]), gris, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.200, 0.095)))
		m.poner(Molde.tubo([[0.0, 0.014, 0.014], [0.038, 0.014, 0.014]]), gris, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.010, 0.200, 0.088)))
	for y: float in [0.135, 0.265] if con_montura else []:
		m.poner(Molde.bloque(Vector3(0.036, 0.020, 0.062), 5.0), negro, Transform3D(Basis(), Vector3(0, y, 0.065)))
	# Lo que le pongas: el visor nocturno delante de la mira y el láser a un costado
	if con.get(&"clip", &"") != &"":
		var tubo := Colores.polimero() if con[&"clip"] != &"clip_blanco" else Colores.liso(Color("77694c"), 0.65)
		m.poner(Molde.tubo([[-0.150, 0.030, 0.030, 0, 0.088], [-0.142, 0.034, 0.034, 0, 0.088], [-0.112, 0.034, 0.034, 0, 0.088], [-0.106, 0.029, 0.029, 0, 0.088], [-0.020, 0.029, 0.029, 0, 0.088], [-0.014, 0.033, 0.033, 0, 0.088], [-0.004, 0.033, 0.033, 0, 0.088]], 2.0, 16), tubo)
		m.poner(Molde.tubo([[-0.152, 0.025, 0.025, 0, 0.088], [-0.1505, 0.025, 0.025, 0, 0.088]], 2.0, 16), Colores.liso({&"clip_verde": Color("2f6b45"), &"clip_termico": Color("a5502c")}.get(con[&"clip"], Color("8fa9b8")), 0.12, 0.4))
		m.poner(Molde.bloque(Vector3(0.026, 0.080, 0.040), 5.0), negro, Transform3D(Basis(), Vector3(0, -0.070, 0.050)))
		m.poner(Molde.tubo([[0.0, 0.010, 0.010], [0.016, 0.010, 0.010]], 2.0, 12), negro, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -0.060, 0.115)))
	if con.get(&"laser", &"") != &"":
		Armeria._laser_puesto(m, Vector3(0.034, -0.190, 0.004))
	# Bípode plegado
	for lado: float in [-1.0, 1.0] if con_bipode else []:
		var pata := Molde.barra(Vector3(lado * 0.012, -0.22, -0.036), Vector3(lado * 0.024, -0.43, -0.040), 0.006, 0.005, 6)
		if bipode:
			pata = Molde.barra(Vector3(lado * 0.012, -0.22, -0.036), Vector3(lado * 0.105, -0.245, -0.235), 0.0075, 0.006, 8)
			m.poner(Molde.bola(0.012, 0.014, 0.008), negro, Transform3D(Basis(), Vector3(lado * 0.105, -0.245, -0.235)))
		m.poner(pata[0], negro, pata[1])
	if forma.has("auto"):
		# La grande: riel de disipar calor, asa y muelle a la vista
		for k in 6:
			m.poner(Molde.tubo([[-0.60 + k * 0.045, 0.024, 0.024], [-0.582 + k * 0.045, 0.024, 0.024]], 2.0, 12), negro)
		m.poner(Molde.bloque(Vector3(0.024, 0.20, 0.016), 5.0), negro, Transform3D(Basis(), Vector3(0, -0.05, 0.072)))
	if forma.has("semi"):
		# Semiautomático: tubo de gases, guardamanos con rieles y palanca de carga en vez de cerrojo
		m.poner(Molde.tubo([[boca + 0.14, 0.007, 0.007, 0, 0.022], [-0.24, 0.007, 0.007, 0, 0.022]], 2.0, 10), negro)
		m.poner(Molde.bloque(Vector3(0.026, 0.030, 0.040), 5.0), negro, Transform3D(Basis(), Vector3(0, boca + 0.15, 0.010)))
		for lado: float in [-1.0, 1.0]:
			for k in 6:
				m.poner(Molde.bloque(Vector3(0.006, 0.020, 0.012), 4.0), negro, Transform3D(Basis(), Vector3(lado * 0.0205, -0.23 + k * 0.044, 0)))
		m.poner(Molde.bloque(Vector3(0.022, 0.020, 0.010), 4.0), negro, Transform3D(Basis(), Vector3(-0.024, 0.12, 0.020)))
		m.en(nodo)
		return nodo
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
	if _sentado:
		_cuerpo.position = Vector3(0, 0.075, 0)
		_cuerpo.rotation = Vector3(-0.16 + sin(_reposo * 1.1) * 0.012, 0, 0)
		for i in 2:
			_muslos[i].rotation = Vector3([1.44, 1.52][i], 0, (-0.16 if i == 0 else 0.14))
			_rodillas[i].rotation.x = [-1.22, -1.42][i]
		_cuello.rotation = Vector3(-0.12 + sin(_reposo * 0.5) * 0.05, sin(_reposo * 0.23) * 0.22, 0)
		for parte: Node3D in [_brazos, _rifle_manos, _rifle_espalda, _aparato, _colgada]:
			if parte != null:
				parte.visible = false
		return
	_cuerpo.position.y = (CADERA - 0.03 * _marcha + absf(cos(_fase)) * 0.05 * _marcha) * de_pie + 0.56 * _agachado + 0.20 * _acostado
	var inclinar := 0.16 * _marcha * de_pie + 0.16 * _agachado + 1.36 * _acostado
	_cuerpo.rotation.x = -inclinar
	_cuerpo.rotation.z = -ladear * 0.30
	_cuerpo.position.x = ladear * 0.10
	_brazos.rotation.x = inclinar * (1.0 - 0.4 * de_pie) + 0.03 * _acostado + sin(_reposo * 1.6) * 0.012 * quieto
	_cuello.rotation.x = 1.12 * _acostado + 0.05 * _agachado
	_cuello.rotation.y = clampf(mirada.x, -1.3, 1.3) if mirada != Vector2.ZERO else sin(_reposo * 0.33) * 0.16 * quieto * de_pie
	_cuello.rotation.x += clampf(mirada.y, -0.5, 0.5)
	var en_manos := _agachado + _acostado > 0.5 or (alzada and arma == &"rifle")
	_rifle_manos.visible = en_manos
	_rifle_espalda.visible = not en_manos
	_aparato.visible = not en_manos
	var apoyo := _de_apoyo.has(arma)
	if apoyo:
		_rifle_espalda.visible = _acostado < 0.5
	_brazos.visible = not apoyo and not _posado
	_saque = minf(1.0, _saque + delta * 2.2)
	_alza = lerpf(_alza, 1.0 if alzada else 0.0, 1.0 - exp(-14.0 * delta))
	for cual: StringName in _de_apoyo:
		var brazos: Node3D = _de_apoyo[cual]
		brazos.visible = cual == arma and not _posado
		# Baja junto al cuerpo; al apuntar sube y sigue a la vista
		brazos.rotation.x = inclinar + lerpf(-0.62 if cual == &"pistola" else -0.42, (0.0 if cual == &"pistola" else 0.16) + apunte, _alza) - (1.0 - smoothstep(0.0, 1.0, _saque)) * 0.9
	if solo_apoyo:
		_rifle_espalda.visible = false
	if _colgada != null:
		_colgada.visible = arma != &"larga"
	if _culata != null:
		_culata.visible = arma != &"pistola"
	_cuello.visible = not sin_cabeza
	if _brazos_usa != null:
		var se_ve := usando > 0.02 and not sin_cabeza and not _posado
		_brazos_usa.visible = se_ve
		if se_ve:
			var va := 0.5 + 0.5 * sin(_reposo * 5.0)
			var a_la_boca := _usa in [&"lata", &"racion", &"bocado"]
			_brazos_usa.rotation.x = inclinar * 0.6 - lerpf(0.85, 0.32 * va if a_la_boca else 0.05 * va, smoothstep(0.0, 1.0, usando)) * 0.9
			for parte: Node3D in [_brazos, _rifle_manos, _aparato]:
				parte.visible = false
			_rifle_espalda.visible = not _posado
			for brazos: Node3D in _de_apoyo.values():
				brazos.visible = false
	if sin_cabeza:
		for parte: Node3D in [_brazos, _rifle_manos, _rifle_espalda, _aparato, _colgada]:
			if parte != null:
				parte.visible = false
		for brazos: Node3D in _de_apoyo.values():
			brazos.visible = false


## Cambia lo que tiene en las manos: la nueva sube desde abajo.
func empunar(cual: StringName) -> void:
	if cual != arma:
		arma = cual
		_saque = 0.0
