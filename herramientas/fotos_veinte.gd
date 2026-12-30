extends "res://herramientas/fotos_diecinueve.gd"
## Capturas de la 0.20.0. Igual que las de la 0.19.0: xvfb-run ... -s herramientas/fotos_veinte.gd -- <toma> ...


func _llega(op: StringName, minutos := 10 * 60) -> void:
	await llegar(op, 38.0, 700.0, minutos)
	Ajustes.primera = true
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	juego.patrullas.set_physics_process(false)
	for g in juego.patrullas.guardias:
		g.set_physics_process(false)
		g.position.y -= 300.0
	await esperar(1.0)


## Una pared recibiendo: adobe por fuera, por dentro y con el boquete.
func toma_paredes() -> void:
	await _llega(&"despejar")
	var casa := juego.mundo.casas[1]
	var espacio := casa.get_world_3d().direct_space_state
	soltar_ojo()
	var de := casa.to_global(Vector3(-9.0, 1.6, 3.4))
	var a := casa.to_global(Vector3(-3.8, 1.3, 0.9))
	var tira := func(n: int, bala: StringName, y: float, z: float, abre: float) -> void:
		for i in n:
			var p := casa.to_global(Vector3(-20.0, y + randf_range(-abre, abre), z + randf_range(-abre, abre)))
			Muralla.seguir(espacio, p, (casa.global_basis.x).normalized(), 26.0, bala, 1)
			await physics_frame
	seed(5)
	mirar(de, a)
	await tira.call(9, &"c39", 1.5, 1.2, 0.5)
	await esperar(0.2)
	await guardar("20-pared-polvo")
	await esperar(2.0)
	await guardar("20-pared-huecos")
	await tira.call(9, &"c39", 1.5, 1.2, 0.35)
	await esperar(2.5)
	await guardar("20-pared-boquete")
	await tira.call(26, &"c39", 1.4, 0.9, 0.7)
	await esperar(2.5)
	await guardar("20-pared-rota")
	mirar(casa.to_global(Vector3(0.6, 1.6, 0.2)), a)
	await esperar(0.5)
	await guardar("20-pared-adentro")
	juego.estallar(casa.to_global(Vector3(-4.6, 0.8, -1.4)), 5.0, false)
	await esperar(3.0)
	mirar(de, a)
	await esperar(0.3)
	await guardar("20-pared-granada")
