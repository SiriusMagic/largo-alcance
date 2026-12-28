class_name Objeto
extends RefCounted
## Una cosa de la mochila. Todas comparten la misma estructura: lo fijo está en CATALOGO y lo que cambia, aquí.

## w y h en celdas. `max` es lo que cabe apilado. `plegado` y `rejilla` solo si se pliega o si guarda cosas.
const CATALOGO := {
	&"brujula": {"nombre": "Brújula", "categoria": &"tactico", "kilos": 0.08, "w": 1, "h": 1, "max": 1},
	&"pila": {"nombre": "Pilas telémetro", "categoria": &"tactico", "kilos": 0.05, "w": 1, "h": 1, "max": 4, "hace": "Telémetro al 100 %"},
	&"barrita": {"nombre": "Barrita energética", "categoria": &"comida", "kilos": 0.06, "w": 1, "h": 1, "max": 4, "hace": "+10 % de comida"},
	&"cargador": {"nombre": "Cargador .338", "categoria": &"municion", "kilos": 0.40, "w": 1, "h": 2, "max": 1},
	&"venda": {"nombre": "Venda táctica", "categoria": &"medicina", "kilos": 0.05, "w": 1, "h": 1, "max": 4, "hace": "Cura una torcedura"},
	&"torniquete": {"nombre": "Torniquete", "categoria": &"medicina", "kilos": 0.08, "w": 1, "h": 1, "max": 2, "hace": "+10 % de vida"},
	&"linterna": {"nombre": "Linterna táctica", "categoria": &"tactico", "kilos": 0.18, "w": 1, "h": 1, "max": 1},
	&"agua": {"nombre": "Cantimplora de agua (1L)", "categoria": &"comida", "kilos": 0.75, "w": 2, "h": 2, "max": 2, "hace": "+35 % de agua"},
	&"racion": {"nombre": "Ración MRE", "categoria": &"comida", "kilos": 0.55, "w": 1, "h": 2, "max": 3, "hace": "+30 % de comida"},
	&"botiquin": {"nombre": "Botiquín IFAK", "categoria": &"medicina", "kilos": 0.30, "w": 2, "h": 2, "max": 3, "hace": "+40 % de vida", "usos": true},
	&"kit_medico": {"nombre": "Kit médico estuche", "categoria": &"medicina", "kilos": 1.20, "w": 2, "h": 2, "max": 1, "hace": "Vida completa"},
	&"caja_balas": {"nombre": "Caja munición .338 Lapua", "categoria": &"municion", "kilos": 0.0, "w": 2, "h": 1, "max": 40},
	&"caja_trazadora": {"nombre": "Caja .338 Trazadora", "categoria": &"municion", "kilos": 0.0, "w": 2, "h": 1, "max": 40},
	&"caja_perforante": {"nombre": "Caja .338 Perforante", "categoria": &"municion", "kilos": 0.0, "w": 2, "h": 1, "max": 40},
	&"placa_ceramica": {"nombre": "Placa cerámica", "categoria": &"chaleco", "kilos": 2.60, "w": 2, "h": 2, "max": 1, "ranura": &"placa", "protege": 0.80, "aguanta": 90.0, "hace_ver": "Para el 80 % del golpe"},
	&"placa_ligera": {"nombre": "Placa ligera", "categoria": &"chaleco", "kilos": 1.40, "w": 2, "h": 2, "max": 1, "ranura": &"placa", "protege": 0.50, "aguanta": 55.0, "hace_ver": "Para el 50 % del golpe"},
	&"mochila_simple": {"nombre": "Mochila simple", "categoria": &"mochila", "kilos": 0.85, "w": 2, "h": 3, "max": 1, "plegado": Vector2i(3, 1), "rejilla": Vector2i(4, 4), "litros": 20},
	&"mochila_verde": {"nombre": "Mochila abandonada", "categoria": &"mochila", "kilos": 0.95, "w": 2, "h": 3, "max": 1, "plegado": Vector2i(3, 1), "rejilla": Vector2i(4, 4), "litros": 20},
	&"abrigo": {"nombre": "Abrigo enrollable", "categoria": &"chaleco", "kilos": 1.10, "w": 2, "h": 2, "max": 1, "plegado": Vector2i(2, 1), "hace": "Abriga 10 minutos"},
	&"manta": {"nombre": "Manta térmica de campo", "categoria": &"tactico", "kilos": 0.35, "w": 2, "h": 1, "max": 1, "hace": "Descansar 1 hora sin enfriarte"},
	&"pila_aa": {"nombre": "Pilas AA", "categoria": &"tactico", "kilos": 0.025, "w": 1, "h": 1, "max": 4},
	&"libreta": {"nombre": "Libreta de tiro DOPE", "categoria": &"tactico", "kilos": 0.12, "w": 1, "h": 1, "max": 1},
	&"kit_limpieza": {"nombre": "Kit de limpieza", "categoria": &"tactico", "kilos": 0.35, "w": 2, "h": 1, "max": 1},
	&"casco": {"nombre": "Casco balístico", "categoria": &"chaleco", "kilos": 1.40, "w": 2, "h": 2, "max": 1, "ranura": &"cabeza", "hace_ver": "Un tiro duele menos"},
	&"gorra": {"nombre": "Gorra mate", "categoria": &"chaleco", "kilos": 0.10, "w": 2, "h": 2, "max": 1, "ranura": &"cabeza", "hace_ver": "Pesa poco, no protege"},
	&"boonie": {"nombre": "Sombrero de ala", "categoria": &"chaleco", "kilos": 0.14, "w": 2, "h": 2, "max": 1, "ranura": &"cabeza", "hace_ver": "Rompe la silueta: te ven menos"},
	&"auricular": {"nombre": "Auricular táctico", "categoria": &"chaleco", "kilos": 0.35, "w": 2, "h": 2, "max": 1, "ranura": &"oidos", "hace_ver": "Oyes pasos a 45 m"},
	&"buff": {"nombre": "Buff de cuello", "categoria": &"chaleco", "kilos": 0.08, "w": 1, "h": 1, "max": 1, "ranura": &"cara", "hace_ver": "Tapa la cara y abriga"},
	&"rifle": {"nombre": "Rifle .338", "categoria": &"arma", "kilos": 7.20, "w": 6, "h": 2, "max": 1, "fijo": true},
	&"cuchillo": {"nombre": "Cuchillo de campo", "categoria": &"arma", "kilos": 0.32, "w": 3, "h": 1, "max": 1, "fijo": true},
	&"chaleco": {"nombre": "Chaleco portaplacas", "categoria": &"chaleco", "kilos": 2.10, "w": 3, "h": 3, "max": 1, "fijo": true},
	&"pistola": {"nombre": "Pistola", "categoria": &"arma", "kilos": 0.80, "w": 2, "h": 2, "max": 1, "fijo": true},
	&"carabina": {"nombre": "Carabina", "categoria": &"arma", "kilos": 3.40, "w": 6, "h": 2, "max": 1, "fijo": true},
	&"radio": {"nombre": "Radio", "categoria": &"tactico", "kilos": 0.60, "w": 1, "h": 2, "max": 1},
}
const KILOS_BALA := 0.045
## Tipos de bala. Todas caen igual, así la tarjeta de tiro sirve para las tres.
const BALAS := {
	&"match": {"nombre": "Match", "caja": &"caja_balas", "punta": Color("d08a4e"), "hace": "La de siempre"},
	&"trazadora": {"nombre": "Trazadora", "caja": &"caja_trazadora", "punta": Color("ff5a3c"), "hace": "Ves su vuelo, y ellos ven de dónde salió"},
	&"perforante": {"nombre": "Perforante", "caja": &"caja_perforante", "punta": Color("5d6a75"), "hace": "Atraviesa las placas de los guardias"},
}
const BALAS_POR_CARGADOR := 5
const NOMBRE_CATEGORIA := {&"arma": "Arma", &"municion": "Munición", &"chaleco": "Ropa y chaleco", &"mochila": "Mochila", &"comida": "Comida y agua", &"medicina": "Medicina", &"tactico": "Equipo táctico"}
## Al ordenar: armas, munición, ropa, mochilas, comida, medicinas y equipo.
const PRIORIDAD: Array[StringName] = [&"arma", &"municion", &"chaleco", &"mochila", &"comida", &"medicina", &"tactico"]

var id: StringName
var cantidad := 1
var tiros: Array[StringName] = []  ## solo cargadores: las balas en orden. La última que entró sale primero
var balas: int:
	get:
		return tiros.size()
var estado := 100.0               ## 0 a 100
var plegado := false
var girado := false
var dentro: Contenedor            ## solo si guarda cosas
var celda := Vector2i.ZERO        ## dónde está en su contenedor


static func nuevo(cual: StringName, cuantos := 1) -> Objeto:
	var o := Objeto.new()
	o.id = cual
	o.cantidad = cuantos
	if cual == &"cargador":
		o.cantidad = 1
		o.llenar_de(&"match")
	if CATALOGO[cual].has("rejilla"):
		var r: Vector2i = CATALOGO[cual].rejilla
		o.dentro = Contenedor.new(CATALOGO[cual].nombre, r.x, r.y)
	return o


## Lo deja lleno de un solo tipo, sin sacar balas de ningún lado.
func llenar_de(tipo: StringName, n := BALAS_POR_CARGADOR) -> void:
	tiros.clear()
	for i in n:
		tiros.append(tipo)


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
	var total: float = dato("kilos") * cantidad + balas * KILOS_BALA
	if tipo_de_caja() != &"":
		total = 0.05 + cantidad * KILOS_BALA
	if dentro != null:
		total += dentro.kilos()
	return total


## Lo que se puede hacer con esto. La barra de abajo lee esta lista y nada más.
func acciones(suelto := false) -> Array[StringName]:
	var a: Array[StringName] = []
	if dentro != null and not plegado:
		a.append(&"abrir")
	if se_pliega():
		a.append(&"desdoblar" if plegado else &"doblar")
	if id == &"cargador":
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
