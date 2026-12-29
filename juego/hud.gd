class_name Hud
extends Lienzo
## Todo lo que se toca y se lee en pantalla. Maneja varios dedos a la vez.

signal boton(id: StringName)
signal rueda(id: StringName, pixeles: float)

const TINTA_MIRA := Color(0.04, 0.04, 0.04, 0.95)

var juego: Principal
var jugador: Jugador
var clima: Clima
var vida: Supervivencia
var blancos: Array[Blanco] = []

# Lo que escribe el juego y la pantalla muestra
var torreta := 0.0
var deriva := 0.0                ## positiva = derecha
var foco := 400.0                ## rueda de paralaje, en metros
var borroso := 0.0               ## píxeles de desenfoque
var distancia := -1.0            ## última lectura del láser; -1 = nada, -2 = fuera de alcance
var blanco_medido := 0           ## número del blanco de la última lectura; 0 = ninguno
var midiendo := false
var cargando := 0.0              ## 1 = recién disparado, 0 = lista
var recargando := 0.0            ## 1 = empezando a recargar, 0 = lista
var cargador := 0
var tiros: Array[StringName] = []    ## las del rifle, en orden; la última es la próxima en salir
var cargador_lleno := 5
var reserva := 0
var ayuda := false
var correccion_ideal := NAN
var derribados := 0
var record := 0
var guia := ""
var aviso := ""
var aviso_color := LETRA
var hoja := &""               ## qué está abierto encima: nada o menu
var inventario: Inventario
var fotos: Maquetas
var bulto_cerca: Inventario.Bulto
var energia_abierta := false
var puerta := &""                  ## ABRIR o CERRAR, si hay una al lado
var companero_cerca := false
var pase := {}                     ## lo que se está pasando ahora
var revisando := -1.0              ## de 0 a 1 mientras revisas a alguien
var patrullas: Patrullas
var con_guardias := true
var salida := &""                ## `llamar` por la radio, `abordar`, o nada
var pasos_cerca: Array[Vector3] = []   ## guardias que se oyen con el auricular
var guardias_a_la_vista: Array[Guardia] = []
var _golpe := 0.0                ## destello rojo al recibir un tiro
var _golpe_de := Vector3.ZERO    ## de dónde vino
var moviendose := false
var con_sonido := true
var a_la_vista: Array[Blanco] = []   ## blancos que el telémetro puede ver sin nada delante
var caidas := PackedFloat32Array()   ## corrección para 100, 200, 300 m...
var _aviso_tiempo := 0.0

# Lo que lee el juego
var palanca := Vector2.ZERO
var giro := Vector2.ZERO
var mantenido := &""             ## flecha que se mantiene apretada
var giro_libre := Vector2.ZERO   ## con el ojo: gira la cabeza, no el cuerpo
var carrera := false             ## sigue corriendo aunque sueltes el pulgar
var eligiendo := false           ## lista del acceso rápido abierta

var arma := &"rifle"
var apuntando := false
var agua_cerca := false
var puede_marchar := false
var marcha := false
var objetivo := -1.0              ## metros al objetivo de noche; -1 si no hay
var filo_cerca := false          ## hay un guardia de espaldas al alcance del cuchillo
var abertura := 0.0              ## radianes que se puede abrir el tiro de apoyo

var seguro := 0.0                  ## segundos para confirmar ABORTAR con otro toque
var canal := false                ## abierto el canal con Charlie Bravo
var ordenes := false              ## abierta la rueda de órdenes
var curar := false                ## el médico puede venir
var herido_cerca := false         ## uno de los tuyos en el suelo, al lado
var voz_quien := ""               ## lo último que dijeron por radio
var voz_texto := ""
var _voz_color := LETRA
var _voz_tiempo := 0.0
var _voz_urge := false

var _dedos := {}                 ## índice del dedo -> qué está tocando
var _palanca_centro := Vector2.ZERO
var _botones := {}               ## id -> Rect2
var _tarjeta: Array[Vector2] = []


func _ready() -> void:
	_preparar()


func avisar(texto: String, color := LETRA, segundos := 4.0) -> void:
	aviso = Operaciones.nombrar(texto)
	aviso_color = color
	_aviso_tiempo = segundos


## Lo que dice alguien de la escuadra o la base. Lo urgente tapa a lo demás.
func hablar(quien: String, texto: String, color: Color, urgente := false) -> void:
	if _voz_tiempo > 0.8 and _voz_urge and not urgente:
		return
	voz_quien = quien
	voz_texto = Operaciones.nombrar(texto)
	_voz_color = color
	_voz_urge = urgente
	_voz_tiempo = 2.4 + texto.length() * 0.055


func poner_tarjeta(filas: Array[Vector2]) -> void:
	_tarjeta = filas


## El círculo deja arriba una franja para las torretas, como en una mira de verdad.
func radio_mira() -> float:
	return (size.y - _margen.y - 104 - 16 - 20) * 0.5


func centro_mira() -> Vector2:
	return Vector2(size.x * 0.5, size.y - 20 - radio_mira())


func _process(delta: float) -> void:
	_aviso_tiempo -= delta
	if _aviso_tiempo <= 0.0:
		aviso = ""
	_golpe = maxf(0.0, _golpe - delta * 0.9)
	seguro = maxf(0.0, seguro - delta) if canal else 0.0
	_voz_tiempo -= delta
	if _voz_tiempo <= 0.0:
		voz_texto = ""
	_luz_arcos = move_toward(_luz_arcos, 1.0 if moviendose or tocando(&"aire") else 0.0, delta * 2.0)
	jugador.desvio = (centro_mira().y - size.y * 0.5) / size.y
	_ubicar_botones()
	queue_redraw()


func _ubicar_botones() -> void:
	var w := size.x
	var h := size.y
	var m := _margen
	_botones.clear()
	if jugador.vista == Jugador.Vista.VALLE:
		if hoja != &"":
			_ubicar_hoja()
			return
		_ubicar_valle()
		return
	_botones[&"salir"] = Rect2(m.x, m.y, 190, 92)
	_botones[&"medir"] = Rect2(m.x, h - m.y - 210, 210, 210)
	# Arriba: zoom a la izquierda, elevación al centro y deriva a la derecha
	if con_gafas():
		_botones[&"gafas"] = Rect2(w - m.x - 404, m.y + 150, 196, 62)
	var c := w * 0.5
	_botones[&"menos"] = Rect2(c - 640, m.y, 92, 92)
	_botones[&"mas"] = Rect2(c - 400, m.y, 92, 92)
	if jugador.vista == Jugador.Vista.TELEMETRO:
		_botones[&"mira_caja"] = Rect2(m.x, h - m.y - 320, 230, 92)
		return
	_botones[&"telemetro"] = Rect2(m.x, h - m.y - 320, 230, 92)
	_botones[&"ayuda"] = Rect2(m.x, m.y + 108, 190, 92)
	_botones[&"bajar"] = Rect2(c - 270, m.y, 92, 104)
	_botones[&"rueda_elevacion"] = Rect2(c - 172, m.y, 344, 104)
	_botones[&"subir"] = Rect2(c + 178, m.y, 92, 104)
	var d := minf(c + 330, w - m.x - 510)
	_botones[&"izquierda"] = Rect2(d, m.y, 92, 104)
	_botones[&"rueda_deriva"] = Rect2(d + 98, m.y, 314, 104)
	_botones[&"derecha"] = Rect2(d + 418, m.y, 92, 104)
	_botones[&"rueda_paralaje"] = Rect2(w - m.x - 190, m.y + 150, 190, 330)
	_botones[&"recargar"] = Rect2(w - m.x - 240, h - m.y - 354, 240, 88)
	_botones[&"disparar"] = Rect2(w - m.x - 240, h - m.y - 240, 240, 240)


## Los paneles van primero: sus botones mandan sobre lo que tapan.
func _ubicar_paneles() -> void:
	if energia_abierta:
		var marco := _marco_energia()
		_botones[&"energia_cerrar"] = Rect2(marco.end.x - 66, marco.position.y + 6, 60, 54)
		_botones[&"energia_panel"] = Rect2(marco.position + Vector2(14, 122), Vector2(marco.size.x - 28, 62))
		var i := 0
		for e: StringName in Energia.EQUIPOS:
			_botones[StringName("energia_" + e)] = Rect2(marco.position + Vector2(14, 250 + i * 66), Vector2(marco.size.x - 28, 58))
			i += 1
		_botones[&"panel_fondo"] = marco
	if juego != null and juego.trato != null:
		var marco := _marco_trato()
		_botones[&"trato_cerrar"] = Rect2(marco.end.x - 70, marco.position.y + 8, 62, 56)
		var filas := Escuadra.RECURSOS.size() + (1 if juego.trato.rol == &"operador_radio" else 0)
		for i in filas:
			var que: StringName = Escuadra.RECURSOS[i][0] if i < Escuadra.RECURSOS.size() else &"panel"
			var y := marco.position.y + 112 + i * 62
			if que != &"panel" or juego.trato.con_panel:
				_botones[StringName("pedir_" + que)] = Rect2(marco.end.x - 372, y, 172, 54)
			if que != &"panel" or not juego.trato.con_panel:
				_botones[StringName("dar_" + que)] = Rect2(marco.end.x - 188, y, 172, 54)
		_botones[&"trato_fondo"] = marco


func _marco_energia() -> Rect2:
	return Rect2(_margen.x - 6, _margen.y + 127, 424, 462)


func _marco_trato() -> Rect2:
	return Rect2(size.x * 0.5 - 420, 150, 840, 130 + 62 * (Escuadra.RECURSOS.size() + 1))


func _ubicar_valle() -> void:
	var w := size.x
	var h := size.y
	var m := _margen
	_ubicar_paneles()
	_botones[&"energia"] = Rect2(m.x - 6, m.y + 78, 400, 44)
	_botones[&"menu"] = Rect2(m.x - 6, m.y, 142, 72)
	_botones[&"radio"] = Rect2(m.x + 146, m.y, 236, 72)
	if canal:
		var marco := _marco_canal()
		_botones[&"radio_cerrar"] = Rect2(marco.end.x - 66, marco.position.y + 6, 60, 54)
		for i in CANAL.size():
			_botones[CANAL[i][0]] = Rect2(marco.position + Vector2(14, 66 + i * 74), Vector2(marco.size.x - 28, 66))
	# Debajo del clima: gafas, órdenes y médico
	var col := Rect2(w - m.x - 244, m.y + 190, 250, 62)
	if con_gafas():
		_botones[&"gafas"] = col
		col.position.y += 72
	if hay_escuadra():
		_botones[&"ordenes"] = col
		col.position.y += 72
	if herido_cerca:
		_botones[&"atender"] = col
	elif curar:
		_botones[&"curar"] = col
	if herido_cerca or curar:
		col.position.y += 72
	if companero_cerca:
		_botones[&"trato"] = col
	if ordenes and hay_escuadra():
		for i in ORDENES.size():
			_botones[ORDENES[i][0]] = Rect2(_centro_ordenes() + (ORDENES[i][2] as Vector2) * 172.0 - Vector2(82, 82), Vector2(164, 164))
	# Derecha: las dos ruedas grandes en la esquina y lo demás alrededor
	# Con un arma de apoyo, la rueda grande dispara y la chica apunta
	var apoyo := arma != &"rifle"
	_botones[&"fuego" if apoyo else &"mira"] = Rect2(w - m.x - 252, h - m.y - 246, 234, 234)
	_botones[&"telemetro"] = Rect2(w - m.x - 460, h - m.y - 184, 170, 170)
	_botones[&"mirar"] = Rect2(w - m.x - 382, h - m.y - 319, 110, 110)
	_botones[&"apuntar" if apoyo else &"aire"] = Rect2(w - m.x - 596, h - m.y - 112, 110, 110)
	_botones[&"agacharse"] = Rect2(w - m.x - 256, h - m.y - 456, 244, 76)
	_botones[&"acostarse"] = Rect2(w - m.x - 256, h - m.y - 364, 244, 76)
	# Izquierda: inclinarse, carrera, mochila y acceso rápido alrededor del pulgar
	if not energia_abierta:
		_botones[&"inclinar_izq"] = Rect2(m.x - 6, h - m.y - 456, 138, 78)
		_botones[&"inclinar_der"] = Rect2(m.x + 220, h - m.y - 456, 138, 78)
	var p := palanca_base()
	_botones[&"carrera"] = Rect2(p.x - 47, p.y - 202, 94, 124)
	_botones[&"mochila"] = Rect2(m.x + 316, h - m.y - 111, 106, 106)
	_botones[&"rapido_mas"] = Rect2(m.x + 440, h - m.y - 148, 118, 36)
	_botones[&"rapido"] = Rect2(m.x + 440, h - m.y - 111, 118, 106)
	_botones[&"recargar_valle"] = Rect2(w * 0.5 - 200, h - m.y - 56, 386, 50)
	if inventario.cargado(&"pistola") != null or inventario.cargado(&"larga") != null:
		_botones[&"arma"] = Rect2(w * 0.5 + 194, h - m.y - 56, 104, 50)
	if bulto_cerca != null:
		_botones[&"registrar"] = Rect2(w * 0.5 - 150, h - m.y - 140, 300, 66)
	if puerta != &"" and bulto_cerca == null:
		_botones[&"puerta"] = Rect2(w * 0.5 - 150, h - m.y - 140, 300, 66)
	if juego != null and juego.puede_acostarse():
		_botones[&"acostarse_cama"] = Rect2(w * 0.5 - 150, h - m.y - 216, 300, 66)
	if agua_cerca and not filo_cerca:
		_botones[&"llenar"] = Rect2(w - m.x - 640, h - m.y - 330, 220, 84)
	if filo_cerca:
		_botones[&"filo"] = Rect2(w - m.x - 640, h - m.y - 330, 220, 84)
	if puede_marchar or marcha:
		_botones[&"marcha"] = Rect2(w * 0.5 - 150, h - m.y - 230, 300, 66)
	if salida == &"abordar":
		_botones[salida] = Rect2(w * 0.5 - 190, h - m.y - 230, 380, 76)
	if eligiendo:
		var lista := opciones_rapidas()
		for i in lista.size():
			_botones[StringName("elegir_" + lista[i])] = Rect2(m.x + 440, h - m.y - 156 - (i + 1) * 78, 250, 72)


const CANAL: Array = [[&"radio_reportar", "REPORTAR ABATIDOS"], [&"radio_coordenadas", "PEDIR COORDENADAS"], [&"radio_extraccion", "PEDIR EXTRACCIÓN"], [&"radio_abortar", "ABORTAR MISIÓN"]]
const ORDENES: Array = [[&"orden_seguir", "SEGUIR", Vector2.UP], [&"orden_fuego", "FUEGO", Vector2.RIGHT], [&"orden_curar", "CURARME", Vector2.DOWN], [&"orden_mantener", "MANTENER", Vector2.LEFT]]

func con_gafas() -> bool:
	return not inventario.nocturnas.objetos.is_empty()


func hay_escuadra() -> bool:
	return juego != null and is_instance_valid(juego.escuadra)


func _marco_canal() -> Rect2:
	return Rect2(_margen.x - 6, _margen.y + 126, 424, 74 * CANAL.size() + 74)


func _centro_ordenes() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.47)


func palanca_base() -> Vector2:
	return Vector2(_margen.x + 173, size.y - _margen.y - 166)


## Lo que se puede usar sin abrir la mochila.
func opciones_rapidas() -> Array[StringName]:
	var lista: Array[StringName] = []
	for o in inventario.todo():
		if o.dato("hace") != null and not o.plegado and not lista.has(o.id) and lista.size() < 7:
			lista.append(o.id)
	return lista


const MENU: Array = [[&"seguir", "CONTINUAR"], [&"lluvia", "LLUVIA"], [&"sonido", "SONIDO"], [&"fps", "FLUIDEZ"], [&"escala", "RESOLUCIÓN"], [&"guardias", "TALIBANES"], [&"reiniciar", "EMPEZAR DE NUEVO"], [&"a_la_base", "VOLVER A LA BASE"]]

func _marco_hoja() -> Rect2:
	var medida := Vector2(620, 640) if hoja == &"abatido" else Vector2(620, 940)
	return Rect2((size - medida) * 0.5, medida)


func _ubicar_hoja() -> void:
	var marco := _marco_hoja()
	if hoja == &"abatido":
		_botones[&"reiniciar"] = Rect2(marco.position + Vector2(50, 268), Vector2(520, 100))
		_botones[&"guardias"] = Rect2(marco.position + Vector2(50, 388), Vector2(520, 100))
		_botones[&"a_la_base"] = Rect2(marco.position + Vector2(50, 508), Vector2(520, 100))
		return
	for i in MENU.size():
		_botones[MENU[i][0]] = Rect2(marco.position + Vector2(50, 112 + i * 101), Vector2(marco.size.x - 100, 88))


func _input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		if evento.pressed:
			_bajar_dedo(evento.index, evento.position)
		else:
			_levantar_dedo(evento.index)
	elif evento is InputEventScreenDrag:
		_arrastrar(evento.index, evento.position, evento.relative)


const FLECHAS: Array[StringName] = [&"subir", &"bajar", &"izquierda", &"derecha"]

func _bajar_dedo(dedo: int, donde: Vector2) -> void:
	for id: StringName in _botones:
		if (_botones[id] as Rect2).grow(_holgura(id)).has_point(donde):
			_dedos[dedo] = id
			if id in FLECHAS:
				mantenido = id
			boton.emit(id)
			return
	eligiendo = false
	if ordenes:
		# Un toque afuera cierra la rueda
		ordenes = false
		_dedos[dedo] = &"nada"
		return
	if hoja != &"":
		_dedos[dedo] = &"nada"
	elif jugador.vista == Jugador.Vista.VALLE and donde.x < size.x * 0.42 and not _dedos.values().has(&"palanca"):
		_dedos[dedo] = &"palanca"
		_palanca_centro = donde
		palanca = Vector2.ZERO
	else:
		_dedos[dedo] = &"vista"


func _holgura(id: StringName) -> float:
	return 3.0 if id in FLECHAS or String(id).begins_with("r") or String(id).begins_with("elegir") or id == &"mochila" else 10.0


func tocando(id: StringName) -> bool:
	return _dedos.values().has(id)


func _levantar_dedo(dedo: int) -> void:
	var que: StringName = _dedos.get(dedo, &"")
	_dedos.erase(dedo)
	if que == &"palanca":
		palanca = Vector2.ZERO
	elif que == mantenido:
		mantenido = &""


func _arrastrar(dedo: int, donde: Vector2, cuanto: Vector2) -> void:
	var que: StringName = _dedos.get(dedo, &"")
	match que:
		&"palanca":
			var va := donde - _palanca_centro
			palanca = (va / 125.0).limit_length(1.0)
			# Más allá del borde, hacia arriba, se fija la carrera
			if va.y < -178.0 and absf(va.x) < 120.0:
				carrera = true
			elif va.y > 45.0:
				carrera = false
		&"mirar":
			giro_libre += cuanto
		&"vista":
			giro += cuanto
		&"rueda_elevacion", &"rueda_deriva":
			rueda.emit(que, cuanto.x)
		&"rueda_paralaje":
			rueda.emit(que, -cuanto.y)


## Al cambiar de vista cambian los botones: ningún dedo debe seguir mandando.
func soltar_todo() -> void:
	for dedo: int in _dedos.keys():
		_dedos[dedo] = &"nada"
	palanca = Vector2.ZERO
	giro = Vector2.ZERO
	giro_libre = Vector2.ZERO
	mantenido = &""
	eligiendo = false


# --- Dibujo ---------------------------------------------------------------

func _draw() -> void:
	if _botones.is_empty():
		return
	match jugador.vista:
		Jugador.Vista.VALLE:
			_dibujar_valle()
		Jugador.Vista.MIRA:
			_dibujar_mira()
		Jugador.Vista.TELEMETRO:
			_dibujar_telemetro()
	if jugador.con_lente():
		_dibujar_golpe()
	var con_mira := jugador.vista == Jugador.Vista.MIRA
	if guia != "" and jugador.con_lente():
		_cartel(guia, Vector2(size.x * 0.5, centro_mira().y - radio_mira() + 78 if con_mira else _margen.y + 154.0), 30 if con_mira else 32, LETRA)
	if aviso != "" and hoja != &"":
		_cartel(aviso, Vector2(size.x * 0.5, _marco_hoja().end.y + 58), 34, aviso_color)
	_voz()
	if aviso != "" and hoja == &"":
		_cartel(aviso, Vector2(size.x * 0.5, centro_mira().y - radio_mira() * 0.55 if jugador.con_lente() else size.y * 0.27), 40, aviso_color)


func _dibujar_valle() -> void:
	# Solo se marcan los blancos que ya encontró el láser. No dicen la distancia
	var camara := jugador.camara_activa()
	for i in blancos.size():
		var b := blancos[i]
		if not b.en_pie or not b.detectado or camara.is_position_behind(b.centro()):
			continue
		var p := camara.unproject_position(b.centro()) - Vector2(0, 34)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, 14), p + Vector2(-11, -4), p + Vector2(11, -4)]), LED)
		_texto(str(i + 1), p - Vector2(0, 26), 30, LETRA, true)
	# Mochilas tiradas cerca, con los metros que faltan
	for b in inventario.bultos:
		if b.mueble != &"":
			continue
		var metros := b.lugar.distance_to(jugador.global_position)
		if metros > 70.0 or metros < 2.6 or camara.is_position_behind(b.lugar):
			continue
		var p := camara.unproject_position(b.lugar + Vector3(0, 0.75, 0))
		draw_circle(p, 23, Color(0.09, 0.11, 0.13, 0.78))
		draw_arc(p, 23, 0, TAU, 32, Color(HUESO, 0.6), 2, true)
		Iconos.mochila(self, p, 13, HUESO)
		_texto("%d m" % ceili(metros), p + Vector2(0, 38), 21, LETRA, true)
	_avisos_guardias()
	_dibujar_golpe()
	_cruz_pequena(size * 0.5, abertura)
	_barra_superior()
	if canal:
		_canal()
	elif not energia_abierta:
		_panel_cuerpo()
	_columna_escuadra()
	_arcos()
	_palanca()
	_accion(&"agacharse", "AGACHARSE", Iconos.agachado, jugador.postura == Jugador.Postura.AGACHADO)
	_accion(&"acostarse", "ACOSTARSE", Iconos.acostado, jugador.postura == Jugador.Postura.ACOSTADO)
	if not energia_abierta:
		_inclinar(&"inclinar_izq", "Inclinarse Izq.", -1.0)
		_inclinar(&"inclinar_der", "Inclinarse Der.", 1.0)
	_circulo(&"mirar", "MIRAR", 21)
	Iconos.ojo(self, _centro(&"mirar") - Vector2(0, 12), 25, HUESO)
	if arma == &"rifle":
		_circulo(&"aire", "", 20)
		_texto("AGUANTAR", _centro(&"aire") - Vector2(0, 12), 20, LETRA)
		_texto("AIRE", _centro(&"aire") + Vector2(0, 14), 20, LETRA)
	else:
		_circulo(&"apuntar", "APUNTAR", 20)
		Iconos.reticula(self, _centro(&"apuntar") - Vector2(0, 13), 23, DORADO if apuntando else HUESO)
	_circulo(&"telemetro", "TELÉMETRO", 25)
	Iconos.binoculares(self, _centro(&"telemetro") - Vector2(0, 18), 38, HUESO)
	if arma == &"rifle":
		_circulo(&"mira", "MIRA", 34)
		Iconos.reticula(self, _centro(&"mira") - Vector2(0, 22), 50, HUESO)
	else:
		_circulo(&"fuego", "FUEGO", 34)
		_foto(inventario.cargado(arma).id, Rect2(_centro(&"fuego") - Vector2(76, 70), Vector2(152, 92)))
	_abajo()
	if energia_abierta:
		_panel_energia()
	if juego.trato != null:
		_panel_trato()
	if not pase.is_empty():
		_anillo_pase()
	if ordenes:
		_rueda_ordenes()
	if hoja == &"menu":
		_hoja_menu()
	elif hoja == &"abatido":
		_hoja_abatido()


func _centro(id: StringName) -> Vector2:
	return (_botones[id] as Rect2).get_center() if _botones.has(id) else Vector2(-900, -900)


## Rayas de señal, de 0 a 5. El terreno la tapa: en lo hondo se pierde.
func senal() -> int:
	return ceili(juego.senal / 20.0) if juego.senal >= 8.0 else 0


# --- Escuadra, gafas y radio ---------------------------------------------------

func _voz() -> void:
	if voz_texto == "" or hoja != &"":
		return
	# En una línea si cabe entre los paneles; si no, en dos
	var tam := 30
	var sangria := _ancho(voz_quien + ":  ", tam)
	var lineas: Array[String] = [""]
	for palabra in voz_texto.split(" "):
		if lineas.size() == 1 and sangria + _ancho(lineas[0] + " " + palabra, tam) > 860.0:
			lineas.append(palabra)
		else:
			lineas[-1] = (lineas[-1] + " " + palabra).strip_edges()
	var ancho := 0.0
	for l in lineas:
		ancho = maxf(ancho, sangria + _ancho(l, tam))
	var alto := 50.0 + 36.0 * (lineas.size() - 1)
	var y := _margen.y + 147 if jugador.vista == Jugador.Vista.VALLE else size.y - _margen.y - 1 - alto
	if juego.trato != null:
		y = _marco_trato().end.y + 12
	draw_style_box(_caja_estilo(Color(0.04, 0.05, 0.06, 0.80), 10), Rect2(size.x * 0.5 - ancho * 0.5 - 22, y, ancho + 44, alto))
	var x := size.x * 0.5 - ancho * 0.5
	_texto_en(voz_quien + ":", Vector2(x, y + 25), tam, _voz_color)
	for i in lineas.size():
		_texto_en(lineas[i], Vector2(x + sangria, y + 25 + i * 36), tam, LETRA)


func _canal() -> void:
	var marco := _marco_canal()
	_panel(marco)
	_panel(marco)
	_texto_en("CHARLIE BRAVO", marco.position + Vector2(18, 35), 28, Escuadra.VOZ[&"base"])
	var s := juego.senal
	_texto_der("%d %%" % roundi(s), marco.position + Vector2(marco.size.x - 76, 35), 28, LED if s < 30.0 else (AMBAR if s < 55.0 else VERDE))
	if not _botones.has(&"radio_cerrar"):
		return
	_texto("×", _centro(&"radio_cerrar"), 42, HUESO)
	var faltan := juego.caidos() - juego.reportados
	for fila: Array in CANAL:
		_panel(_botones[fila[0]], tocando(fila[0]))
		if fila[0] == &"radio_abortar":
			if seguro > 0.0:
				draw_style_box(_caja_estilo(Color(LED, 0.30), 10), _botones[fila[0]])
			_texto("TOCA OTRA VEZ" if seguro > 0.0 else fila[1], _centro(fila[0]), 27, LETRA if seguro > 0.0 else (LED if s >= 30.0 else APAGADO))
			continue
		_texto(fila[1] + (" (%d)" % faltan if fila[0] == &"radio_reportar" and faltan > 0 else ""), _centro(fila[0]), 27, LETRA if s >= 30.0 else APAGADO)


func _columna_escuadra() -> void:
	if _botones.has(&"gafas"):
		_boton_gafas()
	if _botones.has(&"ordenes"):
		var caja: Rect2 = _botones[&"ordenes"]
		_panel(caja, ordenes)
		_texto_en("ÓRDENES", caja.position + Vector2(20, 31), 26, LETRA)
		# Un punto por compañero: verde bien, ámbar golpeado, rojo en el suelo
		for i in juego.escuadra.gente.size():
			var c: Companero = juego.escuadra.gente[i]
			Iconos.persona(self, Vector2(caja.end.x - 28 - (juego.escuadra.gente.size() - 1 - i) * 34, caja.position.y + 31), 13, LED if not c.en_forma() else (AMBAR if c.vida < 60.0 else VERDE))
	if _botones.has(&"trato"):
		_panel(_botones[&"trato"], true)
		_texto("DAR / PEDIR", _centro(&"trato"), 26, LETRA)
	for par: Array in [[&"atender", "ATENDER"], [&"curar", "MÉDICO (%d)" % (juego.escuadra.curas if hay_escuadra() else 0)]]:
		if _botones.has(par[0]):
			var caja: Rect2 = _botones[par[0]]
			_panel(caja, true)
			Iconos.maletin(self, caja.position + Vector2(36, 31), 15, LETRA)
			_texto_en(par[1], caja.position + Vector2(66, 31), 26, LETRA)


## Panel solar, cargador y qué se está cargando.
func _panel_energia() -> void:
	var e := juego.energia
	var marco := _marco_energia()
	_panel(marco)
	_panel(marco)
	_texto_en("ENERGÍA", marco.position + Vector2(18, 34), 28, LETRA)
	var b := inventario.bateria()
	_texto_der("%02d:%02d" % [int(juego.campana.hora()), int(fposmod(juego.campana.hora() * 60.0, 60.0))], marco.position + Vector2(marco.size.x - 76, 34), 26, APAGADO)
	_texto("×", _centro(&"energia_cerrar"), 42, HUESO)
	var y := marco.position.y + 88
	if inventario.panel.objetos.is_empty():
		_texto_en("Sin panel solar", Vector2(marco.position.x + 18, y), 25, AMBAR)
	else:
		_texto_en("%s W" % decimal(e.entra), Vector2(marco.position.x + 18, y), 28, VERDE if e.entra > 0.05 else APAGADO)
		_texto_der("+%s %%/min" % decimal(e.ritmo), Vector2(marco.end.x - 20, y), 28, VERDE if e.ritmo > 0.05 else APAGADO)
	_panel(_botones[&"energia_panel"], tocando(&"energia_panel"))
	_texto("PANEL: " + {Energia.Modo.MOCHILA: "EN LA MOCHILA", Energia.Modo.AL_SOL: "AL SOL", Energia.Modo.CUBIERTO: "TAPADO"}[e.modo], _centro(&"energia_panel"), 26, LETRA)
	y = marco.position.y + 218
	_texto_en("Cargador", Vector2(marco.position.x + 18, y), 25, APAGADO)
	_texto_der("No llevas" if b == null else "%d %% • %s Wh" % [roundi(b.estado), decimal(b.estado / 100.0 * (b.dato("wh") as float))], Vector2(marco.end.x - 20, y), 26, AMBAR if b == null or b.estado < 15.0 else LETRA)
	for cual: StringName in Energia.EQUIPOS:
		var id := StringName("energia_" + cual)
		var caja: Rect2 = _botones[id]
		var pct: float = vida.get(Energia.EQUIPOS[cual][0])
		_panel(caja, e.enchufado[cual])
		_texto_en(Energia.EQUIPOS[cual][3], caja.position + Vector2(18, 29), 25, LETRA)
		_texto("CARGANDO" if e.enchufado[cual] and pct < 99.5 and b != null and b.estado > 0.0 else ("CONECTADO" if e.enchufado[cual] else "SUELTO"), Vector2(caja.position.x + 226, caja.get_center().y), 21, VERDE if e.enchufado[cual] else APAGADO)
		_texto_der("%d %%" % roundi(pct), Vector2(caja.end.x - 16, caja.get_center().y), 25, LED if pct < 15.0 else LETRA)


## DAR y PEDIR con el compañero que tienes al lado.
func _panel_trato() -> void:
	var c := juego.trato
	var marco := _marco_trato()
	_panel(marco)
	_panel(marco)
	_texto_en(Escuadra.NOMBRE[c.rol].to_upper(), marco.position + Vector2(26, 38), 32, Escuadra.VOZ[c.rol])
	_texto("×", _centro(&"trato_cerrar"), 44, HUESO)
	var x := marco.position.x + 26
	_texto_en("Él lleva", Vector2(x + 230, marco.position.y + 88), 22, APAGADO)
	_texto_en("Tú", Vector2(x + 350, marco.position.y + 88), 22, APAGADO)
	for i in Escuadra.RECURSOS.size() + 1:
		var y := marco.position.y + 139 + i * 62
		var que: StringName = Escuadra.RECURSOS[i][0] if i < Escuadra.RECURSOS.size() else &"panel"
		if que == &"panel" and c.rol != &"operador_radio":
			break
		_texto_en("Panel solar" if que == &"panel" else Escuadra.RECURSOS[i][1], Vector2(x, y), 26, LETRA)
		if que == &"panel":
			_texto_en("1" if c.con_panel else "0", Vector2(x + 250, y), 27, HUESO)
			_texto_en("0" if inventario.panel.objetos.is_empty() else "1", Vector2(x + 356, y), 27, HUESO)
		else:
			_texto_en(decimal(c.cosas[que]) if que == &"energia" else str(roundi(c.cosas[que])), Vector2(x + 250, y), 27, HUESO if c.cosas[que] > juego.escuadra.reserva(c, que) else APAGADO)
			_texto_en(decimal(juego.escuadra.tienes(c, que)) if que == &"energia" else str(roundi(juego.escuadra.tienes(c, que))), Vector2(x + 356, y), 27, HUESO)
		for par: Array in [["pedir_", "PEDIR"], ["dar_", "DAR"]]:
			var id := StringName(par[0] + que)
			if _botones.has(id):
				_panel(_botones[id], tocando(id))
				_texto(par[1], _centro(id), 26, LETRA)


## Lo que toma un par de segundos: un anillo con su letrero.
func _anillo_pase() -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.5 + 130)
	draw_circle(c, 46, Color(0.03, 0.04, 0.05, 0.75))
	draw_arc(c, 38, 0, TAU, 48, Color(HUESO, 0.3), 7, true)
	draw_arc(c, 38, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - (pase.falta as float) / Escuadra.TARDA_EL_PASE), 48, AMBAR, 7, true)
	_texto(pase.texto, c + Vector2(0, 74), 26, LETRA, true)


func _boton_gafas() -> void:
	var caja: Rect2 = _botones[&"gafas"]
	_panel(caja, juego.nocturna)
	var y := caja.get_center().y
	Iconos.binoculares(self, Vector2(caja.position.x + 34, y), 14, Colores.VERDE if juego.nocturna else LETRA)
	_texto_en("NVG" if caja.size.x < 220.0 else "NOCTURNA", Vector2(caja.position.x + 60, y), 26, LETRA)
	Iconos.pila(self, Vector2(caja.end.x - 32, y), 16, LED if vida.pila_gafas <= 15.0 else LETRA, vida.pila_gafas / 100.0)


func _rueda_ordenes() -> void:
	var c := _centro_ordenes()
	draw_circle(c, 272, Color(0.03, 0.04, 0.05, 0.42))
	for i in ORDENES.size():
		var id: StringName = ORDENES[i][0]
		if not _botones.has(id):
			continue
		var puesta := (id == &"orden_mantener" and juego.escuadra.espera) or (id == &"orden_seguir" and not juego.escuadra.espera)
		var p := _centro(id)
		draw_circle(p, 82, Color(0.17, 0.15, 0.10, 0.95) if puesta else Color(0.10, 0.095, 0.085, 0.93))
		draw_arc(p, 80, 0, TAU, 64, DORADO if puesta else Color(HUESO, 0.5), 4 if puesta else 2.5, true)
		_texto(ORDENES[i][1], p - Vector2(0, 10 if id == &"orden_fuego" or id == &"orden_curar" else 0), 25, LETRA)
		if id == &"orden_fuego":
			_texto("LIBRE" if juego.escuadra.fuego_libre else "SI NOS VEN", p + Vector2(0, 20), 21, AMBAR if juego.escuadra.fuego_libre else APAGADO)
		elif id == &"orden_curar":
			_texto("quedan %d" % juego.escuadra.curas, p + Vector2(0, 20), 21, APAGADO)


## La radio, con su señal y su batería. Late en verde cuando ya puede llamar al helicóptero.
func _boton_radio() -> void:
	if not _botones.has(&"radio"):
		return
	var caja: Rect2 = _botones[&"radio"]
	var lista := salida == &"llamar"
	_panel(caja, tocando(&"radio"))
	if lista:
		var late := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.006)
		draw_rect(caja, Color(VERDE_RADIO, 0.20 + 0.25 * late))
		draw_rect(caja.grow(2), Color(VERDE_RADIO, 0.5 + 0.5 * late), false, 3)
	Iconos.radio(self, caja.position + Vector2(27, 39), 22, LETRA)
	_texto_en("RADIO" if not lista else "LLAMAR", caja.position + Vector2(52, 36), 25, LETRA)
	var poca := vida.pila_radio <= 15.0
	Iconos.senal(self, caja.position + Vector2(164, 34), 16, LETRA if juego.senal >= 30.0 else LED, senal())
	Iconos.pila(self, caja.position + Vector2(208, 36), 17, LED if poca else LETRA, vida.pila_radio / 100.0)


const VERDE_RADIO := Color("6fbf5a")

func _barra_superior() -> void:
	var m := _margen
	if _botones.has(&"menu"):
		var caja: Rect2 = _botones[&"menu"]
		_panel(caja, tocando(&"menu"))
		Iconos.menu(self, caja.position + Vector2(32, 36), 13, LETRA)
		_texto("MENÚ", caja.position + Vector2(90, 36), 27, LETRA)
	_boton_radio()
	# Pila del telémetro, casco y chaleco: solo cambian de color si algo anda mal
	Iconos.binoculares(self, Vector2(m.x + 16, m.y + 98), 14, LETRA if vida.pila > 15.0 else LED)
	Iconos.pila(self, Vector2(m.x + 64, m.y + 99), 19, LETRA if vida.pila > 15.0 else LED, vida.pila / 100.0)
	# Sol y cargador portátil: se toca para ver la energía
	var bateria := inventario.bateria()
	var ritmo := juego.energia.ritmo
	var sol := Color("e8c35a") if ritmo > 0.02 else Color(0.75, 0.77, 0.77, 0.45)
	draw_circle(Vector2(m.x + 184, m.y + 99), 6.5, sol)
	for k in 8:
		var a := Vector2.from_angle(TAU * k / 8.0)
		draw_line(Vector2(m.x + 184, m.y + 99) + a * 9.5, Vector2(m.x + 184, m.y + 99) + a * 13.5, sol, 2.2, true)
	_texto_en("+%s %%/min" % decimal(ritmo) if ritmo > 0.02 else "PANEL", Vector2(m.x + 206, m.y + 99), 20, APAGADO, true)
	if bateria != null:
		_texto_en("PB %d %%" % roundi(bateria.estado), Vector2(m.x + 318, m.y + 99), 20, LED if bateria.estado < 15.0 else APAGADO, true)
	if juego.energia.destello > 0.6:
		draw_circle(Vector2(m.x + 300, m.y + 99), 6, AMBAR)
	var gris := Color(0.75, 0.77, 0.77, 0.55)
	Iconos.casco(self, Vector2(m.x + 112, m.y + 98), 13, AZUL if vida.humedad > 0.5 else gris)
	var carga := inventario.carga()
	Iconos.chaleco(self, Vector2(m.x + 146, m.y + 98), 14, LED if carga > 1.0 else (AMBAR if carga > 0.85 else gris))
	_brujula()
	var linea := "%sPosición: Cota %s m" % [guia + " • " if guia != "" else "", miles(cota())]
	var ancho := _ancho(linea, 25) + 40
	_panel(Rect2(size.x * 0.5 - ancho * 0.5, m.y + 90, ancho, 48))
	_texto(linea, Vector2(size.x * 0.5, m.y + 114), 25, LETRA)
	# Blancos, balas y clima
	var derecha := size.x - m.x + 6
	_panel(Rect2(derecha - 270, m.y + 4, 270, 106))
	if objetivo >= 0.0:
		_texto_der("OBJETIVO: %s km" % decimal(objetivo / 1000.0), Vector2(derecha - 20, m.y + 40), 28, NARANJA if objetivo < 2060.0 else LETRA)
	elif juego.en_encargo():
		_texto_der("ABATIDOS: %d" % juego.caidos(), Vector2(derecha - 20, m.y + 40), 32, LETRA)
	else:
		_texto_der("BLANCOS: %d / %d" % [derribados, blancos.size()], Vector2(derecha - 20, m.y + 40), 34, LETRA)
	_texto_der("BALAS: %d / %d" % [cargador, reserva], Vector2(derecha - 20, m.y + 82), 28, HUESO)
	var tiempo := clima.texto()
	var largo := _ancho(tiempo, 23) + 80
	_panel(Rect2(derecha - largo, m.y + 126, largo, 48))
	Iconos.nube(self, Vector2(derecha - largo + 33, m.y + 150), 16, LETRA, clima.lluvia != Clima.Lluvia.NADA)
	_texto_der(tiempo, Vector2(derecha - 18, m.y + 150), 23, LETRA)


## Metros sobre el nivel del mar. El Mirador queda a unos 1420.
func cota() -> int:
	return roundi(jugador.position.y + 1347.0)


const RUMBOS := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}

## Rumbo hacia donde mira, en grados: 0 es el norte y crecen hacia el este.
func rumbo() -> float:
	return fposmod(-rad_to_deg(jugador.guinada + jugador.mirada.x), 360.0)


## Brújula: grados y puntos cardinales en orden, cada 15 grados, con el rumbo actual al centro.
func _brujula() -> void:
	var c := Vector2(size.x * 0.5, _margen.y + 38)
	var medio := 400.0
	var por_grado := 7.4
	var fondo := Color(0.12, 0.14, 0.16, 0.42)
	var nada := Color(fondo, 0.0)
	for lado: float in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([c + Vector2(0, -32), c + Vector2(lado * medio * 0.6, -32), c + Vector2(lado * medio * 0.6, 32), c + Vector2(0, 32)]), PackedColorArray([fondo, fondo, fondo, fondo]))
		draw_polygon(PackedVector2Array([c + Vector2(lado * medio * 0.6, -32), c + Vector2(lado * medio * 1.12, -32), c + Vector2(lado * medio * 1.12, 32), c + Vector2(lado * medio * 0.6, 32)]), PackedColorArray([fondo, nada, nada, fondo]))
	var ahora := rumbo()
	var g := ceili((ahora - medio / por_grado) / 5.0) * 5
	while g <= ahora + medio / por_grado:
		var x := (g - ahora) * por_grado
		var luz := 1.0 - smoothstep(medio * 0.62, medio, absf(x))
		var grado := posmod(g, 360)
		var p := c + Vector2(x, 4)
		if RUMBOS.has(grado):
			_texto(RUMBOS[grado], p, 34, Color(LETRA, luz))
		elif grado % 15 == 0:
			_texto("%03d" % grado, p, 27, Color(APAGADO, luz))
		else:
			draw_circle(p, 2.4, Color(APAGADO, luz * 0.8))
		g += 5
	draw_colored_polygon(PackedVector2Array([c + Vector2(-11, -34), c + Vector2(11, -34), c + Vector2(0, -19)]), LETRA)
	if objetivo >= 0.0:
		# Rombo naranja: el punto de tiro mientras caminas; después, el objetivo
		var a: Vector2 = Operaciones.PUNTO_DE_TIRO if objetivo > 2060.0 else Operaciones.JEFE
		var d := a - Vector2(jugador.position.x, jugador.position.z)
		var x := clampf(rad_to_deg(angle_difference(deg_to_rad(ahora), atan2(d.x, -d.y))) * por_grado, -medio, medio)
		draw_colored_polygon(PackedVector2Array([c + Vector2(x, 20), c + Vector2(x + 9, 30), c + Vector2(x, 40), c + Vector2(x - 9, 30)]), NARANJA)


## Colores de la silueta: gris mientras todo está bien.
static func zonas(v: Supervivencia, carga: float) -> Dictionary:
	var bien := Color(0.50, 0.52, 0.52)
	var torso := bien if v.temperatura >= 35.9 and v.temperatura <= 37.6 else v.color_temperatura()
	var late := 0.55 + 0.45 * maxf(0.0, Supervivencia.latido(v.fase))
	var d := {
		"brazos": bien.lerp(Supervivencia.COLOR_AVISO, smoothstep(0.1, 0.6, v.brazos_mal())),
		"piernas": bien.lerp(Supervivencia.COLOR_AVISO, smoothstep(0.1, 0.5, v.piernas_mal(carga))).lerp(Supervivencia.COLOR_MAL, smoothstep(0.7, 1.0, v.piernas_mal(carga))),
		"corazon": Color(0.86, 0.36, 0.24, late)}
	# Una zona herida manda sobre lo demás
	for z: StringName in Supervivencia.ZONAS:
		var sano: Color = torso
		if String(z).begins_with("brazo"):
			sano = d.brazos
		elif String(z).begins_with("pierna"):
			sano = d.piernas
		d[z] = sano if v.zonas[z] > (Supervivencia.ZONAS[z][1] as float) * 0.96 and not v.sangra.has(z) else color_zona(v, z)
	return d


static func color_zona(v: Supervivencia, z: StringName) -> Color:
	if v.sangra.get(z, 0) == Supervivencia.Sangra.GRAVE:
		return LED
	var parte: float = v.zonas[z] / Supervivencia.ZONAS[z][1]
	var c := Supervivencia.COLOR_BIEN.lerp(Supervivencia.COLOR_AVISO, smoothstep(0.95, 0.6, parte))
	return c.lerp(Supervivencia.COLOR_MAL, smoothstep(0.6, 0.15, parte))


## Silueta, temperatura, pulso y lo básico, todo de un vistazo.
func _panel_cuerpo() -> void:
	var carga := inventario.carga()
	var caja := Rect2(_margen.x - 6, _margen.y + 127, 424, 286)
	_panel(caja)
	Iconos.silueta(self, caja.position + Vector2(67, 122), 202, zonas(vida, carga))
	var x := caja.position.x + 131
	var y := caja.position.y + 33
	var grados := "%s °C " % decimal(vida.temperatura)
	_texto_en(grados, Vector2(x, y), 30, LETRA)
	_texto_en("• " + vida.texto_temperatura(), Vector2(x + _ancho(grados, 30) + 4, y), 30, vida.color_temperatura())
	_electro(Rect2(x, caja.position.y + 56, 272, 80), vida.fase, vida.color_pulso())
	_texto_en("PULSO: %d lpm • %s" % [roundi(vida.pulso), vida.texto_pulso()], Vector2(x, caja.position.y + 151), 24, vida.color_pulso())
	draw_line(Vector2(x, caja.position.y + 174), Vector2(caja.end.x - 20, caja.position.y + 174), BORDE, 1)
	for i in 3:
		var fila: Array = [[vida.descanso, Color("8fb274"), Iconos.cama], [vida.agua, AZUL, Iconos.gota], [vida.comida, TAN, Iconos.muslo]][i]
		var px := x + i * 95.0
		var color := Supervivencia.color_barra(fila[0], fila[1])
		(fila[2] as Callable).call(self, Vector2(px + 12, caja.position.y + 200), 12.0, color)
		_texto_en("%d%%" % roundi(fila[0]), Vector2(px + 31, caja.position.y + 200), 24, LETRA)
		draw_rect(Rect2(px, caja.position.y + 217, 80, 6), Color(1, 1, 1, 0.20))
		draw_rect(Rect2(px, caja.position.y + 217, 80 * (fila[0] as float) / 100.0, 6), color)
	draw_line(Vector2(caja.position.x + 18, caja.position.y + 239), Vector2(caja.end.x - 20, caja.position.y + 239), BORDE, 1)
	y = caja.position.y + 262
	_texto_en("CARGA:", Vector2(caja.position.x + 18, y), 23, APAGADO)
	_texto_en("%s kg" % decimal(inventario.kilos()), Vector2(caja.position.x + 24 + _ancho("CARGA:", 23), y), 24, LED if carga > 1.0 else LETRA)
	var fin := caja.end.x - 20
	var oido := "%s %d m" % [vida.texto_ruido(), roundi(vida.alcance_ruido())]
	_texto_der(oido, Vector2(fin, y), 24, vida.color_ruido())
	fin -= _ancho(oido, 24) + 24
	if jugador.entre_matas:
		var franja := Rect2(caja.position.x, caja.end.y + 8, 268, 40)
		_panel(franja)
		_texto("ENTRE LA MALEZA", franja.get_center(), 22, Colores.VERDE)
	Iconos.parlante(self, Vector2(fin, y), 13, vida.color_ruido(), 1 if vida.ruido < 0.3 else (2 if vida.ruido < 0.6 else 3))
	_texto_der("OÍDO:", Vector2(fin - 20, y), 23, APAGADO)


var _luz_arcos := 0.0

## Dos arcos junto al operador: piernas a la izquierda, aire a la derecha. Se esconden si están llenos.
func _arcos() -> void:
	var c := size * 0.5 + Vector2(0, 100)
	var r := 411.0
	for lado: float in [-1.0, 1.0]:
		var valor := vida.piernas if lado < 0.0 else vida.aire
		var luz := clampf(maxf(_luz_arcos, (99.5 - valor) * 0.4), 0.0, 1.0)
		if luz < 0.02:
			continue
		var desde := deg_to_rad(35.6)
		var hasta := deg_to_rad(8.7)
		if lado < 0.0:
			desde = PI - desde
			hasta = PI - hasta
		var color := LETRA if valor > 30.0 else (AMBAR if valor > 12.0 else LED)
		for borde: float in [r - 6.0, r + 6.0]:
			draw_arc(c, borde, desde, hasta, 24, Color(LETRA, 0.45 * luz), 1.5, true)
		draw_arc(c, r, desde, lerpf(desde, hasta, valor / 100.0), 24, Color(color, luz), 8, true)
		var p := c + Vector2(lado * 362, 178)
		if lado < 0.0:
			_texto_der("PIERNAS", p + Vector2(-44, -10), 24, Color(LETRA, luz), true)
			_texto_der("(ESTAMINA)", p + Vector2(-40, 15), 20, Color(APAGADO, luz), true)
		else:
			_texto_en("BRAZOS", p + Vector2(44, -10), 24, Color(LETRA, luz), true)
			_texto_en("(PULSO/AIRE)", p + Vector2(40, 15), 20, Color(APAGADO, luz), true)


func _palanca() -> void:
	var centro := _palanca_centro if tocando(&"palanca") else palanca_base()
	# Cápsula de carrera, encima del borde
	var capsula := Rect2(centro.x - 47, centro.y - 202, 94, 160)
	draw_style_box(_borde_capsula(carrera), capsula)
	Iconos.chevrones(self, centro - Vector2(0, 170), 17, LETRA, 3 if carrera else (1 if not tocando(&"palanca") else 2))
	var puede := vida.puede_correr(inventario.carga())
	Iconos.corredor(self, centro - Vector2(0, 126), 20, NARANJA if puede else Color(APAGADO, 0.5))
	_texto("FIJADA" if carrera else "SPRINT", centro - Vector2(0, 90), 21, NARANJA if carrera else LETRA)
	draw_circle(centro, 125, Color(0.10, 0.11, 0.12, 0.44))
	draw_arc(centro, 125, 0, TAU, 72, Color(1, 1, 1, 0.38), 3, true)
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]:
		var lado := Vector2(-eje.y, eje.x)
		draw_colored_polygon(PackedVector2Array([centro + eje * 106, centro + eje * 92 + lado * 13, centro + eje * 92 - lado * 13]), Color(1, 1, 1, 0.72))
	var mando := centro + (Vector2(0, -0.3) if carrera else palanca) * 84
	draw_circle(mando, 52, Color(NARANJA, 0.45) if carrera else Color(0.55, 0.56, 0.55, 0.42 if palanca == Vector2.ZERO else 0.7))
	draw_arc(mando, 52, 0, TAU, 48, Color(1, 1, 1, 0.45), 3, true)


func _borde_capsula(encendida: bool) -> StyleBoxFlat:
	var clave := ["capsula", encendida]
	if not _estilos.has(clave):
		var e := StyleBoxFlat.new()
		e.bg_color = Color(0.30, 0.17, 0.09, 0.72) if encendida else Color(0.20, 0.21, 0.21, 0.55)
		e.border_color = NARANJA if encendida else Color(1, 1, 1, 0.34)
		e.set_border_width_all(2)
		e.set_corner_radius_all(46)
		_estilos[clave] = e
	return _estilos[clave]


func _inclinar(id: StringName, texto: String, lado: float) -> void:
	if not _botones.has(id):
		return
	var caja: Rect2 = _botones[id]
	_panel(caja, jugador.ladeo == lado)
	var c := caja.position + Vector2(caja.size.x * 0.5, 28)
	draw_colored_polygon(PackedVector2Array([c + Vector2(lado * 11, 0), c + Vector2(-lado * 10, -12), c + Vector2(-lado * 10, 12)]), LETRA)
	_texto(texto, caja.position + Vector2(caja.size.x * 0.5, 58), 21, LETRA)


## Mochila, acceso rápido, munición y lo que haya para registrar.
func _abajo() -> void:
	if not _botones.has(&"mochila"):
		return
	var caja: Rect2 = _botones[&"mochila"]
	_panel(caja, tocando(&"mochila"))
	Iconos.mochila(self, caja.get_center() - Vector2(0, 14), 27, HUESO)
	_texto("MOCHILA", caja.get_center() + Vector2(0, 35), 21, LETRA)
	var arriba: Rect2 = _botones[&"rapido_mas"]
	caja = _botones[&"rapido"]
	_panel(arriba.merge(caja), eligiendo)
	draw_line(Vector2(arriba.position.x + 2, arriba.end.y), arriba.end - Vector2(2, 0), BORDE, 1)
	_texto("Uso rápido", arriba.get_center() - Vector2(13, 0), 19, APAGADO)
	var f := Vector2(arriba.end.x - 17, arriba.get_center().y)
	draw_colored_polygon(PackedVector2Array([f + Vector2(-8, 6), f + Vector2(8, 6), f + Vector2(0, -8)]), LETRA)
	var cual := inventario.rapido
	var hay := inventario.cuantos(cual)
	_foto(cual, Rect2(caja.position + Vector2(8, 4), Vector2(caja.size.x - 16, 70)), 1.0 if hay > 0 else 0.3)
	_texto("%s ×%d" % [CORTOS.get(cual, "?"), hay], Vector2(caja.get_center().x, caja.end.y - 17), 20, LETRA if hay > 0 else Color(LETRA, 0.4))
	for id: StringName in _botones:
		if String(id).begins_with("elegir_"):
			var opcion := StringName(String(id).trim_prefix("elegir_"))
			caja = _botones[id]
			_panel(caja, opcion == cual)
			_foto(opcion, Rect2(caja.position + Vector2(8, 6), Vector2(64, caja.size.y - 12)))
			_texto_en("%s ×%d" % [CORTOS.get(opcion, "?"), inventario.cuantos(opcion)], caja.position + Vector2(84, caja.size.y * 0.5), 25, LETRA)
	caja = _botones[&"recargar_valle"]
	_panel(caja, tocando(&"recargar_valle"))
	var y := caja.get_center().y
	var datos: Dictionary = Armeria.ARMAS[inventario.cargado(arma).id]
	var puesto: String = datos.breve
	if tiros.is_empty():
		puesto += " VACÍO"
	elif datos.tipos.size() > 1:
		var bala := (Objeto.BALAS[tiros.back()].nombre as String).to_upper()
		puesto = "%s %s" % [datos.breve, bala] if bala.length() < 11 and arma == &"rifle" else bala
	_texto_max("RECARGANDO" if recargando > 0.0 else puesto, Vector2(caja.position.x + 68, y), 22, AMBAR if recargando > 0.0 else APAGADO, 124)
	_texto("%d / %d" % [cargador, reserva], Vector2(caja.get_center().x + 8, y), 34, LED if cargador == 0 else LETRA)
	_texto("CERROJO" if arma == &"rifle" else ("SEGUIDO" if datos.seguido else ("CORREDERA" if datos.has("despues") else "TIRO")), Vector2(caja.end.x - 62, y), 22, APAGADO)
	for px: float in [caja.position.x + 136, caja.end.x - 122]:
		draw_line(Vector2(px, caja.position.y + 11), Vector2(px, caja.end.y - 11), BORDE, 1)
	if recargando > 0.0:
		draw_rect(Rect2(caja.position + Vector2(8, caja.size.y - 6), Vector2((caja.size.x - 16) * (1.0 - recargando), 4)), AMBAR)
	if _botones.has(&"arma"):
		# La que saldría al tocar
		var lista: Array[StringName] = [&"rifle"]
		for otra: StringName in [&"larga", &"pistola"]:
			if inventario.cargado(otra) != null:
				lista.append(otra)
		caja = _botones[&"arma"]
		_panel(caja, tocando(&"arma"))
		_foto(inventario.cargado(lista[(lista.find(arma) + 1) % lista.size()]).id, Rect2(caja.position + Vector2(6, 4), caja.size - Vector2(32, 8)))
		Iconos.chevrones(self, Vector2(caja.end.x - 15, y), 8, HUESO, 1)
	if _botones.has(&"llenar"):
		_panel(_botones[&"llenar"], true)
		Iconos.gota(self, _centro(&"llenar") - Vector2(76, 0), 20, LETRA)
		_texto("LLENAR", _centro(&"llenar") + Vector2(24, 0), 28, LETRA)
	if _botones.has(&"filo"):
		_panel(_botones[&"filo"], true)
		_foto(inventario.filo.objetos[0].id, Rect2(_centro(&"filo") - Vector2(100, 38), Vector2(200, 46)))
		_texto("EN SILENCIO", _centro(&"filo") + Vector2(0, 25), 21, LETRA)
	if _botones.has(&"marcha"):
		_panel(_botones[&"marcha"], marcha)
		_texto("TIEMPO NORMAL" if marcha else "MARCHA ×4", (_botones[&"marcha"] as Rect2).get_center(), 28, NARANJA if marcha else LETRA)
	if _botones.has(&"abordar"):
		draw_style_box(_caja_estilo(Color("3f6a34"), 10), _botones[salida])
		_texto("SUBIR", _centro(salida), 34, LETRA)
	if _botones.has(&"puerta"):
		_panel(_botones[&"puerta"], true)
		_texto("%s PUERTA" % puerta, _centro(&"puerta"), 28, LETRA)
	if _botones.has(&"acostarse_cama"):
		_panel(_botones[&"acostarse_cama"], true)
		_texto("DORMIR 1 HORA", _centro(&"acostarse_cama"), 28, LETRA)
	if _botones.has(&"registrar"):
		_panel(_botones[&"registrar"], true)
		var que := "REGISTRAR"
		if bulto_cerca.cuerpo != &"":
			que = "REVISAR" if bulto_cerca.por_revisar() else "ABRIR"
		elif bulto_cerca.mueble != &"":
			que = (bulto_cerca.dentro.nombre as String).to_upper()
		_texto("CANCELAR" if revisando >= 0.0 else que, (_botones[&"registrar"] as Rect2).get_center(), 30, LETRA)
		if revisando >= 0.0:
			var c := (_botones[&"registrar"] as Rect2).get_center() - Vector2(0, 110)
			draw_circle(c, 52, Color(0.03, 0.04, 0.05, 0.75))
			draw_arc(c, 44, 0, TAU, 48, Color(HUESO, 0.3), 8, true)
			draw_arc(c, 44, -PI * 0.5, -PI * 0.5 + TAU * revisando, 48, AMBAR, 8, true)
			_texto("?", c, 40, LETRA)


const CORTOS := {&"botella": "Botella", &"snack": "Frutos secos", &"chocolate": "Chocolate", &"galletas": "Galletas", &"carne_seca": "Carne seca", &"lata": "Lata", &"purificador": "Filtro", &"analgesico": "Analgésico", &"desinfectante": "Desinfect.", &"primeros_auxilios": "Primeros aux.", &"botella_sucia": "Sin purificar", &"agua_sucia": "Sin purificar", &"colchoneta": "Colchoneta", &"colchon_inflable": "Colchón", &"saco": "Saco", &"agua": "Agua", &"racion": "Ración", &"barrita": "Barrita", &"botiquin": "Botiquín", &"kit_medico": "Kit médico", &"venda": "Venda", &"torniquete": "Torniquete", &"pila": "Pilas", &"pila_aa": "Pilas AA", &"manta": "Manta", &"abrigo": "Abrigo"}

func _foto(id: StringName, caja: Rect2, luz := 1.0) -> void:
	var region := fotos.region_de(id)
	if id == &"agua":  # Una sola cantimplora
		region.size.x *= 0.5
	var factor := minf(caja.size.x / region.size.x, caja.size.y / region.size.y)
	draw_texture_rect_region(fotos.get_texture(), Rect2(caja.get_center() - region.size * factor * 0.5, region.size * factor), region, Color(1, 1, 1, luz))


func _accion(id: StringName, texto: String, icono: Callable, encendido: bool) -> void:
	if not _botones.has(id):
		return
	var caja: Rect2 = _botones[id]
	_panel(caja, encendido or _dedos.values().has(id))
	icono.call(self, Vector2(caja.position.x + 46, caja.get_center().y), 25.0, DORADO if encendido else HUESO)
	_texto(texto, Vector2(caja.position.x + 82 + (caja.size.x - 94) * 0.5, caja.get_center().y), 27, LETRA)


func _circulo(id: StringName, texto: String, tam: int) -> void:
	if not _botones.has(id):
		return
	var r := (_botones[id] as Rect2).size.x * 0.5
	var c := _centro(id)
	draw_circle(c, r, Color(0.22, 0.21, 0.18, 0.92) if _dedos.values().has(id) else Color(0.10, 0.095, 0.085, 0.88))
	draw_arc(c, r - 2, 0, TAU, 72, HUESO if id == &"mira" else Color(HUESO, 0.42), 5 if id == &"mira" else 3, true)
	if texto != "":
		_texto(texto, c + Vector2(0, r * 0.52), tam, LETRA)


func _fondo_hoja(titulo: String) -> Rect2:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.04, 0.55))
	var marco := _marco_hoja()
	_panel(marco)
	_panel(marco)
	_texto(titulo, marco.position + Vector2(marco.size.x * 0.5, 62), 38, LETRA)
	return marco


func _hoja_menu() -> void:
	_fondo_hoja("PAUSA")
	for fila: Array in MENU:
		if not _botones.has(fila[0]):
			return
		var caja: Rect2 = _botones[fila[0]]
		var texto: String = fila[1]
		if fila[0] == &"lluvia":
			texto = "CIELO: %s" % Clima.NOMBRE[clima.cielo]
		elif fila[0] == &"guardias":
			texto += ": %s" % ("SÍ" if con_guardias else "NO")
		elif fila[0] == &"sonido":
			texto += ": %s" % ("SÍ" if con_sonido else "NO")
		elif fila[0] == &"fps":
			texto += ": %d FPS" % Principal.fps
		elif fila[0] == &"escala":
			texto += ": %d %%" % roundi(Principal.escala * 100.0)
		elif fila[0] == &"a_la_base" and Operaciones.LISTA[Principal.campana.operacion].guardias:
			texto = "ABANDONAR EL ENCARGO"
		_panel(caja, fila[0] == &"seguir" or _dedos.values().has(fila[0]))
		_texto(Operaciones.nombrar(texto), caja.get_center(), 30, LETRA)


func _hoja_abatido() -> void:
	var marco := _fondo_hoja("TE ABATIERON")
	var medio := marco.position.x + marco.size.x * 0.5
	_texto("Acércate acostado, con la lluvia a favor,", Vector2(medio, marco.position.y + 140), 28, APAGADO)
	_texto("y cambia de sitio después de cada tiro.", Vector2(medio, marco.position.y + 180), 28, APAGADO)
	for fila: Array in [[&"reiniciar", "REINTENTAR"], [&"guardias", "TALIBANES: %s" % ("SÍ" if con_guardias else "NO")], [&"a_la_base", "VOLVER A LA BASE"]]:
		if _botones.has(fila[0]):
			_panel(_botones[fila[0]], fila[0] == &"reiniciar")
			_texto(fila[1], _centro(fila[0]), 30, LETRA)


func recibir_golpe(de: Vector3) -> void:
	_golpe = 1.0
	_golpe_de = de


## Borde rojo al recibir un tiro, más fuerte del lado de donde vino.
func _dibujar_golpe() -> void:
	var fijo := 0.35 * (1.0 - smoothstep(10.0, 40.0, vida.salud))
	var luz := maxf(_golpe * 0.75, fijo)
	if luz < 0.01:
		return
	var rojo := Color(0.62, 0.06, 0.03, luz)
	var nada := Color(rojo, 0.0)
	var a := 210.0
	for franja: Array in [
			[Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, a), Vector2(0, a)], [Vector2(0, size.y), Vector2(size.x, size.y), Vector2(size.x, size.y - a), Vector2(0, size.y - a)],
			[Vector2(0, 0), Vector2(0, size.y), Vector2(a, size.y), Vector2(a, 0)], [Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(size.x - a, size.y), Vector2(size.x - a, 0)]]:
		draw_polygon(PackedVector2Array(franja), PackedColorArray([rojo, rojo, nada, nada]))
	if _golpe > 0.02:
		_flecha_hacia(_golpe_de, 250.0, Color(LED, _golpe), 0.30, 16)


## Arco alrededor del centro que señala una dirección del valle.
func _flecha_hacia(de: Vector3, radio: float, color: Color, medio_arco: float, grueso: float) -> void:
	var a := atan2(de.x, -de.z) + jugador.guinada + jugador.mirada.x - PI * 0.5
	draw_arc(size * 0.5, radio, a - medio_arco, a + medio_arco, 20, color, grueso, true)


## Quién sospecha y desde dónde: ámbar mientras duda, rojo cuando ya te vio.
func _avisos_guardias() -> void:
	var camara := jugador.camara_activa()
	# Pasos que se oyen con el auricular: solo el lado, no la distancia
	for p in pasos_cerca:
		_flecha_hacia(p - jugador.global_position, 178.0, Color(HUESO, 0.35), 0.10, 4)
	for g in patrullas.guardias:
		if not g.en_pie:
			continue
		var alerta := g.estado == Guardia.Estado.ALERTA
		var de := g.global_position - jugador.global_position
		if alerta or g.sospecha > 12.0:
			var color := LED if alerta else AMBAR
			_flecha_hacia(de, 205.0, Color(color, 0.85 if alerta else 0.25 + g.sospecha * 0.006), 0.05 + 0.13 * g.sospecha / 100.0, 9)
		if camara.is_position_behind(g.centro()):
			continue
		var p := camara.unproject_position(g.global_position + Vector3(0, 2.25, 0))
		if g.marcado:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(-10, -22), p + Vector2(10, -22)]), AMBAR)
			_texto("%s m" % miles(roundi(de.length())), p - Vector2(0, 38), 22, LETRA, true)
		elif g.visto:
			# Lo que señala el observador o la base: hueca, y con los metros solo si está cerca
			var claro := Color(HUESO, 0.9 if de.length() < 700.0 else 0.55)
			draw_polyline(PackedVector2Array([p + Vector2(0, -6), p + Vector2(-9, -20), p + Vector2(9, -20), p + Vector2(0, -6)]), claro, 2.5, true)
			if de.length() < 500.0:
				_texto("%d m" % roundi(de.length()), p - Vector2(0, 36), 20, claro, true)
		if de.length() < 320.0 and (alerta or g.estado == Guardia.Estado.SOSPECHA or g.estado == Guardia.Estado.BUSCA) and g.hay_linea(camara.global_position):
			_texto("!" if alerta else "?", p - Vector2(0, 70 if g.marcado or g.visto else 26), 44, LED if alerta else AMBAR, true)


func _dibujar_mira() -> void:
	var c := centro_mira()
	var r := radio_mira()
	# Todo negro menos el círculo
	var ancho := size.length()
	draw_arc(c, r + ancho * 0.5, 0, TAU, 128, NEGRO, ancho)
	draw_arc(c, r - 5, 0, TAU, 128, Color(0, 0, 0, 0.35), 16, true)
	draw_arc(c, r, 0, TAU, 128, Color("2c2c2c"), 5, true)
	_reticula(c, r)
	_lectura(c, r)
	_panel_izquierdo()
	_panel_superior()
	_panel_derecho()


## Telémetro: ventana ancha, poco aumento y marcas rojas. Sirve para barrer el valle y encontrar blancos.
func _dibujar_telemetro() -> void:
	var c := centro_mira()
	var medio := Vector2(minf(size.x * 0.5 - _margen.x - 250, 640), radio_mira())
	var ventana := Rect2(c - medio, medio * 2.0)
	var marco := StyleBoxFlat.new()
	marco.draw_center = false
	marco.border_color = NEGRO
	marco.set_border_width_all(1600)
	marco.set_corner_radius_all(1600 + 90)
	marco.corner_detail = 16
	draw_style_box(marco, ventana.grow(1600))
	var camara := jugador.camara_activa()
	for b in a_la_vista:
		var p := camara.unproject_position(b.centro())
		if not ventana.has_point(p):
			continue
		var medida := Blanco.ALTO_REAL / b.centro().distance_to(jugador.ojos()) / Balistica.MIL * pixeles_por_mil()
		_esquinas(p, Vector2(maxf(medida * 0.5, 22), maxf(medida * 0.8, 28)), 12, 4)
	for g in guardias_a_la_vista:
		var p := camara.unproject_position(g.centro())
		if ventana.has_point(p):
			var medida := 1.8 / g.centro().distance_to(jugador.ojos()) / Balistica.MIL * pixeles_por_mil()
			_esquinas(p, Vector2(maxf(medida * 0.4, 18), maxf(medida * 0.7, 26)), 9, 4, AMBAR)
	_esquinas(c, Vector2(74, 54), 26, 5)
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + eje * 8, c + eje * 26, LED, 3, true)
	_lectura(c, radio_mira())
	if blanco_medido > 0 and distancia > 0.0 and not midiendo:
		_cartel("Blanco %d" % blanco_medido, c + Vector2(0, radio_mira() * 0.70 - 72), 30, LED)
	_boton_caja(&"salir", "SALIR", false)
	if _botones.has(&"gafas"):
		_boton_gafas()
	_boton_caja(&"mira_caja", "MIRA", false)
	_boton_redondo(&"medir", "MEDIR", Color("7a1f14"))
	_selector_zoom()


func _esquinas(c: Vector2, medio: Vector2, largo: float, grueso: float, color := LED) -> void:
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var e := c + Vector2(medio.x * sx, medio.y * sy)
			for capa: Array in [[Color(0, 0, 0, 0.45), grueso + 4.0], [color, grueso]]:
				draw_line(e + Vector2(grueso * 0.5 * sx, 0), e - Vector2(largo * sx, 0), capa[0], capa[1])
				draw_line(e + Vector2(0, grueso * 0.5 * sy), e - Vector2(0, largo * sy), capa[0], capa[1])


func pixeles_por_mil() -> float:
	return size.y * 0.5 / tan(jugador.campo() * 0.5) * Balistica.MIL


## Tres reglas en metros, de 100 en 100:
##  - hacia arriba, el alto: la base de la placa en el centro, y su borde superior marca la distancia
##  - hacia los lados, el ancho: un canto en el centro, y el otro marca la distancia
##  - hacia abajo, la caída: dónde pega la bala a cada distancia con la torreta como está ahora
func _reticula(c: Vector2, r: float) -> void:
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + eje * 14, c + eje * r, TINTA_MIRA, 2.5, true)
		draw_line(c + eje * r * 0.93, c + eje * r, TINTA_MIRA, 9)
	draw_circle(c, 3.0, LED)
	var alto := PackedFloat32Array()
	var ancho := PackedFloat32Array()
	var caida := PackedFloat32Array()
	for i in caidas.size():
		var d := (i + 1) * 100.0
		alto.append(Blanco.ALTO_REAL / d / Balistica.MIL)
		ancho.append(Blanco.ANCHO_REAL / d / Balistica.MIL)
		caida.append(caidas[i] - torreta)
	_regla(c, r, Vector2.UP, alto)
	_regla(c, r, Vector2.RIGHT, ancho)
	_regla(c, r, Vector2.LEFT, ancho)
	_regla(c, r, Vector2.DOWN, caida)


func _regla(c: Vector2, r: float, eje: Vector2, mils: PackedFloat32Array) -> void:
	var ppm := pixeles_por_mil()
	var ultima := INF
	var ultimo_texto := INF
	var vertical := eje.x == 0.0
	var hueco := 30.0 if vertical else 66.0
	for i in mils.size():
		var x := mils[i] * ppm
		# De lejos las rayas se juntan: pasados los 1000 m quedan solo las de 500 en 500
		var redonda := i < 10 or (i + 1) % 5 == 0 or eje == Vector2.DOWN
		if x < 22.0 or x > r * 0.88 or absf(x - ultima) < 11.0 or not redonda:
			continue
		ultima = x
		var p := c + eje * x
		var con_texto := absf(x - ultimo_texto) >= hueco and x > 24.0
		# La lectura del láser tapa el pie de la regla de caída
		if eje == Vector2.DOWN and x > r * 0.56 and x < r * 0.84:
			con_texto = false
		var cruz := Vector2(-eje.y, eje.x) * (17.0 if con_texto else 9.0)
		draw_line(p - cruz, p + cruz, TINTA_MIRA, 2.5, true)
		if con_texto:
			ultimo_texto = x
			_texto(str((i + 1) * 100), p + (Vector2(48, 0) if vertical else Vector2(0, 32)), 23, TINTA_MIRA)


func _lectura(c: Vector2, r: float) -> void:
	var texto := "- - - -"
	if midiendo:
		texto = "· · ·"
	elif distancia == -2.0:
		texto = "SIN ECO"
	elif distancia >= 0.0:
		texto = "%s m" % miles(roundi(distancia))
	var p := c + Vector2(0, r * 0.70)
	var fondo := Rect2(p - Vector2(150, 38), Vector2(300, 76))
	draw_style_box(_caja_estilo(Color(0, 0, 0, 0.72), 16), fondo)
	_texto(texto, p, 48, LED)


func _panel_izquierdo() -> void:
	_boton_caja(&"salir", "SALIR", false)
	if _botones.has(&"gafas"):
		_boton_gafas()
	_boton_caja(&"telemetro", "TELÉMETRO", false)
	_boton_caja(&"ayuda", "AYUDA", ayuda)
	# Tarjeta de tiro: distancia y corrección
	var arriba := _margen.y + 222
	var x := _margen.x
	var filas := _tarjeta.size()
	var alto := (size.y - _margen.y - 334 - arriba - 54) / maxf(filas, 1)
	alto = minf(alto, 48.0)
	draw_style_box(_caja_estilo(Color("efe2c6"), 10), Rect2(x, arriba, 250, 46 + alto * filas + 8))
	_texto("metros", Vector2(x + 70, arriba + 24), 24, Color("6b5a40"))
	_texto("torreta", Vector2(x + 180, arriba + 24), 24, Color("6b5a40"))
	for i in filas:
		var y := arriba + 46 + alto * (i + 0.5)
		var cerca := distancia > 0.0 and i == _fila_cercana()
		if cerca:
			draw_rect(Rect2(x + 6, y - alto * 0.5, 238, alto), DORADO)
		_texto(miles(roundi(_tarjeta[i].x)), Vector2(x + 70, y), 30, Colores.TINTA)
		_texto(decimal(_tarjeta[i].y), Vector2(x + 180, y), 30, Colores.TINTA)
	_boton_redondo(&"medir", "MEDIR", Color("7a1f14"))


func _fila_cercana() -> int:
	var mejor := 0
	for i in _tarjeta.size():
		if absf(_tarjeta[i].x - distancia) < absf(_tarjeta[mejor].x - distancia):
			mejor = i
	return mejor


func _selector_zoom() -> void:
	_boton_caja(&"menos", "−", false)
	_boton_caja(&"mas", "+", false)
	var zoom := (_botones[&"menos"] as Rect2).get_center().lerp((_botones[&"mas"] as Rect2).get_center(), 0.5)
	_texto("%d×" % int(jugador.zoom()), zoom, 42, LETRA)


func _panel_superior() -> void:
	_selector_zoom()
	_flecha(&"bajar", Vector2.DOWN)
	_flecha(&"subir", Vector2.UP)
	_flecha(&"izquierda", Vector2.LEFT)
	_flecha(&"derecha", Vector2.RIGHT)
	_dial(&"rueda_elevacion", torreta * 0.6, false, decimal(torreta), "elevación")
	var lado := "" if absf(deriva) < 0.05 else ("D " if deriva > 0 else "I ")
	_dial(&"rueda_deriva", deriva * 0.6, false, lado + decimal(absf(deriva)), "deriva")
	if ayuda and not is_nan(correccion_ideal):
		_texto("Pon " + decimal(correccion_ideal), Vector2(size.x - _margen.x - 95, _margen.y + 150 + 360), 34, DORADO)


func _panel_derecho() -> void:
	_dial(&"rueda_paralaje", log(foco) * 6.0, true, "%s m" % miles(roundi(foco)), "paralaje")
	# Balas: las del cargador dibujadas, y las de reserva en número
	var caja: Rect2 = _botones[&"recargar"]
	var y := caja.position.y - 58
	var x := caja.position.x
	for i in cargador_lleno:
		_bala(Vector2(x + 14 + i * 26, y), i < cargador, Objeto.BALAS[tiros[cargador - 1 - i]].punta if i < cargador and tiros.size() == cargador else DORADO)
	_texto("%d / %d" % [cargador, reserva], Vector2(caja.end.x - 48, y), 34, LETRA)
	_boton_caja(&"recargar", "RECARGAR", cargador == 0 and recargando <= 0.0)
	if recargando > 0.0:
		draw_rect(Rect2(caja.position + Vector2(16, caja.size.y - 14), Vector2((caja.size.x - 32) * (1.0 - recargando), 6)), DORADO)
	_boton_redondo(&"disparar", "FUEGO", Color("b3271a"))
	var espera := maxf(cargando, recargando)
	if espera > 0.0:
		var fuego: Rect2 = _botones[&"disparar"]
		draw_circle(fuego.get_center(), fuego.size.x * 0.5, Color(0, 0, 0, 0.6))
		draw_arc(fuego.get_center(), fuego.size.x * 0.5 - 8, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - espera), 48, LETRA, 8, true)


func _bala(c: Vector2, llena: bool, punta := DORADO) -> void:
	var color := DORADO if llena else Color(1, 1, 1, 0.16)
	draw_rect(Rect2(c.x - 7, c.y - 8, 14, 30), color)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -11), c + Vector2(-3, -25), c + Vector2(3, -25), c + Vector2(7, -11)]), punta if llena else color)


## Rueda estriada: las estrías corren cuando gira, como en una torreta de verdad.
func _dial(id: StringName, fase: float, vertical: bool, valor: String, nombre: String) -> void:
	var caja: Rect2 = _botones[id]
	draw_style_box(_caja_estilo(Color("2f2f2f") if _dedos.values().has(id) else Color("1f1f1f"), 18), caja)
	var largo := caja.size.y if vertical else caja.size.x
	var paso := 0.15
	var k := ceili((-1.35 - fase) / paso)
	while fase + k * paso < 1.35:
		var a := fase + k * paso
		var en := sin(a) * largo * 0.49 + largo * 0.5
		var luz := Color(LETRA, 0.10 + 0.34 * cos(a))
		if vertical:
			var y := caja.position.y + largo - en
			draw_line(Vector2(caja.position.x + 8, y), Vector2(caja.position.x + 44, y), luz, 3)
			draw_line(Vector2(caja.end.x - 44, y), Vector2(caja.end.x - 8, y), luz, 3)
		else:
			var x := caja.position.x + en
			draw_line(Vector2(x, caja.position.y + 5), Vector2(x, caja.position.y + 21), luz, 3)
			draw_line(Vector2(x, caja.end.y - 21), Vector2(x, caja.end.y - 5), luz, 3)
		k += 1
	var c := caja.get_center()
	if vertical:
		_texto(valor, c - Vector2(0, 14), 30 if valor.length() < 7 else 27, LETRA, true)
		_texto(nombre, c + Vector2(0, 22), 23, Color(LETRA, 0.65), true)
	else:
		_texto(valor, c - Vector2(0, 12), 44, LETRA, true)
		_texto(nombre, c + Vector2(0, 24), 21, Color(LETRA, 0.65), true)


func _flecha(id: StringName, hacia: Vector2) -> void:
	var caja: Rect2 = _botones[id]
	draw_style_box(_caja_estilo(Color("3b3b3b") if _dedos.values().has(id) else Color("1f1f1f"), 18), caja)
	var c := caja.get_center()
	var lado := Vector2(-hacia.y, hacia.x)
	draw_colored_polygon(PackedVector2Array([c + hacia * 20, c - hacia * 16 + lado * 26, c - hacia * 16 - lado * 26]), LETRA)


## Con un arma de apoyo, la cruz se abre tanto como se puede abrir el tiro.
func _cruz_pequena(c: Vector2, abre := 0.0) -> void:
	var hueco := 6.0 + abre * size.y / deg_to_rad(jugador.camara_activa().fov)
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + eje * hueco, c + eje * (hueco + 10), Color(1, 1, 1, 0.8), 3, true)


func _boton_redondo(id: StringName, texto: String, color: Color) -> void:
	var caja: Rect2 = _botones[id]
	var c := caja.get_center()
	var r := caja.size.x * 0.5
	var tocado := _dedos.values().has(id)
	draw_circle(c, r, Color(color.lightened(0.25) if tocado else color, 0.92))
	draw_arc(c, r, 0, TAU, 64, Color(LETRA, 0.8), 5, true)
	_texto(texto, c, int(r * 0.42), LETRA)


func _boton_caja(id: StringName, texto: String, encendido: bool) -> void:
	var caja: Rect2 = _botones[id]
	draw_style_box(_caja_estilo(DORADO if encendido else Color("1f1f1f"), 18), caja)
	_texto(texto, caja.get_center(), (34 if texto.length() < 8 else 32) if texto.length() > 1 else 60, Colores.TINTA if encendido else LETRA)


func _cartel(texto: String, c: Vector2, tam: int, color: Color) -> void:
	var fuente := get_theme_default_font()
	var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_style_box(_caja_estilo(Color(0.04, 0.04, 0.04, 0.78), 16), Rect2(c - Vector2(ancho * 0.5 + 26, tam * 0.82), Vector2(ancho + 52, tam * 1.64)))
	_texto(texto, c, tam, color)
