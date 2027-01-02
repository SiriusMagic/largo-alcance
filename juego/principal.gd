class_name Principal
extends Node3D
## Une todo: valle, jugador, telémetro, disparo y resultados.

const TIEMPO_LASER := 0.45
const TORRETA_MAXIMA := 40.0
const DERIVA_MAXIMA := 10.0
const RESERVA := 40
const TIEMPO_BALA := 0.8        ## meter una bala suelta en el rifle
const HAZ := 0.004              ## radianes: el haz del telémetro es ancho y perdona el pulso
const SONIDO := 340.0           ## m/s: el golpe del acero llega después que la bala
const ARCHIVO := "user://record.cfg"

@onready var mundo: Mundo = $Mundo
@onready var jugador: Jugador = $Jugador
@onready var hud: Hud = $Pantalla/Hud
@onready var desenfoque: ColorRect = $Pantalla/Desenfoque
@onready var lluvia: ColorRect = $Pantalla/Lluvia
@onready var gafas: ColorRect = $Pantalla/Gafas
@onready var pantalla_mochila: PantallaMochila = $Pantalla/Mochila

static var con_guardias := true   ## se recuerda al empezar de nuevo
static var campana: Campana       ## lo que pasa de una salida a otra
static var en_base := true        ## al abrir, primero la base
static var foto := ""             ## cómo estaba todo al salir, para REINTENTAR

var clima := Clima.new()
var sigilo := Sigilo.new(self)     ## neutralizar por la espalda
var anemometro := Anemometro.new() ## el de mano: solo informa
var suelta := MochilaSuelta.new()    ## tu mochila, cuando la dejas en el suelo
var sacos := Sacos.new()             ## los sacos terreros: camas, parapetos y plataformas
var arrastre := Arrastre.new(self) ## llevar a rastras a un caído
var vista_mira := VistaMira.new()    ## el lente, el tubo y el mundo alrededor al apuntar
var corporal := Corporal.new()        ## la cámara corporal
var vainas := Vainas.new()
var guarda_vaina := false            ## el cerrojo despacio: la vaina se queda en la mano, no cae ni brilla
const LENTO_CON_VAINA := 1.6
var polvo_cerrojo := 0.0             ## arena metida en el arma, de 0 a 1
var limpiando_cerrojo := -1.0        ## segundos que lleva; -1 = no
const TARDA_CERROJO := 2.5
var rapida := false                  ## recarga de apuro: el cargador que sale cae al suelo
const APURO := 0.55                  ## lo que tarda frente a la normal
var tirados: Array[Objeto] = []      ## cargadores que dejaste caer en esta salida
var energia := Energia.new()
var fauna: Fauna
var trato: Companero            ## con quién te pasas cosas
var _uso := {}                   ## {falta, tarda, texto, hacer}: lo que están haciendo las manos
var tendido: Tendido = null      ## la cama en el suelo, si hay una
var _sueno := -1.0               ## segundos que lleva durmiendo, o -1
var _noche := ColorRect.new()    ## lo negro de cerrar los ojos
var _pase := {}                  ## {falta, hacer}: el traspaso en marcha
var _panel_afuera: Node3D
var _minutos := 0.0
var aliento: Aliento             ## el vaho, solo en el mapa nevado
var nevada := ColorRect.new()    ## los copos, sobre la pantalla
var _era_noche := false
var _reloj_aire := 0.0
var _reloj_tos := 0.0
var _polvo_en_ojos := ColorRect.new()
const _niebla_base := 0.00036      ## fija: el ambiente se comparte entre salidas, y leerla de ahí la multiplicaba cada vez
var vida := Supervivencia.new()
var inventario := Inventario.new()
var con_sonido := true
var panel_ajustes: PanelAjustes
var _techo := 0.0                ## 0 a cielo abierto, 1 bajo techo: mezcla las dos lluvias
var _llueve := 0.0               ## cuánto se oyen
var _lluvia_fuera: AudioStreamPlayer
var _lluvia_dentro: AudioStreamPlayer
var patrullas := Patrullas.new()
var acustica := Acustica.new()       ## el eco de los cerros, el cuarto y lo que suena detrás de un muro
var exposicion := Exposicion.new()   ## cuánta luz te da y si estás escondido
var cobijo := Cobijo.new()           ## lo que te da una ruina: sombra, repisa para el bípode y muros que tapan el cañón
var rotura := Rotura.new()       ## huecos, grietas y escombros de las paredes
var base: PantallaBase
var campamento: Campamento
var placas_caidas := 0          ## en esta salida
var descubierto := false
var encargo: Encargo            ## los encargos con su propia historia: Cacería y Protector
var caidos_antes := 0            ## los de antes de guardar la misión a la mitad
var metros_al_jefe := 0          ## a cuántos metros cayó el objetivo
var insercion: Insercion
var salto: Salto                 ## paracaídas y traje ardilla
var escuadra: Escuadra           ## los que van contigo; nada en la práctica
var dron: Dron                        ## el de reconocimiento, en las misiones que lo tienen
var chico: DronChico                  ## y el de tu mochila
var nado := Nado.new(self)       ## el agua honda
var volante := Volante.new()     ## reparar y manejar las camionetas
var _por_clip := false           ## la encendió desde la mira: se apaga al salir de ella
var laser_puesto := false        ## el láser del arma, encendido
var _punto := MeshInstance3D.new()
var _rayo := MeshInstance3D.new()
var nocturna := false            ## con las gafas nocturnas puestas
var senal := 100.0               ## de la radio, de 0 a 100: el terreno la tapa
var con_cuchillo := 0
var mejor_tiro := 0            ## metros del acierto más lejano de esta salida
var revisados: Array[int] = [0, 0]   ## cuerpos y muebles
var reportados := 0              ## abatidos que ya confirmó Charlie Bravo
var _proxima_ubicacion := 0.0    ## segundos hasta poder pedir coordenadas otra vez
var _reloj_senal := 0.0
var _destello := 0.0
var recogida: Recogida
var _trota_solo := false          ## con MARCHA sigue hacia adelante sin el pulgar; tocar la palanca lo toma
var marcha := false              ## el tiempo pasa más rápido mientras caminas
var _fogata: OmniLight3D
var impactos := 0
var _inicio := Vector3.ZERO     ## el Mirador: de aquí sales y aquí te recogen
var ultimo_uso := false         ## si lo último que se usó sirvió de algo

var blancos: Array[Blanco] = []
var torreta := 0.0
var punto_medido := Vector3.INF
var disparos := 0
var aciertos := 0
var recarga := 0.0
var _giro_tiempo := 0.0
var deriva := 0.0
## Las balas del cargador que está en el rifle
var cargador: int:
	get:
		return inventario.puesto.balas
	set(n):
		inventario.puesto.llenar_de(inventario.puesto.acepta()[0], n)
## Las balas de reserva son las que hay en la mochila, en cajas y cargadores
var reserva: int:
	get:
		return inventario.balas()
	set(n):
		inventario.poner_balas(n)
var recargando := 0.0
var arma := &"rifle"             ## la que tiene en las manos
var _cambio := 0.0               ## segundos hasta tener lista la nueva
var _ciclo := 1.6
var _entra: Objeto               ## el cargador que va a entrar; nada = de una en una
var _tarda := 2.2
var _clic_previo := 0
var _voces := {}
var voces: Voces


func _ready() -> void:
	Arranque.paso("Leer tus ajustes")
	Ajustes.leer()
	aplicar_ajustes()
	Arranque.paso("Leer tu partida")
	if campana == null:
		campana = Campana.cargar()
	Ajustes.modo = &"inicio" if en_base else (&"campo" if campana.operacion == &"practica" else &"operaciones")
	Ajustes.aplicar_sonido()
	Arranque.paso("Preparar el terreno")
	var lugar_es := &"valle" if en_base else Operaciones.mapa(campana.operacion)
	mundo.mapa = lugar_es
	clima.mapa = lugar_es
	Selva.con_finca = not en_base and Operaciones.terreno(campana.operacion) == &"finca"
	Selva.con_ribera = not en_base and Operaciones.terreno(campana.operacion) == &"ribera"
	Abierto.puesto = not en_base and Operaciones.terreno(campana.operacion) == &"abierto"
	if Abierto.puesto:
		Abierto.destino = Abierto.SITIOS[0][2]
		Abierto.recoge = Abierto.CLAROS[0]
		mundo.datos = Abierto.datos().terreno
	if lugar_es == &"selva":
		mundo.datos = Selva.datos()
	elif lugar_es == &"nieve":
		mundo.datos = Nieve.datos()
		mundo.nevado = true
	inventario = campana.inventario
	inventario.recuperar_mochila(campana.deposito)
	inventario.bultos.clear()
	inventario.ropa = campana.vestuario
	vida = campana.vida
	clima.lluvia = Clima.Lluvia.LIGERA if campana.lluvia and lugar_es != &"nieve" else Clima.Lluvia.NADA
	clima.grados = campana.grados if en_base else Operaciones.grados(campana.operacion, campana)
	if not en_base:
		clima.sopla = Operaciones.LISTA[campana.operacion].get("sopla", 1.0)
		if clima.cielo != Operaciones.cielo(campana.operacion, campana):
			clima.poner(Operaciones.cielo(campana.operacion, campana))
			clima.mezcla = 1.0
	clima._azar.randomize()
	_era_noche = campana.es_noche()
	_polvo_en_ojos.set_anchors_preset(Control.PRESET_FULL_RECT)
	_polvo_en_ojos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_polvo_en_ojos.visible = false
	$Pantalla.add_child(_polvo_en_ojos)
	$Pantalla.move_child(_polvo_en_ojos, 0)
	for nodo in $Blancos.get_children():
		var b := nodo as Blanco
		b.position.y = mundo.altura(b.position.x, b.position.z)
		blancos.append(b)
		b.derribado.connect(_al_derribar)
	jugador.suelo = mundo.altura
	jugador.mundo = mundo
	jugador.poner_ambiente(($Ambiente as WorldEnvironment).environment)
	if campana.operacion == &"duelo" and not en_base:
		($Sol as Node3D).look_at_from_position(Vector3.ZERO, -Duelo.HACIA_EL_SOL)
	# Las sombras pintadas siguen al sol de la escena
	var luz: Vector3 = -($Sol as Node3D).global_basis.z
	mundo.rumbo_sombra = Vector3(luz.x, 0, luz.z).normalized()
	mundo.largo_sombra = Vector2(luz.x, luz.z).length() / -luz.y
	jugador.position.y = mundo.altura(jugador.position.x, jugador.position.z) + 0.1
	_inicio = jugador.position
	Engine.time_scale = 1.0
	vestir()
	var lugares: Array[Vector3] = []
	for b in blancos:
		lugares.append(b.position)
		# La placa se pone de frente al Mirador
		var d := jugador.position - b.position
		b.rotation.y = atan2(d.x, d.z)
	mundo.encargo = Operaciones.clase(campana.operacion) if en_encargo() else &""
	Arranque.paso("Sembrar el valle")
	mundo.construir(jugador.position, lugares)
	Arranque.paso("Poner el cielo y la gente")
	mundo.calidad(Ajustes.nivel())
	_cielo()
	if en_encargo():
		# Siempre te deja a 2 km de lo que buscas, y miras hacia allá
		var a := Operaciones.bajada(campana.operacion)
		var va := Operaciones.objetivo(campana.operacion) - a
		jugador.position = Vector3(a.x + 3.2, mundo.altura(a.x + 3.2, a.y - 1.0) + 0.1, a.y - 1.0)
		jugador.guinada = atan2(-va.x, -va.y)
	if de_noche():
		_fogata = mundo.fogata(Operaciones.JEFE + Vector2(-2.4, -2.6))
	# Las placas son solo del campo de tiro: en los encargos hay talibanes de verdad
	if en_encargo():
		for b in blancos:
			b.queue_free()
		blancos.clear()
	vista_mira.juego = self
	vista_mira.colocar($Pantalla)
	corporal.juego = self
	corporal.colocar($Pantalla)
	jugador.corporal = corporal
	nado.colocar($Pantalla, $Pantalla/Hud)
	jugador.nado = nado
	vainas.juego = self
	add_child(vainas)
	anemometro.juego = self
	add_child(anemometro)
	suelta.juego = self
	sacos.juego = self
	mundo.sacos = sacos
	add_child(sacos)
	hud.jugador = jugador
	hud.patrullas = patrullas
	hud.con_guardias = con_guardias
	patrullas.principal = self
	add_child(patrullas)
	rotura.juego = self
	exposicion.juego = self
	acustica.juego = self
	acustica.preparar()
	cobijo.juego = self
	add_child(rotura)
	volante.juego = self
	add_child(volante)
	encargo = Encargo.de(self)
	if encargo != null:
		encargo.juego = self
		add_child(encargo)
		if encargo is Caceria:
			_fogata = mundo.fogata(Caceria.CAMPAMENTO + Vector2(-2.4, -2.6))
	if con_guardias and not en_base:
		patrullas.desplegar(self)
	if not en_base and Dron.disponible(campana.operacion):
		dron = Dron.new()
		add_child(dron)
		dron.colocar(self, $Pantalla)
	if not en_base and DronChico.sirve(campana.operacion):
		chico = DronChico.new()
		add_child(chico)
		chico.colocar(self, $Pantalla)
	if en_encargo() and not campana.grupo().is_empty() and (encargo == null or not encargo.solo()):      # ahí van solo tú y, si acaso, tu observador
		escuadra = Escuadra.new()
		escuadra.juego = self
		escuadra.de_noche = de_noche()
		add_child(escuadra)
	hud.juego = self
	hud.blancos = blancos
	hud.clima = clima
	hud.vida = vida
	hud.inventario = inventario
	hud.fotos = pantalla_mochila._fotos
	Arranque.paso("Preparar la mochila")
	pantalla_mochila.juego = self
	pantalla_mochila._fotos.retratar()
	pantalla_mochila.cerrada.connect(func() -> void: get_tree().paused = false)
	var recupera := Operaciones.clase(campana.operacion) == &"recuperar" and not en_base
	var sitio := Vector3(8.0, 0, 1070.0) if not recupera else Operaciones.donde_esta_la_radio(campana.operacion)
	if mundo.abierto != null:
		sitio = Vector3(Abierto.REFUGIO.x + 7.0, 0, Abierto.REFUGIO.y - 5.0)
	sitio.y = mundo.altura(sitio.x, sitio.z)
	mostrar_bulto(inventario.dejar_mochila(sitio, recupera))
	if campana.alijo and not en_base:
		campana.alijo = false
		var alijo := Operaciones.donde_esta_el_alijo(campana.operacion)
		alijo.y = mundo.altura(alijo.x, alijo.z)
		mostrar_bulto(inventario.dejar_alijo(alijo))
	if mundo.nevado:
		if campana.vestuario.agarre() < 0.65:
			get_tree().create_timer(9.0, false).timeout.connect(_aviso_de_botas)
		aliento = Aliento.new()
		aliento.juego = self
		add_child(aliento)
		nevada.material = ShaderMaterial.new()
		(nevada.material as ShaderMaterial).shader = preload("res://juego/nevada.gdshader")
		nevada.set_anchors_preset(Control.PRESET_FULL_RECT)
		nevada.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$Pantalla.add_child(nevada)
		$Pantalla.move_child(nevada, lluvia.get_index() + 1)
	if not en_base:
		_amueblar()
		if mundo.abierto != null:
			mundo.abierto.sectores.empezar_en(jugador.global_position)
		fauna = Fauna.new()
		fauna.juego = self
		add_child(fauna)
	hud.boton.connect(_al_tocar)
	hud.rueda.connect(_al_girar)
	hud.soltado.connect(_al_soltar)
	mapa()
	for d in range(100, 2601, 100):
		hud.caidas.append(Balistica.correccion(d))
	desenfoque.visible = false
	var tubo := ShaderMaterial.new()
	tubo.shader = preload("res://juego/nocturna.gdshader")
	gafas.material = tubo
	jugador.piso.connect(_al_pisar)
	jugador.cayo.connect(vida.caida)
	jugador.aterrizo.connect(func() -> void:
		vida.ruido = maxf(vida.ruido, 0.62)
		sonar(&"paso", -8.0, 0.8))
	Arranque.paso("Cargar los sonidos")
	voces = Voces.new()
	voces.juego = self
	add_child(voces)
	for nombre: String in ["disparo", "cerrojo", "clic", "laser", "acero", "polvo", "paso", "ambiente", "recarga", "vacio", "alerta", "roce", "golpe",
			"tiro_308", "tiro_300", "tiro_50", "tiro_fusil", "tiro_762", "tiro_subfusil", "tiro_escopeta", "tiro_pistola", "tiro_45", "tiro_sil", "corredera", "cartucho", "recarga_corta", "tajo", "agua", "helicoptero", "estatica", "explosion", "silbido", "ladrido", "balido", "aves", "guacamayos", "vaina", "pano", "bengala", "clic_radio", "lata", "cuchara", "masticar", "tapa", "tragar", "blister", "venda", "inyectar", "tender", "disparo_338", "impacto_roca", "cristal", "cascajo", "combate_lejos", "apagon", "zambullida", "brazada", "vidrio_roto", "vela_abre", "vela_cae", "voz_radio_1", "voz_radio_2", "voz_radio_3"]:
		var voz := AudioStreamPlayer.new()
		voz.stream = sonido(nombre)
		voz.max_polyphony = 3
		voz.process_mode = Node.PROCESS_MODE_ALWAYS
		voz.bus = _bus(StringName(nombre))
		add_child(voz)
		_voces[StringName(nombre)] = voz
	for nombre: String in ["recarga_fusil", "recarga_escopeta", "bomba"]:
		if ResourceLoader.exists(TUYOS % nombre):
			var voz := AudioStreamPlayer.new()
			voz.stream = sonido(nombre)
			voz.bus = _bus(StringName(nombre))
			add_child(voz)
			_voces[StringName(nombre)] = voz
	_bosque = _de_fondo("bosque")
	_arroyo = _de_fondo("arroyo")
	(_voces[&"ambiente"] as AudioStreamPlayer).finished.connect(func() -> void: sonar(&"ambiente", -20.0))
	sonar(&"ambiente", -20.0)
	_lluvia_fuera = _de_lazo(&"lluvia_fuera")
	_lluvia_dentro = _de_lazo(&"lluvia_dentro")
	if en_base:
		_de_lazo(&"fogata", -15.0)
	_techo = bajo_techo()
	poner_lluvia(clima.lluvia)
	var guardado := ConfigFile.new()
	if guardado.load(ARCHIVO) == OK:
		hud.record = guardado.get_value("record", "metros", 0)
		aciertos = guardado.get_value("record", "aciertos", 0)
	_rehacer_tarjeta()
	poner_hora(campana.hora())
	Arranque.paso("Montar la base")
	if en_base:
		campamento = Campamento.new()
		campamento.juego = self
		add_child(campamento)
		base = PantallaBase.new()
		base.juego = self
		$Pantalla.add_child(base)
		base.entrar()
	elif foto == "":
		foto = campana.a_texto()
	panel_ajustes = PanelAjustes.new()
	panel_ajustes.juego = self
	panel_ajustes.process_mode = Node.PROCESS_MODE_ALWAYS
	$Pantalla.add_child(panel_ajustes)
	panel_ajustes.cerrado.connect(aplicar_ajustes)
	inventario.salto_abierto = false
	if en_encargo():
		salto = Salto.new()
		salto.juego = self
		add_child(salto)
	if not Punto.pendiente.is_empty() and encargo != null and Punto.sirve_en(campana.operacion):
		Punto.poner(self)
	elif encargo != null and encargo.solo():
		hud.avisar(encargo.bienvenida(), Hud.LETRA, 6.0)
	elif en_encargo() and Salto.entrada(campana) != &"helicoptero":
		salto.desde_el_helicoptero()
	elif en_encargo():
		insercion = Insercion.new()
		insercion.juego = self
		var baja := Operaciones.bajada(campana.operacion)
		insercion.lugar = Vector3(baja.x, mundo.altura(baja.x, baja.y), baja.y)
		add_child(insercion)
	if Arranque.abriendo():
		_terminar_de_abrir()


## Dibujar por primera vez es lo que más le pide al teléfono: solo después de unos cuadros se da por abierto.
func _terminar_de_abrir() -> void:
	Arranque.paso("Dibujar la base")
	for i in 20:
		await get_tree().process_frame
	Arranque.paso("Primeros segundos")
	await get_tree().create_timer(3.0, true, false, true).timeout
	Arranque.terminar()
	if Arranque.seguro and is_instance_valid(hud):
		hud.avisar("Modo seguro: gráficos al mínimo hasta que cierres el juego", Hud.AMBAR, 6.0)


# --- La salida de noche --------------------------------------------------------

func de_noche() -> bool:
	return not en_base and con_guardias and campana.operacion == &"infiltrar"


## En una salida con talibanes, no en el campo de tiro.
func en_encargo() -> bool:
	return not en_base and con_guardias and campana.operacion != &"" and Operaciones.LISTA[campana.operacion].guardias


func falta_al_objetivo() -> float:
	return Vector2(jugador.position.x, jugador.position.z).distance_to(Operaciones.objetivo(campana.operacion))


## Se puede adelantar el tiempo si vas de pie, lejos del punto de tiro y nadie sospecha ni anda cerca.
func puede_marchar() -> bool:
	if not en_encargo() or jugador.con_lente() or insercion_activa() or jugador.volando != null or falta_al_objetivo() < Operaciones.cerca(campana.operacion):
		return false
	return patrullas.guardias.all(func(g: Guardia) -> bool: return not g.en_pie or (g.sospecha < 5.0 and g.global_position.distance_to(jugador.global_position) > 170.0))


## La tableta del territorio, delante de los ojos.
func con_la_tableta() -> bool:
	return encargo is Territorio and (encargo as Territorio).tableta != null and (encargo as Territorio).tableta.abierta


func en_un_vivac() -> bool:
	return encargo is Territorio and not en_escena() and (encargo as Territorio).vivac.aqui() != &""


## Con la cabeza metida en la foto de la repisa.
func viendo_la_foto() -> bool:
	return encargo is Identificar and (encargo as Identificar).viendo_la_foto()


## Mientras manda una cámara de escena: la llegada o la salida en helicóptero.
## Miras por la cámara del dron: abajo todo sigue, y tú quieto.
func por_el_dron() -> bool:
	return (dron != null and dron.mirando) or (chico != null and chico.mirando)


## Por cuál estás mirando.
func el_dron() -> Dron:
	return chico if chico != null and chico.mirando else dron


## El que sale con el toque corto: el que elegiste o, si no se puede, el otro.
func dron_de_turno() -> Dron:
	var hay_chico := chico != null and chico.lo_llevas()
	if dron == null:
		return chico if hay_chico else null
	return chico if hay_chico and Ruedas.elegida(self, &"drones") == &"chico" else dron


func en_escena() -> bool:
	return insercion_activa() or (is_instance_valid(recogida) and recogida.en_escena())


## Qué toca para salir: nada, llamarlo o subir.
func paso_de_salida() -> StringName:
	if not en_encargo() or en_escena() or jugador.volando != null:
		return &""
	if is_instance_valid(recogida) and recogida.fase != Recogida.Fase.SE_VA:
		return &"abordar" if recogida.se_puede_subir() else &""
	if encargo != null and encargo.sale_por_su_cuenta():
		return &"bote" if encargo.puede_salir() else &""
	if not Operaciones.cumplida(campana.operacion, self):
		return &""
	return &"llamar" if en_salida() else &""


# --- Charlie Bravo ----------------------------------------------------------

const PAGA_REPORTE := 40        ## por cada abatido que confirma la base

## El apoyo con misiles, donde lo hay.
func misiles() -> Misiles:
	return (encargo as Territorio).misiles if encargo is Territorio else null


## El botón de la radio: si ya puede venir el helicóptero lo llama; si no, abre el canal.
func usar_radio() -> void:
	sonar(&"laser", -14.0, 0.6)
	if vida.pila_radio <= 0.0:
		hud.canal = false
		hud.avisar("Radio sin batería: usa Pilas AA de la MOCHILA", Hud.LED, 4.0)
	elif paso_de_salida() == &"llamar":
		pedir_extraccion()
	else:
		hud.canal = not hud.canal


func charlie_bravo(texto: String) -> void:
	hud.hablar("Charlie Bravo", texto, Escuadra.VOZ[&"base"], true)
	voces.decir(&"base", texto, true)


## Un murmullo sin palabras, para lo que no está grabado.
func murmurar(de_base: bool) -> void:
	if not _voces.has(&"voz_radio_1"):
		return
	var cual := StringName("voz_radio_%d" % (1 if de_base else randi_range(2, 3)))
	(_voces[cual] as AudioStreamPlayer).bus = &"Radio" if de_base else &"Voz"
	sonar(cual, -15.0, randf_range(0.95, 1.05))


## Con poca señal solo llega estática.
func hay_canal() -> bool:
	if senal >= 30.0:
		return true
	sonar(&"estatica", -9.0)
	charlie_bravo("…kshh… no te… kshh…")
	hud.avisar("Señal al %d %%: sube a una loma o a una cresta" % roundi(senal), Hud.AMBAR, 4.0)
	return false


## Hablar gasta batería, y más con poca señal: la radio sube la potencia.
func transmitir(cuanto := 1.0) -> void:
	vida.pila_radio = maxf(0.0, vida.pila_radio - 2.7 * (2.0 - senal / 100.0) * cuanto * (0.5 if campana.personaje == &"operador_radio" else 1.0))


func caidos() -> int:
	return caidos_antes + patrullas.guardias.size() - patrullas.en_pie()


## Confirma los abatidos y cómo está la escuadra. Cada confirmado se paga al volver.
func reportar() -> void:
	if not hay_canal():
		return
	transmitir()
	var nuevos := caidos() - reportados
	var mal := escuadra.heridos().size() if is_instance_valid(escuadra) else 0
	var baja := "" if mal == 0 else (" Copiado: un herido" if mal == 1 else " Copiado: %d heridos" % mal)
	if nuevos <= 0:
		charlie_bravo("Recibido, sin novedades.%s" % baja)
		return
	reportados += nuevos
	charlie_bravo("Confirmo %s. Van %d.%s" % ["un abatido" if nuevos == 1 else "%d abatidos" % nuevos, reportados, baja])


## Das tu posición y la base te dice lo que ve alrededor.
func pedir_coordenadas() -> void:
	if not hay_canal():
		return
	if _proxima_ubicacion > 0.0:
		charlie_bravo("El dron vuelve en %d s" % ceili(_proxima_ubicacion))
		return
	_proxima_ubicacion = 90.0
	transmitir(1.6)
	var cerca := patrullas.guardias.filter(func(g: Guardia) -> bool: return g.en_pie and g.visible and g.global_position.distance_to(jugador.global_position) < 700.0)
	if cerca.is_empty():
		charlie_bravo("Te tengo en cota %s. Nadie a menos de 700 m" % Hud.miles(hud.cota()))
		return
	cerca.sort_custom(func(a: Guardia, b: Guardia) -> bool: return a.global_position.distance_squared_to(jugador.global_position) < b.global_position.distance_squared_to(jugador.global_position))
	for g: Guardia in cerca:
		g.visto = true
	charlie_bravo("Te tengo. %s a menos de 700 m, el más cercano a %s, al %s" % ["Hay uno" if cerca.size() == 1 else "Hay %d" % cerca.size(), Escuadra.metros_a(cerca[0], jugador), Escuadra.rumbo_a(cerca[0], jugador)])


## Cuánto tapan los cerros hacia la base, que está al sur. En lo hondo y al pie de las laderas se pierde.
func medir_senal() -> float:
	var desde := jugador.global_position + Vector3(0, 1.6, 0)
	var tapado := 0.0
	for rumbo: float in [-1.1, -0.55, 0.0, 0.55, 1.1]:
		var hacia := Vector2(sin(rumbo), cos(rumbo))
		var tapa := -0.2
		for lejos: float in [25.0, 60.0, 120.0, 200.0, 320.0, 480.0, 700.0, 1000.0]:
			tapa = maxf(tapa, atan2(mundo.altura(desde.x + hacia.x * lejos, minf(desde.z + hacia.y * lejos, TerrenoDatos.SUR)) - desde.y, lejos))
		tapado += tapa / 5.0
	var s := 100.0 * (1.0 - smoothstep(0.04, 0.19, tapado))
	if is_instance_valid(escuadra):
		var r := escuadra.activo(&"operador_radio")
		if r != null and r.global_position.distance_to(jugador.global_position) < 40.0:
			s += 35.0 if r.con_panel else 25.0
	if campana.personaje == &"operador_radio":
		s += 25.0            # la radio grande la llevas tú
	# En la selva, la humedad y las copas se comen parte de la señal
	if mundo.selva != null:
		s = minf(s, 100.0) * lerpf(0.68, 0.95, cobertura(jugador.global_position))
	# En el Mirador hay un repetidor: desde ahí siempre se puede pedir el helicóptero
	if encargo is Territorio:
		s = maxf(s, 80.0 if &"antena" in (encargo as Territorio).limpios else 34.0)
	return clampf(maxf(s, 45.0 if en_salida() else 0.0), 0.0, 100.0)


## Pide el helicóptero, o dice por qué todavía no.
func pedir_extraccion() -> void:
	var paso := paso_de_salida()
	if not hay_canal():
		return
	if is_instance_valid(recogida) and recogida.fase == Recogida.Fase.VIENE:
		hud.avisar("Piloto: llego en %d:%02d. Aguanta" % [recogida.falta() / 60, recogida.falta() % 60], Colores.VERDE, 4.0)
	elif is_instance_valid(recogida) and recogida.fase == Recogida.Fase.POSADO:
		hud.avisar("Piloto: estoy en tierra. Sube", Colores.VERDE, 4.0)
	elif paso == &"llamar":
		transmitir(4.0)
		llamar_helicoptero()
	elif campana.operacion == &"" or not Operaciones.LISTA[campana.operacion].guardias or not con_guardias:
		charlie_bravo("En la práctica no hace falta helicóptero")
	elif encargo != null and encargo.sale_por_su_cuenta():
		charlie_bravo("Ahí no baja el helicóptero: sales en tu bote. Si es urgente, toca ABORTAR")
	elif not Operaciones.cumplida(campana.operacion, self):
		charlie_bravo("El helicóptero sale cuando cumplas. Si es urgente, toca ABORTAR")
	else:
		charlie_bravo("Te recojo en el %s. Si no puedes llegar, toca ABORTAR" % Operaciones.salida(campana.operacion))


# --- Abortar --------------------------------------------------------------------

## Extracción urgente: se puede pedir en cualquier momento, con señal y batería.
func abortar() -> void:
	if not hay_canal():
		return
	if not en_encargo():
		charlie_bravo("En la práctica no hace falta helicóptero")
		return
	if is_instance_valid(recogida) and recogida.fase != Recogida.Fase.SE_VA:
		charlie_bravo("Ya va en camino" if recogida.fase == Recogida.Fase.VIENE else "Está en tierra. Sube")
		return
	var claro := buscar_claro(jugador.global_position)
	if claro == Vector3.INF:
		charlie_bravo("Ahí no puede bajar. Muévete hacia un sitio más plano")
		return
	transmitir(4.0)
	if is_instance_valid(recogida):
		recogida.queue_free()
	recogida = Recogida.new()
	recogida.juego = self
	recogida.urgente = true
	recogida.lugar = claro
	recogida.llega = tarda_la_urgente() * _con_apoyo()
	add_child(recogida)
	var hasta := claro - jugador.global_position
	charlie_bravo("Copiado, cota %s. Llega en %d s, a %d m al %s. Busca el humo verde" % [Hud.miles(hud.cota()), roundi(recogida.llega), roundi(Vector2(hasta.x, hasta.z).length()), Escuadra.rumbo_de(hasta)])


## De 90 a 150 segundos: más con poca señal y con lluvia.
## Con Gonzalo en la salida, el helicóptero ya espera cerca.
func _con_apoyo() -> float:
	return 0.55 if campana.viene(&"apoyo") else 1.0


## Con Ramiro en la salida, las armas se ensucian la mitad.
func _con_armero() -> float:
	return 0.5 if campana.viene(&"armero") else 1.0


func tarda_la_urgente() -> float:
	return clampf((90.0 + 40.0 * (1.0 - senal / 100.0)) * (1.25 if clima.lluvia != Clima.Lluvia.NADA else 1.0), 90.0, 150.0)


## El sitio plano y sin nada encima más cercano. INF si no hay ninguno a menos de 170 m.
func buscar_claro(cerca: Vector3) -> Vector3:
	var espacio := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var hueco := CylinderShape3D.new()
	hueco.radius = 8.6
	hueco.height = 3.4
	q.shape = hueco
	q.collision_mask = 1
	for lejos in range(16, 171, 11):
		for k in 14:
			var a := TAU * (k / 14.0) + lejos * 0.37
			var x := cerca.x + cos(a) * lejos
			var z := cerca.z + sin(a) * lejos
			var y := mundo.altura(x, z)
			var menor := y
			var mayor := y
			for i in 8:
				var borde := mundo.altura(x + cos(TAU * i / 8.0) * 6.0, z + sin(TAU * i / 8.0) * 6.0)
				menor = minf(menor, borde)
				mayor = maxf(mayor, borde)
			if mayor - menor > 1.5 or mundo.fuentes.any(func(f: Vector3) -> bool: return Vector2(f.x - x, f.z - z).length() < 14.0):
				continue
			q.transform = Transform3D(Basis(), Vector3(x, mayor + 2.4, z))
			if espacio.intersect_shape(q, 1).is_empty():
				return Vector3(x, y, z)
	return Vector3.INF


func llamar_helicoptero() -> void:
	if paso_de_salida() != &"llamar":
		return
	if is_instance_valid(recogida):
		recogida.queue_free()
	recogida = Recogida.new()
	recogida.juego = self
	recogida.llega *= _con_apoyo()
	add_child(recogida)
	hud.avisar("Piloto: recibido, %s. Aguanta en el %s" % ["un minuto" if _con_apoyo() < 1.0 else "dos minutos", Operaciones.salida(campana.operacion)], Colores.VERDE, 5.0)
	var quedan := cargadores_tirados()
	if quedan.x > 0:
		charlie_bravo("Te quedan %d cargador%s en el suelo: valen %s" % [quedan.x, "" if quedan.x == 1 else "es", Hud.dolares(quedan.y)])


# --- Imagen y gafas nocturnas ---------------------------------------------------


func aplicar_ajustes() -> void:
	var g: Array = Ajustes.GRAFICOS[Ajustes.nivel()]
	Engine.max_fps = Ajustes.fps
	# La base dibuja la cuarta parte que el valle: ahí siempre va nítida, con los bordes suaves
	get_viewport().scaling_3d_scale = 1.0 if en_base and not Arranque.seguro else g[1]
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if Arranque.seguro else (Viewport.MSAA_2X if Ajustes.nivel() == 0 else Viewport.MSAA_4X) if en_base else g[2]
	if mundo != null and mundo.cesped != null:
		mundo.calidad(Ajustes.nivel())


# --- Mapa --------------------------------------------------------------------------

static var _mapas := {}              ## el del valle y el de la selva: se dibujan una sola vez
var _dibujando := -1

## El relieve visto desde arriba. La primera vez se dibuja aparte, para que el juego no se detenga.
func mapa() -> Texture2D:
	var cual := Selva.cara() if mundo.selva != null else (&"abierto" if mundo.abierto != null else mundo.mapa)
	if _mapas.has(cual):
		if _mapas[cual] is Image:
			_mapas[cual] = ImageTexture.create_from_image(_mapas[cual])
		return _mapas[cual]
	if _dibujando < 0:
		var datos := mundo.datos
		_dibujando = WorkerThreadPool.add_task(func() -> void: _guardar_mapa.call_deferred(cual, Mundo.imagen_mapa(datos, cual)))
	return null


static func _guardar_mapa(cual: StringName, imagen: Image) -> void:
	_mapas[cual] = imagen


func _exit_tree() -> void:
	nado.soltar()
	if _dibujando >= 0:
		WorkerThreadPool.wait_for_task_completion(_dibujando)


func alternar_nocturna() -> void:
	var en_mira := jugador.vista == Jugador.Vista.MIRA
	if nocturna:
		nocturna = false
	elif fuente_nocturna() == null:
		if inventario.nocturnas.objetos.is_empty():
			if inventario.traer(inventario.nocturnas) and fuente_nocturna() != null:
				alternar_nocturna()          # iba en la mochila: también sirve
				return
			hud.avisar("No llevas visión nocturna: ponla en la base" if inventario.nocturnas.objetos.is_empty() else "Ese casco no tiene montura para las gafas", Hud.AMBAR)
		elif inventario.nocturnas.objetos[0].dato("de_mano"):
			hud.avisar("El visor de mano no sirve por la mira: pon uno de mira", Hud.AMBAR)
		else:
			hud.avisar("Ese casco no tiene montura para las gafas", Hud.AMBAR)
		return
	elif vida.pila_gafas <= 0.0:
		hud.avisar("Gafas sin batería: usa Pilas AA de la MOCHILA", Hud.LED)
		return
	else:
		nocturna = true
		_por_clip = en_mira and con_clip()
		jugador.apuntando = false
		_destello = 0.0 if termica() else 0.5
		_reloj_calor = 0.0
		if termica():
			hud.avisar("Mira térmica: lo que tiene calor se ve blanco", Hud.LETRA, 2.5)
		elif not campana.es_noche():
			hud.avisar("Con luz de día las gafas se queman", Hud.AMBAR, 3.0)
	sonar(&"clic", -8.0, 0.7)
	poner_hora(campana.hora())


## Mirando por el rifle de precisión con un visor delante. La mira de otra arma no lo lleva.
func con_clip() -> bool:
	return jugador.vista == Jugador.Vista.MIRA and de_mira() and not inventario.clip.objetos.is_empty()


## Con qué se ve de noche ahora mismo: el visor de la mira, el de mano o las gafas del casco.
func fuente_nocturna() -> Objeto:
	if con_clip():
		return inventario.clip.objetos[0]
	if inventario.nocturnas.objetos.is_empty():
		return null
	var o := inventario.nocturnas.objetos[0]
	if o.dato("de_mano"):
		return null if jugador.con_lente() else o
	return o if Inventario.en_ranura(inventario.cabeza) in Inventario.CON_MONTURA else null


## La mira térmica encendida.
func termica() -> bool:
	if not nocturna:
		return false
	var o := fuente_nocturna()
	return o != null and o.dato("termica") == true


## Cuánto agranda la térmica por su cuenta: 1 hasta donde llega su lente, y lo demás es la misma imagen estirada.
func zoom_digital() -> float:
	return maxf(1.0, jugador.zoom() / maxf(jugador.aumentos()[0], 4.0)) if termica() and jugador.con_lente() else 1.0


## Cuántas veces más batería gasta la térmica con ese zoom digital: el doble 1,25, el triple 1,4 y seis veces 1,65.
static func gasto_digital(digital: float) -> float:
	return 1.0 + 0.25 * log(maxf(digital, 1.0)) / log(2.0)


var _calor: Array[ShaderMaterial] = []
var _reloj_calor := 0.0
var _tibios: Array[GeometryInstance3D] = []

## Marca lo que tiene calor: personas y animales del todo, motores y fuego un poco menos.
func _marcar_calor(si: bool) -> void:
	if _calor.is_empty():
		for g: float in [1.0, 0.55, 0.34]:
			var m := ShaderMaterial.new()
			m.shader = preload("res://juego/calor.gdshader")
			m.set_shader_parameter("grado", g)
			_calor.append(m)
	for n in _tibios:
		if is_instance_valid(n):
			n.material_overlay = null
	_tibios.clear()
	if fauna != null:
		fauna.poner_calor(si)
	if not si:
		return
	var fuentes: Array = []
	for g in patrullas.guardias:
		fuentes.append([g, 0 if g.en_pie else 1])
	if encargo != null:
		for q: Node in encargo.con_calor():
			fuentes.append([q, 1 if q is Camioneta or not (q as Guardia).en_pie else 0])
	if is_instance_valid(escuadra):
		for c in escuadra.gente:
			fuentes.append([c, 0])
	for c in volante.todos():
		if c.motor > 0.0 and (not c.suelta or c.contigo or c.tripulado or c.tropa.size() > 0):      # lo que lleva horas parado ya está frío
			fuentes.append([c, 1])
	if is_instance_valid(recogida):
		fuentes.append([recogida, 1])
	for f: Array in fuentes:
		if not is_instance_valid(f[0]):
			continue
		for n: GeometryInstance3D in (f[0] as Node).find_children("*", "MeshInstance3D", true, false):
			if n.has_meta(&"frio") or n.material_override is ShaderMaterial or (n.material_override is StandardMaterial3D and (n.material_override as StandardMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
				continue
			n.material_overlay = _calor[f[1]] if not por_el_dron() else el_dron().con_que_calor(f[1], f[0])
			_tibios.append(n)
	if patrullas.dormidos != null:            # los que duermen lejos también dan calor
		var n := patrullas.dormidos._dibujo
		n.material_overlay = _calor[0] if not por_el_dron() else el_dron().con_que_calor(0, n)
		_tibios.append(n)


## Con el visor en la mano no hay con qué sostener el arma.
func con_visor_en_mano() -> bool:
	if not nocturna or jugador.con_lente():
		return false
	var o := fuente_nocturna()
	return o != null and o.dato("de_mano") == true


## Antes de tirar o apuntar se guarda el visor de mano. Verdadero si lo tenía en la mano.
func _bajar_visor() -> bool:
	if not con_visor_en_mano():
		return false
	alternar_nocturna()
	jugador.en_mano.esconder()
	return true


func _laser(delta: float) -> void:
	var puesto := inventario.laser.objetos.is_empty() == false
	if _punto.mesh == null:
		var disco := SphereMesh.new()
		disco.radius = 1.0
		disco.height = 2.0
		disco.radial_segments = 10
		disco.rings = 5
		_punto.mesh = disco
		var hilo := CylinderMesh.new()
		hilo.top_radius = 1.0
		hilo.bottom_radius = 1.0
		hilo.height = 1.0
		hilo.radial_segments = 5
		_rayo.mesh = hilo
		for nodo: MeshInstance3D in [_punto, _rayo]:
			var luz := StandardMaterial3D.new()
			luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			luz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			luz.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			luz.disable_fog = true
			nodo.material_override = luz
			nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodo.top_level = true
			add_child(nodo)
	_punto.visible = laser_puesto and laser_se_ve() and jugador.vista != Jugador.Vista.TELEMETRO and not con_visor_en_mano() and not en_escena() and recargando <= 0.0
	_rayo.visible = false
	if not _punto.visible:
		return
	var datos: Color = inventario.laser.objetos[0].dato("punto")
	var de := jugador.en_mano.boca() if jugador.en_primera() and not jugador.con_lente() else jugador.boca()
	var ojo := jugador.camara_activa().global_position
	var sale := _boca_libre() if jugador.con_corporal() else jugador.ojos()
	var va := jugador.rumbo_del_arma() if jugador.con_corporal() else _hacia_la_cruz(sale)
	var toca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(sale, sale + va * 350.0, 1 | Guardia.CAPA))
	var fin: Vector3 = toca.position if not toca.is_empty() else sale + va * 350.0
	_punto.visible = not toca.is_empty()
	var lejos := ojo.distance_to(fin) * jugador.campo() if jugador.con_lente() else ojo.distance_to(fin)
	_punto.global_transform = Transform3D(Basis().scaled(Vector3.ONE * maxf(0.006, lejos * 0.0030)), fin + (ojo - fin).normalized() * 0.03)
	(_punto.material_override as StandardMaterial3D).albedo_color = datos
	# El rayo se ve de noche: rojo tenue, o claro con visión nocturna
	if (nocturna or campana.es_noche()) and not jugador.con_lente() and de.distance_to(fin) > 0.6:
		_rayo.visible = true
		var largo := minf(de.distance_to(fin), 120.0)
		var hacia := de.direction_to(fin)
		_rayo.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, hacia)).scaled_local(Vector3(0.0022, largo, 0.0022)), de + hacia * largo * 0.5)
		(_rayo.material_override as StandardMaterial3D).albedo_color = Color(datos, 0.55 if nocturna else 0.16)


## El infrarrojo solo aparece con visión nocturna.
func laser_se_ve() -> bool:
	return not inventario.laser.objetos.is_empty() and ((nocturna and not termica()) or not inventario.laser.objetos[0].dato("ir"))


## La que tiene selector pasa de tiro a tiro a ráfaga, y al revés.
func cambiar_modo() -> void:
	var a := inventario.cargado(arma)
	if a == null:
		return
	if not datos_arma().has("selector"):
		if de_mira() and Armeria.de_cerrojo(a.id):
			guarda_vaina = not guarda_vaina
			sonar(&"clic", -6.0, 0.9)
			hud.avisar("Cerrojo despacio: guardas la vaina, no suena ni brilla" if guarda_vaina else "La vaina cae al suelo", Hud.AMBAR, 2.5)
		return
	a.auto = not a.auto
	sonar(&"clic", -4.0, 0.75)
	hud.avisar("Automático: mantén FUEGO" if a.auto else "Semiautomático: un tiro por toque", Hud.AMBAR, 2.0)


func alternar_laser() -> void:
	laser_puesto = not laser_puesto
	sonar(&"clic", -9.0, 1.25)
	if laser_puesto and not laser_se_ve():
		hud.avisar("Láser infrarrojo encendido: lo ves con visión nocturna", Hud.AMBAR, 3.0)


func deslumbrar(cuanto: float) -> void:
	if nocturna and not termica():
		_destello = minf(1.0, _destello + cuanto)


func _gafas(delta: float) -> void:
	if nocturna and (fuente_nocturna() == null or (_por_clip and jugador.vista != Jugador.Vista.MIRA)):
		# Salió de la mira, o se quitó lo que llevaba
		nocturna = false
		poner_hora(campana.hora())
	jugador.manos_ocupadas = con_visor_en_mano() or anemometro.sube > 0.0
	gafas.visible = nocturna and not en_escena() and not por_el_dron()
	$Pantalla/Copia.visible = gafas.visible
	var con_calor := termica() if not por_el_dron() else el_dron().optica == Dron.Optica.TERMICO
	if con_calor:
		_reloj_calor -= delta
		if _reloj_calor <= 0.0:
			_reloj_calor = 0.6
			_marcar_calor(true)
	elif not _tibios.is_empty():
		_marcar_calor(false)
	jugador._camara_mira.set_cull_mask_value(Guardia.CAPA_HAZ, not con_calor)
	(gafas.material as ShaderMaterial).set_shader_parameter("termica", 1.0 if con_calor else 0.0)
	if con_calor:
		(gafas.material as ShaderMaterial).set_shader_parameter("realce", lerpf(16.0, 2.6, clampf(clima.luz(), 0.0, 1.0)))
	if not nocturna:
		return
	var datos: Dictionary = Objeto.CATALOGO[fuente_nocturna().id]
	var digital := zoom_digital()
	vida.pila_gafas = maxf(0.0, vida.pila_gafas - delta * 100.0 / (datos.dura as float) * gasto_digital(digital))
	(gafas.material as ShaderMaterial).set_shader_parameter("digital", digital)
	(gafas.material as ShaderMaterial).set_shader_parameter("grano", 0.25 + 0.75 * jugador.parte_del_zoom() if con_clip() else 0.0)
	if vida.pila_gafas <= 0.0:
		alternar_nocturna()
		hud.avisar("Las gafas se quedaron sin batería: usa Pilas AA", Hud.LED)
		return
	# El fuego, los faros y las bengalas queman la imagen si los tienes de frente
	var fijo := 0.0 if campana.es_noche() else 0.93
	var ojo := jugador.camara_activa()
	var luces: Array[Vector3] = []
	if _fogata != null:
		luces.append(_fogata.global_position)
	for c in volante.todos():
		if c.con_faros() and not c.contigo:
			luces.append(c.global_position + Vector3(0, 1.0, 0))
	if is_instance_valid(patrullas.bengala):
		var cae := patrullas.bengala.global_position - ojo.global_position
		fijo = maxf(fijo, 0.85 * patrullas.bengala._luz.light_energy / 11.0 * (1.0 - smoothstep(0.25, 1.5, (-ojo.global_basis.z).angle_to(cae))) * (1.0 - smoothstep(150.0, 600.0, cae.length())))
	for l in luces:
		var angulo := (-ojo.global_basis.z).angle_to(l - ojo.global_position)
		fijo = maxf(fijo, 0.75 * (1.0 - smoothstep(20.0, 260.0, l.distance_to(ojo.global_position) / jugador.zoom())) * (1.0 - smoothstep(0.05, 0.55, angulo)))
	if con_calor:
		fijo = 0.0
	_destello = maxf(fijo, move_toward(_destello, 0.0, delta * 1.3))
	var tubo := gafas.material as ShaderMaterial
	var f: Color = datos.fosforo
	tubo.set_shader_parameter("fosforo", Vector3(f.r, f.g, f.b))
	tubo.set_shader_parameter("ganancia", datos.ganancia)
	tubo.set_shader_parameter("tubo", 0.80 if datos.has("de_mano") else 1.0)
	tubo.set_shader_parameter("circulo", 0.0 if jugador.con_lente() else 1.0)
	tubo.set_shader_parameter("destello", _destello)
	tubo.set_shader_parameter("bateria", vida.pila_gafas / 100.0)
	tubo.set_shader_parameter("aspecto", gafas.size.x / maxf(gafas.size.y, 1.0))
	tubo.set_shader_parameter("instante", fposmod(clima.tiempo, 60.0))


func insercion_activa() -> bool:
	return is_instance_valid(insercion) and insercion.activa


func _marchar(delta: float) -> void:
	hud.puede_marchar = puede_marchar()
	if marcha and (not hud.puede_marchar or not hud.moviendose):
		if not hud.puede_marchar:
			hud.avisar("Hay alguien cerca: el tiempo vuelve a su ritmo" if falta_al_objetivo() > Operaciones.cerca(campana.operacion) else ("Ya estás a 2 km: busca desde dónde verlo" if de_noche() else "Ya estás cerca: el tiempo vuelve a su ritmo"), Hud.AMBAR, 4.0)
			hud.carrera = false
		marcha = false
	Engine.time_scale = 4.0 if marcha else 1.0
	hud.marcha = marcha
	if de_noche():
		hud.objetivo = falta_al_objetivo() if patrullas.jefe != null and patrullas.jefe.en_pie else -1.0
	else:
		hud.objetivo = falta_al_objetivo() if en_encargo() and falta_al_objetivo() > Operaciones.cerca(campana.operacion) and not Operaciones.cumplida(campana.operacion, self) else -1.0
	if _fogata != null:
		_fogata.light_energy = 9.0 + 1.2 * sin(clima.tiempo * 9.0) + 0.8 * sin(clima.tiempo * 23.0)


# --- Base y salidas ----------------------------------------------------------

## Todo lo que viste el operador, junto: ropa, casco, auricular y buff.
func traje() -> Dictionary:
	var t := campana.vestuario.puesto.duplicate()
	t[&"cabeza"] = Inventario.en_ranura(inventario.cabeza)
	t[&"oidos"] = Inventario.en_ranura(inventario.oidos)
	t[&"cara"] = Inventario.en_ranura(inventario.cara)
	t[&"rifle"] = Inventario.en_ranura(inventario.arnes)
	t[&"pistola"] = Inventario.en_ranura(inventario.pistolera)
	t[&"larga"] = Inventario.en_ranura(inventario.colgada)
	t[&"portaplacas"] = Inventario.en_ranura(inventario.torso)
	t[&"filo"] = Inventario.en_ranura(inventario.filo)
	t[&"panel"] = Inventario.en_ranura(inventario.panel) if energia.modo == Energia.Modo.MOCHILA else &""
	t[&"capa"] = Inventario.en_ranura(inventario.capa)
	t[&"mochila"] = Inventario.en_ranura(inventario.espaldar)
	t[&"gafas"] = &"arriba" if not inventario.nocturnas.objetos.is_empty() and not inventario.nocturnas.objetos[0].dato("de_mano") else &""
	if campana.personaje != &"francotirador":
		var suya: Dictionary = Retratos.CONTACTOS.filter(func(c: Dictionary) -> bool: return c.id == campana.personaje)[0].cara
		for que: StringName in [&"piel", &"pelo", &"barba", &"rostro", &"lentes"]:
			if suya.has(que):
				t[que] = suya[que]
		if t.get(&"cabeza", &"") == &"" and suya.cabeza in [&"coleta", &"rizos"]:
			t[&"cabeza"] = suya.cabeza
		t[&"rol"] = campana.personaje
	var primera: Objeto = inventario.cargado(&"rifle")
	t[&"arma"] = primera.acabado if primera != null and primera.acabado != &"" else &"fabrica"
	t[&"cargador_rifle"] = &"" if primera == null else primera.montado
	for par: Array in [["larga", inventario.colgada], ["pistola", inventario.pistolera]]:
		var o: Objeto = null if par[1].objetos.is_empty() else par[1].objetos[0]
		t[StringName("acabado_" + par[0])] = &"fabrica" if o == null or o.acabado == &"" else o.acabado
		t[StringName("cargador_" + par[0])] = &"" if o == null else o.montado
	t[&"apariencia"] = {&"rifle": Apariencia.de(primera), &"larga": Apariencia.de(inventario.cargado(&"larga")), &"pistola": Apariencia.de(inventario.cargado(&"pistola"))}
	for que in Objeto.PIEZAS:
		t[que] = &"" if primera == null else primera.get(que)
		t[StringName(que + "_larga")] = &"" if inventario.colgada.objetos.is_empty() else inventario.colgada.objetos[0].get(que)
	t[&"mira_pistola"] = &"" if inventario.pistolera.objetos.is_empty() else inventario.pistolera.objetos[0].mira
	t[&"clip"] = Inventario.en_ranura(inventario.clip)
	t[&"laser"] = Inventario.en_ranura(inventario.laser)
	return t


## Cambia la figura del valle y lo que la ropa hace: cuánto te ven, el frío, el agua y el ruido.
func vestir() -> void:
	var primera: Objeto = inventario.cargado(&"rifle")
	campana.vestuario.puesto[&"arma"] = primera.acabado if primera != null and primera.acabado != &"" else &"fabrica"
	inventario.ajustar_chaleco()
	jugador.vestir(traje())
	_ver_que_tienes()
	_poner_la_mira()
	pantalla_mochila.poner_traje(traje())
	_medir_ropa()


func _aviso_de_botas() -> void:
	hud.avisar("Tus botas resbalan en la nieve: cuidado en las laderas", Hud.AMBAR, 6.0)


## Cuánto te ven y cuánto abriga lo que llevas. Cambia al anochecer.
func _medir_ropa() -> void:
	var ropa := campana.vestuario
	var noche := campana.es_noche()
	# De noche, sobre la nieve lo negro se recorta: ahí también conviene el blanco
	var se_ve := ropa.se_ve(&"nieve" if mundo.nevado else (&"noche" if noche else (&"monte" if mundo.selva != null else &"arido"))) * (0.55 if noche else 1.0)
	if not inventario.cara.objetos.is_empty():
		se_ve *= 0.96
	if Inventario.en_ranura(inventario.cabeza) == &"boonie":
		se_ve *= 0.94
	jugador.se_nota = se_ve / 0.96 * (0.88 if campana.personaje == &"intel" else 1.0)
	vida.ropa_frio = ropa.frio() * (1.0 if not inventario.cara.objetos.is_empty() else 1.06) * (0.5 if campana.personaje == &"temporada" else (0.67 if campana.viene(&"temporada") else 1.0))
	vida.gasto = 0.67 if campana.personaje == &"temporada" else 1.0
	vida.sangrado = 0.6 if campana.personaje == &"medico" else 1.0
	vida.rinde = 1.5 if campana.personaje == &"medico" else 1.0
	vida.ropa_moja = ropa.moja()
	vida.ropa_ruido = ropa.ruido()
	jugador.agarre = ropa.agarre()
	jugador.agarre_hielo = ropa.agarre(true)
	jugador.estorbo = ropa.estorbo()


## Sale de la base al valle con el encargo elegido. Vuelve a cargar la escena para empezar limpio.
func desplegar() -> void:
	campana.pasar(20)
	# Hay encargos con hora fija: la infiltración, a las 23:00, y los Escombros, al alba
	if Operaciones.LISTA[campana.operacion].has("hora"):
		campana.pasar(posmod((Operaciones.LISTA[campana.operacion].hora as int) - campana.minutos, 24 * 60))
	campana.informe = {}
	campana.inventario.almacen = null
	campana.anterior = campana.hacer_kit("Anterior")
	con_guardias = Operaciones.LISTA[campana.operacion].guardias
	foto = campana.a_texto()
	campana.guardar()
	Punto.borrar()
	en_base = false
	_recargar_escena()


## `a_salvo`: subió al helicóptero, o era práctica. Si no, abandona y no cobra.
func volver_a_base(a_salvo: bool) -> void:
	Punto.borrar()
	inventario.recuperar_mochila(campana.deposito)        # si quedó en el suelo, te la trajeron
	var datos: Dictionary = Operaciones.LISTA[campana.operacion]
	var a := Operaciones.avance(campana.operacion, self)
	var cumplio := a_salvo and Operaciones.cumplida(campana.operacion, self)
	var urgente := a_salvo and is_instance_valid(recogida) and recogida.urgente
	var pago := 0
	if a_salvo:
		pago = Operaciones.pago_urgente(campana.operacion, self) if urgente else Operaciones.pago(campana.operacion, self)
	campana.pasar(30)
	if not mundo.nevado:
		campana.lluvia = clima.lluvia != Clima.Lluvia.NADA
	var por_reportes := reportados * PAGA_REPORTE if a_salvo and datos.guardias else 0
	campana.presupuesto += pago + por_reportes
	var perdido := 0 if a_salvo else inventario.perder_hallado()
	inventario.hacer_propio()
	campana.informe = {"perdido": perdido, "nombre": datos.nombre, "cumplida": cumplio, "abortada": urgente and not cumplio, "salvo": a_salvo, "avance": "%d de %d %s" % a, "pago": pago, "disparos": disparos, "impactos": impactos,
		"descubierto": descubierto, "minutos": int(clima.tiempo / 60.0), "reportados": reportados, "por_reportes": por_reportes}
	Misiones.sumar_salida(self, cumplio, a_salvo)
	if campana.operacion != &"practica":
		Cuaderno.operacion(campana, campana.operacion, "Cumplida" if cumplio else ("Abortada" if urgente else ("De vuelta" if a_salvo else "Abandonada")), caidos() if datos.guardias else 0, pago + por_reportes, disparos, impactos, int(clima.tiempo / 60.0), campana.escuadra.is_empty())
	vida.salud = maxf(vida.salud, 30.0)
	vida.sangra.clear()
	if cumplio and datos.guardias:
		for quien: StringName in [&"mando", &"intel", &"apoyo"]:
			campana.confianza[quien] = mini(5, campana.confianza.get(quien, 0) + 1)
	while inventario.gastar(&"radio"):
		pass
	if datos.guardias:
		campana.temor = false             # el miedo dura una misión
	if encargo != null:
		encargo.al_volver(cumplio)
		campana.informe["insignia"] = "Leyenda Fantasma" if campana.temor else ""
	campana.anotar("%s: %s" % [datos.nombre, "cumplida" if cumplio else ("abortada" if urgente else "de vuelta" if a_salvo else "abandonada")], pago + por_reportes)
	campana.guardar()
	foto = ""
	en_base = true
	_recargar_escena()


func reintentar() -> void:
	if hud.hoja != &"abatido":
		Punto.borrar()                   # EMPEZAR DE NUEVO, desde la pausa
	elif Punto.sirve_en(campana.operacion) and Punto.seguir(self):
		return
	if foto != "":
		var salvado: Array = inventario.fuerte.objetos + inventario.llavero.objetos
		campana = Campana.de_texto(foto)
		# Lo que alcanzaste a poner en la caja fuerte y en el llavero no se pierde
		for o: Objeto in salvado:
			if o.hallado and not campana.inventario.fuerte.guardar(o):
				campana.inventario.llavero.guardar(o)
	con_guardias = hud.con_guardias
	_recargar_escena()


func _recargar_escena() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()


## Guarda al salir de la app, y el botón Atrás del teléfono hace lo mismo que el de la pantalla.
func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_PAUSED or que == NOTIFICATION_APPLICATION_RESUMED:
		Arranque.en_pausa(que == NOTIFICATION_APPLICATION_PAUSED)
	if not is_node_ready():
		return
	if que == NOTIFICATION_APPLICATION_PAUSED and en_base:
		campana.guardar()
	elif que == NOTIFICATION_APPLICATION_PAUSED or que == NOTIFICATION_WM_CLOSE_REQUEST:
		Punto.guardar(self)
	elif que == NOTIFICATION_WM_GO_BACK_REQUEST:
		if por_el_dron():
			el_dron().mirar(false)
		elif con_la_tableta():
			(encargo as Territorio).tableta.cerrar()
		elif panel_ajustes.visible:
			panel_ajustes.atras()
		elif en_base and hud.hoja == &"":
			if not base.atras():
				campana.guardar()
				get_tree().quit()
		elif pantalla_mochila.visible:
			pantalla_mochila._tocar(&"cerrar")
		elif hud.hoja == &"":
			_al_tocar(&"menu")
		elif hud.hoja == &"menu":
			_al_tocar(&"seguir")
		elif hud.hoja == &"dejar":
			_al_tocar(&"menu")
		elif hud.hoja == &"editor":
			_al_tocar(&"ed_listo")


func en_salida() -> bool:
	var ahi := Vector2(_inicio.x, _inicio.z) if encargo == null else Operaciones.recogida(campana.operacion)
	return Vector2(jugador.position.x, jugador.position.z).distance_to(ahi) < Operaciones.RADIO_SALIDA


## Luz según la hora: amanecer y tarde cálidos, noche azul. [hora, luz ambiente, color, sol, color del sol, niebla, claro, oscuro, horizonte]
const LUCES: Array = [
	[0.0, 0.30, "6f86b4", 0.10, "9fb4e0", "1b2230", "2a3344", "11161f", "202838"],
	[5.0, 0.32, "7488b4", 0.10, "9fb4e0", "222a38", "313b4e", "141a24", "2a3344"],
	[6.6, 0.62, "b9a9a6", 0.62, "ffc99a", "8d8480", "b49c8e", "4d4a52", "b79a86"],
	[9.0, 0.86, "bdc9db", 0.78, "edf2ff", "9ea7ab", "b3babf", "4d5761", "a8b0b3"],
	[16.5, 0.86, "bdc9db", 0.78, "edf2ff", "9ea7ab", "b3babf", "4d5761", "a8b0b3"],
	[18.4, 0.60, "b99f92", 0.80, "ffb27a", "93796a", "c79a7a", "4a4048", "c08e6c"],
	[20.0, 0.32, "7186b4", 0.12, "9fb4e0", "232b3a", "333d50", "151b26", "2c3546"],
	[24.0, 0.30, "6f86b4", 0.10, "9fb4e0", "1b2230", "2a3344", "11161f", "202838"]]

func poner_hora(hora: float) -> void:
	var i := 0
	while i < LUCES.size() - 2 and hora >= LUCES[i + 1][0]:
		i += 1
	var a: Array = LUCES[i]
	var b: Array = LUCES[i + 1]
	var t := smoothstep(0.0, 1.0, inverse_lerp(a[0], b[0], hora))
	var mezcla := func(k: int) -> Color: return Color(a[k] as String).lerp(Color(b[k] as String), t)
	var sol := $Sol as DirectionalLight3D
	sol.light_energy = lerpf(a[3], b[3], t)
	sol.light_color = mezcla.call(4)
	var limpio := jugador.ambiente_mira()
	for e: Environment in [($Ambiente as WorldEnvironment).environment, limpio]:
		if e == null:
			continue
		# Las gafas suman su propia luz infrarroja
		e.ambient_light_energy = lerpf(a[1], b[1], t) * (2.1 if nocturna and not termica() and campana.es_noche() else 1.0)
		if en_base:
			# En la base se ve bien a cualquier hora; en las misiones la noche sigue oscura
			e.ambient_light_energy = maxf(e.ambient_light_energy, 0.70)
		e.ambient_light_color = mezcla.call(2)
		e.fog_light_color = (mezcla.call(5) as Color).lerp(Color("b08a5c") if not campana.es_noche() else Color("3a2e22"), 0.85 * clima.arena())
		e.fog_density = _niebla_base * Ajustes.bruma / 100.0 * mundo.aire_espeso * (clima.niebla_por_el_lente() if e == limpio else clima.niebla())
		if e == limpio and Ajustes.nivel() == 0 and mundo.selva == null and not mundo.nevado:
			e.fog_density *= 1.3          # en BAJA la mira no lleva el efecto del aire: la bruma hace las dos cosas
		e.fog_sky_affect = clampf((clima.niebla() - 2.0) / 9.0, 0.0, 0.92)
	var cielo := ($Ambiente as WorldEnvironment).environment.sky.sky_material as ShaderMaterial
	cielo.set_shader_parameter("claro", mezcla.call(6))
	cielo.set_shader_parameter("oscuro", mezcla.call(7))
	cielo.set_shader_parameter("horizonte", mezcla.call(8))
	if mundo.nevado:
		# Aire helado: la nieve devuelve la luz, la bruma es blanca de día y azul de noche
		var dia := smoothstep(0.35, 0.8, lerpf(a[1], b[1], t) as float)
		for e: Environment in [($Ambiente as WorldEnvironment).environment, limpio]:
			if e != null:
				e.fog_light_color = e.fog_light_color.lerp(Color("c3ced9").darkened(0.18 * clima.nieve()), 0.85 * dia)
				e.ambient_light_color = e.ambient_light_color.lerp(Color("ccd4de"), 0.8 * dia)
				e.ambient_light_energy *= 1.0 + 0.25 * (1.0 - dia)
		cielo.set_shader_parameter("claro", (mezcla.call(6) as Color).lerp(Color("dfe6ee"), 0.75 * dia))
		cielo.set_shader_parameter("oscuro", (mezcla.call(7) as Color).lerp(Color("7f93ab"), 0.75 * dia))
		cielo.set_shader_parameter("horizonte", (mezcla.call(8) as Color).lerp(Color("cdd7e1"), 0.85 * dia))
	if mundo.selva != null:
		# Aire húmedo: niebla verdosa y clara de día
		var dia := smoothstep(0.35, 0.8, lerpf(a[1], b[1], t) as float)
		for e: Environment in [($Ambiente as WorldEnvironment).environment, limpio]:
			if e != null:
				e.fog_light_color = e.fog_light_color.lerp(Color("a9b79a"), 0.75 * dia)
				e.ambient_light_color = e.ambient_light_color.lerp(Color("cdd8b4"), 0.6 * dia)
				e.ambient_light_energy *= 1.0 + 0.18 * dia
		cielo.set_shader_parameter("claro", (mezcla.call(6) as Color).lerp(Color("dde4d2"), 0.7 * dia))
		cielo.set_shader_parameter("oscuro", (mezcla.call(7) as Color).lerp(Color("8f9b8c"), 0.7 * dia))
		cielo.set_shader_parameter("horizonte", (mezcla.call(8) as Color).lerp(Color("a9b79a"), 0.85 * dia))
	for e: Environment in [($Ambiente as WorldEnvironment).environment, limpio]:
		if e != null:
			nado.enturbiar(e)
			if el_dron() != null:
				el_dron().aclarar(e)
	mundo.reflejar((mezcla.call(6) as Color).lerp(mezcla.call(8), 0.5))


## Ruido para las nubes: se calcula al abrir, sin imágenes guardadas.
func _cielo() -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = 9
	ruido.frequency = 0.012
	ruido.fractal_octaves = 5
	var imagen := ruido.get_seamless_image(256, 256)
	imagen.generate_mipmaps()
	var ambiente := ($Ambiente as WorldEnvironment).environment
	(ambiente.sky.sky_material as ShaderMaterial).set_shader_parameter("ruido", ImageTexture.create_from_image(imagen))


func poner_lluvia(cual: Clima.Lluvia) -> void:
	clima.lluvia = cual
	var llueve := cual != Clima.Lluvia.NADA
	mundo.mojar(1.0 if llueve else 0.0)
	mundo.hay_polvo(not llueve)


## Bajo una casa o la carpa de la base, la lluvia suena sorda sobre el techo.
func bajo_techo() -> float:
	return 1.0 if en_base or mundo.cielo_abierto(jugador.global_position) <= 0.0 else 0.0


## Las dos lluvias suenan siempre a la vez; al cruzar la puerta una baja y la otra sube en 0,4 s.
func _oir_lluvia(delta: float) -> void:
	_techo = move_toward(_techo, bajo_techo(), delta / 0.4)
	_llueve = move_toward(_llueve, clima.agua(), delta / 1.5)
	_lluvia_fuera.volume_db = -13.0 + linear_to_db(maxf(_llueve * cos(_techo * PI * 0.5), 0.0001))
	_lluvia_dentro.volume_db = -11.0 + linear_to_db(maxf(_llueve * sin(_techo * PI * 0.5), 0.0001))


func _bus(cual: StringName) -> StringName:
	var b := Ajustes.bus_de(cual)
	return &"Inicio" if en_base and b == &"Ambiente" else b


func _de_lazo(cual: StringName, volumen := -80.0) -> AudioStreamPlayer:
	var voz := AudioStreamPlayer.new()
	voz.stream = sonido(cual)
	voz.volume_db = volumen
	voz.bus = _bus(cual)
	voz.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(voz)
	voz.play()
	return voz


## Grabaciones que git no lleva (ver sonidos/tuyos/LEEME.md). Si falta una, suena la sintetizada.
const TUYOS := "res://sonidos/tuyos/%s.ogg"
const EN_SU_LUGAR := {&"recarga_fusil": &"recarga", &"recarga_escopeta": &"cartucho", &"bomba": &"corredera"}

var _bosque: AudioStreamPlayer
var _arroyo: AudioStreamPlayer

## Un sonido largo que se repite sin corte, si está.
func _de_fondo(nombre: String) -> AudioStreamPlayer:
	if not ResourceLoader.exists(TUYOS % nombre):
		return null
	var voz := AudioStreamPlayer.new()
	voz.stream = sonido(nombre)
	(voz.stream as AudioStreamOggVorbis).loop = true
	voz.volume_db = -60.0
	voz.bus = _bus(StringName(nombre))
	voz.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(voz)
	voz.play()
	return voz


## Más lejos del agua, más bajo; a 70 m de la orilla ya no se oye.
func _oir_arroyo(delta: float) -> void:
	if _arroyo == null:
		return
	var lejos := 70.0
	for f in mundo.fuentes:
		if f.y > 6.0:                 # los pozos no suenan
			lejos = minf(lejos, Vector2(f.x - jugador.position.x, f.z - jugador.position.z).length() - f.y)
	var v := -60.0 if lejos >= 70.0 or en_base else -11.0 - 32.0 * sqrt(maxf(lejos, 0.0) / 70.0)
	_arroyo.volume_db = move_toward(_arroyo.volume_db, v, delta * 30.0)


static func sonido(nombre: String) -> AudioStream:
	return load(TUYOS % nombre if ResourceLoader.exists(TUYOS % nombre) else "res://sonidos/%s.wav" % nombre)


## El bosque: fuerte en la selva, suave en la base, lejano en el valle. De noche baja y la lluvia lo tapa.
func _oir_bosque(delta: float) -> void:
	if _bosque == null:
		return
	var v := -8.0 if mundo.selva != null else (-17.0 if en_base else (-25.0 if not mundo.nevado else -34.0))
	if campana.es_noche():
		v -= 9.0
	v -= clima.agua() * 3.0
	_bosque.volume_db = move_toward(_bosque.volume_db, v, delta * 22.0)


var _aturdido := 0.0             ## segundos sin oír pasos después de un tiro propio

## Cuánto ruido quita lo que llevas en los oídos, de 0 a 1.
func aisla() -> float:
	return 0.0 if inventario.oidos.objetos.is_empty() else inventario.oidos.objetos[0].dato("aisla", 0.0)


## A cuántos metros oyes los pasos ahora: la lluvia y tus propios tiros los tapan, menos cuanto mejor aísle el auricular.
func oye_pasos() -> float:
	if inventario.oidos.objetos.is_empty() or _aturdido > 0.0:
		return 0.0
	var tapa := 0.0 if clima.lluvia == Clima.Lluvia.NADA else 0.35
	return (inventario.oidos.objetos[0].dato("oye", 0.0) as float) * (1.0 - tapa * (1.0 - aisla()))


func sonar(cual: StringName, volumen := 0.0, tono := 1.0) -> void:
	if String(cual).begins_with("disparo") or String(cual).begins_with("tiro_") or cual == &"explosion":
		volumen -= 10.0 * aisla()
	var voz: AudioStreamPlayer = _voces[cual if _voces.has(cual) else EN_SU_LUGAR[cual]]
	voz.volume_db = volumen
	voz.pitch_scale = tono
	if voz.bus == Acustica.TAPADO:
		voz.bus = _bus(cual)
	voz.play()


## Algo que suena en un sitio: si hay un muro o un cerro en medio, llega apagado. `volumen` ya trae lo que se pierde por la distancia.
func sonar_en(cual: StringName, p: Vector3, volumen := 0.0, tono := 1.0) -> void:
	var tapa := acustica.tapado(p)
	sonar(cual, volumen - (Acustica.PIERDE if tapa else 0.0), tono)
	if tapa:
		_voces[cual if _voces.has(cual) else EN_SU_LUGAR[cual]].bus = Acustica.TAPADO


var _voz_eco: AudioStreamPlayer

## El tiro que vuelve del cerro: tiene su propia voz, para no cortar la de tu arma.
func sonar_eco(cual: StringName, volumen: float, tono: float) -> void:
	if _voz_eco == null:
		_voz_eco = AudioStreamPlayer.new()
		_voz_eco.max_polyphony = 4
		_voz_eco.bus = Acustica.ECO
		add_child(_voz_eco)
	var suya: AudioStream = (_voces[cual if _voces.has(cual) else EN_SU_LUGAR[cual]] as AudioStreamPlayer).stream
	if _voz_eco.stream != suya:
		_voz_eco.stream = suya
	_voz_eco.volume_db = volumen
	_voz_eco.pitch_scale = tono
	_voz_eco.play()


func _physics_process(delta: float) -> void:
	_reloj += delta
	_oir_bosque(delta)
	_oir_arroyo(delta)
	_oir_lluvia(delta)
	if _baja_en > 0.0:
		_baja_en -= delta
		if _baja_en <= 0.0:
			apuntar(false)
	_marchar(delta)
	var teclas := Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
	sigilo.avanzar(delta)
	if dron != null:
		dron.avanzar(delta)
	if chico != null:
		chico.avanzar(delta)
	if en_escena() or sigilo.activo() or viendo_la_foto() or por_el_dron() or con_la_tableta() or (encargo is Territorio and (encargo as Territorio).vivac.pasando()):
		hud.giro = Vector2.ZERO
		hud.palanca = Vector2.ZERO
		hud.carrera = false
		teclas = Vector2.ZERO if sigilo.activo() else teclas
	_pasar_el_tiempo(delta)
	mundo.mover_aire(clima.viento())
	lluvia.visible = not por_el_dron() and clima.lluvia != Clima.Lluvia.NADA and not jugador.con_lente() and _techo < 0.98
	if lluvia.visible:
		var gotas := lluvia.material as ShaderMaterial
		var de_lado := clima.viento().dot(Basis(Vector3.UP, jugador.guinada).x)
		gotas.set_shader_parameter("inclinar", -de_lado * 0.045)
		gotas.set_shader_parameter("fuerza", clima.agua() * (1.0 - _techo))
		gotas.set_shader_parameter("aspecto", lluvia.size.x / maxf(lluvia.size.y, 1.0))
	if mundo.nevado:
		_nevar(delta)
	var carga := inventario.carga()
	vida.aguantando = hud.tocando(&"aire") and vida.aire > 0.0
	vida.avanzar(Vector2(jugador.velocity.x, jugador.velocity.z).length() if jugador.a_bordo == null and jugador.volando == null else 0.0, jugador.postura, carga, jugador.subida() if jugador.a_bordo == null else 0.0, ambiente(), delta)
	jugador.aguante = vida.velocidad(carga)
	_pasar_el_aturdimiento(delta)
	# El río frena, moja y suena
	nado.avanzar(delta)
	if not nado.en_agua() and nado.hondo > 0.12 and jugador.position.y < nado.nivel:
		jugador.aguante *= 0.55
		vida.humedad = minf(1.0, vida.humedad + delta / 12.0)
		if Vector2(jugador.velocity.x, jugador.velocity.z).length() > 0.8:
			vida.ruido = maxf(vida.ruido, 0.45)
	if Ajustes.en(&"giroscopio") and not en_escena():
		var g := Input.get_gyroscope()
		jugador.inclinar_telefono(Vector2(g.y * Ajustes.en(&"giro_h") / 40.0, g.x * Ajustes.en(&"giro_v") / 40.0) * delta)
	jugador.disparando = hud.disparando_en_mira()
	jugador.girar(hud.giro, delta)
	hud.giro = Vector2.ZERO
	jugador.mirar_libre(hud.giro_libre, hud.tocando(&"mirar"))
	hud.giro_libre = Vector2.ZERO
	# Carrera fija: sigue hacia adelante aunque se suelte el pulgar
	if hud.carrera and not _puede_correr(carga):
		hud.carrera = false
	var palanca := hud.palanca if hud.palanca != Vector2.ZERO else teclas
	if hud.carrera:
		palanca = Vector2(palanca.x * 0.6, -1.0)
	elif palanca != Vector2.ZERO or not marcha:
		_trota_solo = false
	elif _trota_solo:
		palanca = Vector2(0, -1)
	hud.moviendose = palanca != Vector2.ZERO
	volante.avanzar(palanca, delta)
	hud.vehiculo = volante.ofrece()
	hud.conduce = -1.0 if volante.lleva == null else absf(volante.lleva.rapidez) * 3.6
	hud.en_helicoptero = volante.lleva is Aeronave
	if hud.en_helicoptero:
		hud.altura_de_vuelo = (volante.lleva as Aeronave).alto()
	if arrastre.activo():
		jugador.aguante *= Arrastre.LENTO
	jugador.mover(palanca, delta, hud.carrera)
	arrastre.avanzar(delta)
	anemometro.avanzar(delta)
	suelta.avanzar(delta)
	sacos.avanzar(delta)
	mundo.cesped.seguir(jugador.global_position)
	if mundo.abierto != null:
		mundo.abierto.avanzar(self, delta)
	mundo.pisar(jugador.global_position, [0.0, 1.0, 1.7][jugador.postura])
	if fauna != null and not en_escena():
		fauna.avanzar(delta)
	jugador.entre_matas = jugador.postura != Jugador.Postura.DE_PIE and mundo.hay_maleza(jugador.global_position)
	cobijo.avanzar(delta)
	exposicion.avanzar(delta)
	acustica.avanzar(delta)
	jugador.delata = exposicion.delata()
	jugador.tope_oculto = exposicion.tope()
	jugador.delata *= _hojarasca() * _brillo_del_lente() * _brillo_de_vainas()
	jugador.delata *= pow(clima.vista(), 1.5 if campana.personaje == &"meteorologo" else 1.0) * (1.3 if energia.destello > 0.6 else 1.0)
	if inventario.espaldar.objetos.is_empty() and jugador.postura != Jugador.Postura.DE_PIE:
		jugador.delata *= MochilaSuelta.MENOS_BULTO
	if laser_puesto and not inventario.laser.objetos.is_empty() and not inventario.laser.objetos[0].dato("ir"):
		jugador.delata *= 1.30 if campana.es_noche() else 1.12
	if misiles() != null and misiles().alumbra:
		jugador.delata *= 1.5 if campana.es_noche() else 1.25
	if jugador.volando != null:
		jugador.delata *= salto.delata()
	if linterna_puesta:
		jugador.delata *= 1.3 if campana.es_noche() else 1.05
	patrullas.avanzar(delta)
	if is_instance_valid(escuadra) and not en_escena() and not volante.sin_escuadra() and jugador.volando == null:
		escuadra.avanzar(delta)
	_gafas(delta)
	_laser(delta)
	_proxima_ubicacion = maxf(0.0, _proxima_ubicacion - delta)
	_reloj_senal -= delta
	if _reloj_senal <= 0.0:
		_reloj_senal = 0.4
		senal = medir_senal()
	vida.pila_radio = maxf(0.0, vida.pila_radio - delta * 0.012)
	if hud.carrera and casa_a_la_mano() != null:
		usar_puerta(true)
	var puerta := casa_a_la_mano()
	hud.puerta = &"" if puerta == null else (&"CERRAR" if puerta.abierta else &"ABRIR")
	vista_mira.ensuciar(delta)
	jugador.en_mano.acercar_ocular(vista_mira.a_que_distancia())
	vainas.avanzar(delta)
	_cuidar_cerrojo(delta)
	_revisar(delta)
	_avanzar_pase(delta)
	_avanzar_uso(delta)
	_cuidar_la_cama(delta)
	inventario.de_mas = (10.0 if vida.fuerza > 0.0 else 0.0) + (12.0 if campana.personaje == &"intendente" else 0.0)
	hud.bulto_cerca = inventario.bulto_cerca(jugador.global_position)
	hud.revisando = revisado / TARDA_REVISAR if revisando != null else -1.0
	recarga = maxf(0.0, recarga - delta)
	_cambio = maxf(0.0, _cambio - delta)
	_ver_que_tienes()
	_alumbrar()
	if jugador.apuntando and hud.carrera:
		jugador.apuntando = false
	# Echar a correr corta la recarga; si ya corrías al empezarla, no
	if hud.carrera and not _corria and recargando > 0.0:
		cancelar_recarga()
	_corria = hud.carrera
	if de_mira() and inventario.puesto.auto and hud.disparando_en_mira() and (not _al_soltar_tira or jugador._apunta > 0.75 or jugador.con_lente()):
		disparar(false)
	if not de_mira() and datos_arma().seguido and hud.disparando() and (not _al_soltar_tira or jugador._apunta > 0.75):
		disparar_apoyo(false)
	_mover_torretas(delta)
	_recargar(delta)
	_buscar_blancos()
	hud.torreta = torreta
	hud.deriva = deriva
	hud.cargando = recarga / _ciclo
	hud.recargando = recargando / (_tarda * vida.torpeza())
	jugador.en_mano.recarga = hud.recargando
	var puesta := inventario.cargado(arma)
	hud.arma = arma
	hud.tiros = puesta.tiros if puesta != null else ([] as Array[StringName])
	hud.apuntando = jugador.apuntando
	hud.agua_cerca = hay_agua_cerca()
	if recolector != null:
		recolector.avanzar(delta, lo_que_cae())
	hud.filo_cerca = al_alcance_del_filo() != null
	hud.caido_cerca = arrastre.cerca() != null and revisando == null
	hud.arrastrando = arrastre.activo()
	hud.derribando = sigilo.parte() if sigilo.activo() else -1.0
	hud.abertura = abertura()
	hud.derribados = blancos.filter(func(b: Blanco) -> bool: return not b.en_pie).size()
	hud.guia = _guia()
	if misiles() != null and misiles().guia() != "":
		hud.guia = misiles().guia()
	hud.salida = paso_de_salida()
	if en_escena() or jugador.volando != null or jugador.vista == Jugador.Vista.TELEMETRO:
		hud.canal = false
		hud.ordenes = false
		hud.energia_abierta = false
	hud.companero_cerca = is_instance_valid(escuadra) and trato == null and escuadra.para_tratar() != null and not hud.moviendose
	hud.curar = is_instance_valid(escuadra) and escuadra.puede_curarte()
	hud.herido_cerca = is_instance_valid(escuadra) and escuadra.a_tu_lado() != null
	_aturdido = maxf(0.0, _aturdido - delta)
	hud.pasos_cerca = patrullas.pasos_cerca(oye_pasos()) if oye_pasos() > 0.0 else ([] as Array[Vector3])


## Copos, huellas y vaho.
func _nevar(delta: float) -> void:
	var cae := clima.nieve()
	var tapa := 1.0 - _techo
	nevada.visible = not por_el_dron() and cae > 0.02 and not en_escena() and tapa > 0.02
	if nevada.visible:
		var copos := nevada.material as ShaderMaterial
		var de_lado := clima.viento().dot(Basis(Vector3.UP, jugador.guinada).x)
		copos.set_shader_parameter("fuerza", cae * tapa * (0.55 if jugador.con_lente() else 1.0))
		copos.set_shader_parameter("velo", clima.ventisca() * tapa)
		copos.set_shader_parameter("inclinar", -de_lado * 0.085)
		copos.set_shader_parameter("rapidez", 1.0)
		copos.set_shader_parameter("aspecto", nevada.size.x / maxf(nevada.size.y, 1.0))
	mundo._material_suelo.set_shader_parameter("polvo", clima.ventisca())
	mundo.huellas.avanzar(delta, cae)
	aliento.avanzar(delta)
	_reloj_huellas -= delta
	var tu_paso := Vector2(jugador.velocity.x, jugador.velocity.z).length()
	if tu_paso > 0.3 and jugador.is_on_floor():
		mundo.huellas.pasa(jugador, jugador.global_position, jugador.guinada if tu_paso < 0.5 else atan2(-jugador.velocity.x, -jugador.velocity.z), true, jugador.postura == Jugador.Postura.ACOSTADO)
	if _reloj_huellas > 0.0:
		return
	_reloj_huellas = 0.12
	for g in patrullas.guardias:
		if g.en_pie and g.moviendose and g.global_position.distance_squared_to(jugador.global_position) < Huellas.SE_VEN * Huellas.SE_VEN:
			mundo.huellas.pasa(g, g.global_position, g.rotation.y)
	if is_instance_valid(escuadra):
		for c in escuadra.gente:
			mundo.huellas.pasa(c, c.global_position, c.rotation.y, true)


var _reloj_huellas := 0.0


## El reloj del valle, el cielo que cambia, el sol en el panel y las heridas que sangran.
func _pasar_el_tiempo(delta: float) -> void:
	if en_base:
		clima.tiempo += delta
		return
	var sabia := clima.avisado
	var cambio := clima.avanzar(delta)
	if clima.avisado and not sabia and campana.viene(&"meteorologo"):
		if is_instance_valid(escuadra) and escuadra.activo(&"meteorologo") != null:
			escuadra.aviso_del_tiempo(clima.viene)
		elif campana.personaje == &"meteorologo":
			hud.avisar("En dos minutos: %s" % (Clima.NOMBRE[clima.viene] as String).to_lower(), Hud.LETRA, 5.0)
	if cambio:
		poner_lluvia(clima.lluvia)
		hud.avisar({Clima.Cielo.DESPEJADO: "El cielo se despeja", Clima.Cielo.NUBLADO: "Se nubla", Clima.Cielo.LLUVIA: "Empieza a llover: tapa tus pasos", Clima.Cielo.TORMENTA: "Viene una tormenta: verán menos, pero enfría", Clima.Cielo.NIEBLA: "Baja la niebla: verán la mitad de lejos", Clima.Cielo.ARENA: "Tormenta de arena: cúbrete la cara",
			Clima.Cielo.NEVADA: "Empieza a nevar: verán menos y tus huellas se borran antes", Clima.Cielo.VENTISCA: "Viene una ventisca: ponte a cubierto o extiende la manta"}[clima.cielo], Hud.LETRA, 5.0)
	_minutos += delta * (Energia.K_TIEMPO / 60.0 + (encargo.apura() if encargo != null else 0.0))
	if _minutos >= 1.0:
		campana.minutos += int(_minutos)
		_minutos = fposmod(_minutos, 1.0)
	_reloj_aire -= delta
	if _reloj_aire <= 0.0:
		_reloj_aire = 3.0 if clima.mezcla >= 1.0 else 0.5
		poner_hora(campana.hora())
		if campana.es_noche() != _era_noche:
			_era_noche = campana.es_noche()
			_medir_ropa()
	energia.avanzar(delta, inventario, vida, campana.hora(), clima.luz(), cobertura(jugador.global_position), not inventario.capa.objetos.is_empty())
	# La arena raspa: sin pañuelo toses, y toser se oye
	var arena := clima.arena()
	var tapada := Inventario.en_ranura(inventario.cara) == &"shemagh"
	_polvo_en_ojos.visible = arena > 0.02
	_polvo_en_ojos.color = Color(0.72, 0.56, 0.36, arena * (0.08 if tapada else 0.34))
	_reloj_tos -= delta
	if arena > 0.5 and not tapada and _reloj_tos <= 0.0:
		_reloj_tos = randf_range(11.0, 18.0)
		vida.ruido = minf(1.0, vida.ruido + 0.75)
		hud.avisar("Toses por la arena: ponte el pañuelo", Hud.AMBAR, 2.5)
	if vida.abatido() and hud.hoja != &"abatido" and not en_escena():
		_caer()


## El traje de hojarasca sirve quieto y agachado, y solo si es el de ese mapa.
func _hojarasca() -> float:
	if inventario.capa.objetos.is_empty():
		return 1.0
	var hecho_para: Variant = inventario.capa.objetos[0].dato("bioma")
	if (hecho_para if hecho_para in [&"selva", &"nieve"] else &"valle") != mundo.mapa:
		return 1.15
	if Vector2(jugador.velocity.x, jugador.velocity.z).length() > 0.6 or jugador.postura == Jugador.Postura.DE_PIE:
		return 0.95
	return 0.60 if jugador.postura == Jugador.Postura.AGACHADO else 0.35


## De día y con sol de frente, el lente brilla. La malla lo corta.
func _brillo_del_lente() -> float:
	if jugador.vista != Jugador.Vista.MIRA or clima.luz() < 0.5 or Energia.sol(campana.hora()) < 0.15 or cobertura(jugador.global_position) < 0.5:
		return 1.0
	return 1.10 if not inventario.malla.objetos.is_empty() else 1.35


## Con sol, el latón en el suelo brilla y te delata un poco: 4 % por vaina, hasta 20 %.
func _brillo_de_vainas() -> float:
	if clima.luz() < 0.5 or Energia.sol(campana.hora()) < 0.15:
		return 1.0
	return 1.0 + 0.04 * mini(5, vainas.cerca(jugador.global_position, 5.0))


## La primera vez que toca el suelo tintinea, y si hay alguien cerca lo oye.
func vaina_en_el_suelo(p: Vector3) -> void:
	var lejos := p.distance_to(jugador.global_position)
	sonar(&"vaina", -13.0 - lejos * 2.0, randf_range(0.92, 1.10))
	vida.ruido = maxf(vida.ruido, 0.34)


## La arena se mete en el arma. Pasada la mitad, a veces se traba, hasta que la limpias.
func _cuidar_cerrojo(delta: float) -> void:
	if limpiando_cerrojo >= 0.0:
		if recargando > 0.0 or jugador.saltando or hud.carrera:
			limpiando_cerrojo = -1.0
			return
		limpiando_cerrojo += delta
		if limpiando_cerrojo >= TARDA_CERROJO:
			limpiando_cerrojo = -1.0
			polvo_cerrojo = 0.0
			sonar(&"cerrojo", -10.0, 1.1)
			hud.avisar("Cerrojo limpio", Colores.VERDE, 2.0)
		return
	var antes := polvo_cerrojo
	polvo_cerrojo = minf(1.0, polvo_cerrojo + delta * clima.arena() * cobertura(jugador.global_position) / 80.0)
	if antes < 0.5 and polvo_cerrojo >= 0.5:
		hud.avisar("Entró arena en el cerrojo: límpialo o se puede trabar", Hud.AMBAR, 4.0)


func cerrojo_sucio() -> bool:
	return polvo_cerrojo >= 0.5


## Mientras limpia el lente o el cerrojo tiene las manos ocupadas.
func limpiando() -> bool:
	return vista_mira.limpiando >= 0.0 or limpiando_cerrojo >= 0.0


## Cielo abierto 1, sombra de la selva 0,25, techo 0.
func cobertura(p: Vector3) -> float:
	return mundo.cielo_abierto(p)


## Lo que cambia el panel de sitio: en la mochila, al sol sobre el suelo o tapado.
func mover_panel() -> void:
	if not inventario.traer(inventario.panel):
		hud.avisar("No llevas panel solar", Hud.AMBAR)
		return
	var sigue: Energia.Modo = {Energia.Modo.MOCHILA: Energia.Modo.AL_SOL, Energia.Modo.AL_SOL: Energia.Modo.CUBIERTO, Energia.Modo.CUBIERTO: Energia.Modo.MOCHILA}[energia.modo]
	if energia.modo == Energia.Modo.AL_SOL and energia.lugar.distance_to(jugador.global_position) > 4.0:
		hud.avisar("El panel quedó a %d m: ve a buscarlo" % roundi(energia.lugar.distance_to(jugador.global_position)), Hud.AMBAR)
		return
	if sigue == Energia.Modo.MOCHILA and inventario.espaldar.objetos.is_empty():
		sigue = Energia.Modo.AL_SOL
		hud.avisar("Sin mochila no hay dónde colgarlo: va en el suelo", Hud.AMBAR)
	pasar_cosas({Energia.Modo.MOCHILA: "Montando el panel", Energia.Modo.AL_SOL: "Poniendo el panel al sol", Energia.Modo.CUBIERTO: "Tapando el panel"}[sigue], func() -> void: _dejar_panel(sigue))


func _dejar_panel(como: Energia.Modo) -> void:
	energia.modo = como
	if _panel_afuera != null:
		_panel_afuera.queue_free()
		_panel_afuera = null
	if como == Energia.Modo.AL_SOL:
		var p := jugador.global_position - jugador.global_basis.z.rotated(Vector3.UP, jugador.guinada) * 1.1
		p.y = mundo.altura(p.x, p.z) + 0.16
		energia.lugar = p
		energia.techo_del_lugar = cobertura(p)
		_panel_afuera = Node3D.new()
		add_child(_panel_afuera)
		Maquetas.armar(inventario.panel.objetos[0].id, false, _panel_afuera)
		_panel_afuera.scale = Vector3.ONE * 0.24
		_panel_afuera.position = p
		_panel_afuera.rotation = Vector3(-1.1, 0.4, 0)
	jugador.mostrar_panel(como == Energia.Modo.MOCHILA and not inventario.panel.objetos.is_empty() and inventario.capa.objetos.is_empty())


## Algo que toma dos segundos quieto, sin detener el juego.
func pasar_cosas(texto: String, hacer: Callable, tarda := Escuadra.TARDA_EL_PASE) -> void:
	if not _pase.is_empty():
		return
	_pase = {"falta": tarda, "tarda": tarda, "texto": texto, "hacer": hacer}
	sonar(&"recarga_corta", -14.0, 0.65)


# --- Recolector de lluvia -------------------------------------------------------------------

var recolector: Recolector

## Lo arma un paso adelante, a cielo abierto.
func armar_recolector(o: Objeto) -> bool:
	ultimo_uso = false
	if en_base:
		hud.avisar("Se arma en la misión, cuando llueve o nieva", Hud.LETRA, 2.5)
		return false
	if recolector != null:
		hud.avisar("Ya tienes uno armado a %d m" % roundi(recolector.global_position.distance_to(jugador.global_position)), Hud.AMBAR, 2.5)
		return false
	var p := jugador.global_position - Basis(Vector3.UP, jugador.guinada).z * 1.4
	if cobertura(p) < 0.2:
		hud.avisar("Bajo techo no cae agua: ármalo afuera", Hud.AMBAR, 2.5)
		return false
	pasar_cosas("Armando el recolector", func() -> void:
		if inventario.contenedor_de(o) == null:
			return
		inventario.gastar_de(o)
		recolector = Recolector.new(o)
		add_child(recolector)
		p.y = _piso_en(p)
		recolector.global_position = p
		recolector.rotation.y = jugador.guinada
		sonar(&"tender", -8.0, 1.1)
		hud.avisar("Recolector armado: %s" % ("ya está juntando agua" if lo_que_cae() > 0.0 else "se llenará cuando llueva"), Colores.VERDE, 3.0))
	return true


## Cuánta agua llega al recolector: la lluvia, o la nieve que se derrite.
func lo_que_cae() -> float:
	return (maxf(clima.agua(), 0.6 * clima.nieve()) if recolector == null else maxf(clima.agua(), 0.6 * clima.nieve()) * maxf(0.35, cobertura(recolector.global_position)))


func recolector_cerca() -> bool:
	return recolector != null and recolector.global_position.distance_to(jugador.global_position) < 2.6


## Llena los envases vacíos con agua limpia; sin envases, bebes ahí mismo.
func sacar_del_recolector() -> void:
	var hay := recolector.botellas()
	if hay == 0:
		hud.avisar("Todavía no junta una botella%s" % ("" if lo_que_cae() > 0.0 else ": espera la lluvia"), Hud.AMBAR, 2.5)
		return
	var lleno := 0
	for o in inventario.todo():
		var limpio: Variant = {&"botella_vacia": &"botella", &"agua_vacia": &"agua"}.get(o.id)
		if limpio == null:
			continue
		var pide := (2 if limpio == &"agua" else 1) * o.cantidad
		if pide <= hay - lleno:
			o.id = limpio
			lleno += pide
	if lleno > 0:
		recolector.agua -= lleno
		sonar(&"agua", -4.0)
		hud.avisar("Llenaste %s de agua limpia" % ("medio litro" if lleno == 1 else "%s litros" % Hud.decimal(lleno * 0.5)), Colores.VERDE, 3.0)
	elif vida.agua < 95.0:
		recolector.agua -= 1.0
		vida.agua = minf(100.0, vida.agua + 25.0)
		sonar(&"agua", -4.0, 1.1)
		hud.avisar("Bebiste del recolector: +25 % de agua", Colores.VERDE, 2.5)
	else:
		hud.avisar("No llevas botellas vacías y no tienes sed", Hud.AMBAR, 2.5)


func desarmar_recolector() -> void:
	if recolector == null:
		return
	if not inventario.guardar(recolector.objeto):
		hud.avisar("No tienes sitio para guardarlo", Hud.LED, 2.5)
		return
	recolector.queue_free()
	recolector = null
	sonar(&"tender", -8.0, 1.25)
	hud.avisar("Recolector guardado", Hud.LETRA, 2.0)


## Usar algo con las manos: se ve el gesto y sirve al terminar. Verdadero si empezó, o si se usó de una vez.
func consumir(o: Objeto, zona := &"") -> bool:
	if o.id == &"recolector":
		return armar_recolector(o)
	if o.seccion() == &"descanso" and o.id != &"manta" and not en_base:
		return tender(o)
	var dura := Gesto.dura(o.id)
	if en_base or dura <= 0.0:
		usar(o, zona)
		return ultimo_uso
	if not _uso.is_empty() or not _pase.is_empty():
		hud.avisar("Termina lo que estás haciendo", Hud.AMBAR, 1.5)
		return false
	var que := vida.probar(o.id, zona)
	ultimo_uso = que[0]
	if not que[0]:
		hud.avisar(que[1], Hud.LETRA, 2.5)
		sonar(&"clic", -10.0, 0.8)
		return false
	return _hacer_gesto(o.id, func() -> void:
		if inventario.contenedor_de(o) != null:
			usar(o, zona))


func _hacer_gesto(id: StringName, hacer: Callable) -> bool:
	if jugador.con_lente():
		_cambiar_vista(Jugador.Vista.VALLE)
	_bajar_visor()
	jugador.apuntando = false
	hud.carrera = false
	var g := jugador.en_mano.gesto
	g.sonar = sonar
	g.empezar(id)
	# El médico hace lo mismo en la mitad de tiempo
	var dura := Gesto.dura(id) * (0.5 if campana.personaje == &"medico_campo" and g.forma in [&"venda", &"torniquete", &"ferula", &"rociador", &"kit", &"inyector", &"pastillas"] else 1.0)
	g.tarda = dura
	_uso = {"falta": dura, "tarda": dura, "texto": Gesto.DICE[g.forma], "hacer": hacer}
	jugador.gesto_afuera(g.forma)
	return true


func _soltar_lo_de_las_manos() -> bool:
	var tenia := usando()
	dejar_uso()
	return tenia


func usando() -> bool:
	return not _uso.is_empty()


## Apuntar, disparar o echar a correr lo corta, y no se gasta nada.
func dejar_uso(texto := "Lo dejaste a medias") -> void:
	if _uso.is_empty():
		return
	_uso = {}
	jugador.en_mano.gesto.parar()
	jugador.gesto_afuera(&"")
	if tendido != null and tendido.abierto < 1.0:
		tendido.queue_free()
		tendido = null
	if texto != "":
		hud.avisar(texto, Hud.AMBAR, 2.0)


func _avanzar_uso(delta: float) -> void:
	if _uso.is_empty():
		return
	if jugador.con_lente() or jugador.apuntando or recargando > 0.0 or hud.carrera or en_escena() or hud.hoja == &"abatido":
		dejar_uso()
		return
	jugador.en_mano.gesto.avanzar(delta)
	_uso.falta -= delta
	hud.pase = _uso
	if tendido != null and tendido.abierto < 1.0:
		tendido.abierto = clampf(1.0 - ((_uso.falta as float) - 0.3) / ((_uso.tarda as float) - 0.6), 0.0, 0.999)
	if _uso.falta <= 0.0:
		var hacer: Callable = _uso.hacer
		_uso = {}
		hud.pase = {}
		jugador.en_mano.gesto.parar()
		jugador.gesto_afuera(&"")
		hacer.call()


# --- La cama en el suelo ---------------------------------------------------------------

## Desenrolla delante de ti la colchoneta y el saco. Se queda ahí hasta que la recoges o te vas.
func tender(o: Objeto) -> bool:
	ultimo_uso = false
	var manta := o.id == &"manta_termica"
	if manta and tendido != null and tendido.es_manta():
		recostarse()
		return false
	if not manta and not tiene_saco():
		hud.avisar("Para dormir necesitas un saco de dormir", Hud.AMBAR, 3.0)
		return false
	if tendido != null:
		hud.avisar("Ya está tendida", Hud.AMBAR, 2.0)
		return false
	if not _uso.is_empty() or not jugador.is_on_floor():
		return false
	var hacia := Basis(Vector3.UP, jugador.guinada)
	var pie := jugador.global_position + hacia * Vector3(0, 0, -0.75)
	var punta := pie + hacia * Vector3(0, 0, -Tendido.LARGO)
	var de_sacos := sacos.cama_para_tender(jugador.global_position, jugador.guinada)
	if de_sacos != Transform3D.IDENTITY:
		hacia = de_sacos.basis
		pie = de_sacos.origin
		punta = pie - hacia.z * Tendido.LARGO
	var piso := func(p: Vector3) -> float: return _piso_en(p)
	pie.y = piso.call(pie)
	punta.y = piso.call(punta)
	var fondo := (pie - punta).normalized()
	var ancho := hacia.x
	ancho.y = ((piso.call(pie + hacia.x * 0.3) as float) - (piso.call(pie - hacia.x * 0.3) as float)) / 0.6
	if absf(pie.y - punta.y) > 1.05 or absf(ancho.y) > 0.6 or absf(pie.y - jugador.global_position.y) > 0.8:
		hud.avisar("Aquí no: busca un sitio más plano", Hud.AMBAR, 2.5)
		return false
	var lleva: Array[Objeto] = []
	for x in inventario.a_mano():
		if manta:
			if x == o:
				lleva.append(x)
		elif x.id == o.id and o.id != &"saco" or x.id == &"saco":
			if not lleva.any(func(y: Objeto) -> bool: return y.id == x.id):
				lleva.append(x)
	lleva.sort_custom(func(a: Objeto, b: Objeto) -> bool: return a.id != &"saco" and b.id == &"saco")
	tendido = Tendido.new(lleva)
	add_child(tendido)
	var arriba := fondo.cross(ancho.normalized()).normalized()
	tendido.global_transform = Transform3D(Basis(arriba.cross(fondo).normalized(), arriba, fondo), pie.lerp(punta, 0.0) + arriba * 0.015)
	ultimo_uso = true
	return _hacer_gesto(&"tender", func() -> void:
		tendido.abierto = 1.0
		if tendido.es_manta():
			recostarse()
			return
		hud.avisar("Cama tendida. %s" % ("Acércate para dormir" if vida.descanso < 95.0 else "Todavía no tienes sueño"), Hud.LETRA, 3.0))


func tender_manta(o: Objeto) -> void:
	tender(o)


## Se acuesta sobre la manta, mirando hacia donde la tendió: el cuerpo no toca el suelo helado.
func recostarse() -> void:
	if tendido == null or tendido.abierto < 1.0:
		return
	jugador.global_position = tendido.to_global(Vector3(0, 0.05, -Tendido.LARGO * 0.40))
	jugador.velocity = Vector3.ZERO
	jugador.postura = Jugador.Postura.ACOSTADO
	hud.avisar("Sobre la manta no pierdes calor: aquí tiras, recargas y duermes", Supervivencia.COLOR_FRIO, 3.5)


## Encima de la manta térmica, agachado o acostado.
func en_la_manta() -> bool:
	return tendido != null and tendido.abierto >= 1.0 and tendido.es_manta() and jugador.postura != Jugador.Postura.DE_PIE and tendido.medio().distance_to(jugador.global_position) < 1.35


func _piso_en(p: Vector3) -> float:
	var toca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p - Vector3(0, 2.0, 0), 1))
	return mundo.altura(p.x, p.z) if toca.is_empty() else (toca.position as Vector3).y


func recoger_cama() -> void:
	if tendido == null or _sueno >= 0.0:
		return
	tendido.queue_free()
	tendido = null
	sonar(&"tender", -8.0, 1.25)
	hud.avisar("Lo recogiste", Hud.LETRA, 2.0)


func cama_cerca() -> bool:
	return tendido != null and tendido.abierto >= 1.0 and tendido.medio().distance_to(jugador.global_position) < 2.4


func _cuidar_la_cama(delta: float) -> void:
	if tendido != null and _sueno < 0.0 and _uso.is_empty():
		if tendido.medio().distance_to(jugador.global_position) > 12.0 or not tendido.cosas.all(func(o: Objeto) -> bool: return inventario.contenedor_de(o) != null):
			recoger_cama()
	if _sueno < 0.0:
		return
	if _noche.get_parent() == null:
		_noche.color = Color.BLACK
		_noche.set_anchors_preset(Control.PRESET_FULL_RECT)
		_noche.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$Pantalla.add_child(_noche)
	var antes := _sueno
	_sueno += delta
	_noche.modulate.a = smoothstep(0.9, 1.9, _sueno) * (1.0 - smoothstep(2.9, 3.9, _sueno))
	if tendido != null:
		jugador.global_position = tendido.to_global(Vector3(0, 0.14, -Tendido.LARGO * 0.42))
		jugador.velocity = Vector3.ZERO
	if antes < 2.2 and _sueno >= 2.2:
		_dormir_una_hora(35.0 if tendido == null else tendido.da())
	if _sueno > 4.0:
		_sueno = -1.0


func _avanzar_pase(delta: float) -> void:
	if trato != null and (not trato.en_forma() or trato.global_position.distance_to(jugador.global_position) > 4.5 or jugador.con_lente()):
		trato = null
	hud.pase = {}
	if _pase.is_empty():
		return
	if Vector2(jugador.velocity.x, jugador.velocity.z).length() > 0.9:
		_pase = {}
		hud.avisar("Te moviste: no terminó", Hud.AMBAR, 2.0)
		return
	_pase.falta -= delta
	hud.pase = _pase
	if _pase.falta <= 0.0:
		var hacer: Callable = _pase.hacer
		_pase = {}
		hacer.call()


func _tratar(que: StringName, dando: bool) -> void:
	var c := trato
	if c == null:
		return
	pasar_cosas("Dando" if dando else "Pidiendo", func() -> void:
		var r: Array = escuadra.pasar_panel(c) if que == &"panel" else (escuadra.dar(c, que) if dando else escuadra.pedir(c, que))
		escuadra.decir(c.rol, r[1], true)
		if que == &"panel" and r[0]:
			jugador.mostrar_panel(not inventario.panel.objetos.is_empty())
			vestir()
		sonar(&"clic", -8.0, 0.9 if r[0] else 0.6))


func _caer() -> void:
	_cambiar_vista(Jugador.Vista.VALLE)
	pantalla_mochila.visible = false
	trato = null
	revisando = null
	_abrir(&"abatido")


## Se perdió el encargo sin que te abatieran: la misma hoja, con lo que pasó.
func fallar() -> void:
	_cambiar_vista(Jugador.Vista.VALLE)
	pantalla_mochila.visible = false
	trato = null
	revisando = null
	_abrir(&"abatido")


func _puede_correr(carga: float) -> bool:
	if jugador.con_lente() or jugador.postura != Jugador.Postura.DE_PIE:
		return false
	# Para echar a correr hace falta un poco de aire; el que ya corre sigue hasta vaciarse
	if vida.puede_correr(carga) and (hud.carrera or vida.piernas >= Supervivencia.PARA_ARRANCAR):
		return true
	hud.avisar("Vas con sobrecarga: suelta peso" if carga > 1.0 else ("Con esa torcedura no puedes correr" if vida.torcedura >= 50.0 else "Sin aliento: descansa las piernas"))
	return false


## Lo que rodea al operador, para la temperatura y el ruido.
func ambiente() -> Dictionary:
	return {"fuego": mundo.fuegos.any(func(f: Vector3) -> bool: return f.distance_to(jugador.global_position) < 5.0), "techo": bajo_techo(), "manta": en_la_manta(), "suelo": 0.0 if sacos.encima(jugador.global_position) != null else 1.0 if mundo.nevado and jugador.postura == Jugador.Postura.ACOSTADO else (0.35 if mundo.nevado and jugador.postura == Jugador.Postura.AGACHADO else 0.0), "arena": 0.0 if Inventario.en_ranura(inventario.cara) == &"shemagh" else clima.arena(), "lluvia": clima.agua() if cobertura(jugador.global_position) > 0.0 else 0.0, "viento": clima.viento().length(), "grados": float(clima.grados), "cota": float(hud.cota())}


## Usa una cosa. Verdadero si se gastó; los avisos dicen qué pasó.
func usar(o: Objeto, zona := &"") -> bool:
	if o.id == &"recolector":
		return armar_recolector(o) and false
	if o.id == &"manta_termica":
		ultimo_uso = false
		hud.avisar("Se extiende en la misión, sobre el suelo", Hud.LETRA, 2.5)
		return false
	if o.seccion() == &"descanso" and o.id != &"manta" and not tiene_saco():
		ultimo_uso = false
		hud.avisar("Para dormir necesitas un saco de dormir", Hud.AMBAR, 3.0)
		return false
	var fue: Array = purificar(o) if o.id == &"purificador" else (_leer_notas() if o.id == &"notas" else vida.usar(o.id, zona))
	ultimo_uso = fue[0] or o.id == &"abrigo" or o.seccion() == &"descanso"
	hud.avisar(fue[1], Hud.LETRA, 2.5)
	sonar(&"clic", -10.0, 0.8)
	if fue[0] and o.id != &"purificador":
		var de := inventario.contenedor_de(o)
		inventario.gastar_de(o)
		# El envase queda vacío para rellenarlo
		if o.dato("queda") != null:
			var envase := Objeto.nuevo(o.dato("queda"))
			if not de.guardar(envase) and not inventario.guardar(envase):
				hud.avisar("%s. Sin sitio para el envase" % fue[1], Hud.LETRA, 2.5)
	return fue[0]


## Las notas dicen por dónde andan: quedan marcados en el mapa.
func _leer_notas() -> Array:
	var n := 0
	for g in patrullas.guardias:
		if g.en_pie and not g.visto and not g.marcado and g.global_position.distance_to(jugador.global_position) < 900.0:
			g.visto = true
			n += 1
	if n == 0:
		return [false, "No dicen nada nuevo de esta zona"]
	return [true, "Marcaste %d en el mapa" % n]


## Pasa por el filtro un envase de agua recogida.
func purificar(filtro: Objeto) -> Array:
	if filtro.estado <= 0.0:
		return [false, "El filtro ya se gastó"]
	for o in inventario.a_mano():
		if o.dato("limpia") != null:
			o.id = o.dato("limpia")
			filtro.estado = maxf(0.0, filtro.estado - 4.0 * o.cantidad)
			sonar(&"agua", -10.0, 1.2)
			return [true, "Agua purificada. Al filtro le queda %d %%" % ceili(filtro.estado)]
	return [false, "No llevas agua sin purificar"]


## Llena los envases vacíos que lleva, si hay agua al lado.
func llenar_agua() -> void:
	var n := 0
	for o in inventario.todo():
		if o.dato("llena") != null:
			o.id = o.dato("llena")
			n += o.cantidad
	if n == 0:
		hud.avisar("No llevas botellas ni cantimploras vacías", Hud.AMBAR)
		return
	sonar(&"agua", -4.0)
	hud.avisar("Llenaste %d. Purifica el agua antes de beber" % n, Colores.VERDE, 3.0)


func hay_agua_cerca() -> bool:
	return mundo.fuentes.any(func(f: Vector3) -> bool: return Vector2(f.x - jugador.position.x, f.z - jugador.position.z).length() < f.y)


func usar_rapido() -> void:
	for o in inventario.todo():
		if o.id == inventario.rapido and not o.plegado:
			consumir(o)
			return
	hud.avisar("Ya no te queda. Toca ▲ para elegir otra cosa")


# --- Casas ------------------------------------------------------------------------

## Cada mueble de cada casa es un sitio donde revisar.
func _amueblar() -> void:
	for i in mundo.casas.size():
		var c := mundo.casas[i]
		for cual in c.lleva:
			var b := Inventario.Bulto.new()
			b.lugar = c.lugar_de(cual)
			b.mueble = cual
			b.dentro = Botin.de_mueble(cual, i * 10 + c.lleva.find(cual) + (500 if mundo.selva != null else (700 if mundo.nevado else 0)))
			inventario.bultos.append(b)
	if mundo.selva == null and campana.operacion != &"practica":
		_abandonadas()
	volante.repartir()


## Camionetas que dejaron tiradas: no andan, pero algo quedó adentro. [z del camino, cuánto a un lado, giro]
const TIRADAS: Array = [[842.0, 9.0, 0.5], [402.0, -10.0, 2.4]]

func _abandonadas() -> void:
	if mundo.abierto != null:
		for i in Abierto.TIRADAS.size():
			_dejar_tirada(Abierto.TIRADAS[i][0], Abierto.TIRADAS[i][1], 910 + i)
		return
	for i in TIRADAS.size():
		var t: Array = TIRADAS[i]
		var x := (Nieve.senda(t[0]) if mundo.nevado else Mundo.camino(t[0])) + (t[1] as float)
		_dejar_tirada(Vector2(x, t[0]), t[2], 900 + i)


func _dejar_tirada(p: Vector2, giro: float, semilla: int) -> void:
	var c := Camioneta.new()
	c.juego = self
	c.tirada = true
	c.position = Vector3(p.x, mundo.altura(p.x, p.y) - 0.12, p.y)
	c.rotation.y = giro
	add_child(c)
	volante.carros.append(c)
	volante.flota.append(c)
	var b := Inventario.Bulto.new()
	c.bulto = b
	b.lugar = c.to_global(Vector3(0, 0.4, 0))
	b.mueble = &"camioneta"
	b.dentro = Botin.de_mueble(&"camioneta", semilla)
	inventario.bultos.append(b)


## La casa cuya puerta tienes al lado, o nada.
func casa_a_la_mano() -> Casa:
	for c in mundo.casas:
		if c.puerta().distance_to(jugador.global_position + Vector3(0, 1, 0)) < 1.9:
			return c
	return null


## Agachado la abre despacio; de pie, cruje. Si llegas corriendo, la empujas.
func usar_puerta(de_golpe := false) -> void:
	var c := casa_a_la_mano()
	if c == null or (de_golpe and c.abierta):
		return
	if c.llave != &"" and not c.abierta:
		if de_golpe:
			sonar(&"golpe", -2.0, 0.5)
		elif inventario.llave(c.llave) == null:
			sonar(&"clic", -8.0, 0.45)
			hud.avisar("%s está con llave. Suelen llevarla los líderes; corriendo la tumbas, pero se oye" % Objeto.CATALOGO[c.llave].abre.capitalize(), Hud.AMBAR, 4.0)
			return
		else:
			hud.avisar("Abriste con la %s" % Objeto.CATALOGO[c.llave].nombre.to_lower(), Colores.VERDE, 2.5)
		c.llave = &""
	c.mover_puerta(not c.abierta, de_golpe)
	if de_golpe:
		vida.ruido = 1.0
		sonar(&"golpe", -4.0, 0.7)
		hud.avisar("Abriste de un empujón: se oyó", Hud.AMBAR, 2.5)
	elif jugador.postura == Jugador.Postura.DE_PIE:
		vida.ruido = minf(1.0, vida.ruido + 0.35)
		sonar(&"corredera", -16.0, 0.55)
	else:
		sonar(&"clic", -14.0, 0.5)


## Con saco en cualquier cama, o sobre la manta térmica ya tendida.
func puede_dormir() -> bool:
	return tiene_saco() or (cama_cerca() and tendido.es_manta())


func tiene_saco() -> bool:
	return inventario.a_mano().any(func(o: Objeto) -> bool: return o.id == &"saco")


## Una hora en la cama: descansas y entras en calor. Nadie cerca ni buscándote.
func puede_acostarse() -> bool:
	var b: Inventario.Bulto = hud.bulto_cerca
	return ((b != null and b.mueble == &"cama") or cama_cerca()) and _sueno < 0.0 and vida.descanso < 95.0 and patrullas.guardias.all(func(g: Guardia) -> bool: return not g.en_pie or (g.sospecha < 20.0 and g.global_position.distance_to(jugador.global_position) > 45.0))


func descansar_en_cama() -> void:
	if not puede_acostarse():
		return
	if not puede_dormir():
		hud.avisar("Para dormir necesitas un saco de dormir: está en SUMINISTROS", Hud.AMBAR, 3.5)
		return
	if cama_cerca():
		# Se acuesta donde la tendió, cierra los ojos y pasa la hora
		dejar_uso("")
		hud.soltar_todo()
		jugador.postura = Jugador.Postura.ACOSTADO
		jugador.guinada = tendido.global_rotation.y
		_sueno = 0.0
		sonar(&"roce", -10.0, 0.8)
		return
	_dormir_una_hora(35.0)


func _dormir_una_hora(da: float) -> void:
	campana.minutos += 60
	clima.falta = maxf(1.0, clima.falta - 300.0)
	vida.descanso = minf(100.0, vida.descanso + da)
	vida.piernas = 100.0
	vida.temperatura = lerpf(vida.temperatura, 36.7, 0.8)
	vida.humedad *= 0.4
	vida.agua = maxf(0.0, vida.agua - 4.0)
	energia.tick(300.0, inventario, vida, campana.hora(), clima.luz(), 0.0, false)
	hud.avisar("Dormiste una hora", Colores.VERDE, 3.0)


## Gas o combustible: fuego, humo y daño alrededor. Se oye en todo el valle.
func explotar(que: Node3D) -> void:
	var p := que.global_position + Vector3(0, 0.6, 0)
	que.queue_free()
	estallar(p, 7.5, true)


## `con_fuego`: arde combustible y queda el humo negro. Una granada levanta más tierra que llama.
func estallar(p: Vector3, radio: float, con_fuego: bool) -> void:
	var d := p.distance_to(jugador.global_position)
	get_tree().create_timer(d / SONIDO, false).timeout.connect(func() -> void: sonar_en(&"explosion", p + Vector3(0, 1.5, 0), 0.0 - d / 90.0))
	for i in (9 if con_fuego else 3):
		_bola(p + Vector3(randf_range(-1.4, 1.4), randf_range(0, 1.8), randf_range(-1.4, 1.4)), randf_range(0.9, 1.7), Color(1.0, randf_range(0.45, 0.75), 0.18, 0.95), randf_range(0.5, 0.9), 2.4)
	for i in (8 if con_fuego else 7):
		_bola(p + Vector3(randf_range(-1.2, 1.2), randf_range(1, 3.0), randf_range(-1.2, 1.2)), randf_range(1.0, 1.8), Color(0.16, 0.14, 0.13, 0.8) if con_fuego else Color(0.50, 0.42, 0.32, 0.75), randf_range(3.0, 6.0) if con_fuego else randf_range(1.2, 2.6), randf_range(8.0, 15.0) if con_fuego else randf_range(2.0, 5.0))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.62, 0.28)
	luz.omni_range = 28.0
	luz.light_energy = 14.0
	luz.position = p + Vector3(0, 1.2, 0)
	add_child(luz)
	var t := luz.create_tween()
	t.tween_property(luz, "light_energy", 0.0, 1.4)
	t.tween_callback(luz.queue_free)
	deslumbrar(0.8 * (1.0 - smoothstep(40.0, 300.0, d)))
	for g in patrullas.guardias:
		if g.en_pie and g.a_bordo == null and g.global_position.distance_to(p) < radio and (con_fuego or g.hay_linea(p)):
			g.caer()
			_a_mi_cuaderno(roundi(g.global_position.distance_to(jugador.global_position)), &"granada" if not con_fuego else &"", Cuaderno.En.EXPLOSION)
	# A los vehículos les rompe el motor, y a los que van encima los alcanza
	for c in volante.todos():
		var cerca := c.global_position.distance_to(p)
		if cerca < radio + 1.5:
			c.danar(1.6 * (1.0 - cerca / (radio + 3.0)))
			if cerca < radio:
				for g: Guardia in patrullas.guardias:
					if g.en_pie and g.a_bordo == c:
						g.caer()
						_a_mi_cuaderno(roundi(g.global_position.distance_to(jugador.global_position)), &"granada" if not con_fuego else &"", Cuaderno.En.EXPLOSION)
	# Las paredes se vienen abajo después de repartir el golpe: hasta entonces cubrían
	Muralla.estallar(p, radio * 0.62, 420.0 if con_fuego else 330.0)
	patrullas.se_oyo_un_tiro(p, false, 1.1)
	if fauna != null:
		fauna.ruido_fuerte(p, 500.0)
	if d < 9.0:
		hud.recibir_golpe(p - jugador.global_position)
		sigilo.cancelar()
		if vida.herir(inventario.aliviar_explosion(46.0 * (1.0 - d / 10.0)), &"torax"):
			_caer()


# --- Revisar cuerpos y muebles --------------------------------------------------------

const TARDA_REVISAR := 3.0
var revisando: Inventario.Bulto       ## lo que se está revisando por fuera, antes de abrirlo
var revisado := 0.0

## Un enemigo que cayó: se puede revisar.
func dejar_cuerpo(g: Guardia) -> void:
	var b := Inventario.Bulto.new()
	b.lugar = g.global_position
	b.cuerpo = g.rol
	b.quien = g
	b.dentro = Botin.de_enemigo(g, patrullas.guardias.find(g) + 1)
	inventario.bultos.append(b)


func _registrar() -> void:
	var b := inventario.bulto_cerca(jugador.global_position)
	if b == null:
		return
	if revisando != null:
		revisando = null
	elif es_cargador_caido(b):
		_recoger_cargador(b)
	elif b.por_revisar():
		revisando = b
		revisado = 0.0
		if jugador.postura == Jugador.Postura.DE_PIE:
			jugador.cambiar_postura(Jugador.Postura.AGACHADO)
		sonar(&"recarga_corta", -16.0, 0.6)
	else:
		_abrir_mochila(b)


## Se corta si te mueves, si te dan o si lo tocas otra vez.
func _revisar(delta: float) -> void:
	if revisando == null:
		return
	if Vector2(jugador.velocity.x, jugador.velocity.z).length() > 0.8 or inventario.bulto_cerca(jugador.global_position) != revisando or jugador.con_lente():
		revisando = null
		return
	revisado += delta
	if revisado >= TARDA_REVISAR:
		var b := revisando
		revisando = null
		if not b.has_meta(&"visto"):
			b.set_meta(&"visto", true)
			revisados[1 if b.mueble != &"" else 0] += 1
		_abrir_mochila(b)


## Una mochila en el suelo que se ve en el valle.
func mostrar_bulto(b: Inventario.Bulto) -> void:
	if b.nodo != null or b.cuerpo != &"" or b.mueble != &"":
		return
	b.nodo = Node3D.new()
	add_child(b.nodo)
	if b.dentro.objetos.size() == 1 and b.dentro.objetos[0].es_cargador():
		# Un cargador que se cayó se ve como lo que es
		Maquetas.armar(b.dentro.objetos[0].id, false, b.nodo)
		b.nodo.scale = Vector3.ONE * (0.075 if Armeria.CARGADORES[b.dentro.objetos[0].id].h == 2 else 0.055)
		b.nodo.position = b.lugar + Vector3(0, 0.03, 0)
		b.nodo.rotation = Vector3(-PI * 0.5, randf() * TAU, 0)
		return
	Maquetas.armar(&"mochila_verde", false, b.nodo)
	b.nodo.scale = Vector3.ONE * 0.24
	b.nodo.position = Vector3(b.lugar.x, mundo.altura(b.lugar.x, b.lugar.z) + 0.20, b.lugar.z)
	b.nodo.rotation = Vector3(-0.95, 0.6, 0.12)
	b.lugar = b.nodo.position


## Un toque mueve 0.1. Si se mantiene, corre cada vez más rápido.
func _mover_torretas(delta: float) -> void:
	if hud.mantenido == &"":
		_giro_tiempo = 0.0
		if not hud._dedos.values().any(func(id: StringName) -> bool: return String(id).begins_with("rueda")):
			torreta = snappedf(torreta, 0.1)
			deriva = snappedf(deriva, 0.1)
	else:
		_giro_tiempo += delta
		if _giro_tiempo > 0.3:
			var avance := clampf((_giro_tiempo - 0.3) * 5.0, 1.0, 9.0) * delta
			match hud.mantenido:
				&"subir": _girar(avance, 0.0)
				&"bajar": _girar(-avance, 0.0)
				&"derecha": _girar(0.0, avance)
				&"izquierda": _girar(0.0, -avance)
	var clic := roundi(torreta * 10.0) * 1000 + roundi(deriva * 10.0)
	if clic != _clic_previo:
		_clic_previo = clic
		sonar(&"clic", -10.0)


func _girar(elevacion: float, lado: float) -> void:
	torreta = clampf(torreta + elevacion, 0.0, TORRETA_MAXIMA)
	deriva = clampf(deriva + lado, -DERIVA_MAXIMA, DERIVA_MAXIMA)


## Arrastrar una rueda: despacio ajusta fino, rápido avanza más, hasta el triple.
## Sin ese tope, un solo arrastre largo (el teléfono junta varios cuando va lento) la llevaba de 10 a 0 de un salto.
func _al_girar(id: StringName, pixeles: float) -> void:
	var avance := pixeles / 140.0 * (1.0 + minf(absf(pixeles) / 14.0, 2.0))
	match id:
		&"rueda_elevacion": _girar(avance, 0.0)
		&"rueda_deriva": _girar(0.0, avance)


## Cambia el cargador por el más lleno que lleves, o por `con` si se eligió uno en la rueda. Si no hay uno mejor, mete balas sueltas de una
## en una. Un segundo toque la cancela: nada se gasta hasta que entra. `apuro`: tarda casi la mitad, pero el cargador que sale cae al suelo.
func empezar_a_recargar(con: Objeto = null, apuro := false) -> void:
	if recargando > 0.0:
		if con == null and not apuro and not _sigue_metiendo:
			cancelar_recarga()
			hud.avisar("Recarga cancelada", Hud.AMBAR, 1.4)
			return
		if not _sigue_metiendo:
			cancelar_recarga()
	_sigue_metiendo = false
	var puesta := inventario.cargado(arma)
	if puesta == null:
		hud.avisar("Vas con las manos libres", Hud.AMBAR, 1.6)
		return
	rapida = false
	limpiando_cerrojo = -1.0
	_entra = con if con != null else (inventario.mejor_cargador(arma) if _balas_que_quiero == &"" else null)
	if _entra == null:
		if puesta.balas == puesta.caben():
			_balas_que_quiero = &""
			return
		if _suelta() == &"":
			# Solo en la práctica se repone sola
			if puesta.balas > 0 or not de_mira() or con_guardias:
				hud.avisar("No te quedan más balas" if puesta.balas > 0 else "Sin balas para esta arma", Hud.AMBAR)
				return
			reserva = RESERVA
			hud.avisar("Munición repuesta")
			_entra = inventario.mejor_cargador(arma)
	_tarda = datos_arma().recarga if _entra != null else TIEMPO_BALA * (1.0 if de_mira() else 0.65)
	# Del chaleco o los bolsillos sale rápido; en la mochila hay que buscarlo
	if _entra != null and not inventario.a_la_mano(_entra):
		_tarda *= 1.45
	if apuro and _entra != null:
		rapida = true
		_tarda *= APURO
		hud.avisar("De apuro: el cargador cae al suelo", Hud.AMBAR, 2.0)
	if not de_mira():
		jugador.apuntando = false
	if campana.personaje == &"armero":
		_tarda *= 0.85
	recargando = _tarda * vida.torpeza()
	sonar((&"recarga_corta" if arma == &"pistola" else (&"recarga" if de_mira() else &"recarga_fusil")) if _entra != null else (&"recarga_escopeta" if Armeria.clase(puesta.id) == &"escopeta" else &"clic"), -6.0)


var _corria := false
var _sigue_metiendo := false       ## entre una bala suelta y la siguiente
var _balas_que_quiero := &""       ## el tipo elegido en la rueda para meter de una en una

## Lo que ya entró se queda; el cargador que iba a entrar no se movió de su sitio.
func cancelar_recarga() -> void:
	recargando = 0.0
	_entra = null
	rapida = false
	_balas_que_quiero = &""
	sonar(&"clic", -9.0, 0.7)


func _suelta() -> StringName:
	if _balas_que_quiero != &"" and _balas_que_quiero in inventario.tipos_de(arma) and inventario.sueltas(_balas_que_quiero) > 0:
		return _balas_que_quiero
	for tipo: StringName in inventario.tipos_de(arma):
		if inventario.sueltas(tipo) > 0:
			return tipo
	return &""


func _recargar(delta: float) -> void:
	if recargando <= 0.0:
		return
	recargando -= delta
	if recargando > 0.0:
		return
	recargando = 0.0
	if _entra != null:
		if inventario.todo().has(_entra):
			if rapida:
				_tirar_cargador()
			else:
				inventario.cambiar_cargador(_entra, arma)
		_entra = null
		rapida = false
	elif _suelta() != &"" and inventario.meter_bala(inventario.cargado(arma), _suelta()) and inventario.cargado(arma).balas < inventario.cargado(arma).caben() and _suelta() != &"":
		_sigue_metiendo = true
		empezar_a_recargar()
	else:
		_balas_que_quiero = &""


## El de apuro: entra el nuevo y el que estaba queda a tus pies, con las balas que tuviera.
func _tirar_cargador() -> void:
	inventario.cambiar_cargador(_entra, arma)      # ahora `_entra` es el que salió
	var fuera := _entra
	var c := inventario.contenedor_de(fuera)
	if c != null:
		c.quitar(fuera)
	var va := Vector2.from_angle(randf() * TAU) * 0.35
	var p := jugador.global_position + Vector3(va.x, 0.0, va.y)
	p.y = maxf(jugador.global_position.y, mundo.altura(p.x, p.z))
	# Va solo, sin mezclarse con lo que haya ahí, para que se vea
	var b := Inventario.Bulto.new()
	b.lugar = p
	b.dentro = Contenedor.new("Cargador en el suelo", 2, 2)
	b.dentro.guardar(fuera)
	inventario.bultos.append(b)
	tirados.append(fuera)
	mostrar_bulto(b)
	sonar(&"roce", -10.0, 0.7)
	vida.ruido = maxf(vida.ruido, 0.40)
	hud.avisar("Cargador en el suelo: vale %s" % Hud.dolares(roundi(Campana.PRECIO[fuera.id])), Hud.AMBAR, 3.0)


static func es_cargador_caido(b: Inventario.Bulto) -> bool:
	return b != null and b.pieza == null and b.cuerpo == &"" and b.mueble == &"" and b.dentro.objetos.size() == 1 and b.dentro.objetos[0].es_cargador()


## De un toque, sin abrir la mochila.
func _recoger_cargador(b: Inventario.Bulto) -> void:
	var o := b.dentro.objetos[0]
	b.dentro.quitar(o)
	if not inventario.chaleco.guardar(o) and not inventario.guardar(o):
		b.dentro.guardar(o)
		hud.avisar("No cabe en ningún lado", Hud.LED, 2.5)
		return
	tirados.erase(o)
	inventario.bultos.erase(b)
	if b.nodo != null:
		b.nodo.queue_free()
	sonar(&"recarga_corta", -12.0, 0.9)
	hud.avisar("%s, con %d balas" % [o.nombre(), o.balas], Colores.VERDE, 2.0)


## Los que siguen en el suelo: cuántos y cuánto valen.
func cargadores_tirados() -> Vector2i:
	var n := 0
	var vale := 0
	for b in inventario.bultos:
		for o in b.dentro.objetos:
			if o in tirados:
				n += 1
				vale += roundi(Campana.PRECIO[o.id])
	return Vector2i(n, vale)


## Con el telémetro puesto, qué blancos se ven sin nada delante.
func _buscar_blancos() -> void:
	hud.a_la_vista.clear()
	hud.guardias_a_la_vista.clear()
	if jugador.vista != Jugador.Vista.TELEMETRO:
		return
	for b in blancos:
		if b.en_pie and jugador.direccion().angle_to(b.centro() - jugador.ojos()) < jugador.campo() * 1.2 and _se_ve(b):
			hud.a_la_vista.append(b)
	for g in patrullas.guardias:
		if g.en_pie and jugador.direccion().angle_to(g.centro() - jugador.ojos()) < jugador.campo() * 1.2 and g.hay_linea(jugador.ojos()):
			hud.guardias_a_la_vista.append(g)


func _se_ve(b: Blanco) -> bool:
	var visto := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(jugador.ojos(), b.centro(), 1))
	return not visto.is_empty() and visto.collider.has_meta(&"blanco")


const BAJAN_LA_MIRA: Array[StringName] = [&"mochila", &"ponersela", &"minimapa", &"menu", &"menu_2", &"ver_chaleco", &"ver_cargadores", &"ver_granadas", &"registrar", &"puerta", &"vehiculo", &"acostarse_cama", &"recoger_cama",
	&"sacar_agua", &"guardar_recolector", &"carrera", &"persona", &"mirar", &"granada", &"bengala", &"llenar", &"marcha", &"filo", &"arrastrar", &"trato", &"atender", &"abordar", &"bote", &"placas"]

func _al_tocar(id: StringName) -> void:
	if sigilo.activo() and not id in CON_ALGUIEN:
		return
	if not nado.puede(id):
		return
	match id:
		&"lanzarse": salto.lanzarse()
		&"abrir_vela": salto.abrir()
		&"despegar": salto.despegar()
		&"recoger_vela": salto.recoger()
	if id in [&"lanzarse", &"abrir_vela", &"despegar", &"recoger_vela"] or (jugador.volando != null and not id in Hud.EN_EL_AIRE and hud.hoja == &""):
		return
	if anemometro.abierto and id in Anemometro.GUARDAN:
		anemometro.guardar()
	if arrastre.activo() and id in Arrastre.SUELTAN:
		arrastre.soltar()
	if String(id).begins_with("rueda_"):
		Ruedas.elegir(self, StringName(String(id).get_slice(":", 0).trim_prefix("rueda_")), StringName(String(id).get_slice(":", 1)))
		return
	if String(id).begins_with("elegir_"):
		inventario.rapido = StringName(String(id).trim_prefix("elegir_"))
		hud.eligiendo = false
		return
	if String(id).begins_with("pedir_"):
		_tratar(StringName(String(id).trim_prefix("pedir_")), false)
		return
	if String(id).begins_with("dar_"):
		_tratar(StringName(String(id).trim_prefix("dar_")), true)
		return
	if String(id).begins_with("orden_"):
		hud.ordenes = false
		escuadra.ordenar(id)
		jugador.en_mano.senalar(id)
		return
	if String(id).begins_with("sacos_"):
		sacos.tocar(StringName(String(id).trim_prefix("sacos_")))
		return
	# Con el rifle en la cara todos los botones siguen ahí. Lo que pide las manos o los ojos primero baja la mira, como con la carabina
	if id in BAJAN_LA_MIRA and jugador.vista == Jugador.Vista.MIRA:
		_cambiar_vista(Jugador.Vista.VALLE)
	# Apuntar, acostarse o disparar corta la carrera
	if id in [&"mira", &"telemetro", &"acostarse", &"agacharse", &"mochila", &"menu", &"menu_2", &"registrar"]:
		hud.carrera = false
	if encargo is Identificar:
		if id == &"ver_foto":
			(encargo as Identificar).ver_la_foto(not (encargo as Identificar)._mirando)
			return
		if id == &"toque":
			(encargo as Identificar).toque(hud.toque_en)
			return
		if viendo_la_foto():
			(encargo as Identificar).ver_la_foto(false)
			return
	match id:
		&"mochila":
			_abrir_mochila(inventario.fuera if suelta.al_lado() else null)
		&"ponersela":
			suelta.ponersela()
		&"registrar":
			_registrar()
		&"puerta":
			usar_puerta()
		&"vehiculo":
			volante.tocar()
		&"heli_salta":
			volante.saltar()
		&"acostarse_cama":
			descansar_en_cama()
		&"recoger_cama":
			recoger_cama()
		&"sacar_agua":
			sacar_del_recolector()
		&"guardar_recolector":
			desarmar_recolector()
		&"rapido":
			usar_rapido()
		&"rapido_mas":
			hud.eligiendo = not hud.eligiendo
		&"carrera":
			hud.carrera = not hud.carrera
			if hud.carrera and Ajustes.carrera_suelo:
				jugador.postura = Jugador.Postura.DE_PIE
		&"inclinar_izq":
			jugador.inclinar(-1.0)
		&"inclinar_der":
			jugador.inclinar(1.0)
		&"recargar_valle", &"municion", &"recargar":
			if recargando > 0.0:
				empezar_a_recargar()
			else:
				Ruedas.recargar(self, Ruedas.elegida(self, &"recarga"))
		&"cambiar":
			if arma == &"manos":
				sacar_arma()
			else:
				cambiar_arma()
		&"placas":
			placa_rapida()
		&"jeringa":
			Ruedas.inyectar(self, Ruedas.elegida(self, &"jeringa"))
		&"motivo_0", &"motivo_1":
			atender_motivo(0 if id == &"motivo_0" else 1)
		&"fijar_mira":
			_fija = true
			hud.soltar_todo()
			sonar(&"clic", -10.0)
		&"arma_1", &"arma_2":
			var otra: StringName = &"rifle" if id == &"arma_1" else hud._segunda()
			if otra == arma:
				empezar_a_recargar()
			elif otra != &"" and inventario.cargado(otra) != null:
				empunar(otra)
		&"pistola":
			# Va a la pistola y vuelve a lo que tenías
			if arma != &"pistola":
				if inventario.cargado(&"pistola") != null:
					empunar(&"pistola")
			else:
				empunar(_larga if inventario.cargado(_larga) != null else (&"manos" if inventario.primera() == &"pistola" else inventario.primera()))
		&"persona":
			Ajustes.primera = not Ajustes.primera
			Ajustes.guardar()
			sonar(&"clic", -14.0)
		&"saltar":
			saltar()
		&"granada":
			lanzar_granada()
		&"bengala":
			lanzar_bengala()
		&"botiquin":
			curar_rapido()
		&"cuerpo":
			hud.cuerpo_abierto = true
		&"como_medir":
			hud.medir_abierto = true
			sonar(&"clic", -14.0)
			if not Ajustes.sabe_medir:
				Ajustes.sabe_medir = true
				Ajustes.guardar()
		&"medir_cerrar":
			hud.medir_abierto = false
		&"cuerpo_cerrar":
			hud.cuerpo_abierto = false
		&"vivac":
			(encargo as Territorio).tableta.abrir(&"vivac")
		&"minimapa" when encargo is Territorio:
			(encargo as Territorio).tableta.abrir(&"mapa")
		&"minimapa":
			_abrir_mochila(null)
			pantalla_mochila._tocar(&"pestana_mapa")
		&"llenar":
			llenar_agua()
		&"marcha":
			marcha = not marcha
			if marcha:
				# La marcha larga va al trote, que no agota: corriendo se acabaría en tres segundos
				hud.carrera = false
				_trota_solo = true
				hud.moviendose = true
		&"filo":
			usar_filo()
		&"arrastrar":
			arrastre.empezar()
		&"soltar_cuerpo":
			arrastre.soltar()
		&"mira":
			_mira_abajo()
		&"fuego", &"fuego_izq":
			hud.carrera = false
			_fuego_abajo()
		&"mira_caja":
			_cambiar_vista(Jugador.Vista.MIRA)
		&"telemetro":
			Ruedas.herramienta(self, Ruedas.elegida(self, &"herramientas"))
		&"telemetro_caja":
			_cambiar_vista(Jugador.Vista.TELEMETRO)
		&"salir":
			if hud.sosteniendo_mira():
				_fija = true
				hud.soltar_todo()
				sonar(&"clic", -10.0)
			else:
				_cambiar_vista(Jugador.Vista.VALLE)
		&"menu", &"menu_2":
			_abrir(&"menu")
		&"config":
			sonar(&"clic", -10.0)
			hud.soltar_todo()
			panel_ajustes.abrir()
		&"armamento":
			_abrir(&"")
			_abrir_mochila(null)
		&"soltar", &"atar", &"abatir", &"escolta_medico", &"escolta_radio", &"escolta_nadie":
			if hud.hoja == &"pastores" and encargo != null:
				encargo.responder(id)
		&"dejar":
			# En el campo de tiro no hay nada que perder
			if Operaciones.LISTA[campana.operacion].guardias:
				_abrir(&"dejar")
			else:
				_al_tocar(&"a_la_base")
		&"editor":
			_abrir(id)
			hud.abrir_editor()
		&"ed_listo":
			_abrir(&"")
			if en_base:
				hud.visible = false
				base.visible = true
			Ajustes.guardar()
		&"seguir":
			_abrir(&"")
		&"lluvia":
			# Se queda en el que elijas hasta el próximo toque
			clima.poner(((clima.cielo as int) + 1) % Clima.NOMBRE.size() as Clima.Cielo)
			clima.mezcla = 1.0
			clima.fijo = true
			poner_lluvia(clima.lluvia)
			poner_hora(campana.hora())
		&"sonido":
			con_sonido = not con_sonido
			hud.con_sonido = con_sonido
			AudioServer.set_bus_mute(0, not con_sonido)
		&"guardias":
			con_guardias = not con_guardias
			hud.con_guardias = con_guardias
			if con_guardias:
				patrullas.desplegar(self)
			else:
				patrullas.retirar()
		&"reiniciar":
			reintentar()
		&"guardar_y_salir":
			if Punto.guardar(self):
				campana = Campana.de_texto(foto)
				en_base = true
				_recargar_escena()
			else:
				_abrir(&"")
				hud.avisar("Ahora no se puede guardar", Hud.AMBAR, 3.0)
		&"a_la_base":
			volver_a_base(not Operaciones.LISTA[campana.operacion].guardias)
		&"radio":
			usar_radio()
		&"radio_reportar":
			reportar()
			hud.canal = false
		&"radio_coordenadas":
			pedir_coordenadas()
			hud.canal = false
		&"radio_extraccion":
			pedir_extraccion()
			hud.canal = false
		&"radio_abortar":
			# Pide un segundo toque: no se deshace
			if hud.seguro > 0.0:
				hud.seguro = 0.0
				abortar()
				hud.canal = false
			elif hay_canal():
				hud.seguro = 4.0
		&"radio_cerrar":
			hud.canal = false
		&"gafas":
			alternar_nocturna()
		&"selector": cambiar_modo()
		&"laser":
			alternar_laser()
		&"energia":
			hud.energia_abierta = not hud.energia_abierta
		&"energia_cerrar":
			hud.energia_abierta = false
		&"energia_panel":
			mover_panel()
		&"energia_gafas", &"energia_radio", &"energia_telemetro":
			var e := StringName(String(id).trim_prefix("energia_"))
			energia.enchufado[e] = not energia.enchufado[e]
			sonar(&"clic", -10.0)
		&"trato":
			trato = escuadra.para_tratar() if trato == null else null
		&"trato_cerrar":
			trato = null
		&"ordenes", &"senas":
			hud.ordenes = not hud.ordenes
		&"ver_chaleco", &"ver_cargadores", &"ver_granadas":
			_abrir_mochila(null)
			pantalla_mochila.saltar_a(&"chaleco")
		&"curar":
			escuadra.pedir_cura()
		&"atender":
			atender_herido()
		&"abordar":
			if recogida.se_puede_subir() and suelta.puede_irse():
				recogida.subir()
		&"bote":
			if suelta.puede_irse():
				encargo.salir()
		&"dron":
			if dron_de_turno() != null:
				dron_de_turno().alternar()
		&"sumergirse":
			nado.alternar()
		&"agacharse":
			_agacho = _reloj
			jugador.cambiar_postura(Jugador.Postura.AGACHADO)
		&"acostarse":
			if nado.en_agua():
				nado.alternar()
				return
			_acosto = _reloj
			# Ya en el suelo y con algo al lado, el dedo quieto te tapa: levantarte espera a que lo sueltes
			_se_para = jugador.postura == Jugador.Postura.ACOSTADO
			if not _se_para:
				jugador.postura = Jugador.Postura.ACOSTADO
		&"menos", &"mas":
			var antes := jugador.aumento
			var tope := jugador.aumentos().size()
			if jugador.vista == Jugador.Vista.TELEMETRO and not inventario.visor.objetos.is_empty():
				tope = mini(tope, inventario.visor.objetos[0].dato("zoom"))
			jugador.aumento = clampi(antes + (1 if id == &"mas" else -1), 0, tope - 1)
			if jugador.aumento != antes:
				sonar(&"clic", -10.0, 0.8)
		&"subir":
			_girar(0.1, 0.0)
		&"bajar":
			_girar(-0.1, 0.0)
		&"derecha":
			_girar(0.0, 0.1)
		&"izquierda":
			_girar(0.0, -0.1)
		&"deriva_cero":
			deriva = 0.0
		&"medir":
			medir()
		&"marcar":
			marcar()
		&"limpiar_lente":
			if vista_mira.limpiando < 0.0 and recargando <= 0.0:
				vista_mira.limpiar()
				sonar(&"pano", -12.0)
		&"limpiar_cerrojo":
			if limpiando_cerrojo < 0.0 and recargando <= 0.0:
				limpiando_cerrojo = 0.0
				sonar(&"pano", -12.0, 0.8)
		&"disparar":
			disparar()


# --- MIRA y FUEGO: tocar, mantener y soltar --------------------------------------------

const TOQUE_CORTO := 0.22          ## en HÍBRIDA, menos que esto deja la mira fija
const DOS_TOQUES := 0.28
var _reloj := 0.0                  ## segundos de juego
var _toco_mira := -10.0
var _toco_antes := -10.0
var _ya_apuntaba := false
var _fija := false                 ## tocaste FIJAR: soltar MIRA ya no la quita
var _al_soltar_tira := false       ## FUEGO apunta solo y tira al soltar
var _baja_en := -1.0               ## segundos para bajar la mira después de ese tiro
var _agacho := -10.0
var _larga := &"rifle"             ## a la que vuelve el botón de la pistola
var _ultima := &"rifle"            ## la que sale al dejar las manos libres


func apunta_ya() -> bool:
	return jugador.apuntando or jugador.vista == Jugador.Vista.MIRA


## Con el rifle abre la mira; con lo demás, el arma sube a la cara.
func apuntar(si: bool) -> void:
	if si == apunta_ya():
		return
	if si and arma == &"manos" and not sacar_arma():
		return
	hud.carrera = false
	if si and _bajar_visor() and inventario.clip.objetos.is_empty() and campana.es_noche():
		hud.avisar("Guardaste el visor de mano. Un visor de mira te deja ver por el lente", Hud.AMBAR, 3.0)
	if si and de_mira() and inventario.cargado(arma).mira == &"":
		hud.avisar("Este rifle no tiene mira: ponle una en ARMERÍA", Hud.AMBAR, 3.0)
		return
	if con_aumento() or jugador.vista == Jugador.Vista.MIRA:
		_cambiar_vista(Jugador.Vista.MIRA if si else Jugador.Vista.VALLE)
	else:
		jugador.apuntando = si and recargando <= 0.0


func _mira_abajo() -> void:
	if _cambio > 0.0:
		return
	_fija = false
	_ya_apuntaba = apunta_ya()
	if jugador.vista == Jugador.Vista.MIRA:
		# Con la mira abierta, el mismo botón es la X que la baja, en cualquier modo
		apuntar(false)
		return
	_toco_antes = _toco_mira
	_toco_mira = _reloj
	match Ajustes.apuntar:
		Ajustes.Apuntar.MANTEN, Ajustes.Apuntar.HIBRIDA:
			apuntar(true)
		Ajustes.Apuntar.TOCAR:
			apuntar(not _ya_apuntaba)
		Ajustes.Apuntar.DOBLE:
			if _reloj - _toco_antes <= DOS_TOQUES:
				_toco_mira = -10.0
				apuntar(not _ya_apuntaba)


func _al_soltar(id: StringName) -> void:
	match id:
		&"mira":
			if _fija or jugador.vista == Jugador.Vista.TELEMETRO:
				return
			if Ajustes.apuntar == Ajustes.Apuntar.MANTEN:
				apuntar(false)
			elif Ajustes.apuntar == Ajustes.Apuntar.HIBRIDA:
				apuntar(_reloj - _toco_mira < TOQUE_CORTO and not _ya_apuntaba)
		&"fuego", &"fuego_izq":
			if _al_soltar_tira and not hud.disparando():
				_al_soltar_tira = false
				if de_mira():
					disparar()
				elif not datos_arma().seguido:
					disparar_apoyo(true)
				_baja_en = 0.45
		&"acostarse":
			if _se_para and not nado.en_agua() and exposicion.tapandose < 0.25 and (exposicion.escondido == &"" or _reloj - _acosto < 0.35) and _reloj - _acosto < 0.8:
				jugador.postura = Jugador.Postura.DE_PIE
			_se_para = false
		&"agacharse":
			# Sin botón de ACOSTARSE, mantener AGACHARSE acuesta
			if Ajustes.sin_acostarse and _reloj - _agacho > 0.35 and not nado.en_agua():
				jugador.postura = Jugador.Postura.ACOSTADO


var _acosto := 0.0
var _se_para := false

## Cada paso suena según lo que pisas: el vidrio y los escombros crujen, menos si vas agachado y despacio.
func _al_pisar() -> void:
	var va := Vector2(jugador.velocity.x, jugador.velocity.z).length()
	var que := _que_pisas()
	if que == &"":
		sonar(&"paso", lerpf(-26.0, -11.0, clampf(vida.ruido * 1.4, 0.0, 1.0)), randf_range(0.9, 1.1))
		return
	var fuerte := 0.16 if jugador.postura != Jugador.Postura.DE_PIE and va < 1.75 else (0.42 if va < 1.6 else (0.66 if va < 2.3 else 0.95))
	vida.ruido = maxf(vida.ruido, fuerte)
	sonar(que, lerpf(-30.0, -7.0, fuerte), randf_range(0.88, 1.12))


func _que_pisas() -> StringName:
	var p := jugador.global_position
	if encargo != null and encargo.vidrios.any(func(v: Vector3) -> bool: return v.distance_squared_to(p) < 1.7):
		return &"cristal"
	return &"cascajo" if rotura.montones.any(func(m: Vector3) -> bool: return m.distance_squared_to(p) < 2.2) else &""


func _fuego_abajo() -> void:
	if arma == &"manos":
		sacar_arma()
		return
	if Ajustes.apunta_solo(inventario.cargado(arma).id) and not apunta_ya():
		_baja_en = -1.0
		_al_soltar_tira = true
		apuntar(true)
		return
	if de_mira():
		disparar()
	else:
		disparar_apoyo(true)


func saltar() -> void:
	if nado.en_agua():
		if nado.bajo_el_agua():
			nado.alternar()
		return
	var costo := 9.0 + 9.0 * inventario.carga()
	if inventario.carga() > 1.0:
		hud.avisar("Vas con sobrecarga: suelta peso", Hud.AMBAR, 2.0)
		return
	if vida.piernas < costo and jugador.postura != Jugador.Postura.ACOSTADO:
		hud.avisar("Sin aliento: descansa las piernas", Hud.AMBAR, 2.0)
		return
	if jugador.saltar():
		vida.piernas = maxf(0.0, vida.piernas - costo)


## Lo que cura, de lo que más conviene ahora a lo que menos.
func _para_curarse() -> Array:
	if vida.sangra.values().has(Supervivencia.Sangra.GRAVE):
		return [&"torniquete", &"gasa", &"inyector_coagulante", &"botiquin", &"primeros_auxilios", &"kit_medico", &"venda"]
	if vida.salud > 88.0 or vida.sangra.size() > 0:
		return [&"venda", &"botiquin_chico", &"botiquin", &"primeros_auxilios", &"kit_medico"]
	return [&"botiquin", &"botiquin_chico", &"primeros_auxilios", &"kit_medico", &"venda"]


func curaciones() -> int:
	var n := 0
	for id: StringName in [&"venda", &"botiquin_chico", &"botiquin", &"primeros_auxilios", &"kit_medico"]:
		n += inventario.cuantos(id)
	return n


## Lo que llevas para ese motivo, lo que más conviene primero. Nada si no llevas.
func remedio(m: Dictionary) -> Objeto:
	for id: StringName in m.cura:
		for o in inventario.todo():
			if o.id == id and not o.plegado:
				return o
	return null


## Un toque en el motivo por el que baja la vida usa lo que lo arregla.
func atender_motivo(i: int) -> void:
	var lista := vida.motivos()
	if i >= lista.size():
		return
	var o := remedio(lista[i])
	if o == null:
		hud.avisar("No llevas %s" % (Objeto.CATALOGO[lista[i].cura[0]].nombre as String).to_lower(), Hud.AMBAR, 2.5)
		return
	if o.id == &"manta_termica":
		tender_manta(o)
		return
	consumir(o)


# --- Placas ------------------------------------------------------------------------------

## En la partida cambiar una placa toma su tiempo, y moverte lo corta.
func poner_placa(o: Objeto, en: Contenedor) -> void:
	if inventario.torso.objetos.is_empty():
		hud.avisar("Sin chaleco no hay dónde ponerla", Hud.AMBAR, 2.5)
		return
	if not en.sostiene():
		hud.avisar("%s: tu chaleco no lleva placa ahí" % en.nombre, Hud.AMBAR, 2.5)
		return
	pasar_cosas("Cambiando la placa", func() -> void:
		if inventario.contenedor_de(o) == null:
			return
		if inventario.cambiar_pieza(o, en):
			sonar(&"recarga", -8.0, 0.8)
			hud.avisar("%s: %s al %d %%" % [en.nombre, (o.dato("material", "placa") as String).to_lower(), ceili(o.estado)], Colores.VERDE, 2.5)
		else:
			hud.avisar("No hay sitio para la placa vieja", Hud.LED, 2.5))


## Un toque: la que más falta hace.
func placa_rapida() -> void:
	var va := Ruedas.placa_que_falta(self)
	if va.is_empty():
		hud.avisar("Sin chaleco no hay dónde ponerla" if inventario.torso.objetos.is_empty() else ("No llevas placas de repuesto" if Ruedas.placas_guardadas(self).is_empty() else "Tus placas puestas son las mejores que llevas"), Hud.AMBAR, 2.5)
		return
	poner_placa(va[0], va[1])


# --- Linterna y brújula ------------------------------------------------------------------

var linterna_puesta := false
var _haz: SpotLight3D

func alternar_linterna() -> void:
	linterna_puesta = not linterna_puesta and inventario.cuantos(&"linterna") > 0
	if _haz == null:
		_haz = SpotLight3D.new()
		_haz.spot_range = 46.0
		_haz.spot_angle = 24.0
		_haz.spot_attenuation = 0.8
		_haz.light_energy = 7.0
		_haz.light_color = Color(1.0, 0.96, 0.86)
		_haz.shadow_enabled = false
		add_child(_haz)
	_haz.visible = linterna_puesta
	sonar(&"clic", -6.0, 1.4)
	if linterna_puesta:
		hud.avisar("Linterna encendida: de noche te ven de más lejos", Hud.AMBAR, 2.5)


func _alumbrar() -> void:
	if not linterna_puesta:
		return
	if inventario.cuantos(&"linterna") == 0:
		linterna_puesta = false
		_haz.visible = false
		return
	var ojo := jugador.camara_activa()
	_haz.global_transform = Transform3D(ojo.global_basis, jugador.ojos() + ojo.global_basis * Vector3(0.12, -0.12, -0.25))


## Dice el rumbo y hacia dónde queda lo que buscas.
func mirar_brujula() -> void:
	var g := roundi(hud.rumbo()) % 360
	var linea := "Rumbo %d°, al %s" % [g, Escuadra.rumbo_de(Vector3(sin(deg_to_rad(g)), 0, -cos(deg_to_rad(g))))]
	var meta := falta_al_objetivo()
	if en_encargo() and meta >= 0.0:
		linea += " • objetivo a %s km" % Hud.decimal(meta / 1000.0)
	sonar(&"clic", -10.0, 1.1)
	hud.avisar(linea, Hud.LETRA, 3.5)


## Usa lo que haga falta de los bolsillos, el chaleco o la mochila.
func curar_rapido() -> void:
	for id: StringName in _para_curarse():
		for o in inventario.todo():
			if o.id == id:
				consumir(o)
				return
	hud.avisar("No llevas vendas ni botiquín", Hud.AMBAR, 2.5)


func lanzar_granada() -> void:
	var cual := Ruedas.granada_lista(self)
	if jugador.con_lente() or _cambio > 0.0 or cual == &"" or not inventario.gastar(cual):
		return
	_cambio = 0.7
	jugador.apuntando = false
	jugador.encarado = 0.6
	jugador.en_mano.esconder()
	sonar(&"clic", -6.0, 1.3)
	var g := Granada.new()
	g.juego = self
	g.clase = cual
	add_child(g)
	var hacia := -jugador.camara_activa().global_basis.z
	g.global_position = jugador.ojos() + hacia * 0.35 + Vector3(0, -0.05, 0)
	g.velocidad = (hacia + Vector3(0, 0.22, 0)).normalized() * (17.0 if jugador.postura != Jugador.Postura.ACOSTADO else 11.0) + jugador.velocity * 0.5
	hud.avisar("%s: %s" % [(Granada.CUALES[cual][1] as String).capitalize(), Granada.CUALES[cual][2]], Hud.AMBAR, 1.6)


## Conmoción o cegadora: a los de ellos los deja sin ver ni disparar un momento, y a ti también si te toca.
func aturdir(p: Vector3, ciega: bool) -> void:
	var yo := jugador.global_position
	var d := p.distance_to(jugador.ojos())
	get_tree().create_timer(d / SONIDO, false).timeout.connect(func() -> void: sonar_en(&"explosion", p + Vector3(0, 1.0, 0), -7.0 - d / 60.0, 1.7 if ciega else 1.25))
	_bola(p, 0.9 if ciega else 1.3, Color(1, 1, 1, 0.95) if ciega else Color(0.80, 0.78, 0.72, 0.8), 0.16 if ciega else 0.5, 0.4)
	for i in 5:
		_bola(p + Vector3(randf_range(-0.8, 0.8), randf_range(0, 0.8), randf_range(-0.8, 0.8)), randf_range(0.5, 0.9), Color(0.75, 0.75, 0.74, 0.5), randf_range(0.8, 1.6), randf_range(0.6, 1.6))
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.94, 0.97, 1.0)
	luz.omni_range = 34.0 if ciega else 14.0
	luz.light_energy = 26.0 if ciega else 6.0
	luz.position = p + Vector3(0, 0.8, 0)
	add_child(luz)
	var t := luz.create_tween()
	t.tween_property(luz, "light_energy", 0.0, 0.45)
	t.tween_callback(luz.queue_free)
	deslumbrar(1.0 if ciega else 0.3)
	var cuantos := 0
	for g in patrullas.guardias:
		if not g.en_pie or g.a_bordo != null:
			continue
		var lejos := g.global_position.distance_to(p)
		if lejos < (Granada.CIEGA if ciega else Granada.ATURDE) and g.hay_linea(p):
			g.aturdir(lerpf(6.5, 3.0, lejos / Granada.CIEGA) if ciega else lerpf(5.0, 2.5, lejos / Granada.ATURDE), 0.0 if ciega else 9.0)
			cuantos += 1
	patrullas.se_oyo_un_tiro(p, false, 0.55)
	if fauna != null:
		fauna.ruido_fuerte(p, 300.0)
	if cuantos > 0:
		hud.avisar("%s a %d" % ["Cegaste" if ciega else "Aturdiste", cuantos], Colores.VERDE, 2.5)
	# Lo tuyo: de frente ciega más que de espaldas; bajo techo o lejos, poco
	if d < (Granada.CIEGA if ciega else Granada.ATURDE) + 2.0 and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(jugador.ojos(), p, 1)).is_empty():
		var cerca := 1.0 - d / ((Granada.CIEGA if ciega else Granada.ATURDE) + 2.0)
		var frente := (-jugador.camara_activa().global_basis.z).angle_to(p - jugador.ojos())
		if ciega:
			_ceguera = maxf(_ceguera, (3.2 if frente < 1.0 else 0.9) * (0.35 + 0.65 * cerca))
		else:
			_mareo = maxf(_mareo, 4.5 * (0.35 + 0.65 * cerca))
			hud.recibir_golpe(p - yo)
		_aturdido = maxf(_aturdido, 3.5 * (1.0 - aisla()))


var _ceguera := 0.0               ## segundos sin ver, por tu propia cegadora
var _mareo := 0.0                 ## segundos caminando mal, por la conmoción
var _ahogo := 0.0

## Dentro del gas: con máscara no pasa nada.
func respirar_gas() -> void:
	if Inventario.en_ranura(inventario.cara) in Prendas.MASCARAS:
		return
	vida.aire = maxf(0.0, vida.aire - 14.0)
	_mareo = maxf(_mareo, 0.8)
	_ahogo -= 0.5
	if _ahogo <= 0.0:
		_ahogo = 1.5
		vida.ruido = minf(1.0, vida.ruido + 0.6)
		hud.avisar("Gas: sal de ahí o ponte una máscara antigás", Hud.LED, 2.0)
		if vida.herir(2.4, &"torax"):
			_caer()


func _pasar_el_aturdimiento(delta: float) -> void:
	_ceguera = maxf(0.0, _ceguera - delta)
	_mareo = maxf(0.0, _mareo - delta)
	hud.ceguera = clampf(_ceguera / 1.1, 0.0, 1.0)
	if _mareo > 0.0:
		jugador.aguante *= 0.55
		var t := clima.tiempo * 2.3
		jugador.guinada += sin(t) * 0.0035 * minf(1.0, _mareo)
		jugador.cabeceo += cos(t * 0.8) * 0.0022 * minf(1.0, _mareo)


## Tu bengala: sale hacia donde miras. Apuntando, hasta donde da la vista; si no, a unos 130 metros.
func lanzar_bengala() -> void:
	if _cambio > 0.0 or not inventario.gastar(&"bengala"):
		return
	_cambio = 0.7
	jugador.en_mano.esconder()
	sonar(&"bengala", -5.0)
	vida.ruido = maxf(vida.ruido, 0.7)
	var ojo := jugador.camara_activa()
	var hacia := -ojo.global_basis.z
	var plano := Vector3(hacia.x, 0, hacia.z).normalized()
	var lejos := 130.0
	if jugador.apuntando or jugador.con_lente():
		var toca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojo.global_position, ojo.global_position + hacia * 420.0, 1))
		lejos = clampf(420.0 if toca.is_empty() else ojo.global_position.distance_to(toca.position), 60.0, 420.0)
	var donde := jugador.global_position + plano * lejos
	var hay := patrullas.tu_bengala(donde)
	hud.avisar("Bengala a %d m%s" % [roundi(lejos), "" if hay == 0 else ": alumbra a %d" % hay], Hud.AMBAR, 3.0)


func atender_herido() -> void:
	var c := escuadra.a_tu_lado()
	if c == null:
		return
	if escuadra.atender(c):
		sonar(&"recarga_corta", -10.0, 0.7)
	else:
		hud.avisar("No llevas botiquín ni kit para atenderlo", Hud.AMBAR)


var en_vivo := false               ## la mochila abierta sin detener el juego

func _abrir_mochila(bulto: Inventario.Bulto) -> void:
	hud.soltar_todo()
	sacos.dejar()
	# Revisar a alguien no detiene el juego: te pueden ver
	en_vivo = bulto != null and (bulto.cuerpo != &"" or bulto.mueble != &"")
	get_tree().paused = not en_vivo
	pantalla_mochila.abrir(bulto)
	if en_vivo:
		pantalla_mochila.avisar("El juego sigue: te pueden ver", Hud.AMBAR)
	sonar(&"clic", -10.0)


## El menú detiene el juego mientras está abierto.
func _abrir(cual: StringName) -> void:
	hud.hoja = cual
	hud._hay_punto = cual == &"abatido" and Punto.sirve_en(campana.operacion) and Punto.hay()
	hud.soltar_todo()
	get_tree().paused = cual != &""
	sonar(&"clic", -10.0)


func _cambiar_vista(vista: Jugador.Vista) -> void:
	if vista == Jugador.Vista.MIRA and de_mira() and not con_aumento():
		hud.avisar("Este rifle no tiene mira%s: ponle una en ARMERÍA" % ("" if inventario.puesto.mira == &"" else " de aumento"), Hud.AMBAR, 3.0)
		return
	if vista == Jugador.Vista.MIRA and not empunar_la_de_mira():
		hud.avisar("No llevas un arma con mira de aumento: pon una en la base", Hud.AMBAR, 3.0)
		return
	if vista == Jugador.Vista.TELEMETRO:
		inventario.traer(inventario.visor)       # si iba en la mochila, se saca
	if vista == Jugador.Vista.VALLE:
		_fija = false
	jugador.apuntando = false
	var antes := jugador.vista
	_poner_la_mira()
	jugador.cambiar_vista(vista)
	mundo.ver_detalle_lejano(jugador.con_lente())
	# El dedo que abrió la mira la sigue sosteniendo
	var siguen: Array[StringName] = [&"mira", &"fuego", &"fuego_izq", &"aire", &"palanca", &"vista"]
	# Entre el valle y la mira los botones no se mueven: quien camina o gira sigue sin levantar el dedo
	hud.soltar_todo(siguen if vista != Jugador.Vista.TELEMETRO and antes != Jugador.Vista.TELEMETRO else ([] as Array[StringName]))


# --- Telémetro ------------------------------------------------------------

## Hasta dónde llega el telémetro que llevas.
func alcance_laser() -> float:
	return 0.0 if inventario.visor.objetos.is_empty() else inventario.visor.objetos[0].dato("alcance")


func medir() -> void:
	if hud.midiendo:
		return
	if not inventario.traer(inventario.visor):
		hud.avisar("No llevas telémetro: ponlo en la base", Hud.AMBAR)
		return
	var visor := inventario.visor.objetos[0]
	if vida.pila <= 0.0:
		hud.avisar("Sin pila: usa una de la MOCHILA")
		return
	vida.pila = maxf(0.0, vida.pila - (visor.dato("gasta") as float) * (0.5 if campana.personaje == &"observador" else 1.0))
	hud.midiendo = true
	sonar(&"laser", -8.0)
	# El rayo sale al tocar: si el pulso se mueve después, no cambia la lectura
	var desde := jugador.ojos()
	var hacia := jugador.direccion()
	if jugador.vista == Jugador.Vista.TELEMETRO:
		var menor := HAZ
		for b in blancos:
			var angulo := jugador.direccion().angle_to(b.centro() - desde)
			if b.en_pie and angulo < menor and _se_ve(b):
				menor = angulo
				hacia = desde.direction_to(b.centro())
		for g in patrullas.guardias:
			var angulo := jugador.direccion().angle_to(g.centro() - desde)
			if g.en_pie and angulo < menor and g.hay_linea(desde):
				menor = angulo
				hacia = desde.direction_to(g.centro())
	var consulta := PhysicsRayQueryParameters3D.create(desde, desde + hacia * alcance_laser(), 1 | Guardia.CAPA)
	var eco := get_world_3d().direct_space_state.intersect_ray(consulta)
	await get_tree().create_timer(TIEMPO_LASER).timeout
	hud.midiendo = false
	hud.blanco_medido = 0
	if eco.is_empty():
		punto_medido = Vector3.INF
		# Sin lectura por dos motivos distintos: apuntas al cielo, o a algo que queda más lejos de lo que mide el aparato
		hud.distancia = -2.0 if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + hacia * 6000.0, 1)).is_empty() else -3.0
		hud.correccion_ideal = NAN
	else:
		punto_medido = eco.position
		var d := punto_medido - desde
		hud.distancia = d.length()
		if eco.collider.has_meta(&"blanco"):
			var b := eco.collider.get_meta(&"blanco") as Blanco
			b.detectado = true
			hud.blanco_medido = blancos.find(b) + 1
		elif eco.collider.has_meta(&"guardia"):
			(eco.collider.get_meta(&"guardia") as Guardia).marcado = not (eco.collider.get_meta(&"guardia") is Vecino or eco.collider.get_meta(&"guardia") is Rival)
			hud.avisar("Talibán marcado", Hud.AMBAR, 2.0)
		hud.correccion_ideal = maxf(0.0, Balistica.correccion(Vector2(d.x, d.z).length(), d.y))
	_rehacer_tarjeta()


# --- MARCAR: el observador contesta por radio ----------------------------------

const TARDA_OBSERVADOR := 1.2
var esperando_observador := false
var metros_marcados := 0              ## lo que dijo el observador; 0 mientras lo mide
var _marcado: Node3D                  ## a quién sigue la marca
var _donde_marque := Vector3.INF


func hay_observador() -> bool:
	return encargo is EnPuesto or is_instance_valid(escuadra) and escuadra.activo(&"observador") != null


## Dónde va la marca ahora. INF si no hay ninguna.
func punto_marcado() -> Vector3:
	if is_instance_valid(_marcado):
		if not _marcado.en_pie:
			return Vector3.INF
		return _marcado.centro()
	return _donde_marque


## Marca lo que está en la cruz y le pregunta al observador, que solo dice a cuántos metros está.
func marcar() -> void:
	if esperando_observador:
		return
	if not hay_observador():
		hud.avisar("Sin observador: mide con el TELÉMETRO", Hud.AMBAR, 2.4)
		return
	var desde := jugador.ojos()
	var hacia := jugador.direccion()
	_marcado = null
	_donde_marque = Vector3.INF
	metros_marcados = 0
	var eco := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + hacia * 3200.0, 1 | Guardia.CAPA))
	if not eco.is_empty():
		_donde_marque = eco.position
		for clase: StringName in [&"blanco", &"guardia"]:
			if eco.collider.has_meta(clase) and not eco.collider.get_meta(clase) is Vecino and not eco.collider.get_meta(clase) is Rival:      # a la gente no se le pone marca: solo a cuánto está
				_marcado = eco.collider.get_meta(clase)
	if _marcado == null:                    # la cruz casi encima también vale
		var menor := 0.0035
		for x: Node3D in blancos + patrullas.guardias:
			var angulo: float = hacia.angle_to(x.centro() - desde)
			if x.en_pie and angulo < menor and (_se_ve(x) if x is Blanco else (x as Guardia).hay_linea(desde)):
				menor = angulo
				_marcado = x
	esperando_observador = true
	sonar(&"clic", -10.0)
	await get_tree().create_timer(TARDA_OBSERVADOR).timeout
	esperando_observador = false
	if not hay_observador():
		_marcado = null
		_donde_marque = Vector3.INF
		return
	sonar(&"clic_radio", -8.0)
	var punto := punto_marcado()
	if punto == Vector3.INF:
		_dice_el_observador("Ahí no veo nada que medir", true)
		return
	metros_marcados = roundi(punto.distance_to(jugador.ojos()))
	if _marcado is Guardia:
		(_marcado as Guardia).marcado = true
	elif _marcado is Blanco:
		(_marcado as Blanco).detectado = true
	_dice_el_observador("%s, %s metros" % ["Blanco marcado" if _marcado != null else "Punto marcado", Hud.miles(metros_marcados)], true)


## El de la escuadra o, en las misiones de identificar, el del telescopio.
func _dice_el_observador(texto: String, urgente := false) -> void:
	if encargo is EnPuesto:
		(encargo as EnPuesto).decir(texto, urgente)
	else:
		escuadra.decir(&"observador", texto, urgente)


## Sin medir, la tarjeta cubre todo el alcance. Al medir, se acerca a esa distancia.
func _rehacer_tarjeta() -> void:
	var inicio := 400.0
	var salto := 200.0
	if hud.distancia > 0.0:
		salto = 50.0
		inicio = maxf(Balistica.CERO, roundf(hud.distancia / salto) * salto - 4 * salto)
	var filas: Array[Vector2] = []
	for i in 9:
		var d := inicio + salto * i
		filas.append(Vector2(d, Balistica.correccion(d)))
	hud.poner_tarjeta(filas)

# --- Disparo --------------------------------------------------------------

func disparar(con_toque := true) -> void:
	if nado.bajo_el_agua() or sigilo.activo() or inventario.cargado(arma) == null or _bajar_visor():
		return
	if con_toque and recargando > 0.0 and cargador > 0:
		cancelar_recarga()
	if recarga > 0.0 or recargando > 0.0 or _cambio > 0.0 or limpiando() or _soltar_lo_de_las_manos():
		return
	if cargador == 0:
		sonar(&"vacio", -6.0)
		hud.avisar("Sin balas: toca RECARGAR")
		return
	var tipo: StringName = inventario.puesto.tiros.pop_back()
	disparos += 1
	exposicion.disparaste()
	# El rifle se ensucia: con el cerrojo seco se acciona más lento, y con el cañón sucio a veces se traba
	campana.canon = maxf(0.0, campana.canon - _con_armero())
	campana.cerrojo = maxf(0.0, campana.cerrojo - (0.9 if clima.lluvia != Clima.Lluvia.NADA else 0.6) * _con_armero())
	var con_supresor := inventario.puesto.boca != &""
	if con_supresor:
		campana.supresor = minf(100.0, campana.supresor + 0.3)
	var datos := datos_arma()
	var de_cerrojo := Armeria.de_cerrojo(inventario.puesto.id)
	_ciclo = (datos.cada_auto if inventario.puesto.auto else datos.cada) * (0.9 if campana.personaje == &"francotirador" else 1.0) * (1.0 + 0.8 * maxf(0.0, (50.0 - campana.cerrojo) / 50.0))
	if campana.canon < 30.0 and randf() < 0.15:
		_ciclo += 2.0
		hud.avisar("Se trabó el cerrojo: el rifle está sucio", Hud.AMBAR, 2.5)
	elif _se_traba_por_arena():
		_ciclo += 1.6
	var retiene := de_cerrojo and guarda_vaina
	if retiene:
		_ciclo *= LENTO_CON_VAINA
	recarga = _ciclo
	# Sin supresor se oye más fuerte. El .338 siempre sonó con él puesto
	acustica.tiro(datos.sonido, (-5.0 if con_supresor else 3.0) if datos.sonido == &"disparo_338" else (-12.0 if con_supresor else 0.0), 1.0)
	sonar(datos.sonido, (3.0 if con_supresor else 5.0) if datos.sonido == &"disparo_338" else (-5.0 if con_supresor else 0.0), randf_range(0.97, 1.03))
	if de_cerrojo:
		get_tree().create_timer(0.75).timeout.connect(func() -> void:
			sonar(&"cerrojo", -8.0 if not retiene else -15.0, 1.0 if not retiene else 0.86)
			if not retiene:
				_expulsar(tipo))
	else:
		_expulsar(tipo)
	var elevar := _elevado()
	var va := _salida(elevar)
	var previsto := _resultado_previsto(elevar) if jugador.con_lente() else ""
	if not jugador.con_lente():
		# Desde la cadera no hay mira: sale más o menos hacia la cruz
		va = jugador.rumbo_del_arma() if jugador.con_corporal() else _hacia_la_cruz(jugador.ojos())
		va = va.rotated(va.cross(Vector3.UP).normalized(), abertura() * sqrt(randf())).rotated(va, randf() * TAU)
		jugador.encarado = 1.8
		_fogonazo(va)
	# El lente va 7 cm más arriba que el cañón: si el muro solo tapa el cañón, la bala sale de ahí y se queda en la piedra
	var desde := jugador.ojos()
	var mira := jugador.direccion() if jugador.con_lente() else va
	var ahogada := false
	if jugador.con_corporal():
		desde = _boca_libre()            # sale del cañón de verdad: si hay un muro delante, pega ahí sola
	elif not cobijo.canon_tapado(desde, mira, va).is_empty():
		desde += Cobijo.bajo_la_mira(mira)
		ahogada = true
		previsto = "Cañón bloqueado: la bala pegó en el muro"
	jugador.en_mano.patear(0.9 * (datos.salto as float))
	_aturdido = 2.4 * (1.0 - aisla())
	var bala := Bala.new()
	bala.tipo = tipo
	bala.arma = inventario.puesto.id
	add_child(bala)
	bala.choco.connect(_al_chocar.bind(previsto))
	bala.se_perdio.connect(func(_b: Bala) -> void: hud.avisar("La bala se perdió de vista"))
	bala.disparar(desde, va * Balistica.VELOCIDAD)
	if ahogada:
		bala._fuerza = 0.0               # pega de lleno: no atraviesa la repisa por la esquina
	nado.disparaste(con_supresor)
	var se_oye := Armeria.se_oye(inventario.puesto)
	patrullas.se_oyo_un_tiro(jugador.global_position, Objeto.BALAS[tipo].has("traza"), se_oye, cobijo.tapa_fogonazo)
	if is_instance_valid(escuadra):
		escuadra.dispaste()
	if fauna != null:
		fauna.ruido_fuerte(jugador.global_position, 260.0 * se_oye, true)
	deslumbrar(0.22 if Objeto.BALAS[tipo].has("traza") else 0.12)
	# Agachado y acostado, el rifle salta menos
	jugador.golpe_retroceso = (jugador.campo() if jugador.con_lente() else 0.6) * (0.028 if cobijo.apoyado else [0.14, 0.08, 0.065][jugador.postura] as float) * (datos.salto as float)
	if jugador.con_corporal():
		corporal.patear(jugador.golpe_retroceso)


## Con arena en el cerrojo, un tiro de cada cinco lo traba un momento.
func _se_traba_por_arena() -> bool:
	if not cerrojo_sucio() or randf() > 0.2:
		return false
	hud.avisar("Se trabó por la arena: limpia el cerrojo", Hud.AMBAR, 2.5)
	return true


func _expulsar(tipo: StringName) -> void:
	if jugador.con_corporal():
		vainas.soltar(jugador.en_mano.ventana(), jugador.rumbo_del_cuerpo(), tipo)      # salta delante de la cámara, a la derecha
		return
	vainas.soltar(jugador.ojos() + Basis(Vector3.UP, jugador.guinada) * Vector3(0.16, -0.12, -0.25), jugador.guinada, tipo)


# --- Armas de apoyo ---------------------------------------------------------

const SIN_ARMA := {"nombre": "Manos libres", "breve": "MANOS", "ranura": &"manos", "seguido": false, "abre": 0.0, "recarga": 0.0, "cada": 1.0, "salto": 0.0, "fuerte": 0.0}

## Los números del arma que tiene en las manos.
func datos_arma() -> Dictionary:
	var o := inventario.cargado(arma)
	return _datos_de_serie() if o == null or o.largo == 0 else Apariencia.con_canon(_datos_de_serie(), o.largo)


func _datos_de_serie() -> Dictionary:
	var o := inventario.cargado(arma)
	return SIN_ARMA if o == null else Armeria.ARMAS[o.id]


## Si lo que tenías en las manos ya no está, toma la primera que lleves. Con las manos libres se queda así.
func _ver_que_tienes() -> void:
	var o := inventario.cargado(arma)
	jugador.encara_a = Apariencia.rapidez_al_apuntar(0 if o == null else o.largo) * (1.0 if o == null or de_mira() and o.de_aumento() else Miras.ENCARA.get(o.mira, 1.0) as float)
	if arma != &"manos" and inventario.cargado(arma) == null:
		empunar(inventario.primera())


## De las manos libres a la última arma que tuviste. Falso si no llevas ninguna.
func sacar_arma() -> bool:
	var cual := _ultima if inventario.cargado(_ultima) != null else inventario.primera()
	if cual == &"manos":
		hud.avisar("No llevas armas", Hud.AMBAR, 2.0)
		return false
	empunar(cual)
	return true


## Saca un arma de la mochila y la pone en su sitio. Si no hay uno libre, la que estaba ahí pasa a la mochila.
func sacar_guardada(i: int) -> void:
	var hay := Ruedas.armas_guardadas(self)
	if i >= hay.size():
		return
	var o := hay[i]
	var de_un_caido := not o in inventario.todo()
	var en := inventario.pistolera
	if Armeria.ARMAS[o.id].ranura != &"pistola":
		en = inventario.arnes if inventario.arnes.objetos.is_empty() else inventario.colgada
	if not inventario.cambiar_pieza(o, en):
		hud.avisar(Inventario.NO_CABE + " para guardar la otra arma", Hud.AMBAR, 3.0)
		return
	jugador.apuntando = false
	vestir()
	arma = &"manos"
	empunar(&"pistola" if en == inventario.pistolera else (&"rifle" if en == inventario.arnes else &"larga"))
	_cambio = 1.6                        # abrir la mochila toma su tiempo
	hud.avisar("%s: %s. Tiene %d balas" % [Armeria.ARMAS[o.id].breve, "la tomaste del caído" if de_un_caido else "la sacaste de la mochila", o.balas], Hud.LETRA, 3.0)


## Las armas a la espalda y a la funda: las manos quedan libres.
func manos_libres() -> void:
	empunar(&"manos")
	hud.avisar("Manos libres: las armas van a la espalda", Hud.AMBAR, 1.8)


## Si lo que tienes en las manos se apunta por la mira, vaya en la ranura que vaya.
func de_mira() -> bool:
	return inventario.de_mira(arma)


## Si el arma de las manos se usa por un ocular con aumentos: cualquier rifle de precisión, o un fusil con su 1-4 o su 4-8.
func con_aumento() -> bool:
	return inventario.con_aumento(arma)


## Lo que acerca el arma de las manos: los pasos de su mira, o lo que hace apuntar con ella si no lleva.
func _poner_la_mira() -> void:
	jugador.lente = con_aumento()
	jugador.poner_mira(inventario.puesto.mira)
	var o := inventario.cargado(arma)
	jugador.campo_encarado = Jugador.CAMPO_ENCARADO if o == null or jugador.lente else Armeria.campo_al_apuntar(o.id)


## Se pone en las manos un arma con mira de aumento, si lleva alguna.
func empunar_la_de_mira() -> bool:
	for cual: StringName in [arma, &"rifle", &"larga"]:
		if inventario.con_aumento(cual):
			empunar(cual)
			return true
	return false


## Las que llevas, empezando por el rifle.
func armas() -> Array[StringName]:
	var lista: Array[StringName] = []
	for cual: StringName in [&"rifle", &"larga", &"pistola"]:
		if inventario.cargado(cual) != null:
			lista.append(cual)
	return lista


func cambiar_arma() -> void:
	var lista := armas()
	if lista.is_empty() or (lista.size() == 1 and lista[0] == arma):
		hud.avisar("No llevas otra arma: ponla en la base")
		return
	empunar(lista[(lista.find(arma) + 1) % lista.size()])


## Un guardia al alcance del cuchillo que todavía no sabe que estás ahí. Nada si no hay.
func al_alcance_del_filo() -> Guardia:
	return sigilo.objetivo()


func usar_filo() -> void:
	sigilo.empezar()


## Ya cayó. Se revisa como a cualquier otro.
func al_neutralizar(g: Guardia) -> void:
	_ciclo = Armeria.ARMAS[inventario.filo.objetos[0].id].cada if not inventario.filo.objetos.is_empty() else 0.9
	recarga = _ciclo
	sonar(&"tajo", -15.0, randf_range(0.95, 1.05))
	impactos += 1
	con_cuchillo += 1
	g.callado = true
	g.caer()
	if not inventario.filo.objetos.is_empty():
		_a_mi_cuaderno(-1, inventario.filo.objetos[0].id, Cuaderno.En.FILO)
	hud.avisar("Neutralizado en silencio", Colores.VERDE, 3.0)


## Lo que se puede tocar con las manos ocupadas en alguien.
const CON_ALGUIEN: Array[StringName] = [&"menu", &"menu_2", &"seguir", &"config", &"dejar", &"a_la_base", &"guardar_y_salir", &"reiniciar"]


func empunar(cual: StringName) -> void:
	if cual == arma:
		return
	if jugador.vista == Jugador.Vista.MIRA:
		_cambiar_vista(Jugador.Vista.VALLE)      # la mira es de la que sueltas
	if arma != &"manos":
		_ultima = arma
	arma = cual
	inventario.en_uso = cual
	recargando = 0.0
	rapida = false
	_balas_que_quiero = &""
	jugador.apuntando = false
	limpiando_cerrojo = -1.0
	_entra = null
	_cambio = 0.45
	_al_soltar_tira = false
	if not cual in [&"pistola", &"manos"]:
		_larga = cual
	jugador.empunar(cual)
	_poner_la_mira()
	sonar(&"recarga_corta", -10.0, 0.9)


## Cuánto se puede desviar el tiro, en radianes: menos apuntando, quieto y agachado.
func abertura() -> float:
	var quieto := Vector2(jugador.velocity.x, jugador.velocity.z).length() < 0.6
	var mira: StringName = &"" if inventario.cargado(arma) == null else inventario.cargado(arma).mira
	# Un rifle de precisión con miras de hierro o punto rojo, bien apuntado, sigue siendo preciso
	if de_mira() and jugador.apuntando and mira != &"":
		return Miras.CON_RIFLE * ([1.6, 1.0, 0.6][jugador.postura] as float) * (1.0 if quieto else 3.0) * (1.0 + vida.brazos_mal()) * (0.5 if cobijo.apoyado else 1.0)
	return (datos_arma().get("abre", 0.030) as float) * (Miras.CIERRA.get(mira, 1.0) as float if apunta_ya() or jugador.con_corporal() else 1.0) * (0.8 if campana.personaje == &"francotirador" else 1.0) * (0.30 if apunta_ya() or jugador.con_corporal() else 1.0) * (1.0 if quieto or jugador.con_corporal() else 1.9) * ([1.0, 0.75, 0.6][jugador.postura] as float) * (1.0 + vida.brazos_mal()) * (0.5 if cobijo.apoyado else 1.0) * (0.60 if laser_puesto and laser_se_ve() else 1.0)


## La boca del arma dibujada. Con la punta metida en una pared, el tiro sale de este lado.
func _boca_libre() -> Vector3:
	var boca := jugador.en_mano.boca()
	var ojo := jugador.ojos()
	return boca if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, boca + ojo.direction_to(boca) * 0.06, 1)).is_empty() else ojo


## Desde un punto, hacia lo que hay bajo la cruz.
func _hacia_la_cruz(desde: Vector3) -> Vector3:
	var camara := jugador.camara_activa()
	var hacia := -camara.global_basis.z
	var inicio := camara.global_position + hacia * maxf(0.0, (jugador.ojos() - camara.global_position).dot(hacia))
	var visto := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(inicio, inicio + hacia * 600.0, 1 | Guardia.CAPA))
	return desde.direction_to(visto.position if not visto.is_empty() else inicio + hacia * 600.0)


func _fogonazo(rumbo: Vector3) -> void:
	var de := jugador.en_mano.boca() if jugador.en_primera() else jugador.boca()
	_bola(de + rumbo * 0.05, 0.10 if not jugador.en_primera() else 0.055, Color(1.0, 0.86, 0.5, 0.9), 0.07, 0.0)


## Pistola y fusil: el tiro sale hacia el centro de la pantalla y llega al instante, solo de cerca.
const APOYADA := 0.22              ## lo que queda del salto de una ametralladora sobre su bípode
const SILENCIOSA := 0.2            ## hasta aquí, un arma de apoyo cuenta como silenciada

func disparar_apoyo(con_toque: bool) -> void:
	if nado.bajo_el_agua() or sigilo.activo() or inventario.cargado(arma) == null or (not de_mira() and _bajar_visor()):
		return
	if con_toque and recargando > 0.0 and inventario.cargado(arma).balas > 0 and not de_mira():
		cancelar_recarga()
	if de_mira() or recarga > 0.0 or recargando > 0.0 or _cambio > 0.0 or jugador.vista == Jugador.Vista.TELEMETRO or limpiando() or _soltar_lo_de_las_manos():
		return
	var datos: Dictionary = datos_arma()
	var puesta := inventario.cargado(arma)
	if puesta.balas == 0:
		if con_toque:
			sonar(&"vacio", -6.0, 1.2)
			hud.avisar("Sin balas: toca RECARGAR o la tarjeta del arma")
		return
	_aturdido = 2.4 * (1.0 - aisla())
	var tipo: StringName = puesta.tiros.pop_back()
	disparos += 1
	_ciclo = datos.cada
	puesta.canon = maxf(0.0, puesta.canon - 0.35 * _con_armero())
	puesta.cerrojo = maxf(0.0, puesta.cerrojo - (0.35 if clima.lluvia != Clima.Lluvia.NADA else 0.22) * _con_armero())
	if puesta.canon < 30.0 and randf() < 0.06:
		_ciclo += 1.5
		hud.avisar("Se trabó: está sucia, límpiala en la base", Hud.AMBAR, 2.5)
	elif _se_traba_por_arena():
		_ciclo += 1.2
	_expulsar(tipo)
	exposicion.disparaste()
	recarga = _ciclo
	jugador.encarado = 1.6
	acustica.tiro(datos.sonido, -2.0, 1.0)
	sonar(datos.sonido, -2.0, randf_range(0.96, 1.04))
	if datos.has("despues"):
		get_tree().create_timer(0.35).timeout.connect(func() -> void: sonar(datos.despues, -6.0))
	# Primero, qué hay bajo la cruz; luego, el tiro desde el arma hacia ese punto
	var espacio := get_world_3d().direct_space_state
	var ojo := jugador.camara_activa().global_position
	var hacia := -jugador.camara_activa().global_basis.z
	var desde := ojo + hacia * maxf(0.0, (jugador.ojos() - ojo).dot(hacia))
	var visto := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + hacia * 600.0, 1 | Guardia.CAPA))
	var meta: Vector3 = visto.position if not visto.is_empty() else desde + hacia * 600.0
	var boca := jugador.boca()
	if jugador.con_corporal():
		# Sin cruz: sale de la boca del arma y sigue su eje
		boca = _boca_libre()
		meta = boca + jugador.rumbo_del_arma() * 600.0
		visto = espacio.intersect_ray(PhysicsRayQueryParameters3D.create(boca, meta, 1 | Guardia.CAPA))
		meta = visto.position if not visto.is_empty() else meta
	# Pegado a una pared, la punta del arma queda del otro lado: el tiro sale de este
	if not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(jugador.ojos(), boca + jugador.ojos().direction_to(boca) * 0.06, 1)).is_empty():
		boca = jugador.ojos()
	var rumbo := boca.direction_to(meta)
	_fogonazo(rumbo)
	jugador.en_mano.patear(clampf((datos.salto as float) * 26.0, 0.25, 1.0))
	var salta := (datos.salto as float) * (APOYADA if cobijo.apoyado else [1.0, 0.7, 0.5][jugador.postura] as float)
	jugador.golpe_retroceso = minf(0.08, jugador.golpe_retroceso + salta)
	if jugador.con_corporal():
		corporal.patear(salta)
	nado.disparaste((datos.fuerte as float) <= SILENCIOSA)
	patrullas.se_oyo_un_tiro(jugador.global_position, false, datos.fuerte, cobijo.tapa_fogonazo)
	if is_instance_valid(escuadra):
		escuadra.dispaste()
	if fauna != null:
		fauna.ruido_fuerte(jugador.global_position, 260.0 * (datos.fuerte as float), true)
	deslumbrar(0.40)
	# El cartucho de perdigón abre ocho tiros; la bala única pega como una sola y llega más lejos
	var perdigones := 8 if tipo == &"perdigon" else 1
	var unica := tipo == &"posta"
	var alcance: float = 90.0 if unica else datos.alcance
	var golpes := {}              # guardia -> [cuántos, dónde, metros]
	var cruzo := 0
	var suelo: Array = []
	for i in perdigones:
		var abre := (abertura() + (0.030 if perdigones > 1 else 0.0)) * sqrt(randf())
		var va := rumbo.rotated(rumbo.cross(Vector3.UP).normalized(), abre).rotated(rumbo, randf() * TAU)
		var tiro := Muralla.seguir(espacio, boca, va, alcance, tipo, 1 | Guardia.CAPA)
		var golpe: Dictionary = tiro.golpe
		cruzo = maxi(cruzo, tiro.cruzo)
		if golpe.is_empty():
			continue
		golpe.muro = tiro.muro
		if golpe.collider.has_meta(&"guardia"):
			var g := golpe.collider.get_meta(&"guardia") as Guardia
			var suyo: Array = golpes.get(g, [0.0, &"torso" if perdigones > 1 else g.zona_de(golpe.position, va), 0])
			golpes[g] = [suyo[0] + tiro.parte, suyo[1], roundi(golpe.position.distance_to(boca))]
		else:
			suelo.append(golpe)
	for g: Guardia in golpes:
		_golpear_guardia(g, (0.9 if unica else datos.fuerza as float) * golpes[g][0], golpes[g][1], golpes[g][2], Objeto.BALAS[tipo].get("perfora", false))
	if not golpes.is_empty():
		return
	if suelo.is_empty():
		if not visto.is_empty() and visto.collider.has_meta(&"guardia") and meta.distance_to(boca) > alcance:
			hud.avisar("Muy lejos: llega a %d m" % roundi(alcance), Hud.AMBAR, 2.0)
		return
	if suelo[0].collider.has_meta(&"blanco"):
		_chispas(suelo[0].position, 20)
		(suelo[0].collider.get_meta(&"blanco") as Blanco).golpear()
		impactos += 1
		placas_caidas += 1
		sonar(&"acero", -4.0)
		return
	if suelo[0].collider.has_meta(&"vigia"):
		_derribar(suelo[0].collider.get_meta(&"vigia"), suelo[0].position, roundi((suelo[0].position as Vector3).distance_to(boca)))
		return
	if suelo[0].collider.has_meta(&"explosivo"):
		explotar(suelo[0].collider)
		return
	if suelo[0].muro != &"" and (suelo[0].position as Vector3).distance_to(boca) < Cobijo.CORTO and meta.distance_to(boca) > Cobijo.CORTO + 1.0:
		hud.avisar("Cañón bloqueado: la bala pegó en el muro", Hud.AMBAR, 2.0)
	patrullas.pego_una_bala(suelo[0].position, boca)
	if suelo[0].collider.has_meta(&"camioneta"):
		_golpear_camioneta(suelo[0].collider.get_meta(&"camioneta"), suelo[0].position, (datos.fuerza as float) * 0.25, roundi(suelo[0].position.distance_to(boca)))
		return
	for golpe: Dictionary in suelo.slice(0, 3):
		if golpe.muro != &"":
			continue                       # la pared ya soltó su polvo
		var agua := mundo.nivel_del_agua(golpe.position.x, golpe.position.z)
		if golpe.position.y < agua - 0.05:
			Nado.salpicar(self, boca, golpe.position, agua)
			continue
		if mundo.es_roca(golpe.position, golpe.normal, golpe.collider):
			_destello_en_roca(golpe.position, golpe.normal, roundi((golpe.position as Vector3).distance_to(boca)))
			return
		_polvo(golpe.position + (golpe.normal as Vector3) * 0.1, 40)


## Cada baja tuya queda en el cuaderno. En la práctica no hay bajas que anotar.
func _a_mi_cuaderno(metros: int, con: StringName, donde: Cuaderno.En) -> void:
	if en_encargo():
		Cuaderno.baja(campana, metros, con, Operaciones.mapa(campana.operacion), donde)


## Al motor la detiene: una bala perforante o dos comunes. En lo demás solo hace ruido.
func _golpear_camioneta(c: Camioneta, punto: Vector3, fuerza: float, metros: int) -> void:
	impactos += 1
	_chispas(punto, metros)
	get_tree().create_timer(metros / SONIDO).timeout.connect(func() -> void: sonar(&"acero", -6.0 - metros / 250.0, 0.6))
	var andaba := c.motor > 0.0
	var al_motor := c.al_motor(punto)
	if c.recibir_bala(punto, fuerza):
		hud.avisar("Motor roto a %s m: %s no sigue" % [Hud.miles(metros), c.como_se_llama()], Colores.VERDE, 5.0)
	elif andaba:
		hud.avisar("Le diste al motor: falta otro tiro" if al_motor else ("Le diste a %s: el motor está %s" % [c.como_se_llama(), "abajo, al medio" if c.clase == &"moto" else "adelante"]), Hud.AMBAR, 4.0)


func _derribar(v: Vigia, punto: Vector3, metros: int) -> void:
	impactos += 1
	_chispas(punto, metros)
	v.dar()
	hud.dio(Hud.Dio.CAYO)
	hud.avisar("Dron derribado a %s m" % Hud.miles(metros), Colores.VERDE, 4.0)
	get_tree().create_timer(metros / SONIDO).timeout.connect(func() -> void: sonar(&"acero", -8.0 - metros / 200.0, 1.5))


func _golpear_guardia(g: Guardia, fuerza: float, zona: StringName, metros: int, perfora: bool) -> void:
	impactos += 1
	if g is Vecino:
		encargo.call(&"dieron", g, zona, fuerza * 100.0, metros, false, perfora)
		return
	var r := g.recibir_bala(zona, fuerza * 100.0, false, perfora)
	if r.cayo:
		_a_mi_cuaderno(metros, inventario.cargado(arma).id if inventario.cargado(arma) != null else &"", Cuaderno.En.CABEZA if g.a_la_cabeza else Cuaderno.En.CUERPO)
		hud.dio(Hud.Dio.CAYO)
		hud.avisar("Talibán abatido a %d m" % metros, Colores.VERDE, 3.0)
		return
	_quedo_en_pie(g, r, metros)
	g.alertar(jugador.global_position, true)


## Le diste y sigue en pie: dónde le pegó, o que lo paró su placa.
func _quedo_en_pie(g: Guardia, r: Dictionary, metros: int, por := "") -> void:
	hud.dio(Hud.Dio.PLACA if r.placa else Hud.Dio.HERIDO)
	sonar(&"roce" if r.placa else &"golpe", -10.0)
	var dice := "Su placa paró la bala, a %s m" if r.placa else "Herido %s%s, a %%s m" % [Guardia.DONDE[r.zona], por]
	hud.avisar(dice % Hud.miles(metros), Hud.AMBAR, 1.8)
	if not r.placa and g.global_position.distance_to(jugador.global_position) < 160.0:
		voces.grito(g)


## Hacia dónde sale la bala: la línea de la mira, más la elevación y la deriva.
func _elevado() -> float:
	return Balistica.angulo_cero() + (torreta * Balistica.MIL if jugador.con_lente() else 0.0)


## Por dónde saldría la bala si tiras ahora.
func hacia_el_tiro() -> Vector3:
	return _salida(_elevado()) if jugador.con_lente() else jugador.direccion()


func _salida(elevar: float) -> Vector3:
	return Basis.from_euler(Vector3(jugador.cabeceo + elevar, jugador.guinada - deriva * Balistica.MIL, 0)) * Vector3.FORWARD


## Lo que diría un observador: por dónde pasa la bala respecto al blanco que se apuntaba.
func _resultado_previsto(elevar: float) -> String:
	var linea := _salida(0.0)
	var elegido: Node3D = null
	var menor := 0.012
	var posibles: Array = blancos + patrullas.guardias
	for b: Variant in posibles:
		var angulo: float = linea.angle_to(b.centro() - jugador.ojos())
		if b.en_pie and angulo < menor:
			menor = angulo
			elegido = b
	if elegido == null:
		return ""
	var d: Vector3 = elegido.call(&"centro") - jugador.ojos()
	var plano := Vector2(d.x, d.z)
	var vista := Vector2(linea.x, linea.z).normalized()
	var horizontal := plano.dot(vista)
	var a_la_derecha := -(vista.x * plano.y - vista.y * plano.x)
	var llegada := Balistica.altura_en(horizontal, jugador.cabeceo + elevar)
	if llegada.x == -INF:
		return "La bala no llegó"
	var alto := llegada.x - d.y
	if absf(alto) >= absf(a_la_derecha) * 0.5:
		var mils := absf(alto) / d.length() / Balistica.MIL
		return "%s m %s: %s %s" % [Hud.decimal(absf(alto)), "alto" if alto > 0 else "bajo", "baja" if alto > 0 else "sube", Hud.decimal(mils)]
	return "%s m a la %s" % [Hud.decimal(absf(a_la_derecha)), "derecha" if a_la_derecha > 0 else "izquierda"]


func _al_chocar(bala: Bala, punto: Vector3, normal: Vector3, contra: Object, previsto: String) -> void:
	var metros := roundi(punto.distance_to(bala.origen))
	if contra.has_meta(&"blanco"):
		_chispas(punto, metros)
		(contra.get_meta(&"blanco") as Blanco).golpear()
		aciertos += 1
		impactos += 1
		placas_caidas += 1
		mejor_tiro = maxi(mejor_tiro, metros)
		var marca := metros > hud.record
		if marca:
			hud.record = metros
		var guardar := ConfigFile.new()
		guardar.set_value("record", "metros", hud.record)
		guardar.set_value("record", "aciertos", aciertos)
		guardar.save(ARCHIVO)
		hud.avisar("¡Impacto!  %s m en %s s%s" % [Hud.miles(metros), Hud.decimal(bala.tiempo), "  ·  nuevo récord" if marca else ""], Colores.VERDE, 5.0)
		get_tree().create_timer(metros / SONIDO).timeout.connect(
			func() -> void: sonar(&"acero", -2.0 - metros / 250.0))
		return
	if contra.has_meta(&"guardia"):
		var g := contra.get_meta(&"guardia") as Guardia
		impactos += 1
		# Entera, del torso hacia arriba tumba de un tiro. Si antes cruzó una pared, llega con menos
		var entera := bala.cruzo == 0 or bala.parte > 0.75
		if g is Vecino:
			encargo.call(&"dieron", g, g.zona_de(punto, punto - bala.origen), 62.0, metros, entera, Objeto.BALAS[bala.tipo].get("perfora", false))
			mejor_tiro = maxi(mejor_tiro, metros)
			if not g.en_pie and (g as Vecino).papel == &"buscado":
				_a_mi_cuaderno(metros, bala.arma, Cuaderno.En.CABEZA if g.a_la_cabeza else Cuaderno.En.CUERPO)
			return
		if g is Rival:
			(encargo as Duelo).dieron(g as Rival, g.zona_de(punto, punto - bala.origen), metros, entera, Objeto.BALAS[bala.tipo].get("perfora", false))
			mejor_tiro = maxi(mejor_tiro, metros)
			if not g.en_pie:
				_a_mi_cuaderno(metros, bala.arma, Cuaderno.En.CABEZA if g.a_la_cabeza else Cuaderno.En.CUERPO)
			return
		var r := g.recibir_bala(g.zona_de(punto, punto - bala.origen), 62.0 * (1.0 if bala.cruzo == 0 else bala.parte * 1.5), entera, Objeto.BALAS[bala.tipo].get("perfora", false))
		if not r.cayo:
			_quedo_en_pie(g, r, metros, "" if bala.cruzo == 0 else " a través de la pared")
			g.alertar(bala.origen, true)
			return
		hud.dio(Hud.Dio.CAYO)
		mejor_tiro = maxi(mejor_tiro, metros)
		_a_mi_cuaderno(metros, bala.arma, Cuaderno.En.CABEZA if g.a_la_cabeza else Cuaderno.En.CUERPO)
		if g == patrullas.jefe:
			metros_al_jefe = metros
		hud.avisar("%s a %s m%s" % ["Objetivo abatido" if g == patrullas.jefe else "Talibán abatido", Hud.miles(metros), " en %s s" % Hud.decimal(bala.tiempo) if bala.cruzo == 0 else ", a través de la pared"], Colores.VERDE, 5.0 if g == patrullas.jefe else 4.0)
		if patrullas.en_pie() == 0:
			get_tree().create_timer(4.5).timeout.connect(func() -> void: hud.avisar("Valle despejado: no quedan talibanes", Colores.VERDE, 5.0))
		return
	if contra.has_meta(&"vigia"):
		_derribar(contra.get_meta(&"vigia"), punto, metros)
		return
	if contra.has_meta(&"explosivo"):
		hud.avisar("Le diste al gas a %s m" % Hud.miles(metros), Colores.VERDE, 4.0)
		explotar(contra)
		return
	patrullas.pego_una_bala(punto, bala.origen)
	if encargo != null:
		encargo.pego_cerca(punto)
	if contra.has_meta(&"camioneta"):
		_golpear_camioneta(contra.get_meta(&"camioneta"), punto, 1.0 if Objeto.BALAS[bala.tipo].get("perfora", false) or datos_arma().get("fuerte", 1.0) > 1.5 else 0.5, metros)
		return
	if bala.muro != &"":
		hud.avisar(previsto if previsto != "" else "%s paró la bala a %s m" % [Escuadra._mayuscula(Muralla.TIPOS[bala.muro].nombre), Hud.miles(metros)] if bala.muro != &"saco" else "Dio en los sacos a %s m" % Hud.miles(metros))
		get_tree().create_timer(metros / SONIDO).timeout.connect(func() -> void: sonar(&"polvo", -8.0 - metros / 150.0, 0.8))
		return
	var agua := mundo.nivel_del_agua(punto.x, punto.z)
	if punto.y < agua - 0.05:
		Nado.salpicar(self, bala.origen, punto, agua)
		hud.avisar(previsto if previsto != "" else "Dio en el agua a %s m" % Hud.miles(metros))
		get_tree().create_timer(metros / SONIDO).timeout.connect(func() -> void: sonar(&"zambullida", -14.0 - metros / 60.0, 1.5))
		return
	var en_roca := mundo.es_roca(punto, normal, contra)
	hud.avisar(previsto if previsto != "" else "Dio en %s a %s m" % ["la roca" if en_roca else "el suelo", Hud.miles(metros)])
	if en_roca:
		_destello_en_roca(punto, normal, metros)
		return
	_polvo(punto + normal * 0.2, metros)
	get_tree().create_timer(metros / SONIDO).timeout.connect(
		func() -> void: sonar(&"polvo", -8.0 - metros / 150.0))


## Un tiro de un guardia que ya llegó. Sigue su línea de verdad: si hay una pared en medio la para, o la cruza con menos fuerza y deja
## su hueco. Con `dano` 0 iba desviado y pega donde toque. `hacia`: a dónde apuntó, si no fue a ti.
func recibir_tiro(g: Guardia, dano: float, hacia := Vector3.INF) -> void:
	if hud.hoja == &"abatido" or en_escena() or not is_instance_valid(g):
		return
	var de := g.global_position - jugador.global_position
	var sale := g.ojos() - Vector3(0, 0.12, 0)
	if nado.bajo_el_agua():
		# La bala se frena en el agua
		var donde := (jugador.global_position if hacia == Vector3.INF else hacia) + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
		Nado.salpicar(self, sale, donde, nado.nivel)
		return
	# Tira a lo que ve de ti: los ojos. Por eso agacharte detrás de un muro bajo te salva
	var yo := jugador.ojos() - Vector3(0, 0.10, 0)
	var blanco := yo if hacia == Vector3.INF else hacia
	var lejos := sale.distance_to(blanco)
	if dano <= 0.0:
		var abre := g.desvio(lejos)
		var lado := (blanco - sale).normalized().cross(Vector3.UP).normalized()
		blanco += lado * abre.x + Vector3(0, abre.y, 0)
	var va := sale.direction_to(blanco)
	var tiro := Muralla.seguir(get_world_3d().direct_space_state, sale, va, lejos + 0.05 if dano > 0.0 else lejos + 90.0, g.bala(), 1)
	if dano <= 0.0:
		# Tirando a bulto también puede darte, si la bala pasa justo por donde estás
		var fin: Vector3 = tiro.golpe.position if not tiro.golpe.is_empty() else tiro.fin
		var cerca := Geometry3D.get_closest_point_to_segment(yo - Vector3(0, 0.25, 0), sale, fin).distance_to(yo - Vector3(0, 0.25, 0))
		if cerca < 7.0:
			sonar(&"roce", -8.0 - cerca, randf_range(0.9, 1.15))
		if hacia != Vector3.INF and cerca < 0.42:
			dano = randf_range(10.0, 17.0) * (Dificultad.de("dano") as float)
		else:
			if not tiro.golpe.is_empty() and tiro.muro == &"" and (fin.distance_to(jugador.global_position) < 90.0):
				if mundo.es_roca(fin, tiro.golpe.normal, tiro.golpe.collider):
					_destello_en_roca(fin, tiro.golpe.normal, roundi(fin.distance_to(jugador.global_position)))
				else:
					_polvo(fin + Vector3(0, 0.1, 0), 40)
			return
	elif not tiro.golpe.is_empty():
		# La paró lo que tienes delante
		sonar(&"roce", -7.0, randf_range(0.8, 1.0))
		return
	if jugador.a_bordo != null and volante.la_paro():
		return
	dano *= tiro.parte
	if por_el_dron():
		el_dron().mirar(false)
		hud.avisar("Te dieron: soltaste la cámara del dron", Hud.LED, 3.0)
	sonar(&"golpe", -3.0)
	hud.recibir_golpe(de)
	sigilo.cancelar()
	arrastre.soltar(false)
	revisando = null
	if pantalla_mochila.visible and en_vivo:
		pantalla_mochila.cerrar()
	var plano := Vector2(de.x, de.z).normalized()
	var zona := Supervivencia.zona_al_azar()
	# En un brazo o una pierna duele menos que en el cuerpo
	if not zona in [&"torax", &"estomago", &"cabeza"]:
		dano *= 0.55
	var paro := inventario.parar_golpe(dano, plano.dot(Vector2(-sin(jugador.guinada), -cos(jugador.guinada))), zona, plano.dot(Vector2(cos(jugador.guinada), -sin(jugador.guinada))))
	dano = paro[0]
	hud.avisar(paro[1], Hud.LETRA if dano < 6.0 else Hud.AMBAR, 3.0)
	hud.carrera = false
	_perder_lo_roto()
	var sangraba := vida.sangra.size()
	var cayo := vida.herir(dano, zona)
	if not cayo and dano >= 6.0 and is_instance_valid(escuadra) and randf() < 0.45:
		escuadra.decir(escuadra._quien_habla(), Frases.TE_DIERON.pick_random(), true)
	if cayo:
		_caer()
	elif vida.sangra.size() > sangraba or vida.sangra.get(zona, 0) == Supervivencia.Sangra.GRAVE:
		var grave: bool = vida.sangra.get(zona, 0) == Supervivencia.Sangra.GRAVE
		hud.avisar("%s: %s" % [Supervivencia.ZONAS[zona][0], "hemorragia grave, usa TORNIQUETE" if grave else "sangra, usa una VENDA"], Hud.LED if grave else Hud.AMBAR, 5.0)


## Casco, chaleco o placa que se rompe desaparece de todos lados. Lo que no quepa queda en el suelo, a tus pies.
func _dejar_en_el_suelo(o: Objeto) -> void:
	var b := inventario.soltar(o, jugador.global_position)
	mostrar_bulto(b)


func _perder_lo_roto() -> void:
	var caido: Array[Objeto] = []
	var avisos := inventario.quitar_rotas(caido)
	if avisos.is_empty():
		return
	for o in caido:
		_dejar_en_el_suelo(o)
	if nocturna and fuente_nocturna() == null:
		nocturna = false
		poner_hora(campana.hora())
	vestir()
	sonar(&"roce", -2.0, 0.6)
	hud.avisar(avisos[-1], Hud.LED, 6.0)


func _al_derribar(_b: Blanco) -> void:
	if blancos.any(func(b: Blanco) -> bool: return b.en_pie):
		return
	await get_tree().create_timer(6.0).timeout
	hud.avisar("Valle completo con %d disparos. Los blancos vuelven a subir." % disparos, Colores.VERDE, 6.0)
	disparos = 0
	reserva = RESERVA
	for b in blancos:
		b.levantar()


func _polvo(punto: Vector3, metros: int) -> void:
	var tam := 0.5 + metros * 0.0009
	for i in 5:
		var corrido := Vector3(randf_range(-0.6, 0.6), randf_range(0.1, 1.0), randf_range(-0.6, 0.6)) * tam
		_bola(punto + corrido, tam * randf_range(0.5, 0.9), Color(0.93, 0.84, 0.68, 0.75), 1.6, tam * 1.6)


var _destellos: Array[Destello] = []

## Bala contra roca: el chispazo al llegar y, cuando alcanza a oírse, su golpe, más bajo cuanto más lejos.
func _destello_en_roca(punto: Vector3, normal: Vector3, metros: int) -> void:
	var libre: Destello = null
	for d in _destellos:
		if not d.visible or (_destellos.size() >= Destello.TOPE and (libre == null or (libre.visible and d.va > libre.va))):
			libre = d
			if not d.visible:
				break
	if libre == null:
		libre = Destello.new()
		add_child(libre)
		_destellos.append(libre)
	libre.saltar(punto + normal * 0.15, 1.1 + metros * 0.0022)
	get_tree().create_timer(metros / SONIDO).timeout.connect(func() -> void: sonar(&"impacto_roca", volumen_de_roca(metros), randf_range(0.95, 1.05)))


static func volumen_de_roca(metros: float) -> float:
	return 1.0 - metros / 55.0 if metros < 550.0 else -9.0 - (metros - 550.0) / 95.0


func _chispas(punto: Vector3, metros: int) -> void:
	var tam := 0.15 + metros * 0.0003
	for i in 6:
		_bola(punto + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.3) * tam, tam * 0.5, Color(1.0, 0.82, 0.35, 0.95), 0.45, tam * 2.0)


static var _suave: StandardMaterial3D

## Mancha redonda de borde suave que siempre mira a la cámara: humo, polvo y fogonazos.
static func _humo_suave() -> StandardMaterial3D:
	if _suave == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.72), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_suave = StandardMaterial3D.new()
		_suave.albedo_texture = t
		_suave.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_suave.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_suave.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_suave.billboard_keep_scale = true
		_suave.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _suave


func _bola(punto: Vector3, radio: float, color: Color, dura: float, sube: float) -> void:
	var bola := MeshInstance3D.new()
	var malla := QuadMesh.new()
	malla.size = Vector2.ONE * 1.5
	bola.mesh = malla
	var material := _humo_suave().duplicate() as StandardMaterial3D
	material.albedo_color = color
	bola.material_override = material
	bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bola)
	bola.global_position = punto
	bola.scale = Vector3.ONE * radio
	var t := bola.create_tween().set_parallel()
	t.tween_property(bola, "scale", Vector3.ONE * radio * 2.6, dura).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	t.tween_property(bola, "position:y", punto.y + sube, dura)
	t.tween_property(material, "albedo_color:a", 0.0, dura)
	t.chain().tween_callback(bola.queue_free)


# --- Guía de los primeros tiros ---------------------------------------------

func _guia() -> String:
	if con_guardias and Operaciones.LISTA[campana.operacion].guardias:
		if is_instance_valid(recogida) and recogida.urgente and recogida.fase <= Recogida.Fase.POSADO:
			var de := Vector2(recogida.lugar.x - jugador.position.x, recogida.lugar.z - jugador.position.z).length()
			if recogida.fase == Recogida.Fase.POSADO:
				return "Sube al helicóptero: se va en %d s" % recogida.falta()
			return "Rescate en %d:%02d, en el humo verde a %d m" % [recogida.falta() / 60, recogida.falta() % 60, roundi(de)]
		var a := Operaciones.avance(campana.operacion, self)
		if encargo != null and encargo.sale_por_su_cuenta():
			return encargo.guia()
		if a[0] >= a[1] and a[1] > 0:
			if is_instance_valid(recogida) and recogida.fase == Recogida.Fase.VIENE:
				return "Aterriza en %d:%02d" % [recogida.falta() / 60, recogida.falta() % 60]
			if is_instance_valid(recogida) and recogida.fase == Recogida.Fase.POSADO:
				return "Sube al helicóptero: se va en %d s" % recogida.falta()
			return "Objetivo cumplido: llama con la RADIO" if en_salida() else "Objetivo cumplido: vuelve al %s" % Operaciones.salida(campana.operacion)
		if encargo != null and encargo.guia() != "":
			return encargo.guia()
		if de_noche():
			var hasta := Vector2(jugador.position.x, jugador.position.z).distance_to(Operaciones.PUNTO_DE_TIRO)
			return "Punto de tiro a %s m" % Hud.miles(roundi(hasta)) if hasta > 60.0 and falta_al_objetivo() > 2060.0 else "Busca la fogata al norte: el jefe lleva turbante blanco"
		if falta_al_objetivo() > Operaciones.cerca(campana.operacion) and a[0] == 0:
			return "%s al norte, a %s km" % ["El campamento está" if mundo.selva != null else "El puesto está" if mundo.nevado else ("La mochila está" if campana.operacion == &"recuperar" else "La aldea está"), Hud.decimal(falta_al_objetivo() / 1000.0)]
		return "%s: %d de %d %s" % [Operaciones.LISTA[campana.operacion].nombre, a[0], a[1], a[2]]
	if aciertos > 0:
		return ""
	if not jugador.con_lente():
		if blancos.any(func(b: Blanco) -> bool: return b.detectado and b.en_pie):
			return "Pon una marca roja en el centro y mantén MIRA"
		return "Busca las placas con el TELÉMETRO"
	if jugador.vista == Jugador.Vista.TELEMETRO:
		if hud.blanco_medido > 0:
			return "Blanco marcado. Ahora toca MIRA"
		return "Lleva el centro a una placa y toca MEDIR"
	if hud.distancia <= 0.0:
		return "1. Mide la placa: toca TELÉMETRO y luego MEDIR"
	if absf(torreta - hud.correccion_ideal) > 0.35:
		return "2. Para %s m, pon la elevación en %s" % [Hud.miles(roundi(hud.distancia)), Hud.decimal(hud.correccion_ideal)]
	return "3. Cruz sobre la placa y FUEGO"
