class_name Filos
extends RefCounted
## Los cuchillos, con la hoja vaciada de verdad: lomo, plano, desbaste y el filo claro. Los fabrica Forja y vienen horneados igual que las armas.
## A lo largo de Y, con la punta hacia abajo; el filo mira a -Z y el lomo a +Z. El origen es la guarda. En metros.

## Lo que cambia con el acabado: la hoja y los herrajes. [color, aspereza, brillo del metal]
const ACABADOS := {
	&"pavonado": [Color("2b2e32"), 0.62, 0.30], &"azulado": [Color("27344a"), 0.40, 0.55], &"humo": [Color("5d6165"), 0.60, 0.35], &"bosque": [Color("414a34"), 0.74, 0.12],
	&"arena": [Color("8d7a55"), 0.74, 0.12], &"satinado": [Color("b9bec2"), 0.28, 0.75]}

var f: Forja
var hoja: Material            ## se cambia por el acabado al montarlo
var hierro: Material


static func hacer(forja: Forja, id: StringName) -> void:
	var yo := Filos.new()
	yo.f = forja
	yo.hoja = Forja._de(&"pavon", [Color("2b2e32"), 0.62, 0.30])
	yo.hierro = yo.hoja
	yo._hacer(id)


## La hoja: por cada tramo [y, z del lomo, z del filo, dónde empieza el desbaste (0 lomo, 1 filo), grueso]. `doble` la afila por los dos lados.
func _hoja(tramos: Array, doble := false, curva := true) -> void:
	if curva:
		tramos = _suave(tramos)
	var t := Perfil._Tela.new()
	t.eje = -1
	var corte_claro := Perfil._Tela.new()        # el filo, recién afilado: es lo único que brilla
	corte_claro.eje = -1
	var filas: Array = []
	for e: Array in tramos:
		var lomo: float = e[1]
		var filo: float = e[2]
		var g: float = (e[4] as float) * 0.5
		var alto := lomo - filo
		var fila: Array = [[Vector2(0.0, lomo), 0.0]] if doble else [[Vector2(g, lomo), 0.0]]
		if doble:
			fila = [[Vector2(0.0, lomo)], [Vector2(minf(g * 0.45, 0.0009), lomo - alto * 0.10)], [Vector2(g, lomo - alto * 0.5)], [Vector2(minf(g * 0.45, 0.0009), filo + alto * 0.10)], [Vector2(0.0, filo)]]
		else:
			var corte := minf(alto * 0.16, 0.0024)
			fila = [[Vector2(0.0, lomo)], [Vector2(g, lomo - 0.0002)], [Vector2(g, lomo - alto * (e[3] as float))], [Vector2(minf(g * 0.5, 0.00075), filo + corte)], [Vector2(0.0, filo)]]
		filas.append([e[0], fila])
	var tonos := [Perfil.BASE, Color(0.76, 0.76, 0.76), Perfil.BASE, Perfil.BASE] if doble else [Color(0.90, 0.90, 0.90), Perfil.BASE, Color(0.78, 0.78, 0.78), Perfil.BASE]
	for i in filas.size() - 1:
		var a: Array = filas[i]
		var b: Array = filas[i + 1]
		for k in 4:
			for lado: float in [-1.0, 1.0]:
				var p: Array = []
				for q: Array in [[a, k], [b, k], [b, k + 1], [a, k + 1]]:
					var v: Vector2 = q[0][1][q[1]][0]
					p.append(Vector3(v.x * lado, q[0][0], v.y))
				var n: Vector3 = ((p[1] as Vector3) - p[3]).cross((p[2] as Vector3) - p[0]).normalized()
				if n.length_squared() < 0.5:
					continue
				if n.x * lado < 0.0 or (absf(n.x) < 0.02 and n.z < 0.0 and k == 0):
					n = -n
				(corte_claro if k == 3 or (doble and k == 0) else t).cuatro(p, [n, n, n, n], tonos[k])
	f.grupo = &"hoja"
	f.m.poner(t.hecha(), hoja)
	f.grupo = &""
	f.m.poner(corte_claro.hecha(), Forja._de(&"pavon", [Color("a4a9ad"), 0.30, 0.6]))


## Redondea la hoja entre un tramo y otro, menos la punta.
static func _suave(tramos: Array) -> Array:
	var lista: Array = []
	for i in tramos.size() - 1:
		var a: Array = tramos[maxi(i - 1, 0)]
		var b: Array = tramos[i]
		var c: Array = tramos[i + 1]
		var d: Array = tramos[mini(i + 2, tramos.size() - 1)]
		for k in 4:
			var e: Array = []
			for q in 5:
				e.append(cubic_interpolate(b[q], c[q], a[q], d[q], k / 4.0) if i > 0 else lerpf(b[q], c[q], k / 4.0))
			lista.append(e)
	lista.append(tramos[-1])
	return lista


## El rebajo que corre por el plano de la hoja.
func _canal(y0: float, y1: float, z: float, ancho: float, x: float) -> void:
	f.grupo = &"hoja"
	f._placa(Vector2((y0 + y1) * 0.5, z), Vector2(absf(y1 - y0), ancho), x, hoja, Color(0.34, 0.34, 0.34))
	f.grupo = &""


## Dientes de sierra en el lomo.
func _sierra(y0: float, y1: float, z: float, paso: float, ancho: float) -> void:
	f.grupo = &"hoja"
	for k in floori((y1 - y0) / paso):
		var y := y0 + k * paso
		f._p([[y, z - 0.0020], [y + paso * 0.94, z - 0.0020], [y + paso * 0.94, z + 0.0004], [y + paso * 0.30, z + 0.0030]], ancho, hoja, 0.0002)
	f.grupo = &""


func _guarda(puntos: Array, ancho: float, bisel := 0.0014) -> void:
	f.grupo = &"hoja"
	f._p(puntos, ancho, hierro, bisel)
	f.grupo = &""


func _hacer(id: StringName) -> void:
	var goma := Forja._de(&"picado", [Color("26282a")])
	var negro := Forja._de(&"plastico", [Color("26282b")])
	var claro := Forja._de(&"pavon", [Color("9a9ea2"), 0.30, 0.6])
	match id:
		&"cuchillo":
			_hoja([[0.004, 0.0165, -0.0150, 0.30, 0.0048], [-0.100, 0.0165, -0.0160, 0.30, 0.0048], [-0.118, 0.0158, -0.0156, 0.30, 0.0047], [-0.138, 0.0100, -0.0130, 0.28, 0.0040], [-0.156, 0.0040, -0.0080, 0.25, 0.0030], [-0.170, -0.0008, -0.0010, 0.2, 0.0006]])
			_canal(-0.004, -0.096, 0.0092, 0.0042, 0.0024)
			_guarda([[-0.0002, 0.0240, 0.002], [0.0060, 0.0225, 0.002], [0.0060, -0.0225, 0.002], [-0.0002, -0.0270, 0.002], [-0.0030, -0.0240, 0.002], [-0.0014, 0.0], [-0.0014, 0.0220, 0.002]], 0.0130)
			f._p([[0.0060, 0.0125, 0.002], [0.0060, -0.0145, 0.002], [0.028, -0.0125, 0.012], [0.060, -0.0155, 0.020], [0.092, -0.0120, 0.010], [0.112, -0.0165, 0.003], [0.112, 0.0140, 0.003], [0.085, 0.0118, 0.02], [0.045, 0.0140, 0.02]], 0.0235, negro, 0.0072)
			for k in 6:
				f._p([[0.022 + k * 0.0140, 0.0122], [0.0275 + k * 0.0140, 0.0122], [0.0275 + k * 0.0140, -0.0128], [0.022 + k * 0.0140, -0.0128]], 0.0244, goma, 0.0050)
			f.grupo = &"hoja"
			f._p([[0.1115, 0.0135, 0.003], [0.1115, -0.0160, 0.003], [0.1200, -0.0140, 0.004], [0.1200, 0.0115, 0.004]], 0.0215, hierro, 0.0040)
			f.grupo = &""
		&"navaja":
			_hoja([[0.002, 0.0100, -0.0092, 0.30, 0.0032], [-0.052, 0.0108, -0.0106, 0.30, 0.0032], [-0.070, 0.0080, -0.0086, 0.28, 0.0028], [-0.082, 0.0040, -0.0040, 0.25, 0.0020], [-0.088, -0.0004, -0.0006, 0.2, 0.0005]])
			f._tornillo(-0.010, 0.0048, 0.0030, 0.0030, negro)
			f._p([[-0.004, 0.0110, 0.003], [-0.004, -0.0105, 0.004], [0.020, -0.0100, 0.010], [0.045, -0.0130, 0.016], [0.080, -0.0100, 0.010], [0.104, -0.0140, 0.006], [0.108, 0.0040, 0.006], [0.085, 0.0110, 0.016], [0.040, 0.0120, 0.02]], 0.0130, negro, 0.0030)
			f._p([[0.012, 0.0075, 0.003], [0.014, -0.0070, 0.003], [0.046, -0.0095, 0.012], [0.082, -0.0070, 0.006], [0.098, -0.0085, 0.004], [0.099, 0.0020, 0.004], [0.080, 0.0078, 0.01], [0.040, 0.0088, 0.012]], 0.0140, goma, 0.0010)
			for p: Vector2 in [Vector2(0.004, 0.001), Vector2(0.100, -0.004)]:
				f._tornillo(p.x, p.y, 0.0030, 0.0070, claro, true)
			f._cinta([[0.106, 0.004], [0.100, 0.0045], [0.055, 0.0035]], 0.0008, 0.0050, claro)
		&"bayoneta":
			_hoja([[0.004, 0.0120, -0.0120, 0.34, 0.0056], [-0.140, 0.0120, -0.0120, 0.34, 0.0056], [-0.165, 0.0085, -0.0100, 0.32, 0.0046], [-0.185, 0.0040, -0.0055, 0.3, 0.0030], [-0.198, 0.0002, -0.0002, 0.2, 0.0006]])
			_canal(-0.006, -0.146, 0.0055, 0.0046, 0.0028)
			_sierra(-0.070, -0.012, 0.0122, 0.0072, 0.0044)
			_guarda([[0.0, 0.0420, 0.004], [0.0070, 0.0420, 0.004], [0.0070, -0.0200, 0.003], [0.0, -0.0230, 0.003]], 0.0150)
			f.grupo = &"hoja"
			f.m.poner(Perfil.aro([[-0.0032, 0.0082], [-0.0032, 0.0122], [0.0032, 0.0122], [0.0032, 0.0082]], 20), hierro, Transform3D(Basis(), Vector3(0, 0.0036, 0.0330)))
			f.grupo = &""
			f._p([[0.0070, 0.0125, 0.002], [0.0070, -0.0125, 0.002], [0.055, -0.0145, 0.03], [0.105, -0.0125, 0.003], [0.105, 0.0125, 0.003], [0.055, 0.0140, 0.03]], 0.0240, Forja._de(&"plastico", [Color("3d4231")]), 0.0070)
			for k in 11:
				f._placa(Vector2(0.018 + k * 0.0076, 0.0), Vector2(0.0024, 0.0190), 0.0122, Forja._de(&"plastico", [Color("3d4231")]), Color(0.26, 0.26, 0.26))
			f.grupo = &"hoja"
			f._p([[0.105, 0.0130, 0.002], [0.105, -0.0130, 0.002], [0.124, -0.0120, 0.004], [0.124, 0.0110, 0.004]], 0.0205, hierro, 0.0030)
			f._placa(Vector2(0.1145, 0.0), Vector2(0.0080, 0.0040), 0.0104, hierro, Color(0.12, 0.12, 0.12))
			f.grupo = &""
		&"machete":
			_hoja([[0.004, 0.0170, -0.0170, 0.62, 0.0034], [-0.080, 0.0180, -0.0200, 0.66, 0.0034], [-0.220, 0.0210, -0.0290, 0.70, 0.0032], [-0.290, 0.0200, -0.0340, 0.70, 0.0030], [-0.330, 0.0130, -0.0300, 0.66, 0.0027], [-0.352, 0.0020, -0.0190, 0.6, 0.0022], [-0.360, -0.0080, -0.0084, 0.5, 0.0008]])
			var pala := Forja._de(&"nogal", [Color("6b3f20"), true])
			f._p([[-0.004, 0.0150, 0.003], [-0.004, -0.0150, 0.003], [0.030, -0.0140, 0.02], [0.070, -0.0170, 0.02], [0.108, -0.0150, 0.01], [0.130, -0.0260, 0.006], [0.138, -0.0120, 0.008], [0.126, 0.0120, 0.012], [0.080, 0.0150, 0.02], [0.040, 0.0135, 0.02]], 0.0240, pala, 0.0075)
			for y: float in [0.018, 0.062, 0.104]:
				f._tornillo(y, -0.001, 0.0034, 0.0123, Forja._de(&"liso", [Color("b8923f"), 0.35, 0.7]))
			f._cinta([[0.124, -0.012], [0.150, -0.020, 0.012], [0.176, 0.004, 0.014], [0.150, 0.016, 0.012], [0.124, -0.006]], 0.0036, 0.0036, Forja._de(&"liso", [Color("3a2c20"), 0.8]))
		&"tanto":
			_hoja([[0.004, 0.0150, -0.0140, 0.36, 0.0050], [-0.128, 0.0150, -0.0145, 0.36, 0.0050], [-0.1285, 0.0150, -0.0144, 0.36, 0.0050], [-0.168, 0.0140, 0.0110, 0.30, 0.0036], [-0.172, 0.0138, 0.0134, 0.3, 0.0008]], false, false)
			_canal(-0.010, -0.110, 0.0090, 0.0022, 0.0025)
			for k in 3:
				f._tornillo(-0.018 - k * 0.013, 0.0015, 0.0024 - k * 0.0004, 0.0026, negro)
			_guarda([[0.0, 0.0195, 0.003], [0.0060, 0.0180, 0.002], [0.0060, -0.0185, 0.002], [0.0, -0.0215, 0.003]], 0.0140)
			f._p([[0.0060, 0.0130, 0.002], [0.0060, -0.0130, 0.002], [0.060, -0.0120, 0.03], [0.120, -0.0150, 0.004], [0.126, 0.0140, 0.004], [0.060, 0.0120, 0.03]], 0.0205, goma, 0.0050)
			# El cordón trenzado: rombos que dejan ver la piel de debajo
			var cordon := Forja._de(&"lona", [Color("3a3c33")])
			for k in 9:
				for g: float in [-0.62, 0.62]:
					f._placa(Vector2(0.0140 + k * 0.0124, 0.0), Vector2(0.0058, 0.0275), 0.0112 + (0.0004 if g > 0.0 else 0.0), cordon, Perfil.BASE, g, [-1.0, 1.0], 0.0016)
		&"daga":
			_hoja([[0.004, 0.0120, -0.0120, 0.5, 0.0060], [-0.060, 0.0118, -0.0118, 0.5, 0.0058], [-0.110, 0.0098, -0.0098, 0.5, 0.0050], [-0.150, 0.0052, -0.0052, 0.5, 0.0034], [-0.172, 0.0003, -0.0003, 0.5, 0.0006]], true)
			_guarda([[-0.0010, 0.0300, 0.004], [0.0060, 0.0270, 0.003], [0.0060, -0.0270, 0.003], [-0.0010, -0.0300, 0.004], [-0.0002, 0.0]], 0.0110, 0.0030)
			f._t([[0.0060, 0.0078], [0.0100, 0.0092], [0.0450, 0.0112], [0.0800, 0.0096], [0.1000, 0.0080], [0.1020, 0.0074]], 0.0, negro, 20, 0.0, Perfil.BASE, 0.92)
			for k in 12:
				f._t([[0.0140 + k * 0.0070, 0.0106 + 0.0014 * sin(PI * k / 11.0)], [0.0170 + k * 0.0070, 0.0106 + 0.0014 * sin(PI * k / 11.0)]], 0.0, goma, 20, 0.0, Perfil.BASE, 0.92)
			f.grupo = &"hoja"
			f._t([[0.1010, 0.0084], [0.1040, 0.0112], [0.1100, 0.0112], [0.1150, 0.0072], [0.1170, 0.0030]], 0.0, hierro, 20)
			f.grupo = &""
		&"garra":
			# Curva hacia el filo, con el aro para el dedo
			var arco: Array = []
			for k in 10:
				var u := k / 9.0
				var a := u * 1.15
				var y := -0.082 * sin(a) / sin(1.15)
				var c := -0.034 * (1.0 - cos(a)) / (1.0 - cos(1.15))
				var medio := lerpf(0.0125, 0.0003, pow(u, 1.7))
				arco.append([y + 0.004 * (1.0 - u), c + medio * 1.05, c - medio * 0.95, 0.34, lerpf(0.0042, 0.0006, pow(u, 2.2))])
			_hoja(arco)
			f._tornillo(-0.006, 0.0060, 0.0026, 0.0024, negro)
			f._p([[0.000, 0.0125, 0.003], [0.000, -0.0125, 0.004], [0.022, -0.0110, 0.010], [0.036, -0.0150, 0.008], [0.050, -0.0128, 0.010], [0.066, -0.0170, 0.008], [0.086, -0.0190, 0.010], [0.092, 0.0020, 0.010], [0.060, 0.0110, 0.03]], 0.0170, negro, 0.0048)
			f._p([[0.010, 0.0085, 0.003], [0.012, -0.0075, 0.003], [0.036, -0.0105, 0.010], [0.076, -0.0125, 0.008], [0.080, 0.0010, 0.008], [0.050, 0.0078, 0.02]], 0.0182, goma, 0.0012)
			f.grupo = &"hoja"
			f.m.poner(Perfil.aro([[-0.0032, 0.0125], [-0.0020, 0.0180], [0.0020, 0.0180], [0.0032, 0.0125]], 24), hierro, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.1030, -0.0090)))
			f.grupo = &""
			for y: float in [0.020, 0.066]:
				f._tornillo(y, -0.002, 0.0026, 0.0094, claro, true)
		&"kukri":
			_hoja([[0.004, 0.0140, -0.0125, 0.44, 0.0058], [-0.040, 0.0150, -0.0110, 0.44, 0.0058], [-0.085, 0.0120, -0.0145, 0.46, 0.0056], [-0.125, 0.0030, -0.0290, 0.50, 0.0054], [-0.165, -0.0080, -0.0440, 0.54, 0.0050], [-0.200, -0.0200, -0.0500, 0.54, 0.0044], [-0.228, -0.0330, -0.0500, 0.5, 0.0034], [-0.246, -0.0455, -0.0460, 0.4, 0.0008]])
			_canal(-0.010, -0.070, 0.0085, 0.0030, 0.0029)
			_guarda([[-0.0004, 0.0165, 0.002], [0.0070, 0.0160, 0.002], [0.0070, -0.0165, 0.002], [-0.0004, -0.0165, 0.002]], 0.0190)
			var pala := Forja._de(&"nogal", [Color("4a2c18"), true])
			f._p([[0.0070, 0.0145, 0.002], [0.0070, -0.0145, 0.002], [0.040, -0.0130, 0.02], [0.066, -0.0165, 0.014], [0.092, -0.0140, 0.012], [0.116, -0.0230, 0.004], [0.121, -0.0060, 0.02], [0.114, 0.0190, 0.004], [0.080, 0.0125, 0.02], [0.040, 0.0135, 0.02]], 0.0250, pala, 0.0080)
			for y: float in [0.028, 0.0660, 0.0900]:
				f._tornillo(y, -0.001, 0.0030, 0.0128, Forja._de(&"liso", [Color("b8923f"), 0.35, 0.7]))
			for y: float in [0.0480, 0.0540]:
				f._placa(Vector2(y, -0.001), Vector2(0.0016, 0.0240), 0.0126, pala, Color(0.24, 0.24, 0.24))
		&"supervivencia":
			_hoja([[0.004, 0.0190, -0.0170, 0.38, 0.0058], [-0.105, 0.0190, -0.0185, 0.38, 0.0058], [-0.132, 0.0165, -0.0172, 0.36, 0.0052], [-0.155, 0.0080, -0.0110, 0.32, 0.0040], [-0.176, 0.0002, -0.0002, 0.2, 0.0006]])
			_sierra(-0.100, -0.014, 0.0192, 0.0086, 0.0046)
			for k in 3:
				f._tornillo(-0.020 - k * 0.017, 0.0040, 0.0032, 0.0030, negro)
			_guarda([[0.0, 0.0310, 0.004], [0.0070, 0.0300, 0.004], [0.0070, -0.0300, 0.004], [0.0, -0.0310, 0.004]], 0.0150)
			var cordon := Forja._de(&"lona", [Color("5a5f3f")])
			f._t([[0.0070, 0.0125], [0.1080, 0.0125]], 0.0, negro, 20)
			for k in 15:
				f._t([[0.0100 + k * 0.0062, 0.0128], [0.0112 + k * 0.0062, 0.0142], [0.0146 + k * 0.0062, 0.0142], [0.0158 + k * 0.0062, 0.0128]], 0.0, cordon, 18)
			f.grupo = &"hoja"
			f._t([[0.1060, 0.0132], [0.1075, 0.0150], [0.1200, 0.0150], [0.1225, 0.0120]], 0.0, hierro, 24)
			for k in 12:
				var a := TAU * k / 12.0
				f.m.poner(Perfil.extruir(PackedVector2Array([Vector2(0.1085, -0.0010), Vector2(0.1190, -0.0010), Vector2(0.1190, 0.0010), Vector2(0.1085, 0.0010)]), 0.0012, 0.0, Perfil.Eje.X, Color(0.2, 0.2, 0.2)), hierro, Transform3D(Basis(Vector3.UP, a), Vector3(cos(a), 0, -sin(a)) * 0.0147))
			f.grupo = &""
		&"filo_bota":
			_hoja([[0.003, 0.0085, -0.0085, 0.5, 0.0040], [-0.050, 0.0088, -0.0088, 0.5, 0.0040], [-0.080, 0.0055, -0.0055, 0.5, 0.0030], [-0.098, 0.0002, -0.0002, 0.5, 0.0005]], true)
			_guarda([[0.0, 0.0135, 0.002], [0.0040, 0.0125, 0.002], [0.0040, -0.0125, 0.002], [0.0, -0.0135, 0.002]], 0.0090)
			f._p([[0.0040, 0.0085, 0.002], [0.0040, -0.0085, 0.002], [0.040, -0.0095, 0.03], [0.078, -0.0110, 0.005], [0.082, 0.0, 0.006], [0.078, 0.0110, 0.005], [0.040, 0.0095, 0.03]], 0.0130, goma, 0.0034)
			for y: float in [0.016, 0.060]:
				f._tornillo(y, 0.0, 0.0024, 0.0068, claro, true)


## La silueta de la hoja, para hacerle la funda: [y más bajo, z del lomo, z del filo].
const TALLA := {&"cuchillo": [-0.170, 0.0165, -0.0160], &"bayoneta": [-0.198, 0.0155, -0.0120], &"machete": [-0.360, 0.0210, -0.0340], &"tanto": [-0.172, 0.0150, -0.0145], &"daga": [-0.172, 0.0120, -0.0120],
	&"garra": [-0.082, 0.0130, -0.0350], &"kukri": [-0.246, 0.0150, -0.0510], &"supervivencia": [-0.176, 0.0220, -0.0185], &"filo_bota": [-0.098, 0.0088, -0.0088], &"navaja": [-0.088, 0.0108, -0.0106]}


static func pintura(acabado: StringName) -> Material:
	var a: Array = ACABADOS.get(acabado, ACABADOS[&"pavonado"])
	return Colores.pavon(a[0], a[1], a[2])


## Envainado: la funda de plástico duro con sus remaches y la correa que sujeta el mango.
static func funda(id: StringName) -> Node3D:
	var f := Forja.new()
	var t: Array = TALLA[id]
	var negro := Forja._de(&"plastico", [Color("26292c")])
	var correa := Forja._de(&"lona", [Color("33342b")])
	var a: float = t[1] + 0.006
	var b: float = t[2] - 0.006
	var fin: float = t[0] - 0.010
	if id == &"kukri":
		f._p([[-0.002, 0.019, 0.003], [-0.002, -0.018, 0.003], [-0.080, -0.021, 0.02], [-0.150, -0.046, 0.02], [-0.210, -0.056, 0.015], [-0.256, -0.050, 0.006], [-0.235, -0.027, 0.02], [-0.170, -0.002, 0.02], [-0.090, 0.018, 0.02]], 0.0145, negro, 0.0044)
	elif id == &"garra":
		f._p([[-0.002, 0.018, 0.003], [-0.002, -0.018, 0.003], [-0.040, -0.026, 0.02], [-0.086, -0.044, 0.006], [-0.088, -0.026, 0.01], [-0.050, 0.010, 0.02]], 0.0135, negro, 0.0044)
	else:
		f._p([[-0.002, a + 0.002, 0.003], [-0.002, b - 0.002, 0.003], [-0.020, b, 0.01], [fin + 0.040, b + 0.002, 0.02], [fin, (a + b) * 0.5 - 0.005, 0.005], [fin, (a + b) * 0.5 + 0.005, 0.005], [fin + 0.040, a - 0.002, 0.02], [-0.020, a, 0.01]], 0.0145, negro, 0.0044)
		for k in 3:
			var y := lerpf(-0.022, fin + 0.045, k / 2.0)
			for z: float in [a - 0.0045, b + 0.0045]:
				f._tornillo(y, z, 0.0022, 0.0066, Forja._de(&"pavon", [Color("6d7175"), 0.4, 0.5]))
	f._p([[0.022, 0.020, 0.004], [0.022, -0.020, 0.004], [0.040, -0.020, 0.004], [0.040, 0.020, 0.004]], 0.0290, correa, 0.0080)
	var nodo := Node3D.new()
	for g: StringName in f._moldes:
		(f._moldes[g] as Molde).en(nodo)
	return nodo
