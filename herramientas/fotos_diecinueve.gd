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


func _en_la_base() -> PantallaBase:
	juego = load("res://juego/principal.tscn").instantiate()
	Principal.en_base = true
	root.add_child(juego)
	await create_timer(2.5).timeout
	return juego.base


func _arma_de(id: StringName) -> Objeto:
	for o in juego.base.mis_armas():
		if o.id == id:
			return o
	return null


## La armería: piezas, cañón, y cada cosa de la personalización.
func toma_taller() -> void:
	var b := await _en_la_base()
	var c := Principal.campana
	c.vitrina = [&"rifle", &"carabina", &"pistola"]
	b.ir(&"armero", &"mantenimiento")
	await create_timer(2.0).timeout
	await guardar("taller-piezas")
	b._tocar(&"pieza_canon")
	await create_timer(0.8).timeout
	await guardar("taller-canon")
	b._tocar(&"opcion_canon_largo")
	b._tocar(&"cerrar_pieza")
	b._tocar(&"lengueta_aspecto")
	await create_timer(0.8).timeout
	await guardar("taller-aspecto")
	b._tocar(&"aspecto_camo")
	b._tocar(&"pinta_curvas")
	await create_timer(0.8).timeout
	await guardar("taller-camo")
	b._tocar(&"equipar_aspecto")
	b._tocar(&"aspecto_amuleto")
	b._tocar(&"pinta_estrella")
	await create_timer(0.8).timeout
	await guardar("taller-amuleto")
	b._tocar(&"equipar_aspecto")
	for i in 4:
		b._tocar(StringName("aspecto_calco_%d" % i))
		b._tocar(StringName("pinta_" + [&"alas_rojas", &"craneo", &"diana", &"rayo"][i]))
		b._tocar(&"equipar_aspecto")
	b._tocar(&"aspecto_reticula")
	b._tocar(&"pinta_galon")
	b._tocar(&"tinta_verde")
	await create_timer(0.8).timeout
	await guardar("taller-reticula")
	b._tocar(&"equipar_aspecto")
	await create_timer(0.8).timeout
	await guardar("taller-listo")
	for id: StringName in [&"carabina", &"pistola"]:
		var o := _arma_de(id)
		if o == null:
			continue
		b.ver_arma(o)
		o.camo = &"tigre" if id == &"carabina" else &"escamas"
		o.amuleto = &"bala"
		o.calcos.assign([&"estrella", &"huella", &"galones", &"cumbre"])
		o.largo = 1
		b.vestir()
		juego.campamento.mostrar_arma(o)
		await create_timer(0.8).timeout
		await guardar("taller-" + id)


func toma_gente() -> void:
	var b := await _en_la_base()
	await guardar("base-entrada")
	b.ir(&"contactos")
	await create_timer(3.0).timeout
	await guardar("base-gente")
	b._tocar(&"contacto_mecanico")
	b._tocar(&"lobo_solitario")
	await create_timer(0.5).timeout
	await guardar("base-lobo")
	var c := Principal.campana
	for i in 23:
		c.minutos += 37
		Cuaderno.baja(c, [812, 440, -1, 96, 1240, 233][i % 6], [&"rifle", &"rifle_308", &"cuchillo", &"carabina", &"rifle_50", &"granada"][i % 6], [&"valle", &"selva", &"nieve"][i % 3], i % 4)
	Cuaderno.operacion(c, &"despejar", "Cumplida", 11, 9200, 31, 20, 48, false)
	Cuaderno.operacion(c, &"nieve_puesto", "Cumplida", 12, 16000, 25, 18, 62, true)
	Cuaderno.operacion(c, &"selva_rio", "Abandonada", 3, 0, 40, 5, 20, false)
	for s: Array in Gente.PESTANAS_CUADERNO:
		b.ir(&"cuaderno", s[0])
		await create_timer(0.5).timeout
		await guardar("base-cuaderno-" + String(s[0]))


## La camioneta: repararla, manejarla y bajarse.
func toma_camioneta() -> void:
	await _salir(&"despejar")
	var v := juego.volante
	var c := v.carros[0]
	var p := c.to_global(Vector3(2.0, 0, 0))
	poner(Vector2(p.x, p.z), Vector2(c.global_position.x, c.global_position.z), -0.12)
	await esperar(0.6)
	await guardar("camioneta-1")
	print("ofrece ", v.ofrece())
	v.tocar()
	await esperar(2.0)
	await guardar("camioneta-2")
	juego._uso.falta = 0.05
	await esperar(0.6)
	print("ofrece ", v.ofrece())
	v.tocar()
	for i in 90:
		juego.hud.palanca = Vector2(0.15 if i < 40 else -0.1, -1.0)
		await process_frame
	print("va a ", c.rapidez * 3.6, " km/h, ", juego.hud.conduce)
	await guardar("camioneta-3")
	juego.hud.palanca = Vector2.ZERO
	v.tocar()
	await esperar(1.0)
	await guardar("camioneta-4")


func toma_granadas() -> void:
	await _salir(&"despejar")
	var inv := Principal.campana.inventario
	for id: StringName in Granada.CUALES:
		inv.guardar(Objeto.nuevo(id, 2))
	poner(Vector2(0, 1080), Vector2(-60, 700), -0.10)
	var g := juego.patrullas.guardias.slice(0, 3)
	for i in 3:
		var p := juego.jugador.global_position + juego.jugador.direccion() * Vector3(1, 0, 1) * 15.0 + Vector3(i * 1.6 - 1.6, 0, 0)
		g[i].global_position = Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)
	await esperar(0.6)
	juego.hud.abrir_rueda(&"granadas")
	juego.hud._op = &"granada_humo"
	await esperar(0.5)
	await guardar("granada-rueda")
	juego.hud.cerrar_rueda()
	for id: StringName in [&"granada_humo", &"granada_gas"] if OS.get_environment("ARMAS") == "nubes" else [&"granada_humo", &"granada_gas", &"granada_conmocion", &"granada_cegadora"]:
		juego.jugador.cabeceo = -0.05
		Ruedas.elegir(juego, &"granadas", id)
		juego._cambio = 0.0
		juego.lanzar_granada()
		await esperar((Granada.CUALES[id][0] as float) + (0.25 if id in [&"granada_conmocion", &"granada_cegadora"] else 4.0))
		await guardar(String(id))
		print(id, " ", g.map(func(x: Guardia) -> Array: return [x.en_pie, x._aturdido, x._lento, Guardia.Estado.keys()[x.estado]]), " tapa ", Nube.tapa(g[0].ojos(), juego.jugador.ojos()))
		for n in Nube.vivas.duplicate():
			n.queue_free()
		await esperar(3.0)


func toma_estante() -> void:
	await _en_la_base()
	var b := juego.base
	Principal.campana.presupuesto = 60000
	b.ir(&"suministros", &"comprar")
	b._busca.text = ""
	b.categoria = &"chalecos"
	await esperar(1.5)
	for id: StringName in [&"blindado_completo", &"porta_cuatro", &"blindado_explosivos"]:
		b.en_vitrina = id
		await esperar(0.6)
		await guardar("tienda-" + id)
	b.categoria = &"mochilas"
	for id: StringName in [&"mochila_expedicion", &"mochila_arma"]:
		await esperar(0.3)
		b.en_vitrina = id
		await esperar(0.6)
		await guardar("tienda-" + id)
	b.en_vitrina = &"mochila_grande"
	b._tocar(&"pedir_y_poner")
	b.categoria = &"chalecos"
	await esperar(0.3)
	b.en_vitrina = &"blindado_completo"
	b._tocar(&"pedir_y_poner")
	b.ir(&"personaje", &"equipamiento")
	await esperar(1.0)
	await guardar("tienda-puesto")
	b.ir(&"entrada")
	await esperar(1.5)
	await guardar("tienda-operador")


func _al_suelo(p: Vector2, alto := 0.1) -> void:
	juego.jugador.position = Vector3(p.x, juego.mundo.altura(p.x, p.y) + alto, p.y)
	juego.jugador.velocity = Vector3.ZERO


func toma_caceria() -> void:
	await _salir(&"caceria")
	await esperar(0.5)
	await guardar("caza-salida")
	_al_suelo(Vector2(20, 100))
	juego.jugador.guinada = 0.0
	juego.jugador.cabeceo = -0.03
	await esperar(1.0)
	var e := juego.encargo as Caceria
	print("paso ", e.paso, " guardias ", juego.patrullas.guardias.size(), " d ", juego.falta_al_objetivo())
	var va := e.pastor.global_position - juego.jugador.global_position
	juego.jugador.guinada = atan2(-va.x, -va.z)
	await esperar(6.0)
	await guardar("caza-pastores")
	e.pastor.position = juego.jugador.global_position + va.normalized() * 11.0
	e.nino.position = e.pastor.position + Vector3(1.6, 0, 1.0)
	for b in e._cabras:
		b.p = e.pastor.position + va.normalized() * 6.0 + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	for k in 80:
		await esperar(0.1)
		if juego.hud.hoja == &"pastores":
			break
	await esperar(0.4)
	await guardar("caza-decision")
	e.responder(StringName(OS.get_environment("ARMAS")) if OS.get_environment("ARMAS") != "" else &"soltar")
	await esperar(5.0)
	await guardar("caza-despues")
	print("alarma en ", e._alarma, " atando ", e._atando)
	e._alarma = 0.5
	e._atando = 0.0
	var tope := 0
	for k in 14:
		await esperar(1.0)
		tope = maxi(tope, e.vivos())
	print("en marcha ", e.en_marcha, " vivos ", e.vivos(), " tope ", tope, " salieron ", e.salieron)
	for ronda in 3:
		for g in juego.patrullas.guardias.duplicate():
			if g.en_pie and not g.es_jefe:
				g.caer()
		for k in 16:
			await esperar(1.0)
			tope = maxi(tope, e.vivos())
		print("oleada ", e.oleada, " vivos ", e.vivos(), " tope ", tope, " salieron ", e.salieron, " total nodos ", juego.patrullas.guardias.size(), " guia ", e.guia())
	await guardar("caza-oleada")
	juego.patrullas.jefe.caer()
	await esperar(0.5)
	print("cumplida ", Operaciones.cumplida(&"caceria", juego), " pago ", Operaciones.pago(&"caceria", juego), " guia ", juego._guia())
	_al_suelo(Operaciones.recogida(&"caceria") + Vector2(12, 6))
	await esperar(0.3)
	print("paso de salida ", juego.paso_de_salida(), " ", juego._guia())


func toma_protector() -> void:
	await _salir(&"protector")
	await esperar(0.5)
	await guardar("hospital-llegada")
	var e := juego.encargo as Protector
	var h := e.hospital
	juego.jugador.global_position = h.to_global(Vector3(0, 0.1, 16.0))
	juego.jugador.position.y = juego.mundo.altura(juego.jugador.position.x, juego.jugador.position.z) + 0.1
	juego.jugador.guinada = 0.0
	juego.jugador.cabeceo = 0.10
	await esperar(0.5)
	await guardar("hospital-frente")
	juego.jugador.global_position = h.to_global(Vector3(-10.5, 0.2, 0.2))
	juego.jugador.guinada = -PI * 0.5
	juego.jugador.cabeceo = -0.10
	await esperar(0.6)
	await guardar("hospital-sala")
	print("bulto cerca ", juego.inventario.bulto_cerca(h.suministros, 1.0) != null)
	# Subir la escalera caminando
	juego.jugador.global_position = h.to_global(Vector3(-12.95, 0.4, -7.9))
	juego.jugador.position.y = juego.mundo.altura(juego.jugador.position.x, juego.jugador.position.z) + 0.2
	juego.jugador.guinada = PI
	juego.jugador.cabeceo = 0.2
	await esperar(0.4)
	for k in 420:
		juego.hud.palanca = Vector2(0, -1)
		await process_frame
		if juego.jugador.global_position.y > h.global_position.y + 6.85:
			break
	print("sube a ", juego.jugador.global_position.y - h.global_position.y, " local ", h.to_local(juego.jugador.global_position))
	juego.hud.palanca = Vector2.ZERO
	juego.jugador.global_position = h.to_global(Vector3(2.5, 7.0, 4.6))
	juego.jugador.guinada = PI
	juego.jugador.cabeceo = -0.12
	e._espera = 0.5
	var tope := 0
	for k in 18:
		await esperar(1.0)
		tope = maxi(tope, e.vivos())
	await guardar("hospital-azotea")
	print("vivos ", e.vivos(), " tope ", tope, " hora ", Principal.campana.texto_hora(), " guia ", e.guia())
	juego.vida.salud = 100.0
	# Uno llega a la pared
	var g := juego.patrullas.guardias.filter(func(x: Guardia) -> bool: return x.en_pie)[0] as Guardia
	var p := h.to_global(Vector3(3, 0, 8.4))
	g.position = Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)
	g.asedia = 6.9
	await esperar(1.0)
	print("lleva ", g.lleva != null, " a salvo ", e.a_salvo())
	g.caer()
	await esperar(0.4)
	print("vuelve ", e.a_salvo())
	e.paso_ya = Protector.DURA * 0.55
	Principal.campana.minutos += 780
	juego.poner_hora(Principal.campana.hora())
	await esperar(2.0)
	await guardar("hospital-noche")
	e.paso_ya = Protector.DURA - 0.5
	await esperar(1.5)
	print("termino ", e.termino, " cumplida ", Operaciones.cumplida(&"protector", juego), " pago ", Operaciones.pago(&"protector", juego), " ", juego._guia(), " salida ", juego.paso_de_salida())


func toma_enemigos() -> void:
	await _salir(StringName(OS.get_environment("ARMAS")) if OS.get_environment("ARMAS") != "" else &"despejar")
	var yo := juego.jugador.global_position
	var va := juego.jugador.direccion() * Vector3(1, 0, 1)
	var lista := juego.patrullas.guardias.slice(0, 5)
	juego.hud.hide()
	juego.escuadra.hide()
	for i in lista.size():
		var p := yo + va * (5.0 + i * 0.8) + va.cross(Vector3.UP) * (i * 1.7 - 3.4)
		lista[i].position = Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)
		lista[i].rotation.y = atan2(p.x - yo.x, p.z - yo.z) + 0.3 * (i - 2)
		lista[i].set_physics_process(false)
	juego.jugador.cabeceo = -0.04
	juego.jugador.en_mano.hide()
	await esperar(0.6)
	await guardar("enemigos-cerca")
	print(lista.map(func(g: Guardia) -> Array: return [g.pide_fina, g._fina != null, Guardia.Estado.keys()[g.estado]]))
	var d := juego.patrullas.guardias[6]
	var q := yo + va * 160.0
	d.position = Vector3(q.x, juego.mundo.altura(q.x, q.z), q.z)


## Operaciones en los tres mapas, recarga, mis armas, paquetes, equipar rápido y suministros.
func toma_base() -> void:
	var b := await _en_la_base()
	var c := Principal.campana
	c.vitrina = [&"rifle", &"carabina"]
	c.kits.clear()
	for op: StringName in [&"protector", &"selva_rio", &"nieve_puesto"]:
		c.operacion = op
		b.ir(&"operaciones")
		await create_timer(0.8).timeout
		await guardar("base-op-" + op)
	b.ir(&"personaje", &"paquetes")
	await create_timer(0.8).timeout
	await guardar("base-paquetes")
	b.ir(&"personaje", &"rapido")
	await create_timer(0.8).timeout
	await guardar("base-rapido")
	b._tocar(&"ranura_primaria")
	await create_timer(1.0).timeout
	await guardar("base-mis-armas")
	b.ir(&"armero", &"recarga")
	await create_timer(0.8).timeout
	await guardar("base-recarga")
	for o in juego.inventario.todo():
		if o.es_cargador():
			b.cargando = o
			break
	await create_timer(0.6).timeout
	await guardar("base-recarga-2")
	b.ir(&"personaje", &"equipamiento")
	await create_timer(0.8).timeout
	await guardar("base-deposito")


func toma_recolector() -> void:
	await _salir(&"selva_rio")
	juego.clima.poner(Clima.Cielo.LLUVIA)
	juego.clima.mezcla = 1.0
	juego.clima.fijo = true
	var r := Recolector.new(Objeto.nuevo(&"recolector"))
	juego.add_child(r)
	poner(Vector2(30, 1066), Vector2(30, 1040), -0.32)
	await esperar(0.5)
	var p := juego.jugador.global_position + Vector3(0.2, 0, -2.6)
	r.global_position = Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)
	juego.recolector = r
	r.agua = 2.2
	await esperar(1.5)
	await guardar("recolector")


## Todas las armas sin mira telescópica, apuntando, en una sola hoja y sin botones: para ver que las manos no tapen.
func toma_apunta() -> void:
	await _salir(&"selva_rio")
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	var armas := _pedidas(LARGAS + CORTAS)
	var hoja: Image = null
	for i in armas.size():
		con_arma(armas[i])
		poner(Vector2(38, 700), Vector2(-20, 470), -0.02)
		juego.apuntar(true)
		await esperar(1.3)
		juego.hud.hide()
		var im: Image = await _imagen()
		juego.hud.show()
		juego.apuntar(false)
		im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		im = im.get_region(Rect2i(im.get_width() / 4, 0, im.get_width() / 2, im.get_height()))
		if hoja == null:
			hoja = Image.create(im.get_width() * 5, im.get_height() * ceili(armas.size() / 5.0), false, im.get_format())
		hoja.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(im.get_width() * (i % 5), im.get_height() * (i / 5)))
	hoja.save_jpg("res://salida/apunta.jpg", 0.9)
