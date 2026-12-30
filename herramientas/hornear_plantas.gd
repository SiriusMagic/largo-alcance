extends SceneTree
## Retrata de lado cada árbol y arbusto y los pone en una sola hoja: mundo/plantas.png. Hace falta pantalla (o xvfb):
##   godot --path . -s herramientas/hornear_plantas.gd            (y con «-- nieve», mundo/plantas_nieve.png)
## De lejos el juego dibuja esas fotos (cuatro triángulos por planta) en vez de la malla entera.

const LADO := 512
const MUESTRAS := 3            ## por lado: 9 fotos por píxel, para que el borde salga suave


func _init() -> void:
	hornear.call_deferred()


func hornear() -> void:
	var v := SubViewport.new()
	v.size = Vector2i.ONE * LADO * MUESTRAS
	v.transparent_bg = true
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var ojo := Camera3D.new()
	ojo.projection = Camera3D.PROJECTION_ORTHOGONAL
	ojo.size = Tarjetas.MARCO
	ojo.position = Vector3(0, Tarjetas.MARCO * 0.5 - Tarjetas.BAJO, 3.0)
	v.add_child(ojo)
	var sombra := ShaderMaterial.new()
	sombra.shader = Shader.new()
	# Solo el color de cada hoja, apenas más oscuro el lado de abajo: la luz la pone el juego
	sombra.shader.code = "shader_type spatial; render_mode unshaded, cull_disabled; varying vec3 n; void vertex() { n = NORMAL; } void fragment() { ALBEDO = COLOR.rgb * (0.80 + 0.26 * n.y + 0.10 * n.x); }"
	var nodo := MeshInstance3D.new()
	nodo.material_override = sombra
	v.add_child(nodo)
	var hoja := Image.create_empty(LADO * Tarjetas.COLUMNAS, LADO * 2, false, Image.FORMAT_RGBA8)
	var nieve := "nieve" in OS.get_cmdline_user_args()
	for i in Tarjetas.CUALES.size():
		nodo.mesh = Tarjetas.malla_nevada(i) if nieve else Tarjetas.malla(i)
		if nodo.mesh == null:
			continue
		var t: float = Tarjetas.CUALES[i][1]
		nodo.scale = Vector3(1.0 / t, 1.0, 1.0 / t)     # las anchas se guardan apretadas
		for k in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var foto := v.get_texture().get_image()
		foto.convert(Image.FORMAT_RGBA8)
		foto.fix_alpha_edges()
		foto.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
		hoja.blit_rect(foto, Rect2i(0, 0, LADO, LADO), Vector2i(i % Tarjetas.COLUMNAS, i / Tarjetas.COLUMNAS) * LADO)
		print(i, " ", foto.get_used_rect())
	hoja.save_png("res://mundo/plantas_nieve.png" if nieve else "res://mundo/plantas.png")
	quit()
