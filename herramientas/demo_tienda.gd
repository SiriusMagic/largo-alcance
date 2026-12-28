extends "res://herramientas/demo_base.gd"
## Video y capturas de la tienda, el agua y la salida de noche:
##   godot --path . --fixed-fps 30 --write-movie salida/tienda.avi -s herramientas/demo_tienda.gd -- capturas


func poner(p: Vector2, mira: Vector2, cabeceo := -0.08) -> void:
	var j := juego.jugador
	j.position = Vector3(p.x, juego.mundo.altura(p.x, p.y) + 0.1, p.y)
	j.guinada = atan2(p.x - mira.x, p.y - mira.y)
	j.cabeceo = cabeceo


## Dónde se ve una cosa del depósito con el filtro puesto.
func en_vista(id: StringName) -> Vector2:
	for z: Array in b._zonas:
		if z[0] == Principal.campana.deposito:
			for o: Objeto in b._vista:
				if o.id == id:
					return (z[1] as Vector2) + (Vector2(b._vista[o]) + Vector2(o.medida()) * 0.5) * (z[2] as float)
	return Vector2.ZERO


func correr() -> void:
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	DirAccess.remove_absolute(Principal.ARCHIVO)
	var c := Campana.new()
	c.lluvia = false
	Principal.campana = c
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	await esperar(0.8)
	b.categoria = &"precision"
	await pulsar(&"ir_suministros", 1.2)
	await foto("tienda-1-rifles")
	var n := 2
	for cual: StringName in [&"fusiles", &"pistolas", &"cuchillos", &"cargadores", &"municion", &"cascos", &"chalecos", &"medicina", &"comida", &"telemetros", &"descanso"]:
		# La lista de estantes baja sola hasta el que toca
		b.corrido[&"categorias"] = maxf(0.0, PantallaBase.CATEGORIAS.map(func(x: Array) -> StringName: return x[0]).find(cual) * 80.0 - 500.0)
		await process_frame
		await pulsar(StringName("categoria_" + cual), 0.75)
		await foto("tienda-%d-%s" % [n, cual])
		n += 1
	b.corrido[&"categorias"] = 80.0
	await process_frame
	await pulsar(&"categoria_fusiles", 0.4)
	await pulsar(&"articulo_escopeta", 1.3)
	await foto("tienda-13-ficha")
	await pulsar(&"pedir", 0.8)
	if b.modal != &"":
		await pulsar(&"cerrar_modal", 0.3)
	await pulsar(&"volver", 0.3)
	await pulsar(&"ir_personaje", 0.8)
	await pulsar(&"filtro_armas", 0.5)
	await llevar(en_vista(&"escopeta"), en_ranura(c.inventario.colgada), 0.6)
	await foto("tienda-14-equipado")
	await pulsar(&"volver", 0.3)
	await pulsar(&"ir_operaciones", 0.7)
	await pulsar(&"operacion_infiltrar", 1.8)
	await foto("noche-1-operaciones")
	await pulsar(&"desplegar", 0.8)
	var p := (b._botones[&"confirmar"] as Rect2).get_center()
	c.inventario.mochila.guardar(Objeto.nuevo(&"botella_vacia"))
	toque(p, true)
	toque(p, false)
	await escena()
	juego.poner_lluvia(Clima.Lluvia.NADA)
	var j := juego.jugador
	await esperar(5.4)
	await foto("noche-2-llega")
	await esperar(3.4)
	await foto("noche-3-baja")
	await esperar(2.2)
	await foto("noche-4-camina")
	juego.hud.carrera = true
	await esperar(0.6)
	juego._al_tocar(&"marcha")
	await esperar(3.0)
	juego.hud.carrera = false
	var f: Vector3 = juego.mundo.fuentes[1]
	poner(Vector2(f.x - 4.0, f.z + 12.0), Vector2(f.x + 1.0, f.z), -0.16)
	await esperar(0.9)
	juego._al_tocar(&"llenar")
	await esperar(1.4)
	await foto("noche-5-agua")
	poner(Operaciones.PUNTO_DE_TIRO, Operaciones.JEFE, -0.03)
	await esperar(1.0)
	juego._al_tocar(&"acostarse")
	await esperar(1.0)
	var g := juego.patrullas.jefe
	g._espera = 90.0
	juego._al_tocar(&"telemetro")
	j.aumento = 2
	j.mirar_a(g.centro() + Vector3(9, 5, 0))
	for i in 24:
		j.mirar_a(g.centro() + Vector3(9, 5, 0) * (1.0 - smoothstep(0.0, 1.0, (i + 1) / 24.0)))
		await process_frame
	juego._al_tocar(&"medir")
	await esperar(1.4)
	await foto("noche-6-telemetro")
	juego._al_tocar(&"mira")
	j.aumento = 3
	juego.foco = 2000.0
	j.mirar_a(g.centro())
	await esperar(0.5)
	var hasta := Balistica.correccion(g.centro().distance_to(j.ojos()))
	for i in 36:
		juego.torreta = snappedf(hasta * (i + 1) / 36.0, 0.1)
		await process_frame
	juego.torreta = hasta
	await esperar(0.6)
	j.mirar_a(g.centro())
	await foto("noche-7-mira")
	juego.disparar()
	await esperar(6.2)
	await foto("noche-8-abatido")
	await esperar(0.5)
	quit()
