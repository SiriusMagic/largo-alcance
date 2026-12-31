class_name Identificar
extends Encargo
## Reconocer a un hombre por su foto, entre otros que se le parecen, desde un puesto fijo. Sirve a dos misiones: la aldea del valle y la finca.
## Nada lo señala en la pantalla: lo encuentras tú, lo sostienes un par de segundos en la mira y el observador confirma o descarta por radio.

const PUESTO_DEL_VALLE := Vector2(-531, 487)
const RECOGIDA_DEL_VALLE := Vector2(-560, 548)
const ALDEA := Vector2(-190, 120)
const SOSTIENE := 2.2                     ## segundos en la mira para que el observador se pronuncie
const CERCA_DE_LA_BALA := 45.0
const TARDA_LA_FOTO := 0.4
const FALLOS := {&"civil": ["Le diste a un civil.", "Mira bien quién es antes de tirar."], &"escapo": ["El buscado escapó.", "Espera a que confirme el observador y tira una sola vez."]}

static var semilla := 0                   ## para las pruebas: siempre la misma partida. En 0, al azar

var mapa := &"valle"
var datos := {}                           ## el buscado: nombre, señas y aspecto
var buscado: Vecino
var vecinos: Array[Vecino] = []
var ruina: Ruina
var tronera: Ruina.Tronera
var observador := Telescopista.new()
var foto := FotoPapel.new()
var camioneta: Camioneta
var puertas: Array[Dictionary] = []       ## las casas que se ven desde el puesto, con nombre
var alarma := false
var confirmado := false                   ## el observador ya dijo cuál es
var fallo := &""                          ## por qué se perdió
var _azar := RandomNumberGenerator.new()
var _sigue: Vecino                        ## a quién sigue el telescopio
var _reloj_radio := 3.0
var _reloj_sigue := 0.0
var _reloj_detalle := 0.0
var _dicho := {}                          ## vecino -> cuándo habló de él por última vez
var _t := 0.0
var _termina := -1.0
var _telon: ColorRect
# La foto de cerca
var _camara := Camera3D.new()
var _acerca := 0.0
var _mirando := false
var _con_lente := false
var _parecidos := 0


func _init() -> void:
	total = 0


# --- Armar la escena ---------------------------------------------------------------------------

func desplegar(p: Patrullas) -> void:
	if semilla == 0:
		_azar.randomize()
	else:
		_azar.seed = semilla
	mapa = &"selva" if Selva.con_finca else &"valle"
	datos = GenteDelLugar.BUSCADO[mapa]
	var sitio := Selva.POSTE if mapa == &"selva" else PUESTO_DEL_VALLE
	for r in juego.mundo.ruinas:
		if ruina == null or Vector2(r.position.x, r.position.z).distance_to(sitio) < Vector2(ruina.position.x, ruina.position.z).distance_to(sitio):
			ruina = r
	tronera = ruina.troneras[0]
	if mapa == &"valle":
		tronera.alza = 0.29              # la aldea queda 50 m más abajo: las patas del bípode van largas
	juego.mundo.lente_entero = Vector2(640, 420)      # el puesto domina todo el valle: más allá de la aldea bastan los de lejos
	_poner_el_puesto()
	_elegir_puertas(p)
	_poblar(p)
	_guardias(p)


## Tú detrás del boquete, el observador a tu derecha y la foto en la repisa, a la izquierda del bípode.
func _poner_el_puesto() -> void:
	var j := juego.jugador
	j.global_position = desde_el_boquete(-0.18, 1.42)
	j.velocity = Vector3.ZERO
	j.postura = Jugador.Postura.DE_PIE
	_inicio_mira()
	juego._inicio = j.position
	observador.juego = juego
	observador.repisa = tronera.repisa
	add_child(observador)
	observador.global_position = desde_el_boquete(0.74, 0.98)
	observador.global_rotation.y = atan2(-tronera.sale.x, -tronera.sale.y)
	observador._rumbo = observador.global_rotation.y
	foto.juego = juego
	foto.aspecto = datos.aspecto
	add_child(foto)
	var rumbo := atan2(-tronera.sale.x, -tronera.sale.y)
	foto.global_transform = Transform3D(Basis(Vector3.UP, rumbo + 0.22), desde_el_boquete(-0.50, 0.34) + Vector3(0, tronera.repisa + 0.018, 0))
	_camara.near = 0.03
	_camara.far = 6000.0
	_camara.fov = 46.0
	add_child(_camara)


## Un punto del cuarto: `lado` metros a la derecha del centro del boquete y `hondo` hacia adentro.
func desde_el_boquete(lado: float, hondo: float) -> Vector3:
	var derecha := Vector2(-tronera.sale.y, tronera.sale.x)
	var p := Vector2(tronera.centro.x, tronera.centro.z) - tronera.sale * hondo + derecha * lado
	return Vector3(p.x, tronera.centro.y, p.y)


func _inicio_mira() -> void:
	var o := Operaciones.objetivo(juego.campana.operacion)
	juego.jugador.mirar_a(Vector3(o.x, juego.mundo.altura(o.x, o.y) + 1.2, o.y))


## Solo cuentan las casas cuya puerta se ve desde el puesto. Cada una recibe el nombre con que la llama el observador.
func _elegir_puertas(p: Patrullas) -> void:
	var de := _ojo_del_puesto()
	for k in juego.mundo.puertas:
		var fuera: Vector2 = k.p + k.sale * Vecino.AFUERA
		if fuera.distance_to(Operaciones.objetivo(juego.campana.operacion)) > 150.0 or not _se_ve(de, fuera):
			continue
		var suya: Dictionary = k.duplicate()
		suya.plazas = [] as Array[Vector2]
		if k.has("casa"):
			(k.casa as Casa).llave = &""
			(k.casa as Casa).mover_puerta(true, true)
		var lado := Vector2(-(k.sale as Vector2).y, (k.sale as Vector2).x)
		for lejos: float in [5.0, 6.5, 8.0]:
			for x: float in [0.0, -3.5, 3.5, -6.0, 6.0]:
				var q: Vector2 = k.p + k.sale * lejos + lado * x
				if _se_ve(de, q) and p._cabe(PackedVector2Array([q])):
					suya.plazas.append(q)
		if not suya.plazas.is_empty():
			puertas.append(suya)
	_nombrar_casas(de)


func _ojo_del_puesto() -> Vector3:
	return desde_el_boquete(-0.18, 1.45) + Vector3(0, tronera.repisa + tronera.alza, 0)


func _se_ve(de: Vector3, q: Vector2) -> bool:
	return juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, Vector3(q.x, juego.mundo.altura(q.x, q.y) + 1.1, q.y), 1)).is_empty()


func _nombrar_casas(de: Vector3) -> void:
	var libres := puertas.filter(func(k: Dictionary) -> bool: return not k.has("nombre"))
	var derecha := Vector2(-tronera.sale.y, tronera.sale.x)
	var yo := Vector2(de.x, de.z)
	var pozo := juego.mundo._sitio_del_pozo
	for regla: Array in [["la casa más alta", func(k: Dictionary) -> float: return k.alto], ["la casa del pozo", func(k: Dictionary) -> float: return -(k.centro as Vector2).distance_to(pozo)],
			["la casa de la izquierda", func(k: Dictionary) -> float: return -((k.centro as Vector2) - yo).normalized().dot(derecha)], ["la casa de la derecha", func(k: Dictionary) -> float: return ((k.centro as Vector2) - yo).normalized().dot(derecha)],
			["la primera casa", func(k: Dictionary) -> float: return -(k.centro as Vector2).distance_to(yo)], ["la casa del fondo", func(k: Dictionary) -> float: return (k.centro as Vector2).distance_to(yo)],
			["la casa ancha", func(k: Dictionary) -> float: return k.ancho]]:
		if libres.is_empty():
			return
		var mejor: Dictionary = libres[0]
		for k: Dictionary in libres:
			if (regla[1] as Callable).call(k) > (regla[1] as Callable).call(mejor):
				mejor = k
		mejor.nombre = regla[0]
		libres.erase(mejor)
	for k: Dictionary in libres:
		k.nombre = "la casa del medio"


## El buscado, dos o tres parecidos y la gente del lugar. Las casas y los tiempos cambian en cada partida.
func _poblar(p: Patrullas) -> void:
	var orden := range(puertas.size())
	_mezclar(orden)
	var parecidos: Array = GenteDelLugar.PARECIDOS[mapa].duplicate()
	if _azar.randf() < 0.5:
		parecidos.resize(2)              # los dos primeros salen siempre
	_parecidos = parecidos.size()
	buscado = _vecino({"aspecto": datos.aspecto, "sena": datos.sena}, &"buscado", 700)
	buscado.puertas = _dos_casas(orden[0])
	buscado.huye_por = _salida()
	buscado.espera_al_final = mapa == &"selva"
	for i in parecidos.size():
		var v := _vecino(parecidos[i], &"parecido", 710 + i)
		v.puertas = _dos_casas(orden[(i + 1) % orden.size()])
	var civiles: Array = GenteDelLugar.CIVILES[mapa].duplicate()
	_mezclar(civiles)
	for i in civiles.size():
		var v := _vecino({"aspecto": civiles[i]}, &"civil", 730 + i)
		v.puertas = _dos_casas(orden[_azar.randi() % orden.size()])
		v.a_la_vista = Vector2(35.0, 80.0)
		v.escondido_por = Vector2(8.0, 25.0)
		for k in puertas:
			v.plazas.append_array(k.plazas)
	# Uno de los parecidos ya está afuera al empezar; el buscado tarda un poco
	var turno := 4.0
	for v in vecinos:
		add_child(v)
		if v.papel == &"civil":
			if _azar.randf() < 0.7:
				v.empezar_afuera(v.plazas[_azar.randi() % v.plazas.size()])
			else:
				v.empezar_adentro(0, _azar.randf_range(4.0, 20.0))
		elif v.papel == &"parecido":
			v.empezar_adentro(0, turno)
			turno += _azar.randf_range(7.0, 11.0)
		else:
			v.empezar_adentro(0, _azar.randf_range(9.0, 20.0))
		v.armar()
		v.cambio.connect(_al_cambiar)
		v.cayo.connect(_al_caer)
	if mapa == &"selva":
		camioneta = Camioneta.new()
		camioneta.juego = juego
		camioneta.sitio = Selva.CAMIONETA_FINCA
		camioneta.ruta_libre = Selva.SALIDA_FINCA.duplicate()
		add_child(camioneta)
		camioneta.llego.connect(func() -> void: _escapo())
		camioneta.se_paro.connect(_se_quedo_la_camioneta)


func _mezclar(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var k := _azar.randi() % (i + 1)
		var x: Variant = a[i]
		a[i] = a[k]
		a[k] = x


func _vecino(ficha: Dictionary, papel: StringName, n: int) -> Vecino:
	var v := Vecino.new()
	v.mundo = juego.mundo
	v.jugador = juego.jugador
	v.papel = papel
	v.ficha = ficha
	v.preparar(PackedVector2Array([Vector2.ZERO]), n)
	v._azar.seed = _azar.randi()
	v.variante = n
	vecinos.append(v)
	return v


## Esa casa y la que le queda más cerca.
func _dos_casas(cual: int) -> Array[Dictionary]:
	var una := puertas[cual]
	var otras := puertas.filter(func(k: Dictionary) -> bool: return k != una)
	otras.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.p as Vector2).distance_squared_to(una.p) < (b.p as Vector2).distance_squared_to(una.p))
	var lista: Array[Dictionary] = [una]
	if not otras.is_empty():
		lista.append(otras[0])
	return lista


## Por dónde se va: en el valle, a pie por el camino hacia el norte; en la finca, a la camioneta.
func _salida() -> Array[Vector2]:
	if mapa == &"selva":
		return [Selva.CAMIONETA_FINCA + Vector2(-2.2, 0.4)]
	var por: Array[Vector2] = []
	for z: float in [70.0, 10.0, -50.0, -110.0]:
		por.append(Vector2(Mundo.camino(z) + 3.0, z))
	return por


## La escolta ronda donde se para el buscado; los demás dan vueltas por fuera.
func _guardias(p: Patrullas) -> void:
	var rutas: Array[PackedVector2Array] = []
	var escoltas := 2 if mapa == &"selva" else 1
	var c: Vector2 = buscado.puertas[0].p + buscado.puertas[0].sale * 5.0
	for i in escoltas:
		var vuelta := PackedVector2Array()
		for q in 4:
			var r := c + Vector2.from_angle(TAU * q / 4.0 + i * PI) * 3.6
			if p._cabe(PackedVector2Array([r])):
				vuelta.append(r)
		if vuelta.is_empty():
			vuelta.append(buscado.puertas[0].plazas[0])
		rutas.append(vuelta)
	var medio := Operaciones.objetivo(juego.campana.operacion)
	for i in 4:
		var vuelta := PackedVector2Array()
		var radio := (50.0 if mapa == &"selva" else 88.0) + (i % 2) * 9.0
		for q in 7:
			var a := TAU * (q / 7.0 + i / 4.0) * (1.0 if i % 2 == 0 else -1.0)
			vuelta.append(medio + Vector2(cos(a), sin(a) * (0.9 if mapa == &"selva" else 1.15)) * radio)
		rutas.append(vuelta)
	for i in rutas.size():
		var g := p._nuevo(rutas[i], 31 + i)
		g.de_selva = mapa == &"selva"
		g.rol = &"lider" if i == 0 else (&"tirador" if i == 3 else &"fusilero")
		p.add_child(g)
		g.cayo.connect(func(_g: Guardia) -> void: alarmar("Vieron caer a uno: el buscado corre"))
		if i < escoltas:
			g._tramo = i


func hombres() -> int:
	return vecinos.size() + juego.patrullas.guardias.size()


# --- Lo que lee la partida ----------------------------------------------------------------------

func avance() -> Array:
	return [1 if buscado != null and not buscado.en_pie else 0, 1, "objetivo"]


func bienvenida() -> String:
	return "Busca a %s. Su foto está en la repisa" % datos.nombre


func guia() -> String:
	if fallo != &"":
		return ""
	if alarma:
		return "¡Se va! Alcánzalo antes de que salga" if buscado.hace != Vecino.Hace.SUBIDO else "¡Se va en la camioneta! Dale al motor"
	if confirmado:
		return "Confirmado: %s está adentro. Espera que salga" % datos.nombre if buscado.adentro() else "Confirmado: está %s" % donde_esta(buscado)
	return "Busca a %s: sostén la mira 2 s en alguien y el observador te dice" % datos.nombre


func parte_del_pago() -> float:
	return 1.0 if fallo == &"" else 0.0


# --- Cada cuadro ----------------------------------------------------------------------------------

func avanzar(delta: float) -> void:
	_t += delta
	_ver_la_foto(delta)
	if _termina > 0.0:
		_termina -= delta
		if _termina <= 0.0:
			juego.fallar()
		return
	for v in vecinos:
		v.avanzar(delta)
	_reloj_detalle -= delta
	if _reloj_detalle <= 0.0:
		_reloj_detalle = 0.2
		_detallar()
	if fallo != &"" or not buscado.en_pie:
		observador.avanzar(delta)
		return
	_sostener(delta)
	_observar(delta)
	if not alarma and juego.descubierto:
		alarmar("Te descubrieron: el buscado corre")


## Los vecinos van primero en el cupo de modelos finos, pero solo si se ven grandes.
func _detallar() -> void:
	var j := juego.jugador
	var camara := j.camara_activa()
	var campo := j.campo() if j.con_lente() else deg_to_rad(camara.fov)
	var por_metro := 1080.0 / (2.0 * tan(campo * 0.5))
	for v in vecinos:
		var d := camara.global_position.distance_to(v.global_position)
		var se_ve := v.afuera() and (camara.is_position_in_frustum(v.global_position + Vector3.UP) or camara.is_position_in_frustum(v.global_position + Vector3(0, 1.8, 0)))
		v.detallar(1.8 * por_metro / maxf(d, 0.5), se_ve)


## Cuánto lleva la mira sobre alguien. Al cumplirse, el observador se pronuncia, si él también lo ve.
func _sostener(delta: float) -> void:
	var j := juego.jugador
	var quien: Vecino = null
	if j.con_lente():
		var ojo := j.ojos()
		var menor := INF
		for v in vecinos:
			if not v.afuera():
				continue
			var a := v.centro() - ojo
			var angulo := j.direccion().angle_to(a)
			if angulo < 1.0 / maxf(a.length(), 1.0) + 0.0004 and angulo < menor:
				menor = angulo
				quien = v
		if quien != null and not observador_ve_desde(ojo, quien):
			quien = null
	for v in vecinos:
		v.mirado = v.mirado + delta if v == quien else maxf(0.0, v.mirado - delta * 2.0)
	if quien == null or quien.mirado < SOSTIENE:
		return
	if quien.juzgado and _t - (_dicho.get(quien, -99.0) as float) < 9.0:
		quien.mirado = SOSTIENE
		return
	if not observador.ve(quien.centro()):
		if _t - (_dicho.get(&"no_ve", -99.0) as float) > 8.0:
			_dicho[&"no_ve"] = _t
			decir("Desde aquí no lo veo. Espera a que se mueva", true)
		quien.mirado = SOSTIENE * 0.5
		return
	juzgar(quien)


func observador_ve_desde(ojo: Vector3, v: Vecino) -> bool:
	return not Nube.tapa(ojo, v.centro()) and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, v.centro(), 1)).is_empty()


func juzgar(v: Vecino) -> void:
	var otra_vez := v.juzgado
	v.juzgado = true
	_dicho[v] = _t
	_reloj_radio = 11.0
	_sigue = v
	match v.papel:
		&"buscado":
			confirmado = true
			decir("Confirmado. %s" % v.ficha.sena if not otra_vez else "Es él. %s metros" % Hud.miles(_metros(v)), true)
			juego.sonar(&"clic_radio", -4.0)
		&"parecido":
			decir("Negativo. %s" % v.ficha.falta if not otra_vez else "Ese ya lo vimos. No es", true)
		_:
			decir("Es gente del lugar. No tires" if not otra_vez else "Civil. Busca a otro", true)


## Lo dice el observador, por la radio de siempre.
func decir(texto: String, urgente := false) -> bool:
	if juego.hud.hablar("Observador", texto, Escuadra.VOZ[&"observador"], urgente):
		juego.voces.decir(&"observador", juego.hud.voz_texto, urgente, observador)
		return true
	return false


func _metros(v: Vecino) -> int:
	return roundi(v.global_position.distance_to(juego.jugador.global_position))


## Junto a qué casa está.
func donde_esta(v: Vecino) -> String:
	var aqui := Vector2(v.global_position.x, v.global_position.z)
	var mejor := puertas[0]
	for k in puertas:
		if aqui.distance_squared_to(k.p) < aqui.distance_squared_to(mejor.p):
			mejor = k
	return "%s %s" % ["frente a" if aqui.distance_to(mejor.p) < 14.0 else "cerca de", mejor.nombre]


## Cuánto viento hay y de qué lado entra, visto desde el puesto.
func viento() -> String:
	var aire := juego.clima.viento()
	var derecha := Vector3(-tronera.sale.y, 0, tronera.sale.x)
	var lado := aire.dot(derecha)
	if aire.length() < 1.0:
		return "Sin viento"
	if absf(lado) < 0.8:
		return "Viento de frente" if aire.dot(Vector3(tronera.sale.x, 0, tronera.sale.y)) < 0.0 else "Viento de espaldas"
	return "Viento de la %s, %s metros por segundo" % ["izquierda" if lado > 0.0 else "derecha", Hud.decimal(absf(lado))]


## El telescopio sigue a uno; mientras no haya confirmado, va cambiando entre los que ve. De vez en cuando, da referencias.
func _observar(delta: float) -> void:
	_reloj_sigue -= delta
	if confirmado:
		_sigue = buscado
	elif _reloj_sigue <= 0.0 or not is_instance_valid(_sigue) or not _sigue.afuera():
		_reloj_sigue = 9.0
		var ve := vecinos.filter(func(v: Vecino) -> bool: return v.papel != &"civil" and v.afuera() and not v.juzgado and observador.ve(v.centro()))
		if not ve.is_empty():
			_sigue = ve[_azar.randi() % ve.size()]
	if _sigue != null and _sigue.afuera() and observador.ve(_sigue.centro()):
		observador.seguir(_sigue.centro())
	else:
		observador.mira = Vector3.INF
		if observador.ultimo == Vector3.INF:
			var o := Operaciones.objetivo(juego.campana.operacion)
			observador.ultimo = Vector3(o.x, juego.mundo.altura(o.x, o.y) + 1.0, o.y)
	observador.avanzar(delta)
	_reloj_radio -= delta
	if _reloj_radio > 0.0 or juego.hud.voz_puesta():
		return
	_reloj_radio = _azar.randf_range(12.0, 17.0)
	_referencia()


var _veces := 0

func _referencia() -> void:
	_veces += 1
	if _veces == 1:
		decir("%s. Compara con la foto" % ("Barba larga, chaqueta oscura y sin gorra" if mapa == &"valle" else "Perilla canosa, camisa oscura y sin sombrero"))
		_reloj_radio = 9.0
		return
	if _veces % 4 == 0:
		decir(viento())
		return
	if confirmado:
		if buscado.afuera() and observador.ve(buscado.centro()):
			decir("Ahí está, %s. %s metros" % [donde_esta(buscado), Hud.miles(_metros(buscado))])
		return
	if _sigue != null and _sigue.afuera() and observador.ve(_sigue.centro()):
		decir("Hombre %s, a %s metros. Míralo" % [donde_esta(_sigue), Hud.miles(_metros(_sigue))])


func _al_cambiar(v: Vecino) -> void:
	if v == buscado and v.hace == Vecino.Hace.SE_FUE:
		_escapo()
	elif v == buscado and v.hace == Vecino.Hace.CORRE and alarma:
		return
	elif v == buscado and confirmado and not alarma and fallo == &"" and observador.ve(observador.ultimo):
		if v.hace == Vecino.Hace.SALE and observador.ve(v.centro()):
			decir("Sale otra vez, %s. %s metros" % [donde_esta(v), Hud.miles(_metros(v))], true)
			_reloj_radio = 12.0
		elif v.adentro():
			decir("Entró en %s. Espera" % v.puertas[v.casa].nombre, true)
			_reloj_radio = 12.0


# --- Los tiros --------------------------------------------------------------------------------------

## Le diste a alguien del lugar.
func dieron(v: Vecino, zona: StringName, dano: float, metros: int, de_precision: bool, perfora: bool) -> void:
	if fallo != &"":
		return
	if v.papel == &"civil":
		_le_diste_a_un_civil(v)
		return
	var r := v.recibir_bala(zona, dano, de_precision, perfora)
	juego.hud.dio(Hud.Dio.CAYO if r.cayo else Hud.Dio.HERIDO)
	if v == buscado:
		if r.cayo:
			juego.metros_al_jefe = metros
			juego.hud.avisar("%s, abatido a %s m" % [datos.nombre, Hud.miles(metros)], Colores.VERDE, 5.0)
		else:
			juego.hud.avisar("Herido %s: sigue en pie" % Guardia.DONDE[zona], Hud.AMBAR, 3.0)
			alarmar("Herido, y corre hacia la salida")
		return
	juego.hud.avisar("No era él", Hud.LED, 4.0)
	decir("Ese no era. El buscado se va", true)
	alarmar("")


func pego_cerca(punto: Vector3) -> void:
	if alarma or fallo != &"" or not buscado.en_pie:
		return
	if vecinos.any(func(v: Vecino) -> bool: return v.afuera() and v.global_position.distance_to(punto) < CERCA_DE_LA_BALA) or buscado.global_position.distance_to(punto) < CERCA_DE_LA_BALA:
		alarmar("Fallaste: el buscado corre")


func _al_caer(g: Guardia) -> void:
	if g != buscado:
		return
	for v in vecinos:
		v.alarmar()
	var a := Operaciones.recogida(juego.campana.operacion)
	var va := Vector3(a.x, 0, a.y) - juego.jugador.global_position
	decir("Cayó. Buen tiro. El helicóptero baja a %d metros, al %s" % [roundi(Vector2(va.x, va.z).length()), Escuadra.rumbo_de(va)], true)


## Todos corren. En la finca, además, la escolta echa humo y le espera la camioneta.
func alarmar(texto: String) -> void:
	if alarma or fallo != &"" or not buscado.en_pie:
		return
	alarma = true
	if texto != "":
		juego.hud.avisar(texto, Hud.LED, 5.0)
	juego.sonar(&"alerta", -9.0)
	for v in vecinos:
		v.alarmar()
	for g in juego.patrullas.guardias:
		if g.en_pie:
			g.oir_tiro(juego.jugador.global_position, 60.0, 85.0)
	if mapa == &"selva":
		# Dos botes: uno donde está él y otro en el camino a la camioneta
		var hacia := Vector3(Selva.CAMIONETA_FINCA.x, buscado.global_position.y, Selva.CAMIONETA_FINCA.y)
		for cuanto: float in [0.10, 0.42]:
			var humo := Nube.new()
			humo.juego = juego
			humo.position = buscado.global_position.lerp(hacia, cuanto) - Vector3(tronera.sale.x, 0, tronera.sale.y) * 6.0
			add_child(humo)


func _physics_process(delta: float) -> void:
	super(delta)
	# Llegó a la camioneta: sube y arranca
	if alarma and is_instance_valid(camioneta) and buscado.hace == Vecino.Hace.CORRE and buscado.espera_al_final and buscado.huye_por.is_empty():
		buscado.espera_al_final = false
		if camioneta.motor > 0.0:
			buscado.subir()
			camioneta.irse()
			decir("Subió a la camioneta. ¡Al motor!", true)
		else:
			decir("La camioneta no arranca. Sigue a pie", true)
			buscado.huye_por.assign(camioneta.ruta_libre)


func _se_quedo_la_camioneta() -> void:
	if buscado.hace != Vecino.Hace.SUBIDO:
		return
	var c := camioneta.global_position + camioneta.global_basis.x * 1.8
	var por: Array[Vector2] = []
	por.assign(camioneta.ruta_libre)
	buscado.bajar_a_pie(Vector2(c.x, c.z), por)
	decir("La camioneta se detuvo. Sigue a pie", true)


func _escapo() -> void:
	if fallo != &"" or not buscado.en_pie:
		return
	fallo = &"escapo"
	juego.hud.avisar("%s escapó" % datos.nombre, Hud.LED, 4.0)
	decir("Lo perdimos. Se acabó", true)
	_termina = 2.6


## No se ve: la pantalla se apaga y la misión termina ahí.
func _le_diste_a_un_civil(v: Vecino) -> void:
	fallo = &"civil"
	v.hace = Vecino.Hace.SE_FUE
	v.visible = false
	v._cuerpo.collision_layer = 0
	juego.hud.avisar("Le diste a un civil", Hud.LED, 4.0)
	_telon = ColorRect.new()
	_telon.color = Color(0, 0, 0, 0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	juego.get_node(^"Pantalla").add_child(_telon)
	juego.get_node(^"Pantalla").move_child(_telon, juego.hud.get_index())
	_telon.create_tween().tween_property(_telon, "color:a", 0.94, 0.25)
	_termina = 1.6


# --- La foto ----------------------------------------------------------------------------------------

func puede_ver_la_foto() -> bool:
	return fallo == &"" and juego.jugador.a_bordo == null and juego.jugador.global_position.distance_to(Vector3(foto.global_position.x, juego.jugador.global_position.y, foto.global_position.z)) < 2.3


func viendo_la_foto() -> bool:
	return _mirando or _acerca > 0.0


## Baja la cabeza hacia el papel, o vuelve a donde estaba.
func ver_la_foto(si: bool) -> void:
	if si == _mirando or (si and not puede_ver_la_foto()):
		return
	_mirando = si
	if si and _acerca <= 0.0:
		_con_lente = juego.jugador.vista == Jugador.Vista.MIRA
		if juego.jugador.con_lente():
			juego._cambiar_vista(Jugador.Vista.VALLE)
		juego.apuntar(false)
		_camara.global_transform = juego.jugador.camara_activa().global_transform
		_camara.fov = juego.jugador.camara_activa().fov
		_camara.make_current()
		juego.sonar(&"pano", -16.0)


func _ver_la_foto(delta: float) -> void:
	if not viendo_la_foto():
		return
	if _mirando and (not puede_ver_la_foto() or juego.hud.hoja != &""):
		_mirando = false
	_acerca = clampf(_acerca + delta / TARDA_LA_FOTO * (1.0 if _mirando else -1.0), 0.0, 1.0)
	var j := juego.jugador
	var de := j.camara_de_afuera()
	var k := smoothstep(0.0, 1.0, _acerca)
	_camara.global_transform = de.global_transform.interpolate_with(foto.ojo_de_cerca(), k)
	_camara.fov = lerpf(de.fov, 46.0, k)
	j.en_mano.visible = k < 0.25 and j.en_primera()
	if _acerca <= 0.0 and not _mirando:
		j.camara_activa().make_current()
		if _con_lente and fallo == &"":
			juego._cambiar_vista(Jugador.Vista.MIRA)
		_con_lente = false


## Un toque en la pantalla: si cae en el papel, lo mira; si ya lo está mirando, vuelve.
func toque(donde: Vector2) -> bool:
	if _mirando:
		ver_la_foto(false)
		return true
	if juego.jugador.con_lente() or not puede_ver_la_foto():
		return false
	var c := juego.jugador.camara_activa()
	if not foto.toca(c.project_ray_origin(donde), c.project_ray_normal(donde)):
		return false
	ver_la_foto(true)
	return true
