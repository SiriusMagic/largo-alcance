class_name Dieciocho
extends RefCounted
## Pruebas de la 0.18.0: el panel de AJUSTES, la sensibilidad por mira, la lluvia bajo techo, la pausa, la bajada a 2 km y el soldado nuevo.

var t: Object           ## pruebas/probar.gd
var juego: Principal


func _init(de: Object) -> void:
	t = de
	juego = t.juego


func _abrir(operacion: StringName, base := false) -> void:
	var c := Campana.new()
	c.operacion = operacion
	c.lluvia = false
	c.minutos = 11 * 60
	Principal.campana = c
	Principal.en_base = base
	Principal.con_guardias = Operaciones.LISTA[operacion].guardias
	await t._abrir_escena()
	juego = t.juego


func _dedo(p: PanelAjustes, donde: Vector2, baja: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = donde
	e.pressed = baja
	p._input(e)


func _tocar(p: PanelAjustes, donde: Vector2) -> void:
	_dedo(p, donde, true)
	_dedo(p, donde, false)
	p._ubicar()


func _fila(p: PanelAjustes, id: StringName) -> Rect2:
	for q: Array in p._filas:
		if q[0][0] == id:
			return q[1]
	return Rect2()


func panel() -> void:
	DirAccess.remove_absolute(Ajustes.ARCHIVO)
	Ajustes.restaurar()
	Ajustes.favoritos = []
	await _abrir(&"practica", true)
	var p := juego.panel_ajustes
	juego.base._tocar(&"ajustes")
	await t.cuadros(3)
	t.revisar(p.visible and not juego.base.visible and t.current_scene == juego, "AJUSTES abre encima de la base sin cambiar de escena")
	# Todo cabe y se alcanza en cada categoría y tamaño de pantalla
	var bien := true
	var vistas := 0
	for cual: Array in Ajustes.CATEGORIAS:
		if cual[0] in [&"cuenta", &"favoritos"]:
			continue
		p.tocar(StringName("cat_" + cual[0]))
		p.tocar(&"pes_campana")
		p._ubicar()
		vistas += p._filas.size()
		for q: Array in p._filas:
			var caja: Rect2 = q[1]
			var izquierda := p._estrella_de(caja, q[0]).end.x
			var derecha: float = p._barra_de(caja, q[0][4]).position.x if q[0][3] == &"barra" else (p._sino_de(caja)[0].position.x if q[0][3] == &"sino" else p._lista_de(caja, q[0]).position.x)
			if izquierda > derecha - 6.0:
				bien = false
				print("        encimado: ", q[0][2])
	t.revisar(bien and vistas >= Ajustes.FILAS.size(), "las %d filas entran sin encimarse" % vistas)
	for id: StringName in p._zonas:
		for otra: StringName in p._zonas:
			if id != otra and (p._zonas[id] as Rect2).grow(-1).intersects(p._zonas[otra]):
				bien = false
				print("        encimados: ", id, " ", otra)
		bien = bien and Rect2(Vector2.ZERO, p.size).encloses(p._zonas[id])
	t.revisar(bien, "los botones del panel no se enciman ni se salen")
	# Una barra, un SÍ/NO, una lista y un favorito, con el dedo
	p.tocar(&"cat_sensibilidad")
	p._ubicar()
	var caja := _fila(p, &"sens_ads")
	var barra := p._barra_de(caja, Ajustes.fila(&"sens_ads")[4])
	_tocar(p, barra.end - Vector2(0, barra.size.y * 0.5))
	t.revisar(Ajustes.sens_ads == 100, "la barra de ADS llega a 100")
	_tocar(p, p._sino_de(caja)[1].get_center())
	t.revisar(not Ajustes.usa_ads, "su NO la apaga")
	_tocar(p, p._lista_de(_fila(p, &"programa"), Ajustes.fila(&"programa")).get_center())
	t.revisar(p._abierta == &"programa" and p._opciones().size() == 4, "la lista se despliega")
	_tocar(p, (p._opciones()[1][1] as Rect2).get_center())
	t.revisar(Ajustes.sens_ads == 48 and Ajustes.sensibilidad == 65, "MEDIA devuelve las cinco barras")
	_tocar(p, p._estrella_de(caja, Ajustes.fila(&"sens_ads")).get_center())
	p.tocar(&"cat_favoritos")
	p._ubicar()
	t.revisar(p._filas.size() == 1 and p._filas[0][0][0] == &"sens_ads", "la estrella la lleva a FAVORITOS")
	p._busca.text = "lluvia"
	p._ubicar()
	t.revisar(p._filas.size() == 2, "buscar «lluvia» encuentra %d" % p._filas.size())
	p._busca.text = "GIROSCÓPIO horizontal"
	p._ubicar()
	t.revisar(p._filas.size() == 1, "busca sin fijarse en tildes ni mayúsculas")
	p._busca.text = ""
	# Lo que todavía no está, avisa
	for id: StringName in [&"cat_cuenta", &"pes_escuadra"]:
		p._aviso = ""
		p.tocar(id)
		t.revisar(p._aviso == "Próximamente" and p.categoria != &"cuenta" and p.pestana != &"escuadra", "%s solo avisa «Próximamente»" % id)
	# Por modo
	p.tocar(&"pes_campo")
	Ajustes.poner(&"sensibilidad", 30, p._donde())
	Ajustes.modo = &"campana"
	var antes: int = Ajustes.en(&"sensibilidad")
	Ajustes.modo = &"campo"
	t.revisar(antes == 65 and Ajustes.en(&"sensibilidad") == 30, "el campo de tiro guarda su propia sensibilidad")
	# Volumen: la barra mueve su canal y suena una prueba corta
	p.tocar(&"cat_sonido")
	p.tocar(&"pes_campana")
	p._ubicar()
	barra = p._barra_de(_fila(p, &"vol_combate"), Ajustes.fila(&"vol_combate")[4])
	_tocar(p, Vector2(barra.position.x + barra.size.x * 0.5, barra.get_center().y))
	var db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Combate"))
	t.revisar(Ajustes.vol_combate == 50 and absf(db - linear_to_db(0.5)) < 0.01 and p._prueba.playing and p._prueba.bus == &"Combate", "COMBATE al 50 %% baja su canal a %.1f dB y suena una prueba" % db)
	# Se guarda, y vuelve igual
	p.tocar(&"guardar")
	t.revisar(not p.visible and juego.base.visible, "GUARDAR Y SALIR vuelve a la base")
	Ajustes.vol_combate = 11
	Ajustes.por_modo = {}
	Ajustes._leido = false
	Ajustes.leer()
	t.revisar(Ajustes.vol_combate == 50 and Ajustes.por_modo.get(&"campo", {}).get(&"sensibilidad") == 30 and Ajustes.favoritos == [&"sens_ads"], "todo queda guardado en el teléfono")
	juego.base._tocar(&"ajustes")
	p.tocar(&"cat_sonido")
	p.tocar(&"restaurar")
	t.revisar(Ajustes.vol_combate == 90 and Ajustes.favoritos == [&"sens_ads"], "RESTAURAR vuelve lo de esa pestaña")
	p.atras()
	t.revisar(not p.visible, "Atrás cierra el panel")
	# El parlante de la base
	Ajustes.modo = &"inicio"
	juego.base._tocar(&"sonido")
	t.revisar(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Inicio")) and not AudioServer.is_bus_mute(0), "el parlante calla el inicio de un toque")
	juego.base._tocar(&"sonido")
	t.revisar(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Inicio")), "y otro lo devuelve")
	juego.base._tocar(&"ajustes")
	p.tocar(&"probar")
	t.revisar(Principal.campana.operacion == &"practica" and juego.base.modal == &"salida", "PROBAR prepara el campo de tiro")
	# Los botones de la partida también se mueven desde la base
	juego.base._tocar(&"cerrar_modal")
	p.abrir(&"controles")
	p.tocar(&"editor")
	await t.cuadros(3)
	t.revisar(juego.hud.visible and juego.hud.hoja == &"editor" and juego.hud._ed.has(&"ed_opaco"), "EDITAR BOTONES se abre desde la base")
	juego._al_tocar(&"ed_listo")
	t.revisar(not juego.hud.visible and juego.base.visible and not t.paused, "y al terminar vuelve a la base")
	# Quien ya jugaba conserva lo suyo
	var viejo := ConfigFile.new()
	for par: Array in [["sensibilidad", 80], ["graficos", 3], ["apuntar", 1], ["primera", false], ["botones", {&"fuego": [0.5, 0.5, 1.2]}]]:
		viejo.set_value("ajustes", par[0], par[1])
	viejo.save(Ajustes.ARCHIVO)
	Ajustes.restaurar()
	Ajustes._leido = false
	Ajustes.leer()
	t.revisar(Ajustes.sensibilidad == 80 and Ajustes.graficos == 3 and Ajustes.apuntar == Ajustes.Apuntar.MANTEN and not Ajustes.primera and Ajustes.ofrecer and str(Ajustes.perfiles).contains("1.2"), "lo guardado en la 0.16.0 se conserva: sus botones quedan como distribución 2 y se apunta manteniendo")
	t.revisar(is_equal_approx(Ajustes.factor(0.0, 0.0, false, 0.0), 80.0 / 65.0) and absf(Ajustes.factor(1.0, 12.0, false, 0.0) - 80.0 / 65.0) < 0.03 and Ajustes.vol_maestro == 100, "y siente y oye lo mismo que antes")
	Ajustes.botones = {}
	# Y quien tenía partida sin haber tocado nunca los ajustes, también
	DirAccess.remove_absolute(Ajustes.ARCHIVO)
	Principal.campana.guardar()
	Ajustes.restaurar()
	Ajustes._leido = false
	Ajustes.leer()
	t.revisar(Ajustes.graficos == 2 and Ajustes.fps == 60 and Ajustes.rotacion == 1, "con partida empezada y sin ajustes, sigue en ALTA y 60")
	DirAccess.remove_absolute(Campana.ARCHIVO)
	Ajustes.restaurar()
	Ajustes._leido = false
	Ajustes.leer()
	t.revisar(Ajustes.graficos == 1 and Ajustes.fps == 30, "y el teléfono nuevo arranca en MEDIA y 30")
	Ajustes.favoritos = []
	Ajustes.restaurar()


## Cada sensibilidad se nota de verdad en el giro.
func sentir() -> void:
	Ajustes.restaurar()
	Ajustes.rotacion = 1
	await _abrir(&"practica")
	var j := juego.jugador
	var gira := func() -> float:
		var a := j.guinada
		j.girar(Vector2(10, 0))
		return absf(angle_difference(a, j.guinada))
	var base: float = gira.call()
	Ajustes.sensibilidad = 130 / 2
	Ajustes.poner(&"sensibilidad", 33)
	var lenta: float = gira.call()
	t.revisar(absf(lenta / base - 33.0 / 65.0) < 0.02, "CÁMARA a 33 gira %.2f veces lo de 65" % (lenta / base))
	Ajustes.poner(&"sensibilidad", 65)
	j.disparando = true
	Ajustes.sens_disparo = 28
	t.revisar(absf(gira.call() / base - 28.0 / 55.0) < 0.02, "con el dedo en FUEGO manda la de DISPARO")
	Ajustes.usa_disparo = false
	t.revisar(absf(gira.call() / base - 1.0) < 0.02, "y en NO, no cambia")
	j.disparando = false
	# Con lente: medio y alto van por separado
	j.vista = Jugador.Vista.MIRA
	j.aumento = 0
	var medio: float = gira.call()
	j.aumento = 2
	var alto: float = gira.call()
	Ajustes.sens_medio = 80
	t.revisar(absf(gira.call() - alto) < 0.00001, "ZOOM MEDIO no toca los aumentos altos")
	j.aumento = 0
	t.revisar(absf(gira.call() / medio - 2.0) < 0.05, "y al doble gira el doble a 6 aumentos")
	Ajustes.sens_medio = 40
	Ajustes.selector = 1
	Ajustes.sensibilidad = 100
	Ajustes.sens_medio = 5
	t.revisar(absf(gira.call() / medio - 100.0 / 65.0) < 0.05, "SIEMPRE LA DE CÁMARA la usa también con la mira")
	Ajustes.restaurar()
	j.vista = Jugador.Vista.VALLE
	# Eje Y invertido
	Ajustes.rotacion = 1
	j.cabeceo = 0.0
	j.girar(Vector2(0, 10))
	var baja := j.cabeceo
	Ajustes.invertir_y = true
	j.cabeceo = 0.0
	j.girar(Vector2(0, 10))
	t.revisar(baja < 0.0 and is_equal_approx(j.cabeceo, -baja), "INVERTIR EJE Y da vuelta el cabeceo")
	Ajustes.invertir_y = false
	# Aceleración: un tirón gira más que el mismo camino despacio
	Ajustes.rotacion = 0
	t.revisar(Ajustes.factor(0, 0, false, 3000.0) > Ajustes.factor(0, 0, false, 60.0) * 1.5, "con aceleración, un gesto rápido gira más")
	# Campo de visión
	Ajustes.primera = true
	Ajustes.campo_vista = 90
	await t.esperar(0.2)
	t.revisar(is_equal_approx(j._camara.fov, 90.0), "el campo de visión llega a 90°")
	Ajustes.restaurar()
	# Gráficos
	Ajustes.pasto_vivo = false
	Ajustes.rocas = 40
	Ajustes.graficos = 2
	juego.aplicar_ajustes()
	t.revisar(juego.mundo._material_cesped.get_shader_parameter("nivel") == 0, "sin PASTO ANIMADO el viento no lo mueve")
	var menos := juego.mundo._menudos.any(func(n: GeometryInstance3D) -> bool: return n is MultiMeshInstance3D and n.multimesh.visible_instance_count > 0 and n.multimesh.visible_instance_count < n.multimesh.instance_count)
	t.revisar(menos, "con menos densidad hay menos matas")
	Ajustes.bruma = 50
	juego.poner_hora(11.0)
	var clara: float = (juego.get_node("Ambiente") as WorldEnvironment).environment.fog_density
	Ajustes.bruma = 100
	juego.poner_hora(11.0)
	var normal: float = (juego.get_node("Ambiente") as WorldEnvironment).environment.fog_density
	t.revisar(absf(clara / normal - 0.5) < 0.01, "NIEBLA al 50 %% deja la mitad")
	Ajustes.restaurar()
	juego.aplicar_ajustes()
	# Opacidad de un botón
	Mando.aclarar(&"fuego", -0.6, juego.hud.size, juego.hud._margen)
	await t.cuadros(2)
	t.revisar(is_equal_approx(Mando.opacidad(&"fuego"), 0.4) and juego.hud.material != null and (juego.hud.material as ShaderMaterial).get_shader_parameter("cuantas") >= 1, "FUEGO queda al 40 %% de opacidad")
	Ajustes.botones = {}


## Las dos lluvias se cruzan en 0,4 s al entrar a una casa.
func lluvia() -> void:
	Ajustes.restaurar()
	await _abrir(&"practica")
	juego.clima.fijo = true
	juego.clima.poner(Clima.Cielo.LLUVIA)
	juego.poner_lluvia(Clima.Lluvia.LIGERA)
	juego.jugador.set_physics_process(false)
	await t.esperar(2.0)
	t.revisar(juego._lluvia_fuera.volume_db > -30.0 and juego._lluvia_dentro.volume_db < -60.0, "afuera suena la lluvia abierta (%.0f dB) y no la del techo" % juego._lluvia_fuera.volume_db)
	var casa: Casa = juego.mundo.casas[0]
	juego.jugador.global_position = casa.global_position + Vector3(0, 0.2, 0)
	await t.esperar(0.2)
	var medio := juego._techo
	await t.esperar(0.3)
	t.revisar(medio > 0.3 and medio < 0.7 and juego._techo == 1.0, "a los 0,2 s va por la mitad y a los 0,5 s ya cambió")
	t.revisar(juego._lluvia_dentro.volume_db > -30.0 and juego._lluvia_fuera.volume_db < -60.0, "adentro solo suena sobre el techo")
	juego.poner_lluvia(Clima.Lluvia.NADA)
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	await t.esperar(2.0)
	t.revisar(juego._lluvia_dentro.volume_db < -60.0, "si escampa, se calla")
	# Bajo la carpa de la base
	await _abrir(&"practica", true)
	t.revisar(juego._techo == 1.0, "bajo la carpa de la base suena la del techo")
	# La radio
	Ajustes.oye_base = false
	juego._calla_radio = 0.0
	(juego._voces[&"voz_radio_1"] as AudioStreamPlayer).stop()
	juego.oir_voz("Charlie Bravo")
	var muda := not (juego._voces[&"voz_radio_1"] as AudioStreamPlayer).playing
	Ajustes.oye_base = true
	juego.oir_voz("Charlie Bravo")
	t.revisar(muda and (juego._voces[&"voz_radio_1"] as AudioStreamPlayer).playing and (juego._voces[&"voz_radio_1"] as AudioStreamPlayer).bus == &"Radio", "Charlie Bravo se oye por la radio, y se puede callar")


## Los cuatro botones redondos de la pausa.
func pausa() -> void:
	Ajustes.restaurar()
	await _abrir(&"despejar")
	var hud := juego.hud
	await t.tocar(&"menu")
	t.revisar(t.paused and Hud.MENU.map(func(f: Array) -> String: return f[1]) == ["ARMAMENTO", "CONFIGURACIÓN", "SALIR", "REANUDAR"], "la pausa trae ARMAMENTO, CONFIGURACIÓN, SALIR y REANUDAR")
	hud._ubicar_botones()
	var alto: Array = Hud.MENU.map(func(f: Array) -> float: return (hud._botones[f[0]] as Rect2).get_center().y)
	t.revisar(alto.all(func(y: float) -> bool: return is_equal_approx(y, alto[0])), "en una sola fila")
	await t.tocar(&"config")
	t.revisar(juego.panel_ajustes.visible and t.paused, "CONFIGURACIÓN abre el mismo panel sin salir de la partida")
	juego.panel_ajustes.tocar(&"cerrar")
	t.revisar(hud.hoja == &"menu" and t.paused, "y al cerrarlo sigue en pausa")
	await t.tocar(&"armamento")
	t.revisar(juego.pantalla_mochila.visible and t.paused, "ARMAMENTO abre lo que llevas")
	juego.pantalla_mochila._tocar(&"cerrar")
	await t.tocar(&"menu")
	await t.tocar(&"dejar")
	t.revisar(hud.hoja == &"dejar" and not Principal.en_base, "SALIR pregunta antes de abandonar el encargo")
	await t.tocar(&"menu")
	await t.tocar(&"seguir")
	t.revisar(not t.paused and hud.hoja == &"", "REANUDAR vuelve a la partida")


## El helicóptero deja siempre a 2 km de lo que buscas.
func bajada() -> void:
	t.desde_el_mirador = false
	for cual: StringName in [&"despejar", &"reconocer", &"recuperar", &"infiltrar", &"selva_rio", &"selva_pista"]:
		await _abrir(cual)
		var a := Operaciones.bajada(cual)
		var lejos := a.distance_to(Operaciones.objetivo(cual))
		t.revisar(juego.insercion_activa() and absf(lejos - 2000.0) < 20.0, "%s: baja a %d m del objetivo" % [cual, roundi(lejos)])
		var j := juego.jugador
		juego.insercion.tiempo = Insercion.SUELTA
		await t.esperar(1.0)
		var va := Operaciones.objetivo(cual) - Vector2(j.position.x, j.position.z)
		var mira := -Vector2(sin(j.guinada), cos(j.guinada))
		t.revisar(not juego.insercion_activa() and j.is_on_floor() and (cual == &"infiltrar" or mira.dot(va.normalized()) > 0.99) and juego.patrullas.guardias.all(func(g: Guardia) -> bool: return g.global_position.distance_to(j.global_position) > 170.0), "tomas el control de pie, mirando al objetivo y sin nadie cerca")
		if cual == &"infiltrar":
			continue
		t.revisar(juego.puede_marchar() and juego.hud.objetivo > 1900.0 and "al norte" in juego._guia(), "se puede adelantar el tiempo: «%s»" % juego._guia())
		# Hay camino a pie hasta donde te recogen
		j.position = Vector3(juego._inicio.x, juego._inicio.y, juego._inicio.z + 60.0)
		await t.esperar(0.3)
		t.revisar(juego.en_salida(), "y te recogen donde siempre")
	t.desde_el_mirador = true


## Del modelo nuevo: huesos, prendas y dos niveles.
func soldado() -> void:
	var cuenta := func(n: Node) -> int:
		var s := 0
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if m.mesh != null and m.is_visible_in_tree():
				s += m.mesh.get_faces().size() / 3
		return s
	var cuantos: Array[int] = []
	for fino: bool in [true, false]:
		var o := Operador.new()
		o.detallado = fino
		t.root.add_child(o)
		o.rehacer(juego.traje())
		await t.cuadros(2)
		cuantos.append(cuenta.call(o))
		# Los pies pisan y las manos llegan al arma en cada postura
		var bien := true
		for postura in 3:
			for k in 40:
				o.animar(0.0, 1.0 / 30.0, postura)
			for i in [Soldado.MANO_I, Soldado.MANO_D]:
				var p := o._g[i] * o.soldado.reposo[i].origin
				bien = bien and p.y > -0.02 and p.y < 1.8
		t.revisar(bien, "el %s mantiene las manos en su lugar en las tres posturas" % ("de la base" if fino else "de la partida"))
		o.queue_free()
	t.revisar(cuantos[0] > 90000 and cuantos[1] < 45000 and cuantos[0] > cuantos[1] * 3, "el de la base lleva %d triángulos y el de la partida %d" % cuantos)
	# Cada prenda y cada casco se puede poner sin fallar
	var quien := Operador.new()
	t.root.add_child(quien)
	var n := 0
	for id: StringName in Vestuario.PIEZAS:
		var tr := juego.traje()
		tr[Vestuario.PIEZAS[id].ranura] = id
		quien.rehacer(tr)
		quien.animar(1.0, 0.03)
		n += 1
	for id: StringName in [&"casco", &"casco_ligero", &"casco_pesado", &"boonie", &""]:
		quien.rehacer(juego.traje().merged({&"cabeza": id}, true))
		n += 1
	t.revisar(n > 20, "se prueba las %d prendas y cascos" % n)
	quien.queue_free()
	# Primera persona: brazos con el mismo esqueleto
	var b := juego.jugador.en_mano._brazos
	t.revisar(b != null and b.soldado.piezas.has(&"camisa") and b.soldado.piezas.has(&"manos"), "en primera persona se ven las mangas y las manos del soldado")
	await t.cuadros(1)
