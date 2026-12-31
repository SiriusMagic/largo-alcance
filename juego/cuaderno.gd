class_name Cuaderno
extends RefCounted
## El cuaderno de tu carrera: cada baja con su fecha, distancia, arma y mapa; cada operación; los encargos que te pagaron y los totales.
## Se guarda con la partida. Las compras y los cobros sueltos siguen en Suministros > Historial.

const CABEN_BAJAS := 400
const CABEN_OPERACIONES := 120
const LUGAR := {&"valle": "Afganistán", &"selva": "Amazonas", &"nieve": "Paso helado"}
const DONDE: Array[String] = ["Al cuerpo", "A la cabeza", "Por la espalda", "Explosión"]
const INSIGNIAS := {&"leyenda_fantasma": "Leyenda Fantasma"}
enum En { CUERPO, CABEZA, FILO, EXPLOSION }


static func _de(c: Campana) -> Dictionary:
	for que: Array in [["bajas", []], ["operaciones", []], ["cuentas", {}]]:
		if not c.cuaderno.has(que[0]):
			c.cuaderno[que[0]] = que[1]
	return c.cuaderno


## Una baja tuya. `metros` negativo es con el cuchillo.
static func baja(c: Campana, metros: int, arma_id: StringName, mapa: StringName, donde: En) -> void:
	var d := _de(c)
	(d.bajas as Array).push_front([c.minutos, metros, arma_id, mapa, donde])
	if d.bajas.size() > CABEN_BAJAS:
		d.bajas.pop_back()
	_sumar(c, "total", 1)
	if donde == En.CABEZA:
		_sumar(c, "cabeza", 1)
	if metros > (d.cuentas.get("record", 0) as int):
		d.cuentas["record"] = metros
		d.cuentas["record_arma"] = arma_id
	var por: Dictionary = d.cuentas.get("armas", {})
	por[arma_id] = por.get(arma_id, 0) + 1
	d.cuentas["armas"] = por


static func _sumar(c: Campana, que: String, n: int) -> void:
	var d: Dictionary = _de(c).cuentas
	d[que] = d.get(que, 0) + n


## Al volver a la base: qué encargo fue y cómo salió.
static func operacion(c: Campana, id: StringName, como: String, bajas_n: int, pago: int, disparos: int, aciertos: int, minutos: int, solo: bool) -> void:
	var d := _de(c)
	(d.operaciones as Array).push_front({"t": c.minutos, "id": id, "nombre": Operaciones.LISTA[id].nombre, "mapa": Operaciones.mapa(id), "como": como, "bajas": bajas_n, "pago": pago, "solo": solo, "dificultad": c.dificultad})
	if d.operaciones.size() > CABEN_OPERACIONES:
		d.operaciones.pop_back()
	_sumar(c, "disparos", disparos)
	_sumar(c, "aciertos", aciertos)
	_sumar(c, "minutos", minutos)
	_sumar(c, "ganado", pago)
	if como == "Cumplida":
		_sumar(c, "cumplidas", 1)
		if solo:
			_sumar(c, "solo", 1)


static func bajas(c: Campana) -> Array:
	return _de(c).bajas


## Especiales son todas las salidas con enemigos; en Mercenario van solo las que te pagaron.
static func operaciones(c: Campana, pagadas: bool) -> Array:
	return (_de(c).operaciones as Array).filter(func(o: Dictionary) -> bool: return Operaciones.LISTA.has(Operaciones.de_ahora(o.id)) and (o.pago > 0 if pagadas else Operaciones.LISTA[Operaciones.de_ahora(o.id)].guardias))


static func fecha(minutos: int) -> String:
	return "Día %d, %02d:%02d" % [minutos / 1440 + 1, (minutos / 60) % 24, minutos % 60]


static func arma(id: StringName) -> String:
	return Objeto.CATALOGO[id].nombre if Objeto.CATALOGO.has(id) else {&"granada": "Granada", &"camioneta": "Camioneta"}.get(id, "—")


## [letrero, valor]
static func datos(c: Campana) -> Array:
	var k: Dictionary = _de(c).cuentas
	var tiros: int = k.get("disparos", 0)
	var preferida := &""
	var por: Dictionary = k.get("armas", {})
	for id: StringName in por:
		if preferida == &"" or por[id] > por[preferida]:
			preferida = id
	var total := maxi(k.get("total", 0), c.cuentas.get(&"abatidos", 0))
	return [["Bajas confirmadas", Hud.miles(total)], ["A la cabeza", Hud.miles(k.get("cabeza", 0))], ["En silencio, con el cuchillo", Hud.miles(c.cuentas.get(&"cuchillo", 0))],
		["Tiro más largo", "%s m%s" % [Hud.miles(k.get("record", 0)), " • " + arma(k.record_arma) if k.has("record_arma") else ""] if k.get("record", 0) > 0 else "—"],
		["Arma con más bajas", "%s • %d" % [arma(preferida), por[preferida]] if preferida != &"" else "—"],
		["Disparos", Hud.miles(tiros)], ["Puntería", "%d %%" % roundi(100.0 * minf(1.0, (k.get("aciertos", 0) as float) / tiros)) if tiros > 0 else "—"],
		["Operaciones cumplidas", Hud.miles(maxi(k.get("cumplidas", 0), c.cuentas.get(&"cumplidas", 0)))], ["De ellas, como lobo solitario", Hud.miles(k.get("solo", 0))],
		["Insignias", ", ".join(c.insignias.map(func(i: StringName) -> String: return INSIGNIAS.get(i, "")))  if not c.insignias.is_empty() else "—"],
		["Ganado en encargos", "$%s" % Hud.miles(k.get("ganado", 0))], ["Tiempo en misión", "%d h %02d min" % [k.get("minutos", 0) / 60, k.get("minutos", 0) % 60]], ["Días desde que empezaste", str(c.dia())]]
