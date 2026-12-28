extends "res://herramientas/demo.gd"
## Video y capturas de la pantalla inicial:
##   godot --path . --fixed-fps 30 --write-movie salida/inicio.avi -s herramientas/demo_inicio.gd -- capturas


func girar(hasta: float, dura: float) -> void:
	var j := juego.jugador
	var antes := j.guinada
	var pasos := ceili(dura * 30.0)
	for i in pasos:
		j.guinada = lerpf(antes, hasta, smoothstep(0.0, 1.0, float(i + 1) / pasos))
		await process_frame


func correr() -> void:
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	DirAccess.remove_absolute(Principal.ARCHIVO)
	juego = (load("res://juego/principal.tscn") as PackedScene).instantiate()
	root.add_child(juego)
	var j := juego.jugador
	await esperar(0.2)
	j.guinada = 0.0
	j.cabeceo = -0.05
	await esperar(1.6)
	await foto("1-inicio")
	await girar(-0.75, 1.8)
	await esperar(0.3)
	await girar(0.45, 2.2)
	await caminar(Vector2(-0.25, -0.97), 1.6)
	await esperar(0.5)
	await foto("2-caminar")
	await tocar(&"agacharse")
	await esperar(1.3)
	await foto("3-agachado")
	await tocar(&"acostarse")
	await esperar(1.6)
	await foto("4-acostado")
	await tocar(&"acostarse")
	await esperar(1.0)
	await tocar(&"provisiones")
	await esperar(1.0)
	await tocar(&"usar_agua")
	await esperar(1.0)
	await foto("5-provisiones")
	await tocar(&"seguir")
	await esperar(0.9)
	await tocar(&"menu")
	await esperar(1.0)
	await foto("6-menu")
	await tocar(&"seguir")
	await girar(0.0, 1.0)
	await tocar(&"telemetro")
	await esperar(1.2)
	await foto("7-telemetro")
	await tocar(&"salir")
	await esperar(1.0)
	quit()
