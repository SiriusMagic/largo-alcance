class_name PantallaTableta
extends Lienzo
## Lo que muestra la tableta: el mapa con destinos y vivacs, los contratos y el vivac con su pronóstico.
## Se dibuja en un lienzo de 1280 x 800 que se encaja en el cristal.

const TALLA := Vector2(1280, 800)
const HOJAS: Array = [[&"mapa", "MAPA"], [&"contratos", "CONTRATOS"], [&"vivac", "VIVAC"]]
const FONDO_P := Color("0e1413")
const CARTA := Color("17201e")
const CANTO := Color("33433e")
const LUZ := Color("dfe9df")
const TENUE := Color("8ea39a")
const MENTA := Color("7fd6a4")
const MAPA := Rect2(20, 88, 692, 692)

var tableta: Tableta
var juego: Principal
var hoja := &"mapa"
var elegido := &""                        ## el puesto o el vivac que tocaste en el mapa
var punto := Vector2.ZERO                 ## el sitio marcado para el misil
var seguro := false                       ## ya tocaste una vez PEDIR MISIL
var tiempo := 1                           ## cuál del pronóstico elegiste
var _botones := {}
var _bajo := &""
var _dedo := -1
var _donde := Vector2.ZERO
var _caja := StyleBoxFlat.new()


func _ready() -> void:
	_preparar()
	_caja.set_corner_radius_all(10)


func ir(a: StringName) -> void:
	hoja = a
	elegido = &""
	tiempo = 1


func soltar() -> void:
	_dedo = -1
	_bajo = &""


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


# --- Toques ---------------------------------------------------------------------------------------------

func _a_lienzo(p: Vector2) -> Vector2:
	var c := tableta.cristal(size)
	return (p - c.position) / c.size * TALLA


func _en(p: Vector2) -> StringName:
	var q := _a_lienzo(p)
	var mejor := &""
	var d := INF
	for id: StringName in _botones:
		var r: Rect2 = _botones[id]
		if id == &"en_el_mapa":                # cualquier otra parte del mapa: solo si no hay nada más ahí
			continue
		if r.grow(8).has_point(q) and r.get_center().distance_to(q) < d:
			d = r.get_center().distance_to(q)
			mejor = id
	if mejor == &"" and _botones.has(&"en_el_mapa") and (_botones[&"en_el_mapa"] as Rect2).has_point(q):
		return &"en_el_mapa"
	return mejor


func _input(evento: InputEvent) -> void:
	if not visible or not tableta.abierta or juego.panel_ajustes.visible:
		return
	if evento is InputEventScreenTouch:
		if evento.pressed and _dedo < 0:
			_dedo = evento.index
			_bajo = _en(evento.position)
		elif not evento.pressed and evento.index == _dedo:
			var id := _bajo
			soltar()
			if id != &"" and _en(evento.position) == id:
				_donde = _a_lienzo(evento.position)
				tocar(id)
			elif id == &"" and not tableta.cristal(size).grow(40).has_point(evento.position):
				tableta.cerrar()              # tocar fuera la guarda
		get_viewport().set_input_as_handled()
	elif evento is InputEventScreenDrag:
		get_viewport().set_input_as_handled()


func tocar(id: StringName) -> void:
	var t := tableta.territorio
	var v := t.vivac
	if v.pasando():
		return
	var s := String(id)
	juego.sonar(&"clic", -16.0, 1.3)
	if id != &"misil":
		seguro = false
	if s.begins_with("hoja_"):
		ir(StringName(s.trim_prefix("hoja_")))
	elif s.begins_with("puesto_") or s.begins_with("vivac_"):
		elegido = id
	elif s.begins_with("contrato_"):
		t.tomar(t.ofrecen[int(s.trim_prefix("contrato_"))])
	elif s.begins_with("hora_"):
		_si(v.esperar_hasta(int(s.trim_prefix("hora_"))))
	elif s.begins_with("tiempo_"):
		tiempo = int(s.trim_prefix("tiempo_"))
	elif s.begins_with("mueve_"):
		_marcar(punto + {"n": Vector2(0, -5), "s": Vector2(0, 5), "o": Vector2(-5, 0), "e": Vector2(5, 0)}[s.trim_prefix("mueve_")])
	match id:
		&"en_el_mapa": _marcar(Territorio.del_mapa(MAPA, _donde))
		&"apuntar_ahi": _marcar(Abierto.donde(StringName(String(elegido).trim_prefix("puesto_"))))
		&"misil":
			if not seguro:
				seguro = true
			elif t.misiles.pedir(punto):
				seguro = false
				tableta.cerrar()
		&"cerrar": tableta.cerrar()
		&"ir_ahi":
			t.elegir(StringName(String(elegido).trim_prefix("puesto_")))
			juego.hud.avisar("Destino: %s" % Territorio._nombre(t.elegido), Hud.LETRA, 3.0)
			tableta.cerrar()
		&"viajar": _si(v.viajar(StringName(String(elegido).trim_prefix("vivac_"))))
		&"esperar_tiempo": _si(v.esperar_tiempo(tiempo))
		&"curarse": _si(v.curarse())
		&"guardar": v.guardar()


func _marcar(p: Vector2) -> void:
	elegido = &"punto"
	punto = p.clamp(Vector2.ONE * -Abierto.BORDE, Vector2.ONE * Abierto.BORDE).round()


## Lo que pasa bajo la pantalla en negro se ve mejor sin la tableta delante.
func _si(empezo: bool) -> void:
	if empezo:
		tableta.cerrar()


# --- Dibujo ---------------------------------------------------------------------------------------------

func _panelito(r: Rect2, color := CARTA, borde := CANTO, grueso := 2) -> void:
	_caja.bg_color = color
	_caja.border_color = borde
	_caja.set_border_width_all(grueso)
	draw_style_box(_caja, r)


func _boton(id: StringName, r: Rect2, texto: String, fuerte := false, puede := true, tam := 24) -> void:
	if puede:
		_botones[id] = r
	var abajo := _bajo == id
	_panelito(r, (Color("2f6b4c") if fuerte else Color("22302c")).lightened(0.15 if abajo else 0.0) if puede else Color("141a19"), (MENTA if fuerte else CANTO) if puede else Color("232c2a"))
	_texto_max(texto, r.get_center(), tam, LUZ if puede else Color("55645f"), r.size.x - 16)


func _draw() -> void:
	if tableta == null or tableta.territorio == null:
		return
	_botones.clear()
	var c := tableta.cristal(size)
	draw_set_transform(c.position, 0.0, c.size / TALLA)
	var noche := juego.campana.es_noche()
	draw_rect(Rect2(Vector2.ZERO, TALLA), FONDO_P)
	_barra()
	match hoja:
		&"mapa": _hoja_mapa()
		&"contratos": _hoja_contratos()
		&"vivac": _hoja_vivac()
	# De noche baja el brillo; de día, un reflejo del cielo cruza el cristal
	if noche:
		draw_rect(Rect2(Vector2.ZERO, TALLA), Color(0, 0, 0, 0.22))
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(760, 0), Vector2(1010, 0), Vector2(620, 800), Vector2(370, 800)]), Color(1, 1, 1, 0.022))
		draw_colored_polygon(PackedVector2Array([Vector2(1050, 0), Vector2(1100, 0), Vector2(710, 800), Vector2(660, 800)]), Color(1, 1, 1, 0.022))
	_peligro()
	draw_set_transform(Vector2.ZERO)


func _barra() -> void:
	draw_rect(Rect2(0, 0, TALLA.x, 72), Color("121a18"))
	draw_line(Vector2(0, 72), Vector2(TALLA.x, 72), CANTO, 2)
	var x := 20.0
	for h: Array in HOJAS:
		var r := Rect2(x, 10, 186, 52)
		var id := StringName("hoja_" + h[0])
		_botones[id] = r
		_panelito(r, Color("2f6b4c") if hoja == h[0] else Color("1a2422"), MENTA if hoja == h[0] else CANTO)
		_texto(h[1], r.get_center(), 23, LUZ if hoja == h[0] else TENUE)
		x += 198.0
	_texto_en(juego.campana.texto_hora(), Vector2(652, 36), 30, LUZ)
	var cielo: String = (Clima.NOMBRE[juego.clima.cielo] as String).capitalize()
	_dibujo_del_cielo(juego.clima.cielo, Vector2(768, 36), 17)
	_texto_en("%s • %d °C" % [cielo, juego.clima.grados], Vector2(798, 36), 23, TENUE)
	Iconos.senal(self, Vector2(1090, 36), 13, TENUE, clampi(ceili(juego.senal / 25.0), 0, 4))
	_boton(&"cerrar", Rect2(1140, 10, 120, 52), "CERRAR", false, true, 21)


func _dibujo_del_cielo(c: Clima.Cielo, p: Vector2, t: float) -> void:
	match c:
		Clima.Cielo.DESPEJADO: Iconos.sol(self, p, t, Color("f0c95c"))
		Clima.Cielo.NUBLADO: Iconos.nube(self, p, t, TENUE, false)
		Clima.Cielo.LLUVIA: Iconos.nube(self, p, t, AZUL, true)
		Clima.Cielo.TORMENTA:
			Iconos.nube(self, p - Vector2(0, t * 0.2), t, AZUL, false)
			Iconos.rayo(self, p + Vector2(0, t * 0.7), t * 0.6, Color("f0c95c"))
		_:
			for k in 3:
				draw_line(p + Vector2(-t + (k % 2) * t * 0.4, (k - 1) * t * 0.6), p + Vector2(t - ((k + 1) % 2) * t * 0.4, (k - 1) * t * 0.6), Color("d8b27a") if c == Clima.Cielo.ARENA else Color("c5d2d6"), t * 0.22, true)


func _peligro() -> void:
	var peor := 0.0
	var alerta := false
	for g in juego.patrullas.guardias:
		if g.en_pie:
			peor = maxf(peor, g.sospecha)
			alerta = alerta or (g.estado == Guardia.Estado.ALERTA and g.te_ve)
	if alerta or peor >= 45.0:
		var r := Rect2(440, 712, 400, 56)
		_panelito(r, Color(0.45, 0.10, 0.06, 0.95) if alerta else Color(0.40, 0.26, 0.05, 0.95), LED if alerta else AMBAR)
		_texto("TE DESCUBRIERON" if alerta else "ALGUIEN SOSPECHA", r.get_center(), 25, LUZ)


# --- El mapa --------------------------------------------------------------------------------------------

func _hoja_mapa() -> void:
	var t := tableta.territorio
	var foto := juego.mapa()
	if foto != null:
		PantallaMochila.pintar_territorio(self, foto, MAPA)
	else:
		_panelito(MAPA)
		_texto("Dibujando el mapa…", MAPA.get_center(), 26, TENUE)
	# Desde qué muro se le tira de lejos al puesto elegido
	var muro := Abierto.tiro_largo(StringName(String(elegido).trim_prefix("puesto_"))) if String(elegido).begins_with("puesto_") else []
	if not muro.is_empty():
		draw_dashed_line(Territorio.en_el_mapa(MAPA, muro[0]), Territorio.en_el_mapa(MAPA, Abierto.donde(StringName(String(elegido).trim_prefix("puesto_")))), Color("ffd9a0"), 3.0, 12.0)
	_botones[&"en_el_mapa"] = MAPA
	for s: Array in Abierto.SITIOS:
		var id := StringName("puesto_" + String(s[0]))
		var p := Territorio.en_el_mapa(MAPA, s[2])
		_botones[id] = Rect2(p - Vector2(24, 24), Vector2(48, 48))
		var limpio: bool = s[0] in t.limpios
		var suyo: bool = not t.contrato.is_empty() and t.contrato.sitio == s[0]
		if elegido == id:
			draw_arc(p, 20, 0, TAU, 28, LUZ, 3, true)
		if s[2] == Abierto.destino and not limpio:
			draw_arc(p, 15, 0, TAU, 24, NARANJA, 3, true)
		draw_circle(p, 10, NEGRO)
		draw_circle(p, 8, VERDE if limpio else LED)
		if suyo:
			Iconos.estrella(self, p + Vector2(15, -15), 9, DORADO)
		var corre := 15.0 if p.x < 480.0 else -15.0 - _ancho(s[1], 18)
		_texto_en(s[1], p + Vector2(corre, 19), 18, LUZ, true)
	for v: Array in Abierto.VIVACS:
		var id := StringName("vivac_" + String(v[0]))
		var p := Territorio.en_el_mapa(MAPA, v[2])
		_botones[id] = Rect2(p - Vector2(24, 24), Vector2(48, 48))
		if elegido == id:
			draw_arc(p, 21, 0, TAU, 28, LUZ, 3, true)
		_tienda(p, 12, MENTA)
	for c in juego.volante.todos():
		if c.conocido and not c.tirada:
			Iconos.ruedas(self, Territorio.en_el_mapa(MAPA, Vector2(c.global_position.x, c.global_position.z)), 9.0, MENTA if c.libre() or c.contigo else LED, c.clase == &"moto")
	for g in juego.patrullas.guardias:
		if g.en_pie and (g.marcado or g.visto):
			draw_circle(Territorio.en_el_mapa(MAPA, Vector2(g.global_position.x, g.global_position.z)), 4, AMBAR)
	if juego.patrullas.dormidos != null:
		for q in juego.patrullas.dormidos.marcados():
			draw_circle(Territorio.en_el_mapa(MAPA, Vector2(q.x, q.z)), 4, AMBAR)
	var va := t.misiles.falta >= 0.0
	if elegido == &"punto" or va:
		var q := Territorio.en_el_mapa(MAPA, Vector2(t.misiles.punto.x, t.misiles.punto.z) if va else punto)
		draw_arc(q, 13, 0, TAU, 28, NEGRO, 6, true)
		draw_arc(q, 13, 0, TAU, 28, LED, 3, true)
		for eje: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(q + eje * 7, q + eje * 21, LED, 3, true)
	var yo := Territorio.en_el_mapa(MAPA, Vector2(juego.jugador.global_position.x, juego.jugador.global_position.z))
	var frente := Vector2(-sin(juego.jugador.guinada), -cos(juego.jugador.guinada))
	var lado := Vector2(-frente.y, frente.x)
	draw_colored_polygon(PackedVector2Array([yo + frente * 18, yo - frente * 12 + lado * 12, yo - frente * 5, yo - frente * 12 - lado * 12]), NEGRO)
	draw_colored_polygon(PackedVector2Array([yo + frente * 14, yo - frente * 9 + lado * 9, yo - frente * 4, yo - frente * 9 - lado * 9]), Color("6fc6ff"))
	_texto("N", MAPA.position + Vector2(MAPA.size.x * 0.5, 18), 22, LUZ, true)
	_ficha(Rect2(732, 88, 528, 692))


## Una lona con su palo: el signo de los vivacs.
func _tienda(p: Vector2, t: float, color: Color) -> void:
	draw_circle(p, t * 1.25, Color(0.03, 0.06, 0.05, 0.9))
	draw_polyline(PackedVector2Array([p + Vector2(-t, t * 0.7), p + Vector2(0, -t * 0.8), p + Vector2(t, t * 0.7), p + Vector2(-t, t * 0.7)]), color, t * 0.2, true)
	draw_line(p + Vector2(0, -t * 0.1), p + Vector2(0, t * 0.7), color, t * 0.2, true)


func _ficha(r: Rect2) -> void:
	_panelito(r)
	var t := tableta.territorio
	var x := r.position.x + 28
	var y := r.position.y + 44
	var ancho := r.size.x - 56
	var s := String(elegido)
	if s == "punto":
		_ficha_misil(r, x, y, ancho)
	elif s.begins_with("puesto_"):
		var id := StringName(s.trim_prefix("puesto_"))
		var limpio := id in t.limpios
		_texto_max_izq(Abierto.sitio(id)[1], Vector2(x, y), 33, LUZ, ancho)
		y += 56
		_renglon(x, y, ancho, "Hombres", "limpio" if limpio else str(t.quedan(id)), VERDE if limpio else LUZ)
		y += 46
		_renglon(x, y, ancho, "Distancia", _metros(Abierto.donde(id)))
		y += 46
		_renglon(x, y, ancho, "Paga", "ya cobrado" if id in t.antes else Hud.dolares(Operaciones.LISTA[&"territorio"].pago))
		y += 46
		var cerca := _vivac_de(Abierto.donde(id))
		_renglon(x, y, ancho, "Vivac más cercano", "%s, %s m" % [cerca[0], Hud.miles(roundi(cerca[1]))])
		var largo := Abierto.tiro_largo(id)
		y += 46
		if largo.is_empty():
			_renglon(x, y, ancho, "Tiro largo", "lo tapan los cerros", TENUE)
		else:
			_renglon(x, y, ancho, "Tiro largo", "a %s m, desde el %s" % [Hud.miles(roundi(largo[1])), Escuadra.rumbo_de(Vector3(largo[0].x - Abierto.donde(id).x, 0, largo[0].y - Abierto.donde(id).y))])
		for c in t.ofrecen:
			if c.sitio == id:
				y += 74
				_panelito(Rect2(x - 8, y - 34, ancho + 16, 124), Color("1e2a25"), DORADO if t.como_va(c) == &"tomado" else CANTO)
				_texto_max_izq("Contrato: %s, %s" % [(Contratos.TIPOS[c.tipo][0] as String).to_lower(), Hud.dolares(Contratos.paga(c))], Vector2(x + 8, y - 8), 24, DORADO, ancho - 16)
				_parrafo(Contratos.TIPOS[c.tipo][1], Vector2(x + 8, y + 24), ancho - 16, 21, TENUE)
				y += 60
		if not limpio and t.misiles.quedan > 0:
			_boton(&"apuntar_ahi", Rect2(x, r.end.y - 164, ancho, 58), "MISIL AQUÍ", false, true, 24)
		_boton(&"ir_ahi", Rect2(x, r.end.y - 92, ancho, 64), "YA ES TU DESTINO" if Abierto.destino == Abierto.donde(id) else "IR AHÍ", true, not limpio and Abierto.destino != Abierto.donde(id), 27)
	elif s.begins_with("vivac_"):
		var id := StringName(s.trim_prefix("vivac_"))
		var v := t.vivac
		_texto_max_izq(Vivac.datos(id)[1], Vector2(x, y), 33, LUZ, ancho)
		y += 56
		_renglon(x, y, ancho, "Distancia", _metros(Vivac.datos(id)[2]))
		y += 46
		var aqui := v.aqui()
		if aqui == id:
			_parrafo("Estás aquí.", Vector2(x, y), ancho, 24, MENTA)
			_boton(&"hoja_vivac", Rect2(x, r.end.y - 92, ancho, 64), "USAR EL VIVAC", true, true, 27)
		else:
			var no := v.por_que_no()
			if aqui != &"":
				var tarda := roundi((Vivac.datos(aqui)[2] as Vector2).distance_to(Vivac.datos(id)[2]) / Vivac.PASO / 60.0)
				_renglon(x, y, ancho, "Caminata", "%d min" % tarda)
				y += 60
				_parrafo(no if no != "" else "Llegas con tu escuadra y se guarda la partida.", Vector2(x, y), ancho, 24, TENUE if no == "" else AMBAR)
			else:
				y += 14
				_parrafo("Se viaja de un vivac a otro. " + no + ".", Vector2(x, y), ancho, 24, TENUE)
			_boton(&"viajar", Rect2(x, r.end.y - 92, ancho, 64), "VIAJAR", true, no == "", 27)
	else:
		_texto_en("Territorio abierto", Vector2(x, y), 33, LUZ)
		y += 56
		_renglon(x, y, ancho, "Puestos limpios", "%d de %d" % [t.limpios.size(), Abierto.SITIOS.size()])
		y += 46
		_renglon(x, y, ancho, "Llevas ganado", Hud.dolares(t.cobra()), MENTA)
		y += 46
		_renglon(x, y, ancho, "Vas hacia", Territorio._nombre(t._va_a()))
		y += 64
		_parrafo("Toca un puesto para ir hacia él, un vivac para viajar, u otro sitio para pedir un misil.", Vector2(x, y), ancho, 24, TENUE)
		y = r.end.y - 250
		for f: Array in [[LED, "Puesto"], [VERDE, "Puesto limpio"], [&"tienda", "Vivac"], [Color("8fd0a0"), "Claro del helicóptero"], [Color("e8b27a"), "Muros (con marco: tiro largo)"]]:
			if f[0] is StringName:
				_tienda(Vector2(x + 12, y), 10, MENTA)
			else:
				draw_circle(Vector2(x + 12, y), 9, f[0])
			_texto_en(f[1], Vector2(x + 40, y), 23, TENUE)
			y += 44


## El misil por coordenadas: el sitio, los corridos de a 5 metros, lo que cuesta y quién está cerca.
func _ficha_misil(r: Rect2, x: float, y: float, ancho: float) -> void:
	var m := tableta.territorio.misiles
	_texto_max_izq("Pedir misil", Vector2(x, y), 33, LUZ, ancho)
	y += 56
	_renglon(x, y, ancho, "Coordenadas", "%04d E · %04d N" % [roundi(punto.x + Abierto.MEDIO), roundi(Abierto.MEDIO - punto.y)])
	y += 46
	_renglon(x, y, ancho, "Distancia", _metros(punto))
	y += 46
	_renglon(x, y, ancho, "Cuesta", Hud.dolares(Misiles.CUESTA), LUZ if juego.campana.presupuesto >= Misiles.CUESTA else LED)
	y += 46
	_renglon(x, y, ancho, "Quedan", "%d de %d" % [m.quedan, Misiles.LLEVA])
	y += 46
	_renglon(x, y, ancho, "Cae en", "%d s" % roundi(Misiles.POR_EL_MAPA))
	y += 44
	_texto_en("Correr 5 m", Vector2(x, y + 34), 24, TENUE)
	var k := 0
	for d: Array in [["mueve_o", "O"], ["mueve_n", "N"], ["mueve_s", "S"], ["mueve_e", "E"]]:
		_boton(StringName(d[0]), Rect2(x + 150 + k * 82, y, 74, 68), d[1], false, true, 27)
		k += 1
	y += 108
	var cerca := m.peligro(Vector3(punto.x, juego.mundo.altura(punto.x, punto.y), punto.y))
	var no := m.por_que_no()
	if no != "":
		_parrafo(no + ".", Vector2(x, y), ancho, 24, AMBAR)
	elif cerca != "":
		_parrafo("¡Cuidado! " + cerca + ".", Vector2(x, y), ancho, 25, LED)
	else:
		_parrafo("Rompe paredes y vehículos. Nadie de los tuyos está cerca.", Vector2(x, y), ancho, 24, TENUE)
	_boton(&"misil", Rect2(x, r.end.y - 92, ancho, 64), "TOCA OTRA VEZ PARA CONFIRMAR" if seguro else "PEDIR MISIL", true, no == "", 27)


func _renglon(x: float, y: float, ancho: float, que: String, cuanto: String, color := LUZ) -> void:
	_texto_en(que, Vector2(x, y), 24, TENUE)
	var libre := ancho - _ancho(que, 24) - 20
	var w := minf(_ancho(cuanto, 25), libre)
	_texto_max_izq(cuanto, Vector2(x + ancho - w, y), 25, color, libre)
	draw_line(Vector2(x, y + 22), Vector2(x + ancho, y + 22), Color(CANTO, 0.6), 1)


func _metros(p: Vector2) -> String:
	var yo := Vector2(juego.jugador.global_position.x, juego.jugador.global_position.z)
	return "%s m al %s" % [Hud.miles(roundi(yo.distance_to(p))), Escuadra.rumbo_de(Vector3(p.x - yo.x, 0, p.y - yo.y))]


static func _vivac_de(p: Vector2) -> Array:
	var m := Vivac.mas_cercano(Vector3(p.x, 0, p.y))
	return [Vivac.datos(m[0])[1], m[1]]


## Un texto en varias líneas.
func _parrafo(texto: String, p: Vector2, ancho: float, tam: int, color: Color) -> float:
	var linea := ""
	var y := p.y
	for palabra in texto.split(" "):
		if linea != "" and _ancho(linea + " " + palabra, tam) > ancho:
			_texto_en(linea, Vector2(p.x, y), tam, color)
			y += tam * 1.35
			linea = palabra
		else:
			linea = palabra if linea == "" else linea + " " + palabra
	_texto_en(linea, Vector2(p.x, y), tam, color)
	return y + tam * 1.35


# --- Los contratos --------------------------------------------------------------------------------------

func _hoja_contratos() -> void:
	var t := tableta.territorio
	_texto_en("Llevas uno a la vez. Lo cobras al volver, aparte de lo que paga el puesto.", Vector2(28, 108), 24, TENUE)
	for i in t.ofrecen.size():
		var c := t.ofrecen[i]
		var r := Rect2(20 + (i % 2) * 625, 140 + (i / 2) * 322, 615, 306)
		var va := t.como_va(c)
		_panelito(r, Color("1c2824") if va == &"tomado" else CARTA, DORADO if va == &"tomado" else CANTO, 3 if va == &"tomado" else 2)
		var x := r.position.x + 24
		_texto_max_izq(Contratos.TIPOS[c.tipo][0], Vector2(x, r.position.y + 38), 32, LUZ if va != &"perdido" else Color("66756f"), 380)
		_texto_en(Hud.dolares(Contratos.paga(c)), Vector2(r.end.x - 24 - _ancho(Hud.dolares(Contratos.paga(c)), 30), r.position.y + 38), 30, DORADO)
		_texto_max_izq("%s • %s" % [Abierto.sitio(c.sitio)[1], _metros(Abierto.donde(c.sitio))], Vector2(x, r.position.y + 82), 23, MENTA, 560)
		_parrafo(Contratos.TIPOS[c.tipo][1] + ".", Vector2(x, r.position.y + 124), 560, 24, TENUE)
		if va == &"tomado" and c.tipo == &"ojos":
			_texto_en("Van %d de %d" % [t.senalados(c.sitio), Contratos.A_MARCAR], Vector2(x, r.position.y + 196), 23, LUZ)
		var b := Rect2(x, r.end.y - 80, r.size.x - 48, 58)
		match va:
			&"libre": _boton(StringName("contrato_%d" % i), b, "TOMAR", true)
			&"tomado": _boton(StringName("contrato_%d" % i), b, "DEJARLO")
			&"hecho": _texto("CUMPLIDO", b.get_center(), 26, MENTA)
			_: _texto("YA NO SE PUEDE", b.get_center(), 24, Color("66756f"))


# --- El vivac -------------------------------------------------------------------------------------------

func _hoja_vivac() -> void:
	var v := tableta.territorio.vivac
	var no := v.por_que_no()
	var aqui := v.aqui()
	_texto_en(Vivac.datos(aqui)[1] if aqui != &"" else "No estás en un vivac", Vector2(28, 110), 32, LUZ)
	_texto_max_izq("Nadie cerca: puedes descansar" if no == "" else no, Vector2(28, 152), 24, MENTA if no == "" else AMBAR, 1220)
	# El pronóstico
	_texto_en("PRONÓSTICO", Vector2(28, 206), 22, TENUE)
	var p := v.pronostico(5)
	var ahora := juego.campana.minutos
	for i in p.size():
		var r := Rect2(20 + i * 249, 230, 239, 226)
		var c: Clima.Cielo = p[i][1]
		if i > 0:
			_botones[StringName("tiempo_%d" % i)] = r
		_panelito(r, Color("1c2824") if i == tiempo and i > 0 else CARTA, MENTA if i == tiempo and i > 0 else CANTO, 3 if i == tiempo and i > 0 else 2)
		var m := (ahora + ceili(p[i][0])) % 1440
		_texto("AHORA" if i == 0 else "%02d:%02d" % [m / 60, m % 60], Vector2(r.get_center().x, r.position.y + 28), 25, LUZ)
		_dibujo_del_cielo(c, Vector2(r.get_center().x, r.position.y + 82), 27)
		_texto_max((Clima.NOMBRE[c] as String).capitalize(), Vector2(r.get_center().x, r.position.y + 132), 26, LUZ, 220)
		var e := Clima.efecto(c)
		_texto("Te ven al %d %%" % roundi((e[0] as float) * 100.0), Vector2(r.get_center().x, r.position.y + 166), 21, MENTA if e[0] < 0.9 else TENUE)
		_texto_max(e[1], Vector2(r.get_center().x, r.position.y + 196), 20, TENUE, 220)
	if p.size() == 1:
		_texto_en("En los ajustes dejaste fijo el tiempo: no va a cambiar", Vector2(290, 340), 24, TENUE)
	var si := no == ""
	# Esperar
	_texto_en("ESPERAR", Vector2(28, 492), 22, TENUE)
	for i in Vivac.HORAS.size():
		var h: int = Vivac.HORAS[i][0]
		_boton(StringName("hora_%d" % h), Rect2(20 + i * 210, 514, 200, 86), "", false, si)
		var c := Vector2(120 + i * 210, 540)
		_texto(Vivac.HORAS[i][1], c, 23, LUZ if si else Color("55645f"))
		_texto("%02d:%02d" % [h / 60, h % 60], c + Vector2(0, 32), 22, TENUE if si else Color("55645f"))
	var cual: String = (Clima.NOMBRE[p[mini(tiempo, p.size() - 1)][1]] as String).to_lower()
	var a_las := (ahora + ceili(p[mini(tiempo, p.size() - 1)][0])) % 1440
	_boton(&"esperar_tiempo", Rect2(860, 514, 400, 86), "A LAS %02d:%02d: %s" % [a_las / 60, a_las % 60, cual.to_upper()], true, si and p.size() > 1, 23)
	# Curarse y guardar
	_boton(&"curarse", Rect2(20, 660, 615, 100), "", true, si)
	_texto("CURARSE Y DESCANSAR", Vector2(327, 692), 27, LUZ if si else Color("55645f"))
	_texto("1 hora. Tú y tu escuadra", Vector2(327, 728), 21, TENUE if si else Color("55645f"))
	_boton(&"guardar", Rect2(645, 660, 615, 100), "", false, si)
	_texto("GUARDAR LA PARTIDA", Vector2(952, 692), 27, LUZ if si else Color("55645f"))
	_texto("También se guarda sola al esperar o viajar", Vector2(952, 728), 21, TENUE if si else Color("55645f"))
