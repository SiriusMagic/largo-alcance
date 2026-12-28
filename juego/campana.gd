class_name Campana
extends RefCounted
## Lo que dura de una salida a otra: depósito, equipo, cuerpo, ropa, presupuesto, reloj y contactos. Se guarda en el teléfono.

const ARCHIVO := "user://campana.dat"
const PRECIO := {&"brujula": 90, &"pila": 25, &"barrita": 12, &"cargador": 220, &"venda": 18, &"torniquete": 45, &"linterna": 110, &"agua": 40, &"racion": 35,
	&"botiquin": 184, &"kit_medico": 620, &"caja_balas": 9, &"caja_trazadora": 12, &"caja_perforante": 26, &"placa_ceramica": 950, &"placa_ligera": 480,
	&"mochila_simple": 260, &"abrigo": 340, &"manta": 75, &"pila_aa": 8, &"casco": 820, &"gorra": 45, &"boonie": 60, &"auricular": 460, &"buff": 30, &"kit_limpieza": 120}
## Las balas se piden de a diez.
const LOTE := {&"caja_balas": 10, &"caja_trazadora": 10, &"caja_perforante": 10}
const NOMBRES_KIT: Array[String] = ["Montaña alta", "Reconocimiento ligero", "Lluvia y viento", "Noche", "Tiro largo", "Reserva"]

var presupuesto := 18500
var minutos := 14 * 60 + 30         ## desde la medianoche del día 1
var deposito := Contenedor.new("Depósito", 8, 50)
var inventario := Inventario.new()
var vida := Supervivencia.new()
var vestuario := Vestuario.new()
var kits: Array = []                ## {nombre, piezas}
var historial: Array = []           ## [minutos, texto, monto]
var favoritos: Array = []           ## ids del catálogo y de contactos
var confianza := {}                 ## contacto -> misiones cumplidas con él
var operacion := &"practica"
var alijo := false                  ## agua y balas esperando en el valle
var lluvia := true
var grados := 18
var canon := 76.0                   ## limpieza del cañón, 0 a 100
var cerrojo := 84.0                 ## lubricación
var supresor := 8.0                 ## desgaste
var informe := {}                   ## el de la última salida, hasta que se lee


func _init() -> void:
	for d: Array in [[&"cargador", 1], [&"cargador", 1], [&"caja_balas", 40], [&"caja_trazadora", 20], [&"caja_perforante", 20], [&"placa_ceramica", 1], [&"placa_ligera", 1],
			[&"kit_limpieza", 2], [&"agua", 2], [&"racion", 2], [&"barrita", 4], [&"venda", 3], [&"torniquete", 1], [&"botiquin", 1], [&"pila", 3], [&"gorra", 1], [&"boonie", 1], [&"abrigo", 1], [&"manta", 1]]:
		deposito.guardar(Objeto.nuevo(d[0], d[1]))
	deposito.ordenar()


# --- Reloj y clima -------------------------------------------------------------

func dia() -> int:
	return minutos / 1440 + 1


func hora() -> float:
	return fposmod(minutos / 60.0, 24.0)


func texto_hora() -> String:
	return "%02d:%02d" % [(minutos / 60) % 24, minutos % 60]


func es_noche() -> bool:
	return hora() < 5.5 or hora() >= 19.5


## Pasa el tiempo. Cada seis horas puede cambiar la lluvia, y la noche es más fría.
func pasar(cuantos: int) -> void:
	var bloque := minutos / 360
	minutos += cuantos
	if minutos / 360 != bloque:
		var azar := RandomNumberGenerator.new()
		azar.seed = 77 + minutos / 360
		azar.randi()
		lluvia = azar.randf() < 0.45
		grados = roundi(13.0 + 6.0 * sin((hora() - 9.0) / 24.0 * TAU) + azar.randf_range(-2.0, 2.0))


func dormir() -> void:
	pasar(8 * 60)
	vida.descanso = 100.0
	vida.piernas = 100.0
	vida.agua = maxf(0.0, vida.agua - 14.0)
	vida.comida = maxf(0.0, vida.comida - 12.0)
	vida.salud = minf(100.0, vida.salud + 25.0)
	vida.torcedura = maxf(0.0, vida.torcedura - 50.0)
	vida.temperatura = 36.5
	vida.pulso = 62.0
	vida.humedad = 0.0
	anotar("Dormiste 8 horas", 0)


func anotar(texto: String, monto: int) -> void:
	historial.push_front([minutos, texto, monto])
	if historial.size() > 60:
		historial.pop_back()


# --- Compras -------------------------------------------------------------------

static func lote(id: StringName) -> int:
	return LOTE.get(id, 1)


func precio(id: StringName) -> int:
	var p: int = PRECIO[id] * lote(id)
	return roundi(p * 0.7) if id == oferta() else p


## Un artículo rebajado que cambia cada día.
func oferta() -> StringName:
	var ids := PRECIO.keys()
	return ids[(dia() * 7 + 3) % ids.size()]


func comprar(id: StringName) -> bool:
	if presupuesto < precio(id):
		return false
	var o := Objeto.nuevo(id, lote(id))
	if id == &"cargador":
		o.tiros.clear()
	if not deposito.guardar(o):
		return false
	presupuesto -= precio(id)
	anotar("Pediste %s%s" % [o.dato("nombre"), " ×%d" % lote(id) if lote(id) > 1 else ""], -precio(id))
	return true


## La mitad de lo que cuesta, según su estado.
static func reembolso(o: Objeto) -> int:
	var n := o.cantidad * (PRECIO.get(o.id, 0) as int) * 0.5 * o.estado / 100.0
	for t in o.tiros:
		n += PRECIO[Objeto.BALAS[t].caja] * 0.5
	return roundi(n)


func devolver(lista: Array[Objeto]) -> int:
	var total := 0
	for o in lista:
		total += reembolso(o)
		anotar("Devolviste %s" % o.nombre(), reembolso(o))
		deposito.quitar(o)
	presupuesto += total
	return total


# --- Paquetes --------------------------------------------------------------------

## Guarda lo que llevas ahora: qué es, cuánto y dónde va.
func guardar_kit(nombre: String) -> void:
	var piezas: Array = []
	var sitios := inventario.propios() + inventario.ranuras()
	for i in sitios.size():
		for o in sitios[i].objetos:
			piezas.append([i, _a_datos(o)])
	kits.append({"nombre": nombre, "piezas": piezas, "ropa": vestuario.puesto.duplicate(), "kilos": roundi(inventario.kilos(5) * 100.0) / 100.0})


func vaciar_equipo() -> void:
	for c: Contenedor in inventario.propios() + inventario.ranuras():
		for o: Objeto in c.objetos.duplicate():
			if deposito.guardar(o):
				c.quitar(o)


## Qué le falta a un paquete con lo que hay en el depósito y lo que llevas. [[id, cuántos]]
func falta(kit: Dictionary) -> Array:
	var hay := {}
	for o: Objeto in deposito.todo() + inventario.todo() + _en_ranuras():
		hay[o.id] = hay.get(o.id, 0) + o.cantidad
	var pide := {}
	for p: Array in kit.piezas:
		pide[p[1].id] = pide.get(p[1].id, 0) + p[1].n
	var lista: Array = []
	for id: StringName in pide:
		if hay.get(id, 0) < pide[id]:
			lista.append([id, pide[id] - hay.get(id, 0)])
	return lista


func _en_ranuras() -> Array[Objeto]:
	var lista: Array[Objeto] = []
	for c in inventario.ranuras():
		lista.append_array(c.objetos)
	return lista


## Vacía el equipo y lo arma como en el paquete, con lo que haya.
func equipar_kit(kit: Dictionary) -> Array:
	var faltan := falta(kit)
	vaciar_equipo()
	var sitios := inventario.propios() + inventario.ranuras()
	for p: Array in kit.piezas:
		var quiere := _de_datos(p[1])
		var a: Contenedor = sitios[p[0]]
		var quedan := quiere.cantidad
		for o: Objeto in deposito.objetos.duplicate():
			if quedan == 0 or o.id != quiere.id:
				continue
			var va := o
			if o.cantidad > quedan:
				va = Objeto.nuevo(o.id, quedan)
				va.estado = o.estado
				o.cantidad -= quedan
			else:
				deposito.quitar(o)
			quedan -= va.cantidad
			va.girado = quiere.girado
			va.plegado = quiere.plegado if va.vacio() else false
			if not a.poner(va, quiere.celda) and not a.guardar(va) and not inventario.guardar(va):
				deposito.guardar(va)
	vestuario.puesto = kit.ropa.duplicate()
	return faltan


# --- Guardar en el teléfono ------------------------------------------------------

static func _a_datos(o: Objeto) -> Dictionary:
	return {"id": o.id, "n": o.cantidad, "e": o.estado, "p": o.plegado, "g": o.girado, "c": o.celda, "t": o.tiros.duplicate(),
		"d": o.dentro.objetos.map(_a_datos) if o.dentro != null else []}


static func _de_datos(d: Dictionary) -> Objeto:
	var o := Objeto.nuevo(d.id, d.n)
	o.estado = d.e
	o.plegado = d.p
	o.girado = d.g
	o.celda = d.c
	o.tiros.assign(d.t)
	if o.dentro != null:
		for hijo: Dictionary in d.d:
			o.dentro.objetos.append(_de_datos(hijo))
	return o


const SUELTOS: Array[String] = ["presupuesto", "minutos", "kits", "historial", "favoritos", "confianza", "operacion", "alijo", "lluvia", "grados", "canon", "cerrojo", "supresor", "informe"]
const CUERPO: Array[String] = ["salud", "descanso", "agua", "comida", "pila", "temperatura", "torcedura", "humedad"]

func a_texto() -> String:
	var d := {"version": 1, "ropa": vestuario.puesto, "rapido": inventario.rapido, "rifle": _a_datos(inventario.puesto), "deposito": deposito.objetos.map(_a_datos)}
	for n in SUELTOS:
		d[n] = get(n)
	d["cuerpo"] = {}
	for n in CUERPO:
		d.cuerpo[n] = vida.get(n)
	d["equipo"] = (inventario.propios() + inventario.ranuras()).map(func(c: Contenedor) -> Array: return c.objetos.map(_a_datos))
	return var_to_str(d)


static func de_texto(texto: String) -> Campana:
	var d: Variant = str_to_var(texto)
	var c := Campana.new()
	if not d is Dictionary or d.get("version") != 1:
		return c
	for n in SUELTOS:
		c.set(n, d[n])
	for n in CUERPO:
		c.vida.set(n, d.cuerpo[n])
	c.vestuario.puesto = d.ropa
	c.inventario.rapido = d.rapido
	c.inventario.puesto = _de_datos(d.rifle)
	c.deposito.objetos.assign(d.deposito.map(_de_datos))
	var sitios := c.inventario.propios() + c.inventario.ranuras()
	for i in sitios.size():
		sitios[i].objetos.assign(d.equipo[i].map(_de_datos))
	return c


func guardar() -> void:
	var f := FileAccess.open(ARCHIVO, FileAccess.WRITE)
	if f != null:
		f.store_string(a_texto())


static func cargar() -> Campana:
	if not FileAccess.file_exists(ARCHIVO):
		return Campana.new()
	return de_texto(FileAccess.get_file_as_string(ARCHIVO))
