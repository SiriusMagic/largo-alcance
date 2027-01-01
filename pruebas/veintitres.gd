class_name Veintitres
extends RefCounted
## Pruebas de las miras por etapas: 0.23.0, los aumentos de cada una; 0.24.0, su dibujo; 0.25.0, el vidrio.

const CON_ZOOM: Array[StringName] = [&"mira_525", &"mira_636", &"mira_110"]       ## la 4×24 es fija: se prueba en Veintiocho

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


# --- 0.24.0 -----------------------------------------------------------------------------------------

## Dibuja una retícula aparte y anota si algo se fue del vidrio.
class Papel extends Control:
	var mira := &""
	var zoom := 1.0
	var libre := PackedFloat32Array()
	var veces := 0

	func _draw() -> void:
		libre = Reticula.dibujar(self, Vector2(300, 300), 240.0, mira, zoom, Color.BLACK, Color.RED, PackedFloat32Array([60.0, 100.0, 150.0]))
		veces += 1


func reticulas() -> void:
	var papel := Papel.new()
	t.root.add_child(papel)
	for id: StringName in CON_ZOOM:
		var pasos := Armeria.aumentos(id)
		var bien := true
		var antes := 0.0
		for z in pasos:
			papel.mira = id
			papel.zoom = z
			var van := papel.veces
			papel.queue_redraw()
			await t.cuadros(2)
			bien = bien and papel.veces > van and papel.libre.size() == 3 and Reticula.escala(id, z) > antes
			for x in papel.libre:
				bien = bien and x >= 11.0 and x < 215.0
			antes = Reticula.escala(id, z)
		t.revisar(bien and is_equal_approx(antes, 1.0), "el dibujo de la %s crece en cada aumento y deja sitio a los números" % Objeto.CATALOGO[id].corto)
	papel.queue_free()
	await _abrir()
	juego.empunar(&"rifle")
	await t.esperar(0.6)
	var o := juego.inventario.puesto
	o.reticula = &"aro:verde"
	for id: StringName in CON_ZOOM:
		juego.apuntar(false)
		_con_mira(id)
		juego.apuntar(true)
		await t.esperar(0.8)
		var filas := []
		for i in 5:
			juego.jugador.aumento = i
			await t.cuadros(3)
			filas.append(juego.hud._metros_escritos.size())
		t.revisar(filas.slice(2).all(func(n: int) -> bool: return n >= 1), "por la %s se leen las distancias %s" % [Objeto.CATALOGO[id].corto, filas])
	t.revisar(Apariencia.de_reticula(o)[0] == &"aro", "el centro que elegiste sigue ahí con cualquier mira")
	juego.apuntar(false)


# --- 0.25.0 -----------------------------------------------------------------------------------------

func vidrio() -> void:
	await _abrir()
	var j := juego.jugador
	var v := juego.vista_mira
	juego.empunar(&"rifle")
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	juego.clima.fijo = true
	juego.clima.grados = 28
	Principal.campana.minutos = 13 * 60
	await t.esperar(0.6)
	# Luz: toda en el más bajo, y menos en cada paso
	for id: StringName in CON_ZOOM:
		juego.apuntar(false)
		_con_mira(id)
		juego.apuntar(true)
		await t.esperar(0.6)
		var luces: Array[float] = []
		for i in 5:
			j.aumento = i
			luces.append(v.luz_del_vidrio())
		var baja := true
		for i in range(1, 5):
			baja = baja and luces[i] < luces[i - 1]
		t.revisar(baja and luces[0] == 1.0 and luces[-1] >= 0.6, "la %s pierde luz al acercar y nunca queda a oscuras (%.2f)" % [Objeto.CATALOGO[id].corto, luces[-1]])
	# Calor: con aumento y sol, y nada en lo demás
	j.aumento = 0
	var poco := v.calor()
	j.aumento = 4
	_con_mira(&"mira_636")
	j.aumento = 4
	await t.cuadros(3)
	v.lejos = 100.0
	var de_cerca := v.calor()
	v.lejos = 1500.0
	var mucho := v.calor()
	t.revisar(de_cerca == 0.0, "a 100 m no tiembla nada")
	t.revisar(poco == 0.0 and mucho > 0.6 and v._aire.visible, "el calor se ve en 36× (%.2f) y no en 1×" % mucho)
	juego.clima.grados = 8
	t.revisar(v.calor() < mucho * 0.4, "con frío tiembla menos")
	juego.clima.grados = 28
	Ajustes.graficos = 0
	t.revisar(v.calor() == 0.0, "con los gráficos en BAJA se apaga")
	Ajustes.graficos = 1
	juego.clima.poner(Clima.Cielo.LLUVIA)
	juego.clima.mezcla = 1.0
	t.revisar(v.calor() == 0.0, "con lluvia no hay calor")
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	Principal.campana.minutos = 23 * 60
	t.revisar(v.calor() == 0.0, "ni de noche")
	Principal.campana.minutos = 13 * 60
	# La sombra se corre al girar y vuelve
	await t.esperar(2.0)
	var quieto := v.ojo.length()
	for i in 12:
		j.guinada += 0.004
		await t.process_frame
	var girando := v.ojo.length()
	await t.esperar(2.0)
	t.revisar(quieto < 0.3 and girando > quieto + 0.3 and v.ojo.length() < 0.3, "la sombra se corre al girar (%.2f a %.2f) y vuelve sola (%.2f)" % [quieto, girando, v.ojo.length()])
	# La distancia va fuera del vidrio y no pisa ningún botón, con las dos distribuciones y en varias pantallas
	var h := juego.hud
	var tenia := h.size
	var fuera := true
	juego.deriva = 0.4
	h.deriva = 0.4
	v.gotas = 0.6
	for dist: int in 2:
		Ajustes.distribucion = dist
		for tam: Vector2 in [Vector2(1920, 1080), Vector2(2400, 1080), Vector2(2576, 1159), Vector2(1920, 1440)]:
			h.size = tam
			v.size = tam
			h._ubicar_botones()
			var d: Rect2 = h._pasivos[&"distancia"]
			var c := h.centro_mira()
			var libre: bool = c.distance_to(c.clamp(d.position, d.end)) > h.radio_mira() and Rect2(Vector2.ZERO, tam).encloses(d)
			if not libre:
				print("        sobre el vidrio o fuera: ", d, " ", c, " ", h.radio_mira(), " en ", tam, " distribución ", dist)
			for id: StringName in h._botones:
				if Mando.chocan(&"distancia", d, id, h._botones[id]):
					print("        choca con ", id, " en ", tam, " distribución ", dist)
					libre = false
				if id != &"deriva_cero" and Mando.chocan(&"deriva_cero", h._botones[&"deriva_cero"], id, h._botones[id]):
					print("        DERIVA A 0 choca con ", id, " en ", tam, " distribución ", dist)
					libre = false
			fuera = fuera and libre
	h.size = tenia
	v.size = tenia
	juego.deriva = 0.0
	v.gotas = 0.0
	Ajustes.distribucion = 0
	t.revisar(fuera, "la distancia queda fuera del vidrio y no tapa ningún botón")
	# Nada de esto toca a dónde mira ni a dónde va la bala
	var hacia := j.direccion()
	var camara := -j.camara_del_lente().global_basis.z
	t.revisar(hacia.angle_to(camara) < 0.0005 + absf(j.golpe_retroceso), "y el arma sigue apuntando a donde mira la cruz")
	# Sucio y con calor a la vez: las dos capas en orden
	v.gotas = 0.6
	await t.cuadros(3)
	t.revisar(v._aire.visible and v._copia.visible and v._lente.visible and v._aire.get_index() < v._copia.get_index() and v._copia.get_index() < v._lente.get_index(), "con el lente mojado siguen las dos capas, en orden")
	v.gotas = 0.0
	# Visor electrónico: ni calor ni pérdida de luz, y la retícula se aclara
	juego.inventario.clip.objetos.clear()
	juego.inventario.clip.poner(Objeto.nuevo(&"clip_termico"), Vector2i.ZERO)
	juego.vida.pila_gafas = 100.0
	juego._al_tocar(&"gafas")
	await t.esperar(0.3)
	t.revisar(juego.termica() and v.calor() == 0.0 and v.luz_del_vidrio() == 1.0 and juego.hud.tinta_mira().r > 0.8, "por la térmica no hay calor ni se pierde luz, y la retícula va clara")
	juego._al_tocar(&"gafas")
	juego.apuntar(false)
	await t.esperar(0.3)
	t.revisar(not v._aire.visible and not v._copia.visible, "y al soltar la mira se quita todo")
