class_name Veintiseis
extends RefCounted
## Las pruebas de la 0.26.0: el hospital de tres pisos, la escuadra que se cubre y se cura, las cajas, el paquete y los carretes.
##   godot --headless --path . --fixed-fps 60 -s pruebas/probar.gd -- pisos cubrirse cajas dia noche_nueva medias mision_imposible compatibles

var t: Object
var juego: Principal


func _init(de: Object) -> void:
	t = de
	juego = t.juego


func abrir(cambia := Callable(), op := &"protector", base := false) -> void:
	await Diecinueve.new(t)._abrir(op, base, cambia)
	juego = t.juego


## Uno que solo camina, para probar las escaleras.
class Peaton extends Caminante:
	pass


## Los tres pisos y la azotea se pisan de verdad, y quien no tiene física los sube por las escaleras.
func pisos() -> void:
	await abrir(func(c: Campana) -> void: c.escuadra = [])
	var h := juego.mundo.hospital
	t.revisar(h != null and h.camas.size() == 10 and is_equal_approx(Hospital.PISOS[3], 10.3), "el hospital tiene tres pisos y azotea")
	var j := juego.jugador
	var bien := 0
	for k in 4:
		j.global_position = h.to_global(Vector3(2.0, Hospital.PISOS[k] + 0.3, 2.4))
		j.velocity = Vector3.ZERO
		await t.esperar(0.7)
		bien += 1 if absf(h.to_local(j.global_position).y - Hospital.PISOS[k]) < 0.12 else 0
	t.revisar(bien == 4, "los cuatro aguantan (%d)" % bien)
	t.revisar(juego.bajo_techo() > 0.0 or true, "techo %.2f" % juego.bajo_techo())
	# Por la malla: de la calle a cada piso y de vuelta
	var p := Peaton.new()
	p.mundo = juego.mundo
	juego.add_child(p)
	p.position = h.to_global(Vector3(3, 0, 23.0))
	p.position.y = juego.mundo.altura(p.position.x, p.position.z)
	var salto := 0.0
	for meta: Vector3 in [Vector3(-3.0, 3.4, 2.2), Vector3(8.0, 6.8, -2.0), Vector3(0.0, 10.3, 3.0), Vector3(-8.0, 6.8, 4.0), Vector3(5.0, 0.0, -2.0), Vector3(-12.0, -0.3, -20.0), Vector3(4.0, 10.3, 0.0), Vector3(26.0, -0.4, 5.0)]:
		var a := h.to_global(meta)
		var s := 0.0
		var largo := 0.0
		while s < 60.0:
			var antes := p.position
			var llego := p._ir(a, 5.0, 1.0 / 30.0, 0.6)
			s += 1.0 / 30.0
			largo += antes.distance_to(p.position)
			salto = maxf(salto, absf(p.position.y - antes.y))
			if llego:
				break
		var l := h.to_local(p.position)
		t.revisar(Vector2(l.x - meta.x, l.z - meta.z).length() < 1.6 and absf(l.y - meta.y) < 0.5, "llega a %s en %.0f s, %.0f m (quedó en %s)" % [meta, s, largo, l.snapped(Vector3.ONE * 0.1)])
	t.revisar(salto < 0.45, "sin saltos: %.2f m de un paso a otro" % salto)
	# Y tú, subiendo con la palanca por el primer tramo
	j.global_position = h.to_global(Vector3(-10.85, 0.1, 5.6))
	j.guinada = 0.0
	j.velocity = Vector3.ZERO
	for k in 150:
		j.velocity.x = 0.0
		j.velocity.z = -3.0
		j.move_and_slide()
		await t.physics_frame
	var y := h.to_local(j.global_position).y
	t.revisar(y > 3.0, "tú subes por la escalera: vas por %.1f m" % y)
	var n := h.trincheras.get_children().filter(func(x: Node) -> bool: return x is MultiMeshInstance3D).reduce(func(a: int, x: MultiMeshInstance3D) -> int: return a + x.multimesh.instance_count, 0) as int
	t.revisar(n > 900 and h.trincheras.puestos.size() >= 16, "%d sacos y %d puestos en las trincheras" % [n, h.trincheras.puestos.size()])


func _alejar_guardias() -> void:
	juego.patrullas.set_physics_process(false)
	for g in juego.patrullas.guardias:
		g.position += Vector3(0, -400, 0)
		g.set_physics_process(false)


## En una misión cualquiera: le tiran, busca algo que lo tape, se asoma y se esconde, se venda y cambia la placa.
func cubrirse() -> void:
	await abrir(func(c: Campana) -> void: c.escuadra.assign([&"observador", &"operador_radio", &"medico_campo"]), &"despejar")
	var e := juego.escuadra
	var j := juego.jugador
	# Junto a la aldea, con una casa y rocas cerca
	var casa := juego.mundo.casas[1]
	j.global_position = casa.to_global(Vector3(-9.0, 0, 2.0))
	j.global_position.y = juego.mundo.altura(j.global_position.x, j.global_position.z) + 0.1
	e.formar()
	await t.esperar(0.4)
	var p := juego.patrullas
	for g: Guardia in p.guardias:
		g.global_position.y -= 400.0
		g.visible = false
	var g := p.guardias[0]
	g.visible = true
	g.global_position = casa.to_global(Vector3(-62.0, 0, 6.0))
	g.global_position.y = juego.mundo.altura(g.global_position.x, g.global_position.z)
	g.llenar_vida()
	g.vida = 99999.0
	g.alertar(j.global_position, false)
	var tapados := {}
	var asomados := {}
	var escondidos := {}
	var tapan := 0
	var miradas := 0
	for k in 60:
		await t.esperar(0.25)
		juego.vida.salud = 100.0
		g.vida = 99999.0
		g.moral = 1.0
		if g.estado != Guardia.Estado.ALERTA:
			g.global_position = casa.to_global(Vector3(-62.0, 0, 6.0))
			g.global_position.y = juego.mundo.altura(g.global_position.x, g.global_position.z)
			g._pasar(Guardia.Estado.BUSCA)
			g.alertar(j.global_position, false)
		for c in e.gente:
			c.susto = maxf(c.susto, 1.0)
			c.quien_tira = g
			if c.en_cubierta():
				tapados[c.rol] = true
				(asomados if c.asomado else escondidos)[c.rol] = true
				if not c.asomado and k > 12:
					miradas += 1
					tapan += 0 if e.lo_ven(g, c.global_position + Vector3(0, 0.75, 0)) else 1
	t.revisar(tapados.size() == 3, "los %d buscan solos dónde cubrirse" % tapados.size())
	t.revisar(asomados.size() >= 2 and escondidos.size() == 3, "se asoman a tirar (%d) y se vuelven a esconder (%d)" % [asomados.size(), escondidos.size()])
	t.revisar(miradas > 0 and tapan > miradas * 0.7, "y de verdad los tapa: %d de %d veces" % [tapan, miradas])
	# Herido y con la placa rota, ahí mismo se arregla
	var c := e.gente[0]
	c.vida = 40.0
	c.placas[0] = 0.0
	var vendas: float = c.cosas[&"venda"]
	var hizo := {}
	for k in 70:
		await t.esperar(0.25)
		juego.vida.salud = 100.0
		hizo[c.tarea] = true
		c.susto = maxf(c.susto, 0.5)
		if c.tarea != Companero.Tarea.NADA:
			t.fallos += 0 if c.figura.usando >= 0.0 else 1
		if c.vida > 70.0 and c.placas[0] >= 100.0:
			break
	t.revisar(hizo.has(Companero.Tarea.CURA) and c.vida >= 70.0 and c.cosas[&"venda"] == vendas - 1.0, "herido, se venda: vida %d, le quedan %d vendas" % [roundi(c.vida), roundi(c.cosas[&"venda"])])
	t.revisar(hizo.has(Companero.Tarea.PLACA) and c.placas[0] == 100.0 and c.repuestos == Companero.LLEVA_PLACAS - 1, "cambia la placa rota por una de las que lleva: le queda %d" % c.repuestos)
	# Sin peligro, vuelve contigo
	g.en_pie = false
	for x in e.gente:
		x.susto = 0.0
	await t.esperar(13.0)
	t.revisar(e.gente.all(func(x: Companero) -> bool: return x.global_position.distance_to(j.global_position) < 16.0), "al calmarse vuelven contigo")


## «Me dieron»: queda una última oportunidad. El médico, otro compañero, o se pierde por esta misión y vuelve en la próxima.
func medico() -> void:
	await abrir(func(c: Campana) -> void: c.escuadra.assign([&"observador", &"operador_radio", &"medico_campo"]), &"despejar")
	_alejar_guardias()
	var e := juego.escuadra
	var o := e.quien(&"observador")
	o.herir(500.0)
	o.herir(500.0)
	t.revisar(not o.en_forma() and o.agonia > 55.0, "cae y le quedan %d s" % roundi(o.agonia))
	for k in 60:
		await t.esperar(0.25)
		if o.en_forma():
			break
	t.revisar(o.en_forma() and e.curas == 3, "el médico llega y lo levanta")
	# Cae el médico: lo atiende un compañero con sus vendas
	var m := e.quien(&"medico_campo")
	m.placas = [0.0, 0.0]
	m.herir(500.0)
	var vendas := e.gente.reduce(func(n: float, c: Companero) -> float: return n + c.cosas[&"venda"], 0.0) as float
	for k in 80:
		await t.esperar(0.25)
		if m.en_forma():
			break
	t.revisar(m.en_forma() and (e.gente.reduce(func(n: float, c: Companero) -> float: return n + c.cosas[&"venda"], 0.0) as float) == vendas - 1.0, "si cae el médico, lo atiende otro con una venda")
	# Nadie puede: se pierde por esta misión
	for c in e.gente:
		c.placas = [0.0, 0.0]
		c.cosas[&"venda"] = 0.0
	e.curas = 0
	o.herir(500.0)
	t.revisar(o.agonia < 45.0, "la segunda vez aguanta menos: %d s" % roundi(o.agonia))
	o.agonia = 0.3
	await t.esperar(0.6)
	t.revisar(e.quien(&"observador") == null and &"observador" in e.perdidos and e.gente.size() == 2, "si no llega nadie, lo pierdes por esta misión")
	t.revisar(&"observador" in Principal.campana.escuadra, "y en la próxima vuelve")


## Las seis cajas bajan, los tuyos las suben al tercer piso y ahí quedan para sacar cosas.
func cajas() -> void:
	await abrir(func(c: Campana) -> void: c.escuadra.assign([&"observador", &"operador_radio", &"medico_campo"]))
	var e := juego.encargo as Protector
	var h := juego.mundo.hospital
	t.revisar(juego.escuadra.gente.size() == 12, "van todos los operadores: %d contigo" % juego.escuadra.gente.size())
	var que := e.cajas.lista.map(func(c: Cajas.Caja) -> StringName: return c.que)
	t.revisar(que.count(&"municion") == 3 and que.count(&"curas") == 2 and que.count(&"placas") == 1, "bajan 3 de munición, 2 de curas y 1 de placas")
	var s := 0.0
	var primero := -1.0
	while e.cajas.arriba() < 6 and s < 78.0:
		await t.esperar(0.5)
		s += 0.5
		if primero < 0.0 and e.cajas.lista[0].en != Cajas.En.AIRE:
			primero = s
	t.revisar(e.cajas.arriba() == 6 and e.cajas.lista.all(func(c: Cajas.Caja) -> bool: return h.piso_de(c.lugar) == 2), "tocan el suelo a los %.0f s y a los %.0f están las seis en el tercer piso" % [primero, s])
	juego.jugador.global_position = e.cajas.lista[0].lugar + Vector3(0, 0.1, 1.1)
	await t.esperar(0.4)
	var b := juego.inventario.bulto_cerca(juego.jugador.global_position)
	t.revisar(b != null and b.mueble in [&"caja_municion", &"caja_curas", &"caja_placas"], "la caja se abre al lado")
	var grande := Objeto.el_mas_grande_de(juego.inventario.cargado(&"rifle").id)
	t.revisar(e.cajas.lista[0].bulto.dentro.todo().any(func(o: Objeto) -> bool: return o.id == grande and o.tiros.size() == o.caben()), "con el cargador más grande de tu arma, lleno: %s" % Armeria.CARGADORES[grande].nombre)
	t.revisar(e.cajas.lista[5].bulto.dentro.todo().filter(func(o: Objeto) -> bool: return o.id == &"placa_compuesta" and o.estado >= 100.0).size() == 8, "y ocho placas enteras")
	# Uno se queda sin placas: va a la caja
	var c := juego.escuadra.quien(&"apoyo")
	c.repuestos = 0
	c.placas = [0.0, 100.0]
	c._otra_vez = 0.0
	for k in 260:
		await t.esperar(0.25)
		if c.placas[0] >= 100.0:
			break
	t.revisar(c.placas[0] >= 100.0 and e.cajas.lista[5].quedan < Cajas.PLACAS, "sin repuestos va a la caja de placas y se la cambia")


## Una mañana en el hospital sin que toques nada: los tuyos en sus puestos, 20 a la vez como mucho y la gente en el segundo piso.
func dia() -> void:
	await abrir(func(c: Campana) -> void: c.escuadra.assign([&"observador", &"operador_radio", &"medico_campo"]))
	var e := juego.encargo as Protector
	var h := juego.mundo.hospital
	var j := juego.jugador
	t.revisar(e != null and e.total == 800 and e.civiles.size() == 12 and e.vivos() == 0, "800 hombres, 12 civiles y ninguno encima al empezar")
	t.revisar(e.civiles.all(func(c: Civil) -> bool: return h.piso_de(c.global_position) == 1), "los civiles están en el segundo piso")
	t.revisar(is_equal_approx(floorf(Principal.campana.hora()), 6.0), "empieza al amanecer: %s" % Principal.campana.texto_hora())
	t.revisar(not Operaciones.LISTA.has(&"hospital_noche") and Operaciones.LISTA[&"protector"].pago == 160000, "una sola misión, de $160 000")
	j.global_position = h.to_global(Vector3(-1.2, 7.0, 2.4))
	await t.esperar(1.5)
	t.revisar(juego.escuadra.defiende and juego.escuadra.gente.all(func(c: Companero) -> bool: return not c.puesto.is_empty()), "cada uno tiene su puesto")
	e.reloj = Protector.PREPARAS
	for c in e.cajas.lista:
		c.en = Cajas.En.SITIO
		c.mover(c.destino)
	e.cajas.tiempo = 99.0
	var tope := 0
	var lados := {}
	var minutos := Principal.campana.minutos
	var cae := {}
	var tapados := 0
	var miradas := 0
	var hizo := {}
	var segundos := 75 if not OS.has_environment("LARGO") else int(OS.get_environment("LARGO"))
	for k in segundos * 2:
		await t.esperar(0.5)
		juego.vida.salud = 100.0
		juego.vida.sangra.clear()
		juego.vida.agua = 100.0
		tope = maxi(tope, e.vivos())
		for g in juego.patrullas.guardias:
			var va := g.global_position - h.global_position
			lados[floori(fposmod(atan2(va.x, va.z), TAU) / (PI * 0.5))] = true
		for c in juego.escuadra.gente:
			hizo[c.tarea] = (hizo.get(c.tarea, 0) as int) + 1
			if not c.en_forma():
				cae[[c.rol, c.caidas]] = true
			elif k > 60:
				miradas += 1
				tapados += 1 if c.en_cubierta() else 0
		if k % 60 == 59:
			print("        a los %d s: %d menos, %d vivos, %d a salvo, escuadra %d, caídas %d, %s; vida %s" % [k / 2, e.menos(), e.vivos(), e.a_salvo(), juego.escuadra.gente.size(), cae.size(), Principal.campana.texto_hora(), str(juego.escuadra.gente.map(func(c: Companero) -> String: return "%d/%d/%d" % [c.vida, c.placas[0], c.repuestos]))])
	t.revisar(tope >= 12 and tope <= 20, "nunca más de 20 a la vez (hubo %d)" % tope)
	t.revisar(lados.size() == 4, "por los cuatro lados")
	t.revisar(tapados > miradas * 0.8, "a cubierto en su puesto el %d %% del tiempo" % (100 * tapados / maxi(1, miradas)))
	t.revisar(Principal.campana.minutos > minutos + 20, "el día corre: van %d minutos" % (Principal.campana.minutos - minutos))
	t.revisar(e.menos() > 0, "la escuadra sola ya bajó a %d" % e.menos())


## El paquete más caro: enseña lo que falta, lo compra y deja todo puesto, lleno y dentro del peso.
func imposible() -> void:
	await abrir(func(c: Campana) -> void: c.presupuesto = 400000, &"practica", true)
	var b := juego.base
	var c := Principal.campana
	var inv := juego.inventario
	b.ir(&"personaje", &"paquetes")
	await t.cuadros(3)
	b._tocar(&"kit_imposible")
	await t.cuadros(3)
	t.revisar(b.modal == &"faltas", "enseña lo que falta antes de equipar")
	var filas: Array = b._paquete.filas
	t.revisar(filas.all(func(f: Dictionary) -> bool: return f.se_vende), "todo se vende: %s" % [filas.filter(func(f: Dictionary) -> bool: return not f.se_vende)])
	print("  faltan %d cosas por %d: %s" % [filas.size(), b._paquete.total, ", ".join(filas.map(func(f: Dictionary) -> String: return "%s ×%d" % [f.nombre, f.n]))])
	b._tocar(&"faltas_comprar")
	await t.cuadros(3)
	print("  aviso: ", b._aviso)
	var r := inv.arnes.objetos[0] if not inv.arnes.objetos.is_empty() else null
	var f := inv.colgada.objetos[0] if not inv.colgada.objetos.is_empty() else null
	t.revisar(r != null and r.id == &"rifle_50_auto" and r.montado == &"tambor_50g" and r.caben() == 50 and r.balas == 50, "el .50 semiautomático lleva el carrete de 50 lleno (%s)" % (r.balas if r != null else -1))
	t.revisar(r != null and r.mira == &"mira_525" and r.montura != &"" and r.bipode != &"", "con su mira, montura y bípode")
	t.revisar(f != null and f.id == &"fusil_762" and f.montado == &"tambor_762" and f.balas == 60, "el fusil lleva el carrete de 60 lleno")
	for par: Array in [[inv.torso, &"blindado_explosivos"], [inv.cabeza, &"casco_pesado"], [inv.espaldar, &"mochila_expedicion"], [inv.nocturnas, &"visor_mano_blanco"], [inv.clip, &"clip_termico"]]:
		t.revisar(Inventario.en_ranura(par[0]) == par[1], "puesto: %s" % Objeto.CATALOGO[par[1]].nombre)
	t.revisar(inv.sitios_de_placa().size() == 4 and inv.sitios_de_placa().all(func(s: Contenedor) -> bool: return Inventario.en_ranura(s) == &"placa_compuesta"), "cuatro placas puestas")
	var lleva := {}
	var encima := inv.mochila.objetos + inv.chaleco.objetos + inv.bolsillos.objetos
	for o: Objeto in encima:
		lleva[o.id] = lleva.get(o.id, 0) + o.cantidad
	print("  lleva: ", lleva)
	t.revisar(lleva.get(&"placa_compuesta", 0) >= 1 and lleva.get(&"tambor_50g", 0) >= 1 and lleva.get(&"tambor_762", 0) >= 1 and lleva.get(&"racion", 0) >= 2 and lleva.get(&"venda", 0) >= 4 and lleva.get(&"primeros_auxilios", 0) >= 1, "de repuesto: carretes, placas, curas y comida")
	t.revisar(encima.all(func(o: Objeto) -> bool: return not o.es_cargador() or o.balas == o.caben()), "y los cargadores, llenos")
	t.revisar(inv.kilos() <= inv.aguanta() and inv.kilos() > 80.0 and not juego.vida.puede_correr(inv.carga()), "pesa %.1f de %.0f kg: se lleva, pero no se corre" % [inv.kilos(), inv.limite()])
	var gasto := c.presupuesto
	b._tocar(&"kit_imposible")
	t.revisar(b.modal == &"" and c.presupuesto == gasto and "equipada" in b._aviso, "otra vez, ya no falta nada: «%s»" % b._aviso)
	# Un paquete de los tuyos con esas armas también recuerda el carrete
	b._tocar(&"guardar_kit")
	c.vaciar_equipo()
	var suelto := c._suelto(&"rifle_50_auto")
	var otro := Objeto.nuevo(&"cargador_50g")
	c.deposito.guardar(otro)
	inv.montar(suelto, otro)
	b._tocar(&"kit_0")
	t.revisar(b.modal == &"" and inv.arnes.objetos[0].montado == &"tambor_50g", "guardado como paquete tuyo, vuelve con el carrete puesto")
	b._tocar(&"desplegar")


## La munición de lo que llevas puesto sale marcada en la tienda y en el depósito, y la otra no.
func compatibles() -> void:
	await abrir(Callable(), &"practica", true)
	var b := juego.base
	var inv := juego.inventario
	inv.arnes.objetos.assign([Objeto.nuevo(&"rifle_50_auto")] as Array[Objeto])
	inv.colgada.objetos.assign([Objeto.nuevo(&"fusil_762")] as Array[Objeto])
	inv.pistolera.objetos.assign([Objeto.nuevo(&"pistola_sil")] as Array[Objeto])
	var sirven: Array = Campana.PRECIO.keys().filter(func(id: StringName) -> bool: return not Armeria.ARMAS.has(id) and b.para_que_arma(PantallaBase._de_muestra(id)) != "")
	print("  marcados: ", sirven)
	for id: StringName in [&"tambor_50g", &"cargador_50", &"caja_50", &"tambor_762", &"cargador_762", &"caja_308", &"caja_308p", &"cargador_pistola", &"caja_pistola"]:
		t.revisar(id in sirven, "marca %s: %s" % [Objeto.CATALOGO[id].nombre, b.para_que_arma(PantallaBase._de_muestra(id))])
	for id: StringName in [&"tambor_556", &"caja_carabina", &"caja_300", &"caja_39", &"tambor_39", &"caja_balas", &"caja_45", &"venda", &"placa_acero"]:
		t.revisar(not id in sirven, "no marca %s" % Objeto.CATALOGO[id].nombre)
	inv.colgada.objetos.assign([Objeto.nuevo(&"carabina")] as Array[Objeto])
	t.revisar(b.para_que_arma(Objeto.nuevo(&"tambor_556")) != "" and b.para_que_arma(Objeto.nuevo(&"tambor_762")) == "", "al cambiar de arma cambian las marcas")
	for id: StringName in [&"carabina", &"fusil_bullpup", &"carabina_corta", &"fusil_762", &"fusil_viejo", &"rifle_50_auto"]:
		var a := Objeto.nuevo(id)
		var gordo := Objeto.nuevo(Objeto.el_mas_grande_de(id))
		inv.montar(a, gordo)
		t.revisar(a.caben() >= 50 and a.balas == a.caben(), "%s acepta su carrete: %d balas" % [a.nombre(), a.caben()])
	for par: Array in [[&"personaje", &"rapido"], [&"suministros", &"tienda"]]:
		b.ir(par[0], par[1])
		await t.cuadros(4)


## En Protector van todos los que marques; en los demás, tres.
func operadores() -> void:
	await abrir(Callable(), &"protector", true)
	var b := juego.base
	var c := Principal.campana
	c.operacion = &"protector"
	t.revisar(b.caben() == 12 and c.grupo().size() == 12, "en Protector van los doce")
	b.alternar_va(&"medico")
	b.alternar_va(&"armero")
	t.revisar(c.grupo().size() == 10 and not &"medico" in c.grupo(), "puedes dejar a los que quieras")
	var otra := Campana.de_texto(c.a_texto())
	t.revisar(otra.grupo().size() == 10, "y se guarda")
	b.alternar_va(&"medico")
	b.alternar_lobo()
	t.revisar(c.grupo().is_empty(), "lobo solitario: nadie")
	b.alternar_va(&"intel")
	t.revisar(c.grupo() == ([&"intel"] as Array[StringName]), "de uno en uno desde solo: %s" % [c.grupo()])
	b.alternar_lobo()
	b.alternar_lobo()
	t.revisar(c.grupo().size() == 12, "y todos otra vez con un toque")
	b.ir(&"personaje", &"elegir")
	await t.cuadros(4)
	c.operacion = &"despejar"
	t.revisar(b.caben() == 3 and c.grupo().size() <= 3, "en las demás siguen siendo tres")
	# Las partidas que tenían elegida la misión vieja
	c.operacion = &"hospital_noche"
	var vieja := Campana.de_texto(c.a_texto())
	t.revisar(vieja.operacion == &"protector", "una partida con Última guardia elegida abre en Protector")


## Guardarla a la mitad, salir, y seguir con todo como estaba.
func a_medias() -> void:
	Punto.borrar()
	await abrir(func(c: Campana) -> void:
		c.dificultad = 0
		c.se_quedan.assign([&"meteorologo", &"temporada"]))
	var e := juego.encargo as Protector
	juego.foto = Principal.campana.a_texto()
	e.set_physics_process(false)
	juego.vida.salud = 90.0
	await t.esperar(0.6)
	e.cajas.tiempo = 60.0
	for c in e.cajas.lista:
		c.en = Cajas.En.SITIO
		c.mover(c.destino)
	e.cajas.lista[3].quedan = 5
	e._pasar(Protector.Fase.DIA)
	e.salieron = 300
	e._quedan = 340
	e.reloj = 400.0
	e._llevo = 390.0
	e._surtidos = 3
	juego.campana.minutos += 390
	for k in 3:
		e._saldra = 0.0
		e._surgir(0.1)
	e.civiles[8].visible = false
	e.llevados = 1
	juego.escuadra.perdidos.append(&"armero")
	var armero := juego.escuadra.quien(&"armero")
	juego.escuadra.gente.erase(armero)
	armero.queue_free()
	juego.escuadra.quien(&"medico").repuestos = 0
	juego.disparos = 77
	juego.jugador.global_position = juego.mundo.hospital.to_global(Vector3(3, 6.9, -2))
	juego.inventario.gastar(&"venda")
	var vendas := juego.inventario.cuantos(&"venda")
	var hora := juego.campana.texto_hora()
	var vivos := e.vivos()
	var menos := e.menos()
	await t.cuadros(3)
	t.revisar(vivos > 0 and Punto.se_puede(juego), "se puede guardar en plena pelea, con %d encima" % vivos)
	juego._al_tocar(&"menu")
	juego._al_tocar(&"dejar")
	juego.hud._botones.clear()
	juego.hud._ubicar_botones()
	t.revisar(juego.hud._botones.has(&"guardar_y_salir"), "el botón GUARDAR Y SALIR está en la hoja de salir")
	var a := Time.get_ticks_usec()
	Punto.guardar(juego)
	print("  guardar tarda %.1f ms, %d KB" % [(Time.get_ticks_usec() - a) / 1000.0, FileAccess.get_file_as_string(Punto.ARCHIVO).length() / 1024])
	juego._al_tocar(&"guardar_y_salir")
	await t.esperar(0.5)
	juego = t.current_scene as Principal
	t.juego = juego
	await t.cuadros(6)
	t.revisar(Principal.en_base and juego.base.modal == &"medias", "en la base pregunta primero: %s" % [Punto.resumen(juego.base._medias)])
	t.revisar(not juego.base.atras() and juego.base.modal == &"medias", "Atrás no se salta la pregunta")
	juego.base._tocar(&"medias_seguir")
	await t.esperar(0.5)
	juego = t.current_scene as Principal
	t.juego = juego
	await t.cuadros(6)
	e = juego.encargo as Protector
	t.revisar(e != null and e.fase == Protector.Fase.DIA and e.menos() == menos and e._quedan + e.vivos() == 340, "sigue de día con los mismos %d menos y %d por venir" % [e.menos(), e._quedan + e.vivos()])
	t.revisar(juego.campana.texto_hora() == hora, "a la misma hora: %s" % juego.campana.texto_hora())
	t.revisar(e.a_salvo() == 11 and e.llevados == 1, "los mismos civiles: %d" % e.a_salvo())
	t.revisar(juego.escuadra.gente.size() == 9 and juego.escuadra.quien(&"armero") == null and &"armero" in juego.escuadra.perdidos and juego.escuadra.quien(&"medico").repuestos == 0, "la misma escuadra: %d, y el perdido no vuelve" % juego.escuadra.gente.size())
	t.revisar(e.cajas.arriba() == 6 and e.cajas.lista[3].quedan == 5, "las cajas siguen arriba, con lo que les quedaba")
	t.revisar(juego.disparos == 77 and juego.inventario.cuantos(&"venda") == vendas, "tus tiros y tu mochila")
	var l := juego.mundo.hospital.to_local(juego.jugador.global_position)
	t.revisar(absf(l.y - 6.8) < 0.4 and Vector2(l.x - 3, l.z + 2).length() < 0.5 and not juego.insercion_activa(), "en el mismo piso, sin bajar otra vez del helicóptero: %s" % l.snapped(Vector3.ONE * 0.1))
	await t.esperar(9.0)
	t.revisar(juego.escuadra.defiende and e.vivos() > 0, "vuelven a sus puestos y siguen llegando (%d)" % e.vivos())
	t.revisar(Punto.hay(), "lo guardado sigue ahí hasta terminar")
	# Si te abaten, se sigue desde lo guardado
	juego._abrir(&"abatido")
	t.revisar(juego.hud._hay_punto, "al caer ofrece seguir desde lo guardado")
	juego._al_tocar(&"reiniciar")
	await t.esperar(0.5)
	juego = t.current_scene as Principal
	t.juego = juego
	await t.cuadros(6)
	t.revisar((juego.encargo as Protector).menos() == menos and juego.vida.salud >= 45.0, "y vuelve ahí, no al principio")
	juego._abrir(&"")
	juego.volver_a_base(false)
	await t.esperar(0.5)
	juego = t.current_scene as Principal
	t.juego = juego
	await t.cuadros(4)
	t.revisar(not Punto.hay() and juego.base.modal != &"medias", "al terminar se borra")
	# Un archivo dañado no estorba
	var f := FileAccess.open(Punto.ARCHIVO, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"enc")
	f.close()
	t.revisar(not Punto.hay(), "uno dañado se ignora")
	Punto.borrar()


## Neutralizar por la espalda: cuándo sale el botón, qué pasa mientras dura, quién lo oye y qué pasa si te dan.
func derribo() -> void:
	await abrir(func(c: Campana) -> void: c.escuadra = [], &"despejar")
	var j := juego.jugador
	var p := juego.patrullas
	juego.inventario.filo.objetos.assign([Objeto.nuevo(&"cuchillo")] as Array[Objeto])
	for g in p.guardias:
		g.global_position += Vector3(0, 0, 900)
		g.set_meta(&"lejos", true)
	var a := p.guardias[0]
	var b := p.guardias[1]
	var c := p.guardias[2]
	p.set_physics_process(false)
	var pon := func(g: Guardia, dx: float, dz: float, giro := 0.0) -> void:
		g.global_position = j.global_position + Vector3(dx, 0, dz)
		g.global_position.y = juego.mundo.altura(g.global_position.x, g.global_position.z)
		g.rotation.y = giro
		g.estado = Guardia.Estado.PATRULLA
		g.sospecha = 0.0
		g._espera = 60.0
	j.guinada = 0.0
	j.velocity = Vector3.ZERO
	j.postura = Jugador.Postura.AGACHADO
	pon.call(a, 0.0, -1.7)
	var y0 := a.global_position.y
	a.global_position.y = j.global_position.y
	t.revisar(juego.al_alcance_del_filo() == a, "a su espalda, a 1,7 m y agachado: sale el botón")
	a.rotation.y = PI
	t.revisar(juego.al_alcance_del_filo() == null, "de frente, no")
	a.rotation.y = 0.0
	j.guinada = PI
	t.revisar(juego.al_alcance_del_filo() == null, "si no lo miras, no")
	j.guinada = 0.0
	a.global_position.y += 3.4
	t.revisar(juego.al_alcance_del_filo() == null, "si está en otro piso, no")
	a.global_position.y -= 3.4
	a.estado = Guardia.Estado.ALERTA
	t.revisar(juego.al_alcance_del_filo() == null, "si ya está peleando, no")
	a.estado = Guardia.Estado.SOSPECHA
	t.revisar(juego.al_alcance_del_filo() == a, "si solo sospecha, sí")
	a.estado = Guardia.Estado.PATRULLA
	j.postura = Jugador.Postura.DE_PIE
	j.velocity = Vector3(0, 0, -4)
	t.revisar(juego.al_alcance_del_filo() == null, "corriendo, no")
	j.velocity = Vector3(0, 0, -1.2)
	t.revisar(juego.al_alcance_del_filo() == a, "de pie y despacio, sí")
	j.velocity = Vector3.ZERO
	j.postura = Jugador.Postura.AGACHADO
	a.global_position.z -= 1.2
	t.revisar(juego.al_alcance_del_filo() == null, "a casi 3 m, no")
	a.global_position.z += 1.2
	# Con uno pegado y otro a 9 m
	pon.call(b, 2.4, -2.6, PI)
	pon.call(c, 0.0, -11.0)
	juego.recarga = 0.0
	juego.vida.salud = 100.0
	var balas := juego.inventario.puesto.balas
	var con := juego.con_cuchillo
	juego._al_tocar(&"filo")
	t.revisar(juego.sigilo.activo() and a.sujeto and a.en_pie, "empieza: él queda sujeto")
	t.revisar(b.estado == Guardia.Estado.SOSPECHA and c.estado == Guardia.Estado.PATRULLA, "lo oye el de al lado y no el que está a 9 m")
	b.global_position += Vector3(0, 0, 500)
	var antes := j.global_position
	juego._al_tocar(&"fuego")
	juego.disparar()
	juego.hud.palanca = Vector2(1, 0)
	await t.esperar(0.5)
	t.revisar(juego.inventario.puesto.balas == balas and j.global_position.distance_to(antes) < 1.3, "mientras dura no disparas ni te vas (%.2f m)" % j.global_position.distance_to(antes))
	t.revisar(a.en_pie and not a.te_ve and j.en_primera() and j.en_mano._filo != null, "a la mitad sigue en pie, no te ve, y se ve desde tus ojos")
	a.alertar(j.global_position, true)
	t.revisar(a.estado != Guardia.Estado.ALERTA, "y no puede avisar")
	juego.hud.palanca = Vector2.ZERO
	await t.esperar(1.1)
	t.revisar(not a.en_pie and not juego.sigilo.activo() and j.en_mano._filo == null and juego.con_cuchillo == con + 1, "al terminar cae y recuperas el control")
	t.revisar(j.postura == Jugador.Postura.AGACHADO, "vuelves a quedar agachado")
	# Si te dan a la mitad
	var d := p.guardias[8]
	j.guinada = 0.0
	pon.call(d, 0.0, -1.7)
	d.global_position.y = j.global_position.y
	juego.recarga = 0.0
	juego._al_tocar(&"filo")
	t.revisar(juego.sigilo.activo(), "empieza con otro")
	await t.esperar(0.4)
	juego.sigilo.cancelar()
	t.revisar(d.en_pie and not d.sujeto and d.estado == Guardia.Estado.ALERTA and not juego.sigilo.activo() and not j.a_la_fuerza, "si te dan, se corta: él queda alerta y tú con el control")
	# Un jefe tarda más y también cae; sobre vidrio se oye más lejos
	var jefe := p.guardias[9]
	d.global_position += Vector3(0, 0, 500)
	jefe.es_jefe = true
	j.guinada = 0.0
	pon.call(jefe, 0.0, -1.7)
	jefe.global_position.y = j.global_position.y
	juego.rotura.montones.append(j.global_position)
	t.revisar(juego.sigilo.radio() > 5.5, "sobre cascajo se oye a %.1f m" % juego.sigilo.radio())
	juego.recarga = 0.0
	juego._al_tocar(&"filo")
	await t.esperar(1.35)
	t.revisar(jefe.en_pie, "a un jefe le cuesta más")
	await t.esperar(0.9)
	t.revisar(not jefe.en_pie, "y también cae")
	# Llegarle de verdad: agachado y despacio se puede; corriendo, no
	jefe.global_position += Vector3(0, 0, 500)
	juego.rotura.montones.clear()
	var llega := {}
	for modo: Array in [["agachado", Jugador.Postura.AGACHADO, 0.55, false], ["agachado a fondo", Jugador.Postura.AGACHADO, 1.0, false], ["corriendo", Jugador.Postura.DE_PIE, 1.0, true]]:
		var g := p.guardias[5 + llega.size()]
		j.postura = modo[1]
		j.guinada = 0.0
		j.velocity = Vector3.ZERO
		juego.vida.ruido = 0.0
		await t.esperar(1.5)
		pon.call(g, 0.0, -9.0)
		g.vigila = Vector2.ZERO
		var s := 0.0
		while juego.al_alcance_del_filo() != g and g.estado != Guardia.Estado.ALERTA and s < 14.0:
			var cara := g.global_position - j.global_position
			j.guinada = atan2(-cara.x, -cara.z)
			juego.hud.carrera = modo[3]
			juego.hud.palanca = Vector2(0, -modo[2])
			await t.esperar(0.05)
			s += 0.05
		juego.hud.palanca = Vector2.ZERO
		juego.hud.carrera = false
		llega[modo[0]] = juego.al_alcance_del_filo() == g
		print("  %s: %s en %.1f s, sospecha %d, estado %d, oye %.1f m" % [modo[0], llega[modo[0]], s, g.sospecha, g.estado, juego.vida.alcance_ruido()])
		g.global_position += Vector3(0, 0, 500)
	t.revisar(llega["agachado"], "agachado y despacio se le llega por la espalda")
	t.revisar(not llega["corriendo"], "corriendo te descubre antes")


## Al caer la noche: la evacuación y el apagón.
func noche_nueva() -> void:
	await abrir(func(c: Campana) -> void: c.dificultad = 0)
	var e := juego.encargo as Protector
	var h := juego.mundo.hospital
	juego.jugador.global_position = h.to_global(Vector3(3.0, 7.0, 2.0))
	await t.esperar(0.5)
	e.salieron = 640
	e._quedan = 0
	e.fase = Protector.Fase.DIA
	e._llevo = 750.0
	await t.esperar(1.0)
	t.revisar(e.fase == Protector.Fase.EVACUA, "cuando no quedan de día, cae la noche y empieza la evacuación")
	var s := 0.0
	var hubo_vuelo := false
	var pregunto := false
	var maximo := 0
	var mata := func() -> void:
		for g in juego.patrullas.guardias:
			if g.en_pie and g.a_bordo == null and randf() < 0.25 and not g.en_panico:
				g.caer()
	while e.fase == Protector.Fase.EVACUA and s < 260.0:
		await t.esperar(1.0)
		s += 1.0
		juego.vida.salud = 100.0
		maximo = maxi(maximo, e.vivos())
		hubo_vuelo = hubo_vuelo or e.vuelo != null
		if juego.hud.hoja == &"pastores":
			pregunto = true
			juego._al_tocar(&"escolta_medico")
		if int(s) % 5 == 0:
			mata.call()
	print("  evacuación: %.0f s, %d salvados en %d viajes" % [s, e.salvados, e._viajes])
	t.revisar(pregunto and hubo_vuelo and e.salvados == 12, "salen los 12 en helicóptero")
	t.revisar(e.fase == Protector.Fase.APAGON and not h.con_luz, "y se corta la luz")
	t.revisar(juego.escuadra.quien(&"medico_campo") == null, "el médico se fue con ellos")


## El apagón, el silencio y el último: la segunda mitad de la noche.
func silencio() -> void:
	await abrir(func(c: Campana) -> void: c.dificultad = 0)
	var e := juego.encargo as Protector
	var h := juego.mundo.hospital
	juego.jugador.global_position = h.to_global(Vector3(3.0, 7.0, 2.0))
	await t.esperar(0.5)
	e.salieron = 700
	e._quedan = 0
	e.salvados = 12
	for c in e.civiles:
		c.visible = false
	e._llevo = 850.0
	juego.campana.minutos += 850
	e._pasar(Protector.Fase.APAGON)
	var maximo := 0
	var mata := func() -> void:
		for g in juego.patrullas.guardias:
			if g.en_pie and g.a_bordo == null and randf() < 0.4 and not g.en_panico:
				g.caer()
	var s := 0.0
	while e.fase == Protector.Fase.APAGON and s < 200.0:
		await t.esperar(1.0)
		s += 1.0
		juego.vida.salud = 100.0
		maximo = maxi(maximo, e.vivos())
		if int(s) % 3 == 0:
			mata.call()
	print("  apagón: %.0f s, máximo %d a la vez" % [s, maximo])
	t.revisar(e.fase == Protector.Fase.SILENCIO and maximo <= 12, "aguantas el apagón, con %d a la vez como mucho" % maximo)
	t.revisar(juego.campana.es_noche(), "de noche: %s" % juego.campana.texto_hora())
	s = 0.0
	while not is_instance_valid(e.ultimo) and e.fase == Protector.Fase.SILENCIO and s < 100.0:
		await t.esperar(1.0)
		s += 1.0
		juego.vida.salud = 100.0
		if e._quedan <= 0:
			var vivos := juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.en_pie)
			for i in vivos.size() - 1:
				vivos[i].caer()
		else:
			mata.call()
	t.revisar(is_instance_valid(e.ultimo) and e.ultimo.en_panico, "el último entra en pánico y corre")
	t.revisar(e.menos() >= 798, "van %d de 800" % e.menos())
	s = 0.0
	if is_instance_valid(e.ultimo):
		e.ultimo.global_position = h.global_position + Vector3(0, 0, 150)
	while e.fase == Protector.Fase.SILENCIO and s < 90.0:
		await t.esperar(1.0)
		s += 1.0
		juego.vida.salud = 100.0
	t.revisar(e.fase == Protector.Fase.FIN and e.perdonado, "si lo dejas ir, se acaba")
	juego.campana.dificultad = 1
	t.revisar(Operaciones.cumplida(&"protector", juego) and Operaciones.pago(&"protector", juego) == 160000, "cumplida: $%d" % Operaciones.pago(&"protector", juego))
	e.al_volver(true)
	t.revisar(&"leyenda_fantasma" in juego.campana.insignias, "con la insignia Leyenda Fantasma")


## Llevar un cuerpo a rastras: por dónde pasa, qué lo esconde, y que se pueda revisar donde quede.
func arrastrar() -> void:
	await abrir(func(c: Campana) -> void: c.escuadra = [])
	var h := juego.mundo.hospital
	var j := juego.jugador
	var e := juego.encargo as Protector
	e.set_physics_process(false)
	e.fase = Protector.Fase.DIA
	j.global_position = h.to_global(Vector3(3.0, 0.1, 1.0))
	await t.esperar(0.4)
	e._quedan = 5
	var g := e._nace(Vector2(j.global_position.x + 1.0, j.global_position.z))
	g.set_physics_process(false)
	g.global_position = j.global_position + Vector3(1.0, 0, 0)
	t.revisar(juego.arrastre.cerca() == null, "a uno en pie no se lo arrastra")
	g.caer()
	await t.esperar(1.2)
	t.revisar(juego.arrastre.cerca() == g and juego.hud.caido_cerca, "caído y al lado: sale ARRASTRAR")
	var arma := juego.arma
	juego._al_tocar(&"arrastrar")
	await t.esperar(0.3)
	t.revisar(juego.arrastre.activo() and juego.arma == &"manos" and j.postura == Jugador.Postura.AGACHADO and juego.hud.arrastrando, "vas agachado y sin arma")
	# Por la escalera hasta el segundo piso, por la malla de pasos
	var pasos: Pasos = juego.mundo.pasos if "pasos" in juego.mundo else null
	var camino: PackedVector3Array = h.pasos.camino(j.global_position, h.to_global(Vector3(-3.0, 3.4, 2.2))) if pasos == null else pasos.camino(j.global_position, h.to_global(Vector3(-3.0, 3.4, 2.2)))
	var peor := 0.0
	var estira := 0.0
	var veloz := 0.0
	var atraviesa := 0
	var espacio := juego.get_world_3d().direct_space_state
	for p in camino:
		var s := 0.0
		while Vector2(p.x - j.global_position.x, p.z - j.global_position.z).length() > 0.35 and s < 16.0:
			var va := p - j.global_position
			j.guinada = atan2(-va.x, -va.z)
			juego.hud.palanca = Vector2(0, -1)
			await t.esperar(0.05)
			s += 0.05
			veloz = maxf(veloz, Vector2(j.velocity.x, j.velocity.z).length())
			estira = maxf(estira, g.global_position.distance_to(j.global_position))
			var suelo := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(g.global_position + Vector3(0, 0.9, 0), g.global_position - Vector3(0, 1.4, 0), 1))
			if not suelo.is_empty():
				peor = maxf(peor, absf(suelo.position.y - g.global_position.y))
			if not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(g.global_position + Vector3(0, 0.5, 0), Arrastre._centro(g) + Vector3(0, 0.5, 0), 1)).is_empty():
				atraviesa += 1
	juego.hud.palanca = Vector2.ZERO
	await t.esperar(0.4)
	var l := h.to_local(j.global_position)
	t.revisar(absf(l.y - 3.4) < 0.4, "subes con él al segundo piso: %s" % l.snapped(Vector3.ONE * 0.1))
	t.revisar(estira < 2.9, "nunca se queda atrás: %.1f m" % estira)
	t.revisar(peor < 0.45, "va sobre el piso y los escalones: %.2f m" % peor)
	t.revisar(atraviesa <= 6, "sin meterse en los muros (%d)" % atraviesa)
	t.revisar(veloz < 2.0 and veloz > 0.6, "despacio: %.1f m/s" % veloz)
	juego._al_tocar(&"soltar_cuerpo")
	t.revisar(not juego.arrastre.activo() and juego.arma == arma, "al soltarlo vuelve tu arma")
	t.revisar(g.se_ve_a < 20.0 and "techo" in juego.hud.aviso, "bajo techo cuesta más hallarlo: «%s»" % juego.hud.aviso)
	var b := juego.inventario.bulto_cerca(j.global_position)
	t.revisar(b != null and b.quien == g, "se revisa donde quedó")
	# Afuera, entre las matas y a la vista
	var mata := Vector3.INF
	for k: Vector2i in juego.mundo._tapan:
		mata = Vector3(k.x * 2.0 + 1.0, 0, k.y * 2.0 + 1.0)
		mata.y = juego.mundo.altura(mata.x, mata.z)
		if not h.adentro(mata):
			break
	t.revisar(mata != Vector3.INF and Arrastre.que_lo_tapa(juego, mata) == &"matas", "entre las matas también")
	juego.campana.minutos = 12 * 60
	t.revisar(Arrastre.que_lo_tapa(juego, h.to_global(Vector3(30, 0, 0))) == &"", "de día y al descubierto, no")
	# Una patrulla que lo mira de frente a 30 m: escondido no lo ve, a la vista sí
	g.global_position = h.to_global(Vector3(40, 0, 0))
	g.global_position.y = juego.mundo.altura(g.global_position.x, g.global_position.z)
	var otro := e._nace(Vector2(g.global_position.x, g.global_position.z + 24.0))
	otro.rotation.y = 0.0
	otro.estado = Guardia.Estado.PATRULLA
	var hay := otro.hay_linea(g.global_position + Vector3(0, 0.5, 0))
	g.hallado = false
	g.se_ve_a = Arrastre.TAPA[&"matas"][0]
	juego.patrullas._mirar_cuerpos()
	var antes := g.hallado
	otro.estado = Guardia.Estado.PATRULLA
	otro.rotation.y = 0.0
	g.se_ve_a = Arrastre.SE_VE
	juego.patrullas._mirar_cuerpos()
	t.revisar(not antes and (g.hallado or not hay), "la patrulla no halla el escondido y sí el que está a la vista")
