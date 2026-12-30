extends "res://herramientas/demo_paisaje.gd"
## Tomas de la 0.17.0:  godot --path . --fixed-fps 15 --write-movie salida/x.avi -s herramientas/demo_diecisiete.gd -- comer|curar|cama|campo|base

func _con(id: StringName) -> void:
	var v := juego.vida
	v.agua = 40.0
	v.comida = 40.0
	v.zonas[&"torax"] = 30.0
	v.descanso = 40.0
	var o := Objeto.nuevo(id)
	juego.inventario.guardar(o)
	juego.consumir(o)
	while juego.usando():
		await process_frame
	await esperar(0.5)


func _listo() -> void:
	fps = 15.0
	await llegar(&"despejar", 0.0, 1070.0)
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	juego.inventario.mochila.objetos.clear()
	juego.vida.torcedura = 40.0
	Ajustes.primera = true


func toma_comer() -> void:
	await _listo()
	await _con(&"lata")
	await _con(&"botella")


func toma_curar() -> void:
	await _listo()
	for id: StringName in [&"analgesico", &"botiquin", &"inyector_fuerza"]:
		await _con(id)


func toma_cama() -> void:
	await _listo()
	juego.jugador.cabeceo = -0.5
	juego.inventario.guardar(Objeto.nuevo(&"saco"))
	await _con(&"colchoneta")
	Ajustes.primera = false
	juego.descansar_en_cama()
	await esperar(4.4)
	juego.recoger_cama()
	juego.jugador.cambiar_postura(Jugador.Postura.DE_PIE)
	juego.jugador.cabeceo = -0.05
	await esperar(0.6)
	await _con(&"botella")


func toma_campo() -> void:
	fps = 15.0
	await llegar(&"despejar", 0.0, 1070.0)
	Ajustes.primera = true
	juego._al_tocar(&"senas")
	await esperar(1.2)
	juego._al_tocar(&"orden_francotirar")
	await esperar(1.6)
	var j := juego.jugador
	juego._al_tocar(&"mira")
	await esperar(0.6)
	for x: Guardia in juego.patrullas.guardias:
		if x.visible and x.hay_linea(j.ojos()):
			j.mirar_a(x.centro())
			break
	await esperar(0.8)
	juego._al_tocar(&"marcar")
	await esperar(2.6)
	juego._al_tocar(&"mira")
	await esperar(0.5)
	# Un tiro a una roca
	var piedra := Vector4.ZERO
	for c: Vector2i in juego.mundo._piedras:
		for r: Vector4 in juego.mundo._piedras[c]:
			var d := Vector3(r.x, r.y, r.z).distance_to(j.ojos())
			if r.w > 1.6 and d > 60.0 and d < 160.0 and r.w > piedra.w:
				var g := juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(j.ojos(), Vector3(r.x, r.y + r.w * 0.3, r.z), 1))
				if not g.is_empty() and (g.position as Vector3).distance_to(Vector3(r.x, r.y, r.z)) < r.w + 0.3:
					piedra = r
	if piedra != Vector4.ZERO:
		j.mirar_a(Vector3(piedra.x, piedra.y + piedra.w * 0.3, piedra.z))
		await esperar(0.6)
		juego._al_tocar(&"mira")
		await esperar(0.8)
		juego.disparar()
		await esperar(2.2)


func toma_base() -> void:
	fps = 15.0
	var c := Campana.de_texto(FileAccess.get_file_as_string("res://pruebas/partidas/0.16.0.txt"))
	c.presupuesto = 340000
	Principal.campana = c
	Principal.en_base = true
	juego = (load("res://juego/principal.tscn") as PackedScene).instantiate()
	root.add_child(juego)
	var b := juego.base
	await esperar(1.0)
	b.ir(&"personaje", &"rapido")
	await esperar(2.2)
	b.abrir_cuadro(&"medallon")
	await esperar(2.0)
	b.ir(&"personaje", &"equipamiento")
	await esperar(2.2)
	b.ir(&"suministros")
	for cual: StringName in [&"ligera", &"subfusil", &"chalecos", &"mochilas", &"auriculares", &"farmacos"]:
		b.categoria = cual
		await esperar(1.5)
	b.articulo = &"inyector_fuerza"
	b.modal = &"ficha"
	await esperar(2.0)
