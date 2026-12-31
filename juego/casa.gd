class_name Casa
extends Node3D
## Una casa en la que se entra: cuatro muros, puerta que se abre, ventanas y muebles que guardan cosas.
## El frente mira hacia +Z. El piso es el del terreno.

const MEDIDA := Vector3(7.6, 2.75, 5.8)
const GROSOR := 0.28
const PUERTA := Vector2(1.7, 1.15)      ## centro en x y ancho
const ALTO_PUERTA := 2.1
## Cada mueble: dónde va, hacia dónde mira y su medida para chocar.
const MUEBLES := {
	&"cajones": [Vector3(-3.05, 0, -0.4), PI * 0.5, Vector3(1.1, 0.95, 0.5)],
	&"armario": [Vector3(-2.6, 0, -2.3), 0.0, Vector3(1.2, 1.95, 0.55)],
	&"cama": [Vector3(2.7, 0, -1.55), 0.0, Vector3(1.05, 0.5, 2.0)],
	&"despensa": [Vector3(0.3, 0, -2.35), 0.0, Vector3(1.5, 1.7, 0.42)],
	&"cajon_municion": [Vector3(-2.9, 0, 1.75), 0.35, Vector3(0.95, 0.45, 0.55)]}

var de_madera := false                  ## cabaña de la selva
var de_tejas := false                   ## casa de campo: muros encalados y techo de tejas
var hecha_de := &""                     ## de qué son los muros, si no son de adobe ni de madera
var nevada := false                     ## con un palmo de nieve en el techo
var semilla := 1
var lleva: Array[StringName] = [&"cajones", &"cama", &"despensa"]
var con_gas := true
var llave := &""                        ## la que hace falta, si está cerrada
var abierta := false
var mundo: Mundo
var _hoja := Node3D.new()
var _choque_puerta := CollisionShape3D.new()
var _muros := Muralla.new()
var _molde := Molde.new()


func _ready() -> void:
	add_child(_muros)
	var muro: Material = Colores.madera() if de_madera else (Colores.liso(Color("d9cdb4"), 0.95) if de_tejas else Colores.adobe(fposmod(semilla * 0.37, 1.0)))
	var palo := Colores.madera()
	var w := MEDIDA.x * 0.5
	var f := MEDIDA.z * 0.5
	var h := MEDIDA.y
	var g := GROSOR
	# Frente: ventana a la izquierda y puerta a la derecha
	var p0 := PUERTA.x - PUERTA.y * 0.5
	var p1 := PUERTA.x + PUERTA.y * 0.5
	_muro(Vector3(-w, -1.4, f - g), Vector3(-2.1, h, f), muro)
	_muro(Vector3(-2.1, -1.4, f - g), Vector3(-0.9, 1.05, f), muro)
	_muro(Vector3(-2.1, 1.85, f - g), Vector3(-0.9, h, f), muro)
	_muro(Vector3(-0.9, -1.4, f - g), Vector3(p0, h, f), muro)
	_muro(Vector3(p0, ALTO_PUERTA, f - g), Vector3(p1, h, f), muro)
	_muro(Vector3(p1, -1.4, f - g), Vector3(w, h, f), muro)
	# Fondo con una ventana chica, y los costados
	_muro(Vector3(-w, -1.4, -f), Vector3(1.0, h, -f + g), muro)
	_muro(Vector3(1.0, -1.4, -f), Vector3(1.9, 1.25, -f + g), muro)
	_muro(Vector3(1.0, 1.9, -f), Vector3(1.9, h, -f + g), muro)
	_muro(Vector3(1.9, -1.4, -f), Vector3(w, h, -f + g), muro)
	_muro(Vector3(-w, -1.4, -f), Vector3(-w + g, h, f), muro)
	_muro(Vector3(w - g, -1.4, -f), Vector3(w, h, f), muro)
	if de_madera or de_tejas:
		_techo_de_palma(w, f, h)
	else:
		_muro(Vector3(-w - 0.1, h, -f - 0.1), Vector3(w + 0.1, h + 0.28, f + 0.1), muro, &"adobe", true)
		for lado: float in [-1.0, 1.0]:
			_bloque(Vector3(MEDIDA.x + 0.3, 0.42, 0.34), Vector3(0, h + 0.44, lado * (f - 0.05)), muro)
			_bloque(Vector3(0.34, 0.42, MEDIDA.z), Vector3(lado * (w - 0.05), h + 0.44, 0), muro)
	for i in 6:
		var x := lerpf(-w + 0.6, w - 0.6, i / 5.0)
		_bloque(Vector3(0.16, 0.16, MEDIDA.z + 0.9), Vector3(x, h - 0.10, 0.1), palo)
	# Marcos
	for hueco: Array in [[PUERTA.x, 0.0, PUERTA.y, ALTO_PUERTA, f], [-1.5, 1.05, 1.2, 0.8, f], [1.45, 1.25, 0.9, 0.65, -f]]:
		var z: float = hueco[4]
		for lado: float in [-1.0, 1.0]:
			_bloque(Vector3(0.11, hueco[3], g + 0.12), Vector3(hueco[0] + lado * (hueco[2] as float) * 0.5, hueco[1] + (hueco[3] as float) * 0.5, z - signf(z) * g * 0.5), palo)
		_bloque(Vector3((hueco[2] as float) + 0.34, 0.14, g + 0.14), Vector3(hueco[0], hueco[1] + hueco[3], z - signf(z) * g * 0.5), palo)
	# Una estera en el piso
	_molde.poner(Molde.bloque(Vector3(2.4, 0.03, 1.7), 9.0), Colores.tela(Color("6d3a30")), Transform3D(Basis(Vector3.UP, 0.08), Vector3(0.1, _piso(0.1, 0.2) + 0.03, 0.2)))
	for cual in lleva:
		_mueble(cual)
	if con_gas:
		_gas(Vector3(1.55, 0, -2.3))
	_molde.en(self)
	_muros.dibujar()
	_puerta(p0, f - g * 0.5)


func _piso(x: float, z: float) -> float:
	var p := position + basis * Vector3(x, 0, z)
	return mundo.altura(p.x, p.z) - position.y


func _bloque(medida: Vector3, lugar: Vector3, material: Material) -> void:
	var caja := BoxMesh.new()
	caja.size = medida
	_molde.poner(caja, material, Transform3D(Basis(), lugar))


## Un muro de verdad: deja huecos y se rompe. `firme`: se agujerea, pero no se cae.
func _muro(a: Vector3, b: Vector3, material: Material, tipo := &"", firme := false, relleno: Material = null) -> void:
	var de: StringName = tipo if tipo != &"" else (hecha_de if hecha_de != &"" else (&"madera" if de_madera else &"adobe"))
	_muros.muro(a, b, material, de, firme, relleno if relleno != null else (Colores.liso(Color("6e4f35"), 0.95) if de == &"madera" else Colores.adobe(1.0)))


func _chocar(medida: Vector3, lugar: Transform3D, tipo := &"madera") -> void:
	_muros.bulto(medida, lugar, tipo)


## Dos aguas de palma seca.
func _techo_de_palma(w: float, f: float, h: float) -> void:
	var palma: Material = Colores.liso(Color("a5573a"), 0.9) if de_tejas else (Colores.tela(Color("8a7a4c"), 2.0) if not nevada else Colores.madera())
	for lado: float in [-1.0, 1.0]:
		var giro := Basis(Vector3.RIGHT, lado * 0.50)
		var lugar := Transform3D(giro, Vector3(0, h + 0.75, lado * (f * 0.5 + 0.25)))
		var caja := BoxMesh.new()
		caja.size = Vector3(MEDIDA.x + 1.3, 0.20, f * 1.14 + 1.0)
		_molde.poner(caja, palma, lugar)
		_chocar(caja.size, lugar)
		if nevada:
			# Nieve gruesa sobre las tablas, con un alero que asoma
			_molde.poner(Molde.bloque(Vector3(MEDIDA.x + 1.5, 0.26, f * 1.14 + 1.05), 5.0), Colores.liso(Color("dfe7ef"), 0.95), lugar * Transform3D(Basis(), Vector3(0, 0.20, 0)))
			continue
		for k in 5:
			var tira := BoxMesh.new()
			tira.size = Vector3(MEDIDA.x + 1.4, 0.07, 0.30)
			_molde.poner(tira, Colores.liso(Color("8c452d"), 0.9) if de_tejas else Colores.tela(Color("6f6139"), 2.0), lugar * Transform3D(Basis(), Vector3(0, 0.12, lerpf(-1.6, 1.6, k / 4.0))))
	for x: float in [-w + 0.15, w - 0.15]:
		_muro(Vector3(x - 0.10, h, -1.6), Vector3(x + 0.10, h + 0.75, 1.6), Colores.madera(), &"madera", true)


func _puerta(x: float, z: float) -> void:
	_hoja.position = Vector3(x + 0.05, _piso(x, z) + 0.02, z)
	add_child(_hoja)
	var m := Molde.new()
	var palo := Colores.liso(Color("5a4630"), 0.85)
	for k in 4:
		var tabla := BoxMesh.new()
		tabla.size = Vector3(0.25, ALTO_PUERTA - 0.06, 0.05)
		m.poner(tabla, palo, Transform3D(Basis(), Vector3(0.14 + k * 0.262, ALTO_PUERTA * 0.5, 0)))
	for y: float in [0.4, 1.7]:
		var liston := BoxMesh.new()
		liston.size = Vector3(1.0, 0.12, 0.09)
		m.poner(liston, Colores.madera(), Transform3D(Basis(), Vector3(0.53, y, 0)))
	m.poner(Molde.bola(0.035, 0.035, 0.05), Colores.metal(), Transform3D(Basis(), Vector3(0.95, 1.02, 0.05)))
	m.en(_hoja)
	var caja := BoxShape3D.new()
	caja.size = Vector3(PUERTA.y, ALTO_PUERTA + 1.0, 0.14)
	_choque_puerta.shape = caja
	_choque_puerta.position = Vector3(PUERTA.x, ALTO_PUERTA * 0.5, z)
	_choque_puerta.set_meta(&"tipo", &"madera")
	_muros.puertas_de = _choque_puerta
	_muros.add_child(_choque_puerta)


func puerta() -> Vector3:
	return to_global(Vector3(PUERTA.x, 1.0, MEDIDA.z * 0.5))


func mover_puerta(abrir: bool, rapido: bool) -> void:
	abierta = abrir
	_choque_puerta.set_deferred(&"disabled", abrir)
	if Rotura.viva != null:
		Rotura.viva.borrar(_muros, -2)         # los huecos de la hoja no se quedan en el aire
	create_tween().tween_property(_hoja, "rotation:y", 1.75 if abrir else 0.0, 0.25 if rapido else 1.1).set_trans(Tween.TRANS_QUAD)


## Verdadero si ese punto está bajo su techo.
func adentro(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < MEDIDA.x * 0.5 and absf(l.z) < MEDIDA.z * 0.5 and l.y < MEDIDA.y + 0.4


func lugar_de(cual: StringName) -> Vector3:
	return to_global((MUEBLES[cual][0] as Vector3) + Vector3(0, 0.4, 0))


func _mueble(cual: StringName) -> void:
	var d: Array = MUEBLES[cual]
	var medida: Vector3 = d[2]
	var lugar: Vector3 = d[0]
	lugar.y = _piso(lugar.x, lugar.z)
	var t := Transform3D(Basis(Vector3.UP, d[1]), lugar)
	_chocar(medida, t * Transform3D(Basis(), Vector3(0, medida.y * 0.5, 0)))
	var m := _molde
	var claro := Colores.liso(Color("7b5a38"), 0.8)
	var oscuro := Colores.madera()
	var negro := Colores.metal()
	var p := func(malla: Mesh, material: Material, donde: Vector3, giro := Basis()) -> void: m.poner(malla, material, t * Transform3D(giro, donde))
	match cual:
		&"cajones":
			p.call(Molde.bloque(medida, 12.0), claro, Vector3(0, medida.y * 0.5, 0))
			for k in 3:
				p.call(Molde.bloque(Vector3(0.96, 0.24, 0.04), 12.0), oscuro, Vector3(0, 0.20 + k * 0.28, 0.26))
				p.call(Molde.bola(0.025, 0.025, 0.03), negro, Vector3(0, 0.20 + k * 0.28, 0.295))
			p.call(Molde.tubo([[0, 0.06, 0.06], [0.10, 0.08, 0.08], [0.24, 0.035, 0.035], [0.26, 0.045, 0.045]], 2.0, 14), Colores.liso(Color("7c3b2c"), 0.6), Vector3(0.3, medida.y, 0))
		&"armario":
			p.call(Molde.bloque(medida, 12.0), oscuro, Vector3(0, medida.y * 0.5, 0))
			for x: float in [-0.29, 0.29]:
				p.call(Molde.bloque(Vector3(0.54, 1.75, 0.04), 12.0), claro, Vector3(x, 0.98, 0.28))
				p.call(Molde.bola(0.025, 0.05, 0.03), negro, Vector3(x * 0.25, 1.0, 0.31))
		&"cama":
			p.call(Molde.bloque(Vector3(1.0, 0.18, 1.95), 10.0), oscuro, Vector3(0, 0.20, 0))
			p.call(Molde.bloque(Vector3(0.96, 0.20, 1.88), 5.0), Colores.tela(Color("b9ab8c")), Vector3(0, 0.38, 0))
			p.call(Molde.bloque(Vector3(1.02, 0.12, 1.15), 5.0), Colores.tela(Color("5a6a4c") if de_madera else Color("7a3f32")), Vector3(0, 0.46, 0.38))
			p.call(Molde.bloque(Vector3(0.62, 0.13, 0.34), 3.5), Colores.tela(Color("d8cfb8")), Vector3(0, 0.53, -0.72))
		&"despensa":
			for y: float in [0.25, 0.75, 1.25, 1.66]:
				p.call(Molde.bloque(Vector3(1.5, 0.05, 0.42), 14.0), oscuro, Vector3(0, y, 0))
			for x: float in [-0.72, 0.72]:
				p.call(Molde.bloque(Vector3(0.06, 1.7, 0.42), 14.0), oscuro, Vector3(x, 0.85, 0))
			var tonos: Array = [Color("a9adb0"), Color("7c3b2c"), Color("5d6b3a"), Color("c9a045"), Color("3f5f74")]
			for k in 11:
				var y: float = [0.28, 0.78, 1.28][k % 3]
				p.call(Molde.tubo([[0, 0.055, 0.055], [0.17 + 0.03 * (k % 4), 0.055, 0.055], [0.20 + 0.03 * (k % 4), 0.035, 0.035]], 2.0, 12), Colores.liso(tonos[k % 5], 0.5), Vector3(-0.58 + k * 0.115, y, 0.03 * (k % 2)))
			p.call(Molde.bloque(Vector3(0.36, 0.28, 0.30), 3.0), Colores.tela(Color("b09a6c")), Vector3(0.42, 0.14, 0.02))
		&"cajon_municion":
			p.call(Molde.bloque(medida, 14.0), Colores.liso(Color("4d5638"), 0.7), Vector3(0, medida.y * 0.5, 0))
			p.call(Molde.bloque(Vector3(1.0, 0.07, 0.60), 14.0), Colores.liso(Color("3f472e"), 0.7), Vector3(0, medida.y, 0))
			p.call(Molde.bloque(Vector3(0.42, 0.10, 0.02), 8.0), Colores.liso(Color("d0c27a"), 0.7), Vector3(0, 0.26, 0.285))
			for x: float in [-0.3, 0.3]:
				p.call(Molde.bloque(Vector3(0.07, 0.13, 0.03), 5.0), negro, Vector3(x, 0.40, 0.29))


## Un cilindro de gas: si le pega una bala, explota.
func _gas(donde: Vector3) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.position = Vector3(donde.x, _piso(donde.x, donde.z), donde.z)
	cuerpo.set_meta(&"explosivo", true)
	add_child(cuerpo)
	var m := Molde.new()
	m.poner(Molde.tubo([[0.0, 0.15, 0.15], [0.04, 0.17, 0.17], [0.58, 0.17, 0.17], [0.70, 0.09, 0.09]], 2.0, 20), Colores.liso(Color("b5472f"), 0.45, 0.2))
	m.poner(Molde.tubo([[0.70, 0.03, 0.03], [0.80, 0.03, 0.03]], 2.0, 10), Colores.metal())
	m.poner(Molde.tubo([[0.72, 0.11, 0.11], [0.84, 0.11, 0.11], [0.845, 0.09, 0.09], [0.73, 0.09, 0.09]], 2.0, 18), Colores.liso(Color("8f3825"), 0.5, 0.2))
	m.en(cuerpo)
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.18
	cil.height = 0.84
	forma.shape = cil
	forma.position.y = 0.42
	cuerpo.add_child(forma)
