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


## Un objeto en la mochila, y a usarlo. Las fotos salen a esos segundos.
func _usa(id: StringName, nombre: String, cuando: Array, afuera := false) -> void:
	Ajustes.primera = not afuera
	var v := juego.vida
	v.agua = 40.0
	v.comida = 40.0
	v.zonas[&"torax"] = 40.0
	v.torcedura = 40.0
	v.descanso = 40.0
	var o := Objeto.nuevo(id)
	juego.inventario.mochila.objetos.clear()
	juego.inventario.guardar(o)
	juego.consumir(o)
	var van := 0
	for s: float in cuando:
		while van < roundi(s * 12.0):
			van += 1
			await process_frame
		await foto("%s_%d" % [nombre, roundi(s * 10)])
		van += 3
	while juego.usando():
		await process_frame


func comer() -> void:
	await _usa(&"lata", "lata", [1.0, 2.3, 2.8])
	await _usa(&"botella", "botella", [1.8])


func afuera() -> void:
	await _usa(&"lata", "afuera_lata", [1.2, 2.8], true)
	await _usa(&"botella", "afuera_botella", [1.8], true)
	await _usa(&"venda", "afuera_venda", [1.6], true)


func curarse() -> void:
	await _usa(&"botiquin", "botiquin", [0.7, 2.2])
	await _usa(&"inyector_fuerza", "inyector", [1.2])


func cama() -> void:
	juego.jugador.cabeceo = -0.55
	juego.inventario.mochila.objetos.clear()
	juego.inventario.guardar(Objeto.nuevo(&"saco"))
	juego.vida.descanso = 40.0
	var o := Objeto.nuevo(&"colchoneta")
	juego.inventario.guardar(o)
	juego.consumir(o)
	await espera(14)
	await foto("cama_1")
	while juego.usando():
		await process_frame
	await espera(12)
	await foto("cama_2")
	Ajustes.primera = false
	juego.descansar_en_cama()
	await espera(9)
	await foto("cama_3")
	await espera(50)
	await foto("cama_4")


func destello() -> void:
	juego.jugador.cabeceo = -0.10
	var p := juego.jugador.ojos() + Basis.from_euler(Vector3(-0.10, juego.jugador.guinada, 0)) * Vector3(0.9, -0.2, -5)
	juego._destello_en_roca(p, Vector3.UP, 200)
	for k in 8:
		juego._destellos[0].visible = true
		juego._destellos[0].va = k * Destello.CADA + 0.01
		juego._destellos[0]._poner(k)
		juego._destellos[0].set_process(false)
		if k in [0, 3, 5]:
			await foto("destello_%d" % k)
	juego._destellos[0].set_process(true)
