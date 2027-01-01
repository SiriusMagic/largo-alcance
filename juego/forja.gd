class_name Forja
extends RefCounted
## Los modelos de las armas que no son de precisión, con siluetas de verdad: cada pieza sale de un contorno (ver Perfil).
## Son inventadas: ninguna copia a una de verdad. A lo largo de Y, con la boca hacia abajo, la culata hacia +Y y la mira hacia +Z.

const PISTOLAS := {
	# largo: del frente a la cola de la corredera. mango: hasta dónde baja. escala: la .45 es más grande
	&"pistola": {"frente": -0.104, "cola": 0.083, "mango": -0.103, "ancho": 0.0262, "martillo": false, "riel": 2},
	&"pistola_sil": {"frente": -0.104, "cola": 0.083, "mango": -0.103, "ancho": 0.0262, "martillo": true, "riel": 2},
	&"pistola_chica": {"frente": -0.080, "cola": 0.072, "mango": -0.086, "ancho": 0.0250, "martillo": false, "riel": 0},
	&"pistola_45": {"frente": -0.104, "cola": 0.080, "mango": -0.100, "ancho": 0.0236, "martillo": true, "riel": 0}}

var grupo := &""                 ## &"cargador", &"cerca" (los puntos blancos de las miras), &"lejos" (el vidrio del visor), &"visor" y &"visor_lejos" (el
                                 ## punto rojo de fábrica, que se quita al poner otra mira) o &"bipode" (las patas recogidas)
var m: Molde:
	get:
		if not _moldes.has(grupo):
			_moldes[grupo] = Molde.new()
		return _moldes[grupo]
var grande := false              ## con el cargador largo o el tambor puesto
var tambor := false
var _moldes := {}
static var _materiales := {}     ## receta -> material
static var _escenas := {}


## El material de una receta: el nombre de la función de Colores y sus datos. Así el modelo horneado sabe con qué se pinta.
static func _de(cual: StringName, datos := []) -> Material:
	var clave := "%s%s" % [cual, datos]
	if not _materiales.has(clave):
		var hecho: Material = Colores.con_cantos(Colores.tela(datos[0], 9.0)) if cual == &"lona" else load("res://juego/colores.gd").callv(cual, datos)
		_materiales[clave] = hecho
		if not hecho.has_meta(&"receta"):
			hecho.set_meta(&"receta", [cual, datos])
	return _materiales[clave]


## El arma lista para usar. `de_cerca`: para mirarla por el alza. `puesto`: el cargador que lleva, si no es el suyo.
## Los modelos vienen horneados en modelos/armas (herramientas/hornear_armas.gd): hacerlos aquí trabaría el teléfono.
## `sin_visor`: le pusieron otra mira en lugar de la que trae.
static func modelo(id: StringName, de_cerca: bool, puesto := &"", sin_visor := false) -> Node3D:
	if not _escenas.has(id):
		var ruta := "res://modelos/armas/%s.scn" % id
		_escenas[id] = load(ruta) if ResourceLoader.exists(ruta) else hornear(id)
	var nodo: Node3D = (_escenas[id] as PackedScene).instantiate()
	var lleva := &"tambor" if String(puesto).begins_with("tambor") else (&"grande" if puesto != &"" else &"cargador")
	if not nodo.get_children().any(func(p: Node) -> bool: return p.get_meta(&"grupo") == lleva):
		lleva = &"cargador"
	for pieza: MeshInstance3D in nodo.get_children():
		var de: StringName = pieza.get_meta(&"grupo")
		if de in [&"", &"bipode", lleva, &"cerca" if de_cerca else &"lejos"] or (not sin_visor and (de == &"visor" or (de == &"visor_lejos" and not de_cerca))):
			var receta: Array = pieza.get_meta(&"receta")
			pieza.material_override = _de(receta[0], receta[1])
		else:
			nodo.remove_child(pieza)
			pieza.free()
	return nodo


## Fabrica el arma entera, con sus tres cargadores, y la deja en una escena con versiones más simples para verla de lejos.
static func hornear(id: StringName) -> PackedScene:
	var nodo := Node3D.new()
	nodo.name = String(id)
	var solo_uno: bool = id in Miras.MODELOS or Armeria.ARMAS[id].ranura == &"filo"
	for lleva: StringName in ([&"cargador"] if solo_uno else [&"cargador", &"grande", &"tambor"]):
		var f := Forja.new()
		f.grande = lleva == &"grande"
		f.tambor = lleva == &"tambor"
		f._hacer(id)
		for g: StringName in f._moldes:
			if lleva != &"cargador" and g != &"cargador":
				continue
			var partes: Dictionary = (f._moldes[g] as Molde)._partes
			for de: Material in partes:
				var st: SurfaceTool = partes[de]
				st.index()
				var a := st.commit_to_arrays()
				var malla := ImporterMesh.new()
				malla.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
				malla.generate_lods(60.0, 60.0, [])
				var pieza := MeshInstance3D.new()
				pieza.mesh = malla.get_mesh()
				pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				pieza.set_meta(&"grupo", lleva if g == &"cargador" else g)
				pieza.set_meta(&"receta", de.get_meta(&"receta"))
				nodo.add_child(pieza)
				pieza.owner = nodo
	var escena := PackedScene.new()
	escena.pack(nodo)
	nodo.free()
	return escena


static func todas() -> Array:
	return Armeria.ARMAS.keys().filter(func(id: StringName) -> bool: return not Armeria.FORMAS.has(id))


## Un cuchillo con su acabado: cambia la hoja y los herrajes, no el mango.
static func filo(id: StringName, acabado := &"pavonado") -> Node3D:
	if not _escenas.has(id):
		var ruta := "res://modelos/armas/%s.scn" % id
		_escenas[id] = load(ruta) if ResourceLoader.exists(ruta) else hornear(id)
	var nodo: Node3D = (_escenas[id] as PackedScene).instantiate()
	for pieza: MeshInstance3D in nodo.get_children():
		var receta: Array = pieza.get_meta(&"receta")
		pieza.material_override = Filos.pintura(acabado) if pieza.get_meta(&"grupo") == &"hoja" else _de(receta[0], receta[1])
	return nodo


func _hacer(id: StringName) -> void:
	if PISTOLAS.has(id):
		_pistola(id)
		return
	if id in Miras.MODELOS:
		_mira(id)
		return
	if Armeria.ARMAS[id].ranura == &"filo":
		Filos.hacer(self, id)
		return
	match id:
		&"revolver": _revolver()
		&"carabina", &"carabina_corta": _moderna(id == &"carabina_corta")
		&"fusil_viejo", &"fusil_762": _de_madera(id == &"fusil_762")
		&"fusil_bullpup": _bullpup()
		&"subfusil": _subfusil()
		&"subfusil_45": _subfusil_45()
		&"subfusil_compacto": _compacto()
		&"ametralladora", &"ametralladora_762": _ametralladora(id == &"ametralladora_762")
		&"escopeta", &"escopeta_auto": _escopeta(id == &"escopeta_auto")
		&"escopeta_doble": _doble()
		&"carabina_palanca": _palanca()


# --- Piezas sueltas ---------------------------------------------------------------------

## Contorno en (y, z) con ese ancho en X.
func _p(puntos: Array, ancho: float, de: Material, bisel := 0.0012, x := 0.0, tono := Perfil.BASE) -> void:
	m.poner(Perfil.extruir(Perfil.redondo(puntos), ancho, bisel, Perfil.Eje.X, tono), de, Transform3D(Basis(), Vector3(x, 0, 0)))


## Contorno en (x, z) a lo largo de Y.
func _l(puntos: Array, desde: float, hasta: float, de: Material, bisel := 0.0010, tono := Perfil.BASE) -> void:
	m.poner(Perfil.extruir(Perfil.redondo(puntos, 3), hasta - desde, bisel, Perfil.Eje.Y, tono), de, Transform3D(Basis(), Vector3(0, (desde + hasta) * 0.5, 0)))


func _t(anillos: Array, z: float, de: Material, lados := 18, x := 0.0, tono := Perfil.BASE, ovalo := 1.0) -> void:
	m.poner(Perfil.torno(anillos, lados, Vector2(x, z), ovalo, tono), de)


func _cinta(puntos: Array, ancho: float, grueso: float, de: Material) -> void:
	m.poner(Perfil.tira(Perfil.linea(puntos), ancho, grueso), de)


## Una caja a los dos lados, apenas salida: ranuras, tapas, letras. `x` es la cara de afuera.
func _placa(centro: Vector2, medida: Vector2, x: float, de: Material, tono := Perfil.HONDO, giro := 0.0, lados: Array = [-1.0, 1.0], grueso := 0.0012) -> void:
	var h := medida * 0.5
	var c := PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)])
	for i in 4:
		c[i] = c[i].rotated(giro) + centro
	var malla := Perfil.extruir(c, grueso, 0.0, Perfil.Eje.X, tono)
	for lado: float in lados:
		m.poner(malla, de, Transform3D(Basis(), Vector3(lado * (x - grueso * 0.5 + 0.0002), 0, 0)))


## Un pasador o tornillo visto de costado.
func _tornillo(y: float, z: float, r: float, x: float, de: Material, ranura := false) -> void:
	var malla := Perfil.torno([[-x, r * 0.75], [-x + 0.0006, r], [x - 0.0006, r], [x, r * 0.75]], 12)
	m.poner(malla, de, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, y, z)))
	if ranura:
		_placa(Vector2(y, z), Vector2(r * 1.5, r * 0.32), x + 0.0001, de, Perfil.HONDO, 0.7)


## La boca del cañón: la corona clara y el ánima oscura.
func _boca(y: float, z: float, r: float, anima: float, de: Material) -> void:
	_t([[y, r * 0.86], [y + 0.0012, r]], z, de)
	m.poner(Perfil.torno([[y - 0.0003, anima], [y + 0.0001, anima]], 14, Vector2(0, z), 1.0, Color(0.02, 0.02, 0.02)), de)


func _barra(a: Vector3, b: Vector3, r: float, de: Material, lados := 10) -> void:
	var malla := Perfil.torno([[0.0, r * 0.7], [r * 0.3, r], [a.distance_to(b) - r * 0.3, r], [a.distance_to(b), r * 0.7]], lados)
	m.poner(malla, de, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), a))


## Miras abiertas. `alto` es la línea por la que se apunta y `base` donde se apoyan.
func _miras_cortas(alto: float, y_alza: float, y_guion: float, base: float, de: Material) -> void:
	var punto := _de(&"liso", [Color("f0ead8"), 0.5])
	# El guion, en rampa hacia el tirador
	_p([[y_guion - 0.006, base], [y_guion + 0.005, base], [y_guion + 0.004, alto - 0.0002], [y_guion + 0.001, alto - 0.0002]], 0.0036, de, 0.0004)
	# El alza: base ancha con la muesca en medio
	_p([[y_alza - 0.007, base], [y_alza + 0.006, base], [y_alza + 0.006, alto - 0.0042], [y_alza - 0.002, alto - 0.0042]], 0.0200, de, 0.0006)
	for x: float in [-0.0062, 0.0062]:
		_p([[y_alza - 0.002, alto - 0.0050], [y_alza + 0.006, alto - 0.0050], [y_alza + 0.006, alto], [y_alza - 0.001, alto]], 0.0074, de, 0.0005, x)
	grupo = &"cerca"
	m.poner(Molde.bola(0.0013, 0.0006, 0.0013), punto, Transform3D(Basis(), Vector3(0, y_guion + 0.0050, alto - 0.0028)))
	for x: float in [-0.0062, 0.0062]:
		m.poner(Molde.bola(0.0012, 0.0006, 0.0012), punto, Transform3D(Basis(), Vector3(x, y_alza + 0.0062, alto - 0.0028)))
	grupo = &""


## El gatillo, curvo, colgado de (y, z).
func _gatillo(y: float, z: float, de: Material, largo := 0.021) -> void:
	_p([[y - 0.0030, z + 0.003], [y + 0.0042, z + 0.003], [y + 0.0030, z - largo * 0.45, 0.004], [y - 0.0005, z - largo, 0.001], [y - 0.0035, z - largo, 0.001], [y - 0.0020, z - largo * 0.50, 0.004]], 0.0062, de, 0.0010)


# --- Pistolas ---------------------------------------------------------------------------

func _pistola(id: StringName) -> void:
	var d: Dictionary = PISTOLAS[id]
	var es_45 := id == &"pistola_45"
	var acero := _de(&"pavon", [Color("7b7f83"), 0.36, 0.5]) if es_45 else _de(&"pavon", [Color("2c2f33")])
	var claro := _de(&"pavon", [Color("9a9ea2"), 0.30, 0.6])
	var cuerpo: Material = _de(&"pavon", [Color("6d7175"), 0.42, 0.5]) if es_45 else _de(&"plastico", [{&"pistola_chica": Color("7a6a4b"), &"pistola_sil": Color("3a3d36")}.get(id, Color("34373b"))])
	var f: float = d.frente
	var c: float = d.cola
	var b: float = d.mango
	var w: float = d.ancho
	# La corredera: frente rebajado, lomo recto y la cola en ángulo
	_p([[f, 0.0085, 0.0012], [f - 0.0010, 0.020, 0.002], [f, 0.0320, 0.004], [f + 0.010, 0.0385, 0.003], [c - 0.004, 0.0385, 0.002], [c, 0.0340, 0.002], [c, 0.0085, 0.0012]], w, acero, 0.0034 if not es_45 else 0.0050)
	# Rebaje a lo largo del costado, que le quita el aspecto de caja
	_placa(Vector2((f + c) * 0.5, 0.0112), Vector2(c - f - 0.006, 0.0012), w * 0.5, acero, Color(0.36, 0.36, 0.36))
	for k in 7:
		_placa(Vector2(c - 0.010 - k * 0.0042, 0.0225), Vector2(0.0016, 0.0215), w * 0.5, acero, Color(0.20, 0.20, 0.20), -0.16)
	if not es_45:
		for k in 4:
			_placa(Vector2(f + 0.014 + k * 0.0042, 0.0225), Vector2(0.0016, 0.0190), w * 0.5, acero, Color(0.20, 0.20, 0.20), -0.16)
	# La ventana por donde salen las vainas, con la recámara clara adentro
	var v := (f + c) * 0.5 + 0.004
	_p([[v - 0.021, 0.0200, 0.001], [v + 0.014, 0.0200, 0.001], [v + 0.014, 0.0389], [v - 0.021, 0.0389]], w * 0.62, claro, 0.0008, w * 0.19 + 0.0002, Color(0.50, 0.50, 0.50))
	_placa(Vector2(v + 0.0145, 0.0290), Vector2(0.0030, 0.0190), w * 0.5 + 0.0002, acero, Color(0.12, 0.12, 0.12), 0.0, [1.0])
	_placa(Vector2(v + 0.0230, 0.0285), Vector2(0.0130, 0.0036), w * 0.5 + 0.0006, claro, Color(0.40, 0.40, 0.40), 0.0, [1.0], 0.0016)
	# El cañón asoma, y debajo la varilla del resorte
	var boca := -0.112 if id != &"pistola_chica" else -0.0885
	_t([[boca + 0.001, 0.0078], [f + 0.004, 0.0078]], 0.0225, claro)
	_boca(boca, 0.0225, 0.0078, 0.0050, claro)
	_t([[f - 0.0012, 0.0036], [f + 0.002, 0.0036]], 0.0118, acero)
	if d.martillo:
		_p([[c - 0.006, 0.014, 0.002], [c + 0.002, 0.012, 0.002], [c + 0.005, 0.027, 0.003], [c + 0.0125, 0.0335, 0.0015], [c + 0.0100, 0.0375, 0.0015], [c + 0.0005, 0.0315, 0.003]], 0.0072, acero, 0.0010)
	else:
		_placa(Vector2(c + 0.0002, 0.0240), Vector2(0.0008, 0.0200), 0.0070, acero, Color(0.22, 0.22, 0.22), 0.0, [1.0], 0.0140)
	# El armazón con la empuñadura: una sola silueta, con el mango echado hacia atrás
	var e := c - 0.083
	var ancho_a := 0.0246 if not es_45 else 0.0190
	var frente_a := f + 0.014
	_p([[frente_a, 0.0084], [frente_a, -0.0050, 0.003], [-0.036, -0.0080, 0.003], [-0.030, -0.0060, 0.002], [0.026 + e, -0.0060, 0.004], [0.0345 + e, -0.0140, 0.006], [0.0385 + e, -0.0330, 0.004], [0.0420 + e, -0.0440, 0.004],
		[0.0545 + e * 1.0, b + 0.004, 0.002], [0.0575 + e, b, 0.002], [0.0985 + e, b + 0.006, 0.003], [0.0975 + e, b + 0.016, 0.006], [0.0880 + e, -0.0500, 0.012], [0.0800 + e, -0.0170, 0.010], [0.0830 + e, -0.0045, 0.004], [0.0950 + e, 0.0030, 0.002], [0.0930 + e, 0.0072, 0.002], [0.0840 + e, 0.0084]],
		ancho_a, cuerpo, 0.0034)
	# Las cachas: rombos a los lados y rayas adelante
	var cacha: Material = _de(&"nogal", [Color("6b3a1d"), true]) if es_45 else _de(&"picado", [{&"pistola_chica": Color("66583d"), &"pistola_sil": Color("30332d")}.get(id, Color("2a2c30"))])
	_p([[0.0425 + e, -0.0200, 0.005], [0.0760 + e, -0.0170, 0.004], [0.0830 + e, -0.0500, 0.010], [0.0925 + e, b + 0.014, 0.003], [0.0600 + e, b + 0.009, 0.003], [0.0480 + e, -0.0460, 0.008]], ancho_a + (0.0024 if not es_45 else 0.0100), cacha, 0.0010 if not es_45 else 0.0030)
	if es_45:
		_tornillo(0.0555 + e, -0.0290, 0.0030, ancho_a * 0.5 + 0.0054, claro, true)
		_tornillo(0.0775 + e, b + 0.024, 0.0030, ancho_a * 0.5 + 0.0054, claro, true)
		_placa(Vector2(0.0665 + e, (b - 0.029) * 0.5 + 0.004), Vector2(0.018, 0.0300), ancho_a * 0.5 + 0.0051, _de(&"picado", [Color("5a3018")]), Perfil.BASE, 0.20)
	for k in 7:
		var u := k / 6.0
		_placa(Vector2(lerpf(0.0432, 0.0537, u) + e, lerpf(-0.050, b + 0.012, u)), Vector2(0.0026, 0.0014), 0.0080, cuerpo, Color(0.26, 0.26, 0.26), -0.2, [1.0], 0.0160)
	# El culote del cargador
	_p([[0.0530 + e, b + 0.0010, 0.001], [0.0990 + e, b + 0.0070, 0.001], [0.0985 + e, b + 0.0005, 0.002], [0.0520 + e, b - 0.0058, 0.003]], ancho_a + 0.0018, acero if es_45 else _de(&"plastico", [Color("222427")]), 0.0012)
	if grande:
		# El cargador largo sale por debajo del mango
		grupo = &"cargador"
		_p([[0.0575 + e, b + 0.002], [0.0905 + e, b + 0.006], [0.1010 + e, b - 0.0440, 0.002], [0.0690 + e, b - 0.0500, 0.002]], 0.0195, acero, 0.0020)
		for k in 4:
			_placa(Vector2(0.0800 + e + k * 0.0023, b - 0.012 - k * 0.009), Vector2(0.0040, 0.0030), 0.0098, acero, Color(0.10, 0.10, 0.10))
		grupo = &""
	# Guardamonte y gatillo
	_cinta([[-0.0345, -0.0050], [-0.0355, -0.0170, 0.006], [-0.0310, -0.0345, 0.010], [0.0180 + e, -0.0375, 0.010], [0.0395 + e, -0.0320]], 0.0112, 0.0042, cuerpo)
	_gatillo(0.0060, -0.0070, claro if es_45 else acero)
	# Mandos: retén de la corredera, desarme, seguro y el botón del cargador
	_p([[-0.004, 0.0020, 0.001], [0.036 + e, 0.0020, 0.001], [0.040 + e, 0.0062, 0.001], [0.026 + e, 0.0070, 0.001], [-0.004, 0.0058, 0.001]], 0.0022, acero, 0.0005, -ancho_a * 0.5 - 0.0009)
	_tornillo(-0.001, 0.0038, 0.0024, ancho_a * 0.5 + 0.0008, acero)
	_tornillo(0.0410 + e, -0.0170, 0.0034, ancho_a * 0.5 + 0.0014, acero)
	_tornillo(0.0560 + e, 0.0010, 0.0016, ancho_a * 0.5 + 0.0004, claro)
	if es_45 or d.martillo:
		_p([[0.052 + e, 0.0035, 0.002], [0.076 + e, 0.0010, 0.002], [0.079 + e, 0.0066, 0.002], [0.056 + e, 0.0080, 0.001]], 0.0036, acero, 0.0008, -ancho_a * 0.5 - 0.0016)
	for k in d.riel:
		_placa(Vector2(frente_a + 0.012 + k * 0.010, -0.0056), Vector2(0.0044, 0.0030), ancho_a * 0.5 + 0.0003, cuerpo, Color(0.10, 0.10, 0.10), 0.0, [1.0], ancho_a + 0.0006)
	if id == &"pistola_sil":
		# El silenciador, con su rosca y los anillos para apretarlo
		_t([[-0.270, 0.0120], [-0.2675, 0.0150], [-0.250, 0.0150], [-0.249, 0.0142], [-0.246, 0.0142], [-0.245, 0.0158], [-0.128, 0.0158], [-0.127, 0.0146], [-0.124, 0.0146], [-0.123, 0.0158], [-0.111, 0.0158], [-0.107, 0.0110]], 0.0225, _de(&"pavon", [Color("26282b"), 0.6, 0.3]), 24)
		_boca(-0.2703, 0.0225, 0.0100, 0.0052, acero)
		for k in 5:
			_t([[-0.1215 + k * 0.0022, 0.0160], [-0.1205 + k * 0.0022, 0.0160]], 0.0225, acero, 24, 0.0, Color(0.25, 0.25, 0.25))
	_miras_cortas(0.0478, c - 0.010, f + 0.013, 0.0380, acero)
	if es_45:
		# Todo un poco más es_45 que la de 9 mm
		for g: StringName in _moldes:
			var otro := Molde.new()
			var partes: Dictionary = (_moldes[g] as Molde)._partes
			for de: Material in partes:
				otro.poner((partes[de] as SurfaceTool).commit(), de, Transform3D(Basis().scaled(Vector3.ONE * 1.12), Vector3.ZERO))
			_moldes[g] = otro


func _revolver() -> void:
	var acero := _de(&"pavon", [Color("54585d"), 0.32, 0.5])
	var claro := _de(&"pavon", [Color("8d9195"), 0.30, 0.6])
	var madera := _de(&"nogal", [Color("6b3a1d"), true])
	# Armazón: puente por encima del tambor y mango de una sola pieza
	_p([[-0.0360, 0.0360, 0.002], [0.0400, 0.0360, 0.003], [0.0480, 0.0290, 0.004], [0.0500, 0.0140, 0.006], [0.0580, 0.0050, 0.005], [0.0560, -0.0060, 0.006], [0.0860, -0.0820, 0.006], [0.0560, -0.0880, 0.006], [0.0340, -0.0300, 0.010], [0.0240, -0.0130, 0.006], [-0.0360, -0.0130, 0.004]], 0.0150, acero, 0.0022)
	# Cañón con su cinta arriba y la funda de la varilla abajo
	_t([[-0.1480, 0.0088], [-0.1465, 0.0098], [-0.0340, 0.0104]], 0.0240, acero, 20)
	_boca(-0.1500, 0.0240, 0.0090, 0.0057, claro)
	_p([[-0.1440, 0.0310, 0.001], [-0.0340, 0.0310], [-0.0340, 0.0368, 0.001], [-0.1400, 0.0368, 0.002]], 0.0076, acero, 0.0010)
	for k in 5:
		_placa(Vector2(-0.1180 + k * 0.0170, 0.0333), Vector2(0.0085, 0.0026), 0.0038, acero, Color(0.10, 0.10, 0.10))
	_p([[-0.1400, 0.0020, 0.004], [-0.0340, 0.0000, 0.002], [-0.0340, 0.0160], [-0.1360, 0.0160, 0.003]], 0.0110, acero, 0.0026)
	# Tambor acanalado
	var r := 0.0212
	var vuelta := PackedVector2Array()
	for k in 72:
		var a := TAU * k / 72.0
		var hondo := maxf(0.0, cos(a * 6.0) - 0.52) / 0.48
		vuelta.append(Vector2(cos(a), sin(a)) * (r - 0.0042 * sqrt(hondo)))
	m.poner(Perfil.extruir(vuelta, 0.0330, 0.0012, Perfil.Eje.Y, Perfil.BASE, 40.0), claro, Transform3D(Basis(), Vector3(0, -0.0140, 0.0110)))
	_t([[0.0020, r], [0.0150, r], [0.0162, r - 0.0012]], 0.0110, claro, 36)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		_placa(Vector2(0.0085, 0.0110 + sin(a) * r), Vector2(0.0050, 0.0036), 0.0, claro, Color(0.12, 0.12, 0.12), 0.0, [1.0], 0.0002)
		_t([[0.0163, 0.0062], [0.0172, 0.0062]], 0.0110 + sin(a) * 0.0138, _de(&"laton", []), 12, cos(a) * 0.0138)
	_t([[0.0160, 0.0215], [0.0210, 0.0215]], 0.0110, acero, 30)
	# Martillo, guardamonte y gatillo
	_p([[0.0380, 0.0240, 0.003], [0.0500, 0.0200, 0.003], [0.0580, 0.0290, 0.004], [0.0690, 0.0350, 0.002], [0.0660, 0.0395, 0.002], [0.0520, 0.0360, 0.005], [0.0420, 0.0390, 0.002]], 0.0070, acero, 0.0010)
	_cinta([[-0.0300, -0.0110], [-0.0300, -0.0240, 0.008], [-0.0240, -0.0400, 0.012], [0.0200, -0.0420, 0.012], [0.0370, -0.0300]], 0.0100, 0.0040, acero)
	_gatillo(0.0040, -0.0120, claro, 0.0230)
	# Cachas de nogal, con su tornillo
	_p([[0.0370, -0.0170, 0.006], [0.0540, -0.0040, 0.005], [0.0600, -0.0100, 0.006], [0.0700, -0.0400, 0.012], [0.0900, -0.0850, 0.008], [0.0740, -0.0980, 0.008], [0.0540, -0.0920, 0.008], [0.0400, -0.0500, 0.014]], 0.0290, madera, 0.0068)
	_tornillo(0.0590, -0.0500, 0.0034, 0.0148, claro, true)
	_p([[0.0250, 0.0060, 0.002], [0.0400, 0.0040, 0.002], [0.0400, 0.0100, 0.002], [0.0280, 0.0120, 0.002]], 0.0040, acero, 0.0010, -0.0088)
	for y: float in [-0.0280, 0.0300]:
		_tornillo(y, -0.0060, 0.0020, 0.0078, claro, true)
	_miras_cortas(0.0478, 0.0320, -0.1380, 0.0355, acero)


# --- Partes de las armas largas -----------------------------------------------------------

## Empuñadura de pistola: cuelga de (y, z), echada hacia atrás, con los costados picados.
func _mango(y: float, z: float, de: Material, picado: Material, largo := 0.088, ancho := 0.0270) -> void:
	_p([[y - 0.0170, z + 0.004], [y - 0.0150, z - 0.0100, 0.004], [y - 0.0070, z - 0.0240, 0.006], [y - 0.0040, z - 0.0340, 0.005], [y + 0.0130, z - largo, 0.004], [y + 0.0470, z - largo + 0.0080, 0.006], [y + 0.0400, z - 0.0480, 0.012], [y + 0.0270, z - 0.0180, 0.008], [y + 0.0330, z - 0.0030, 0.004], [y + 0.0330, z + 0.004]],
		ancho, de, 0.0050)
	_p([[y - 0.0010, z - 0.0260, 0.004], [y + 0.0240, z - 0.0200, 0.006], [y + 0.0330, z - 0.0500, 0.010], [y + 0.0390, z - largo + 0.0130, 0.004], [y + 0.0160, z - largo + 0.0080, 0.004], [y + 0.0030, z - 0.0440, 0.010]], ancho + 0.0012, picado, 0.0012)


## Guardamonte ancho y gatillo, entre la empuñadura (y) y `largo` hacia adelante.
func _disparador(y: float, z: float, de: Material, gatillo: Material, largo := 0.062) -> void:
	_cinta([[y - 0.004, z - 0.0200], [y - 0.0100, z - 0.0290, 0.006], [y - largo + 0.008, z - 0.0290, 0.010], [y - largo, z - 0.0050], [y - largo, z + 0.004]], 0.0130, 0.0032, de)
	_gatillo(y - 0.0260, z, gatillo, 0.0215)


## Cargador curvo o recto. Baja desde (y, z) y se va hacia adelante según `curva`.
func _cargador(y: float, z: float, largo: float, fondo: float, ancho: float, curva: float, de: Material, inclina := 0.05, nervios := 4) -> void:
	grupo = &"cargador"
	var adelante := PackedVector2Array()
	var atras := PackedVector2Array()
	var p := Vector2(y, z)
	var tramos := 14
	var rayas: Array = []
	var a := inclina
	for k in tramos + 1:
		a = inclina + curva * k / tramos
		var baja := Vector2(-sin(a), -cos(a))
		var lado := Vector2(-cos(a), sin(a))
		adelante.append(p + lado * fondo * 0.5)
		atras.append(p - lado * fondo * 0.5)
		if nervios > 0 and k > 1 and k < tramos and k % maxi(1, tramos / (nervios + 1)) == 0:
			rayas.append([p, a])
		if k < tramos:
			p += baja * largo / tramos
	var pie := p
	atras.reverse()
	var todo := adelante.duplicate()
	todo.append_array(atras)
	m.poner(Perfil.extruir(todo, ancho, 0.0024), de)
	# Canales a lo largo y nervios: chapa estampada
	for r: Array in rayas:
		_placa(r[0], Vector2(fondo * 0.72, 0.0026), ancho * 0.5 + 0.0004, de, Color(0.34, 0.34, 0.34), -(r[1] as float))
	# El culote
	var c := PackedVector2Array([Vector2(-fondo * 0.54, -0.0065), Vector2(fondo * 0.54, -0.0065), Vector2(fondo * 0.54, 0.004), Vector2(-fondo * 0.54, 0.004)])
	for i in 4:
		c[i] = c[i].rotated(-a) + pie
	m.poner(Perfil.extruir(c, ancho + 0.0030, 0.0012), de)
	grupo = &""


## Dos platos a los lados del pozo: el tambor.
func _tambor_doble(y: float, z: float, r: float, de: Material) -> void:
	grupo = &"cargador"
	_p([[y - 0.026, z + 0.050], [y + 0.026, z + 0.050], [y + 0.022, z - r * 0.4], [y - 0.022, z - r * 0.4]], 0.0260, de, 0.0024)
	var plato := Perfil.torno([[-0.0360, r * 0.55], [-0.0350, r * 0.62], [-0.0330, r * 0.62], [-0.0320, r * 0.90], [-0.0290, r], [0.0290, r], [0.0320, r * 0.90], [0.0330, r * 0.62], [0.0350, r * 0.62], [0.0360, r * 0.55]], 32)
	m.poner(plato, de, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, y, z - r * 0.75)))
	grupo = &""


## La boca de un arma larga: el tubo ranurado que apaga el fogonazo.
func _apagallamas(desde: float, hasta: float, z: float, r: float, de: Material, ranuras := 6) -> void:
	_t([[desde, r * 0.88], [desde + 0.0016, r], [hasta - 0.006, r], [hasta - 0.002, r * 0.86], [hasta, r * 0.86]], z, de, 20)
	_boca(desde - 0.0004, z, r * 0.88, r * 0.52, de)
	for k in ranuras:
		var a := TAU * k / ranuras
		var c := PackedVector2Array([Vector2(-0.0013, 0), Vector2(0.0013, 0), Vector2(0.0013, 0.0006), Vector2(-0.0013, 0.0006)])
		m.poner(Perfil.extruir(c, (hasta - desde) * 0.52, 0.0, Perfil.Eje.Y, Color(0.05, 0.05, 0.05)), de, Transform3D(Basis(Vector3.UP, a), Vector3(0, 0, z)) * Transform3D(Basis(), Vector3(0, desde + (hasta - desde) * 0.42, r - 0.0003)))


## Alza con muesca sobre su pie. La línea de mira pasa por `alto`.
func _alza(y: float, base: float, alto: float, de: Material) -> void:
	_p([[y - 0.0130, base], [y + 0.0120, base], [y + 0.0080, alto - 0.0050, 0.002], [y - 0.0030, alto - 0.0050, 0.002]], 0.0230, de, 0.0012)
	for x: float in [-0.0080, 0.0080]:
		_p([[y - 0.0030, alto - 0.0070], [y + 0.0060, alto - 0.0070], [y + 0.0060, alto + 0.0006, 0.001], [y - 0.0010, alto + 0.0006, 0.001]], 0.0085, de, 0.0008, x)
	_tornillo(y + 0.0040, base + 0.0035, 0.0022, 0.0135, de)


## Punto de mira con dos orejas que lo protegen.
func _guion(y: float, base: float, alto: float, de: Material) -> void:
	_p([[y - 0.0120, base], [y + 0.0120, base], [y + 0.0060, alto - 0.0120, 0.003], [y - 0.0050, alto - 0.0120, 0.003]], 0.0120, de, 0.0014)
	_p([[y - 0.0020, alto - 0.0140], [y + 0.0020, alto - 0.0140], [y + 0.0014, alto], [y - 0.0014, alto]], 0.0034, de, 0.0004)
	for x: float in [-1.0, 1.0]:
		var oreja := Perfil.extruir(Perfil.redondo([[y - 0.0070, alto - 0.0140, 0.002], [y + 0.0070, alto - 0.0140, 0.002], [y + 0.0040, alto + 0.0070, 0.003], [y - 0.0040, alto + 0.0070, 0.003]]), 0.0026, 0.0005)
		m.poner(oreja, de, Transform3D(Basis(), Vector3(x * 0.0062, 0, alto - 0.0140)) * Transform3D(Basis(Vector3.UP, x * 0.30), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, 0.0140 - alto)))


## Visor de punto rojo: un tubo hueco sobre su montura, con la torreta y la rueda del brillo.
func _punto_rojo(desde: float, hasta: float, alto: float, base: float, de: Material) -> void:
	grupo = &"visor"
	var r := 0.0225
	var largo := hasta - desde
	m.poner(Perfil.aro([[desde, r - 0.0012], [desde + 0.0012, r + 0.0008], [desde + largo * 0.20, r + 0.0008], [desde + largo * 0.24, r - 0.0006], [hasta - largo * 0.24, r - 0.0006], [hasta - largo * 0.20, r + 0.0008], [hasta - 0.0012, r + 0.0008], [hasta, r - 0.0012], [hasta, r - 0.0034], [desde, r - 0.0034]], 28, Vector2(0, alto)), de)
	var y := (desde + hasta) * 0.5
	_p([[desde + 0.008, base], [hasta - 0.008, base], [hasta - 0.012, base + 0.008, 0.002], [y + 0.010, alto - r + 0.0012, 0.002], [y - 0.010, alto - r + 0.0012, 0.002], [desde + 0.012, base + 0.008, 0.002]], 0.0230, de, 0.0016)
	m.poner(Perfil.torno([[0.0, 0.0072], [0.0010, 0.0080], [0.0080, 0.0080], [0.0092, 0.0070]], 18), de, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, alto + r - 0.0020)))
	m.poner(Perfil.torno([[0.0, 0.0080], [0.0010, 0.0088], [0.0090, 0.0088], [0.0102, 0.0076]], 18), de, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(r - 0.0020, y, alto)))
	_tornillo(y, base + 0.0040, 0.0034, 0.0140, de, true)
	grupo = &"visor_lejos"
	m.poner(Perfil.torno([[desde + 0.004, r - 0.0034], [desde + 0.0042, r - 0.0034]], 24, Vector2(0, alto)), _de(&"liso", [Color("1b2c3a"), 0.10, 0.4]))
	m.poner(Perfil.torno([[hasta - 0.0042, r - 0.0034], [hasta - 0.004, r - 0.0034]], 24, Vector2(0, alto)), _de(&"liso", [Color("1b2c3a"), 0.10, 0.4]))
	grupo = &""


## Guardamanos de ocho caras, con ventanas a los lados y abajo.
func _guardamanos(desde: float, hasta: float, w: float, abajo: float, arriba: float, de: Material, hondo: Material, ventanas := 5) -> void:
	var k := minf(w, (arriba - abajo) * 0.5) * 0.42
	_l([[-w, abajo + k], [-w + k, abajo], [w - k, abajo], [w, abajo + k], [w, arriba - k], [w - k, arriba], [-w + k, arriba], [-w, arriba - k]], desde, hasta, de, 0.0016)
	var paso := (hasta - desde - 0.018) / maxi(ventanas, 1)
	for i in ventanas:
		var y := desde + 0.009 + (i + 0.5) * paso
		var medio := (abajo + arriba) * 0.5
		m.poner(Perfil.extruir(Perfil.redondo([[y - paso * 0.36, medio - 0.0042, 0.004], [y + paso * 0.36, medio - 0.0042, 0.004], [y + paso * 0.36, medio + 0.0042, 0.004], [y - paso * 0.36, medio + 0.0042, 0.004]]), w * 2.0 + 0.0006, 0.0, Perfil.Eje.X, Color(0.07, 0.07, 0.07)), hondo)


## Una culata fija de madera o de plástico, con la cantonera.
func _culata(puntos: Array, ancho: float, de: Material, goma: Material, fin: float, arriba: float, abajo: float) -> void:
	_p(puntos, ancho, de, ancho * 0.26)
	_p([[fin - 0.0010, abajo + 0.002, 0.003], [fin + 0.0120, abajo - 0.001, 0.004], [fin + 0.0120, arriba, 0.004], [fin - 0.0010, arriba - 0.001, 0.002]], ancho * 0.94, goma, 0.0050)


# --- Miras ----------------------------------------------------------------------------------

## Las que se compran aparte. La base va en z = 0 y el centro, a la altura de Miras.ALTO.
func _mira(id: StringName) -> void:
	var negro := _de(&"pavon", [Color("26292c"), 0.55, 0.3])
	var acero := _de(&"pavon", [Color("33373b"), 0.42])
	var vidrio := _de(&"liso", [Color("1b2c3a"), 0.10, 0.4])
	var alto: float = Miras.ALTO[id]
	match id:
		&"v_alza": _alza(0.0, 0.0, alto, negro)
		&"v_guion": _guion(0.0, 0.0, alto, negro)
		&"v_punto", &"v_punto_chico":
			var chico := id == &"v_punto_chico"
			var v: Vector2 = Miras.VIDRIO[id]
			var largo := 0.021 if chico else 0.024
			var pie := alto - v.y - 0.0022
			# El cuerpo con la pila, y un marco delgado alrededor del vidrio
			_p([[-largo, 0.0], [largo, 0.0], [largo, pie * 0.62, 0.002], [largo * 0.55, pie, 0.002], [-largo * 0.72, pie, 0.002], [-largo, pie * 0.70, 0.002]], v.x * 2.0 + 0.0010, negro, 0.0014)
			_marco(v, alto, -0.0062 if chico else -0.0080, 0.0062 if chico else 0.0080, 0.0022 if chico else 0.0026, negro)
			_tornillo(largo * 0.30, pie * 0.45, 0.0026 if chico else 0.0036, v.x + 0.0012, acero, true)
			for k in 2:
				_placa(Vector2(largo * 0.62 + k * 0.005, pie * 0.42), Vector2(0.0024, pie * 0.35), v.x + 0.0007, negro, Color(0.10, 0.10, 0.10))
			_cristal(v, alto, vidrio)
		&"v_holo":
			var v: Vector2 = Miras.VIDRIO[id]
			var pie := alto - v.y - 0.0030
			# Base larga con la pila atravesada adelante, botones atrás y una visera alrededor de la ventana
			_p([[-0.042, 0.0], [0.044, 0.0], [0.044, pie * 0.80, 0.003], [0.030, pie, 0.002], [-0.030, pie, 0.002], [-0.042, pie * 0.72, 0.004]], 0.0400, negro, 0.0024)
			m.poner(Perfil.torno([[-0.0240, 0.0062], [-0.0225, 0.0078], [0.0225, 0.0078], [0.0240, 0.0062]], 16), acero, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, -0.036, pie * 0.45)))
			_marco(v, alto, -0.0200, 0.0180, 0.0032, negro)
			for x: float in [-0.0085, 0.0085]:
				_p([[0.0430, pie * 0.28, 0.001], [0.0462, pie * 0.28, 0.001], [0.0462, pie * 0.62, 0.001], [0.0430, pie * 0.62, 0.001]], 0.0110, _de(&"plastico", [Color("1d1f21")]), 0.0008, x)
			for y: float in [-0.022, 0.022]:
				_tornillo(y, 0.0050, 0.0036, 0.0206, acero, true)
			_cristal(v, alto, vidrio)
		&"v_14", &"v_8":
			var larga := id == &"v_8"
			var fin: float = Miras.OCULAR[Miras.X8 if larga else Miras.X4]
			var r := 0.0150
			var ancha := 0.0230 if larga else 0.0162
			# Tubo hueco: por el ocular se ve el mundo aumentado
			var frente := -0.118 if larga else -0.112
			m.poner(Perfil.aro([[frente, ancha - 0.0012], [frente + 0.0014, ancha], [frente + (0.040 if larga else 0.020), ancha], [frente + (0.062 if larga else 0.030), r], [fin - 0.060, r], [fin - 0.046, 0.0222], [fin - 0.030, 0.0222], [fin - 0.029, 0.0232], [fin - 0.006, 0.0232], [fin - 0.005, 0.0240], [fin, 0.0236],
				[fin, 0.0216], [fin - 0.040, 0.0196], [fin - 0.056, 0.0125], [frente + 0.060, 0.0125], [frente + 0.016, ancha - 0.0030], [frente, ancha - 0.0024]], 28, Vector2(0, alto)), negro)
			# Torretas, el aro del aumento y la montura de una pieza
			m.poner(Perfil.torno([[0.0, 0.0108], [0.0010, 0.0116], [0.0090, 0.0116], [0.0102, 0.0102]], 20), negro, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -0.006, alto + r - 0.0020)))
			m.poner(Perfil.torno([[0.0, 0.0108], [0.0010, 0.0116], [0.0084, 0.0116], [0.0096, 0.0102]], 20), negro, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(r - 0.0020, -0.006, alto)))
			for k in 10:
				var a := TAU * k / 10.0
				m.poner(Molde.bloque(Vector3(0.0026, 0.0130, 0.0016), 4.0), negro, Transform3D(Basis(Vector3.UP, a), Vector3(0, 0, alto)) * Transform3D(Basis(), Vector3(0, fin - 0.038, 0.0226)))
			_p([[-0.050, 0.0], [0.040, 0.0], [0.036, 0.0100, 0.003], [-0.046, 0.0100, 0.003]], 0.0250, negro, 0.0016)
			for y: float in [-0.036, 0.022]:
				_p([[y - 0.0080, 0.0060], [y + 0.0080, 0.0060], [y + 0.0080, alto, 0.001], [y - 0.0080, alto, 0.001]], 0.0200, negro, 0.0014)
				m.poner(Perfil.aro([[y - 0.0080, r + 0.0006], [y - 0.0072, r + 0.0030], [y + 0.0072, r + 0.0030], [y + 0.0080, r + 0.0006]], 24, Vector2(0, alto)), negro)
				_tornillo(y, alto, 0.0026, r + 0.0046, acero, true)
			m.poner(Perfil.torno([[frente + 0.0060, ancha - 0.0026], [frente + 0.0062, ancha - 0.0026]], 24, Vector2(0, alto)), vidrio)
			grupo = &"lejos"
			m.poner(Perfil.torno([[fin - 0.0042, 0.0210], [fin - 0.0040, 0.0210]], 24, Vector2(0, alto)), vidrio)
			grupo = &""


## Las cuatro paredes de una ventana, con las esquinas cortadas.
func _marco(v: Vector2, alto: float, desde: float, hasta: float, grueso: float, de: Material) -> void:
	var g := grueso
	for x: float in [-1.0, 1.0]:
		_l([[x * v.x, alto - v.y - g], [x * (v.x + g), alto - v.y - g], [x * (v.x + g), alto + v.y, 0.001], [x * v.x, alto + v.y]] if x > 0.0 else [[x * (v.x + g), alto - v.y - g], [x * v.x, alto - v.y - g], [x * v.x, alto + v.y], [x * (v.x + g), alto + v.y, 0.001]], desde, hasta, de, 0.0005)
	_l([[-v.x - g, alto + v.y - 0.0004], [v.x + g, alto + v.y - 0.0004], [v.x + g - 0.0020, alto + v.y + g], [-v.x - g + 0.0020, alto + v.y + g]], desde, hasta, de, 0.0005)
	_l([[-v.x - g, alto - v.y - g], [v.x + g, alto - v.y - g], [v.x + g, alto - v.y], [-v.x - g, alto - v.y]], desde, hasta, de, 0.0004)


## Visto de lejos, el vidrio es una placa oscura. De cerca lo pone Miras, con su punto.
func _cristal(v: Vector2, alto: float, de: Material) -> void:
	grupo = &"lejos"
	_l([[-v.x, alto - v.y], [v.x, alto - v.y], [v.x, alto + v.y], [-v.x, alto + v.y]], -0.0006, 0.0006, de, 0.0)
	grupo = &""


# --- Fusiles ------------------------------------------------------------------------------

## La carabina y su versión corta: aluminio, plástico y riel arriba de punta a punta.
func _moderna(corta: bool) -> void:
	var negro := _de(&"pavon", [Color("2b2e32"), 0.55, 0.3])
	var acero := _de(&"pavon", [Color("33373b"), 0.42])
	var c := _de(&"plastico", [Color("84724f") if corta else Color("44473a")])
	var pic := _de(&"picado", [Color("6e5f42") if corta else Color("363930")])
	var goma := _de(&"plastico", [Color("1d1f21")])
	var boca := -0.300 if corta else -0.440
	var g0 := -0.130 if corta else -0.200
	# Cajón de arriba y de abajo, con la unión marcada
	_p([[0.048, 0.0020], [0.048, 0.0300, 0.003], [0.060, 0.0330, 0.003], [0.300, 0.0330, 0.002], [0.328, 0.0280, 0.008], [0.336, 0.0180, 0.004], [0.336, 0.0020]], 0.0380, negro, 0.0030)
	_p([[0.052, 0.0016], [0.336, 0.0016], [0.342, -0.0060, 0.004], [0.330, -0.0200, 0.006], [0.268, -0.0240, 0.003], [0.200, -0.0220, 0.003], [0.172, -0.0240, 0.004], [0.166, -0.0480, 0.003], [0.092, -0.0400, 0.003], [0.086, -0.0180, 0.004], [0.052, -0.0140, 0.003]], 0.0340, negro, 0.0030)
	_placa(Vector2(0.194, 0.0018), Vector2(0.284, 0.0010), 0.0191, negro, Color(0.12, 0.12, 0.12))
	# Ventana, tapa, deflector, empujador, pasadores y selector
	_p([[0.108, 0.0080, 0.003], [0.166, 0.0080, 0.003], [0.166, 0.0230, 0.003], [0.108, 0.0230, 0.003]], 0.0010, acero, 0.0, 0.0189, Color(0.16, 0.16, 0.16))
	_p([[0.112, 0.0110, 0.002], [0.162, 0.0110, 0.002], [0.162, 0.0200, 0.002], [0.112, 0.0200, 0.002]], 0.0012, _de(&"pavon", [Color("8a8e92"), 0.32, 0.6]), 0.0, 0.0190, Color(0.40, 0.40, 0.40))
	_p([[0.110, 0.0040, 0.001], [0.164, 0.0040, 0.001], [0.164, 0.0078, 0.001], [0.110, 0.0078, 0.001]], 0.0030, negro, 0.0006, 0.0196)
	_p([[0.170, 0.0100, 0.003], [0.186, 0.0130, 0.004], [0.182, 0.0250, 0.004], [0.170, 0.0240, 0.002]], 0.0080, negro, 0.0024, 0.0190)
	for t: Array in [[0.070, -0.0060, 0.0030], [0.318, -0.0060, 0.0030], [0.216, -0.0110, 0.0020], [0.248, -0.0100, 0.0020]]:
		_tornillo(t[0], t[1], t[2], 0.0176, acero, t[2] > 0.0025)
	_tornillo(0.286, -0.0050, 0.0050, 0.0180, acero)
	_p([[0.264, -0.0080, 0.002], [0.290, -0.0090, 0.002], [0.290, -0.0020, 0.002], [0.264, -0.0040, 0.001]], 0.0030, acero, 0.0008, -0.0190)
	_tornillo(0.184, -0.0140, 0.0040, 0.0182, acero)
	_p([[0.322, 0.0280, 0.001], [0.346, 0.0270, 0.002], [0.348, 0.0330, 0.002], [0.322, 0.0350, 0.001]], 0.0340, acero, 0.0014)
	# Cañón: bloque de gas, tubo y apagallamas
	_t([[boca - 0.004, 0.0078], [g0 - 0.030, 0.0084], [g0 - 0.029, 0.0098], [g0 + 0.02, 0.0098]], 0.0, acero)
	_apagallamas(boca - 0.045, boca, 0.0, 0.0115 if not corta else 0.0145, acero)
	_guardamanos(g0, 0.050, 0.0240, -0.0270, 0.0260, c, goma, 4 if corta else 6)
	m.poner(Perfil.riel(g0 + 0.004, 0.300, 0.0262 if corta else 0.0262, 0.0205), negro)
	_l([[-0.0070, 0.0240], [0.0070, 0.0240], [0.0070, 0.0335], [-0.0070, 0.0335]], 0.050, 0.300, negro, 0.0)
	if corta:
		# Empuñadura de adelante, corta y en ángulo
		_p([[-0.070, -0.0250], [-0.020, -0.0250], [-0.026, -0.0560, 0.008], [-0.034, -0.0950, 0.006], [-0.060, -0.0920, 0.006], [-0.056, -0.0520, 0.010]], 0.0240, c, 0.0060)
	else:
		_p([[-0.185, 0.0], [-0.225, 0.0], [-0.222, 0.0250, 0.003], [-0.190, 0.0250, 0.003]], 0.0180, acero, 0.0024)
	# Cargador
	if tambor:
		_tambor_doble(0.130, -0.0700, 0.0620, _de(&"plastico", [Color("2a2c2e")]))
	else:
		_cargador(0.130, -0.0360, 0.215 if grande else 0.150, 0.0600, 0.0245, 0.52 if grande else 0.38, _de(&"plastico", [Color("5d5138")]) if corta else acero, 0.06, 6 if grande else 4)
	_mango(0.292, -0.0220, c, pic)
	_disparador(0.284, -0.0200, negro, acero, 0.082)
	# Tubo del resorte y culata de tres puntos con su hueco
	_t([[0.334, 0.0165], [0.344, 0.0165], [0.345, 0.0142], [0.480 if corta else 0.520, 0.0142]], 0.0060, negro, 20)
	var f := 0.520 if corta else 0.588
	_p([[f - 0.120, 0.0250, 0.004], [f, 0.0250, 0.003], [f, -0.0800, 0.004], [f - 0.026, -0.0800, 0.006], [f - 0.050, -0.0300, 0.014], [f - 0.108, -0.0140, 0.006], [f - 0.124, -0.0060, 0.004]], 0.0330, c, 0.0070)
	_placa(Vector2(f - 0.055, 0.0040), Vector2(0.060, 0.0050), 0.0166, c, Color(0.10, 0.10, 0.10))
	_p([[f - 0.092, -0.0150, 0.003], [f - 0.060, -0.0250, 0.003], [f - 0.066, -0.0320, 0.003], [f - 0.094, -0.0220, 0.003]], 0.0120, negro, 0.0020)
	_p([[f - 0.001, 0.0240, 0.003], [f + 0.012, 0.0220, 0.004], [f + 0.012, -0.0780, 0.004], [f - 0.001, -0.0790, 0.003]], 0.0320, goma, 0.0050)
	for k in 5:
		_placa(Vector2(f + 0.0122, 0.006 - k * 0.0170), Vector2(0.0006, 0.0060), 0.0115, goma, Color(0.18, 0.18, 0.18), 0.0, [1.0], 0.0230)
	if corta:
		_punto_rojo(0.115, 0.165, 0.070, 0.0330, negro)
	else:
		_punto_rojo(0.100, 0.170, 0.068, 0.0330, negro)


## Los de chapa y madera: el viejo de cargador curvo, y el de combate, más largo y de cargador recto.
func _de_madera(largo: bool) -> void:
	var acero := _de(&"pavon", [Color("2e3134") if largo else Color("34352f"), 0.50, 0.35])
	var usado := _de(&"pavon", [Color("6b6f72"), 0.40, 0.5])
	var madera := _de(&"nogal", [Color("5c3a20") if largo else Color("8a4a1e")])
	var goma := _de(&"plastico", [Color("1d1f21")]) if largo else acero
	var boca := -0.540 if largo else -0.440
	# Cajón de chapa y su tapa abombada con nervios
	_p([[0.040, -0.0300, 0.003], [0.040, 0.0120], [0.346, 0.0120], [0.350, -0.0120, 0.004], [0.340, -0.0300, 0.005]], 0.0330, acero, 0.0022)
	_l([[-0.0170, 0.0100], [0.0170, 0.0100], [0.0170, 0.0230, 0.004], [0.0110, 0.0350, 0.008], [-0.0110, 0.0350, 0.008], [-0.0170, 0.0230, 0.004]], 0.076, 0.346, acero, 0.0024)
	for k in 5 if not largo else 0:
		m.poner(Perfil.extruir(Perfil.redondo([[-0.0176, 0.0120], [0.0176, 0.0120], [0.0176, 0.0232, 0.004], [0.0115, 0.0357, 0.008], [-0.0115, 0.0357, 0.008], [-0.0176, 0.0232, 0.004]], 3), 0.0050, 0.0012, Perfil.Eje.Y), acero, Transform3D(Basis(), Vector3(0, 0.196 + k * 0.026, 0)))
	_placa(Vector2(0.196, 0.0112), Vector2(0.300, 0.0014), 0.0167, acero, Color(0.10, 0.10, 0.10))
	# Ventana con el cerrojo claro, la manija y la palanca del seguro
	_p([[0.096, 0.0130, 0.002], [0.180, 0.0130, 0.002], [0.180, 0.0260, 0.003], [0.096, 0.0260, 0.003]], 0.0012, acero, 0.0, 0.0172, Color(0.07, 0.07, 0.07))
	_p([[0.100, 0.0150, 0.002], [0.152, 0.0150, 0.002], [0.152, 0.0240, 0.002], [0.100, 0.0240, 0.002]], 0.0014, usado, 0.0, 0.0173, Color(0.46, 0.46, 0.46))
	_barra(Vector3(0.0160, 0.158, 0.0190), Vector3(0.0400, 0.152, 0.0215), 0.0042, usado)
	m.poner(Molde.bola(0.0062, 0.0062, 0.0062), _de(&"metal", []), Transform3D(Basis(), Vector3(0.0410, 0.152, 0.0216)))
	_p([[0.182, 0.0040, 0.002], [0.286, -0.0060, 0.004], [0.292, -0.0140, 0.003], [0.278, -0.0150, 0.003], [0.180, -0.0040, 0.002]], 0.0026, acero, 0.0008, 0.0178)
	for t: Array in [[0.060, -0.0120, 0.0030], [0.076, -0.0200, 0.0024], [0.214, -0.0200, 0.0026], [0.262, -0.0200, 0.0026], [0.300, -0.0180, 0.0030], [0.322, -0.0060, 0.0024]]:
		_tornillo(t[0], t[1], t[2], 0.0171, acero)
	# Cañón, tubo de gas arriba y el bloque que los une
	_t([[boca - 0.004, 0.0078], [-0.20, 0.0086], [-0.199, 0.0096], [0.045, 0.0105]], 0.0, acero)
	var gas := boca + (0.150 if largo else 0.130)
	_t([[gas, 0.0080], [gas + 0.004, 0.0086], [0.060, 0.0086]], 0.0215, acero)
	_p([[gas - 0.016, -0.0110, 0.003], [gas + 0.012, -0.0110, 0.003], [gas + 0.020, 0.0300, 0.004], [gas + 0.002, 0.0320, 0.004], [gas - 0.018, 0.0060, 0.006]], 0.0200, acero, 0.0040)
	_apagallamas(boca - 0.045, boca, 0.0, 0.0125, acero, 4)
	_t([[boca + 0.012, 0.0036], [gas + 0.02, 0.0036]], -0.0150, acero, 10)
	# Guardamanos de madera: el de abajo con su panza y el de arriba sobre el tubo de gas
	_p([[-0.200, -0.0230, 0.004], [-0.200, 0.0060], [0.044, 0.0060], [0.044, -0.0290, 0.004], [-0.020, -0.0330, 0.040], [-0.120, -0.0320, 0.040]], 0.0440, madera, 0.0120)
	_l([[-0.0165, 0.0090], [0.0165, 0.0090], [0.0165, 0.0240, 0.006], [0.0095, 0.0340, 0.008], [-0.0095, 0.0340, 0.008], [-0.0165, 0.0240, 0.006]], -0.196, 0.030, madera, 0.0030)
	for y: float in [-0.204, 0.040]:
		_l([[-0.0225, -0.0240, 0.008], [0.0225, -0.0240, 0.008], [0.0225, 0.0100, 0.004], [0.0120, 0.0330, 0.008], [-0.0120, 0.0330, 0.008], [-0.0225, 0.0100, 0.004]], y - 0.005, y + 0.005, acero, 0.0014)
	for k in 3:
		_placa(Vector2(-0.150 + k * 0.052, -0.0050), Vector2(0.034, 0.0034), 0.0222, madera, Color(0.20, 0.20, 0.20))
	# Cargador
	if tambor:
		_tambor_doble(0.128, -0.0700, 0.0640, acero)
	elif largo:
		_cargador(0.128, -0.0240, 0.205 if grande else 0.125, 0.0720, 0.0250, 0.12, acero, 0.04, 5 if grande else 3)
	else:
		_cargador(0.126, -0.0240, 0.195, 0.0560, 0.0255, 0.86, acero, 0.10, 6)
	_p([[0.158, -0.0280, 0.002], [0.172, -0.0280, 0.002], [0.176, -0.0480, 0.003], [0.168, -0.0520, 0.003]], 0.0140, acero, 0.0016)
	_mango(0.296, -0.0260, madera if not largo else _de(&"plastico", [Color("26282a")]), _de(&"picado", [Color("6d3a18") if not largo else Color("222426")]), 0.086, 0.0280)
	_disparador(0.286, -0.0290, acero, usado, 0.076)
	# Culata
	if largo:
		_culata([[0.340, 0.0220, 0.004], [0.400, 0.0160, 0.030], [0.606, 0.0220, 0.004], [0.606, -0.0940, 0.006], [0.560, -0.0880, 0.020], [0.420, -0.0300, 0.050], [0.340, -0.0260, 0.004]], 0.0400, madera, goma, 0.606, 0.0220, -0.0940)
	else:
		_culata([[0.340, 0.0130, 0.004], [0.420, 0.0080, 0.030], [0.606, -0.0040, 0.004], [0.606, -0.0980, 0.006], [0.540, -0.0820, 0.020], [0.410, -0.0300, 0.050], [0.340, -0.0260, 0.004]], 0.0380, madera, goma, 0.606, -0.0040, -0.0980)
	_tornillo(0.366, -0.0060, 0.0036, 0.0196, usado, true)
	_barra(Vector3(-0.0200, 0.520, -0.0560), Vector3(-0.0200, 0.556, -0.0660), 0.0024, usado, 8)
	_alza(0.160 if largo else 0.060, 0.0320, 0.060, acero)
	_guion(boca + 0.050, -0.0060, 0.060, acero)


func _bullpup() -> void:
	var negro := _de(&"pavon", [Color("2b2e32"), 0.55, 0.3])
	var c := _de(&"plastico", [Color("565a41")])
	var pic := _de(&"picado", [Color("484c37")])
	var goma := _de(&"plastico", [Color("1d1f21")])
	# Una sola carcasa de plástico, del guardamanos a la cantonera
	_p([[-0.160, 0.0220, 0.006], [-0.150, 0.0290, 0.006], [0.200, 0.0330, 0.010], [0.300, 0.0400, 0.030], [0.466, 0.0400, 0.006], [0.470, -0.0800, 0.008], [0.400, -0.0820, 0.010], [0.376, -0.0560, 0.012], [0.272, -0.0500, 0.004], [0.262, -0.0360, 0.008], [0.150, -0.0320, 0.010], [0.060, -0.0360, 0.010], [-0.040, -0.0340, 0.012], [-0.156, -0.0280, 0.010]], 0.0480, c, 0.0100)
	_p([[-0.140, -0.0130, 0.004], [0.240, -0.0130, 0.004], [0.250, -0.0170, 0.003], [-0.140, -0.0170, 0.003]], 0.0484, c, 0.0, 0.0, Color(0.16, 0.16, 0.16))
	for k in 5:
		_p([[-0.128 + k * 0.024, -0.0040, 0.003], [-0.114 + k * 0.024, -0.0040, 0.003], [-0.110 + k * 0.024, 0.0120, 0.003], [-0.124 + k * 0.024, 0.0120, 0.003]], 0.0484, goma, 0.0, 0.0, Color(0.10, 0.10, 0.10))
	# Ventana atrás, carrillera, cantonera
	_p([[0.270, 0.0040, 0.003], [0.340, 0.0040, 0.003], [0.340, 0.0230, 0.003], [0.270, 0.0230, 0.003]], 0.0012, negro, 0.0, 0.0239, Color(0.08, 0.08, 0.08))
	_p([[0.276, 0.0070, 0.002], [0.318, 0.0070, 0.002], [0.318, 0.0200, 0.002], [0.276, 0.0200, 0.002]], 0.0016, _de(&"pavon", [Color("8a8e92"), 0.32, 0.6]), 0.0, 0.0240, Color(0.42, 0.42, 0.42))
	_p([[0.230, 0.0340, 0.004], [0.440, 0.0395, 0.004], [0.440, 0.0440, 0.006], [0.250, 0.0420, 0.010]], 0.0330, goma, 0.0050)
	_p([[0.468, 0.0380, 0.004], [0.484, 0.0350, 0.006], [0.484, -0.0760, 0.006], [0.468, -0.0790, 0.004]], 0.0440, goma, 0.0070)
	_t([[-0.355, 0.0084], [-0.158, 0.0094]], 0.0, negro)
	_t([[-0.250, 0.0062], [-0.158, 0.0062]], 0.0170, negro, 12)
	_p([[-0.262, -0.0100, 0.003], [-0.238, -0.0100, 0.003], [-0.238, 0.0240, 0.004], [-0.262, 0.0200, 0.004]], 0.0190, negro, 0.0030)
	_apagallamas(-0.400, -0.352, 0.0, 0.0140, negro)
	_mango(0.092, -0.0320, c, pic, 0.090, 0.0300)
	_disparador(0.084, -0.0320, c, negro, 0.074)
	_p([[-0.106, -0.0280], [-0.056, -0.0290], [-0.062, -0.0600, 0.010], [-0.072, -0.0900, 0.008], [-0.098, -0.0860, 0.008], [-0.096, -0.0520, 0.010]], 0.0260, c, 0.0070)
	if tambor:
		_tambor_doble(0.322, -0.0800, 0.0600, _de(&"plastico", [Color("2a2c2e")]))
	else:
		_cargador(0.322, -0.0460, 0.205 if grande else 0.135, 0.0600, 0.0250, 0.50 if grande else 0.36, negro, 0.06, 6 if grande else 4)
	_l([[-0.0080, 0.0260], [0.0080, 0.0260], [0.0080, 0.0390], [-0.0080, 0.0390]], -0.060, 0.200, negro, 0.0010)
	m.poner(Perfil.riel(-0.060, 0.200, 0.0375), negro)
	_tornillo(0.030, 0.0060, 0.0042, 0.0248, negro, true)
	_tornillo(0.210, 0.0060, 0.0042, 0.0248, negro, true)
	_punto_rojo(0.055, 0.115, 0.076, 0.0440, negro)


# --- Subfusiles ------------------------------------------------------------------------------

func _subfusil() -> void:
	var negro := _de(&"pavon", [Color("2b2e32"), 0.50, 0.35])
	var p := _de(&"plastico", [Color("2e3135")])
	var goma := _de(&"plastico", [Color("1c1e20")])
	# Tubo de chapa arriba y el armazón de plástico abajo
	_l([[-0.0190, -0.0020, 0.004], [0.0190, -0.0020, 0.004], [0.0200, 0.0160, 0.006], [0.0130, 0.0330, 0.008], [-0.0130, 0.0330, 0.008], [-0.0200, 0.0160, 0.006]], -0.100, 0.240, negro, 0.0026)
	_p([[0.020, 0.0030], [0.236, 0.0030], [0.240, -0.0160, 0.004], [0.228, -0.0240, 0.006], [0.104, -0.0240, 0.003], [0.098, -0.0600, 0.004], [0.042, -0.0580, 0.004], [0.036, -0.0220, 0.006], [0.020, -0.0180, 0.004]], 0.0340, p, 0.0040)
	_p([[-0.112, 0.0080, 0.004], [0.022, 0.0060, 0.002], [0.022, -0.0230, 0.004], [-0.020, -0.0320, 0.020], [-0.108, -0.0270, 0.010]], 0.0440, p, 0.0090)
	for k in 5:
		_placa(Vector2(-0.090 + k * 0.022, -0.0090), Vector2(0.0120, 0.0050), 0.0222, p, Color(0.10, 0.10, 0.10), 0.5)
	_t([[-0.196, 0.0082], [-0.105, 0.0092]], 0.0040, negro)
	_apagallamas(-0.240, -0.194, 0.0040, 0.0118, negro, 5)
	# Palanca de carga en su canal, ventana, selector
	_placa(Vector2(-0.030, 0.0250), Vector2(0.110, 0.0040), 0.0176, negro, Color(0.06, 0.06, 0.06), 0.0, [-1.0])
	_barra(Vector3(-0.0150, -0.070, 0.0250), Vector3(-0.0420, -0.074, 0.0270), 0.0046, negro)
	_p([[0.050, 0.0070, 0.002], [0.106, 0.0070, 0.002], [0.106, 0.0200, 0.002], [0.050, 0.0200, 0.002]], 0.0014, _de(&"pavon", [Color("7e8285"), 0.34, 0.55]), 0.0, 0.0198, Color(0.30, 0.30, 0.30))
	for t: Array in [[0.030, -0.0080, 0.0028], [0.126, -0.0100, 0.0024], [0.226, -0.0080, 0.0034]]:
		_tornillo(t[0], t[1], t[2], 0.0176, negro)
	_tornillo(0.196, -0.0100, 0.0056, 0.0184, negro)
	_p([[0.176, -0.0125, 0.002], [0.198, -0.0140, 0.002], [0.198, -0.0060, 0.002], [0.176, -0.0085, 0.001]], 0.0030, _de(&"liso", [Color("b03a28"), 0.5]), 0.0006, -0.0196)
	_mango(0.196, -0.0220, p, _de(&"picado", [Color("282b2e")]), 0.086)
	_disparador(0.188, -0.0220, p, negro, 0.070)
	_cargador(0.070, -0.0540, 0.245 if grande else 0.165, 0.0370, 0.0220, 0.34, negro, 0.02, 7 if grande else 4)
	# Culata que se recoge: dos varillas y la cantonera
	for x: float in [-0.0165, 0.0165]:
		_barra(Vector3(x, 0.200, 0.0120), Vector3(x, 0.432, 0.0070), 0.0044, negro)
	_p([[0.236, 0.0300, 0.004], [0.252, 0.0260, 0.004], [0.252, -0.0080, 0.004], [0.236, -0.0120, 0.004]], 0.0420, negro, 0.0040)
	_p([[0.424, 0.0240, 0.005], [0.440, 0.0260, 0.006], [0.442, -0.0760, 0.006], [0.428, -0.0740, 0.005], [0.424, -0.0100, 0.010]], 0.0360, goma, 0.0060)
	_alza(0.170, 0.0310, 0.058, negro)
	_guion(-0.090, 0.0060, 0.058, negro)


func _subfusil_45() -> void:
	var negro := _de(&"pavon", [Color("303336"), 0.48, 0.38])
	var c := _de(&"plastico", [Color("3a3e41")])
	var goma := _de(&"plastico", [Color("1c1e20")])
	# Cajón cuadrado con dos nervios, y abajo el armazón
	_l([[-0.0215, -0.0220, 0.003], [0.0215, -0.0220, 0.003], [0.0215, 0.0270, 0.005], [0.0140, 0.0340, 0.004], [-0.0140, 0.0340, 0.004], [-0.0215, 0.0270, 0.005]], -0.120, 0.260, negro, 0.0024)
	for z: float in [-0.0060, 0.0040]:
		_placa(Vector2(0.080, z), Vector2(0.330, 0.0030), 0.0217, negro, Color(0.28, 0.28, 0.28))
	_p([[0.004, -0.0200], [0.250, -0.0200], [0.254, -0.0360, 0.005], [0.236, -0.0460, 0.006], [0.074, -0.0460, 0.004], [0.068, -0.0800, 0.004], [0.010, -0.0780, 0.004], [0.004, -0.0420, 0.004]], 0.0370, c, 0.0040)
	# Camisa del cañón con agujeros
	_t([[-0.212, 0.0170], [-0.210, 0.0182], [-0.122, 0.0182], [-0.118, 0.0200], [-0.112, 0.0200]], 0.0040, negro, 24)
	for fila in 6:
		var a := TAU * fila / 6.0 + 0.26
		for k in 3:
			var agujero := Perfil.torno([[0.0, 0.0046], [0.0004, 0.0046]], 12, Vector2.ZERO, 1.0, Color(0.05, 0.05, 0.05))
			m.poner(agujero, negro, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.0040)) * Transform3D(Basis(), Vector3(0, 0.0180, 0.192 - k * 0.026)))
	_t([[-0.258, 0.0090], [-0.208, 0.0096]], 0.0040, negro)
	_boca(-0.2600, 0.0040, 0.0094, 0.0062, negro)
	_p([[0.040, 0.0080, 0.002], [0.106, 0.0080, 0.002], [0.106, 0.0240, 0.003], [0.040, 0.0240, 0.003]], 0.0014, _de(&"pavon", [Color("7e8285"), 0.34, 0.55]), 0.0, 0.0213, Color(0.30, 0.30, 0.30))
	_placa(Vector2(-0.030, 0.0200), Vector2(0.120, 0.0040), 0.0216, negro, Color(0.06, 0.06, 0.06), 0.0, [-1.0])
	_barra(Vector3(-0.0190, -0.060, 0.0200), Vector3(-0.0460, -0.064, 0.0220), 0.0050, negro)
	for t: Array in [[0.020, -0.0300, 0.0030], [0.100, -0.0320, 0.0026], [0.236, -0.0300, 0.0036]]:
		_tornillo(t[0], t[1], t[2], 0.0192, negro, t[2] > 0.0032)
	_p([[0.176, -0.0340, 0.002], [0.200, -0.0360, 0.002], [0.200, -0.0280, 0.002], [0.176, -0.0300, 0.001]], 0.0030, _de(&"liso", [Color("b03a28"), 0.5]), 0.0006, -0.0200)
	_mango(0.202, -0.0420, c, _de(&"picado", [Color("2f3235")]), 0.086, 0.0285)
	_disparador(0.194, -0.0430, c, negro, 0.072)
	_cargador(0.040, -0.0740, 0.225 if grande else 0.150, 0.0440, 0.0260, 0.05, negro, 0.02, 6 if grande else 4)
	# Empuñadura de adelante
	_p([[-0.108, -0.0200], [-0.058, -0.0200], [-0.062, -0.0520, 0.010], [-0.072, -0.0920, 0.008], [-0.100, -0.0900, 0.008], [-0.098, -0.0500, 0.010]], 0.0270, c, 0.0070)
	# Culata plegable de varilla
	for x: float in [-0.0180, 0.0180]:
		_barra(Vector3(x, 0.240, 0.0060), Vector3(x, 0.462, -0.0060), 0.0044, negro)
		_barra(Vector3(x, 0.262, -0.0300), Vector3(x, 0.462, -0.0700), 0.0040, negro)
	_tornillo(0.254, 0.0000, 0.0080, 0.0235, negro, true)
	_p([[0.456, 0.0120, 0.005], [0.474, 0.0120, 0.006], [0.476, -0.0860, 0.006], [0.460, -0.0840, 0.005]], 0.0440, goma, 0.0070)
	_alza(0.200, 0.0320, 0.056, negro)
	_guion(-0.096, 0.0160, 0.056, negro)


## Del tamaño de una pistola grande: el cargador entra por la empuñadura.
func _compacto() -> void:
	var negro := _de(&"pavon", [Color("2b2e32"), 0.48, 0.38])
	var p := _de(&"plastico", [Color("33363a")])
	_l([[-0.0165, -0.0040, 0.003], [0.0165, -0.0040, 0.003], [0.0175, 0.0140, 0.004], [0.0120, 0.0270, 0.006], [-0.0120, 0.0270, 0.006], [-0.0175, 0.0140, 0.004]], -0.100, 0.170, negro, 0.0022)
	for k in 6:
		_placa(Vector2(0.158 - k * 0.0050, 0.0110), Vector2(0.0020, 0.0220), 0.0171, negro, Color(0.16, 0.16, 0.16))
	# Armazón y mango en una silueta
	_p([[-0.106, -0.0030], [0.172, -0.0030], [0.176, -0.0140, 0.004], [0.150, -0.0240, 0.006], [0.112, -0.0260, 0.010], [0.110, -0.0600, 0.010], [0.122, -0.1260, 0.004], [0.080, -0.1300, 0.004], [0.066, -0.0560, 0.006], [0.058, -0.0240, 0.006], [-0.016, -0.0240, 0.006], [-0.104, -0.0240, 0.004]], 0.0320, p, 0.0048)
	_p([[0.076, -0.0380, 0.005], [0.103, -0.0360, 0.005], [0.103, -0.0620, 0.010], [0.112, -0.1180, 0.004], [0.086, -0.1210, 0.004], [0.075, -0.0620, 0.008]], 0.0334, _de(&"picado", [Color("2b2e31")]), 0.0012)
	_t([[-0.168, 0.0084], [-0.140, 0.0084], [-0.139, 0.0104], [-0.096, 0.0104]], 0.0080, negro)
	_boca(-0.1700, 0.0080, 0.0084, 0.0052, negro)
	for k in 4:
		_t([[-0.1660 + k * 0.0062, 0.0092], [-0.1630 + k * 0.0062, 0.0092]], 0.0080, negro)
	_p([[0.010, 0.0040, 0.002], [0.062, 0.0040, 0.002], [0.062, 0.0170, 0.002], [0.010, 0.0170, 0.002]], 0.0014, _de(&"pavon", [Color("7e8285"), 0.34, 0.55]), 0.0, 0.0172, Color(0.32, 0.32, 0.32))
	_p([[-0.030, 0.0260, 0.002], [-0.004, 0.0260, 0.002], [-0.008, 0.0340, 0.003], [-0.026, 0.0340, 0.003]], 0.0130, negro, 0.0020)
	for t: Array in [[-0.080, -0.0130, 0.0030], [0.130, -0.0130, 0.0028]]:
		_tornillo(t[0], t[1], t[2], 0.0166, negro, true)
	_disparador(0.072, -0.0220, p, negro, 0.076)
	_cargador(0.101, -0.1240, 0.120 if grande else 0.052, 0.0340, 0.0225, 0.0, negro, -0.17, 4 if grande else 1)
	# Empuñadura que se dobla, adelante
	_p([[-0.092, -0.0230], [-0.048, -0.0230], [-0.052, -0.0500, 0.008], [-0.060, -0.0860, 0.006], [-0.086, -0.0840, 0.006], [-0.084, -0.0480, 0.008]], 0.0240, p, 0.0060)
	for x: float in [-0.0145, 0.0145]:
		_barra(Vector3(x, 0.150, 0.0100), Vector3(x, 0.326, 0.0060), 0.0038, negro)
	_p([[0.318, 0.0200, 0.004], [0.334, 0.0200, 0.005], [0.336, -0.0540, 0.005], [0.322, -0.0520, 0.004]], 0.0330, _de(&"plastico", [Color("1c1e20")]), 0.0056)
	_miras_cortas(0.044, 0.140, -0.080, 0.0260, negro)


# --- Ametralladoras ---------------------------------------------------------------------------

func _ametralladora(pesada: bool) -> void:
	var g := 1.14 if pesada else 1.0
	var negro := _de(&"pavon", [Color("2c2f32"), 0.50, 0.35])
	var c := _de(&"plastico", [Color("4b4f38") if pesada else Color("3b3d36")])
	var goma := _de(&"plastico", [Color("1c1e20")])
	var boca := -0.575 if pesada else -0.515
	# Cajón remachado y la tapa de alimentación con sus nervios
	_p([[0.000, -0.0380, 0.003], [0.000, 0.0280, 0.004], [0.356, 0.0280, 0.003], [0.362, -0.0200, 0.004], [0.340, -0.0380, 0.006]], 0.0470 * g, negro, 0.0026)
	_p([[0.018, 0.0270], [0.030, 0.0470, 0.006], [0.236, 0.0500, 0.006], [0.272, 0.0400, 0.010], [0.276, 0.0270]], 0.0500 * g, c, 0.0060)
	for k in 3:
		_placa(Vector2(0.070 + k * 0.060, 0.0380), Vector2(0.046, 0.0050), 0.0252 * g, c, Color(0.26, 0.26, 0.26))
	for k in 6:
		_tornillo(0.020 + k * 0.062, -0.0300, 0.0022, 0.0240 * g, negro)
	for t: Array in [[0.026, 0.0160, 0.0046], [0.338, 0.0100, 0.0040]]:
		_tornillo(t[0], t[1], t[2], 0.0246 * g, negro, true)
	# Cañón pesado con aletas, tubo de gas, asa
	_t([[boca - 0.004, 0.0090 * g], [-0.250, 0.0100 * g], [-0.249, 0.0122 * g], [0.002, 0.0135 * g]], 0.0060, negro)
	for k in 9:
		_t([[-0.236 + k * 0.0190, 0.0165 * g], [-0.2305 + k * 0.0190, 0.0165 * g]], 0.0060, negro, 20)
	_t([[-0.400, 0.0068], [-0.398, 0.0078], [0.002, 0.0084]], -0.0240, negro, 14)
	_p([[-0.408, -0.0330, 0.004], [-0.376, -0.0330, 0.004], [-0.370, 0.0160, 0.004], [-0.398, 0.0180, 0.004]], 0.0220 * g, negro, 0.0040)
	_apagallamas(boca - 0.045, boca, 0.0060, 0.0150 * g, negro, 5)
	_p([[-0.206, -0.0100, 0.004], [0.004, -0.0100, 0.004], [0.004, -0.0420, 0.006], [-0.080, -0.0470, 0.030], [-0.200, -0.0400, 0.012]], 0.0500 * g, c, 0.0110)
	for k in 5:
		_placa(Vector2(-0.176 + k * 0.034, -0.0250), Vector2(0.0220, 0.0050), 0.0252 * g, c, Color(0.12, 0.12, 0.12))
	# El asa, volcada a un lado para que no tape las miras
	var vuelca := Transform3D(Basis(Vector3.UP, 1.05), Vector3(0.0100, 0, 0.0060))
	m.poner(Perfil.tira(Perfil.linea([[-0.034, 0.0000], [-0.036, 0.0420, 0.010], [-0.020, 0.0600, 0.012], [0.070, 0.0600, 0.010]]), 0.0060, 0.0060), negro, vuelca)
	m.poner(Perfil.torno([[-0.006, 0.0080], [-0.004, 0.0096], [0.074, 0.0096], [0.076, 0.0080]], 14, Vector2(0, 0.0600)), c, vuelca)
	# Caja de la cinta, colgada del lado izquierdo, y las balas que suben
	var lona := _de(&"lona", [Color("5a5b3f")]) if not pesada else _de(&"plastico", [Color("454b33")])
	_p([[0.066, -0.0420, 0.006], [0.198, -0.0420, 0.006], [0.202, -0.1620 * g, 0.012], [0.070, -0.1660 * g, 0.012]], 0.0900, lona, 0.0100, -0.0100)
	_p([[0.060, -0.0370, 0.003], [0.204, -0.0370, 0.003], [0.204, -0.0520, 0.003], [0.060, -0.0520, 0.003]], 0.0940, negro, 0.0020, -0.0100)
	_p([[0.118, -0.0480, 0.002], [0.146, -0.0480, 0.002], [0.146, -0.0820, 0.004], [0.118, -0.0820, 0.004]], 0.0960, negro, 0.0010, -0.0100)
	var vaina := Perfil.torno([[0.0, 0.0054], [0.0010, 0.0060], [0.0400, 0.0058], [0.0440, 0.0040], [0.0500, 0.0040], [0.0600, 0.0010]], 10, Vector2.ZERO, 1.0, Color.WHITE)
	for k in 7:
		var z := 0.0260 - k * 0.0118
		var x := -0.0250 * g - 0.0100 * sin(k * 0.55)
		m.poner(vaina, _de(&"laton", []), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, 0.166, z)))
		_t([[0.122, 0.0068], [0.136, 0.0068]], z, negro, 8, x)
	_barra(Vector3(0.0220 * g, 0.208, -0.0040), Vector3(0.0520 * g, 0.212, -0.0060), 0.0056, negro)
	_mango(0.334, -0.0330, c, _de(&"picado", [Color("3d412e") if pesada else Color("2f312b")]), 0.088, 0.0290)
	_disparador(0.324, -0.0370, negro, negro, 0.076)
	_culata([[0.356, 0.0240, 0.006], [0.470, 0.0220, 0.020], [0.652, 0.0280, 0.004], [0.652, -0.0960, 0.006], [0.600, -0.0960, 0.012], [0.560, -0.0500, 0.030], [0.470, -0.0340, 0.020], [0.356, -0.0320, 0.004]], 0.0420, c, goma, 0.652, 0.0280, -0.0960)
	_placa(Vector2(0.520, -0.0060), Vector2(0.090, 0.0070), 0.0212, c, Color(0.14, 0.14, 0.14))
	# Bípode recogido
	grupo = &"bipode"
	for lado: float in [-1.0, 1.0]:
		_barra(Vector3(lado * 0.0100, -0.388, -0.0300), Vector3(lado * 0.0230, -0.180, -0.0560), 0.0062, negro)
		_p([[-0.190, -0.0520, 0.004], [-0.166, -0.0520, 0.004], [-0.160, -0.0660, 0.004], [-0.190, -0.0680, 0.004]], 0.0130, negro, 0.0030, lado * 0.0240)
	grupo = &""
	_alza(0.250, 0.0480, 0.074, negro)
	_guion(boca + 0.090, 0.0080, 0.074, negro)


# --- Escopetas y la de palanca -------------------------------------------------------------------

func _escopeta(automatica: bool) -> void:
	var acero := _de(&"pavon", [Color("2f3235"), 0.38, 0.45])
	var c: Material = _de(&"plastico", [Color("2b2d2f")]) if automatica else _de(&"nogal", [Color("6a4224")])
	var goma := _de(&"plastico", [Color("2a1f1a")])
	_p([[0.056, -0.0330, 0.004], [0.056, 0.0300, 0.004], [0.250, 0.0320, 0.008], [0.318, 0.0200, 0.012], [0.330, -0.0060, 0.006], [0.322, -0.0330, 0.006]], 0.0390, acero, 0.0060)
	_p([[0.110, 0.0010, 0.004], [0.190, 0.0010, 0.004], [0.190, 0.0220, 0.005], [0.110, 0.0220, 0.005]], 0.0014, _de(&"pavon", [Color("85898c"), 0.30, 0.6]), 0.0, 0.0193, Color(0.36, 0.36, 0.36))
	_p([[0.090, -0.0342, 0.004], [0.200, -0.0342, 0.004], [0.200, -0.0320], [0.090, -0.0320]], 0.0260, acero, 0.0, 0.0, Color(0.10, 0.10, 0.10))
	# Cañón, cinta ventilada, tubo de los cartuchos y su tapón
	_t([[-0.578, 0.0112], [-0.560, 0.0118], [0.060, 0.0134]], 0.0160, acero, 22)
	_boca(-0.5800, 0.0160, 0.0114, 0.0092, acero)
	var fin := -0.460 if automatica else -0.400
	_t([[fin - 0.012, 0.0080], [fin - 0.009, 0.0122], [fin + 0.010, 0.0122], [fin + 0.012, 0.0112], [0.060, 0.0112]], -0.0140, acero, 20)
	for k in 5:
		_t([[fin - 0.007 + k * 0.0036, 0.0127], [fin - 0.0055 + k * 0.0036, 0.0127]], -0.0140, acero, 20, 0.0, Color(0.25, 0.25, 0.25))
	_p([[fin + 0.016, -0.0280, 0.004], [fin + 0.030, -0.0280, 0.004], [fin + 0.030, 0.0300, 0.004], [fin + 0.016, 0.0300, 0.004]], 0.0270, acero, 0.0060)
	_p([[-0.560, 0.0300], [0.200, 0.0330], [0.200, 0.0360], [-0.560, 0.0350]], 0.0070, acero, 0.0006)
	for k in 11:
		_placa(Vector2(-0.520 + k * 0.052, 0.0300), Vector2(0.034, 0.0022), 0.0036, acero, Color(0.05, 0.05, 0.05))
	# Corredera
	if automatica:
		_p([[-0.290, -0.0060, 0.006], [0.050, 0.0000, 0.004], [0.050, -0.0300, 0.006], [-0.060, -0.0360, 0.040], [-0.286, -0.0290, 0.008]], 0.0440, c, 0.0110)
		for k in 10:
			_placa(Vector2(-0.250 + k * 0.024, -0.0170), Vector2(0.0040, 0.0150), 0.0222, c, Color(0.24, 0.24, 0.24), 0.35)
		_barra(Vector3(0.0170, 0.150, 0.0130), Vector3(0.0420, 0.146, 0.0140), 0.0046, acero)
	else:
		_p([[-0.265, -0.0010, 0.008], [-0.060, -0.0010, 0.008], [-0.056, -0.0300, 0.010], [-0.160, -0.0350, 0.050], [-0.262, -0.0300, 0.010]], 0.0450, c, 0.0120)
		for k in 9:
			_placa(Vector2(-0.240 + k * 0.0200, -0.0160), Vector2(0.0034, 0.0180), 0.0227, c, Color(0.22, 0.22, 0.22))
		for x: float in [-0.0135, 0.0135]:
			_p([[-0.070, -0.0160], [0.070, -0.0160], [0.070, -0.0100], [-0.070, -0.0100]], 0.0022, acero, 0.0004, x)
	for t: Array in [[0.232, -0.0220, 0.0032], [0.292, -0.0200, 0.0032]]:
		_tornillo(t[0], t[1], t[2], 0.0202, acero)
	_disparador(0.306, -0.0320, acero, _de(&"pavon", [Color("8a8e92"), 0.30, 0.6]), 0.074)
	if automatica:
		_mango(0.326, -0.0270, c, _de(&"picado", [Color("232527")]), 0.086, 0.0290)
		_culata([[0.318, 0.0160, 0.006], [0.440, 0.0060, 0.030], [0.656, 0.0060, 0.004], [0.656, -0.1000, 0.006], [0.590, -0.0920, 0.020], [0.440, -0.0400, 0.050], [0.350, -0.0300, 0.006], [0.322, -0.0300, 0.004]], 0.0400, c, goma, 0.656, 0.0060, -0.1000)
	else:
		_culata([[0.314, 0.0160, 0.006], [0.360, 0.0060, 0.030], [0.430, -0.0060, 0.030], [0.656, -0.0040, 0.004], [0.656, -0.1080, 0.006], [0.590, -0.1000, 0.020], [0.450, -0.0560, 0.050], [0.400, -0.0480, 0.030], [0.322, -0.0320, 0.006]], 0.0400, c, goma, 0.656, -0.0040, -0.1080)
		_placa(Vector2(0.392, -0.0230), Vector2(0.046, 0.0200), 0.0203, _de(&"picado", [Color("55351d")]), Perfil.BASE, -0.22)
	# Alza baja y la perla de latón
	_p([[0.088, 0.0330], [0.112, 0.0330], [0.110, 0.0440, 0.002], [0.098, 0.0440, 0.002]], 0.0200, acero, 0.0010)
	for x: float in [-0.0072, 0.0072]:
		_p([[0.098, 0.0420], [0.108, 0.0420], [0.108, 0.0476, 0.001], [0.100, 0.0476, 0.001]], 0.0072, acero, 0.0006, x)
	_p([[-0.572, 0.0340], [-0.556, 0.0340], [-0.558, 0.0430, 0.002], [-0.568, 0.0430, 0.002]], 0.0050, acero, 0.0006)
	m.poner(Molde.bola(0.0032, 0.0032, 0.0036), _de(&"laton", []), Transform3D(Basis(), Vector3(0, -0.565, 0.0440)))


func _doble() -> void:
	var acero := _de(&"pavon", [Color("2f3235"), 0.34, 0.5])
	var plata := _de(&"pavon", [Color("878b8f"), 0.30, 0.6])
	var madera := _de(&"nogal", [Color("6e3f1e")])
	var goma := _de(&"plastico", [Color("2a1f1a")])
	_p([[0.044, -0.0290, 0.004], [0.044, 0.0220, 0.003], [0.070, 0.0290, 0.006], [0.190, 0.0270, 0.010], [0.222, 0.0080, 0.010], [0.224, -0.0290, 0.006]], 0.0440, plata, 0.0060)
	# Filete grabado en la báscula
	for t: Array in [[0.130, 0.0140, 0.130], [0.130, -0.0210, 0.140]]:
		_placa(Vector2(t[0], t[1]), Vector2(t[2], 0.0010), 0.0221, plata, Color(0.14, 0.14, 0.14))
	_tornillo(0.066, -0.0110, 0.0060, 0.0226, plata, true)
	_tornillo(0.182, -0.0080, 0.0034, 0.0226, plata, true)
	for x: float in [-0.0125, 0.0125]:
		m.poner(Perfil.torno([[-0.438, 0.0116], [-0.436, 0.0122], [-0.10, 0.0128], [0.050, 0.0150]], 22, Vector2(x, 0.0120)), acero)
		m.poner(Perfil.torno([[-0.4400, 0.0108], [-0.4385, 0.0116]], 22, Vector2(x, 0.0120)), acero)
		m.poner(Perfil.torno([[-0.4404, 0.0092], [-0.4400, 0.0092]], 18, Vector2(x, 0.0120), 1.0, Color(0.02, 0.02, 0.02)), acero)
		_p([[0.196, 0.0240, 0.002], [0.206, 0.0230, 0.002], [0.224, 0.0310, 0.003], [0.219, 0.0350, 0.002], [0.202, 0.0300, 0.004]], 0.0060, acero, 0.0010, x * 0.75)
	_p([[-0.432, 0.0210], [0.060, 0.0230], [0.060, 0.0278], [-0.432, 0.0262]], 0.0070, acero, 0.0008)
	_p([[-0.200, -0.0010, 0.006], [0.046, 0.0000], [0.046, -0.0300, 0.004], [-0.080, -0.0330, 0.040], [-0.186, -0.0210, 0.016]], 0.0460, madera, 0.0130)
	_p([[-0.090, -0.0325, 0.003], [-0.050, -0.0335, 0.003], [-0.050, -0.0300], [-0.090, -0.0290]], 0.0140, plata, 0.0010)
	_culata([[0.214, 0.0200, 0.008], [0.262, 0.0020, 0.030], [0.330, -0.0120, 0.030], [0.538, -0.0060, 0.004], [0.538, -0.1100, 0.006], [0.470, -0.1000, 0.020], [0.340, -0.0560, 0.050], [0.290, -0.0480, 0.030], [0.220, -0.0290, 0.006]], 0.0400, madera, goma, 0.538, -0.0060, -0.1100)
	_placa(Vector2(0.284, -0.0230), Vector2(0.044, 0.0200), 0.0203, _de(&"picado", [Color("57331a")]), Perfil.BASE, -0.24)
	_disparador(0.226, -0.0280, acero, plata, 0.084)
	_gatillo(0.184, -0.0280, plata, 0.0190)
	m.poner(Molde.bola(0.0036, 0.0036, 0.0042), _de(&"laton", []), Transform3D(Basis(), Vector3(0, -0.428, 0.0300)))
	_p([[0.106, 0.0270], [0.130, 0.0270], [0.128, 0.0366, 0.002], [0.118, 0.0366, 0.002]], 0.0190, acero, 0.0010)
	for x: float in [-0.0070, 0.0070]:
		_p([[0.118, 0.0350], [0.127, 0.0350], [0.127, 0.0406, 0.001], [0.120, 0.0406, 0.001]], 0.0068, acero, 0.0006, x)


func _palanca() -> void:
	var acero := _de(&"pavon", [Color("2f3235"), 0.34, 0.5])
	var bronce := _de(&"pavon", [Color("9a7a3e"), 0.34, 0.6])
	var madera := _de(&"nogal", [Color("7a4520")])
	_p([[0.040, -0.0330, 0.003], [0.040, 0.0300, 0.004], [0.200, 0.0310, 0.004], [0.244, 0.0220, 0.008], [0.250, -0.0330, 0.004]], 0.0330, bronce, 0.0036)
	_p([[0.110, 0.0050, 0.004], [0.166, 0.0050, 0.004], [0.166, 0.0200, 0.004], [0.110, 0.0200, 0.004]], 0.0012, acero, 0.0, 0.0165, Color(0.16, 0.16, 0.16))
	for t: Array in [[0.060, -0.0200, 0.0030], [0.150, -0.0220, 0.0034], [0.226, 0.0060, 0.0036]]:
		_tornillo(t[0], t[1], t[2], 0.0171, acero, true)
	# Cañón de ocho caras y el tubo de los cartuchos
	var ocho: Array = []
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		ocho.append([cos(a) * 0.0112, 0.0180 + sin(a) * 0.0112])
	_l(ocho, -0.518, 0.044, acero, 0.0010)
	_boca(-0.5200, 0.0180, 0.0094, 0.0062, acero)
	_t([[-0.486, 0.0070], [-0.483, 0.0094], [0.044, 0.0094]], -0.0060, acero, 18)
	_p([[-0.224, 0.0100, 0.004], [0.042, 0.0140, 0.004], [0.042, -0.0290, 0.004], [-0.080, -0.0250, 0.040], [-0.224, -0.0200, 0.006]], 0.0390, madera, 0.0110)
	for y: float in [-0.226, -0.460]:
		_p([[y - 0.006, -0.0210, 0.005], [y + 0.006, -0.0210, 0.005], [y + 0.006, 0.0310, 0.005], [y - 0.006, 0.0310, 0.005]], 0.0300 if y < -0.3 else 0.0400, acero, 0.0060)
	_culata([[0.240, 0.0190, 0.006], [0.290, 0.0000, 0.030], [0.340, -0.0120, 0.030], [0.558, -0.0100, 0.004], [0.558, -0.1040, 0.006], [0.490, -0.0960, 0.020], [0.350, -0.0540, 0.050], [0.300, -0.0440, 0.030], [0.246, -0.0320, 0.006]], 0.0370, madera, bronce, 0.558, -0.0100, -0.1040)
	# La palanca, con su aro grande para la mano
	_cinta([[0.086, -0.0320], [0.120, -0.0380, 0.010], [0.180, -0.0390, 0.006], [0.206, -0.0560, 0.010], [0.236, -0.0780, 0.020], [0.306, -0.0900, 0.018], [0.326, -0.0660, 0.016], [0.300, -0.0480, 0.010], [0.236, -0.0390]], 0.0110, 0.0046, acero)
	_gatillo(0.196, -0.0320, acero, 0.0180)
	_p([[0.234, 0.0180, 0.003], [0.246, 0.0140, 0.003], [0.254, 0.0280, 0.004], [0.266, 0.0340, 0.002], [0.262, 0.0390, 0.002], [0.246, 0.0340, 0.004]], 0.0070, acero, 0.0010)
	_barra(Vector3(0.0170, 0.196, -0.0100), Vector3(0.0170, 0.214, -0.0100), 0.0026, acero, 8)
	_alza(0.020, 0.0270, 0.052, acero)
	_p([[-0.500, 0.0280], [-0.478, 0.0280], [-0.482, 0.0360, 0.003], [-0.489, 0.0520], [-0.492, 0.0520]], 0.0034, acero, 0.0005)
