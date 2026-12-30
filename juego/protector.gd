class_name Protector
extends Encargo
## Un hospital con civiles y 500 hombres que lo rodean de 20 en 20. Hay que aguantar un día entero: el reloj corre rápido.
## Los que llegan a la puerta se llevan a alguien; si lo detienes a tiempo, esa persona vuelve.

const DIA := 1440.0                       ## minutos del juego que hay que aguantar
const DURA := 1500.0                      ## segundos de verdad en los que pasa ese día
const PRIMERA := 75.0                     ## segundos para prepararte
const ENTRA := 7.0                        ## segundos junto a la pared hasta que entran
const POR_OLEADA := 56.0                  ## cada cuánto sale una, si todavía queda gente de la anterior

var hospital: Hospital
var civiles: Array[Civil] = []
var llevados := 0
var paso_ya := 0.0                        ## segundos aguantados
var _espera := PRIMERA
var _desde := 0.0                         ## segundos desde la última oleada
var _rumbo_ := 0.0
var _caja: Inventario.Bulto
var _aviso := 0
var termino := false


func _init() -> void:
	total = 500


func _ready() -> void:
	for h in juego.mundo.casas:
		if h is Hospital:
			hospital = h
	for i in Hospital.CIVILES:
		var c := Civil.new()
		c.mundo = juego.mundo
		c.variante = i
		c.nino = i in [3, 8]
		c.de_lejos = true
		c.acostado = i < 7
		if c.acostado:
			c.transform = hospital.transform * hospital.camas[i % hospital.camas.size()]
		else:
			c.position = hospital.to_global([Vector3(-5.2, 0, -0.6), Vector3(-4.4, 0, 0.9), Vector3(2.2, 0, -0.9), Vector3(1.2, 0, 0.6), Vector3(6.9, 0, 0.8)][i - 7])
			c.rotation.y = [0.6, 2.4, -1.2, 1.0, 3.0][i - 7]
		add_child(c)
		civiles.append(c)
	_caja = Inventario.Bulto.new()
	_caja.lugar = hospital.suministros
	_caja.mueble = &"suministros"
	_surtir()
	juego.inventario.bultos.append(_caja)


## Lo que hay en la caja, según las armas que llevas.
func _surtir() -> void:
	var c := Contenedor.new("Suministros del hospital", 8, 7)
	for arma: StringName in [&"rifle", &"larga", &"pistola"]:
		var o := juego.inventario.cargado(arma)
		if o == null or o.caben() == 0:
			continue
		var caja := Objeto.nuevo(Objeto.BALAS[o.acepta()[0]].caja, 1)
		caja.cantidad = caja.dato("max")
		c.guardar(caja)
		if arma != &"pistola":
			var otra := Objeto.nuevo(caja.id, 1)
			otra.cantidad = otra.dato("max")
			c.guardar(otra)
	for k: Array in [[&"venda", 4], [&"torniquete", 2], [&"botiquin", 2], [&"placa_ceramica", 1], [&"placa_ceramica", 1], [&"granada", 2], [&"granada_humo", 2], [&"botella", 2], [&"racion", 2], [&"pila", 2]]:
		var o := Objeto.nuevo(k[0], k[1])
		if o.dato("agua") != null or k[0] == &"botella":
			o.completar()
		c.guardar(o)
	_caja.dentro = c
	c.buscado = true


func bienvenida() -> String:
	return "Entra al hospital y sube a la azotea por la escalera de afuera"


func a_salvo() -> int:
	return civiles.filter(func(c: Civil) -> bool: return c.visible).size()


func avance() -> Array:
	return [24 if termino else mini(23, int(paso_ya / DURA * 24.0)), 24, "horas aguantadas"]


func parte_del_pago() -> float:
	return float(a_salvo()) / Hospital.CIVILES


func apura() -> float:
	return 0.0 if termino or oleada == 0 else DIA / DURA - Energia.K_TIEMPO / 60.0


func guia() -> String:
	if termino:
		return ""
	if oleada == 0:
		return "Primera oleada en %d:%02d: sube a la azotea, hay suministros adentro" % [int(_espera) / 60, int(_espera) % 60]
	var falta := maxf(0.0, DURA - paso_ya) / DURA * DIA
	return "Quedan %02d:%02d • oleada %d de %d • civiles a salvo: %d" % [int(falta) / 60, int(falta) % 60, oleada, oleadas(), a_salvo()]


func meta() -> Vector3:
	var a := randf() * TAU
	return hospital.global_position + Vector3(cos(a) * 14.5, 0, sin(a) * 9.5)


## Rodean: cada grupo por un lado distinto.
func por_donde() -> Vector3:
	var c := hospital.global_position
	for i in 24:
		_rumbo_ += 2.4 + randf_range(-0.4, 0.4)
		var p := c + Vector3(cos(_rumbo_), 0, sin(_rumbo_)) * randf_range(190.0, 330.0)
		p.y = juego.mundo.altura(p.x, p.z)
		if p.distance_to(juego.jugador.global_position) > 90.0 and juego.patrullas._cabe(PackedVector2Array([Vector2(p.x, p.z), Vector2(p.x + 3.0, p.z), Vector2(p.x - 2.0, p.z + 3.0)])):
			return p
	return Vector3.INF


func avanzar(delta: float) -> void:
	if termino:
		return
	if oleada == 0 and not en_marcha:
		_espera -= delta
		if _espera <= 0.0:
			juego.patrullas.meta_oleada = hospital.global_position
			empezar(0.0)
		return
	paso_ya += delta
	_desde += delta
	if _por_salir <= 0 and _desde > POR_OLEADA and vivos() < A_LA_VEZ - 4:
		_pausa = 0.0                       # no espera a que caigan todos: completa hasta 20
		if faltan() > 0:
			oleada += 1
			_por_salir = mini(A_LA_VEZ - vivos(), mini(A_LA_VEZ, faltan()))
			_desde = 0.0
			_avisar_oleada()
	if vivos() == 0 and _por_salir <= 0:
		paso_ya += delta * 3.0             # sin nadie cerca, el tiempo corre más
	_en_las_paredes(delta)
	if a_salvo() == 0:
		if _aviso < 99:
			_aviso = 99
			juego.hud.avisar("Se llevaron a todos: perdiste el hospital. Toca ABORTAR", Hud.LED, 9.0)
		return
	if paso_ya >= DURA or (faltan() <= 0 and vivos() == 0):
		_terminar()


func _avisar_oleada() -> void:
	super()
	_desde = 0.0
	if oleada > 1 and oleada % 4 == 1:
		_surtir()
		juego.hud.avisar("Oleada %d: hay suministros nuevos en el hospital" % oleada, Hud.AMBAR, 4.0)


## Quien pasa un rato junto a la pared entra y se lleva a alguien.
func _en_las_paredes(delta: float) -> void:
	for g in juego.patrullas.guardias:
		if not g.en_pie:
			if g.lleva != null:
				# Lo detuviste a tiempo: vuelve al hospital
				g.lleva.visible = true
				llevados -= 1
				g.lleva = null
				juego.hud.avisar("Lo detuviste: la persona volvió al hospital", Colores.VERDE, 4.0)
			continue
		if g.lleva != null:
			if g.global_position.distance_to(hospital.global_position) > 170.0:
				g.lleva = null             # ya no hay cómo alcanzarlo
				juego.patrullas._borrar.call_deferred(g)
			continue
		if g.estado in [Guardia.Estado.HUYE, Guardia.Estado.CUBRE] or hospital.falta(g.global_position) > 3.4:
			g.asedia = maxf(0.0, g.asedia - delta)
			continue
		g.asedia += delta
		if g.asedia < ENTRA:
			continue
		g.asedia = -20.0
		var quedan := civiles.filter(func(c: Civil) -> bool: return c.visible)
		if quedan.is_empty():
			continue
		var c: Civil = quedan.pick_random()
		c.visible = false
		llevados += 1
		g.lleva = c
		g.huir(hospital.global_position, 90.0)
		juego.hud.avisar("¡Se llevan a alguien, al %s! Detenlo. A salvo: %d" % [Escuadra.rumbo_de(g.global_position - juego.jugador.global_position), a_salvo()], Hud.LED, 5.0)
		juego.sonar(&"alerta", -9.0)


func _terminar() -> void:
	termino = true
	_por_salir = 0
	total = salieron
	juego.patrullas.meta_oleada = Vector3.INF
	juego.hud.avisar("Pasó el día: se retiran. %d civiles a salvo. Llama al helicóptero" % a_salvo(), Colores.VERDE, 8.0)
	for g in juego.patrullas.guardias:
		if g.en_pie:
			g.huir(hospital.global_position, 60.0)
			g.oleada = false
	juego.patrullas.oleada = false
