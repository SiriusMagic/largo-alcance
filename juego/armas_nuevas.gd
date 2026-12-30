class_name ArmasNuevas
extends RefCounted
## Los modelos de las armas de la 0.17.0. Son inventadas: ninguna copia a una de verdad.
## Como todas: a lo largo de Y, con la boca hacia abajo y la mira hacia +Z.

## Cuánto más atrás va el cargador que en un fusil común, para poner los largos en su sitio.
const CORRE := {&"fusil_bullpup": Vector3(0, 0.205, 0.02), &"carabina_corta": Vector3(0, -0.005, 0.01), &"subfusil_compacto": Vector3(0, 0.045, 0.03), &"pistola_chica": Vector3(0, -0.006, 0.016)}


static func tiene(id: StringName) -> bool:
	return id in [&"fusil_bullpup", &"carabina_corta", &"carabina_palanca", &"subfusil_45", &"subfusil_compacto", &"ametralladora", &"ametralladora_762", &"escopeta_doble", &"pistola_chica", &"revolver"]


static func _b(m: Molde, medida: Vector3, tela: Material, en: Vector3, giro := 0.0) -> void:
	m.poner(Molde.bloque(medida, 5.0), tela, Transform3D(Basis(Vector3.RIGHT, giro), en))


static func _guardamonte(m: Molde, tela: Material, y: float, z: float) -> void:
	for t: Array in [[Vector3(0, y - 0.075, z + 0.018), Vector3(0, y - 0.066, z - 0.012)], [Vector3(0, y - 0.066, z - 0.012), Vector3(0, y - 0.012, z - 0.014)]]:
		var aro := Molde.barra(t[0], t[1], 0.0032, 0.0032, 6)
		m.poner(aro[0], tela, aro[1])
	_b(m, Vector3(0.005, 0.006, 0.020), tela, Vector3(0, y - 0.042, z + 0.010), 0.3)


static func modelo(id: StringName, de_cerca: bool) -> Node3D:
	var nodo := Node3D.new()
	var m := Molde.new()
	var negro := Colores.metal()
	var p := Colores.polimero()
	var madera := Colores.liso(Color("6a4125"), 0.6)
	match id:
		&"fusil_bullpup":
			# El cargador va detrás del gatillo: corto por fuera y con el cañón entero adentro
			var c := Colores.liso(Color("55593f"), 0.75)
			m.poner(Molde.tubo([[-0.16, 0.021, 0.028, 0, -0.004], [0.02, 0.024, 0.036, 0, -0.006], [0.20, 0.025, 0.044, 0, -0.010], [0.36, 0.025, 0.056, 0, -0.018], [0.47, 0.024, 0.062, 0, -0.022]], 4.5), c)
			_b(m, Vector3(0.044, 0.020, 0.116), Colores.tela(Color("26282a")), Vector3(0, 0.478, -0.022))
			m.poner(Molde.tubo([[-0.355, 0.0105, 0.0105], [-0.15, 0.0125, 0.0125]]), negro)
			for k in 3:
				m.poner(Molde.tubo([[-0.400 + k * 0.016, 0.0145, 0.0145], [-0.391 + k * 0.016, 0.0145, 0.0145]]), negro)
			_b(m, Vector3(0.030, 0.042, 0.092), c, Vector3(0, 0.105, -0.078), 0.28)
			_guardamonte(m, c, 0.080, -0.055)
			_b(m, Vector3(0.024, 0.030, 0.065), c, Vector3(0, -0.085, -0.052), 0.10)
			for k in 4:
				_b(m, Vector3(0.026, 0.062, 0.046), negro, Vector3(0, 0.318 - 0.004 * k * k, -0.086 - 0.038 * k), 0.12 + 0.12 * k)
			# Riel alto con el visor de punto rojo
			_b(m, Vector3(0.020, 0.250, 0.014), negro, Vector3(0, 0.070, 0.036))
			for k in 9:
				_b(m, Vector3(0.024, 0.010, 0.008), negro, Vector3(0, -0.040 + k * 0.027, 0.045))
			_visor(m, negro, 0.076, 0.055, 0.115, de_cerca)
		&"carabina_corta":
			var c := Colores.liso(Color("8c7a56"), 0.75)
			m.poner(Molde.tubo([[0.05, 0.020, 0.034], [0.32, 0.021, 0.036]], 4.5), negro)
			m.poner(Molde.tubo([[-0.13, 0.024, 0.026], [0.05, 0.025, 0.028]], 2.6), c)
			for k in 5:
				for lado: float in [-1.0, 1.0]:
					_b(m, Vector3(0.004, 0.018, 0.012), negro, Vector3(lado * 0.0235, -0.110 + k * 0.034, 0))
			m.poner(Molde.tubo([[-0.300, 0.0095, 0.0095], [-0.12, 0.011, 0.011]]), negro)
			m.poner(Molde.tubo([[-0.345, 0.015, 0.015], [-0.338, 0.0175, 0.0175], [-0.300, 0.0165, 0.0165]]), negro)
			m.poner(Molde.tubo([[0.32, 0.013, 0.013, 0, 0.008], [0.47, 0.013, 0.013, 0, 0.008]]), negro)
			m.poner(Molde.tubo([[0.38, 0.018, 0.034, 0, -0.004], [0.52, 0.018, 0.050, 0, -0.016]], 4.5), c)
			_b(m, Vector3(0.032, 0.014, 0.106), negro, Vector3(0, 0.525, -0.016))
			_b(m, Vector3(0.022, 0.035, 0.085), c, Vector3(0, -0.045, -0.060), 0.12)
			for k in 3:
				_b(m, Vector3(0.026, 0.064, 0.050), negro, Vector3(0, 0.125 - 0.004 * k * k, -0.055 - 0.042 * k), 0.10 + 0.10 * k)
			_b(m, Vector3(0.030, 0.043, 0.088), c, Vector3(0, 0.295, -0.070), 0.35)
			_guardamonte(m, negro, 0.262, -0.040)
			_b(m, Vector3(0.020, 0.340, 0.010), negro, Vector3(0, 0.060, 0.034))
			_visor(m, negro, 0.070, 0.115, 0.165, de_cerca)
		&"carabina_palanca":
			# De palanca: tubo de cartuchos bajo el cañón y todo lo demás de madera
			m.poner(Molde.tubo([[0.05, 0.016, 0.034], [0.24, 0.016, 0.036]], 5.0), Colores.liso(Color("8a6f3c"), 0.35, 0.6))
			m.poner(Molde.tubo([[-0.52, 0.0095, 0.0095, 0, 0.018], [0.06, 0.012, 0.012, 0, 0.018]]), negro)
			m.poner(Molde.tubo([[-0.48, 0.0095, 0.0095, 0, -0.006], [0.06, 0.0095, 0.0095, 0, -0.006]]), negro)
			m.poner(Molde.tubo([[-0.22, 0.017, 0.021, 0, -0.002], [0.05, 0.019, 0.026, 0, -0.002]], 2.8), madera)
			for y: float in [-0.225, -0.46]:
				m.poner(Molde.tubo([[y, 0.015, 0.027, 0, 0.006], [y + 0.012, 0.015, 0.027, 0, 0.006]], 2.6), negro)
			m.poner(Molde.tubo([[0.24, 0.015, 0.026, 0, -0.008], [0.32, 0.016, 0.026, 0, -0.026], [0.56, 0.020, 0.056, 0, -0.046]], 3.2), madera)
			_b(m, Vector3(0.036, 0.012, 0.112), negro, Vector3(0, 0.565, -0.046))
			# La palanca, con su aro para la mano
			var aro := [Vector3(0, 0.10, -0.036), Vector3(0, 0.150, -0.062), Vector3(0, 0.195, -0.052), Vector3(0, 0.235, -0.074), Vector3(0, 0.300, -0.086), Vector3(0, 0.315, -0.062), Vector3(0, 0.250, -0.044)]
			for k in aro.size() - 1:
				var tramo := Molde.barra(aro[k], aro[k + 1], 0.0050, 0.0050, 7)
				m.poner(tramo[0], negro, tramo[1])
				m.poner(Molde.bola(0.0052, 0.0052, 0.0052), negro, Transform3D(Basis(), aro[k + 1]))
			_b(m, Vector3(0.008, 0.012, 0.026), negro, Vector3(0, 0.250, 0.026), -0.8)
			_miras(m, negro, 0.052, 0.02, -0.49, de_cerca, 0.022)
		&"subfusil_45":
			var c := Colores.liso(Color("34383b"), 0.7)
			m.poner(Molde.tubo([[-0.12, 0.022, 0.026, 0, 0.004], [0.26, 0.023, 0.030, 0, 0.002]], 5.0), negro)
			m.poner(Molde.tubo([[-0.21, 0.017, 0.017, 0, 0.004], [-0.11, 0.018, 0.018, 0, 0.004]]), negro)
			m.poner(Molde.tubo([[-0.26, 0.012, 0.012, 0, 0.004], [-0.21, 0.012, 0.012, 0, 0.004]]), negro)
			for k in 4:
				m.poner(Molde.tubo([[-0.198 + k * 0.021, 0.0195, 0.0195, 0, 0.004], [-0.190 + k * 0.021, 0.0195, 0.0195, 0, 0.004]]), c)
			m.poner(Molde.tubo([[0.00, 0.020, 0.018, 0, -0.030], [0.24, 0.020, 0.020, 0, -0.030]], 4.0), c)
			_b(m, Vector3(0.028, 0.044, 0.190), negro, Vector3(0, 0.040, -0.125), 0.03)
			_b(m, Vector3(0.031, 0.043, 0.092), c, Vector3(0, 0.205, -0.080), 0.30)
			_guardamonte(m, negro, 0.172, -0.048)
			for x: float in [-0.017, 0.017]:
				var varilla := Molde.barra(Vector3(x, 0.25, 0.004), Vector3(x, 0.47, -0.012), 0.0045, 0.0045, 6)
				m.poner(varilla[0], negro, varilla[1])
			_b(m, Vector3(0.044, 0.014, 0.095), Colores.tela(Color("26282a")), Vector3(0, 0.475, -0.030))
			_b(m, Vector3(0.010, 0.030, 0.012), negro, Vector3(0.026, 0.02, 0.010))
			_miras(m, negro, 0.056, 0.20, -0.10, de_cerca, 0.030)
		&"subfusil_compacto":
			# Del tamaño de una pistola grande: el cargador entra por la empuñadura
			m.poner(Molde.tubo([[-0.10, 0.018, 0.024], [0.17, 0.019, 0.026]], 5.0), negro)
			m.poner(Molde.tubo([[-0.17, 0.010, 0.010], [-0.09, 0.0105, 0.0105]]), negro)
			_b(m, Vector3(0.029, 0.044, 0.110), p, Vector3(0, 0.080, -0.075), 0.10)
			_b(m, Vector3(0.022, 0.034, 0.090), negro, Vector3(0, 0.092, -0.160), 0.10)
			_guardamonte(m, p, 0.050, -0.026)
			_b(m, Vector3(0.022, 0.026, 0.060), p, Vector3(0, -0.070, -0.050), -0.05)
			for x: float in [-0.013, 0.013]:
				var varilla := Molde.barra(Vector3(x, 0.165, 0.008), Vector3(x, 0.330, 0.002), 0.0038, 0.0038, 6)
				m.poner(varilla[0], negro, varilla[1])
			_b(m, Vector3(0.034, 0.012, 0.072), negro, Vector3(0, 0.334, -0.016))
			_miras(m, negro, 0.044, 0.14, -0.08, de_cerca, 0.024)
		&"ametralladora", &"ametralladora_762":
			var grande := id == &"ametralladora_762"
			var c := Colores.liso(Color("4c5038") if grande else Color("3a3c34"), 0.75)
			var boca := -0.575 if grande else -0.515
			var g := 1.18 if grande else 1.0
			m.poner(Molde.tubo([[0.00, 0.024 * g, 0.038 * g], [0.36, 0.025 * g, 0.040 * g]], 5.5), negro)
			_b(m, Vector3(0.052 * g, 0.250, 0.018), c, Vector3(0, 0.150, 0.046 * g))
			m.poner(Molde.tubo([[boca, 0.0115 * g, 0.0115 * g, 0, 0.006], [0.0, 0.0145 * g, 0.0145 * g, 0, 0.006]]), negro)
			m.poner(Molde.tubo([[boca - 0.045, 0.016 * g, 0.016 * g, 0, 0.006], [boca - 0.036, 0.019 * g, 0.019 * g, 0, 0.006], [boca, 0.014 * g, 0.014 * g, 0, 0.006]]), negro)
			m.poner(Molde.tubo([[-0.40, 0.0075, 0.0075, 0, -0.024], [0.0, 0.0085, 0.0085, 0, -0.024]]), negro)
			for k in 7:
				_b(m, Vector3(0.040 * g, 0.012, 0.018), negro, Vector3(0, -0.235 + k * 0.030, 0.026))
			m.poner(Molde.tubo([[-0.20, 0.023 * g, 0.022, 0, -0.018], [0.0, 0.025 * g, 0.026, 0, -0.018]], 3.6), c)
			# Asa para llevarla y cambiar el cañón
			for t: Array in [[Vector3(0.012, -0.030, 0.040), Vector3(0.030, -0.030, 0.092)], [Vector3(0.030, -0.030, 0.092), Vector3(0.030, 0.070, 0.092)]]:
				var asa := Molde.barra(t[0], t[1], 0.0060, 0.0060, 7)
				m.poner(asa[0], negro, asa[1])
			# La caja de la cinta y las balas que suben por el costado
			_b(m, Vector3(0.086, 0.130 * g, 0.115 * g), Colores.tela(Color("56573c"), 1.2) if not grande else Colores.liso(Color("3f4630"), 0.6), Vector3(-0.010, 0.130, -0.105 * g))
			_b(m, Vector3(0.090, 0.018, 0.012), negro, Vector3(-0.010, 0.130, -0.048 * g))
			for k in 6:
				var bala := Molde.barra(Vector3(-0.030 - 0.004 * k, 0.155, 0.022 - k * 0.013), Vector3(-0.030 - 0.004 * k, 0.098, 0.022 - k * 0.013), 0.0058, 0.0050, 8)
				m.poner(bala[0], Colores.laton(), bala[1])
			_b(m, Vector3(0.032, 0.046, 0.092), c, Vector3(0, 0.335, -0.076), 0.35)
			_guardamonte(m, negro, 0.300, -0.044)
			m.poner(Molde.tubo([[0.36, 0.019, 0.032, 0, -0.004], [0.46, 0.020, 0.040, 0, -0.014], [0.66, 0.022, 0.064, 0, -0.026]], 4.0), c)
			_b(m, Vector3(0.040, 0.014, 0.126), negro, Vector3(0, 0.666, -0.026))
			for lado: float in [-1.0, 1.0]:
				var pata := Molde.barra(Vector3(lado * 0.012, -0.38, -0.014), Vector3(lado * 0.024, -0.17, -0.046), 0.0065, 0.0055, 7)
				m.poner(pata[0], negro, pata[1])
				m.poner(Molde.bola(0.010, 0.014, 0.008), negro, Transform3D(Basis(), Vector3(lado * 0.024, -0.165, -0.046)))
			_miras(m, negro, 0.074, 0.250, boca + 0.09, de_cerca, 0.050)
		&"escopeta_doble":
			m.poner(Molde.tubo([[0.05, 0.022, 0.032], [0.20, 0.021, 0.030]], 4.0), Colores.liso(Color("8f9396"), 0.3, 0.7))
			for x: float in [-0.0125, 0.0125]:
				m.poner(Molde.tubo([[-0.44, 0.0125, 0.0125, x, 0.012], [0.06, 0.0140, 0.0140, x, 0.012]]), negro)
				m.poner(Molde.tubo([[-0.4405, 0.0095, 0.0095, x, 0.012], [-0.440, 0.0095, 0.0095, x, 0.012]]), Colores.liso(Color("0c0c0c"), 0.95))
			_b(m, Vector3(0.007, 0.480, 0.006), negro, Vector3(0, -0.200, 0.025))
			m.poner(Molde.tubo([[-0.20, 0.022, 0.014, 0, -0.008], [-0.10, 0.025, 0.021, 0, -0.012], [0.05, 0.024, 0.022, 0, -0.012]], 2.8), madera)
			m.poner(Molde.tubo([[0.20, 0.016, 0.025, 0, -0.006], [0.28, 0.016, 0.025, 0, -0.026], [0.54, 0.020, 0.058, 0, -0.048]], 3.2), madera)
			_b(m, Vector3(0.036, 0.012, 0.116), negro, Vector3(0, 0.545, -0.048))
			_guardamonte(m, negro, 0.235, -0.036)
			for x: float in [-0.007, 0.007]:
				_b(m, Vector3(0.006, 0.010, 0.022), negro, Vector3(x, 0.205, 0.034), -0.6)
			m.poner(Molde.bola(0.0038, 0.0038, 0.0044), Colores.laton(), Transform3D(Basis(), Vector3(0, -0.430, 0.031)))
			if de_cerca:
				Armeria._alza(m, negro, 0.040, 0.12)
		&"revolver":
			var plata := Colores.liso(Color("6d7276"), 0.3, 0.7)
			m.poner(Molde.tubo([[-0.150, 0.0085, 0.0105, 0, 0.024], [-0.030, 0.0095, 0.0120, 0, 0.024]], 3.0), plata)
			m.poner(Molde.tubo([[-0.140, 0.0060, 0.0060, 0, 0.007], [-0.030, 0.0060, 0.0060, 0, 0.007]]), plata)
			m.poner(Molde.tubo([[-0.028, 0.0195, 0.0195, 0, 0.012], [-0.024, 0.0210, 0.0210, 0, 0.012], [0.020, 0.0210, 0.0210, 0, 0.012], [0.024, 0.0195, 0.0195, 0, 0.012]], 2.0, 18), plata)
			for k in 6:
				var a := TAU * k / 6.0 + 0.5
				m.poner(Molde.tubo([[-0.0225, 0.0035, 0.0035], [0.016, 0.0035, 0.0035]], 2.0, 8), negro, Transform3D(Basis(), Vector3(cos(a) * 0.0203, 0, 0.012 + sin(a) * 0.0203)))
			_b(m, Vector3(0.014, 0.070, 0.008), plata, Vector3(0, 0.000, 0.037))
			_b(m, Vector3(0.016, 0.026, 0.050), plata, Vector3(0, 0.036, 0.010))
			_b(m, Vector3(0.007, 0.010, 0.022), plata, Vector3(0, 0.050, 0.040), -0.7)
			m.poner(Molde.tubo([[0.0, 0.0125, 0.017], [0.040, 0.0135, 0.018], [0.085, 0.0150, 0.022], [0.098, 0.0120, 0.018]], 2.6, 14), madera, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 - 0.36), Vector3(0, 0.040, 0.000)))
			_guardamonte(m, plata, 0.040, -0.014)
			_miras(m, plata, 0.0478, 0.030, -0.140, de_cerca, 0.034)
		&"pistola_chica":
			nodo.free()
			var chica := Armeria._pistola(&"pistola", de_cerca)
			chica.scale = Vector3(0.96, 0.82, 1.0)
			var otra := Node3D.new()
			for hijo: MeshInstance3D in chica.get_children():
				chica.remove_child(hijo)
				hijo.transform = Transform3D(Basis().scaled(Vector3(0.96, 0.82, 1.0)), Vector3.ZERO) * hijo.transform
				if hijo.material_override == p:
					hijo.material_override = Colores.liso(Color("7d6c4b"), 0.7)
				otra.add_child(hijo)
			chica.free()
			return otra
	m.en(nodo)
	return nodo


## Visor de punto rojo: de cerca es un aro por el que se ve, de lejos un tubo.
static func _visor(m: Molde, negro: Material, alto: float, desde: float, hasta: float, de_cerca: bool) -> void:
	if de_cerca:
		Armeria._ventana(m, negro, alto, desde, hasta, 0.0215)
	else:
		m.poner(Molde.tubo([[desde, 0.021, 0.021, 0, alto], [hasta, 0.021, 0.021, 0, alto]], 2.0, 14), negro)
	_b(m, Vector3(0.020, 0.036, maxf(0.008, alto - 0.056)), negro, Vector3(0, (desde + hasta) * 0.5, (alto - 0.0215 + 0.034) * 0.5))


## Alza y punto de mira a esa altura, apoyados en `base`.
static func _miras(m: Molde, negro: Material, alto: float, y_alza: float, y_guion: float, de_cerca: bool, base: float) -> void:
	if de_cerca:
		Armeria._alza(m, negro, alto, y_alza)
		Armeria._guion(m, negro, alto, y_guion)
	else:
		_b(m, Vector3(0.018, 0.012, alto - base + 0.004), negro, Vector3(0, y_alza, (alto + base) * 0.5))
		_b(m, Vector3(0.006, 0.010, alto - 0.012), negro, Vector3(0, y_guion, (alto + 0.012) * 0.5))
