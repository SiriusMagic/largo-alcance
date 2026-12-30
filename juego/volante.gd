class_name Volante
extends Node
## Arreglar y manejar las camionetas del mapa. Cualquiera puede repararlas; con un mecánico, tú o el que va contigo, tarda la mitad.

const CERCA := 3.6                 ## metros al costado para poder tocarla
const LEJOS_AYUDA := 30.0          ## hasta dónde viene el mecánico de tu escuadra a ayudar
const SE_OYE := 190.0              ## metros a los que oyen el motor

var juego: Principal
var carros: Array[Camioneta] = []
var al_lado: Camioneta             ## la que tienes al alcance, si se puede arreglar o manejar
var lleva: Camioneta               ## la que estás manejando
var reparando: Camioneta
var _reloj := 0.0


func de_mecanico() -> bool:
	return juego.campana.personaje == &"mecanico"


## Lo que se tarda: normal; la mitad con un mecánico, y algo menos si lo eres y además te ayuda otro.
func tarda() -> float:
	var ayuda := is_instance_valid(juego.escuadra) and juego.escuadra.activo(&"mecanico") != null and juego.escuadra.activo(&"mecanico").global_position.distance_to(juego.jugador.global_position) < LEJOS_AYUDA
	return Camioneta.TARDA_REPARAR * (0.5 if de_mecanico() or ayuda else 1.0)


## Lo que dice el botón, o nada.
func ofrece() -> String:
	if lleva != null:
		return "BAJAR"
	if al_lado == null or juego.usando():
		return ""
	return "CONDUCIR" if al_lado.motor > 0.0 else "REPARAR • %d s" % roundi(tarda())


func tocar() -> void:
	if lleva != null:
		bajar()
	elif al_lado != null:
		if al_lado.motor > 0.0:
			subir(al_lado)
		else:
			_reparar(al_lado)


func _reparar(c: Camioneta) -> void:
	if not juego._uso.is_empty() or not juego._pase.is_empty():
		juego.hud.avisar("Termina lo que estás haciendo", Hud.AMBAR, 1.5)
		return
	juego._bajar_visor()
	juego.jugador.apuntando = false
	juego.hud.carrera = false
	juego.jugador.en_mano.gesto.parar()
	reparando = c
	_reloj = 0.0
	var dura := tarda()
	juego._uso = {"falta": dura, "tarda": dura, "texto": "Reparando", "hacer": func() -> void:
		reparando = null
		c.arreglar()
		juego.sonar(&"cerrojo", -6.0, 0.6)
		juego.hud.avisar("Reparada: ya puedes conducirla", Colores.VERDE, 4.0)}


func subir(c: Camioneta) -> void:
	var j := juego.jugador
	if j.con_lente():
		juego._cambiar_vista(Jugador.Vista.VALLE)
	juego.dejar_uso("")
	juego.cancelar_recarga()
	j.apuntando = false
	j.postura = Jugador.Postura.DE_PIE
	juego.hud.carrera = false
	juego.hud.soltar_todo()
	lleva = c
	c.tomar(true)
	j.subir_a(c)
	if is_instance_valid(juego.escuadra):
		for x in juego.escuadra.gente:
			x.visible = false
	juego.sonar(&"clic", -4.0, 0.7)
	juego.hud.avisar("La palanca acelera, frena y gira", Hud.LETRA, 3.5)


func bajar() -> void:
	if lleva == null:
		return
	var c := lleva
	lleva = null
	c.tomar(false)
	# Por la puerta que tenga sitio
	var espacio := c.get_world_3d().direct_space_state
	var sale := c.to_global(Vector3(0, 0, 3.4))
	for lado: float in [-1.75, 1.75]:
		var p := c.to_global(Vector3(lado, 0, -0.1))
		if espacio.intersect_ray(PhysicsRayQueryParameters3D.create(c.to_global(Vector3(signf(lado) * 0.95, 0.9, -0.1)), p + Vector3(0, 0.9, 0), 1)).is_empty():
			sale = p
			break
	juego.jugador.bajar_en(Vector3(sale.x, juego.mundo.altura(sale.x, sale.z) + 0.05, sale.z))
	if is_instance_valid(juego.escuadra):
		juego.escuadra.formar()
		for x in juego.escuadra.gente:
			x.visible = true
	juego.sonar(&"clic", -4.0, 0.6)


func avanzar(palanca: Vector2, delta: float) -> void:
	var yo := juego.jugador.global_position
	if lleva != null:
		if juego.en_escena():
			bajar()
			return
		var giro := lleva.manejar(palanca, delta, 1.25 if de_mecanico() else 1.0)
		juego.jugador.guinada = wrapf(juego.jugador.guinada + giro, -PI, PI)
		if lleva.motor <= 0.0:
			juego.hud.avisar("Motor roto: bájate y repáralo", Hud.LED, 4.0)
			bajar()
			return
		_reloj -= delta
		if _reloj <= 0.0:
			_reloj = 1.6
			_oyen(yo)
		return
	if reparando != null:
		if not juego.usando():
			reparando = null
		elif yo.distance_to(reparando.global_position) > CERCA + 1.2:
			juego.dejar_uso("Te alejaste: la reparación quedó a medias")
			reparando = null
		else:
			_reloj -= delta
			if _reloj <= 0.0:
				_reloj = randf_range(0.7, 1.5)
				juego.sonar([&"clic", &"cerrojo", &"roce"][randi() % 3], randf_range(-14.0, -8.0), randf_range(0.5, 0.9))
	al_lado = null
	for c in carros + ([juego.patrullas.camioneta] if is_instance_valid(juego.patrullas.camioneta) else []):
		if c.libre() and _al_costado(c, yo):
			al_lado = c


func _al_costado(c: Camioneta, yo: Vector3) -> bool:
	var p := c.to_local(yo)
	return absf(p.x) < 0.9 + 1.3 and absf(p.z) < 2.5 + 1.1 and absf(p.y) < 2.5


func _oyen(yo: Vector3) -> void:
	var hasta := SE_OYE * (0.45 + 0.55 * absf(lleva.rapidez) / Camioneta.MANEJA) * (0.7 if juego.clima.lluvia != Clima.Lluvia.NADA else 1.0)
	for g in juego.patrullas.guardias:
		var d := g.global_position.distance_to(yo)
		if g.en_pie and d < hasta:
			g.oir_tiro(yo, d * 0.12, 62.0)
	if juego.fauna != null:
		juego.fauna.ruido_fuerte(yo, 120.0)
