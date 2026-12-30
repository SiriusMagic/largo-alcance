extends "res://herramientas/demo_paisaje.gd"
## Capturas de la 0.19.0, a la proporción del teléfono (2576x1159):
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 1288x580 --fixed-fps 10 -s herramientas/fotos_diecinueve.gd -- <toma> ...

const LARGAS: Array[StringName] = [&"carabina", &"fusil_762", &"fusil_viejo", &"subfusil", &"fusil_bullpup", &"carabina_corta", &"carabina_palanca", &"subfusil_45", &"subfusil_compacto", &"ametralladora", &"ametralladora_762", &"escopeta", &"escopeta_auto", &"escopeta_doble"]
const RIFLES: Array[StringName] = [&"rifle", &"rifle_308", &"rifle_300", &"rifle_50", &"rifle_50_auto", &"rifle_monte", &"rifle_tirador"]
const CORTAS: Array[StringName] = [&"pistola", &"pistola_45", &"pistola_chica", &"revolver", &"pistola_sil"]


func correr() -> void:
	fps = 10.0
	await super()


func _imagen() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


## Pone esa arma en la mano.
func con_arma(id: StringName) -> void:
	var inv := Principal.campana.inventario
	var ranura: StringName = Armeria.ARMAS[id].ranura
	var c: Contenedor = inv.pistolera if ranura == &"pistola" else inv.colgada
	c.objetos.clear()
	c.poner(Objeto.nuevo(id).completar(), Vector2i.ZERO)
	juego.vestir()
	juego.empunar(&"rifle")
	juego.empunar(&"pistola" if ranura == &"pistola" else &"larga")
	juego._cambio = 0.0


## Una hoja con cada arma, de pie, agachado y acostado, sin apuntar y apuntando.
func _hoja(nombre: String, armas: Array[StringName], sitio: Vector2, mira: Vector2) -> void:
	var j := juego.jugador
	for id in armas:
		con_arma(id)
		var hoja: Image = null
		for post in 3:
			for modo in 2:
				juego.apuntar(false)
				poner(sitio, mira, -0.02)
				j.postura = post
				await esperar(0.9)
				juego.apuntar(modo == 1)
				await esperar(0.9)
				var im: Image = await _imagen()
				im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_LANCZOS)
				if hoja == null:
					hoja = Image.create(im.get_width() * 3, im.get_height() * 2, false, im.get_format())
				hoja.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(im.get_width() * post, im.get_height() * modo))
				juego.apuntar(false)
		hoja.save_jpg("res://salida/%s_%s.jpg" % [nombre, id], 0.85)
		print("hoja ", id)


func _tronco() -> Vector3:
	var yo := juego.jugador.global_position
	var mejor := Vector3.ZERO
	var menor := INF
	for t: Vector3 in juego.mundo.guaridas:
		var d := Vector2(t.x, t.y).distance_to(Vector2(yo.x, yo.z))
		if d < menor:
			menor = d
			mejor = t
	return mejor


func _salir(op: StringName) -> void:
	await llegar(op, 38.0, 700.0)
	Ajustes.primera = true
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await esperar(1.0)


func toma_libre() -> void:
	await _salir(&"selva_rio")
	await _hoja("libre", _pedidas(LARGAS + CORTAS), Vector2(38, 700), Vector2(-20, 470))


## Con un tronco delante, a poca distancia
func toma_tronco() -> void:
	await _salir(&"selva_rio")
	var t := _tronco()
	var c := Vector2(t.x, t.y)
	var va := Vector2(0.35, 1.0).normalized()
	var de := c + va * (t.z + 0.75)
	await _hoja("tronco", _pedidas(LARGAS + CORTAS), de + Vector2(-0.15, 0), de + Vector2(-0.15, 0) - va * 40.0)


func _pedidas(todas: Array[StringName]) -> Array[StringName]:
	var solo := OS.get_environment("ARMAS")
	if solo == "":
		return todas
	var lista: Array[StringName] = []
	for s in solo.split(","):
		lista.append(StringName(s))
	return lista


func toma_mira() -> void:
	await _salir(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	juego.jugador.cambiar_vista(Jugador.Vista.VALLE)
	juego._cambiar_vista(Jugador.Vista.MIRA)
	await esperar(1.6)
	await guardar("19-mira")
	juego._cambiar_vista(Jugador.Vista.TELEMETRO)
	await esperar(0.8)
	await guardar("19-telemetro")


func toma_valle() -> void:
	await _salir(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	await esperar(1.0)
	await guardar("19-valle")


## La pantalla de juego entera, cada rueda abierta, la mira y el editor.
func toma_hud() -> void:
	await _salir(&"despejar")
	var inv := Principal.campana.inventario
	for id: StringName in [&"inyector_fuerza", &"inyector_aliento", &"granada", &"placa_ceramica", &"placa_acero", &"linterna", &"brujula", &"bengala"]:
		inv.guardar(Objeto.nuevo(id).completar())
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	await esperar(1.0)
	await guardar("19-hud")
	juego.vida.herir(20.0, &"brazo_izq")
	juego.vida.salud = 26.0
	juego.vida.sangra[&"brazo_izq"] = Supervivencia.Sangra.LEVE
	if juego.hud.hay_escuadra():
		var g: Array = juego.escuadra.gente
		g[0].placas = [0.0, 60.0] as Array[float]
		g[1].placas = [0.0, 0.0] as Array[float]
		g[1].vida = 24.0
		g[2].herir(999.0)
		g[2].herir(999.0)
	await esperar(0.5)
	await guardar("19-hud-herido")
	for cual: StringName in [&"herramientas", &"placas", &"recarga", &"armas", &"jeringa"]:
		juego.hud.abrir_rueda(cual)
		juego.hud._op = juego.hud._ops[1].id
		await esperar(0.5)
		await guardar("19-rueda-%s" % cual)
		juego.hud.cerrar_rueda()
	juego._cambiar_vista(Jugador.Vista.MIRA)
	await esperar(1.2)
	await guardar("19-hud-mira")
	juego._cambiar_vista(Jugador.Vista.VALLE)
	juego._al_tocar(&"editor")
	juego.hud.elegido = &"granada"
	await create_timer(0.5, true, false, true).timeout
	await guardar("19-editor")
	juego._al_tocar(&"ed_listo")
	Ajustes._poner_distribucion(Ajustes.distribucion_limpia(1))
	await esperar(0.5)
	await guardar("19-hud-clasica")


## El paso helado: paisaje, puesto, lago, de lejos, con mira, nevando, con ventisca y de noche.
func toma_nieve() -> void:
	await llegar(&"nieve_puesto", 0, 1078)
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	print("grados ", juego.clima.grados, " árboles ", juego.mundo.nieve.arboles, " rocas ", juego.mundo.nieve.rocas, " guardias ", juego.patrullas.guardias.size())
	for t: Array in [["claro", Vector2(0, 1078), Vector2(-40, 420), -0.05], ["puesto", Vector2(20, 478), Vector2(-40, 415), 0.0], ["lago", Vector2(-10, 800), Vector2(-20, 500), -0.03],
			["aserradero", Vector2(255, 690), Vector2(290, 650), -0.02], ["pinar", Vector2(120, 1500), Vector2(260, 1300), 0.02], ["bajada", Vector2(40, 2410), Vector2(-40, 1500), 0.0], ["refugio", Vector2(-150, 1032), Vector2(-150, 1005), 0.0]]:
		poner(t[1], t[2], t[3])
		await esperar(1.5)
		await guardar("nieve-" + t[0])


func toma_ventisca() -> void:
	await llegar(&"nieve_puesto", 0, 1078)
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	poner(Vector2(-10, 800), Vector2(-20, 500), -0.03)
	for c: Array in [["nevada", Clima.Cielo.NEVADA], ["ventisca", Clima.Cielo.VENTISCA]]:
		juego.clima.poner(c[1])
		juego.clima.mezcla = 1.0
		juego.clima.antes = c[1]
		juego.poner_hora(10.0)
		await esperar(2.0)
		await guardar("nieve-" + c[0])
	Ajustes.primera = false
	await esperar(1.0)
	await guardar("nieve-ventisca-3a")


func toma_huellas() -> void:
	await llegar(&"nieve_puesto", 0, 1078)
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	Ajustes.primera = false
	poner(Vector2(0, 1110), Vector2(-10, 1000), -0.25)
	for i in 60:
		juego.hud.palanca = Vector2(0.25, -1.0)
		await process_frame
	juego.hud.palanca = Vector2.ZERO
	juego.jugador.guinada += 2.6
	await esperar(1.0)
	await guardar("nieve-huellas")
	Ajustes.primera = true
	await esperar(0.6)
	await guardar("nieve-vaho")


## Tú sobre tu manta y la escuadra sobre las suyas.
func toma_manta() -> void:
	await llegar(&"nieve_puesto", 0, 1078)
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	poner(Vector2(0, 1078), Vector2(-40, 420), -0.05)
	juego.inventario.guardar(Objeto.nuevo(&"manta_termica"))
	Ajustes.primera = false
	await esperar(1.0)
	juego.tender_manta(juego.inventario.todo().filter(func(o: Objeto) -> bool: return o.id == &"manta_termica")[0])
	await esperar(5.0)
	juego.jugador.postura = Jugador.Postura.ACOSTADO
	await esperar(4.0)
	print("en la manta ", juego.en_la_manta(), " escuadra ", juego.escuadra.gente.map(func(c: Companero) -> Array: return [c.rol, c.postura, c.manta != null and c.manta.visible]))
	await guardar("nieve-manta")
	juego._cambiar_vista(Jugador.Vista.MIRA)
	await esperar(1.5)
	await guardar("nieve-mira")
	juego._cambiar_vista(Jugador.Vista.VALLE)
	juego._al_tocar(&"operaciones")
