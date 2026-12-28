class_name BaseMotor
extends PantallaMochila
## Lo que comparten las pantallas de la base: botones que se declaran al dibujarlos, listas que se desplazan,
## y las mismas cuadrículas de la mochila junto al depósito.

const ROJO := Color("7c2420")
const LISO := Color("15191c")
const FILTROS: Array = [[&"todo", "Todo", "cuadros"], [&"armas", "Armas", "rifle"], [&"cargadores", "Cargadores", "cargador"], [&"municion", "Munición", "balas"], [&"equipo", "Equipo", "chaleco"],
	[&"medicina", "Medicina", "maletin"], [&"comida", "Provisiones", "botella"], [&"herramientas", "Herramientas", "herramientas"]]
const SOSTENER := 0.16               ## segundos con el dedo quieto para levantar algo de una lista

var corrido := {}                    ## lista -> píxeles que se bajó
var _areas: Array = []               ## [lista, recuadro, alto del contenido]
var _bajo := &""                     ## botón bajo el dedo
var _lista := &""                    ## lista que se está moviendo
var _apretado := 0.0
var _girando_operador := false
var _vista := {}                     ## Objeto -> celda, con el depósito filtrado
var _firma := ""


func _ready() -> void:
	_preparar()
	_estudio.free()
	_operador.free()
	_fotos.free()
	_fotos = juego.pantalla_mochila._fotos


# --- Piezas de dibujo ------------------------------------------------------------

func boton(id: StringName, caja: Rect2, texto := "", activo := false, tam := 26, fondo := Color(0.115, 0.135, 0.15, 0.94)) -> void:
	_botones[id] = caja
	draw_style_box(_borde(Color(0.30, 0.17, 0.09, 0.96) if activo else fondo, NARANJA if activo else LINEA, 2), caja)
	if _bajo == id:
		draw_rect(caja, Color(1, 1, 1, 0.07))
	if texto != "":
		_texto_max(texto, caja.get_center(), tam, LETRA, caja.size.x - 16)


func panel(caja: Rect2, luz := 0.92) -> void:
	draw_style_box(_borde(Color(0.075, 0.09, 0.105, luz), LINEA, 1, 4), caja)


func velo(cuanto: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.065, 0.075, cuanto))


func icono(cual: String, c: Vector2, t: float, color := HUESO) -> void:
	Callable(Iconos, cual).call(self, c, t, color)


## Título, pestañas, presupuesto y volver. Devuelve dónde empieza el contenido.
func cabecera(titulo: String, pestanas: Array = [], activa := &"") -> float:
	draw_rect(Rect2(0, 0, size.x, 84), Color(0.05, 0.06, 0.07, 0.90))
	draw_line(Vector2(0, 84), Vector2(size.x, 84), LINEA, 1)
	var x := _margen.x
	_texto_en(titulo, Vector2(x, 43), 38, LETRA)
	x += _ancho(titulo, 38) + 48
	for p: Array in pestanas:
		var ancho := _ancho(p[1], 28) + 52
		var caja := Rect2(x, 14, ancho, 58)
		_botones[StringName("sub_" + p[0])] = caja
		if p[0] == activa:
			draw_rect(caja, Color(0.30, 0.17, 0.09, 0.9))
			draw_rect(Rect2(caja.position + Vector2(0, 55), Vector2(ancho, 3)), NARANJA)
		_texto(p[1], caja.get_center(), 28, NARANJA if p[0] == activa else APAGADO)
		x += ancho + 10
	boton(&"volver", Rect2(size.x - _margen.x - 150, 14, 150, 56))
	Iconos.atras(self, (_botones[&"volver"] as Rect2).get_center(), 17, LETRA)
	_dinero(Vector2(size.x - _margen.x - 174, 43))
	return 84.0


## El presupuesto, terminando en `p`.
func _dinero(p: Vector2, tam := 28) -> void:
	var texto := miles(Principal.campana.presupuesto)
	_texto_der(texto, p, tam, LETRA)
	Iconos.billete(self, p - Vector2(_ancho(texto, tam) + 30, 0), tam * 0.62)


## Recorta una lista a su recuadro: devuelve cuánto hay que subir el contenido.
func lista(id: StringName, caja: Rect2, alto: float) -> float:
	_areas.append([id, caja, alto])
	var tope := maxf(0.0, alto - caja.size.y)
	corrido[id] = clampf(corrido.get(id, 0.0), 0.0, tope)
	if tope > 0.0:
		var riel := Rect2(caja.end.x + 3, caja.position.y, 4, caja.size.y)
		draw_rect(riel, Color(1, 1, 1, 0.07))
		draw_rect(Rect2(riel.position + Vector2(0, riel.size.y * corrido[id] / alto), Vector2(4, riel.size.y * caja.size.y / alto)), Color(HUESO, 0.5))
	return corrido[id]


func parrafo(texto: String, p: Vector2, ancho: float, tam := 23, color := APAGADO, salto := 1.32) -> float:
	var y := p.y
	for fila in _partir(texto, ancho, tam):
		_texto_en(fila, Vector2(p.x, y), tam, color)
		y += tam * salto
	return y


# --- Depósito ---------------------------------------------------------------------

static func _del_filtro(o: Objeto, cual: StringName) -> bool:
	match cual:
		&"armas": return o.es_arma()
		&"cargadores": return o.es_cargador()
		&"municion": return o.tipo_de_caja() != &""
		&"equipo": return o.categoria() in [&"chaleco", &"mochila"] or o.seccion() == &"telemetros"
		&"medicina": return o.categoria() == &"medicina"
		&"comida": return o.categoria() == &"comida"
		&"herramientas": return o.categoria() == &"tactico" and o.seccion() != &"telemetros"
	return true


## Con filtro, las cosas se ven juntas y en orden, sin moverlas de su sitio.
func _filtrar() -> void:
	var c := Principal.campana.deposito
	var firma := "%s %d" % [filtro, c.objetos.size()]
	for o in c.objetos:
		firma += "%d.%d.%d " % [o.celda.x + o.celda.y * 8, o.medida().x, o.medida().y]
	if firma == _firma:
		return
	_firma = firma
	_vista.clear()
	if filtro == &"todo":
		return
	var ocupadas := {}
	for o in c.objetos:
		if not _del_filtro(o, filtro):
			continue
		var m := o.medida()
		var puesto := false
		for y in 50:
			for x in 9 - m.x:
				var libre := true
				for dy in m.y:
					for dx in m.x:
						libre = libre and not ocupadas.has(Vector2i(x + dx, y + dy))
				if libre:
					for dy in m.y:
						for dx in m.x:
							ocupadas[Vector2i(x + dx, y + dy)] = true
					_vista[o] = Vector2i(x, y)
					puesto = true
					break
			if puesto:
				break


func _celda_vista(o: Objeto) -> Vector2i:
	return o.celda if filtro == &"todo" else _vista.get(o, Vector2i(-1, -1))


## El depósito con su riel de filtros. `marcados`: cosas con visto bueno (para devolver).
func deposito(caja: Rect2, marcados: Array = []) -> void:
	var c := Principal.campana.deposito
	_filtrar()
	var riel := 98.0
	var dentro := Rect2(caja.position + Vector2(8, 66), Vector2(caja.size.x - riel - 18, caja.size.y - 74))
	_celda = dentro.size.x / 8.0
	var filas := 0
	for o in c.objetos:
		if filtro == &"todo" or _vista.has(o):
			filas = maxi(filas, _celda_vista(o).y + o.medida().y)
	filas = mini(c.alto, maxi(filas + 3, ceili(dentro.size.y / _celda)))
	var sube := lista(&"deposito", dentro, filas * _celda)
	var esquina := dentro.position - Vector2(0, sube)
	_zonas.append([c, esquina, _celda, dentro])
	for y in range(int(sube / _celda), mini(filas, ceili((sube + dentro.size.y) / _celda))):
		for x in 8:
			var hueco := Rect2(esquina + Vector2(x, y) * _celda, Vector2.ONE * _celda).intersection(dentro)
			draw_rect(hueco, Color(0.06, 0.072, 0.082, 0.96))
			draw_rect(hueco, Color(LINEA, 0.16), false, 1)
	for o in c.objetos:
		if (filtro != &"todo" and not _vista.has(o)) or (o == _agarrado and _moviendo):
			continue
		var suyo := Rect2(esquina + Vector2(_celda_vista(o)) * _celda, Vector2(o.medida()) * _celda).grow(-1)
		if suyo.end.y < dentro.position.y + 4 or suyo.position.y > dentro.end.y - 4:
			continue
		_dibujar_objeto(o, suyo)
		if o in marcados:
			draw_rect(suyo, Color(NARANJA, 0.20))
			draw_rect(suyo, NARANJA, false, 3)
	tapar(dentro)
	draw_rect(caja, LINEA, false, 1)
	_texto_en("Depósito", caja.position + Vector2(20, 34), 30, LETRA)
	_texto_en("%d filas" % c.alto, caja.position + Vector2(36 + _ancho("Depósito", 30), 34), 26, APAGADO)
	boton(&"ordenar_deposito", Rect2(caja.position + Vector2(caja.size.x - 98 - 162, 8), Vector2(150, 46)), "Ordenar", false, 24)
	var paso := (caja.size.y - 8) / FILTROS.size()
	for i in FILTROS.size():
		var f: Array = FILTROS[i]
		var b := Rect2(caja.end.x - riel, caja.position.y + 4 + i * paso, riel - 4, paso - 4)
		_botones[StringName("filtro_" + f[0])] = b
		var activo: bool = filtro == f[0]
		if activo:
			draw_style_box(_borde(Color(0.30, 0.14, 0.07, 1), NARANJA, 2), b)
		icono(f[2], b.get_center() - Vector2(0, 14), 22, NARANJA if activo else HUESO)
		_texto_max(f[1], b.get_center() + Vector2(0, 28), 19, NARANJA if activo else APAGADO, riel - 10)


## Lo que asoma de una lista por arriba y por abajo se cubre con el fondo liso. Los títulos se dibujan después.
func tapar(dentro: Rect2) -> void:
	draw_rect(Rect2(dentro.position - Vector2(6, 330), Vector2(dentro.size.x + 12, 330)), LISO)
	draw_rect(Rect2(dentro.position.x - 6, dentro.end.y, dentro.size.x + 12, 330), LISO)


# --- Dedos ----------------------------------------------------------------------------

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
		if _girando_operador:
			_girar_operador(evento.relative.x)
		elif _lista != &"":
			corrido[_lista] = corrido.get(_lista, 0.0) - evento.relative.y
		elif not _moviendo and _donde.distance_to(_inicio) > 14.0:
			_empezar_arrastre(evento.position - _inicio)
	else:
		return
	get_viewport().set_input_as_handled()


func _bajar(p: Vector2) -> void:
	_inicio = p
	_donde = p
	_apretado = 0.0
	_moviendo = false
	_girando_operador = false
	_agarrado = null
	_lista = &""
	_bajo = &""
	var ids := _botones.keys()
	for i in range(ids.size() - 1, -1, -1):
		if (_botones[ids[i]] as Rect2).grow(3).has_point(p) and _en_su_lista(ids[i], p):
			_bajo = ids[i]
			return
	var sitio := _celda_en(p)
	if not sitio.is_empty():
		var o := _objeto_en(sitio)
		if o != null:
			_agarrado = o
			var suya: Vector2i = o.celda if (sitio[0] as Contenedor) != Principal.campana.deposito else _celda_vista(o)
			_agarre = p - (sitio[2] as Vector2) - Vector2(suya) * _celda
			if (sitio[0] as Contenedor).ranura != &"":
				_agarre = Vector2(o.medida()) * _celda * 0.5


## Los botones de una lista solo cuentan donde la lista se ve.
func _en_su_lista(id: StringName, p: Vector2) -> bool:
	return not _recortes.has(id) or (_recortes[id] as Rect2).has_point(p)


var _recortes := {}


func _objeto_en(sitio: Array) -> Objeto:
	var c: Contenedor = sitio[0]
	if c.ranura != &"":
		return null if c.objetos.is_empty() else c.objetos[0]
	if c != Principal.campana.deposito or filtro == &"todo":
		return c.en(sitio[1])
	for o: Objeto in _vista:
		if Rect2i(_vista[o], o.medida()).has_point(sitio[1]):
			return o
	return null


## Quieto un momento y luego arrastrar levanta la cosa. Un tirón hacia arriba o abajo mueve la lista.
func _empezar_arrastre(va: Vector2) -> void:
	var de := &""
	for a: Array in _areas:
		if (a[1] as Rect2).has_point(_inicio) and (a[2] as float) > (a[1] as Rect2).size.y:
			de = a[0]
	if _agarrado != null and (de == &"" or _apretado > SOSTENER or absf(va.x) > absf(va.y) * 1.2):
		_moviendo = true
		elegido = _agarrado
	elif de != &"":
		_lista = de
		_agarrado = null
		_bajo = &""
	elif _bajo == &"" and _operador_en(_inicio):
		_girando_operador = true


func _operador_en(_p: Vector2) -> bool:
	return false


func _girar_operador(_x: float) -> void:
	pass


func _soltar(p: Vector2) -> void:
	_donde = p
	if _moviendo and _agarrado != null:
		_dejar_en(p)
	elif _bajo != &"":
		var id := _bajo
		_bajo = &""
		if _botones.has(id) and (_botones[id] as Rect2).grow(12).has_point(p):
			_tocar(id)
	elif _lista != &"" or _girando_operador:
		pass
	elif _agarrado != null:
		_al_tocar_objeto(_agarrado)
	elif elegido != null and p.distance_to(_inicio) < 20.0:
		var sitio := _celda_en(p)
		if not sitio.is_empty() and not _es_vista(sitio[0]):
			mover(elegido, sitio[0], sitio[1], sitio[1])
	_agarrado = null
	_moviendo = false
	_girando_operador = false
	_lista = &""
	_bajo = &""


func _al_tocar_objeto(o: Objeto) -> void:
	elegido = null if elegido == o else o
	juego.sonar(&"clic", -14.0, 1.1)


## El depósito filtrado no tiene huecos de verdad: lo que cae ahí busca sitio solo.
func _es_vista(c: Contenedor) -> bool:
	return c == Principal.campana.deposito and filtro != &"todo"


func _dejar_en(p: Vector2) -> void:
	var directo := _celda_en(p)
	if directo.is_empty():
		avisar("Suéltalo sobre una cuadrícula")
		return
	if (directo[0] as Contenedor).ranura != &"":
		mover(_agarrado, directo[0], Vector2i.ZERO, Vector2i.ZERO)
		return
	if _es_vista(directo[0]):
		var bajo := _objeto_en(directo)
		if bajo != null and bajo != _agarrado:
			mover(_agarrado, directo[0], bajo.celda, bajo.celda)
		else:
			al_deposito(_agarrado)
		return
	var sitio := _celda_en(p - _agarre + Vector2.ONE * _celda * 0.5)
	if sitio.is_empty() or sitio[0] != directo[0]:
		sitio = directo
	mover(_agarrado, sitio[0], sitio[1], directo[1])


func al_deposito(o: Objeto) -> bool:
	var c := juego.inventario.contenedor_de(o)
	var d := Principal.campana.deposito
	if c == d:
		return true
	if c == juego.inventario.arnes:
		avisar("El rifle se cambia por otro, no se quita", AMBAR)
		return false
	if not d.guardar(o):
		avisar(SIN_SITIO + " en el depósito", LED)
		return false
	c.quitar(o)
	if c.ranura != &"" and c.ranura != &"placa":
		vestir()
	return true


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


func _ubicar() -> void:
	pass


func _centro_libre() -> Rect2:
	return Rect2(Vector2(size.x * 0.5 - 400, 100), Vector2(800, size.y - 120))


func vestir() -> void:
	juego.vestir()
	juego.campamento.vestir()


## Una cuadrícula fija, sin lista.
func rejilla(c: Contenedor, esquina: Vector2) -> void:
	_zonas.append([c, esquina, _celda, Rect2(esquina, Vector2(c.ancho, c.alto) * _celda)])
	_dibujar_contenedor(c, esquina)


## Una ranura del equipo: lo que hay puesto, o la sombra de lo que iría.
func ranura(c: Contenedor, caja: Rect2, titulo: String, sombra: StringName, pie := 0.0) -> void:
	_zonas.append([c, caja.position, 1.0, caja])
	var o: Objeto = null if c.objetos.is_empty() else c.objetos[0]
	var suyo := o != null and o == elegido
	draw_style_box(_borde(Color(0.24, 0.15, 0.09, 0.95) if suyo else Color(0.10, 0.12, 0.135, 0.94), NARANJA if suyo else LINEA, 2 if suyo else 1), caja)
	_foto_en(o.id if o != null else sombra, Rect2(caja.position, caja.size - Vector2(0, pie)).grow(-14), 1.0 if o != null and not (o == _agarrado and _moviendo) else 0.13)
	_texto_der(titulo, caja.position + Vector2(caja.size.x - 12, 20), 23, LETRA if o != null else APAGADO)
	if o != null and o.dato("protege") != null:
		var color := VERDE if o.estado > 60.0 else (AMBAR if o.estado > 0.0 else LED)
		_texto_der("%d %%" % ceili(o.estado) if o.estado > 0.0 else "ROTA", caja.end - Vector2(10, 18 + pie), 22, color, true)
	elif o != null and o.caben() > 0:
		_texto_der("%d/%d" % [o.balas, o.caben()], caja.end - Vector2(10, 18), 24, LED if o.balas == 0 else LETRA, true)
	elif o == null:
		_texto_en("Vacía", caja.position + Vector2(12, caja.size.y - 18 - pie), 20, APAGADO)


func _foto_en(id: StringName, caja: Rect2, luz := 1.0) -> void:
	var region := _fotos.region_de(id)
	var factor := minf(caja.size.x / region.size.x, caja.size.y / region.size.y)
	draw_texture_rect_region(_fotos.get_texture(), Rect2(caja.get_center() - region.size * factor * 0.5, region.size * factor), region, Color(1, 1, 1, luz))
