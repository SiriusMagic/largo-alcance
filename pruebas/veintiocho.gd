class_name Veintiocho
extends Veintitres
## Pruebas de la 0.28.0: la mira 4×24, su escala para medir a ojo y la ayuda.


## Los metros que lee quien pone los pies de `g` en la línea y busca dónde la curva toca una cabeza a esa altura.
func _leer(g: Guardia, alto: float) -> float:
	var cam := juego.jugador.camara_activa()
	var pies := cam.unproject_position(g.global_position)
	var cabeza := cam.unproject_position(g.global_position + Vector3(0, alto, 0))
	var mide := (pies.y - cabeza.y) / juego.hud.pixeles_por_mil()
	var mejor := 0.0
	var menor := INF
	for m in range(200, 701, 2):
		var falta := absf(Reticula.BASE_Y - Reticula.en_la_curva(m).y - mide)
		if falta < menor:
			menor = falta
			mejor = m
	return mejor


func escala() -> void:
	await _abrir()
	var j := juego.jugador
	var h := juego.hud
	juego.empunar(&"rifle")
	await t.esperar(0.6)
	_con_mira(&"mira_4")
	juego.apuntar(true)
	await t.esperar(1.0)
	t.revisar(j.zoom() == 4.0 and h.con_escala(), "la mira 4×24 da 4 aumentos")
	juego._al_tocar(&"mas")
	juego._al_tocar(&"menos")
	t.revisar(j.zoom() == 4.0 and j.parte_del_zoom() == 0.0 and juego.vista_mira.luz_del_vidrio() == 1.0, "y son fijos, con toda la luz")
	# Un enemigo de pie, a cada distancia: lo que dice la escala contra lo que hay
	var g: Guardia = juego.patrullas.guardias[0]
	for d: float in [200.0, 300.0, 400.0, 500.0, 600.0, 700.0]:
		var va := Vector3(-sin(j.guinada), 0, -cos(j.guinada)) * d
		g.global_position = Vector3(j.ojos().x, j.ojos().y - 8.0, j.ojos().z) + va
		j.mirar_a(g.global_position)
		j.cabeceo += Reticula.BASE_Y * Balistica.MIL
		j.guinada += Reticula.en_la_curva(d).x * Balistica.MIL / cos(j.cabeceo)
		await t.esperar(0.15)
		var hay := g.global_position.distance_to(j.ojos())
		var leido := _leer(g, Reticula.ALTO_ENEMIGO)
		var bajo := _leer(g, 1.84)
		var altos := _leer(g, 1.92)
		t.revisar(absf(leido - hay) <= d * 0.015, "a %d m la escala dice %d (de %d a %d según el turbante o la gorra)" % [d, leido, altos, bajo])
		var c := h.centro_mira()
		var pies := (j.camara_activa().unproject_position(g.global_position) - c) / h.pixeles_por_mil()
		var cabeza := (j.camara_activa().unproject_position(g.global_position + Vector3(0, Reticula.ALTO_ENEMIGO, 0)) - c) / h.pixeles_por_mil()
		t.revisar(absf(pies.y - Reticula.BASE_Y) < 0.25 and cabeza.distance_to(Reticula.en_la_curva(d)) < 0.35, "        y con los pies en la línea, la cabeza cae en su marca")
	# Con el dibujo de la figura de lejos, que es la que se ve a esas distancias
	var alta := FiguraGuardia.lejana(0, false, false, false).get_aabb()
	t.revisar(absf(alta.end.y - Reticula.ALTO_ENEMIGO) < 0.03 and absf(alta.position.y) < 0.03, "el enemigo de lejos mide %.2f m" % alta.end.y)
	# Cabe entera en el vidrio; con 5 aumentos ya casi no, y con 25 no
	var esquina := Vector2(-6.5 * Reticula.PASO_LADO, Reticula.BASE_Y + 3.0).length()
	var cabe := func(zoom: float) -> float: return VistaMira.NORMAL * 0.5 * 1000.0 * 2.0 * tan(deg_to_rad(Jugador.CAMPO_BASE / zoom) * 0.5)
	t.revisar(esquina < cabe.call(4.0) * 0.93 and esquina > cabe.call(5.0) * 0.93 and Reticula.en_la_curva(200.0).length() > cabe.call(25.0), "la escala cabe con 4 aumentos (%.0f de %.0f), y no con 5 ni con 25" % [esquina, cabe.call(4.0)])
	# Las puntas: la misma cuenta que ya usan las demás miras
	var p := Reticula.puntas_de(h.caidas, 0.0)
	t.revisar(p.size() == 3 and p[0][0] == 600 and p[1][0] == 1000 and p[2][0] == 1400 and is_equal_approx(p[1][1], h.caidas[9]), "tres puntas abajo: %s" % [p.map(func(q: Array) -> int: return q[0])])
	var bien := true
	for k in 160:
		var q := Reticula.puntas_de(h.caidas, k * 0.1)
		bien = bien and q.size() <= 3 and q.all(func(v: Array) -> bool: return v[1] >= 3.4 and v[1] <= 18.6)
	t.revisar(bien, "y con cualquier elevación ninguna pisa la del centro ni se sale")
	# La cruz no se corre al girar las torretas
	var antes := h.centro_mira()
	var hacia := j.direccion()
	juego._girar(1.5, 0.6)
	await t.cuadros(3)
	t.revisar(h.centro_mira() == antes and j.direccion().angle_to(hacia) < 0.0001, "girar elevación o deriva no mueve el centro")
	juego._girar(-1.5, -0.6)
	# Se guarda y se vuelve a abrir
	var otra := Campana.de_texto(Principal.campana.a_texto())
	t.revisar(otra.inventario.puesto.mira == &"mira_4", "la partida guarda la mira nueva")
	# Con visor térmico y verde
	for clip: StringName in [&"clip_termico", &"clip_verde"]:
		juego.inventario.clip.objetos.clear()
		juego.inventario.clip.poner(Objeto.nuevo(clip), Vector2i.ZERO)
		juego.vida.pila_gafas = 100.0
		juego._al_tocar(&"gafas")
		await t.esperar(0.3)
		t.revisar(juego.nocturna and juego.zoom_digital() == 1.0 and j.zoom() == 4.0, "con %s no pasa a zoom digital" % Objeto.CATALOGO[clip].nombre)
		juego._al_tocar(&"gafas")
	juego.apuntar(false)


func escala_ayuda() -> void:
	await _abrir()
	var h := juego.hud
	var sabia := Ajustes.sabe_medir
	Ajustes.sabe_medir = false
	juego.empunar(&"rifle")
	await t.esperar(0.6)
	_con_mira(&"mira_525")
	juego.apuntar(true)
	await t.esperar(0.8)
	t.revisar(h._botones.has(&"mas") and not h._botones.has(&"como_medir"), "las otras miras siguen con − y +")
	_con_mira(&"mira_4")
	await t.cuadros(3)
	t.revisar(not h._botones.has(&"mas") and h._botones.has(&"como_medir") and h._botones.has(&"subir"), "la 4×24 cambia − y + por CÓMO MEDIR")
	t.revisar(h._boton_en((h._botones[&"como_medir"] as Rect2).get_center()) == &"como_medir", "y el dedo la encuentra")
	juego._al_tocar(&"como_medir")
	await t.cuadros(2)
	t.revisar(h.medir_abierto and Ajustes.sabe_medir and h._botones.has(&"medir_cerrar"), "CÓMO MEDIR abre la ayuda")
	t.revisar(Rect2(Vector2.ZERO, h.size).encloses(h._marco_medir()), "y cabe en la pantalla")
	t.revisar(h._boton_en(h._marco_medir().get_center()) == &"medir_cerrar", "tocarla en cualquier parte la cierra")
	juego._al_tocar(&"medir_cerrar")
	await t.cuadros(2)
	t.revisar(not h.medir_abierto and h._botones.has(&"como_medir"), "un toque la cierra")
	h.medir_abierto = true
	juego.apuntar(false)
	await t.esperar(0.5)
	t.revisar(not h.medir_abierto, "al bajar la mira se cierra sola")
	Ajustes.sabe_medir = sabia
	# En las dos distribuciones y varias pantallas no pisa ningún botón
	juego.apuntar(true)
	await t.esperar(0.6)
	var tenia := h.size
	var bien := true
	for dist: int in 2:
		Ajustes.distribucion = dist
		for tam: Vector2 in [Vector2(1920, 1080), Vector2(2400, 1080), Vector2(2576, 1159), Vector2(1920, 1440)]:
			h.size = tam
			juego.vista_mira.size = tam
			h._ubicar_botones()
			for id: StringName in h._botones:
				if id != &"como_medir" and Mando.chocan(&"como_medir", h._botones[&"como_medir"], id, h._botones[id]):
					print("        choca con ", id, h._botones[id], " en ", h._botones[&"como_medir"], h._botones[&"bajar"], tam, " distribución ", dist)
					bien = false
	h.size = tenia
	juego.vista_mira.size = tenia
	Ajustes.distribucion = 0
	t.revisar(bien, "CÓMO MEDIR no tapa ningún botón")
	juego.apuntar(false)
	# Se compra y se pone como las demás
	var c := Principal.campana
	t.revisar(Objeto.CATALOGO[&"mira_4"].pieza == &"mira" and c.precio(&"mira_4") > 0 and Objeto.nuevo(&"mira_4").nombre() != "", "está en la tienda a $%d" % c.precio(&"mira_4"))
