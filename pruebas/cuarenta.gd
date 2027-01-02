class_name Cuarenta
extends RefCounted
## Pruebas de la 0.40.0: el paracaídas y el traje ardilla.
##   godot --headless --path . --fixed-fps 60 -s pruebas/probar.gd -- salto_numeros salto_vela salto_ardilla salto_tarde salto_tierra salto_ladera salto_compra salto_escuadra salto_visto

var t: Object
var juego: Principal


func _init(de: Object) -> void:
	t = de
	juego = t.juego


func _abrir(entrada := &"paracaidas", cambia := Callable()) -> void:
	await Diecinueve.new(t)._abrir(&"territorio", false, func(c: Campana) -> void:
		c.inventario.salto.poner(Objeto.nuevo(Salto.pide(entrada) if entrada != &"helicoptero" else &"paracaidas"), Vector2i.ZERO)
		c.entrada = entrada
		if cambia.is_valid():
			cambia.call(c))
	juego = t.juego


## Salta ya y cae sin tocar nada hasta esa altura.
func _hasta(metros: float, tope := 40.0) -> void:
	while juego.salto.volando() and juego.salto.alto() > metros and tope > 0.0:
		await t.esperar(1.0 / 60.0)
		tope -= 1.0 / 60.0


func _hasta_tierra(tope := 200.0) -> float:
	var va := 0.0
	while juego.salto.volando() and va < tope:
		await t.esperar(1.0 / 60.0)
		va += 1.0 / 60.0
	return va


# --- Las cuentas, sin escena ------------------------------------------------------------------------

func salto_numeros() -> void:
	# El traje, en vuelo parejo: cuánto avanza por cada metro que baja, y a qué velocidad
	for d: Array in [[0.0, 30.0, "recto"], [1.0, 30.0, "picando"], [-1.0, 30.0, "con la nariz arriba"], [0.0, 60.0, "recto con 60 kg"]]:
		var c := Salto.alas(d[0], d[1])
		var k := 0.5 * 1.06 * 1.6 / (Salto.CUERPO + (d[1] as float))
		var rapidez := sqrt(Salto.G / (k * c.length()))
		print("        %s: %.1f m por metro, %d km/h" % [d[2], c.x / c.y, rapidez * 3.6])
	var liviano := Salto.alas(0.0, 20.0)
	var pesado := Salto.alas(0.0, 60.0)
	t.revisar(liviano.x / liviano.y > 2.4 and liviano.x / liviano.y < 3.0, "el traje planea como uno de verdad: %.2f metros por metro" % (liviano.x / liviano.y))
	t.revisar(pesado.x / pesado.y < liviano.x / liviano.y, "con más carga planea menos: %.2f" % (pesado.x / pesado.y))
	var llano := func(_x: float, _z: float) -> float: return 0.0
	var cuesta := func(_x: float, z: float) -> float: return maxf(-90.0, z * 0.62)
	t.revisar(not Salto.sirve_la_ladera(llano, Vector3.ZERO, 0.0), "en lo llano no se despega")
	t.revisar(Salto.sirve_la_ladera(cuesta, Vector3.ZERO, 0.0) and not Salto.sirve_la_ladera(cuesta, Vector3.ZERO, PI), "de una ladera empinada sí, y solo cuesta abajo")
	# Las partidas: la de antes no traía la ranura, y la de ahora la guarda
	var c := Campana.new()
	c.inventario.salto.poner(Objeto.nuevo(&"traje_ardilla"), Vector2i.ZERO)
	c.entrada = &"ardilla"
	var otra := Campana.de_texto(c.a_texto())
	t.revisar(Salto.puesto(otra.inventario) == &"traje_ardilla" and otra.entrada == &"ardilla", "el traje y la entrada elegida se guardan con la partida")
	var d: Dictionary = str_to_var(Campana.new().a_texto())
	(d.equipo as Array).resize((d.equipo as Array).size() - 1)
	d.erase("entrada")
	var vieja := Campana.de_texto(var_to_str(d))
	t.revisar(Salto.puesto(vieja.inventario) == &"" and vieja.entrada == &"helicoptero" and vieja.inventario.kilos() == Campana.new().inventario.kilos(), "una partida de antes abre igual, sin paracaídas y en helicóptero")


# --- Con el paracaídas -------------------------------------------------------------------------------

func salto_vela() -> void:
	await _abrir()
	var s := juego.salto
	var j := juego.jugador
	t.revisar(s.fase == Salto.Fase.PUERTA and j.volando == s and s.alto() > 700.0, "empiezas en la puerta del helicóptero, a %d m" % s.alto())
	t.revisar(juego.hud._botones.has(&"lanzarse") and not juego.hud._botones.has(&"fuego") and not juego.hud._botones.has(&"mochila"), "en la puerta está SALTAR y no lo del suelo")
	var p := j.global_position
	await t.esperar(2.0)
	t.revisar(absf(j.global_position.distance_to(p) - 90.0) < 8.0, "el helicóptero sigue su pasada: %d m en 2 s" % j.global_position.distance_to(p))
	juego._al_tocar(&"lanzarse")
	await t.esperar(9.0)
	t.revisar(s.fase == Salto.Fase.CAIDA and absf(-s.v.y - Salto.TERMINAL * sqrt(s.kilos() / 110.0)) < 5.0, "a los 9 s cae parejo a %d km/h" % (-s.v.y * 3.6))
	p = j.global_position
	juego.hud.palanca = Vector2(1, 0)
	await t.esperar(2.0)
	juego.hud.palanca = Vector2.ZERO
	t.revisar(Basis(Vector3.UP, j.guinada).x.dot(j.global_position - p) > 4.0, "la palanca te corre de lado en la caída")
	var a := s.alto()
	juego._al_tocar(&"abrir_vela")
	await t.esperar(Salto.TARDA_EN_ABRIR + 1.0)
	t.revisar(s.fase == Salto.Fase.VELA and a - s.alto() > 45.0 and a - s.alto() < 130.0, "abrir cuesta %d m" % (a - s.alto()))
	await t.esperar(2.5)
	t.revisar(-s.v.y > 3.8 and -s.v.y < 6.2, "con la vela bajas a %.1f m/s" % -s.v.y)
	var r := s.rumbo
	juego.hud.palanca = Vector2(-1, 0)
	await t.esperar(2.0)
	juego.hud.palanca = Vector2.ZERO
	t.revisar(angle_difference(r, s.rumbo) > 0.6, "a la izquierda gira a la izquierda: %d grados en 2 s" % rad_to_deg(angle_difference(r, s.rumbo)))
	t.revisar(s.cae != Vector3.INF and absf(s.cae.y - juego.mundo.altura(s.cae.x, s.cae.z)) < 1.0, "se marca dónde vas a caer")
	await _hasta(140.0, 120.0)
	var iba := s.cae
	await _hasta(6.5, 60.0)
	t.revisar(Vector2(iba.x - j.global_position.x, iba.z - j.global_position.z).length() < 90.0, "y era ahí, a %d m" % Vector2(iba.x - j.global_position.x, iba.z - j.global_position.z).length())
	juego.hud.palanca = Vector2(0, 1)
	var vida: float = juego.vida.salud
	await _hasta_tierra(20.0)
	juego.hud.palanca = Vector2.ZERO
	t.revisar(not s.volando() and j.volando == null and s.golpe < Salto.SUAVE and juego.vida.salud >= vida - 0.5, "frenando a tiempo tocas suelo a %.1f m/s, sin daño" % s.golpe)
	await t.esperar(1.0)
	t.revisar(j.is_on_floor() and j._figura.vuelo == &"" and j._figura.transform.basis.is_equal_approx(Basis(Vector3.UP, j._figura.rotation.y)), "quedas de pie en el suelo")
	t.revisar(juego.hud._botones.has(&"fuego") and not juego.hud._botones.has(&"abrir_vela"), "vuelven los botones de siempre")


func salto_ardilla() -> void:
	await _abrir(&"ardilla")
	var s := juego.salto
	var j := juego.jugador
	await t.esperar(1.0)
	juego._al_tocar(&"lanzarse")
	await t.esperar(2.0)
	t.revisar(s.fase == Salto.Fase.ARDILLA and j._figura._alas != null and j._figura._alas.visible, "el traje se infla solo y se ven las alas")
	await t.esperar(9.0)
	var p := j.global_position
	await t.esperar(6.0)
	var va := j.global_position - p
	var recto := Vector2(va.x, va.z).length() / maxf(-va.y, 0.1)
	t.revisar(recto > 2.1 and recto < 3.0, "planea %.2f m por cada metro, a %d km/h" % [recto, s.v.length() * 3.6])
	var rapido := s.v.length()
	juego.hud.palanca = Vector2(0, -1)
	await t.esperar(2.5)
	t.revisar(s.v.length() > rapido + 6.0, "picar acelera: %d km/h" % (s.v.length() * 3.6))
	rapido = s.v.length()
	var baja := -s.v.y
	juego.hud.palanca = Vector2(0, 1)
	await t.esperar(2.0)
	t.revisar(s.v.length() < rapido - 6.0 and -s.v.y < baja * 0.6, "levantar la nariz frena y casi no bajas: %.1f m/s" % -s.v.y)
	juego.hud.palanca = Vector2(1, 0)
	var r := s.rumbo
	await t.esperar(2.0)
	juego.hud.palanca = Vector2.ZERO
	t.revisar(angle_difference(r, s.rumbo) < -0.35, "gira inclinándose: %d grados" % rad_to_deg(angle_difference(r, s.rumbo)))
	await _hasta(190.0, 60.0)
	juego._al_tocar(&"abrir_vela")
	await t.esperar(4.0)
	t.revisar(s.fase == Salto.Fase.VELA and s.alto() > 60.0, "y se termina con la vela, a %d m" % s.alto())
	t.revisar(s.record > 900.0, "van %d m desde el helicóptero" % s.record)
	t.revisar(j.global_position.is_finite() and maxf(absf(j.global_position.x), absf(j.global_position.z)) <= juego.mundo.limite + 0.1, "sin salirte del mapa")


## Quien no abre: la reserva se abre sola, duele y se sobrevive. Quien choca de lleno, no.
func salto_tarde() -> void:
	for entrada: StringName in [&"paracaidas", &"ardilla"]:
		await _abrir(entrada)
		var s := juego.salto
		await t.esperar(1.0)
		juego._al_tocar(&"lanzarse")
		await _hasta(40.0, 90.0)
		t.revisar(s.reserva and s.volando(), "%s: sin abrir, la reserva sale sola" % entrada)
		await _hasta_tierra(40.0)
		t.revisar(s.golpe > Salto.SUAVE and not juego.vida.abatido(), "%s: caes a %.1f m/s, lastimado pero vivo (%d de vida)" % [entrada, s.golpe, juego.vida.salud])
	await _abrir()
	juego._al_tocar(&"lanzarse")
	await t.esperar(1.0)
	juego.jugador.global_position.y = juego.mundo.altura(juego.jugador.global_position.x, juego.jugador.global_position.z) + 6.0
	juego.salto.v = Vector3(0, -50, 0)
	await t.esperar(1.0)
	t.revisar(juego.vida.salud < 1.0 and juego.hud.hoja == &"abatido" and not juego.salto.volando(), "de lleno contra el suelo no se sobrevive, y sale la hoja de siempre")


func salto_tierra() -> void:
	await _abrir()
	var s := juego.salto
	var inv := juego.inventario
	var pesaba := inv.kilos()
	juego._al_tocar(&"lanzarse")
	t.revisar(not Punto.se_puede(juego), "en el aire no se guarda a medias")
	await t.esperar(3.0)
	s.abrir()
	await t.esperar(3.0)
	var p := Vector3(-420, 0, 1010)
	p.y = juego.mundo.altura(p.x, p.z) + 12.0
	juego.jugador.global_position = p
	await _hasta_tierra(30.0)
	await t.esperar(0.5)
	t.revisar(absf(pesaba - inv.kilos() - 9.5) < 0.01, "en tierra ya no cargas sus 9,5 kg (%.1f → %.1f)" % [pesaba, inv.kilos()])
	t.revisar(absf((inv.desglose().values() as Array).reduce(func(n: float, x: float) -> float: return n + x, 0.0) - inv.kilos()) < 0.01, "y el desglose suma lo mismo")
	t.revisar(Salto.puesto(inv) == &"paracaidas", "pero sigue siendo tuyo")
	t.revisar(Punto.se_puede(juego), "ya se puede guardar")
	t.revisar(s.cerca_de_la_vela(), "la vela quedó tendida al lado")
	await t.esperar(0.5)
	t.revisar(juego.hud._botones.has(&"recoger_vela"), "con su botón para doblarla")
	juego._al_tocar(&"recoger_vela")
	await t.esperar(Salto.RECOGE + 0.4)
	t.revisar(not inv.salto_abierto and absf(pesaba - inv.kilos()) < 0.01 and not s.cerca_de_la_vela(), "doblada vuelve a la espalda y pesa otra vez")
	# De vuelta en la base, nada se perdió
	inv.salto_abierto = true
	t.desde_el_mirador = false
	juego.volver_a_base(true)
	await t._otra_escena()
	juego = t.juego
	t.revisar(Salto.puesto(juego.inventario) == &"paracaidas" and not juego.inventario.salto_abierto, "si la dejas allá, igual vuelve contigo a la base")


func salto_ladera() -> void:
	await _abrir(&"helicoptero", func(c: Campana) -> void: c.escuadra = [] as Array[StringName])
	t.revisar(juego.jugador.volando == null and juego.insercion != null, "con HELICÓPTERO la entrada es la de siempre, aunque lo lleves")
	var s := juego.salto
	var j := juego.jugador
	# Cuántos sitios del territorio sirven
	var hay := 0
	var vistos := 0
	var mejor := [0.0, Vector3.ZERO, 0.0]
	for x in range(-1160, 1161, 40):
		for z in range(-1160, 1161, 40):
			vistos += 1
			var p := Vector3(x, juego.mundo.altura(x, z), z)
			for k in 12:
				var g := TAU * k / 12.0
				if Salto.sirve_la_ladera(juego.mundo.altura, p, g):
					hay += 1
					var q := Vector2(x, z) + Vector2(-sin(g), -cos(g)) * 260.0
					var cae := p.y - juego.mundo.altura(q.x, q.y)
					if cae > (mejor[0] as float) and maxf(absf(q.x), absf(q.y)) < 1000.0:
						mejor = [cae, p, g]
					break
	t.revisar(hay > 20, "se puede despegar desde %d de %d puntos del mapa" % [hay, vistos])
	j.global_position = (mejor[1] as Vector3) + Vector3(0, 0.3, 0)
	j.guinada = mejor[2]
	await t.esperar(1.5)
	j.guinada = mejor[2]
	await t.esperar(0.5)
	t.revisar(s.puede_despegar and juego.hud._botones.has(&"despegar"), "en (%d, %d) sale DESPEGAR" % [j.global_position.x, j.global_position.z])
	var de := j.global_position
	juego._al_tocar(&"despegar")
	t.revisar(s.volando(), "despegas")
	var va := await _hasta_tierra(90.0)
	t.revisar(Vector2(j.global_position.x - de.x, j.global_position.z - de.z).length() > 110.0 and va > 10.0, "vuelas %d m en %d s y bajas %d m" % [Vector2(j.global_position.x - de.x, j.global_position.z - de.z).length(), va, de.y - j.global_position.y])
	t.revisar(not juego.vida.abatido(), "y llegas vivo")


func salto_compra() -> void:
	var c := Campana.new()
	c.operacion = &"territorio"
	c.presupuesto = 10000
	t.revisar(Salto.entrada(c) == &"helicoptero", "sin equipo se entra en helicóptero")
	var antes := c.presupuesto
	t.revisar(Salto.elegir(c, &"paracaidas") == "" and c.presupuesto == antes - c.precio(&"paracaidas") and Salto.entrada(c) == &"paracaidas", "elegirlo lo compra por $%d y lo deja puesto" % (antes - c.presupuesto))
	antes = c.presupuesto
	t.revisar(Salto.elegir(c, &"ardilla") == "" and Salto.puesto(c.inventario) == &"traje_ardilla" and Salto.tengo(c, &"paracaidas") != null, "con el traje, el paracaídas suelto pasa al depósito")
	var plata := c.presupuesto
	t.revisar(Salto.elegir(c, &"paracaidas") == "" and c.presupuesto == plata and Salto.puesto(c.inventario) == &"paracaidas", "volver al que ya tienes es gratis")
	t.revisar(Salto.elegir(c, &"helicoptero") == "" and Salto.puesto(c.inventario) == &"" and c.presupuesto == plata, "en helicóptero, el equipo se queda en el depósito")
	var pobre := Campana.new()
	pobre.operacion = &"territorio"
	pobre.presupuesto = 100
	t.revisar(Salto.elegir(pobre, &"ardilla") == "No te alcanza" and pobre.presupuesto == 100 and Salto.entrada(pobre) == &"helicoptero", "sin plata no cobra ni cambia nada")
	c.operacion = &"despejar"
	c.entrada = &"paracaidas"
	t.revisar(Salto.entrada(c) == &"helicoptero", "en las demás misiones se entra como siempre")
	# En la base, con los botones de verdad
	await Diecinueve.new(t)._abrir(&"territorio", true)
	juego = t.juego
	var b := juego.base
	b.modal = &"salida"
	await t.esperar(0.3)
	for e: Array in Salto.ENTRADAS:
		t.revisar(b._botones.has(StringName("entrar_" + e[0])), "el resumen de salida ofrece %s" % e[1])
	b._tocar(&"entrar_ardilla")
	await t.esperar(0.3)
	t.revisar(Salto.entrada(Principal.campana) == &"ardilla" and b.modal == &"salida", "un toque lo elige y sigues en el resumen")


func salto_escuadra() -> void:
	await _abrir()
	var e := juego.escuadra
	t.revisar(is_instance_valid(e) and e.gente.size() == 3 and not e.visible, "los tres van contigo")
	juego._al_tocar(&"lanzarse")
	await t.esperar(4.0)
	juego.salto.abrir()
	await t.esperar(4.0)
	t.revisar(juego.salto._otros.size() == 3, "se ven sus tres velas detrás de la tuya")
	# Encima de la aldea: el peor sitio, lleno de casas
	juego.patrullas.retirar()
	var p := Vector3(150, 0, 50)
	p.y = juego.mundo.altura(p.x, p.z) + 30.0
	juego.jugador.global_position = p
	await _hasta_tierra(30.0)
	await t.esperar(0.2)
	var lejos := 0.0
	var dentro := 0
	for c in e.gente:
		lejos = maxf(lejos, c.global_position.distance_to(juego.jugador.global_position))
		for casa in juego.mundo.casas:
			dentro += 1 if casa.adentro(c.global_position + Vector3(0, 1, 0)) else 0
	t.revisar(e.visible and lejos < 24.0 and dentro == 0, "los tres tocan suelo contigo, a %d m como mucho y fuera de las casas" % lejos)
	juego.hud.palanca = Vector2(0, -1)
	await t.esperar(6.0)
	juego.hud.palanca = Vector2.ZERO
	await t.esperar(3.0)
	lejos = e.gente.reduce(func(n: float, c: Companero) -> float: return maxf(n, c.global_position.distance_to(juego.jugador.global_position)), 0.0)
	t.revisar(lejos < 30.0, "y te siguen caminando: a %d m" % lejos)


func salto_visto() -> void:
	await _abrir(&"paracaidas", func(c: Campana) -> void: c.escuadra = [] as Array[StringName])
	var s := juego.salto
	t.revisar(juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.en_pie and g.a_bordo == null).size() == 0, "desde el helicóptero todos siguen dormidos: no cuestan")
	juego._al_tocar(&"lanzarse")
	await t.esperar(2.0)
	s.abrir()
	await t.esperar(3.0)
	var de_dia := s.delata()
	juego.campana.minutos = 23 * 60
	t.revisar(de_dia > 2.0 and s.delata() < de_dia * 0.7, "la vela se ve de lejos de día (×%.1f) y menos de noche (×%.1f)" % [de_dia, s.delata()])
	juego.campana.minutos = 11 * 60
	var r := Abierto.donde(&"reten")
	juego.jugador.global_position = Vector3(r.x, juego.mundo.altura(r.x, r.y) + 75.0, r.y + 25.0)
	var visto := false
	for i in 40:
		await t.esperar(0.5)
		visto = visto or juego.patrullas.guardias.any(func(g: Guardia) -> bool: return g.en_pie and (g.te_ve or g.sospecha > 20.0))
		if not s.volando() or visto:
			break
	t.revisar(juego.patrullas.guardias.size() > 0 and visto, "bajar encima de un puesto de día los pone a buscarte")
