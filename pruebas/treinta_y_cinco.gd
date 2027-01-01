class_name TreintaYCinco
extends TreintaYCuatro
## Pruebas de la 0.35.0: los vivacs, la tableta, los contratos, el camuflaje en el suelo, lo guardado y cómo suena cada lugar.


func _quieta_la_gente() -> void:
	for f in juego.patrullas.dormidos.fichas:
		if f.despierto and f.guardia.en_pie:
			f.guardia.estado = Guardia.Estado.PATRULLA
			f.guardia.sospecha = 0.0


## Los seis sitios, y lo que se hace en ellos.
func vivac() -> void:
	var e := await _abrir()
	_fuera_la_escuadra()
	var m := juego.mundo
	var v := e.vivac
	for s: Array in Abierto.VIVACS:
		var p: Vector2 = s[2]
		var lejos := INF
		for q: Array in Abierto.SITIOS:
			lejos = minf(lejos, p.distance_to(q[2]) - (q[3] as float))
		var lomo := 0.0
		for k in 10:
			var b := p + Vector2.from_angle(TAU * k / 10.0) * 3.0
			lomo = maxf(lomo, absf(m.altura(b.x, b.y) - m.altura(p.x, p.y)))
		var ronda := INF
		for f in juego.patrullas.dormidos.fichas:
			for r in f.ruta:
				ronda = minf(ronda, r.distance_to(p))
		t.revisar(lejos > 150.0 and lomo < 0.9 and ronda > Vivac.SIN_NADIE, "%s: a %d m del puesto más cercano, %d de cualquier ronda y desnivel de %.1f m" % [s[1], lejos, ronda, lomo])
	t.revisar(v.aqui() == &"" and "a " in v.por_que_no() and not v.curarse(), "lejos no se puede: %s" % v.por_que_no())
	v.poner_en(&"hondonada")
	_fuera_la_escuadra()
	await t.esperar(0.6)
	t.revisar(v.aqui() == &"hondonada" and v.por_que_no() == "" and juego.jugador.is_on_floor(), "en La hondonada sí, y de pie en el suelo")
	t.revisar(juego.en_un_vivac() and juego.hud._botones.has(&"vivac"), "sale el botón USAR EL VIVAC")
	# Alguien cerca, o alerta más lejos, lo impide
	var d := juego.patrullas.dormidos
	var f: Dormidos.Ficha = d.fichas[0]
	f.p = juego.jugador.global_position + Vector3(60, 0, 0)
	d.despertar(f)
	t.revisar(v.por_que_no().begins_with("Hay alguien a"), v.por_que_no())
	f.guardia.position = juego.jugador.global_position + Vector3(220, 0, 0)
	f.guardia.estado = Guardia.Estado.ALERTA
	t.revisar(v.por_que_no().begins_with("Te están buscando"), v.por_que_no())
	f.guardia.estado = Guardia.Estado.PATRULLA
	f.guardia.position = juego.jugador.global_position + Vector3(900, 0, 0)
	d.dormir(f)
	# El pronóstico se cumple
	juego.clima.fijo = false
	var p := v.pronostico(5)
	var anuncia: Clima.Cielo = p[3][1]
	var antes := juego.campana.minutos
	t.revisar(p.size() == 5 and p == v.pronostico(5), "el pronóstico da cinco tiempos y no cambia al volver a mirarlo")
	juego.vida.herir(40.0, &"brazo_izq")
	juego.vida.agua = 20.0
	t.revisar(v.esperar_tiempo(3) and v.pasando(), "espera al tercero")
	await t.esperar(3.0)
	t.revisar(juego.clima.cielo == anuncia and absi(juego.campana.minutos - antes - ceili(p[3][0])) <= 2, "y llega %s a la hora dicha" % Clima.NOMBRE[anuncia])
	t.revisar(juego.clima.pronostico(1)[0] == p[4][1], "el cuarto sigue siendo el que viene")
	t.revisar(juego.vida.agua >= 68.0 and juego.vida.salud < 99.0, "esperando se bebe, pero no se cura (agua %d, salud %d)" % [juego.vida.agua, juego.vida.salud])
	t.revisar(v.curarse(), "curarse")
	await t.esperar(3.0)
	t.revisar(juego.vida.salud > 99.9 and juego.vida.sangra.is_empty(), "queda sano")
	# A otra hora
	for h: Array in Vivac.HORAS:
		v.esperar_hasta(h[0])
		await t.esperar(2.9)
		t.revisar(juego.campana.minutos % 1440 - (h[0] as int) in [0, 1], "%s: son las %s" % [h[1], juego.campana.texto_hora()])
	t.revisar(juego.campana.es_noche() and (juego.get_node(^"Sol") as DirectionalLight3D).light_energy < 0.2, "a las 21:00 la luz es de noche")
	# Viajar
	var eran: int = d.fichas.filter(func(x: Dormidos.Ficha) -> bool: return Dormidos.vivo(x)).size()
	antes = juego.campana.minutos
	t.revisar(v.viajar(&"canada"), "viaja a La cañada")
	await t.esperar(3.0)
	var hay := Vector2(juego.jugador.global_position.x, juego.jugador.global_position.z).distance_to(Vivac.datos(&"canada")[2])
	t.revisar(hay < 4.0 and v.aqui() == &"canada" and juego.campana.minutos - antes > 15, "llega con %d minutos de caminata" % (juego.campana.minutos - antes))
	t.revisar(m.abierto.sectores.puesto(Abierto.en_que_sector(938, -789)) and juego.jugador.is_on_floor(), "con su sector ya cargado y los pies en el suelo")
	t.revisar(eran == d.fichas.filter(func(x: Dormidos.Ficha) -> bool: return Dormidos.vivo(x)).size(), "nadie se perdió por el camino")
	t.revisar(Punto.hay(), "y quedó guardado")
	Punto.borrar()


## La tableta: abre, se toca, elige y se cierra sola si te pegan.
func tableta() -> void:
	var e := await _abrir()
	_fuera_la_escuadra()
	e.vivac.poner_en(&"hondonada")
	_fuera_la_escuadra()
	await t.esperar(0.5)
	var b := e.tableta
	var q := b.pantalla
	juego._al_tocar(&"minimapa")
	await t.esperar(0.6)
	t.revisar(b.abierta and juego.con_la_tableta() and not juego.hud.visible and not t.paused, "el minimapa abre la tableta y el juego sigue")
	t.revisar(not juego.jugador.en_mano.visible and b._cuerpo.visible, "el rifle se guarda y se ven las manos con la tableta")
	var c := b.cristal(q.size)
	t.revisar(Rect2(Vector2.ZERO, q.size).encloses(c) and absf(c.size.x / c.size.y - 1.6) < 0.01, "el cristal cabe entero: %d x %d de %d x %d" % [c.size.x, c.size.y, q.size.x, q.size.y])
	# Con el dedo, en el sitio que se dibuja
	var toca := func(id: StringName) -> void:
		var r: Rect2 = q._botones[id]
		var ahora := b.cristal(q.size)
		var p := ahora.position + r.get_center() / PantallaTableta.TALLA * ahora.size
		for abajo: bool in [true, false]:
			var ev := InputEventScreenTouch.new()
			ev.index = 0
			ev.position = p
			ev.pressed = abajo
			q._input(ev)
	await t.cuadros(2)
	q.tocar(&"puesto_molino")
	q._botones.clear()
	await _dibujar(q)
	toca.call(&"ir_ahi")
	t.revisar(e.elegido == &"molino" and Abierto.destino == Abierto.donde(&"molino") and not b.abierta, "IR AHÍ cambia el destino y la guarda")
	await t.esperar(0.4)
	t.revisar(juego.hud.visible and juego.jugador.en_mano.visible, "al guardarla vuelven los botones y el rifle")
	b.abrir(&"contratos")
	await _dibujar(q)
	toca.call(&"contrato_1")
	t.revisar(e.contrato == e.ofrecen[1] and e.elegido == e.ofrecen[1].sitio, "tomar un contrato lleva a su puesto")
	await _dibujar(q)
	toca.call(&"contrato_1")
	t.revisar(e.contrato.is_empty(), "tocarlo otra vez lo deja")
	toca.call(&"hoja_vivac")
	await _dibujar(q)
	print("        ", e.vivac.por_que_no())
	for id: StringName in [&"curarse", &"guardar", &"hora_1260", &"esperar_tiempo"]:
		t.revisar(q._botones.has(id) == (id != &"esperar_tiempo" or not juego.clima.fijo), "en el vivac: %s" % id)
	# En cada hoja, todo cabe y nada se encima
	for h: Array in PantallaTableta.HOJAS:
		q.ir(h[0])
		await _dibujar(q)
		var bien := true
		for id: StringName in q._botones:
			bien = bien and Rect2(Vector2.ZERO, PantallaTableta.TALLA).encloses((q._botones[id] as Rect2).grow(-14))
		t.revisar(bien and q._botones.size() > 4, "%s: %d botones, todos dentro" % [h[1], q._botones.size()])
	juego.vida.herir(12.0)
	await t.esperar(0.2)
	t.revisar(not b.abierta and juego.hud.visible, "un golpe la guarda sola")
	b.abrir()
	juego._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	t.revisar(not b.abierta, "el botón Atrás también")
	_ir(Vector2(-259, 400))
	await t.esperar(0.3)
	b.abrir(&"vivac")
	await _dibujar(q)
	t.revisar(not q._botones.has(&"curarse") and not q._botones.has(&"guardar"), "fuera del vivac esos botones no responden")
	b.cerrar()


## Dos cuadros: las cajas de los botones salen del dibujo.
func _dibujar(q: PantallaTableta) -> void:
	q.queue_redraw()
	await t.cuadros(2)


## Los contratos: cuatro, distintos, y cada uno se cumple o se pierde como dice.
func contratos() -> void:
	var tipos := {}
	for tanda in 12:
		var lista := Contratos.de_la_tanda(tanda, [&"aldea"])
		var sitios := lista.map(func(c: Dictionary) -> StringName: return c.sitio)
		for c in lista:
			tipos[c.tipo] = true
			if c.sitio == &"aldea" or sitios.count(c.sitio) > 1:
				tipos[&"mal"] = true
	t.revisar(tipos.size() == Contratos.TIPOS.size() and not tipos.has(&"mal"), "en doce salidas salen los cinco tipos, sin repetir puesto ni ofrecer uno limpio")
	t.revisar(Contratos.de_la_tanda(3, []) == Contratos.de_la_tanda(3, []) and Contratos.de_la_tanda(3, []) != Contratos.de_la_tanda(4, []), "cambian con cada salida, no al volver a mirar")
	var e := await _abrir()
	_fuera_la_escuadra()
	var d := juego.patrullas.dormidos
	var poner := func(tipo: StringName, s: StringName) -> Dictionary:
		var c := {"id": StringName("%s_%s" % [tipo, s]), "tipo": tipo, "sitio": s}
		e.ofrecen.append(c)
		e.tomar(c)
		return c
	# Mal tiempo y de noche: cuenta cómo está al terminar
	var c1: Dictionary = poner.call(&"tiempo", &"reten")
	juego.clima.poner(Clima.Cielo.NIEBLA)
	e._limpiar(&"reten", 0)
	t.revisar(e.como_va(c1) == &"hecho" and e.contrato.is_empty(), "limpiar con niebla cumple el de mal tiempo")
	var c2: Dictionary = poner.call(&"noche", &"huertos")
	e._limpiar(&"huertos", 0)
	t.revisar(e.como_va(c2) == &"perdido", "limpiar de día pierde el de noche")
	# El jefe, según desde dónde
	for par: Array in [[&"antena", 520.0, &"hecho"], [&"molino", 200.0, &"perdido"]]:
		var c3: Dictionary = poner.call(&"jefe", par[0])
		var f: Dormidos.Ficha = d.fichas.filter(func(x: Dormidos.Ficha) -> bool: return x.sitio == par[0] and x.rol == &"lider")[0]
		_ir(Vector2(f.p.x + (par[1] as float), f.p.z))
		if not f.despierto:
			d.despertar(f)
		f.guardia.caer()
		e._mirar_contrato()
		t.revisar(e.como_va(c3) == par[2], "abatir al jefe desde %d m: %s" % [par[1], par[2]])
	# Solo mirar
	var c4: Dictionary = poner.call(&"ojos", &"deposito")
	_ir(Vector2(640, 800))
	var k := 0
	for f in d.fichas:
		if f.sitio == &"deposito" and k < Contratos.A_MARCAR:
			if not f.despierto:
				d.despertar(f)
			f.guardia.marcado = true
			k += 1
	e._mirar_contrato()
	t.revisar(e.como_va(c4) == &"hecho", "señalar a 6 cumple el de solo mirar")
	# Sin ruido: que te descubran lo pierde
	var c5: Dictionary = poner.call(&"callado", &"cantera")
	var g: Dormidos.Ficha = d.fichas.filter(func(x: Dormidos.Ficha) -> bool: return x.sitio == &"cantera")[0]
	if not g.despierto:
		d.despertar(g)
	g.guardia.estado = Guardia.Estado.ALERTA
	g.guardia.te_ve = true
	e._mirar_contrato()
	t.revisar(e.como_va(c5) == &"perdido", "si te descubren se pierde el de sin ruido")
	t.revisar(e.cobra() == 5000 * 2 + 2500 + 3500 + 1500, "se cobran dos puestos y tres contratos: %d" % e.cobra())
	t.revisar(Operaciones.pago(&"territorio", juego) == roundi(e.cobra() * Dificultad.de("paga")), "con la dificultad encima")
	# Lo limpio sigue limpio en la salida que viene, y no se cobra dos veces
	e.al_volver(true)
	var c := Campana.de_texto(juego.campana.a_texto())
	t.revisar(c.territorio.limpios == [&"reten", &"huertos"] and c.territorio.tanda == 1, "la partida recuerda los dos puestos")
	var vieja: Dictionary = str_to_var(juego.campana.a_texto())
	vieja.erase("territorio")
	t.revisar(Campana.de_texto(var_to_str(vieja)).territorio == {}, "una partida de antes se abre igual")
	e = await _abrir_con({"limpios": [&"reten", &"huertos"], "tanda": 1})
	t.revisar(e.limpios.size() == 2 and e.cobra() == 0 and not e.basta(), "la salida siguiente empieza con 2 limpios y sin nada que cobrar")
	t.revisar(juego.patrullas.dormidos.fichas.size() == 125 - 8 - 9 and e.quedan(&"reten") == 0, "en esos no hay nadie")
	e.limpios.assign(Abierto.SITIOS.map(func(s: Array) -> StringName: return s[0]))
	e.al_volver(true)
	t.revisar(juego.campana.territorio.limpios.is_empty(), "con los diez limpios, el territorio se vuelve a llenar")
	Punto.borrar()


func _abrir_con(como: Dictionary) -> Territorio:
	await _recargar(como)
	return juego.encargo as Territorio


func _recargar(como: Dictionary) -> void:
	Principal.campana.territorio = como
	Principal.campana.operacion = &"territorio"
	juego._recargar_escena()
	await t.cuadros(12)
	juego = t.current_scene as Principal
	t.juego = juego
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await t.esperar(0.4)


## Guardar en el vivac, salir y seguir otro día.
func territorio_guarda() -> void:
	Punto.borrar()
	var e := await _abrir()
	var d := juego.patrullas.dormidos
	juego.foto = Principal.campana.a_texto()
	e.vivac.poner_en(&"hondonada")
	await t.esperar(0.5)
	_quieta_la_gente()
	for f in d.fichas:
		if f.sitio == &"reten":
			if not f.despierto:
				d.despertar(f)
			f.guardia.caer()
	await t.esperar(0.9)
	e.tomar(e.ofrecen[0] if e.ofrecen[0].sitio != &"reten" else e.ofrecen[1])
	var suyo := e.contrato.duplicate()
	juego.clima.poner(Clima.Cielo.LLUVIA)
	var sigue := juego.clima.pronostico(4)
	var hora := juego.campana.minutos
	var caidos := juego.caidos()
	var gente := juego.escuadra.gente.size() if is_instance_valid(juego.escuadra) else 0
	juego.vida.salud = 80.0
	t.revisar(e.limpios == ([&"reten"] as Array[StringName]) and Punto.hay(), "limpiar un puesto guarda solo")
	_quieta_la_gente()
	for f in d.fichas:
		if f.despierto and f.guardia.en_pie and f.guardia.position.distance_to(juego.jugador.position) < Vivac.CALMA:
			d.dormir(f)
	t.revisar(e.vivac.guardar(), "guardar en el vivac")
	var dice := Punto.resumen(Punto.leer())
	t.revisar("1 de 10" in dice[0] and "la hondonada" in dice[1], "la base diría: %s / %s" % dice)
	_ir(Vector2(300, 300))
	t.revisar(Punto.seguir(juego), "seguir")
	await t.cuadros(12)
	juego = t.current_scene as Principal
	t.juego = juego
	e = juego.encargo as Territorio
	await t.esperar(0.6)
	t.revisar(e.vivac.aqui() == &"hondonada" and juego.jugador.is_on_floor() and not juego.en_escena(), "sigues en La hondonada, sin helicóptero")
	t.revisar(e.limpios.size() == 1 and e.quedan(&"reten") == 0 and juego.caidos() == caidos, "el retén sigue limpio y cuentan los %d abatidos" % caidos)
	t.revisar(e.contrato == suyo and e.cobra() == 5000, "con tu contrato y tu paga")
	t.revisar(juego.clima.cielo == Clima.Cielo.LLUVIA and juego.clima.pronostico(4) == sigue and absi(juego.campana.minutos - hora) <= 1, "la misma hora, la misma lluvia y el mismo pronóstico")
	t.revisar((juego.escuadra.gente.size() if is_instance_valid(juego.escuadra) else 0) == gente and juego.escuadra.gente.all(func(c: Companero) -> bool: return c.global_position.distance_to(juego.jugador.global_position) < 15.0), "tu escuadra está contigo")
	t.revisar(juego.patrullas.guardias.all(func(g: Guardia) -> bool: return g.estado == Guardia.Estado.PATRULLA), "y nadie te busca")
	# Si caes, se vuelve a lo guardado
	juego._abrir(&"abatido")
	t.revisar(juego.hud._hay_punto, "al caer ofrece DESDE LO GUARDADO")
	t.paused = false
	# Volver a la base lo borra, y Protector sigue teniendo lo suyo
	juego.volver_a_base(false)
	await t.cuadros(20)
	t.revisar(not Punto.hay() and Punto.sirve_en(&"protector") and not Punto.sirve_en(&"despejar"), "abandonar borra lo guardado")


## Echado en el pasto o en el barro: los números del pedido, el tope, y que los guardias lo respeten.
func suelo() -> void:
	t.revisar(is_equal_approx(Exposicion.bono_del_suelo(false, 0.0, false), 0.15) and is_equal_approx(Exposicion.bono_del_suelo(true, 0.0, false), 0.45) and is_equal_approx(Exposicion.bono_del_suelo(true, 1.0, false), 0.63) and is_equal_approx(Exposicion.bono_del_suelo(true, 1.0, true), 0.65), "0,15 echado, 0,45 cubierto, 0,63 quieto y 0,65 de tope con lluvia")
	await _abrir()
	_fuera_la_escuadra()
	var x := juego.exposicion
	var j := juego.jugador
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	# Busca pasto y tierra pelada
	var pasto := Vector2.INF
	var pelado := Vector2.INF
	for i in 4000:
		var p := Vector2(-330, 250) + Vector2(i % 63 - 31, i / 63 - 31) * 3.0
		var q := Vector3(p.x, juego.mundo.altura(p.x, p.y), p.y)
		if juego.mundo.hay_maleza(q) or juego.mundo._hay_casa(p.x, p.y, 4.0):
			continue
		if pasto == Vector2.INF and x._hay_pasto(q):
			pasto = p
		if pelado == Vector2.INF and not range(9).any(func(k: int) -> bool: return juego.mundo.crece_pasto(p.x + cos(k * 0.7), p.y + sin(k * 0.7), x._ruido_pasto.get_noise_2d(p.x + cos(k * 0.7), p.y + sin(k * 0.7)), 0.05)):
			pelado = p
	t.revisar(pasto != Vector2.INF and pelado != Vector2.INF, "hay pasto en (%d, %d) y tierra pelada en (%d, %d)" % [pasto.x, pasto.y, pelado.x, pelado.y])
	_ir(pasto)
	j.postura = Jugador.Postura.DE_PIE
	await t.esperar(0.8)
	var de_pie := x.camuflaje
	t.revisar(x.suelo == 0.0 and j.pegado == 0.0, "de pie no suma nada")
	j.postura = Jugador.Postura.ACOSTADO
	await t.esperar(1.0)
	var antes := x.suelo
	await t.esperar(3.6)
	t.revisar(x.en_el == &"pasto" and absf(x.suelo - 0.63) < 0.01 and antes < x.suelo, "echado y quieto en el pasto suma 63 %")
	t.revisar(x.camuflaje > de_pie + 0.3 and x.letrero_del_suelo() == "EN EL PASTO +63 %", "el camuflaje sube de %d a %d %%: %s" % [roundi(de_pie * 100), roundi(x.camuflaje * 100), x.letrero_del_suelo()])
	# Lo que ve un guardia
	var d := juego.patrullas.dormidos
	var g := d.despertar(d.fichas[0])
	g.estado = Guardia.Estado.PATRULLA
	var lejos := g._limite(0.0)
	var con := j.pegado
	j.pegado = 0.0
	var sin := g._limite(0.0)
	t.revisar(absf(lejos / sin - 0.37) < 0.02, "a un guardia le baja de %d a %d m" % [roundi(sin), roundi(lejos)])
	j.pegado = con
	g.estado = Guardia.Estado.ALERTA
	g._sin_verte = 0.0
	var alerta := g._limite(0.0)
	j.pegado = 0.0
	t.revisar(alerta / g._limite(0.0) > 0.7, "si ya pelea contigo sirve menos")
	g.estado = Guardia.Estado.PATRULLA
	j.pegado = con
	# Moverse lo baja
	j.velocity = Vector3.ZERO
	x.disparaste()
	await t.esperar(0.5)
	t.revisar(x.suelo < 0.60, "disparar o moverte te quita lo de estar quieto")
	# Tierra pelada y seca: solo lo básico de la postura, que ya contaba
	j.postura = Jugador.Postura.DE_PIE
	_ir(pelado)
	await t.esperar(1.0)
	j.postura = Jugador.Postura.ACOSTADO
	await t.esperar(1.5)
	t.revisar(x.en_el == &"" and x.suelo < 0.01, "en tierra pelada y seca no suma")
	# Con lluvia, lodo; y el barro se queda encima
	juego.clima.poner(Clima.Cielo.LLUVIA)
	juego.poner_lluvia(Clima.Lluvia.LIGERA)
	juego.clima.mezcla = 1.0
	await t.esperar(5.5)
	t.revisar(x.en_el == &"barro" and absf(x.suelo - 0.65) < 0.01 and x.barro > 300.0, "con lluvia hay lodo: 65 % y quedas embarrado")
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.poner_lluvia(Clima.Lluvia.NADA)
	juego.clima.mezcla = 1.0
	await t.esperar(2.0)
	t.revisar(x.en_el == &"" and x.suelo > 0.5 and x.letrero_del_suelo().begins_with("CON BARRO"), "deja de llover y el barro sigue: %s" % x.letrero_del_suelo())


## Lo de detrás de un muro llega apagado, adentro hay cuarto, y los cerros devuelven el tiro.
func acustica() -> void:
	await _abrir()
	_fuera_la_escuadra()
	var a := juego.acustica
	t.revisar(AudioServer.get_bus_index(Acustica.TAPADO) > AudioServer.get_bus_index(&"Combate") and AudioServer.get_bus_send(AudioServer.get_bus_index(Acustica.TAPADO)) == &"Combate", "lo tapado sale por Combate: le vale el mismo volumen")
	var buses := AudioServer.bus_count
	a.preparar()
	t.revisar(AudioServer.bus_count == buses, "volver a preparar no suma canales")
	var casa: Casa = juego.mundo.casas[0]
	_ir(Abierto.REFUGIO + Vector2(9, 0))
	await _cargar()
	await t.esperar(2.5)
	t.revisar(a.encierro < 0.3, "afuera no hay cuarto (%.2f)" % a.encierro)
	juego.jugador.global_position = casa.global_position + Vector3(0, 0.4, 0)
	await t.esperar(3.5)
	t.revisar(a.encierro > 0.6, "adentro sí (%.2f)" % a.encierro)
	t.revisar(a.tapado(casa.global_position + Vector3(0, 1.5, 0) + Vector3(0, 0, 40)) or a.tapado(casa.global_position + Vector3(40, 1.5, 0)), "un tiro de afuera llega tapado")
	juego.sonar_en(&"disparo", casa.global_position + (Vector3(40, 1.5, 0) if a.tapado(casa.global_position + Vector3(40, 1.5, 0)) else Vector3(0, 1.5, 40)))
	t.revisar(juego._voces[&"disparo"].bus == Acustica.TAPADO, "sale por el canal apagado")
	juego.sonar(&"disparo")
	t.revisar(juego._voces[&"disparo"].bus == &"Combate", "y el siguiente vuelve al suyo")
	_ir(Vector2(-420, 1005))
	await t.esperar(1.0)
	a.tiro(&"disparo_338", 0.0, 1.0)
	t.revisar(not a.ecos.is_empty() and a.ecos[0] > 60.0, "los cerros devuelven el tiro a %s m" % str(a.ecos.map(func(d: float) -> int: return roundi(d))))
