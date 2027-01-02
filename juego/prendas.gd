class_name Prendas
extends RefCounted
## Lo que se pone el operador desde la 0.17.0: chalecos y pecheras de formas distintas, auriculares, máscaras, y los accesorios del cuello
## y la cara. Medidas del Operador: Y hacia arriba, el frente es -Z. En el torso el pecho está a -0,15 y en la cabeza la cara a -0,10.

const NUEVOS_CHALECOS: Array[StringName] = [&"pechera_cuatro", &"pechera_alforjas", &"blindado_oculto", &"blindado_liso", &"blindado_asalto"]


static func _b(m: Molde, medida: Vector3, tela: Material, en: Vector3, giro := Basis()) -> void:
	m.poner(Molde.bloque(medida, 5.0), tela, Transform3D(giro, en))


## Un portacargador al frente, con el cargador que asoma y su cinta.
static func _porta(m: Molde, x: float, y: float, alto: float, tela: Material, solapa: Material, asoma := true) -> void:
	if asoma:
		_b(m, Vector3(0.058, 0.060, 0.024), Colores.metal(), Vector3(x, y + alto * 0.5 + 0.018, -0.176))
	_b(m, Vector3(0.070, alto, 0.040), tela, Vector3(x, y, -0.176))
	_b(m, Vector3(0.014, alto * 0.9, 0.044), solapa, Vector3(x, y + 0.012, -0.177))


static func chaleco(m: Molde, tipo: StringName, tela: Material, bolsa: Material) -> void:
	var correa := Colores.tela(Color("33332a"))
	match tipo:
		&"pechera_cuatro", &"pechera_alforjas":
			# Solo tirantes y una faja: sin placas ni espalda
			m.poner(Molde.tubo([[0.150, 0.180, 0.142], [0.165, 0.188, 0.150], [0.300, 0.190, 0.150], [0.312, 0.184, 0.144]], 3.2), tela)
			for lado: float in [-1.0, 1.0]:
				var t := Molde.barra(Vector3(lado * 0.095, 0.30, -0.150), Vector3(lado * 0.105, 0.540, -0.090), 0.020, 0.020, 6)
				m.poner(t[0], correa, t[1])
				var hombro := Molde.barra(Vector3(lado * 0.105, 0.545, -0.095), Vector3(lado * 0.105, 0.560, 0.085), 0.024, 0.024, 6)
				m.poner(hombro[0], correa, hombro[1])
				var atras := Molde.barra(Vector3(lado * 0.105, 0.555, 0.085), Vector3(-lado * 0.090, 0.29, 0.148), 0.020, 0.020, 6)
				m.poner(atras[0], correa, atras[1])
				_b(m, Vector3(0.036, 0.026, 0.018), Colores.metal(), Vector3(lado * 0.099, 0.43, -0.132))
			if tipo == &"pechera_cuatro":
				for x: float in [-0.130, -0.050, 0.050, 0.130]:
					_porta(m, x, 0.225, 0.120, bolsa, correa)
			else:
				_porta(m, 0.0, 0.225, 0.120, bolsa, correa)
				for lado: float in [-1.0, 1.0]:
					_b(m, Vector3(0.105, 0.170, 0.062), bolsa, Vector3(lado * 0.112, 0.220, -0.172), Basis(Vector3.UP, lado * -0.28))
					_b(m, Vector3(0.112, 0.060, 0.070), tela, Vector3(lado * 0.112, 0.280, -0.174), Basis(Vector3.UP, lado * -0.28))
					_b(m, Vector3(0.022, 0.018, 0.012), Colores.metal(), Vector3(lado * 0.122, 0.244, -0.206), Basis(Vector3.UP, lado * -0.28))
		&"blindado_oculto":
			# Va casi pegado al cuerpo, con dos bolsitas
			m.poner(Molde.tubo([[0.120, 0.176, 0.134], [0.150, 0.184, 0.140], [0.440, 0.190, 0.140], [0.500, 0.150, 0.124]], 3.0), Colores.tela(Color("2e3134"), 3.0))
			for lado: float in [-1.0, 1.0]:
				_b(m, Vector3(0.060, 0.030, 0.230), Colores.tela(Color("2e3134"), 3.0), Vector3(lado * 0.120, 0.548, 0.0), Basis(Vector3.RIGHT, 0.06))
				_b(m, Vector3(0.050, 0.055, 0.024), correa, Vector3(lado * 0.100, 0.200, -0.146))
			_b(m, Vector3(0.300, 0.032, 0.010), correa, Vector3(0, 0.300, -0.142))
		&"blindado_liso":
			# Una placa grande al frente, sin bolsillos: solo la bolsa de adentro
			m.poner(Molde.tubo([[0.100, 0.182, 0.142], [0.130, 0.198, 0.158], [0.460, 0.198, 0.158], [0.515, 0.158, 0.138]], 3.8), tela)
			m.poner(Molde.tubo([[0.150, 0.118, 0.014, 0, -0.160], [0.170, 0.135, 0.022, 0, -0.160], [0.400, 0.135, 0.022, 0, -0.160], [0.470, 0.092, 0.014, 0, -0.156]], 5.0, 22), bolsa)
			for lado: float in [-1.0, 1.0]:
				_b(m, Vector3(0.076, 0.044, 0.270), tela, Vector3(lado * 0.120, 0.552, 0.0), Basis(Vector3.RIGHT, 0.08))
				_b(m, Vector3(0.030, 0.150, 0.180), bolsa, Vector3(lado * 0.196, 0.230, 0.0))
				for y: float in [0.190, 0.260]:
					_b(m, Vector3(0.034, 0.020, 0.186), correa, Vector3(lado * 0.198, y, 0.0))
			m.poner(Molde.tubo([[0.535, 0.120, 0.112], [0.600, 0.106, 0.102], [0.606, 0.096, 0.092]], 2.2, 20), tela)
		&"blindado_asalto":
			# El más completo: cuello, hombreras, faldón, tres cargadores y una bolsa grande abajo
			m.poner(Molde.tubo([[0.090, 0.186, 0.146], [0.120, 0.202, 0.162], [0.465, 0.202, 0.162], [0.520, 0.160, 0.140]], 3.8), tela)
			m.poner(Molde.tubo([[0.540, 0.128, 0.118], [0.640, 0.114, 0.110], [0.648, 0.100, 0.096]], 2.2, 20), tela)
			m.poner(Molde.tubo([[-0.150, 0.098, 0.022, 0, -0.156], [-0.040, 0.118, 0.026, 0, -0.164], [0.090, 0.122, 0.024, 0, -0.166]], 4.0, 18), tela)
			for lado: float in [-1.0, 1.0]:
				m.poner(Molde.tubo([[-0.110, 0.058, 0.080], [-0.010, 0.094, 0.104], [0.062, 0.064, 0.078]], 2.6, 16), tela, Transform3D(Basis(Vector3.BACK, -lado * 0.38), Vector3(lado * 0.240, 0.448, 0.0)))
				m.poner(Molde.tubo([[-0.112, 0.060, 0.082], [-0.098, 0.066, 0.088]], 2.6, 16), correa, Transform3D(Basis(Vector3.BACK, -lado * 0.38), Vector3(lado * 0.240, 0.448, 0.0)))
				_b(m, Vector3(0.036, 0.170, 0.150), bolsa, Vector3(lado * 0.204, 0.225, 0.01))
			for x: float in [-0.105, -0.026, 0.053]:
				_porta(m, x, 0.335, 0.110, bolsa, correa)
			for y: float in [0.368, 0.305]:
				_b(m, Vector3(0.066, 0.054, 0.040), bolsa, Vector3(0.132, y, -0.176))
				_b(m, Vector3(0.068, 0.018, 0.044), tela, Vector3(0.132, y + 0.020, -0.177))
			_b(m, Vector3(0.250, 0.105, 0.060), bolsa, Vector3(-0.010, 0.185, -0.182))
			_b(m, Vector3(0.258, 0.034, 0.068), tela, Vector3(-0.010, 0.226, -0.183))
			for x: float in [-0.075, 0.055]:
				_b(m, Vector3(0.024, 0.040, 0.012), Colores.metal(), Vector3(x, 0.206, -0.219))


# --- Cabeza ------------------------------------------------------------------------

static func auriculares(m: Molde, cual: StringName, suelto := true) -> void:
	var negro := Colores.metal()
	var datos: Array = {&"auricular_basico": [Color("7d2a22"), 0.90, false], &"auricular_pro": [Color("6b5f45"), 1.06, true], &"orejeras": [Color("b08a24"), 1.14, false]}.get(cual, [Color("4e4d39"), 1.0, true])
	var tela := Colores.liso(datos[0], 0.7)
	for lado: float in [-1.0, 1.0]:
		var t := Transform3D(Basis(Vector3.BACK, -lado * PI * 0.5).scaled(Vector3.ONE * (datos[1] as float)), Vector3(lado * 0.078, 0.072, 0.008))
		m.poner(Molde.tubo([[0.0, 0.034, 0.042], [0.012, 0.040, 0.050], [0.038, 0.036, 0.046], [0.044, 0.026, 0.034]], 2.6), tela, t)
		if suelto:
			_b(m, Vector3(0.012, 0.075, 0.016), negro, Vector3(lado * 0.118, 0.115, 0.018))
		if cual == &"auricular_pro":
			_b(m, Vector3(0.010, 0.022, 0.030), negro, Vector3(lado * 0.126, 0.070, -0.012))
			m.poner(Molde.bola(0.006, 0.006, 0.006), Colores.liso(Color("6fe08a"), 0.3), Transform3D(Basis(), Vector3(lado * 0.128, 0.092, -0.020)))
	if cual == &"orejeras" and suelto:
		# La diadema del objeto suelto. La puesta la ajusta Diadema a lo que se lleve en la cabeza
		for k in 10:
			var a := PI * (k + 0.5) / 10.0
			_b(m, Vector3(0.012, 0.042, 0.022), negro, Vector3(cos(a) * 0.118, 0.110 + sin(a) * 0.140, 0.010), Basis(Vector3.BACK, a))
	if datos[2]:
		var micro := Molde.barra(Vector3(-0.115, 0.05, -0.01), Vector3(-0.040, 0.000, -0.108), 0.004, 0.004, 6)
		m.poner(micro[0], negro, micro[1])


const MASCARAS: Array[StringName] = [&"mascara_gas", &"mascara_gas_doble", &"mascara_visor"]

## Máscaras antigás: solo aspecto.
static func mascara(m: Molde, cual: StringName) -> void:
	var goma := Colores.liso(Color("23262a") if cual != &"mascara_gas" else Color("3f4634"), 0.65)
	var vidrio := Colores.liso(Color("4f6a74"), 0.10, 0.5)
	var negro := Colores.metal()
	m.poner(Molde.tubo([[-0.048, 0.030, 0.036, 0, -0.060], [-0.020, 0.062, 0.074, 0, -0.040], [0.040, 0.080, 0.094, 0, -0.020], [0.088, 0.081, 0.096, 0, -0.014], [0.100, 0.076, 0.090, 0, -0.012]], 2.3, 20), goma)
	if cual == &"mascara_visor":
		m.poner(Molde.tubo([[0.030, 0.066, 0.030, 0, -0.092], [0.044, 0.073, 0.036, 0, -0.092], [0.076, 0.073, 0.036, 0, -0.090], [0.090, 0.066, 0.028, 0, -0.086]], 3.0, 22), vidrio)
	else:
		for lado: float in [-1.0, 1.0]:
			var ojo := Transform3D(Basis(Vector3.UP, -lado * 0.42) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(lado * 0.034, 0.058, -0.104))
			m.poner(Molde.tubo([[-0.004, 0.028, 0.026], [0.010, 0.028, 0.026], [0.012, 0.024, 0.022]], 2.0, 18), negro, ojo)
			m.poner(Molde.tubo([[0.012, 0.022, 0.020], [0.013, 0.021, 0.019]], 2.0, 18), vidrio, ojo)
	var filtros: Array = [[Vector3(0, -0.012, -0.112), Basis(Vector3.RIGHT, -PI * 0.5 + 0.35)]] if cual == &"mascara_gas" else [[Vector3(-0.052, 0.000, -0.088), Basis(Vector3.UP, 0.95) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.25)], [Vector3(0.052, 0.000, -0.088), Basis(Vector3.UP, -0.95) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.25)]]
	for f: Array in filtros:
		m.poner(Molde.tubo([[0.0, 0.020, 0.020], [0.012, 0.020, 0.020], [0.013, 0.036, 0.036], [0.044, 0.036, 0.036], [0.046, 0.030, 0.030]], 2.0, 20), Colores.liso(Color("5c6446"), 0.6), Transform3D(f[1], f[0]))
		m.poner(Molde.tubo([[0.046, 0.024, 0.024], [0.047, 0.023, 0.023]], 2.0, 16), negro, Transform3D(f[1], f[0]))
	if cual != &"mascara_gas":
		m.poner(Molde.tubo([[0.0, 0.016, 0.016], [0.016, 0.018, 0.018]], 2.0, 16), negro, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.2), Vector3(0, 0.006, -0.112)))
	# Arnés de goma por detrás
	for y: float in [0.050, 0.110]:
		m.poner(Molde.tubo([[y, 0.084, 0.104, 0, 0.0], [y + 0.012, 0.084, 0.104, 0, 0.0]], 2.2, 20), goma)


## Lo que va debajo del casco o en su lugar: gorra o pasamontañas.
static func bajo_casco(m: Molde, cual: StringName, camo: Material, hay_casco: bool) -> void:
	match cual:
		&"pasamontanas", &"pasamontanas_a", &"pasamontanas_n":
			var tela := Colores.tela({&"pasamontanas": Color("26282a"), &"pasamontanas_a": Color("a08c66")}.get(cual, Color("cfd4d6")), 5.0)
			# Dos partes: deja la franja de los ojos libre
			m.poner(Molde.tubo([[-0.062, 0.066, 0.074, 0, -0.004], [-0.030, 0.066, 0.082, 0, -0.012], [0.010, 0.080, 0.098, 0, -0.012], [0.040, 0.0825, 0.1005, 0, -0.010], [0.043, 0.078, 0.095, 0, -0.010]], 2.1, 22), tela)
			m.poner(Molde.tubo([[0.074, 0.079, 0.096, 0, -0.008], [0.078, 0.0835, 0.1015, 0, -0.008], [0.150, 0.0840, 0.1030, 0, -0.004], [0.194, 0.072, 0.088], [0.218, 0.046, 0.056], [0.226, 0.010, 0.012]], 2.1, 22), tela)
			for lado: float in [-1.0, 1.0]:
				_b(m, Vector3(0.012, 0.046, 0.110), tela, Vector3(lado * 0.0790, 0.058, 0.026))
			_b(m, Vector3(0.150, 0.046, 0.020), tela, Vector3(0, 0.058, 0.090))
		&"gorra_visera", &"gorra_negra":
			if hay_casco:
				return
			var tela: Material = camo if cual == &"gorra_visera" else Colores.tela(Color("25272a"), 5.0)
			m.poner(Molde.tubo([[0.085, 0.087, 0.108], [0.13, 0.090, 0.112], [0.18, 0.085, 0.106], [0.215, 0.062, 0.078], [0.228, 0.015, 0.02]], 2.2, 20), tela)
			m.poner(Molde.tubo([[0.0, 0.074, 0.064, 0, -0.142], [0.010, 0.076, 0.068, 0, -0.142]], 2.6, 20), tela, Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.082, 0.0)))
			m.poner(Molde.bola(0.008, 0.006, 0.008), tela, Transform3D(Basis(), Vector3(0, 0.230, 0)))


## Lentes y demás de la cara.
static func accesorio(m: Molde, cual: StringName) -> void:
	if cual in [&"", &"sin_accesorio", &"gafas_claras"]:      # las claras son parte del cuerpo nuevo
		return
	if cual in Complementos.NUEVAS_GAFAS:
		Complementos.lentes(m, cual)
		return
	var aro := Colores.liso(Color("3a3d40"), 0.45)
	var vidrio := Colores.liso(Color("c8a13c"), 0.08, 0.5)
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.tubo([[-0.0135, 0.020, 0.004], [-0.004, 0.027, 0.005], [0.012, 0.027, 0.005], [0.0150, 0.022, 0.004]], 2.8, 18), vidrio, Transform3D(Basis(Vector3.UP, -lado * 0.22), Vector3(lado * 0.031, 0.058, -0.111)))
		_b(m, Vector3(0.054, 0.004, 0.007), aro, Vector3(lado * 0.031, 0.074, -0.111), Basis(Vector3.UP, -lado * 0.22))
		var pata := Molde.barra(Vector3(lado * 0.058, 0.070, -0.104), Vector3(lado * 0.084, 0.064, 0.004), 0.0028, 0.0028, 6)
		m.poner(pata[0], aro, pata[1])
	_b(m, Vector3(0.016, 0.004, 0.005), aro, Vector3(0, 0.066, -0.115))


# --- Cuello y pecho, en las medidas del torso ----------------------------------------

## `sale`: cuánto más adelante va el pecho por el chaleco que lleve.
static func cuello(m: Molde, con: Dictionary, sale: float) -> void:
	var bufanda: StringName = con.get(&"bufanda", &"")
	if not bufanda in [&"", &"sin_bufanda"]:
		var tono: Color = {&"bufanda_arena": Color("b49a6c"), &"bufanda_verde": Color("56623f"), &"bufanda_negra": Color("2a2c2e"), &"bufanda_roja": Color("8a2f2a")}[bufanda]
		var tela := Colores.tela(tono, 7.0)
		m.poner(Molde.tubo([[0.560, 0.112, 0.108], [0.585, 0.128, 0.124], [0.620, 0.118, 0.116], [0.650, 0.106, 0.108], [0.672, 0.090, 0.096, 0, -0.004]], 2.0, 22), tela)
		m.poner(Molde.tubo([[0.590, 0.130, 0.126, 0, -0.004], [0.606, 0.134, 0.130, 0, -0.006], [0.622, 0.122, 0.120, 0, -0.004]], 2.0, 22), Colores.tela(tono.darkened(0.18), 7.0))
		_b(m, Vector3(0.070, 0.060, 0.048), tela, Vector3(0.030, 0.568, -0.122), Basis(Vector3.BACK, 0.3))
		for p: Array in [[Vector3(0.012, 0.505, -0.142 - sale), 0.10, 0.052], [Vector3(0.056, 0.488, -0.138 - sale), -0.16, 0.046]]:
			_b(m, Vector3(p[2], 0.135, 0.014), tela, p[0], Basis(Vector3.BACK, p[1]) * Basis(Vector3.RIGHT, -0.10))
			for k in 4:
				_b(m, Vector3(0.005, 0.022, 0.006), tela, (p[0] as Vector3) + Vector3((k - 1.5) * 0.012, -0.078, 0.0))
	var collar: StringName = con.get(&"collar", &"")
	if not collar in [&"", &"sin_collar"]:
		var tela: Material = {&"collar_cuero": Colores.liso(Color("4a2f1d"), 0.8), &"collar_cadena": Colores.liso(Color("c3c8cb"), 0.2, 0.8), &"collar_cuentas": Colores.liso(Color("7a4a2a"), 0.5),
			&"collar_trenzado": Colores.tela(Color("565c3c"), 9.0), &"collar_bolitas": Colores.liso(Color("b4b9bd"), 0.22, 0.8)}[collar]
		_colgante(m, tela, 0.096, 0.520, -0.138 - sale * 0.9, collar in [&"collar_cuentas", &"collar_bolitas"], {&"collar_cuero": 0.0032, &"collar_trenzado": 0.0046, &"collar_bolitas": 0.0034}.get(collar, 0.0026))
		if collar == &"collar_cuero":
			m.poner(Molde.tubo([[0.0, 0.002, 0.002], [0.020, 0.006, 0.004], [0.026, 0.004, 0.003]], 2.0, 10), Colores.liso(Color("e8e0c8"), 0.4), Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.492, -0.144 - sale * 0.9)))
	var medalla: StringName = con.get(&"medallon", &"")
	if not medalla in [&"", &"sin_medallon"]:
		if not medalla in [&"placa_acero_id", &"placa_negra_id", &"medalla_id"]:
			var cordel := medalla in [&"colmillo", &"moneda_m"]
			_colgante(m, Colores.liso(Color("4a2f1d"), 0.8) if cordel else Colores.liso(Color("8c9195") if medalla != &"cumbre_m" else Color("3a3d40"), 0.30, 0.6), 0.088, 0.500, -0.150 - sale, false, 0.0026 if cordel else 0.0020)
			Complementos.medallon(m, medalla, -0.163 - sale)
			return
		var metal := Colores.liso({&"placa_acero_id": Color("b9bec2"), &"placa_negra_id": Color("2b2d30"), &"medalla_id": Color("b8923f")}[medalla], 0.28, 0.75)
		_colgante(m, Colores.liso(Color("a3a8ab"), 0.25, 0.7), 0.088, 0.500, -0.150 - sale, false, 0.0022)
		var z := -0.162 - sale
		if medalla == &"medalla_id":
			m.poner(Molde.tubo([[0.0, 0.019, 0.019], [0.003, 0.020, 0.020], [0.004, 0.017, 0.017]], 2.0, 20), metal, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.478, z)))
		else:
			for k in 2:
				_b(m, Vector3(0.026, 0.044, 0.003), metal, Vector3(-0.006 + k * 0.014, 0.474 - k * 0.006, z + k * 0.004), Basis(Vector3.BACK, -0.10 + k * 0.26))
			for k in 3:
				_b(m, Vector3(0.016 - (k % 2) * 0.004, 0.002, 0.001), Colores.liso(Color("5a5f62") if medalla == &"placa_acero_id" else Color("b9bec2"), 0.5), Vector3(-0.006, 0.484 - k * 0.008, z - 0.002), Basis(Vector3.BACK, -0.10))


## Cadena que cae del cuello en V hasta `abajo`.
## Con `cuentas`, `grueso` es el radio de cada una si pasa de 3 mm.
static func _colgante(m: Molde, tela: Material, ancho: float, abajo: float, z: float, cuentas: bool, grueso: float) -> void:
	var antes := Vector3.INF
	var pasos := 41 if cuentas and grueso > 0.003 else 17
	for k in pasos:
		var t := k / ((pasos - 1) * 0.5) - 1.0
		var p := Vector3(t * ancho, lerpf(abajo, 0.612, absf(t) * absf(t) * 0.55 + absf(t) * 0.45), lerpf(z, -0.040, pow(absf(t), 1.8)))
		if cuentas:
			m.poner(Molde.bola(0.0075, 0.0075, 0.0075) if grueso < 0.003 else Molde.bola(grueso, grueso, grueso), tela, Transform3D(Basis(), p))
		elif antes != Vector3.INF:
			var tramo := Molde.barra(antes, p, grueso, grueso, 5)
			m.poner(tramo[0], tela, tramo[1])
		antes = p
