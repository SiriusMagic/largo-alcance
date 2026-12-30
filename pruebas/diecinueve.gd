class_name Diecinueve
extends RefCounted
## Pruebas de la 0.19.0: manos libres y ruedas, recarga inteligente, dificultad, personajes, cuaderno, apariencia, granadas,
## blindajes por zona, mochilas por tipo, la nieve, el recolector y los encargos Cacería y Protector.

var t: Object           ## pruebas/probar.gd
var juego: Principal


func _init(de: Object) -> void:
	t = de
	juego = t.juego


func _abrir(operacion: StringName, base := false, cambia := Callable()) -> void:
	var c := Campana.new()
	c.operacion = operacion
	c.lluvia = false
	c.minutos = 11 * 60
	if cambia.is_valid():
		cambia.call(c)
	Principal.campana = c
	Principal.en_base = base
	Principal.con_guardias = Operaciones.LISTA[operacion].guardias
	t.desde_el_mirador = false
	await t._abrir_escena()
	juego = t.juego
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = Insercion.SUELTA
		await t.esperar(1.5)


# --- Manos, ruedas, recarga y placas -------------------------------------------------------------

func ruedas() -> void:
	await _abrir(&"despejar")
	var inv := juego.inventario
	juego.empunar(&"rifle")
	await t.esperar(1.5)
	Ruedas.elegir(juego, &"armas", &"manos")
	await t.esperar(1.5)
	t.revisar(juego.jugador.arma == &"manos" and not inv.arnes.objetos.is_empty(), "manos libres: el arma pasa a la espalda y no se pierde")
	for r: StringName in [&"herramientas", &"placas", &"recarga", &"armas", &"jeringa", &"granadas"]:
		var ops := Ruedas.opciones(juego, r)
		t.revisar(ops.size() >= 2 and ops.size() <= 8, "la rueda %s tiene %d opciones" % [r, ops.size()])
	# Recarga que se cancela
	juego.empunar(&"rifle")
	await t.esperar(1.5)
	var o := inv.cargado(&"rifle")
	o.tiros.resize(2)
	Ruedas.recargar(juego, &"auto")
	await t.esperar(0.4)
	t.revisar(juego.recargando > 0.0, "RECARGAR empieza")
	juego._al_tocar(&"recargar_valle")
	await t.esperar(0.3)
	t.revisar(juego.recargando <= 0.0 and o.balas == 2, "y otro toque la cancela sin perder balas")
	# Granadas
	for id: StringName in Granada.CUALES:
		inv.guardar(Objeto.nuevo(id, 1))
	var j := juego.jugador
	j.cabeceo = -0.02
	Ruedas.elegir(juego, &"granadas", &"granada_humo")
	t.revisar(Ruedas.granada_lista(juego) == &"granada_humo", "la rueda deja lista la de humo")
	juego._cambio = 0.0
	juego.lanzar_granada()
	t.revisar(inv.cuantos(&"granada_humo") == 0 and inv.cuantos(&"granada") == 1, "se gasta la elegida y no otra")
	await t.esperar(5.5)
	t.revisar(Nube.vivas.size() == 1, "la de humo deja una nube")
	var n := Nube.vivas[0]
	var g := juego.patrullas.guardias[0]
	var lado := j.global_position.direction_to(n.global_position)
	g.position = n.global_position + lado * 14.0
	g.position.y = juego.mundo.altura(g.position.x, g.position.z)
	g.look_at(Vector3(j.global_position.x, g.global_position.y, j.global_position.z))
	t.revisar(Nube.tapa(g.ojos(), j.ojos()) and not g._lo_ve(g.global_position.distance_to(j.global_position), 0.0), "a través del humo no te ven")
	n.queue_free()
	await t.esperar(0.1)
	t.revisar(not Nube.tapa(g.ojos(), j.ojos()), "sin humo, nada tapa")
	# Aturdir y cegar
	g.aturdir(3.0, 5.0)
	var antes := g.global_position
	await t.esperar(1.0)
	t.revisar(g._aturdido > 0.0 and g.global_position.distance_to(antes) < 0.1 and not g.turno, "aturdido no camina ni dispara")
	juego.aturdir(j.ojos() - j.camara_activa().global_basis.z * 3.0, true)
	await t.esperar(0.1)
	t.revisar(juego._ceguera > 1.0 and juego.hud.ceguera > 0.9, "tu propia cegadora también te ciega")
	await t.esperar(3.6)
	t.revisar(juego.hud.ceguera <= 0.01, "y se pasa")
	# Gas, con máscara y sin ella
	juego.vida.salud = 100.0
	var aire := juego.vida.aire
	juego.respirar_gas()
	t.revisar(juego.vida.aire < aire, "el gas te ahoga")
	inv.cara.objetos.clear()
	inv.cara.poner(Objeto.nuevo(&"mascara_gas"), Vector2i.ZERO)
	aire = juego.vida.aire
	juego.respirar_gas()
	t.revisar(juego.vida.aire == aire, "con máscara antigás, no")


func inteligente() -> void:
	await _abrir(&"practica", true)
	var c := Principal.campana
	var inv := juego.inventario
	for caja: StringName in [&"caja_balas_t", &"caja_balas_p"]:
		if Objeto.CATALOGO.has(caja):
			c.deposito.guardar(Objeto.nuevo(caja, 30))
	inv.almacen = c.deposito
	var o := inv.cargado(&"rifle")
	var tipos := o.acepta()
	var traza: StringName = tipos.filter(func(x: StringName) -> bool: return Objeto.BALAS[x].has("traza"))[0]
	var perfora: StringName = tipos.filter(func(x: StringName) -> bool: return Objeto.BALAS[x].get("perfora", false))[0]
	c.deposito.guardar(Objeto.nuevo(Objeto.BALAS[traza].caja, 20))
	c.deposito.guardar(Objeto.nuevo(Objeto.BALAS[perfora].caja, 40))
	var r := Dotacion.mezclar(inv, o, 4)
	t.revisar(o.balas == o.caben() and o.tiros.count(traza) == 1 and o.tiros.count(perfora) == 4, "recarga inteligente: 1 trazadora por 4 perforantes %s" % [r])
	r = Dotacion.mezclar(inv, o, 2)
	t.revisar(o.balas == o.caben() and o.tiros.count(traza) >= 1 and o.tiros.count(perfora) <= 4, "la proporción se cambia: %d y %d" % [o.tiros.count(traza), o.tiros.count(perfora)])
	# Cargadores compatibles
	t.revisar(Objeto.nuevo(&"cargador").sirve_en(true) != "" and Objeto.nuevo(&"cargador_39").sirve_en(true) != "", "cada cargador dice en qué armas entra: %s" % Objeto.nuevo(&"cargador").sirve_en(true))
	# Equipar rápido completa la dotación con botellas llenas y sin pasarse de peso
	for id: StringName in [&"botella", &"racion", &"barrita", &"venda", &"torniquete", &"pila", &"chocolate", &"manta_termica"]:
		c.deposito.guardar(Objeto.nuevo(id, 4).completar() if id == &"botella" else Objeto.nuevo(id, mini(4, Objeto.CATALOGO[id].max)))
	c.deposito.guardar(Objeto.nuevo(&"granada_humo", 2))
	var puestas := Dotacion.surtir(c, &"nieve")
	t.revisar(inv.cuantos(&"granada_humo") == 2 and not puestas.faltan.any(func(f: Array) -> bool: return f[0] in Granada.CUALES), "y las granadas que tengas; si no tienes, no las cobra")
	t.revisar(inv.cuantos(&"manta_termica") >= 1 and inv.cuantos(&"botella") + inv.cuantos(&"agua") * 2 >= 3 and inv.cuantos(&"botella_vacia") == 0 and inv.kilos() <= inv.limite(), "paquete Nieve: manta, agua llena y sin pasar el peso (%.1f de %.0f kg) %s" % [inv.kilos(), inv.limite(), puestas.faltan])
	# Sin rifle también se sale
	juego.base.ir(&"personaje", &"equipamiento")
	var rifle := inv.arnes.objetos[0]
	t.revisar(inv.pasar(rifle, c.deposito) and inv.arnes.objetos.is_empty(), "el rifle principal se puede quitar")
	juego.vestir()
	await t.esperar(0.2)
	t.revisar(is_instance_valid(juego.jugador), "y el operador se viste sin él")
	# Una partida va y vuelve con todo lo nuevo
	c.dificultad = 3
	c.elegidos[&"granadas"] = &"granada_gas"
	c.deposito.objetos.filter(func(x: Objeto) -> bool: return x.id == rifle.id)[0].camo = &"tigre"
	var otra := Campana.de_texto(c.a_texto())
	t.revisar(otra.dificultad == 3 and otra.elegidos[&"granadas"] == &"granada_gas" and otra.deposito.objetos.any(func(x: Objeto) -> bool: return x.camo == &"tigre"), "la partida guarda dificultad, rueda y camuflaje")


func blindaje() -> void:
	await _abrir(&"practica", true)
	var c := Principal.campana
	var inv := juego.inventario
	inv.almacen = c.deposito
	t.revisar(Blindaje.NIVELES.keys().all(func(id: StringName) -> bool: return Objeto.CATALOGO.has(id) and Campana.PRECIO.has(id)) and Blindaje.NIVELES.size() == 13, "13 chalecos con su cuadro de zonas")
	t.revisar(not inv.costado_izq.sostiene() and inv.frente.sostiene(), "el portaplacas de siempre lleva dos placas")
	c.deposito.guardar(Objeto.nuevo(&"porta_cuatro"))
	var cuatro: Objeto = c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"porta_cuatro")[0]
	t.revisar(inv.cambiar_pieza(cuatro, inv.torso) and inv.sitios_de_placa().size() == 4, "con el de cuatro aparecen los costados")
	for en: Contenedor in [inv.costado_izq, inv.costado_der]:
		c.deposito.guardar(Objeto.nuevo(&"placa_acero"))
		t.revisar(inv.cambiar_pieza(c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"placa_acero")[0], en), "%s puesta" % en.nombre)
	var g := inv.parar_golpe(20.0, 0.0, &"torax", 1.0)
	t.revisar(g[0] < 8.0 and inv.costado_der.objetos[0].estado < 100.0 and inv.costado_izq.objetos[0].estado == 100.0, "un tiro de costado pega en la placa de ese lado: %s" % g[1])
	var otra := Campana.de_texto(c.a_texto())
	t.revisar(not otra.inventario.costado_izq.objetos.is_empty() and Inventario.en_ranura(otra.inventario.torso) == &"porta_cuatro", "las cuatro placas se guardan en la partida")
	# Al pasar a uno que no las sostiene, van al depósito y no se pierden
	var placas := func() -> int: return (inv.todo() + c.deposito.objetos + inv.frente.objetos + inv.espalda.objetos + inv.costado_izq.objetos + inv.costado_der.objetos).filter(func(o: Objeto) -> bool: return o.dato("ranura") == &"placa").size()
	var eran: int = placas.call()
	c.deposito.guardar(Objeto.nuevo(&"pechera_cuatro"))
	t.revisar(inv.cambiar_pieza(c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"pechera_cuatro")[0], inv.torso) and inv.frente.objetos.is_empty() and inv.costado_izq.objetos.is_empty() and placas.call() == eran, "una pechera no lleva placas: las %d siguen contigo o en el depósito" % eran)
	# Por zonas
	inv.torso.objetos.clear()
	inv.torso.poner(Objeto.nuevo(&"blindado_completo").completar(), Vector2i.ZERO)
	inv.ajustar_chaleco()
	seed(3)
	t.revisar(inv.parar_golpe(20.0, 1.0, &"pierna_izq")[0] < 16.0, "la armadura completa cubre las piernas")
	inv.torso.objetos[0] = Objeto.nuevo(&"chaleco").completar()
	inv.ajustar_chaleco()
	t.revisar(inv.parar_golpe(20.0, 1.0, &"pierna_izq")[0] == 20.0, "el portaplacas no")
	t.revisar(inv.aliviar_explosion(40.0) > 35.0, "una explosión casi no la frena un portaplacas")
	inv.torso.objetos[0] = Objeto.nuevo(&"blindado_explosivos").completar()
	t.revisar(is_equal_approx(inv.aliviar_explosion(40.0), 10.0), "y el traje antiexplosivos la baja 75 %")
	# Mochilas: bolsillos con nombre
	var mal: Array = []
	for id: StringName in Campana.PRECIO.keys():
		if Objeto.CATALOGO[id].get("ranura", &"") != &"mochila":
			continue
		var m := Objeto.nuevo(id).dentro
		var celdas := {}
		for b: Array in m.bloques:
			for y in (b[0] as Rect2i).size.y:
				for x in (b[0] as Rect2i).size.x:
					var p: Vector2i = (b[0] as Rect2i).position + Vector2i(x, y)
					if celdas.has(p) or p.x >= m.ancho or p.y >= m.alto:
						mal.append([id, p])
					celdas[p] = true
		if not m.bloques.is_empty() and celdas.size() != m.ancho * m.alto:
			mal.append([id, celdas.size()])
	t.revisar(mal.is_empty(), "los bolsillos de cada mochila llenan su cuadrícula sin pisarse %s" % [mal])
	var grande := Objeto.nuevo(&"mochila_grande").dentro
	var placa := Objeto.nuevo(&"placa_ligera")
	grande.guardar(placa)
	var humo := Objeto.nuevo(&"granada_humo")
	grande.guardar(humo)
	t.revisar(grande.bolsa_en(placa.celda) == &"placas" and grande.bolsa_en(humo.celda) == &"arrojadizos", "cada cosa busca primero su bolsillo")
	t.revisar(not grande.cabe(Objeto.nuevo(&"venda"), Vector2i(0, 7)), "y en el de placas no entra una venda")
	var funda := Objeto.nuevo(&"mochila_arma").dentro
	var arma := Objeto.nuevo(&"rifle_50")
	t.revisar(funda.guardar(arma) and funda.bolsa_en(arma.celda) == &"arma", "la funda lleva un arma larga más")
	# La vitrina de la tienda
	var b := juego.base
	c.presupuesto = 100000
	b.ir(&"suministros", &"comprar")
	for cual: StringName in [&"chalecos", &"mochilas"]:
		b.categoria = cual
		for k in 3:
			b._tocar(&"ordenar_tienda")
			await t.process_frame
			await t.process_frame
			var encima: String = t._encimados()
			t.revisar(encima == "", "vitrina de %s ordenada por %s, sin botones encimados %s" % [cual, Estante.ORDENES[cual][b.orden_tienda].to_lower(), encima])
	b.en_vitrina = &"mochila_expedicion"
	b._tocar(&"pedir_y_poner")
	t.revisar(Inventario.en_ranura(inv.espaldar) == &"mochila_expedicion" and is_equal_approx(inv.limite(), 95.0), "PEDIR Y PONERME la compra y la deja puesta")


# --- Personajes, cuaderno, apariencia y dificultad -------------------------------------------------

func gente() -> void:
	await _abrir(&"practica", true)
	var c := Principal.campana
	var b := juego.base
	var inv := juego.inventario
	var antes := inv.cargado(&"rifle").id
	for cual: StringName in Escuadra.ROLES:
		c.elegir_personaje(cual)
		t.revisar(c.personaje == cual and inv.cargado(&"rifle").id == antes and not cual in c.escuadra, "jugar como %s no te quita el rifle" % Escuadra.NOMBRE[cual].to_lower())
	c.elegir_personaje(&"francotirador")
	c.escuadra.assign([&"observador", &"medico_campo"])
	b.ir(&"contactos")
	await t.process_frame
	b.alternar_lobo()
	t.revisar(c.escuadra.is_empty(), "lobo solitario: vas sin nadie")
	b.alternar_lobo()
	t.revisar(c.escuadra.size() == 2 and &"medico_campo" in c.escuadra, "y al quitar la casilla vuelven los de antes")
	# El cuaderno
	c.minutos = 700
	Cuaderno.baja(c, 812, &"rifle", &"valle", Cuaderno.En.CABEZA)
	Cuaderno.baja(c, 40, &"larga", &"nieve", Cuaderno.En.CUERPO)
	b.ir(&"cuaderno")
	for p: Array in Gente.PESTANAS_CUADERNO:
		b.ir(&"cuaderno", p[0])
		await t.process_frame
		await t.process_frame
		t.revisar(t._encimados() == "", "cuaderno, pestaña %s" % p[1])
	t.revisar(Campana.de_texto(c.a_texto()).cuaderno.recursive_equal(c.cuaderno, 4), "el cuaderno se guarda")
	# Largo del cañón: cambia peso, alcance y rapidez
	var o := inv.cargado(&"rifle")
	var kilos := o.kilos()
	var serie := juego.datos_arma()
	var fusil := Armeria.ARMAS[&"carabina"]
	o.largo = 1
	var largo := juego.datos_arma()
	t.revisar(o.kilos() > kilos and (largo.salto as float) < (serie.salto as float) and (Apariencia.con_canon(fusil, 1).alcance as float) > (fusil.alcance as float) and Apariencia.rapidez_al_apuntar(o.largo) < 1.0, "cañón largo: más peso, menos salto y, en los fusiles, más alcance; tarda más en apuntar")
	o.largo = -1
	t.revisar(o.kilos() < kilos and Apariencia.rapidez_al_apuntar(o.largo) > 1.0, "y el corto, al revés")
	o.largo = 0
	var mal: Array = []
	for camo: StringName in Apariencia.CAMUFLAJES:
		if camo != &"" and not ResourceLoader.exists("res://mundo/camos/%s.png" % camo):
			mal.append(camo)
	for calco: StringName in Apariencia.CALCOS:
		if calco != &"" and not ResourceLoader.exists("res://mundo/calcos/%s.png" % calco):
			mal.append(calco)
	t.revisar(mal.is_empty() and Apariencia.CAMUFLAJES.size() >= 15 and Apariencia.AMULETOS.size() >= 10, "camuflajes y calcomanías con su dibujo %s" % [mal])
	# Dificultad
	var vistas: Array = []
	for k in 4:
		c.dificultad = k
		vistas.append(Dificultad.de("punteria"))
	t.revisar(vistas[0] < vistas[1] and vistas[1] < vistas[2] and vistas[2] < vistas[3], "fácil, media, difícil y Ranger suben la puntería %s" % [vistas])


# --- La nieve y el recolector -----------------------------------------------------------------------

func nevada() -> void:
	await _abrir(&"nieve_puesto")
	t.revisar(juego.mundo.nevado and juego.clima.grados < 0 and juego.patrullas.guardias.size() >= 28, "el paso helado: %d °C y %d milicianos" % [juego.clima.grados, juego.patrullas.guardias.size()])
	t.revisar(absf(juego.falta_al_objetivo() - 2000.0) < 80.0, "el helicóptero te deja a %d m" % roundi(juego.falta_al_objetivo()))
	t.revisar(juego.patrullas.guardias.all(func(g: Guardia) -> bool: return g.de_nieve), "con ropa de nieve")
	t.revisar(juego.fauna.manadas.map(func(m: Dictionary) -> StringName: return m.especie).has(&"lobo"), "y lobos, renos y liebres")
	var temp := juego.vida.temperatura
	await t.esperar(6.0)
	t.revisar(juego.vida.temperatura <= temp, "sin abrigo, el frío baja la temperatura")
	await _abrir(&"despejar", false, func(c: Campana) -> void: c.lluvia = true)
	juego.clima.poner(Clima.Cielo.LLUVIA)
	juego.clima.mezcla = 1.0
	juego.poner_lluvia(juego.clima.lluvia)
	var r := Objeto.nuevo(&"recolector")
	juego.inventario.guardar(r)
	t.revisar(juego.armar_recolector(r), "el recolector se arma en el suelo")
	await t.esperar(9.0)
	t.revisar(juego.recolector != null, "y queda puesto")
	if juego.recolector != null:
		var agua := juego.recolector.agua
		juego.recolector.avanzar(60.0, 1.0)
		t.revisar(juego.recolector.agua > agua, "con lluvia se llena: %.2f litros" % juego.recolector.agua)


# --- Los encargos grandes ---------------------------------------------------------------------------

func _cae(todos: bool) -> void:
	for g: Guardia in juego.patrullas.guardias.duplicate():
		if g.en_pie and not g.es_jefe and (todos or g.oleada):
			g.caer()


func caceria() -> void:
	await _abrir(&"caceria")
	var e := juego.encargo as Caceria
	t.revisar(e != null and e.vivos() == 20 and e.total == 200, "Cacería: 20 al principio, de 200")
	t.revisar(absf(juego.falta_al_objetivo() - 2000.0) < 80.0, "el helicóptero te deja a %d m del jefe" % roundi(juego.falta_al_objetivo()))
	var j := juego.jugador
	j.position = Vector3(20, juego.mundo.altura(20, 90) + 0.1, 90)
	for k in 40:
		await t.esperar(0.1)
		if e.paso != Caceria.Paso.LEJOS:
			break
	t.revisar(e.paso == Caceria.Paso.VIENEN and is_instance_valid(e.pastor) and e.nino.nino, "aparecen un pastor y un niño")
	t.revisar(e.pastor.find_children("*", "CollisionObject3D", true, false).is_empty() and e.nino.find_children("*", "CollisionObject3D", true, false).is_empty(), "las balas no los tocan: no son un blanco")
	e.pastor.position = j.global_position + Vector3(0, 0, -5.5)
	for k in 60:
		await t.process_frame
		if juego.hud.hoja == &"pastores":
			break
	t.revisar(juego.hud.hoja == &"pastores" and t.paused, "al encontrarte, el juego se detiene y eliges")
	juego.hud._ubicar_botones()
	t.revisar([&"soltar", &"atar", &"abatir"].all(func(b: StringName) -> bool: return juego.hud._botones.has(b)), "tres salidas: dejarlos ir, atarlos o abatir al pastor")
	juego._al_tocar(&"atar")
	await t.esperar(0.3)
	t.revisar(not t.paused and e.decision == &"atar" and e._atando > 0.0 and e._alarma < 0.0, "atarlos toma unos segundos")
	await t.esperar(12.5)
	t.revisar(e._alarma > 400.0 and e.parte_del_pago() == 1.0 and not e.en_marcha, "y da unos 9 minutos, sin bajar el pago")
	e._alarma = 0.1
	await t.esperar(1.0)
	t.revisar(e.en_marcha and juego.descubierto, "cuando avisan, salen por ti")
	var tope := 0
	for ronda in 3:
		_cae(true)
		for k in 14:
			await t.esperar(1.0)
			juego.vida.salud = 100.0
			tope = maxi(tope, e.vivos())
	t.revisar(tope <= 20 and e.salieron > 50 and e.oleada >= 3, "van %d oleadas y nunca hay más de %d a la vez (%d salieron)" % [e.oleada, tope, e.salieron])
	t.revisar(juego.patrullas.guardias.size() < 45, "los caídos viejos se recogen: %d en escena" % juego.patrullas.guardias.size())
	juego.patrullas.jefe.caer()
	t.revisar(Operaciones.cumplida(&"caceria", juego) and Operaciones.pago(&"caceria", juego) == 50000, "cae el jefe: $50 000")
	e.decision = &"abatir"
	t.revisar(Operaciones.pago(&"caceria", juego) == 25000, "si abatiste al pastor, la mitad")
	var s := Operaciones.recogida(&"caceria")
	j.position = Vector3(s.x + 9, juego.mundo.altura(s.x + 9, s.y) + 0.1, s.y)
	await t.esperar(0.2)
	t.revisar(juego.paso_de_salida() == &"llamar", "y te recogen donde bajaste")


func protector() -> void:
	await _abrir(&"protector")
	var e := juego.encargo as Protector
	t.revisar(e != null and e.total == 500 and e.a_salvo() == 12 and e.vivos() == 0, "Protector: 12 civiles, 500 por venir y ninguno todavía")
	t.revisar(e.oleadas() == 25 and is_instance_valid(e.hospital), "en 25 oleadas de 20")
	t.revisar(juego.inventario.bultos.any(func(b: Inventario.Bulto) -> bool: return b.mueble == &"suministros" and b.dentro.objetos.size() >= 8), "hay suministros adentro")
	var j := juego.jugador
	j.global_position = e.hospital.to_global(Vector3(0, 7.0, 0))
	await t.esperar(0.5)
	t.revisar(j.global_position.y > e.hospital.global_position.y + 6.5, "la azotea aguanta")
	juego.vida.salud = 100.0
	e._espera = 0.1
	var tope := 0
	var lados := {}
	var minutos := Principal.campana.minutos
	for k in 16:
		await t.esperar(1.0)
		juego.vida.salud = 100.0
		tope = maxi(tope, e.vivos())
	for g in juego.patrullas.guardias:
		var va := g.global_position - e.hospital.global_position
		lados[floori(fposmod(atan2(va.x, va.z), TAU) / (PI * 0.5))] = true
	t.revisar(tope == 20 and lados.size() >= 3, "20 a la vez, por %d lados" % lados.size())
	t.revisar(Principal.campana.minutos - minutos >= 11, "el reloj corre rápido: %d minutos en 16 s" % (Principal.campana.minutos - minutos))
	var g: Guardia = juego.patrullas.guardias.filter(func(x: Guardia) -> bool: return x.en_pie)[0]
	var p := e.hospital.to_global(Vector3(3, 0, 8.6))
	g.position = Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)
	g.asedia = 6.95
	await t.esperar(0.4)
	t.revisar(g.lleva != null and e.a_salvo() == 11, "quien llega a la pared se lleva a alguien")
	g.caer()
	await t.esperar(0.2)
	t.revisar(e.a_salvo() == 12, "si lo detienes, vuelve")
	e.civiles[0].visible = false
	e.paso_ya = Protector.DURA - 0.2
	await t.esperar(0.6)
	t.revisar(e.termino and Operaciones.cumplida(&"protector", juego), "al pasar el día, se retiran")
	t.revisar(Operaciones.pago(&"protector", juego) == roundi(100000 * 11.0 / 12.0), "paga según los que quedan a salvo: $%d" % Operaciones.pago(&"protector", juego))
	j.position = Vector3(Operaciones.recogida(&"protector").x, 0, Operaciones.recogida(&"protector").y)
	j.position.y = juego.mundo.altura(j.position.x, j.position.z) + 0.1
	await t.esperar(0.2)
	t.revisar(juego.paso_de_salida() == &"llamar", "y el helicóptero baja frente al hospital")
