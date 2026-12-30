class_name PanelAjustes
extends Lienzo
## CONFIGURACIÓN: un panel oscuro encima de lo que haya, la base o la partida detenida, sin cambiar de escena.
## Categorías a la izquierda, modos arriba, y cada ajuste en su fila.

signal cerrado

const ORO := Color("e0912f")
const FILO := Color(0.66, 0.70, 0.74, 0.30)
const FONDO := Color(0.085, 0.095, 0.108, 0.80)

var juego: Principal
var categoria := &"sensibilidad"
var pestana := &"favoritos"
var _filas: Array = []            ## las que se ven: [fila, caja]
var _zonas := {}                  ## id -> Rect2
var _dedo := -1
var _toco := &""
var _corriendo := false
var _inicio := Vector2.ZERO
var _corrido := 0.0
var _impulso := 0.0
var _abierta := &""               ## la lista desplegada
var _ayuda := &""
var _aviso := ""
var _aviso_queda := 0.0
var _busca := LineEdit.new()
var _aparece := 0.0
var _prueba := AudioStreamPlayer.new()
var _antes := {}                  ## para saber si algo cambió
var u := 1.0


func _ready() -> void:
	_preparar()
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	_prueba.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_prueba)
	_busca.placeholder_text = "Buscar por palabra clave..."
	_busca.add_theme_font_size_override("font_size", 27)
	_busca.add_theme_color_override("font_placeholder_color", Color(APAGADO, 0.75))
	for estado: String in ["normal", "focus"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = 6
		_busca.add_theme_stylebox_override(estado, e)
	_busca.text_changed.connect(func(_t: String) -> void:
		_corrido = 0.0
		_abierta = &"")
	_busca.text_submitted.connect(func(_t: String) -> void: _busca.release_focus())
	add_child(_busca)


func abrir(cual := &"sensibilidad") -> void:
	categoria = cual
	pestana = {&"practica": &"campo"}.get(Principal.campana.operacion, &"campana") if not Principal.en_base else &"campana"
	_corrido = 0.0
	_abierta = &""
	_ayuda = &""
	_aviso_queda = 0.0
	_busca.text = ""
	_dedo = -1
	_aparece = 0.0
	visible = true
	# Detrás queda solo el campamento, a oscuras
	if juego.base != null:
		juego.base.visible = false
	_ubicar()


func cerrar() -> void:
	_busca.release_focus()
	visible = false
	if juego.base != null:
		juego.base.visible = true
	_prueba.stop()
	Ajustes.guardar()
	cerrado.emit()


## El botón Atrás del teléfono: cierra lo desplegado, o el panel.
func atras() -> void:
	if _abierta != &"" or _ayuda != &"":
		_abierta = &""
		_ayuda = &""
	else:
		cerrar()


func avisar(texto: String) -> void:
	_aviso = texto
	_aviso_queda = 2.2


func _process(delta: float) -> void:
	if not visible:
		return
	_aparece = minf(1.0, _aparece + delta * 7.0)
	_aviso_queda -= delta
	if not _corriendo and absf(_impulso) > 4.0:
		_corrido += _impulso * delta
		_impulso *= exp(-4.5 * delta)
	_ubicar()
	queue_redraw()


# --- Qué filas van y dónde --------------------------------------------------------------

func _donde() -> StringName:
	return pestana if pestana in [&"campo", &"operaciones"] else &"campana"


func filas() -> Array:
	var texto := _llano(_busca.text.strip_edges())
	if texto != "":
		return Ajustes.FILAS.filter(func(f: Array) -> bool:
			var todo := _llano("%s %s %s" % [f[2], f[5], Ajustes.CATEGORIAS.filter(func(c: Array) -> bool: return c[0] == f[1])[0][1]])
			return Array(texto.split(" ", false)).all(func(p: String) -> bool: return todo.contains(p)))
	var de := Ajustes.FILAS.filter(func(f: Array) -> bool:
		match categoria:
			&"favoritos":
				return f[0] in Ajustes.favoritos
			&"basico":
				return f[0] in Ajustes.BASICO
		return f[1] == categoria)
	if pestana == &"favoritos" and categoria != &"favoritos":
		de = de.filter(func(f: Array) -> bool: return f[0] in Ajustes.favoritos)
	return de


static func _llano(t: String) -> String:
	t = t.to_lower()
	for par: Array in [["á", "a"], ["é", "e"], ["í", "i"], ["ó", "o"], ["ú", "u"], ["ª", ""], [".", ""]]:
		t = t.replace(par[0], par[1])
	return t


func _ubicar() -> void:
	u = minf(size.y / 756.0, size.x / 1230.0)   # en una tableta cuadrada manda el ancho
	_zonas.clear()
	_filas.clear()
	var m := _margen.x - 10.0
	var der := size.x - m
	_zonas[&"volver"] = Rect2(m, 22 * u, 34 * u, 34 * u)
	_zonas[&"cerrar"] = Rect2(der - 34 * u, 22 * u, 34 * u, 34 * u)
	_zonas[&"audifonos"] = Rect2(der - 85 * u, 22 * u, 34 * u, 34 * u)
	_zonas[&"ayuda_buscar"] = Rect2(der - 134 * u, 22 * u, 34 * u, 34 * u)
	_busca.position = Vector2(der - 402 * u, 24 * u)
	_busca.size = Vector2(262 * u, 30 * u)
	for i in Ajustes.CATEGORIAS.size():
		_zonas[StringName("cat_" + Ajustes.CATEGORIAS[i][0])] = Rect2(m, (94 + i * 53.3) * u, 194 * u, 45 * u)
	var x := m + 224 * u
	for p: Array in Ajustes.PESTANAS:
		var w := letra(true).get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * u)).x + 26 * u
		_zonas[StringName("pes_" + p[0])] = Rect2(x, 94 * u, w, 34 * u)
		x += w + 7 * u
	_zonas[&"restaurar"] = Rect2(m, size.y - 67 * u, 190 * u, 40 * u)
	_zonas[&"guardar"] = Rect2(der - 214 * u, size.y - 67 * u, 214 * u, 40 * u)
	_zonas[&"probar"] = Rect2(der - 463 * u, size.y - 67 * u, 236 * u, 40 * u)
	var lista := _caja_lista()
	var van := filas()
	var alto := 50.0 * u
	_corrido = clampf(_corrido, 0.0, maxf(0.0, van.size() * alto - lista.size.y))
	for i in van.size():
		_filas.append([van[i], Rect2(lista.position.x, lista.position.y + i * alto - _corrido, lista.size.x, 44 * u)])


func _caja_lista() -> Rect2:
	var m := _margen.x - 10.0
	return Rect2(m + 224 * u, 187 * u, size.x - 2.0 * m - 224 * u - 14 * u, size.y - 272 * u)


func _barra_de(caja: Rect2, datos: Dictionary) -> Rect2:
	var fin := caja.end.x - (135 * u if datos.has("usa") else 10 * u)
	return Rect2(fin - 276 * u, caja.position.y, 216 * u, caja.size.y)


func _sino_de(caja: Rect2) -> Array[Rect2]:
	return [Rect2(caja.end.x - 134 * u, caja.position.y + 7 * u, 63 * u, 30 * u), Rect2(caja.end.x - 71 * u, caja.position.y + 7 * u, 63 * u, 30 * u)]


func _lista_de(caja: Rect2, f: Array) -> Rect2:
	var ancho := 0.0
	for o: String in f[4].get("de", [f[4].get("texto", "")]):
		ancho = maxf(ancho, letra(true).get_string_size(o, HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * u)).x)
	ancho += 46 * u
	return Rect2(caja.end.x - 9 * u - ancho, caja.position.y + 7 * u, ancho, 30 * u)


func _opciones() -> Array:
	for q: Array in _filas:
		if q[0][0] == _abierta:
			var caja := _lista_de(q[1], q[0])
			var de: Array = q[0][4].de
			var alto := de.size() * 38.0 * u
			var y := caja.end.y + 3 * u
			if y + alto > size.y - 80 * u:
				y = caja.position.y - 3 * u - alto
			return de.map(func(o: String) -> Array: return [o, Rect2(caja.position.x, y + de.find(o) * 38.0 * u, caja.size.x, 38 * u)])
	return []


func _vale(f: Array) -> bool:
	return not f[4].has("pide") or bool(Ajustes.valor(f[4].pide, _donde()))


# --- Dedos ---------------------------------------------------------------------------------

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
		_arrastrar(evento.position, evento.relative, evento.velocity)
	elif evento is InputEventKey or evento is InputEventMouse:
		return       # el buscador recibe sus letras y su toque
	get_viewport().set_input_as_handled()


func _bajar(p: Vector2) -> void:
	_inicio = p
	_toco = &""
	_corriendo = false
	_impulso = 0.0
	_ayuda = &""
	if _abierta != &"":
		for i in _opciones().size():
			if (_opciones()[i][1] as Rect2).has_point(p):
				_toco = StringName("opcion_%d" % i)
				return
		_abierta = &""
		_toco = &"nada"
		return
	if Rect2(_busca.position, _busca.size).grow(4).has_point(p):
		_busca.grab_focus()
		_toco = &"nada"
		return
	_busca.release_focus()
	for id: StringName in _zonas:
		if (_zonas[id] as Rect2).grow(5 * u).has_point(p):
			_toco = id
			return
	if not _caja_lista().has_point(p):
		_toco = &"nada"
		return
	for q: Array in _filas:
		var f: Array = q[0]
		if (q[1] as Rect2).grow(3 * u).has_point(p) and f[3] == &"barra" and _vale(f):
			var barra := _barra_de(q[1], f[4])
			if barra.grow(16 * u).has_point(p):
				_toco = StringName("barra_" + f[0])
				_deslizar(f, barra, p.x)


func _arrastrar(p: Vector2, va: Vector2, rapidez: Vector2) -> void:
	if String(_toco).begins_with("barra_"):
		for q: Array in _filas:
			if q[0][0] == StringName(String(_toco).trim_prefix("barra_")):
				_deslizar(q[0], _barra_de(q[1], q[0][4]), p.x)
	elif _toco == &"" and _abierta == &"":
		if _corriendo or p.distance_to(_inicio) > 10.0:
			_corriendo = true
			_corrido -= va.y
			_impulso = lerpf(_impulso, -rapidez.y, 0.5)


func _deslizar(f: Array, barra: Rect2, x: float) -> void:
	var bajo: int = f[4].get("min", 1)
	var alto: int = f[4].get("max", 100)
	var v := clampi(roundi(lerpf(bajo, alto, (x - barra.position.x) / barra.size.x)), bajo, alto)
	if v != Ajustes.valor(f[0], _donde()):
		Ajustes.poner(f[0], v, _donde())
		_al_cambiar(f)


func _soltar(p: Vector2) -> void:
	var id := _toco
	_toco = &""
	if _corriendo:
		_corriendo = false
		return
	var t := String(id)
	if t.begins_with("barra_"):
		_sonar_prueba(Ajustes.fila(StringName(t.trim_prefix("barra_"))))
		Ajustes.guardar()
		return
	if t.begins_with("opcion_"):
		var f := Ajustes.fila(_abierta)
		_abierta = &""
		Ajustes.poner(f[0], int(t.trim_prefix("opcion_")), _donde())
		_al_cambiar(f)
		_clic()
		return
	if id == &"nada":
		return
	if id != &"":
		if (_zonas.get(id, Rect2()) as Rect2).grow(14 * u).has_point(p):
			tocar(id)
		return
	if not _caja_lista().has_point(p):
		return
	for q: Array in _filas:
		var caja: Rect2 = q[1]
		if not caja.grow(3 * u).has_point(p):
			continue
		var f: Array = q[0]
		if _ayuda_de(caja, f).grow(6 * u).has_point(p):
			_ayuda = f[0]
		elif _estrella_de(caja, f).grow(6 * u).has_point(p):
			if f[0] in Ajustes.favoritos:
				Ajustes.favoritos.erase(f[0])
			else:
				Ajustes.favoritos.append(f[0])
			avisar("Quitado de favoritos" if not f[0] in Ajustes.favoritos else "Guardado en favoritos")
		elif not _vale(f):
			avisar("Primero enciende %s" % (Ajustes.fila(f[4].pide)[2] as String).to_lower())
		elif f[3] == &"lista" and _lista_de(caja, f).grow(6 * u).has_point(p):
			_abierta = f[0]
		elif f[3] == &"accion" and _lista_de(caja, f).grow(6 * u).has_point(p):
			tocar(f[0])
			return
		elif f[3] == &"sino" or f[4].has("usa"):
			var par := _sino_de(caja)
			for i in 2:
				if par[i].grow(4 * u).has_point(p):
					Ajustes.poner(f[4].get("usa", f[0]), i == 0, _donde())
					_al_cambiar(f)
		_clic()
		return


func _clic() -> void:
	juego.sonar(&"clic", -14.0)


func _al_cambiar(f: Array) -> void:
	if f[1] == &"sonido":
		Ajustes.aplicar_sonido()
	elif f[1] == &"graficos":
		juego.aplicar_ajustes()


## Al soltar una barra de volumen se oye un instante cómo quedó.
func _sonar_prueba(f: Array) -> void:
	if f[1] != &"sonido":
		return
	var cual: StringName = f[4].get("suena", &"tiro_sil")
	_prueba.stream = juego.sonido(cual)
	_prueba.bus = f[4].get("bus", &"Master")
	_prueba.volume_db = -6.0
	_prueba.play()
	var suya := _prueba.stream
	get_tree().create_timer(1.3, true, false, true).timeout.connect(func() -> void:
		if _prueba.stream == suya:
			_prueba.stop())


func tocar(id: StringName) -> void:
	_clic()
	var t := String(id)
	if t.begins_with("cat_"):
		if id == &"cat_cuenta":
			avisar("Próximamente")
			return
		categoria = StringName(t.trim_prefix("cat_"))
		_busca.text = ""
		_corrido = 0.0
		return
	if t.begins_with("pes_"):
		if id == &"pes_escuadra":
			avisar("Próximamente")
			return
		pestana = StringName(t.trim_prefix("pes_"))
		_corrido = 0.0
		return
	match id:
		&"volver", &"cerrar", &"guardar":
			cerrar()
		&"audifonos":
			categoria = &"sonido"
			_busca.text = ""
			_corrido = 0.0
		&"ayuda_buscar":
			avisar("Escribe parte del nombre: «zoom», «lluvia», «radio»…")
		&"restaurar":
			Ajustes.restaurar(categoria if categoria in [&"controles", &"sensibilidad", &"sonido", &"graficos"] else &"")
			Ajustes.aplicar_sonido()
			juego.aplicar_ajustes()
			Ajustes.guardar()
			avisar("Valores de fábrica")
		&"probar":
			Ajustes.guardar()
			if Principal.en_base:
				cerrar()
				juego.base._tocar(&"ir_campo")
			elif Principal.campana.operacion == &"practica":
				cerrar()
				juego._al_tocar(&"seguir")
			else:
				avisar("El campo de tiro se abre desde la base")
		&"editor":
			if Principal.en_base:
				avisar("Los botones se mueven dentro de una partida, en pausa")
			else:
				cerrar()
				juego._al_tocar(&"editor")


# --- Dibujo ---------------------------------------------------------------------------------

func _marco(caja: Rect2, encendido := false, apretado := false) -> void:
	draw_style_box(_borde(Color(0.36, 0.235, 0.085, 0.94) if encendido else (Color(0.17, 0.185, 0.205, 0.92) if apretado else FONDO), ORO if encendido else FILO, 2 if encendido else 1, int(4 * u)), caja)


static func _borde(fondo: Color, linea: Color, grueso := 1, radio := 3) -> StyleBoxFlat:
	return PantallaMochila._borde(fondo, linea, grueso, radio)


func _ayuda_de(caja: Rect2, f: Array) -> Rect2:
	var w := letra(true).get_string_size(f[2], HORIZONTAL_ALIGNMENT_LEFT, -1, int(17.5 * u)).x
	return Rect2(caja.position.x + 24 * u + w, caja.position.y + 11 * u, 22 * u, 22 * u)


func _estrella_de(caja: Rect2, f: Array) -> Rect2:
	var a := _ayuda_de(caja, f)
	a.position.x += 30 * u
	return a


func _draw() -> void:
	modulate.a = _aparece
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.030, 0.034, 0.040, 0.62))
	draw_rect(Rect2(0, 0, size.x, 77 * u), Color(0.05, 0.052, 0.055, 0.90))
	draw_line(Vector2(0, 77 * u), Vector2(size.x, 77 * u), FILO, 1.5)
	var z: Rect2 = _zonas[&"volver"]
	_marco(z, false, _toco == &"volver")
	draw_polyline(PackedVector2Array([z.get_center() + Vector2(4, -8) * u, z.get_center() + Vector2(-4, 0) * u, z.get_center() + Vector2(4, 8) * u]), HUESO, 2.6 * u, true)
	_titulo("CONFIGURACIÓN", Vector2(z.end.x + 14 * u, 32 * u), int(23 * u), LETRA)
	_texto_en("%s > AJUSTES" % ("BASE DE OPERACIONES" if Principal.en_base else "PARTIDA EN PAUSA"), Vector2(z.end.x + 14 * u, 53 * u), int(14 * u), APAGADO)
	_marco(Rect2(_busca.position - Vector2(38, 2) * u, Vector2((262 + 38 + 36) * u, 34 * u)))
	Iconos.lupa(self, _busca.position + Vector2(-20, 15) * u, 9 * u, APAGADO)
	z = _zonas[&"ayuda_buscar"]
	draw_line(z.position, Vector2(z.position.x, z.end.y), FILO, 1.0)
	draw_circle(z.get_center(), 10 * u, HUESO)
	_titulo("?", z.get_center(), int(16 * u), NEGRO, true)
	for par: Array in [[&"audifonos", "auricular"], [&"cerrar", "equis"]]:
		z = _zonas[par[0]]
		_marco(z, false, _toco == par[0])
		Callable(Iconos, par[1]).call(self, z.get_center(), 9 * u, HUESO)
	for c: Array in Ajustes.CATEGORIAS:
		z = _zonas[StringName("cat_" + c[0])]
		var suya: bool = c[0] == categoria and _busca.text == ""
		_marco(z, suya, _toco == StringName("cat_" + c[0]))
		_icono(c[2], z.position + Vector2(24, 22.5) * u, 11 * u, LETRA if suya else HUESO)
		_titulo(c[1], z.position + Vector2(45, 22.5) * u, int(17 * u), LETRA)
	var lista := _caja_lista()
	draw_line(Vector2(lista.position.x, 128 * u), Vector2(lista.end.x + 14 * u, 128 * u), FILO, 1.0)
	for p: Array in Ajustes.PESTANAS:
		z = _zonas[StringName("pes_" + p[0])]
		var suya: bool = p[0] == pestana and _busca.text == ""
		draw_style_box(_borde(Color(0.42, 0.44, 0.46, 0.72) if suya else FONDO, HUESO if suya else FILO, 1, int(3 * u)), z)
		_titulo(p[1], z.get_center(), int(17 * u), LETRA if suya else APAGADO, true)
	# Título de lo que se ve
	var titulo: String = {&"favoritos": "TUS FAVORITOS", &"basico": "LO BÁSICO", &"controles": "CONTROLES Y BOTONES", &"sensibilidad": "SENSIBILIDAD Y AJUSTES DE PUNTERÍA", &"sonido": "SONIDO, AUDIO Y RADIO", &"graficos": "GRÁFICOS Y RENDIMIENTO"}[categoria]
	var nota: String = {&"favoritos": "Toca la estrella de una fila para traerla aquí", &"basico": "Lo que más se toca", &"controles": "Cómo respondes con los dedos", &"sensibilidad": "Ajustes de cámara y zoom", &"sonido": "Suelta una barra y suena", &"graficos": "Más bonito o más liviano"}[categoria]
	if _donde() != &"campana" and categoria == &"sensibilidad":
		nota = "Solo cambian %s" % ("el campo de tiro" if pestana == &"campo" else "las operaciones")
	elif _donde() != &"campana" and categoria != &"favoritos":
		nota = "Vale lo mismo en todos los modos"
	if _busca.text != "":
		titulo = "RESULTADOS"
		nota = "%d ajustes" % _filas.size()
	var w := _titulo(titulo, Vector2(lista.position.x + 6 * u, 163 * u), int(20 * u), LETRA)
	z = Rect2(lista.position.x + 18 * u + w, 151 * u, _ancho(nota, int(15 * u)) + 32 * u, 23 * u)
	_marco(z)
	draw_circle(z.position + Vector2(13, 11.5) * u, 7 * u, APAGADO)
	_titulo("i", z.position + Vector2(13, 11.5) * u, int(11 * u), NEGRO, true)
	_texto_en(nota, z.position + Vector2(24, 11.5) * u, int(15 * u), APAGADO)
	if _filas.is_empty():
		_texto("Nada con esas palabras" if _busca.text != "" else "Todavía no tienes favoritos aquí: toca la estrella de una fila", lista.get_center() - Vector2(0, 80 * u), int(20 * u), APAGADO)
	for q: Array in _filas:
		if (q[1] as Rect2).end.y > lista.position.y and (q[1] as Rect2).position.y < lista.end.y:
			_fila(q[0], q[1], lista)
	# Lo que asoma por arriba y por abajo se tapa con el mismo fondo
	var total := _filas.size() * 50.0 * u
	if total > lista.size.y:
		var riel := Rect2(lista.end.x + 9 * u, lista.position.y, 4 * u, lista.size.y)
		draw_rect(riel, Color(1, 1, 1, 0.10))
		draw_rect(Rect2(riel.position + Vector2(0, riel.size.y * _corrido / total), Vector2(riel.size.x, riel.size.y * lista.size.y / total)), Color(HUESO, 0.55))
	for par: Array in [[&"restaurar", "RESTAURAR VALORES"], [&"probar", "PROBAR EN CAMPO DE TIRO"], [&"guardar", "GUARDAR Y SALIR"]]:
		z = _zonas[par[0]]
		if par[0] == &"guardar":
			draw_style_box(_borde(Color("b9711f") if _toco != &"guardar" else Color("d58a33"), Color("efab4a"), 2, int(5 * u)), z)
		elif par[0] == &"probar":
			draw_style_box(_borde(Color(0.22, 0.145, 0.055, 0.94), ORO, 2, int(5 * u)), z)
		else:
			_marco(z, false, _toco == par[0])
		_titulo(par[1], z.get_center(), int(18 * u), Color("f0b456") if par[0] == &"probar" else LETRA, true)
	if _abierta != &"":
		var elegida: int = int(Ajustes.valor(_abierta, _donde()))
		var i := 0
		for o: Array in _opciones():
			draw_style_box(_borde(Color(0.36, 0.235, 0.085, 1) if i == elegida else Color(0.10, 0.112, 0.128, 1), ORO if i == elegida else FILO, 1, 2), o[1])
			_titulo(o[0], (o[1] as Rect2).position + Vector2(14, 19) * u, int(16 * u), LETRA)
			i += 1
	if _ayuda != &"":
		_globo()
	if _aviso_queda > 0.0:
		var ancho := _ancho(_aviso, int(20 * u)) + 48 * u
		z = Rect2(size.x * 0.5 - ancho * 0.5, size.y - 134 * u, ancho, 42 * u)
		draw_style_box(_borde(Color(0.05, 0.055, 0.06, minf(0.96, _aviso_queda * 3.0)), Color(ORO, minf(1.0, _aviso_queda * 3.0)), 2, int(6 * u)), z)
		_texto(_aviso, z.get_center(), int(20 * u), Color(LETRA, minf(1.0, _aviso_queda * 3.0)))


func _fila(f: Array, caja: Rect2, lista: Rect2) -> void:
	# Las que asoman a medias se desvanecen en vez de cortarse
	var ve := clampf(minf(caja.end.y - lista.position.y, lista.end.y - caja.position.y) / caja.size.y, 0.0, 1.0)
	if ve < 0.98:
		if ve < 0.25:
			return
		draw_set_transform(Vector2.ZERO)
	var vivo := _vale(f)
	var tinta := Color(LETRA, (1.0 if vivo else 0.42) * ve)
	draw_style_box(_borde(Color(FONDO, FONDO.a * ve), Color(FILO, FILO.a * ve), 1, int(4 * u)), caja)
	var y := caja.get_center().y
	_titulo(f[2], Vector2(caja.position.x + 14 * u, y), int(17.5 * u), tinta)
	var a := _ayuda_de(caja, f)
	draw_style_box(_borde(Color(1, 1, 1, 0.07 * ve), Color(FILO, 0.4 * ve), 1, int(3 * u)), a)
	_titulo("?", a.get_center(), int(15 * u), Color(APAGADO, ve), true)
	Iconos.estrella(self, _estrella_de(caja, f).get_center(), 8.5 * u, Color(ORO, ve) if f[0] in Ajustes.favoritos else Color(APAGADO, 0.45 * ve), f[0] in Ajustes.favoritos)
	var v: Variant = Ajustes.valor(f[0], _donde())
	match f[3]:
		&"barra":
			var b := _barra_de(caja, f[4])
			var usa: bool = not f[4].has("usa") or bool(Ajustes.valor(f[4].usa, _donde()))
			var claro := ve * (1.0 if vivo and usa else 0.38)
			var bajo: int = f[4].get("min", 1)
			var t := clampf(float(v - bajo) / float(f[4].get("max", 100) - bajo), 0.0, 1.0)
			draw_line(Vector2(b.position.x, y), Vector2(b.end.x, y), Color(1, 1, 1, 0.22 * claro), 3 * u)
			draw_line(Vector2(b.position.x, y), Vector2(b.position.x + b.size.x * t, y), Color(HUESO, claro), 3 * u)
			draw_circle(Vector2(b.position.x + b.size.x * t, y), 7.5 * u, Color(LETRA, claro))
			var fin: String = f[4].get("fin", " %")
			_texto_en("%d%s" % [v, fin], Vector2(b.end.x + 14 * u, y), int(17 * u), Color(APAGADO, claro))
			if f[4].has("usa"):
				_sino(caja, usa, ve)
		&"sino":
			_sino(caja, bool(v), ve)
		&"lista", &"accion":
			var c := _lista_de(caja, f)
			draw_style_box(_borde(Color(0.13, 0.145, 0.165, 0.95 * ve) if f[3] == &"lista" else Color(0.22, 0.145, 0.055, 0.94 * ve), Color(FILO, 0.5 * ve) if f[3] == &"lista" else Color(ORO, ve), 1, int(3 * u)), c)
			var texto: String = f[4].de[clampi(int(v), 0, f[4].de.size() - 1)] if f[3] == &"lista" else f[4].texto
			_titulo(texto, c.position + Vector2(11, 15) * u, int(16 * u), tinta)
			if f[3] == &"lista":
				var p := Vector2(c.end.x - 16 * u, y)
				draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -4) * u, p + Vector2(6, -4) * u, p + Vector2(0, 5) * u]), Color(HUESO, ve))
			else:
				var p := Vector2(c.end.x - 16 * u, y)
				draw_polyline(PackedVector2Array([p + Vector2(-3, -6) * u, p + Vector2(3, 0) * u, p + Vector2(-3, 6) * u]), Color(ORO, ve), 2.4 * u, true)


func _sino(caja: Rect2, si: bool, ve: float) -> void:
	var par := _sino_de(caja)
	for i in 2:
		var suya := si == (i == 0)
		draw_style_box(_borde(Color(0.36, 0.235, 0.085, 0.95 * ve) if suya else Color(0.10, 0.11, 0.125, 0.85 * ve), Color(ORO, ve) if suya else Color(FILO, 0.35 * ve), 2 if suya else 1, int(3 * u)), par[i])
		_titulo(["SÍ", "NO"][i], par[i].get_center(), int(16 * u), Color(Color("f3bd62") if suya else APAGADO, ve), true)


func _globo() -> void:
	for q: Array in _filas:
		if q[0][0] != _ayuda:
			continue
		var a := _ayuda_de(q[1], q[0])
		var ancho := minf(_ancho(q[0][5], int(16 * u)) + 28 * u, 620 * u)
		var caja := Rect2(clampf(a.get_center().x - 30 * u, 0, size.x - ancho - 20), a.end.y + 7 * u, ancho, 36 * u)
		if caja.end.y > size.y - 80 * u:
			caja.position.y = a.position.y - 43 * u
		draw_style_box(_borde(Color(0.05, 0.055, 0.06, 0.98), ORO, 1, int(4 * u)), caja)
		_texto_max(q[0][5], caja.get_center(), int(16 * u), LETRA, ancho - 20 * u)


func _icono(cual: String, c: Vector2, t: float, color: Color) -> void:
	match cual:
		"altavoz":
			Iconos.parlante(self, c + Vector2(t * 0.1, 0), t * 0.95, color, 3)
		"barras":
			for k in 3:
				var y := c.y + (k - 1) * t * 0.68
				draw_line(Vector2(c.x - t, y), Vector2(c.x + t, y), color, t * 0.15)
				draw_circle(Vector2(c.x + t * [-0.35, 0.40, -0.05][k], y), t * 0.24, color)
		"mandos":
			for k in 4:
				var p := c + Vector2.from_angle(TAU * k / 4.0) * t * 0.68
				draw_arc(p, t * 0.27, 0, TAU, 20, color, t * 0.16, true)
			draw_circle(c, t * 0.13, color)
		"monitor":
			draw_rect(Rect2(c + Vector2(-t, -t * 0.80), Vector2(t * 2.0, t * 1.30)), color, false, t * 0.16)
			draw_line(c + Vector2(0, t * 0.5), c + Vector2(0, t * 0.85), color, t * 0.2)
			draw_line(c + Vector2(-t * 0.5, t * 0.85), c + Vector2(t * 0.5, t * 0.85), color, t * 0.16)
		"credencial":
			draw_rect(Rect2(c + Vector2(-t * 0.72, -t * 0.75), Vector2(t * 1.44, t * 1.65)), color)
			draw_rect(Rect2(c + Vector2(-t * 0.22, -t * 1.0), Vector2(t * 0.44, t * 0.36)), color)
			Iconos.persona(self, c + Vector2(0, t * 0.10), t * 0.50, Color(0.10, 0.11, 0.125))
		_:
			Callable(Iconos, cual).call(self, c, t, color)
