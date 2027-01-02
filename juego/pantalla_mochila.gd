class_name PantallaMochila
extends Lienzo
## Pantalla completa del equipo: cuadrículas, operador en 3D, panel vital, misión y mapa.
## Tocar elige, arrastrar mueve, y con algo elegido, tocar un hueco lo lleva ahí.

signal cerrada

const PESTANAS: Array = [[&"mochila", "Mochila"], [&"vida", "Vida"], [&"mision", "Misión"], [&"mapa", "Mapa"]]
## Lo que llevas, de arriba abajo en una sola lista. El riel de iconos salta a cada parte.
const SECCIONES: Array = [[&"puesto", "Puesto", "casco"], [&"armas", "Armas", "rifle"], [&"rapido", "Uso rápido", "rayo"], [&"bolsillos", "Bolsillos", "pantalon"],
	[&"chaleco", "Chaleco", "chaleco"], [&"mochila", "Mochila", "mochila"], [&"fuerte", "Caja fuerte", "candado"], [&"llavero", "Llavero", "llave"]]
const SALTO := 0.28                  ## lo que tarda en llegar a la parte que tocas en el riel
const SOSTENER := 0.16               ## segundos con el dedo quieto para levantar algo de una lista
const ACCIONES := {&"abrir": "ABRIR", &"doblar": "DOBLAR", &"desdoblar": "DESDOBLAR", &"usar": "USAR", &"fijar": "FIJAR", &"girar": "GIRAR", &"soltar": "SOLTAR",
	&"guardar": "GUARDAR", &"cargar": "CARGAR", &"recargar_cargador": "LLENAR", &"quitar_municion": "VACIAR",
	&"poner": "EQUIPAR", &"al_frente": "AL FRENTE", &"a_la_espalda": "A LA ESPALDA", &"al_costado": "AL COSTADO", &"ordenar": "ORDENAR TODO"}
const FONDO := Color("14181b")
const LINEA := Color(0.55, 0.60, 0.62, 0.30)
const SEGUNDOS_BALA := 0.38         ## meter o sacar una bala del cargador
const SEGUNDOS_PLACA := 2.4
const SIN_SITIO := Inventario.NO_CABE

var juego: Principal
var pestana := &"mochila"
var filtro := &"todo"
var elegido: Objeto
var ventana: Contenedor             ## lo que está abierto en la ventana flotante
var ventana_bulto: Inventario.Bulto
var buscando := false
## El cargador o el arma que se está llenando
var cargando: Objeto:
	set(o):
		cargando = o
		if o != null and not tipo_bala in o.acepta():
			tipo_bala = o.acepta()[0]
var tipo_bala := &"match"           ## con cuál se llena
var tarea := {}                     ## {texto, falta, total, hacer}: lo que toma tiempo

var _celda := 88.0
var _zonas: Array = []              ## [Contenedor, esquina, lado de la celda, recuadro que se ve]
var _botones := {}
var _recortes := {}                 ## botón -> la parte de la lista que se ve: fuera de ahí no se toca
var _bajo := &""                    ## botón bajo el dedo
var _apretado := 0.0
var corrido := {}                   ## lista -> píxeles que se bajó
var _corriendo := false             ## moviendo la lista con el dedo
var _impulso := 0.0
var _viaje := {}                    ## {de, a, t}: camino a la parte que se tocó en el riel
var _parte := &""                   ## la que se tocó, hasta que se mueva la lista a mano
var _caja_lista := Rect2()
var _alto_lista := 0.0
var _puntos := {}                   ## parte -> a qué altura de la lista empieza
var _casillas: Array = []           ## [Contenedor, recuadro, título, sombra]
var _letreros: Array = []           ## [punto, texto, tamaño, color]
var _dedo := -1
var _inicio := Vector2.ZERO
var _donde := Vector2.ZERO
var _agarrado: Objeto
var _agarre := Vector2.ZERO         ## dónde lo tomó, desde su esquina
var _moviendo := false
var _girando := false               ## arrastrando al operador
var _aviso := ""
var _aviso_color := LETRA
var _aviso_tiempo := 0.0
var _fotos := Maquetas.new()
var _estudio := SubViewport.new()
var _operador := Operador.new()
var _vuelta := PI - 0.25
var _tiempo := 0.0
var _mapa: ImageTexture


func _ready() -> void:
	_preparar()
	visible = false
	add_child(_fotos)
	_armar_estudio()


func _armar_estudio() -> void:
	_estudio.own_world_3d = true
	_estudio.transparent_bg = true
	_estudio.msaa_3d = Viewport.MSAA_4X
	_estudio.size = Vector2i(680, 960)
	_estudio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_estudio)
	_estudio.add_child(_operador)
	_operador.posar()
	var camara := Camera3D.new()
	camara.fov = 24.0
	camara.position = Vector3(0, 0.97, 4.75)
	_estudio.add_child(camara)
	for luz: Array in [[Vector3(-38, -32, 0), 1.15, Color(1.0, 0.96, 0.90)], [Vector3(-15, 140, 0), 0.7, Color(0.75, 0.85, 1.0)]]:
		var sol := DirectionalLight3D.new()
		sol.rotation_degrees = luz[0]
		sol.light_energy = luz[1]
		sol.light_color = luz[2]
		_estudio.add_child(sol)
	var mundo := WorldEnvironment.new()
	var a := Environment.new()
	a.background_mode = Environment.BG_CLEAR_COLOR
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color(0.78, 0.84, 0.92)
	a.ambient_light_energy = 0.55
	mundo.environment = a
	_estudio.add_child(mundo)


func abrir(bulto: Inventario.Bulto = null) -> void:
	visible = true
	pestana = &"mochila"
	elegido = null
	_dedo = -1
	_agarrado = null
	_moviendo = false
	_previo = []
	corrido[&"equipo"] = 0.0
	_viaje = {}
	_parte = &""
	_impulso = 0.0
	_fotos.retratar()
	_estudio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	ventana = null
	ventana_bulto = null
	cargando = null
	tarea = {}
	if bulto != null:
		ventana = bulto.dentro
		ventana_bulto = bulto
		buscando = true
		_ubicar()
		corrido[&"equipo"] = _puntos[&"mochila"]
	_ubicar()


func cerrar() -> void:
	visible = false
	_estudio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	cerrada.emit()


func avisar(texto: String, color := LETRA) -> void:
	_aviso = texto
	_aviso_color = color
	_aviso_tiempo = 2.6


func _process(delta: float) -> void:
	if not visible:
		return
	_tiempo += delta
	_aviso_tiempo -= delta
	_apretado += delta
	_rodar(delta)
	_operador.rotation.y = _vuelta
	_operador.animar(0.0, delta)
	if get_tree().paused:
		juego.vida.fase = fposmod(juego.vida.fase + delta * juego.vida.pulso / 60.0, 1000.0)
	_avanzar_tarea(delta)
	if ventana != null and buscando and ventana.buscar(delta):
		juego.sonar(&"clic", -12.0, 1.2)
		if ventana.buscado:
			avisar("Ya registraste todo", VERDE)
	_ubicar()
	queue_redraw()


# --- Lo que toma tiempo --------------------------------------------------------

func empezar(texto: String, segundos: float, hacer: Callable) -> void:
	tarea = {"texto": texto, "falta": segundos, "total": segundos, "hacer": hacer}


func _avanzar_tarea(delta: float) -> void:
	if tarea.is_empty():
		return
	tarea.falta -= delta
	if tarea.falta > 0.0:
		return
	var hacer: Callable = tarea.hacer
	tarea = {}
	hacer.call()


## Bala por bala hasta llenar, vaciar o quedarse sin sueltas. `cuantas` 1 es un solo toque.
func meter_balas(o: Objeto, tipo: StringName, cuantas := 99, de: Objeto = null) -> void:
	# `de`: la caja que se soltó encima, aunque esté en el suelo o en un cuerpo
	if de != null and juego.inventario.contenedor_de(de) == null:
		de = null
	if not tipo in o.acepta():
		avisar("Esas balas no son para eso", LED)
	elif o.balas >= o.caben():
		avisar("El cargador ya está lleno")
	elif de == null and juego.inventario.sueltas(tipo) == 0:
		avisar("No te quedan balas %s sueltas" % Objeto.BALAS[tipo].nombre, AMBAR)
	else:
		empezar("Metiendo balas", minf(SEGUNDOS_BALA, 6.0 / o.caben()), func() -> void:
			if juego.inventario.meter_bala(o, tipo, de):
				juego.sonar(&"clic", -8.0, 0.9 + o.balas * 0.06)
			var queda: bool = juego.inventario.contenedor_de(de) != null if de != null else juego.inventario.sueltas(tipo) > 0
			if cuantas > 1 and o.balas < o.caben() and queda:
				meter_balas(o, tipo, cuantas - 1, de)
			_limpiar_bultos())


func sacar_balas(o: Objeto, cuantas := 99) -> void:
	if o.balas == 0:
		avisar("El cargador está vacío")
		return
	empezar("Sacando balas", minf(SEGUNDOS_BALA, 6.0 / o.caben()), func() -> void:
		if not juego.inventario.sacar_bala(o):
			avisar(SIN_SITIO + " para las balas sueltas", LED)
			return
		juego.sonar(&"clic", -8.0, 0.8)
		if cuantas > 1 and o.balas > 0:
			sacar_balas(o, cuantas - 1))


## De un cargador ajeno se sacan todas juntas, a una sola pila.
func descargar(o: Objeto) -> void:
	if o.balas == 0:
		avisar("Está vacío")
		return
	empezar("Descargando", 1.2, func() -> void:
		var n := juego.inventario.vaciar_cargador(o)
		juego.sonar(&"cartucho", -8.0, 0.9)
		avisar("Tomaste %d balas" % n if o.balas == 0 else "Tomaste %d: ya no hay sitio" % n, VERDE if o.balas == 0 else LED))


## En el valle, casco, auricular y buff se ponen de una vez.
func ponerse(o: Objeto) -> void:
	for c in juego.inventario.ranuras():
		if c.ranura == o.dato("ranura"):    # el arma larga vuelve a su lugar de siempre; para ponerla en el otro, se arrastra
			if juego.inventario.cambiar_pieza(o, c):
				juego.sonar(&"clic", -8.0, 0.8)
				avisar("%s: %s" % [c.nombre, o.dato("nombre")], VERDE)
				vestir()
				elegido = null
			else:
				avisar(_estorban() if juego.inventario.faltan > 0 else SIN_SITIO + " para lo que llevas puesto", LED)
			return


func _estorban() -> String:
	var n := juego.inventario.faltan
	return "Libera o mueve %d objeto%s primero" % [n, "" if n == 1 else "s"]


## El operador de la pantalla y el del valle llevan lo mismo.
func vestir() -> void:
	juego.vestir()


func poner_traje(traje: Dictionary) -> void:
	_operador.rehacer(traje)
	_operador.posar()


func poner_placa(o: Objeto, en: Contenedor) -> void:
	empezar("Cambiando la placa", SEGUNDOS_PLACA, func() -> void:
		if juego.inventario.cambiar_pieza(o, en):
			juego.sonar(&"recarga", -8.0, 0.8)
			avisar("%s lista" % en.nombre, VERDE)
			elegido = null
			_limpiar_bultos()
		else:
			avisar(SIN_SITIO + " para la placa vieja", LED))


# --- Dónde va cada cosa ------------------------------------------------------

func _izquierda() -> float:
	return _margen.x + 104.0


func _ancho_panel() -> float:
	return _celda * 7.0 + 34.0


func _derecha() -> Rect2:
	return Rect2(size.x - _margen.x - 300, 96, 300, size.y - 120)


## Entre la cuadrícula y el panel vital: ahí van el operador y las ventanas, sin tapar nada más.
func _centro_libre() -> Rect2:
	var x := _izquierda() + _ancho_panel() + 16.0
	return Rect2(x, 84, _derecha().position.x - x - 16.0, size.y - 100)


func _ubicar() -> void:
	_botones.clear()
	_recortes.clear()
	_zonas.clear()
	var x := _margen.x + 40.0
	for p: Array in PESTANAS:
		_botones[StringName("pestana_" + p[0])] = Rect2(x, 12, 186, 52)
		x += 196.0
	_botones[&"cerrar"] = Rect2(size.x - _margen.x - 150, 10, 150, 56)
	if pestana == &"vida":
		_ubicar_vida()
	if pestana != &"mochila":
		return
	_celda = clampf((size.y - 76 - 92 - 3 * 42 - 88 - 20) / 7.0, 78.0, 104.0)
	var panel_y := size.y - 84 - 92
	_armar_lista(Rect2(_izquierda() + 17, 170, _celda * 7, 84 + panel_y - 170 - 6), _celda)
	_riel(Rect2(_margen.x, 88, 72, size.y - 110))
	# Barra de abajo: solo lo que se puede hacer con lo elegido
	var lista: Array[StringName] = [&"ordenar"]
	if elegido != null:
		lista = elegido.acciones(_es_ajeno(elegido))
		var en := juego.inventario.contenedor_de(elegido)
		if en != null and en.ranura != &"":
			lista.erase(&"poner")
			lista.erase(&"girar")
			lista.erase(&"al_frente")
			lista.erase(&"a_la_espalda")
			lista.erase(&"abrir")
			lista.append(&"guardar")
	if elegido == null:
		_botones[&"hacer_ordenar"] = Rect2(_izquierda(), size.y - 80, 170, 62)
	else:
		# De derecha a izquierda: cerrar, soltar, girar y mirar con icono; antes, lo que tiene palabra
		var x_fin := size.x - _margen.x
		for id: StringName in [&"nada", &"soltar", &"girar", &"mirar"]:
			if id in [&"nada", &"mirar"] or lista.has(id):
				_botones[StringName("hacer_" + id)] = Rect2(x_fin - 78, size.y - 80, 78, 62)
				x_fin -= 90.0
			lista.erase(id)
		var libre := x_fin - (_izquierda() + 400.0)
		var ancho := minf(176.0, (libre - 12.0 * (lista.size() - 1)) / maxi(lista.size(), 1))
		for i in lista.size():
			_botones[StringName("hacer_" + lista[lista.size() - 1 - i])] = Rect2(x_fin - (i + 1) * ancho - i * 12.0, size.y - 80, ancho, 62)
	if cargando != null:
		_ubicar_cargador()
	elif ventana != null:
		var marco := _marco_ventana()
		var esquina := marco.position + Vector2((marco.size.x - ventana.ancho * _celda) * 0.5, 74)
		_zonas.append([ventana, esquina, _celda, Rect2(esquina, Vector2(ventana.ancho, ventana.alto) * _celda)])
		_botones[&"ventana_x"] = Rect2(marco.end.x - 62, marco.position.y + 6, 56, 52)
		var medio := (marco.size.x - 44) * 0.5
		if not ventana.buscado:
			_botones[&"ventana_buscar"] = Rect2(marco.position.x + 16, marco.end.y - 72, medio, 56)
		_botones[&"ventana_todo"] = Rect2(marco.position.x + 28 + medio, marco.end.y - 72, medio, 56)


# --- La lista del equipo ---------------------------------------------------------

## Las partes de la lista y su orden.
func secciones() -> Array:
	return SECCIONES


## Acomoda la lista dentro de `caja`, según cuánto se bajó. El chaleco y la mochila solo tienen celdas si están puestos.
func _armar_lista(caja: Rect2, celda: float) -> void:
	var inv := juego.inventario
	_caja_lista = caja
	_casillas.clear()
	_letreros.clear()
	_puntos.clear()
	corrido[&"equipo"] = clampf(corrido.get(&"equipo", 0.0), 0.0, maxf(0.0, _alto_lista - caja.size.y))
	var arriba := caja.position.y - (corrido[&"equipo"] as float)
	var y := arriba
	for s: Array in secciones():
		_puntos[s[0]] = y - arriba
		_letreros.append([Vector2(caja.position.x, y + 20), s[1], 26, LETRA])
		y += 42
		match s[0]:
			&"puesto":
				y = _fila(y, celda * 1.32, [[inv.cabeza, 1.0, "Casco", &"casco"], [inv.oidos, 1.0, "Auricular", &"auricular"], [inv.cara, 1.0, "Máscara", &"buff"]])
				y = _fila(y, celda * 1.32, [[inv.visor, 1.0, "Telémetro", &"telemetro_3000"], [inv.nocturnas, 1.0, "Nocturna", &"gafas_verdes"], [inv.capa, 1.0, "Ghillie", &"ghillie_arido"]])
			&"armas":
				y = _fila(y, celda * 1.55, [[inv.arnes, 1.0, "En armas", &"rifle"]])
				y = _fila(y, celda * 1.45, [[inv.colgada, 1.0, "Arma en la espalda", &"carabina"]])
				y = _fila(y, celda * 1.32, [[inv.pistolera, 1.2, "Pistola", &"pistola"], [inv.filo, 1.2, "Cuchillo", &"cuchillo"]])
				y = _fila(y, celda * 1.32, [[inv.clip, 1.3, "Visor nocturno de mira", &"clip_verde"], [inv.laser, 1.0, "Láser", &"laser_rojo"], [inv.malla, 1.0, "Malla de la mira", &"malla_mira"]])
			&"rapido":
				var ancho := (caja.size.x - 24) / 4.0
				for i in 4:
					_boton_de_lista(StringName("rapido_%d" % i), Rect2(caja.position.x + i * (ancho + 8), y, ancho, celda * 1.32))
				y += celda * 1.32 + 8
			&"bolsillos":
				_letreros.append([Vector2(caja.position.x + celda * 4 + 16, y + celda * 0.5), "Recargas rápido", 20, APAGADO])
				y = _cuadricula(inv.bolsillos, y, celda)
			&"chaleco":
				if inv.chaleco.ancho * inv.chaleco.alto > 0:
					_letreros.append([Vector2(caja.position.x + 118, _puntos[&"chaleco"] + arriba + 21), bolsas_en_palabras(inv.chaleco), 20, APAGADO])
					_boton_de_lista(&"orden_chaleco", Rect2(caja.end.x - 128, _puntos[&"chaleco"] + arriba + 2, 128, 34))
				y = _pieza_y_celdas(y, celda, [[inv.torso, 1.7, "Chaleco", &"chaleco"], [inv.frente, 1.2, "Placa frente", &"placa_ceramica"], [inv.espalda, 1.2, "Placa atrás", &"placa_ceramica"]] + ([[inv.costado_izq, 1.2, "Costado izq.", &"placa_ceramica"], [inv.costado_der, 1.2, "Costado der.", &"placa_ceramica"]] if inv.costado_izq.sostiene() else []), inv.chaleco)
			&"mochila":
				if inv.mochila.ancho * inv.mochila.alto > 0:
					_letreros.append([Vector2(caja.position.x + 118, _puntos[&"mochila"] + arriba + 21), _celdas_en_palabras(inv.mochila), 20, APAGADO])
					_boton_de_lista(&"orden_mochila", Rect2(caja.end.x - 128, _puntos[&"mochila"] + arriba + 2, 128, 34))
				y = _pieza_y_celdas(y, celda, [[inv.espaldar, 1.9, "Mochila", &"mochila_media"], [inv.panel, 1.3, "Panel solar", &"panel_solar"], [inv.salto, 1.5, "Paracaídas", &"paracaidas"]], inv.mochila)
			&"fuerte":
				var x := caja.position.x + celda * 2 + 20
				var k := 0
				for fila in _partir("Si caes o abandonas, pierdes lo que recogiste en esa salida. Lo que pongas aquí, no.", caja.size.x - celda * 2 - 24, 22):
					_letreros.append([Vector2(x, y + 24 + k * 29), fila, 22, APAGADO])
					k += 1
				y = _cuadricula(inv.fuerte, y, celda)
			&"llavero":
				var k := 0
				for fila in _partir("Llaves de las casas cerradas. No se pierden.", caja.size.x - celda * 3 - 24, 22):
					_letreros.append([Vector2(caja.position.x + celda * 3 + 20, y + 24 + k * 29), fila, 22, APAGADO])
					k += 1
				y = _cuadricula(inv.llavero, y, celda)
		y += 14
	_alto_lista = y - arriba


## Una fila de ranuras que se reparten el ancho según su peso.
func _fila(y: float, alto: float, lista: Array) -> float:
	var total := 0.0
	for d: Array in lista:
		total += d[1]
	var libre := _caja_lista.size.x - 8.0 * (lista.size() - 1)
	var x := _caja_lista.position.x
	for d: Array in lista:
		var caja := Rect2(x, y, libre * (d[1] as float) / total, alto)
		_casillas.append([d[0], caja, d[2], d[3]])
		if caja.intersects(_caja_lista):
			_zonas.append([d[0], caja.position, 1.0, caja.intersection(_caja_lista)])
		x += caja.size.x + 8.0
	return y + alto + 8.0


## Lo que se lleva puesto, en su cuadro de la esquina, y sus celdas afuera, a la derecha. `lista`: [contenedor, alto en celdas, título, sombra].
func _pieza_y_celdas(y: float, celda: float, lista: Array, c: Contenedor) -> float:
	var ancho := _caja_lista.size.x - celda * 5.0 - 12.0
	var abajo := y
	for d: Array in lista:
		var caja := Rect2(_caja_lista.position.x, abajo, ancho, celda * (d[1] as float))
		_casillas.append([d[0], caja, d[2], d[3]])
		if caja.intersects(_caja_lista):
			_zonas.append([d[0], caja.position, 1.0, caja.intersection(_caja_lista)])
		abajo += caja.size.y + 8.0
	if c.ancho * c.alto > 0:
		abajo = maxf(abajo, _cuadricula(c, y, celda, ancho + 12.0))
	return abajo


## Lo de la mochila: cuántas celdas están ocupadas y cuántas tiene. En cualquiera va cualquier cosa.
static func _celdas_en_palabras(c: Contenedor) -> String:
	var van := c.objetos.reduce(func(n: int, o: Objeto) -> int: return n + o.medida().x * o.medida().y, 0) as int
	return "%d de %d celdas" % [van, c.ancho * c.alto]


## Lo que tiene el chaleco, dicho corto: "3 bolsas largas, 2 bolsas y 5 bolsillos". Son formas: en cualquiera va lo que quepa.
static func bolsas_en_palabras(c: Contenedor) -> String:
	var partes: Array[String] = []
	for k: Array in [[&"cargador", "bolsa larga", "largas"], [&"bolsa", "bolsa", "bolsas"], [&"bolsillo", "bolsillo", "bolsillos"]]:
		var n := c.bloques.filter(func(b: Array) -> bool: return b[1] == k[0]).size()
		if n > 0:
			partes.append("%d %s" % [n, k[1] if n == 1 else k[2]])
	return partes[0] if partes.size() == 1 else "%s y %s" % [", ".join(partes.slice(0, -1)), partes[-1]] if not partes.is_empty() else ""


func _cuadricula(c: Contenedor, y: float, celda: float, corre := 0.0) -> float:
	var caja := Rect2(_caja_lista.position.x + corre, y, celda * c.ancho, celda * c.alto)
	_casillas.append([c, caja, "", &""])
	if caja.intersects(_caja_lista):
		_zonas.append([c, caja.position, celda, caja.intersection(_caja_lista)])
	return y + caja.size.y + 8.0


func _boton_de_lista(id: StringName, caja: Rect2) -> void:
	if _caja_lista.encloses(caja):
		_botones[id] = caja
		_recortes[id] = _caja_lista


func _riel(caja: Rect2) -> void:
	var partes := secciones()
	var paso := caja.size.y / partes.size()
	for i in partes.size():
		_botones[StringName("riel_" + partes[i][0])] = Rect2(caja.position.x, caja.position.y + i * paso, caja.size.x, minf(caja.size.x, paso - 8))


## La parte que se está viendo.
func parte_a_la_vista() -> StringName:
	if _parte != &"":
		return _parte
	var va: float = corrido.get(&"equipo", 0.0)
	if va > 1.0 and va >= _alto_lista - _caja_lista.size.y - 1.0:
		return secciones()[-1][0]
	var cual: StringName = secciones()[0][0]
	for s: Array in secciones():
		if _puntos.get(s[0], 0.0) <= va + minf(_caja_lista.size.y * 0.3, 240.0):
			cual = s[0]
	return cual


## Deja a la vista, de una vez, la parte donde está ese contenedor.
func ver(c: Contenedor) -> void:
	_ubicar()
	for k: Array in _casillas:
		if k[0] == c:
			corrido[&"equipo"] = (k[1] as Rect2).position.y - _caja_lista.position.y + (corrido[&"equipo"] as float)
			_viaje = {}
	_ubicar()


func saltar_a(cual: StringName) -> void:
	_parte = cual
	_impulso = 0.0
	_viaje = {"de": corrido.get(&"equipo", 0.0), "a": clampf(_puntos.get(cual, 0.0), 0.0, maxf(0.0, _alto_lista - _caja_lista.size.y)), "t": 0.0}


## La lista sigue sola un poco al soltarla, llega a donde manda el riel, y corre si llevas algo hasta el borde.
func _rodar(delta: float) -> void:
	if not _viaje.is_empty():
		_viaje.t = minf(1.0, _viaje.t + delta / SALTO)
		corrido[&"equipo"] = lerpf(_viaje.de, _viaje.a, 1.0 - pow(1.0 - _viaje.t, 3.0))
		if _viaje.t >= 1.0:
			_viaje = {}
	elif absf(_impulso) > 20.0 and not _corriendo:
		corrido[&"equipo"] = corrido.get(&"equipo", 0.0) + _impulso * delta
		_impulso *= exp(-4.5 * delta)
	if _moviendo and _agarrado != null and _donde.x > _caja_lista.position.x - 30 and _donde.x < _caja_lista.end.x + 30:
		var borde := (70.0 - (_donde.y - _caja_lista.position.y)) if _donde.y < _caja_lista.get_center().y else -(70.0 - (_caja_lista.end.y - _donde.y))
		if signf(borde) == signf(_caja_lista.get_center().y - _donde.y):
			corrido[&"equipo"] = corrido.get(&"equipo", 0.0) - clampf(borde, -70.0, 70.0) * 9.0 * delta
			_parte = &""


## Lo que se usa a cada rato: [título, qué es, sombra].
func rapidos() -> Array:
	var inv := juego.inventario
	var primero := func(ids: Array) -> Objeto:
		for id: StringName in ids:
			for o in inv.todo():
				if o.id == id and not o.plegado:
					return o
		return null
	return [["Fijado", primero.call([inv.rapido]), &"agua"], ["Curar", primero.call([&"botiquin", &"primeros_auxilios", &"venda", &"kit_medico"]), &"botiquin"],
		["Sangrado", primero.call([&"torniquete", &"venda"]), &"torniquete"], ["Granada", primero.call([&"granada"]), &"granada"]]


func _dibujar_lista(fondo: Color) -> void:
	var inv := juego.inventario
	var v := _caja_lista
	for l: Array in _letreros:
		if (l[0] as Vector2).y > v.position.y - 20 and (l[0] as Vector2).y < v.end.y + 20:
			if l[2] == 26:
				draw_rect(Rect2((l[0] as Vector2) - Vector2(0, 10), Vector2(3, 20)), HUESO)
			_texto_en(l[1], (l[0] as Vector2) + Vector2(12 if l[2] == 26 else 0, 0), l[2], l[3])
	for k: Array in _casillas:
		if not (k[1] as Rect2).intersects(v):
			continue
		if (k[0] as Contenedor).ranura != &"":
			_dibujar_ranura(k[0], k[1], k[2], k[3])
		else:
			_dibujar_contenedor(k[0], (k[1] as Rect2).position, false)
	var faciles := rapidos()
	for i in 4:
		var ancho := (v.size.x - 24) / 4.0
		var caja := Rect2(v.position.x + i * (ancho + 8), v.position.y - (corrido[&"equipo"] as float) + _puntos[&"rapido"] + 42, ancho, _celda * 1.32)
		if caja.intersects(v):
			var o: Objeto = faciles[i][1]
			draw_style_box(_borde(Color(0.10, 0.12, 0.135, 1), NARANJA if o != null and o == elegido else LINEA, 2 if o != null and o == elegido else 1), caja)
			_foto_en(faciles[i][2] if o == null else o.id, caja.grow(-20), 1.0 if o != null else 0.13)
			_texto_max_izq(faciles[i][0], caja.position + Vector2(10, 18), 20, LETRA if o != null else APAGADO, ancho - 16)
			_texto_der("×%d" % inv.cuantos(o.id) if o != null else "No llevas", caja.end - Vector2(9, 16), 20, LETRA if o != null else APAGADO, true)
	for id: StringName in [&"orden_chaleco", &"orden_mochila"]:
		if _botones.has(id):
			draw_style_box(_borde(Color(0.15, 0.17, 0.185, 1), LINEA), _botones[id])
			_texto("ORDENAR", (_botones[id] as Rect2).get_center(), 20, APAGADO)
	# Lo que asoma por arriba y por abajo se cubre; lo de alrededor se dibuja después
	draw_rect(Rect2(v.position - Vector2(4, 460), Vector2(v.size.x + 8, 460)), fondo)
	draw_rect(Rect2(v.position.x - 4, v.end.y, v.size.x + 8, 460), fondo)
	if _alto_lista > v.size.y:
		var riel := Rect2(v.end.x + 6, v.position.y, 4, v.size.y)
		draw_rect(riel, Color(1, 1, 1, 0.07))
		draw_rect(Rect2(riel.position + Vector2(0, riel.size.y * (corrido[&"equipo"] as float) / _alto_lista), Vector2(4, riel.size.y * v.size.y / _alto_lista)), Color(HUESO, 0.5))


func _dibujar_riel() -> void:
	var primera: Rect2 = _botones[StringName("riel_" + secciones()[0][0])]
	var ultima: Rect2 = _botones[StringName("riel_" + secciones()[-1][0])]
	draw_line(primera.get_center(), ultima.get_center(), Color(LINEA, 0.55), 2)
	var cual := parte_a_la_vista()
	for r: Array in secciones():
		var caja: Rect2 = _botones[StringName("riel_" + r[0])]
		var activo: bool = cual == r[0]
		draw_style_box(_borde(Color(0.24, 0.13, 0.07, 1) if activo else Color(0.12, 0.14, 0.155, 1), NARANJA if activo else LINEA, 2), caja)
		Callable(Iconos, r[2]).call(self, caja.get_center(), minf(caja.size.x, caja.size.y) * 0.32, NARANJA if activo else HUESO)


## Una ranura: lo que hay puesto, o la sombra de lo que iría.
func _dibujar_ranura(c: Contenedor, caja: Rect2, titulo: String, sombra: StringName) -> void:
	var o: Objeto = null if c.objetos.is_empty() else c.objetos[0]
	var suyo := o != null and o == elegido
	draw_style_box(_borde(Color(0.24, 0.15, 0.09, 1) if suyo else Color(0.10, 0.12, 0.135, 1), NARANJA if suyo else LINEA, 2 if suyo else 1), caja)
	_foto_en(Maquetas.clave(o) if o != null else sombra, Rect2(caja.position + Vector2(12, 26), caja.size - Vector2(24, 46)), 1.0 if o != null and not (o == _agarrado and _moviendo) else 0.13)
	_texto_max_izq(titulo, caja.position + Vector2(10, 18), 20, LETRA if o != null else APAGADO, caja.size.x - 18)
	if o == null:
		_texto_en("Vacía", caja.position + Vector2(10, caja.size.y - 16), 19, APAGADO)
	elif o.dato("protege") != null:
		_texto_der("%d %%" % ceili(o.estado) if o.estado > 0.0 else "ROTA", caja.end - Vector2(9, 16), 21, VERDE if o.estado > 60.0 else (AMBAR if o.estado > 0.0 else LED), true)
	elif o.caben() > 0:
		_texto_der("%d/%d" % [o.balas, o.caben()], caja.end - Vector2(9, 16), 23, LED if o.balas == 0 else LETRA, true)
	if o != null and caja.size.x > 330.0:
		_texto_max_izq(o.nombre(), caja.position + Vector2(10, caja.size.y - 16), 20, HUESO, caja.size.x - 120)


func _foto_en(id: StringName, caja: Rect2, luz := 1.0) -> void:
	var region := _fotos.region_de(id)
	var factor := minf(caja.size.x / region.size.x, caja.size.y / region.size.y)
	draw_texture_rect_region(_fotos.get_texture(), Rect2(caja.get_center() - region.size * factor * 0.5, region.size * factor), region, Color(1, 1, 1, luz))


func _marco_cargador() -> Rect2:
	var medida := Vector2(620, 690)
	return Rect2(_centro_libre().get_center() - medida * 0.5, medida)


func _ubicar_cargador() -> void:
	var marco := _marco_cargador()
	_botones[&"cargador_x"] = Rect2(marco.end.x - 62, marco.position.y + 6, 56, 52)
	var i := 0
	for t: StringName in cargando.acepta():
		_botones[StringName("bala_" + t)] = Rect2(marco.position + Vector2(270, 84 + i * 128), Vector2(330, 116))
		i += 1
	var ancho := (marco.size.x - 40 - 24) / 3.0
	i = 0
	for id: StringName in [&"cargador_sacar", &"cargador_vaciar", &"cargador_llenar"]:
		_botones[id] = Rect2(marco.position.x + 20 + i * (ancho + 12), marco.end.y - 88, ancho, 68)
		i += 1


func _marco_ventana() -> Rect2:
	var libre := _centro_libre()
	var medida := Vector2(maxf(ventana.ancho * _celda + 36, 440), ventana.alto * _celda + 164)
	return Rect2(libre.get_center() - medida * 0.5, medida)


func _es_ajeno(o: Objeto) -> bool:
	return not juego.inventario.todo().has(o) and not juego.inventario.ranuras().any(func(c: Contenedor) -> bool: return c.objetos.has(o))


# --- Dedos -------------------------------------------------------------------

func _input(evento: InputEvent) -> void:
	if not visible:
		return
	if evento is InputEventScreenTouch:
		if evento.pressed and _dedo == -1:
			_dedo = evento.index
			_bajar(evento.position)
		elif not evento.pressed and evento.index == _dedo:
			_soltar(evento.position)
			_dedo = -1
	elif evento is InputEventScreenDrag and evento.index == _dedo:
		_donde = evento.position
		if _girando:
			_vuelta += evento.relative.x * 0.008
		elif _corriendo:
			corrido[&"equipo"] = corrido.get(&"equipo", 0.0) - evento.relative.y
			_impulso = lerpf(_impulso, -evento.velocity.y, 0.5)
		elif not _moviendo and _donde.distance_to(_inicio) > 14.0:
			_empezar_arrastre(evento.position - _inicio)
	get_viewport().set_input_as_handled()


## Quieto un momento, o de lado, levanta la cosa. Un tirón hacia arriba o abajo mueve la lista.
func _empezar_arrastre(va: Vector2) -> void:
	var en_lista := pestana == &"mochila" and _caja_lista.has_point(_inicio)
	if _agarrado != null and (not en_lista or _apretado > SOSTENER or absf(va.x) > absf(va.y) * 1.2):
		_moviendo = true
		elegido = _agarrado
	elif en_lista:
		_corriendo = true
		_agarrado = null
		_bajo = &""
		_parte = &""


func _bajar(p: Vector2) -> void:
	_inicio = p
	_donde = p
	_apretado = 0.0
	_corriendo = false
	_impulso = 0.0
	_viaje = {}
	_bajo = &""
	_moviendo = false
	_girando = false
	_agarrado = null
	for id: StringName in _botones:
		if (_botones[id] as Rect2).grow(4).has_point(p) and (not _recortes.has(id) or (_recortes[id] as Rect2).has_point(p)):
			if _recortes.has(id):
				_bajo = id            # en la lista se decide al soltar: puede ser un tirón para moverla
			else:
				_tocar(id)
			return
	if pestana != &"mochila":
		return
	var sitio := _celda_en(p)
	if not sitio.is_empty():
		var o: Objeto = (sitio[0] as Contenedor).en(sitio[1])
		if o != null and (sitio[0] as Contenedor).a_la_vista(o):
			_agarrado = o
			_agarre = p - (sitio[2] as Vector2) - Vector2(o.celda) * _celda
			if (sitio[0] as Contenedor).ranura != &"":
				_agarre = Vector2(o.medida()) * _celda * 0.5
		return
	if ventana == null and cargando == null and _centro_libre().has_point(p):
		_girando = true


var _toque := 0

func _soltar(p: Vector2) -> void:
	_donde = p
	if _bajo != &"":
		var id := _bajo
		_bajo = &""
		if _botones.has(id) and (_botones[id] as Rect2).grow(10).has_point(p):
			_tocar(id)
	elif _corriendo:
		pass
	elif _moviendo and _agarrado != null:
		var directo := _celda_en(p)
		var sitio := _celda_en(p - _agarre + Vector2.ONE * _celda * 0.5)
		if not directo.is_empty() and (sitio.is_empty() or sitio[0] != directo[0] or (directo[0] as Contenedor).ranura != &""):
			sitio = directo
		if sitio.is_empty() and ventana == null and _centro_libre().has_point(p) and _agarrado.dato("ranura") != null:
			# Sobre el operador: se lo pone
			if _agarrado.dato("ranura") == &"placa":
				poner_placa(_agarrado, juego.inventario.frente)
			else:
				ponerse(_agarrado)
		elif sitio.is_empty():
			avisar("Suéltalo sobre una cuadrícula")
		else:
			mover(_agarrado, sitio[0], sitio[1], directo[1] if not directo.is_empty() and directo[0] == sitio[0] else sitio[1])
	elif _agarrado != null:
		# Dos toques seguidos en algo ajeno lo guardan
		if elegido == _agarrado and _es_ajeno(_agarrado) and Time.get_ticks_msec() - _toque < 420:
			hacer(&"guardar")
			_agarrado = null
			return
		_toque = Time.get_ticks_msec()
		elegido = null if elegido == _agarrado else _agarrado
		_agarrado.mirado = true
		inspeccion = inspeccion and elegido != null
		juego.sonar(&"clic", -14.0, 1.1)
	elif elegido != null and not _girando:
		var sitio := _celda_en(p)
		if not sitio.is_empty() and p.distance_to(_inicio) < 20.0:
			mover(elegido, sitio[0], sitio[1], sitio[1])
	_agarrado = null
	_moviendo = false
	_girando = false
	_corriendo = false


func _celda_en(p: Vector2) -> Array:
	for i in range(_zonas.size() - 1, -1, -1):
		var c: Contenedor = _zonas[i][0]
		var esquina: Vector2 = _zonas[i][1]
		if not (_zonas[i][3] as Rect2).has_point(p):
			continue
		if c.ranura != &"":
			return [c, Vector2i.ZERO, esquina]
		var cel := Vector2i((p - esquina) / (_zonas[i][2] as float))
		if cel.x >= 0 and cel.y >= 0 and cel.x < c.ancho and cel.y < c.alto:
			return [c, cel, esquina]
	return []


## Lo lleva a esa celda: lo pone, lo apila, lo mete en algo abierto, lo cambia por lo que hay ahí o lo gira si solo así entra.
## Todo se decide en Inventario.trasladar, que o lo hace completo o no toca nada.
func mover(o: Objeto, a: Contenedor, celda: Vector2i, bajo_dedo: Vector2i) -> bool:
	var inv := juego.inventario
	var desde := inv.contenedor_de(o)
	var r := inv.trasladar(o, a, celda, bajo_dedo)
	_previo = []
	match r.que:
		&"placa":
			poner_placa(o if a.ranura == &"placa" else r.otro, a if a.ranura == &"placa" else desde)
			return true
		&"recargar":
			elegido = r.otro
			tipo_bala = o.tipo_de_caja()
			meter_balas(r.otro, tipo_bala, 99, o)
			return true
		&"ranura":
			juego.sonar(&"clic", -8.0 if r.bien else -10.0, 0.8 if r.bien else 0.6)
			if r.bien:
				var en := a if a.ranura != &"" else desde
				avisar("%s: %s" % [en.nombre, r.otro.dato("nombre")], VERDE)
				vestir()
				elegido = null
			else:
				avisar(r.por, LED)
			_limpiar_bultos()
			return r.bien
	juego.sonar(&"clic", -10.0, 0.9 if r.bien else 0.6)
	if r.bien:
		if r.que in [&"apilar", &"meter"]:
			elegido = r.otro
		if desde.ranura != &"":
			vestir()
	else:
		avisar(r.por, LED)
	_limpiar_bultos()
	return r.bien


var _previo: Array = []             ## [qué, a dónde, celda, celda del dedo, resultado]: para no probar lo mismo en cada cuadro

## Qué pasaría si lo sueltas ahí: la misma comprobación que al soltar, sin tocar nada.
func pasaria(o: Objeto, a: Contenedor, celda: Vector2i, bajo: Vector2i) -> Dictionary:
	if _previo.is_empty() or _previo[0] != o or _previo[1] != a or _previo[2] != celda or _previo[3] != bajo:
		_previo = [o, a, celda, bajo, juego.inventario.trasladar(o, a, celda, bajo, true)]
	return _previo[4]


func _tocar(id: StringName) -> void:
	var texto := String(id)
	juego.sonar(&"clic", -14.0)
	if texto.begins_with("pestana_"):
		pestana = StringName(texto.trim_prefix("pestana_"))
	elif texto.begins_with("zona_"):
		var z := StringName(texto.trim_prefix("zona_"))
		zona = &"" if zona == z else z
	elif texto.begins_with("vida_"):
		filtro_vida = StringName(texto.trim_prefix("vida_"))
	elif texto.begins_with("remedio_"):
		_usar_remedio(int(texto.trim_prefix("remedio_")))
	elif texto.begins_with("riel_"):
		saltar_a(StringName(texto.trim_prefix("riel_")))
	elif texto.begins_with("rapido_"):
		elegir_rapido(int(texto.trim_prefix("rapido_")))
	elif texto.begins_with("bala_"):
		tipo_bala = StringName(texto.trim_prefix("bala_"))
		meter_balas(cargando, tipo_bala, 1)
	elif texto.begins_with("hacer_"):
		hacer(StringName(texto.trim_prefix("hacer_")))
	match id:
		&"cerrar":
			cerrar()
			return
		&"orden_chaleco":
			juego.inventario.chaleco.ordenar()
		&"orden_mochila":
			juego.inventario.mochila.ordenar()
		&"ventana_x":
			ventana = null
			ventana_bulto = null
		&"cargador_x":
			cargando = null
			tarea = {}
		&"cargador_llenar":
			meter_balas(cargando, tipo_bala)
		&"cargador_vaciar":
			sacar_balas(cargando)
		&"cargador_sacar":
			sacar_balas(cargando, 1)
		&"ventana_buscar":
			buscando = not buscando
		&"ventana_todo":
			if ventana.buscado:
				_tomar_todo()
			else:
				avisar("Primero termina de registrar")
	_ubicar()


func elegir_rapido(i: int) -> void:
	var o: Objeto = rapidos()[i][1]
	elegido = null if elegido == o else o
	if o == null:
		avisar("No llevas nada para eso", AMBAR)


func _tomar_todo() -> void:
	var quedan := 0
	var inv := juego.inventario
	var propia := inv.todo().any(func(p: Objeto) -> bool: return p.dentro == ventana)
	for o: Objeto in ventana.objetos.duplicate():
		if propia:
			# Es una mochila propia: vaciarla en el resto
			for c: Contenedor in [inv.mochila, inv.chaleco, inv.bolsillos]:
				if ventana.objetos.has(o):
					inv.pasar(o, c)
		else:
			inv.pasar(o)
		if ventana.objetos.has(o):
			quedan += 1
	avisar("Todo guardado" if quedan == 0 else "%s para %d cosas" % [SIN_SITIO, quedan], VERDE if quedan == 0 else LED)
	_limpiar_bultos()


func _limpiar_bultos() -> void:
	for b: Inventario.Bulto in juego.inventario.bultos.duplicate():
		if b.dentro.objetos.is_empty() and b.dentro.buscado and b.pieza == null:
			if b == ventana_bulto:
				ventana = null
				ventana_bulto = null
			if b.nodo != null:
				b.nodo.queue_free()
			juego.inventario.bultos.erase(b)


func hacer(accion: StringName) -> void:
	var inv := juego.inventario
	if accion == &"ordenar":
		for c in inv.propios():
			c.ordenar()
		avisar("Todo ordenado", VERDE)
		return
	if elegido == null:
		return
	var o := elegido
	var c := inv.contenedor_de(o)
	match accion:
		&"mirar":
			inspeccion = not inspeccion
		&"nada":
			elegido = null
			inspeccion = false
		&"abrir":
			ventana = o.dentro
			ventana_bulto = null
			buscando = true
		&"doblar", &"desdoblar":
			_plegar(o, c)
		&"girar":
			o.girado = not o.girado
			if not c.cabe(o, o.celda):
				var donde := c.hueco(o, false)
				if donde.x < 0:
					o.girado = not o.girado
					avisar(SIN_SITIO, LED)
				else:
					o.celda = donde
		&"usar":
			if con_gesto(o):
				# Se ve afuera: la mochila se cierra y las manos hacen lo suyo
				if juego.consumir(o):
					elegido = null
					cerrar()
				else:
					avisar(juego.hud.aviso, LETRA)
				return
			var antes := o.id
			if juego.usar(o):
				elegido = null if not inv.todo().any(func(p: Objeto) -> bool: return p == o) else o
			avisar(juego.hud.aviso, VERDE if elegido == null or juego.ultimo_uso else LETRA)
			if elegido == null:
				for p in inv.todo():
					if p.id == antes:
						elegido = p
						break
		&"fijar":
			inv.rapido = o.id
			avisar("%s quedó en el acceso rápido" % o.dato("nombre"), VERDE)
		&"cargar":
			cargando = o
			tarea = {}
		&"recargar_cargador":
			meter_balas(o, tipo_bala if tipo_bala in o.acepta() and inv.sueltas(tipo_bala) > 0 else o.acepta()[0])
		&"quitar_municion":
			if _es_ajeno(o):
				descargar(o)
			else:
				sacar_balas(o)
		&"poner":
			ponerse(o)
		&"al_frente":
			poner_placa(o, inv.frente)
		&"a_la_espalda":
			poner_placa(o, inv.espalda)
		&"al_costado":
			poner_placa(o, inv.costado_izq if inv.costado_izq.objetos.is_empty() else inv.costado_der)
		&"soltar":
			if c == inv.espaldar and not juego.en_base and inv.fuera == null:
				# Tu mochila se deja con todo dentro
				if juego.suelta.soltar():
					vestir()
					elegido = null
					ventana = inv.fuera.dentro
					ventana_bulto = inv.fuera
					buscando = true
				avisar(juego.hud.aviso, juego.hud.aviso_color)
				return
			if c in [inv.torso, inv.espaldar] and not inv.quitar_pieza(c, null, Vector2i.ZERO, true):
				avisar(_estorban(), LED)
				return
			var b := inv.soltar(o, juego.jugador.global_position)
			juego.mostrar_bulto(b)
			if ventana == o.dentro and o.dentro != null:
				ventana = null
			avisar("Quedó en el suelo, junto a ti")
			vestir()
			elegido = null
		&"guardar":
			if c in [inv.torso, inv.espaldar]:
				if inv.quitar_pieza(c):
					vestir()
				else:
					avisar(_estorban() if inv.faltan > 0 else SIN_SITIO, LED)
			elif inv.pasar(o) > 0 and not c.objetos.has(o):
				elegido = null
				_limpiar_bultos()
				if c.ranura != &"":
					vestir()
			else:
				avisar(SIN_SITIO, LED)


## Doblada ocupa la mitad y pesa lo mismo. Solo si está vacía, y solo si al abrirla hay sitio.
func _plegar(o: Objeto, c: Contenedor) -> void:
	if not o.vacio():
		avisar("Primero vacíala: solo se dobla vacía", LED)
		return
	var antes := [o.plegado, o.girado, o.celda]
	o.plegado = not o.plegado
	o.girado = false
	if ventana == o.dentro and o.dentro != null:
		ventana = null
	if c.cabe(o, o.celda):
		return
	var donde := c.hueco(o)
	if donde.x >= 0:
		o.celda = donde
		return
	o.plegado = antes[0]
	o.girado = antes[1]
	o.celda = antes[2]
	avisar(SIN_SITIO + " para abrirla", LED)


# --- Dibujo --------------------------------------------------------------------

func _draw() -> void:
	if _botones.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), FONDO)
	# Luz de estudio detrás del operador
	var c := _centro_libre().get_center()
	for k in 7:
		draw_circle(c - Vector2(0, 40), 640 - k * 80, Color(0.55, 0.62, 0.66, 0.018))
	if pestana != &"mochila":
		_barra()
	match pestana:
		&"mochila":
			_dibujar_mochila()
		&"vida":
			_dibujar_vida()
		&"mision":
			_dibujar_mision()
		&"mapa":
			_dibujar_mapa()
	if not tarea.is_empty() and cargando == null:
		var donde := Vector2(c.x, size.y * 0.5)
		draw_circle(donde, 74, Color(0.03, 0.04, 0.05, 0.88))
		draw_arc(donde, 56, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - tarea.falta / tarea.total), 48, NARANJA, 8, true)
		_texto(tarea.texto, donde + Vector2(0, 98), 27, LETRA, true)
	if _aviso_tiempo > 0.0:
		var ancho := _ancho(_aviso, 30) + 56
		var donde := Vector2(c.x, size.y - 46)
		draw_style_box(_caja_estilo(Color(0.03, 0.04, 0.05, 0.92), 14), Rect2(donde - Vector2(ancho * 0.5, 27), Vector2(ancho, 54)))
		_texto(_aviso, donde, 30, _aviso_color)


func _barra() -> void:
	draw_rect(Rect2(0, 0, size.x, 72), Color(0, 0, 0, 0.28))
	draw_line(Vector2(0, 72), Vector2(size.x, 72), LINEA, 1)
	for p: Array in PESTANAS:
		var caja: Rect2 = _botones[StringName("pestana_" + p[0])]
		var activa: bool = pestana == p[0]
		if activa:
			draw_style_box(_borde(Color(0.42, 0.20, 0.08, 0.95), NARANJA, 2), caja)
		_texto(p[1], caja.get_center(), 30, LETRA if activa else APAGADO)
	var volver: Rect2 = _botones[&"cerrar"]
	draw_style_box(_borde(Color(0.13, 0.15, 0.16, 0.9), LINEA, 2), volver)
	Iconos.atras(self, volver.get_center(), 17, LETRA)


static func _borde(fondo: Color, linea: Color, grueso := 1, radio := 3) -> StyleBoxFlat:
	var clave := ["borde", fondo, linea, grueso, radio]
	if not _estilos.has(clave):
		var e := StyleBoxFlat.new()
		e.bg_color = fondo
		e.border_color = linea
		e.set_border_width_all(grueso)
		e.set_corner_radius_all(radio)
		_estilos[clave] = e
	return _estilos[clave]


func _dibujar_mochila() -> void:
	_dibujar_operador()
	var inv := juego.inventario
	var x := _izquierda()
	var fondo := Color(0.078, 0.094, 0.106, 1)
	var panel := Rect2(x, 84, _ancho_panel(), size.y - 84 - 92)
	draw_rect(panel, fondo)
	_dibujar_lista(fondo)
	draw_rect(Rect2(x, 0, _ancho_panel(), 84), FONDO)
	draw_rect(Rect2(x, panel.end.y, _ancho_panel(), size.y - panel.end.y), FONDO)
	draw_rect(panel, LINEA, false, 1)
	_barra()
	_dibujar_riel()
	# Título y peso
	var kilos := inv.kilos()
	var pasa := kilos > juego.inventario.limite()
	var botin := valor_del_botin()
	_texto_en("Valor estimado del botín:", Vector2(x + 17, 108), 25, APAGADO)
	_texto_en(dolares(botin), Vector2(x + 27 + _ancho("Valor estimado del botín:", 25), 108), 27, DORADO if botin > 0 else LETRA)
	var limite := " / %s kg" % decimal(juego.inventario.limite())
	var fin := x + _ancho_panel() - 17
	_texto_der(limite, Vector2(fin, 108), 28, LED if pasa else VERDE)
	_texto_der(decimal(kilos), Vector2(fin - _ancho(limite, 28), 108), 28, LED if pasa else LETRA)
	var barra := Rect2(x + 17, 129, _ancho_panel() - 34, 6)
	draw_rect(barra, Color(1, 1, 1, 0.14))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * minf(inv.carga(), 1.0), 6)), LED if pasa else (AMBAR if kilos > juego.inventario.limite() * 0.85 else Color("b9bdb8")))
	_texto_en("SOBRECARGA: no puedes correr" if pasa else "Desliza la lista. Para mover algo, sostenlo un momento", Vector2(x + 17, 152), 21, LED if pasa else APAGADO)
	_barra_de_lo_elegido()
	for id: StringName in _botones:
		if String(id).begins_with("hacer_"):
			var caja: Rect2 = _botones[id]
			draw_style_box(_borde(Color(0.12, 0.14, 0.155, 0.96), NARANJA if id == &"hacer_mirar" and inspeccion else LINEA, 2), caja)
			if CON_ICONO.has(id):
				Callable(Iconos, CON_ICONO[id]).call(self, caja.get_center(), 19.0, NARANJA)
				continue
			var texto: String = ACCIONES[StringName(String(id).trim_prefix("hacer_"))]
			var tam := 26
			while tam > 16 and _ancho(texto, tam) > caja.size.x - 14:
				tam -= 1
			_texto(texto, caja.get_center(), tam, LETRA)
	_panel_vital()
	if inspeccion and elegido != null and ventana == null and cargando == null:
		_ficha()
	if cargando != null:
		_dibujar_cargador()
	elif ventana != null:
		_dibujar_ventana()
	if _moviendo and _agarrado != null:
		_dibujar_arrastre()


const CON_ICONO := {&"hacer_mirar": "lupa", &"hacer_girar": "girar", &"hacer_soltar": "soltar", &"hacer_nada": "equis"}
var inspeccion := false            ## la ficha grande de lo elegido

## Lo que valdría en la tienda todo lo que recogiste en esta salida.
func valor_del_botin() -> int:
	var total := 0.0
	for c in juego.inventario.sitios():
		for o in c.todo():
			if o.hallado:
				total += Campana.valor(o)
	return roundi(total)


## Foto, nombre, tamaño, peso y lo que vale; a la derecha, lo que se puede hacer.
func _barra_de_lo_elegido() -> void:
	if elegido == null:
		return
	var o := elegido
	var x := _izquierda()
	draw_rect(Rect2(0, size.y - 90, size.x, 90), Color(0.055, 0.066, 0.076, 0.97))
	draw_line(Vector2(0, size.y - 90), Vector2(size.x, size.y - 90), LINEA, 1)
	var foto := Rect2(x, size.y - 84, 76, 76)
	draw_style_box(_borde(Color(0.13, 0.15, 0.165, 1), LINEA), foto)
	_foto_en(Maquetas.clave(o), foto.grow(-5))
	var filas := _partir(o.nombre(), 292, 23)
	for i in mini(filas.size(), 2):
		_texto_en(filas[i], Vector2(x + 90, size.y - 71 + i * 25), 23, LETRA)
	_texto_en("%d×%d • %s kg • aprox. %s" % [o.medida().x, o.medida().y, _centesimas(o.kilos()), dolares(roundi(Campana.valor(o)))], Vector2(x + 90, size.y - 19), 20, APAGADO)
	if ventana == null and cargando == null and not _moviendo and not inspeccion:
		var c := _centro_libre()
		var aviso := "Arrastra o toca la ubicación de destino"
		_texto_max(aviso, Vector2(c.get_center().x, size.y - 116), 25, NARANJA, c.size.x)


func _dibujar_operador() -> void:
	var libre := _centro_libre()
	var alto := libre.size.y - 10.0
	var ancho := alto * 680.0 / 960.0
	var c := Vector2(libre.get_center().x, libre.end.y - alto * 0.5)
	# Sombra en el piso
	for k in 5:
		draw_set_transform(Vector2(c.x, libre.end.y - alto * 0.055), 0.0, Vector2(1.0, 0.16))
		draw_circle(Vector2.ZERO, 215 - k * 32, Color(0, 0, 0, 0.13))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(_estudio.get_texture(), Rect2(c - Vector2(ancho, alto) * 0.5, Vector2(ancho, alto)), false)


func _dibujar_contenedor(c: Contenedor, esquina: Vector2, con_titulo := true) -> void:
	if con_titulo:
		draw_rect(Rect2(esquina + Vector2(0, -31), Vector2(3, 20)), HUESO)
		_texto_en(c.nombre, esquina + Vector2(12, -21), 25, LETRA)
	for y in c.alto if c.bloques.is_empty() else 0:     # un chaleco no tiene fondo: solo se ven sus bolsas, con la silueta de cada modelo
		for x in c.ancho:
			var caja := Rect2(esquina + Vector2(x, y) * _celda, Vector2.ONE * _celda)
			draw_rect(caja, Color(0.075, 0.09, 0.10, 0.96))
			draw_rect(caja, Color(LINEA, 0.17), false, 1)
	if not c.bloques.is_empty():
		_dibujar_bolsas(c, esquina)
	for o in c.objetos:
		if o == _agarrado and _moviendo:
			continue
		var caja := Rect2(esquina + Vector2(o.celda) * _celda, Vector2(o.medida()) * _celda).grow(-1)
		if c.a_la_vista(o):
			_dibujar_objeto(o, caja)
		else:
			_dibujar_oculto(c, o, caja)


## Cada bolsa del chaleco por separado: portacargadores con su solapa, la bolsa grande y los bolsillos.
func _dibujar_bolsas(c: Contenedor, esquina: Vector2) -> void:
	for b: Array in c.bloques:
		var sitio: Rect2i = b[0]
		var caja := Rect2(esquina + Vector2(sitio.position) * _celda, Vector2(sitio.size) * _celda).grow(-3)
		var tono: Color = {&"cargador": Color(0.145, 0.140, 0.105, 1), &"bolsa": Color(0.105, 0.125, 0.120, 1)}.get(b[1], Color(0.10, 0.118, 0.132, 1))
		draw_style_box(_borde(tono, Color(0.52, 0.50, 0.40, 0.55) if b[1] == &"cargador" else Color(LINEA, 0.45), 1, 4), caja)
		for x in range(1, sitio.size.x):
			draw_line(caja.position + Vector2(x * _celda - 3, 4), Vector2(caja.position.x + x * _celda - 3, caja.end.y - 4), Color(LINEA, 0.14), 1)
		for y in range(1, sitio.size.y):
			draw_line(caja.position + Vector2(4, y * _celda - 3), Vector2(caja.end.x - 4, caja.position.y + y * _celda - 3), Color(LINEA, 0.14), 1)
		# La solapa y su broche
		draw_rect(Rect2(caja.position + Vector2(3, 3), Vector2(caja.size.x - 6, 9)), Color(1, 1, 1, 0.055))
		draw_circle(caja.position + Vector2(caja.size.x * 0.5, 12), 2.6, Color(1, 1, 1, 0.20))


func _dibujar_objeto(o: Objeto, caja: Rect2, atenuado := false) -> void:
	var luz := 0.22 if atenuado else 1.0
	draw_style_box(_borde(Color(0.26, 0.19, 0.13, luz) if o == elegido else Color(0.155, 0.175, 0.185, luz), NARANJA if o == elegido else Color(LINEA, 0.42 * luz), 2 if o == elegido else 1), caja)
	_foto(o, caja, luz)
	# Nombre arriba, en una o dos líneas; cantidad abajo a la derecha
	var tam := 17
	var lineas := _partir(_corto(o), caja.size.x - 10, tam)
	for i in mini(lineas.size(), 2):
		_texto_en(lineas[i], caja.position + Vector2(5, 13 + i * 17), tam, Color(LETRA, luz), true)
	var abajo := ""
	match o.id:
		&"botiquin":
			abajo = "%d usos" % o.cantidad if o.cantidad != 1 else "1 uso"
		&"agua", &"racion":
			abajo = "%s kg" % _centesimas(o.kilos())
		_:
			if o.caben() > 0:
				abajo = "%d/%d" % [o.balas, o.caben()]
			elif o.dato("protege") != null or o.id == &"purificador":
				abajo = "%d %%" % ceili(o.estado) if o.estado > 0.0 else ("ROTA" if o.id != &"purificador" else "GASTADO")
				if not o.vacio():
					abajo = "%d cosa%s" % [o.dentro.objetos.size(), "" if o.dentro.objetos.size() == 1 else "s"]
			elif o.tipo_de_caja() != &"":
				abajo = "%d balas" % o.cantidad
			elif o.plegado:
				abajo = "enrollado" if o.id == &"abrigo" else "plegada"
			elif o.dentro != null:
				abajo = "%d cosas" % o.dentro.objetos.size() if not o.dentro.objetos.is_empty() else "vacía"
			elif o.cantidad > 1 or (o.dato("max") as int) > 1:
				abajo = "×%d" % o.cantidad
	if abajo != "":
		_texto_der(abajo, caja.end - Vector2(6, 12), 18, Color(LED if (o.caben() > 0 and o.balas == 0) or o.estado <= 0.0 else LETRA, luz), true)
	if o.es_cargador() and o.caben() <= 5:
		# Una raya por bala, del color de su punta: arriba, la próxima en salir
		for i in o.balas:
			draw_rect(Rect2(caja.position + Vector2(6, caja.size.y - 12 - i * 9), Vector2(16, 6)), Color(Objeto.BALAS[o.tiros[i]].punta, luz))
	if o.hallado:
		# Lo recogido en esta salida lleva su marca, y NUEVO hasta que lo tocas
		var p := caja.position + Vector2(8, caja.size.y - 18)
		draw_polyline(PackedVector2Array([p + Vector2(5, 0), p, p + Vector2(0, 11), p + Vector2(5, 11)]), Color(DORADO, luz), 2.0)
		draw_line(p + Vector2(4, 5.5), p + Vector2(14, 5.5), Color(DORADO, luz), 2.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(18, 5.5), p + Vector2(12, 1.5), p + Vector2(12, 9.5)]), Color(DORADO, luz))
		if not o.mirado and not atenuado:
			var letrero := Rect2(caja.position + Vector2(caja.size.x - 58, 24 if lineas.size() < 2 else 40), Vector2(54, 19))
			draw_style_box(_borde(Color(0.16, 0.08, 0.04, 0.95), NARANJA, 1, 2), letrero)
			_texto("NUEVO", letrero.get_center(), 14, NARANJA)
	if not atenuado:
		_marca_sirve(o, caja, 0)
	if juego.inventario.rapido == o.id:
		draw_colored_polygon(PackedVector2Array([caja.position + Vector2(5, caja.size.y - 7), caja.position + Vector2(19, caja.size.y - 7), caja.position + Vector2(12, caja.size.y - 19)]), Color(NARANJA, luz))


## Las armas de fuego que llevas puestas.
func armas_puestas() -> Array[StringName]:
	var lista_a: Array[StringName] = []
	for ranura: StringName in [&"rifle", &"larga", &"pistola"]:
		var a := juego.inventario.cargado(ranura)
		if a != null and a.caben() > 0:
			lista_a.append(a.id)
	return lista_a


## En cuál de las armas que llevas puestas entra ese cargador o esas balas. Vacío: en ninguna, o no es munición.
func para_que_arma(o: Objeto) -> String:
	var suyas := armas_puestas().filter(func(a: StringName) -> bool: return o.le_sirve_a(a))
	return ", ".join(suyas.map(func(a: StringName) -> String: return Armeria.ARMAS[a].breve))


## La munición y los cargadores que entran en lo que llevas salen con borde verde y su visto, en la tienda y en el depósito.
## `tam`: el letrero con el nombre del arma; en cero, solo el visto, para las celdas chicas.
func _marca_sirve(o: Objeto, caja: Rect2, tam: int) -> void:
	if o.es_arma():
		return
	var cual := para_que_arma(o)
	if cual == "":
		return
	draw_rect(caja.grow(-1), VERDE, false, 2 if tam == 0 else 3)
	if tam == 0:
		var c := caja.position + Vector2(13, caja.size.y - 13)
		draw_circle(c, 9, Color(0.05, 0.10, 0.06, 0.92))
		Iconos.visto(self, c, 7, VERDE)
		return
	var texto := "SIRVE: " + cual
	var ancho := minf(_ancho(texto, tam) + tam * 1.9, caja.size.x - 8)
	var letrero := Rect2(caja.position + Vector2(4, 4 + tam * 1.9), Vector2(ancho, tam * 1.5))
	draw_style_box(_borde(Color(0.05, 0.13, 0.07, 0.95), VERDE, 1, 3), letrero)
	Iconos.visto(self, Vector2(letrero.position.x + tam * 0.8, letrero.get_center().y), tam * 0.42, VERDE)
	_texto_max_izq(texto, Vector2(letrero.position.x + tam * 1.5, letrero.get_center().y), tam, VERDE, ancho - tam * 1.7)


func _foto(o: Objeto, caja: Rect2, luz := 1.0) -> void:
	var region := _fotos.region(o)
	var textura := _fotos.get_texture()
	if o.cantidad == 1 and o.id in [&"agua", &"agua_vacia", &"agua_sucia", &"botella", &"botella_vacia", &"botella_sucia"]:
		# La foto trae dos: si queda uno, se muestra media
		region.size.x *= 0.5
		if o.girado:
			caja = Rect2(caja.position + Vector2(0, caja.size.y * 0.25), Vector2(caja.size.x, caja.size.y * 0.5))
		else:
			caja = Rect2(caja.position + Vector2(caja.size.x * 0.25, 0), Vector2(caja.size.x * 0.5, caja.size.y))
	if o.girado:
		# Girado: la misma foto, acostada
		draw_set_transform(caja.get_center(), PI * 0.5)
		var m := Vector2(caja.size.y, caja.size.x)
		draw_texture_rect_region(textura, Rect2(-m * 0.5, m), region, Color(1, 1, 1, luz))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(textura, caja, region, Color(1, 1, 1, luz))


func _dibujar_oculto(c: Contenedor, o: Objeto, caja: Rect2) -> void:
	draw_rect(caja, Color(0.17, 0.18, 0.19, 1))
	for k in range(0, int(caja.size.x + caja.size.y), 22):
		var a := Vector2(minf(k, caja.size.x), maxf(0, k - caja.size.x))
		var b := Vector2(maxf(0, k - caja.size.y), minf(k, caja.size.y))
		draw_line(caja.position + a, caja.position + b, Color(0, 0, 0, 0.22), 3)
	if not c.ocultos.is_empty() and c.ocultos[0] == o and buscando:
		Iconos.lupa(self, caja.get_center(), 15, LETRA)
		draw_arc(caja.get_center(), 30, -PI * 0.5, -PI * 0.5 + TAU * c.segundos / Contenedor.SEGUNDOS_POR_COSA, 32, NARANJA, 5, true)
	else:
		Iconos.lupa(self, caja.get_center(), 13, Color(APAGADO, 0.55))


static func _corto(o: Objeto) -> String:
	var n: String = "Mochila de repuesto doblada" if o.id == &"mochila_simple" and o.plegado else o.nombre()
	if o.id in [&"agua", &"racion"] and o.cantidad > 1:
		n += " ×%d" % o.cantidad
	return n


func _partir(texto: String, ancho: float, tam: int) -> PackedStringArray:
	var lineas := PackedStringArray()
	var fila := ""
	for palabra in texto.split(" "):
		var prueba := palabra if fila == "" else fila + " " + palabra
		if fila != "" and _ancho(prueba, tam) > ancho:
			lineas.append(fila)
			fila = palabra
		else:
			fila = prueba
	lineas.append(fila)
	# Una palabra más larga que la celda se recorta
	for i in lineas.size():
		while _ancho(lineas[i], tam) > ancho and lineas[i].length() > 3:
			lineas[i] = lineas[i].trim_suffix("…").left(-1) + "…"
	return lineas


static func _centesimas(n: float) -> String:
	return ("%.2f" % n).replace(".", ",")


func _dibujar_arrastre() -> void:
	var directo := _celda_en(_donde)
	var sitio := _celda_en(_donde - _agarre + Vector2.ONE * _celda * 0.5)
	if not directo.is_empty() and (sitio.is_empty() or sitio[0] != directo[0] or (directo[0] as Contenedor).ranura != &""):
		sitio = directo
	_borde_de_destino(sitio, directo)
	_en_el_dedo()


## Naranja donde va a quedar, rojo si no se puede. Es la misma cuenta que se hace al soltar.
func _borde_de_destino(sitio: Array, directo: Array) -> void:
	if sitio.is_empty():
		return
	var o := _agarrado
	var c: Contenedor = sitio[0]
	var r := pasaria(o, c, sitio[1], directo[1] if not directo.is_empty() and directo[0] == c else sitio[1])
	var color := NARANJA if r.bien else LED
	if c.ranura != &"":
		for z: Array in _zonas:
			if z[0] == c:
				draw_rect(z[3], color, false, 4)
		return
	var celda: Vector2i = r.celda if r.bien and (r.celda as Vector2i).x >= 0 else sitio[1]
	var destino := Rect2((sitio[2] as Vector2) + Vector2(celda) * _celda, Vector2(r.medida if r.bien else o.medida()) * _celda)
	for z: Array in _zonas:
		if z[0] == c:
			destino = destino.intersection(z[3])
	draw_rect(destino, Color(color, 0.24))
	draw_rect(destino, color, false, 4)


func _en_el_dedo() -> void:
	var o := _agarrado
	var caja := Rect2(_donde - _agarre, Vector2(o.medida()) * _celda)
	draw_rect(caja, Color(0.2, 0.22, 0.23, 0.55))
	_foto(o, caja, 0.92)
	if o.cantidad > 1:
		_texto_der("×%d" % o.cantidad, caja.end - Vector2(6, 12), 18, LETRA, true)


## Mochila abierta o cosas del suelo. Va sobre el operador y nunca sobre el panel vital.
func _dibujar_ventana() -> void:
	var marco := _marco_ventana()
	draw_style_box(_borde(Color(0.085, 0.10, 0.115, 0.98), Color(NARANJA, 0.8), 2, 6), marco)
	_texto_en(ventana.nombre, marco.position + Vector2(20, 32), 28, LETRA)
	var x: Rect2 = _botones[&"ventana_x"]
	_texto("×", x.get_center(), 44, LETRA)
	draw_line(marco.position + Vector2(0, 62), marco.position + Vector2(marco.size.x, 62), LINEA, 1)
	_dibujar_contenedor(ventana, _zonas.back()[1], false)
	for id: StringName in [&"ventana_buscar", &"ventana_todo"]:
		if _botones.has(id):
			draw_style_box(_borde(Color(0.14, 0.16, 0.175, 1), LINEA, 2), _botones[id])
	if _botones.has(&"ventana_buscar"):
		_texto("PAUSA" if buscando else "BUSCAR", (_botones[&"ventana_buscar"] as Rect2).get_center(), 25, NARANJA)
		var falta := ventana.ocultos.size() * Contenedor.SEGUNDOS_POR_COSA - ventana.segundos
		_texto_der("Buscar %s s" % _centesimas(maxf(0.0, falta)), Vector2(x.position.x - 8, marco.position.y + 32), 24, NARANJA)
	_texto("TOMAR TODO", (_botones[&"ventana_todo"] as Rect2).get_center(), 25, LETRA if ventana.buscado else Color(LETRA, 0.35))


## El cargador por dentro: las balas en orden y de dónde salen las sueltas.
func _dibujar_cargador() -> void:
	var marco := _marco_cargador()
	draw_style_box(_borde(Color(0.085, 0.10, 0.115, 0.98), Color(NARANJA, 0.8), 2, 6), marco)
	_texto_en(cargando.nombre(), marco.position + Vector2(20, 32), 28, LETRA)
	_texto_der("%d / %d" % [cargando.balas, cargando.caben()], marco.position + Vector2(marco.size.x - 84, 32), 28, LED if cargando.balas == 0 else VERDE)
	_texto("×", (_botones[&"cargador_x"] as Rect2).get_center(), 44, LETRA)
	draw_line(marco.position + Vector2(0, 62), marco.position + Vector2(marco.size.x, 62), LINEA, 1)
	var cuerpo := Rect2(marco.position + Vector2(24, 84), Vector2(222, 430))
	draw_style_box(_borde(Color("25282b"), Color("4a4e52"), 3, 10), cuerpo)
	draw_rect(Rect2(cuerpo.position + Vector2(14, 0), Vector2(cuerpo.size.x - 28, 5)), Color("85898c"))
	draw_style_box(_borde(Color("1a1c1e"), Color("4a4e52"), 2, 6), Rect2(cuerpo.position + Vector2(-8, cuerpo.size.y - 16), Vector2(cuerpo.size.x + 16, 26)))
	# Las balas suben por el muelle: la de arriba es la próxima
	var n := cargando.caben()
	var paso := minf(72.0, 392.0 / ceilf(n / (2.0 if n > 6 else 1.0)))
	for i in n:
		# Los cargadores largos llevan las balas en dos filas, en zigzag
		var lugar := Rect2(cuerpo.position + Vector2(20, 20 + i * paso), Vector2(cuerpo.size.x - 40, paso - 12))
		if n > 6:
			var filas_b := 2 if n <= 20 else ceili(n / 13.0)
			var w := 194.0 / filas_b
			var alto_b := 392.0 / ceilf(n / float(filas_b))
			lugar = Rect2(cuerpo.position + Vector2(15 + (i % filas_b) * w, 16 + (i / filas_b) * alto_b + (i % 2) * alto_b * 0.3), Vector2(w - 5, clampf(alto_b * 0.72, 6.0, 32.0)))
		var k := cargando.balas - 1 - i
		if k >= 0:
			_bala_acostada(lugar, Objeto.BALAS[cargando.tiros[k]].punta)
		else:
			draw_rect(lugar.grow(-minf(6.0, lugar.size.y * 0.25)), Color(1, 1, 1, 0.035))
	for t: StringName in cargando.acepta():
		var caja: Rect2 = _botones[StringName("bala_" + t)]
		var hay := juego.inventario.sueltas(t)
		var datos: Dictionary = Objeto.BALAS[t]
		draw_style_box(_borde(Color(0.24, 0.13, 0.07, 1) if t == tipo_bala else Color(0.13, 0.15, 0.165, 1), NARANJA if t == tipo_bala else LINEA, 2), caja)
		_bala_acostada(Rect2(caja.position + Vector2(10, 16), Vector2(104, 34)), datos.punta, 1.0 if hay > 0 else 0.3)
		_texto_en(datos.nombre, caja.position + Vector2(126, 32), 27, LETRA if hay > 0 else APAGADO)
		_texto_der("%d" % hay, Vector2(caja.end.x - 14, caja.position.y + 32), 30, LETRA if hay > 0 else LED)
		var filas := _partir(datos.hace, caja.size.x - 24, 20)
		for i in mini(filas.size(), 2):
			_texto_en(filas[i], caja.position + Vector2(12, 66 + i * 23), 20, APAGADO)
	parrafo("Toca un tipo para meter una bala. Sale primero la última.", marco.position + Vector2(20, 546), 244, 20, APAGADO, 1.15)
	# Con qué va, debajo de los tipos de bala
	_texto_en("Sirve en" if cargando.es_cargador() else "Usa", marco.position + Vector2(274, 502), 21, APAGADO)
	var con_que := _partir(cargando.sirve_en() if cargando.es_cargador() else cargando.usa_cargadores(), 326, 20)
	for i in mini(con_que.size(), 4):
		_texto_en(con_que[i], marco.position + Vector2(274, 528 + i * 22), 20, DORADO)
	if not tarea.is_empty():
		draw_rect(Rect2(marco.position + Vector2(270, 480), Vector2(330 * (1.0 - tarea.falta / tarea.total), 6)), NARANJA)
	for b: Array in [[&"cargador_sacar", "SACAR UNA"], [&"cargador_vaciar", "VACIAR"], [&"cargador_llenar", "LLENAR"]]:
		var caja: Rect2 = _botones[b[0]]
		draw_style_box(_borde(Color(0.30, 0.16, 0.07, 1) if b[0] == &"cargador_llenar" else Color(0.14, 0.16, 0.175, 1), NARANJA if b[0] == &"cargador_llenar" else LINEA, 2), caja)
		_texto(b[1], caja.get_center(), 25, LETRA)


## Un cartucho de lado, con la punta a la derecha.
func _bala_acostada(caja: Rect2, punta: Color, luz := 1.0) -> void:
	var a := caja.size.y * 0.5
	var y := caja.get_center().y
	var x := caja.position.x
	var w := caja.size.x
	var laton := Color(Color("c79a4c"), luz)
	draw_rect(Rect2(x, y - a, w * 0.035, a * 2), laton.darkened(0.1))
	draw_rect(Rect2(x + w * 0.045, y - a * 0.92, w * 0.56, a * 1.84), laton)
	draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.605, y - a * 0.92), Vector2(x + w * 0.66, y - a * 0.62), Vector2(x + w * 0.66, y + a * 0.62), Vector2(x + w * 0.605, y + a * 0.92)]), laton.darkened(0.08))
	draw_rect(Rect2(x + w * 0.66, y - a * 0.62, w * 0.08, a * 1.24), laton.darkened(0.12))
	var p := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		p.append(Vector2(x + w * (0.74 + 0.26 * t), y - a * 0.56 * sqrt(1.0 - t * t)))
	for i in 9:
		var t := 1.0 - i / 8.0
		if t < 1.0:
			p.append(Vector2(x + w * (0.74 + 0.26 * t), y + a * 0.56 * sqrt(1.0 - t * t)))
	draw_colored_polygon(p, Color(punta, luz))
	draw_rect(Rect2(x + w * 0.05, y - a * 0.62, w * 0.60, a * 0.22), Color(1, 1, 1, 0.28 * luz))


# --- Panel vital -----------------------------------------------------------------

func _panel_vital() -> void:
	var v := juego.vida
	var d := _derecha()
	var ecg := Rect2(d.position, Vector2(d.size.x, 122))
	for sx in 2:
		for sy in 2:
			var e := ecg.position + Vector2(ecg.size.x * sx, ecg.size.y * sy)
			draw_line(e, e + Vector2(14 if sx == 0 else -14, 0), LINEA, 2)
			draw_line(e, e + Vector2(0, 14 if sy == 0 else -14), LINEA, 2)
	_electro(Rect2(ecg.position + Vector2(8, 6), Vector2(ecg.size.x - 16, 78)), v.fase, v.color_pulso())
	_texto_en("PULSO: %d lpm • %s" % [roundi(v.pulso), v.texto_pulso()], ecg.position + Vector2(18, 102), 24, v.color_pulso())
	var caja := Rect2(d.position + Vector2(0, 136), Vector2(d.size.x, 487))
	draw_style_box(_borde(Color(0.10, 0.12, 0.135, 0.94), LINEA), caja)
	var x := caja.position.x + 56
	var fin := caja.end.x - 18
	var y := caja.position.y + 30
	Iconos.persona_corazon(self, Vector2(x - 26, y), 15, HUESO)
	_par("Vida:", "%d %%" % roundi(v.salud), x, y, LETRA)
	_barrita(Rect2(x, y + 17, fin - x, 4), v.salud, Color("c9ccc6"))
	y += 56
	Iconos.termometro(self, Vector2(x - 26, y + 10), 19, HUESO)
	_texto_en("Temp. corporal:", Vector2(x, y), 24, APAGADO)
	_texto_en("%s °C" % decimal(v.temperatura), Vector2(x, y + 27), 24, LETRA)
	_texto_en("• " + v.texto_temperatura(), Vector2(x + _ancho("%s °C " % decimal(v.temperatura), 24) + 4, y + 27), 24, v.color_temperatura())
	y += 60
	draw_line(Vector2(caja.position.x + 18, y), Vector2(fin, y), LINEA, 1)
	y += 30
	for fila: Array in [["Descanso:", v.descanso, Color("8fb274"), "cama"], ["Hidratación:", v.agua, AZUL, "gota"], ["Nutrición:", v.comida, TAN, "muslo"]]:
		var color := Supervivencia.color_barra(fila[1], fila[2])
		Callable(Iconos, fila[3]).call(self, Vector2(x - 26, y + 3), 15.0, color)
		_texto_en(fila[0], Vector2(x, y), 24, APAGADO)
		_texto_der(" / 100", Vector2(fin, y), 22, APAGADO)
		_texto_der(str(roundi(fila[1])), Vector2(fin - _ancho(" / 100", 22), y), 24, LETRA)
		_barrita(Rect2(x, y + 17, fin - x, 4), fila[1], color)
		y += 48
	y -= 6
	draw_line(Vector2(caja.position.x + 18, y), Vector2(fin, y), LINEA, 1)
	y += 28
	var carga := juego.inventario.carga()
	var rapidez := v.velocidad(carga)
	for fila: Array in [["Resistencia:", "%d %%" % roundi(v.piernas), Supervivencia.color_barra(v.piernas, LETRA)],
			["Vel. de movimiento:", "%d %%" % roundi(rapidez * 100.0), LETRA if rapidez > 0.7 else (AMBAR if rapidez > 0.5 else LED)],
			["Capacidad auditiva:", "%d %%" % (135 if Inventario.en_ranura(juego.inventario.oidos) != &"" else 100), Color("6aa8e8") if Inventario.en_ranura(juego.inventario.oidos) != &"" else LETRA],
			["Firma acústica:", {"BAJO": "BAJA", "MEDIO": "MEDIA", "ALTO": "ALTA"}[v.texto_ruido()], v.color_ruido()]]:
		_texto_en(fila[0], Vector2(caja.position.x + 18, y), 21, APAGADO)
		_texto_der(fila[1], Vector2(fin, y), 24, fila[2])
		y += 35
	_desglose(Rect2(caja.position + Vector2(0, caja.size.y + 12), Vector2(caja.size.x, 196)))


const QUE_PESA: Array = [[&"armas", "Armas"], [&"balas", "Balas y cargadores"], [&"proteccion", "Protección"], [&"equipo", "Ropa y equipo"]]

## De dónde salen los kilos de arriba. Lo que se pierde al redondear va al renglón más pesado, para que la suma dé lo mismo.
func _desglose(caja: Rect2) -> void:
	var inv := juego.inventario
	draw_style_box(_borde(Color(0.10, 0.12, 0.135, 0.94), LINEA), caja)
	var x := caja.position.x + 18
	var fin := caja.end.x - 18
	_texto_en("Lo que cargas:", Vector2(x, caja.position.y + 28), 24, LETRA)
	_texto_der("%s kg" % decimal(inv.kilos()), Vector2(fin, caja.position.y + 28), 24, LED if inv.carga() > 1.0 else LETRA)
	draw_line(Vector2(x, caja.position.y + 48), Vector2(fin, caja.position.y + 48), LINEA, 1)
	var va := renglones_de_peso(inv)
	for i in QUE_PESA.size():
		var y := caja.position.y + 72 + i * 33
		_texto_en(QUE_PESA[i][1], Vector2(x, y), 21, APAGADO)
		_texto_der(decimal(va[i]), Vector2(fin, y), 23, LETRA)


static func renglones_de_peso(inv: Inventario) -> Array[float]:
	var va := inv.desglose()
	var lista: Array[float] = []
	var total := 0.0
	var mayor := 0
	for i in QUE_PESA.size():
		lista.append(snappedf(va[QUE_PESA[i][0]], 0.1))
		total += lista[i]
		mayor = i if lista[i] > lista[mayor] else mayor
	lista[mayor] += snappedf(inv.kilos(), 0.1) - total
	return lista


func _par(nombre: String, valor: String, x: float, y: float, color: Color) -> void:
	_texto_en(nombre, Vector2(x, y), 24, APAGADO)
	_texto_en(valor, Vector2(x + _ancho(nombre, 24) + 8, y), 24, color)


func _barrita(caja: Rect2, valor: float, color: Color) -> void:
	draw_rect(caja, Color(1, 1, 1, 0.16))
	draw_rect(Rect2(caja.position, Vector2(caja.size.x * clampf(valor / 100.0, 0.0, 1.0), caja.size.y)), color)


## Lo elegido, abajo a la derecha: foto, medidas, peso y para qué sirve.
func _ficha() -> void:
	if elegido == null:
		return
	var o := elegido
	var lineas: Array = [
		[NOMBRES_CORTOS.get(o.id, "") if o.plegado else Objeto.NOMBRE_CATEGORIA[o.categoria()], APAGADO],
		["%d×%d celdas • Peso: %s kg" % [o.medida().x, o.medida().y, _centesimas(o.kilos())], APAGADO]]
	if o.dato("litros") != null:
		lineas.append(["Capacidad desplegada: %d L" % o.dato("litros"), APAGADO])
	elif o.dato("hace") != null:
		lineas.append([o.dato("hace"), VERDE])
	elif o.caben() > 0:
		if o.es_arma():
			lineas.append(["Dispara: %s" % Armeria.modos(o.id).to_lower(), VERDE])
			if not Armeria.cargadores_de(o.id).is_empty():
				lineas.append(["Usa: %s" % o.usa_cargadores(), HUESO])
		if o.es_cargador():
			lineas.append(["Sirve en: %s" % o.sirve_en(), VERDE])
			lineas.append(_lo_uso(o))
		lineas.append(["Balas: %d de %d%s" % [o.balas, o.caben(), " • sale %s" % Objeto.BALAS[o.tiros.back()].nombre if o.balas > 0 else ""], APAGADO])
	elif o.tipo_de_caja() != &"":
		lineas.append([Objeto.BALAS[o.tipo_de_caja()].hace, VERDE])
		lineas.append(["Sirve en: %s" % o.sirve_en(true), HUESO])
	elif o.dato("ranura") != null and o.dato("ranura") != &"placa":
		lineas.append([o.dato("hace_ver"), VERDE])
	elif o.dato("ranura") == &"placa":
		lineas.append(["%s • Estado: %d %%" % [o.dato("hace_ver"), ceili(o.estado)], VERDE if o.estado > 40.0 else AMBAR])
	elif o.id == &"libreta":
		lineas.append(["Las tablas de tiro están en la MIRA", APAGADO])
	else:
		lineas.append(["Estado: %d %%" % roundi(o.estado), APAGADO])
	var libre := _centro_libre()
	var marco := Rect2(libre.get_center() - Vector2(260, 270), Vector2(520, 540))
	draw_style_box(_borde(Color(0.085, 0.10, 0.115, 0.98), Color(NARANJA, 0.8), 2, 6), marco)
	_texto_max_izq(o.nombre(), marco.position + Vector2(24, 36), 29, LETRA, 470)
	draw_line(marco.position + Vector2(0, 66), marco.position + Vector2(marco.size.x, 66), LINEA, 1)
	var foto := Rect2(marco.position + Vector2(24, 86), Vector2(472, 270))
	draw_style_box(_borde(Color(0.055, 0.066, 0.076, 1), LINEA), foto)
	_foto_en(Maquetas.clave(o), foto.grow(-20))
	var y := foto.end.y + 32
	for l: Array in lineas:
		for fila in _partir(l[0], 470, 23):
			_texto_en(fila, Vector2(marco.position.x + 24, y), 23, l[1])
			y += 30
	_texto_en("Vale aprox. %s" % dolares(roundi(Campana.valor(o))), Vector2(marco.position.x + 24, y), 23, DORADO)


## Si entra en alguna de las armas que llevas encima.
func _lo_uso(o: Objeto) -> Array:
	for ranura: StringName in [&"rifle", &"larga", &"pistola"]:
		var a := juego.inventario.cargado(ranura)
		if a != null and o.entra_en(a.id):
			return ["Entra en tu %s" % a.nombre(), DORADO]
	return ["No entra en ninguna de las armas que llevas", AMBAR]


const NOMBRES_CORTOS := {&"mochila_simple": "Mochila plegada", &"mochila_verde": "Mochila plegada", &"abrigo": "Abrigo enrollado"}


# --- Otras pestañas ---------------------------------------------------------------

const FILTROS_VIDA := [["todo", "TODO"], ["farmacos", "FÁRMACOS"], ["comida", "COMIDA"]]
## Dónde se apoya la línea de cada zona en la silueta y dónde va su cartel: -1 izquierda, 1 derecha.
const ZONA_EN := {&"cabeza": [Vector2(4, -43), 1.0, -40.0], &"torax": [Vector2(-7, -20), -1.0, -27.0], &"estomago": [Vector2(6, -2), 1.0, -5.0],
	&"brazo_izq": [Vector2(-17, -8), -1.0, -4.0], &"brazo_der": [Vector2(15, -16), 1.0, -22.5], &"pierna_izq": [Vector2(-7, 24), -1.0, 24.0], &"pierna_der": [Vector2(7, 24), 1.0, 24.0]}
var zona := &""                    ## la zona elegida; vacía es la que más lo necesite
var filtro_vida := &"todo"


func _centro_silueta() -> Array:
	var alto := size.y - 160.0
	return [Vector2(_margen.x + 250.0 + 25.0 * alto * 0.0094, 92 + alto * 0.5), alto * 0.94 / 100.0]


## Lo que sirve para el cuerpo, junto por tipo: [objeto, cuántos].
func _remedios() -> Array:
	var ids: Array[StringName] = []
	var filas: Array = []
	for o in juego.inventario.todo():
		var tipo := &"comida" if Armeria.PROVISIONES.has(o.id) else (&"farmacos" if o.categoria() == &"medicina" else &"")
		if tipo == &"" or o.plegado or (filtro_vida != &"todo" and filtro_vida != tipo):
			continue
		if o.id in ids:
			filas[ids.find(o.id)][1] += o.cantidad
		else:
			ids.append(o.id)
			filas.append([o, o.cantidad])
	filas.sort_custom(func(a: Array, b: Array) -> bool: return not Armeria.PROVISIONES.has(a[0].id) and Armeria.PROVISIONES.has(b[0].id))
	return filas.slice(0, 10)


func _ubicar_vida() -> void:
	var c: Array = _centro_silueta()
	for z: StringName in ZONA_EN:
		var lado: float = ZONA_EN[z][1]
		var x: float = (c[0] as Vector2).x + lado * 25.0 * c[1]
		_botones[StringName("zona_" + z)] = Rect2(x if lado > 0 else x - 250, (c[0] as Vector2).y + (ZONA_EN[z][2] as float) * c[1] - 42, 250, 84)
	var x := size.x * 0.565
	for f: Array in FILTROS_VIDA:
		_botones[StringName("vida_" + f[0])] = Rect2(x, 96, 190, 54)
		x += 202.0
	var filas := _remedios()
	var ancho := (size.x - _margen.x - size.x * 0.565 - 14) * 0.5
	for i in filas.size():
		_botones[StringName("remedio_%d" % i)] = Rect2(size.x * 0.565 + (i % 2) * (ancho + 14), 166 + (i / 2) * 104, ancho, 92)


func _dibujar_vida() -> void:
	var v := juego.vida
	var carga := juego.inventario.carga()
	var c: Array = _centro_silueta()
	var u: float = c[1]
	Iconos.silueta(self, c[0], u * 100.0, Hud.zonas(v, carga))
	for z: StringName in ZONA_EN:
		var caja: Rect2 = _botones[StringName("zona_" + z)]
		var lado: float = ZONA_EN[z][1]
		var tiene: float = v.zonas[z]
		var toda: float = Supervivencia.ZONAS[z][1]
		var color := Hud.color_zona(v, z)
		draw_line((c[0] as Vector2) + (ZONA_EN[z][0] as Vector2) * u, Vector2(caja.position.x if lado > 0 else caja.end.x, caja.get_center().y), Color(LETRA, 0.4), 2, true)
		draw_style_box(_borde(Color(0.10, 0.12, 0.135, 0.94), NARANJA if zona == z else LINEA, 3 if zona == z else 1, 6), caja)
		_texto_en(Supervivencia.ZONAS[z][0], caja.position + Vector2(16, 26), 25, LETRA)
		_texto_der("%d/%d" % [ceili(tiene), roundi(toda)], Vector2(caja.end.x - 14, caja.position.y + 26), 25, color)
		var s: int = v.sangra.get(z, 0)
		if s > 0:
			_texto_en("HEMORRAGIA" if s == Supervivencia.Sangra.GRAVE else "SANGRA", caja.position + Vector2(16, 60), 21, LED if s == Supervivencia.Sangra.GRAVE else AMBAR)
		else:
			draw_rect(Rect2(caja.position + Vector2(16, 56), Vector2(218, 7)), Color(1, 1, 1, 0.14))
			draw_rect(Rect2(caja.position + Vector2(16, 56), Vector2(218 * tiene / toda, 7)), color)
	var puntos := 0.0
	for z: StringName in v.zonas:
		puntos += v.zonas[z]
	_texto("SALUD %d / %d" % [ceili(puntos), roundi(Supervivencia.TOTAL)], Vector2((c[0] as Vector2).x, size.y - 34), 32, VERDE if v.salud > 70.0 else (AMBAR if v.salud > 35.0 else LED))
	for f: Array in FILTROS_VIDA:
		var caja: Rect2 = _botones[StringName("vida_" + f[0])]
		var activa: bool = filtro_vida == f[0]
		draw_style_box(_borde(Color(0.42, 0.20, 0.08, 0.95) if activa else Color(0.10, 0.12, 0.135, 0.9), NARANJA if activa else LINEA, 2 if activa else 1), caja)
		_texto(f[1], caja.get_center(), 26, LETRA if activa else APAGADO)
	var x := size.x * 0.565
	var filas := _remedios()
	if filas.is_empty():
		_texto_en("No llevas nada de eso", Vector2(x, 206), 28, APAGADO)
	for i in filas.size():
		var caja: Rect2 = _botones.get(StringName("remedio_%d" % i), Rect2())
		if caja.size.x == 0:
			continue
		var o: Objeto = filas[i][0]
		draw_style_box(_borde(Color(0.13, 0.15, 0.165, 0.96), LINEA, 1, 6), caja)
		var region := _fotos.region(o)
		var factor := minf(78.0 / region.size.x, 78.0 / region.size.y)
		draw_texture_rect_region(_fotos.get_texture(), Rect2(caja.position + Vector2(50, 46) - region.size * factor * 0.5, region.size * factor), region)
		_texto_max_izq(o.nombre(), caja.position + Vector2(102, 30), 24, LETRA, caja.size.x - 170)
		_texto_en("Tocar para usar", caja.position + Vector2(102, 64), 20, APAGADO)
		_texto_der("×%d" % filas[i][1], Vector2(caja.end.x - 16, caja.position.y + 30), 25, HUESO)
	# Qué más te afecta
	var amb := juego.ambiente()
	var y := 166.0 + 5 * 104 + 20.0
	var ancho := (size.x - _margen.x - x - 14) * 0.5
	var males: Array = [
		["Temperatura", "%s °C" % decimal(v.temperatura), v.color_temperatura()],
		["Pulso", "%d lpm" % roundi(v.pulso), v.color_pulso()],
		["Ropa mojada", "%d %%" % roundi(v.humedad * 100.0), AMBAR if v.humedad > 0.5 else VERDE],
		["Viento", "%s m/s" % decimal(amb.viento), AMBAR if amb.viento > 9.0 else VERDE],
		["Peso", "%s de %s kg" % [decimal(juego.inventario.kilos()), decimal(juego.inventario.limite())], LED if carga > 1.0 else (AMBAR if carga > 0.85 else VERDE)],
		["Te oyen a", "%d m" % roundi(v.alcance_ruido()), AMBAR if v.ruido >= 0.6 else VERDE],
		["Torcedura", "%d %%" % roundi(v.torcedura) if v.torcedura >= 1.0 else "Ninguna", AMBAR if v.torcedura >= 1.0 else VERDE],
		["Herida sucia", "%d %%" % ceili(v.sucia) if v.sucia >= 1.0 else "No", AMBAR if v.sucia >= 1.0 else VERDE],
		["Estómago", "Mal, %d min" % ceili(v.estomago / 60.0) if v.estomago > 0.0 else "Bien", AMBAR if v.estomago > 0.0 else VERDE],
		["Abrigo", "%d min" % ceili(v.abrigo / 60.0) if v.abrigo > 0.0 else "No puesto", VERDE if v.abrigo > 0.0 else APAGADO]]
	var paso := minf(46.0, (size.y - y - 30) / 5.0)
	for i in males.size():
		var p := Vector2(x + (i % 2) * (ancho + 14), y + (i / 2) * paso + 14)
		_texto_en(males[i][0], p, 24, APAGADO)
		_texto_der(males[i][1], p + Vector2(ancho - 10, 0), 24, males[i][2])


func con_gesto(o: Objeto) -> bool:
	return not Principal.en_base and (Gesto.dura(o.id) > 0.0 or (o.seccion() == &"descanso" and o.id != &"manta"))


func _usar_remedio(i: int) -> void:
	var filas := _remedios()
	if i >= filas.size():
		return
	if con_gesto(filas[i][0]):
		if juego.consumir(filas[i][0], zona):
			cerrar()
		else:
			avisar(juego.hud.aviso, LETRA)
		return
	juego.usar(filas[i][0], zona)
	avisar(juego.hud.aviso, VERDE if juego.ultimo_uso else LETRA)


## Texto en varias líneas. Devuelve dónde termina.
func parrafo(texto: String, p: Vector2, ancho: float, tam := 23, color := APAGADO, salto := 1.32) -> float:
	var y := p.y
	for fila in _partir(texto, ancho, tam):
		_texto_en(fila, Vector2(p.x, y), tam, color)
		y += tam * salto
	return y


## El encargo en curso, con sus pasos y cuáles ya están.
func _dibujar_encargo(d: Dictionary, x: float) -> void:
	var a := Operaciones.avance(juego.campana.operacion, juego)
	var hecho: bool = a[0] >= a[1]
	_texto_en(d.nombre, Vector2(x, 140), 40, LETRA)
	_texto_en("%s • paga %s" % [d.tipo, dolares(d.pago)], Vector2(x, 186), 27, NARANJA)
	var ancho := minf(1240.0, size.x - x - _margen.x - 40)
	parrafo(d.texto, Vector2(x, 236), ancho, 27, APAGADO)
	var pasos: Array = [["Cumple el objetivo: %d de %d %s" % a, hecho], ["Vuelve al %s y llama con la RADIO" % ("Mirador" if juego.mundo.mapa == &"valle" else "claro"), is_instance_valid(juego.recogida)], ["Aguanta hasta que aterrice y sube", false]]
	if juego.de_noche():
		var falta := juego.falta_al_objetivo()
		var hasta := Vector2(juego.jugador.position.x, juego.jugador.position.z).distance_to(Operaciones.PUNTO_DE_TIRO)
		pasos.push_front(["Camina hasta el punto de tiro" + (", a %s m" % miles(roundi(hasta)) if falta > 2060.0 and not hecho else ""), falta <= 2060.0 or hecho])
	for i in pasos.size():
		var caja := Rect2(x, 350 + i * 108, ancho, 94)
		draw_style_box(_borde(Color(0.10, 0.12, 0.135, 0.9), LINEA, 1, 6), caja)
		var color := VERDE if pasos[i][1] else APAGADO
		draw_circle(caja.position + Vector2(50, 47), 26, Color(color, 0.22))
		_texto(str(i + 1), caja.position + Vector2(50, 47), 32, color)
		_texto_en(pasos[i][0], caja.position + Vector2(100, 47), 30, LETRA)
		_texto_der("HECHO" if pasos[i][1] else "PENDIENTE", caja.position + Vector2(ancho - 24, 47), 26, color)


func _dibujar_mision() -> void:
	var x := _margen.x + 60
	var encargo: Dictionary = Operaciones.LISTA[juego.campana.operacion]
	if Principal.con_guardias and encargo.guardias:
		_dibujar_encargo(encargo, x)
		return
	_texto_en("Campo de tiro: las cinco placas", Vector2(x, 140), 40, LETRA)
	_texto_en("Encuéntralas con el telémetro, mide y derríbalas. La última está a unos 2 km.", Vector2(x, 192), 27, APAGADO)
	var ancho := minf(1240.0, size.x - x - _margen.x - 40)
	for i in juego.blancos.size():
		var b := juego.blancos[i]
		var caja := Rect2(x, 240 + i * 108, ancho, 94)
		draw_style_box(_borde(Color(0.10, 0.12, 0.135, 0.9), LINEA, 1, 6), caja)
		var estado := "DERRIBADA" if not b.en_pie else ("MARCADA" if b.detectado else "SIN ENCONTRAR")
		var color := VERDE if not b.en_pie else (NARANJA if b.detectado else APAGADO)
		draw_circle(caja.position + Vector2(50, 47), 26, Color(color, 0.22))
		_texto(str(i + 1), caja.position + Vector2(50, 47), 32, color)
		var detalle := "Placa de acero"
		if b.detectado:
			detalle = "A %s m de ti, rumbo %03d" % [miles(roundi(b.centro().distance_to(juego.jugador.ojos()))), _rumbo_a(b.global_position)]
		_texto_en(detalle, caja.position + Vector2(100, 47), 29, LETRA)
		_texto_der(estado, Vector2(caja.end.x - 28, caja.get_center().y), 28, color)
	var guardias := juego.patrullas.guardias.size()
	var y := 240 + juego.blancos.size() * 108 + 34
	_texto_en("Talibanes: %d de %d abatidos. Oyen tus pasos y tus tiros, y te ven menos si vas acostado." % [guardias - juego.patrullas.en_pie(), guardias] if guardias > 0 else "Talibanes apagados. Se encienden en el MENÚ.", Vector2(x, y + 46), 28, APAGADO)
	_texto_en("Récord: %s m   •   Disparos: %d   •   Balas: %d / %d" % [miles(juego.hud.record), juego.disparos, juego.cargador, juego.reserva], Vector2(x, y), 28, HUESO)


func _rumbo_a(p: Vector3) -> int:
	var d := p - juego.jugador.global_position
	return posmod(roundi(rad_to_deg(atan2(d.x, -d.z))), 360)


## Mapa de relieve sacado del mismo terreno: norte arriba, líneas cada 500 m.
func _dibujar_mapa() -> void:
	if _mapa == null:
		_mapa = _hacer_mapa()
	var lado := size.y - 120.0
	if juego.mundo.abierto != null:
		_dibujar_territorio()
		return
	var selva := juego.mundo.selva != null
	# De noche se llega desde el sur: ahí se ve el valle entero
	var todo := juego.campana.operacion == &"infiltrar"
	var encargo := juego.en_encargo()
	var largo := TerrenoDatos.LARGO * TerrenoDatos.CELDA if todo else (2500.0 if selva else (TerrenoDatos.MITAD + 2500.0 if encargo else TerrenoDatos.MITAD * 2.0))
	var por_metro := lado / largo
	# Lo que se ve: el valle entero o, en la selva, solo donde se juega
	var nieve := juego.mundo.nevado
	if nieve:
		largo = 2500.0
		por_metro = lado / largo
	var esquina := Vector2(-600, 100) if selva else (Vector2(-800, 50) if nieve else Vector2.ONE * -TerrenoDatos.MITAD)
	var a_lo_ancho := 1200.0 if selva else (1600.0 if nieve else TerrenoDatos.MITAD * 2.0)
	var marco := Rect2(size.x * 0.5 - a_lo_ancho * 0.5 * por_metro - 150, 92, a_lo_ancho * por_metro, lado)
	var pixel := _mapa.get_width() / (TerrenoDatos.MITAD * 2.0)
	draw_texture_rect_region(_mapa, marco, Rect2((esquina + Vector2.ONE * TerrenoDatos.MITAD) * pixel, Vector2(a_lo_ancho, largo) * pixel))
	var a_mapa := func(p: Vector3) -> Vector2: return marco.position + (Vector2(p.x, p.z) - esquina) * por_metro
	var cuadro := 200.0 if selva or nieve else 500.0
	for k in range(1, int(largo / cuadro) + 1):
		var t := k * cuadro * por_metro
		if t < marco.size.x:
			draw_line(marco.position + Vector2(t, 0), marco.position + Vector2(t, lado), Color(0, 0, 0, 0.16), 1)
		if t < lado:
			draw_line(marco.position + Vector2(0, t), marco.position + Vector2(marco.size.x, t), Color(0, 0, 0, 0.16), 1)
	if todo:
		for d: Array in [[Operaciones.ATERRIZAJE, "Aterrizaje", LETRA], [Operaciones.PUNTO_DE_TIRO, "Punto de tiro", NARANJA], [Operaciones.JEFE, "Objetivo", LED], [Vector2(0, 1078), "Mirador", VERDE]]:
			var p: Vector2 = a_mapa.call(Vector3(d[0].x, 0, d[0].y))
			draw_circle(p, 9, NEGRO)
			draw_circle(p, 7, d[2])
			_texto_en(d[1], p + Vector2(15, 0), 22, LETRA, true)
	if encargo and not todo and not juego.encargo is Identificar and not juego.encargo is Orilla:
		var baja := Operaciones.bajada(juego.campana.operacion)
		var p: Vector2 = a_mapa.call(Vector3(baja.x, 0, baja.y))
		draw_circle(p, 9, NEGRO)
		draw_circle(p, 7, LETRA)
		_texto_en("Aterrizaje", p + Vector2(15, 0), 22, LETRA, true)
		if not selva:
			for d: Array in [[Nieve.CLARO, "Claro de extracción", VERDE], [Nieve.CAMPO, "Puesto", LED], [Nieve.ASERRADERO, "Aserradero", LED], [Nieve.LAGO, "Lago", Color("7fb6d6")], [Nieve.REFUGIO, "Refugio", LETRA]] if nieve else [[Vector2(0, 1078), "Mirador", VERDE], [Vector2(-190, 120), "Aldea", LED]]:
				p = a_mapa.call(Vector3(d[0].x, 0, d[0].y))
				draw_circle(p, 9, NEGRO)
				draw_circle(p, 7, d[2])
				_texto_en(d[1], p + Vector2(15, 0), 22, LETRA, true)
	if selva:
		for d: Array in [[Selva.FINCA, "La finca", LED], [Selva.POSTE, "Tu puesto y la salida", NARANJA]] if Selva.con_finca else [[Selva.QUINTA, "La casa", LED], [Selva.BOTE, "Tu bote", VERDE]] if Selva.con_ribera else [[Selva.CLARO, "Claro de extracción", VERDE], [Selva.CAMPO, "Campamento", LED], [Selva.MUELLE, "Muelle", LED]]:
			var p: Vector2 = a_mapa.call(Vector3(d[0].x, 0, d[0].y))
			draw_circle(p, 9, NEGRO)
			draw_circle(p, 7, d[2])
			_texto_en(d[1], p + Vector2(15, 0), 22, LETRA, true)
	for f in juego.mundo.fuentes:
		draw_circle(a_mapa.call(Vector3(f.x, 0, f.z)), 6, Color("7fb6d6"))
	draw_rect(marco, LINEA, false, 2)
	for i in juego.blancos.size():
		var b := juego.blancos[i]
		if b.detectado or not b.en_pie:
			var p: Vector2 = a_mapa.call(b.global_position)
			draw_circle(p, 13, Color(0, 0, 0, 0.6))
			draw_circle(p, 10, VERDE if not b.en_pie else LED)
			_texto(str(i + 1), p, 17, NEGRO)
	for g in juego.patrullas.guardias:
		if g.en_pie and (g.marcado or g.visto):
			draw_circle(a_mapa.call(g.global_position), 10, NEGRO)
			draw_circle(a_mapa.call(g.global_position), 8, AMBAR if g.marcado else HUESO)
	for bulto in juego.inventario.bultos:
		if bulto.cuerpo != &"" or bulto.mueble != &"":
			continue
		var p: Vector2 = a_mapa.call(bulto.lugar)
		draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), DORADO)
		draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), NEGRO, false, 2)
	var yo: Vector2 = a_mapa.call(juego.jugador.global_position)
	var frente := Vector2(-sin(juego.jugador.guinada), -cos(juego.jugador.guinada))
	var lado_v := Vector2(-frente.y, frente.x)
	draw_colored_polygon(PackedVector2Array([yo, yo + frente * 130 + lado_v * 62, yo + frente * 130 - lado_v * 62]), Color(1, 1, 1, 0.16))
	draw_colored_polygon(PackedVector2Array([yo + frente * 20, yo - frente * 13 + lado_v * 13, yo - frente * 6, yo - frente * 13 - lado_v * 13]), Color.WHITE)
	_texto("N", marco.position + Vector2(marco.size.x * 0.5, 24), 32, LETRA, true)
	# Leyenda
	var x := marco.end.x + 46
	var y := 150.0
	_texto_en("Amazonas" if selva else ("Paso helado" if nieve else "Valle"), Vector2(x, y), 36, LETRA)
	for fila: Array in [[Color.WHITE, "Tú"], [LED, "Placa marcada"], [VERDE, "Placa derribada"], [AMBAR, Operaciones.nombrar("Talibán marcado con el láser")], [HUESO, "Visto por el observador"], [DORADO, "Mochila en el suelo"], [Color("7fb6d6"), "Agua"]]:
		y += 50
		draw_circle(Vector2(x + 12, y), 10, fila[0])
		_texto_en(fila[1], Vector2(x + 38, y), 27, APAGADO)
	y += 70
	_texto_en("Cota: %s m" % miles(juego.hud.cota()), Vector2(x, y), 28, HUESO)
	_texto_en("Rumbo: %03d" % (roundi(juego.hud.rumbo()) % 360), Vector2(x, y + 42), 28, HUESO)
	_texto_en("Cada cuadro: %d m" % cuadro, Vector2(x, y + 84), 28, HUESO)


## El territorio abierto: caminos, los diez puestos con cuántos quedan, los claros y los muros en ruinas.
func _dibujar_territorio() -> void:
	var lado := size.y - 120.0
	var marco := Rect2(size.x * 0.5 - lado * 0.5 - 150, 92, lado, lado)
	pintar_territorio(self, _mapa, marco)
	var a_mapa := func(p: Vector3) -> Vector2: return Territorio.en_el_mapa(marco, Vector2(p.x, p.z))
	var e := juego.encargo as Territorio
	for s: Array in Abierto.SITIOS:
		var p: Vector2 = Territorio.en_el_mapa(marco, s[2])
		var limpio: bool = e != null and s[0] in e.limpios
		draw_circle(p, 11, NEGRO)
		draw_circle(p, 9, VERDE if limpio else (NARANJA if s[2] == Abierto.destino else LED))
		_texto_en("%s%s" % [s[1], "" if limpio or e == null else "  %d" % e.quedan(s[0])], p + Vector2(17, 0), 22, LETRA, true)
	for g in juego.patrullas.guardias:
		if g.en_pie and (g.marcado or g.visto):
			draw_circle(a_mapa.call(g.global_position), 8, NEGRO)
			draw_circle(a_mapa.call(g.global_position), 6, AMBAR if g.marcado else HUESO)
	if juego.patrullas.dormidos != null:
		for q in juego.patrullas.dormidos.marcados():
			draw_circle(a_mapa.call(q), 8, NEGRO)
			draw_circle(a_mapa.call(q), 6, AMBAR)
	for bulto in juego.inventario.bultos:
		if bulto.cuerpo == &"" and bulto.mueble == &"":
			draw_rect(Rect2((a_mapa.call(bulto.lugar) as Vector2) - Vector2(7, 7), Vector2(14, 14)), DORADO)
	var yo: Vector2 = a_mapa.call(juego.jugador.global_position)
	var frente := Vector2(-sin(juego.jugador.guinada), -cos(juego.jugador.guinada))
	var lado_v := Vector2(-frente.y, frente.x)
	draw_colored_polygon(PackedVector2Array([yo, yo + frente * 90 + lado_v * 44, yo + frente * 90 - lado_v * 44]), Color(1, 1, 1, 0.16))
	draw_colored_polygon(PackedVector2Array([yo + frente * 20, yo - frente * 13 + lado_v * 13, yo - frente * 6, yo - frente * 13 - lado_v * 13]), Color.WHITE)
	_texto("N", marco.position + Vector2(marco.size.x * 0.5, 24), 32, LETRA, true)
	var x := marco.end.x + 46
	var y := 150.0
	_texto_en("Territorio abierto", Vector2(x, y), 36, LETRA)
	for fila: Array in [[Color.WHITE, "Tú"], [LED, "Puesto y cuántos quedan"], [NARANJA, "A donde vas"], [VERDE, "Puesto limpio"], [Color("8fd0a0"), "Claro para irse"], [Color("7fd6a4"), "Vivac"], [Color("e8b27a"), "Muros (con marco: tiro largo)"], [AMBAR, Operaciones.nombrar("Talibán marcado")], [DORADO, "Mochila en el suelo"], [Color("7fb6d6"), "Agua"]]:
		y += 50
		draw_circle(Vector2(x + 12, y), 10, fila[0])
		_texto_en(fila[1], Vector2(x + 38, y), 27, APAGADO)
	y += 70
	_texto_en("Cota: %s m" % miles(juego.hud.cota()), Vector2(x, y), 28, HUESO)
	_texto_en("Rumbo: %03d" % (roundi(juego.hud.rumbo()) % 360), Vector2(x, y + 42), 28, HUESO)
	_texto_en("Cada cuadro: 256 m", Vector2(x, y + 84), 28, HUESO)


## Lo que comparten el mapa de la mochila y el de la base.
static func pintar_territorio(en: CanvasItem, dibujo: Texture2D, marco: Rect2) -> void:
	var medio := Abierto.MEDIO
	var pixel := dibujo.get_width() / (TerrenoDatos.MITAD * 2.0)
	en.draw_texture_rect_region(dibujo, marco, Rect2(Vector2.ONE * (TerrenoDatos.MITAD - medio) * pixel, Vector2.ONE * medio * 2.0 * pixel))
	for k in range(1, Abierto.LADO):
		var t := k * marco.size.x / Abierto.LADO
		en.draw_line(marco.position + Vector2(t, 0), marco.position + Vector2(t, marco.size.y), Color(0, 0, 0, 0.14), 1)
		en.draw_line(marco.position + Vector2(0, t), marco.position + Vector2(marco.size.x, t), Color(0, 0, 0, 0.14), 1)
	for camino in Abierto.caminos():
		var linea := PackedVector2Array()
		for p in camino:
			linea.append(Territorio.en_el_mapa(marco, p))
		en.draw_polyline(linea, Color("efe2bb"), maxf(2.0, marco.size.x / 320.0), true)
	for w in Abierto.CHARCAS:
		en.draw_circle(Territorio.en_el_mapa(marco, Vector2(Abierto.cauce(w), w)), 5, Color("7fb6d6"))
	for w in Abierto.POZOS:
		en.draw_circle(Territorio.en_el_mapa(marco, w), 5, Color("7fb6d6"))
	for r: Array in Abierto.RUINAS:
		var p := Territorio.en_el_mapa(marco, r[0])
		en.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color("e8b27a"))
		if (r[0] as Vector2).distance_to(r[1]) > Abierto.LARGO:
			en.draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), Color("ffd9a0"), false, 2.0)
	for v: Array in Abierto.VIVACS:
		var p := Territorio.en_el_mapa(marco, v[2])
		en.draw_circle(p, 11, Color(0.03, 0.06, 0.05, 0.85))
		en.draw_polyline(PackedVector2Array([p + Vector2(-7, 5), p + Vector2(0, -7), p + Vector2(7, 5), p + Vector2(-7, 5)]), Color("7fd6a4"), 2, true)
	for c in Abierto.CLAROS:
		en.draw_arc(Territorio.en_el_mapa(marco, c), 9, 0, TAU, 20, Color("8fd0a0"), 3, true)
	en.draw_rect(marco, Color(0, 0, 0, 0.5), false, 2)


func _hacer_mapa() -> ImageTexture:
	return Mundo.hacer_mapa(juego.mundo.datos, Selva.cara() if juego.mundo.selva != null else (&"abierto" if juego.mundo.abierto != null else juego.mundo.mapa))
