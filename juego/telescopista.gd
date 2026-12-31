class_name Telescopista
extends Node3D
## El observador en su puesto: una rodilla en tierra, con el ojo en el telescopio de trípode. Gira despacio hacia lo que sigue; si lo pierde,
## barre a los lados de donde lo vio por última vez. Solo sabe lo que de verdad alcanza a ver.

const GIRA := 0.42                       ## radianes por segundo
const BARRE := deg_to_rad(18.0)
const LARGO := 0.46

## El mismo operador de siempre, con las dos manos en el telescopio.
class DeRodillas extends Operador:
	var agarra: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]    ## izquierda y derecha, en su propio espacio

	func _manos_libres(c: Transform3D, r: Array[Transform3D]) -> void:
		for i in 2:
			_brazo(i, c, r, agarra[i], Vector3(LADOS[i] * 0.9, -1.0, 0.1))

	func ojo() -> Vector3:
		return _g[Soldado.CABEZA] * Vector3(0.032, 1.700, -0.135)


var juego: Principal
var figura := DeRodillas.new()
var mira := Vector3.INF                  ## el punto que sigue; INF: barre
var ultimo := Vector3.INF                ## donde lo vio por última vez
var repisa := 0.0                        ## a qué altura del piso apoya las patas
var _tubo := Node3D.new()
var _rumbo := 0.0
var _baja := 0.0
var _t := 0.0


func _ready() -> void:
	var t := Escuadra.traje_de(&"observador", false, false)
	t.merge({&"cabeza": &"boonie", &"rifle": &"", &"larga": &"", &"rol": &"", &"accesorio": &"sin_accesorio", &"patron": &"monte" if Selva.con_finca else &"arido"}, true)
	figura.traje = t
	figura.arma = &"manos"
	add_child(figura)
	figura.aligerar()
	add_child(_tubo)
	_armar_telescopio()
	_rumbo = global_rotation.y
	for i in 40:
		figura.animar(0.0, 0.05, 1)
	_colocar()


## Dónde queda el lente de adelante: desde ahí mira.
func lente() -> Vector3:
	return _tubo.global_transform * Vector3(0, 0, -LARGO)


func ve(punto: Vector3) -> bool:
	var de := lente()
	return de.distance_to(punto) < alcance() and not Nube.tapa(de, punto) and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, punto, 1)).is_empty()


func alcance() -> float:
	return 1300.0 * juego.clima.vista()


func seguir(punto: Vector3) -> void:
	mira = punto
	ultimo = punto


func avanzar(delta: float) -> void:
	_t += delta
	var hacia := mira if mira != Vector3.INF else ultimo
	if hacia != Vector3.INF:
		var d := hacia - _tubo.global_position
		var quiere := atan2(-d.x, -d.z)
		if mira == Vector3.INF:
			quiere += sin(_t * 0.55) * BARRE
		var falta := angle_difference(_rumbo, quiere)
		_rumbo += clampf(falta, -GIRA * delta, GIRA * delta)
		_baja = lerpf(_baja, atan2(d.y, Vector2(d.x, d.z).length()), 1.0 - exp(-2.0 * delta))
	global_rotation = Vector3(0, _rumbo, 0)
	figura.animar(0.0, delta, 1)
	_colocar()


## El telescopio va donde le queda el ojo, y las manos donde queda el telescopio.
func _colocar() -> void:
	var ojo := figura.ojo()
	_tubo.position = ojo + Vector3(0, 0.0, -0.045)
	_tubo.rotation = Vector3(_baja, 0, 0)
	figura.agarra[1] = _tubo.transform * Vector3(0.075, -0.035, -0.10)
	figura.agarra[0] = _tubo.transform * Vector3(-0.050, -0.120, -0.21)
	_patas.position = _tubo.transform * Vector3(0, -0.055, -0.20)
	var alto := maxf(0.08, _patas.position.y - repisa)
	_patas.scale = Vector3(minf(1.0, alto * 1.6), alto, minf(1.0, alto * 1.6))


var _patas := Node3D.new()

func _armar_telescopio() -> void:
	var m := Molde.new()
	var verde := Colores.liso(Color("5a5d43"), 0.7)
	var negro := Colores.liso(Color("191a1b"), 0.6)
	var al_frente := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)        # Y del molde hacia -Z
	m.poner(Molde.tubo([[0.0, 0.017, 0.017], [0.035, 0.019, 0.019], [0.040, 0.014, 0.014], [0.085, 0.015, 0.015]], 2.0, 14), negro, al_frente)
	m.poner(Molde.tubo([[0.080, 0.026, 0.026], [0.110, 0.036, 0.040], [0.200, 0.036, 0.040], [0.235, 0.028, 0.028]], 2.4, 16), verde, al_frente)
	m.poner(Molde.tubo([[0.225, 0.027, 0.027], [0.330, 0.030, 0.030], [0.380, 0.040, 0.040], [LARGO, 0.041, 0.041]], 2.0, 18), verde, al_frente)
	m.poner(Molde.tubo([[LARGO - 0.012, 0.037, 0.037], [LARGO - 0.010, 0.036, 0.036]], 2.0, 18), Colores.liso(Color("1a2430"), 0.08, 0.6), al_frente * Transform3D(Basis(), Vector3(0, 0.0125, 0)))
	m.poner(Molde.tubo([[0.15, 0.040, 0.044], [0.17, 0.040, 0.044]], 2.4, 16), negro, al_frente)
	m.poner(Molde.bloque(Vector3(0.036, 0.034, 0.060), 5.0), negro, Transform3D(Basis(), Vector3(0, -0.045, -0.20)))
	m.en(_tubo)
	add_child(_patas)
	var p := Molde.new()
	for k in 3:
		var a := TAU * k / 3.0 + PI
		var pie := Molde.barra(Vector3(0, 0, 0), Vector3(sin(a) * 0.30, -1.0, cos(a) * 0.30), 0.012, 0.009, 6)
		p.poner(pie[0], negro, pie[1])
	p.en(_patas)
