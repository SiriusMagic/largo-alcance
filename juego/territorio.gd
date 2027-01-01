class_name Territorio
extends Encargo
## El encargo del territorio abierto: diez puestos y las patrullas de los caminos, en el orden que quieras. Cobras por cada puesto que
## limpias y te vas cuando quieras, desde el claro más cercano, en cuanto hayas limpiado uno.

const HUYEN := 0.15                       ## cuando queda esta parte de un puesto, los demás lo abandonan
## Patrullas de camino: [entre qué dos puestos, cuántos]
const PATRULLAS: Array = [[&"reten", &"aldea", 4], [&"aldea", &"deposito", 4], [&"fuerte", &"campamento", 4], [&"molino", &"caserio", 4]]

var dormidos: Dormidos
var limpios: Array[StringName] = []
var elegido := &""                        ## el puesto que elegiste; vacío, el más cercano
var _cuantos := {}                        ## puesto -> los que había
var _reloj_ := 0.0
var _dicho := {}


func _init() -> void:
	total = 0
	for s: Array in Abierto.SITIOS:
		total += s[4] as int
	for p: Array in PATRULLAS:
		total += p[2] as int


func _ready() -> void:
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
	return not limpios.is_empty()


func guia() -> String:
	if limpios.size() == Abierto.SITIOS.size():
		return ""
	var s := _va_a()
	var d := juego.falta_al_objetivo()
	if d > (Abierto.sitio(s)[3] as float) + 60.0:
		return "%s: a %s m, al %s" % [_nombre(s), Hud.miles(roundi(d)), Escuadra.rumbo_de(Vector3(Abierto.destino.x, 0, Abierto.destino.y) - juego.jugador.global_position)]
	return "%s: quedan %d" % [_nombre(s), quedan(s)]


## Dónde cae un punto del territorio dentro de ese cuadro.
static func en_el_mapa(marco: Rect2, p: Vector2) -> Vector2:
	return marco.position + (p + Vector2.ONE * Abierto.MEDIO) / (Abierto.MEDIO * 2.0) * marco.size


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
	_elegir_destino()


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
	if limpios.size() == 1:
		juego.get_tree().create_timer(6.0, false).timeout.connect(func() -> void:
			if is_instance_valid(juego) and is_inside_tree():
				juego.hud.avisar("Ya puedes irte cuando quieras: hay cinco claros donde baja el helicóptero", Hud.LETRA, 5.0))
	if s == &"antena":
		juego.charlie_bravo("Con esa antena te oímos en todo el territorio")
