class_name FotoPapel
extends Node3D
## La foto del buscado, de papel, sujeta con una piedra en la repisa. El retrato sale del mismo modelo que camina allá abajo.

const MEDIDA := Vector2(0.185, 0.246)    ## metros
const CUADROS := 6
const RETRATO := Vector2i(512, 682)

var juego: Principal
var aspecto := {}
var retrato: Texture2D
var _papel := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _fase := 0.0
var _fuerza := 0.0


func _ready() -> void:
	_papel.mesh = _malla()
	_material.shader = preload("res://juego/foto_papel.gdshader")
	_material.set_shader_parameter("talla", MEDIDA.x)
	_papel.material_override = _material
	_papel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_papel)
	var piedra := MeshInstance3D.new()
	piedra.mesh = Selva.piedra(2)
	piedra.material_override = Colores.mate(Color("8d7d69"))
	piedra.transform = Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(0.050, 0.030, 0.040)), Vector3(-MEDIDA.x * 0.5 + 0.018, 0.020, -MEDIDA.y * 0.5 + 0.016))
	piedra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piedra)
	_retratar()


## Una rejilla de 6 x 6 echada en el piso, con la esquina 0,0 bajo la piedra. La parte de arriba de la foto mira a -Z.
static func _malla() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iy in CUADROS + 1:
		for ix in CUADROS + 1:
			var uv := Vector2(ix, iy) / CUADROS
			st.set_uv(uv)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3((uv.x - 0.5) * MEDIDA.x, 0.002, (uv.y - 0.5) * MEDIDA.y))
	for iy in CUADROS:
		for ix in CUADROS:
			var a := iy * (CUADROS + 1) + ix
			for i: int in [a, a + 1, a + CUADROS + 1, a + 1, a + CUADROS + 2, a + CUADROS + 1]:
				st.add_index(i)
	var malla := st.commit()
	malla.custom_aabb = AABB(Vector3(-0.15, -0.02, -0.16), Vector3(0.30, 0.20, 0.32))
	return malla


## El estudio: un cuarto aparte con su luz, que se arma, se retrata una vez y se borra.
func _retratar() -> void:
	var v := estudio(aspecto)
	add_child(v)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(v):
		return
	var imagen := v.get_texture().get_image()
	if imagen != null and not imagen.is_empty():
		imagen.generate_mipmaps()
		retrato = ImageTexture.create_from_image(imagen)
		_material.set_shader_parameter("foto", retrato)
	v.queue_free()


static func estudio(de: Dictionary) -> SubViewport:
	var v := SubViewport.new()
	v.own_world_3d = true
	v.size = RETRATO
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var camara := Camera3D.new()
	v.add_child(camara)
	var aire := WorldEnvironment.new()
	var a := Environment.new()
	a.background_mode = Environment.BG_COLOR
	a.background_color = Color(0.50, 0.50, 0.50)
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color(0.85, 0.87, 0.90)
	a.ambient_light_energy = 0.34
	aire.environment = a
	v.add_child(aire)
	for luz: Array in [[Vector3(-38, -34, 0), 1.05], [Vector3(-14, 48, 0), 0.30], [Vector3(-12, 150, 0), 0.32]]:
		var sol := DirectionalLight3D.new()
		sol.rotation_degrees = luz[0]
		sol.light_energy = luz[1]
		v.add_child(sol)
	var quien := FiguraVecino.new(de, true)
	v.add_child(quien)
	quien.posar(false)
	quien.rotation.y = PI - 0.16 * signf((de.get("cicatriz", 1) as float) + 0.1)
	camara.fov = 17.0
	camara.look_at_from_position(Vector3(0, 1.66, 1.85), Vector3(0, 1.625, 0))
	return v


func _process(delta: float) -> void:
	var aire := juego.clima.viento().length()
	_fuerza = lerpf(_fuerza, clampf((aire - 0.8) / 11.0, 0.0, 1.0), 1.0 - exp(-1.5 * delta))
	_fase = fposmod(_fase + delta * (1.6 + aire * 0.85), TAU * 10.0)
	_material.set_shader_parameter("fase", _fase)
	_material.set_shader_parameter("fuerza", _fuerza)


## Desde dónde se la mira de cerca: encima y un poco del lado de quien tira.
func ojo_de_cerca() -> Transform3D:
	var c := global_position + Vector3(0, 0.01, 0)
	var atras := global_basis.z.normalized()
	return Transform3D(Basis(), c + Vector3(0, 0.36, 0) + atras * 0.13).looking_at(c, -atras)


## Verdadero si ese rayo pasa por el papel, con un dedo de holgura.
func toca(de: Vector3, va: Vector3) -> bool:
	var l := global_transform.affine_inverse()
	var o := l * de
	var d := l.basis * va
	if absf(d.y) < 0.001:
		return false
	var t := -o.y / d.y
	var p := o + d * t
	return t > 0.0 and absf(p.x) < MEDIDA.x * 0.5 + 0.05 and absf(p.z) < MEDIDA.y * 0.5 + 0.05
