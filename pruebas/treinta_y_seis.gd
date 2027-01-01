class_name TreintaYSeis
extends TreintaYCuatro
## Pruebas de la 0.36.0: la niebla, el campo de visión, el telémetro, las marcas, el aire en la mira y los tiros de kilómetro y medio.


func _cielo(c: Clima.Cielo) -> void:
	juego.clima.poner(c)
	juego.clima.mezcla = 1.0
	juego.clima.antes = c
	juego.poner_lluvia(juego.clima.lluvia)
	juego.poner_hora(11.0)


## Cuánto tapa el aire a esa distancia, de 0 a 1, a simple vista o por el lente.
func _tapa(metros: float, lente := false) -> float:
	var e := juego.jugador.ambiente_mira() if lente else (juego.get_node(^"Ambiente") as WorldEnvironment).environment
	return 1.0 - exp(-metros * e.fog_density)


func aire() -> void:
	await _abrir()
	_fuera_la_escuadra()
	Ajustes.graficos = 1
	_cielo(Clima.Cielo.NUBLADO)
	t.revisar(_tapa(464.0) < 0.08 and _tapa(750.0) < 0.12, "nublado: a 464 m tapa el %d %% y a 750 m el %d %%" % [_tapa(464.0) * 100.0, _tapa(750.0) * 100.0])
	t.revisar(_tapa(3800.0) > 0.40, "y en las montañas de 3.800 m sí hay bruma (%d %%)" % (_tapa(3800.0) * 100.0))
	_cielo(Clima.Cielo.DESPEJADO)
	t.revisar(_tapa(750.0) < 0.09, "despejado, más limpio todavía (%d %%)" % (_tapa(750.0) * 100.0))
	# El mal tiempo tapa lo que tapaba: la base por lo que multiplica cada cielo
	for c: Clima.Cielo in [Clima.Cielo.LLUVIA, Clima.Cielo.TORMENTA, Clima.Cielo.NIEBLA, Clima.Cielo.ARENA]:
		_cielo(c)
		var e := (juego.get_node(^"Ambiente") as WorldEnvironment).environment
		t.revisar(is_equal_approx(e.fog_density, 0.00036 * (Clima.DATOS[c][1] as float)) and is_equal_approx(juego.jugador.ambiente_mira().fog_density, e.fog_density * 0.5), "%s tapa igual que antes" % Clima.NOMBRE[c])
	for m: StringName in [&"selva", &"nieve"]:
		var c := Clima.new()
		c.mapa = m
		c.cielo = Clima.Cielo.NUBLADO
		c.antes = Clima.Cielo.NUBLADO
		t.revisar(c.niebla() == 1.3 and c.niebla_por_el_lente() == 0.65, "en %s no cambia" % m)
	# Lo que ven ellos no depende de la bruma que se dibuja
	t.revisar(Clima.DATOS[Clima.Cielo.NUBLADO][2] == 1.0 and Clima.DATOS[Clima.Cielo.DESPEJADO][2] == 1.0, "y ellos te ven desde tan lejos como antes")
	# Por la mira: de cerca limpio, de lejos pierde contraste y filo
	_cielo(Clima.Cielo.NUBLADO)
	var v := juego.vista_mira
	_ir(Vector2(-161, 238), Vector2(150, 50))
	juego._cambiar_vista(Jugador.Vista.MIRA)
	juego.jugador.aumento = 3
	await t.esperar(1.0)
	v.lejos = 378.0
	t.revisar(v.de_lejos() == 0.0, "a 378 m el aire no quita nada")
	var poco := v.calor()
	v.lejos = 1500.0
	t.revisar(v.de_lejos() > 0.55 and v.de_lejos() < 0.9, "a 1.500 m, %d %%" % (v.de_lejos() * 100.0))
	t.revisar(v.calor() > poco and v.calor() < 0.25, "nublado ondula poco, y más de lejos (%.2f y %.2f)" % [poco, v.calor()])
	_cielo(Clima.Cielo.DESPEJADO)
	v.lejos = 1500.0
	t.revisar(v.calor() > 0.25, "con sol, más (%.2f)" % v.calor())
	juego.jugador.mirar_a(Vector3(150, juego.mundo.altura(150, 50), 50))
	await t.esperar(1.5)
	t.revisar(absf(v.lejos - juego.jugador.ojos().distance_to(Vector3(150, juego.mundo.altura(150, 50), 50))) < 60.0, "sabe cuánto aire hay hasta lo que apuntas: %d m" % v.lejos)
	t.revisar(v._aire.visible and v._aire.get_index() < juego.hud.get_index(), "el aire se dibuja debajo de la retícula, que queda nítida")
	Ajustes.graficos = 0
	await t.cuadros(3)
	t.revisar(not v._aire.visible, "en BAJA no se copia la pantalla")
	Ajustes.graficos = 1


func campo() -> void:
	await _abrir()
	# De fábrica, y quien traía el de antes
	t.revisar(Ajustes.fila(&"campo_vista")[4].min == 50, "la barra baja hasta 50")
	for caso: Array in [[64, false, 55], [75, false, 75], [60, false, 60], [64, true, 64]]:
		var c := ConfigFile.new()
		Ajustes.guardar()
		c.load(Ajustes.ARCHIVO)
		c.set_value("ajustes", "campo_vista", caso[0])
		if not caso[1]:
			c.erase_section_key("ajustes", "campo_visto")
		c.save(Ajustes.ARCHIVO)
		Ajustes._leido = false
		Ajustes.leer()
		t.revisar(Ajustes.campo_vista == caso[2], "tenía %d%s: queda en %d" % [caso[0], ", puesto a mano ya en esta versión" if caso[1] else "", Ajustes.campo_vista])
	Ajustes.campo_vista = 55
	# El arma mide lo mismo en la pantalla que con 64
	var j := juego.jugador
	var mide := func() -> float:
		var n: Node3D = j.en_mano._armas[j.arma].nodo
		var a := j._camara.unproject_position(n.global_position)
		var b := j._camara.unproject_position(n.global_position + j._camara.global_basis.y * 0.1)
		return a.distance_to(b)
	_fuera_la_escuadra()
	await t.esperar(1.5)
	var nuevo: float = mide.call()
	Ajustes.campo_vista = 64
	await t.esperar(1.5)
	var viejo: float = mide.call()
	t.revisar(absf(nuevo / viejo - 1.0) < 0.06, "el arma no tapa más que antes (%.0f y %.0f píxeles)" % [nuevo, viejo])
	Ajustes.campo_vista = 55
	# El aumento: de un paso al otro, lo que dice el número
	j.cambiar_vista(Jugador.Vista.TELEMETRO)
	j.aumento = 0
	var a4 := tan(j.campo() * 0.5)
	j.aumento = 2
	t.revisar(absf(a4 / tan(j.campo() * 0.5) / 4.0 - 1.0) < 0.01, "de 4× a 16× todo se ve %.2f veces más grande" % (a4 / tan(j.campo() * 0.5)))


func medir_lejos() -> void:
	var e := await _abrir()
	_fuera_la_escuadra()
	var j := juego.jugador
	var hud := juego.hud
	t.revisar(hud._texto_de_distancia() == "TOCA MEDIR", "sin haber medido lo dice: %s" % hud._texto_de_distancia())
	var visor := juego.inventario.visor
	visor.objetos.clear()
	visor.poner(Objeto.nuevo(&"telemetro_500"), Vector2i.ZERO)
	_ir(Vector2(-161, 238), Vector2(150, 50))
	await t.esperar(0.5)
	j.cambiar_vista(Jugador.Vista.TELEMETRO)
	var lee := func(p: Vector3) -> String:
		j.mirar_a(p)
		juego.medir()
		await t.esperar(0.6)
		return hud._texto_de_distancia()
	var a := Vector3(150, juego.mundo.altura(150, 50) + 0.2, 50)
	var texto: String = await lee.call(a)
	t.revisar(texto.ends_with(" m") and absf(hud.distancia - j.ojos().distance_to(a)) < 15.0, "a la aldea: %s" % texto)
	texto = await lee.call(Vector3(-161, 1600, 200))
	t.revisar(texto == "CIELO" and hud.distancia == -2.0, "al cielo: %s" % texto)
	texto = await lee.call(Vector3(670, juego.mundo.altura(670, -960), -960))
	t.revisar(texto == "MÁS DE 500 m" and hud.distancia == -3.0, "más allá de lo que mide el aparato: %s" % texto)
	# Barrido por todo el horizonte: si hay algo a menos de 2 km, siempre hay lectura
	visor.objetos.clear()
	visor.poner(Objeto.nuevo(&"telemetro_2000"), Vector2i.ZERO)
	var mal := 0
	var leidas := 0
	for k in 36:
		j.guinada = TAU * k / 36.0
		j.cabeceo = -0.02
		var eco := juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(j.ojos(), j.ojos() + j.direccion() * 2000.0, 1))
		juego.medir()
		await t.esperar(0.5)
		if not eco.is_empty():
			leidas += 1
			mal += 1 if hud.distancia <= 0.0 else 0
	t.revisar(leidas > 20 and mal == 0, "de %d direcciones con algo a menos de 2 km, leyó %d" % [leidas, leidas - mal])
	# La brújula, la guía y el mapa señalan el mismo sitio
	j.cambiar_vista(Jugador.Vista.VALLE)
	e.elegir(&"huertos")
	_ir(Vector2(-397, 571) + Vector2(4, 4), Vector2(150, 50))
	await t.esperar(0.4)
	var de := Vector2(j.position.x, j.position.z).distance_to(Abierto.donde(&"huertos"))
	t.revisar(absf(hud.objetivo - de) < 3.0 and juego._guia().begins_with("Los huertos: a %d m, al oeste, a tu izquierda" % roundi(de)), "el rombo y la guía dicen lo mismo: %s" % juego._guia())
	j.mirar_a(Vector3(-890, 30, 440))
	await t.cuadros(2)
	t.revisar(juego._guia().ends_with("de frente"), "y al girar: %s" % juego._guia())


## Los siete muros de tiro largo: se ve el puesto por el boquete, y una bala con la corrección del juego llega y acierta.
func tiro_largo() -> void:
	var e := await _abrir()
	_fuera_la_escuadra()
	var m := juego.mundo
	var largos: Array = Abierto.SITIOS.filter(func(s: Array) -> bool: return not Abierto.tiro_largo(s[0]).is_empty())
	t.revisar(largos.size() == 7, "%d de los diez puestos tienen su muro de tiro largo" % largos.size())
	juego.inventario.visor.objetos.clear()
	juego.inventario.visor.poner(Objeto.nuevo(&"telemetro_2000"), Vector2i.ZERO)
	for s: Array in largos:
		var l := Abierto.tiro_largo(s[0])
		var r: Ruina = m.ruinas.filter(func(x: Ruina) -> bool: return Vector2(x.position.x, x.position.z).distance_to(l[0]) < 1.0)[0]
		var tr := r.troneras[0]
		juego.jugador.cambiar_vista(Jugador.Vista.VALLE)
		juego.jugador.global_position = tr.centro - Vector3(tr.sale.x, 0, tr.sale.y) * 0.9 + Vector3(0, 0.25, 0)
		juego.jugador.velocity = Vector3.ZERO
		if s[0] != &"caserio":               # en uno se deja a todos alarmados: el de la mira tiene que despertar igual
			juego.patrullas.dormidos.pasa_el_tiempo(5)
		await t.esperar(0.8)
		var ojo := juego.jugador.ojos()
		# Uno de sus hombres, quieto en un sitio que se vea
		var blanco: Dormidos.Ficha = null
		for f in juego.patrullas.dormidos.fichas:
			if f.sitio != s[0] or blanco != null or f.despierto:
				continue
			for p in f.ruta:
				var ahi := Vector3(p.x, m.altura(p.x, p.y), p.y)
				if juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, ahi + Vector3(0, 0.9, 0), 1)).is_empty():
					blanco = f
					f.p = ahi
					f.espera = 99.0
					break
		t.revisar(l[1] >= 1395.0 and l[1] <= 1800.0 and blanco != null, "%s: a %d m, y por el boquete se ve a su gente" % [s[1], l[1]])
		if blanco == null:
			continue
		juego.jugador.cambiar_vista(Jugador.Vista.MIRA)
		for i in 90:
			juego.jugador.mirar_a(blanco.p + Vector3(0, 1.1, 0))
			await t.cuadros(1)
			if blanco.despierto:
				break
		var g := blanco.guardia
		if g == null or not blanco.despierto:
			t.revisar(false, "no despertó en la mira, a %d m; despiertos %d de %d; campo %.3f; ángulo %.3f" % [blanco.p.distance_to(ojo), juego.patrullas.dormidos.despiertos(), juego.patrullas.dormidos.tope(), juego.jugador.campo(), juego.jugador.direccion().angle_to(blanco.p - ojo)])
			continue
		g.set_physics_process(false)
		g.set_process(false)
		var c := g.centro()
		var d := c - ojo
		var mils := Balistica.correccion(Vector2(d.x, d.z).length(), d.y)
		var baja := -Balistica.altura_en(Vector2(d.x, d.z).length(), atan2(d.y, Vector2(d.x, d.z).length()) + Balistica.angulo_cero()).x + d.y
		juego.jugador.mirar_a(c)
		juego.jugador.golpe_retroceso = 0.0
		juego.torreta = snappedf(mils, 0.1)
		juego.deriva = 0.0
		juego.recarga = 0.0
		juego._cambio = 0.0
		juego.cargador = 5
		var tenia := g.vida
		juego.disparar()
		await t.esperar(4.2)
		t.revisar(not g.en_pie or g.vida < tenia, "  tiro a %d m: la bala baja %.1f m, %.1f en la torreta, y acierta" % [d.length(), baja, mils])
	# Al llegar se anuncia, y la tableta lo dice
	juego.jugador.cambiar_vista(Jugador.Vista.VALLE)
	t.revisar(e._dicho.size() == 7, "al llegar a cada muro el juego dice qué se ve desde ahí")
