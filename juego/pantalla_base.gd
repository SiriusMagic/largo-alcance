class_name PantallaBase
extends EquipoRapido
## La Base de Operaciones: entrada, personaje, contactos, operaciones, armero, suministros y personalizar.
## Todo sin internet y sin nada de pago: el presupuesto se gana cumpliendo encargos.

const MODULOS: Array = [[&"personaje", "PERSONAJE", "Equipamiento y depósito", "chaleco"], [&"contactos", "CONTACTOS", "Encargos y apoyo", "personas"],
	[&"operaciones", "OPERACIONES", "Elegir la misión", "tablero"], [&"armero", "ARMERO", "Rifle, cargadores y libreta", "rifle"],
	[&"suministros", "SUMINISTROS", "Pedir y devolver", "caja"], [&"campo", "CAMPO DE TIRO", "Las cinco placas", "blanco"], [&"personalizar", "PERSONALIZAR", "Uniforme y camuflaje", "camisa"]]
const CATEGORIAS: Array = [[&"favorito", "Favorito"], [&"precision", "Rifles de francotirador"], [&"fusiles", "Fusiles y escopetas"], [&"pistolas", "Pistolas"], [&"cuchillos", "Cuchillos"],
	[&"cargadores", "Cargadores"], [&"municion", "Munición"], [&"cascos", "Cascos y gorras"], [&"chalecos", "Chalecos y placas"], [&"ropa", "Ropa y mochilas"], [&"medicina", "Medicina"],
	[&"comida", "Comida y agua"], [&"telemetros", "Telémetros"], [&"descanso", "Para dormir"], [&"herramientas", "Herramientas"], [&"todo", "Todo"]]
const NODOS: Array = [        ## ranura, icono, punto del cuerpo, dónde va la casilla (fracción del alto, desde el centro del operador)
	[&"cabeza", "casco", Vector3(-0.10, 1.80, 0.0), Vector2(0.36, 0.20)], [&"torso", "camisa", Vector3(0.05, 1.38, 0.0), Vector2(-0.40, 0.31)],
	[&"cuchillo", "navaja", Vector3(-0.20, 0.72, 0.0), Vector2(-0.40, 0.53)], [&"guantes", "guante", Vector3(0.30, 0.86, 0.0), Vector2(0.36, 0.53)],
	[&"pantalon", "pantalon", Vector3(-0.08, 0.55, 0.0), Vector2(-0.34, 0.74)], [&"botas", "bota", Vector3(0.10, 0.12, 0.0), Vector2(0.36, 0.82)]]
const LUZ_PRUEBA: Array = [["Nublado", 14.0], ["Atardecer", 18.6], ["Noche", 23.0]]

var seccion := &"entrada"
var sub := &""
var retratos := Retratos.new()
var para_devolver: Array = []
var categoria := &"todo"
var contacto := &"mando"
var terreno := &"arido"
var eligiendo_terreno := false
var nodo := &""                      ## casilla abierta en el uniforme
var limpio := false                  ## el ojo: sin casillas
var luz_prueba := 0
var _antes := {}                     ## ropa al entrar, por si no se guarda
var _busca := LineEdit.new()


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
	if not _c.informe.is_empty():
		if _c.auto_equipar and not _c.anterior.is_empty():
			_c.equipar_kit(_c.anterior)
			vestir()
		modal = &"informe"


func ir(donde: StringName, pestana_nueva := &"") -> void:
	if seccion == &"uniforme" or seccion == &"pieza":
		_c.vestuario.puesto = _antes
		juego.poner_hora(_c.hora())
		vestir()
	seccion = donde
	sub = pestana_nueva
	elegido = null
	cargando = null
	tarea = {}
	modal = &""
	nodo = &""
	limpio = false
	ranura_abierta = &""
	_abierto = 0.0
	_cerrando = false
	eligiendo_terreno = false
	_busca.visible = false
	_busca.release_focus()
	var camp := juego.campamento
	camp.vuelta = PI
	camp.posar(not donde in [&"uniforme", &"pieza"])
	match donde:
		&"personaje":
			sub = pestana_nueva if pestana_nueva != &"" else &"rapido"
			filtro = &"todo"
			camp.encuadrar(&"equipar")
			retratos.pedir(Escuadra.ROLES, {})
		&"armero":
			sub = pestana_nueva if pestana_nueva != &"" else &"mantenimiento"
			camp.encuadrar(&"mesa")
		&"suministros":
			sub = pestana_nueva if pestana_nueva != &"" else &"comprar"
			filtro = &"todo"
			para_devolver.clear()
		&"contactos":
			retratos.pedir(Retratos.CONTACTOS.map(func(r: Dictionary) -> StringName: return r.id), {})
		&"personalizar":
			retratos.pedir([&"arma", &"parche", &"chaleco", &"cuchillo", &"uniforme"], juego.traje())
			camp.encuadrar(&"entrada")
		&"uniforme":
			_antes = _c.vestuario.puesto.duplicate()
			camp.encuadrar(&"operador")
		&"pieza":
			_antes = _c.vestuario.puesto.duplicate()
			camp.encuadrar({&"arma": &"rifle", &"parche": &"espalda", &"chaleco": &"pecho", &"cuchillo": &"muslo"}[sub])
			if sub == &"parche":
				camp.vuelta = 0.25
			elif sub == &"cuchillo":
				camp.vuelta = PI - 1.0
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
				&"equipamiento": _equipamiento()
				_: _pantalla_rapida()
		&"contactos": _contactos()
		&"operaciones":
			if sub == &"misiones":
				_misiones()
			else:
				_operaciones()
		&"armero":
			match sub:
				&"recarga": _recarga()
				&"libreta": _libreta()
				_: _mantenimiento()
		&"suministros":
			match sub:
				&"devolver": _devolver()
				&"historial": _historial()
				_: _comprar()
		&"personalizar": _personalizar()
		&"uniforme": _uniforme()
		&"pieza": _pieza()
	if modal != &"":
		_botones = {}
		_zonas = []
		_areas = []
		velo(0.72)
		match modal:
			&"ficha": _ficha_articulo()
			&"salida": _salida()
			&"informe": _informe()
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
	var o := _agarrado
	var directo := _celda_en(_donde)
	if not directo.is_empty() and not _es_vista(directo[0]):
		var a: Contenedor = directo[0]
		if a.ranura != &"":
			for z: Array in _zonas:
				if z[0] == a:
					draw_rect(z[3], VERDE if o.dato("ranura") == a.ranura else LED, false, 3)
		else:
			var sitio := _celda_en(_donde - _agarre + Vector2.ONE * _celda * 0.5)
			if not sitio.is_empty() and sitio[0] == a:
				var otro := a.en(directo[1])
				var va := a.cabe(o, sitio[1]) or (otro != null and otro != o and (otro.id == o.id and otro.cantidad < (o.dato("max") as int) or (otro.dentro != null and not otro.plegado) or (otro.caben() > 0 and o.tipo_de_caja() in otro.acepta())))
				var destino := Rect2((sitio[2] as Vector2) + Vector2(sitio[1] as Vector2i) * _celda, Vector2(o.medida()) * _celda)
				draw_rect(destino, Color(VERDE if va else LED, 0.24))
				draw_rect(destino, VERDE if va else LED, false, 3)
	var caja := Rect2(_donde - _agarre, Vector2(o.medida()) * _celda)
	draw_rect(caja, Color(0.2, 0.22, 0.23, 0.55))
	_foto(o, caja, 0.92)


# --- Entrada -------------------------------------------------------------------------------

func _entrada() -> void:
	# Sombra a los lados para leer bien, y el campamento limpio al centro
	for k in 12:
		draw_rect(Rect2(k * 46, 0, 46, size.y), Color(0.04, 0.05, 0.06, 0.60 * (1.0 - k / 12.0)))
	draw_rect(Rect2(0, 0, size.x, 84), Color(0.05, 0.06, 0.07, 0.82))
	draw_line(Vector2(0, 84), Vector2(size.x, 84), LINEA, 1)
	var m := _margen.x
	_texto_en("BASE DE OPERACIONES", Vector2(m, 30), 34, LETRA)
	_texto_en("Mirador • Cota %s m • Día %d • %s" % [miles(juego.hud.cota()), _c.dia(), _c.texto_hora()], Vector2(m, 64), 22, APAGADO)
	var x := size.x - m
	boton(&"sonido", Rect2(x - 72, 12, 72, 60))
	Iconos.parlante(self, Vector2(x - 36, 42), 18, HUESO if juego.con_sonido else Color(HUESO, 0.35), 2 if juego.con_sonido else 0)
	boton(&"reportes", Rect2(x - 154, 12, 72, 60))
	icono("tablero", Vector2(x - 118, 42), 19)
	_dinero(Vector2(x - 182, 42), 32)
	_texto(_clima(), Vector2(size.x * 0.5 + 40, 42), 25, HUESO)
	var alto := (size.y - 84 - 60) / MODULOS.size()
	for i in MODULOS.size():
		var d: Array = MODULOS[i]
		var caja := Rect2(m, 108 + i * alto, 400, alto - 14)
		boton(StringName("ir_" + d[0]), caja, "", _bajo == StringName("ir_" + d[0]))
		icono(d[3], Vector2(caja.position.x + 52, caja.get_center().y), 25)
		_texto_en(d[1], Vector2(caja.position.x + 104, caja.get_center().y - 16), 30, LETRA)
		_texto_en(d[2], Vector2(caja.position.x + 104, caja.get_center().y + 20), 22, APAGADO)
	# Estado del operador y DESPLEGAR
	var v := juego.vida
	var ancho := 440.0
	var caja := Rect2(x - ancho, size.y - 36 - 130 - 24 - 372, ancho, 372)
	panel(caja, 0.88)
	var y := caja.position.y + 34
	var inv := juego.inventario
	var kilos := inv.kilos()
	for f: Array in [["termometro", "Temp. corporal", "%s °C" % decimal(v.temperatura), v.color_temperatura()], ["cama", "Descanso", "%d %%" % roundi(v.descanso), Supervivencia.color_barra(v.descanso, LETRA)],
			["gota", "Agua", "%d %%" % roundi(v.agua), Supervivencia.color_barra(v.agua, LETRA)], ["muslo", "Comida", "%d %%" % roundi(v.comida), Supervivencia.color_barra(v.comida, LETRA)],
			["mochila", "Carga", "%s / %s kg" % [decimal(kilos), decimal(juego.inventario.limite())], VERDE if kilos <= inv.limite() * 0.85 else (AMBAR if kilos <= juego.inventario.limite() else LED)],
			["rifle", inv.puesto.nombre(), "%d / %d • %d de reserva" % [juego.cargador, inv.puesto.caben(), inv.balas()], LETRA if juego.cargador > 0 else LED]]:
		icono(f[0], Vector2(caja.position.x + 36, y), 15)
		_texto_en(f[1], Vector2(caja.position.x + 70, y), 25, APAGADO)
		_texto_der(f[2], Vector2(caja.end.x - 22, y), 25, f[3])
		y += 51
	draw_line(Vector2(caja.position.x + 20, y - 24), Vector2(caja.end.x - 20, y - 24), LINEA, 1)
	_texto_en("Encargo", Vector2(caja.position.x + 22, y + 4), 22, APAGADO)
	_texto_der(Operaciones.LISTA[_c.operacion].nombre, Vector2(caja.end.x - 22, y + 4), 27, NARANJA)
	_boton_desplegar(Rect2(x - ancho, size.y - 36 - 130, ancho, 130), &"desplegar")


func _boton_desplegar(caja: Rect2, id: StringName, texto := "DESPLEGAR") -> void:
	_botones[id] = caja
	draw_style_box(_borde(ROJO.lightened(0.12) if _bajo == id else ROJO, Color("b5483c"), 2, 4), caja)
	_texto(texto, caja.get_center(), mini(46, int(caja.size.y * 0.42)), LETRA)


func _clima() -> String:
	return "%s • VIENTO: %s m/s • %d °C" % ["LLUVIA" if _c.lluvia else "SIN LLUVIA", decimal(juego.clima.viento().length()), _c.grados + (9 if Operaciones.mapa(_c.operacion) == &"selva" else 0)]


# --- Personaje: equipamiento --------------------------------------------------------------------

const PESTANAS_PERSONAJE: Array = [[&"elegir", "Elegir personaje"], [&"rapido", "Equipar rápido"], [&"equipamiento", "Mochila y depósito"], [&"vida", "Vida"], [&"paquetes", "Paquetes"]]

func _pantalla_rapida() -> void:
	_rapido()
	cabecera("PERSONAJE", PESTANAS_PERSONAJE, &"rapido")


## [lo que hace, lo que cambia si juegas con él]
const PERSONAJES := {
	&"francotirador": ["Tira de lejos", "Acciona el cerrojo 10 % más rápido", "Van contigo el observador, el de la radio y el médico"],
	&"observador": ["Encuentra a los enemigos", "Los que tengas de frente se marcan solos en el mapa", "El tirador te cubre con su fusil hasta 420 m"],
	&"operador_radio": ["Sostiene la señal", "Llevas la radio grande: 25 puntos más de señal", "Llegas a la base desde sitios más bajos"],
	&"medico_campo": ["Mantiene a todos de pie", "Cuatro curas para ti o para el que caiga", "Levantas a un herido sin gastar botiquín"]}

## Los cuatro de la escuadra: juegas con uno y los otros van contigo.
func _elegir() -> void:
	velo(0.72)
	var m := _margen.x
	var hueco := 20.0
	var arriba := 108.0
	var w := (size.x - m * 2 - hueco * 3) / 4.0
	var h := size.y - arriba - 40.0
	for i in Escuadra.ROLES.size():
		var id: StringName = Escuadra.ROLES[i]
		var d: Dictionary = Retratos.CONTACTOS.filter(func(c: Dictionary) -> bool: return c.id == id)[0]
		var caja := Rect2(m + i * (w + hueco), arriba, w, h)
		var suyo := id == _c.personaje
		draw_style_box(_borde(Color(d.fondo as Color).darkened(0.62), NARANJA if suyo else LINEA, 4 if suyo else 1, 6), caja)
		for k in 8:
			draw_rect(Rect2(caja.position.x + 4, caja.position.y + 4 + k * h * 0.055, w - 8, h * 0.055), Color(d.fondo, 0.46 * (1.0 - k / 8.0)))
		var lado := minf(w - 16, h * 0.50)
		if retratos.fotos.has(id):
			draw_texture_rect(retratos.fotos[id], Rect2(caja.get_center().x - lado * 0.5, caja.position.y + 14, lado, lado), false)
		icono(d.icono, caja.position + Vector2(34, 36), 20)
		var y := caja.position.y + lado + 14.0
		for k in 4:
			draw_rect(Rect2(caja.position.x + 4, y - 18 * (4 - k), w - 8, 18), Color(0.03, 0.035, 0.04, 0.17 * (k + 1)))
		draw_rect(Rect2(caja.position.x + 4, y, w - 8, caja.end.y - y - 4), Color(0.045, 0.054, 0.062, 0.94))
		var x := caja.position.x + 22
		_texto_max_izq((Escuadra.NOMBRE[id] as String).to_upper() if id != &"francotirador" else "FRANCOTIRADOR", Vector2(x, y + 32), 34, NARANJA if suyo else LETRA, w - 40)
		_texto_max_izq("%s • %s" % [d.nombre, PERSONAJES[id][0].to_lower()], Vector2(x, y + 68), 23, APAGADO, w - 40)
		var fila := y + 112.0
		for texto: String in PERSONAJES[id].slice(1):
			draw_circle(Vector2(x + 5, fila), 4, NARANJA)
			fila = parrafo(texto, Vector2(x + 22, fila), w - 62, 23, LETRA) + 10
		boton(StringName("elige_" + id), Rect2(caja.position.x + 18, caja.end.y - 92, w - 36, 72), "JUEGAS CON ESTE" if suyo else "ELEGIR", suyo, 28)
	cabecera("PERSONAJE", PESTANAS_PERSONAJE, &"elegir")


## La misma lista que en el valle, junto al depósito.
func _equipamiento() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LISO)
	var m := _margen.x
	var abajo := size.y - 92.0
	var celda := (size.x - m * 2 - 250.0) / 15.0
	var ancho := celda * 7 + 114.0
	deposito(Rect2(m + ancho + 16, 104, size.x - m * 2 - ancho - 16, abajo - 104 - 8))
	_celda = celda
	var caja := Rect2(m, 104, ancho, abajo - 104 - 8)
	draw_rect(caja, LISO)
	_armar_lista(Rect2(caja.position.x + 92, caja.position.y + 70, celda * 7, caja.size.y - 78), celda)
	_areas.append([&"equipo", _caja_lista, _alto_lista])
	_dibujar_lista(LISO)
	draw_rect(caja, LINEA, false, 1)
	_riel(Rect2(caja.position.x + 8, caja.position.y + 72, 70, caja.size.y - 76))
	_dibujar_riel()
	var inv := juego.inventario
	var kilos := inv.kilos()
	_texto_en("%s / %s kg" % [decimal(kilos), decimal(inv.limite())], caja.position + Vector2(16, 34), 30, VERDE if kilos <= inv.limite() * 0.85 else (AMBAR if kilos <= inv.limite() else LED))
	boton(&"guardar_kit", Rect2(caja.end.x - 8 - 190 - 200, caja.position.y + 10, 190, 50), "Guardar paquete", false, 23)
	boton(&"vaciar", Rect2(caja.end.x - 8 - 190, caja.position.y + 10, 190, 50), "Vaciar equipo", false, 23)
	cabecera("PERSONAJE", PESTANAS_PERSONAJE, &"equipamiento")
	_acciones_abajo(abajo)


## Franja de abajo: qué es lo elegido y qué se puede hacer con ello.
func _acciones_abajo(y: float) -> void:
	var m := _margen.x
	if elegido == null:
		_texto_en("Toca algo para ver qué hacer. Arrástralo para moverlo; en el depósito, sostenlo un momento.", Vector2(m, y + 40), 25, APAGADO)
		return
	var o := elegido
	draw_style_box(_borde(Color(0.13, 0.15, 0.165, 1), LINEA), Rect2(m, y, 76, 76))
	_foto_en(StringName(String(o.id) + ("_plegado" if o.plegado else "")), Rect2(m + 4, y + 4, 68, 68))
	_texto_en(o.nombre(), Vector2(m + 92, y + 22), 28, LETRA)
	var detalle := "%d×%d • %s kg" % [o.medida().x, o.medida().y, _centesimas(o.kilos())]
	if o.caben() > 0 and o.balas > 0:
		detalle += " • sale %s" % Objeto.BALAS[o.tiros.back()].nombre
	elif o.tipo_de_caja() != &"":
		detalle += " • %s" % Objeto.BALAS[o.tipo_de_caja()].hace
	elif o.dato("hace_ver") != null or o.dato("hace") != null:
		detalle += " • %s" % (o.dato("hace_ver") if o.dato("hace_ver") != null else o.dato("hace"))
	_texto_en(detalle, Vector2(m + 92, y + 56), 23, APAGADO)
	var lista := _acciones_de(o)
	var ancho := 158.0
	var x := size.x - m - lista.size() * (ancho + 10) + 10
	for a: StringName in lista:
		boton(StringName("hacer_" + a), Rect2(x, y + 6, ancho, 64), ACCIONES_BASE.get(a, ACCIONES.get(a, "")), a in [&"llevar", &"poner"], 24)
		x += ancho + 10


const ACCIONES_BASE := {&"llevar": "LLEVAR", &"dejar": "AL DEPÓSITO", &"separar": "SEPARAR", &"favorito": "FAVORITO"}

func _acciones_de(o: Objeto) -> Array[StringName]:
	var en := juego.inventario.contenedor_de(o)
	var a := o.acciones()
	for sobra: StringName in [&"soltar", &"guardar", &"abrir", &"fijar"]:
		a.erase(sobra)
	if en == _c.deposito:
		if a.size() < 4:
			a.push_front(&"llevar")
		a.erase(&"girar")
	else:
		if en != null and en.ranura != &"":
			a.erase(&"poner")
			a.erase(&"al_frente" if en == juego.inventario.frente else &"a_la_espalda")
		if en != juego.inventario.arnes:
			a.append(&"dejar")
	if o.cantidad > 1:
		a.append(&"separar")
	return a


func hacer(accion: StringName) -> void:
	var inv := juego.inventario
	var o := elegido
	if o == null:
		return
	match accion:
		&"llevar":
			var de := inv.contenedor_de(o)
			if inv.guardar(o):
				de.quitar(o)
				elegido = null
				avisar("Va en tu equipo", VERDE)
			else:
				avisar(SIN_SITIO + " en tu equipo", LED)
		&"dejar":
			if al_deposito(o):
				elegido = null
		&"separar":
			_separar(o)
		&"cargar":
			cargando = null
			ir(&"armero", &"recarga")
			cargando = o
		&"usar":
			if juego.usar(o) and o.cantidad <= 0:
				elegido = null
			avisar(juego.hud.aviso, VERDE if juego.ultimo_uso else LETRA)
		_:
			super(accion)


## Parte la pila en dos: la mitad queda aparte.
func _separar(o: Objeto) -> void:
	var c := juego.inventario.contenedor_de(o)
	var mitad := Objeto.nuevo(o.id, o.cantidad / 2)
	mitad.estado = o.estado
	var donde := c.hueco(mitad)
	if donde.x < 0:
		avisar(SIN_SITIO + " para separarlo", LED)
		return
	o.cantidad -= mitad.cantidad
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
				avisar(juego.hud.aviso, VERDE if juego.ultimo_uso else LETRA)
				return
	avisar("No te queda nada de eso: pídelo en SUMINISTROS", AMBAR)


# --- Personaje: paquetes ------------------------------------------------------------------------------

func _paquetes() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LISO)
	var m := _margen.x
	var dentro := Rect2(m, 196, size.x - m * 2 - 12, size.y - 196 - 40)
	var sube := lista(&"paquetes", dentro, _c.kits.size() * 150.0)
	for i in _c.kits.size():
		var kit: Dictionary = _c.kits[i]
		var caja := Rect2(m, dentro.position.y + i * 150 - sube, dentro.size.x, 136)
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
		_texto("Aún no guardas ningún paquete. Arma tu equipo y toca GUARDAR LO QUE LLEVO.", dentro.get_center(), 30, APAGADO)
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
	var faltan := _c.equipar_kit(_c.kits[i])
	vestir()
	avisar("Equipado: %s" % _c.kits[i].nombre if faltan.is_empty() else "Equipado, pero faltan %d cosas" % faltan.size(), VERDE if faltan.is_empty() else AMBAR)
	elegido = null


# --- Contactos ---------------------------------------------------------------------------------------------

func _contactos() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LISO)
	var m := _margen.x
	var ancho_det := 470.0
	var hueco := 18.0
	var w := (size.x - m * 2 - ancho_det - hueco * 3) / 3.0
	var filas := ceili(Retratos.CONTACTOS.size() / 3.0)
	var h := (size.y - 108 - 36 - hueco * (filas - 1)) / filas
	var hechas: int = _c.confianza.get(&"mando", 0)
	for i in Retratos.CONTACTOS.size():
		var d: Dictionary = Retratos.CONTACTOS[i]
		var caja := Rect2(m + (i % 3) * (w + hueco), 108 + (i / 3) * (h + hueco), w, h)
		var cerrado: bool = hechas < d.get("pide", 0)
		_botones[StringName("contacto_" + d.id)] = caja
		draw_style_box(_borde(Color(d.fondo as Color).darkened(0.45), LINEA, 1), caja)
		for k in 6:
			draw_rect(Rect2(caja.position.x + 1, caja.position.y + 1 + k * h * 0.09, w - 2, h * 0.09), Color(d.fondo, 0.42 * (1.0 - k / 6.0)))
		if retratos.fotos.has(d.id):
			var foto: Texture2D = retratos.fotos[d.id]
			var lado := minf(h - 2, w * 0.62)
			draw_texture_rect(foto, Rect2(caja.position.x + 4, caja.end.y - lado - 1, lado, lado), false, Color(0.35, 0.37, 0.40) if cerrado else Color.WHITE)
		for k in 5:
			draw_rect(Rect2(caja.position.x + 1, caja.end.y - 20 * (5 - k) - 1, w - 2, 20), Color(0.03, 0.035, 0.04, 0.16 * (k + 1)))
		icono(d.icono, Vector2(caja.end.x - 40, caja.position.y + 42), 22)
		_texto_max_der(d.nombre, caja.end - Vector2(18, 58), 31, LETRA if not cerrado else APAGADO, w * 0.62)
		_texto_max_der(d.rol, caja.end - Vector2(18, 24), 23, APAGADO, w * 0.66)
		if d.get("escuadra", false):
			_texto_der("ERES TÚ" if d.id == _c.personaje else ("VA CONTIGO" if d.id in _c.escuadra else "SE QUEDA"), Vector2(caja.end.x - 78, caja.position.y + 42), 22, NARANJA if d.id == _c.personaje else (VERDE if d.id in _c.escuadra else APAGADO), true)
		elif d.id in _c.favoritos:
			Iconos.estrella(self, caja.position + Vector2(28, 28), 13, DORADO)
		if d.id == contacto:
			draw_style_box(_borde(Color(0, 0, 0, 0), NARANJA, 3), caja)
	# A la derecha, qué ofrece
	var det := Rect2(size.x - m - ancho_det, 108, ancho_det, size.y - 108 - 36)
	panel(det, 1.0)
	var quien: Dictionary = Retratos.CONTACTOS.filter(func(d: Dictionary) -> bool: return d.id == contacto)[0]
	var x := det.position.x + 28
	var y := det.position.y + 44
	_texto_en(quien.nombre, Vector2(x, y), 36, LETRA)
	boton(&"contacto_favorito", Rect2(det.end.x - 76, det.position.y + 14, 62, 60))
	Iconos.estrella(self, Vector2(det.end.x - 45, det.position.y + 44), 17, DORADO if contacto in _c.favoritos else HUESO, contacto in _c.favoritos)
	_texto_en(quien.rol, Vector2(x, y + 40), 25, APAGADO)
	y += 92
	_texto_en("Confianza", Vector2(x, y), 24, APAGADO)
	for k in 5:
		draw_rect(Rect2(x + 140 + k * 44, y - 6, 36, 12), AMBAR if k < _c.confianza.get(contacto, 0) else Color(1, 1, 1, 0.12))
	y += 54
	var ofrece := _ofrece(contacto)
	y = parrafo(ofrece[0], Vector2(x, y), ancho_det - 56, 26, LETRA) + 20
	for b: Array in ofrece[1]:
		boton(b[0], Rect2(x, y, ancho_det - 56, 78), b[1], b[2], 27)
		y += 92
	cabecera("CONTACTOS")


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
			return ["Cura heridas y torceduras aquí mismo, y surte botiquines, vendas y torniquetes.", [[&"curar", "CURACIÓN COMPLETA • %s" % miles(_precio_cura()), true], [&"surtir_medicina", "VER MEDICINAS", false]]]
		&"intendente":
			return ["Placas, cascos, mochilas y ropa de abrigo. Una placa rota no protege: devuélvela y pide otra.", [[&"surtir_equipo", "VER EQUIPO", true], [&"ir_personaje", "MI EQUIPO", false]]]
		&"armero":
			return ["Mantiene el rifle. Con el cañón muy sucio el cerrojo se traba, y seco va más lento.", [[&"ir_armero", "IR AL TALLER", true], [&"surtir_municion", "VER MUNICIÓN", false]]]
		&"intel":
			var o := _c.oferta()
			return ["Consigue un artículo rebajado que cambia cada día. Hoy: %s, 30 %% menos." % Objeto.CATALOGO[o].nombre, [[&"ver_oferta", "VER LA OFERTA", true]]]
		&"apoyo":
			return ["Deja un alijo con agua, 20 balas y una placa junto al camino, a medio valle. Espera hasta tu próxima salida." if not _c.alijo else "El alijo ya está en camino. Lo verás marcado en el mapa al salir.",
				[[&"alijo", "ENVIAR ALIJO • 900", true]] if not _c.alijo else []]
		&"temporada":
			return ["Ropa según el clima. Ahora hay %d °C y %s." % [_c.grados, "llueve" if _c.lluvia else "no llueve"], [[&"ir_uniforme", "ELEGIR ROPA", true]]]
	if quien == _c.personaje:
		return ["Juegas con este personaje. Para cambiarlo, ve a PERSONAJE.", [[&"ir_elegir", "ELEGIR PERSONAJE", true]]]
	if quien in Escuadra.ROLES:
		var va: bool = quien in _c.escuadra
		return [{&"francotirador": "Lleva un fusil de largo alcance: si los descubren, tira hasta 420 m y falla menos.",
			&"observador": "Camina a tu lado. Marca a los talibanes que ve, te dice a cuántos metros están y te avisa si uno viene por detrás. Si los descubren, dispara.",
			&"operador_radio": "Lleva la radio grande: cerca de él la señal sube 25 puntos y llegas a Charlie Bravo desde sitios más bajos. Si cae, la pierdes hasta que lo curen.",
			&"medico_campo": "Cuida la espalda. Tiene cuatro curas por salida para ti o para el resto: +45 % de vida, limpia heridas y quita torceduras."}[quien],
			[[&"en_escuadra", "VA CONTIGO: SÍ" if va else "VA CONTIGO: NO", va]]]
	var pide := 6
	return ["Se une cuando cumplas %d encargos con talibanes. Llevas %d. Lo que hará todavía no está en el juego." % [pide, _c.confianza.get(&"mando", 0)], []]


func _precio_cura() -> int:
	var v := juego.vida
	return roundi((100.0 - v.salud) * 6.0 + v.torcedura * 3.0 + v.sangra.size() * 40.0)


# --- Operaciones ---------------------------------------------------------------------------------------------

const PESTANAS_OPERACIONES: Array = [[&"encargos", "Encargos"], [&"misiones", "Misiones"]]
const MAPAS: Array = [[&"valle", "AFGANISTÁN", "Valle abierto: tiros de 400 a 2000 m"], [&"selva", "AMAZONAS", "Selva cerrada: calor, lluvia y tiros de hasta 300 m"]]

func _operaciones() -> void:
	velo(0.80)
	var m := _margen.x
	var lado := size.y - 108 - 36.0
	var mapa := Rect2(m, 108, minf(lado, size.x * 0.42), lado)
	panel(mapa, 1.0)
	_mapa_mision(mapa.grow(-10))
	var x := mapa.end.x + 26
	var ancho := size.x - m - x
	# Primero el lugar, después el encargo
	var aqui := Operaciones.mapa(_c.operacion)
	var medio := (ancho - 14) * 0.5
	for i in 2:
		var caja := Rect2(x + i * (medio + 14), 108, medio, 92)
		boton(StringName("mapa_" + MAPAS[i][0]), caja, "", MAPAS[i][0] == aqui)
		_texto_en(MAPAS[i][1], caja.position + Vector2(24, 32), 32, NARANJA if MAPAS[i][0] == aqui else LETRA)
		_texto_max_izq(MAPAS[i][2], caja.position + Vector2(24, 68), 22, APAGADO, medio - 40)
	var ids := Operaciones.LISTA.keys().filter(func(id: StringName) -> bool: return Operaciones.mapa(id) == aqui)
	var h := minf(190.0, (lado - 104 - 106 - 14 * ids.size()) / ids.size())
	for i in ids.size():
		var id: StringName = ids[i]
		var d: Dictionary = Operaciones.LISTA[id]
		var caja := Rect2(x, 214 + i * (h + 14), ancho, h)
		boton(StringName("operacion_" + id), caja, "", id == _c.operacion)
		_texto_en(d.nombre, caja.position + Vector2(24, 28), 30, LETRA)
		_texto_en(d.tipo, caja.position + Vector2(34 + _ancho(d.nombre, 30), 29), 22, NARANJA if id == _c.operacion else APAGADO)
		_texto_der("%s%s" % [miles(d.pago), " por placa" if d.por_uno else ""], Vector2(caja.end.x - 24, caja.position.y + 30), 28, VERDE)
		_texto_der("Sin enemigos" if not d.guardias else ("30 contrabandistas" if aqui == &"selva" else "Unos 50 talibanes" + (" • de noche" if d.has("noche") else "")), Vector2(caja.end.x - 24, caja.position.y + 62), 21, APAGADO)
		parrafo(d.texto, caja.position + Vector2(24, 68), ancho - 330, 22, LETRA, 1.24)
	if aqui == &"selva":
		_equipo_para_la_selva(Rect2(x, 214 + ids.size() * (h + 14) + 8, ancho, 210))
	var abajo := Rect2(x, size.y - 36 - 90, ancho, 90)
	_texto_en("%s • %s" % [_c.texto_hora(), _clima()], Vector2(x, abajo.get_center().y), 22, APAGADO)
	_boton_desplegar(Rect2(abajo.end.x - 280, abajo.position.y, 280, 90), &"desplegar")
	cabecera("OPERACIONES", PESTANAS_OPERACIONES, &"encargos")


## Lo que conviene llevar ahí, y si ya lo tienes puesto.
func _equipo_para_la_selva(caja: Rect2) -> void:
	var inv := juego.inventario
	panel(caja, 0.9)
	_texto_en("Conviene llevar", caja.position + Vector2(24, 32), 27, LETRA)
	var capa := inv.capa.objetos[0] if not inv.capa.objetos.is_empty() else null
	var filas: Array = [["Traje ghillie de selva", capa != null and capa.dato("bioma") == &"selva"], ["Arma corta o fusil", not inv.colgada.objetos.is_empty() or not inv.pistolera.objetos.is_empty()],
		["Purificador para el agua del río", inv.cuantos(&"purificador") > 0], ["Torniquete y vendas", inv.cuantos(&"torniquete") > 0 and inv.cuantos(&"venda") > 0],
		["Pilas AA: hay poca señal", inv.cuantos(&"pila_aa") > 0], ["Menos del 60 % de carga", inv.carga() < 0.6]]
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
		_texto_der("+%s" % miles(d[5]), Vector2(caja.end.x - 24, caja.position.y + 34), 29, VERDE if not cobrada else APAGADO)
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


var _mapa_selva: ImageTexture

func _mapa_mision(caja: Rect2) -> void:
	if _mapa == null:
		_mapa = _hacer_mapa()
	var selva := Operaciones.mapa(_c.operacion) == &"selva"
	if selva and _mapa_selva == null:
		_mapa_selva = Mundo.hacer_mapa(Selva.datos(), true)
	var dibujo := _mapa_selva if selva else _mapa
	# Solo el centro del valle, donde pasa todo
	var noche: bool = _c.operacion == &"infiltrar"
	var medio := 2750.0 if noche else (560.0 if selva else 1250.0)
	var medio_z := 1060.0 if noche else (700.0 if selva else 0.0)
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
	if selva:
		marcas.append_array([[Selva.CAMPO, "Campamento", LED], [Selva.MUELLE, "Muelle", LED]])
	elif hay:
		marcas.append([Vector2(-190, 120), "Aldea", LED])
		if noche:
			marcas.append_array([[Operaciones.ATERRIZAJE, "Aterrizaje", LETRA], [Operaciones.PUNTO_DE_TIRO, "Punto de tiro, 2 km", NARANJA], [Operaciones.JEFE, "Objetivo", LED]])
		else:
			marcas.append([Vector2(Mundo.camino(480.0) + 12, 480), "Camino", LED])
	else:
		for b in juego.blancos:
			marcas.append([Vector2(b.position.x, b.position.z), "", LETRA])
	if _c.operacion == &"recuperar":
		marcas.append([Vector2(-118, 262), "Radio", DORADO])
	if _c.alijo:
		marcas.append([Vector2(182, 768) if selva else Vector2(Mundo.camino(700.0) - 14, 700), "Alijo", DORADO])
	for mk: Array in marcas:
		var p: Vector2 = a.call(mk[0].x, mk[0].y)
		draw_circle(p, 11, NEGRO)
		draw_circle(p, 8, mk[2])
		if mk[1] != "":
			_texto_en(mk[1], p + Vector2(18, 0), 25, LETRA, true)
	_texto("N", Vector2(caja.get_center().x, caja.position.y + 22), 28, LETRA, true)


## Lo que de verdad te puede arruinar la salida.
func _alertas() -> Array[String]:
	var inv := juego.inventario
	var v := juego.vida
	var a: Array[String] = []
	var kilos := inv.kilos()
	if juego.cargador == 0 and inv.balas() == 0:
		a.append("Rifle sin munición")
	elif juego.cargador == 0:
		a.append("El cargador del rifle está vacío")
	for arma: StringName in [&"pistola", &"larga"]:
		var o := inv.cargado(arma)
		if o != null and o.balas + inv.balas(arma) == 0:
			a.append("%s sin balas" % o.nombre())
	if inv.cuantos(&"agua") + inv.cuantos(&"botella") == 0:
		a.append("Sin agua")
	if inv.visor.objetos.is_empty():
		a.append("Sin telémetro")
	elif v.pila < 20.0 and inv.cuantos(&"pila") == 0:
		a.append("Sin pilas para el telémetro")
	if Operaciones.LISTA[_c.operacion].has("noche"):
		if inv.nocturnas.objetos.is_empty():
			a.append("Sin gafas nocturnas")
		elif not Inventario.en_ranura(inv.cabeza) in Inventario.CON_MONTURA:
			a.append("Tu casco no tiene montura para las gafas nocturnas")
	if kilos > juego.inventario.limite():
		a.append("Pasas de %s kg: puedes salir, pero no correrás" % decimal(inv.limite()))
	elif kilos > inv.limite() * 0.85:
		a.append("Vas pesado: %s kg" % decimal(kilos))
	if Operaciones.LISTA[_c.operacion].guardias:
		for c: Contenedor in [inv.frente, inv.espalda]:
			if c.objetos.is_empty():
				a.append("Sin %s" % c.nombre.to_lower())
			elif c.objetos[0].estado <= 0.0:
				a.append("%s rota" % c.nombre)
	if v.salud < 60.0:
		a.append("Estás herido: vida al %d %%" % roundi(v.salud))
	if v.descanso < 30.0:
		a.append("Te falta sueño")
	if _c.canon < 30.0:
		a.append("El cañón está sucio y se puede trabar")
	return a


func _marco_modal(medida: Vector2, titulo: String) -> Rect2:
	var marco := Rect2((size - medida) * 0.5, medida)
	draw_style_box(_borde(Color(0.075, 0.09, 0.105, 0.99), Color(NARANJA, 0.7), 2, 6), marco)
	_texto_en(titulo, marco.position + Vector2(36, 46), 36, LETRA)
	draw_line(marco.position + Vector2(0, 84), marco.position + Vector2(medida.x, 84), LINEA, 1)
	return marco


func _salida() -> void:
	var alertas := _alertas()
	var marco := _marco_modal(Vector2(1120, 640), "RESUMEN DE SALIDA")
	var d: Dictionary = Operaciones.LISTA[_c.operacion]
	var inv := juego.inventario
	var x := marco.position.x + 36
	var y := marco.position.y + 126
	for f: Array in [["Encargo", d.nombre], ["Peso", "%s / %s kg" % [decimal(inv.kilos()), decimal(juego.inventario.limite())]], ["Munición", "%d en el rifle, %d de reserva" % [juego.cargador, inv.balas()]],
			["Hora", "Día %d, %s" % [_c.dia(), _c.texto_hora()]], ["Clima", "%s, %d °C" % ["Lluvia ligera" if _c.lluvia else "Sin lluvia", _c.grados]], ["Escuadra", "Vas solo" if _c.escuadra.is_empty() or not d.guardias else "Tú (%s) y %d más" % [(Escuadra.NOMBRE[_c.personaje] as String).to_lower(), _c.escuadra.size()]], ["Camuflaje", _c.vestuario.texto_camuflaje(&"noche" if _c.es_noche() else &"arido")], ["Vida", "%d %%" % roundi(juego.vida.salud)]]:
		_texto_en(f[0], Vector2(x, y), 26, APAGADO)
		_texto_en(f[1], Vector2(x + 150, y), 27, LETRA)
		y += 50
	x = marco.position.x + 600
	y = marco.position.y + 126
	_texto_en("Antes de salir" if not alertas.is_empty() else "Todo en orden", Vector2(x, y), 28, AMBAR if not alertas.is_empty() else VERDE)
	y += 48
	for a in alertas.slice(0, 7):
		draw_colored_polygon(PackedVector2Array([Vector2(x, y + 9), Vector2(x + 22, y + 9), Vector2(x + 11, y - 11)]), AMBAR)
		_texto_max_izq(a, Vector2(x + 36, y), 25, LETRA, 450)
		y += 44
	boton(&"cerrar_modal", Rect2(marco.position.x + 36, marco.end.y - 118, 260, 86), "VOLVER", false, 28)
	boton(&"ir_personaje", Rect2(marco.position.x + 312, marco.end.y - 118, 320, 86), "EQUIPAMIENTO", false, 28)
	_boton_desplegar(Rect2(marco.end.x - 36 - 400, marco.end.y - 118, 400, 86), &"confirmar", "DESPLEGAR" if alertas.is_empty() else "SALIR IGUAL")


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
		for f: Array in [["Objetivo", i.avance], ["Disparos", "%d, con %d impactos" % [i.disparos, i.impactos]], ["Te descubrieron", "Sí" if i.descubierto else "No"], ["Confirmó Charlie Bravo", "%d abatidos  •  +%s" % [i.get("reportados", 0), miles(i.get("por_reportes", 0))]], ["En el valle", "%d min" % i.minutos], ["Pago", "+%s" % miles(i.pago)], ["Perdiste", "%d cosa%s que recogiste" % [i.get("perdido", 0), "" if i.get("perdido", 0) == 1 else "s"]]].filter(func(f: Array) -> bool: return f[0] != "Perdiste" or i.get("perdido", 0) > 0):
			_texto_en(f[0], Vector2(marco.position.x + 36, y), 27, APAGADO)
			_texto_der(f[1], Vector2(marco.end.x - 36, y), 28, VERDE if f[0] == "Pago" and i.pago > 0 else LETRA)
			y += 48
	boton(&"cerrar_modal", Rect2(marco.get_center().x - 180, marco.end.y - 112, 360, 82), "ENTENDIDO", true, 29)


# --- Armero -----------------------------------------------------------------------------------------------------

const PESTANAS_ARMERO: Array = [[&"mantenimiento", "Mantenimiento"], [&"recarga", "Recarga"], [&"libreta", "Libreta"]]

func _mantenimiento() -> void:
	var camp := juego.campamento
	for n: Array in [["Acción • Lubricación: %d %%" % roundi(_c.cerrojo), Vector3(-0.03, 0.33, 0.012), Vector2(-250, -110), _c.cerrojo], ["Mira • Cero: 100 m", Vector3(0, 0.20, 0.125), Vector2(60, -120), 100.0],
			["Supresor • Desgaste: %d %%" % roundi(_c.supresor), Vector3(0, -0.69, 0.02), Vector2(-90, -170), 100.0 - _c.supresor], ["Cañón • Limpieza: %d %%" % roundi(_c.canon), Vector3(0, -0.40, -0.01), Vector2(30, 110), _c.canon]]:
		var p := camp.en_rifle(n[1])
		var fin: Vector2 = p + (n[2] as Vector2)
		var ancho := _ancho(n[0], 26) + 36
		var caja := Rect2(fin - Vector2(ancho * 0.5, 26), Vector2(ancho, 52))
		draw_line(p, Vector2(clampf(p.x, caja.position.x + 12, caja.end.x - 12), caja.end.y if fin.y < p.y else caja.position.y), Color(LETRA, 0.6), 2, true)
		draw_circle(p, 5, LETRA)
		panel(caja, 0.94)
		_texto(n[0], caja.get_center(), 26, LETRA if n[3] > 50.0 else (AMBAR if n[3] > 30.0 else LED))
	var der := Rect2(size.x - _margen.x - 400, 170, 400, 700)
	panel(der, 0.95)
	var x := der.position.x + 28
	var y := der.position.y + 40
	_texto_en("MANTENIMIENTO", Vector2(x, y), 32, LETRA)
	draw_line(Vector2(x, y + 30), Vector2(der.end.x - 28, y + 30), LINEA, 1)
	_texto_en(juego.inventario.puesto.nombre().to_upper(), Vector2(x, y + 72), 28, LETRA)
	var lento := 1.0 + 0.8 * maxf(0.0, (50.0 - _c.cerrojo) / 50.0)
	_texto_en("Cerrojo: %s s por tiro" % decimal((Armeria.ARMAS[juego.inventario.puesto.id].cada as float) * lento), Vector2(x, y + 114), 25, APAGADO if lento < 1.05 else AMBAR)
	_texto_en("Se puede trabar" if _c.canon < 30.0 else "No se traba", Vector2(x, y + 150), 25, AMBAR if _c.canon < 30.0 else APAGADO)
	draw_line(Vector2(x, y + 184), Vector2(der.end.x - 28, y + 184), LINEA, 1)
	var hay := {}
	for o in juego.inventario.a_mano():
		hay[o.id] = hay.get(o.id, 0) + o.cantidad
	_texto_en("Kit de limpieza ×%d" % hay.get(&"kit_limpieza", 0), Vector2(x, y + 222), 25, LETRA if hay.get(&"kit_limpieza", 0) > 0 else LED)
	_texto_en("Pilas telémetro ×%d (carga %d %%)" % [hay.get(&"pila", 0), roundi(juego.vida.pila)], Vector2(x, y + 260), 25, LETRA)
	y += 306
	for b: Array in [[&"limpiar", "Limpiar cañón y cerrojo", true], [&"cambiar_pila", "Cambiar pila del telémetro", false], [&"cambiar_placas", "Cambiar placas del chaleco", false], [&"sub_libreta", "Abrir libreta", false]]:
		boton(b[0], Rect2(x, y, der.size.x - 56, 70), b[1], b[2], 26)
		y += 84
	cabecera("ARMERO / TALLER", PESTANAS_ARMERO, &"mantenimiento")


func _limpiar() -> void:
	if _c.canon > 97.0 and _c.cerrojo > 97.0:
		avisar("El rifle ya está limpio")
		return
	if not juego.inventario.gastar(&"kit_limpieza"):
		avisar("No te quedan kits de limpieza: pide uno", AMBAR)
		return
	empezar("Limpiando el rifle", 3.0, func() -> void:
		_c.canon = 100.0
		_c.cerrojo = 100.0
		_c.pasar(25)
		juego.sonar(&"cerrojo", -6.0)
		avisar("Rifle limpio y aceitado", VERDE))


func _marco_cargador() -> Rect2:
	return Rect2(Vector2(size.x - _margen.x - 640, 150), Vector2(620, 690))


func _recarga() -> void:
	velo(0.78)
	var m := _margen.x
	var todos := _cargadores()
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
		_foto_en(o.id, Rect2(caja.position + Vector2(12, 24), Vector2(100, 144)))
		var donde := o.nombre() if juego.inventario.contenedor_de(o) in juego.inventario.ranuras() else "%s • %s" % [o.nombre().trim_prefix("Cargador "), "depósito" if _c.deposito.objetos.has(o) else "contigo"]
		_texto_max_izq(donde, caja.position + Vector2(126, 32), 24, NARANJA if i == 0 or o.es_arma() else APAGADO, w - 134)
		_texto_en("%d / %d" % [o.balas, o.caben()], caja.position + Vector2(126, 68), 30, LED if o.balas == 0 else LETRA)
		if o.caben() > 6:
			_barrita(Rect2(caja.position + Vector2(126, 100), Vector2(w - 146, 8)), 100.0 * o.balas / o.caben(), DORADO)
			_texto_max_izq(Objeto.BALAS[o.acepta()[0]].nombre, caja.position + Vector2(126, 134), 22, APAGADO, w - 134)
			continue
		for k in o.balas:
			_bala_acostada(Rect2(caja.position + Vector2(126, 184 - (k + 1) * 19), Vector2(minf(w - 146, 100), 14)), Objeto.BALAS[o.tiros[k]].punta)
	# Lo que asoma por encima y por debajo de la lista
	draw_rect(Rect2(m - 4, 84, ancho + 8, dentro.position.y - 88), Color(0.06, 0.07, 0.08, 0.96))
	_texto_en("Cargadores", Vector2(m, 134), 32, LETRA)
	draw_rect(Rect2(m - 4, dentro.end.y, ancho + 8, size.y - dentro.end.y), Color(0.06, 0.07, 0.08, 0.96))
	parrafo("Las balas sueltas salen del depósito y de tu mochila. Mezcla los tipos como quieras: sale primero la última que entró.", Vector2(m, size.y - 92), ancho, 24)
	_ubicar_cargador()
	_botones.erase(&"cargador_x")
	_botones[&"cargador_x"] = Rect2(-500, -500, 1, 1)
	_dibujar_cargador()
	cabecera("ARMERO / TALLER", PESTANAS_ARMERO, &"recarga")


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
	cabecera("ARMERO / TALLER", PESTANAS_ARMERO, &"libreta")


# --- Suministros ----------------------------------------------------------------------------------------------------

const PESTANAS_SUMINISTROS: Array = [[&"comprar", "Solicitar"], [&"devolver", "Devolver"], [&"historial", "Historial"]]

func _comprar() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LISO)
	var m := _margen.x
	var izq := 300.0
	var dentro := Rect2(m + izq + 20, 204, size.x - m * 2 - izq - 32, size.y - 204 - 36)
	var ids := _articulos()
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
		_foto_en(id, Rect2(caja.position + Vector2(40, 24), Vector2(w - 80, h - 140)))
		_botones[StringName("favorito_" + id)] = Rect2(caja.position, Vector2(68, 64))
		_recortes[StringName("favorito_" + id)] = dentro
		Iconos.estrella(self, caja.position + Vector2(34, 34), 16, DORADO if id in _c.favoritos else Color(HUESO, 0.6), id in _c.favoritos)
		if id == _c.oferta():
			_texto_der("−30 %", caja.position + Vector2(w - 18, 30), 26, VERDE)
		_texto_max_izq(d.nombre, Vector2(caja.position.x + 18, caja.end.y - 92), 28, LETRA, w - 36)
		var dice := _dato_de_tarjeta(id)
		if dice != "":
			_texto_der(dice, Vector2(caja.end.x - 18, caja.end.y - 124), 22, HUESO, true)
		draw_line(Vector2(caja.position.x + 18, caja.end.y - 66), Vector2(caja.end.x - 18, caja.end.y - 66), LINEA, 1)
		Iconos.billete(self, Vector2(caja.position.x + 38, caja.end.y - 34), 16)
		_texto_en(miles(_c.precio(id)), Vector2(caja.position.x + 68, caja.end.y - 34), 28, LETRA if _c.presupuesto >= _c.precio(id) else LED)
		var peso: float = d.kilos if Campana.lote(id) == 1 else Campana.lote(id) * Objeto.peso_bala(Objeto.nuevo(id).tipo_de_caja())
		_texto_der("%s kg%s" % [_centesimas(peso), " • ×%d" % Campana.lote(id) if Campana.lote(id) > 1 else ""], Vector2(caja.end.x - 18, caja.end.y - 34), 23, APAGADO)
	tapar(dentro)
	if ids.is_empty():
		_texto("Nada con ese nombre", dentro.get_center(), 30, APAGADO)
	_busca.visible = modal == &""
	_busca.position = Vector2(m, 108)
	_busca.size = Vector2(size.x - m * 2 - 262, 72)
	boton(&"buscar", Rect2(size.x - m - 246, 108, 246, 72), "Buscar objetos", false, 27)
	var estantes := Rect2(m, 204, izq, size.y - 204 - 36)
	var baja := lista(&"categorias", estantes, CATEGORIAS.size() * 80.0)
	for i in CATEGORIAS.size():
		var c: Array = CATEGORIAS[i]
		var caja := Rect2(m, 204 + i * 80 - baja, izq, 70)
		if caja.end.y < estantes.position.y or caja.position.y > estantes.end.y:
			continue
		boton(StringName("categoria_" + c[0]), caja, "", c[0] == categoria)
		_recortes[StringName("categoria_" + c[0])] = estantes
		_texto_max_izq(c[1], Vector2(caja.position.x + 18, caja.get_center().y), 26, NARANJA if c[0] == categoria else LETRA, izq - 34)
	tapar(estantes)
	cabecera("SUMINISTROS", PESTANAS_SUMINISTROS, &"comprar")


## Lo que decide una compra, a la vista: calibre y balas, montura, kilos que aguanta o energía.
func _dato_de_tarjeta(id: StringName) -> String:
	var d: Dictionary = Objeto.CATALOGO[id]
	var o := Objeto.nuevo(id)
	if o.es_arma() and o.caben() > 0:
		return "%s • %d balas" % [Armeria.modos(id), o.caben()]
	if o.es_cargador():
		return "Lleva %d balas" % o.caben()
	if d.get("ranura") == &"cabeza":
		return "Con montura NVG" if id in Inventario.CON_MONTURA else "Sin montura NVG"
	if d.has("limite"):
		return "Hasta %s kg" % decimal(d.limite)
	if d.has("vatios"):
		return "%s W" % decimal(d.vatios)
	if d.has("wh"):
		return "%s Wh" % decimal(d.wh)
	return ""


func _articulos() -> Array:
	var texto := _busca.text.strip_edges().to_lower()
	return Campana.PRECIO.keys().filter(func(id: StringName) -> bool:
		if texto != "":
			return texto in (Objeto.CATALOGO[id].nombre as String).to_lower()
		if categoria == &"favorito":
			return id in _c.favoritos
		return categoria == &"todo" or Objeto.nuevo(id).seccion() == categoria)


func _ficha_articulo() -> void:
	var d: Dictionary = Objeto.CATALOGO[articulo]
	var o := Objeto.nuevo(articulo, Campana.lote(articulo))
	var marco := _marco_modal(Vector2(1080, 680), d.nombre)
	var foto := Rect2(marco.position + Vector2(36, 116), Vector2(360, 330))
	draw_style_box(_borde(Color(0.055, 0.066, 0.076, 1), LINEA), foto)
	_foto_en(articulo, foto.grow(-24))
	var x := marco.position.x + 436
	var y := marco.position.y + 140
	var tiene := 0
	for p in juego.inventario.a_mano():
		if p.id == articulo:
			tiene += p.cantidad
	var filas: Array = [["Precio", "%s%s" % [miles(_c.precio(articulo)), " por %d" % Campana.lote(articulo) if Campana.lote(articulo) > 1 else ""]],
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
	elif not o.es_cargador() and (d.has("hace_ver") or d.has("hace")):
		filas.append(["Sirve para", d.get("hace_ver", d.get("hace"))])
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
		filas.append(["Entra en", ", ".join(o._tabla().armas.map(func(a: StringName) -> String: return Armeria.ARMAS[a].nombre))])
	elif o.caben() > 0 and not o.es_arma():
		filas.append(["Munición", "%s • caben %d" % [", ".join(o.acepta().map(func(t: StringName) -> String: return Objeto.BALAS[t].nombre)), o.caben()]])
	if d.has("material"):
		filas.append(["Material", d.material])
	if d.has("aguanta"):
		filas.append(["Aguanta", "%d puntos de daño" % d.aguanta])
	filas.insert(4, filas.pop_at(filas.size() - 1) if d.has("aguanta") else filas.pop_at(4))
	for f: Array in filas:
		_texto_en(f[0], Vector2(x, y), 26, APAGADO)
		_texto_max_izq(f[1], Vector2(x + 150, y), 27, LETRA, marco.end.x - x - 180)
		y += minf(50.0, 420.0 / (filas.size() - 1))
	boton(&"cerrar_modal", Rect2(marco.position.x + 36, marco.end.y - 112, 280, 82), "VOLVER", false, 28)
	boton(&"pedir", Rect2(marco.end.x - 36 - 480, marco.end.y - 112, 480, 82), "PEDIR • %s" % miles(_c.precio(articulo)), _c.presupuesto >= _c.precio(articulo), 29)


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
		_foto_en(o.id, Rect2(fila.position + Vector2(14, 10), Vector2(170, 100)))
		_texto_en(o.nombre() + (" ×%d" % o.cantidad if o.cantidad > 1 else ""), fila.position + Vector2(206, 40), 29, LETRA)
		_texto_en("Estado: %d %%" % roundi(o.estado) if not o.caben() > 0 else "Balas: %d" % o.balas, fila.position + Vector2(206, 80), 25, APAGADO)
		_texto_der("+%s" % miles(Campana.reembolso(o)), Vector2(fila.end.x - 24, fila.get_center().y), 31, LETRA)
	tapar(dentro)
	draw_rect(caja, LINEA, false, 1)
	panel(Rect2(caja.position, Vector2(ancho, 62)), 1.0)
	_texto_en("Artículos seleccionados (%d)" % para_devolver.size(), caja.position + Vector2(24, 32), 30, LETRA)
	if para_devolver.is_empty():
		_texto("Toca en el depósito lo que quieras devolver", dentro.get_center(), 27, APAGADO)
	var pie := Rect2(caja.position.x + 1, caja.end.y - 196, ancho - 2, 72)
	draw_rect(pie, Color(0.13, 0.15, 0.165, 1))
	_texto_en("Peso liberado: %s kg" % _centesimas(kilos), Vector2(pie.position.x + 24, pie.get_center().y), 29, LETRA)
	_texto_der("Reembolso: %s" % miles(total), Vector2(pie.end.x - 24, pie.get_center().y), 29, VERDE if total > 0 else LETRA)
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
			_texto_der("%s%s" % ["+" if h[2] > 0 else "−", miles(absi(h[2]))], Vector2(fila.end.x - 24, fila.get_center().y), 28, VERDE if h[2] > 0 else AMBAR)
	tapar(dentro)
	if _c.historial.is_empty():
		_texto("Aún no hay movimientos", dentro.get_center(), 30, APAGADO)
	cabecera("SUMINISTROS", PESTANAS_SUMINISTROS, &"historial")


# --- Personalizar ------------------------------------------------------------------------------------------------------

func _personalizar() -> void:
	velo(0.70)
	var m := _margen.x
	var h := size.y - 112 - 40.0
	var der := (size.x - m * 2) * 0.32
	var izq := size.x - m * 2 - der - 20
	var arriba := (h - 20) * 0.5
	var cajas := {&"arma": Rect2(m, 112, izq * 0.64, arriba), &"parche": Rect2(m + izq * 0.64 + 20, 112, izq * 0.36 - 20, arriba),
		&"chaleco": Rect2(m, 132 + arriba, izq * 0.45, arriba), &"cuchillo": Rect2(m + izq * 0.45 + 20, 132 + arriba, izq * 0.55 - 20, arriba), &"uniforme": Rect2(m + izq + 20, 112, der, h)}
	for t: Array in Retratos.TARJETAS:
		var caja: Rect2 = cajas[t[0]]
		_botones[StringName("tarjeta_" + t[0])] = caja
		draw_style_box(_borde(Color(0.12, 0.135, 0.13, 1), LINEA, 2), caja)
		for k in 8:
			draw_rect(Rect2(caja.position + Vector2(2, 2 + k * caja.size.y / 8.0), Vector2(caja.size.x - 4, caja.size.y / 8.0 - (4 if k == 7 else 0))), Color(0.42, 0.46, 0.47, 0.30 * (1.0 - k / 8.0)))
		if retratos.fotos.has(t[0]):
			var foto: Texture2D = retratos.fotos[t[0]]
			# Llena la tarjeta sin deformar, recortando lo que sobra
			var f := foto.get_size()
			var escala := maxf((caja.size.x - 4) / f.x, (caja.size.y - 4) / f.y)
			var parte := (caja.size - Vector2(4, 4)) / escala
			draw_texture_rect_region(foto, caja.grow(-2), Rect2((f - parte) * 0.5, parte))
		for k in 6:
			draw_rect(Rect2(caja.position.x + 2, caja.end.y - 2 - 18 * (6 - k), caja.size.x - 4, 18), Color(0.03, 0.035, 0.04, 0.13 * (k + 1)))
		draw_rect(Rect2(caja.position.x + 26, caja.end.y - 66, 5, 40), AMBAR)
		_texto_max_izq(t[1], Vector2(caja.position.x + 46, caja.end.y - 45), 34, LETRA, caja.size.x - 64)
		if _bajo == StringName("tarjeta_" + t[0]):
			draw_rect(caja, Color(1, 1, 1, 0.06))
	cabecera("PERSONALIZAR")


func _uniforme() -> void:
	var m := _margen.x
	var izq := 420.0
	draw_rect(Rect2(0, 84, m + izq + 24, size.y - 84), Color(0.05, 0.06, 0.07, 0.86))
	draw_line(Vector2(m + izq + 24, 84), Vector2(m + izq + 24, size.y), LINEA, 1)
	var ropa := _c.vestuario
	var y := 116.0
	if nodo != &"":
		_opciones_nodo(y, izq)
	else:
		_patrones(y, izq)
	var res := Rect2(m, size.y - 36 - 236, izq, 236)
	panel(res)
	var rango := ropa.rango()
	var cam := ropa.texto_camuflaje(terreno)
	var ry := res.position.y + 34
	for f: Array in [["CAMUFLAJE:", cam, {"ALTO": VERDE, "MEDIO": AMBAR, "BAJO": LED}[cam]], ["ABRIGO:", "%d a %d °C" % rango, LETRA if _c.grados >= rango[0] and _c.grados <= rango[1] else AMBAR], ["IMPERMEABLE:", "%d %%" % ropa.impermeable(), LETRA],
			["RUIDO DE TELA:", ropa.texto_ruido(), LETRA if ropa.ruido() < 1.1 else AMBAR], ["PESO:", "%s kg" % decimal(ropa.kilos()), LETRA]]:
		_texto_en(f[0], Vector2(m + 22, ry), 26, APAGADO)
		_texto_en(f[1], Vector2(m + 30 + _ancho(f[0], 26), ry), 27, f[2])
		ry += 42
	var camp := juego.campamento
	var pies := camp.en_operador(Vector3.ZERO)
	var cx := pies.x
	if not limpio:
		for n: Array in NODOS:
			var casilla := Rect2(Vector2(clampf(cx + (n[3] as Vector2).x * size.y - 52, m + izq + 40, size.x - m - 104), 84 + (n[3] as Vector2).y * (size.y - 84) - 52), Vector2(104, 104))
			var lado := signf((n[3] as Vector2).x)
			var punto: Vector3 = n[2]
			# El operador mira a la cámara: su derecha es la izquierda de la pantalla
			var p := camp.en_operador(Basis(Vector3.UP, PI - camp.vuelta) * Vector3(-punto.x, punto.y, -0.12))
			var sale := Vector2(casilla.position.x if lado > 0 else casilla.end.x, casilla.get_center().y)
			draw_polyline(PackedVector2Array([sale, Vector2(lerpf(sale.x, p.x, 0.45), sale.y), p]), Color(LETRA, 0.6), 2, true)
			draw_circle(p, 6, LETRA)
			boton(StringName("nodo_" + n[0]), casilla, "", nodo == n[0])
			icono(n[1], casilla.get_center(), 32, LETRA)
	else:
		var x := size.x - m - 3 * 168
		for i in LUZ_PRUEBA.size():
			boton(StringName("luz_%d" % i), Rect2(x + i * 168, 112, 158, 60), LUZ_PRUEBA[i][0], i == luz_prueba, 25)
	boton(&"ojo", Rect2(size.x - m - 270 - 96, size.y - 36 - 84, 84, 84), "", limpio)
	Iconos.ojo(self, Vector2(size.x - m - 270 - 54, size.y - 78), 28, LETRA)
	boton(&"guardar_ropa", Rect2(size.x - m - 270, size.y - 36 - 84, 270, 84), "Guardar", _c.vestuario.puesto != _antes, 32)
	cabecera("UNIFORME Y CAMUFLAJE")


func _patrones(y: float, izq: float) -> void:
	var m := _margen.x
	var ropa := _c.vestuario
	var nombre := ""
	for t: Array in Vestuario.TERRENOS:
		if t[0] == terreno:
			nombre = t[1]
	boton(&"terreno", Rect2(m, y, izq, 66), "", eligiendo_terreno)
	_texto_en("Terreno: %s" % nombre, Vector2(m + 22, y + 33), 28, LETRA)
	draw_polyline(PackedVector2Array([Vector2(m + izq - 46, y + 27), Vector2(m + izq - 34, y + 40), Vector2(m + izq - 22, y + 27)]), HUESO, 3, true)
	y += 84
	if eligiendo_terreno:
		for t: Array in Vestuario.TERRENOS:
			boton(StringName("terreno_" + t[0]), Rect2(m, y, izq, 62), "", t[0] == terreno)
			_texto_en(t[1], Vector2(m + 22, y + 31), 27, LETRA)
			y += 70
	else:
		for p: StringName in Vestuario.PATRONES:
			var caja := Rect2(m, y, izq, 100)
			boton(StringName("patron_" + p), caja, "", ropa.puesto[&"patron"] == p)
			var tela := Colores.camuflaje(2.6, p).albedo_texture
			draw_texture_rect_region(tela, Rect2(caja.position + Vector2(14, 14), Vector2(72, 72)), Rect2(0, 0, 110, 110))
			draw_rect(Rect2(caja.position + Vector2(14, 14), Vector2(72, 72)), LINEA, false, 1)
			_texto_en(Vestuario.PATRONES[p].nombre, caja.position + Vector2(106, 50), 29, LETRA)
			y += 112


## Las opciones de la casilla abierta, en el lugar de los patrones.
func _opciones_nodo(y: float, w: float) -> void:
	var x := _margen.x
	boton(&"patrones", Rect2(x, y, w, 66))
	Iconos.atras(self, Vector2(x + 34, y + 33), 13, HUESO)
	_texto_en({&"cabeza": "Cabeza", &"torso": "Torso", &"guantes": "Guantes", &"pantalon": "Pantalón", &"botas": "Botas", &"cuchillo": "Cuchillo"}[nodo], Vector2(x + 66, y + 33), 29, LETRA)
	y += 84
	var ids: Array = [&"casco", &"gorra", &"boonie"] if nodo == &"cabeza" else Vestuario.de_ranura(nodo)
	for id: StringName in ids:
		var caja := Rect2(x, y, w, 100)
		if nodo == &"cabeza":
			var puesta := Inventario.en_ranura(juego.inventario.cabeza) == id
			var hay := puesta or juego.inventario.a_mano().any(func(o: Objeto) -> bool: return o.id == id)
			boton(StringName("cabeza_" + id), caja, "", puesta)
			_texto_en(Objeto.CATALOGO[id].nombre, caja.position + Vector2(22, 34), 29, LETRA if hay else APAGADO)
			_texto_max_izq("%s kg • %s" % [_centesimas(Objeto.CATALOGO[id].kilos), Objeto.CATALOGO[id].hace_ver] if hay else "No tienes: pídelo en SUMINISTROS", caja.position + Vector2(22, 72), 22, APAGADO, w - 40)
		else:
			var d: Dictionary = Vestuario.PIEZAS[id]
			boton(StringName("ropa_" + id), caja, "", _c.vestuario.puesto[nodo] == id)
			_texto_en(d.nombre, caja.position + Vector2(22, 34), 29, LETRA)
			_texto_max_izq("%d a %d °C • ruido %d • %s kg" % [d.temp[0], d.temp[1], d.ruido, _centesimas(d.kilos)] if not (d.temp as Array).is_empty() else "Reflejo %d • %s kg" % [d.brillo, _centesimas(d.kilos)], caja.position + Vector2(22, 72), 22, APAGADO, w - 40)
		y += 112


## Rifle, parches, chaleco y cuchillo: lista a la izquierda y la pieza de cerca.
func _pieza() -> void:
	var m := _margen.x
	var izq := 420.0
	draw_rect(Rect2(0, 84, m + izq + 24, size.y - 84), Color(0.05, 0.06, 0.07, 0.86))
	draw_line(Vector2(m + izq + 24, 84), Vector2(m + izq + 24, size.y), LINEA, 1)
	var y := 116.0
	for id in Vestuario.de_ranura(sub):
		var caja := Rect2(m, y, izq, 96)
		var d: Dictionary = Vestuario.PIEZAS[id]
		boton(StringName("ropa_" + id), caja, "", _c.vestuario.puesto[sub] == id)
		_texto_en(d.nombre, caja.position + Vector2(24, 34 if sub in [&"arma", &"cuchillo"] else 48), 30, LETRA)
		if sub in [&"arma", &"cuchillo"]:
			_texto_en("Reflejo %d • %s kg" % [d.brillo, _centesimas(d.kilos)], caja.position + Vector2(24, 70), 23, APAGADO)
		y += 108
	if sub == &"arma":
		boton(&"rejilla", Rect2(m, y, izq, 96), "", _c.vestuario.puesto[&"rejilla"])
		_texto_en("Rejilla antirreflejo", Vector2(m + 24, y + 34), 30, LETRA)
		_texto_en("En la mira: %s" % ("puesta" if _c.vestuario.puesto[&"rejilla"] else "sin poner"), Vector2(m + 24, y + 70), 23, APAGADO)
	var se_ve := _c.vestuario.se_ve(&"arido")
	var res := Rect2(m, size.y - 36 - 140, izq, 140)
	panel(res)
	_texto_en("TE VEN A:", Vector2(m + 22, res.position.y + 40), 26, APAGADO)
	_texto_en("%d m de pie" % roundi(Guardia.VISTA[0] * se_ve), Vector2(m + 150, res.position.y + 40), 28, VERDE if se_ve <= 1.0 else AMBAR)
	_texto_en("PESO:", Vector2(m + 22, res.position.y + 90), 26, APAGADO)
	_texto_en("%s kg con la ropa" % decimal(_c.vestuario.kilos()), Vector2(m + 110, res.position.y + 90), 27, LETRA)
	boton(&"guardar_ropa", Rect2(size.x - m - 270, size.y - 36 - 84, 270, 84), "Guardar", _c.vestuario.puesto != _antes, 32)
	for t: Array in Retratos.TARJETAS:
		if t[0] == sub:
			cabecera((t[1] as String).to_upper())


func _operador_en(p: Vector2) -> bool:
	return (seccion == &"personaje" and sub == &"rapido" and ranura_abierta == &"" and p.x > size.x * 0.38) or seccion == &"entrada" and p.x > 460 and p.x < size.x - 500 or (seccion in [&"uniforme", &"pieza"] and p.x > 480)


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
		&"uniforme", &"pieza":
			ir(&"personalizar")
		_:
			ir(&"entrada")


## El botón Atrás del teléfono. Devuelve falso si ya no hay a dónde volver.
func atras() -> bool:
	if modal != &"":
		_tocar(&"cerrar_modal")
	elif ranura_abierta != &"" and not _cerrando:
		cerrar_ranura()
	elif seccion != &"entrada":
		_volver()
	else:
		return false
	return true


func _tocar(id: StringName) -> void:
	juego.sonar(&"clic", -14.0)
	var t := String(id)
	var corte := t.find("_")
	var tipo := t.left(corte) if corte > 0 else t
	var cual := StringName(t.substr(corte + 1))
	match id:
		&"volver": _volver()
		&"sonido": juego._al_tocar(&"sonido")
		&"ir_elegir": ir(&"personaje", &"elegir")
		&"reportes": modal = &"informe"
		&"en_escuadra":
			if contacto in _c.escuadra:
				_c.escuadra.erase(contacto)
			else:
				_c.escuadra.append(contacto)
		&"cerrar_modal":
			if modal == &"informe":
				_c.guardar()
			modal = &""
		&"desplegar": modal = &"salida"
		&"confirmar": juego.desplegar()
		&"ir_campo":
			_c.operacion = &"practica"
			modal = &"salida"
		&"cerrar_ranura", &"listo_ranura": cerrar_ranura()
		&"rapido_conviene": equipar_lo_que_conviene()
		&"rapido_anterior": equipar_lo_anterior()
		&"auto_equipar":
			_c.auto_equipar = not _c.auto_equipar
			_c.guardar()
		&"siguiente":
			# Sin nada que avisar, sale de una vez
			if _alertas().is_empty():
				juego.desplegar()
			else:
				modal = &"salida"
		&"orden_chaleco", &"orden_mochila":
			super(id)
		&"guardar_kit": _guardar_kit()
		&"vaciar":
			_c.vaciar_equipo()
			vestir()
			elegido = null
			avisar("Todo volvió al depósito")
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
				_usar_de([&"torniquete", &"botiquin", &"primeros_auxilios", &"kit_medico"])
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
			if _c.presupuesto < 900:
				avisar("No alcanza el presupuesto", LED)
			else:
				_c.presupuesto -= 900
				_c.alijo = true
				_c.anotar("Alijo al valle", -900)
				_c.guardar()
		&"limpiar": _limpiar()
		&"cambiar_pila": _usar_de([&"pila"])
		&"cambiar_placas":
			ir(&"personaje")
			abrir_ranura(&"armadura")
		&"buscar":
			_busca.release_focus()
		&"pedir":
			if _c.comprar(articulo):
				juego.sonar(&"recarga", -10.0)
				avisar("%s: ya está en el depósito" % Objeto.CATALOGO[articulo].nombre, VERDE)
				_c.guardar()
			else:
				avisar("No alcanza el presupuesto" if _c.presupuesto < _c.precio(articulo) else SIN_SITIO + " en el depósito", LED)
		&"confirmar_devolver":
			var lista_o: Array[Objeto] = []
			lista_o.assign(para_devolver)
			avisar("Reembolso: +%s" % miles(_c.devolver(lista_o)), VERDE)
			para_devolver.clear()
			_c.guardar()
		&"terreno": eligiendo_terreno = not eligiendo_terreno
		&"patrones": nodo = &""
		&"ojo":
			limpio = not limpio
			nodo = &""
			juego.poner_hora(LUZ_PRUEBA[luz_prueba][1] if limpio else _c.hora())
		&"rejilla":
			_c.vestuario.puesto[&"rejilla"] = not _c.vestuario.puesto[&"rejilla"]
			vestir()
		&"guardar_ropa":
			_antes = _c.vestuario.puesto.duplicate()
			retratos.olvidar([&"arma", &"parche", &"chaleco", &"cuchillo", &"uniforme"])
			_c.guardar()
			avisar("Perfil guardado", VERDE)
		&"cargador_llenar", &"cargador_vaciar", &"cargador_sacar":
			super(id)
		_:
			match tipo:
				"ir":
					ir(cual)
				"sub":
					ir(seccion, cual)
				"ranura", "saltar":
					abrir_ranura(cual)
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
				"cargador":
					cargando = _cargadores()[int(String(cual))]
					tarea = {}
				"kit":
					_equipar(int(String(cual)))
				"borrar":
					_c.kits.remove_at(int(String(cual)))
				"contacto":
					contacto = cual
				"elige":
					_c.elegir_personaje(cual)
					vestir()
					_c.guardar()
					avisar("Ahora juegas como %s" % ("francotirador" if cual == &"francotirador" else (Escuadra.NOMBRE[cual] as String).to_lower()), VERDE)
				"operacion":
					_c.operacion = cual
				"mapa":
					if Operaciones.mapa(_c.operacion) != cual:
						_c.operacion = &"selva_rio" if cual == &"selva" else &"reconocer"
				"cat":
					categoria_mision = cual
				"cobrar":
					if Misiones.cobrar(cual, _c):
						_c.guardar()
						avisar("Cobraste %s" % miles(Misiones.LISTA[cual][5]), VERDE)
				"lugar":
					_c.operacion = Misiones.LISTA[cual][6]
					ir(&"operaciones")
					avisar("Se hace en %s" % Operaciones.LISTA[_c.operacion].nombre)
				"categoria":
					categoria = cual
					_busca.text = ""
					corrido[&"catalogo"] = 0.0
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
				"tarjeta":
					if cual == &"uniforme":
						ir(&"uniforme")
					else:
						ir(&"pieza", cual)
				"terreno":
					terreno = cual
					eligiendo_terreno = false
				"patron":
					_c.vestuario.puesto[&"patron"] = cual
					vestir()
				"nodo":
					nodo = &"" if nodo == cual else cual
				"ropa":
					_c.vestuario.puesto[Vestuario.PIEZAS[cual].ranura] = cual
					vestir()
				"cabeza":
					_poner_cabeza(cual)
				"luz":
					luz_prueba = int(String(cual))
					juego.poner_hora(LUZ_PRUEBA[luz_prueba][1])
	if modal == &"ficha" or seccion != &"suministros" or sub != &"comprar":
		_busca.visible = false


## Primero lo que está puesto en cada arma, luego los sueltos del rifle, la pistola y el fusil.
func _cargadores() -> Array[Objeto]:
	var inv := juego.inventario
	var todos: Array[Objeto] = [inv.puesto]
	for arma: StringName in [&"larga", &"pistola"]:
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


func _poner_cabeza(id: StringName) -> void:
	for o in juego.inventario.a_mano():
		if o.id == id:
			ponerse(o)
			return
	if Inventario.en_ranura(juego.inventario.cabeza) != id:
		avisar("No tienes eso en la base", AMBAR)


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
