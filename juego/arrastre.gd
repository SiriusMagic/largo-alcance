class_name Arrastre
extends RefCounted
## Llevar a rastras a un enemigo caído para esconderlo. Vas agachado, despacio y sin arma larga en las manos, y suena un poco.
## El cuerpo pasa por donde pasaste tú: así no atraviesa muros y sube y baja escaleras. Entre las matas, bajo techo o a oscuras tardan más en hallarlo.

const CERCA := 2.3                         ## metros para agarrarlo, a cualquier parte del cuerpo
const LARGO := 1.65                        ## de las botas a los hombros
const MANO := 0.55                         ## de los hombros a ti
const LENTO := 0.42                        ## por cuánto se camina, agachado
const RUIDO := 0.16
const SE_VE := 55.0                        ## metros a los que una patrulla ve un cuerpo a la vista
## Lo que lo esconde -> [a cuántos metros lo ven, lo que se dice al soltarlo]
const TAPA := {&"matas": [6.0, "Escondido entre las matas"], &"techo": [12.0, "Escondido bajo techo"], &"oscuro": [15.0, "Escondido en lo oscuro"], &"": [SE_VE, "Está a la vista: lo pueden encontrar"]}
## Tocar esto lo suelta primero
const SUELTAN: Array[StringName] = [&"fuego", &"fuego_izq", &"mira", &"telemetro", &"mochila", &"registrar", &"filo", &"granada", &"bengala", &"carrera", &"acostarse", &"agacharse", &"saltar", &"recargar", &"abordar", &"vehiculo", &"trato", &"atender", &"placas", &"jeringa"]

var juego: Principal
var quien: Guardia
var _rastro: PackedVector3Array = []       ## por donde pasaste, del más viejo al de ahora
var _arma := &"manos"
var _suena := 0.0
var _entra := 0.0


func _init(de: Principal) -> void:
	juego = de


func activo() -> bool:
	return quien != null


## El caído que podrías agarrar, o nadie.
func cerca() -> Guardia:
	var j := juego.jugador
	if activo() or juego.sigilo.activo() or j.con_lente() or j.a_bordo != null or not j.is_on_floor() or juego.en_escena():
		return null
	var mejor: Guardia = null
	var d := CERCA
	for g in juego.patrullas.guardias:
		if g.en_pie or g.a_bordo != null or not g.visible or g.tirado < 0.9:
			continue
		var va := juego.jugador.global_position - _centro(g)
		if absf(va.y) < 1.2 and va.length() < d:
			d = va.length()
			mejor = g
	return mejor


static func _centro(g: Guardia) -> Vector3:
	return g.global_position + g.hacia_la_cabeza() * LARGO * 0.5


func empezar() -> void:
	var g := cerca()
	if g == null:
		return
	quien = g
	var j := juego.jugador
	_arma = juego.arma
	if juego.arma != &"manos":
		juego.empunar(&"manos")
	juego.cancelar_recarga()
	juego.revisando = null
	juego.hud.carrera = false
	j.postura = Jugador.Postura.AGACHADO
	_rastro = [g.global_position, j.global_position]
	_entra = 0.0
	juego.sonar(&"pano", -14.0, 0.8)


func avanzar(delta: float) -> void:
	if not activo():
		return
	var j := juego.jugador
	if not is_instance_valid(quien) or j.a_bordo != null or j.con_lente() or juego.arma != &"manos":
		soltar(false)
		return
	j.postura = Jugador.Postura.AGACHADO
	juego.hud.carrera = false
	_entra = minf(1.0, _entra + delta / 0.5)
	var yo := j.global_position
	if yo.distance_to(_rastro[-1]) > 0.12:
		_rastro.append(yo)
	# Los hombros van detrás de ti y las botas detrás de los hombros, siempre sobre tu propio rastro
	var hombros := _en_el_rastro(MANO, yo)
	var botas := _en_el_rastro(MANO + LARGO, yo)
	var va := hombros - botas
	if Vector2(va.x, va.z).length() > 0.25:
		quien.global_position = quien.global_position.lerp(botas, 1.0 - exp(-14.0 * delta) if _entra >= 1.0 else _entra * 0.25)
		quien.global_basis = quien.global_basis.slerp(Basis.looking_at(va.normalized() * (1.0 if quien.callado else -1.0)), 1.0 - exp(-10.0 * delta)).orthonormalized()
	_llevar_bulto()
	var rapidez := Vector2(j.velocity.x, j.velocity.z).length()
	if rapidez > 0.25:
		juego.vida.ruido = maxf(juego.vida.ruido, RUIDO)
		_suena -= delta
		if _suena <= 0.0:
			_suena = randf_range(0.8, 1.2)
			juego.sonar(&"roce", -22.0, randf_range(0.6, 0.75))


## El punto del rastro a esa distancia detrás de ti. De paso olvida lo que ya quedó más atrás.
func _en_el_rastro(metros: float, yo: Vector3) -> Vector3:
	var de := yo
	for i in range(_rastro.size() - 1, -1, -1):
		var paso := de.distance_to(_rastro[i])
		if paso >= metros:
			if metros > LARGO and i > 2:
				_rastro = _rastro.slice(i - 1)
			return de.lerp(_rastro[i], metros / paso)
		metros -= paso
		de = _rastro[i]
	return _rastro[0]


## Lo que llevaba encima se revisa donde quede.
func _llevar_bulto() -> void:
	for b in juego.inventario.bultos:
		if b.quien == quien:
			b.lugar = _centro(quien)
			return


func soltar(avisa := true) -> void:
	if not activo():
		return
	if is_instance_valid(quien):
		_llevar_bulto()
		var con := que_lo_tapa(juego, _centro(quien))
		quien.se_ve_a = TAPA[con][0]
		if con != &"" and quien.hallado and not juego.patrullas.guardias.any(func(g: Guardia) -> bool: return g.en_pie and g.global_position.distance_to(quien.global_position) < 40.0):
			quien.hallado = false            # lo cambiaste de sitio: cuenta otra vez
		if avisa:
			juego.hud.avisar(TAPA[con][1], Colores.VERDE if con != &"" else Hud.AMBAR, 3.0)
	quien = null
	_rastro.clear()
	if juego.arma == &"manos" and _arma != &"manos" and juego.inventario.cargado(_arma) != null:
		juego.empunar(_arma)


## Qué esconde a un cuerpo ahí: matas, techo, lo oscuro, o nada.
static func que_lo_tapa(j: Principal, p: Vector3) -> StringName:
	if j.mundo.hay_maleza(p):
		return &"matas"
	if j.mundo.casas.any(func(c: Casa) -> bool: return c.adentro(p)) or j.mundo.bajo_ruina(p) or (j.mundo.hospital != null and j.mundo.hospital.adentro(p)):
		return &"techo"
	if j.campana.es_noche() and (j.encargo == null or j.encargo.alumbra(p) < 0.25) and (j._fogata == null or j._fogata.global_position.distance_to(p) > 14.0):
		return &"oscuro"
	return &""
