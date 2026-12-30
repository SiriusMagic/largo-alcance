class_name Gesto
extends Node3D
## Lo que hacen las manos al comer, beber, curarse o tender la cama, visto desde los ojos.
## Va colgado de EnMano, así que las medidas son metros delante de la cámara.

## cosa -> [forma, segundos]. Lo que no está aquí se usa al instante.
const CUALES := {
	&"lata": [&"lata", 5.4], &"racion": [&"racion", 5.4],
	&"snack": [&"bocado", 2.6], &"pan": [&"bocado", 2.8], &"chocolate": [&"bocado", 2.4], &"galletas": [&"bocado", 2.6], &"carne_seca": [&"bocado", 3.0], &"barrita": [&"bocado", 2.4],
	&"botella": [&"botella", 3.4], &"botella_sucia": [&"botella", 3.4], &"agua": [&"cantimplora", 3.8], &"agua_sucia": [&"cantimplora", 3.8],
	&"analgesico": [&"pastillas", 3.2], &"antibiotico": [&"pastillas", 3.2], &"sales": [&"botella", 3.4],
	&"venda": [&"venda", 3.0], &"torniquete": [&"torniquete", 3.0], &"gasa": [&"venda", 3.6], &"ferula": [&"ferula", 4.2], &"desinfectante": [&"rociador", 2.6],
	&"botiquin_chico": [&"kit", 2.8], &"botiquin": [&"kit", 3.2], &"primeros_auxilios": [&"kit", 4.0], &"kit_medico": [&"kit", 6.0],
	&"inyector_fuerza": [&"inyector", 2.2], &"inyector_aliento": [&"inyector", 2.2], &"inyector_pulso": [&"inyector", 2.2], &"inyector_coagulante": [&"inyector", 2.0],
	&"tender": [&"tender", 2.8]}
const DICE := {&"lata": "Comiendo", &"racion": "Comiendo", &"bocado": "Comiendo", &"botella": "Bebiendo", &"cantimplora": "Bebiendo", &"pastillas": "Tomando", &"venda": "Vendando", &"torniquete": "Apretando",
	&"ferula": "Entablillando", &"rociador": "Limpiando", &"kit": "Curando", &"inyector": "Inyectando", &"tender": "Tendiendo"}
## Qué suena y cuándo, de 0 a 1.
const SUENAN := {
	&"lata": [[0.16, &"lata", -8.0, 1.0], [0.36, &"cuchara", -14.0, 1.0], [0.50, &"masticar", -12.0, 1.0], [0.66, &"cuchara", -14.0, 1.1], [0.80, &"masticar", -12.0, 0.95], [0.93, &"tragar", -14.0, 1.0]],
	&"racion": [[0.14, &"pano", -8.0, 1.4], [0.36, &"cuchara", -20.0, 0.8], [0.50, &"masticar", -12.0, 1.0], [0.66, &"cuchara", -20.0, 0.9], [0.80, &"masticar", -12.0, 0.95], [0.93, &"tragar", -14.0, 1.0]],
	&"bocado": [[0.10, &"pano", -14.0, 1.6], [0.34, &"masticar", -10.0, 1.05], [0.66, &"masticar", -10.0, 0.95], [0.92, &"tragar", -14.0, 1.0]],
	&"botella": [[0.16, &"tapa", -8.0, 1.0], [0.44, &"tragar", -8.0, 1.0], [0.56, &"tragar", -8.0, 0.96], [0.68, &"tragar", -8.0, 1.03], [0.90, &"tapa", -12.0, 0.9]],
	&"cantimplora": [[0.16, &"tapa", -8.0, 0.8], [0.44, &"tragar", -8.0, 1.0], [0.56, &"tragar", -8.0, 0.96], [0.68, &"tragar", -8.0, 1.03], [0.90, &"tapa", -12.0, 0.7]],
	&"pastillas": [[0.12, &"tapa", -12.0, 1.3], [0.34, &"blister", -8.0, 1.0], [0.72, &"tragar", -8.0, 1.05]],
	&"venda": [[0.10, &"venda", -8.0, 1.0], [0.55, &"venda", -9.0, 1.1]], &"torniquete": [[0.12, &"venda", -8.0, 0.8], [0.48, &"clic", -14.0, 0.7], [0.62, &"clic", -14.0, 0.75], [0.76, &"clic", -14.0, 0.8]],
	&"ferula": [[0.10, &"clic", -12.0, 0.6], [0.34, &"venda", -8.0, 0.9], [0.66, &"venda", -9.0, 1.05]], &"rociador": [[0.22, &"roce", -10.0, 1.8], [0.46, &"roce", -10.0, 1.9], [0.68, &"pano", -14.0, 1.2]],
	&"kit": [[0.08, &"pano", -10.0, 0.9], [0.18, &"blister", -14.0, 0.8], [0.38, &"venda", -8.0, 1.0], [0.70, &"venda", -9.0, 1.1]],
	&"inyector": [[0.18, &"tapa", -12.0, 1.5], [0.46, &"inyectar", -6.0, 1.0]], &"tender": [[0.12, &"tender", -4.0, 1.0]]}

var forma := &""
var cosa := &""
var tarda := 1.0
var va := 9.0                      ## segundos que lleva
var arriba := 0.0                  ## cuánto taparon las manos al arma, de 0 a 1
var sonar := Callable()
var _izq: Node3D
var _der: Node3D
var _cosas := {}                   ## nombre -> nodo
var _traje := {}
var _suenan: Array = []


static func dura(id: StringName) -> float:
	return CUALES[id][1] if CUALES.has(id) else 0.0


func vestir(traje: Dictionary) -> void:
	_traje = traje
	parar()


func activo() -> bool:
	return forma != &""


func parar() -> void:
	forma = &""
	cosa = &""
	arriba = 0.0
	for hijo in get_children():
		remove_child(hijo)
		hijo.queue_free()
	_cosas.clear()


func empezar(id: StringName) -> void:
	parar()
	if not CUALES.has(id):
		return
	cosa = id
	forma = CUALES[id][0]
	tarda = CUALES[id][1]
	va = 0.0
	_suenan = (SUENAN[forma] as Array).duplicate()
	_armar()
	_posar(0.0)


func avanzar(delta: float) -> void:
	if forma == &"":
		return
	va += delta
	var u := va / tarda
	while not _suenan.is_empty() and u >= _suenan[0][0]:
		var s: Array = _suenan.pop_front()
		if sonar.is_valid():
			sonar.call(s[1], s[2], s[3])
	if u >= 1.0:
		parar()
		return
	arriba = smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.92, 1.0, u))
	_posar(u)


# --- Manos ------------------------------------------------------------------------

## Una mano cerrada alrededor de algo de radio `r`, con el eje vertical en el origen, y su antebrazo.
func _mano(lado: float, r: float, codo: Vector3, abierta := false) -> Node3D:
	var m := Molde.new()
	var guante := Operador.tela_guante(_traje)
	var oscuro := Colores.tela(Color("26272a"))
	var manga := Operador.tela_torso(_traje)
	var palma := Vector3(lado * (r + 0.016), 0.0, 0.010)
	if abierta:
		# La palma extendida, mirando abajo y adelante
		m.poner(Molde.bola(0.042, 0.016, 0.046), guante, Transform3D(Basis(), palma))
		for k in 4:
			var x := palma.x + lado * (0.030 - k * 0.020)
			EnMano._un_dedo(m, guante, [Vector3(x, 0.002, -0.030), Vector3(x, 0.006, -0.066), Vector3(x, 0.000, -0.096 + 0.008 * absf(k - 1.2))], 0.0108)
			m.poner(Molde.bola(0.010, 0.0075, 0.012), oscuro, Transform3D(Basis(), Vector3(x, 0.013, -0.030)))
		EnMano._un_dedo(m, guante, [palma + Vector3(-lado * 0.030, 0, 0.012), palma + Vector3(-lado * 0.058, 0.002, -0.014), palma + Vector3(-lado * 0.066, 0, -0.040)], 0.0118)
	else:
		m.poner(Molde.bola(0.021, 0.043, 0.036), guante, Transform3D(Basis(Vector3.UP, lado * 0.25), palma))
		m.poner(Molde.bola(0.012, 0.030, 0.024), oscuro, Transform3D(Basis(Vector3.UP, lado * 0.25), palma + Vector3(lado * 0.013, 0.004, -0.004)))
		var q := r + 0.0095
		for k in 4:
			var y := 0.031 - k * 0.0205
			var puntos: Array = []
			for a: float in [0.10, 0.75, 1.45, 2.15]:
				puntos.append(Vector3(lado * cos(a) * (q + 0.004), y - 0.002 * a, -sin(a) * q))
			EnMano._un_dedo(m, guante, puntos, 0.0112)
			m.poner(Molde.bola(0.010, 0.0085, 0.0095), oscuro, Transform3D(Basis(), (puntos[0] as Vector3) + Vector3(lado * 0.006, 0, -0.012)))
		var pulgar: Array = []
		for a: float in [-0.55, -1.15, -1.75]:
			pulgar.append(Vector3(lado * cos(a) * (q + 0.003), 0.018 + (-a) * 0.012, -sin(a) * q))
		EnMano._un_dedo(m, guante, pulgar, 0.0122)
	var muneca := palma + Vector3(lado * 0.004, -0.022 if not abierta else -0.004, 0.034)
	var hacia := (codo - muneca).normalized()
	var eje := Transform3D(Basis(Quaternion(Vector3.UP, hacia)), muneca)
	var anillos := []
	var largo := muneca.distance_to(codo)
	for k in 13:
		var t := k / 12.0
		anillos.append([0.030 + t * largo, lerpf(0.034, 0.058, t) + 0.0028 * sin(k * 2.4), lerpf(0.032, 0.054, t) + 0.0024 * sin(k * 2.1), 0.0018 * sin(k * 1.3), 0.0018 * cos(k * 1.9)])
	m.poner(Molde.tubo(anillos, 2.0, 18), manga, eje)
	m.poner(Molde.tubo([[-0.010, 0.027, 0.025], [0.012, 0.0325, 0.030], [0.040, 0.0365, 0.034], [0.050, 0.034, 0.032]], 2.0, 18), guante, eje)
	m.poner(Molde.tubo([[0.010, 0.0335, 0.031], [0.026, 0.0345, 0.032]], 2.0, 18), oscuro, eje)
	return _nodo(m, self)


## El antebrazo izquierdo atravesado, para vendarlo: el eje va con la muñeca a la derecha y el codo a la izquierda.
func _antebrazo() -> Node3D:
	var m := Molde.new()
	var guante := Operador.tela_guante(_traje)
	var manga := Operador.tela_torso(_traje)
	var acostado := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)       # +Y del molde pasa a −X
	var anillos := []
	for k in 15:
		var t := k / 14.0
		anillos.append([-0.110 + t * 0.44, lerpf(0.033, 0.058, t) + 0.0026 * sin(k * 2.4), lerpf(0.031, 0.054, t) + 0.0022 * sin(k * 2.1), 0.0016 * sin(k * 1.3), 0.0016 * cos(k * 1.9)])
	m.poner(Molde.tubo(anillos, 2.0, 18), manga, acostado)
	m.poner(Molde.tubo([[-0.150, 0.029, 0.026], [-0.128, 0.034, 0.031], [-0.106, 0.0365, 0.034], [-0.096, 0.034, 0.032]], 2.0, 18), guante, acostado)
	# El puño, a la derecha
	m.poner(Molde.bola(0.044, 0.030, 0.038), guante, Transform3D(Basis(), Vector3(0.186, 0.000, -0.004)))
	for k in 4:
		var z := -0.030 + k * 0.0195
		EnMano._un_dedo(m, guante, [Vector3(0.206, 0.018, z), Vector3(0.234, 0.006, z), Vector3(0.226, -0.022, z), Vector3(0.200, -0.026, z)], 0.0110)
	EnMano._un_dedo(m, guante, [Vector3(0.176, 0.014, 0.032), Vector3(0.204, 0.008, 0.044), Vector3(0.228, -0.004, 0.034)], 0.0118)
	return _nodo(m, self)


func _nodo(m: Molde, en: Node3D) -> Node3D:
	var n := Node3D.new()
	m.en(n)
	for hijo in n.get_children():
		if hijo is MeshInstance3D:
			EnMano._acercar(hijo as MeshInstance3D)
			(hijo as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	en.add_child(n)
	return n


func _cosa(nombre: StringName, piezas: Array, en: Node3D = null) -> Node3D:
	var m := Molde.new()
	for p: Array in piezas:
		m.poner(p[0], p[1], p[2] if p.size() > 2 else Transform3D())
	var n := _nodo(m, self if en == null else en)
	_cosas[nombre] = n
	return n


# --- Lo que se tiene en las manos ----------------------------------------------------

func _armar() -> void:
	var blanco := Colores.liso(Color("e6e2d6"), 0.7)
	var acero := Colores.liso(Color("b4b8bb"), 0.35, 0.6)
	var tela := Colores.tela(Color("e9e4d4"), 1.4)
	match forma:
		&"lata", &"racion":
			_izq = _mano(-1.0, 0.037 if forma == &"lata" else 0.034, Vector3(-0.24, -0.24, 0.24))
			_der = _mano(1.0, 0.007, Vector3(0.22, -0.22, 0.25))
			if forma == &"lata":
				_cosa(&"envase", [[Molde.tubo([[-0.056, 0.036, 0.036], [-0.053, 0.0385, 0.0385], [-0.048, 0.037, 0.037], [0.048, 0.037, 0.037], [0.053, 0.0385, 0.0385], [0.0535, 0.0350, 0.0350], [0.040, 0.0345, 0.0345]], 2.0, 28), acero],
					[Molde.tubo([[-0.044, 0.0375, 0.0375], [0.044, 0.0375, 0.0375]], 2.0, 28), Colores.liso(Color("5d6b3a"), 0.6)], [Molde.tubo([[-0.018, 0.0378, 0.0378], [0.020, 0.0378, 0.0378]], 2.0, 28), Colores.liso(Color("e2d6b2"), 0.6)]])
				var guiso: Array = [[Molde.tubo([[0.044, 0.0343, 0.0343], [0.0465, 0.0343, 0.0343]], 2.0, 24), Colores.liso(Color("6b3a1e"), 0.45)]]
				for k in 9:
					guiso.append([Molde.bola(0.008, 0.005, 0.007), Colores.liso([Color("8a4a24"), Color("c07a30"), Color("7d3b1f")][k % 3], 0.5), Transform3D(Basis(Vector3.UP, k), Vector3(cos(k * 2.4) * 0.007 * sqrt(k * 2.0), 0.0470, sin(k * 2.4) * 0.007 * sqrt(k * 2.0)))])
				_cosa(&"guiso", guiso, _cosas[&"envase"])
				_cosa(&"tapa", [[Molde.tubo([[0.0, 0.0365, 0.0365], [0.002, 0.0365, 0.0365]], 2.0, 28), acero], [Molde.tubo([[0.002, 0.012, 0.009], [0.004, 0.012, 0.009]], 2.0, 16), Colores.liso(Color("83878a"), 0.4, 0.6), Transform3D(Basis(), Vector3(0.018, 0, 0))]])
			else:
				var bolsa := Colores.liso(Color("8a7a58"), 0.55)
				_cosa(&"envase", [[Molde.tubo([[-0.085, 0.052, 0.006], [-0.075, 0.056, 0.022], [0.030, 0.056, 0.028], [0.070, 0.054, 0.020], [0.078, 0.052, 0.018], [0.0785, 0.049, 0.015], [0.050, 0.049, 0.018]], 3.0, 24), bolsa],
					[Molde.bloque(Vector3(0.070, 0.050, 0.004)), Colores.liso(Color("3a352a"), 0.8), Transform3D(Basis(), Vector3(0, -0.012, 0.026))]])
				_cosa(&"guiso", [[Molde.tubo([[0.060, 0.048, 0.016], [0.068, 0.048, 0.015]], 3.0, 24), Colores.liso(Color("9a5a2a"), 0.5)], [Molde.bola(0.010, 0.006, 0.008), Colores.liso(Color("c98a3c"), 0.5), Transform3D(Basis(), Vector3(0.012, 0.069, 0.003))], [Molde.bola(0.012, 0.006, 0.008), Colores.liso(Color("7d3b1f"), 0.5), Transform3D(Basis(), Vector3(-0.016, 0.069, 0.0))]], _cosas[&"envase"])
				_cosa(&"tapa", [[Molde.bloque(Vector3(0.106, 0.016, 0.012)), bolsa, Transform3D(Basis(), Vector3(0, 0.006, 0))]])
			# La cuchara: el mango por el puño, la pala abajo
			var cuchara := _cosa(&"cuchara", [[Molde.tubo([[-0.085, 0.0035, 0.0018], [0.060, 0.0050, 0.0020], [0.075, 0.0060, 0.0020]], 2.4, 12), acero], [Molde.bola(0.0135, 0.021, 0.0050), acero, Transform3D(Basis(), Vector3(0, -0.100, 0))]], _der)
			_cosa(&"bocado", [[Molde.bola(0.011, 0.016, 0.008), Colores.liso(Color("8a4a24"), 0.5), Transform3D(Basis(), Vector3(0, -0.101, 0.006))]], cuchara)
		&"bocado":
			_izq = _mano(-1.0, 0.020, Vector3(-0.24, -0.24, 0.24))
			_der = _mano(1.0, 0.013, Vector3(0.22, -0.22, 0.25))
			var tonos: Array = {&"snack": [Color("a8743c"), Color("c9a24a")], &"pan": [Color("cfa468"), Color("d9cba8")], &"chocolate": [Color("4a2a18"), Color("8c2f2a")], &"galletas": [Color("d8b06a"), Color("3f6a8a")], &"carne_seca": [Color("6a2a1c"), Color("b08a3a")], &"barrita": [Color("8f6234"), Color("3d7a4a")]}[cosa]
			var ancho := 0.026 if cosa != &"pan" else 0.034
			_cosa(&"envoltura", [[Molde.tubo([[-0.055, ancho * 0.9, 0.004], [-0.045, ancho, 0.011], [0.020, ancho, 0.011], [0.026, ancho * 1.12, 0.014]], 3.4, 20), Colores.liso(tonos[1], 0.45)]], _der)
			for k in 3:
				var piezas: Array = [[Molde.bloque(Vector3(ancho * 1.8, 0.024, 0.016), 5.0), Colores.liso(tonos[0], 0.75), Transform3D(Basis(), Vector3(0, 0.032 + k * 0.0225, 0))]]
				for j in 3:
					piezas.append([Molde.bola(0.004, 0.0035, 0.003), Colores.liso((tonos[0] as Color).darkened(0.25), 0.8), Transform3D(Basis(), Vector3((j - 1) * ancho * 0.5, 0.032 + k * 0.0225 + (j % 2) * 0.004, 0.008))])
				_cosa(StringName("trozo_%d" % k), piezas, _der)
		&"botella", &"cantimplora":
			var lleva := forma == &"cantimplora"
			_izq = _mano(-1.0, 0.040 if lleva else 0.031, Vector3(-0.24, -0.24, 0.24))
			_der = _mano(1.0, 0.017, Vector3(0.22, -0.22, 0.25))
			if lleva:
				var verde := Colores.liso(Color("55603c"), 0.7)
				_cosa(&"envase", [[Molde.tubo([[-0.090, 0.040, 0.026], [-0.082, 0.047, 0.031], [0.040, 0.047, 0.031], [0.066, 0.034, 0.024], [0.074, 0.017, 0.017], [0.092, 0.016, 0.016]], 2.6, 26), verde],
					[Molde.tubo([[-0.040, 0.0480, 0.0320], [-0.026, 0.0480, 0.0320]], 2.6, 26), Colores.tela(Color("3a3c30"), 1.4)], [Molde.tubo([[0.020, 0.0480, 0.0320], [0.034, 0.0480, 0.0320]], 2.6, 26), Colores.tela(Color("3a3c30"), 1.4)]])
				_cosa(&"tapa", [[Molde.tubo([[0.0, 0.0195, 0.0195], [0.022, 0.0195, 0.0195], [0.025, 0.016, 0.016]], 2.0, 20), Colores.liso(Color("23251f"), 0.6)]])
			else:
				var plastico := Colores.liso(Color("a9cfe0"), 0.15).duplicate() as StandardMaterial3D
				if cosa == &"botella_sucia":
					plastico.albedo_color = Color("b8a874")
				elif cosa == &"sales":
					plastico.albedo_color = Color("f0c878")
				plastico.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				plastico.albedo_color.a = 0.62
				_cosa(&"envase", [[Molde.tubo([[-0.105, 0.026, 0.026], [-0.098, 0.031, 0.031], [-0.060, 0.030, 0.030], [-0.052, 0.0285, 0.0285], [-0.044, 0.030, 0.030], [0.030, 0.031, 0.031], [0.064, 0.022, 0.022], [0.078, 0.0125, 0.0125], [0.096, 0.0125, 0.0125]], 2.0, 24), plastico],
					[Molde.tubo([[-0.030, 0.0315, 0.0315], [0.024, 0.0315, 0.0315]], 2.0, 24), Colores.liso(Color("2f6f9f") if cosa != &"sales" else Color("c8642a"), 0.6)], [Molde.tubo([[-0.012, 0.0318, 0.0318], [0.006, 0.0318, 0.0318]], 2.0, 24), blanco]])
				_cosa(&"tapa", [[Molde.tubo([[0.0, 0.0150, 0.0150], [0.016, 0.0150, 0.0150], [0.018, 0.013, 0.013]], 2.0, 20), Colores.liso(Color("2a5f94"), 0.5)]])
		&"pastillas":
			_izq = _mano(-1.0, 0.021, Vector3(-0.24, -0.24, 0.24))
			_der = _mano(1.0, 0.010, Vector3(0.22, -0.22, 0.25))
			_cosa(&"envase", [[Molde.tubo([[-0.040, 0.019, 0.019], [-0.037, 0.021, 0.021], [0.026, 0.021, 0.021], [0.032, 0.017, 0.017], [0.038, 0.017, 0.017]], 2.0, 24), Colores.liso(Color("d98a2c") if cosa == &"analgesico" else Color("3f7f8f"), 0.35)], [Molde.tubo([[-0.026, 0.0214, 0.0214], [0.016, 0.0214, 0.0214]], 2.0, 24), blanco],
				[Molde.tubo([[-0.006, 0.0217, 0.0217], [0.002, 0.0217, 0.0217]], 2.0, 24), Colores.liso(Color("a83228"), 0.6)]])
			_cosa(&"tapa", [[Molde.tubo([[0.0, 0.020, 0.020], [0.016, 0.020, 0.020], [0.018, 0.018, 0.018]], 2.0, 24), blanco]])
			_cosa(&"pildora", [[Molde.bola(0.0085, 0.0155, 0.0085), blanco], [Molde.bola(0.0087, 0.0082, 0.0087), Colores.liso(Color("c0392b"), 0.4), Transform3D(Basis(), Vector3(0, 0.0076, 0))]])
		&"venda", &"torniquete", &"ferula", &"kit", &"rociador", &"inyector":
			_izq = _antebrazo()
			_der = _mano(1.0, 0.016 if forma in [&"rociador", &"inyector"] else 0.024, Vector3(0.20, -0.14, 0.26) if not forma in [&"rociador", &"inyector"] else Vector3(0.17, -0.26, 0.20))
			if forma in [&"venda", &"ferula", &"kit"]:
				_cosa(&"rollo", [[Molde.tubo([[-0.026, 0.024, 0.024], [0.026, 0.024, 0.024]], 2.0, 24), tela], [Molde.tubo([[0.026, 0.010, 0.010], [0.0265, 0.010, 0.010]], 2.0, 16), Colores.liso(Color("b8b09a"), 0.9)]], _der)
				for k in 5:
					var x := 0.062 - k * 0.030
					var r := lerpf(0.0395, 0.050, (0.12 - x) / 0.25) + (0.009 if forma == &"ferula" else 0.0)
					_cosa(StringName("vuelta_%d" % k), [[Molde.tubo([[-0.021, r, r * 0.95], [-0.015, r + 0.0035, r * 0.95 + 0.0035], [0.015, r + 0.0035, r * 0.95 + 0.0035], [0.021, r, r * 0.95]], 2.0, 22), tela, Transform3D(Basis(Vector3.BACK, PI * 0.5 + (0.10 if k % 2 == 0 else -0.08)), Vector3(x, 0, 0))]], _izq)
			if forma == &"ferula":
				for k: float in [-1.0, 1.0]:
					_cosa(&"tabla_a" if k < 0 else &"tabla_b", [[Molde.bloque(Vector3(0.200, 0.012, 0.030), 5.0), Colores.liso(Color("3a6ea0"), 0.7), Transform3D(Basis(Vector3.RIGHT, k * 0.5), Vector3(0.0, k * 0.043, 0.012))]], _izq)
			if forma == &"torniquete":
				var cinta := Colores.tela(Color("23262a"), 1.4)
				_cosa(&"cinta", [[Molde.tubo([[-0.019, 0.047, 0.045], [0.019, 0.047, 0.045]], 2.0, 22), cinta, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.030, 0, 0))], [Molde.bloque(Vector3(0.046, 0.012, 0.030), 5.0), Colores.liso(Color("b8402c"), 0.6), Transform3D(Basis(), Vector3(-0.030, 0.048, 0.0))]], _izq)
				_cosa(&"varilla", [[Molde.tubo([[-0.055, 0.0055, 0.0055], [0.055, 0.0055, 0.0055]], 2.0, 12), Colores.liso(Color("2c2f33"), 0.5), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)]], _izq)
			if forma == &"rociador":
				_cosa(&"frasco", [[Molde.tubo([[-0.070, 0.017, 0.017], [-0.064, 0.020, 0.020], [0.030, 0.020, 0.020], [0.044, 0.010, 0.010], [0.050, 0.010, 0.010]], 2.0, 20), Colores.liso(Color("6fa3b8"), 0.3)], [Molde.tubo([[-0.040, 0.0204, 0.0204], [0.014, 0.0204, 0.0204]], 2.0, 20), blanco], [Molde.bloque(Vector3(0.044, 0.016, 0.018), 5.0), Colores.liso(Color("23486b"), 0.5), Transform3D(Basis(), Vector3(-0.010, 0.060, 0))]], _der)
				var bruma := Colores.liso(Color("dff0f6"), 1.0).duplicate() as StandardMaterial3D
				bruma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				bruma.albedo_color.a = 0.30
				bruma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				_cosa(&"bruma", [[Molde.tubo([[0.0, 0.003, 0.003], [0.050, 0.018, 0.018], [0.085, 0.026, 0.026]], 2.0, 16), bruma, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.032, 0.060, 0))]], _der)
			if forma == &"inyector":
				var tono: Color = {&"inyector_fuerza": Color("c8642a"), &"inyector_aliento": Color("2f7fb0"), &"inyector_pulso": Color("4c8a4a"), &"inyector_coagulante": Color("a8322c")}[cosa]
				_cosa(&"pluma", [[Molde.tubo([[-0.062, 0.009, 0.009], [-0.056, 0.0135, 0.0135], [0.046, 0.0135, 0.0135], [0.050, 0.011, 0.011]], 2.0, 20), blanco], [Molde.tubo([[-0.030, 0.0139, 0.0139], [0.026, 0.0139, 0.0139]], 2.0, 20), Colores.liso(tono, 0.45)], [Molde.tubo([[0.050, 0.008, 0.008], [0.066, 0.008, 0.008]], 2.0, 16), Colores.liso(tono.darkened(0.3), 0.5)]], _der)
				_cosa(&"tapa", [[Molde.tubo([[-0.084, 0.011, 0.011], [-0.060, 0.0145, 0.0145]], 2.0, 18), Colores.liso(Color("d8d4c6"), 0.5)]], _der)
			if forma == &"kit":
				var bolso := Colores.tela(Color("9c2f27") if cosa == &"primeros_auxilios" else (Color("2b3038") if cosa == &"kit_medico" else Color("5a6142")), 1.4)
				_cosa(&"maletin", [[Molde.bloque(Vector3(0.200, 0.050, 0.130), 6.0), bolso], [Molde.bloque(Vector3(0.176, 0.010, 0.106), 6.0), Colores.liso(Color("1c1d1c"), 0.9), Transform3D(Basis(), Vector3(0, 0.022, 0))],
					[Molde.tubo([[-0.024, 0.017, 0.017], [0.024, 0.017, 0.017]], 2.0, 18), tela, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.055, 0.034, 0.0))], [Molde.bloque(Vector3(0.040, 0.014, 0.060), 5.0), blanco, Transform3D(Basis(), Vector3(0.0, 0.032, 0.004))], [Molde.tubo([[-0.030, 0.010, 0.010], [0.026, 0.010, 0.010]], 2.0, 14), Colores.liso(Color("d98a2c"), 0.35), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.052, 0.034, 0))]])
				var solapa: Array = [[Molde.bloque(Vector3(0.202, 0.012, 0.130), 6.0), bolso, Transform3D(Basis(), Vector3(0, 0, 0.065))]]
				for tam: Vector3 in [Vector3(0.052, 0.003, 0.017), Vector3(0.017, 0.003, 0.052)]:
					solapa.append([Molde.bloque(tam, 5.0), blanco, Transform3D(Basis(), Vector3(0, 0.0065, 0.065))])
				_cosa(&"solapa", solapa, _cosas[&"maletin"])
		&"tender":
			_izq = _mano(-1.0, 0.02, Vector3(-0.09, -0.14, 0.32), true)
			_der = _mano(1.0, 0.02, Vector3(0.09, -0.14, 0.32), true)


# --- Movimiento ----------------------------------------------------------------------

## Claves [cuándo, lugar, giro] en orden. Entre una y otra pasa suave.
static func _entre(u: float, claves: Array) -> Transform3D:
	var antes: Array = claves[0]
	for c: Array in claves:
		if u < (c[0] as float):
			var t := smoothstep(0.0, 1.0, (u - (antes[0] as float)) / maxf(0.0001, (c[0] as float) - (antes[0] as float)))
			var ga := Quaternion.from_euler(antes[2])
			return Transform3D(Basis(ga.slerp(Quaternion.from_euler(c[2]), t)), (antes[1] as Vector3).lerp(c[1], t))
		antes = c
	return Transform3D(Basis.from_euler(antes[2]), antes[1])


func _ver(nombre: StringName, si: bool) -> void:
	(_cosas[nombre] as Node3D).visible = si


func _posar(u: float) -> void:
	var abajo_i := Vector3(-0.20, -0.46, -0.30)
	var abajo_d := Vector3(0.20, -0.46, -0.30)
	var cero := Vector3.ZERO
	match forma:
		&"lata", &"racion":
			# Izquierda sostiene; derecha tira de la tapa, mete la cuchara y come dos veces
			var quieta := Vector3(-0.045, -0.150, -0.40)
			_izq.transform = _entre(u, [[0.0, abajo_i, cero], [0.09, quieta, Vector3(0.45, 0.10, 0.08)], [0.90, quieta, Vector3(0.45, 0.10, 0.08)], [1.0, abajo_i, cero]])
			var envase: Node3D = _cosas[&"envase"]
			envase.transform = _izq.transform
			var tapa: Node3D = _cosas[&"tapa"]
			var alto := 0.053 if forma == &"lata" else 0.079
			var abre := smoothstep(0.13, 0.25, u)
			tapa.visible = u < 0.31
			var bisagra := Transform3D(Basis(Vector3.BACK, abre * 1.9), Vector3(-0.036, alto, 0)) * Transform3D(Basis(), Vector3(0.036, 0, 0))
			tapa.transform = envase.transform * bisagra
			if u > 0.25:
				tapa.position += Vector3(-0.05, -0.30, 0.0) * smoothstep(0.25, 0.31, u)
			var boca := envase.transform * Vector3(0, alto - 0.010, 0)
			_ver(&"cuchara", u > 0.29)
			var en_tapa := envase.transform * Vector3(0.050, alto + 0.012, 0.010)
			var sobre := boca + Vector3(0.022, 0.135, 0.020)
			var dentro := boca + Vector3(0.012, 0.088, 0.010)
			var en_boca := Vector3(0.060, -0.135, -0.205)
			var hunde := Vector3(0.10, 0.0, -0.18)
			var lleva := Vector3(-0.95, 0.35, -0.95)
			_der.transform = _entre(u, [[0.0, abajo_d, cero], [0.12, en_tapa, Vector3(0.4, 0, -0.5)], [0.25, en_tapa + Vector3(-0.055, 0.060, 0.02), Vector3(0.4, 0, 0.3)], [0.30, abajo_d, cero],
				[0.36, sobre, hunde], [0.41, dentro, hunde], [0.45, sobre, hunde], [0.51, en_boca, lleva], [0.57, en_boca, lleva], [0.63, sobre, hunde], [0.68, dentro, hunde], [0.72, sobre, hunde], [0.79, en_boca, lleva], [0.85, en_boca, lleva], [0.94, abajo_d, cero]])
			_ver(&"bocado", (u > 0.41 and u < 0.53) or (u > 0.68 and u < 0.81))
			(_cosas[&"guiso"] as Node3D).position.y = -0.0010 * (smoothstep(0.41, 0.43, u) + smoothstep(0.68, 0.70, u)) if forma == &"lata" else 0.0
		&"bocado":
			var delante := Vector3(0.050, -0.120, -0.36)
			var en_boca := Vector3(0.045, -0.155, -0.185)
			var recto := Vector3(0.30, 0.0, 0.15)
			var come := Vector3(0.95, 0.10, 0.30)
			_der.transform = _entre(u, [[0.0, abajo_d, cero], [0.14, delante, recto], [0.24, delante, recto], [0.34, en_boca, come], [0.40, en_boca, come], [0.52, delante, recto], [0.64, en_boca, come], [0.70, en_boca, come], [0.80, delante, recto], [0.88, en_boca, come], [1.0, abajo_d, cero]])
			_izq.transform = _entre(u, [[0.0, abajo_i, cero], [0.13, delante + Vector3(-0.055, 0.035, 0.0), Vector3(0.3, 0, -0.5)], [0.24, delante + Vector3(-0.13, 0.00, 0.03), Vector3(0.3, 0, 0.5)], [0.34, abajo_i, cero]])
			_ver(&"trozo_2", u < 0.37)
			_ver(&"trozo_1", u < 0.67)
			_ver(&"trozo_0", u < 0.90)
		&"botella", &"cantimplora":
			var alto := 0.092
			var quieta := Vector3(-0.020, -0.135, -0.38)
			var recta := Vector3(0.12, 0.10, 0.06)
			var bebe := Vector3(0.010, -0.010, -0.250)
			var volcada := Vector3(1.95, 0.05, 0.10)
			_izq.transform = _entre(u, [[0.0, abajo_i, cero], [0.12, quieta, recta], [0.30, quieta, recta], [0.41, bebe, volcada], [0.54, bebe + Vector3(0, 0.012, 0.004), volcada + Vector3(0.14, 0, 0)], [0.72, bebe + Vector3(0, 0.022, 0.004), volcada + Vector3(0.28, 0, 0)], [0.82, quieta, recta], [0.93, quieta, recta], [1.0, abajo_i, cero]])
			(_cosas[&"envase"] as Node3D).transform = _izq.transform
			var tapa: Node3D = _cosas[&"tapa"]
			var puesta := _izq.transform * Transform3D(Basis(), Vector3(0, alto - 0.012, 0))
			var en_tapa := quieta + Basis.from_euler(recta) * Vector3(0, alto + 0.004, 0)
			var gira := TAU * 0.9
			_der.transform = _entre(u, [[0.0, abajo_d, cero], [0.12, en_tapa, Vector3(0.25, 0.5, 0.0)], [0.17, en_tapa, Vector3(0.25, -0.5, 0.0)], [0.20, en_tapa, Vector3(0.25, 0.4, 0.0)], [0.26, en_tapa + Vector3(0, 0.030, 0), Vector3(0.25, -0.5, 0.0)], [0.34, Vector3(0.16, -0.24, -0.36), cero], [0.80, Vector3(0.16, -0.24, -0.36), cero], [0.87, en_tapa, Vector3(0.25, -0.4, 0.0)], [0.93, en_tapa, Vector3(0.25, 0.5, 0.0)], [1.0, abajo_d, cero]])
			if u < 0.20 or u > 0.88:
				tapa.transform = puesta * Transform3D(Basis(Vector3.UP, u * gira * 4.0), cero)
			else:
				tapa.transform = _der.transform * Transform3D(Basis(), Vector3(0, -0.008, 0))
		&"pastillas":
			var quieta := Vector3(-0.030, -0.110, -0.36)
			var recta := Vector3(0.12, 0.10, 0.06)
			var vuelca := Vector3(0.10, 0.10, -0.55)
			_izq.transform = _entre(u, [[0.0, abajo_i, cero], [0.10, quieta, recta], [0.24, quieta, recta], [0.33, quieta + Vector3(-0.012, 0.020, 0), vuelca], [0.42, quieta + Vector3(-0.012, 0.020, 0), vuelca], [0.52, quieta, recta], [0.62, abajo_i, cero]])
			# El frasco gira en los dedos más que la mano
			(_cosas[&"envase"] as Node3D).transform = _izq.transform * Transform3D(Basis(Vector3.BACK, -1.15 * smoothstep(0.24, 0.33, u) * (1.0 - smoothstep(0.42, 0.52, u))), cero)
			var en_tapa := quieta + Basis.from_euler(recta) * Vector3(0, 0.045, 0)
			var palma := quieta + Vector3(0.075, -0.045, 0.0)
			var en_boca := Vector3(0.040, -0.085, -0.170)
			_der.transform = _entre(u, [[0.0, abajo_d, cero], [0.10, en_tapa, Vector3(0.25, 0.5, 0)], [0.18, en_tapa + Vector3(0, 0.030, 0), Vector3(0.25, -0.5, 0)], [0.25, Vector3(0.14, -0.22, -0.34), cero], [0.32, palma, Vector3(0.9, 0.3, -0.2)], [0.45, palma, Vector3(0.9, 0.3, -0.2)], [0.55, palma + Vector3(-0.02, 0.05, 0.05), Vector3(0.4, 0.1, 0.1)], [0.66, en_boca, Vector3(0.5, 0.2, 0.5)], [0.74, en_boca, Vector3(0.7, 0.2, 0.5)], [0.92, abajo_d, cero]])
			var tapa: Node3D = _cosas[&"tapa"]
			tapa.visible = u < 0.26
			tapa.transform = _izq.transform * Transform3D(Basis(), Vector3(0, 0.030, 0)) if u < 0.11 else _der.transform * Transform3D(Basis(), Vector3(0, -0.010, 0))
			var pildora: Node3D = _cosas[&"pildora"]
			pildora.visible = u > 0.33 and u < 0.69
			var sale := (_cosas[&"envase"] as Node3D).transform * Vector3(0, 0.040, 0)
			var cae := smoothstep(0.33, 0.40, u)
			var en_dedos := _der.transform * Vector3(0.0, 0.036, 0.022)
			pildora.transform = Transform3D(Basis(Vector3.BACK, 1.2 - cae * 0.8), sale.lerp(en_dedos, cae * cae))
		&"venda", &"ferula", &"torniquete", &"kit", &"rociador", &"inyector":
			var desde := 0.0
			var brazo := Vector3(-0.030, -0.110, -0.40)
			var tuerce := Vector3(0.18, 0.12, 0.16)
			var abajo_b := Vector3(-0.30, -0.42, -0.34)
			if forma == &"kit":
				# Primero abre el estuche y saca el rollo
				desde = 0.30
				var maletin: Node3D = _cosas[&"maletin"]
				maletin.transform = _entre(u, [[0.0, Vector3(0.02, -0.50, -0.42), Vector3(0.5, 0, 0)], [0.08, Vector3(0.02, -0.170, -0.42), Vector3(0.62, 0, 0)], [0.27, Vector3(0.02, -0.170, -0.42), Vector3(0.62, 0, 0)], [0.36, Vector3(0.02, -0.52, -0.42), Vector3(0.5, 0, 0)]])
				maletin.visible = u < 0.36
				(_cosas[&"solapa"] as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, -2.1 * smoothstep(0.09, 0.17, u)), Vector3(0, 0.030, -0.065))
			var v := clampf((u - desde) / (1.0 - desde), 0.0, 1.0)
			_izq.transform = _entre(v, [[0.0, abajo_b, tuerce], [0.12, brazo, tuerce], [0.90, brazo, tuerce], [1.0, abajo_b, tuerce]])
			if forma in [&"venda", &"ferula", &"kit"]:
				var tablas := 0.22 if forma == &"ferula" else 0.0
				var g := clampf((v - 0.16 - tablas) / (0.66 - tablas), 0.0, 1.0)
				var angulo := g * TAU * 5.0
				var x := lerpf(0.062, -0.058, g)
				var gira := _izq.transform * Vector3(x, cos(angulo) * 0.075, sin(angulo) * 0.075 + 0.01)
				_der.transform = _entre(v, [[0.0, abajo_d, cero], [0.16, _izq.transform * Vector3(0.062, 0.075, 0.01), Vector3(0, 0, -1.35)]])
				if g > 0.0:
					_der.transform = Transform3D(Basis.from_euler(Vector3(0.35 * sin(angulo), 0, -1.35 + 0.25 * cos(angulo))), gira)
				if v > 0.84:
					var baja := smoothstep(0.84, 0.97, v)
					_der.transform = Transform3D(Basis.from_euler(Vector3(0, 0, -1.2)), gira.lerp(abajo_d, baja))
				if forma == &"kit" and u < desde + 0.06:
					var maletin: Node3D = _cosas[&"maletin"]
					var toma := maletin.transform * Vector3(-0.02, 0.075, 0.0)
					_der.transform = _entre(u, [[0.0, abajo_d, cero], [0.09, maletin.transform * Vector3(0.05, 0.055, 0.07), Vector3(0.6, 0, -0.5)], [0.17, maletin.transform * Vector3(0.09, 0.12, -0.04), Vector3(0.2, 0, -0.2)], [0.24, toma, Vector3(0.7, 0, -0.9)], [0.36, _izq.transform * Vector3(0.062, 0.075, 0.01), Vector3(0, 0, -1.35)]])
				_ver(&"rollo", forma != &"kit" or u > 0.24)
				(_cosas[&"rollo"] as Node3D).scale = Vector3(1.0 - 0.45 * g, 1.0, 1.0 - 0.45 * g)
				for k in 5:
					_ver(StringName("vuelta_%d" % k), g > (k + 0.6) / 5.0)
				if forma == &"ferula":
					for n: StringName in [&"tabla_a", &"tabla_b"]:
						var k := -1.0 if n == &"tabla_a" else 1.0
						_ver(n, v > 0.12)
						(_cosas[n] as Node3D).position = Vector3(0, k * 0.16 * (1.0 - smoothstep(0.12, 0.32, v)), 0)
			elif forma == &"torniquete":
				var cinta: Node3D = _cosas[&"cinta"]
				var aprieta := smoothstep(0.42, 0.82, v)
				cinta.visible = v > 0.10
				cinta.position = Vector3(0.18 * (1.0 - smoothstep(0.12, 0.30, v)), 0, 0)
				cinta.scale = Vector3(1.0, 1.0 - 0.07 * aprieta, 1.0 - 0.07 * aprieta)
				var varilla: Node3D = _cosas[&"varilla"]
				varilla.visible = cinta.visible
				varilla.transform = Transform3D(Basis(Vector3.UP, aprieta * TAU * 1.5), cinta.position + Vector3(-0.030, 0.060, 0.0))
				var punta := _izq.transform * (varilla.transform * Vector3(0.045, 0.012, 0))
				_der.transform = _entre(v, [[0.0, abajo_d, cero], [0.12, _izq.transform * Vector3(0.18, 0.055, 0.02), Vector3(0.2, 0, -0.9)], [0.30, _izq.transform * Vector3(-0.01, 0.070, 0.02), Vector3(0.2, 0, -0.9)], [0.42, punta, Vector3(0.3, 0, -0.4)]])
				if v > 0.42:
					_der.transform = Transform3D(Basis.from_euler(Vector3(0.3, 0.4 * sin(aprieta * TAU * 1.5), -0.4)), punta)
				if v > 0.84:
					_der.position = punta.lerp(abajo_d, smoothstep(0.84, 0.97, v))
			elif forma == &"rociador":
				var cerca := _izq.transform * Vector3(0.120, 0.055, 0.05)
				var paso := _izq.transform * Vector3(0.055, 0.055, 0.05)
				_der.transform = _entre(v, [[0.0, abajo_d, cero], [0.18, cerca, Vector3(0.1, 0, 0.62)], [0.40, paso, Vector3(0.1, 0, 0.62)], [0.46, cerca, Vector3(0.1, 0, 0.62)], [0.72, paso, Vector3(0.1, 0, 0.62)], [0.92, abajo_d, cero]])
				_ver(&"bruma", (v > 0.20 and v < 0.40) or (v > 0.46 and v < 0.68))
			else:
				# La pluma: quita la tapa, apoya, aprieta y sostiene
				var sobre := _izq.transform * Vector3(-0.030, 0.165, 0.020)
				var clava := _izq.transform * Vector3(-0.030, 0.112, 0.012)
				var recta := Vector3(-0.10, 0, 0.12)
				_der.transform = _entre(v, [[0.0, abajo_d, cero], [0.18, sobre, recta], [0.36, sobre, recta], [0.44, clava, recta], [0.74, clava + Vector3(0, -0.004, 0), recta], [0.82, sobre, recta], [0.96, abajo_d, cero]])
				var tapa: Node3D = _cosas[&"tapa"]
				tapa.visible = v < 0.34
				tapa.position = Vector3(0.10, -0.24, 0.05) * smoothstep(0.20, 0.34, v)
		&"tender":
			for lado: float in [-1.0, 1.0]:
				var mano: Node3D = _izq if lado < 0.0 else _der
				var fase := absf(sin(u * PI * 3.0 + (0.0 if lado < 0.0 else 0.35)))
				mano.transform = Transform3D(Basis.from_euler(Vector3(0.42 - 0.35 * fase, lado * 0.16, lado * 0.12)), Vector3(lado * 0.115, -0.165 + 0.025 * fase, -0.30 - 0.13 * fase).lerp(abajo_i if lado < 0.0 else abajo_d, 1.0 - smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.90, 1.0, u))))
