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
var rumbo_sombra := Vector3.FORWARD   ## hacia dónde caen las sombras
var largo_sombra := 1.7               ## metros de sombra por metro de alto


## `mirador` y `blancos` sirven para no plantar nada que tape los tiros de prueba.
func construir(mirador: Vector3, blancos: Array[Vector3]) -> void:
	for b in blancos:
		_lineas.append(PackedVector2Array([Vector2(mirador.x, mirador.z), Vector2(b.x, b.z)]))
	add_child(_cuerpo)
	_terreno()
	_aldea()
	_rocas()
	_arboles()
	_matas()
	_poner_sombras()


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
	for tz in TerrenoDatos.TROZOS:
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
	_sembrar(roca, lugares, Color("9a7b60"))
	_sembrar(roca, chicas, Color("9a7b60"), null, true)


## Mismo cauce que dibuja herramientas/hornear_mundo.gd
static func camino(z: float) -> float:
	return 130.0 * sin(z / 520.0) + 60.0 * sin(z / 210.0 + 1.0)


## Arbustos bajos y mechones de hierba seca, pocos y agrupados. No chocan: la bala y el láser los atraviesan.
func _matas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 3
	var arbustos: Array[Transform3D] = []
	var hierba: Array[Transform3D] = []
	for grupo in 620:
		var z0 := azar.randf_range(-1650, 1650)
		var x0 := camino(z0) + azar.randfn(0.0, 260.0)
		if grupo < 26:  # Unos cuantos en el Mirador, donde empieza la partida
			var a := azar.randf() * TAU
			var r := azar.randf_range(7, 60)
			x0 = cos(a) * r
			z0 = 1082 + sin(a) * r
		for i in azar.randi_range(3, 7):
			var x := x0 + azar.randfn(0.0, 3.4)
			var z := z0 + azar.randfn(0.0, 3.4)
			if Vector2(x, z - 1078).length() < 5.0 or _tapa_un_tiro(Vector2(x, z), 3.0):
				continue
			var giro := Basis(Vector3.UP, azar.randf() * TAU)
			var suelo := Vector3(x, altura(x, z), z)
			if i == 0 and azar.randf() < 0.75:
				var t := azar.randf_range(0.35, 0.85)
				arbustos.append(Transform3D(giro.scaled(Vector3(t * 1.35, t * 0.8, t * 1.2)), suelo + Vector3(0, t * 0.35, 0)))
				_sombra(x, z, t * 1.45, t * 0.9)
			else:
				var t := azar.randf_range(0.28, 0.62)
				hierba.append(Transform3D(giro.scaled(Vector3.ONE * t), suelo))
	_sembrar(_arbusto(), arbustos, Color("8f8a56"), null, true)
	_sembrar(_mechon(), hierba, Color("cdb068"), null, true)


## Un arbusto: tres bultos suaves y unas ramitas secas que asoman.
func _arbusto() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 2.0
	bola.radial_segments = 8
	bola.rings = 3
	var caras := bola.get_faces()
	for bulto: Array in [[Vector3(0, 0.1, 0), 0.72], [Vector3(0.55, -0.1, 0.15), 0.52], [Vector3(-0.42, -0.12, 0.35), 0.56]]:
		for v in caras:
			var onda := 1.0 + 0.10 * sin(v.x * 9.0 + v.z * 7.0) * cos(v.y * 8.0)
			st.set_normal((v + Vector3(0, 0.35, 0)).normalized())
			st.add_vertex(bulto[0] + v * onda * (bulto[1] as float))
	for i in 11:
		var a := TAU * i / 11.0
		var fuera := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-fuera.z, 0, fuera.x) * 0.035
		var punta := fuera * (0.75 + 0.35 * absf(sin(i * 2.3))) + Vector3.UP * (0.65 + 0.5 * absf(cos(i * 1.7)))
		var hoja: Array[Vector3] = [fuera * 0.3 - lado, punta, fuera * 0.3 + lado]
		for vuelta in 2:
			for v in hoja:
				st.set_normal((Vector3.UP * 2.0 + fuera).normalized())
				st.add_vertex(v)
			hoja.reverse()
	return st.commit()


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
	var troncos: Array[Transform3D] = []
	var copas: Array[Transform3D] = []
	var intentos := 0
	while copas.size() < 320 and intentos < 6000:
		intentos += 1
		var z := azar.randf_range(-1650, 1650)
		var x := azar.randfn(0.0, 170.0)
		var y := altura(x, z)
		if y > 45.0 or _tapa_un_tiro(Vector2(x, z), LIBRE) or _tapa_un_tiro(Vector2(x, z), 2.0):
			continue
		var alto := azar.randf_range(5.0, 10.0)
		var giro := Basis(Vector3.UP, azar.randf() * TAU)
		troncos.append(Transform3D(giro.scaled(Vector3(0.18, alto * 0.4, 0.18)), Vector3(x, y + alto * 0.2, z)))
		copas.append(Transform3D(giro.scaled(Vector3(alto * 0.16, alto * 0.42, alto * 0.16)), Vector3(x, y + alto * 0.58, z)))
		_sombra(x, z, alto * 0.17, alto * 0.85)
		var forma := CollisionShape3D.new()
		var cilindro := CylinderShape3D.new()
		cilindro.radius = 0.25
		cilindro.height = alto * 0.8
		forma.shape = cilindro
		forma.position = Vector3(x, y + alto * 0.4, z)
		_cuerpo.add_child(forma)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 1.0
	tronco.bottom_radius = 1.0
	tronco.height = 1.0
	tronco.radial_segments = 5
	tronco.rings = 0
	_sembrar(_facetar(tronco, 0.0), troncos, Color("5b4533"))
	var copa := SphereMesh.new()
	copa.radius = 1.0
	copa.height = 2.0
	copa.radial_segments = 6
	copa.rings = 3
	_sembrar(_facetar(copa, 0.12), copas, Color("6f7a45"))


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


func _casa(p: Vector2, medida: Vector3, giro: float, azar: RandomNumberGenerator) -> void:
	var casa := Node3D.new()
	casa.position = Vector3(p.x, altura(p.x, p.y) + medida.y * 0.5 - 1.2, p.y)
	casa.rotation.y = giro
	add_child(casa)
	_sombra(p.x, p.y, maxf(medida.x, medida.z) * 0.62, medida.y)
	var adobe := Color("c99a68").lerp(Color("b3814f"), azar.randf())
	casa.add_child(_caja(medida + Vector3(0, 2.4, 0), Vector3.ZERO, adobe))
	# Borde del techo, puerta y ventana
	casa.add_child(_caja(Vector3(medida.x + 0.5, 0.4, medida.z + 0.5), Vector3(0, medida.y * 0.5 + 1.2, 0), adobe.darkened(0.15)))
	casa.add_child(_caja(Vector3(1.3, 2.3, 0.1), Vector3(medida.x * 0.2, 2.35 - medida.y * 0.5, medida.z * 0.5 + 0.02), Color("2b211a")))
	casa.add_child(_caja(Vector3(1.0, 0.9, 0.1), Vector3(-medida.x * 0.25, 2.8 - medida.y * 0.5, medida.z * 0.5 + 0.02), Color("2b211a")))
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida + Vector3(0, 2.8, 0)
	forma.shape = caja
	forma.transform = casa.transform
	_cuerpo.add_child(forma)


func _caja(medida: Vector3, lugar: Vector3, color: Color) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = medida
	nodo.mesh = malla
	nodo.position = lugar
	nodo.material_override = Colores.mate(color)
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


func ver_detalle_lejano(si: bool) -> void:
	for nodo in _menudos:
		nodo.visibility_range_end = 0.0 if si else 650.0
