class_name Fauna
extends Node3D
## Animales e insectos: pocos y solo cerca de ti. Si los espantas, levantan vuelo o corren, y eso te delata.
## Los de lejos se reciclan: aparecen en otro sitio cuando caminas.

const RADIO := 230.0
const AVES := 9

var juego: Principal
var bandada := MultiMeshInstance3D.new()
var cabras: Array[Dictionary] = []       ## {nodo, estado, reloj, meta, rapidez}
var perro := {}
var _posadas := true
var _aves: Array[Dictionary] = []
var _nido := Vector3.ZERO
var _vuelo := 0.0
var _azar := RandomNumberGenerator.new()
var _reloj := 0.0
var _moscas := CPUParticles3D.new()
var _mosquitos := CPUParticles3D.new()
var _zumbido := AudioStreamPlayer.new()
var _fondo := AudioStreamPlayer.new()
var _ladra := 0.0


func _ready() -> void:
	_azar.randomize()
	var selva := juego.mundo.selva != null
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = _ave(Color("1b1b1e") if not selva else Color("b5342a"))
	multi.instance_count = AVES
	bandada.multimesh = multi
	bandada.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bandada.custom_aabb = AABB(Vector3(-3000, -100, -3000), Vector3(6000, 900, 8000))
	add_child(bandada)
	for i in AVES:
		_aves.append({"donde": Vector3.ZERO, "sitio": Vector3.ZERO, "fase": _azar.randf() * TAU, "alto": _azar.randf_range(16.0, 30.0), "radio": _azar.randf_range(14.0, 34.0)})
	_posar(juego.jugador.global_position + Vector3(_azar.randf_range(-70, 70), 0, -110.0))
	for i in (5 if not selva else 4):
		var nodo := Node3D.new()
		add_child(nodo)
		if selva:
			_capibara(nodo)
		else:
			_cabra(nodo, i)
		cabras.append({"nodo": nodo, "estado": &"quieta", "reloj": _azar.randf_range(1.0, 5.0), "meta": Vector3.ZERO, "rapidez": 0.0})
	_llevar_cabras()
	if not selva:
		var nodo := Node3D.new()
		add_child(nodo)
		_perro(nodo)
		nodo.position = _suelo(Vector3(-150, 0, 215))
		perro = {"nodo": nodo, "casa": nodo.position, "reloj": 0.0}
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
	_fondo.stream = _repetir("selva" if selva else "grillos")
	_fondo.volume_db = -60.0
	add_child(_fondo)
	_fondo.play()


static func _repetir(nombre: String) -> AudioStreamWAV:
	var s := (load("res://sonidos/%s.wav" % nombre) as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


func _suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)


# --- Aves ---------------------------------------------------------------------

func _posar(cerca: Vector3) -> void:
	_nido = _suelo(cerca)
	for a in _aves:
		a.sitio = _suelo(_nido + Vector3(_azar.randfn(0.0, 3.2), 0, _azar.randfn(0.0, 3.2))) + Vector3(0, 0.06, 0)
	_posadas = true
	_vuelo = 0.0


## Levantan vuelo. Quien las vea sabe que hay alguien ahí.
func espantar_aves(por_ti: bool) -> void:
	if not _posadas:
		return
	_posadas = false
	_vuelo = 0.0
	var d := _nido.distance_to(juego.jugador.global_position)
	juego.sonar(&"aves", -8.0 - d / 14.0, _azar.randf_range(0.92, 1.06))
	if por_ti:
		var n := 0
		for g in juego.patrullas.guardias:
			if g.en_pie and g.estado == Guardia.Estado.PATRULLA and g.global_position.distance_to(_nido) < 170.0:
				g.oir_tiro(_nido, 18.0, 48.0)
				n += 1
		if n > 0:
			juego.hud.avisar("Las aves te delatan: vienen a mirar", Hud.AMBAR, 4.0)


func _volar(delta: float) -> void:
	_vuelo += delta
	var t := juego.clima.tiempo
	var sube := smoothstep(0.0, 4.0, _vuelo)
	var m := bandada.multimesh
	for i in AVES:
		var a := _aves[i]
		var antes: Vector3 = a.donde
		if _posadas:
			a.donde = (a.donde as Vector3).lerp(a.sitio, 1.0 - exp(-1.8 * delta)) if (a.donde as Vector3).distance_to(a.sitio) > 0.2 else a.sitio
		else:
			var g: float = a.fase + _vuelo * 0.62
			var alto := Vector3(cos(g) * a.radio, a.alto, sin(g) * (a.radio as float) * 0.8) + Vector3(_vuelo * 3.2, 0, -_vuelo * 2.4)
			a.donde = (a.sitio as Vector3).lerp(_nido + alto, sube)
		var va := (a.donde as Vector3) - antes
		var quieta := va.length() < 0.004 or antes == Vector3.ZERO
		var rumbo := Basis(Vector3.UP, a.fase) if quieta else Basis(Vector3.UP, atan2(-va.x, -va.z))
		# El aleteo cierra y abre la malla a lo ancho y a lo alto
		var ala := 0.16 if quieta else 0.55 + 0.45 * sin(t * 17.0 + (a.fase as float) * 3.0)
		m.set_instance_transform(i, Transform3D(rumbo * Basis.from_scale(Vector3(0.35 + 0.65 * ala, 0.4 + 1.2 * (1.0 - ala) if not quieta else 0.8, 1.0)), a.donde))
	if not _posadas and _vuelo > 26.0:
		var a := _azar.randf() * TAU
		var p := juego.jugador.global_position + Vector3(cos(a), 0, sin(a)) * _azar.randf_range(90.0, 170.0)
		_posar(p)


static func _ave(color: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pon := func(p: Array, c: Color) -> void:
		st.set_color(c.srgb_to_linear())
		st.set_normal(Vector3.UP)
		for v: Vector3 in p:
			st.add_vertex(v)
	pon.call([Vector3(0, 0.03, -0.24), Vector3(0.05, 0.02, 0), Vector3(-0.05, 0.02, 0)], color)
	pon.call([Vector3(0.05, 0.02, 0), Vector3(0, 0.03, 0.26), Vector3(-0.05, 0.02, 0)], color.darkened(0.2))
	pon.call([Vector3(0, 0.10, 0), Vector3(0.05, 0.02, 0.10), Vector3(0, 0.02, -0.20)], color.lightened(0.1))
	pon.call([Vector3(0, 0.10, 0), Vector3(-0.05, 0.02, 0.10), Vector3(0, 0.02, -0.20)], color.lightened(0.06))
	for l: float in [-1.0, 1.0]:
		pon.call([Vector3(l * 0.03, 0.04, -0.10), Vector3(l * 0.46, 0.10, 0.02), Vector3(l * 0.03, 0.04, 0.10)], color.darkened(0.1))
	var malla := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	malla.surface_set_material(0, m)
	return malla


# --- De cuatro patas ----------------------------------------------------------------

static func _bestia(nodo: Node3D, piel: Material, oscuro: Material, largo: float, alto: float, grueso: float, cuello: Vector3, cabeza: Vector3) -> Molde:
	var m := Molde.new()
	var eje := Basis(Vector3.RIGHT, PI * 0.5)
	m.poner(Molde.tubo([[-largo * 0.5, grueso * 0.55, grueso * 0.6], [-largo * 0.36, grueso, grueso * 1.05], [largo * 0.25, grueso * 0.95, grueso], [largo * 0.5, grueso * 0.6, grueso * 0.7]], 2.2, 14), piel, Transform3D(eje, Vector3(0, alto, 0)))
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.36, 0.36]:
			var pata := Molde.barra(Vector3(x * grueso, alto - grueso * 0.4, z * largo), Vector3(x * grueso, 0.0, z * largo + 0.02), grueso * 0.30, grueso * 0.16, 7)
			m.poner(pata[0], oscuro, pata[1])
	var c := Molde.barra(Vector3(0, alto + grueso * 0.3, -largo * 0.42), Vector3(0, alto + grueso * 0.3, -largo * 0.42) + cuello, grueso * 0.55, grueso * 0.40, 9)
	m.poner(c[0], piel, c[1])
	var punta := Vector3(0, alto + grueso * 0.3, -largo * 0.42) + cuello
	m.poner(Molde.tubo([[-cabeza.z * 0.5, cabeza.x * 0.5, cabeza.y * 0.45], [0.0, cabeza.x, cabeza.y], [cabeza.z * 0.5, cabeza.x * 0.7, cabeza.y * 0.7]], 2.2, 12), piel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.35), punta + Vector3(0, 0, -cabeza.z * 0.25)))
	nodo.set_meta(&"punta", punta)
	return m


static func _cabra(nodo: Node3D, i: int) -> void:
	var piel := Colores.tela([Color("8b7a64"), Color("4a3d33"), Color("c9bfae"), Color("6e5b47")][i % 4], 1.6)
	var oscuro := Colores.liso(Color("332a24"), 0.9)
	var m := _bestia(nodo, piel, oscuro, 0.95, 0.60, 0.17, Vector3(0, 0.26, -0.20), Vector3(0.075, 0.085, 0.26))
	var p: Vector3 = nodo.get_meta(&"punta")
	for l: float in [-1.0, 1.0]:
		var c1 := Molde.barra(p + Vector3(l * 0.04, 0.06, 0.02), p + Vector3(l * 0.08, 0.24, 0.08), 0.018, 0.013, 6)
		var c2 := Molde.barra(p + Vector3(l * 0.08, 0.24, 0.08), p + Vector3(l * 0.12, 0.27, 0.22), 0.013, 0.004, 6)
		m.poner(c1[0], oscuro, c1[1])
		m.poner(c2[0], oscuro, c2[1])
	m.en(nodo)


static func _capibara(nodo: Node3D) -> void:
	var m := _bestia(nodo, Colores.tela(Color("7a5a3a"), 1.6), Colores.liso(Color("4a3625"), 0.9), 0.95, 0.40, 0.22, Vector3(0, 0.10, -0.16), Vector3(0.10, 0.12, 0.30))
	m.en(nodo)


static func _perro(nodo: Node3D) -> void:
	var m := _bestia(nodo, Colores.tela(Color("9a7d55"), 1.6), Colores.liso(Color("6b5539"), 0.9), 0.72, 0.46, 0.12, Vector3(0, 0.17, -0.14), Vector3(0.06, 0.07, 0.22))
	var p: Vector3 = nodo.get_meta(&"punta")
	for l: float in [-1.0, 1.0]:
		var o := Molde.barra(p + Vector3(l * 0.04, 0.05, 0.04), p + Vector3(l * 0.055, 0.14, 0.05), 0.022, 0.006, 5)
		m.poner(o[0], Colores.liso(Color("4d3b28"), 0.9), o[1])
	var cola := Molde.barra(Vector3(0, 0.50, 0.34), Vector3(0, 0.72, 0.50), 0.022, 0.008, 6)
	m.poner(cola[0], Colores.liso(Color("6b5539"), 0.9), cola[1])
	m.en(nodo)


## El rebaño aparece lejos, donde no lo estás mirando.
func _llevar_cabras() -> void:
	var yo := juego.jugador.global_position
	var centro := yo
	for intento in 20:
		var a := _azar.randf() * TAU
		centro = yo + Vector3(cos(a), 0, sin(a)) * _azar.randf_range(80.0, 150.0)
		if juego.mundo.selva == null:
			centro.x = clampf(centro.x, -500, 500)
		elif absf(centro.x - Selva.rio(centro.z)) < Selva.ANCHO + 4.0:
			continue
		if not juego.jugador.camara_activa().is_position_in_frustum(_suelo(centro)):
			break
	for c in cabras:
		var n: Node3D = c.nodo
		n.position = _suelo(centro + Vector3(_azar.randfn(0.0, 6.0), 0, _azar.randfn(0.0, 6.0)))
		n.rotation.y = _azar.randf() * TAU
		c.estado = &"quieta"


func espantar_cabras(de: Vector3) -> void:
	for c in cabras:
		var n: Node3D = c.nodo
		var lejos := n.position - de
		lejos.y = 0.0
		c.meta = n.position + lejos.normalized().rotated(Vector3.UP, _azar.randf_range(-0.5, 0.5)) * _azar.randf_range(50.0, 90.0)
		c.estado = &"huye"
		c.rapidez = _azar.randf_range(7.0, 9.0)
		c.reloj = 14.0
	if juego.mundo.selva == null:
		juego.sonar(&"balido", -10.0 - cabras[0].nodo.position.distance_to(de) / 12.0, _azar.randf_range(0.9, 1.1))


func _pastar(delta: float) -> void:
	for c in cabras:
		var n: Node3D = c.nodo
		c.reloj -= delta
		if c.estado == &"quieta":
			if c.reloj <= 0.0:
				c.estado = &"anda"
				c.meta = n.position + Vector3(_azar.randf_range(-9, 9), 0, _azar.randf_range(-9, 9))
				c.rapidez = 0.8
				c.reloj = 9.0
			continue
		var falta := Vector2(c.meta.x - n.position.x, c.meta.z - n.position.z)
		if falta.length() < 0.6 or c.reloj <= 0.0:
			c.estado = &"quieta"
			c.reloj = _azar.randf_range(3.0, 9.0)
			continue
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-falta.x, -falta.y), 1.0 - exp(-5.0 * delta))
		var frente := -n.global_basis.z
		var p := n.position + Vector3(frente.x, 0, frente.z).normalized() * (c.rapidez as float) * delta
		p = _suelo(p)
		p.y += absf(sin(juego.clima.tiempo * (c.rapidez as float) * 1.6 + n.get_index())) * 0.03 * minf(c.rapidez, 3.0)
		n.position = p


# --- Todo junto ------------------------------------------------------------------------

## Un disparo o una explosión: se van los que lo oigan.
func ruido_fuerte(lugar: Vector3, radio: float) -> void:
	if _nido.distance_to(lugar) < radio:
		espantar_aves(false)
	if not cabras.is_empty() and (cabras[0].nodo as Node3D).position.distance_to(lugar) < radio:
		espantar_cabras(lugar)


func avanzar(delta: float) -> void:
	var yo := juego.jugador.global_position
	_volar(delta)
	_pastar(delta)
	_reloj -= delta
	if _reloj > 0.0:
		return
	_reloj = 0.4
	var ruido := juego.vida.alcance_ruido()
	if _posadas and _nido.distance_to(yo) < clampf(ruido * 0.9, 9.0, 50.0):
		espantar_aves(true)
	elif _posadas and _nido.distance_to(yo) > RADIO:
		_posar(yo + Vector3(_azar.randf_range(-80, 80), 0, _azar.randf_range(-150, -90)))
	var cerca: float = (cabras[0].nodo as Node3D).position.distance_to(yo)
	if cerca > RADIO:
		_llevar_cabras()
	elif cerca < clampf(ruido, 8.0, 45.0) and cabras[0].estado != &"huye":
		espantar_cabras(yo)
	if not perro.is_empty():
		_ladrar(yo, ruido)
	_insectos(yo)


## Ladra si te acercas sin cuidado, y los de la aldea miran hacia ahí.
func _ladrar(yo: Vector3, ruido: float) -> void:
	var n: Node3D = perro.nodo
	var d := n.position.distance_to(yo)
	perro.reloj -= 0.4
	if d < 60.0:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(n.position.x - yo.x, n.position.z - yo.z), 0.5)
	if d < 45.0 and perro.reloj <= 0.0 and (d < 9.0 or ruido > d * 0.55):
		perro.reloj = 3.2
		juego.sonar(&"ladrido", -5.0 - d / 5.0, _azar.randf_range(0.92, 1.05))
		for g in juego.patrullas.guardias:
			if g.en_pie and g.global_position.distance_to(n.position) < 85.0:
				g.oir_tiro(yo, 14.0, 52.0)
		juego.hud.avisar("El perro te sintió", Hud.AMBAR, 2.5)


## Moscas sobre el cuerpo más cercano y mosquitos junto al agua. Al anochecer suenan los grillos.
func _insectos(yo: Vector3) -> void:
	var cuerpo := Vector3.INF
	for g in juego.patrullas.guardias:
		if not g.en_pie and g.a_bordo == null and g.global_position.distance_to(yo) < minf(35.0, cuerpo.distance_to(yo)):
			cuerpo = g.global_position
	_moscas.emitting = cuerpo != Vector3.INF
	if cuerpo != Vector3.INF:
		_moscas.position = cuerpo + Vector3(0, 0.45, 0)
	var agua := juego.hay_agua_cerca()
	_mosquitos.emitting = agua
	if agua:
		_mosquitos.position = yo + Vector3(0, 1.3, 0) - Basis(Vector3.UP, juego.jugador.guinada).z * 2.5
	var d := 60.0 if cuerpo == Vector3.INF else cuerpo.distance_to(yo)
	_zumbido.volume_db = lerpf(_zumbido.volume_db, -14.0 - d * 1.3 if d < 25.0 else -60.0, 0.4)
	var suena := juego.mundo.selva != null or juego.campana.es_noche()
	_fondo.volume_db = lerpf(_fondo.volume_db, ((-19.0 if juego._bosque == null else -26.0) if juego.mundo.selva != null else -27.0) if suena and juego.clima.agua() < 1.5 else -60.0, 0.2)
