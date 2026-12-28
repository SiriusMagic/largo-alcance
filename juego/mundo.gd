class_name Mundo
extends Node3D
## Arma el valle: terreno, rocas, árboles, arbustos, hierba seca y una aldea vacía.

const SEMILLA := 77
const LIBRE := 11.0  ## metros sin rocas ni árboles a cada lado de las líneas de tiro del Mirador

var datos: TerrenoDatos = preload("res://mundo/alturas.res")
var _lineas: Array[PackedVector2Array] = []
var _cuerpo := StaticBody3D.new()
var _sombras: Array[Transform3D] = []
var _menudos: Array[GeometryInstance3D] = []
var _material_hierba: ShaderMaterial
var _material_suelo: ShaderMaterial
var _material_agua: ShaderMaterial
var _polvos: Array[CPUParticles3D] = []
var fuentes: Array[Vector3] = []      ## agua: x, z, y en "y" el radio desde donde se alcanza
var rumbo_sombra := Vector3.FORWARD   ## hacia dónde caen las sombras
var largo_sombra := 1.7               ## metros de sombra por metro de alto


## `mirador` y `blancos` sirven para no plantar nada que tape los tiros de prueba.
func construir(mirador: Vector3, blancos: Array[Vector3]) -> void:
	for b in blancos:
		_lineas.append(PackedVector2Array([Vector2(mirador.x, mirador.z), Vector2(b.x, b.z)]))
	_lineas.append(PackedVector2Array([Operaciones.PUNTO_DE_TIRO, Operaciones.JEFE]))
	add_child(_cuerpo)
	_terreno()
	_aldea()
	# Una casa junto a los dos blancos más lejanos de la izquierda, como referencia de tamaño
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	_casa(Vector2(blancos[4].x + 13.5, blancos[4].z - 7.0), Vector3(8.0, 3.4, 6.5), -0.42, azar)
	_casa(Vector2(blancos[2].x + 15.0, blancos[2].z - 9.0), Vector3(9.0, 3.8, 7.0), 0.35, azar)
	_rocas()
	_arboles()
	_matas()
	_piedritas(mirador)
	_sur()
	_aguas()
	_poner_sombras()
	_polvareda(Vector3(mirador.x, 0, mirador.z), 45.0)
	for b in blancos.slice(2):
		_polvareda(b, 60.0)


func altura(x: float, z: float) -> float:
	return datos.altura(x, z)


func _terreno() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://juego/terreno.gdshader")
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.02
	ruido.fractal_octaves = 4
	var imagen := ruido.get_seamless_image(256, 256)
	imagen.generate_mipmaps()
	material.set_shader_parameter("grano", ImageTexture.create_from_image(imagen))
	_material_suelo = material
	for tz in TerrenoDatos.TROZOS_LARGO:
		for tx in TerrenoDatos.TROZOS:
			var malla: Mesh = load("res://mundo/trozos/t_%d_%d.res" % [tx, tz])
			var trozo := MeshInstance3D.new()
			trozo.mesh = malla
			trozo.material_override = material
			trozo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			trozo.position = Vector3((tx + 0.5) * 256.0 - TerrenoDatos.MITAD, 0, (tz + 0.5) * 256.0 - TerrenoDatos.MITAD)
			add_child(trozo)
			var forma := CollisionShape3D.new()
			forma.shape = malla.create_trimesh_shape()
			forma.position = trozo.position
			_cuerpo.add_child(forma)


func _tapa_un_tiro(p: Vector2, margen: float) -> bool:
	for linea in _lineas:
		if Geometry2D.get_closest_point_to_segment(p, linea[0], linea[1]).distance_to(p) < margen:
			return true
	return false


func _rocas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA
	var lugares: Array[Transform3D] = []
	var chicas: Array[Transform3D] = []
	while lugares.size() + chicas.size() < 1900:
		var z := azar.randf_range(-1700, 1700)
		var x := azar.randf_range(-900, 900)
		# Un tercio, piedras chicas y medianas a los lados del cauce
		var junto_al_camino := (lugares.size() + chicas.size()) % 3 == 0
		if junto_al_camino:
			x = camino(z) + azar.randf_range(22, 75) * (1.0 if azar.randf() < 0.5 else -1.0)
		var tam := 0.22 + (0.8 if junto_al_camino else 3.0) * pow(azar.randf(), 3.0)
		if _tapa_un_tiro(Vector2(x, z), LIBRE + tam) or Vector2(x, z - 1090).length() < 9.0 + tam * 9.0:
			continue
		var base := Basis.from_euler(Vector3(azar.randf() * 0.4, azar.randf() * TAU, azar.randf() * 0.4))
		base = base.scaled(Vector3(tam * azar.randf_range(0.8, 1.5), tam * azar.randf_range(0.6, 1.0), tam))
		var lugar := Transform3D(base, Vector3(x, altura(x, z) + tam * 0.15, z))
		(lugares if tam > 0.7 else chicas).append(lugar)
		_sombra(x, z, tam * 1.15, tam * 0.9)
		if tam > 0.9:
			var forma := CollisionShape3D.new()
			var esfera := SphereShape3D.new()
			esfera.radius = tam * 0.85
			forma.shape = esfera
			forma.position = lugar.origin
			_cuerpo.add_child(forma)
	var malla := SphereMesh.new()
	malla.radius = 1.0
	malla.height = 2.0
	malla.radial_segments = 6
	malla.rings = 3
	var roca := _facetar(malla, 0.22)
	_sembrar(roca, lugares, Color.WHITE, Colores.roca())
	_sembrar(roca, chicas, Color.WHITE, Colores.roca(), true)


## Mismo cauce que dibuja herramientas/hornear_mundo.gd
static func camino(z: float) -> float:
	return 130.0 * sin(z / 520.0) + 60.0 * sin(z / 210.0 + 1.0)


## Arbustos bajos y mechones de hierba seca, pocos y agrupados. No chocan: la bala y el láser los atraviesan.
func _matas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 3
	var arbustos: Array[Transform3D] = []
	var hierba: Array[Transform3D] = []
	for grupo in 640:
		var z0 := azar.randf_range(-1650, 1650)
		var x0 := camino(z0) + azar.randfn(0.0, 260.0)
		if grupo < 90:  # Unos cuantos en el Mirador, donde empieza la partida
			# Más hacia el norte, que es lo que se ve al empezar
			var a := azar.randf_range(-PI, 0.0) if grupo % 4 > 0 else azar.randf() * TAU
			var r := azar.randf_range(6, 70)
			x0 = cos(a) * r
			z0 = 1082 + sin(a) * r
		for i in azar.randi_range(3, 7):
			var x := x0 + azar.randfn(0.0, 3.4)
			var z := z0 + azar.randfn(0.0, 3.4)
			if Vector2(x, z - 1080).length() < 4.0 or _tapa_un_tiro(Vector2(x, z), 3.0):
				continue
			var giro := Basis(Vector3.UP, azar.randf() * TAU)
			var suelo := Vector3(x, altura(x, z), z)
			if i < 2 and azar.randf() < 0.7:
				var t := azar.randf_range(0.35, 0.85)
				arbustos.append(Transform3D(giro.scaled(Vector3(t * 1.5, t * 1.35, t * 1.5)), suelo - Vector3(0, 0.05, 0)))
				_sombra(x, z, t * 1.45, t * 0.9)
			else:
				var t := azar.randf_range(0.28, 0.62)
				hierba.append(Transform3D(giro.scaled(Vector3.ONE * t), suelo))
	for variante in 3:
		_sembrar(Planta.arbusto(11 + variante), arbustos.filter(func(t: Transform3D) -> bool: return absi(roundi(t.origin.x * 10.0)) % 3 == variante), Color.WHITE, Planta.material(), true)
	_material_hierba = ShaderMaterial.new()
	_material_hierba.shader = preload("res://juego/hierba.gdshader")
	_sembrar(_mechon(), hierba, Color.WHITE, _material_hierba, true)


## Suelo pedregoso alrededor de donde empieza la partida: piedras chicas, sin choque.
func _piedritas(mirador: Vector3) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 5
	var lugares: Array[Transform3D] = []
	for i in 900:
		var a := azar.randf() * TAU
		var r := 1.2 + 46.0 * pow(azar.randf(), 1.5)
		var x := mirador.x + cos(a) * r
		var z := mirador.z + 6.0 + sin(a) * r
		var tam := 0.03 + 0.24 * pow(azar.randf(), 4.0)
		var base := Basis.from_euler(Vector3(azar.randf(), azar.randf() * TAU, azar.randf() * 0.5))
		base = base.scaled(Vector3(tam * azar.randf_range(0.9, 1.6), tam * azar.randf_range(0.5, 0.9), tam))
		lugares.append(Transform3D(base, Vector3(x, altura(x, z) + tam * 0.1, z)))
		if tam > 0.09:
			_sombra(x, z, tam * 1.2, tam * 0.5)
	var malla := SphereMesh.new()
	malla.radius = 1.0
	malla.height = 2.0
	malla.radial_segments = 6
	malla.rings = 2
	_sembrar(_facetar(malla, 0.25), lugares, Color.WHITE, Colores.roca(), true)


## Un mechón: nueve hojas finas que se abren desde el mismo punto.
func _mechon() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var a := TAU * i / 9.0 + sin(i * 5.0) * 0.3
		var fuera := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-fuera.z, 0, fuera.x) * 0.055
		var punta := fuera * (0.35 + 0.25 * absf(sin(i * 3.0))) + Vector3.UP * (0.75 + 0.35 * absf(cos(i * 2.0)))
		var hoja: Array[Vector3] = [fuera * 0.06 - lado, punta, fuera * 0.06 + lado]
		for vuelta in 2:  # Se ve por los dos lados
			for v in hoja:
				st.set_color(Color(1, 1, 1) if v == punta else Color(0, 0, 0))
				st.set_normal((Vector3.UP * 2.0 + fuera).normalized())
				st.add_vertex(v)
			hoja.reverse()
	return st.commit()


## Apunta una sombra alargada para una cosa de `radio` y `alto` metros parada en (x, z).
func _sombra(x: float, z: float, radio: float, alto: float) -> void:
	_sombras.append(plano_sombra(Vector3(x, 0, z), radio, alto))


func plano_sombra(lugar: Vector3, radio: float, alto: float) -> Transform3D:
	var estira := alto * largo_sombra
	var centro := lugar + rumbo_sombra * (estira * 0.45)
	centro.y = altura(centro.x, centro.z) + 0.03
	var atras := centro - rumbo_sombra
	atras.y = altura(atras.x, atras.z) + 0.03
	var eje_z := (centro - atras).normalized()
	var costado := rumbo_sombra.cross(Vector3.UP)
	var borde := centro + costado
	borde.y = altura(borde.x, borde.z) + 0.03
	var eje_x := (borde - centro).normalized()
	return Transform3D(Basis(eje_x * radio * 2.3, eje_z.cross(eje_x).normalized(), eje_z * (radio * 2.2 + estira)), centro)


func _poner_sombras() -> void:
	_sembrar(malla_sombra(), _sombras, Color.BLACK, material_sombra(), true)


static func malla_sombra() -> Mesh:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE
	return plano


static var _material_sombra: ShaderMaterial

static func material_sombra() -> ShaderMaterial:
	if _material_sombra == null:
		_material_sombra = ShaderMaterial.new()
		_material_sombra.shader = preload("res://juego/sombra.gdshader")
	return _material_sombra


func _arboles() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 1
	var arboles: Array[Transform3D] = []
	var intentos := 0
	while arboles.size() < 300 and intentos < 6000:
		intentos += 1
		var z := azar.randf_range(-1650, 1650)
		var x := azar.randfn(0.0, 170.0)
		var y := altura(x, z)
		if y > 45.0 or _tapa_un_tiro(Vector2(x, z), LIBRE) or _tapa_un_tiro(Vector2(x, z), 2.0):
			continue
		var alto := azar.randf_range(3.6, 7.0)
		var giro := Basis(Vector3.UP, azar.randf() * TAU)
		arboles.append(Transform3D(giro.scaled(Vector3.ONE * alto), Vector3(x, y - 0.1, z)))
		_sombra(x, z, alto * 0.40, alto * 0.30)
		var forma := CollisionShape3D.new()
		var cilindro := CylinderShape3D.new()
		cilindro.radius = 0.25
		cilindro.height = alto * 0.8
		forma.shape = cilindro
		forma.position = Vector3(x, y + alto * 0.4, z)
		_cuerpo.add_child(forma)
	# Dos arbolitos junto al Mirador, a los lados de donde empieza la partida
	for lugar: Vector3 in [Vector3(-6.5, 2.9, 1071.5), Vector3(-9.8, 2.2, 1064.0), Vector3(11.5, 2.6, 1066.0)]:
		arboles.append(Transform3D(Basis(Vector3.UP, lugar.x).scaled(Vector3.ONE * lugar.y), Vector3(lugar.x, altura(lugar.x, lugar.z) - 0.05, lugar.z)))
		_sombra(lugar.x, lugar.z, lugar.y * 0.42, lugar.y * 0.3)
	_sembrar(Planta.arbol(3), arboles, Color.WHITE, Planta.material())


# --- El sur del valle, por donde se llega de noche -------------------------------

func _sur() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 8
	var rocas: Array[Transform3D] = []
	var arboles: Array[Transform3D] = []
	var arbustos: Array[Transform3D] = []
	var hierba: Array[Transform3D] = []
	var libre := func(x: float, z: float, r: float) -> bool: return Vector2(x, z).distance_to(Operaciones.ATERRIZAJE) > 17.0 + r
	for i in 620:
		var z := azar.randf_range(1700, 3950)
		var x := camino(z) + azar.randfn(0.0, 330.0)
		var tam := 0.3 + 2.6 * pow(azar.randf(), 3.0)
		if absf(x - camino(z)) < 7.0 + tam * 2.0 or not libre.call(x, z, tam):
			continue
		var giro := Basis.from_euler(Vector3(azar.randf() * 0.4, azar.randf() * TAU, azar.randf() * 0.4))
		var lugar := Transform3D(giro.scaled(Vector3(tam * azar.randf_range(0.8, 1.5), tam * azar.randf_range(0.6, 1.0), tam)), Vector3(x, altura(x, z) + tam * 0.15, z))
		rocas.append(lugar)
		_sombra(x, z, tam * 1.15, tam * 0.9)
		if tam > 0.9:
			var forma := CollisionShape3D.new()
			var esfera := SphereShape3D.new()
			esfera.radius = tam * 0.85
			forma.shape = esfera
			forma.position = lugar.origin
			_cuerpo.add_child(forma)
	for i in 420:
		var z := azar.randf_range(1650, 3950)
		var x := camino(z) + azar.randfn(0.0, 150.0)
		if altura(x, z) > 45.0 or absf(x - camino(z)) < 9.0 or not libre.call(x, z, 8.0):
			continue
		if i % 2 == 0:
			var alto := azar.randf_range(3.4, 7.0)
			arboles.append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3.ONE * alto), Vector3(x, altura(x, z) - 0.1, z)))
			_sombra(x, z, alto * 0.40, alto * 0.30)
			var forma := CollisionShape3D.new()
			var cilindro := CylinderShape3D.new()
			cilindro.radius = 0.25
			cilindro.height = alto * 0.8
			forma.shape = cilindro
			forma.position = Vector3(x, altura(x, z) + alto * 0.4, z)
			_cuerpo.add_child(forma)
		for k in azar.randi_range(4, 8):
			var px := x + azar.randfn(0.0, 4.0)
			var pz := z + azar.randfn(0.0, 4.0)
			var suelo := Vector3(px, altura(px, pz), pz)
			if k < 2:
				var t := azar.randf_range(0.35, 0.85)
				arbustos.append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(t * 1.5, t * 1.35, t * 1.5)), suelo - Vector3(0, 0.05, 0)))
			else:
				hierba.append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3.ONE * azar.randf_range(0.28, 0.62)), suelo))
	var malla := SphereMesh.new()
	malla.radius = 1.0
	malla.height = 2.0
	malla.radial_segments = 6
	malla.rings = 3
	_sembrar(_facetar(malla, 0.22), rocas, Color.WHITE, Colores.roca())
	_sembrar(Planta.arbol(3), arboles, Color.WHITE, Planta.material())
	_sembrar(Planta.arbusto(12), arbustos, Color.WHITE, Planta.material(), true)
	_sembrar(_mechon(), hierba, Color.WHITE, _material_hierba, true)


## Donde se puede recoger agua: un pozo en la aldea y charcas en lo más bajo del cauce.
const CHARCAS: Array[float] = [3010.0, 2230.0, 1580.0, 760.0, -520.0]

func _aguas() -> void:
	_pozo(_sitio_del_pozo)
	var agua := ShaderMaterial.new()
	_material_agua = agua
	agua.shader = preload("res://juego/agua.gdshader")
	agua.set_shader_parameter("grano", _material_suelo.get_shader_parameter("grano"))
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 9
	var juncos: Array[Transform3D] = []
	for z in CHARCAS:
		var x := camino(z)
		# El punto más bajo de los alrededores
		for i in 60:
			var px := camino(z) + azar.randf_range(-14, 14)
			if altura(px, z) < altura(x, z):
				x = px
		var alto := altura(x, z) + 0.34
		var disco := PlaneMesh.new()
		disco.size = Vector2(20, 26)
		var charca := MeshInstance3D.new()
		charca.mesh = disco
		charca.material_override = agua
		charca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		charca.position = Vector3(x, alto, z)
		charca.rotation.y = azar.randf_range(-0.3, 0.3)
		add_child(charca)
		fuentes.append(Vector3(x, 13.0, z))
		for i in 46:
			var a := azar.randf() * TAU
			var r := azar.randf_range(0.86, 1.12)
			var p := Vector2(x + cos(a) * 8.6 * r, z + sin(a) * 11.4 * r)
			juncos.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(0.7, azar.randf_range(1.1, 1.9), 0.7)), Vector3(p.x, altura(p.x, p.y) - 0.05, p.y)))
	_sembrar(_mechon(), juncos, Color.WHITE, _material_hierba, true)


var _sitio_del_pozo := Vector2(-190, 120)

func _pozo(p: Vector2) -> void:
	var nodo := Node3D.new()
	nodo.position = Vector3(p.x, altura(p.x, p.y), p.y)
	add_child(nodo)
	var m := Molde.new()
	var piedra := Colores.roca()
	for fila in 4:
		for k in 12:
			var a := TAU * (k + 0.5 * (fila % 2)) / 12.0
			m.poner(Molde.bloque(Vector3(0.44, 0.25, 0.30), 4.0), piedra, Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(cos(a) * 0.85, 0.12 + fila * 0.24, sin(a) * 0.85)))
	m.poner(Molde.tubo([[0.50, 0.74, 0.74], [0.52, 0.74, 0.74]], 2.0, 24), Colores.liso(Color("10191c"), 0.08, 0.2))
	for lado: float in [-1.0, 1.0]:
		var poste := Molde.barra(Vector3(lado * 0.98, 0, 0), Vector3(lado * 0.90, 2.25, 0), 0.075, 0.06)
		m.poner(poste[0], Colores.madera(), poste[1])
	var viga := Molde.barra(Vector3(-1.15, 2.2, 0), Vector3(1.15, 2.2, 0), 0.07, 0.07)
	m.poner(viga[0], Colores.madera(), viga[1])
	var soga := Molde.barra(Vector3(0.1, 1.45, 0), Vector3(0.1, 2.2, 0), 0.014, 0.014)
	m.poner(soga[0], Colores.tela(Color("b59a68")), soga[1])
	m.poner(Molde.tubo([[1.12, 0.13, 0.13], [1.42, 0.17, 0.17], [1.45, 0.16, 0.16]], 2.0, 18), Colores.liso(Color("6d7274"), 0.5, 0.5), Transform3D(Basis(), Vector3(0.1, 0, 0)))
	m.en(nodo)
	var forma := CollisionShape3D.new()
	var cilindro := CylinderShape3D.new()
	cilindro.radius = 1.0
	cilindro.height = 1.0
	forma.shape = cilindro
	forma.position = nodo.position + Vector3(0, 0.5, 0)
	_cuerpo.add_child(forma)
	_sombra(p.x, p.y, 1.1, 1.0)
	fuentes.append(Vector3(p.x, 3.2, p.y))


## Fogata del campamento de noche: leña, brasas y una luz que titila.
func fogata(p: Vector2) -> OmniLight3D:
	var nodo := Node3D.new()
	nodo.position = Vector3(p.x, altura(p.x, p.y), p.y)
	add_child(nodo)
	var m := Molde.new()
	for k in 9:
		var a := TAU * k / 9.0
		m.poner(Molde.bloque(Vector3(0.30, 0.22, 0.24), 4.0), Colores.roca(), Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.62, 0.08, sin(a) * 0.62)))
	for k in 5:
		var a := TAU * k / 5.0
		var tronco := Molde.barra(Vector3(cos(a) * 0.48, 0.05, sin(a) * 0.48), Vector3(cos(a) * 0.05, 0.52, sin(a) * 0.05), 0.055, 0.045)
		m.poner(tronco[0], Colores.madera(), tronco[1])
	m.en(nodo)
	var fuego := StandardMaterial3D.new()
	fuego.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fuego.albedo_color = Color(1.0, 0.62, 0.22)
	fuego.disable_fog = true
	for k in 3:
		var llama := MeshInstance3D.new()
		llama.mesh = Molde.tubo([[0.0, 0.20 - k * 0.05, 0.20 - k * 0.05], [0.28, 0.24 - k * 0.05, 0.24 - k * 0.05], [0.95 + k * 0.25, 0.01, 0.01]], 2.0, 8)
		llama.material_override = fuego
		llama.position = Vector3((k - 1) * 0.13, 0.10, (k % 2) * 0.12)
		nodo.add_child(llama)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.60, 0.28)
	luz.light_energy = 9.0
	luz.omni_range = 34.0
	luz.omni_attenuation = 0.7
	luz.position.y = 1.9
	nodo.add_child(luz)
	return luz


## Mapa de relieve de todo el valle: norte arriba, curvas de nivel cada 50 m.
static func hacer_mapa(relieve: TerrenoDatos) -> ImageTexture:
	var ancho := 384
	var paso := TerrenoDatos.MITAD * 2.0 / ancho
	var alto := int(TerrenoDatos.LARGO * TerrenoDatos.CELDA / paso)
	var bytes := PackedByteArray()
	bytes.resize(ancho * alto * 3)
	for iy in alto:
		var z := (iy + 0.5) * paso - TerrenoDatos.MITAD
		var cauce := camino(z)
		for ix in ancho:
			var x := (ix + 0.5) * paso - TerrenoDatos.MITAD
			var h := relieve.altura(x, z)
			var dx := relieve.altura(x + paso, z) - h
			var dz := relieve.altura(x, z + paso) - h
			var luz := clampf(0.72 + (dx * 0.6 + dz * 0.6) / paso * 0.42, 0.42, 1.10)
			var c := Color("7d7a58").lerp(Color("a08a68"), smoothstep(40.0, 160.0, h)).lerp(Color("c9c6c0"), smoothstep(300.0, 620.0, h))
			if absf(x - cauce) < 13.0:
				c = Color("d8cba6")
			if int(floor(h / 50.0)) != int(floor((h + dx) / 50.0)) or int(floor(h / 50.0)) != int(floor((h + dz) / 50.0)):
				luz *= 0.78
			var i := (iy * ancho + ix) * 3
			bytes[i] = int(clampf(c.r * luz, 0, 1) * 255)
			bytes[i + 1] = int(clampf(c.g * luz, 0, 1) * 255)
			bytes[i + 2] = int(clampf(c.b * luz, 0, 1) * 255)
	return ImageTexture.create_from_image(Image.create_from_data(ancho, alto, false, Image.FORMAT_RGB8, bytes))


## Aldea de adobe abandonada, a media distancia. Sirve de referencia y para explorar.
func _aldea() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 2
	var puestas: Array[Vector2] = []
	var intentos := 0
	while puestas.size() < 14 and intentos < 2000:
		intentos += 1
		var p := Vector2(-190, 120) + Vector2(azar.randfn(0, 55), azar.randfn(0, 70))
		var medida := Vector3(azar.randf_range(7, 13), azar.randf_range(3.2, 6.5), azar.randf_range(7, 12))
		if _tapa_un_tiro(p, 18.0):
			continue
		var choca := false
		for otra in puestas:
			choca = choca or otra.distance_to(p) < 19.0
		if choca:
			continue
		puestas.append(p)
		_casa(p, medida, azar.randf_range(-0.5, 0.5), azar)
	# El pozo, en el hueco más céntrico
	var mejor := INF
	for dx in range(-70, 71, 5):
		for dz in range(-80, 81, 5):
			var p := Vector2(-190 + dx, 120 + dz)
			if puestas.all(func(q: Vector2) -> bool: return q.distance_to(p) > 12.5) and Vector2(dx, dz).length() < mejor:
				mejor = Vector2(dx, dz).length()
				_sitio_del_pozo = p


## Casa de adobe: muros con textura calculada, borde de techo, vigas que asoman, puerta y ventana hundidas.
func _casa(p: Vector2, medida: Vector3, giro: float, azar: RandomNumberGenerator) -> void:
	var casa := Node3D.new()
	casa.position = Vector3(p.x, altura(p.x, p.y) + medida.y * 0.5 - 1.2, p.y)
	casa.rotation.y = giro
	add_child(casa)
	_sombra(p.x, p.y, maxf(medida.x, medida.z) * 0.62, medida.y)
	var adobe := Colores.adobe(azar.randf())
	var oscuro := Colores.mate(Color("241a14"))
	var techo := medida.y * 0.5 + 1.2
	var frente := medida.z * 0.5
	var suelo := 1.2 - medida.y * 0.5
	casa.add_child(_caja(medida + Vector3(0, 2.4, 0), Vector3.ZERO, adobe))
	for lado: float in [-1.0, 1.0]:
		casa.add_child(_caja(Vector3(medida.x + 0.3, 0.7, 0.45), Vector3(0, techo + 0.25, lado * (frente - 0.1)), adobe))
		casa.add_child(_caja(Vector3(0.45, 0.7, medida.z + 0.1), Vector3(lado * (medida.x * 0.5 - 0.1), techo + 0.25, 0), adobe))
	var vigas := int(medida.x / 1.25)
	for i in vigas:
		var x := (i + 0.5) / vigas * (medida.x - 0.8) - (medida.x - 0.8) * 0.5
		casa.add_child(_caja(Vector3(0.2, 0.2, 0.7), Vector3(x, techo - 0.45, frente + 0.25), Colores.madera()))
	# Puerta y ventana: un hueco oscuro con marco de madera que sobresale
	for hueco: Array in [[Vector2(medida.x * 0.2, suelo + 1.05), Vector2(1.2, 2.1)], [Vector2(-medida.x * 0.25, suelo + 1.6), Vector2(1.0, 0.9)]]:
		var c: Vector2 = hueco[0]
		var t: Vector2 = hueco[1]
		casa.add_child(_caja(Vector3(t.x, t.y, 0.06), Vector3(c.x, c.y, frente + 0.01), oscuro))
		casa.add_child(_caja(Vector3(t.x + 0.36, 0.18, 0.24), Vector3(c.x, c.y + t.y * 0.5 + 0.09, frente + 0.06), Colores.madera()))
		for lado: float in [-1.0, 1.0]:
			casa.add_child(_caja(Vector3(0.12, t.y, 0.18), Vector3(c.x + lado * (t.x * 0.5 + 0.06), c.y, frente + 0.05), Colores.madera()))
	# Un pedazo de muro caído al costado
	if azar.randf() < 0.6:
		casa.add_child(_caja(Vector3(1.8, 1.7 + 1.2, 0.5), Vector3(medida.x * 0.5 + 1.3, suelo + 0.25, frente - 0.8), adobe))
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida + Vector3(0, 3.4, 0)
	forma.shape = caja
	forma.transform = casa.transform
	_cuerpo.add_child(forma)


func _caja(medida: Vector3, lugar: Vector3, material: Material) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = medida
	nodo.mesh = malla
	nodo.position = lugar
	nodo.material_override = material
	return nodo


## Convierte una malla lisa en caras planas y la deforma un poco.
func _facetar(origen: PrimitiveMesh, deformar: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var caras := origen.get_faces()
	for i in range(0, caras.size(), 3):
		var tri: Array[Vector3] = []
		for k in 3:
			var v := caras[i + k]
			var clave := v.snapped(Vector3.ONE * 0.01)
			tri.append(v * (1.0 + deformar * sin(clave.x * 7.0 + clave.y * 13.0 + clave.z * 17.0)))
		var normal := (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
		for v in tri:
			st.set_normal(normal)
			st.add_vertex(v)
	return st.commit()


## Agrupa por cuadros de 256 m, para que la cámara descarte lo que no ve.
## Lo `menudo` no se dibuja de lejos en el valle, pero sí con la mira o el telémetro.
func _sembrar(malla: Mesh, lugares: Array[Transform3D], color: Color, material: Material = null, menudo := false) -> void:
	var cuadros := {}
	for lugar in lugares:
		var clave := Vector2i(floori(lugar.origin.x / 256.0), floori(lugar.origin.z / 256.0))
		if not cuadros.has(clave):
			cuadros[clave] = []
		cuadros[clave].append(lugar)
	for clave: Vector2i in cuadros:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = malla
		multi.instance_count = cuadros[clave].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i, cuadros[clave][i])
		var nodo := MultiMeshInstance3D.new()
		nodo.multimesh = multi
		nodo.material_override = material if material != null else Colores.mate(color)
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nodo)
		if menudo:
			_menudos.append(nodo)
	ver_detalle_lejano(false)


func reflejar(cielo: Color) -> void:
	_material_agua.set_shader_parameter("cielo", cielo)


func ver_detalle_lejano(si: bool) -> void:
	for nodo in _menudos:
		nodo.visibility_range_end = 0.0 if si else 650.0


## Polvo que el viento arrastra a ras del suelo: su rumbo dice de dónde sopla allá lejos.
func _polvareda(centro: Vector3, radio: float) -> void:
	var polvo := CPUParticles3D.new()
	polvo.amount = 16
	polvo.lifetime = 7.0
	polvo.preprocess = 7.0
	polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	polvo.emission_box_extents = Vector3(radio, 0.8, radio)
	polvo.gravity = Vector3.ZERO
	polvo.spread = 6.0
	polvo.scale_amount_min = 2.5
	polvo.scale_amount_max = 6.0
	var crece := Curve.new()
	crece.add_point(Vector2(0, 0.45))
	crece.add_point(Vector2(1, 1.0))
	polvo.scale_amount_curve = crece
	var aparece := Gradient.new()
	aparece.set_color(0, Color(1, 1, 1, 0))
	aparece.set_color(1, Color(1, 1, 1, 0))
	aparece.add_point(0.35, Color(1, 1, 1, 1))
	polvo.color_ramp = aparece
	var plano := QuadMesh.new()
	plano.size = Vector2(1.8, 0.7)
	var redondo := GradientTexture2D.new()
	redondo.fill = GradientTexture2D.FILL_RADIAL
	redondo.fill_from = Vector2(0.5, 0.5)
	redondo.fill_to = Vector2(1.0, 0.5)
	redondo.width = 64
	redondo.height = 64
	var borde := Gradient.new()
	borde.set_color(0, Color(1, 1, 1, 0.30))
	borde.set_color(1, Color(1, 1, 1, 0))
	redondo.gradient = borde
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color("ead3ab")
	material.albedo_texture = redondo
	material.no_depth_test = false
	plano.material = material
	polvo.mesh = plano
	polvo.position = Vector3(centro.x, altura(centro.x, centro.z) + 1.0, centro.z)
	add_child(polvo)
	_polvos.append(polvo)


## Mueve la hierba, las hojas y el polvo con el viento.
func mover_aire(viento: Vector3) -> void:
	var plano := Vector2(viento.x, viento.z)
	_material_hierba.set_shader_parameter("viento", plano)
	Planta.material().set_shader_parameter("viento", plano)
	for polvo in _polvos:
		polvo.direction = viento.normalized()
		polvo.initial_velocity_min = viento.length() * 0.7
		polvo.initial_velocity_max = viento.length() * 1.1


## Bajo la lluvia no se levanta polvo.
func hay_polvo(si: bool) -> void:
	for polvo in _polvos:
		polvo.emitting = si
		polvo.visible = si


## Suelo mojado (1) o seco (0). Con el cielo cubierto las sombras casi se borran.
func mojar(cuanto: float) -> void:
	_material_suelo.set_shader_parameter("mojado", cuanto)
	material_sombra().set_shader_parameter("fuerza", 0.34)
