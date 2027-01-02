class_name Funda
extends RefCounted
## Lo que se ajusta a la cabeza del soldado: el pasamontañas y las máscaras de gas. Se mide la cabeza una vez, como un campo de radios por
## altura y por vuelta, y cada prenda es una cáscara a unos milímetros de ahí. Antes llevaban las medidas de la cabeza anterior, más alta y
## más plana: el pasamontañas asomaba por el casco y la cara atravesaba las máscaras.

const EJE_Z := -0.045            ## el eje de la cabeza, en metros del cuerpo de pie. El frente es -Z
const CUELLO := 1.494            ## donde empieza a medirse
const SIEN := 1.742              ## hasta aquí se mide en horizontal; más arriba, desde ese centro hacia la coronilla
const PASO := 0.006
const VUELTA := 72
const FILAS := 58                ## 42 hasta la sien y 16 hasta la coronilla
const RECTAS := 42
const OJOS := Vector2(0.0325, 1.7185)

static var _campos := {}
static var _hechas := {}


# --- La cabeza, medida --------------------------------------------------------

## Cuánto sobresale la cabeza en cada fila y vuelta, alisado. Con `pelo`, también el pelo, y más ceñido: para las correas.
static func campo(pelo := false) -> PackedFloat32Array:
	if _campos.has(pelo):
		return _campos[pelo]
	var crudo := PackedFloat32Array()
	crudo.resize(FILAS * VUELTA)
	var todo := Soldado.escena("soldado_ligero").instantiate()
	for malla: MeshInstance3D in todo.find_children("*", "MeshInstance3D", true, false):
		if malla.name == &"cabeza" or (pelo and malla.name == &"pelo"):
			for s in malla.mesh.get_surface_count():
				_medir(malla.mesh.surface_get_arrays(s), crudo)
	todo.free()
	# Lo más alto de alrededor y luego parejo: la tela y la goma no entran en cada hueco
	var alto := crudo if pelo else _pasar(crudo, func(a: float, b: float) -> float: return maxf(a, b), 1)
	for vez in 4:
		alto = _pasar(alto, func(a: float, b: float) -> float: return maxf(a, b) if minf(a, b) == 0.0 else a, 1)
	var liso := alto
	for vez in 2:
		liso = _parejo(liso)
	for i in liso.size():
		liso[i] = maxf(liso[i], crudo[i])
	# En la coronilla todas las vueltas son el mismo punto
	var cima := 0.0
	for k in VUELTA:
		cima += liso[(FILAS - 1) * VUELTA + k] / VUELTA
	for f in range(FILAS - 5, FILAS):
		for k in VUELTA:
			liso[f * VUELTA + k] = lerpf(liso[f * VUELTA + k], cima, (f - FILAS + 6) / 5.0)
	_campos[pelo] = liso
	return liso


static func _medir(de: Array, crudo: PackedFloat32Array) -> void:
	var v: PackedVector3Array = de[Mesh.ARRAY_VERTEX]
	var orden: PackedInt32Array = de[Mesh.ARRAY_INDEX]
	for i in range(0, orden.size(), 3):
		var a := v[orden[i]]
		var b := v[orden[i + 1]]
		var c := v[orden[i + 2]]
		if maxf(a.y, maxf(b.y, c.y)) < CUELLO or maxf(absf(a.x), maxf(absf(b.x), absf(c.x))) > 0.11:
			continue
		var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 0.004), 1, 14)
		for p in n + 1:
			for q in n + 1 - p:
				var e := a + (b - a) * (float(p) / n) + (c - a) * (float(q) / n)
				var s := _fila_de(e)
				if s < 0.0:
					continue
				var k := clampi(roundi(s), 0, FILAS - 1) * VUELTA + posmod(roundi(atan2(e.x, -(e.z - EJE_Z)) / TAU * VUELTA), VUELTA)
				crudo[k] = maxf(crudo[k], _radio_de(e))


static func _fila_de(p: Vector3) -> float:
	if p.y <= SIEN:
		return (p.y - CUELLO) / PASO
	return RECTAS + atan2(p.y - SIEN, Vector2(p.x, p.z - EJE_Z).length()) / (PI * 0.5) * (FILAS - 1 - RECTAS)


static func _radio_de(p: Vector3) -> float:
	var plano := Vector2(p.x, p.z - EJE_Z).length()
	return plano if p.y <= SIEN else Vector2(plano, p.y - SIEN).length()


static func _pasar(de: PackedFloat32Array, junta: Callable, lejos: int) -> PackedFloat32Array:
	var va := de.duplicate()
	for f in FILAS:
		for c in VUELTA:
			var r := de[f * VUELTA + c]
			for df in range(-lejos, lejos + 1):
				for dc in range(-lejos, lejos + 1):
					r = junta.call(r, de[clampi(f + df, 0, FILAS - 1) * VUELTA + posmod(c + dc, VUELTA)])
			va[f * VUELTA + c] = r
	return va


static func _parejo(de: PackedFloat32Array) -> PackedFloat32Array:
	var va := de.duplicate()
	for f in FILAS:
		for c in VUELTA:
			var suma := 0.0
			for df in range(-1, 2):
				for dc in range(-1, 2):
					suma += de[clampi(f + df, 0, FILAS - 1) * VUELTA + posmod(c + dc, VUELTA)] * (2.0 - absi(df)) * (2.0 - absi(dc))
			va[f * VUELTA + c] = suma / 16.0
	return va


## El punto de la cáscara a esa fila y esa vuelta (0 es el frente, hacia +X la izquierda del que mira), separado `aire` de la cabeza.
static func punto(c: PackedFloat32Array, fila: float, vuelta: float, aire: float) -> Vector3:
	fila = clampf(fila, 0.0, FILAS - 1.0)
	var k := fposmod(vuelta / TAU * VUELTA, VUELTA)
	var f0 := mini(int(fila), FILAS - 2)
	var c0 := int(k) % VUELTA
	var c1 := (c0 + 1) % VUELTA
	var r := lerpf(lerpf(c[f0 * VUELTA + c0], c[f0 * VUELTA + c1], k - int(k)), lerpf(c[(f0 + 1) * VUELTA + c0], c[(f0 + 1) * VUELTA + c1], k - int(k)), fila - f0) + aire
	if fila <= RECTAS:
		return Vector3(sin(vuelta) * r, CUELLO + fila * PASO, EJE_Z - cos(vuelta) * r)
	var sube := (fila - RECTAS) / (FILAS - 1 - RECTAS) * PI * 0.5
	return Vector3(sin(vuelta) * cos(sube) * r, SIEN + sin(sube) * r, EJE_Z - cos(vuelta) * cos(sube) * r)


static func fila(y: float) -> float:
	return (y - CUELLO) / PASO


## Una cáscara de filas de puntos, con la normal hacia afuera. `cierra`: la última columna se une con la primera.
static func coser(filas: Array[PackedVector3Array], cierra := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ancho := filas[0].size()
	for f in filas.size():
		for c in ancho:
			var p := filas[f][c]
			st.set_color(Perfil.BASE)
			st.set_uv(Vector2(float(c) / ancho * 0.6, p.y))
			st.add_vertex(p)
	for f in filas.size() - 1:
		for c in (ancho if cierra else ancho - 1):
			var d := (c + 1) % ancho
			var a := f * ancho + c
			var b := f * ancho + d
			for t: Array in [[a, b, a + ancho], [b, b + ancho, a + ancho]]:
				var p: Vector3 = filas[t[0] / ancho][t[0] % ancho]
				var q: Vector3 = filas[t[1] / ancho][t[1] % ancho]
				var r: Vector3 = filas[t[2] / ancho][t[2] % ancho]
				if (q - p).cross(r - p).length_squared() > 1e-16:
					for k: int in t:
						st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


# --- El pasamontañas ------------------------------------------------------------

const TELA := 0.0035              ## lo que se separa de la piel
const COLLAR := 1.540             ## hasta dónde baja
const RANURA := Vector2(0.92, 0.0235)   ## media vuelta y medio alto de la abertura de los ojos

## La malla, ya con los huesos de la cabeza y el cuello: se dobla con ellos.
static func pasamontanas() -> ArrayMesh:
	if _hechas.has(&"pasamontanas"):
		return _hechas[&"pasamontanas"]
	var c := campo()
	var junta := ArrayMesh.new()
	for parte: int in [0, 1]:
		var filas: Array[PackedVector3Array] = []
		var cuantas := 17 if parte == 0 else 13
		for f in range(-1, cuantas + 2):
			var linea := PackedVector3Array()
			for k in 56:
				var vuelta := wrapf(TAU * k / 56.0, -PI, PI)
				# La abertura: un óvalo de sien a sien. Fuera de ella las dos partes se tocan
				var abre := RANURA.y * pow(maxf(0.0, 1.0 - pow(absf(vuelta) / RANURA.x, 3.2)), 0.5)
				var t := clampf(float(f) / cuantas, 0.0, 1.0)
				var vivo := clampf(abre / 0.008, 0.0, 1.0)       # el dobladillo, solo donde hay abertura
				if parte == 0:
					var fin := fila(OJOS.y - abre)
					var va := lerpf(fila(COLLAR), fin, t)
					var p := punto(c, maxf(va, fila(1.574)), vuelta, TELA + vivo * (-0.004 if f > cuantas else (0.0012 if f == cuantas else 0.0)))
					p.y = CUELLO + va * PASO                       # de la papada para abajo cae recto, dentro del cuello de la camisa
					linea.append(p)
				else:
					var de := fila(OJOS.y + abre)
					linea.append(punto(c, lerpf(de, FILAS - 1.0, t), vuelta, TELA + vivo * (-0.004 if f < 0 else (0.0012 if f == 0 else 0.0))))
			filas.append(linea)
		var malla := coser(filas, true)
		junta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _con_huesos(malla.surface_get_arrays(0)))
	_hechas[&"pasamontanas"] = junta
	return junta


## Cada punto toma los huesos del de la cabeza que tiene más cerca.
static func _con_huesos(de: Array) -> Array:
	var todo := Soldado.escena("soldado_ligero").instantiate()
	var suya: Array = (todo.find_child("cabeza", true, false) as MeshInstance3D).mesh.surface_get_arrays(0)
	todo.free()
	var v: PackedVector3Array = suya[Mesh.ARRAY_VERTEX]
	var bajos := PackedInt32Array()
	var arriba := 0
	for i in v.size():
		if v[i].y < 1.66:
			bajos.append(i)
		if v[i].y > v[arriba].y:
			arriba = i
	var por := (suya[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size()
	var huesos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	for p in de[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		var cual := arriba
		if p.y < 1.64:
			var menos := INF
			for i in bajos:
				var lejos := v[i].distance_squared_to(p)
				if lejos < menos:
					menos = lejos
					cual = i
		for k in por:
			huesos.append(suya[Mesh.ARRAY_BONES][cual * por + k])
			pesos.append(suya[Mesh.ARRAY_WEIGHTS][cual * por + k])
	de[Mesh.ARRAY_BONES] = huesos
	de[Mesh.ARRAY_WEIGHTS] = pesos
	return de


# --- Las máscaras de gas ----------------------------------------------------------

const GOMA := 0.0055
const MEDIA := 1.62               ## media vuelta que abarca la cara de goma: hasta delante de las orejas

## Las piezas de la máscara, en metros del cuerpo de pie. `aire`: lo que hay debajo, si lleva pasamontañas. `tapada`: con casco o sombrero,
## la correa de arriba no se ve. `suelta`: sin cabeza, para su foto.
static func mascara(m: Molde, cual: StringName, lugar: Transform3D, aire := 0.0, tapada := false, suelta := false) -> void:
	var c := campo()
	var goma := Colores.liso(Color("23262a") if cual != &"mascara_gas" else Color("3f4634"), 0.65)
	var negro := Colores.metal()
	var vidrio := Colores.liso(Color("4f6a74"), 0.10, 0.5)
	var separa := GOMA + aire
	var arriba := func(w: float) -> float: return lerpf(1.716, 1.765, pow(maxf(0.0, 1.0 - pow(absf(w) / MEDIA, 3.0)), 0.5))
	var abajo := func(w: float) -> float: return lerpf(1.716, 1.592, pow(maxf(0.0, 1.0 - pow(absf(w) / MEDIA, 2.6)), 0.5))
	var filas: Array[PackedVector3Array] = []
	for f in range(-1, 24):
		var linea := PackedVector3Array()
		for k in 41:
			var w := lerpf(-MEDIA, MEDIA, k / 40.0)
			var t := clampf(f / 22.0, 0.0, 1.0)
			# El canto de goma: un labio más grueso que se pega a la piel
			var borde := minf(t, 1.0 - t)
			var f_aqui := lerpf(fila(abajo.call(w)), fila(arriba.call(w)), t)
			# Bajo el borde del casco la goma se aplana: ahí solo caben unos milímetros
			var aqui := lerpf(GOMA + aire, minf(GOMA + aire, 0.0044), smoothstep(fila(1.736), fila(1.750), f_aqui) if tapada else 0.0)
			linea.append(punto(c, f_aqui, w, aire - 0.002 if f < 0 or f > 22 else aqui + (0.0015 if borde < 0.03 else 0.0)))
		filas.append(linea)
	m.poner(coser(filas), goma, lugar)
	# Los ojos
	if cual == &"mascara_visor":
		_visor(m, c, separa, vidrio, goma, lugar)
	else:
		for lado: float in [-1.0, 1.0]:
			var ojo := _asiento(c, lado * 0.345, OJOS.y, separa)
			m.poner(Molde.tubo([[-0.008, 0.0290, 0.0265], [0.004, 0.0290, 0.0265], [0.0065, 0.0265, 0.0240]], 2.0, 22), negro, lugar * ojo)
			m.poner(Molde.tubo([[0.0062, 0.0245, 0.0220], [0.0072, 0.0235, 0.0210]], 2.0, 22), vidrio, lugar * ojo)
	# El filtro: uno al frente de la boca, o uno en cada mejilla
	var sitios: Array = [[0.0, 1.628, 0.42]] if cual == &"mascara_gas" else [[-0.80, 1.640, 0.30], [0.80, 1.640, 0.30]]
	for s: Array in sitios:
		var va := _asiento(c, s[0], s[1], separa)
		va.basis = va.basis * Basis(Vector3.RIGHT, s[2])
		m.poner(Molde.tubo([[-0.012, 0.0225, 0.0225], [0.009, 0.0215, 0.0215]], 2.0, 20), negro, lugar * va)
		m.poner(Molde.tubo([[0.008, 0.0330, 0.0330], [0.010, 0.0360, 0.0360], [0.036, 0.0360, 0.0360], [0.039, 0.0325, 0.0325]], 2.0, 24), Colores.liso(Color("5c6446"), 0.6), lugar * va)
		m.poner(Molde.tubo([[0.0388, 0.0240, 0.0240], [0.0398, 0.0230, 0.0230]], 2.0, 20), negro, lugar * va)
	if cual != &"mascara_gas":
		# La válvula por donde sale el aire
		var va := _asiento(c, 0.0, 1.630, separa)
		m.poner(Molde.tubo([[-0.008, 0.0200, 0.0180], [0.006, 0.0190, 0.0170], [0.011, 0.0150, 0.0135]], 2.0, 18), negro, lugar * va)
	# Las correas: de la sien y de la mandíbula al parche de la nuca, y una por encima de la cabeza
	if suelta:
		return
	var pelo := campo(aire <= 0.0)          # sobre el pelo, o sobre la tela
	for s: Array in [[1.722, 1.752], [1.676, 1.690]]:
		var puntos: Array = []
		for k in 25:
			var w := lerpf(MEDIA - 0.28, TAU - MEDIA + 0.28, k / 24.0)
			puntos.append([punto(pelo, fila(lerpf(s[0], s[1], sin(k / 24.0 * PI))), w, 0.0012 + aire), w])
		_correa(m, puntos, goma, lugar)
	if tapada:
		return
	var encima: Array = []
	for k in 21:
		var t := k / 20.0
		var f := lerpf(fila(1.757), fila(1.742), t) + (FILAS - 1.0 - fila(1.750)) * sin(t * PI)
		encima.append([punto(pelo, f, 0.0 if t < 0.5 else PI, 0.0004 + aire), 0.0])
	_correa(m, encima, goma, lugar, true)


## Dónde se atornilla algo en la goma: Y hacia afuera, Z hacia abajo.
static func _asiento(c: PackedFloat32Array, vuelta: float, y: float, aire: float) -> Transform3D:
	var p := punto(c, fila(y), vuelta, aire)
	var hacia_x := punto(c, fila(y), vuelta + 0.16, aire) - punto(c, fila(y), vuelta - 0.16, aire)
	var hacia_y := punto(c, fila(y + 0.014), vuelta, aire) - punto(c, fila(y - 0.014), vuelta, aire)
	var fuera := hacia_y.cross(hacia_x).normalized()
	if fuera.dot(Vector3(p.x, 0, p.z - EJE_Z)) < 0.0:
		fuera = -fuera
	var x := hacia_x.normalized()
	var z := x.cross(fuera).normalized()
	return Transform3D(Basis(z.cross(fuera) * -1.0, fuera, z), p)


## Un solo cristal ancho, que da la vuelta con la cara.
static func _visor(m: Molde, c: PackedFloat32Array, separa: float, vidrio: Material, goma: Material, lugar: Transform3D) -> void:
	for capa: Array in [[goma, 0.84, 0.0290, 0.0035], [vidrio, 0.78, 0.0245, 0.0058]]:
		var filas: Array[PackedVector3Array] = []
		for f in range(-1, 12):
			var linea := PackedVector3Array()
			for k in 31:
				var w := lerpf(-capa[1], capa[1], k / 30.0)
				var alto: float = (capa[2] as float) * pow(maxf(0.0, 1.0 - pow(absf(w) / (capa[1] as float), 3.6)), 0.5)
				var t := clampf(f / 10.0, 0.0, 1.0)
				# Recto de arriba abajo: toma lo que más sobresale entre la ceja y el pómulo
				var r := 0.0
				for y: float in [-0.018, 0.0, 0.018]:
					var q := punto(c, fila(OJOS.y + y), w, separa)
					r = maxf(r, Vector2(q.x, q.z - EJE_Z).length())
				r += (capa[3] as float) + 0.0025 * (1.0 - pow(2.0 * t - 1.0, 2.0)) if f >= 0 and f <= 10 else -0.006
				linea.append(Vector3(sin(w) * r, OJOS.y + 0.001 + lerpf(-alto, alto, t), EJE_Z - cos(w) * r))
			filas.append(linea)
		m.poner(coser(filas), capa[0], lugar)


static func _correa(m: Molde, puntos: Array, goma: Material, lugar: Transform3D, al_centro := false) -> void:
	var filas: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	for i in puntos.size():
		var p: Vector3 = puntos[i][0]
		var va: Vector3 = (puntos[mini(i + 1, puntos.size() - 1)][0] - puntos[maxi(i - 1, 0)][0] as Vector3).normalized()
		var fuera := (p - Vector3(0, 1.72, EJE_Z)).normalized()
		fuera = (fuera - va * fuera.dot(va)).normalized()
		var lado := va.cross(fuera).normalized() * 0.0085
		for k in 4:
			filas[k].append(p + lado * [-1.0, -0.8, 0.8, 1.0][k] + fuera * (0.0 if k in [0, 3] else 0.0022))
	m.poner(coser(filas), goma, lugar)


## El auricular sin el brazo del micrófono y el casco sin la correa de la barbilla: las dos piezas atravesarían la máscara, que va por encima.
static func sin_lo_de_la_cara(malla: ArrayMesh, desde := 1.60, hasta := 9.0) -> ArrayMesh:
	if _hechas.has(malla):
		return _hechas[malla]
	var va := ArrayMesh.new()
	for s in malla.get_surface_count():
		var de := malla.surface_get_arrays(s)
		var v: PackedVector3Array = de[Mesh.ARRAY_VERTEX]
		var orden: PackedInt32Array = de[Mesh.ARRAY_INDEX]
		var queda := PackedInt32Array()
		for i in range(0, orden.size(), 3):
			var brazo := false
			for k in 3:
				var p := v[orden[i + k]]
				brazo = brazo or (p.z < -0.066 and p.y > desde and p.y < hasta)
			if not brazo:
				queda.append_array(orden.slice(i, i + 3))
		de[Mesh.ARRAY_INDEX] = queda
		va.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, de)
		va.surface_set_material(s, malla.surface_get_material(s))
	_hechas[malla] = va
	return va
