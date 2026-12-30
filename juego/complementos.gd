class_name Complementos
extends RefCounted
## Lo chico que se ve de cerca, desde la 0.21.0: esferas de los relojes, medallones, lentes, y lo que va en las botas para pisar la nieve.

# --- Relojes ---------------------------------------------------------------------------

const RELOJES := {
	# correa, caja, esfera, marcas, segundero
	&"digital": [Color("9a8760"), Color("7d6d4b"), Color("8f9a84"), Color("23281f"), Color("23281f")], &"altimetro": [Color("20262b"), Color("c46a2a"), Color("1d2125"), Color("f0efe8"), Color("f08a3a")],
	&"acero_r": [Color("aeb4b8"), Color("d5dadd"), Color("dfe3e4"), Color("2b2f33"), Color("a3271c")], &"tactico": [Color("26272a"), Color("2b2d30"), Color("101214"), Color("9fd6a4"), Color("e4e6e2")],
	&"cronografo": [Color("303236"), Color("3a3d41"), Color("16181b"), Color("e6e8e6"), Color("d2462f")], &"campo": [Color("565c3c"), Color("7b7f7a"), Color("2a2c24"), Color("e8dfb8"), Color("d9a441")],
	&"buceo": [Color("1b1d20"), Color("8e959a"), Color("12304d"), Color("dff3e4"), Color("e07a2a")], &"inteligente": [Color("2a2d30"), Color("1c1e21"), Color("08090a"), Color("7fd6a0"), Color("ff9b45")],
	&"antiguo": [Color("5a3520"), Color("b08a3e"), Color("e9dfc4"), Color("3a2a1c"), Color("2c4a7a")]}

## Dónde queda la esfera en la muñeca izquierda con el cuerpo en reposo: hacia afuera es +Y y las doce, -Z.
const ESFERA := Transform3D(Vector3(0.500, -0.635, -0.589), Vector3(0.255, 0.758, -0.601), Vector3(0.828, 0.150, 0.541), Vector3(-0.2073, 1.1120, -0.2068))


static func tono_reloj(cual: StringName, parte: int, si_no: Color) -> Color:
	return RELOJES[cual][parte] if RELOJES.has(cual) else si_no


static func reloj(cual: StringName) -> Node3D:
	if not RELOJES.has(cual):
		return null
	var d: Array = RELOJES[cual]
	var m := Molde.new()
	var caja := Colores.liso(d[1], 0.32, 0.75 if cual != &"inteligente" else 0.2)
	var fondo := Colores.liso(d[2], 0.45)
	var marca := Colores.liso(d[3], 0.5)
	var rojo := Colores.liso(d[4], 0.45)
	if cual in [&"inteligente", &"digital"]:
		var c := PackedVector2Array()
		for p in Perfil.redondo([[-0.0205, -0.0235, 0.007], [0.0205, -0.0235, 0.007], [0.0205, 0.0235, 0.007], [-0.0205, 0.0235, 0.007]], 5):
			c.append(p)
		m.poner(Perfil.extruir(c, 0.0100, 0.0022, Perfil.Eje.Y), Colores.con_cantos(caja), Transform3D(Basis(), Vector3(0, -0.0010, 0)))
		var v := PackedVector2Array()
		for p in c:
			v.append(p * 0.86)
		m.poner(Perfil.extruir(v, 0.0006, 0.0, Perfil.Eje.Y, Perfil.CANTO), fondo, Transform3D(Basis(), Vector3(0, 0.0042, 0)))
		# La hora en barras y el anillo de la actividad
		var luz := Colores.liso(d[3], 0.4).duplicate() as StandardMaterial3D
		luz.emission_enabled = cual == &"inteligente"
		luz.emission = d[3]
		luz.emission_energy_multiplier = 0.9
		for k in 4:
			m.poner(Molde.bloque(Vector3(0.0034, 0.0004, 0.0078), 6.0), luz, Transform3D(Basis(), Vector3(-0.0105 + k * 0.0058 + (0.003 if k > 1 else 0.0), 0.0047, -0.0095)))
		if cual == &"digital":
			for k in 7:
				m.poner(Molde.bloque(Vector3(0.0026, 0.0004, 0.0030), 6.0), luz, Transform3D(Basis(), Vector3(-0.0102 + k * 0.0034, 0.0047, 0.0050)))
			m.poner(Molde.bloque(Vector3(0.0260, 0.0004, 0.0008), 6.0), luz, Transform3D(Basis(), Vector3(0, 0.0047, 0.0)))
			for x: float in [-0.0215, 0.0215]:
				for z: float in [-0.0110, 0.0110]:
					m.poner(Molde.bloque(Vector3(0.0040, 0.0044, 0.0064), 5.0), caja, Transform3D(Basis(), Vector3(x, 0, z)))
		for k in 18 if cual == &"inteligente" else 0:
			var a := TAU * k / 24.0
			m.poner(Molde.bloque(Vector3(0.0022, 0.0004, 0.0014), 6.0), luz if k < 12 else rojo, Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * 0.0078, 0.0047, 0.0070 - cos(a) * 0.0078)))
	else:
		m.poner(Molde.tubo([[0.0004, 0.0166, 0.0166], [0.0010, 0.0166, 0.0166]], 2.0, 26), fondo)
		var ancho := 0.0212 if cual == &"antiguo" else 0.0226
		m.poner(Perfil.aro([[-0.0030, 0.0160], [-0.0030, ancho], [0.0016, ancho], [0.0034, ancho - 0.0018], [0.0034, 0.0164]], 30), Colores.con_cantos(caja))
		for k in 12:
			var a := TAU * k / 12.0
			var grande := k % 3 == 0
			var medida := Vector3(0.0022 if grande else 0.0012, 0.0004, 0.0040 if grande else 0.0024)
			if cual == &"buceo":
				medida = Vector3(0.0026, 0.0004, 0.0044 if grande else 0.0026)
			m.poner(Molde.bloque(medida, 5.0), marca, Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * 0.0134, 0.0012, -cos(a) * 0.0134)))
		if cual == &"cronografo":
			for p: Vector2 in [Vector2(-0.0066, 0.0), Vector2(0.0066, 0.0), Vector2(0, 0.0066)]:
				m.poner(Molde.tubo([[0.0010, 0.0036, 0.0036], [0.0014, 0.0036, 0.0036]], 2.0, 16), Colores.liso(Color("6e7377"), 0.4), Transform3D(Basis(), Vector3(p.x, 0, p.y)))
				m.poner(Molde.tubo([[0.0014, 0.0029, 0.0029], [0.0015, 0.0029, 0.0029]], 2.0, 16), fondo, Transform3D(Basis(), Vector3(p.x, 0, p.y)))
				m.poner(Molde.bloque(Vector3(0.0005, 0.0003, 0.0026), 4.0), marca, Transform3D(Basis(Vector3.UP, 0.8), Vector3(p.x, 0.0017, p.y)))
			for z: float in [-0.0100, 0.0100]:
				m.poner(Molde.tubo([[0.0, 0.0020, 0.0020], [0.0048, 0.0020, 0.0020], [0.0050, 0.0028, 0.0028], [0.0066, 0.0028, 0.0028]], 2.0, 12), caja, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.0190, -0.0008, z)))
		if cual in [&"buceo", &"cronografo"]:
			# El bisel numerado, con el primer cuarto en otro color
			for k in 24:
				var a := TAU * k / 24.0
				m.poner(Molde.bloque(Vector3(0.0008 if k % 2 else 0.0014, 0.0004, 0.0026), 4.0), rojo if cual == &"buceo" and k <= 6 else marca, Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * 0.0188, 0.0035, -cos(a) * 0.0188)))
		# Las diez y diez, y el segundero
		for h: Array in [[-1.05, 0.0082, 0.0020, marca], [1.05, 0.0118, 0.0015, marca], [2.5, 0.0128, 0.0006, rojo]]:
			m.poner(Molde.bloque(Vector3(h[2], 0.0004, h[1]), 4.0), h[3], Transform3D(Basis(Vector3.UP, -(h[0] as float)), Vector3(sin(h[0]), 0, -cos(h[0])) * (h[1] as float) * 0.42 + Vector3(0, 0.0020, 0)))
		m.poner(Molde.tubo([[0.0016, 0.0013, 0.0013], [0.0027, 0.0013, 0.0013]], 2.0, 10), rojo)
		m.poner(Molde.tubo([[0.0, 0.0024, 0.0024], [0.0010, 0.0032, 0.0032], [0.0046, 0.0032, 0.0032], [0.0052, 0.0026, 0.0026]], 2.0, 12), caja, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.0215, -0.0008, 0)))
	var nodo := Node3D.new()
	var dentro := Node3D.new()
	dentro.transform = ESFERA
	nodo.add_child(dentro)
	m.en(dentro)
	return nodo


# --- Medallones ------------------------------------------------------------------------

## En las medidas del torso, colgado de (0, 0.500). `z` es dónde queda el pecho.
static func medallon(m: Molde, cual: StringName, z: float) -> void:
	var plata := Colores.con_cantos(Colores.liso(Color("aeb3b7"), 0.30, 0.75))
	var bronce := Colores.con_cantos(Colores.liso(Color("a5813c"), 0.34, 0.75))
	var mate := Colores.con_cantos(Colores.liso(Color("34373a"), 0.55, 0.4))
	var en := Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 0.476, z))
	match cual:
		&"alas_m":
			var rojo := Colores.con_cantos(Colores.liso(Color("a3271c"), 0.32, 0.3))
			for lado: float in [-1.0, 1.0]:
				# Tres plumas a cada lado, de la larga a la corta
				for k in 3:
					var ala: Array = [[0.002, 0.004 - k * 0.0055], [0.012, 0.009 - k * 0.0060, 0.004], [0.030 - k * 0.0065, 0.0100 - k * 0.0062, 0.002], [0.022 - k * 0.0050, 0.0030 - k * 0.0060, 0.003], [0.003, -0.002 - k * 0.0050]]
					for p: Array in ala:
						p[0] *= lado
					m.poner(Perfil.extruir(Perfil.redondo(ala, 3), 0.0030 - k * 0.0004, 0.0006, Perfil.Eje.Z), rojo, en)
			m.poner(Perfil.torno([[-0.0024, 0.0060], [-0.0018, 0.0068], [0.0018, 0.0068], [0.0026, 0.0056]], 20), plata, en * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))
			m.poner(Perfil.extruir(_estrella(0.0046, 0.0020), 0.0062, 0.0, Perfil.Eje.Z, Perfil.CANTO), rojo, en)
		&"colmillo":
			var diente: Array = []
			for k in 9:
				var u := k / 8.0
				diente.append([-u * 0.040, lerpf(0.0062, 0.0006, pow(u, 1.5)), lerpf(0.0050, 0.0006, pow(u, 1.5)), 0.010 * u * u, 0.0])
			m.poner(Molde.tubo(diente, 2.0, 14), Colores.liso(Color("e2d8bd"), 0.42), Transform3D(Basis(), Vector3(-0.003, 0.488, z)))
			m.poner(Molde.tubo([[-0.006, 0.0068, 0.0058], [0.004, 0.0072, 0.0062], [0.008, 0.0040, 0.0036]], 2.0, 14), plata, Transform3D(Basis(), Vector3(-0.003, 0.488, z)))
		&"bala_m":
			m.poner(Perfil.torno([[-0.022, 0.0056], [-0.0208, 0.0060], [-0.0196, 0.0060], [-0.0190, 0.0050], [-0.0176, 0.0050], [-0.0170, 0.0058], [0.0040, 0.0055], [0.0070, 0.0042], [0.0110, 0.0040]], 18), bronce, en * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.002, 0)))
			m.poner(Perfil.torno([[0.0110, 0.0036], [0.0150, 0.0033], [0.0200, 0.0019], [0.0222, 0.0005]], 16), Colores.con_cantos(Colores.liso(Color("b06a3a"), 0.35, 0.5)), en * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.002, 0)))
		&"moneda_m":
			var canto := en * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
			m.poner(Perfil.torno([[-0.0010, 0.0188], [-0.0006, 0.0194], [0.0006, 0.0194], [0.0010, 0.0188]], 30), bronce, canto)
			m.poner(Perfil.aro([[-0.0016, 0.0172], [-0.0016, 0.0194], [0.0016, 0.0194], [0.0016, 0.0172]], 30), bronce, canto)
			m.poner(Perfil.extruir(_estrella(0.0118, 0.0050), 0.0034, 0.0008, Perfil.Eje.Z, Perfil.CANTO), Colores.con_cantos(Colores.liso(Color("c9a457"), 0.34, 0.7)), en)
		&"brujula_m":
			var canto := en * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
			m.poner(Perfil.aro([[-0.0030, 0.0150], [-0.0030, 0.0180], [0.0040, 0.0180], [0.0040, 0.0158]], 28), bronce, canto)
			m.poner(Perfil.torno([[-0.0030, 0.0160], [0.0012, 0.0160]], 24, Vector2.ZERO, 1.0, Perfil.CANTO), Colores.liso(Color("e6dfc8"), 0.55), canto)
			for lado: float in [-1.0, 1.0]:
				m.poner(Perfil.extruir(PackedVector2Array([Vector2(-0.0024, 0), Vector2(0.0024, 0), Vector2(0, lado * 0.0125)]), 0.0010, 0.0, Perfil.Eje.Z, Perfil.CANTO), Colores.liso(Color("a3271c") if lado > 0.0 else Color("2b2d30"), 0.4), en * Transform3D(Basis(Vector3.BACK, -0.5), Vector3(0, 0, -0.0022)))
		&"cruz_m":
			m.poner(Perfil.extruir(PackedVector2Array([Vector2(-0.0032, 0.016), Vector2(0.0032, 0.016), Vector2(0.0032, 0.0060), Vector2(0.0118, 0.0060), Vector2(0.0118, -0.0004), Vector2(0.0032, -0.0004), Vector2(0.0032, -0.0220), Vector2(-0.0032, -0.0220), Vector2(-0.0032, -0.0004), Vector2(-0.0118, -0.0004), Vector2(-0.0118, 0.0060), Vector2(-0.0032, 0.0060)]), 0.0032, 0.0010, Perfil.Eje.Z), plata, en)
		&"cumbre_m":
			m.poner(Perfil.extruir(Perfil.redondo([[-0.017, 0.014, 0.004], [0.017, 0.014, 0.004], [0.016, -0.008, 0.008], [0.0, -0.022, 0.003], [-0.016, -0.008, 0.008]], 4), 0.0026, 0.0006, Perfil.Eje.Z), mate, en)
			m.poner(Perfil.extruir(PackedVector2Array([Vector2(-0.0125, -0.006), Vector2(-0.004, 0.0090), Vector2(0.0005, 0.0025), Vector2(0.0050, 0.0065), Vector2(0.0125, -0.006)]), 0.0038, 0.0005, Perfil.Eje.Z), plata, en)


static func _estrella(r: float, dentro: float) -> PackedVector2Array:
	var c := PackedVector2Array()
	for k in 10:
		var a := PI * 0.5 + TAU * k / 10.0
		c.append(Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else dentro))
	return c


# --- Lentes ----------------------------------------------------------------------------

## contorno de un lente (x hacia la sien, y hacia arriba), color del aro, del vidrio, cuánto refleja y grueso del aro
const LENTES := {
	&"gafas_sol": [[[-0.0225, 0.0135, 0.003], [0.0270, 0.0145, 0.004], [0.0250, -0.0110, 0.012], [0.0100, -0.0175, 0.016], [-0.0160, -0.0145, 0.012]], Color("17181a"), Color("0f1215"), 0.75, 0.0034],
	&"gafas_aviador": [[[-0.0225, 0.0140, 0.008], [0.0290, 0.0150, 0.012], [0.0310, -0.0100, 0.020], [0.0120, -0.0250, 0.020], [-0.0130, -0.0190, 0.020]], Color("b79a55"), Color("26382c"), 0.70, 0.0014],
	&"gafas_redondas": [[[-0.0200, 0.0180, 0.020], [0.0200, 0.0180, 0.020], [0.0200, -0.0180, 0.020], [-0.0200, -0.0180, 0.020]], Color("2a2c2f"), Color("4a2f22"), 0.55, 0.0016],
	&"gafas_espejo": [[[-0.0240, 0.0110, 0.003], [0.0310, 0.0130, 0.003], [0.0320, -0.0030, 0.010], [0.0140, -0.0150, 0.016], [-0.0180, -0.0130, 0.010]], Color("212326"), Color("c2452a"), 0.95, 0.0030],
	&"gafas_lectura": [[[-0.0210, 0.0120, 0.004], [0.0225, 0.0125, 0.004], [0.0220, -0.0110, 0.006], [-0.0190, -0.0115, 0.006]], Color("1c1d1f"), Color("a9bcc4"), 0.20, 0.0030]}
const NUEVAS_GAFAS: Array[StringName] = [&"gafas_sol", &"gafas_aviador", &"gafas_redondas", &"gafas_espejo", &"gafas_lectura", &"gafas_nieve", &"gafas_viento", &"gafas_envolventes", &"parche_ojo"]


## En las medidas de la cabeza: la cara mira a -Z.
static func lentes(m: Molde, cual: StringName) -> void:
	match cual:
		&"gafas_nieve", &"gafas_viento":
			var de_nieve := cual == &"gafas_nieve"
			var marco := Colores.liso(Color("e4e6e6") if de_nieve else Color("4e4d39"), 0.55)
			m.poner(Molde.tubo([[0.012, 0.064, 0.026, 0, -0.092], [0.020, 0.078, 0.036, 0, -0.092], [0.088, 0.080, 0.036, 0, -0.090], [0.100, 0.068, 0.026, 0, -0.088]], 3.0, 26), marco)
			m.poner(Molde.tubo([[0.024, 0.066, 0.030, 0, -0.103], [0.030, 0.071, 0.033, 0, -0.103], [0.080, 0.072, 0.033, 0, -0.101], [0.088, 0.064, 0.028, 0, -0.100]], 3.0, 26), Colores.liso(Color("e08a2c") if de_nieve else Color("5d7a84"), 0.06, 0.85 if de_nieve else 0.5))
			m.poner(Molde.tubo([[0.040, 0.0875, 0.1055], [0.074, 0.0875, 0.1055]], 2.2, 24), Colores.tela(Color("2b2d30")))
			for y: float in [0.049, 0.062]:
				m.poner(Molde.tubo([[y, 0.0880, 0.1060], [y + 0.004, 0.0880, 0.1060]], 2.2, 24), Colores.tela(Color("e08a2c") if de_nieve else Color("6b6a50")))
			return
		&"gafas_envolventes":
			var negro := Colores.liso(Color("191b1d"), 0.4)
			var vidrio := Colores.liso(Color("1c2a36"), 0.06, 0.85)
			for k in 20:
				# El vidrio de una sola pieza, en arco de sien a sien
				var a := lerpf(-1.02, 1.02, (k + 0.5) / 20.0)
				var alto := lerpf(0.034, 0.019, pow(absf(a), 1.6))
				var en := Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * 0.078, 0.053 + 0.006 * absf(a), -0.036 - cos(a) * 0.084))
				m.poner(Molde.bloque(Vector3(0.0100, alto, 0.0030), 8.0), vidrio, en)
				m.poner(Molde.bloque(Vector3(0.0104, 0.0044, 0.0050), 5.0), negro, en * Transform3D(Basis(), Vector3(0, alto * 0.5, 0.0004)))
			for lado: float in [-1.0, 1.0]:
				var pata := Molde.barra(Vector3(lado * 0.0665, 0.066, -0.079), Vector3(lado * 0.0760, 0.059, -0.002), 0.0042, 0.0034, 8)
				m.poner(pata[0], negro, pata[1])
			return
		&"parche_ojo":
			var tela := Colores.con_cantos(Colores.liso(Color("1d1e20"), 0.85))
			m.poner(Perfil.extruir(Perfil.redondo([[-0.0235, 0.0170, 0.010], [0.0235, 0.0170, 0.010], [0.0180, -0.0140, 0.012], [0.0, -0.0220, 0.010], [-0.0180, -0.0140, 0.012]], 5), 0.0060, 0.0020, Perfil.Eje.Z), tela, Transform3D(Basis(Vector3.UP, -0.22), Vector3(0.032, 0.056, -0.107)))
			m.poner(Molde.tubo([[0.0, 0.0855, 0.1045], [0.0085, 0.0855, 0.1045]], 2.2, 24), tela, Transform3D(Basis(Vector3.BACK, 0.22), Vector3(0, 0.072, 0)))
			return
	var d: Array = LENTES[cual]
	var aro := Colores.con_cantos(Colores.liso(d[1], 0.40, 0.6 if d[4] < 0.002 else 0.0))
	var vidrio := Colores.liso(d[2], 0.06, d[3])
	if cual == &"gafas_lectura":
		vidrio = Soldado.material(&"vidrio", {})
	for lado: float in [-1.0, 1.0]:
		var c := PackedVector2Array()
		var fuera := PackedVector2Array()
		for p in Perfil.redondo(d[0], 5):
			c.append(Vector2(p.x * lado, p.y))
			fuera.append(Vector2(p.x * lado, p.y) + (Vector2(p.x * lado, p.y)).normalized() * (d[4] as float))
		var en := Transform3D(Basis(Vector3.UP, -lado * 0.20) * Basis(Vector3.RIGHT, 0.05), Vector3(lado * 0.0320, 0.0570, -0.1165))
		m.poner(Perfil.extruir(c, 0.0022, 0.0, Perfil.Eje.Z, Perfil.CANTO), vidrio, en * Transform3D(Basis(), Vector3(0, 0, -0.0006)))
		# El aro: una cinta que rodea el vidrio
		for k in c.size():
			var a := fuera[k]
			var b := fuera[(k + 1) % fuera.size()]
			if a.distance_to(b) < 0.0004:
				continue
			var tramo := Molde.barra(Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), maxf(d[4] * 0.62, 0.0011), maxf(d[4] * 0.62, 0.0011), 6)
			m.poner(tramo[0], aro, en * (tramo[1] as Transform3D))
		var pata := Molde.barra(Vector3(lado * 0.0600, 0.0680, -0.1050), Vector3(lado * 0.0755, 0.0590, -0.0040), 0.0028 if d[4] > 0.002 else 0.0016, 0.0028, 6)
		m.poner(pata[0], aro, pata[1])
	var puente := Molde.barra(Vector3(-0.0110, 0.0645, -0.1205), Vector3(0.0110, 0.0645, -0.1205), 0.0022, 0.0022, 6)
	m.poner(puente[0], aro, puente[1])
	if cual == &"gafas_aviador":
		var doble := Molde.barra(Vector3(-0.0140, 0.0715, -0.1200), Vector3(0.0140, 0.0715, -0.1200), 0.0014, 0.0014, 6)
		m.poner(doble[0], aro, doble[1])


# --- Para pisar la nieve ---------------------------------------------------------------

## Con el cuerpo en reposo: el centro de la suela, con la punta hacia -Z. `lado`: -1 izquierdo, 1 derecho.
static func suela(lado: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -lado * 0.128), Vector3(lado * 0.2195, 0.0, -0.0790))


## Una correa que pasa por encima de la bota, de un canto de la suela al otro.
static func _correa(m: Molde, z: float, ancho: float, alto: float, cinta: float, tela: Material, atras := 0.0) -> void:
	var antes := Vector3.INF
	for k in 9:
		var a := PI * k / 8.0
		var p := Vector3(-cos(a) * ancho, 0.012 + pow(sin(a), 0.75) * alto, z + atras * sin(a))
		if antes != Vector3.INF:
			var hacia := (p - antes).normalized()
			var b := Basis(Vector3.BACK, atan2(hacia.y, hacia.x))
			m.poner(Molde.bloque(Vector3(antes.distance_to(p) + 0.004, 0.0040, cinta), 5.0), tela, Transform3D(b, (antes + p) * 0.5))
		antes = p


## Lo que va en el pie. Nada si la bota no trae nada aparte.
static func pie(cual: StringName, lado: float) -> Node3D:
	var m := Molde.new()
	var acero := Colores.con_cantos(Colores.liso(Color("9aa0a5"), 0.35, 0.7))
	var negro := Colores.con_cantos(Colores.liso(Color("232528"), 0.7))
	match cual:
		&"crampones":
			var cinta := Colores.tela(Color("d06a1f"))
			# Dos placas unidas por la barra, con las puntas hacia abajo y dos hacia adelante
			for placa: Array in [[-0.112, 0.050, 0.046, 4], [0.052, 0.037, 0.030, 2]]:
				var z: float = placa[0]
				var medio: float = placa[1]
				var largo: float = placa[2]
				for x: float in [-medio, medio]:
					m.poner(Perfil.extruir(PackedVector2Array([Vector2(z - largo, -0.004), Vector2(z + largo, -0.004), Vector2(z + largo, 0.014), Vector2(z - largo, 0.014)]), 0.0044, 0.0010, Perfil.Eje.Z), acero, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x, 0, 0)))
					for k in int(placa[3]):
						var pz: float = z - largo + 0.008 + (largo * 2.0 - 0.016) * k / maxf(int(placa[3]) - 1, 1)
						m.poner(Molde.tubo([[-0.032, 0.0010, 0.0012], [-0.004, 0.0042, 0.0092], [0.002, 0.0042, 0.0100]], 2.4, 10), acero, Transform3D(Basis(Vector3.BACK, signf(x) * 0.10), Vector3(x, 0, pz)))
				for w: float in [-largo * 0.75, largo * 0.55]:
					m.poner(Molde.bloque(Vector3(medio * 2.0, 0.0050, 0.016), 5.0), acero, Transform3D(Basis(), Vector3(0, -0.001, z + w)))
			m.poner(Molde.bloque(Vector3(0.024, 0.0050, 0.110), 5.0), acero, Transform3D(Basis(), Vector3(0, -0.002, -0.020)))
			for x: float in [-0.022, 0.022]:
				var punta := Molde.barra(Vector3(x, 0.004, -0.140), Vector3(x * 1.05, -0.014, -0.186), 0.0085, 0.0012, 8)
				m.poner(punta[0], acero, punta[1])
			_correa(m, -0.092, 0.058, 0.066, 0.018, cinta, 0.020)
			_correa(m, 0.030, 0.048, 0.110, 0.018, cinta, -0.045)
			m.poner(Molde.bloque(Vector3(0.012, 0.020, 0.026), 5.0), negro, Transform3D(Basis(Vector3.BACK, -lado * 0.35), Vector3(lado * 0.055, 0.048, -0.080)))
		&"clavos":
			# Clavos de carburo en la suela y la puntera de goma
			for f: Array in [[-0.120, 0.024], [-0.095, 0.040], [-0.065, 0.044], [-0.035, 0.040], [0.040, 0.030], [0.062, 0.028]]:
				for lado2: float in [-1.0, 1.0]:
					m.poner(Molde.tubo([[-0.0090, 0.0018, 0.0018], [-0.0030, 0.0040, 0.0040], [0.004, 0.0066, 0.0066]], 2.0, 8), acero, Transform3D(Basis(), Vector3(lado2 * (f[1] as float), 0, f[0])))
		&"raquetas":
			var aro := Colores.liso(Color("c8531f"), 0.42, 0.3)
			var tela := Colores.liso(Color("2c2f33"), 0.75)
			var c := PackedVector2Array()
			for k in 30:
				var a := TAU * k / 30.0
				var largo := 0.300 if cos(a) > 0.0 else 0.340
				var ancho := 0.112 if cos(a) > 0.0 else lerpf(0.112, 0.060, pow(-cos(a), 1.5))
				c.append(Vector2(sin(a) * ancho, -cos(a) * largo))
			for k in 30:
				var a := c[k]
				var b := c[(k + 1) % 30]
				var sube := func(p: Vector2) -> float: return -0.006 + 0.045 * pow(maxf(0.0, (-p.y - 0.16) / 0.14), 2.0)
				var tramo := Molde.barra(Vector3(a.x, sube.call(a), a.y), Vector3(b.x, sube.call(b), b.y), 0.0085, 0.0085, 8)
				m.poner(tramo[0], aro, tramo[1])
			# La lona: dos paños, con un hueco para la punta del pie
			for p: Array in [[Vector3(0.196, 0.004, 0.105), Vector3(0, -0.006, -0.190)], [Vector3(0.196, 0.004, 0.250), Vector3(0, -0.006, 0.050)], [Vector3(0.090, 0.004, 0.110), Vector3(0, -0.006, 0.225)], [Vector3(0.060, 0.004, 0.10), Vector3(-0.070, -0.006, -0.110)], [Vector3(0.060, 0.004, 0.10), Vector3(0.070, -0.006, -0.110)]]:
				m.poner(Molde.bloque(p[0], 7.0), tela, Transform3D(Basis(), p[1]))
			for z: float in [-0.135, 0.060]:
				m.poner(Molde.bloque(Vector3(0.206, 0.008, 0.018), 6.0), acero, Transform3D(Basis(), Vector3(0, -0.002, z)))
			m.poner(Molde.bloque(Vector3(0.092, 0.008, 0.220), 7.0), negro, Transform3D(Basis(), Vector3(0, 0.0, -0.030)))
			for x: float in [-0.034, 0.0, 0.034]:
				m.poner(Molde.tubo([[-0.034, 0.0010, 0.0010], [-0.002, 0.0060, 0.0040]], 1.4, 8), acero, Transform3D(Basis(), Vector3(x, 0, -0.135)))
			_correa(m, -0.110, 0.062, 0.064, 0.020, negro, 0.020)
			_correa(m, -0.055, 0.058, 0.092, 0.020, negro, 0.010)
			_correa(m, 0.040, 0.050, 0.105, 0.018, negro, -0.050)
		_:
			return null
	return _en_su_sitio(m, suela(lado))


## Lo que rodea la canilla: la polaina, o la piel vuelta de las botas altas.
static func cana(cual: StringName, lado: float) -> Node3D:
	var m := Molde.new()
	var centro := Vector3(lado * 0.2000, 0, 0.0040)
	match cual:
		&"polainas":
			var tela := Colores.tela(Color("4a5148"), 3.0)
			var borde := Colores.tela(Color("23262a"), 5.0)
			var sigue := func(y: float) -> float: return -lado * 0.15 * maxf(0.0, y - 0.18)
			var anillo := func(y: float, a: float, b: float, z: float) -> Array: return [y, a, b, sigue.call(y), z]
			m.poner(Molde.tubo([anillo.call(0.055, 0.066, 0.100, -0.030), anillo.call(0.100, 0.070, 0.094, -0.016), anillo.call(0.150, 0.078, 0.092, -0.004), anillo.call(0.230, 0.100, 0.112, 0.004), anillo.call(0.330, 0.112, 0.124, 0.008), anillo.call(0.425, 0.106, 0.118, 0.006)], 2.2, 24), tela)
			m.poner(Molde.tubo([anillo.call(0.052, 0.070, 0.103, -0.030), anillo.call(0.074, 0.071, 0.101, -0.026)], 2.2, 24), borde)
			m.poner(Molde.tubo([anillo.call(0.408, 0.111, 0.123, 0.006), anillo.call(0.430, 0.110, 0.122, 0.006)], 2.2, 24), borde)
			# La solapa del cierre, al frente, y el gancho del cordón
			for k in 5:
				var y := 0.130 + k * 0.058
				m.poner(Molde.bloque(Vector3(0.034, 0.062, 0.006), 4.0), borde, Transform3D(Basis(Vector3.RIGHT, 0.10 if k < 2 else 0.0), Vector3(sigue.call(y), y, -lerpf(0.098, 0.119, minf(1.0, k / 3.0)))))
			m.poner(Molde.bloque(Vector3(0.012, 0.004, 0.110), 4.0), borde, Transform3D(Basis(), Vector3(0, 0.002, -0.050)))
		&"clavos":
			var piel := Colores.tela(Color("c7b594"), 9.0)
			m.poner(Molde.tubo([[0.158, 0.050, 0.058, 0, 0.006], [0.166, 0.062, 0.070, 0, 0.006], [0.200, 0.068, 0.076, 0, 0.004], [0.222, 0.066, 0.074, 0, 0.002], [0.232, 0.054, 0.062, 0, 0.002]], 2.0, 22), piel)
		_:
			return null
	return _en_su_sitio(m, Transform3D(Basis(), centro))


static func _en_su_sitio(m: Molde, en: Transform3D) -> Node3D:
	var nodo := Node3D.new()
	nodo.transform = en
	m.en(nodo)
	return nodo
