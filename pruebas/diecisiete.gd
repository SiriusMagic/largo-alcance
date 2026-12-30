class_name Diecisiete
extends RefCounted
## Lo que estrena la 0.17.0. Lo llama probar.gd con  -- mover | deposito | salida | ...

var t                     ## probar.gd: revisar, esperar, juego
var juego: Principal


func _init(quien) -> void:
	t = quien
	juego = quien.juego


func _cuerpo(k: int) -> Inventario.Bulto:
	var b := Inventario.Bulto.new()
	b.lugar = juego.jugador.global_position
	b.cuerpo = &"fusilero"
	b.dentro = Contenedor.new("Fusilero caído", 6, 5)
	var arma := Objeto.nuevo(&"fusil_viejo")
	arma.tiros.resize(13)
	b.dentro.guardar(arma)
	for d: Array in [[&"cargador_39", 1, 5], [&"cargador_39", 1, 13], [&"caja_39", 11, -1], [&"pan", 2, -1], [&"venda", 1, -1], [&"botella", 1, -1]].slice(0, 3 + k % 4):
		var o := Objeto.nuevo(d[0], d[1])
		if d[2] >= 0:
			o.tiros.resize(d[2])
		b.dentro.guardar(o)
	for o in b.dentro.todo():
		o.hallado = true
	juego.inventario.bultos.append(b)
	return b


## Nada encimado ni fuera de su cuadrícula.
func _en_orden(c: Contenedor) -> bool:
	return c.objetos.all(func(o: Objeto) -> bool: return o.cantidad > 0 and c.cabe(o, o.celda))


# --- A a E: mover sin perder nada ------------------------------------------------------------------

func mover() -> void:
	var inv := juego.inventario
	var p := juego.pantalla_mochila
	# E. Las cuentas se ven desde que se abre
	var g: Guardia = juego.patrullas.guardias[0] if not juego.patrullas.guardias.is_empty() else null
	if g != null:
		var suyo := Botin.de_enemigo(g, 3)
		t.revisar(not suyo.buscado and suyo.objetos.all(func(o: Objeto) -> bool: return o.caben() == 0 or suyo.a_la_vista(o)), "el arma y los cargadores de un caído se ven con sus balas sin buscar")
	# A. El cargador 5/30 del video: del cuerpo a la mochila, con el dedo
	var b := _cuerpo(0)
	p.abrir(b)
	var cinco: Objeto = b.dentro.objetos.filter(func(o: Objeto) -> bool: return o.balas == 5)[0]
	var antes := inv.censo()
	var kilos := inv.kilos()
	var valor := p.valor_del_botin()
	var hueco := inv.mochila.hueco(cinco, false)
	if hueco.x < 0:
		inv.mochila.quitar(inv.mochila.objetos.back())
		antes = inv.censo()
		kilos = inv.kilos()
		hueco = inv.mochila.hueco(cinco, false)
	t.arrastrar_celda(p, b.dentro, cinco.celda, inv.mochila, hueco)
	t.revisar(inv.contenedor_de(cinco) == inv.mochila and cinco.balas == 5 and inv.censo() == antes, "el cargador 5/30 pasa del cuerpo a la mochila con sus balas")
	t.revisar(inv.kilos() > kilos and p.valor_del_botin() > valor, "y al soltarlo cambian el peso y el valor (%.2f a %.2f kg)" % [kilos, inv.kilos()])
	# B. Cambio con la mochila llena
	inv.mochila.objetos.clear()
	while inv.mochila.guardar(Objeto.nuevo(&"kit_medico")):
		pass
	while inv.mochila.guardar(_llena(&"venda")):
		pass
	var vacia := Objeto.nuevo(&"agua_vacia")
	inv.mochila.quitar(inv.mochila.objetos[0])
	inv.mochila.poner(vacia, Vector2i.ZERO)
	t.revisar(inv.mochila.hueco(cinco).x < 0, "mochila llena")
	var cama := Objeto.nuevo(&"kit_medico")
	b.dentro.guardar(cama)
	antes = inv.censo()
	var r := p.pasaria(cama, inv.mochila, vacia.celda, vacia.celda)
	t.revisar(r.bien and r.que == &"cambiar" and inv.contenedor_de(vacia) == inv.mochila, "el borde dice que se puede cambiar, y sin tocar nada")
	t.arrastrar_celda(p, b.dentro, cama.celda, inv.mochila, vacia.celda)
	t.revisar(inv.contenedor_de(cama) == inv.mochila and inv.contenedor_de(vacia) == b.dentro and inv.censo() == antes, "una cosa sobre la cantimplora vacía, con todo lleno: se cambian")
	t.revisar(_en_orden(inv.mochila) and _en_orden(b.dentro), "y cada una entró con su forma")
	var grande := Objeto.nuevo(&"rifle_308")
	b.dentro.objetos.clear()
	b.dentro.guardar(grande)
	antes = inv.censo()
	r = p.pasaria(grande, inv.mochila, Vector2i.ZERO, Vector2i.ZERO)
	t.revisar(not r.bien and not p.mover(grande, inv.mochila, Vector2i.ZERO, Vector2i.ZERO) and inv.contenedor_de(grande) == b.dentro and inv.censo() == antes and p._aviso == Inventario.NO_CABE,
		"un rifle de 6×2 no cabe donde había 2×2, aunque sobren celdas sueltas: rojo, y vuelve a su sitio")
	# D. Balas sobre un cargador
	inv.mochila.objetos.clear()
	b.dentro.objetos.clear()
	var mio := Objeto.nuevo(&"cargador_39")
	mio.tiros.resize(4)
	inv.mochila.poner(mio, Vector2i.ZERO)
	var suyas := Objeto.nuevo(&"caja_39", 9)
	b.dentro.poner(suyas, Vector2i(0, 0))
	antes = inv.censo()
	p.mover(suyas, inv.mochila, Vector2i.ZERO, Vector2i.ZERO)
	await t.esperar(3.0)
	t.revisar(mio.balas == 13 and inv.contenedor_de(suyas) == null, "balas del mismo calibre sobre un cargador: lo llenan, también las del cuerpo (%d/30)" % mio.balas)
	var otras := Objeto.nuevo(&"caja_pistola", 9)
	b = _cuerpo(0)                       # el de antes quedó vacío y se cerró
	b.dentro.objetos.clear()
	p.abrir(b)
	b.dentro.poner(otras, Vector2i(2, 1))
	antes = inv.censo()
	t.revisar(p.pasaria(otras, inv.mochila, Vector2i.ZERO, Vector2i.ZERO).que == &"cambiar" and p.mover(otras, inv.mochila, Vector2i.ZERO, Vector2i.ZERO), "de otro calibre: cambian de lugar")
	t.revisar(inv.contenedor_de(mio) == b.dentro and inv.contenedor_de(otras) == inv.mochila and mio.balas == 13 and inv.censo() == antes, "sin perder ninguna")
	p.cerrar()
	# Cinco mil movimientos al azar, de todo a todo: nunca cambia la cuenta ni se encima nada, y el borde nunca miente
	var azar := RandomNumberGenerator.new()
	var malos: Array[String] = []
	var hechos := {}
	inv.bultos.clear()
	juego.inventario.almacen = Contenedor.new("Depósito", 8, 12)
	inv.almacen.amontona = true
	for d: Array in [[&"kit_limpieza", 7], [&"venda", 21], [&"telemetro_500", 3], [&"mochila_ligera", 1], [&"chaleco_pesado", 1], [&"estuche_optica", 1], [&"caja_herramientas", 1], [&"carabina", 1], [&"rifle_308", 1], [&"casco_ligero", 1], [&"caja_39", 30], [&"agua", 2]]:
		var o := Objeto.nuevo(d[0])
		o.cantidad = d[1]
		inv.almacen.poner(o, inv.almacen.hueco(o))
	for k in 5000:
		azar.seed = k
		if k % 100 == 0:
			inv.bultos.clear()
			_cuerpo(k / 100)
			_cuerpo(k / 100 + 3)
		var sitios := inv.sitios() + ([inv.almacen, inv.almacen, inv.almacen] as Array[Contenedor])
		for bulto in inv.bultos:
			sitios.append_array([bulto.dentro, bulto.dentro, bulto.dentro])
		for o in inv.almacen.objetos:
			if o.dentro != null and not o.plegado:
				sitios.append(o.dentro)
		var de: Contenedor = sitios[azar.randi() % sitios.size()]
		var a: Contenedor = sitios[azar.randi() % sitios.size()]
		if de.objetos.is_empty() or a.ancho * a.alto == 0:
			continue
		var o: Objeto = de.objetos[azar.randi() % de.objetos.size()]
		var celda := Vector2i(azar.randi() % a.ancho, azar.randi() % a.alto)
		var bajo := celda + Vector2i(azar.randi() % 2, azar.randi() % 2)
		var cuenta := inv.censo()
		var promete := inv.trasladar(o, a, celda, bajo, true)
		var limpio: bool = inv.censo() == cuenta and inv.contenedor_de(o) == de
		var sale := inv.trasladar(o, a, celda, bajo)
		var texto := "%d: %s de %s a %s %s" % [k, o.nombre(), de.nombre, a.nombre, celda]
		if not limpio:
			malos.append("probar tocó algo, " + texto)
		if promete.bien != sale.bien or promete.que != sale.que or promete.celda != sale.celda:
			malos.append("el borde mintió, " + texto)
		if inv.censo() != cuenta:
			malos.append("no cuadra, " + texto)
		if not sale.bien and inv.contenedor_de(o) != de:
			malos.append("no volvió a su sitio, " + texto)
		if not sitios.all(func(c: Contenedor) -> bool: return c == inv.almacen or _en_orden(c)) or not inv.almacen.objetos.all(func(x: Objeto) -> bool: return inv.almacen.cabe(x, x.celda)):
			malos.append("encimado, " + texto)
		if sale.bien:
			hechos[sale.que] = hechos.get(sale.que, 0) + 1
		if malos.size() > 5:
			break
	for m in malos.slice(0, 6):
		print("        ", m)
	t.revisar(malos.is_empty() and hechos.size() >= 6 and hechos.get(&"cambiar", 0) > 100, "5000 intentos al azar entre 25 sitios: nada se pierde ni se encima, y el borde nunca miente %s" % hechos)
	inv.almacen = null


func _llena(id: StringName) -> Objeto:
	return Objeto.nuevo(id, Objeto.CATALOGO[id].max)


# --- F a I: el depósito ----------------------------------------------------------------------------

func deposito() -> void:
	var base := juego.base
	var c := Principal.campana
	var d := c.deposito
	base.ir(&"personaje", &"equipamiento")
	for i in 3:
		await t.process_frame
	# F. Filas
	c.presupuesto = 60000
	t.revisar(c.filas_deposito == 50 and base._botones.has(&"mas_filas"), "50 filas y el botón + Filas en la cabecera")
	base._tocar(&"mas_filas")
	t.revisar(c.filas_deposito == 50 and "otra vez" in base._aviso, "un toque pregunta: «%s»" % base._aviso)
	base._tocar(&"mas_filas")
	t.revisar(c.filas_deposito == 60 and c.presupuesto == 35000, "el segundo agrega 10 filas por $25 000")
	c.presupuesto = 24999
	t.revisar(not c.comprar_filas() and c.filas_deposito == 60, "sin plata no crece")
	c.presupuesto = 999999
	for i in 12:
		c.comprar_filas()
	t.revisar(c.filas_deposito == 150 and c.presupuesto == 999999 - 9 * 25000, "y el tope son 150, sin cobrar de más")
	var leida := Campana.de_texto(c.a_texto())
	t.revisar(leida.filas_deposito == 150 and leida.deposito.alto == 150, "las filas quedan guardadas en la partida")
	# G. Pilas
	d.objetos.clear()
	for i in 9:
		c.comprar(&"kit_limpieza")
	for i in 3:
		c.comprar(&"telemetro_500")
	c.comprar(&"telemetro_2000")
	for i in 5:
		c.comprar(&"venda")
		c.comprar(&"racion")
	var de := func(id: StringName) -> Array: return d.objetos.filter(func(o: Objeto) -> bool: return o.id == id).map(func(o: Objeto) -> int: return o.cantidad)
	t.revisar(de.call(&"kit_limpieza") == [9] and de.call(&"telemetro_500") == [3] and de.call(&"telemetro_2000") == [1] and de.call(&"venda") == [5] and de.call(&"racion") == [5], "kits, telémetros de cada modelo, vendas y raciones se apilan ×N")
	for i in 2:
		c.comprar(&"cargador_39")
		c.comprar(&"carabina")
		c.comprar(&"purificador")
	var gastado := Objeto.nuevo(&"purificador")
	gastado.estado = 40.0
	d.guardar(gastado)
	t.revisar(de.call(&"cargador_39") == [1, 1] and de.call(&"carabina") == [1, 1] and de.call(&"purificador") == [1, 1, 1], "armas, cargadores y lo que se gasta van separados")
	var pila: Objeto = d.objetos.filter(func(o: Objeto) -> bool: return o.id == &"kit_limpieza")[0]
	base.elegido = pila
	t.revisar(base._acciones_de(pila) == ([&"llevar", &"sacar_1", &"vender_1", &"vender_todo"] as Array[StringName]), "la pila ofrece Llevar, Sacar 1, Vender 1 y Vender todo")
	juego.inventario.mochila.objetos.clear()
	base.hacer(&"sacar_1")
	t.revisar(pila.cantidad == 8 and juego.inventario.cuantos(&"kit_limpieza") == 1, "Sacar 1 pasa uno al equipo")
	var plata := c.presupuesto
	base.elegido = pila
	base.hacer(&"vender_1")
	t.revisar(pila.cantidad == 7 and c.presupuesto == plata + 60, "Vender 1 da la mitad del precio de uno")
	base.hacer(&"vender_todo")
	t.revisar(pila.cantidad == 7 and "otra vez" in base._aviso, "Vender todo pide confirmar: «%s»" % base._aviso)
	base.hacer(&"vender_todo")
	t.revisar(not d.objetos.has(pila) and c.presupuesto == plata + 60 * 8, "y vende las siete")
	var tel: Objeto = d.objetos.filter(func(o: Objeto) -> bool: return o.id == &"telemetro_500")[0]
	base.equipar(tel)
	t.revisar(Inventario.en_ranura(juego.inventario.visor) == &"telemetro_500" and juego.inventario.visor.objetos[0].cantidad == 1 and tel.cantidad == 2, "de una pila de telémetros se equipa uno solo")
	# H. Ordenar un depósito revuelto y lleno
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var ids := Campana.PRECIO.keys()
	for i in 260:
		var o := Objeto.nuevo(ids[azar.randi() % ids.size()])
		var donde := Vector2i(azar.randi() % 8, azar.randi() % 150)
		if d.cabe(o, donde):
			d.poner(o, donde)
	var filas_de := func() -> int: return d.objetos.reduce(func(n: int, o: Objeto) -> int: return maxi(n, o.celda.y + o.medida().y), 0)
	var cuenta := juego.inventario.censo()
	var cosas := d.objetos.size()
	var celdas := func() -> int: return d.objetos.reduce(func(n: int, o: Objeto) -> int: return n + o.medida().x * o.medida().y, 0)
	var reloj := Time.get_ticks_msec()
	var usaba: int = filas_de.call()
	base._tocar(&"ordenar_deposito")
	reloj = Time.get_ticks_msec() - reloj
	t.revisar(juego.inventario.censo() == cuenta and d.objetos.all(func(o: Objeto) -> bool: return d.cabe(o, o.celda)), "ordenar %d cosas no pierde ni encima ninguna (quedan %d casillas ocupadas por %d cosas)" % [cosas, celdas.call(), d.objetos.size()])
	t.revisar(filas_de.call() < usaba and filas_de.call() * 8 < celdas.call() * 1.12 and reloj < 1500, "de %d filas pasa a %d, casi sin huecos, en %d ms" % [usaba, filas_de.call(), reloj])
	# Dibujar solo lo que se ve
	await t.process_frame
	await t.process_frame
	# Vaciar equipo: junta antes de abrir casillas, y si no cabe avisa y no mueve
	cuenta = juego.inventario.censo()
	base._tocar(&"vaciar")
	t.revisar(juego.inventario.censo() == cuenta and juego.inventario.mochila.objetos.is_empty(), "vaciar equipo no pierde nada")
	d.objetos.clear()
	d.alto = 2
	for i in 4:
		d.guardar(Objeto.nuevo(&"casco"))
	juego.inventario.guardar(Objeto.nuevo(&"torniquete", 2))
	juego.inventario.bolsillos.guardar(Objeto.nuevo(&"torniquete", 2))
	cuenta = juego.inventario.censo()
	base._tocar(&"vaciar")
	t.revisar(juego.inventario.censo() == cuenta and "lleno" in base._aviso, "con el depósito lleno: «%s»" % base._aviso)
	c.filas_deposito = 60
	# I. Lo que guarda cosas
	d.objetos.clear()
	for id: StringName in [&"mochila_grande", &"chaleco_ligero", &"estuche_optica", &"caja_herramientas"]:
		c.comprar(id)
	var uno := func(id: StringName) -> Objeto: return d.objetos.filter(func(o: Objeto) -> bool: return o.id == id)[0]
	var estuche: Objeto = uno.call(&"estuche_optica")
	base.elegido = estuche
	t.revisar(&"abrir" in base._acciones_de(estuche), "el estuche se abre desde el depósito")
	base.hacer(&"abrir")
	await t.process_frame
	t.revisar(base._zonas.any(func(z: Array) -> bool: return z[0] == estuche.dentro), "y se ve por dentro, junto al depósito")
	for i in 14:
		var tel_i := Objeto.nuevo([&"telemetro_3000", &"mira_525", &"telemetro_500"][i % 3])
		tel_i.estado = 100.0 - i          # con distinto desgaste no se apilan
		d.guardar(tel_i)
	for o: Objeto in d.objetos.duplicate():
		if o.seccion() == &"telemetros" or o.dato("pieza") == &"mira":
			juego.inventario.pasar(o, estuche.dentro)
	t.revisar(estuche.dentro.objetos.size() == 12, "entran 12 ópticas en 2×2, y la 13 no")
	var kit := Objeto.nuevo(&"kit_limpieza")
	d.guardar(kit)
	t.revisar(not juego.inventario.trasladar(kit, estuche.dentro, Vector2i.ZERO, Vector2i.ZERO).bien and juego.inventario.trasladar(kit, d, estuche.celda, estuche.celda, true).que != &"meter", "un kit de limpieza no va con las ópticas")
	var caja: Objeto = uno.call(&"caja_herramientas")
	t.revisar(juego.inventario.trasladar(kit, d, caja.celda, caja.celda).que == &"meter" and caja.dentro.objetos.size() == 1, "soltarlo sobre la caja de herramientas lo guarda ahí")
	var mochila: Objeto = uno.call(&"mochila_grande")
	t.revisar(not mochila.dentro.cabe(caja, Vector2i.ZERO) and not mochila.dentro.cabe(uno.call(&"chaleco_ligero"), Vector2i.ZERO), "un solo nivel: una caja no entra en una mochila guardada")
	var abrigo := Objeto.nuevo(&"agua", 2)
	d.guardar(abrigo)
	juego.inventario.pasar(abrigo, mochila.dentro)
	leida = Campana.de_texto(c.a_texto())
	t.revisar(leida.deposito.todo().size() == d.todo().size() and leida.deposito.objetos.any(func(o: Objeto) -> bool: return o.id == &"estuche_optica" and o.dentro.objetos.size() == 12), "lo guardado adentro vuelve al abrir la partida")
	base.elegido = estuche
	plata = c.presupuesto
	base.hacer(&"vender_todo")
	t.revisar(d.objetos.has(estuche) and "adentro" in base._aviso and c.presupuesto == plata, "vender un estuche lleno avisa: «%s»" % base._aviso)
	base.para_devolver = [estuche]
	base._tocar(&"confirmar_devolver")
	t.revisar(d.objetos.has(estuche) and "adentro" in base._aviso, "y devolverlo también")
	cuenta = juego.inventario.censo()
	juego.inventario.mochila.objetos.clear()
	cuenta = juego.inventario.censo()
	t.revisar(juego.inventario.cambiar_pieza(mochila, juego.inventario.espaldar) and mochila.vacio() and juego.inventario.cuantos(&"agua") == 2 and juego.inventario.censo() == cuenta, "ponerse una mochila con cosas las trae puestas")


# --- J y K: el resumen de salida ------------------------------------------------------------------------

func _textos(b: PantallaBase) -> Array:
	b._planear()
	return b._plan.filas.map(func(f: Dictionary) -> String: return f.texto)


func _pelar(c: Campana) -> void:
	for x: Contenedor in c.inventario.propios():
		x.objetos.clear()
	c.deposito.objetos.clear()


func salida() -> void:
	var b := juego.base
	var c := Principal.campana
	var inv := c.inventario
	c.inventario.almacen = c.deposito
	juego.vida.salud = 100.0
	juego.vida.descanso = 100.0
	c.canon = 90.0
	# Campo de tiro: solo balas
	_pelar(c)
	c.operacion = &"practica"
	inv.puesto.llenar_de(&"match", 2)
	t.revisar(_textos(b).size() == 1 and "balas" in _textos(b)[0], "el campo de tiro solo pide munición: %s" % [_textos(b)])
	inv.puesto.llenar_de(&"match")
	inv.mochila.guardar(Objeto.nuevo(&"caja_balas", 20))
	t.revisar(_textos(b).is_empty(), "y con lo mínimo no avisa nada, ni del agua")
	b._tocar(&"desplegar")
	await t.process_frame
	await t.process_frame
	t.revisar(b._botones.has(&"confirmar") and not b._botones.has(&"comprar_faltas") and not b._botones.has(&"equipar_faltas") and b._plan.otras.is_empty(), "todo listo: sin botones de compra, solo DESPLEGAR")
	b._tocar(&"cerrar_modal")
	# Una salida larga con todo vacío y nada en el depósito
	_pelar(c)
	c.operacion = &"despejar"
	c.presupuesto = 20000
	var hay := _textos(b)
	t.revisar(["Sin agua", "Sin vendas ni botiquín", "Sin comida", "Sin pilas para el telémetro"].all(func(x: String) -> bool: return x in hay), "una misión larga avisa de agua, vendas, comida, pilas y balas: %s" % [hay])
	b._tocar(&"desplegar")
	await t.process_frame
	await t.process_frame
	var texto := b._boton_comprar()
	t.revisar((texto[0] as String).begins_with("COMPRAR TODO") and texto[1] and b._boton_ir() == "IR A TIENDA" and not b._botones.has(&"equipar_faltas"), "nada guardado: «%s», «%s» y sin EQUIPAR RÁPIDO" % [texto[0], b._boton_ir()])
	var total: int = b._plan.total
	# Desmarcar una
	b._tocar(&"marcar_comida")
	b._planear()
	t.revisar(b._plan.total == total - c.precio(&"barrita"), "desmarcar algo lo saca del total")
	b._tocar(&"marcar_comida")
	b._planear()
	var plata := c.presupuesto
	b._tocar(&"comprar_faltas")
	t.revisar(c.presupuesto == plata - total and _textos(b).is_empty(), "COMPRAR TODO cobra justo %d y no queda nada pendiente" % total)
	t.revisar(inv.cuantos(&"venda") == 2 and c.deposito.objetos.is_empty() and inv.propios().all(_en_orden), "lo comprado va al equipo, no al depósito")
	t.revisar(inv.chaleco.objetos.size() > 0 and inv.kilos() <= inv.limite(), "primero al chaleco")
	# Con poca plata: por prioridad
	_pelar(c)
	c.presupuesto = 45
	b._planear()
	texto = b._boton_comprar()
	t.revisar((texto[0] as String).begins_with("COMPRAR LO POSIBLE") and texto[1], "si no alcanza: «%s»" % texto[0])
	b._tocar(&"comprar_faltas")
	t.revisar(inv.cuantos(&"botella") == 2 and c.presupuesto >= 0 and inv.cuantos(&"caja_balas") == 0, "el agua y las vendas van antes que las balas (quedan $%d)" % c.presupuesto)
	c.presupuesto = 2
	b._planear()
	texto = b._boton_comprar()
	t.revisar((texto[0] as String).begins_with("FALTAN") and not texto[1], "sin nada: «%s», apagado" % texto[0])
	# Sin sitio
	_pelar(c)
	c.presupuesto = 20000
	for x: Contenedor in inv.propios():
		for lleno: StringName in [&"cargador_pistola", &"placa_ligera", &"cargador", &"granada", &"cuchillo", &"venda", &"pila"]:
			while x.guardar(Objeto.nuevo(lleno, Objeto.CATALOGO[lleno].get("max", 1))):
				pass
	b._planear()
	texto = b._boton_comprar()
	plata = c.presupuesto
	t.revisar(texto[0] == "SIN ESPACIO / PESO" and not texto[1] and b._boton_ir() == "ABRIR EQUIPO", "sin un hueco: «%s» y «%s»" % [texto[0], b._boton_ir()])
	b._tocar(&"comprar_faltas")
	t.revisar(c.presupuesto == plata, "y no cobra")
	# Qué apartado abre
	_pelar(c)
	for d: Array in [[&"agua", 2], [&"venda", 4], [&"barrita", 2], [&"pila", 2]]:
		inv.guardar(Objeto.nuevo(d[0], d[1]))
	b._planear()
	t.revisar(b._boton_ir() == "IR A ARMERÍA", "solo faltan balas: IR A ARMERÍA")
	b._tocar(&"ir_a_comprar")
	t.revisar(b.seccion == &"suministros" and b.categoria == &"municion", "y abre el estante de munición")
	inv.gastar(&"agua")
	inv.gastar(&"agua")
	inv.mochila.guardar(Objeto.nuevo(&"caja_balas", 40))
	for x in 2:
		var carg := Objeto.nuevo(Armeria.cargador_de(inv.puesto.id)) if Armeria.cargador_de(inv.puesto.id) != &"" else null
		if carg != null:
			inv.guardar(carg)
	b._planear()
	t.revisar(b._boton_ir() == "IR A SUMINISTROS", "solo falta agua: IR A SUMINISTROS %s" % [_textos(b)])
	# K. Del depósito
	_pelar(c)
	for d: Array in [[&"agua", 2], [&"venda", 9], [&"barrita", 4], [&"pila", 3], [&"caja_balas", 40]]:
		var o := Objeto.nuevo(d[0])
		o.cantidad = d[1]
		c.deposito.poner(o, c.deposito.hueco(o))
	for n in [0, 5, 3]:
		var carg := Objeto.nuevo(&"cargador")
		carg.tiros.clear()
		carg.llenar_de(&"match", n)
		c.deposito.guardar(carg)
	b._tocar(&"desplegar")
	await t.process_frame
	await t.process_frame
	t.revisar(b._botones.has(&"equipar_faltas") and not b._botones.has(&"comprar_faltas") and b._plan.total == 0, "todo guardado: solo EQUIPAR RÁPIDO, y gratis")
	var cuenta := inv.censo()
	plata = c.presupuesto
	b._tocar(&"equipar_faltas")
	t.revisar(_textos(b).is_empty() and inv.censo() == cuenta and c.presupuesto == plata, "saca del depósito lo que falta, sin cobrar ni perder nada")
	t.revisar(inv.cuantos(&"venda") == 2 and inv.cuantos(&"pila") == 1, "solo lo que faltaba de cada pila")
	var carg_puesto: Array = inv.todo().filter(func(o: Objeto) -> bool: return o.id == &"cargador")
	t.revisar(carg_puesto.size() == 1 and carg_puesto[0].balas == 5, "y el cargador más lleno")
	# Mitad y mitad
	_pelar(c)
	c.deposito.guardar(Objeto.nuevo(&"venda", 4))
	c.deposito.guardar(Objeto.nuevo(&"botella", 1))
	b._planear()
	texto = b._boton_comprar()
	t.revisar(b._plan.equipar == 2 and (texto[0] as String).begins_with("COMPRAR FALTANTE"), "mitad y mitad: EQUIPAR RÁPIDO (%d) y «%s»" % [b._plan.equipar, texto[0]])
	total = b._plan.total
	plata = c.presupuesto
	var del_agua: Dictionary = b._plan.filas.filter(func(f: Dictionary) -> bool: return f.clave == &"agua")[0]
	t.revisar(del_agua.pide == 1 and del_agua.hay == 1, "de dos botellas, una está guardada: solo cobra la otra")
	b._tocar(&"comprar_faltas")
	b._tocar(&"equipar_faltas")
	t.revisar(_textos(b).is_empty() and c.presupuesto == plata - total, "con los dos botones queda completo por %d" % total)
	# Rellenar con el paquete guardado
	c.guardar_kit("Montaña alta")
	inv.gastar(&"venda")
	inv.gastar(&"venda")
	c.deposito.guardar(Objeto.nuevo(&"venda", 3))
	b._tocar(&"cerrar_modal")
	b.ir(&"personaje", &"equipamiento")
	cuenta = inv.censo()
	b._tocar(&"rellenar")
	t.revisar(inv.cuantos(&"venda") == 2 and inv.censo() == cuenta, "RELLENAR repone el paquete guardado: «%s»" % b._aviso)


# --- Bengalas y la orden de francotirar ---------------------------------------------------------------------

func francotirar() -> void:
	var c := Campana.new()
	c.operacion = &"despejar"
	c.lluvia = false
	c.minutos = 23 * 60
	Principal.campana = c
	Principal.en_base = false
	Principal.con_guardias = true
	await t._abrir_escena()
	juego = t.juego
	var p := juego.patrullas
	var j := juego.jugador
	var inv := juego.inventario
	t.revisar(c.es_noche(), "de noche")
	# Sin que te descubran, un tiro no trae ninguna bengala
	var g: Guardia = p.guardias[0]
	var cerca := g.global_position + Vector3(140, 0, 0)
	for x in p.guardias:
		x.te_ve = false
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.se_oyo_un_tiro(cerca)
	await t.esperar(4.0)
	t.revisar(not is_instance_valid(p.bengala) and not p.te_descubrieron(), "en sigilo, un tiro que oyen no trae bengalas")
	g.vio.emit(g)
	p._otra_bengala = 0.0
	p.se_oyo_un_tiro(cerca)
	await t.esperar(4.0)
	t.revisar(is_instance_valid(p.bengala), "después de descubrirte, sí")
	# La tuya
	inv.guardar(Objeto.nuevo(&"bengala", 2))
	juego.hud._ubicar_botones()
	t.revisar(juego.hud._botones.has(&"bengala"), "con bengalas en la mochila sale su botón")
	for x in p.guardias:
		x.visto = false
	var de := g.global_position - j.global_position
	j.guinada = atan2(-de.x, -de.z)
	juego._al_tocar(&"bengala")
	await t.process_frame
	t.revisar(inv.cuantos(&"bengala") == 1 and is_instance_valid(p.bengala) and absf(Vector2(p.bengala.global_position.x - j.global_position.x, p.bengala.global_position.z - j.global_position.z).length() - 130.0) < 6.0, "el botón la lanza a 130 m y gasta una")
	var alumbra := p.tu_bengala(g.global_position)
	t.revisar(alumbra > 0 and g.visto, "deja a la vista a los %d que están debajo" % alumbra)
	# Francotirar
	p.process_mode = Node.PROCESS_MODE_INHERIT
	c.minutos = 14 * 60
	for x: Guardia in p.guardias.duplicate():
		p.guardias.erase(x)
		x.queue_free()
	p.camioneta.queue_free()
	j.position = Vector3(0, juego.mundo.altura(0, 1070) + 0.2, 1070)
	j.guinada = 0.0
	var e := juego.escuadra
	e.formar()
	await t.esperar(0.5)
	juego.empunar(&"pistola")
	juego._al_tocar(&"orden_francotirar")
	t.revisar(e.gente.size() == 3 and e.gente.all(func(x: Companero) -> bool: return x.figura.traje[&"larga"] == &"rifle_308") and juego.arma == &"rifle", "con la orden, los cuatro tienen su rifle de precisión")
	j.cambiar_postura(Jugador.Postura.ACOSTADO)
	var tope := 0
	var minimo := 99.0
	var se_cubren := false
	var llegaron := 0
	for s in 180:
		await t.esperar(0.5)
		juego.vida.salud = 100.0
		for x in e.gente:
			x.vida = 100.0
		var vivos := p.guardias.filter(func(x: Guardia) -> bool: return x.oleada and x.en_pie)
		tope = maxi(tope, vivos.size())
		llegaron = maxi(llegaron, vivos.size() + p.caidos_oleada)
		for x: Guardia in vivos:
			minimo = minf(minimo, 999.0 if x._reloj > 0.4 else x.global_position.distance_to(j.global_position))
			se_cubren = se_cubren or x.estado == Guardia.Estado.CUBRE
	t.revisar(p.caidos_oleada >= 5 and llegaron > 4, "en minuto y medio cayeron %d y llegaron %d: por cada uno que cae vienen más" % [p.caidos_oleada, llegaron])
	t.revisar(tope <= Patrullas.TOPE_ACTIVOS and se_cubren, "nunca más de %d a la vez (hubo %d), y se cubren al avanzar" % [Patrullas.TOPE_ACTIVOS, tope])
	t.revisar(p.guardias.filter(func(x: Guardia) -> bool: return x.oleada and not x.en_pie).size() <= Patrullas.TOPE_CAIDOS + 3 and p.del_encargo().is_empty(), "los cuerpos viejos se retiran y no cuentan para el encargo")
	juego._al_tocar(&"orden_agrupar")
	t.revisar(not p.oleada and e.gente.all(func(x: Companero) -> bool: return x.figura.traje[&"larga"] != &"rifle_308"), "con otra orden dejan de venir y vuelven a su fusil")
	var quedan := p.activos()
	await t.esperar(12.0)
	t.revisar(p.activos() <= quedan, "y no aparece ninguno más")


# --- MARCAR: el observador dice a cuántos metros --------------------------------------------------------

func marcar() -> void:
	var c := Campana.new()
	c.operacion = &"despejar"
	c.lluvia = false
	c.minutos = 12 * 60
	Principal.campana = c
	Principal.en_base = false
	Principal.con_guardias = true
	await t._abrir_escena()
	juego = t.juego
	var j := juego.jugador
	var hud := juego.hud
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	j.position = Vector3(0, juego.mundo.altura(0, 1070) + 0.2, 1070)
	juego.escuadra.formar()
	await t.esperar(0.4)
	juego._al_tocar(&"mira")
	await t.esperar(0.6)
	hud._ubicar_botones()
	t.revisar(j.vista == Jugador.Vista.MIRA and hud._botones.has(&"marcar") and not hud._botones.has(&"medir") and hud._botones.has(&"telemetro_caja") and Ruedas.DE[&"telemetro_caja"] == &"herramientas", "en la mira sale MARCAR y siguen el TELÉMETRO y su rueda")
	var g: Guardia = null
	for x: Guardia in juego.patrullas.guardias:
		var d := x.global_position.distance_to(j.position)
		if x.visible and d > 300.0 and d < 1500.0 and x.hay_linea(j.ojos()):
			g = x
			break
	t.revisar(g != null, "hay un blanco a la vista")
	var torreta := juego.torreta
	j.mirar_a(g.centro())
	await t.physics_frame
	juego._al_tocar(&"marcar")
	t.revisar(juego.esperando_observador and juego.metros_marcados == 0, "al tocar queda esperando al observador")
	await t.esperar(0.9)
	t.revisar(juego.esperando_observador, "todavía a los 0,9 s")
	await t.esperar(0.6)
	var d := roundi(g.centro().distance_to(j.ojos()))
	t.revisar(not juego.esperando_observador and absi(juego.metros_marcados - d) <= 1 and hud.voz_quien == "Observador" and hud.voz_texto == "Blanco marcado, %s metros" % Hud.miles(juego.metros_marcados), "contesta: %s: %s" % [hud.voz_quien, hud.voz_texto])
	t.revisar(g.marcado and juego.punto_marcado().distance_to(g.centro()) < 0.01, "y la marca queda sobre él")
	t.revisar(juego.torreta == torreta and hud.distancia <= 0.0, "solo da la distancia: ni la torreta ni la tarjeta cambian")
	# Sin observador
	juego.escuadra.quien(&"observador").herir(500.0)
	t.revisar(not juego.hay_observador(), "si el observador cae, no hay quien conteste")
	juego._al_tocar(&"marcar")
	t.revisar(not juego.esperando_observador and "TELÉMETRO" in hud.aviso, "MARCAR se apaga y queda el telémetro")
	juego._al_tocar(&"telemetro")
	await t.esperar(0.4)
	hud._ubicar_botones()
	t.revisar(hud._botones.has(&"medir"), "que sigue midiendo como antes")


# --- 5 a 8 y 12 a 16: armas, chalecos, mochilas y estrellas ---------------------------------------

## Lo que dice el texto de una partida, sin pasar por el juego: id -> cuántos, y cuántas balas de cada tipo.
func _cuenta_cruda(datos: Array, hay: Dictionary) -> void:
	for x: Dictionary in datos:
		hay[x.id] = hay.get(x.id, 0) + x.n
		for b: StringName in x.t:
			hay[b] = hay.get(b, 0) + 1
		_cuenta_cruda(x.d, hay)


func equipo() -> void:
	# Las partidas viejas entran con las medidas nuevas y no falta nada
	for cual: String in ["0.11.0", "0.11.0_sin_chaleco", "0.12.0", "0.14.0", "0.16.0", "0.18.0", "0.19.0"]:
		var texto := FileAccess.get_file_as_string("res://pruebas/partidas/%s.txt" % cual)
		var crudo: Dictionary = str_to_var(texto)
		var habia := {}
		_cuenta_cruda(crudo.deposito, habia)
		for s: Array in crudo.equipo:
			_cuenta_cruda(s, habia)
		var v := Campana.de_texto(texto)
		var hay := v.inventario.censo([v.deposito])
		var faltan := habia.keys().filter(func(id: StringName) -> bool: return hay.get(id, 0) < habia[id])
		t.revisar(faltan.is_empty() and v.inventario.sitios().all(_en_orden) and _en_orden(v.deposito), "partida de la %s: no falta nada, y %d cosas pasaron al depósito %s" % [cual, v.movidas, faltan])
		var otra := Campana.de_texto(v.a_texto())
		t.revisar(otra.inventario.censo([otra.deposito]) == hay and otra.movidas == 0, "y guardarla y abrirla otra vez la deja igual")
	var c := Principal.campana
	var inv := c.inventario
	var base := juego.base
	inv.almacen = c.deposito
	c.presupuesto = 9000000
	# Cada arma larga va en los dos sitios
	var malos: Array = []
	var clases := {}
	for id: StringName in Armeria.ARMAS:
		var a: Dictionary = Armeria.ARMAS[id]
		if not a.ranura in [&"principal", &"larga"]:
			continue
		clases[Armeria.clase(id)] = clases.get(Armeria.clase(id), 0) + 1
		for en: Contenedor in [inv.arnes, inv.colgada]:
			c.deposito.objetos.clear()
			c.comprar(id)
			var o: Objeto = c.deposito.objetos.filter(func(x: Objeto) -> bool: return x.id == id)[0]
			var cuenta := inv.censo()
			if not inv.cambiar_pieza(o, en) or Inventario.en_ranura(en) != id or inv.censo() != cuenta:
				malos.append("%s en %s" % [id, en.nombre])
	t.revisar(malos.is_empty() and clases.size() >= 7, "cualquier arma larga va en la mano o en la espalda %s %s" % [clases, malos])
	c.deposito.objetos.clear()
	t.revisar(inv.quitar_pieza(inv.arnes, c.deposito, Vector2i(-1, -1)) and inv.arnes.objetos.is_empty() and inv.puesto != null, "y se puede ir sin ninguna en la mano")
	inv.cambiar_pieza((inv.todo() + c.deposito.todo()).filter(func(x: Objeto) -> bool: return x.es_arma())[0], inv.arnes)
	# Chalecos y mochilas: todos distintos, y lo de adentro no se pierde al cambiarlos
	var medidas := {}
	for id: StringName in Objeto.CATALOGO:
		var d: Dictionary = Objeto.CATALOGO[id]
		var en: Contenedor = {&"chaleco": inv.torso, &"mochila": inv.espaldar}.get(d.get("ranura", &""))
		if en == null or not Campana.PRECIO.has(id):
			continue
		if en == inv.torso:
			c.deposito.objetos.clear()
		c.comprar(id)
		var o: Objeto = c.deposito.objetos.filter(func(x: Objeto) -> bool: return x.id == id)[0]
		var cuenta := inv.censo()
		if not inv.cambiar_pieza(o, en) or inv.censo() != cuenta or not _en_orden(inv.chaleco) or not _en_orden(inv.mochila):
			malos.append(id)
		var huella := str(Armeria.BOLSAS.get(id, d.bolsas))
		if en == inv.torso:
			if medidas.has(huella):
				malos.append("%s igual a %s" % [id, medidas[huella]])
			medidas[huella] = id
	t.revisar(malos.is_empty() and medidas.size() >= 8, "%d chalecos con reparto distinto, y al cambiarlos no se pierde nada %s" % [medidas.size(), malos])
	var tallas := Campana.PRECIO.keys().filter(func(id: StringName) -> bool: return Objeto.CATALOGO[id].get("ranura", &"") == &"mochila").map(func(id: StringName) -> Vector2i: return Objeto.CATALOGO[id].bolsas)
	t.revisar([Vector2i(5, 5), Vector2i(5, 6), Vector2i(5, 7), Vector2i(5, 8), Vector2i(5, 12), Vector2i(5, 16)].all(func(v: Vector2i) -> bool: return v in tallas), "mochilas de 5×5 a 5×16 %s" % [tallas])
	# Nuevo, seminuevo y gastado
	var precios: Array = []
	for k: StringName in [&"nuevo", &"seminuevo", &"gastado"]:
		var antes := c.presupuesto
		c.comprar(&"blindado_liso", k)
		precios.append([antes - c.presupuesto, c.deposito.objetos.filter(func(x: Objeto) -> bool: return x.id == &"blindado_liso").map(func(x: Objeto) -> float: return x.estado).min()])
	t.revisar(precios[0][0] > precios[1][0] and precios[1][0] > precios[2][0] and precios[0][1] > precios[2][1], "nuevo, seminuevo y gastado: distinto precio y durabilidad %s" % [precios])
	# Auriculares
	var oyen: Array = []
	for id: StringName in [&"auricular_basico", &"auricular_pro", &"orejeras"]:
		c.comprar(id)
		inv.cambiar_pieza(c.deposito.objetos.filter(func(x: Objeto) -> bool: return x.id == id)[0], inv.oidos)
		oyen.append([juego.oye_pasos(), juego.aisla()])
	t.revisar(oyen[0][0] < oyen[1][0] and oyen[2][0] == 0.0 and oyen[2][1] > oyen[1][1], "cada auricular oye y aísla distinto %s" % [oyen])
	# Las dos estrellas
	c.favoritos.clear()
	c.vitrina.clear()
	base.ir(&"suministros")
	base.categoria = &"subfusil"
	await t.esperar(0.1)
	await t._pulsar(&"favorito_subfusil_compacto")
	await t.esperar(0.1)
	t.revisar(c.favoritos == [&"subfusil_compacto"] and c.vitrina.is_empty() and base._articulos()[0] == &"subfusil_compacto", "la dorada lo pone primero en la tienda y no toca la otra")
	await t._pulsar(&"vitrina_subfusil_45")
	t.revisar(c.vitrina == [&"subfusil_45"] and c.favoritos == [&"subfusil_compacto"], "la celeste va aparte")
	c.comprar(&"subfusil_45")
	c.comprar(&"subfusil_compacto")
	c.comprar(&"escopeta_doble" if Armeria.ARMAS.has(&"escopeta_doble") else &"carabina")
	var otra_arma: StringName = &"escopeta_doble" if Armeria.ARMAS.has(&"escopeta_doble") else &"carabina"
	base.ver_todo = false
	var salen: Array = base.a_la_vista(&"primaria").map(func(o: Objeto) -> StringName: return o.id)
	base.ver_todo = true
	var todas: Array = base.a_la_vista(&"primaria").map(func(o: Objeto) -> StringName: return o.id)
	base.ver_todo = false
	t.revisar(&"subfusil_45" in salen and &"subfusil_compacto" in salen and not otra_arma in salen and otra_arma in todas, "personalización enseña solo las armas con estrella, y Ver todo lo demás %s" % [salen])
	var copia := Campana.de_texto(c.a_texto())
	t.revisar(copia.vitrina == c.vitrina and copia.favoritos == c.favoritos, "las dos se guardan con la partida")
	inv.almacen = null


# --- 9 a 11: usar cosas y medicina -----------------------------------------------------------------

func _campo() -> void:
	Principal.en_base = false
	Principal.con_guardias = false
	Principal.campana = Campana.new()
	await t._abrir_escena()
	juego = t.juego


func gestos() -> void:
	await _campo()
	var inv := juego.inventario
	var v := juego.vida
	var g := juego.jugador.en_mano.gesto
	# Todo lo que se come, se bebe o cura tiene su gesto, y todos corren enteros sin fallar
	var malos: Array = []
	for id: StringName in Objeto.CATALOGO:
		var d: Dictionary = Objeto.CATALOGO[id]
		var come: bool = Armeria.PROVISIONES.has(id) and (Armeria.PROVISIONES[id].get("agua", 0) > 0 or Armeria.PROVISIONES[id].get("comida", 0) > 0)
		if not come and d.categoria != &"medicina":
			continue
		if Gesto.dura(id) <= 0.0:
			malos.append("%s sin gesto" % id)
			continue
		if d.has("tarda") and not is_equal_approx(d.tarda, Gesto.dura(id)):
			malos.append("%s dice %s y tarda %s" % [id, d.tarda, Gesto.dura(id)])
		g.sonar = func(cual: StringName, _v: float, _t: float) -> void:
			if not juego._voces.has(cual):
				malos.append("%s sin sonido %s" % [id, cual])
		g.empezar(id)
		while g.activo():
			g.avanzar(0.05)
	t.revisar(malos.is_empty() and g.get_child_count() == 0, "cada comida, bebida y medicina tiene su gesto y su sonido %s" % [malos])
	# Una lata: se ve, tarda y al final alimenta
	v.comida = 40.0
	inv.mochila.objetos.clear()
	var lata := Objeto.nuevo(&"lata", 2)
	inv.guardar(lata)
	t.revisar(juego.consumir(lata) and juego.usando() and g.forma == &"lata" and lata.cantidad == 2, "empieza a comer y todavía no se gasta")
	await t.esperar(2.0)
	t.revisar(g.arriba > 0.9 and juego.jugador._figura.usando > 0.9 and not juego.hud.pase.is_empty(), "las manos arriba, el arma abajo y el anillo andando")
	t.revisar(not juego.consumir(lata), "no se come dos veces a la vez")
	await t.esperar(3.8)
	t.revisar(not juego.usando() and lata.cantidad == 1 and v.comida > 60.0, "al terminar se gasta una y sube la comida (%d)" % v.comida)
	# Cortarlo no gasta nada
	v.comida = 40.0
	juego.consumir(lata)
	await t.esperar(1.0)
	juego._al_tocar(&"mira")
	await t.esperar(0.3)
	t.revisar(not juego.usando() and lata.cantidad == 1 and v.comida < 41.0, "apuntar lo corta y no gasta nada")
	juego._al_tocar(&"mira")
	await t.esperar(0.3)
	# Desde la mochila: se cierra y se ve afuera
	v.agua = 40.0
	var botella := Objeto.nuevo(&"botella")
	inv.guardar(botella)
	juego._abrir_mochila(null)
	juego.pantalla_mochila.elegido = botella
	juego.pantalla_mochila.hacer(&"usar")
	t.revisar(not juego.pantalla_mochila.visible and not t.paused and g.forma == &"botella", "USAR cierra la mochila y se ve cómo bebe")
	await t.esperar(3.8)
	t.revisar(v.agua > 58.0 and inv.cuantos(&"botella_vacia") == 1, "bebió y queda el envase")
	# Lo que no hace falta no empieza
	v.sangra.clear()
	var torniquete := Objeto.nuevo(&"torniquete")
	inv.guardar(torniquete)
	t.revisar(not juego.consumir(torniquete) and not juego.usando() and torniquete.cantidad == 1, "lo que no hace falta no empieza: «%s»" % juego.hud.aviso)
	# Botiquín: 30 por segundo
	for z: StringName in v.zonas:
		v.zonas[z] = 10.0
	var suma := func() -> float: return v.zonas.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	var botiquin := Objeto.nuevo(&"botiquin", 3)
	inv.guardar(botiquin)
	juego.consumir(botiquin)
	await t.esperar(3.0)
	t.revisar(absf((suma.call() as float) - 70.0) < 1.0, "el botiquín no cura hasta pasar los 3,2 s")
	await t.esperar(1.2)
	var va: float = suma.call()
	t.revisar(va > 92.0 and va < 106.0, "y luego entra a 30 por segundo (van %d puntos en 1 s)" % roundi(va - 70.0))
	await t.esperar(2.2)
	t.revisar(absf((suma.call() as float) - 145.0) < 1.5 and botiquin.cantidad == 2, "75 puntos en total y queda un uso menos")
	# Inyectables
	var limite := inv.limite()
	v.descanso = 80.0
	inv.guardar(Objeto.nuevo(&"inyector_fuerza"))
	juego.consumir(inv.todo().filter(func(o: Objeto) -> bool: return o.id == &"inyector_fuerza")[0])
	await t.esperar(2.5)
	t.revisar(is_equal_approx(inv.limite(), limite + 10.0) and v.descanso < 65.5 and v.fuerza > 295.0, "el inyector de esfuerzo da 10 kg por 300 s y quita 15 de energía")
	v.fuerza = 0.01
	await t.esperar(0.1)
	t.revisar(is_equal_approx(inv.limite(), limite), "y al pasar, el límite vuelve")
	v.sangra = {&"torax": Supervivencia.Sangra.GRAVE, &"pierna_izq": Supervivencia.Sangra.LEVE}
	t.revisar(v.usar(&"gasa")[0] and not v.sangra.has(&"torax") and v.usar(&"inyector_coagulante")[0] and v.sangra.is_empty(), "la gasa corta lo peor, y el coagulante, todo")
	var antes := var_to_str([v.zonas, v.agua, v.descanso, v.torcedura])
	v.probar(&"ferula")
	v.probar(&"sales")
	t.revisar(antes == var_to_str([v.zonas, v.agua, v.descanso, v.torcedura]), "mirar si sirve no cambia nada")


func cama() -> void:
	await _campo()
	var inv := juego.inventario
	var v := juego.vida
	inv.mochila.objetos.clear()
	var colchoneta := Objeto.nuevo(&"colchoneta")
	inv.guardar(colchoneta)
	v.descanso = 30.0
	t.revisar(not juego.consumir(colchoneta) and juego.tendido == null and "saco" in juego.hud.aviso, "sin saco no se tiende: «%s»" % juego.hud.aviso)
	inv.guardar(Objeto.nuevo(&"saco"))
	var j := juego.jugador
	j.position = Vector3(0, juego.mundo.altura(0, 1070) + 0.2, 1070)
	await t.esperar(0.6)
	for k in 12:                        # la prueba no depende de lo que haya delante
		j.guinada = k * TAU / 12.0
		if juego.consumir(colchoneta):
			break
	t.revisar(juego.usando() and juego.tendido != null and juego.tendido.cosas.size() == 2, "la desenrolla delante, con el saco encima «%s»" % juego.hud.aviso)
	await t.esperar(1.4)
	t.revisar(juego.tendido.abierto > 0.2 and juego.tendido.abierto < 0.9 and not juego.puede_acostarse(), "se ve abrirse y todavía no se puede dormir (%.2f)" % juego.tendido.abierto)
	await t.esperar(1.8)
	juego.hud._ubicar_botones()
	t.revisar(juego.tendido.abierto >= 1.0 and juego.hud._botones.has(&"acostarse_cama") and juego.hud._botones.has(&"recoger_cama"), "tendida: salen DORMIR y RECOGER")
	t.revisar(inv.cuantos(&"colchoneta") == 1 and inv.cuantos(&"saco") == 1, "y las dos siguen siendo tuyas")
	var hora := Principal.campana.minutos
	juego._al_tocar(&"acostarse_cama")
	await t.esperar(1.0)
	t.revisar(j.postura == Jugador.Postura.ACOSTADO and j.global_position.distance_to(juego.tendido.medio()) < 0.8 and Principal.campana.minutos < hora + 20, "se acuesta encima (%s, %.2f m, %d min)" % [j.postura, j.global_position.distance_to(juego.tendido.medio()), Principal.campana.minutos - hora])
	await t.esperar(3.4)
	t.revisar(Principal.campana.minutos >= hora + 60 and v.descanso > 74.0 and juego._sueno < 0.0 and juego._noche.modulate.a < 0.01, "pasa una hora, descansa 45 y abre los ojos (%d)" % v.descanso)
	juego._al_tocar(&"recoger_cama")
	await t.esperar(0.1)
	t.revisar(juego.tendido == null and inv.cuantos(&"colchoneta") == 1, "la recoge")
	# Si te vas lejos, se recoge sola
	v.descanso = 30.0
	for k in 12:
		j.guinada = k * TAU / 12.0
		if juego.consumir(colchoneta):
			break
	await t.esperar(3.2)
	j.position += Vector3(20, 6, 0)
	await t.esperar(0.2)
	t.revisar(juego.tendido == null and inv.cuantos(&"saco") == 1, "y si te alejas, viene contigo")


# --- L: la bala contra la roca ----------------------------------------------------------------------

func roca() -> void:
	await _campo()
	var m := juego.mundo
	t.revisar(Armeria.ARMAS[&"rifle"].sonido == &"disparo_338" and Armeria.ARMAS[&"rifle_308"].sonido == &"tiro_308" and juego._voces.has(&"disparo_338"), "el .338 estrena sonido y el .308 sigue con el suyo")
	# Una roca suelta con cuerpo, y el camino, que es tierra
	var piedra := Vector4.ZERO
	for c: Vector2i in m._piedras:
		for r: Vector4 in m._piedras[c]:
			if r.w > 1.3 and absf(r.z - 900.0) < 500.0:
				piedra = r
	var centro := Vector3(piedra.x, piedra.y, piedra.z)
	var de := centro + Vector3(0, 12.0, 6.0)
	var golpe := juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, centro, 1))
	t.revisar(not golpe.is_empty() and m.es_roca(golpe.position, golpe.normal, golpe.collider), "una bala en la roca se reconoce")
	var camino := Vector3(Mundo.camino(900.0), 0, 900.0)
	camino.y = m.altura(camino.x, camino.z)
	t.revisar(not m.es_roca(camino, Vector3.UP, m._cuerpo), "y el camino es tierra")
	# Chispa: ocho cuadros en medio segundo, y nunca más de cuatro a la vez
	var vida_antes := juego.vida.salud
	for k in 9:
		juego._destello_en_roca(centro + Vector3(k, 2, 0), Vector3.UP, 300)
	t.revisar(juego._destellos.size() == Destello.TOPE and juego._destellos.all(func(d: Destello) -> bool: return d.visible), "nueve tiros seguidos: cuatro destellos y ni uno más")
	await t.esperar(0.3)
	t.revisar(juego._destellos[0].visible and juego._destellos[0]._material.uv1_offset != Vector3.ZERO, "avanza de cuadro")
	await t.esperar(0.3)
	t.revisar(juego._destellos.all(func(d: Destello) -> bool: return not d.visible) and juego.vida.salud == vida_antes, "a medio segundo se apaga, sin tocar nada más")
	var suena := [50.0, 200.0, 500.0, 1000.0, 1800.0].map(func(d: float) -> float: return Principal.volumen_de_roca(d))
	t.revisar(range(4).all(func(k: int) -> bool: return suena[k] > suena[k + 1]), "suena más bajo cuanto más lejos %s" % [suena])
	# Con un tiro de verdad
	var j := juego.jugador
	j.position = centro + Vector3(0, 0, 60.0)
	j.position.y = m.altura(j.position.x, j.position.z) + 0.2
	await t.esperar(0.4)
	juego._al_chocar(_bala_de(j.ojos()), golpe.position, golpe.normal, golpe.collider, "")
	t.revisar(juego._destellos.any(func(d: Destello) -> bool: return d.visible) and "roca" in juego.hud.aviso, "«%s»" % juego.hud.aviso)


func _bala_de(origen: Vector3) -> Bala:
	var b := Bala.new()
	b.origen = origen
	b.tipo = &"match"
	return b
