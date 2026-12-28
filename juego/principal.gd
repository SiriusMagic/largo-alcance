class_name Principal
extends Node3D
## Une todo: valle, jugador, telémetro, disparo y resultados.

const ALCANCE_LASER := 3000.0
const TIEMPO_LASER := 0.45
const RECARGA := 1.6
const TORRETA_MAXIMA := 40.0
const SONIDO := 340.0           ## m/s: el golpe del acero llega después que la bala
const ARCHIVO := "user://record.cfg"

@onready var mundo: Mundo = $Mundo
@onready var jugador: Jugador = $Jugador
@onready var hud: Hud = $Pantalla/Hud

var blancos: Array[Blanco] = []
var torreta := 0.0
var punto_medido := Vector3.INF
var disparos := 0
var aciertos := 0
var recarga := 0.0
var _giro_tiempo := 0.0
var _clic_previo := 0
var _voces := {}


func _ready() -> void:
	for nodo in $Blancos.get_children():
		var b := nodo as Blanco
		b.position.y = mundo.altura(b.position.x, b.position.z)
		blancos.append(b)
		b.derribado.connect(_al_derribar)
	jugador.suelo = mundo.altura
	jugador.position.y = mundo.altura(jugador.position.x, jugador.position.z) + 0.1
	var lugares: Array[Vector3] = []
	for b in blancos:
		lugares.append(b.position)
		# La placa se pone de frente al Mirador
		var d := jugador.position - b.position
		b.rotation.y = atan2(d.x, d.z)
	mundo.construir(jugador.position, lugares)
	hud.jugador = jugador
	hud.blancos = blancos
	hud.boton.connect(_al_tocar)
	jugador.piso.connect(func() -> void: sonar(&"paso", -14.0, randf_range(0.9, 1.1)))
	for nombre: String in ["disparo", "cerrojo", "clic", "laser", "acero", "polvo", "paso", "ambiente"]:
		var voz := AudioStreamPlayer.new()
		voz.stream = load("res://sonidos/%s.wav" % nombre)
		voz.max_polyphony = 3
		add_child(voz)
		_voces[StringName(nombre)] = voz
	(_voces[&"ambiente"] as AudioStreamPlayer).finished.connect(func() -> void: sonar(&"ambiente", -20.0))
	sonar(&"ambiente", -20.0)
	var guardado := ConfigFile.new()
	if guardado.load(ARCHIVO) == OK:
		hud.record = guardado.get_value("record", "metros", 0)
		aciertos = guardado.get_value("record", "aciertos", 0)
	_rehacer_tarjeta()


func sonar(cual: StringName, volumen := 0.0, tono := 1.0) -> void:
	var voz: AudioStreamPlayer = _voces[cual]
	voz.volume_db = volumen
	voz.pitch_scale = tono
	voz.play()


func _physics_process(delta: float) -> void:
	var teclas := Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
	jugador.girar(hud.giro)
	hud.giro = Vector2.ZERO
	jugador.mover(hud.palanca if hud.palanca != Vector2.ZERO else teclas, delta)
	recarga = maxf(0.0, recarga - delta)
	_mover_torreta(delta)
	hud.torreta = torreta
	hud.cargando = recarga / RECARGA
	hud.derribados = blancos.filter(func(b: Blanco) -> bool: return not b.en_pie).size()
	hud.guia = _guia()


## Un toque sube o baja 0.1. Si se mantiene, corre cada vez más rápido.
func _mover_torreta(delta: float) -> void:
	if hud.girar_torreta == 0:
		_giro_tiempo = 0.0
		torreta = snappedf(torreta, 0.1)
		return
	_giro_tiempo += delta
	if _giro_tiempo > 0.3:
		var rapidez := clampf((_giro_tiempo - 0.3) * 5.0, 1.0, 9.0)
		torreta = clampf(torreta + hud.girar_torreta * rapidez * delta, 0.0, TORRETA_MAXIMA)
	var clic := roundi(torreta * 10.0)
	if clic != _clic_previo:
		_clic_previo = clic
		sonar(&"clic", -10.0)


func _al_tocar(id: StringName) -> void:
	match id:
		&"mira":
			jugador.apuntar(true)
			hud.soltar_todo()
		&"salir":
			jugador.apuntar(false)
			hud.soltar_todo()
		&"ayuda":
			hud.ayuda = not hud.ayuda
			sonar(&"clic", -10.0)
		&"menos", &"mas":
			var antes := jugador.aumento
			jugador.aumento = clampi(antes + (1 if id == &"mas" else -1), 0, Jugador.AUMENTOS.size() - 1)
			if jugador.aumento != antes:
				sonar(&"clic", -10.0, 0.8)
		&"subir", &"bajar":
			torreta = clampf(snappedf(torreta + hud.girar_torreta * 0.1, 0.1), 0.0, TORRETA_MAXIMA)
			_clic_previo = roundi(torreta * 10.0)
			sonar(&"clic", -10.0)
		&"medir":
			medir()
		&"disparar":
			disparar()


# --- Telémetro ------------------------------------------------------------

func medir() -> void:
	if hud.midiendo:
		return
	hud.midiendo = true
	sonar(&"laser", -8.0)
	# El rayo sale al tocar: si el pulso se mueve después, no cambia la lectura
	var desde := jugador.ojos()
	var consulta := PhysicsRayQueryParameters3D.create(desde, desde + jugador.direccion() * ALCANCE_LASER, 1)
	var eco := get_world_3d().direct_space_state.intersect_ray(consulta)
	await get_tree().create_timer(TIEMPO_LASER).timeout
	hud.midiendo = false
	if eco.is_empty():
		punto_medido = Vector3.INF
		hud.distancia = -2.0
		hud.correccion_ideal = NAN
	else:
		punto_medido = eco.position
		var d := punto_medido - desde
		hud.distancia = d.length()
		hud.correccion_ideal = maxf(0.0, Balistica.correccion(Vector2(d.x, d.z).length(), d.y))
	_rehacer_tarjeta()


## Sin medir, la tarjeta cubre todo el alcance. Al medir, se acerca a esa distancia.
func _rehacer_tarjeta() -> void:
	var inicio := 400.0
	var salto := 200.0
	if hud.distancia > 0.0:
		salto = 50.0
		inicio = maxf(Balistica.CERO, roundf(hud.distancia / salto) * salto - 4 * salto)
	var filas: Array[Vector2] = []
	for i in 9:
		var d := inicio + salto * i
		filas.append(Vector2(d, Balistica.correccion(d)))
	hud.poner_tarjeta(filas)

# --- Disparo --------------------------------------------------------------

func disparar() -> void:
	if recarga > 0.0:
		return
	recarga = RECARGA
	disparos += 1
	sonar(&"disparo", 0.0, randf_range(0.97, 1.03))
	get_tree().create_timer(0.75).timeout.connect(func() -> void: sonar(&"cerrojo", -8.0))
	var elevar := Balistica.angulo_cero() + torreta * Balistica.MIL
	var bala := Bala.new()
	add_child(bala)
	bala.choco.connect(_al_chocar.bind(_resultado_previsto(elevar)))
	bala.se_perdio.connect(func(_b: Bala) -> void: hud.avisar("La bala se perdió de vista"))
	bala.disparar(jugador.ojos(), jugador.direccion(elevar) * Balistica.VELOCIDAD)
	jugador.golpe_retroceso = jugador.campo() * 0.10


## Lo que diría un observador: por dónde pasa la bala respecto al blanco que se apuntaba.
func _resultado_previsto(elevar: float) -> String:
	var linea := jugador.direccion()
	var elegido: Blanco = null
	var menor := 0.012
	for b in blancos:
		var angulo := linea.angle_to(b.centro() - jugador.ojos())
		if b.en_pie and angulo < menor:
			menor = angulo
			elegido = b
	if elegido == null:
		return ""
	var d := elegido.centro() - jugador.ojos()
	var plano := Vector2(d.x, d.z)
	var vista := Vector2(linea.x, linea.z).normalized()
	var horizontal := plano.dot(vista)
	var a_la_derecha := -(vista.x * plano.y - vista.y * plano.x)
	var llegada := Balistica.altura_en(horizontal, jugador.cabeceo + elevar)
	if llegada.x == -INF:
		return "La bala no llegó"
	var alto := llegada.x - d.y
	if absf(alto) >= absf(a_la_derecha) * 0.5:
		var mils := absf(alto) / d.length() / Balistica.MIL
		return "%s m %s: %s %s" % [Hud.decimal(absf(alto)), "alto" if alto > 0 else "bajo", "baja" if alto > 0 else "sube", Hud.decimal(mils)]
	return "%s m a la %s" % [Hud.decimal(absf(a_la_derecha)), "derecha" if a_la_derecha > 0 else "izquierda"]


func _al_chocar(bala: Bala, punto: Vector3, normal: Vector3, contra: Object, previsto: String) -> void:
	var metros := roundi(punto.distance_to(bala.origen))
	if contra.has_meta(&"blanco"):
		_chispas(punto, metros)
		(contra.get_meta(&"blanco") as Blanco).golpear()
		aciertos += 1
		var marca := metros > hud.record
		if marca:
			hud.record = metros
		var guardar := ConfigFile.new()
		guardar.set_value("record", "metros", hud.record)
		guardar.set_value("record", "aciertos", aciertos)
		guardar.save(ARCHIVO)
		hud.avisar("¡Impacto!  %s m en %s s%s" % [Hud.miles(metros), Hud.decimal(bala.tiempo), "  ·  nuevo récord" if marca else ""], Colores.VERDE, 5.0)
		get_tree().create_timer(metros / SONIDO).timeout.connect(
			func() -> void: sonar(&"acero", -2.0 - metros / 250.0))
		return
	_polvo(punto + normal * 0.2, metros)
	hud.avisar(previsto if previsto != "" else "Dio en el suelo a %s m" % Hud.miles(metros))
	get_tree().create_timer(metros / SONIDO).timeout.connect(
		func() -> void: sonar(&"polvo", -8.0 - metros / 150.0))


func _al_derribar(_b: Blanco) -> void:
	if blancos.any(func(b: Blanco) -> bool: return b.en_pie):
		return
	await get_tree().create_timer(6.0).timeout
	hud.avisar("Valle completo con %d disparos. Los blancos vuelven a subir." % disparos, Colores.VERDE, 6.0)
	disparos = 0
	for b in blancos:
		b.levantar()


func _polvo(punto: Vector3, metros: int) -> void:
	var tam := 0.5 + metros * 0.0009
	for i in 5:
		var corrido := Vector3(randf_range(-0.6, 0.6), randf_range(0.1, 1.0), randf_range(-0.6, 0.6)) * tam
		_bola(punto + corrido, tam * randf_range(0.5, 0.9), Color(0.93, 0.84, 0.68, 0.75), 1.6, tam * 1.6)


func _chispas(punto: Vector3, metros: int) -> void:
	var tam := 0.15 + metros * 0.0003
	for i in 6:
		_bola(punto + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.3) * tam, tam * 0.5, Color(1.0, 0.82, 0.35, 0.95), 0.45, tam * 2.0)


func _bola(punto: Vector3, radio: float, color: Color, dura: float, sube: float) -> void:
	var bola := MeshInstance3D.new()
	var malla := SphereMesh.new()
	malla.radial_segments = 8
	malla.rings = 4
	malla.radius = 0.5
	malla.height = 1.0
	bola.mesh = malla
	var material := Colores.mate(color, true).duplicate() as StandardMaterial3D
	bola.material_override = material
	bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bola)
	bola.global_position = punto
	bola.scale = Vector3.ONE * radio
	var t := bola.create_tween().set_parallel()
	t.tween_property(bola, "scale", Vector3.ONE * radio * 2.6, dura).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	t.tween_property(bola, "position:y", punto.y + sube, dura)
	t.tween_property(material, "albedo_color:a", 0.0, dura)
	t.chain().tween_callback(bola.queue_free)


# --- Guía de los primeros tiros ---------------------------------------------

func _guia() -> String:
	if aciertos > 0:
		return ""
	if not jugador.apuntando:
		return "Pon una marca roja en el centro y toca MIRA"
	if hud.distancia <= 0.0:
		return "1. Pon la cruz sobre la placa y toca MEDIR"
	if absf(torreta - hud.correccion_ideal) > 0.35:
		return "2. Busca %s m en la tarjeta y pon ese número en la torreta" % Hud.miles(roundi(hud.distancia))
	return "3. Cruz sobre la placa y FUEGO"
