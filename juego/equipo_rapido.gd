class_name EquipoRapido
extends BaseMotor
## Equipar rápido: a la izquierda las ranuras, fijas; a la derecha el operador. Al tocar una ranura se desliza un panel
## encima del operador con lo que conviene y lo que tienes, y de ahí se salta a otra ranura sin cerrarlo.

## id, título, contenedores del inventario, icono, sombra y lugar en la cuadrícula: columna, ancho (de 12), fila
const RANURAS: Array = [
	[&"casco", "Casco", [&"cabeza"], "casco", &"casco", 0, 6, 0], [&"armadura", "Armadura corporal", [&"frente", &"espalda"], "escudo", &"placa_ceramica", 6, 6, 0],
	[&"auricular", "Auriculares", [&"oidos"], "auricular", &"auricular", 0, 6, 1], [&"mascara", "Máscara", [&"cara"], "mascara", &"shemagh", 6, 6, 1],
	[&"primaria", "Arma primaria", [&"arnes"], "rifle", &"rifle", 0, 12, 2], [&"trasera", "Arma en la espalda", [&"colgada"], "cargador", &"carabina", 0, 12, 3],
	[&"pistola", "Pistola", [&"pistolera"], "pistola", &"pistola", 0, 6, 4], [&"cuchillo", "Cuchillo", [&"filo"], "navaja", &"cuchillo", 6, 6, 4],
	[&"pecho", "Equipo de pecho", [&"torso"], "chaleco", &"chaleco", 0, 6, 5], [&"mochila", "Mochila", [&"espaldar"], "mochila", &"mochila_media", 6, 6, 5],
	[&"nocturna", "Nocturna", [&"nocturnas"], "ojo", &"gafas_verdes", 0, 2, 6], [&"clip", "Visor mira", [&"clip"], "reticula", &"clip_verde", 2, 2, 6],
	[&"laser", "Láser", [&"laser"], "laser", &"laser_rojo", 4, 2, 6], [&"telemetro", "Telémetro", [&"visor"], "binoculares", &"telemetro_3000", 6, 2, 6],
	[&"ghillie", "Ghillie", [&"capa"], "hoja", &"ghillie_arido", 8, 2, 6], [&"panel", "Panel", [&"panel"], "sol", &"panel_solar", 10, 2, 6]]
## Lo que conviene en cada mapa. Lo de la mochila incluye qué meter adentro.
const CONVIENE := {
	&"valle": {&"casco": [&"casco_pesado", &"casco"], &"armadura": [&"placa_compuesta", &"placa_ceramica"], &"auricular": [&"auricular"], &"mascara": [&"shemagh", &"buff"],
		&"primaria": [&"rifle", &"rifle_300"], &"trasera": [&"carabina", &"fusil_762"], &"pistola": [&"pistola_sil", &"pistola"], &"cuchillo": [&"bayoneta", &"cuchillo"],
		&"pecho": [&"chaleco"], &"mochila": [&"mochila_media", &"agua", &"manta"], &"nocturna": [&"gafas_blancas", &"gafas_verdes"], &"clip": [&"clip_blanco", &"clip_verde"], &"laser": [&"laser_ir", &"laser_rojo"], &"telemetro": [&"telemetro_3000", &"telemetro_2000"],
		&"ghillie": [&"ghillie_arido"], &"panel": [&"panel_solar"]},
	&"selva": {&"casco": [&"casco_ligero", &"boonie"], &"armadura": [&"placa_ligera", &"placa_chica"], &"auricular": [&"auricular"], &"mascara": [&"buff"],
		&"primaria": [&"rifle_308"], &"trasera": [&"escopeta", &"subfusil"], &"pistola": [&"pistola_sil", &"pistola"], &"cuchillo": [&"machete"],
		&"pecho": [&"chaleco_ligero", &"chaleco"], &"mochila": [&"mochila_media", &"pila_aa", &"purificador", &"torniquete"], &"nocturna": [&"gafas_blancas", &"gafas_verdes"], &"clip": [&"clip_blanco", &"clip_verde"], &"laser": [&"laser_rojo", &"laser_ir"], &"telemetro": [&"telemetro_500", &"telemetro_2000"],
		&"ghillie": [&"ghillie_selva"], &"panel": [&"panel_chico", &"panel_solar"]},
	&"nieve": {&"casco": [&"casco_pesado", &"casco"], &"armadura": [&"placa_compuesta", &"placa_ceramica"], &"auricular": [&"auricular"], &"mascara": [&"buff", &"shemagh"],
		&"primaria": [&"rifle", &"rifle_300"], &"trasera": [&"carabina", &"fusil_762"], &"pistola": [&"pistola_sil", &"pistola"], &"cuchillo": [&"bayoneta", &"cuchillo"],
		&"pecho": [&"chaleco"], &"mochila": [&"mochila_grande", &"mochila_media"], &"nocturna": [&"gafas_blancas", &"gafas_verdes"], &"clip": [&"clip_blanco", &"clip_termico"], &"laser": [&"laser_ir", &"laser_rojo"], &"telemetro": [&"telemetro_3000", &"telemetro_2000"],
		&"ghillie": [&"ghillie_nieve"], &"panel": [&"panel_solar"]}}
const PARTE_IZQUIERDA := 0.325       ## de la pantalla, lo que ocupan las ranuras
const ABRE := 0.22
const CIERRA := 0.18
const SE_VA := 0.07
const LLEGA := 0.10

var _c: Campana
var modal := &""                     ## ficha, salida o informe
var articulo := &""                  ## el que se mira en la ficha
var ranura_abierta := &""
var estante := &"deposito"           ## deposito o tienda
var _abierto := 0.0                  ## 0 guardado, 1 del todo afuera
var _cerrando := false
var _sigue := &""                    ## la ranura que entra cuando la de ahora se desvanezca
var _luz := 1.0


static func datos_de(cual: StringName) -> Array:
	for r: Array in RANURAS:
		if r[0] == cual:
			return r
	return RANURAS[0]


func contenedores_de(cual: StringName, inv: Inventario = juego.inventario) -> Array[Contenedor]:
	var lista_c: Array[Contenedor] = []
	for n: StringName in datos_de(cual)[2]:
		lista_c.append(inv.get(n))
	return lista_c


func conviene(cual: StringName, mapa := Operaciones.mapa(_c.operacion)) -> Array:
	var lista_c: Array = (CONVIENE[mapa][cual] as Array).duplicate()
	# De noche, un casco donde se puedan montar las gafas
	if cual == &"casco" and Operaciones.LISTA[_c.operacion].has("noche"):
		lista_c = [&"casco", &"casco_ligero"]
	if cual == &"clip" and (_c.es_noche() or Operaciones.LISTA[_c.operacion].has("noche")):
		lista_c = [&"clip_termico", &"clip_blanco"]
	return lista_c


const CIAN := Color("5fc9e8")        ## la segunda estrella
var ver_todo := false                ## aunque haya marcados para personalización, enseñar todo lo tuyo

## Las dos estrellas de una cosa, que no dependen una de la otra. Dorada: favorita de la tienda, sale primero allá.
## Celeste: aparece en personalización. `p` es el centro de la primera.
func _estrellas(id: StringName, p: Vector2, r: float, dentro: Rect2) -> void:
	var paso := r * 3.4
	for k in 2:
		var si: bool = id in (_c.favoritos if k == 0 else _c.vitrina)
		var boton_e := StringName(["favorito_", "vitrina_"][k] + id)
		var c := p + Vector2(k * paso, 0)
		_botones[boton_e] = Rect2(c - Vector2.ONE * paso * 0.5, Vector2.ONE * paso)
		_recortes[boton_e] = dentro
		draw_circle(c, r * 1.45, Color(0.05, 0.06, 0.07, 0.62))
		Iconos.estrella(self, c, r, ([DORADO, CIAN][k] as Color) if si else Color([DORADO, CIAN][k] as Color, 0.42), si)


## Si marcaste algo de ahí para personalización, solo eso y lo puesto. Si no marcaste nada, todo lo tuyo.
## Las armas son otra cosa: salen solo las que tienen estrella, aunque no hayas marcado ninguna.
func marcados(ids: Array) -> bool:
	return not ver_todo and ids.any(func(id: StringName) -> bool: return id in _c.vitrina or Armeria.ARMAS.has(id))


func con_estrella(o: Objeto) -> bool:
	return o.id in _c.vitrina or (o.id in _c.favoritos and o.es_arma())


func a_la_vista(cual: StringName) -> Array[Objeto]:
	var todos := tengo(cual)
	if not marcados(todos.map(func(o: Objeto) -> StringName: return o.id)):
		return todos
	var suyos := contenedores_de(cual)
	return todos.filter(func(o: Objeto) -> bool: return con_estrella(o) or suyos.any(func(c: Contenedor) -> bool: return o in c.objetos))


## Todo lo tuyo que va en esa ranura: primero lo puesto, luego lo favorito.
func tengo(cual: StringName) -> Array[Objeto]:
	var suyos := contenedores_de(cual)
	var puestos: Array[Objeto] = []
	for c in suyos:
		puestos.append_array(c.objetos)
	var otros: Array[Objeto] = []
	for o in juego.inventario.todo() + _c.deposito.todo():
		if suyos[0].es_para(o.dato("ranura")):
			otros.append(o)
	otros.sort_custom(func(a: Objeto, b: Objeto) -> bool:
		var fa: bool = a.id in _c.favoritos
		var fb: bool = b.id in _c.favoritos
		return fa and not fb if fa != fb else String(a.id) < String(b.id))
	puestos.append_array(otros)
	return puestos


func abrir_ranura(cual: StringName) -> void:
	if ranura_abierta == &"" or _cerrando:
		ranura_abierta = cual
		_cerrando = false
		_sigue = &""
		_luz = 1.0
		estante = &"deposito"
		corrido[&"rapida"] = 0.0
	elif cual != ranura_abierta:
		_sigue = cual


func cerrar_ranura() -> void:
	if ranura_abierta != &"":
		_cerrando = true
		_sigue = &""


func _mover_panel(delta: float) -> void:
	if ranura_abierta == &"":
		return
	_abierto = maxf(0.0, _abierto - delta / CIERRA) if _cerrando else minf(1.0, _abierto + delta / ABRE)
	if _cerrando and _abierto <= 0.0:
		ranura_abierta = &""
		_cerrando = false
	if _sigue != &"":
		_luz -= delta / SE_VA
		if _luz <= 0.0:
			_luz = 0.0
			ranura_abierta = _sigue
			_sigue = &""
			corrido[&"rapida"] = 0.0
	else:
		_luz = minf(1.0, _luz + delta / LLEGA)


# --- Poner y quitar ---------------------------------------------------------------

## Lo pone donde va. Las placas llenan primero el lado vacío, y si no, el más gastado.
## `cual`: en qué ranura, si entra en más de una. Sin decirlo, la suya de siempre.
func equipar(o: Objeto, cual := &"") -> bool:
	if o.dato("ranura") == &"placa" and not juego.inventario.frente.sostiene():
		avisar("Primero ponte un chaleco que lleve placas" if juego.inventario.torso.objetos.is_empty() else "Este chaleco no lleva placas", AMBAR)
		return false
	if _poner(_c, o, cual):
		if o.es_arma():
			Dotacion.cargar(juego.inventario, o)
		vestir()
		_c.guardar()
		return true
	if o.dato("ranura") != null:
		avisar(_estorban() if juego.inventario.faltan > 0 else SIN_SITIO, LED)
	return false


## Lo mismo, sin avisar ni guardar, en la partida que se diga: también sirve para probar en una copia.
func _poner(c: Campana, o: Objeto, cual := &"") -> bool:
	for r: Array in RANURAS:
		var suyos := contenedores_de(r[0], c.inventario)
		if not (suyos[0].es_para(o.dato("ranura")) if cual == r[0] else (suyos[0].ranura == o.dato("ranura") and (cual == &"" or not contenedores_de(cual, c.inventario)[0].es_para(o.dato("ranura"))))):
			continue
		var en := suyos[0]
		for d in suyos:
			if d.objetos.is_empty():
				en = d
				break
			elif not en.objetos.is_empty() and d.objetos[0].estado * (d.objetos[0].dato("protege", 1.0) as float) < en.objetos[0].estado * (en.objetos[0].dato("protege", 1.0) as float):
				en = d
		return c.inventario.cambiar_pieza(o, en)
	return false


## Una cosa suelta del depósito a la mochila.
func llevar(id: StringName, c: Campana = _c) -> bool:
	for o in c.deposito.objetos:
		if o.id == id:
			return c.inventario.pasar(o, null, mini(o.cantidad, 2) if o.dato("max") > 1 else 1) > 0
	return false


## Sin estas ranuras se sale igual de bien: no se compran solas.
const SOBRAN: Array[StringName] = [&"auricular", &"mascara", &"nocturna", &"clip", &"laser", &"ghillie", &"panel", &"cuchillo", &"pistola"]
var _otra_vez := []                   ## lo que se pide confirmar con un segundo toque: [qué, objeto]


## Pone de una vez lo que conviene en ese mapa, con lo que ya tienes, y mete comida, agua, medicinas y cargadores llenos sin pasar del
## peso. Las armas solo si falta una. {puestas, falta: textos, por_comprar: [[id, cuántos]], sin_sitio}
func _poner_lo_que_conviene(c: Campana, mapa: StringName) -> Dictionary:
	var puestas := 0
	var falta: Array[String] = []
	var por_comprar: Array = []
	# El chaleco va antes que las placas: son de él
	var orden := RANURAS.filter(func(r: Array) -> bool: return r[0] == &"pecho") + RANURAS.filter(func(r: Array) -> bool: return r[0] != &"pecho")
	for r: Array in orden:
		var ids := conviene(r[0], mapa)
		var suyos := contenedores_de(r[0], c.inventario)
		var trae: Array = suyos.map(func(d: Contenedor) -> StringName: return Inventario.en_ranura(d))
		var de_ranura := ids.filter(func(id: StringName) -> bool: return suyos[0].es_para(Objeto.CATALOGO[id].get("ranura")))
		var vacia := trae.has(&"")
		if r[0] == &"armadura" and not suyos[0].sostiene():
			# Con una pechera no hay placas que pedir; sin chaleco, van con el que se compre
			if c.inventario.torso.objetos.is_empty():
				var guardadas := c.deposito.todo().filter(func(o: Objeto) -> bool: return o.dato("ranura") == &"placa").size()
				if guardadas < 2:
					por_comprar.append([de_ranura.back(), 2 - guardadas])
			continue
		if vacia or (not r[0] in [&"primaria", &"trasera", &"pistola", &"armadura"] and not trae.any(func(id: StringName) -> bool: return id in de_ranura)):
			for vez in (trae.count(&"") if r[0] == &"armadura" else 1):
				var hubo := false
				for id: StringName in de_ranura:
					for o in c.deposito.objetos.duplicate():
						if not hubo and o.id == id and _poner(c, o, r[0]):
							hubo = true
							puestas += 1
				if not hubo and vacia and r[0] in [&"primaria", &"trasera"]:
					# Cualquier arma larga guardada vale antes que ir con una sola; mejor la que tenga estrella
					var otras := c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.es_arma() and o.dato("ranura") in [&"principal", &"larga"])
					otras.sort_custom(func(a: Objeto, b: Objeto) -> bool: return (a.id in _c.favoritos or a.id in _c.vitrina) and not (b.id in _c.favoritos or b.id in _c.vitrina))
					if not otras.is_empty() and _poner(c, otras[0], r[0]):
						hubo = true
						puestas += 1
				if not hubo and vacia:
					if not r[0] in SOBRAN:
						falta.append((r[1] as String).to_lower())
					if not r[0] in SOBRAN and not de_ranura.is_empty():
						por_comprar.append([de_ranura.back(), 1])
		for id: StringName in ids:
			if not id in de_ranura and c.inventario.cuantos(id) == 0:
				if llevar(id, c):
					puestas += 1
				else:
					falta.append((Objeto.CATALOGO[id].nombre as String).to_lower())
	var trae_mas := Dotacion.surtir(c, mapa)
	por_comprar.append_array(trae_mas.faltan)
	return {"puestas": puestas + (trae_mas.puestas as int), "falta": falta, "por_comprar": por_comprar, "sin_sitio": trae_mas.sin_sitio}


## Lo que faltaría, sin tocar nada: se prueba en una copia de la partida.
func _que_faltaria(mapa: StringName) -> Array:
	var copia := Campana.de_texto(_c.a_texto())
	copia.inventario.almacen = copia.deposito
	copia.presupuesto = 9999999
	var todo: Array = []
	# Lo comprado puede pedir algo más: un arma nueva, sus cargadores
	for vez in 3:
		var mas: Array = _poner_lo_que_conviene(copia, mapa).por_comprar
		if mas.is_empty():
			break
		todo.append_array(mas)
		if not Dotacion.comprar(copia, mas):
			break
	return todo


func equipar_lo_que_conviene(mapa := Operaciones.mapa(_c.operacion)) -> void:
	revisar_faltas("Lo recomendado", _que_faltaria(mapa), [], func() -> void: _equipar_recomendado(mapa))


func _equipar_recomendado(mapa: StringName) -> void:
	var r := _poner_lo_que_conviene(_c, mapa)
	vestir()
	_c.guardar()
	if r.sin_sitio:
		avisar("Equipado hasta donde aguanta tu mochila: %s de %s kg" % [decimal(juego.inventario.kilos()), decimal(juego.inventario.limite())], AMBAR)
		return
	var texto := "Ya llevas lo recomendado" if r.puestas == 0 else "Equipado: %d cosa%s" % [r.puestas, "" if r.puestas == 1 else "s"]
	if r.puestas == 0 and not r.falta.is_empty():
		texto = "No tienes: %s" % ", ".join(r.falta.slice(0, 3))
	elif not r.falta.is_empty():
		texto += " • Te falta: %s" % ", ".join(r.falta.slice(0, 2))
	avisar(texto, VERDE if r.falta.is_empty() else AMBAR)


## El paquete que ya viene hecho para la nieve: manta y ropa térmicas, telémetro, comida y agua, además de lo recomendado.
func equipar_nieve() -> void:
	# Los patrones se guardan en el ropero con otro nombre
	var ropa := Dotacion.ROPA_NIEVE.keys().map(func(r: StringName) -> StringName: return StringName("patron_" + Dotacion.ROPA_NIEVE[r]) if r == &"patron" else Dotacion.ROPA_NIEVE[r]).filter(func(id: StringName) -> bool: return not _c.vestuario.es_mia(id))
	revisar_faltas("Nieve", _que_faltaria(&"nieve"), ropa, func() -> void:
		for ranura: StringName in Dotacion.ROPA_NIEVE:
			var id: StringName = Dotacion.ROPA_NIEVE[ranura]
			if _c.vestuario.es_mia(StringName("patron_" + id) if ranura == &"patron" else id):
				_c.vestuario.puesto[ranura] = id
		vestir()
		_equipar_recomendado(&"nieve"))


var _kit_imposible := {}              ## se arma una vez al abrir la pantalla

func _imposible() -> Dictionary:
	if _kit_imposible.is_empty():
		_kit_imposible = Imposible.kit(_c)
	return _kit_imposible


## El paquete más caro. Lo que falte se enseña antes, igual que en los demás.
func equipar_imposible() -> void:
	_kit_imposible = {}
	var kit := _imposible()
	revisar_faltas(Imposible.NOMBRE, _c.falta(kit), [], func() -> void:
		var faltan := _c.equipar_kit(kit)
		vestir()
		_c.guardar()
		var pesa := "%s de %s kg" % [decimal(juego.inventario.kilos()), decimal(juego.inventario.limite())]
		avisar("Misión imposible equipada: %s" % pesa if faltan.is_empty() else "Misión imposible, sin %d cosa%s: %s" % [faltan.size(), "" if faltan.size() == 1 else "s", pesa], VERDE if faltan.is_empty() else AMBAR))


func equipar_lo_anterior() -> void:
	if _c.anterior.is_empty():
		avisar("Todavía no has salido: no hay configuración anterior", AMBAR)
		return
	revisar_faltas("Lo anterior", _c.falta(_c.anterior), [], func() -> void:
		var faltan := _c.equipar_kit(_c.anterior)
		vestir()
		_c.guardar()
		avisar("Vas igual que la última vez" if faltan.is_empty() else "Igual que la última vez, sin %d cosa%s" % [faltan.size(), "" if faltan.size() == 1 else "s"], VERDE if faltan.is_empty() else AMBAR))


# --- Lo que falta, antes de equipar ------------------------------------------------------------

var _paquete := {}                    ## {nombre, filas, total, alcanza, hace}: lo que enseña la pantalla de faltas

## Si no falta nada, equipa de una vez. Si falta, enseña la lista antes de tocar nada.
func revisar_faltas(nombre: String, faltan: Array, ropa: Array, hace: Callable) -> void:
	if faltan.is_empty() and ropa.is_empty():
		hace.call()
		return
	_paquete = {"nombre": nombre, "faltan": faltan, "ropa": ropa, "hace": hace}
	_contar_faltas()
	corrido[&"faltas"] = 0.0
	modal = &"faltas"


## Precio de cada cosa y hasta dónde alcanza el dinero, en el orden de la lista.
func _contar_faltas() -> void:
	var filas: Array = []
	var juntas := {}
	for f: Array in _paquete.faltan:
		juntas[f[0]] = juntas.get(f[0], 0) + f[1]
	for id: StringName in _paquete.ropa:
		filas.append({"id": id, "ropa": true, "n": 1, "nombre": Vestuario.nombre_de(id), "vale": Vestuario.precio(id), "se_vende": true})
	for id: StringName in juntas:
		var hay: bool = Campana.PRECIO.has(id)
		var lotes := ceili(float(juntas[id]) / Campana.lote(id))
		filas.append({"id": id, "ropa": false, "n": juntas[id], "lotes": lotes, "nombre": Objeto.CATALOGO[id].nombre, "vale": lotes * _c.precio(id) if hay else 0, "se_vende": hay})
	var queda := _c.presupuesto
	var total := 0
	for f: Dictionary in filas:
		total += f.vale
		f["alcanza"] = f.se_vende and queda >= f.vale
		if f.alcanza:
			queda -= f.vale
	_paquete["filas"] = filas
	_paquete["total"] = total
	_paquete["se_puede"] = _c.presupuesto - queda


func _pantalla_faltas(marco: Rect2) -> void:
	var x := marco.position.x + 36
	var ancho := marco.size.x - 72
	var filas: Array = _paquete.filas
	var y := marco.position.y + 112
	_texto_en("Falta%s %d cosa%s. ¿La%s compras o sigues sin eso?" % ["" if filas.size() == 1 else "n", filas.size(), "" if filas.size() == 1 else "s", "" if filas.size() == 1 else "s"], Vector2(x, y), 27, LETRA)
	var dentro := Rect2(x, y + 30, ancho, marco.end.y - 112 - 74 - y - 30)
	var alto := 74.0
	var sube := lista(&"faltas", dentro, filas.size() * alto)
	for i in filas.size():
		var f: Dictionary = filas[i]
		var caja := Rect2(x, dentro.position.y + i * alto - sube, ancho - 10, alto - 8)
		if caja.position.y < dentro.position.y - alto * 0.5 or caja.end.y > dentro.end.y + alto * 0.5:
			continue
		draw_style_box(_borde(Color(0.10, 0.12, 0.135, 1), LINEA if f.alcanza else Color(LED, 0.6), 1, 4), caja)
		var foto := Rect2(caja.position + Vector2(8, 5), Vector2(92, caja.size.y - 10))
		if f.ropa:
			icono("chaleco", foto.get_center(), 22)
		else:
			_foto_en(f.id, foto)
		_texto_max_izq("%s%s" % [f.nombre, "  ×%d" % f.n if f.n > 1 else ""], Vector2(caja.position.x + 114, caja.get_center().y), 26, LETRA, ancho * 0.56 - 114)
		var dice := "No se vende" if not f.se_vende else ("" if f.alcanza else "No te alcanza")
		if dice != "":
			_texto_der(dice, Vector2(caja.end.x - 190, caja.get_center().y), 23, LED)
		elif not f.ropa and f.lotes * Campana.lote(f.id) > f.n:
			_texto_der("vienen %d" % (f.lotes * Campana.lote(f.id)), Vector2(caja.end.x - 190, caja.get_center().y), 21, APAGADO)
		_texto_der(dolares(f.vale) if f.se_vende else "—", Vector2(caja.end.x - 18, caja.get_center().y), 27, LETRA if f.alcanza else APAGADO)
	var liso := Color(0.075, 0.09, 0.105, 1)
	draw_rect(Rect2(x - 4, dentro.position.y - alto * 0.5, ancho + 8, alto * 0.5 - 1), liso)
	draw_rect(Rect2(x - 4, dentro.end.y + 1, ancho + 8, alto * 0.5), liso)
	_texto_en("Falta%s %d cosa%s. ¿La%s compras o sigues sin eso?" % ["" if filas.size() == 1 else "n", filas.size(), "" if filas.size() == 1 else "s", "" if filas.size() == 1 else "s"], Vector2(x, y), 27, LETRA)
	var py := marco.end.y - 112 - 40
	Iconos.billete(self, Vector2(x + 20, py), 17)
	_texto_en("Tienes %s de dinero del juego" % dolares(_c.presupuesto), Vector2(x + 50, py), 25, HUESO)
	_texto_der("Total %s" % dolares(_paquete.total), Vector2(marco.end.x - 36, py), 31, LETRA if _paquete.total <= _c.presupuesto else LED)
	var b := marco.end.y - 104
	boton(&"cerrar_modal", Rect2(x, b, 220, 78), "CANCELAR", false, 26)
	var puede: int = _paquete.se_puede
	var medio := (ancho - 220 - 32) * 0.5
	boton(&"faltas_sin", Rect2(x + 236, b, medio - 30, 78), "EQUIPAR SIN ESO", puede == 0, 26)
	if puede > 0:
		boton(&"faltas_comprar", Rect2(x + 252 + medio - 30, b, medio + 30, 78), "%s • %s" % ["COMPRAR Y EQUIPAR" if puede == _paquete.total else "COMPRAR LO QUE ALCANZA", dolares(puede)], true, 25)


func _comprar_y_equipar() -> void:
	var gasto := 0
	var sin_sitio := 0
	for f: Dictionary in _paquete.filas:
		if not f.alcanza:
			continue
		if f.ropa:
			gasto += f.vale if _c.comprar_ropa(f.id) else 0
			continue
		for i: int in f.lotes:
			var antes := _c.presupuesto
			if _c.comprar(f.id):
				gasto += antes - _c.presupuesto
			else:
				sin_sitio += 1
	_c.guardar()
	juego.sonar(&"recarga", -10.0)
	modal = &""
	(_paquete.hace as Callable).call()
	if sin_sitio > 0:
		avisar("El depósito está lleno: no cupieron %d cosas" % sin_sitio, LED)
	elif _aviso_color == VERDE:
		avisar("Comprado por %s y equipado" % dolares(gasto), VERDE)


# --- Munición -----------------------------------------------------------------------------------

## El arma queda llena. Si no hay con qué, compra la caja que haga falta. Con el arma llena, compra una caja de reserva.
func agregar_municion(a: Objeto) -> void:
	if a == null or a.caben() == 0:
		return
	var antes := a.balas
	var m := Dotacion.municion_de(_c, a)
	if m.faltan > 0 and m.sueltas + m.en_cargadores > 0:
		Dotacion.cargar(juego.inventario, a)
		if a.balas > antes:
			_munido(a, "%s: %d de %d" % [a.nombre(), a.balas, a.caben()])
			return
	if _c.presupuesto < m.vale:
		avisar("No alcanza el presupuesto: cuestan %s" % dolares(m.vale), LED)
		return
	for i: int in m.lotes:
		if not _c.comprar(m.caja):
			avisar(SIN_SITIO + " en el depósito", LED)
			return
	Dotacion.cargar(juego.inventario, a)
	_munido(a, ("%s: %d de %d, por %s" % [a.nombre(), a.balas, a.caben(), dolares(m.vale)]) if a.balas > antes else "%d balas más en el depósito, por %s" % [(m.lotes as int) * Campana.lote(m.caja), dolares(m.vale)])


func _munido(_a: Objeto, texto: String) -> void:
	juego.sonar(&"cartucho", -8.0, 1.0)
	_c.guardar()
	avisar(texto, VERDE)


## Lo que dice el botón de munición de esa arma.
func texto_municion(a: Objeto) -> String:
	var m := Dotacion.municion_de(_c, a)
	if m.faltan <= 0:
		return "Comprar %d balas • %s" % [(m.lotes as int) * Campana.lote(m.caja), dolares(m.vale)]
	if m.sueltas + m.en_cargadores > 0:
		return "Agregar munición • faltan %d" % m.faltan
	return "Comprar y cargar • %s" % dolares(m.vale)


func _tocar_tarjeta(tipo: String, cual: StringName) -> void:
	match tipo:
		"tengo":
			var lista_o := a_la_vista(ranura_abierta)
			var i := int(String(cual))
			if i >= lista_o.size():
				return
			var o := lista_o[i]
			var en := juego.inventario.contenedor_de(o)
			if en in contenedores_de(ranura_abierta):
				if al_deposito(o):
					avisar("%s: al depósito" % o.nombre())
					_c.guardar()
			elif equipar(o, ranura_abierta):
				avisar("%s: puesto" % o.nombre(), VERDE)
		"conviene":
			var de_ranura: bool = contenedores_de(ranura_abierta)[0].es_para(Objeto.CATALOGO[cual].get("ranura"))
			for o in tengo(ranura_abierta) if de_ranura else _c.deposito.objetos:
				if o.id == cual:
					if juego.inventario.contenedor_de(o) in contenedores_de(ranura_abierta):
						avisar("Ya lo llevas puesto")
					elif (equipar(o, ranura_abierta) if de_ranura else llevar(cual)):
						_c.guardar()
						avisar("%s: %s" % [o.nombre(), "puesto" if de_ranura else "va en la mochila"], VERDE)
					elif not de_ranura:
						avisar(SIN_SITIO + " en la mochila", LED)
					return
			articulo = cual
			modal = &"ficha"
		"venta":
			articulo = cual
			modal = &"ficha"


# --- Dibujo ---------------------------------------------------------------------------

## Lo que agrega la ropa a la derecha. Verdadero si tapa lo demás.
func _otro_panel() -> bool:
	return false


func _izquierda_rapida() -> Rect2:
	return Rect2(0, 84, size.x * PARTE_IZQUIERDA, size.y - 84)


func _caja_ranura(r: Array) -> Rect2:
	var z := _izquierda_rapida()
	var ancho := z.size.x - _margen.x - 18.0
	var arriba := z.position.y + 84.0
	var alto := (z.end.y - arriba - 158.0) / 7.0
	var doce := (ancho + 8.0) / 12.0
	return Rect2(_margen.x + (r[5] as int) * doce, arriba + (r[7] as int) * alto, (r[6] as int) * doce - 8.0, alto - 8.0)


## Las ranuras, el peso y los dos botones de equipar: están a la izquierda en Equipar rápido y en Ropa.
func _ranuras_rapidas() -> void:
	var z := _izquierda_rapida()
	draw_rect(z, Color(0.05, 0.06, 0.07, 0.93))
	draw_line(Vector2(z.end.x, z.position.y), z.end, LINEA, 1)
	var inv := juego.inventario
	var kilos := inv.kilos()
	var color := VERDE if kilos <= inv.limite() * 0.85 else (AMBAR if kilos <= inv.limite() else LED)
	_texto_en("Peso", Vector2(_margen.x, z.position.y + 30), 26, APAGADO)
	_texto_der("%s / %s kg" % [decimal(kilos), decimal(inv.limite())], Vector2(z.end.x - 26, z.position.y + 30), 30, color)
	var barra := Rect2(_margen.x, z.position.y + 56, z.size.x - _margen.x - 26, 7)
	draw_rect(barra, Color(1, 1, 1, 0.14))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * minf(inv.carga(), 1.0), 7)), color)
	for r: Array in RANURAS:
		_dibujar_casilla(r)
	var y := z.end.y - 146.0
	var ancho := barra.size.x + 8.0
	boton(&"rapido_conviene", Rect2(_margen.x, y, ancho, 60), "Equipar rápido: lo recomendado", true, 27)
	boton(&"rapido_anterior", Rect2(_margen.x, y + 70, ancho, 60), "Equipar rápido: lo anterior", false, 27)


## La casilla de volver a equiparse solo.
func _casilla_auto(marca: Rect2) -> void:
	_botones[&"auto_equipar"] = marca
	draw_style_box(_borde(Color(0.05, 0.06, 0.07, 0.86), LINEA, 1, 4), marca)
	var cuadro := Rect2(marca.position + Vector2(14, marca.size.y * 0.5 - 17), Vector2(34, 34))
	draw_style_box(_borde(Color(0.30, 0.17, 0.09, 1) if _c.auto_equipar else Color(0.08, 0.09, 0.10, 1), NARANJA if _c.auto_equipar else HUESO, 2, 4), cuadro)
	if _c.auto_equipar:
		Iconos.visto(self, cuadro.get_center(), 14, NARANJA)
	_texto_max_izq("Equipar configuración anterior automáticamente", marca.position + Vector2(64, marca.size.y * 0.5), 25, LETRA, marca.size.x - 80)


func _boton_siguiente(b: Rect2, tam := 40) -> void:
	_botones[&"siguiente"] = b
	draw_style_box(_borde(NARANJA.darkened(0.12) if _bajo != &"siguiente" else NARANJA, NARANJA.lightened(0.15), 2, 4), b)
	_texto("Siguiente", b.get_center(), tam, LETRA)


## El panel de la ranura tocada, que entra desde la derecha y tapa todo menos las ranuras.
func _panel_que_desliza() -> void:
	var z := _izquierda_rapida()
	var sale := 1.0 - pow(1.0 - _abierto, 3.0)
	draw_rect(z, Color(0, 0, 0, 0.60 * minf(1.0, _abierto * ABRE / 0.18)))
	_dibujar_casilla(datos_de(_sigue if _sigue != &"" else ranura_abierta), true)
	_panel_rapido(size.x - (size.x - z.end.x - 10.0) * sale)


## Ropa y aspecto: el operador con sus prendas alrededor.
func _rapido() -> void:
	_ranuras_rapidas()
	var z := _izquierda_rapida()
	if _otro_panel():
		return
	var der := size.x - _margen.x
	if ranura_abierta == &"":
		_cuadros_de_ropa()
		var medio_l := (z.end.x + 22 + der) * 0.5
		var letrero := Rect2(medio_l - 210, 92, 420, 76)
		panel(letrero, 0.8)
		_texto_max_izq(Operaciones.LISTA[_c.operacion].nombre, letrero.position + Vector2(20, 25), 27, NARANJA, 380)
		_texto_en({&"valle": "Afganistán", &"selva": "Amazonas", &"nieve": "Paso helado"}[Operaciones.mapa(_c.operacion)], letrero.position + Vector2(20, 54), 21, APAGADO)
		_casilla_auto(Rect2(der - 640, size.y - 208, 640, 60))
		_boton_siguiente(Rect2(der - 400, size.y - 132, 400, 100))
	else:
		_panel_que_desliza()


func _dibujar_casilla(r: Array, marcada := false) -> void:
	var caja := _caja_ranura(r)
	_botones[StringName("ranura_" + r[0])] = caja
	var suyos := contenedores_de(r[0])
	var o: Objeto = null
	for c in suyos:
		if o == null and not c.objetos.is_empty():
			o = c.objetos[0]
	draw_style_box(_borde(Color(0.115, 0.135, 0.15, 1), NARANJA if marcada else LINEA, 3 if marcada else 1, 4), caja)
	var ancha: bool = r[6] == 12
	var chica: bool = r[6] <= 3
	var foto := Rect2(caja.position + Vector2(8, 26), caja.size - Vector2(16, 34))
	if ancha:
		foto = Rect2(caja.position + Vector2(caja.size.x * 0.30, 6), Vector2(caja.size.x * 0.52, caja.size.y - 12))
	elif r[0] == &"armadura":
		foto = Rect2(caja.position + Vector2(caja.size.x * 0.44, 28), Vector2(caja.size.x * 0.18, caja.size.y - 34))
	elif not chica:
		foto = Rect2(caja.position + Vector2(caja.size.x * 0.42, 8), Vector2(caja.size.x * 0.34, caja.size.y - 16))
	_foto_en(Maquetas.clave(o) if o != null else r[4], foto, 1.0 if o != null else 0.14)
	_texto_max_izq(r[1], caja.position + Vector2(10, 18), 21, LETRA if o != null else APAGADO, caja.size.x * (0.94 if chica else (0.80 if r[0] == &"armadura" else 0.55)))
	if o == null:
		if not chica:
			_texto_en("Vacía", caja.position + Vector2(10, caja.size.y - 18), 20, APAGADO)
		return
	if not chica:
		_texto_max_izq(o.nombre(), caja.position + Vector2(10, caja.size.y - 18), 20, HUESO, caja.size.x * 0.44)
	if o.es_arma() and o.caben() > 0 and ancha:
		_texto_der(Armeria.modo(o.id, o.auto), Vector2(caja.end.x - 10, caja.position.y + 18), 20, HUESO, true)
	if r[0] == &"armadura":
		for k in 2:
			var p: Objeto = null if suyos[k].objetos.is_empty() else suyos[k].objetos[0]
			_texto_der("%s %s" % [["Frente", "Atrás"][k], "—" if p == null else "%d %%" % ceili(p.estado)], Vector2(caja.end.x - 10, caja.position.y + 44 + k * 27), 19, APAGADO if p == null else _color_estado(p), true)
	elif not chica:
		var dice := _medida(o)
		if dice != "":
			var falta_municion: bool = o.es_arma() and o.balas < o.caben()
			if falta_municion:
				# Lo que falta se carga aquí mismo, sin entrar al arma
				var carga := Rect2(caja.end - Vector2(150 if ancha else 128, 46), Vector2(144 if ancha else 122, 40))
				boton(StringName("cargar_" + r[0]), carga, "CARGAR", o.balas == 0, 21)
			_texto_der(dice, (caja.end - Vector2(10, 18)) if not falta_municion else Vector2(caja.end.x - (162 if ancha else 10), caja.end.y - (18 if ancha else 62)), 21, (LED if o.balas == 0 else LETRA) if o.caben() > 0 else (_color_estado(o) if o.dato("protege") != null else LETRA), true)
		_sellos(o, Vector2(caja.end.x - 24, caja.position.y + 24))


static func _color_estado(o: Objeto) -> Color:
	return VERDE if o.estado > 60.0 else (AMBAR if o.estado > 0.0 else LED)


## Balas, aguante o tamaño: lo que decide de un vistazo.
func _medida(o: Objeto) -> String:
	if o.caben() > 0:
		return "%d/%d" % [o.balas, o.caben()]
	if o.dato("oye") != null:
		return "%d m" % roundi(o.dato("oye"))
	if o.dato("aguanta") != null and (o.dato("protege", 0.0) as float) > 0.0:
		return "%d/%d" % [ceili((o.dato("aguanta") as float) * o.estado / 100.0), roundi(o.dato("aguanta"))]
	if o.dato("bolsas") != null:
		var b: Vector2i = o.dato("bolsas")
		return "%d×%d" % [b.x, b.y]
	return ""


## Iconos chicos: montura para las gafas y malla en la mira.
func _sellos(o: Objeto, p: Vector2) -> void:
	var cuales: Array[String] = []
	if o.id in Inventario.CON_MONTURA:
		cuales.append("binoculares")
	if o == juego.inventario.puesto and not juego.inventario.malla.objetos.is_empty():
		cuales.append("cuadros")
	for k in cuales.size():
		icono(cuales[k], p - Vector2(k * 34, 0), 12, AMBAR)


func _panel_rapido(x: float) -> void:
	var p := Rect2(x, 84, size.x - _izquierda_rapida().end.x - 10.0, size.y - 84)
	draw_rect(p, LISO)
	draw_line(p.position, Vector2(x, p.end.y), Color(NARANJA, 0.7), 2)
	var r := datos_de(ranura_abierta)
	var riel := Rect2(p.end.x - _margen.x - 66, p.position.y + 84, 66, p.size.y - 84 - 12)
	var cuerpo := Rect2(x + 26, p.position.y + 140, riel.position.x - x - 26 - 26, p.size.y - 140 - 96)
	_cuerpo_rapido(cuerpo, r)
	if _luz < 1.0:
		draw_rect(cuerpo.grow(8), Color(LISO, 1.0 - _luz))
	# Título, pestañas y pie, encima de lo que asoma de la lista
	draw_rect(Rect2(x + 2, p.position.y, p.size.x, 140), LISO)
	draw_rect(Rect2(x + 2, cuerpo.end.y, p.size.x, 200), LISO)
	_texto_en(r[1], Vector2(x + 26, p.position.y + 38), 36, Color(LETRA, _luz))
	var cierre := Rect2(p.end.x - _margen.x - 66, p.position.y + 10, 66, 60)
	boton(&"cerrar_ranura", cierre)
	Iconos.equis(self, cierre.get_center(), 18, LETRA)
	var medio := cuerpo.size.x * 0.5
	for k in 2:
		var d: Array = [[&"deposito", "Depósito"], [&"tienda", "Tienda"]][k]
		var caja := Rect2(cuerpo.position.x + k * medio, p.position.y + 74, medio - 8, 54)
		_botones[StringName("estante_" + d[0])] = caja
		_texto_max(d[1], caja.get_center(), 27, NARANJA if estante == d[0] else APAGADO, caja.size.x - 10)
		draw_rect(Rect2(caja.position.x, caja.end.y - 3, caja.size.x, 3), NARANJA if estante == d[0] else Color(LINEA, 0.4))
	var paso := riel.size.y / RANURAS.size()
	var marcada: StringName = _sigue if _sigue != &"" else ranura_abierta
	for k in RANURAS.size():
		var b := Rect2(riel.position.x, riel.position.y + k * paso, riel.size.x, paso - 5)
		var suya: bool = RANURAS[k][0] == marcada
		_botones[StringName("saltar_" + RANURAS[k][0])] = b
		draw_style_box(_borde(Color(0.30, 0.17, 0.09, 1) if suya else Color(0.10, 0.12, 0.135, 1), NARANJA if suya else LINEA, 2 if suya else 1, 4), b)
		icono(RANURAS[k][3], b.get_center(), 18, NARANJA if suya else HUESO)
	draw_line(Vector2(x + 26, cuerpo.end.y + 12), Vector2(cuerpo.end.x, cuerpo.end.y + 12), LINEA, 1)
	Iconos.billete(self, Vector2(x + 48, p.end.y - 44), 18)
	_texto_en(dolares(_c.presupuesto), Vector2(x + 80, p.end.y - 44), 30, LETRA)
	var b := Rect2(cuerpo.end.x - 340, p.end.y - 78, 340, 64)
	boton(&"listo_ranura", b, "Equipamiento", true, 29)


func _cuerpo_rapido(cuerpo: Rect2, r: Array) -> void:
	var columnas := 3
	var w := (cuerpo.size.x - (columnas - 1) * 12.0) / columnas
	var h := 186.0
	var y := cuerpo.position.y - (corrido.get(&"rapida", 0.0) as float)
	var arriba := y
	var arma: Objeto = null if contenedores_de(r[0])[0].objetos.is_empty() else contenedores_de(r[0])[0].objetos[0]
	if arma != null and arma.es_arma() and arma.caben() > 0:
		var fila := Rect2(cuerpo.position.x, y, cuerpo.size.x, 76)
		draw_style_box(_borde(Color(0.10, 0.12, 0.135, 1), LINEA, 1, 4), fila)
		var m := Dotacion.municion_de(_c, arma)
		_texto_en("Balas %d de %d" % [arma.balas, arma.caben()], fila.position + Vector2(16, 25), 27, LETRA if arma.balas > 0 else LED)
		_texto_max_izq("Sueltas %d • en cargadores %d" % [m.sueltas, m.en_cargadores], fila.position + Vector2(16, 55), 21, APAGADO, cuerpo.size.x - 440)
		var id := StringName("cargar_" + r[0])
		boton(id, Rect2(fila.end.x - 400, y + 8, 392, 60), texto_municion(arma), m.faltan > 0, 23)
		_recortes[id] = cuerpo
		y += 88
	if estante == &"deposito":
		var todos := tengo(r[0])
		var mios := a_la_vista(r[0])
		var solo_marcados := mios.size() < todos.size()
		if solo_marcados or ver_todo:
			_texto_en("Lo que marcaste con la estrella celeste" if solo_marcados else "Todo lo tuyo", Vector2(cuerpo.position.x, y + 24), 25, CIAN if solo_marcados else LETRA)
			boton(&"ver_todo", Rect2(cuerpo.end.x - 210, y, 210, 48), "Ver todo" if solo_marcados else "Solo marcados", false, 23)
			_recortes[&"ver_todo"] = cuerpo
			y += 60
		if not solo_marcados:
			y = _recomendados(cuerpo, r, y, columnas, w, h)
		_texto_en("En posesión", Vector2(cuerpo.position.x, y + 20), 27, LETRA)
		y += 44
		if mios.is_empty():
			draw_style_box(_borde(Color(0.10, 0.115, 0.125, 1), LINEA, 1, 4), Rect2(cuerpo.position.x, y, cuerpo.size.x, 90))
			_texto("No hay equipamiento en el Depósito.", Vector2(cuerpo.get_center().x, y + 45), 26, APAGADO)
			y += 102
		for i in mios.size():
			_tarjeta(StringName("tengo_%d" % i), Rect2(cuerpo.position.x + (i % columnas) * (w + 12), y + (i / columnas) * (h + 12), w, h), cuerpo, mios[i].id, mios[i], false)
		y += ceilf(mios.size() / float(columnas)) * (h + 12)
	else:
		var suya := contenedores_de(r[0])[0]
		var ids := favoritos_primero(Campana.PRECIO.keys().filter(func(id: StringName) -> bool: return suya.es_para(Objeto.CATALOGO[id].get("ranura"))))
		for i in ids.size():
			_tarjeta(StringName("venta_" + ids[i]), Rect2(cuerpo.position.x + (i % columnas) * (w + 12), y + (i / columnas) * (h + 12), w, h), cuerpo, ids[i], null, false)
		y += ceilf(ids.size() / float(columnas)) * (h + 12)
	lista(&"rapida", cuerpo, y - arriba)


## Lo de la primera estrella sale primero en la tienda, y lo demás queda en su orden.
func favoritos_primero(ids: Array) -> Array:
	return ids.filter(func(id: StringName) -> bool: return id in _c.favoritos) + ids.filter(func(id: StringName) -> bool: return not id in _c.favoritos)


func _recomendados(cuerpo: Rect2, r: Array, y: float, columnas: int, w: float, h: float) -> float:
	_texto_en("Recomendados", Vector2(cuerpo.position.x, y + 20), 27, LETRA)
	_texto_en("para %s" % {&"valle": "Afganistán", &"selva": "el Amazonas", &"nieve": "el paso helado"}[Operaciones.mapa(_c.operacion)], Vector2(cuerpo.position.x + _ancho("Recomendados", 27) + 14, y + 21), 22, APAGADO)
	y += 44
	var ids := conviene(r[0])
	for i in ids.size():
		_tarjeta(StringName("conviene_" + ids[i]), Rect2(cuerpo.position.x + (i % columnas) * (w + 12), y + (i / columnas) * (h + 12), w, h), cuerpo, ids[i], null, true)
	y += ceilf(ids.size() / float(columnas)) * (h + 12) + 8
	return y


func _cuadros_de_ropa() -> void:
	pass


## `o`: una tuya. Sin ella es del catálogo: se dice si ya la tienes o cuánto cuesta.
func _tarjeta(id: StringName, caja: Rect2, cuerpo: Rect2, que: StringName, o: Objeto, recomendada: bool) -> void:
	if not caja.intersects(cuerpo):
		return
	var suyos := contenedores_de(ranura_abierta)
	var puesta := -1
	for k in suyos.size():
		if not suyos[k].objetos.is_empty() and (suyos[k].objetos[0] == o if o != null else suyos[k].objetos[0].id == que):
			puesta = k
	var mia := o
	if mia == null:
		for m in tengo(ranura_abierta) + juego.inventario.todo() + _c.deposito.objetos:
			if m.id == que:
				mia = m
				break
	boton(id, caja, "", puesta >= 0)
	_recortes[id] = cuerpo
	var muestra := mia if mia != null else Objeto.nuevo(que)
	_foto_en(que, Rect2(caja.position + Vector2(16, 34), Vector2(caja.size.x - 32, caja.size.y - 92)), 1.0 if mia != null or estante == &"tienda" else 0.45)
	if recomendada:
		draw_rect(Rect2(caja.position + Vector2(2, 2), Vector2(_ancho("Recomendado", 19) + 20, 27)), NARANJA)
		_texto_en("Recomendado", caja.position + Vector2(12, 16), 19, LETRA)
	elif o == null or tengo(ranura_abierta).filter(func(m: Objeto) -> bool: return m.id == que)[0] == o:
		_estrellas(que, caja.position + Vector2(26, 26), 13, cuerpo)
	if puesta >= 0:
		_texto_der("PUESTO" if suyos.size() == 1 else ["FRENTE", "ATRÁS"][puesta], Vector2(caja.end.x - 12, caja.position.y + 18), 20, NARANJA, true)
	else:
		_sellos(muestra, Vector2(caja.end.x - 22, caja.position.y + 20))
	_texto_max_izq(Objeto.CATALOGO[que].nombre, Vector2(caja.position.x + 12, caja.end.y - 46), 23, LETRA, caja.size.x - 24)
	# Izquierda: calibre, límite o para qué sirve. Derecha: balas o aguante, y si no lo tienes, lo que cuesta
	var dice := ""
	if muestra.es_arma() and muestra.caben() > 0:
		dice = Armeria.modos(muestra.id)
	elif muestra.es_cargador():
		dice = "Lleva %d" % muestra.caben()
	elif muestra.dato("limite") != null:
		dice = "Hasta %s kg" % decimal(muestra.dato("limite"))
	elif not suyos.any(func(c: Contenedor) -> bool: return c.es_para(muestra.dato("ranura"))):
		dice = "Llevas %d" % juego.inventario.cuantos(que)
	else:
		dice = "%s kg" % _centesimas(muestra.dato("kilos"))
	var derecha := _medida(muestra)
	var tono := LETRA
	if (mia == null and o == null) or estante == &"tienda":
		derecha = dolares(_c.precio(que))
		tono = AMBAR if _c.presupuesto >= _c.precio(que) else LED
	elif muestra.caben() > 0 and muestra.balas == 0:
		tono = LED
	elif muestra.dato("protege") != null:
		tono = _color_estado(muestra)
	_texto_der(derecha, Vector2(caja.end.x - 12, caja.end.y - 18), 21, tono)
	_texto_max_izq(dice, Vector2(caja.position.x + 12, caja.end.y - 18), 20, APAGADO, caja.size.x - 36 - _ancho(derecha, 21))
