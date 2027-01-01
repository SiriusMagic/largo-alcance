class_name Puestos
extends RefCounted
## Lo que hay construido en cada puesto del territorio abierto, además de las casas: sacos, tanques, antena, murallas, tiendas y fogatas.
## Está siempre cargado, porque se ve y se le tira desde lejos. Cada puesto son pocas llamadas de dibujo: una por material.

var mundo: Mundo
var _m := Molde.new()
var _c := Vector2.ZERO


static func levantar(m: Mundo) -> void:
	for s: Array in Abierto.SITIOS:
		var p := Puestos.new()
		p.mundo = m
		p._c = s[2]
		p.call(StringName("_" + String(s[0])))
		var nodo := Node3D.new()
		nodo.name = "Puesto_" + String(s[0])
		m.add_child(nodo)
		p._m.en(nodo)


func _lugar(corrido: Vector2, giro := 0.0, sube := 0.0) -> Transform3D:
	var p := _c + corrido
	return Transform3D(Basis(Vector3.UP, giro), Vector3(p.x, mundo.altura(p.x, p.y) + sube, p.y))


func _pon(medida: Vector3, material: Material, t: Transform3D, redondo := 9.0) -> void:
	_m.poner(Molde.bloque(medida, redondo), material, t)


func _choca(medida: Vector3, t: Transform3D, tipo := &"madera") -> void:
	var forma := CollisionShape3D.new()
	forma.set_meta(&"tipo", tipo)
	var caja := BoxShape3D.new()
	caja.size = medida
	forma.shape = caja
	forma.transform = t
	mundo._cuerpo.add_child(forma)


func _tapa(corrido: Vector2, radio: float) -> void:
	mundo.guaridas.append(Vector3(_c.x + corrido.x, _c.y + corrido.y, radio))


## Tres hiladas de sacos: 3,2 m de largo y 0,9 de alto.
func _sacos(corrido: Vector2, giro: float) -> void:
	var t := _lugar(corrido, giro, -0.06)
	var tela := Colores.tela(Color("9a8a66"))
	for fila in 3:
		for i in 5 - fila % 2:
			_m.poner(Molde.tubo([[-0.33, 0.06, 0.06], [-0.24, 0.13, 0.20], [0.24, 0.13, 0.20], [0.33, 0.06, 0.06]], 2.6, 8), tela, t * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3((i - 2.0) * 0.62 + 0.3 * (fila % 2), 0.14 + fila * 0.25, 0)))
	_choca(Vector3(3.2, 0.9, 0.5), t * Transform3D(Basis(), Vector3(0, 0.42, 0)), &"saco")
	_tapa(corrido, 1.0)
	mundo._sombra(_c.x + corrido.x, _c.y + corrido.y, 1.6, 0.8)


func _cajas(corrido: Vector2, giro: float, cuantas := 3) -> void:
	for i in cuantas:
		var t := _lugar(corrido + Vector2(1.15 * i, 0.25 * (i % 2)).rotated(-giro), giro + 0.12 * sin(i * 5.0))
		var medida := Vector3(1.0, 0.62 + 0.2 * (i % 2), 0.70)
		_pon(medida, Colores.liso(Color("57604a") if i % 3 else Color("7a5a38"), 0.8), t * Transform3D(Basis(), Vector3(0, medida.y * 0.5, 0)), 12.0)
		_choca(medida, t * Transform3D(Basis(), Vector3(0, medida.y * 0.5, 0)))
	mundo._sombra(_c.x + corrido.x + 1.0, _c.y + corrido.y, 1.7, 0.8)


func _muro(a: Vector2, b: Vector2, alto: float, grueso := 0.55, tono := 0.5) -> void:
	# A tramos, para que siga la cuesta
	var n := maxi(1, ceili(a.distance_to(b) / 5.0))
	for k in n:
		var p := a.lerp(b, (k + 0.5) / n)
		var va := (b - a).normalized()
		var bajo := INF
		var cima := -INF
		for f: float in [-0.5, 0.5]:
			var q := _c + p + va * f * a.distance_to(b) / n
			bajo = minf(bajo, mundo.altura(q.x, q.y))
			cima = maxf(cima, mundo.altura(q.x, q.y))
		var medida := Vector3(a.distance_to(b) / n + 0.06, cima - bajo + alto + 0.8 + 0.25 * sin(k * 2.3 + a.x), grueso)
		var t := Transform3D(Basis(Vector3.UP, atan2(-va.y, va.x)), Vector3(_c.x + p.x, bajo - 0.8 + medida.y * 0.5, _c.y + p.y))
		var caja := BoxMesh.new()
		caja.size = medida
		_m.poner(caja, Colores.adobe(tono), t)
		_choca(medida, t, &"adobe")
		mundo._sombra(_c.x + p.x, _c.y + p.y, 2.6, alto)


func _toldo(corrido: Vector2, giro: float, color: Color, medida := Vector3(5.2, 2.3, 3.6)) -> void:
	var t := _lugar(corrido, giro)
	var tela := Colores.tela(color)
	for lado: float in [-1.0, 1.0]:
		var ancho := medida.z * 0.62
		_pon(Vector3(medida.x, 0.05, ancho), tela, t * Transform3D(Basis(Vector3.RIGHT, lado * 0.62), Vector3(0, medida.y - 0.42, lado * medida.z * 0.24)), 5.0)
		_pon(Vector3(medida.x, medida.y * 0.55, 0.05), tela, t * Transform3D(Basis(Vector3.RIGHT, lado * 0.12), Vector3(0, medida.y * 0.28, lado * medida.z * 0.50)), 5.0)
		for z: float in [-1.0, 1.0]:
			var palo := Molde.barra(Vector3(lado * medida.x * 0.5, 0, z * medida.z * 0.02), Vector3(lado * medida.x * 0.5, medida.y + 0.1, 0), 0.05, 0.04, 6)
			_m.poner(palo[0], Colores.madera(), t * (palo[1] as Transform3D))
	_pon(Vector3(0.05, medida.y * 0.8, medida.z * 0.8), tela, t * Transform3D(Basis(), Vector3(-medida.x * 0.5, medida.y * 0.4, 0)), 5.0)
	_choca(Vector3(medida.x, medida.y * 0.8, 0.12), t * Transform3D(Basis(), Vector3(0, medida.y * 0.4, medida.z * 0.5)), &"tela")
	_choca(Vector3(medida.x, medida.y * 0.8, 0.12), t * Transform3D(Basis(), Vector3(0, medida.y * 0.4, -medida.z * 0.5)), &"tela")
	mundo._sombra(_c.x + corrido.x, _c.y + corrido.y, medida.x * 0.5, 1.8)


func _tanque(corrido: Vector2, giro: float) -> void:
	var t := _lugar(corrido, giro)
	var chapa := Colores.liso(Color("b8b2a2"), 0.55, 0.2)
	_m.poner(Molde.tubo([[-3.6, 0.6, 0.6], [-3.4, 1.30, 1.30], [3.4, 1.30, 1.30], [3.6, 0.6, 0.6]], 2.0, 16), chapa, t * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 2.05, 0)))
	_m.poner(Molde.tubo([[-0.35, 1.32, 1.32], [0.35, 1.32, 1.32]], 2.0, 16), Colores.liso(Color("a33b28"), 0.6), t * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 2.05, 0)))
	for x: float in [-2.2, 2.2]:
		_pon(Vector3(0.5, 1.2, 2.0), Colores.liso(Color("8e8a80"), 0.9), t * Transform3D(Basis(), Vector3(x, 0.4, 0)))
	_choca(Vector3(7.2, 2.6, 2.6), t * Transform3D(Basis(), Vector3(0, 2.05, 0)), &"metal")
	_choca(Vector3(5.0, 1.2, 2.0), t * Transform3D(Basis(), Vector3(0, 0.4, 0)), &"hormigon")
	mundo._sombra(_c.x + corrido.x, _c.y + corrido.y, 3.0, 2.8)


## Torre de celosía. `alto` en metros.
func _mastil(corrido: Vector2, alto: float) -> void:
	var t := _lugar(corrido)
	var hierro := Colores.metal()
	var pisos := roundi(alto / 3.0)
	for k in 3:
		var a := TAU * k / 3.0
		var b := TAU * (k + 1) / 3.0
		var pie := Vector3(cos(a), 0, sin(a)) * 1.5
		var otro := Vector3(cos(b), 0, sin(b)) * 1.5
		var barra := Molde.barra(pie, pie * 0.16 + Vector3(0, alto, 0), 0.07, 0.045, 5)
		_m.poner(barra[0], hierro, t * (barra[1] as Transform3D))
		for y in pisos:
			var f := float(y) / pisos
			var g := (y + 1.0) / pisos
			var cruz := Molde.barra(pie * lerpf(1.0, 0.16, f) + Vector3(0, alto * f, 0), otro * lerpf(1.0, 0.16, g) + Vector3(0, alto * g, 0), 0.028, 0.028, 4)
			_m.poner(cruz[0], hierro, t * (cruz[1] as Transform3D))
	_m.poner(Molde.tubo([[0.0, 0.03, 0.03], [3.4, 0.012, 0.012]], 2.0, 5), hierro, t * Transform3D(Basis(), Vector3(0, alto, 0)))
	_choca(Vector3(0.6, alto, 0.6), t * Transform3D(Basis(), Vector3(0, alto * 0.5, 0)), &"metal")
	mundo._sombra(_c.x + corrido.x, _c.y + corrido.y, 1.5, 9.0)


## Torre de vigía de palos, con techo y baranda. Nadie sube: es para cubrirse y para orientarse.
func _vigia(corrido: Vector2, giro: float) -> void:
	var t := _lugar(corrido, giro)
	var palo := Colores.madera()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var pata := Molde.barra(Vector3(x * 1.5, -0.2, z * 1.5), Vector3(x * 1.15, 7.4, z * 1.15), 0.10, 0.08, 6)
			_m.poner(pata[0], palo, t * (pata[1] as Transform3D))
	_pon(Vector3(2.9, 0.12, 2.9), palo, t * Transform3D(Basis(), Vector3(0, 5.0, 0)))
	for k in 4:
		_pon(Vector3(2.8, 0.85, 0.06), palo, t * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 5.5, 1.35)))
	_pon(Vector3(3.5, 0.10, 3.5), Colores.liso(Color("6f6a5c"), 0.7, 0.2), t * Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, 7.45, 0)))
	_choca(Vector3(2.9, 1.0, 2.9), t * Transform3D(Basis(), Vector3(0, 5.4, 0)))
	mundo._sombra(_c.x + corrido.x, _c.y + corrido.y, 1.8, 7.0)


func _fuego(corrido: Vector2) -> void:
	var p := _c + corrido
	var luz := mundo.fogata(p)
	luz.omni_range = 15.0                     # hay diez: cada una alumbra solo su rincón
	luz.light_energy = 3.0
	mundo.fuegos.append(Vector3(p.x, mundo.altura(p.x, p.y), p.y))


func _barriles(corrido: Vector2, cuantos: int, color := Color("4c5a63")) -> void:
	for i in cuantos:
		var q := corrido + Vector2(0.72 * (i % 3), 0.70 * (i / 3)) + Vector2(sin(i * 3.0), cos(i * 2.0)) * 0.08
		var t := _lugar(q)
		_m.poner(Molde.tubo([[0.0, 0.29, 0.29], [0.30, 0.30, 0.30], [0.60, 0.30, 0.30], [0.88, 0.29, 0.29]], 2.0, 12), Colores.liso(color if i % 4 else Color("a33b28"), 0.6, 0.2), t)
	_choca(Vector3(0.72 * mini(cuantos, 3), 0.9, 0.70 * ceili(cuantos / 3.0)), _lugar(corrido + Vector2(0.7, 0.35), 0.0, 0.45), &"metal")
	mundo._sombra(_c.x + corrido.x + 0.6, _c.y + corrido.y + 0.3, 1.2, 0.9)


# --- Cada puesto --------------------------------------------------------------------------------------

func _reten() -> void:
	_sacos(Vector2(9, 11), 0.6)
	_sacos(Vector2(-7, 15), -0.4)
	_sacos(Vector2(16, -8), 1.4)
	_vigia(Vector2(20, 14), 0.3)
	_cajas(Vector2(-22, -2), 0.2)
	_barriles(Vector2(4, -20), 5)
	_toldo(Vector2(24, -18), 0.8, Color("7d7458"))
	_fuego(Vector2(-3, -9))


func _aldea() -> void:
	_muro(Vector2(-88, 48), Vector2(-60, 56), 1.7)
	_muro(Vector2(52, 48), Vector2(60, 72), 1.7)
	_muro(Vector2(-10, -48), Vector2(12, -54), 1.6)
	_muro(Vector2(60, -10), Vector2(62, -34), 1.8)
	_toldo(Vector2(-14, 14), 0.4, Color("8a5a3c"))
	_toldo(Vector2(-22, 26), 0.2, Color("6a7050"))
	_cajas(Vector2(24, 20), 0.9)
	_cajas(Vector2(-58, 16), -0.4, 2)
	_barriles(Vector2(34, -12), 4)
	_sacos(Vector2(-84, -26), 1.3)
	_sacos(Vector2(82, 40), -1.1)
	_fuego(Vector2(-4, 34))


func _deposito() -> void:
	for k in 3:
		_tanque(Vector2(11 + (k % 2) * 3.0, -26 + k * 11.0), 0.15)
	_muro(Vector2(9, -42), Vector2(34, -40), 2.0)
	_muro(Vector2(34, -40), Vector2(42, -2), 2.0)
	_barriles(Vector2(-14, -18), 9)
	_barriles(Vector2(-12, -8), 7)
	_vigia(Vector2(-34, -22), 0.1)
	_sacos(Vector2(-40, 32), 0.9)
	_sacos(Vector2(28, 28), -0.5)
	_cajas(Vector2(14, 24), 0.3)


func _antena() -> void:
	_mastil(Vector2(-2, -4), 30.0)
	_cajas(Vector2(6, -14), 0.4)
	_sacos(Vector2(-18, 14), 0.8)
	_sacos(Vector2(22, -12), 1.7)
	_sacos(Vector2(-8, -24), 0.1)
	_barriles(Vector2(-14, 0), 3)
	_fuego(Vector2(-6, 18))


func _cantera() -> void:
	var piedra := Colores.roca()
	for k in 9:
		var a := -1.9 + k * 0.42
		var p := Vector2(cos(a), sin(a)) * (30.0 + 5.0 * (k % 3))
		if p.distance_to(Vector2(-34, 24)) < 14.0:
			continue
		var medida := Vector3(5.0 + k % 3, 2.2 + 0.9 * (k % 4), 3.4)
		var t := _lugar(p, a, medida.y * 0.32)
		_pon(medida, piedra, t, 3.2)
		_choca(medida * 0.88, t, &"roca")
		_tapa(p, 2.6)
		mundo._sombra(_c.x + p.x, _c.y + p.y, 3.0, medida.y)
	_toldo(Vector2(-10, -20), -0.3, Color("7d7458"))
	_barriles(Vector2(-22, 6), 6)
	_cajas(Vector2(8, 10), 1.1)
	_sacos(Vector2(-6, 34), 0.2)


func _fuerte() -> void:
	# Cuatro muros gruesos, con una entrada al este y otra junto al torreón del suroeste, y un torreón en cada esquina
	var r := 27.0
	for tramo: Array in [[Vector2(-r, -r), Vector2(r, -r)], [Vector2(-r, r), Vector2(r, r)], [Vector2(-r, -r), Vector2(-r, 13)], [Vector2(r, -r), Vector2(r, -6)], [Vector2(r, 7), Vector2(r, r)]]:
		_muro(tramo[0], tramo[1], 3.6, 1.1, 0.8)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var t := _lugar(Vector2(x, z) * r, 0.0, -1.0)
			_m.poner(Molde.tubo([[0.0, 3.5, 3.5], [6.6, 3.0, 3.0], [6.7, 3.3, 3.3], [7.6, 3.3, 3.3]], 2.0, 14), Colores.adobe(0.5), t)
			_choca(Vector3(5.0, 7.6, 5.0), t * Transform3D(Basis(), Vector3(0, 3.8, 0)), &"adobe")
			mundo._sombra(_c.x + x * r, _c.y + z * r, 3.2, 6.5)
	_toldo(Vector2(-13, -14), 0.0, Color("6a7050"))
	_toldo(Vector2(13, -15), 0.1, Color("8a5a3c"))
	_cajas(Vector2(12, 6), 0.7, 4)
	_barriles(Vector2(-18, 8), 6)
	_sacos(Vector2(38, -8), 1.5)
	_sacos(Vector2(-38, 12), 1.3)
	_fuego(Vector2(-2, -4))


func _molino() -> void:
	var t := _lugar(Vector2(-8, -6), 0.3, -0.8)
	_m.poner(Molde.tubo([[0.0, 3.6, 3.6], [8.6, 2.6, 2.6], [8.7, 2.9, 2.9], [9.0, 2.9, 2.9], [11.0, 0.2, 0.2]], 2.0, 16), Colores.adobe(0.2), t)
	_choca(Vector3(5.4, 9.0, 5.4), t * Transform3D(Basis(), Vector3(0, 4.5, 0)), &"adobe")
	for k in 4:
		var aspa := Basis(Vector3.BACK, k * PI * 0.5 + 0.35)
		_pon(Vector3(0.14, 5.6, 0.10), Colores.madera(), t * Transform3D(aspa, Vector3(0, 7.6, 3.2)) * Transform3D(Basis(), Vector3(0, 2.8, 0)))
		_pon(Vector3(1.1, 4.2, 0.04), Colores.tela(Color("b9ab8c")), t * Transform3D(aspa, Vector3(0, 7.6, 3.2)) * Transform3D(Basis(), Vector3(0.55, 3.3, 0)), 5.0)
	mundo._sombra(_c.x - 8.0, _c.y - 6.0, 3.6, 9.0)
	_muro(Vector2(-34, 2), Vector2(-20, 14), 1.3)
	_cajas(Vector2(6, -14), 0.2)
	_sacos(Vector2(24, -8), 1.2)
	_fuego(Vector2(2, 4))


func _huertos() -> void:
	_muro(Vector2(-60, -52), Vector2(8, -62), 1.4)
	_muro(Vector2(52, -30), Vector2(60, 34), 1.4)
	_muro(Vector2(-56, 50), Vector2(20, 60), 1.4)
	_cajas(Vector2(14, -36), 0.3, 4)
	_toldo(Vector2(0, -40), 0.2, Color("8a5a3c"))
	_sacos(Vector2(-4, 6), 0.7)
	_fuego(Vector2(6, 2))


func _caserio() -> void:
	_muro(Vector2(-44, 0), Vector2(-40, 30), 1.7)
	_muro(Vector2(20, 46), Vector2(46, 32), 1.7)
	_muro(Vector2(-18, -44), Vector2(-34, -22), 1.6)
	_toldo(Vector2(6, 8), 0.5, Color("6a7050"))
	_cajas(Vector2(-6, 22), 0.1)
	_barriles(Vector2(38, -8), 4)
	_sacos(Vector2(-42, -12), 1.2)
	_sacos(Vector2(16, -42), 0.2)
	_vigia(Vector2(48, 40), 0.6)
	_fuego(Vector2(0, -6))


func _campamento() -> void:
	for k in 6:
		var a := TAU * k / 6.0 + 0.4
		_toldo(Vector2(cos(a), sin(a)) * 19.0, -a + PI * 0.5, [Color("7d7458"), Color("6a7050"), Color("8a7a5c")][k % 3])
	_cajas(Vector2(-3, 8), 0.3, 4)
	_cajas(Vector2(6, -8), 1.2, 2)
	_barriles(Vector2(10, 5), 3)
	for k in 5:
		var a := TAU * k / 5.0
		_sacos(Vector2(cos(a), sin(a)) * 36.0, -a + PI * 0.5)
	_vigia(Vector2(-26, 26), 0.5)
	_fuego(Vector2(0, 0))
