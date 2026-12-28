class_name Mundo
extends Node3D
## Arma el valle: trozos de terreno, rocas, árboles y una aldea vacía.

const SEMILLA := 77
const LIBRE := 11.0  ## metros sin rocas ni árboles a cada lado de las líneas de tiro del Mirador

var datos: TerrenoDatos = preload("res://mundo/alturas.res")
var _lineas: Array[PackedVector2Array] = []
var _cuerpo := StaticBody3D.new()


## `mirador` y `blancos` sirven para no plantar nada que tape los tiros de prueba.
func construir(mirador: Vector3, blancos: Array[Vector3]) -> void:
	for b in blancos:
		_lineas.append(PackedVector2Array([Vector2(mirador.x, mirador.z), Vector2(b.x, b.z)]))
	add_child(_cuerpo)
	_terreno()
	_aldea()
	_rocas()
	_arboles()


func altura(x: float, z: float) -> float:
	return datos.altura(x, z)


func _terreno() -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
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
	while lugares.size() < 700:
		var x := azar.randf_range(-900, 900)
		var z := azar.randf_range(-1700, 1700)
		var tam := 0.5 + 3.2 * pow(azar.randf(), 3.0)
		if _tapa_un_tiro(Vector2(x, z), LIBRE + tam) or Vector2(x, z - 1090).length() < 30:
			continue
		var base := Basis.from_euler(Vector3(azar.randf() * 0.4, azar.randf() * TAU, azar.randf() * 0.4))
		base = base.scaled(Vector3(tam * azar.randf_range(0.8, 1.5), tam * azar.randf_range(0.6, 1.0), tam))
		var lugar := Transform3D(base, Vector3(x, altura(x, z) + tam * 0.15, z))
		lugares.append(lugar)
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
	_sembrar(_facetar(malla, 0.22), lugares, Color("9a7b60"))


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


func _sembrar(malla: Mesh, lugares: Array[Transform3D], color: Color) -> void:
	# Un grupo por franja del valle, para que la cámara descarte los que no ve
	var franjas := {}
	for lugar in lugares:
		var clave := floori(lugar.origin.z / 500.0)
		if not franjas.has(clave):
			franjas[clave] = []
		franjas[clave].append(lugar)
	for clave: int in franjas:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = malla
		multi.instance_count = franjas[clave].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i, franjas[clave][i])
		var nodo := MultiMeshInstance3D.new()
		nodo.multimesh = multi
		nodo.material_override = Colores.mate(color)
		add_child(nodo)
