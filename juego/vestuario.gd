class_name Vestuario
extends RefCounted
## Lo que viste el operador y cómo están pintados el rifle y el chaleco. Cada pieza cambia algo de verdad:
## cuánto te ven, cuánto frío pasas, cuánto te mojas y cuánto suenas.

const TERRENOS: Array = [[&"arido", "Árido"], [&"roca", "Roca / Pedregal"], [&"monte", "Monte / Bosque"], [&"barro", "Lluvia / Barro"], [&"nieve", "Nieve / Altura"], [&"noche", "Noche"]]
## De 0 a 1: cuánto se confunde cada patrón con cada terreno.
const PATRONES := {
	&"arido": {"nombre": "Árido / Mosaico", "tonos": ["857b5c", "5d6142", "4c4130", "a09874"], "va": {&"arido": 1.0, &"roca": 0.6, &"monte": 0.5, &"barro": 0.6, &"nieve": 0.2, &"noche": 0.4}},
	&"roca": {"nombre": "Roca / Ceniza", "tonos": ["77787a", "55585a", "3c3f42", "9b9c9a"], "va": {&"arido": 0.6, &"roca": 1.0, &"monte": 0.4, &"barro": 0.7, &"nieve": 0.6, &"noche": 0.6}},
	&"monte": {"nombre": "Monte / Oliva", "tonos": ["5c6440", "3f4a2d", "33291c", "7d8152"], "va": {&"arido": 0.5, &"roca": 0.4, &"monte": 1.0, &"barro": 0.8, &"nieve": 0.15, &"noche": 0.6}},
	&"noche": {"nombre": "Noche / Mate", "tonos": ["2f3236", "212427", "17191b", "3d4146"], "va": {&"arido": 0.15, &"roca": 0.4, &"monte": 0.35, &"barro": 0.5, &"nieve": 0.05, &"noche": 1.0}},
}
## Una sola estructura para todo: ranura, rango de temperatura, impermeabilidad, ruido y reflejo (0 a 100), y peso.
const PIEZAS := {
	&"combate": {"ranura": &"torso", "nombre": "Camisa de combate", "temp": [6, 26], "seco": 10, "ruido": 15, "brillo": 0, "kilos": 0.45},
	&"polar": {"ranura": &"torso", "nombre": "Polar térmico", "temp": [-4, 16], "seco": 20, "ruido": 10, "brillo": 0, "kilos": 0.65},
	&"impermeable": {"ranura": &"torso", "nombre": "Capa impermeable", "temp": [2, 20], "seco": 90, "ruido": 45, "brillo": 10, "kilos": 0.55},
	&"finos": {"ranura": &"guantes", "nombre": "Guantes finos", "temp": [2, 26], "seco": 10, "ruido": 0, "brillo": 0, "kilos": 0.10},
	&"gruesos": {"ranura": &"guantes", "nombre": "Guantes térmicos", "temp": [-10, 14], "seco": 60, "ruido": 0, "brillo": 0, "kilos": 0.22},
	&"ligero": {"ranura": &"pantalon", "nombre": "Pantalón ligero", "temp": [8, 28], "seco": 10, "ruido": 10, "brillo": 0, "kilos": 0.55},
	&"reforzado": {"ranura": &"pantalon", "nombre": "Pantalón con rodilleras", "temp": [4, 24], "seco": 20, "ruido": 15, "brillo": 0, "kilos": 0.80},
	&"lluvia": {"ranura": &"pantalon", "nombre": "Pantalón impermeable", "temp": [2, 20], "seco": 85, "ruido": 40, "brillo": 5, "kilos": 0.70},
	&"suaves": {"ranura": &"botas", "nombre": "Botas de suela blanda", "temp": [6, 28], "seco": 15, "ruido": 5, "brillo": 0, "kilos": 1.10},
	&"montana": {"ranura": &"botas", "nombre": "Botas de montaña", "temp": [0, 24], "seco": 45, "ruido": 25, "brillo": 0, "kilos": 1.50},
	&"nieve": {"ranura": &"botas", "nombre": "Botas térmicas", "temp": [-14, 12], "seco": 80, "ruido": 35, "brillo": 0, "kilos": 1.90},
	&"pavonado": {"ranura": &"cuchillo", "nombre": "Pavonado mate", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.32},
	&"arena": {"ranura": &"cuchillo", "nombre": "Arena mate", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.32},
	&"satinado": {"ranura": &"cuchillo", "nombre": "Acero satinado", "temp": [], "seco": 0, "ruido": 0, "brillo": 40, "kilos": 0.30},
	&"fabrica": {"ranura": &"arma", "nombre": "Verde de fábrica", "temp": [], "seco": 0, "ruido": 0, "brillo": 20, "kilos": 0.0},
	&"pintura": {"ranura": &"arma", "nombre": "Pintura gastada", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.05},
	&"cinta": {"ranura": &"arma", "nombre": "Cinta mate", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.12},
	&"arpillera": {"ranura": &"arma", "nombre": "Vendas de arpillera", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.25},
	&"bandera": {"ranura": &"parche", "nombre": "Bandera apagada", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0},
	&"cumbre": {"ranura": &"parche", "nombre": "Cumbre arena", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0},
	&"brujula": {"ranura": &"parche", "nombre": "Rosa de los vientos", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0},
	&"sin_parche": {"ranura": &"parche", "nombre": "Sin parche", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0},
	&"oliva": {"ranura": &"chaleco", "nombre": "Oliva", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0},
	&"coyote": {"ranura": &"chaleco", "nombre": "Coyote", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0},
	&"carbon": {"ranura": &"chaleco", "nombre": "Carbón", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0},
	&"funda": {"ranura": &"chaleco", "nombre": "Funda del patrón", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.15},
}
const DE_SERIE := {&"patron": &"arido", &"torso": &"combate", &"guantes": &"finos", &"pantalon": &"reforzado", &"botas": &"montana",
	&"cuchillo": &"pavonado", &"arma": &"fabrica", &"parche": &"bandera", &"chaleco": &"oliva", &"rejilla": false}

var puesto := DE_SERIE.duplicate()


static func de_ranura(cual: StringName) -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in PIEZAS:
		if PIEZAS[id].ranura == cual:
			lista.append(id)
	return lista


func pieza(ranura: StringName) -> Dictionary:
	return PIEZAS[puesto[ranura]]


func _suma(que: String, de: Dictionary) -> float:
	var total := 0.0
	for ranura: StringName in [&"torso", &"guantes", &"pantalon", &"botas", &"cuchillo", &"arma", &"chaleco"]:
		total += PIEZAS[de[ranura]][que]
	return total


func kilos() -> float:
	return _suma("kilos", puesto) + (0.06 if puesto[&"rejilla"] else 0.0)


## Lo que cambia el peso frente a la ropa de serie, que ya está contada en lo puesto.
func kilos_de_mas() -> float:
	return kilos() - _suma("kilos", DE_SERIE)


## De 0 a 1, contra ese terreno.
func camuflaje(terreno: StringName) -> float:
	return PATRONES[puesto[&"patron"]].va[terreno]


func texto_camuflaje(terreno: StringName) -> String:
	var c := camuflaje(terreno)
	return "ALTO" if c >= 0.8 else ("MEDIO" if c >= 0.5 else "BAJO")


## Multiplica los metros a los que te ven. 1 es la ropa de serie en el valle.
func se_ve(terreno: StringName) -> float:
	var brillo := _suma("brillo", puesto) - _suma("brillo", DE_SERIE)
	return (1.0 + 0.40 * (1.0 - camuflaje(terreno))) * (1.0 + brillo * 0.0025) * (0.96 if puesto[&"rejilla"] else 1.0)


## Multiplica el frío: con ropa de más abrigo, menos.
func frio() -> float:
	return clampf(1.0 + (rango()[0] - _rango_de(DE_SERIE)[0]) * 0.07, 0.35, 1.5)


## Multiplica lo rápido que te mojas.
func moja() -> float:
	return clampf(1.0 - (_seco(puesto) - _seco(DE_SERIE)) / 90.0, 0.1, 1.2)


static func _seco(de: Dictionary) -> float:
	return PIEZAS[de[&"torso"]].seco * 0.6 + PIEZAS[de[&"pantalon"]].seco * 0.3 + PIEZAS[de[&"botas"]].seco * 0.1


func ruido() -> float:
	return clampf(1.0 + (_suma("ruido", puesto) - _suma("ruido", DE_SERIE)) / 160.0, 0.7, 1.4)


func texto_ruido() -> String:
	return "BAJO" if ruido() < 0.95 else ("NORMAL" if ruido() < 1.1 else "ALTO")


func impermeable() -> int:
	return roundi(_seco(puesto))


## Grados entre los que se está cómodo con todo el conjunto.
func rango() -> Array:
	return _rango_de(puesto)


static func _rango_de(de: Dictionary) -> Array:
	var bajo := 0.0
	var alto := 0.0
	for par: Array in [[&"torso", 0.5], [&"pantalon", 0.25], [&"botas", 0.15], [&"guantes", 0.10]]:
		bajo += PIEZAS[de[par[0]]].temp[0] * par[1]
		alto += PIEZAS[de[par[0]]].temp[1] * par[1]
	return [roundi(bajo), roundi(alto)]
