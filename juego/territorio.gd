class_name Territorio
extends Encargo
## El encargo del territorio abierto: diez puestos y las patrullas de los caminos, en el orden que quieras. Cobras por cada puesto que
## limpias y te vas cuando quieras, desde el claro más cercano, en cuanto hayas limpiado uno.

const HUYEN := 0.15                       ## cuando queda esta parte de un puesto, los demás lo abandonan
## Patrullas de camino: [entre qué dos puestos, cuántos]
const PATRULLAS: Array = [[&"reten", &"aldea", 4], [&"aldea", &"deposito", 4], [&"fuerte", &"campamento", 4], [&"molino", &"caserio", 4]]

var dormidos: Dormidos
var vivac: Vivac
var tableta: Tableta
var misiles: Misiles              ## el apoyo que pides por la tableta o con la luz
var limpios: Array[StringName] = []
var antes: Array[StringName] = []         ## los que ya estaban limpios al salir: no se cobran otra vez
var ofrecen: Array[Dictionary] = []       ## los cuatro contratos de esta salida
var contrato := {}                        ## el que llevas
var cumplidos: Array[StringName] = []     ## sus id
var perdidos: Array[StringName] = []
var elegido := &""                        ## el puesto que elegiste; vacío, el más cercano
var _cuantos := {}                        ## puesto -> los que había
var _reloj_ := 0.0
var _de_entrada := 0                      ## cuántas fichas había al empezar: las que se bajan de un vehículo van después
var _dicho := {}                          ## muros de tiro largo que ya se anunciaron


func _init() -> void:
	total = 0
	for s: Array in Abierto.SITIOS:
		total += s[4] as int
	for p: Array in PATRULLAS:
		total += p[2] as int


func _ready() -> void:
	antes.assign(juego.campana.territorio.get("limpios", []))
	limpios = antes.duplicate()
	ofrecen = Contratos.de_la_tanda(juego.campana.territorio.get("tanda", 0), antes)
	vivac = Vivac.new()
	vivac.juego = juego
	add_child(vivac)
	tableta = Tableta.new()
	tableta.juego = juego
	tableta.territorio = self
	add_child(tableta)
	misiles = Misiles.new()
	misiles.juego = juego
	add_child(misiles)
	_elegir_destino()


func bienvenida() -> String:
	return "Territorio abierto: el %s está a %s m. Ve a donde quieras" % [_nombre(_va_a()), Hud.miles(roundi(juego.falta_al_objetivo()))]


# --- Los enemigos ---------------------------------------------------------------------------------------

func desplegar(p: Patrullas) -> void:
	dormidos = Dormidos.new()
	dormidos.patrullas = p
	p.dormidos = dormidos
	p.add_child(dormidos)
	var n := 0
	for s: Array in Abierto.SITIOS:
		var c: Vector2 = s[2]
		var r: float = s[3]
		var cuantos: int = s[4]
		if s[0] in antes:
			continue
		_cuantos[s[0]] = cuantos
		for k in cuantos:
			var ruta := PackedVector2Array()
			if k % 5 == 4:
				# Dos o tres puntos dentro del puesto: hace guardia y se mueve poco
				for q in 3:
					ruta.append(_libre_de_casas(c + Vector2.from_angle(k * 2.1 + q * 1.3) * r * 0.32))
			else:
				var lejos := r * (0.55 + 0.38 * (k % 3) / 2.0) + 6.0
				for q in 7:
					var a := TAU * (q / 7.0 + float(k) / cuantos) * (1.0 if k % 2 == 0 else -1.0)
					ruta.append(_libre_de_casas(c + Vector2.from_angle(a) * lejos))
			dormidos.poner(ruta, 31 + n, s[0], &"lider" if k == 0 else (&"tirador" if k % 6 == 5 else &"fusilero"), k % 7 == 3)
			n += 1
	for d: Array in PATRULLAS:
		var camino := _camino_entre(d[0], d[1])
		for k: int in d[2]:
			# De a dos, cada pareja por su lado del tramo
			var ruta := PackedVector2Array()
			var ida := PackedVector2Array()
			for i in range(3, camino.size() - 3, 4):
				ida.append(camino[i] + (camino[mini(i + 1, camino.size() - 1)] - camino[i]).orthogonal().normalized() * (2.0 + 1.4 * (k % 2)))
			ruta.append_array(ida)
			ida.reverse()
			ruta.append_array(ida.slice(1, -1))
			var f := dormidos.poner(ruta, 31 + n, &"camino", &"fusilero" if k else &"lider", false)
			var salta := (k / 2) * ruta.size() / 2 + 2
			f.tramo = (salta + 1) % ruta.size()
			f.p = Vector3(ruta[salta].x + (k % 2) * 1.5, 0, ruta[salta].y)
			f.p.y = juego.mundo.altura(f.p.x, f.p.z)
			n += 1
	salieron = n
	total = n
	_de_entrada = dormidos.fichas.size()
	p.motorizadas.en_el_territorio()
	p.rondin = Rondin.new()
	p.rondin.juego = juego
	p.add_child(p.rondin)
	for s in Vigia.EN_EL_TERRITORIO:
		p.vigilar(s, Abierto.donde(s), (Abierto.sitio(s)[3] as float) + 65.0)


## El camino que une dos puestos, tal como se dibuja.
static func _camino_entre(a: StringName, b: StringName) -> PackedVector2Array:
	for i in Abierto.UNEN.size():
		if Abierto.UNEN[i] == [a, b]:
			return Abierto.caminos()[i]
	return PackedVector2Array([Abierto.donde(a), Abierto.donde(b)])


func _libre_de_casas(p: Vector2) -> Vector2:
	for vez in 3:
		for c: Vector2 in juego.mundo._cajas:
			var d := p - c
			if d.length() < 8.5:
				p = c + (d.normalized() if d.length() > 0.1 else Vector2.RIGHT) * 8.5
	return p


# --- Cómo va --------------------------------------------------------------------------------------------

func avance() -> Array:
	return [limpios.size(), Abierto.SITIOS.size(), "puestos limpios"]


## Con un puesto limpio ya puedes irte cobrando.
func basta() -> bool:
	return limpios.size() > antes.size() or not cumplidos.is_empty()


func cobra() -> int:
	var suma := (Operaciones.LISTA[&"territorio"].pago as int) * (limpios.size() - antes.size())
	for c in ofrecen:
		if c.id in cumplidos:
			suma += Contratos.paga(c)
	return suma


## Los puestos limpios siguen limpios la próxima vez. Con los diez, el territorio vuelve a llenarse.
func al_volver(cumplio: bool) -> void:
	if not cumplio:
		return
	juego.campana.territorio = {"limpios": [] if limpios.size() == Abierto.SITIOS.size() else limpios.duplicate(), "tanda": (juego.campana.territorio.get("tanda", 0) as int) + 1}


func guia() -> String:
	if limpios.size() == Abierto.SITIOS.size():
		return ""
	var s := _va_a()
	var d := juego.falta_al_objetivo()
	if d > (Abierto.sitio(s)[3] as float) + 60.0:
		var va := Vector3(Abierto.destino.x, 0, Abierto.destino.y) - juego.jugador.global_position
		return "%s: a %s m, al %s, %s" % [_nombre(s), Hud.miles(roundi(d)), Escuadra.rumbo_de(va), de_que_lado(va)]
	return "%s: quedan %d" % [_nombre(s), quedan(s)]


## Lo mismo, según hacia dónde miras: así no se confunde con lo que tienes delante.
func de_que_lado(va: Vector3) -> String:
	var giro := angle_difference(juego.jugador.guinada + juego.jugador.mirada.x, atan2(-va.x, -va.z))
	if absf(giro) < 0.45:
		return "de frente"
	return "a tu espalda" if absf(giro) > 2.4 else ("a tu izquierda" if giro > 0.0 else "a tu derecha")


## Dónde cae un punto del territorio dentro de ese cuadro.
static func en_el_mapa(marco: Rect2, p: Vector2) -> Vector2:
	return marco.position + (p + Vector2.ONE * Abierto.MEDIO) / (Abierto.MEDIO * 2.0) * marco.size


static func del_mapa(marco: Rect2, q: Vector2) -> Vector2:
	return (q - marco.position) / marco.size * (Abierto.MEDIO * 2.0) - Vector2.ONE * Abierto.MEDIO


func quedan(s: StringName) -> int:
	return dormidos.quedan(s) if dormidos != null else 0


static func _nombre(s: StringName) -> String:
	return Abierto.sitio(s)[1]


func _va_a() -> StringName:
	for s: Array in Abierto.SITIOS:
		if s[2] == Abierto.destino:
			return s[0]
	return Abierto.SITIOS[0][0]


func elegir(s: StringName) -> void:
	elegido = s
	_elegir_destino()


## El que elegiste o, si no, el que tengas más cerca sin limpiar. Y el claro más cercano para irte.
func _elegir_destino() -> void:
	var yo := Vector2(juego.jugador.position.x, juego.jugador.position.z)
	var menor := INF
	if elegido in limpios:
		elegido = &""
	for s: Array in Abierto.SITIOS:
		if s[0] in limpios:
			continue
		var d := yo.distance_to(s[2]) if elegido == &"" else (0.0 if s[0] == elegido else 9999.0)
		# No cambia de uno a otro por unos metros
		if s[2] == Abierto.destino and elegido == &"":
			d *= 0.8
		if d < menor:
			menor = d
			Abierto.destino = s[2]
	menor = INF
	for c in Abierto.CLAROS:
		if yo.distance_to(c) < menor and not is_instance_valid(juego.recogida):
			menor = yo.distance_to(c)
			Abierto.recoge = c


func avanzar(delta: float) -> void:
	vivac.avanzar(delta)
	tableta.avanzar(delta)
	misiles.avanzar(delta)
	_reloj_ -= delta
	if _reloj_ > 0.0 or dormidos == null:
		return
	_reloj_ = 0.5
	for s: StringName in _cuantos:
		if s in limpios:
			continue
		var n := quedan(s)
		if n > floori((_cuantos[s] as int) * HUYEN):
			continue
		_limpiar(s, n)
	_mirar_contrato()
	_elegir_destino()
	_en_un_muro_largo()


## Al llegar a un muro de tiro largo se dice qué se ve desde ahí y a cuánto.
func _en_un_muro_largo() -> void:
	var yo := Vector2(juego.jugador.position.x, juego.jugador.position.z)
	for s: Array in Abierto.SITIOS:
		var r := Abierto.tiro_largo(s[0])
		if r.is_empty() or _dicho.has(s[0]) or yo.distance_to(r[0]) > 9.0:
			continue
		_dicho[s[0]] = true
		juego.hud.avisar("Tiro largo: %s, a %s m por el boquete" % [s[1], Hud.miles(roundi(r[1]))], Hud.LETRA, 6.0)


func _limpiar(s: StringName, quedaban: int) -> void:
	limpios.append(s)
	for f in dormidos.fichas:
		if f.sitio != s or not Dormidos.vivo(f):
			continue
		f.sitio = &"huyo"
		if f.despierto:
			f.guardia.en_panico = true
			f.guardia.huir(juego.jugador.global_position, 240.0)
	juego.hud.avisar("%s: limpio%s. Van %d de %d" % [_nombre(s), ". El que quedaba huye" if quedaban == 1 else (". Los %d que quedaban huyen" % quedaban if quedaban > 1 else ""), limpios.size(), Abierto.SITIOS.size()], Colores.VERDE, 5.0)
	juego.sonar(&"clic_radio", -6.0)
	_al_limpiar(s)
	Punto.guardar.call_deferred(juego)
	if limpios.size() == antes.size() + 1:
		juego.get_tree().create_timer(6.0, false).timeout.connect(func() -> void:
			if is_instance_valid(juego) and is_inside_tree():
				juego.hud.avisar("Ya puedes irte cuando quieras: hay cinco claros donde baja el helicóptero", Hud.LETRA, 5.0))
	if s == &"antena":
		juego.charlie_bravo("Con esa antena te oímos en todo el territorio")


# --- Los contratos --------------------------------------------------------------------------------------

## Toma ese, o lo deja si ya lo llevas.
func tomar(c: Dictionary) -> bool:
	if c.id in cumplidos or c.id in perdidos or c.sitio in limpios:
		return false
	if contrato.get("id", &"") == c.id:
		contrato = {}
		return true
	contrato = c
	elegir(c.sitio)
	return true


## Cómo está: libre, tomado, hecho o perdido.
func como_va(c: Dictionary) -> StringName:
	if c.id in cumplidos:
		return &"hecho"
	if c.id in perdidos or c.sitio in limpios:
		return &"perdido"
	return &"tomado" if contrato.get("id", &"") == c.id else &"libre"


func _los_de(s: StringName) -> Array[Dormidos.Ficha]:
	return dormidos.fichas.filter(func(f: Dormidos.Ficha) -> bool: return f.sitio == s)


func senalados(s: StringName) -> int:
	return _los_de(s).filter(func(f: Dormidos.Ficha) -> bool: return f.guardia != null and f.guardia.marcado).size()


func _te_descubrieron(s: StringName) -> bool:
	return _los_de(s).any(func(f: Dormidos.Ficha) -> bool: return f.despierto and f.guardia.en_pie and f.guardia.estado == Guardia.Estado.ALERTA and f.guardia.te_ve)


func _mirar_contrato() -> void:
	if contrato.is_empty():
		return
	match contrato.tipo:
		&"callado", &"ojos":
			if _te_descubrieron(contrato.sitio):
				_cerrar(false, "te descubrieron")
			elif contrato.tipo == &"ojos" and senalados(contrato.sitio) >= Contratos.A_MARCAR:
				_cerrar(true)
		&"jefe":
			for f in _los_de(contrato.sitio):
				if f.rol == &"lider" and not Dormidos.vivo(f):
					var d := f.guardia.global_position.distance_to(juego.jugador.global_position) if is_instance_valid(f.guardia) else 0.0
					_cerrar(d >= Contratos.LEJOS, "estabas a %d m" % roundi(d))
					return


func _al_limpiar(s: StringName) -> void:
	if contrato.is_empty() or contrato.sitio != s:
		return
	match contrato.tipo:
		&"callado": _cerrar(true)
		&"noche": _cerrar(juego.campana.es_noche(), "era de día")
		&"tiempo": _cerrar(juego.clima.cielo in Contratos.MAL_TIEMPO, "hacía buen tiempo")
		_: _cerrar(false, "el puesto quedó vacío")


func _cerrar(bien: bool, por := "") -> void:
	var c := contrato
	contrato = {}
	(cumplidos if bien else perdidos).append(c.id)
	juego.get_tree().create_timer(2.5, false).timeout.connect(func() -> void:
		if is_instance_valid(juego):
			juego.hud.avisar("Contrato cumplido: +%s" % Hud.dolares(Contratos.paga(c)) if bien else "Contrato perdido: %s" % por, Colores.VERDE if bien else Hud.AMBAR, 5.0))


# --- Guardar y seguir -----------------------------------------------------------------------------------

func a_datos() -> Dictionary:
	var caidos := PackedInt32Array()
	var huyeron := PackedInt32Array()
	for i in mini(_de_entrada, dormidos.fichas.size()):
		var f := dormidos.fichas[i]
		if not Dormidos.vivo(f):
			caidos.append(i)
		elif f.sitio == &"huyo":
			huyeron.append(i)
	return {"limpios": limpios.duplicate(), "antes": antes.duplicate(), "elegido": elegido, "contrato": contrato.duplicate(), "cumplidos": cumplidos.duplicate(), "perdidos": perdidos.duplicate(),
		"caidos": caidos, "huyeron": huyeron, "vivac": Vivac.mas_cercano(juego.jugador.global_position)[0], "cielo": juego.clima.cielo, "cola": juego.clima.cola.duplicate(), "falta": juego.clima.falta, "grados": juego.clima.grados,
		"carros": juego.volante.a_datos(), "rondas": juego.patrullas.motorizadas.a_datos(), "drones": juego.patrullas.vigias.map(func(v: Vigia) -> bool: return v.vivo()), "helicoptero": juego.patrullas.rondin.vivo(), "misiles": misiles.quedan}


## Sales del vivac más cercano a donde estabas, y nadie te busca.
func de_datos(d: Dictionary) -> void:
	limpios.assign(d.limpios)
	elegido = d.elegido
	contrato = d.contrato
	cumplidos.assign(d.cumplidos)
	perdidos.assign(d.perdidos)
	for i: int in d.caidos:
		if i < dormidos.fichas.size():
			dormidos.fichas[i].caido = true
	for i: int in d.huyeron:
		if i < dormidos.fichas.size():
			dormidos.fichas[i].sitio = &"huyo"
	juego.volante.de_datos(d.get("carros", []))      # lo guardado antes de la 0.41.0 no los tiene
	juego.patrullas.motorizadas.de_datos(d.get("rondas", []))
	misiles.quedan = d.get("misiles", Misiles.LLEVA)
	if not d.get("helicoptero", true):
		juego.patrullas.rondin.quitar()
	var drones: Array = d.get("drones", [])
	for i in mini(drones.size(), juego.patrullas.vigias.size()):
		if not drones[i]:
			juego.patrullas.vigias[i].quitar()
	juego.clima.poner(d.cielo)
	juego.clima.mezcla = 1.0
	juego.clima.antes = d.cielo
	juego.clima.cola.assign(d.cola)
	juego.clima.falta = d.falta
	juego.clima.grados = d.grados
	juego.poner_lluvia(juego.clima.lluvia)
	_elegir_destino()
