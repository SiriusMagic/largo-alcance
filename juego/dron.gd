class_name Dron
extends Node3D
## El avión de reconocimiento: ala fija, cola en V, hélice atrás y una torreta con cámara bajo la nariz. No lleva armas: solo mira.
## Da vueltas sobre el objetivo. Con DRON, la pantalla pasa a su cámara (es la misma vista del juego, no una segunda imagen): el dedo
## mueve el punto que mira, el zoom cierra el campo sin acercar la cámara, y sostener a alguien en el centro lo deja señalado.

enum Optica { OPTICO, GRIS, TERMICO }

const ALTO := 220.0                       ## metros sobre el suelo del centro
const RADIO := 180.0
const GIRO := 0.08                        ## radianes por segundo: una vuelta en 78 s
const TOPE := 240.0                       ## hasta dónde se aleja del centro el punto que mira
const CAMPO := 45.0
const ZOOMS: Array[float] = [1.0, 4.0, 10.0]
const DURA := 90.0                        ## segundos de enlace
const VUELVE := 0.2                       ## y lo que recupera por segundo sin mirar
const MINIMO := 6.0                       ## con menos que esto no se vuelve a conectar
const SENALA := 1.5
const CERCA_DEL_CENTRO := 95.0            ## píxeles, en una pantalla de 1080 de alto
const NOMBRE_OPTICA: Array[String] = ["ÓPTICO", "GRIS", "TÉRMICO"]
## Donde no hay: el campo de tiro, las de reconocer a alguien por su cara, el duelo y las dos defensas, donde el trabajo es otro.
const SIN_DRON: Array[StringName] = [&"practica", &"identificar", &"duelo", &"protector", &"guardia"]

var juego: Principal
var centro := Vector2.ZERO
var foco := Vector2.ZERO                  ## el punto del suelo que mira
var angulo := 0.0
var bateria := DURA
var mirando := false
var optica := Optica.TERMICO
var paso := 1                             ## cuál de ZOOMS
var en_mira: Guardia
var progreso := 0.0                       ## de 0 a 1: cuánto llevas sosteniéndolo
var marcados := 0
var camara := Camera3D.new()
var _avion := Node3D.new()
var _helice: Node3D
var _torreta: Node3D
var _suelo := 0.0
var _panel := ColorRect.new()
var _copia := BackBufferCopy.new()
var _hud: HudDron
var _reloj := 0.0
var _enlace := 0.0
var _aviso := false
var _dicho := false
var _espera := 14.0
var _calientes: Array[ShaderMaterial] = []


static func disponible(op: StringName) -> bool:
	return Operaciones.LISTA[op].guardias and not Operaciones.clase(op) in SIN_DRON and not Operaciones.clase(op) in Hospital.EN


func colocar(de: Principal, pantalla: Node) -> void:
	juego = de
	centro = Operaciones.objetivo(juego.campana.operacion)
	foco = centro
	_suelo = juego.mundo.altura(centro.x, centro.y)
	angulo = randf() * TAU
	_hacer_avion()
	add_child(_avion)
	camara.top_level = true
	camara.near = 2.0
	camara.far = 6000.0
	camara.fov = CAMPO
	camara.cull_mask = 0xFFFFF & ~VistaMira.CAPA_ARMA
	add_child(camara)
	_hud = HudDron.new()
	_hud.dron = self
	_copia.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://juego/dron.gdshader")
	_panel.material = m
	for n: CanvasItem in [_copia, _panel, _hud]:
		n.visible = false
		pantalla.add_child(n)
	_volar(0.0)


## Lo que cambia con el dron pequeño (DronChico).
func dura() -> float:
	return DURA


func zooms() -> Array[float]:
	return ZOOMS


func titulo() -> String:
	return "UAV RECON · ENLACE"


# --- El vuelo ------------------------------------------------------------------------------------------

func avanzar(delta: float) -> void:
	if Abierto.puesto and not mirando and centro != Abierto.destino:
		# En el territorio abierto cambia de puesto contigo: vuela hasta el que toca
		centro = centro.move_toward(Abierto.destino, 45.0 * delta)
		foco = centro
		_suelo = juego.mundo.altura(centro.x, centro.y)
	_volar(delta)
	if not _dicho and not juego.campana.vio_dron and not juego.en_escena():
		_espera -= delta
		if _espera <= 0.0:
			_dicho = true
			juego.hud.avisar("Tienes un dron sobre el objetivo: toca DRON", Hud.LETRA, 5.0)
	if not mirando:
		bateria = minf(DURA, bateria + delta * VUELVE)
		return
	if juego.en_escena() or juego.vida.abatido() or juego.jugador.a_bordo != null or juego.jugador.volando != null:
		mirar(false)
		return
	bateria = maxf(0.0, bateria - delta)
	if bateria <= 0.0:
		mirar(false)
		juego.hud.avisar("El dron perdió el enlace: se recupera solo, en unos minutos", Hud.AMBAR, 4.0)
		return
	if bateria < DURA * 0.2 and not _aviso:
		_aviso = true
		juego.sonar(&"clic", -10.0, 0.6)
	_enlace = move_toward(_enlace, 1.0, delta * 2.6)
	_apuntar_la_camara()
	_sostener(delta)
	_pintar(delta)


func _volar(delta: float) -> void:
	angulo = wrapf(angulo + GIRO * delta, 0.0, TAU)
	var hacia := Vector2(-sin(angulo), cos(angulo))          # va por la tangente
	_avion.position = Vector3(centro.x + cos(angulo) * RADIO, _suelo + ALTO, centro.y + sin(angulo) * RADIO)
	_avion.rotation = Vector3(0.02, atan2(-hacia.x, -hacia.y), 0.0)
	_avion.rotate_object_local(Vector3.FORWARD, 0.16)        # ladeado hacia adentro de la vuelta
	_helice.rotate_object_local(Vector3.UP, delta * 41.0)
	_avion.visible = not mirando


func punto() -> Vector3:
	return Vector3(foco.x, juego.mundo.altura(foco.x, foco.y), foco.y)


func aumento() -> float:
	return zooms()[paso]


func _apuntar_la_camara() -> void:
	camara.global_position = _avion.global_position + Vector3(0, -1.2, 0)
	camara.fov = CAMPO / aumento()
	camara.set_cull_mask_value(Guardia.CAPA_HAZ, optica != Optica.TERMICO)      # la luz de una linterna no es calor
	camara.look_at(punto(), Vector3.UP)
	_torreta.global_rotation = camara.global_rotation


## Hacia dónde mira, en grados desde el norte.
func rumbo() -> float:
	var va := -camara.global_basis.z
	return fposmod(rad_to_deg(atan2(va.x, -va.z)), 360.0)


func metros_al_punto() -> int:
	var j := juego.jugador.global_position
	return roundi(Vector2(j.x, j.z).distance_to(foco))


## El dedo arrastra el suelo: lo que estaba debajo se queda debajo. Con más zoom, el mismo gesto mueve menos.
func mover(px: Vector2, alto: float) -> void:
	var d := camara.global_position.distance_to(punto())
	var por_px := 2.0 * d * tan(deg_to_rad(camara.fov) * 0.5) / maxf(alto, 1.0)
	var derecha := Vector2(camara.global_basis.x.x, camara.global_basis.x.z).normalized()
	var adelante := Vector2(-camara.global_basis.z.x, -camara.global_basis.z.z).normalized()
	var baja := maxf(0.35, absf(camara.global_basis.z.y))     # visto de lado, el suelo se estira hacia el fondo
	var nuevo := foco - derecha * px.x * por_px + adelante * px.y * por_px / baja
	foco = centro + (nuevo - centro).limit_length(TOPE)


# --- Mirar -----------------------------------------------------------------------------------------------

func alternar() -> void:
	mirar(not mirando)


## Por qué no se puede ahora mismo; vacío si sí.
func por_que_no() -> String:
	var j := juego.jugador
	if bateria < MINIMO:
		return "El dron recupera el enlace: %d s" % ceili((MINIMO - bateria) / VUELVE)
	if j.a_bordo != null or not (j.is_on_floor() or juego.nado.en_agua()):
		return "Detente para mirar la cámara del dron"
	if juego.nado.bajo_el_agua():
		return "Sal a flote para mirar la cámara del dron"
	return ""


func mirar(si: bool) -> void:
	if si == mirando:
		return
	if si:
		var no := por_que_no()
		if no != "":
			juego.hud.avisar(no, Hud.AMBAR, 3.0)
			return
		if juego.jugador.con_lente():
			juego._cambiar_vista(Jugador.Vista.VALLE)
		juego.apuntar(false)
	mirando = si
	progreso = 0.0
	en_mira = null
	_enlace = 0.0
	_aviso = bateria < dura() * 0.2
	_copia.visible = si
	_panel.visible = si
	_hud.visible = si
	_hud.soltar()
	juego.hud.soltar_todo()
	juego.hud.carrera = false
	juego.hud.visible = not si
	juego.jugador.otra_camara = camara if si else null
	juego.lluvia.visible = false
	juego.jugador.en_mano.visible = not si
	if si:
		juego.campana.vio_dron = true
		_apuntar_la_camara()
	juego.jugador.camara_activa().make_current()
	juego.mundo.desde_el_aire(si, aumento())
	juego.poner_hora(juego.campana.hora())
	juego._reloj_calor = 0.0
	juego.sonar(&"clic", -8.0, 1.3 if si else 0.8)
	if si:
		_pintar(0.0)


func cambiar_optica() -> void:
	optica = ((optica + 1) % Optica.size()) as Optica
	juego._reloj_calor = 0.0
	juego.sonar(&"clic", -12.0, 1.15)


func cambiar_zoom() -> void:
	paso = (paso + 1) % zooms().size()
	juego.mundo.desde_el_aire(true, aumento())
	juego.sonar(&"clic", -12.0, 1.0 + 0.1 * paso)


## Desde arriba hay menos aire húmedo en medio: la niebla se abre para que el suelo se vea.
func aclarar(e: Environment) -> void:
	if mirando:
		e.fog_density *= 0.10


func _pintar(delta: float) -> void:
	_reloj = fposmod(_reloj + delta, 60.0)
	var m := _panel.material as ShaderMaterial
	m.set_shader_parameter("modo", optica)
	m.set_shader_parameter("realce", lerpf(14.0 if optica == Optica.TERMICO else 7.0, 1.0, smoothstep(0.05, 0.75, juego.clima.luz() * (0.15 if juego.campana.es_noche() else 1.0))))
	m.set_shader_parameter("franja", Vector2(0.14, 0.62) if juego.mundo.selva != null and not juego.campana.es_noche() else Vector2(0.02, 0.88))
	m.set_shader_parameter("aspecto", _panel.size.x / maxf(_panel.size.y, 1.0))
	m.set_shader_parameter("instante", _reloj)
	m.set_shader_parameter("enlace", _enlace)
	_hud.queue_redraw()


## Con qué se pinta cada fuente de calor. [persona, caído, vehículo]
func con_que_calor(cual: int, quien: Node3D) -> ShaderMaterial:
	if _calientes.is_empty():
		for g: Array in [[1.0, 0.0], [0.62, 0.0]]:
			var m := ShaderMaterial.new()
			m.shader = preload("res://juego/calor_dron.gdshader")
			m.set_shader_parameter("grado", g[0])
			_calientes.append(m)
	if quien is Camioneta:
		var suyo := quien.get_meta(&"calor_dron") as ShaderMaterial if quien.has_meta(&"calor_dron") else null
		if suyo == null:
			suyo = ShaderMaterial.new()
			suyo.shader = preload("res://juego/calor_dron.gdshader")
			suyo.set_shader_parameter("vehiculo", 1.0)
			quien.set_meta(&"calor_dron", suyo)
		suyo.set_shader_parameter("motor", quien.to_global((quien as Camioneta).ficha().motor[0]))
		return suyo
	return _calientes[mini(cual, 1)]


# --- Señalar ----------------------------------------------------------------------------------------------

## A quién tienes en el centro: el más cercano a la cruz que se vea de verdad, sin techo ni cerro en medio.
func _quien() -> Guardia:
	var medio := juego.get_viewport().get_visible_rect().size
	var mejor: Guardia = null
	var cerca := CERCA_DEL_CENTRO * medio.y / 1080.0
	for g in juego.patrullas.guardias:
		if not g.en_pie or not g.visible or g.a_bordo != null:
			continue
		var pecho := g.global_position + Vector3(0, 1.2, 0)
		if camara.is_position_behind(pecho):
			continue
		var lejos := camara.unproject_position(pecho).distance_to(medio * 0.5)
		if lejos < cerca and a_la_vista(pecho):
			cerca = lejos
			mejor = g
	return mejor


func a_la_vista(p: Vector3) -> bool:
	return juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(camara.global_position, p, 1)).is_empty()


func _sostener(delta: float) -> void:
	var quien := _quien()
	if quien != en_mira:
		en_mira = quien
		progreso = 0.0
	if quien == null:
		return
	if quien.marcado:
		progreso = 1.0
		return
	progreso = minf(1.0, progreso + delta / SENALA)
	if progreso >= 1.0:
		quien.marcado = true
		quien.visto = true
		marcados += 1
		juego.sonar(&"clic", -4.0, 1.6)
		var a := datos_de(quien)
		if is_instance_valid(juego.escuadra):
			juego.escuadra.decir(&"observador", "Lo tengo: %d metros, rumbo %03d" % a, true)


## Desde ti: metros y rumbo en grados.
func datos_de(g: Node3D) -> Array:
	var va := g.global_position - juego.jugador.global_position
	return [roundi(Vector2(va.x, va.z).length()), roundi(fposmod(rad_to_deg(atan2(va.x, -va.z)), 360.0)) % 360]


# --- El avión ---------------------------------------------------------------------------------------------

## Once metros de largo y veinte de ala, gris y liso. Bajo las alas no lleva nada.
func _hacer_avion() -> void:
	_avion.add_child(maqueta(self))


static func maqueta(de: Dron = null) -> Node3D:
	var todo := Node3D.new()
	var gris := Colores.liso(Color("8a9094"), 0.62, 0.12)
	var claro := Colores.liso(Color("a4aaad"), 0.62, 0.10)
	var negro := Colores.liso(Color("1a1d1f"), 0.35, 0.3)
	var m := Molde.new()
	# Fuselaje: nariz abultada, cintura fina. El tubo sube por Y; se acuesta para que Y sea hacia atrás
	var acostado := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	m.poner(Molde.tubo([[-5.55, 0.03, 0.03, 0, -0.16], [-5.40, 0.24, 0.22, 0, -0.18], [-5.0, 0.44, 0.44, 0, -0.22], [-4.3, 0.56, 0.62, 0, -0.26], [-3.4, 0.58, 0.62, 0, -0.22], [-2.4, 0.52, 0.48, 0, -0.10], [-1.0, 0.48, 0.42], [1.2, 0.46, 0.42], [2.8, 0.42, 0.42, 0, -0.03], [4.2, 0.34, 0.36, 0, -0.06], [4.9, 0.20, 0.22, 0, -0.06]], 2.2, 22), gris, acostado)
	# Toma de aire sobre la cola
	m.poner(Molde.tubo([[2.0, 0.05, 0.05, 0, -0.50], [2.15, 0.20, 0.15, 0, -0.52], [3.2, 0.19, 0.15, 0, -0.48], [4.0, 0.05, 0.05, 0, -0.38]], 2.2, 14), claro, acostado)
	# Alas largas y finas, un poco hacia arriba
	for lado: float in [-1.0, 1.0]:
		m.poner(_ala(Vector3(lado * 0.35, 0.06, -0.75), Vector3(lado * 10.0, 0.42, -0.10), 1.55, 0.62, 0.17, 0.06), claro)
		# La cola en V
		m.poner(_ala(Vector3(lado * 0.18, 0.16, 3.35), Vector3(lado * 1.95, 1.95, 4.15), 1.25, 0.70, 0.11, 0.05), claro)
	# Aleta corta de abajo
	m.poner(_ala(Vector3(0, -0.28, 3.7), Vector3(0, -0.95, 4.15), 0.85, 0.50, 0.09, 0.05), gris)
	m.poner(Molde.tubo([[4.85, 0.15, 0.15, 0, -0.06], [5.05, 0.16, 0.16, 0, -0.06], [5.35, 0.03, 0.03, 0, -0.06]], 2.0, 14), negro, acostado)
	# Antenas
	m.poner(_ala(Vector3(0, 0.40, -0.9), Vector3(0, 0.78, -0.72), 0.26, 0.14, 0.04, 0.03), negro)
	m.poner(_ala(Vector3(0, -0.40, 0.6), Vector3(0, -0.70, 0.75), 0.24, 0.14, 0.04, 0.03), negro)
	m.en(todo)
	# La hélice, atrás: tres palas
	var h := Molde.new()
	for k in 3:
		var giro := Transform3D(Basis(Vector3.UP, TAU * k / 3.0), Vector3.ZERO)
		h.poner(Molde.bloque(Vector3(1.25, 0.035, 0.15), 4.0), negro, giro * Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0.66, 0, 0)))
	var helice := Node3D.new()
	helice.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.06, 5.12))
	todo.add_child(helice)
	h.en(helice)
	# La torreta: bola y ojo de vidrio
	var torreta := Node3D.new()
	torreta.position = Vector3(0, -0.52, -4.15)
	todo.add_child(torreta)
	var b := Molde.new()
	b.poner(Molde.bola(0.32, 0.32, 0.32), gris)
	b.poner(Molde.tubo([[0.0, 0.17, 0.17], [0.07, 0.17, 0.17]], 2.0, 18), negro, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -0.26)))
	b.poner(Molde.tubo([[0.0, 0.13, 0.13], [0.012, 0.12, 0.12]], 2.0, 18), Colores.liso(Color("2c4a63"), 0.08, 0.6), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -0.33)))
	b.en(torreta)
	if de != null:
		de._helice = helice
		de._torreta = torreta
	return todo


## Un plano con perfil: de la raíz a la punta, con su cuerda y su grueso.
static func _ala(de: Vector3, a: Vector3, cuerda_de: float, cuerda_a: float, grueso_de: float, grueso_a: float) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var largo := (a - de).normalized()
	var arriba := largo.cross(Vector3.BACK).normalized()
	if arriba.y < 0.0:
		arriba = -arriba
	var corte := [Vector2(0.0, 0.0), Vector2(0.10, 0.36), Vector2(0.32, 0.5), Vector2(0.65, 0.30), Vector2(1.0, 0.0), Vector2(0.65, -0.18), Vector2(0.32, -0.30), Vector2(0.10, -0.24)]
	var aros := [[], []]
	for q: Vector2 in corte:
		aros[0].append(de + Vector3.BACK * (q.x * cuerda_de) + arriba * (q.y * grueso_de))
		aros[1].append(a + Vector3.BACK * (q.x * cuerda_a) + arriba * (q.y * grueso_a))
	var n := corte.size()
	var medio := (de + a) * 0.5 + Vector3.BACK * cuerda_de * 0.4
	var cara := func(p: Vector3, q: Vector3, r: Vector3) -> void:
		var nor := (q - p).cross(r - p)
		if nor.length() < 1e-8:
			return
		# Hacia afuera, y en el orden que Godot pide para la cara de adelante
		if nor.dot((p + q + r) / 3.0 - medio) > 0.0:
			var s := q
			q = r
			r = s
			nor = -nor
		for v: Vector3 in [p, q, r]:
			t.set_normal(-nor.normalized())
			t.add_vertex(v)
	for k in n:
		var s := (k + 1) % n
		cara.call(aros[0][k], aros[0][s], aros[1][s])
		cara.call(aros[0][k], aros[1][s], aros[1][k])
	for k in range(1, n - 1):
		cara.call(aros[1][0], aros[1][k], aros[1][k + 1])
	return t.commit()
