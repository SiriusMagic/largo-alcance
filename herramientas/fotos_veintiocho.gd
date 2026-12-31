extends "res://herramientas/fotos_veintitres.gd"
## Capturas de la 0.28.0: la mira con escala y un enemigo de pie a cada distancia.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 2576x1159 --fixed-fps 10 -s herramientas/fotos_veintiocho.gd -- <toma> ...


## Un sitio a esa distancia que se vea entero desde los ojos, sin nada delante.
func a_metros(d: float) -> Vector3:
	var j := juego.jugador
	var esp := j.get_world_3d().direct_space_state
	var mejor := Vector3.INF
	for paso in 240:
		var a := (paso / 240.0) * TAU
		var p := Vector3(j.position.x + cos(a) * d, 0, j.position.z + sin(a) * d)
		p.y = juego.mundo.altura(p.x, p.z)
		var claro := true
		for h: float in [0.12, 0.6, 1.8]:
			for lado: float in [-1.2, 0.0, 1.2]:
				var va := Vector3(-sin(a), 0, cos(a)) * lado
				claro = claro and esp.intersect_ray(PhysicsRayQueryParameters3D.create(j.ojos(), p + va + Vector3(0, h, 0), 1)).is_empty()
		if claro and (mejor == Vector3.INF or p.y < mejor.y):
			mejor = p
	return mejor


## Pone la mira para que los pies de `g` caigan en la línea de abajo y la cabeza bajo la marca de esos metros.
func medir_con(g: Guardia, metros: float) -> void:
	var j := juego.jugador
	var q := Reticula.en_la_curva(metros)
	j.mirar_a(g.global_position)
	# La línea está por debajo del centro y a la izquierda: la vista sube y gira
	j.cabeceo += Reticula.BASE_Y * Balistica.MIL
	j.guinada += q.x * Balistica.MIL / cos(j.cabeceo)


func _uno(d: float) -> Guardia:
	var g: Guardia = juego.patrullas.guardias[0]
	for otro in juego.patrullas.guardias:
		if otro != g:
			otro.hide()
	g.show()
	g.global_position = a_metros(d)
	g.look_at(juego.jugador.global_position * Vector3(1, 0, 1) + Vector3(0, g.global_position.y, 0))
	return g


func toma_escala() -> void:
	await _salir(&"despejar")
	var de := OS.get_environment("DESDE").split_floats(",") if OS.has_environment("DESDE") else PackedFloat64Array([70, 830])
	poner(Vector2(de[0], de[1]), Vector2(-60, 400), 0.0)
	juego.clima.grados = 5
	juego.jugador.set_physics_process(true)
	Ajustes.sabe_medir = true
	await _con(&"mira_4")
	for d: float in [200.0, 400.0, 600.0]:
		var g := _uno(d)
		print(d, " ", g.global_position, " a ", g.global_position.distance_to(juego.jugador.ojos()))
		medir_con(g, d)
		await esperar(1.5)
		medir_con(g, d)
		await esperar(0.3)
		await guardar("28-%d" % int(d))
		(await _vidrio_solo()).save_png("res://salida/28-%d-vidrio.png" % int(d))


func toma_ayuda() -> void:
	await _salir(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), 0.0)
	Ajustes.sabe_medir = false
	await _con(&"mira_4")
	juego.jugador.mirar_a(Vector3(-30, juego.mundo.altura(-30, 300) + 2.0, 300))
	await esperar(0.5)
	await guardar("28-pantalla")
	juego._al_tocar(&"como_medir")
	await esperar(0.5)
	await guardar("28-ayuda")


func toma_tienda() -> void:
	var b := await _en_la_base()
	b.ir(&"armero")
	b.ver_arma(juego.inventario.puesto)
	await create_timer(1.0).timeout
	b.tocar_pieza(&"mira")
	await create_timer(1.0).timeout
	await guardar("28-taller")


## De noche sin visor y por la térmica: que la escala se lea.
func toma_noche() -> void:
	await _salir(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), 0.0)
	Principal.campana.minutos += 13 * 60
	juego.poner_hora(Principal.campana.hora())
	Ajustes.sabe_medir = true
	await _con(&"mira_4")
	var g := _uno(400.0)
	medir_con(g, 400.0)
	await esperar(1.0)
	medir_con(g, 400.0)
	await esperar(0.3)
	var son: Array[Image] = [await _vidrio_solo()]
	juego.inventario.clip.objetos.clear()
	juego.inventario.clip.poner(Objeto.nuevo(&"clip_termico"), Vector2i.ZERO)
	juego.vida.pila_gafas = 100.0
	juego._al_tocar(&"gafas")
	await esperar(0.7)
	son.append(await _vidrio_solo())
	_en_hoja(son, 2, "28-noche")
