class_name Hospital
extends Casa
## El hospital de Protector: tres pisos y azotea. Abajo la entrada y la enfermería de urgencias, en el segundo las camas y la gente, y el tercero libre para
## defenderse, con sitio para las cajas que baja el helicóptero. Se sube por dentro, tramo sobre tramo, o por la escalera de afuera, que va derecho a la azotea.
## El frente mira hacia +Z. Todo cuelga de una losa a nivel. Alrededor, un anillo de trincheras de sacos.

const LUGAR := Vector2(172, 852)
const EN: Array[StringName] = [&"protector"]      ## las clases de encargo que lo ponen en el valle
const PLANTA := 3.4                       ## alto de cada piso
const TAMANO := Vector3(24.0, PLANTA * 3.0 + 0.10, 14.0)
const PISOS: Array[float] = [0.0, PLANTA, PLANTA * 2.0, PLANTA * 3.0 + 0.10]     ## donde se pisa: los tres y la azotea
const CIVILES := 12
const DE_LA_GENTE := 1                    ## en qué piso están las camas
const DE_LAS_CAJAS := 2                   ## y en cuál se guarda lo que baja el helicóptero
const ESCALERA := 1.7                     ## ancho
## El hueco de la escalera de adentro, contra la pared izquierda: de z = ABAJO (el pie) a z = ARRIBA.
const PIE_DE_AFUERA := 4.6                ## cuánto sale hacia atrás la escalera de afuera
const HUECO_X := -10.0
const ABAJO := 4.9
const ARRIBA := -2.6
## Lo que rodea al hospital y también se camina por la malla de pasos.
const ZONA := Vector2(29.0, 25.0)

var con_luz := true
var _luces: Array[OmniLight3D] = []
var _tubos := StandardMaterial3D.new()
var losa := 0.0                           ## alto del piso en el mundo
var suministros := Vector3.ZERO
var camas: Array[Transform3D] = []
var repisas: Array[Vector3] = []          ## dónde va cada caja en el tercer piso (en el mundo)
var trincheras := Trincheras.new()
var pasos: Pasos
var _estorbos: Array = [[], [], [], [], []]   ## por piso, y al final afuera: rectángulos por los que no se pasa
var _rampas: Array = []                   ## [rectángulo en planta, alto junto a la losa, alto al final, hacia z]
var _color := Color("cfc8b4")


## La losa va a la altura de lo más alto del terreno que pisa.
func asentar(m: Mundo) -> void:
	mundo = m
	losa = -INF
	for x in range(-13, 14, 2):
		for z in range(-8, 9, 2):
			losa = maxf(losa, m.altura(LUGAR.x + x, LUGAR.y + z))
	losa += 0.10
	position = Vector3(LUGAR.x, losa, LUGAR.y)


func _ready() -> void:
	hecha_de = &"ladrillo"
	add_child(_muros)
	var w := TAMANO.x * 0.5
	var f := TAMANO.z * 0.5
	var h := TAMANO.y
	var p := PLANTA
	var g := 0.30
	var muro: Material = Colores.adobe(0.62)
	var claro := Colores.liso(_color, 0.9)
	var gris := Colores.liso(Color("8f918c"), 0.9)
	# Losa con zócalo hasta el terreno
	_muro(Vector3(-w, -3.0, -f), Vector3(w, 0.0, f), gris, &"hormigon", true)
	for k in 3:
		var y := PISOS[k]
		# Frente y fondo: abajo con sus puertas, arriba solo ventanas
		_pared_con_huecos(Vector3(-w, y, f - g), w * 2.0, g, p, ([[w - 1.3, 2.6, 0.0, 2.5]] if k == 0 else [[w - 1.1, 2.2, 1.1, 1.2]]) + [[2.2, 2.4, 1.1, 1.2], [6.2, 2.4, 1.1, 1.2], [15.4, 2.4, 1.1, 1.2], [19.4, 2.4, 1.1, 1.2]], claro)
		_pared_con_huecos(Vector3(-w, y, -f), w * 2.0, g, p, [[3.0, 1.4, 0.0, 2.3] if k == 0 else [2.6, 2.2, 1.1, 1.2], [7.4, 2.4, 1.1, 1.2], [12.0, 2.4, 1.1, 1.2], [18.0, 2.4, 1.1, 1.2]], claro)
		# Costados, con dos ventanas cada uno
		for lado: float in [-1.0, 1.0]:
			var x0 := -w if lado < 0.0 else w - g
			for tramo: Array in [[-f + g, -4.4, 0.0, p], [-4.4, -2.4, 0.0, 1.1], [-4.4, -2.4, 2.3, p], [-2.4, 2.0, 0.0, p], [2.0, 4.0, 0.0, 1.1], [2.0, 4.0, 2.3, p], [4.0, f - g, 0.0, p]]:
				_muro(Vector3(x0, y + (tramo[2] as float), tramo[0]), Vector3(x0 + g, y + (tramo[3] as float), tramo[1]), claro)
		if k > 0:
			_piso_con_hueco(y, 0.22, w, f, gris)
			for lado: float in [-1.0, 1.0]:
				_bloque(Vector3(w * 2.0 + 0.16, 0.26, 0.12), Vector3(0, y, lado * (f + 0.03)), muro)
		_escalera_de_adentro(y, PISOS[k + 1], gris)
		_baranda(PISOS[k + 1])
	# Azotea con parapeto; el hueco de la escalera de afuera queda en el costado izquierdo
	_piso_con_hueco(h, 0.20, w + 0.10, f + 0.10, gris)
	var alto := 1.05
	for lado: float in [-1.0, 1.0]:
		_muro(Vector3(-w - 0.10, h, lado * f - 0.15), Vector3(w + 0.10, h + alto, lado * f + 0.15), claro)
	_muro(Vector3(w - 0.20, h, -f), Vector3(w + 0.10, h + alto, f), claro)
	_muro(Vector3(-w - 0.10, h, -f), Vector3(-w + 0.20, h + alto, f - 2.1), claro)
	add_child(trincheras)
	# Sacos en las esquinas de la azotea y un depósito de agua
	for x: float in [-w + 1.6, w - 1.6, 0.0]:
		for z: float in [-f + 0.75, f - 0.75]:
			if x < -w + 2.0 and z > 0.0:
				continue
			_chocar(Vector3(2.2, 1.35, 0.5), Transform3D(Basis(), Vector3(x, h + 0.67, z)), &"saco")
			trincheras.pila(Vector3(x, h, z), 0.0, 2.2, 5)
			_estorba(3, x, z, 2.2, 0.6)
	_molde.poner(Molde.tubo([[0.0, 0.9, 0.9], [1.5, 0.9, 0.9], [1.7, 0.4, 0.4]], 2.0, 20), Colores.liso(Color("4d6d80"), 0.6), Transform3D(Basis(), Vector3(w - 4.6, h, -1.0)))
	_chocar(Vector3(1.6, 1.7, 1.6), Transform3D(Basis(), Vector3(w - 4.6, h + 0.85, -1.0)), &"metal")
	_estorba(3, w - 4.6, -1.0, 1.8, 1.8)
	_escalera_de_afuera(w, f, h, gris)
	_acabados(w, f)
	_urgencias(w, f)
	_sala(w, f)
	_piso_de_defensa(w, f)
	_letrero(f, p)
	# Rampas de las dos puertas: el terreno queda más abajo que la losa
	_rampa(Vector3(0, 0, f), Vector3(0, 0, 1), 2.6, gris)
	_rampa(Vector3(-w + 3.7, 0, -f), Vector3(0, 0, -1), 1.6, gris)
	trincheras.rodear(self)
	_molde.en(self)
	_muros.dibujar()
	pasos = Pasos.new(self)


## Un piso de lado a lado que deja abierto el hueco de la escalera de adentro.
func _piso_con_hueco(y: float, grueso: float, w: float, f: float, material: Material) -> void:
	_muro(Vector3(HUECO_X, y - grueso, -f), Vector3(w, y, f), material, &"hormigon", true)
	_muro(Vector3(-w, y - grueso, -f), Vector3(HUECO_X, y, ARRIBA), material, &"hormigon", true)
	_muro(Vector3(-w, y - grueso, ABAJO), Vector3(HUECO_X, y, f), material, &"hormigon", true)


## Un tramo contra la pared izquierda, del pie (cerca del frente) hacia el fondo. Se choca con una rampa: se sube sin tropezar.
func _escalera_de_adentro(de: float, a: float, material: Material) -> void:
	var x := -11.70 + ESCALERA * 0.5
	var largo := ABAJO - ARRIBA
	var sube := a - de
	var giro := Basis(Vector3.RIGHT, atan2(sube, largo))
	var medio := Vector3(x, (de + a) * 0.5, (ABAJO + ARRIBA) * 0.5)
	_chocar(Vector3(ESCALERA, 0.24, Vector2(largo, sube).length() + 0.10), Transform3D(giro, medio - giro.y * 0.12), &"hormigon")
	var n := 20
	for k in n:
		_bloque(Vector3(ESCALERA, 0.18, largo / n + 0.03), Vector3(x, lerpf(de, a, (k + 1.0) / n) - 0.10, lerpf(ABAJO, ARRIBA, (k + 0.5) / n)), material)
	_molde.poner(Molde.bloque(Vector3(0.14, 0.26, Vector2(largo, sube).length()), 12.0), Colores.liso(Color("6f716c"), 0.9), Transform3D(giro, Vector3(HUECO_X - 0.06, medio.y - 0.16, medio.z)))
	var barra := Molde.barra(Vector3(HUECO_X - 0.05, de + 0.92, ABAJO), Vector3(HUECO_X - 0.05, a + 0.92, ARRIBA), 0.030, 0.030, 6)
	_molde.poner(barra[0], Colores.metal(), barra[1])


## La baranda del hueco, para que nadie se caiga: por el costado y por el frente. Al fondo queda abierta, que por ahí se sale.
func _baranda(y: float) -> void:
	var fierro := Colores.metal()
	var lados: Array = [[Vector3(HUECO_X + 0.05, y, ABAJO), Vector3(HUECO_X + 0.05, y, ARRIBA)]]
	if y > PISOS[2] + 0.5:
		lados.append([Vector3(-11.70, y, ABAJO + 0.05), Vector3(HUECO_X + 0.05, y, ABAJO + 0.05)])     # en la azotea no hay tramo encima
	for l: Array in lados:
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		var medida := (b - a).abs()
		_chocar(Vector3(maxf(medida.x, 0.06), 1.0, maxf(medida.z, 0.06)), Transform3D(Basis(), (a + b) * 0.5 + Vector3(0, 0.5, 0)), &"tela")
		for alto: float in [0.52, 1.0]:
			var barra := Molde.barra(a + Vector3(0, alto, 0), b + Vector3(0, alto, 0), 0.024, 0.024, 6)
			_molde.poner(barra[0], fierro, barra[1])
		var n := maxi(2, roundi(a.distance_to(b) / 1.1))
		for k in n + 1:
			var pie := Molde.barra(a.lerp(b, k / float(n)), a.lerp(b, k / float(n)) + Vector3(0, 1.0, 0), 0.020, 0.020, 5)
			_molde.poner(pie[0], fierro, pie[1])


## Por aquí no se pasa: un rectángulo en planta del piso `k` (4 es afuera).
func _estorba(k: int, x: float, z: float, ancho: float, fondo: float) -> void:
	_estorbos[k].append(Rect2(x - ancho * 0.5, z - fondo * 0.5, ancho, fondo))


## Una pared a lo largo de X desde `esquina`. Cada hueco: [dónde empieza, ancho, alto del alféizar, alto del hueco].
func _pared_con_huecos(esquina: Vector3, largo: float, grueso: float, alto: float, huecos: Array, material: Material) -> void:
	huecos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var x := 0.0
	for k: Array in huecos:
		if k[0] > x:
			_muro(esquina + Vector3(x, 0, 0), esquina + Vector3(k[0], alto, grueso), material)
		if k[2] > 0.0:
			_muro(esquina + Vector3(k[0], 0, 0), esquina + Vector3((k[0] as float) + (k[1] as float), k[2], grueso), material)
		_muro(esquina + Vector3(k[0], (k[2] as float) + (k[3] as float), 0), esquina + Vector3((k[0] as float) + (k[1] as float), alto, grueso), material)
		x = (k[0] as float) + (k[1] as float)
	if x < largo:
		_muro(esquina + Vector3(x, 0, 0), esquina + Vector3(largo, alto, grueso), material)


func _rampa(de: Vector3, hacia: Vector3, ancho: float, material: Material) -> void:
	var largo := 1.2
	while largo < 9.0 and -_piso(de.x + hacia.x * largo, de.z + hacia.z * largo) > largo * 0.46:
		largo += 0.4
	var baja := -_piso(de.x + hacia.x * largo, de.z + hacia.z * largo) + 0.06
	var giro := Basis(Vector3.UP, atan2(hacia.x, hacia.z)) * Basis(Vector3.RIGHT, atan2(baja, largo))
	var lugar := Transform3D(giro, de + hacia * largo * 0.5 + Vector3(0, -baja * 0.5, 0) - giro.y * 0.15)
	var medida := Vector3(ancho, 0.30, Vector2(largo, baja).length() + 0.3)
	_molde.poner(Molde.bloque(medida, 12.0), material, lugar)
	_chocar(medida, lugar, &"hormigon")
	var z0 := minf(de.z, de.z + hacia.z * largo)
	_rampas.append([Rect2(de.x - ancho * 0.5, z0, ancho, largo), 0.0, -baja + 0.06, hacia.z])


## Un tramo recto pegado al costado izquierdo, de atrás hacia adelante. Se choca con una rampa: se sube sin tropezar.
func _escalera_de_afuera(w: float, f: float, h: float, material: Material) -> void:
	var x := -w - 0.10 - ESCALERA * 0.5
	var z1 := f - 2.0                      # arriba, frente al hueco del parapeto
	var z0 := -f - PIE_DE_AFUERA            # larga, para que tres pisos no queden empinados
	var suelo := _piso(x, z0)
	var largo := z1 - z0
	var sube := h - suelo
	var giro := Basis(Vector3.RIGHT, -atan2(sube, largo))
	var medio := Vector3(x, (h + suelo) * 0.5, (z0 + z1) * 0.5)
	_chocar(Vector3(ESCALERA, 0.30, Vector2(largo, sube).length() + 0.3), Transform3D(giro, medio - giro.y * 0.15), &"hormigon")
	var n := 46
	for k in n:
		var t := (k + 0.5) / n
		var y := lerpf(suelo, h, (k + 1.0) / n)
		_bloque(Vector3(ESCALERA, 0.16, largo / n + 0.03), Vector3(x, y - 0.10, lerpf(z0, z1, t)), material)
	for k in 7:
		var t := (k + 0.6) / 7.0
		var y := lerpf(suelo, h, t)
		_bloque(Vector3(ESCALERA * 0.9, y - suelo + 0.6, 0.24), Vector3(x, (y + suelo - 0.6) * 0.5 - 0.15, lerpf(z0, z1, t)), Colores.liso(_color, 0.9))
	# Descanso y baranda
	_muro(Vector3(x - ESCALERA * 0.5, h - 0.20, z1), Vector3(-w, h, f + 0.10), material, &"hormigon", true)
	_muro(Vector3(x - ESCALERA * 0.5 - 0.08, h, z1), Vector3(x - ESCALERA * 0.5 + 0.08, h + 1.05, f + 0.10), Colores.liso(_color, 0.9))
	_muro(Vector3(x - ESCALERA * 0.5, h, f - 0.10), Vector3(-w, h + 1.05, f + 0.10), Colores.liso(_color, 0.9))
	var barra := Molde.barra(Vector3(x - ESCALERA * 0.5, suelo + 0.95, z0), Vector3(x - ESCALERA * 0.5, h + 0.95, z1), 0.035, 0.035, 6)
	_molde.poner(barra[0], Colores.metal(), barra[1])
	for k in 7:
		var t := k / 6.0
		var pie := Molde.barra(Vector3(x - ESCALERA * 0.5, lerpf(suelo, h, t), lerpf(z0, z1, t)), Vector3(x - ESCALERA * 0.5, lerpf(suelo, h, t) + 0.95, lerpf(z0, z1, t)), 0.025, 0.025, 5)
		_molde.poner(pie[0], Colores.metal(), pie[1])


## Lo de los tres pisos por igual: zócalo, cielo raso, columnas y tubos de luz.
func _acabados(w: float, f: float) -> void:
	var rodapie := Colores.liso(Color("565b57"), 0.8)
	var tubos: Array[Color] = [Color("7f9a8c"), Color("8fa3ad"), Color("a39a7d")]
	_tubos.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tubos.albedo_color = Color("fff3d6")
	for k in 3:
		var y := PISOS[k]
		var pintura := Colores.liso(tubos[k], 0.8)
		for lado: float in [-1.0, 1.0]:
			var tramos: Array = [[-w + 0.3, w - 0.3]]
			if k == 0:
				tramos = [[-w + 0.3, -w + 2.9], [-w + 4.5, w - 0.3]] if lado < 0.0 else [[-w + 0.3, -1.3], [1.3, w - 0.3]]
			for t: Array in tramos:
				var largo: float = (t[1] as float) - (t[0] as float)
				_bloque(Vector3(largo, 1.02, 0.03), Vector3(((t[0] as float) + (t[1] as float)) * 0.5, y + 0.51, lado * (f - 0.31)), pintura)
				_bloque(Vector3(largo, 0.14, 0.05), Vector3(((t[0] as float) + (t[1] as float)) * 0.5, y + 0.07, lado * (f - 0.32)), rodapie)
			_bloque(Vector3(0.03, 1.02, f * 2.0 - 0.6), Vector3(lado * (w - 0.31), y + 0.51, 0), pintura)
			_bloque(Vector3(0.05, 0.14, f * 2.0 - 0.6), Vector3(lado * (w - 0.32), y + 0.07, 0), rodapie)
		# Cielo raso y baldosa, sin tapar el hueco de la escalera
		var ancho := w - 0.3 - HUECO_X
		_bloque(Vector3(ancho, 0.03, f * 2.0 - 0.6), Vector3(HUECO_X + ancho * 0.5, y + PLANTA - 0.24, 0), Colores.liso(Color("8b8878"), 0.95))
		_bloque(Vector3(ancho, 0.02, f * 2.0 - 0.6), Vector3(HUECO_X + ancho * 0.5, y + 0.011, 0), Colores.liso([Color("8a8d86"), Color("94938a"), Color("85827a")][k], 0.7))
		for x: float in [-6.0, 0.0, 6.0]:
			_muro(Vector3(x - 0.2, y, -0.2), Vector3(x + 0.2, y + PLANTA - 0.2, 0.2), Colores.liso(_color, 0.9), &"hormigon", true)
			_estorba(k, x, 0.0, 0.4, 0.4)
		for x: float in [-8.0, 3.0]:
			_bloque(Vector3(1.6, 0.06, 0.22), Vector3(x, y + PLANTA - 0.29, 0), _tubos)
	for x: float in [-8.0, 3.0]:
		var luz := OmniLight3D.new()
		luz.light_color = Color(1.0, 0.94, 0.82)
		luz.light_energy = 1.7
		luz.omni_range = 11.0
		luz.position = Vector3(x, PLANTA - 0.6, 0)
		add_child(luz)
		_luces.append(luz)


## Abajo: mostrador, bancas de espera, dos camillas y la caja de suministros.
func _urgencias(w: float, f: float) -> void:
	var metal := Colores.metal()
	var sabana := Colores.tela(Color("d9d6cb"))
	var madera := Colores.madera()
	# Mostrador frente a la puerta
	_chocar(Vector3(3.4, 1.05, 0.7), Transform3D(Basis(), Vector3(3.0, 0.52, 1.4)))
	_molde.poner(Molde.bloque(Vector3(3.4, 1.0, 0.62), 14.0), Colores.liso(Color("9aa79f"), 0.8), Transform3D(Basis(), Vector3(3.0, 0.50, 1.4)))
	_molde.poner(Molde.bloque(Vector3(3.6, 0.06, 0.80), 14.0), madera, Transform3D(Basis(), Vector3(3.0, 1.03, 1.4)))
	_bloque(Vector3(0.5, 0.34, 0.04), Vector3(3.6, 1.25, 1.35), Colores.liso(Color("23282b"), 0.4))
	_estorba(0, 3.0, 1.4, 3.6, 0.8)
	# Bancas contra la pared derecha y una junto a la entrada
	for b: Array in [[Vector3(11.1, 0, -0.2), PI * 0.5], [Vector3(4.6, 0, 6.1), 0.0]]:
		var t := Transform3D(Basis(Vector3.UP, b[1]), b[0])
		_chocar(Vector3(2.4, 0.5, 0.5), t * Transform3D(Basis(), Vector3(0, 0.25, 0)))
		_molde.poner(Molde.bloque(Vector3(2.4, 0.07, 0.46), 12.0), madera, t * Transform3D(Basis(), Vector3(0, 0.45, 0)))
		for x: float in [-1.0, 1.0]:
			_molde.poner(Molde.bloque(Vector3(0.06, 0.42, 0.40), 12.0), metal, t * Transform3D(Basis(), Vector3(x, 0.21, 0)))
	_estorba(0, 11.1, -0.2, 0.6, 2.4)
	_estorba(0, 4.6, 6.1, 2.4, 0.6)
	# Dos camillas y una mesa con lo de curar
	for x: float in [7.4, 9.6]:
		_chocar(Vector3(0.75, 0.8, 1.95), Transform3D(Basis(), Vector3(x, 0.40, -5.3)))
		_bloque(Vector3(0.72, 0.08, 1.90), Vector3(x, 0.72, -5.3), metal)
		_molde.poner(Molde.bloque(Vector3(0.66, 0.12, 1.84), 6.0), sabana, Transform3D(Basis(), Vector3(x, 0.81, -5.3)))
		for q: Vector2 in [Vector2(-0.3, -0.8), Vector2(0.3, -0.8), Vector2(-0.3, 0.8), Vector2(0.3, 0.8)]:
			_bloque(Vector3(0.04, 0.68, 0.04), Vector3(x + q.x, 0.34, -5.3 + q.y), metal)
		_estorba(0, x, -5.3, 0.8, 2.0)
	_chocar(Vector3(1.4, 0.9, 0.5), Transform3D(Basis(), Vector3(-2.6, 0.45, -6.3)))
	_molde.poner(Molde.bloque(Vector3(1.4, 0.9, 0.5), 14.0), Colores.liso(Color("b9beb8"), 0.7), Transform3D(Basis(), Vector3(-2.6, 0.45, -6.3)))
	for i in 5:
		_molde.poner(Molde.tubo([[0, 0.04, 0.04], [0.12, 0.04, 0.04], [0.15, 0.02, 0.02]], 2.0, 10), Colores.liso([Color("dfe6e4"), Color("7fb0c9"), Color("c86a5a")][i % 3], 0.35), Transform3D(Basis(), Vector3(-3.1 + i * 0.24, 0.90, -6.3)))
	_estorba(0, -2.6, -6.3, 1.4, 0.6)
	# La caja de suministros, a la izquierda de la puerta
	var caja := Vector3(-3.4, 0, 6.1)
	_chocar(Vector3(1.6, 0.8, 0.9), Transform3D(Basis(), caja + Vector3(0, 0.4, 0)))
	_molde.poner(Molde.bloque(Vector3(1.6, 0.72, 0.9), 14.0), Colores.liso(Color("4d5638"), 0.7), Transform3D(Basis(), caja + Vector3(0, 0.36, 0)))
	_molde.poner(Molde.bloque(Vector3(1.66, 0.08, 0.96), 14.0), Colores.liso(Color("3f472e"), 0.7), Transform3D(Basis(), caja + Vector3(0, 0.76, 0)))
	_bloque(Vector3(0.7, 0.16, 0.02), caja + Vector3(0, 0.40, -0.46), Colores.liso(Color("d0c27a"), 0.7))
	_estorba(0, caja.x, caja.z, 1.7, 1.0)
	suministros = to_global(caja + Vector3(0, 0.5, 0))


## El segundo piso: camas y biombos, donde está la gente.
func _sala(w: float, f: float) -> void:
	var y := PISOS[DE_LA_GENTE]
	var metal := Colores.metal()
	var sabana := Colores.tela(Color("d9d6cb"))
	var manta := Colores.tela(Color("6f8794"))
	for i in 10:
		var atras := i < 5
		var x := -w + 6.4 + (i % 5) * 3.6
		var z := -f + 1.6 if atras else f - 1.6
		camas.append(Transform3D(Basis(Vector3.UP, 0.0 if atras else PI), Vector3(x, y + 0.56, z)))
		_chocar(Vector3(0.95, 0.6, 2.0), Transform3D(Basis(), Vector3(x, y + 0.3, z)))
		_estorba(DE_LA_GENTE, x, z, 0.95, 2.4)
		_bloque(Vector3(0.92, 0.10, 1.96), Vector3(x, y + 0.36, z), metal)
		for q: Vector2 in [Vector2(-0.4, -0.9), Vector2(0.4, -0.9), Vector2(-0.4, 0.9), Vector2(0.4, 0.9)]:
			_bloque(Vector3(0.05, 0.36, 0.05), Vector3(x + q.x, y + 0.18, z + q.y), metal)
		_molde.poner(Molde.bloque(Vector3(0.88, 0.16, 1.90), 6.0), sabana, Transform3D(Basis(), Vector3(x, y + 0.47, z)))
		_molde.poner(Molde.bloque(Vector3(0.92, 0.10, 1.15), 5.0), manta, Transform3D(Basis(), Vector3(x, y + 0.55, z + (0.36 if atras else -0.36))))
		var cabecera := -0.72 if atras else 0.72
		_molde.poner(Molde.bloque(Vector3(0.60, 0.12, 0.34), 3.4), sabana, Transform3D(Basis(), Vector3(x, y + 0.60, z + cabecera)))
		_bloque(Vector3(0.92, 0.55, 0.05), Vector3(x, y + 0.72, z + cabecera * 1.36), metal)
	for x: float in [-3.0, 4.2]:
		_muro(Vector3(x - 0.03, y + 0.15, -1.0), Vector3(x + 0.03, y + 1.85, 1.0), Colores.tela(Color("8fb3ad")), &"tela", true)
		_estorba(DE_LA_GENTE, x, 0.0, 0.3, 2.0)


## El tercero, para defenderse: sacos bajo las ventanas, una mesa con el plano y el sitio marcado de las cajas.
func _piso_de_defensa(w: float, f: float) -> void:
	var k := DE_LAS_CAJAS
	var y := PISOS[k]
	for v: Array in [[-8.6, f - 0.62, 0.0], [-4.6, f - 0.62, 0.0], [4.6, f - 0.62, 0.0], [8.6, f - 0.62, 0.0], [-3.4, -f + 0.62, 0.0], [1.2, -f + 0.62, 0.0], [7.2, -f + 0.62, 0.0], [w - 0.62, -3.4, PI * 0.5], [w - 0.62, 3.0, PI * 0.5]]:
		_chocar(Vector3(2.2, 0.85, 0.5), Transform3D(Basis(Vector3.UP, v[2]), Vector3(v[0], y + 0.42, v[1])), &"saco")
		trincheras.pila(Vector3(v[0], y, v[1]), v[2], 2.2, 3)
		_estorba(k, v[0], v[1], 2.2 if v[2] == 0.0 else 0.5, 0.5 if v[2] == 0.0 else 2.2)
	var madera := Colores.madera()
	_chocar(Vector3(2.0, 0.85, 1.0), Transform3D(Basis(), Vector3(-7.6, y + 0.42, 2.6)))
	_molde.poner(Molde.bloque(Vector3(2.0, 0.06, 1.0), 12.0), madera, Transform3D(Basis(), Vector3(-7.6, y + 0.82, 2.6)))
	for q: Vector2 in [Vector2(-0.9, -0.4), Vector2(0.9, -0.4), Vector2(-0.9, 0.4), Vector2(0.9, 0.4)]:
		_bloque(Vector3(0.07, 0.80, 0.07), Vector3(-7.6 + q.x, y + 0.40, 2.6 + q.y), madera)
	_bloque(Vector3(1.1, 0.01, 0.7), Vector3(-7.5, y + 0.86, 2.6), Colores.liso(Color("cfc6a4"), 0.9))
	_estorba(k, -7.6, 2.6, 2.1, 1.1)
	# Las tarimas donde los tuyos dejan las cajas
	var tabla := Colores.liso(Color("8a7048"), 0.9)
	for i in 6:
		var c := Vector3([-4.2, -2.2, 2.2, 4.2, 8.2, 8.2][i], y, [0.0, 0.0, 0.0, 0.0, -1.1, 1.1][i])
		for q in 4:
			_bloque(Vector3(1.25, 0.05, 0.18), c + Vector3(0, 0.07, -0.42 + q * 0.28), tabla)
		repisas.append(to_global(c + Vector3(0, 0.10, 0)))
		_estorba(k, c.x, c.z, 1.3, 1.1)


## Se corta la luz: queda una sola, roja y débil, para no chocar con las camas.
func apagar() -> void:
	con_luz = false
	_tubos.albedo_color = Color("2c2a26")
	for i in _luces.size():
		_luces[i].visible = i == 0
	_luces[0].light_color = Color(1.0, 0.20, 0.12)
	_luces[0].light_energy = 0.7
	_luces[0].omni_range = 9.0


## Un letrero propio: una H y una franja verde.
func _letrero(f: float, p: float) -> void:
	var verde := Colores.liso(Color("2f7d5a"), 0.6)
	var blanco := Colores.liso(Color("efece2"), 0.6)
	_bloque(Vector3(7.0, 1.10, 0.10), Vector3(0, p - 0.02, f + 0.12), blanco)
	_bloque(Vector3(7.0, 0.18, 0.12), Vector3(0, p - 0.42, f + 0.12), verde)
	for x: float in [-2.75, -2.25]:
		_bloque(Vector3(0.16, 0.74, 0.04), Vector3(x, p + 0.14, f + 0.19), verde)
	_bloque(Vector3(0.5, 0.16, 0.04), Vector3(-2.5, p + 0.14, f + 0.19), verde)
	var texto := Label3D.new()
	texto.text = "HOSPITAL"
	texto.font = load("res://letras/RobotoCondensed-Bold.ttf")
	texto.font_size = 128
	texto.pixel_size = 0.0060
	texto.modulate = Color("2f7d5a")
	texto.outline_size = 0
	texto.position = Vector3(0.75, p + 0.14, f + 0.20)
	add_child(texto)
	# Y una H grande en la azotea, para verla desde el helicóptero
	for x: float in [-1.0, 1.0]:
		_bloque(Vector3(0.5, 0.02, 3.4), Vector3(x, TAMANO.y + 0.012, 0), blanco)
	_bloque(Vector3(1.6, 0.02, 0.5), Vector3(0, TAMANO.y + 0.012, 0), blanco)


## El sitio despejado más cercano en ese mismo piso: de la cama al pasillo.
func al_pasillo(p: Vector3) -> Vector3:
	var l := to_local(p)
	return to_global(Vector3(clampf(l.x, -9.0, 10.8), PISOS[piso_de(p)], 2.4 * (1.0 if l.z >= 0.0 else -1.0)))


## No tiene puertas que abrir.
func puerta() -> Vector3:
	return Vector3(0, -9999, 0)


func adentro(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < TAMANO.x * 0.5 and absf(l.z) < TAMANO.z * 0.5 and l.y < TAMANO.y - 0.4


## En qué piso está ese punto: 0 abajo, 1 la gente, 2 las cajas, 3 la azotea.
func piso_de(p: Vector3) -> int:
	var y := p.y - position.y + 0.7
	var k := 0
	while k < 3 and y >= PISOS[k + 1]:
		k += 1
	return k


func en_zona(p: Vector3) -> bool:
	return absf(p.x - position.x) < ZONA.x and absf(p.z - position.z) < ZONA.y


## Dónde se pisa ahí, viniendo de esa altura: lo más alto a lo que se puede subir de un paso. Todo en el mundo.
func suelo(x: float, z: float, y: float) -> float:
	var lx := x - position.x
	var lz := z - position.z
	var hasta := y - position.y + 0.75
	var mejor := 0.0
	var w := TAMANO.x * 0.5
	var f := TAMANO.z * 0.5
	if absf(lx) <= w + 0.05 and absf(lz) <= f:
		var hueco := lx < HUECO_X and lz > ARRIBA and lz < ABAJO
		for k in range(1, 4):
			if PISOS[k] <= hasta and not hueco:
				mejor = PISOS[k]
		if hueco:
			var t := (ABAJO - lz) / (ABAJO - ARRIBA)
			for k in 3:
				var h := lerpf(PISOS[k], PISOS[k + 1], t)
				if h <= hasta and lx < HUECO_X:
					mejor = maxf(mejor, h)
		return mejor + position.y
	mejor = mundo.altura(x, z) - position.y
	if lx < -w and lx > -w - 0.2 - ESCALERA:
		var z0 := -f - PIE_DE_AFUERA
		var z1 := f - 2.0
		if lz > z0 and lz < f + 0.15:
			var h := lerpf(_piso(-w - 0.10 - ESCALERA * 0.5, z0), TAMANO.y, clampf((lz - z0) / (z1 - z0), 0.0, 1.0))
			if h <= hasta:
				mejor = maxf(mejor, h)
	for r: Array in _rampas:
		var c: Rect2 = r[0]
		if c.has_point(Vector2(lx, lz)):
			var t := (lz - c.position.y) / c.size.y
			mejor = maxf(mejor, lerpf(r[1], r[2], t if r[3] > 0.0 else 1.0 - t))
	return mejor + position.y


## Metros que faltan para tocar una de sus paredes.
func falta(p: Vector3) -> float:
	var l := to_local(p)
	return Vector2(maxf(0.0, absf(l.x) - TAMANO.x * 0.5), maxf(0.0, absf(l.z) - TAMANO.z * 0.5)).length()


## Dos luces para los tres pisos: van al que tú pisas. Más costarían en el teléfono, y del piso de al lado no se ven.
func alumbrar_piso(p: Vector3) -> void:
	var k := mini(piso_de(p), 2)
	if _luces[0].position.y > PISOS[k] and _luces[0].position.y < PISOS[k] + PLANTA:
		return
	for l in _luces:
		l.position.y = PISOS[k] + PLANTA - 0.6


## Los puestos para defenderlo, de los que más hacen falta a los que menos: {p, hacia, tipo, piso, afuera}. De noche, solo los de adentro.
func puestos(noche: bool) -> Array[Dictionary]:
	if _puestos.is_empty():
		var f := TAMANO.z * 0.5
		var w := TAMANO.x * 0.5
		var ventana := func(k: int, x: float, z: float, hacia: float) -> Dictionary:
			return {"p": to_global(Vector3(x, PISOS[k], z)), "hacia": hacia, "tipo": &"saco", "piso": k, "afuera": false}
		var frente := PI                       # hacia +z
		var arriba: Array[Dictionary] = [ventana.call(2, 4.6, f - 1.45, frente), ventana.call(2, -3.4, 1.45 - f, 0.0), ventana.call(2, -4.6, f - 1.45, frente), ventana.call(2, w - 1.45, 3.0, -PI * 0.5), ventana.call(2, 7.2, 1.45 - f, 0.0), ventana.call(2, 8.6, f - 1.45, frente),
			ventana.call(2, 1.2, 1.45 - f, 0.0), ventana.call(2, -8.6, f - 1.45, frente), ventana.call(2, w - 1.45, -3.4, -PI * 0.5)]
		var medio: Array[Dictionary] = [ventana.call(1, -8.6, f - 1.0, frente), ventana.call(1, w - 1.0, 3.0, -PI * 0.5), ventana.call(1, -8.3, 1.0 - f, 0.0), ventana.call(1, w - 1.0, -3.4, -PI * 0.5)]
		var fuera: Array[Dictionary] = []
		for lado_y: Array in [[0, 1], [2, 0], [3, 1], [1, 1], [0, 3], [2, 2], [3, 0], [1, 0], [0, 2], [2, 1], [3, 2], [1, 3]]:
			var de_ese := trincheras.puestos.filter(func(q: Dictionary) -> bool: return q.lado == lado_y[0])
			if lado_y[1] < de_ese.size():
				var q: Dictionary = de_ese[lado_y[1]]
				fuera.append({"p": q.p, "hacia": q.hacia, "tipo": q.tipo, "piso": 0, "afuera": true})
		# De día se turnan: uno arriba, dos en las trincheras, uno con la gente
		_puestos = [arriba[0], fuera[0], fuera[1], medio[0], fuera[2], arriba[1], fuera[3], arriba[3], fuera[4], fuera[5], arriba[2], medio[1], fuera[6], arriba[4], fuera[7]] as Array[Dictionary]
		_de_noche = [arriba[0], arriba[1], medio[0], arriba[3], arriba[2], medio[1], arriba[4], medio[2], arriba[5], arriba[6], arriba[7], arriba[8], medio[3]] as Array[Dictionary]
	return (_de_noche if noche else _puestos).duplicate()


var _puestos: Array[Dictionary] = []
var _de_noche: Array[Dictionary] = []
