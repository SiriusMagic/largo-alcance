class_name Ruedas
extends RefCounted
## Las ruedas de acciones: qué sale en cada una y qué pasa al elegir. Tocar el botón hace lo de siempre; mantenerlo abre su rueda,
## se elige corriendo el dedo y lo elegido queda para el toque corto. La pantalla (Hud) las dibuja y dice cuál se eligió.
## Cada opción: {id, texto, dato, icono | foto, viva}. Las apagadas se ven, pero no se pueden elegir.

## Botón -> rueda que abre al mantenerlo
const DE := {&"mochila": &"mochila", &"telemetro": &"herramientas", &"telemetro_caja": &"herramientas", &"placas": &"placas", &"recargar_valle": &"recarga", &"municion": &"recarga", &"recargar": &"recarga", &"cambiar": &"armas", &"jeringa": &"jeringa", &"granada": &"granadas", &"dron": &"drones"}
const TITULO := {&"mochila": ["MOCHILA", "Y SACOS"], &"herramientas": ["HERRA-", "MIENTAS"], &"placas": ["PLACAS"], &"recarga": ["RECARGA"], &"armas": ["ARMAS"], &"jeringa": ["INYEC-", "TORES"], &"granadas": ["GRANADAS"], &"drones": ["DRONES"]}
const ICONO := {&"mochila": "mochila", &"herramientas": "binoculares", &"placas": "placa", &"recarga": "recargar", &"armas": "rifle", &"jeringa": "jeringa", &"granadas": "granada", &"drones": "cuadro"}
const INYECTORES: Array[StringName] = [&"inyector_fuerza", &"inyector_aliento", &"inyector_pulso", &"inyector_coagulante"]
const HERRAMIENTAS: Array[StringName] = [&"telemetro", &"nocturna", &"termica", &"brujula", &"linterna", &"laser", &"energia", &"anemometro"]


static func opciones(j: Principal, cual: StringName) -> Array[Dictionary]:
	match cual:
		&"herramientas": return _herramientas(j)
		&"placas": return _placas(j)
		&"recarga": return _recarga(j)
		&"armas": return _armas(j)
		&"jeringa": return _jeringa(j)
		&"granadas": return _granadas(j)
		&"drones": return _drones(j)
		&"mochila": return _mochila(j)
	return []


## El avión que da vueltas sobre el objetivo y el pequeño que lanzas tú.
static func _drones(j: Principal) -> Array[Dictionary]:
	return [{"id": &"avion", "texto": "AVIÓN", "dato": "%d s" % ceili(j.dron.bateria) if j.dron != null else "aquí no", "icono": "dron", "viva": j.dron != null},
		{"id": &"chico", "texto": "PEQUEÑO", "dato": ("%d s" % ceili(j.chico.bateria) if j.chico.lo_llevas() else "no lo llevas") if j.chico != null else "aquí no", "icono": "cuadro", "viva": j.chico != null and j.chico.lo_llevas()}]


static func _granadas(j: Principal) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: StringName in Granada.CUALES:
		var hay := j.inventario.cuantos(id)
		lista.append({"id": id, "texto": Granada.CUALES[id][1], "dato": "×%d" % hay if hay > 0 else "—", "foto": id, "viva": hay > 0})
	return lista


## La que sale con el toque corto: la elegida o, si se acabó, otra que lleves. Vacío si no hay ninguna.
static func granada_lista(j: Principal) -> StringName:
	var cual := elegida(j, &"granadas")
	if j.inventario.cuantos(cual) > 0:
		return cual
	for id: StringName in Granada.CUALES:
		if j.inventario.cuantos(id) > 0:
			return id
	return &""


static func cuantas_granadas(j: Principal) -> int:
	return Granada.CUALES.keys().reduce(func(n: int, id: StringName) -> int: return n + j.inventario.cuantos(id), 0)


## Lo que hace el toque corto: lo último elegido, si todavía se puede.
static func elegida(j: Principal, cual: StringName) -> StringName:
	return j.campana.elegidos.get(cual, {&"herramientas": &"telemetro", &"recarga": &"auto", &"jeringa": &"inyector_fuerza", &"granadas": &"granada", &"drones": &"avion"}.get(cual, &""))


static func elegir(j: Principal, cual: StringName, id: StringName) -> void:
	match cual:
		&"mochila":
			match id:
				&"soltar": j.suelta.soltar()
				&"ponersela": j.suelta.ponersela()
				&"abrir": j._al_tocar(&"mochila")
				_: j.sacos.elegir(id)
		&"herramientas":
			j.campana.elegidos[cual] = id
			herramienta(j, id)
		&"placas":
			var o := _placa_de(j, String(id).get_slice("_", 1))
			if o != null:
				j.poner_placa(o, {"frente": j.inventario.frente, "espalda": j.inventario.espalda, "izq": j.inventario.costado_izq, "der": j.inventario.costado_der}[String(id).get_slice("_", 0)])
		&"recarga":
			# De apuro es para una vez; el tipo de cargador queda puesto
			if id != &"apuro":
				j.campana.elegidos[cual] = id
			recargar(j, id)
		&"armas":
			if id == &"manos":
				j.manos_libres()
			elif String(id).begins_with("guardada_"):
				j.sacar_guardada(int(String(id).get_slice("_", 1)))
			elif j.inventario.cargado(id) != null:
				j.empunar(id)
		&"jeringa":
			j.campana.elegidos[cual] = id
			inyectar(j, id)
		&"drones":
			j.campana.elegidos[cual] = id
			if j.dron_de_turno() != null:
				j.dron_de_turno().alternar()
		&"granadas":
			j.campana.elegidos[cual] = id
			j.hud.avisar("%s lista: toca para lanzarla" % (Granada.CUALES[id][1] as String).capitalize(), Hud.LETRA, 2.0)


## Arriba, dejarla en el suelo o ponérsela. Lo demás se arma con los sacos terreros que lleves.
static func _mochila(j: Principal) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var s := j.suelta
	if s.hay():
		lista.append({"id": &"ponersela", "texto": "PONÉRTELA", "dato": "+%s kg" % Lienzo.decimal(s.kilos()) if s.al_lado() else "%s m" % Lienzo.miles(ceili(s.lejos())), "icono": "mochila_sube", "viva": s.al_lado(), "por": "Tu mochila está %s" % s.donde()})
	else:
		var pesa := s.kilos()
		lista.append({"id": &"soltar", "texto": "AL SUELO", "dato": "−%s kg" % Lienzo.decimal(pesa) if pesa > 0.0 else "", "icono": "mochila_baja", "viva": pesa > 0.0, "por": "No llevas mochila"})
	var n := j.sacos.llevas()
	var no := "No llevas sacos terreros: están en SUMINISTROS" if not s.hay() else "No tienes sacos a mano"
	for d: Array in [[&"plataforma", "plataforma", "al alto del muro"], [&"tronera", "tronera", "con hueco"], [&"parapeto", "parapeto", "para tapar"], [&"cama", "cama_de_sacos", "1 fila"], [&"saco", "saco", "×%d" % n]]:
		lista.append({"id": d[0], "texto": Sacos.TIPOS[d[0]].corto, "dato": d[2] if n > 0 else "—", "icono": d[1], "viva": n > 0, "por": no})
	lista.append({"id": &"abrir", "texto": "ABRIR", "dato": "", "icono": "morral", "viva": true})
	return lista


# --- Herramientas -------------------------------------------------------------------------

static func _herramientas(j: Principal) -> Array[Dictionary]:
	var inv := j.inventario
	var v := j.vida
	var lista: Array[Dictionary] = []
	var termica := (inv.clip.objetos if not inv.clip.objetos.is_empty() else inv.todo()).filter(func(o: Objeto) -> bool: return inv.clip.es_para(o.dato("ranura")) and o.dato("termica", false))
	for id in HERRAMIENTAS:
		match id:
			&"telemetro":
				var hay := inv.lleva(inv.visor)
				lista.append({"id": id, "texto": "TELÉMETRO", "dato": ("en la mochila" if inv.visor.objetos.is_empty() else "%d %%" % roundi(v.pila)) if hay else "", "icono": "binoculares", "viva": hay})
			&"nocturna":
				var hay := inv.lleva(inv.nocturnas)
				lista.append({"id": id, "texto": "NOCTURNA", "dato": ("en la mochila" if inv.nocturnas.objetos.is_empty() else "puesta" if j.nocturna and not j.termica() else "%d %%" % roundi(v.pila_gafas)) if hay else "", "icono": "gafas_nocturnas", "viva": hay})
			&"termica":
				lista.append({"id": id, "texto": "TÉRMICA", "dato": "por la mira" if not termica.is_empty() else "", "icono": "calor", "viva": not termica.is_empty() and j.inventario.la_de_precision() != &""})
			&"brujula":
				lista.append({"id": id, "texto": "BRÚJULA", "dato": "rumbo", "icono": "brujula", "viva": inv.cuantos(&"brujula") > 0})
			&"linterna":
				lista.append({"id": id, "texto": "LINTERNA", "dato": "encendida" if j.linterna_puesta else "", "icono": "linterna", "viva": inv.cuantos(&"linterna") > 0})
			&"anemometro":
				lista.append({"id": id, "texto": "ANEMÓMETRO", "dato": "midiendo" if j.anemometro.abierto else "viento", "icono": "helice", "viva": inv.cuantos(&"anemometro") > 0})
			&"laser":
				lista.append({"id": id, "texto": "LÁSER", "dato": "encendido" if j.laser_puesto else "", "icono": "laser", "viva": inv.lleva(inv.laser)})
			&"energia":
				lista.append({"id": id, "texto": "PANEL SOLAR", "dato": "", "icono": "sol", "viva": inv.lleva(inv.panel)})
	return lista


static func herramienta(j: Principal, id: StringName) -> void:
	for o in _herramientas(j):
		if o.id == id and not o.viva:
			j.hud.avisar("No llevas %s" % {&"telemetro": "telémetro", &"nocturna": "visión nocturna", &"termica": "mira térmica en el rifle", &"brujula": "brújula", &"linterna": "linterna", &"laser": "láser", &"energia": "panel solar", &"anemometro": "anemómetro: está en la tienda"}[id], Hud.AMBAR, 2.0)
			return
	match id:
		&"telemetro":
			j._cambiar_vista(Jugador.Vista.VALLE if j.jugador.vista == Jugador.Vista.TELEMETRO else Jugador.Vista.TELEMETRO)
		&"nocturna":
			j.alternar_nocturna()
		&"termica":
			if j.inventario.clip.objetos.is_empty():
				for o in j.inventario.todo():
					if j.inventario.clip.es_para(o.dato("ranura")) and o.dato("termica", false):
						j.inventario.cambiar_pieza(o, j.inventario.clip)
						break
			if not j.de_mira():
				j.empunar(j.inventario.la_de_precision())       # la térmica va en el rifle de precisión
			if j.jugador.vista != Jugador.Vista.MIRA:
				j._cambiar_vista(Jugador.Vista.MIRA)
			if j.jugador.vista == Jugador.Vista.MIRA:
				j.alternar_nocturna()
		&"brujula":
			j.mirar_brujula()
		&"anemometro":
			j.anemometro.alternar()
		&"linterna":
			j.alternar_linterna()
		&"laser":
			j.inventario.traer(j.inventario.laser)
			j.alternar_laser()
		&"energia":
			j.inventario.traer(j.inventario.panel)
			j.hud.energia_abierta = not j.hud.energia_abierta


# --- Placas -------------------------------------------------------------------------------

## Las que llevas guardadas, de la mejor a la peor. Iguales y con el mismo desgaste cuentan como una.
static func placas_guardadas(j: Principal) -> Array[Objeto]:
	var lista: Array[Objeto] = []
	for o in j.inventario.todo():
		if o.dato("ranura") == &"placa" and o.estado > 0.0:
			lista.append(o)
	lista.sort_custom(func(a: Objeto, b: Objeto) -> bool: return aguante(a) > aguante(b))
	return lista


## Cuánto daño le queda por parar.
static func aguante(o: Objeto) -> float:
	return 0.0 if o == null else (o.dato("aguanta") as float) * o.estado / 100.0 * (o.dato("protege") as float) * (o.dato("cubre", 1.0) as float)


static func _placa_de(j: Principal, clave: String) -> Objeto:
	var i := int(clave)
	var hay := placas_guardadas(j)
	return hay[i] if i < hay.size() else null


static func _placas(j: Principal) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var hay := placas_guardadas(j)
	if j.inventario.costado_izq.sostiene():
		# Chaleco de cuatro: dos para el frente arriba, dos para la espalda abajo y una por costado
		for d: Array in [["frente_", 1], ["der_", 0], ["espalda_", 1], ["espalda_", 0], ["izq_", 0], ["frente_", 0]]:
			lista.append(_opcion_placa(hay, d[1], d[0]))
		return lista
	# Arriba las tres para el frente; abajo, de derecha a izquierda, las tres para la espalda
	for k: int in [1, 2]:
		lista.append(_opcion_placa(hay, k, "frente_"))
	for k: int in [2, 1, 0]:
		lista.append(_opcion_placa(hay, k, "espalda_"))
	lista.append(_opcion_placa(hay, 0, "frente_"))
	return lista


static func _opcion_placa(hay: Array[Objeto], k: int, donde: String) -> Dictionary:
	var o: Objeto = hay[k] if k < hay.size() else null
	return {"id": StringName(donde + str(k)), "texto": {"frente_": "FRENTE", "espalda_": "ESPALDA", "izq_": "IZQUIERDA", "der_": "DERECHA"}[donde], "dato": "—" if o == null else "%s %d %%" % [(o.dato("material", "") as String).split(" ")[0], ceili(o.estado)], "foto": &"placa_ceramica" if o == null else o.id, "viva": o != null}


## La que más falta hace: la ranura vacía o rota primero; si las dos están bien, nada. Devuelve [placa, contenedor] o vacío.
static func placa_que_falta(j: Principal) -> Array:
	var hay := placas_guardadas(j)
	if hay.is_empty() or j.inventario.torso.objetos.is_empty():
		return []
	var peor: Contenedor = null
	for c: Contenedor in j.inventario.sitios_de_placa():
		if peor == null or _tiene(c) < _tiene(peor) - 0.01:
			peor = c
	if peor == null:
		return []
	return [hay[0], peor] if aguante(hay[0]) > _tiene(peor) * 1.05 + 0.5 else []


static func _tiene(c: Contenedor) -> float:
	return 0.0 if c.objetos.is_empty() else aguante(c.objetos[0])


# --- Recarga ------------------------------------------------------------------------------

## De qué está lleno un cargador, para juntarlos: un tipo, o los dos de una mezcla.
static func mezcla(o: Objeto) -> String:
	var tipos: Array[String] = []
	for t in o.tiros:
		if not String(t) in tipos:
			tipos.append(String(t))
	tipos.sort()
	return "+".join(tipos)


static func _recarga(j: Principal) -> Array[Dictionary]:
	var inv := j.inventario
	var a := inv.cargado(j.arma)
	var lista: Array[Dictionary] = []
	var mejor := inv.mejor_cargador(j.arma) if a != null else null
	lista.append({"id": &"auto", "texto": "MÁS LLENO", "dato": "%d balas" % mejor.balas if mejor != null else ("una a una" if a != null and j._suelta() != &"" else "—"), "icono": "recargar", "viva": a != null})
	lista.append({"id": &"apuro", "texto": "DE APURO", "dato": "cae al suelo", "icono": "rayo", "viva": mejor != null})
	if a == null:
		return lista
	var grupos := {}                          # mezcla -> [cuántos, balas del más lleno]
	for o in inv.todo():
		if o.entra_en(a.id) and o.balas > 0:
			var suyo: Array = grupos.get(mezcla(o), [0, 0])
			grupos[mezcla(o)] = [suyo[0] + 1, maxi(suyo[1], o.balas)]
	for t: StringName in a.acepta():
		if not grupos.has(String(t)):
			grupos[String(t)] = [0, 0]
	for g: String in grupos:
		var tipo := StringName(g.split("+")[-1])
		var sueltas := inv.sueltas(StringName(g)) if not "+" in g else 0
		var n: int = grupos[g][0]
		if lista.size() < 8:
			lista.append({"id": StringName(g), "texto": "MEZCLA" if "+" in g else (Objeto.BALAS[tipo].nombre as String).to_upper(), "dato": "%d carg. de %d" % grupos[g] if n > 0 else ("%d sueltas" % sueltas if sueltas > 0 else "—"), "icono": "bala", "color": Objeto.BALAS[tipo].punta, "viva": n > 0 or sueltas > 0})
	return lista


static func recargar(j: Principal, id: StringName) -> void:
	match id:
		&"auto":
			j.empezar_a_recargar()
			return
		&"apuro":
			var mejor := j.inventario.mejor_cargador(j.arma)
			if mejor != null:
				j.empezar_a_recargar(mejor, true)
			return
	var a := j.inventario.cargado(j.arma)
	if a == null:
		return
	var con: Objeto = null
	for o in j.inventario.todo():
		if o.entra_en(a.id) and o.balas > 0 and mezcla(o) == String(id) and (con == null or o.balas > con.balas):
			con = o
	if con != null and mezcla(a) == String(id) and con.balas <= a.balas:
		return                                # el puesto ya es de esos y está igual o más lleno
	if con != null:
		j.empezar_a_recargar(con)
	elif not "+" in String(id) and id in a.acepta() and j.inventario.sueltas(id) > 0:
		if j.recargando > 0.0:
			j.cancelar_recarga()
		j._balas_que_quiero = id
		j.empezar_a_recargar()
	else:
		j.empezar_a_recargar()


# --- Armas --------------------------------------------------------------------------------

static func _armas(j: Principal) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for d: Array in [[&"rifle", "EN ARMAS"], [&"larga", "ESPALDA"], [&"manos", "MANOS LIBRES"], [&"pistola", "PISTOLA"]]:
		if d[0] == &"manos":
			lista.append({"id": &"manos", "texto": "MANOS LIBRES", "dato": "todo a la espalda", "icono": "mano", "viva": true})
			continue
		var o := j.inventario.cargado(d[0])
		lista.append({"id": d[0], "texto": d[1] if o == null else (Armeria.ARMAS[o.id].breve as String), "dato": "vacía" if o == null else "%d/%d" % [o.balas, o.caben()], "foto": {&"rifle": &"rifle", &"larga": &"carabina", &"pistola": &"pistola"}[d[0]] if o == null else o.id, "viva": o != null})
	# Las que van en la mochila también se pueden sacar aquí mismo
	var guardadas := armas_guardadas(j)
	for i in mini(guardadas.size(), 3):
		lista.append({"id": StringName("guardada_%d" % i), "texto": (Armeria.ARMAS[guardadas[i].id].breve as String), "dato": "en la mochila" if guardadas[i] in j.inventario.todo() else "del caído", "foto": guardadas[i].id, "viva": true})
	return lista


static func armas_guardadas(j: Principal) -> Array[Objeto]:
	var lista: Array[Objeto] = []
	for o in j.inventario.todo():
		if o.es_arma() and Armeria.ARMAS[o.id].ranura != &"filo":
			lista.append(o)
	# Y la del caído que tienes al lado
	var b := j.inventario.bulto_cerca(j.jugador.global_position)
	if b != null and b.cuerpo != &"":
		for o in b.dentro.objetos:
			if o.es_arma() and Armeria.ARMAS[o.id].ranura != &"filo":
				lista.push_front(o)
	return lista


# --- Inyectores ---------------------------------------------------------------------------

static func _jeringa(j: Principal) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id in INYECTORES:
		var n := j.inventario.cuantos(id)
		lista.append({"id": id, "texto": {&"inyector_fuerza": "FUERZA", &"inyector_aliento": "ALIENTO", &"inyector_pulso": "CALMA", &"inyector_coagulante": "COAGULANTE"}[id], "dato": "×%d" % n, "icono": "jeringa", "color": {&"inyector_fuerza": Color("e8893a"), &"inyector_aliento": Color("6ec3dd"), &"inyector_pulso": Color("a593e8"), &"inyector_coagulante": Color("e0574a")}[id], "viva": n > 0})
	return lista


static func cuantos_inyectores(j: Principal) -> int:
	return INYECTORES.reduce(func(n: int, id: StringName) -> int: return n + j.inventario.cuantos(id), 0)


static func inyectar(j: Principal, id: StringName) -> void:
	var usar := id
	if j.inventario.cuantos(usar) == 0:
		for otro in INYECTORES:
			if j.inventario.cuantos(otro) > 0 and otro != &"inyector_coagulante":
				usar = otro
				break
	if j.inventario.cuantos(usar) == 0:
		j.hud.avisar("No llevas inyectores", Hud.AMBAR, 2.0)
		return
	for o in j.inventario.todo():
		if o.id == usar:
			j.consumir(o)
			return
