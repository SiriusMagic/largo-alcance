class_name Vainas
extends Node3D
## Los casquillos que saltan del arma: caen, dan un rebote y se quedan un rato en el suelo. Son dieciséis y se reusan.

const CUANTAS := 16
const DURA := 240.0             ## segundos que se quedan
## Tipo de bala -> largo y grueso, en metros
const MEDIDA := {&"match": Vector2(0.070, 0.0074), &"trazadora": Vector2(0.070, 0.0074), &"perforante": Vector2(0.070, 0.0074), &"c50": Vector2(0.099, 0.0100), &"c300": Vector2(0.067, 0.0065),
	&"c308": Vector2(0.051, 0.0060), &"c308p": Vector2(0.051, 0.0060), &"c308t": Vector2(0.051, 0.0060), &"ligera_p": Vector2(0.045, 0.0048), &"ligera_t": Vector2(0.045, 0.0048), &"c39": Vector2(0.039, 0.0056), &"ligera": Vector2(0.045, 0.0048), &"nueve": Vector2(0.019, 0.0050), &"cuarenta": Vector2(0.023, 0.0060),
	&"perdigon": Vector2(0.060, 0.0100), &"posta": Vector2(0.060, 0.0100)}

var juego: Principal
var _todas: Array[Dictionary] = []    ## {nodo, va, gira, piso, rebota, quieta, dura}
var _toca := 0


func _ready() -> void:
	var malla := CylinderMesh.new()
	malla.top_radius = 0.88
	malla.bottom_radius = 1.0
	malla.height = 1.0
	malla.radial_segments = 8
	malla.rings = 1
	for i in CUANTAS:
		var n := MeshInstance3D.new()
		n.mesh = malla
		n.material_override = Colores.laton()
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		n.visibility_range_end = 25.0
		add_child(n)
		_todas.append({"nodo": n, "va": Vector3.ZERO, "gira": Vector3.ZERO, "piso": 0.0, "rebota": 0, "quieta": true, "dura": 0.0})


## Sale hacia la derecha y un poco arriba.
func soltar(desde: Vector3, guinada: float, tipo: StringName) -> void:
	var v := _todas[_toca]
	_toca = (_toca + 1) % CUANTAS
	var m: Vector2 = MEDIDA.get(tipo, Vector2(0.05, 0.006))
	var n: MeshInstance3D = v.nodo
	var base := Basis(Vector3.UP, guinada)
	n.global_transform = Transform3D(base * Basis(Vector3.RIGHT, PI * 0.5), desde)
	n.scale = Vector3(m.y, m.x, m.y)
	n.visible = true
	n.material_override = Colores.laton() if not tipo in [&"perdigon", &"posta"] else Colores.liso(Color("a5432f"), 0.6)
	v.va = base * Vector3(randf_range(1.5, 2.2), randf_range(1.3, 1.9), randf_range(0.1, 0.6))
	v.gira = Vector3(randf_range(-14, 14), randf_range(-9, 9), randf_range(-14, 14))
	v.rebota = 0
	v.quieta = false
	v.dura = DURA


## Las que quedaron a menos de esos metros.
func cerca(p: Vector3, radio: float) -> int:
	var n := 0
	for v in _todas:
		if v.quieta and v.dura > 0.0 and (v.nodo as Node3D).global_position.distance_to(p) < radio:
			n += 1
	return n


func avanzar(delta: float) -> void:
	for v in _todas:
		if v.dura <= 0.0:
			continue
		var n: MeshInstance3D = v.nodo
		v.dura -= delta
		if v.dura <= 0.0:
			n.visible = false
			continue
		if v.quieta:
			continue
		v.va.y -= 9.8 * delta
		var de := n.global_position
		var a: Vector3 = de + v.va * delta
		var toca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, a + Vector3(0, -0.01, 0), 1))
		if toca.is_empty():
			n.global_position = a
			n.rotate(Vector3.RIGHT, v.gira.x * delta)
			n.rotate(Vector3.UP, v.gira.y * delta)
			if a.y < juego.mundo.altura(a.x, a.z) - 1.0:
				v.dura = 0.01
			continue
		n.global_position = toca.position + (toca.normal as Vector3) * 0.008
		if v.rebota == 0:
			juego.vaina_en_el_suelo(toca.position)
		v.rebota += 1
		if v.rebota >= 3:
			v.quieta = true
			var medida := n.scale
			n.global_basis = Basis(Quaternion(Vector3.UP, (toca.normal as Vector3).cross(Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)).normalized()))
			n.scale = medida
			continue
		v.va = (v.va as Vector3).bounce(toca.normal) * 0.34
		v.gira *= 0.5
