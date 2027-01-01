extends "res://herramientas/fotos_veintinueve.gd"
## Capturas de la 0.38.0: las miras de cada arma y el bípode.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 1288x580 --fixed-fps 10 -s herramientas/fotos_treinta_y_ocho.gd -- <toma> ...


func con_mira(arma: StringName, mira: StringName) -> void:
	con_arma(arma)
	var o := juego.inventario.cargado(juego.arma)
	o.mira = mira
	juego.vestir()
	juego._cambio = 0.0


## Una hoja por clase: cada mira que admite esa arma, apuntando.
func _hoja_de_miras(arma: StringName) -> void:
	var miras: Array = [&""] + (Miras.de(arma) as Array)
	var hoja: Image = null
	for i in miras.size():
		juego.apuntar(false)
		con_mira(arma, miras[i])
		poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
		juego.hud.aviso = ""
		await esperar(0.6)
		juego.apuntar(true)
		await esperar(1.4)
		var im: Image = await _imagen()
		if hoja == null:
			hoja = Image.create(im.get_width() * 2, im.get_height() * ceili(miras.size() / 2.0), false, im.get_format())
		hoja.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(im.get_width() * (i % 2), im.get_height() * (i / 2)))
	juego.apuntar(false)
	hoja.save_jpg("res://salida/38-miras-%s.jpg" % arma, 0.88)
	print("hoja ", arma)


func toma_miras() -> void:
	await _campo(false)
	for id: StringName in _pedidas([&"carabina", &"fusil_762", &"fusil_viejo", &"fusil_bullpup", &"carabina_corta", &"subfusil", &"subfusil_45", &"subfusil_compacto", &"ametralladora", &"ametralladora_762", &"escopeta", &"escopeta_auto", &"escopeta_doble", &"carabina_palanca", &"pistola", &"pistola_45", &"pistola_chica", &"revolver", &"pistola_sil"] as Array[StringName]):
		await _hoja_de_miras(id)


## Las que llevan los rifles de precisión sin aumento, y la 4-8.
func toma_rifle() -> void:
	await _campo(false)
	for id: StringName in [&"hierro", &"punto_rojo", &"mira_8"]:
		await _con(id)
		await guardar("38-rifle-%s" % id)


## Con la cámara corporal, el arma corrida a los lados: el punto sigue sobre a donde va el tiro.
func toma_corporal() -> void:
	await _campo()
	for mira: StringName in [&"", &"holografica"]:
		con_mira(&"carabina", mira)
		juego.jugador.set_physics_process(true)
		juego.apuntar(true)
		await esperar(1.2)
		for d: float in [1.4, -2.6]:
			await arrastrar(d, 0.6 * signf(d))
			await guardar("38-corporal-%s-%s" % ["fabrica" if mira == &"" else mira, "izq" if d > 0.0 else "der"])
		juego.apuntar(false)
		await esperar(0.5)


func _de_lado(nombre: String, cerca := 1.7, sube := 0.35) -> void:
	var j := juego.jugador
	juego.hud.hide()
	Ajustes.primera = false
	var c := Camera3D.new()
	c.fov = 40.0
	juego.add_child(c)
	j.otra_camara = c
	var va := Basis(Vector3.UP, j.guinada) * Vector3.FORWARD
	var lado := va.cross(Vector3.UP)
	var foco := j.ojos() + va * 0.55 - Vector3(0, 0.15, 0)
	c.look_at_from_position(foco + lado * cerca + va * 0.5 + Vector3(0, sube, 0), foco)
	c.make_current()
	await esperar(0.6)
	await guardar(nombre)
	j.otra_camara = null
	c.queue_free()
	Ajustes.primera = true
	juego.hud.show()
	j._actualizar_camaras()
	j.camara_activa().make_current()
	await esperar(0.4)


func _apoyo(nombre: String) -> void:
	juego.hud.aviso = ""
	await esperar(1.4)
	print(nombre, " apoyado ", juego.cobijo.apoyado, " ", Cobijo.Sobre.keys()[juego.cobijo.sobre], " patas ", juego.jugador.en_mano.patas().puntas() if juego.jugador.en_mano.patas() != null else [], " punto ", juego.cobijo.punto)
	await guardar(nombre)
	juego.apuntar(true)
	await esperar(1.2)
	await guardar(nombre + "-apunta")
	juego.apuntar(false)
	await esperar(0.4)
	await _de_lado(nombre + "-lado")


func toma_suelo() -> void:
	await _campo(false)
	juego.jugador.set_physics_process(true)
	for id: StringName in [&"ametralladora", &"rifle"]:
		if id == &"rifle":
			juego.empunar(&"rifle")
		else:
			con_arma(id)
		juego.jugador.postura = Jugador.Postura.ACOSTADO
		await _apoyo("38-suelo-%s" % id)


## Busca en el mapa de verdad un borde de esa clase (roca, muro o ventana) donde se apoye, y deja al jugador ahí.
func _buscar_borde(clase: String) -> bool:
	var j := juego.jugador
	j.set_physics_process(true)
	var tope := 0
	for f: CollisionShape3D in juego.mundo.find_children("*", "CollisionShape3D", true, false):
		var en := f.global_position
		var suelo := juego.mundo.altura(en.x, en.z)
		if clase == "roca" and not f.shape is SphereShape3D or clase == "muro" and not f.shape is BoxShape3D:
			continue
		var alto := 0.0
		var puntos: Array = []
		if f.shape is SphereShape3D:
			var r := (f.shape as SphereShape3D).radius
			alto = en.y + r - suelo
			for k in 4:
				puntos.append([en + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 4.0) * (r + 0.42), en])
		elif f.shape is BoxShape3D:
			var b := (f.shape as BoxShape3D).size
			alto = en.y + b.y * 0.5 - suelo
			if absf(f.global_basis.y.normalized().y) < 0.95 or maxf(b.x, b.z) < 1.0:
				continue
			for s: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
				var va := f.global_basis.orthonormalized() * s
				puntos.append([en + va * (absf(s.x) * b.x * 0.5 + absf(s.z) * b.z * 0.5 + 0.55), en])
		if alto < 0.6 or alto > 1.50:
			continue
		tope += 1
		if tope > 60:
			return false
		for p: Array in puntos:
			var de: Vector3 = p[0]
			de.y = juego.mundo.altura(de.x, de.z) + 0.05
			for postura in [Jugador.Postura.AGACHADO, Jugador.Postura.DE_PIE]:
				j.global_position = de
				j.velocity = Vector3.ZERO
				j.postura = postura
				var va: Vector3 = p[1] - de
				j.guinada = atan2(-va.x, -va.z)
				j.cabeceo = 0.0
				await esperar(0.5)
				if juego.cobijo.apoyado and juego.cobijo.sobre == Cobijo.Sobre.BORDE:
					print(clase, " alto ", alto, " en ", de, " postura ", postura)
					return true
	return false


func toma_bordes() -> void:
	for clase: String in _pedidas([&"roca", &"muro"] as Array[StringName]):
		await _salir(&"escombros" if clase == "muro" else &"despejar")
		Ajustes.corporal = false
		juego.aplicar_ajustes()
		juego.clima.fijo = true
		juego.patrullas.set_physics_process(false)
		con_arma(&"ametralladora")
		if await _buscar_borde(clase):
			await _apoyo("38-%s-ametralladora" % clase)
		else:
			print("sin ", clase)


## La repisa de una ruina con la ametralladora, que antes no se apoyaba.
func toma_ventana() -> void:
	await _salir(&"escombros")
	Ajustes.corporal = false
	juego.aplicar_ajustes()
	juego.clima.fijo = true
	juego.patrullas.set_physics_process(false)
	con_arma(&"ametralladora")
	var b := juego.mundo.ruinas[3].troneras[0]
	var j := juego.jugador
	j.set_physics_process(true)
	j.global_position = b.centro - Vector3(b.sale.x, 0, b.sale.y) * 1.35 + Vector3(0, 0.05, 0)
	j.postura = Jugador.Postura.AGACHADO
	j.guinada = atan2(-b.sale.x, -b.sale.y)
	j.cabeceo = 0.0
	await _apoyo("38-ventana-ametralladora")


func toma_taller_miras() -> void:
	var b := await _en_la_base()
	b.ir(&"armero")
	for id: StringName in _pedidas([&"fusil_762", &"pistola", &"rifle_308"] as Array[StringName]):
		var o := Objeto.nuevo(id).completar()
		if Armeria.ARMAS[id].ranura != &"principal":
			o.mira = Miras.de(id)[-1]
		Principal.campana.deposito.guardar(o)
		Principal.campana.vitrina.append(id)
		b.ver_arma(o)
		await create_timer(1.0).timeout
		b.tocar_pieza(&"mira")
		await create_timer(1.0).timeout
		await guardar("38-taller-%s" % id)


func toma_noche() -> void:
	await _campo(false)
	juego.campana.minutos = 22 * 60
	juego.poner_hora(juego.campana.hora())
	for m: StringName in [&"punto_rojo", &"holografica", &"mira_14"]:
		con_mira(&"fusil_762", m)
		juego.apuntar(true)
		await esperar(1.3)
		await guardar("38-noche-%s" % m)
		juego.apuntar(false)
		await esperar(0.3)
