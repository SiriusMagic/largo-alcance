extends SceneTree
## Hace el territorio abierto y lo guarda en mundo/abierto/: el relieve, los caminos, el suelo y lo que lleva cada sector.
##   godot --headless --path . -s herramientas/hornear_abierto.gd
##   … -- nidos      solo busca buenos sitios para muros en ruinas y los dice
## Todo sale de una semilla: con los mismos números, siempre el mismo mapa.

const T := preload("res://juego/terreno_datos.gd")
var lomas := FastNoiseLite.new()
var suave := FastNoiseLite.new()
var sierra := FastNoiseLite.new()
var bosque := FastNoiseLite.new()
var datos := AbiertoDatos.new()
var relieve := TerrenoDatos.new()
var lejos_del_camino := PackedFloat32Array()      ## en la imagen de los caminos
const PIXELES := 1024
var rumbo := Vector3.FORWARD
var largo := 1.7


func _init() -> void:
	for d: Array in [[suave, 1, 1.0 / 520.0, 2], [lomas, 2, 1.0 / 400.0, 3], [sierra, 3, 1.0 / 760.0, 4], [bosque, 7, 1.0 / 150.0, 2]]:
		var r: FastNoiseLite = d[0]
		r.seed = Abierto.SEMILLA + (d[1] as int)
		r.frequency = d[2]
		r.fractal_octaves = d[3]
	sierra.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var antes := Time.get_ticks_msec()
	_relieve()
	_caminos()
	print("relieve y caminos: %d ms" % (Time.get_ticks_msec() - antes))
	if "nidos" in OS.get_cmdline_user_args():
		_nidos()
		quit()
		return
	DirAccess.make_dir_recursive_absolute("res://mundo/abierto")
	var luz := -Basis.from_euler(Vector3(deg_to_rad(-48.0), deg_to_rad(62.0), 0)).z      # el giro del Sol en principal.tscn
	rumbo = Vector3(luz.x, 0, luz.z).normalized()
	largo = Vector2(luz.x, luz.z).length() / -luz.y
	_suelos()
	var cuenta := {}
	for j in Abierto.LADO:
		for i in Abierto.LADO:
			var s := _sector(i, j, cuenta)
			ResourceSaver.save(s, Abierto.ARCHIVO % [i, j], ResourceSaver.FLAG_COMPRESS)
	datos.terreno = relieve
	ResourceSaver.save(datos, Abierto.MAPA, ResourceSaver.FLAG_COMPRESS)
	print("listo en %d ms: " % (Time.get_ticks_msec() - antes), cuenta, " guaridas ", datos.guaridas.size())
	quit()


# --- Relieve ------------------------------------------------------------------------------------------

func forma(x: float, z: float) -> float:
	var lecho := absf(x - Abierto.cauce(z))
	var h := 34.0 + 17.0 * suave.get_noise_2d(x, z)
	h += maxf(0.0, lomas.get_noise_2d(x, z) + 0.04) * 78.0 * smoothstep(90.0, 340.0, lecho)
	h = lerpf(16.0 + 3.0 * suave.get_noise_2d(x, z), h, smoothstep(40.0, 330.0, lecho))
	for s: Array in Abierto.SITIOS:
		if s[5] > 0.0:
			h += (s[5] as float) * smoothstep(300.0, (s[3] as float) * 1.2, Vector2(x, z).distance_to(s[2]))
	# Las montañas de alrededor
	var r := pow(pow(absf(x), 5.0) + pow(absf(z), 5.0), 0.2)
	var filo := 0.5 + 0.5 * sierra.get_noise_2d(x, z)
	h += smoothstep(1090.0, 1720.0, r) * (130.0 + 330.0 * filo)
	h -= 6.0 * exp(-pow(lecho / 26.0, 2.0))
	return h


func _relieve() -> void:
	relieve.alturas.resize((T.LADO + 1) * (T.LARGO + 1))
	var llanos: Array = [[Abierto.REFUGIO, 15.0]]
	for s: Array in Abierto.SITIOS:
		llanos.append([s[2], s[3]])
	for c in Abierto.CLAROS:
		llanos.append([c, 26.0])
	for l: Array in llanos:
		var suma := 0.0
		for k in 8:
			var q: Vector2 = l[0] + Vector2.from_angle(TAU * k / 8.0) * (l[1] as float) * 0.6
			suma += forma(q.x, q.y)
		l.append((suma + forma(l[0].x, l[0].y)) / 9.0)
	for iz in T.LARGO + 1:
		for ix in T.LADO + 1:
			var x := ix * T.CELDA - T.MITAD
			var z := minf(iz * T.CELDA - T.MITAD, T.MITAD)
			var h := forma(x, z)
			for l: Array in llanos:
				# Llano, pero no como una mesa: queda algo de la forma de antes
				var d := Vector2(x, z).distance_to(l[0])
				var r: float = l[1]
				if d < r * 2.0 + 40.0:
					h = lerpf(lerpf(l[2], h, 0.12), h, smoothstep(r * 0.95, r * 1.9 + 24.0, d))
			relieve.alturas[iz * (T.LADO + 1) + ix] = h


func _ix(x: float) -> int:
	return roundi((x + T.MITAD) / T.CELDA)


# --- Caminos ------------------------------------------------------------------------------------------

func _caminos() -> void:
	var red := AStarGrid2D.new()
	var n := int(Abierto.MEDIO / T.CELDA)
	red.region = Rect2i(-n, -n, n * 2, n * 2)
	red.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ALWAYS
	red.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	red.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	red.update()
	var casas: Array[Vector2] = []
	for c: Array in Abierto.CASAS + Abierto.MACIZAS:
		casas.append(Abierto.donde(c[0]) + (c[1] as Vector2))
	for i in range(-n, n):
		for j in range(-n, n):
			var x := i * T.CELDA
			var z := j * T.CELDA
			var cuesta := Vector2(relieve.altura(x + 16, z) - relieve.altura(x - 16, z), relieve.altura(x, z + 16) - relieve.altura(x, z - 16)).length() / 32.0
			var peso := 1.0 + 90.0 * cuesta * cuesta + 4.0 * smoothstep(1080.0, 1200.0, maxf(absf(x), absf(z)))
			var lecho := absf(x - Abierto.cauce(z))
			peso += 2.5 * smoothstep(40.0, 12.0, lecho)
			for c in casas:
				if c.distance_to(Vector2(x, z)) < 13.0:
					peso += 60.0
			red.set_point_weight_scale(Vector2i(i, j), peso)
	for par: Array in Abierto.UNEN:
		var a := Abierto.donde(par[0])
		var b := Abierto.donde(par[1])
		var ids := red.get_id_path(Vector2i(roundi(a.x / 16.0), roundi(a.y / 16.0)), Vector2i(roundi(b.x / 16.0), roundi(b.y / 16.0)))
		var linea := PackedVector2Array()
		for id in ids:
			linea.append(Vector2(id) * T.CELDA)
			red.set_point_weight_scale(id, 0.45)          # el siguiente prefiere el camino hecho
		for vez in 3:
			var otra := linea.duplicate()
			for k in range(1, linea.size() - 1):
				otra[k] = linea[k - 1] * 0.25 + linea[k] * 0.5 + linea[k + 1] * 0.25
			linea = otra
		datos.caminos.append(linea)
	# El suelo se acomoda al camino: nivelado a lo ancho y sin saltos a lo largo
	var cerca := {}
	for linea in datos.caminos:
		var alto := PackedFloat32Array()
		for p in linea:
			alto.append(relieve.altura(p.x, p.y))
		for vez in 24:
			var otro := alto.duplicate()
			for k in range(1, alto.size() - 1):
				otro[k] = alto[k - 1] * 0.25 + alto[k] * 0.5 + alto[k + 1] * 0.25
			alto = otro
		for k in linea.size() - 1:
			for f in 4:
				var p := linea[k].lerp(linea[k + 1], f / 4.0)
				var y := lerpf(alto[k], alto[k + 1], f / 4.0)
				for gx in range(_ix(p.x) - 2, _ix(p.x) + 3):
					for gz in range(_ix(p.y) - 2, _ix(p.y) + 3):
						var d := p.distance_to(Vector2(gx * T.CELDA - T.MITAD, gz * T.CELDA - T.MITAD))
						var clave := Vector2i(gx, gz)
						if not cerca.has(clave) or d < cerca[clave][0]:
							cerca[clave] = [d, y]
	for clave: Vector2i in cerca:
		var i := clave.y * (T.LADO + 1) + clave.x
		relieve.alturas[i] = lerpf(cerca[clave][1], relieve.alturas[i], smoothstep(11.0, 30.0, cerca[clave][0]))
	# A cuántos metros queda el camino, en una imagen
	lejos_del_camino.resize(PIXELES * PIXELES)
	lejos_del_camino.fill(16.0)
	var por := PIXELES / (Abierto.MEDIO * 2.0)
	for linea in datos.caminos:
		for k in linea.size() - 1:
			var pasos := ceili(linea[k].distance_to(linea[k + 1]))
			for f in pasos:
				var p := linea[k].lerp(linea[k + 1], float(f) / pasos)
				var c := Vector2i(int((p.x + Abierto.MEDIO) * por), int((p.y + Abierto.MEDIO) * por))
				for u in range(maxi(0, c.x - 7), mini(PIXELES, c.x + 8)):
					for v in range(maxi(0, c.y - 7), mini(PIXELES, c.y + 8)):
						var d := p.distance_to(Vector2((u + 0.5) / por - Abierto.MEDIO, (v + 0.5) / por - Abierto.MEDIO))
						if d < lejos_del_camino[v * PIXELES + u]:
							lejos_del_camino[v * PIXELES + u] = d
	var bytes := PackedByteArray()
	bytes.resize(PIXELES * PIXELES)
	for i in bytes.size():
		bytes[i] = roundi(clampf(lejos_del_camino[i] / 16.0, 0.0, 1.0) * 255.0)
	datos.huella = Image.create_from_data(PIXELES, PIXELES, false, Image.FORMAT_L8, bytes)


func al_camino(x: float, z: float) -> float:
	var por := PIXELES / (Abierto.MEDIO * 2.0)
	var u := int((x + Abierto.MEDIO) * por)
	var v := int((z + Abierto.MEDIO) * por)
	return lejos_del_camino[v * PIXELES + u] if u >= 0 and v >= 0 and u < PIXELES and v < PIXELES else 16.0


# --- El suelo -----------------------------------------------------------------------------------------

## Dentro del territorio, cada celda; en las montañas, una de cada dos o de cada cuatro, con una falda que tapa la junta.
func _suelos() -> void:
	for tz in 16:
		for tx in 16:
			var centro := Vector3((tx + 0.5) * 256.0 - T.MITAD, 0, (tz + 0.5) * 256.0 - T.MITAD)
			var fuera := maxf(absf(centro.x), absf(centro.z))
			if fuera > 1536.0:
				# Las cumbres del fondo, de cuatro en cuatro: menos llamadas de dibujo
				if tx % 2 == 0 and tz % 2 == 0:
					centro += Vector3(128, 0, 128)
					datos.suelos.append(_trozo(tx, tz, centro, 4, 2))
					datos.lugares.append(centro)
				continue
			datos.suelos.append(_trozo(tx, tz, centro, 1 if fuera < 1280.0 else 2))
			datos.lugares.append(centro)


func _trozo(tx: int, tz: int, centro: Vector3, salto: int, mide := 1) -> ArrayMesh:
	var celdas := T.CELDAS_TROZO
	var n := celdas * mide / salto
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in n + 1:
		for ix in n + 1:
			var gx := tx * celdas + ix * salto
			var gz := tz * celdas + iz * salto
			st.set_normal(Vector3(relieve.en(gx - 1, gz) - relieve.en(gx + 1, gz), T.CELDA * 2.0, relieve.en(gx, gz - 1) - relieve.en(gx, gz + 1)).normalized())
			st.add_vertex(relieve.punto(gx, gz) - centro - (Vector3(0, 2.0 * salto, 0) if salto > 1 and (ix % n == 0 or iz % n == 0) else Vector3.ZERO))
	for iz in n:
		for ix in n:
			var a := iz * (n + 1) + ix
			for i: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(i)
	return st.commit()


# --- Lo que lleva cada sector -------------------------------------------------------------------------

func libre(x: float, z: float, tam: float) -> bool:
	var p := Vector2(x, z)
	if al_camino(x, z) < 4.2 + tam or absf(x - Abierto.cauce(z)) < 6.0 + tam:
		return false
	for s: Array in Abierto.SITIOS:
		if s[0] != &"huertos" and p.distance_to(s[2]) < (s[3] as float) * 0.92 + tam:
			return false
	for c in Abierto.CLAROS:
		if p.distance_to(c) < 27.0 + tam:
			return false
	for c: Array in Abierto.CASAS + Abierto.MACIZAS:
		if p.distance_to(Abierto.donde(c[0]) + (c[1] as Vector2)) < 9.0 + tam:
			return false
	for w in Abierto.POZOS:
		if p.distance_to(w) < 4.0 + tam:
			return false
	for w in Abierto.CHARCAS:
		if absf(z - w) < 17.0 and absf(x - Abierto.cauce(w)) < 26.0:
			return false
	for t: Array in Abierto.TIRADAS:
		if p.distance_to(t[0]) < 6.0 + tam:
			return false
	return not Abierto.tapa_una_ruina(p, tam)


## Si la copa de un árbol se cruza entre un muro de tiro largo y su puesto. La vista se abre hasta medio puesto de ancho.
func _corta_un_tiro_largo(x: float, z: float, cima: float) -> bool:
	for r: Array in Abierto.RUINAS:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var largo_ := a.distance_to(b)
		if largo_ < Abierto.LARGO:
			continue
		var va := (b - a) / largo_
		var d := Vector2(x, z) - a
		var f := d.dot(va) / largo_
		if f <= 0.0 or f >= 1.0 or absf(d.dot(va.orthogonal())) > lerpf(4.0, 26.0, f):
			continue
		if cima > lerpf(relieve.altura(a.x, a.y) + 1.4, relieve.altura(b.x, b.y) + 0.2, f):
			return true
	return false


func _sector(i: int, j: int, cuenta: Dictionary) -> SectorDatos:
	var s := SectorDatos.new()
	var esquina := Vector2(i, j) * Abierto.SECTOR - Vector2.ONE * Abierto.MEDIO
	var azar := RandomNumberGenerator.new()
	azar.seed = Abierto.SEMILLA + j * 100 + i
	var copias := {}
	var sombras: Array[Transform3D] = []
	var arboles: Array = []
	var matas: Array = []
	var tapan := {}
	var anota := func(cual: StringName, t: Transform3D) -> void:
		var cuarto := (1 if t.origin.x - esquina.x > 128.0 else 0) + (2 if t.origin.z - esquina.y > 128.0 else 0)
		var clave := StringName("%s_%d" % [cual, cuarto if cual != &"roca" else 0])
		if not copias.has(clave):
			copias[clave] = [] as Array[Transform3D]
		(copias[clave] as Array[Transform3D]).append(t)
		cuenta[cual] = cuenta.get(cual, 0) + 1
	var arbol := func(cual: StringName, foto: int, x: float, z: float, alto: float) -> void:
		var y := relieve.altura(x, z)
		var t := Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(alto * azar.randf_range(0.85, 1.15), alto, alto * azar.randf_range(0.85, 1.15))), Vector3(x, y - 0.12, z))
		if _corta_un_tiro_largo(x, z, y + alto * 1.15):
			return
		anota.call(cual, t)
		arboles.append([foto, t])
		sombras.append(_sombra(x, z, alto * (0.24 if cual == &"cedro" else 0.38), alto * 0.30))
		s.troncos.append_array(PackedFloat32Array([x, y, z, maxf(0.16, 0.028 * alto), alto * 0.8]))
	# Cedros en las laderas y arboledas junto al cauce, sobre una rejilla corrida al azar
	for u in 16:
		for v in 16:
			var x := esquina.x + (u + azar.randf()) * 16.0
			var z := esquina.y + (v + azar.randf()) * 16.0
			var y := relieve.altura(x, z)
			var lecho := absf(x - Abierto.cauce(z))
			var suerte := azar.randf()
			var tupido := bosque.get_noise_2d(x, z)
			if y > 210.0 or not libre(x, z, 2.6) or Vector2(x, z).distance_to(Abierto.donde(&"huertos")) < 68.0:
				continue
			if lecho < 120.0:
				if tupido > -0.15 and suerte < 0.24:
					arbol.call(&"frondoso", Tarjetas.FRONDOSO, x, z, azar.randf_range(4.2, 8.5))
			elif tupido > 0.12 and suerte < 0.30 + 0.5 * tupido and y > 30.0:
				arbol.call(&"cedro", Tarjetas.CEDRO, x, z, azar.randf_range(6.5, 14.0))
			elif suerte < 0.045:
				arbol.call(&"arbol", Tarjetas.ARBOL, x, z, azar.randf_range(3.4, 6.5))
	# Los huertos: filas de frutales
	var huerto: Vector2 = Abierto.donde(&"huertos")
	for u in range(-6, 7):
		for v in range(-6, 7):
			var p := huerto + Vector2(u * 9.0, v * 8.0).rotated(0.3)
			if Rect2(esquina, Vector2.ONE * 256.0).has_point(p) and p.distance_to(huerto) < 58.0 and p.distance_to(huerto) > 13.0 and libre(p.x, p.y, 0.5):
				arbol.call(&"frondoso", Tarjetas.FRONDOSO, p.x, p.y, azar.randf_range(3.2, 4.4))
	# Matorral y pasto alto, en grupos: por ahí se avanza a cubierto
	for grupo in 21:
		var c := esquina + Vector2(azar.randf(), azar.randf()) * 256.0
		if relieve.altura(c.x, c.y) > 120.0 or (absf(c.x - Abierto.cauce(c.y)) > 260.0 and azar.randf() < 0.30):
			continue
		for k in azar.randi_range(8, 15):
			var p := c + Vector2(azar.randfn(0.0, 5.0), azar.randfn(0.0, 5.0))
			var t := azar.randf_range(0.55, 1.15)
			var giro := Basis(Vector3.UP, azar.randf() * TAU)
			if not libre(p.x, p.y, -1.0) or not Rect2(esquina, Vector2.ONE * 256.0).has_point(p):
				continue
			var y := relieve.altura(p.x, p.y)
			if k < 3:
				var lugar := Transform3D(giro.scaled(Vector3(t * 1.5, t * 1.35, t * 1.5)), Vector3(p.x, y - 0.05, p.y))
				anota.call(&"arbusto", lugar)
				matas.append([Tarjetas.ARBUSTO, lugar])
				sombras.append(_sombra(p.x, p.y, t * 1.45, t * 0.9))
			else:
				anota.call(&"hierba", Transform3D(giro.scaled(Vector3(t * 1.1, t, t * 1.1)), Vector3(p.x, y - 0.03, p.y)))
			tapan[Vector2i(floori(p.x / 2.0), floori(p.y / 2.0))] = true
	# Piedras: muchas chicas y pocas grandes, más donde la ladera se quiebra
	for k in 34:
		var x := esquina.x + azar.randf() * 256.0
		var z := esquina.y + azar.randf() * 256.0
		var tam := 0.25 + 2.7 * pow(azar.randf(), 3.0)
		var giro := Basis.from_euler(Vector3(azar.randf() * 0.4, azar.randf() * TAU, azar.randf() * 0.4))
		giro = giro.scaled(Vector3(tam * azar.randf_range(0.8, 1.5), tam * azar.randf_range(0.6, 1.0), tam))
		if not libre(x, z, tam):
			continue
		var t := Transform3D(giro, Vector3(x, relieve.altura(x, z) + tam * 0.15, z))
		anota.call(&"roca", t)
		s.piedras.append_array(PackedFloat32Array([x, t.origin.y, z, tam]))
		sombras.append(_sombra(x, z, tam * 1.15, tam * 0.9))
		if tam > 1.5:
			datos.guaridas.append(Vector3(x, z, tam))
	for clave: StringName in copias:
		s.copias[clave] = _arreglo(copias[clave])
	s.copias[&"sombra_0"] = _arreglo(sombras)
	s.matas = _retratos(matas)[0]
	datos.fotos[Vector2i(i, j)] = _retratos(arboles)
	for c: Vector2i in tapan:
		s.tapan.append_array(PackedInt32Array([c.x, c.y]))
	return s


## El arreglo que pide MultiMesh.buffer: las tres filas de cada matriz.
func _arreglo(lista: Array) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	for t: Transform3D in lista:
		b.append_array(PackedFloat32Array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z]))
	return b


## Lo mismo para las fotos, con sus cuatro datos, y la caja que las encierra.
func _retratos(lista: Array) -> Array:
	var b := PackedFloat32Array()
	var caja := AABB()
	for r: Array in lista:
		var t: Transform3D = r[1]
		var ancho := t.basis.x.length() * (Tarjetas.CUALES[r[0]][1] as float)
		var alto := t.basis.y.length()
		var d := Tarjetas.datos(r[0], t.origin)
		b.append_array(PackedFloat32Array([ancho, 0, 0, t.origin.x, 0, alto, 0, t.origin.y, 0, 0, 1, t.origin.z, d.r, d.g, d.b, d.a]))
		if b.size() == 16:
			caja = AABB(t.origin, Vector3.ZERO)
		caja = caja.expand(t.origin - Vector3(ancho, 0.5, ancho)).expand(t.origin + Vector3(ancho, alto * 1.2, ancho))
	return [b, caja]


## La misma cuenta que Mundo.plano_sombra, sobre el terreno.
func _sombra(x: float, z: float, radio: float, alto: float) -> Transform3D:
	var estira := alto * largo
	var centro := Vector3(x, 0, z) + rumbo * (estira * 0.45)
	centro.y = relieve.altura(centro.x, centro.z) + 0.03
	var atras := centro - rumbo
	atras.y = relieve.altura(atras.x, atras.z) + 0.03
	var eje_z := (centro - atras).normalized()
	var borde := centro + rumbo.cross(Vector3.UP)
	borde.y = relieve.altura(borde.x, borde.z) + 0.03
	var eje_x := (borde - centro).normalized()
	return Transform3D(Basis(eje_x * radio * 2.3, eje_z.cross(eje_x).normalized(), eje_z * (radio * 2.2 + estira)), centro)


# --- Nidos --------------------------------------------------------------------------------------------

## Para cada puesto, los dos mejores sitios entre 330 y 700 m: más altos, llanos y con el puesto a la vista.
func _nidos() -> void:
	for s: Array in Abierto.SITIOS:
		var c: Vector2 = s[2]
		var lista: Array = []
		for k in 48:
			for d in range(330, 701, 30):
				var p := c + Vector2.from_angle(TAU * k / 48.0) * d
				if maxf(absf(p.x), absf(p.y)) > 1090.0 or al_camino(p.x, p.y) < 14.0:
					continue
				var y := relieve.altura(p.x, p.y)
				var lomo := 0.0
				for q in 8:
					var b := p + Vector2.from_angle(TAU * q / 8.0) * 5.0
					lomo = maxf(lomo, absf(relieve.altura(b.x, b.y) - y))
				if lomo > 1.6 or Abierto.SITIOS.any(func(o: Array) -> bool: return p.distance_to(o[2]) < (o[3] as float) + 60.0):
					continue
				# Cuántos puntos del puesto se ven
				var ve := 0
				for q in 9:
					var a := c + (Vector2.ZERO if q == 8 else Vector2.from_angle(TAU * q / 8.0) * (s[3] as float) * 0.6)
					if _se_ve(Vector3(p.x, y + 1.9, p.y), Vector3(a.x, relieve.altura(a.x, a.y) + 1.2, a.y)):
						ve += 1
				if ve >= (3 if s[5] > 0.0 else 7):
					lista.append([y - relieve.altura(c.x, c.y) + ve * 4.0 - lomo * 6.0, p, d, roundi(y - relieve.altura(c.x, c.y)), ve])
		lista.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		var puestos: Array = []
		for l: Array in lista:
			if puestos.all(func(o: Array) -> bool: return (o[1] as Vector2).distance_to(l[1]) > 260.0):
				puestos.append(l)
			if puestos.size() == 3:
				break
		print(s[0], " ", puestos.map(func(l: Array) -> String: return "(%d, %d) a %d m, %+d m, ve %d" % [l[1].x, l[1].y, l[2], l[3], l[4]]))


func _se_ve(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / 8.0)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		if relieve.altura(p.x, p.z) > p.y:
			return false
	return true
