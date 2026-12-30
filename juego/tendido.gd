class_name Tendido
extends Node3D
## La cama en el suelo: la colchoneta o el colchón, y el saco encima. Se desenrolla delante de ti y se queda hasta que la recoges.
## Las cosas siguen en tu inventario: esto es solo lo que se ve.

const LARGO := 1.90
const ANCHO := 0.62
const ANCHO_MANTA := 1.16
var cosas: Array[Objeto] = []
var abierto := 0.0: set = abrir
var _capas: Array = []             ## [plano, rollo, radio, grosor]


func _init(lleva: Array[Objeto] = []) -> void:
	cosas = lleva
	var y := 0.0
	for o in lleva:
		y += _capa(o.id, y)
	abrir(0.0)


func _capa(id: StringName, y: float) -> float:
	var tono: Color = {&"colchoneta": Color("5b7a6e"), &"colchon_inflable": Color("b8742f"), &"manta_termica": Color("5d6656")}.get(id, Color("3f4a38"))
	var tela := Colores.tela(tono, 1.6)
	var plano := Molde.new()
	var alto: float = {&"colchoneta": 0.022, &"colchon_inflable": 0.090, &"manta_termica": 0.018}.get(id, 0.075)
	match id:
		&"manta_termica":
			# Lona acolchada por arriba y el aluminio asomando por el borde
			plano.poner(Molde.bloque(Vector3(ANCHO_MANTA, 0.010, LARGO + 0.10), 9.0), Colores.liso(Color("b9bfc4"), 0.30, 0.75), Transform3D(Basis(), Vector3(0, 0.006, -LARGO * 0.5)))
			plano.poner(Molde.bloque(Vector3(ANCHO_MANTA - 0.10, 0.014, LARGO), 7.0), tela, Transform3D(Basis(), Vector3(0, 0.014, -LARGO * 0.5)))
			for k in 6:
				plano.poner(Molde.bloque(Vector3(ANCHO_MANTA - 0.14, 0.006, 0.014), 4.0), Colores.tela(tono.darkened(0.3), 1.6), Transform3D(Basis(), Vector3(0, 0.022, -0.25 - k * 0.28)))
			for lado: float in [-1.0, 1.0]:
				plano.poner(Molde.bloque(Vector3(0.010, 0.006, LARGO - 0.1), 4.0), Colores.tela(tono.darkened(0.3), 1.6), Transform3D(Basis(), Vector3(lado * 0.24, 0.022, -LARGO * 0.5)))
		&"colchoneta":
			plano.poner(Molde.bloque(Vector3(ANCHO, 0.022, LARGO), 9.0), tela, Transform3D(Basis(), Vector3(0, 0.011, -LARGO * 0.5)))
			for k in 12:
				plano.poner(Molde.bloque(Vector3(ANCHO * 0.94, 0.008, 0.035), 5.0), Colores.tela(tono.darkened(0.18), 1.6), Transform3D(Basis(), Vector3(0, 0.024, -0.12 - k * 0.151)))
		&"colchon_inflable":
			for k in 11:
				plano.poner(Molde.tubo([[-ANCHO * 0.5, 0.030, 0.050], [-ANCHO * 0.47, 0.045, 0.086], [ANCHO * 0.47, 0.045, 0.086], [ANCHO * 0.5, 0.030, 0.050]], 2.4, 16), tela, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.045, -0.086 - k * 0.172)))
			plano.poner(Molde.bloque(Vector3(0.46, 0.075, 0.22), 4.0), Colores.tela(tono.lightened(0.15), 1.6), Transform3D(Basis(), Vector3(0, 0.115, -LARGO + 0.15)))
		_:
			# El saco: ancho de hombros, angosto de pies, con la solapa doblada y la capucha
			plano.poner(Molde.tubo([[0.02, 0.17, 0.045], [0.10, 0.22, 0.060], [1.10, 0.305, 0.068], [1.46, 0.310, 0.062], [1.50, 0.29, 0.040]], 2.8, 24), tela, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.055, 0)))
			plano.poner(Molde.tubo([[1.44, 0.300, 0.030], [1.60, 0.285, 0.034], [1.80, 0.230, 0.034], [1.88, 0.14, 0.022]], 2.6, 24), Colores.tela(Color("8a6a42"), 1.6), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.040, 0)))
			plano.poner(Molde.bloque(Vector3(0.52, 0.030, 0.20), 4.0), Colores.tela(Color("8a6a42"), 1.6), Transform3D(Basis(Vector3.UP, 0.22), Vector3(-0.04, 0.128, -1.36)))
			plano.poner(Molde.bloque(Vector3(0.34, 0.080, 0.20), 3.6), Colores.tela(Color("6d6a55"), 1.6), Transform3D(Basis(), Vector3(0, 0.095, -1.70)))
			for k in 6:
				plano.poner(Molde.bloque(Vector3(0.40 + k * 0.025, 0.006, 0.014), 4.0), Colores.tela(tono.darkened(0.3), 1.6), Transform3D(Basis(), Vector3(0, 0.116 + 0.0025 * k, -0.20 - k * 0.19)))
			plano.poner(Molde.bloque(Vector3(0.010, 0.010, 1.10), 4.0), Colores.liso(Color("b8a878"), 0.5, 0.4), Transform3D(Basis(), Vector3(0.20, 0.098, -0.72)))
	var nodo := Node3D.new()
	nodo.position.y = y
	plano.en(nodo)
	add_child(nodo)
	var r: float = {&"colchoneta": 0.13, &"colchon_inflable": 0.10, &"manta_termica": 0.09}.get(id, 0.16)
	var w := ANCHO_MANTA if id == &"manta_termica" else ANCHO
	var rollo := Molde.new()
	rollo.poner(Molde.tubo([[-w * 0.5, 0.94, 0.94], [-w * 0.48, 1.0, 1.0], [w * 0.48, 1.0, 1.0], [w * 0.5, 0.94, 0.94]], 2.0, 22), tela, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO))
	for lado: float in [-1.0, 1.0]:
		for k in 3:
			rollo.poner(Molde.tubo([[w * 0.5, 0.74 - k * 0.24, 0.74 - k * 0.24], [w * 0.5 + 0.004 + k * 0.002, 0.74 - k * 0.24, 0.74 - k * 0.24]], 2.0, 20), Colores.liso(Color("2a2d2b"), 0.9) if k % 2 == 0 else tela, Transform3D(Basis(Vector3.BACK, lado * PI * 0.5), Vector3.ZERO))
	var gira := Node3D.new()
	gira.position.y = y
	rollo.en(gira)
	add_child(gira)
	_capas.append([nodo, gira, r, y])
	return alto


## De 0 enrollada a 1 tendida. Con dos capas, primero una y luego la otra.
func abrir(n: float) -> void:
	abierto = n
	for i in _capas.size():
		var c: Array = _capas[i]
		var desde := 0.0 if i == 0 else 0.42
		var hasta := 1.0 if i == _capas.size() - 1 else 0.60
		var k := smoothstep(0.0, 1.0, clampf((n - desde) / (hasta - desde), 0.0, 1.0))
		(c[0] as Node3D).visible = k > 0.02
		(c[0] as Node3D).scale = Vector3(1, 1, maxf(k, 0.02))
		var rollo: Node3D = c[1]
		rollo.visible = k < 0.985 and (i == 0 or n > 0.30)
		var r: float = c[2] * lerpf(1.0, 0.22, k)
		rollo.scale = Vector3(1.0, r, r)
		rollo.position = Vector3(0, (c[3] as float) + r, -LARGO * k)
		rollo.rotation.x = -k * 9.0


## Si lo que está en el suelo es la manta térmica: encima no se pierde calor.
func es_manta() -> bool:
	return cosas.any(func(o: Objeto) -> bool: return o.id == &"manta_termica")


func medio() -> Vector3:
	return to_global(Vector3(0, 0, -LARGO * 0.5))


## Lo que descansa una hora ahí.
func da() -> float:
	var ids := cosas.map(func(o: Objeto) -> StringName: return o.id)
	if es_manta():
		return 30.0
	return 35.0 + (20.0 if &"colchon_inflable" in ids else (10.0 if &"colchoneta" in ids else 0.0))
