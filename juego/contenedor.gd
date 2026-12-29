class_name Contenedor
extends RefCounted
## Una cuadrícula con cosas: bolsillos, chaleco, mochila, o lo que haya tirado en el valle.

var nombre := ""
var ancho := 0
var alto := 0
var objetos: Array[Objeto] = []
var ranura := &""                 ## si no está vacía, solo entra una cosa de esa ranura
var bloques: Array = []           ## las bolsas de un chaleco: [dónde, para qué]. Vacío: una sola cuadrícula
var solo := ""                    ## si no está vacío, solo entra lo que tenga ese dato: las llaves en el llavero
var buscado := true               ## lo propio ya está ordenado; lo ajeno hay que registrarlo
var segundos := 0.0               ## cuánto falta para ver la próxima cosa
var vistos := 0                   ## cuántas ya se descubrieron

const SEGUNDOS_POR_COSA := 1.4


func _init(titulo := "", w := 1, h := 1) -> void:
	nombre = titulo
	ancho = w
	alto = h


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


func cabe(o: Objeto, celda: Vector2i) -> bool:
	if ranura != &"" and (o.dato("ranura") != ranura or objetos.any(func(p: Objeto) -> bool: return p != o)):
		return false
	if solo != "" and o.dato(solo) == null:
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


## Al portacargador solo van cargadores, balas y granadas; a lo demás, lo que quepa.
static func va_en(o: Objeto, que: StringName) -> bool:
	return que != &"cargador" or o.es_cargador() or o.tipo_de_caja() != &"" or o.id == &"granada"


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
		for y in alto:
			for x in ancho:
				if cabe(o, Vector2i(x, y)):
					return Vector2i(x, y)
	if con_giro and o.medida().x != o.medida().y:
		o.girado = not o.girado
	return Vector2i(-1, -1)


func poner(o: Objeto, celda: Vector2i) -> bool:
	if not cabe(o, celda):
		return false
	o.celda = celda
	if not objetos.has(o):
		objetos.append(o)
	return true


## Lo junta con otro igual si se puede, y si no busca un hueco.
func guardar(o: Objeto) -> bool:
	for otro in objetos:
		if otro != o and _apilar(o, otro):
			return true
	var donde := hueco(o)
	return donde.x >= 0 and poner(o, donde)


## Pasa todo lo que quepa de `o` a `otro`. Verdadero si `o` quedó vacío.
static func _apilar(o: Objeto, otro: Objeto) -> bool:
	if o == otro or o.id != otro.id or o.dato("max") == 1:
		return false
	var pasa := mini(o.cantidad, (otro.dato("max") as int) - otro.cantidad)
	if pasa <= 0:
		return false
	otro.cantidad += pasa
	otro.hallado = otro.hallado and o.hallado      # lo tuyo no se vuelve ajeno por juntarlo
	o.cantidad -= pasa
	return o.cantidad == 0


func quitar(o: Objeto) -> void:
	objetos.erase(o)


## Por categoría y de mayor a menor. Si algo no cupiera, deja todo como estaba.
func ordenar() -> void:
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
	# Primero respeta la prioridad; si así no entra todo, acomoda lo más grande antes
	for intento in 2:
		objetos.clear()
		if intento == 1:
			fila.sort_custom(func(a: Objeto, b: Objeto) -> bool: return a.medida().x * a.medida().y > b.medida().x * b.medida().y)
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


## Registrar: va descubriendo una cosa tras otra. Devuelve verdadero cuando aparece una.
func buscar(delta: float) -> bool:
	if buscado:
		return false
	segundos += delta
	if segundos < SEGUNDOS_POR_COSA:
		return false
	segundos = 0.0
	vistos += 1
	buscado = vistos >= objetos.size()
	return true


func a_la_vista(o: Objeto) -> bool:
	return buscado or objetos.find(o) < vistos


## Todas las cosas, también las de adentro de otras.
func todo() -> Array[Objeto]:
	var lista: Array[Objeto] = []
	for o in objetos:
		lista.append(o)
		if o.dentro != null:
			lista.append_array(o.dentro.todo())
	return lista
