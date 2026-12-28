class_name Inventario
extends RefCounted
## Lo que lleva encima el operador, y lo que quedó tirado en el valle.

const LIMITE := 40.0
## Lo puesto: uniforme, casco, chaleco, rifle, mochila, telémetro y pistolera. No ocupa celdas.
const KILOS_PUESTO := 18.36

var bolsillos := Contenedor.new("Bolsillos", 4, 1)
var chaleco := Contenedor.new("Chaleco Táctico", 5, 2)
var mochila := Contenedor.new("Mochila (35L)", 7, 4)
var bultos: Array[Bulto] = []        ## cosas en el suelo
var rapido := &"agua"                ## lo que está en el acceso rápido


## Algo tirado en el valle: una mochila ajena o lo que soltaste.
class Bulto extends RefCounted:
	var lugar := Vector3.ZERO
	var dentro: Contenedor
	var nodo: Node3D


func _init() -> void:
	for d: Array in [[&"brujula", 1, 0, 0], [&"pila", 2, 1, 0], [&"barrita", 1, 2, 0]]:
		_estrenar(bolsillos, d)
	for d: Array in [[&"cargador", 2, 0, 0], [&"venda", 1, 2, 0], [&"torniquete", 1, 3, 0], [&"linterna", 1, 2, 1]]:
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


func todo() -> Array[Objeto]:
	var lista: Array[Objeto] = []
	for c in propios():
		lista.append_array(c.todo())
	return lista


## `en_rifle`: balas puestas en el rifle, que también pesan.
func kilos(en_rifle := 0) -> float:
	var total := KILOS_PUESTO + en_rifle * Objeto.KILOS_BALA
	for c in propios():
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
	var pendientes: Array[Contenedor] = propios()
	for b in bultos:
		pendientes.append(b.dentro)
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
	for o in todo():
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
		n += o.cantidad if o.id == &"caja_balas" else o.balas
	return n


## Saca hasta `n` balas: primero de los cargadores, que entran de una vez.
func sacar_balas(n: int) -> int:
	var faltan := n
	for con_cargador: bool in [true, false]:
		for o in todo():
			if faltan == 0:
				break
			if con_cargador and o.balas > 0:
				var toma := mini(o.balas, faltan)
				o.balas -= toma
				faltan -= toma
			elif not con_cargador and o.id == &"caja_balas":
				var toma := mini(o.cantidad, faltan)
				o.cantidad -= toma
				faltan -= toma
				if o.cantidad == 0:
					contenedor_de(o).quitar(o)
	return n - faltan


## Deja exactamente `n` de reserva: llena los cargadores y el resto va a la caja.
func poner_balas(n: int) -> void:
	sacar_balas(balas())
	var quedan := n
	for o in todo():
		if o.id == &"cargador":
			o.balas = mini(o.cantidad * Objeto.BALAS_POR_CARGADOR, quedan)
			quedan -= o.balas
	while quedan > 0:
		var caja := Objeto.nuevo(&"caja_balas", mini(quedan, 40))
		quedan -= caja.cantidad
		if not guardar(caja):
			break


func llenar_cargador(o: Objeto) -> int:
	var faltan := o.cantidad * Objeto.BALAS_POR_CARGADOR - o.balas
	var puestas := 0
	for caja in todo():
		if caja.id == &"caja_balas" and faltan > 0:
			var toma := mini(caja.cantidad, faltan)
			caja.cantidad -= toma
			faltan -= toma
			puestas += toma
			if caja.cantidad == 0:
				contenedor_de(caja).quitar(caja)
	o.balas += puestas
	return puestas


## Pasa las balas del cargador a una caja. Si no hay sitio para la caja, no toca nada.
func vaciar_cargador(o: Objeto) -> int:
	var sueltas := Objeto.nuevo(&"caja_balas", o.balas)
	if o.balas == 0:
		return 0
	var n := o.balas
	if guardar(sueltas):
		o.balas = 0
		return n
	# Lo que haya alcanzado a apilarse ya salió del cargador
	o.balas = sueltas.cantidad
	return n - sueltas.cantidad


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


## Una mochila ajena en el valle, con cosas por registrar.
func dejar_mochila(lugar: Vector3) -> Bulto:
	var b := Bulto.new()
	b.lugar = lugar
	b.dentro = Contenedor.new("Mochila abandonada", 4, 4)
	for d: Array in [[&"radio", 1, 0, 0], [&"agua", 1, 1, 0], [&"barrita", 2, 3, 0], [&"venda", 1, 3, 1], [&"abrigo", 1, 0, 2], [&"racion", 1, 2, 2], [&"pila", 1, 3, 2]]:
		_estrenar(b.dentro, d)
	b.dentro.buscado = false
	bultos.append(b)
	return b
