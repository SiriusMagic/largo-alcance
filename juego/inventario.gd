class_name Inventario
extends RefCounted
## Lo que lleva encima el operador, y lo que quedó tirado en el valle.

const LIMITE := 40.0
## Lo puesto: uniforme, casco, chaleco sin placas, rifle, mochila, telémetro y pistolera. No ocupa celdas.
const KILOS_PUESTO := 11.33

var bolsillos := Contenedor.new("Bolsillos", 4, 1)
var chaleco := Contenedor.new("Chaleco Táctico", 5, 2)
var mochila := Contenedor.new("Mochila (35L)", 7, 4)
var frente := Contenedor.new("Placa del frente", 2, 2)
var espalda := Contenedor.new("Placa de la espalda", 2, 2)
var cabeza := Contenedor.new("Casco", 2, 2)
var oidos := Contenedor.new("Auricular", 2, 2)
var cara := Contenedor.new("Máscara", 2, 2)
var ropa: Vestuario                         ## para sumar lo que pesa de más
var almacen: Contenedor                     ## el depósito, solo en la base
var puesto := Objeto.nuevo(&"cargador")     ## el cargador que está en el rifle
var bultos: Array[Bulto] = []        ## cosas en el suelo
var rapido := &"agua"                ## lo que está en el acceso rápido


## Algo tirado en el valle: una mochila ajena o lo que soltaste.
class Bulto extends RefCounted:
	var lugar := Vector3.ZERO
	var dentro: Contenedor
	var nodo: Node3D


func _init() -> void:
	for d: Array in [[frente, &"placa", &"placa_ceramica"], [espalda, &"placa", &"placa_ceramica"], [cabeza, &"cabeza", &"casco"], [oidos, &"oidos", &"auricular"], [cara, &"cara", &"buff"]]:
		(d[0] as Contenedor).ranura = d[1]
		(d[0] as Contenedor).poner(Objeto.nuevo(d[2]), Vector2i.ZERO)
	for d: Array in [[&"brujula", 1, 0, 0], [&"pila", 2, 1, 0], [&"barrita", 1, 2, 0]]:
		_estrenar(bolsillos, d)
	for d: Array in [[&"cargador", 1, 0, 0], [&"cargador", 1, 1, 0], [&"venda", 1, 2, 0], [&"torniquete", 1, 3, 0], [&"linterna", 1, 2, 1]]:
		_estrenar(chaleco, d)
	for d: Array in [[&"agua", 2, 0, 0], [&"racion", 3, 2, 0], [&"botiquin", 3, 3, 0], [&"kit_medico", 1, 5, 0], [&"caja_balas", 30, 0, 2],
			[&"mochila_simple", 1, 2, 2], [&"manta", 1, 0, 3], [&"pila_aa", 2, 2, 3], [&"libreta", 1, 3, 3]]:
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
	return [frente, espalda, cabeza, oidos, cara]


## Qué hay en una ranura, o nada.
static func en_ranura(c: Contenedor) -> StringName:
	return &"" if c.objetos.is_empty() else c.objetos[0].id


## En la base, el depósito también está a mano.
func a_mano() -> Array[Objeto]:
	var lista := todo()
	if almacen != null:
		lista.append_array(almacen.todo())
	return lista


func todo() -> Array[Objeto]:
	var lista: Array[Objeto] = []
	for c in propios():
		lista.append_array(c.todo())
	return lista


## `en_rifle`: balas puestas en el rifle, que también pesan.
func kilos(en_rifle := 0) -> float:
	var total := KILOS_PUESTO + en_rifle * Objeto.KILOS_BALA + (ropa.kilos_de_mas() if ropa != null else 0.0)
	for c in propios() + ranuras():
		total += c.kilos()
	return total


## 1 es el límite. Más de 1 es sobrecarga.
func carga(en_rifle := 0) -> float:
	return kilos(en_rifle) / LIMITE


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

## Las de reserva: sueltas en cajas y dentro de los cargadores.
func balas() -> int:
	var n := 0
	for o in todo():
		n += o.cantidad if o.tipo_de_caja() != &"" else o.balas
	return n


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
		while faltan > 0 and o.balas > 0:
			o.tiros.pop_back()
			faltan -= 1
	for tipo: StringName in Objeto.BALAS:
		while faltan > 0 and gastar(Objeto.BALAS[tipo].caja):
			faltan -= 1
	return n - faltan


## Deja exactamente `n` de reserva: llena los cargadores y el resto va a la caja.
func poner_balas(n: int) -> void:
	sacar_balas(balas())
	var quedan := n
	for o in todo():
		if o.id == &"cargador":
			o.llenar_de(&"match", mini(Objeto.BALAS_POR_CARGADOR, quedan))
			quedan -= o.balas
	while quedan > 0:
		var caja := Objeto.nuevo(&"caja_balas", mini(quedan, 40))
		quedan -= caja.cantidad
		if not guardar(caja):
			break


## Mete una bala en el cargador. Verdadero si había una suelta y cabía.
func meter_bala(o: Objeto, tipo: StringName) -> bool:
	if o.balas >= Objeto.BALAS_POR_CARGADOR or not gastar(Objeto.BALAS[tipo].caja):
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


func llenar_cargador(o: Objeto, tipo := &"match") -> int:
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


## El cargador con más balas de los que llevas, si trae más que el del rifle.
func mejor_cargador() -> Objeto:
	var mejor: Objeto = null
	for o in todo():
		if o.id == &"cargador" and o.balas > (puesto.balas if mejor == null else mejor.balas):
			mejor = o
	return mejor


## El del rifle queda en el sitio del que entra.
func cambiar_cargador(o: Objeto) -> void:
	var c := contenedor_de(o)
	c.quitar(o)
	puesto.girado = o.girado
	c.poner(puesto, o.celda)
	puesto = o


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
	return true


## Un tiro de un guardia. `de_frente` va de 1 (al pecho) a -1 (a la espalda); de costado no hay placa.
## Devuelve [daño que pasa, texto].
func parar_golpe(dano: float, de_frente: float) -> Array:
	if absf(de_frente) < 0.35:
		return [dano, "Te dieron de costado: ahí no hay placa"]
	var c := frente if de_frente > 0.0 else espalda
	if c.objetos.is_empty():
		return [dano, "Sin %s" % c.nombre.to_lower()]
	var o := c.objetos[0]
	if o.estado <= 0.0:
		return [dano, "%s: está rota, cámbiala" % c.nombre]
	var para: float = dano * (o.dato("protege") as float) * (0.4 + 0.6 * o.estado / 100.0)
	o.estado = maxf(0.0, o.estado - dano * 100.0 / (o.dato("aguanta") as float))
	return [dano - para, "%s: %s" % [c.nombre, "se rompió" if o.estado <= 0.0 else "aguantó, queda al %d %%" % ceili(o.estado)]]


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
