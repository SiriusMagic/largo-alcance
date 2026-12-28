class_name Blanco
extends Node3D
## Placa de acero con un stickman pintado. Cae al recibir un tiro.
## Se puede mover en el editor: al empezar se posa sola sobre el terreno.

signal derribado(blanco: Blanco)

const ANCHO := 1.2
const ALTO := 2.3

@export var tamano := 1.0

var en_pie := true
var _bisagra := Node3D.new()
var _placa := AnimatableBody3D.new()


func _ready() -> void:
	add_child(_bisagra)
	_bisagra.scale = Vector3.ONE * tamano
	_bisagra.position.y = 0.25
	# La placa que choca va aparte y sin escalar: a la física no le gustan las escalas
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(ANCHO, ALTO, 0.08) * tamano
	forma.shape = caja
	_placa.sync_to_physics = false
	_placa.add_child(forma)
	_placa.position.y = 0.25 + ALTO * 0.5 * tamano
	_placa.set_meta(&"blanco", self)
	add_child(_placa)

	_pieza(Vector3(ANCHO, ALTO, 0.05), Vector3(0, ALTO * 0.5, 0), Colores.CREMA)
	_pieza(Vector3(ANCHO + 0.12, 0.10, 0.08), Vector3(0, ALTO, 0), Colores.ROJO)
	_pieza(Vector3(ANCHO + 0.12, 0.10, 0.08), Vector3(0, 0, 0), Colores.ROJO)
	# El stickman pintado mira hacia +Z
	_trazo(Vector2(0, 0.95), Vector2(0, 1.65))
	_trazo(Vector2(0, 1.50), Vector2(-0.34, 1.12))
	_trazo(Vector2(0, 1.50), Vector2(0.34, 1.12))
	_trazo(Vector2(0, 0.95), Vector2(-0.26, 0.25))
	_trazo(Vector2(0, 0.95), Vector2(0.26, 0.25))
	var cabeza := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.19
	disco.bottom_radius = 0.19
	disco.height = 0.04
	disco.radial_segments = 16
	cabeza.mesh = disco
	cabeza.rotation.x = PI * 0.5
	cabeza.position = Vector3(0, 1.82, 0.04)
	cabeza.material_override = Colores.mate(Colores.TINTA)
	_bisagra.add_child(cabeza)
	# Poste con banderín, para encontrarlo de lejos
	var poste := _caja(Vector3(0.08, 5.0, 0.08), Colores.TINTA)
	poste.position = Vector3(1.4, 2.0, -0.3) * tamano
	add_child(poste)
	var bandera := _caja(Vector3(1.3, 0.7, 0.05), Colores.ROJO)
	bandera.position = Vector3(1.4 * tamano + 0.68, 2.0 * tamano + 2.1, -0.3 * tamano)
	add_child(bandera)


func centro() -> Vector3:
	return global_position + Vector3(0, 0.25 + ALTO * 0.5 * tamano, 0)


func golpear() -> void:
	if not en_pie:
		return
	en_pie = false
	_placa.process_mode = Node.PROCESS_MODE_DISABLED
	_placa.collision_layer = 0
	var caida := create_tween()
	caida.tween_property(_bisagra, "rotation:x", -PI * 0.47, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	derribado.emit(self)


func levantar() -> void:
	if en_pie:
		return
	en_pie = true
	_placa.process_mode = Node.PROCESS_MODE_INHERIT
	_placa.collision_layer = 1
	var subida := create_tween()
	subida.tween_property(_bisagra, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_QUAD)


func _trazo(a: Vector2, b: Vector2) -> void:
	var pieza := _pieza(Vector3(0.12, a.distance_to(b) + 0.10, 0.04), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0.04), Colores.TINTA)
	pieza.rotation.z = (b - a).angle() - PI * 0.5


func _pieza(medida: Vector3, lugar: Vector3, color: Color) -> MeshInstance3D:
	var nodo := _caja(medida, color)
	nodo.position = lugar
	_bisagra.add_child(nodo)
	return nodo


func _caja(medida: Vector3, color: Color) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = medida
	nodo.mesh = malla
	nodo.material_override = Colores.mate(color)
	return nodo
