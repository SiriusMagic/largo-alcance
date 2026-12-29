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
static var fps := 60              ## 30 calienta menos el teléfono
static var escala := 1.0          ## resolución del valle; los textos siguen nítidos
static var _ajustado := false
static var foto := ""             ## cómo estaba todo al salir, para REINTENTAR

var clima := Clima.new()
var vida := Supervivencia.new()
var inventario := Inventario.new()
var con_sonido := true
var patrullas := Patrullas.new()
var base: PantallaBase
var campamento: Campamento
var placas_caidas := 0          ## en esta salida
var descubierto := false
var metros_al_jefe := 0          ## a cuántos metros cayó el objetivo
var insercion: Insercion
var escuadra: Escuadra           ## los que van contigo; nada en la práctica
var nocturna := false            ## con las gafas nocturnas puestas
var senal := 100.0               ## de la radio, de 0 a 100: el terreno la tapa
var reportados := 0              ## abatidos que ya confirmó Charlie Bravo
var _proxima_ubicacion := 0.0    ## segundos hasta poder pedir coordenadas otra vez
var _reloj_senal := 0.0
var _destello := 0.0
var recogida: Recogida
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
var foco := 400.0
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
var _mirando_a := 1000.0        ## metros hasta lo que está bajo la cruz
var _turno := 0
var _voces := {}


func _ready() -> void:
	_leer_ajustes()
	if campana == null:
		campana = Campana.cargar()
	inventario = campana.inventario
	inventario.bultos.clear()
	inventario.ropa = campana.vestuario
	vida = campana.vida
	clima.lluvia = Clima.Lluvia.LIGERA if campana.lluvia else Clima.Lluvia.NADA
	clima.grados = campana.grados
	for nodo in $Blancos.get_children():
		var b := nodo as Blanco
		b.position.y = mundo.altura(b.position.x, b.position.z)
		blancos.append(b)
		b.derribado.connect(_al_derribar)
	jugador.suelo = mundo.altura
	jugador.mundo = mundo
	jugador.poner_ambiente(($Ambiente as WorldEnvironment).environment)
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
	mundo.construir(jugador.position, lugares)
	_cielo()
	if de_noche():
		var a := Operaciones.ATERRIZAJE
		jugador.position = Vector3(a.x + 3.2, mundo.altura(a.x + 3.2, a.y - 1.0) + 0.1, a.y - 1.0)
		jugador.guinada = 0.0
		_fogata = mundo.fogata(Operaciones.JEFE + Vector2(-2.4, -2.6))
	# Las placas son solo del campo de tiro: en los encargos hay talibanes de verdad
	if en_encargo():
		for b in blancos:
			b.queue_free()
		blancos.clear()
	hud.jugador = jugador
	hud.patrullas = patrullas
	hud.con_guardias = con_guardias
	patrullas.principal = self
	add_child(patrullas)
	if con_guardias and not en_base:
		patrullas.desplegar(self)
	if en_encargo() and not campana.escuadra.is_empty():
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
	pantalla_mochila.juego = self
	pantalla_mochila._fotos.retratar()
	pantalla_mochila.cerrada.connect(func() -> void: get_tree().paused = false)
	var sitio := Vector3(8.0, 0, 1070.0) if campana.operacion != &"recuperar" or en_base else Vector3(-118.0, 0, 262.0)
	sitio.y = mundo.altura(sitio.x, sitio.z)
	mostrar_bulto(inventario.dejar_mochila(sitio, campana.operacion == &"recuperar"))
	if campana.alijo and not en_base:
		campana.alijo = false
		var alijo := Vector3(Mundo.camino(700.0) - 14.0, 0, 700.0)
		alijo.y = mundo.altura(alijo.x, alijo.z)
		mostrar_bulto(inventario.dejar_alijo(alijo))
	hud.boton.connect(_al_tocar)
	hud.rueda.connect(_al_girar)
	for d in range(100, 2601, 100):
		hud.caidas.append(Balistica.correccion(d))
	var vidrio := ShaderMaterial.new()
	vidrio.shader = preload("res://juego/desenfoque.gdshader")
	desenfoque.material = vidrio
	var tubo := ShaderMaterial.new()
	tubo.shader = preload("res://juego/nocturna.gdshader")
	gafas.material = tubo
	jugador.piso.connect(func() -> void: sonar(&"paso", lerpf(-26.0, -11.0, clampf(vida.ruido * 1.4, 0.0, 1.0)), randf_range(0.9, 1.1)))
	jugador.cayo.connect(vida.caida)
	for nombre: String in ["disparo", "cerrojo", "clic", "laser", "acero", "polvo", "paso", "ambiente", "recarga", "vacio", "lluvia", "alerta", "roce", "golpe",
			"tiro_308", "tiro_300", "tiro_50", "tiro_fusil", "tiro_762", "tiro_subfusil", "tiro_escopeta", "tiro_pistola", "tiro_45", "tiro_sil", "corredera", "cartucho", "recarga_corta", "tajo", "agua", "helicoptero", "estatica"]:
		var voz := AudioStreamPlayer.new()
		voz.stream = load("res://sonidos/%s.wav" % nombre)
		voz.max_polyphony = 3
		voz.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voz)
		_voces[StringName(nombre)] = voz
	(_voces[&"ambiente"] as AudioStreamPlayer).finished.connect(func() -> void: sonar(&"ambiente", -20.0))
	sonar(&"ambiente", -20.0)
	(_voces[&"lluvia"] as AudioStreamPlayer).finished.connect(func() -> void: poner_lluvia(clima.lluvia))
	poner_lluvia(clima.lluvia)
	var guardado := ConfigFile.new()
	if guardado.load(ARCHIVO) == OK:
		hud.record = guardado.get_value("record", "metros", 0)
		aciertos = guardado.get_value("record", "aciertos", 0)
	_rehacer_tarjeta()
	poner_hora(campana.hora())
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
	if de_noche():
		insercion = Insercion.new()
		insercion.juego = self
		insercion.lugar = Vector3(Operaciones.ATERRIZAJE.x, mundo.altura(Operaciones.ATERRIZAJE.x, Operaciones.ATERRIZAJE.y), Operaciones.ATERRIZAJE.y)
		add_child(insercion)


# --- La salida de noche --------------------------------------------------------

func de_noche() -> bool:
	return not en_base and con_guardias and campana.operacion == &"infiltrar"


## En una salida con talibanes, no en el campo de tiro.
func en_encargo() -> bool:
	return not en_base and con_guardias and campana.operacion != &"" and Operaciones.LISTA[campana.operacion].guardias


func falta_al_objetivo() -> float:
	return Vector2(jugador.position.x, jugador.position.z).distance_to(Operaciones.JEFE)


## Se puede adelantar el tiempo si vas de pie, lejos del punto de tiro y nadie sospecha ni anda cerca.
func puede_marchar() -> bool:
	if not de_noche() or jugador.con_lente() or insercion_activa() or falta_al_objetivo() < 2080.0:
		return false
	return patrullas.guardias.all(func(g: Guardia) -> bool: return not g.en_pie or (g.sospecha < 5.0 and g.global_position.distance_to(jugador.global_position) > 170.0))


## Mientras manda una cámara de escena: la llegada o la salida en helicóptero.
func en_escena() -> bool:
	return insercion_activa() or (is_instance_valid(recogida) and recogida.en_escena())


## Qué toca para salir: nada, llamarlo o subir.
func paso_de_salida() -> StringName:
	if campana.operacion == &"" or not con_guardias or en_escena() or not Operaciones.LISTA[campana.operacion].guardias or not Operaciones.cumplida(campana.operacion, self):
		return &""
	if is_instance_valid(recogida) and recogida.fase != Recogida.Fase.SE_VA:
		return &"abordar" if recogida.se_puede_subir() else &""
	return &"llamar" if en_salida() else &""


# --- Charlie Bravo ----------------------------------------------------------

const PAGA_REPORTE := 40        ## por cada abatido que confirma la base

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
	vida.pila_radio = maxf(0.0, vida.pila_radio - 2.7 * (2.0 - senal / 100.0) * cuanto)


func caidos() -> int:
	return patrullas.guardias.size() - patrullas.en_pie()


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
			s += 25.0
	# En el Mirador hay un repetidor: desde ahí siempre se puede pedir el helicóptero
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
	elif not Operaciones.cumplida(campana.operacion, self):
		charlie_bravo("El helicóptero sale cuando cumplas el objetivo")
	else:
		charlie_bravo("El helicóptero solo baja en el Mirador. Vuelve allí")


func llamar_helicoptero() -> void:
	if paso_de_salida() != &"llamar":
		return
	if is_instance_valid(recogida):
		recogida.queue_free()
	recogida = Recogida.new()
	recogida.juego = self
	add_child(recogida)
	hud.avisar("Piloto: recibido, dos minutos. Aguanta en el Mirador", Colores.VERDE, 5.0)


# --- Imagen y gafas nocturnas ---------------------------------------------------

const AJUSTES := "user://ajustes.cfg"
const ESCALAS: Array[float] = [1.0, 0.85, 0.75]

func _leer_ajustes() -> void:
	if not _ajustado:
		_ajustado = true
		var c := ConfigFile.new()
		if c.load(AJUSTES) == OK:
			fps = c.get_value("video", "fps", 60)
			escala = c.get_value("video", "escala", 1.0)
	_aplicar_ajustes()


func _aplicar_ajustes() -> void:
	Engine.max_fps = 30 if fps == 30 else 0
	get_viewport().scaling_3d_scale = escala


func cambiar_ajuste(cual: StringName) -> void:
	if cual == &"fps":
		fps = 30 if fps == 60 else 60
	else:
		escala = ESCALAS[(ESCALAS.find(escala) + 1) % ESCALAS.size()]
	_aplicar_ajustes()
	var c := ConfigFile.new()
	c.set_value("video", "fps", fps)
	c.set_value("video", "escala", escala)
	c.save(AJUSTES)


func alternar_nocturna() -> void:
	var puestas := Inventario.en_ranura(inventario.nocturnas)
	if nocturna:
		nocturna = false
	elif puestas == &"":
		hud.avisar("No llevas gafas nocturnas: ponlas en la base", Hud.AMBAR)
		return
	elif not Inventario.en_ranura(inventario.cabeza) in Inventario.CON_MONTURA:
		hud.avisar("Ese casco no tiene montura para las gafas", Hud.AMBAR)
		return
	elif vida.pila_gafas <= 0.0:
		hud.avisar("Gafas sin batería: usa Pilas AA de la MOCHILA", Hud.LED)
		return
	else:
		nocturna = true
		_destello = 0.5
		if not campana.es_noche():
			hud.avisar("Con luz de día las gafas se queman", Hud.AMBAR, 3.0)
	sonar(&"clic", -8.0, 0.7)
	poner_hora(campana.hora())


func deslumbrar(cuanto: float) -> void:
	if nocturna:
		_destello = minf(1.0, _destello + cuanto)


func _gafas(delta: float) -> void:
	gafas.visible = nocturna and not en_escena()
	$Pantalla/Copia.visible = gafas.visible
	if not nocturna:
		return
	var datos: Dictionary = Objeto.CATALOGO.get(Inventario.en_ranura(inventario.nocturnas), {})
	if datos.is_empty() or not Inventario.en_ranura(inventario.cabeza) in Inventario.CON_MONTURA:
		alternar_nocturna()
		return
	vida.pila_gafas = maxf(0.0, vida.pila_gafas - delta * 100.0 / (datos.dura as float))
	if vida.pila_gafas <= 0.0:
		alternar_nocturna()
		hud.avisar("Las gafas se quedaron sin batería: usa Pilas AA", Hud.LED)
		return
	# El fuego y los faros queman la imagen si los tienes de frente
	var fijo := 0.0 if campana.es_noche() else 0.93
	var ojo := jugador.camara_activa()
	var luces: Array[Vector3] = []
	if _fogata != null:
		luces.append(_fogata.global_position)
	if is_instance_valid(patrullas.camioneta) and patrullas.camioneta.marcha == Camioneta.Marcha.ANDA:
		luces.append(patrullas.camioneta.global_position + Vector3(0, 1.0, 0))
	for l in luces:
		var angulo := (-ojo.global_basis.z).angle_to(l - ojo.global_position)
		fijo = maxf(fijo, 0.75 * (1.0 - smoothstep(20.0, 260.0, l.distance_to(ojo.global_position) / jugador.zoom())) * (1.0 - smoothstep(0.05, 0.55, angulo)))
	_destello = maxf(fijo, move_toward(_destello, 0.0, delta * 1.3))
	var tubo := gafas.material as ShaderMaterial
	var f: Color = datos.fosforo
	tubo.set_shader_parameter("fosforo", Vector3(f.r, f.g, f.b))
	tubo.set_shader_parameter("ganancia", datos.ganancia)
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
			hud.avisar("Hay alguien cerca: el tiempo vuelve a su ritmo" if falta_al_objetivo() > 2080.0 else "Ya estás a 2 km: busca desde dónde verlo", Hud.AMBAR, 4.0)
			hud.carrera = false
		marcha = false
	Engine.time_scale = 4.0 if marcha else 1.0
	hud.marcha = marcha
	hud.objetivo = falta_al_objetivo() if de_noche() and patrullas.jefe != null and patrullas.jefe.en_pie else -1.0
	if _fogata != null:
		_fogata.light_energy = 9.0 + 1.2 * sin(clima.tiempo * 9.0) + 0.8 * sin(clima.tiempo * 23.0)


# --- Base y salidas ----------------------------------------------------------

## Todo lo que viste el operador, junto: ropa, casco, auricular y buff.
func traje() -> Dictionary:
	var t := campana.vestuario.puesto.duplicate()
	t[&"cabeza"] = Inventario.en_ranura(inventario.cabeza)
	t[&"oidos"] = Inventario.en_ranura(inventario.oidos)
	t[&"cara"] = Inventario.en_ranura(inventario.cara)
	t[&"rifle"] = inventario.puesto.id
	t[&"pistola"] = Inventario.en_ranura(inventario.pistolera)
	t[&"larga"] = Inventario.en_ranura(inventario.colgada)
	t[&"portaplacas"] = Inventario.en_ranura(inventario.torso)
	t[&"filo"] = Inventario.en_ranura(inventario.filo)
	t[&"gafas"] = &"arriba" if Inventario.en_ranura(inventario.nocturnas) != &"" else &""
	return t


## Cambia la figura del valle y lo que la ropa hace: cuánto te ven, el frío, el agua y el ruido.
func vestir() -> void:
	var ropa := campana.vestuario
	inventario.ajustar_chaleco()
	jugador.vestir(traje())
	if inventario.cargado(arma) == null:
		empunar(&"rifle")
	pantalla_mochila.poner_traje(traje())
	var noche := campana.es_noche()
	var se_ve := ropa.se_ve(&"noche" if noche else &"arido") * (0.55 if noche else 1.0)
	if not inventario.cara.objetos.is_empty():
		se_ve *= 0.96
	if Inventario.en_ranura(inventario.cabeza) == &"boonie":
		se_ve *= 0.94
	jugador.se_nota = se_ve / 0.96
	vida.ropa_frio = ropa.frio() * (1.0 if not inventario.cara.objetos.is_empty() else 1.06)
	vida.ropa_moja = ropa.moja()
	vida.ropa_ruido = ropa.ruido()


## Sale de la base al valle con el encargo elegido. Vuelve a cargar la escena para empezar limpio.
func desplegar() -> void:
	campana.pasar(20)
	# La infiltración sale siempre a las 23:00
	if Operaciones.LISTA[campana.operacion].has("noche"):
		campana.pasar(posmod(23 * 60 - campana.minutos, 24 * 60))
	campana.informe = {}
	campana.inventario.almacen = null
	con_guardias = Operaciones.LISTA[campana.operacion].guardias
	foto = campana.a_texto()
	campana.guardar()
	en_base = false
	_recargar_escena()


## `a_salvo`: subió al helicóptero, o era práctica. Si no, abandona y no cobra.
func volver_a_base(a_salvo: bool) -> void:
	var datos: Dictionary = Operaciones.LISTA[campana.operacion]
	var a := Operaciones.avance(campana.operacion, self)
	var cumplio := a_salvo and Operaciones.cumplida(campana.operacion, self)
	var pago := Operaciones.pago(campana.operacion, self) if a_salvo else 0
	campana.pasar(30 + int(clima.tiempo / 6.0))
	var por_reportes := reportados * PAGA_REPORTE if a_salvo and datos.guardias else 0
	campana.presupuesto += pago + por_reportes
	campana.informe = {"nombre": datos.nombre, "cumplida": cumplio, "salvo": a_salvo, "avance": "%d de %d %s" % a, "pago": pago, "disparos": disparos, "impactos": impactos,
		"descubierto": descubierto, "minutos": int(clima.tiempo / 60.0), "reportados": reportados, "por_reportes": por_reportes}
	vida.salud = maxf(vida.salud, 30.0)
	if cumplio and datos.guardias:
		for quien: StringName in [&"mando", &"intel", &"apoyo"]:
			campana.confianza[quien] = mini(5, campana.confianza.get(quien, 0) + 1)
	while inventario.gastar(&"radio"):
		pass
	campana.anotar("%s: %s" % [datos.nombre, "cumplida" if cumplio else ("de vuelta" if a_salvo else "abandonada")], pago + por_reportes)
	campana.guardar()
	foto = ""
	en_base = true
	_recargar_escena()


func reintentar() -> void:
	if foto != "":
		campana = Campana.de_texto(foto)
	con_guardias = hud.con_guardias
	_recargar_escena()


func _recargar_escena() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()


## Guarda al salir de la app, y el botón Atrás del teléfono hace lo mismo que el de la pantalla.
func _notification(que: int) -> void:
	if not is_node_ready():
		return
	if que == NOTIFICATION_APPLICATION_PAUSED and en_base:
		campana.guardar()
	elif que == NOTIFICATION_WM_GO_BACK_REQUEST:
		if en_base:
			if not base.atras():
				campana.guardar()
				get_tree().quit()
		elif pantalla_mochila.visible:
			pantalla_mochila._tocar(&"cerrar")
		elif hud.hoja == &"":
			_al_tocar(&"menu")
		elif hud.hoja == &"menu":
			_al_tocar(&"seguir")


func en_salida() -> bool:
	return Vector2(jugador.position.x - _inicio.x, jugador.position.z - _inicio.z).length() < Operaciones.RADIO_SALIDA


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
		e.ambient_light_energy = lerpf(a[1], b[1], t) * (2.1 if nocturna and campana.es_noche() else 1.0)
		e.ambient_light_color = mezcla.call(2)
		e.fog_light_color = mezcla.call(5)
	var cielo := ($Ambiente as WorldEnvironment).environment.sky.sky_material as ShaderMaterial
	cielo.set_shader_parameter("claro", mezcla.call(6))
	cielo.set_shader_parameter("oscuro", mezcla.call(7))
	cielo.set_shader_parameter("horizonte", mezcla.call(8))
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
	var voz: AudioStreamPlayer = _voces[&"lluvia"]
	if llueve:
		sonar(&"lluvia", -21.0)
	else:
		voz.stop()


func sonar(cual: StringName, volumen := 0.0, tono := 1.0) -> void:
	var voz: AudioStreamPlayer = _voces[cual]
	voz.volume_db = volumen
	voz.pitch_scale = tono
	voz.play()


func _physics_process(delta: float) -> void:
	_marchar(delta)
	if en_escena():
		hud.giro = Vector2.ZERO
		hud.palanca = Vector2.ZERO
	var teclas := Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
	clima.tiempo += delta
	mundo.mover_aire(clima.viento())
	lluvia.visible = clima.lluvia != Clima.Lluvia.NADA and not jugador.con_lente()
	if lluvia.visible:
		var gotas := lluvia.material as ShaderMaterial
		var de_lado := clima.viento().dot(Basis(Vector3.UP, jugador.guinada).x)
		gotas.set_shader_parameter("inclinar", -de_lado * 0.045)
		gotas.set_shader_parameter("aspecto", lluvia.size.x / maxf(lluvia.size.y, 1.0))
	var carga := inventario.carga()
	vida.aguantando = hud.tocando(&"aire") and vida.aire > 0.0
	vida.avanzar(Vector2(jugador.velocity.x, jugador.velocity.z).length(), jugador.postura, carga, jugador.subida(), ambiente(), delta)
	jugador.aguante = vida.velocidad(carga)
	jugador.girar(hud.giro)
	hud.giro = Vector2.ZERO
	jugador.mirar_libre(hud.giro_libre, hud.tocando(&"mirar"))
	hud.giro_libre = Vector2.ZERO
	# Carrera fija: sigue hacia adelante aunque se suelte el pulgar
	if hud.carrera and not _puede_correr(carga):
		hud.carrera = false
	var palanca := hud.palanca if hud.palanca != Vector2.ZERO else teclas
	if hud.carrera:
		palanca = Vector2(palanca.x * 0.6, -1.0)
	hud.moviendose = palanca != Vector2.ZERO
	jugador.mover(palanca, delta, hud.carrera)
	mundo.cesped.seguir(jugador.global_position)
	jugador.entre_matas = jugador.postura != Jugador.Postura.DE_PIE and mundo.hay_maleza(jugador.global_position)
	patrullas.avanzar(delta)
	if is_instance_valid(escuadra) and not en_escena():
		escuadra.avanzar(delta)
	_gafas(delta)
	_proxima_ubicacion = maxf(0.0, _proxima_ubicacion - delta)
	_reloj_senal -= delta
	if _reloj_senal <= 0.0:
		_reloj_senal = 0.4
		senal = medir_senal()
	vida.pila_radio = maxf(0.0, vida.pila_radio - delta * 0.012)
	hud.bulto_cerca = inventario.bulto_cerca(jugador.global_position) != null
	recarga = maxf(0.0, recarga - delta)
	_cambio = maxf(0.0, _cambio - delta)
	if inventario.cargado(arma) == null:
		empunar(&"rifle")
	if jugador.apuntando and hud.carrera:
		jugador.apuntando = false
	if arma != &"rifle" and datos_arma().seguido and hud.tocando(&"fuego"):
		disparar_apoyo(false)
	_mover_torretas(delta)
	_enfocar(delta)
	_recargar(delta)
	_buscar_blancos()
	hud.torreta = torreta
	hud.deriva = deriva
	hud.foco = foco
	hud.cargando = recarga / _ciclo
	hud.recargando = recargando / (_tarda * vida.torpeza())
	var puesta := inventario.cargado(arma)
	hud.arma = arma
	hud.cargador = puesta.balas
	hud.cargador_lleno = puesta.caben()
	hud.tiros = puesta.tiros
	hud.reserva = inventario.balas(arma)
	hud.apuntando = jugador.apuntando
	hud.agua_cerca = hay_agua_cerca()
	hud.filo_cerca = al_alcance_del_filo() != null
	hud.abertura = abertura() if arma != &"rifle" else 0.0
	hud.derribados = blancos.filter(func(b: Blanco) -> bool: return not b.en_pie).size()
	hud.guia = _guia()
	hud.salida = paso_de_salida()
	if en_escena() or jugador.con_lente():
		hud.canal = false
		hud.ordenes = false
	hud.curar = is_instance_valid(escuadra) and escuadra.puede_curarte()
	hud.herido_cerca = is_instance_valid(escuadra) and escuadra.a_tu_lado() != null
	hud.pasos_cerca = patrullas.pasos_cerca() if Inventario.en_ranura(inventario.oidos) != &"" else ([] as Array[Vector3])


func _puede_correr(carga: float) -> bool:
	if jugador.con_lente() or jugador.postura != Jugador.Postura.DE_PIE:
		return false
	if vida.puede_correr(carga):
		return true
	hud.avisar("Vas con sobrecarga: suelta peso" if carga > 1.0 else ("Con esa torcedura no puedes correr" if vida.torcedura >= 50.0 else "Sin aliento: descansa las piernas"))
	return false


## Lo que rodea al operador, para la temperatura y el ruido.
func ambiente() -> Dictionary:
	return {"lluvia": 1.0 if clima.lluvia != Clima.Lluvia.NADA else 0.0, "viento": clima.viento().length(), "grados": float(clima.grados), "cota": float(hud.cota())}


## Usa una cosa. Verdadero si se gastó; los avisos dicen qué pasó.
func usar(o: Objeto) -> bool:
	var fue: Array = purificar(o) if o.id == &"purificador" else vida.usar(o.id)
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
			usar(o)
			return
	hud.avisar("Ya no te queda. Toca ▲ para elegir otra cosa")


## Una mochila en el suelo que se ve en el valle.
func mostrar_bulto(b: Inventario.Bulto) -> void:
	if b.nodo != null:
		return
	b.nodo = Node3D.new()
	add_child(b.nodo)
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


## Arrastrar una rueda: despacio ajusta fino, rápido avanza mucho.
func _al_girar(id: StringName, pixeles: float) -> void:
	var avance := pixeles / 140.0 * (1.0 + absf(pixeles) / 14.0)
	match id:
		&"rueda_elevacion": _girar(avance, 0.0)
		&"rueda_deriva": _girar(0.0, avance)
		&"rueda_paralaje": foco = clampf(foco * exp(pixeles / 160.0), 50.0, 2500.0)


## Paralaje: si la rueda no está cerca de la distancia que se mira, la imagen sale borrosa.
func _enfocar(delta: float) -> void:
	var con_mira := jugador.vista == Jugador.Vista.MIRA
	if con_mira:
		_turno += 1
		if _turno % 6 == 0:
			var desde := jugador.ojos()
			var visto := get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(desde, desde + jugador.direccion() * 4000.0, 1))
			_mirando_a = clampf(desde.distance_to(visto.position) if not visto.is_empty() else 2500.0, 50.0, 2500.0)
		if hud.ayuda:
			foco = exp(lerpf(log(foco), log(_mirando_a), 1.0 - exp(-5.0 * delta)))
	var error := absf(log(foco / _mirando_a)) if con_mira else 0.0
	hud.borroso = lerpf(hud.borroso, clampf((error - 0.16) * 6.0, 0.0, 7.0), 1.0 - exp(-12.0 * delta))
	desenfoque.visible = con_mira and hud.borroso > 0.2
	(desenfoque.material as ShaderMaterial).set_shader_parameter("radio", hud.borroso)


## Cambia el cargador por el más lleno que lleves. Si no hay uno mejor, mete balas sueltas de una en una.
func empezar_a_recargar() -> void:
	if recargando > 0.0:
		return
	var puesta := inventario.cargado(arma)
	_entra = inventario.mejor_cargador(arma)
	if _entra == null:
		if puesta.balas == puesta.caben():
			return
		if _suelta() == &"":
			# Solo en la práctica se repone sola
			if puesta.balas > 0 or arma != &"rifle" or con_guardias:
				hud.avisar("No te quedan más balas" if puesta.balas > 0 else "Sin balas para esta arma", Hud.AMBAR)
				return
			reserva = RESERVA
			hud.avisar("Munición repuesta")
			_entra = inventario.mejor_cargador()
	_tarda = datos_arma().recarga if _entra != null else TIEMPO_BALA * (1.0 if arma == &"rifle" else 0.65)
	recargando = _tarda * vida.torpeza()
	sonar((&"recarga" if arma != &"pistola" else &"recarga_corta") if _entra != null else (&"cartucho" if puesta.id in [&"escopeta", &"escopeta_auto"] else &"clic"), -6.0)


func _suelta() -> StringName:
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
			inventario.cambiar_cargador(_entra, arma)
		_entra = null
	elif _suelta() != &"" and inventario.meter_bala(inventario.cargado(arma), _suelta()) and inventario.cargado(arma).balas < inventario.cargado(arma).caben() and _suelta() != &"":
		empezar_a_recargar()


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


func _al_tocar(id: StringName) -> void:
	if String(id).begins_with("elegir_"):
		inventario.rapido = StringName(String(id).trim_prefix("elegir_"))
		hud.eligiendo = false
		return
	if String(id).begins_with("orden_"):
		hud.ordenes = false
		escuadra.ordenar(id)
		return
	# Apuntar, acostarse o disparar corta la carrera
	if id in [&"mira", &"telemetro", &"acostarse", &"agacharse", &"mochila", &"menu", &"registrar"]:
		hud.carrera = false
	match id:
		&"mochila":
			_abrir_mochila(null)
		&"registrar":
			_abrir_mochila(inventario.bulto_cerca(jugador.global_position))
		&"rapido":
			usar_rapido()
		&"rapido_mas":
			hud.eligiendo = not hud.eligiendo
		&"carrera":
			hud.carrera = not hud.carrera
		&"inclinar_izq":
			jugador.inclinar(-1.0)
		&"inclinar_der":
			jugador.inclinar(1.0)
		&"recargar_valle":
			empezar_a_recargar()
		&"arma":
			cambiar_arma()
		&"llenar":
			llenar_agua()
		&"marcha":
			marcha = not marcha
			if marcha:
				hud.carrera = _puede_correr(inventario.carga())
				hud.moviendose = true
		&"filo":
			usar_filo()
		&"apuntar":
			jugador.apuntando = not jugador.apuntando
			hud.carrera = false
		&"fuego":
			hud.carrera = false
			disparar_apoyo(true)
		&"mira", &"mira_caja":
			_cambiar_vista(Jugador.Vista.MIRA)
		&"telemetro":
			_cambiar_vista(Jugador.Vista.TELEMETRO)
		&"salir":
			_cambiar_vista(Jugador.Vista.VALLE)
		&"menu":
			_abrir(id)
		&"seguir":
			_abrir(&"")
		&"lluvia":
			poner_lluvia(Clima.Lluvia.LIGERA if clima.lluvia == Clima.Lluvia.NADA else Clima.Lluvia.NADA)
		&"sonido":
			con_sonido = not con_sonido
			hud.con_sonido = con_sonido
			AudioServer.set_bus_mute(0, not con_sonido)
		&"fps", &"escala":
			cambiar_ajuste(id)
		&"guardias":
			con_guardias = not con_guardias
			hud.con_guardias = con_guardias
			if con_guardias:
				patrullas.desplegar(self)
			else:
				patrullas.retirar()
		&"reiniciar":
			reintentar()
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
		&"radio_cerrar":
			hud.canal = false
		&"gafas":
			alternar_nocturna()
		&"ordenes":
			hud.ordenes = not hud.ordenes
		&"curar":
			escuadra.pedir_cura()
		&"atender":
			atender_herido()
		&"abordar":
			recogida.subir()
		&"agacharse":
			jugador.cambiar_postura(Jugador.Postura.AGACHADO)
		&"acostarse":
			jugador.cambiar_postura(Jugador.Postura.ACOSTADO)
		&"ayuda":
			hud.ayuda = not hud.ayuda
			sonar(&"clic", -10.0)
		&"menos", &"mas":
			var antes := jugador.aumento
			var tope := (Jugador.AUMENTOS[jugador.vista] as Array).size()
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
		&"medir":
			medir()
		&"recargar":
			empezar_a_recargar()
		&"disparar":
			disparar()


func atender_herido() -> void:
	var c := escuadra.a_tu_lado()
	if c == null:
		return
	if escuadra.atender(c):
		sonar(&"recarga_corta", -10.0, 0.7)
	else:
		hud.avisar("No llevas botiquín ni kit para atenderlo", Hud.AMBAR)


func _abrir_mochila(bulto: Inventario.Bulto) -> void:
	hud.soltar_todo()
	get_tree().paused = true
	pantalla_mochila.abrir(bulto)
	sonar(&"clic", -10.0)


## El menú detiene el juego mientras está abierto.
func _abrir(cual: StringName) -> void:
	hud.hoja = cual
	hud.soltar_todo()
	get_tree().paused = cual != &""
	sonar(&"clic", -10.0)


func _cambiar_vista(vista: Jugador.Vista) -> void:
	if vista == Jugador.Vista.MIRA:
		empunar(&"rifle")
	jugador.apuntando = false
	jugador.cambiar_vista(vista)
	mundo.ver_detalle_lejano(jugador.con_lente())
	hud.soltar_todo()


# --- Telémetro ------------------------------------------------------------

## Hasta dónde llega el telémetro que llevas.
func alcance_laser() -> float:
	return 0.0 if inventario.visor.objetos.is_empty() else inventario.visor.objetos[0].dato("alcance")


func medir() -> void:
	if hud.midiendo:
		return
	if inventario.visor.objetos.is_empty():
		hud.avisar("No llevas telémetro: ponlo en la base", Hud.AMBAR)
		return
	var visor := inventario.visor.objetos[0]
	if vida.pila <= 0.0:
		hud.avisar("Sin pila: usa una de la MOCHILA")
		return
	vida.pila = maxf(0.0, vida.pila - (visor.dato("gasta") as float))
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
		hud.distancia = -2.0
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
			(eco.collider.get_meta(&"guardia") as Guardia).marcado = true
			hud.avisar("Talibán marcado", Hud.AMBAR, 2.0)
		hud.correccion_ideal = maxf(0.0, Balistica.correccion(Vector2(d.x, d.z).length(), d.y))
	_rehacer_tarjeta()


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

func disparar() -> void:
	if recarga > 0.0 or recargando > 0.0:
		return
	if cargador == 0:
		sonar(&"vacio", -6.0)
		hud.avisar("Sin balas: toca RECARGAR")
		return
	var tipo: StringName = inventario.puesto.tiros.pop_back()
	disparos += 1
	# El rifle se ensucia: con el cerrojo seco se acciona más lento, y con el cañón sucio a veces se traba
	campana.canon = maxf(0.0, campana.canon - 1.0)
	campana.cerrojo = maxf(0.0, campana.cerrojo - (0.9 if clima.lluvia != Clima.Lluvia.NADA else 0.6))
	campana.supresor = minf(100.0, campana.supresor + 0.3)
	var datos := datos_arma()
	_ciclo = datos.cada * (1.0 + 0.8 * maxf(0.0, (50.0 - campana.cerrojo) / 50.0))
	if campana.canon < 30.0 and randf() < 0.15:
		_ciclo += 2.0
		hud.avisar("Se trabó el cerrojo: el rifle está sucio", Hud.AMBAR, 2.5)
	recarga = _ciclo
	sonar(datos.sonido, 0.0, randf_range(0.97, 1.03))
	get_tree().create_timer(0.75).timeout.connect(func() -> void: sonar(&"cerrojo", -8.0))
	var elevar := Balistica.angulo_cero() + torreta * Balistica.MIL
	var bala := Bala.new()
	bala.tipo = tipo
	add_child(bala)
	bala.choco.connect(_al_chocar.bind(_resultado_previsto(elevar)))
	bala.se_perdio.connect(func(_b: Bala) -> void: hud.avisar("La bala se perdió de vista"))
	bala.disparar(jugador.ojos(), _salida(elevar) * Balistica.VELOCIDAD)
	patrullas.se_oyo_un_tiro(jugador.global_position, tipo == &"trazadora", datos.fuerte)
	deslumbrar(0.22 if tipo == &"trazadora" else 0.12)
	# Agachado y acostado, el rifle salta menos
	jugador.golpe_retroceso = jugador.campo() * ([0.14, 0.08, 0.04][jugador.postura] as float) * (datos.salto as float)


# --- Armas de apoyo ---------------------------------------------------------

## Los números del arma que tiene en las manos.
func datos_arma() -> Dictionary:
	return Armeria.ARMAS[inventario.cargado(arma).id]


## Las que llevas, empezando por el rifle.
func armas() -> Array[StringName]:
	var lista: Array[StringName] = [&"rifle"]
	for cual: StringName in [&"larga", &"pistola"]:
		if inventario.cargado(cual) != null:
			lista.append(cual)
	return lista


func cambiar_arma() -> void:
	var lista := armas()
	if lista.size() == 1:
		hud.avisar("No llevas otra arma: ponla en la base")
		return
	empunar(lista[(lista.find(arma) + 1) % lista.size()])


## Un guardia al alcance del cuchillo que todavía no sabe que estás ahí. Nada si no hay.
func al_alcance_del_filo() -> Guardia:
	if inventario.filo.objetos.is_empty() or jugador.con_lente():
		return null
	var llega: float = Armeria.ARMAS[inventario.filo.objetos[0].id].alcance
	for g in patrullas.guardias:
		if g.en_pie and g.estado != Guardia.Estado.ALERTA and g.global_position.distance_to(jugador.global_position) < llega:
			# Solo por la espalda: el guardia mira hacia su -Z
			var hacia_mi := g.global_position.direction_to(jugador.global_position)
			if hacia_mi.dot(-g.global_basis.z) < 0.2:
				return g
	return null


func usar_filo() -> void:
	var g := al_alcance_del_filo()
	if g == null or recarga > 0.0:
		return
	_ciclo = Armeria.ARMAS[inventario.filo.objetos[0].id].cada
	recarga = _ciclo
	sonar(&"tajo", -12.0, randf_range(0.95, 1.05))
	impactos += 1
	g.caer()
	hud.avisar("Talibán abatido en silencio", Colores.VERDE, 3.0)


func empunar(cual: StringName) -> void:
	if cual == arma:
		return
	arma = cual
	recargando = 0.0
	_entra = null
	_cambio = 0.55
	jugador.empunar(cual)
	sonar(&"recarga_corta", -10.0, 0.9)


## Cuánto se puede desviar el tiro, en radianes: menos apuntando, quieto y agachado.
func abertura() -> float:
	var quieto := Vector2(jugador.velocity.x, jugador.velocity.z).length() < 0.6
	return (datos_arma().abre as float) * (0.30 if jugador.apuntando else 1.0) * (1.0 if quieto else 1.9) * ([1.0, 0.75, 0.6][jugador.postura] as float) * (1.0 + vida.brazos_mal())


## Pistola y fusil: el tiro sale hacia el centro de la pantalla y llega al instante, solo de cerca.
func disparar_apoyo(con_toque: bool) -> void:
	if arma == &"rifle" or recarga > 0.0 or recargando > 0.0 or _cambio > 0.0 or jugador.con_lente():
		return
	var datos: Dictionary = datos_arma()
	var puesta := inventario.cargado(arma)
	if puesta.balas == 0:
		if con_toque:
			sonar(&"vacio", -6.0, 1.2)
			hud.avisar("Sin balas: toca el recuadro de munición para recargar")
		return
	var tipo: StringName = puesta.tiros.pop_back()
	disparos += 1
	_ciclo = datos.cada
	recarga = _ciclo
	jugador.encarado = 1.6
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
	var rumbo := boca.direction_to(meta)
	_bola(boca + rumbo * 0.05, 0.10, Color(1.0, 0.86, 0.5, 0.9), 0.07, 0.0)
	jugador.golpe_retroceso = minf(0.08, jugador.golpe_retroceso + (datos.salto as float) * ([1.0, 0.7, 0.5][jugador.postura] as float))
	patrullas.se_oyo_un_tiro(jugador.global_position, false, datos.fuerte)
	deslumbrar(0.40)
	# El cartucho de perdigón abre ocho tiros; la bala única pega como una sola y llega más lejos
	var perdigones := 8 if tipo == &"perdigon" else 1
	var unica := tipo == &"posta"
	var alcance: float = 90.0 if unica else datos.alcance
	var golpes := {}              # guardia -> [cuántos, a la cabeza, metros]
	var suelo: Array = []
	for i in perdigones:
		var abre := (abertura() + (0.030 if perdigones > 1 else 0.0)) * sqrt(randf())
		var va := rumbo.rotated(rumbo.cross(Vector3.UP).normalized(), abre).rotated(rumbo, randf() * TAU)
		var golpe := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(boca, boca + va * alcance, 1 | Guardia.CAPA))
		if golpe.is_empty():
			continue
		if golpe.collider.has_meta(&"guardia"):
			var g := golpe.collider.get_meta(&"guardia") as Guardia
			var alto: float = golpe.position.y - g.global_position.y
			var suyo: Array = golpes.get(g, [0, false, 0])
			golpes[g] = [suyo[0] + 1, suyo[1] or (perdigones == 1 and alto > (1.48 if g.centro().y - g.global_position.y > 0.9 else 1.0)), roundi(golpe.position.distance_to(boca))]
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
	patrullas.pego_una_bala(suelo[0].position, boca)
	if suelo[0].collider.has_meta(&"camioneta"):
		_golpear_camioneta(suelo[0].collider.get_meta(&"camioneta"), suelo[0].position, (datos.fuerza as float) * 0.25, roundi(suelo[0].position.distance_to(boca)))
		return
	for golpe: Dictionary in suelo.slice(0, 3):
		_polvo(golpe.position + (golpe.normal as Vector3) * 0.1, 40)


## Al motor la detiene: una bala perforante o dos comunes. En lo demás solo hace ruido.
func _golpear_camioneta(c: Camioneta, punto: Vector3, fuerza: float, metros: int) -> void:
	impactos += 1
	_chispas(punto, metros)
	get_tree().create_timer(metros / SONIDO).timeout.connect(func() -> void: sonar(&"acero", -6.0 - metros / 250.0, 0.6))
	var andaba := c.motor > 0.0
	var al_motor := c.to_local(punto).z < -0.95
	if c.recibir_bala(punto, fuerza):
		hud.avisar("Motor roto a %s m: la camioneta no sigue" % Hud.miles(metros), Colores.VERDE, 5.0)
	elif andaba:
		hud.avisar("Le diste al motor: falta otro tiro" if al_motor else "Le diste a la camioneta: el motor está adelante", Hud.AMBAR, 4.0)


func _golpear_guardia(g: Guardia, fuerza: float, a_la_cabeza: bool, metros: int, perfora: bool) -> void:
	impactos += 1
	var tenia_placa := g.placa
	if g.recibir_bala(perfora, fuerza, a_la_cabeza):
		hud.avisar("Talibán abatido a %d m" % metros, Colores.VERDE, 3.0)
		return
	var paro := tenia_placa and not g.placa
	sonar(&"roce" if paro else &"golpe", -10.0)
	hud.avisar("Su placa paró el tiro" if paro else "Le diste a %d m" % metros, Hud.AMBAR, 1.6)
	g.alertar(jugador.global_position, true)


## Hacia dónde sale la bala: la línea de la mira, más la elevación y la deriva.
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
		if not g.recibir_bala(Objeto.BALAS[bala.tipo].get("perfora", false)):
			sonar(&"roce", -10.0)
			hud.avisar("Su placa paró la bala a %s m" % Hud.miles(metros), Hud.AMBAR, 4.0)
			g.alertar(bala.origen, true)
			return
		if g == patrullas.jefe:
			metros_al_jefe = metros
		hud.avisar("%s a %s m en %s s" % ["Objetivo abatido" if g == patrullas.jefe else "Talibán abatido", Hud.miles(metros), Hud.decimal(bala.tiempo)], Colores.VERDE, 5.0 if g == patrullas.jefe else 4.0)
		if patrullas.en_pie() == 0:
			get_tree().create_timer(4.5).timeout.connect(func() -> void: hud.avisar("Valle despejado: no quedan talibanes", Colores.VERDE, 5.0))
		return
	patrullas.pego_una_bala(punto, bala.origen)
	if contra.has_meta(&"camioneta"):
		_golpear_camioneta(contra.get_meta(&"camioneta"), punto, 1.0 if Objeto.BALAS[bala.tipo].get("perfora", false) or datos_arma().get("fuerte", 1.0) > 1.5 else 0.5, metros)
		return
	_polvo(punto + normal * 0.2, metros)
	hud.avisar(previsto if previsto != "" else "Dio en el suelo a %s m" % Hud.miles(metros))
	get_tree().create_timer(metros / SONIDO).timeout.connect(
		func() -> void: sonar(&"polvo", -8.0 - metros / 150.0))


## Un tiro de un guardia que ya llegó: te da, o levanta tierra cerca.
func recibir_tiro(g: Guardia, dano: float) -> void:
	if hud.hoja == &"abatido" or en_escena():
		return
	var de := g.global_position - jugador.global_position
	if dano <= 0.0:
		sonar(&"roce", -8.0, randf_range(0.9, 1.15))
		var lugar := jugador.global_position + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5))
		lugar.y = mundo.altura(lugar.x, lugar.z) + 0.1
		_polvo(lugar, 60)
		return
	sonar(&"golpe", -3.0)
	hud.recibir_golpe(de)
	var plano := Vector2(de.x, de.z).normalized()
	var paro := inventario.parar_golpe(dano, plano.dot(Vector2(-sin(jugador.guinada), -cos(jugador.guinada))))
	dano = paro[0]
	hud.avisar(paro[1], Hud.LETRA if dano < 6.0 else Hud.AMBAR, 3.0)
	hud.carrera = false
	dano = inventario.aliviar_casco(dano * 1.17)
	if vida.herir(dano):
		_cambiar_vista(Jugador.Vista.VALLE)
		pantalla_mochila.visible = false
		_abrir(&"abatido")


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


func _chispas(punto: Vector3, metros: int) -> void:
	var tam := 0.15 + metros * 0.0003
	for i in 6:
		_bola(punto + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.3) * tam, tam * 0.5, Color(1.0, 0.82, 0.35, 0.95), 0.45, tam * 2.0)


func _bola(punto: Vector3, radio: float, color: Color, dura: float, sube: float) -> void:
	var bola := MeshInstance3D.new()
	var malla := SphereMesh.new()
	malla.radial_segments = 8
	malla.rings = 4
	malla.radius = 0.5
	malla.height = 1.0
	bola.mesh = malla
	var material := Colores.mate(color, true).duplicate() as StandardMaterial3D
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
		var a := Operaciones.avance(campana.operacion, self)
		if a[0] >= a[1] and a[1] > 0:
			if is_instance_valid(recogida) and recogida.fase == Recogida.Fase.VIENE:
				return "Aterriza en %d:%02d" % [recogida.falta() / 60, recogida.falta() % 60]
			if is_instance_valid(recogida) and recogida.fase == Recogida.Fase.POSADO:
				return "Sube al helicóptero: se va en %d s" % recogida.falta()
			return "Objetivo cumplido: llama con la RADIO" if en_salida() else "Objetivo cumplido: vuelve al Mirador"
		if de_noche():
			var hasta := Vector2(jugador.position.x, jugador.position.z).distance_to(Operaciones.PUNTO_DE_TIRO)
			return "Punto de tiro a %s m" % Hud.miles(roundi(hasta)) if hasta > 60.0 and falta_al_objetivo() > 2060.0 else "Busca la fogata al norte: el jefe lleva turbante blanco"
		return "%s: %d de %d %s" % [Operaciones.LISTA[campana.operacion].nombre, a[0], a[1], a[2]]
	if aciertos > 0:
		return ""
	if not jugador.con_lente():
		if blancos.any(func(b: Blanco) -> bool: return b.detectado and b.en_pie):
			return "Pon una marca roja en el centro y toca MIRA"
		return "Busca las placas con el TELÉMETRO"
	if jugador.vista == Jugador.Vista.TELEMETRO:
		if hud.blanco_medido > 0:
			return "Blanco marcado. Ahora toca MIRA"
		return "Lleva el centro a una placa y toca MEDIR"
	if hud.distancia <= 0.0:
		return "1. Pon la cruz sobre la placa y toca MEDIR"
	if absf(torreta - hud.correccion_ideal) > 0.35:
		return "2. Busca %s m en la tarjeta y pon ese número en elevación" % Hud.miles(roundi(hud.distancia))
	if hud.borroso > 0.8:
		return "3. Gira la rueda de paralaje hasta ver nítido"
	return "4. Cruz sobre la placa y FUEGO"
