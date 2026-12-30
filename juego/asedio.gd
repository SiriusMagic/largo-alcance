class_name Asedio
extends Encargo
## La última guardia: el hospital de noche. Primero cubres la evacuación, después se corta la luz y atacan de cerca con linternas, y al
## final quedas con poca munición y unos pocos buscándote a oscuras. Nunca hay más de 8 a 12 activos: el resto de la guerra se oye y se ve
## a lo lejos, pero no está. La gente del hospital no es un blanco del juego: las balas no la tocan.

enum Fase { LLEGADA, EVACUA, APAGON, SILENCIO, FIN }

const A_LA_VEZ_AHORA: Array[int] = [8, 10, 11, 12]        ## según la dificultad
const PREPARAS := 40.0                    ## segundos antes del primer helicóptero
const LZ := Hospital.LUGAR + Vector2(26, 46)
const POR_VIAJE := 4
const VIAJES := 4                         ## tres bastan; el cuarto es por si uno se va con sitio
const VIENEN := {Fase.EVACUA: 26, Fase.APAGON: 32, Fase.SILENCIO: 10}
const DURA_APAGON := 250.0
const DURA_SILENCIO := 420.0
const ESCAPA := 165.0                     ## metros a los que el último ya se fue
const CARGADORES := 2                     ## con cuántos entras por arma; el resto espera en la base
const SUELTAS := 12

var hospital: Hospital
var civiles: Array[Civil] = []            ## los que esperan adentro
var a_salvo := 0                          ## los que ya salieron
var fase := Fase.LLEGADA
var reloj := 0.0                          ## segundos en esta fase
var escolta: Companero                    ## el que mandaste con ellos
var decidido := false
var ultimo: Guardia
var perdonado := false
var guardado: Array[Objeto] = []          ## tu munición de más: vuelve al depósito al terminar
var vuelo: Vuelo
var batalla: Batalla
var _quedan := 0                          ## por salir en esta fase
var _saldra := 0.0
var _contada := false
var _bengala := 30.0
var _caja: Inventario.Bulto
var _viajes := 0
var _espera_vuelo := 0.0
var _fuegos: Array[OmniLight3D] = []
var _dicho := {}


func _init() -> void:
	total = (VIENEN[Fase.EVACUA] as int) + (VIENEN[Fase.APAGON] as int) + (VIENEN[Fase.SILENCIO] as int)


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
	_ruinas()
	_marcar_pista()
	batalla = Batalla.new()
	batalla.juego = juego
	add_child(batalla)
	_caja = Inventario.Bulto.new()
	_caja.lugar = hospital.suministros
	_caja.mueble = &"suministros"
	juego.inventario.bultos.append(_caja)
	_surtir()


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
		var r: float = [15.0, 21.0, 30.0, 44.0][k % 4] + azar.randf_range(-1.5, 2.5)
		var c := Hospital.LUGAR + Vector2(cos(a) * (r + 5.0), sin(a) * r)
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
	for v: Vector3 in [Vector3(-8.6, 0, f - 1.2), Vector3(-4.6, 0, f - 1.2), Vector3(4.6, 0, f - 1.2), Vector3(8.6, 0, f - 1.2), Vector3(-3.4, 0, -f + 1.2), Vector3(1.2, 0, -f + 1.2), Vector3(7.2, 0, -f + 1.2), Vector3(-w + 1.2, 0, -3.4), Vector3(w - 1.2, 0, 3.0),
			Vector3(0.6, 0, f - 1.4), Vector3(-7.4, 9, f + 1.6), Vector3(5.8, 9, f + 1.6), Vector3(-w - 1.4, 9, -3.4)]:
		var afuera := v.y > 1.0
		var p := hospital.to_global(Vector3(v.x, 0.02, v.z))
		if afuera:
			p.y = juego.mundo.altura(p.x, p.z) + 0.02
		vidrios.append(p)
		for q in 18:
			var d := Vector2.from_angle(azar.randf() * TAU) * azar.randf_range(0.1, 1.15)
			var tam := azar.randf_range(0.03, 0.10)
			var y: float = p.y + 0.01 if not afuera else juego.mundo.altura(p.x + d.x, p.z + d.y) + 0.03
			m.poner(Molde.bloque(Vector3(tam, 0.008, tam * 0.7), 6.0), brillo, Transform3D(Basis(Vector3.UP, azar.randf() * TAU), Vector3(p.x + d.x, y, p.z + d.y)))
	m.en(self)
	for c: Vector2 in [Hospital.LUGAR + Vector2(-34, 14), Hospital.LUGAR + Vector2(30, -26)]:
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


## Lo poco que dejaron: con esto y lo que traes tienes que llegar al final.
func _surtir() -> void:
	var c := Contenedor.new("Suministros del hospital", 8, 6)
	for arma: StringName in [&"rifle", &"larga", &"pistola"]:
		var o := juego.inventario.cargado(arma)
		if o != null and o.caben() > 0:
			c.guardar(Objeto.nuevo(Objeto.BALAS[o.acepta()[0]].caja, mini(10, Objeto.CATALOGO[Objeto.BALAS[o.acepta()[0]].caja].max)))
	for k: Array in [[&"venda", 3], [&"torniquete", 1], [&"botiquin", 1], [&"placa_ceramica", 1], [&"granada_humo", 1], [&"bengala", 1], [&"pila_aa", 2], [&"botella", 1]]:
		c.guardar(Objeto.nuevo(k[0], k[1]).completar() if k[0] == &"botella" else Objeto.nuevo(k[0], k[1]))
	_caja.dentro = c
	c.buscado = true


## Munición contada: dos cargadores por arma y unas pocas sueltas. Lo demás no se pierde: espera en la base.
func contar_municion() -> void:
	if _contada:
		return
	_contada = true
	var inv := juego.inventario
	var llevas := {}
	var sueltas := {}
	var granadas := 0
	for o in inv.todo():
		if o.es_cargador():
			var de: StringName = o.acepta()[0]
			llevas[de] = llevas.get(de, 0) + 1
			if llevas[de] > CARGADORES:
				guardado.append(o)
		elif o.tipo_de_caja() != &"":
			var quedan: int = SUELTAS - (sueltas.get(o.tipo_de_caja(), 0) as int)
			sueltas[o.tipo_de_caja()] = (sueltas.get(o.tipo_de_caja(), 0) as int) + o.cantidad
			if quedan <= 0:
				guardado.append(o)
			elif o.cantidad > quedan:
				guardado.append(o.partir(o.cantidad - quedan))
		elif o.id == &"granada":
			granadas += o.cantidad
			if o.cantidad > 1:
				guardado.append(o.partir(o.cantidad - 1))
	for o in guardado:
		var c := inv.contenedor_de(o)
		if c != null:
			c.quitar(o)
	if not guardado.is_empty():
		juego.hud.avisar("Munición contada: %d cargadores por arma. El resto te espera en la base" % CARGADORES, Hud.AMBAR, 6.0)


## Al volver a la base, como sea que termine: tu munición de más al depósito, y la insignia si dejaste ir al último.
func al_volver(cumplio: bool) -> void:
	var c := juego.campana
	for o in guardado:
		while not c.deposito.guardar(o):
			c.deposito.alto += 5
	guardado.clear()
	if cumplio and perdonado:
		c.temor = true
		if not &"leyenda_fantasma" in c.insignias:
			c.insignias.append(&"leyenda_fantasma")


func bienvenida() -> String:
	return "Sube a la azotea o quédate tras los sacos: viene el helicóptero por la gente"


# --- Cómo va -----------------------------------------------------------------------------

func avance() -> Array:
	return [{Fase.LLEGADA: 0, Fase.EVACUA: 0, Fase.APAGON: 1, Fase.SILENCIO: 2, Fase.FIN: 3}[fase], 3, "fases"]


func parte_del_pago() -> float:
	return 0.4 + 0.6 * float(a_salvo) / Hospital.CIVILES


func guia() -> String:
	match fase:
		Fase.LLEGADA:
			return "Primer helicóptero en %d s: busca desde dónde cubrirlo" % ceili(PREPARAS - reloj)
		Fase.EVACUA:
			var que := "" if vuelo == null else {Vuelo.Paso.VIENE: "llega el helicóptero", Vuelo.Paso.POSADO: "están subiendo", Vuelo.Paso.SE_VA: "despega"}[vuelo.paso] as String
			return "Fase 1: cubre la evacuación • a salvo %d de %d%s" % [a_salvo, Hospital.CIVILES, " • " + que if que != "" else ""]
		Fase.APAGON:
			return "Fase 2: sin luz, atacan de cerca • quedan %d" % maxi(0, _quedan + vivos())
		Fase.SILENCIO:
			if is_instance_valid(ultimo) and ultimo.en_pie:
				return "El último suelta el fusil y corre: puedes dejarlo ir"
			var falta := maxf(0.0, DURA_SILENCIO - reloj)
			return "Fase 3: te buscan a oscuras • quedan %d • se retiran en %d:%02d" % [_quedan + vivos(), int(falta) / 60, int(falta) % 60]
	return ""


func tope() -> int:
	return A_LA_VEZ_AHORA[Dificultad.nivel()]


func meta() -> Vector3:
	if fase == Fase.EVACUA and vuelo != null and vuelo.paso == Vuelo.Paso.POSADO and randf() < 0.35:
		return Vector3(LZ.x, juego.mundo.altura(LZ.x, LZ.y), LZ.y) + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))
	var a := randf() * TAU
	return hospital.global_position + Vector3(cos(a) * 15.5, 0, sin(a) * 10.5)


func avanzar(delta: float) -> void:
	reloj += delta
	for l in _fuegos:
		l.light_energy = 6.0 + sin(juego.clima.tiempo * 9.0 + l.global_position.x) + 0.7 * sin(juego.clima.tiempo * 23.0)
	batalla.avanzar(delta)
	match fase:
		Fase.LLEGADA:
			contar_municion()
			if reloj > 6.0 and not decidido:
				_preguntar()
			if reloj >= PREPARAS:
				_pasar(Fase.EVACUA)
		Fase.EVACUA:
			_surgir(delta)
			_evacuar(delta)
		Fase.APAGON:
			_surgir(delta)
			_pedir_luz(delta, 34.0, 48.0)
			if (_quedan <= 0 and vivos() <= 2) or reloj > DURA_APAGON:
				_pasar(Fase.SILENCIO)
		Fase.SILENCIO:
			_silencio(delta)


func _pasar(nueva: Fase) -> void:
	fase = nueva
	reloj = 0.0
	_quedan = VIENEN.get(nueva, 0)
	_saldra = 0.0
	var p := juego.patrullas
	match nueva:
		Fase.EVACUA:
			p.oleada = true
			p.meta_oleada = hospital.global_position
			juego.charlie_bravo("Sale el primer helicóptero. Son doce: que no se acerquen a la pista")
		Fase.APAGON:
			hospital.apagar()
			juego.sonar(&"apagon", -6.0)
			juego.hud.avisar("Cortaron la luz", Hud.LED, 4.0)
			juego.charlie_bravo("Apagón en el hospital. Se acercan con linternas: ponte las gafas")
			for g in p.guardias:
				g.linterna = g.en_pie and randf() < 0.5
		Fase.SILENCIO:
			p.oleada = false
			p.meta_oleada = Vector3.INF
			juego.hud.avisar("Silencio. Ya no viene nadie más, pero te están buscando", Hud.AMBAR, 6.0)
			juego.charlie_bravo("No hay más munición para ti. Usa el cuchillo o el arma de un caído")
			for g in p.guardias:
				if g.en_pie:
					_a_patrullar(g)
			juego.descubierto = false
		Fase.FIN:
			p.oleada = false
			p.meta_oleada = Vector3.INF
			for g in p.guardias:
				if g.en_pie and not g.en_panico:
					g.huir(hospital.global_position, 60.0)
			batalla.calmar()
			if perdonado:
				juego.hud.avisar("Lo dejaste ir. Insignia: Leyenda Fantasma", Hud.DORADO, 8.0)
				juego.charlie_bravo("Va a contar lo que vio: la próxima vez patrullarán con miedo. %d de %d a salvo. Llama al helicóptero" % [a_salvo, Hospital.CIVILES])
			else:
				juego.hud.avisar("Terminó la noche. %d de %d a salvo. Llama al helicóptero" % [a_salvo, Hospital.CIVILES], Colores.VERDE, 8.0)


# --- Los que atacan -----------------------------------------------------------------------

## A qué distancia del hospital salen en cada fase.
func _anillo() -> Vector2:
	return {Fase.EVACUA: Vector2(190.0, 330.0), Fase.APAGON: Vector2(78.0, 128.0), Fase.SILENCIO: Vector2(45.0, 85.0)}.get(fase, Vector2(190, 330))


## Un sitio llano en ese anillo y a no menos de 60 m de ti. De cerca, además, que no lo veas salir.
func por_donde() -> Vector3:
	var c := hospital.global_position
	var r := _anillo()
	var yo := juego.jugador.global_position
	var espacio := juego.get_world_3d().direct_space_state
	var sirve := Vector3.INF
	for i in 30:
		var a := randf() * TAU
		var p := c + Vector3(cos(a), 0, sin(a)) * randf_range(r.x, r.y)
		p.y = juego.mundo.altura(p.x, p.z)
		if p.distance_to(yo) < (90.0 if fase == Fase.EVACUA else 60.0) or not juego.patrullas._cabe(PackedVector2Array([Vector2(p.x, p.z), Vector2(p.x + 3.0, p.z), Vector2(p.x - 2.0, p.z + 3.0)])):
			continue
		sirve = p
		if fase == Fase.EVACUA or not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(juego.jugador.ojos(), p + Vector3(0, 1.4, 0), 1)).is_empty():
			return p
	return sirve


## De a dos o tres, sin pasar nunca del tope.
func _surgir(delta: float) -> void:
	_saldra -= delta
	if _saldra > 0.0 or _quedan <= 0:
		return
	_saldra = {Fase.EVACUA: 5.5, Fase.APAGON: 3.6, Fase.SILENCIO: 1.0}.get(fase, 5.0) as float
	var cuantos := mini(mini(3 if fase != Fase.EVACUA else 2, _quedan), tope() - vivos())
	if cuantos <= 0:
		return
	var p := por_donde()
	if p == Vector3.INF:
		return
	for i in cuantos:
		_nace(Vector2(p.x, p.z) + Vector2.from_angle(TAU * i / 3.0) * 3.2)


func _nace(c: Vector2) -> Guardia:
	var g := juego.patrullas._nuevo(PackedVector2Array([c, c + Vector2(8, 0), c + Vector2(4, 7)]), 700 + randi() % 5000)
	g.placa = fase != Fase.SILENCIO and randf() < 0.12
	g.rol = &"tirador" if fase == Fase.EVACUA and randf() < 0.16 else (&"lider" if randf() < 0.06 else &"fusilero")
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


## Te perdieron: dan vueltas al hospital, mirando con las linternas.
func _a_patrullar(g: Guardia) -> void:
	g.oleada = false
	g.corriendo = false
	var ruta := PackedVector2Array()
	var a0 := randf() * TAU
	var lado := 1.0 if randf() < 0.5 else -1.0
	var r := randf_range(0.0, 26.0)
	for q in 6:
		var a := a0 + lado * TAU * q / 6.0
		ruta.append(Hospital.LUGAR + Vector2(cos(a) * (17.0 + r), sin(a) * (12.5 + r)))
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
	if hay.is_empty():
		juego.charlie_bravo("Vas sin escolta para la gente: los enfermeros los llevan. Tú cubre la pista")
		return
	if juego.jugador.con_lente():
		juego._cambiar_vista(Jugador.Vista.VALLE)
	var ops: Array = []
	if &"medico_campo" in hay:
		ops.append([&"escolta_medico", "MANDAR AL MÉDICO", "Suben más rápido. Te quedas sin quien te cure"])
	if &"operador_radio" in hay:
		ops.append([&"escolta_radio", "MANDAR AL DE LA RADIO", "Los vuelos vienen más seguido. Pierdes un fusil"])
	ops.append([&"escolta_nadie", "QUE SE QUEDEN CONMIGO", "La gente sale con los enfermeros, más despacio"])
	hoja_texto = ["CHARLIE BRAVO POR RADIO", "Hay doce personas que sacar. ¿Mandas a alguien a acompañarlas?", ops]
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
	juego.escuadra.metas[rol] = _pie_de_rampa()
	escolta.nueva_meta()
	juego.escuadra.decir(rol, "Voy con ellos. Nos vemos en la base", true)


func _pie_de_rampa() -> Vector3:
	var p := hospital.to_global(Vector3(2.6, 0, Hospital.TAMANO.z * 0.5 + 9.0))
	return Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)


func _evacuar(delta: float) -> void:
	if vuelo != null:
		vuelo.avanzar(delta)
		if vuelo.paso == Vuelo.Paso.LISTO:
			vuelo.queue_free()
			vuelo = null
			_espera_vuelo = (14.0 if escolta != null and escolta.rol == &"operador_radio" else 24.0)
		return
	if civiles.is_empty() or _viajes >= VIAJES:
		if not civiles.is_empty():
			juego.charlie_bravo("No pueden volver a aterrizar. Los que quedan bajan al sótano: ahí están a salvo")
			for c in civiles:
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


## Un viaje: baja, suben cuatro y se va. Si le tiran mucho, despega con los que haya.
class Vuelo extends Node3D:
	enum Paso { VIENE, POSADO, SE_VA, LISTO }
	const LLEGA := 17.0
	const AGUARDA := 58.0

	var de: Asedio
	var paso := Paso.VIENE
	var t := 0.0
	var aguanta := 100.0
	var heli := Helicoptero.new()
	var gente: Array[Civil] = []
	var subieron := 0
	var _faro := OmniLight3D.new()
	var _lugar := Vector3.ZERO
	var _saldran := 0.0
	var _tiros := 0.0
	var _dicho := false

	func _ready() -> void:
		_lugar = Vector3(LZ.x, de.juego.mundo.altura(LZ.x, LZ.y), LZ.y)
		add_child(heli)
		# El faro de aterrizaje: alumbra la pista, y también a los que suben
		_faro.light_color = Color(1.0, 0.93, 0.78)
		_faro.omni_range = 30.0
		_faro.omni_attenuation = 0.9
		_faro.position = Vector3(0, 5.2, -3.0)
		heli.add_child(_faro)
		_poner(0.0)

	func _poner(delta: float) -> void:
		var p := _lugar
		match paso:
			Paso.VIENE:
				var k := pow(1.0 - clampf(t / LLEGA, 0.0, 1.0), 2.0)
				p += Vector3(40.0 * k, 85.0 * pow(1.0 - clampf(t / LLEGA, 0.0, 1.0), 1.6), 620.0 * k)
				heli.rotation = Vector3(0.14 * smoothstep(0.4, 0.8, t / LLEGA) * (1.0 - smoothstep(0.88, 1.0, t / LLEGA)), 0.08 * k, 0.04 * sin(t * 1.7) * k)
			Paso.POSADO:
				heli.rotation = Vector3.ZERO
			_:
				var s := maxf(0.0, t - 0.6)
				p += Vector3(-22.0 * smoothstep(1.0, 8.0, s) * s * 0.4, 3.4 * pow(s, 1.25), 1.9 * pow(maxf(0.0, s - 2.0), 2.1))
				heli.rotation = Vector3(-0.18 * smoothstep(1.4, 4.0, s), PI * smoothstep(1.2, 5.0, s), 0.18 * sin(PI * smoothstep(1.2, 5.0, s)))
		heli.position = p
		_faro.light_energy = 2.6 * clampf(1.0 - (p.y - _lugar.y) / 45.0, 0.0, 1.0)
		heli.girar(delta, de.juego.mundo.altura(p.x, p.z))
		heli.oir(de.juego.jugador.global_position, delta)

	func _cambia(a: Paso) -> void:
		paso = a
		t = 0.0

	func avanzar(delta: float) -> void:
		t += delta
		_poner(delta)
		_caminan(delta)
		match paso:
			Paso.VIENE:
				# Salen un poco antes de que toque el suelo
				if t > LLEGA - 9.0:
					_sacar(delta)
				if t >= LLEGA:
					_cambia(Paso.POSADO)
					de.juego.hud.avisar("En tierra: cubre a la gente mientras sube", Colores.VERDE, 4.0)
			Paso.POSADO:
				_sacar(delta)
				_le_tiran(delta)
				if (gente.is_empty() and subieron > 0) or t > AGUARDA or aguanta <= 0.0:
					_despega()
			Paso.SE_VA:
				if t > 13.0:
					_cambia(Paso.LISTO)

	## Uno tras otro salen por la puerta. Los que esperaban acostados salen a pie con un enfermero: aquí nadie se queda atrás.
	func _sacar(delta: float) -> void:
		_saldran -= delta
		if _saldran > 0.0 or gente.size() + subieron >= POR_VIAJE or de.civiles.is_empty():
			return
		_saldran = 1.6 if de.escolta != null else 2.4
		var adentro: Civil = de.civiles.pop_back()
		adentro.visible = false
		var c := Civil.new()
		c.mundo = de.juego.mundo
		c.variante = adentro.variante
		c.nino = adentro.nino
		c.rapidez = 3.3 if de.escolta != null and de.escolta.rol == &"medico_campo" else (2.8 if de.escolta != null else 2.4)
		c.position = de.hospital.to_global(Vector3(randf_range(-0.6, 0.6), 0, Hospital.TAMANO.z * 0.5 - 1.6))
		c.rotation.y = PI
		add_child(c)
		gente.append(c)
		adentro.queue_free()

	func _caminan(delta: float) -> void:
		var h := de.hospital
		var f := Hospital.TAMANO.z * 0.5
		for c: Civil in gente.duplicate():
			var l := h.to_local(c.global_position)
			var fin := f + 8.6
			if l.z < fin:
				# Por la rampa, derecho: el piso del hospital está más alto que el terreno
				l.z += c.rapidez * delta
				var abajo := h.to_global(Vector3(l.x, 0, fin))
				var y: float = lerpf(h.losa, de.juego.mundo.altura(abajo.x, abajo.z), clampf((l.z - f) / 8.0, 0.0, 1.0))
				var p := h.to_global(l)
				c.global_position = Vector3(p.x, maxf(y, de.juego.mundo.altura(p.x, p.z)), p.z)
				c.rotation.y = lerp_angle(c.rotation.y, PI, 0.2)
				c._mostrar(c.rapidez, delta)
				continue
			if paso == Paso.SE_VA:
				# No alcanzó a subir: vuelve adentro y sale en el próximo
				gente.erase(c)
				_regresa(c)
				continue
			c.a_donde = _lugar + Vector3(2.6 if c.variante % 2 == 0 else -2.6, 0, -0.6)
			c.avanzar(delta)
			if paso == Paso.POSADO and Vector2(c.global_position.x - _lugar.x, c.global_position.z - _lugar.z).length() < 4.2:
				gente.erase(c)
				c.queue_free()
				subieron += 1
				de.a_salvo += 1

	func _regresa(c: Civil) -> void:
		var otro := Civil.new()
		otro.mundo = de.juego.mundo
		otro.variante = c.variante
		otro.nino = c.nino
		otro.de_lejos = true
		otro.position = de.hospital.to_global(Vector3(randf_range(-4, 4), 0, 1.0))
		de.add_child(otro)
		de.civiles.append(otro)
		c.queue_free()

	func _le_tiran(delta: float) -> void:
		_tiros -= delta
		if _tiros > 0.0:
			return
		_tiros = 1.0
		var tiran := de.juego.patrullas.tiran_al_helicoptero(heli.global_position + Vector3(0, 2.4, 0))
		if tiran.is_empty():
			return
		aguanta -= 2.6 * tiran.size()
		de.juego.sonar(&"disparo", -10.0 - tiran[0].global_position.distance_to(de.juego.jugador.global_position) / 22.0, 1.35)
		if not _dicho:
			_dicho = true
			de.juego.hud.avisar("Le tiran al helicóptero: cubre la pista", Hud.LED, 4.0)

	func _despega() -> void:
		_cambia(Paso.SE_VA)
		if aguanta <= 0.0:
			de.juego.charlie_bravo("Mucho fuego en la pista: despega con %d a bordo" % subieron)
		else:
			de.juego.charlie_bravo("%s a bordo. Despega" % ("Uno" if subieron == 1 else "%d" % subieron))


## La guerra de al lado: trazadoras que cruzan el cielo, resplandores en el horizonte y el rumor del combate. No hay nadie ahí.
class Batalla extends Node3D:
	const CUANTAS := 14
	var juego: Principal
	var _trazas: Array[Dictionary] = []
	var _malla := MultiMeshInstance3D.new()
	var _luz := MeshInstance3D.new()
	var _voz: AudioStreamPlayer
	var _rafaga := 2.0
	var _quedan := 0
	var _de := Vector3.ZERO
	var _va := Vector3.ZERO
	var _reloj := 0.0
	var _brillo := 0.0
	var _prox := 4.0
	var _fuerte := 1.0

	func _ready() -> void:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = BoxMesh.new()
		(multi.mesh as BoxMesh).size = Vector3(0.35, 0.35, 13.0)
		multi.instance_count = CUANTAS
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.62, 0.28)
		m.disable_fog = true
		_malla.multimesh = multi
		_malla.material_override = m
		_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_malla.custom_aabb = AABB(Vector3(-3000, -500, -3000), Vector3(6000, 2500, 6000))
		add_child(_malla)
		for i in CUANTAS:
			_trazas.append({"vive": 0.0, "p": Vector3.ZERO, "v": Vector3.ZERO})
			multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		var q := QuadMesh.new()
		q.size = Vector2(520, 190)
		_luz.mesh = q
		var b := StandardMaterial3D.new()
		b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		b.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		b.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		b.disable_fog = true
		b.albedo_texture = Helicoptero._nube()
		b.albedo_color = Color(1.0, 0.55, 0.22, 0.0)
		_luz.material_override = b
		_luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_luz)
		var s := (load("res://sonidos/combate_lejos.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		_voz = AudioStreamPlayer.new()
		_voz.stream = s
		_voz.bus = &"Ambiente"
		_voz.volume_db = -60.0
		add_child(_voz)
		_voz.play()

	func calmar() -> void:
		_fuerte = 0.0

	func avanzar(delta: float) -> void:
		_voz.volume_db = move_toward(_voz.volume_db, -60.0 if _fuerte <= 0.0 else -19.0, delta * 12.0)
		_rafaga -= delta
		if _rafaga <= 0.0 and _fuerte > 0.0:
			_rafaga = randf_range(1.6, 5.5)
			_quedan = randi_range(3, 7)
			var a := randf() * TAU
			var c := juego.jugador.global_position
			_de = c + Vector3(cos(a), 0, sin(a)) * randf_range(520.0, 820.0)
			_de.y = juego.mundo.altura(_de.x, _de.z) + 3.0
			_va = Vector3(randf_range(-1, 1), randf_range(0.10, 0.42), randf_range(-1, 1)).normalized() * 260.0
		_reloj -= delta
		if _quedan > 0 and _reloj <= 0.0:
			_reloj = 0.11
			_quedan -= 1
			for t in _trazas:
				if t.vive <= 0.0:
					t.vive = 2.6
					t.p = _de
					t.v = _va + Vector3(randf_range(-6, 6), randf_range(-5, 5), randf_range(-6, 6))
					break
		for i in CUANTAS:
			var t := _trazas[i]
			if t.vive <= 0.0:
				continue
			t.vive -= delta
			t.v += Vector3(0, -9.0, 0) * delta
			t.p += (t.v as Vector3) * delta
			_malla.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO) if t.vive <= 0.0 else Transform3D(Basis.looking_at((t.v as Vector3).normalized()), t.p))
		_prox -= delta
		if _prox <= 0.0 and _fuerte > 0.0:
			_prox = randf_range(5.0, 14.0)
			_brillo = randf_range(0.5, 1.0)
			var a := randf() * TAU
			_luz.global_position = juego.jugador.global_position + Vector3(cos(a), 0, sin(a)) * 1500.0 + Vector3(0, 60, 0)
		_brillo = move_toward(_brillo, 0.0, delta * 1.5)
		_luz.visible = _brillo > 0.01
		(_luz.material_override as StandardMaterial3D).albedo_color.a = _brillo * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.05))
