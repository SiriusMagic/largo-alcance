class_name Contenedor
extends RefCounted
## Una cuadrícula con cosas: bolsillos, chaleco, mochila, o lo que haya tirado en el valle.

var nombre := ""
var ancho := 0
var alto := 0
var objetos: Array[Objeto] = []
var ranura := &""                 ## si no está vacía, solo entra una cosa de esa ranura
var tambien: Array[StringName] = []   ## otras clases que entran en esa ranura: ningún arma larga es fija
var bloques: Array = []           ## las bolsas de un chaleco: [dónde, para qué]. Vacío: una sola cuadrícula
var solo := ""                    ## si no está vacío, solo entra lo de esa clase: las llaves en el llavero, las ópticas en su estuche
var maximo := 0                   ## si no es cero, cuántas cosas entran como mucho
var amontona := false             ## el depósito: lo idéntico y sin estado propio se junta sin tope
var de_torso: Contenedor          ## solo en los sitios de placas: el chaleco que las sostiene
var pide_placas := 0              ## y cuántas placas tiene que aguantar ese chaleco para que este sitio exista
var interior := false             ## es lo de adentro de una mochila, un chaleco o una caja: ahí no entra otra con cosas
var ocultos: Array[Objeto] = []   ## lo que falta descubrir de lo ajeno, en orden
## Lo propio ya está ordenado; lo ajeno hay que registrarlo
var buscado: bool:
	get: return ocultos.is_empty()
	set(ya):
		ocultos.clear()
		if not ya:
			ocultos.assign(objetos)
var segundos := 0.0               ## cuánto falta para ver la próxima cosa
var vistos := 0                   ## cuántas ya se descubrieron

const SEGUNDOS_POR_COSA := 1.4


func _init(titulo := "", w := 1, h := 1) -> void:
	nombre = titulo
	ancho = w
	alto = h


## Si algo de esa clase va en esta ranura.
func es_para(clase: Variant) -> bool:
	return clase != null and ranura != &"" and (clase == ranura or clase in tambien)


func kilos() -> float:
	var total := 0.0
	for o in objetos:
		total += o.kilos()
	return total


func en(celda: Vector2i) -> Objeto:
	for o in objetos:
		if Rect2i(o.celda, o.medida()).has_point(celda):
			return o
	return null


## Un sitio de placa existe si el chaleco puesto sostiene tantas. Sin chaleco, solo quedan los dos de siempre.
func sostiene() -> bool:
	if de_torso == null:
		return true
	return pide_placas < 4 if de_torso.objetos.is_empty() else Blindaje.placas(de_torso.objetos[0].id) >= pide_placas


func cabe(o: Objeto, celda: Vector2i) -> bool:
	if de_torso != null and not sostiene():
		return false
	if ranura != &"" and (not es_para(o.dato("ranura")) or objetos.any(func(p: Objeto) -> bool: return p != o)):
		return false
	if not _es_de_aqui(o):
		return false
	var sitio := Rect2i(celda, o.medida())
	if not Rect2i(0, 0, ancho, alto).encloses(sitio) or _se_contiene(o):
		return false
	if not bloques.is_empty() and not bloques.any(func(b: Array) -> bool: return (b[0] as Rect2i).encloses(sitio) and va_en(o, b[1])):
		return false
	for otro in objetos:
		if otro != o and sitio.intersects(Rect2i(otro.celda, otro.medida())):
			return false
	return true


## Lo que no depende de la celda: la clase de cosa, cuántas van y que una caja con cosas no entre en otra.
func _es_de_aqui(o: Objeto) -> bool:
	match solo:
		"": pass
		"optica":
			if o.seccion() != &"telemetros" and o.dato("pieza") != &"mira":
				return false
		"herramienta":
			if not o.id in Objeto.EN_LA_CAJA:
				return false
		_:
			if o.dato(solo) == null:
				return false
	if maximo > 0 and not objetos.has(o) and objetos.size() >= maximo:
		return false
	return not (interior and o.dentro != null and not o.plegado)


## Cuántas iguales caben en una pila de aquí.
func tope(o: Objeto) -> int:
	return 9999 if amontona and o.sin_estado() else (o.dato("max") as int)


## Al portacargador solo van cargadores, balas y granadas; a lo demás, lo que quepa.
static func va_en(o: Objeto, que: StringName) -> bool:
	match que:
		&"cargador": return o.es_cargador() or o.tipo_de_caja() != &"" or Granada.CUALES.has(o.id)
		&"placas": return o.dato("ranura") == &"placa"
		&"arrojadizos": return Granada.CUALES.has(o.id) or o.id == &"bengala"
		&"llaves": return o.dato("abre") != null or o.id == &"libreta"
		&"arma": return o.es_arma()
		&"medicina": return o.categoria() == &"medicina"
		&"especiales": return o.categoria() == &"tactico" and o.dato("abre") == null
	return true


## Los bolsillos que son solo para una clase de cosa: esa cosa los busca primero.
const DE_UNA_COSA: Array[StringName] = [&"placas", &"arrojadizos", &"llaves", &"arma", &"medicina", &"especiales"]


## Para qué es la bolsa de esa celda.
func bolsa_en(celda: Vector2i) -> StringName:
	for b: Array in bloques:
		if (b[0] as Rect2i).has_point(celda):
			return b[1]
	return &""


## Una mochila no entra en sí misma, ni en algo que lleva dentro.
func _se_contiene(o: Objeto) -> bool:
	if o.dentro == null:
		return false
	if o.dentro == self:
		return true
	return o.dentro.objetos.any(func(hijo: Objeto) -> bool: return _se_contiene(hijo))


## Primer hueco, de arriba abajo. Si no entra así, prueba girado.
func hueco(o: Objeto, con_giro := true) -> Vector2i:
	for vuelta in (2 if con_giro and o.medida().x != o.medida().y else 1):
		if vuelta == 1:
			o.girado = not o.girado
		var donde := _primer_hueco(o)
		if donde.x >= 0:
			return donde
	if con_giro and o.medida().x != o.medida().y:
		o.girado = not o.girado
	return Vector2i(-1, -1)


func _primer_hueco(o: Objeto) -> Vector2i:
	for b: Array in bloques:
		if b[1] in DE_UNA_COSA and va_en(o, b[1]):
			var r: Rect2i = b[0]
			for y in r.size.y:
				for x in r.size.x:
					if cabe(o, r.position + Vector2i(x, y)):
						return r.position + Vector2i(x, y)
	if not bloques.is_empty() or ranura != &"" or ancho * alto < 40:
		for y in alto:
			for x in ancho:
				if cabe(o, Vector2i(x, y)):
					return Vector2i(x, y)
		return Vector2i(-1, -1)
	# En lo grande se anota primero qué está ocupado: mirar cosa por cosa en cada celda trabaría el teléfono
	var m := o.medida()
	if not _es_de_aqui(o) or _se_contiene(o):
		return Vector2i(-1, -1)
	var lleno := ocupadas(o)
	for y in alto - m.y + 1:
		for x in ancho - m.x + 1:
			if _libre(lleno, x, y, m):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## Una marca por celda ocupada, sin contar `menos`.
func ocupadas(menos: Objeto = null) -> PackedByteArray:
	var lleno := PackedByteArray()
	lleno.resize(ancho * alto)
	for p in objetos:
		if p != menos:
			_marcar(lleno, p.celda, p.medida())
	return lleno


func _marcar(lleno: PackedByteArray, celda: Vector2i, m: Vector2i) -> void:
	for y in range(maxi(celda.y, 0), mini(celda.y + m.y, alto)):
		for x in range(maxi(celda.x, 0), mini(celda.x + m.x, ancho)):
			lleno[x + y * ancho] = 1


func _libre(lleno: PackedByteArray, x: int, y: int, m: Vector2i) -> bool:
	for dy in m.y:
		for dx in m.x:
			if lleno[x + dx + (y + dy) * ancho] != 0:
				return false
	return true


func poner(o: Objeto, celda: Vector2i) -> bool:
	if not cabe(o, celda):
		return false
	o.celda = celda
	if not objetos.has(o):
		objetos.append(o)
	return true


## Lo junta con otro igual si se puede, y si no busca un hueco. Una pila del depósito se reparte en las que hagan falta.
## Falso si algo no entró: eso se queda en `o`, que sigue donde estaba.
func guardar(o: Objeto) -> bool:
	for otro in objetos:
		if otro != o and _apilar(o, otro):
			return true
	while o.cantidad > tope(o):
		var parte := o.partir(tope(o))
		var hay := hueco(parte)
		if hay.x < 0 or not poner(parte, hay):
			o.cantidad += parte.cantidad
			return false
	var donde := hueco(o)
	return donde.x >= 0 and poner(o, donde)


## Si se pueden juntar: lo mismo, igual de gastado y sin nada propio.
static func iguales(o: Objeto, otro: Objeto) -> bool:
	return o != otro and o.id == otro.id and o.plegado == otro.plegado and is_equal_approx(o.estado, otro.estado) and o.dentro == null and o.caben() == 0


## Pasa todo lo que quepa de `o` a `otro`, que está aquí. Verdadero si `o` quedó vacío.
func _apilar(o: Objeto, otro: Objeto) -> bool:
	if not iguales(o, otro):
		return false
	var pasa := mini(o.cantidad, tope(otro) - otro.cantidad)
	if pasa <= 0:
		return false
	otro.cantidad += pasa
	otro.hallado = otro.hallado and o.hallado      # lo tuyo no se vuelve ajeno por juntarlo
	o.cantidad -= pasa
	return o.cantidad == 0


func quitar(o: Objeto) -> void:
	objetos.erase(o)
	ocultos.erase(o)


## Junta lo igual, y luego acomoda por categoría y de mayor a menor. Si algo no cupiera, deja todo como estaba.
func ordenar() -> void:
	juntar()
	var antes := objetos.duplicate()
	var sitios := antes.map(func(o: Objeto) -> Array: return [o.celda, o.girado])
	var fila := objetos.duplicate()
	fila.sort_custom(func(a: Objeto, b: Objeto) -> bool:
		var pa := Objeto.PRIORIDAD.find(a.categoria())
		var pb := Objeto.PRIORIDAD.find(b.categoria())
		if pa != pb:
			return pa < pb
		var ta := a.medida().x * a.medida().y
		var tb := b.medida().x * b.medida().y
		return ta > tb if ta != tb else String(a.id) < String(b.id))
	# En el depósito manda el tamaño: lo grande primero y lo de una celda rellena los huecos. En lo que llevas, la categoría;
	# y si así no entra todo, también lo grande antes
	for intento in ([1] if amontona else [0, 1]):
		objetos.clear()
		if intento == 1:
			fila.sort_custom(_mas_grande)
		var bien := true
		for o: Objeto in fila:
			o.girado = false
			var donde := hueco(o)
			if donde.x < 0:
				bien = false
				break
			poner(o, donde)
		if bien:
			return
	objetos.assign(antes)
	for i in antes.size():
		(antes[i] as Objeto).celda = sitios[i][0]
		(antes[i] as Objeto).girado = sitios[i][1]


## Más celdas primero; entre iguales, por categoría y nombre, para que siempre quede igual.
static func _mas_grande(a: Objeto, b: Objeto) -> bool:
	var ta := a.medida().x * a.medida().y
	var tb := b.medida().x * b.medida().y
	if ta != tb:
		return ta > tb
	var pa := Objeto.PRIORIDAD.find(a.categoria())
	var pb := Objeto.PRIORIDAD.find(b.categoria())
	return pa < pb if pa != pb else (String(a.id) < String(b.id) if a.id != b.id else a.balas > b.balas)


## Las pilas a medias de lo mismo se vuelven una.
func juntar() -> void:
	for o: Objeto in objetos.duplicate():
		for otro in objetos:
			if otro == o:
				break                    # solo hacia las de antes
			if _apilar(o, otro):
				quitar(o)
				break


## Registrar: va descubriendo una cosa tras otra. Devuelve verdadero cuando aparece una.
func buscar(delta: float) -> bool:
	if buscado:
		return false
	segundos += delta
	if segundos < SEGUNDOS_POR_COSA:
		return false
	segundos = 0.0
	vistos += 1
	ocultos.pop_front()
	return true


func a_la_vista(o: Objeto) -> bool:
	return not ocultos.has(o)


## Lo que se nota con solo mirar: el arma y los cargadores, con sus balas. Lo demás se busca.
func a_simple_vista() -> void:
	ocultos.assign(ocultos.filter(func(o: Objeto) -> bool: return o.caben() == 0))


## Todas las cosas, también las de adentro de otras.
func todo() -> Array[Objeto]:
	var lista: Array[Objeto] = []
	for o in objetos:
		lista.append(o)
		if o.dentro != null:
			lista.append_array(o.dentro.todo())
	return lista
