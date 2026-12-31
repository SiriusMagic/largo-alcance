class_name Quinta
extends Casa
## La casa de la orilla: un salón con vidrio al río, un cuarto que no se ve desde el agua y una puerta atrás. También lo que la rodea: la
## terraza, el muelle con su farol, el cobertizo de los botes y la luz que cae sobre el agua. Su frente (+Z) mira al río.

const MITAD := Vector2(7.0, 4.5)          ## medio ancho y medio fondo
const ALTO := 2.75
const TERRAZA := 3.4                      ## cuánto sale
const VIDRIOS: Array = [[-2.95, 1.0], [1.25, 5.2]]
const TABIQUE := -3.05                    ## la pared que tapa el cuarto
## Por dónde anda la gente adentro, en metros de la casa: cuarto, ventana izquierda, ventana derecha, mesa, puerta de atrás y afuera
const CUARTO := Vector2(-5.2, 2.2)
const VENTANA_A := Vector2(-1.1, 2.6)
const VENTANA_B := Vector2(3.1, 2.7)
const MESA := Vector2(3.7, -1.6)
const PUERTA_ATRAS := Vector2(4.2, -4.3)
const PATIO := Vector2(4.2, -6.6)

var cristales: Array[Cristal] = []
var luces: Array = []                     ## [lugar, metros, cuánto]: lo que alumbra a quien pase
var muelle_en := 0.0                      ## a qué altura están las tablas


func asentar(m: Mundo) -> void:
	mundo = m
	lleva = []
	position = Vector3(Selva.QUINTA.x, m.altura(Selva.QUINTA.x, Selva.QUINTA.y) + 0.62, Selva.QUINTA.y)
	rotation.y = -PI * 0.5


## De metros de la casa a la planta del mundo.
func planta(p: Vector2) -> Vector2:
	var q := to_global(Vector3(p.x, 0, p.y))
	return Vector2(q.x, q.z)


func puerta() -> Vector3:
	return Vector3(0, -9999, 0)


func adentro(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < MITAD.x and absf(l.z) < MITAD.y and l.y > -1.0 and l.y < ALTO + 0.3


func _ready() -> void:
	hecha_de = &"ladrillo"
	add_child(_muros)
	var w := MITAD.x
	var f := MITAD.y
	var g := 0.22
	var h := ALTO
	var blanco := Colores.liso(Color("cfc9bb"), 0.92)
	var gris := Colores.liso(Color("77756f"), 0.9)
	var tabla := Colores.liso(Color("7a5a3c"), 0.8)
	# Losa y terraza
	_muro(Vector3(-w - 0.1, -2.2, -f - 0.1), Vector3(w + 0.1, 0.0, f + 0.1), gris, &"hormigon", true)
	_muro(Vector3(-w + 1.0, -2.2, f + 0.1), Vector3(w - 0.6, -0.02, f + TERRAZA), tabla, &"madera", true)
	for k in 3:
		_muro(Vector3(w - 0.6 + k * 0.42, -2.2, f + 0.6), Vector3(w - 0.18 + k * 0.42, -0.17 - k * 0.16, f + 2.6), gris, &"hormigon", true)
	# Frente: muro, vidrio, columna, vidrio, muro
	_muro(Vector3(-w, 0, f - g), Vector3(VIDRIOS[0][0], h, f), blanco)
	_muro(Vector3(VIDRIOS[0][1], 0, f - g), Vector3(VIDRIOS[1][0], h, f), blanco, &"hormigon", true)
	_muro(Vector3(VIDRIOS[1][1], 0, f - g), Vector3(w, h, f), blanco)
	for v: Array in VIDRIOS:
		_muro(Vector3(v[0], 0, f - g), Vector3(v[1], 0.14, f), blanco, &"hormigon", true)
		_muro(Vector3(v[0], 2.45, f - g), Vector3(v[1], h, f), blanco, &"hormigon", true)
		var c := Cristal.new(Vector2((v[1] as float) - (v[0] as float), 2.31))
		c.position = Vector3(((v[0] as float) + (v[1] as float)) * 0.5, 0.14 + 2.31 * 0.5, f - g * 0.5)
		add_child(c)
		cristales.append(c)
		_bloque(Vector3(0.05, 2.31, 0.07), Vector3(((v[0] as float) + (v[1] as float)) * 0.5, 1.295, f - g * 0.5), Colores.metal())
	# Fondo con la puerta de atrás abierta, y los costados
	var p := PUERTA_ATRAS.x
	_muro(Vector3(-w, 0, -f), Vector3(p - 0.6, h, -f + g), blanco)
	_muro(Vector3(p - 0.6, 2.15, -f), Vector3(p + 0.6, h, -f + g), blanco, &"hormigon", true)
	_muro(Vector3(p + 0.6, 0, -f), Vector3(w, h, -f + g), blanco)
	_muro(Vector3(-w, 0, -f + g), Vector3(-w + g, h, f - g), blanco)
	_muro(Vector3(w - g, 0, -f + g), Vector3(w, h, f - g), blanco)
	_muro(Vector3(TABIQUE - 0.14, 0, -f + g), Vector3(TABIQUE, h, 1.1), blanco)
	# Techo plano con alero
	_muro(Vector3(-w - 0.5, h, -f - 0.6), Vector3(w + 0.5, h + 0.24, f + 1.5), gris, &"hormigon", true)
	_bloque(Vector3(w * 2.0 + 1.0, 0.05, f * 2.0 + 2.1), Vector3(0, h - 0.03, 0.45), tabla)
	for x: float in [-w + 1.4, 1.1, w - 1.0]:
		_bloque(Vector3(0.14, h, 0.14), Vector3(x, h * 0.5, f + 1.35), tabla)
	_adentro(tabla)
	_molde.en(self)
	_muros.dibujar()
	_lampara(Vector3(1.4, h - 0.30, 0.3), 1.9, 9.5)
	mundo.tablas.append([_plancha(Vector2(-w, -f), Vector2(w, f)), position.y])
	mundo.tablas.append([_plancha(Vector2(-w + 1.0, f), Vector2(w - 0.6, f + TERRAZA)), position.y])
	luces.append([to_global(Vector3(1.4, 0.6, f + 4.0)), 15.0, 0.55])


func _plancha(a: Vector2, b: Vector2) -> Rect2:
	var p := planta(a)
	var q := planta(b)
	return Rect2(Vector2(minf(p.x, q.x), minf(p.y, q.y)), (p - q).abs())


func _adentro(tabla: Material) -> void:
	var tela := Colores.tela(Color("5d6b62"))
	var oscuro := Colores.madera()
	var f := MITAD.y
	_bloque(Vector3(MITAD.x * 2.0 - 0.5, 0.03, f * 2.0 - 0.5), Vector3(0, 0.015, 0), tabla)
	_bloque(Vector3(3.4, 0.02, 2.2), Vector3(1.2, 0.04, 0.4), Colores.tela(Color("7b3f34")))
	# El sofá, de espaldas al tabique
	_bloque(Vector3(0.9, 0.42, 2.0), Vector3(-2.4, 0.24, -0.4), tela)
	_bloque(Vector3(0.24, 0.80, 2.0), Vector3(-2.75, 0.42, -0.4), tela)
	_chocar(Vector3(0.9, 0.8, 2.0), Transform3D(Basis(), Vector3(-2.4, 0.4, -0.4)), &"tela")
	# Mesa con papeles y una silla
	_bloque(Vector3(1.7, 0.06, 0.8), Vector3(MESA.x - 0.2, 0.76, MESA.y - 1.0), oscuro)
	for x: float in [-0.75, 0.75]:
		_bloque(Vector3(0.07, 0.74, 0.7), Vector3(MESA.x - 0.2 + x, 0.37, MESA.y - 1.0), oscuro)
	_bloque(Vector3(0.30, 0.02, 0.22), Vector3(MESA.x - 0.4, 0.80, MESA.y - 0.95), Colores.liso(Color("d9d4c4"), 0.9))
	_chocar(Vector3(1.7, 0.78, 0.8), Transform3D(Basis(), Vector3(MESA.x - 0.2, 0.39, MESA.y - 1.0)))
	# Estante con botellas en el fondo
	for y: float in [0.5, 1.0, 1.5]:
		_bloque(Vector3(2.6, 0.05, 0.30), Vector3(0.6, y, -f + 0.40), oscuro)
		for k in 7:
			_molde.poner(Molde.tubo([[0, 0.045, 0.045], [0.16, 0.045, 0.045], [0.22, 0.018, 0.018], [0.28, 0.018, 0.018]], 2.0, 8), Colores.liso([Color("3f5f3a"), Color("7a4a26"), Color("a9a48f")][k % 3], 0.3), Transform3D(Basis(), Vector3(-0.5 + k * 0.36, y + 0.025, -f + 0.40)))
	_chocar(Vector3(2.6, 1.6, 0.32), Transform3D(Basis(), Vector3(0.6, 0.8, -f + 0.40)))
	# La cama del cuarto
	_bloque(Vector3(1.4, 0.45, 2.0), Vector3(-5.8, 0.24, -2.6), Colores.tela(Color("b9ab8c")))
	_chocar(Vector3(1.4, 0.5, 2.0), Transform3D(Basis(), Vector3(-5.8, 0.25, -2.6)), &"tela")


func _lampara(donde: Vector3, fuerza: float, alcance: float) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.position = donde
	luz.light_color = Color(1.0, 0.80, 0.54)
	luz.light_energy = fuerza
	luz.omni_range = alcance
	luz.shadow_enabled = false
	add_child(luz)
	var foco := MeshInstance3D.new()
	foco.mesh = Molde.bola(0.11, 0.10, 0.11)
	foco.material_override = _brillo(Color(1.0, 0.86, 0.60))
	foco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	luz.add_child(foco)
	return luz


static func _brillo(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.disable_fog = true
	return m


# --- Afuera ---------------------------------------------------------------------------------------

## El muelle, los faroles, los botes de la casa y la leña. Va en metros del mundo.
func afueras() -> void:
	var nodo := StaticBody3D.new()
	mundo.add_child(nodo)
	var m := Molde.new()
	var palo := Colores.madera()
	var tabla := Colores.liso(Color("6d5338"), 0.9)
	var e := Selva.EMBARCADERO
	muelle_en = Selva.AGUA + 0.72
	var largo := 17.0
	var de := e.x - largo * 0.5
	for k in 34:
		m.poner(Molde.bloque(Vector3(0.44, 0.06, 2.3), 10.0), tabla, Transform3D(Basis(Vector3.UP, 0.01 * sin(k * 2.7)), Vector3(de + (k + 0.5) * largo / 34.0, muelle_en - 0.03, e.y)))
	for k in 5:
		for lado: float in [-1.0, 1.0]:
			var x := de + 0.4 + k * (largo - 0.8) / 4.0
			var pata := Molde.barra(Vector3(x, minf(mundo.altura(x, e.y + lado), Selva.AGUA) - 0.4, e.y + lado), Vector3(x, muelle_en + (0.55 if k % 2 == 0 else -0.05), e.y + lado), 0.10, 0.085, 7)
			m.poner(pata[0], palo, pata[1])
			_choca_en(nodo, Vector3(0.22, 5.0, 0.22), Vector3(x, muelle_en - 2.6, e.y + lado), &"madera")
	_choca_en(nodo, Vector3(largo, 0.12, 2.3), Vector3(e.x, muelle_en - 0.06, e.y), &"madera")
	mundo.tablas.append([Rect2(de, e.y - 1.1, largo, 2.2), muelle_en])
	# El farol del muelle y el del cobertizo
	_farol(m, nodo, Vector3(de + 1.2, muelle_en, e.y + 1.25), 14.0, 0.85)
	var c := Selva.COBERTIZO + Vector2(-7.5, 3.5)
	_farol(m, nodo, Vector3(c.x, mundo.altura(c.x, c.y), c.y), 12.0, 0.7)
	# Dos canoas junto al muelle y una varada
	for d: Array in [[Vector3(e.x - 3.0, Selva.AGUA, e.y + 2.1), PI * 0.5], [Vector3(e.x + 2.0, Selva.AGUA, e.y - 2.2), PI * 0.5 + 0.08], [Vector3(-169.0, mundo.altura(-169.0, 946.0) + 0.22, 946.0), 0.5]]:
		var giro := Transform3D(Basis(Vector3.UP, d[1]), d[0])
		m.poner(Molde.tubo([[-2.3, 0.05, 0.05, 0, 0.18], [-1.9, 0.22, 0.20, 0, 0.06], [-1.0, 0.42, 0.30], [0.0, 0.48, 0.32], [1.0, 0.42, 0.30], [1.9, 0.22, 0.20, 0, 0.06], [2.3, 0.05, 0.05, 0, 0.18]], 2.2, 12), Colores.liso(Color("5b4a34"), 0.85), giro * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled_local(Vector3(1, 1, 0.75)), Vector3(0, 0.02, 0)))
		m.poner(Molde.bloque(Vector3(0.62, 0.03, 3.2), 4.0), Colores.liso(Color("241d15"), 0.95), giro * Transform3D(Basis(), Vector3(0, 0.27, 0)))
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(0.9, 0.6, 4.2)
		forma.shape = caja
		forma.transform = giro
		forma.set_meta(&"tipo", &"madera")
		nodo.add_child(forma)
	# Tambores junto al camino
	for d: Array in [[-131.0, 1019.0, Color("35506a")], [-130.4, 1019.9, Color("7a3524")], [-150.0, 946.0, Color("6d6a58")]]:
		m.poner(Molde.tubo([[0.0, 0.29, 0.29], [0.3, 0.30, 0.30], [0.58, 0.30, 0.30], [0.88, 0.29, 0.29]], 2.0, 12), Colores.liso(d[2], 0.7), Transform3D(Basis(), Vector3(d[0], mundo.altura(d[0], d[1]), d[1])))
	m.en(nodo)


func _farol(m: Molde, nodo: Node3D, pie: Vector3, alcance: float, cuanto: float) -> void:
	var poste := Molde.barra(pie - Vector3(0, 0.4, 0), pie + Vector3(0, 2.7, 0), 0.05, 0.04, 7)
	m.poner(poste[0], Colores.madera(), poste[1])
	var luz := OmniLight3D.new()
	luz.position = pie + Vector3(0, 2.75, 0)
	luz.light_color = Color(1.0, 0.76, 0.46)
	luz.light_energy = 3.0
	luz.omni_range = alcance
	nodo.add_child(luz)
	var foco := MeshInstance3D.new()
	foco.mesh = Molde.bola(0.13, 0.15, 0.13)
	foco.material_override = _brillo(Color(1.0, 0.84, 0.55))
	luz.add_child(foco)
	luces.append([luz.position - Vector3(0, 2.0, 0), alcance, cuanto])


func _choca_en(nodo: Node, medida: Vector3, donde: Vector3, tipo: StringName) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida
	forma.shape = caja
	forma.position = donde
	forma.set_meta(&"tipo", tipo)
	nodo.add_child(forma)


## Cuánta luz cae en ese punto, de 0 a 1.
func alumbra(p: Vector3) -> float:
	var hay := 0.0
	for l: Array in luces:
		var d := (l[0] as Vector3).distance_to(p)
		hay = maxf(hay, (l[2] as float) * (1.0 - smoothstep(0.35, 1.0, d / (l[1] as float))))
	return hay
