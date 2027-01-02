class_name Vivac
extends Node3D
## El vivac: un escondite en el territorio abierto donde se espera a otra hora o a otro tiempo, se cura la escuadra, se guarda y se viaja a otro.
## Nada de esto detiene a los enemigos: el tiempo pasa para todos, y solo se puede si no hay nadie cerca ni te están buscando.

const CERCA := 5.0                        ## metros para usarlo
const SIN_NADIE := 130.0                  ## y nadie en pie a menos de esto
const CALMA := 320.0                      ## ni nadie alerta a menos de esto
const CURAR := 60                         ## minutos que toma
const PASO := 1.15                        ## metros por segundo al viajar a pie, contando los rodeos
## A qué hora se puede esperar: [minutos desde la medianoche, nombre]
const HORAS: Array = [[5 * 60 + 30, "AMANECER"], [12 * 60, "MEDIODÍA"], [18 * 60 + 15, "ATARDECER"], [21 * 60, "NOCHE"]]

var juego: Principal
var _velo := ColorRect.new()
var _letra := Label.new()
var _va := -1.0                           ## segundos de la pantalla en negro, o -1
var _hacer := Callable()
var _hecho := false
var _dicho := false
var _brasas: Array[OmniLight3D] = []


func _ready() -> void:
	for v: Array in Abierto.VIVACS:
		_armar(v[2], v[3])
	_velo.color = Color.BLACK
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.visible = false
	_letra.set_anchors_preset(Control.PRESET_FULL_RECT)
	_letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_letra.add_theme_font_override(&"font", Lienzo.letra())
	_letra.add_theme_font_size_override(&"font_size", 40)
	_letra.add_theme_color_override(&"font_color", Lienzo.HUESO)
	_velo.add_child(_letra)
	juego.get_node(^"Pantalla").add_child(_velo)


func _exit_tree() -> void:
	if is_instance_valid(_velo):
		_velo.queue_free()


# --- Dónde -----------------------------------------------------------------------------------------------

static func datos(id: StringName) -> Array:
	for v: Array in Abierto.VIVACS:
		if v[0] == id:
			return v
	return Abierto.VIVACS[0]


## El más cercano a ese punto: [id, metros].
static func mas_cercano(p: Vector3) -> Array:
	var mejor := [&"", INF]
	for v: Array in Abierto.VIVACS:
		var d := Vector2(p.x, p.z).distance_to(v[2])
		if d < mejor[1]:
			mejor = [v[0], d]
	return mejor


## En cuál estás parado. Vacío si en ninguno.
func aqui() -> StringName:
	var m := mas_cercano(juego.jugador.global_position)
	return m[0] if m[1] < CERCA and juego.jugador.a_bordo == null and juego.jugador.volando == null else &""


func pasando() -> bool:
	return _va >= 0.0


## Por qué no se puede ahora. Vacío: sí se puede.
func por_que_no() -> String:
	if aqui() == &"":
		var m := mas_cercano(juego.jugador.global_position)
		var p: Vector2 = datos(m[0])[2]
		return "%s está a %s m, al %s" % [datos(m[0])[1], Hud.miles(roundi(m[1])), Escuadra.rumbo_de(Vector3(p.x, 0, p.y) - juego.jugador.global_position)]
	if juego.arrastre.activo():
		return "Suelta primero lo que arrastras"
	if is_instance_valid(juego.recogida) and juego.recogida.fase != Recogida.Fase.SE_VA:
		return "El helicóptero ya viene por ti"
	var yo := juego.jugador.global_position
	for g in juego.patrullas.guardias:
		if not g.en_pie:
			continue
		var d := g.global_position.distance_to(yo)
		if d < CALMA and g.estado in [Guardia.Estado.ALERTA, Guardia.Estado.BUSCA, Guardia.Estado.CUBRE]:
			return "Te están buscando: espera a que se calmen"
		if d < SIN_NADIE:
			return "Hay alguien a %d m: aquí no es seguro todavía" % roundi(d)
	if is_instance_valid(juego.escuadra) and not juego.escuadra.heridos().is_empty():
		return "Atiende primero a tu compañero herido"
	return ""


# --- Qué se hace ahí ------------------------------------------------------------------------------------

## Minutos de juego que dura cada tiempo del pronóstico.
static func bloque() -> float:
	return Clima.DURA * Energia.K_TIEMPO / 60.0


## Los tiempos que vienen: [minutos que faltan para que empiece, cuál]. El primero es el de ahora.
func pronostico(cuantos := 5) -> Array:
	var c := juego.clima
	var lista: Array = [[0.0, c.cielo]]
	if c.fijo:
		return lista
	var falta := c.falta * Energia.K_TIEMPO / 60.0
	for k in c.pronostico(cuantos - 1):
		lista.append([falta, k])
		falta += bloque()
	return lista


## Cuántos minutos faltan para esa hora del día. Nunca cero.
func hasta(hora: int) -> int:
	var m := posmod(hora - juego.campana.minutos, 1440)
	return 1440 if m == 0 else m


func esperar_hasta(hora: int) -> bool:
	return _empezar("Esperas hasta las %02d:%02d" % [hora / 60, hora % 60], func() -> void:
		pasa(hasta(hora))
		_contar("Son las %s. %s" % [juego.campana.texto_hora(), _cielo_ahora()]))


## Hasta que entre el tiempo número `cual` del pronóstico.
func esperar_tiempo(cual: int) -> bool:
	var p := pronostico(cual + 1)
	if cual < 1 or cual >= p.size():
		return false
	return _empezar("Esperas a que cambie el tiempo", func() -> void:
		pasa(ceili(p[cual][0]) + 1)
		_contar("Son las %s. %s" % [juego.campana.texto_hora(), _cielo_ahora()]))


func curarse() -> bool:
	return _empezar("Te curas y descansas una hora", func() -> void:
		pasa(CURAR)
		curar()
		_contar("Curado. Tu escuadra también"))


func viajar(a: StringName) -> bool:
	if a == aqui():
		return false
	var de: Vector2 = datos(aqui())[2]
	var metros := de.distance_to(datos(a)[2])
	return _empezar("Caminas hasta %s" % _minuscula(datos(a)[1]), func() -> void:
		if juego.suelta.hay() and juego.suelta.lejos() < MochilaSuelta.PARA_VIAJAR:
			juego.suelta.ya()                 # no te vas andando sin ella
		pasa(roundi(metros / PASO / 60.0))
		poner_en(a)
		_contar("%s, a las %s%s" % [datos(a)[1], juego.campana.texto_hora(), ". Tu mochila quedó %s" % juego.suelta.donde() if juego.suelta.hay() else ""]))


static func _minuscula(t: String) -> String:
	return t.left(1).to_lower() + t.substr(1)


func guardar() -> bool:
	if por_que_no() != "":
		juego.hud.avisar(por_que_no(), Hud.AMBAR, 3.0)
		return false
	var bien := Punto.guardar(juego)
	juego.hud.avisar("Guardado: si sales, sigues desde aquí" if bien else "No se pudo guardar: revisa el espacio del teléfono", Colores.VERDE if bien else Hud.LED, 3.5)
	juego.sonar(&"clic_radio", -10.0)
	return bien


func _cielo_ahora() -> String:
	return (Clima.NOMBRE[juego.clima.cielo] as String).capitalize()


func _contar(texto: String) -> void:
	Punto.guardar.call_deferred(juego)
	juego.hud.avisar(texto + ". Partida guardada", Colores.VERDE, 4.0)


func _empezar(texto: String, hacer: Callable) -> bool:
	var no := por_que_no()
	if no != "" or pasando():
		juego.hud.avisar(no, Hud.AMBAR, 3.0)
		juego.sonar(&"vacio", -14.0)
		return false
	_letra.text = texto
	_hacer = hacer
	_hecho = false
	_va = 0.0
	juego.sonar(&"tender", -10.0, 0.9)
	return true


## El tiempo pasa de golpe: la hora, el clima, tu cuerpo, las baterías y los enemigos, que siguen sus rondas.
func pasa(minutos: int) -> void:
	var c := juego.campana
	var noche := c.es_noche()
	var horas := minutos / 60.0
	c.minutos += minutos
	juego.clima.saltar(minutos * 60.0 / Energia.K_TIEMPO)
	juego.clima.grados = roundi(13.0 + 6.0 * sin((c.hora() - 9.0) / 24.0 * TAU))
	var v := juego.vida
	v.descanso = minf(100.0, v.descanso + 12.0 * horas)
	v.piernas = 100.0
	v.pulso = 62.0
	v.humedad *= pow(0.5, horas)
	v.temperatura = lerpf(v.temperatura, 36.7, minf(1.0, 0.5 * horas))
	# En el vivac hay agua y raciones: no se llega con hambre ni con sed
	v.agua = maxf(v.agua - 2.0 * horas, 70.0)
	v.comida = maxf(v.comida - 2.0 * horas, 60.0)
	juego.energia.tick(minutos * 60.0 / Energia.K_TIEMPO, juego.inventario, v, c.hora(), juego.clima.luz(), juego.cobertura(juego.jugador.global_position), false)
	juego.poner_lluvia(juego.clima.lluvia)
	juego.poner_hora(c.hora())
	juego._era_noche = c.es_noche()
	juego._medir_ropa()
	if is_instance_valid(juego.escuadra) and c.es_noche() != noche:
		juego.escuadra.cambiar_de_hora(c.es_noche())
	if juego.patrullas.dormidos != null:
		juego.patrullas.dormidos.pasa_el_tiempo(minutos)
	if is_instance_valid(juego.patrullas.bengala):
		juego.patrullas.bengala.queue_free()
	if juego.dron != null:
		juego.dron.bateria = Dron.DURA
	if juego.chico != null:
		juego.chico.bateria = DronChico.BATERIA


func curar() -> void:
	var v := juego.vida
	v.salud = 100.0
	v.sangra.clear()
	v.coagula.clear()
	v.torcedura = 0.0
	v.sucia = 0.0
	v.estomago = 0.0
	v.humedad = 0.0
	v.agua = 100.0
	v.comida = maxf(v.comida, 90.0)
	if is_instance_valid(juego.escuadra):
		for c in juego.escuadra.gente:
			if c.en_forma():
				c.vida = 100.0


## Te deja en ese vivac con tu escuadra, y lo de alrededor ya cargado.
func poner_en(id: StringName) -> void:
	var v := datos(id)
	var j := juego.jugador
	var atras := Vector2.from_angle(-(v[3] as float) + PI * 0.5) * 2.6
	var p: Vector2 = (v[2] as Vector2) + atras
	juego.dejar_uso("")
	if juego.tendido != null:
		juego.tendido.queue_free()
		juego.tendido = null
	j.global_position = Vector3(p.x, juego.mundo.altura(p.x, p.y) + 0.1, p.y)
	j.velocity = Vector3.ZERO
	j.postura = Jugador.Postura.AGACHADO
	j.guinada = atan2(atras.x, atras.y)
	j.cabeceo = -0.05
	juego.mundo.abierto.sectores.empezar_en(j.global_position)
	juego.mundo.cesped.seguir(j.global_position)
	if is_instance_valid(juego.escuadra):
		juego.escuadra.formar()


func avanzar(delta: float) -> void:
	if not _dicho and aqui() != &"" and not juego.en_escena():
		_dicho = true
		juego.hud.avisar("Vivac: aquí esperas a otra hora, te curas, guardas y viajas a otro", Hud.LETRA, 5.0)
	var noche := juego.campana.es_noche()
	for b in _brasas:
		b.visible = noche and b.global_position.distance_to(juego.jugador.global_position) < 60.0
	if _va < 0.0:
		return
	_va += delta
	juego.jugador.velocity = Vector3.ZERO
	_velo.visible = true
	_velo.modulate.a = smoothstep(0.0, 0.5, _va) * (1.0 - smoothstep(1.9, 2.6, _va))
	if _va > 0.7 and not _hecho:
		_hecho = true
		_hacer.call()
	if _va > 2.6:
		_va = -1.0
		_velo.visible = false


# --- Lo que se ve ---------------------------------------------------------------------------------------

## Una lona baja de camuflaje sobre dos palos, dos sacos de dormir, un bidón, una caja y brasas entre piedras.
func _armar(c: Vector2, giro: float) -> void:
	var m := Molde.new()
	var alto := func(q: Vector2) -> float: return juego.mundo.altura(q.x, q.y)
	var en := func(x: float, z: float, sube := 0.0) -> Transform3D:
		var q := c + Vector2(x, z).rotated(-giro)
		return Transform3D(Basis(Vector3.UP, giro), Vector3(q.x, (alto.call(q) as float) + sube, q.y))
	var t: Transform3D = en.call(0.0, 0.0)
	var lona := Colores.camuflaje(1.6, &"arido")
	var techo := t * Transform3D(Basis(Vector3.RIGHT, -0.52), Vector3(0, 0.66, -0.45))
	var oscura := Colores.tela(Color("4c4f38"))
	# La lona: cae hacia atrás hasta el suelo y queda abierta hacia +Z
	m.poner(Molde.bloque(Vector3(3.9, 0.035, 2.75), 16.0), lona, techo)
	m.poner(Molde.bloque(Vector3(3.9, 0.03, 0.34), 16.0), lona, t * Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0, 1.20, 0.86)))
	for k in 9:
		# Trapos de camuflaje cosidos encima
		m.poner(Molde.bloque(Vector3(0.40, 0.03, 0.26 + 0.10 * (k % 3)), 4.0), oscura if k % 2 else Colores.tela(Color("8a7f58")), techo * Transform3D(Basis(Vector3.UP, sin(k * 4.0)), Vector3(-1.66 + k * 0.415, 0.022, 0.95 * sin(k * 2.3))))
	for x: float in [-1.8, 1.8]:
		var palo := Molde.barra(Vector3(x, -0.1, 0.72), Vector3(x, 1.42, 0.72), 0.032, 0.026, 6)
		m.poner(palo[0], Colores.madera(), t * (palo[1] as Transform3D))
		var viento := Molde.barra(Vector3(x, 1.34, 0.72), Vector3(x * 1.25, 0.0, 1.9), 0.006, 0.006, 4)
		m.poner(viento[0], oscura, t * (viento[1] as Transform3D))
	for k in 2:
		var s: Transform3D = en.call(-0.85 + k * 0.95, -0.30, 0.0)
		m.poner(Molde.tubo([[-0.92, 0.10, 0.20], [-0.80, 0.11, 0.30], [0.70, 0.10, 0.30], [0.92, 0.05, 0.22]], 2.8, 12), Colores.tela(Color("5a6048") if k else Color("6e6146")), s * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.10, 0)))
		m.poner(Molde.bola(0.20, 0.08, 0.13), oscura, s * Transform3D(Basis(), Vector3(0, 0.16, -0.72)))
	# Bidón de agua, caja de raciones y mochila
	m.poner(Molde.bloque(Vector3(0.34, 0.46, 0.17), 6.0), Colores.plastico(Color("59603f")), en.call(1.35, 0.35, 0.23))
	m.poner(Molde.bloque(Vector3(0.62, 0.30, 0.38), 9.0), Colores.madera(), en.call(1.35, -0.20, 0.15))
	m.poner(Molde.bloque(Vector3(0.36, 0.50, 0.26), 3.4), Colores.tela(Color("7b6c4a")), en.call(-1.45, 0.45, 0.24))
	# Las brasas, bajas y entre piedras
	var hoyo: Transform3D = en.call(0.5, 2.0)
	for k in 9:
		var a := TAU * k / 9.0
		m.poner(Molde.bola(0.13, 0.09, 0.10), Colores.roca(), hoyo * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.34, 0.04, sin(a) * 0.34)))
	m.poner(Molde.bola(0.26, 0.04, 0.26), Colores.mate(Color("1d1815")), hoyo * Transform3D(Basis(), Vector3(0, 0.01, 0)))
	for k in 6:
		m.poner(Molde.bola(0.05, 0.035, 0.05), Colores.mate(Color("c8481c"), true), hoyo * Transform3D(Basis(), Vector3(cos(k * 2.4) * 0.12, 0.045, sin(k * 2.4) * 0.12)))
	var campo := Node3D.new()
	add_child(campo)
	m.en(campo)
	for n: GeometryInstance3D in campo.get_children():
		n.visibility_range_end = 320.0
	var luz := OmniLight3D.new()
	luz.light_color = Color("ff8a45")
	luz.omni_range = 3.6
	luz.light_energy = 0.8
	luz.position = hoyo.origin + Vector3(0, 0.30, 0)
	luz.visible = false
	add_child(luz)
	_brasas.append(luz)
