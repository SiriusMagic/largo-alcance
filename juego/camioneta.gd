class_name Camioneta
extends Node3D
## La camioneta de la aldea. Espera junto al camino con el motor apagado; cuando llega tu helicóptero, trae a cuatro
## guardias hasta el pie del Mirador. Un tiro al motor la deja donde esté. Mira hacia -Z y su origen está en las ruedas.
## Con otra `clase` es un 4x4 descubierto o una moto: cambian el modelo (Chapas), los asientos y cómo se maneja (FICHAS).

const PUESTO := 120.0                    ## z del camino donde está estacionada
const HASTA := 868.0                     ## z del camino donde se bajan, a unos 240 m del helicóptero
const EN_LA_NIEVE := 385.0               ## y en el paso helado, junto al puesto
const RAPIDEZ := 14.0
const ACELERA := 2.6
const FRENA := 5.0
const LARGO := 1.5                       ## del centro a cada eje
## Dónde va cada uno: dos en la cabina y dos en la caja, mirando hacia afuera
const ASIENTOS: Array[Vector3] = [Vector3(-0.42, 0.55, -0.1), Vector3(0.42, 0.55, -0.1), Vector3(-0.40, 0.80, 1.05), Vector3(0.40, 0.80, 1.75)]
enum Marcha { QUIETA, ANDA, PARADA }
const MANEJA := 17.0                     ## metros por segundo cuando la llevas tú
const TARDA_REPARAR := 36.0              ## segundos; con un mecánico, la mitad

## Lo que cambia de un vehículo a otro. `maneja`: metros por segundo cuando lo llevas tú; `cuesta`: cuánto le quita la subida; `gira`: radianes
## por segundo despacio y a fondo; `vado`: el agua que cruza; `mide`: medio ancho y medio largo; `motor`: dónde se le da y a qué distancia;
## `chapa`: cuántas de las balas que van a ti las para él; `camara`: a qué alto y a qué distancia va detrás; `asientos`: [dónde, cómo va, giro].
const FICHAS := {
	&"camioneta": {"nombre": "camioneta", "maneja": MANEJA, "acelera": ACELERA * 1.7, "frena": FRENA * 1.6, "gira": Vector2(0.95, 0.52), "cuesta": 1.9, "nieve": 0.72, "vado": 0.60, "largo": LARGO, "ancho": 0.75, "rueda": 0.36, "mide": Vector2(0.90, 2.5),
		"formas": [[Vector3(1.76, 0.80, 4.9), Vector3(0, 0.85, 0)], [Vector3(1.55, 0.72, 1.5), Vector3(0, 1.56, -0.15)]], "motor": [Vector3(0, 0.95, -1.75), 0.0], "humo": Vector3(0, 1.1, -1.8), "chapa": 0.50, "oye": 190.0, "voz": "camioneta", "tono": 1.0, "camara": Vector2(2.3, 6.8), "ronda": 10.0, "asientos": []},
	&"cuatro": {"nombre": "4x4", "maneja": 19.0, "acelera": 5.2, "frena": 9.0, "gira": Vector2(1.05, 0.55), "cuesta": 1.05, "nieve": 0.90, "vado": 0.75, "largo": 1.20, "ancho": 0.74, "rueda": 0.39, "mide": Vector2(0.88, 1.9),
		"formas": [[Vector3(1.56, 0.62, 3.5), Vector3(0, 0.76, 0)]], "motor": [Vector3(0, 0.90, -1.15), 0.75], "humo": Vector3(0, 1.15, -1.1), "chapa": 0.35, "oye": 200.0, "voz": "camioneta", "tono": 1.16, "camara": Vector2(2.1, 5.6), "ronda": 11.0,
		"asientos": [[Vector3(-0.34, 0.87, 0.17), &"volante", 0.0], [Vector3(0.34, 0.87, 0.17), &"asiento", 0.0], [Vector3(-0.34, 0.93, 1.05), &"atras", 0.10], [Vector3(0.34, 0.93, 1.05), &"atras", -0.10]]},
	&"moto": {"nombre": "moto", "maneja": 24.0, "acelera": 7.6, "frena": 10.5, "gira": Vector2(1.75, 0.72), "cuesta": 1.35, "nieve": 0.58, "vado": 0.45, "largo": 0.69, "ancho": 0.10, "rueda": 0.32, "mide": Vector2(0.34, 1.05),
		"formas": [[Vector3(0.34, 0.66, 1.9), Vector3(0, 0.62, 0)]], "motor": [Vector3(0, 0.48, -0.05), 0.42], "humo": Vector3(0, 0.7, 0), "chapa": 0.12, "oye": 230.0, "voz": "moto", "tono": 1.0, "camara": Vector2(1.75, 4.1), "ronda": 13.0,
		"asientos": [[Vector3(0, 0.885, 0.17), &"moto", 0.0], [Vector3(0, 0.895, 0.56), &"detras", 0.0]]},
	&"helicoptero": {"nombre": "helicóptero", "maneja": 42.0, "acelera": 8.5, "frena": 8.0, "gira": Vector2(1.15, 0.62), "cuesta": 0.0, "nieve": 1.0, "vado": 0.3, "largo": 2.1, "ancho": 1.45, "rueda": 0.40, "mide": Vector2(1.55, 5.4),
		"formas": [[Vector3(2.3, 2.2, 8.2), Vector3(0, 1.75, -0.8)], [Vector3(1.5, 0.8, 4.2), Vector3(0, 3.1, 0.4)], [Vector3(0.6, 0.9, 7.6), Vector3(0, 2.6, 7.2)]], "motor": [Vector3(0, 2.95, 0.6), 1.9], "humo": Vector3(0, 3.4, 1.6), "chapa": 0.55, "oye": 460.0, "voz": "camioneta", "tono": 1.0, "camara": Vector2(4.2, 17.0), "ronda": 24.0, "asientos": []}}
const LOS_TOMBA := 9.0                    ## metros por segundo: desde aquí, un choque en moto te tira

signal llego                              ## la de la finca salió del mapa
signal se_paro                            ## o se quedó a medio camino, sin motor

var juego: Principal
var sitio := Vector2.INF                  ## donde espera, si no es junto al camino
var ruta_libre: Array[Vector2] = []       ## por dónde se va
var _se_va := false
var tirada := false                      ## abandonada junto al camino: no anda hasta que la reparen
var contigo := false                     ## la estás manejando
var marcha := Marcha.QUIETA
var motor := 1.0                         ## 0 es roto
var rapidez := 0.0
var tropa: Array[Guardia] = []
var clase := &"camioneta"
var tono := 0                             ## cuál de sus pinturas
var suelta := false                       ## no es la del camino: espera donde la dejen, o la lleva Motorizadas
var tripulado := false                    ## hay enemigos usándola: no es de nadie más
var conocido := false                     ## ya la viste de cerca: sale en el mapa
var tumbada := false                      ## la moto, en el suelo
var choque := 0.0                         ## a cuánto iba al chocar; lo lee Volante
var bulto: Inventario.Bulto               ## lo que hay dentro para revisar: va con ella
var _ladea := 0.0
var _dobla := 0.0
var _eje := Node3D.new()                  ## lo que se inclina al doblar
var _fino := Node3D.new()
var _lejos: MeshInstance3D
var _giran: Array[Node3D] = []
var _foco: SpotLight3D
var _z := PUESTO
var _acude := Vector3.ZERO
var _bajan := 0
var _reloj := 0.0
var _ruedas: Array[Node3D] = []
var _cuerpo := StaticBody3D.new()
var _faros := Node3D.new()
var _polvo := CPUParticles3D.new()
var _humo := CPUParticles3D.new()
var _voz := AudioStreamPlayer.new()
var _mancha := MeshInstance3D.new()       ## su sombra en el suelo


func ficha() -> Dictionary:
	return FICHAS[clase]


## «la camioneta», «el 4x4», «la moto».
func como_se_llama(con := "la") -> String:
	return "%s %s" % [{"la": "el", "una": "un", "La": "El", "Una": "Un", "esta": "este"}[con] if clase in [&"cuatro", &"helicoptero"] else con, ficha().nombre]


func _ready() -> void:
	if clase == &"camioneta":
		_modelo()
	else:
		_otro_modelo()
	for datos: Array in ficha().formas:
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = datos[0]
		forma.shape = caja
		forma.position = datos[1]
		_cuerpo.add_child(forma)
	_cuerpo.collision_layer = 1
	_cuerpo.collision_mask = 0
	_cuerpo.set_meta(&"camioneta", self)
	add_child(_cuerpo)
	if tirada:
		motor = 0.0
		_ruedas[0].rotation.z += 0.35
		rotation.z = 0.05
		_faros.visible = false
		for nodo: Node in [_polvo, _humo, _voz, _mancha]:
			nodo.free()
		set_process(false)
		return
	_nubes_y_voz()
	if suelta:
		marcha = Marcha.PARADA
		_apoyar(global_position, -global_basis.z)
		return
	if sitio != Vector2.INF:
		var va := (ruta_libre[0] - sitio) if not ruta_libre.is_empty() else Vector2(0, -1)
		_apoyar(Vector3(sitio.x, 0, sitio.y), Vector3(va.x, 0, va.y))
		return
	if juego.mundo.nevado:
		_z = EN_LA_NIEVE
	_posar()


## El polvo de las ruedas, el humo del motor roto y cómo suena.
func _nubes_y_voz() -> void:
	_nube(_polvo, 60, 2.6, Color(0.62, 0.55, 0.45, 0.42))
	_polvo.position = Vector3(0, 0.3, (ficha().mide as Vector2).y * 0.88)
	if clase == &"moto":
		_polvo.scale_amount_max = 1.7
	_nube(_humo, 34, 4.0, Color(0.16, 0.16, 0.17, 0.6))
	_humo.position = ficha().humo
	_humo.gravity = juego.clima.viento() * 0.2 + Vector3(0, 0.7, 0)
	var sonido := (load("res://sonidos/%s.wav" % ficha().voz) as AudioStreamWAV).duplicate() as AudioStreamWAV
	sonido.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sonido.loop_end = int(sonido.get_length() * sonido.mix_rate)
	_voz.stream = sonido
	_voz.volume_db = -60.0
	_voz.bus = &"Ambiente"
	add_child(_voz)
	_faros.visible = false
	_mancha.mesh = Mundo.malla_sombra()
	_mancha.material_override = Mundo.material_sombra()
	_mancha.position.y = 0.05
	_mancha.scale = Vector3((ficha().mide as Vector2).x * 2.0 + 0.9, 1.0, (ficha().mide as Vector2).y * 2.0 + 0.8)
	_mancha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mancha)


# --- Cuando la llevas tú ---------------------------------------------------------------

## Vacía y quieta: se puede arreglar o manejar.
func libre() -> bool:
	return tirada or (marcha == Marcha.PARADA and not tripulado and _bajan >= tropa.size() and rapidez == 0.0)


func arreglar() -> void:
	if tirada:
		tirada = false
		_ruedas[0].rotation.z = 0.0
		_polvo = CPUParticles3D.new()
		_humo = CPUParticles3D.new()
		_voz = AudioStreamPlayer.new()
		_mancha = MeshInstance3D.new()
		_nubes_y_voz()
	motor = 1.0
	_humo.emitting = false
	tumbar(false)
	marcha = Marcha.PARADA
	_bajan = tropa.size()
	_apoyar(global_position, -global_basis.z)
	set_process(true)


func tomar(si: bool) -> void:
	contigo = si
	conocido = true
	tumbar(false)
	choque = 0.0
	if si:
		vaciar()
	rapidez = 0.0
	_cuerpo.collision_layer = 0 if si else 1
	_faros.visible = si and (juego.de_noche() or juego.campana.es_noche())
	_polvo.emitting = false
	_foco.visible = _faros.visible
	if si and not _voz.playing:
		_voz.play()


## Los caídos que seguían a bordo quedan al costado.
func vaciar() -> void:
	for i in tropa.size():
		var g := tropa[i]
		if is_instance_valid(g) and g.a_bordo == self and not g.en_pie:
			sacar(g, i)


func sacar(g: Guardia, i: int) -> void:
	var m: Vector2 = ficha().mide
	g.dejar_en(to_global(Vector3((m.x + 0.75) * (-1.0 if i % 2 == 0 else 1.0), 0, -0.4 + 0.9 * (i / 2))))
	juego.dejar_cuerpo(g)


func tumbar(si: bool) -> void:
	if clase != &"moto" or si == tumbada:
		return
	tumbada = si
	_ladea = 1.28 if si else 0.0
	_eje.rotation.z = _ladea
	_eje.position.y = 0.10 if si else 0.0


## Dónde va sentado cada uno, en el mundo, y cómo.
func asiento(i: int) -> Transform3D:
	var a: Array = ficha().asientos[i]
	return _eje.global_transform * Transform3D(Basis(Vector3.UP, a[2]), a[0])


func como_va(i: int) -> StringName:
	return ficha().asientos[i][1]


func cuantos_caben() -> int:
	return maxi(1, (ficha().asientos as Array).size()) if clase != &"camioneta" else 4


## Solo el helicóptero vuela (Aeronave).
func en_el_aire() -> bool:
	return false


## Descubierta: se ve a quien va encima.
func se_les_ve() -> bool:
	return clase != &"camioneta"


## La palanca: arriba acelera, abajo frena y da marcha atrás. Devuelve cuánto giró, en radianes.
func manejar(palanca: Vector2, delta: float, freno: float) -> float:
	var f := ficha()
	var va := -global_basis.z
	var plano := Vector3(va.x, 0, va.z).normalized()
	# Cuesta arriba pierde fuerza; muy empinado no sube
	var cuesta := clampf(va.y * signf(rapidez if absf(rapidez) > 0.2 else -palanca.y), -1.0, 1.0)
	var tope: float = (f.maneja as float) * clampf(1.15 - maxf(0.0, cuesta) * (f.cuesta as float), 0.0, 1.0) * ((f.nieve as float) if juego.mundo.nevado else 1.0) * (0.45 if _agua(global_position) > 0.15 else 1.0)
	var meta := -palanca.y * tope if palanca.y < 0.0 else -palanca.y * (5.0 if clase != &"moto" else 2.2)
	if absf(palanca.y) < 0.12:
		meta = 0.0
	var fuerza: float = (f.frena as float) * freno if meta * rapidez < -0.01 or (meta == 0.0 and absf(rapidez) > 0.0) else (f.acelera as float)
	rapidez = move_toward(rapidez, meta, (fuerza if meta != 0.0 else FRENA * 0.55) * delta)
	var gira := 0.0
	if absf(rapidez) > 0.15:
		gira = -palanca.x * clampf(absf(rapidez) / 4.0, 0.0, 1.0) * lerpf((f.gira as Vector2).x, (f.gira as Vector2).y, clampf(absf(rapidez) / (f.maneja as float), 0.0, 1.0)) * signf(rapidez) * (1.1 if freno > 1.0 else 1.0) * delta
	plano = plano.rotated(Vector3.UP, gira)
	var paso := plano * rapidez * delta
	var hondo := _agua(global_position + plano * (signf(rapidez) * ((f.largo as float) + 0.4)))
	if _choca(plano * signf(rapidez), absf(rapidez) * delta + 0.35) or (hondo > (f.vado as float) and hondo > _agua(global_position)):
		choque = absf(rapidez)
		if absf(rapidez) > 6.0:
			juego.sonar(&"golpe" if hondo <= (f.vado as float) else &"zambullida", -4.0, 0.6)
		rapidez = 0.0
		paso = Vector3.ZERO
	var p := global_position + paso
	var lejos: float = juego.mundo.limite - 6.0
	p.x = clampf(p.x, -lejos, lejos)
	p.z = clampf(p.z, -Jugador.LIMITE + 6.0, TerrenoDatos.SUR - 96.0) if not Abierto.puesto else clampf(p.z, -lejos, lejos)
	_apoyar(p, plano)
	_mover_ruedas(-palanca.x, gira / maxf(delta, 0.001), delta)
	_polvo.emitting = absf(rapidez) > 5.0
	return gira


## Metros de agua sobre el suelo en ese punto.
func _agua(p: Vector3) -> float:
	return juego.mundo.nivel_del_agua(p.x, p.z) - juego.mundo.altura(p.x, p.z)


## Ruedan, doblan las de adelante y la moto se echa hacia adentro de la curva. `gira`: radianes por segundo, a la izquierda.
func _mover_ruedas(volante: float, gira: float, delta: float) -> void:
	var radio: float = ficha().rueda
	for r in _ruedas:
		r.rotate_object_local(Vector3.RIGHT, -rapidez * delta / radio)
	_dobla = lerpf(_dobla, clampf(volante, -1.0, 1.0) * lerpf(0.55, 0.10, clampf(absf(rapidez) / 12.0, 0.0, 1.0)), 1.0 - exp(-8.0 * delta))
	for g in _giran:
		g.rotation.y = _dobla
	if clase == &"moto" and not tumbada:
		_ladea = lerpf(_ladea, clampf(gira * rapidez / 9.8, -0.62, 0.62), 1.0 - exp(-7.0 * delta))
		_eje.rotation.z = _ladea


## Rocas, casas y troncos por delante, a dos alturas y a lo ancho. El suelo que sube no cuenta.
func _choca(hacia: Vector3, mas: float) -> bool:
	var espacio := get_world_3d().direct_space_state
	var lado := Vector3(-hacia.z, 0, hacia.x)
	var m: Vector2 = ficha().mide
	for alto: float in ([0.95] if clase == &"camioneta" else [0.95, 0.55]):
		for x: float in [-m.x + 0.05, 0.0, m.x - 0.05]:
			var de := global_position + Vector3(0, alto, 0) + lado * x
			var a := global_position + hacia * (m.y - 0.05 + mas) + lado * x
			a.y = juego.mundo.altura(a.x, a.z) + alto
			var golpe := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(de, a, 1))
			if not golpe.is_empty() and (golpe.normal as Vector3).y < 0.62:
				return true
	return false


## La lleva otro: va hacia ese punto, hasta esa rapidez. El camino ya lo eligió quien manda.
func rodar(meta: Vector2, tope: float, delta: float) -> void:
	var f := ficha()
	rapidez = move_toward(rapidez, tope, ((f.acelera as float) * 0.55 if tope > rapidez else (f.frena as float) * 0.75) * delta)
	var aqui := Vector2(global_position.x, global_position.z)
	var va := Vector2(-global_basis.z.x, -global_basis.z.z).normalized()
	var hacia := va.angle_to(meta - aqui) if meta.distance_squared_to(aqui) > 0.5 else 0.0
	var gira := clampf(hacia * 3.0, -(f.gira as Vector2).x, (f.gira as Vector2).x) * clampf(rapidez / 3.0, 0.0, 1.0)
	va = va.rotated(gira * delta)
	aqui += va * rapidez * delta
	_apoyar(Vector3(aqui.x, 0, aqui.y), Vector3(va.x, 0, va.y))
	_mover_ruedas(-gira, -gira, delta)
	_polvo.emitting = rapidez > 4.0


## Salen todos: cuatro guardias suben y la camioneta va hacia el Mirador. Falso si no puede.
func arrancar(hacia: Vector3) -> bool:
	if marcha != Marcha.QUIETA or motor <= 0.0:
		return false
	_acude = hacia
	marcha = Marcha.ANDA
	_faros.visible = true
	_voz.play()
	for i in ASIENTOS.size():
		var g := juego.patrullas.refuerzo(i)
		g.a_bordo = self
		tropa.append(g)
	_llevar(0.0)
	return true


## Un tiro que le dio. Verdadero si el motor se acaba de romper.
func recibir_bala(punto: Vector3, fuerza: float) -> bool:
	if motor <= 0.0 or tirada or not al_motor(punto):
		return false
	motor -= fuerza
	if motor > 0.001:
		return false
	motor = 0.0
	_humo.emitting = true
	return true


## Un golpe o una bala que no iba al motor, pero algo le hace.
func danar(cuanto: float) -> void:
	if motor <= 0.0 or tirada:
		return
	motor = maxf(0.0, motor - cuanto)
	if motor < 0.02:
		motor = 0.0
		_humo.emitting = true


## Como estaba al guardar: [x, z, rumbo].
func dejar_como(donde: Array, queda: float, en_el_suelo: bool) -> void:
	motor = queda
	rapidez = 0.0
	_humo.emitting = queda <= 0.0
	_apoyar(Vector3(donde[0], 0, donde[1]), Basis(Vector3.UP, donde[2]) * Vector3.FORWARD)
	tumbar(en_el_suelo)


func al_motor(punto: Vector3) -> bool:
	var donde: Array = ficha().motor
	return to_local(punto).z < -0.95 if donde[1] == 0.0 else (_eje.global_transform.affine_inverse() * punto).distance_to(donde[0]) < (donde[1] as float)


func _process(delta: float) -> void:
	if marcha == Marcha.QUIETA:
		return
	if suelta:
		_oir(delta)
		return
	if contigo:
		_oir(delta)
		return
	_reloj += delta
	if _se_va:
		_por_su_ruta(delta)
		_oir(delta)
		return
	if marcha == Marcha.ANDA:
		_andar(delta)
	elif _bajan < tropa.size() and _reloj > 0.9 + 0.55 * _bajan:
		_bajar(_bajan)
		_bajan += 1
	_llevar(delta)
	_oir(delta)


## Arranca y se va por su ruta, con alguien adentro.
func irse() -> void:
	_se_va = true
	marcha = Marcha.ANDA
	_voz.play()


func _por_su_ruta(delta: float) -> void:
	if marcha != Marcha.ANDA:
		return
	rapidez = move_toward(rapidez, RAPIDEZ if motor > 0.0 else 0.0, (ACELERA * 1.3 if motor > 0.0 else FRENA) * delta)
	if motor <= 0.0 and rapidez < 0.05:
		marcha = Marcha.PARADA
		_polvo.emitting = false
		se_paro.emit()
		return
	var aqui := Vector2(global_position.x, global_position.z)
	var va := Vector2(-global_basis.z.x, -global_basis.z.z).normalized()
	var gira := clampf(va.angle_to(ruta_libre[0] - aqui), -1.5 * delta, 1.5 * delta) * clampf(rapidez / 3.0, 0.0, 1.0)
	va = va.rotated(gira)
	aqui += va * rapidez * delta
	_apoyar(Vector3(aqui.x, 0, aqui.y), Vector3(va.x, 0, va.y))
	for r in _ruedas:
		r.rotate_x(-rapidez * delta / 0.36)
	_polvo.emitting = rapidez > 3.0
	if aqui.distance_to(ruta_libre[0]) < 4.0:
		ruta_libre.remove_at(0)
		if ruta_libre.is_empty():
			marcha = Marcha.PARADA
			visible = false
			llego.emit()


func _andar(delta: float) -> void:
	# Frena para detenerse justo al final, si el motor no da más o si te tiene delante
	var falta := HASTA - _z
	var tope := minf(RAPIDEZ, sqrt(maxf(0.0, 2.0 * FRENA * 0.7 * falta)) + 0.3)
	var delante := to_local(juego.jugador.global_position)
	if motor <= 0.0 or (delante.z < 0.0 and delante.z > -16.0 and absf(delante.x) < 2.6):
		tope = 0.0
	rapidez = move_toward(rapidez, tope, (ACELERA if tope > rapidez else FRENA) * delta)
	var curva := (juego.mundo.via(_z + 1.0) - juego.mundo.via(_z - 1.0)) * 0.5
	_z = minf(HASTA, _z + rapidez * delta / sqrt(1.0 + curva * curva))
	_posar()
	for r in _ruedas:
		r.rotate_x(-rapidez * delta / 0.36)
	_polvo.emitting = rapidez > 3.0
	if falta < 0.3 or (tope == 0.0 and rapidez < 0.05):
		marcha = Marcha.PARADA
		rapidez = 0.0
		_reloj = 0.0
		_polvo.emitting = false
		var van := tropa.filter(func(g: Guardia) -> bool: return is_instance_valid(g) and g.en_pie).size()
		if van > 0:
			juego.hud.avisar("La camioneta se detuvo a %d m: baja%s %d" % [roundi(global_position.distance_to(juego.jugador.global_position)), "n" if van > 1 else "", van], Hud.AMBAR, 5.0)


## Sobre el camino, inclinada como el terreno.
func _posar() -> void:
	var x := juego.mundo.via(_z)
	_apoyar(Vector3(x, 0, _z), Vector3(juego.mundo.via(_z + 1.0) - juego.mundo.via(_z - 1.0), 0, 2.0))


## Con las cuatro ruedas en el suelo, mirando hacia `rumbo`.
func _apoyar(c: Vector3, rumbo: Vector3) -> void:
	var va := Vector3(rumbo.x, 0, rumbo.z).normalized()
	var lado := Vector3(-va.z, 0, va.x)
	var alto := func(p: Vector3) -> float: return juego.mundo.altura(p.x, p.z)
	var largo: float = ficha().largo
	var ancho: float = ficha().ancho
	var frente: float = alto.call(c + va * largo)
	var atras: float = alto.call(c - va * largo)
	var der: float = alto.call(c + lado * ancho)
	var izq: float = alto.call(c - lado * ancho)
	var adelante := (va * largo * 2.0 + Vector3(0, frente - atras, 0)).normalized()
	var costado := (lado * ancho * 2.0 + Vector3(0, der - izq, 0)).normalized()
	var arriba := costado.cross(adelante).normalized()
	if clase == &"moto":
		costado = lado                     # en dos ruedas no se ladea con el suelo
		arriba = costado.cross(adelante).normalized()
	c.y = maxf((frente + atras) * 0.5, (der + izq) * 0.5) if clase != &"moto" else (frente + atras) * 0.5
	global_transform = Transform3D(Basis(adelante.cross(arriba).normalized(), arriba, -adelante).orthonormalized(), c)


## Los que siguen a bordo van con ella, también los que cayeron en la caja.
func _llevar(delta: float) -> void:
	for i in tropa.size():
		var g := tropa[i]
		if is_instance_valid(g) and g.a_bordo == self:
			g.viajar(global_transform * ASIENTOS[i], global_rotation.y + ([0.0, 0.0, PI * 0.5, -PI * 0.5][i] as float), i < 2, delta)


func _bajar(i: int) -> void:
	var g := tropa[i]
	if not is_instance_valid(g) or not g.en_pie:
		return
	var p := to_global(Vector3(-1.7 if i % 2 == 0 else 1.7, 0, ASIENTOS[i].z))
	g.bajar(p)
	g.acudir(_acude)


func _oir(delta: float) -> void:
	var d := global_position.distance_to(juego.jugador.global_position)
	var meta := clampf(-9.0 - 20.0 * maxf(0.0, log(maxf(d, 10.0) / 10.0) / log(10.0)) + 4.0 * rapidez / RAPIDEZ - d / 160.0, -60.0, -8.0) if motor > 0.0 else -60.0
	if marcha == Marcha.PARADA and not contigo and not (tripulado and rapidez > 0.1):
		meta = -60.0                      # se apaga al dejarla
	if suelta and not contigo:
		# Muchas a la vez: la que no se oye no gasta
		if meta <= -59.0 and _voz.volume_db < -56.0:
			_voz.stop()
			return
		if not _voz.playing:
			_voz.play()
		if d > 60.0 and juego.acustica != null and Engine.get_physics_frames() % 12 == 0:
			_tapa = 8.0 if juego.acustica.tapado(global_position + Vector3(0, 1, 0)) else 0.0
		meta = maxf(-60.0, meta - _tapa)
	_voz.volume_db = lerpf(_voz.volume_db, meta, 1.0 - exp(-3.0 * delta))
	_voz.pitch_scale = lerpf(_voz.pitch_scale, (0.62 + 0.55 * absf(rapidez) / RAPIDEZ) * (ficha().tono as float), 1.0 - exp(-2.0 * delta))


var _tapa := 0.0


## De lejos, una sola malla. `alto`: cuántos píxeles mide.
func detallar(alto: float, a_la_vista: bool) -> void:
	if _lejos == null:
		return
	var fina := alto > (44.0 if _fino.visible else 52.0) or contigo
	_fino.visible = fina and a_la_vista
	_lejos.visible = not fina and a_la_vista and alto > 1.5
	_mancha.visible = a_la_vista and alto > 12.0


## Los faros, encendidos si es de noche y alguien la lleva. `foco`: con luz de verdad, que cuesta.
func alumbrar(si: bool, foco: bool) -> void:
	_faros.visible = si
	_foco.visible = si and foco


func con_faros() -> bool:
	return not tirada and _faros.visible and (contigo or marcha == Marcha.ANDA or suelta)


func _otro_modelo() -> void:
	add_child(_eje)
	_eje.add_child(_fino)
	var partes := Chapas.hacer(clase, _fino, tono)
	_ruedas = partes.ruedas
	_giran = partes.giran
	_lejos = MeshInstance3D.new()
	_lejos.mesh = Chapas.lejana(clase, tono)
	_lejos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lejos.visible = false
	_eje.add_child(_lejos)
	_luces(partes.faros, partes.stop, partes.faro)


func _nube(p: CPUParticles3D, cuantas: int, dura: float, color: Color) -> void:
	p.amount = cuantas
	p.lifetime = dura
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 40.0
	p.gravity = Vector3(0, 0.3, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.6
	p.scale_amount_min = 0.9
	p.scale_amount_max = 2.6
	p.mesh = Helicoptero.bruma(true)
	var tinte := Gradient.new()
	tinte.set_color(0, color)
	tinte.set_color(1, Color(color, 0.0))
	p.color_ramp = tinte
	add_child(p)


func _modelo() -> void:
	var m := Molde.new()
	var chapa := Colores.liso(Color("8f897a"), 0.62, 0.15)
	var oscuro := Colores.liso(Color("191a1a"), 0.85)
	var vidrio := Colores.liso(Color("0d1418"), 0.12, 0.3)
	var hierro := Colores.liso(Color("3c3a36"), 0.7, 0.4)
	var pon := func(medida: Vector3, donde: Vector3, material: Material, giro := 0.0) -> void:
		m.poner(Molde.bloque(medida, 6.0), material, Transform3D(Basis(Vector3.RIGHT, giro), donde))
	# Chasis, capó, parrilla y parachoques
	pon.call(Vector3(1.10, 0.18, 4.6), Vector3(0, 0.52, 0), oscuro)
	pon.call(Vector3(1.72, 0.50, 1.50), Vector3(0, 0.92, -1.68), chapa)
	pon.call(Vector3(1.56, 0.12, 1.40), Vector3(0, 1.18, -1.62), chapa, -0.05)
	pon.call(Vector3(1.30, 0.26, 0.06), Vector3(0, 0.96, -2.44), oscuro)
	pon.call(Vector3(1.78, 0.20, 0.16), Vector3(0, 0.62, -2.48), hierro)
	pon.call(Vector3(1.70, 0.16, 0.12), Vector3(0, 0.62, 2.46), hierro)
	# Cabina: puertas, techo, parantes y vidrios
	pon.call(Vector3(1.74, 0.62, 1.55), Vector3(0, 0.93, -0.16), chapa)
	pon.call(Vector3(1.48, 0.60, 1.20), Vector3(0, 1.50, -0.10), vidrio)
	pon.call(Vector3(1.40, 0.56, 0.05), Vector3(0, 1.50, -0.78), vidrio, 0.42)
	pon.call(Vector3(1.54, 0.09, 1.22), Vector3(0, 1.83, -0.04), chapa)
	for lado: float in [-1.0, 1.0]:
		for poste: Array in [[Vector3(lado * 0.80, 1.20, -0.96), Vector3(lado * 0.72, 1.80, -0.60)], [Vector3(lado * 0.78, 1.20, 0.02), Vector3(lado * 0.73, 1.80, 0.02)], [Vector3(lado * 0.78, 1.20, 0.55), Vector3(lado * 0.72, 1.80, 0.50)]]:
			var b := Molde.barra(poste[0], poste[1], 0.045, 0.04)
			m.poner(b[0], chapa, b[1])
		# Guardabarros, espejo y costado de la caja
		for z: float in [-LARGO, LARGO]:
			pon.call(Vector3(0.20, 0.12, 1.02), Vector3(lado * 0.86, 0.98, z), oscuro if z < 0.0 else chapa)
		pon.call(Vector3(0.20, 0.16, 0.06), Vector3(lado * 0.98, 1.30, -0.82), oscuro)
		pon.call(Vector3(0.07, 0.48, 1.86), Vector3(lado * 0.83, 1.00, 1.52), chapa)
		# Barandas de tubo sobre la caja
		for z: float in [0.70, 1.52, 2.34]:
			var p := Molde.barra(Vector3(lado * 0.83, 1.2, z), Vector3(lado * 0.83, 1.58, z), 0.022, 0.022)
			m.poner(p[0], hierro, p[1])
		var baranda := Molde.barra(Vector3(lado * 0.83, 1.58, 0.68), Vector3(lado * 0.83, 1.58, 2.36), 0.022, 0.022)
		m.poner(baranda[0], hierro, baranda[1])
	pon.call(Vector3(1.66, 0.07, 1.86), Vector3(0, 0.78, 1.52), oscuro)
	pon.call(Vector3(1.70, 0.46, 0.07), Vector3(0, 1.00, 2.42), chapa)
	pon.call(Vector3(1.70, 0.50, 0.06), Vector3(0, 1.00, 0.62), chapa)
	m.en(self)
	for x: float in [-0.80, 0.80]:
		for z: float in [-LARGO, LARGO]:
			var r := Molde.new()
			var eje := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
			r.poner(Molde.tubo([[-0.12, 0.27, 0.27], [-0.09, 0.36, 0.36], [0.09, 0.36, 0.36], [0.12, 0.27, 0.27]], 2.0, 20), oscuro, eje)
			r.poner(Molde.tubo([[-0.13, 0.17, 0.17], [0.13, 0.17, 0.17]], 2.0, 8), hierro, eje)
			for k in 5:
				r.poner(Molde.bola(0.025, 0.14, 0.025), hierro, Transform3D(Basis(Vector3.RIGHT, k * TAU / 5.0), Vector3(signf(x) * 0.13, 0, 0)))
			var rueda := Node3D.new()
			rueda.position = Vector3(x, 0.36, z)
			r.en(rueda)
			_ruedas.append(rueda)
			add_child(rueda)
	add_child(_eje)
	_luces([Vector3(-0.68, 0.98, -2.45), Vector3(0.68, 0.98, -2.45)], [Vector3(-0.748, 0.98, 2.47), Vector3(0.748, 0.98, 2.47)], 0.13)


## Faros: el vidrio encendido, un resplandor que se ve de lejos y un solo foco para no cargar al teléfono.
func _luces(donde: Array, stop: Array, tam: float) -> void:
	var prende := Colores.mate(Color(1.0, 0.93, 0.74), true)
	var rojo := Colores.mate(Color(0.9, 0.08, 0.05), true)
	var brillo := StandardMaterial3D.new()
	brillo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brillo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	brillo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	brillo.albedo_texture = Helicoptero._nube()
	brillo.albedo_color = Color(1.0, 0.88, 0.62, 0.55)
	var m := Molde.new()
	for p: Vector3 in stop:
		m.poner(Molde.bloque(Vector3(0.12, 0.18, 0.04) if clase == &"camioneta" else Vector3(0.09, 0.05, 0.03), 5.0), rojo, Transform3D(Basis(), p))
	for p: Vector3 in donde:
		m.poner(Molde.bola(tam, tam, 0.05), prende, Transform3D(Basis(), p))
		var halo := MeshInstance3D.new()
		var cuadro := QuadMesh.new()
		cuadro.size = Vector2.ONE * 1.5
		halo.mesh = cuadro
		halo.material_override = brillo
		halo.position = p + Vector3(0, 0, -0.17)
		_faros.add_child(halo)
	m.en(_faros)
	var foco := SpotLight3D.new()
	foco.light_color = Color(1.0, 0.90, 0.70)
	foco.light_energy = 9.0
	foco.spot_range = 55.0
	foco.spot_angle = 26.0
	foco.spot_attenuation = 0.9
	foco.position = Vector3(0, (donde[0] as Vector3).y + 0.02, (donde[0] as Vector3).z - 0.15)
	foco.rotation.x = -0.06
	foco.visible = juego.de_noche()
	_foco = foco
	_faros.add_child(foco)
	_eje.add_child(_faros)
