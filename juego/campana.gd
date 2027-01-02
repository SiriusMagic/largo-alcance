class_name Campana
extends RefCounted
## Lo que dura de una salida a otra: depósito, equipo, cuerpo, ropa, presupuesto, reloj y contactos. Se guarda en el teléfono.

const ARCHIVO := "user://campana.dat"
const PRECIOS := {&"brujula": 90, &"pila": 25, &"venda": 18, &"torniquete": 45, &"linterna": 110, 
	&"botiquin": 184, &"kit_medico": 620,
	&"mochila_simple": 260, &"abrigo": 340, &"manta": 75, &"pila_aa": 8, &"gorra": 45, &"boonie": 60, &"auricular": 460, &"buff": 30, &"kit_limpieza": 120, &"bengala": 45, &"estuche_optica": 480, &"caja_herramientas": 190}
## Todo lo que se vende y su precio: lo de aquí y lo que trae Armeria.
static var PRECIO := _precios()
const NOMBRES_KIT: Array[String] = ["Montaña alta", "Reconocimiento ligero", "Lluvia y viento", "Noche", "Tiro largo", "Reserva"]

## Para probar la tienda sin límite: al abrir el juego, el dinero sube hasta aquí.
const DINERO_DE_PRUEBA := 999999

var presupuesto := 18500
var minutos := 14 * 60 + 30         ## desde la medianoche del día 1
const FILAS_DE_ENTRADA := 50
const FILAS_TOPE := 150
const FILAS_POR_COMPRA := 10
const PRECIO_FILAS := 25000
var deposito := Contenedor.new("Depósito", 8, FILAS_DE_ENTRADA)
## Cuántas filas tiene el depósito: se compran de diez en diez
var filas_deposito: int:
	get: return deposito.alto
	set(n): deposito.alto = maxi(n, FILAS_DE_ENTRADA)
var inventario := Inventario.new()
var vida := Supervivencia.new()
var vestuario := Vestuario.new()
var kits: Array = []                ## {nombre, piezas}
var territorio := {}                ## el mundo abierto entre una salida y otra: {limpios, tanda}
var historial: Array = []           ## [minutos, texto, monto]
var favoritos: Array = []           ## ids del catálogo y de contactos
var vitrina: Array = []             ## la segunda estrella: lo que aparece en personalización
var confianza := {}                 ## contacto -> misiones cumplidas con él
var operacion := &"practica"
var alijo := false                  ## agua y balas esperando en el valle
var lluvia := true
var grados := 18
## Cómo está el rifle que llevas puesto. Cada arma guarda lo suyo
var canon: float:
	get: return inventario.puesto.canon
	set(v): inventario.puesto.canon = v
var cerrojo: float:
	get: return inventario.puesto.cerrojo
	set(v): inventario.puesto.cerrojo = v
var supresor: float:
	get: return inventario.puesto.supresor
	set(v): inventario.puesto.supresor = v
var escuadra: Array[StringName] = [&"observador", &"operador_radio", &"medico_campo"]   ## los que van contigo
var se_quedan: Array[StringName] = []          ## los que no van cuando pueden ir todos
var escuadra_antes: Array[StringName] = []      ## los que iban antes de marcar Lobo solitario
var personaje := &"francotirador"   ## con quién juegas; los otros van contigo
var cuentas := {}                   ## todo lo hecho desde el principio, para las misiones
var misiones := {}                  ## por categoría: turno, desde dónde se cuenta y cuáles se cobraron
var anterior := {}                  ## con qué saliste la última vez: un paquete sin nombre
var auto_equipar := false           ## volver a equiparlo solo al regresar
var movidas := 0                    ## al cargar: cuántas cosas pasaron al depósito porque cambiaron las medidas
var informe := {}                   ## el de la última salida, hasta que se lee


const NUEVO_13: Array = [[&"clip_termico", 1], [&"clip_verde", 1], [&"clip_blanco", 1], [&"visor_mano", 1], [&"visor_mano_blanco", 1], [&"laser_rojo", 1], [&"laser_ir", 1]]

const NUEVO_17: Array = [[&"bengala", 3]]
const NUEVO_41: Array = [[&"dron_chico", 1]]
const NUEVO_39: Array = [[&"saco_terrero", 40], [&"saco_terrero", 40]]

func _init() -> void:
	deposito.amontona = true
	canon = 76.0
	cerrojo = 84.0
	supresor = 8.0
	for d: Array in [[&"cargador", 1], [&"cargador", 1], [&"caja_balas", 40], [&"caja_trazadora", 20], [&"caja_perforante", 20], [&"placa_ceramica", 1], [&"placa_ligera", 1],
			[&"kit_limpieza", 2], [&"agua", 2], [&"racion", 2], [&"barrita", 4], [&"venda", 3], [&"torniquete", 1], [&"botiquin", 1], [&"pila", 3], [&"gorra", 1], [&"boonie", 1], [&"abrigo", 1], [&"manta", 1],
			[&"carabina", 1], [&"cargador_carabina", 1], [&"cargador_carabina", 1], [&"caja_carabina", 40], [&"caja_pistola", 24], [&"colchoneta", 1], [&"desinfectante", 1], [&"botella", 2], [&"botella", 2], [&"botella_vacia", 2], [&"purificador", 1], [&"snack", 4], [&"lata", 2], [&"granada", 2]] + NUEVO_13 + NUEVO_17 + NUEVO_39 + NUEVO_41:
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


## Hasta dónde recupera dormir, según en qué duermas.
func reposo() -> float:
	var mejor := 72.0
	for o: Objeto in deposito.todo() + inventario.todo():
		mejor = maxf(mejor, o.dato("reposo", 0))
	return mejor


## Sin saco no se duerme.
func tiene_saco() -> bool:
	return (deposito.todo() + inventario.todo()).any(func(o: Objeto) -> bool: return o.id == &"saco")


func dormir() -> void:
	pasar(8 * 60)
	vida.piernas = 100.0
	vida.agua = maxf(0.0, vida.agua - 14.0)
	vida.comida = maxf(0.0, vida.comida - 12.0)
	vida.descanso = maxf(vida.descanso, reposo())
	vida.sangra.clear()
	vida.salud = minf(100.0, vida.salud + 25.0 * (1.0 - vida.sucia / 100.0))
	if vida.sucia > 0.0:
		vida.sucia = minf(100.0, vida.sucia + 20.0)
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

static func _precios() -> Dictionary:
	var p := PRECIOS.duplicate()
	for id: StringName in Objeto.CATALOGO:
		if Objeto.CATALOGO[id].has("precio"):
			p[id] = Objeto.CATALOGO[id].precio
	return p


static func lote(id: StringName) -> int:
	return Objeto.CATALOGO[id].get("lote", 1)


func precio(id: StringName) -> int:
	var p := roundi(PRECIO[id] * lote(id))      # las balas cuestan centavos: el precio es por el lote
	return roundi(p * (0.7 if id == oferta() else 1.0) * (0.9 if personaje == &"intendente" else 1.0))      # Inés consigue mejor precio


## Un artículo rebajado que cambia cada día.
func oferta() -> StringName:
	var ids := PRECIO.keys()
	return ids[(dia() * 7 + 3) % ids.size()]


## Lo que protege se vende también usado: [id, nombre, estado, parte del precio].
const CONDICIONES: Array = [[&"nuevo", "Nuevo", 100.0, 1.0], [&"seminuevo", "Seminuevo", 78.0, 0.70], [&"gastado", "Gastado", 48.0, 0.40]]

static func con_condicion(id: StringName) -> bool:
	return Objeto.CATALOGO[id].has("aguanta")


static func condicion_de(estado: float) -> String:
	return "Nuevo" if estado >= 90.0 else ("Seminuevo" if estado >= 60.0 else "Gastado")


func precio_de(id: StringName, condicion := &"nuevo") -> int:
	for k: Array in CONDICIONES:
		if k[0] == condicion and con_condicion(id):
			return roundi(precio(id) * (k[3] as float))
	return precio(id)


func comprar(id: StringName, condicion := &"nuevo") -> bool:
	var cuesta := precio_de(id, condicion)
	if presupuesto < cuesta:
		return false
	var o := Objeto.nuevo(id, lote(id))
	if con_condicion(id):
		for k: Array in CONDICIONES:
			if k[0] == condicion:
				o.estado = k[2]
	# Las armas traen su cargador lleno; los cargadores sueltos vienen vacíos
	if o.caben() > 0 and not o.es_arma():
		o.tiros.clear()
	if not deposito.guardar(o):
		return false
	presupuesto -= cuesta
	anotar("Pediste %s%s" % [o.dato("nombre"), " ×%d" % lote(id) if lote(id) > 1 else ""], -cuesta)
	return true


## Diez filas más de depósito, hasta el tope.
func comprar_filas() -> bool:
	if presupuesto < PRECIO_FILAS or filas_deposito >= FILAS_TOPE:
		return false
	presupuesto -= PRECIO_FILAS
	filas_deposito += FILAS_POR_COMPRA
	anotar("Ampliaste el depósito a %d filas" % filas_deposito, -PRECIO_FILAS)
	return true


## Ropa, patrones y acabados: se compran una vez y quedan en tu ropero.
func comprar_ropa(id: StringName) -> bool:
	if vestuario.es_mia(id):
		return true
	if presupuesto < Vestuario.precio(id):
		return false
	presupuesto -= Vestuario.precio(id)
	vestuario.mias.append(id)
	anotar("Compraste %s" % Vestuario.nombre_de(id), -Vestuario.precio(id))
	return true


## La mitad de lo que cuesta, según su estado.
static func reembolso(o: Objeto) -> int:
	var n := o.cantidad * (PRECIO.get(o.id, 0) as float) * 0.5 * o.estado / 100.0
	for que in o.piezas():
		n += PRECIO[que] * 0.5
	for t in o.tiros:
		n += PRECIO[Objeto.BALAS[t].caja] * 0.5
	if o.dentro != null:
		for hijo in o.dentro.objetos:
			n += reembolso(hijo)
	return roundi(n)


## Vende `n` de una pila del depósito, o todo. Devuelve cuánto te dan.
func vender(o: Objeto, n := -1) -> int:
	var va := o if n < 0 or n >= o.cantidad else o.partir(n)
	var da := reembolso(va)
	if va == o:
		deposito.quitar(o)
	presupuesto += da
	anotar("Vendiste %s%s" % [va.nombre(), " ×%d" % va.cantidad if va.cantidad > 1 else ""], da)
	return da


func devolver(lista: Array[Objeto]) -> int:
	var total := 0
	for o in lista:
		total += reembolso(o)
		anotar("Devolviste %s" % o.nombre(), reembolso(o))
		deposito.quitar(o)
	presupuesto += total
	return total


# --- Paquetes --------------------------------------------------------------------

## Guarda lo que llevas ahora: qué es, cuánto y dónde va. La caja fuerte y el llavero se quedan como están.
func guardar_kit(nombre: String) -> void:
	kits.append(hacer_kit(nombre))


func hacer_kit(nombre: String) -> Dictionary:
	var piezas: Array = []
	var sitios := inventario.propios() + inventario.ranuras()
	for i in sitios.size():
		for o in sitios[i].objetos:
			piezas.append([i, _a_datos(o)])
	return {"nombre": nombre, "piezas": piezas, "ropa": vestuario.puesto.duplicate(), "kilos": roundi(inventario.kilos() * 100.0) / 100.0}


## Lo que vale en la tienda, por la cantidad que hay.
static func valor(o: Objeto) -> float:
	return (PRECIO.get(o.id, 0) as float) * o.cantidad


## Cambia con quién juegas. El de antes pasa a la escuadra, y el nuevo deja su puesto en ella.
## Si alguien está en la salida: porque juegas con él o porque va contigo.
func viene(quien: StringName) -> bool:
	return quien == personaje or quien in grupo()


## En Protector caben todos: van los doce que no eres tú, menos los que mandaste quedarse.
func van_todos() -> bool:
	return operacion == &"protector"


## Los que salen contigo de verdad en el encargo elegido. De lobo solitario, nadie.
func grupo() -> Array[StringName]:
	var lista: Array[StringName] = []
	if escuadra.is_empty():
		return lista
	for r in Escuadra.ROLES:
		if r != personaje and (not r in se_quedan if van_todos() else r in escuadra):
			lista.append(r)
	return lista


func elegir_personaje(cual: StringName) -> void:
	if cual == personaje:
		return
	var iba := cual in escuadra
	escuadra.erase(cual)
	# Solo cambian de sitio: si el nuevo iba contigo, el de antes ocupa su lugar
	if iba and not personaje in escuadra:
		escuadra.append(personaje)
	personaje = cual


## Todo al depósito: primero junta lo que ya hay, para no abrir casillas de más. Devuelve cuántas cosas no cupieron,
## que se quedan donde estaban.
func vaciar_equipo() -> int:
	deposito.juntar()
	var quedan := 0
	for c: Contenedor in inventario.propios() + inventario.ranuras():

		if c in [inventario.torso, inventario.espaldar] and not (inventario.chaleco if c == inventario.torso else inventario.mochila).objetos.is_empty():
			quedan += c.objetos.size()     # lo que lleva dentro no cupo: no se quita
			continue
		var suyos := c.objetos.duplicate()
		suyos.sort_custom(Contenedor._mas_grande)
		for o: Objeto in suyos:
			if deposito.guardar(o):
				c.quitar(o)
			else:
				quedan += 1
	inventario.ajustar_chaleco()
	return quedan


## Qué le falta a un paquete con lo que hay en el depósito y lo que llevas. [[id, cuántos]]
func falta(kit: Dictionary) -> Array:
	var suyas: Array = kit.piezas.map(func(p: Array) -> StringName: return p[1].id)
	var hay := {}
	for o: Objeto in deposito.todo() + _encima():
		hay[o.id] = hay.get(o.id, 0) + o.cantidad
		# Las que están dentro de un arma o un cargador del paquete también cuentan
		for t in o.tiros if o.id in suyas else [] as Array[StringName]:
			hay[Objeto.BALAS[t].caja] = hay.get(Objeto.BALAS[t].caja, 0) + 1
		# y lo que un arma del paquete ya tiene montado: su cargador, la mira, el bípode. Lo de otra arma no se le quita
		for id: StringName in _montado_en(_a_datos(o)) if o.es_arma() and o.id in suyas else []:
			hay[id] = hay.get(id, 0) + 1
	var pide := {}
	for p: Array in kit.piezas:
		pide[p[1].id] = pide.get(p[1].id, 0) + p[1].n
		for t: StringName in p[1].t:
			pide[Objeto.BALAS[t].caja] = pide.get(Objeto.BALAS[t].caja, 0) + 1
		for id: StringName in _montado_en(p[1]):
			pide[id] = pide.get(id, 0) + 1
	var lista: Array = []
	for id: StringName in pide:
		if hay.get(id, 0) < pide[id]:
			lista.append([id, pide[id] - hay.get(id, 0)])
	return lista


## Lo que esa arma del paquete lleva montado y se compra aparte.
static func _montado_en(d: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	if not Armeria.ARMAS.has(d.id):
		return lista
	for id: StringName in [d.get("m", &"")] + (d.get("x", []) as Array):
		if id != &"" and PRECIO.has(id):
			lista.append(id)
	return lista


## Le pone a un arma el cargador y las piezas que tenía en el paquete, si están en el depósito.
func _montar_como(a: Objeto, quiere: Objeto) -> void:
	if quiere.montado != &"" and a.montado != quiere.montado:
		var o := _suelto(quiere.montado)
		if o != null:
			inventario.montar(a, o)
	for k in [&"montura", &"mira", &"bipode", &"boca"]:
		var id: StringName = quiere.get(k)
		if id == &"" or a.get(k) == id:
			continue
		var o := _suelto(id)
		if o == null:
			continue
		deposito.quitar(o)
		if a.get(k) != &"":
			deposito.guardar(Objeto.nuevo(a.get(k)))
		a.set(k, id)


func _suelto(id: StringName) -> Objeto:
	for o: Objeto in deposito.objetos:
		if o.id == id:
			return o
	return null


func _encima() -> Array[Objeto]:
	var lista: Array[Objeto] = []
	for c: Contenedor in inventario.propios() + inventario.ranuras():
		lista.append_array(c.todo())
	return lista


## Vacía el equipo y lo arma como en el paquete, con lo que haya.
func equipar_kit(kit: Dictionary) -> Array:
	var faltan := falta(kit)
	vaciar_equipo()
	# Primero el chaleco y la mochila, que dicen cuántas celdas hay
	for p: Array in kit.piezas:
		for a: Contenedor in [inventario.torso, inventario.espaldar]:
			if a.es_para(Objeto.CATALOGO[p[1].id].get("ranura")):
				for o: Objeto in deposito.objetos.duplicate():
					if o.id == p[1].id and a.objetos.is_empty() and o.vacio():
						deposito.quitar(o)
						a.poner(o, Vector2i.ZERO)
	inventario.ajustar_chaleco()
	var sitios := inventario.propios() + inventario.ranuras()
	for p: Array in kit.piezas:
		var quiere := _de_datos(p[1])
		var a: Contenedor = sitios[p[0]]
		if a == inventario.torso or a == inventario.espaldar:
			continue
		var quedan := quiere.cantidad
		var hay := deposito.objetos.duplicate()
		if quiere.es_arma():
			# De dos armas iguales, la que tenga lo mismo montado y la misma pintura
			var parecido := func(o: Objeto) -> int: return 0 if o.id != quiere.id else (4 if o.acabado == quiere.acabado else 0) + (2 if o.mira == quiere.mira else 0) + (1 if o.montado == quiere.montado else 0) + (1 if o.boca == quiere.boca else 0)
			hay.sort_custom(func(p1: Objeto, p2: Objeto) -> bool: return parecido.call(p1) > parecido.call(p2))
		for o: Objeto in hay:
			if quedan == 0 or o.id != quiere.id:
				continue
			var va := o
			if o.cantidad > quedan:
				va = o.partir(quedan)
			else:
				deposito.quitar(o)
			quedan -= va.cantidad
			va.girado = quiere.girado
			va.plegado = quiere.plegado if va.vacio() else false
			if va.es_arma():
				_montar_como(va, quiere)
			if not a.poner(va, quiere.celda) and not a.guardar(va) and not inventario.guardar(va):
				deposito.guardar(va)
	vestuario.puesto = Vestuario.DE_SERIE.merged(kit.ropa, true)
	# Con las armas listas para salir
	var era := inventario.almacen
	inventario.almacen = deposito
	Dotacion.cargar_lo_puesto(inventario)
	inventario.almacen = era
	return faltan


# --- Guardar en el teléfono ------------------------------------------------------

static func _a_datos(o: Objeto) -> Dictionary:
	return {"id": o.id, "n": o.cantidad, "e": o.estado, "p": o.plegado, "g": o.girado, "c": o.celda, "t": o.tiros.duplicate(), "m": o.montado, "a": o.auto, "k": o.acabado, "s": [o.canon, o.cerrojo, o.supresor], "x": [o.mira, o.montura, o.bipode, o.boca],
		"v": [o.camo, o.amuleto, o.reticula, o.calcos.duplicate(), o.largo] if o.es_arma() else [],
		"d": o.dentro.objetos.map(_a_datos) if o.dentro != null else []}


static func _de_datos(d: Dictionary) -> Objeto:
	var o := Objeto.nuevo(d.id, d.n)
	o.estado = d.e
	o.plegado = d.p
	o.girado = d.g
	o.celda = d.c
	o.tiros.assign(d.t)
	o.montado = d.get("m", o.montado)
	o.auto = d.get("a", false)
	o.acabado = d.get("k", &"")
	var v: Array = d.get("v", [])
	if v.size() == 5:
		o.camo = v[0]
		o.amuleto = v[1]
		o.reticula = v[2]
		o.calcos.assign(v[3])
		o.largo = v[4]
	if d.has("s"):
		o.canon = d.s[0]
		o.cerrojo = d.s[1]
		o.supresor = d.s[2]
	if d.has("x"):
		for k in Objeto.PIEZAS.size():
			o.set(Objeto.PIEZAS[k], d.x[k])
	else:
		o.completar()                        # hasta la 0.14.0 el rifle traía todo: lo conserva
	if o.dentro != null:
		for hijo: Dictionary in d.d:
			o.dentro.objetos.append(_de_datos(hijo))
	return o


var elegidos := {}                ## rueda -> lo que hace su toque corto
var dificultad := 1               ## 0 fácil, 1 media, 2 difícil, 3 Ranger: ver Dificultad
var cuaderno := {}                ## el historial de operaciones: ver Cuaderno
var insignias: Array = []         ## las que ganaste: solo se lucen, no dan nada
var entrada := &"helicoptero"     ## cómo llegas a Territorio abierto: helicoptero, paracaidas o ardilla
var vio_dron := false              ## ya miró una vez por su cámara: no hace falta avisarle
var temor := false                ## dejaste ir al último: en la próxima misión patrullan nerviosos
var estreno := 41                 ## la versión con la que se guardó por última vez
const SUELTOS: Array[String] = ["presupuesto", "minutos", "kits", "historial", "favoritos", "vitrina", "confianza", "operacion", "alijo", "lluvia", "grados", "informe", "escuadra", "personaje", "cuentas", "misiones", "anterior", "auto_equipar", "filas_deposito", "elegidos", "cuaderno", "dificultad", "escuadra_antes", "estreno", "insignias", "temor", "se_quedan", "vio_dron", "territorio", "entrada"]
const CUERPO: Array[String] = ["zonas", "sangra", "descanso", "agua", "comida", "pila", "pila_radio", "pila_gafas", "temperatura", "torcedura", "humedad", "sucia"]

## `con_la_del_suelo`: la mochila que dejaste en la misión va con la partida, para que nunca falte.
func a_texto(con_la_del_suelo := true) -> String:
	var d := {"version": 1, "ropa": vestuario.puesto, "mias": vestuario.mias, "rapido": inventario.rapido, "deposito": deposito.objetos.map(_a_datos)}
	for n in SUELTOS:
		d[n] = get(n)
	d["cuerpo"] = {}
	for n in CUERPO:
		d.cuerpo[n] = vida.get(n)
	d["equipo"] = inventario.sitios().map(func(c: Contenedor) -> Array: return c.objetos.map(_a_datos))
	if con_la_del_suelo and inventario.fuera != null:
		d["fuera"] = inventario.mochila_a_datos()
	return var_to_str(d)


static func de_texto(texto: String) -> Campana:
	var d: Variant = str_to_var(texto)
	var c := Campana.new()
	if not d is Dictionary or d.get("version") != 1:
		return c
	for n in SUELTOS:
		c.set(n, d.get(n, c.get(n)))      # lo que una partida vieja no traía queda como nuevo
	c.operacion = Operaciones.de_ahora(c.operacion)
	for n in CUERPO:
		c.vida.set(n, d.cuerpo.get(n, c.vida.get(n)))
	if d.cuerpo.has("salud"):           # partidas de antes de las zonas
		c.vida.salud = d.cuerpo.salud
	c.vestuario.puesto = Vestuario.DE_SERIE.merged(d.ropa, true)
	c.vestuario.mias = d.get("mias", Vestuario.DE_ENTRADA + Vestuario.DE_ANTES.filter(func(id: StringName) -> bool: return not id in Vestuario.DE_ENTRADA))
	for id in Vestuario.DE_ENTRADA_17:
		if not id in c.vestuario.mias:
			c.vestuario.mias.append(id)
	c.inventario.rapido = d.rapido
	c.deposito.objetos.assign(d.deposito.map(_de_datos))
	var sitios := c.inventario.sitios()
	for i in mini(sitios.size(), d.equipo.size()):
		sitios[i].objetos.assign(d.equipo[i].map(_de_datos))
	if d.has("canon"):                       # antes la limpieza era una sola, la del rifle puesto
		c.canon = d.canon
		c.cerrojo = d.cerrojo
		c.supresor = d.supresor
	if not d.has("mias"):                    # antes el acabado era uno solo, el del rifle puesto
		c.inventario.puesto.acabado = c.vestuario.puesto[&"arma"]
	c.movidas = c.inventario.reacomodar(c.deposito)      # lo que ya no quepa va al depósito, nunca se pierde
	if c.inventario.mochila_de_datos(d.get("fuera", {})) != null:
		c.inventario.recuperar_mochila(c.deposito)
	# Lo que ya estaba roto en una partida vieja desaparece, sin perder lo que llevaba dentro
	for o: Objeto in c.deposito.objetos.duplicate():
		if o.dato("aguanta") != null and o.estado <= 0.0:
			c.deposito.quitar(o)
	c.inventario.almacen = c.deposito
	c.inventario.quitar_rotas([] as Array[Objeto])
	c.inventario.almacen = null
	if not d.has("personaje"):               # lo que estrena la 0.13.0 también llega a las partidas de antes
		for n: Array in NUEVO_13:
			c.deposito.guardar(Objeto.nuevo(n[0], n[1]))
	if not d.has("filas_deposito"):          # y lo de la 0.17.0
		for n: Array in NUEVO_17:
			c.deposito.guardar(Objeto.nuevo(n[0], n[1]))
	if not d.has("estreno"):                 # la 0.18.0: la pañoleta y las gafas del retrato nuevo, sin pisar lo que elegiste
		for par: Array in [[&"bufanda", &"sin_bufanda", &"bufanda_verde"], [&"accesorio", &"sin_accesorio", &"gafas_claras"]]:
			if c.vestuario.puesto[par[0]] == par[1]:
				c.vestuario.puesto[par[0]] = par[2]
	if int(d.get("estreno", 0)) < 39:         # la 0.39.0: dos atados de sacos terreros para estrenarlos
		for n: Array in NUEVO_39:
			c.deposito.guardar(Objeto.nuevo(n[0], n[1]))
	if (d.get("estreno", 0) as int) < 41:      # la 0.41.0: el dron pequeño, a la mochila si cabe
		for n: Array in NUEVO_41:
			var o := Objeto.nuevo(n[0], n[1])
			if not c.inventario.guardar(o):
				c.deposito.guardar(o)
	c.estreno = 41
	return c


const ANTERIOR := "user://campana.ant"     ## cómo estaba al abrir el juego: por si la de ahora se daña
static var _con_respaldo := false

## Se escribe entera aparte y luego se cambia por la buena: si el teléfono se apaga a la mitad, queda la de antes y no media partida.
func guardar() -> void:
	var nueva := ARCHIVO + ".nueva"
	var f := FileAccess.open(nueva, FileAccess.WRITE)
	if f == null:
		return
	var bien := f.store_string(a_texto())
	f.flush()
	bien = bien and f.get_error() == OK
	f.close()
	if not bien:
		return                            # sin espacio en el teléfono: se queda la que había
	if not _con_respaldo and FileAccess.file_exists(ARCHIVO):
		_con_respaldo = true
		DirAccess.copy_absolute(ARCHIVO, ANTERIOR)
	DirAccess.rename_absolute(nueva, ARCHIVO)


## Si ese texto es una partida completa.
static func sirve(texto: String) -> bool:
	if not texto.strip_edges().ends_with("}"):
		return false
	var d: Variant = str_to_var(texto)
	return d is Dictionary and d.get("version") == 1 and d.get("cuerpo") is Dictionary and d.get("ropa") is Dictionary and d.get("deposito") is Array and d.get("equipo") is Array


## La partida guardada. Si está dañada, la de la vez anterior; la dañada queda aparte y nunca se pierde.
static func leer_guardada() -> Campana:
	if not FileAccess.file_exists(ARCHIVO):
		return Campana.new()
	var texto := FileAccess.get_file_as_string(ARCHIVO)
	if sirve(texto):
		return de_texto(texto)
	DirAccess.copy_absolute(ARCHIVO, "user://campana-danada-%d.dat" % int(Time.get_unix_time_from_system()))
	_con_respaldo = true                 # la dañada no pisa a la buena
	texto = FileAccess.get_file_as_string(ANTERIOR) if FileAccess.file_exists(ANTERIOR) else ""
	return de_texto(texto) if sirve(texto) else Campana.new()


static func cargar() -> Campana:
	var c := leer_guardada()
	c.presupuesto = maxi(c.presupuesto, DINERO_DE_PRUEBA)
	return c
