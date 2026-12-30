class_name Hospital
extends Casa
## El hospital de los encargos Protector y Última guardia: planta baja con camas y gente, un piso cerrado encima y la azotea con parapeto, a la que se
## sube por la escalera de afuera. El frente mira hacia +Z. Todo cuelga de una losa a nivel.

const LUGAR := Vector2(172, 852)
const EN: Array[StringName] = [&"protector", &"asedio"]      ## las clases de encargo que lo ponen en el valle
const TAMANO := Vector3(24.0, 6.9, 14.0)
const PLANTA := 3.4                       ## alto de cada piso
const CIVILES := 12
const ESCALERA := 1.7                     ## ancho

var con_luz := true
var _luces: Array[OmniLight3D] = []
var _tubos := StandardMaterial3D.new()
var losa := 0.0                           ## alto del piso en el mundo
var suministros := Vector3.ZERO
var camas: Array[Transform3D] = []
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
	var vidrio := Colores.liso(Color("27333a"), 0.15, 0.3)
	# Losa con zócalo hasta el terreno
	_muro(Vector3(-w, -3.0, -f), Vector3(w, 0.0, f), gris, &"hormigon", true)
	# Frente: puerta doble al centro y ventanas a los lados
	_pared_con_huecos(Vector3(-w, 0, f - g), w * 2.0, g, p, [[w - 1.3, 2.6, 0.0, 2.5], [2.2, 2.4, 1.1, 1.2], [6.2, 2.4, 1.1, 1.2], [15.4, 2.4, 1.1, 1.2], [19.4, 2.4, 1.1, 1.2]], claro)
	# Atrás: puerta de servicio y ventanas
	_pared_con_huecos(Vector3(-w, 0, -f), w * 2.0, g, p, [[3.0, 1.4, 0.0, 2.3], [7.4, 2.4, 1.1, 1.2], [12.0, 2.4, 1.1, 1.2], [18.0, 2.4, 1.1, 1.2]], claro)
	# Costados, con dos ventanas cada uno
	for lado: float in [-1.0, 1.0]:
		var x0 := -w if lado < 0.0 else w - g
		for tramo: Array in [[-f + g, -4.4, 0.0, p], [-4.4, -2.4, 0.0, 1.1], [-4.4, -2.4, 2.3, p], [-2.4, 2.0, 0.0, p], [2.0, 4.0, 0.0, 1.1], [2.0, 4.0, 2.3, p], [4.0, f - g, 0.0, p]]:
			_muro(Vector3(x0, tramo[2], tramo[0]), Vector3(x0 + g, tramo[3], tramo[1]), claro)
	# El piso de arriba, macizo: no se entra, solo da altura. Ventanas pintadas
	_muro(Vector3(-w, p, -f), Vector3(w, h - 0.10, f), claro, &"hormigon", true)
	for lado: float in [-1.0, 1.0]:
		for k in 6:
			_bloque(Vector3(1.8, 1.3, 0.06), Vector3(-w + 2.6 + k * 3.76, p + 1.75, lado * (f + 0.01)), vidrio)
			_bloque(Vector3(2.0, 0.12, 0.16), Vector3(-w + 2.6 + k * 3.76, p + 1.05, lado * (f + 0.03)), gris)
		_bloque(Vector3(w * 2.0 + 0.16, 0.26, 0.12), Vector3(0, p, lado * (f + 0.03)), muro)
	# Azotea con parapeto; el hueco de la escalera queda en el costado izquierdo
	_muro(Vector3(-w - 0.10, h - 0.10, -f - 0.10), Vector3(w + 0.10, h, f + 0.10), gris, &"hormigon", true)
	var alto := 1.05
	for lado: float in [-1.0, 1.0]:
		_muro(Vector3(-w - 0.10, h, lado * f - 0.15), Vector3(w + 0.10, h + alto, lado * f + 0.15), claro)
	_muro(Vector3(w - 0.20, h, -f), Vector3(w + 0.10, h + alto, f), claro)
	_muro(Vector3(-w - 0.10, h, -f), Vector3(-w + 0.20, h + alto, f - 2.1), claro)
	# Sacos en las esquinas de la azotea, un depósito de agua y la caseta
	var saco := Colores.tela(Color("9b8a63"))
	for x: float in [-w + 1.6, w - 1.6, 0.0]:
		for z: float in [-f + 0.75, f - 0.75]:
			if x < -w + 2.0 and z > 0.0:
				continue
			_chocar(Vector3(2.2, 1.35, 0.5), Transform3D(Basis(), Vector3(x, h + 0.67, z)), &"saco")
			for fila in 4:
				for k in 4 - fila % 2:
					_molde.poner(Molde.bloque(Vector3(0.52, 0.30, 0.40), 3.4), saco, Transform3D(Basis(Vector3.UP, 0.06 * (k - 1)), Vector3(x - 0.80 + (k + (fila % 2) * 0.5) * 0.54, h + 0.17 + fila * 0.30, z)))
	_molde.poner(Molde.tubo([[0.0, 0.9, 0.9], [1.5, 0.9, 0.9], [1.7, 0.4, 0.4]], 2.0, 20), Colores.liso(Color("4d6d80"), 0.6), Transform3D(Basis(), Vector3(w - 4.6, h, -1.0)))
	_chocar(Vector3(1.6, 1.7, 1.6), Transform3D(Basis(), Vector3(w - 4.6, h + 0.85, -1.0)), &"metal")
	_escalera_de_afuera(w, f, h, gris)
	_sala(w, f)
	_letrero(f, p)
	# Muro bajo y sacos delante de la puerta
	for lado: float in [-1.0, 1.0]:
		var c := Vector3(lado * 5.2, 0, f + 5.0)
		c.y = _piso(c.x, c.z)
		_chocar(Vector3(3.4, 1.2, 0.6), Transform3D(Basis(), c + Vector3(0, 0.55, 0)), &"saco")
		for fila in 4:
			for k in 6:
				_molde.poner(Molde.bloque(Vector3(0.56, 0.30, 0.46), 3.4), saco, Transform3D(Basis(Vector3.UP, 0.05 * (k % 3 - 1)), c + Vector3(-1.45 + (k + (fila % 2) * 0.5) * 0.56, 0.13 + fila * 0.29, 0)))
	# Rampas de las dos puertas: el terreno queda más abajo que la losa
	_rampa(Vector3(0, 0, f), Vector3(0, 0, 1), 2.6, gris)
	_rampa(Vector3(-w + 3.7, 0, -f), Vector3(0, 0, -1), 1.6, gris)
	_molde.en(self)
	_muros.dibujar()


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


## Un tramo recto pegado al costado izquierdo, de atrás hacia adelante. Se choca con una rampa: se sube sin tropezar.
func _escalera_de_afuera(w: float, f: float, h: float, material: Material) -> void:
	var x := -w - 0.10 - ESCALERA * 0.5
	var z1 := f - 2.0                      # arriba, frente al hueco del parapeto
	var z0 := -f - 0.6
	var suelo := _piso(x, z0)
	var largo := z1 - z0
	var sube := h - suelo
	var giro := Basis(Vector3.RIGHT, -atan2(sube, largo))
	var medio := Vector3(x, (h + suelo) * 0.5, (z0 + z1) * 0.5)
	_chocar(Vector3(ESCALERA, 0.30, Vector2(largo, sube).length() + 0.3), Transform3D(giro, medio - giro.y * 0.15), &"hormigon")
	var n := 30
	for k in n:
		var t := (k + 0.5) / n
		var y := lerpf(suelo, h, (k + 1.0) / n)
		_bloque(Vector3(ESCALERA, 0.16, largo / n + 0.03), Vector3(x, y - 0.10, lerpf(z0, z1, t)), material)
	for k in 5:
		var t := (k + 0.6) / 5.0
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


## Camas, biombos, un mostrador y la caja de suministros.
func _sala(w: float, f: float) -> void:
	var metal := Colores.metal()
	var sabana := Colores.tela(Color("d9d6cb"))
	var manta := Colores.tela(Color("6f8794"))
	for i in 10:
		var atras := i < 5
		var x := -w + 6.4 + (i % 5) * 3.6
		var z := -f + 1.6 if atras else f - 1.6
		if not atras and absf(x) < 2.2:
			continue
		camas.append(Transform3D(Basis(Vector3.UP, 0.0 if atras else PI), Vector3(x, 0.56, z)))
		_chocar(Vector3(0.95, 0.6, 2.0), Transform3D(Basis(), Vector3(x, 0.3, z)))
		_bloque(Vector3(0.92, 0.10, 1.96), Vector3(x, 0.36, z), metal)
		for q: Vector2 in [Vector2(-0.4, -0.9), Vector2(0.4, -0.9), Vector2(-0.4, 0.9), Vector2(0.4, 0.9)]:
			_bloque(Vector3(0.05, 0.36, 0.05), Vector3(x + q.x, 0.18, z + q.y), metal)
		_molde.poner(Molde.bloque(Vector3(0.88, 0.16, 1.90), 6.0), sabana, Transform3D(Basis(), Vector3(x, 0.47, z)))
		_molde.poner(Molde.bloque(Vector3(0.92, 0.10, 1.15), 5.0), manta, Transform3D(Basis(), Vector3(x, 0.55, z + (0.36 if atras else -0.36))))
		var cabecera := -0.72 if atras else 0.72
		_molde.poner(Molde.bloque(Vector3(0.60, 0.12, 0.34), 3.4), sabana, Transform3D(Basis(), Vector3(x, 0.60, z + cabecera)))
		_bloque(Vector3(0.92, 0.55, 0.05), Vector3(x, 0.72, z + cabecera * 1.36), metal)
	for x: float in [-3.0, 4.2]:
		_muro(Vector3(x - 0.03, 0.15, -1.0), Vector3(x + 0.03, 1.85, 1.0), Colores.tela(Color("8fb3ad")), &"tela", true)
	# Zócalo pintado y techo más oscuro, para que las paredes no se fundan con el piso
	var verde := Colores.liso(Color("7f9a8c"), 0.8)
	var rodapie := Colores.liso(Color("565b57"), 0.8)
	for lado: float in [-1.0, 1.0]:
		for tramo: Array in ([[-w + 0.3, -w + 1.6], [-w + 1.6, w - 0.3]] if lado < 0.0 else [[-w + 0.3, -1.3], [1.3, w - 0.3]]):
			if lado < 0.0 and tramo[0] == -w + 1.6:
				tramo = [-w + 4.5, w - 0.3]
			var largo: float = (tramo[1] as float) - (tramo[0] as float)
			_bloque(Vector3(largo, 1.02, 0.03), Vector3(((tramo[0] as float) + (tramo[1] as float)) * 0.5, 0.51, lado * (f - 0.31)), verde)
			_bloque(Vector3(largo, 0.14, 0.05), Vector3(((tramo[0] as float) + (tramo[1] as float)) * 0.5, 0.07, lado * (f - 0.32)), rodapie)
		_bloque(Vector3(0.03, 1.02, f * 2.0 - 0.6), Vector3(lado * (w - 0.31), 0.51, 0), verde)
		_bloque(Vector3(0.05, 0.14, f * 2.0 - 0.6), Vector3(lado * (w - 0.32), 0.07, 0), rodapie)
	_bloque(Vector3(w * 2.0 - 0.6, 0.03, f * 2.0 - 0.6), Vector3(0, PLANTA - 0.02, 0), Colores.liso(Color("8b8878"), 0.95))
	_bloque(Vector3(w * 2.0 - 0.6, 0.02, f * 2.0 - 0.6), Vector3(0, 0.011, 0), Colores.liso(Color("8a8d86"), 0.7))
	# Columnas y luces
	for x: float in [-6.0, 0.0, 6.0]:
		_muro(Vector3(x - 0.2, 0, -0.2), Vector3(x + 0.2, PLANTA, 0.2), Colores.liso(_color, 0.9), &"hormigon", true)
	var blanca := _tubos
	blanca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blanca.albedo_color = Color("fff3d6")
	for x: float in [-8.0, 3.0]:
		_bloque(Vector3(1.6, 0.06, 0.22), Vector3(x, PLANTA - 0.08, 0), blanca)
		var luz := OmniLight3D.new()
		luz.light_color = Color(1.0, 0.94, 0.82)
		luz.light_energy = 1.7
		luz.omni_range = 11.0
		luz.position = Vector3(x, PLANTA - 0.6, 0)
		add_child(luz)
		_luces.append(luz)
	# La caja de suministros, a la izquierda de la puerta
	var caja := Vector3(-w + 2.4, 0, 2.6)
	_chocar(Vector3(1.6, 0.8, 0.9), Transform3D(Basis(), caja + Vector3(0, 0.4, 0)))
	_molde.poner(Molde.bloque(Vector3(1.6, 0.72, 0.9), 14.0), Colores.liso(Color("4d5638"), 0.7), Transform3D(Basis(), caja + Vector3(0, 0.36, 0)))
	_molde.poner(Molde.bloque(Vector3(1.66, 0.08, 0.96), 14.0), Colores.liso(Color("3f472e"), 0.7), Transform3D(Basis(), caja + Vector3(0, 0.76, 0)))
	_bloque(Vector3(0.7, 0.16, 0.02), caja + Vector3(0, 0.40, 0.46), Colores.liso(Color("d0c27a"), 0.7))
	suministros = to_global(caja + Vector3(0, 0.5, 0))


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
	_bloque(Vector3(7.0, 1.10, 0.10), Vector3(0, p + 0.05, f + 0.12), blanco)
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


## No tiene puertas que abrir.
func puerta() -> Vector3:
	return Vector3(0, -9999, 0)


func adentro(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < TAMANO.x * 0.5 and absf(l.z) < TAMANO.z * 0.5 and l.y < PLANTA + 0.1


## Metros que faltan para tocar una de sus paredes.
func falta(p: Vector3) -> float:
	var l := to_local(p)
	return Vector2(maxf(0.0, absf(l.x) - TAMANO.x * 0.5), maxf(0.0, absf(l.z) - TAMANO.z * 0.5)).length()
