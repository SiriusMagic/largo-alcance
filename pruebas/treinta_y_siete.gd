class_name TreintaYSiete
extends TreintaYCuatro
## Pruebas de la 0.37.0: los pasos de verdad, el cansancio, los kilos y el anemómetro de mano.


func _va() -> float:
	return Vector2(juego.jugador.velocity.x, juego.jugador.velocity.z).length()


## Un llano donde correr, mirando a donde no estorba nada.
func _al_llano() -> void:
	var j := juego.jugador
	var mejor := Vector3.ZERO
	var menos := INF
	for k in 24:
		var g := TAU * k / 24.0
		var va := Vector3(-sin(g), 0, -cos(g))
		var p := j.global_position
		var sube := 0.0
		for d in range(5, 95, 5):
			sube += absf(juego.mundo.altura(p.x + va.x * d, p.z + va.z * d) - juego.mundo.altura(p.x + va.x * (d - 5), p.z + va.z * (d - 5)))
		var eco := j.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(j.ojos(), j.ojos() + va * 90.0, 1))
		if not eco.is_empty():
			sube += 90.0 - j.ojos().distance_to(eco.position)
		if sube < menos:
			menos = sube
			mejor = va
	j.guinada = atan2(-mejor.x, -mejor.z)


func pasos() -> void:
	await _abrir()
	_fuera_la_escuadra()
	juego.patrullas.retirar()
	var j := juego.jugador
	var h := juego.hud
	_al_llano()
	juego.vida.piernas = 100.0
	await t.esperar(1.0)
	var carga := juego.inventario.carga()
	t.revisar(carga > 0.55 and carga < 0.95, "el equipo de siempre son %.1f kg de %.0f" % [juego.inventario.kilos(), juego.inventario.limite()])
	var mide := {}
	for d: Array in [["caminar", Jugador.Postura.DE_PIE, -0.5], ["trote", Jugador.Postura.DE_PIE, -1.0], ["agachado", Jugador.Postura.AGACHADO, -1.0], ["arrastre", Jugador.Postura.ACOSTADO, -1.0]]:
		j.postura = d[1]
		h.palanca = Vector2(0, d[2])
		await t.esperar(1.6)
		var suma := 0.0
		for k in 20:
			await t.process_frame
			suma += _va()
		mide[d[0]] = suma / 20.0
		if d[0] == "trote":
			mide.pulso_trote = juego.vida.pulso
	j.postura = Jugador.Postura.DE_PIE
	h.palanca = Vector2.ZERO
	await t.esperar(1.0)
	juego.vida.piernas = 100.0
	h.carrera = true
	await t.esperar(1.6)
	mide.correr = _va()
	# El texto: arrastre 0,5-0,7; agachado 1,3-1,7; caminar 1,3-1,6; trote 2,8-3,2; correr 4,2-4,8. Con cuesta, algo menos
	t.revisar(mide.arrastre > 0.45 and mide.arrastre <= 0.7, "a rastras, %.2f m/s" % mide.arrastre)
	t.revisar(mide.agachado > 1.1 and mide.agachado <= 1.75, "agachado, %.2f m/s" % mide.agachado)
	t.revisar(mide.caminar > 1.0 and mide.caminar <= 1.6, "caminando, %.2f m/s" % mide.caminar)
	t.revisar(mide.trote > 2.2 and mide.trote <= 3.2, "al trote, %.2f m/s" % mide.trote)
	t.revisar(mide.correr > 3.8 and mide.correr <= 5.4, "corriendo, %.2f m/s" % mide.correr)
	# Correr vacía las piernas en segundos, y la carrera se corta sola
	var tarda := 1.6
	while h.carrera and tarda < 40.0:
		await t.esperar(0.25)
		tarda += 0.25
	t.revisar(tarda > 6.0 and tarda < 22.0, "corriendo te quedas sin aliento a los %.0f s" % tarda)
	t.revisar(juego.vida.pulso > 130.0, "con el pulso a %d" % roundi(juego.vida.pulso))
	h.palanca = Vector2(0, -1.0)
	await t.esperar(0.5)
	t.revisar(_va() < mide.trote, "y sin aliento hasta el trote baja, a %.2f m/s" % _va())
	t.revisar(not juego._puede_correr(carga), "y no arranca otra vez enseguida")
	h.palanca = Vector2.ZERO
	await t.esperar(6.0)
	t.revisar(juego._puede_correr(carga), "parado, a los 6 s ya puede (%d %% de piernas)" % roundi(juego.vida.piernas))


## Por cuestas empinadas se sube despacio y en cualquier postura, sin resbalar hacia abajo.
func cuestas() -> void:
	await _abrir()
	_fuera_la_escuadra()
	juego.patrullas.retirar()
	var j := juego.jugador
	var m := juego.mundo
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	for quiere: Array in [[0.35, 0.50], [0.55, 0.75]]:
		# Una ladera de esa pendiente, pareja por 12 m y sin nada encima
		var de := Vector3.INF
		var va := Vector2.ZERO
		for k in 40000:
			var p := Vector2(azar.randf_range(-1100, 1100), azar.randf_range(-1100, 1100))
			var g := Vector2(m.altura(p.x + 1, p.y) - m.altura(p.x - 1, p.y), m.altura(p.x, p.y + 1) - m.altura(p.x, p.y - 1)) * 0.5
			if g.length() < quiere[0] or g.length() > quiere[1]:
				continue
			var n := g.normalized()
			var pareja := true
			for d in range(2, 13, 2):
				var s := (m.altura(p.x + n.x * d, p.y + n.y * d) - m.altura(p.x + n.x * (d - 2), p.y + n.y * (d - 2))) / 2.0
				pareja = pareja and s > (quiere[0] as float) * 0.9 and s < (quiere[1] as float) * 1.1
			if not pareja:
				continue
			var ojo := Vector3(p.x, m.altura(p.x, p.y) + 0.9, p.y)
			var hasta := Vector3(p.x + n.x * 12, m.altura(p.x + n.x * 12, p.y + n.y * 12) + 0.9, p.y + n.y * 12)
			if j.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, hasta, 1)).is_empty():
				de = ojo
				va = n
				break
		t.revisar(de != Vector3.INF, "hay una ladera de %d a %d %%" % [quiere[0] * 100.0, quiere[1] * 100.0])
		if de == Vector3.INF:
			continue
		for d: Array in [["de pie", Jugador.Postura.DE_PIE, -1.0], ["caminando", Jugador.Postura.DE_PIE, -0.5], ["agachado", Jugador.Postura.AGACHADO, -1.0], ["a rastras", Jugador.Postura.ACOSTADO, -1.0], ["a rastras con media palanca", Jugador.Postura.ACOSTADO, -0.5]]:
			t._poner_en(de - Vector3(0, 0.8, 0))
			j.velocity = Vector3.ZERO
			j.postura = d[1]
			j.guinada = atan2(-va.x, -va.y)
			juego.vida.piernas = 100.0
			await t.esperar(0.4)
			var alto := j.global_position.y
			var antes := j.global_position
			juego.hud.palanca = Vector2(0, d[2])
			await t.esperar(3.0)
			juego.hud.palanca = Vector2.ZERO
			var anda := Vector2(j.global_position.x - antes.x, j.global_position.z - antes.z).length() / 3.0
			t.revisar(j.global_position.y > alto + 0.10 and anda > 0.12, "  %s sube a %.2f m/s" % [d[0], anda])
			var ahi := j.global_position
			await t.esperar(1.0)
			t.revisar(j.global_position.distance_to(ahi) < 0.5, "  y parado no resbala (%.2f m)" % j.global_position.distance_to(ahi))


func cansancio() -> void:
	var sol := {"lluvia": 0.0, "viento": 2.0, "grados": 18.0, "cota": 1200.0}
	var pon := func(rapidez: float, carga: float, subida: float, segundos: float) -> Supervivencia:
		var v := Supervivencia.new()
		for k in int(segundos * 10.0):
			v.avanzar(rapidez, 0, carga, subida, sol, 0.1)
		return v
	var v: Supervivencia = pon.call(1.35, 0.7, 0.0, 600.0)
	t.revisar(v.piernas == 100.0 and v.descanso > 70.0, "diez minutos caminando casi no cansan (descanso %d)" % v.descanso)
	v = pon.call(2.7, 0.7, 0.0, 300.0)
	t.revisar(v.piernas == 100.0, "ni cinco al trote por llano")
	var agua := v.agua
	t.revisar(100.0 - agua < 14.0, "y 800 m al trote gastan %.0f de agua" % (100.0 - agua))
	var llano: float = pon.call(4.6, 0.7, 0.0, 8.0).piernas
	var liviano: float = pon.call(4.9, 0.3, 0.0, 8.0).piernas
	var lleno: float = pon.call(4.1, 1.0, 0.0, 8.0).piernas
	t.revisar(liviano > llano and llano > lleno, "correr 8 s deja las piernas en %d con poco peso, %d con lo de siempre y %d al límite" % [liviano, llano, lleno])
	t.revisar(pon.call(2.5, 0.7, 0.35, 30.0).piernas < pon.call(2.5, 0.7, 0.0, 30.0).piernas - 20.0, "la cuesta cansa aunque no corras")
	t.revisar(pon.call(2.5, 0.95, 0.35, 30.0).piernas < pon.call(2.5, 0.5, 0.35, 30.0).piernas - 8.0, "y con peso, más")
	v = Supervivencia.new()
	v.piernas = 100.0
	var entero := v.velocidad(0.7)
	v.piernas = 0.0
	t.revisar(v.velocidad(0.7) < entero * 0.8, "sin aliento se va al %d %%" % roundi(100.0 * v.velocidad(0.7) / entero))
	t.revisar(is_equal_approx(v.velocidad(1.66), v.velocidad(1.9)) and v.velocidad(1.66) * Jugador.PASO / 0.72 > 1.2, "con 91 kg se camina a %.1f m/s, y de ahí no baja" % (v.velocidad(1.66) * Jugador.PASO / 0.72))


## Una partida con más kilos que el límite de ahora abre igual: no se pierde nada, solo vas más lento.
func kilos() -> void:
	var c := Campana.new()
	c.presupuesto = 999999
	c.comprar(&"anemometro")
	var k := Imposible.kit(c)
	t.revisar(k.kilos > 80.0, "el paquete Misión imposible sigue entero: %.1f kg" % k.kilos)
	for tope: Array in [[&"mochila_expedicion", 55.0], [&"mochila_media", 42.0], [&"mochila_ligera", 36.0]]:
		t.revisar(Objeto.CATALOGO[tope[0]].limite == tope[1] and Objeto.CATALOGO[tope[0]].aguanta_kg > tope[1], "%s: corres hasta %d kg" % [Objeto.CATALOGO[tope[0]].nombre, tope[1]])
	t.revisar(Objeto.CATALOGO.values().all(func(d: Dictionary) -> bool: return not d.has("limite") or (d.limite as float) <= 55.0), "ninguna mochila pasa de 55")
	# Cargada de más, ida y vuelta al archivo
	var inv := c.inventario
	inv.espaldar.objetos.clear()
	inv.espaldar.poner(Objeto.nuevo(&"mochila_expedicion"), Vector2i.ZERO)
	inv.ajustar_chaleco()
	for i in 14:
		inv.guardar(Objeto.nuevo(&"placa_acero"))
	var antes := inv.todo().map(func(o: Objeto) -> StringName: return o.id)
	var pesa := inv.kilos()
	t.revisar(inv.carga() > 1.2, "con %.1f kg va muy por encima de %.0f" % [pesa, inv.limite()])
	c.guardar()
	var otra := Campana.cargar()
	var ahora := otra.inventario.todo().map(func(o: Objeto) -> StringName: return o.id)
	antes.sort()
	ahora.sort()
	t.revisar(ahora == antes and is_equal_approx(otra.inventario.kilos(), pesa), "guardar y abrir no le quita nada: %d cosas y %.1f kg" % [ahora.size(), otra.inventario.kilos()])
	t.revisar(not otra.vida.puede_correr(otra.inventario.carga()) and otra.vida.velocidad(otra.inventario.carga()) > 0.3, "no corre, pero anda")


func anemometro() -> void:
	await _abrir()
	_fuera_la_escuadra()
	juego.patrullas.retirar()
	var a := juego.anemometro
	var j := juego.jugador
	Ruedas.herramienta(juego, &"anemometro")
	t.revisar(not a.abierto and "tienda" in juego.hud.aviso, "sin él dice dónde se consigue: «%s»" % juego.hud.aviso)
	t.revisar(Campana.PRECIO.has(&"anemometro"), "se vende por $%d" % Campana.PRECIO.get(&"anemometro", 0))
	juego.inventario.guardar(Objeto.nuevo(&"anemometro"))
	t.revisar(juego.inventario.cuantos(&"anemometro") == 1, "y cabe en lo que llevas")
	juego.clima.poner(Clima.Cielo.NUBLADO)
	juego.clima.mezcla = 1.0
	juego.clima.fijo = true
	await t.esperar(0.3)
	# Al descampado: el sitio de alrededor donde nada tapa el viento
	var limpio := false
	var desde := j.global_position
	for r in [0, 25, 50, 80, 120]:
		for k in 8:
			var p := desde + Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * float(r)
			t._poner_en(Vector3(p.x, juego.mundo.altura(p.x, p.z) + 0.1, p.z))
			await t.cuadros(3)
			a._medir_el_sitio()
			if a.libre == 1.0:
				limpio = true
				break
		if limpio:
			break
	t.revisar(limpio, "a campo abierto el viento llega entero")
	var v := juego.clima.viento()
	var de_donde := atan2(v.x, v.z)           # mirando contra el viento
	j.guinada = de_donde
	Ruedas.herramienta(juego, &"anemometro")
	await t.esperar(2.5)
	t.revisar(a.abierto and a._cuerpo.visible and j.manos_ocupadas and not j.en_mano.visible, "sale en la mano y el arma se guarda")
	var frente := a.marca
	t.revisar(absf(frente - juego.clima.viento().length()) < 0.6, "de frente marca %.1f m/s y sopla a %.1f" % [frente, juego.clima.viento().length()])
	t.revisar(a._letras.viento.text == Hud.decimal(a.marca) or absf(float(String(a._letras.viento.text).replace(",", ".")) - a.marca) < 0.3, "y lo dice la pantalla: %s m/s, %s" % [a._letras.viento.text, a._letras.grados.text])
	t.revisar(absf(a.grados - juego.clima.grados) <= 0.5, "con la temperatura de ahí")
	j.guinada = de_donde + deg_to_rad(60.0)
	await t.esperar(2.5)
	var medio := a.marca
	j.guinada = de_donde + PI
	await t.esperar(2.5)
	t.revisar(medio < frente * 0.7 and medio > frente * 0.3 and a.marca == 0.0, "girado 60 grados marca %.1f, y de espaldas %.1f" % [medio, a.marca])
	t.revisar(a.mas_alto >= frente, "y recuerda lo más alto: %.1f" % a.mas_alto)
	j.guinada = de_donde
	j.postura = Jugador.Postura.ACOSTADO
	await t.esperar(2.5)
	t.revisar(a.marca < frente * 0.75, "a ras del suelo sopla menos: %.1f" % a.marca)
	j.postura = Jugador.Postura.DE_PIE
	await t.esperar(0.6)
	# No para el mundo: se camina con él en la mano, y lo demás lo guarda
	juego.hud.palanca = Vector2(0, -1.0)
	await t.esperar(1.0)
	t.revisar(_va() > 1.5 and a.abierto, "se anda con él en la mano")
	juego.hud.palanca = Vector2.ZERO
	juego._al_tocar(&"fuego")
	await t.esperar(0.8)
	t.revisar(not a.abierto and not a._cuerpo.visible and j.en_mano.visible, "tocar fuego lo guarda y vuelve el arma")
	# Bajo techo no llega nada, y no toca la bala
	juego.anemometro.libre = 1.0
	t.revisar(a.de_frente(de_donde) > 1.0, "lee el viento del clima")
	a.libre = 0.0
	t.revisar(a.de_frente(de_donde) == 0.0, "bajo techo no marca")
	var con := Balistica.aceleracion(Vector3(0, 0, -800.0))
	juego.clima.poner(Clima.Cielo.TORMENTA)
	juego.clima.mezcla = 1.0
	t.revisar(Balistica.aceleracion(Vector3(0, 0, -800.0)) == con, "y el viento no toca la bala: eso queda para la 1.0.0")
