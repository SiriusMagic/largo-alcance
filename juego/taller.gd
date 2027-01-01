class_name Taller
extends Ropero
## La armería: todas tus armas a la izquierda, la elegida sobre la mesa con sus piezas señaladas, y a la derecha lo que se puede
## hacer. Al tocar una pieza salen sus opciones: las tuyas se ponen de una vez y las demás se compran ahí mismo.

## Pieza del rifle -> cómo se llama y dónde está en el modelo
const DEL_RIFLE := {&"mira": "Mira", &"montura": "Montura", &"bipode": "Bípode", &"boca": "Supresor"}

var arma_vista: Objeto               ## la que está en la mesa
var pieza := &""                     ## la pieza abierta
var elegida := &""                   ## la opción que no tienes, a punto de comprarse
var de_aspecto := false              ## la lengüeta: piezas o apariencia
var aparte := &""                    ## de la apariencia, lo abierto: camo, amuleto, reticula o calco_0 … calco_3


## Las llena Personalizar.
func _lenguetas(_x: float) -> void:
	pass


func _apariencia(_medio: Rect2, _der: Rect2) -> void:
	pass


func _es_de_fuego(o: Objeto) -> bool:
	return o.es_arma() and Armeria.ARMAS[o.id].ranura in [&"principal", &"larga", &"pistola"]


## Las puestas primero, luego las guardadas.
func mis_armas() -> Array[Objeto]:
	var inv := juego.inventario
	var lista_a: Array[Objeto] = []
	for c: Contenedor in [inv.arnes, inv.colgada, inv.pistolera]:
		lista_a.append_array(c.objetos)
	for o in inv.todo() + _c.deposito.todo():
		if _es_de_fuego(o):
			lista_a.append(o)
	# Solo las marcadas con cualquiera de las dos estrellas y, siempre, las puestas
	if not ver_todo:
		return lista_a.filter(func(o: Objeto) -> bool: return o.id in _c.vitrina or o.id in _c.favoritos or puesta_en_mi(o))
	return lista_a


func puesta_en_mi(o: Objeto) -> bool:
	return o in juego.inventario.arnes.objetos or o in juego.inventario.colgada.objetos or o in juego.inventario.pistolera.objetos


func ver_arma(o: Objeto) -> void:
	arma_vista = o
	pieza = &""
	elegida = &""
	_pedir_acabados()
	juego.campamento.mostrar_arma(o)


func _acabado(o: Objeto) -> StringName:
	return o.acabado if o.acabado != &"" else &"fabrica"


func _pedir_acabados() -> void:
	pass


## Qué se le puede cambiar: [id, nombre, cómo está, punto en el arma, arriba, de 0 a 100]
func piezas_de(o: Objeto) -> Array:
	var d: Dictionary = Armeria.ARMAS[o.id]
	var inv := juego.inventario
	var mia := puesta_en_mi(o)
	var lista_p: Array = []
	var principal: bool = d.ranura == &"principal"
	var corta: bool = d.ranura == &"pistola"
	var boca: float = Armeria.FORMAS[o.id].boca if principal else 0.0
	lista_p.append([&"cerrojo", "Cerrojo" if principal and Armeria.de_cerrojo(o.id) else "Mecanismo", "%d %%" % roundi(o.cerrojo), Vector3(-0.03, 0.33, 0.012) if principal else (Vector3(0, 0.05, 0.030) if corta else Vector3(0, 0.22, 0.02)), true, o.cerrojo])
	if principal:
		lista_p.append([&"mira", "Mira", _nombre_corto(o.mira), Vector3(0, 0.200, 0.135) if o.mira == &"" or o.de_aumento() else Vector3(0, 0.200, 0.085), true, 100.0 if o.mira != &"" else 0.0])
		lista_p.append([&"montura", "Montura", _nombre_corto(o.montura), Vector3(0, 0.265, 0.050), false, 100.0 if o.montura != &"" else 0.0])
		lista_p.append([&"bipode", "Bípode", _nombre_corto(o.bipode), Vector3(0.02, -0.235, -0.060), false, 100.0])
		if Armeria.admite(o.id, &"boca"):
			lista_p.append([&"boca", "Supresor", "ninguno" if o.boca == &"" else "gastado %d %%" % roundi(o.supresor), Vector3(0, boca - 0.09, 0.02), true, 100.0 - (o.supresor if o.boca != &"" else 0.0)])
	elif not Miras.de(o.id).is_empty():
		var s := Miras.sitio(o.id)
		lista_p.append([&"mira", "Mira", "de fábrica" if o.mira == &"" else _nombre_corto(o.mira), Vector3(0, s.x, s.y + 0.03), true, 100.0])
	if principal and mia and o.de_aumento():
		lista_p.append([&"malla", "Lente", "malla puesta" if not inv.malla.objetos.is_empty() else ("rejilla puesta" if _ropa().puesto[&"rejilla"] else "sin malla"), Vector3(0, 0.02, 0.120), true, 100.0])
		lista_p.append([&"clip", "Visor", _corto_de(inv.clip) if not inv.clip.objetos.is_empty() else "ninguno", Vector3(0, -0.06, 0.110), true, 100.0])
	lista_p.append([&"acabado", "Acabado", Vestuario.PIEZAS[_acabado(o)].nombre if o.camo == &"" else Apariencia.CAMUFLAJES[o.camo][0], Vector3(0, 0.57, -0.02) if not corta else Vector3(0, 0.065, -0.070), false, 100.0])
	if Armeria.cargador_de(o.id) != &"":
		lista_p.append([&"cargador", "Cargador", "%d balas" % o.caben(), Vector3(0, 0.17, -0.10) if principal else (Vector3(0, 0.080, -0.105) if corta else Vector3(0, 0.11, -0.13)), false, 100.0])
	if mia and (principal or Armeria.lleva_laser(o.id)):
		lista_p.append([&"laser", "Láser", _corto_de(inv.laser) if not inv.laser.objetos.is_empty() else "ninguno", Vector3(0.034, -0.190, 0.004) if principal else Vector3(0.034, -0.10, 0.006), false, 100.0])
	lista_p.append([&"canon", "Cañón", "%s • limpio %d %%" % [["corto", "normal", "largo"][o.largo + 1], roundi(o.canon)], Vector3(0, boca * 0.72, 0) if principal else (Vector3(0, -0.10, 0.022) if corta else Vector3(0, minf(-0.10, EnMano.boca_de(o.id) * 0.7), 0)), false, o.canon])
	return lista_p


func _nombre_corto(id: StringName) -> String:
	return "ninguna" if id == &"" else Objeto.CATALOGO[id].corto


func _corto_de(c: Contenedor) -> String:
	return {&"clip_verde": "fósforo verde", &"clip_blanco": "fósforo blanco", &"clip_termico": "térmico", &"laser_rojo": "rojo", &"laser_ir": "infrarrojo"}.get(c.objetos[0].id, c.objetos[0].nombre())


## Cuántos de esos tienes guardados o encima, sin contar lo que está montado.
## Si hay varios, el que esté en mejor estado.
func tengo_suelto(id: StringName) -> Objeto:
	var mejor: Objeto = null
	for o in juego.inventario.todo() + _c.deposito.todo():
		if o.id == id and (mejor == null or o.estado > mejor.estado):
			mejor = o
	return mejor


## Seis números de 0 a 100 para comparar. `cambio`: una pieza distinta de la que tiene, por probar.
const NUMEROS: Array[String] = ["DAÑO", "CADENCIA", "PRECISIÓN", "MOVILIDAD", "ALCANCE", "CONTROL"]

## Lo que suma cada una a la precisión de un rifle
const MIRA_SUMA := {&"hierro": -12.0, &"punto_rojo": -8.0, &"mira_8": 9.0, &"mira_4": 6.0, &"mira_110": 8.0, &"mira_525": 14.0, &"mira_636": 17.0}

func numeros(o: Objeto, cambio := {}) -> Array[int]:
	var largo: int = cambio.get(&"largo", o.largo)
	var d := Apariencia.con_canon(Armeria.ARMAS[o.id], largo)
	var principal: bool = d.ranura == &"principal"
	var con := func(que: StringName) -> StringName: return cambio.get(que, o.get(que))
	var kilos := o.kilos() + (Apariencia.KILOS[largo] as float) - (Apariencia.KILOS[o.largo] as float)
	for que in Objeto.PIEZAS:
		if cambio.has(que):
			kilos += (Objeto.CATALOGO[cambio[que]].kilos if cambio[que] != &"" else 0.0) - (Objeto.CATALOGO[o.get(que)].kilos if o.get(que) != &"" else 0.0)
	if cambio.has(&"cargador"):
		kilos += Armeria.CARGADORES[cambio[&"cargador"]].kilos - Armeria.CARGADORES[o.con_cargador()].kilos
	var precision := 0.0
	var alcance := 0.0
	var control := 0.0
	if principal:
		precision = 72.0 + (MIRA_SUMA.get(con.call(&"mira"), 0.0) as float) + (5.0 if con.call(&"bipode") != &"" else 0.0)
		alcance = 88.0 + ((d.get("fuerte", 1.0) as float) - 1.0) * 14.0
		control = 92.0 - 27.0 * (d.salto as float) + (9.0 if con.call(&"bipode") != &"" else 0.0)
	else:
		precision = 92.0 - 2300.0 * (d.get("abre", 0.02) as float) * (Miras.CIERRA.get(con.call(&"mira"), 1.0) as float)
		alcance = 12.0 + 0.16 * (d.get("alcance", 60.0) as float)
		control = 96.0 - 1700.0 * (d.salto as float)
	var lista_n: Array[int] = []
	for v: float in [30.0 + 60.0 * minf(1.0, d.fuerza) + (8.0 if d.fuerte > 1.55 else 0.0), remap(log(d.cada as float), log(2.4), log(0.10), 12.0, 97.0), precision, 101.0 - kilos * 7.2, alcance, control]:
		lista_n.append(clampi(roundi(v), 4, 99))
	return lista_n


## Las barras, de dos en dos. Con `nuevos`, lo que mejora en verde y lo que empeora en rojo.
func _barras(p: Vector2, ancho: float, son: Array[int], nuevos: Array[int] = []) -> float:
	var w := (ancho - 26) * 0.5
	for i in NUMEROS.size():
		var c := p + Vector2((i % 2) * (w + 26), (i / 2) * 54)
		var va := nuevos[i] if not nuevos.is_empty() else son[i]
		var color := LETRA if va == son[i] else (VERDE if va > son[i] else LED)
		_texto_en(NUMEROS[i], c, 19, APAGADO)
		_texto_der(str(va), c + Vector2(w, 0), 23, color)
		var riel := Rect2(c + Vector2(0, 17), Vector2(w, 7))
		draw_rect(riel, Color(1, 1, 1, 0.13))
		draw_rect(Rect2(riel.position, Vector2(w * mini(va, son[i]) / 100.0, 7)), LETRA)
		if va != son[i]:
			draw_rect(Rect2(riel.position + Vector2(w * mini(va, son[i]) / 100.0, 0), Vector2(w * absi(va - son[i]) / 100.0, 7)), color)
	return p.y + 3 * 54


## Lo que cambiaría en los números si le pones esa opción.
func _con_opcion(id: StringName) -> Dictionary:
	match pieza:
		&"canon": return {&"largo": Apariencia.LARGOS[id]}
		&"cargador": return {&"cargador": id}
		&"mira", &"montura", &"bipode", &"boca": return {pieza: &"" if id == &"nada" else (&"supresor" if id == &"supresor_nuevo" else id)}
	return {}


## [id, nombre, dato, puesta, tuya, precio]
func opciones_de(cual: StringName) -> Array:
	var o := arma_vista
	var inv := juego.inventario
	var lista_o: Array = []
	match cual:
		&"canon":
			for id: StringName in Apariencia.CANONES:
				var k: Array = Apariencia.CANONES[id]
				lista_o.append([id, k[0], Apariencia.ventajas(o.id, id), o.largo == Apariencia.LARGOS[id], true, 0])
		&"cargador":
			for id: StringName in Armeria.cargadores_de(o.id):
				var k: Dictionary = Armeria.CARGADORES[id]
				lista_o.append([id, k.nombre, "%d balas • %s kg vacío" % [k.caben, _centesimas(k.kilos)], o.con_cargador() == id, tengo_suelto(id) != null, _c.precio(id)])
		&"acabado":
			for id: StringName in Vestuario.de_ranura(&"arma"):
				var p: Dictionary = Vestuario.PIEZAS[id]
				lista_o.append([id, p.nombre, "Brilla %s" % ("poco" if p.brillo < 10 else "algo") if p.brillo > 0 else "No brilla", _acabado(o) == id and elegida != id, _ropa().es_mia(id), p.precio])
		&"clip", &"laser", &"malla":
			var c: Contenedor = {&"clip": inv.clip, &"laser": inv.laser, &"malla": inv.malla}[cual]
			for id: StringName in Objeto.CATALOGO:
				if Objeto.CATALOGO[id].get("ranura") == cual:
					lista_o.append([id, Objeto.CATALOGO[id].nombre, Objeto.CATALOGO[id].hace_ver, Inventario.en_ranura(c) == id, tengo_suelto(id) != null, _c.precio(id)])
			if cual == &"malla":
				lista_o.append([&"rejilla", "Rejilla antirreflejo", "Corta un poco el brillo del lente", _ropa().puesto[&"rejilla"], true, 0])
			if not c.objetos.is_empty():
				lista_o.append([&"nada", "Quitar", "Vuelve al depósito", false, true, 0])
		&"mira", &"montura", &"bipode", &"boca":
			var principal: bool = Armeria.ARMAS[o.id].ranura == &"principal"
			if not principal:
				# La de fábrica siempre está: es gratis volver a ella
				lista_o.append([&"nada", Miras.de_fabrica(o.id), "La que trae", o.mira == &"", true, 0])
			for id: StringName in (Objeto.CATALOGO.keys() if principal else Array(Miras.de(o.id))):
				if Objeto.CATALOGO[id].get("pieza") == cual and (cual != &"mira" or Miras.admite(o.id, id)):
					lista_o.append([id, Objeto.CATALOGO[id].nombre, Objeto.CATALOGO[id].hace_ver, o.get(cual) == id, tengo_suelto(id) != null, _c.precio(id)])
			if o.get(cual) != &"" and principal:
				if cual == &"boca" and o.supresor >= 1.0:
					var otro := tengo_suelto(&"supresor")
					lista_o.append([&"supresor_nuevo", "Cambiarlo por uno nuevo", "El tuyo está gastado al %d %%" % roundi(o.supresor), false, otro != null and otro.estado > 99.0, _c.precio(&"supresor")])
				lista_o.append([&"nada", "Quitar", "Vuelve al depósito", false, true, 0])
	return lista_o


func tocar_pieza(cual: StringName) -> void:
	elegida = &""
	if cual == &"cerrojo":
		pieza = &""
		_limpiar()
		return
	pieza = &"" if pieza == cual else cual
	corrido[&"opciones"] = 0.0
	juego.campamento.mostrar_arma(arma_vista)


func tocar_opcion(id: StringName) -> void:
	for d: Array in opciones_de(pieza):
		if d[0] != id:
			continue
		if d[3] and id != &"rejilla":
			elegida = &""
			juego.campamento.mostrar_arma(arma_vista)
			return
		if d[4]:
			elegida = &""
			_montar(id)
		else:
			elegida = id
			juego.campamento.mostrar_arma(arma_vista, id if pieza == &"acabado" else &"")


func _montar(id: StringName) -> void:
	var o := arma_vista
	var inv := juego.inventario
	match pieza:
		&"canon":
			o.largo = Apariencia.LARGOS[id]
		&"cargador":
			inv.montar(o, tengo_suelto(id))
		&"acabado":
			o.acabado = id
		&"mira", &"montura", &"bipode", &"boca":
			if not _montar_pieza(o, pieza, id):
				return
		_:
			var c: Contenedor = {&"clip": inv.clip, &"laser": inv.laser, &"malla": inv.malla}[pieza]
			if id == &"rejilla":
				_ropa().puesto[&"rejilla"] = not _ropa().puesto[&"rejilla"]
			elif id == &"nada":
				if not al_deposito(c.objetos[0]):
					return
			elif not inv.cambiar_pieza(tengo_suelto(id), c):
				avisar(SIN_SITIO, LED)
				return
	juego.sonar(&"recarga_corta", -8.0)
	avisar("Listo: %s" % ("quitado" if id == &"nada" else "puesto"), VERDE)
	vestir()
	juego.campamento.mostrar_arma(o)
	_c.guardar()


## Pone, cambia o quita una pieza del rifle. Lo que sale vuelve al depósito. Falso, y todo igual, si no se puede.
func _montar_pieza(o: Objeto, cual: StringName, id: StringName) -> bool:
	var con_anillas: bool = Armeria.ARMAS[o.id].ranura == &"principal"
	if con_anillas and cual == &"mira" and Miras.de_aumento(id) and o.montura == &"":
		avisar("Primero ponle la montura", AMBAR)
		return false
	if cual == &"montura" and id == &"nada" and o.de_aumento():
		avisar("Quita primero la mira", AMBAR)
		return false
	var entra: Objeto = null if id == &"nada" else tengo_suelto(&"supresor" if id == &"supresor_nuevo" else id)
	if o.get(cual) != &"":
		var sale := Objeto.nuevo(o.get(cual))
		if cual == &"boca":
			sale.estado = 100.0 - o.supresor
		if not _c.deposito.guardar(sale):
			avisar(SIN_SITIO + " en el depósito", LED)
			return false
	o.set(cual, &"" if entra == null else entra.id)
	if cual == &"boca":
		o.supresor = 0.0 if entra == null else 100.0 - entra.estado
	if entra != null:
		juego.inventario.gastar_de(entra)
	return true


func comprar_opcion() -> void:
	var id := elegida
	var cuanto := 0
	for d: Array in opciones_de(pieza):
		if d[0] == id:
			cuanto = d[5]
	if _c.presupuesto < cuanto:
		avisar("No alcanza el presupuesto", LED)
		return
	if pieza == &"acabado":
		_c.comprar_ropa(id)
	elif not _c.comprar(&"supresor" if id == &"supresor_nuevo" else id):
		avisar(SIN_SITIO + " en el depósito", LED)
		return
	elegida = &""
	_montar(id)


func _limpiar() -> void:
	var o: Objeto = arma_vista if arma_vista != null else juego.inventario.cargado(juego.inventario.primera())
	if o == null:
		return
	if o.canon > 97.0 and o.cerrojo > 97.0:
		avisar("Esa arma ya está limpia")
		return
	if not juego.inventario.gastar(&"kit_limpieza"):
		avisar("No te quedan kits de limpieza: pide uno", AMBAR)
		return
	empezar("Limpiando %s" % o.nombre().to_lower(), 3.0, func() -> void:
		o.canon = 100.0
		o.cerrojo = 100.0
		_c.pasar(25)
		juego.sonar(&"cerrojo", -6.0)
		_c.guardar()
		avisar("Limpia y aceitada", VERDE))


func ranura_de(o: Objeto) -> StringName:
	if o in juego.inventario.arnes.objetos:
		return &"primaria"
	if o in juego.inventario.colgada.objetos:
		return &"trasera"
	return {&"principal": &"primaria", &"larga": &"trasera", &"pistola": &"pistola"}[Armeria.ARMAS[o.id].ranura]


# --- Dibujo ---------------------------------------------------------------------------

func _taller() -> void:
	var camp := juego.campamento
	var armas := mis_armas()
	if armas.is_empty():
		arma_vista = null
	elif arma_vista == null or not arma_vista in armas:
		ver_arma(armas[0])
	var m := _margen.x
	var izq := 316.0
	var der := 440.0
	draw_rect(Rect2(0, 84, m + izq + 16, size.y - 84), Color(0.05, 0.06, 0.07, 0.86))
	# Mis armas
	var dentro := Rect2(m, 148, izq - 14, size.y - 148 - 36 - 84)
	var h := 128.0
	var sube := lista(&"mis_armas", dentro, armas.size() * (h + 8))
	for i in armas.size():
		var o := armas[i]
		var caja := Rect2(m, dentro.position.y + i * (h + 8) - sube, dentro.size.x, h)
		if caja.end.y < dentro.position.y or caja.position.y > dentro.end.y:
			continue
		var id := StringName("miarma_%d" % i)
		boton(id, caja, "", o == arma_vista)
		_recortes[id] = dentro
		_foto_en(Maquetas.clave(o), Rect2(caja.position + Vector2(12, 26), Vector2(caja.size.x - 24, 62)))
		_texto_max_izq(o.nombre(), caja.position + Vector2(12, 18), 21, LETRA, caja.size.x - 100)
		_estrellas(o.id, Vector2(caja.end.x - 60, caja.position.y + 22), 10, dentro)
		_texto_max_izq(Armeria.modo(o.id, o.auto), Vector2(caja.position.x + 12, caja.end.y - 17), 19, HUESO, caja.size.x * 0.6)
		var sucia := minf(o.canon, o.cerrojo)
		_texto_der("PUESTA" if puesta_en_mi(o) else ("SUCIA" if sucia < 40.0 else "guardada"), Vector2(caja.end.x - 12, caja.end.y - 17), 19, NARANJA if puesta_en_mi(o) else (AMBAR if sucia < 40.0 else APAGADO))
	draw_rect(Rect2(0, 84, m + izq + 14, 62), Color(0.05, 0.06, 0.07, 1))
	draw_rect(Rect2(0, dentro.end.y + 2, m + izq + 14, 200), Color(0.05, 0.06, 0.07, 1))
	_texto_en("Mis armas", Vector2(m, 118), 28, LETRA)
	boton(&"ver_todo", Rect2(m + izq - 14 - 140, 96, 140, 44), "Con estrella" if ver_todo else "Ver todas", ver_todo, 21)
	if not ver_todo and not armas.any(func(a: Objeto) -> bool: return not puesta_en_mi(a)):
		var y := dentro.position.y + armas.size() * (h + 8) + 26
		parrafo("Aquí salen las que llevas puestas y las que marques con una estrella. Toca «Ver todas» para marcar otras.", Vector2(m + 6, y), izq - 30, 21)
	boton(&"comprar_arma", Rect2(m, size.y - 36 - 68, izq - 14, 68), "Comprar otra", false, 25)
	if arma_vista == null:
		_texto("No llevas armas puestas: toca «Ver todas» y elige una", Vector2((m + izq + size.x) * 0.5, size.y * 0.5), 28, APAGADO)
		return
	# Las piezas, arriba y abajo del arma
	var o := arma_vista
	_lenguetas(m + izq + 26)
	var medio := Rect2(m + izq + 104, 104, size.x - m * 2 - izq - der - 132, size.y - 140)
	if de_aspecto:
		_apariencia(medio, Rect2(size.x - m - der, 104, der, size.y - 140))
		if aparte == &"":
			var quien := Rect2(size.x - m - der, 104, der, size.y - 140)
			panel(quien, 0.95)
			_panel_arma(quien, o)
		return
	var piezas := piezas_de(o)
	for arriba: bool in [true, false]:
		var fila := piezas.filter(func(p: Array) -> bool: return p[4] == arriba)
		fila.sort_custom(func(a: Array, b: Array) -> bool: return camp.en_rifle(a[3]).x < camp.en_rifle(b[3]).x)
		var paso := medio.size.x / fila.size()
		for i in fila.size():
			var p: Array = fila[i]
			var w := minf(paso - 14, 300.0)
			var caja := Rect2(medio.position.x + (i + 0.5) * paso - w * 0.5, medio.position.y + (0.0 if arriba else medio.size.y - 96.0), w, 84)
			var punto := camp.en_rifle(p[3])
			draw_line(punto, Vector2(clampf(punto.x, caja.position.x + 14, caja.end.x - 14), caja.end.y if arriba else caja.position.y), Color(NARANJA if pieza == p[0] else LETRA, 0.65), 2, true)
			draw_circle(punto, 7, NARANJA if pieza == p[0] else LETRA)
			boton(StringName("pieza_" + p[0]), caja, "", pieza == p[0])
			_texto_max_izq(p[1], caja.position + Vector2(16, 25), 24, LETRA, w - 28)
			_texto_max_izq(p[2], caja.position + Vector2(16, 59), 21, APAGADO if p[5] > 50.0 else (AMBAR if p[5] > 30.0 else LED), w - 28)
	var panel_d := Rect2(size.x - m - der, 104, der, size.y - 140)
	panel(panel_d, 0.95)
	if pieza == &"":
		_panel_arma(panel_d, o)
	else:
		_panel_opciones(panel_d)


func _panel_arma(p: Rect2, o: Objeto) -> void:
	var d: Dictionary = Armeria.ARMAS[o.id]
	var x := p.position.x + 26
	var y := p.position.y + 40
	var w := p.size.x - 52
	_texto_max_izq(o.nombre(), Vector2(x, y), 31, LETRA, w)
	draw_line(Vector2(x, y + 28), Vector2(x + w, y + 28), LINEA, 1)
	y = _barras(Vector2(x, y + 54), w, numeros(o)) + 6
	var lento := 1.0 + 0.8 * maxf(0.0, (50.0 - o.cerrojo) / 50.0)
	var hay := {}
	for k in juego.inventario.a_mano():
		hay[k.id] = hay.get(k.id, 0) + k.cantidad
	for f: Array in [["Calibre", Objeto.BALAS[o.acepta()[0]].nombre, LETRA], ["Balas", "%d de %d" % [o.balas, o.caben()], LETRA if o.balas > 0 else LED], ["Pesa", "%s kg" % decimal(o.kilos()), LETRA],
			["Se traba" if lento < 1.05 else "Va lenta", "sí, límpiala" if o.canon < 30.0 or lento > 1.05 else "no", AMBAR if o.canon < 30.0 or lento > 1.05 else LETRA], ["Kits de limpieza", "×%d" % hay.get(&"kit_limpieza", 0), LETRA if hay.get(&"kit_limpieza", 0) > 0 else LED]]:
		_texto_en(f[0], Vector2(x, y), 24, APAGADO)
		_texto_der(f[1], Vector2(x + w, y), 25, f[2])
		y += 36
	var b := p.end.y - 26 - 4 * 78 + 8
	if o.caben() > 0:
		var m := Dotacion.municion_de(_c, o)
		var arriba := b - 78 * (2 if d.has("selector") else 1)
		boton(&"municion", Rect2(x, arriba, w, 70), texto_municion(o), m.faltan > 0, 25)
		_texto_max("En el depósito y encima: %d sueltas, %d en cargadores" % [m.sueltas, m.en_cargadores], Vector2(x + w * 0.5, arriba - 18), 20, APAGADO, w)
	var mia := puesta_en_mi(o)
	if d.has("selector"):
		boton(&"taller_modo", Rect2(x, b - 78, w, 70), "Selector: %s" % ("automático" if o.auto else "semiautomático"), o.auto, 25)
	boton(&"limpiar", Rect2(x, b, w, 70), "Limpiar", minf(o.canon, o.cerrojo) < 97.0, 27)
	boton(&"taller_llevar", Rect2(x, b + 78, w, 70), "Cambiar por otra" if mia else "Llevar esta arma", not mia, 26)
	boton(&"cambiar_pila", Rect2(x, b + 156, w, 70), "Pila del telémetro (%d %%)" % roundi(juego.vida.pila), false, 25)
	boton(&"cambiar_placas", Rect2(x, b + 234, w, 70), "Placas del chaleco", false, 25)


func _panel_opciones(p: Rect2) -> void:
	var x := p.position.x + 18
	var w := p.size.x - 36
	var titulo := ""
	for q: Array in piezas_de(arma_vista):
		if q[0] == pieza:
			titulo = q[1]
	var hoy := numeros(arma_vista)
	var con_barras := pieza in [&"canon", &"cargador", &"mira", &"montura", &"bipode", &"boca"]
	var baja := 252.0 if con_barras else 84.0
	var dentro := Rect2(x, p.position.y + baja, w, p.size.y - baja - (112 if elegida != &"" else 18))
	var ids := opciones_de(pieza)
	var h := 122.0
	var sube := lista(&"opciones", dentro, ids.size() * (h + 10))
	for i in ids.size():
		var d: Array = ids[i]
		var caja := Rect2(x, dentro.position.y + i * (h + 10) - sube, w - 8, h)
		if caja.end.y < dentro.position.y or caja.position.y > dentro.end.y:
			continue
		var id := StringName("opcion_" + d[0])
		# La que queda a medias abajo no se sale del panel
		var hasta := p.end.y - 14.0
		boton(id, Rect2(caja.position, Vector2(caja.size.x, minf(h, hasta - caja.position.y))), "", d[3] or elegida == d[0])
		_recortes[id] = dentro
		var foto := Rect2(caja.position + Vector2(8, 12), Vector2(104, h - 24))
		if foto.end.y > hasta:
			pass
		elif pieza == &"acabado":
			_muestra_de_acabado(d[0], foto)
		elif Objeto.CATALOGO.has(d[0]):
			_foto_en(d[0], foto)
		elif pieza == &"canon":
			var medio_c: float = 24.0 + 12.0 * (Apariencia.LARGOS[d[0]] + 1)
			draw_rect(Rect2(foto.get_center() - Vector2(medio_c, 4), Vector2(medio_c * 2 - 12, 8)), HUESO)
			draw_rect(Rect2(foto.get_center() + Vector2(medio_c - 14, -7), Vector2(14, 14)), HUESO)
		else:
			icono("equis" if d[0] == &"nada" and d[2] != "La que trae" else "reticula", foto.get_center(), 22)
		if caja.position.y + 40 < hasta:
			_texto_max_izq(d[1], caja.position + Vector2(124, 28), 23, LETRA, w - 144)
		if caja.position.y + 84 > hasta:
			continue
		if con_barras and not d[3]:
			# Qué ganas y qué pierdes con esta, en los mismos números de arriba
			var otros := numeros(arma_vista, _con_opcion(d[0]))
			var px := caja.position.x + 124
			var fila := 0
			for k in otros.size():
				if otros[k] == hoy[k]:
					continue
				var dif := "%s%d %s" % ["+" if otros[k] > hoy[k] else "−", absi(otros[k] - hoy[k]), NUMEROS[k].to_lower()]
				var largo_d := _ancho(dif, 18) + 14
				if px + largo_d > caja.end.x - 8:
					px = caja.position.x + 124
					fila += 1
				if fila < 2:
					_texto_en(dif, Vector2(px, caja.position.y + 54 + fila * 21), 18, VERDE if otros[k] > hoy[k] else LED)
				px += largo_d
			if px == caja.position.x + 124 and fila == 0:
				_texto_max_izq(d[2], caja.position + Vector2(124, 54), 18, APAGADO, w - 144)
			elif d[0] == Reticula.CON_ESCALA and fila == 0:
				_texto_en("Mide la distancia a ojo", caja.position + Vector2(124, 75), 18, APAGADO)
		else:
			var filas := _partir(d[2], w - (205 if pieza == &"mira" else 150), 18)
			for k in mini(2, filas.size()):
				_texto_en(filas[k], caja.position + Vector2(124, 54 + k * 21), 18, APAGADO)
		if caja.end.y > hasta:
			continue
		if pieza == &"mira" and d[0] != &"nada":
			Reticula.muestra(self, Vector2(caja.end.x - 35, caja.end.y - 34), 25.0, d[0])
		var dice := "PUESTO" if d[3] else ("TUYO" if d[4] else "Comprar • %s" % dolares(d[5]))
		_texto_en(dice, caja.position + Vector2(124, h - 17), 20, NARANJA if d[3] else (VERDE if d[4] else (AMBAR if _c.presupuesto >= d[5] else LED)))
	draw_rect(Rect2(p.position + Vector2(2, 2), Vector2(p.size.x - 4, baja - 4)), LISO)
	if con_barras:
		_barras(Vector2(x + 6, p.position.y + 100), w - 14, hoy, numeros(arma_vista, _con_opcion(elegida)) if elegida != &"" else ([] as Array[int]))
	draw_rect(Rect2(p.position.x + 2, dentro.end.y + 2, p.size.x - 4, p.end.y - dentro.end.y - 4), LISO)
	_texto_max_izq(titulo, p.position + Vector2(24, 42), 31, LETRA, w - 90)
	var cierre := Rect2(p.end.x - 78, p.position.y + 12, 62, 58)
	boton(&"cerrar_pieza", cierre)
	Iconos.equis(self, cierre.get_center(), 17, LETRA)
	if elegida != &"":
		for d: Array in ids:
			if d[0] == elegida:
				boton(&"comprar_opcion", Rect2(x, p.end.y - 94, w, 78), "Comprar y poner • %s" % dolares(d[5]), true, 26)


func _muestra_de_acabado(id: StringName, caja: Rect2) -> void:
	var par := Armeria.pintura(id, _ropa().puesto[&"patron"]) if id != &"fabrica" else [Colores.tela(Armeria.FORMAS[arma_vista.id].tono) if Armeria.FORMAS.has(arma_vista.id) else Colores.polimero(), Colores.metal()]
	var lado := minf(caja.size.x, caja.size.y)
	var r := Rect2(caja.get_center() - Vector2.ONE * lado * 0.5, Vector2.ONE * lado)
	var tela := par[0] as StandardMaterial3D
	if id == &"pintura":
		draw_texture_rect_region(tela.albedo_texture, r, Rect2(0, 0, 110, 110))
	else:
		draw_rect(r, tela.albedo_color)
		draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.72), Vector2(r.size.x, r.size.y * 0.28)), (par[1] as StandardMaterial3D).albedo_color)
	draw_rect(r, LINEA, false, 2)
