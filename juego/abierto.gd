class_name Abierto
extends RefCounted
## El territorio abierto: 2,56 x 2,56 km que se recorren sin cortes, rodeados de montañas. Son 100 sectores de 256 m.
## Siempre están el suelo, los caminos, las ruinas, los puestos y las fotos de los árboles: por eso nada aparece de golpe y una bala a
## 1.200 m choca con el cerro de verdad. Las plantas, las rocas y las casas por dentro van y vienen con `Sectores`.
## El relieve y la siembra los hace herramientas/hornear_abierto.gd.

const SECTOR := 256.0
const LADO := 10                          ## sectores de cada lado
const MEDIO := SECTOR * LADO * 0.5        ## se juega hasta aquí
const BORDE := 1190.0                     ## hasta dónde se camina
const SEMILLA := 3400
const MAPA := "res://mundo/abierto/mapa.res"
const ARCHIVO := "res://mundo/abierto/s_%d_%d.res"

## Los puestos: [id, nombre, centro, radio llano, cuántos hombres, altura que se le suma al cerro]
const SITIOS: Array = [
	[&"reten", "Retén del cruce", Vector2(-260, 520), 40.0, 8, 0.0],
	[&"aldea", "Aldea Sarband", Vector2(150, 50), 92.0, 16, 0.0],
	[&"deposito", "Depósito de combustible", Vector2(640, 420), 54.0, 10, 0.0],
	[&"antena", "Estación de radio", Vector2(-590, -60), 34.0, 9, 62.0],
	[&"cantera", "La cantera", Vector2(890, -270), 62.0, 11, 14.0],
	[&"fuerte", "Fuerte viejo", Vector2(-190, -650), 46.0, 14, 48.0],
	[&"molino", "Molino del cauce", Vector2(400, -540), 36.0, 8, 0.0],
	[&"huertos", "Los huertos", Vector2(-890, 440), 62.0, 9, 0.0],
	[&"caserio", "Caserío del norte", Vector2(670, -960), 58.0, 12, 10.0],
	[&"campamento", "Campamento de tiendas", Vector2(-840, -840), 44.0, 12, 20.0]]
## Donde baja el helicóptero. La primera es la de llegada.
const CLAROS: Array[Vector2] = [Vector2(-420, 1010), Vector2(940, 860), Vector2(-1080, -260), Vector2(180, -1060), Vector2(1080, -620)]
const REFUGIO := Vector2(-20, 800)         ## una casa sola, sin nadie
## Rincones llanos entre cerros, que ningún puesto cercano ve: [id, nombre, sitio, giro]. Ahí se puede esperar, curarse, guardar y viajar.
const VIVACS: Array = [
	[&"quebrada", "La quebrada", Vector2(-538, 597), 0.6], [&"hondonada", "La hondonada", Vector2(-259, 217), 2.1], [&"cornisa", "La cornisa", Vector2(-30, -869), 4.0],
	[&"penas", "Las peñas", Vector2(-836, -1087), 1.2], [&"hoya", "La hoya del este", Vector2(869, 468), 5.1], [&"canada", "La cañada", Vector2(938, -789), 3.0]]
## Por dónde van los caminos: pares de puntos. Los une la herramienta buscando la cuesta más suave.
const UNEN: Array = [[&"claro0", &"reten"], [&"reten", &"aldea"], [&"aldea", &"deposito"], [&"deposito", &"claro1"], [&"refugio", &"reten"], [&"reten", &"huertos"], [&"huertos", &"antena"], [&"aldea", &"fuerte"],
	[&"antena", &"fuerte"], [&"fuerte", &"campamento"], [&"aldea", &"molino"], [&"molino", &"caserio"], [&"deposito", &"cantera"], [&"cantera", &"caserio"], [&"molino", &"claro3"], [&"refugio", &"deposito"]]
## Muros en ruinas con vista a un puesto: [sitio, hacia dónde mira, forma, alto de la repisa]
const RUINAS: Array = [
	[Vector2(-197, 44), Vector2(-260, 520), &"cuarto", Ruina.ALTA], [Vector2(-161, 230), Vector2(150, 50), &"doble", Ruina.ALTA], [Vector2(758, -113), Vector2(150, 50), &"torre", Ruina.ALTA],
	[Vector2(949, 182), Vector2(640, 420), &"cuarto", Ruina.ALTA], [Vector2(-442, 490), Vector2(-590, -60), &"cuarto", Ruina.BAJA], [Vector2(890, -930), Vector2(890, -270), &"cuarto", Ruina.ALTA],
	[Vector2(-190, 10), Vector2(-190, -650), &"cuarto", Ruina.ALTA], [Vector2(-119, -239), Vector2(400, -540), &"cuarto", Ruina.ALTA], [Vector2(-397, 571), Vector2(-890, 440), &"torre", Ruina.ALTA],
	[Vector2(-1085, 102), Vector2(-890, 440), &"cuarto", Ruina.BAJA], [Vector2(988, -641), Vector2(670, -960), &"cuarto", Ruina.ALTA], [Vector2(40, -960), Vector2(670, -960), &"doble", Ruina.ALTA],
	[Vector2(-424, -1012), Vector2(-840, -840), &"cuarto", Ruina.ALTA],
	# Los de tiro largo, de 1.400 a 1.760 m: los encuentra herramientas/buscar_lejos.gd. A la antena, los huertos y el campamento los tapan los cerros
	[Vector2(1032, -1164), Vector2(150, 50), &"cuarto", Ruina.ALTA], [Vector2(-259, 1092), Vector2(400, -540), &"cuarto", Ruina.ALTA], [Vector2(974, 327), Vector2(-190, -650), &"cuarto", Ruina.ALTA],
	[Vector2(974, -591), Vector2(-260, 520), &"cuarto", Ruina.ALTA], [Vector2(328, -1047), Vector2(640, 420), &"cuarto", Ruina.ALTA], [Vector2(-153, 173), Vector2(670, -960), &"cuarto", Ruina.ALTA],
	[Vector2(1137, 1128), Vector2(890, -270), &"cuarto", Ruina.ALTA]]
const LARGO := 1300.0                     ## metros al puesto desde los que un muro es de tiro largo
## Casas en las que se entra: [puesto o sitio, corrido, giro, muebles, con gas]
const CASAS: Array = [
	[&"refugio", Vector2(0, 0), 0.4, [&"cajones", &"cama", &"despensa"], true],
	[&"reten", Vector2(-15, -13), 0.2, [&"cajones", &"cama", &"cajon_municion"], false],
	[&"aldea", Vector2(-44, 34), 0.5, [&"cajones", &"armario", &"cama", &"despensa"], true],
	[&"aldea", Vector2(30, 42), -0.4, [&"cajones", &"despensa", &"cama"], true],
	[&"aldea", Vector2(46, -30), 1.2, [&"armario", &"cajon_municion", &"cama"], false],
	[&"deposito", Vector2(-26, 18), 0.9, [&"cajon_municion", &"armario", &"cama"], false],
	[&"antena", Vector2(13, 10), 0.0, [&"cajones", &"cama", &"armario"], false],
	[&"cantera", Vector2(-34, 24), 0.8, [&"cajones", &"cama", &"cajon_municion"], true],
	[&"molino", Vector2(16, 12), -0.5, [&"despensa", &"cama", &"cajones"], true],
	[&"huertos", Vector2(30, -38), 0.3, [&"despensa", &"cama", &"cajones"], true],
	[&"caserio", Vector2(-24, 18), 0.6, [&"cajones", &"armario", &"cama"], true],
	[&"caserio", Vector2(26, -14), -0.8, [&"despensa", &"cama", &"cajon_municion"], false]]
## Casas macizas, de paisaje: [puesto, corrido, medida, giro]. De un piso: con puertas de 2,10 m, el techo va entre 3,3 y 3,8
const MACIZAS: Array = [
	[&"aldea", Vector2(-8, -34), Vector3(11, 3.4, 9), 0.1], [&"aldea", Vector2(-52, -8), Vector3(9, 3.7, 8), -0.3], [&"aldea", Vector2(12, 74), Vector3(10, 3.3, 9), 0.4], [&"aldea", Vector2(72, 14), Vector3(12, 3.8, 9), 0.2],
	[&"aldea", Vector2(-34, 68), Vector3(8, 3.3, 8), -0.2], [&"aldea", Vector2(-76, 28), Vector3(9, 3.4, 10), 0.3], [&"aldea", Vector2(22, -68), Vector3(10, 3.5, 8), -0.5], [&"aldea", Vector2(-40, -58), Vector3(9, 3.3, 9), 0.6],
	[&"huertos", Vector2(-22, -44), Vector3(9, 3.3, 8), 0.2], [&"caserio", Vector2(-6, -36), Vector3(10, 3.5, 8), 0.1], [&"caserio", Vector2(8, 40), Vector3(9, 3.3, 9), -0.3], [&"caserio", Vector2(44, 16), Vector3(8, 3.6, 8), 0.5]]
const POZOS: Array[Vector2] = [Vector2(158, 6), Vector2(-8, 786), Vector2(-884, 398), Vector2(676, -948)]
const CHARCAS: Array[float] = [980.0, 560.0, -200.0, -820.0]      ## en lo más bajo del cauce, por su z
## Camionetas tiradas junto al camino: [sitio, giro]
const TIRADAS: Array = [[Vector2(-388, 962), 0.5], [Vector2(560, 380), 2.2], [Vector2(-150, -560), -0.7], [Vector2(-820, 350), 1.3]]

static var puesto := false                ## el valle lleva puesta esta cara
static var destino := Vector2(-260, 520)  ## el puesto al que vas: lo mueve el encargo
static var recoge := CLAROS[0]            ## la bajada más cercana a ti
static var _datos: AbiertoDatos

var mundo: Mundo
var sectores: Sectores


static func datos() -> AbiertoDatos:
	if _datos == null:
		_datos = load(MAPA)
	return _datos


static func sitio(id: StringName) -> Array:
	for s: Array in SITIOS:
		if s[0] == id:
			return s
	return []


static func donde(id: StringName) -> Vector2:
	if id == &"refugio":
		return REFUGIO
	if String(id).begins_with("claro"):
		return CLAROS[int(String(id).trim_prefix("claro"))]
	return sitio(id)[2]


## El cauce seco que cruza de norte a sur.
static func cauce(z: float) -> float:
	return 300.0 + 170.0 * sin(z / 430.0 + 2.2) + 62.0 * sin(z / 168.0)


static func en_que_sector(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x + MEDIO) / SECTOR), floori((z + MEDIO) / SECTOR))


static func hay_sector(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < LADO and c.y < LADO


## A cuántos metros queda el camino más cercano, hasta 16.
static func al_camino(x: float, z: float) -> float:
	var h := datos().huella
	var por := h.get_width() / (MEDIO * 2.0)
	var px := int((x + MEDIO) * por)
	var pz := int((z + MEDIO) * por)
	if px < 0 or pz < 0 or px >= h.get_width() or pz >= h.get_height():
		return 16.0
	return h.get_pixel(px, pz).r * 16.0


## Si algo de ese tamaño quedaría dentro de una ruina o delante de su boquete.
static func tapa_una_ruina(p: Vector2, tam: float) -> bool:
	for r: Array in RUINAS:
		var c: Vector2 = r[0]
		var va := ((r[1] as Vector2) - c).normalized()
		var d := p - c
		if d.length() < 7.0 + tam:
			return true
		var sale := d.dot(va)
		if sale > 0.0 and sale < (320.0 if c.distance_to(r[1]) > LARGO else 140.0) and absf(d.dot(va.orthogonal())) < 2.5 + tam + sale * 0.05:
			return true
	return false


## Los muros desde donde se tira largo a ese puesto: [sitio, metros].
static func tiro_largo(a: StringName) -> Array:
	for r: Array in RUINAS:
		var d := (r[0] as Vector2).distance_to(r[1])
		if d > LARGO and r[1] == donde(a):
			return [r[0], d]
	return []


# --- Armarlo ------------------------------------------------------------------------------------------

func construir(m: Mundo) -> void:
	mundo = m
	m.menudo_hasta = [300.0, 0.0]
	m.limite = BORDE
	_suelo()
	_casas()
	m.levantar_ruinas()
	Puestos.levantar(m)
	for p in POZOS:
		m._pozo(p)
	_charcas()
	for v: Array in VIVACS:
		m._sombra((v[2] as Vector2).x, (v[2] as Vector2).y, 1.9, 1.3)
	for g in datos().guaridas:
		m.guaridas.append(g)
	m._poner_pastos()
	sectores = Sectores.new()
	sectores.mundo = m
	sectores.preparar()
	m.add_child(sectores)
	m.cesped = Cesped.new(m, m._material_cesped)
	m.add_child(m.cesped)
	m._poner_sombras()


func _suelo() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://juego/terreno_abierto.gdshader")
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.02
	ruido.fractal_octaves = 4
	var imagen := ruido.get_seamless_image(256, 256)
	imagen.generate_mipmaps()
	material.set_shader_parameter("grano", ImageTexture.create_from_image(imagen))
	material.set_shader_parameter("huella", ImageTexture.create_from_image(datos().huella))
	material.set_shader_parameter("medio", MEDIO)
	mundo._material_suelo = material
	mundo.materiales_de_pasto({})
	for i in datos().suelos.size():
		var malla := datos().suelos[i]
		var trozo := MeshInstance3D.new()
		trozo.mesh = malla
		trozo.material_override = material
		trozo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trozo.position = datos().lugares[i]
		mundo.add_child(trozo)
		var forma := CollisionShape3D.new()
		forma.shape = malla.create_trimesh_shape()
		forma.position = trozo.position
		mundo._cuerpo.add_child(forma)


func _casas() -> void:
	for i in CASAS.size():
		var c: Array = CASAS[i]
		var p := donde(c[0]) + (c[1] as Vector2)
		mundo._cajas.append(p)
		mundo.abrir_casa(p, c[2], c[3], c[4], 60 + i)
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA
	for c: Array in MACIZAS:
		var p := donde(c[0]) + (c[1] as Vector2)
		mundo._cajas.append(p)
		mundo._casa(p, c[2], c[3], azar)


func _charcas() -> void:
	var agua := ShaderMaterial.new()
	mundo._material_agua = agua
	agua.shader = preload("res://juego/agua.gdshader")
	agua.set_shader_parameter("grano", mundo._material_suelo.get_shader_parameter("grano"))
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 9
	for z in CHARCAS:
		var x := cauce(z)
		for i in 60:
			var px := cauce(z) + azar.randf_range(-14, 14)
			if mundo.altura(px, z) < mundo.altura(x, z):
				x = px
		var disco := PlaneMesh.new()
		disco.size = Vector2(20, 26)
		var charca := MeshInstance3D.new()
		charca.mesh = disco
		charca.material_override = agua
		charca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		charca.position = Vector3(x, mundo.altura(x, z) + 0.34, z)
		mundo.add_child(charca)
		mundo.fuentes.append(Vector3(x, 13.0, z))
		for i in 46:
			var a := azar.randf() * TAU
			var r := azar.randf_range(0.86, 1.12)
			var p := Vector2(x + cos(a) * 8.6 * r, z + sin(a) * 11.4 * r)
			mundo._pastos.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(0.7, azar.randf_range(1.1, 1.9), 0.7)), Vector3(p.x, mundo.altura(p.x, p.y) - 0.05, p.y)))


## Tupido junto al cauce y a manchas en lo demás. Nada en el camino, en los puestos ni en la roca.
func crece_pasto(x: float, z: float, ruido: float, suerte: float) -> bool:
	var lejos := absf(x - cauce(z))
	if lejos < 5.0 or al_camino(x, z) < 3.2:
		return false
	return ruido * 1.3 + 0.42 * smoothstep(190.0, 25.0, lejos) + 0.12 > suerte * 0.60 and mundo.altura(x, z) < 120.0 and not mundo._hay_casa(x, z, -2.2) and not _en_un_vivac(x, z)


static func _en_un_vivac(x: float, z: float) -> bool:
	for v: Array in VIVACS:
		if (v[2] as Vector2).distance_squared_to(Vector2(x, z)) < 7.0:
			return true
	return false


# --- Cada cuadro ----------------------------------------------------------------------------------------

func avanzar(juego: Principal, delta: float) -> void:
	var yo := juego.jugador.global_position
	var mira := punto_mirado(juego)
	if juego.jugador.volando != null:
		# Desde arriba solo hace falta lo de donde vas a caer
		mira = juego.salto.cae
		if juego.salto.alto() > 330.0:
			yo.y = 0.0
			sectores.avanzar_en_lo_alto(delta, yo, mira)
			return
	sectores.avanzar(delta, yo, mira)


## Dónde toca el suelo lo que miras con un lente o con el dron. INF si no usas ninguno.
static func punto_mirado(juego: Principal) -> Vector3:
	if juego.por_el_dron():
		return juego.el_dron().punto()
	if not juego.jugador.con_lente():
		return Vector3.INF
	var p := juego.jugador.ojos()
	var va := juego.jugador.direccion() * 14.0
	for k in int(Sectores.MIRA / 14.0):
		p += va
		if p.y < juego.mundo.altura(p.x, p.z):
			return p
		if absf(p.x) > MEDIO or absf(p.z) > MEDIO:
			break
	return Vector3.INF


## El trozo de camino que sirve para dibujar: todos, en el orden en que se hicieron.
static func caminos() -> Array[PackedVector2Array]:
	return datos().caminos
