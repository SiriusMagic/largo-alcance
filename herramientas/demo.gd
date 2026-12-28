extends SceneTree
## Juega sola una partida corta, tocando la pantalla como una persona. Sirve para hacer videos y capturas:
##   godot --path . --fixed-fps 30 --write-movie salida/demo.avi -s herramientas/demo.gd
## Con  -- capturas  guarda además imágenes en salida/.

var juego: Principal
var capturas := false


func _init() -> void:
	capturas = "capturas" in OS.get_cmdline_user_args()
	correr.call_deferred()


func esperar(segundos: float) -> void:
	for i in ceili(segundos * 30.0):
		await process_frame


func foto(nombre: String) -> void:
	if capturas:
		await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png("res://salida/%s.png" % nombre)


func dedo(indice: int, donde: Vector2, abajo: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = indice
	e.position = donde
	e.pressed = abajo
	juego.hud._input(e)


func tocar(id: StringName, dura := 0.15) -> void:
	var p := (juego.hud._botones[id] as Rect2).get_center()
	dedo(5, p, true)
	await esperar(dura)
	dedo(5, p, false)


## Lleva la vista a un punto arrastrando suavemente.
func arrastrar_a(punto: Vector3, dura: float, desde_camara := false) -> void:
	var j := juego.jugador
	var pasos := ceili(dura * 30.0)
	var gi := j.guinada
	var ci := j.cabeceo
	var ojo := j.camara_activa().global_position if desde_camara else j.ojos()
	var d := punto - ojo
	var gf := atan2(-d.x, -d.z)
	var cf := atan2(d.y, Vector2(d.x, d.z).length())
	for i in pasos:
		var f := smoothstep(0.0, 1.0, float(i + 1) / pasos)
		j.guinada = lerp_angle(gi, gf, f)
		j.cabeceo = lerpf(ci, cf, f)
		await process_frame


func correr() -> void:
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	DirAccess.remove_absolute(Principal.ARCHIVO)
	juego = (load("res://juego/principal.tscn") as PackedScene).instantiate()
	root.add_child(juego)
	var j := juego.jugador
	var lejano := juego.blancos[4]
	await esperar(0.5)
	j.guinada = 0.5
	j.position = Vector3(6, 74.5, 1092)
	await esperar(0.6)
	await foto("1-valle")
	# Caminar por el Mirador
	var h := juego.hud.size.y
	dedo(0, Vector2(260, h - 230), true)
	juego.hud.palanca = Vector2(-0.35, -0.94)
	await esperar(1.2)
	await foto("2-corriendo")
	await esperar(0.5)
	dedo(0, Vector2(260, h - 360), false)
	await esperar(0.5)
	await arrastrar_a(lejano.centro(), 1.2, true)
	await esperar(0.3)
	await tocar(&"mira")
	await esperar(0.6)
	for i in 3:
		await tocar(&"mas")
		await esperar(0.25)
	await arrastrar_a(lejano.centro(), 1.0)
	await esperar(0.3)
	await tocar(&"medir")
	await esperar(1.2)
	await foto("3-medido")
	# Primer tiro sin corregir del todo: el observador dice cuánto faltó
	var p := (juego.hud._botones[&"subir"] as Rect2).get_center()
	dedo(5, p, true)
	while juego.torreta < juego.hud.correccion_ideal - 2.4:
		await process_frame
	dedo(5, p, false)
	await esperar(0.4)
	await tocar(&"disparar")
	await esperar(3.4)
	await foto("4-fallo")
	await esperar(1.4)
	while juego.torreta < juego.hud.correccion_ideal - 0.06:
		await tocar(&"subir", 0.04)
		await esperar(0.04)
	await esperar(0.3)
	await tocar(&"disparar")
	await esperar(2.4)
	await foto("5-bala")
	await esperar(1.25)
	await foto("6-impacto")
	await esperar(7.0)
	quit()
