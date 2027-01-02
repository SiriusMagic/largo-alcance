class_name Objeto
extends RefCounted
## Una cosa de la mochila. Todas comparten la misma estructura: lo fijo está en CATALOGO y lo que cambia, aquí.

## w y h en celdas. `max` es lo que cabe apilado. `plegado` y `rejilla` solo si se pliega o si guarda cosas.
const PROPIOS := {
	&"brujula": {"nombre": "Brújula", "categoria": &"tactico", "kilos": 0.08, "w": 1, "h": 1, "max": 1},
	&"pila": {"nombre": "Pilas telémetro", "categoria": &"tactico", "kilos": 0.05, "w": 1, "h": 1, "max": 4, "hace": "Telémetro al 100 %"},
	&"venda": {"nombre": "Venda táctica", "categoria": &"medicina", "grupo": &"lesiones", "kilos": 0.05, "w": 1, "h": 1, "max": 4, "hace": "+30 en una zona, corta el sangrado leve y venda torceduras", "tarda": 3.0},
	&"torniquete": {"nombre": "Torniquete", "categoria": &"medicina", "grupo": &"lesiones", "kilos": 0.08, "w": 1, "h": 1, "max": 2, "hace": "Detiene una hemorragia grave de brazo o pierna", "tarda": 3.0},
	&"linterna": {"nombre": "Linterna táctica", "categoria": &"tactico", "kilos": 0.18, "w": 1, "h": 1, "max": 1},
	&"botiquin": {"nombre": "Botiquín IFAK", "categoria": &"medicina", "grupo": &"kits", "kilos": 0.30, "w": 2, "h": 2, "max": 3, "hace": "75 puntos a 30 por segundo, y corta el sangrado", "usos": true, "tarda": 3.2, "cura": 30.0},
	&"kit_medico": {"nombre": "Kit médico estuche", "categoria": &"medicina", "grupo": &"kits", "kilos": 1.20, "w": 2, "h": 2, "max": 1, "hace": "Vida completa a 60 por segundo, y quita lo demás", "tarda": 6.0, "cura": 60.0},
	&"mochila_simple": {"nombre": "Mochila simple", "categoria": &"mochila", "kilos": 0.85, "w": 2, "h": 3, "max": 1, "plegado": Vector2i(3, 1), "rejilla": Vector2i(4, 4), "litros": 20},
	&"mochila_verde": {"nombre": "Mochila abandonada", "categoria": &"mochila", "kilos": 0.95, "w": 2, "h": 3, "max": 1, "plegado": Vector2i(3, 1), "rejilla": Vector2i(4, 4), "litros": 20},
	&"abrigo": {"nombre": "Abrigo enrollable", "categoria": &"chaleco", "kilos": 1.10, "w": 2, "h": 2, "max": 1, "plegado": Vector2i(2, 1), "hace": "Abriga 10 minutos"},
	&"manta": {"nombre": "Manta de abrigo", "categoria": &"tactico", "kilos": 0.35, "w": 2, "h": 1, "max": 1, "hace": "Te quita el frío"},
	&"pila_aa": {"nombre": "Pilas AA", "categoria": &"tactico", "kilos": 0.025, "w": 1, "h": 1, "max": 4, "hace": "Radio o gafas nocturnas al 100 %"},
	&"libreta": {"nombre": "Libreta de tiro DOPE", "categoria": &"tactico", "kilos": 0.12, "w": 1, "h": 1, "max": 1},
	&"kit_limpieza": {"nombre": "Kit de limpieza", "categoria": &"tactico", "kilos": 0.35, "w": 2, "h": 1, "max": 1},
	&"gorra": {"nombre": "Gorra mate", "categoria": &"chaleco", "kilos": 0.10, "w": 2, "h": 2, "max": 1, "ranura": &"cabeza", "hace_ver": "Pesa poco, no protege"},
	&"boonie": {"nombre": "Sombrero de ala", "categoria": &"chaleco", "kilos": 0.14, "w": 2, "h": 2, "max": 1, "ranura": &"cabeza", "hace_ver": "Rompe la silueta: te ven menos"},
	&"auricular": {"nombre": "Auricular táctico", "categoria": &"chaleco", "kilos": 0.35, "w": 2, "h": 2, "max": 1, "ranura": &"oidos", "oye": 45.0, "aisla": 0.35, "hace_ver": "Oyes pasos a 45 m"},
	&"buff": {"nombre": "Buff de cuello", "categoria": &"chaleco", "kilos": 0.08, "w": 1, "h": 1, "max": 1, "ranura": &"cara", "hace_ver": "Tapa la cara y abriga"},
	&"llave_bodega": {"nombre": "Llave de la bodega", "categoria": &"tactico", "kilos": 0.03, "w": 1, "h": 1, "max": 1, "abre": "la bodega", "hace_ver": "Abre sin ruido la casa que hace de bodega"},
	&"llave_cuartel": {"nombre": "Llave del cuartel", "categoria": &"tactico", "kilos": 0.03, "w": 1, "h": 1, "max": 1, "abre": "el cuartel", "hace_ver": "Abre sin ruido la casa que hace de cuartel"},
	&"llave_taller": {"nombre": "Llave del taller", "categoria": &"tactico", "kilos": 0.03, "w": 1, "h": 1, "max": 1, "abre": "el taller", "hace_ver": "Abre sin ruido la casa que hace de taller"},
	&"bengala": {"nombre": "Bengala de mano", "categoria": &"tactico", "kilos": 0.22, "w": 1, "h": 1, "max": 3, "hace_ver": "Alumbra 130 m a la redonda por 26 s y muestra a los que estén debajo"},
	&"estuche_optica": {"nombre": "Estuche de ópticas", "categoria": &"tactico", "kilos": 0.90, "w": 2, "h": 2, "max": 1, "rejilla": Vector2i(8, 6), "solo": "optica", "cosas": 12, "hace_ver": "Guarda hasta 12 telémetros y miras en 2×2 celdas"},
	&"caja_herramientas": {"nombre": "Caja de herramientas", "categoria": &"tactico", "kilos": 1.40, "w": 2, "h": 2, "max": 1, "rejilla": Vector2i(6, 4), "solo": "herramienta", "hace_ver": "Guarda kits de limpieza, pilas y baterías en 2×2 celdas"},
	&"radio": {"nombre": "Radio", "categoria": &"tactico", "kilos": 0.60, "w": 1, "h": 2, "max": 1},
}
## Lo de arriba más todo lo de Armeria.
static var CATALOGO: Dictionary = _juntar()
const BALAS := Armeria.BALAS

const NOMBRE_CATEGORIA := {&"arma": "Arma", &"municion": "Munición", &"chaleco": "Ropa y chaleco", &"mochila": "Mochila", &"comida": "Comida y agua", &"medicina": "Medicina", &"tactico": "Equipo táctico"}
## Al ordenar: armas, munición, ropa, mochilas, comida, medicinas y equipo.
const PRIORIDAD: Array[StringName] = [&"arma", &"municion", &"chaleco", &"mochila", &"comida", &"medicina", &"tactico"]

## Lo que se guarda en la caja de herramientas.
const EN_LA_CAJA: Array[StringName] = [&"kit_limpieza", &"pila", &"pila_aa", &"bateria_externa", &"bateria_chica", &"linterna", &"bengala"]

static func _juntar() -> Dictionary:
	var c := Armeria.catalogo()
	c.merge(PROPIOS)
	return c


var id: StringName
var cantidad := 1
var tiros: Array[StringName] = []  ## solo cargadores: las balas en orden. La última que entró sale primero
var balas: int:
	get:
		return tiros.size()
var estado := 100.0               ## 0 a 100
var plegado := false
var hallado := false              ## lo recogió en esta salida: se pierde si no vuelve
var mirado := false               ## ya lo tocaste: deja de decir NUEVO
var girado := false
var montado := &""                ## solo armas: el cargador que tiene puesto, si no es el de fábrica
var auto := false                 ## solo armas con selector: en ráfaga
var acabado := &""                ## solo armas: cómo está pintada
## Solo armas favoritas, ver Apariencia: camuflaje, dije, "forma:color" de la retícula, cuatro calcomanías y largo del cañón (-1, 0, 1)
var camo := &""
var amuleto := &""
var reticula := &""
var calcos: Array[StringName] = [&"", &"", &"", &""]
var largo := 0
var canon := 100.0                ## solo armas: limpieza del cañón, 0 a 100
var cerrojo := 100.0              ## solo armas: lubricación
var supresor := 0.0               ## solo armas: desgaste del silenciador
## Lo que tiene montado, cada cosa comprada aparte. La mira vale para cualquier arma de fuego: vacía es la de fábrica, o ninguna en un
## rifle de precisión (ver Miras). Lo demás, solo en los rifles de precisión
var mira := &""
var montura := &""
var bipode := &""
var boca := &""                   ## el supresor
const PIEZAS: Array[StringName] = [&"mira", &"montura", &"bipode", &"boca"]
var dentro: Contenedor            ## solo si guarda cosas
var celda := Vector2i.ZERO        ## dónde está en su contenedor


static func nuevo(cual: StringName, cuantos := 1) -> Objeto:
	var o := Objeto.new()
	o.id = cual
	o.cantidad = cuantos
	if cual == &"rifle_50_auto":
		o.montado = &"cargador_50g"
	if o.caben() > 0:
		o.cantidad = 1
		o.llenar_de(o.acepta()[0])
	# Lo que guarda cosas: las mochilas y chalecos también, mientras no estén puestos
	var r: Vector2i = CATALOGO[cual].get("rejilla", CATALOGO[cual].get("bolsas", Vector2i.ZERO))
	if r != Vector2i.ZERO:
		o.dentro = Contenedor.new(CATALOGO[cual].nombre, r.x, r.y)
		o.dentro.interior = true
		o.dentro.bloques = Armeria.BOLSAS.get(cual, [])
		o.dentro.solo = CATALOGO[cual].get("solo", "")
		o.dentro.maximo = CATALOGO[cual].get("cosas", 0)
	return o


## Si una es igual a otra: ni balas, ni desgaste, ni carga, ni usos, ni cosas dentro. Eso es lo que se amontona en el depósito.
func sin_estado() -> bool:
	return caben() == 0 and dentro == null and not es_arma() and tipo_de_caja() == &"" and dato("aguanta") == null and dato("protege") == null \
		and dato("wh") == null and dato("usos") == null and id != &"purificador" and estado >= 100.0


## Saca `n` de la pila y las devuelve aparte.
func partir(n: int) -> Objeto:
	var o := Objeto.nuevo(id)
	o.cantidad = n
	o.estado = estado
	o.hallado = hallado
	o.mirado = mirado
	o.girado = girado
	o.plegado = plegado
	o.acabado = acabado
	cantidad -= n
	return o


## Lo deja lleno de un solo tipo, sin sacar balas de ningún lado.
func llenar_de(tipo: StringName, n := -1) -> void:
	tiros.clear()
	for i in (caben() if n < 0 else n):
		tiros.append(tipo)


## Con todo montado: así vienen el rifle del principio y los de las partidas de antes, que lo traían incluido.
func completar() -> Objeto:
	if dato("ranura") == &"principal":
		mira = &"mira_525"
		montura = &"montura_34"
		bipode = &"bipode"
		if Armeria.FORMAS[id].sil:
			boca = &"supresor"
	return self


## Si se apunta por un ocular con aumentos.
func de_aumento() -> bool:
	return Miras.de_aumento(mira)


## Lo montado, para sumar pesos y precios.
func piezas() -> Array[StringName]:
	var lista: Array[StringName] = []
	for que in PIEZAS:
		if get(que) != &"":
			lista.append(get(que))
	return lista


## Un cargador suelto, no el arma que lo usa.
func es_cargador() -> bool:
	return Armeria.CARGADORES.has(id)


func es_arma() -> bool:
	return Armeria.ARMAS.has(id)


## Si se le pueden meter balas: un cargador, o un arma con lo que tiene puesto.
func caben() -> int:
	return Armeria.CARGADORES[montado].caben if montado != &"" else _tabla().get("caben", 0)


## El cargador que tiene puesto un arma.
func con_cargador() -> StringName:
	return montado if montado != &"" else Armeria.cargador_de(id)


## Los tipos de bala que acepta.
func acepta() -> Array:
	return _tabla().get("tipos", [])


func _tabla() -> Dictionary:
	return Armeria.ARMAS[id] if es_arma() else Armeria.CARGADORES.get(id, {})


## El cargador al que más balas le caben de los que le entran a esa arma. Nada si no usa.
static func el_mas_grande_de(arma: StringName) -> StringName:
	var mejor := &""
	for id: StringName in Armeria.CARGADORES:
		if arma in Armeria.CARGADORES[id].armas and (mejor == &"" or Armeria.CARGADORES[id].caben > Armeria.CARGADORES[mejor].caben):
			mejor = id
	return mejor


## La bala que esa arma usa de costumbre.
func balas_de_siempre() -> StringName:
	return acepta()[0] if not acepta().is_empty() else &"ligera"


## Verdadero si esto (balas sueltas o un cargador) le sirve a esa arma.
func le_sirve_a(arma: StringName) -> bool:
	if arma == &"" or not Armeria.ARMAS.has(arma):
		return false
	return entra_en(arma) if es_cargador() else (tipo_de_caja() != &"" and tipo_de_caja() in Armeria.ARMAS[arma].get("tipos", []))


func entra_en(arma: StringName) -> bool:
	return es_cargador() and arma in _tabla().armas


## Un cargador o una caja de balas: en qué armas sirve, con su nombre.
func sirve_en(breve := false) -> String:
	var ids: Array = []
	if es_cargador():
		ids = _tabla().armas
	elif tipo_de_caja() != &"":
		ids = Armeria.ARMAS.keys().filter(func(a: StringName) -> bool: return tipo_de_caja() in Armeria.ARMAS[a].get("tipos", []))
	return ", ".join(ids.map(func(a: StringName) -> String: return Armeria.ARMAS[a].breve if breve else Armeria.ARMAS[a].nombre))


## Un arma: los cargadores que le entran, con las balas que caben en cada uno.
func usa_cargadores() -> String:
	return ", ".join(Armeria.cargadores_de(id).map(func(c: StringName) -> String: return "%s (%d)" % [Armeria.CARGADORES[c].nombre, Armeria.CARGADORES[c].caben]))


static func peso_bala(tipo: StringName) -> float:
	return BALAS[tipo].kilos


## Qué bala trae esta caja, o nada si no es una caja.
func tipo_de_caja() -> StringName:
	for t: StringName in BALAS:
		if BALAS[t].caja == id:
			return t
	return &""


func dato(cual: String, si_no: Variant = null) -> Variant:
	return CATALOGO[id].get(cual, si_no)


func nombre() -> String:
	return "%s%s" % [dato("nombre"), (" (enrollado)" if id == &"abrigo" else " (doblada)") if plegado else ""]


func categoria() -> StringName:
	return dato("categoria")


func medida() -> Vector2i:
	var m: Vector2i = dato("plegado") if plegado else Vector2i(dato("w"), dato("h"))
	return Vector2i(m.y, m.x) if girado else m


func se_pliega() -> bool:
	return dato("plegado") != null


func vacio() -> bool:
	return dentro == null or dentro.objetos.is_empty()


## Doblado pesa lo mismo y ocupa la mitad.
func kilos() -> float:
	var total: float = dato("kilos") * cantidad
	for t in tiros:
		total += peso_bala(t)
	for que in piezas():
		total += CATALOGO[que].kilos
	total += Apariencia.KILOS[largo]
	if montado != &"":
		total += Armeria.CARGADORES[montado].kilos - Armeria.CARGADORES[Armeria.cargador_de(id)].kilos
	if tipo_de_caja() != &"":
		total = 0.05 + cantidad * peso_bala(tipo_de_caja())
	if dentro != null:
		total += dentro.kilos()
	return total


## En qué estante de la tienda va.
func seccion() -> StringName:
	if es_arma():
		return Armeria.clase(id)
	match dato("ranura"):
		&"cabeza": return &"cascos"
		&"placa": return &"placas"
		&"chaleco": return &"chalecos"
		&"oidos": return &"auriculares"
		&"cara": return &"mascaras"
		&"mochila": return &"mochilas"
		&"telemetro": return &"telemetros"
		&"capa": return &"ropa"
		&"panel", &"malla", &"clip", &"laser", &"nocturnas", &"salto": return &"herramientas"
	if es_cargador():
		return &"cargadores"
	if dato("pieza") != null:
		return &"piezas"
	if tipo_de_caja() != &"" or Granada.CUALES.has(id):
		return &"municion"
	if dato("reposo") != null or id == &"manta":
		return &"descanso"
	if categoria() == &"medicina":
		return dato("grupo", &"medicinas")
	return {&"mochila": &"mochilas", &"comida": &"comida", &"tactico": &"herramientas"}.get(categoria(), &"ropa")


## Lo que se puede hacer con esto. La barra de abajo lee esta lista y nada más.
func acciones(suelto := false) -> Array[StringName]:
	var a: Array[StringName] = []
	if dentro != null and not plegado:
		a.append(&"abrir")
	if se_pliega():
		a.append(&"desdoblar" if plegado else &"doblar")
	if caben() > 0:
		a.append(&"cargar")
		a.append(&"recargar_cargador")
		a.append(&"quitar_municion")
	if dato("ranura") == &"placa":
		a.append(&"al_frente")
		a.append(&"a_la_espalda")
	elif dato("ranura") != null:
		a.append(&"poner")
	if dato("hace") != null and not (id == &"abrigo" and plegado):
		a.append(&"usar")
		a.append(&"fijar")
	if medida().x != medida().y:
		a.append(&"girar")
	a.append(&"guardar" if suelto else &"soltar")
	return a
