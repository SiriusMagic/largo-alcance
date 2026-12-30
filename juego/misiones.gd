class_name Misiones
extends RefCounted
## Metas por categoría que se suman solas entre salidas y pagan al cumplirse. Los plazos van con los días del juego.

const CATEGORIAS: Array = [[&"crecimiento", "Campaña", "Se cumplen una vez"], [&"participacion", "Participación activa", "Cambian cada día del juego"],
	[&"semanal", "Semanal", "Cambian cada 7 días del juego"], [&"evento", "Evento", "Uno distinto cada 3 días del juego"]]
## id -> [categoría, nombre, qué hacer, cuenta, meta, premio, encargo donde se hace]
const LISTA := {
	&"primera": [&"crecimiento", "Primer regreso", "Cumple un encargo con enemigos y vuelve", &"cumplidas", 1, 2000, &"reconocer"],
	&"cinco": [&"crecimiento", "Operador fijo", "Cumple 5 encargos", &"cumplidas", 5, 8000, &"despejar"],
	&"veinticinco": [&"crecimiento", "Valle vigilado", "Abate a 25 enemigos", &"abatidos", 25, 6000, &"despejar"],
	&"cien": [&"crecimiento", "Largo alcance", "Abate a 100 enemigos", &"abatidos", 100, 20000, &"despejar"],
	&"kilometro": [&"crecimiento", "Más allá del kilómetro", "Acierta un tiro a 1000 m o más", &"metros", 1000, 3000, &"practica"],
	&"dos_mil": [&"crecimiento", "Dos mil metros", "Acierta un tiro a 2000 m o más", &"metros", 2000, 9000, &"infiltrar"],
	&"casas": [&"crecimiento", "Puerta por puerta", "Revisa 15 muebles en las casas", &"muebles", 15, 4000, &"recuperar"],
	&"amazonas": [&"crecimiento", "Bajo las copas", "Cumple un encargo en el Amazonas", &"en_selva", 1, 5000, &"selva_rio"],
	&"dia_salir": [&"participacion", "Salir hoy", "Haz una salida y vuelve a salvo", &"a_salvo", 1, 600, &"practica"],
	&"dia_reporte": [&"participacion", "Mantén informado al mando", "Reporta 3 abatidos por radio", &"reportados", 3, 900, &"despejar"],
	&"dia_cuerpos": [&"participacion", "Nada se deja", "Revisa 3 cuerpos", &"cuerpos", 3, 900, &"despejar"],
	&"sem_cumplir": [&"semanal", "Semana cumplida", "Cumple 3 encargos", &"cumplidas", 3, 5000, &"reconocer"],
	&"sem_abatir": [&"semanal", "Interdicción", "Abate a 30 enemigos", &"abatidos", 30, 6000, &"despejar"],
	&"sem_sigilo": [&"semanal", "Como el viento", "Vuelve 2 veces sin que te descubran", &"sin_ruido", 2, 5000, &"reconocer"],
	&"sem_cuchillo": [&"semanal", "En silencio", "Abate a 2 con el cuchillo", &"cuchillo", 2, 3500, &"recuperar"],
	&"ev_luna": [&"evento", "Luna baja", "Cumple la salida de noche", &"noches", 1, 7000, &"infiltrar"],
	&"ev_rio": [&"evento", "Río negro", "Abate a 10 en el Amazonas", &"abatidos_selva", 10, 6500, &"selva_rio"],
	&"ev_marcas": [&"evento", "Mil ojos", "Marca a 20 enemigos, con el láser o con el observador", &"marcados", 20, 5500, &"reconocer"],
}
const EVENTOS: Array[StringName] = [&"ev_luna", &"ev_rio", &"ev_marcas"]


## En qué turno va cada categoría. Al cambiar, la cuenta empieza de cero.
static func turno(cat: StringName, c: Campana) -> int:
	return {&"crecimiento": 0, &"participacion": c.dia(), &"semanal": (c.dia() - 1) / 7, &"evento": (c.dia() - 1) / 3}[cat]


static func _al_dia(cat: StringName, c: Campana) -> Dictionary:
	var t := turno(cat, c)
	if not c.misiones.has(cat) or c.misiones[cat].turno != t:
		c.misiones[cat] = {"turno": t, "base": c.cuentas.duplicate() if cat != &"crecimiento" else {}, "cobradas": []}
	return c.misiones[cat]


## Las que se ven ahora en esa categoría.
static func de(cat: StringName, c: Campana) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in LISTA:
		if LISTA[id][0] == cat and (cat != &"evento" or id == EVENTOS[turno(cat, c) % EVENTOS.size()]):
			ids.append(id)
	return ids


static func lleva(id: StringName, c: Campana) -> int:
	var d: Array = LISTA[id]
	var base: int = _al_dia(d[0], c).base.get(d[3], 0)
	# El récord no se resta: es la mejor marca
	return mini(d[4], c.cuentas.get(d[3], 0) - (0 if d[3] == &"metros" else base))


static func cobrada(id: StringName, c: Campana) -> bool:
	return id in _al_dia(LISTA[id][0], c).cobradas


static func por_cobrar(cat: StringName, c: Campana) -> int:
	return de(cat, c).filter(func(id: StringName) -> bool: return lleva(id, c) >= (LISTA[id][4] as int) and not cobrada(id, c)).size()


static func cobrar(id: StringName, c: Campana) -> bool:
	if cobrada(id, c) or lleva(id, c) < (LISTA[id][4] as int):
		return false
	_al_dia(LISTA[id][0], c).cobradas.append(id)
	c.presupuesto += LISTA[id][5]
	c.anotar("Misión: %s" % LISTA[id][1], LISTA[id][5])
	return true


static func contar(c: Campana, que: StringName, cuanto := 1) -> void:
	# Cada categoría fija de dónde parte antes de sumar
	for cat: Array in CATEGORIAS:
		_al_dia(cat[0], c)
	c.cuentas[que] = maxi(c.cuentas.get(que, 0), cuanto) if que == &"metros" else c.cuentas.get(que, 0) + cuanto


## Suma lo hecho en una salida, al volver a la base.
static func sumar_salida(j: Principal, cumplio: bool, a_salvo: bool) -> void:
	var c := Principal.campana
	var d: Dictionary = Operaciones.LISTA[c.operacion]
	var selva := Operaciones.mapa(c.operacion) == &"selva"
	var n := j.caidos()
	var hechos := {&"abatidos": n, &"cuchillo": j.con_cuchillo, &"cuerpos": j.revisados[0], &"muebles": j.revisados[1], &"reportados": j.reportados,
		&"marcados": j.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.marcado).size(), &"a_salvo": 1 if a_salvo else 0,
		&"cumplidas": 1 if cumplio and d.guardias else 0, &"en_selva": 1 if cumplio and selva else 0, &"abatidos_selva": n if selva else 0,
		&"noches": 1 if cumplio and d.has("noche") else 0, &"sin_ruido": 1 if cumplio and d.guardias and not j.descubierto else 0}
	for que: StringName in hechos:
		if hechos[que] > 0:
			contar(c, que, hechos[que])
	contar(c, &"metros", j.mejor_tiro)
