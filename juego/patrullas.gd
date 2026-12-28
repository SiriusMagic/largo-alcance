class_name Patrullas
extends Node3D
## Los guardias del valle: dónde están, qué oyen y qué pasa cuando te descubren.

const OIDO_TIRO := 620.0         ## metros a los que se oye el rifle con silenciador, sin lluvia
const OIDO_HELICOPTERO := 1100.0
const OIDO_IMPACTO := 45.0       ## metros a los que alarma una bala que pega

var guardias: Array[Guardia] = []
var principal: Principal
var jefe: Guardia                ## el objetivo de la salida de noche


func desplegar(juego: Principal) -> void:
	var aldea := Vector2(-190, 120)
	var rutas: Array[PackedVector2Array] = []
	# Tres dan vueltas a la aldea, dos recorren el camino y uno vigila más al norte
	for i in 3:
		var vuelta := PackedVector2Array()
		for k in 6:
			var a := TAU * (k / 6.0 + i / 3.0) * (1.0 if i != 1 else -1.0)
			vuelta.append(aldea + Vector2(cos(a) * (96 + i * 14), sin(a) * (118 + i * 12)))
		rutas.append(vuelta)
	for i in 2:
		var tramo := PackedVector2Array()
		for z: float in [600.0, 520.0, 440.0, 360.0, 440.0, 520.0]:
			tramo.append(Vector2(Mundo.camino(z) + 9.0 + i * 5.0, z + i * 7.0))
		rutas.append(tramo)
	rutas.append(PackedVector2Array([Vector2(95, -330), Vector2(120, -400), Vector2(70, -430)]))
	var con_jefe := campana_de(juego) == &"infiltrar"
	if con_jefe:
		# Deja libre el punto de tiro: los del camino van más al sur, por donde llegas
		rutas[3] = _tramo_del_camino(1760.0, 2050.0, 11.0)
		rutas[4] = _tramo_del_camino(2620.0, 2860.0, -13.0)
		var c := Operaciones.JEFE
		rutas.append(PackedVector2Array([c, c + Vector2(4.5, 1.5), c + Vector2(1.0, 4.0)]))
		for k in 3:
			var vuelta := PackedVector2Array()
			for q in 5:
				var a := TAU * (q / 5.0 + k / 3.0) * (1.0 if k != 1 else -1.0)
				vuelta.append(c + Vector2(cos(a), sin(a)) * (20.0 + k * 9.0))
			rutas.append(vuelta)
		rutas.append(_tramo_del_camino(-700.0, -420.0, 10.0))
	for i in rutas.size():
		var g := Guardia.new()
		g.mundo = juego.mundo
		g.jugador = juego.jugador
		g.companeros = guardias
		g.preparar(rutas[i], 31 + i)
		g.placa = i in [1, 4, 8]
		if con_jefe and i == 6:
			jefe = g
			g.es_jefe = true
		guardias.append(g)
		add_child(g)
		g.vio.connect(func(_g: Guardia) -> void:
			juego.descubierto = true
			juego.hud.avisar("¡Te descubrieron!", Hud.LED, 3.0)
			juego.sonar(&"alerta", -9.0))
		g.tiro.connect(_al_disparar)
		g.cayo.connect(func(caido: Guardia) -> void: _al_caer(caido))


static func campana_de(juego: Principal) -> StringName:
	return juego.campana.operacion


static func _tramo_del_camino(desde: float, hasta: float, corrido: float) -> PackedVector2Array:
	var tramo := PackedVector2Array()
	for t: float in [0.0, 0.33, 0.66, 1.0, 0.66, 0.33]:
		var z := lerpf(desde, hasta, t)
		tramo.append(Vector2(Mundo.camino(z) + corrido, z))
	return tramo


func retirar() -> void:
	jefe = null
	for g in guardias:
		g.queue_free()
	guardias.clear()


func en_pie() -> int:
	return guardias.filter(func(g: Guardia) -> bool: return g.en_pie).size()


## Los que caminan a menos de 45 m: el auricular los deja oír.
func pasos_cerca() -> Array[Vector3]:
	var lista: Array[Vector3] = []
	for g in guardias:
		if g.en_pie and g.moviendose and g.global_position.distance_to(principal.jugador.global_position) < 45.0:
			lista.append(g.global_position)
	return lista


## El que más cerca está de encontrarte.
func peor() -> Guardia:
	var mejor: Guardia = null
	for g in guardias:
		if g.en_pie and (mejor == null or g.sospecha > mejor.sospecha):
			mejor = g
	return mejor


func avanzar(delta: float) -> void:
	var tapa := 1.0 if principal.clima.lluvia != Clima.Lluvia.NADA else 0.0
	var oido := principal.vida.alcance_ruido()
	for g in guardias:
		g.avanzar(delta, oido, tapa)


## Tu tiro: quien esté cerca lo oye y calcula mal de dónde vino, peor cuanto más lejos.
## `fuerte` 1 es el rifle con silenciador.
func se_oyo_un_tiro(lugar: Vector3, trazadora := false, fuerte := 1.0) -> void:
	var radio := OIDO_TIRO * fuerte * (0.75 if principal.clima.lluvia != Clima.Lluvia.NADA else 1.0)
	for g in guardias:
		var d := g.global_position.distance_to(lugar)
		if d < radio:
			g.oir_tiro(lugar, d * (0.03 if trazadora else 0.12), lerpf(92.0, 45.0, d / radio))


## El helicóptero no se puede esconder: los que lo oyen corren hacia donde baja. Devuelve cuántos van.
func oyeron_el_helicoptero(lugar: Vector3) -> int:
	var radio := OIDO_HELICOPTERO * (0.75 if principal.clima.lluvia != Clima.Lluvia.NADA else 1.0)
	var van := 0
	for g in guardias:
		if g.en_pie and not g.es_jefe and g.global_position.distance_to(lugar) < radio:
			g.acudir(lugar)
			van += 1
	return van


## Una bala que pega cerca los pone a cubierto, mirando más o menos hacia ti.
func pego_una_bala(punto: Vector3, desde: Vector3) -> void:
	for g in guardias:
		if g.global_position.distance_to(punto) < OIDO_IMPACTO:
			g.oir_tiro(desde, desde.distance_to(punto) * 0.18, 80.0)


func _al_caer(caido: Guardia) -> void:
	for g in guardias:
		if g.en_pie and g.global_position.distance_to(caido.global_position) < 60.0 and g.hay_linea(caido.global_position + Vector3(0, 0.8, 0)):
			g.oir_tiro(principal.jugador.global_position, 60.0, 85.0)


func _al_disparar(g: Guardia, dano: float) -> void:
	var d := g.global_position.distance_to(principal.jugador.global_position)
	# La bala llega antes que el estampido
	get_tree().create_timer(d / 700.0, false).timeout.connect(func() -> void: principal.recibir_tiro(g, dano))
	get_tree().create_timer(d / Principal.SONIDO, false).timeout.connect(func() -> void: principal.sonar(&"disparo", -10.0 - d / 22.0, 1.35))
