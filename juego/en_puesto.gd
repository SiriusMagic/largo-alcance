class_name EnPuesto
extends Encargo
## Misiones que empiezan ya en el puesto: tú detrás del boquete de una ruina y tu observador al lado, con el telescopio.
## No hay helicóptero de llegada ni escuadra.

static var semilla := 0                   ## para las pruebas: siempre la misma partida. En 0, al azar

var ruina: Ruina
var tronera: Ruina.Tronera
var observador := Telescopista.new()
var _azar := RandomNumberGenerator.new()


## Lo que dice la hoja MISIÓN FALLIDA: [qué pasó, qué hacer]. Vacío: es que te abatieron.
func por_que_fallo() -> Array:
	return []


## Tú detrás del boquete de la ruina de ese sitio y el observador a tu derecha. `alza`: cuánto quedan los ojos sobre la repisa.
func ocupar(sitio: Vector2, alza := Cobijo.ALZA) -> void:
	if semilla == 0:
		_azar.randomize()
	else:
		_azar.seed = semilla
	for r in juego.mundo.ruinas:
		if ruina == null or Vector2(r.position.x, r.position.z).distance_to(sitio) < Vector2(ruina.position.x, ruina.position.z).distance_to(sitio):
			ruina = r
	tronera = ruina.troneras[0]
	tronera.alza = alza
	var j := juego.jugador
	j.global_position = desde_el_boquete(-0.18, 1.42)
	j.velocity = Vector3.ZERO
	j.postura = Jugador.Postura.DE_PIE
	_inicio_mira()
	juego._inicio = j.position
	observador.juego = juego
	observador.repisa = tronera.repisa
	add_child(observador)
	observador.global_position = desde_el_boquete(0.74, 0.98)
	observador.global_rotation.y = atan2(-tronera.sale.x, -tronera.sale.y)
	observador._rumbo = observador.global_rotation.y


## Un punto del cuarto: `lado` metros a la derecha del centro del boquete y `hondo` hacia adentro.
func desde_el_boquete(lado: float, hondo: float) -> Vector3:
	var derecha := Vector2(-tronera.sale.y, tronera.sale.x)
	var p := Vector2(tronera.centro.x, tronera.centro.z) - tronera.sale * hondo + derecha * lado
	return Vector3(p.x, tronera.centro.y, p.y)


func _inicio_mira() -> void:
	var o := Operaciones.objetivo(juego.campana.operacion)
	juego.jugador.mirar_a(Vector3(o.x, juego.mundo.altura(o.x, o.y) + 1.2, o.y))


func _ojo_del_puesto() -> Vector3:
	return desde_el_boquete(-0.18, 1.45) + Vector3(0, tronera.repisa + tronera.alza, 0)


func _se_ve(de: Vector3, q: Vector2) -> bool:
	return juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, Vector3(q.x, juego.mundo.altura(q.x, q.y) + 1.1, q.y), 1)).is_empty()


## Lo dice el observador, por la radio de siempre.
func decir(texto: String, urgente := false) -> bool:
	if juego.hud.hablar("Observador", texto, Escuadra.VOZ[&"observador"], urgente):
		juego.voces.decir(&"observador", juego.hud.voz_texto, urgente, observador)
		return true
	return false


## Cuánto viento hay y de qué lado entra, visto desde el puesto.
func viento() -> String:
	var aire := juego.clima.viento()
	var derecha := Vector3(-tronera.sale.y, 0, tronera.sale.x)
	var lado := aire.dot(derecha)
	if aire.length() < 1.0:
		return "Sin viento"
	if absf(lado) < 0.8:
		return "Viento de frente" if aire.dot(Vector3(tronera.sale.x, 0, tronera.sale.y)) < 0.0 else "Viento de espaldas"
	return "Viento de la %s, %s metros por segundo" % ["izquierda" if lado > 0.0 else "derecha", Hud.decimal(absf(lado))]
