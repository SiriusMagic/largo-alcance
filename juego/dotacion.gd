class_name Dotacion
extends RefCounted
## Lo que se lleva a una misión además de lo que va puesto: comida, agua en botellas llenas, medicinas y cargadores llenos para las
## dos armas. Sale del depósito y nunca pasa del peso que aguantas. Lo que falta se dice y, si quieres, se compra.

## Mapa -> [cosa, cuántas]
const LLEVA := {
	&"valle": [[&"botella", 3], [&"racion", 2], [&"barrita", 2], [&"venda", 3], [&"torniquete", 1], [&"pila", 1]],
	&"selva": [[&"botella", 3], [&"racion", 2], [&"barrita", 2], [&"venda", 3], [&"torniquete", 1], [&"purificador", 1], [&"pila", 1]],
	&"nieve": [[&"manta_termica", 1], [&"botella", 3], [&"racion", 3], [&"chocolate", 2], [&"venda", 3], [&"torniquete", 1], [&"pila", 2]]}
## Van si las tienes en el depósito; si no, no se piden.
const GRANADAS: Array = [[&"granada_humo", 2], [&"granada", 1], [&"granada_cegadora", 1]]
const CARGADORES := {&"rifle": 3, &"larga": 4, &"pistola": 2}
## La ropa del paquete Nieve.
const ROPA_NIEVE := {&"torso": &"parka", &"pantalon": &"termico", &"guantes": &"nieve_g", &"botas": &"clavos", &"bajo_casco": &"pasamontanas_n", &"patron": &"nieve"}


## Mete lo que falta. {puestas, faltan: [[id, cuántos]]}: lo que no hay en el depósito.
static func surtir(c: Campana, mapa: StringName) -> Dictionary:
	var inv := c.inventario
	var pre := Preparativos.new(c)
	var r := {"puestas": 0, "faltan": [], "sin_sitio": false}
	# Los envases vacíos se quedan en la base
	for o in inv.todo():
		if o.id == &"botella_vacia":
			inv.pasar(o, c.deposito)
	for ranura: StringName in CARGADORES:
		_municion(c, pre, ranura, r)
	for par: Array in LLEVA[mapa]:
		var id: StringName = par[0]
		var falta: int = par[1] - inv.cuantos(id)
		if id == &"botella":
			falta -= inv.cuantos(&"agua") * 2       # las de un litro valen por dos
		_llevar(c, pre, func(o: Objeto) -> bool: return o.id == id, id, falta, r)
	var sin_pedir := {"puestas": 0, "faltan": [], "sin_sitio": false}
	for par: Array in GRANADAS:
		var id: StringName = par[0]
		_llevar(c, pre, func(o: Objeto) -> bool: return o.id == id, id, par[1] - inv.cuantos(id), sin_pedir)
	r.puestas += sin_pedir.puestas
	return r


static func _llevar(c: Campana, pre: Preparativos, sirve: Callable, id: StringName, falta: int, r: Dictionary) -> void:
	for o: Objeto in c.deposito.todo():
		if falta <= 0:
			break
		if not sirve.call(o):
			continue
		var n := mini(o.cantidad, falta)
		while n > 0 and pre._pesa_de_mas(o, n):
			n -= 1
		if n <= 0:
			r.sin_sitio = true
			return
		var van := pre._a_mano(o, n)
		if van == 0:
			r.sin_sitio = true
			return
		falta -= van
		r.puestas += van
	if falta > 0:
		(r.faltan as Array).append([id, falta])


## Cargadores de repuesto llenos, o balas sueltas si el arma no usa cargador; y la que va puesta, llena.
static func _municion(c: Campana, pre: Preparativos, ranura: StringName, r: Dictionary) -> void:
	var inv := c.inventario
	var a := inv.cargado(ranura)
	if a == null or a.caben() == 0:
		return
	var suyo := a.con_cargador() if a.con_cargador() != &"" else Armeria.cargador_de(a.id)
	var caja: StringName = Objeto.BALAS[a.acepta()[0]].caja
	if Armeria.cargador_de(a.id) == &"":
		cargar(inv, a)
		var hay := 0
		for t: StringName in a.acepta():
			hay += inv.cuantos(Objeto.BALAS[t].caja)
		_llevar(c, pre, func(o: Objeto) -> bool: return o.tipo_de_caja() in a.acepta(), caja, a.caben() * 3 - hay, r)
		return
	var tiene := inv.todo().filter(func(o: Objeto) -> bool: return o.entra_en(a.id)).size()
	var grande := a.caben() > 30
	_llevar(c, pre, func(o: Objeto) -> bool: return o.entra_en(a.id), suyo, (2 if grande else CARGADORES[ranura]) - tiene, r)
	var pide := cargar(inv, a)
	for o in inv.todo():
		if o.entra_en(a.id):
			pide += llenar(inv, o)
	if pide > 0:
		(r.faltan as Array).append([caja, pide])


## Deja el arma lista: primero con balas sueltas, y si no alcanzan, con el cargador más lleno que tengas. Devuelve las que faltaron.
static func cargar(inv: Inventario, a: Objeto) -> int:
	if a == null or a.caben() == 0:
		return 0
	if llenar(inv, a) > 0 and Armeria.cargador_de(a.id) != &"":
		var mejor: Objeto = null
		for o in inv.a_mano():
			if o.entra_en(a.id) and o.balas > (a.balas if mejor == null else mejor.balas):
				mejor = o
		if mejor != null:
			inv.montar(a, mejor)
	return a.caben() - a.balas


## Las armas puestas y los cargadores que llevas para ellas.
static func cargar_lo_puesto(inv: Inventario) -> void:
	var suyas: Array[Objeto] = []
	for ranura: StringName in CARGADORES:
		var a := inv.cargado(ranura)
		if a != null:
			suyas.append(a)
			cargar(inv, a)
	for a in suyas:
		for o in inv.todo():
			if o.entra_en(a.id):
				llenar(inv, o)


## De dónde sale la munición de esa arma: {sueltas, en_cargadores, faltan, caja, lotes, vale}
static func municion_de(c: Campana, a: Objeto) -> Dictionary:
	var r := {"sueltas": 0, "en_cargadores": 0, "faltan": a.caben() - a.balas, "caja": Objeto.BALAS[a.acepta()[0]].caja}
	for o in c.inventario.a_mano():
		if o.tipo_de_caja() in a.acepta():
			r.sueltas += o.cantidad
		elif o.entra_en(a.id):
			r.en_cargadores += o.balas
	var pide: int = r.faltan if r.faltan > 0 else a.caben()
	r["lotes"] = maxi(1, ceili(float(pide) / Campana.lote(r.caja)))
	r["vale"] = (r.lotes as int) * c.precio(r.caja)
	return r


## Llena con lo que haya, sin cambiar lo que ya tiene adentro. Devuelve cuántas balas le faltaron.
static func llenar(inv: Inventario, o: Objeto) -> int:
	var tipos: Array = [o.tiros.back()] if o.balas > 0 else []
	for t: StringName in o.acepta():
		if not t in tipos:
			tipos.append(t)
	for t: StringName in tipos:
		while o.balas < o.caben() and inv.meter_bala(o, t):
			pass
	return o.caben() - o.balas


static func cuesta(c: Campana, faltan: Array) -> int:
	return faltan.reduce(func(n: int, f: Array) -> int: return n + ceili(float(f[1]) / Campana.lote(f[0])) * c.precio(f[0]), 0)


## Compra lo que falta y lo deja en el depósito. Verdadero si alcanzó para todo.
static func comprar(c: Campana, faltan: Array) -> bool:
	for f: Array in faltan:
		for i in ceili(float(f[1]) / Campana.lote(f[0])):
			if not c.comprar(f[0]):
				return false
	return true


static func nombrar(faltan: Array) -> String:
	var lista: Array[String] = []
	for f: Array in faltan.slice(0, 3):
		lista.append("%s%s" % [(Objeto.CATALOGO[f[0]].nombre as String).to_lower(), " ×%d" % f[1] if f[1] > 1 else ""])
	return ", ".join(lista) + (" y %d más" % (faltan.size() - 3) if faltan.size() > 3 else "")


# --- Recarga inteligente ----------------------------------------------------------------------

## Vacía el cargador y lo llena con una trazadora por cada `cada` perforantes. Lo que falte se completa con lo que haya.
## {trazadoras, perforantes, comunes, vacias, sin: qué faltó}
static func mezclar(inv: Inventario, o: Objeto, cada := 4) -> Dictionary:
	var traza := &""
	var perfora := &""
	var comun := &""
	for t: StringName in o.acepta():
		var b: Dictionary = Objeto.BALAS[t]
		if b.has("traza"):
			traza = t
		elif b.get("perfora", false):
			perfora = t
		elif comun == &"":
			comun = t
	while o.balas > 0:
		if not inv.sacar_bala(o):
			break
	var r := {"trazadoras": 0, "perforantes": 0, "comunes": 0, "vacias": 0, "sin": [] as Array[String]}
	for i in o.caben() - o.balas:
		# La trazadora va al final de cada tanda: así la primera que sale enseña el tiro
		var toca := traza if i % (cada + 1) == cada else perfora
		var orden: Array[StringName] = [toca, perfora, comun, traza]
		var puso := false
		for t in orden:
			if t == &"" or not inv.meter_bala(o, t):
				continue
			r[{traza: "trazadoras", perfora: "perforantes", comun: "comunes"}[t]] += 1
			puso = true
			if t != toca:
				var que := ("trazadoras" if toca == traza and traza != &"" else "perforantes")
				if toca != &"" and not que in r.sin:
					(r.sin as Array).append(que)
			break
		if not puso:
			r.vacias += 1
	if traza == &"":
		(r.sin as Array).append("trazadoras de ese calibre")
	if perfora == &"":
		(r.sin as Array).append("perforantes de ese calibre")
	return r
