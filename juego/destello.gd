class_name Destello
extends MeshInstance3D
## El chispazo de una bala contra la roca: ocho cuadros en medio segundo, sumados a lo que hay detrás.
## Es solo para ver: no toca ni la bala ni el daño. Nunca hay más de TOPE a la vez: el más viejo se vuelve a usar.

const TOPE := 4
const CUADROS := 8
const CADA := 0.062
var va := 9.0
var _material: StandardMaterial3D


func _init() -> void:
	var cara := QuadMesh.new()
	cara.size = Vector2.ONE
	cara.center_offset = Vector3(0, 0.12, 0)          # la chispa nace un poco más abajo del centro del cuadro
	mesh = cara
	_material = StandardMaterial3D.new()
	_material.albedo_texture = preload("res://mundo/destello_roca.png")
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_material.billboard_keep_scale = true
	_material.disable_fog = true
	_material.uv1_scale = Vector3(0.25, 0.5, 1.0)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func saltar(punto: Vector3, tam: float) -> void:
	global_position = punto
	scale = Vector3.ONE * tam
	va = 0.0
	visible = true
	_poner(0)


func _poner(k: int) -> void:
	_material.uv1_offset = Vector3((k % 4) * 0.25, (k / 4) * 0.5, 0)


func _process(delta: float) -> void:
	if not visible:
		return
	va += delta
	var k := int(va / CADA)
	visible = k < CUADROS
	if visible:
		_poner(k)
