extends "res://herramientas/fotos_diecinueve.gd"
## Capturas de la 0.22.0


## Apuntar con el rifle de precisión como con la carabina: las dos en el mismo sitio.
func toma_apuntar() -> void:
	await _salir(&"despejar")
	con_arma(&"carabina_corta")
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	juego.empunar(&"larga")
	juego._cambio = 0.0
	juego.apuntar(true)
	await esperar(1.2)
	await guardar("22-carabina")
	juego.apuntar(false)
	juego.empunar(&"rifle")
	juego._cambio = 0.0
	juego.apuntar(true)
	await esperar(1.6)
	await guardar("22-rifle")
	juego._al_tocar(&"operaciones")


## Las caras de todos, en una hoja.
func toma_caras() -> void:
	var r := Retratos.new()
	root.add_child(r)
	var ids: Array = Retratos.CONTACTOS.map(func(c: Dictionary) -> StringName: return c.id)
	r.pedir(ids, {})
	while r.fotos.size() < ids.size():
		await process_frame
	var hoja := Image.create(420 * 5, 420 * 3, false, Image.FORMAT_RGBA8)
	hoja.fill(Color("56606a"))
	for i in ids.size():
		var f: Image = r.fotos[ids[i]].get_image()
		f.convert(Image.FORMAT_RGBA8)
		hoja.blend_rect(f, Rect2i(0, 0, 420, 420), Vector2i(i % 5 * 420, i / 5 * 420))
	hoja.save_png("res://salida/22-caras.png")


func toma_personajes() -> void:
	var b := await _en_la_base()
	b.ir(&"personaje", &"elegir")
	await create_timer(3.5).timeout
	b._tocar(&"contacto_intendente")
	await create_timer(0.3).timeout
	await guardar("22-elegir")
	b._tocar(&"va_intendente")
	await create_timer(0.3).timeout
	await guardar("22-cambio")
	b._tocar(StringName("cambia_" + Principal.campana.escuadra[1]))
	b.ir(&"contactos")
	b._tocar(&"contacto_apoyo")
	await create_timer(0.3).timeout
	await guardar("22-contactos")


func toma_faltas() -> void:
	var b := await _en_la_base()
	var c := Principal.campana
	c.presupuesto = 9000
	b.ir(&"personaje", &"paquetes")
	b._tocar(&"kit_nieve")
	await create_timer(1.6).timeout
	await guardar("22-faltas-nieve")
	b._tocar(&"faltas_comprar")
	await create_timer(0.4).timeout
	await guardar("22-faltas-comprado")
	var suya := c.hacer_kit("Uno")
	suya.piezas.append([c.inventario.propios().find(c.inventario.mochila), Campana._a_datos(Objeto.nuevo(&"botella", 9))])
	c.kits = [suya]
	for o: Objeto in c.deposito.objetos.duplicate():
		c.deposito.quitar(o)
	for o in c.inventario.todo():
		if o.id in [&"racion", &"cargador", &"venda"]:
			c.inventario.contenedor_de(o).quitar(o)
	b.ir(&"personaje", &"paquetes")
	b._tocar(&"kit_0")
	await create_timer(1.2).timeout
	await guardar("22-faltas-paquete")


func toma_municion() -> void:
	var b := await _en_la_base()
	var inv := juego.inventario
	inv.cargado(&"rifle").tiros.clear()
	inv.cargado(&"pistola").tiros.clear()
	if inv.cargado(&"larga") == null:
		inv.colgada.poner(Objeto.nuevo(&"carabina").completar(), Vector2i.ZERO)
	inv.cargado(&"larga").tiros.resize(8)
	b.ir(&"personaje")
	await create_timer(1.5).timeout
	await guardar("22-rapido-vacias")
	b.abrir_ranura(&"trasera")
	await create_timer(1.5).timeout
	await guardar("22-rapido-panel")
	inv.cargado(&"larga").camo = &"curvas_arena"
	b.ir(&"armero")
	b.ver_arma(inv.cargado(&"larga"))
	await create_timer(1.5).timeout
	await guardar("22-armeria")
	b._tocar(&"municion")
	await create_timer(0.3).timeout
	await guardar("22-armeria-llena")


## La mira en otras condiciones: de noche, en la nieve, acostado, y con el aire aguantado.
func toma_mira_noche() -> void:
	await _salir(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	Principal.campana.minutos += 13 * 60
	juego.poner_hora(Principal.campana.hora())
	juego.empunar(&"rifle")
	juego._cambio = 0.0
	juego.apuntar(true)
	await esperar(1.6)
	await guardar("22-rifle-noche")


func toma_mira_nieve() -> void:
	await _salir(&"nieve_puesto")
	juego.jugador.postura = Jugador.Postura.ACOSTADO
	juego.empunar(&"rifle")
	juego._cambio = 0.0
	juego.apuntar(true)
	await esperar(2.0)
	await guardar("22-rifle-nieve")
	juego.jugador.aumento = 2
	juego.vida.aguantando = true
	await esperar(0.6)
	await guardar("22-rifle-zoom")


## Un enemigo herido, con la marca, y otro que cae.
func toma_herido() -> void:
	await _salir(&"despejar")
	con_arma(&"carabina_corta")
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	var g: Guardia = juego.patrullas.guardias[0]
	juego.patrullas.set_physics_process(false)
	var j := juego.jugador
	var d := -j.camara_activa().global_basis.z
	var p := j.global_position + Vector3(d.x, 0, d.z).normalized() * 22.0
	p.y = juego.mundo.altura(p.x, p.z)
	g.global_position = p
	juego.empunar(&"larga")
	juego._cambio = 0.0
	juego.apuntar(true)
	await esperar(1.0)
	j.mirar_a(g.centro())
	await esperar(0.2)
	juego._golpear_guardia(g, 0.5, &"brazo", 22, false)
	await create_timer(0.12).timeout
	await guardar("22-herido")
	while g.en_pie:
		juego._golpear_guardia(g, 0.5, &"torso", 22, false)
	await create_timer(0.12).timeout
	await guardar("22-cae")
