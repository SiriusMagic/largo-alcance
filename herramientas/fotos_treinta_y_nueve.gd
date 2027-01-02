extends "res://herramientas/fotos_treinta_y_ocho.gd"
## Capturas de la 0.39.0: la mochila en el suelo y los sacos terreros.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 1288x580 --fixed-fps 10 -s herramientas/fotos_treinta_y_nueve.gd -- <toma> ...


func _sacos(n := 80) -> void:
	while n > 0:
		juego.inventario.guardar(Objeto.nuevo(Sacos.ID, mini(n, 40)))
		n -= 40


## Una cámara aparte, en el sitio que se pida respecto a quien juega: (derecha, arriba, adelante).
func _desde(nombre: String, lugar: Vector3, foco := Vector3(0, 0.7, 0), fov := 50.0) -> void:
	var j := juego.jugador
	var giro := Basis(Vector3.UP, j.guinada)
	var antes := Ajustes.primera
	Ajustes.primera = false
	juego.hud.hide()
	var c := Camera3D.new()
	c.fov = fov
	juego.add_child(c)
	j.otra_camara = c
	c.look_at_from_position(j.global_position + giro * (lugar * Vector3(1, 1, -1)), j.global_position + giro * (foco * Vector3(1, 1, -1)))
	c.make_current()
	await esperar(0.6)
	await guardar(nombre)
	j.otra_camara = null
	c.queue_free()
	juego.hud.show()
	Ajustes.primera = antes
	await esperar(0.4)


func _listo() -> void:
	juego.sacos.tocar(&"poner")
	var n := 0
	while not juego.sacos.obra.is_empty() and n < 120:
		juego.vida.piernas = 100.0
		await esperar(0.5)
		n += 1


## Busca por los alrededores una pared o ventana real donde quepa la plataforma, y deja al jugador ahí.
func _ventana(minimo: float, maximo: float) -> bool:
	var j := juego.jugador
	j.set_physics_process(true)
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	var centros: Array[Vector3] = []
	for m in juego.mundo.find_children("*", "StaticBody3D", true, false):
		if m is Muralla:
			for f in m.get_children():
				if f is CollisionShape3D and f.shape is BoxShape3D and f.shape.size.y > 0.7 and maxf(f.shape.size.x, f.shape.size.z) > 1.4:
					centros.append(f.global_position)
	for i in 260:
		var en := centros[azar.randi() % centros.size()]
		var a := azar.randf() * TAU
		var de := en + Vector3(cos(a), 0, sin(a)) * 2.3
		de.y = juego._piso_en(Vector3(de.x, en.y, de.z)) + 0.04
		j.global_position = de
		j.velocity = Vector3.ZERO
		j.guinada = atan2(-(en.x - de.x), -(en.z - de.z))
		await physics_frame
		await physics_frame
		if juego.sacos.elegir(&"plataforma") and juego.sacos.plan.bien and juego.sacos.plan.nota == "" and juego.sacos.plan.filas >= minimo and juego.sacos.plan.filas <= maximo and juego.sacos.plan.escalera == 1 and (juego.sacos.plan.base as Transform3D).origin.distance_to(j.global_position) > 1.5 and j.global_position.distance_to(de) < 0.3:
			j.cabeceo = -0.38
			await esperar(0.5)
			return true
		juego.sacos.dejar()
	return false


func toma_mochila() -> void:
	await _salir(&"despejar")
	Ajustes.graficos = 2
	juego.aplicar_ajustes()
	con_arma(&"carabina")
	_sacos()
	juego.jugador.set_physics_process(true)
	await esperar(1.0)
	juego.hud.aviso = ""
	juego.hud.abrir_rueda(&"mochila")
	juego.hud._op = &"soltar"
	await esperar(0.6)
	juego.hud._op = &"soltar"
	await guardar("39-rueda")
	juego.hud.cerrar_rueda()
	juego.suelta.soltar()
	juego.jugador.guinada -= 0.9
	juego.jugador.cabeceo = -0.45
	await esperar(0.8)
	await guardar("39-mochila-suelo")
	await _desde("39-mochila-cerca", Vector3(1.9, 0.9, 1.1), Vector3(0.7, 0.25, -0.2), 34.0)
	await _desde("39-mochila-cerca2", Vector3(0.5, 0.9, -1.8), Vector3(0.7, 0.25, -0.2), 34.0)
	await _desde("39-mochila-afuera", Vector3(1.9, 1.3, 2.0), Vector3(0.3, 0.6, 0.0))
	var p := juego.jugador.global_position + Vector3(38, 0, 12)
	p.y = juego.mundo.altura(p.x, p.z) + 0.1
	juego.jugador.global_position = p
	var b := juego.inventario.fuera.lugar - p
	juego.jugador.guinada = atan2(-b.x, -b.z)
	juego.jugador.cabeceo = -0.05
	juego.hud.aviso = ""
	await esperar(1.0)
	await guardar("39-mochila-lejos")


func toma_plataforma() -> void:
	for d: Array in [[&"despejar", 4, 6, "casa"], [&"escombros", 3, 6, "ruina"]]:
		if not "todas" in OS.get_cmdline_user_args() and not String(d[3]) in OS.get_cmdline_user_args():
			continue
		await _salir(d[0])
		Ajustes.graficos = 2
		juego.aplicar_ajustes()
		juego.empunar(&"rifle")
		_sacos()
		if not await _ventana(d[1], d[2]):
			print("no hay sitio en ", d[0])
			continue
		var n: String = d[3]
		juego.hud.aviso = ""
		await esperar(0.8)
		await guardar("39-%s-1-antes" % n)
		juego.jugador.cabeceo = -0.2
		juego.sacos.tocar(&"poner")
		await esperar(8.0)
		juego.hud.aviso = ""
		await guardar("39-%s-2-obra" % n)
		await _desde("39-%s-3-afuera" % n, Vector3(2.2, 2.0, -2.4), Vector3(0, 0.6, 1.2), 65.0)
		juego.sacos.parar("")
		for q in juego.sacos.piezas:
			q.puestos = q.lugares.size()
			q.rehacer()
		await esperar(0.5)
		juego.jugador.cabeceo = 0.0
		juego.sacos.subirse(juego.sacos.piezas[-1])
		await esperar(3.0)
		juego.hud.aviso = ""
		await esperar(0.5)
		await guardar("39-%s-4-acostado" % n)
		await _desde("39-%s-5-de-lado" % n, Vector3(-2.4, 1.2, -0.6), Vector3(0, 0.2, 0.2), 60.0)
		await _desde("39-%s-6-atras" % n, Vector3(1.2, 1.6, -3.6), Vector3(0, 0.1, 0.4), 60.0)
		juego._cambiar_vista(Jugador.Vista.MIRA)
		await esperar(1.5)
		await guardar("39-%s-7-mira" % n)
		juego._cambiar_vista(Jugador.Vista.VALLE)


func toma_piezas() -> void:
	await _salir(&"despejar")
	Ajustes.graficos = 2
	juego.aplicar_ajustes()
	juego.empunar(&"rifle")
	var j := juego.jugador
	j.set_physics_process(true)
	# Un sitio plano cerca
	var base := j.global_position
	for i in 400:
		var q := base + Vector3((i * 37) % 160 - 80, 0, (i * 61) % 160 - 80)
		q.y = juego.mundo.altura(q.x, q.z) + 0.05
		j.global_position = q
		j.velocity = Vector3.ZERO
		await physics_frame
		await physics_frame
		_sacos(40 if juego.sacos.llevas() < 40 else 0)
		juego.sacos.elegir(&"tronera")
		if juego.sacos.plan.bien:
			break
	juego.sacos.dejar()
	for d: Array in [[&"tronera", Jugador.Postura.AGACHADO], [&"parapeto", Jugador.Postura.DE_PIE], [&"cama", Jugador.Postura.DE_PIE]]:
		if juego.sacos.llevas() < 30:
			_sacos(40)
		j.postura = d[1]
		await esperar(0.8)
		juego.sacos.elegir(d[0])
		juego.hud.aviso = ""
		await esperar(0.5)
		await guardar("39-%s-1-plan" % d[0])
		if not juego.sacos.plan.bien:
			print(d[0], " ", juego.sacos.plan.por)
		await _listo()
		await esperar(1.2)
		juego.hud.aviso = ""
		await guardar("39-%s-2-lista" % d[0])
		await _desde("39-%s-3-afuera" % d[0], Vector3(2.4, 1.7, -2.2), Vector3(0, 0.5, 0.9), 60.0)
		if d[0] == &"cama":
			juego.sacos.subirse(juego.sacos.piezas[-1])
			await esperar(2.5)
			await _desde("39-cama-4-acostado", Vector3(2.6, 1.0, 0.3), Vector3(0, 0.1, 0.1), 50.0)
		while not juego.sacos.piezas.is_empty():
			juego.sacos._borrar(juego.sacos.piezas[0])
		await esperar(0.5)


func toma_objeto() -> void:
	await _salir(&"despejar")
	_sacos(80)
	juego._al_tocar(&"mochila")
	await esperar(1.5)
	await guardar("39-lista")
