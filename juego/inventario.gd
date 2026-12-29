class_name Inventario
extends RefCounted
## Lo que lleva encima el operador, y lo que quedó tirado en el valle.

const LIMITE := 40.0
## Lo que siempre va: uniforme, botas, mochila y fundas. Lo demás está en ranuras y pesa aparte.
const KILOS_PUESTO := 0.0

var bolsillos := Contenedor.new("Bolsillos", 4, 1)
var chaleco := Contenedor.new("Chaleco Táctico", 5, 2)
var mochila := Contenedor.new("Mochila (35L)", 7, 4)
var frente := Contenedor.new("Placa del frente", 2, 2)
var espalda := Contenedor.new("Placa de la espalda", 2, 2)
var cabeza := Contenedor.new("Casco", 2, 2)
var oidos := Contenedor.new("Auricular", 2, 2)
var cara := Contenedor.new("Máscara", 2, 2)
var pistolera := Contenedor.new("Pistola", 3, 2)
var colgada := Contenedor.new("En la espalda", 6, 2)
var arnes := Contenedor.new("En arnés", 7, 2)
var torso := Contenedor.new("Chaleco", 3, 3)
var filo := Contenedor.new("Cuchillo", 4, 1)
var visor := Contenedor.new("Telémetro", 2, 2)
var nocturnas := Contenedor.new("Visión nocturna", 2, 1)
var espaldar := Contenedor.new("Mochila puesta", 3, 4)
var panel := Contenedor.new("Panel solar", 2, 2)
var capa := Contenedor.new("Capa", 3, 2)
var malla := Contenedor.new("Malla de la mira", 1, 1)
## Los cascos donde se pueden montar las gafas nocturnas.
const CON_MONTURA: Array[StringName] = [&"casco", &"casco_ligero"]
var ropa: Vestuario                         ## para sumar lo que pesa de más
var almacen: Contenedor                     ## el depósito, solo en la base
## El rifle, que guarda las balas que tiene puestas. Siempre hay uno: se cambia, no se quita
var puesto: Objeto:
	get:
		return arnes.objetos[0]
var bultos: Array[Bulto] = []        ## cosas en el suelo
var rapido := &"agua"                ## lo que está en el acceso rápido


## Algo tirado en el valle: una mochila ajena o lo que soltaste.
class Bulto extends RefCounted:
	var lugar := Vector3.ZERO
	var dentro: Contenedor
	var nodo: Node3D
	var cuerpo := &""                ## de un enemigo: su rol
	var mueble := &""                ## de una casa: qué es

	func por_revisar() -> bool:
		return (cuerpo != &"" or mueble != &"") and not dentro.buscado and dentro.vistos == 0


func _init() -> void:
	for d: Array in [[frente, &"placa", &"placa_ceramica"], [espalda, &"placa", &"placa_ceramica"], [cabeza, &"cabeza", &"casco"], [oidos, &"oidos", &"auricular"], [cara, &"cara", &"buff"], [pistolera, &"pistola", &"pistola"],
			[arnes, &"principal", &"rifle"], [torso, &"chaleco", &"chaleco"], [filo, &"filo", &"cuchillo"], [visor, &"telemetro", &"telemetro_3000"], [nocturnas, &"nocturnas", &"gafas_verdes"],
			[espaldar, &"mochila", &"mochila_media"], [panel, &"panel", &"panel_solar"]]:
		(d[0] as Contenedor).ranura = d[1]
		(d[0] as Contenedor).poner(Objeto.nuevo(d[2]), Vector2i.ZERO)
	for d: Array in [[&"brujula", 1, 0, 0], [&"pila", 2, 1, 0], [&"barrita", 1, 2, 0]]:
		_estrenar(bolsillos, d)
	colgada.ranura = &"larga"
	capa.ranura = &"capa"
	malla.ranura = &"malla"
	for d: Array in [[&"cargador", 1, 0, 0], [&"cargador", 1, 1, 0], [&"venda", 1, 2, 0], [&"torniquete", 1, 3, 0], [&"linterna", 1, 2, 1], [&"cargador_pistola", 1, 4, 0]]:
		_estrenar(chaleco, d)
	for d: Array in [[&"agua", 2, 0, 0], [&"racion", 3, 2, 0], [&"botiquin", 3, 3, 0], [&"kit_medico", 1, 5, 0], [&"caja_balas", 30, 0, 2],
			[&"mochila_simple", 1, 2, 2], [&"manta", 1, 0, 3], [&"pila_aa", 2, 2, 3], [&"libreta", 1, 3, 3], [&"bateria_externa", 1, 6, 2]]:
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
	return [frente, espalda, cabeza, oidos, cara, pistolera, colgada, arnes, torso, filo, visor, nocturnas, espaldar, panel, capa, malla]   # las nuevas van al final: así se leen las partidas viejas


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
	for c in propios():
		lista.append_array(c.todo())
	return lista


## Lo puesto, lo guardado y las balas.
func kilos() -> float:
	var total := KILOS_PUESTO + (ropa.kilos_de_mas() if ropa != null else 0.0)
	for c in propios() + ranuras():
		total += c.kilos()
	return total


## 1 es el límite. Más de 1 es sobrecarga.
func carga() -> float:
	return kilos() / limite()


## Cuánto aguantas sin sobrecarga: depende de la mochila.
func limite() -> float:
	return LIMITE if espaldar.objetos.is_empty() else espaldar.objetos[0].dato("limite")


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
	var pendientes: Array[Contenedor] = propios() + ranuras()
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
	for c: Contenedor in [mochila, chaleco, bolsillos]:
		if c.guardar(o):
			return true
	return false


# --- Balas -----------------------------------------------------------------

## Las de reserva de un arma: sueltas en cajas y dentro de sus cargadores.
func balas(arma := &"rifle") -> int:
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


## El arma de esa ranura (rifle, larga o pistola), que guarda sus propias balas. Nada si no la llevas.
func cargado(arma: StringName) -> Objeto:
	if arma == &"rifle":
		return puesto
	var c := pistolera if arma == &"pistola" else colgada
	return null if c.objetos.is_empty() else c.objetos[0]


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
	for tipo: StringName in tipos_de(&"rifle"):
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


## Mete una bala en el cargador. Verdadero si había una suelta y cabía.
func meter_bala(o: Objeto, tipo: StringName) -> bool:
	if o.balas >= o.caben() or not tipo in o.acepta() or not gastar(Objeto.BALAS[tipo].caja):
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
func mejor_cargador(arma := &"rifle") -> Objeto:
	var mejor: Objeto = null
	for o in todo():
		if o.entra_en(cargado(arma).id) and o.balas > (cargado(arma).balas if mejor == null else mejor.balas):
			mejor = o
	return mejor


## El que sale queda en el sitio del que entra: se cambian las balas de uno por las del otro.
func cambiar_cargador(o: Objeto, arma := &"rifle") -> void:
	var tenia := cargado(arma).tiros
	cargado(arma).tiros = o.tiros
	o.tiros = tenia


## Cuántas celdas tienen el chaleco y la mochila puestos. Falso si lo que llevas no entra en uno más chico.
func ajustar_chaleco() -> bool:
	mochila.nombre = "Sin mochila" if espaldar.objetos.is_empty() else espaldar.objetos[0].dato("nombre")
	return _ajustar(chaleco, Vector2i(2, 1) if torso.objetos.is_empty() else torso.objetos[0].dato("bolsas"), mochila) \
		and _ajustar(mochila, Vector2i(3, 1) if espaldar.objetos.is_empty() else espaldar.objetos[0].dato("bolsas"), chaleco)


func _ajustar(cual: Contenedor, bolsas: Vector2i, otro: Contenedor) -> bool:
	var antes := Vector2i(cual.ancho, cual.alto)
	if bolsas == antes:
		return true
	cual.ancho = bolsas.x
	cual.alto = bolsas.y
	var sobran: Array[Objeto] = []
	for o: Objeto in cual.objetos.duplicate():
		if not Rect2i(0, 0, bolsas.x, bolsas.y).encloses(Rect2i(o.celda, o.medida())):
			sobran.append(o)
			cual.quitar(o)
	var bien := true
	for o in sobran:
		if not bien or (not cual.guardar(o) and not otro.guardar(o) and not (almacen != null and almacen.guardar(o))):
			if bien:
				cual.ancho = antes.x      # no hay sitio en ningún lado: se queda como estaba
				cual.alto = antes.y
				bien = false
			if cual.hueco(o).x >= 0:
				cual.guardar(o)
			else:
				cual.objetos.append(o)
	return bien


# --- Placas y lo que va puesto -------------------------------------------------

## Pone esa pieza en su ranura y guarda la que había. Falso si la vieja no cabe en ningún lado.
func cambiar_pieza(o: Objeto, en: Contenedor) -> bool:
	var de := contenedor_de(o)
	if de == en:
		return true
	var vieja: Objeto = null if en.objetos.is_empty() else en.objetos[0]
	var celda := o.celda
	de.quitar(o)
	if vieja != null:
		en.quitar(vieja)
		if not de.poner(vieja, celda) and not guardar(vieja):
			en.poner(vieja, Vector2i.ZERO)
			de.poner(o, celda)
			return false
	o.girado = false
	en.poner(o, Vector2i.ZERO)
	if (en == torso or en == espaldar) and not ajustar_chaleco():
		# Lo del chaleco viejo no cabe en el nuevo: vuelve todo atrás
		en.quitar(o)
		var vuelve := contenedor_de(vieja) if vieja != null else null
		if vuelve != null:
			vuelve.quitar(vieja)
			en.poner(vieja, Vector2i.ZERO)
		de.poner(o, celda)
		ajustar_chaleco()
		return false
	return true


## Un tiro de un guardia. `de_frente` va de 1 (al pecho) a -1 (a la espalda); de costado solo está la tela del chaleco.
## Devuelve [daño que pasa, texto].
func parar_golpe(dano: float, de_frente: float) -> Array:
	if absf(de_frente) < 0.35:
		var tela: Objeto = null if torso.objetos.is_empty() else torso.objetos[0]
		if tela == null or tela.estado <= 0.0 or tela.dato("protege") <= 0.0:
			return [dano, "Te dieron de costado: ahí no hay placa"]
		return [dano - _para(tela, dano), "De costado: el chaleco paró una parte"]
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


## Cuánto para esa pieza, y se gasta con el golpe.
func _para(o: Objeto, dano: float) -> float:
	var para: float = dano * (o.dato("protege") as float) * (0.4 + 0.6 * o.estado / 100.0)
	o.estado = maxf(0.0, o.estado - dano * 100.0 / (o.dato("aguanta") as float))
	return para


## El casco quita una parte de cualquier golpe y se gasta.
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
	bultos.append(b)
	return b
