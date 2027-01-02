class_name Tableta
extends Node3D
## La tableta de campo: la sacas y la sostienes con las dos manos mientras el mundo sigue. El cuerpo y las manos son modelos de
## verdad; la pantalla se dibuja encima, a la resolución del teléfono, para que la letra chica se lea también en calidad baja.

const ALTO_PANTALLA := 0.170              ## metros del cristal: diez pulgadas
const ANCHO_PANTALLA := 0.272
const OCUPA := 0.80                       ## parte del alto de la imagen que llena el cristal
const SUBE := 0.28                        ## segundos en llegar a los ojos
const ALUMBRA := 0.30                     ## de noche, la luz que te echa en la cara

var juego: Principal
var territorio: Territorio
var abierta := false
var sube := 0.0                           ## 0 guardada, 1 delante de los ojos
var pantalla := PantallaTableta.new()
var _cuerpo := Node3D.new()
var _t := 0.0
var _salud := 0.0


func _ready() -> void:
	top_level = true
	_cuerpo.visible = false
	add_child(_cuerpo)
	_armar()
	pantalla.tableta = self
	pantalla.juego = juego
	pantalla.visible = false
	juego.get_node(^"Pantalla").add_child(pantalla)


func _exit_tree() -> void:
	if is_instance_valid(pantalla):
		pantalla.queue_free()


func por_que_no() -> String:
	if juego.en_escena() or juego.vida.abatido():
		return "Ahora no"
	if juego.jugador.a_bordo != null or juego.jugador.volando != null:
		return "Conduciendo no puedes usar la tableta"
	if juego.arrastre.activo() or juego.sigilo.activo():
		return "Tienes las manos ocupadas"
	if juego.nado.en_agua():
		return "En el agua no puedes usar la tableta"
	return ""


func abrir(hoja := &"mapa") -> void:
	if abierta:
		pantalla.ir(hoja)
		return
	var no := por_que_no()
	if no != "":
		juego.hud.avisar(no, Hud.AMBAR, 2.5)
		return
	if juego.por_el_dron():
		juego.el_dron().mirar(false)
	if juego.jugador.con_lente():
		juego._cambiar_vista(Jugador.Vista.VALLE)
	juego.apuntar(false)
	juego.dejar_uso("")
	abierta = true
	_salud = juego.vida.salud
	juego.hud.soltar_todo()
	juego.hud.carrera = false
	juego.hud.visible = false
	juego.jugador.a_la_fuerza = true
	_cuerpo.visible = true
	pantalla.ir(hoja)
	pantalla.visible = true
	juego.sonar(&"tapa", -12.0, 0.9)


func cerrar() -> void:
	if not abierta:
		return
	abierta = false
	pantalla.soltar()
	pantalla.visible = false
	juego.hud.visible = true
	juego.jugador.a_la_fuerza = false
	juego.sonar(&"tapa", -14.0, 0.8)


func avanzar(delta: float) -> void:
	_t += delta
	sube = move_toward(sube, 1.0 if abierta else 0.0, delta / SUBE)
	if not abierta:
		return
	juego.jugador.velocity.x = 0.0
	juego.jugador.velocity.z = 0.0
	# Un golpe, caer o que empiece la salida la bajan solos
	if por_que_no() != "" or juego.vida.salud < _salud - 0.5:
		cerrar()
		return
	_salud = juego.vida.salud


func _process(_delta: float) -> void:
	_cuerpo.visible = sube > 0.0 and not juego.por_el_dron() and not juego.en_escena()
	juego.jugador.en_la_tableta = _cuerpo.visible
	if not _cuerpo.visible:
		return
	var c := juego.jugador.camara_activa()
	var medio := tan(deg_to_rad(c.fov) * 0.5)
	global_transform = c.global_transform * Transform3D(Basis(), Vector3(0, 0, -ALTO_PANTALLA / (2.0 * ocupa(pantalla.size) * medio)))
	_cuerpo.position = Vector3(0, baja(), 0)


## Cuánto está por debajo de su sitio, en metros: sube con freno y respira un poco.
func baja() -> float:
	return -0.26 * pow(1.0 - sube, 2.0) + 0.0010 * sin(_t * 1.3)


## En una pantalla casi cuadrada manda el ancho: tienen que caber el cristal y las manos.
static func ocupa(talla: Vector2) -> float:
	return minf(OCUPA, 0.84 * talla.x / maxf(talla.y, 1.0) * ALTO_PANTALLA / ANCHO_PANTALLA)


## Dónde cae el cristal en la pantalla del teléfono.
func cristal(talla: Vector2) -> Rect2:
	var alto := talla.y * ocupa(talla)
	var r := Rect2(Vector2.ZERO, Vector2(alto * ANCHO_PANTALLA / ALTO_PANTALLA, alto))
	r.position = (talla - r.size) * 0.5 - Vector2(0, baja() / ALTO_PANTALLA * alto)
	return r


## Carcasa de goma, marco, tornillos, botones y las dos manos que la sostienen. El cristal es el plano z = 0.
func _armar() -> void:
	var m := Molde.new()
	var goma := Colores.plastico(Color("3a3d36"))
	var tan := Colores.plastico(Color("6b6550"))
	var negro := Colores.liso(Color("0b0d0e"), 0.35)
	var w := ANCHO_PANTALLA
	var h := ALTO_PANTALLA
	m.poner(Molde.bloque(Vector3(w + 0.040, h + 0.034, 0.016), 12.0), goma, Transform3D(Basis(), Vector3(0, 0, -0.0105)))
	m.poner(Molde.bloque(Vector3(w + 0.014, h + 0.012, 0.004), 14.0), negro, Transform3D(Basis(), Vector3(0, 0, -0.0025)))
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			# Las esquinas, más gordas, y su tornillo
			m.poner(Molde.bloque(Vector3(0.036, 0.034, 0.024), 5.0), tan, Transform3D(Basis(), Vector3(x * (w * 0.5 + 0.008), y * (h * 0.5 + 0.006), -0.0115)))
			m.poner(Molde.tubo([[0.0, 0.0026, 0.0026], [0.0012, 0.0026, 0.0026]], 2.0, 10), Colores.metal(), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x * (w * 0.5 + 0.014), y * (h * 0.5 + 0.012), 0.0004)))
	for k in 3:
		m.poner(Molde.bloque(Vector3(0.012, 0.005, 0.005), 5.0), negro, Transform3D(Basis(), Vector3(0.050 + k * 0.018, h * 0.5 + 0.0165, -0.006)))
	var traje := juego.traje()
	var guante := Muneco.tela_guante(traje)
	var manga := Muneco.tela_torso(traje)
	for lado: float in [-1.0, 1.0]:
		var borde := lado * (w * 0.5 + 0.019)
		var muneca := Vector3(borde + lado * 0.018, -0.088, -0.020)
		# La palma, detrás del borde, y el pulgar por delante, sobre el marco
		var palma := Molde.barra(muneca, Vector3(borde + lado * 0.004, -0.022, -0.024), 0.024, 0.026, 14)
		m.poner(palma[0], guante, palma[1])
		EnMano._un_dedo(m, guante, [Vector3(borde + lado * 0.016, -0.046, -0.010), Vector3(borde + lado * 0.006, -0.028, 0.009), Vector3(borde - lado * 0.007, -0.012, 0.009)], 0.0092)
		for k in 4:
			var y := 0.008 - k * 0.019
			EnMano._un_dedo(m, guante, [Vector3(borde + lado * 0.014, y - 0.010, -0.030), Vector3(borde - lado * 0.006, y, -0.034), Vector3(borde - lado * 0.050, y + 0.004, -0.026)], 0.0100)
		var codo := muneca + Vector3(lado * 0.060, -0.190, 0.070)
		var brazo := Molde.barra(muneca + Vector3(lado * 0.004, -0.014, 0.002), codo, 0.031, 0.046, 14)
		m.poner(brazo[0], manga, brazo[1])
		var puno := Molde.barra(muneca + Vector3(0, 0.004, 0), muneca + Vector3(lado * 0.007, -0.026, 0.007), 0.0275, 0.0335, 14)
		m.poner(puno[0], guante, puno[1])
	m.en(_cuerpo)
	for n in _cuerpo.get_children():
		EnMano._acercar(n as MeshInstance3D)
		(n as GeometryInstance3D).layers = VistaMira.CAPA_ARMA
