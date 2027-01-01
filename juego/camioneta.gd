class_name Camioneta
extends Node3D
## La camioneta de la aldea. Espera junto al camino con el motor apagado; cuando llega tu helicóptero, trae a cuatro
## guardias hasta el pie del Mirador. Un tiro al motor la deja donde esté. Mira hacia -Z y su origen está en las ruedas.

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


func _ready() -> void:
	_modelo()
	for datos: Array in [[Vector3(1.76, 0.80, 4.9), Vector3(0, 0.85, 0)], [Vector3(1.55, 0.72, 1.5), Vector3(0, 1.56, -0.15)]]:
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
		for nodo: Node in [_polvo, _humo, _voz]:
			nodo.free()
		set_process(false)
		return
	_nubes_y_voz()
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
	_polvo.position = Vector3(0, 0.3, 2.2)
	_nube(_humo, 34, 4.0, Color(0.16, 0.16, 0.17, 0.6))
	_humo.position = Vector3(0, 1.1, -1.8)
	_humo.gravity = juego.clima.viento() * 0.2 + Vector3(0, 0.7, 0)
	var sonido := (load("res://sonidos/camioneta.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	sonido.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sonido.loop_end = int(sonido.get_length() * sonido.mix_rate)
	_voz.stream = sonido
	_voz.volume_db = -60.0
	_voz.bus = &"Ambiente"
	add_child(_voz)
	_faros.visible = false


# --- Cuando la llevas tú ---------------------------------------------------------------

## Vacía y quieta: se puede arreglar o manejar.
func libre() -> bool:
	return tirada or (marcha == Marcha.PARADA and _bajan >= tropa.size() and rapidez == 0.0)


func arreglar() -> void:
	if tirada:
		tirada = false
		_ruedas[0].rotation.z = 0.0
		_polvo = CPUParticles3D.new()
		_humo = CPUParticles3D.new()
		_voz = AudioStreamPlayer.new()
		_nubes_y_voz()
	motor = 1.0
	_humo.emitting = false
	marcha = Marcha.PARADA
	_bajan = tropa.size()
	_apoyar(global_position, -global_basis.z)
	set_process(true)


func tomar(si: bool) -> void:
	contigo = si
	rapidez = 0.0
	_cuerpo.collision_layer = 0 if si else 1
	_faros.visible = si and juego.de_noche()
	_polvo.emitting = false
	if si and not _voz.playing:
		_voz.play()


## La palanca: arriba acelera, abajo frena y da marcha atrás. Devuelve cuánto giró, en radianes.
func manejar(palanca: Vector2, delta: float, freno: float) -> float:
	var va := -global_basis.z
	var plano := Vector3(va.x, 0, va.z).normalized()
	# Cuesta arriba pierde fuerza; muy empinado no sube
	var cuesta := clampf(va.y * signf(rapidez if absf(rapidez) > 0.2 else -palanca.y), -1.0, 1.0)
	var tope := MANEJA * clampf(1.15 - maxf(0.0, cuesta) * 1.9, 0.0, 1.0) * (0.72 if juego.mundo.nevado else 1.0)
	var meta := -palanca.y * tope if palanca.y < 0.0 else -palanca.y * 5.0
	if absf(palanca.y) < 0.12:
		meta = 0.0
	var fuerza := FRENA * 1.6 * freno if meta * rapidez < -0.01 or (meta == 0.0 and absf(rapidez) > 0.0) else ACELERA * 1.7
	rapidez = move_toward(rapidez, meta, (fuerza if meta != 0.0 else FRENA * 0.55) * delta)
	var gira := 0.0
	if absf(rapidez) > 0.15:
		gira = -palanca.x * clampf(absf(rapidez) / 4.0, 0.0, 1.0) * lerpf(0.95, 0.52, clampf(absf(rapidez) / MANEJA, 0.0, 1.0)) * signf(rapidez) * (1.1 if freno > 1.0 else 1.0) * delta
	plano = plano.rotated(Vector3.UP, gira)
	var paso := plano * rapidez * delta
	if _choca(plano * signf(rapidez), absf(rapidez) * delta + 0.35):
		if absf(rapidez) > 6.0:
			juego.sonar(&"golpe", -4.0, 0.6)
		rapidez = 0.0
		paso = Vector3.ZERO
	var p := global_position + paso
	var lejos: float = juego.mundo.limite - 6.0
	p.x = clampf(p.x, -lejos, lejos)
	p.z = clampf(p.z, -Jugador.LIMITE + 6.0, TerrenoDatos.SUR - 96.0) if not Abierto.puesto else clampf(p.z, -lejos, lejos)
	_apoyar(p, plano)
	for i in _ruedas.size():
		_ruedas[i].rotate_object_local(Vector3.RIGHT, -rapidez * delta / 0.36)
	_polvo.emitting = absf(rapidez) > 5.0
	return gira


## Rocas, casas y troncos por delante, a tres alturas del ancho. El suelo que sube no cuenta.
func _choca(hacia: Vector3, mas: float) -> bool:
	var espacio := get_world_3d().direct_space_state
	var lado := Vector3(-hacia.z, 0, hacia.x)
	for x: float in [-0.85, 0.0, 0.85]:
		var de := global_position + Vector3(0, 0.95, 0) + lado * x
		var a := global_position + hacia * (2.45 + mas) + lado * x
		a.y = juego.mundo.altura(a.x, a.z) + 0.95
		var golpe := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(de, a, 1))
		if not golpe.is_empty() and (golpe.normal as Vector3).y < 0.62:
			return true
	return false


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
	if motor <= 0.0 or tirada or to_local(punto).z > -0.95:
		return false
	motor -= fuerza
	if motor > 0.001:
		return false
	motor = 0.0
	_humo.emitting = true
	return true


func _process(delta: float) -> void:
	if marcha == Marcha.QUIETA:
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
	var frente: float = alto.call(c + va * LARGO)
	var atras: float = alto.call(c - va * LARGO)
	var der: float = alto.call(c + lado * 0.75)
	var izq: float = alto.call(c - lado * 0.75)
	var adelante := (va * LARGO * 2.0 + Vector3(0, frente - atras, 0)).normalized()
	var costado := (lado * 1.5 + Vector3(0, der - izq, 0)).normalized()
	var arriba := costado.cross(adelante).normalized()
	c.y = maxf((frente + atras) * 0.5, (der + izq) * 0.5)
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
	if marcha == Marcha.PARADA and not contigo:
		meta = -60.0                      # se apaga al dejarla
	_voz.volume_db = lerpf(_voz.volume_db, meta, 1.0 - exp(-3.0 * delta))
	_voz.pitch_scale = lerpf(_voz.pitch_scale, 0.62 + 0.55 * absf(rapidez) / RAPIDEZ, 1.0 - exp(-2.0 * delta))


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
	p.mesh = Helicoptero.bruma()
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
	_luces()


## Faros: el vidrio encendido, un resplandor que se ve de lejos y un solo foco para no cargar al teléfono.
func _luces() -> void:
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
	for x: float in [-0.68, 0.68]:
		m.poner(Molde.bola(0.13, 0.13, 0.05), prende, Transform3D(Basis(), Vector3(x, 0.98, -2.45)))
		m.poner(Molde.bloque(Vector3(0.12, 0.18, 0.04), 5.0), rojo, Transform3D(Basis(), Vector3(x * 1.1, 0.98, 2.47)))
		var halo := MeshInstance3D.new()
		var cuadro := QuadMesh.new()
		cuadro.size = Vector2.ONE * 1.5
		halo.mesh = cuadro
		halo.material_override = brillo
		halo.position = Vector3(x, 0.98, -2.62)
		_faros.add_child(halo)
	m.en(_faros)
	var foco := SpotLight3D.new()
	foco.light_color = Color(1.0, 0.90, 0.70)
	foco.light_energy = 9.0
	foco.spot_range = 55.0
	foco.spot_angle = 26.0
	foco.spot_attenuation = 0.9
	foco.position = Vector3(0, 1.0, -2.6)
	foco.rotation.x = -0.06
	foco.visible = juego.de_noche()
	_faros.add_child(foco)
	add_child(_faros)
