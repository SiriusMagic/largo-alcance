class_name Jugador
extends CharacterBody3D
## El stickman: camina por el valle en tercera persona y apunta en primera con la mira.

const PASO_LENTO := 4.5
const CARRERA := 13.0          ## generosa, porque el valle mide 4 km
const ALTURA_OJOS := 1.5
const LIMITE := 1960.0
const AUMENTOS: Array[float] = [6.0, 12.0, 25.0, 40.0]
const CAMPO_BASE := 40.0       ## grados de campo vertical a 1 aumento

var suelo: Callable            ## altura del terreno en (x, z); la pone Principal
var guinada := 0.0             ## hacia dónde mira, en radianes
var cabeceo := -0.08
var apuntando := false
var aumento := 0
var golpe_retroceso := 0.0     ## radianes que sube la vista tras disparar

var _figura := Stickman.new()
var _camara := Camera3D.new()
var _camara_mira := Camera3D.new()
var _paso_acumulado := 0.0
var _sombra := MeshInstance3D.new()

signal piso


func _ready() -> void:
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.75
	forma.shape = capsula
	forma.position.y = 0.88
	add_child(forma)
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 1.0
	add_child(_figura)
	# Sombra pintada: en el teléfono cuesta casi nada, una sombra de verdad sí
	var disco := CylinderMesh.new()
	disco.top_radius = 0.42
	disco.bottom_radius = 0.42
	disco.height = 0.01
	disco.radial_segments = 20
	disco.rings = 0
	_sombra.mesh = disco
	_sombra.material_override = Colores.mate(Color(0.12, 0.07, 0.03, 0.45), true)
	add_child(_sombra)
	for c: Camera3D in [_camara, _camara_mira]:
		c.top_level = true
		c.far = 6000.0
		add_child(c)
	_camara.near = 0.25
	_camara.fov = 62.0
	# Con el plano cercano lejos, la profundidad alcanza para ver nítido a 2 km
	_camara_mira.near = 6.0
	_camara.make_current()


func ojos() -> Vector3:
	return global_position + Vector3(0, ALTURA_OJOS, 0)


func camara_activa() -> Camera3D:
	return _camara_mira if apuntando else _camara


## Dirección con una elevación extra (radianes) sobre la línea de la mira.
func direccion(elevar := 0.0) -> Vector3:
	return Basis.from_euler(Vector3(cabeceo + elevar, guinada, 0)) * Vector3.FORWARD


func campo() -> float:
	return deg_to_rad(CAMPO_BASE / AUMENTOS[aumento])


func apuntar(si: bool) -> void:
	if si == apuntando:
		return
	if si:
		# La mira se abre justo sobre lo que estaba en el centro de la pantalla
		var desde := _camara.global_position
		var hacia := -_camara.global_basis.z
		var consulta := PhysicsRayQueryParameters3D.create(desde, desde + hacia * 5000.0, 1)
		var visto := get_world_3d().direct_space_state.intersect_ray(consulta)
		var punto: Vector3 = visto.position if not visto.is_empty() else desde + hacia * 5000.0
		if punto.distance_to(ojos()) > 8.0:
			mirar_a(punto)
		aumento = 0
	apuntando = si
	_figura.visible = not si
	_sombra.visible = not si
	_actualizar_camaras()
	camara_activa().make_current()


func mirar_a(punto: Vector3) -> void:
	var d := punto - ojos()
	guinada = atan2(-d.x, -d.z)
	cabeceo = atan2(d.y, Vector2(d.x, d.z).length())


## `giro` en píxeles de pantalla de 1080 de alto.
func girar(giro: Vector2) -> void:
	var por_pixel := campo() / 1080.0 * 0.7 if apuntando else 0.0032
	guinada = wrapf(guinada - giro.x * por_pixel, -PI, PI)
	cabeceo = clampf(cabeceo - giro.y * por_pixel, -1.2, 1.0)


func mover(palanca: Vector2, delta: float) -> void:
	var rumbo := Vector3.ZERO
	if not apuntando:
		rumbo = Basis(Vector3.UP, guinada) * Vector3(palanca.x, 0, palanca.y)
	var fuerza := minf(palanca.length(), 1.0)
	var tope := CARRERA if fuerza > 0.92 else PASO_LENTO * fuerza / 0.92
	var meta := rumbo.normalized() * tope if rumbo.length() > 0.05 else Vector3.ZERO
	var plana := Vector3(velocity.x, 0, velocity.z).lerp(meta, 1.0 - exp(-9.0 * delta))
	velocity.x = plana.x
	velocity.z = plana.z
	velocity.y = velocity.y - 22.0 * delta if not is_on_floor() else -1.0
	move_and_slide()
	position.x = clampf(position.x, -LIMITE, LIMITE)
	position.z = clampf(position.z, -LIMITE, LIMITE)
	# Red de seguridad: si algo lo mete bajo el terreno, vuelve a la superficie
	var piso_y: float = suelo.call(position.x, position.z)
	if position.y < piso_y - 0.5:
		position.y = piso_y + 0.1
		velocity.y = 0.0
	if plana.length() > 0.4:
		_figura.rotation.y = lerp_angle(_figura.rotation.y, atan2(-plana.x, -plana.z), 1.0 - exp(-10.0 * delta))
	_figura.animar(plana.length(), delta)
	_paso_acumulado += plana.length() * delta
	if _paso_acumulado > 2.1 and is_on_floor():
		_paso_acumulado = 0.0
		piso.emit()
	if is_on_floor():
		var normal := get_floor_normal()
		_sombra.transform = Transform3D(Basis(Quaternion(Vector3.UP, normal)), Vector3(0, 0.04, 0) + normal * 0.02)
	golpe_retroceso = lerpf(golpe_retroceso, 0.0, 1.0 - exp(-6.0 * delta))
	_actualizar_camaras()


func _actualizar_camaras() -> void:
	_camara_mira.fov = rad_to_deg(campo())
	_camara_mira.global_transform = Transform3D(
		Basis.from_euler(Vector3(cabeceo + golpe_retroceso, guinada, 0)), ojos())
	var base := Basis.from_euler(Vector3(cabeceo, guinada, 0))
	var pivote := global_position + Vector3(0, 1.65, 0)
	var lugar := pivote + base * Vector3(0.75, 0.25, 4.2)
	var consulta := PhysicsRayQueryParameters3D.create(pivote, lugar, 1)
	var pared := get_world_3d().direct_space_state.intersect_ray(consulta)
	if not pared.is_empty():
		lugar = pared.position + (pivote - pared.position).normalized() * 0.35
	_camara.global_transform = Transform3D(base, lugar)
