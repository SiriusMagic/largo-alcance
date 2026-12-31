class_name Bala
extends MeshInstance3D
## Una bala en vuelo. Avanza con Balistica y revisa el choque en cada paso (unos 4 m).

signal choco(bala: Bala, punto: Vector3, normal: Vector3, contra: Object)
signal se_perdio(bala: Bala)

var velocidad := Vector3.ZERO
var tiempo := 0.0
var arma := &""                  ## con cuál se tiró, para el cuaderno
var tipo := &"match"
var origen := Vector3.ZERO
var parte := 1.0                 ## lo que le queda de golpe después de cruzar paredes
var cruzo := 0                   ## cuántas cruzó
var muro := &""                  ## de qué era la que la paró
var _fuerza := -1.0
var _sobrante := 0.0
var _consulta := PhysicsRayQueryParameters3D.new()


func disparar(desde: Vector3, vel: Vector3) -> void:
	origen = desde
	global_position = desde
	velocidad = vel


func _ready() -> void:
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 8
	esfera.rings = 4
	mesh = esfera
	material_override = Colores.mate(Color("ff5a30") if Objeto.BALAS[tipo].has("traza") else Color("fff3b0"), true)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func _physics_process(delta: float) -> void:
	_sobrante += delta
	var espacio := get_world_3d().direct_space_state
	var pos := global_position
	while _sobrante >= Balistica.PASO:
		_sobrante -= Balistica.PASO
		var sig := Balistica.avanzar(pos, velocidad)
		_consulta.from = pos
		_consulta.to = sig[0]
		var golpe := espacio.intersect_ray(_consulta)
		if not golpe.is_empty() and not golpe.collider.has_meta(&"guardia"):
			var datos: Array = Muralla.BALAS.get(tipo, Muralla.BALAS[&"match"])
			if _fuerza < 0.0:
				_fuerza = datos[0]
			var r := Muralla.recibir(golpe, velocidad.normalized(), _fuerza, datos[1])
			muro = r.tipo
			if r.pasa and cruzo < 6:
				# Sale por el otro lado, con menos golpe, y sigue
				cruzo += 1 if r.tipo != &"vidrio" else 0
				_fuerza = r.queda
				parte = Muralla.parte(_fuerza, datos[0])
				tiempo += Balistica.PASO * pos.distance_to(r.sale) / maxf(pos.distance_to(sig[0]), 0.01)
				pos = r.sale
				velocidad = sig[1]
				continue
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
	# La estela se dibuja más grande que una bala real, para poder seguirla con la mira
	var lejos := pos.distance_to(origen)
	visible = lejos > (25.0 if Objeto.BALAS[tipo].has("traza") else 60.0)
	scale = Vector3.ONE * (0.03 + lejos * 0.00013) * (2.2 if Objeto.BALAS[tipo].has("traza") else 1.0)
