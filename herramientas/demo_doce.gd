extends "res://herramientas/demo_tienda.gd"
## Video y capturas de la 0.12.0 en cuatro partes: Equipar rápido, primera persona, la mochila en una lista y los ajustes:
##   godot --path . --fixed-fps 30 --write-movie salida/doce1.avi -s herramientas/demo_doce.gd -- capturas 1


func correr() -> void:
	var parte := int(OS.get_cmdline_user_args()[-1])
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	seed(4)
	Ajustes.leer()
	Ajustes.botones = {}
	var c := Campana.new()
	c.lluvia = false
	c.presupuesto = Campana.DINERO_DE_PRUEBA
	c.operacion = &"reconocer"
	c.minutos = 10 * 60
	Principal.campana = c
	Principal.en_base = parte == 1
	Principal.con_guardias = true
	if parte == 1:
		c.comprar(&"casco_pesado")
		c.comprar(&"ghillie_arido")
	else:
		c.inventario.colgada.guardar(Objeto.nuevo(&"carabina"))
		c.inventario.chaleco.guardar(Objeto.nuevo(&"cargador_carabina"))
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	await process_frame
	await process_frame
	var j := juego.jugador
	match parte:
		1:
			b.ir(&"personaje")
			await esperar(1.4)
			await foto("doce-1-equipar")
			await pulsar(&"ranura_casco", 1.0)
			await foto("doce-2-casco")
			await pulsar(&"conviene_casco_pesado", 0.9)
			await pulsar(&"ranura_ghillie", 0.8)
			await pulsar(&"conviene_ghillie_arido", 0.9)
			await pulsar(&"saltar_mochila", 1.0)
			await foto("doce-3-mochila")
			await pulsar(&"listo_ranura", 1.6)
			await foto("doce-4-listo")
		2:
			juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
			poner(Vector2(Mundo.camino(930.0) + 6.0, 930), Vector2(Mundo.camino(700.0), 700), -0.03)
			juego.escuadra.formar()
			await esperar(0.4)
			juego.hud.palanca = Vector2(0, -0.9)
			await esperar(1.4)
			await foto("doce-5-primera")
			juego._al_tocar(&"saltar")
			await esperar(1.0)
			juego.hud.palanca = Vector2.ZERO
			juego._al_tocar(&"arma_2")
			await esperar(1.5)
			await foto("doce-6-fusil")
			juego._al_tocar(&"arma_1")
			await esperar(1.2)
			juego._al_tocar(&"mira")
			await esperar(1.8)
			await foto("doce-7-mira")
			juego._al_tocar(&"salir")
			await esperar(0.5)
			juego._al_tocar(&"persona")
			await esperar(1.2)
			await foto("doce-8-tercera")
		3:
			juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
			juego.inventario.guardar(Objeto.nuevo(&"llave_bodega"))
			juego._al_tocar(&"mochila")
			var p := juego.pantalla_mochila
			await esperar(0.9)
			await foto("doce-9-lista")
			await deslizar(p, 520.0, 0.7)
			await esperar(0.5)
			await deslizar(p, 420.0, 0.6)
			await esperar(0.5)
			p._tocar(&"riel_mochila")
			await esperar(0.9)
			await foto("doce-10-mochila")
			p._tocar(&"riel_llavero")
			await esperar(1.1)
			await foto("doce-11-caja-fuerte")
			p._tocar(&"cerrar")
			var casa: Casa = juego.mundo.casas[2]
			var puerta := casa.puerta()
			var fuera := puerta + casa.global_basis.z.normalized() * 1.7
			poner(Vector2(fuera.x, fuera.z), Vector2(puerta.x, puerta.z), -0.03)
			await esperar(0.7)
			juego._al_tocar(&"puerta")
			await esperar(1.7)
			await foto("doce-12-llave")
		4:
			juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
			poner(Vector2(Mundo.camino(930.0) + 6.0, 930), Vector2(Mundo.camino(700.0), 700), -0.03)
			juego._al_tocar(&"config")
			await esperar(1.6)
			await foto("doce-13-config")
			juego._al_tocar(&"cfg_volver")
			juego._al_tocar(&"editor")
			var hud := juego.hud
			hud._ubicar_botones()
			await esperar(0.7)
			var desde := Mando.caja(&"saltar", hud.size, hud._margen).get_center()
			var va := Vector2(-260, -170)
			en_hud("baja", desde, Vector2.ZERO)
			for i in 24:
				en_hud("mueve", desde + va * smoothstep(0.0, 1.0, (i + 1) / 24.0), va / 24.0)
				await process_frame
			en_hud("sube", desde + va, Vector2.ZERO)
			await esperar(0.9)
			await foto("doce-14-botones")
			juego.hud.soltar_todo()
	quit()


func en_hud(que: String, p: Vector2, va: Vector2) -> void:
	var e: InputEvent
	if que == "mueve":
		e = InputEventScreenDrag.new()
		e.relative = va
	else:
		e = InputEventScreenTouch.new()
		e.pressed = que == "baja"
	e.index = 0
	e.position = p
	juego.hud._input(e)


## Un dedo que sube por la lista de la mochila.
func deslizar(p: PantallaMochila, cuanto: float, dura: float) -> void:
	var de := p._caja_lista.get_center() + Vector2(0, cuanto * 0.5)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = de
	t.pressed = true
	p._input(t)
	var pasos := ceili(dura * 30.0)
	var antes := de
	for i in pasos:
		var q := de - Vector2(0, cuanto * smoothstep(0.0, 1.0, float(i + 1) / pasos))
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = q
		e.relative = q - antes
		p._input(e)
		antes = q
		await process_frame
	t = InputEventScreenTouch.new()
	t.index = 0
	t.position = antes
	t.pressed = false
	p._input(t)
