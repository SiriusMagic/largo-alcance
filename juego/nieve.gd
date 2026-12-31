class_name Nieve
extends RefCounted
## El mapa nevado: un paso entre montañas, un lago helado, pinares cargados de nieve y un puesto de milicianos al norte.
## Se dispara de lejos, por encima del lago. El frío es otro enemigo: acostado sin manta se pierde calor.

const SEMILLA := 612
const CLARO := Vector2(0, 1088)             ## donde te recogen: un rellano con vista al lago
const CAMPO := Vector2(-40, 420)            ## el puesto de los milicianos
const ASERRADERO := Vector2(285, 660)       ## cabañas y troncos al este del lago
const REFUGIO := Vector2(-150, 1010)        ## una cabaña vacía cerca de la extracción
const BAJADA := Vector2(40, 2418)           ## donde te deja el helicóptero: a 2 km del puesto
const LAGO := Vector2(-10, 690)
const LAGO_MEDIDA := Vector2(150, 92)       ## medio largo y medio ancho
const HIELO := 6.0                          ## a qué altura está el lago
## [centro, radio, altura]
const LLANOS: Array = [[CLARO, 44.0, 34.0], [CAMPO, 62.0, 15.0], [ASERRADERO, 40.0, 22.0], [REFUGIO, 14.0, 40.0], [BAJADA, 40.0, 38.0], [Vector2(95, 1700), 16.0, 36.0]]
const AGUJEROS: Array[Vector2] = [Vector2(-70, 742), Vector2(64, 640)]   ## hielo roto por donde se saca agua
const MEDIO := 1280.0                       ## se dibuja hasta aquí a cada lado, y de NORTE a SUR
const NORTE := -1024.0
const SUR := 3328.0

static var _datos: TerrenoDatos
var mundo: Mundo


## La senda de nieve pisada: baja del sur, rodea el lago por el oeste y llega al puesto.
static func senda(z: float) -> float:
	return 60.0 * sin(z / 250.0 + 0.4) + 26.0 * sin(z / 97.0) - 185.0 * exp(-pow((z - LAGO.y) / 190.0, 2.0))


## Qué tan adentro del lago está: menos de 1 es hielo.
static func en_el_lago(x: float, z: float) -> float:
	var p := (Vector2(x, z) - LAGO) / LAGO_MEDIDA
	return p.length() + 0.07 * sin(atan2(p.y, p.x) * 5.0 + 1.0)


## Altura del terreno, calculada una sola vez.
static func datos() -> TerrenoDatos:
	if _datos != null:
		return _datos
	_datos = TerrenoDatos.new()
	_datos.alturas.resize((TerrenoDatos.LADO + 1) * (TerrenoDatos.LARGO + 1))
	var lomas := FastNoiseLite.new()
	lomas.seed = SEMILLA
	lomas.frequency = 1.0 / 270.0
	lomas.fractal_octaves = 3
	var filo := FastNoiseLite.new()
	filo.seed = SEMILLA + 1
	filo.frequency = 1.0 / 620.0
	filo.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	filo.fractal_octaves = 4
	for iz in TerrenoDatos.LARGO + 1:
		var z := iz * TerrenoDatos.CELDA - TerrenoDatos.MITAD
		if z < NORTE - 40.0 or z > SUR + 40.0:
			continue
		for ix in TerrenoDatos.LADO + 1:
			var x := ix * TerrenoDatos.CELDA - TerrenoDatos.MITAD
			if absf(x) > MEDIO + 40.0:
				continue
			var d := absf(x - 46.0 * sin(z / 330.0))
			var cresta := 0.5 + 0.5 * filo.get_noise_2d(x, z)
			var h := 24.0 + 17.0 * lomas.get_noise_2d(x, z) + 30.0 * smoothstep(150.0, 430.0, d) * (0.6 + 0.8 * lomas.get_noise_2d(x + 900.0, z))
			h += smoothstep(330.0, 1050.0, d) * (70.0 + 330.0 * cresta * cresta)
			var fin := maxf(smoothstep(NORTE + 900.0, NORTE + 150.0, z), smoothstep(SUR - 640.0, SUR - 80.0, z))
			h += fin * (60.0 + 260.0 * cresta * cresta)
			for c: Array in LLANOS:
				var lejos := Vector2(x, z).distance_to(c[0])
				h = lerpf(c[2], h, smoothstep((c[1] as float) * 0.8, (c[1] as float) * 2.1 + 14.0, lejos))
			# El lago, liso, con una orilla que sube suave
			h = lerpf(HIELO, h, smoothstep(1.02, 1.75, en_el_lago(x, z)))
			_datos.alturas[iz * (TerrenoDatos.LADO + 1) + ix] = h
	return _datos


func construir(m: Mundo) -> void:
	mundo = m
	m.datos = datos()
	m.aire_espeso = 1.5
	m.menudo_hasta = [300.0, 0.0]
	m.limite = 640.0
	_terreno()
	_agujeros()
	_cabanas()
	mundo.levantar_ruinas()
	_pinos()
	_rocas()
	m._poner_retratos(512.0, 256.0)
	m.cesped = Cesped.new(m, m._material_cesped)
	m.add_child(m.cesped)
	m._poner_sombras()


func _terreno() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://juego/terreno_nieve.gdshader")
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.02
	ruido.fractal_octaves = 4
	var imagen := ruido.get_seamless_image(256, 256)
	imagen.generate_mipmaps()
	material.set_shader_parameter("grano", ImageTexture.create_from_image(imagen))
	material.set_shader_parameter("lago", Vector4(LAGO.x, LAGO.y, LAGO_MEDIDA.x, LAGO_MEDIDA.y))
	mundo._material_suelo = material
	# Lo poco que asoma: pasto seco y quemado por el hielo
	mundo.materiales_de_pasto({"seco": Vector3(0.62, 0.55, 0.40), "verde": Vector3(0.44, 0.41, 0.30), "arena": Vector3(0.74, 0.78, 0.84), "pasto": Vector3(0.74, 0.78, 0.84)})
	var n := TerrenoDatos.CELDAS_TROZO
	for tz in range(int((NORTE + TerrenoDatos.MITAD) / 256.0), int((SUR + TerrenoDatos.MITAD) / 256.0)):
		for tx in range(int((TerrenoDatos.MITAD - MEDIO) / 256.0), int((TerrenoDatos.MITAD + MEDIO) / 256.0)):
			var centro := Vector3((tx + 0.5) * 256.0 - TerrenoDatos.MITAD, 0, (tz + 0.5) * 256.0 - TerrenoDatos.MITAD)
			# Las cumbres del borde no se pisan: van con la cuarta parte de los triángulos
			var lejos := absf(centro.x) > 900.0 or centro.z < -560.0 or centro.z > 2900.0
			var malla := _trozo(tx, tz, centro, 2 if lejos else 1)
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
	assert(n % 2 == 0)


func _trozo(tx: int, tz: int, centro: Vector3, salto: int) -> ArrayMesh:
	var celdas := TerrenoDatos.CELDAS_TROZO
	var n := celdas / salto
	var d := mundo.datos
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in n + 1:
		for ix in n + 1:
			var gx := tx * celdas + ix * salto
			var gz := tz * celdas + iz * salto
			st.set_normal(Vector3(d.en(gx - 1, gz) - d.en(gx + 1, gz), TerrenoDatos.CELDA * 2.0, d.en(gx, gz - 1) - d.en(gx, gz + 1)).normalized())
			st.add_vertex(d.punto(gx, gz) - centro - (Vector3(0, 1.2, 0) if salto > 1 and (ix % n == 0 or iz % n == 0) else Vector3.ZERO))
	for iz in n:
		for ix in n:
			var a := iz * (n + 1) + ix
			for i: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(i)
	return st.commit()


## Donde el hielo está roto se saca agua: un hoyo oscuro con el borde partido.
func _agujeros() -> void:
	var agua := ShaderMaterial.new()
	agua.shader = preload("res://juego/agua.gdshader")
	agua.set_shader_parameter("grano", mundo._material_suelo.get_shader_parameter("grano"))
	mundo._material_agua = agua
	for p in AGUJEROS:
		var y := mundo.altura(p.x, p.y)
		var m := Molde.new()
		m.poner(Molde.tubo([[0.0, 1.35, 1.05], [0.012, 1.35, 1.05]], 2.0, 14), Colores.liso(Color("16242c"), 0.08, 0.3), Transform3D(Basis(), Vector3(0, 0.02, 0)))
		for k in 9:
			var a := TAU * k / 9.0
			m.poner(Molde.bloque(Vector3(0.62 + 0.22 * (k % 3), 0.16, 0.34), 3.0), Colores.liso(Color("cfe0ea"), 0.25, 0.1), Transform3D(Basis(Vector3.UP, PI * 0.5 - a + 0.3 * sin(k * 2.0)) * Basis(Vector3.RIGHT, 0.16), Vector3(cos(a) * 1.45, 0.05, sin(a) * 1.15)))
		var nodo := Node3D.new()
		nodo.position = Vector3(p.x, y, p.y)
		mundo.add_child(nodo)
		m.en(nodo)
		mundo.fuentes.append(Vector3(p.x, 4.2, p.y))


func _cabanas() -> void:
	var lista: Array = [
		[CAMPO + Vector2(-34, -20), 0.4, [&"cajon_municion", &"armario", &"cama"], false], [CAMPO + Vector2(2, -40), -0.1, [&"cajones", &"cama", &"despensa"], true],
		[CAMPO + Vector2(38, -14), -0.9, [&"cajones", &"armario", &"cajon_municion"], false], [CAMPO + Vector2(30, 26), 2.5, [&"despensa", &"cama", &"cajones"], true],
		[ASERRADERO + Vector2(-14, -14), 0.6, [&"cajones", &"cama", &"despensa"], true], [ASERRADERO + Vector2(18, 4), -1.2, [&"cajon_municion", &"armario"], false],
		[REFUGIO, 1.2, [&"cajones", &"cama", &"despensa"], true], [Vector2(95, 1700), -0.6, [&"despensa", &"cama"], true]]
	for i in lista.size():
		mundo._cajas.append(lista[i][0])
		mundo.abrir_casa(lista[i][0], lista[i][1], lista[i][2], lista[i][3], 40 + i, true)
	# Una torre de radio en el puesto, pilas de troncos en el aserradero, sacos y cajas con nieve encima
	var m := Molde.new()
	var blanco := Colores.liso(Color("e6edf3"), 0.9)
	var metal := Colores.metal()
	var palo := Colores.madera()
	var torre := CAMPO + Vector2(-8, 6)
	var base := Vector3(torre.x, mundo.altura(torre.x, torre.y), torre.y)
	for k in 3:
		var a := TAU * k / 3.0
		var pie := Vector3(cos(a) * 1.1, 0, sin(a) * 1.1)
		var barra := Molde.barra(pie, pie * 0.18 + Vector3(0, 15.0, 0), 0.055, 0.04, 6)
		m.poner(barra[0], metal, Transform3D(Basis(), base) * (barra[1] as Transform3D))
		for y in 6:
			var b := TAU * (k + 1) / 3.0
			var otro := Vector3(cos(b) * 1.1, 0, sin(b) * 1.1)
			var f := y / 6.0
			var g := (y + 1) / 6.0
			var cruz := Molde.barra(pie * lerpf(1.0, 0.18, f) + Vector3(0, 15.0 * f, 0), otro * lerpf(1.0, 0.18, g) + Vector3(0, 15.0 * g, 0), 0.02, 0.02, 4)
			m.poner(cruz[0], metal, Transform3D(Basis(), base) * (cruz[1] as Transform3D))
	mundo._sombra(torre.x, torre.y, 1.3, 9.0)
	for t: Array in [[Vector2(0, 20), 0.3], [Vector2(-22, 10), 1.4], [Vector2(6, -24), -0.4]]:
		var c: Vector2 = ASERRADERO + (t[0] as Vector2)
		var suelo := Transform3D(Basis(Vector3.UP, t[1]), Vector3(c.x, mundo.altura(c.x, c.y), c.y))
		for fila in 3:
			for k in 4 - fila:
				var tronco := Molde.barra(Vector3(-2.6, 0.30 + fila * 0.50, (k - (3 - fila) * 0.5) * 0.60), Vector3(2.6, 0.30 + fila * 0.50, (k - (3 - fila) * 0.5) * 0.60), 0.29, 0.27, 9)
				m.poner(tronco[0], palo, suelo * (tronco[1] as Transform3D))
		m.poner(Molde.bloque(Vector3(5.3, 0.12, 1.5), 3.0), blanco, suelo * Transform3D(Basis(), Vector3(0, 1.62, 0)))
		_chocar(Vector3(5.3, 1.7, 2.3), suelo * Transform3D(Basis(), Vector3(0, 0.85, 0)))
		mundo.guaridas.append(Vector3(c.x, c.y, 1.7))
		mundo._sombra(c.x, c.y, 2.6, 1.5)
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 3
	for k in 9:
		var a := TAU * k / 9.0 + 0.3
		var c := CAMPO + Vector2(cos(a) * 52.0, sin(a) * 46.0)
		var suelo := Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(c.x, mundo.altura(c.x, c.y) - 0.06, c.y))
		if k % 3 < 2:
			# Parapeto de sacos
			for fila in 3:
				for i in 5 - fila % 2:
					m.poner(Molde.tubo([[-0.33, 0.06, 0.06], [-0.24, 0.13, 0.20], [0.24, 0.13, 0.20], [0.33, 0.06, 0.06]], 2.6, 10), Colores.tela(Color("8b8674")), suelo * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3((i - 2.0) * 0.62 + 0.3 * (fila % 2), 0.14 + fila * 0.25, 0)))
			m.poner(Molde.bloque(Vector3(3.0, 0.07, 0.40), 2.6), blanco, suelo * Transform3D(Basis(), Vector3(0, 0.80, 0)))
			_chocar(Vector3(3.2, 0.9, 0.5), suelo * Transform3D(Basis(), Vector3(0, 0.42, 0)), &"saco")
			mundo.guaridas.append(Vector3(c.x, c.y, 1.0))
		else:
			for i in 3:
				var medida := Vector3(1.0, 0.62, 0.66)
				var lugar := suelo * Transform3D(Basis(Vector3.UP, azar.randf_range(-0.3, 0.3)), Vector3((i - 1) * 1.15, 0.31 if i < 2 else 0.31, 0.2 * i))
				m.poner(Molde.bloque(medida, 12.0), Colores.liso(Color("57604a"), 0.8), lugar)
				m.poner(Molde.bloque(Vector3(1.0, 0.09, 0.66), 4.0), blanco, lugar * Transform3D(Basis(), Vector3(0, 0.34, 0)))
				_chocar(medida, lugar)
		mundo._sombra(c.x, c.y, 1.7, 0.8)
	var nodo := Node3D.new()
	mundo.add_child(nodo)
	m.en(nodo)
	for p: Vector2 in [CAMPO + Vector2(14, 8), ASERRADERO + Vector2(4, -2)]:
		mundo.fogata(p)
		mundo.fuegos.append(Vector3(p.x, mundo.altura(p.x, p.y), p.y))


func _chocar(medida: Vector3, lugar: Transform3D, tipo := &"madera") -> void:
	var forma := CollisionShape3D.new()
	forma.set_meta(&"tipo", tipo)
	var caja := BoxShape3D.new()
	caja.size = medida
	forma.shape = caja
	forma.transform = lugar
	mundo._cuerpo.add_child(forma)


## Pinares en las laderas, sueltos en lo abierto, y arbustos pelados con escarcha.
func _pinos() -> void:
	var m := mundo
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 1
	var bosque := FastNoiseLite.new()
	bosque.seed = SEMILLA + 7
	bosque.frequency = 1.0 / 150.0
	bosque.fractal_octaves = 2
	var pinos: Array = [[] as Array[Transform3D], [] as Array[Transform3D]]
	var matas: Array[Transform3D] = []
	var cuerpos := {}
	var libre := func(x: float, z: float, tam: float) -> bool:
		if en_el_lago(x, z) < 1.12 or absf(x - senda(z)) < 5.0 + tam or m._casa_ahi(x, z, tam + 1.0):
			return false
		return not LLANOS.any(func(c: Array) -> bool: return Vector2(x, z).distance_to(c[0]) < (c[1] as float) + tam)
	var z := -520.0
	while z < SUR - 420.0:
		var x := -760.0
		while x < 760.0:
			var px := x + azar.randf_range(-8.0, 8.0)
			var pz := z + azar.randf_range(-8.0, 8.0)
			x += 20.0
			var d := absf(px - 46.0 * sin(pz / 330.0))
			# Tupido en las laderas; en el centro, solo manchas, para que se vea de lejos
			var tupido := bosque.get_noise_2d(px, pz) + lerpf(-0.42, 0.10, smoothstep(110.0, 330.0, d)) - 0.5 * smoothstep(560.0, 760.0, absf(px))
			if pz > 1250.0:
				tupido += 0.10
			if tupido < azar.randf_range(-0.10, 0.34) or not libre.call(px, pz, 3.0):
				continue
			var y := m.altura(px, pz)
			if y > 190.0:
				continue
			var alto := azar.randf_range(6.0, 15.5)
			var en := azar.randi() % 2
			var lugar := Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(alto * azar.randf_range(0.9, 1.25), alto, alto * azar.randf_range(0.9, 1.25))), Vector3(px, y - 0.15, pz))
			if m._estorba_a_una_ruina(px, pz, 4.0):
				continue
			(pinos[en] as Array[Transform3D]).append(lugar)
			m._sombra(px, pz, alto * 0.24, alto * 0.42)
			if absf(px) < 660.0:
				var cuadro := Vector2i(floori(px / 256.0), floori(pz / 256.0))
				if not cuerpos.has(cuadro):
					cuerpos[cuadro] = StaticBody3D.new()
				var forma := CollisionShape3D.new()
				var cil := CylinderShape3D.new()
				cil.radius = 0.028 * alto
				cil.height = alto * 0.8
				forma.shape = cil
				forma.position = Vector3(px, y + alto * 0.4, pz)
				(cuerpos[cuadro] as StaticBody3D).add_child(forma)
				if alto > 12.0:
					m.guaridas.append(Vector3(px, pz, 0.55))
		z += 20.0
	for cuadro: Vector2i in cuerpos:
		m.add_child(cuerpos[cuadro])
	for grupo in 430:
		var z0 := azar.randf_range(-300.0, 2750.0)
		var x0 := azar.randfn(0.0, 230.0)
		for i in azar.randi_range(2, 4):
			var px := x0 + azar.randfn(0.0, 4.0)
			var pz := z0 + azar.randfn(0.0, 4.0)
			if not libre.call(px, pz, -2.0):
				continue
			var t := azar.randf_range(0.55, 1.1)
			var gira := azar.randf() * TAU
			if m._estorba_a_una_ruina(px, pz, -1.0):
				continue
			matas.append(Transform3D(Basis(Vector3.UP, gira).scaled(Vector3(t * 1.5, t * 1.3, t * 1.5)), Vector3(px, m.altura(px, pz) - 0.05, pz)))
			m._tapan[Vector2i(floori(px / 2.0), floori(pz / 2.0))] = true
	for i in 2:
		m._plantar(Tarjetas.CEDRO, pinos[i], Planta.nevar(Planta.cedro(5 + i * 4), 0.86))
	m._plantar(Tarjetas.ARBUSTO, matas, Tarjetas.malla_nevada(Tarjetas.ARBUSTO))
	arboles = (pinos[0] as Array).size() + (pinos[1] as Array).size()


var arboles := 0
var rocas := 0


## Unas matas de pasto seco que asoman, lejos del lago y de la senda.
func crece_pasto(x: float, z: float, ruido: float, suerte: float) -> bool:
	return ruido > 0.12 and suerte < 0.05 + ruido * 0.16 and en_el_lago(x, z) > 1.15 and absf(x - senda(z)) > 3.0 and not mundo._hay_casa(x, z, -2.0)


## Piedras con nieve encima: en la orilla del lago, en las lomas y donde la ladera se quiebra. Las grandes cubren.
func _rocas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 5
	var mallas: Array[ArrayMesh] = [Selva.piedra(1), Selva.piedra(2), Selva.piedra(3)]
	var lugares: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var cuerpos := {}
	var poner := func(x: float, z: float, tam: float) -> void:
		if mundo._casa_ahi(x, z, tam + 1.0) or absf(x - senda(z)) < 4.0 + tam or en_el_lago(x, z) < 1.0:
			return
		for c: Array in LLANOS:
			if Vector2(x, z).distance_to(c[0]) < (c[1] as float) * 0.85 + tam:
				return
		var estira := Vector3(azar.randf_range(0.9, 1.9), azar.randf_range(0.7, 1.3), azar.randf_range(0.9, 1.5)) * tam
		var giro := Basis.from_euler(Vector3(azar.randf_range(-0.25, 0.25), azar.randf() * TAU, azar.randf_range(-0.25, 0.25))) * Basis.from_scale(estira)
		var cual := azar.randi() % 3
		if mundo._estorba_a_una_ruina(x, z, tam + 1.0):
			return
		var lugar := Transform3D(giro, Vector3(x, mundo.altura(x, z) + estira.y * 0.32, z))
		(lugares[cual] as Array[Transform3D]).append(lugar)
		mundo.anotar_piedra(lugar.origin, maxf(estira.x, maxf(estira.y, estira.z)))
		mundo._sombra(x, z, tam * 1.2, tam * 0.9)
		if tam < 0.6:
			return
		var cuadro := Vector2i(floori(x / 256.0), floori(z / 256.0))
		if not cuerpos.has(cuadro):
			cuerpos[cuadro] = StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var casco := ConvexPolygonShape3D.new()
		var puntos := PackedVector3Array()
		for v in mallas[cual].get_faces():
			puntos.append(giro * v)
		casco.points = puntos
		forma.shape = casco
		forma.position = lugar.origin
		(cuerpos[cuadro] as StaticBody3D).add_child(forma)
		if tam > 1.0:
			mundo.guaridas.append(Vector3(x, z, maxf(estira.x, estira.z) * 0.95))
	for k in 70:
		var a := TAU * azar.randf()
		var r := azar.randf_range(1.08, 1.45)
		poner.call(LAGO.x + cos(a) * LAGO_MEDIDA.x * r, LAGO.y + sin(a) * LAGO_MEDIDA.y * r, 0.25 + 1.3 * pow(azar.randf(), 2.0))
	for k in 620:
		var z := azar.randf_range(-420.0, 2800.0)
		poner.call(azar.randfn(0.0, 280.0), z, 0.3 + 2.3 * pow(azar.randf(), 2.6))
	for cuadro: Vector2i in cuerpos:
		mundo.add_child(cuerpos[cuadro])
	var material := ShaderMaterial.new()
	material.shader = preload("res://juego/roca_nieve.gdshader")
	material.set_shader_parameter("grano", mundo._material_suelo.get_shader_parameter("grano"))
	mundo._material_roca = material
	for i in 3:
		mundo._sembrar(mallas[i], lugares[i], Color.WHITE, material, false, 256.0)
		rocas += (lugares[i] as Array).size()
