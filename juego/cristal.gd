class_name Cristal
extends StaticBody3D
## Un vidrio grande. La primera bala lo rompe y sigue con toda su fuerza. A simple vista deja ver el resplandor; la térmica ve a través.

signal roto(donde: Vector3)

const TAPA := 0.84
const CON_CALOR := 0.13

var medida := Vector2(4.0, 2.4)
var entero := true
var _malla := MeshInstance3D.new()
var _forma := CollisionShape3D.new()
var _material := ShaderMaterial.new()


func _init(de := Vector2(4.0, 2.4)) -> void:
	medida = de


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var caja := BoxShape3D.new()
	caja.size = Vector3(medida.x, medida.y, 0.04)
	_forma.shape = caja
	_forma.set_meta(&"tipo", &"vidrio")
	add_child(_forma)
	var plano := QuadMesh.new()
	plano.size = medida
	_malla.mesh = plano
	_material.shader = preload("res://juego/cristal.gdshader")
	_malla.material_override = _material
	_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_malla)


func ver_a_traves(si: bool) -> void:
	_material.set_shader_parameter("velo", CON_CALOR if si else TAPA)


## Lo que alumbra la casa: 1 encendida, 0 apagada.
func alumbrar(cuanto: float) -> void:
	_material.set_shader_parameter("luz", cuanto)


## Se rompe entero: quedan puntas en el marco y el piso lleno de pedazos.
func romper(donde: Vector3, va: Vector3) -> void:
	if not entero:
		return
	entero = false
	_forma.set_deferred(&"disabled", true)
	_malla.mesh = _puntas()
	_lluvia(to_local(donde), global_basis.inverse() * va)
	roto.emit(donde)


func _puntas() -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = 32
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := medida.x * 0.5
	var h := medida.y * 0.5
	for lado: Array in [[Vector2(-w, -h), Vector2(w, -h), Vector2(0, 1)], [Vector2(w, h), Vector2(-w, h), Vector2(0, -1)], [Vector2(-w, h), Vector2(-w, -h), Vector2(1, 0)], [Vector2(w, -h), Vector2(w, h), Vector2(-1, 0)]]:
		var de: Vector2 = lado[0]
		var a: Vector2 = lado[1]
		var n := maxi(3, roundi(de.distance_to(a) / 0.28))
		for k in n:
			var p := de.lerp(a, float(k) / n)
			var q := de.lerp(a, (k + 1.0) / n)
			var punta := p.lerp(q, azar.randf_range(0.2, 0.8)) + (lado[2] as Vector2) * azar.randf_range(0.03, 0.30)
			for v: Vector2 in [p, q, punta]:
				t.add_vertex(Vector3(v.x, v.y, 0))
	return t.commit()


## Los pedazos que caen, de una sola vez.
func _lluvia(p: Vector3, va: Vector3) -> void:
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.explosiveness = 0.92
	c.amount = 60 if Ajustes.nivel() > 0 else 26
	c.lifetime = 1.1
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(medida.x * 0.48, medida.y * 0.48, 0.02)
	c.direction = Vector3(0, -0.2, signf(va.z) if absf(va.z) > 0.01 else -1.0)
	c.spread = 50.0
	c.initial_velocity_min = 0.3
	c.initial_velocity_max = 2.4
	c.angle_max = 360.0
	c.scale_amount_min = 0.4
	c.scale_amount_max = 1.6
	c.position = Vector3(0, 0, 0)
	var pedazo := PrismMesh.new()
	pedazo.size = Vector3(0.07, 0.09, 0.006)
	c.mesh = pedazo
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.90, 0.86, 0.74, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	c.material_override = m
	add_child(c)
	c.emitting = true
	get_tree().create_timer(2.5, false).timeout.connect(c.queue_free)
