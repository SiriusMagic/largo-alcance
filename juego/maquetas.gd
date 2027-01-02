class_name Maquetas
extends SubViewport
## Fotos de las cosas de la mochila: arma cada una en 3D por código y las retrata todas juntas, una sola vez.

const CELDA := 128            ## píxeles por celda
const COLUMNAS := 16

var _regiones := {}           ## id (o id + "_plegado") -> Rect2


func _ready() -> void:
	own_world_3d = true
	transparent_bg = true
	var filas := _acomodar()
	size = Vector2i(COLUMNAS, filas) * CELDA
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	msaa_3d = Viewport.MSAA_4X
	var camara := Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = filas
	camara.position = Vector3(COLUMNAS * 0.5, -filas * 0.5, 20)
	camara.far = 40.0
	add_child(camara)
	var mundo := WorldEnvironment.new()
	var a := Environment.new()
	a.background_mode = Environment.BG_CLEAR_COLOR
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color(0.80, 0.86, 0.95)
	a.ambient_light_energy = 0.95
	# Un cielo que solo se refleja: sin nada que reflejar, el acero pavonado sale negro sobre el fondo oscuro
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = Color(0.95, 0.97, 1.0)
	cielo.sky_horizon_color = Color(0.62, 0.66, 0.72)
	cielo.ground_horizon_color = Color(0.40, 0.42, 0.45)
	cielo.ground_bottom_color = Color(0.25, 0.25, 0.26)
	cielo.sky_energy_multiplier = 1.6
	a.sky = Sky.new()
	a.sky.sky_material = cielo
	a.sky.radiance_size = Sky.RADIANCE_SIZE_32
	a.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	mundo.environment = a
	add_child(mundo)
	for luz: Array in [[Vector3(-42, -35, 0), 1.35], [Vector3(-10, 120, 0), 0.5], [Vector3(-60, 170, 0), 0.7], [Vector3(20, 10, 0), 0.35]]:
		var sol := DirectionalLight3D.new()
		sol.rotation_degrees = luz[0]
		sol.light_energy = luz[1]
		add_child(sol)
	for pose: Array in _poses:
		_retratar(pose[0], pose[1], pose[2], pose[3])


var _poses: Array = []       ## [id, plegado, celda, medida]

## Acomoda cada maqueta en su recuadro, como en una bandeja: primero las altas. Devuelve cuántas filas ocupan.
func _acomodar() -> int:
	var todas: Array = []
	for id: StringName in Objeto.CATALOGO:
		var datos: Dictionary = Objeto.CATALOGO[id]
		todas.append([id, false, Vector2i(datos.w, datos.h)])
		if datos.has("plegado"):
			todas.append([id, true, datos.plegado])
		elif datos.get("ranura") == &"principal":
			todas.append([id, true, Vector2i(datos.w, datos.h)])   # el rifle con la mira puesta
	todas.sort_custom(func(a: Array, b: Array) -> bool: return a[2].y > b[2].y if a[2].y != b[2].y else a[2].x > b[2].x)
	var x := 0
	var y := 0
	var alto_fila := 0
	for t: Array in todas:
		var m: Vector2i = t[2]
		if x + m.x > COLUMNAS:
			x = 0
			y += alto_fila
			alto_fila = 0
		alto_fila = maxi(alto_fila, m.y)
		_poses.append([t[0], t[1], Vector2(x, y), Vector2(m)])
		_regiones[StringName(String(t[0]) + ("_plegado" if t[1] else ""))] = Rect2(Vector2(x, y) * CELDA, Vector2(m) * CELDA)
		x += m.x
	return y + alto_fila


## Una sola foto. Se llama al abrir la mochila por primera vez.
func retratar() -> void:
	render_target_update_mode = SubViewport.UPDATE_ONCE


## Qué foto le toca: doblado, o con la mira puesta si es un rifle que la tiene.
static func clave(o: Objeto) -> StringName:
	return StringName(String(o.id) + ("_plegado" if o.plegado or (o.mira != &"" and o.dato("ranura") == &"principal") else ""))


func region(o: Objeto) -> Rect2:
	return _regiones[clave(o)]


func region_de(id: StringName) -> Rect2:
	return _regiones[id]


func _retratar(id: StringName, plegado: bool, celda: Vector2, medida: Vector2) -> void:
	var base := Node3D.new()
	add_child(base)
	var giro := Node3D.new()
	base.add_child(giro)
	var vista: Vector3 = armar(id, plegado, giro)
	giro.rotation_degrees = vista
	# Lo encaja en su recuadro con un poco de aire
	var caja := AABB()
	var primera := true
	for malla: MeshInstance3D in giro.find_children("*", "MeshInstance3D", true, false):
		var lugar := malla.transform
		var padre := malla.get_parent() as Node3D
		while padre != giro:
			lugar = padre.transform * lugar
			padre = padre.get_parent() as Node3D
		lugar = Transform3D(giro.basis, Vector3.ZERO) * lugar
		var suya := lugar * malla.mesh.get_aabb()
		# El recuadro exacto, punto por punto, para que nada quede chico
		var exacta := AABB()
		var uno := true
		for s in malla.mesh.get_surface_count():
			for v: Vector3 in malla.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p := lugar * v
				exacta = AABB(p, Vector3.ZERO) if uno else exacta.expand(p)
				uno = false
		suya = exacta
		caja = suya if primera else caja.merge(suya)
		primera = false
	var factor := minf(medida.x * 0.84 / caja.size.x, (medida.y - 0.36) * 0.95 / caja.size.y)
	base.scale = Vector3.ONE * factor
	var centro := caja.get_center() * factor
	base.position = Vector3(celda.x + medida.x * 0.5 - centro.x, -(celda.y + 0.27 + (medida.y - 0.27) * 0.5) - centro.y, 0)


## Arma la cosa y devuelve desde qué ángulo se ve mejor.
static func armar(id: StringName, plegado: bool, en: Node3D) -> Vector3:
	var m := Molde.new()
	var negro := Colores.metal()
	var oliva := Colores.tela(Color("5c5a42"), 1.4)
	var correa := Colores.tela(Color("38372a"), 1.4)
	var acostado := Basis(Vector3.RIGHT, PI * 0.5)
	var angulo := Vector3(22, -28, 0)
	if Armeria.ARMAS.has(id) and Armeria.ARMAS[id].ranura != &"filo":
		var traje := Operador.TRAJE.duplicate()
		if not plegado:
			traje.merge({&"mira": &"", &"montura": &"", &"bipode": &"", &"boca": &""}, true)
		var arma := Armeria.modelo(id, traje)
		arma.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
		en.add_child(arma)
		return Vector3(4, -12 if Armeria.ARMAS[id].ranura == &"pistola" else 0, 0)
	if Armeria.ARMAS.has(id):
		var filo := Forja.filo(id)
		filo.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
		en.add_child(filo)
		return Vector3(8, -8, 0)
	if id in Miras.NUEVAS:
		return Miras.maqueta(id, en)
	var de_tienda: Variant = Armeria.maqueta(id, m)
	if de_tienda != null:
		m.en(en)
		return de_tienda
	match id:
		&"brujula":
			m.poner(Molde.tubo([[0, 0.9, 0.9], [0.06, 1.0, 1.0], [0.26, 1.0, 1.0], [0.30, 0.92, 0.92]], 2.0, 28), Colores.laton())
			m.poner(Molde.tubo([[0.30, 0.80, 0.80], [0.32, 0.78, 0.78]], 2.0, 28), Colores.liso(Color("e8e2cf")))
			m.poner(Molde.tubo([[0.33, 0.07, 0.62], [0.36, 0.02, 0.60]], 1.2, 8), Colores.liso(Color("a3271c")))
			for i in 12:
				m.poner(Molde.bloque(Vector3(0.03, 0.02, 0.14 if i % 3 == 0 else 0.07), 5.0), negro, Transform3D(Basis(Vector3.UP, TAU * i / 12.0), Basis(Vector3.UP, TAU * i / 12.0) * Vector3(0, 0.33, -0.68)))
			# Tapa abierta y argolla
			m.poner(Molde.tubo([[0, 0.95, 0.95, 0, -0.95], [0.07, 1.0, 1.0, 0, -0.95], [0.12, 0.96, 0.96, 0, -0.95]], 2.0, 28), Colores.laton(), Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0, 0.26, -0.98)))
			m.poner(Molde.tubo([[0, 0.17, 0.17], [0.06, 0.17, 0.17]], 2.0, 14), Colores.laton(), Transform3D(acostado, Vector3(0, 0.14, 1.12)))
			angulo = Vector3(48, -24, 6)
		&"pila", &"pila_aa":
			for i in 2:
				var t := Transform3D(Basis(Vector3.BACK, -0.75), Vector3(i * 0.62 - 0.3, -i * 0.42 + 0.2, 0))
				m.poner(Molde.tubo([[0.0, 0.25, 0.25], [0.03, 0.27, 0.27], [1.05, 0.27, 0.27]], 2.0, 20), Colores.liso(Color("23211f"), 0.35), t)
				m.poner(Molde.tubo([[1.05, 0.272, 0.272], [1.50, 0.272, 0.272], [1.53, 0.24, 0.24]], 2.0, 20), Colores.cobre() if id == &"pila" else Colores.laton(), t)
				m.poner(Molde.tubo([[1.53, 0.09, 0.09], [1.62, 0.08, 0.08]], 2.0, 14), Colores.liso(Color("c9ccd0"), 0.3), t)
			angulo = Vector3(16, -12, 0)
		&"barrita":
			m.poner(Molde.tubo([[-1.0, 0.36, 0.02], [-0.88, 0.36, 0.03], [-0.74, 0.32, 0.13], [0.74, 0.32, 0.13], [0.88, 0.36, 0.03], [1.0, 0.36, 0.02]], 3.0, 18), Colores.liso(Color("d9d4c8"), 0.4))
			m.poner(Molde.tubo([[-0.30, 0.325, 0.137], [0.42, 0.325, 0.137]], 3.0, 18), Colores.liso(Color("b5372a"), 0.45))
			m.poner(Molde.tubo([[-0.46, 0.325, 0.137], [-0.36, 0.325, 0.137]], 3.0, 18), Colores.liso(Color("c98d2e"), 0.45))
			angulo = Vector3(14, -28, -38)
		&"cargador":
			# Cajón recto de chapa, con la boca y la primera bala a la vista
			m.poner(Molde.bloque(Vector3(0.92, 1.80, 0.40), 9.0), Colores.liso(Color("33363a"), 0.5, 0.3))
			for c: float in [-0.26, 0.0, 0.26]:
				m.poner(Molde.bloque(Vector3(0.07, 1.45, 0.05), 5.0), Colores.liso(Color("1f2123"), 0.6, 0.3), Transform3D(Basis(), Vector3(c, -0.10, 0.20)))
			m.poner(Molde.bloque(Vector3(1.0, 0.14, 0.48), 8.0), negro, Transform3D(Basis(), Vector3(0, -0.94, 0)))
			m.poner(Molde.bloque(Vector3(0.94, 0.10, 0.42), 9.0), Colores.liso(Color("55585c"), 0.4, 0.5), Transform3D(Basis(), Vector3(0, 0.86, 0)))
			m.poner(Molde.bloque(Vector3(0.14, 0.12, 0.05), 5.0), Colores.liso(Color("6a6d70"), 0.4, 0.5), Transform3D(Basis(), Vector3(0.24, 0.62, 0.22)))
			var arriba := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.44, 0.98, 0))
			m.poner(Molde.tubo([[0, 0.10, 0.10], [0.52, 0.10, 0.10], [0.60, 0.06, 0.06]], 2.0, 14), Colores.laton(), arriba)
			m.poner(Molde.tubo([[0.60, 0.055, 0.055], [0.80, 0.035, 0.035], [0.92, 0.005, 0.005]], 2.0, 14), Colores.cobre(), arriba)
			angulo = Vector3(12, -26, 0)
		&"venda":
			m.poner(Molde.tubo([[-0.7, 0.40, 0.03], [-0.6, 0.40, 0.16], [0.6, 0.40, 0.16], [0.7, 0.40, 0.03]], 4.0, 18), Colores.liso(Color("cfc7b4"), 0.8))
			m.poner(Molde.bloque(Vector3(0.82, 0.34, 0.34), 5.0), Colores.liso(Color("a8483c"), 0.8))
			m.poner(Molde.bloque(Vector3(0.10, 0.26, 0.36), 6.0), Colores.liso(Color("efe9dc"), 0.8))
			m.poner(Molde.bloque(Vector3(0.26, 0.10, 0.36), 6.0), Colores.liso(Color("efe9dc"), 0.8))
			angulo = Vector3(20, -30, -32)
		&"torniquete":
			m.poner(Molde.tubo([[-0.16, 0.62, 0.46], [0.16, 0.62, 0.46]], 2.4, 28), Colores.tela(Color("7d2f27"), 1.4), Transform3D(acostado))
			m.poner(Molde.tubo([[-0.18, 0.50, 0.34], [0.18, 0.50, 0.34]], 2.4, 28), Colores.liso(Color("1a1b1c"), 0.9), Transform3D(acostado))
			m.poner(Molde.bloque(Vector3(0.60, 0.12, 0.40), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.50, 0)))
			var palo := Molde.barra(Vector3(-0.62, 0.64, 0.05), Vector3(0.62, 0.64, -0.05), 0.075, 0.075)
			m.poner(palo[0], negro, palo[1])
			angulo = Vector3(24, -36, -18)
		&"linterna":
			var t := Transform3D(Basis(Vector3.BACK, -1.05), Vector3(-0.7, -0.4, 0))
			m.poner(Molde.tubo([[0, 0.15, 0.15], [0.05, 0.17, 0.17], [1.05, 0.17, 0.17], [1.20, 0.27, 0.27], [1.55, 0.29, 0.29], [1.60, 0.26, 0.26]], 2.0, 22), Colores.polimero(), t)
			for k in 6:
				m.poner(Molde.tubo([[0, 0.18, 0.18], [0.05, 0.18, 0.18]], 2.0, 20), negro, t.translated_local(Vector3(0, 0.25 + k * 0.11, 0)))
			m.poner(Molde.tubo([[1.601, 0.22, 0.22], [1.61, 0.21, 0.21]], 2.0, 22), Colores.liso(Color("dfe9ee"), 0.1), t)
			angulo = Vector3(18, 26, 0)
		&"agua", &"agua_vacia", &"agua_sucia":
			for i in 2:
				var x := (i - 0.5) * 1.15
				if id != &"agua":
					# Una cinta: gris si está vacía, ocre si el agua es de charca
					m.poner(Molde.tubo([[0.05, 0.475, 0.262], [0.24, 0.475, 0.262]], 2.7, 24), Colores.liso(Color("9aa0a2") if id == &"agua_vacia" else Color("c98d2e"), 0.7), Transform3D(Basis(), Vector3(x, 0, 0)))
				m.poner(Molde.tubo([[-0.9, 0.36, 0.16], [-0.82, 0.46, 0.24], [0.42, 0.46, 0.25], [0.66, 0.36, 0.20], [0.76, 0.16, 0.14]], 2.7, 24), Colores.liso(Color("5b6140"), 0.75), Transform3D(Basis(), Vector3(x, 0, 0)))
				m.poner(Molde.tubo([[0.76, 0.13, 0.13], [0.82, 0.13, 0.13], [0.83, 0.19, 0.19], [1.04, 0.19, 0.19], [1.06, 0.16, 0.16]], 2.0, 18), Colores.liso(Color("33362a"), 0.6), Transform3D(Basis(), Vector3(x, 0, 0)))
				m.poner(Molde.tubo([[-0.12, 0.468, 0.255], [-0.06, 0.468, 0.255]], 2.7, 24), Colores.liso(Color("4c5136"), 0.8), Transform3D(Basis(), Vector3(x, 0, 0)))
			angulo = Vector3(10, -20, 0)
		&"racion":
			m.poner(Molde.tubo([[-1.0, 0.62, 0.02], [-0.90, 0.62, 0.03], [-0.70, 0.60, 0.20], [0.0, 0.60, 0.24], [0.70, 0.60, 0.18], [0.90, 0.62, 0.03], [1.0, 0.62, 0.02]], 3.0, 22), Colores.liso(Color("a78d65"), 0.65))
			m.poner(Molde.bloque(Vector3(0.82, 0.26, 0.50), 6.0), Colores.liso(Color("5b4a30"), 0.8), Transform3D(Basis(), Vector3(0, 0.26, 0)))
			for k in 3:
				m.poner(Molde.bloque(Vector3(0.62 - k * 0.12, 0.045, 0.50), 6.0), Colores.liso(Color("6e5a3c"), 0.8), Transform3D(Basis(), Vector3(0, -0.08 - k * 0.13, 0)))
			angulo = Vector3(8, -18, -3)
		&"botiquin", &"kit_medico":
			var tela := Colores.camuflaje(0.42) if id == &"botiquin" else Colores.tela(Color("33363a"), 1.4)
			m.poner(Molde.tubo([[-0.72, 1.06, 0.40], [-0.62, 1.14, 0.48], [0.50, 1.14, 0.48], [0.68, 1.02, 0.40]], 5.0, 28), tela)
			m.poner(Molde.tubo([[0.22, 1.155, 0.495], [0.27, 1.155, 0.495]], 5.0, 28), correa)
			m.poner(Molde.bloque(Vector3(0.95, 0.75, 0.16), 5.0), tela, Transform3D(Basis(), Vector3(0, -0.22, 0.48)))
			var asa := Molde.barra(Vector3(-0.35, 0.86, 0), Vector3(0.35, 0.86, 0), 0.05, 0.05)
			m.poner(asa[0], correa, asa[1])
			for x: float in [-0.35, 0.35]:
				m.poner(Molde.bloque(Vector3(0.09, 0.22, 0.09), 5.0), correa, Transform3D(Basis(), Vector3(x, 0.76, 0)))
			var cruz := Colores.liso(Color("eef2ea") if id == &"kit_medico" else Color("e9efe2"), 0.7)
			if id == &"botiquin":
				m.poner(Molde.tubo([[0, 0.25, 0.25], [0.02, 0.25, 0.25]], 2.0, 24), Colores.liso(Color("3d7a45"), 0.8), Transform3D(acostado, Vector3(0, -0.18, 0.565)))
			m.poner(Molde.bloque(Vector3(0.11, 0.36, 0.05), 6.0), cruz, Transform3D(Basis(), Vector3(0, -0.18, 0.59)))
			m.poner(Molde.bloque(Vector3(0.36, 0.11, 0.05), 6.0), cruz, Transform3D(Basis(), Vector3(0, -0.18, 0.59)))
			if id == &"kit_medico":
				m.poner(Molde.bloque(Vector3(0.26, 0.42, 0.05), 6.0), Colores.liso(Color("a2432c"), 0.8), Transform3D(Basis(), Vector3(0.72, -0.35, 0.49)))
			angulo = Vector3(14, -20, 0)
		&"mochila_simple", &"mochila_verde":
			var tela := Colores.tela(Color("7b6c4c"), 1.4) if id == &"mochila_simple" else Colores.tela(Color("4f5a3a"), 1.4)
			if plegado:
				_rollo(m, tela, correa, 1.35, 0.42)
				angulo = Vector3(28, -24, 0)
			else:
				m.poner(Molde.tubo([[-1.2, 0.72, 0.36], [-1.05, 0.84, 0.46], [0.75, 0.82, 0.44], [1.08, 0.66, 0.34], [1.2, 0.40, 0.20]], 4.0, 26), tela)
				m.poner(Molde.tubo([[-1.0, 0.56, 0.20, 0, 0.42], [-0.9, 0.62, 0.26, 0, 0.42], [-0.05, 0.62, 0.24, 0, 0.42], [0.05, 0.52, 0.16, 0, 0.42]], 4.5, 22), tela)
				m.poner(Molde.tubo([[0.10, 0.845, 0.462], [0.17, 0.845, 0.462]], 4.0, 26), correa)
				for x: float in [-0.34, 0.34]:
					m.poner(Molde.bloque(Vector3(0.11, 1.0, 0.06), 5.0), correa, Transform3D(Basis(), Vector3(x, -0.35, 0.69)))
				var asa := Molde.barra(Vector3(-0.2, 1.30, 0), Vector3(0.2, 1.30, 0), 0.045, 0.045)
				m.poner(asa[0], correa, asa[1])
				angulo = Vector3(10, -26, 0)
		&"abrigo":
			var tela := Colores.tela(Color("4a5a52"), 1.4)
			if plegado:
				_rollo(m, tela, correa, 1.0, 0.40)
				angulo = Vector3(28, -24, 0)
			else:
				m.poner(Molde.tubo([[-1.0, 0.70, 0.22], [-0.9, 0.74, 0.25], [0.5, 0.70, 0.24], [0.85, 0.55, 0.20], [1.0, 0.24, 0.16]], 3.2, 24), tela)
				for lado: float in [-1.0, 1.0]:
					var manga := Molde.barra(Vector3(lado * 0.60, 0.72, 0), Vector3(lado * 0.98, -0.55, 0.05), 0.22, 0.16, 14)
					m.poner(manga[0], tela, manga[1])
				m.poner(Molde.bloque(Vector3(0.05, 1.75, 0.03), 5.0), negro, Transform3D(Basis(), Vector3(0, -0.05, 0.25)))
				angulo = Vector3(8, -18, 0)
		&"recolector":
			_rollo(m, Colores.tela(Color("5a6b52"), 1.4), correa, 0.9, 0.30)
			for k in 3:
				var vara := Molde.barra(Vector3(-1.0, 0.36 + 0.05 * (k % 2), -0.10 + k * 0.10), Vector3(1.0, 0.36 + 0.05 * (k % 2), -0.10 + k * 0.10), 0.028, 0.028, 8)
				m.poner(vara[0], Colores.metal(), vara[1])
			m.poner(Molde.bloque(Vector3(0.52, 0.10, 0.44), 5.0), Colores.liso(Color(0.62, 0.74, 0.80), 0.35), Transform3D(Basis(), Vector3(0, -0.36, 0)))
			angulo = Vector3(24, -30, 0)
		&"saco_terrero":
			# Un atado de sacos doblados, con su cordel
			for k in 6:
				m.poner(Molde.bloque(Vector3(1.82 - 0.06 * (k % 2), 0.15, 1.02 + 0.05 * (k % 3)), 6.0), Colores.tela(Color("b39a68").darkened(0.05 * (k % 3)), 2.2), Transform3D(Basis(Vector3.UP, 0.035 * ((k * 2) % 5 - 2)), Vector3(0.02 * (k % 2), -0.40 + k * 0.155, 0)))
			for x: float in [-0.48, 0.48]:
				m.poner(Molde.bloque(Vector3(0.05, 1.00, 1.16), 6.0), Colores.tela(Color("6f5a35"), 1.2), Transform3D(Basis(), Vector3(x, -0.01, 0)))
			angulo = Vector3(26, -32, 0)
		&"manta_termica":
			_rollo(m, Colores.tela(Color("5d6656"), 1.4), correa, 1.0, 0.36)
			for lado: float in [-1.0, 1.0]:
				m.poner(Molde.tubo([[0.99, 0.30, 0.30], [1.03, 0.30, 0.30]], 2.0, 20), Colores.liso(Color("b9bfc4"), 0.28, 0.75), Transform3D(Basis(Vector3.BACK, lado * PI * 0.5), Vector3.ZERO))
			angulo = Vector3(24, -30, 0)
		&"manta":
			for k in 4:
				m.poner(Molde.bloque(Vector3(1.9 - 0.05 * (k % 2), 0.19, 1.1), 7.0), Colores.liso(Color("b9bfc4").darkened(0.06 * (k % 2)), 0.28, 0.75), Transform3D(Basis(Vector3.UP, 0.03 * (k - 1.5)), Vector3(0.02 * k, k * 0.17, 0)))
			m.poner(Molde.bloque(Vector3(0.16, 0.76, 1.16), 7.0), correa, Transform3D(Basis(), Vector3(-0.45, 0.26, 0)))
			angulo = Vector3(26, -32, 0)
		&"libreta":
			m.poner(Molde.bloque(Vector3(0.98, 1.30, 0.18), 16.0), Colores.liso(Color("6f4c33"), 0.75))
			m.poner(Molde.bloque(Vector3(0.94, 1.24, 0.13), 16.0), Colores.liso(Color("e3dac2"), 0.9), Transform3D(Basis(), Vector3(0.045, 0, 0)))
			m.poner(Molde.bloque(Vector3(0.07, 1.33, 0.21), 10.0), Colores.liso(Color("2b211a"), 0.8), Transform3D(Basis(), Vector3(0.28, 0, 0)))
			angulo = Vector3(18, -34, -10)
		&"llave_bodega", &"llave_cuartel", &"llave_taller":
			var bronce := Colores.laton() if id != &"llave_cuartel" else Colores.metal()
			for k in 14:
				var a := TAU * k / 14.0
				m.poner(Molde.bola(0.07, 0.07, 0.05), bronce, Transform3D(Basis(), Vector3(cos(a) * 0.24, 0.48 + sin(a) * 0.24, 0)))
			m.poner(Molde.bloque(Vector3(0.11, 0.92, 0.09), 6.0), bronce, Transform3D(Basis(), Vector3(0, -0.20, 0)))
			for k in 3:
				m.poner(Molde.bloque(Vector3([0.26, 0.18, 0.24][k], 0.08, 0.08), 5.0), bronce, Transform3D(Basis(), Vector3(0.13, -0.60 + k * 0.13, 0)))
			var tono: Color = {&"llave_bodega": Color("b5372a"), &"llave_cuartel": Color("3f5f74"), &"llave_taller": Color("5d6b3a")}[id]
			m.poner(Molde.bloque(Vector3(0.30, 0.42, 0.05), 8.0), Colores.tela(tono), Transform3D(Basis(Vector3.BACK, 0.35), Vector3(-0.34, 0.12, 0.05)))
			angulo = Vector3(12, -22, -18)
		&"kit_limpieza":
			m.poner(Molde.tubo([[0, 0.24, 0.24], [0.62, 0.24, 0.24], [0.72, 0.10, 0.10], [0.92, 0.08, 0.08], [1.1, 0.02, 0.02]], 2.0, 16), Colores.liso(Color("d3cdbb"), 0.5), Transform3D(Basis(), Vector3(1.05, -0.45, 0)))
			m.poner(Molde.tubo([[0.18, 0.245, 0.245], [0.46, 0.245, 0.245]], 2.0, 16), Colores.liso(Color("9c4028"), 0.6), Transform3D(Basis(), Vector3(1.05, -0.45, 0)))
			for k in 3:
				var vara := Molde.barra(Vector3(-1.4, 0.34 - k * 0.34, 0.1 * k), Vector3(0.62, 0.10 - k * 0.26, 0.1 * k), 0.035, 0.035)
				m.poner(vara[0], Colores.laton(), vara[1])
				var cepillo := Molde.barra(Vector3(0.15, 0.156 - k * 0.27, 0.1 * k), Vector3(0.62, 0.10 - k * 0.26, 0.1 * k), 0.11, 0.09)
				m.poner(cepillo[0], [Colores.cobre(), Colores.tela(Color("2c2a26"), 9.0), Colores.tela(Color("cfc6ae"), 9.0)][k], cepillo[1])
			angulo = Vector3(14, -14, 0)
		&"bengala":
			m.poner(Molde.tubo([[-0.95, 0.27, 0.27], [-0.90, 0.30, 0.30], [0.62, 0.30, 0.30], [0.66, 0.27, 0.27]], 2.0, 22), Colores.liso(Color("b5372a"), 0.55))
			m.poner(Molde.tubo([[-0.95, 0.315, 0.315], [-0.62, 0.315, 0.315]], 2.0, 22), Colores.metal())
			m.poner(Molde.tubo([[0.64, 0.31, 0.31], [0.88, 0.31, 0.31], [0.96, 0.24, 0.24]], 2.0, 22), Colores.liso(Color("e3dac2"), 0.6))
			for y: float in [-0.30, 0.20]:
				m.poner(Molde.tubo([[y, 0.306, 0.306], [y + 0.09, 0.306, 0.306]], 2.0, 22), Colores.liso(Color("e3dac2"), 0.7))
			angulo = Vector3(16, -24, -24)
		&"estuche_optica", &"caja_herramientas":
			# Dos valijas propias: la de las ópticas es negra y acolchada; la de herramientas, de chapa roja con bandeja
			var optica := id == &"estuche_optica"
			var piel := Colores.liso(Color("2b2f33"), 0.7) if optica else Colores.liso(Color("8c3324"), 0.45, 0.35)
			m.poner(Molde.bloque(Vector3(2.0, 0.62, 1.35), 7.0), piel, Transform3D(Basis(), Vector3(0, -0.34, 0)))
			m.poner(Molde.bloque(Vector3(2.0, 0.30, 1.35), 7.0), piel, Transform3D(Basis(), Vector3(0, 0.16, 0)))
			m.poner(Molde.bloque(Vector3(2.04, 0.05, 1.39), 6.0), negro)
			for x: float in [-0.62, 0.62]:
				m.poner(Molde.bloque(Vector3(0.20, 0.26, 0.08), 5.0), Colores.liso(Color("c9ccd0"), 0.3, 0.7), Transform3D(Basis(), Vector3(x, 0.0, 0.70)))
			for k in 5:
				m.poner(Molde.bloque(Vector3(0.07, 0.5, 0.04), 5.0), negro, Transform3D(Basis(), Vector3(-0.36 + k * 0.18, -0.34, 0.68)))
			var asa := Molde.barra(Vector3(-0.42, 0.46, 0), Vector3(0.42, 0.46, 0), 0.07, 0.07)
			m.poner(asa[0], negro, asa[1])
			for x: float in [-0.42, 0.42]:
				var pie := Molde.barra(Vector3(x, 0.28, 0), Vector3(x, 0.47, 0), 0.06, 0.06)
				m.poner(pie[0], negro, pie[1])
			if optica:
				m.poner(Molde.tubo([[0, 0.30, 0.30], [0.05, 0.30, 0.30]], 2.0, 24), Colores.liso(Color("c98d2e"), 0.5), Transform3D(Basis(), Vector3(0.0, 0.30, 0.42)))
				m.poner(Molde.tubo([[0.05, 0.21, 0.21], [0.06, 0.21, 0.21]], 2.0, 24), Colores.liso(Color("1b2a33"), 0.1, 0.4), Transform3D(Basis(), Vector3(0.0, 0.30, 0.42)))
			else:
				m.poner(Molde.bloque(Vector3(0.70, 0.16, 0.03), 5.0), Colores.liso(Color("e3dac2"), 0.7), Transform3D(Basis(), Vector3(0, 0.17, 0.69)))
			angulo = Vector3(24, -26, 0)
		&"casco", &"casco_ligero", &"casco_pesado", &"gorra", &"boonie", &"auricular", &"buff", &"auricular_basico", &"auricular_pro", &"orejeras", &"mascara_gas", &"mascara_gas_doble", &"mascara_visor":
			_de_operador(id, en)
			return Vector3(-8, 142, 0)
		&"chaleco", &"chaleco_ligero", &"chaleco_pesado", &"pechera_cuatro", &"pechera_alforjas", &"blindado_oculto", &"blindado_liso", &"blindado_asalto", &"porta_minimo", &"porta_cuatro", &"blindado_mangas", &"blindado_completo", &"blindado_explosivos":
			_de_operador(id, en)
			return Vector3(-5, 158, 0)
		&"radio":
			m.poner(Molde.bloque(Vector3(0.62, 1.25, 0.36), 8.0), Colores.polimero(), Transform3D(Basis(), Vector3(0, -0.2, 0)))
			var antena := Molde.barra(Vector3(-0.18, 0.4, 0), Vector3(-0.18, 1.35, 0), 0.055, 0.035)
			m.poner(antena[0], negro, antena[1])
			m.poner(Molde.tubo([[0.42, 0.09, 0.09], [0.60, 0.08, 0.08]], 2.0, 14), negro, Transform3D(Basis(), Vector3(0.14, 0, 0)))
			m.poner(Molde.bloque(Vector3(0.42, 0.24, 0.38), 8.0), Colores.liso(Color("6e8a66"), 0.3), Transform3D(Basis(), Vector3(0, 0.12, 0)))
			for k in 4:
				m.poner(Molde.bloque(Vector3(0.40, 0.03, 0.375), 6.0), negro, Transform3D(Basis(), Vector3(0, -0.30 - k * 0.10, 0)))
			angulo = Vector3(10, -26, 0)
	m.en(en)
	return angulo


static func _rollo(m: Molde, tela: Material, correa: Material, medio: float, r: float) -> void:
	var tumbado := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(medio, 0, 0))
	m.poner(Molde.tubo([[0, r * 0.88, r * 0.88], [0.06, r, r], [medio * 2 - 0.06, r, r], [medio * 2, r * 0.88, r * 0.88]], 2.0, 26), tela, tumbado)
	for k in 3:
		m.poner(Molde.tubo([[-0.02, r * (0.72 - k * 0.22), r * (0.72 - k * 0.22)], [0.0, r * (0.74 - k * 0.22), r * (0.74 - k * 0.22)]], 2.0, 22), correa if k % 2 == 0 else tela, tumbado)
	for x: float in [-0.5, 0.5]:
		m.poner(Molde.tubo([[-0.07, r * 1.05, r * 1.05], [0.07, r * 1.05, r * 1.05]], 2.0, 26), correa, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x * medio, 0, 0)))


## Una prenda sola, sacada del mismo operador que se ve en el valle.
static func _de_operador(id: StringName, en: Node3D) -> void:
	var o := Operador.new()
	var solo := Operador.TRAJE.duplicate()
	o.traje = solo
	var m := Molde.new()
	match id:
		&"casco", &"casco_ligero", &"casco_pesado":
			o._casco(m, id)
		&"gorra", &"boonie":
			solo[&"cabeza"] = id
			o._sombrero(m)
		&"mascara_gas", &"mascara_gas_doble", &"mascara_visor":
			Funda.mascara(m, id, Transform3D(Basis.from_scale(Vector3.ONE * 1.10), Vector3(0, 1.625, 0) + Operador.EN_LA_CABEZA).affine_inverse(), 0.0, false, true)
		&"orejeras":
			Prendas.auriculares(m, id)
		&"auricular", &"auricular_basico", &"auricular_pro":
			Prendas.auriculares(m, id)
			var arco: Vector3
			for k in 13:
				var a := PI * k / 12.0
				var p := Vector3(cos(a) * 0.118, 0.115 + sin(a) * 0.115, 0.018)
				if k > 0:
					var b := Molde.barra(arco, p, 0.009, 0.009, 8)
					m.poner(b[0], Colores.metal(), b[1])
				arco = p
		&"buff":
			o._buff(m)
		&"chaleco", &"chaleco_ligero", &"chaleco_pesado", &"pechera_cuatro", &"pechera_alforjas", &"blindado_oculto", &"blindado_liso", &"blindado_asalto", &"porta_minimo", &"porta_cuatro", &"blindado_mangas", &"blindado_completo", &"blindado_explosivos":
			solo[&"portaplacas"] = id
			solo[&"chaleco"] = {&"porta_cuatro": &"coyote", &"blindado_completo": &"carbon", &"blindado_explosivos": &"carbon", &"porta_minimo": &"carbon"}.get(id, solo.get(&"chaleco", &"oliva"))
			o._chaleco(m)
	m.en(en)
	for suelto: Node in [o._cuerpo, o._brazos, o._cuello, o._aparato, o]:
		suelto.free()
