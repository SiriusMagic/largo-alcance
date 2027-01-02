class_name Guardia
extends Caminante
## Un guardia que patrulla. Oye tus pasos y tus tiros, te ve según tu postura y la distancia, avisa a los suyos,
## te busca donde te oyó por última vez y dispara si te tiene a la vista.

enum Estado { PATRULLA, SOSPECHA, ALERTA, BUSCA, CAIDO, CUBRE, HUYE }

signal vio(guardia: Guardia)            ## pasó a alerta
signal tiro(guardia: Guardia, dano: float, hacia: Vector3)   ## disparó; daño 0 si falló. INF: iba a ti
signal cayo(guardia: Guardia)

const CAPA := 4                          ## capa de física: el láser y la bala la ven; caminar no
const VISTA: Array[float] = [260.0, 150.0, 65.0]     ## metros a los que te ve de pie, agachado y acostado
const ALCANCE := 260.0                   ## del fusil
const LEJOS := 180.0                     ## desde aquí solo tira ráfagas para que no asomes
const MEDIO := 90.0                      ## de aquí a LEJOS, tiros espaciados y rodeo
const CERCA := 35.0                      ## más cerca que esto, dispara rápido y sin parar
## Con qué probabilidad te da a esa distancia, de pie y a la luz: [metros, probabilidad]. Números de juego.
const TINO: Array = [[0.0, 0.68], [35.0, 0.58], [60.0, 0.44], [90.0, 0.29], [130.0, 0.13], [180.0, 0.045], [260.0, 0.012]]
const OJOS := 1.55
const HAZ := 34.0                        ## metros a los que llega su linterna
const ABRE_HAZ := 0.27                   ## radianes a cada lado

var en_pie := true
var marcado := false                     ## lo marcó el telémetro
var visto := false                       ## lo señaló el observador o Charlie Bravo
var escondido := false                   ## espera agachado tras una roca y se asoma cada tanto
var estado := Estado.PATRULLA
var sospecha := 0.0                      ## 0 a 100
var ultimo := Vector3.ZERO               ## dónde cree que estás
var ruta := PackedVector2Array()
var vigila := Vector2.ZERO               ## hacia dónde mira el que está escondido
var jugador: Jugador
var companeros: Array[Guardia] = []
var te_ve := false
var vida := 100.0                        ## la llena al nacer su papel y la dificultad; con poca, cojea o apunta mal
var vida_llena := 100.0
var pierna_mal := false
var brazo_mal := false
var placa := false                       ## lleva placa: aguanta una bala común

var es_jefe := false:
	set(si):
		es_jefe = si
		llenar_vida()
var de_selva := false
var de_nieve := false
var rol := &"fusilero":                  ## fusilero, tirador o lider: dice qué lleva encima
	set(cual):
		rol = cual
		llenar_vida()
var moral := 1.0                         ## de 0 a 1; con poca, huye
var se_ve_a := 55.0                      ## ya caído: a cuántos metros lo ve una patrulla
var tirado := 0.0                        ## segundos desde que cayó, hasta uno
var callado := false                     ## cayó sin ruido: solo se entera quien lo esté mirando
var hallado := false                     ## ya caído: otro encontró el cuerpo
var gastadas := 0                        ## balas que disparó
var a_la_cabeza := false                 ## dónde le pegó el tiro que lo bajó
var placa_rota := false
var _refugio := Vector3.INF              ## detrás de qué se cubre, o hacia dónde huye
var _dura := 0.0
var _flanco := Vector3.INF               ## da un rodeo antes de ir a buscarte
var _plazo := 32.0                       ## cuánto busca antes de rendirse
var refuerzo := false                    ## llegó en la camioneta: no cuenta para el encargo
var oleada := false                      ## vino por la orden de francotirar: avanza hacia ti y te busca con más ganas
var lleva: Civil                         ## se lleva a alguien del hospital
var asedia := 0.0                        ## segundos junto a la pared
var corriendo := false
var relevo := 0.0                        ## segundos hasta cubrirse o volver a correr
var a_bordo: Camioneta
var variante := 0
var debe := 0.0                          ## tiempo que le falta vivir, si se saltó cuadros
var turno := false                       ## le toca disparar: no tiran todos a la vez
var linterna := false:                   ## de noche, algunos buscan con una
	set(si):
		linterna = si
		_ver_haz()
var nervioso := 1.0                      ## camina más rápido y se queda menos en cada punto
var vista := 1.0                         ## cuánto ve comparado con los demás
var en_panico := false                   ## el último: suelta el fusil y corre
var suprime := false                     ## le toca tirar a donde te vio por última vez
var _pose := Node3D.new()                ## lo que cae al abatirlo
var _figura: FiguraGuardia               ## la de cerca; se hace cuando hace falta
var _fina: FiguraEnemigo                 ## la mejor, con huesos: solo para los pocos que se ven grandes
var pide_fina := false
var _lejos := MeshInstance3D.new()
var _vaiven := 0.0
var _cuerpo := StaticBody3D.new()
var _capsula := CapsuleShape3D.new()
var _forma := CollisionShape3D.new()
var _tramo := 0
var _acude := false                      ## corre hacia el helicóptero
var _espera := 0.0
var _reloj := 0.0                        ## cuánto lleva en este estado
var _sin_verte := 0.0
var _mirar := 0.0                        ## turno de la vista: no todos los cuadros
var _gatillo := 0.0
var _postura := 0


func preparar(camino: PackedVector2Array, semilla: int) -> void:
	ruta = camino
	_azar.seed = semilla
	_mirar = _azar.randf() * 0.2
	_lado = 1.0 if semilla % 2 == 0 else -1.0
	position = Vector3(ruta[0].x, 0, ruta[0].y)


func _ready() -> void:
	llenar_vida()
	add_child(_pose)
	_lejos.mesh = FiguraGuardia.lejana(variante, es_jefe, de_selva, de_nieve)
	_lejos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pose.add_child(_lejos)
	_capsula.radius = 0.30
	_capsula.height = 1.80
	_forma.shape = _capsula
	_forma.position.y = 0.90
	_cuerpo.collision_layer = CAPA
	_cuerpo.collision_mask = 0
	_cuerpo.set_meta(&"guardia", self)
	_cuerpo.add_child(_forma)
	add_child(_cuerpo)
	position.y = mundo.altura(position.x, position.z)


## `alto`: cuántos píxeles mide en la pantalla. Cerca o por la mira se ve entero; chico, en una sola malla.
func detallar(alto: float, a_la_vista: bool) -> void:
	var entero := alto > (24.0 if _figura != null and _figura.visible else 30.0)
	if pide_fina and a_la_vista and _fina == null:
		_fina = FiguraEnemigo.new()
		_fina.tono = FiguraGuardia.tono_de(variante, es_jefe, de_selva, de_nieve)
		_fina.traje = FiguraEnemigo.ropa_de(_fina.tono, placa, de_nieve)
		_pose.add_child(_fina)
	var fina := pide_fina and _fina != null
	if _fina != null:
		_fina.visible = fina and a_la_vista
	if entero and a_la_vista and not fina and _figura == null:
		_figura = FiguraGuardia.new()
		_figura.variante = variante
		_figura.con_placa = placa
		_figura.es_jefe = es_jefe
		_figura.de_selva = de_selva
		_figura.de_nieve = de_nieve
		_pose.add_child(_figura)
	if _figura != null:
		_figura.visible = entero and a_la_vista and not fina
	_lejos.visible = alto > 1.2 and not (_figura != null and _figura.visible) and not (_fina != null and _fina.visible)


func centro() -> Vector3:
	return global_position + Vector3(0, 1.1 if _postura == 0 else 0.7, 0)


func ojos() -> Vector3:
	return global_position + Vector3(0, OJOS if _postura == 0 else 1.0, 0)


## `oido` son los metros a los que se oyen tus pasos, y `tapa` cuánto tapa la lluvia la vista (0 a 1).
func avanzar(delta: float, oido: float, tapa: float) -> void:
	if not en_pie or a_bordo != null:
		return
	if sujeto:
		_postura = 0
		_mostrar(0.0, delta)
		return
	_lento = maxf(0.0, _lento - delta)
	if _aturdido > 0.0:
		# Encogido y sin saber hacia dónde mira
		_aturdido -= delta
		_postura = 1
		_quieto(delta, rotation.y + sin(_reloj * 5.0 + _mirar) * 0.6)
		_reloj += delta
		return
	_reloj += delta
	if _otro_t > 0.0:
		_otro_t -= delta
	_mirar -= delta
	if _mirar <= 0.0:
		_sentir(0.2, oido, tapa)
		_mirar = 0.2
	if _otro_t > 0.0 and not te_ve and is_instance_valid(_otro) and not estado in [Estado.HUYE, Estado.CUBRE]:
		_postura = 1
		_quieto(delta, _rumbo(_otro.global_position))
		return
	match estado:
		Estado.PATRULLA:
			_patrullar(delta)
		Estado.SOSPECHA:
			_investigar(delta)
		Estado.ALERTA:
			_combatir(delta)
		Estado.BUSCA:
			_buscar(delta)
		Estado.CUBRE:
			_cubrirse(delta)
		Estado.HUYE:
			_huir(delta)


var _otro: Companero                     ## uno de los tuyos al que le está tirando
var _otro_t := 0.0

## Se para, se agacha y le tira a uno de la escuadra.
func tirar_a(c: Companero) -> void:
	_otro = c
	_otro_t = _azar.randf_range(0.9, 1.7)
	gastadas += 1


var sujeto := false                      ## lo tienen por la espalda: no ve, no tira y no avisa

func sujetar() -> void:
	sujeto = true
	te_ve = false
	turno = false
	suprime = false
	_otro_t = 0.0
	moviendose = false


## Se va quedando sin fuerzas, de 0 a 1.
func vencer(cuanto: float) -> void:
	_pose.rotation.x = -0.15 * cuanto
	_pose.position.y = -0.10 * cuanto


## Se soltó: se da vuelta y avisa.
func soltar(donde: Vector3) -> void:
	sujeto = false
	_pose.rotation.x = 0.0
	_pose.position.y = 0.0
	if estado == Estado.HUYE:
		_pasar(Estado.BUSCA)
	alertar(donde, true)


var _aturdido := 0.0                     ## segundos sin ver ni disparar
var _lento := 0.0                        ## y después, un rato caminando a medias

func aturdir(segundos: float, despues: float) -> void:
	if sujeto or not en_pie or a_bordo != null:
		return
	_aturdido = maxf(_aturdido, segundos)
	_lento = maxf(_lento, segundos + despues) if despues > 0.0 else _lento
	te_ve = false
	turno = false
	_gatillo = _azar.randf_range(0.8, 1.6)
	sospecha = maxf(sospecha, 60.0)


func _mira_hacia(p: Vector3) -> bool:
	var va := p - global_position
	return absf(Vector2(va.x, va.z).angle_to(Vector2(-global_basis.z.x, -global_basis.z.z))) < 1.1


## El gas: tose, pierde el ánimo y sale corriendo de la nube.
func ahogar(de: Vector3) -> void:
	if not en_pie or a_bordo != null or (estado == Estado.HUYE and _aturdido <= 0.0):
		return
	moral = maxf(0.0, moral - 0.12)
	te_ve = false
	turno = false
	_lento = 6.0
	huir(de, 9.0)


func _ir(p: Vector3, rapidez: float, delta: float, cerca := 1.5) -> bool:
	return super(p, rapidez * (0.5 if _lento > 0.0 else 1.0) * (0.55 if pierna_mal else 1.0), delta, cerca)


# --- Oír y ver ---------------------------------------------------------------

func _sentir(paso: float, oido: float, tapa: float) -> void:
	var d := global_position.distance_to(jugador.global_position)
	var antes := sospecha
	te_ve = _lo_ve(d, tapa)
	if te_ve:
		var limite := _limite(tapa)
		sospecha += paso * (8.0 + 115.0 * pow(1.0 - d / limite, 1.3))
		ultimo = jugador.global_position
		_sin_verte = 0.0
		_vio.append(ultimo)
		if _vio.size() > 7:
			_vio.pop_front()
	else:
		_sin_verte += paso
		_vio.clear()
	if d < oido:
		# Cuanto más lejos, peor calcula de dónde vino
		sospecha += paso * lerpf(90.0, 25.0, d / oido)
		if not te_ve:
			ultimo = _cerca_de(jugador.global_position, d * 0.15)
	if sospecha <= antes and estado == Estado.PATRULLA:
		sospecha -= paso * 9.0
	sospecha = clampf(sospecha, 0.0, 100.0)
	if estado == Estado.HUYE:
		return
	if sospecha >= 100.0 and estado != Estado.ALERTA and jugador.en_duda:
		sospecha = 99.0                    # vio algo en el agua: todavía puedes hundirte
	elif sospecha >= 100.0 and estado != Estado.ALERTA:
		alertar(ultimo, true)
	elif sospecha > 35.0 and estado == Estado.PATRULLA:
		_pasar(Estado.SOSPECHA)


func _limite(tapa: float) -> float:
	if jugador.nado != null and jugador.nado.bajo_el_agua():
		return Nado.TE_VEN_ABAJO
	var limite: float = VISTA[jugador.postura] * (1.0 - 0.25 * tapa) * jugador.se_nota * (0.5 if jugador.entre_matas else 1.0)
	if Vector2(jugador.velocity.x, jugador.velocity.z).length() > Jugador.CORRE_DESDE:
		limite *= 1.3
	limite *= Dificultad.de("vista") * jugador.delata * jugador.tras_el_muro(global_position) * vista * (1.5 if estado == Estado.ALERTA else 1.0) * (1.8 if oleada else 1.0)
	if jugador.nado != null:
		limite *= 1.0 - jugador.nado.bono()
	# Echado en el pasto o con barro encima. Si ya te vio y pelea contigo, sirve menos
	limite *= 1.0 - jugador.pegado * (0.35 if estado == Estado.ALERTA else 1.0)
	# Tapado en el suelo y sin que te haya visto taparte: hay que pasarte casi por encima
	return minf(limite, jugador.tope_oculto) if _sin_verte > 1.2 or estado != Estado.ALERTA else limite


func _lo_ve(d: float, tapa: float) -> bool:
	if d > _limite(tapa):
		return false
	var hacia := jugador.global_position - global_position
	var frente := -global_basis.z
	var abierto := 1.9 if estado == Estado.ALERTA else 1.05      # radianes a cada lado
	var giro := absf(Vector2(hacia.x, hacia.z).angle_to(Vector2(frente.x, frente.z)))
	# Pegado a él te nota de reojo, pero nunca con la nuca: por la espalda solo te delata el ruido
	if giro > (abierto if d > 4.0 else maxf(abierto, 2.05)):
		return false
	return not Nube.tapa(ojos(), jugador.ojos()) and hay_linea(jugador.ojos())


static var _cono: ArrayMesh
const CAPA_HAZ := 18                     ## la de la luz de las linternas: con térmica no se dibuja
var _haz: MeshInstance3D
var _barre := 0.0

## Hacia dónde apunta su linterna: barre a los lados mientras camina, y a ti si te ve.
func hacia_la_luz() -> Vector3:
	if te_ve:
		return ojos().direction_to(jugador.ojos())
	return (-global_basis.z).rotated(Vector3.UP, sin(_barre + variante) * 0.38).rotated(global_basis.x, -0.10)


func _ver_haz() -> void:
	if linterna and _haz == null:
		_haz = MeshInstance3D.new()
		_haz.mesh = _malla_del_haz()
		_haz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_haz.set_meta(&"frio", true)         # la luz no es calor
		_haz.set_layer_mask_value(1, false)
		_haz.set_layer_mask_value(CAPA_HAZ, true)
		add_child(_haz)
	if _haz != null:
		_haz.visible = linterna and en_pie


## Un cono de aire alumbrado: brilla en la punta y se apaga a lo lejos. No es una luz, así que no cuesta.
static func _malla_del_haz() -> ArrayMesh:
	if _cono != null:
		return _cono
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lejos := 15.0
	for capa: Array in [[0.055, 0.34], [0.17, 0.13], [0.27, 0.06]]:
		var r: float = lejos * tan(capa[0])
		for k in 14:
			var a := TAU * k / 14.0
			var b := TAU * (k + 1) / 14.0
			t.set_color(Color(0.86, 0.93, 1.0, capa[1]))
			t.add_vertex(Vector3.ZERO)
			t.set_color(Color(0.86, 0.93, 1.0, 0.0))
			t.add_vertex(Vector3(cos(a) * r, sin(a) * r, -lejos))
			t.set_color(Color(0.86, 0.93, 1.0, 0.0))
			t.add_vertex(Vector3(cos(b) * r, sin(b) * r, -lejos))
	_cono = t.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	m.no_depth_test = false
	_cono.surface_set_material(0, m)
	return _cono


## Nada del valle entre sus ojos y ese punto.
func hay_linea(punto: Vector3) -> bool:
	return visible and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojos(), punto, 1)).is_empty()


func _cerca_de(p: Vector3, error: float) -> Vector3:
	return p + Vector3(_azar.randf_range(-error, error), 0, _azar.randf_range(-error, error))


## Un tiro que se oye, o una bala que pega cerca. `error` en metros.
func oir_tiro(origen: Vector3, error: float, cuanto: float, tope := 45.0) -> void:
	if sujeto or not en_pie or a_bordo != null or estado in [Estado.ALERTA, Estado.HUYE]:
		return
	sospecha = clampf(maxf(sospecha, cuanto), 0.0, 95.0)
	ultimo = _cerca_de(origen, minf(error, tope))
	_flanco = Vector3.INF
	# Los que están cerca se toman el trabajo de subir hasta ahí
	var lejos := global_position.distance_to(origen)
	_plazo = clampf(lejos / 2.2 + 14.0, 32.0, 130.0) if lejos < 330.0 else 32.0
	if estado == Estado.CUBRE:
		return
	_pasar(Estado.BUSCA if cuanto > 70.0 else Estado.SOSPECHA)


## Algo pasó ahí: se queda mirando y después va a ver, sin dar la alarma.
func sospechar_de(donde: Vector3, cuanto: float) -> void:
	if sujeto or not en_pie or a_bordo != null or estado in [Estado.ALERTA, Estado.HUYE]:
		return
	sospecha = cuanto
	ultimo = donde
	te_ve = false
	_flanco = Vector3.INF
	_plazo = 40.0
	_pasar(Estado.SOSPECHA)


## Corre hacia un sitio, aunque esté lejos, y al llegar busca.
func acudir(donde: Vector3) -> void:
	if sujeto or not en_pie or estado in [Estado.ALERTA, Estado.HUYE]:
		return
	ultimo = _cerca_de(donde, 14.0)
	sospecha = maxf(sospecha, 45.0)
	_pasar(Estado.SOSPECHA)
	_acude = true


## Sentado en la camioneta. En la cabina no se lo ve ni se le puede dar.
func viajar(donde: Vector3, rumbo: float, adentro: bool, delta: float) -> void:
	global_position = donde
	visible = not adentro
	_cuerpo.collision_layer = 0 if adentro or not en_pie else CAPA
	if en_pie:
		rotation.y = rumbo
		_postura = 1
		_mostrar(0.0, delta)


var _monta := &""

## En un asiento a la vista: en la moto o en el 4x4 descubierto se lo ve y se le puede dar.
func sentar(en: Transform3D, como: StringName, delta: float) -> void:
	global_transform = en
	visible = true
	_cuerpo.collision_layer = CAPA if en_pie else 0
	if como != _monta:
		_monta = como
		_lejos.mesh = FiguraGuardia.lejana_sentada(variante, es_jefe, de_selva, de_nieve)
		_lejos.scale.y = 1.0
		_lejos.rotation = Vector3.ZERO
	if en_pie:
		_postura = 0
		_mostrar(0.0, delta)
		_lejos.scale.y = 1.0
		_lejos.rotation = Vector3.ZERO
	_capsula.height = 0.95
	_forma.position.y = 0.44


func _a_pie() -> void:
	rotation = Vector3(0, rotation.y, 0)
	if _monta != &"":
		_monta = &""
		_lejos.mesh = FiguraGuardia.lejana(variante, es_jefe, de_selva, de_nieve)


## Cayó a bordo: queda en el suelo, ahí.
func dejar_en(donde: Vector3) -> void:
	a_bordo = null
	visible = true
	_a_pie()
	global_position = Vector3(donde.x, mundo.altura(donde.x, donde.z), donde.z)


func bajar(donde: Vector3) -> void:
	a_bordo = null
	visible = true
	_a_pie()
	_cuerpo.collision_layer = CAPA
	global_position = Vector3(donde.x, mundo.altura(donde.x, donde.z), donde.z)


func alertar(donde: Vector3, avisar: bool) -> void:
	if sujeto or not en_pie or a_bordo != null or estado == Estado.HUYE:
		return
	ultimo = donde
	sospecha = 100.0
	if estado == Estado.ALERTA:
		return
	_pasar(Estado.ALERTA)
	_gatillo = _azar.randf_range(1.3, 2.4)
	_sin_verte = 0.0
	if avisar:
		vio.emit(self)
		for c in companeros:
			if c != self and c.global_position.distance_to(global_position) < 140.0:
				c.alertar(_cerca_de(donde, 8.0), false)


# --- Qué hace en cada estado ---------------------------------------------------

func _pasar(nuevo: Estado) -> void:
	estado = nuevo
	_reloj = 0.0
	_espera = 0.0
	_acude = false


func _patrullar(delta: float) -> void:
	_postura = 0
	if _espera > 0.0:
		_espera -= delta
		if escondido:
			# Tras la roca espera agachado; asomado, vigila hacia donde mira la roca
			_postura = 1 if _tramo == 1 else 0
			_quieto(delta, _rumbo(Vector3(vigila.x, 0, vigila.y)) + sin(_reloj * 0.7) * 0.5)
			return
		# Parado, mira a los lados
		_quieto(delta, rotation.y + sin(_reloj * 0.9) * 0.010)
		return
	var meta := ruta[_tramo]
	if _ir(Vector3(meta.x, 0, meta.y), 1.1 * nervioso, delta, 0.5 if escondido else 1.5):
		_tramo = (_tramo + 1) % ruta.size()
		if escondido:
			# 0 es el escondite, 2 el sitio desde donde se asoma; los otros son de paso
			_espera = _azar.randf_range(9.0, 20.0) if _tramo == 1 else (_azar.randf_range(4.0, 8.0) if _tramo == 3 else 0.0)
		else:
			_espera = _azar.randf_range(2.0, 6.0) / nervioso


## Primero se queda mirando hacia el ruido; después va a ver.
func _investigar(delta: float) -> void:
	_postura = 0
	if _reloj < 1.6:
		_quieto(delta, _rumbo(ultimo))
	elif _flanco != Vector3.INF:
		if _ir(_flanco, 3.0, delta, 4.0) or _reloj > 70.0:
			_flanco = Vector3.INF
			_reloj = 1.6
	elif _ir(ultimo, 3.6 if _acude else 2.1, delta) or _reloj > (240.0 if _acude else maxf(40.0, _plazo)):
		_pasar(Estado.BUSCA)


func _buscar(delta: float) -> void:
	if _reloj > _plazo * Dificultad.de("busca"):
		sospecha = 20.0
		_plazo = 32.0
		_flanco = Vector3.INF
		_postura = 0
		_pasar(Estado.PATRULLA)
		return
	# Los primeros segundos se cubre; luego revisa alrededor del último lugar
	if _reloj < 4.0:
		_postura = 1
		_quieto(delta, _rumbo(ultimo))
		return
	_postura = 0
	if _espera > 0.0:
		_espera -= delta
		_quieto(delta, rotation.y + _lado * 0.8 * delta)
	elif _flanco != Vector3.INF:
		if _ir(_flanco, 3.0, delta, 4.0):
			_flanco = Vector3.INF
	elif _ir(ultimo, 2.6, delta):
		# Ya llegó: revisa los alrededores un rato más
		_plazo = minf(_plazo, _reloj + 26.0) if _plazo > 32.0 else 32.0
		# En la nieve, si da con tus huellas, las sigue
		var rastro := mundo.huellas.siguen(global_position) if mundo.huellas != null else Vector3.INF
		if rastro != Vector3.INF:
			ultimo = rastro
			_plazo = maxf(_plazo, _reloj + 20.0)
			return
		ultimo = _cerca_de(ultimo, 16.0)
		_espera = _azar.randf_range(1.2, 2.8)


## Tira en ráfagas cortas, cambia de cubierta acercándose y, si te pierde de vista, corre a donde estabas por tramos.
func _combatir(delta: float) -> void:
	var d := global_position.distance_to(jugador.global_position)
	var k := Dificultad.DATOS[Dificultad.nivel()]
	if _sin_verte > (k.persigue as float):
		sospecha = 80.0
		_puesto = Vector3.INF
		_plazo = maxf(_plazo, 32.0)
		_pasar(Estado.BUSCA)
		return
	if _puesto != Vector3.INF:
		# Corre a la siguiente cubierta
		_postura = 0
		_corre -= delta
		if _ir(_puesto, 4.5 * (k.prisa as float), delta, 0.8) or _corre <= 0.0:
			_puesto = Vector3.INF
			_gatillo = _azar.randf_range(0.5, 1.1)
		return
	# Los que no disparan aprovechan para acercarse, y al quedar adelante les toca a ellos
	if te_ve and d < ALCANCE and (turno or d < 70.0):
		_postura = 1
		_quieto(delta, _rumbo(jugador.global_position))
		if turno:
			_gatillo -= delta
		if _gatillo <= 0.0:
			_disparar(d)
			_seguidos += 1
			if _seguidos < _de_corrido(d, k.rafaga):
				_gatillo = _azar.randf_range(0.14, 0.26) if d < CERCA else _azar.randf_range(0.28, 0.45)
				return
			_seguidos = 0
			_gatillo = _espera_entre_tiros(d) * (k.espera as float)
			if d > MEDIO and d < LEJOS and _azar.randf() < 0.30 + 0.4 * (k.mueve as float):
				_rodear_en_combate(d)
			elif _azar.randf() < (k.mueve as float):
				_cambiar_de_puesto(d)
		return
	# No te ve, pero sabe dónde estabas: ráfagas cortas ahí, contra la pared o la roca que te tapa
	if suprime:
		_postura = 1
		_quieto(delta, _rumbo(ultimo))
		_gatillo -= delta
		if _gatillo <= 0.0:
			gastadas += 1
			tiro.emit(self, 0.0, ultimo + Vector3(0, [1.35, 0.9, 0.35][jugador.postura], 0))
			_seguidos += 1
			if _seguidos < 2 + (k.rafaga as int) / 2:
				_gatillo = _azar.randf_range(0.18, 0.32)
			else:
				_seguidos = 0
				_gatillo = _azar.randf_range(2.6, 4.6) * (k.espera as float)
		return
	# Por tramos: corre unos segundos y se agacha un momento, para no venir de frente a pecho descubierto
	_corre -= delta
	if _agazapado > 0.0:
		_agazapado -= delta
		_postura = 1
		_quieto(delta, _rumbo(ultimo))
		return
	_postura = 0
	if _corre <= 0.0:
		_corre = _azar.randf_range(4.0, 7.0)
		if d > 40.0 and not turno:
			_agazapado = _azar.randf_range(0.8, 1.8)
	_ir(ultimo, 3.9 * (k.prisa as float), delta)


var _puesto := Vector3.INF               ## la cubierta a la que corre en pleno combate
var _corre := 5.0
var _agazapado := 0.0
var _seguidos := 0

## Cuántos tiros seguidos: de lejos una ráfaga corta para asustar, a media distancia de a uno y de cerca todos los que puede.
func _de_corrido(d: float, rafaga: int) -> int:
	if d > LEJOS:
		return 2 + rafaga / 2
	if d > MEDIO:
		return 1
	return rafaga + (2 if d < CERCA else 0)


func _espera_entre_tiros(d: float) -> float:
	if d > LEJOS:
		return _azar.randf_range(3.4, 5.6)
	if d > MEDIO:
		return _azar.randf_range(2.2, 3.8)
	return _azar.randf_range(0.8, 1.5) if d < CERCA else _azar.randf_range(1.4, 2.5)


## Puede tirar a donde te vio si hace poco que te perdió y, hasta ahí, lo que hay en medio es una pared y no un cerro.
func puede_suprimir() -> bool:
	var d := global_position.distance_to(ultimo)
	if _sin_verte < 0.4 or _sin_verte > 14.0 or d < 25.0 or d > ALCANCE or _puesto != Vector3.INF or a_bordo != null:
		return false
	var toca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojos(), ultimo + Vector3(0, 1.0, 0), 1))
	return toca.is_empty() or toca.position.distance_to(ultimo) < 9.0 or toca.collider is Muralla


## Se abre a un costado sin dejar de acercarse.
func _rodear_en_combate(d: float) -> void:
	var hacia := (jugador.global_position - global_position).normalized()
	_puesto = global_position + hacia.cross(Vector3.UP) * _lado * _azar.randf_range(12.0, 22.0) + hacia * minf(20.0, d * 0.14)
	_corre = 6.5


## Qué bala tira: el que hace de tirador lleva un fusil más fuerte.
func bala() -> StringName:
	return &"c308" if rol == &"tirador" else &"c39"


## Grados que se abre un tiro que falla, según los metros: a 238 m, unos 20 m a cada lado.
const ABRE: Array[Vector2] = [Vector2(0, 0.55), Vector2(50, 0.62), Vector2(100, 1.3), Vector2(180, 3.0), Vector2(238, 4.8)]

## Cuántos metros se va, a los lados y a lo alto. De noche, si estás agachado, camuflado o si viene de correr, se abre más.
func desvio(d: float) -> Vector2:
	var grados := ABRE[-1].y
	for i in range(1, ABRE.size()):
		if d < ABRE[i].x:
			grados = lerpf(ABRE[i - 1].y, ABRE[i].y, (d - ABRE[i - 1].x) / (ABRE[i].x - ABRE[i - 1].x))
			break
	grados *= (1.3 if jugador.luz < 0.35 else 1.0) * (1.0 if jugador.postura == 0 else 1.2) * (1.3 if moviendose else 1.0)
	var radio := maxf(0.7, d * tan(deg_to_rad(minf(grados, 7.0))))
	var a := _azar.randf() * TAU
	var r := radio * _azar.randf_range(0.45, 1.0)
	return Vector2(cos(a) * r, sin(a) * r * 0.55)


## Otra roca más cerca de ti; si no hay, un paso largo a un lado.
func _cambiar_de_puesto(d: float) -> void:
	var hacia := (jugador.global_position - global_position).normalized()
	var adelante := global_position + hacia * minf(22.0, maxf(0.0, d - 28.0))
	var otra := mundo.refugio(adelante, jugador.global_position, 20.0)
	if otra == Vector3.INF or otra.distance_to(Vector3(global_position.x, 0, global_position.z)) < 3.0:
		var lado := 1.0 if _azar.randf() < 0.5 else -1.0
		otra = global_position + hacia.cross(Vector3.UP) * lado * _azar.randf_range(5.0, 9.0) + hacia * (5.0 if d > 45.0 else 0.0)
	_puesto = otra
	_corre = 6.0




## Una bala que pega cerca, o el compañero que cae al lado: primero se cubre; si ya no le queda ánimo, corre.
func asustar(cuanto: float, desde: Vector3, segundos: float) -> void:
	if not en_pie or a_bordo != null or estado == Estado.HUYE:
		return
	moral = maxf(0.0, moral - cuanto * (Dificultad.de("miedo") as float))
	if moral < 0.30 and not es_jefe:
		huir(desde, 30.0)
	elif not (estado == Estado.ALERTA and te_ve):
		cubrirse(desde, segundos)


func cubrirse(desde: Vector3, segundos: float) -> void:
	if not en_pie or a_bordo != null:
		return
	_pasar(Estado.CUBRE)
	_dura = segundos
	_refugio = mundo.refugio(global_position, desde, 26.0)


## Tarda 0,4 s en reaccionar, corre a la roca más cercana y espera agachado. Luego sale a buscar.
func _cubrirse(delta: float) -> void:
	if _reloj < 0.4:
		_quieto(delta, rotation.y)
		return
	if _refugio != Vector3.INF and _reloj < 9.0:
		_postura = 0
		if _ir(_refugio, 4.6, delta, 0.7):
			_refugio = Vector3.INF
			_reloj = 0.4
		return
	_postura = 1
	_quieto(delta, _rumbo(ultimo))
	if _reloj > _dura:
		_postura = 0
		_pasar(Estado.BUSCA)


## Corre cuesta abajo, lejos de `de`. Al calmarse vuelve a su ronda.
func huir(de: Vector3, segundos: float) -> void:
	if sujeto or not en_pie or a_bordo != null:
		return
	_pasar(Estado.HUYE)
	_dura = segundos
	te_ve = false
	turno = false
	var lejos := Vector2(global_position.x - de.x, global_position.z - de.z)
	var base := lejos.normalized() if lejos.length() > 0.5 else Vector2.from_angle(_azar.randf() * TAU)
	var mejor := INF
	for giro: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
		var p := Vector2(global_position.x, global_position.z) + base.rotated(giro) * 190.0
		var y := mundo.altura(p.x, p.y) + absf(giro) * 6.0
		if y < mejor:
			mejor = y
			_refugio = Vector3(p.x, 0, p.y)


func _huir(delta: float) -> void:
	_postura = 0
	if _ir(_refugio, 5.0 if en_panico else 4.6, delta, 6.0) or _reloj > _dura:
		if en_panico:
			huir(jugador.global_position, 240.0)     # ya no vuelve
			return
		moral = 0.65
		sospecha = 25.0
		_pasar(Estado.PATRULLA)


## Da la vuelta por un lado para llegarte por detrás.
func rodear(lugar: Vector3, lado: float) -> void:
	if estado != Estado.SOSPECHA and estado != Estado.BUSCA:
		return
	var hacia := Vector2(lugar.x - global_position.x, lugar.z - global_position.z)
	var paso := hacia.normalized()
	var p := Vector2(lugar.x, lugar.z) + paso * 22.0 + paso.orthogonal() * lado * clampf(hacia.length() * 0.35, 35.0, 80.0)
	_flanco = Vector3(p.x, 0, p.y)
	_plazo = maxf(_plazo, hacia.length() / 3.0 + 45.0)


## Con qué probabilidad te da: cae mucho con la distancia, y también a oscuras, acostado, camuflado, corriendo, o si él viene de correr.
func punteria(d: float) -> float:
	var p: float = TINO[-1][1]
	for i in range(1, TINO.size()):
		if d < (TINO[i][0] as float):
			p = lerpf(TINO[i - 1][1], TINO[i][1], (d - (TINO[i - 1][0] as float)) / ((TINO[i][0] as float) - (TINO[i - 1][0] as float)))
			break
	p *= [1.0, 0.62, 0.40][jugador.postura]
	p *= lerpf(0.55, 1.0, clampf(jugador.luz, 0.0, 1.0))
	p *= clampf(0.55 + 0.45 * jugador.se_nota / (0.55 if jugador.luz < 0.35 else 1.0), 0.6, 1.05)
	if Vector2(jugador.velocity.x, jugador.velocity.z).length() > Jugador.CORRE_DESDE:
		p *= 0.5
	if jugador.ladeo != 0.0:
		p *= 0.7
	if moviendose:
		p *= 0.7
	if brazo_mal:
		p *= 0.55
	return clampf(p * (Dificultad.de("punteria") as float), 0.004, 0.80)


const SOBRE_EL_SITIO := 140.0            ## desde aquí no te sigue con el fusil: tira a donde te vio
var _vio: Array[Vector3] = []            ## dónde te fue viendo, cada 0,2 s

func _disparar(d: float) -> void:
	gastadas += 1
	if d > SOBRE_EL_SITIO and not _vio.is_empty() and _vio[0].distance_to(jugador.global_position) > 2.5:
		# De lejos, si te moviste, las balas llegan a donde estabas hace un segundo
		tiro.emit(self, 0.0, _vio[0] + Vector3(0, [1.35, 0.9, 0.35][jugador.postura], 0))
		return
	tiro.emit(self, _azar.randf_range(12.0, 20.0) * (Dificultad.de("dano") as float) if _azar.randf() < punteria(d) else 0.0, Vector3.INF)


# --- Cómo se ve ---------------------------------------------------------------

func _mostrar(rapidez: float, delta: float) -> void:
	if _haz != null and _haz.visible:
		_barre += delta * 0.8 * nervioso
		var va := hacia_la_luz()
		_haz.global_transform = Transform3D(Basis.looking_at(va), global_position + Vector3(0, 1.25, 0) + va * 0.45)
	moviendose = rapidez > 0.3
	for f: Muneco in [_fina, _figura]:
		if f != null:
			f.monta = _monta
	if _fina != null and _fina.visible:
		_fina.apunta = estado == Estado.ALERTA or _otro_t > 0.0
		_fina.animar(rapidez, delta, _postura)
	elif _figura != null and _figura.visible:
		_figura.apunta = estado == Estado.ALERTA or _otro_t > 0.0
		_figura.sin_fusil = en_panico
		_figura.animar(rapidez, delta, _postura)
	else:
		_vaiven += rapidez * delta * 1.45
		_lejos.rotation = Vector3(-0.05 * rapidez if _postura == 0 else 0.0, 0, sin(_vaiven) * 0.035)
		_lejos.scale.y = lerpf(_lejos.scale.y, 1.0 if _postura == 0 else 0.70, 1.0 - exp(-8.0 * delta))
	_capsula.height = 1.80 if _postura == 0 else 1.25
	_forma.position.y = _capsula.height * 0.5


const VIDA := {&"fusilero": 100.0, &"tirador": 100.0, &"lider": 130.0}
const VIDA_JEFE := 170.0
## Cuánto pesa cada golpe según dónde pega
const ZONAS := {&"cabeza": 1.9, &"cuello": 1.5, &"torso": 1.0, &"brazo": 0.45, &"pierna": 0.45}
const MORTALES: Array[StringName] = [&"cabeza", &"cuello", &"torso"]
const DONDE := {&"cabeza": "en la cabeza", &"cuello": "en el cuello", &"torso": "en el torso", &"brazo": "en el brazo", &"pierna": "en la pierna"}
const MENOS_NO := 8.0                    ## lo que le queda, como poco, tras un solo tiro que no sea de precisión


## Se llama otra vez cuando le dan su papel.
func llenar_vida() -> void:
	vida_llena = (VIDA_JEFE if es_jefe else VIDA.get(rol, 100.0) as float) * (Dificultad.de("vida") as float)
	vida = vida_llena


## En qué parte pega una bala que entra por ese punto y va hacia `va`.
func zona_de(punto: Vector3, va: Vector3) -> StringName:
	var t := (punto.y - global_position.y) / _capsula.height
	if t > 0.83:
		return &"cabeza"
	if t > 0.785:
		return &"cuello"
	if t < 0.48:
		return &"pierna"
	var d := punto - global_position
	var plano := Vector2(va.x, va.z).normalized()
	return &"brazo" if absf(d.x * plano.y - d.z * plano.x) > _capsula.radius * 0.74 else &"torso"


## Una bala. `dano`: lo que quita en el torso, de 100. Con el rifle de precisión, del torso hacia arriba cae de un tiro, con placa o sin ella;
## en un brazo o una pierna queda herido. Con cualquier otra arma nunca cae del primero, ni a la cabeza. La placa para una bala común.
## Devuelve {cayo, placa, zona}.
func recibir_bala(zona: StringName, dano: float, de_precision := false, perforante := false) -> Dictionary:
	var r := {"cayo": false, "placa": false, "zona": zona}
	if not en_pie:
		return r
	a_la_cabeza = zona == &"cabeza"
	if de_precision and zona in MORTALES:
		placa_rota = placa_rota or (placa and zona == &"torso")
		vida = 0.0
	elif placa and zona == &"torso" and not perforante:
		placa = false
		placa_rota = true
		r.placa = true
	else:
		var sano := vida >= vida_llena - 0.01
		vida -= dano * (ZONAS[zona] as float)
		if sano:
			vida = maxf(vida, MENOS_NO)
		pierna_mal = pierna_mal or zona == &"pierna"
		brazo_mal = brazo_mal or zona == &"brazo"
	if vida <= 0.0:
		caer()
		r.cayo = true
		return r
	# Herido: pierde ánimo. Si está solo, corre; si tiene a los suyos cerca, se cubre
	moral = maxf(0.0, moral - (0.15 if r.placa else 0.45))
	if r.placa or es_jefe:
		return r
	if moral < 0.6 and not companeros.any(func(c: Guardia) -> bool: return c != self and c.en_pie and c.global_position.distance_to(global_position) < 45.0):
		huir(jugador.global_position, 30.0)
	elif vida < vida_llena * 0.55 and estado != Estado.HUYE and _azar.randf() < 0.6:
		cubrirse(jugador.global_position, 6.0)
	return r


## Ya en el suelo: hacia dónde queda la cabeza. De un tiro cae de espaldas; por la espalda, de bruces.
func hacia_la_cabeza() -> Vector3:
	return global_basis.z * (-1.0 if callado else 1.0)


## Cae y se queda en el suelo. Sin sangre.
func caer() -> void:
	if not en_pie:
		return
	en_pie = false
	sujeto = false
	estado = Estado.CAIDO
	sospecha = 0.0
	te_ve = false
	_cuerpo.collision_layer = 0
	_ver_haz()
	var t := create_tween().set_parallel()
	t.tween_property(_pose, "rotation:x", PI * (-0.47 if callado else 0.47), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_pose, "position:y", 0.16, 0.75)
	t.tween_property(self, "tirado", 1.0, 1.0)
	cayo.emit(self)
