class_name Hud
extends Lienzo
## Todo lo que se toca y se lee en pantalla. Maneja varios dedos a la vez.

signal boton(id: StringName)
signal rueda(id: StringName, pixeles: float)
signal soltado(id: StringName)    ## al levantar el dedo de un botón que se mantiene

const TINTA_MIRA := Color(0.04, 0.04, 0.04, 0.95)

var juego: Principal
var jugador: Jugador
var clima: Clima
var vida: Supervivencia
var blancos: Array[Blanco] = []

# Lo que escribe el juego y la pantalla muestra
var torreta := 0.0
var deriva := 0.0                ## positiva = derecha
var distancia := -1.0            ## última lectura del láser; -1 = nada, -2 = al cielo, -3 = hay algo, pero más lejos de lo que mide
var blanco_medido := 0           ## número del blanco de la última lectura; 0 = ninguno
var midiendo := false
var cargando := 0.0              ## 1 = recién disparado, 0 = lista
var recargando := 0.0            ## 1 = empezando a recargar, 0 = lista
var cargador: int:               ## las que hay en el arma que llevas en la mano
	get:
		return balas_de(arma).x
var tiros: Array[StringName] = []    ## las del rifle, en orden; la última es la próxima en salir
var cargador_lleno: int:
	get:
		return balas_de(arma).y
var reserva: int:
	get:
		return balas_de(arma).z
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
var medir_abierto := false        ## la ayuda de la mira con escala
var cuerpo_abierto := false       ## el panel con la silueta y la temperatura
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
var caido_cerca := false         ## hay un caído que puedes arrastrar
var arrastrando := false
var derribando := -1.0             ## de 0 a 1 mientras neutralizas a alguien; -1 = no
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
var _alto_voz := 0.0

var _dedos := {}                 ## índice del dedo -> qué está tocando
var _marcada := &""              ## la seña bajo el dedo
var _desde := Vector2.ZERO
var _abre := 0.0                 ## la rueda abriéndose, de 0 a 1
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
## Falso si lo urgente que está en pantalla no lo deja salir.
func hablar(quien: String, texto: String, color: Color, urgente := false) -> bool:
	if _voz_tiempo > 0.8 and _voz_urge and not urgente:
		return false
	voz_quien = quien
	voz_texto = Operaciones.nombrar(texto)
	_voz_color = color
	_voz_urge = urgente
	_voz_tiempo = 2.4 + texto.length() * 0.055
	return true


func voz_puesta() -> bool:
	return _voz_tiempo > 0.0


## La única cuenta de balas de la pantalla: las del cargador, las que caben y las de reserva.
## La leen la mira, las tarjetas de arriba y el cuadro del arma en la mano.
func balas_de(ranura: StringName) -> Vector3i:
	var o := inventario.cargado(ranura) if inventario != null else null
	return Vector3i.ZERO if o == null else Vector3i(o.balas, o.caben(), inventario.balas(ranura))


## Siempre igual: «3/5» es el cargador, y «RES. 8» lo que llevas aparte.
static func texto_cargador(b: Vector3i) -> String:
	return "%d/%d" % [b.x, b.y]


static func texto_reserva(b: Vector3i) -> String:
	return "RES. %d" % b.z


func poner_tarjeta(filas: Array[Vector2]) -> void:
	_tarjeta = filas


## Con el rifle de precisión en la cara: los mismos botones de siempre y, por el ocular, la vista aumentada.
func con_mira() -> bool:
	return jugador.vista == Jugador.Vista.MIRA


## Mirando por la que trae la escala para medir a ojo.
func con_escala() -> bool:
	return con_mira() and inventario.puesto.mira == Reticula.CON_ESCALA


## La mira deja ver el mundo alrededor del lente. La ventana del telémetro ocupa casi todo el alto.
func radio_mira() -> float:
	if jugador.vista == Jugador.Vista.MIRA:
		return size.y * juego.vista_mira.radio * 0.5
	return (size.y - _margen.y - 104 - 16 - 20) * 0.5


func centro_mira() -> Vector2:
	if jugador.vista == Jugador.Vista.MIRA:
		return juego.vista_mira.centro()
	return Vector2(size.x * 0.5, size.y - 20 - radio_mira())


## El de ahora mismo: al encarar sube con el arma, y con el tiro salta.
func radio_vivo() -> float:
	return juego.vista_mira.hueco.z if con_mira() else radio_mira()


func _process(delta: float) -> void:
	_aviso_tiempo -= delta
	if _aviso_tiempo <= 0.0:
		aviso = ""
	_golpe = maxf(0.0, _golpe - delta * 0.9)
	_dio_hace += delta
	seguro = maxf(0.0, seguro - delta) if canal else 0.0
	_voz_tiempo -= delta
	if _voz_tiempo <= 0.0:
		voz_texto = ""
	_luz_arcos = move_toward(_luz_arcos, 1.0 if moviendose or tocando(&"aire") else 0.0, delta * 2.0)
	_abre = move_toward(_abre, 1.0 if ordenes else 0.0, delta / 0.13)
	_abre_rueda = move_toward(_abre_rueda, 1.0 if rueda_de != &"" else 0.0, delta / 0.12)
	_sostener(delta)
	_motivos = vida.motivos() if hoja == &"" else ([] as Array[Dictionary])
	jugador.desvio = (centro_mira().y - size.y * 0.5) / size.y
	_ubicar_botones()
	_poner_minimapa()
	_aclarar()
	queue_redraw()


## La opacidad que elegiste para cada botón, hecha en el material: así vale para todo lo que se dibuja en su caja.
func _aclarar() -> void:
	var cajas := PackedVector4Array()
	var cuanto := PackedFloat32Array()
	if hoja in [&"", &"editor"] and jugador.vista != Jugador.Vista.TELEMETRO:
		for id: StringName in Mando.SITIOS:
			# La vida, el joystick y el mapa no siguen a la opacidad general: se leen, no se tocan
			var a := Mando.opacidad(id) * (1.0 if id in SIEMPRE_CLAROS else Ajustes.opacidad_general)
			var caja := _lugar({&"escuadra": &"ordenes", &"ajustes": &"menu"}.get(id, id)) if hoja == &"" else Mando.caja(id, size, _margen)
			if hoja == &"editor" and id in Ajustes.ocultos:
				a *= 0.35
			if a < 0.995 and caja.has_area() and cajas.size() < 48:
				caja = caja.grow(4)
				cajas.append(Vector4(caja.position.x, caja.position.y, caja.end.x, caja.end.y))
				cuanto.append(a)
	if cajas.is_empty():
		material = null
		return
	if _claros == null:
		_claros = ShaderMaterial.new()
		_claros.shader = preload("res://juego/opacidad.gdshader")
	material = _claros
	_claros.set_shader_parameter("cuantas", cajas.size())
	cajas.resize(48)
	cuanto.resize(48)
	_claros.set_shader_parameter("cajas", cajas)
	_claros.set_shader_parameter("opaca", cuanto)


var _claros: ShaderMaterial
const SIEMPRE_CLAROS: Array[StringName] = [&"vida", &"palanca", &"minimapa", &"reloj", &"escuadra"]
const EN_EL_TELEMETRO: Array[StringName] = [&"agacharse", &"saltar", &"acostarse", &"palanca"]
var _motivos: Array[Dictionary] = []     ## por qué baja la vida


func _ubicar_botones() -> void:
	var w := size.x
	var h := size.y
	var m := _margen
	_botones.clear()
	_pasivos.clear()
	if jugador.vista == Jugador.Vista.VALLE:
		if hoja != &"":
			_ubicar_hoja()
			return
		_ubicar_valle()
		return
	if jugador.vista == Jugador.Vista.TELEMETRO:
		_ubicar_telemetro(w, h, m)
		return
	_ubicar_mira(w, h, m)


## Con el telémetro en los ojos sigues siendo tú: la palanca, agacharte, acostarte y saltar quedan en su sitio. MEDIR va a la derecha.
func _ubicar_telemetro(w: float, h: float, m: Vector2) -> void:
	# Arriba, en una fila: el aumento, SALIR, MIRA y las gafas
	var c := w * 0.5
	var u := Mando.achica(size)
	_botones[&"menos"] = Rect2(c - 628 * u, m.y, 92 * u, 92 * u)
	_botones[&"mas"] = Rect2(c - 400 * u, m.y, 92 * u, 92 * u)
	_botones[&"salir"] = Rect2(c - 284 * u, m.y, 176 * u, 92 * u)
	_botones[&"mira_caja"] = Rect2(c - 94 * u, m.y, 176 * u, 92 * u)
	if con_gafas():
		_botones[&"gafas"] = Rect2(c + 96 * u, m.y + 15 * u, 196 * u, 62 * u)
	_botones[&"medir"] = Mando.caja_nueva(&"fuego", size)
	var misil := juego.misiles()
	if misil != null and (misil.quedan > 0 or misil.falta >= 0.0):
		_botones[&"misil_luz"] = Rect2(w - m.x - 300 * u, h - m.y - 250 * u, 270 * u, 170 * u)      # con el pulgar encima también se mueve la vista
	var fijos: Array = _botones.values()
	for id in EN_EL_TELEMETRO:
		var caja := Mando.caja(id, size, _margen)
		if fijos.any(func(r: Rect2) -> bool: return r.intersects(caja.grow(-caja.size.x * 0.10))):
			caja = Mando.caja_nueva(id, size)
		if id == &"palanca":
			_pasivos[id] = caja
		else:
			_botones[id] = caja
	var vida_en := Rect2(m.x, h - m.y - 146, 246, 62)
	_pasivos[&"vida"] = vida_en if not vida_en.intersects(_pasivos[&"palanca"]) else Rect2(m.x, h * 0.42, 246, 62)
	_ubicar_motivos()


## Lo propio de la mira: el aumento, las dos torretas, MARCAR y limpiar el lente. Todo lo demás queda donde está siempre, como con la
## carabina, y esto busca un hueco a los lados del ocular.
func _ubicar_mira(w: float, h: float, m: Vector2) -> void:
	if hoja != &"":
		_ubicar_hoja()
		return
	_ubicar_valle()
	if ordenes or eligiendo or _tapado.has_area():
		return
	var u := Mando.achica(size)
	var alto := h / 1080.0
	var caja := _hueco_libre(Vector2(276, 228) * u, [Vector2(0.612, 0.580), Vector2(0.612, 0.555), Vector2(0.600, 0.655), Vector2(0.605, 0.58), Vector2(0.62, 0.45), Vector2(0.625, 0.62), Vector2(0.27, 0.66), Vector2(0.30, 0.55)])
	var fila := (caja.size.y - 12 * u) / 3.0
	var b := 74 * u
	for k: Array in [[&"menos", &"zoom_texto", &"mas"], [&"bajar", &"rueda_elevacion", &"subir"], [&"izquierda", &"rueda_deriva", &"derecha"]]:
		var y := caja.position.y + [&"menos", &"bajar", &"izquierda"].find(k[0]) * (fila + 6 * u)
		_botones[k[0]] = Rect2(caja.position.x, y, b, fila)
		if k[1] != &"zoom_texto":
			_botones[k[1]] = Rect2(caja.position.x + b + 5 * u, y, caja.size.x - 2 * b - 10 * u, fila)
		_botones[k[2]] = Rect2(caja.end.x - b, y, b, fila)
	if not juego.de_mira():
		# Un fusil con mira: solo el aumento. Las torretas son de los rifles de precisión
		var junto: Rect2 = _botones[&"bajar"]
		for id: StringName in [&"bajar", &"rueda_elevacion", &"subir", &"izquierda", &"rueda_deriva", &"derecha"]:
			_botones.erase(id)
		caja = Rect2(caja.position, Vector2(caja.size.x, junto.position.y - 6 * u - caja.position.y))
	if con_escala():
		# Aumento fijo: en vez de − y +, la ayuda para leer la escala
		var alto_b := (_botones[&"mas"] as Rect2)
		_botones.erase(&"menos")
		_botones.erase(&"mas")
		var ayuda := Rect2(caja.position.x, alto_b.position.y, caja.size.x, fila)
		var otro: Rect2 = _botones.get(&"recargar_valle", Rect2())
		if otro.has_area() and Mando.chocan(&"como_medir", ayuda, &"recargar_valle", otro) and otro.position.x > caja.position.x + 90 * u:
			ayuda.size.x = otro.position.x - 4 * u - ayuda.position.x        # en la distribución clásica no hay más sitio
		_botones[&"como_medir"] = ayuda
	# La distancia va fuera del vidrio, debajo de este cuadro: adentro tapaba las marcas de abajo. Con deriva puesta, comparten la fila
	var mide := Vector2(caja.size.x, 44 * u)
	var en := _hueco_libre(mide, [Vector2(caja.position.x, caja.end.y + 6 * u) / size, (caja.position - Vector2(0, mide.y + 6 * u)) / size, Vector2(0.612, 0.50), Vector2(0.625, 0.44), Vector2(0.27, 0.60), Vector2(0.30, 0.50), Vector2(0.24, 0.80)])
	if lado_de_deriva() != "" and juego.de_mira():
		var cede := 122 * u
		_botones[&"deriva_cero"] = Rect2(en.end.x - cede, en.position.y, cede, en.size.y)
		en.size.x -= cede + 6 * u
	_pasivos[&"distancia"] = en
	if juego.encargo is Identificar and (juego.encargo as Identificar).puede_ver_la_foto():
		_botones[&"ver_foto"] = _hueco_libre(Vector2(190, 58) * u, [Vector2(0.335, 0.360), Vector2(0.352, 0.41), Vector2(0.345, 0.30), Vector2(0.24, 0.62)])
	if hay_escuadra() or juego.hay_observador():
		_botones[&"marcar"] = _hueco_libre(Vector2.ONE * 118 * u, [Vector2(0.366, 0.660), Vector2(0.345, 0.70), Vector2(0.355, 0.60), Vector2(0.335, 0.52), Vector2(0.30, 0.45)])
	if juego.vista_mira.sucio() > VistaMira.SUCIO or juego.vista_mira.limpiando >= 0.0:
		_botones[&"limpiar_lente"] = _hueco_libre(Vector2(230, 60) * u, [Vector2(0.455, 0.205), Vector2(0.395, 0.205), Vector2(0.350, 0.225), Vector2(0.350, 0.300), Vector2(0.335, 0.360)])
	if sosteniendo_mira():
		_botones[&"fijar_mira"] = _hueco_libre(Vector2(150, 58) * u, [Vector2(0.352, 0.500), Vector2(0.352, 0.455), Vector2(0.355, 0.41), Vector2(0.24, 0.62)])


## El primer sitio de la lista (partes de la pantalla) donde esa caja no pisa nada ni tapa el ocular. Si en todos pisa algo, el primero.
func _hueco_libre(medida: Vector2, donde: Array) -> Rect2:
	var c := centro_mira()
	var r := radio_mira() * 1.12
	for p: Vector2 in donde:
		var caja := Rect2(p * size, medida)
		if c.distance_to(c.clamp(caja.position, caja.end)) < r:
			continue
		var pisa := false
		for grupo: Dictionary in [_botones, _pasivos]:
			for id: StringName in grupo:
				var otra: Rect2 = grupo[id]
				if id in Mando.REDONDOS or id == &"palanca":
					var q := otra.get_center()
					pisa = pisa or q.distance_to(q.clamp(caja.position, caja.end)) < otra.size.x * 0.5
				else:
					pisa = pisa or otra.intersects(caja)
		if not pisa:
			return caja
	return Rect2((donde[0] as Vector2) * size, medida)


## El motivo por el que baja la vida, pegado encima de la barra. Se toca para usar lo que lo arregla.
func _ubicar_motivos() -> void:
	var v := _lugar(&"vida")
	if not v.has_area():
		return
	for i in mini(2, _motivos.size()):
		_poner(StringName("motivo_%d" % i), Rect2(v.position.x, v.position.y - 52 - i * 50 if v.position.y > 170 else v.end.y + 8 + i * 50, v.size.x, 44))


## Los paneles van primero: sus botones mandan sobre lo que tapan.
func _ubicar_paneles() -> void:
	medir_abierto = medir_abierto and con_escala()
	if medir_abierto:
		_tapado = _marco_medir()
		_botones[&"medir_cerrar"] = _tapado
	elif cuerpo_abierto:
		_tapado = _marco_cuerpo()
		_botones[&"cuerpo_cerrar"] = _tapado
	if canal:
		var marco := _marco_canal()
		_tapado = marco
		_botones[&"radio_cerrar"] = Rect2(marco.end.x - 66, marco.position.y + 6, 60, 54)
		for i in CANAL.size():
			_botones[CANAL[i][0]] = Rect2(marco.position + Vector2(14, 66 + i * 74), Vector2(marco.size.x - 28, 66))
	if energia_abierta:
		var marco := _marco_energia()
		_tapado = marco
		_botones[&"energia_cerrar"] = Rect2(marco.end.x - 66, marco.position.y + 6, 60, 54)
		_botones[&"energia_panel"] = Rect2(marco.position + Vector2(14, 122), Vector2(marco.size.x - 28, 62))
		var i := 0
		for e: StringName in Energia.EQUIPOS:
			_botones[StringName("energia_" + e)] = Rect2(marco.position + Vector2(14, 250 + i * 66), Vector2(marco.size.x - 28, 58))
			i += 1
		_botones[&"panel_fondo"] = marco
	if juego != null and juego.trato != null:
		var marco := _marco_trato()
		_tapado = marco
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
	return Rect2(_margen.x - 34, _margen.y - 18, 424, 462)


func _marco_cuerpo() -> Rect2:
	return Rect2(_margen.x - 34, _margen.y - 18, 424, 286)


func _marco_medir() -> Rect2:
	var u := minf(1.0, size.x / 1920.0)
	return Rect2(size * 0.5 - Vector2(480, 250) * u, Vector2(960, 500) * u)


## Cómo leer la escala: el dibujo con un hombre a 400 m y tres pasos. Se toca y se va.
func _panel_medir() -> void:
	var marco := _marco_medir()
	var u := marco.size.x / 960.0
	draw_style_box(_caja_estilo(Color(0.04, 0.05, 0.06, 0.95), 14), marco)
	var x := marco.position.x + 32 * u
	_texto_en("MEDIR A OJO", Vector2(x, marco.position.y + 42 * u), int(34 * u), LETRA)
	_texto("×", Vector2(marco.end.x - 40 * u, marco.position.y + 40 * u), int(44 * u), HUESO)
	var lado := Rect2(x, marco.position.y + 84 * u, 400 * u, 356 * u)
	draw_style_box(_caja_estilo(Color("b3b09a"), 10), lado)
	# La misma curva del vidrio, más grande
	var por_mil := 17.0 * u
	var cero := Vector2(lado.position.x + 32 * u, lado.end.y - 60 * u) + Vector2(6.0 * Reticula.PASO_LADO, -Reticula.BASE_Y) * por_mil
	var pies := cero + Vector2(Reticula.en_la_curva(400.0).x, Reticula.BASE_Y) * por_mil
	var cabeza := cero + Reticula.en_la_curva(400.0) * por_mil
	var alto := pies.y - cabeza.y
	_hombrecito(pies, alto, Color("3a4a3a"))
	Reticula.escala_de_alto(self, cero, por_mil, Color("15181a"), 2.4 * u, int(30 * u))
	draw_circle(cabeza, 6 * u, LED, true, -1.0, true)
	draw_circle(pies, 6 * u, LED, true, -1.0, true)
	_texto("Toca en el 4: 400 m", Vector2(lado.get_center().x + 40 * u, lado.position.y + 34 * u), int(26 * u), Color("7a1f14"))
	var y := marco.position.y + 104 * u
	var xt := lado.end.x + 30 * u
	for f: Array in [["1", "Busca un enemigo de pie", "Si está agachado, parece más lejos"], ["2", "Pon sus pies en la línea de abajo", "Sube o baja la mira"], ["3", "Mueve la mira de lado hasta que", "la curva toque su cabeza"], ["4", "Lee el número: 2, 4 o 6", "Son cientos: 4 quiere decir 400 m"]]:
		draw_circle(Vector2(xt + 18 * u, y + 14 * u), 19 * u, NARANJA_MEDIR, true, -1.0, true)
		_texto(f[0], Vector2(xt + 18 * u, y + 14 * u), int(24 * u), Color("15181a"))
		_texto_max_izq(f[1], Vector2(xt + 52 * u, y), int(26 * u), LETRA, marco.end.x - xt - 74 * u)
		_texto_max_izq(f[2], Vector2(xt + 52 * u, y + 31 * u), int(26 * u) if f[0] == "3" else int(22 * u), LETRA if f[0] == "3" else APAGADO, marco.end.x - xt - 74 * u)
		y += 80 * u
	_texto_max_izq("Las tres puntas de abajo: dónde pega la", Vector2(xt, y + 4 * u), int(22 * u), DORADO, marco.end.x - xt - 24 * u)
	_texto_max_izq("bala a los metros que dice su número", Vector2(xt, y + 32 * u), int(22 * u), DORADO, marco.end.x - xt - 24 * u)


const NARANJA_MEDIR := Color("d99a35")

## Uno de pie, de frente, para el dibujo de la ayuda.
func _hombrecito(pies: Vector2, alto: float, color: Color) -> void:
	var p := func(x: float, y: float) -> Vector2: return pies + Vector2(x, -y) * alto
	draw_circle(p.call(0, 0.925), alto * 0.075, color, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([p.call(-0.13, 0.82), p.call(0.13, 0.82), p.call(0.12, 0.42), p.call(-0.12, 0.42)]), color)
	for s: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([p.call(0.015 * s, 0.44), p.call(0.115 * s, 0.44), p.call(0.095 * s, 0.0), p.call(0.025 * s, 0.0)]), color)
		draw_line(p.call(0.15 * s, 0.79), p.call(0.17 * s, 0.45), color, alto * 0.05, true)


func _marco_trato() -> Rect2:
	return Rect2(size.x * 0.5 - 420, 150, 840, 130 + 62 * (Escuadra.RECURSOS.size() + 1))


## Coloca los botones. Con `todo`, también los que ahora no tocan: para el editor.
func _ubicar_valle(todo := false) -> void:
	_pasivos.clear()
	_tapado = Rect2()
	var w := size.x
	var h := size.y
	if not todo:
		_ubicar_paneles()
	var apoyo: bool = not inventario.de_mira(arma)
	for id: StringName in Mando.SITIOS:
		var va := true
		match id:
			&"escuadra": va = hay_escuadra()
			&"jeringa": va = Ruedas.cuantos_inyectores(juego) > 0 or Mando.es_nueva()
			&"arma_1": va = inventario.cargado(&"rifle") != null
			&"municion": va = inventario.cargado(arma) != null
			&"aire": va = (not apoyo or apuntando) and arma != &"manos" and not eligiendo and not ordenes
			&"pistola": va = inventario.cargado(&"pistola") != null
			&"arma_2": va = _segunda() != &""
			&"acostarse": va = not Ajustes.sin_acostarse
			&"granada": va = Ruedas.cuantas_granadas(juego) > 0 or Mando.es_nueva()
			&"bengala": va = inventario.cuantos(&"bengala") > 0
			&"gafas": va = con_gafas()
			&"dron": va = juego != null and juego.dron_de_turno() != null
			&"selector": va = inventario.cargado(arma) != null and (tiene_selector() or (not apoyo and Armeria.de_cerrojo(inventario.cargado(arma).id))) and not ordenes
			&"laser": va = not inventario.laser.objetos.is_empty()
			&"curar": va = curar or herido_cerca
			&"trato": va = companero_cerca
			&"senas": va = hay_escuadra()
		if not todo and (not va or id in Ajustes.ocultos):
			continue
		var caja := Mando.caja(id, size, _margen)
		if id == &"ajustes" and not todo and hay_escuadra() and not &"escuadra" in Ajustes.ocultos:
			# Si moviste la lista de la escuadra hasta aquí, AJUSTES se hace a un lado y queda solo la rueda
			var lista := Mando.caja(&"escuadra", size, _margen)
			if lista.intersects(caja):
				caja = Rect2(lista.end.x + 8, maxf(caja.position.y, lista.position.y), caja.size.y, caja.size.y)
		if id in PASIVOS and not (id == &"escuadra" and hay_escuadra()):
			_pasivos[id] = caja
		elif id == &"curar":
			_poner(&"atender" if herido_cerca and not todo else &"curar", caja)
		elif id == &"escuadra":
			_poner(&"ordenes", caja)
		elif id == &"ajustes":
			_poner(&"menu", caja)
		elif id == &"reloj":
			_poner(&"menu_2", Rect2(caja.end.x - caja.size.y - 8, caja.position.y, caja.size.y + 8, caja.size.y))
		elif id == &"equipo":
			var alto := (caja.size.y - 10.0) / 3.0
			for i in EQUIPO.size():
				_poner(EQUIPO[i], Rect2(caja.position + Vector2(0, i * (alto + 5.0)), Vector2(caja.size.x, alto)))
		elif id == &"rapido":
			var e := Mando.escala(id)
			_poner(&"rapido_mas", Rect2(caja.position, Vector2(caja.size.x, 34 * e)))
			_poner(&"rapido", Rect2(caja.position + Vector2(0, 34 * e), caja.size - Vector2(0, 34 * e)))
		else:
			_poner(id, caja)
	if todo:
		return
	_ubicar_motivos()
	var p := palanca_base()
	var ep := Mando.escala(&"palanca") * (Mando.achica(size) if Mando.es_nueva() else 1.0)
	_poner(&"carrera", Rect2(p.x + 124 * ep, p.y - 146 * ep, 90, 72) if Mando.es_nueva() else Rect2(p.x - 45, p.y - 125 * ep - 74, 90, 72))
	# Lo que aparece según dónde estés, abajo al centro
	if arrastrando:
		_poner(&"soltar_cuerpo", Rect2(w * 0.5 - 130, h * 0.775 - 32, 260, 64))
	elif caido_cerca:
		_poner(&"arrastrar", Rect2(w * 0.5 - 130 - 204, h * 0.775 - 32, 190, 64))
	if bulto_cerca != null and not arrastrando:
		_poner(&"registrar", Rect2(w * 0.5 - 130, h * 0.775 - 32, 260, 64))
	elif puerta != &"":
		_poner(&"puerta", Rect2(w * 0.5 - 130, h * 0.775 - 32, 260, 64))
	if vehiculo != "":
		_poner(&"vehiculo", Rect2(w - _margen.x - 330, h * 0.745 - 36, 260, 72) if conduce >= 0.0 else Rect2(w * 0.5 - 130, h * 0.775 - 32, 260, 64) if (bulto_cerca == null and puerta == &"") else Rect2(w * 0.5 + 144, h * 0.775 - 32, 260, 64))
	if en_helicoptero:
		_poner(&"heli_sube", Rect2(w - _margen.x - 250, h * 0.375, 180, 108))
		_poner(&"heli_baja", Rect2(w - _margen.x - 250, h * 0.375 + 120, 180, 108))
		if juego.volante.puede_saltar():
			_poner(&"heli_salta", Rect2(w * 0.5 - 130, h * 0.775 - 32, 260, 64))
	if juego != null and juego.puede_acostarse():
		_poner(&"acostarse_cama", Rect2(w * 0.5 - 130, h * 0.775 - 104, 260, 64))
	if juego != null and juego.cama_cerca():
		_poner(&"recoger_cama", Rect2(w * 0.5 + 144, h * 0.775 - 104, 190, 64))
	if juego != null and juego.recolector_cerca():
		_poner(&"sacar_agua", Rect2(w * 0.5 - 130, h * 0.775 - 176, 260, 64))
		_poner(&"guardar_recolector", Rect2(w * 0.5 + 144, h * 0.775 - 176, 190, 64))
	if juego != null and juego.en_un_vivac():
		_poner(&"vivac", Rect2(w * 0.5 - 130, h * 0.775 - 104, 260, 64))
	if juego != null and juego.encargo is Identificar and (juego.encargo as Identificar).puede_ver_la_foto():
		_poner(&"ver_foto", Rect2(w * 0.5 + 420, h * 0.775 - 52, 230, 70) if juego.viendo_la_foto() else Rect2(w * 0.5 - 130, h * 0.775 - 104, 260, 64))
	if filo_cerca:
		_poner(&"filo", Rect2(w * 0.64 - 90, h * 0.775 - 38, 180, 76))
	elif agua_cerca:
		_poner(&"llenar", Rect2(w * 0.64 - 90, h * 0.775 - 34, 180, 68))
	if juego != null and (juego.cerrojo_sucio() or juego.limpiando_cerrojo >= 0.0):
		_poner(&"limpiar_cerrojo", Rect2(w * 0.36 - 125, h * 0.775 - 34, 250, 68))
	if jugador.volando != null:
		_poner(&"lanzarse" if juego.salto.fase == Salto.Fase.PUERTA else &"abrir_vela", Mando.caja(&"fuego", size, _margen))
	elif juego != null and juego.salto != null:
		if juego.salto.cerca_de_la_vela():
			_poner(&"recoger_vela", Rect2(w * 0.5 + 144, h * 0.775 - 104, 210, 64))
		if juego.salto.puede_despegar:
			_poner(&"despegar", Rect2(w * 0.5 - 130 - 224, h * 0.775 - 104, 210, 64))
	if puede_marchar or marcha:
		_poner(&"marcha", Rect2(w * 0.5 - 130, h * 0.775 - 104, 260, 64))
	if salida == &"abordar":
		_botones[salida] = Rect2(w * 0.5 - 170, h * 0.775 - 112, 340, 72)
	elif salida == &"bote":
		_botones[salida] = Rect2(w * 0.5 - 170, h * 0.775 - 160, 340, 72)
	if juego != null:
		_ubicar_sacos(w, h)
	if juego != null and juego.nado.se_puede_sumergir():
		# En el agua ese sitio es para bajar o salir a respirar
		for id: StringName in [&"registrar", &"arrastrar", &"puerta", &"vehiculo", &"llenar"]:
			_botones.erase(id)
		_poner(&"sumergirse", Rect2(w * 0.7175, h * 0.752, 172, 98) if con_mira() else Rect2(w * 0.5 - 130, h * 0.775 - 36, 260, 72))
	if ordenes and hay_escuadra():
		for i in 2:
			_botones.erase(StringName("motivo_%d" % i))
		var c := _centro_ordenes()
		for i in SENAS.size():
			_botones[SENAS[i][0]] = Rect2(c + Vector2.from_angle(TAU * i / SENAS.size() - PI * 0.5) * 236.0 - Vector2(52, 50), Vector2(104, 100))
		_botones[&"orden_fuego"] = Rect2(c + Vector2(-172, RUEDA.y + 22), Vector2(166, 58))
		_botones[&"orden_curar"] = Rect2(c + Vector2(6, RUEDA.y + 22), Vector2(166, 58))
	if eligiendo:
		var lista := opciones_rapidas()
		var de: Rect2 = Mando.caja(&"rapido", size, _margen)
		for i in lista.size():
			_poner(StringName("elegir_" + lista[i]), Rect2(de.position.x - 8 if Mando.es_nueva() else de.end.x - 232, de.position.y - 6 - (i + 1) * 70, 194 if Mando.es_nueva() else 232, 64))


## Tu mochila al lado y los sacos terreros: lo que se puede hacer con ellos, en el primer sitio libre de abajo.
func _ubicar_sacos(w: float, h: float) -> void:
	var s := juego.sacos
	if s.en_mano != &"":
		for id in ABAJO:
			_botones.erase(id)
		var y := h * 0.775 - 32
		var x := maxf(w * 0.5 - (165 if s.en_mano == &"saco" else 306), _lugar(&"carrera").end.x + 10)
		for d: Array in [[&"sacos_dejar", 120], [&"sacos_menos", 64], [&"sacos_mas", 64], [&"sacos_uno", 114], [&"sacos_poner", 210]]:
			if s.en_mano == &"saco" and d[0] in [&"sacos_menos", &"sacos_mas", &"sacos_uno"]:
				continue
			_poner(d[0], Rect2(x, y, d[1], 64))
			x += d[1] + 10
		return
	if not s.obra.is_empty():
		for id in ABAJO:
			_botones.erase(id)
		_poner(&"sacos_parar", Rect2(w * 0.5 - 130, h * 0.775 - 32, 260, 64))
		return
	if juego.suelta.al_lado() and inventario.espaldar.objetos.is_empty() and not con_mira():
		_poner_libre(&"ponersela", w * 0.5 + 144, 230)
	var p := s.cerca
	if p == null or con_mira() or ordenes:
		return
	if s.encima(jugador.global_position) == p:
		_poner_libre(&"sacos_bajar", w * 0.5 - 130, 260)
	elif not p.completa():
		_poner_libre(&"sacos_seguir", w * 0.5 - 130, 260)
	elif p.se_acuesta():
		_poner_libre(&"sacos_subir", w * 0.5 - 130, 260)
	if s.encima(jugador.global_position) != p or p.filas == 1:
		_poner_libre(&"sacos_quitar", w * 0.5 - 130 - 204, 190)


const ABAJO: Array[StringName] = [&"despegar", &"recoger_vela", &"soltar_cuerpo", &"arrastrar", &"registrar", &"puerta", &"vehiculo", &"acostarse_cama", &"recoger_cama", &"sacar_agua", &"guardar_recolector", &"vivac", &"ver_foto", &"filo", &"llenar", &"limpiar_cerrojo", &"marcha", &"ponersela"]


func _poner_libre(id: StringName, x: float, ancho: float) -> void:
	for sube: float in [32.0, 104.0, 176.0, 248.0]:
		var caja := Rect2(x, size.y * 0.775 - sube, ancho, 64)
		if not _botones.values().any(func(otra: Rect2) -> bool: return otra.intersects(caja)):
			_poner(id, caja)
			return


## Lo que se está armando: los botones, cuántos sacos pide y por qué no se puede.
func _dibujar_sacos() -> void:
	var s := juego.sacos
	var c := Vector2(size.x * 0.5, size.y * 0.775 - 62)
	if s.en_mano != &"" and not s.plan.is_empty():
		var n: int = s.plan.lugares.size()
		var bien: bool = s.plan.bien
		_cartel("%s · pide %d, llevas %d" % [Sacos.TIPOS[s.en_mano].nombre if s.en_mano == &"saco" else "%s · %d %s" % [Sacos.TIPOS[s.en_mano].nombre, Sacos.filas_en_total(s.en_mano, s.plan.filas), "fila" if s.plan.filas == 1 and s.en_mano != &"tronera" else "filas"], n, s.llevas()], c, 25, LETRA)
		var dice: String = s.plan.por if not bien else s.plan.nota
		if dice != "":
			_cartel(dice, c - Vector2(0, 42), 23, LED if not bien else AMBAR)
		elif s.plan.abajo:
			_cartel("Queda a tus pies: mira abajo para verla", c - Vector2(0, 42), 22, HUESO)
		for d: Array in [[&"sacos_dejar", "DEJAR", 25], [&"sacos_menos", "−", 40], [&"sacos_mas", "+", 40], [&"sacos_uno", "DE A 1", 24]]:
			if _botones.has(d[0]):
				_panel(_botones[d[0]])
				_texto(d[1], _centro(d[0]), d[2], LETRA)
		if _botones.has(&"sacos_poner"):
			_panel(_botones[&"sacos_poner"], bien)
			Iconos.sacos(self, _centro(&"sacos_poner") - Vector2(70, 0), 21, LETRA if bien else APAGADO)
			_texto("PONER", _centro(&"sacos_poner") + Vector2(22, 0), 29, LETRA if bien else APAGADO)
	elif _botones.has(&"sacos_parar"):
		_panel(_botones[&"sacos_parar"], true)
		_texto("PARAR", _centro(&"sacos_parar"), 29, LETRA)
		var p: Sacos.Pieza = s.obra.get("pieza")
		if p != null:
			var barra := Rect2(c.x - 130, c.y + 12, 260, 8)
			draw_rect(barra, Color(0, 0, 0, 0.5))
			draw_rect(Rect2(barra.position, Vector2(260.0 * p.puestos / p.lugares.size(), 8)), AMBAR)
			var ayudan := s.ayudan()
			_cartel("%d de %d sacos%s" % [p.puestos, p.lugares.size(), "  ·  ayudan %d" % ayudan if ayudan > 0 else ""], c - Vector2(0, 14), 25, LETRA)
	if s.cerca != null:
		for d: Array in [[&"sacos_subir", "ACOSTARTE ENCIMA", true], [&"sacos_bajar", "BAJAR", true], [&"sacos_seguir", "SEGUIR: FALTAN %d" % (s.cerca.lugares.size() - s.cerca.puestos), true], [&"sacos_quitar", "QUITAR SACO", false]]:
			if _botones.has(d[0]):
				_panel(_botones[d[0]], d[2])
				_texto_max(d[1], _centro(d[0]), 25, LETRA, (_botones[d[0]] as Rect2).size.x - 18)
	if _botones.has(&"ponersela"):
		_panel(_botones[&"ponersela"], true)
		Iconos.mochila(self, _centro(&"ponersela") - Vector2(86, 0), 17, LETRA)
		_texto("PONÉRTELA", _centro(&"ponersela") + Vector2(20, 0), 25, LETRA)


## Lo que queda a la vista mientras manejas
const AL_VOLANTE: Array[StringName] = [&"vehiculo", &"menu", &"menu_2", &"minimapa", &"mochila", &"radio", &"mirar", &"placas", &"jeringa", &"botiquin", &"motivo_0", &"motivo_1", &"energia", &"cuerpo", &"heli_sube", &"heli_baja", &"heli_salta"]
## Y lo que queda mientras vuelas
const EN_EL_AIRE: Array[StringName] = [&"lanzarse", &"abrir_vela", &"menu", &"menu_2", &"minimapa", &"mirar", &"persona"]
var en_helicoptero := false
var altura_de_vuelo := 0.0
var vehiculo := ""                 ## lo que se puede hacer con la camioneta de al lado: REPARAR, CONDUCIR o BAJAR
var conduce := -1.0                ## a cuántos km/h vas, o -1

## Lo que solo se mira.
const PASIVOS: Array[StringName] = [&"escuadra", &"vida", &"palanca"]
var _pasivos := {}
var _tapado := Rect2()             ## el panel abierto: lo que queda debajo no se dibuja ni se toca


func _poner(id: StringName, caja: Rect2) -> void:
	if conduce >= 0.0 and not id in AL_VOLANTE or jugador.volando != null and not id in EN_EL_AIRE:
		return
	if not _tapado.has_area() or not _tapado.grow(4).intersects(caja):
		_botones[id] = caja


func _lugar(id: StringName) -> Rect2:
	return _botones[id] if _botones.has(id) else _pasivos.get(id, Rect2())


## La segunda tarjeta: el arma larga o, si no hay, la pistola. Con la pistola en la mano, la pistola.
func _segunda() -> StringName:
	if arma == &"pistola" or inventario.cargado(&"larga") == null:
		return &"pistola" if inventario.cargado(&"pistola") != null else &""
	return &"larga"


const CANAL: Array = [[&"radio_reportar", "REPORTAR ABATIDOS"], [&"radio_coordenadas", "PEDIR COORDENADAS"], [&"radio_extraccion", "PEDIR EXTRACCIÓN"], [&"radio_abortar", "ABORTAR MISIÓN"]]
## Las nueve señas, desde arriba y en el sentido del reloj.
static var SENAS: Array = [
	[&"orden_alto", ["DETENERSE", "/ ALTO"], "ALTO", Iconos.sena_alto], [&"orden_agrupar", ["AGRUPARSE"], "JUNTOS", Iconos.sena_agrupar],
	[&"orden_emboscada", ["EMBOSCADA"], "EMBOSC.", Iconos.sena_emboscada], [&"orden_cubrirse", ["CUBRIRSE"], "CUBRIRSE", Iconos.sena_cubrirse],
	[&"orden_retirada", ["RETIRADA"], "RETIRADA", Iconos.sena_retirada], [&"orden_flanquear", ["FLANQUEAR"], "FLANCO", Iconos.sena_flanquear],
	[&"orden_sigilo", ["SIGILO"], "SIGILO", Iconos.sena_sigilo], [&"orden_francotirar", ["FRANCO-", "TIRAR"], "FRANCOT.", Iconos.sena_francotirar], [&"orden_avanzar", ["AVANZAR"], "AVANZAR", Iconos.sena_avanzar]]
const RUEDA := Vector2(122, 352)      ## radio de adentro y de afuera
const EQUIPO: Array[StringName] = [&"ver_chaleco", &"ver_cargadores", &"ver_granadas"]

func con_gafas() -> bool:
	if juego.con_clip():
		return true
	if inventario.nocturnas.objetos.is_empty():
		return inventario.guardado_para(inventario.nocturnas) != null and not jugador.con_lente()
	return not (jugador.con_lente() and inventario.nocturnas.objetos[0].dato("de_mano"))


func hay_escuadra() -> bool:
	return juego != null and is_instance_valid(juego.escuadra)


func _marco_canal() -> Rect2:
	return Rect2(_margen.x - 34, _margen.y - 18, 424, 74 * CANAL.size() + 74)


func _centro_ordenes() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.47)


## La seña de la rueda que queda bajo ese punto. En el centro, nada.
func _sena_en(p: Vector2) -> StringName:
	var va := p - _centro_ordenes()
	return _sena_hacia(va) if va.length() > RUEDA.x and va.length() < RUEDA.y + 12.0 else &""


func _sena_hacia(va: Vector2) -> StringName:
	return SENAS[posmod(roundi((va.angle() + PI * 0.5) / (TAU / SENAS.size())), SENAS.size())][0]


func _rueda_abierta() -> bool:
	return ordenes and hay_escuadra() and hoja == &"" and jugador.vista != Jugador.Vista.TELEMETRO



func palanca_base() -> Vector2:
	return Mando.caja(&"palanca", size, _margen).get_center()


## Lo que se puede usar sin abrir la mochila.
func opciones_rapidas() -> Array[StringName]:
	var lista: Array[StringName] = []
	for o in inventario.todo():
		if o.dato("hace") != null and not o.plegado and not lista.has(o.id) and lista.size() < 7:
			lista.append(o.id)
	return lista


## La pausa: cuatro botones redondos en fila, y abajo, más chico, lo que cambia la partida.
const MENU: Array = [[&"armamento", "ARMAMENTO"], [&"config", "CONFIGURACIÓN"], [&"dejar", "SALIR"], [&"seguir", "REANUDAR"]]
const MENU_CHICO: Array = [[&"lluvia", "CIELO"], [&"sonido", "SONIDO"], [&"guardias", "TALIBANES"], [&"reiniciar", "EMPEZAR DE NUEVO"]]

func _marco_hoja() -> Rect2:
	if hoja == &"menu":
		return Rect2(Vector2.ZERO, size)
	var medida := Vector2(620, 640 if juego.encargo == null or not juego.encargo.solo() else 530) if hoja == &"abatido" else Vector2(760, 550 if se_guarda() else 430)
	return Rect2((size - medida) * 0.5, medida)


func _ubicar_hoja() -> void:
	var marco := _marco_hoja()
	if hoja == &"editor":
		_ubicar_editor()
		return
	if hoja == &"abatido":
		_botones[&"reiniciar"] = Rect2(marco.position + Vector2(50, 268), Vector2(520, 100))
		var fallida := juego.encargo != null and juego.encargo.solo()      # aquí los enemigos no se quitan
		if not fallida:
			_botones[&"guardias"] = Rect2(marco.position + Vector2(50, 388), Vector2(520, 100))
		_botones[&"a_la_base"] = Rect2(marco.position + Vector2(50, 388 if fallida else 508), Vector2(520, 100))
		return
	if hoja == &"pastores":
		var u := minf(1.0, size.y / 1080.0)
		var n: int = juego.encargo.hoja_texto[2].size()
		for i in n:
			_botones[juego.encargo.hoja_texto[2][i][0]] = Rect2(size.x * 0.5 + (i - n * 0.5) * 560 * u + 10 * u, size.y - _margen.y - 210 * u, 540 * u, 170 * u)
		return
	if hoja == &"dejar":
		var y := 290.0
		if se_guarda():
			_botones[&"guardar_y_salir"] = Rect2(marco.position + Vector2(40, 290), Vector2(680, 100))
			y = 410.0
		_botones[&"a_la_base"] = Rect2(marco.position + Vector2(40, y), Vector2(330, 100))
		_botones[&"menu"] = Rect2(marco.position + Vector2(390, y), Vector2(330, 100))
		return
	var u := size.y / 1080.0
	for i in MENU.size():
		_botones[MENU[i][0]] = Rect2(Vector2(size.x * 0.5 + (i - 1.5) * 338.0 * u, size.y * 0.5) - Vector2(100, 78) * u, Vector2(200, 206) * u)
	var x := size.x * 0.5 - (MENU_CHICO.size() * 318.0 - 18.0) * 0.5 * u
	for i in MENU_CHICO.size():
		_botones[MENU_CHICO[i][0]] = Rect2(x + i * 318.0 * u, size.y - _margen.y - 78 * u, 300 * u, 62 * u)


func _input(evento: InputEvent) -> void:
	if juego != null and (juego.por_el_dron() or juego.con_la_tableta()):
		return                               # la pantalla es de la cámara del dron
	if evento is InputEventScreenTouch:
		if evento.pressed:
			_bajar_dedo(evento.index, evento.position)
		else:
			_levantar_dedo(evento.index)
	elif evento is InputEventScreenDrag:
		_arrastrar(evento.index, evento.position, evento.relative)


const FLECHAS: Array[StringName] = [&"subir", &"bajar", &"izquierda", &"derecha"]


# --- Ruedas de acciones ----------------------------------------------------------------

const TARDA_LA_RUEDA := 0.26             ## segundos con el dedo quieto para que se abra
var rueda_de := &""                      ## la que está abierta: herramientas, placas, recarga, armas o jeringa
var _ops: Array[Dictionary] = []
var _op := &""                           ## la opción bajo el dedo
var _abre_rueda := 0.0
var _sosten := {}                        ## el dedo que mantiene un botón con rueda: {dedo, id, t, desde}


func _sostener(delta: float) -> void:
	if rueda_de != &"":
		if hoja != &"" or juego.en_escena():
			cerrar_rueda()
			return
		_ops = Ruedas.opciones(juego, rueda_de)
	if _sosten.is_empty() or rueda_de != &"":
		return
	_sosten.t += delta
	if _sosten.t >= TARDA_LA_RUEDA:
		abrir_rueda(Ruedas.DE[_sosten.id])


func abrir_rueda(cual: StringName) -> void:
	ordenes = false
	eligiendo = false
	rueda_de = cual
	_abre_rueda = 0.0
	_op = &""
	_ops = Ruedas.opciones(juego, cual)


func cerrar_rueda() -> void:
	rueda_de = &""
	_op = &""


## La opción hacia ese lado, contando desde arriba como un reloj.
func _op_hacia(va: Vector2) -> StringName:
	if _ops.is_empty():
		return &""
	var o: Dictionary = _ops[posmod(roundi((va.angle() + PI * 0.5) / (TAU / _ops.size())), _ops.size())]
	return o.id


func _op_en(p: Vector2) -> StringName:
	var va := p - _centro_ordenes()
	return _op_hacia(va) if va.length() > RUEDA.x and va.length() < RUEDA.y + 12.0 else &""


func _elegir_op() -> void:
	var cual := rueda_de
	var id := _op
	cerrar_rueda()
	for o in _ops:
		if o.id == id:
			if o.viva:
				boton.emit(StringName("rueda_%s:%s" % [cual, id]))
			else:
				avisar(o.get("por", "%s: no llevas" % (o.texto as String).capitalize()), AMBAR, 2.2)

func _bajar_dedo(dedo: int, donde: Vector2) -> void:
	if hoja == &"editor":
		_tocar_editor(dedo, donde)
		return
	if rueda_de != &"":
		if donde.distance_to(_centro_ordenes()) < RUEDA.y + 12.0:
			_op = _op_en(donde)
			_dedos[dedo] = &"rueda_op"
		else:
			cerrar_rueda()
			_dedos[dedo] = &"nada"
		return
	if _rueda_abierta():
		# La rueda manda sobre lo que tapa: se marca al tocar y se da la seña al soltar
		if donde.distance_to(_centro_ordenes()) < RUEDA.y + 12.0:
			_marcada = _sena_en(donde)
			_dedos[dedo] = &"rueda"
			return
		for id: StringName in [&"orden_fuego", &"orden_curar"]:
			if (_botones.get(id, Rect2()) as Rect2).has_point(donde):
				_dedos[dedo] = id
				boton.emit(id)
				return
	var id := _boton_en(donde)
	if id != &"":
		_dedos[dedo] = id
		if id == &"senas":
			_desde = donde
			_marcada = &""
		if id in FLECHAS:
			mantenido = id
		if Ruedas.DE.has(id) and hoja == &"" and not ordenes:
			# Con rueda: el toque corto vale al soltar
			_sosten = {"dedo": dedo, "id": id, "t": 0.0, "desde": donde}
			return
		boton.emit(id)
		return
	eligiendo = false
	var del_joystick := donde.x < size.x * 0.42 if palanca_base().x < size.x * 0.5 else donde.x > size.x * 0.58
	if ordenes and not (del_joystick and donde.y > size.y * 0.55):
		# Un toque afuera cierra la rueda; el joystick sigue vivo
		ordenes = false
		_dedos[dedo] = &"nada"
		return
	if hoja != &"":
		_dedos[dedo] = &"nada"
	elif not _dedos.values().has(&"palanca") and ((jugador.vista != Jugador.Vista.TELEMETRO and del_joystick and donde.y > size.y * 0.30) or (jugador.vista == Jugador.Vista.TELEMETRO and _lugar(&"palanca").grow(34).has_point(donde))):
		_dedos[dedo] = &"palanca"
		_palanca_centro = donde
		palanca = Vector2.ZERO
	else:
		_dedos[dedo] = &"vista"
	if hoja == &"":
		_toque = {"dedo": dedo, "en": donde, "cuando": Time.get_ticks_msec()}


## El botón justo debajo del dedo; si no hay, el que esté a un pelo.
func _boton_en(donde: Vector2) -> StringName:
	# Los redondos se tocan como círculos: sus cajas se pisan en las esquinas
	var cerca := &""
	var menor := 1.0
	for id: StringName in _botones:
		if id in Mando.REDONDOS:
			var caja: Rect2 = _botones[id]
			var lejos := donde.distance_to(caja.get_center()) / (caja.size.x * 0.5)
			if lejos < menor:
				menor = lejos
				cerca = id
	if cerca != &"" and not _tapado.has_area() and not ordenes and not eligiendo:
		return cerca
	for id: StringName in _botones:
		if (_botones[id] as Rect2).has_point(donde):
			return id
	for id: StringName in _botones:
		if (_botones[id] as Rect2).grow(_holgura(id)).has_point(donde):
			return id
	return &""


func _holgura(id: StringName) -> float:
	return 3.0 if id in FLECHAS or String(id).begins_with("r") or String(id).begins_with("elegir") or id == &"mochila" else 10.0


func tocando(id: StringName) -> bool:
	return _dedos.values().has(id)


## Cualquiera de los dos botones de disparo.
func disparando() -> bool:
	return tocando(&"fuego") or tocando(&"fuego_izq")


func sosteniendo_mira() -> bool:
	return tocando(&"mira") and Ajustes.apuntar in [Ajustes.Apuntar.MANTEN, Ajustes.Apuntar.HIBRIDA]


## Lo que importa también al soltarlo, y que sigue vivo aunque cambie la vista.
const SE_MANTIENEN: Array[StringName] = [&"mira", &"fuego", &"fuego_izq", &"agacharse", &"acostarse"]

var toque_en := Vector2.ZERO             ## dónde fue el último toque corto fuera de los botones
var _toque := {}

func _levantar_dedo(dedo: int) -> void:
	var que: StringName = _dedos.get(dedo, &"")
	if not _toque.is_empty() and _toque.dedo == dedo:
		if que in [&"vista", &"palanca"] and Time.get_ticks_msec() - (_toque.cuando as int) < 350:
			toque_en = _toque.en
			boton.emit(&"toque")
		_toque = {}
	_dedos.erase(dedo)
	if que == &"palanca":
		palanca = Vector2.ZERO
	elif que == mantenido:
		mantenido = &""
	if que == &"ed_mover":
		return
	if que == &"ed_llevar":
		if _ed_en == Vector2.INF or (_ed_en + _agarre).distance_to(_ed_desde) < 10.0:
			_ed_chico = not _ed_chico
		_ed_desde = Vector2.INF
		return
	if not _sosten.is_empty() and _sosten.dedo == dedo:
		var suyo: StringName = _sosten.id
		_sosten = {}
		if rueda_de == &"":
			boton.emit(suyo)
		elif _op != &"":
			_elegir_op()
		return
	if que == &"rueda_op":
		if _op != &"":
			_elegir_op()
		else:
			cerrar_rueda()
		return
	if que in SE_MANTIENEN:
		soltado.emit(que)
	if (que == &"rueda" or que == &"senas") and _rueda_abierta():
		if _marcada != &"":
			boton.emit(_marcada)
		elif que == &"rueda":
			ordenes = false
		_marcada = &""


func _arrastrar(dedo: int, donde: Vector2, cuanto: Vector2) -> void:
	if not _toque.is_empty() and _toque.dedo == dedo and donde.distance_to(_toque.en) > 16.0:
		_toque = {}
	var que: StringName = _dedos.get(dedo, &"")
	if not _sosten.is_empty() and _sosten.dedo == dedo:
		# Correr el dedo desde el botón abre la rueda y elige hacia ese lado
		var va := donde - (_sosten.desde as Vector2)
		if va.length() > 42.0:
			if rueda_de == &"":
				abrir_rueda(Ruedas.DE[que])
			_op = _op_hacia(va)
		else:
			_op = &""
		return
	match que:
		&"rueda_op":
			_op = _op_en(donde)
		&"palanca":
			var va := (donde - _palanca_centro) / Mando.escala(&"palanca")
			palanca = (va / 125.0).limit_length(1.0)
			# Más allá del borde, hacia arriba, se fija la carrera
			if Ajustes.auto_carrera and not jugador.con_lente() and va.y < -178.0 and absf(va.x) < 120.0:
				carrera = true
			elif va.y > 45.0:
				carrera = false
		&"mirar":
			giro_libre += cuanto
		&"vista", &"mira", &"fuego", &"fuego_izq", &"misil_luz":
			# Con el dedo en FUEGO o en MIRA también se mueve la vista
			giro += cuanto
		&"rueda":
			_marcada = _sena_en(donde)
		&"senas":
			# Sin levantar el dedo del botón: manda la dirección en la que lo corres
			var va := donde - _desde
			_marcada = _sena_hacia(va) if va.length() > 42.0 else &""
		&"ed_llevar":
			_ed_en = donde - _agarre
		&"ed_mover":
			Mando.mover(elegido, donde - _agarre, size, _margen)
		&"rueda_elevacion", &"rueda_deriva":
			rueda.emit(que, cuanto.x)


## Al cambiar de vista cambian los botones: ningún dedo debe seguir mandando.
func soltar_todo(menos: Array[StringName] = []) -> void:
	for dedo: int in _dedos.keys():
		if not (_dedos[dedo] as StringName) in menos:
			_dedos[dedo] = &"nada"
	if not &"palanca" in menos:
		palanca = Vector2.ZERO
	giro = Vector2.ZERO
	giro_libre = Vector2.ZERO
	mantenido = &""
	eligiendo = false
	_marcada = &""
	_sosten = {}
	cerrar_rueda()


# --- Dibujo ---------------------------------------------------------------

func _draw() -> void:
	if _botones.is_empty():
		return
	if juego.viendo_la_foto() and hoja == &"":
		# La foto se mira sin nada encima
		if _mapa_chico != null:
			_mapa_chico.visible = false
		_boton_foto()
		if voz_texto != "":
			_cartel(voz_texto, Vector2(size.x * 0.5, size.y - _margen.y - 34), 27, LETRA)
		return
	match jugador.vista:
		Jugador.Vista.VALLE:
			_dibujar_valle()
		Jugador.Vista.MIRA:
			_dibujar_mira()
		Jugador.Vista.TELEMETRO:
			_dibujar_telemetro()
	if jugador.vista == Jugador.Vista.TELEMETRO:
		_dibujar_golpe()
	if rueda_de != &"":
		_dibujar_rueda()
		return
	var por_la_mira := con_mira()
	if guia != "" and por_la_mira and voz_texto == "" and hoja == &"" and not ordenes:
		_cartel(guia, Vector2(size.x * 0.5, size.y * 0.822), 25, LETRA)
	if guia != "" and jugador.vista == Jugador.Vista.TELEMETRO:
		_cartel(guia, Vector2(size.x * 0.5, _margen.y + 154.0), 32, LETRA)
	if aviso != "" and not hoja in [&"", &"pastores"]:
		_cartel(aviso, Vector2(size.x * 0.5, _marco_hoja().end.y + 58), 34, aviso_color)
	_voz()
	if juego.cobijo.bloqueado and hoja == &"":
		_cartel("CAÑÓN BLOQUEADO: el muro lo tapa", Vector2(size.x * 0.5, size.y * 0.70 if por_la_mira else size.y * 0.60), 27, LED)
	if aviso != "" and hoja == &"":
		_cartel(aviso, Vector2(size.x * 0.5, size.y * 0.25 if por_la_mira else centro_mira().y - radio_mira() * 0.55 if jugador.con_lente() else size.y * 0.336), 30 if por_la_mira else 34, aviso_color)


## Las tres salidas, abajo: arriba se los ve a ellos.
func _hoja_pastores() -> void:
	var u := minf(1.0, size.y / 1080.0)
	var t: Array = juego.encargo.hoja_texto
	draw_rect(Rect2(0, size.y - _margen.y - 380 * u, size.x, 380 * u + _margen.y), Color(0.03, 0.04, 0.05, 0.72))
	_texto(t[0], Vector2(size.x * 0.5, size.y - _margen.y - 326 * u), int(46 * u), AMBAR, true)
	_texto(t[1], Vector2(size.x * 0.5, size.y - _margen.y - 268 * u), int(30 * u), LETRA, true)
	for k: Array in t[2]:
		if not _botones.has(k[0]):
			continue
		var caja: Rect2 = _botones[k[0]]
		_panel(caja, k[0] == &"soltar")
		_texto(k[1], caja.position + Vector2(caja.size.x * 0.5, 46 * u), int(34 * u), LETRA, true)
		var y := caja.position.y + 98 * u
		for fila: String in _en_dos(k[2], caja.size.x - 40 * u, int(24 * u)):
			_texto(fila, Vector2(caja.get_center().x, y), int(24 * u), HUESO)
			y += 32 * u


## Parte una frase en las filas que hagan falta.
func _en_dos(texto: String, ancho: float, tam: int) -> PackedStringArray:
	var filas := PackedStringArray([""])
	for p in texto.split(" "):
		if _ancho((filas[-1] + " " + p).strip_edges(), tam) > ancho:
			filas.append(p)
		else:
			filas[-1] = (filas[-1] + " " + p).strip_edges()
	return filas


func _dibujar_valle() -> void:
	if hoja == &"pastores":
		_hoja_pastores()
		return
	if hoja in [&"menu", &"dejar"]:
		if juego.panel_ajustes != null and juego.panel_ajustes.visible:
			return
		if hoja == &"menu":
			_hoja_menu()
		else:
			_hoja_dejar()
		return
	# Solo se marcan los blancos que ya encontró el láser. No dicen la distancia
	var camara := jugador.camara_de_afuera()
	for i in blancos.size():
		var b := blancos[i]
		if not b.en_pie or not b.detectado or camara.is_position_behind(b.centro()) or _en_el_vidrio(camara, b.centro()):
			continue
		var p := juego.corporal.curvar(camara.unproject_position(b.centro())) - Vector2(0, 34)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, 14), p + Vector2(-11, -4), p + Vector2(11, -4)]), LED)
		_texto(str(i + 1), p - Vector2(0, 26), 30, LETRA, true)
	# Mochilas tiradas cerca, con los metros que faltan
	for b in inventario.bultos:
		if b.mueble != &"":
			continue
		var metros := b.lugar.distance_to(jugador.global_position)
		var mia := b == inventario.fuera     # la tuya se ve desde donde sea
		if (metros > 70.0 and not mia) or metros < 2.6 or camara.is_position_behind(b.lugar) or _en_el_vidrio(camara, b.lugar + Vector3(0, 0.75, 0)):
			continue
		var p := juego.corporal.curvar(camara.unproject_position(b.lugar + Vector3(0, 0.75, 0)))
		if not Rect2(Vector2.ZERO, size).grow(40).has_point(p) or _tapa_un_boton(p + Vector2(0, 40)):
			continue
		draw_circle(p, 23, Color(0.09, 0.11, 0.13, 0.78))
		draw_arc(p, 23, 0, TAU, 32, Color(DORADO if mia else HUESO, 0.9 if mia else 0.6), 2, true)
		Iconos.mochila(self, p, 13, DORADO if mia else HUESO)
		_texto("%s m" % miles(ceili(metros)), p + Vector2(0, 38), 21, LETRA, true)
	_avisos_guardias()
	_dibujar_golpe()
	if ceguera > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, ceguera))
	# Con el arma en la cara se apunta por sus miras
	if conduce >= 0.0 or con_mira():
		pass
	elif jugador.volando != null:
		juego.salto.dibujar(self)
	elif not (jugador.en_primera() and jugador.apuntando):
		if not jugador.con_corporal():
			_cruz_pequena(size * 0.5, abertura)
	# El punto rojo y la holográfica se dibujan en su propio vidrio: ver Miras
	_marca_de_impacto()
	if jugador.volando == null:
		_arcos()
	_barra_superior()
	_palanca()
	_mandos()
	_abajo()
	if canal:
		_canal()
	elif medir_abierto:
		_panel_medir()
	elif cuerpo_abierto:
		_panel_cuerpo()
	if energia_abierta:
		_panel_energia()
	if juego.trato != null:
		_panel_trato()
	if not pase.is_empty():
		_anillo_pase()
	if ordenes:
		_rueda_ordenes()
	match hoja:
		&"abatido": _hoja_abatido()
		&"editor": _dibujar_editor()


## Todo lo que se puede mover en AJUSTAR BOTONES.
func _mandos() -> void:
	_lista_escuadra()
	_vida_y_placas()
	_boton_radio()
	_boton_energia()
	_indicador_cuerpo()
	_motivos_de_vida()
	_redondo(&"saltar", "SALTAR", Iconos.saltar)
	_disparos()
	_boton_de_mira()
	_boton_placas()
	if _botones.has(&"jeringa"):
		var hay := Ruedas.cuantos_inyectores(juego)
		_redondo(&"jeringa", "", Iconos.jeringa, false, 0.50, 0.46)
		var caja: Rect2 = _botones[&"jeringa"]
		_texto(str(hay), caja.position + caja.size * Vector2(0.80, 0.82), int(caja.size.x * 0.24), LETRA if hay > 0 else LED, true)
	if _botones.has(&"cambiar"):
		_redondo(&"cambiar", "MANOS LIBRES" if arma == &"manos" else "CAMBIAR", Iconos.mano if arma == &"manos" else Iconos.cambio, arma == &"manos", 0.36)
	if _botones.has(&"mira") and not Mando.es_nueva():
		var caja: Rect2 = _botones[&"mira"]
		_texto("(MANTENER)" if Ajustes.apuntar == Ajustes.Apuntar.MANTEN else ("(MIXTA)" if Ajustes.apuntar == Ajustes.Apuntar.HIBRIDA else "(TOCAR)"), caja.get_center() + Vector2(0, caja.size.y * 0.40), int(caja.size.x * 0.082), APAGADO, true)
	_boton_senas()
	_redondo(&"aire", "AIRE", Iconos.aire)
	if _botones.has(&"pistola"):
		_redondo(&"pistola", "", Iconos.nada, arma == &"pistola")
		var caja: Rect2 = _botones[&"pistola"]
		if inventario.cargado(&"pistola") != null:
			_foto(inventario.cargado(&"pistola").id, Rect2(caja.position + caja.size * Vector2(0.14, 0.12), caja.size * Vector2(0.72, 0.52)), 1.0, 2.2)
		Iconos.cambio(self, caja.position + caja.size * Vector2(0.5, 0.78), caja.size.x * 0.15, LETRA)
	if _botones.has(&"persona"):
		var caja: Rect2 = _botones[&"persona"]
		var e := caja.size.y / 52.0
		draw_style_box(_caja_estilo(Color(0.07, 0.08, 0.09, 0.62 if tocando(&"persona") else 0.40), 6), caja)
		Iconos.cambio(self, caja.position + Vector2(caja.size.x * 0.5, 14 * e), 9 * e, LETRA)
		_texto("3ª PERSONA" if Ajustes.primera else "1ª PERSONA", caja.position + Vector2(caja.size.x * 0.5, 36 * e), int(19 * e), LETRA)
	_inclinar(&"inclinar_izq", -1.0)
	_inclinar(&"inclinar_der", 1.0)
	_tarjeta_de_arma(&"arma_1", &"rifle")
	_tarjeta_de_arma(&"arma_2", _segunda())
	if _botones.has(&"botiquin"):
		var hay := juego.curaciones()
		_redondo(&"botiquin", "", Iconos.cruz, false, 0.46, 0.46)
		var caja: Rect2 = _botones[&"botiquin"]
		_texto(str(hay), caja.position + caja.size * Vector2(0.80, 0.82), int(caja.size.x * 0.26), LETRA if hay > 0 else LED, true)
	_pie_del_mapa()
	if _botones.has(&"granada"):
		_redondo(&"granada", "", Iconos.granada, false, 0.50, 0.46)
		var caja: Rect2 = _botones[&"granada"]
		var lista := Ruedas.granada_lista(juego)
		var hay := inventario.cuantos(lista) if lista != &"" else 0
		_texto(str(hay), caja.position + caja.size * Vector2(0.80, 0.82), int(caja.size.x * 0.26), LETRA if hay > 0 else LED, true)
		if lista != &"" and lista != &"granada":
			_texto(Granada.CUALES[lista][1], caja.get_center() + Vector2(0, caja.size.y * 0.33), clampi(int(caja.size.x * 0.12), 13, 20), LETRA, true)
	if _botones.has(&"bengala"):
		_redondo(&"bengala", "", Iconos.bengala, false, 0.50, 0.46)
		var caja: Rect2 = _botones[&"bengala"]
		_texto(str(inventario.cuantos(&"bengala")), caja.position + caja.size * Vector2(0.80, 0.82), int(caja.size.x * 0.28), LETRA, true)
	_boton_recargar()
	_ajustes_y_reloj()
	_arma_en_la_mano()
	_boton_selector()
	_boton_herramientas()
	_redondo(&"agacharse", "AGACHADO", Iconos.agachado, jugador.postura == Jugador.Postura.AGACHADO, 0.44)
	_redondo(&"acostarse", "ACOSTADO", Iconos.acostado, jugador.postura == Jugador.Postura.ACOSTADO, 0.50)
	_redondo(&"mirar", "", Iconos.ojo, false, 0.52)
	_redondo(&"laser", "LÁSER", Iconos.laser, juego.laser_puesto, 0.42, 0.46)
	if _botones.has(&"gafas"):
		_boton_gafas()
	if _botones.has(&"dron"):
		var caja: Rect2 = _botones[&"dron"]
		_panel(caja, false)
		var cual: Dron = juego.dron_de_turno()
		Callable(Iconos, "cuadro" if cual is DronChico else "dron").call(self, Vector2(caja.position.x + 38, caja.get_center().y), 17.0, LETRA)
		_texto("DRON", caja.get_center() + Vector2(4, 0), 25, LETRA)
		var queda: float = cual.bateria if cual != null else Dron.DURA      # en el editor de botones no hay dron
		_texto("%d s" % ceili(queda), Vector2(caja.end.x - 32, caja.get_center().y), 20, AMBAR if queda < Dron.DURA * 0.2 else APAGADO)
	if _botones.has(&"trato"):
		_panel(_botones[&"trato"], true)
		_texto_max("DAR / PEDIR", _centro(&"trato"), 25, LETRA, (_botones[&"trato"] as Rect2).size.x - 16)
	for par: Array in [[&"atender", "ATENDER"], [&"curar", "MÉDICO (%d)" % (juego.escuadra.curas if hay_escuadra() else 0)]]:
		if _botones.has(par[0]):
			var caja: Rect2 = _botones[par[0]]
			_panel(caja, true)
			Iconos.maletin(self, Vector2(caja.position.x + 28, caja.get_center().y), 14, LETRA)
			_texto_max_izq(par[1], Vector2(caja.position.x + 52, caja.get_center().y), 25, LETRA, caja.size.x - 60)


func _centro(id: StringName) -> Vector2:
	return (_botones[id] as Rect2).get_center() if _botones.has(id) else Vector2(-900, -900)


## Rayas de señal, de 0 a 5. El terreno la tapa: en lo hondo se pierde.
func senal() -> int:
	return ceili(juego.senal / 20.0) if juego.senal >= 8.0 else 0


const NUMEROS: Array[Color] = [Color("e8893a"), Color("55b4d8"), Color("7fc06b"), Color("a593e8")]

## El color de cada número. Con todos los operadores se repiten cada tres; el tuyo es solo tuyo.
static func color_de(i: int) -> Color:
	return NUMEROS[0] if i == 0 else NUMEROS[1 + (i - 1) % 3]

var _mapa_chico: Minimapa


## Lo que cae sobre el ocular ya se ve aumentado: ahí no va la marca de a simple vista.
func _en_el_vidrio(camara: Camera3D, punto: Vector3) -> bool:
	if not con_mira():
		return false
	var v := juego.vista_mira.hueco
	return camara.unproject_position(punto).distance_to(Vector2(v.x, v.y)) < v.z * 1.4


func _barra_superior() -> void:
	_brujula()
	if juego.energia.destello > 0.6:
		draw_circle(Vector2(size.x * 0.5 + 128, _margen.y + 62), 6, AMBAR)
	if inventario.cuantos(&"brujula") > 0:
		_texto("BRÚJULA EQUIPADA", Vector2(size.x * 0.5, _margen.y + 64), 18, Color(LETRA, 0.85))
	var linea := guia
	if not juego.en_encargo() and not blancos.is_empty():
		linea = "Placas %d de %d%s" % [derribados, blancos.size(), " • " + guia if guia != "" else ""]
	if linea != "" and not ordenes and not con_mira():
		var ancho := minf(_ancho(linea, 25) + 40, 800.0)
		var y := size.y * (0.276 if jugador.volando == null else 0.85)      # volando, arriba va la vela
		draw_style_box(_caja_estilo(Color(0.06, 0.08, 0.09, 0.55), 8), Rect2(size.x * 0.5 - ancho * 0.5, y - 21, ancho, 42))
		_texto_max(linea, Vector2(size.x * 0.5, y), 25, LETRA, ancho - 30.0)


## Botón redondo y translúcido, con su icono y su nombre corto.
func _redondo(id: StringName, texto: String, icono: Callable, encendido := false, tam := 0.40, luz := 0.40) -> void:
	if not _botones.has(id):
		return
	var caja: Rect2 = _botones[id]
	var r := caja.size.x * 0.5
	var c := caja.get_center()
	var tocado := tocando(id)
	if Mando.es_nueva():
		# En la nueva son grandes: casi todo el fondo se ve a través
		luz *= 0.42 if not juego.mundo.nevado else 1.15       # sobre la nieve, más oscuras: si no, lo blanco no se lee
	draw_circle(c, r, Color(0.30, 0.23, 0.11, 0.62) if tocado or encendido else Color(0.07, 0.08, 0.09, luz), true, -1.0, true)
	draw_arc(c, r - 2, 0, TAU, 64, Color(AMBAR if encendido else HUESO, 0.95 if tocado or encendido else 0.55), 2.5, true)
	var sube := r * 0.14 if texto != "" else 0.0
	icono.call(self, c - Vector2(0, sube), r * tam, Color(DORADO if encendido else LETRA, 0.92))
	if texto != "":
		_texto(texto, c + Vector2(0, r * 0.62), mini(clampi(int(r * 0.27), 15, 24), int(r * 3.0 / maxf(texto.length(), 1.0))), LETRA, true)


## MIRA: encendido mientras apuntas, con cualquier arma. Otro toque la baja.
func _boton_de_mira() -> void:
	_redondo(&"mira", "MIRA", Iconos.reticula, jugador.apuntando or con_mira(), 0.42, 0.26)


## Una placa: por dentro, lo que les queda a las dos que llevas puestas; el número, las de repuesto.
func _boton_placas() -> void:
	if not _botones.has(&"placas"):
		return
	_redondo(&"placas", "", Iconos.nada, false, 0.5, 0.46)
	var caja: Rect2 = _botones[&"placas"]
	var c := caja.get_center()
	var r := caja.size.x * 0.5
	var peor := minf(_estado_de(inventario.frente), _estado_de(inventario.espalda))
	Iconos.placa(self, c - Vector2(0, r * 0.06), r * 0.50, LED if peor <= 0.0 else (AMBAR if peor < 40.0 else LETRA))
	_texto(str(Ruedas.placas_guardadas(juego).size()), caja.position + caja.size * Vector2(0.82, 0.82), int(caja.size.x * 0.24), LETRA, true)


func _estado_de(c: Contenedor) -> float:
	return c.objetos[0].estado if not c.objetos.is_empty() else 0.0


## El botón de herramientas lleva el dibujo de la que saldrá con el toque corto.
func _boton_herramientas() -> void:
	if not _botones.has(&"telemetro"):
		return
	var cual := Ruedas.elegida(juego, &"herramientas")
	for o in Ruedas.opciones(juego, &"herramientas"):
		if o.id == cual:
			var puesta: bool = (cual == &"linterna" and juego.linterna_puesta) or (cual in [&"nocturna", &"termica"] and juego.nocturna) or (cual == &"laser" and juego.laser_puesto) or (cual == &"anemometro" and juego.anemometro.abierto)
			_redondo(&"telemetro", o.texto, Callable(Iconos, o.icono), puesta, 0.42)
			if not o.viva:
				draw_circle(_centro(&"telemetro"), (_botones[&"telemetro"] as Rect2).size.x * 0.5, Color(0, 0, 0, 0.30), true, -1.0, true)
	var caja: Rect2 = _botones[&"telemetro"]
	# Tres puntos: mantenerlo abre la rueda
	for k in 3:
		draw_circle(Vector2(caja.get_center().x + (k - 1) * caja.size.x * 0.10, caja.position.y + caja.size.x * 0.13), caja.size.x * 0.028, Color(LETRA, 0.85), true, -1.0, true)


## En la esquina de un botón rectangular: mantenerlo abre su rueda.
func _puntos_de_rueda(caja: Rect2) -> void:
	for k in 3:
		draw_circle(Vector2(caja.end.x - 14 - k * 9, caja.position.y + 11), 2.6, Color(LETRA, 0.85), true, -1.0, true)


## Por qué está bajando la vida, encima de la barra, con lo que lo arregla. Un toque lo usa.
func _motivos_de_vida() -> void:
	for i in 2:
		var id := StringName("motivo_%d" % i)
		if not _botones.has(id) or i >= _motivos.size():
			continue
		var m := _motivos[i]
		var caja: Rect2 = _botones[id]
		var late := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		var baja: bool = m.baja
		draw_style_box(_caja_estilo(Color(0.20, 0.045, 0.035, 0.86) if baja else Color(0.16, 0.12, 0.04, 0.80), 8), caja)
		draw_rect(caja, Color(m.color, 0.45 + 0.5 * late if baja else 0.45), false, 2.0)
		Callable(Iconos, m.icono).call(self, Vector2(caja.position.x + 24, caja.get_center().y), 13.0, m.color)
		var o := juego.remedio(m)
		var der := caja.end.x - 8
		if o != null:
			_foto(o.id, Rect2(der - 40, caja.position.y + 4, 40, caja.size.y - 8), 1.0, 1.3)
			_texto_der("USAR", Vector2(der - 44, caja.get_center().y), 17, DORADO)
			der -= 88
		else:
			# Lo que lo cura, apagado: no llevas
			_foto(m.cura[0], Rect2(der - 40, caja.position.y + 4, 40, caja.size.y - 8), 0.45, 0.9)
			_texto_der("FALTA", Vector2(der - 44, caja.get_center().y), 17, APAGADO)
			der -= 92
		_texto_max_izq(m.texto, Vector2(caja.position.x + 44, caja.get_center().y), 19, LETRA, der - caja.position.x - 48)


func _disparos() -> void:
	for id: StringName in [&"fuego", &"fuego_izq"]:
		if not _botones.has(id):
			continue
		_redondo(id, "", Iconos.bala, false, 0.50, 0.30)
		var espera := maxf(cargando, recargando)
		if espera > 0.0 and id == &"fuego":
			var r := (_botones[id] as Rect2).size.x * 0.5
			draw_arc(_centro(id), r - 7, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - espera), 48, AMBAR, 7, true)


## Mientras recargas, el mismo botón la cancela: lleva el avance alrededor y una X.
func _boton_recargar() -> void:
	var corre := recargando > 0.0
	_redondo(&"recargar_valle", "CANCELAR" if corre else "", Iconos.equis if corre else Iconos.recargar, cargador == 0 and not corre and arma != &"manos", 0.30 if corre else 0.52, 0.44)
	if corre and _botones.has(&"recargar_valle"):
		draw_arc(_centro(&"recargar_valle"), (_botones[&"recargar_valle"] as Rect2).size.x * 0.5 - 7, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - recargando), 48, AMBAR, 7, true)


## Una tarjeta por arma: silueta, balas puestas y balas de reserva. La que llevas en la mano tiene borde blanco.
func _tarjeta_de_arma(id: StringName, ranura: StringName) -> void:
	if not _botones.has(id) or ranura == &"":
		return
	var caja: Rect2 = _botones[id]
	var e := caja.size.y / 114.0
	var suya := ranura == arma
	var puesta := inventario.cargado(ranura)
	var quemado := jugador.con_corporal()      # con la cámara corporal, fondo más oscuro: el cielo sale blanco
	if puesta == null:
		draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.34 if not quemado else 0.74), 6), caja)
		_texto("VACÍA", caja.get_center(), int(24 * e), APAGADO)
		return
	draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.66 if suya else 0.44) if not quemado else Color(0.03, 0.04, 0.05, 0.80), 6), caja)
	draw_rect(caja, Color(1, 1, 1, 0.95) if suya else Color(BORDE, 0.35), false, 4.0 if suya else 1.5)
	_foto(Maquetas.clave(puesta), Rect2(caja.position + Vector2(caja.size.x * 0.24, 5 * e), Vector2(caja.size.x * 0.73, 62 * e)), 1.0 if suya else 0.75, 2.1)
	var y := caja.end.y - 24 * e
	var cuenta := balas_de(ranura)
	var hay := str(cuenta.x)
	_texto_en(Armeria.modo(puesta.id, puesta.auto).trim_prefix("De ").to_upper().replace("SEMIAUTOMÁTICA", "SEMI").replace("AUTOMÁTICA", "AUTO"), caja.position + Vector2(12, 17) * e, int(17 * e), AMBAR if puesta.auto else HUESO)
	var tam := int(38 * e)
	_texto_en(hay, Vector2(caja.position.x + 14 * e, y), tam, LED if puesta.balas == 0 else LETRA)
	_texto_en("/%d" % cuenta.y, Vector2(caja.position.x + 16 * e + _ancho(hay, tam), y + 3 * e), int(25 * e), LED if cuenta.x == 0 else LETRA)
	var datos: Dictionary = Armeria.ARMAS[puesta.id]
	var nombre: String = datos.breve
	if not puesta.tiros.is_empty() and datos.tipos.size() > 1:
		nombre = (Objeto.BALAS[puesta.tiros.back()].nombre as String).to_upper()
		if nombre.length() > 11:
			nombre = datos.breve
	_texto_der("RECARGANDO" if suya and recargando > 0.0 else nombre, Vector2(caja.end.x - 12 * e, y - 9 * e), int(17 * e), AMBAR if suya and recargando > 0.0 else APAGADO)
	_texto_der(texto_reserva(cuenta), Vector2(caja.end.x - 12 * e, y + 10 * e), int(19 * e), LED if cuenta.z == 0 else DORADO)
	if suya and recargando > 0.0:
		draw_rect(Rect2(caja.position + Vector2(6, caja.size.y - 9), Vector2((caja.size.x - 12) * (1.0 - recargando), 5)), AMBAR)


## Vida en blanco y, encima, lo que le queda a cada placa.
func _vida_y_placas() -> void:
	var caja := _lugar(&"vida")
	if not caja.has_area():
		return
	var e := caja.size.y / 62.0
	# Debajo o encima, lo que urge: poca vida o placas rotas
	var alerta := ""
	if vida.salud < 30.0:
		alerta = "VIDA BAJA"
	elif not inventario.torso.objetos.is_empty() and _estado_de(inventario.frente) <= 0.0 and _estado_de(inventario.espalda) <= 0.0:
		alerta = "SIN PLACAS"
	elif not inventario.torso.objetos.is_empty() and minf(_estado_de(inventario.frente), _estado_de(inventario.espalda)) <= 0.0:
		alerta = "PLACA %s ROTA" % ("DELANTERA" if _estado_de(inventario.frente) <= 0.0 else "TRASERA")
	if alerta != "" and hoja == &"":
		var late := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.007)
		_texto(alerta, Vector2(caja.get_center().x + 14 * e, caja.end.y - 3 * e), int(17 * e), Color(LED if vida.salud < 30.0 else AMBAR, late), true)
	var placas: Array[Objeto] = []
	for donde: Contenedor in ([inventario.frente, inventario.espalda, inventario.costado_izq, inventario.costado_der] if inventario.costado_izq.sostiene() else [inventario.frente, inventario.espalda]):
		placas.append(donde.objetos[0] if not donde.objetos.is_empty() else null)
	var suma := 0.0
	for p in placas:
		suma += p.estado / placas.size() if p != null else 0.0
	var x := caja.position.x + 62 * e
	var largo := caja.size.x - 66 * e
	var ya := caja.position.y + 12 * e
	var yb := caja.position.y + 36 * e
	Iconos.escudo(self, Vector2(caja.position.x + 9 * e, ya), 9 * e, LETRA if suma > 0.0 else APAGADO)
	_texto_en(str(roundi(suma)), Vector2(caja.position.x + 23 * e, ya), int(21 * e), LETRA, true)
	Iconos.cruz(self, Vector2(caja.position.x + 9 * e, yb), 9 * e, LETRA)
	_texto_en(str(roundi(vida.salud)), Vector2(caja.position.x + 23 * e, yb), int(21 * e), LED if vida.salud < 30.0 else LETRA, true)
	var medio := (largo - 6 * (placas.size() - 1)) / placas.size()
	for i in placas.size():
		var tramo := Rect2(x + i * (medio + 6), ya - 5 * e, medio, 10 * e)
		draw_rect(tramo.grow(1.5), Color(0, 0, 0, 0.45))
		if placas[i] != null:
			draw_rect(Rect2(tramo.position, Vector2(medio * placas[i].estado / 100.0, tramo.size.y)), Color("6ec3dd"))
	var barra := Rect2(x, yb - 6 * e, largo, 12 * e)
	draw_rect(barra.grow(1.5), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(barra.position, Vector2(largo * vida.salud / 100.0, barra.size.y)), LED if vida.salud < 30.0 else (AMBAR if vida.salud < 60.0 else Color("f4f2ea")))


## Tú y los tres tuyos, con su número, su vida y a cuánto están. Al tocarla salen las órdenes.
func _lista_escuadra() -> void:
	var caja := _lugar(&"ordenes") if _botones.has(&"ordenes") else Rect2()
	if not caja.has_area():
		return
	var e := caja.size.y / 224.0
	draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.55 if ordenes or tocando(&"ordenes") else 0.34), 8), caja)
	var filas: Array = [["Tú" if juego.campana.personaje == &"francotirador" else "Tú • %s" % Escuadra.NOMBRE[juego.campana.personaje], vida.salud, true, -1.0, [_estado_de(inventario.frente), _estado_de(inventario.espalda)]]]
	if hay_escuadra():
		for c: Companero in juego.escuadra.gente:
			filas.append([Escuadra.NOMBRE[c.rol], c.vida, c.en_forma(), c.global_position.distance_to(jugador.global_position), c.placas, c])
	else:
		filas.append_array([["Observador", 100.0, true, 8.0, [100.0, 100.0]], ["Radio", 100.0, true, 11.0, [100.0, 100.0]], ["Médico", 100.0, true, 14.0, [100.0, 100.0]]])
	var alto := caja.size.y / 4.0
	var late := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.007)
	if filas.size() > 4:
		_lista_larga(filas, caja, e, late)
		filas = [filas[0]]
	for i in mini(filas.size(), 4):
		var y := caja.position.y + alto * i
		var bien: bool = filas[i][2]
		draw_style_box(_caja_estilo(color_de(i), 4), Rect2(caja.position.x + 9 * e, y + 9 * e, 26 * e, 26 * e))
		_texto(str(i + 1), Vector2(caja.position.x + 22 * e, y + 22 * e), int(21 * e), Color("15171a"))
		_texto_en(filas[i][0], Vector2(caja.position.x + 46 * e, y + 21 * e), int(23 * e), LETRA if bien else LED, true)
		var placas: Array = filas[i][4]
		var dato := "" if (filas[i][3] as float) < 0.0 else "%d m" % roundi(filas[i][3])
		var tinta := APAGADO
		if not bien:
			dato = "CAÍDO %d s" % ceili((filas[i][5] as Companero).agonia) if filas[i].size() > 5 else "CAÍDO"
			tinta = Color(LED, late)
		elif filas[i].size() > 5 and (filas[i][5] as Companero).tarea != Companero.Tarea.NADA:
			dato = "SE CURA" if (filas[i][5] as Companero).tarea == Companero.Tarea.CURA else "CAMBIA PLACA"
			tinta = VERDE_SUAVE
		elif filas[i][1] < 35.0:
			dato = "VIDA BAJA"
			tinta = Color(LED, late)
		elif maxf(placas[0], placas[1]) <= 0.0:
			dato = "SIN PLACAS"
			tinta = Color(AMBAR, late)
		elif minf(placas[0], placas[1]) <= 0.0:
			dato = "PLACA ROTA"
			tinta = AMBAR
		_texto_der(dato, Vector2(caja.end.x - 10 * e, y + 19 * e), int(18 * e), tinta, true)
		# Las dos placas encima de la vida
		var medio := (caja.size.x - 56 * e - 5 * e) * 0.5
		for k in 2:
			var tramo := Rect2(caja.position.x + 46 * e + k * (medio + 5 * e), y + 35 * e, medio, 5 * e)
			draw_rect(tramo, Color(0, 0, 0, 0.5) if placas[k] > 0.0 else Color(LED, 0.35))
			draw_rect(Rect2(tramo.position, Vector2(tramo.size.x * (placas[k] as float) / 100.0, tramo.size.y)), Color("6ec3dd"))
		var barra := Rect2(caja.position.x + 46 * e, y + 43 * e, caja.size.x - 56 * e, 6 * e)
		draw_rect(barra, Color(0, 0, 0, 0.5))
		draw_rect(Rect2(barra.position, Vector2(barra.size.x * (filas[i][1] as float) / 100.0, barra.size.y)), LED if not bien else (AMBAR if filas[i][1] < 60.0 else Color("f4f2ea")))


const VERDE_SUAVE := Color("9fd58a")
const CORTO := {&"operador_radio": "Radio", &"observador": "Observ.", &"intendente": "Intend.", &"intel": "Intel.", &"temporada": "Sumin.", &"meteorologo": "Meteor."}

## Con más de tres van en dos columnas, cada uno con su vida, y de quien cae, los segundos que le quedan.
func _lista_larga(filas: Array, caja: Rect2, e: float, late: float) -> void:
	var n := filas.size() - 1
	var por := ceili(n / 2.0)
	var alto := (caja.size.y - 60 * e) / maxf(por, 5.0)
	var ancho := (caja.size.x - 14 * e) * 0.5
	for k in n:
		var f: Array = filas[k + 1]
		var c: Companero = f[5]
		var x := caja.position.x + 7 * e + (k / por) * ancho
		var y := caja.position.y + 56 * e + (k % por) * alto
		var bien: bool = f[2]
		draw_style_box(_caja_estilo(color_de(k + 1) if bien else Color(LED, late), 3), Rect2(x + 2 * e, y + 3 * e, 20 * e, 18 * e))
		_texto(str(k + 2), Vector2(x + 12 * e, y + 12.5 * e), int(15 * e), Color("15171a"))
		var medico := c.tarea == Companero.Tarea.CURA
		_texto_en(CORTO.get(c.rol, f[0]), Vector2(x + 27 * e, y + 12 * e), int(16 * e), LED if not bien else (VERDE_SUAVE if medico else LETRA), true)
		if not bien:
			_texto_der("%d s" % ceili(c.agonia), Vector2(x + ancho - 6 * e, y + 12 * e), int(16 * e), Color(LED, late), true)
		elif maxf(f[4][0], f[4][1]) <= 0.0:
			_texto_der("▢", Vector2(x + ancho - 6 * e, y + 12 * e), int(14 * e), AMBAR, true)
		var barra := Rect2(x + 2 * e, y + 22.5 * e, ancho - 10 * e, 3 * e)
		draw_rect(barra, Color(0, 0, 0, 0.5))
		draw_rect(Rect2(barra.position, Vector2(barra.size.x * (f[1] as float) / 100.0, barra.size.y)), LED if not bien else (AMBAR if f[1] < 60.0 else Color("f4f2ea")))


## Lo que oyen de ti y tu pulso. Se toca para ver el cuerpo entero.
func _indicador_cuerpo() -> void:
	if not _botones.has(&"cuerpo"):
		return
	var caja: Rect2 = _botones[&"cuerpo"]
	var e := caja.size.y / 54.0
	draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.62 if tocando(&"cuerpo") else 0.42), 8), caja)
	var y := caja.get_center().y
	Iconos.parlante(self, Vector2(caja.position.x + 25 * e, y), 13 * e, vida.color_ruido(), 1 if vida.ruido < 0.3 else (2 if vida.ruido < 0.6 else 3))
	_texto_en("OÍDO", Vector2(caja.position.x + 44 * e, y), int(18 * e), APAGADO)
	_texto_en("%d m" % roundi(vida.alcance_ruido()), Vector2(caja.position.x + 90 * e, y), int(24 * e), vida.color_ruido())
	var x := caja.position.x + caja.size.x * 0.62
	Iconos.corazon(self, Vector2(x + 6 * e, y), (10.0 + 2.5 * maxf(0.0, Supervivencia.latido(vida.fase))) * e, vida.color_pulso())
	_texto_en("%d lpm" % roundi(vida.pulso), Vector2(x + 24 * e, y), int(22 * e), LETRA)
	_luz_y_camuflaje(Rect2(caja.position.x, caja.end.y + 7, caja.size.x, 34 * e), e)


## Debajo del pulso: cuánta luz te da, en cinco marcas, y cuánto te ocultas. Más abajo, con qué te estás tapando.
func _luz_y_camuflaje(franja: Rect2, e: float) -> void:
	var x := juego.exposicion
	draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.42), 8), franja)
	var y := franja.get_center().y
	var tinte := Color("8fb8d8") if x.luz < 0.35 else (AMBAR if x.luz < 0.7 else Color("ffe08a"))
	Iconos.sol(self, Vector2(franja.position.x + 19 * e, y), 10 * e, tinte)
	var llenas := clampi(ceili(x.luz * 5.0 - 0.15), 0, 5)
	for k in 5:
		draw_rect(Rect2(franja.position.x + (38 + k * 13) * e, y - 7 * e, 9 * e, 14 * e), tinte if k < llenas else Color(1, 1, 1, 0.16))
	var cuanto := roundi(x.camuflaje * 100.0)
	Iconos.ojo(self, Vector2(franja.position.x + 128 * e, y), 11 * e, Colores.VERDE if cuanto >= 65 else (LETRA if cuanto >= 35 else AMBAR))
	_texto_en("%d %% oculto" % cuanto, Vector2(franja.position.x + 146 * e, y), int(20 * e), Colores.VERDE if cuanto >= 65 else (LETRA if cuanto >= 35 else AMBAR))
	var dice := ""
	if juego.nado.en_agua():
		dice = "%s • TE OYEN A %d m" % [juego.nado.texto(), roundi(vida.alcance_ruido())] if not juego.nado.bajo_el_agua() else juego.nado.texto()
	elif x.escondido != &"":
		dice = Exposicion.DICE[x.escondido]
	elif x.tapandose > 0.0:
		dice = "TAPÁNDOTE…"
	elif jugador.postura == Jugador.Postura.ACOSTADO and x.hay_con_que != &"" and juego.en_encargo():
		dice = "MANTÉN ACOSTARSE PARA TAPARTE"
	elif jugador.entre_matas:
		dice = "ENTRE LA MALEZA"
	if juego.nado.en_agua():
		pass
	elif dice == "" or (juego.cobijo.apoyado and x.escondido == &"" and x.tapandose <= 0.0):
		dice = juego.cobijo.texto()
	if x.escondido == &"" and x.tapandose <= 0.0 and x._quieto > 1.5 and x.letrero_del_suelo() != "":
		dice = x.letrero_del_suelo()
	if dice == "":
		return
	var otra := Rect2(franja.position.x, franja.end.y + 5, maxf(franja.size.x, _ancho(dice, int(18 * e)) + 20), 30 * e)
	draw_style_box(_caja_estilo(Color(0.07, 0.10, 0.07, 0.6), 8), otra)
	if x.tapandose > 0.0:
		draw_rect(Rect2(otra.position, Vector2(otra.size.x * x.tapandose, otra.size.y)), Color(Colores.VERDE, 0.35))
	_texto(dice, otra.get_center(), int(18 * e), Colores.VERDE if juego.nado.en_agua() and vida.alcance_ruido() < 8.0 or x.escondido != &"" or jugador.entre_matas or x.tapandose > 0.0 or juego.cobijo.apoyado or juego.cobijo.en == Cobijo.En.SOMBRA else (AMBAR if juego.cobijo.en == Cobijo.En.ASOMADO else LETRA))


func _boton_energia() -> void:
	if not _botones.has(&"energia"):
		return
	var caja: Rect2 = _botones[&"energia"]
	var e := caja.size.y / 54.0
	draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.62 if energia_abierta else 0.42), 8), caja)
	var b := inventario.bateria()
	var sol := Color("e8c35a") if juego.energia.ritmo > 0.02 else Color(0.75, 0.77, 0.77, 0.5)
	var c := Vector2(caja.position.x + 22 * e, caja.get_center().y)
	draw_circle(c, 6 * e, sol)
	for k in 8:
		var a := Vector2.from_angle(TAU * k / 8.0)
		draw_line(c + a * 9 * e, c + a * 13 * e, sol, 2.2, true)
	Iconos.pila(self, Vector2(caja.position.x + 59 * e, c.y), 17 * e, LED if vida.pila <= 15.0 or b == null or b.estado < 15.0 else LETRA, (b.estado if b != null else 0.0) / 100.0)


## Debajo del mapa: la hora, lo que falta para el objetivo y el cielo.
func _pie_del_mapa() -> void:
	if not _botones.has(&"minimapa"):
		return
	var caja: Rect2 = _botones[&"minimapa"]
	var e := caja.size.x / 262.0
	var cuadro := Rect2(caja.position, Vector2.ONE * caja.size.x)
	draw_rect(cuadro.grow(2), Color(1, 1, 1, 0.55), false, 2)
	var pie := Rect2(caja.position.x, cuadro.end.y + 3, caja.size.x, caja.size.y - caja.size.x - 3)
	draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.60), 4), pie)
	var lejos := "Cota %s m" % miles(cota())
	if is_instance_valid(juego.recogida) and juego.recogida.fase <= Recogida.Fase.POSADO:
		lejos = "Helicóptero %d m" % roundi(Vector2(juego.recogida.lugar.x - jugador.position.x, juego.recogida.lugar.z - jugador.position.z).length())
	elif objetivo >= 0.0:
		lejos = "Objetivo %s km" % decimal(objetivo / 1000.0)
	_texto(lejos, Vector2(pie.get_center().x, pie.position.y + 16 * e), int(21 * e), NARANJA if objetivo >= 0.0 and objetivo < 2060.0 else APAGADO)
	Iconos.nube(self, pie.position + Vector2(18, 43) * e, 11 * e, LETRA, clima.lluvia != Clima.Lluvia.NADA)
	_texto_max_izq("%s • %d °C" % [Clima.NOMBRE[clima.cielo], clima.grados], pie.position + Vector2(36, 43) * e, int(19 * e), APAGADO, caja.size.x - 44 * e)


func _poner_minimapa() -> void:
	if _mapa_chico == null:
		_mapa_chico = Minimapa.new()
		_mapa_chico.hud = self
		_mapa_chico.juego = juego
		add_child(_mapa_chico)
	_mapa_chico.visible = _botones.has(&"minimapa") and juego.trato == null and hoja in [&"", &"editor"]
	if _mapa_chico.visible:
		var caja: Rect2 = _botones[&"minimapa"]
		_mapa_chico.position = caja.position
		_mapa_chico.size = Vector2.ONE * caja.size.x


func _palanca() -> void:
	if not _pasivos.has(&"palanca"):
		return
	var e := Mando.escala(&"palanca") * (Mando.achica(size) if Mando.es_nueva() else 1.0)
	var centro := _palanca_centro if tocando(&"palanca") else _lugar(&"palanca").get_center()
	if _botones.has(&"carrera"):
		var capsula: Rect2 = _botones[&"carrera"]
		draw_style_box(_borde_capsula(carrera), capsula)
		var puede := vida.puede_correr(inventario.carga())
		Iconos.corredor(self, capsula.get_center() - Vector2(0, 11), 19, NARANJA if carrera else (LETRA if puede else Color(APAGADO, 0.5)))
		_texto("FIJADA" if carrera else "CORRER", capsula.get_center() + Vector2(0, 23), 17, NARANJA if carrera else LETRA)
	draw_circle(centro, 125 * e, Color(0.10, 0.11, 0.12, 0.34), true, -1.0, true)
	draw_arc(centro, 125 * e, 0, TAU, 72, Color(1, 1, 1, 0.34), 2.5, true)
	for eje: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var lado := Vector2(-eje.y, eje.x)
		draw_colored_polygon(PackedVector2Array([centro + eje * 108 * e, centro + eje * 96 * e + lado * 11 * e, centro + eje * 96 * e - lado * 11 * e]), Color(1, 1, 1, 0.6))
	var mando := centro + (Vector2(0, -0.3) if carrera else palanca) * 84 * e
	draw_circle(mando, 52 * e, Color(NARANJA, 0.45) if carrera else Color(0.55, 0.56, 0.55, 0.36 if palanca == Vector2.ZERO else 0.62), true, -1.0, true)
	draw_arc(mando, 52 * e, 0, TAU, 48, Color(1, 1, 1, 0.45), 2.5, true)


func _inclinar(id: StringName, lado: float) -> void:
	if not _botones.has(id):
		return
	var caja: Rect2 = _botones[id]
	var e := caja.size.y / 64.0
	draw_style_box(_caja_estilo(Color(0.30, 0.23, 0.11, 0.62) if jugador.ladeo == lado else Color(0.07, 0.08, 0.09, 0.38), 10), caja)
	var c := caja.get_center()
	Iconos.persona(self, c + Vector2(-lado * 14 * e, 0), 15 * e, Color(LETRA, 0.9))
	var f := c + Vector2(lado * 24 * e, 0)
	draw_colored_polygon(PackedVector2Array([f + Vector2(lado * 11, 0) * e, f + Vector2(-lado * 7, -12) * e, f + Vector2(-lado * 7, 12) * e]), Color(LETRA, 0.9))


## Mochila, acceso rápido y lo que aparece según lo que tengas cerca.
func _abajo() -> void:
	_cuadro_mochila()
	_cuadros_de_equipo()
	if _botones.has(&"rapido") and _botones.has(&"rapido_mas"):
		var arriba: Rect2 = _botones[&"rapido_mas"]
		var caja: Rect2 = _botones[&"rapido"]
		var e := caja.size.x / 108.0
		draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.46), 10), arriba.merge(caja))
		var f := arriba.get_center()
		draw_colored_polygon(PackedVector2Array([f + Vector2(-10, 6) * e, f + Vector2(10, 6) * e, f + Vector2(0, -8) * e]), LETRA)
		var cual := inventario.rapido
		var hay := inventario.cuantos(cual)
		_foto(cual, Rect2(caja.position + Vector2(8, 0) * e, Vector2(caja.size.x - 16 * e, 70 * e)), 1.0 if hay > 0 else 0.3)
		_texto_max("%s ×%d" % [CORTOS.get(cual, Objeto.CATALOGO[cual].nombre), hay], Vector2(caja.get_center().x, caja.end.y - 16 * e), int(19 * e), LETRA if hay > 0 else Color(LETRA, 0.4), caja.size.x - 8)
	for id: StringName in _botones:
		if String(id).begins_with("elegir_"):
			var opcion := StringName(String(id).trim_prefix("elegir_"))
			var caja: Rect2 = _botones[id]
			_panel(caja, opcion == inventario.rapido)
			_foto(opcion, Rect2(caja.position + Vector2(8, 5), Vector2(58, caja.size.y - 10)))
			_texto_max_izq("%s ×%d" % [CORTOS.get(opcion, Objeto.CATALOGO[opcion].nombre), inventario.cuantos(opcion)], caja.position + Vector2(76, caja.size.y * 0.5), 24, LETRA, caja.size.x - 84)
	if _botones.has(&"llenar"):
		_panel(_botones[&"llenar"], true)
		Iconos.gota(self, _centro(&"llenar") - Vector2(58, 0), 18, LETRA)
		_texto("LLENAR", _centro(&"llenar") + Vector2(18, 0), 26, LETRA)
	if _botones.has(&"sacar_agua"):
		var hay := juego.recolector.botellas()
		_panel(_botones[&"sacar_agua"], hay > 0)
		var caja: Rect2 = _botones[&"sacar_agua"]
		Iconos.gota(self, caja.position + Vector2(28, 32), 17, Color("8fd0ee"))
		_texto("SACAR AGUA  %d/%d" % [hay, int(Recolector.CABE)], caja.get_center() + Vector2(18, -6), 23, LETRA if hay > 0 else APAGADO)
		draw_rect(Rect2(caja.position + Vector2(52, 48), Vector2(194, 6)), Color(1, 1, 1, 0.16))
		draw_rect(Rect2(caja.position + Vector2(52, 48), Vector2(194 * juego.recolector.agua / Recolector.CABE, 6)), Color("6ec3dd"))
		_panel(_botones[&"guardar_recolector"])
		_texto("GUARDAR", _centro(&"guardar_recolector"), 25, LETRA)
	_agua()
	_dibujar_sacos()
	if _botones.has(&"filo"):
		_panel(_botones[&"filo"], true)
		_foto(inventario.filo.objetos[0].id, Rect2(_centro(&"filo") - Vector2(82, 34), Vector2(164, 42)))
		_texto("NEUTRALIZAR", _centro(&"filo") + Vector2(0, 23), 20, LETRA)
	if derribando >= 0.0:
		var barra := Rect2(size.x * 0.5 - 130, size.y * 0.80, 260, 8)
		draw_rect(barra, Color(0, 0, 0, 0.5))
		draw_rect(Rect2(barra.position, Vector2(260 * derribando, 8)), AMBAR)
	if _botones.has(&"limpiar_cerrojo"):
		_boton_de_limpiar(&"limpiar_cerrojo", "LIMPIAR CERROJO", juego.limpiando_cerrojo / Principal.TARDA_CERROJO)
	_redondo(&"lanzarse", "SALTAR", Iconos.paracaidas, true, 0.42)
	if _botones.has(&"abrir_vela"):
		var en_la_vela: bool = juego.salto.fase in [Salto.Fase.ABRE, Salto.Fase.VELA]
		_redondo(&"abrir_vela", "FRENAR" if en_la_vela else "ABRIR", Iconos.paracaidas, not en_la_vela, 0.42)
		if en_la_vela and juego.salto.freno > 0.02:
			var caja: Rect2 = _botones[&"abrir_vela"]
			draw_arc(caja.get_center(), caja.size.x * 0.5 + 9, -PI * 0.5, -PI * 0.5 + TAU * juego.salto._fuerza_freno, 48, AMBAR, 6, true)
	if _botones.has(&"despegar"):
		_panel(_botones[&"despegar"], true)
		_texto("DESPEGAR", _centro(&"despegar"), 27, LETRA)
	if _botones.has(&"recoger_vela"):
		_panel(_botones[&"recoger_vela"], juego.salto.recogiendo() >= 0.0)
		_texto("CANCELAR" if juego.salto.recogiendo() >= 0.0 else "DOBLAR VELA", _centro(&"recoger_vela"), 25, LETRA)
		if juego.salto.recogiendo() >= 0.0:
			var caja: Rect2 = _botones[&"recoger_vela"]
			draw_rect(Rect2(caja.position + Vector2(0, caja.size.y + 5), Vector2(caja.size.x * juego.salto.recogiendo(), 6)), AMBAR)
	if _botones.has(&"marcha"):
		_panel(_botones[&"marcha"], marcha)
		_texto("TIEMPO NORMAL" if marcha else "MARCHA ×4", _centro(&"marcha"), 27, NARANJA if marcha else LETRA)
	if _botones.has(&"abordar"):
		draw_style_box(_caja_estilo(Color("3f6a34"), 10), _botones[salida])
		_texto("SUBIR SIN MOCHILA" if juego.suelta.confirmando() else "SUBIR", _centro(salida), 30 if juego.suelta.confirmando() else 34, LETRA)
	if _botones.has(&"bote"):
		draw_style_box(_caja_estilo(Color("3f6a34"), 10), _botones[&"bote"])
		_texto("SUBIR SIN MOCHILA" if juego.suelta.confirmando() else "SUBIR AL BOTE", _centro(&"bote"), 30, LETRA)
	if _botones.has(&"puerta"):
		_panel(_botones[&"puerta"], true)
		_texto("%s PUERTA" % puerta, _centro(&"puerta"), 27, LETRA)
	if _botones.has(&"acostarse_cama"):
		var con_saco := juego.puede_dormir()
		_panel(_botones[&"acostarse_cama"], con_saco)
		_texto("DORMIR 1 HORA" if con_saco else "SIN SACO DE DORMIR", _centro(&"acostarse_cama"), 27 if con_saco else 23, LETRA if con_saco else APAGADO)
	if _botones.has(&"vivac"):
		_panel(_botones[&"vivac"], true)
		_texto("USAR EL VIVAC", _centro(&"vivac"), 27, LETRA)
	if _botones.has(&"recoger_cama"):
		_panel(_botones[&"recoger_cama"])
		_texto("RECOGER", _centro(&"recoger_cama"), 25, LETRA)
	if _botones.has(&"vehiculo"):
		_panel(_botones[&"vehiculo"], true)
		_texto_max(vehiculo, _centro(&"vehiculo"), 27, LETRA, (_botones[&"vehiculo"] as Rect2).size.x - 18)
	for par: Array in [[&"heli_sube", "▲ SUBIR"], [&"heli_baja", "▼ BAJAR"]]:
		if _botones.has(par[0]):
			_panel(_botones[par[0]], tocando(par[0]))
			_texto(par[1], _centro(par[0]), 30, LETRA)
	if _botones.has(&"heli_salta"):
		_panel(_botones[&"heli_salta"], true)
		_texto("SALTAR", _centro(&"heli_salta"), 29, LETRA)
	if en_helicoptero:
		_texto("%d m DE ALTO" % roundi(altura_de_vuelo), Vector2(size.x - _margen.x - 200, size.y * 0.745 - 112), 28, LETRA, true)
	if conduce >= 0.0:
		_texto("%d km/h" % roundi(conduce), Vector2(size.x - _margen.x - 200, size.y * 0.745 - 70), 46, LETRA, true)
	if _botones.has(&"arrastrar"):
		_panel(_botones[&"arrastrar"])
		_texto("ARRASTRAR", _centro(&"arrastrar"), 25, LETRA)
	if _botones.has(&"soltar_cuerpo"):
		_panel(_botones[&"soltar_cuerpo"], true)
		_texto("SOLTAR", _centro(&"soltar_cuerpo"), 29, LETRA)
	_boton_foto()
	if _botones.has(&"registrar"):
		_panel(_botones[&"registrar"], true)
		var que := "REGISTRAR"
		if bulto_cerca == inventario.fuera:
			que = "ABRIR TU MOCHILA"
		elif bulto_cerca.cuerpo != &"":
			que = "REVISAR" if bulto_cerca.por_revisar() else "ABRIR"
		elif bulto_cerca.mueble != &"":
			que = (bulto_cerca.dentro.nombre as String).to_upper()
		elif Principal.es_cargador_caido(bulto_cerca):
			que = "RECOGER CARGADOR"
		_texto_max("CANCELAR" if revisando >= 0.0 else que, _centro(&"registrar"), 29, LETRA, 240)
		if revisando >= 0.0:
			var c := _centro(&"registrar") - Vector2(0, 100)
			draw_circle(c, 52, Color(0.03, 0.04, 0.05, 0.75))
			draw_arc(c, 44, 0, TAU, 48, Color(HUESO, 0.3), 8, true)
			draw_arc(c, 44, -PI * 0.5, -PI * 0.5 + TAU * revisando, 48, AMBAR, 8, true)
			_texto("?", c, 40, LETRA)


## Bajar o salir a respirar, y el aire que queda.
func _agua() -> void:
	var n := juego.nado
	if _botones.has(&"sumergirse"):
		var caja: Rect2 = _botones[&"sumergirse"]
		_panel(caja, n.bajo_el_agua())
		if con_mira():
			Iconos.olas(self, caja.position + Vector2(caja.size.x * 0.5, 36), 20, LETRA, false)
			_texto("SUMERGIRSE", caja.position + Vector2(caja.size.x * 0.5, 76), 22, LETRA)
		else:
			Iconos.olas(self, caja.position + Vector2(40, caja.size.y * 0.5), 19, LETRA, n.bajo_el_agua())
			_texto("EMERGER" if n.bajo_el_agua() else "SUMERGIRSE", caja.get_center() + Vector2(24, 0), 27, LETRA)
	if (n.aire > 0.995 or con_mira()) and not n.bajo_el_agua():
		return
	var poco := n.aire < 0.22
	var barra := Rect2(size.x * 0.5 - 130, size.y * 0.775 - 62, 260, 14)
	draw_style_box(_caja_estilo(Color(0.04, 0.06, 0.07, 0.72), 7), barra.grow(4))
	var color := LED if poco else Color("8fd0ee")
	if poco and n.bajo_el_agua():
		color.a = 0.65 + 0.35 * sin(clima.tiempo * 9.0)
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * n.aire, barra.size.y)), color)
	_texto("AIRE  %d s" % ceili(n.aire * Nado.DURA_EL_AIRE), Vector2(size.x * 0.5, barra.position.y - 18), 21, LED if poco else LETRA, true)


# --- AJUSTAR BOTONES ------------------------------------------------------------

var elegido := &""                 ## el que se está moviendo
var _ed := {}                      ## los botones del propio editor
var _antes := {}                   ## cómo estaban al entrar, por si no guardas


func abrir_editor() -> void:
	_antes = {"perfil": Ajustes.perfil, "perfiles": Ajustes.perfiles.duplicate(true), "puesta": Ajustes.foto_distribucion()}
	elegido = &""


func _ubicar_editor() -> void:
	_ubicar_valle(true)
	_ed.clear()
	var m := _marco_editor().position
	_ed[&"ed_mano"] = Rect2(m, Vector2(560, 50))
	if _ed_chico:
		return
	for i in 3:
		_ed[StringName("ed_perfil_%d" % i)] = Rect2(m + Vector2(16 + i * 178, 56), Vector2(172, 58))
	_ed[&"ed_menos"] = Rect2(m + Vector2(16, 164), Vector2(84, 62))
	_ed[&"ed_mas"] = Rect2(m + Vector2(460, 164), Vector2(84, 62))
	_ed[&"ed_claro"] = Rect2(m + Vector2(16, 232), Vector2(84, 62))
	_ed[&"ed_opaco"] = Rect2(m + Vector2(460, 232), Vector2(84, 62))
	_ed[&"ed_gen_claro"] = Rect2(m + Vector2(16, 300), Vector2(84, 62))
	_ed[&"ed_gen_opaco"] = Rect2(m + Vector2(460, 300), Vector2(84, 62))
	_ed[&"ed_oculto"] = Rect2(m + Vector2(16, 372), Vector2(172, 62))
	_ed[&"ed_todo"] = Rect2(m + Vector2(194, 372), Vector2(172, 62))
	_ed[&"ed_base"] = Rect2(m + Vector2(372, 372), Vector2(172, 62))
	_ed[&"ed_salir"] = Rect2(m + Vector2(16, 442), Vector2(261, 62))
	_ed[&"ed_guardar"] = Rect2(m + Vector2(283, 442), Vector2(261, 62))


func _que_hay_en(donde: Vector2) -> StringName:
	var mejor := &""
	var menor := INF
	for id: StringName in Mando.SITIOS:
		var caja := Mando.caja(id, size, _margen)
		if caja.has_point(donde):
			var d := donde.distance_to(caja.get_center()) / caja.size.length()
			if d < menor:
				menor = d
				mejor = id
	return mejor


func _tocar_editor(dedo: int, donde: Vector2) -> void:
	for id: StringName in _ed:
		if not (_ed[id] as Rect2).grow(6).has_point(donde):
			continue
		_dedos[dedo] = id
		match id:
			&"ed_menos", &"ed_mas":
				if elegido != &"":
					Mando.agrandar(elegido, 0.1 if id == &"ed_mas" else -0.1, size, _margen)
			&"ed_claro", &"ed_opaco":
				if elegido != &"":
					Mando.aclarar(elegido, 0.1 if id == &"ed_opaco" else -0.1, size, _margen)
			&"ed_gen_claro", &"ed_gen_opaco":
				Ajustes.opacidad_general = clampf(snappedf(Ajustes.opacidad_general + (0.1 if id == &"ed_gen_opaco" else -0.1), 0.05), 0.2, 1.0)
			&"ed_oculto":
				if elegido in Ajustes.ocultos:
					Ajustes.ocultos.erase(elegido)
				elif elegido != &"" and not elegido in NO_SE_OCULTAN:
					Ajustes.ocultos.append(elegido)
			&"ed_todo":
				Ajustes._poner_distribucion(Ajustes.distribucion_limpia(Ajustes.distribucion))
			&"ed_base":
				# Cambia entre la nueva y la clásica dentro de la misma casilla
				Ajustes._poner_distribucion(Ajustes.distribucion_limpia(1 - Ajustes.distribucion))
				elegido = &""
			&"ed_perfil_0", &"ed_perfil_1", &"ed_perfil_2":
				Ajustes.cambiar_perfil(int(String(id).right(1)))
				elegido = &""
			&"ed_mano":
				_dedos[dedo] = &"ed_llevar"
				_agarre = donde - _marco_editor().position
				_ed_desde = donde
			&"ed_salir":
				Ajustes.perfil = _antes.perfil
				Ajustes.perfiles = _antes.perfiles
				Ajustes._poner_distribucion(_antes.puesta)
				boton.emit(&"ed_listo")
			&"ed_guardar":
				Ajustes.guardar()
				boton.emit(&"ed_listo")
		return
	# Dentro del panel no se agarra lo que quede debajo
	if _marco_editor().has_point(donde):
		_dedos[dedo] = &"nada"
		return
	elegido = _que_hay_en(donde)
	_dedos[dedo] = &"ed_mover" if elegido != &"" and not _dedos.values().has(&"ed_mover") else &"nada"
	_agarre = donde - Mando.caja(elegido, size, _margen).get_center() if elegido != &"" else Vector2.ZERO


var _agarre := Vector2.ZERO
var _ed_en := Vector2.INF           ## dónde arrastraste el panel; al centro mientras no lo muevas
var _ed_desde := Vector2.ZERO
var _ed_chico := false              ## recogido, para ver lo que tapa
## Sin estos no se puede jugar o no se puede volver al editor.
const NO_SE_OCULTAN: Array[StringName] = [&"ajustes", &"palanca", &"fuego", &"mira", &"vida"]


func _marco_editor() -> Rect2:
	var medida := Vector2(560, 50 if _ed_chico else 520)
	var p := _ed_en if _ed_en != Vector2.INF else Vector2(size.x * 0.5 - 330, size.y * 0.5 - 170)
	return Rect2(p.clamp(Vector2.ZERO, size - medida), medida)


func _dibujar_editor() -> void:
	var marco := _marco_editor()
	for id: StringName in Mando.SITIOS:
		var caja := Mando.caja(id, size, _margen)
		if id in Mando.REDONDOS:
			draw_arc(caja.get_center(), caja.size.x * 0.5 + 3, 0, TAU, 48, DORADO if id == elegido else Color(1, 1, 1, 0.30), 4.0 if id == elegido else 1.5, true)
		else:
			draw_rect(caja.grow(3), DORADO if id == elegido else Color(1, 1, 1, 0.30), false, 4.0 if id == elegido else 1.5)
		if id in Ajustes.ocultos:
			_texto("OCULTO", caja.get_center(), 19, LED, true)
	draw_style_box(_borde_capsula(false), marco)
	draw_style_box(_caja_estilo(Color(0.04, 0.045, 0.05, 0.93), 10), marco)
	draw_rect(marco, Color(DORADO, 0.5), false, 2.0)
	var x := marco.get_center().x
	var y := marco.position.y
	for k in 3:
		draw_line(Vector2(marco.position.x + 20, y + 17 + k * 8), Vector2(marco.position.x + 46, y + 17 + k * 8), APAGADO, 3.0)
	_texto_max("ARRASTRA UN BOTÓN PARA MOVERLO" if elegido == &"" else (Mando.SITIOS[elegido][4] as String).to_upper(), Vector2(x, y + 26), 25, DORADO if elegido != &"" else LETRA, 400)
	_texto("+" if _ed_chico else "−", Vector2(marco.end.x - 32, y + 24), 40, LETRA)
	if _ed_chico:
		return
	var hay := elegido != &""
	_texto("%s • %s" % [["Distribución nueva", "Distribución clásica"][Ajustes.distribucion], "tocada por ti" if not Ajustes.botones.is_empty() else "como viene"], Vector2(x, y + 140), 21, APAGADO)
	_texto("Tamaño %d %%" % roundi(Mando.escala(elegido) * 100.0) if hay else "Tamaño: toca un botón", Vector2(x, y + 195), 25, LETRA if hay else APAGADO)
	_texto("Opacidad %d %%" % roundi(Mando.opacidad(elegido) * 100.0) if hay else "Opacidad: toca un botón", Vector2(x, y + 263), 25, LETRA if hay else APAGADO)
	_texto("Opacidad de todos %d %%" % roundi(Ajustes.opacidad_general * 100.0), Vector2(x, y + 331), 25, LETRA)
	for par: Array in [[&"ed_perfil_0", "CASILLA 1"], [&"ed_perfil_1", "CASILLA 2"], [&"ed_perfil_2", "CASILLA 3"], [&"ed_menos", "−"], [&"ed_mas", "+"], [&"ed_claro", "−"], [&"ed_opaco", "+"], [&"ed_gen_claro", "−"], [&"ed_gen_opaco", "+"], [&"ed_oculto", "MOSTRAR" if elegido in Ajustes.ocultos else "OCULTAR"], [&"ed_todo", "RESTAURAR"], [&"ed_base", "VER CLÁSICA" if Ajustes.distribucion == 0 else "VER NUEVA"], [&"ed_salir", "CANCELAR"], [&"ed_guardar", "GUARDAR"]]:
		if _ed.has(par[0]):
			_panel(_ed[par[0]], par[0] == &"ed_guardar" or tocando(par[0]) or par[0] == StringName("ed_perfil_%d" % Ajustes.perfil))
			_texto(par[1], (_ed[par[0]] as Rect2).get_center(), 44 if (par[1] as String).length() == 1 else 22, LETRA if par[0] != &"ed_oculto" or (hay and not elegido in NO_SE_OCULTAN) else APAGADO)


# --- Escuadra, gafas y radio ---------------------------------------------------

func _voz() -> void:
	if voz_texto == "" or hoja != &"" or ordenes:
		return
	# En una línea si cabe entre los paneles; si no, en dos
	var tam := 30
	var sangria := _ancho(voz_quien + ":  ", tam)
	var lineas: Array[String] = [""]
	for palabra in voz_texto.split(" "):
		if lineas.size() == 1 and sangria + _ancho(lineas[0] + " " + palabra, tam) > (510.0 if con_mira() else 700.0):
			lineas.append(palabra)
		else:
			lineas[-1] = (lineas[-1] + " " + palabra).strip_edges()
	var ancho := 0.0
	for l in lineas:
		ancho = maxf(ancho, sangria + _ancho(l, tam))
	var alto := 50.0 + 36.0 * (lineas.size() - 1)
	_alto_voz = alto
	var y := size.y * 0.615 - alto if jugador.vista == Jugador.Vista.VALLE else (size.y * 0.845 - alto if con_mira() else size.y - _margen.y - 1 - alto)
	if jugador.vista == Jugador.Vista.VALLE and jugador.apuntando:
		y = size.y * 0.80 - alto          # al apuntar con el arma, debajo de ella: el centro queda libre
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
	# Con las manos ocupadas va a un lado, para que se vean
	var c := Vector2(size.x * 0.65, size.y * 0.40) if pase.has("tarda") else Vector2(size.x * 0.5, size.y * 0.5 + 130)
	draw_circle(c, 46, Color(0.03, 0.04, 0.05, 0.75))
	draw_arc(c, 38, 0, TAU, 48, Color(HUESO, 0.3), 7, true)
	draw_arc(c, 38, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - (pase.falta as float) / (pase.get("tarda", Escuadra.TARDA_EL_PASE) as float)), 48, AMBAR, 7, true)
	_texto(pase.texto, c + Vector2(0, 74), 26, LETRA, true)


func _boton_gafas() -> void:
	var caja: Rect2 = _botones[&"gafas"]
	_panel(caja, juego.nocturna)
	var y := caja.get_center().y
	Iconos.binoculares(self, Vector2(caja.position.x + 34, y), 14, Colores.VERDE if juego.nocturna else LETRA)
	_texto_en(("CALOR" if juego.con_clip() and inventario.clip.objetos[0].dato("termica") else "NVG") if jugador.con_lente() else ("DE MANO" if not inventario.nocturnas.objetos.is_empty() and inventario.nocturnas.objetos[0].dato("de_mano") else "NOCTURNA"), Vector2(caja.position.x + (56 if jugador.con_lente() else 52), y), 26 if jugador.con_lente() else 18, LETRA)
	Iconos.pila(self, Vector2(caja.end.x - (32 if jugador.con_lente() else 20), y), 16 if jugador.con_lente() else 11, LED if vida.pila_gafas <= 15.0 else LETRA, vida.pila_gafas / 100.0)


func _gajo(c: Vector2, i: int, r0: float, r1: float, hueco := 0.012, n := SENAS.size()) -> PackedVector2Array:
	var a := TAU * i / n - PI * 0.5
	var p := PackedVector2Array()
	for k in 17:
		p.append(c + Vector2.from_angle(a + lerpf(-PI / n + hueco, PI / n - hueco, k / 16.0)) * r1)
	for k in 17:
		p.append(c + Vector2.from_angle(a + lerpf(PI / n - hueco, -PI / n + hueco, k / 16.0)) * r0)
	return p


## La rueda de un botón: cada gajo con su dibujo, su nombre y su dato. Lo que no llevas sale apagado; lo que hace el toque corto lleva filo dorado.
func _dibujar_rueda() -> void:
	var c := _centro_ordenes()
	var abre := smoothstep(0.0, 1.0, _abre_rueda)
	var n := _ops.size()
	if n == 0:
		return
	var r0 := RUEDA.x
	var r1 := RUEDA.y * lerpf(0.86, 1.0, abre)
	var puesta := Ruedas.elegida(juego, rueda_de)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.02, 0.34 * abre))
	for i in n:
		var o: Dictionary = _ops[i]
		var marcada: bool = _op == o.id
		var viva: bool = o.viva
		var a := TAU * i / n - PI * 0.5
		var gajo := _gajo(c, i, r0, r1, 0.012, n)
		draw_colored_polygon(gajo, Color(0.035, 0.042, 0.048, (0.80 if viva else 0.62) * abre))
		if marcada:
			var fuerte := Color(1.0, 0.62, 0.12, 0.62) if viva else Color(0.75, 0.75, 0.75, 0.20)
			var colores := PackedColorArray()
			for k in 34:
				colores.append(fuerte if k < 17 else Color(fuerte, 0.08))
			draw_polygon(gajo, colores)
			draw_arc(c, r1 - 1, a - PI / n + 0.012, a + PI / n - 0.012, 24, Color("ffc25a") if viva else APAGADO, 4.0, true)
		elif puesta == o.id:
			draw_arc(c, r1 - 3, a - PI / n + 0.03, a + PI / n - 0.03, 24, DORADO, 5.0, true)
		draw_line(c + Vector2.from_angle(a + PI / n) * r0, c + Vector2.from_angle(a + PI / n) * r1, Color(1, 1, 1, 0.20 * abre), 1.5, true)
		var p := c + Vector2.from_angle(a) * lerpf(r0, r1, 0.52)
		var claro := abre * (1.0 if viva else 0.34)
		var tinta := Color(Color("fff3da") if marcada else LETRA, claro)
		if o.has("foto"):
			_foto(o.foto, Rect2(p - Vector2(62, 62), Vector2(124, 62)), claro, 1.7)
		else:
			Callable(Iconos, o.icono).call(self, p - Vector2(0, 28), 27.0, Color(o.color, claro) if o.has("color") else tinta)
		_negrita(o.texto, p + Vector2(0, 22), 21 if (o.texto as String).length() < 12 else 18, tinta)
		if o.get("dato", "") != "":
			_texto(o.dato, p + Vector2(0, 46), 20, Color(AMBAR if marcada else HUESO, claro), true)
	draw_arc(c, r1, 0, TAU, 96, Color(1, 1, 1, 0.26 * abre), 2.0, true)
	draw_circle(c, r0 - 6, Color(0.05, 0.058, 0.064, 0.92 * abre), true, -1.0, true)
	draw_arc(c, r0 - 6, 0, TAU, 72, Color(1, 1, 1, 0.34 * abre), 2.0, true)
	Callable(Iconos, Ruedas.ICONO[rueda_de]).call(self, c - Vector2(0, 30), 36.0, Color(LETRA, abre))
	var lineas: Array = Ruedas.TITULO[rueda_de]
	for k in lineas.size():
		_negrita(lineas[k], c + Vector2(0, 38 + k * 24), 21, Color(LETRA, abre))


## Las nueve señas alrededor del guante. La que está bajo el dedo se enciende en ámbar; la que cumplen lleva un filo dorado.
func _rueda_ordenes() -> void:
	var c := _centro_ordenes()
	var abre := smoothstep(0.0, 1.0, _abre)
	var r0 := RUEDA.x
	var r1 := RUEDA.y * lerpf(0.86, 1.0, abre)
	for i in SENAS.size():
		var id: StringName = SENAS[i][0]
		var marcada := _marcada == id
		var puesta := juego.escuadra.sena == id
		var a := TAU * i / SENAS.size() - PI * 0.5
		var gajo := _gajo(c, i, r0, r1)
		draw_colored_polygon(gajo, Color(0.035, 0.042, 0.048, 0.70 * abre))
		if marcada:
			# Resplandor que crece hacia el borde
			var colores := PackedColorArray()
			for k in 22:
				colores.append(Color(1.0, 0.62, 0.12, 0.62) if k < 11 else Color(1.0, 0.55, 0.10, 0.10))
			draw_polygon(gajo, colores)
			for k in 5:
				draw_arc(c, r1 + 3 + k * 5.0, a - PI / SENAS.size() + 0.012, a + PI / SENAS.size() - 0.012, 20, Color(1.0, 0.62, 0.14, 0.42 - k * 0.08), 6.0, true)
			draw_arc(c, r1 - 1, a - PI / SENAS.size() + 0.012, a + PI / SENAS.size() - 0.012, 20, Color("ffc25a"), 4.0, true)
		elif puesta:
			draw_arc(c, r1 - 3, a - PI / SENAS.size() + 0.03, a + PI / SENAS.size() - 0.03, 20, DORADO, 5.0, true)
		draw_line(c + Vector2.from_angle(a + PI / SENAS.size()) * r0, c + Vector2.from_angle(a + PI / SENAS.size()) * r1, Color(1, 1, 1, 0.20 * abre), 1.5, true)
		var p := c + Vector2.from_angle(a) * lerpf(r0, r1, 0.50)
		var lineas: Array = SENAS[i][1]
		var tinta := Color("fff3da") if marcada else LETRA
		(SENAS[i][3] as Callable).call(self, p - Vector2(0, 20 if lineas.size() == 1 else 30), 36.0 if marcada else 33.0, tinta)
		for k in lineas.size():
			_negrita(lineas[k], p + Vector2(0, (38 if lineas.size() == 1 else 27) + k * 23), 21, tinta)
	draw_arc(c, r1, 0, TAU, 96, Color(1, 1, 1, 0.26 * abre), 2.0, true)
	draw_circle(c, r0 - 6, Color(0.05, 0.058, 0.064, 0.88 * abre), true, -1.0, true)
	draw_arc(c, r0 - 6, 0, TAU, 72, Color(1, 1, 1, 0.34 * abre), 2.0, true)
	Iconos.guante_tactico(self, c - Vector2(0, 28), 44, LETRA)
	_negrita("SEÑALES", c + Vector2(0, 47), 21, LETRA)
	_negrita("DE COMBATE", c + Vector2(0, 70), 19, APAGADO)
	for par: Array in [[&"orden_fuego", "FUEGO", "LIBRE" if juego.escuadra.fuego_libre else "SI NOS VEN", juego.escuadra.fuego_libre], [&"orden_curar", "CURARME", "quedan %d" % juego.escuadra.curas, false]]:
		if _botones.has(par[0]):
			var caja: Rect2 = _botones[par[0]]
			draw_style_box(_caja_estilo(Color(0.05, 0.058, 0.064, 0.84), 8), caja)
			draw_rect(caja, Color(1, 1, 1, 0.22), false, 1.5)
			_negrita(par[1], caja.get_center() - Vector2(0, 12), 21, LETRA)
			_texto(par[2], caja.get_center() + Vector2(0, 14), 19, AMBAR if par[3] else APAGADO)


## Letra más gruesa: la misma, con un filo de su color.
func _negrita(texto: String, c: Vector2, tam: int, color: Color) -> void:
	var fuente := get_theme_default_font()
	var base := c + Vector2(-_ancho(texto, tam) * 0.5, (fuente.get_ascent(tam) - fuente.get_descent(tam)) * 0.5)
	draw_string_outline(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 7, Color(0, 0, 0, 0.55 * color.a))
	draw_string_outline(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 2, color)
	draw_string(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


## Abre la rueda. Debajo dice la seña que están cumpliendo.
func _boton_senas() -> void:
	if not _botones.has(&"senas"):
		return
	var cual: Array = SENAS[1]
	for s: Array in SENAS:
		if hay_escuadra() and s[0] == juego.escuadra.sena:
			cual = s
	var suelta: bool = cual[0] == &"orden_agrupar"
	_redondo(&"senas", "SEÑAS" if suelta else cual[2], Iconos.guante_tactico if suelta else cual[3], ordenes, 0.42, 0.46)


## Arriba, a los dos lados: AJUSTES, y el reloj con la batería y la señal.
func _ajustes_y_reloj() -> void:
	if _botones.has(&"menu"):
		var caja: Rect2 = _botones[&"menu"]
		var e := caja.size.y / 46.0
		draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.66 if tocando(&"menu") else 0.46), 8), caja)
		if caja.size.x < caja.size.y * 1.5:
			Iconos.engranaje(self, caja.get_center(), caja.size.y * 0.30, LETRA)
		else:
			Iconos.engranaje(self, Vector2(caja.position.x + 25 * e, caja.get_center().y), 13 * e, LETRA)
			_texto_en("AJUSTES", Vector2(caja.position.x + 47 * e, caja.get_center().y), int(23 * e), LETRA)
	if not _botones.has(&"menu_2"):
		return
	var marco := Mando.caja(&"reloj", size, _margen)
	var e := marco.size.y / 46.0
	var y := marco.get_center().y
	draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.60), 8), marco)
	var hora := juego.campana.hora()
	_texto_en("%02d:%02d" % [int(hora), int(fposmod(hora * 60.0, 60.0))], Vector2(marco.position.x + 14 * e, y), int(29 * e), LETRA)
	var b := inventario.bateria()
	var pila := b.estado if b != null else vida.pila_radio
	Iconos.pila(self, Vector2(marco.position.x + 122 * e, y), 17 * e, LED if pila <= 15.0 else LETRA, pila / 100.0)
	Iconos.senal(self, Vector2(marco.position.x + 172 * e, y - 2 * e), 15 * e, LETRA if juego.senal >= 30.0 else LED, senal())
	var boton_: Rect2 = _botones[&"menu_2"]
	draw_line(Vector2(boton_.position.x, marco.position.y + 9 * e), Vector2(boton_.position.x, marco.end.y - 9 * e), Color(1, 1, 1, 0.22), 1.5)
	Iconos.engranaje(self, boton_.get_center(), 13 * e, AMBAR if tocando(&"menu_2") else LETRA)


func tiene_selector() -> bool:
	return inventario.cargado(arma) != null and Armeria.ARMAS[inventario.cargado(arma).id].has("selector")


## Con el dedo en FUEGO, en el valle o dentro de la mira.
func disparando_en_mira() -> bool:
	return disparando()


## SEMI y AUTO, uno al lado del otro: se enciende el que está puesto.
func _boton_selector() -> void:
	if not _botones.has(&"selector"):
		return
	var caja: Rect2 = _botones[&"selector"]
	if not tiene_selector():
		# De cerrojo: si la vaina cae al suelo o se queda en la mano
		draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.62), 6), caja)
		if juego.guarda_vaina:
			draw_style_box(_caja_estilo(Color(AMBAR, 0.92), 4), caja.grow(-3))
		_texto_max("VAINA: GUARDAR" if juego.guarda_vaina else "VAINA: AL SUELO", caja.get_center(), int(caja.size.y * (0.46 if caja.size.y < 60 else 0.34)), Color("15181a") if juego.guarda_vaina else LETRA, caja.size.x - 16)
		return
	var auto := inventario.cargado(arma).auto
	draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.62), 6), caja)
	for k in 2:
		var parte := Rect2(caja.position + Vector2(k * caja.size.x * 0.5 + 3, 3), Vector2(caja.size.x * 0.5 - 6, caja.size.y - 6))
		var suya := (k == 1) == auto
		if suya:
			draw_style_box(_caja_estilo(Color(AMBAR, 0.92), 4), parte)
		_texto(["SEMI", "AUTO"][k], parte.get_center(), int(caja.size.y * (0.50 if caja.size.y < 60 else 0.36)), Color("15181a") if suya else LETRA)


## Bala, y cuántas quedan de las que caben. Se toca para recargar.
func _arma_en_la_mano() -> void:
	if not _botones.has(&"municion"):
		return
	var puesta := inventario.cargado(arma)
	if puesta == null:
		return
	var caja: Rect2 = _botones[&"municion"]
	var e := caja.size.y / 62.0
	draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.70 if tocando(&"municion") else 0.50), 6), caja)
	draw_rect(caja, Color(BORDE, 0.45), false, 1.5)
	var tipo: StringName = puesta.tiros.back() if not puesta.tiros.is_empty() else puesta.acepta()[0]
	var nombre := (Objeto.BALAS[tipo].nombre as String).to_upper()
	if tipo in [&"match", &"trazadora", &"perforante"]:
		nombre = ".338 " + nombre
	Iconos.bala(self, Vector2(caja.position.x + 24 * e, caja.get_center().y), 15 * e, LED if cargador == 0 else LETRA)
	var balas := balas_de(arma)
	var cuenta := texto_cargador(balas)
	if recargando > 0.0:
		_texto_der("RECARGANDO", Vector2(caja.end.x - 12 * e, caja.get_center().y), int(20 * e), AMBAR)
	else:
		_texto_der(cuenta, Vector2(caja.end.x - 12 * e, caja.position.y + 22 * e), int(27 * e), LED if balas.x == 0 else LETRA)
		_texto_der(texto_reserva(balas), Vector2(caja.end.x - 12 * e, caja.position.y + 46 * e), int(18 * e), LED if balas.z == 0 else DORADO)
		_texto_max_izq(nombre + "  •", Vector2(caja.position.x + 44 * e, caja.get_center().y), int(23 * e), LETRA, caja.size.x - 62 * e - maxf(_ancho(cuenta, int(27 * e)), _ancho(texto_reserva(balas), int(18 * e))))


## La mochila en su propio cuadro, con lo que pesa todo lo que llevas y lo que aguantas.
func _cuadro_mochila() -> void:
	if not _botones.has(&"mochila"):
		return
	var caja: Rect2 = _botones[&"mochila"]
	var e := caja.size.x / 136.0
	var carga := inventario.carga()
	draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.74 if tocando(&"mochila") else 0.54), 6), caja)
	draw_rect(caja, Color(LED if carga > 1.0 else HUESO, 0.70), false, 2.5)
	Iconos.mochila(self, Vector2(caja.get_center().x, caja.position.y + 46 * e), 31 * e, LETRA)
	_puntos_de_rueda(caja)
	if juego.suelta.hay():
		var aqui := juego.suelta.al_lado()
		_texto_max("EN EL SUELO", Vector2(caja.get_center().x, caja.position.y + 95 * e), int(18 * e), DORADO, caja.size.x - 10)
		_texto_max("AQUÍ" if aqui else "a %s m" % miles(ceili(juego.suelta.lejos())), Vector2(caja.get_center().x, caja.position.y + 118 * e), int(21 * e), Color("a9d08e") if aqui else AMBAR, caja.size.x - 10)
		return
	_negrita("MOCHILA", Vector2(caja.get_center().x, caja.position.y + 95 * e), int(19 * e), LETRA)
	_texto_max("%s / %s kg" % [decimal(inventario.kilos()), decimal(inventario.limite()).trim_suffix(",0")], Vector2(caja.get_center().x, caja.position.y + 118 * e), int(21 * e), LED if carga > 1.0 else (AMBAR if carga > 0.85 else Color("a9d08e")), caja.size.x - 10)


## Las casillas chicas de al lado: chaleco, portacargadores y granadas.
func _cuadros_de_equipo() -> void:
	for id in EQUIPO:
		if not _botones.has(id):
			continue
		var caja: Rect2 = _botones[id]
		var e := caja.size.y / 42.0
		var titulo := ""
		var dato := ""
		var icono := Iconos.chaleco
		var color := LETRA
		match id:
			&"ver_chaleco":
				titulo = "CHALECO"
				dato = "—"
				if not inventario.torso.objetos.is_empty():
					dato = "%d %%" % roundi(inventario.torso.objetos[0].estado)
				else:
					color = APAGADO
			&"ver_cargadores":
				titulo = "CARGAD."
				icono = Iconos.cargador
				var hay := cargadores_llenos()
				dato = "×%d" % hay
				color = LED if hay == 0 else LETRA
			_:
				titulo = "GRANADAS"
				icono = Iconos.granada
				var hay := Ruedas.cuantas_granadas(juego)
				dato = "×%d" % hay
				color = APAGADO if hay == 0 else LETRA
		draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.74 if tocando(id) else 0.50), 5), caja)
		draw_rect(caja, Color(HUESO, 0.42), false, 1.5)
		icono.call(self, Vector2(caja.position.x + 20 * e, caja.get_center().y), 13 * e, color)
		_texto_max_izq(titulo, Vector2(caja.position.x + 38 * e, caja.get_center().y), int(16 * e), APAGADO, caja.size.x - 50 * e - _ancho(dato, int(20 * e)))
		_texto_der(dato, Vector2(caja.end.x - 8 * e, caja.get_center().y), int(20 * e), color)


## Cargadores con balas para el arma que llevas en la mano.
func cargadores_llenos() -> int:
	var puesta := inventario.cargado(arma)
	return 0 if puesta == null else inventario.todo().filter(func(o: Objeto) -> bool: return o.balas > 0 and o.entra_en(puesta.id)).size()


## La radio, con su señal y su batería. Late en verde cuando ya puede llamar al helicóptero.
func _boton_radio() -> void:
	if not _botones.has(&"radio"):
		return
	var caja: Rect2 = _botones[&"radio"]
	var lista := salida == &"llamar"
	draw_style_box(_caja_estilo(Color(0.07, 0.09, 0.10, 0.62 if tocando(&"radio") else 0.42), 8), caja)
	if lista:
		var late := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.006)
		draw_rect(caja, Color(VERDE_RADIO, 0.20 + 0.25 * late))
		draw_rect(caja.grow(2), Color(VERDE_RADIO, 0.5 + 0.5 * late), false, 3)
	var e := caja.size.y / 54.0
	Iconos.radio(self, caja.position + Vector2(22, 29) * e, 18 * e, LETRA)
	_texto_en("RADIO" if not lista else "LLAMAR", caja.position + Vector2(42, 27) * e, int(22 * e), LETRA)
	var poca := vida.pila_radio <= 15.0
	Iconos.senal(self, caja.position + Vector2(130, 25) * e, 14 * e, LETRA if juego.senal >= 30.0 else LED, senal())
	Iconos.pila(self, caja.position + Vector2(169, 27) * e, 14 * e, LED if poca else LETRA, vida.pila_radio / 100.0)


const VERDE_RADIO := Color("6fbf5a")

## Metros sobre el nivel del mar. El Mirador queda a unos 1420.
func cota() -> int:
	return roundi(jugador.position.y + 1347.0)


const RUMBOS := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}

## Rumbo hacia donde mira, en grados: 0 es el norte y crecen hacia el este.
func rumbo() -> float:
	return fposmod(-rad_to_deg(jugador.guinada + jugador.mirada.x), 360.0)


## Brújula: grados y puntos cardinales en orden, cada 15 grados, con el rumbo actual al centro.
func _brujula() -> void:
	var c := Vector2(size.x * 0.5, _margen.y + 14)
	var medio := size.x * 0.068
	var por_grado := 4.2
	var fondo := Color(0.12, 0.14, 0.16, 0.36)
	if jugador.con_corporal():
		# La cámara corporal quema el cielo: aquí arriba lo blanco necesita un fondo oscuro
		fondo = Color(0.03, 0.04, 0.05, 0.74)
		draw_style_box(_caja_estilo(fondo, 8), Rect2(c.x - 108, c.y + 34, 216, 32))
	var nada := Color(fondo, 0.0)
	for lado: float in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([c + Vector2(0, -32), c + Vector2(lado * medio * 0.6, -32), c + Vector2(lado * medio * 0.6, 32), c + Vector2(0, 32)]), PackedColorArray([fondo, fondo, fondo, fondo]))
		draw_polygon(PackedVector2Array([c + Vector2(lado * medio * 0.6, -32), c + Vector2(lado * medio * 1.05, -32), c + Vector2(lado * medio * 1.05, 32), c + Vector2(lado * medio * 0.6, 32)]), PackedColorArray([fondo, nada, nada, fondo]))
	var ahora := rumbo()
	var g := ceili((ahora - medio / por_grado) / 5.0) * 5
	while g <= ahora + medio / por_grado:
		var x := (g - ahora) * por_grado
		var luz := 1.0 - smoothstep(medio * 0.62, medio, absf(x))
		var grado := posmod(g, 360)
		var p := c + Vector2(x, 4)
		if absf(x) < 34.0:
			pass
		elif RUMBOS.has(grado):
			_texto(RUMBOS[grado], p, 27, Color(LETRA, luz))
		elif grado % 15 == 0:
			_texto(str(grado), p, 21, Color(APAGADO, luz))
		elif grado % 10 == 0:
			draw_circle(p, 2.4, Color(APAGADO, luz * 0.8))
		g += 5
	# El rumbo exacto, entre dos rayas
	for lado: float in [-31.0, 31.0]:
		draw_line(c + Vector2(lado, -22), c + Vector2(lado, 26), Color(LETRA, 0.85), 2.5)
	_texto(RUMBOS.get(roundi(ahora) % 360, "%03d" % (roundi(ahora) % 360)), c + Vector2(0, 3), 30, LETRA, true)
	if objetivo >= 0.0:
		# Rombo naranja: el punto de tiro mientras caminas; después, el objetivo
		var a: Vector2 = Abierto.destino if Abierto.puesto else (Operaciones.PUNTO_DE_TIRO if objetivo > 2060.0 else Operaciones.JEFE)
		var d := a - Vector2(jugador.position.x, jugador.position.z)
		var x := clampf(rad_to_deg(angle_difference(deg_to_rad(ahora), atan2(d.x, -d.y))) * por_grado, -medio, medio)
		draw_colored_polygon(PackedVector2Array([c + Vector2(x, 20), c + Vector2(x + 9, 30), c + Vector2(x, 40), c + Vector2(x - 9, 30)]), NARANJA)
		# Sus metros, del lado del centro: son los del rombo, no los de lo que miras
		var cuanto := "%s m" % miles(roundi(objetivo))
		_texto(cuanto, c + Vector2(x + (-1.0 if x > 0.0 else 1.0) * (17.0 + _ancho(cuanto, 20) * 0.5), 31), 20, NARANJA, true)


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
	var caja := _marco_cuerpo()
	_panel(caja)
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
	Iconos.parlante(self, Vector2(fin, y), 13, vida.color_ruido(), 1 if vida.ruido < 0.3 else (2 if vida.ruido < 0.6 else 3))
	_texto_der("OÍDO:", Vector2(fin - 20, y), 23, APAGADO)


var _luz_arcos := 0.0

## Dos arcos junto al operador: piernas a la izquierda, aire a la derecha. Se esconden si están llenos.
var ceguera := 0.0                 ## lo blanco de una cegadora, de 0 a 1

func _arcos() -> void:
	if conduce >= 0.0:
		return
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


const CORTOS := {&"botella": "Botella", &"snack": "Frutos secos", &"chocolate": "Chocolate", &"galletas": "Galletas", &"carne_seca": "Carne seca", &"lata": "Lata", &"purificador": "Filtro", &"analgesico": "Analgésico", &"desinfectante": "Desinfect.", &"primeros_auxilios": "Primeros aux.", &"antibiotico": "Antibiótico", &"sales": "Sales", &"gasa": "Gasa", &"ferula": "Férula", &"botiquin_chico": "Botiquín chico", &"inyector_fuerza": "Esfuerzo", &"inyector_aliento": "Aliento", &"inyector_pulso": "Calma", &"inyector_coagulante": "Coagulante", &"botella_sucia": "Sin purificar", &"agua_sucia": "Sin purificar", &"colchoneta": "Colchoneta", &"colchon_inflable": "Colchón", &"saco": "Saco", &"agua": "Agua", &"racion": "Ración", &"barrita": "Barrita", &"botiquin": "Botiquín", &"kit_medico": "Kit médico", &"venda": "Venda", &"torniquete": "Torniquete", &"pila": "Pilas", &"pila_aa": "Pilas AA", &"manta": "Manta", &"abrigo": "Abrigo"}

func _foto(id: StringName, caja: Rect2, luz := 1.0, brillo := 1.0) -> void:
	var region := fotos.region_de(id)
	if id == &"agua":  # Una sola cantimplora
		region.size.x *= 0.5
	var factor := minf(caja.size.x / region.size.x, caja.size.y / region.size.y)
	draw_texture_rect_region(fotos.get_texture(), Rect2(caja.get_center() - region.size * factor * 0.5, region.size * factor), region, Color(brillo, brillo, brillo, luz))


func _fondo_hoja(titulo: String) -> Rect2:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.04, 0.55))
	var marco := _marco_hoja()
	_panel(marco)
	_panel(marco)
	_texto(titulo, marco.position + Vector2(marco.size.x * 0.5, 62), 38, LETRA)
	return marco


func _hoja_menu() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.02, 0.025, 0.66))
	var u := size.y / 1080.0
	_titulo("PAUSA", Vector2(size.x * 0.5, _margen.y + 40 * u), int(40 * u), LETRA, true)
	_texto(Operaciones.LISTA[Principal.campana.operacion].nombre, Vector2(size.x * 0.5, _margen.y + 84 * u), int(25 * u), APAGADO)
	for i in MENU.size():
		var id: StringName = MENU[i][0]
		if not _botones.has(id):
			return
		var caja: Rect2 = _botones[id]
		var c := Vector2(caja.get_center().x, caja.position.y + 78 * u)
		var viva := tocando(id) or id == &"seguir"
		draw_circle(c, 78 * u, Color(ORO_PAUSA, 0.30) if viva else Color(1, 1, 1, 0.10), true, -1.0, true)
		draw_circle(c, 66 * u, Color("d08a2e") if viva else Color("e9e4d8"), true, -1.0, true)
		draw_arc(c, 71 * u, 0, TAU, 64, ORO_PAUSA if viva else Color(1, 1, 1, 0.75), 3 * u, true)
		var tinta := Color("17191b") if not viva else Color("fff6e6")
		match id:
			&"armamento": Iconos.rifle(self, c, 42 * u, tinta)
			&"config": Iconos.engranaje(self, c, 33 * u, tinta)
			&"dejar": Iconos.puerta(self, c, 33 * u, tinta)
			&"seguir": draw_colored_polygon(PackedVector2Array([c + Vector2(-17, -28) * u, c + Vector2(30, 0) * u, c + Vector2(-17, 28) * u]), tinta)
		_titulo(MENU[i][1], Vector2(c.x, caja.end.y - 20 * u), int(30 * u), Color("f0b456"), true)
		if i > 0:
			var x := c.x - 169.0 * u
			draw_line(Vector2(x, c.y - 40 * u), Vector2(x, c.y + 40 * u), Color(1, 1, 1, 0.55), 2.0 * u)
	for fila: Array in MENU_CHICO:
		var texto: String = fila[1]
		match fila[0]:
			&"lluvia": texto = "CIELO: %s" % (Clima.NOMBRE[clima.cielo] as String).to_upper()
			&"guardias": texto += ": %s" % ("SÍ" if con_guardias else "NO")
			&"sonido": texto += ": %s" % ("SÍ" if con_sonido else "NO")
		var caja: Rect2 = _botones[fila[0]]
		draw_style_box(_caja_estilo(Color(0.36, 0.235, 0.085, 0.9) if tocando(fila[0]) else Color(0.08, 0.09, 0.10, 0.80), int(8 * u)), caja)
		_texto_max(Operaciones.nombrar(texto), caja.get_center(), int(24 * u), HUESO, caja.size.x - 24 * u)


const ORO_PAUSA := Color("eaa540")

## Dejar un encargo a medias no se cobra: se pregunta antes.
var _hay_punto := false              ## al caer: hay de dónde seguir

## La misión larga se puede guardar a la mitad.
func se_guarda() -> bool:
	return juego != null and Punto.se_puede(juego)


func _hoja_dejar() -> void:
	var marco := _fondo_hoja("¿SALIR A LA BASE?")
	var guarda := _botones.has(&"guardar_y_salir")
	_texto("Guárdala y sigue otro día desde aquí mismo." if guarda else "Abandonas el encargo y no lo cobras.", Vector2(marco.get_center().x, marco.position.y + 150), 29, LETRA if guarda else APAGADO)
	_texto("Si la abandonas, no la cobras." if guarda else "Lo que llevas encima vuelve contigo.", Vector2(marco.get_center().x, marco.position.y + 194), 29, APAGADO)
	for fila: Array in [[&"guardar_y_salir", "GUARDAR Y SALIR"], [&"a_la_base", "ABANDONAR" if guarda else "SALIR"], [&"menu", "SEGUIR AQUÍ"]]:
		if _botones.has(fila[0]):
			_panel(_botones[fila[0]], fila[0] == (&"guardar_y_salir" if guarda else &"menu"))
			_titulo(fila[1], _centro(fila[0]), 32, LETRA, true)


func _hoja_abatido() -> void:
	var fallo: Array = juego.encargo.por_que_fallo() if juego.encargo != null else []
	var marco := _fondo_hoja("TE ABATIERON" if fallo.is_empty() else "MISIÓN FALLIDA")
	var medio := marco.position.x + marco.size.x * 0.5
	var dice: Array = ["Acércate acostado, con la lluvia a favor,", "y cambia de sitio después de cada tiro."] if fallo.is_empty() else fallo
	for k in 2:
		_texto_max(dice[k], Vector2(medio, marco.position.y + 140 + k * 40), 28, APAGADO, marco.size.x - 40)
	for fila: Array in [[&"reiniciar", "DESDE LO GUARDADO" if _hay_punto else "REINTENTAR"], [&"guardias", "TALIBANES: %s" % ("SÍ" if con_guardias else "NO")], [&"a_la_base", "VOLVER A LA BASE"]]:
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


## Las marcas del mundo no se dibujan donde hay un botón o un panel.
func _tapa_un_boton(p: Vector2) -> bool:
	var marca := Rect2(p - Vector2(34, 50), Vector2(68, 52))
	for id: StringName in _botones:
		var caja: Rect2 = _botones[id]
		if id in Mando.REDONDOS:
			if (p - Vector2(0, 24)).distance_to(caja.get_center()) < caja.size.x * 0.5 + 26.0:
				return true
		elif caja.intersects(marca):
			return true
	return _lugar(&"vida").intersects(marca)


## Quién sospecha y desde dónde: ámbar mientras duda, rojo cuando ya te vio.
func _avisos_guardias() -> void:
	var camara := jugador.camara_activa()
	# Pasos que se oyen con el auricular: solo el lado, no la distancia
	for p in pasos_cerca:
		_flecha_hacia(p - jugador.global_position, 178.0, Color(HUESO, 0.35), 0.10, 4)
	var escritas: Array[Vector2] = []          # para no amontonar los metros de los que van juntos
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
		var p := juego.corporal.curvar(camara.unproject_position(g.global_position + Vector3(0, 2.25, 0)))
		if _tapa_un_boton(p):
			# Ni encima de los botones ni de los paneles: el arco de alrededor ya dice de qué lado está
			continue
		if con_escala() and Reticula.sobre_la_escala((p - centro_mira()) / pixeles_por_mil()):
			# Midiéndolo a ojo, su marca taparía los números
			continue
		if g.marcado:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(-10, -22), p + Vector2(10, -22)]), AMBAR)
			if escritas.all(func(q: Vector2) -> bool: return absf(q.x - p.x) > 62.0 or absf(q.y - p.y) > 24.0):
				escritas.append(p)
				_texto("%s m" % miles(roundi(de.length())), p - Vector2(0, 38), 22, LETRA, true)
		elif g.visto and Dificultad.de("marcas"):
			# Lo que señala el observador o la base: hueca, y con los metros solo si está cerca
			var claro := Color(HUESO, 0.9 if de.length() < 700.0 else 0.55)
			draw_polyline(PackedVector2Array([p + Vector2(0, -6), p + Vector2(-9, -20), p + Vector2(9, -20), p + Vector2(0, -6)]), claro, 2.5, true)
			if de.length() < 500.0 and escritas.all(func(q: Vector2) -> bool: return absf(q.x - p.x) > 62.0 or absf(q.y - p.y) > 24.0):
				escritas.append(p)
				_texto("%d m" % roundi(de.length()), p - Vector2(0, 36), 20, claro, true)
		if de.length() < 320.0 and (alerta or g.estado == Guardia.Estado.SOSPECHA or g.estado == Guardia.Estado.BUSCA) and g.hay_linea(camara.global_position):
			_texto("!" if alerta else "?", p - Vector2(0, 70 if g.marcado or g.visto else 26), 44, LED if alerta else AMBAR, true)


enum Dio { HERIDO, PLACA, CAYO }
var _dio := Dio.HERIDO
var _dio_hace := 9.0               ## segundos desde que le diste a alguien

## La marca de que le diste: abierta y blanca si sigue en pie, un escudo si lo paró su placa, y cerrada y roja si cayó.
func dio(como: Dio) -> void:
	if como == Dio.CAYO or _dio != Dio.CAYO or _dio_hace > 0.3:
		_dio = como
		_dio_hace = 0.0


func _marca_de_impacto() -> void:
	var dura := 0.75 if _dio == Dio.CAYO else 0.40
	if _dio_hace > dura:
		return
	var c := centro_mira() if con_mira() else size * 0.5
	if jugador.con_corporal():
		c = Vector2(size.x * 0.5, size.y * 0.27)      # arriba, para que no haga de punto central
	var a := 1.0 - smoothstep(dura * 0.55, dura, _dio_hace)
	var salta := 1.0 + 0.5 * maxf(0.0, 1.0 - _dio_hace / 0.10)
	var color: Color = [LETRA, Color("8fc7ea"), LED][_dio]
	if _dio == Dio.PLACA:
		Iconos.placa(self, c + Vector2(46, -40), 17 * salta, Color(color, a))
	for k in 4:
		var va := Vector2.from_angle(PI * 0.25 + PI * 0.5 * k)
		var de := (13.0 if _dio == Dio.CAYO else 19.0) * salta
		var hasta := de + (26.0 if _dio == Dio.CAYO else 13.0) * salta
		draw_line(c + va * de, c + va * hasta, Color(0, 0, 0, 0.5 * a), 9 if _dio == Dio.CAYO else 6, true)
		draw_line(c + va * de, c + va * hasta, Color(color, a), 5 if _dio == Dio.CAYO else 3, true)
	if _dio == Dio.CAYO:
		draw_arc(c, 46 * salta, 0, TAU, 48, Color(color, a * 0.8), 3, true)


func _dibujar_mira() -> void:
	# El arma y el mundo de afuera los dibuja VistaMira, debajo de esto
	if hoja == &"" and jugador.cuanto_apunta() > 0.85:
		_reticula(centro_mira(), radio_vivo())
		_linea_libre()
		_marca_del_observador()
	_dibujar_valle()
	if not (_botones.has(&"bajar") or _botones.has(&"menos")) or hoja != &"":
		return
	_torretas()
	if _pasivos.has(&"distancia"):
		var donde: Rect2 = _pasivos[&"distancia"]
		draw_style_box(_caja_estilo(Color(0.05, 0.06, 0.07, 0.72), 8), donde)
		_texto_max(_texto_de_distancia(), donde.get_center(), int(donde.size.y * 0.80), LED, donde.size.x - 20)
	_boton_marcar()
	_boton_foto()
	_sosteniendo(centro_mira(), radio_mira())
	if _botones.has(&"fijar_mira"):
		_panel(_botones[&"fijar_mira"], true)
		_texto("FIJAR", _centro(&"fijar_mira"), 26, LETRA, true)
	if _botones.has(&"limpiar_lente"):
		_boton_de_limpiar(&"limpiar_lente", "LIMPIAR LENTE", juego.vista_mira.limpiando / VistaMira.TARDA_LIMPIAR)


## Con alguien en la cruz: blanca si entre los dos solo hay vidrio, ámbar si lo tapa una pared.
func _linea_libre() -> void:
	if not juego.encargo is Orilla or (juego.encargo as Orilla).linea == Orilla.Linea.NADA:
		return
	var libre := (juego.encargo as Orilla).linea == Orilla.Linea.LIBRE
	var c := centro_mira()
	var r := radio_vivo()
	var color := Color.WHITE if libre else AMBAR
	draw_circle(c, 4.5, Color(0, 0, 0, 0.6), true, -1.0, true)
	draw_circle(c, 3.0, color, true, -1.0, true)
	for k in 4:
		var va := Vector2.from_angle(PI * 0.25 + PI * 0.5 * k)
		draw_line(c + va * r * 0.17, c + va * r * 0.23, color, 3, true)
	_texto("LÍNEA LIBRE" if libre else "LO TAPA LA PARED", c + Vector2(0, -r * 0.56), 22, color, true)


## El aumento, la elevación y la deriva en tres filas. Con una distancia medida, la elevación que le toca sale al lado.
func _torretas() -> void:
	var digital := juego.zoom_digital() > 1.0
	var lado := lado_de_deriva()
	for k: Array in [[&"menos", &"mas", "%d×%s" % [int(jugador.zoom()), " digital" if digital else ""], "", 34], [&"bajar", &"subir", decimal(torreta), "elevación", 30], [&"izquierda", &"derecha", decimal(absf(deriva)) + (" " + lado if lado != "" else ""), "deriva", 30]]:
		if not _botones.has(k[0]):
			if k[0] != &"menos":
				continue
			_panel(_botones[&"como_medir"], not Ajustes.sabe_medir)
			_texto_max("4× · CÓMO MEDIR", _centro(&"como_medir"), 27, LETRA, (_botones[&"como_medir"] as Rect2).size.x - 20)
			continue
		var a: Rect2 = _botones[k[0]]
		var z: Rect2 = _botones[k[1]]
		var medio := Rect2(a.end.x + 5, a.position.y, z.position.x - a.end.x - 10, a.size.y)
		draw_style_box(_caja_estilo(Color(0.05, 0.06, 0.07, 0.62), 8), medio)
		var c := medio.get_center()
		if k[3] == "":
			# El aumento de ahora y, debajo, hasta dónde llega esta mira
			var pasos := jugador.aumentos()
			_texto(k[2], c - Vector2(0, 11), 24 if digital else k[4], AMBAR if digital else LETRA, true)
			_texto("de %d a %d" % [int(pasos[0]), int(pasos[-1])], c + Vector2(0, 18), 19, Color(LETRA, 0.65), true)
		else:
			_texto(k[2], c - Vector2(0, 11), k[4], LETRA, true)
			var pide: bool = k[0] == &"bajar" and distancia > 0.0 and not is_nan(correccion_ideal) and Dificultad.de("marcas")
			_texto("%s m: %s" % [miles(roundi(distancia)), decimal(correccion_ideal)] if pide else k[3], c + Vector2(0, 18), 19, DORADO if pide else Color(LETRA, 0.65), true)
	for f: Array in [[&"menos", "−"], [&"mas", "+"]]:
		if not _botones.has(f[0]):
			continue
		_boton_de_torreta(f[0])
		_texto(f[1], _centro(f[0]), 44, LETRA)
	for f: Array in [[&"bajar", Vector2.DOWN], [&"subir", Vector2.UP], [&"izquierda", Vector2.LEFT], [&"derecha", Vector2.RIGHT]]:
		if not _botones.has(f[0]):
			continue
		_boton_de_torreta(f[0])
		var va: Vector2 = f[1]
		var de := Vector2(-va.y, va.x)
		var p := _centro(f[0])
		draw_colored_polygon(PackedVector2Array([p + va * 13, p - va * 10 + de * 17, p - va * 10 - de * 17]), LETRA)
	if _botones.has(&"deriva_cero"):
		_panel(_botones[&"deriva_cero"])
		_texto_max("DERIVA A 0", _centro(&"deriva_cero"), 22, LETRA, (_botones[&"deriva_cero"] as Rect2).size.x - 10)


func _boton_de_torreta(id: StringName) -> void:
	draw_style_box(_caja_estilo(Color(0.30, 0.23, 0.11, 0.80) if tocando(id) else Color(0.05, 0.06, 0.07, 0.62), 8), _botones[id])


## LIMPIAR LENTE, con su avance.
func _boton_de_limpiar(id: StringName, texto: String, avance: float) -> void:
	var caja: Rect2 = _botones[id]
	_panel(caja, true)
	_texto_max(texto, caja.get_center(), 24, LETRA, caja.size.x - 18)
	if avance >= 0.0:
		draw_rect(Rect2(caja.position + Vector2(12, caja.size.y - 11), Vector2((caja.size.x - 24) * minf(1.0, avance), 5)), DORADO)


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
	if _botones.has(&"misil_luz"):
		var luz: Rect2 = _botones[&"misil_luz"]
		var misil := juego.misiles()
		_panel(luz, tocando(&"misil_luz"))
		_texto_max("MISIL", luz.get_center() - Vector2(0, luz.size.y * 0.18), 40, LETRA if misil.por_que_no() == "" or misil.falta >= 0.0 else APAGADO, luz.size.x - 16)
		_texto_max("quedan %d · mantén" % misil.quedan if misil.espera <= 0.0 else "en %d s" % ceili(misil.espera), luz.get_center() + Vector2(0, luz.size.y * 0.20), 26, LETRA, luz.size.x - 16)
		if misil.fijo > 0.0:
			draw_rect(Rect2(luz.position.x, luz.end.y - 8, luz.size.x * misil.fijo, 8), LED)
			draw_arc(c, 46, -PI * 0.5, -PI * 0.5 + TAU * misil.fijo, 48, LED, 6, true)
	_selector_zoom()
	_palanca()
	_redondo(&"agacharse", "AGACHADO", Iconos.agachado, jugador.postura == Jugador.Postura.AGACHADO, 0.44)
	_redondo(&"acostarse", "ACOSTADO", Iconos.acostado, jugador.postura == Jugador.Postura.ACOSTADO, 0.50)
	_redondo(&"saltar", "SALTAR", Iconos.saltar)
	_vida_y_placas()
	_motivos_de_vida()


func _esquinas(c: Vector2, medio: Vector2, largo: float, grueso: float, color := LED) -> void:
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var e := c + Vector2(medio.x * sx, medio.y * sy)
			for capa: Array in [[Color(0, 0, 0, 0.45), grueso + 4.0], [color, grueso]]:
				draw_line(e + Vector2(grueso * 0.5 * sx, 0), e - Vector2(largo * sx, 0), capa[0], capa[1])
				draw_line(e + Vector2(0, grueso * 0.5 * sy), e - Vector2(0, largo * sy), capa[0], capa[1])


func pixeles_por_mil() -> float:
	return size.y * 0.5 / tan(jugador.campo() * 0.5) * Balistica.MIL


## Negra como grabada en el vidrio. Sobre lo oscuro no se leería: en la térmica va clara, y de noche sin visor se enciende con tu color.
func tinta_mira() -> Color:
	if juego.termica():
		return Color(0.93, 0.95, 0.96, 0.92)
	if not juego.nocturna and Principal.campana.es_noche():
		return Color((Apariencia.de_reticula(inventario.cargado(arma))[1] as Color).darkened(0.15), 0.85)
	return TINTA_MIRA


## Dos reglas en metros, de 100 en 100. Arriba de la cruz no hay marcas, para ver limpio el blanco:
##  - hacia los lados, el ancho: un canto en el centro, y el otro marca la distancia
##  - hacia abajo, la caída: dónde pega la bala a cada distancia con la torreta como está ahora
## El resto del dibujo es de cada mira: está en Reticula y se arma sobre las distancias escritas.
func _reticula(c: Vector2, r: float) -> void:
	var tinta := tinta_mira()
	# La forma y el color del centro son de la personalización
	var suya := Apariencia.de_reticula(inventario.cargado(arma))
	if con_escala():
		Reticula.con_escala(self, c, r, pixeles_por_mil(), tinta, suya[1], Reticula.puntas_de(caidas, torreta))
		return
	if suya[0] == &"punto":
		draw_circle(c, 2.2, suya[1], true, -1.0, true)
	else:
		Apariencia.reticula(self, c, 13, suya[0], suya[1])
	var ancho := PackedFloat32Array()
	var caida := PackedFloat32Array()
	for i in caidas.size():
		var d := (i + 1) * 100.0
		ancho.append(Blanco.ANCHO_REAL / d / Balistica.MIL)
		caida.append(caidas[i] - torreta)
	var filas := PackedFloat32Array()
	# Las reglas en metros son de los rifles de precisión: un fusil llega a 380 m y su tiro es directo
	if juego.de_mira():
		_regla(c, r, Vector2.RIGHT, ancho)
		_regla(c, r, Vector2.LEFT, ancho)
		filas = _regla(c, r, Vector2.DOWN, caida)
	var libre := Reticula.dibujar(self, c, r, inventario.puesto.mira, jugador.zoom(), tinta, suya[1], filas)
	for i in filas.size():
		_texto_en(str(_metros_escritos[i]), c + Vector2(libre[i] + 7.0, filas[i]), 20, tinta)


var _metros_escritos := PackedInt32Array()

## Devuelve a cuántos píxeles del centro quedaron las distancias escritas.
func _regla(c: Vector2, r: float, eje: Vector2, mils: PackedFloat32Array) -> PackedFloat32Array:
	var escritas := PackedFloat32Array()
	var tinta := tinta_mira()
	_metros_escritos.clear()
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
		var con_texto := absf(x - ultimo_texto) >= hueco and x > (46.0 if vertical else 72.0)
		# Las de los lados cuelgan de la línea: por encima no asoma nada
		var cruz := Vector2(-eje.y, eje.x) * (13.0 if con_texto else 7.0)
		draw_line(p - cruz if vertical else p, p + (cruz if vertical else cruz.abs()), tinta, 1.4, true)
		if con_texto:
			ultimo_texto = x
			escritas.append(x)
			_metros_escritos.append((i + 1) * 100)
			if not vertical:
				_texto(str((i + 1) * 100), p + Vector2(0, 27), 20, tinta)
	return escritas


func _texto_de_distancia() -> String:
	if midiendo:
		return "· · ·"
	if distancia == -2.0:
		return "CIELO"
	if distancia == -3.0:
		return "MÁS DE %s m" % miles(roundi(juego.alcance_laser()))
	return "%s m" % miles(roundi(distancia)) if distancia >= 0.0 else "TOCA MEDIR"


## Por el telémetro, la distancia va dentro de su ventana.
func _lectura(c: Vector2, r: float) -> void:
	var p := c + Vector2(0, r * 0.70)
	var e := clampf(r / 460.0, 0.66, 1.0)
	draw_style_box(_caja_estilo(Color(0, 0, 0, 0.72), int(16 * e)), Rect2(p - Vector2(150, 38) * e, Vector2(300, 76) * e))
	_texto_max(_texto_de_distancia(), p, int(48 * e), LED, 276.0 * e)


## MARCAR: se lo pides al observador. Sin él queda apagado y mides tú con el telémetro.
func _boton_foto() -> void:
	if _botones.has(&"ver_foto"):
		_panel(_botones[&"ver_foto"], true)
		_texto_max("VOLVER" if juego.viendo_la_foto() else "VER FOTO", _centro(&"ver_foto"), 27, LETRA, (_botones[&"ver_foto"] as Rect2).size.x - 20)


## Mientras sostienes la mira en alguien: una barra corta bajo el centro. No dice quién es.
func _sosteniendo(c: Vector2, r: float) -> void:
	if not juego.encargo is Identificar:
		return
	var cuanto := 0.0
	for v in (juego.encargo as Identificar).vecinos:
		if not v.juzgado:
			cuanto = maxf(cuanto, v.mirado / Identificar.SOSTIENE)
	if cuanto < 0.12:
		return
	var e := clampf(r / 460.0, 0.66, 1.0)
	var caja := Rect2(c + Vector2(-80, r * 0.60 / e) * e, Vector2(160, 7) * e)
	draw_rect(caja.grow(2.0), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(caja.position, Vector2(caja.size.x * minf(cuanto, 1.0), caja.size.y)), AMBAR)


func _boton_marcar() -> void:
	if not _botones.has(&"marcar"):
		return
	var espera: bool = juego.esperando_observador
	_redondo(&"marcar", "ESPERA" if espera else "MARCAR", Iconos.binoculares, espera, 0.40)
	if not juego.hay_observador():
		draw_circle(_centro(&"marcar"), (_botones[&"marcar"] as Rect2).size.x * 0.5, Color(0, 0, 0, 0.35), true, -1.0, true)


## Lo que marcó el observador: la distancia encima, y nada más.
func _marca_del_observador() -> void:
	var punto: Vector3 = juego.punto_marcado()
	var camara := jugador.camara_activa()
	if punto == Vector3.INF or camara.is_position_behind(punto):
		return
	var p := camara.unproject_position(punto)
	if not Rect2(Vector2.ZERO, size).has_point(p):
		return
	var alto := 1.8 / punto.distance_to(jugador.ojos()) / Balistica.MIL * pixeles_por_mil() * 0.5
	var arriba := p - Vector2(0, clampf(alto, 10.0, 150.0) + 12.0)
	_esquinas(p, Vector2(maxf(alto * 0.6, 16), maxf(alto, 22)), 9, 3, AMBAR)
	draw_colored_polygon(PackedVector2Array([arriba, arriba + Vector2(-11, -17), arriba + Vector2(11, -17)]), AMBAR)
	if juego.metros_marcados > 0:
		_cartel("%s m" % miles(juego.metros_marcados), arriba - Vector2(0, 46), 28, AMBAR)


func _selector_zoom() -> void:
	_boton_caja(&"menos", "−", false)
	_boton_caja(&"mas", "+", false)
	var zoom := (_botones[&"menos"] as Rect2).get_center().lerp((_botones[&"mas"] as Rect2).get_center(), 0.5)
	var digital := juego.zoom_digital() > 1.0
	_texto("%d×" % int(jugador.zoom()), zoom - Vector2(0, 14 if digital else 0), 42, LETRA)
	if digital:
		_texto("digital", zoom + Vector2(0, 26), 23, AMBAR)


## I a la izquierda, D a la derecha y nada en cero.
func lado_de_deriva() -> String:
	return "" if absf(deriva) < 0.05 else ("D" if deriva > 0.0 else "I")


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
	draw_circle(c, r, Color(color.lightened(0.25) if tocado else color, 0.85 if tocado else 0.42), true, -1.0, true)
	draw_arc(c, r - 2, 0, TAU, 64, Color(LETRA, 0.7), 3, true)
	_texto(texto, c, int(r * 0.42), LETRA)


func _boton_caja(id: StringName, texto: String, encendido: bool) -> void:
	var caja: Rect2 = _botones[id]
	draw_style_box(_caja_estilo(DORADO if encendido else Color("1f1f1f"), 18), caja)
	_texto(texto, caja.get_center(), (34 if texto.length() < 8 else 32) if texto.length() > 1 else 60, Colores.TINTA if encendido else LETRA)


func _cartel(texto: String, c: Vector2, tam: int, color: Color) -> void:
	var fuente := get_theme_default_font()
	var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	if ancho > size.x * 0.46:
		tam = int(tam * size.x * 0.46 / ancho)
		ancho = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_style_box(_caja_estilo(Color(0.04, 0.04, 0.04, 0.78), 16), Rect2(c - Vector2(ancho * 0.5 + 26, tam * 0.82), Vector2(ancho + 52, tam * 1.64)))
	_texto(texto, c, tam, color)
