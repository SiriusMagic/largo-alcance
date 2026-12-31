class_name Vuelo
extends Node3D
## Un viaje: baja, suben cuatro y se va. Si le tiran mucho, despega con los que haya.

enum Paso { VIENE, POSADO, SE_VA, LISTO }
const LLEGA := 17.0
const AGUARDA := 64.0

var de: Protector
var paso := Paso.VIENE
var t := 0.0
var aguanta := 100.0
var heli := Helicoptero.new()
var gente: Array[Civil] = []
var subieron := 0
var _faro := OmniLight3D.new()
var _lugar := Vector3.ZERO
var _saldran := 0.0
var _tiros := 0.0
var _dicho := false

func _ready() -> void:
	_lugar = Vector3(Protector.LZ.x, de.juego.mundo.altura(Protector.LZ.x, Protector.LZ.y), Protector.LZ.y)
	add_child(heli)
	# El faro de aterrizaje: alumbra la pista, y también a los que suben
	_faro.light_color = Color(1.0, 0.93, 0.78)
	_faro.omni_range = 30.0
	_faro.omni_attenuation = 0.9
	_faro.position = Vector3(0, 5.2, -3.0)
	heli.add_child(_faro)
	_poner(0.0)

func _poner(delta: float) -> void:
	var p := _lugar
	match paso:
		Paso.VIENE:
			var k := pow(1.0 - clampf(t / LLEGA, 0.0, 1.0), 2.0)
			p += Vector3(40.0 * k, 85.0 * pow(1.0 - clampf(t / LLEGA, 0.0, 1.0), 1.6), 620.0 * k)
			heli.rotation = Vector3(0.14 * smoothstep(0.4, 0.8, t / LLEGA) * (1.0 - smoothstep(0.88, 1.0, t / LLEGA)), 0.08 * k, 0.04 * sin(t * 1.7) * k)
		Paso.POSADO:
			heli.rotation = Vector3.ZERO
		_:
			var s := maxf(0.0, t - 0.6)
			p += Vector3(-22.0 * smoothstep(1.0, 8.0, s) * s * 0.4, 3.4 * pow(s, 1.25), 1.9 * pow(maxf(0.0, s - 2.0), 2.1))
			heli.rotation = Vector3(-0.18 * smoothstep(1.4, 4.0, s), PI * smoothstep(1.2, 5.0, s), 0.18 * sin(PI * smoothstep(1.2, 5.0, s)))
	heli.position = p
	_faro.light_energy = 2.6 * clampf(1.0 - (p.y - _lugar.y) / 45.0, 0.0, 1.0)
	heli.girar(delta, de.juego.mundo.altura(p.x, p.z))
	heli.oir(de.juego.jugador.global_position, delta)

func _cambia(a: Paso) -> void:
	paso = a
	t = 0.0

func avanzar(delta: float) -> void:
	t += delta
	_poner(delta)
	_caminan(delta)
	match paso:
		Paso.VIENE:
			# Empiezan a bajar antes de que toque el suelo: son dos pisos y el patio
			_sacar(delta)
			if t >= LLEGA:
				_cambia(Paso.POSADO)
				de.juego.hud.avisar("En tierra: cubre a la gente mientras sube", Colores.VERDE, 4.0)
		Paso.POSADO:
			_sacar(delta)
			_le_tiran(delta)
			if (gente.is_empty() and subieron > 0) or t > AGUARDA or aguanta <= 0.0:
				_despega()
		Paso.SE_VA:
			if t > 13.0:
				_cambia(Paso.LISTO)

## Uno tras otro dejan el segundo piso y bajan por la escalera. Los que esperaban acostados salen a pie con un enfermero: aquí nadie se queda atrás.
func _sacar(delta: float) -> void:
	_saldran -= delta
	if _saldran > 0.0 or gente.size() + subieron >= Protector.POR_VIAJE:
		return
	var quedan := de.civiles.filter(func(c: Civil) -> bool: return c.visible)
	if quedan.is_empty():
		return
	_saldran = 1.4 if de.escolta != null else 2.2
	var adentro: Civil = quedan.back()
	de.civiles.erase(adentro)
	adentro.visible = false
	var c := Civil.new()
	c.mundo = de.juego.mundo
	c.variante = adentro.variante
	c.nino = adentro.nino
	c.rapidez = 3.6 if de.escolta != null and de.escolta.rol == &"medico_campo" else (3.1 if de.escolta != null else 2.7)
	c.position = de.hospital.al_pasillo(adentro.position)
	add_child(c)
	gente.append(c)
	adentro.queue_free()


func _caminan(delta: float) -> void:
	for c: Civil in gente.duplicate():
		var en_la_pista := Vector2(c.global_position.x - _lugar.x, c.global_position.z - _lugar.z).length()
		if paso == Paso.SE_VA:
			# No alcanzó a subir: vuelve adentro y sale en el próximo
			gente.erase(c)
			_regresa(c)
			continue
		# Sin helicóptero en tierra esperan junto a la puerta, bajo techo
		var espera := paso == Paso.VIENE and t < LLEGA - 7.0
		c.a_donde = de.hospital.to_global(Vector3(-0.6 + 0.4 * (c.variante % 4), 0, 4.6)) if espera and de.hospital.adentro(c.global_position) else _lugar + Vector3(2.6 if c.variante % 2 == 0 else -2.6, 0, -0.6)
		c.avanzar(delta)
		if paso == Paso.POSADO and en_la_pista < 4.2:
			gente.erase(c)
			c.queue_free()
			subieron += 1
			de.salvados += 1


func _regresa(c: Civil) -> void:
	var otro := Civil.new()
	otro.mundo = de.juego.mundo
	otro.variante = c.variante
	otro.nino = c.nino
	otro.de_lejos = true
	otro.position = de.hospital.to_global(Vector3(randf_range(-4, 4), Hospital.PISOS[Hospital.DE_LA_GENTE], 1.0))
	de.add_child(otro)
	de.civiles.append(otro)
	c.queue_free()


func _le_tiran(delta: float) -> void:
	_tiros -= delta
	if _tiros > 0.0:
		return
	_tiros = 1.0
	var tiran := de.juego.patrullas.tiran_al_helicoptero(heli.global_position + Vector3(0, 2.4, 0))
	if tiran.is_empty():
		return
	aguanta -= 2.6 * tiran.size()
	de.juego.sonar(&"disparo", -10.0 - tiran[0].global_position.distance_to(de.juego.jugador.global_position) / 22.0, 1.35)
	if not _dicho:
		_dicho = true
		de.juego.hud.avisar("Le tiran al helicóptero: cubre la pista", Hud.LED, 4.0)

func _despega() -> void:
	_cambia(Paso.SE_VA)
	if aguanta <= 0.0:
		de.juego.charlie_bravo("Mucho fuego en la pista: despega con %d a bordo" % subieron)
	else:
		de.juego.charlie_bravo("%s a bordo. Despega" % ("Uno" if subieron == 1 else "%d" % subieron))
