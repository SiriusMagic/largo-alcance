class_name Preparativos
extends RefCounted
## Lo que falta antes de salir, según el encargo: qué del depósito sirve, qué habría que comprar, y las dos cosas hechas
## de una vez. Nada se cobra ni se mueve sin comprobar antes la plata, el peso y que la pieza quepa de verdad.

## En qué orden se atiende cada falta: al comprar, el agua y las vendas van antes que las balas; del depósito, primero las ranuras.
const AL_COMPRAR: Array[StringName] = [&"agua", &"vendas", &"comida", &"municion", &"cargador", &"municion_larga", &"cargador_larga", &"municion_pistola", &"pilas", &"pilas_aa", &"limpieza", &"telemetro", &"placa_frente", &"placa_espalda", &"nocturna"]
const DEL_DEPOSITO: Array[StringName] = [&"telemetro", &"placa_frente", &"placa_espalda", &"nocturna", &"agua", &"vendas", &"comida", &"municion", &"cargador", &"municion_larga", &"cargador_larga", &"municion_pistola", &"pilas", &"pilas_aa", &"limpieza"]

var c: Campana
var inv: Inventario


func _init(campana: Campana) -> void:
	c = campana
	inv = campana.inventario


## Cuánta cura da una unidad: vendas, y lo que hace lo mismo o más.
static func cura(o: Objeto) -> int:
	return {&"venda": 1, &"botiquin": 1, &"primeros_auxilios": 2, &"kit_medico": 3}.get(o.id, 0)


static func litros(o: Objeto) -> int:
	return {&"botella": 1, &"agua": 2}.get(o.id, 0)          # en medios litros


static func alimento(o: Objeto) -> int:
	return 1 if o.dato("comida") != null else 0


## Lo que falta para ese encargo. Cada falta: {clave, texto, faltan, compra, sirve, ranura, tienda}.
## `sirve` dice cuánto cubre una unidad de esa cosa; cero, que no sirve.
func faltas() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var d: Dictionary = Operaciones.LISTA[c.operacion]
	var larga_mision: bool = d.guardias
	_balas_de(&"rifle", lista, larga_mision)
	if not larga_mision:
		return lista                        # en el campo de tiro solo hacen falta balas
	_balas_de(&"larga", lista, true)
	_balas_de(&"pistola", lista, true)
	var hay := func(sirve: Callable) -> int:
		return inv.todo().reduce(func(n: int, o: Objeto) -> int: return n + (sirve.call(o) as int) * o.cantidad, 0)
	var agua: int = hay.call(litros)
	if agua < 2:
		lista.append(_falta(&"agua", "Sin agua" if agua == 0 else "Poca agua", 2 - agua, &"botella", litros))
	var curas: int = hay.call(cura)
	if curas < 2:
		lista.append(_falta(&"vendas", "Sin vendas ni botiquín" if curas == 0 else "Pocas vendas", 2 - curas, &"venda", cura))
	if hay.call(alimento) == 0:
		lista.append(_falta(&"comida", "Sin comida", 1, &"barrita", alimento))
	if inv.visor.objetos.is_empty():
		lista.append(_falta(&"telemetro", "Sin telémetro", 1, &"telemetro_2000" if Operaciones.mapa(c.operacion) != &"selva" else &"telemetro_500", _de_ranura(&"telemetro"), inv.visor))
	elif inv.cuantos(&"pila") == 0:
		lista.append(_falta(&"pilas", "Sin pilas para el telémetro", 1, &"pila", _es(&"pila")))
	if d.has("noche"):
		if inv.nocturnas.objetos.is_empty():
			lista.append(_falta(&"nocturna", "Sin gafas nocturnas", 1, &"gafas_verdes", _de_ranura(&"nocturnas"), inv.nocturnas))
		elif inv.cuantos(&"pila_aa") < 2:
			lista.append(_falta(&"pilas_aa", "Pocas pilas AA para las gafas", 2 - inv.cuantos(&"pila_aa"), &"pila_aa", _es(&"pila_aa")))
	if c.canon < 30.0 and inv.cuantos(&"kit_limpieza") == 0:
		lista.append(_falta(&"limpieza", "El cañón está sucio y se puede trabar", 1, &"kit_limpieza", _es(&"kit_limpieza")))
	for k: Array in [[&"placa_frente", inv.frente], [&"placa_espalda", inv.espalda]]:
		var en: Contenedor = k[1]
		if en.objetos.is_empty() or en.objetos[0].estado <= 0.0:
			lista.append(_falta(k[0], "Sin %s" % en.nombre.to_lower() if en.objetos.is_empty() else "%s rota" % en.nombre, 1, &"placa_ceramica", _de_ranura(&"placa"), en))
	return lista


func _falta(clave: StringName, texto: String, faltan: int, compra: StringName, sirve: Callable, ranura: Contenedor = null) -> Dictionary:
	return {"clave": clave, "texto": texto, "faltan": faltan, "compra": compra, "sirve": sirve, "ranura": ranura,
		"tienda": &"armeria" if Objeto.nuevo(compra).seccion() in [&"municion", &"cargadores"] else &"suministros"}


static func _es(id: StringName) -> Callable:
	return func(o: Objeto) -> int: return 1 if o.id == id else 0


static func _de_ranura(cual: StringName) -> Callable:
	return func(o: Objeto) -> int: return 1 if o.dato("ranura") == cual and o.estado > 0.0 else 0


## Balas y cargador de repuesto del arma que llevas ahí.
func _balas_de(arma: StringName, lista: Array[Dictionary], larga_mision: bool) -> void:
	var a := inv.cargado(arma)
	if a == null or a.caben() == 0:
		return
	var reserva := inv.balas(arma)
	var quiere := 10 if not larga_mision else (a.caben() if arma == &"pistola" else maxi(20, a.caben()))
	var tiene := reserva + a.balas
	var sufijo := "" if arma == &"rifle" else "_" + String(arma)
	var nombre := a.nombre()
	if tiene < quiere:
		var texto := "%s sin balas" % nombre if tiene == 0 else "%s con pocas balas: %d" % [nombre, tiene]
		if arma == &"rifle" and tiene == 0:
			texto = "Rifle sin munición"
		var tipos := a.acepta()
		lista.append(_falta(StringName("municion" + sufijo), texto, quiere - tiene, Objeto.BALAS[tipos[0]].caja,
			func(o: Objeto) -> int: return 1 if o.tipo_de_caja() in tipos else 0))
	if larga_mision and arma != &"pistola" and Armeria.cargador_de(a.id) != &"" and not inv.todo().any(func(o: Objeto) -> bool: return o.entra_en(a.id)):
		lista.append(_falta(StringName("cargador" + sufijo), "%s sin cargador de repuesto" % nombre, 1, Armeria.cargador_de(a.id),
			func(o: Objeto) -> int: return 1 if o.entra_en(a.id) else 0))


# --- Del depósito, gratis -----------------------------------------------------------------

## Lo guardado que sirve para esa falta, lo mejor primero: el cargador con más balas, lo menos gastado, lo de más carga.
func candidatos(f: Dictionary) -> Array[Objeto]:
	var lista: Array[Objeto] = []
	for o in c.deposito.todo():
		if (f.sirve.call(o) as int) > 0:
			lista.append(o)
	lista.sort_custom(func(a: Objeto, b: Objeto) -> bool:
		if a.balas != b.balas:
			return a.balas > b.balas
		var pa: float = a.estado * (a.dato("protege", 1.0) as float)
		var pb: float = b.estado * (b.dato("protege", 1.0) as float)
		if pa != pb:
			return pa > pb
		if a.dato("alcance") != null:
			return a.dato("alcance") > b.dato("alcance", 0.0)
		return a.id == f.compra and b.id != f.compra)
	return lista


func en_deposito(f: Dictionary) -> int:
	return candidatos(f).reduce(func(n: int, o: Objeto) -> int: return n + (f.sirve.call(o) as int) * o.cantidad, 0)


static func _por_orden(lista: Array, orden: Array[StringName]) -> Array:
	var fila := lista.duplicate()
	fila.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return orden.find(a.clave) < orden.find(b.clave))
	return fila


## Saca del depósito lo que falta y lo acomoda. Con `probar`, solo dice qué pasaría. {puestos, quedan: textos de lo que no cupo}
func equipar(lista: Array, probar := false) -> Dictionary:
	var foto := inv._foto(_todo())
	var puestos := 0
	var quedan: Array[String] = []
	for f: Dictionary in _por_orden(lista, DEL_DEPOSITO):
		var faltan: int = f.faltan
		var hubo := false
		for o in candidatos(f):
			if faltan <= 0:
				break
			hubo = true
			var cubre: int = f.sirve.call(o)
			if f.ranura != null:
				if _pesa_de_mas(o, 1):
					continue
				if inv.cambiar_pieza(o, f.ranura):
					faltan -= cubre
					puestos += 1
				continue
			var n := mini(o.cantidad, ceili(faltan / float(cubre)))
			while n > 0 and _pesa_de_mas(o, n):
				n -= 1
			var van := _a_mano(o, n)
			faltan -= van * cubre
			puestos += 1 if van > 0 else 0
		if hubo and faltan > 0 and en_deposito(f) > 0:
			quedan.append(Objeto.CATALOGO[f.compra].nombre)
	if probar:
		inv._volver(foto)
	else:
		llenar_cargadores()
	return {"puestos": puestos, "quedan": quedan}


func _pesa_de_mas(o: Objeto, n: int) -> bool:
	return inv.kilos() + o.kilos() * n / o.cantidad > inv.limite()


## Bolsillos y chaleco primero, luego la mochila. Devuelve cuántas entraron.
func _a_mano(o: Objeto, n: int) -> int:
	var van := 0
	for en: Contenedor in [inv.bolsillos, inv.chaleco, inv.mochila]:
		if van < n and inv.contenedor_de(o) != null and inv.contenedor_de(o) != en:
			van += inv.pasar(o, en, n - van)
			if inv.contenedor_de(o) == en:
				break
	return van


## Los cargadores de repuesto a medias se llenan con las balas sueltas que llevas.
func llenar_cargadores() -> void:
	for arma: StringName in [&"rifle", &"larga", &"pistola"]:
		var a := inv.cargado(arma)
		if a == null:
			continue
		for o in inv.todo():
			if o.entra_en(a.id):
				for tipo: StringName in o.acepta():
					while o.balas < o.caben() and inv.cuantos(Objeto.BALAS[tipo].caja) > 0:
						if not inv.meter_bala(o, tipo, inv.todo().filter(func(p: Objeto) -> bool: return p.tipo_de_caja() == tipo)[0]):
							break


func _todo() -> Array:
	return inv.sitios() + [c.deposito] + c.deposito.objetos.map(func(o: Objeto) -> Contenedor: return o.dentro)


# --- De la tienda ----------------------------------------------------------------------------

## Cuántos pedidos hacen falta de eso, sin contar lo que ya está guardado.
func pedidos(f: Dictionary) -> int:
	var faltan := (f.faltan as int) - en_deposito(f)
	var cubre: int = (f.sirve.call(Objeto.nuevo(f.compra)) as int) * Campana.lote(f.compra)
	return maxi(0, ceili(faltan / float(cubre)))


func cuesta(f: Dictionary) -> int:
	return pedidos(f) * c.precio(f.compra)


## Lo que pesa ese pedido entero.
func pesa(f: Dictionary) -> float:
	return pedidos(f) * _recien(f.compra).kilos()


## Como viene de la tienda: las armas con su cargador, los cargadores sueltos vacíos.
static func _recien(id: StringName) -> Objeto:
	var o := Objeto.nuevo(id, Campana.lote(id))
	if o.caben() > 0 and not o.es_arma():
		o.tiros.clear()
	return o


## Compra todo lo que falta y no está guardado, por orden y pieza por pieza: solo cobra lo que alcanza, no te pasa de peso y
## de verdad entró. Con `probar`, no toca ni cobra nada.
## {gasto, compradas, completo, sin_plata, sin_sitio, al_deposito}
func comprar(lista: Array, probar := false) -> Dictionary:
	var foto := inv._foto(_todo())
	var r := {"gasto": 0, "compradas": 0, "completo": true, "sin_plata": false, "sin_sitio": false, "al_deposito": 0}
	for f: Dictionary in _por_orden(lista, AL_COMPRAR):
		for i in pedidos(f):
			var vale := c.precio(f.compra)
			if c.presupuesto - (r.gasto as int) < vale:
				r.sin_plata = true
				r.completo = false
				break
			var o := _recien(f.compra)
			var antes := inv._foto(_todo())
			if inv.kilos() + o.kilos() > inv.limite() or not _acomodar(o, f, r):
				inv._volver(antes)
				r.sin_sitio = true
				r.completo = false
				break
			r.gasto += vale
			r.compradas += 1
			if not probar:
				c.anotar("Pediste %s%s" % [o.dato("nombre"), " ×%d" % Campana.lote(f.compra) if Campana.lote(f.compra) > 1 else ""], -vale)
	if probar:
		inv._volver(foto)
	else:
		c.presupuesto -= r.gasto
		llenar_cargadores()
	return r


## Al equipo: chaleco y bolsillos, luego mochila. Si solo entra una parte del lote, el resto va al depósito.
func _acomodar(o: Objeto, f: Dictionary, r: Dictionary) -> bool:
	if f.ranura != null:
		return c.deposito.guardar(o) and inv.cambiar_pieza(o if c.deposito.objetos.has(o) else candidatos(f)[0], f.ranura)
	var son := o.cantidad
	for en: Contenedor in [inv.chaleco, inv.bolsillos, inv.mochila]:
		if en.guardar(o):
			return true
	if o.cantidad == son or not c.deposito.guardar(o):
		return false
	r.al_deposito += 1
	return true


# --- El paquete guardado --------------------------------------------------------------------------

## Lo que te falta para ir como en ese paquete.
func faltas_de(kit: Dictionary) -> Array[Dictionary]:
	var pide := {}
	var ranuras := {}
	var sitios := inv.propios() + inv.ranuras()
	for p: Array in kit.piezas:
		var id: StringName = p[1].id
		if sitios[p[0]].ranura != &"":
			if sitios[p[0]].objetos.is_empty():
				ranuras[sitios[p[0]]] = id
		else:
			pide[id] = pide.get(id, 0) + p[1].n
	var lista: Array[Dictionary] = []
	for en: Contenedor in ranuras:
		lista.append(_falta(&"telemetro", en.nombre, 1, ranuras[en], _es(ranuras[en]), en))
	for id: StringName in pide:
		if inv.cuantos(id) < pide[id]:
			lista.append(_falta(&"agua", Objeto.CATALOGO[id].nombre, pide[id] - inv.cuantos(id), id, _es(id)))
	return lista


## Repone el último paquete guardado; sin paquetes, lo de las alertas.
func rellenar() -> Dictionary:
	return equipar(faltas() if c.kits.is_empty() else faltas_de(c.kits.back()))
