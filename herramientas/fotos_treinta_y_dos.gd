extends "res://herramientas/fotos_treinta.gd"
## Capturas de la 0.32.0: el agua y la casa de la orilla.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 2576x1159 --fixed-fps 10 -s herramientas/fotos_treinta_y_dos.gd -- <toma> ...


func _al_agua(z: float) -> void:
	var mejor := Vector2.ZERO
	var tiene := 0.0
	for dz in range(-30, 31, 2):
		var x := Selva.rio(z + dz)
		var d := Selva.AGUA - juego.mundo.altura(x, z + dz)
		if d > tiene:
			tiene = d
			mejor = Vector2(x, z + dz)
	juego.jugador.global_position = Vector3(mejor.x, Selva.AGUA - 1.3, mejor.y)
	juego.jugador.velocity = Vector3.ZERO
	await esperar(1.2)


func toma_rio() -> void:
	await _llega(&"selva_rio")
	juego.patrullas.retirar()
	if is_instance_valid(juego.escuadra):
		juego.escuadra.hide()
	await _al_agua(700.0)
	juego.jugador.cabeceo = 0.0
	juego.jugador.guinada = 0.3
	await guardar("32-rio-1-semi")
	juego._cambiar_vista(Jugador.Vista.MIRA)
	await esperar(0.8)
	await guardar("32-rio-2-mira")
	juego._al_tocar(&"sumergirse")
	await esperar(1.6)
	juego.nado.aire = 0.6
	await guardar("32-rio-3-abajo")
	Ajustes.primera = false
	await esperar(0.6)
	await guardar("32-rio-4-abajo-3a")
	juego._al_tocar(&"sumergirse")
	await esperar(1.5)
	await guardar("32-rio-5-semi-3a")


# --- La casa de la orilla ------------------------------------------------------------------------------

func _casa() -> Orilla:
	Orilla.semilla = 7
	await _llega(&"orilla", 90)
	await _nadar_a(Selva.LLEGADA, Vector3(Selva.rio(1130.0), Selva.AGUA + 0.6, 1130.0))
	return juego.encargo as Orilla


func _nadar_a(p: Vector2, mira: Vector3) -> void:
	juego.jugador.global_position = Vector3(p.x, Selva.AGUA - 1.35, p.y)
	juego.jugador.velocity = Vector3.ZERO
	juego.jugador.mirar_a(mira)
	await esperar(1.0)


func _ventana(o: Orilla, cual := 1) -> Vector3:
	return o.quinta.to_global(Vector3([-1.1, 3.1][cual], 1.3, 2.6))


## Un sitio del río enfrente de la casa, pegado a la otra orilla.
func _enfrente() -> Vector2:
	return Vector2(Selva.rio(1010.0) - 9.0, 1010.0)


## De día y sin nadie: para revisar cómo quedó hecho.
func toma_ribera() -> void:
	var o := await _casa()
	juego.hud.visible = false
	juego.poner_hora(11.0)
	juego.patrullas.retirar()
	var c := Camera3D.new()
	c.fov = 55.0
	c.far = 1500.0
	juego.add_child(c)
	c.make_current()
	var q := o.quinta.global_position
	for d: Array in [["alto", Vector3(-250, 45, 1075), Vector3(-160, -2, 995)], ["frente", Vector3(-176, 4, 1026), q + Vector3(0, 0.8, 0)], ["adentro", o.quinta.to_global(Vector3(-2.6, 1.9, 3.9)), o.quinta.to_global(Vector3(4.5, 0.7, -3.0))], ["muelle", Vector3(-205, 2.5, 1003), Vector3(-170, 0, 985)], ["atras", Vector3(-118, 6, 1035), q], ["bote", Vector3(-254, 1.4, 842), Vector3(-262, -0.8, 836)]]:
		c.position = d[1]
		c.look_at(d[2])
		await esperar(0.6)
		await guardar("32-ribera-%s" % d[0])


func toma_llegada() -> void:
	var o := await _casa()
	await guardar("32-casa-1-llegada")
	var e := _enfrente()
	await _nadar_a(e, _ventana(o))
	await guardar("32-casa-2-frente")
	juego._cambiar_vista(Jugador.Vista.MIRA)
	await esperar(1.0)
	juego.jugador.mirar_a(_ventana(o))
	await esperar(0.6)
	await guardar("32-casa-3-mira")


func toma_termica() -> void:
	var o := await _casa()
	var inv := juego.inventario
	inv.clip.objetos.clear()
	inv.clip.poner(Objeto.nuevo(&"clip_termico"), Vector2i.ZERO)
	juego._ver_que_tienes()
	await _nadar_a(_enfrente(), _ventana(o))
	juego._cambiar_vista(Jugador.Vista.MIRA)
	juego.nocturna = true
	await esperar(1.0)
	juego.jugador.mirar_a(o.blanco.global_position + Vector3(0, 1.3, 0))
	await esperar(0.8)
	juego.jugador.mirar_a(o.blanco.global_position + Vector3(0, 1.3, 0))
	await guardar("32-casa-4-termica")
	o.quinta.cristales[1].romper(_ventana(o), Vector3(1, 0, 0))
	await esperar(0.4)
	await guardar("32-casa-5-roto")


## La foto del informe: el río, el muelle y la casa al anochecer. Va a fondos/sitios.
func toma_sitio_orilla() -> void:
	var o := await _casa()
	juego.hud.hide()
	juego.jugador.en_mano.hide()
	juego.poner_hora(float(OS.get_environment("HORA")) if OS.has_environment("HORA") else 18.8)
	soltar_ojo()
	mirar(Vector3(-199, 6, 1027), Vector3(-160, -0.5, 1002))
	await esperar(1.0)
	juego.poner_hora(float(OS.get_environment("HORA")) if OS.has_environment("HORA") else 18.8)
	await esperar(0.2)
	await guardar("32-sitio")
	var im := Image.load_from_file("res://salida/32-sitio.png")
	var alto := im.get_height()
	im = im.get_region(Rect2i((im.get_width() - alto * 3 / 2) / 2, 0, alto * 3 / 2, alto))
	im.resize(540, 360, Image.INTERPOLATE_LANCZOS)
	im.save_webp("res://fondos/sitios/orilla.webp", true, 0.82)
	print("foto casa en ", o.quinta.global_position)


## Lo que se ve de la misión en la base: el mapa del mundo y su terreno.
func toma_menu() -> void:
	var b := await _en_la_base()
	b._tocar(&"ir_operaciones")
	await create_timer(0.6).timeout
	b._tocar(&"operacion_orilla")
	await create_timer(0.8).timeout
	await guardar("32-menu-1-mapa")
	b._tocar(&"ver_terreno")
	await create_timer(0.6).timeout
	await guardar("32-menu-2-terreno")


## El tiro, el vidrio roto y la salida.
func toma_tiro() -> void:
	var o := await _casa()
	var inv := juego.inventario
	inv.clip.objetos.clear()
	inv.clip.poner(Objeto.nuevo(&"clip_termico"), Vector2i.ZERO)
	inv.puesto.boca = &"supresor"
	juego._ver_que_tienes()
	await _nadar_a(_enfrente(), _ventana(o))
	o.blanco._en = 2
	o.blanco._meta = 2
	o.blanco._paciencia = 999.0
	o.blanco._poner_en(o.quinta.planta(Quinta.VENTANA_B))
	juego.empunar_la_de_mira()
	juego.apuntar(true)
	await esperar(1.0)
	juego.jugador.mirar_a(o.blanco.centro())
	await esperar(0.3)
	await guardar("32-tiro-1-simple-vista")
	juego._al_tocar(&"gafas")
	await esperar(0.5)
	juego.jugador.mirar_a(o.blanco.centro())
	await esperar(0.1)
	await guardar("32-tiro-2-calor")
	juego.disparar()
	await esperar(0.5)
	await guardar("32-tiro-3-roto")
	juego._al_tocar(&"sumergirse")
	await esperar(2.5)
	await guardar("32-tiro-4-abajo")
	juego._al_tocar(&"sumergirse")
	juego.jugador.global_position = o.bote.global_position + Vector3(2.2, -1.3, 1.5)
	juego.jugador.mirar_a(o.bote.global_position + Vector3(0, 0.3, 0))
	await esperar(3.0)
	await guardar("32-tiro-5-bote")
