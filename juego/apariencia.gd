class_name Apariencia
extends RefCounted
## La personalización de tus armas favoritas: camuflaje, amuleto, cuatro calcomanías, retícula y largo del cañón.
## Es solo aspecto, menos el cañón. Los dibujos son propios (herramientas/hornear_apariencia.py) y no se compran: elegir es gratis.

## id -> [nombre, descripción, aspereza, metal, escala, brilla]
const CAMUFLAJES := {
	&"curvas": ["Curvas de nivel", "Las líneas de un mapa de montaña, en dorado sobre morado", 0.42, 0.25, 4.2, 0.0],
	&"curvas_arena": ["Vetas de arena", "Curvas de nivel en tonos de duna", 0.72, 0.0, 4.2, 0.0],
	&"monte": ["Monte cerrado", "Manchas verdes y pardas para el follaje", 0.86, 0.0, 4.0, 0.0],
	&"desierto": ["Tierra seca", "Manchas de arena y roca", 0.86, 0.0, 4.0, 0.0],
	&"nevado": ["Nieve sucia", "Blanco con sombras grises, para el paso helado", 0.82, 0.0, 4.0, 0.0],
	&"pixel_gris": ["Ceniza pixelada", "Bloques grises de tamaño pequeño", 0.80, 0.0, 5.0, 0.0],
	&"pixel_mar": ["Mar pixelado", "Bloques azules, del fondo a la espuma", 0.72, 0.0, 5.0, 0.0],
	&"tigre": ["Tigre", "Rayas negras rotas sobre naranja quemado", 0.62, 0.0, 4.2, 0.0],
	&"tigre_verde": ["Tigre de selva", "Rayas negras sobre verde", 0.84, 0.0, 4.2, 0.0],
	&"carbono": ["Fibra de carbono", "Tejido negro con brillo suave", 0.34, 0.35, 12.0, 0.0],
	&"escamas": ["Escamas", "Escamas verdes que brillan con la luz", 0.30, 0.45, 10.0, 0.0],
	&"oxido": ["Óxido", "Como si llevara años en el río", 0.90, 0.15, 4.0, 0.0],
	&"dorado": ["Latón cepillado", "Metal dorado con marcas de lija", 0.32, 0.85, 3.4, 0.0],
	&"noche_estrellada": ["Noche del valle", "El cielo de una guardia larga", 0.45, 0.15, 3.0, 0.0],
	&"brasas": ["Brasas", "Grietas que se ven encendidas en lo oscuro", 0.75, 0.0, 3.6, 1.1]}

## id -> [nombre, descripción, icono de Iconos]
const AMULETOS := {
	&"bala": ["Primera bala", "La vaina de tu primer blanco lejano", "bala"],
	&"placas": ["Placas de identidad", "Dos chapas con tu grupo sanguíneo", "placa"],
	&"estrella": ["Estrella del valle", "Cinco puntas de latón", "estrella"],
	&"granada": ["Granada de juguete", "No estalla. En serio", "granada"],
	&"brujula": ["Brújula de bolsillo", "Siempre marca a la base", "brujula"],
	&"llave": ["Llave vieja", "Nadie recuerda qué puerta abre", "llave"],
	&"copo": ["Copo de hielo", "Recuerdo del paso helado", "copo"],
	&"dado": ["Dado rojo", "Siempre cae en seis", "caja"],
	&"cumbre": ["Cumbre", "Un pico nevado tallado en piedra", "cumbres"],
	&"pluma": ["Pluma roja", "De ala, como el nombre del equipo", "hoja"]}

## id -> [nombre, descripción]
const RETICULAS := {
	&"punto": ["Punto", "Un punto fino y nada más"],
	&"aro": ["Aro y punto", "Un aro para encontrar rápido el centro"],
	&"cruz": ["Cruz abierta", "Cuatro trazos cortos sin tapar el centro"],
	&"galon": ["Galón", "Una punta hacia arriba"],
	&"te": ["Te", "Lados y pie: el alto queda limpio"],
	&"esquinas": ["Esquinas", "Cuatro esquinas alrededor del blanco"],
	&"triangulo": ["Triángulo", "Vacío por dentro, con un punto"],
	&"doble": ["Aro doble", "Dos aros partidos"]}
const COLORES := {&"rojo": Color("ff5a3c"), &"verde": Color("6dff7a"), &"ambar": Color("ffc24a"), &"cian": Color("5fe0ff"), &"blanco": Color("ffffff"), &"rosa": Color("ff7ad0")}

const CALCOS := {
	&"alas_rojas": "Alas rojas", &"estrella": "Estrella", &"rayo": "Rayo", &"craneo": "Cráneo", &"cumbre": "Cumbre", &"diana": "Diana",
	&"tres_balas": "Tres balas", &"huella": "Huella", &"rosa_vientos": "Rosa de los vientos", &"galones": "Galones", &"hoja": "Hoja", &"franja": "Franja"}
const HUECOS := 4

## largo -> [nombre, a favor, en contra]
const CANONES := {
	&"canon_corto": ["Cañón corto", ["Apuntas 15 % más rápido", "Pesa 0,3 kg menos"], ["Abre 20 % más el tiro", "Salta 10 % más", "Alcanza 18 % menos"]],
	&"canon_normal": ["Cañón de fábrica", [], []],
	&"canon_largo": ["Cañón largo", ["Alcanza 18 % más", "Abre 18 % menos el tiro", "Salta 8 % menos"], ["Pesa 0,6 kg más", "Apuntas 18 % más lento"]]}
const LARGOS := {&"canon_corto": -1, &"canon_normal": 0, &"canon_largo": 1}
const KILOS := {-1: -0.3, 0: 0.0, 1: 0.6}
const ESTIRA := {-1: 0.70, 0: 1.0, 1: 1.30}

static var _materiales := {}
static var _sitios := {}                     ## arma -> dónde van las calcomanías


## Lo que lleva esa arma, para vestir su modelo. Vacío si está como de fábrica.
static func de(o: Objeto) -> Dictionary:
	if o == null:
		return {}
	return {"camo": o.camo, "amuleto": o.amuleto, "calcos": o.calcos, "largo": o.largo, "reticula": o.reticula}


## Los números del arma con su cañón.
static func con_canon(datos: Dictionary, largo: int) -> Dictionary:
	if largo == 0:
		return datos
	var d := datos.duplicate()
	# En los rifles de precisión solo cambia cuánto saltan; en las demás, también cuánto abren y hasta dónde llegan
	if not d.has("abre"):
		d["salto"] = (d.get("salto", 0.0) as float) * (1.20 if largo < 0 else 0.80)
	else:
		d["salto"] = (d.get("salto", 0.0) as float) * (1.10 if largo < 0 else 0.92)
		d["abre"] = (d.abre as float) * (1.20 if largo < 0 else 0.82)
	if d.has("alcance"):
		d["alcance"] = (d.alcance as float) * (0.82 if largo < 0 else 1.18)
	return d


## Lo que gana y lo que pierde un arma con ese cañón.
static func ventajas(id: StringName, cual: StringName) -> String:
	var k: Array = CANONES[cual]
	if cual == &"canon_normal":
		return "El que trae"
	if not Armeria.ARMAS[id].has("abre"):
		return "Apuntas 15 % más rápido, Pesa 0,3 kg menos, Salta 20 % más" if cual == &"canon_corto" else "Salta 20 % menos, Pesa 0,6 kg más, Apuntas 18 % más lento"
	return ", ".join(k[1] + k[2])


static func rapidez_al_apuntar(largo: int) -> float:
	return [1.15, 1.0, 0.82][largo + 1]


# --- El modelo -----------------------------------------------------------------------------

## Un dibujo, guardado: si no se guarda, se pierde antes de pintarse.
static func dibujo(ruta: String) -> Texture2D:
	if not _materiales.has(ruta):
		_materiales[ruta] = load(ruta)
	return _materiales[ruta]


static func material(camo: StringName, horneado: bool) -> ShaderMaterial:
	var clave := [camo, horneado]
	if not _materiales.has(clave):
		var d: Array = CAMUFLAJES[camo]
		var m := ShaderMaterial.new()
		m.shader = load("res://juego/camo.gdshader")
		m.set_shader_parameter("dibujo", load("res://mundo/camos/%s.png" % camo))
		m.set_shader_parameter("aspereza", d[2])
		m.set_shader_parameter("metal", d[3])
		m.set_shader_parameter("escala", d[4])
		m.set_shader_parameter("brilla", d[5])
		m.set_shader_parameter("horneado", 1.0 if horneado else 0.0)
		m.set_shader_parameter("a_lo_largo_y", not horneado)
		_materiales[clave] = m
	return _materiales[clave]


## Pinta, alarga y adorna un arma ya armada. `nodo` tiene sus piezas a lo largo de Y, con la boca hacia abajo.
static func vestir(nodo: Node3D, id: StringName, como: Dictionary) -> void:
	if como.is_empty():
		return
	var largo: int = como.get("largo", 0)
	if largo != 0:
		_estirar(nodo, id, largo)
	var camo: StringName = como.get("camo", &"")
	if CAMUFLAJES.has(camo):
		for p in nodo.get_children():
			_pintar(p as MeshInstance3D, camo)
	var calcos: Array = como.get("calcos", [])
	if calcos.any(func(c: StringName) -> bool: return CALCOS.has(c)):
		_pegar(nodo, id, calcos)
	if AMULETOS.has(como.get("amuleto", &"")):
		var cuelga := colgante(como.amuleto)
		cuelga.position = _de_donde_cuelga(nodo, id)
		nodo.add_child(cuelga)


static func _pintar(pieza: MeshInstance3D, camo: StringName) -> void:
	if pieza == null:
		return
	var suelto := pieza.material_override as StandardMaterial3D
	if suelto != null:
		if suelto.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not Colores.es_metal(suelto) and suelto != Colores.laton() and not suelto.emission_enabled:
			pieza.material_override = material(camo, false)
		return
	for k in pieza.mesh.get_surface_count():
		var m := pieza.get_surface_override_material(k) as ShaderMaterial
		if m != null and m.shader.resource_path.ends_with("duro.gdshader") and (m.get_shader_parameter("pintado") as float) > 0.5:
			pieza.set_surface_override_material(k, material(camo, true))


## Estira o recoge lo que va de la mitad del cañón para adelante. En los rifles, el cañón y lo que lleva en la punta.
static func _estirar(nodo: Node3D, id: StringName, largo: int) -> void:
	var boca := EnMano.boca_de(id)
	var k: float = ESTIRA[largo]
	var desde := boca * 0.55
	if Armeria.FORMAS.has(id):
		for p: Node3D in nodo.get_children():
			if p.name == &"canon":
				p.transform = Transform3D(Basis.from_scale(Vector3(1, k, 1)), Vector3(0, desde * (1.0 - k), 0)) * p.transform
			elif p.name in [&"supresor", &"freno"]:
				p.position.y += (boca - desde) * (k - 1.0)
		return
	for p in nodo.get_children():
		var pieza := p as MeshInstance3D
		if pieza == null or pieza.has_meta(&"de_mira") or pieza.name == &"vidrio" or pieza.mesh.get_aabb().position.y > desde - 0.01:
			continue
		var nueva := ArrayMesh.new()
		for s in pieza.mesh.get_surface_count():
			var a := pieza.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size():
				if v[i].y < desde:
					v[i].y = desde + (v[i].y - desde) * k
			a[Mesh.ARRAY_VERTEX] = v
			nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		pieza.mesh = nueva


## Dónde termina el cañón con ese largo.
static func boca(id: StringName, largo: int, con_supresor := false) -> float:
	var b := EnMano.boca_de(id)
	return b * 0.55 + b * 0.45 * (ESTIRA[largo] as float) + EnMano.boca_de(id, con_supresor) - b


## Cuatro sitios a cada lado: sobre el cajón, el guardamanos, la culata y el cargador. Se mide la chapa para que queden pegadas.
static func _lugares(nodo: Node3D, id: StringName) -> Array:
	if _sitios.has(id):
		return _sitios[id]
	var todas := PackedVector3Array()
	for p in nodo.get_children():
		var pieza := p as MeshInstance3D
		if pieza == null or pieza.has_meta(&"de_mira") or pieza.name == &"vidrio" or pieza.name in [&"canon", &"supresor", &"freno", &"bipode", &"bipode_abierto", &"mira_525", &"mira_636", &"mira_110"]:
			continue
		todas.append_array(pieza.transform * pieza.mesh.get_faces())
	var desde := INF
	var hasta := -INF
	for v in todas:
		desde = minf(desde, v.y)
		hasta = maxf(hasta, v.y)
	var lista: Array = []
	var corta: bool = Armeria.ARMAS[id].ranura == &"pistola"
	for parte: float in ([0.30, 0.48, 0.66, 0.82] if corta else [0.66, 0.52, 0.36, 0.86]):
		var y := lerpf(desde, hasta, parte)
		# Solo la chapa del costado izquierdo que pasa por ahí
		var cerca := PackedVector3Array()
		for i in range(0, todas.size(), 3):
			var a := todas[i]
			var b := todas[i + 1]
			var c := todas[i + 2]
			if (a.x > 0.001 or b.x > 0.001 or c.x > 0.001) and minf(a.y, minf(b.y, c.y)) < y + 0.013 and maxf(a.y, maxf(b.y, c.y)) > y - 0.013:
				cerca.append(a)
				cerca.append(b)
				cerca.append(c)
		var sitio := Vector3.INF
		var gana := 0.0
		# De las alturas posibles, la que tenga chapa más ancha y pareja
		for z: float in ([0.02, 0.0, -0.02, -0.05] if corta else [0.012, -0.004, -0.02, 0.028, -0.04]):
			var x := 0.0
			var hay := 0
			for punto: Vector2 in [Vector2.ZERO, Vector2(0.012, 0.010), Vector2(-0.012, 0.010), Vector2(0.012, -0.010), Vector2(-0.012, -0.010)]:
				var toca := _chapa(cerca, y + punto.x, z + punto.y)
				if toca > 0.0:
					hay += 1
					x = maxf(x, toca)
			if hay >= 3 and hay + x * 10.0 > gana:
				gana = hay + x * 10.0
				sitio = Vector3(x, y, z)
		lista.append(sitio)
	_sitios[id] = lista
	return lista


## Qué tan afuera llega la chapa en ese punto, mirando desde el costado izquierdo.
static func _chapa(de: PackedVector3Array, y: float, z: float) -> float:
	var x := 0.0
	for i in range(0, de.size(), 3):
		var toca: Variant = Geometry3D.ray_intersects_triangle(Vector3(1, y, z), Vector3.LEFT, de[i], de[i + 1], de[i + 2])
		if toca != null:
			x = maxf(x, (toca as Vector3).x)
	return x


static func _pegar(nodo: Node3D, id: StringName, calcos: Array) -> void:
	var lugares := _lugares(nodo, id)
	var lado := 0.046 if Armeria.ARMAS[id].ranura != &"pistola" else 0.022
	for i in mini(calcos.size(), HUECOS):
		if not CALCOS.has(calcos[i]) or lugares[i] == Vector3.INF:
			continue
		var clave := ["calco", calcos[i]]
		if not _materiales.has(clave):
			var m := StandardMaterial3D.new()
			m.albedo_texture = load("res://mundo/calcos/%s.png" % calcos[i])
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.45
			m.roughness = 0.75
			m.disable_fog = true
			_materiales[clave] = m
		for s: float in [1.0, -1.0]:
			var q := MeshInstance3D.new()
			var cuadro := QuadMesh.new()
			cuadro.size = Vector2.ONE * lado
			q.mesh = cuadro
			q.material_override = _materiales[clave]
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var p: Vector3 = lugares[i]
			# Derecha hacia la culata si se mira desde la izquierda: la calcomanía siempre se lee al derecho
			q.transform = Transform3D(Basis(Vector3(0, s, 0), Vector3(0, 0, 1), Vector3(s, 0, 0)), Vector3(s * (p.x + 0.0012), p.y, p.z))
			nodo.add_child(q)


static func _de_donde_cuelga(nodo: Node3D, id: StringName) -> Vector3:
	var p: Vector3 = _lugares(nodo, id)[0]
	if p == Vector3.INF:
		return Vector3(0.022, 0.12, -0.01)
	return Vector3(p.x + 0.003, p.y - (0.012 if Armeria.ARMAS[id].ranura == &"pistola" else 0.045), p.z - 0.008)


## La argolla, la cadenita y el dije. Cuelga hacia -Z, que en el arma es hacia abajo.
static func colgante(cual: StringName) -> Node3D:
	var nodo := Node3D.new()
	nodo.name = "amuleto"
	var m := Molde.new()
	var acero := Colores.liso(Color("a9adb0"), 0.35, 0.6)
	m.poner(Molde.tubo([[0.0, 0.0055, 0.0055], [0.004, 0.0055, 0.0055]], 2.0, 14), acero, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3.ZERO))
	for k in 5:
		var eslabon := Transform3D(Basis(Vector3.BACK, (k % 2) * PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.004, 0, -0.004 - k * 0.0052))
		m.poner(Molde.tubo([[-0.0028, 0.0011, 0.0011], [0.0028, 0.0011, 0.0011]], 2.0, 6), acero, eslabon)
	_dije(m, cual, Transform3D(Basis(), Vector3(0.004, 0, -0.030)))
	m.en(nodo)
	return nodo


static func _dije(m: Molde, cual: StringName, t: Transform3D) -> void:
	# De pie: el largo del dije va en -Z
	var cae := t * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -0.034))
	match cual:
		&"bala":
			m.poner(Molde.tubo([[-0.034, 0.0050, 0.0050], [-0.032, 0.0056, 0.0056], [-0.010, 0.0054, 0.0054], [-0.007, 0.0040, 0.0040]], 2.0, 14), Colores.laton(), cae)
			m.poner(Molde.tubo([[-0.007, 0.0038, 0.0038], [0.000, 0.0030, 0.0030], [0.006, 0.0006, 0.0006]], 2.0, 14), Colores.liso(Color("a5562f"), 0.35, 0.5), cae)
		&"placas":
			for k in 2:
				m.poner(Molde.bloque(Vector3(0.0016, 0.013, 0.024), 5.0), Colores.liso(Color("b9bdc0") if k == 0 else Color("8f9497"), 0.3, 0.6), t * Transform3D(Basis(Vector3.RIGHT, 0.22 * (k * 2 - 1)), Vector3(0.0022 * k, 0.004 * (k * 2 - 1), -0.014)))
		&"estrella":
			var oro := Colores.liso(Color("d3a03a"), 0.32, 0.6)
			for k in 5:
				var g := TAU * k / 5.0
				var punta := Molde.barra(Vector3(0, 0, -0.013), Vector3(0, sin(g) * 0.014, -0.013 + cos(g) * 0.014), 0.0045, 0.0008, 5)
				m.poner(punta[0], oro, t * (punta[1] as Transform3D))
			m.poner(Molde.bola(0.0032, 0.0060, 0.0060), oro, t * Transform3D(Basis(), Vector3(0, 0, -0.013)))
		&"granada":
			var g2 := Colores.liso(Color("4e5b34"), 0.6)
			m.poner(Molde.bola(0.0075, 0.0075, 0.0100), g2, t * Transform3D(Basis(), Vector3(0, 0, -0.017)))
			m.poner(Molde.bloque(Vector3(0.006, 0.006, 0.006), 4.0), Colores.liso(Color("c9a43a"), 0.4, 0.4), t * Transform3D(Basis(), Vector3(0, 0, -0.005)))
		&"brujula":
			m.poner(Molde.tubo([[-0.0025, 0.012, 0.012], [0.0025, 0.012, 0.012]], 2.0, 20), Colores.laton(), t * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0, -0.013)))
			m.poner(Molde.tubo([[-0.0030, 0.0098, 0.0098], [0.0030, 0.0098, 0.0098]], 2.0, 20), Colores.liso(Color("ece4cc"), 0.5), t * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0, -0.013)))
			for s: float in [-1.0, 1.0]:
				var aguja := Molde.barra(Vector3(0.0034, 0, -0.013), Vector3(0.0034, s * 0.004, -0.013 + s * 0.0075), 0.0014, 0.0004, 4)
				m.poner(aguja[0], Colores.liso(Color("b0302a") if s > 0 else Color("2b3440"), 0.4), t * (aguja[1] as Transform3D))
		&"llave":
			var h := Colores.liso(Color("8d6a3a"), 0.45, 0.5)
			m.poner(Molde.tubo([[-0.0012, 0.0070, 0.0070], [0.0012, 0.0070, 0.0070]], 2.0, 16), h, t * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0, -0.007)))
			m.poner(Molde.bloque(Vector3(0.0024, 0.0030, 0.022), 4.0), h, t * Transform3D(Basis(), Vector3(0, 0, -0.024)))
			for z: float in [-0.028, -0.033]:
				m.poner(Molde.bloque(Vector3(0.0022, 0.0070, 0.0028), 4.0), h, t * Transform3D(Basis(), Vector3(0, 0.0045, z)))
		&"copo":
			var hielo := Colores.liso(Color("bfe4f2"), 0.12, 0.1)
			for k in 3:
				var g3 := PI * k / 3.0
				var v := Vector3(0, sin(g3), cos(g3)) * 0.013
				var b := Molde.barra(Vector3(0, 0, -0.014) - v, Vector3(0, 0, -0.014) + v, 0.0016, 0.0016, 6)
				m.poner(b[0], hielo, t * (b[1] as Transform3D))
				for s: float in [-1.0, 1.0]:
					for giro: float in [-0.8, 0.8]:
						var de := Vector3(0, 0, -0.014) + v * s * 0.6
						var r := Molde.barra(de, de + v.rotated(Vector3.RIGHT, giro) * s * 0.42, 0.0012, 0.0010, 5)
						m.poner(r[0], hielo, t * (r[1] as Transform3D))
		&"dado":
			m.poner(Molde.bloque(Vector3(0.016, 0.016, 0.016), 7.0), Colores.liso(Color("a8231f"), 0.25), t * Transform3D(Basis(), Vector3(0, 0, -0.010)))
			for y: float in [-0.004, 0.004]:
				for z: float in [-0.0050, 0.0, 0.0050]:
					for s: float in [-1.0, 1.0]:
						m.poner(Molde.bola(0.0004, 0.0013, 0.0013), Colores.liso(Color("f2efe6"), 0.4), t * Transform3D(Basis(), Vector3(s * 0.0080, y, -0.010 + z)))
		&"cumbre":
			m.poner(Molde.tubo([[0.0, 0.012, 0.0075], [0.018, 0.0008, 0.0008]], 1.6, 7), Colores.liso(Color("58616a"), 0.8), t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, -0.024)))
			m.poner(Molde.tubo([[0.011, 0.0052, 0.0034], [0.0185, 0.0006, 0.0006]], 1.6, 7), Colores.liso(Color("eef2f4"), 0.7), t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, -0.024)))
		&"pluma":
			var roja := Colores.liso(Color("b8322a"), 0.75)
			m.poner(Molde.tubo([[0.0, 0.0010, 0.0010], [0.010, 0.0052, 0.0007], [0.026, 0.0044, 0.0007], [0.036, 0.0005, 0.0005]], 2.0, 12), roja, t * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
			var cano := Molde.barra(Vector3(0.0008, 0, 0), Vector3(0.0008, 0, -0.030), 0.0006, 0.0004, 5)
			m.poner(cano[0], Colores.liso(Color("efe6cf"), 0.6), t * (cano[1] as Transform3D))


# --- La retícula ---------------------------------------------------------------------------

## El centro de la mira: solo forma y color. `r` es el tamaño del dibujo en píxeles.
static func reticula(en: CanvasItem, c: Vector2, r: float, cual: StringName, color: Color) -> void:
	var g := maxf(1.4, r * 0.09)
	match cual:
		&"aro":
			en.draw_arc(c, r * 0.72, 0, TAU, 40, color, g, true)
			en.draw_circle(c, g * 1.1, color, true, -1.0, true)
		&"cruz":
			for v: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				en.draw_line(c + v * r * 0.32, c + v * r, color, g, true)
		&"galon":
			en.draw_polyline(PackedVector2Array([c + Vector2(-0.70, 0.62) * r, c, c + Vector2(0.70, 0.62) * r]), color, g * 1.25, true)
		&"te":
			en.draw_line(c + Vector2(-r, 0), c + Vector2(-r * 0.30, 0), color, g, true)
			en.draw_line(c + Vector2(r, 0), c + Vector2(r * 0.30, 0), color, g, true)
			en.draw_line(c + Vector2(0, r), c + Vector2(0, r * 0.30), color, g, true)
			en.draw_circle(c, g * 0.9, color, true, -1.0, true)
		&"esquinas":
			for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				en.draw_polyline(PackedVector2Array([c + s * Vector2(0.34, 0.80) * r, c + s * Vector2(0.80, 0.80) * r, c + s * Vector2(0.80, 0.34) * r]), color, g, true)
			en.draw_circle(c, g, color, true, -1.0, true)
		&"triangulo":
			en.draw_polyline(PackedVector2Array([c + Vector2(0, -0.85) * r, c + Vector2(0.80, 0.62) * r, c + Vector2(-0.80, 0.62) * r, c + Vector2(0, -0.85) * r]), color, g, true)
			en.draw_circle(c, g, color, true, -1.0, true)
		&"doble":
			for k in 4:
				en.draw_arc(c, r * 0.86, PI * 0.5 * k + 0.35, PI * 0.5 * (k + 1) - 0.35, 14, color, g, true)
			en.draw_arc(c, r * 0.40, 0, TAU, 28, color, g * 0.8, true)
		_:
			en.draw_circle(c, g * 1.5, Color(color, 0.35), true, -1.0, true)
			en.draw_circle(c, g * 1.0, color, true, -1.0, true)


## La de esa arma: [forma, color]. Sin elegir, un punto rojo.
static func de_reticula(o: Objeto) -> Array:
	return partir_reticula(&"" if o == null else o.reticula)


static func partir_reticula(cual: StringName) -> Array:
	if cual == &"":
		return [&"punto", COLORES[&"rojo"]]
	var s := String(cual).split(":")
	return [StringName(s[0]) if RETICULAS.has(StringName(s[0])) else &"punto", COLORES.get(StringName(s[1]) if s.size() > 1 else &"rojo", COLORES[&"rojo"])]
