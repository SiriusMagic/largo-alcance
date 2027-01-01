class_name Fauna
extends Node3D
## Animales e insectos: pocos y solo cerca de ti. Si los espantas, levantan vuelo o corren, y eso te delata.
## Los de lejos se reciclan: aparecen en otro sitio cuando caminas. Piensan tres veces por segundo y cada especie
## es una sola llamada de dibujo; las patas y las alas se mueven en el shader.

const ANILLO := 220.0                    ## metros donde viven
const RECICLA := 260.0                   ## más lejos que esto, aparecen en otro sitio
const PIENSA := 0.33
const SUSTO := 140.0                     ## un tiro tuyo a menos de esto levanta aves que te delatan
const AVES := 9

## Qué anda en cada mapa: especie, cuántos y a qué distancia unos de otros. La primera es la manada principal.
const MANADAS := {
	&"valle": [[&"cabra", 5, 6.0]],
	&"nieve": [[&"reno", 5, 6.5], [&"liebre", 3, 9.0], [&"lobo", 3, 4.0]],
	&"selva": [[&"capibara", 4, 3.5], [&"jabali", 3, 3.0], [&"aguti", 2, 5.0], [&"tapir", 1, 1.0]]}

var juego: Principal
var bandada := MultiMeshInstance3D.new()      ## la que se posa y se espanta
var altas := MultiMeshInstance3D.new()        ## águilas o guacamayos que siempre van por el aire
var manadas: Array[Dictionary] = []           ## {especie, nodo, sombra, bichos}
var cabras: Array[Dictionary] = []            ## los de la primera manada
var perro := {}
var _posadas := true
var _nido := Vector3.ZERO
var _vuelo := 0.0
var _aparece := 0.0
var _azar := RandomNumberGenerator.new()
var _reloj := 0.0
var _moscas := CPUParticles3D.new()
var _mosquitos := CPUParticles3D.new()
var _zumbido := AudioStreamPlayer.new()
var _fondo := AudioStreamPlayer.new()
var _croan: AudioStreamPlayer3D               ## ranas en la orilla, o grillos en una roca
var _callan := 0.0
var _en_selva := false


func _ready() -> void:
	_azar.randomize()
	_en_selva = juego.mundo.selva != null
	_hacer_bandadas()
	for m: Array in MANADAS[juego.mundo.mapa]:
		_hacer_manada(m[0], m[1], m[2])
	cabras = manadas[0].bichos
	for m in manadas:
		_llevar(m)
	if not _en_selva:
		_hacer_manada(&"perro", 1, 0.0)
		perro = manadas.back().bichos[0]
		perro.donde = _suelo(Vector3(-150, 0, 215) if not juego.mundo.nevado else Vector3(Nieve.CAMPO.x + 20, 0, Nieve.CAMPO.y + 34))
		perro.casa = perro.donde
		perro.ladra = 0.0
	_hacer_insectos()
	for m in manadas:
		_dibujar(m)


func _hacer_insectos() -> void:
	for par: Array in [[_moscas, 18, 0.35], [_mosquitos, 22, 2.4]]:
		var p: CPUParticles3D = par[0]
		p.amount = par[1]
		p.lifetime = 1.6
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = par[2]
		p.gravity = Vector3.ZERO
		p.spread = 180.0
		p.initial_velocity_min = 0.5
		p.initial_velocity_max = 1.4
		p.radial_accel_min = -3.0
		p.radial_accel_max = -1.5
		p.tangential_accel_min = -2.5
		p.tangential_accel_max = 2.5
		var punto := QuadMesh.new()
		punto.size = Vector2(0.012, 0.012)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_color = Color(0.06, 0.06, 0.06)
		punto.material = m
		p.mesh = punto
		p.emitting = false
		add_child(p)
	_zumbido.stream = _repetir("moscas")
	_zumbido.volume_db = -60.0
	add_child(_zumbido)
	_zumbido.play()
	_fondo.stream = _repetir("selva" if _en_selva else "grillos")
	_fondo.volume_db = -60.0
	add_child(_fondo)
	_fondo.play()
	# Se oyen desde un sitio: al acercarte sabes dónde están, y al hacer ruido se callan
	_croan = AudioStreamPlayer3D.new()
	_croan.stream = _repetir("ranas" if _en_selva else "grillos")
	for voz: Node in [_zumbido, _fondo, _croan]:
		voz.set(&"bus", &"Ambiente")
	_croan.unit_size = 9.0 if _en_selva else 3.0
	_croan.max_distance = 75.0 if _en_selva else 28.0
	_croan.volume_db = -60.0
	add_child(_croan)
	_croan.position = Vector3(0, -900, 0)
	_croan.play()


static func _repetir(nombre: String) -> AudioStreamWAV:
	var s := (load("res://sonidos/%s.wav" % nombre) as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


func _suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)


# --- Aves ---------------------------------------------------------------------

func _hacer_bandadas() -> void:
	var cuervo := Bicho.ave(Color("1d1d21"), Color("17171a"), Color("0e0e10"), 0.44, 0.24, 0.16, Color("2b2a28"))
	var aguila := Bicho.ave(Color("4a3522"), Color("5a4229"), Color("2c1f14"), 1.05, 0.46, 0.26, Color("c9a23a"))
	var guacamayo := Bicho.ave(Color("c02a1e"), Color("d9a21c"), Color("1f4fa8"), 0.52, 0.27, 0.46, Color("e8e2d2"))
	for par: Array in [[bandada, guacamayo if _en_selva else cuervo, AVES], [altas, guacamayo if _en_selva else aguila, 4 if _en_selva else 2]]:
		var nodo: MultiMeshInstance3D = par[0]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true             # sin color propio, Godot las pinta de negro cuando llevan datos
		multi.use_custom_data = true
		multi.mesh = par[1]
		multi.instance_count = par[2]
		for i: int in par[2]:
			multi.set_instance_color(i, Color.WHITE)
		nodo.multimesh = multi
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.custom_aabb = AABB(Vector3(-3000, -100, -3000), Vector3(6000, 900, 8000))
		var m := ShaderMaterial.new()
		m.shader = preload("res://juego/ave.gdshader")
		m.set_shader_parameter("dos_colores", _en_selva)
		m.set_shader_parameter("en_rama", _en_selva)
		if nodo == altas:
			m.set_shader_parameter("siempre", true)
			m.set_shader_parameter("gira", 0.16 if _en_selva else 0.075)
			m.set_shader_parameter("aletea", 13.0 if _en_selva else 5.0)
			m.set_shader_parameter("ala", 0.75 if _en_selva else 0.22)
		else:
			m.set_shader_parameter("aletea", 14.0 if _en_selva else 17.0)
		nodo.material_override = m
		add_child(nodo)
	var yo := juego.jugador.global_position
	_posar(yo + Vector3(_azar.randf_range(-70, 70), 0, -110.0))
	_subir(yo)


## Las que nunca bajan dan vueltas muy arriba de donde estás.
func _subir(yo: Vector3) -> void:
	var centro := _suelo(yo + Vector3(_azar.randf_range(-60, 60), 0, _azar.randf_range(-130, -30)))
	altas.position = centro
	var n := altas.multimesh.instance_count
	var fase := _azar.randf() * TAU
	for i in n:
		# Los guacamayos van juntos; las águilas, cada una por su lado
		var f := fase + (0.10 * i if _en_selva else TAU * i / n)
		var alto := (30.0 + 1.8 * (i % 3)) if _en_selva else 62.0 + 14.0 * i
		var radio := (74.0 + 2.6 * (i % 2)) if _en_selva else 58.0 + 22.0 * i
		altas.multimesh.set_instance_transform(i, Transform3D())
		altas.multimesh.set_instance_custom_data(i, Color(fposmod(f, TAU), alto, radio, float(i % 2)))


func _posar(cerca: Vector3) -> void:
	_nido = _suelo(cerca)
	if _en_selva and not juego.mundo.copas.is_empty():
		# En la copa más cercana
		var mejor := INF
		for c in juego.mundo.copas:
			var d := Vector2(c.x - cerca.x, c.z - cerca.z).length_squared()
			if d < mejor:
				mejor = d
				_nido = c
	for i in AVES:
		var sitio := _nido + Vector3(_azar.randfn(0.0, 1.5), _azar.randf_range(-0.6, 1.0), _azar.randfn(0.0, 1.5))
		if not _en_selva:
			sitio = _suelo(_nido + Vector3(_azar.randfn(0.0, 3.2), 0, _azar.randfn(0.0, 3.2))) + Vector3(0, 0.09, 0)
		bandada.multimesh.set_instance_transform(i, Transform3D(Basis(), sitio))
		bandada.multimesh.set_instance_custom_data(i, Color(_azar.randf() * TAU, _azar.randf_range(12.0, 24.0) if _en_selva else _azar.randf_range(16.0, 30.0), _azar.randf_range(14.0, 34.0), _azar.randf()))
	(bandada.material_override as ShaderMaterial).set_shader_parameter("nido", _nido)
	_posadas = true
	_vuelo = 0.0
	_aparece = 0.0


## Levantan vuelo. Quien las vea sabe que hay alguien ahí.
func espantar_aves(por_ti: bool) -> void:
	if not _posadas:
		return
	_posadas = false
	_vuelo = 0.0
	var d := _nido.distance_to(juego.jugador.global_position)
	juego.sonar(&"guacamayos" if _en_selva else &"aves", -8.0 - d / 14.0, _azar.randf_range(0.92, 1.06))
	if por_ti:
		var n := 0
		for g in juego.patrullas.guardias:
			if g.en_pie and g.estado == Guardia.Estado.PATRULLA and g.global_position.distance_to(_nido) < 170.0:
				g.oir_tiro(_nido, 18.0, 48.0)
				n += 1
		if n > 0:
			juego.hud.avisar("Las aves te delatan: vienen a mirar", Hud.AMBAR, 4.0)


func _volar(delta: float) -> void:
	var m := bandada.material_override as ShaderMaterial
	if _aparece < 1.0:
		_aparece = minf(1.0, _aparece + delta)
		m.set_shader_parameter("aparece", _aparece)
	if _posadas:
		m.set_shader_parameter("vuelo", -1.0)
		return
	_vuelo += delta
	m.set_shader_parameter("vuelo", _vuelo)
	if _vuelo > 26.0:
		var a := _azar.randf() * TAU
		_posar(juego.jugador.global_position + Vector3(cos(a), 0, sin(a)) * _azar.randf_range(90.0, 170.0))


# --- De cuatro patas ----------------------------------------------------------------

func _hacer_manada(especie: StringName, cuantos: int, juntos: float) -> void:
	var dato: Dictionary = Bicho.ESPECIES[especie]
	var nodo := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = Bicho.malla(especie)
	multi.instance_count = cuantos
	nodo.multimesh = multi
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://juego/bicho.gdshader")
	nodo.material_override = m
	add_child(nodo)
	var sombra: MultiMeshInstance3D = null
	if not _en_selva:                       # bajo los árboles la sombra ya está en el suelo
		sombra = MultiMeshInstance3D.new()
		sombra.multimesh = MultiMesh.new()
		sombra.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		sombra.multimesh.mesh = Mundo.malla_sombra()
		sombra.multimesh.instance_count = cuantos
		sombra.material_override = Mundo.material_sombra()
		sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sombra)
	var bichos: Array[Dictionary] = []
	for i in cuantos:
		var tonos: Array = dato.tonos
		multi.set_instance_color(i, tonos[i % tonos.size()])
		bichos.append({"donde": Vector3.ZERO, "giro": _azar.randf() * TAU, "estado": &"quieta", "reloj": _azar.randf_range(1.0, 6.0), "meta": Vector3.ZERO,
			"rapidez": 0.0, "va": 0.0, "fase": _azar.randf() * TAU, "cabeza": 0.0, "come": i % 2 == 0, "semilla": _azar.randf(), "tam": _azar.randf_range(0.86, 1.10)})
	manadas.append({"especie": especie, "dato": dato, "nodo": nodo, "sombra": sombra, "bichos": bichos, "juntos": juntos})


## Donde está el río no se camina, salvo que huyan hacia él.
func _en_agua(p: Vector3) -> bool:
	return _en_selva and absf(p.x - Selva.rio(p.z)) < Selva.ANCHO + 1.0


## La manada aparece en el anillo, donde no lo estás mirando.
func _llevar(m: Dictionary) -> void:
	var yo := juego.jugador.global_position
	var camara := juego.jugador.camara_activa()
	var centro := yo
	for intento in 24:
		var a := _azar.randf() * TAU
		centro = yo + Vector3(cos(a), 0, sin(a)) * ANILLO * _azar.randf_range(0.36, 0.72)
		if not _en_selva:
			centro.x = clampf(centro.x, -500, 500)
		elif m.especie == &"capibara":      # siempre cerca del agua
			centro.x = Selva.rio(centro.z) + (1.0 if yo.x > Selva.rio(yo.z) else -1.0) * (Selva.ANCHO + _azar.randf_range(5.0, 12.0))
		if _en_agua(centro) or juego.mundo._hay_casa(centro.x, centro.z, 4.0):
			continue
		if not camara.is_position_in_frustum(_suelo(centro) + Vector3(0, 0.6, 0)) or intento > 17:
			break
	for b: Dictionary in m.bichos:
		b.donde = _suelo(centro + Vector3(_azar.randfn(0.0, m.juntos), 0, _azar.randfn(0.0, m.juntos)))
		b.giro = _azar.randf() * TAU
		b.estado = &"quieta"
		b.reloj = _azar.randf_range(1.0, 6.0)


## Corren lejos del ruido: las del valle cuesta abajo y las capibaras al agua.
func _espantar(m: Dictionary, de: Vector3) -> void:
	for b: Dictionary in m.bichos:
		var lejos: Vector3 = b.donde - de
		lejos.y = 0.0
		lejos = (lejos.normalized() if lejos.length() > 0.1 else Vector3.FORWARD) * _azar.randf_range(45.0, 70.0)
		var mejor: Vector3 = b.donde + lejos.rotated(Vector3.UP, _azar.randf_range(-0.4, 0.4))
		if m.especie == &"capibara":
			var lado := signf(b.donde.x - Selva.rio(b.donde.z))
			var z: float = b.donde.z + clampf(lejos.z, -26.0, 26.0)
			mejor = Vector3(Selva.rio(z) + lado * Selva.ANCHO * _azar.randf_range(0.15, 0.5), 0, z)
		elif not _en_selva:
			var bajo := INF
			for giro: float in [-0.9, -0.45, 0.0, 0.45, 0.9]:
				var p: Vector3 = b.donde + lejos.rotated(Vector3.UP, giro + _azar.randf_range(-0.12, 0.12))
				var y := juego.mundo.altura(p.x, p.z)
				if y < bajo:
					bajo = y
					mejor = p
		b.meta = mejor
		b.estado = &"huye"
		b.rapidez = (m.dato.corre as float) * _azar.randf_range(0.9, 1.1)
		b.reloj = _azar.randf_range(8.0, 10.0)
	if m.especie == &"cabra":
		juego.sonar(&"balido", -10.0 - (m.bichos[0].donde as Vector3).distance_to(de) / 12.0, _azar.randf_range(0.9, 1.1))


func espantar_cabras(de: Vector3) -> void:
	_espantar(manadas[0], de)


## Moverse es barato y va en cada cuadro; lo demás se decide en _pensar.
func _mover(m: Dictionary, delta: float) -> void:
	var dato: Dictionary = m.dato
	for b: Dictionary in m.bichos:
		var quiere := 0.0
		if b.estado != &"quieta":
			var falta := Vector2(b.meta.x - b.donde.x, b.meta.z - b.donde.z)
			if falta.length() < 0.7:
				b.estado = &"quieta"
				b.reloj = _azar.randf_range(2.0, 8.0)
			else:
				quiere = b.rapidez
				b.giro = lerp_angle(b.giro, atan2(-falta.x, -falta.y), 1.0 - exp(-(6.0 if b.estado == &"huye" else 2.6) * delta))
		b.va = move_toward(b.va, quiere, delta * (14.0 if b.estado == &"huye" else 3.0))
		var come: bool = b.estado == &"quieta" and b.come
		b.cabeza = move_toward(b.cabeza, 1.0 if come else (-0.35 if b.estado == &"huye" else 0.0), delta * 1.6)
		if b.va > 0.01:
			var p: Vector3 = b.donde - Vector3(sin(b.giro), 0, cos(b.giro)) * (b.va as float) * delta
			b.donde = _suelo(p)
			b.fase = fposmod(b.fase + (b.va as float) * delta * (dato.zancada as float) * (1.0 if b.va < 2.5 else 0.42), TAU)


func _dibujar(m: Dictionary) -> void:
	var multi: MultiMesh = (m.nodo as MultiMeshInstance3D).multimesh
	var largo: float = (m.dato.cuerpo as Vector3).x
	var corre: float = m.dato.corre
	var caja := AABB(m.bichos[0].donde, Vector3.ZERO)
	for i: int in (m.bichos as Array).size():
		var b: Dictionary = m.bichos[i]
		var p: Vector3 = b.donde
		var frente := Vector3(-sin(b.giro), 0, -cos(b.giro))
		# Sigue la cuesta, del pecho a la grupa
		var sube := juego.mundo.altura(p.x + frente.x * largo * 0.4, p.z + frente.z * largo * 0.4) - juego.mundo.altura(p.x - frente.x * largo * 0.4, p.z - frente.z * largo * 0.4)
		var base := Basis(Vector3.UP, b.giro) * Basis(Vector3.RIGHT, atan2(sube, largo * 0.8))
		if _en_selva and p.y < Selva.AGUA - (m.dato.lomo as float) * 0.75:
			p.y = Selva.AGUA - (m.dato.lomo as float) * 0.75     # nada: solo asoman el lomo y la cabeza
		multi.set_instance_transform(i, Transform3D(base.scaled_local(Vector3.ONE * (b.tam as float)), p))
		multi.set_instance_custom_data(i, Color(b.fase, clampf((b.va as float) / corre * 1.5, 0.0, 1.0) if b.va > 2.5 else clampf(b.va, 0.0, 1.0) * 0.55, b.cabeza, b.semilla))
		if m.sombra != null and b.va + _reloj_sombra > 0.05:
			(m.sombra as MultiMeshInstance3D).multimesh.set_instance_transform(i, juego.mundo.plano_sombra(p, largo * 0.42, (m.dato.lomo as float) * 0.9))
		caja = caja.expand(p)
	(m.nodo as MultiMeshInstance3D).custom_aabb = caja.grow(2.0)
	if m.sombra != null:
		(m.sombra as MultiMeshInstance3D).custom_aabb = caja.grow(3.0)


var _reloj_sombra := 1.0                 ## la primera vez se ponen todas


## Tres veces por segundo: quién se cansó de comer, quién se asusta y quién quedó demasiado lejos.
func _pensar(m: Dictionary, yo: Vector3, ruido: float) -> void:
	var cerca := INF
	var centro := Vector3.ZERO
	for b: Dictionary in m.bichos:
		cerca = minf(cerca, (b.donde as Vector3).distance_to(yo))
		centro += b.donde / float((m.bichos as Array).size())
	if cerca > RECICLA:
		_llevar(m)
		return
	if cerca < clampf(ruido * 0.8, 6.0, 45.0) and m.bichos[0].estado != &"huye":
		_espantar(m, yo)
		return
	for b: Dictionary in m.bichos:
		b.reloj -= PIENSA
		if b.estado != &"quieta":
			# Una casa o el río delante: se para, y ya elegirá otro rumbo
			var adelante: Vector3 = b.donde - Vector3(sin(b.giro), 0, cos(b.giro)) * 2.0
			if juego.mundo._hay_casa(adelante.x, adelante.z, -1.4):
				var fuera: Vector3 = b.donde - centro
				b.meta = b.donde + Vector3(cos(b.giro), 0, -sin(b.giro)) * (12.0 if fuera.x >= 0.0 else -12.0)
			elif _en_agua(adelante) and m.especie != &"capibara":
				b.estado = &"quieta"
				b.giro += PI * 0.5
		if b.reloj > 0.0:
			continue
		if b.estado == &"quieta":
			b.estado = &"anda"
			b.meta = b.donde.lerp(centro, 0.35) + Vector3(_azar.randf_range(-9, 9), 0, _azar.randf_range(-9, 9))
			if m.especie == &"capibara" and _en_agua(b.donde):      # sale del agua cuando se calma
				b.meta.x = Selva.rio(b.donde.z) + signf(b.donde.x - Selva.rio(b.donde.z)) * (Selva.ANCHO + _azar.randf_range(3.0, 9.0))
			elif _en_agua(b.meta):
				b.meta = b.donde + (b.donde - Vector3(Selva.rio(b.donde.z), b.donde.y, b.donde.z)).normalized() * 6.0
			b.rapidez = m.dato.anda
			b.reloj = _azar.randf_range(3.0, 8.0)
		else:
			b.estado = &"quieta"
			b.come = _azar.randf() < 0.65
			b.reloj = 5.0 if b.va > 3.0 else _azar.randf_range(2.0, 8.0)


# --- Todo junto ------------------------------------------------------------------------

## Un disparo o una explosión: se van los que lo oigan. Si el tiro es tuyo y las aves están cerca, delatan tu zona.
func ruido_fuerte(lugar: Vector3, radio: float, tuyo := false) -> void:
	if _nido.distance_to(lugar) < radio:
		espantar_aves(tuyo and _nido.distance_to(lugar) < SUSTO)
	for m in manadas:
		if (m.bichos[0].donde as Vector3).distance_to(lugar) < radio and m.especie != &"perro":
			_espantar(m, lugar)
	if _croan.position.distance_to(lugar) < radio:
		_callan = 14.0


func avanzar(delta: float) -> void:
	var yo := juego.jugador.global_position
	_volar(delta)
	for m in manadas:
		_mover(m, delta)
		_dibujar(m)
	_reloj_sombra = 0.0
	_reloj -= delta
	if _reloj > 0.0:
		return
	_reloj = PIENSA
	var ruido := juego.vida.alcance_ruido()
	if _posadas and _nido.distance_to(yo) < clampf(ruido * 0.8, 9.0, 50.0) + (8.0 if _en_selva else 0.0):
		espantar_aves(true)
	elif _posadas and _nido.distance_to(yo) > RECICLA:
		_posar(yo + Vector3(_azar.randf_range(-80, 80), 0, _azar.randf_range(-150, -90)))
	if Vector2(altas.position.x - yo.x, altas.position.z - yo.z).length() > RECICLA:
		_subir(yo)
	altas.visible = not juego.campana.es_noche() and juego.clima.agua() < 1.5
	(bandada.material_override as ShaderMaterial).set_shader_parameter("dia", 0.0 if juego.campana.es_noche() else 1.0)
	for m in manadas:
		if m.especie != &"perro":
			_pensar(m, yo, ruido)
	if not perro.is_empty():
		_ladrar(yo, ruido)
	_insectos(yo, ruido)
	_reloj_sombra = 1.0


## Ladra si te acercas sin cuidado, y los de la aldea miran hacia ahí. Si no, da vueltas por su puerta.
func _ladrar(yo: Vector3, ruido: float) -> void:
	var d := (perro.donde as Vector3).distance_to(yo)
	perro.ladra -= PIENSA
	perro.reloj -= PIENSA
	if d < 60.0:
		perro.estado = &"quieta"
		perro.come = false
		perro.giro = lerp_angle(perro.giro, atan2(perro.donde.x - yo.x, perro.donde.z - yo.z), 0.45)
	elif perro.reloj <= 0.0:
		perro.estado = &"anda" if perro.estado == &"quieta" else &"quieta"
		perro.come = _azar.randf() < 0.4
		perro.meta = perro.casa + Vector3(_azar.randf_range(-8, 8), 0, _azar.randf_range(-8, 8))
		perro.rapidez = manadas.back().dato.anda
		perro.reloj = _azar.randf_range(4.0, 9.0)
	if d < 45.0 and perro.ladra <= 0.0 and (d < 9.0 or ruido > d * 0.55):
		perro.ladra = 3.2
		juego.sonar_en(&"ladrido", perro.donde + Vector3(0, 0.6, 0), -5.0 - d / 5.0, _azar.randf_range(0.92, 1.05))
		for g in juego.patrullas.guardias:
			if g.en_pie and g.global_position.distance_to(perro.donde) < 85.0:
				g.oir_tiro(yo, 14.0, 52.0)
		juego.hud.avisar("El perro te sintió", Hud.AMBAR, 2.5)


## Moscas sobre el cuerpo más cercano, mosquitos junto al agua, y ranas o grillos que suenan desde su sitio.
func _insectos(yo: Vector3, ruido: float) -> void:
	var cuerpo := Vector3.INF
	for g in juego.patrullas.guardias:
		if not g.en_pie and g.a_bordo == null and g.global_position.distance_to(yo) < minf(35.0, cuerpo.distance_to(yo)):
			cuerpo = g.global_position
	if juego.mundo.nevado:
		return                       # con este frío no hay moscas, mosquitos ni grillos
	_moscas.emitting = cuerpo != Vector3.INF
	if cuerpo != Vector3.INF:
		_moscas.position = cuerpo + Vector3(0, 0.45, 0)
	var agua := juego.hay_agua_cerca()
	_mosquitos.emitting = agua
	if agua:
		_mosquitos.position = yo + Vector3(0, 1.3, 0) - Basis(Vector3.UP, juego.jugador.guinada).z * 2.5
	var d := 60.0 if cuerpo == Vector3.INF else cuerpo.distance_to(yo)
	_zumbido.volume_db = lerpf(_zumbido.volume_db, -14.0 - d * 1.3 if d < 25.0 else -60.0, 0.4)
	var noche := juego.campana.es_noche()
	var suena := _en_selva or noche
	_fondo.volume_db = lerpf(_fondo.volume_db, ((-19.0 if juego._bosque == null else -26.0) if _en_selva else -27.0) if suena and juego.clima.agua() < 1.5 else -60.0, 0.2)
	_croar(yo, ruido, noche)


func _croar(yo: Vector3, ruido: float, noche: bool) -> void:
	_callan = maxf(0.0, _callan - PIENSA)
	var d := _croan.position.distance_to(yo)
	if d > (70.0 if _en_selva else 26.0):
		_croan.position = _sitio_del_coro(yo)
		_croan.volume_db = -60.0
	elif d < maxf(3.0, ruido * 0.5):
		_callan = 9.0
	# De día croan más bajo; con lluvia, las ranas se animan y los grillos se callan
	var fuerte := (-4.0 if noche or juego.clima.agua() > 0.5 else -11.0) if _en_selva else (-10.0 if noche else -19.0)
	if not _en_selva and juego.clima.agua() > 0.5:
		fuerte = -60.0
	_croan.volume_db = move_toward(_croan.volume_db, -60.0 if _callan > 0.0 else fuerte, 24.0 if _callan > 0.0 else 7.0)


func _sitio_del_coro(yo: Vector3) -> Vector3:
	if _en_selva:
		var z := yo.z + _azar.randf_range(-18.0, 18.0)
		return Vector3(Selva.rio(z) + signf(yo.x - Selva.rio(yo.z)) * Selva.ANCHO, Selva.AGUA + 0.2, z)
	var mejor := Vector3(0, -900, 0)
	var menor := 24.0
	for r in juego.mundo.guaridas:
		var d := Vector2(r.x - yo.x, r.y - yo.z).length()
		if d < menor:
			menor = d
			mejor = Vector3(r.x, juego.mundo.altura(r.x, r.y) + 0.3, r.y)
	return mejor


## La mira térmica los ve en blanco.
func poner_calor(si: bool) -> void:
	for m in manadas:
		var nodo: MultiMeshInstance3D = m.nodo
		if si and nodo.material_overlay == null:
			var calor := ShaderMaterial.new()
			calor.shader = preload("res://juego/bicho_calor.gdshader")
			nodo.material_overlay = calor
		elif not si:
			nodo.material_overlay = null
