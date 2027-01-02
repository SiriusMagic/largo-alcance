class_name Salto
extends Node3D
## Saltar del helicóptero: caída libre, traje ardilla y paracaídas. Mientras vuelas manda sobre tu cuerpo y tu cámara, como la camioneta cuando
## manejas. También despega con la vela desde una ladera empinada. Al tocar suelo sueltas el equipo: queda tendido, no pesa y no se pierde.
## Las medidas son de las de verdad: 54 m/s en caída, unos 38 con el traje (bajando 14) y 11 con la vela (bajando 4,6).

enum Fase { NADA, PUERTA, CAIDA, ARDILLA, ABRE, VELA }

const ALTURA := 800.0                     ## metros sobre el suelo de donde se salta
const PASA := 45.0                        ## metros por segundo del helicóptero
const G := 9.81
const CUERPO := 80.0                      ## kilos tuyos, sin equipo
const TERMINAL := 54.0                    ## caída boca abajo, con 110 kg en total
const TARDA_EN_ABRIR := 2.2
const AVISA := 260.0                      ## metros: ya toca abrir
const SOLA := 115.0                       ## la reserva se abre sola si sigues cayendo
const SOLA_CON_TRAJE := 62.0
const SUAVE := 3.7                        ## metros por segundo contra el suelo: hasta aquí, sin daño
const MATA := 21.0
const AGUANTA_FRENO := 3.2                ## segundos que dura el último frenazo
const RECOGE := 4.0                       ## segundos para doblarlo
const ENTRADAS: Array = [[&"helicoptero", "HELICÓPTERO"], [&"paracaidas", "PARACAÍDAS"], [&"ardilla", "TRAJE ARDILLA"]]

var juego: Principal
var fase := Fase.NADA
var v := Vector3.ZERO                     ## tu velocidad en el aire
var rumbo := 0.0
var ladea := 0.0                          ## cuánto te inclinas al girar, en radianes
var nariz := 0.0                          ## y cuánto la levantas
var freno := 0.0                          ## los mandos de la vela, de 0 a 1
var tiempo := 0.0                         ## en esta fase
var reserva := false
var cae := Vector3.INF                    ## dónde vas a tocar suelo si sigues así
var record := 0.0                         ## metros planeados en este salto
var puede_despegar := false
var golpe := 0.0                          ## con cuánto tocaste suelo la última vez, en m/s
var _fuerza_freno := 1.0
var _vela: Vela
var _tendida: MeshInstance3D
var _heli: Helicoptero
var _largo := 900.0                       ## metros que dura la pasada
var _andado := 0.0
var _desde := Vector3.ZERO
var _reloj := 0.0
var _recoge := -1.0
var _viento: AudioStreamPlayer
var _otros: Array = []                    ## las velas de tu escuadra: [nodo, vela, lugar]
var _avisos := {}
var _mira := Vector3.ZERO                 ## la cámara, que sigue con un poco de retraso
var _tras := 4.0
var _sube := 0.0


func _ready() -> void:
	var s := (load("res://sonidos/viento_caida.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	_viento = AudioStreamPlayer.new()
	_viento.stream = s
	_viento.bus = &"Ambiente"
	_viento.volume_db = -60.0
	add_child(_viento)


# --- Quién puede -----------------------------------------------------------------------------------------

## En qué encargos se puede elegir cómo entrar.
static func hay_donde(operacion: StringName) -> bool:
	return Operaciones.terreno(operacion) == &"abierto"


static func puesto(inv: Inventario) -> StringName:
	return Inventario.en_ranura(inv.salto)


## Cómo va a entrar de verdad: lo que elegiste, si llevas con qué.
static func entrada(c: Campana) -> StringName:
	if not hay_donde(c.operacion) or puesto(c.inventario) == &"":
		return &"helicoptero"
	if c.entrada == &"ardilla" and puesto(c.inventario) != &"traje_ardilla":
		return &"paracaidas"
	return c.entrada


## Lo que vas a cargar caminando: el equipo de salto se queda donde tocas suelo.
static func kilos_en_tierra(c: Campana) -> float:
	return c.inventario.kilos() - (c.inventario.salto.kilos() if entrada(c) != &"helicoptero" else 0.0)


## Elige cómo entrar y deja puesto lo que hace falta: de lo tuyo si lo tienes, y si no, comprado. Con el helicóptero, el equipo vuelve al
## depósito. Devuelve por qué no se pudo; vacío, todo bien.
static func elegir(c: Campana, cual: StringName) -> String:
	var inv := c.inventario
	var hace_falta := pide(cual)
	if puesto(inv) != hace_falta:
		if hace_falta == &"":
			var o: Objeto = inv.salto.objetos[0]
			if not c.deposito.guardar(o):
				return "No hay sitio en el depósito"
			inv.salto.quitar(o)
		else:
			var suyo := tengo(c, hace_falta)
			if suyo == null:
				if c.presupuesto < c.precio(hace_falta):
					return "No te alcanza"
				if not c.comprar(hace_falta):
					return "No hay sitio en el depósito"
				suyo = tengo(c, hace_falta)
			var antes := inv.almacen
			inv.almacen = c.deposito
			var bien := inv.cambiar_pieza(suyo, inv.salto)
			inv.almacen = antes
			if not bien:
				return "No hay sitio en el depósito"
	c.entrada = cual
	return ""


static func tengo(c: Campana, id: StringName) -> Objeto:
	for o: Objeto in c.deposito.todo() + c.inventario.todo():
		if o.id == id:
			return o
	return null


static func pide(cual: StringName) -> StringName:
	return {&"paracaidas": &"paracaidas", &"ardilla": &"traje_ardilla"}.get(cual, &"")


func con_traje() -> bool:
	return puesto(juego.inventario) == &"traje_ardilla"


func volando() -> bool:
	return fase != Fase.NADA


func kilos() -> float:
	return CUERPO + juego.inventario.kilos()


## Metros hasta el suelo que tienes debajo.
func alto() -> float:
	var p := juego.jugador.global_position
	return p.y - juego.mundo.altura(p.x, p.z)


## Cuánto más lejos te ven: la vela abierta es grande; de noche, mucho menos.
func delata() -> float:
	var noche := juego.campana.es_noche()
	match fase:
		Fase.ABRE, Fase.VELA: return 1.3 if noche else 2.3
		Fase.CAIDA, Fase.ARDILLA: return 1.0 if noche else 1.4
	return 1.0


# --- El helicóptero --------------------------------------------------------------------------------------

func desde_el_helicoptero() -> void:
	var b := Operaciones.bajada(juego.campana.operacion)
	var va := Operaciones.objetivo(juego.campana.operacion) - b
	var d := va.normalized()
	rumbo = atan2(-d.x, -d.y)
	var tope := juego.mundo.limite - 120.0
	var a := (b - d * 120.0).clamp(Vector2.ONE * -tope, Vector2.ONE * tope)
	_largo = va.length() + 520.0
	while _largo > 500.0 and maxf(absf(a.x + d.x * _largo), absf(a.y + d.y * _largo)) > tope:
		_largo -= 20.0
	_desde = Vector3(a.x, juego.mundo.altura(b.x, b.y) + ALTURA, a.y)
	_andado = 0.0
	_heli = Helicoptero.new()
	add_child(_heli)
	_empezar(Fase.PUERTA)
	juego.jugador.guinada = rumbo + (0.35 if juego.jugador.en_primera() else -0.55)      # por detrás, del lado de tu puerta
	juego.jugador.cabeceo = -0.42
	_poner_heli(0.0)
	_mira = juego.jugador.global_position
	juego.hud.avisar("Toca SALTAR cuando quieras. Debajo pasa el territorio", Hud.LETRA, 6.0)
	if is_instance_valid(juego.escuadra):
		juego.escuadra.visible = false
		juego.escuadra.bajar_de(Vector3(b.x, juego.mundo.altura(b.x, b.y), b.y))


## Desde el que pilotabas, a la velocidad que llevaba.
func desde_tu_helicoptero(hacia: float, iba: Vector3) -> void:
	rumbo = hacia
	v = iba + Basis(Vector3.UP, rumbo) * Vector3(-3.0, -0.6, 0)
	juego.sonar(&"pano", -8.0, 0.8)
	_empezar(Fase.CAIDA)


func _poner_heli(delta: float) -> void:
	_andado += PASA * delta
	var d := Basis(Vector3.UP, rumbo) * Vector3.FORWARD
	if fase == Fase.PUERTA:
		_heli.global_transform = Transform3D(Basis.from_euler(Vector3(-0.07, rumbo, 0.02 * sin(tiempo * 1.3))), _desde + d * _andado + Vector3(0, 0.5 * sin(tiempo * 0.9), 0))
	else:
		# Ya saltaste: se va, subiendo y girando
		_heli.global_position += (_heli.global_basis * Vector3.FORWARD) * PASA * delta + Vector3(0, 6.0 * delta, 0)
		_heli.rotation.y += 0.22 * delta
		_heli.rotation.z = lerpf(_heli.rotation.z, 0.35, delta)
	_heli.girar(delta, juego.mundo.altura(_heli.global_position.x, _heli.global_position.z))
	_heli.oir(juego.jugador.camara_de_afuera().global_position, delta)


func lanzarse() -> void:
	if fase != Fase.PUERTA:
		return
	v = Basis(Vector3.UP, rumbo) * Vector3(-3.2, -0.6, -PASA * 0.92)
	juego.sonar(&"pano", -8.0, 0.8)
	_empezar(Fase.CAIDA)
	juego.hud.avisar("Dirige con la palanca. Abre antes de los %d m" % int(AVISA) if not con_traje() else "El traje se infla solo. Palanca adelante: picas; atrás: alargas", Hud.LETRA, 5.0)


# --- Despegar de una ladera ------------------------------------------------------------------------------

## Con la vela inflada se sale corriendo cuesta abajo: la ladera tiene que caer más de lo que baja la vela, y durar.
static func sirve_la_ladera(altura: Callable, p: Vector3, hacia: float) -> bool:
	var d := Vector2(-sin(hacia), -cos(hacia))
	for par: Array in [[18.0, 9.5], [40.0, 21.0], [75.0, 37.0], [115.0, 52.0]]:
		var q := Vector2(p.x, p.z) + d * (par[0] as float)
		if p.y - (altura.call(q.x, q.y) as float) < (par[1] as float):
			return false
	return true


func despegar() -> void:
	if not puede_despegar or volando():
		return
	juego.sacos.dejar()
	if not juego.sacos.obra.is_empty():
		juego.sacos.parar()
	rumbo = juego.jugador.guinada
	v = Basis(Vector3.UP, rumbo) * Vector3(0, 3.4, -9.0)
	reserva = false
	_empezar(Fase.ABRE)
	tiempo = TARDA_EN_ABRIR * 0.55           # ya salió inflada del suelo
	_sacar_vela()
	juego.hud.avisar("Despegaste. Gira con la palanca y FRENA antes de tocar suelo", Hud.LETRA, 5.0)


# --- Cambiar de fase -------------------------------------------------------------------------------------

func _empezar(nueva: Fase) -> void:
	var j := juego.jugador
	if fase == Fase.NADA:
		record = 0.0
		freno = 0.0
		ladea = 0.0
		_avisos.clear()
		_recoge = -1.0
		juego.apuntar(false)
		if j.vista != Jugador.Vista.VALLE:
			juego._cambiar_vista(Jugador.Vista.VALLE)
		if juego.recargando > 0.0:
			juego.cancelar_recarga()
		juego.dejar_uso("")
		juego.hud.carrera = false
		j.postura = Jugador.Postura.DE_PIE
		j.ladeo = 0.0
		j.saltando = false
		j.apoyo = Vector3.INF
		j.volando = self
		j._figura.rotation = Vector3.ZERO
		_mira = j.global_position
	fase = nueva
	tiempo = 0.0
	j._figura.volar({Fase.PUERTA: &"puerta", Fase.CAIDA: &"caida", Fase.ARDILLA: &"ardilla", Fase.ABRE: &"vela", Fase.VELA: &"vela"}[nueva], con_traje())


## Abre la vela principal, o la de reserva, que es redonda: baja más rápido y casi no gira.
func abrir(la_reserva := false) -> void:
	if fase != Fase.CAIDA and fase != Fase.ARDILLA:
		return
	reserva = la_reserva
	_empezar(Fase.ABRE)
	_sacar_vela()
	juego.sonar(&"vela_abre", -4.0)
	if la_reserva:
		juego.hud.avisar("Muy bajo: se abrió la reserva. Casi no gira y cae más fuerte", Hud.AMBAR, 5.0)


func _sacar_vela() -> void:
	if is_instance_valid(_tendida):
		_tendida.queue_free()
	_vela = Vela.new(reserva)
	add_child(_vela)
	_fuerza_freno = 1.0
	if is_instance_valid(juego.escuadra):
		for c in juego.escuadra.gente:
			if c.en_forma():
				_otros.append(_otra_vela(_otros.size()))


## Los tuyos bajan detrás de ti, cada uno con su vela.
func _otra_vela(i: int) -> Array:
	var n := Node3D.new()
	var m := Molde.new()
	var ropa := Colores.tela(Color("6b664b"))
	m.poner(Molde.tubo([[-0.02, 0.15, 0.12], [0.30, 0.20, 0.15], [0.58, 0.17, 0.12]], 2.4, 8), ropa, Transform3D(Basis(), Vector3(0, -0.55, 0)))
	m.poner(Molde.bola(0.12, 0.14, 0.13), Colores.liso(Color("4a4936"), 0.8), Transform3D(Basis(), Vector3(0, 0.20, 0)))
	m.poner(Molde.bloque(Vector3(0.34, 0.46, 0.18), 5.0), Colores.tela(Color("4b4a38")), Transform3D(Basis(), Vector3(0, -0.25, 0.22)))
	for lado: float in [-1.0, 1.0]:
		for par: Array in [[Vector3(0.10, -0.58, 0), Vector3(0.12, -0.92, -0.20), 0.085], [Vector3(0.12, -0.92, -0.20), Vector3(0.12, -1.32, -0.02), 0.06], [Vector3(0.20, -0.02, 0), Vector3(0.28, 0.42, -0.04), 0.05]]:
			var b := Molde.barra((par[0] as Vector3) * Vector3(lado, 1, 1), (par[1] as Vector3) * Vector3(lado, 1, 1), par[2], (par[2] as float) * 0.8, 6)
			m.poner(b[0], ropa, b[1])
	m.en(n)
	var suya := Vela.new()
	n.add_child(suya)
	add_child(n)
	return [n, suya, [Vector3(17, 11, 24), Vector3(-19, 17, 33), Vector3(6, 26, 46), Vector3(-34, 30, 58)][i % 4] + Vector3(4, 9, 22) * (i / 4)]


# --- Volar -----------------------------------------------------------------------------------------------

## Lo llama `Jugador.mover` en cada paso de física.
func mover(palanca: Vector2, delta: float) -> void:
	tiempo += delta
	var antes := rumbo
	match fase:
		Fase.PUERTA:
			_en_la_puerta(delta)
			return
		Fase.CAIDA:
			_caer(palanca, delta)
			if con_traje() and tiempo > 1.3:
				_empezar(Fase.ARDILLA)
				juego.sonar(&"pano", -6.0, 1.3)
		Fase.ARDILLA: _planear(palanca, delta)
		Fase.ABRE, Fase.VELA: _llevar_la_vela(palanca, delta)
	if fase != Fase.CAIDA:
		juego.jugador.guinada = wrapf(juego.jugador.guinada + angle_difference(antes, rumbo), -PI, PI)
	_mover_cuerpo(delta)
	if fase == Fase.NADA:
		return
	_vigilar()
	_reloj -= delta
	if _reloj <= 0.0:
		_reloj = 0.12
		cae = _donde_cae()
	_dibujar_cuerpo(delta)


func _en_la_puerta(delta: float) -> void:
	_poner_heli(delta)
	var j := juego.jugador
	j.velocity = Vector3.ZERO
	j.global_position = _heli.global_transform * Vector3(-1.52, 0.82, -0.55)
	j._figura.transform = Transform3D(Basis.from_euler(Vector3(0, rumbo + 0.5, 0)), Vector3.ZERO)
	j._figura.sin_cabeza = j.en_primera()
	j._figura.visible = true
	j._figura.animar(0.0, delta)
	_resto_del_cuerpo()
	if _andado > _largo:
		juego.hud.avisar("Se acabó la pasada: saltas", Hud.AMBAR, 3.0)
		lanzarse()


## Boca abajo, sin alas: la palanca te corre hasta 13 m/s hacia donde miras.
func _caer(palanca: Vector2, delta: float) -> void:
	var j := juego.jugador
	rumbo = lerp_angle(rumbo, j.guinada, 1.0 - exp(-2.2 * delta))
	var cuanto := minf(palanca.length(), 1.0)
	var meta := Basis(Vector3.UP, j.guinada) * Vector3(palanca.x, 0, palanca.y) * 13.0
	var terminal := TERMINAL * sqrt(kilos() / 110.0) * (1.0 + 0.10 * cuanto)
	v.x = lerpf(v.x, meta.x, 1.0 - exp(-0.55 * delta))
	v.z = lerpf(v.z, meta.z, 1.0 - exp(-0.55 * delta))
	v.y += (-G + G * (v.y / terminal) ** 2 * (1.0 if v.y < 0.0 else -1.0)) * delta
	ladea = lerpf(ladea, -palanca.x * 0.35, 1.0 - exp(-4.0 * delta))
	nariz = lerpf(nariz, palanca.y * 0.35, 1.0 - exp(-3.0 * delta))


## Sustentación y freno del traje según cuánto picas, de -1 (nariz arriba) a 1 (abajo): [cuánto sostiene, cuánto frena].
static func alas(pica: float, kilos_encima: float) -> Vector2:
	var sostiene := lerpf(0.80, 0.26, pica) if pica > 0.0 else lerpf(0.80, 1.40, -pica)
	return Vector2(sostiene, 0.168 + 0.0009 * kilos_encima + 0.17 * sostiene * sostiene)


func _planear(palanca: Vector2, delta: float) -> void:
	var rapidez := maxf(v.length(), 1.0)
	var c := alas(-palanca.y, juego.inventario.kilos())
	c.x *= minf(1.0, pow(rapidez / 24.0, 2.0)) * smoothstep(0.0, 1.0, tiempo)      # despacio deja de sostener
	ladea = lerpf(ladea, -palanca.x * 0.98, 1.0 - exp(-3.6 * delta))
	c.x *= 1.0 + 0.40 * absf(sin(ladea))
	var k := 0.5 * 1.06 * 1.6 / kilos() * rapidez * rapidez
	var dir := v / rapidez
	var derecha := dir.cross(Vector3.UP)
	derecha = derecha.normalized() if derecha.length() > 0.05 else Basis(Vector3.UP, rumbo) * Vector3.RIGHT
	var arriba := derecha.cross(dir).rotated(dir, -ladea)
	v += (Vector3(0, -G, 0) + arriba * k * c.x - dir * k * c.y) * delta
	# Quien vuela corrige solo el sube y baja: sin esto, el planeo da brincos como un avión de papel
	if tiempo > 1.5 and absf(ladea) < 0.5:
		var lado := Vector3(v.x, 0, v.z).normalized()
		var pareja := sqrt(G / (k / (rapidez * rapidez) * c.length()))
		v = v.lerp((lado * c.x - Vector3(0, c.y, 0)).normalized() * pareja, 1.0 - exp(-0.35 * delta))
	var plana := Vector2(v.x, v.z)
	if plana.length() > 3.0:
		rumbo = atan2(-v.x, -v.z)
	record += plana.length() * delta
	nariz = lerpf(nariz, atan2(v.y, plana.length()) + 0.10 + palanca.y * 0.30, 1.0 - exp(-4.0 * delta))


## La vela: 11 m/s hacia adelante y 4,6 hacia abajo; frenar quita las dos cosas, y el último frenazo, justo antes del suelo, casi detiene la bajada.
func _llevar_la_vela(palanca: Vector2, delta: float) -> void:
	if fase == Fase.ABRE and tiempo >= TARDA_EN_ABRIR:
		fase = Fase.VELA
		tiempo = 0.0
	var manda := 0.0 if fase == Fase.ABRE else 1.0
	var quiere := maxf(1.0 if juego.hud.tocando(&"abrir_vela") else 0.0, clampf(palanca.y, 0.0, 1.0)) * manda
	freno = move_toward(freno, quiere, delta * 2.6)
	if freno < 0.25:
		_fuerza_freno = minf(1.0, _fuerza_freno + delta / 2.5)
	elif freno > 0.55:
		_fuerza_freno = maxf(0.0, _fuerza_freno - delta / AGUANTA_FRENO)
	var pesa := sqrt(kilos() / 110.0)
	var pica := clampf(-palanca.y, 0.0, 1.0) * manda
	var gira := palanca.x * manda * (0.25 if reserva else 1.0)
	ladea = lerpf(ladea, -gira * 0.55, 1.0 - exp(-3.0 * delta))
	rumbo = wrapf(rumbo + ladea * 1.55 * delta, -PI, PI)
	var avanza := (2.5 if reserva else 11.0 * lerpf(1.0, 0.42, freno) * (1.0 + 0.18 * pica)) * pesa
	var baja := (5.9 if reserva else 4.6 * lerpf(1.0, 0.72, freno) * (1.0 + 0.65 * pica) + 1.6 * absf(ladea)) * pesa
	if freno > 0.55 and _fuerza_freno > 0.0 and not reserva:
		baja = 1.5 * pesa
	elif freno > 0.9 and _fuerza_freno <= 0.0 and not reserva:
		baja = 4.5 * pesa                     # frenada de más, se queda sin aire
	var meta := Basis(Vector3.UP, rumbo) * Vector3(0, 0, -avanza) + Vector3(0, -baja, 0) + juego.clima.viento() * 0.7
	var toma := lerpf(0.5, 3.6, smoothstep(0.1, 1.0, tiempo / TARDA_EN_ABRIR)) if fase == Fase.ABRE else 2.8
	v = v.lerp(meta, 1.0 - exp(-toma * delta))
	nariz = lerpf(nariz, 0.16 * freno - 0.12 * pica, 1.0 - exp(-3.0 * delta))
	record += Vector2(v.x, v.z).length() * delta


# --- Contra el mundo -------------------------------------------------------------------------------------

func _mover_cuerpo(delta: float) -> void:
	var j := juego.jugador
	var borde := juego.mundo.limite
	var p := j.global_position
	if maxf(absf(p.x), absf(p.z)) > borde - 90.0 and Vector2(v.x, v.z).dot(Vector2(p.x, p.z)) > 0.0:
		_decir(&"borde", "Ahí termina el territorio: gira", Hud.AMBAR)
	j.floor_snap_length = 0.0
	j.velocity = v
	j.move_and_slide()
	p = j.global_position
	p.x = clampf(p.x, -borde, borde)
	p.z = clampf(p.z, -borde, borde if Abierto.puesto else TerrenoDatos.SUR - 90.0)
	j.global_position = p
	var piso := juego.mundo.altura(p.x, p.z)
	for i in j.get_slide_collision_count():
		var n := j.get_slide_collision(i).get_normal()
		var contra := -v.dot(n)
		if n.y > 0.55:
			_tocar_suelo(contra)
			return
		if contra > 1.0:
			_chocar(contra, n)
			if fase == Fase.NADA:
				return
	if p.y < piso - 0.3:
		j.global_position.y = piso + 0.05
		_tocar_suelo(-v.y)


## Contra una pared o un árbol. Con la vela te frena y sigues bajando; a la velocidad del traje no se cuenta.
func _chocar(contra: float, n: Vector3) -> void:
	if contra >= MATA:
		_tocar_suelo(contra)
		return
	if contra > 4.0:
		juego.vida.caida(10.0 + (contra - 4.0) * 1.4)
		juego.sonar(&"golpe", -4.0)
		_decir(&"choque", "Golpeaste algo", Hud.AMBAR)
	v = v.slide(n) * 0.6
	if fase in [Fase.CAIDA, Fase.ARDILLA] and contra > 4.0:
		abrir(true)


func _vigilar() -> void:
	var a := alto()
	var bajando := -v.y
	match fase:
		Fase.CAIDA, Fase.ARDILLA:
			# Lo que viene delante también cuenta: una loma sube más rápido de lo que bajas
			var luego := juego.jugador.global_position + v * 1.6
			a = minf(a, luego.y - juego.mundo.altura(luego.x, luego.z) + bajando * 1.6)
			if a < AVISA * (1.0 if fase == Fase.CAIDA else 0.62):
				_decir(&"abre", "ABRE EL PARACAÍDAS", Hud.LED)
			if (fase == Fase.CAIDA and a < SOLA and bajando > 30.0) or (fase == Fase.ARDILLA and a < SOLA_CON_TRAJE and bajando > 3.0):
				abrir(true)
		Fase.VELA:
			if a < 7.5 * clampf(bajando / 4.6, 0.8, 1.6) and freno < 0.3 and not reserva:
				_decir(&"frena", "FRENA", Hud.AMBAR)


func _decir(que: StringName, texto: String, color: Color) -> void:
	if not _avisos.has(que) or juego._reloj - (_avisos[que] as float) > 4.0:
		_avisos[que] = juego._reloj
		juego.hud.avisar(texto, color, 2.6)


## Lo que duele: nada hasta SUAVE, una torcedura después, y desde MATA no se sobrevive.
func _tocar_suelo(contra: float) -> void:
	golpe = maxf(contra, 0.0)
	var j := juego.jugador
	var deprisa := Vector2(v.x, v.z).length()
	if fase in [Fase.CAIDA, Fase.ARDILLA]:
		golpe = maxf(golpe, deprisa * 0.8)
	_bajar()
	juego.vida.ruido = maxf(juego.vida.ruido, 0.7)
	if golpe >= MATA:
		juego.sonar(&"golpe", 0.0, 0.7)
		juego.vida.salud = 0.0
		return
	juego.sonar(&"vela_cae", -6.0)
	juego.sonar(&"paso", -2.0, 0.7)
	j._hundido = 0.09 + 0.03 * minf(golpe, 8.0)
	if golpe > SUAVE:
		juego.vida.caida(10.0 + (golpe - SUAVE) * 2.1)
		juego.hud.avisar("Aterrizaje duro: te torciste" if golpe < 7.0 else "Aterrizaje muy duro: cúrate", Hud.AMBAR, 4.0)
	elif juego.inventario.salto_abierto:
		juego.hud.avisar("En tierra. Soltaste el equipo: ya no pesa, y vuelve contigo a la base", Hud.LETRA, 5.0)


## Otra vez a pie, con todo donde va.
func _bajar() -> void:
	var j := juego.jugador
	var volaba := fase
	fase = Fase.NADA
	tiempo = 0.0
	j.volando = null
	j._figura.volar(&"")
	j._figura.rotation = Vector3(0, j.guinada, 0)
	j.velocity = Vector3(v.x, 0, v.z).limit_length(4.0)
	j.floor_snap_length = 1.0
	j.cabeceo = maxf(j.cabeceo, -0.35)
	if volaba in [Fase.ABRE, Fase.VELA]:
		var atras := Basis(Vector3.UP, rumbo) * Vector3(0, 0, 4.2)
		_tendida = Vela.caida(juego.mundo, j.global_position + atras, rumbo)
		juego.add_child(_tendida)
		juego.inventario.salto_abierto = true
	if is_instance_valid(_vela):
		_vela.queue_free()
	_vela = null
	for o: Array in _otros:
		(o[0] as Node3D).queue_free()
	_otros.clear()
	v = Vector3.ZERO
	cae = Vector3.INF
	_traer_a_la_escuadra()


## Los tuyos tocan suelo cerca de ti. A cada uno se le busca un sitio libre: ni dentro de una casa ni encima de una roca.
func _traer_a_la_escuadra() -> void:
	var e := juego.escuadra
	if not is_instance_valid(e) or juego.volante.sin_escuadra():
		return
	var estreno := not e.visible
	e.visible = true
	var yo := juego.jugador.global_position
	var tomados: Array[Vector3] = [yo]
	for c in e.gente:
		if c.en_forma() and (estreno or c.global_position.distance_to(yo) > 35.0):
			var p := sitio_libre(juego, yo, tomados)
			c.poner(p)
			tomados.append(p)
	if estreno:
		e.presentarse()


static func sitio_libre(j: Principal, cerca: Vector3, tomados: Array[Vector3]) -> Vector3:
	var forma := SphereShape3D.new()
	forma.radius = 0.55
	var espacio := j.jugador.get_world_3d().direct_space_state
	for vuelta in 5:
		for i in 10:
			var a := (i + vuelta * 0.5) / 10.0 * TAU
			var r := 5.0 + vuelta * 3.0
			var p := Vector3(cerca.x + cos(a) * r, 0, cerca.z + sin(a) * r)
			p.y = j.mundo.altura(p.x, p.z)
			if absf(p.y - j.mundo.altura(p.x + 1.0, p.z)) > 0.9 or absf(p.y - j.mundo.altura(p.x, p.z + 1.0)) > 0.9 or maxf(absf(p.x), absf(p.z)) > j.mundo.limite - 2.0:
				continue
			if tomados.any(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() < 3.0):
				continue
			var consulta := PhysicsShapeQueryParameters3D.new()
			consulta.shape = forma
			consulta.transform.origin = p + Vector3(0, 1.25, 0)
			consulta.collision_mask = 1
			if not espacio.intersect_shape(consulta, 1).is_empty():
				continue
			# Con techo encima no: estaría dentro de una casa
			if not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), p + Vector3(0, 9.0, 0), 1)).is_empty():
				continue
			return p
	return Vector3(cerca.x, j.mundo.altura(cerca.x, cerca.z), cerca.z)


## Hacia dónde vas a dar, siguiendo como vas.
func _donde_cae() -> Vector3:
	var p := juego.jugador.global_position
	var va := v
	if fase == Fase.CAIDA or fase == Fase.PUERTA or va.y > -0.6:
		return Vector3.INF
	var paso := maxf(0.15, alto() / maxf(-va.y, 1.0) / 30.0)
	for i in 60:
		p += va * paso
		var h := juego.mundo.altura(p.x, p.z)
		if p.y <= h:
			return Vector3(p.x, h, p.z)
	return Vector3.INF


# --- Lo que se ve y se oye -------------------------------------------------------------------------------

func _dibujar_cuerpo(delta: float) -> void:
	var j := juego.jugador
	var tumbado := fase in [Fase.CAIDA, Fase.ARDILLA]
	var quiere := Basis.from_euler(Vector3(0, rumbo, 0)) * Basis(Vector3.BACK, ladea if tumbado else ladea * 0.8)
	quiere *= Basis(Vector3.RIGHT, -PI * 0.5 + nariz) if tumbado else Basis(Vector3.RIGHT, nariz + 0.06 * sin(tiempo * 1.7))
	# De la puerta a boca abajo se tarda un poco; al abrir, el tirón te endereza
	var b := j._figura.transform.basis.orthonormalized().slerp(quiere.orthonormalized(), 1.0 - exp(-(3.2 if tumbado else 4.5) * delta))
	var eje := Vector3(0, 0.95, 0) if tumbado else Vector3(0, 1.45, 0)
	j._figura.transform = Transform3D(b, eje - b * eje)
	j._figura.sin_cabeza = j.en_primera()
	j._figura.freno = freno
	j._figura.visible = true
	j._figura.animar(0.0, delta)
	if is_instance_valid(_vela):
		_vela.global_transform = Transform3D(Basis.from_euler(Vector3(nariz, rumbo, 0)) * Basis(Vector3.BACK, ladea), j.global_position + Vector3(0, 1.45, 0))
		_vela.poner(1.0 if fase == Fase.VELA else clampf(tiempo / TARDA_EN_ABRIR, 0.02, 1.0), freno, delta)
		for i in _otros.size():
			var n: Node3D = _otros[i][0]
			var t := tiempo if fase == Fase.ABRE else tiempo + TARDA_EN_ABRIR
			var p := j.global_position + Basis(Vector3.UP, rumbo) * (_otros[i][2] as Vector3) + Vector3(sin(juego._reloj * 0.4 + i * 2.0) * 2.0, 1.45, 0)
			p.y = maxf(p.y, juego.mundo.altura(p.x, p.z) + 1.4)
			n.global_position = p if n.global_position == Vector3.ZERO else n.global_position.lerp(p, 1.0 - exp(-1.3 * delta))
			n.rotation.y = lerp_angle(n.rotation.y, rumbo, 1.0 - exp(-1.0 * delta))
			(_otros[i][1] as Vela).poner(clampf((t - 0.5 - i * 0.35) / TARDA_EN_ABRIR, 0.02, 1.0), freno * 0.4, delta)
	_resto_del_cuerpo()


func _resto_del_cuerpo() -> void:
	var j := juego.jugador
	j.en_mano.visible = false
	j._sombra.visible = false
	j._ojos = Jugador.OJOS[0]
	j.golpe_retroceso = 0.0
	j._apunta = 0.0
	_poner_camara()


func _process(delta: float) -> void:
	if is_instance_valid(_heli) and fase != Fase.PUERTA:
		_poner_heli(delta)
		if _heli.global_position.distance_to(juego.jugador.global_position) > 1100.0:
			_heli.queue_free()
	# El viento crece con la velocidad; en la puerta ya sopla
	var aire := 0.0 if fase == Fase.NADA else (26.0 if fase == Fase.PUERTA else v.length())
	if aire > 1.0 and not _viento.playing:
		_viento.play()
	_viento.volume_db = lerpf(_viento.volume_db, clampf(-34.0 + 30.0 * sqrt(aire / 54.0), -60.0, -3.0) if aire > 1.0 else -60.0, 1.0 - exp(-5.0 * delta))
	_viento.pitch_scale = lerpf(_viento.pitch_scale, 0.72 + 0.50 * minf(aire / 54.0, 1.2), 1.0 - exp(-3.0 * delta))
	if fase == Fase.NADA and _viento.playing and _viento.volume_db < -55.0:
		_viento.stop()
	if fase == Fase.NADA:
		_en_el_suelo(delta)


## Desde los ojos, o por detrás: cerca en la caída y lejos con la vela, para verla entera.
func _poner_camara() -> void:
	var j := juego.jugador
	var c := j._camara
	var giro := Vector3(clampf(j.cabeceo + j.mirada.y, -1.35, 1.4), j.guinada + j.mirada.x, ladea * 0.35)
	var base := Basis.from_euler(giro)
	var rapidez := v.length() if fase != Fase.PUERTA else 0.0
	if j.en_primera():
		c.near = 0.06
		c.fov = lerpf(Jugador.campo_primera(), 78.0, clampf(rapidez / 90.0, 0.0, 0.6))
		var cabeza := j._figura.global_transform * Vector3(0, 1.67, -0.13)
		c.global_transform = Transform3D(base, cabeza)
		return
	c.near = 0.25
	c.fov = 58.0 + 12.0 * clampf(rapidez / 60.0, 0.0, 1.0)
	var atras: float = {Fase.PUERTA: 6.5, Fase.CAIDA: 4.6, Fase.ARDILLA: 5.6, Fase.ABRE: 12.5, Fase.VELA: 12.5}.get(fase, 4.6)
	_tras = lerpf(_tras, atras, 0.045)
	var pivote := j.global_position + Vector3(0, 1.1 + (2.6 if fase in [Fase.ABRE, Fase.VELA] else 0.0), 0)
	_sube = lerpf(_sube, 0.30 if fase == Fase.ARDILLA else (0.14 if fase == Fase.CAIDA else 0.0), 0.045)      # desde más arriba se ven las alas
	base = Basis.from_euler(giro - Vector3(_sube, 0, 0))
	var lugar := pivote + base * Vector3(0.3, 0.7 if fase == Fase.ARDILLA else 0.5, _tras)
	lugar.y = maxf(lugar.y, juego.mundo.altura(lugar.x, lugar.z) + 0.8)
	c.global_transform = Transform3D(base, lugar)


# --- Ya en tierra ----------------------------------------------------------------------------------------

## La vela tendida que tienes al lado, para doblarla y volver a usarla.
func cerca_de_la_vela() -> bool:
	return not volando() and is_instance_valid(_tendida) and juego.jugador.global_position.distance_to(_tendida.global_position) < 5.2 and juego.jugador.a_bordo == null


func recogiendo() -> float:
	return _recoge / RECOGE if _recoge >= 0.0 else -1.0


func recoger() -> void:
	if _recoge >= 0.0:
		_recoge = -1.0
	elif cerca_de_la_vela():
		_recoge = 0.0
		juego.sonar(&"pano", -8.0)


func _en_el_suelo(delta: float) -> void:
	if _recoge >= 0.0:
		_recoge += delta
		if not cerca_de_la_vela() or juego.hud.moviendose:
			_recoge = -1.0
		elif _recoge >= RECOGE:
			_recoge = -1.0
			_tendida.queue_free()
			_tendida = null
			juego.inventario.salto_abierto = false
			juego.sonar(&"pano", -6.0, 0.9)
			juego.hud.avisar("Doblado y a la espalda. Despega desde una ladera empinada", Hud.LETRA, 4.0)
	_reloj -= delta
	if _reloj <= 0.0:
		_reloj = 0.3
		var j := juego.jugador
		puede_despegar = puesto(juego.inventario) != &"" and not juego.inventario.salto_abierto and j.a_bordo == null and j.is_on_floor() and not juego.en_escena() \
			and j.vista == Jugador.Vista.VALLE and juego.mundo.selva == null and sirve_la_ladera(juego.mundo.altura, j.global_position, j.guinada) and juego.bajo_techo() < 0.5


# --- En la pantalla --------------------------------------------------------------------------------------

## El altímetro y lo demás. Lo dibuja el Hud mientras vuelas.
func dibujar(h: Hud) -> void:
	var s := h.size
	var a := maxf(0.0, alto())
	# Hilos de aire en los bordes cuando vas rápido
	var fuerza := clampf((v.length() - 20.0) / 45.0, 0.0, 1.0) if fase != Fase.PUERTA else 0.0
	if fuerza > 0.0:
		for i in 18:
			var g := i * 2.399 + floorf(juego._reloj * 9.0 + i * 0.37) * 1.7
			var d := Vector2.from_angle(g)
			var r := s.x * (0.40 + 0.10 * fposmod(juego._reloj * 2.3 + i * 0.31, 1.0))
			h.draw_line(s * 0.5 + d * r, s * 0.5 + d * (r + 50.0 + 110.0 * fuerza), Color(1, 1, 1, 0.13 * fuerza), 2.0)
	if cae != Vector3.INF and fase in [Fase.ARDILLA, Fase.VELA, Fase.ABRE]:
		var camara := juego.jugador.camara_de_afuera()
		if not camara.is_position_behind(cae):
			var p := camara.unproject_position(cae)
			if Rect2(Vector2.ZERO, s).grow(-30).has_point(p):
				h.draw_arc(p, 15, 0, TAU, 32, Color(0, 0, 0, 0.5), 5, true)
				h.draw_arc(p, 15, 0, TAU, 32, Hud.AMBAR, 2.5, true)
				h.draw_circle(p, 3, Hud.AMBAR)
				h._texto("%d m" % roundi(Vector2(cae.x - juego.jugador.global_position.x, cae.z - juego.jugador.global_position.z).length()), p + Vector2(0, 31), 20, Hud.LETRA, true)
	# El reloj de altura: una vuelta son 1000 m, en rojo lo bajo
	var e := clampf(s.y / 1080.0, 0.7, 1.0)
	var c := Vector2(h._margen.x + 128 * e, s.y * 0.33)
	var rr := 104.0 * e
	h.draw_circle(c, rr, Color(0.05, 0.06, 0.07, 0.72), true, -1.0, true)
	h.draw_arc(c, rr - 9 * e, -PI * 0.5, -PI * 0.5 + TAU * 0.25, 32, Color(Hud.LED, 0.85), 7 * e, true)
	h.draw_arc(c, rr, 0, TAU, 72, Color(Hud.HUESO, 0.7), 2.5, true)
	for i in 10:
		var d := Vector2.from_angle(-PI * 0.5 + TAU * i / 10.0)
		h.draw_line(c + d * rr * 0.80, c + d * rr * 0.92, Hud.LETRA, 2.5)
		h._texto(str(i), c + d * rr * 0.66, int(20 * e), Hud.APAGADO)
	var aguja := Vector2.from_angle(-PI * 0.5 + TAU * minf(a, 1000.0) / 1000.0)
	h.draw_line(c - aguja * rr * 0.16, c + aguja * rr * 0.78, Hud.NARANJA, 5 * e, true)
	h.draw_circle(c, 8 * e, Hud.NARANJA)
	var rojo := a < AVISA and fase in [Fase.CAIDA, Fase.ARDILLA]
	h._texto("%s m" % Hud.miles(roundi(a)), c + Vector2(0, rr + 32 * e), int(44 * e), Hud.LED if rojo else Hud.LETRA, true)
	if fase != Fase.PUERTA:
		h._texto("%d km/h" % roundi(v.length() * 3.6), c + Vector2(0, rr + 74 * e), int(28 * e), Hud.LETRA, true)
		h._texto("baja %s m/s" % Hud.decimal(maxf(0.0, -v.y)), c + Vector2(0, rr + 106 * e), int(24 * e), Hud.AMBAR if fase == Fase.VELA and -v.y > SUAVE and a < 15.0 else Hud.APAGADO, true)
