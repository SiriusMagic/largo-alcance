class_name Dormidos
extends Node3D
## Los enemigos que están lejos no son un guardia completo: son una ficha con su sitio, su ronda y nada más. No miran, no oyen, no
## chocan y no tienen figura; avanzan por su ronda unas veces por segundo y se dibujan todos juntos, en una sola llamada.
## Despiertan al acercarte, al entrar en tu mira, en el telémetro o en la cámara del dron, y si oyen un tiro o el helicóptero.
## Al alejarte vuelven a dormir. El guardia que ya existió no se borra: conserva su salud, su ánimo y lo que sabía.

const DESPIERTA := 420.0                  ## metros
const DUERME := 480.0                     ## algo más, para que no parpadee en el borde
const POR_LA_MIRA := 2000.0
const TRAS := 11.0                        ## segundos fuera de vista antes de dormir
const TOPE: Array[int] = [22, 26, 32, 40] ## despiertos a la vez, según la calidad
const DE_MAS := 6                         ## y estos más, solo para los que tienes en la mira: dormido, la bala lo atraviesa
const POR_CUADRO := 2                     ## cuántos despiertan en un mismo cuadro
const ANDA := 1.35
const TURNOS := 24                        ## en cuántos cuadros da la vuelta a la lista


class Ficha:
	var ruta: PackedVector2Array
	var semilla := 0
	var rol := &"fusilero"
	var placa := false
	var sitio := &""                        ## de qué puesto es
	var tramo := 0
	var espera := 0.0
	var p := Vector3.ZERO
	var rumbo := 0.0
	var debe := 0.0
	var guardia: Guardia                    ## si ya despertó alguna vez
	var despierto := false
	var caido := false                      ## ya estaba abatido cuando seguiste desde lo guardado
	var visto := -99.0                      ## la última vez que lo tuviste a la vista
	var oyo := Vector3.INF                  ## lo que oyó dormido: se entera al despertar


var patrullas: Patrullas
var fichas: Array[Ficha] = []
var todos_despiertos := false             ## para medir
var veces := 0                            ## cuántas veces despertó alguien
var _t := 0.0
var _turno := 0
var _reloj := 0.0
var _dibujo := MultiMeshInstance3D.new()
var _camara: Camera3D
var _campo := 1.0


func _ready() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = _figurita()
	multi.instance_count = 0
	_dibujo.multimesh = multi
	_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dibujo.custom_aabb = AABB(Vector3(-1400, -50, -1400), Vector3(2800, 500, 2800))
	add_child(_dibujo)


func poner(ruta: PackedVector2Array, semilla: int, sitio: StringName, rol: StringName, placa: bool) -> Ficha:
	var f := Ficha.new()
	f.ruta = ruta
	f.semilla = semilla
	f.sitio = sitio
	f.rol = rol
	f.placa = placa
	f.tramo = semilla % ruta.size()
	f.p = Vector3(ruta[f.tramo].x, 0, ruta[f.tramo].y)
	f.p.y = patrullas.principal.mundo.altura(f.p.x, f.p.z)
	f.tramo = (f.tramo + 1) % ruta.size()
	fichas.append(f)
	return f


# --- Cada cuadro ----------------------------------------------------------------------------------------

func avanzar(delta: float) -> void:
	_t += delta
	var juego := patrullas.principal
	var yo := juego.jugador.global_position
	_camara = juego.jugador.camara_activa()
	var con_lente := juego.jugador.con_lente() or juego.por_el_dron()
	_campo = juego.jugador.campo() if juego.jugador.con_lente() else deg_to_rad(_camara.fov)
	# Los dormidos caminan por turnos
	_turno = (_turno + 1) % TURNOS
	for i in fichas.size():
		var f := fichas[i]
		if f.despierto:
			continue
		f.debe += delta
		if i % TURNOS == _turno:
			_andar(f, f.debe)
			f.debe = 0.0
	_reloj -= delta
	if _reloj <= 0.0 or con_lente:
		_despertar_a_quien_toque(yo, con_lente)
	if _reloj <= 0.0:
		_reloj = 0.2
		_dormir_a_quien_toque(yo, con_lente)
		_dibujar()


## Su ronda, pisando el terreno de verdad.
func _andar(f: Ficha, delta: float) -> void:
	while delta > 0.0:
		if f.espera > 0.0:
			var para := minf(f.espera, delta)
			f.espera -= para
			delta -= para
			continue
		var meta := f.ruta[f.tramo]
		var va := meta - Vector2(f.p.x, f.p.z)
		var falta := va.length()
		var paso := minf(falta, ANDA * delta)
		if falta > 0.01:
			va /= falta
			f.p.x += va.x * paso
			f.p.z += va.y * paso
			f.rumbo = atan2(-va.x, -va.y)
		delta -= maxf(paso / ANDA, 0.001)
		if falta - paso < 0.05:
			f.tramo = (f.tramo + 1) % f.ruta.size()
			f.espera = 2.0 + 4.0 * absf(sin(f.semilla * 3.7 + f.tramo * 1.9))
	f.p.y = patrullas.principal.mundo.altura(f.p.x, f.p.z)


## Verdadero si está dentro de lo que muestra la cámara, con algo de margen.
func _a_la_vista(p: Vector3) -> bool:
	return _camara.is_position_in_frustum(p + Vector3(0, 1.0, 0))


## Dentro del lente: un cono algo más ancho que lo que se ve, para que despierten antes de entrar.
func _en_el_lente(p: Vector3) -> bool:
	var juego := patrullas.principal
	if juego.por_el_dron():
		return _a_la_vista(p)
	var d := p + Vector3(0, 1.0, 0) - juego.jugador.ojos()
	return d.length() < POR_LA_MIRA and juego.jugador.direccion().angle_to(d) < maxf(_campo * 1.15, 0.03)


## [quién, qué tan urgente]: menos es más urgente. INF, que siga dormido.
func _urge(f: Ficha, yo: Vector3, con_lente: bool) -> float:
	var d := f.p.distance_to(yo)
	if todos_despiertos:
		return d
	if con_lente and _en_el_lente(f.p):
		# Por el lente, primero el que esté más cerca de la cruz, no de ti
		var juego := patrullas.principal
		return -2000.0 + (d if juego.por_el_dron() else 1200.0 * juego.jugador.direccion().angle_to(f.p + Vector3(0, 1.0, 0) - juego.jugador.ojos()) / maxf(_campo * 1.15, 0.03))
	if f.oyo != Vector3.INF:
		return -500.0 + d
	return d if d < DESPIERTA else INF


func tope() -> int:
	return 999 if todos_despiertos else TOPE[Ajustes.nivel()]


func despiertos() -> int:
	return patrullas.guardias.filter(func(g: Guardia) -> bool: return g.en_pie and g.a_bordo == null).size()


func _despertar_a_quien_toque(yo: Vector3, con_lente: bool) -> void:
	var piden: Array = []
	for f in fichas:
		if not f.despierto and vivo(f):
			var u := _urge(f, yo, con_lente)
			if u < INF:
				piden.append([u, f])
	if piden.is_empty():
		return
	piden.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for par: Array in piden.slice(0, 40 if todos_despiertos else POR_CUADRO):
		if despiertos() >= tope() and not _hacer_sitio(par[0], yo) and ((par[0] as float) > -500.0 or despiertos() >= tope() + DE_MAS):
			return
		despertar(par[1])


## Cuando ya no caben más, duerme al que menos falta hace: el más lejano que esté tranquilo y no estés mirando.
## Si el que pide está en tu mira también vale uno inquieto que quedó muy lejos y no te ve: al despertar sigue como estaba. Sin esto, con
## muchos alarmados en otra parte, el que apuntabas seguía siendo una ficha y la bala lo atravesaba.
func _hacer_sitio(urge: float, yo: Vector3) -> bool:
	var peor: Ficha = null
	var lejos := maxf(urge + 40.0, 60.0)
	for f in fichas:
		if f.despierto and _t - f.visto > 1.0 and (_puede_dormir(f) or (urge < -500.0 and _estorba(f, yo))):
			var d := f.guardia.position.distance_to(yo)
			if d > lejos:
				lejos = d
				peor = f
	if peor == null:
		return false
	dormir(peor)
	return true


func _estorba(f: Ficha, yo: Vector3) -> bool:
	var g := f.guardia
	return g.en_pie and g.position.distance_to(yo) > 700.0 and not g.te_ve and not g.sujeto and g.a_bordo == null and patrullas.principal.arrastre.quien != g


func _puede_dormir(f: Ficha) -> bool:
	var g := f.guardia
	return g.en_pie and g.estado == Guardia.Estado.PATRULLA and g.sospecha < 5.0 and not g.te_ve and not g.sujeto and g.a_bordo == null and patrullas.principal.arrastre.quien != g


func _dormir_a_quien_toque(yo: Vector3, con_lente: bool) -> void:
	for f in fichas:
		if not f.despierto:
			continue
		f.p = f.guardia.position
		if _a_la_vista(f.p) and (con_lente or f.p.distance_to(yo) < DUERME) or (con_lente and _en_el_lente(f.p)):
			f.visto = _t
		if not todos_despiertos and f.p.distance_to(yo) > DUERME and _t - f.visto > TRAS and _puede_dormir(f):
			dormir(f)
	if despiertos() > tope():
		_hacer_sitio(0.0, yo)                  # bajaste la calidad, o una alarma despertó a muchos


# --- Despertar y dormir ---------------------------------------------------------------------------------

func despertar(f: Ficha) -> Guardia:
	veces += 1
	f.despierto = true
	f.visto = _t
	_andar(f, f.debe)
	f.debe = 0.0
	var g := f.guardia
	if g == null:
		g = patrullas._nuevo(f.ruta, f.semilla)
		g.rol = f.rol
		g.placa = f.placa
		f.guardia = g
	else:
		patrullas.guardias.append(g)
	g.position = _hueco(f)
	g.rotation.y = f.rumbo
	g._tramo = f.tramo
	g._espera = f.espera
	g.debe = 0.0
	patrullas.add_child(g)
	g.position.y = g._suelo(g.position.x, g.position.z)
	if f.oyo != Vector3.INF:
		g.oir_tiro(f.oyo, f.p.distance_to(f.oyo) * 0.12, 75.0)
		f.oyo = Vector3.INF
	return g


## Dormido atraviesa lo que haya: al despertar sale por el sitio libre más cercano de su ronda.
func _hueco(f: Ficha) -> Vector3:
	var espacio := patrullas.principal.get_world_3d().direct_space_state
	var mundo := patrullas.principal.mundo
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = 1
	for k in 25:
		var p := f.p if k == 0 else f.p + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (0.8 + 0.35 * k)
		p.y = mundo.altura(p.x, p.z)
		q.position = p + Vector3(0, 1.0, 0)
		if espacio.intersect_point(q, 1).is_empty():
			return p
	return f.p


func dormir(f: Ficha) -> void:
	var g := f.guardia
	f.despierto = false
	f.p = g.position
	f.rumbo = g.rotation.y
	f.tramo = g._tramo
	f.espera = g._espera
	patrullas.guardias.erase(g)
	# La figura es lo que pesa: se vuelve a hacer si hace falta
	for n: Node3D in [g._figura, g._fina]:
		if n != null:
			n.queue_free()
	g._figura = null
	g._fina = null
	g.pide_fina = false
	patrullas.remove_child(g)


## Un ruido despierta a los que lo oyen, los más cercanos primero. Los que no caben se enteran cuando les toque.
func oyeron(lugar: Vector3, radio: float) -> void:
	for f in fichas:
		if not f.despierto and not f.caido and f.p.distance_to(lugar) < radio:
			f.oyo = lugar


## Los de un puesto que siguen en pie, despiertos o no.
func quedan(sitio: StringName) -> int:
	return fichas.filter(func(f: Ficha) -> bool: return f.sitio == sitio and vivo(f)).size()


static func vivo(f: Ficha) -> bool:
	return not f.caido and (f.guardia == null or f.guardia.en_pie)


## Pasaron horas: los que estaban despiertos y lejos vuelven a su ronda, y todos andan por otra parte de ella.
func pasa_el_tiempo(minutos: int) -> void:
	var yo := patrullas.principal.jugador.global_position
	for f in fichas:
		if f.despierto and f.guardia.en_pie:
			var g := f.guardia
			if g.estado != Guardia.Estado.PATRULLA and g.a_bordo == null:
				g._pasar(Guardia.Estado.PATRULLA)
			g.sospecha = 0.0
			g.te_ve = false
			if _puede_dormir(f) and g.position.distance_to(yo) > 60.0:
				dormir(f)
		if not f.despierto:
			f.oyo = Vector3.INF
			_andar(f, fposmod(f.semilla * 37.0 + minutos * 13.0, 900.0))
			f.debe = 0.0


## Dónde están los que marcaste y ahora duermen: el mapa los sigue enseñando.
func marcados() -> Array[Vector3]:
	var lista: Array[Vector3] = []
	for f in fichas:
		if not f.despierto and f.guardia != null and f.guardia.en_pie and (f.guardia.marcado or f.guardia.visto):
			lista.append(f.p)
	return lista


## Al terminar la salida, los que duermen no cuelgan de nadie.
func _exit_tree() -> void:
	for f in fichas:
		if not f.despierto and is_instance_valid(f.guardia) and f.guardia.get_parent() == null:
			f.guardia.queue_free()


# --- Dibujo ---------------------------------------------------------------------------------------------

func _dibujar() -> void:
	var multi := _dibujo.multimesh
	if multi.instance_count < fichas.size():
		multi.instance_count = fichas.size()
	var n := 0
	for f in fichas:
		if not f.despierto and not f.caido and _a_la_vista(f.p):
			multi.set_instance_transform(n, Transform3D(Basis(Vector3.UP, f.rumbo), f.p))
			n += 1
	multi.visible_instance_count = n


## Una persona de 50 triángulos: de lejos mide tres o cuatro píxeles.
static func _figurita() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d: Array in [[Vector3(0.30, 0.86, 0.22), Vector3(0, 0.43, 0), "6f6650"], [Vector3(0.44, 0.66, 0.28), Vector3(0, 1.18, 0), "4d4636"], [Vector3(0.22, 0.30, 0.24), Vector3(0, 1.67, 0), "8c7b62"], [Vector3(0.06, 0.08, 0.80), Vector3(0.10, 1.16, -0.28), "1c1b1a"]]:
		var caja := BoxMesh.new()
		caja.size = d[0]
		st.set_color(Color(d[2] as String).srgb_to_linear())
		var caras := caja.get_faces()
		for i in range(0, caras.size(), 3):
			var normal := (caras[i + 2] - caras[i]).cross(caras[i + 1] - caras[i]).normalized()
			for k in 3:
				st.set_normal(normal)
				st.add_vertex(caras[i + k] + (d[1] as Vector3))
	var malla := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	malla.surface_set_material(0, m)
	return malla
