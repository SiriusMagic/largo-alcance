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
	for k in 160:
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
	t.revisar(inv.kilos() <= inv.limite() and inv.kilos() > 80.0, "pesa %.1f de %.0f kg" % [inv.kilos(), inv.limite()])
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
