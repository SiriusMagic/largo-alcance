class_name Colores
extends RefCounted
## Colores y materiales. Los PBR (roca, adobe, madera, acero) se fabrican al abrir el juego:
## el color, el relieve y la aspereza salen de ruido calculado, sin una sola imagen guardada.

const TINTA := Color("141414")
const ROJO := Color("ff4b33")
const CREMA := Color("f3e6cf")
const VERDE := Color("9fd66b")

static var _guardados := {}


static func mate(color: Color, sin_luz := false) -> StandardMaterial3D:
	var clave := [color, sin_luz]
	if not _guardados.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 1.0
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if sin_luz:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_guardados[clave] = m
	return _guardados[clave]


static func roca() -> StandardMaterial3D:
	return _pbr("roca", Color("a5846a"), 0.45, 0.55, 5.0, 0.92, 0.0)


static func adobe(tono: float) -> StandardMaterial3D:
	return _pbr("adobe", Color("c99a68").lerp(Color("b3784f"), snappedf(tono, 0.25)), 0.32, 0.30, 2.2, 0.95, 0.0)


static func madera() -> StandardMaterial3D:
	return _pbr("madera", Color("4a3526"), 1.4, 0.5, 3.0, 0.85, 0.0)


## Acero pintado: crema gastada, con algo de brillo.
static func placa() -> StandardMaterial3D:
	return _pbr("placa", CREMA, 0.9, 0.14, 0.8, 0.55, 0.25)


static func acero_golpeado() -> StandardMaterial3D:
	return _pbr("golpe", Color("56524c"), 6.0, 0.4, 3.0, 0.35, 0.9)


static func metal() -> StandardMaterial3D:
	return _pbr("metal", Color("26282a"), 5.0, 0.22, 0.8, 0.52, 0.55, false)


static func laton() -> StandardMaterial3D:
	return _pbr("laton", Color("c79a4c"), 6.0, 0.18, 0.5, 0.35, 0.25, false)


static func cobre() -> StandardMaterial3D:
	return _pbr("cobre", Color("b8703f"), 6.0, 0.18, 0.5, 0.35, 0.25, false)


## Lona y cordura de un solo color.
static func tela(color: Color, escala := 7.0) -> StandardMaterial3D:
	return _pbr("tela", color, escala, 0.26, 2.0, 0.95, 0.0, false)


static func polimero() -> StandardMaterial3D:
	return _pbr("polimero", Color("34363a"), 2.0, 0.16, 0.7, 0.62, 0.1, false)


## Color parejo con un poco de brillo: plástico, papel, piel.
static func liso(color: Color, aspereza := 0.7, metal := 0.0) -> StandardMaterial3D:
	var clave := ["liso", color, aspereza, metal]
	if not _guardados.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = aspereza
		m.metallic = metal
		m.metallic_specular = 0.4
		_guardados[clave] = m
	return _guardados[clave]


# --- Las armas: el tono del vértice marca los cantos gastados y lo hondo (ver Perfil) -------------

## Una copia de ese material que mira el color de los vértices. Cuenta como metal si el otro lo era.
static func con_cantos(m: StandardMaterial3D, es_de_metal := false) -> StandardMaterial3D:
	var clave := ["cantos", m]
	if not _guardados.has(clave):
		var otro := m.duplicate() as StandardMaterial3D
		otro.vertex_color_use_as_albedo = true
		# El tono de base de Perfil apaga el color: se devuelve lo que quita
		var c := m.albedo_color.srgb_to_linear() / Perfil.BASE.r
		c.a = 1.0
		otro.albedo_color = c.linear_to_srgb()
		if es_de_metal or es_metal(m):
			otro.set_meta(&"metal", true)
		_guardados[clave] = otro
	return _guardados[clave]


static func es_metal(m: Material) -> bool:
	return m != null and (m == metal() or m.has_meta(&"metal"))


## Acero pavonado o fosfatado: grano muy fino, brillo apagado.
static func pavon(color := Color("33363a"), aspereza := 0.46, brillo := 0.42) -> StandardMaterial3D:
	var clave := ["pavon", color, aspereza]
	if not _guardados.has(clave):
		var m := _pbr("pavon", color, 26.0, 0.10, 0.35, aspereza, brillo, false).duplicate() as StandardMaterial3D
		m.metallic_specular = 0.55
		_guardados[clave] = con_cantos(m, true)
	return _guardados[clave]


static func plastico(color := Color("303337")) -> StandardMaterial3D:
	return con_cantos(_pbr("plastico", color, 30.0, 0.08, 0.6, 0.66, 0.0, false))


## Cachas y empuñaduras: rombos finos en relieve.
static func picado(color := Color("26282b")) -> StandardMaterial3D:
	return con_cantos(_pbr("picado", color, 44.0, 0.30, 5.0, 0.80, 0.0, false))


## Nogal aceitado, con la veta a lo largo del arma.
static func nogal(color := Color("70421f"), de_mango := false) -> StandardMaterial3D:
	var clave := ["nogal", color, de_mango]
	if not _guardados.has(clave):
		var m := _pbr("nogal", color, 7.0, 0.62, 0.8, 0.46, 0.0, false).duplicate() as StandardMaterial3D
		m.uv1_scale = Vector3(26.0, 26.0, 3.2) if de_mango else Vector3(26.0, 3.2, 26.0)
		m.metallic_specular = 0.5
		_guardados[clave] = con_cantos(m)
	return _guardados[clave]


## Camuflaje: tres capas de manchas de ruido sobre un fondo arena, y la trama de la tela en el relieve.
static func camuflaje(escala := 2.6, patron := &"arido") -> StandardMaterial3D:
	var clave := "camuflaje%.2f%s" % [escala, patron]
	if _guardados.has(clave):
		return _guardados[clave]
	if escala != 2.6:
		var otro := camuflaje(2.6, patron).duplicate() as StandardMaterial3D
		otro.uv1_scale = Vector3.ONE * escala
		_guardados[clave] = otro
		return otro
	var capas: Array[PackedByteArray] = []
	for i in 3:
		var ruido := FastNoiseLite.new()
		ruido.seed = 40 + i
		ruido.frequency = [0.020, 0.026, 0.036][i]
		ruido.fractal_octaves = 3
		var imagen := ruido.get_seamless_image(192, 192)
		imagen.convert(Image.FORMAT_L8)
		capas.append(imagen.get_data())
	var tonos: Array[Color] = []
	for t: String in Vestuario.PATRONES[patron].tonos:
		tonos.append(Color(t))
	var datos := PackedByteArray()
	datos.resize(192 * 192 * 3)
	for i in 192 * 192:
		var c := tonos[0]
		if capas[0][i] > 138:
			c = tonos[1]
		if capas[1][i] > 164:
			c = tonos[2]
		if capas[2][i] < 78:
			c = tonos[3]
		datos[i * 3] = int(c.r8)
		datos[i * 3 + 1] = int(c.g8)
		datos[i * 3 + 2] = int(c.b8)
	var m := tela(Color.WHITE).duplicate() as StandardMaterial3D
	m.albedo_color = Color.WHITE
	m.albedo_texture = _textura(Image.create_from_data(192, 192, false, Image.FORMAT_RGB8, datos))
	m.uv1_scale = Vector3.ONE * 2.6
	_guardados[clave] = m
	return m


## Bandera de EE. UU. en tonos apagados, como un parche bordado.
static func parche() -> StandardMaterial3D:
	if _guardados.has("parche"):
		return _guardados["parche"]
	var imagen := Image.create_empty(78, 46, false, Image.FORMAT_RGB8)
	imagen.fill(Color("6b6448"))
	for y in 39:
		var roja := (y / 3) % 2 == 0
		for x in 70:
			var c := Color("8e3f38") if roja else Color("cfc6ae")
			if x < 30 and y < 21:
				c = Color("2f3a52")
				if x % 5 == 2 and y % 4 == 2:
					c = Color("cfc6ae")
			imagen.set_pixel(x + 4, y + 3, c * (0.93 + 0.07 * ((x + y) % 2)))
	var m := StandardMaterial3D.new()
	m.albedo_texture = _textura(imagen)
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_guardados["parche"] = m
	return m


## Parches de baja visibilidad: un escudo con tres cumbres, o una rosa de los vientos. Dibujados punto a punto.
static func parche_propio(cual: StringName) -> StandardMaterial3D:
	if cual == &"bandera":
		return parche()
	if _guardados.has(cual):
		return _guardados[cual]
	var imagen := Image.create_empty(96, 96, false, Image.FORMAT_RGBA8)
	var fondo := Color("a08c62")
	var tinta := Color("2c2a22")
	for y in 96:
		for x in 96:
			var p := Vector2(x - 47.5, y - 47.5) / 48.0
			var c := Color(0, 0, 0, 0)
			var borde := 0.0
			if cual == &"cumbre":
				# Escudo: recto arriba y en punta abajo
				var medio := 0.78 if p.y < 0.1 else 0.78 * sqrt(maxf(0.0, 1.0 - pow((p.y - 0.1) / 0.86, 2.0)))
				borde = minf(medio - absf(p.x), minf(p.y + 0.90, 0.95 - p.y))
			else:
				borde = 0.92 - p.length()
			if borde > 0.0:
				c = fondo * (0.92 + 0.08 * ((x + y) % 2))
				c.a = 1.0
				if borde < 0.09:
					c = tinta
				elif cual == &"cumbre":
					for m: Array in [[-0.34, 0.02, 0.42], [0.30, -0.06, 0.46], [0.0, -0.42, 0.62]]:
						var cae: float = (p.y - (m[1] as float)) - absf(p.x - (m[0] as float)) * 1.35
						if cae > 0.0 and cae < 0.11 and p.y < 0.40:
							c = tinta
					if p.y > 0.50 and p.y < 0.57 and absf(p.x) < 0.34:
						c = tinta
				else:
					var a := p.angle()
					var punta := 0.20 + 0.52 * pow(absf(cos(a * 2.0)), 9.0)
					if p.length() < punta and p.length() > 0.10:
						c = tinta
			imagen.set_pixel(x, y, c)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _textura(imagen)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_guardados[cual] = m
	return m


## `escala`: repeticiones por metro. `mancha`: cuánto varía el color. `relieve`: fuerza de la normal.
static func _pbr(nombre: String, color: Color, escala: float, mancha: float, relieve: float, aspereza: float, metal: float, en_mundo := true) -> StandardMaterial3D:
	var clave := [nombre, color, escala]
	if _guardados.has(clave):
		return _guardados[clave]
	# Las texturas se hacen una vez por material; el color se pone encima
	var claves := ["texturas", nombre]
	if not _guardados.has(claves):
		_guardados[claves] = _hacer_texturas(nombre, mancha, relieve, aspereza)
	var texturas: Array = _guardados[claves]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = texturas[0]
	m.normal_enabled = true
	m.normal_texture = texturas[1]
	m.roughness_texture = texturas[2]
	m.metallic = metal
	m.metallic_specular = 0.35
	m.uv1_triplanar = true
	m.uv1_world_triplanar = en_mundo
	m.uv1_scale = Vector3.ONE * escala
	_guardados[clave] = m
	return m


static func _textura(imagen: Image) -> ImageTexture:
	imagen.generate_mipmaps()
	return ImageTexture.create_from_image(imagen)


static func _hacer_texturas(nombre: String, mancha: float, relieve: float, aspereza: float) -> Array:
	var ruido := FastNoiseLite.new()
	ruido.seed = nombre.hash() % 1000
	ruido.noise_type = FastNoiseLite.TYPE_CELLULAR if nombre == "roca" else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.016 if nombre == "roca" else 0.022
	ruido.fractal_octaves = 4
	if nombre in ["pavon", "plastico"]:
		ruido.frequency = 0.09
	var alturas := ruido.get_seamless_image(256, 256)
	alturas.convert(Image.FORMAT_L8)
	if nombre == "picado":
		# Ocho rombos por lado, cada uno una pirámide con la punta roma
		for y in 256:
			for x in 256:
				var u := absf(fposmod((x + y) / 32.0, 1.0) - 0.5) * 2.0
				var v := absf(fposmod((x - y) / 32.0, 1.0) - 0.5) * 2.0
				var h := clampf((1.0 - maxf(u, v)) * 1.7, 0.0, 1.0)
				alturas.set_pixel(x, y, Color(h, h, h))
	var datos := alturas.get_data()
	var tono := PackedByteArray()
	var aspero := PackedByteArray()
	tono.resize(datos.size())
	aspero.resize(datos.size())
	for i in datos.size():
		var h := datos[i] / 255.0
		tono[i] = int(255.0 * (1.0 - mancha * (1.0 - h)))
		aspero[i] = int(255.0 * clampf(aspereza + (h - 0.5) * 0.35, 0.05, 1.0))
	var normal := alturas.duplicate() as Image
	normal.convert(Image.FORMAT_RGBA8)
	normal.bump_map_to_normal_map(relieve)
	return [_textura(Image.create_from_data(256, 256, false, Image.FORMAT_L8, tono)), _textura(normal),
		_textura(Image.create_from_data(256, 256, false, Image.FORMAT_L8, aspero))]
