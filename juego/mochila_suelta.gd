class_name MochilaSuelta
extends RefCounted
## Tu mochila en el suelo: se baja de un gesto, aunque esté llena, para pelear ligero, y se vuelve por ella. Lo que lleva dentro está en
## Inventario.fuera; aquí, cómo se ve, los avisos y qué pasa si te vas sin ella. Nada de lo que tiene se pierde.

const SUELTA := 0.6                       ## segundos sin disparar mientras te la quitas
const SE_LA_PONE := 1.6                   ## segundos quieto para colgártela
const ALCANZA := 2.6
const A_MANO := 5.0                       ## desde aquí también se sacan los sacos que tiene dentro
const LEJOS: Array[float] = [60.0, 250.0] ## al pasar de aquí, avisa: una vez por cada vez que la dejas
const DE_PASO := 12.0                     ## al subir al helicóptero: más cerca que esto, te la cuelgas al pasar
const PARA_VIAJAR := 40.0                 ## y para irte andando a otro vivac
const MENOS_BULTO := 0.90                 ## agachado o acostado sin ella, la espalda asoma menos

var juego: Principal
var _avisos := 0
var _confirma := -1.0                     ## segundos en que otro toque en SUBIR te deja ir sin ella
var _dijo_helicoptero := false
var _dijo_como := false


func hay() -> bool:
	return juego.inventario.fuera != null


func lejos() -> float:
	return juego.inventario.fuera.lugar.distance_to(juego.jugador.global_position) if hay() else 0.0


func al_lado() -> bool:
	return hay() and lejos() < ALCANZA


## Los kilos que te quitas, o los que te esperan.
func kilos() -> float:
	var inv := juego.inventario
	if hay():
		return inv.fuera.pieza.kilos() + (inv.fuera.panel.kilos() if inv.fuera.panel != null else 0.0)
	if inv.espaldar.objetos.is_empty():
		return 0.0
	return inv.mochila.kilos() + inv.espaldar.kilos() + (inv.panel.kilos() if _con_panel() else 0.0)


func _con_panel() -> bool:
	return juego.energia.modo == Energia.Modo.MOCHILA and not juego.inventario.panel.objetos.is_empty()


## «a 35 m, al norte»
func donde() -> String:
	var b := juego.inventario.fuera
	var d := lejos()
	return "a %s m" % Hud.miles(ceili(d)) + (", al %s" % Escuadra.rumbo_de(b.lugar - juego.jugador.global_position) if d > 8.0 else "")


# --- Bajarla y ponérsela -----------------------------------------------------------------------

func soltar() -> bool:
	var inv := juego.inventario
	var j := juego.jugador
	if juego.en_base or juego.en_escena():
		return false
	if hay():
		juego.hud.avisar("Ya tienes tu mochila en el suelo, %s" % donde(), Hud.AMBAR, 2.5)
		return false
	if inv.espaldar.objetos.is_empty():
		juego.hud.avisar("No llevas mochila", Hud.AMBAR, 2.0)
		return false
	if j.a_bordo != null:
		juego.hud.avisar("Baja primero de la camioneta", Hud.AMBAR, 2.0)
		return false
	if juego.nado.en_agua() or juego.nado.hondo > 0.45:
		juego.hud.avisar("Aquí se hundiría: suéltala en tierra", Hud.AMBAR, 2.5)
		return false
	var pesa := kilos()
	var figura := _la_que_se_ve()
	# A un lado y un poco atrás: no estorba delante del cañón. Si ahí hay una pared, a tus pies
	var hacia := Basis(Vector3.UP, j.guinada)
	var p := j.global_position + hacia * Vector3(0.62, 0, 0.30)
	var pecho := j.global_position + Vector3(0, 0.5, 0)
	if not juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pecho, p + hacia * Vector3(0.25, 0.5, 0), 1)).is_empty():
		p = j.global_position + hacia * Vector3(0, 0, 0.25)
	p.y = juego._piso_en(p)
	if absf(p.y - j.global_position.y) > 0.9:
		p = j.global_position
	inv.soltar_mochila(p, _con_panel())
	_poner_en_el_suelo(figura, j.guinada)
	_avisos = 0
	_dijo_helicoptero = false
	juego._cambio = maxf(juego._cambio, SUELTA)
	juego.vida.ruido = maxf(juego.vida.ruido, 0.22)
	juego.sonar(&"pano", -8.0, 0.75)
	juego.sonar(&"roce", -12.0, 0.7)
	juego.vestir()
	juego.hud.avisar("Mochila en el suelo: %s kg menos. Mantén MOCHILA al lado para ponértela" % Lienzo.decimal(pesa), Colores.VERDE, 3.5)
	return true


## Te la cuelgas: un momento quieto, sin parar el juego.
func ponersela() -> bool:
	if not hay():
		return false
	if not al_lado():
		juego.hud.avisar("Tu mochila está %s" % donde(), Hud.AMBAR, 2.5)
		return false
	if not juego.inventario.espaldar.objetos.is_empty():
		juego.hud.avisar("Ya llevas otra mochila: suéltala primero en la lista de MOCHILA", Hud.AMBAR, 3.0)
		return false
	if not juego._pase.is_empty():
		return false
	juego.hud.carrera = false
	juego.pasar_cosas("Colgándote la mochila", func() -> void:
		if al_lado():
			ya()
			juego.hud.avisar("Mochila puesta: %s de %s kg" % [Lienzo.decimal(juego.inventario.kilos()), Lienzo.decimal(juego.inventario.limite())], Colores.VERDE, 2.5), SE_LA_PONE)
	return true


## Sin esperas: ya la tienes en la espalda.
func ya() -> bool:
	if not hay():
		return false
	var b := juego.inventario.fuera
	if not juego.inventario.ponerse_mochila():
		return false
	if b.nodo != null:
		b.nodo.queue_free()
	juego.sonar(&"pano", -8.0, 0.9)
	juego.vestir()
	juego.jugador.mostrar_panel(_con_panel() and juego.inventario.capa.objetos.is_empty())
	return true


# --- Irse sin ella -----------------------------------------------------------------------------

## Antes de subir al helicóptero o al bote. Falso si primero hay que avisarte: el segundo toque sí te lleva, y la trae quien va contigo.
func puede_irse() -> bool:
	if not hay() or _confirma > 0.0:
		return true
	if lejos() < DE_PASO and ya():
		juego.hud.avisar("Recogiste tu mochila al subir", Colores.VERDE, 2.5)
		return true
	_confirma = 8.0
	juego.hud.avisar("Tu mochila quedó %s. Ve por ella, o toca SUBIR otra vez y la trae %s" % [donde(), quien_la_trae()], Hud.AMBAR, 7.0)
	juego.sonar(&"alerta", -14.0, 0.8)
	return false


func quien_la_trae() -> String:
	return "tu escuadra" if is_instance_valid(juego.escuadra) and not juego.escuadra.gente.is_empty() else "la tripulación"


func confirmando() -> bool:
	return _confirma > 0.0


func avanzar(delta: float) -> void:
	_confirma -= delta
	if not hay():
		if not _dijo_como and not juego.en_base and juego.clima.tiempo > 25.0 and not juego.en_escena() and juego.inventario.carga() > 0.75 and juego.hud.aviso == "":
			_dijo_como = true
			juego.hud.avisar("Mantén MOCHILA para dejarla en el suelo y pelear ligero", Hud.LETRA, 5.0)
		return
	_dijo_como = true
	var d := lejos()
	if _avisos < LEJOS.size() and d > LEJOS[_avisos]:
		_avisos += 1
		juego.hud.avisar("Tu mochila quedó %s. Está marcada en el mapa" % donde(), Hud.AMBAR, 4.0)
	if is_instance_valid(juego.recogida) and not _dijo_helicoptero and juego.recogida.fase == Recogida.Fase.POSADO and d > DE_PASO:
		_dijo_helicoptero = true
		juego.hud.avisar("El helicóptero está en tierra y tu mochila, %s" % donde(), Hud.AMBAR, 6.0)
	if not is_instance_valid(juego.recogida):
		_dijo_helicoptero = false


# --- Lo que se ve ------------------------------------------------------------------------------

## La misma malla y la misma tela que llevabas en la espalda.
func _la_que_se_ve() -> MeshInstance3D:
	return _copia(juego.jugador._figura.soldado)


static func _copia(s: Soldado) -> MeshInstance3D:
	if s == null or not s.piezas.has(&"mochila"):
		return null
	var de: MeshInstance3D = s.piezas[&"mochila"]
	var copia := MeshInstance3D.new()
	copia.mesh = de.mesh
	for k in de.mesh.get_surface_count():
		copia.set_surface_override_material(k, de.get_surface_override_material(k))
	return copia


func _poner_en_el_suelo(figura: MeshInstance3D, rumbo: float) -> void:
	var b := juego.inventario.fuera
	b.nodo = Node3D.new()
	juego.add_child(b.nodo)
	b.nodo.position = b.lugar
	b.nodo.rotation.y = rumbo
	var alto := 0.50
	var hondo := 0.12
	var echada := Node3D.new()
	b.nodo.add_child(echada)
	if figura != null:
		var caja := figura.mesh.get_aabb()
		figura.position = -Vector3(caja.get_center().x, caja.position.y, caja.get_center().z)
		echada.add_child(figura)
		alto = caja.size.y
		# Dónde termina el bulto a la altura de la tapa, sin contar los tirantes
		hondo = 0.0
		for k in figura.mesh.get_surface_count():
			for v: Vector3 in figura.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
				if absf(v.x - caja.get_center().x) < 0.10 and v.y > caja.position.y + alto * 0.45 and v.y < caja.position.y + alto * 0.75:
					hondo = maxf(hondo, v.z - caja.get_center().z)
	else:
		Maquetas.armar(b.pieza.id, false, echada)
		echada.scale = Vector3.ONE * 0.24
		echada.position.y = 0.28
	# Apoyada en su base y algo ladeada, como queda al soltarla
	echada.rotation = Vector3(-0.12, 0.0, 0.06)
	echada.position.y -= 0.05
	if b.panel != null:
		var tapa := Node3D.new()
		(echada if figura != null else b.nodo).add_child(tapa)
		Maquetas.armar(b.panel.id, false, tapa)
		tapa.scale = Vector3.ONE * 0.15
		tapa.position = Vector3(0, alto * 0.60, hondo + 0.025)
		tapa.rotation = Vector3(-0.08, 0, 0)


## Después de seguir una partida guardada.
func volver_a_poner(d: Dictionary) -> void:
	# La figura de la espalda ya se hizo sin mochila: se arma una con ella para copiarla
	if juego.inventario.mochila_de_datos(d) == null:
		return
	var t := juego.traje()
	t[&"mochila"] = juego.inventario.fuera.pieza.id
	var o := Operador.new()
	o.rehacer(t)
	var figura := _copia(o.soldado)
	o.free()
	_poner_en_el_suelo(figura, 0.6)
