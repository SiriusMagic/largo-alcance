extends "res://herramientas/fotos_treinta_y_dos.gd"
## Capturas de la 0.33.0: el dron de reconocimiento.


func _con_dron(op: StringName, hora: int, x := 38.0, z := 700.0) -> Dron:
	await llegar(op, x, z, hora)
	Ajustes.primera = true
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await esperar(1.0)
	juego.dron.angulo = 2.2
	return juego.dron


func toma_avion() -> void:
	var d := await _con_dron(&"reconocer", 600)
	juego.hud.hide()
	var c := Camera3D.new()
	c.fov = 40.0
	c.far = 6000.0
	juego.add_child(c)
	c.make_current()
	for k: Array in [["1", Vector3(-11, 1.5, -15)], ["2", Vector3(13, 6, 12)], ["3", Vector3(-5, -6, -13)]]:
		await esperar(0.1)
		c.global_position = d._avion.to_global(k[1])
		c.look_at(d._avion.global_position + Vector3(0, 0, 0))
		await process_frame
		c.global_position = d._avion.to_global(k[1])
		c.look_at(d._avion.global_position)
		await guardar("33-avion-" + k[0])


func _vistas(op: StringName, hora: int) -> void:
	var d := await _con_dron(op, hora)
	await guardar("33-%s-0-suelo" % op)
	d.mirar(true)
	d.optica = Dron.Optica.TERMICO
	d.paso = 0
	await esperar(1.2)
	await guardar("33-%s-1-termico-1x" % op)
	# Sobre alguien
	var quien: Guardia = null
	for g in juego.patrullas.guardias:
		if g.en_pie and Vector2(g.global_position.x, g.global_position.z).distance_to(d.centro) < 200.0 and (quien == null or Vector2(g.global_position.x, g.global_position.z).distance_to(d.centro) < Vector2(quien.global_position.x, quien.global_position.z).distance_to(d.centro)):
			quien = g
	d.foco = Vector2(quien.global_position.x + 6, quien.global_position.z)
	d.cambiar_zoom()
	await esperar(0.8)
	d.foco = Vector2(quien.global_position.x, quien.global_position.z)
	await esperar(1.0)
	await guardar("33-%s-2-termico-4x" % op)
	d.cambiar_zoom()
	await esperar(0.3)
	d.foco = Vector2(quien.global_position.x, quien.global_position.z)
	await esperar(1.2)
	await guardar("33-%s-3-termico-10x" % op)
	d.cambiar_optica()
	d.paso = 1
	await esperar(0.4)
	await guardar("33-%s-4-optico-4x" % op)
	d.cambiar_optica()
	d.paso = 0
	await esperar(0.4)
	await guardar("33-%s-5-gris-1x" % op)


func toma_dia() -> void:
	await _vistas(&"reconocer", 600)


func toma_selva() -> void:
	await _vistas(&"selva_rio", 600)


func toma_nieve() -> void:
	await _vistas(&"nieve_radio", 600)


func toma_orilla() -> void:
	await _vistas(&"orilla", 90)


## Triángulos y llamadas: abajo, por la mira y por el dron en cada zoom, en BAJA y MEDIA. OP=reconocer
func toma_medida() -> void:
	var op := StringName(OS.get_environment("OP"))
	var d := await _con_dron(op, Operaciones.LISTA[op].get("hora", 600))
	if op == &"orilla":
		await _nadar_a(_enfrente(), Vector3(Selva.QUINTA.x, 2, Selva.QUINTA.y))
	var mide := func(que: String) -> void:
		await esperar(0.5)
		print("foto MEDIDA %s %s %s %d triángulos %d llamadas" % [op, Ajustes.GRAFICOS[Ajustes.graficos][0], que, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	for q in 2:
		Ajustes.graficos = q
		juego.aplicar_ajustes()
		await mide.call("abajo")
		juego._cambiar_vista(Jugador.Vista.MIRA)
		await mide.call("mira")
		juego._cambiar_vista(Jugador.Vista.VALLE)
		d.mirar(true)
		for p in 3:
			d.paso = p
			juego.mundo.desde_el_aire(true, d.aumento())
			await mide.call("dron %d×" % int(d.aumento()))
		d.mirar(false)


func toma_menu33() -> void:
	var b := await _en_la_base()
	b._tocar(&"ir_operaciones")
	await create_timer(0.6).timeout
	b._tocar(&"operacion_reconocer")
	await create_timer(0.8).timeout
	b._tocar(&"ver_terreno")
	await create_timer(0.6).timeout
	await guardar("33-menu-terreno")


## La camioneta en térmico, y el botón DRON en tierra.
func toma_carro() -> void:
	var d := await _con_dron(&"despejar", 600, 20.0, 520.0)
	await guardar("33-boton")
	d.mirar(true)
	d.paso = 1
	var c := juego.patrullas.camioneta
	d.centro = Vector2(c.global_position.x, c.global_position.z)
	d.foco = d.centro
	await esperar(1.5)
	await guardar("33-carro-4x")


func toma_selva2() -> void:
	var d := await _con_dron(&"selva_rio", 600)
	d.mirar(true)
	d.paso = 0
	await esperar(1.5)
	await guardar("33-selva-1x")
	d.cambiar_zoom()
	await esperar(0.6)
	await guardar("33-selva-4x")


## La camioneta y los guardias junto a la casa de la orilla, en térmico.
func toma_carro2() -> void:
	var d := await _con_dron(&"orilla", 90, Selva.LLEGADA.x, Selva.LLEGADA.y)
	d.mirar(true)
	d.paso = 1
	d.foco = Orilla.CARRO + Vector2(-12, 0)
	await esperar(1.5)
	await guardar("33-orilla-carro-4x")
	d.paso = 2
	d.foco = Orilla.CARRO
	await esperar(0.8)
	await guardar("33-orilla-carro-10x")


## Con la cámara corporal puesta, y sosteniendo a alguien a medio llenar el anillo.
func toma_valle33() -> void:
	var d := await _con_dron(&"reconocer", 600)
	Ajustes.corporal = true
	d.mirar(true)
	d.paso = 1
	var quien: Guardia = null
	for g in juego.patrullas.guardias:
		if g.en_pie and not g.marcado and Vector2(g.global_position.x, g.global_position.z).distance_to(d.centro) < 90.0:
			quien = g
			break
	d.foco = Vector2(quien.global_position.x, quien.global_position.z)
	await esperar(1.0)
	d.foco = Vector2(quien.global_position.x, quien.global_position.z)
	await esperar(0.1)
	await guardar("33-valle-4x")
	d.paso = 0
	d.foco = d.centro
	await esperar(1.0)
	await guardar("33-valle-1x")
