extends SceneTree
## Dibuja las tres miras vistas desde atrás y las deja en pantallas/tubo_*.png. Hace falta pantalla (o xvfb):
##   godot --path . -s herramientas/hornear_tubo.gd
## Junta muchas muestras: suaviza los bordes y desenfoca lo que queda más allá del ocular.

const LADO := 1200
const MUESTRAS := 48
const MIRAS := {
	"mira_525": {},
	"mira_636": {"tono": Vector3(0.105, 0.082, 0.056), "alta": 2.70, "gorda": 0.93, "borde": 1.185},
	"mira_110": {"alta": 2.25, "costado": 2.15, "gorda": 0.74, "borde": 1.20},
}


func _init() -> void:
	hornear.call_deferred()


func hornear() -> void:
	var n := int(OS.get_environment("MUESTRAS")) if OS.has_environment("MUESTRAS") else MUESTRAS
	var v := SubViewport.new()
	v.size = Vector2i(LADO, LADO)
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var lienzo := ColorRect.new()
	lienzo.size = v.size
	var m := ShaderMaterial.new()
	m.shader = load("res://herramientas/tubo_mira.gdshader")
	m.set_shader_parameter("pixeles", float(LADO))
	lienzo.material = m
	v.add_child(lienzo)
	for nombre: String in MIRAS:
		for que: String in ["tono", "alta", "costado", "gorda", "borde"]:
			m.set_shader_parameter(que, MIRAS[nombre].get(que))
		var suma := PackedFloat32Array()
		suma.resize(LADO * LADO * 4)
		for i in n:
			# Puntos bien repartidos en el píxel y en la pupila
			m.set_shader_parameter("azar", Vector2(fposmod(0.5 + i * 0.754877666, 1.0), fposmod(0.5 + i * 0.569840291, 1.0)))
			m.set_shader_parameter("pupila", Vector2.from_angle(i * 2.39996) * sqrt((i + 0.5) / n) * 0.12)
			await process_frame
			await RenderingServer.frame_post_draw
			var datos := v.get_texture().get_image().get_data()
			for k in range(0, datos.size(), 4):
				if datos[k + 3] > 0:
					for c in 4:
						suma[k + c] += datos[k + c]
		var sale := PackedByteArray()
		sale.resize(suma.size())
		for k in range(0, suma.size(), 4):
			var a := suma[k + 3]
			if a > 0.0:
				for c in 3:
					sale[k + c] = clampi(roundi(suma[k + c] / a * 255.0), 0, 255)
				sale[k + 3] = roundi(a / n)
		Image.create_from_data(LADO, LADO, false, Image.FORMAT_RGBA8, sale).save_png("res://pantallas/tubo_%s.png" % nombre)
		print(nombre)
	quit()
