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


func caminar(rumbo: Vector2, dura: float) -> void:
	var h := juego.hud.size.y
	dedo(0, Vector2(260, h - 230), true)
	juego.hud.palanca = rumbo
	await esperar(dura)
	dedo(0, Vector2(260, h - 230), false)


## Mantiene una flecha hasta acercarse al valor, y termina a toques.
func llevar_torreta(valor: float) -> void:
	var p := (juego.hud._botones[&"subir"] as Rect2).get_center()
	dedo(5, p, true)
	while juego.torreta < valor - 0.5:
		await process_frame
	dedo(5, p, false)
	await esperar(0.15)
	while juego.torreta < valor - 0.06:
		await tocar(&"subir", 0.04)
		await esperar(0.05)


func girar_paralaje(metros: float) -> void:
	var p := (juego.hud._botones[&"rueda_paralaje"] as Rect2).get_center()
	dedo(5, p, true)
	while absf(log(juego.foco / metros)) > 0.02:
		juego.hud.rueda.emit(&"rueda_paralaje", clampf(log(metros / juego.foco) * 160.0, -5.0, 5.0))
		await process_frame
	dedo(5, p, false)


func correr() -> void:
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	DirAccess.remove_absolute(Principal.ARCHIVO)
	Principal.con_guardias = false
	Principal.campana = Campana.new()
	Principal.en_base = false
	juego = (load("res://juego/principal.tscn") as PackedScene).instantiate()
	root.add_child(juego)
	var j := juego.jugador
	var lejano := juego.blancos[4]
	await esperar(0.3)
	j.position = Vector3(6, 74.5, 1092)
	j.guinada = 0.35
	await esperar(0.9)
	await foto("1-valle")
	await caminar(Vector2(-0.35, -0.94), 1.2)
	await esperar(0.4)
	await tocar(&"agacharse")
	await esperar(0.9)
	await foto("2-agachado")
	await caminar(Vector2(-0.5, -0.5), 0.8)
	await tocar(&"acostarse")
	await esperar(1.1)
	await foto("3-acostado")
	# Telémetro: barrer el valle y marcar la placa más lejana
	await arrastrar_a(lejano.centro() + Vector3(-170, 20, 0), 0.7, true)
	await tocar(&"telemetro")
	await esperar(0.5)
	await arrastrar_a(lejano.centro() + Vector3(60, 10, 0), 1.3)
	await foto("4-telemetro")
	await tocar(&"mas")
	await arrastrar_a(lejano.centro() + Vector3(1.0, 0, 0), 0.9)
	await tocar(&"medir")
	await esperar(1.0)
	await foto("5-marcado")
	await esperar(0.4)
	# A la mira
	await tocar(&"mira_caja")
	await esperar(0.5)
	for i in 3:
		await tocar(&"mas")
		await esperar(0.15)
	await arrastrar_a(lejano.centro(), 0.8)
	await foto("6-borroso")
	await girar_paralaje(2000.0)
	await esperar(0.4)
	await llevar_torreta(juego.hud.correccion_ideal - 1.6)
	await tocar(&"disparar")
	await esperar(3.5)
	await foto("7-fallo")
	await esperar(0.7)
	await llevar_torreta(juego.hud.correccion_ideal)
	await tocar(&"disparar")
	await esperar(3.6)
	await foto("8-impacto")
	await esperar(0.8)
	await tocar(&"recargar")
	await esperar(3.0)
	# La placa de 1200 m, para ver las reglas del retículo
	var media := juego.blancos[2]
	await tocar(&"menos")
	await arrastrar_a(media.centro() - Vector3(0, Blanco.ALTO_REAL * 0.5, 0), 1.0)
	await girar_paralaje(1200.0)
	await esperar(0.5)
	await foto("9-reglas")
	await esperar(0.8)
	await tocar(&"salir")
	await tocar(&"acostarse")
	await esperar(1.5)
	await foto("10-final")
	await esperar(0.5)
	quit()
