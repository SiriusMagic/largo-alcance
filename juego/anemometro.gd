class_name Anemometro
extends Node3D
## El anemómetro de mano: verde, con su hélice arriba y la pantalla abajo. Se sostiene delante mientras el mundo sigue.
## Mide el viento que le entra de frente ahí donde estás, así que hay que girar hasta que marque más: de ahí viene.
## Solo informa. El viento todavía no mueve la bala.

const SUBE := 0.30                        ## segundos en llegar a la vista
const ARRANCA := 0.4                      ## m/s: con menos, la hélice no gira
const TAPA_A := 14.0                      ## metros: una pared o una loma de ese lado te quita el viento
const A_RAS: Array[float] = [1.0, 0.86, 0.55]          ## cerca del suelo sopla menos: de pie, agachado, acostado
## Tocar esto lo guarda primero
const GUARDAN: Array[StringName] = [&"fuego", &"fuego_izq", &"mira", &"mochila", &"minimapa", &"registrar", &"filo", &"granada", &"bengala", &"carrera", &"recargar", &"recargar_valle", &"municion", &"abordar", &"vehiculo",
	&"bote", &"trato", &"atender", &"placas", &"jeringa", &"rapido", &"botiquin", &"cambiar", &"arma_1", &"arma_2", &"pistola", &"arrastrar", &"puerta", &"llenar", &"curar", &"menu", &"menu_2", &"dron", &"radio"]

var juego: Principal
var abierto := false
var sube := 0.0                           ## 0 guardado, 1 delante
var marca := 0.0                          ## m/s en la pantalla
var mas_alto := 0.0                       ## lo más que marcó desde que lo sacaste
var grados := 0.0
var libre := 1.0                          ## cuánto viento llega hasta aquí: 0 bajo techo, menos detrás de un muro
var _reloj := 0.0
var _refresca := 0.0
var _vueltas := 0.0
var _t := 0.0
var _salud := 0.0
var _cuerpo := Node3D.new()
var _helice := Node3D.new()
var _letras := {}                         ## nombre -> Label3D


func _ready() -> void:
	top_level = true
	_cuerpo.visible = false
	add_child(_cuerpo)


func por_que_no() -> String:
	if juego.inventario.cuantos(&"anemometro") == 0:
		return "No llevas anemómetro: está en la tienda, en equipo táctico"
	if juego.en_escena() or juego.vida.abatido():
		return "Ahora no"
	if juego.jugador.a_bordo != null or juego.jugador.volando != null:
		return "Conduciendo no puedes usar el anemómetro"
	if juego.arrastre.activo() or juego.sigilo.activo():
		return "Tienes las manos ocupadas"
	if juego.nado.en_agua():
		return "En el agua no puedes usar el anemómetro"
	return ""


func alternar() -> void:
	if abierto:
		guardar()
		return
	var no := por_que_no()
	if no != "":
		juego.hud.avisar(no, Hud.AMBAR, 2.5)
		return
	if _letras.is_empty():
		_armar()
	juego.apuntar(false)
	if juego.jugador.con_lente():
		juego._cambiar_vista(Jugador.Vista.VALLE)
	juego._bajar_visor()
	juego.dejar_uso("")
	juego.hud.carrera = false
	abierto = true
	juego.jugador.a_la_fuerza = true
	marca = 0.0
	mas_alto = 0.0
	_reloj = 0.0
	_salud = juego.vida.salud
	juego.sonar(&"clic", -14.0, 1.25)
	juego.hud.avisar("Gira hasta que marque más: de ahí viene el viento", Hud.LETRA, 3.5)


func guardar() -> void:
	if abierto:
		abierto = false
		juego.jugador.a_la_fuerza = false
		juego.sonar(&"clic", -18.0, 0.9)


## El viento que te llega de frente, en m/s, mirando hacia `guinada`. Nunca negativo: por detrás, la hélice casi no gira.
func de_frente(guinada: float) -> float:
	var v := juego.clima.viento() * libre * A_RAS[juego.jugador.postura]
	# De frente es contra la mirada; de costado entra muy poco
	var entra := -v.dot(Basis(Vector3.UP, guinada) * Vector3.FORWARD)
	return entra if entra > ARRANCA else 0.0


## Cuánto viento llega: nada bajo techo, y detrás de un muro o una loma, un cuarto.
func _medir_el_sitio() -> void:
	var j := juego.jugador
	var v := juego.clima.viento()
	if juego.bajo_techo() > 0.5:
		libre = 0.0
		return
	if v.length() < 0.05:
		libre = 1.0
		return
	var pecho := j.ojos() - Vector3(0, 0.2, 0)
	var contra := -v.normalized()
	var eco := j.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pecho, pecho + (contra + Vector3(0, 0.12, 0)).normalized() * TAPA_A, 1))
	libre = 1.0 if eco.is_empty() else lerpf(0.25, 1.0, smoothstep(2.0, TAPA_A, pecho.distance_to(eco.position)))


func avanzar(delta: float) -> void:
	_t += delta
	sube = move_toward(sube, 1.0 if abierto else 0.0, delta / SUBE)
	if sube <= 0.0:
		return
	if abierto and (por_que_no() != "" or juego.vida.salud < _salud - 0.5 or juego.jugador.con_lente() or juego.hud.hoja != &"" or juego.con_la_tableta() or juego.por_el_dron()):
		guardar()
	_salud = juego.vida.salud
	_reloj -= delta
	if _reloj <= 0.0:
		_reloj = 0.25
		_medir_el_sitio()
	# La hélice tarda un poco en tomar y en perder vueltas
	marca = lerpf(marca, de_frente(juego.jugador.guinada), 1.0 - exp(-3.2 * delta))
	if marca < 0.05:
		marca = 0.0
	mas_alto = maxf(mas_alto, marca)
	grados = float(juego.clima.grados) + (0.4 * sin(juego.clima.tiempo * 0.05))
	_vueltas = fposmod(_vueltas + marca * delta * 5.5, TAU)
	_refresca -= delta
	if _refresca <= 0.0 and not _letras.is_empty():
		_refresca = 0.3
		_letras.viento.text = Hud.decimal(marca)
		_letras.mas.text = "MÁX %s" % Hud.decimal(mas_alto)
		_letras.grados.text = "%s °C" % Hud.decimal(grados)


func _process(_delta: float) -> void:
	_cuerpo.visible = sube > 0.0 and not _letras.is_empty() and not juego.por_el_dron() and not juego.en_escena()
	if not _cuerpo.visible:
		return
	var c := juego.jugador.camara_activa()
	# Siempre del mismo tamaño en la pantalla, con cualquier campo de visión
	var lejos := 0.30 / (2.0 * tan(deg_to_rad(c.fov) * 0.5))
	var baja := -0.30 * pow(1.0 - sube, 2.0)
	var anda := juego.jugador.vaiven()
	global_transform = c.global_transform * Transform3D(Basis.from_euler(Vector3(-0.06, 0.10, 0.03)), Vector3(-0.024 + anda.x * 0.004, -0.030 + baja + anda.y * 0.003 + sin(_t * 1.3) * 0.0008, -lejos))
	_helice.rotation.z = _vueltas


## El cuerpo de goma verde, el aro con la hélice, la pantalla y la mano que lo sostiene. Mira hacia +Z; mide 17 cm.
func _armar() -> void:
	var m := Molde.new()
	cuerpo_en(m, 1.0, Transform3D.IDENTITY)
	var traje := juego.traje()
	var guante := Muneco.tela_guante(traje)
	var manga := Muneco.tela_torso(traje)
	# La mano izquierda por detrás: palma, cuatro dedos por la derecha y el pulgar por delante
	var muneca := Vector3(-0.030, -0.128, -0.022)
	var palma := Molde.barra(muneca, Vector3(-0.022, -0.052, -0.030), 0.026, 0.030, 14)
	m.poner(palma[0], guante, palma[1])
	for k in 4:
		var y := -0.030 - k * 0.0185
		EnMano._un_dedo(m, guante, [Vector3(-0.020, y - 0.006, -0.036), Vector3(0.020, y, -0.033), Vector3(0.0365, y + 0.001, -0.010), Vector3(0.0295, y + 0.001, 0.0125)], 0.0098)
	EnMano._un_dedo(m, guante, [Vector3(-0.046, -0.086, -0.016), Vector3(-0.0415, -0.062, 0.002), Vector3(-0.0325, -0.038, 0.0135)], 0.0108)
	var brazo := Molde.barra(muneca + Vector3(0.0, -0.014, 0.0), muneca + Vector3(-0.060, -0.210, 0.070), 0.031, 0.046, 14)
	m.poner(brazo[0], manga, brazo[1])
	var puno := Molde.barra(muneca + Vector3(0, 0.004, 0), muneca + Vector3(-0.007, -0.028, 0.008), 0.0275, 0.0335, 14)
	m.poner(puno[0], guante, puno[1])
	m.en(_cuerpo)
	var h := Molde.new()
	helice_en(h, 1.0, Transform3D.IDENTITY)
	h.en(_helice)
	_helice.position = CENTRO
	_cuerpo.add_child(_helice)
	for de: Node3D in [_cuerpo, _helice]:
		for n in de.get_children():
			if n is MeshInstance3D:
				EnMano._acercar(n)
				(n as GeometryInstance3D).layers = VistaMira.CAPA_ARMA
				(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for d: Array in [["viento", "0,0", 150, Vector3(0.0035, -0.0245, 0.0)], ["unidad", "m/s", 46, Vector3(0.0185, -0.0110, 0.0)], ["mas", "MÁX 0,0", 42, Vector3(-0.0085, -0.0110, 0.0)], ["grados", "0,0 °C", 62, Vector3(0.0, -0.0420, 0.0)]]:
		var l := Label3D.new()
		l.text = d[1]
		l.font = load("res://letras/RobotoCondensed-Bold.ttf")
		l.font_size = d[2]
		l.pixel_size = 0.000145
		l.outline_size = 0
		l.modulate = Color("16201a")
		l.shaded = false
		l.no_depth_test = false
		l.layers = VistaMira.CAPA_ARMA
		l.position = d[3] + Vector3(0, 0, 0.0128)
		l.render_priority = 2
		_cuerpo.add_child(l)
		_letras[d[0]] = l


const CENTRO := Vector3(0, 0.050, 0)      ## el eje de la hélice
const RADIO := 0.0265

## Todo menos la hélice. `e` lo agranda para la foto de la tienda.
static func cuerpo_en(m: Molde, e: float, en: Transform3D) -> void:
	var verde := Colores.liso(Color("3f8f3a"), 0.62)
	var negro := Colores.liso(Color("15181a"), 0.55)
	var poner := func(malla: Mesh, de: Material, lugar: Transform3D) -> void:
		m.poner(malla, de, en * Transform3D(lugar.basis, lugar.origin * e))
	poner.call(Molde.bloque(Vector3(0.062, 0.100, 0.022) * e, 7.0), verde, Transform3D(Basis(), Vector3(0, -0.038, 0)))
	poner.call(Molde.bloque(Vector3(0.040, 0.020, 0.018) * e, 5.0), verde, Transform3D(Basis(), Vector3(0, 0.016, 0)))
	# El aro: un tubo abierto de frente, hecho de tramos para que se vea a través
	for k in 20:
		var a := TAU * k / 20.0
		var fuera := Vector3(cos(a), sin(a), 0) * (RADIO + 0.0045)
		poner.call(Molde.bloque(Vector3(0.0066, (RADIO + 0.008) * TAU / 20.0 * 1.10, 0.020) * e, 6.0), verde, Transform3D(Basis(Vector3.BACK, a), CENTRO + fuera))
	# Los tres radios que sostienen el eje, por detrás
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var b := Molde.barra(Vector3(0, 0, -0.007) * e, Vector3(cos(a) * RADIO, sin(a) * RADIO, -0.007) * e, 0.0011 * e, 0.0011 * e, 6)
		m.poner(b[0], negro, en * Transform3D(Basis(), CENTRO * e) * (b[1] as Transform3D))
	# Pantalla con su marco, y tres botones
	poner.call(Molde.bloque(Vector3(0.056, 0.050, 0.004) * e, 9.0), negro, Transform3D(Basis(), Vector3(0, -0.027, 0.0098)))
	poner.call(Molde.bloque(Vector3(0.050, 0.044, 0.002) * e, 10.0), Colores.mate(Color("a9b89c"), true), Transform3D(Basis(), Vector3(0, -0.027, 0.0114)))
	for x: float in [-0.017, 0.0, 0.017]:
		poner.call(Molde.bloque(Vector3(0.012, 0.0085, 0.004) * e, 5.0), Colores.liso(Color("d8a02c") if x == 0.0 else Color("2b2f31"), 0.5), Transform3D(Basis(), Vector3(x, -0.066, 0.0108)))


static func helice_en(m: Molde, e: float, en: Transform3D) -> void:
	var gris := Colores.liso(Color("2b3033"), 0.5)
	m.poner(Molde.bola(0.0048 * e, 0.0048 * e, 0.0062 * e), gris, en)
	for k in 6:
		var a := TAU * k / 6.0
		var pala := Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, 0.62)
		m.poner(Molde.bloque(Vector3(RADIO * 0.86, 0.0092, 0.0010) * e, 4.0), gris, en * Transform3D(pala, Basis(Vector3.BACK, a) * Vector3(RADIO * 0.50, 0, 0) * e))
