class_name Molde
extends RefCounted
## Junta piezas por material en una sola malla por hueso, para que el teléfono dibuje poco.
## Casi todo sale de `tubo`: anillos ovalados apilados. Con exponente 2 son redondos; con 5, cajas de bordes suaves.

var _partes := {}      ## material -> SurfaceTool


func poner(malla: Mesh, material: Material, lugar := Transform3D.IDENTITY) -> void:
	if not _partes.has(material):
		var nueva := SurfaceTool.new()
		nueva.begin(Mesh.PRIMITIVE_TRIANGLES)
		_partes[material] = nueva
	if material is StandardMaterial3D and (material as StandardMaterial3D).vertex_color_use_as_albedo:
		malla = _con_tono(malla)
	(_partes[material] as SurfaceTool).append_from(malla, 0, lugar)


## Los materiales de Perfil leen el tono de cada vértice: a las piezas de aquí se les pone el de base, o saldrían negras.
static func _con_tono(malla: Mesh) -> Mesh:
	var a := malla.surface_get_arrays(0)
	if a[Mesh.ARRAY_COLOR] != null:
		return malla
	var c := PackedColorArray()
	c.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	c.fill(Perfil.BASE)
	a[Mesh.ARRAY_COLOR] = c
	var otra := ArrayMesh.new()
	otra.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return otra


func en(nodo: Node3D) -> void:
	for material: Material in _partes:
		var pieza := MeshInstance3D.new()
		pieza.mesh = (_partes[material] as SurfaceTool).commit()
		pieza.material_override = material
		pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(pieza)


## Cada anillo es [altura, medio ancho, medio fondo, corrido x, corrido z]. De abajo hacia arriba.
static func tubo(anillos: Array, exponente := 2.0, lados := 14) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var puntos: Array[PackedVector3Array] = []
	for a: Array in anillos:
		var fila := PackedVector3Array()
		for i in lados:
			var t := TAU * i / lados
			var c := signf(cos(t)) * pow(absf(cos(t)), 2.0 / exponente)
			var s := signf(sin(t)) * pow(absf(sin(t)), 2.0 / exponente)
			fila.append(Vector3(c * a[1] + (a[3] if a.size() > 3 else 0.0), a[0], s * a[2] + (a[4] if a.size() > 4 else 0.0)))
		puntos.append(fila)
	for k in puntos.size() - 1:
		for i in lados:
			var j := (i + 1) % lados
			for p: Vector3 in [puntos[k][i], puntos[k][j], puntos[k + 1][i], puntos[k][j], puntos[k + 1][j], puntos[k + 1][i]]:
				st.add_vertex(p)
	# Tapas, con su propio grupo para que el borde quede marcado
	st.set_smooth_group(1)
	for tapa: int in [0, puntos.size() - 1]:
		var fila := puntos[tapa]
		var centro := Vector3.ZERO
		for p in fila:
			centro += p / fila.size()
		for i in lados:
			var j := (i + 1) % lados
			var tri: Array[Vector3] = [centro, fila[j], fila[i]]
			if tapa > 0:
				tri = [centro, fila[i], fila[j]]
			for p in tri:
				st.add_vertex(p)
	st.generate_normals()
	return st.commit()


## Caja de bordes suaves centrada en el origen.
static func bloque(medida: Vector3, exponente := 7.0) -> ArrayMesh:
	var m := medida * 0.5
	var b := minf(minf(m.x, m.z), m.y) * 0.22
	return tubo([[-m.y, m.x - b, m.z - b], [-m.y + b, m.x, m.z], [m.y - b, m.x, m.z], [m.y, m.x - b, m.z - b]], exponente, 16)


## Tubo recto entre dos puntos.
static func barra(a: Vector3, b: Vector3, ra: float, rb: float, lados := 10) -> Array:
	var malla := tubo([[0.0, ra, ra], [a.distance_to(b), rb, rb]], 2.0, lados)
	return [malla, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), a)]


static func bola(rx: float, ry: float, rz: float) -> ArrayMesh:
	var anillos := []
	for i in 7:
		var a := lerpf(-1.45, 1.45, i / 6.0)
		anillos.append([sin(a) * ry, cos(a) * rx, cos(a) * rz])
	return tubo(anillos, 2.0, 12)


## Tela abierta por delante, para pelo y capuchas. Cada fila es [altura, medio ancho, medio fondo, corrido z, abertura]:
## la abertura va del frente a cada borde, en radianes. Se ve por dentro y por fuera.
static func abierto(filas: Array, lados := 22) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rejilla: Array[PackedVector3Array] = []
	for f: Array in filas:
		var fila := PackedVector3Array()
		for i in lados + 1:
			var a := lerpf(f[4], TAU - (f[4] as float), i / float(lados))
			fila.append(Vector3(sin(a) * f[1], f[0], -cos(a) * f[2] + f[3]))
		rejilla.append(fila)
	for cara: int in [0, 1]:
		st.set_smooth_group(cara)
		for k in rejilla.size() - 1:
			for i in lados:
				var tri: Array[Vector3] = [rejilla[k][i], rejilla[k + 1][i], rejilla[k][i + 1], rejilla[k][i + 1], rejilla[k + 1][i], rejilla[k + 1][i + 1]]
				if cara == 1:
					tri.reverse()
				for p in tri:
					st.add_vertex(p)
	st.generate_normals()
	return st.commit()
