class_name Pelaje
extends RefCounted
## Pelo de verdad para ver de cerca: hebras sueltas que nacen de la piel (o de la cáscara del peinado) en las zonas que toca:
## cejas, bigote, perilla, barba y cabeza. De lejos no se dibujan: basta la forma de abajo.

const SE_VE_HASTA := 22.0                 ## metros

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()
var _azar := RandomNumberGenerator.new()
var _pelo := Color.BLACK
var _canas := 0.0


func _init(pelo: Color, canas: float, semilla: int) -> void:
	_pelo = pelo
	_canas = canas
	_azar.seed = semilla


## Un punto al azar de esa malla por cada triángulo elegido, según su área. `cae` recibe [punto, normal, uv] y dice qué hebra nace ahí:
## [dirección, largo, ancho, cuánto se levanta, cuánto cuelga, oscuro], o nada.
func sembrar(malla: Mesh, cara: int, cuantas: int, cae: Callable) -> void:
	var a := malla.surface_get_arrays(cara)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var i: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	# Solo los triángulos donde de verdad nace algo
	var van := PackedInt32Array()
	var suma := PackedFloat32Array()
	var total := 0.0
	for t in range(0, i.size(), 3):
		var sirve := false
		for q: Vector3 in [Vector3(0.34, 0.33, 0.33), Vector3(0.8, 0.1, 0.1), Vector3(0.1, 0.8, 0.1), Vector3(0.1, 0.1, 0.8)]:
			var u := uv[i[t]] * q.x + uv[i[t + 1]] * q.y + uv[i[t + 2]] * q.z if not uv.is_empty() else Vector2.ZERO
			var p := v[i[t]] * q.x + v[i[t + 1]] * q.y + v[i[t + 2]] * q.z
			if not (cae.call(p, n[i[t]], u) as Array).is_empty():
				sirve = true
				break
		if sirve:
			total += (v[i[t + 1]] - v[i[t]]).cross(v[i[t + 2]] - v[i[t]]).length()
			van.append(t)
			suma.append(total)
	if van.is_empty():
		return
	var hechas := 0
	for intento in cuantas * 4:
		if hechas >= cuantas:
			return
		var t := van[mini(suma.bsearch(_azar.randf() * total), van.size() - 1)]
		var x := _azar.randf()
		var y := _azar.randf()
		if x + y > 1.0:
			x = 1.0 - x
			y = 1.0 - y
		var w := 1.0 - x - y
		var p := v[i[t]] * w + v[i[t + 1]] * x + v[i[t + 2]] * y
		var nor := (n[i[t]] * w + n[i[t + 1]] * x + n[i[t + 2]] * y).normalized()
		var u := uv[i[t]] * w + uv[i[t + 1]] * x + uv[i[t + 2]] * y if not uv.is_empty() else Vector2.ZERO
		var que: Array = cae.call(p, nor, u)
		if que.is_empty():
			continue
		hechas += 1
		hebra(p, nor, que[0], que[1], que[2], que[3], que[4], que[5])


func hebra(p: Vector3, n: Vector3, va: Vector3, largo: float, ancho: float, alza: float, cuelga: float, oscuro: float) -> void:
	va = (va + Vector3(_azar.randf_range(-0.22, 0.22), _azar.randf_range(-0.22, 0.22), _azar.randf_range(-0.22, 0.22))).normalized()
	va = (va - n * va.dot(n) * 0.9).normalized()
	largo *= _azar.randf_range(0.65, 1.2)
	ancho *= _azar.randf_range(0.7, 1.25)
	var lado := va.cross(n).normalized()
	var luz := (n + lado * _azar.randf_range(-0.7, 0.7) + Vector3(0, 0.15, 0)).normalized()
	var tono := _pelo.lightened(_azar.randf_range(0.40, 0.72)) if _azar.randf() < _canas else _pelo.darkened(_azar.randf_range(0.0, 0.50))
	tono = tono.darkened(oscuro).srgb_to_linear()
	var antes := _v.size()
	const PASOS := 4
	for k in PASOS + 1:
		var f := float(k) / PASOS
		var q := p + n * (alza * sin(minf(1.0, f * 1.6 + 0.25) * PI * 0.5)) + va * largo * f + Vector3(0, -cuelga * largo * f * f, 0)
		var w := ancho * (1.0 - f * f * 0.92) * 0.5
		var c := tono * (0.66 + 0.40 * minf(1.0, f * 2.2))
		c.a = 1.0
		for s: float in [-1.0, 1.0]:
			_v.append(q + lado * w * s)
			_n.append(luz)
			_c.append(c)
	for k in PASOS:
		var b := antes + k * 2
		_i.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])


func nodo(lugar: Transform3D) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_INDEX] = _i
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.62
	m.metallic_specular = 0.35
	malla.surface_set_material(0, m)
	var hecho := MeshInstance3D.new()
	hecho.mesh = malla
	hecho.transform = lugar
	hecho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hecho.visibility_range_end = SE_VE_HASTA
	return hecho
