extends SceneTree
## Capturas en el campo: xvfb-run -a godot --path . --resolution 2400x1080 -s herramientas/fotos_17b.gd -- <carpeta> <foto> [<foto>...]

var juego: Principal
var carpeta := ""


func _init() -> void:
	correr.call_deferred()


func espera(n := 6) -> void:
	for i in n:
		await process_frame


func foto(nombre: String) -> void:
	await espera(3)
	root.get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])


func correr() -> void:
	var a := OS.get_cmdline_user_args()
	carpeta = a[0]
	var c := Campana.de_texto(FileAccess.get_file_as_string("res://pruebas/partidas/0.16.0.txt"))
	c.operacion = &"despejar"
	c.lluvia = false
	c.minutos = 23 * 60 if a[1] == "bengala" else 10 * 60
	Principal.campana = c
	Principal.en_base = false
	Principal.con_guardias = true
	juego = (load("res://juego/principal.tscn") as PackedScene).instantiate()
	root.add_child(juego)
	await espera(20)
	for f in a.slice(1):
		await call(f)
	quit()


func bengala() -> void:
	juego.inventario.guardar(Objeto.nuevo(&"bengala", 3))
	juego._al_tocar(&"bengala")
	await espera(16)
	await foto("bengala")


func senas() -> void:
	juego._al_tocar(&"senas")
	await espera(20)
	await foto("senas")
	juego._al_tocar(&"orden_francotirar")
	juego.jugador.cambiar_postura(Jugador.Postura.ACOSTADO)
	await espera(40)
	await foto("francotirar")
	juego._al_tocar(&"vista")
	await espera(30)
	await foto("francotirar_3a")


func marcar() -> void:
	var j := juego.jugador
	juego._al_tocar(&"mira")
	for x: Guardia in juego.patrullas.guardias:
		if x.visible and x.hay_linea(j.ojos()):
			j.mirar_a(x.centro())
			break
	await espera(20)
	juego._al_tocar(&"marcar")
	await espera(6)
	await foto("marcar_1")
	await espera(24)
	await foto("marcar_2")
