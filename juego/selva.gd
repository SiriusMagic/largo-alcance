class_name Selva
extends RefCounted
## El mapa del Amazonas: un río que serpentea, lomas bajas, bosque cerrado, un claro donde bajas y un campamento junto al agua.
## La bruma corta la vista a unos 400 m, y eso mismo le quita trabajo al teléfono.

const SEMILLA := 404
const CLARO := Vector2(0, 1088)             ## donde empiezas y te recogen
const CAMPO := Vector2(-20, 470)            ## el campamento de los contrabandistas
const MUELLE := Vector2(-150, 700)          ## unas cabañas junto al río
const CLAROS: Array = [[CLARO, 46.0], [CAMPO, 52.0], [MUELLE, 30.0], [Vector2(190, 760), 26.0], [Vector2(150, 330), 28.0], [Vector2(-300, 420), 22.0]]
const AGUA := -1.0                          ## a qué altura está el río
const ANCHO := 13.0                         ## medio ancho del cauce
const MEDIO := 768.0                        ## se dibuja hasta aquí a cada lado, y de NORTE a SUR
const NORTE := -256.0
const SUR := 1536.0

static var _datos: TerrenoDatos
var mundo: Mundo


## Por dónde va el río en cada z.
static func rio(z: float) -> float:
	return -190.0 + 78.0 * sin(z / 165.0) + 34.0 * sin(z / 71.0 + 1.3)


## Altura del terreno, calculada una sola vez.
static func datos() -> TerrenoDatos:
	if _datos != null:
		return _datos
	_datos = TerrenoDatos.new()
	_datos.alturas.resize((TerrenoDatos.LADO + 1) * (TerrenoDatos.LARGO + 1))
	var lomas := FastNoiseLite.new()
	lomas.seed = SEMILLA
	lomas.frequency = 1.0 / 240.0
	lomas.fractal_octaves = 3
	for iz in TerrenoDatos.LARGO + 1:
		var z := iz * TerrenoDatos.CELDA - TerrenoDatos.MITAD
		if z < NORTE - 40.0 or z > SUR + 40.0:
			continue
		for ix in TerrenoDatos.LADO + 1:
			var x := ix * TerrenoDatos.CELDA - TerrenoDatos.MITAD
			if absf(x) > MEDIO + 40.0:
				continue
			var h := 5.0 + 13.0 * maxf(-0.25, lomas.get_noise_2d(x, z)) + 9.0 * smoothstep(120.0, 420.0, absf(x - rio(z)))
			for c: Array in CLAROS:
				var d := Vector2(x, z).distance_to(c[0])
				h = lerpf(3.4 if c[0] != CLARO else 7.0, h, smoothstep((c[1] as float) * 0.8, (c[1] as float) * 1.9, d))
			var orilla := absf(x - rio(z))
			h = lerpf(-2.1, h, smoothstep(ANCHO * 0.55, ANCHO * 3.0, orilla))
			# Los bordes suben para que no se vea dónde acaba el mapa
			h += 34.0 * smoothstep(MEDIO - 170.0, MEDIO, absf(x)) + 34.0 * maxf(smoothstep(NORTE + 170.0, NORTE, z), smoothstep(SUR - 170.0, SUR, z))
			_datos.alturas[iz * (TerrenoDatos.LADO + 1) + ix] = h
	return _datos


func cielo_abierto(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	if absf(p.x - rio(p.z)) < ANCHO + 5.0:
		return 0.85
	for c: Array in CLAROS:
		if q.distance_to(c[0]) < (c[1] as float) - 4.0:
			return 1.0
	return 0.25


func construir(m: Mundo) -> void:
	mundo = m
	m.datos = datos()
	m.aire_espeso = 16.0
	m.cerca = CERCA
	m.menudo_hasta = [95.0, 220.0]
	m.limite = MEDIO - 130.0
	_terreno()
	_agua()
	_cabanas()
	_plantas()
	m.cesped = Cesped.new(m, m._material_hierba)
	m.cesped.visible = false
	m.add_child(m.cesped)


func _terreno() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://juego/terreno_selva.gdshader")
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.02
	ruido.fractal_octaves = 4
	var imagen := ruido.get_seamless_image(256, 256)
	imagen.generate_mipmaps()
	material.set_shader_parameter("grano", ImageTexture.create_from_image(imagen))
	var claros := PackedVector3Array()
	for c: Array in CLAROS:
		claros.append(Vector3((c[0] as Vector2).x, (c[0] as Vector2).y, c[1]))
	material.set_shader_parameter("claros", claros)
	mundo._material_suelo = material
	var n := TerrenoDatos.CELDAS_TROZO
	for tz in range(int((NORTE + TerrenoDatos.MITAD) / 256.0), int((SUR + TerrenoDatos.MITAD) / 256.0)):
		for tx in range(int((TerrenoDatos.MITAD - MEDIO) / 256.0), int((TerrenoDatos.MITAD + MEDIO) / 256.0)):
			var centro := Vector3((tx + 0.5) * 256.0 - TerrenoDatos.MITAD, 0, (tz + 0.5) * 256.0 - TerrenoDatos.MITAD)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for iz in n + 1:
				for ix in n + 1:
					var gx := tx * n + ix
					var gz := tz * n + iz
					var d := mundo.datos
					st.set_normal(Vector3(d.en(gx - 1, gz) - d.en(gx + 1, gz), TerrenoDatos.CELDA * 2.0, d.en(gx, gz - 1) - d.en(gx, gz + 1)).normalized())
					st.add_vertex(d.punto(gx, gz) - centro)
			for iz in n:
				for ix in n:
					var a := iz * (n + 1) + ix
					for i: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
						st.add_index(i)
			var malla := st.commit()
			var trozo := MeshInstance3D.new()
			trozo.mesh = malla
			trozo.material_override = material
			trozo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			trozo.position = centro
			mundo.add_child(trozo)
			var forma := CollisionShape3D.new()
			forma.shape = malla.create_trimesh_shape()
			forma.position = centro
			mundo._cuerpo.add_child(forma)


func _agua() -> void:
	var agua := ShaderMaterial.new()
	agua.shader = preload("res://juego/rio.gdshader")
	agua.set_shader_parameter("grano", mundo._material_suelo.get_shader_parameter("grano"))
	mundo._material_agua = agua
	# Una cinta que sigue el cauce
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := NORTE
	while z < SUR:
		var a := rio(z)
		var b := rio(z + 16.0)
		var w := ANCHO * 2.1
		st.set_normal(Vector3.UP)
		for v: Array in [[a - w, z, 0.0], [a + w, z, 1.0], [b - w, z + 16.0, 0.0], [a + w, z, 1.0], [b + w, z + 16.0, 1.0], [b - w, z + 16.0, 0.0]]:
			st.set_uv(Vector2(v[2], v[1] * 0.02))
			st.add_vertex(Vector3(v[0], AGUA, v[1]))
		if z > 0.0 and z < 1300.0:
			mundo.fuentes.append(Vector3(rio(z + 8.0), ANCHO + 4.0, z + 8.0))
		z += 16.0
	var cinta := MeshInstance3D.new()
	cinta.mesh = st.commit()
	cinta.material_override = agua
	cinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mundo.add_child(cinta)


func _cabanas() -> void:
	var lista: Array = [
		[CAMPO + Vector2(-24, -14), 0.5, [&"cajon_municion", &"armario", &"cama"], false], [CAMPO + Vector2(4, -30), -0.2, [&"cajones", &"cama", &"despensa"], true],
		[CAMPO + Vector2(28, -8), -1.1, [&"cajones", &"armario", &"cajon_municion"], false], [CAMPO + Vector2(18, 24), 2.6, [&"despensa", &"cama", &"cajones"], true],
		[MUELLE + Vector2(8, -10), 0.9, [&"cajones", &"cama", &"despensa"], true], [MUELLE + Vector2(16, 12), 1.9, [&"cajon_municion", &"armario"], false],
		[Vector2(190, 752), -0.7, [&"cajones", &"despensa", &"cama"], true]]
	for i in lista.size():
		mundo._cajas.append(lista[i][0])
		mundo.abrir_casa(lista[i][0], lista[i][1], lista[i][2], lista[i][3], 20 + i, true)


## Árboles altos de tronco recto, palmeras, helechos y matorral. Tres copas, todas opacas.
func _plantas() -> void:
	var m := mundo
	m._material_hierba = ShaderMaterial.new()
	m._material_hierba.shader = preload("res://juego/hierba.gdshader")
	m._material_hierba.set_shader_parameter("color", Color(0.30, 0.40, 0.16))
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 1
	var altos: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var helechos: Array[Transform3D] = []
	var matas: Array[Transform3D] = []
	var cuerpos := {}
	var sitio := func(x: float, z: float, tam: float) -> bool:
		if absf(x - rio(z)) < ANCHO + 5.0 + tam or m._hay_casa(x, z, tam):
			return false
		return not CLAROS.any(func(c: Array) -> bool: return Vector2(x, z).distance_to(c[0]) < (c[1] as float) + tam)
	# Una cuadrícula movida al azar: tupido sin que dos troncos queden pegados
	var z := 40.0
	while z < 1400.0:
		var x := -620.0
		while x < 620.0:
			var px := x + azar.randf_range(-5.0, 5.0)
			var pz := z + azar.randf_range(-5.0, 5.0)
			x += 12.5
			# Más allá de donde se juega, solo el borde
			if azar.randf() < 0.12 or not sitio.call(px, pz, 2.0):
				continue
			var alto := azar.randf_range(13.0, 22.0)
			var cual := 2 if azar.randf() < 0.16 else azar.randi() % 2
			if cual == 2:
				alto *= 0.62
			var y := m.altura(px, pz)
			(altos[cual] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(alto * azar.randf_range(0.85, 1.1), alto, alto * azar.randf_range(0.85, 1.1))), Vector3(px, y - 0.2, pz)))
			var cuadro := Vector2i(floori(px / 128.0), floori(pz / 128.0))
			if not cuerpos.has(cuadro):
				cuerpos[cuadro] = StaticBody3D.new()
			var forma := CollisionShape3D.new()
			var cil := CylinderShape3D.new()
			cil.radius = alto * 0.021
			cil.height = alto * 0.7
			forma.shape = cil
			forma.position = Vector3(px, y + alto * 0.35, pz)
			(cuerpos[cuadro] as StaticBody3D).add_child(forma)
			if cual < 2 and alto > 17.5:
				m.guaridas.append(Vector3(px, pz, 0.55))
		z += 12.5
	for cuadro: Vector2i in cuerpos:
		m.add_child(cuerpos[cuadro])
	# Palmas jóvenes a media altura
	for i in 1500:
		var px := azar.randf_range(-430.0, 430.0)
		var pz := azar.randf_range(150.0, 1240.0)
		if sitio.call(px, pz, 0.5):
			var alto := azar.randf_range(3.2, 6.5)
			(altos[2] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(alto * 1.25, alto, alto * 1.25)), Vector3(px, m.altura(px, pz) - 0.1, pz)))
	# Sotobosque
	for i in 26000:
		var px := azar.randf_range(-430.0, 430.0)
		var pz := azar.randf_range(150.0, 1240.0)
		if not sitio.call(px, pz, -3.0 if i % 3 > 0 else -9.0):
			continue
		var t := azar.randf_range(0.7, 1.5)
		var donde := Vector3(px, m.altura(px, pz) - 0.05, pz)
		if i % 5 < 3:
			helechos.append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(t, t * 0.9, t)), donde))
		else:
			matas.append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(t * 1.3, t * 1.25, t * 1.3)), donde))
		m._tapan[Vector2i(floori(px / 2.0), floori(pz / 2.0))] = true
	var copas: Array = [[PlantaSelva.gigante(3), Color("3c5a26")], [PlantaSelva.gigante(9), Color("4a6a2e")], [PlantaSelva.palmera(4), Color("52722f")]]
	for i in 3:
		for cual: int in 2:
			var lejana := PlantaSelva.palmera_lejos(copas[i][1]) if i == 2 else PlantaSelva.bulto(copas[i][1], 5 + i)
			for nodo in m._sembrar(copas[i][0] if cual == 0 else lejana, altos[i], Color.WHITE, Planta.material(), false, 56.0):
				if cual == 1:
					nodo.visibility_range_begin = CERCA
					nodo.visibility_range_end = 480.0
				m._dobles.append([nodo, cual])
	m._sembrar(PlantaSelva.helecho(6), helechos, Color.WHITE, Planta.material(), true, 64.0)
	m._sembrar(PlantaSelva.mata(7), matas, Color.WHITE, Planta.material(), true, 64.0)
	m.ver_detalle_lejano(false)


const CERCA := 72.0
