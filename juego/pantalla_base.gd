class_name PantallaBase
extends Estante
## La Base de Operaciones: entrada, personaje y su ropa, contactos, operaciones, armería y suministros.
## Todo sin internet y sin nada de pago: el presupuesto se gana cumpliendo encargos.

const MODULOS: Array = [[&"personaje", "PERSONAJE", "Equipo, ropa y depósito", "chaleco"], [&"contactos", "CONTACTOS", "Encargos y apoyo", "personas"],
	[&"operaciones", "OPERACIONES", "Elegir la misión", "tablero"], [&"armero", "ARMERÍA", "Personalizar, limpiar y recargar", "rifle"],
	[&"suministros", "SUMINISTROS", "Comprar equipo y ropa", "caja"], [&"campo", "CAMPO DE TIRO", "Las cinco placas", "blanco"]]
## Los apartados de la tienda. Cada grupo se abre y enseña los suyos; tocar el grupo los junta todos.
const GRUPOS: Array = [
	[&"g_armas", "Armas", [[&"asalto", "Rifle de asalto"], [&"subfusil", "Subfusiles"], [&"tirador", "Rifle de tirador"], [&"cerrojo", "Rifle de cerrojo"], [&"ligera", "Ametralladora ligera"], [&"escopeta", "Escopeta"], [&"carabina", "Carabina"], [&"pistola", "Pistola"], [&"filo", "Cuchillos"]]],
	[&"g_balas", "Munición y piezas", [[&"municion", "Munición"], [&"cargadores", "Cargadores"], [&"piezas", "Miras y piezas"]]],
	[&"g_equipo", "Equipo", [[&"chalecos", "Chalecos y pecheras"], [&"placas", "Placas"], [&"cascos", "Cascos y gorras"], [&"auriculares", "Auriculares"], [&"mascaras", "Máscaras"], [&"mochilas", "Mochilas"], [&"ropa", "Capas y abrigo"]]],
	[&"g_medicina", "Medicina", [[&"medicinas", "Medicinas"], [&"lesiones", "Tratamiento de lesiones"], [&"kits", "Kits de medicina"], [&"farmacos", "Fármacos"]]],
	[&"g_campo", "Campo", [[&"comida", "Comida y agua"], [&"telemetros", "Telémetros"], [&"descanso", "Para dormir"], [&"herramientas", "Herramientas"]]]]
static var CATEGORIAS: Array = _todas_las_categorias()

static func _todas_las_categorias() -> Array:
	var c: Array = [[&"favorito", "Favoritos"]]
	for g: Array in GRUPOS:
		c.append_array(g[2])
	return c + [[&"todo", "Todo"]]


## El grupo de un apartado, o el mismo si ya es un grupo.
static func grupo_de(cual: StringName) -> StringName:
	for g: Array in GRUPOS:
		if g[0] == cual or g[2].any(func(x: Array) -> bool: return x[0] == cual):
			return g[0]
	return &""


var para_devolver: Array = []
var categoria := &"todo"
var _busca := LineEdit.new()
var _pila := -1.0                     ## lo que le queda al teléfono, de 0 a 1
var _pila_leida := 0


func _ready() -> void:
	super()
	_c = Principal.campana
	add_child(retratos)
	_busca.placeholder_text = "Ingresar objeto"
	_busca.add_theme_font_size_override("font_size", 27)
	for estado: Array in [["normal", LINEA], ["focus", NARANJA]]:
		var marco := _borde(Color(0.06, 0.072, 0.082, 1), estado[1], 1)
		marco.content_margin_left = 24
		_busca.add_theme_stylebox_override(estado[0], marco)
	_busca.visible = false
	add_child(_busca)


func entrar() -> void:
	get_tree().paused = true
	juego.hud.visible = false
	juego.lluvia.visible = false
	juego.desenfoque.visible = false
	juego.jugador._figura.visible = false
	juego.jugador._sombra.visible = false
	for b in juego.inventario.bultos:
		if b.nodo != null:
			b.nodo.visible = false
	juego.inventario.almacen = _c.deposito
	visible = true
	filtro = &"todo"
	_fotos.retratar()
	ir(&"entrada")
	if Ajustes.ofrecer:
		Ajustes.ofrecer = false
		Ajustes.guardar()
		avisar("Botones nuevos. Los tuyos de antes: AJUSTES, distribución 2", VERDE)
	if _c.movidas > 0:
		avisar("%s al depósito porque cambiaron las medidas" % ("Una cosa pasó" if _c.movidas == 1 else "%d cosas pasaron" % _c.movidas), AMBAR)
		_c.movidas = 0
	if not _c.informe.is_empty():
		if _c.auto_equipar and not _c.anterior.is_empty():
			_c.equipar_kit(_c.anterior)
			vestir()
		modal = &"informe"
	_medias = Punto.leer()
	if not _medias.is_empty():
		modal = &"medias"


var _medias := {}                    ## la misión que quedó a la mitad

func _pantalla_medias(marco: Rect2) -> void:
	var dice := Punto.resumen(_medias)
	var y := marco.position.y + 134
	for k in 2:
		_texto_max_izq(dice[k], Vector2(marco.position.x + 36, y), 31 - k * 3, LETRA if k == 0 else HUESO, marco.size.x - 72)
		y += 48
	_texto_max_izq("Si la dejas, no la cobras y vuelves con lo que tenías al salir.", Vector2(marco.position.x + 36, y + 8), 25, APAGADO, marco.size.x - 72)
	var w := (marco.size.x - 72 - 20) * 0.5
	boton(&"medias_dejar", Rect2(marco.position.x + 36, marco.end.y - 116, w, 84), "DEJARLA", false, 28)
	boton(&"medias_seguir", Rect2(marco.position.x + 56 + w, marco.end.y - 116, w, 84), "CONTINUAR", true, 30)


func ir(donde: StringName, pestana_nueva := &"") -> void:
	if cuadro != &"":
		cerrar_cuadro()
	seccion = donde
	sub = pestana_nueva
	elegido = null
	abierta = null
	_otra_vez = []
	cargando = null
	tarea = {}
	modal = &""
	pieza = &""
	elegida = &""
	_cerrar_aparte()
	ranura_abierta = &""
	_abierto = 0.0
	_cerrando = false
	_busca.visible = false
	_busca.release_focus()
	var camp := juego.campamento
	camp.vuelta = PI
	camp.posar(true)
	match donde:
		&"personaje":
			# La mochila y el depósito ya son parte de Equipar rápido
			sub = pestana_nueva if not pestana_nueva in [&"", &"equipamiento"] else &"rapido"
			if pestana_nueva == &"equipamiento":
				lado = &"deposito"
				_puntos.clear()
			filtro = &"todo"
			camp.encuadrar(&"equipar")
			retratos.pedir(Retratos.CONTACTOS.map(func(r: Dictionary) -> StringName: return r.id) if sub == &"elegir" else Gente.FIJOS, {})
			if sub == &"elegir":
				contacto = _c.personaje
			retratos.pedir(CUADROS.map(func(d: Array) -> StringName: return StringName("ropa_" + _que_lleva(d[0]))).filter(func(id: StringName) -> bool: return Vestuario.PIEZAS.has(StringName(String(id).trim_prefix("ropa_")))), juego.traje())
		&"armero":
			sub = pestana_nueva if pestana_nueva != &"" else &"mantenimiento"
			camp.encuadrar(&"mesa")
			if arma_vista == null or not arma_vista in mis_armas():
				arma_vista = mis_armas()[0] if not mis_armas().is_empty() else null
			camp.mostrar_arma(arma_vista)
		&"operaciones":
			_abrir_mapa()
		&"suministros":
			sub = pestana_nueva if pestana_nueva != &"" else &"comprar"
			filtro = &"todo"
			para_devolver.clear()
		&"cuaderno":
			sub = pestana_nueva if pestana_nueva != &"" else &"bajas"
		&"contactos":
			retratos.pedir(Retratos.CONTACTOS.map(func(r: Dictionary) -> StringName: return r.id), {})
		_:
			camp.encuadrar(&"entrada")


func _process(delta: float) -> void:
	if not visible:
		return
	_tiempo += delta
	_aviso_tiempo -= delta
	_apretado += delta
	_avanzar_tarea(delta)
	_rodar(delta)
	_mover_panel(delta)
	planeta.avanzar(delta)
	juego.vida.fase = fposmod(juego.vida.fase + delta * juego.vida.pulso / 60.0, 1000.0)
	queue_redraw()


# --- Dibujo ------------------------------------------------------------------------------

func _draw() -> void:
	_botones = {}
	_zonas = []
	_areas = []
	_recortes = {}
	match seccion:
		&"entrada": _entrada()
		&"personaje":
			match sub:
				&"elegir": _elegir()
				&"vida": _vida()
				&"paquetes": _paquetes()
				&"ropa": _pantalla_ropa()
				_: _todo_junto()
		&"contactos": _contactos()
		&"cuaderno": _cuaderno()
		&"operaciones":
			if sub == &"misiones":
				_misiones()
			else:
				_operaciones()
		&"armero":
			match sub:
				&"recarga": _recarga()
				&"libreta": _libreta()
				_:
					_taller()
					cabecera("ARMERÍA", PESTANAS_ARMERO, &"mantenimiento")
		&"suministros":
			match sub:
				&"devolver": _devolver()
				&"historial": _historial()
				&"ropa": _tienda_de_ropa()
				_: _comprar()
	if modal != &"":
		_botones = {}
		_zonas = []
		_areas = []
		velo(0.72)
		match modal:
			&"ficha": _ficha_articulo()
			&"salida": _salida()
			&"terreno": _terreno_de_mision()
			&"informe": _informe()
			&"faltas": _pantalla_faltas(_marco_modal(Vector2(1180, minf(size.y - 60, 400.0 + 74.0 * mini(8, _paquete.filas.size()))), "%s: lo que falta" % _paquete.nombre))
			&"medias": _pantalla_medias(_marco_modal(Vector2(980, 420), "%s quedó a la mitad" % Operaciones.LISTA[Operaciones.de_ahora(_medias.get("operacion", &"protector"))].nombre))
			&"cambio": _pantalla_cambio(_marco_modal(Vector2(1180, 640), "Tu escuadra está completa"))
	if not tarea.is_empty() and cargando == null:
		var donde := size * 0.5
		draw_circle(donde, 78, Color(0.03, 0.04, 0.05, 0.9))
		draw_arc(donde, 58, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - tarea.falta / tarea.total), 48, NARANJA, 8, true)
		_texto(tarea.texto, donde + Vector2(0, 104), 28, LETRA, true)
	if _moviendo and _agarrado != null:
		_arrastre_base()
	if _aviso_tiempo > 0.0:
		var ancho := _ancho(_aviso, 30) + 56
		var donde := Vector2(size.x * 0.5, size.y - 40) if ranura_abierta == &"" else Vector2(size.x * 0.68, size.y - 132)
		draw_style_box(_caja_estilo(Color(0.03, 0.04, 0.05, 0.95), 14), Rect2(donde - Vector2(ancho * 0.5, 27), Vector2(ancho, 54)))
		_texto(_aviso, donde, 30, _aviso_color)


func _arrastre_base() -> void:
	# Las ranuras donde entra lo que llevas en el dedo se encienden
	if seccion == &"personaje" and sub == &"rapido" and ranura_abierta == &"":
		var sobre := _ranura_en(_donde)
		for r: Array in RANURAS:
			var va := contenedores_de(r[0])[0].es_para(_agarrado.dato("ranura"))
			if va or r[0] == sobre:
				draw_rect(_caja_ranura(r), Color(NARANJA if va else HUESO, 1.0 if r[0] == sobre else 0.55), false, 4 if r[0] == sobre else 2)
	var directo := _celda_en(_donde)
	if not directo.is_empty():
		var a: Contenedor = directo[0]
		if _es_vista(a):
			# Filtrado no hay huecos de verdad: el borde va en lo que toques, o en todo el depósito
			var bajo := _objeto_en(directo)
			if bajo != null and bajo != _agarrado:
				var r := pasaria(_agarrado, a, bajo.celda, bajo.celda)
				var caja := Rect2((directo[2] as Vector2) + Vector2(_celda_vista(bajo)) * _celda, Vector2(bajo.medida()) * _celda)
				draw_rect(caja, NARANJA if r.bien else LED, false, 4)
			else:
				for z: Array in _zonas:
					if z[0] == a:
						draw_rect(z[3], NARANJA, false, 4)
		else:
			var sitio := directo
			if a.ranura == &"":
				var esquina := _celda_en(_donde - _agarre + Vector2.ONE * _celda * 0.5)
				if not esquina.is_empty() and esquina[0] == a:
					sitio = esquina
			_borde_de_destino(sitio, directo)
	_en_el_dedo()


# --- Entrada -------------------------------------------------------------------------------

const TARJETAS: Array = [[&"ir_personaje", "EQUIPAMIENTO", "Equipo, ropa y protección", &"casco"], [&"ir_armero", "ARMERÍA", "Personalizar, limpiar y recargar", &"rifle"],
	[&"ir_suministros", "SUMINISTROS", "Comprar equipo y provisiones", &"caja"], [&"ir_deposito", "MOCHILA Y DEPÓSITO", "Almacén e inventario", &"morral"]]
const CARBON := Color(0.095, 0.090, 0.084, 0.86)
const ORO := Color("e0912f")
const FILO := Color(0.62, 0.58, 0.52, 0.34)

func _cuadro(caja: Rect2, id := &"", radio := 9) -> void:
	if id != &"":
		_botones[id] = caja
	draw_style_box(_borde(Color(0.20, 0.17, 0.13, 0.94) if id != &"" and _bajo == id else CARBON, FILO, 1, radio), caja)


func _entrada() -> void:
	var u := minf(size.y / 1080.0, size.x / 1330.0)
	var m := _margen.x + 4.0
	# Barra de arriba, con una caída suave de sombra
	draw_rect(Rect2(0, 0, size.x, 108 * u), Color(0.055, 0.052, 0.048, 0.88))
	draw_line(Vector2(0, 108 * u), Vector2(size.x, 108 * u), Color(0.72, 0.68, 0.62, 0.42), 1.5)
	for k in 6:
		draw_rect(Rect2(0, (108 + k * 5) * u, size.x, 5 * u), Color(0, 0, 0, 0.16 * (1.0 - k / 6.0)))
	var w := _titulo("BASE DE OPERACIONES", Vector2(m, 42 * u), int(35 * u), LETRA)
	var hora := "Mirador • Cota %s m • Día %d • %s" % [miles(juego.hud.cota()), _c.dia(), _c.texto_hora()]
	_texto_en(hora, Vector2(m, 76 * u), int(22 * u), APAGADO)
	var x := m + maxf(w, _ancho(hora, int(22 * u))) + 26.0
	draw_line(Vector2(x, 26 * u), Vector2(x, 82 * u), FILO, 1.5)
	var plata := dolares(_c.presupuesto)
	var caja := Rect2(x + 24, 28 * u, _ancho(plata, int(30 * u)) + 104 * u, 54 * u)
	_cuadro(caja)
	Iconos.billete(self, caja.position + Vector2(40, 27) * u, 17 * u)
	_titulo(plata, caja.position + Vector2(74, 27) * u, int(29 * u), LETRA)
	_titulo(_clima(), Vector2(size.x * 0.5, 55 * u), int(27 * u), LETRA, true)
	x = size.x - m
	_botones[&"sonido"] = Rect2(x - 58 * u, 14 * u, 78 * u, 82 * u)
	Iconos.parlante(self, Vector2(x - 18 * u, 55 * u), 21 * u, HUESO if not Ajustes.inicio_mudo else Color(HUESO, 0.45), 2 if not Ajustes.inicio_mudo else 0)
	if Ajustes.inicio_mudo:
		draw_line(Vector2(x - 40 * u, 36 * u), Vector2(x + 2 * u, 74 * u), ORO, 4 * u, true)
	Iconos.bateria(self, Vector2(x - 82 * u, 55 * u), 18 * u, HUESO, pila_del_telefono())
	caja = Rect2(x - 302 * u, 28 * u, 178 * u, 54 * u)
	_cuadro(caja, &"ajustes")
	Iconos.engranaje(self, caja.position + Vector2(31, 27) * u, 14 * u, HUESO)
	_titulo("AJUSTES", caja.position + Vector2(58, 27) * u, int(27 * u), LETRA)

	# La fogata se toca: se sienta un rato, o se levanta
	var fuego := juego.campamento.en_fogata()
	var toca := Rect2(fuego - Vector2(105, 100) * u, Vector2(210, 170) * u)
	toca.end.x = minf(toca.end.x, size.x - m - 462.0 * u)
	if toca.size.x > 60.0 * u:
		_botones[&"fogata"] = toca

	# Las cuatro tarjetas de la izquierda
	var alto := 112.0 * u
	var y := 296.0 * u - (18.0 * u if size.y < 1000.0 else 0.0)
	var ancho := 442.0 * u
	for t: Array in TARJETAS:
		caja = Rect2(m, y, ancho, alto)
		_cuadro(caja, t[0])
		draw_style_box(_caja_estilo(ORO, 3), Rect2(m - 2, y + 2, 6 * u, alto - 4))
		icono(String(t[3]), Vector2(m + 56 * u, caja.get_center().y), 25 * u, ORO)
		_titulo(t[1], Vector2(m + 102 * u, caja.get_center().y - 15 * u), int(33 * u), LETRA)
		_texto_en(t[2], Vector2(m + 102 * u, caja.get_center().y + 20 * u), int(22 * u), APAGADO)
		y += alto + 19 * u
	x = m
	for t: Array in [[&"ir_campo", "ENTRENAMIENTO", &"reticula"], [&"ir_contactos", "ESCUADRA Y CONTACTOS", &"personas"], [&"ir_cuaderno", "HISTORIAL", &"cuaderno"]]:
		var largo := letra(true).get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * u)).x + 76 * u
		caja = Rect2(x, y + 6 * u, largo, 54 * u)
		_cuadro(caja, t[0])
		icono(String(t[2]), caja.position + Vector2(31, 27) * u, 13 * u, HUESO)
		_titulo(t[1], caja.position + Vector2(56, 27) * u, int(24 * u), LETRA)
		x += largo + 12 * u

	# A la derecha: el mapa, la escuadra, el peso y salir
	ancho = 450.0 * u
	x = size.x - m - ancho
	caja = Rect2(x, 664 * u, ancho, 176 * u)
	_cuadro(caja)
	Iconos.sierra(self, Rect2(caja.end - Vector2(258, 142) * u, Vector2(250, 118) * u), Color(0.58, 0.55, 0.50, 0.34))
	var donde := Operaciones.mapa(_c.operacion)
	_titulo({&"valle": "AFGANISTÁN", &"selva": "AMAZONAS", &"nieve": "PASO HELADO"}[donde], caja.position + Vector2(25, 40) * u, int(34 * u), LETRA)
	Iconos.aire(self, caja.position + Vector2(38, 77) * u, 12 * u, APAGADO)
	_texto_en("Operación activa", caja.position + Vector2(60, 76) * u, int(23 * u), APAGADO)
	var pildora := Rect2(caja.position + Vector2(25, 108) * u, Vector2(172, 44) * u)
	_botones[&"ir_operaciones"] = Rect2(caja.position, caja.size)
	draw_style_box(_borde(Color(0.30, 0.19, 0.06, 0.92) if _bajo != &"ir_operaciones" else Color(0.45, 0.28, 0.08, 1), ORO, 2, 22), pildora)
	_titulo("OPERACIONES", pildora.get_center(), int(22 * u), Color("f0b04e"), true)
	caja = Rect2(x, 858 * u, 214 * u, 62 * u)
	_cuadro(caja, &"ir_elegir")
	Iconos.trio(self, caja.position + Vector2(32, 31) * u, 12 * u, APAGADO)
	w = _titulo("ESCUADRA", caja.position + Vector2(59, 31) * u, int(22 * u), LETRA) + 8 * u
	_texto_en("%d/%d" % [_en_escuadra(), caben() + 1], caja.position + Vector2(59 * u + w, 31 * u), int(22 * u), APAGADO)
	caja = Rect2(x + 226 * u, 858 * u, 224 * u, 62 * u)
	var inv := juego.inventario
	_cuadro(caja, &"ir_deposito_peso")
	Iconos.pesa(self, caja.position + Vector2(30, 31) * u, 15 * u, APAGADO)
	var cuanto := clampf(inv.kilos() / inv.limite(), 0.0, 1.0)
	_texto_en("PESO: %s / %s KG" % [decimal(inv.kilos()), decimal(inv.limite())], caja.position + Vector2(52, 25) * u, int(19 * u), LETRA)
	draw_rect(Rect2(caja.position + Vector2(55, 43) * u, Vector2(152, 5) * u), Color(1, 1, 1, 0.16))
	draw_rect(Rect2(caja.position + Vector2(55, 43) * u, Vector2(152 * cuanto, 5) * u), ORO if inv.kilos() <= inv.limite() else ROJO)
	caja = Rect2(x, 938 * u, ancho, 92 * u)
	_botones[&"desplegar"] = caja
	draw_style_box(_borde(Color("c97f26") if _bajo != &"desplegar" else Color("e29a3e"), Color("f3b04c"), 2, 9), caja)
	w = _titulo("DESPLEGAR", caja.get_center() - Vector2(18 * u, 0), int(46 * u), Color.WHITE, true)
	var p := Vector2(caja.get_center().x + w * 0.5 + 14 * u, caja.get_center().y + 2 * u)
	draw_polyline(PackedVector2Array([p + Vector2(-7, -17) * u, p + Vector2(9, 0) * u, p + Vector2(-7, 17) * u]), Color(1, 1, 1, 0.92), 6 * u, true)


## Tú y los que van contigo.
func _en_escuadra() -> int:
	return 1 + _c.grupo().size()


## Lo que le queda al teléfono de verdad.
func pila_del_telefono() -> float:
	if _pila < 0.0 or Time.get_ticks_msec() - _pila_leida > 60000:
		_pila_leida = Time.get_ticks_msec()
		_pila = 1.0
		if OS.get_name() == "Android" and Engine.has_singleton("AndroidRuntime"):
			var maneja: Variant = Engine.get_singleton("AndroidRuntime").getApplicationContext().getSystemService("batterymanager")
			if maneja != null:
				_pila = clampf(float(maneja.getIntProperty(4)) / 100.0, 0.05, 1.0)
	return _pila


func _boton_desplegar(caja: Rect2, id: StringName, texto := "DESPLEGAR") -> void:
	_botones[id] = caja
	draw_style_box(_borde(ROJO.lightened(0.12) if _bajo == id else ROJO, Color("b5483c"), 2, 4), caja)
	_texto(texto, caja.get_center(), mini(46, int(caja.size.y * 0.42)), LETRA)


func _clima() -> String:
	var nieva := Operaciones.mapa(_c.operacion) == &"nieve"
	return "%s • VIENTO: %s m/s • %d °C" % [("NIEVA" if nieva else "LLUVIA") if _c.lluvia else ("SIN NIEVE" if nieva else "SIN LLUVIA"), decimal(juego.clima.viento().length()), Operaciones.grados(_c.operacion, _c)]


# --- Personaje: equipamiento --------------------------------------------------------------------

const PESTANAS_PERSONAJE: Array = [[&"elegir", "Elegir personaje"], [&"rapido", "Equipar rápido"], [&"ropa", "Ropa y aspecto"], [&"vida", "Vida"], [&"paquetes", "Paquetes"]]
## En Equipar rápido lo puesto ya está a la izquierda: la lista del medio empieza por lo que se usa y lo que se llena.
const DEL_MEDIO: Array[StringName] = [&"rapido", &"bolsillos", &"chaleco", &"mochila", &"fuerte", &"llavero", &"armas"]
var lado := &"deposito"              ## a la derecha: deposito o tienda


func _pantalla_ropa() -> void:
	_rapido()
	cabecera("PERSONAJE", PESTANAS_PERSONAJE, &"ropa")


func secciones() -> Array:
	return DEL_MEDIO.map(func(id: StringName) -> Array: return SECCIONES.filter(func(s: Array) -> bool: return s[0] == id)[0])


## Todo en una pantalla: las ranuras a la izquierda, lo que llevas adentro en el medio y el depósito o la tienda a la derecha.
## Cada columna se desliza por su cuenta y las cosas se arrastran de una a otra.
func _todo_junto() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LISO)
	var m := _izquierda_rapida().end.x + 12.0
	var fin := size.x - _margen.x
	var abajo := size.y - 92.0
	var celda := (fin - m - 240.0) / 15.0
	var ancho := celda * 7 + 110.0
	var derecha := Rect2(m + ancho + 12, 96, fin - m - ancho - 12, abajo - 96 - 8)
	_lado_derecho(derecha)
	_celda = celda
	var caja := Rect2(m, 96, ancho, abajo - 96 - 8)
	draw_rect(caja, LISO)
	if abierta != null and juego.inventario.contenedor_de(abierta) == null:
		abierta = null
	if abierta != null:
		_contenedor_abierto(caja)
	else:
		_armar_lista(Rect2(caja.position.x + 92, caja.position.y + 66, celda * 7, caja.size.y - 74), celda)
		_areas.append([&"equipo", _caja_lista, _alto_lista])
		_dibujar_lista(LISO)
		draw_rect(caja, LINEA, false, 1)
		_riel(Rect2(caja.position.x + 8, caja.position.y + 68, 70, caja.size.y - 72))
		_dibujar_riel()
		var bw := (caja.size.x - 16 - 16) / 3.0
		boton(&"rellenar", Rect2(caja.position.x + 8, caja.position.y + 8, bw, 48), "Rellenar", true, 23)
		boton(&"guardar_kit", Rect2(caja.position.x + 16 + bw, caja.position.y + 8, bw, 48), "Guardar paquete", false, 23)
		boton(&"vaciar", Rect2(caja.position.x + 24 + bw * 2, caja.position.y + 8, bw, 48), "Vaciar equipo", false, 23)
	_acciones_abajo(abajo, m)
	# Las ranuras van al final: tapan lo que asome de las listas
	_ranuras_rapidas()
	if ranura_abierta != &"":
		# Con el panel encima no se toca lo de abajo
		_zonas = []
		_areas = []
		for id: StringName in _botones.keys():
			if not String(id).begins_with("ranura_") and not String(id).begins_with("rapido_"):
				_botones.erase(id)
		_panel_que_desliza()
	cabecera("PERSONAJE", PESTANAS_PERSONAJE, &"rapido")


## Dos pestañas grandes: lo que tienes guardado o lo que se compra.
func _lado_derecho(caja: Rect2) -> void:
	var dentro := Rect2(caja.position + Vector2(0, 58), caja.size - Vector2(0, 58))
	if lado == &"tienda":
		_tienda_al_lado(dentro)
	else:
		deposito(dentro)
	draw_rect(Rect2(caja.position - Vector2(6, 12), Vector2(caja.size.x + 12, 70)), LISO)
	for k in 2:
		var d: Array = [[&"deposito", "Depósito"], [&"tienda", "Tienda"]][k]
		var b := Rect2(caja.position.x + k * caja.size.x * 0.5, caja.position.y, caja.size.x * 0.5 - (6 if k == 0 else 0), 52)
		var si: bool = lado == d[0]
		_botones[StringName("lado_" + d[0])] = b
		draw_style_box(_borde(Color(0.30, 0.17, 0.09, 1) if si else Color(0.10, 0.12, 0.135, 1), NARANJA if si else LINEA, 2 if si else 1, 4), b)
		_texto(d[1], b.get_center(), 28, NARANJA if si else HUESO)


## La tienda sin salir de aquí: con el mismo riel de filtros. Al tocar algo se abre su ficha, y lo comprado queda en el depósito.
func _tienda_al_lado(caja: Rect2) -> void:
	var riel := 98.0
	var dentro := Rect2(caja.position + Vector2(8, 8), Vector2(caja.size.x - riel - 22, caja.size.y - 16))
	var ids := favoritos_primero(Campana.PRECIO.keys().filter(func(id: StringName) -> bool: return _del_filtro(_de_muestra(id), filtro)))
	var columnas := 3
	var w := (dentro.size.x - (columnas - 1) * 10) / columnas
	var h := 190.0
	var sube := lista(&"tienda_lado", dentro, ceilf(ids.size() / float(columnas)) * (h + 10))
	for i in ids.size():
		var id: StringName = ids[i]
		var c := Rect2(dentro.position.x + (i % columnas) * (w + 10), dentro.position.y + (i / columnas) * (h + 10) - sube, w, h)
		if c.end.y < dentro.position.y or c.position.y > dentro.end.y:
			continue
		boton(StringName("articulo_" + id), c)
		_recortes[StringName("articulo_" + id)] = dentro
		_foto_en(id, Rect2(c.position + Vector2(14, 30), Vector2(w - 28, h - 96)))
		_marca_sirve(_de_muestra(id), c, 19)
		_estrellas(id, c.position + Vector2(24, 24), 12, dentro)
		if id == _c.oferta():
			_texto_der("−30 %", c.position + Vector2(w - 10, 22), 21, VERDE)
		_texto_max_izq(Objeto.CATALOGO[id].nombre, Vector2(c.position.x + 10, c.end.y - 48), 21, LETRA, w - 20)
		var cuesta := _c.precio_de(id, condicion)
		_texto_en(dolares(cuesta), Vector2(c.position.x + 10, c.end.y - 19), 22, LETRA if _c.presupuesto >= cuesta else LED)
		var hay := _cuantos_tengo(id)
		if hay > 0:
			_texto_der("Tienes %d" % hay, Vector2(c.end.x - 10, c.end.y - 19), 19, VERDE)
	tapar(dentro)
	draw_rect(caja, LINEA, false, 1)
	_riel_de_filtros(caja, riel)


func _cuantos_tengo(id: StringName) -> int:
	return (juego.inventario.todo() + _c.deposito.objetos).reduce(func(n: int, o: Objeto) -> int: return n + (o.cantidad if o.id == id else 0), 0)


static var _muestras := {}

static func _de_muestra(id: StringName) -> Objeto:
	if not _muestras.has(id):
		_muestras[id] = Objeto.nuevo(id)
	return _muestras[id]


## La ranura de la izquierda bajo ese punto.
func _ranura_en(p: Vector2) -> StringName:
	if seccion == &"personaje" and sub == &"rapido" and ranura_abierta == &"" and modal == &"":
		for r: Array in RANURAS:
			if _caja_ranura(r).has_point(p):
				return r[0]
	return &""


## Lo puesto también se arrastra: de la ranura a la mochila o al depósito.
func _bajar(p: Vector2) -> void:
	super(p)
	var cual := _ranura_en(p)
	if cual != &"" and _bajo == StringName("ranura_" + cual):
		for c in contenedores_de(cual):
			if _agarrado == null and not c.objetos.is_empty():
				_agarrado = c.objetos[0]
				_agarre = Vector2(_agarrado.medida()) * _celda * 0.5


## Soltado sobre una ranura, se pone; sobre la mochila o el chaleco puestos, va adentro.
func _dejar_en(p: Vector2) -> void:
	var cual := _ranura_en(p)
	if cual == &"":
		super(p)
		return
	var o := _agarrado
	var suyos := contenedores_de(cual)
	if juego.inventario.contenedor_de(o) in suyos:
		return
	if suyos[0].es_para(o.dato("ranura")):
		if equipar(o, cual):
			avisar("%s: puesto" % o.nombre(), VERDE)
			elegido = null
	elif cual in [&"mochila", &"pecho"] and not suyos[0].objetos.is_empty():
		var a: Contenedor = juego.inventario.mochila if cual == &"mochila" else juego.inventario.chaleco
		if juego.inventario.pasar(o, a) > 0:
			_c.guardar()
			avisar("%s: %s" % [o.nombre(), "en la mochila" if cual == &"mochila" else "en el chaleco"], VERDE)
		else:
			avisar(SIN_SITIO + (" en la mochila" if cual == &"mochila" else " en el chaleco"), LED)
	else:
		avisar("%s no va en %s" % [o.nombre(), (datos_de(cual)[1] as String).to_lower()], AMBAR)


var abierta: Objeto                  ## la mochila, el chaleco o la caja que se está llenando junto al depósito


## Lo de adentro de una mochila guardada, un chaleco o una caja, en lugar del equipo.
func _contenedor_abierto(caja: Rect2) -> void:
	var c := abierta.dentro
	var antes := _celda
	_celda = minf((caja.size.x - 40) / maxf(c.ancho, 5.0), (caja.size.y - 250) / c.alto)
	draw_rect(caja, LINEA, false, 1)
	_foto_en(Maquetas.clave(abierta), Rect2(caja.position + Vector2(20, 12), Vector2(110, 100)))
	_texto_max_izq(abierta.nombre(), caja.position + Vector2(148, 40), 30, LETRA, caja.size.x - 330)
	var cuantas := "%d cosa%s" % [c.objetos.size(), "" if c.objetos.size() == 1 else "s"]
	_texto_en("%s • %s kg" % [cuantas if c.maximo == 0 else "%d de %d" % [c.objetos.size(), c.maximo], _centesimas(abierta.kilos())], caja.position + Vector2(148, 82), 25, APAGADO)
	boton(&"cerrar_abierta", Rect2(caja.end.x - 166, caja.position.y + 22, 150, 64), "CERRAR", true, 25)
	var esquina := Vector2(caja.get_center().x - c.ancho * _celda * 0.5, caja.position.y + 136)
	_zonas.append([c, esquina, _celda, Rect2(esquina, Vector2(c.ancho, c.alto) * _celda)])
	_dibujar_contenedor(c, esquina, false)
	boton(&"sacar_abierta", Rect2(caja.position.x + 16, caja.end.y - 76, caja.size.x - 32, 60), "SACAR TODO AL DEPÓSITO", false, 25)
	_celda = antes


## Franja de abajo: qué es lo elegido y qué se puede hacer con ello.
func _acciones_abajo(y: float, m: float) -> void:
	var fin := size.x - _margen.x
	draw_rect(Rect2(m - 6, y - 4, fin - m + 20, size.y - y + 4), LISO)
	if elegido == null:
		_boton_siguiente(Rect2(fin - 280, y + 4, 280, 76), 34)
		var auto := minf(640.0, fin - 296 - m)
		_casilla_auto(Rect2(fin - 296 - auto, y + 12, auto, 60))
		if fin - 312 - auto - m > 420.0:
			_texto_max_izq("Toca algo, o arrástralo de una columna a otra", Vector2(m, y + 42), 23, APAGADO, fin - 320 - auto - m)
		return
	var o := elegido
	draw_style_box(_borde(Color(0.13, 0.15, 0.165, 1), LINEA), Rect2(m, y, 76, 76))
	_foto_en(Maquetas.clave(o), Rect2(m + 4, y + 4, 68, 68))
	var lista := _acciones_de(o)
	var ancho := minf(158.0, (fin - m - 400.0) / maxi(lista.size(), 1) - 8.0)
	var libre := fin - m - 104.0 - lista.size() * (ancho + 8)
	_texto_max_izq(o.nombre(), Vector2(m + 92, y + 22), 27, LETRA, libre)
	var detalle := "%d×%d • %s kg" % [o.medida().x, o.medida().y, _centesimas(o.kilos())]
	if o.caben() > 0 and o.balas > 0:
		detalle += " • sale %s" % Objeto.BALAS[o.tiros.back()].nombre
	elif o.tipo_de_caja() != &"":
		detalle += " • %s" % Objeto.BALAS[o.tipo_de_caja()].hace
	elif o.dato("hace_ver") != null or o.dato("hace") != null:
		detalle += " • %s" % (o.dato("hace_ver") if o.dato("hace_ver") != null else o.dato("hace"))
	_texto_max_izq(detalle, Vector2(m + 92, y + 56), 21, APAGADO, libre)
	var x := fin - lista.size() * (ancho + 8) + 8
	for a: StringName in lista:
		boton(StringName("hacer_" + a), Rect2(x, y + 6, ancho, 64), ACCIONES_BASE.get(a, ACCIONES.get(a, "")), a in [&"llevar", &"poner"], 23)
		x += ancho + 8


const ACCIONES_BASE := {&"llevar": "LLEVAR", &"dejar": "AL DEPÓSITO", &"separar": "SEPARAR", &"favorito": "FAVORITO", &"sacar_1": "SACAR 1", &"vender_1": "VENDER 1", &"vender_todo": "VENDER TODO"}

func _acciones_de(o: Objeto) -> Array[StringName]:
	var en := juego.inventario.contenedor_de(o)
	var a := o.acciones()
	for sobra: StringName in [&"soltar", &"guardar", &"fijar"]:
		a.erase(sobra)
	if o.dentro == null or o.plegado or o == abierta or (en != null and en.ranura != &""):
		a.erase(&"abrir")
	if en == _c.deposito and o.cantidad > 1 and o.sin_estado():
		return [&"llevar", &"sacar_1", &"vender_1", &"vender_todo"]
	if en == _c.deposito:
		if a.size() < 4:
			a.push_front(&"llevar")
		a.erase(&"girar")
	else:
		if en != null and en.ranura != &"":
			a.erase(&"poner")
			a.erase(&"al_frente" if en == juego.inventario.frente else &"a_la_espalda")
		elif o.dato("ranura") == &"placa" and juego.inventario.costado_izq.sostiene():
			a.append(&"al_costado")
		a.append(&"dejar")
	if o.cantidad > 1:
		a.append(&"separar")
	if en == _c.deposito and a.size() < 6:
		a.append(&"vender_todo")
	return a


func hacer(accion: StringName) -> void:
	var inv := juego.inventario
	var o := elegido
	if o == null:
		return
	match accion:
		&"llevar":
			var iban := o.cantidad
			var van := inv.pasar(o, null, mini(o.cantidad, o.dato("max")))
			if van > 0:
				if van == iban:
					elegido = null
				avisar("Va en tu equipo" if van == iban else "Llevas %d; quedan %d en el depósito" % [van, o.cantidad], VERDE)
			else:
				avisar(SIN_SITIO + " en tu equipo", LED)
		&"dejar":
			if al_deposito(o):
				elegido = null
		&"abrir":
			abierta = o
			elegido = null
		&"sacar_1":
			if inv.pasar(o, null, 1) > 0:
				avisar("Llevas 1; quedan %d" % o.cantidad, VERDE)
				if inv.contenedor_de(o) != _c.deposito:
					elegido = null
			else:
				avisar(SIN_SITIO + " en tu equipo", LED)
		&"vender_1", &"vender_todo":
			_vender(o, 1 if accion == &"vender_1" else -1)
		&"separar":
			_separar(o)
		&"cargar":
			cargando = null
			ir(&"armero", &"recarga")
			cargando = o
		&"usar":
			if juego.usar(o) and o.cantidad <= 0:
				elegido = null
			juego.vida.terminar_cura()
			avisar(juego.hud.aviso, VERDE if juego.ultimo_uso else LETRA)
		_:
			super(accion)


## Una se vende de un toque. Todo, o algo que lleva cosas adentro, pide un segundo toque y dice cuánto dan.
func _vender(o: Objeto, n: int) -> void:
	if n < 0 and _otra_vez != [&"vender", o]:
		_otra_vez = [&"vender", o]
		if o.vacio():
			avisar("Toca otra vez para vender %s por %s" % ["las %d" % o.cantidad if o.cantidad > 1 else "esto", dolares(Campana.reembolso(o))], AMBAR)
		else:
			avisar("Lleva %d cosas adentro: toca otra vez para venderlo todo por %s" % [o.dentro.objetos.size(), dolares(Campana.reembolso(o))], LED)
		return
	_otra_vez = []
	if abierta == o:
		abierta = null
	avisar("Vendido: +%s" % dolares(_c.vender(o, n)), VERDE)
	if juego.inventario.contenedor_de(o) == null:
		elegido = null
	_c.guardar()


## Parte la pila en dos: la mitad queda aparte.
func _separar(o: Objeto) -> void:
	var c := juego.inventario.contenedor_de(o)
	var mitad := o.partir(o.cantidad / 2)
	var donde := c.hueco(mitad)
	if donde.x < 0:
		o.cantidad += mitad.cantidad
		avisar(SIN_SITIO + " para separarlo", LED)
		return
	c.poner(mitad, donde)
	avisar("Separado: %d y %d" % [o.cantidad, mitad.cantidad], VERDE)


# --- Personaje: vida -------------------------------------------------------------------------------

func _vida() -> void:
	velo(0.84)
	var v := juego.vida
	var m := _margen.x
	var carga := juego.inventario.carga()
	var der := Rect2(size.x - m - 560, 116, 560, 620)
	var alto := size.y - 270.0
	var c := Vector2((der.position.x + m) * 0.5, 112 + alto * 0.5)
	for k in 14:
		draw_line(Vector2(m + k * 92, 100), Vector2(m + k * 92, size.y - 30), Color(1, 1, 1, 0.045), 1)
	for k in 11:
		draw_line(Vector2(m, 112 + k * 92), Vector2(der.position.x - 30, 112 + k * 92), Color(1, 1, 1, 0.045), 1)
	Iconos.silueta(self, c, alto, Hud.zonas(v, carga))
	var u := alto / 100.0
	for z: StringName in PantallaMochila.ZONA_EN:
		var d: Array = PantallaMochila.ZONA_EN[z]
		var n: Array = [d[0], d[1], (Supervivencia.ZONAS[z][0] as String).to_upper() + ":", "%d/%d" % [ceili(v.zonas[z]), roundi(Supervivencia.ZONAS[z][1])], Hud.color_zona(v, z)]
		var p: Vector2 = c + (n[0] as Vector2) * u
		var lado: float = n[1]
		var codo := p + Vector2(lado * 9 * u, -3.5 * u)
		var fin := codo + Vector2(lado * 5 * u, 0)
		draw_polyline(PackedVector2Array([p, codo, fin]), Color(LETRA, 0.6), 2, true)
		draw_circle(p, 5, LETRA)
		var largo := _ancho(n[2] + " ", 26) + _ancho(n[3], 26)
		var desde := fin + Vector2(12 if lado > 0 else -12 - largo, 0)
		_texto_en(n[2], desde, 26, LETRA)
		_texto_en(n[3], desde + Vector2(_ancho(n[2] + " ", 26), 0), 26, n[4])
	var lesion := "Ninguna"
	if v.sucia >= 1.0:
		lesion = "Herida sucia, %d %%" % ceili(v.sucia)
	elif v.estomago > 0.0:
		lesion = "Mal del estómago"
	elif v.torcedura >= 1.0:
		lesion = "Torcedura, %d %%" % roundi(v.torcedura)
	if not v.sangra.is_empty():
		lesion = "Sangra: " + ", ".join(v.sangra.keys().map(func(z: StringName) -> String: return Supervivencia.ZONAS[z][0]))
	elif lesion == "Ninguna" and v.salud < 99.0:
		lesion = "Heridas, vida al %d %%" % roundi(v.salud)
	var cartel := Rect2(c.x - 240, size.y - 104, 480, 62)
	panel(cartel)
	_texto("LESIONES ACTIVAS: %s" % lesion, cartel.get_center(), 26, LETRA if lesion == "Ninguna" else AMBAR)
	panel(der)
	_electro(Rect2(der.position + Vector2(24, 18), Vector2(der.size.x - 48, 130)), v.fase, v.color_pulso())
	_texto_en("PULSO EN REPOSO: %d lpm • %s" % [roundi(v.pulso), v.texto_pulso()], der.position + Vector2(28, 176), 26, v.color_pulso())
	draw_line(der.position + Vector2(28, 206), der.position + Vector2(der.size.x - 28, 206), LINEA, 1)
	var y := der.position.y + 240
	var x := der.position.x + 74
	var fin := der.end.x - 28
	Iconos.termometro(self, Vector2(der.position.x + 44, y), 17, HUESO)
	_texto_en("Temp. corporal:", Vector2(x, y), 26, APAGADO)
	_texto_der("%s °C • %s" % [decimal(v.temperatura), v.texto_temperatura()], Vector2(fin, y), 26, v.color_temperatura())
	y += 58
	var fatiga := 100.0 - minf(v.descanso, v.piernas)
	for f: Array in [["gota", "Hidratación:", v.agua, AZUL, " / 100"], ["muslo", "Nutrición:", v.comida, TAN, " / 100"], ["cama", "Descanso:", v.descanso, Color("8fb274"), " / 100"], ["corredor", "Fatiga acumulada:", fatiga, HUESO, " %"]]:
		var color: Color = f[3] if f[0] == "corredor" else Supervivencia.color_barra(f[2], f[3])
		icono(f[0], Vector2(der.position.x + 44, y + 4), 16, color)
		_texto_en(f[1], Vector2(x, y), 26, APAGADO)
		_texto_der("%d%s" % [roundi(f[2]), f[4]], Vector2(fin, y), 26, LETRA)
		_barrita(Rect2(x, y + 21, fin - x, 6), f[2], color)
		y += 66
	var males: Array[String] = []
	if v.temperatura < 35.9:
		males.append("frío")
	if v.agua < 25.0:
		males.append("sed")
	if v.comida < 25.0:
		males.append("hambre")
	if v.descanso < 30.0:
		males.append("sueño")
	if carga > 1.0:
		males.append("sobrecarga")
	_texto_en("Penalizaciones:", Vector2(x, y + 4), 26, APAGADO)
	_texto_der("Ninguna" if males.is_empty() else ", ".join(males), Vector2(fin, y + 4), 26, LETRA if males.is_empty() else AMBAR)
	var b := Vector2((der.size.x - 16) * 0.5, minf(134.0, (size.y - 36 - der.end.y - 32) * 0.5))
	var hechos: Array = [[&"dormir", "Dormir 8 horas", "cama"], [&"comer", "Comer", "muslo"], [&"beber", "Hidratarse", "botella"], [&"tratar", "Aplicar tratamiento", "maletin"]]
	for i in 4:
		var caja := Rect2(der.position.x + (i % 2) * (b.x + 16), der.end.y + 16 + (i / 2) * (b.y + 16), b.x, b.y)
		boton(hechos[i][0], caja)
		icono(hechos[i][2], caja.get_center() - Vector2(0, 20), 24)
		var sin_saco: bool = hechos[i][0] == &"dormir" and not _c.tiene_saco()
		_texto_max("Dormir: falta el saco" if sin_saco else hechos[i][1], caja.get_center() + Vector2(0, 34), 26, AMBAR if sin_saco else LETRA, b.x - 14)
	cabecera("PERSONAJE", PESTANAS_PERSONAJE, &"vida")


## Usa lo primero que sirva de esa lista: antes lo del depósito, para no gastar lo empacado.
func _usar_de(ids: Array) -> void:
	for id: StringName in ids:
		for o in _c.deposito.todo() + juego.inventario.todo():
			if o.id == id:
				juego.usar(o)
				juego.vida.terminar_cura()
				avisar(juego.hud.aviso, VERDE if juego.ultimo_uso else LETRA)
				return
	avisar("No te queda nada de eso: pídelo en SUMINISTROS", AMBAR)


# --- Personaje: paquetes ------------------------------------------------------------------------------

func _paquetes() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LISO)
	var m := _margen.x
	var dentro := Rect2(m, 196, size.x - m * 2 - 12, size.y - 196 - 40)
	var sube := lista(&"paquetes", dentro, (_c.kits.size() + 2) * 150.0)
	# Los que ya vienen hechos van primero
	var hechos: Array = [[&"kit_imposible", Imposible.NOMBRE, Imposible.DICE, "%s kg • el más caro" % decimal(_imposible().kilos), Iconos.estrella, DORADO],
		[&"kit_nieve", "Nieve", "Manta térmica, ropa térmica, telémetro, comida, agua en botellas llenas, dos armas y cargadores llenos", "Paquete listo", Iconos.copo, Color("a9d3ee")]]
	for k in hechos.size():
		var h: Array = hechos[k]
		var hecho := Rect2(m, dentro.position.y + k * 150 - sube, dentro.size.x, 136)
		if hecho.end.y < dentro.position.y:
			continue
		panel(hecho, 1.0)
		(h[4] as Callable).call(self, hecho.position + Vector2(46, 42), 20, h[5])
		_texto_en(h[1], hecho.position + Vector2(80, 42), 34, LETRA)
		_texto_en(h[3], hecho.position + Vector2(28, 92), 25, APAGADO)
		_texto_max_izq(h[2], hecho.position + Vector2(dentro.size.x * 0.20, 68), 24, HUESO, dentro.size.x * 0.80 - 240)
		boton(h[0], Rect2(hecho.end.x - 210, hecho.position.y + 36, 180, 64), "EQUIPAR", true)
		_recortes[h[0]] = dentro
	for i in _c.kits.size():
		var kit: Dictionary = _c.kits[i]
		var caja := Rect2(m, dentro.position.y + (i + 2) * 150 - sube, dentro.size.x, 136)
		if caja.end.y < dentro.position.y or caja.position.y > dentro.end.y:
			continue
		panel(caja, 1.0)
		_texto_en(kit.nombre, caja.position + Vector2(28, 42), 34, LETRA)
		_texto_en("%s kg • %d cosas • %s" % [decimal(kit.kilos), kit.piezas.size(), Vestuario.PATRONES[kit.ropa[&"patron"]].nombre], caja.position + Vector2(28, 92), 25, APAGADO)
		var falta := _c.falta(kit)
		var texto := "Completo en el depósito"
		if not falta.is_empty():
			var partes: Array[String] = []
			for f: Array in falta.slice(0, 3):
				partes.append("%s ×%d" % [Objeto.CATALOGO[f[0]].nombre, f[1]])
			texto = "Falta: " + ", ".join(partes) + ("…" if falta.size() > 3 else "")
		_texto_en(texto, caja.position + Vector2(dentro.size.x * 0.36, 68), 25, VERDE if falta.is_empty() else AMBAR)
		for b: Array in [["kit_%d" % i, "EQUIPAR", 390.0, true], ["borrar_%d" % i, "BORRAR", 190.0, false]]:
			boton(StringName(b[0]), Rect2(caja.end.x - b[2], caja.position.y + 36, 180, 64), b[1], b[3])
			_recortes[StringName(b[0])] = dentro
	tapar(dentro)
	if _c.kits.is_empty():
		_texto("Aún no guardas ningún paquete. Arma tu equipo y toca GUARDAR LO QUE LLEVO.", dentro.get_center() + Vector2(0, 160), 28, APAGADO)
	_texto_en("Un paquete recuerda qué llevas, dónde va y qué ropa vistes.", Vector2(m, 140), 27, APAGADO)
	boton(&"guardar_kit", Rect2(size.x - m - 400, 106, 400, 66), "GUARDAR LO QUE LLEVO", true)
	cabecera("PERSONAJE", PESTANAS_PERSONAJE, &"paquetes")


func _guardar_kit() -> void:
	if _c.kits.size() >= Campana.NOMBRES_KIT.size():
		avisar("Ya hay %d paquetes: borra uno" % _c.kits.size(), AMBAR)
		return
	var usados := _c.kits.map(func(k: Dictionary) -> String: return k.nombre)
	for n in Campana.NOMBRES_KIT:
		if not n in usados:
			_c.guardar_kit(n)
			avisar("Guardado como «%s»" % n, VERDE)
			_c.guardar()
			return


func _equipar(i: int) -> void:
	var kit: Dictionary = _c.kits[i]
	elegido = null
	revisar_faltas(kit.nombre, _c.falta(kit), [], func() -> void:
		var faltan := _c.equipar_kit(kit)
		vestir()
		_c.guardar()
		avisar("Equipado: %s" % kit.nombre if faltan.is_empty() else "Equipado: %s, sin %d cosa%s" % [kit.nombre, faltan.size(), "" if faltan.size() == 1 else "s"], VERDE if faltan.is_empty() else AMBAR))


# --- Contactos ---------------------------------------------------------------------------------------------

func _texto_max_der(texto: String, p: Vector2, tam: int, color: Color, ancho: float) -> void:
	while tam > 14 and _ancho(texto, tam) > ancho:
		tam -= 1
	_texto_der(texto, p, tam, color, true)


## [texto, [[botón, letrero, encendido]]]
func _ofrece(quien: StringName) -> Array:
	match quien:
		&"mando":
			return ["Asigna los encargos del valle y paga al volver. El de ahora es «%s»." % Operaciones.LISTA[_c.operacion].nombre, [[&"ir_operaciones", "VER ENCARGOS", true], [&"reportes", "ÚLTIMO INFORME", false]]]
		&"medico":
			return ["Cura heridas y torceduras aquí mismo, y surte botiquines, vendas y torniquetes.", [[&"curar", "CURACIÓN COMPLETA • %s" % dolares(_precio_cura()), true], [&"surtir_medicina", "VER MEDICINAS", false]]]
		&"intendente":
			return ["Placas, cascos, mochilas y ropa de abrigo. Una placa rota no protege: devuélvela y pide otra.", [[&"surtir_equipo", "VER EQUIPO", true], [&"ir_personaje", "MI EQUIPO", false]]]
		&"armero":
			return ["Mantiene el rifle. Con el cañón muy sucio el cerrojo se traba, y seco va más lento.", [[&"ir_armero", "IR AL TALLER", true], [&"surtir_municion", "VER MUNICIÓN", false]]]
		&"intel":
			var o := _c.oferta()
			return ["Consigue un artículo rebajado que cambia cada día. Hoy: %s, 30 %% menos." % Objeto.CATALOGO[o].nombre, [[&"ver_oferta", "VER LA OFERTA", true]]]
		&"apoyo":
			return ["Deja un alijo con agua, 20 balas y una placa junto al camino, a medio valle. Espera hasta tu próxima salida." if not _c.alijo else "El alijo ya está en camino. Lo verás marcado en el mapa al salir.",
				[[&"alijo", "ENVIAR ALIJO • %s" % ("GRATIS" if _vale_alijo() == 0 else dolares(_vale_alijo())), true]] if not _c.alijo else []]
		&"temporada":
			return ["Ropa según el clima. Ahora hay %d °C y %s." % [_c.grados, "llueve" if _c.lluvia else "no llueve"], [[&"ir_uniforme", "ELEGIR ROPA", true]]]

	return ["Mira el cielo antes de cada salida. Ahora hay %d °C y %s." % [_c.grados, "llueve" if _c.lluvia else "no llueve"], [[&"ir_operaciones", "VER ENCARGOS", false]]]


## Si juegas con Gonzalo, lo pone de su cuenta.
func _vale_alijo() -> int:
	return 0 if _c.personaje == &"apoyo" else 900


func _precio_cura() -> int:
	var v := juego.vida
	return roundi((100.0 - v.salud) * 6.0 + v.torcedura * 3.0 + v.sangra.size() * 40.0)


# --- Operaciones ---------------------------------------------------------------------------------------------

const PESTANAS_OPERACIONES: Array = [[&"encargos", "Mapa"], [&"misiones", "Misiones"]]
const PRIMERO := {&"valle": &"reconocer", &"selva": &"selva_rio", &"nieve": &"nieve_puesto"}
const NOMBRE_CIELO := {Clima.Cielo.DESPEJADO: "Despejado", Clima.Cielo.NUBLADO: "Nublado", Clima.Cielo.LLUVIA: "Lluvia ligera", Clima.Cielo.NEVADA: "Nieva"}
const ANCHO_INFORME := 480.0
var planeta := MapaMundo.new()
var _pines: Array = []                ## [centro en pantalla, misiones que junta]: se tocan al soltar, para poder arrastrar desde encima
var _dedos := {}                      ## los dedos que mueven el mapa: número -> dónde está
var _corrio := 0.0                    ## cuánto se movió el dedo: si es poco, fue un toque

func _abrir_mapa() -> void:
	_dedos = {}
	planeta.cargar()
	planeta.medir(size, ANCHO_INFORME + _margen.x)
	planeta.poner(MapaMundo.de(_c.operacion), planeta.lejos() * MapaMundo.AL_ABRIR)


## El mapa del mundo con las misiones. A la derecha, el informe de la elegida.
func _operaciones() -> void:
	planeta.medir(size, ANCHO_INFORME + _margen.x)
	planeta.dibujar(self)
	var m := _margen.x
	_sombra(Rect2(0, 0, size.x, 260), 0.82, 0.0)
	_sombra(Rect2(0, size.y - 220, size.x, 220), 0.0, 0.75)
	_reglas()
	_dibujar_pines()
	# Arriba: título, volver, sector y coordenadas
	var w := _titulo("MAPA DE OPERACIONES", Vector2(m, 58), 54, LETRA)
	var q := Vector2(m + w + 20, 38)
	draw_colored_polygon(PackedVector2Array([q, q + Vector2(17, 0), q + Vector2(17, 24), q + Vector2(0, 40)]), ORO)
	_vidrio(Rect2(m, 100, 62, 58), &"volver")
	Iconos.atras(self, Vector2(m + 31, 129), 16, LETRA)
	var donde := Operaciones.sector(_c.operacion)
	_texto_en("%s · Sector activo" % ("Afganistán" if donde == &"asia" else "Amazonas"), Vector2(m + 80, 114), 29, LETRA)
	_texto_en(Operaciones.coordenadas(_c.operacion), Vector2(m + 80, 146), 24, APAGADO)
	_dinero(Vector2(size.x - m, 44), 32)
	var caja := Rect2(size.x - m - 214, 78, 214, 58)
	_vidrio(caja, &"sub_misiones")
	icono("cuaderno", caja.position + Vector2(36, 29), 14, ORO)
	_titulo("MISIONES", caja.position + Vector2(66, 29), 26, LETRA)
	if Misiones.CATEGORIAS.any(func(c: Array) -> bool: return Misiones.por_cobrar(c[0], _c) > 0):
		draw_circle(caja.position + Vector2(208, 6), 9, NARANJA)
	# El otro sector, del lado en que queda
	var otro := &"sur" if donde == &"asia" else &"asia"
	var texto := "SECTOR " + (Operaciones.SECTORES[otro] as String)
	w = letra(true).get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 74
	caja = Rect2(m if otro == &"sur" else size.x - m - ANCHO_INFORME - 26 - w, size.y * 0.5 - 30, w, 60)
	_vidrio(caja, StringName("sector_" + otro))
	var izq := otro == &"sur"
	_titulo(texto, Vector2(caja.position.x + (54 if izq else 20), caja.get_center().y), 24, LETRA)
	_flecha(Vector2(caja.position.x + 30 if izq else caja.end.x - 30, caja.get_center().y), -1.0 if izq else 1.0)
	# Abajo: acercar, alejar, volver al principio y salir
	caja = Rect2(m, size.y - 36 - 84, 392, 84)
	_vidrio(caja)
	for i in 2:
		var b := Rect2(caja.position + Vector2(12 + i * 74, 11), Vector2(62, 62))
		_vidrio(b, [&"zoom_mas", &"zoom_menos"][i])
		draw_line(b.get_center() - Vector2(13, 0), b.get_center() + Vector2(13, 0), LETRA, 4)
		if i == 0:
			draw_line(b.get_center() - Vector2(0, 13), b.get_center() + Vector2(0, 13), LETRA, 4)
	_texto_en("Zoom", caja.position + Vector2(162, 42), 27, LETRA)
	draw_line(caja.position + Vector2(240, 20), caja.position + Vector2(240, 64), FILO, 1.5)
	var c := caja.position + Vector2(274, 42)
	for k in 4:
		var va := Vector2.from_angle(PI * 0.5 * k)
		draw_colored_polygon(PackedVector2Array([c + va * 18, c + va * 9 + va.orthogonal() * 7, c + va * 9 - va.orthogonal() * 7]), HUESO)
	draw_circle(c, 3.5, HUESO)
	_texto_en("Mover", caja.position + Vector2(304, 42), 27, LETRA)
	var sale := Rect2(size.x - m - 356, size.y - 36 - 84, 356, 84)
	_botones[&"desplegar"] = sale
	draw_style_box(_borde(ORO if _bajo != &"desplegar" else Color("f0ab4e"), Color("f3b04c"), 2, 8), sale)
	w = _titulo("DESPLEGAR MISIÓN", sale.get_center() - Vector2(16, 0), 33, Color("17130d"), true)
	var p := sale.get_center() + Vector2(w * 0.5 + 12, 1)
	draw_polyline(PackedVector2Array([p + Vector2(-5, -12), p + Vector2(7, 0), p + Vector2(-5, 12)]), Color("17130d"), 5, true)
	caja = Rect2(sale.position.x - 206, sale.position.y, 188, 84)
	_vidrio(caja, &"reiniciar_mapa")
	_titulo("REINICIAR", caja.get_center(), 28, LETRA, true)
	_informe_tactico(Rect2(size.x - m - ANCHO_INFORME, 154, ANCHO_INFORME, minf(size.y - 154 - 140, 790)))


## Un recuadro oscuro que deja ver un poco lo de atrás.
func _vidrio(caja: Rect2, id := &"") -> void:
	if id != &"":
		_botones[id] = caja
	draw_style_box(_borde(Color(0.075, 0.09, 0.10, 0.93) if id == &"" or _bajo != id else Color(0.20, 0.17, 0.13, 0.96), Color(0.62, 0.66, 0.68, 0.30), 1, 8), caja)


func _sombra(caja: Rect2, arriba: float, abajo: float) -> void:
	var a := Color(0.03, 0.04, 0.045, arriba)
	var b := Color(0.03, 0.04, 0.045, abajo)
	draw_polygon(PackedVector2Array([caja.position, caja.position + Vector2(caja.size.x, 0), caja.end, caja.position + Vector2(0, caja.size.y)]), PackedColorArray([a, a, b, b]))


func _flecha(c: Vector2, lado_f: float) -> void:
	draw_line(c - Vector2(11, 0), c + Vector2(11, 0), LETRA, 2.5, true)
	draw_polyline(PackedVector2Array([c + Vector2(lado_f * 3, -7), c + Vector2(lado_f * 11, 0), c + Vector2(lado_f * 3, 7)]), LETRA, 2.5, true)


## Las reglas de los costados, como en un visor.
func _reglas() -> void:
	for lado_r: float in [0.0, 1.0]:
		var x := 18.0 if lado_r == 0.0 else size.x - 18.0
		for k in 41:
			var y := size.y * 0.29 + size.y * 0.46 * k / 40.0
			var largo := 13.0 if k % 5 == 0 else 6.0
			draw_line(Vector2(x, y), Vector2(x + (largo if lado_r == 0.0 else -largo), y), Color(1, 1, 1, 0.20), 1)


func _dibujar_pines() -> void:
	var cerca := planeta.zoom() >= 3.0
	_pines = []
	var grupos := planeta.pines(_c.operacion)
	var c := planeta.a_pantalla(MapaMundo.de(_c.operacion))
	# Los nombres que se encimarían con otro pin o con otro nombre no se escriben: salen al acercar
	var ocupado: Array[Rect2] = [Rect2(c - Vector2(44, 44), Vector2(88 + 14 + letra(true).get_string_size(Operaciones.LISTA[_c.operacion].nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 28, 88))]
	for g: Dictionary in grupos:
		ocupado.append(Rect2((g.p as Vector2) - Vector2(17, 40), Vector2(34, 44)))
	for g: Dictionary in grupos:
		var p: Vector2 = g.p
		if not Rect2(Vector2.ONE * -60, size + Vector2.ONE * 120).has_point(p):
			continue
		var n: int = g.ids.size()
		_pines.append([p, g.ids])
		_pin(p, n)
		if n == 1 and cerca:
			var nombre: String = Operaciones.LISTA[g.ids[0]].nombre
			var suyo := Rect2(p + Vector2(-_ancho(nombre, 23) * 0.5 - 4, 12), Vector2(_ancho(nombre, 23) + 8, 28))
			if not ocupado.any(func(r: Rect2) -> bool: return r.intersects(suyo)):
				_texto(nombre, suyo.get_center(), 23, LETRA, true)
				ocupado.append(suyo)
	_pines.append([c, [_c.operacion]])
	# La elegida: anillos rojos que laten
	for k in 7:
		draw_circle(c, 62.0 - k * 7.5, Color(0.86, 0.13, 0.10, 0.075))
	for k in 3:
		var t := fposmod(_tiempo * 0.42 + k / 3.0, 1.0)
		draw_arc(c, 14.0 + 52.0 * t, 0, TAU, 56, Color(1.0, 0.33, 0.28, (1.0 - t) * 0.95), 2.5, true)
	draw_arc(c, 25, 0, TAU, 48, Color(1.0, 0.45, 0.40, 0.95), 2.5, true)
	for k in 4:
		var va := Vector2.from_angle(PI * 0.5 * k)
		draw_line(c + va * 19, c + va * 40, Color(1.0, 0.45, 0.40, 0.9), 2.5)
	draw_circle(c, 7, Color(1, 0.93, 0.90))
	draw_circle(c, 4, Color("e02b22"))
	_letrero(Operaciones.LISTA[_c.operacion].nombre if cerca else "%s · SECTOR OBJETIVO" % ("AFGANISTÁN" if Operaciones.sector(_c.operacion) == &"asia" else "AMAZONAS"), c + Vector2(52, 0))


func _pin(p: Vector2, n: int) -> void:
	var r := 15.0 if n == 1 else 20.0
	var arriba := p - Vector2(0, r * 1.45)
	draw_circle(p, 4, Color(0, 0, 0, 0.45))
	for capa: Array in [[3.0, Color(0.05, 0.04, 0.03, 0.75)], [0.0, ORO]]:
		var g: float = capa[0]
		draw_circle(arriba, r + g, capa[1])
		draw_colored_polygon(PackedVector2Array([arriba + Vector2(-r * 0.86 - g, r * 0.5), arriba + Vector2(r * 0.86 + g, r * 0.5), p + Vector2(0, g)]), capa[1])
	if n == 1:
		draw_circle(arriba, r * 0.42, Color("1b1611"))
	else:
		_titulo(str(n), arriba, 28, Color("1b1611"), true)


## El letrero junto a la elegida.
func _letrero(texto: String, p: Vector2) -> void:
	var w := letra(true).get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 28
	var caja := Rect2(p - Vector2(0, 21), Vector2(w, 42))
	if caja.end.x > size.x - ANCHO_INFORME - _margen.x - 10:
		caja.position.x = p.x - 104 - w
	draw_style_box(_borde(Color(0.10, 0.115, 0.125, 0.92), Color(0.7, 0.74, 0.76, 0.40), 1, 6), caja)
	_titulo(texto, Vector2(caja.position.x + 14, p.y), 23, LETRA)


## Los datos de verdad de la misión elegida: los mismos con que empieza.
func _informe_tactico(caja: Rect2) -> void:
	var id := _c.operacion
	var d: Dictionary = Operaciones.LISTA[id]
	draw_style_box(_borde(Color(0.075, 0.09, 0.10, 0.95), Color(0.62, 0.66, 0.68, 0.34), 1, 9), caja)
	draw_style_box(_caja_estilo(Color(0.15, 0.17, 0.185, 0.95), 9), Rect2(caja.position + Vector2(1, 1), Vector2(caja.size.x - 2, 68)))
	draw_line(caja.position + Vector2(0, 69), caja.position + Vector2(caja.size.x, 69), FILO, 1.5)
	Iconos.reticula(self, caja.position + Vector2(40, 35), 15, ORO)
	_titulo("INFORME TÁCTICO", caja.position + Vector2(68, 35), 31, LETRA)
	for i in 2:
		var b := Rect2(caja.end.x - 122 + i * 60, caja.position.y + 8, 54, 54)
		_vidrio(b, [&"mision_antes", &"mision_luego"][i])
		var e := -1.0 if i == 0 else 1.0
		draw_polyline(PackedVector2Array([b.get_center() + Vector2(-4 * e, -10), b.get_center() + Vector2(5 * e, 0), b.get_center() + Vector2(-4 * e, 10)]), LETRA, 4, true)
	var minuto := Operaciones.minutos(id, _c)
	var pide: float = Dificultad.de("paga") if d.guardias else 1.0
	var filas: Array = [["Misión", d.nombre], ["Tipo", d.tipo], ["Hora", "%02d:%02d · %s" % [minuto / 60, minuto % 60, Operaciones.momento(minuto)]],
		["Clima", "%s · Viento %s m/s" % [NOMBRE_CIELO[Operaciones.cielo(id, _c)], decimal(Operaciones.sopla(id, _c))]], ["Temperatura", "%d °C" % Operaciones.grados(id, _c)],
		["Distancia", Operaciones.LUGARES[id][2]], ["Enemigos", Operaciones.gente(id)], ["Pago", "%s USD%s" % [dolares(roundi(d.pago * pide)), " por %s" % d.get("por", "placa") if d.por_uno else ""]]]
	var x := caja.position.x + 26
	var fin := caja.end.x - 26
	var pie := caja.end.y - 26 - 128
	var alto := (pie - 14 - caja.position.y - 76) / (filas.size() + 1)
	var y := caja.position.y + 76
	for f: Array in filas:
		_texto_en(f[0] + ":", Vector2(x, y + alto * 0.5), 26, APAGADO)
		var ancho := fin - x - _ancho(f[0] + ":", 26) - 14
		var tam := 28
		while tam > 19 and _ancho(f[1], tam) > ancho:
			tam -= 1
		_texto_der(f[1], Vector2(fin, y + alto * 0.5), tam, LETRA if f[0] != "Pago" else VERDE)
		y += alto
		draw_line(Vector2(x, y), Vector2(fin, y), Color(1, 1, 1, 0.11), 1)
	# La dificultad se cambia aquí mismo
	_texto_en("Dificultad:", Vector2(x, y + alto * 0.5), 26, APAGADO)
	var cambia := Rect2(fin - 196, y + 6, 196, alto - 12)
	_vidrio(cambia, StringName("dificultad_%d" % ((_c.dificultad + 1) % 4)))
	_titulo(Dificultad.NOMBRE[_c.dificultad], cambia.get_center() - Vector2(12, 0), 25, ORO, true)
	_flechita(Vector2(cambia.end.x - 24, cambia.get_center().y))
	# Lo que conviene saber, con la foto del sitio. Se toca para ver el terreno
	var nota := Rect2(x, pie, fin - x, 128)
	_botones[&"ver_terreno"] = nota
	draw_style_box(_borde(Color(0.16, 0.125, 0.075, 0.96) if _bajo != &"ver_terreno" else Color(0.26, 0.19, 0.09, 1), Color(ORO, 0.55), 1, 5), nota)
	draw_rect(Rect2(nota.position, Vector2(6, nota.size.y)), ORO)
	var foto_de := _foto_de(id)
	var cabe := nota.size.x - 24 - (178 if foto_de != null else 20)
	parrafo(Operaciones.LUGARES[id][3], nota.position + Vector2(22, 24), cabe, 25, LETRA, 1.2)
	if foto_de != null:
		var marco := Rect2(nota.end.x - 172, nota.position.y + 11, 160, 106)
		draw_texture_rect(foto_de, marco, false)
		draw_rect(marco, FILO, false, 1.5)
		draw_rect(Rect2(marco.position.x, marco.end.y - 27, marco.size.x, 27), Color(0, 0, 0, 0.66))
		_texto("Ver terreno", Vector2(marco.get_center().x, marco.end.y - 14), 20, LETRA)


func _flechita(c: Vector2) -> void:
	draw_polyline(PackedVector2Array([c + Vector2(-3, -7), c + Vector2(4, 0), c + Vector2(-3, 7)]), HUESO, 3, true)


var _fotos_de_sitios := {}

## La foto aérea del sitio, sacada del mismo juego.
func _foto_de(id: StringName) -> Texture2D:
	if not _fotos_de_sitios.has(id):
		var ruta := "res://fondos/sitios/%s.webp" % id
		_fotos_de_sitios[id] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _fotos_de_sitios[id]


## El terreno de la misión, lo que piden y qué conviene llevar.
func _terreno_de_mision() -> void:
	var d: Dictionary = Operaciones.LISTA[_c.operacion]
	var marco := _marco_modal(Vector2(minf(size.x - _margen.x * 2, 1700), minf(size.y - 40, 990)), d.nombre)
	_texto_der(d.tipo, marco.position + Vector2(marco.size.x - 36, 46), 27, ORO)
	var alto := marco.size.y - 84 - 36
	var mapa := Rect2(marco.position + Vector2(36, 102), Vector2(minf(alto - 20, marco.size.x * 0.46), alto - 18))
	_mapa_mision(mapa)
	var x := mapa.end.x + 30
	var ancho := marco.end.x - 36 - x
	var y := 10.0 + parrafo(d.texto, Vector2(x, marco.position.y + 122), ancho, 27, LETRA, 1.32)
	for f: Array in [["Enemigos", Operaciones.gente(_c.operacion)], ["Paga", "%s USD%s" % [dolares(roundi(d.pago * (Dificultad.de("paga") if d.guardias else 1.0))), " por %s" % d.get("por", "placa") if d.por_uno else ""]]]:
		_texto_en(f[0], Vector2(x, y + 14), 26, APAGADO)
		_texto_en(f[1], Vector2(x + 150, y + 14), 27, LETRA)
		y += 44
	if d.guardias:
		_texto_en("Dron", Vector2(x + ancho * 0.60, y - 30), 26, APAGADO)
		_texto_en("Disponible" if Dron.disponible(_c.operacion) else "No hay", Vector2(x + ancho * 0.60 + 80, y - 30), 27, LETRA if Dron.disponible(_c.operacion) else APAGADO)
	y += 24
	_texto_en("Dificultad", Vector2(x, y), 26, APAGADO)
	var w := (ancho - 14 * 3) / 4.0
	for i in 4:
		boton(StringName("dificultad_%d" % i), Rect2(x + i * (w + 14), y + 26, w, 60), Dificultad.NOMBRE[i], _c.dificultad == i, 26)
	_texto_max_izq(Dificultad.DICE[_c.dificultad], Vector2(x + 4, y + 112), 22, APAGADO, ancho - 8)
	if Operaciones.mapa(_c.operacion) != &"valle":
		_conviene_llevar(Rect2(x, y + 142, ancho, 210))
	elif _foto_de(_c.operacion) != null and marco.end.y - 142 - y - 142 > 150:
		# La foto del sitio, recortada al hueco que queda
		var hueco := Rect2(x, y + 142, ancho, marco.end.y - 142 - y - 142)
		var medida := _foto_de(_c.operacion).get_size()
		var parte := Vector2(medida.x, minf(medida.y, medida.x * hueco.size.y / hueco.size.x))
		hueco.size.x = minf(hueco.size.x, hueco.size.y * parte.x / parte.y)
		draw_texture_rect_region(_foto_de(_c.operacion), hueco, Rect2((medida - parte) * 0.5, parte))
		draw_rect(hueco, FILO, false, 1.5)
	boton(&"cerrar_modal", Rect2(x, marco.end.y - 118, 230, 86), "VOLVER", false, 28)
	_boton_desplegar(Rect2(marco.end.x - 36 - 400, marco.end.y - 118, 400, 86), &"desplegar", "DESPLEGAR MISIÓN")


## Elige una misión y, si su pin no se ve, lleva el mapa hasta allá.
func elegir_mision(id: StringName) -> void:
	_c.operacion = id
	var p := planeta.a_pantalla(MapaMundo.de(id))
	if not Rect2(_margen.x + 60, 190, size.x - _margen.x * 2 - ANCHO_INFORME - 190, size.y - 190 - 170).has_point(p) or planeta.viajando():
		planeta.ir(MapaMundo.de(id), planeta.ancho)


func _paso_de_mision(cuanto: int) -> void:
	var ids := Operaciones.LISTA.keys()
	elegir_mision(ids[posmod(ids.find(_c.operacion) + cuanto, ids.size())])


## Un toque en el mapa: el pin más cercano. Si junta varias, se acerca hasta que se separan.
func _tocar_mapa(p: Vector2) -> void:
	var mejor: Array = []
	var menor := 52.0
	for k: Array in _pines:
		var dist := minf(p.distance_to(k[0]), p.distance_to((k[0] as Vector2) - Vector2(0, 26)))
		if dist < menor:
			menor = dist
			mejor = k
	if mejor.is_empty():
		return
	juego.sonar(&"clic", -14.0)
	var ids: Array = mejor[1]
	if ids.size() > 1:
		var suma := Vector2.ZERO
		for id: StringName in ids:
			suma += MapaMundo.de(id)
		planeta.ir(suma / ids.size(), maxf(planeta.ancho * 1.5, planeta.ancho_para(ids + [_c.operacion] if Operaciones.sector(ids[0]) == Operaciones.sector(_c.operacion) else ids)))
	elif ids[0] == _c.operacion:
		modal = &"terreno"
	else:
		elegir_mision(ids[0])


## En el mapa, un dedo lo mueve y dos lo acercan. Lo demás sigue como en las otras pantallas.
func _input(evento: InputEvent) -> void:
	if not visible or seccion != &"operaciones" or sub == &"misiones" or modal != &"":
		_dedos = {}
		super(evento)
		return
	if evento is InputEventMouseButton and evento.pressed and evento.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		planeta.acercar(1.18 if evento.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18, evento.position)
	elif evento is InputEventScreenTouch and evento.pressed:
		if _sobre_un_boton(evento.position):
			super(evento)
			return
		if _dedos.is_empty():
			_corrio = 0.0
		_dedos[evento.index] = evento.position
	elif evento is InputEventScreenTouch and _dedos.has(evento.index):
		_dedos.erase(evento.index)
		if _dedos.is_empty() and _corrio < 18.0:
			_tocar_mapa(evento.position)
	elif evento is InputEventScreenDrag and _dedos.has(evento.index):
		var antes: Vector2 = _dedos[evento.index]
		if _dedos.size() == 1:
			_corrio += antes.distance_to(evento.position)
			if _corrio >= 18.0:
				planeta.mover(evento.position - antes)
		else:
			_corrio = 99.0
			var quieto: Vector2 = _dedos.values()[0] if _dedos.keys()[0] != evento.index else _dedos.values()[1]
			planeta.mover((evento.position - antes) * 0.5)
			planeta.acercar(maxf(30.0, evento.position.distance_to(quieto)) / maxf(30.0, antes.distance_to(quieto)), (evento.position + quieto) * 0.5)
		_dedos[evento.index] = evento.position
	else:
		super(evento)
		return
	get_viewport().set_input_as_handled()


func _sobre_un_boton(p: Vector2) -> bool:
	return p.x > size.x - _margen.x - ANCHO_INFORME and p.y > 154 and p.y < size.y - 140 or _botones.values().any(func(r: Rect2) -> bool: return r.grow(3).has_point(p))


## Lo que conviene llevar ahí, y si ya lo tienes puesto.
func _conviene_llevar(caja: Rect2) -> void:
	var inv := juego.inventario
	panel(caja, 0.9)
	_texto_en("Conviene llevar", caja.position + Vector2(24, 32), 27, LETRA)
	var capa := inv.capa.objetos[0] if not inv.capa.objetos.is_empty() else null
	var filas: Array = [["Traje ghillie de selva", capa != null and capa.dato("bioma") == &"selva"], ["Arma corta o fusil", not inv.colgada.objetos.is_empty() or not inv.pistolera.objetos.is_empty()],
		["Purificador para el agua del río", inv.cuantos(&"purificador") > 0], ["Torniquete y vendas", inv.cuantos(&"torniquete") > 0 and inv.cuantos(&"venda") > 0],
		["Pilas AA: hay poca señal", inv.cuantos(&"pila_aa") > 0], ["Menos del 75 % de carga", inv.carga() < 0.75]]
	if Operaciones.clase(_c.operacion) == &"orilla":
		filas = [["Mira térmica delante de la mira", inv.clip.objetos.any(func(o: Objeto) -> bool: return o.dato("termica") == true)], ["Silenciador en el rifle", inv.puesto.boca == &"supresor"],
			["Pilas AA para la térmica", inv.cuantos(&"pila_aa") > 0], ["Pistola, por si te encuentran", not inv.pistolera.objetos.is_empty()],
			["Torniquete y vendas", inv.cuantos(&"torniquete") > 0 and inv.cuantos(&"venda") > 0], ["Menos del 75 % de carga", inv.carga() < 0.75]]
	elif Operaciones.mapa(_c.operacion) == &"nieve":
		filas = [["Manta térmica: para tirar y dormir", inv.cuantos(&"manta_termica") > 0], ["Ropa para %d °C" % Operaciones.grados(_c.operacion, _c), (_c.vestuario.rango()[0] as int) <= -5],
			["Camuflaje blanco", _c.vestuario.camuflaje(&"nieve") >= 0.8 or (capa != null and capa.dato("bioma") == &"nieve")], ["Telémetro", not inv.visor.objetos.is_empty()],
			["Botellas llenas y raciones", inv.cuantos(&"botella") + inv.cuantos(&"agua") > 0 and inv.cuantos(&"racion") > 0], ["Menos del 75 % de carga", inv.carga() < 0.75]]
	for i in filas.size():
		var p := caja.position + Vector2(24 + (i % 2) * caja.size.x * 0.5, 80 + (i / 2) * 44)
		draw_circle(p + Vector2(9, 0), 8, VERDE if filas[i][1] else Color(HUESO, 0.25))
		_texto_max_izq(filas[i][0], p + Vector2(30, 0), 24, LETRA if filas[i][1] else APAGADO, caja.size.x * 0.5 - 70)


var categoria_mision := &"crecimiento"

func _misiones() -> void:
	velo(0.84)
	var m := _margen.x
	var w := (size.x - m * 2 - 3 * 14) / 4.0
	for i in Misiones.CATEGORIAS.size():
		var c: Array = Misiones.CATEGORIAS[i]
		var caja := Rect2(m + i * (w + 14), 108, w, 92)
		var activa: bool = c[0] == categoria_mision
		boton(StringName("cat_" + c[0]), caja, "", activa)
		var hechas := Misiones.de(c[0], _c).filter(func(id: StringName) -> bool: return Misiones.lleva(id, _c) >= (Misiones.LISTA[id][4] as int)).size()
		_texto_max_izq(c[1], caja.position + Vector2(22, 32), 29, NARANJA if activa else LETRA, w - 120)
		_texto_max_izq(c[2], caja.position + Vector2(22, 67), 21, APAGADO, w - 40)
		_texto_der("%d/%d" % [hechas, Misiones.de(c[0], _c).size()], Vector2(caja.end.x - 20, caja.position.y + 32), 27, LETRA)
		if Misiones.por_cobrar(c[0], _c) > 0:
			draw_circle(caja.position + Vector2(w - 8, 8), 9, NARANJA)
	var ids := Misiones.de(categoria_mision, _c)
	var dentro := Rect2(m, 218, size.x - m * 2 - 12, size.y - 218 - 30)
	var h := 118.0
	var columnas := 2
	var ancho := (dentro.size.x - 14) / columnas
	h = minf(196.0, (dentro.size.y - 14 * 3) / 4.0)
	for i in ids.size():
		var id: StringName = ids[i]
		var d: Array = Misiones.LISTA[id]
		var caja := Rect2(dentro.position.x + (i % columnas) * (ancho + 14), dentro.position.y + (i / columnas) * (h + 14), ancho, h)
		var va := Misiones.lleva(id, _c)
		var lista_ya: bool = va >= (d[4] as int)
		var cobrada := Misiones.cobrada(id, _c)
		panel(caja, 0.95)
		_texto_max_izq(d[1], caja.position + Vector2(24, 34), 30, LETRA if not cobrada else APAGADO, ancho - 260)
		_texto_max_izq(d[2], caja.position + Vector2(24, 72), 24, APAGADO, ancho - 280)
		_texto_der("+%s" % dolares(d[5]), Vector2(caja.end.x - 24, caja.position.y + 34), 29, VERDE if not cobrada else APAGADO)
		var barra := Rect2(caja.position + Vector2(24, h - 34), Vector2(ancho - 300, 8))
		_barrita(barra, 100.0 * va / (d[4] as int), VERDE if lista_ya else NARANJA)
		_texto_en("%s / %s" % [miles(va), miles(d[4])], barra.position + Vector2(0, -22), 24, LETRA)
		var b := Rect2(caja.end.x - 254, caja.end.y - 76, 232, 58)
		if cobrada:
			_texto("COBRADA", b.get_center(), 25, APAGADO)
		elif lista_ya:
			boton(StringName("cobrar_" + id), b, "COBRAR", true, 27)
		else:
			boton(StringName("lugar_" + id), b, "VER UBICACIÓN", false, 24)
	cabecera("OPERACIONES", PESTANAS_OPERACIONES, &"misiones")


var _otros_mapas := {}                ## el de la selva y el nevado: se dibujan la primera vez que se miran

func _mapa_del_territorio(caja: Rect2, dibujo: Texture2D) -> void:
	draw_rect(caja, Color(0.055, 0.066, 0.076, 1))
	var lado := minf(caja.size.x, caja.size.y)
	var marco := Rect2(caja.get_center() - Vector2.ONE * lado * 0.5, Vector2.ONE * lado)
	PantallaMochila.pintar_territorio(self, dibujo, marco)
	for s: Array in Abierto.SITIOS:
		var p := Territorio.en_el_mapa(marco, s[2])
		draw_circle(p, 9, NEGRO)
		draw_circle(p, 7, LED)
	var baja := Territorio.en_el_mapa(marco, Abierto.CLAROS[0])
	draw_circle(baja, 7, LETRA)
	_texto_en("Bajas aquí", baja + Vector2(15, 0), 23, LETRA, true)
	_texto("N", Vector2(marco.get_center().x, marco.position.y + 22), 28, LETRA, true)


func _mapa_mision(caja: Rect2) -> void:
	if _mapa == null:
		_mapa = _hacer_mapa()
	var cual := Operaciones.terreno(_c.operacion)
	var selva := cual != &"valle"
	if selva and not _otros_mapas.has(cual):
		_otros_mapas[cual] = Mundo.hacer_mapa(Abierto.datos().terreno if cual == &"abierto" else (Nieve.datos() if cual == &"nieve" else Selva.datos(cual)), cual)
	if cual == &"abierto":
		_mapa_del_territorio(caja, _otros_mapas[cual])
		return
	var dibujo: Texture2D = _otros_mapas[cual] if selva else _mapa
	# Solo el centro del valle, donde pasa todo
	var noche: bool = _c.operacion in [&"infiltrar", &"caceria"]
	var medio := 2750.0 if noche else (1240.0 if selva else (1700.0 if Operaciones.LISTA[_c.operacion].guardias else 1250.0))
	var medio_z := 1060.0 if noche else (1360.0 if selva else (820.0 if Operaciones.LISTA[_c.operacion].guardias else 0.0))
	var por_pixel := TerrenoDatos.MITAD * 2.0 / _mapa.get_width()
	var parte := Rect2(Vector2(TerrenoDatos.MITAD - medio, TerrenoDatos.MITAD + medio_z - medio) / por_pixel, Vector2.ONE * medio * 2.0 / por_pixel)
	var aire := caja.size.x / caja.size.y
	parte = Rect2(parte.position + Vector2(parte.size.x * (1.0 - aire) * 0.5, 0), Vector2(parte.size.x * aire, parte.size.y))
	# Si la caja es más ancha que el valle, los lados quedan vacíos
	var sobra := maxf(0.0, -parte.position.x) / parte.size.x * caja.size.x
	draw_rect(caja, Color(0.055, 0.066, 0.076, 1))
	draw_texture_rect_region(dibujo, caja.grow_individual(-sobra, 0, -sobra, 0), Rect2(maxf(0.0, parte.position.x), parte.position.y, minf(parte.size.x, _mapa.get_width()), parte.size.y))
	var a := func(px: float, pz: float) -> Vector2: return caja.get_center() + Vector2(px, pz - medio_z) / (medio * 2.0) * caja.size.y
	for k in range(-3, 8):
		if absf(k * 500.0 - medio_z) > medio:
			continue
		draw_line(Vector2(caja.position.x, a.call(0, k * 500.0).y), Vector2(caja.end.x, a.call(0, k * 500.0).y), Color(0, 0, 0, 0.18), 1)
	var hay: bool = Operaciones.LISTA[_c.operacion].guardias
	var marcas: Array = [[Vector2(0, 1078), "Claro de extracción" if selva else "Mirador", VERDE]]
	if cual == &"nieve":
		marcas.append_array([[Nieve.CAMPO, "Puesto", LED], [Nieve.ASERRADERO, "Aserradero", LED], [Nieve.LAGO, "Lago helado", Color("7fb6d6")], [Nieve.REFUGIO, "", LETRA]])
	elif cual == &"finca":
		marcas = [[Selva.FINCA, "La finca", LED], [Selva.POSTE, "Tu puesto y la salida", NARANJA]]
	elif cual == &"ribera":
		marcas = [[Selva.QUINTA, "La casa", LED], [Selva.LLEGADA, "Llegas por el agua", LETRA], [Selva.BOTE, "Tu bote", VERDE]]
	elif selva:
		marcas.append_array([[Selva.CAMPO, "Campamento", LED], [Selva.MUELLE, "Muelle", LED]])
	elif hay:
		if _c.operacion == &"escombros":
			marcas.append([Operaciones.CASERIO, "Escombros", LED])
			for r: Array in Ruina.EN_EL_VALLE:
				var lejos_r := (r[0] as Vector2).distance_to(Operaciones.CASERIO)
				if lejos_r > 100.0 and lejos_r < 950.0:
					marcas.append([r[0], "Muros en ruinas" if r[0] == Vector2(523, 729) else "", NARANJA])
		else:
			marcas.append([Vector2(-190, 120), "Aldea", LED] if _c.operacion != &"duelo" else [Duelo.FRENTE, "Por ahí está", LED])
			if _c.operacion == &"duelo":
				marcas.append([Duelo.PUESTO, "Tu puesto", NARANJA])
			if Operaciones.clase(_c.operacion) == &"identificar":
				marcas.append([Identificar.PUESTO_DEL_VALLE, "Tu puesto", NARANJA])
		if _c.operacion == &"caceria":
			marcas.append_array([[Operaciones.ATERRIZAJE, "Aterrizaje y salida", LETRA], [Caceria.CAMPAMENTO, "Jefe", LED]])
		elif Operaciones.clase(_c.operacion) in Hospital.EN:
			marcas.append([Hospital.LUGAR, "Hospital", VERDE])
		elif noche:
			marcas.append_array([[Operaciones.ATERRIZAJE, "Aterrizaje", LETRA], [Operaciones.PUNTO_DE_TIRO, "Punto de tiro, 2 km", NARANJA], [Operaciones.JEFE, "Objetivo", LED]])
		elif _c.operacion != &"escombros":
			marcas.append([Vector2(Mundo.camino(480.0) + 12, 480), "Camino", LED])
	else:
		for b in juego.blancos:
			marcas.append([Vector2(b.position.x, b.position.z), "", LETRA])
	if hay and not noche and _c.operacion != &"caceria" and not Operaciones.clase(_c.operacion) in [&"identificar", &"duelo", &"orilla"] and not Operaciones.clase(_c.operacion) in Hospital.EN:
		marcas.append([Operaciones.bajada(_c.operacion), "Aterrizaje, a 2 km", LETRA])
	if _c.operacion == &"recuperar":
		marcas.append([Vector2(-118, 262), "Radio", DORADO])
	if _c.alijo:
		var alijo := Operaciones.donde_esta_el_alijo(_c.operacion)
		marcas.append([Vector2(alijo.x, alijo.z), "Alijo", DORADO])
	for mk: Array in marcas:
		var p: Vector2 = a.call(mk[0].x, mk[0].y)
		draw_circle(p, 11, NEGRO)
		draw_circle(p, 8, mk[2])
		if mk[1] != "":
			_texto_en(mk[1], p + Vector2(18, 0), 25, LETRA, true)
	_texto("N", Vector2(caja.get_center().x, caja.position.y + 22), 28, LETRA, true)


## Lo que de verdad te puede arruinar la salida: primero lo que se arregla con el depósito o la tienda.
func _alertas() -> Array[String]:
	var a: Array[String] = []
	for f in Preparativos.new(_c).faltas():
		a.append(f.texto)
	a.append_array(_otras_alertas())
	return a


## Lo que no se compra: el peso, el cuerpo y lo que se hace en ARMERÍA.
func _otras_alertas() -> Array[String]:
	var inv := juego.inventario
	var v := juego.vida
	var a: Array[String] = []
	var kilos := Salto.kilos_en_tierra(_c)      # el paracaídas se suelta al tocar suelo
	if inv.puesto.dato("ranura") == &"principal" and inv.puesto.mira == &"":
		a.append("Tu rifle no tiene mira: ponla en ARMERÍA")
	if kilos > inv.limite():
		a.append("Pasas de %s kg: puedes salir, pero sin correr y más lento" % decimal(inv.limite()))
	elif kilos > inv.limite() * 0.85:
		a.append("Vas pesado: %s kg" % decimal(kilos))
	if not Operaciones.LISTA[_c.operacion].guardias:
		return a
	if Operaciones.LISTA[_c.operacion].has("noche") and not inv.nocturnas.objetos.is_empty() and not Inventario.en_ranura(inv.cabeza) in Inventario.CON_MONTURA \
			and not Objeto.CATALOGO[Inventario.en_ranura(inv.nocturnas)].has("de_mano"):
		a.append("Tu casco no tiene montura para las gafas nocturnas")
	if v.salud < 60.0:
		a.append("Estás herido: vida al %d %%" % roundi(v.salud))
	if v.descanso < 30.0:
		a.append("Te falta sueño")
	if _c.canon < 30.0 and inv.cuantos(&"kit_limpieza") > 0:
		a.append("El cañón está sucio: límpialo en ARMERÍA")
	return a


func _marco_modal(medida: Vector2, titulo: String) -> Rect2:
	var marco := Rect2((size - medida) * 0.5, medida)
	draw_style_box(_borde(Color(0.075, 0.09, 0.105, 0.99), Color(NARANJA, 0.7), 2, 6), marco)
	_texto_en(titulo, marco.position + Vector2(36, 46), 36, LETRA)
	draw_line(marco.position + Vector2(0, 84), marco.position + Vector2(medida.x, 84), LINEA, 1)
	return marco


var _sin_marcar := {}                 ## faltas que se decidió no comprar
var _plan := {}                       ## lo que se calculó para el resumen: se rehace con cada toque

## Todo lo del resumen de una vez. Es caro para cada cuadro: solo se recalcula al abrirlo y después de cada toque.
func _planear() -> void:
	var p := Preparativos.new(_c)
	var faltas := p.faltas()
	var marcadas := faltas.filter(func(f: Dictionary) -> bool: return not _sin_marcar.has(f.clave))
	var filas: Array = []
	var total := 0
	var kilos := 0.0
	var guardado := 0
	var tiendas := {}
	for f in faltas:
		var hay := p.en_deposito(f)
		var n := p.pedidos(f)
		var va: bool = not _sin_marcar.has(f.clave)
		filas.append({"clave": f.clave, "texto": f.texto, "hay": hay, "pide": n, "nombre": Objeto.CATALOGO[f.compra].nombre, "unidades": n * Campana.lote(f.compra), "cuesta": p.cuesta(f), "kilos": p.pesa(f), "marcada": va})
		if va and n > 0:
			total += p.cuesta(f)
			kilos += p.pesa(f)
			tiendas[f.tienda] = true
		if va and hay > 0:
			guardado += 1
	_plan = {"filas": filas, "total": total, "kilos": kilos, "guardado": guardado, "equipar": p.equipar(marcadas, true).puestos if guardado > 0 else 0,
		"compra": p.comprar(marcadas, true), "tiendas": tiendas, "otras": _otras_alertas()}


## Qué dice el botón de comprar y si se puede tocar.
func _boton_comprar() -> Array:
	var compra: Dictionary = _plan.compra
	if compra.completo:
		return ["%s • %s" % ["COMPRAR FALTANTE" if _plan.guardado > 0 else "COMPRAR TODO", dolares(_plan.total)], true]
	if compra.gasto > 0:
		return ["COMPRAR LO POSIBLE • %s" % dolares(compra.gasto), true]
	if compra.sin_plata:
		return ["FALTAN %s" % dolares((_plan.total as int) - _c.presupuesto), false]
	return ["SIN ESPACIO / PESO", false]


## A dónde manda el otro botón: el apartado exacto de lo que falta comprar, o el equipo si no cabe.
func _boton_ir() -> String:
	if _plan.compra.sin_sitio:
		return "ABRIR EQUIPO"
	if _plan.tiendas.size() > 1:
		return "IR A TIENDA"
	return "IR A ARMERÍA" if _plan.tiendas.has(&"armeria") else "IR A SUMINISTROS"


func _salida() -> void:
	if _plan.is_empty():
		_planear()
	var marco := _marco_modal(Vector2(minf(size.x - _margen.x * 2, 1640), minf(size.y - 40, 960)), "RESUMEN DE SALIDA")
	var d: Dictionary = Operaciones.LISTA[_c.operacion]
	var minuto := Operaciones.minutos(_c.operacion, _c)
	var inv := juego.inventario
	var x := marco.position.x + 36
	var y := marco.position.y + 126
	for f: Array in [["Encargo", d.nombre], ["Peso", "%s / %s kg" % [decimal(Salto.kilos_en_tierra(_c)), decimal(juego.inventario.limite())]], ["Munición", "%d en el arma, %d de reserva" % [juego.cargador, inv.balas()]],
			["Hora", "Bajas a las %02d:%02d" % [minuto / 60, minuto % 60]], ["Clima", "%s, %d °C" % [NOMBRE_CIELO[Operaciones.cielo(_c.operacion, _c)], Operaciones.grados(_c.operacion, _c)]], ["Escuadra", "Vas solo" if _c.grupo().is_empty() or not d.guardias else "Tú (%s) y %d más" % [(Escuadra.NOMBRE[_c.personaje] as String).to_lower(), _c.grupo().size()]], ["Camuflaje", _c.vestuario.texto_camuflaje(&"noche" if minuto < 330 or minuto >= 1170 else {&"selva": &"monte", &"nieve": &"nieve"}.get(Operaciones.mapa(_c.operacion), &"arido"))], ["Vida", "%d %%" % roundi(juego.vida.salud)], ["Dinero", dolares(_c.presupuesto)]]:
		_texto_en(f[0], Vector2(x, y), 26, APAGADO)
		_texto_max_izq(f[1], Vector2(x + 150, y), 27, LETRA, 400)
		y += 50
	if Salto.hay_donde(_c.operacion):
		_como_llegas(Rect2(x, y - 6, 548, marco.end.y - 142 - y))
	x = marco.position.x + 620
	y = marco.position.y + 122
	var ancho := marco.end.x - 36 - x
	var filas: Array = _plan.filas
	var otras: Array = _plan.otras
	var abajo := marco.end.y - 142.0
	var nada := filas.is_empty() and otras.is_empty()
	if nada:
		Iconos.visto(self, Vector2(x + 18, y), 18, VERDE)
		_texto_en("Todo listo para salir", Vector2(x + 50, y), 32, VERDE)
	else:
		_texto_en("Antes de salir", Vector2(x, y), 30, AMBAR)
		var comprable: bool = filas.any(func(f: Dictionary) -> bool: return f.pide > 0)
		var pie := 0.0
		if not filas.is_empty():
			pie = 92.0 + (90.0 if comprable else 0.0) + (90.0 if _plan.guardado > 0 else 0.0)
		var dentro := Rect2(x, y + 30, ancho, abajo - pie - y - 34)
		var sube := lista(&"salida", dentro, filas.size() * 84.0 + otras.size() * 46.0)
		var fy := dentro.position.y - sube
		for f: Dictionary in filas:
			var caja := Rect2(x, fy, ancho, 76)
			fy += 84
			if caja.position.y < dentro.position.y - 60 or caja.position.y > dentro.end.y:
				continue
			boton(StringName("marcar_" + f.clave), caja)
			_recortes[StringName("marcar_" + f.clave)] = dentro
			var cuadro := Rect2(caja.position + Vector2(16, 21), Vector2(34, 34))
			draw_style_box(_borde(Color(0.30, 0.17, 0.09, 1) if f.marcada else Color(0.08, 0.09, 0.10, 1), NARANJA if f.marcada else HUESO, 2, 4), cuadro)
			if f.marcada:
				Iconos.visto(self, cuadro.get_center(), 14, NARANJA)
			_texto_max_izq(f.texto, caja.position + Vector2(68, 24), 26, LETRA, ancho - 260)
			var hay: String = "En depósito ×%d" % f.hay if f.hay > 0 else "Falta en bodega"
			_texto_en(hay, caja.position + Vector2(68, 55), 22, VERDE if f.hay > 0 else AMBAR)
			if f.pide > 0:
				_texto_max_izq("• %s ×%d, %s kg" % [f.nombre, f.unidades, _centesimas(f.kilos)], caja.position + Vector2(78 + _ancho(hay, 22), 55), 22, APAGADO, ancho - 270 - _ancho(hay, 22))
				_texto_der(dolares(f.cuesta), Vector2(caja.end.x - 20, caja.get_center().y), 29, LETRA if f.marcada else APAGADO)
			else:
				_texto_der("Gratis", Vector2(caja.end.x - 20, caja.get_center().y), 27, VERDE)
		for a: String in otras:
			if fy > dentro.position.y - 20 and fy < dentro.end.y - 16:
				draw_colored_polygon(PackedVector2Array([Vector2(x + 16, fy + 29), Vector2(x + 38, fy + 29), Vector2(x + 27, fy + 9)]), AMBAR)
				_texto_max_izq(a, Vector2(x + 54, fy + 20), 25, LETRA, ancho - 70)
			fy += 46
		var tono := Color(0.075, 0.09, 0.105, 1)
		draw_rect(Rect2(x - 4, dentro.position.y - 62, ancho + 12, 62), tono)
		draw_rect(Rect2(x - 4, dentro.end.y, ancho + 12, abajo - dentro.end.y), tono)
		_texto_en("Antes de salir", Vector2(x, y), 30, AMBAR)
		if pie > 0.0:
			var py := dentro.end.y + 34
			draw_line(Vector2(x, py - 24), Vector2(x + ancho, py - 24), LINEA, 1)
			_texto_en("Total: %s" % dolares(_plan.total), Vector2(x, py + 10), 30, LETRA)
			_texto_en("%s kg más" % _centesimas(_plan.kilos), Vector2(x + 40 + _ancho("Total: %s" % dolares(_plan.total), 30), py + 10), 24, APAGADO)
			if comprable and not _plan.compra.completo:
				var queda := "Faltan %s" % dolares((_plan.total as int) - _c.presupuesto) if _plan.compra.sin_plata else "No todo cabe en tu equipo"
				_texto_der(queda, Vector2(x + ancho, py + 10), 27, LED)
			py += 48
			if _plan.guardado > 0:
				var puede: bool = _plan.equipar > 0
				boton(&"equipar_faltas", Rect2(x, py, ancho, 76), "EQUIPAR RÁPIDO • Gratis (%d)" % _plan.equipar if puede else "NO CABE LO DEL DEPÓSITO", puede, 29)
				if not puede:
					_botones.erase(&"equipar_faltas")
				py += 90
			if comprable:
				var texto := _boton_comprar()
				boton(&"comprar_faltas", Rect2(x, py, ancho * 0.6 - 8, 76), texto[0], texto[1], 28)
				if not texto[1]:
					_botones.erase(&"comprar_faltas")
				boton(&"ir_a_comprar", Rect2(x + ancho * 0.6 + 8, py, ancho * 0.4 - 8, 76), _boton_ir(), false, 27)
	boton(&"cerrar_modal", Rect2(marco.position.x + 36, marco.end.y - 118, 230, 86), "VOLVER", false, 28)
	boton(&"ir_personaje", Rect2(marco.position.x + 282, marco.end.y - 118, 300, 86), "EQUIPAMIENTO", false, 28)
	_boton_desplegar(Rect2(marco.end.x - 36 - 420, marco.end.y - 118, 420, 86), &"confirmar", "DESPLEGAR" if nada else "SALIR IGUAL")


## Cómo llegas al territorio: tres botones. Lo que no tienes lleva su precio y se compra con el mismo toque.
func _como_llegas(caja: Rect2) -> void:
	_texto_en("Cómo llegas", caja.position + Vector2(0, 14), 26, AMBAR)
	var va := Salto.entrada(_c)
	var alto := minf((caja.size.y - 36) / 3.0 - 8, 62.0)
	for i in Salto.ENTRADAS.size():
		var id: StringName = Salto.ENTRADAS[i][0]
		var b := Rect2(caja.position + Vector2(0, 36 + i * (alto + 8)), Vector2(caja.size.x, alto))
		boton(StringName("entrar_" + id), b, "", va == id)
		_texto_en(Salto.ENTRADAS[i][1], Vector2(b.position.x + 22, b.get_center().y), 26, NARANJA if va == id else LETRA)
		var dice := "como siempre"
		if id != &"helicoptero":
			var pieza := Salto.pide(id)
			dice = "%s kg en el aire" % decimal(Objeto.CATALOGO[pieza].kilos)
			if Salto.puesto(_c.inventario) != pieza:
				dice = "lo tienes" if Salto.tengo(_c, pieza) != null else dolares(_c.precio(pieza))
		_texto_der(dice, Vector2(b.end.x - 20, b.get_center().y), 23, APAGADO)


func _elegir_entrada(cual: StringName) -> void:
	var antes := _c.presupuesto
	var no := Salto.elegir(_c, cual)
	if no != "":
		avisar(no, LED)
		return
	juego.sonar(&"clic", -12.0)
	vestir()
	_c.guardar()
	_plan = {}
	if _c.presupuesto < antes:
		avisar("Comprado por %s: lo llevas puesto" % dolares(antes - _c.presupuesto), VERDE)


func _equipar_faltas() -> void:
	var p := Preparativos.new(_c)
	var sale := p.equipar(p.faltas().filter(func(f: Dictionary) -> bool: return not _sin_marcar.has(f.clave)))
	_contar_equipado(sale)


func _contar_equipado(r_e: Dictionary) -> void:
	vestir()
	_c.guardar()
	elegido = null
	if r_e.puestos == 0 and r_e.quedan.is_empty():
		avisar("No falta nada, o no hay con qué en el depósito")
	else:
		avisar(("Equipado del depósito: %d cosa%s" % [r_e.puestos, "" if r_e.puestos == 1 else "s"]) + ("" if r_e.quedan.is_empty() else " • No cabe: %s" % ", ".join(r_e.quedan.slice(0, 2))), VERDE if r_e.quedan.is_empty() else AMBAR)


func _comprar_faltas() -> void:
	var p := Preparativos.new(_c)
	var r_c := p.comprar(p.faltas().filter(func(f: Dictionary) -> bool: return not _sin_marcar.has(f.clave)))
	if r_c.compradas == 0:
		avisar("No se compró nada", LED)
		return
	juego.sonar(&"recarga", -10.0)
	vestir()
	_c.guardar()
	avisar("Comprado por %s: va en tu equipo%s" % [dolares(r_c.gasto), "" if r_c.al_deposito == 0 else ", y lo que sobró al depósito"], VERDE)


func _informe() -> void:
	var marco := _marco_modal(Vector2(860, 600), "INFORME")
	var i := _c.informe
	if i.is_empty():
		_texto("Todavía no hay ninguna salida.", marco.get_center(), 28, APAGADO)
	else:
		var bien: bool = i.cumplida
		_texto_en(i.nombre, marco.position + Vector2(36, 128), 34, LETRA)
		_texto_der("CUMPLIDA" if bien else ("ABORTADA, A SALVO" if i.get("abortada", false) else "DE VUELTA" if i.salvo else "ABANDONADA"), marco.position + Vector2(marco.size.x - 36, 128), 30, VERDE if bien else (AMBAR if i.salvo else LED))
		var y := marco.position.y + 186
		for f: Array in [["Objetivo", i.avance], ["Disparos", "%d, con %d impactos" % [i.disparos, i.impactos]], ["Te descubrieron", "Sí" if i.descubierto else "No"], ["Confirmó Charlie Bravo", "%d abatidos  •  +%s" % [i.get("reportados", 0), dolares(i.get("por_reportes", 0))]], ["En el valle", "%d min" % i.minutos], ["Pago", "+%s" % dolares(i.pago)], ["Perdiste", "%d cosa%s que recogiste" % [i.get("perdido", 0), "" if i.get("perdido", 0) == 1 else "s"]], ["Insignia", i.get("insignia", "")]].filter(func(f: Array) -> bool: return f[1] != "" and (f[0] != "Perdiste" or i.get("perdido", 0) > 0)):
			_texto_en(f[0], Vector2(marco.position.x + 36, y), 27, APAGADO)
			_texto_der(f[1], Vector2(marco.end.x - 36, y), 28, VERDE if f[0] == "Pago" and i.pago > 0 else LETRA)
			y += 48
	boton(&"cerrar_modal", Rect2(marco.get_center().x - 180, marco.end.y - 112, 360, 82), "ENTENDIDO", true, 29)


# --- Armero -----------------------------------------------------------------------------------------------------

const PESTANAS_ARMERO: Array = [[&"mantenimiento", "Mis armas"], [&"recarga", "Recarga"], [&"libreta", "Libreta"]]

func _marco_cargador() -> Rect2:
	return Rect2(Vector2(size.x - _margen.x - 640, 150), Vector2(620, 690))


func _recarga() -> void:
	velo(0.78)
	var m := _margen.x
	var todos := _cargadores()
	if todos.is_empty():
		_texto("No llevas armas ni tienes cargadores", size * 0.5, 30, APAGADO)
		cabecera("ARMERÍA", PESTANAS_ARMERO, &"recarga")
		return
	if cargando == null or not cargando in todos:
		cargando = todos[0]
	var ancho := size.x - m * 2 - 680
	var columnas := maxi(2, int(ancho / 270.0))
	var w := (ancho - (columnas - 1) * 16) / columnas
	var dentro := Rect2(m, 168, ancho, size.y - 168 - 124)
	var sube := lista(&"cargadores", dentro, ceilf(todos.size() / float(columnas)) * 206.0)
	for i in todos.size():
		var o := todos[i]
		var caja := Rect2(m + (i % columnas) * (w + 16), dentro.position.y + (i / columnas) * 206 - sube, w, 192)
		if caja.end.y < dentro.position.y or caja.position.y > dentro.end.y:
			continue
		boton(StringName("cargador_%d" % i), caja, "", o == cargando)
		_recortes[StringName("cargador_%d" % i)] = dentro
		_foto_en(o.id, Rect2(caja.position + Vector2(12, 18), Vector2(100, 140)))
		var donde := o.nombre() if juego.inventario.contenedor_de(o) in juego.inventario.ranuras() else "%s • %s" % [o.nombre().trim_prefix("Cargador "), "depósito" if _c.deposito.objetos.has(o) else "contigo"]
		_texto_max_izq(donde, caja.position + Vector2(126, 32), 24, NARANJA if i == 0 or o.es_arma() else APAGADO, w - 134)
		_texto_en("%d / %d" % [o.balas, o.caben()], caja.position + Vector2(126, 68), 30, LED if o.balas == 0 else LETRA)
		if o.es_cargador():
			_texto_max_izq("Para %s" % o.sirve_en(true), caja.position + Vector2(12, 178), 19, DORADO, w - 24)
		if o.caben() > 6:
			_barrita(Rect2(caja.position + Vector2(126, 100), Vector2(w - 146, 8)), 100.0 * o.balas / o.caben(), DORADO)
			_texto_max_izq(Objeto.BALAS[o.acepta()[0]].nombre, caja.position + Vector2(126, 134), 22, APAGADO, w - 134)
			continue
		for k in o.balas:
			_bala_acostada(Rect2(caja.position + Vector2(126, 164 - (k + 1) * 15), Vector2(minf(w - 146, 100), 12)), Objeto.BALAS[o.tiros[k]].punta)
	# Lo que asoma por encima y por debajo de la lista
	draw_rect(Rect2(m - 4, 84, ancho + 8, dentro.position.y - 88), Color(0.06, 0.07, 0.08, 0.96))
	_texto_en("Cargadores", Vector2(m, 134), 32, LETRA)
	draw_rect(Rect2(m - 4, dentro.end.y, ancho + 8, size.y - dentro.end.y), Color(0.06, 0.07, 0.08, 0.96))
	# Recarga inteligente: una trazadora por cada tantas perforantes
	var y := size.y - 108
	var cada: int = _c.elegidos.get(&"proporcion", 4)
	var b := (ancho - 32) / 3.0
	boton(&"mezclar_uno", Rect2(m, y, b, 68), "Recarga inteligente", true, 26)
	boton(&"mezclar_todos", Rect2(m + b + 16, y, b, 68), "En todos los que llevo", false, 24)
	boton(&"mezcla_menos", Rect2(m + (b + 16) * 2, y, 60, 68), "−", false, 40)
	boton(&"mezcla_mas", Rect2(m + ancho - 60, y, 60, 68), "+", false, 36)
	_texto("1 trazadora cada %d" % cada, Vector2(m + (b + 16) * 2 + b * 0.5, y + 22), 22, LETRA)
	_texto("perforante%s" % ("" if cada == 1 else "s"), Vector2(m + (b + 16) * 2 + b * 0.5, y + 47), 20, APAGADO)
	_texto_en("Usa las balas sueltas del depósito y de tu mochila", Vector2(m, size.y - 22), 20, APAGADO)
	_ubicar_cargador()
	_botones.erase(&"cargador_x")
	_botones[&"cargador_x"] = Rect2(-500, -500, 1, 1)
	_dibujar_cargador()
	cabecera("ARMERÍA", PESTANAS_ARMERO, &"recarga")


## La misma tarjeta de tiro que sale en la mira, completa.
func _libreta() -> void:
	velo(0.72)
	var hoja := Rect2(size.x * 0.5 - 480, 124, 960, size.y - 170)
	draw_style_box(_caja_estilo(Color("4a3222"), 14), hoja.grow(16))
	draw_style_box(_caja_estilo(Color("e2d9c0"), 6), hoja)
	draw_line(Vector2(hoja.get_center().x, hoja.position.y), Vector2(hoja.get_center().x, hoja.end.y), Color(0, 0, 0, 0.22), 3)
	var tinta := Color("3a342a")
	_texto("Tarjeta de tiro • cero a 100 m", Vector2(hoja.get_center().x, hoja.position.y + 40), 32, tinta)
	for lado in 2:
		var x := hoja.position.x + 60 + lado * 480
		_texto_en("metros", Vector2(x, hoja.position.y + 92), 24, Color(tinta, 0.7))
		_texto_en("torreta", Vector2(x + 210, hoja.position.y + 92), 24, Color(tinta, 0.7))
		var salto := (hoja.size.y - 130) / 11.0
		for i in 10:
			var d := 100 + (i + lado * 10) * 100
			var y := hoja.position.y + 134 + i * salto
			draw_line(Vector2(x - 10, y + salto * 0.5), Vector2(x + 350, y + salto * 0.5), Color(0.25, 0.35, 0.5, 0.25), 1)
			_texto_en(miles(d), Vector2(x, y), 29, tinta)
			_texto_en(decimal(Balistica.correccion(d)), Vector2(x + 210, y), 31, Color("8a3b22"))
	cabecera("ARMERÍA", PESTANAS_ARMERO, &"libreta")


# --- Suministros ----------------------------------------------------------------------------------------------------

const PESTANAS_SUMINISTROS: Array = [[&"comprar", "Solicitar"], [&"ropa", "Ropa"], [&"devolver", "Devolver"], [&"historial", "Historial"]]

func _comprar() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LISO)
	var m := _margen.x
	var izq := 300.0
	var dentro := Rect2(m + izq + 20, 204, size.x - m * 2 - izq - 32, size.y - 204 - 36)
	var ids := _articulos()
	if categoria in EN_ESTANTE and _busca.text.strip_edges() == "":
		_estante(Rect2(dentro.position, dentro.size), ids)
		_estantes_de_la_izquierda(m, izq)
		return
	var usados: bool = not ids.is_empty() and ids.all(func(id: StringName) -> bool: return Campana.con_condicion(id))
	if usados:
		_chips_de_condicion(Vector2(dentro.position.x, 204), 56)
		dentro = dentro.grow_side(SIDE_TOP, -72)
	var columnas := 3 if dentro.size.x < 1700 else 4
	var w := (dentro.size.x - (columnas - 1) * 18) / columnas
	var h := 330.0
	var sube := lista(&"catalogo", dentro, ceilf(ids.size() / float(columnas)) * (h + 18))
	for i in ids.size():
		var id: StringName = ids[i]
		var d: Dictionary = Objeto.CATALOGO[id]
		var caja := Rect2(dentro.position.x + (i % columnas) * (w + 18), dentro.position.y + (i / columnas) * (h + 18) - sube, w, h)
		if caja.end.y < dentro.position.y or caja.position.y > dentro.end.y:
			continue
		boton(StringName("articulo_" + id), caja)
		_recortes[StringName("articulo_" + id)] = dentro
		_foto_en(id, Rect2(caja.position + Vector2(40, 22), Vector2(w - 80, h - 166)))
		_estrellas(id, caja.position + Vector2(34, 34), 16, dentro)
		if id == _c.oferta():
			_texto_der("−30 %", caja.position + Vector2(w - 18, 30), 26, VERDE)
		_texto_max_izq(d.nombre, Vector2(caja.position.x + 18, caja.end.y - 92), 28, LETRA, w - 36)
		_marca_sirve(_de_muestra(id), caja, 24)
		var dice := _dato_de_tarjeta(id)
		if dice != "":
			_texto_der(dice, Vector2(caja.end.x - 18, caja.end.y - 124), 22, HUESO, true)
		draw_line(Vector2(caja.position.x + 18, caja.end.y - 66), Vector2(caja.end.x - 18, caja.end.y - 66), LINEA, 1)
		Iconos.billete(self, Vector2(caja.position.x + 38, caja.end.y - 34), 16)
		var cuesta := _c.precio_de(id, condicion)
		_texto_en(dolares(cuesta), Vector2(caja.position.x + 68, caja.end.y - 34), 28, LETRA if _c.presupuesto >= cuesta else LED)
		if Campana.con_condicion(id):
			_durabilidad(Rect2(caja.position + Vector2(18, h - 69), Vector2(w - 36, 6)), condicion)
		var peso: float = d.kilos if Campana.lote(id) == 1 else Campana.lote(id) * Objeto.peso_bala(Objeto.nuevo(id).tipo_de_caja())
		_texto_der("%s kg%s" % [_centesimas(peso), " • ×%d" % Campana.lote(id) if Campana.lote(id) > 1 else ""], Vector2(caja.end.x - 18, caja.end.y - 34), 23, APAGADO)
	tapar(dentro)
	if usados:
		_chips_de_condicion(Vector2(dentro.position.x, 204), 56)
	if ids.is_empty():
		_texto("Nada con ese nombre" if categoria != &"favorito" or _busca.text != "" else "Marca con la estrella dorada lo que quieras tener a mano", dentro.get_center(), 30, APAGADO)
	_estantes_de_la_izquierda(m, izq)


## El buscador de arriba y los apartados de la tienda.
func _estantes_de_la_izquierda(m: float, izq: float) -> void:
	_busca.visible = modal == &""
	_busca.position = Vector2(m, 108)
	_busca.size = Vector2(size.x - m * 2 - 262, 72)
	boton(&"buscar", Rect2(size.x - m - 246, 108, 246, 72), "Buscar objetos", false, 27)
	var estantes := Rect2(m, 204, izq, size.y - 204 - 36)
	var filas: Array = [[&"favorito", "Favoritos", 0]]
	for g: Array in GRUPOS:
		filas.append([g[0], g[1], 1])
		if grupo_de(categoria) == g[0]:
			for x: Array in g[2]:
				if _hay_en(x[0]):
					filas.append([x[0], x[1], 2])
	filas.append([&"todo", "Todo", 0])
	var baja := lista(&"categorias", estantes, filas.size() * 72.0)
	for i in filas.size():
		var c: Array = filas[i]
		var sangra := 18.0 if c[2] == 2 else 0.0
		var caja := Rect2(m + sangra, 204 + i * 72 - baja, izq - sangra, 64)
		if caja.end.y < estantes.position.y or caja.position.y > estantes.end.y:
			continue
		boton(StringName("categoria_" + c[0]), caja, "", c[0] == categoria)
		_recortes[StringName("categoria_" + c[0])] = estantes
		_texto_max_izq(c[1], Vector2(caja.position.x + 18, caja.get_center().y), 26 if c[2] < 2 else 23, NARANJA if c[0] == categoria else LETRA, caja.size.x - (66 if c[2] == 1 else 34))
		if c[2] == 1:
			var p := Vector2(caja.end.x - 26, caja.get_center().y)
			var abierto: bool = grupo_de(categoria) == c[0]
			draw_polyline(PackedVector2Array([p + Vector2(-9, -5), p + Vector2(0, 5), p + Vector2(9, -5)] if abierto else [p + Vector2(-5, -9), p + Vector2(5, 0), p + Vector2(-5, 9)]), HUESO, 3, true)
	tapar(estantes)
	cabecera("SUMINISTROS", PESTANAS_SUMINISTROS, &"comprar")


## Si en ese apartado se vende algo: los vacíos no se enseñan.
func _hay_en(cual: StringName) -> bool:
	return Campana.PRECIO.keys().any(func(id: StringName) -> bool: return _seccion_de(id) == cual)


## Nuevo, seminuevo o gastado: vale para todo lo que protege.
func _chips_de_condicion(p: Vector2, alto: float) -> void:
	for i in Campana.CONDICIONES.size():
		var k: Array = Campana.CONDICIONES[i]
		boton(StringName("condicion_" + k[0]), Rect2(p + Vector2(i * 214, 0), Vector2(204, alto)), "%s • %d %%" % [k[1], roundi(k[2])], condicion == k[0], 24)


func _durabilidad(caja: Rect2, cual: StringName) -> void:
	for k: Array in Campana.CONDICIONES:
		if k[0] == cual:
			draw_rect(caja, Color(1, 1, 1, 0.14))
			draw_rect(Rect2(caja.position, Vector2(caja.size.x * (k[2] as float) / 100.0, caja.size.y)), VERDE if k[2] > 60.0 else AMBAR)


## Un número de 0 a 1, en palabras.
static func _grado(v: float) -> String:
	return "nula" if v <= 0.01 else ("baja" if v < 0.30 else ("media" if v < 0.55 else ("alta" if v < 0.75 else "muy alta")))


## Lo que decide una compra, a la vista: calibre y balas, montura, kilos que aguanta o energía.
func _dato_de_tarjeta(id: StringName) -> String:
	var d: Dictionary = Objeto.CATALOGO[id]
	var o := Objeto.nuevo(id)
	if o.es_arma() and o.caben() > 0:
		return "%s • %d balas" % [Armeria.modos(id), o.caben()]
	if o.es_cargador():
		return "%d balas • %s" % [o.caben(), o.sirve_en(true)]
	if d.categoria == &"medicina":
		return "%s s%s" % [decimal(d.tarda), " • %d por s" % d.cura if d.has("cura") else ""]
	if d.has("oye"):
		return "Oye %d m • aísla %d %%" % [roundi(d.oye), roundi((d.aisla as float) * 100)]
	if d.has("nivel"):
		return "Nivel %d • %d %%" % [d.nivel, roundi((d.protege as float) * 100)] if d.nivel > 0 else "Sin blindaje"
	if d.get("ranura") == &"placa":
		return "Para el %d %%" % roundi((d.protege as float) * 100)
	if d.has("limite"):
		return "%d×%d • hasta %s kg" % [d.bolsas.x, d.bolsas.y, decimal(d.limite)]
	if d.get("ranura") == &"cabeza":
		return "Con montura NVG" if id in Inventario.CON_MONTURA else "Sin montura NVG"
	if d.has("vatios"):
		return "%s W" % decimal(d.vatios)
	if d.has("wh"):
		return "%s Wh" % decimal(d.wh)
	return ""


func _articulos() -> Array:
	var texto := _busca.text.strip_edges().to_lower()
	var grupo := categoria if String(categoria).begins_with("g_") else &""
	return favoritos_primero(Campana.PRECIO.keys().filter(func(id: StringName) -> bool:
		if texto != "":
			return texto in (Objeto.CATALOGO[id].nombre as String).to_lower()
		if categoria == &"favorito":
			return id in _c.favoritos
		if categoria == &"todo":
			return true
		var suya := _seccion_de(id)
		return grupo_de(suya) == grupo if grupo != &"" else suya == categoria))


static var _secciones := {}

static func _seccion_de(id: StringName) -> StringName:
	if not _secciones.has(id):
		_secciones[id] = Objeto.nuevo(id).seccion()
	return _secciones[id]


func _ficha_articulo() -> void:
	var d: Dictionary = Objeto.CATALOGO[articulo]
	var o := Objeto.nuevo(articulo, Campana.lote(articulo))
	var marco := _marco_modal(Vector2(1080, 720), d.nombre)
	var foto := Rect2(marco.position + Vector2(36, 116), Vector2(360, 330))
	draw_style_box(_borde(Color(0.055, 0.066, 0.076, 1), LINEA), foto)
	_foto_en(articulo, foto.grow(-24))
	var x := marco.position.x + 436
	var y := marco.position.y + 140
	var tiene := 0
	for p in juego.inventario.a_mano():
		if p.id == articulo:
			tiene += p.cantidad
	var cuesta := _c.precio_de(articulo, condicion)
	_estrellas(articulo, foto.position + Vector2(34, 34), 17, marco)
	var filas: Array = [["Precio", "%s%s" % [dolares(cuesta), " por %d" % Campana.lote(articulo) if Campana.lote(articulo) > 1 else ""]],
		["Tipo", Objeto.NOMBRE_CATEGORIA[d.categoria]], ["Ocupa", "%d×%d celdas" % [d.w, d.h]], ["Pesa", "%s kg" % _centesimas(o.kilos())], ["Ya tienes", str(tiene)]]
	if o.es_arma() and o.caben() > 0:
		filas.append(["Dispara", {"De cerrojo": "De cerrojo: un tiro y accionas", "De corredera": "De corredera: un tiro y accionas", "Semi y automática": "Semi o automática, con selector"}.get(Armeria.modos(articulo), Armeria.modos(articulo) + (": mantén FUEGO" if Armeria.modos(articulo) == "Automática" else ": un tiro por toque"))])
		filas.append(["Calibre", ", ".join(o.acepta().map(func(t: StringName) -> String: return Objeto.BALAS[t].nombre))])
		var reserva := 0
		for p in juego.inventario.a_mano() + _c.deposito.todo():
			if p.tipo_de_caja() in o.acepta():
				reserva += p.cantidad
		filas.append(["Cargador", "%d balas%s" % [o.caben(), "" if Armeria.cargadores_de(articulo).size() < 2 else ", y los hay de %s" % " y ".join(Armeria.cargadores_de(articulo).map(func(c: StringName) -> int: return Armeria.CARGADORES[c].caben).filter(func(n: int) -> bool: return n != o.caben()).map(func(n: int) -> String: return str(n)))]])
		filas.append(["Reserva", "%d balas tuyas de ese calibre" % reserva if reserva > 0 else "No tienes balas de ese calibre"])
	if o.tipo_de_caja() != &"":
		filas.append(["Sirve para", Objeto.BALAS[o.tipo_de_caja()].hace])
		filas.append(["Armas", o.sirve_en(true)])
		if not armas_puestas().is_empty():
			filas.append(["Contigo", "Sirve en lo que llevas: %s" % para_que_arma(o) if para_que_arma(o) != "" else "No sirve en ningún arma que lleves puesta"])
	elif not o.es_cargador() and (d.has("hace_ver") or d.has("hace")):
		filas.append(["Efecto" if d.categoria == &"medicina" else "Sirve para", d.get("hace_ver", d.get("hace"))])
	if d.categoria == &"medicina":
		if d.has("pide"):
			filas.append(["A cambio", d.pide])
		filas.append(["Tarda", "%s s en usarse" % decimal(d.tarda)])
		filas.append(["Trae", "%d usos" % d.max if d.get("usos", false) else "1 uso, y se apilan hasta %d" % d.max if d.max > 1 else "1 uso"])
	if d.get("ranura") == &"cabeza":
		filas.append(["Nocturna", "Compatible con gafas NVG" if articulo in Inventario.CON_MONTURA else "Sin montura para NVG"])
	if d.has("limite"):
		filas.append(["Capacidad", "%d×%d celdas • hasta %s kg" % [d.bolsas.x, d.bolsas.y, decimal(d.limite)]])
	if d.has("vatios"):
		filas.append(["Potencia", "%s W a pleno sol" % decimal(d.vatios)])
	if d.has("wh"):
		filas.append(["Guarda", "%s Wh" % decimal(d.wh)])
	if o.es_cargador():
		filas.append(["Lleva", "%d balas, %s" % [o.caben(), " o ".join(o.acepta().map(func(t: StringName) -> String: return Objeto.BALAS[t].nombre))]])
		filas.append(["Sirve en", o.sirve_en()])
		filas.append(["Contigo", _lo_uso(o)[0]])
	elif o.caben() > 0 and not o.es_arma():
		filas.append(["Munición", "%s • caben %d" % [", ".join(o.acepta().map(func(t: StringName) -> String: return Objeto.BALAS[t].nombre)), o.caben()]])
	if d.has("oye"):
		filas.append(["Detección", "%s: pasos a %d m" % [_grado((d.oye as float) / 90.0), roundi(d.oye)] if d.oye > 0.0 else "nula: no amplifica nada"])
		filas.append(["Ruido", "lo reduce %d %%: %s" % [roundi((d.aisla as float) * 100), _grado(d.aisla)]])
	if d.has("nivel"):
		filas.append(["Protección", "nivel %d: para el %d %%" % [d.nivel, roundi((d.protege as float) * 100)] if d.nivel > 0 else "ninguna"])
	if d.has("bolsas") and d.get("ranura") == &"chaleco":
		filas.append(["Lleva", bolsas_en_palabras(o.dentro)])
	if d.has("material"):
		filas.append(["Material", d.material])
	if d.has("aguanta"):
		filas.append(["Aguanta", "%d puntos de daño" % d.aguanta])
	filas.insert(4, filas.pop_at(filas.size() - 1) if d.has("aguanta") else filas.pop_at(4))
	for f: Array in filas:
		_texto_en(f[0], Vector2(x, y), 26, APAGADO)
		var cabe := marco.end.x - x - 180
		if _ancho(str(f[1]), 23) > cabe:
			var partes := _partir(str(f[1]), cabe, 20)
			for k in mini(partes.size(), 2):
				_texto_en(partes[k], Vector2(x + 150, y - 10 + k * 21), 20, LETRA)
		else:
			_texto_max_izq(str(f[1]), Vector2(x + 150, y), 27, LETRA, cabe)
		y += minf(50.0, 408.0 / (filas.size() - 1))
	boton(&"cerrar_modal", Rect2(marco.position.x + 36, marco.end.y - 112, 280, 82), "VOLVER", false, 28)
	boton(&"pedir", Rect2(marco.end.x - 36 - 480, marco.end.y - 112, 480, 82), "PEDIR • %s" % dolares(cuesta), _c.presupuesto >= cuesta, 29)
	if Campana.con_condicion(articulo):
		for i in 3:
			var k: Array = Campana.CONDICIONES[i]
			boton(StringName("condicion_" + k[0]), Rect2(foto.position.x + i * 122, foto.end.y + 14, 116, 50), k[1], condicion == k[0], 20)
		_texto_en("Durabilidad", Vector2(foto.position.x, foto.end.y + 82), 20, APAGADO)
		_durabilidad(Rect2(foto.position.x + 120, foto.end.y + 79, 240, 7), condicion)


func _devolver() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LISO)
	var m := _margen.x
	var ancho := minf(890.0, (size.x - m * 2 - 28) * 0.5)
	para_devolver = para_devolver.filter(func(o: Objeto) -> bool: return _c.deposito.objetos.has(o))
	deposito(Rect2(size.x - m - ancho, 104, ancho, size.y - 104 - 36), para_devolver)
	var caja := Rect2(m, 104, ancho, size.y - 104 - 36)
	var dentro := Rect2(caja.position + Vector2(16, 80), Vector2(ancho - 40, caja.size.y - 80 - 208))
	var sube := lista(&"devolver", dentro, para_devolver.size() * 132.0)
	var total := 0
	var kilos := 0.0
	for i in para_devolver.size():
		var o: Objeto = para_devolver[i]
		total += Campana.reembolso(o)
		kilos += o.kilos()
		var fila := Rect2(dentro.position.x, dentro.position.y + i * 132 - sube, dentro.size.x, 120)
		if fila.end.y < dentro.position.y or fila.position.y > dentro.end.y:
			continue
		boton(StringName("quitar_%d" % i), fila)
		_recortes[StringName("quitar_%d" % i)] = dentro
		_foto_en(Maquetas.clave(o), Rect2(fila.position + Vector2(14, 10), Vector2(170, 100)))
		_texto_en(o.nombre() + (" ×%d" % o.cantidad if o.cantidad > 1 else ""), fila.position + Vector2(206, 40), 29, LETRA)
		_texto_en("Estado: %d %%" % roundi(o.estado) if not o.caben() > 0 else "Balas: %d" % o.balas, fila.position + Vector2(206, 80), 25, APAGADO)
		_texto_der("+%s" % dolares(Campana.reembolso(o)), Vector2(fila.end.x - 24, fila.get_center().y), 31, LETRA)
	tapar(dentro)
	draw_rect(caja, LINEA, false, 1)
	panel(Rect2(caja.position, Vector2(ancho, 62)), 1.0)
	_texto_en("Artículos seleccionados (%d)" % para_devolver.size(), caja.position + Vector2(24, 32), 30, LETRA)
	if para_devolver.is_empty():
		_texto("Toca en el depósito lo que quieras devolver", dentro.get_center(), 27, APAGADO)
	var pie := Rect2(caja.position.x + 1, caja.end.y - 196, ancho - 2, 72)
	draw_rect(pie, Color(0.13, 0.15, 0.165, 1))
	_texto_en("Peso liberado: %s kg" % _centesimas(kilos), Vector2(pie.position.x + 24, pie.get_center().y), 29, LETRA)
	_texto_der("Reembolso: %s" % dolares(total), Vector2(pie.end.x - 24, pie.get_center().y), 29, VERDE if total > 0 else LETRA)
	if para_devolver.is_empty():
		draw_style_box(_borde(Color(0.13, 0.15, 0.165, 1), LINEA), Rect2(caja.position.x + 24, caja.end.y - 104, ancho - 48, 80))
		_texto("Confirmar", Vector2(caja.get_center().x, caja.end.y - 64), 32, Color(LETRA, 0.35))
	else:
		_boton_desplegar(Rect2(caja.position.x + 24, caja.end.y - 104, ancho - 48, 80), &"confirmar_devolver", "Confirmar")
	cabecera("SUMINISTROS", PESTANAS_SUMINISTROS, &"devolver")


func _historial() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LISO)
	var m := _margen.x
	var dentro := Rect2(m, 112, size.x - m * 2 - 12, size.y - 112 - 36)
	var sube := lista(&"historial", dentro, _c.historial.size() * 72.0)
	for i in _c.historial.size():
		var h: Array = _c.historial[i]
		var fila := Rect2(m, dentro.position.y + i * 72 - sube, dentro.size.x, 64)
		if fila.end.y < dentro.position.y or fila.position.y > dentro.end.y:
			continue
		panel(fila, 1.0)
		_texto_en("Día %d, %02d:%02d" % [h[0] / 1440 + 1, (h[0] / 60) % 24, h[0] % 60], Vector2(m + 24, fila.get_center().y), 25, APAGADO)
		_texto_en(h[1], Vector2(m + 260, fila.get_center().y), 28, LETRA)
		if h[2] != 0:
			_texto_der("%s%s" % ["+" if h[2] > 0 else "−", dolares(absi(h[2]))], Vector2(fila.end.x - 24, fila.get_center().y), 28, VERDE if h[2] > 0 else AMBAR)
	tapar(dentro)
	if _c.historial.is_empty():
		_texto("Aún no hay movimientos", dentro.get_center(), 30, APAGADO)
	cabecera("SUMINISTROS", PESTANAS_SUMINISTROS, &"historial")


# --- Ropa para cada ocasión ---------------------------------------------------------------------------------

var ocasion := &"hoy"
var ropa_vista := &""

func _ocasion_de_hoy() -> StringName:
	return Vestuario.ocasion_de(_c.grados, _c.lluvia, _c.es_noche(), Operaciones.mapa(_c.operacion) == &"selva", Operaciones.mapa(_c.operacion) == &"nieve")


func _tienda_de_ropa() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LISO)
	var m := _margen.x
	var izq := 300.0
	var hoy := _ocasion_de_hoy()
	var filas: Array = [[&"hoy", "Para hoy", "termometro"]] + Vestuario.OCASIONES + [[&"todo", "Toda la ropa", "camisa"]]
	for i in filas.size():
		var caja := Rect2(m, 108 + i * 96, izq, 84)
		boton(StringName("ocasion_" + filas[i][0]), caja, "", ocasion == filas[i][0])
		icono(filas[i][2], Vector2(caja.position.x + 40, caja.get_center().y), 19, NARANJA if ocasion == filas[i][0] else HUESO)
		_texto_max_izq(filas[i][1], Vector2(caja.position.x + 78, caja.get_center().y), 26, LETRA, izq - 92)
	var cual := hoy if ocasion == &"hoy" else (&"" if ocasion == &"todo" else ocasion)
	var ids := Vestuario.de_ocasion(cual)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return (_clave(a) in _c.favoritos) and not (_clave(b) in _c.favoritos))
	retratos.pedir(ids.filter(func(id: StringName) -> bool: return Vestuario.PIEZAS.has(id)).map(func(id: StringName) -> StringName: return StringName("ropa_" + id)), juego.traje())
	var x := m + izq + 24
	var nombre := ""
	for o: Array in Vestuario.OCASIONES:
		if o[0] == cual:
			nombre = (o[1] as String).to_lower()
	_texto_max_izq("Hoy: %d °C, %s%s. Te conviene ropa para %s" % [_c.grados, "lluvia" if _c.lluvia else "sin lluvia", ", de noche" if _c.es_noche() else "", nombre] if ocasion == &"hoy" else ("Ropa para %s" % nombre if cual != &"" else "Toda la ropa que se vende"), Vector2(x, 126), 27, HUESO, size.x - m - x)
	var pie := 112.0 if ropa_vista != &"" and not _ropa().es_mia(ropa_vista) else 0.0
	var dentro := Rect2(x, 156, size.x - m - x - 12, size.y - 156 - 36 - pie)
	var columnas := 4 if dentro.size.x > 1500 else 3
	var w := (dentro.size.x - (columnas - 1) * 16) / columnas
	var h := 330.0
	var sube := lista(&"ropa", dentro, ceilf(ids.size() / float(columnas)) * (h + 16))
	for i in ids.size():
		var id := ids[i]
		var caja := Rect2(x + (i % columnas) * (w + 16), dentro.position.y + (i / columnas) * (h + 16) - sube, w, h)
		if caja.end.y < dentro.position.y or caja.position.y > dentro.end.y:
			continue
		boton(StringName("prenda_" + id), caja, "", ropa_vista == id)
		_recortes[StringName("prenda_" + id)] = dentro
		_foto_ropa(id, Rect2(caja.position + Vector2(20, 16), Vector2(w - 40, h - 146)))
		_estrellas(_clave(id), caja.position + Vector2(32, 32), 14, dentro)
		_texto_max_izq(_nombre_ropa(id), Vector2(caja.position.x + 18, caja.end.y - 104), 26, LETRA, w - 36)
		_texto_max_izq(datos_ropa(id) if not String(id).begins_with("patron_") else "Cambia el dibujo de toda la tela", Vector2(caja.position.x + 18, caja.end.y - 72), 20, APAGADO, w - 36)
		draw_line(Vector2(caja.position.x + 18, caja.end.y - 52), Vector2(caja.end.x - 18, caja.end.y - 52), LINEA, 1)
		if _ropa().es_mia(id):
			_texto_en("Ya es tuya", Vector2(caja.position.x + 18, caja.end.y - 26), 24, VERDE)
		else:
			Iconos.billete(self, Vector2(caja.position.x + 38, caja.end.y - 26), 15)
			_texto_en(dolares(Vestuario.precio(id)), Vector2(caja.position.x + 66, caja.end.y - 26), 26, LETRA if _c.presupuesto >= Vestuario.precio(id) else LED)
	tapar(dentro)
	draw_rect(Rect2(x - 4, 84, dentro.size.x + 16, 70), LISO)
	_texto_max_izq("Hoy: %d °C, %s%s. Te conviene ropa para %s" % [_c.grados, "lluvia" if _c.lluvia else "sin lluvia", ", de noche" if _c.es_noche() else "", nombre] if ocasion == &"hoy" else ("Ropa para %s" % nombre if cual != &"" else "Toda la ropa que se vende"), Vector2(x, 126), 27, HUESO, size.x - m - x)
	if pie > 0.0:
		boton(&"comprar_ropa_vista", Rect2(size.x - m - 720, size.y - 36 - 84, 720, 84), "Comprar y ponerme: %s • %s" % [_nombre_ropa(ropa_vista).to_lower(), dolares(Vestuario.precio(ropa_vista))], true, 26)
	cabecera("SUMINISTROS", PESTANAS_SUMINISTROS, &"ropa")


func _comprar_ropa_vista() -> void:
	var id := ropa_vista
	if not _c.comprar_ropa(id):
		avisar("No alcanza el presupuesto", LED)
		return
	_ropa().poner(id)
	vestir()
	ropa_vista = &""
	juego.sonar(&"recarga", -10.0)
	avisar("%s: ya la llevas puesta" % _nombre_ropa(id), VERDE)
	_c.guardar()


func _operador_en(p: Vector2) -> bool:
	if seccion == &"entrada":
		return not juego.campamento.sentado and absf(p.x - size.x * 0.5) < size.x * 0.17 and p.y > size.y * 0.12
	return (seccion == &"personaje" and sub == &"ropa" and ranura_abierta == &"" and p.x > size.x * 0.34)


func _girar_operador(x: float) -> void:
	juego.campamento.vuelta += x * 0.008


# --- Qué hace cada botón ---------------------------------------------------------------------------------------------------

func _al_tocar_objeto(o: Objeto) -> void:
	if seccion == &"suministros":
		if o in para_devolver:
			para_devolver.erase(o)
		else:
			para_devolver.append(o)
		juego.sonar(&"clic", -14.0, 1.1)
		return
	super(o)


func _empezar_arrastre(va: Vector2) -> void:
	super(va)
	if seccion == &"suministros":
		_moviendo = false


func _volver() -> void:
	_c.guardar()
	match seccion:
		_:
			ir(&"entrada")


## El botón Atrás del teléfono. Devuelve falso si ya no hay a dónde volver.
func atras() -> bool:
	if modal == &"medias":
		return false                     # hay que decidir; Atrás cierra el juego y mañana vuelve a preguntar
	if modal != &"":
		_tocar(&"cerrar_modal")
	elif ranura_abierta != &"" and not _cerrando:
		cerrar_ranura()
	elif limpio:
		_tocar(&"ojo")
	elif cuadro != &"":
		cerrar_cuadro()
	elif aparte != &"":
		_tocar(&"cerrar_aspecto")
	elif pieza != &"":
		_tocar(&"cerrar_pieza")
	elif seccion != &"entrada":
		_volver()
	else:
		return false
	return true


func _ir_a_estante(cual: StringName) -> void:
	ir(&"suministros")
	categoria = cual
	corrido[&"catalogo"] = 0.0


func _tocar(id: StringName) -> void:
	_plan = {}
	juego.sonar(&"clic", -14.0)
	var t := String(id)
	var corte := t.find("_")
	var tipo := t.left(corte) if corte > 0 else t
	var cual := StringName(t.substr(corte + 1))
	if tocar_aspecto(id):
		return
	match id:
		&"volver": _volver()
		&"medias_seguir":
			if not Punto.seguir(juego):
				modal = &""
				avisar("No se pudo abrir lo guardado", LED)
		&"medias_dejar":
			var cual_era: StringName = _medias.get("operacion", &"protector")
			Punto.borrar()
			_medias = {}
			modal = &""
			_c.anotar("%s: abandonada" % Operaciones.LISTA[Operaciones.de_ahora(cual_era)].nombre, 0)
			_c.guardar()
		&"sonido":
			Ajustes.inicio_mudo = not Ajustes.inicio_mudo
			Ajustes.aplicar_sonido()
			Ajustes.guardar()
			avisar("Sonido de inicio apagado" if Ajustes.inicio_mudo else "Sonido de inicio encendido")
		&"entrar_helicoptero", &"entrar_paracaidas", &"entrar_ardilla": _elegir_entrada(cual)
		&"ajustes": juego.panel_ajustes.abrir()
		&"ir_elegir": ir(&"personaje", &"elegir")
		&"fogata": juego.campamento.posar(true, not juego.campamento.sentado)
		&"ir_deposito", &"ir_deposito_peso": ir(&"personaje", &"equipamiento")
		&"reportes": modal = &"informe"
		&"ir_cuaderno": ir(&"cuaderno")
		&"en_escuadra": alternar_va(contacto)
		&"lobo_solitario": alternar_lobo()
		&"cerrar_modal":
			if modal == &"informe":
				_c.guardar()
			modal = &""
		&"zoom_mas", &"zoom_menos":
			var medio := Vector2((size.x - ANCHO_INFORME) * 0.5, size.y * 0.5)
			planeta.acercar(1.6 if id == &"zoom_mas" else 1.0 / 1.6, medio)
		&"reiniciar_mapa": planeta.ir(MapaMundo.de(_c.operacion), planeta.lejos() * MapaMundo.AL_ABRIR)
		&"mision_antes": _paso_de_mision(-1)
		&"mision_luego": _paso_de_mision(1)
		&"ver_terreno": modal = &"terreno"
		&"desplegar":
			_sin_marcar.clear()
			modal = &"salida"
		&"equipar_faltas": _equipar_faltas()
		&"comprar_faltas": _comprar_faltas()
		&"ir_a_comprar":
			_planear()
			match _boton_ir():
				"ABRIR EQUIPO": ir(&"personaje", &"equipamiento")
				"IR A ARMERÍA": _ir_a_estante(&"municion")
				"IR A SUMINISTROS": _ir_a_estante(&"medicina" if _plan.filas.any(func(f: Dictionary) -> bool: return f.clave == &"vendas" and f.pide > 0 and f.marcada) else (&"comida" if _plan.filas.any(func(f: Dictionary) -> bool: return f.clave in [&"agua", &"comida"] and f.pide > 0 and f.marcada) else &"herramientas"))
				_: _ir_a_estante(&"todo")
		&"rellenar": _contar_equipado(Preparativos.new(_c).rellenar())
		&"confirmar": juego.desplegar()
		&"ir_campo":
			_c.operacion = &"practica"
			_sin_marcar.clear()
			modal = &"salida"
		&"lado_deposito", &"lado_tienda":
			lado = cual
			filtro = &"todo"
			elegido = null
		&"cerrar_ranura", &"listo_ranura": cerrar_ranura()
		&"rapido_conviene": equipar_lo_que_conviene()
		&"kit_nieve": equipar_nieve()
		&"kit_imposible": equipar_imposible()
		&"rapido_anterior": equipar_lo_anterior()
		&"faltas_sin":
			modal = &""
			(_paquete.hace as Callable).call()
		&"faltas_comprar": _comprar_y_equipar()
		&"municion": agregar_municion(arma_vista)
		&"auto_equipar":
			_c.auto_equipar = not _c.auto_equipar
			_c.guardar()
		&"siguiente":
			# Sin nada que avisar, sale de una vez
			if _alertas().is_empty() and not Salto.hay_donde(_c.operacion):
				juego.desplegar()
			else:
				modal = &"salida"
		&"orden_chaleco", &"orden_mochila":
			super(id)
		&"guardar_kit": _guardar_kit()
		&"vaciar":
			var quedan := _c.vaciar_equipo()
			vestir()
			elegido = null
			avisar("Todo volvió al depósito" if quedan == 0 else "El depósito está lleno: %d cosa%s se quedan contigo" % [quedan, "" if quedan == 1 else "s"], LETRA if quedan == 0 else LED)
		&"cerrar_abierta":
			abierta = null
			_c.guardar()
		&"sacar_abierta":
			var n := 0
			for o: Objeto in abierta.dentro.objetos.duplicate():
				juego.inventario.pasar(o, _c.deposito)
				n += int(abierta.dentro.objetos.has(o))
			avisar("Todo quedó en el depósito" if n == 0 else SIN_SITIO + " en el depósito para %d cosas" % n, VERDE if n == 0 else LED)
		&"mas_filas", &"mas_filas_abajo":
			if _c.filas_deposito >= Campana.FILAS_TOPE:
				avisar("El depósito ya tiene el máximo: %d filas" % Campana.FILAS_TOPE)
			elif _c.presupuesto < Campana.PRECIO_FILAS:
				avisar("No alcanza el presupuesto: cuestan %s" % dolares(Campana.PRECIO_FILAS), LED)
			elif _otra_vez != [&"filas"]:
				_otra_vez = [&"filas"]
				avisar("Toca otra vez para agregar %d filas por %s" % [Campana.FILAS_POR_COMPRA, dolares(Campana.PRECIO_FILAS)], AMBAR)
			elif _c.comprar_filas():
				_otra_vez = []
				juego.sonar(&"recarga", -10.0)
				avisar("El depósito ahora tiene %d filas" % _c.filas_deposito, VERDE)
				_c.guardar()
		&"ordenar_deposito":
			_c.deposito.ordenar()
			avisar("Depósito ordenado", VERDE)
		&"dormir":
			if not _c.tiene_saco():
				avisar("Para dormir necesitas un saco de dormir: pídelo en SUMINISTROS", AMBAR)
				return
			empezar("Durmiendo", 1.6, func() -> void:
				_c.dormir()
				_c.guardar()
				juego.clima.grados = _c.grados
				juego.poner_hora(_c.hora())
				avisar("Son las %s del día %d" % [_c.texto_hora(), _c.dia()], VERDE))
		&"comer": _usar_de([&"racion", &"barrita"])
		&"beber": _usar_de([&"botella", &"agua"])
		&"tratar":
			if juego.vida.sangra.values().has(Supervivencia.Sangra.GRAVE):
				_usar_de([&"torniquete", &"gasa", &"botiquin", &"primeros_auxilios", &"kit_medico"])
			elif juego.vida.salud > 88.0:
				_usar_de([&"venda", &"botiquin", &"primeros_auxilios", &"kit_medico"])
			else:
				_usar_de([&"botiquin", &"primeros_auxilios", &"kit_medico", &"venda"])
		&"contacto_favorito":
			if contacto in _c.favoritos:
				_c.favoritos.erase(contacto)
			else:
				_c.favoritos.append(contacto)
		&"curar": _curar()
		&"surtir_medicina", &"surtir_equipo", &"surtir_municion":
			ir(&"suministros")
			categoria = cual
		&"ver_oferta":
			ir(&"suministros")
			categoria = &"todo"
			articulo = _c.oferta()
			modal = &"ficha"
		&"alijo":
			if _c.presupuesto < _vale_alijo():
				avisar("No alcanza el presupuesto", LED)
			else:
				_c.presupuesto -= _vale_alijo()
				_c.alijo = true
				_c.anotar("Alijo al valle", -_vale_alijo())
				_c.guardar()
		&"mezclar_uno": _mezclar([cargando] as Array[Objeto])
		&"mezclar_todos":
			var suyos: Array[Objeto] = []
			for o in _cargadores():
				if not _c.deposito.objetos.has(o) and o.caben() > 0:
					suyos.append(o)
			_mezclar(suyos)
		&"mezcla_menos", &"mezcla_mas":
			_c.elegidos[&"proporcion"] = clampi((_c.elegidos.get(&"proporcion", 4) as int) + (1 if id == &"mezcla_mas" else -1), 1, 9)
			_c.guardar()
		&"limpiar": _limpiar()
		&"cambiar_pila": _usar_de([&"pila"])
		&"cambiar_placas":
			ir(&"personaje")
			abrir_ranura(&"armadura")
		&"buscar":
			_busca.release_focus()
		&"ordenar_tienda":
			orden_tienda = (orden_tienda + 1) % 3
			corrido[&"vitrina"] = 0.0
		&"pedir_vitrina", &"pedir_y_poner":
			_pedir_vitrina(id == &"pedir_y_poner")
		&"pedir":
			if _c.comprar(articulo, condicion):
				juego.sonar(&"recarga", -10.0)
				avisar("%s: ya está en el depósito" % Objeto.CATALOGO[articulo].nombre, VERDE)
				_c.guardar()
			else:
				avisar("No alcanza el presupuesto" if _c.presupuesto < _c.precio_de(articulo, condicion) else SIN_SITIO + " en el depósito", LED)
		&"confirmar_devolver":
			var lista_o: Array[Objeto] = []
			lista_o.assign(para_devolver)
			var llenos := lista_o.filter(func(o: Objeto) -> bool: return not o.vacio())
			if not llenos.is_empty() and _otra_vez != [&"devolver", para_devolver.duplicate()]:
				_otra_vez = [&"devolver", para_devolver.duplicate()]
				avisar("%s lleva %d cosas adentro: confirma otra vez para devolverlo con todo" % [llenos[0].nombre(), llenos[0].dentro.objetos.size()], LED)
				return
			_otra_vez = []
			avisar("Reembolso: +%s" % dolares(_c.devolver(lista_o)), VERDE)
			para_devolver.clear()
			_c.guardar()
		&"terreno":
			var todos: Array = Vestuario.TERRENOS.map(func(t: Array) -> StringName: return t[0])
			terreno = todos[(todos.find(terreno) + 1) % todos.size()]
		&"ojo":
			limpio = not limpio
			if not limpio:
				luz_prueba = 0
				juego.poner_hora(_c.hora())
		&"cerrar_cuadro", &"cerrar_cuadro_2": cerrar_cuadro()
		&"comprar_probado": comprar_probado()
		&"ver_todo":
			ver_todo = not ver_todo
			corrido[&"rapida"] = 0.0
			corrido[&"ropero"] = 0.0
			corrido[&"mis_armas"] = 0.0
			if cuadro != &"":
				retratos.pedir(opciones().filter(func(x: StringName) -> bool: return Vestuario.PIEZAS.has(x)).map(func(x: StringName) -> StringName: return StringName("ropa_" + x)), juego.traje())
		&"cerrar_pieza":
			pieza = &""
			elegida = &""
			juego.campamento.mostrar_arma(arma_vista)
		&"comprar_opcion": comprar_opcion()
		&"comprar_arma":
			ir(&"suministros")
			categoria = arma_vista.seccion() if arma_vista != null else &"todo"
		&"taller_modo":
			arma_vista.auto = not arma_vista.auto
			_c.guardar()
		&"taller_llevar":
			if puesta_en_mi(arma_vista):
				var cual_r := ranura_de(arma_vista)
				ir(&"personaje")
				abrir_ranura(cual_r)
			elif equipar(arma_vista):
				avisar("%s: la llevas puesta" % arma_vista.nombre(), VERDE)
				juego.campamento.mostrar_arma(arma_vista)
		&"comprar_ropa_vista": _comprar_ropa_vista()
		&"cargador_llenar", &"cargador_vaciar", &"cargador_sacar":
			super(id)
		_:
			match tipo:
				"marcar":
					if _sin_marcar.has(cual):
						_sin_marcar.erase(cual)
					else:
						_sin_marcar[cual] = true
				"ir":
					ir(cual)
				"sub":
					ir(seccion, cual)
				"ranura", "saltar":
					var arma_r: Objeto = juego.inventario.cargado({&"primaria": &"rifle", &"trasera": &"larga", &"pistola": &"pistola"}[cual]) if tipo == "ranura" and cual in [&"primaria", &"trasera", &"pistola"] else null
					if arma_r != null:
						# El arma que llevas se personaliza al tocarla
						arma_vista = arma_r
						ir(&"armero")
						ver_arma(arma_r)
					else:
						abrir_ranura(cual)
				"cuadro":
					abrir_cuadro(cual)
				"vestir":
					tocar_ropa(cual)
				"miarma":
					ver_arma(mis_armas()[int(String(cual))])
				"pieza":
					tocar_pieza(cual)
				"opcion":
					tocar_opcion(cual)
				"ocasion":
					ocasion = cual
					ropa_vista = &""
					corrido[&"ropa"] = 0.0
				"prenda":
					ropa_vista = &"" if ropa_vista == cual else cual
				"estante":
					estante = cual
					corrido[&"rapida"] = 0.0
				"tengo", "conviene", "venta":
					_tocar_tarjeta(tipo, cual)
				"riel":
					saltar_a(cual)
				"rapido":
					elegir_rapido(int(String(cual)))
				"filtro":
					filtro = cual
					corrido[&"deposito"] = 0.0
				"hacer":
					hacer(cual)
				"bala":
					super(id)
				"cargar":
					agregar_municion(null if contenedores_de(cual)[0].objetos.is_empty() else contenedores_de(cual)[0].objetos[0])
				"cambia":
					_cambiar_por(cual)
				"cargador":
					cargando = _cargadores()[int(String(cual))]
					tarea = {}
				"kit":
					_equipar(int(String(cual)))
				"borrar":
					_c.kits.remove_at(int(String(cual)))
				"contacto":
					contacto = cual
				"va":
					alternar_va(cual)
				"elige":
					_c.elegir_personaje(cual)
					vestir()
					_c.guardar()
					avisar("Ahora juegas como %s" % ("francotirador" if cual == &"francotirador" else (Escuadra.NOMBRE[cual] as String).to_lower()), VERDE)
				"dificultad":
					_c.dificultad = int(String(cual))
					_c.guardar()
				"operacion":
					elegir_mision(cual)
				"sector":
					_c.operacion = Operaciones.PRIMERA[cual]
					planeta.ir(MapaMundo.de(_c.operacion), planeta.lejos() * MapaMundo.AL_ABRIR)
				"mapa":
					if Operaciones.mapa(_c.operacion) != cual:
						_c.operacion = PRIMERO[cual]
				"cat":
					categoria_mision = cual
				"cobrar":
					if Misiones.cobrar(cual, _c):
						_c.guardar()
						avisar("Cobraste %s" % dolares(Misiones.LISTA[cual][5]), VERDE)
				"lugar":
					_c.operacion = Misiones.LISTA[cual][6]
					ir(&"operaciones")
					avisar("Se hace en %s" % Operaciones.LISTA[_c.operacion].nombre)
				"condicion":
					condicion = cual
				"vitrina":
					if cual in _c.vitrina:
						_c.vitrina.erase(cual)
					else:
						_c.vitrina.append(cual)
					_c.guardar()
				"categoria":
					# Tocar otra vez un grupo abierto lo cierra
					categoria = &"todo" if cual == categoria and String(cual).begins_with("g_") else cual
					_busca.text = ""
					corrido[&"catalogo"] = 0.0
				"vitrina":
					en_vitrina = cual
				"articulo":
					articulo = cual
					modal = &"ficha"
					_busca.release_focus()
				"favorito":
					if cual in _c.favoritos:
						_c.favoritos.erase(cual)
					else:
						_c.favoritos.append(cual)
				"quitar":
					para_devolver.remove_at(int(String(cual)))
				"luz":
					luz_prueba = int(String(cual))
					juego.poner_hora(LUZ_PRUEBA[luz_prueba][1] if luz_prueba > 0 else _c.hora())
	if modal == &"ficha" or seccion != &"suministros" or sub != &"comprar":
		_busca.visible = false


## Primero lo que está puesto en cada arma, luego los sueltos del rifle, la pistola y el fusil.
## Una trazadora por cada tantas perforantes en cada uno; si faltan, lo completa con lo que haya y lo dice.
func _mezclar(cuales: Array[Objeto]) -> void:
	var cada: int = _c.elegidos.get(&"proporcion", 4)
	var suma := {"trazadoras": 0, "perforantes": 0, "comunes": 0, "vacias": 0}
	var sin: Array[String] = []
	for o in cuales:
		if o == null or o.caben() == 0:
			continue
		var r := Dotacion.mezclar(juego.inventario, o, cada)
		for k: String in suma:
			suma[k] += r[k]
		for s: String in r.sin:
			if not s in sin:
				sin.append(s)
	juego.sonar(&"cartucho", -8.0, 1.0)
	_c.guardar()
	var puso: Array[String] = []
	for k: String in ["trazadoras", "perforantes", "comunes"]:
		if suma[k] > 0:
			puso.append("%d %s" % [suma[k], k.trim_suffix("s") if suma[k] == 1 else k])
	var texto := "Listo: %s" % ", ".join(puso) if not puso.is_empty() else "No hay balas sueltas para eso"
	if not sin.is_empty():
		texto += " • No hay %s: lo completé con lo que había" % " ni ".join(sin) if not puso.is_empty() else ""
	if suma.vacias > 0 and not puso.is_empty():
		texto += " • Quedaron %d sin llenar" % suma.vacias
	avisar(texto, VERDE if sin.is_empty() and suma.vacias == 0 else AMBAR)


func _cargadores() -> Array[Objeto]:
	var inv := juego.inventario
	var todos: Array[Objeto] = []
	for arma: StringName in [&"rifle", &"larga", &"pistola"]:
		if inv.cargado(arma) != null:
			todos.append(inv.cargado(arma))
	# Primero los que entran en lo que llevas puesto
	var otros: Array[Objeto] = []
	for o in inv.a_mano():
		if o.es_cargador():
			if todos.slice(0, 3).any(func(a: Objeto) -> bool: return a.es_arma() and o.entra_en(a.id)):
				todos.append(o)
			else:
				otros.append(o)
	todos.append_array(otros)
	return todos


func _curar() -> void:
	var precio := _precio_cura()
	if precio == 0:
		avisar("Estás bien: no hace falta")
	elif _c.presupuesto < precio:
		avisar("No alcanza el presupuesto", LED)
	else:
		_c.presupuesto -= precio
		juego.vida.salud = 100.0
		juego.vida.sangra.clear()
		juego.vida.sucia = 0.0
		juego.vida.torcedura = 0.0
		_c.pasar(60)
		_c.anotar("Curación completa", -precio)
		_c.confianza[&"medico"] = mini(5, _c.confianza.get(&"medico", 0) + 1)
		_c.guardar()
		avisar("Curado", VERDE)
