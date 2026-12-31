class_name Selva
extends RefCounted
## El mapa del Amazonas: un río que serpentea, lomas bajas, bosque cerrado, un claro donde bajas y un campamento junto al agua.
## La bruma corta la vista a unos 400 m, y eso mismo le quita trabajo al teléfono.

const SEMILLA := 404
const CLARO := Vector2(0, 1088)             ## donde empiezas y te recogen
const CAMPO := Vector2(-20, 470)            ## el campamento de los contrabandistas
const MUELLE := Vector2(-150, 700)          ## unas cabañas junto al río
const BAJADA := Vector2(60, 2468)           ## donde te deja el helicóptero: a 2 km del campamento
const CLAROS: Array = [[CLARO, 46.0], [CAMPO, 52.0], [MUELLE, 30.0], [Vector2(190, 760), 26.0], [Vector2(150, 330), 28.0], [Vector2(-300, 420), 22.0], [BAJADA, 40.0]]
const AGUA := -1.0                          ## a qué altura está el río
const ANCHO := 13.0                         ## medio ancho del cauce
const MEDIO := 768.0                        ## se dibuja hasta aquí a cada lado, y de NORTE a SUR
const NORTE := -256.0
const SUR := 2816.0

## La otra cara del mismo mapa: una finca con potrero, y una loma con un cuarto en ruinas desde donde se la ve entera.
const FINCA := CAMPO
const POSTE := Vector2(12, 1036)            ## donde se levanta el cuarto: a unos 570 m de la casa
const CLAROS_FINCA: Array = [[CLARO, 44.0], [FINCA, 72.0], [Vector2(-16, 575), 56.0], [Vector2(-12, 660), 54.0], [Vector2(-8, 745), 52.0], [Vector2(-4, 830), 48.0], [Vector2(2, 910), 42.0], [Vector2(8, 980), 36.0],
	[Vector2(66, 462), 15.0], [Vector2(96, 455), 13.0], [Vector2(128, 446), 13.0], [Vector2(160, 436), 13.0], [Vector2(192, 428), 13.0]]
const SE_VE_LA_FINCA := 690.0               ## metros: desde la loma, hasta la fila de árboles que cierra el potrero
## Tierra pisada: el patio, delante de cada casa y por donde salen los carros. [x, z, radio]
const PATIO: Array[Vector3] = [Vector3(-36, 455, 9), Vector3(-7, 451, 9), Vector3(20, 459, 8), Vector3(41, 483, 9), Vector3(-64, 479, 7), Vector3(-16, 466, 15), Vector3(12, 470, 13), Vector3(33, 494, 8), Vector3(52, 476, 6), Vector3(68, 463, 6), Vector3(84, 457, 5), Vector3(100, 453, 5)]

## Y otra más: la casa de la orilla. El río va ancho y hondo, y la casa queda en un claro sobre la ribera.
const QUINTA := Vector2(-146, 1010)         ## el centro de la casa
const EMBARCADERO := Vector2(-182, 990)     ## el muelle de tablas
const COBERTIZO := Vector2(-157, 938)       ## el de los botes
const LLEGADA := Vector2(-145.5, 1200)      ## donde empiezas, ya en el agua
const BOTE := Vector2(-262, 836)            ## el tuyo, escondido río abajo en la otra orilla
const HONDO_RIBERA := -4.0
const CLAROS_RIBERA: Array = [[QUINTA, 26.0], [Vector2(-160, 992), 16.0], [Vector2(-160, 1030), 14.0], [Vector2(-154, 966), 14.0], [COBERTIZO, 15.0], [Vector2(-116, 996), 14.0], [Vector2(-112, 966), 12.0], [Vector2(-104, 938), 12.0], [Vector2(-84, 920), 11.0], [Vector2(-58, 910), 11.0], [Vector2(-30, 906), 11.0], [Vector2(0, 904), 11.0], [Vector2(30, 904), 11.0], [BAJADA, 40.0]]
const PATIO_RIBERA: Array[Vector3] = [Vector3(-124, 1006, 11), Vector3(-118, 994, 8), Vector3(-114, 978, 6), Vector3(-112, 962, 6), Vector3(-108, 948, 6), Vector3(-101, 936, 6), Vector3(-90, 925, 6), Vector3(-76, 917, 6), Vector3(-58, 911, 6), Vector3(-164, 996, 6), Vector3(-155, 942, 7), Vector3(-158, 968, 5)]

static var con_finca := false               ## la elige Principal antes de armar el terreno
static var con_ribera := false
static var _hechos := {}                    ## cara -> alturas
var mundo: Mundo


## Cuánto más ancha es la cinta de agua.
static func ancho_de_mas() -> float:
	return 1.35 if con_ribera else 1.0


## Del centro del cauce a donde ya se pisa.
static func borde_del_agua() -> float:
	return 21.0 if con_ribera else ANCHO


## Cuál de las tres caras del mapa es la de esta partida.
static func cara() -> StringName:
	return &"ribera" if con_ribera else (&"finca" if con_finca else &"selva")


## Por dónde va el río en cada z.
static func rio(z: float) -> float:
	return -190.0 + 78.0 * sin(z / 165.0) + 34.0 * sin(z / 71.0 + 1.3)


## Altura del terreno, calculada una sola vez.
static func claros(cual := cara()) -> Array:
	return {&"finca": CLAROS_FINCA, &"ribera": CLAROS_RIBERA}.get(cual, CLAROS)


static func datos(cual := cara()) -> TerrenoDatos:
	if _hechos.has(cual):
		return _hechos[cual]
	var hechos := TerrenoDatos.new()
	_hechos[cual] = hechos
	var finca := cual == &"finca"
	var ribera := cual == &"ribera"
	var limpios := claros(cual)
	hechos.alturas.resize((TerrenoDatos.LADO + 1) * (TerrenoDatos.LARGO + 1))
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
			for c: Array in limpios:
				var d := Vector2(x, z).distance_to(c[0])
				h = lerpf((3.4 if c[0] != CLARO else 7.0) if not ribera or c[0] == BAJADA else 0.35, h, smoothstep((c[1] as float) * 0.8, (c[1] as float) * 1.9, d))
			if finca:
				h = lerpf(17.0, h, smoothstep(9.0, 44.0, Vector2(x, z).distance_to(POSTE)))
			var orilla := absf(x - rio(z))
			if ribera:
				h = lerpf(HONDO_RIBERA, h, smoothstep(11.0, 30.0, orilla))
			else:
				h = lerpf(-2.1, h, smoothstep(ANCHO * 0.55, ANCHO * 3.0, orilla))
				# Por el medio no se hace pie
				h -= 1.3 * (1.0 - smoothstep(ANCHO * 0.45, ANCHO * 1.15, orilla))
			# Los bordes suben para que no se vea dónde acaba el mapa
			h += 34.0 * smoothstep(MEDIO - 170.0, MEDIO, absf(x)) + 34.0 * maxf(smoothstep(NORTE + 170.0, NORTE, z), smoothstep(SUR - 170.0, SUR, z))
			hechos.alturas[iz * (TerrenoDatos.LADO + 1) + ix] = h
	return hechos


func cielo_abierto(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	if absf(p.x - rio(p.z)) < borde_del_agua() + 5.0:
		return 0.85
	for c: Array in claros():
		if q.distance_to(c[0]) < (c[1] as float) - 4.0:
			return 1.0
	return 0.25


func construir(m: Mundo) -> void:
	mundo = m
	m.datos = datos()
	m.aire_espeso = 1.25 if con_finca else (4.5 if con_ribera else 16.0)
	m.menudo_hasta = [95.0, 220.0]
	m.limite = MEDIO - 130.0
	_terreno()
	_agua()
	if con_finca:
		_finca()
	elif con_ribera:
		_ribera()
	else:
		_cabanas()
	mundo.levantar_ruinas()
	_plantas()
	_rocas()
	m._poner_retratos(110.0, 96.0)      # cuadros chicos: los de adelante tapan a los de atrás
	m.cesped = Cesped.new(m, m._material_cesped)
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
	var redondos := PackedVector3Array()
	for c: Array in claros():
		redondos.append(Vector3((c[0] as Vector2).x, (c[0] as Vector2).y, c[1]))
	while redondos.size() < 14:
		redondos.append(Vector3(0, -9999.0, 0))
	material.set_shader_parameter("claros", redondos)
	material.set_shader_parameter("cuantos", mini(14, claros().size() if con_finca or con_ribera else 6))
	if con_finca:
		material.set_shader_parameter("pisados", PATIO.size())
		material.set_shader_parameter("patio", PackedVector3Array(PATIO))
	elif con_ribera:
		material.set_shader_parameter("pisados", PATIO_RIBERA.size())
		material.set_shader_parameter("patio", PackedVector3Array(PATIO_RIBERA))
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
		var w := ANCHO * 2.1 * ancho_de_mas()
		st.set_normal(Vector3.UP)
		for v: Array in [[a - w, z, 0.0], [a + w, z, 1.0], [b - w, z + 16.0, 0.0], [a + w, z, 1.0], [b + w, z + 16.0, 1.0], [b - w, z + 16.0, 0.0]]:
			st.set_uv(Vector2(v[2], v[1] * 0.02))
			st.add_vertex(Vector3(v[0], AGUA, v[1]))
		if z > 0.0 and z < 2600.0:
			mundo.fuentes.append(Vector3(rio(z + 8.0), ANCHO * (1.6 if con_ribera else 1.0) + 4.0, z + 8.0))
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


## La casa con su vidrio al río, el muelle, el cobertizo de los botes y el camino por el que se va la camioneta.
func _ribera() -> void:
	quinta = Quinta.new()
	quinta.asentar(mundo)
	mundo.casas.append(quinta)
	mundo._cajas.append(QUINTA)
	mundo.add_child(quinta)
	mundo._cajas.append(COBERTIZO)
	mundo.abrir_casa(COBERTIZO, -1.35, [&"cajones", &"despensa"] as Array[StringName], false, 90, true)
	quinta.afueras()


var quinta: Quinta


## Las casas de la finca, con el nombre que les da el observador: [sitio, giro, muebles, con tejas, nombre].
const CASAS_FINCA: Array = [
	[Vector2(-36, 446), 0.06, [&"cama", &"despensa"], true, "la casa grande"], [Vector2(-8, 440), -0.05, [&"cajones", &"cama"], true, "la cocina"],
	[Vector2(20, 450), -0.12, [&"despensa"], false, "el galpón"], [Vector2(42, 474), -0.22, [&"cajones"], false, "la bodega"], [Vector2(-66, 470), 0.20, [&"cama"], false, "la casa del corral"]]
const CAMIONETA_FINCA := Vector2(33, 497)
## Por dónde sale la camioneta: el camino de tierra hacia el este, hasta que lo tapa el monte.
const SALIDA_FINCA: Array[Vector2] = [Vector2(44, 487), Vector2(56, 470), Vector2(72, 461), Vector2(96, 455), Vector2(128, 446), Vector2(160, 436), Vector2(196, 427)]

func _finca() -> void:
	for i in CASAS_FINCA.size():
		var d: Array = CASAS_FINCA[i]
		mundo._cajas.append(d[0])
		var c := mundo.abrir_casa(d[0], d[1], d[2], false, 60 + i, not d[3], d[3])
		mundo.puertas.append({"p": Vector2(c.puerta().x, c.puerta().z), "sale": Vector2(c.basis.z.x, c.basis.z.z).normalized(), "centro": d[0], "alto": 3.4 if d[3] else 3.0, "ancho": Casa.MEDIDA.x, "casa": c, "nombre": d[4]})
	_corral(Vector2(-62, 505), Vector2(13, 9))
	_cerca([Vector2(56, 520), Vector2(20, 541), Vector2(-26, 546), Vector2(-70, 530)])
	_trastos()


## Lo que hay en un patio: el tanque en su torre, leña, tambores y la ropa tendida. Todo a un lado de las casas, sin tapar puertas.
func _trastos() -> void:
	var m := Molde.new()
	var palo := Colores.madera()
	var en := func(x: float, z: float, y := 0.0) -> Vector3: return Vector3(x, mundo.altura(x, z) + y, z)
	# El tanque de agua, junto a la cocina
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var pata := Molde.barra(en.call(5.5 + x, 441 + z, -0.3), en.call(5.5 + x * 0.8, 441 + z * 0.8, 4.2), 0.09, 0.08, 6)
			m.poner(pata[0], palo, pata[1])
	m.poner(Molde.bloque(Vector3(2.2, 0.12, 2.2)), palo, Transform3D(Basis(), en.call(5.5, 441, 4.25)))
	m.poner(Molde.tubo([[0.0, 0.95, 0.95], [0.15, 1.0, 1.0], [1.5, 1.0, 1.0], [1.75, 0.55, 0.55], [1.82, 0.3, 0.3]], 2.0, 14), Colores.liso(Color("2f3d49"), 0.75), Transform3D(Basis(), en.call(5.5, 441, 4.3)))
	# Tambores y leña junto al galpón
	for d: Array in [[12.4, 452.0, Color("7a3524")], [12.6, 453.1, Color("35506a")], [49.6, 477.0, Color("35506a")], [50.0, 478.1, Color("6d6a58")]]:
		m.poner(Molde.tubo([[0.0, 0.29, 0.29], [0.3, 0.30, 0.30], [0.58, 0.30, 0.30], [0.88, 0.29, 0.29]], 2.0, 12), Colores.liso(d[2], 0.7), Transform3D(Basis(), en.call(d[0], d[1])))
	for k in 12:
		var x := -28.6 + (k % 4) * 0.30 + (0.15 if (k >> 2) % 2 == 1 else 0.0)
		m.poner(Molde.tubo([[0.0, 0.14, 0.14], [1.6, 0.13, 0.13]], 2.0, 7), palo, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), en.call(x, 445.0, 0.14 + (k >> 2) * 0.25)))
	# La ropa tendida
	var a: Vector3 = en.call(-22, 447.0, 1.9)
	var b: Vector3 = en.call(-15.5, 446.0, 1.9)
	for q: Vector3 in [a, b]:
		var poste := Molde.barra(q - Vector3(0, 2.2, 0), q, 0.06, 0.05, 6)
		m.poner(poste[0], palo, poste[1])
	var cuerda := Molde.barra(a, b, 0.012, 0.012, 4)
	m.poner(cuerda[0], palo, cuerda[1])
	var tonos := [Color("d9d4c6"), Color("7f3b34"), Color("4f6a80"), Color("c9b98c"), Color("d9d4c6")]
	for k in 5:
		var q := a.lerp(b, 0.14 + k * 0.18)
		m.poner(Molde.bloque(Vector3(0.75, 0.8 + 0.2 * (k % 2), 0.02)), Colores.mate(tonos[k]), Transform3D(Basis(Vector3.UP, 0.15), q - Vector3(0, 0.42 + 0.1 * (k % 2), 0)))
	m.en(mundo)


## Cuatro lados de postes con dos trancas. No detiene balas ni pasos: es baja y abierta.
func _corral(c: Vector2, medio: Vector2) -> void:
	_cerca([c + Vector2(-medio.x, -medio.y), c + Vector2(medio.x, -medio.y), c + medio, c + Vector2(-medio.x, medio.y), c + Vector2(-medio.x, -medio.y)])


func _cerca(puntos: Array) -> void:
	var m := Molde.new()
	var palo := Colores.madera()
	for k in puntos.size() - 1:
		var a: Vector2 = puntos[k]
		var b: Vector2 = puntos[k + 1]
		var n := maxi(1, roundi(a.distance_to(b) / 2.6))
		for i in n:
			var p := a.lerp(b, float(i) / n)
			var q := a.lerp(b, float(i + 1) / n)
			var de := Vector3(p.x, mundo.altura(p.x, p.y), p.y)
			var al := Vector3(q.x, mundo.altura(q.x, q.y), q.y)
			var poste := Molde.barra(de - Vector3(0, 0.3, 0), de + Vector3(0, 1.25, 0), 0.075, 0.065, 6)
			m.poner(poste[0], palo, poste[1])
			for alto: float in [0.55, 1.02]:
				var tranca := Molde.barra(de + Vector3(0, alto, 0), al + Vector3(0, alto, 0), 0.045, 0.045, 5)
				m.poner(tranca[0], palo, tranca[1])
	m.en(mundo)


## Árboles altos de tronco recto, palmeras, helechos y matorral. Tres copas, todas opacas.
func _plantas() -> void:
	var m := mundo
	# Verde musgo y verde húmedo, sobre el color de los claros
	m.materiales_de_pasto({"seco": Vector3(0.34, 0.43, 0.14), "verde": Vector3(0.19, 0.31, 0.085), "arena": Vector3(0.20, 0.22, 0.085), "pasto": Vector3(0.25, 0.32, 0.11)})
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 1
	var altos: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var helechos: Array[Transform3D] = []
	var matas: Array[Transform3D] = []
	var cuerpos := {}
	var sitio := func(x: float, z: float, tam: float) -> bool:
		if absf(x - rio(z)) < borde_del_agua() + 5.0 + tam or m._casa_ahi(x, z, tam):
			return false
		return not claros().any(func(c: Array) -> bool: return Vector2(x, z).distance_to(c[0]) < (c[1] as float) + tam)
	# Una cuadrícula movida al azar: tupido sin que dos troncos queden pegados
	var z := 40.0
	var orden := azar
	while z < SUR - 150.0:
		# El sur, por donde llegas, se siembra aparte: así el resto queda donde siempre estuvo
		if z >= 1400.0 and azar == orden:
			azar = RandomNumberGenerator.new()
			azar.seed = SEMILLA + 11
		var borde := 620.0 if z < 1400.0 else 480.0
		var x := -borde
		while x < borde:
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
			var lugar := Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(alto * azar.randf_range(0.85, 1.1), alto, alto * azar.randf_range(0.85, 1.1))), Vector3(px, y - 0.2, pz))
			if m._estorba_a_una_ruina(px, pz, 2.0):
				continue
			(altos[cual] as Array[Transform3D]).append(lugar)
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
			if cual < 2:
				m.copas.append(Vector3(px, y + alto * 0.86, pz))
				if alto > 17.5:
					m.guaridas.append(Vector3(px, pz, 0.55))
					_troncos.append(Vector3(px, alto, pz))
		z += 12.5
	var del_sur := azar
	azar = orden
	for cuadro: Vector2i in cuerpos:
		m.add_child(cuerpos[cuadro])
	# Palmas jóvenes a media altura
	for i in 2500:
		if i == 1500:
			azar = del_sur
		var px := azar.randf_range(-430.0, 430.0) if i < 1500 else azar.randf_range(-300.0, 300.0)
		var pz := azar.randf_range(150.0, 1240.0) if i < 1500 else azar.randf_range(1240.0, SUR - 190.0)
		if sitio.call(px, pz, 0.5):
			var alto := azar.randf_range(3.2, 6.5)
			var gira := azar.randf() * TAU
			if m._estorba_a_una_ruina(px, pz, 0.5):
				continue
			(altos[2] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, gira).scaled(Vector3(alto * 1.25, alto, alto * 1.25)), Vector3(px, m.altura(px, pz) - 0.1, pz)))
	if con_finca:
		for q: Vector2 in [Vector2(-50, 440), Vector2(-21, 434), Vector2(33, 441), Vector2(8, 431), Vector2(55, 466), Vector2(-79, 462), Vector2(-46, 432)]:
			var alto := 7.0 + 2.5 * absf(sin(q.x))
			(altos[2] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, q.x).scaled(Vector3(alto * 1.1, alto, alto * 1.1)), Vector3(q.x, m.altura(q.x, q.y) - 0.1, q.y)))
	# Sotobosque
	azar = orden
	for i in 44000:
		if i == 26000:
			azar = del_sur
		var px := azar.randf_range(-430.0, 430.0) if i < 26000 else azar.randf_range(-260.0, 260.0)
		var pz := azar.randf_range(150.0, 1240.0) if i < 26000 else azar.randf_range(1240.0, SUR - 190.0)
		if not sitio.call(px, pz, -3.0 if i % 3 > 0 else -9.0):
			continue
		var t := azar.randf_range(0.7, 1.5)
		var gira := azar.randf() * TAU
		if m._estorba_a_una_ruina(px, pz, -3.0 if i % 3 > 0 else -9.0):
			continue
		var donde := Vector3(px, m.altura(px, pz) - 0.05, pz)
		if i % 5 < 3:
			helechos.append(Transform3D(Basis(Vector3.UP, gira).scaled(Vector3(t, t * 0.9, t)), donde))
		else:
			matas.append(Transform3D(Basis(Vector3.UP, gira).scaled(Vector3(t * 1.3, t * 1.25, t * 1.3)), donde))
		m._tapan[Vector2i(floori(px / 2.0), floori(pz / 2.0))] = true
	for i in 3:
		m._plantar([Tarjetas.GIGANTE, Tarjetas.GIGANTE_2, Tarjetas.PALMERA][i], altos[i], null, 40.0)
	m._sembrar(PlantaSelva.helecho(6), helechos, Color.WHITE, Planta.material(), true, 64.0)
	m._plantar(Tarjetas.MATA, matas, null, 64.0)


## Pasto tupido en los claros y a manchas bajo los árboles. Nada en el agua ni en el barro de la orilla.
func crece_pasto(x: float, z: float, ruido: float, suerte: float) -> bool:
	if absf(x - rio(z)) < borde_del_agua() + 3.0 or mundo._hay_casa(x, z, -2.2):
		return false
	if con_ribera and (PATIO_RIBERA.any(func(p: Vector3) -> bool: return Vector2(x - p.x, z - p.y).length() < p.z + (ruido - 0.5) * 3.0) or (x < -148.0 and x > -176.0 and absf(z - QUINTA.y) < 12.0)):
		return false
	if con_finca and PATIO.any(func(p: Vector3) -> bool: return Vector2(x - p.x, z - p.y).length() < p.z + (ruido - 0.5) * 5.0):
		return false
	var claro := 0.0
	for c: Array in claros():
		claro = maxf(claro, 1.0 - smoothstep((c[1] as float) - 6.0, (c[1] as float) + 8.0, Vector2(x, z).distance_to(c[0])))
	return lerpf(0.17 + ruido * 0.9, 0.52 + ruido * 0.5, claro) > suerte


# --- Rocas ------------------------------------------------------------------------------

const HUNDIDA := [0.25, 0.35]               ## qué parte de cada roca queda bajo tierra
var _troncos: Array[Vector3] = []           ## x, alto del árbol, z

## Tres piedras que se repiten giradas y estiradas: en la orilla, al pie de los árboles grandes y donde cambia la cuesta.
## Las grandes chocan y sirven para cubrirse.
func _rocas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 5
	var mallas: Array[ArrayMesh] = [piedra(1), piedra(2), piedra(3)]
	var puntas: Array = mallas.map(func(m: ArrayMesh) -> PackedVector3Array:
		var unicas := {}
		for v in m.get_faces():
			unicas[v.snapped(Vector3.ONE * 0.001)] = true
		return PackedVector3Array(unicas.keys()))
	var lugares: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var cuerpos := {}
	var poner := func(x: float, z: float, tam: float) -> void:
		if mundo._casa_ahi(x, z, tam + 0.6) or absf(x) > MEDIO - 140.0:
			return
		for c: Array in claros():
			if Vector2(x, z).distance_to(c[0]) < (c[1] as float) * (0.72 if tam < 0.5 else 1.0) + tam:
				return
		var estira := Vector3(azar.randf_range(0.8, 1.9), azar.randf_range(0.7, 1.35), azar.randf_range(0.8, 1.5)) * tam
		var base := Basis.from_euler(Vector3(azar.randf_range(-0.25, 0.25), azar.randf() * TAU, azar.randf_range(-0.25, 0.25))) * Basis.from_scale(estira)
		var cual := azar.randi() % 3
		if mundo._estorba_a_una_ruina(x, z, tam + 0.6):
			azar.randf()
			return
		# El suelo más bajo de los que toca, para que en la cuesta no quede ninguna orilla en el aire
		var suelo := INF
		for k in 6:
			suelo = minf(suelo, mundo.altura(x + cos(TAU * k / 6.0) * estira.x * 0.6, z + sin(TAU * k / 6.0) * estira.x * 0.6))
		suelo = lerpf(mundo.altura(x, z), suelo, 0.7)
		var lugar := Transform3D(base, Vector3(x, suelo + estira.y * (1.0 - 2.0 * azar.randf_range(HUNDIDA[0], HUNDIDA[1])), z))
		(lugares[cual] as Array[Transform3D]).append(lugar)
		mundo.anotar_piedra(lugar.origin, maxf(estira.x, maxf(estira.y, estira.z)))
		if tam < 0.62:
			return
		var cuadro := Vector2i(floori(x / 128.0), floori(z / 128.0))
		if not cuerpos.has(cuadro):
			cuerpos[cuadro] = StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var casco := ConvexPolygonShape3D.new()
		casco.points = Transform3D(base, Vector3.ZERO) * (puntas[cual] as PackedVector3Array)
		forma.shape = casco
		forma.position = lugar.origin
		(cuerpos[cuadro] as StaticBody3D).add_child(forma)
		if lugar.origin.y + estira.y * 0.8 - mundo.altura(x, z) > 0.85 and absf(x - rio(z)) > borde_del_agua() + 2.0:
			mundo.guaridas.append(Vector3(x, z, maxf(estira.x, estira.z) * 0.95))
	# La orilla, a tramos
	var tramos := FastNoiseLite.new()
	tramos.seed = SEMILLA
	tramos.frequency = 0.021
	var z := 60.0
	while z < SUR - 200.0:
		for lado: float in [-1.0, 1.0]:
			var hay := tramos.get_noise_2d(z, lado * 300.0)
			if hay < 0.10:
				continue
			for i in azar.randi_range(1, 2 + int(hay * 6.0)):
				poner.call(rio(z) + lado * (borde_del_agua() + azar.randf_range(-3.5, 6.0)), z + azar.randf_range(-3.0, 3.0), 0.22 + 1.05 * pow(azar.randf(), 2.2))
		z += 7.0
	# Al pie de los árboles grandes
	for t in _troncos:
		if azar.randf() > 0.17:
			continue
		var a := azar.randf() * TAU
		for i in azar.randi_range(1, 3):
			var r := t.y * 0.062 + azar.randf_range(0.4, 1.5)
			poner.call(t.x + cos(a + i * 0.9) * r, t.z + sin(a + i * 0.9) * r, azar.randf_range(0.22, 0.78))
	# Donde la ladera se quiebra
	for gz in range(140, int(SUR) - 220, 16):
		for gx in range(-416, 417, 16):
			var y := mundo.altura(gx, gz)
			var quiebre := absf(mundo.altura(gx + 16, gz) + mundo.altura(gx - 16, gz) + mundo.altura(gx, gz + 16) + mundo.altura(gx, gz - 16) - 4.0 * y)
			if quiebre < 2.6 or absf(gx - rio(gz)) < ANCHO * 3.2 or azar.randf() > 0.13:
				continue
			poner.call(gx + azar.randf_range(-5, 5), gz + azar.randf_range(-5, 5), azar.randf_range(0.95, 1.75))
			for i in azar.randi_range(1, 4):
				poner.call(gx + azar.randfn(0.0, 3.2), gz + azar.randfn(0.0, 3.2), azar.randf_range(0.25, 0.75))
	for cuadro: Vector2i in cuerpos:
		mundo.add_child(cuerpos[cuadro])
	var material := ShaderMaterial.new()
	material.shader = preload("res://juego/roca_selva.gdshader")
	material.set_shader_parameter("grano", mundo._material_suelo.get_shader_parameter("grano"))
	material.set_shader_parameter("agua", AGUA)
	mundo._material_roca = material
	for i in 3:
		for nodo in mundo._sembrar(mallas[i], lugares[i], Color.WHITE, material, false, 128.0):
			nodo.visibility_range_end = 330.0
	rocas = (lugares[0] as Array).size() + (lugares[1] as Array).size() + (lugares[2] as Array).size()


var rocas := 0


## Una piedra de 56 caras y más o menos 1 m de radio, abollada según la semilla.
static func piedra(semilla: int) -> ArrayMesh:
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 2.0
	bola.radial_segments = 7
	bola.rings = 3
	var bulto := FastNoiseLite.new()
	bulto.seed = semilla * 31
	bulto.frequency = 0.55
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var caras := bola.get_faces()
	for i in range(0, caras.size(), 3):
		var tri: Array[Vector3] = []
		for k in 3:
			var v := caras[i + k]
			v = v * (1.0 + 0.62 * bulto.get_noise_3dv(v * 1.7))
			# Más ancha hacia abajo, para que salga del suelo y no parezca puesta encima; y un lado cortado, como partida
			v *= Vector3(1.0 + 0.22 * clampf(0.3 - v.y, 0.0, 1.0), 1.0, 1.0 + 0.22 * clampf(0.3 - v.y, 0.0, 1.0))
			v.x = minf(v.x, 0.90 - 0.25 * v.y)
			v.y = minf(v.y, 0.86 + 0.42 * v.x)
			tri.append(v)
		var normal := (tri[2] - tri[0]).cross(tri[1] - tri[0])
		if normal.length() < 0.0001:
			continue
		st.set_normal(normal.normalized())
		for v in tri:
			st.add_vertex(v)
	return st.commit()
