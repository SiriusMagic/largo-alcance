class_name Duelo
extends EnPuesto
## Contra un francotirador que también te busca, a más de kilómetro y medio. Nada lo marca: solo el destello de su lente antes de
## tirar, el polvo que levanta, el golpe cerca de ti y el estampido, que llega después. El observador apenas dice por qué lado.

const PUESTO := Vector2(-764, 1298)
const OTRO_PUESTO := Vector2(-790, 1315)  ## un muro a 31 m, para no tirar dos veces desde el mismo sitio
const FRENTE := Vector2(509, 25)          ## hacia donde miran los dos
const RECOGIDA := Vector2(-735, 1365)
const ALZA := 0.34                        ## las patas del bípode, largas: se tira 200 m hacia abajo
const SONIDO := 343.0                     ## metros por segundo
const BALA := 760.0                       ## la suya, de promedio en todo el viaje
const HACIA_EL_SOL := Vector3(-0.62, 0.50, 0.60)    ## la tarde: el sol a tu espalda y de frente al suyo
## Dónde puede estar: [centro, en qué parte de la ladera]. Cuatro piedras cada uno, a la vista de los dos puestos
const NIDOS: Array = [[Vector2(138, -328), "abajo, en el llano"], [Vector2(474, -322), "a media ladera"], [Vector2(360, 32), "abajo, en el llano"], [Vector2(660, 104), "a media ladera"], [Vector2(510, 26), "abajo, en el llano"], [Vector2(618, 530), "a media ladera"], [Vector2(378, -670), "a media ladera, lejos"]]
const ERROR := 6.5                        ## metros que se va su primer tiro
const AFINA := 0.56                       ## y cuánto baja con cada uno, si no te mueves
const TE_MOVISTE := 7.0

static var fijo := -1                     ## para las pruebas: en qué nido empieza

var rival := Rival.new()
var nido := 0
var oidos := 0                            ## tiros suyos que ya sonaron
var _error := ERROR
var _creia := Vector3.INF                 ## a dónde te apuntó la última vez
var _detalle := 0.0
var _radio := 4.0
var _hablo := 0
var _acabo := false


func _init() -> void:
	total = 0


## Las cuatro piedras de un nido: en fila, de través a la vista desde el puesto, a unos 12 m.
static func sitios_de(cual: int) -> Array[Vector2]:
	var c: Vector2 = NIDOS[cual][0]
	var va := (c - PUESTO).normalized()
	var lado := Vector2(-va.y, va.x)
	var lista: Array[Vector2] = []
	for k in 4:
		lista.append(c + lado * k * 12.0 + va * (3.0 if k % 2 == 1 else 0.0))
	return lista


func desplegar(p: Patrullas) -> void:
	for r in juego.mundo.ruinas:
		if Vector2(r.position.x, r.position.z).distance_to(OTRO_PUESTO) < 4.0:
			r.troneras[0].alza = ALZA
	ocupar(PUESTO, ALZA)
	observador.ultimo = Vector3(FRENTE.x, juego.mundo.altura(FRENTE.x, FRENTE.y), FRENTE.y)
	juego.mundo.lente_entero = Vector2(480, 320)
	_piedras()
	nido = fijo if fijo >= 0 else _azar.randi() % NIDOS.size()
	rival.mundo = juego.mundo
	rival.jugador = juego.jugador
	rival.rol = &"tirador"
	rival.preparar(PackedVector2Array([Vector2.ZERO]), 900)
	rival._azar.seed = _azar.randi()
	rival.sitios = sitios_de(nido)
	rival.sol = HACIA_EL_SOL.normalized()
	add_child(rival)
	rival.ponerse(_azar.randi() % 4)
	rival.queda = _azar.randf_range(20.0, 30.0)
	rival.disparo_lejano.connect(_te_tiro)
	rival.se_movio.connect(_se_cambio)
	rival.cayo.connect(_cayo)


## Una piedra delante de cada sitio y dos grandes por nido, para que haya dónde mirar. Iguales en todos: verlas no dice nada.
func _piedras() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 311
	var lugares: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var cuerpo := StaticBody3D.new()
	add_child(cuerpo)
	for i in NIDOS.size():
		var va := (NIDOS[i][0] as Vector2 - PUESTO).normalized()
		var lado := Vector2(-va.y, va.x)
		var donde: Array = []
		for s in sitios_de(i):
			donde.append([s - va * 0.95, Vector3(0.95, 0.42, 0.50), 0.18])
		donde.append([(NIDOS[i][0] as Vector2) + va * 7.0 - lado * 4.0, Vector3(2.6, 1.9, 2.0), 0.5])
		donde.append([(NIDOS[i][0] as Vector2) + va * 6.0 + lado * 43.0, Vector3(2.1, 1.5, 1.8), 0.4])
		for d: Array in donde:
			var talla: Vector3 = d[1]
			var x: float = d[0].x
			var z: float = d[0].y
			var base := Basis(Vector3.UP, atan2(-va.x, -va.y) + azar.randf_range(-0.12, 0.12)).scaled(talla)
			var en := Vector3(x, juego.mundo.altura(x, z) + (d[2] as float), z)
			var cual := azar.randi() % 3
			(lugares[cual] as Array[Transform3D]).append(Transform3D(base, en))
			juego.mundo.anotar_piedra(en, maxf(talla.x, talla.y))
			var forma := CollisionShape3D.new()
			var casco := ConvexPolygonShape3D.new()
			var puntos := PackedVector3Array()
			for v in Selva.piedra(cual + 1).get_faces():
				puntos.append(base * v)
			casco.points = puntos
			forma.shape = casco
			forma.position = en
			cuerpo.add_child(forma)
	for k in 3:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = Selva.piedra(k + 1)
		multi.instance_count = lugares[k].size()
		for i in lugares[k].size():
			multi.set_instance_transform(i, lugares[k][i])
		var nodo := MultiMeshInstance3D.new()
		nodo.multimesh = multi
		nodo.material_override = Colores.roca()
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nodo)


# --- Lo que lee la partida ----------------------------------------------------------------------

func avance() -> Array:
	return [0 if rival.en_pie else 1, 1, "francotirador"]


func bienvenida() -> String:
	return "Hay un francotirador en la ladera de enfrente. Te está buscando"


func guia() -> String:
	if not rival.en_pie:
		return ""
	return "Busca el destello antes de su tiro y el polvo después" if rival.gastadas == 0 else "Del golpe al estampido, cada segundo son unos 600 m"


func parte_del_pago() -> float:
	return 1.0


# --- Cada cuadro ----------------------------------------------------------------------------------

func avanzar(delta: float) -> void:
	rival.luz = clampf(juego.clima.luz(), 0.0, 1.0)
	rival.aire = juego.clima.viento()
	if juego.hud.hoja == &"" and not juego.en_escena():
		rival.avanzar(delta)
	_detalle -= delta
	if _detalle <= 0.0:
		_detalle = 0.2
		var c := juego.jugador.camara_activa()
		var campo := juego.jugador.campo() if juego.jugador.con_lente() else deg_to_rad(c.fov)
		rival.detallar(1.3 * 1080.0 / (2.0 * tan(campo * 0.5)) / maxf(1.0, c.global_position.distance_to(rival.global_position)), true)
	# El telescopio barre la ladera; si brilló o tiró, se vuelve hacia allá, sin dar con él
	observador.avanzar(delta)
	_radio -= delta
	if _radio > 0.0 or not rival.en_pie or juego.hud.voz_puesta():
		return
	_radio = _azar.randf_range(20.0, 28.0)
	_hablo += 1
	match _hablo % 3:
		1: decir("No lo veo. Está al frente, entre kilómetro y medio y dos y medio" if rival.gastadas == 0 else "No dispares dos veces desde el mismo sitio. Hay otro muro a la izquierda")
		2: decir(viento())
		_: decir("Si te quedas quieto, cada tiro te cae más cerca")


# --- Él te tira a ti --------------------------------------------------------------------------------

## La bala sale, viaja, golpea; y después llega el estampido.
func _te_tiro(r: Rival) -> void:
	var j := juego.jugador
	var yo := j.ojos()
	if _creia == Vector3.INF or _creia.distance_to(yo) > TE_MOVISTE:
		_error = ERROR * (1.35 if juego.cobijo.en == Cobijo.En.SOMBRA else 1.0)
	else:
		_error *= AFINA
	_creia = yo
	var lejos := r.ojos().distance_to(yo)
	var blanco := yo
	var acierta := _error < 0.75
	if not acierta:
		var a := _azar.randf() * TAU
		var va := (yo - r.ojos()).normalized()
		var lado := va.cross(Vector3.UP).normalized()
		blanco += lado * cos(a) * _error + Vector3(0, -absf(sin(a)) * _error * 0.45, 0)
	var dano := _azar.randf_range(26.0, 38.0) * (Dificultad.de("dano") as float) if acierta else 0.0
	get_tree().create_timer(lejos / BALA, false).timeout.connect(func() -> void:
		if is_instance_valid(r):
			juego.recibir_tiro(r, dano, Vector3.INF if acierta else blanco)
			juego.sonar(&"roce", -10.0, 0.8))
	get_tree().create_timer(lejos / SONIDO, false).timeout.connect(func() -> void:
		oidos += 1
		juego.sonar(&"tiro_308", -15.0, 0.62))
	get_tree().create_timer(lejos / SONIDO + 1.3, false).timeout.connect(func() -> void:
		if rival.en_pie:
			decir("Tiro de allá: %s" % sector(r.global_position), true)
			_radio = 14.0)
	# El observador se vuelve hacia ese lado, con un error de cien metros
	var ahi := r.global_position + Vector3(_azar.randf_range(-100, 100), 0, _azar.randf_range(-100, 100))
	observador.ultimo = Vector3(ahi.x, juego.mundo.altura(ahi.x, ahi.z) + 1.0, ahi.z)


## Por dónde, a bulto: de qué lado del frente, en qué parte de la ladera y entre qué distancias. Nunca un punto.
func sector(donde: Vector3) -> String:
	var yo := juego.jugador.global_position
	var frente := Vector2(FRENTE.x - yo.x, FRENTE.y - yo.z)
	var angulo := rad_to_deg(frente.angle_to(Vector2(donde.x - yo.x, donde.z - yo.z)))
	var lado := "al centro" if absf(angulo) < 6.0 else ("a la derecha" if angulo > 0.0 else "a la izquierda")
	var d := yo.distance_to(donde)
	var de := floori((d - 90.0) / 200.0) * 200
	return "%s, %s, entre %s y %s metros" % [lado, NIDOS[nido][1], Hud.miles(de).replace(" ", "\u00a0"), Hud.miles(de + 400).replace(" ", "\u00a0")]


func _se_cambio(_r: Rival) -> void:
	if _azar.randf() < 0.6:
		decir("Se movió. Sigue por ahí")


# --- Tú le tiras a él -------------------------------------------------------------------------------

func dieron(r: Rival, zona: StringName, metros: int, entera: bool, perfora: bool) -> void:
	var que := r.recibir_bala(zona, 62.0, entera, perfora)
	juego.hud.dio(Hud.Dio.CAYO if que.cayo else Hud.Dio.HERIDO)
	if que.cayo:
		juego.metros_al_jefe = metros
		juego.hud.avisar("Francotirador abatido a %s m" % Hud.miles(metros), Colores.VERDE, 6.0)
		return
	juego.hud.avisar("Herido %s: se va a cambiar de sitio" % Guardia.DONDE[zona], Hud.AMBAR, 3.0)
	r.cambiar()


## Una bala tuya cerca: se cambia de piedra.
func pego_cerca(punto: Vector3) -> void:
	if rival.en_pie and punto.distance_to(rival.global_position) < 14.0:
		rival.cambiar()
		if _azar.randf() < 0.7:
			decir("Cerca. Se está moviendo", true)


func _cayo(_g: Guardia) -> void:
	_acabo = true
	var a := Operaciones.recogida(juego.campana.operacion)
	var va := Vector3(a.x, 0, a.y) - juego.jugador.global_position
	decir("Cayó. Se acabó. El helicóptero baja a %d metros, al %s" % [roundi(Vector2(va.x, va.z).length()), Escuadra.rumbo_de(va)], true)
