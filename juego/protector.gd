class_name Protector
extends Encargo
## El hospital, de la mañana a la madrugada: 800 hombres en total. De día lo rodean y hay que aguantar tras las trincheras y las ventanas; quien llega a la
## pared se lleva a alguien. Al caer la tarde cubres la evacuación, después cortan la luz y atacan de cerca con linternas, y al final quedan unos pocos
## buscándote a oscuras. Nunca hay más de 20 vivos a la vez de día, ni más de 12 de noche. La gente del hospital no es un blanco: las balas no la tocan.

enum Fase { LLEGADA, DIA, EVACUA, APAGON, SILENCIO, FIN }

const VIENEN := {Fase.DIA: 640, Fase.EVACUA: 60, Fase.APAGON: 80, Fase.SILENCIO: 20}
const DE_NOCHE_A_LA_VEZ: Array[int] = [8, 10, 11, 12]     ## según la dificultad
const PREPARAS := 80.0                    ## segundos antes de los primeros: baja el helicóptero y se suben las cajas
const DURA_DIA := 1500.0                  ## si aguantas esto cae la noche, aunque falten hombres por llegar
const DURA_APAGON := 420.0
const DURA_SILENCIO := 420.0
const ENTRA := 7.0                        ## segundos junto a la pared hasta que entran
const LZ := Hospital.LUGAR + Vector2(26, 46)
const POR_VIAJE := 4
const VIAJES := 4                         ## tres bastan; el cuarto es por si uno se va con sitio
const ESCAPA := 165.0                     ## metros a los que el último ya se fue
const SURTEN_CADA := 100                  ## hombres menos entre un surtido y otro
## Qué hora del juego es al empezar y al terminar cada fase
const HORAS := {Fase.LLEGADA: [6.40, 6.60], Fase.DIA: [6.60, 19.10], Fase.EVACUA: [19.10, 20.60], Fase.APAGON: [20.60, 24.0], Fase.SILENCIO: [24.0, 28.4], Fase.FIN: [28.4, 28.4]}

var hospital: Hospital
var civiles: Array[Civil] = []            ## los que están adentro
var salvados := 0                         ## los que ya salieron en helicóptero
var llevados := 0
var fase := Fase.LLEGADA
var reloj := 0.0                          ## segundos en esta fase
var cajas: Cajas
var escolta: Companero                    ## el que mandaste con ellos
var decidido := false
var ultimo: Guardia
var perdonado := false
var vuelo: Vuelo
var batalla: Batalla
var _quedan := 0                          ## por salir en esta fase
var _saldra := 0.0
var _bengala := 30.0
var _caja: Inventario.Bulto
var _surtidos := 0
var _viajes := 0
var _espera_vuelo := 0.0
var _fuegos: Array[OmniLight3D] = []
var _rumbo_ := 0.0
var _perdido := false
var _llevo := 0.0                         ## minutos del juego desde que empezó
var _luz := 0.0
var _puestos_dados := false
var _adelanto := 0                        ## los minutos que se saltaron para empezar al amanecer


func _init() -> void:
	total = 0
	for f: Fase in VIENEN:
		total += VIENEN[f] as int


func _ready() -> void:
	hospital = juego.mundo.hospital
	# Se empieza al amanecer, sea la hora que sea cuando sales de la base
	_adelanto = posmod(roundi(HORAS[Fase.LLEGADA][0] * 60.0) - juego.campana.minutos % 1440, 1440)
	juego.campana.minutos += _adelanto
	for i in Hospital.CIVILES:
		_poner_civil(i)
	_ruinas()
	_marcar_pista()
	batalla = Batalla.new()
	batalla.juego = juego
	batalla.calmar()
	add_child(batalla)
	cajas = Cajas.new()
	cajas.juego = juego
	cajas.hospital = hospital
	add_child(cajas)
	_caja = Inventario.Bulto.new()
	_caja.lugar = hospital.suministros
	_caja.mueble = &"suministros"
	_surtir()
	juego.inventario.bultos.append(_caja)


## Siete en las camas y cinco de pie, en el segundo piso.
func _poner_civil(i: int) -> void:
	var c := Civil.new()
	c.mundo = juego.mundo
	c.variante = i
	c.nino = i in [3, 8]
	c.de_lejos = true
	c.acostado = i < 7
	if c.acostado:
		c.transform = hospital.transform * hospital.camas[i % hospital.camas.size()]
	else:
		c.position = hospital.to_global([Vector3(-5.2, 0, -0.9), Vector3(-4.4, 0, 1.2), Vector3(2.2, 0, -0.9), Vector3(1.2, 0, 0.9), Vector3(6.9, 0, 0.8)][i - 7] + Vector3(0, Hospital.PISOS[Hospital.DE_LA_GENTE], 0))
		c.rotation.y = [0.6, 2.4, -1.2, 1.0, 3.0][i - 7]
	add_child(c)
	civiles.append(c)


## Cuatro luces químicas en la pista: se ven de noche y no alumbran.
func _marcar_pista() -> void:
	var m := Molde.new()
	var verde := StandardMaterial3D.new()
	verde.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	verde.albedo_color = Color(0.55, 1.0, 0.45)
	verde.disable_fog = true
	for c: Vector2 in [Vector2(-9, -9), Vector2(9, -9), Vector2(-9, 9), Vector2(9, 9)]:
		var p := LZ + c
		m.poner(Molde.bloque(Vector3(0.05, 0.42, 0.05), 6.0), verde, Transform3D(Basis(), Vector3(p.x, juego.mundo.altura(p.x, p.y) + 0.21, p.y)))
	m.en(self)


## Escombros donde taparse, vidrio en el piso y dos hogueras que conviene rodear.
func _ruinas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 2020
	var m := Molde.new()
	var ladrillo := Colores.liso(Color("a88f78"), 0.95)
	var gris := Colores.liso(Color("8d8b84"), 0.95)
	var viga := Colores.madera()
	for k in 16:
		var a := TAU * k / 16.0 + azar.randf_range(-0.12, 0.12)
		var r: float = [27.0, 32.0, 38.0, 48.0][k % 4] + azar.randf_range(-1.5, 2.5)
		var c := Hospital.LUGAR + Vector2(cos(a) * (r + 3.0), sin(a) * r)
		if c.distance_to(LZ) < 15.0 or absf(c.x - Hospital.LUGAR.x) < 3.0:
			continue
		var p := Vector3(c.x, juego.mundo.altura(c.x, c.y), c.y)
		escondites.append([p, &"escombros"])
		for q in 26:
			var d := Vector2.from_angle(azar.randf() * TAU) * sqrt(azar.randf()) * 1.9
			var tam := azar.randf_range(0.14, 0.52) * (1.0 - d.length() * 0.25)
			var y: float = juego.mundo.altura(p.x + d.x, p.z + d.y) + maxf(0.0, 0.42 - d.length() * 0.24) * azar.randf()
			m.poner(Molde.bloque(Vector3(tam * 1.4, tam * 0.7, tam), 3.2), ladrillo if q % 3 else gris, Transform3D(Basis.from_euler(Vector3(azar.randf_range(-0.5, 0.5), azar.randf() * TAU, azar.randf_range(-0.5, 0.5))), Vector3(p.x + d.x, y + tam * 0.2, p.z + d.y)))
		if k % 3 == 0:
			var barra := Molde.barra(p + Vector3(-1.4, 0.15, 0.3), p + Vector3(1.1, 0.75, -0.4), 0.07, 0.06, 6)
			m.poner(barra[0], viga, barra[1])
	# Vidrio bajo las ventanas y en la entrada, por dentro y por fuera
	var brillo := StandardMaterial3D.new()
	brillo.albedo_color = Color(0.72, 0.84, 0.86)
	brillo.metallic = 0.5
	brillo.roughness = 0.08
	var w := Hospital.TAMANO.x * 0.5
	var f := Hospital.TAMANO.z * 0.5
	for v: Vector3 in [Vector3(-8.6, 0, f - 1.2), Vector3(4.6, 0, f - 1.9), Vector3(8.6, 0, f - 1.2), Vector3(-3.4, 0, -f + 1.9), Vector3(1.2, 0, -f + 1.2), Vector3(7.2, 0, -f + 1.2), Vector3(w - 1.2, 0, 3.0),
			Vector3(0.6, 0, f - 1.4), Vector3(-8.6, 6.8, f - 1.6), Vector3(8.6, 6.8, f - 1.6), Vector3(1.2, 6.8, -f + 1.6), Vector3(-7.4, 19, f + 1.6), Vector3(5.8, 19, f + 1.6), Vector3(w + 1.4, 19, -3.4)]:
		var afuera := v.y > 11.0
		var p := hospital.to_global(Vector3(v.x, v.y + 0.02, v.z))
		if afuera:
			p.y = juego.mundo.altura(p.x, p.z) + 0.02
		vidrios.append(p)
		for q in 18:
			var d := Vector2.from_angle(azar.randf() * TAU) * azar.randf_range(0.1, 1.15)
			var tam := azar.randf_range(0.03, 0.10)
			var y: float = p.y + 0.01 if not afuera else juego.mundo.altura(p.x + d.x, p.z + d.y) + 0.03
			m.poner(Molde.bloque(Vector3(tam, 0.008, tam * 0.7), 6.0), brillo, Transform3D(Basis(Vector3.UP, azar.randf() * TAU), Vector3(p.x + d.x, y, p.z + d.y)))
	m.en(self)
	for c: Vector2 in [Hospital.LUGAR + Vector2(-38, 18), Hospital.LUGAR + Vector2(34, -32)]:
		_fuegos.append(juego.mundo.fogata(c))


func alumbra(p: Vector3) -> float:
	var hay := 0.0
	for l in _fuegos:
		hay = maxf(hay, 0.85 * (1.0 - smoothstep(3.0, 17.0, l.global_position.distance_to(p))))
	if vuelo != null and vuelo.paso == Vuelo.Paso.POSADO:
		hay = maxf(hay, 0.9 * (1.0 - smoothstep(8.0, 26.0, vuelo.heli.global_position.distance_to(p))))
	if hospital.con_luz:
		if hospital.adentro(p):
			hay = maxf(hay, 0.80)
		elif hospital.falta(p) < 6.0:
			hay = maxf(hay, 0.38 * (1.0 - hospital.falta(p) / 6.0))
	elif hospital.adentro(p):
		hay = maxf(hay, 0.12)
	return hay


## Lo que hay en la caja de la planta baja, según las armas que llevas. Se llena otra vez cada cien hombres.
func _surtir() -> void:
	var c := Contenedor.new("Suministros del hospital", 8, 7)
	for arma: StringName in [&"rifle", &"larga", &"pistola"]:
		var o := juego.inventario.cargado(arma)
		if o == null or o.caben() == 0:
			continue
		for k in (1 if arma == &"pistola" else 2):
			var caja := Objeto.nuevo(Objeto.BALAS[o.acepta()[0]].caja, 1)
			caja.cantidad = caja.dato("max")
			c.guardar(caja)
	for k: Array in [[&"venda", 4], [&"torniquete", 2], [&"botiquin", 2], [&"placa_ceramica", 1], [&"placa_ceramica", 1], [&"granada", 2], [&"granada_humo", 2], [&"bengala", 1], [&"botella", 2], [&"racion", 2], [&"pila", 2], [&"pila_aa", 2]]:
		var o := Objeto.nuevo(k[0], k[1])
		if k[0] == &"botella":
			o.completar()
		c.guardar(o)
	_caja.dentro = c
	c.buscado = true


func bienvenida() -> String:
	return "Entra al hospital: tres pisos y azotea. Tu escuadra toma sus puestos" if is_instance_valid(juego.escuadra) else "Entra al hospital: tres pisos y azotea. Vas solo"


## Al volver a la base: la insignia, si dejaste ir al último.
func al_volver(cumplio: bool) -> void:
	var c := juego.campana
	if cumplio and perdonado:
		c.temor = true
		if not &"leyenda_fantasma" in c.insignias:
			c.insignias.append(&"leyenda_fantasma")


# --- Guardarla a la mitad ------------------------------------------------------------------

## Los que están en pie vuelven a la cola, y quien iba en brazos de alguno o subiendo al helicóptero, al hospital.
func a_datos() -> Dictionary:
	var dentro: Array = civiles.map(func(c: Civil) -> bool: return c.visible)
	for g in juego.patrullas.guardias:
		if g.en_pie and g.lleva != null and civiles.has(g.lleva):
			dentro[civiles.find(g.lleva)] = true
	var arriba := 0 if vuelo == null else vuelo.gente.size()
	for i in dentro.size():
		if arriba > 0 and not dentro[i]:
			dentro[i] = true
			arriba -= 1
	return {"fase": fase, "reloj": reloj, "quedan": _quedan + vivos(), "salieron": salieron - vivos(), "adentro": dentro, "salvados": salvados, "decidido": decidido,
		"surtidos": _surtidos, "viajes": _viajes - (0 if vuelo == null else 1), "llevo": _llevo, "puestos": _puestos_dados, "caja": _caja.dentro.objetos.map(Campana._a_datos), "cajas": cajas.a_datos()}


func de_datos(d: Dictionary) -> void:
	fase = d.fase
	reloj = d.reloj
	_quedan = d.quedan
	salieron = d.salieron
	salvados = d.salvados
	decidido = d.decidido
	_surtidos = d.surtidos
	_viajes = d.viajes
	_llevo = d.llevo
	_puestos_dados = false
	for i in civiles.size():
		civiles[i].visible = d.adentro[i]
	llevados = civiles.size() - salvados - civiles.filter(func(c: Civil) -> bool: return c.visible).size()
	# La hora ya venía en la partida: no se vuelve al amanecer
	juego.campana.minutos -= _adelanto
	_caja.dentro.objetos.assign((d.caja as Array).map(Campana._de_datos))
	cajas.de_datos(d.cajas)
	_saldra = 6.0                             # un respiro antes de los primeros
	var p := juego.patrullas
	en_marcha = fase != Fase.LLEGADA
	p.oleada = fase in [Fase.DIA, Fase.EVACUA, Fase.APAGON]
	p.meta_oleada = hospital.global_position if p.oleada else Vector3.INF
	if fase >= Fase.EVACUA:
		batalla.empezar()
	if fase >= Fase.APAGON:
		hospital.apagar()
	juego.hud.avisar("Sigues donde quedaste", Colores.VERDE, 4.0)


# --- Cómo va -----------------------------------------------------------------------------

func menos() -> int:
	return salieron - vivos()


func a_salvo() -> int:
	return salvados + civiles.filter(func(c: Civil) -> bool: return c.visible).size() + (vuelo.gente.size() if vuelo != null else 0)


func avance() -> Array:
	return [total if fase == Fase.FIN else mini(total - 1, menos()), total, "hombres menos"]


func parte_del_pago() -> float:
	return 0.25 + 0.75 * float(a_salvo()) / Hospital.CIVILES


func guia() -> String:
	if _perdido:
		return "Se llevaron a todos: toca ABORTAR"
	match fase:
		Fase.LLEGADA:
			return "Llegan en %d:%02d • %d de %d cajas en el tercer piso" % [int(PREPARAS - reloj) / 60, int(PREPARAS - reloj) % 60, cajas.arriba(), Cajas.QUE.size()]
		Fase.DIA:
			return "Aguanta hasta la noche: %s • quedan %d de %d • a salvo: %d" % [juego.campana.texto_hora(), total - menos(), total, a_salvo()]
		Fase.EVACUA:
			var que := "" if vuelo == null else {Vuelo.Paso.VIENE: "llega el helicóptero", Vuelo.Paso.POSADO: "están subiendo", Vuelo.Paso.SE_VA: "despega"}[vuelo.paso] as String
			return "Cubre la evacuación • salieron %d de %d%s" % [salvados, salvados + a_salvo() - salvados, " • " + que if que != "" else ""]
		Fase.APAGON:
			return "Sin luz, atacan de cerca • quedan %d" % maxi(0, _quedan + vivos())
		Fase.SILENCIO:
			if is_instance_valid(ultimo) and ultimo.en_pie:
				return "El último suelta el fusil y corre: puedes dejarlo ir"
			var falta := maxf(0.0, DURA_SILENCIO - reloj)
			return "Te buscan a oscuras • quedan %d • se retiran en %d:%02d" % [_quedan + vivos(), int(falta) / 60, int(falta) % 60]
	return ""


## El reloj del juego sigue a la pelea: de día avanza con el tiempo o con los hombres que caen, lo que vaya más rápido.
func parte_de_la_fase() -> float:
	match fase:
		Fase.LLEGADA:
			return reloj / PREPARAS
		Fase.DIA:
			return maxf(reloj / DURA_DIA, 1.0 - float(_quedan + vivos()) / (VIENEN[Fase.DIA] as int))
		Fase.EVACUA:
			return float(salvados) / Hospital.CIVILES
		Fase.APAGON:
			return maxf(reloj / DURA_APAGON, 1.0 - float(_quedan + vivos()) / (VIENEN[Fase.APAGON] as int))
		Fase.SILENCIO:
			return reloj / DURA_SILENCIO
	return 1.0


func apura() -> float:
	if fase == Fase.FIN:
		return 0.0
	var h: Array = HORAS[fase]
	var meta_ahora := (lerpf(h[0], h[1], clampf(parte_de_la_fase(), 0.0, 1.0)) - HORAS[Fase.LLEGADA][0]) * 60.0
	return clampf((meta_ahora - _llevo) / 2.0, 0.0, 30.0)


func tope() -> int:
	if fase == Fase.DIA:
		# Los primeros minutos llegan menos
		return mini(A_LA_VEZ, 8 + int(reloj / 12.0))
	return DE_NOCHE_A_LA_VEZ[Dificultad.nivel()]


func meta() -> Vector3:
	if fase == Fase.EVACUA and vuelo != null and vuelo.paso == Vuelo.Paso.POSADO and randf() < 0.35:
		return Vector3(LZ.x, juego.mundo.altura(LZ.x, LZ.y), LZ.y) + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))
	# Hasta la pared, por fuera
	var a := randf() * TAU
	var q := Vector3(clampf(cos(a) * 17.0, -14.6, 13.6), 0, clampf(sin(a) * 11.0, -8.6, 8.6))
	if absf(q.x) < 13.0 and absf(q.z) < 8.0:
		q.z = 8.6 * signf(q.z)
	var p := hospital.to_global(q)
	p.y = juego.mundo.altura(p.x, p.z)
	return p


func avanzar(delta: float) -> void:
	reloj += delta
	_llevo += delta * (Energia.K_TIEMPO / 60.0 + apura())
	for l in _fuegos:
		l.light_energy = 6.0 + sin(juego.clima.tiempo * 9.0 + l.global_position.x) + 0.7 * sin(juego.clima.tiempo * 23.0)
	batalla.avanzar(delta)
	cajas.avanzar(delta)
	_luz -= delta
	if _luz <= 0.0:
		_luz = 0.3
		hospital.alumbrar_piso(juego.jugador.camara_activa().global_position - Vector3(0, 1.4, 0))
		if is_instance_valid(juego.escuadra):
			juego.escuadra.cambiar_de_hora(juego.campana.es_noche() or fase >= Fase.EVACUA)
	if reloj > 1.0 and not _puestos_dados and is_instance_valid(juego.escuadra):
		_puestos_dados = true
		if not juego.escuadra.defiende and fase < Fase.FIN:
			juego.escuadra.defender(fase >= Fase.APAGON)
			juego.escuadra.decir(juego.escuadra._quien_habla(), "Cada uno a su puesto", true)
	match fase:
		Fase.LLEGADA:
			if reloj >= PREPARAS:
				_pasar(Fase.DIA)
		Fase.DIA:
			_surgir(delta)
			_en_las_paredes(delta)
			_ver_surtido()
			if a_salvo() == 0 and not _perdido:
				_perdido = true
				juego.hud.avisar("Se llevaron a todos: perdiste el hospital. Toca ABORTAR", Hud.LED, 9.0)
			if not _perdido and ((_quedan <= 0 and vivos() <= 1) or reloj >= DURA_DIA):
				_pasar(Fase.EVACUA)
		Fase.EVACUA:
			if reloj > 4.0 and not decidido:
				_preguntar()
			if reloj > 14.0:
				_surgir(delta)
				_evacuar(delta)
		Fase.APAGON:
			_surgir(delta)
			_pedir_luz(delta, 34.0, 48.0)
			if (_quedan <= 0 and vivos() <= 2) or reloj > DURA_APAGON:
				_pasar(Fase.SILENCIO)
		Fase.SILENCIO:
			_silencio(delta)



func _oleadas(_delta: float) -> void:
	pass                                      # aquí salen con _surgir


## Los que no llegaron a salir en una fase cuentan como retirados: el total siempre son 800.
func _pasar(nueva: Fase) -> void:
	if fase in [Fase.DIA, Fase.EVACUA, Fase.APAGON] and _quedan > 0:
		salieron += _quedan
	fase = nueva
	reloj = 0.0
	_quedan = VIENEN.get(nueva, 0)
	_saldra = 0.0
	Punto.guardar.call_deferred(juego)
	var p := juego.patrullas
	match nueva:
		Fase.DIA:
			en_marcha = true
			p.oleada = true
			p.meta_oleada = hospital.global_position
			juego.hud.avisar("Ya vienen: 640 de día y 160 de noche", Hud.LED, 5.0)
			juego.sonar(&"alerta", -12.0, 0.8)
		Fase.EVACUA:
			en_marcha = true
			p.oleada = true
			p.meta_oleada = hospital.global_position
			for g in p.guardias:
				if g.en_pie and g.lleva == null:
					g.huir(hospital.global_position, 60.0)
					g.oleada = false
			batalla.empezar()
			juego.charlie_bravo("Cae la noche. Sale el primer helicóptero por la gente: que no se acerquen a la pista")
		Fase.APAGON:
			hospital.apagar()
			juego.sonar(&"apagon", -6.0)
			juego.hud.avisar("Cortaron la luz", Hud.LED, 4.0)
			juego.charlie_bravo("Apagón en el hospital. Se acercan con linternas: ponte las gafas")
			for g in p.guardias:
				g.linterna = g.en_pie and randf() < 0.5
			if is_instance_valid(juego.escuadra) and juego.escuadra.defiende:
				juego.escuadra.defender(true)
		Fase.SILENCIO:
			p.oleada = false
			p.meta_oleada = Vector3.INF
			juego.hud.avisar("Silencio. Ya no viene nadie más, pero te están buscando", Hud.AMBAR, 6.0)
			juego.charlie_bravo("Quedan veinte dando vueltas al hospital. De a uno y en silencio")
			for g in p.guardias:
				if g.en_pie:
					_a_patrullar(g)
			juego.descubierto = false
		Fase.FIN:
			p.oleada = false
			p.meta_oleada = Vector3.INF
			salieron = total
			for g in p.guardias:
				if g.en_pie and not g.en_panico:
					g.huir(hospital.global_position, 60.0)
			batalla.calmar()
			if perdonado:
				juego.hud.avisar("Lo dejaste ir. Insignia: Leyenda Fantasma", Hud.DORADO, 8.0)
				juego.charlie_bravo("Va a contar lo que vio: la próxima vez patrullarán con miedo. %d de %d a salvo. Llama al helicóptero" % [a_salvo(), Hospital.CIVILES])
			else:
				juego.hud.avisar("Se acabó: 800 hombres. %d de %d a salvo. Llama al helicóptero" % [a_salvo(), Hospital.CIVILES], Colores.VERDE, 8.0)


func _ver_surtido() -> void:
	if menos() / SURTEN_CADA > _surtidos:
		_surtidos = menos() / SURTEN_CADA
		_surtir()
		Punto.guardar.call_deferred(juego)
		for c in cajas.lista:
			c.quedan = maxi(c.quedan, {&"curas": Cajas.VENDAS / 2, &"placas": Cajas.PLACAS / 2}.get(c.que, 0))
		juego.hud.avisar("Van %d de %d. Hay suministros nuevos en la planta baja" % [menos(), total], Hud.AMBAR, 5.0)


# --- Los que atacan -----------------------------------------------------------------------

## A qué distancia del hospital salen en cada fase.
func _anillo() -> Vector2:
	return {Fase.DIA: Vector2(150.0, 260.0), Fase.EVACUA: Vector2(170.0, 290.0), Fase.APAGON: Vector2(78.0, 128.0), Fase.SILENCIO: Vector2(48.0, 85.0)}.get(fase, Vector2(190, 330))


## Un sitio llano en ese anillo, cada grupo por un lado distinto y lejos de ti. De cerca, además, que no lo veas salir.
func por_donde() -> Vector3:
	var c := hospital.global_position
	var r := _anillo()
	var yo := juego.jugador.global_position
	var espacio := juego.get_world_3d().direct_space_state
	var de_lejos := fase in [Fase.DIA, Fase.EVACUA]
	var sirve := Vector3.INF
	for i in 24:
		_rumbo_ += 2.4 + randf_range(-0.4, 0.4)
		var p := c + Vector3(cos(_rumbo_), 0, sin(_rumbo_)) * randf_range(r.x, r.y)
		p.y = juego.mundo.altura(p.x, p.z)
		if p.distance_to(yo) < (90.0 if de_lejos else 60.0) or not juego.patrullas._cabe(PackedVector2Array([Vector2(p.x, p.z), Vector2(p.x + 3.0, p.z), Vector2(p.x - 2.0, p.z + 3.0)])):
			continue
		sirve = p
		if de_lejos or not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(juego.jugador.ojos(), p + Vector3(0, 1.4, 0), 1)).is_empty():
			return p
	return sirve


## De a dos o tres, sin pasar nunca del tope.
func _surgir(delta: float) -> void:
	_saldra -= delta
	if _saldra > 0.0 or _quedan <= 0:
		return
	_saldra = {Fase.DIA: 1.2, Fase.EVACUA: 3.4, Fase.APAGON: 3.2, Fase.SILENCIO: 1.0}.get(fase, 5.0) as float
	var cuantos := mini(mini(3, _quedan), tope() - vivos())
	if cuantos <= 0 or (fase == Fase.DIA and cuantos < 2 and _quedan > 2):
		return
	var p := por_donde()
	if p == Vector3.INF:
		return
	for i in cuantos:
		_nace(Vector2(p.x, p.z) + Vector2.from_angle(TAU * i / 3.0) * 3.2)


func _nace(c: Vector2) -> Guardia:
	var g := juego.patrullas._nuevo(PackedVector2Array([c, c + Vector2(8, 0), c + Vector2(4, 7)]), 700 + randi() % 5000)
	g.placa = fase != Fase.SILENCIO and randf() < 0.13
	g.rol = &"tirador" if fase in [Fase.DIA, Fase.EVACUA] and randf() < 0.17 else (&"lider" if randf() < 0.05 else &"fusilero")
	juego.patrullas.add_child(g)
	salieron += 1
	_quedan -= 1
	if fase == Fase.SILENCIO:
		_a_patrullar(g)
		return g
	g.oleada = true
	g.linterna = fase == Fase.APAGON and randf() < 0.55
	g.acudir(meta())
	return g


## Quien pasa un rato junto a la pared entra y se lleva a alguien. Si lo detienes antes de que se aleje, esa persona vuelve.
func _en_las_paredes(delta: float) -> void:
	for g in juego.patrullas.guardias:
		if not g.en_pie:
			if g.lleva != null:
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
		var hay := civiles.filter(func(c: Civil) -> bool: return c.visible)
		if hay.is_empty():
			continue
		var c: Civil = hay.pick_random()
		c.visible = false
		llevados += 1
		g.lleva = c
		g.huir(hospital.global_position, 90.0)
		juego.hud.avisar("¡Se llevan a alguien, al %s! Detenlo. A salvo: %d" % [Escuadra.rumbo_de(g.global_position - juego.jugador.global_position), a_salvo()], Hud.LED, 5.0)
		juego.sonar(&"alerta", -9.0)


## Te perdieron: dan vueltas al hospital, mirando con las linternas.
func _a_patrullar(g: Guardia) -> void:
	g.oleada = false
	g.corriendo = false
	var ruta := PackedVector2Array()
	var a0 := randf() * TAU
	var lado := 1.0 if randf() < 0.5 else -1.0
	var r := randf_range(0.0, 24.0)
	for q in 8:
		var a := a0 + lado * TAU * q / 8.0
		ruta.append(Hospital.LUGAR + Vector2(cos(a) * (25.0 + r), sin(a) * (21.0 + r)))
	g.ruta = ruta
	g._tramo = 0
	g._espera = 0.0
	g.sospecha = 0.0
	g.te_ve = false
	g.linterna = randf() < 0.6
	g.nervioso = maxf(g.nervioso, 1.15)
	g._pasar(Guardia.Estado.PATRULLA)


## Si nadie te ve, uno lanza una bengala cerca de donde te imaginan.
func _pedir_luz(delta: float, desde: float, hasta: float) -> void:
	_bengala -= delta
	if _bengala > 0.0 or vivos() == 0 or is_instance_valid(juego.patrullas.bengala):
		return
	if juego.patrullas.guardias.any(func(g: Guardia) -> bool: return g.en_pie and g.te_ve):
		_bengala = 6.0
		return
	_bengala = randf_range(desde, hasta)
	juego.patrullas._otra_bengala = 30.0
	var yo := juego.jugador.global_position
	juego.patrullas.lanzar_bengala(yo + Vector3(randf_range(-38, 38), 0, randf_range(-38, 38)))


func _silencio(delta: float) -> void:
	_surgir(delta)
	_pedir_luz(delta, 60.0, 85.0)
	if is_instance_valid(ultimo):
		if not ultimo.en_pie:
			_pasar(Fase.FIN)
		elif ultimo.global_position.distance_to(juego.jugador.global_position) > ESCAPA:
			perdonado = true
			ultimo.visible = false
			juego.patrullas._borrar.call_deferred(ultimo)
			ultimo = null
			_pasar(Fase.FIN)
		return
	if _quedan <= 0 and vivos() == 1:
		for g in juego.patrullas.guardias:
			if g.en_pie:
				_entra_en_panico(g)
		return
	if (_quedan <= 0 and vivos() == 0) or reloj > DURA_SILENCIO:
		_pasar(Fase.FIN)


## El último: suelta el fusil, grita y corre. Ya no dispara. Tú decides.
func _entra_en_panico(g: Guardia) -> void:
	ultimo = g
	g.en_panico = true
	g.linterna = false
	g.huir(juego.jugador.global_position, 240.0)
	juego.sonar(&"alerta", -12.0, 1.25)
	juego.hud.avisar("El último entró en pánico: soltó el fusil y corre. Si lo dejas ir, hablará de ti", Hud.AMBAR, 7.0)


# --- La evacuación --------------------------------------------------------------------------

func _preguntar() -> void:
	if juego.hud.hoja != &"" or juego.pantalla_mochila.visible or juego.en_escena():
		return
	decidido = true
	var hay: Array[StringName] = []
	if is_instance_valid(juego.escuadra):
		for rol: StringName in [&"medico_campo", &"operador_radio"]:
			if juego.escuadra.activo(rol) != null:
				hay.append(rol)
	var son := a_salvo()
	if hay.is_empty():
		juego.charlie_bravo("Vas sin escolta para la gente: los enfermeros los llevan. Tú cubre la pista")
		return
	if juego.jugador.con_lente():
		juego._cambiar_vista(Jugador.Vista.VALLE)
	var ops: Array = []
	if &"medico_campo" in hay:
		ops.append([&"escolta_medico", "MANDAR AL MÉDICO", "Suben más rápido. Te quedas sin él"])
	if &"operador_radio" in hay:
		ops.append([&"escolta_radio", "MANDAR AL DE LA RADIO", "Los vuelos vienen más seguido. Pierdes un fusil"])
	ops.append([&"escolta_nadie", "QUE SE QUEDEN CONMIGO", "La gente sale con los enfermeros, más despacio"])
	hoja_texto = ["CHARLIE BRAVO POR RADIO", "Hay %s que sacar. ¿Mandas a alguien a acompañar?" % ("una persona" if son == 1 else "%d personas" % son), ops]
	juego._abrir(&"pastores")


func responder(cual: StringName) -> void:
	juego._abrir(&"")
	var rol: StringName = {&"escolta_medico": &"medico_campo", &"escolta_radio": &"operador_radio"}.get(cual, &"")
	if rol == &"" or not is_instance_valid(juego.escuadra):
		juego.hud.avisar("Se quedan todos contigo", Hud.LETRA, 3.0)
		return
	escolta = juego.escuadra.activo(rol)
	if escolta == null:
		return
	escolta.de_escolta = true
	escolta.puesto = {}
	escolta.soltar_carga()
	escolta.soltar_cubierta()
	juego.escuadra.metas[rol] = _pie_de_rampa()
	escolta.nueva_meta()
	juego.escuadra.decir(rol, "Voy con ellos. Nos vemos en la base", true)


func _pie_de_rampa() -> Vector3:
	var p := hospital.to_global(Vector3(2.6, 0, Hospital.TAMANO.z * 0.5 + 6.0))
	return Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)


func _evacuar(delta: float) -> void:
	if vuelo != null:
		vuelo.avanzar(delta)
		if vuelo.paso == Vuelo.Paso.LISTO:
			vuelo.queue_free()
			vuelo = null
			_espera_vuelo = (12.0 if escolta != null and escolta.rol == &"operador_radio" else 22.0)
		return
	var adentro := civiles.filter(func(c: Civil) -> bool: return c.visible)
	if adentro.is_empty() or _viajes >= VIAJES:
		if not adentro.is_empty():
			juego.charlie_bravo("No pueden volver a aterrizar. Los que quedan bajan al sótano: ahí están a salvo")
			salvados += adentro.size()
			for c in adentro:
				c.visible = false
		_se_va_la_escolta()
		_pasar(Fase.APAGON)
		return
	_espera_vuelo -= delta
	if _espera_vuelo > 0.0:
		return
	_viajes += 1
	vuelo = Vuelo.new()
	vuelo.de = self
	add_child(vuelo)


func _se_va_la_escolta() -> void:
	if escolta == null or not is_instance_valid(escolta) or not is_instance_valid(juego.escuadra):
		return
	juego.escuadra.metas.erase(escolta.rol)
	juego.escuadra.gente.erase(escolta)
	escolta.queue_free()
	juego.charlie_bravo("Tu %s salió con ellos. Está bien" % (Escuadra.NOMBRE[escolta.rol] as String).to_lower())
