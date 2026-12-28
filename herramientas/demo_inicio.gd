extends "res://herramientas/demo.gd"
## Video y capturas del valle, la mochila y los guardias:
##   godot --path . --fixed-fps 30 --write-movie salida/inicio.avi -s herramientas/demo_inicio.gd -- capturas


func girar(hasta: float, dura: float) -> void:
	var j := juego.jugador
	var antes := j.guinada
	var pasos := ceili(dura * 30.0)
	for i in pasos:
		j.guinada = lerpf(antes, hasta, smoothstep(0.0, 1.0, float(i + 1) / pasos))
		await process_frame


## Empuja la palanca con el pulgar. `fuerza` 1 es el borde; más de 1,45 fija la carrera.
func empujar(rumbo: Vector2, fuerza: float, dura: float) -> void:
	var c := juego.hud.palanca_base()
	dedo(0, c, true)
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = c + rumbo.normalized() * 125.0 * fuerza
	juego.hud._input(e)
	await esperar(dura)
	dedo(0, e.position, false)


func en_mochila(p: Vector2, baja: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 3
	e.position = p
	e.pressed = baja
	juego.pantalla_mochila._input(e)


func tocar_mochila(id: StringName) -> void:
	var p := (juego.pantalla_mochila._botones[id] as Rect2).get_center()
	en_mochila(p, true)
	await esperar(0.1)
	en_mochila(p, false)


func celda(c: Contenedor, donde: Vector2i) -> Vector2:
	var p := juego.pantalla_mochila
	for zona: Array in p._zonas:
		if zona[0] == c:
			return (zona[1] as Vector2) + (Vector2(donde) + Vector2.ONE * 0.5) * p._celda
	return Vector2.ZERO


func llevar(de: Contenedor, desde: Vector2i, a: Contenedor, hasta: Vector2i, dura := 0.8) -> void:
	var p0 := celda(de, desde)
	var p1 := celda(a, hasta)
	en_mochila(p0, true)
	await esperar(0.15)
	var pasos := ceili(dura * 30.0)
	var antes := p0
	for i in pasos:
		var p := p0.lerp(p1, smoothstep(0.0, 1.0, float(i + 1) / pasos))
		var e := InputEventScreenDrag.new()
		e.index = 3
		e.position = p
		e.relative = p - antes
		juego.pantalla_mochila._input(e)
		antes = p
		await process_frame
	await esperar(0.15)
	en_mochila(p1, false)


func correr() -> void:
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	DirAccess.remove_absolute(Principal.ARCHIVO)
	Principal.campana = Campana.new()
	Principal.en_base = false
	juego = (load("res://juego/principal.tscn") as PackedScene).instantiate()
	root.add_child(juego)
	var j := juego.jugador
	var inv := juego.inventario
	await esperar(0.2)
	j.guinada = 0.0
	j.cabeceo = -0.06
	await esperar(1.3)
	await foto("1-valle")
	# Hasta la mochila abandonada: despacio y corriendo
	var hacia := inv.bultos[0].lugar - j.global_position
	await girar(atan2(-hacia.x, -hacia.z), 0.6)
	await empujar(Vector2(0, -1), 1.0, 1.0)
	while j.global_position.distance_to(inv.bultos[0].lugar) > 1.9:
		dedo(0, juego.hud.palanca_base(), true)
		juego.hud.palanca = Vector2(0, -0.8)
		await process_frame
	dedo(0, juego.hud.palanca_base(), false)
	await esperar(0.5)
	await foto("2-registrar")
	await tocar(&"registrar")
	var p := juego.pantalla_mochila
	var ajena: Contenedor = inv.bultos[0].dentro
	await esperar(2.2)
	ajena.vistos = 5
	await foto("3-buscar")
	while not ajena.buscado:
		await process_frame
	await esperar(0.4)
	# El abrigo enrollado y la cantimplora, a la mochila propia
	for o: Objeto in ajena.objetos.duplicate():
		if o.id == &"abrigo":
			en_mochila(celda(ajena, o.celda), true)
			en_mochila(celda(ajena, o.celda), false)
			await esperar(0.4)
			await tocar_mochila(&"hacer_doblar")
			await esperar(0.5)
			await llevar(ajena, o.celda, inv.mochila, Vector2i(5, 2))
	await esperar(0.4)
	await tocar_mochila(&"ventana_x")
	await esperar(0.5)
	# La mochila de repuesto
	en_mochila(celda(inv.mochila, Vector2i(2, 2)), true)
	en_mochila(celda(inv.mochila, Vector2i(2, 2)), false)
	await esperar(1.0)
	await foto("4-mochila")
	await tocar_mochila(&"riel_medicina")
	await esperar(0.9)
	await foto("5-filtro")
	await tocar_mochila(&"riel_todo")
	await tocar_mochila(&"pestana_vida")
	await esperar(1.0)
	await foto("6-vida")
	await tocar_mochila(&"pestana_mapa")
	await esperar(1.0)
	await foto("7-mapa")
	await tocar_mochila(&"cerrar")
	await esperar(0.4)
	# Carrera fija hacia el valle
	await girar(0.0, 0.5)
	await empujar(Vector2(0, -1), 1.6, 0.4)
	await esperar(1.6)
	await foto("8-carrera")
	juego.hud.carrera = false
	await esperar(0.5)
	await guardias()
	quit()


## Los guardias: marcar uno de lejos, acercarse a otro, que oiga la carrera y que dispare.
func guardias() -> void:
	var j := juego.jugador
	var p := juego.patrullas
	var a := p.guardias[3]
	var b := p.guardias[4]
	juego.hud.palanca = Vector2.ZERO
	# Uno en el camino, a unos 300 m, y un tiro
	await tocar(&"agacharse")
	var q := Vector3(Mundo.camino(560.0) + 9.0, 0, 560.0)
	a.global_position = Vector3(q.x, juego.mundo.altura(q.x, q.z), q.z)
	await arrastrar_a(a.centro(), 0.9, true)
	await esperar(0.8)
	await foto("9-agachado")
	await tocar(&"telemetro")
	await arrastrar_a(a.centro(), 0.6)
	await tocar(&"medir")
	await esperar(1.0)
	await foto("10-marcado")
	await tocar(&"salir")
	await tocar(&"mira")
	await tocar(&"mas")
	juego.torreta = snappedf(juego.hud.correccion_ideal, 0.1)
	await arrastrar_a(a.centro(), 0.8)
	await esperar(0.5)
	j.mirar_a(a.centro())
	await foto("11-mira")
	await tocar(&"disparar")
	await esperar(2.2)
	await foto("12-abatido")
	await tocar(&"salir")
	await tocar(&"agacharse")
	# Corte: por la espalda de otro, primero despacio y luego corriendo
	b.estado = Guardia.Estado.PATRULLA
	b.sospecha = 0.0
	b._espera = 6.0
	q = Vector3(Mundo.camino(380.0) + 6.0, 0, 380.0)
	b.global_position = Vector3(q.x, juego.mundo.altura(q.x, q.z), q.z)
	b.rotation.y = 0.0
	q.z += 52.0
	j.global_position = Vector3(q.x, juego.mundo.altura(q.x, q.z) + 0.1, q.z)
	j.velocity = Vector3.ZERO
	j.guinada = 0.0
	j.cabeceo = -0.05
	await esperar(0.6)
	await empujar(Vector2(0, -1), 0.45, 1.6)
	await foto("13-despacio")
	b._espera = 6.0
	await empujar(Vector2(0, -1), 1.6, 0.4)
	var tope := 90
	while b.estado == Guardia.Estado.PATRULLA and tope > 0:
		tope -= 1
		await process_frame
	await foto("14-sospecha")
	juego.hud.carrera = false
	tope = 240
	while b.estado != Guardia.Estado.ALERTA and tope > 0:
		tope -= 1
		await process_frame
	await esperar(0.7)
	await foto("15-alerta")
	tope = 240
	while juego.vida.salud > 90.0 and tope > 0:
		tope -= 1
		await process_frame
	await foto("16-herido")
	await tocar(&"acostarse")
	await esperar(2.5)
	await foto("17-acostado")
