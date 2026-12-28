class_name Bala
extends MeshInstance3D
## Una bala en vuelo. Avanza con Balistica y revisa el choque en cada paso (unos 4 m).

signal choco(bala: Bala, punto: Vector3, normal: Vector3, contra: Object)
signal se_perdio(bala: Bala)

var velocidad := Vector3.ZERO
var tiempo := 0.0
var origen := Vector3.ZERO
var ritmo := 1.0                 ## la cámara que la sigue puede frenar su reloj. El vuelo es el mismo
var _cerca: Node3D
var _sobrante := 0.0
var _consulta := PhysicsRayQueryParameters3D.new()


func disparar(desde: Vector3, vel: Vector3) -> void:
	origen = desde
	global_position = desde
	velocidad = vel


func _ready() -> void:
	_hacer_punto()


func _hacer_punto() -> void:
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 8
	esfera.rings = 4
	mesh = esfera
	material_override = Colores.mate(Color("fff3b0"), true)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Con la cámara al lado se ve la bala de verdad, ampliada: cobre, latón y su estela.
func de_cerca() -> void:
	mesh = null
	visible = true
	_cerca = Node3D.new()
	add_child(_cerca)
	var m := Molde.new()
	var acostada := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	m.poner(Molde.tubo([[-0.150, 0.030, 0.030], [-0.110, 0.043, 0.043], [0.040, 0.043, 0.043], [0.095, 0.034, 0.034], [0.150, 0.018, 0.018], [0.185, 0.003, 0.003]], 2.0, 22), Colores.liso(Color("9a6440"), 0.32, 0.55), acostada)
	for y: float in [-0.060, -0.030]:
		m.poner(Molde.tubo([[y, 0.0436, 0.0436], [y + 0.010, 0.0436, 0.0436]], 2.0, 22), Colores.liso(Color("6e4426"), 0.4, 0.4), acostada)
	m.en(_cerca)
	var estela := MeshInstance3D.new()
	var cono := CylinderMesh.new()
	cono.top_radius = 0.022
	cono.bottom_radius = 0.10
	cono.height = 3.4
	cono.cap_top = false
	cono.cap_bottom = false
	estela.mesh = cono
	estela.material_override = Colores.mate(Color(0.9, 0.95, 1.0, 0.07), true)
	estela.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, 1.85))
	estela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(estela)


func de_lejos() -> void:
	for hijo in get_children():
		hijo.queue_free()
	_cerca = null
	_hacer_punto()


func _physics_process(delta: float) -> void:
	_sobrante += delta * ritmo
	var espacio := get_world_3d().direct_space_state
	var pos := global_position
	while _sobrante >= Balistica.PASO:
		_sobrante -= Balistica.PASO
		var sig := Balistica.avanzar(pos, velocidad)
		_consulta.from = pos
		_consulta.to = sig[0]
		var golpe := espacio.intersect_ray(_consulta)
		if not golpe.is_empty():
			tiempo += Balistica.PASO * pos.distance_to(golpe.position) / pos.distance_to(sig[0])
			set_physics_process(false)
			choco.emit(self, golpe.position, golpe.normal, golpe.collider)
			queue_free()
			return
		pos = sig[0]
		velocidad = sig[1]
		tiempo += Balistica.PASO
	global_position = pos
	if tiempo > Balistica.VIDA_MAXIMA or pos.y < -100.0:
		set_physics_process(false)
		se_perdio.emit(self)
		queue_free()
		return
	if _cerca != null:
		scale = Vector3.ONE
		look_at(pos + velocidad)
		_cerca.rotation.z += delta * 26.0 * ritmo
		return
	# La estela se dibuja más grande que una bala real, para poder seguirla con la mira
	var lejos := pos.distance_to(origen)
	visible = lejos > 60.0
	scale = Vector3.ONE * (0.03 + lejos * 0.00013)
