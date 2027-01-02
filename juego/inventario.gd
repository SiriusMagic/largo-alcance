class_name Inventario
extends RefCounted
## Lo que lleva encima el operador, y lo que quedó tirado en el valle.

const LIMITE := 30.0             ## kilos hasta los que se corre, sin mochila. Con la más grande, 55: la carga extrema de verdad
const AGUANTA := 45.0            ## y hasta los que se puede armar un paquete; entre uno y otro solo se camina
## Lo que siempre va: uniforme, botas, mochila y fundas. Lo demás está en ranuras y pesa aparte.
const KILOS_PUESTO := 0.0

var bolsillos := Contenedor.new("Bolsillos", 4, 1)
var chaleco := Contenedor.new("Chaleco Táctico", 5, 4)
var mochila := Contenedor.new("Mochila (35L)", 4, 7)
var frente := Contenedor.new("Placa del frente", 2, 2)
var espalda := Contenedor.new("Placa de la espalda", 2, 2)
var costado_izq := Contenedor.new("Placa del costado izquierdo", 2, 2)
var costado_der := Contenedor.new("Placa del costado derecho", 2, 2)
var cabeza := Contenedor.new("Casco", 2, 2)
var oidos := Contenedor.new("Auricular", 2, 2)
var cara := Contenedor.new("Máscara", 2, 2)
var pistolera := Contenedor.new("Pistola", 3, 2)
var colgada := Contenedor.new("En la espalda", 7, 2)
var arnes := Contenedor.new("En arnés", 7, 2)
var torso := Contenedor.new("Chaleco", 3, 4)
var filo := Contenedor.new("Cuchillo", 4, 1)
var visor := Contenedor.new("Telémetro", 2, 2)
var nocturnas := Contenedor.new("Visión nocturna", 2, 1)
var clip := Contenedor.new("Visor nocturno de la mira", 2, 1)
var laser := Contenedor.new("Láser del arma", 1, 1)
var espaldar := Contenedor.new("Mochila puesta", 3, 4)
var panel := Contenedor.new("Panel solar", 2, 2)
var capa := Contenedor.new("Capa", 3, 2)
var malla := Contenedor.new("Malla de la mira", 1, 1)
var salto := Contenedor.new("Paracaídas", 3, 3)        ## el paracaídas o el traje ardilla, que lo trae
var salto_abierto := false                             ## quedó tendido en el suelo: sigue siendo tuyo, pero no lo cargas
## Los cascos donde se pueden montar las gafas nocturnas.
const CON_MONTURA: Array[StringName] = [&"casco", &"casco_ligero"]
var fuerte := Contenedor.new("Caja fuerte", 2, 2)      ## lo de aquí no se pierde nunca
var llavero := Contenedor.new("Llavero", 3, 1)
var faltan := 0                             ## cuántas cosas no cupieron la última vez que se achicó algo
var ropa: Vestuario                         ## para sumar lo que pesa de más
var almacen: Contenedor                     ## el depósito, solo en la base
var en_uso := &"rifle"                      ## la ranura del arma que tienes en las manos: rifle, larga o pistola
## El arma con la que se apunta por la mira: la que tienes en las manos si es de esas, y si no, la del arnés.
## Cualquier ranura puede ir vacía. Sin ningún arma devuelve una de mentira, descargada, que no está en ningún lado
var puesto: Objeto:
	get:
		var o := cargado(la_de_mira())
		if o == null:
			o = cargado(primera())
		return o if o != null else _de_mentira()
var bultos: Array[Bulto] = []        ## cosas en el suelo
var rapido := &"agua"                ## lo que está en el acceso rápido
var fuera: Bulto                     ## tu mochila, si la dejaste en el suelo


static func _de_mentira() -> Objeto:
	var o := Objeto.nuevo(&"rifle")
	o.tiros.clear()
	return o


## La primera arma que llevas: rifle, larga o pistola. Sin ninguna, las manos.
func primera() -> StringName:
	for cual: StringName in [&"rifle", &"larga", &"pistola"]:
		if cargado(cual) != null:
			return cual
	return &"manos"


## Algo tirado en el valle: una mochila ajena o lo que soltaste.
class Bulto extends RefCounted:
	var lugar := Vector3.ZERO
	var dentro: Contenedor
	var nodo: Node3D
	var cuerpo := &""                ## de un enemigo: su rol
	var quien: Node3D                ## y él mismo, por si lo llevan a otro sitio
	var mueble := &""                ## de una casa: qué es
	var pieza: Objeto                ## solo tu mochila: ella misma
	var panel: Objeto                ## y el panel solar que iba en su tapa

	func por_revisar() -> bool:
		return (cuerpo != &"" or mueble != &"") and not dentro.buscado and dentro.vistos == 0


func _init() -> void:
	for d: Array in [[frente, &"placa", &"placa_ceramica"], [espalda, &"placa", &"placa_ceramica"], [cabeza, &"cabeza", &"casco"], [oidos, &"oidos", &"auricular"], [cara, &"cara", &"buff"], [pistolera, &"pistola", &"pistola"],
			[arnes, &"principal", &"rifle"], [torso, &"chaleco", &"chaleco"], [filo, &"filo", &"cuchillo"], [visor, &"telemetro", &"telemetro_3000"], [nocturnas, &"nocturnas", &"gafas_verdes"],
			[espaldar, &"mochila", &"mochila_media"], [panel, &"panel", &"panel_solar"]]:
		(d[0] as Contenedor).ranura = d[1]
		(d[0] as Contenedor).poner(Objeto.nuevo(d[2]).completar(), Vector2i.ZERO)
	for d: Array in [[&"brujula", 1, 0, 0], [&"pila", 2, 1, 0], [&"barrita", 1, 2, 0]]:
		_estrenar(bolsillos, d)
	for c: Contenedor in [frente, espalda, costado_izq, costado_der]:
		c.ranura = &"placa"
		c.de_torso = torso
		c.pide_placas = 4 if c in [costado_izq, costado_der] else 2
	llavero.solo = "abre"
	colgada.ranura = &"larga"
	arnes.tambien = [&"larga"]
	colgada.tambien = [&"principal"]
	capa.ranura = &"capa"
	salto.ranura = &"salto"
	malla.ranura = &"malla"
	clip.ranura = &"clip"
	laser.ranura = &"laser"
	chaleco.bloques = Armeria.BOLSAS[&"chaleco"]
	for d: Array in [[&"cargador", 1, 0, 0], [&"cargador", 1, 1, 0], [&"cargador_pistola", 1, 2, 0], [&"venda", 1, 0, 2], [&"torniquete", 1, 1, 2], [&"linterna", 1, 2, 2]]:
		_estrenar(chaleco, d)
	for d: Array in [[&"agua", 2, 0, 0], [&"racion", 3, 2, 0], [&"botiquin", 3, 0, 2], [&"kit_medico", 1, 2, 2], [&"caja_balas", 30, 0, 4],
			[&"mochila_simple", 1, 0, 5], [&"manta", 1, 2, 4], [&"pila_aa", 2, 3, 5], [&"libreta", 1, 0, 6], [&"bateria_externa", 1, 3, 0]]:
		_estrenar(mochila, d)


func _estrenar(donde: Contenedor, d: Array) -> void:
	var o := Objeto.nuevo(d[0], d[1])
	if o.id == &"mochila_simple":
		o.plegado = true
	donde.poner(o, Vector2i(d[2], d[3]))


func propios() -> Array[Contenedor]:
	return [bolsillos, chaleco, mochila]


## Lo que va puesto y se puede cambiar: las placas del chaleco primero.
func ranuras() -> Array[Contenedor]:
	return _ranuras_de_antes() + ([clip, laser, costado_izq, costado_der, salto] as Array[Contenedor])   # las nuevas van al final: así se leen los paquetes viejos


func _ranuras_de_antes() -> Array[Contenedor]:
	return [frente, espalda, cabeza, oidos, cara, pistolera, colgada, arnes, torso, filo, visor, nocturnas, espaldar, panel, capa, malla]


## Todo lo que lleva encima, en el orden en que se guarda. Lo nuevo va siempre al final, para leer las partidas viejas.
func sitios() -> Array[Contenedor]:
	var lista := propios()
	lista.append_array(_ranuras_de_antes())
	lista.append(fuerte)
	lista.append(llavero)
	lista.append(clip)
	lista.append(laser)
	lista.append(costado_izq)
	lista.append(costado_der)
	lista.append(salto)
	return lista


## Los sitios de placa que existen con el chaleco puesto: ninguno, dos o cuatro.
func sitios_de_placa() -> Array[Contenedor]:
	var lista: Array[Contenedor] = []
	if not torso.objetos.is_empty():
		for c: Contenedor in [frente, espalda, costado_izq, costado_der]:
			if c.sostiene():
				lista.append(c)
	return lista


## Lo que va en esa ranura y está guardado en la mochila, el chaleco o los bolsillos: también se puede usar desde ahí.
func guardado_para(en: Contenedor) -> Objeto:
	var mejor: Objeto = null
	for o in todo():
		if en.es_para(o.dato("ranura")) and not fuerte.objetos.has(o) and (mejor == null or (o.dato("precio", 0) as int) > (mejor.dato("precio", 0) as int)):
			mejor = o
	return mejor


## Si la ranura está vacía, saca de la mochila lo que va ahí. Verdadero si queda algo puesto.
func traer(en: Contenedor) -> bool:
	if not en.objetos.is_empty():
		return true
	var o := guardado_para(en)
	return o != null and cambiar_pieza(o, en)


## Si lo llevas, puesto o guardado.
func lleva(en: Contenedor) -> bool:
	return not en.objetos.is_empty() or guardado_para(en) != null


## Al morir o abandonar se pierde lo que recogiste en la salida, menos lo de la caja fuerte, el llavero y lo puesto.
func perder_hallado() -> int:
	var n := 0
	for c in propios():
		n += _perder(c)
	return n


func _perder(c: Contenedor) -> int:
	var n := 0
	for o: Objeto in c.objetos.duplicate():
		if o.dentro != null:
			n += _perder(o.dentro)
		if o.hallado and o.vacio():
			c.quitar(o)
			n += 1
	return n


## De vuelta en la base, lo encontrado ya es tuyo.
func hacer_propio() -> void:
	for c in sitios():
		for o in c.todo():
			o.hallado = false


## La llave que abre eso, si la llevas.
func llave(de: StringName) -> Objeto:
	for o in todo():
		if o.id == de:
			return o
	return null


## Qué hay en una ranura, o nada.
static func en_ranura(c: Contenedor) -> StringName:
	return &"" if c.objetos.is_empty() else c.objetos[0].id


## En la base, el depósito también está a mano.
func a_mano() -> Array[Objeto]:
	var lista := todo()
	if almacen != null:
		lista.append_array(almacen.todo())
	return lista


## Si se alcanza sin quitarse la mochila: bolsillos o chaleco.
func a_la_mano(o: Objeto) -> bool:
	return bolsillos.objetos.has(o) or chaleco.objetos.has(o)


func todo() -> Array[Objeto]:
	var lista: Array[Objeto] = []
	for c: Contenedor in propios() + [fuerte, llavero]:
		lista.append_array(c.todo())
	return lista


## Lo puesto, lo guardado y las balas.
func kilos() -> float:
	var total := KILOS_PUESTO + (ropa.kilos_de_mas() if ropa != null else 0.0)
	for c in sitios():
		total += 0.0 if c == salto and salto_abierto else c.kilos()
	return total


## De qué se compone ese peso: suma exactamente lo mismo que kilos(). Las armas van con su mira, sus piezas y el cargador puesto, sin balas.
func desglose() -> Dictionary:
	var va := {&"armas": 0.0, &"balas": 0.0, &"proteccion": 0.0, &"equipo": KILOS_PUESTO + (ropa.kilos_de_mas() if ropa != null else 0.0)}
	for c in sitios():
		if c == salto and salto_abierto:
			continue
		for o in c.objetos:
			_repartir(o, va)
	return va


func _repartir(o: Objeto, va: Dictionary) -> void:
	var suyo := o.kilos()
	if o.dentro != null:
		suyo -= o.dentro.kilos()
		for otro in o.dentro.objetos:
			_repartir(otro, va)
	if o.es_arma():
		var balas := 0.0
		for t in o.tiros:
			balas += Objeto.peso_bala(t)
		va[&"balas"] += balas
		va[&"armas"] += suyo - balas
	elif o.es_cargador() or o.tipo_de_caja() != &"":
		va[&"balas"] += suyo
	elif o.dato("ranura") in [&"chaleco", &"placa"] or o.dato("protege") != null:
		va[&"proteccion"] += suyo
	else:
		va[&"equipo"] += suyo


## 1 es el límite. Más de 1 es sobrecarga.
func carga() -> float:
	return kilos() / limite()


var de_mas := 0.0                ## kilos de más mientras dura el inyector

## Cuánto aguantas sin sobrecarga: depende de la mochila.
func limite() -> float:
	return (LIMITE if _la_mochila() == null else _la_mochila().dato("limite") as float) + de_mas


## La que llevas puesta o la que dejaste en el suelo: bajarla quita peso, no fuerza.
func _la_mochila() -> Objeto:
	if not espaldar.objetos.is_empty():
		return espaldar.objetos[0]
	return fuera.pieza if fuera != null else null


## Lo más que se le puede echar a esa mochila al armar un paquete. De `limite` para arriba ya no corres.
func aguanta() -> float:
	return (AGUANTA if _la_mochila() == null else _la_mochila().dato("aguanta_kg", AGUANTA) as float) + de_mas


## El primer cargador portátil que lleves, o nada.
func bateria() -> Objeto:
	for o in todo():
		if o.dato("wh") != null:
			return o
	return null


func cuantos(cual: StringName) -> int:
	var n := 0
	for o in todo():
		if o.id == cual:
			n += o.cantidad
	return n


func contenedor_de(o: Objeto) -> Contenedor:
	var pendientes := sitios()
	for b in bultos:
		pendientes.append(b.dentro)
	if almacen != null:
		pendientes.append(almacen)
	while not pendientes.is_empty():
		var c: Contenedor = pendientes.pop_back()
		if c.objetos.has(o):
			return c
		for hijo in c.objetos:
			if hijo.dentro != null:
				pendientes.append(hijo.dentro)
	return null


## Gasta uno. Primero lo que está más a mano.
func gastar(cual: StringName) -> bool:
	for o in a_mano():
		if o.id == cual:
			gastar_de(o)
			return true
	return false


func gastar_de(o: Objeto) -> void:
	o.cantidad -= 1
	if o.cantidad <= 0:
		contenedor_de(o).quitar(o)


## Lo mete en el primer sitio donde quepa.
func guardar(o: Objeto) -> bool:
	for c: Contenedor in ([llavero, mochila, chaleco, bolsillos] if o.dato("abre") != null else [mochila, chaleco, bolsillos]):
		if c.guardar(o):
			return true
	return false


# --- Balas -----------------------------------------------------------------

## Las de reserva de un arma: sueltas en cajas y dentro de sus cargadores.
func balas(arma := la_de_mira()) -> int:
	var n := 0
	var a := cargado(arma)
	if a == null:
		return 0
	for o in todo():
		if o.entra_en(a.id):
			n += o.balas
		elif o.tipo_de_caja() != &"" and o.tipo_de_caja() in a.acepta():
			n += o.cantidad
	return n


## Los tipos de bala del arma que llevas ahí.
func tipos_de(arma: StringName) -> Array:
	return [] if cargado(arma) == null else cargado(arma).acepta()


## El arma de esa ranura (rifle, larga o pistola), que guarda sus propias balas. Nada si no la llevas o vas con las manos libres.
func cargado(arma: StringName) -> Objeto:
	if arma == &"manos":
		return null
	var c := pistolera if arma == &"pistola" else (arnes if arma == &"rifle" else colgada)
	return null if c.objetos.is_empty() else c.objetos[0]


## Si el arma de esa ranura es de las que se apuntan por la mira. Da igual dónde vaya colgada.
func de_mira(arma: StringName) -> bool:
	var o := cargado(arma)
	return o != null and Armeria.ARMAS[o.id].ranura == &"principal"


## Si el arma de esa ranura lleva una mira de aumento, sea de la clase que sea.
func con_aumento(arma: StringName) -> bool:
	var o := cargado(arma)
	return o != null and o.de_aumento()


## La ranura donde va el rifle de precisión: la de las manos si lo es. Nada si no llevas.
func la_de_precision() -> StringName:
	for cual: StringName in [en_uso, &"rifle", &"larga"]:
		if de_mira(cual):
			return cual
	return &""


## La ranura de `puesto`: la que tienes en las manos si es de mira o lleva una de aumento, y si no, la primera que lo sea.
func la_de_mira() -> StringName:
	for cual: StringName in [en_uso, &"rifle", &"larga"]:
		if de_mira(cual) or (cual == en_uso and con_aumento(cual)):
			return cual
	return &"rifle"


## Las sueltas de un tipo.
func sueltas(tipo: StringName) -> int:
	var n := 0
	for o in a_mano():
		if o.id == Objeto.BALAS[tipo].caja:
			n += o.cantidad
	return n


## Saca hasta `n` balas: primero de los cargadores.
func sacar_balas(n: int) -> int:
	var faltan := n
	for o in todo():
		while o.entra_en(puesto.id) and faltan > 0 and o.balas > 0:
			o.tiros.pop_back()
			faltan -= 1
	for tipo: StringName in tipos_de(la_de_mira()):
		while faltan > 0 and gastar(Objeto.BALAS[tipo].caja):
			faltan -= 1
	return n - faltan


## Deja exactamente `n` de reserva: llena los cargadores y el resto va a la caja.
func poner_balas(n: int) -> void:
	sacar_balas(balas())
	var quedan := n
	for o in todo():
		if o.entra_en(puesto.id):
			o.llenar_de(puesto.acepta()[0], mini(o.caben(), quedan))
			quedan -= o.balas
	while quedan > 0:
		var suya: StringName = Objeto.BALAS[puesto.acepta()[0]].caja
		var caja := Objeto.nuevo(suya, mini(quedan, Objeto.CATALOGO[suya].max))
		quedan -= caja.cantidad
		if not guardar(caja):
			break


## Mete una bala en el cargador. Verdadero si había una suelta y cabía. `de`: la caja de donde sale, aunque sea ajena.
func meter_bala(o: Objeto, tipo: StringName, de: Objeto = null) -> bool:
	if o.balas >= o.caben() or not tipo in o.acepta():
		return false
	if de != null:
		if de.tipo_de_caja() != tipo or contenedor_de(de) == null:
			return false
		gastar_de(de)
	elif not gastar(Objeto.BALAS[tipo].caja):
		return false
	o.tiros.append(tipo)
	return true


## Saca la de arriba y la devuelve a su caja. Falso si está vacío o si no hay dónde ponerla.
func sacar_bala(o: Objeto) -> bool:
	if o.balas == 0:
		return false
	var suelta := Objeto.nuevo(Objeto.BALAS[o.tiros.back()].caja)
	if not (almacen != null and almacen.guardar(suelta)) and not guardar(suelta):
		return false
	o.tiros.pop_back()
	return true


func llenar_cargador(o: Objeto, tipo: StringName = o.acepta()[0]) -> int:
	var n := 0
	while meter_bala(o, tipo):
		n += 1
	return n


## Pasa las balas del cargador a sus cajas, hasta donde haya sitio.
func vaciar_cargador(o: Objeto) -> int:
	var n := 0
	while sacar_bala(o):
		n += 1
	return n


## El cargador con más balas de los que llevas para esa arma, si trae más que el que tiene puesto.
func mejor_cargador(arma := la_de_mira()) -> Objeto:
	var mejor: Objeto = null
	if cargado(arma) == null:
		return null
	for o in todo():
		if o.entra_en(cargado(arma).id) and o.balas > (cargado(arma).balas if mejor == null else mejor.balas):
			mejor = o
	return mejor


## En la armería: pone un cargador suelto en cualquier arma, y el que tenía queda suelto en su lugar.
func montar(a: Objeto, o: Objeto) -> void:
	var tenia := a.tiros
	var era := a.con_cargador()
	a.tiros = o.tiros
	a.montado = &"" if o.id == Armeria.cargador_de(a.id) else o.id
	o.tiros = tenia
	o.id = era


## El que sale queda en el sitio del que entra: se cambian las balas de uno por las del otro.
func cambiar_cargador(o: Objeto, arma := la_de_mira()) -> void:
	montar(cargado(arma), o)


## Cuántas celdas tienen el chaleco y la mochila puestos. Falso si lo que llevas no entra en uno más chico.
func ajustar_chaleco() -> bool:
	mochila.nombre = "Mochila" if espaldar.objetos.is_empty() else espaldar.objetos[0].dato("nombre")
	return _ajustar(chaleco, Vector2i.ZERO if torso.objetos.is_empty() else torso.objetos[0].dato("bolsas"), mochila) \
		and _ajustar(mochila, Vector2i.ZERO if espaldar.objetos.is_empty() else espaldar.objetos[0].dato("bolsas"), chaleco) \
		and _soltar_placas_de_mas()


## Las placas que el chaleco nuevo no sostiene pasan a lo que llevas o al depósito.
func _soltar_placas_de_mas() -> bool:
	var antes := _foto([frente, espalda, costado_izq, costado_der, chaleco, mochila, bolsillos, almacen])
	for c: Contenedor in [frente, espalda, costado_izq, costado_der]:
		if c.objetos.is_empty() or c.sostiene():
			continue
		var p := c.objetos[0]
		c.quitar(p)
		if not (almacen != null and almacen.guardar(p)) and not guardar(p):
			_volver(antes)
			faltan = 1
			return false
	return true


func _ajustar(cual: Contenedor, bolsas: Vector2i, otro: Contenedor) -> bool:
	var reparto: Array = Armeria.BOLSAS.get(en_ranura(torso if cual == chaleco else espaldar), [])
	if bolsas == Vector2i(cual.ancho, cual.alto) and cual.bloques == reparto and cual.objetos.all(func(o: Objeto) -> bool: return cual.cabe(o, o.celda)):
		return true
	var antes := _foto([cual, otro, bolsillos, almacen])
	cual.ancho = bolsas.x
	cual.alto = bolsas.y
	cual.bloques = reparto
	var sobran: Array[Objeto] = []
	for o: Objeto in cual.objetos.duplicate():
		if not cual.cabe(o, o.celda):
			sobran.append(o)
			cual.quitar(o)
	sobran.sort_custom(func(p: Objeto, q: Objeto) -> bool: return p.medida().x * p.medida().y > q.medida().x * q.medida().y)
	faltan = 0
	for o in sobran:
		if not cual.guardar(o) and not otro.guardar(o) and not bolsillos.guardar(o) and not (almacen != null and almacen.guardar(o)):
			faltan += 1
	if faltan > 0:
		_volver(antes)            # no hay sitio en ningún lado: se queda como estaba
	return faltan == 0


## Al cargar una partida: las medidas del chaleco y la mochila pueden ser otras. Lo que ya no cabe donde estaba busca sitio en lo mismo,
## en lo demás que llevas y, por último, en el depósito, que crece si hace falta: nada se pierde. Devuelve cuántas cosas pasaron al depósito.
func reacomodar(deposito: Contenedor) -> int:
	mochila.nombre = "Mochila" if espaldar.objetos.is_empty() else espaldar.objetos[0].dato("nombre")
	for par: Array in [[chaleco, torso], [mochila, espaldar]]:
		var b: Vector2i = Vector2i.ZERO if par[1].objetos.is_empty() else par[1].objetos[0].dato("bolsas")
		par[0].ancho = b.x
		par[0].alto = b.y
		par[0].bloques = Armeria.BOLSAS.get(en_ranura(par[1]), [])
	var sueltos: Array = []
	var pendientes: Array = propios() + ([fuerte, llavero, deposito] as Array[Contenedor])
	while not pendientes.is_empty():
		var c: Contenedor = pendientes.pop_front()
		for o in c.objetos:
			if o.dentro != null:
				pendientes.append(o.dentro)
		for o: Objeto in c.objetos.duplicate():
			if not c.cabe(o, o.celda):
				c.quitar(o)
				sueltos.append([o, c])
	sueltos.sort_custom(func(p: Array, q: Array) -> bool: return Contenedor._mas_grande(p[0], q[0]))
	var al_deposito := 0
	# Hasta la 0.21.0 las placas se quedaban puestas sin chaleco: van al depósito
	for c: Contenedor in [frente, espalda, costado_izq, costado_der]:
		if not c.objetos.is_empty() and not c.sostiene():
			var p := c.objetos[0]
			c.quitar(p)
			while not deposito.guardar(p):
				deposito.alto += 5
			al_deposito += 1
	for s: Array in sueltos:
		var o: Objeto = s[0]
		var suyo: Contenedor = s[1]
		if suyo.guardar(o) or (suyo in propios() and guardar(o)):
			continue
		while not deposito.guardar(o):
			deposito.alto += 5
		if suyo != deposito:
			al_deposito += 1
	return al_deposito


## Cómo está cada contenedor, para poder dejarlo igual.
func _foto(cuales: Array) -> Array:
	var unicos: Array = []
	for c: Contenedor in cuales:
		if c != null and not unicos.has(c):
			unicos.append(c)
	return unicos.map(func(c: Contenedor) -> Array:
		return [c, c.ancho, c.alto, c.objetos.duplicate(), c.objetos.map(func(o: Objeto) -> Array: return [o.celda, o.girado, o.cantidad, o.hallado]), c.bloques, c.ocultos.duplicate(), c.nombre])


func _volver(foto: Array) -> void:
	for f: Array in foto:
		var c: Contenedor = f[0]
		c.ancho = f[1]
		c.alto = f[2]
		c.objetos.assign(f[3])
		c.bloques = f[5]
		for k in c.objetos.size():
			c.objetos[k].celda = f[4][k][0]
			c.objetos[k].girado = f[4][k][1]
			c.objetos[k].cantidad = f[4][k][2]
			c.objetos[k].hallado = f[4][k][3]
		c.ocultos.assign(f[6])
		c.nombre = f[7]


## Se quita el chaleco o la mochila y lo pone en esa celda, o donde quepa si no se dice o es negativa. Falso, y todo igual, si lo que
## llevaba dentro no tiene a dónde ir: `faltan` dice cuántas cosas estorban.
func quitar_pieza(en: Contenedor, a: Contenedor = null, celda := Vector2i.ZERO, al_suelo := false) -> bool:
	var antes := _foto([en, chaleco, mochila, bolsillos, almacen, a, frente, espalda, costado_izq, costado_der])
	var o := en.objetos[0]
	en.quitar(o)
	faltan = 0
	if ajustar_chaleco() and (al_suelo or ((a.poner(o, celda) if celda.x >= 0 else a.guardar(o)) if a != null else guardar(o))):
		return true
	if faltan == 0 and a != null and celda.x >= 0 and a.guardar(o):
		return true
	_volver(antes)
	return false


# --- Placas y lo que va puesto -------------------------------------------------

## Pone esa pieza en su ranura y guarda la que había. Falso si la vieja, o lo que llevaba dentro, no cabe en ningún lado.
func cambiar_pieza(o: Objeto, en: Contenedor) -> bool:
	var de := contenedor_de(o)
	if de == en or de == null:
		return de == en
	faltan = 0
	var antes := _foto([de, en, chaleco, mochila, bolsillos, almacen, o.dentro] + ([frente, espalda, costado_izq, costado_der].filter(func(c: Contenedor) -> bool: return not c in [de, en]) if en == torso else []))
	var vieja: Objeto = null if en.objetos.is_empty() else en.objetos[0]
	var celda := o.celda
	if o.cantidad > 1:
		o = o.partir(1)          # de una pila del depósito sale una sola
	else:
		de.quitar(o)
	# Lo que venía guardado en un chaleco o una mochila pasa a lo que llevas
	var traia: Array[Objeto] = []
	if o.dentro != null and (en == torso or en == espaldar):
		traia.assign(o.dentro.objetos)
		o.dentro.objetos.clear()
	if vieja != null:
		en.quitar(vieja)
		if not de.poner(vieja, celda) and not de.guardar(vieja) and not guardar(vieja):
			_volver(antes)
			return false
	o.girado = false
	if not en.poner(o, Vector2i.ZERO):
		_volver(antes)            # no entra en esa ranura: nada cambia
		return false
	if (en == torso or en == espaldar) and not ajustar_chaleco():
		_volver(antes)            # lo del chaleco viejo no cabe en el nuevo: vuelve todo atrás
		return false
	traia.sort_custom(Contenedor._mas_grande)
	for t in traia:
		if not (chaleco if en == torso else mochila).guardar(t) and not guardar(t) and not (almacen != null and almacen.guardar(t)):
			faltan += 1
	if faltan > 0:
		_volver(antes)
		return false
	return true


# --- Mover de un sitio a otro ----------------------------------------------------


const NO_CABE := "No hay espacio suficiente"
## Cuántas cosas y balas hay en todos lados: ningún movimiento puede cambiarlo.
func censo(mas: Array = []) -> Dictionary:
	var hay := {}
	var vistos := {}
	var lista: Array = sitios() + bultos.map(func(b: Bulto) -> Contenedor: return b.dentro)
	if almacen != null:
		lista.append(almacen)
	for k in lista.size() + mas.size():
		var c: Contenedor = lista[k] if k < lista.size() else mas[k - lista.size()]
		if c == null:
			continue
		for o in c.todo():
			if vistos.has(o):
				if k < lista.size():
					hay[&"repetido"] = hay.get(&"repetido", 0) + 1
				continue
			vistos[o] = true
			hay[o.id] = hay.get(o.id, 0) + o.cantidad
			for t in o.tiros:
				hay[t] = hay.get(t, 0) + 1
	return hay


## Lleva `o` a esa celda. Primero comprueba los dos lados y solo entonces toca algo: o sale todo bien, o todo queda igual.
## `bajo`: la celda que toca el dedo. Con `probar`, dice qué pasaría y lo deja como estaba: con eso se pinta el borde.
## Devuelve {bien, que, por, celda, medida, otro}. `que`: igual, ranura, placa, recargar, apilar, meter, cambiar o mover.
func trasladar(o: Objeto, a: Contenedor, celda: Vector2i, bajo: Vector2i, probar := false) -> Dictionary:
	var desde := contenedor_de(o)
	if desde == null or a == null:
		return _asi(false, &"nada", "Eso ya no está ahí")
	var foto := _foto(sitios() + [almacen, desde, a] + a.objetos.map(func(p: Objeto) -> Contenedor: return p.dentro) + [o.dentro])
	var antes := {} if probar else censo([desde, a])
	var r := _trasladar(o, desde, a, celda, bajo)
	if r.bien and not probar and not r.que in [&"placa", &"recargar"] and censo([desde, a]) != antes:
		push_error("Al mover %s no cuadra la cuenta: vuelve a su sitio" % o.nombre())
		r = _asi(false, r.que, NO_CABE)
	if probar or not r.bien:
		_volver(foto)
	return r


static func _asi(bien: bool, que: StringName, por := "", celda := Vector2i(-1, -1), medida := Vector2i.ONE, otro: Objeto = null) -> Dictionary:
	return {"bien": bien, "que": que, "por": por, "celda": celda, "medida": medida, "otro": otro}


func _trasladar(o: Objeto, desde: Contenedor, a: Contenedor, celda: Vector2i, bajo: Vector2i) -> Dictionary:
	if a == desde and a.ranura == &"" and celda == o.celda:
		return _asi(true, &"igual", "", celda, o.medida())
	if not a.buscado and a != desde:
		return _asi(false, &"nada", "Primero termina de registrar")
	if a.ranura != &"":
		if not a.es_para(o.dato("ranura")):
			return _asi(false, &"nada", "Eso no va ahí")

		if a.ranura == &"placa":
			return _asi(true, &"placa", "", Vector2i.ZERO, o.medida(), o)
		var bien := cambiar_pieza(o, a)
		return _asi(bien, &"ranura", "" if bien else (_estorban() if faltan > 0 else NO_CABE + " para lo que llevas puesto"), Vector2i.ZERO, o.medida(), o)
	var otro := a.en(bajo)
	if otro == null or otro == o:
		otro = _unico_debajo(o, a, celda)
	if otro != null and not a.a_la_vista(otro):
		return _asi(false, &"nada", "Primero termina de registrar")
	if desde.ranura != &"":
		return _desvestir(o, desde, a, celda, otro)
	if otro != null:
		if otro.caben() > 0 and o.tipo_de_caja() in otro.acepta() and otro.balas < otro.caben():
			return _asi(true, &"recargar", "", otro.celda, otro.medida(), otro)
		var tenia := o.cantidad
		if a._apilar(o, otro):
			desde.quitar(o)
		if o.cantidad < tenia:
			return _asi(true, &"apilar", "", otro.celda, otro.medida(), otro)
		if otro.dentro != null and not otro.plegado and otro.dentro != desde and not otro.dentro._se_contiene(o):
			if otro.dentro.guardar(o):
				desde.quitar(o)
				return _asi(true, &"meter", "", otro.celda, otro.medida(), otro)
			if o.cantidad < tenia:
				return _asi(true, &"meter", "", otro.celda, otro.medida(), otro)
	# Una pila del depósito que no cabe entera en una de las tuyas: va lo que entra y el resto se queda
	var pieza := o
	if o.cantidad > a.tope(o):
		pieza = o.partir(a.tope(o))
	if a.cabe(pieza, celda) or _girada(pieza, a, celda):
		_sacar(pieza, o, desde, a)
		a.poner(pieza, celda)
		return _asi(true, &"mover", "", celda, pieza.medida())
	if otro != null and _intercambiar(pieza, o, otro, desde, a, celda):
		return _asi(true, &"cambiar", "", pieza.celda, pieza.medida(), otro)
	# Ahí no, pero quizá en otro hueco de lo mismo. Si solo se movía dentro de lo suyo, se queda donde está
	if a != desde:
		var hay := a.hueco(pieza)
		if hay.x >= 0:
			_sacar(pieza, o, desde, a)
			a.poner(pieza, hay)
			return _asi(true, &"mover", "", hay, pieza.medida())
	if pieza != o:
		o.cantidad += pieza.cantidad
	return _asi(false, &"nada", _por_que(o, a, celda), celda, o.medida())


## La única cosa que quedaría debajo, aunque el dedo no la toque. Con dos o más, ninguna.
func _unico_debajo(o: Objeto, a: Contenedor, celda: Vector2i) -> Objeto:
	var sitio := Rect2i(celda, o.medida())
	var hay := a.objetos.filter(func(p: Objeto) -> bool: return p != o and sitio.intersects(Rect2i(p.celda, p.medida())))
	return hay[0] if hay.size() == 1 else null


func _girada(o: Objeto, a: Contenedor, celda: Vector2i) -> bool:
	if o.medida().x == o.medida().y:
		return false
	o.girado = not o.girado
	if a.cabe(o, celda):
		return true
	o.girado = not o.girado
	return false


func _sacar(pieza: Objeto, o: Objeto, desde: Contenedor, a: Contenedor) -> void:
	if pieza == o and desde != a:
		desde.quitar(o)


## Cada uno al sitio del otro. Se quitan los dos primero, así el que sale ya no estorba, y cada pieza se prueba con su forma:
## en el lugar exacto, girada, y si no en otro hueco de lo mismo. Falso si alguno no cabe, y entonces nada cambió.
func _intercambiar(pieza: Objeto, o: Objeto, otro: Objeto, desde: Contenedor, a: Contenedor, celda: Vector2i) -> bool:
	var foto := _foto([desde, a])
	var suya := o.celda
	var de_otro := otro.celda
	var gira := [pieza.girado, otro.girado]
	if pieza == o:
		desde.quitar(o)
	a.quitar(otro)
	for donde: Vector2i in [celda, de_otro, Vector2i(-1, -1)]:
		if donde.x < 0:
			donde = a.hueco(pieza)
		if donde.x < 0 or not (a.cabe(pieza, donde) or _girada(pieza, a, donde)):
			continue
		a.poner(pieza, donde)
		if desde.cabe(otro, suya) or _girada(otro, desde, suya):
			desde.poner(otro, suya)
			return true
		if desde.guardar(otro):
			return true
		a.quitar(pieza)
		pieza.girado = gira[0]
		otro.girado = gira[1]
	_volver(foto)
	pieza.girado = gira[0]
	otro.girado = gira[1]
	return false


## Lo que sale de una ranura: se cambia por otro igual, o se guarda.
func _desvestir(o: Objeto, desde: Contenedor, a: Contenedor, celda: Vector2i, otro: Objeto) -> Dictionary:
	if otro != null and desde.es_para(otro.dato("ranura")):
		if desde.ranura == &"placa":
			return _asi(true, &"placa", "", otro.celda, otro.medida(), otro)
		var sale := cambiar_pieza(otro, desde)
		return _asi(sale, &"ranura", "" if sale else (_estorban() if faltan > 0 else NO_CABE), otro.celda, otro.medida(), otro)
	if desde in [torso, espaldar]:
		var bien := quitar_pieza(desde, a, celda) or quitar_pieza(desde, a, Vector2i(-1, -1))
		return _asi(bien, &"mover", "" if bien else (_estorban() if faltan > 0 else NO_CABE), o.celda, o.medida())
	desde.quitar(o)
	if a.cabe(o, celda) or _girada(o, a, celda):
		a.poner(o, celda)
	elif not a.guardar(o):
		return _asi(false, &"nada", _por_que(o, a, celda), celda, o.medida())
	return _asi(true, &"mover", "", o.celda, o.medida())


func _por_que(o: Objeto, a: Contenedor, _celda: Vector2i) -> String:
	if a.maximo > 0 and a.objetos.size() >= a.maximo:
		return "%s: ya van %d" % [a.nombre, a.maximo]
	if a.solo == "optica":
		return "Ahí solo van telémetros y miras"
	if a.solo == "herramienta":
		return "Ahí solo van kits de limpieza y pilas"
	if a.solo != "":
		return "Ahí solo van llaves"
	if a.interior and o.dentro != null and not o.plegado:
		return "Una cosa con bolsas no entra en otra"
	return NO_CABE


func _estorban() -> String:
	return "Libera o mueve %d objeto%s primero" % [faltan, "" if faltan == 1 else "s"]


## Pasa algo a lo que llevas, o a `a`. Si es una pila más grande de lo que cabe, va lo que entre y el resto no se mueve.
## `n`: cuántos como mucho. Devuelve cuántos pasaron.
func pasar(o: Objeto, a: Contenedor = null, n := -1) -> int:
	var desde := contenedor_de(o)
	if desde == null or desde == a or (desde.ranura != &"" and desde in [torso, espaldar]):
		return 0
	var habia := o.cantidad
	var va := o
	if n > 0 and n < o.cantidad:
		va = o.partir(n)
	var tenia := va.cantidad
	if a.guardar(va) if a != null else guardar(va):
		if va == o:
			desde.quitar(o)
		return tenia
	if va == o:
		return habia - o.cantidad        # una parte pudo juntarse con otras
	o.cantidad += va.cantidad
	return tenia - va.cantidad


## Un tiro de un guardia. `de_frente` va de 1 (al pecho) a -1 (a la espalda); de costado solo está la tela del chaleco.
## Devuelve [daño que pasa, texto].
## `zona` es la de la vida; `lado`, de -1 (tu izquierda) a 1 (tu derecha): los costados tienen placa solo en los chalecos de cuatro.
func parar_golpe(dano: float, de_frente: float, zona := &"torax", lado := 0.0) -> Array:
	if not zona in [&"torax", &"estomago"]:
		return _parar_fuera_del_torso(dano, Blindaje.de_vida(zona))
	if absf(de_frente) < 0.35:
		var tela: Objeto = null if torso.objetos.is_empty() else torso.objetos[0]
		var costado := costado_der if lado > 0.0 else costado_izq
		if lado != 0.0 and tela != null and costado.sostiene() and not costado.objetos.is_empty() and costado.objetos[0].estado > 0.0:
			var p := costado.objetos[0]
			var paro := _para(p, dano)
			return [dano - paro, "%s: %s" % [costado.nombre, "se rompió" if p.estado <= 0.0 else "aguantó, queda al %d %%" % ceili(p.estado)]]
		if tela == null or tela.estado <= 0.0 or tela.dato("protege") <= 0.0:
			return [dano, "Te dieron de costado: ahí no hay placa"]
		return [dano - _para(tela, dano), "De costado: el chaleco paró una parte"]
	# Cada golpe también gasta el chaleco, más si no hay placa que lo cubra
	if not torso.objetos.is_empty():
		var t := torso.objetos[0]
		t.estado = maxf(0.0, t.estado - dano * (12.0 if not (frente if de_frente > 0.0 else espalda).objetos.is_empty() else 55.0) / (t.dato("aguanta") as float))
	var c := frente if de_frente > 0.0 else espalda
	if c.objetos.is_empty() or torso.objetos.is_empty():
		return [dano, "Sin %s" % c.nombre.to_lower()]
	var o := c.objetos[0]
	if o.estado <= 0.0:
		return [dano, "%s: está rota, cámbiala" % c.nombre]
	if randf() > (o.dato("cubre") as float):
		return [dano, "Pasó junto a la placa chica"]
	var para := _para(o, dano)
	return [dano - para, "%s: %s" % [c.nombre, "se rompió" if o.estado <= 0.0 else "aguantó, queda al %d %%" % ceili(o.estado)]]


## Cabeza, cuello, brazos y piernas: lo que diga el casco o el nivel del chaleco en esa parte.
func _parar_fuera_del_torso(dano: float, parte: StringName) -> Array:
	var c: Objeto = null if cabeza.objetos.is_empty() else cabeza.objetos[0]
	if parte == &"cabeza":
		if c == null or c.dato("protege") == null or c.estado <= 0.0:
			return [dano, "En la cabeza, sin casco"]
		return [aliviar_casco(dano), "En la cabeza: el casco paró una parte"]
	var donde: String = {&"cuello": "En el cuello", &"brazo_alto": "En el hombro", &"brazo_bajo": "En el antebrazo", &"piernas": "En la pierna"}[parte]
	var t: Objeto = null if torso.objetos.is_empty() else torso.objetos[0]
	var n := 0 if t == null or t.estado <= 0.0 else Blindaje.nivel(t.id, parte)
	if n == 0:
		return [dano, "%s: ahí no llevas blindaje" % donde]
	var para := dano * (Blindaje.PARA[n] as float) * (0.4 + 0.6 * t.estado / 100.0)
	t.estado = maxf(0.0, t.estado - dano * 45.0 / (t.dato("aguanta") as float))
	return [dano - para, "%s: el blindaje de nivel %d paró una parte" % [donde, n]]


## La onda de una explosión: la frena lo que cubra el pecho, y mucho más un traje hecho para eso.
func aliviar_explosion(dano: float) -> float:
	var t: Objeto = null if torso.objetos.is_empty() else torso.objetos[0]
	if t == null or t.estado <= 0.0:
		return dano
	return dano * (1.0 - maxf((Blindaje.PARA[Blindaje.nivel(t.id, &"pecho")] as float) * 0.5, t.dato("explosion", 0.0) as float))


## Cuánto para esa pieza, y se gasta con el golpe.
func _para(o: Objeto, dano: float) -> float:
	var para: float = dano * (o.dato("protege") as float) * (0.4 + 0.6 * o.estado / 100.0)
	o.estado = maxf(0.0, o.estado - dano * 100.0 / (o.dato("aguanta") as float))
	return para


const NOMBRE_ROTA := {&"placa": "placa", &"cabeza": "casco", &"chaleco": "chaleco"}

## Lo que se rompió deja de existir. Lo que iba en el chaleco pasa a la mochila y los bolsillos, y lo que no quepa sale en `caido`.
## Devuelve lo que hay que avisar.
func quitar_rotas(caido: Array[Objeto]) -> Array[String]:
	var avisos: Array[String] = []
	for c: Contenedor in [frente, espalda, costado_izq, costado_der, cabeza, torso]:
		if c.objetos.is_empty() or c.objetos[0].dato("aguanta") == null or c.objetos[0].estado > 0.0:
			continue
		var rota := c.objetos[0]
		c.quitar(rota)
		if c != torso:
			avisos.append("%s: se rompió y la perdiste" % c.nombre if c != cabeza else "Tu %s se rompió y lo perdiste" % rota.nombre().to_lower())
			continue
		# El chaleco se lleva sus celdas y ya no sostiene las placas
		var iba: Array[Objeto] = chaleco.objetos.duplicate()
		for p: Contenedor in [frente, espalda, costado_izq, costado_der]:
			iba.append_array(p.objetos)
			p.objetos.clear()
		chaleco.objetos.clear()
		ajustar_chaleco()
		iba.sort_custom(func(p: Objeto, q: Objeto) -> bool: return p.medida().x * p.medida().y > q.medida().x * q.medida().y)
		var al_suelo := 0
		for o in iba:
			if not guardar(o) and not (almacen != null and almacen.guardar(o)):
				caido.append(o)
				al_suelo += 1
		avisos.append("Tu %s se rompió: lo que llevaba pasó a la mochila%s" % [rota.nombre().to_lower(), "" if al_suelo == 0 else " y %d cosa%s al suelo" % [al_suelo, "" if al_suelo == 1 else "s"]])
	return avisos


## El casco quita una parte de lo que te da en la cabeza y se gasta.
func aliviar_casco(dano: float) -> float:
	var c: Objeto = null if cabeza.objetos.is_empty() else cabeza.objetos[0]
	if c == null or c.dato("protege") == null or c.estado <= 0.0:
		return dano
	return dano - _para(c, dano)


# --- Suelo -----------------------------------------------------------------

func bulto_cerca(lugar: Vector3, radio := 2.6) -> Bulto:
	var mejor: Bulto = null
	for b in bultos:
		if b.lugar.distance_to(lugar) < radio and (mejor == null or b.lugar.distance_to(lugar) < mejor.lugar.distance_to(lugar)):
			mejor = b
	return mejor


func soltar(o: Objeto, lugar: Vector3) -> Bulto:
	var c := contenedor_de(o)
	if c != null:
		c.quitar(o)
	var b := bulto_cerca(lugar)
	if b == null or not b.dentro.buscado or not b.dentro.guardar(o):
		b = Bulto.new()
		b.lugar = lugar
		b.dentro = Contenedor.new("En el suelo", 6, 5)
		b.dentro.guardar(o)
		bultos.append(b)
	return b


## Lo que manda el enlace de apoyo: agua, balas y una placa.
func dejar_alijo(lugar: Vector3) -> Bulto:
	var b := Bulto.new()
	b.lugar = lugar
	b.dentro = Contenedor.new("Alijo", 4, 4)
	for d: Array in [[&"agua", 2, 0, 0], [&"placa_ceramica", 1, 2, 0], [&"caja_balas", 20, 0, 2], [&"botiquin", 1, 2, 2]]:
		_estrenar(b.dentro, d)
	bultos.append(b)
	return b


## Una mochila ajena en el valle, con cosas por registrar.
func dejar_mochila(lugar: Vector3, con_radio := true) -> Bulto:
	var b := Bulto.new()
	b.lugar = lugar
	b.dentro = Contenedor.new("Mochila abandonada", 4, 6)
	for d: Array in [[&"radio", 1, 0, 0], [&"agua", 1, 1, 0], [&"barrita", 2, 3, 0], [&"venda", 1, 3, 1], [&"abrigo", 1, 0, 2], [&"racion", 1, 2, 2], [&"pila", 1, 3, 2], [&"placa_ceramica", 1, 0, 4], [&"caja_perforante", 10, 2, 4], [&"caja_trazadora", 10, 2, 5]]:
		_estrenar(b.dentro, d)
	if not con_radio:
		b.dentro.quitar(b.dentro.en(Vector2i.ZERO))
	b.dentro.buscado = false
	for o in b.dentro.todo():
		o.hallado = true
	bultos.append(b)
	return b


# --- Tu mochila en el suelo ------------------------------------------------------

## La deja ahí con todo dentro, cada cosa en su celda. Nada si no llevas. `con_panel`: el panel va en su tapa.
func soltar_mochila(lugar: Vector3, con_panel := false) -> Bulto:
	if espaldar.objetos.is_empty() or fuera != null:
		return null
	var b := Bulto.new()
	b.lugar = lugar
	b.pieza = espaldar.objetos[0]
	_abrir_en_el_suelo(b)
	b.dentro.objetos.assign(mochila.objetos)
	mochila.objetos.clear()
	espaldar.quitar(b.pieza)
	if con_panel and not panel.objetos.is_empty():
		b.panel = panel.objetos[0]
		panel.quitar(b.panel)
	ajustar_chaleco()
	bultos.append(b)
	fuera = b
	return b


## Sus celdas son las de la mochila puesta, y como ella guarda estuches y otras mochilas.
func _abrir_en_el_suelo(b: Bulto) -> void:
	var bolsas: Vector2i = b.pieza.dato("bolsas")
	b.dentro = b.pieza.dentro
	b.dentro.nombre = b.pieza.nombre()
	b.dentro.ancho = bolsas.x
	b.dentro.alto = bolsas.y
	b.dentro.bloques = Armeria.BOLSAS.get(b.pieza.id, [])
	b.dentro.interior = false


## Te la cuelgas con lo que tenga dentro. Falso si ya llevas otra.
func ponerse_mochila() -> bool:
	if fuera == null or not espaldar.objetos.is_empty():
		return false
	var b := fuera
	_cerrar_la_del_suelo()
	var iba: Array[Objeto] = b.dentro.objetos.duplicate()
	b.dentro.objetos.clear()
	b.pieza.girado = false
	espaldar.poner(b.pieza, Vector2i.ZERO)
	ajustar_chaleco()
	mochila.objetos.append_array(iba)
	if b.panel != null:
		if panel.objetos.is_empty():
			panel.poner(b.panel, Vector2i.ZERO)
		elif not guardar(b.panel):
			soltar(b.panel, b.lugar)
	return true


func _cerrar_la_del_suelo() -> void:
	bultos.erase(fuera)
	fuera.dentro.interior = true
	fuera = null


## Al volver a la base sin ella: te la trajeron. Si ya llevas otra, va al depósito con todo dentro.
func recuperar_mochila(deposito: Contenedor) -> bool:
	if fuera == null:
		return false
	if espaldar.objetos.is_empty():
		return ponerse_mochila()
	var b := fuera
	_cerrar_la_del_suelo()
	for o: Objeto in [b.pieza, b.panel]:
		while o != null and not deposito.guardar(o):
			deposito.alto += 5
	return true


## Para guardar la partida a la mitad: dónde quedó y qué tiene.
func mochila_a_datos() -> Dictionary:
	return {} if fuera == null else {"lugar": fuera.lugar, "pieza": Campana._a_datos(fuera.pieza), "panel": Campana._a_datos(fuera.panel) if fuera.panel != null else {}}


func mochila_de_datos(d: Dictionary) -> Bulto:
	if d.is_empty() or fuera != null:
		return null
	var b := Bulto.new()
	b.lugar = d.lugar
	b.pieza = Campana._de_datos(d.pieza)
	_abrir_en_el_suelo(b)
	if not (d.panel as Dictionary).is_empty():
		b.panel = Campana._de_datos(d.panel)
	bultos.append(b)
	fuera = b
	return b
