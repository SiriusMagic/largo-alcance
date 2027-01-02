class_name Mundo
extends Node3D
## Arma el valle: terreno, rocas, árboles, arbustos, hierba seca y una aldea vacía.

const SEMILLA := 77
const LIBRE := 11.0  ## metros sin rocas ni árboles a cada lado de las líneas de tiro del Mirador

var hospital: Hospital                   ## el de Protector, si toca
var sacos: Sacos                         ## los sacos terreros que pones; nada hasta que empieza la salida
var datos: TerrenoDatos = preload("res://mundo/alturas.res")
var _lineas: Array[PackedVector2Array] = []
var _cuerpo := StaticBody3D.new()
var _sombras: Array[Transform3D] = []
var _menudos: Array[GeometryInstance3D] = []
var _pastos: Array[Transform3D] = []      ## toda la hierba sembrada, para juntarla al final
var _retratos: Array = []                 ## [foto, lugar] de cada árbol y arbusto
var copas: Array[Vector3] = []            ## dónde se posan las aves de la selva
var _material_hierba: ShaderMaterial      ## la sembrada
var _material_cesped: ShaderMaterial      ## la que sigue al jugador
var _material_suelo: ShaderMaterial
var _material_agua: ShaderMaterial
var _material_roca: ShaderMaterial        ## la piedra de la selva
var _polvos: Array[CPUParticles3D] = []
var cesped: Cesped
var mapa := &"valle"
var nevado := false                   ## el mapa de nieve: el suelo enfría, quedan huellas y se ve el aliento
var selva: Selva                      ## arma el otro mapa; nada en el valle
var nieve: Nieve                      ## y este, el nevado
var abierto: Abierto                  ## y este, el territorio que se carga por sectores
var fuegos: Array[Vector3] = []       ## fogatas donde se entra en calor
var huellas: Huellas                  ## las que quedan en la nieve
var casas: Array[Casa] = []           ## en las que se entra
var ruinas: Array[Ruina] = []         ## muros rotos desde donde se dispara a cubierto
var aire_espeso := 1.0                ## la selva tiene más bruma
var encargo := &""                    ## la clase de encargo, si pone algo en el valle
var limite := 1960.0                  ## hasta dónde se camina, de este a oeste
var fuentes: Array[Vector3] = []      ## agua: x, z, y en "y" el radio desde donde se alcanza
var tablas: Array = []                ## pisos sueltos sobre el terreno: [rectángulo en planta, alto]
var guaridas: Array[Vector3] = []     ## rocas que tapan a una persona agachada: x, z, y en "z" el radio
var rumbo_sombra := Vector3.FORWARD   ## hacia dónde caen las sombras
var largo_sombra := 1.7               ## metros de sombra por metro de alto


## `mirador` y `blancos` sirven para no plantar nada que tape los tiros de prueba.
func construir(mirador: Vector3, blancos: Array[Vector3]) -> void:
	Tarjetas.nevadas(mapa == &"nieve")
	material_sombra().set_shader_parameter("tinte", Vector3(0.10, 0.15, 0.27) if mapa == &"nieve" else Vector3(0.16, 0.075, 0.03))
	if mapa == &"nieve":
		add_child(_cuerpo)
		nieve = Nieve.new()
		nieve.construir(self)
		huellas = Huellas.new()
		huellas.mundo = self
		add_child(huellas)
		return
	if mapa == &"selva":
		add_child(_cuerpo)
		selva = Selva.new()
		selva.construir(self)
		return
	if Abierto.puesto:
		add_child(_cuerpo)
		abierto = Abierto.new()
		abierto.construir(self)
		return
	for b in blancos:
		_lineas.append(PackedVector2Array([Vector2(mirador.x, mirador.z), Vector2(b.x, b.z)]))
	_lineas.append(PackedVector2Array([Operaciones.PUNTO_DE_TIRO, Operaciones.JEFE]))
	add_child(_cuerpo)
	_terreno()
	_aldea()
	_casas_abiertas()
	levantar_ruinas()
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
	_bosque()
	_poner_pastos()
	_poner_retratos(512.0, 256.0)
	cesped = Cesped.new(self, _material_cesped)
	add_child(cesped)
	_poner_sombras()
	_polvareda(Vector3(mirador.x, 0, mirador.z), 45.0)
	for b in blancos.slice(2):
		_polvareda(b, 60.0)


func altura(x: float, z: float) -> float:
	return datos.altura(x, z)


## A qué altura está el agua en la que se puede nadar. -INF donde no hay.
func nivel_del_agua(x: float, z: float) -> float:
	return Selva.AGUA if selva != null and absf(x - Selva.rio(z)) < Selva.ANCHO * 2.1 * Selva.ancho_de_mas() else -INF


# --- Ruinas ---------------------------------------------------------------------------

const PASEO := 130.0                      ## metros que quedan despejados delante de cada boquete
const RUINA_ENTERA := 300.0               ## metros al centro de su cuadro hasta donde se dibuja con todos sus bloques; con lente, siempre
var _de_ruina: Array[MultiMeshInstance3D] = []
var _cerca_de_ruina := {}                 ## celda de 8 m -> ruinas que hay ahí o por donde pasa su vista

func levantar_ruinas() -> void:
	var piezas := {}
	for cual in Ruina.Kit.PIEZAS:
		piezas[cual] = []
	for d: Array in Ruina.de(mapa):
		var p: Vector2 = d[0]
		if encargo in Hospital.EN and p.distance_to(Hospital.LUGAR) < 90.0:
			continue
		var r := Ruina.levantar(self, d, piezas)
		ruinas.append(r)
		if selva == null:
			_sombra(p.x, p.y, r.medio.x + 0.6, 3.0 * r.pisos)
		var celdas := {}
		for x in range(-1, 2):
			for z in range(-1, 2):
				celdas[Vector2i(floori(p.x / 8.0) + x, floori(p.y / 8.0) + z)] = true
		for t in r.troneras:
			var c := Vector2(t.centro.x, t.centro.z)
			for k in range(0, int(PASEO), 4):
				for lado: float in [-1.0, 0.0, 1.0]:
					var q := c + t.sale * k + t.sale.orthogonal() * lado * (3.0 + k * 0.05)
					celdas[Vector2i(floori(q.x / 8.0), floori(q.y / 8.0))] = true
		for celda: Vector2i in celdas:
			if not _cerca_de_ruina.has(celda):
				_cerca_de_ruina[celda] = []
			(_cerca_de_ruina[celda] as Array).append(r)
	_dibujar_ruinas(piezas)


## Una sola llamada de dibujo por pieza y por cuadro de mapa, sin importar cuántas haya.
func _dibujar_ruinas(piezas: Dictionary) -> void:
	var tono: Color = Ruina.TONOS[mapa]
	for cual: StringName in piezas:
		var cuadros := {}
		for t: Transform3D in piezas[cual]:
			var clave := Vector2i(floori(t.origin.x / 256.0), floori(t.origin.z / 256.0))
			if not cuadros.has(clave):
				cuadros[clave] = []
			(cuadros[clave] as Array).append(t)
		for clave: Vector2i in cuadros:
			for lejos: bool in ([false, true] if selva == null else [false]):
				var multi := MultiMesh.new()
				multi.transform_format = MultiMesh.TRANSFORM_3D
				multi.use_colors = true
				multi.mesh = Ruina.Kit.malla(cual, lejos)
				multi.instance_count = cuadros[clave].size()
				for i in multi.instance_count:
					var t: Transform3D = cuadros[clave][i]
					multi.set_instance_transform(i, t)
					multi.set_instance_color(i, tono * (0.93 + 0.12 * absf(sin(t.origin.x * 0.7 + t.origin.z))))
				var nodo := MultiMeshInstance3D.new()
				nodo.multimesh = multi
				nodo.material_override = Ruina.Kit.material()
				nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				nodo.set_meta(&"ruina", lejos)
				if selva != null:
					nodo.visibility_range_end = 330.0      # más allá la tapa la bruma
				elif lejos:
					nodo.visibility_range_begin = RUINA_ENTERA
				else:
					nodo.visibility_range_end = RUINA_ENTERA
				add_child(nodo)
				_de_ruina.append(nodo)


func ruinas_en(x: float, z: float) -> Array:
	return _cerca_de_ruina.get(Vector2i(floori(x / 8.0), floori(z / 8.0)), [])


## Si algo de ese tamaño quedaría dentro de una ruina, o tapando lo que se ve por su boquete. Lo bajo (`tam` negativo) solo no crece adentro.
func _estorba_a_una_ruina(x: float, z: float, tam: float) -> bool:
	for r: Ruina in ruinas_en(x, z):
		var l := r.to_local(Vector3(x, r.position.y, z))
		if absf(l.x) < r.medio.x + 0.6 + maxf(0.0, tam) and absf(l.z) < r.medio.y + 0.6 + maxf(0.0, tam):
			return true
		if r.pisos == 2 and l.x < 0.4 and l.x > -2.4 and l.z < 0.0 and l.z > -9.0:
			return true
		if tam < -1.0:
			continue
		for t in r.troneras:
			var d := t.donde(Vector3(x, 0, z))
			if d.x < 0.0 and d.x > -PASEO and absf(d.y) < 2.0 + maxf(0.0, tam) - d.x * 0.045:
				return true
	return false


## El piso de una ruina ahí, para quien camina sin física. INF si no hay.
func piso_de_ruina(x: float, z: float, y: float) -> float:
	for r: Ruina in ruinas_en(x, z):
		var s := r.suelo(x, z, y)
		if s != INF:
			return s
	return INF


## El alto del muelle o del piso de una casa levantada, si `y` no está muy por debajo. INF donde no hay.
func piso_de_tablas(x: float, z: float, y: float) -> float:
	for t: Array in tablas:
		if (t[0] as Rect2).has_point(Vector2(x, z)) and y > (t[1] as float) - 1.3:
			return t[1]
	return INF


func bajo_ruina(p: Vector3) -> bool:
	for r: Ruina in ruinas_en(p.x, p.z):
		if r.adentro(p):
			return true
	return false


## 1 a cielo abierto, 0 bajo un techo y 0,25 bajo los árboles de la selva.
func cielo_abierto(p: Vector3) -> float:
	for c in casas:
		if absf(c.position.x - p.x) < 13.0 and c.adentro(p):
			return 0.0
	if bajo_ruina(p):
		return 0.0
	return 1.0 if selva == null else selva.cielo_abierto(p)


## Dónde van las casas del valle en las que se entra: una cerca del Mirador y el resto en la aldea.
## [sitio, giro, muebles, con gas]
const CASAS: Array = [
	[Vector2(-52, 1002), 0.7, [&"cajones", &"cama", &"despensa"], true],
	[Vector2(-128, 246), 0.2, [&"cajones", &"armario", &"cama", &"despensa"], true],
	[Vector2(-262, 40), -0.5, [&"armario", &"cajon_municion", &"cama"], false],
	[Vector2(-105, 8), 0.4, [&"cajones", &"despensa", &"cama"], true],
	[Vector2(-262, 208), 1.1, [&"cajon_municion", &"cajones", &"armario"], false]]

func _casas_abiertas() -> void:
	for i in CASAS.size():
		abrir_casa(_sitio_llano(CASAS[i][0], 64.0 if i == 0 else 26.0), CASAS[i][1], CASAS[i][2], CASAS[i][3], i + 1)
	if encargo in Hospital.EN:
		var h := Hospital.new()
		h.asentar(self)
		add_child(h)
		casas.append(h)
		hospital = h
	elif encargo == &"caceria":
		# El campamento del jefe: dos casas junto a la fogata
		abrir_casa(_sitio_llano(Caceria.CAMPAMENTO + Vector2(20, -16), 9.0), 0.5, [&"cajon_municion", &"cama", &"cajones"], true, 7)
		abrir_casa(_sitio_llano(Caceria.CAMPAMENTO + Vector2(-24, -20), 9.0), -0.6, [&"armario", &"despensa", &"cama"], false, 9)


func abrir_casa(p: Vector2, giro: float, muebles: Array, gas: bool, semilla: int, madera := false, tejas := false) -> Casa:
	var c := Casa.new()
	c.mundo = self
	c.semilla = semilla
	c.de_madera = madera
	c.de_tejas = tejas
	c.nevada = nevado
	c.con_gas = gas
	c.lleva.assign(muebles)
	if &"cajon_municion" in muebles:          # donde guardan munición, echan llave
		c.llave = [&"llave_bodega", &"llave_cuartel", &"llave_taller"][casas.filter(func(otra: Casa) -> bool: return otra.llave != &"").size() % 3]
	# La puerta da al lado donde el suelo queda a su nivel, para que no se entierre
	var suave := INF
	for k in 4:
		var g := giro + k * PI * 0.5
		var frente := p + Vector2(sin(g), cos(g)) * 4.2 + Vector2(cos(g), -sin(g)) * Casa.PUERTA.x
		var salto := absf(altura(frente.x, frente.y) - altura(p.x, p.y)) + 0.06 * k
		if salto < suave:
			suave = salto
			c.rotation.y = g
	var umbral := p + Vector2(sin(c.rotation.y), cos(c.rotation.y)) * 3.1 + Vector2(cos(c.rotation.y), -sin(c.rotation.y)) * Casa.PUERTA.x
	c.position = Vector3(p.x, maxf(altura(p.x, p.y), altura(umbral.x, umbral.y) - 0.1), p.y)
	add_child(c)
	casas.append(c)
	if selva == null:
		_sombra(p.x, p.y, 4.6, 3.0)
	return c


## Lo más llano y libre cerca de ese punto.
func _sitio_llano(p: Vector2, radio: float) -> Vector2:
	var mejor := p
	var menor := INF
	for r in range(0, int(radio) + 1, 4):
		for k in (1 if r == 0 else 12):
			var q := p + Vector2.from_angle(TAU * k / 12.0) * r
			if _tapa_un_tiro(q, 9.0) or _cajas.any(func(o: Vector2) -> bool: return o.distance_to(q) < 14.5) or (selva == null and absf(q.x - pista(q.y)) < 8.0):
				continue
			var lomo := 0.0
			for i in 8:
				lomo = maxf(lomo, absf(altura(q.x + cos(TAU * i / 8.0) * 4.6, q.y + sin(TAU * i / 8.0) * 4.6) - altura(q.x, q.y)))
			var nota := lomo + r * 0.012
			if nota < menor:
				menor = nota
				mejor = q
	_cajas.append(mejor)
	return mejor


var puertas: Array[Dictionary] = []   ## las de las casas macizas: p, hacia dónde sale, centro, alto y ancho de la casa
var _cajas: Array[Vector2] = []       ## dónde hay casas

func _hay_casa(x: float, z: float, tam: float) -> bool:
	return _casa_ahi(x, z, tam) or _estorba_a_una_ruina(x, z, tam)


## Solo las casas. Al repartir árboles y piedras se pregunta por las ruinas al final, cuando ya se gastó el azar de cada uno:
## así todo lo demás del mapa queda donde siempre estuvo.
func _casa_ahi(x: float, z: float, tam: float) -> bool:
	for c in casas:
		var lejos := Vector2(c.position.x - x, c.position.z - z).length()
		if lejos < 6.5 + tam or (c is Hospital and lejos < 35.0 + tam) or (c is Quinta and lejos < 14.0 + tam):
			return true
	return false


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
	materiales_de_pasto({})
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


var _piedras := {}                       ## celda de 8 m -> [centro y tamaño] de cada piedra

func anotar_piedra(p: Vector3, tam: float) -> void:
	var celda := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
	if not _piedras.has(celda):
		_piedras[celda] = []
	(_piedras[celda] as Array).append(Vector4(p.x, p.y, p.z, tam))


## Si ahí la bala da en piedra: una roca suelta, o la pared empinada de la montaña.
func es_roca(p: Vector3, normal: Vector3, contra: Object) -> bool:
	if contra == _cuerpo and normal.y < 0.80 and absf(p.y - altura(p.x, p.z)) < 0.6:
		return true
	var c := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for r: Vector4 in _piedras.get(c + Vector2i(dx, dz), []):
				if Vector3(r.x, r.y, r.z).distance_to(p) < r.w * 1.05 + 0.12:
					return true
	return false


func _rocas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA
	var lugares: Array[Transform3D] = []
	var chicas: Array[Transform3D] = []
	var quitadas := 0
	while lugares.size() + chicas.size() + quitadas < 1900:
		var z := azar.randf_range(-1700, 1700)
		var x := azar.randf_range(-900, 900)
		# Un tercio, piedras chicas y medianas a los lados del cauce
		var junto_al_camino := (lugares.size() + chicas.size() + quitadas) % 3 == 0
		if junto_al_camino:
			x = camino(z) + azar.randf_range(22, 75) * (1.0 if azar.randf() < 0.5 else -1.0)
		var tam := 0.22 + (0.8 if junto_al_camino else 3.0) * pow(azar.randf(), 3.0)
		if _tapa_un_tiro(Vector2(x, z), LIBRE + tam) or Vector2(x, z - 1090).length() < 9.0 + tam * 9.0 or _casa_ahi(x, z, tam):
			continue
		var base := Basis.from_euler(Vector3(azar.randf() * 0.4, azar.randf() * TAU, azar.randf() * 0.4))
		base = base.scaled(Vector3(tam * azar.randf_range(0.8, 1.5), tam * azar.randf_range(0.6, 1.0), tam))
		var lugar := Transform3D(base, Vector3(x, altura(x, z) + tam * 0.15, z))
		if _estorba_a_una_ruina(x, z, tam):
			quitadas += 1
			continue
		(lugares if tam > 0.7 else chicas).append(lugar)
		anotar_piedra(lugar.origin, tam)
		_sombra(x, z, tam * 1.15, tam * 0.9)
		if tam > 0.9:
			var forma := CollisionShape3D.new()
			var esfera := SphereShape3D.new()
			esfera.radius = tam * 0.85
			forma.shape = esfera
			forma.position = lugar.origin
			_cuerpo.add_child(forma)
			if tam > 1.55 and absf(x - camino(z)) < 460.0 and z > -1500.0:
				guaridas.append(Vector3(x, z, tam))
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


## El camino de tierra, el mismo que pinta terreno.gdshader: pasa al este de la aldea y sube al Mirador.
static func pista(z: float) -> float:
	return 8.0 + 46.0 * sin(z / 95.0 + 0.6) + 60.0 * sin(z / 340.0)


## Por dónde van las camionetas en este mapa.
func via(z: float) -> float:
	return Nieve.senda(z) if nevado else pista(z)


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
			if Vector2(x, z - 1080).length() < 4.0 or _casa_ahi(x, z, -1.5) or _tapa_un_tiro(Vector2(x, z), 3.0):
				continue
			var giro := Basis(Vector3.UP, azar.randf() * TAU)
			var suelo := Vector3(x, altura(x, z), z)
			if i < 2 and azar.randf() < 0.7:
				var t := azar.randf_range(0.35, 0.85)
				if _estorba_a_una_ruina(x, z, -1.5):
					continue
				arbustos.append(Transform3D(giro.scaled(Vector3(t * 1.5, t * 1.35, t * 1.5)), suelo - Vector3(0, 0.05, 0)))
				_sombra(x, z, t * 1.45, t * 0.9)
			else:
				var t := azar.randf_range(0.28, 0.62)
				if _estorba_a_una_ruina(x, z, -1.5):
					continue
				hierba.append(Transform3D(giro.scaled(Vector3.ONE * t), suelo))
	for variante in 3:
		_plantar(Tarjetas.ARBUSTO, arbustos.filter(func(t: Transform3D) -> bool: return absi(roundi(t.origin.x * 10.0)) % 3 == variante), Planta.arbusto(11 + variante))
	_pastos.append_array(hierba)


## Dos materiales iguales: el que sigue al jugador y el sembrado se acaban a distinta distancia.
func materiales_de_pasto(colores: Dictionary) -> void:
	_material_hierba = ShaderMaterial.new()
	_material_hierba.shader = preload("res://juego/hierba.gdshader")
	_material_hierba.set_shader_parameter("grano", _material_suelo.get_shader_parameter("grano"))
	for cual: String in colores:
		_material_hierba.set_shader_parameter(cual, colores[cual])
	_material_cesped = _material_hierba.duplicate()


func _poner_pastos() -> void:
	_sembrar(_mechon(), _pastos, Color.WHITE, _material_hierba, true, 128.0)
	_pastos.clear()


## Si ahí crece un mechón. `ruido` va de -1 a 1 y hace las manchas; `suerte`, de 0 a 1, es la de ese mechón.
func crece_pasto(x: float, z: float, ruido: float, suerte: float) -> bool:
	if selva != null:
		return selva.crece_pasto(x, z, ruido, suerte)
	if nieve != null:
		return nieve.crece_pasto(x, z, ruido, suerte)
	if abierto != null:
		return abierto.crece_pasto(x, z, ruido, suerte)
	# Tupido cerca del cauce y a manchas en lo demás. Nada en el agua, el camino ni la roca
	var cauce := absf(x - camino(z))
	if cauce < 5.0 or (z < 1035.0 and absf(x - pista(z)) < 3.0):
		return false
	return ruido * 1.3 + 0.42 * smoothstep(170.0, 25.0, cauce) + 0.16 > suerte * 0.60 and altura(x, z) < 130.0 and not _hay_casa(x, z, -2.2)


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
		for v in hoja:  # Una sola cara: el material la dibuja por los dos lados
			st.set_uv(Vector2(1.0 if v == punta else 0.0, 0))
			st.set_normal((Vector3.UP * 2.0 + fuera).normalized())
			st.add_vertex(v)
	return st.commit()


## Apunta una sombra alargada para una cosa de `radio` y `alto` metros parada en (x, z).
func _sombra(x: float, z: float, radio: float, alto: float) -> void:
	if mapa == &"selva":
		return                    # bajo los árboles la sombra ya está en el suelo
	_sombras.append(plano_sombra(Vector3(x, 0, z), radio, alto))


func plano_sombra(lugar: Vector3, radio: float, alto: float) -> Transform3D:
	if hospital != null and hospital.en_zona(lugar) and lugar.y > hospital.losa - 0.05 and hospital.falta(lugar) < 2.2:
		# Sobre un piso: una mancha redonda bajo los pies
		return Transform3D(Basis.from_scale(Vector3(radio * 2.6, 1.0, radio * 2.6)), Vector3(lugar.x, hospital.suelo(lugar.x, lugar.z, lugar.y) + 0.03, lugar.z))
	var piso := piso_de_ruina(lugar.x, lugar.z, lugar.y) if not ruinas.is_empty() else INF
	if piso != INF and lugar.y > piso - 0.1:
		return Transform3D(Basis.from_scale(Vector3(radio * 2.6, 1.0, radio * 2.6)), Vector3(lugar.x, piso + 0.02, lugar.z))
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
	var quitados := 0
	while arboles.size() + quitados < 300 and intentos < 6000:
		intentos += 1
		var z := azar.randf_range(-1650, 1650)
		var x := azar.randfn(0.0, 170.0)
		var y := altura(x, z)
		if y > 45.0 or _casa_ahi(x, z, 2.0) or _tapa_un_tiro(Vector2(x, z), LIBRE) or _tapa_un_tiro(Vector2(x, z), 2.0):
			continue
		var alto := azar.randf_range(3.6, 7.0)
		var giro := Basis(Vector3.UP, azar.randf() * TAU)
		if _estorba_a_una_ruina(x, z, 2.0):
			quitados += 1
			continue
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
	_plantar(Tarjetas.ARBOL, arboles)


# --- Más vegetación -------------------------------------------------------------

var hasta_arbol := 150.0                 ## metros hasta donde los árboles y los arbustos se ven completos
var hasta_mata := 65.0
var _con_lente := false
var _fotos: Array[MultiMeshInstance3D] = []
var menudo_hasta: Array[float] = [430.0, 0.0]   ## a simple vista y con lente; 0 es sin límite
var _dobles: Array = []                  ## [nodo, es matorral, lo que mide medio cuadro]
var _tapan := {}                         ## celdas de 2 m con arbusto o pasto alto

## Cedros en las laderas, arboledas junto al cauce y la aldea, y pasto alto. Lo tupido tapa a quien va agachado.
func _bosque() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 21
	var libre := func(x: float, z: float, tam: float) -> bool:
		var p := Vector2(x, z)
		if absf(x - camino(z)) < 7.5 or (z < 1040.0 and absf(x - pista(z)) < 5.5) or p.distance_to(Vector2(0, 1088)) < 34.0 + tam or Operaciones.en_una_bajada(p, 32.0):
			return false
		if p.distance_to(Operaciones.JEFE) < 34.0 or p.distance_to(Operaciones.PUNTO_DE_TIRO) < 5.0 or p.distance_to(Vector2(-190, 120)) < 78.0 or _cajas.any(func(c: Vector2) -> bool: return c.distance_to(p) < 9.0 + tam) or (encargo in Hospital.EN and p.distance_to(Hospital.LUGAR) < 66.0):
			return false
		return not _tapa_un_tiro(p, 5.0 + tam)
	var cedros: Array[Transform3D] = []
	var frondosos: Array[Transform3D] = []
	var arbustos: Array[Transform3D] = []
	var pasto: Array[Transform3D] = []
	var cuerpos := {}
	var planta := func(lista: Array[Transform3D], x: float, z: float, alto: float) -> void:
		var lugar := Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(alto * azar.randf_range(0.85, 1.15), alto, alto * azar.randf_range(0.85, 1.15))), Vector3(x, altura(x, z) - 0.12, z))
		if _estorba_a_una_ruina(x, z, 5.0):
			return
		lista.append(lugar)
		_sombra(x, z, alto * 0.24, alto * 0.30)
		var cuadro := Vector2i(floori(x / 256.0), floori(z / 256.0))
		if not cuerpos.has(cuadro):
			cuerpos[cuadro] = StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var cilindro := CylinderShape3D.new()
		cilindro.radius = 0.028 * alto
		cilindro.height = alto * 0.8
		forma.shape = cilindro
		forma.position = Vector3(x, altura(x, z) + alto * 0.4, z)
		(cuerpos[cuadro] as StaticBody3D).add_child(forma)
	# Manchas de cedros en las laderas: más tupidas a media altura
	for mancha in 430:
		var z0 := azar.randf_range(-1900, 3900)
		var lado := 1.0 if azar.randf() < 0.5 else -1.0
		var x0 := camino(z0) + lado * azar.randf_range(120, 720)
		for i in azar.randi_range(4, 11):
			var x := x0 + azar.randfn(0.0, 24.0)
			var z := z0 + azar.randfn(0.0, 24.0)
			var y := altura(x, z)
			if y < 3.0 or y > 230.0 or not libre.call(x, z, 6.0):
				continue
			planta.call(cedros, x, z, azar.randf_range(6.5, 15.0))
	# Arboledas cerca del agua, la aldea y el camino
	for grupo in 190:
		var z0 := azar.randf_range(-1700, 3900)
		var x0 := camino(z0) + (1.0 if azar.randf() < 0.5 else -1.0) * azar.randf_range(16, 95)
		if grupo < 14:
			var a := azar.randf() * TAU
			x0 = -190 + cos(a) * azar.randf_range(120, 185)
			z0 = 120 + sin(a) * azar.randf_range(130, 195)
		for i in azar.randi_range(2, 5):
			var x := x0 + azar.randfn(0.0, 8.0)
			var z := z0 + azar.randfn(0.0, 8.0)
			if altura(x, z) < 50.0 and libre.call(x, z, 4.0):
				planta.call(frondosos, x, z, azar.randf_range(4.0, 8.5))
	# Matorral y pasto alto en franjas, para acercarse a cubierto
	for grupo in 1500:
		var z0 := azar.randf_range(-1750, 3900)
		var x0 := camino(z0) + azar.randfn(0.0, 130.0)
		if altura(x0, z0) > 60.0:
			continue
		for i in azar.randi_range(6, 13):
			var x := x0 + azar.randfn(0.0, 5.0)
			var z := z0 + azar.randfn(0.0, 5.0)
			if not libre.call(x, z, -3.0):
				continue
			var giro := Basis(Vector3.UP, azar.randf() * TAU)
			if _estorba_a_una_ruina(x, z, -3.0):
				azar.randf()
				continue
			if i < 3:
				var t := azar.randf_range(0.55, 1.15)
				arbustos.append(Transform3D(giro.scaled(Vector3(t * 1.5, t * 1.35, t * 1.5)), Vector3(x, altura(x, z) - 0.05, z)))
				_sombra(x, z, t * 1.45, t * 0.9)
			else:
				var t := azar.randf_range(0.7, 1.25)
				pasto.append(Transform3D(giro.scaled(Vector3(t, t * 0.95, t)), Vector3(x, altura(x, z) - 0.03, z)))
			_tapan[Vector2i(floori(x / 2.0), floori(z / 2.0))] = true
	for cuadro: Vector2i in cuerpos:
		add_child(cuerpos[cuadro])
	_plantar(Tarjetas.CEDRO, cedros)
	_plantar(Tarjetas.FRONDOSO, frondosos)
	_plantar(Tarjetas.ARBUSTO, arbustos)
	_pastos.append_array(pasto)


## Verdadero si ahí hay arbustos o pasto alto que tapen a alguien agachado.
## Detrás de la roca más cercana, del lado contrario a `desde`. INF si no hay ninguna.
func refugio(p: Vector3, desde: Vector3, radio: float) -> Vector3:
	var mejor := Vector3.INF
	var menor := radio
	for r in guaridas:
		var d := Vector2(r.x - p.x, r.y - p.z).length()
		if d < menor:
			menor = d
			var fuera := Vector2(r.x - desde.x, r.y - desde.z).normalized() * (r.z * 1.35 + 0.4)
			mejor = Vector3(r.x + fuera.x, 0, r.y + fuera.y)
	return mejor


func hay_maleza(p: Vector3) -> bool:
	return _tapan.has(Vector2i(floori(p.x / 2.0), floori(p.z / 2.0)))


## Siembra árboles o arbustos: la malla entera de cerca y, de lejos, su foto. Cada planta cambia a su propia distancia.
func _plantar(cual: int, lugares: Array[Transform3D], malla: Mesh = null, lado := 128.0) -> void:
	var mata := cual in [Tarjetas.ARBUSTO, Tarjetas.MATA]
	for nodo in _sembrar(malla if malla != null else Tarjetas.malla(cual), lugares, Color.WHITE, Planta.material(&"mata" if mata else &"arbol"), false, lado):
		_dobles.append([nodo, mata, lado * 0.72 + 6.0])
	for lugar in lugares:
		_retratos.append([cual, lugar])


## Todas las fotos comparten malla y material, así que cada cuadro del mapa es una sola llamada de dibujo.
## El matorral va aparte, en cuadros más chicos, porque se deja de dibujar mucho antes que los árboles.
func _poner_retratos(lado_arbol: float, lado_mata: float) -> void:
	var cuadros := {}
	for r: Array in _retratos:
		var p: Vector3 = (r[1] as Transform3D).origin
		var mata: bool = r[0] in [Tarjetas.ARBUSTO, Tarjetas.MATA]
		var lado := lado_mata if mata else lado_arbol
		var clave := Vector3i(floori(p.x / lado), floori(p.z / lado), 1 if mata else 0)
		if not cuadros.has(clave):
			cuadros[clave] = []
		cuadros[clave].append(r)
	var plano := Tarjetas.plano()
	for clave: Vector3i in cuadros:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_custom_data = true
		multi.mesh = plano
		multi.instance_count = cuadros[clave].size()
		var caja := AABB((cuadros[clave][0][1] as Transform3D).origin, Vector3.ZERO)
		for i in multi.instance_count:
			var cual: int = cuadros[clave][i][0]
			var t: Transform3D = cuadros[clave][i][1]
			var ancho := t.basis.x.length() * (Tarjetas.CUALES[cual][1] as float)
			var alto := t.basis.y.length()
			multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(ancho, alto, 1.0)), t.origin))
			multi.set_instance_custom_data(i, Tarjetas.datos(cual, t.origin))
			caja = caja.expand(t.origin - Vector3(ancho, 0.5, ancho)).expand(t.origin + Vector3(ancho, alto * 1.2, ancho))
		var nodo := MultiMeshInstance3D.new()
		nodo.multimesh = multi
		nodo.custom_aabb = caja
		nodo.material_override = Tarjetas.material()
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nodo)
		_fotos.append(nodo)
		nodo.set_meta(&"mata", clave.z == 1)
		nodo.set_meta(&"margen", (lado_mata if clave.z == 1 else lado_arbol) * 0.72 + 12.0)
	_retratos.clear()


# --- El sur del valle, por donde se llega de noche -------------------------------

func _sur() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 8
	var rocas: Array[Transform3D] = []
	var arboles: Array[Transform3D] = []
	var arbustos: Array[Transform3D] = []
	var hierba: Array[Transform3D] = []
	var libre := func(x: float, z: float, r: float) -> bool: return not Operaciones.en_una_bajada(Vector2(x, z), 17.0 + r)
	for i in 620:
		var z := azar.randf_range(1700, 3950)
		var x := camino(z) + azar.randfn(0.0, 330.0)
		var tam := 0.3 + 2.6 * pow(azar.randf(), 3.0)
		if absf(x - camino(z)) < 7.0 + tam * 2.0 or not libre.call(x, z, tam):
			continue
		var giro := Basis.from_euler(Vector3(azar.randf() * 0.4, azar.randf() * TAU, azar.randf() * 0.4))
		var lugar := Transform3D(giro.scaled(Vector3(tam * azar.randf_range(0.8, 1.5), tam * azar.randf_range(0.6, 1.0), tam)), Vector3(x, altura(x, z) + tam * 0.15, z))
		rocas.append(lugar)
		anotar_piedra(lugar.origin, tam)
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
	_plantar(Tarjetas.ARBOL, arboles)
	_plantar(Tarjetas.ARBUSTO, arbustos)
	_pastos.append_array(hierba)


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
	_pastos.append_array(juncos)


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
static func hacer_mapa(relieve: TerrenoDatos, de := &"valle") -> ImageTexture:
	return ImageTexture.create_from_image(imagen_mapa(relieve, de))


static func imagen_mapa(relieve: TerrenoDatos, de := &"valle") -> Image:
	var de_selva := de in [&"selva", &"finca", &"ribera"]
	var limpios := Selva.claros(de)
	var de_nieve := de == &"nieve"
	var abierto := de == &"abierto"
	var ancho := 384
	var paso := TerrenoDatos.MITAD * 2.0 / ancho
	var alto := int(TerrenoDatos.LARGO * TerrenoDatos.CELDA / paso)
	var bytes := PackedByteArray()
	bytes.resize(ancho * alto * 3)
	for iy in alto:
		var z := (iy + 0.5) * paso - TerrenoDatos.MITAD
		var cauce := Selva.rio(z) if de_selva else (Nieve.senda(z) if de_nieve else (Abierto.cauce(z) if abierto else camino(z)))
		for ix in ancho:
			var x := (ix + 0.5) * paso - TerrenoDatos.MITAD
			var h := relieve.altura(x, z)
			var dx := relieve.altura(x + paso, z) - h
			var dz := relieve.altura(x, z + paso) - h
			var luz := clampf(0.72 + (dx * 0.6 + dz * 0.6) / paso * 0.42, 0.42, 1.10)
			var c := Color("7d7a58").lerp(Color("a08a68"), smoothstep(40.0, 160.0, h)).lerp(Color("c9c6c0"), smoothstep(300.0, 620.0, h))
			if de_selva:
				c = Color("3f5a2e").lerp(Color("6d7f45"), smoothstep(4.0, 30.0, h))
				if limpios.any(func(k: Array) -> bool: return Vector2(x, z).distance_to(k[0]) < (k[1] as float)):
					c = Color("a5a562")
			if de_nieve:
				c = Color("c3ccd6").lerp(Color("a9b2bd"), smoothstep(60.0, 200.0, h)).lerp(Color("dfe5ea"), smoothstep(230.0, 380.0, h))
				if Nieve.en_el_lago(x, z) < 1.0:
					c = Color("7fa3b5")
			if absf(x - cauce) < (7.0 if de_nieve else (21.0 if de == &"ribera" else 13.0)):
				c = Color("6f8d8f") if de_selva else (Color("8f8f90") if de_nieve else Color("d8cba6"))
			if int(floor(h / 50.0)) != int(floor((h + dx) / 50.0)) or int(floor(h / 50.0)) != int(floor((h + dz) / 50.0)):
				luz *= 0.78
			var i := (iy * ancho + ix) * 3
			bytes[i] = int(clampf(c.r * luz, 0, 1) * 255)
			bytes[i + 1] = int(clampf(c.g * luz, 0, 1) * 255)
			bytes[i + 2] = int(clampf(c.b * luz, 0, 1) * 255)
	return Image.create_from_data(ancho, alto, false, Image.FORMAT_RGB8, bytes)


## Dónde hay casas, para el mapa chico.
func sitios_de_casas() -> Array[Vector2]:
	return _cajas + Array(ruinas.map(func(r: Ruina) -> Vector2: return Vector2(r.position.x, r.position.z)), TYPE_VECTOR2, &"", null)


## Aldea de adobe abandonada, a media distancia. Sirve de referencia y para explorar.
func _aldea() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = SEMILLA + 2
	var puestas: Array[Vector2] = []
	var intentos := 0
	while puestas.size() < 14 and intentos < 2000:
		intentos += 1
		var p := Vector2(-190, 120) + Vector2(azar.randfn(0, 55), azar.randfn(0, 70))
		var medida := Vector3(azar.randf_range(7, 13), remap(azar.randf_range(3.2, 6.5), 3.2, 6.5, 3.3, 3.8), azar.randf_range(7, 12))      # un piso, con puerta de 2,10 m
		if _tapa_un_tiro(p, 18.0):
			continue
		var choca := false
		for otra in puestas:
			choca = choca or otra.distance_to(p) < 19.0
		if choca:
			continue
		puestas.append(p)
		_cajas.append(p)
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
	var m := Molde.new()
	_sombra(p.x, p.y, maxf(medida.x, medida.z) * 0.62, medida.y)
	var adobe := Colores.adobe(azar.randf())
	var oscuro := Colores.mate(Color("241a14"))
	var techo := medida.y * 0.5 + 1.2
	var frente := medida.z * 0.5
	var suelo := 1.2 - medida.y * 0.5
	_caja(m, medida + Vector3(0, 2.4, 0), Vector3.ZERO, adobe)
	for lado: float in [-1.0, 1.0]:
		_caja(m, Vector3(medida.x + 0.3, 0.7, 0.45), Vector3(0, techo + 0.25, lado * (frente - 0.1)), adobe)
		_caja(m, Vector3(0.45, 0.7, medida.z + 0.1), Vector3(lado * (medida.x * 0.5 - 0.1), techo + 0.25, 0), adobe)
	var vigas := int(medida.x / 1.25)
	for i in vigas:
		var x := (i + 0.5) / vigas * (medida.x - 0.8) - (medida.x - 0.8) * 0.5
		_caja(m, Vector3(0.2, 0.2, 0.7), Vector3(x, techo - 0.45, frente + 0.25), Colores.madera())
	# Puerta y ventana: un hueco oscuro con marco de madera que sobresale
	for hueco: Array in [[Vector2(medida.x * 0.2, suelo + 1.05), Vector2(1.2, 2.1)], [Vector2(-medida.x * 0.25, suelo + 1.6), Vector2(1.0, 0.9)]]:
		var c: Vector2 = hueco[0]
		var t: Vector2 = hueco[1]
		_caja(m, Vector3(t.x, t.y, 0.06), Vector3(c.x, c.y, frente + 0.01), oscuro)
		_caja(m, Vector3(t.x + 0.36, 0.18, 0.24), Vector3(c.x, c.y + t.y * 0.5 + 0.09, frente + 0.06), Colores.madera())
		for lado: float in [-1.0, 1.0]:
			_caja(m, Vector3(0.12, t.y, 0.18), Vector3(c.x + lado * (t.x * 0.5 + 0.06), c.y, frente + 0.05), Colores.madera())
	# Un pedazo de muro caído al costado
	if azar.randf() < 0.6:
		_caja(m, Vector3(1.8, 1.7 + 1.2, 0.5), Vector3(medida.x * 0.5 + 1.3, suelo + 0.25, frente - 0.8), adobe)
	m.en(casa)
	var sale := casa.basis * Vector3(0, 0, 1)
	var umbral := casa.transform * Vector3(medida.x * 0.2, 0, frente)
	puertas.append({"p": Vector2(umbral.x, umbral.z), "sale": Vector2(sale.x, sale.z).normalized(), "centro": p, "alto": medida.y, "ancho": medida.x})
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida + Vector3(0, 3.4, 0)
	forma.shape = caja
	forma.transform = casa.transform
	forma.set_meta(&"tipo", &"adobe")         # maciza: la bala deja su hueco, pero no la cruza
	_cuerpo.add_child(forma)


## Todas las cajas de una casa van juntas, una malla por material: el teléfono la dibuja en tres llamadas.
func _caja(m: Molde, medida: Vector3, lugar: Vector3, material: Material) -> void:
	var malla := BoxMesh.new()
	malla.size = medida
	m.poner(malla, material, Transform3D(Basis(), lugar))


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
func _sembrar(malla: Mesh, lugares: Array[Transform3D], color: Color, material: Material = null, menudo := false, lado := 0.0) -> Array[GeometryInstance3D]:
	var hechos: Array[GeometryInstance3D] = []
	if lado == 0.0:
		lado = 256.0 if menudo else 512.0
	var cuadros := {}
	for lugar in lugares:
		var clave := Vector2i(floori(lugar.origin.x / lado), floori(lugar.origin.z / lado))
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
		hechos.append(nodo)
		if menudo:
			_menudos.append(nodo)
	ver_detalle_lejano(false)
	return hechos


func reflejar(cielo: Color) -> void:
	_material_agua.set_shader_parameter("cielo", cielo)


var lente_entero := Vector2.ZERO          ## con lente: metros hasta donde árboles y matas van con todas sus hojas; en 0, sin límite

## Con lente se ve todo entero. En la selva la bruma no deja ver lejos, así que solo se estira un poco.
func ver_detalle_lejano(si: bool) -> void:
	_con_lente = si
	for m: ShaderMaterial in [_material_hierba, _material_cesped, Planta.material(), Planta.material(&"mata"), Planta.material(&"arbol")]:
		if m != null:
			m.set_shader_parameter("despeje", 16.0 if si else 0.0)
	var todo := si and selva == null and lente_entero == Vector2.ZERO
	var arbol := 0.0 if todo else (((520.0 if _del_aire else 180.0) if selva != null else lente_entero.x) if si else hasta_arbol)
	var mata := 0.0 if todo else (((520.0 if _del_aire else 110.0) if selva != null else lente_entero.y) if si else hasta_mata)
	Planta.material(&"arbol").set_shader_parameter("hasta", arbol)
	Planta.material(&"mata").set_shader_parameter("hasta", mata)
	Tarjetas.material().set_shader_parameter("desde", arbol)
	Tarjetas.material().set_shader_parameter("desde_matas", mata)
	for par: Array in _dobles:
		(par[0] as GeometryInstance3D).visibility_range_end = 0.0 if todo else (mata if par[1] else arbol) + (par[2] as float)
	for nodo in _fotos:
		nodo.visible = not todo
	if selva == null:
		for nodo in _de_ruina:
			if nodo.get_meta(&"ruina"):
				nodo.visible = not todo
			else:
				nodo.visibility_range_end = 0.0 if todo else RUINA_ENTERA
	if _material_hierba != null:
		_material_hierba.set_shader_parameter("lejos", 100000.0 if si else _lejos_hierba)
	for nodo in _menudos:
		var es_hierba := nodo.material_override == _material_hierba
		var pocas := Ajustes.rocas / 100.0
		nodo.visibility_range_end = menudo_hasta[1 if si else 0] * pocas if not es_hierba or si else _lejos_hierba + 98.0
		if es_hierba:
			var multi := (nodo as MultiMeshInstance3D).multimesh
			multi.visible_instance_count = -1 if pocas >= 1.0 else ceili(multi.instance_count * pocas)
	if abierto != null and abierto.sectores != null:
		abierto.sectores.ver(si)


var _del_aire := false

## Desde el dron todo queda a unos 300 m: con zoom, los árboles van enteros, porque de plano se verían como cartones.
func desde_el_aire(si: bool, aumento := 1.0) -> void:
	_del_aire = si
	ver_detalle_lejano(si and aumento > 1.5)


var _lejos_hierba := 140.0

## Cuánto paisaje se dibuja, según CONFIGURACIÓN > Gráficos.
func calidad(cual: int) -> void:
	var c: Dictionary = Ajustes.PAISAJE[cual]
	hasta_arbol = c.arbol if selva == null else c.arbol_selva
	hasta_mata = c.mata
	_lejos_hierba = c.hierba
	var matas_lejos: float = c.matas_lejos if selva == null else (c.matas_lejos as float) * 0.45
	Tarjetas.material().set_shader_parameter("hasta_matas", matas_lejos)
	var bruma: float = 0.0 if selva == null else (c.bruma if not Selva.con_finca else maxf(c.bruma, Selva.SE_VE_LA_FINCA))
	Tarjetas.material().set_shader_parameter("hasta", bruma if bruma > 0.0 else 20000.0)
	for nodo in _fotos:
		if nodo.get_meta(&"mata"):
			nodo.visibility_range_end = matas_lejos + (nodo.get_meta(&"margen") as float)
		elif bruma > 0.0:
			nodo.visibility_range_end = bruma + (nodo.get_meta(&"margen") as float)
	if selva != null:
		# Las chozas y los muelles que la bruma tapa del todo tampoco se dibujan
		for n in get_children():
			if n is Node3D and not n is VisualInstance3D:
				for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
					g.visibility_range_end = maxf(400.0, bruma)
	if cesped != null:
		cesped.visible = c.cesped > 0.0
		cesped.detalle = c.detalle
		cesped.radio = c.cesped if selva == null else (c.cesped as float) * 0.7
		_material_cesped.set_shader_parameter("lejos", cesped.radio)
	for m: ShaderMaterial in [_material_hierba, _material_cesped]:
		m.set_shader_parameter("nivel", c.viento if Ajustes.pasto_vivo else 0)
	_se_mueve = c.viento > 0 and Ajustes.pasto_vivo
	_se_aplasta = c.viento > 1
	ver_detalle_lejano(_con_lente)


var _se_mueve := true
var _se_aplasta := true

## Agachado o acostado aplastas el pasto que tienes encima.
func pisar(donde: Vector3, radio: float) -> void:
	if _se_aplasta:
		_material_cesped.set_shader_parameter("pisada", Vector4(donde.x, donde.y, donde.z, radio))
		_material_hierba.set_shader_parameter("pisada", Vector4(donde.x, donde.y, donde.z, radio))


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
	for m: ShaderMaterial in [_material_hierba, _material_cesped, Planta.material(), Planta.material(&"mata"), Planta.material(&"arbol")]:
		m.set_shader_parameter("viento", plano)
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
	if _material_roca != null:
		_material_roca.set_shader_parameter("mojado", cuanto)
	material_sombra().set_shader_parameter("fuerza", 0.34)
