extends SceneTree
## Retrata a los de GenteDelLugar en una hoja, de cerca y de cuerpo entero, para revisar cómo se ven.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 1600x900 -s herramientas/estudio_vecinos.gd -- valle|selva [cerca|lejos]


func _initialize() -> void:
	var como := OS.get_cmdline_user_args()
	var mapa := StringName(como[0])
	var toma: String = como[1] if como.size() > 1 else "cerca"
	var mundo := WorldEnvironment.new()
	var a := Environment.new()
	a.background_mode = Environment.BG_COLOR
	a.background_color = Color(0.55, 0.57, 0.58)
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color(0.74, 0.80, 0.90)
	a.ambient_light_energy = 0.5
	mundo.environment = a
	root.add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-32, -48, 0)
	sol.light_energy = 1.2
	root.add_child(sol)
	var van: Array = [GenteDelLugar.BUSCADO[mapa].aspecto]
	for p: Dictionary in GenteDelLugar.PARECIDOS[mapa]:
		van.append(p.aspecto)
	if toma != "cerca":
		van.append_array(GenteDelLugar.CIVILES[mapa])
	var paso := 0.62 if toma == "cerca" else 0.85
	for i in van.size():
		var x := (i - (van.size() - 1) * 0.5) * paso
		if toma == "lejos":
			var m := MeshInstance3D.new()
			m.mesh = FiguraVecino.lejana(van[i])
			root.add_child(m)
			m.position.x = x
			m.rotation.y = PI - 0.3
			continue
		var f := FiguraVecino.new(van[i])
		root.add_child(f)
		f.position.x = x
		f.rotation.y = PI - 0.3
		f.posar(false)
	var c := Camera3D.new()
	root.add_child(c)
	c.fov = 12.0 if toma == "cerca" else 14.0
	c.look_at_from_position(Vector3(0, 1.6, 7.0) if toma == "cerca" else Vector3(0, 1.1, 18.0), Vector3(0, 1.55, 0) if toma == "cerca" else Vector3(0, 0.95, 0))
	c.make_current()
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png("res://salida/vecinos-%s-%s.png" % [mapa, toma])
	quit()
