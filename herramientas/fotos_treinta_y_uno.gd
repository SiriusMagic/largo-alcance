extends "res://herramientas/fotos_treinta.gd"
## Capturas de la 0.31.0: el duelo.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 2576x1159 --fixed-fps 10 -s herramientas/fotos_treinta_y_uno.gd -- <toma> ...


func _al_duelo(nido: int) -> Duelo:
	Duelo.fijo = nido
	EnPuesto.semilla = 7
	await llegar(&"duelo", 38.0, 700.0, Operaciones.LISTA[&"duelo"].hora)
	Ajustes.primera = true
	var e := juego.encargo as Duelo
	var j := juego.jugador
	j.global_position = e.desde_el_boquete(-0.18, 1.42)
	j.velocity = Vector3.ZERO
	j.postura = Jugador.Postura.DE_PIE
	await esperar(0.3)
	e._inicio_mira()
	await esperar(0.5)
	return e


func toma_mide_sitios() -> void:
	var e := await _al_duelo(0)
	for d: Vector2 in [Vector2(0, 0), Vector2(-40, 0), Vector2(-60, 40), Vector2(0, 60), Vector2(-60, -60), Vector2(20, -100), Vector2(40, 60), Vector2(-30, 110)]:
		var q := Vector2(-775, 1305) + d
		var c := juego.buscar_claro(Vector3(q.x, 0, q.y))
		print("foto claro desde ", q, " -> ", c, " a ", Vector2(c.x, c.z).distance_to(Vector2(-764, 1298)))
	var esp := juego.get_world_3d().direct_space_state
	for r: Ruina in juego.mundo.ruinas.slice(-2):
		var b := r.troneras[0]
		var o := b.centro - Vector3(b.sale.x, 0, b.sale.y) * 1.4 + Vector3.UP * (b.repisa + 0.26)
		for i in [4]:
			for q in Duelo.sitios_de(i):
				var a := Vector3(q.x, juego.mundo.altura(q.x, q.y) + 0.92, q.y)
				var g := esp.intersect_ray(PhysicsRayQueryParameters3D.create(o, a, 1))
				if g:
					print("foto tapa ", q, " en ", g.position, " a ", g.position.distance_to(a), " alto ", g.position.y - juego.mundo.altura(g.position.x, g.position.z), " ", g.collider)


## El rival por la mira: escondido, brillando y con el polvo de su tiro, a 5, 15 y 25 aumentos; y a simple vista.
func _pistas(nido: int) -> void:
	var e := await _al_duelo(nido)
	var j := juego.jugador
	var r := e.rival
	await guardar("31-n%d-1-empieza" % nido)
	juego._al_tocar(&"agacharse")
	await esperar(0.8)
	juego._cambiar_vista(Jugador.Vista.MIRA)
	await esperar(0.8)
	for paso: Array in [[0, "x5"], [2, "x15"], [4, "x25"]]:
		j.aumento = paso[0]
		for k: Array in [["quieto", Rival.Hace.ACECHA, 50.0], ["brilla", Rival.Hace.APUNTA, 50.0], ["polvo", Rival.Hace.APUNTA, 0.0]]:
			r.tope_aqui = 9
			r.hace = k[1]
			r.queda = k[2]
			await esperar(0.6 if k[0] != "polvo" else 0.9)
			r.queda = 50.0
			j.mirar_a(r.centro() + Vector3(3.0 if paso[0] == 0 else 0.6, 0.3, 0))
			await esperar(0.1)
			await guardar("31-n%d-%s-%s" % [nido, paso[1], k[0]])
	juego._cambiar_vista(Jugador.Vista.VALLE)
	j.mirar_a(r.centro())
	r.hace = Rival.Hace.APUNTA
	r.queda = 50.0
	await esperar(0.6)
	await guardar("31-n%d-9-simple-vista" % nido)


func toma_n1() -> void:
	await _pistas(1)


func toma_n2() -> void:
	await _pistas(2)


func toma_n3() -> void:
	await _pistas(3)


func toma_medir() -> void:
	var e := await _al_duelo(3)
	for q in 3:
		Ajustes.graficos = q
		juego.aplicar_ajustes()
		for mira: bool in [false, true]:
			juego._cambiar_vista(Jugador.Vista.MIRA if mira else Jugador.Vista.VALLE)
			juego.jugador.postura = Jugador.Postura.AGACHADO if mira else Jugador.Postura.DE_PIE
			juego.jugador.aumento = 2
			await esperar(1.0)
			juego.jugador.mirar_a(e.rival.centro())
			for i in 4:
				await process_frame
			print("foto MEDIDA duelo calidad %d mira=%s %d triangulos %d llamadas" % [q, mira, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func toma_sitio_duelo() -> void:
	var e := await _al_duelo(3)
	juego.hud.hide()
	juego.jugador.en_mano.hide()
	soltar_ojo()
	var p := e.desde_el_boquete(0.2, 2.6) + Vector3(0, 1.9, 0)
	mirar(p, Vector3(420, 60, 60))
	await esperar(1.0)
	await guardar("31-sitio-duelo")
	var im := Image.load_from_file("res://salida/31-sitio-duelo.png")
	var alto := im.get_height()
	im = im.get_region(Rect2i((im.get_width() - alto * 3 / 2) / 2, 0, alto * 3 / 2, alto))
	im.resize(540, 360, Image.INTERPOLATE_LANCZOS)
	im.save_webp("res://fondos/sitios/duelo.webp", true, 0.82)


func toma_informe_duelo() -> void:
	var b := await _en_la_base()
	Principal.campana.operacion = &"duelo"
	b.ir(&"operaciones")
	await create_timer(1.6).timeout
	await guardar("31-informe")
	b._tocar(&"ver_terreno")
	await create_timer(0.8).timeout
	await guardar("31-informe-terreno")


## Un tiro suyo de verdad: el golpe cerca, la radio con la franja, y la hoja de lo que ve el observador.
func toma_golpe() -> void:
	var e := await _al_duelo(3)
	var r := e.rival
	juego._al_tocar(&"agacharse")
	await esperar(0.8)
	r.hace = Rival.Hace.APUNTA
	r.queda = 0.05
	await esperar(0.1)
	var d := r.ojos().distance_to(juego.jugador.ojos())
	await esperar(d / Duelo.BALA + 0.1)
	await guardar("31-golpe-1")
	await esperar(d / 343.0 - d / Duelo.BALA + 1.6)
	await guardar("31-golpe-2-radio")
