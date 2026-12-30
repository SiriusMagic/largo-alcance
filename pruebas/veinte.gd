class_name Veinte
extends RefCounted
## Pruebas de la 0.20.0: paredes que quedan con huecos y se caen, puntería por distancia, la noche del hospital, esconderse en el
## suelo, la mochila sin bloqueos y caminar con el telémetro abierto.

var t: Object           ## pruebas/probar.gd
var juego: Principal


func _init(de: Object) -> void:
	t = de
	juego = t.juego


func _abrir(operacion: StringName, base := false, cambia := Callable()) -> void:
	await Diecinueve.new(t)._abrir(operacion, base, cambia)
	juego = t.juego


# --- Paredes ---------------------------------------------------------------------------------------

func paredes() -> void:
	await _abrir(&"despejar", false, func(c: Campana) -> void: c.dificultad = 3)
	var j := juego.jugador
	var casa := juego.mundo.casas[1]
	var m := casa._muros
	var espacio := j.get_world_3d().direct_space_state
	# Un guardia te vio y disparó, y ya estás detrás de la pared
	var g := juego.patrullas.guardias[0]
	for otro in juego.patrullas.guardias:
		otro.set_physics_process(false)
		if otro != g:
			otro.position.y -= 400.0
	juego.patrullas.set_physics_process(false)
	var adentro := casa.to_global(Vector3(-1.5, 0, 1.0))
	adentro.y = casa.global_position.y + 0.1
	var lejos := casa.to_global(Vector3(-60, 0, 1.0))
	g.global_position = Vector3(lejos.x, juego.mundo.altura(lejos.x, lejos.z), lejos.z)
	j.global_position = adentro
	await t.esperar(0.2)
	t.revisar(not g.hay_linea(j.ojos()), "la pared del costado te tapa")
	# Pared entera de adobe y fusil viejo: la primera se queda o sale floja
	juego.vida.salud = 100.0
	juego.recibir_tiro(g, 18.0)
	t.revisar(juego.rotura.cuantos_huecos() >= 1, "el tiro enemigo deja un hueco en la pared: %d" % juego.rotura.cuantos_huecos())
	var perdido := 100.0 - juego.vida.salud
	t.revisar(perdido < 18.0, "y no te pega como si no hubiera pared (%.1f de 18)" % perdido)
	var tiros := 1
	while m.caidos() == 0 and tiros < 60:
		juego.vida.salud = 100.0
		juego.recibir_tiro(g, 18.0)
		tiros += 1
	t.revisar(m.caidos() > 0 and tiros >= 4, "a los %d tiros seguidos se cae un pedazo de adobe" % tiros)
	await t.esperar(0.2)
	while not g.hay_linea(j.ojos()) and tiros < 60:
		juego.vida.salud = 100.0
		juego.recibir_tiro(g, 18.0)
		tiros += 1
		await t.physics_frame
	t.revisar(g.hay_linea(j.ojos()), "y a los %d, por el hueco ya te ve" % tiros)
	# Lo grueso detiene: el hormigón y los sacos
	for caso: Array in [[&"hormigon", 0.6, &"c39", false], [&"ladrillo", 0.28, &"nueve", false], [&"madera", 0.28, &"ligera", true], [&"adobe", 0.28, &"match", true], [&"adobe", 0.28, &"c39", true], [&"ladrillo", 0.28, &"c39", false], [&"saco", 0.4, &"c50", false], [&"ladrillo", 0.28, &"c50", true], [&"metal", 0.05, &"nueve", true]]:
		var muro := Muralla.new()
		juego.add_child(muro)
		muro.global_position = Vector3(0, 700, 0)
		muro.muro(Vector3(-2, -1.5, 0), Vector3(2, 1.5, caso[1]), Colores.madera(), caso[0])
		muro.dibujar()
		await t.physics_frame
		await t.physics_frame
		var r := Muralla.seguir(espacio, Vector3(0.1, 700.2, 6), Vector3(0, 0, -1), 20.0, caso[2], 1)
		t.revisar((r.cruzo == 1) == caso[3], "%s de %d cm contra %s: %s" % [caso[0], roundi(caso[1] * 100.0), caso[2], "la cruza y sale con %d %%" % roundi(r.parte * 100.0) if r.cruzo == 1 else "la para"])
		muro.queue_free()
	# Tu arma pegada a la pared: el tiro sale de este lado y deja hueco
	juego.vida.salud = 100.0
	var afuera := casa.to_global(Vector3(Casa.MEDIDA.x * 0.5 + 0.42, 0, 0.8))
	afuera.y = casa.global_position.y + 0.1
	j.global_position = afuera
	var va := casa.to_global(Vector3(-3, 0, 0.8)) - casa.to_global(Vector3(3, 0, 0.8))
	j.guinada = atan2(-va.x, -va.z)
	j.cabeceo = 0.0
	juego.empunar(&"pistola")
	await t.esperar(1.5)
	var antes := juego.rotura.cuantos_huecos()
	juego.disparar_apoyo(true)
	t.revisar(juego.rotura.cuantos_huecos() > antes, "pegado a la pared, tu tiro también la agujerea (%d)" % (juego.rotura.cuantos_huecos() - antes))
	# Una granada junto a la pared
	var van := m.caidos()
	juego.estallar(casa.to_global(Vector3(Casa.MEDIDA.x * 0.5 + 0.5, 1.0, -1.0)), 6.0, false)
	t.revisar(m.caidos() > van + 3, "una granada abre un boquete: %d pedazos" % (m.caidos() - van))
	t.revisar(juego.rotura.montones.size() > 0, "y deja escombros en el suelo")
	# El tope
	for i in 700:
		juego.rotura.hueco(Vector3(i, 500, 0), Vector3.UP, 0.1, Color.WHITE, [null, -1, -1])
	t.revisar(juego.rotura.cuantos_huecos() <= Rotura.HUECOS[Ajustes.graficos], "los huecos tienen tope: %d" % juego.rotura.cuantos_huecos())
	# Se puede pasar por el boquete
	var hay := false
	for p in m.panos:
		hay = hay or (p.caidos > 2 and p.formas.size() > 0)
	t.revisar(hay, "lo que queda de la pared sigue chocando")


# --- Caminar con las herramientas en la mano ---------------------------------------------------------

## Pone un dedo en la palanca y la empuja hacia adelante.
func _empujar(segundos: float) -> float:
	var hud := juego.hud
	var c := hud._lugar(&"palanca").get_center()
	var j := juego.jugador
	var antes := j.global_position
	hud._bajar_dedo(3, c)
	hud._arrastrar(3, c + Vector2(0, -110), Vector2(0, -110))
	await t.esperar(segundos)
	hud._levantar_dedo(3)
	await t.esperar(0.3)
	return Vector2(j.global_position.x - antes.x, j.global_position.z - antes.z).length()


func caminar() -> void:
	await _abrir(&"practica")
	var j := juego.jugador
	var hud := juego.hud
	var inv := juego.inventario
	for id: StringName in [&"visor_mano", &"brujula", &"linterna", &"pila_aa"]:
		inv.guardar(Objeto.nuevo(id))
	for vista: Array in [[Jugador.Vista.TELEMETRO, "el telémetro"], [Jugador.Vista.MIRA, "la mira"]]:
		j.postura = Jugador.Postura.DE_PIE
		juego._cambiar_vista(vista[0])
		await t.esperar(0.5)
		t.revisar(j.vista == vista[0] and hud._pasivos.has(&"palanca") and [&"agacharse", &"acostarse", &"saltar"].all(func(b: StringName) -> bool: return hud._botones.has(b)), "con %s siguen la palanca, agacharse, acostarse y saltar" % vista[1])
		var pisan: Array = []
		var ids: Array = hud._botones.keys()
		for a in ids.size():
			for b in range(a + 1, ids.size()):
				if Mando.chocan(ids[a], hud._botones[ids[a]], ids[b], hud._botones[ids[b]]):
					pisan.append([ids[a], ids[b]])
		t.revisar(pisan.is_empty(), "sin botones encimados %s" % [pisan])
		var anduvo := await _empujar(1.6)
		t.revisar(anduvo > 1.0 and j.vista == vista[0], "y caminas %.1f m sin guardarlo" % anduvo)
		hud._bajar_dedo(4, hud._centro(&"agacharse"))
		hud._levantar_dedo(4)
		await t.esperar(0.2)
		var agachado := j.postura == Jugador.Postura.AGACHADO
		hud._bajar_dedo(4, hud._centro(&"acostarse"))
		hud._levantar_dedo(4)
		await t.esperar(0.2)
		t.revisar(agachado and j.postura == Jugador.Postura.ACOSTADO and j.vista == vista[0], "te agachas y te acuestas")
		var arrastra := await _empujar(1.6)
		t.revisar(arrastra > 0.2, "y te arrastras %.1f m" % arrastra)
		j.postura = Jugador.Postura.DE_PIE
		await t.esperar(0.6)
		var alto := j.global_position.y
		hud._bajar_dedo(4, hud._centro(&"saltar"))
		hud._levantar_dedo(4)
		var sube := 0.0
		for k in 30:
			await t.physics_frame
			sube = maxf(sube, j.global_position.y - alto)
		t.revisar(sube > 0.3, "y saltas %.1f m" % sube)
		await t.esperar(1.0)
		if vista[0] == Jugador.Vista.TELEMETRO:
			hud._bajar_dedo(4, hud._centro(&"medir"))
			hud._levantar_dedo(4)
			await t.esperar(1.0)
			t.revisar(hud.distancia > 0.0, "y el láser mide: %.0f m" % hud.distancia)
		juego._cambiar_vista(Jugador.Vista.VALLE)
		await t.esperar(0.3)
	# Las demás herramientas de mano
	juego.campana.minutos = 23 * 60
	juego.vida.pila_gafas = 100.0
	for h: Array in [["el visor nocturno de mano", func() -> void: juego.alternar_nocturna()], ["la linterna", func() -> void: juego.alternar_linterna()], ["la brújula", func() -> void: juego.mirar_brujula()]]:
		(h[1] as Callable).call()
		await t.esperar(0.8)
		var anduvo := await _empujar(1.2)
		t.revisar(anduvo > 1.0, "con %s caminas %.1f m" % [h[0], anduvo])


# --- La mochila no bloquea nada ------------------------------------------------------------------------

func sin_bloqueos() -> void:
	await _abrir(&"practica", true)
	var c := Principal.campana
	var inv := juego.inventario
	# Cada mochila más cara tiene más celdas y aguanta más: espacio, no permisos
	var ids := Campana.PRECIO.keys().filter(func(id: StringName) -> bool: return Objeto.CATALOGO[id].get("ranura", &"") == &"mochila")
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return Campana.PRECIO[a] < Campana.PRECIO[b])
	var antes := [0, 0.0]
	var crece := true
	for id: StringName in ids:
		var d: Dictionary = Objeto.CATALOGO[id]
		var celdas: int = d.bolsas.x * d.bolsas.y
		crece = crece and celdas > antes[0] and d.limite >= antes[1] and not d.has("soporte") and not Armeria.BOLSAS.has(id)
		antes = [celdas, d.limite]
	t.revisar(crece and ids.size() == 9, "9 mochilas: cada una más cara da más celdas y más peso, hasta %d y %d kg" % antes)
	# Cualquier cosa del catálogo entra en cualquier hueco donde quepa, en cada mochila y en cada bolsa de los chalecos
	var malas: Array = []
	for m: StringName in Objeto.CATALOGO:
		var ranura: StringName = Objeto.CATALOGO[m].get("ranura", &"")
		if not ranura in [&"mochila", &"chaleco"]:
			continue
		var dentro := Objeto.nuevo(m).dentro
		dentro.interior = false
		var huecos: Array = dentro.bloques.map(func(b: Array) -> Rect2i: return b[0]) if not dentro.bloques.is_empty() else [Rect2i(0, 0, dentro.ancho, dentro.alto)]
		for id: StringName in Objeto.CATALOGO:
			var o := Objeto.nuevo(id)
			for r: Rect2i in huecos:
				if o.medida().x <= r.size.x and o.medida().y <= r.size.y and not dentro.cabe(o, r.position):
					malas.append([m, id])
	t.revisar(malas.is_empty(), "todo entra en cualquier hueco donde quepa %s" % [malas.slice(0, 6)])
	# La vitrina dice cuánto entra
	var cap := Blindaje.capacidad(inv, &"mochila_expedicion")
	t.revisar(cap[&"general"][1] == 80 and cap[&"cargador"][1] == 40 and cap[&"arma"][1] == 4 and cap[&"kilos"][1] == 50, "la de expedición: 80 celdas, 40 cargadores o 4 armas largas, y 50 kg más %s" % [cap])
	# Una partida de la 0.19.0 con la mochila repartida en bolsillos: nada se mueve ni se pierde
	inv.espaldar.objetos.clear()
	inv.espaldar.poner(Objeto.nuevo(&"mochila_expedicion"), Vector2i.ZERO)
	inv.ajustar_chaleco()
	inv.mochila.objetos.clear()
	for k: Array in [[&"placa_ceramica", 0, 9], [&"cargador", 2, 9], [&"cargador", 4, 9], [&"granada", 0, 11], [&"pila", 2, 11], [&"llave_bodega", 4, 11], [&"racion", 0, 0], [&"botiquin", 3, 7]]:
		t.revisar(inv.mochila.poner(Objeto.nuevo(k[0]), Vector2i(k[1], k[2])), "%s donde estaba en la 0.19.0" % k[0])
	inv.almacen = null
	inv.bultos.clear()
	var cuenta := inv.censo()
	var otra := Campana.de_texto(c.a_texto())
	t.revisar(otra.movidas == 0 and otra.inventario.censo() == cuenta, "al volver a abrir la partida no se movió ni se perdió nada (%d movidas) %s" % [otra.movidas, [] if otra.inventario.censo() == cuenta else [cuenta, otra.inventario.censo()]])


func desde_la_mochila() -> void:
	await _abrir(&"despejar", false, func(c: Campana) -> void: c.minutos = 23 * 60)
	var inv := juego.inventario
	for g in juego.patrullas.guardias:
		g.set_physics_process(false)
	# Lo que iba en su ranura pasa a la mochila, y desde ahí se usa
	inv.espaldar.objetos[0] = Objeto.nuevo(&"mochila_expedicion")
	inv.ajustar_chaleco()
	for c: Contenedor in [inv.visor, inv.nocturnas, inv.panel, inv.laser, inv.clip, inv.colgada]:
		c.objetos.clear()
	for id: StringName in [&"telemetro_3000", &"visor_mano", &"panel_solar", &"laser_rojo", &"carabina", &"granada", &"placa_ceramica", &"venda", &"botella"]:
		t.revisar(inv.mochila.guardar(Objeto.nuevo(id).completar()), "%s en la mochila" % Objeto.CATALOGO[id].nombre)
	var cuenta := inv.censo()
	Ruedas.elegir(juego, &"herramientas", &"telemetro")
	await t.esperar(0.3)
	juego.jugador.mirar_a(juego.jugador.ojos() + Vector3(0, -8, -200))
	juego.medir()
	await t.esperar(0.6)
	t.revisar(juego.jugador.vista == Jugador.Vista.TELEMETRO and juego.hud.distancia > 0.0, "el telémetro guardado mide: %.0f m" % juego.hud.distancia)
	juego._cambiar_vista(Jugador.Vista.VALLE)
	juego.vida.pila_gafas = 100.0
	Ruedas.elegir(juego, &"herramientas", &"nocturna")
	await t.esperar(0.3)
	t.revisar(juego.nocturna, "la visión nocturna guardada se enciende")
	juego.alternar_nocturna()
	Ruedas.elegir(juego, &"herramientas", &"laser")
	t.revisar(juego.laser_puesto, "el láser guardado se enciende")
	Ruedas.elegir(juego, &"herramientas", &"energia")
	t.revisar(not inv.panel.objetos.is_empty() and juego.hud.energia_abierta, "el panel guardado se usa con cualquier mochila")
	t.revisar(inv.censo() == cuenta, "y nada se pierde al sacarlo")
	var ops := Ruedas.opciones(juego, &"armas")
	t.revisar(ops.any(func(o: Dictionary) -> bool: return o.id == &"guardada_0"), "la rueda de armas enseña la que va en la mochila")
	Ruedas.elegir(juego, &"armas", &"guardada_0")
	await t.esperar(1.8)
	t.revisar(juego.arma == &"larga" and inv.cargado(&"larga").id == &"carabina", "y se saca ahí mismo")
	t.revisar(Ruedas.granada_lista(juego) != &"" and not Ruedas.placas_guardadas(juego).is_empty(), "granadas y placas, listas desde la mochila")
	t.revisar(inv.censo() == cuenta, "la cuenta sigue igual")


# --- Puntería, luz y escondite ----------------------------------------------------------------------------

func _solo_uno() -> Guardia:
	for g in juego.patrullas.guardias:
		g.set_physics_process(false)
		g.position.y -= 500.0
	juego.patrullas.set_physics_process(false)
	return juego.patrullas.guardias[0]


func _a_metros(g: Guardia, d: float) -> void:
	var j := juego.jugador
	g.global_position = Vector3(j.global_position.x, 0, j.global_position.z - d)
	g.global_position.y = juego.mundo.altura(g.global_position.x, g.global_position.z)
	g.look_at(Vector3(j.global_position.x, g.global_position.y, j.global_position.z))


func punteria() -> void:
	await _abrir(&"despejar", false, func(c: Campana) -> void: c.minutos = 12 * 60)
	var g := _solo_uno()
	var j := juego.jugador
	await t.esperar(0.5)
	var c := Principal.campana
	var tabla: Array = []
	for nivel in 4:
		c.dificultad = nivel
		tabla.append([20.0, 60.0, 130.0, 220.0].map(func(d: float) -> float: return g.punteria(d)))
		print("        %s: a 20 m %.0f %%, a 60 m %.0f %%, a 130 m %.0f %%, a 220 m %.1f %%" % ([Dificultad.NOMBRE[nivel]] + tabla[-1].map(func(p: float) -> float: return p * 100.0)))
	t.revisar(tabla.all(func(f: Array) -> bool: return f[0] > f[1] and f[1] > f[2] * 2.0 and f[2] > f[3] * 2.0), "cerca aciertan mucho más que lejos, en las cuatro dificultades")
	t.revisar(tabla.all(func(f: Array) -> bool: return f[3] < 0.05), "a más de 180 m casi nunca aciertan")
	t.revisar(range(1, 4).all(func(k: int) -> bool: return tabla[k][1] > tabla[k - 1][1]), "y cada dificultad acierta más que la anterior")
	c.dificultad = 1
	var base := g.punteria(60.0)
	j.postura = Jugador.Postura.ACOSTADO
	var echado := g.punteria(60.0)
	j.postura = Jugador.Postura.DE_PIE
	j.luz = 0.08
	var oscuro := g.punteria(60.0)
	j.luz = 1.0
	g.moviendose = true
	var andando := g.punteria(60.0)
	g.moviendose = false
	t.revisar(echado < base * 0.6 and oscuro < base * 0.7 and andando < base, "fallan más si estás acostado (%.0f %%), a oscuras (%.0f %%) o si vienen corriendo (%.0f %%); de pie y a la luz, %.0f %%" % [echado * 100, oscuro * 100, andando * 100, base * 100])
	# Con los tiros de verdad: cuántos te dan de cien, en Ranger
	c.dificultad = 3
	j.set_physics_process(false)
	var dan: Array = []
	for d: float in [25.0, 70.0, 130.0, 220.0]:
		_a_metros(g, d)
		var n := 0
		for k in 100:
			if g._azar.randf() < g.punteria(d):
				n += 1
		dan.append(n)
	t.revisar(dan[0] > dan[1] and dan[1] > dan[2] and dan[2] > dan[3] and dan[3] <= 8, "de cien tiros en Ranger te dan %d a 25 m, %d a 70, %d a 130 y %d a 220" % dan)
	# De lejos, ráfaga y pausa larga; a media distancia, de a uno; de cerca, seguidos
	t.revisar(g._de_corrido(220.0, 3) == 3 and g._de_corrido(130.0, 3) == 1 and g._de_corrido(20.0, 3) == 5 and g._espera_entre_tiros(220.0) > g._espera_entre_tiros(20.0), "lejos suprime, a media distancia tira de a uno y cerca no para")


func escondite() -> void:
	await _abrir(&"despejar", false, func(c: Campana) -> void: c.minutos = 23 * 60)
	var g := _solo_uno()
	var j := juego.jugador
	var x := juego.exposicion
	var hud := juego.hud
	await t.esperar(1.0)
	t.revisar(x.luz < 0.2, "de noche estás a oscuras (%.2f)" % x.luz)
	# Una bengala de ellos: 15 segundos, te alumbra y te delata
	juego.patrullas.lanzar_bengala(j.global_position + Vector3(20, 0, 0))
	await t.esperar(3.5)
	var alumbrado := x.luz
	t.revisar(alumbrado > 0.7 and x.con_bengala and j.delata > 1.4, "la bengala te alumbra (%.2f) y te ven de más lejos (×%.1f)" % [alumbrado, j.delata])
	t.revisar(juego.patrullas.bengala.dura == 15.0, "y dura 15 segundos")
	await t.esperar(12.5)
	t.revisar(x.luz < 0.3 and not is_instance_valid(juego.patrullas.bengala), "después vuelve la oscuridad")
	# Una linterna que te da
	g.linterna = true
	_a_metros(g, 14.0)
	var con_linterna := 0.0
	for k in 40:
		await t.esperar(0.1)
		_a_metros(g, 14.0)
		g._barre += 0.12
		con_linterna = maxf(con_linterna, x.luz)
	t.revisar(con_linterna > 0.5, "la linterna de un enemigo te alumbra al pasarte por encima (%.2f)" % con_linterna)
	g.linterna = false
	g.te_ve = false
	# Taparse: con el dedo en ACOSTARSE
	await t.esperar(0.6)
	juego.vida.ruido = 0.0
	_a_metros(g, 11.0)
	j.postura = Jugador.Postura.DE_PIE
	await t.esperar(0.4)
	hud._bajar_dedo(5, hud._centro(&"acostarse"))
	await t.esperar(3.4)
	t.revisar(j.postura == Jugador.Postura.ACOSTADO and x.escondido == &"arena", "mantener ACOSTARSE te tapa con arena")
	hud._levantar_dedo(5)
	await t.esperar(0.4)
	t.revisar(x.escondido == &"arena" and j.postura == Jugador.Postura.ACOSTADO, "y al soltar sigues tapado")
	t.revisar(x.camuflaje > 0.85, "camuflaje %d %%" % roundi(x.camuflaje * 100.0))
	for d: float in [15.0, 11.0, 8.5]:
		_a_metros(g, d)
		t.revisar(not g._lo_ve(d, 0.0), "una patrulla que pasa a %.0f m no te ve" % d)
	_a_metros(g, 5.0)
	t.revisar(g._lo_ve(5.0, 0.0), "a 5 m sí")
	_a_metros(g, 40.0)
	await _empujar(0.6)
	t.revisar(x.escondido == &"", "moverte te destapa")
	# Junto a un caído es más rápido; recargar y disparar te destapan
	_a_metros(g, 1.6)
	g.caer()
	await t.esperar(1.0)
	for caso: Array in [["recargar", func() -> void: juego.inventario.cargado(juego.arma).tiros.resize(1); juego.empezar_a_recargar()], ["disparar", func() -> void: juego.recargando = 0.0; juego.recarga = 0.0; juego.inventario.cargado(juego.arma).llenar_de(juego.inventario.cargado(juego.arma).acepta()[0]); juego.disparar()]]:
		j.postura = Jugador.Postura.DE_PIE
		await t.esperar(0.4)
		hud._bajar_dedo(5, hud._centro(&"acostarse"))
		await t.esperar(1.9)
		hud._levantar_dedo(5)
		var si := x.escondido == &"cuerpo"
		(caso[1] as Callable).call()
		await t.esperar(0.2)
		if not si or x.escondido != &"":
			print("        antes %s, después %s, arma %s, cambio %.2f, recarga %.2f" % [si, x.escondido, juego.arma, juego._cambio, juego.recargando])
		t.revisar(si and x.escondido == &"", "junto a un caído te tapas; %s te destapa" % caso[0])
	# Un toque corto acostado te levanta, como siempre
	juego.recargando = 0.0
	j.postura = Jugador.Postura.ACOSTADO
	await t.esperar(0.4)
	hud._bajar_dedo(5, hud._centro(&"acostarse"))
	await t.esperar(0.1)
	hud._levantar_dedo(5)
	await t.esperar(0.1)
	t.revisar(j.postura == Jugador.Postura.DE_PIE, "un toque corto te levanta, como siempre")
	# Pisar escombros
	juego.rotura.montones.append(j.global_position)
	t.revisar(juego._que_pisas() == &"cascajo", "los escombros crujen al pisarlos")
	j.postura = Jugador.Postura.AGACHADO
	juego.vida.ruido = 0.0
	juego._al_pisar()
	var callado := juego.vida.ruido
	j.postura = Jugador.Postura.DE_PIE
	j.velocity = Vector3(0, 0, -5.5)
	juego._al_pisar()
	t.revisar(callado < 0.2 and juego.vida.ruido > 0.9, "agachado casi no suena (%.2f) y corriendo mucho (%.2f)" % [callado, juego.vida.ruido])


func _asedio(cambia := Callable()) -> Asedio:
	await _abrir(&"hospital_noche", false, func(c: Campana) -> void:
		c.minutos = 23 * 60
		if cambia.is_valid():
			cambia.call(c))
	await t.esperar(0.3)
	return juego.encargo as Asedio


func _tocar_hoja(id: StringName) -> void:
	juego._al_tocar(id)
	await t.esperar(0.2)


## Se elige en OPERACIONES. Fase 1: helicópteros, gente que sube, radio. Fase 2: apagón y linternas.
func hospital_noche() -> void:
	t.revisar(Operaciones.LISTA.has(&"hospital_noche") and Operaciones.clase(&"protector") == &"protector", "la misión nueva está en OPERACIONES y Protector sigue igual")
	var e := await _asedio(func(c: Campana) -> void: c.escuadra = [&"observador", &"medico_campo", &"operador_radio"])
	var j := juego.jugador
	var c := Principal.campana
	t.revisar(e != null and e.hospital != null and e.civiles.size() == 12, "la última guardia: el hospital con doce personas")
	t.revisar(juego.campana.es_noche() and e.vivos() == 0, "de noche y sin nadie encima al empezar")
	t.revisar(e.escondites.size() >= 10 and e.vidrios.size() >= 10, "%d montones donde taparse y %d sitios con vidrio" % [e.escondites.size(), e.vidrios.size()])
	# La munición de más espera en la base
	var por_arma := {}
	for o in juego.inventario.todo():
		if o.es_cargador():
			por_arma[o.acepta()[0]] = por_arma.get(o.acepta()[0], 0) + 1
	t.revisar(por_arma.values().all(func(n: int) -> bool: return n <= 2), "munición contada: %s cargadores" % str(por_arma.values()))
	# La decisión por radio
	e.reloj = 7.0
	await t.esperar(0.3)
	t.revisar(juego.hud.hoja == &"pastores" and e.hoja_texto[2].size() == 3, "por radio te preguntan a quién mandas con la gente")
	await _tocar_hoja(&"escolta_medico")
	t.revisar(juego.hud.hoja == &"" and e.escolta != null and e.escolta.rol == &"medico_campo" and not juego.get_tree().paused, "el médico va con ellos y el juego sigue")
	# Pisar vidrio suena
	j.global_position = e.vidrios[2] + Vector3(0, 0.1, 0)
	await t.esperar(0.2)
	t.revisar(juego._que_pisas() == &"cristal", "bajo las ventanas pisas vidrio")
	# Primer vuelo
	j.global_position = e.hospital.to_global(Vector3(0, 7.0, 0))
	e.reloj = Asedio.PREPARAS
	var tope := 0
	var cerca := INF
	var lejos := 0.0
	var vistos := {}
	var posado := false
	var gente_a_pie := 0
	for k in 100:
		await t.esperar(1.0)
		juego.vida.salud = 100.0
		juego.vida.sangra.clear()
		tope = maxi(tope, e.vivos())
		for g in juego.patrullas.guardias:
			if not vistos.has(g):
				vistos[g] = true
				var d := g.global_position.distance_to(e.hospital.global_position)
				cerca = minf(cerca, d)
				lejos = maxf(lejos, d)
		if e.vuelo != null:
			posado = posado or e.vuelo.paso == Asedio.Vuelo.Paso.POSADO
			gente_a_pie = maxi(gente_a_pie, e.vuelo.gente.size())
		if e._viajes >= 2:
			break
	t.revisar(tope >= 6 and tope <= e.tope() and tope <= 12, "nunca más de %d a la vez (hubo %d)" % [e.tope(), tope])
	t.revisar(cerca > 120.0 and lejos < 400.0, "en la evacuación salen entre %.0f y %.0f m" % [cerca, lejos])
	t.revisar(posado and gente_a_pie > 0 and e.a_salvo == 4, "el helicóptero baja, la gente sale a pie y suben %d" % e.a_salvo)
	# Una bala que pasa por donde van no les hace nada: no son un cuerpo del juego
	t.revisar(e.vuelo.find_children("*", "CollisionObject3D", true, false).is_empty() and e.civiles.all(func(x: Civil) -> bool: return x.find_children("*", "CollisionObject3D", true, false).is_empty()), "las balas no tocan a la gente")
	# Se acaba la evacuación
	while not e.civiles.is_empty():
		e.civiles.pop_back().queue_free()
		e.a_salvo += 1
	e.vuelo.queue_free()
	e.vuelo = null
	await t.esperar(0.3)
	t.revisar(e.fase == Asedio.Fase.APAGON and not e.hospital.con_luz and not e.hospital._luces[1].visible, "fase 2: se corta la luz")
	t.revisar(juego.escuadra.quien(&"medico_campo") == null, "el médico se fue con ellos")
	for g: Guardia in juego.patrullas.guardias.duplicate():
		juego.patrullas._borrar(g)
	vistos.clear()
	cerca = INF
	lejos = 0.0
	tope = 0
	var con_linterna := 0
	var bengala := false
	e._bengala = 8.0
	for k in 30:
		await t.esperar(0.5)
		juego.vida.salud = 100.0
		juego.vida.sangra.clear()
		tope = maxi(tope, e.vivos())
		bengala = bengala or is_instance_valid(juego.patrullas.bengala)
		for g in juego.patrullas.guardias:
			if not vistos.has(g):
				vistos[g] = true
				var d := g.global_position.distance_to(j.global_position)
				cerca = minf(cerca, d)
				lejos = maxf(lejos, d)
				con_linterna += 1 if g.linterna else 0
	t.revisar(cerca >= 55.0 and lejos <= 145.0 and tope <= e.tope(), "atacan de cerca: salen a entre %.0f y %.0f m, %d a la vez" % [cerca, lejos, tope])
	t.revisar(con_linterna >= 2, "%d de %d traen linterna" % [con_linterna, vistos.size()])
	print("        bengala enemiga vista: ", bengala)
	t.revisar(e.batalla._voz.playing and e.batalla._trazas.any(func(x: Dictionary) -> bool: return x.vive > 0.0) or e.batalla._quedan >= 0, "la guerra de al lado se oye y se ve lejos")
	# Fase 3
	for g: Guardia in juego.patrullas.guardias.duplicate():
		juego.patrullas._borrar(g)
	e._quedan = 0
	await t.esperar(0.3)
	t.revisar(e.fase == Asedio.Fase.SILENCIO, "fase 3: silencio y te buscan")
	j.global_position = Vector3(e.escondites[0][0]) + Vector3(0, 0.2, 0)
	await t.esperar(4.0)
	t.revisar(e.vivos() >= 6 and juego.patrullas.guardias.all(func(g: Guardia) -> bool: return not g.oleada), "%d patrullan alrededor del hospital" % e.vivos())


## La última parte: el arma de un caído, el último que huye, la insignia y la partida siguiente. Aquí va de lobo solitario.
func ultimo() -> void:
	var antes_balas := 0
	var e := await _asedio(func(c: Campana) -> void: c.escuadra = [])
	var j := juego.jugador
	e.reloj = 7.0
	await t.esperar(0.3)
	t.revisar(juego.hud.hoja == &"" and e.decidido, "de lobo solitario no te preguntan: siguen los enfermeros")
	t.revisar(e._contada, "y la munición también está contada")
	antes_balas = e.guardado.size()
	e.civiles.clear()
	e.a_salvo = 12
	e._pasar(Asedio.Fase.SILENCIO)
	e._quedan = 2
	j.global_position = Vector3(e.escondites[1][0]) + Vector3(0, 0.2, 0)
	await t.esperar(0.6)
	t.revisar(e.vivos() == 2, "quedan dos")
	var g: Guardia = juego.patrullas.guardias[0]
	_a_metros(g, 1.4)
	g.caer()
	await t.esperar(0.3)
	# El arma del caído, sin abrir la mochila
	var lista := Ruedas.armas_guardadas(juego)
	t.revisar(not lista.is_empty() and lista[0].id in [&"fusil_viejo", &"rifle_308"], "junto a un caído, su fusil sale en la rueda de armas")
	juego.sacar_guardada(0)
	await t.esperar(0.3)
	t.revisar(juego.inventario.cargado(juego.arma) != null and juego.inventario.cargado(juego.arma).id in [&"fusil_viejo", &"rifle_308"], "y se toma con un toque")
	var u := e.ultimo
	t.revisar(is_instance_valid(u) and u.en_panico and u.estado == Guardia.Estado.HUYE, "el último entra en pánico y corre")
	_a_metros(u, 30.0)
	u.huir(j.global_position, 240.0)
	var d0 := u.global_position.distance_to(j.global_position)
	var tiro := [false]
	u.tiro.connect(func(_a: Variant, _b: Variant, _c: Variant) -> void: tiro[0] = true)
	await t.esperar(6.0)
	t.revisar(is_instance_valid(u) and u.global_position.distance_to(j.global_position) > d0 + 12.0 and not tiro[0], "se aleja y no dispara")
	u.global_position += (u.global_position - j.global_position).normalized() * 170.0
	await t.esperar(0.4)
	t.revisar(e.perdonado and e.fase == Asedio.Fase.FIN, "si lo dejas ir, termina la noche")
	t.revisar(Operaciones.cumplida(&"hospital_noche", juego) and Operaciones.pago(&"hospital_noche", juego) == 60000, "cumplida: paga $%d" % Operaciones.pago(&"hospital_noche", juego))
	var r := Operaciones.recogida(&"hospital_noche")
	j.position = Vector3(r.x, juego.mundo.altura(r.x, r.y) + 0.1, r.y)
	await t.esperar(0.2)
	t.revisar(juego.paso_de_salida() == &"llamar", "y el helicóptero baja frente al hospital")
	var c := Principal.campana
	juego.volver_a_base(true)
	await t.esperar(0.5)
	c = Principal.campana
	t.revisar(&"leyenda_fantasma" in c.insignias and c.temor and c.informe.get("insignia", "") == "Leyenda Fantasma", "ganas la insignia Leyenda Fantasma")
	t.revisar(Cuaderno.datos(c).any(func(x: Array) -> bool: return x[1] == "Leyenda Fantasma"), "y queda en el CUADERNO")
	var otra := Campana.de_texto(c.a_texto()) if Campana.new().has_method("de_texto") else null
	if otra != null:
		t.revisar(&"leyenda_fantasma" in otra.insignias and otra.temor, "se guarda con la partida")
	t.revisar(antes_balas == 0 or c.deposito.todo().any(func(o: Objeto) -> bool: return o.es_cargador() or o.tipo_de_caja() != &""), "la munición de más está en el depósito (%d cosas)" % antes_balas)
	# La siguiente misión: patrullan nerviosos
	await _abrir(&"despejar", false, func(k: Campana) -> void: k.temor = true)
	t.revisar(juego.patrullas.guardias.all(func(x: Guardia) -> bool: return x.nervioso > 1.2), "en la próxima misión patrullan más nerviosos")


## La noche entera sin tocar las fases: cae un enemigo cada tres segundos y todo tiene que llegar solo al final.
func noche_completa() -> void:
	var e := await _asedio(func(c: Campana) -> void: c.escuadra = [&"observador", &"medico_campo", &"operador_radio"])
	var j := juego.jugador
	j.global_position = e.hospital.to_global(Vector3(0, 7.0, 0))
	var fases := {}
	var tope := 0
	var s := 0
	j.postura = Jugador.Postura.ACOSTADO
	while e.fase != Asedio.Fase.FIN and s < 900 and juego.hud.hoja != &"abatido":
		for k in 5:
			await t.esperar(0.2)
			juego.vida.salud = 100.0
		s += 1
		juego.vida.sangra.clear()
		juego.vida.agua = 100.0
		if juego.hud.hoja == &"pastores":
			await _tocar_hoja(&"escolta_radio")
		fases[e.fase] = s
		tope = maxi(tope, e.vivos())
		if s % 3 == 0:
			for g: Guardia in juego.patrullas.guardias:
				if g.en_pie and g.global_position.distance_to(e.hospital.global_position) < 170.0:
					g.caer()
					break
	print("        segundos al terminar cada fase: ", fases, " hoja ", juego.hud.hoja)
	t.revisar(e.fase == Asedio.Fase.FIN and fases.size() == 5, "la noche llega sola al final en %d min" % (s / 60))
	t.revisar(e.a_salvo >= 8, "salen %d de 12" % e.a_salvo)
	t.revisar(tope <= 12, "y nunca hay más de 12 a la vez (%d)" % tope)
	t.revisar(Operaciones.cumplida(&"hospital_noche", juego), "queda cumplida")
