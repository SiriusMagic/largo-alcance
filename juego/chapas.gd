class_name Chapas
extends RefCounted
## Los modelos del 4x4 descubierto y de la moto de monte, hechos con las mismas piezas que la camioneta. Sin marcas ni letreros.
## Miran hacia -Z y el origen está en el suelo, entre las ruedas. Cada uno devuelve sus ruedas y lo que gira con el volante.

const PINTURA := {
	&"cuatro": [Color("8a7a58"), Color("5c6248"), Color("9a9486"), Color("6b5a44")],
	&"moto": [Color("7d2f26"), Color("2f4a5e"), Color("3c4a34"), Color("8a6a2c")]}

static var _ruedas := {}


static func hacer(clase: StringName, en: Node3D, tono: int) -> Dictionary:
	return _moto(en, tono) if clase == &"moto" else _cuatro(en, tono)


static func _barra(m: Molde, de: Vector3, a: Vector3, r: float, material: Material, punta := -1.0, lados := 8) -> void:
	var b := Molde.barra(de, a, r, r if punta < 0.0 else punta, lados)
	m.poner(b[0], material, b[1])


## Un aro de tramos, para el volante: centro, radio y hacia dónde mira.
static func _aro(m: Molde, c: Vector3, r: float, grueso: float, giro: Basis, material: Material) -> void:
	for k in 12:
		_barra(m, c + giro * (Vector3(cos(TAU * k / 12.0), sin(TAU * k / 12.0), 0) * r), c + giro * (Vector3(cos(TAU * (k + 1) / 12.0), sin(TAU * (k + 1) / 12.0), 0) * r), grueso, material, -1.0, 6)


static func _vidrio() -> StandardMaterial3D:
	if not _ruedas.has(&"vidrio"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.45, 0.55, 0.58, 0.22)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.08
		m.metallic_specular = 0.8
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ruedas[&"vidrio"] = m
	return _ruedas[&"vidrio"]


## Una rueda con su eje a lo largo de X. Con `rayos`, de moto.
static func _rueda(radio: float, ancho: float, rayos: bool) -> Node3D:
	var clave := [radio, rayos]
	if not _ruedas.has(clave):
		var goma := Colores.liso(Color("191a1a"), 0.9)
		var hierro := Colores.liso(Color("5a574f"), 0.55, 0.5)
		var r := Molde.new()
		var eje := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
		var w := ancho * 0.5
		if rayos:
			# La goma es un aro: se ve a través
			for k in 20:
				var a := TAU * k / 20.0
				r.poner(Molde.bloque(Vector3(ancho, 0.075, radio * TAU / 20.0 * 1.12), 4.0), goma, Transform3D(Basis(Vector3.RIGHT, a), Basis(Vector3.RIGHT, a) * Vector3(0, radio - 0.037, 0)))
				if k % 2 == 0:
					r.poner(Molde.bloque(Vector3(ancho * 1.06, 0.022, 0.030), 3.0), goma, Transform3D(Basis(Vector3.RIGHT, a), Basis(Vector3.RIGHT, a) * Vector3(0, radio - 0.006, 0)))
				r.poner(Molde.bloque(Vector3(ancho * 0.55, 0.016, radio * TAU / 20.0), 3.0), hierro, Transform3D(Basis(Vector3.RIGHT, a), Basis(Vector3.RIGHT, a) * Vector3(0, radio - 0.082, 0)))
			for k in 10:
				var a := TAU * k / 10.0
				_barra(r, Vector3((k % 2) * 0.05 - 0.025, 0, 0), Basis(Vector3.RIGHT, a) * Vector3(0, radio - 0.08, 0), 0.0035, hierro, -1.0, 4)
			r.poner(Molde.tubo([[-0.065, 0.040, 0.040], [-0.050, 0.055, 0.055], [0.050, 0.055, 0.055], [0.065, 0.040, 0.040]], 2.0, 12), hierro, eje)
		else:
			r.poner(Molde.tubo([[-w, radio * 0.74, radio * 0.74], [-w * 0.78, radio, radio], [w * 0.78, radio, radio], [w, radio * 0.74, radio * 0.74]], 2.0, 22), goma, eje)
			for k in 18:
				var a := TAU * k / 18.0
				for s: float in [-1.0, 1.0]:
					r.poner(Molde.bloque(Vector3(w * 0.8, 0.020, 0.055), 3.0), goma, Transform3D(Basis(Vector3.RIGHT, a + s * 0.08), Basis(Vector3.RIGHT, a + s * 0.08) * Vector3(s * w * 0.42, radio, 0)))
			r.poner(Molde.tubo([[-w * 1.02, radio * 0.52, radio * 0.52], [w * 1.02, radio * 0.52, radio * 0.52]], 2.0, 16), hierro, eje)
			for s: float in [-1.0, 1.0]:
				r.poner(Molde.tubo([[0.0, 0.060, 0.060], [0.05, 0.050, 0.050]], 2.0, 12), goma, Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(s * w, 0, 0)))
				for k in 5:
					r.poner(Molde.bola(0.022, 0.022, 0.022), goma, Transform3D(Basis(), Vector3(s * w * 1.04, 0, 0) + Basis(Vector3.RIGHT, TAU * k / 5.0) * Vector3(0, radio * 0.34, 0)))
		var molde := Node3D.new()
		r.en(molde)
		var mallas: Array = []
		for p: MeshInstance3D in molde.get_children():
			mallas.append([p.mesh, p.material_override])
		molde.free()
		_ruedas[clave] = mallas
	var rueda := Node3D.new()
	for par: Array in _ruedas[clave]:
		var p := MeshInstance3D.new()
		p.mesh = par[0]
		p.material_override = par[1]
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rueda.add_child(p)
	return rueda


# --- El 4x4 ---------------------------------------------------------------------------------------------

## Descubierto, de caja corta: capó plano, parabrisas con marco, dos asientos, banca atrás, barra antivuelco y rueda de repuesto.
static func _cuatro(en: Node3D, tono: int) -> Dictionary:
	var m := Molde.new()
	var chapa := Colores.liso(PINTURA[&"cuatro"][tono % 4], 0.68, 0.12)
	var honda := Colores.liso((PINTURA[&"cuatro"][tono % 4] as Color).darkened(0.35), 0.8, 0.1)
	var oscuro := Colores.liso(Color("1b1c1b"), 0.85)
	var hierro := Colores.liso(Color("3c3a36"), 0.65, 0.4)
	var cuero := Colores.tela(Color("4a3a2a"), 5.0)
	var pon := func(medida: Vector3, donde: Vector3, material: Material, giro := 0.0, exponente := 6.0) -> void:
		m.poner(Molde.bloque(medida, exponente), material, Transform3D(Basis(Vector3.RIGHT, giro), donde))
	# Chasis, piso y estribos
	pon.call(Vector3(0.98, 0.14, 3.50), Vector3(0, 0.50, 0), oscuro)
	pon.call(Vector3(1.40, 0.06, 2.20), Vector3(0, 0.62, 0.62), honda)
	# Capó, radiador de láminas acostadas y guardabarros planos
	pon.call(Vector3(1.16, 0.42, 1.18), Vector3(0, 0.88, -1.12), chapa)
	pon.call(Vector3(1.08, 0.06, 1.10), Vector3(0, 1.10, -1.10), chapa, 0.03)
	pon.call(Vector3(1.00, 0.34, 0.05), Vector3(0, 0.88, -1.72), honda)
	for k in 4:
		pon.call(Vector3(0.56, 0.028, 0.05), Vector3(0, 0.775 + k * 0.068, -1.745), oscuro, 0.0, 4.0)
	for lado: float in [-1.0, 1.0]:
		pon.call(Vector3(0.34, 0.06, 0.98), Vector3(lado * 0.72, 0.94, -1.20), chapa)
		pon.call(Vector3(0.34, 0.26, 0.06), Vector3(lado * 0.72, 0.82, -0.70), chapa)
		pon.call(Vector3(0.05, 0.05, 0.16), Vector3(lado * 0.50, 1.15, -1.30), hierro)
		# Costado de la caja, con el corte de la puerta baja
		pon.call(Vector3(0.06, 0.42, 0.34), Vector3(lado * 0.72, 0.84, -0.50), chapa)
		pon.call(Vector3(0.06, 0.20, 0.95), Vector3(lado * 0.72, 0.72, 0.12), chapa)
		pon.call(Vector3(0.06, 0.46, 1.16), Vector3(lado * 0.72, 0.86, 1.10), chapa)
		pon.call(Vector3(0.24, 0.06, 1.10), Vector3(lado * 0.82, 1.04, 1.20), chapa)
		pon.call(Vector3(0.16, 0.05, 1.10), Vector3(lado * 0.80, 0.46, 0.10), hierro)
		# Marco del parabrisas, barra antivuelco y sus puntales
		_barra(m, Vector3(lado * 0.62, 1.04, -0.60), Vector3(lado * 0.60, 1.58, -0.46), 0.022, chapa)
		_barra(m, Vector3(lado * 0.66, 0.95, 0.60), Vector3(lado * 0.60, 1.74, 0.62), 0.028, oscuro)
		_barra(m, Vector3(lado * 0.60, 1.72, 0.62), Vector3(lado * 0.66, 1.02, 1.52), 0.024, oscuro)
		_barra(m, Vector3(lado * 0.66, 1.16, -0.52), Vector3(lado * 0.84, 1.26, -0.50), 0.010, oscuro)
		pon.call(Vector3(0.13, 0.15, 0.03), Vector3(lado * 0.90, 1.29, -0.50), oscuro, 0.0, 4.0)
		# Faro redondo con su aro
		m.poner(Molde.tubo([[0.0, 0.115, 0.115], [0.07, 0.115, 0.115], [0.08, 0.095, 0.095]], 2.0, 18), hierro, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(lado * 0.395, 0.91, -1.71)))
		# Asientos de adelante
		pon.call(Vector3(0.46, 0.15, 0.48), Vector3(lado * 0.34, 0.79, 0.16), cuero)
		pon.call(Vector3(0.44, 0.50, 0.10), Vector3(lado * 0.34, 1.06, 0.43), cuero, 0.14)
		pon.call(Vector3(0.10, 0.12, 0.05), Vector3(lado * 0.64, 0.84, 1.71), oscuro, 0.0, 4.0)
	_barra(m, Vector3(-0.60, 1.58, -0.46), Vector3(0.60, 1.58, -0.46), 0.022, chapa)
	_barra(m, Vector3(-0.62, 1.07, -0.59), Vector3(0.62, 1.07, -0.59), 0.022, chapa)
	_barra(m, Vector3(-0.60, 1.74, 0.62), Vector3(0.60, 1.74, 0.62), 0.028, oscuro)
	# Tablero y volante, a la izquierda
	pon.call(Vector3(1.34, 0.20, 0.16), Vector3(0, 1.00, -0.50), honda)
	_barra(m, Vector3(-0.34, 1.00, -0.46), Vector3(-0.34, 1.13, -0.24), 0.018, oscuro)
	_aro(m, Vector3(-0.34, 1.135, -0.235), 0.175, 0.013, Basis(Vector3.RIGHT, -0.95), oscuro)
	for k in 3:
		_barra(m, Vector3(-0.34, 1.135, -0.235), Vector3(-0.34, 1.135, -0.235) + Basis(Vector3.RIGHT, -0.95) * (Vector3(cos(TAU * k / 3.0 + 0.5), sin(TAU * k / 3.0 + 0.5), 0) * 0.17), 0.010, oscuro, -1.0, 5)
	_barra(m, Vector3(0.0, 0.64, 0.02), Vector3(0.02, 0.98, -0.04), 0.011, oscuro)
	m.poner(Molde.bola(0.026, 0.026, 0.026), oscuro, Transform3D(Basis(), Vector3(0.02, 0.99, -0.04)))
	# Banca de atrás, compuerta, repuesto y bidón
	pon.call(Vector3(1.24, 0.15, 0.44), Vector3(0, 0.85, 1.06), cuero)
	pon.call(Vector3(1.24, 0.42, 0.09), Vector3(0, 1.10, 1.34), cuero, 0.12)
	pon.call(Vector3(1.48, 0.44, 0.06), Vector3(0, 0.86, 1.66), chapa)
	pon.call(Vector3(1.52, 0.14, 0.14), Vector3(0, 0.56, -1.86), hierro)
	pon.call(Vector3(1.48, 0.13, 0.12), Vector3(0, 0.56, 1.76), hierro)
	pon.call(Vector3(0.30, 0.42, 0.16), Vector3(-0.44, 0.92, 1.78), Colores.liso(Color("4c5238"), 0.7))
	m.en(en)
	var vidrio := MeshInstance3D.new()
	var hoja := QuadMesh.new()
	hoja.size = Vector2(1.18, 0.50)
	vidrio.mesh = hoja
	vidrio.material_override = _vidrio()
	vidrio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vidrio.transform = Transform3D(Basis(Vector3.RIGHT, 0.26), Vector3(0, 1.325, -0.525))
	en.add_child(vidrio)
	var repuesto := _rueda(0.39, 0.22, false)
	repuesto.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.26, 0.98, 1.82))
	en.add_child(repuesto)
	var ruedas: Array[Node3D] = []
	var giran: Array[Node3D] = []
	for x: float in [-0.74, 0.74]:
		for z: float in [-1.20, 1.20]:
			var eje := Node3D.new()
			eje.position = Vector3(x, 0.39, z)
			en.add_child(eje)
			var r := _rueda(0.39, 0.22, false)
			eje.add_child(r)
			ruedas.append(r)
			if z < 0.0:
				giran.append(eje)
	return {"ruedas": ruedas, "giran": giran, "faros": [Vector3(-0.395, 0.91, -1.80), Vector3(0.395, 0.91, -1.80)], "stop": [Vector3(-0.64, 0.84, 1.74), Vector3(0.64, 0.84, 1.74)], "faro": 0.10}


# --- La moto --------------------------------------------------------------------------------------------

## De monte, un cilindro: tanque angosto, asiento largo con una manta, parrilla con un bulto y el escape alto a la derecha.
static func _moto(en: Node3D, tono: int) -> Dictionary:
	var m := Molde.new()
	var chapa := Colores.liso(PINTURA[&"moto"][tono % 4], 0.45, 0.2)
	var oscuro := Colores.liso(Color("1a1b1b"), 0.8)
	var hierro := Colores.liso(Color("55534d"), 0.5, 0.55)
	var gris := Colores.liso(Color("7d7c77"), 0.45, 0.6)
	var cuero := Colores.tela(Color("201e1c"), 6.0)
	var manta := Colores.tela([Color("7a4a34"), Color("5c5f4a"), Color("7d7059"), Color("4a4f63")][tono % 4], 5.0)
	var acostado := Basis(Vector3.RIGHT, -PI * 0.5)
	# Cuadro: del cuello al motor, por debajo, y el que lleva el asiento
	var cuello := Vector3(0, 0.90, -0.44)
	for lado: float in [-1.0, 1.0]:
		_barra(m, cuello, Vector3(lado * 0.085, 0.30, -0.22), 0.017, oscuro)
		_barra(m, Vector3(lado * 0.085, 0.30, -0.22), Vector3(lado * 0.10, 0.32, 0.20), 0.017, oscuro)
		_barra(m, Vector3(lado * 0.10, 0.32, 0.20), Vector3(lado * 0.09, 0.76, 0.22), 0.017, oscuro)
		_barra(m, Vector3(lado * 0.09, 0.76, 0.22), Vector3(lado * 0.09, 0.84, 0.86), 0.015, oscuro)
		_barra(m, Vector3(lado * 0.10, 0.34, 0.20), Vector3(lado * 0.095, 0.31, 0.68), 0.020, hierro)              # el brazo de la rueda de atrás
		_barra(m, Vector3(lado * 0.115, 0.38, 0.60), Vector3(lado * 0.115, 0.76, 0.46), 0.022, gris)                # los amortiguadores
		_barra(m, Vector3(lado * 0.10, 0.345, 0.07), Vector3(lado * 0.27, 0.345, 0.07), 0.014, oscuro)              # estriberas
		_barra(m, Vector3(lado * 0.11, 0.42, 0.44), Vector3(lado * 0.25, 0.42, 0.44), 0.012, oscuro)
		m.poner(Molde.bloque(Vector3(0.035, 0.17, 0.26), 4.0), chapa, Transform3D(Basis(), Vector3(lado * 0.115, 0.66, 0.26)))
	_barra(m, cuello, Vector3(0, 0.80, 0.22), 0.020, oscuro)
	# Motor: cárter, tapas, cilindro con aletas y culata
	m.poner(Molde.bloque(Vector3(0.20, 0.23, 0.36), 4.0), gris, Transform3D(Basis(), Vector3(0, 0.40, 0.0)))
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.tubo([[0.0, 0.095, 0.095], [0.035, 0.085, 0.085]], 2.0, 16), hierro, Transform3D(Basis(Vector3.BACK, -lado * PI * 0.5), Vector3(lado * 0.10, 0.39, 0.02 if lado > 0.0 else -0.04)))
	var inclina := Basis(Vector3.RIGHT, -0.22)
	for k in 7:
		m.poner(Molde.bloque(Vector3(0.155, 0.011, 0.165), 4.0), gris, Transform3D(inclina, Vector3(0, 0.52, -0.08) + inclina * Vector3(0, k * 0.022, 0)))
	m.poner(Molde.bloque(Vector3(0.11, 0.17, 0.11), 3.0), hierro, Transform3D(inclina, Vector3(0, 0.58, -0.10)))
	m.poner(Molde.bloque(Vector3(0.14, 0.055, 0.15), 4.0), hierro, Transform3D(inclina, Vector3(0, 0.695, -0.12)))
	# Escape por la derecha
	var va: Array[Vector3] = [Vector3(0.03, 0.64, -0.20), Vector3(0.09, 0.56, -0.30), Vector3(0.14, 0.44, -0.24), Vector3(0.155, 0.46, 0.12), Vector3(0.165, 0.56, 0.34)]
	for k in va.size() - 1:
		_barra(m, va[k], va[k + 1], 0.019, hierro)
	_barra(m, va[-1], Vector3(0.175, 0.66, 0.84), 0.040, oscuro, 0.046, 12)
	# Tanque, asiento con la manta y guardabarros
	m.poner(Molde.tubo([[-0.26, 0.055, 0.060], [-0.20, 0.115, 0.095, 0, 0.01], [0.02, 0.130, 0.105, 0, 0.005], [0.20, 0.085, 0.070], [0.25, 0.050, 0.045]], 2.6, 18), chapa, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.RIGHT, -0.06), Vector3(0, 0.86, -0.17)))
	m.poner(Molde.tubo([[0.0, 0.030, 0.030], [0.020, 0.028, 0.028]], 2.0, 12), gris, Transform3D(Basis(), Vector3(0, 0.955, -0.22)))
	m.poner(Molde.bloque(Vector3(0.23, 0.085, 0.72), 3.6), cuero, Transform3D(Basis(Vector3.RIGHT, -0.03), Vector3(0, 0.835, 0.40)))
	m.poner(Molde.bloque(Vector3(0.265, 0.030, 0.40), 4.0), manta, Transform3D(Basis(Vector3.RIGHT, -0.03), Vector3(0, 0.868, 0.50)))
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bloque(Vector3(0.014, 0.12, 0.38), 4.0), manta, Transform3D(Basis(Vector3.BACK, lado * 0.10), Vector3(lado * 0.133, 0.815, 0.50)))
	for k in 6:
		var a := lerpf(-0.35, 1.45, k / 5.0)
		var c := Vector3(0, 0.31, 0.68) + Vector3(0, cos(a), sin(a)) * 0.375
		m.poner(Molde.bloque(Vector3(0.14, 0.012, 0.15), 4.0), chapa, Transform3D(Basis(Vector3.RIGHT, a), c))
	# Parrilla y un bulto amarrado
	for lado: float in [-1.0, 1.0]:
		_barra(m, Vector3(lado * 0.10, 0.84, 0.74), Vector3(lado * 0.11, 0.87, 1.04), 0.009, oscuro, -1.0, 6)
	for z: float in [0.80, 0.92, 1.04]:
		_barra(m, Vector3(-0.11, 0.868, z), Vector3(0.11, 0.868, z), 0.008, oscuro, -1.0, 6)
	m.poner(Molde.tubo([[-0.20, 0.060, 0.060], [-0.18, 0.078, 0.078], [0.18, 0.078, 0.078], [0.20, 0.060, 0.060]], 2.0, 14), manta, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.95, 0.94)))
	for x: float in [-0.10, 0.10]:
		m.poner(Molde.tubo([[-0.010, 0.082, 0.082], [0.010, 0.082, 0.082]], 2.0, 14), oscuro, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 0.95, 0.94)))
	m.poner(Molde.bloque(Vector3(0.10, 0.05, 0.03), 4.0), oscuro, Transform3D(Basis(), Vector3(0, 0.76, 1.03)))
	m.en(en)
	# Lo que gira: horquilla, manubrio, faro y la rueda de adelante. El eje va echado hacia atrás
	var gira := Node3D.new()
	gira.transform = Transform3D(Basis(Vector3.RIGHT, 0.42), cuello)
	en.add_child(gira)
	var manubrio := Node3D.new()
	gira.add_child(manubrio)
	var h := Molde.new()
	var desde := Transform3D(Basis(Vector3.RIGHT, 0.42), cuello).affine_inverse()
	var rueda_en := desde * Vector3(0, 0.32, -0.70)
	for lado: float in [-1.0, 1.0]:
		_barra(h, desde * Vector3(lado * 0.085, 1.00, -0.43), Vector3(lado * 0.085, rueda_en.y, rueda_en.z), 0.022, gris, 0.026)
		_barra(h, desde * Vector3(lado * 0.085, 1.00, -0.43), desde * Vector3(lado * 0.20, 1.08, -0.37), 0.012, oscuro)
		_barra(h, desde * Vector3(lado * 0.20, 1.08, -0.37), desde * Vector3(lado * 0.40, 1.06, -0.30), 0.012, oscuro)
		_barra(h, desde * Vector3(lado * 0.29, 1.07, -0.34), desde * Vector3(lado * 0.40, 1.06, -0.30), 0.018, cuero)
		_barra(h, desde * Vector3(lado * 0.27, 1.075, -0.37), desde * Vector3(lado * 0.37, 1.055, -0.36), 0.006, gris, -1.0, 5)
		_barra(h, desde * Vector3(lado * 0.24, 1.08, -0.36), desde * Vector3(lado * 0.30, 1.22, -0.38), 0.005, oscuro, -1.0, 5)
		h.poner(Molde.tubo([[0.0, 0.050, 0.036], [0.012, 0.050, 0.036]], 2.0, 12), oscuro, desde * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(lado * 0.31, 1.24, -0.38)))
	_barra(h, desde * Vector3(-0.20, 1.08, -0.37), desde * Vector3(0.20, 1.08, -0.37), 0.010, oscuro)
	for y: float in [1.0, 0.86]:
		h.poner(Molde.bloque(Vector3(0.21, 0.030, 0.075), 4.0), gris, desde * Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, y, -0.43 - (1.0 - y) * 0.45)))
	h.poner(Molde.tubo([[0.0, 0.055, 0.055], [0.05, 0.090, 0.090], [0.10, 0.092, 0.092]], 2.0, 16), oscuro, desde * Transform3D(acostado, Vector3(0, 0.95, -0.50)))
	for k in 5:
		var a := lerpf(-1.05, 0.55, k / 4.0)
		var c := Vector3(0, 0.32, -0.70) + Vector3(0, cos(a), sin(a)) * 0.40
		h.poner(Molde.bloque(Vector3(0.12, 0.012, 0.17), 4.0), chapa, desde * Transform3D(Basis(Vector3.RIGHT, a), c))
	h.en(manubrio)
	var delante := Node3D.new()
	delante.transform = Transform3D(Basis(Vector3.RIGHT, -0.42), rueda_en)
	manubrio.add_child(delante)
	var r1 := _rueda(0.32, 0.085, true)
	delante.add_child(r1)
	var r2 := _rueda(0.31, 0.105, true)
	r2.position = Vector3(0, 0.31, 0.68)
	en.add_child(r2)
	return {"ruedas": [r1, r2] as Array[Node3D], "giran": [manubrio] as Array[Node3D], "faros": [Vector3(0, 0.95, -0.61)], "stop": [Vector3(0, 0.76, 1.05)], "faro": 0.085}


# --- De lejos -------------------------------------------------------------------------------------------

## La silueta en una sola malla, para los que se ven chicos.
static func lejana(clase: StringName, tono: int) -> ArrayMesh:
	var clave := [&"lejana", clase, tono % 4]
	if _ruedas.has(clave):
		return _ruedas[clave]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pintura: Color = PINTURA[clase][tono % 4]
	var negro := Color("1b1c1b")
	var piezas: Array = [[Vector3(1.42, 0.50, 3.4), Vector3(0, 0.74, -0.05), pintura], [Vector3(1.16, 0.24, 1.2), Vector3(0, 1.00, -1.12), pintura], [Vector3(1.0, 0.40, 0.10), Vector3(0, 1.05, 0.45), Color("4a3a2a")],
		[Vector3(1.2, 0.40, 0.10), Vector3(0, 1.10, 1.34), Color("4a3a2a")], [Vector3(1.26, 0.06, 0.06), Vector3(0, 1.58, -0.46), negro], [Vector3(1.26, 0.07, 0.07), Vector3(0, 1.74, 0.62), negro],
		[Vector3(0.06, 0.7, 0.06), Vector3(-0.62, 1.36, 0.62), negro], [Vector3(0.06, 0.7, 0.06), Vector3(0.62, 1.36, 0.62), negro], [Vector3(0.05, 0.5, 0.05), Vector3(-0.61, 1.33, -0.52), negro], [Vector3(0.05, 0.5, 0.05), Vector3(0.61, 1.33, -0.52), negro],
		[Vector3(0.7, 0.7, 0.2), Vector3(0.26, 0.98, 1.82), negro]]
	var ruedas: Array = [[0.39, 0.24, Vector3(-0.74, 0.39, -1.2)], [0.39, 0.24, Vector3(0.74, 0.39, -1.2)], [0.39, 0.24, Vector3(-0.74, 0.39, 1.2)], [0.39, 0.24, Vector3(0.74, 0.39, 1.2)]]
	if clase == &"moto":
		piezas = [[Vector3(0.22, 0.18, 0.46), Vector3(0, 0.86, -0.17), pintura], [Vector3(0.22, 0.12, 0.74), Vector3(0, 0.84, 0.42), Color("3a3129")], [Vector3(0.22, 0.42, 0.34), Vector3(0, 0.48, 0.0), Color("6a6963")],
			[Vector3(0.78, 0.04, 0.05), Vector3(0, 1.07, -0.35), negro], [Vector3(0.20, 0.72, 0.06), Vector3(0, 0.68, -0.58), Color("6a6963")], [Vector3(0.38, 0.15, 0.15), Vector3(0, 0.95, 0.94), Color("5c5f4a")], [Vector3(0.07, 0.08, 0.6), Vector3(0.17, 0.60, 0.56), negro]]
		ruedas = [[0.32, 0.09, Vector3(0, 0.32, -0.70)], [0.31, 0.11, Vector3(0, 0.31, 0.68)]]
	for p: Array in piezas:
		var caja := BoxMesh.new()
		caja.size = p[0]
		_soldar(st, caja, Transform3D(Basis(), p[1]), p[2])
	for r: Array in ruedas:
		_soldar(st, Molde.tubo([[-(r[1] as float) * 0.5, r[0], r[0]], [(r[1] as float) * 0.5, r[0], r[0]]], 2.0, 10), Transform3D(Basis(Vector3.BACK, PI * 0.5), r[2]), negro)
	var malla := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	malla.surface_set_material(0, mat)
	_ruedas[clave] = malla
	return malla


static func _soldar(st: SurfaceTool, malla: Mesh, lugar: Transform3D, color: Color) -> void:
	st.set_color(color)                     # el color del vértice ya se lee como el de un material: sin pasarlo a lineal
	var caras := malla.get_faces()
	for i in range(0, caras.size(), 3):
		var a := lugar * caras[i]
		var b := lugar * caras[i + 1]
		var c := lugar * caras[i + 2]
		var n := (c - a).cross(b - a).normalized()
		for v: Vector3 in [a, b, c]:
			st.set_normal(n)
			st.add_vertex(v)
