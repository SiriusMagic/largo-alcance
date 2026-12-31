class_name Veintitres
extends RefCounted
## Pruebas de las miras por etapas: 0.23.0, los aumentos de cada una.

var t: Object           ## pruebas/probar.gd
var juego: Principal


func _init(de: Object) -> void:
	t = de
	juego = t.juego


func _abrir() -> void:
	await Diecinueve.new(t)._abrir(&"despejar", false, func(c: Campana) -> void: c.dificultad = 1)
	juego = t.juego
	for g in juego.patrullas.guardias:
		g.set_physics_process(false)
		g.position.y -= 400.0
	juego.patrullas.set_physics_process(false)


func _con_mira(id: StringName) -> void:
	juego.inventario.puesto.mira = id
	juego.vestir()


func aumentos() -> void:
	await _abrir()
	var j := juego.jugador
	juego.empunar(&"rifle")
	await t.esperar(0.6)
	var topes := {&"mira_110": [1.0, 10.0], &"mira_525": [5.0, 25.0], &"mira_636": [6.0, 36.0]}
	for id: StringName in topes:
		juego.apuntar(false)
		_con_mira(id)
		juego.apuntar(true)
		await t.esperar(0.7)
		var visto: Array[float] = [j.zoom()]
		var campos: Array[float] = [j.campo()]
		for i in 7:
			juego._al_tocar(&"mas")
			if j.zoom() != visto[-1]:
				visto.append(j.zoom())
				campos.append(j.campo())
		t.revisar(visto[0] == topes[id][0] and visto[-1] == topes[id][1] and visto.size() == 5, "%s va de %d a %d: %s" % [Objeto.CATALOGO[id].nombre, topes[id][0], topes[id][1], visto])
		var baja := true
		for i in range(1, campos.size()):
			baja = baja and campos[i] < campos[i - 1]
		t.revisar(baja, "y cada paso acerca más que el anterior")
		await t.cuadros(3)
		t.revisar(absf(2.0 * atan(j.camara_del_lente().size * 0.5 / j.camara_del_lente().near) - j.campo()) < 0.0005, "la cámara sigue ese aumento")
	# Cambiar de mira con la vista puesta, en un paso alto
	j.aumento = 4
	_con_mira(&"mira_110")
	t.revisar(j.zoom() == 10.0, "al cambiar la mira se queda en un paso que existe (%d×)" % int(j.zoom()))
	# A 1 aumento es igual que alrededor, y no corta a quien está cerca
	j.aumento = 0
	await t.esperar(0.6)
	t.revisar(absf(j.campo() - deg_to_rad(j.camara_de_afuera().fov)) < 0.01, "en 1× se ve igual por dentro y por fuera de la mira")
	t.revisar(j.camara_del_lente().near < 1.0, "y se ve a alguien a un paso (%.2f m)" % j.camara_del_lente().near)
	j.aumento = 4
	await t.esperar(0.1)
	t.revisar(j.camara_del_lente().near > 0.1, "y con más aumento sigue en su sitio")
	# La térmica: donde el lente llega solo, no gasta de más
	juego.inventario.clip.objetos.clear()
	juego.inventario.clip.poner(Objeto.nuevo(&"clip_termico"), Vector2i.ZERO)
	juego.vida.pila_gafas = 100.0
	juego._al_tocar(&"gafas")
	await t.esperar(0.3)
	j.aumento = 0
	var uno := juego.zoom_digital()
	j.aumento = 4
	t.revisar(juego.termica() and uno == 1.0 and is_equal_approx(juego.zoom_digital(), 2.5), "la térmica en la 1-10 pasa a digital después de 4× (%.1f)" % juego.zoom_digital())
	juego._al_tocar(&"gafas")
	# El telémetro sigue con los suyos
	juego.apuntar(false)
	j.cambiar_vista(Jugador.Vista.TELEMETRO)
	t.revisar(j.zoom() == 4.0 and j.aumentos().size() == 3, "el telémetro conserva sus aumentos")
	j.cambiar_vista(Jugador.Vista.VALLE)
	# En todos los rifles que la llevan
	var bien := true
	for id: StringName in Armeria.FORMAS:
		var o := Objeto.nuevo(id).completar()
		o.mira = &"mira_636"
		juego.inventario.arnes.objetos.clear()
		juego.inventario.arnes.objetos.append(o)
		juego.vestir()
		juego.apuntar(true)
		await t.esperar(0.3)
		bien = bien and j.con_lente() and j.zoom() == 6.0
		juego.apuntar(false)
		await t.esperar(0.1)
	t.revisar(bien, "los %d rifles usan los aumentos de la mira que llevan" % Armeria.FORMAS.size())
	# Las demás armas acercan cada una lo suyo
	var campo := {}
	for id: StringName in [&"carabina", &"escopeta", &"subfusil", &"ametralladora"]:
		juego.inventario.colgada.objetos.clear()
		juego.inventario.colgada.objetos.append(Objeto.nuevo(id).completar())
		juego.vestir()
		juego.empunar(&"larga")
		juego.vestir()
		juego._cambio = 0.0
		juego.apuntar(true)
		await t.esperar(0.8)
		campo[id] = j.camara_activa().fov
		juego.apuntar(false)
		await t.esperar(0.2)
	t.revisar(campo[&"ametralladora"] < campo[&"carabina"] and campo[&"carabina"] < campo[&"escopeta"] and absf(campo[&"escopeta"] - 50.0) < 1.0, "sin mira de aumento, cada clase acerca lo suyo: %s" % [campo])
	# Una partida vieja abre y su mira tiene los pasos nuevos
	var vieja: Campana = t._leer("0.14.0")
	t.revisar(Armeria.aumentos(vieja.inventario.puesto.mira)[-1] == 25.0, "la mira de una partida vieja llega a 25")
