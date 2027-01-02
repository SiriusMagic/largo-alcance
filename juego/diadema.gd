class_name Diadema
extends RefCounted
## La diadema de las orejeras: una cinta tensa de una copa a la otra, medida sobre lo que haya en la cabeza (casco, gorra, pelo o
## pasamontañas). Así queda pegada a cada uno sin atravesarlo. Antes era un arco fijo, del tamaño del casco anterior.

const COPA := Vector3(0.118, 1.744, -0.029)   ## el centro de la copa, en metros del cuerpo de pie
const BAJA := 0.030                            ## lo que bajan las copas con el sombrero de ala, para caber debajo de ella
const ANCHO := 0.022
const GRUESO := 0.005
const AIRE := 0.002                            ## lo que se separa de la tela o del casco

static var _hechas := {}


## `mallas` es [malla, dónde va, cuánto la engorda su tela al dibujarse], en metros del cuerpo de pie. `atras`: por la nuca y no por arriba.
static func cinta(clave: Array, mallas: Array, atras := false) -> ArrayMesh:
	if not _hechas.has(clave):
		_hechas[clave] = _coser(camino(mallas, atras), atras)
	return _hechas[clave]


## Por dónde pasa la cara de adentro: [punto, hacia afuera], de la copa derecha a la izquierda. En el plano de la cinta, desde el centro.
static func camino(mallas: Array, atras := false) -> Array:
	var puntos := PackedVector2Array([Vector2(COPA.x, 0), Vector2(-COPA.x, 0)])
	# El corte de las mallas por el medio y los dos bordes de la cinta
	for d: Array in mallas:
		for s in (d[0] as Mesh).get_surface_count():
			var de := (d[0] as Mesh).surface_get_arrays(s)
			var v: PackedVector3Array = de[Mesh.ARRAY_VERTEX]
			if d[2] != 0.0:
				var n: PackedVector3Array = de[Mesh.ARRAY_NORMAL]
				for i in v.size():
					v[i] += n[i] * (d[2] as float)
			v = (d[1] as Transform3D) * v
			var orden: PackedInt32Array = de[Mesh.ARRAY_INDEX] if de[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var plano := PackedVector3Array()      # x, lo que se aleja del centro, y lo que se corta
			for p in v:
				plano.append(Vector3(p.x, p.z - COPA.z, p.y - COPA.y + BAJA) if atras else Vector3(p.x, p.y - COPA.y, p.z - COPA.z))
			for i in range(0, orden.size(), 3):
				for k in 3:
					var a := plano[orden[i + k]]
					var b := plano[orden[i + (k + 1) % 3]]
					if maxf(a.y, b.y) < 0.003 or minf(absf(a.z), absf(b.z)) > 0.05:
						continue
					for corte: float in [-ANCHO * 0.5, 0.0, ANCHO * 0.5]:
						if (a.z - corte) * (b.z - corte) <= 0.0 and a.z != b.z:
							var p := a.lerp(b, (corte - a.z) / (b.z - a.z))
							if p.y > 0.003:
								puntos.append(Vector2(p.x, p.y))
	var borde := Geometry2D.convex_hull(puntos)
	var van: Array = []
	for i in 61:
		var hacia := Vector2.from_angle(lerpf(-PI / 3.0, PI * 4.0 / 3.0, i / 60.0))
		var toca := borde[0]
		for p in borde:
			if p.dot(hacia) > toca.dot(hacia):
				toca = p
		van.append([toca + hacia * AIRE, hacia])
	return van


static func _coser(van: Array, atras: bool) -> ArrayMesh:
	var al_cuerpo := func(p: Vector2, lado: float) -> Vector3:
		return Vector3(p.x, COPA.y - BAJA + lado, COPA.z + p.y) if atras else Vector3(p.x, COPA.y + p.y, COPA.z + lado)
	# El corte de la cinta: [hacia los lados, hacia afuera], con los cantos matados
	var corte: Array[Vector2] = [Vector2(-0.5, 0.2), Vector2(-0.42, 1.0), Vector2(0.42, 1.0), Vector2(0.5, 0.2), Vector2(0.5, 0.0), Vector2(-0.5, 0.0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in corte.size():
		var d := corte[c]
		var e := corte[(c + 1) % corte.size()]
		for i in van.size():
			var p: Vector2 = van[i][0]
			var n: Vector2 = van[i][1]
			var a: Vector3 = al_cuerpo.call(p + n * d.y * GRUESO, d.x * ANCHO)
			var b: Vector3 = al_cuerpo.call(p + n * e.y * GRUESO, e.x * ANCHO)
			var normal := Vector2(e.y * GRUESO - d.y * GRUESO, (d.x - e.x) * ANCHO).normalized() * -1.0
			var afuera: Vector3 = al_cuerpo.call(p + n, 0.0) - al_cuerpo.call(p, 0.0)
			var costado := Vector3.UP if atras else Vector3.BACK
			var suya := (costado * normal.x + afuera * normal.y).normalized()
			for q: Vector3 in [a, b]:
				st.set_normal(suya)
				st.set_uv(Vector2(i * 0.02, d.x))
				st.add_vertex(q)
		var base := c * van.size() * 2
		for i in van.size() - 1:
			var k := base + i * 2
			for j: int in ([0, 1, 2, 1, 3, 2] if atras else [0, 2, 1, 1, 2, 3]):
				st.add_index(k + j)
	return st.commit()
