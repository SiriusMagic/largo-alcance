extends "res://herramientas/fotos_veintisiete.gd"
## Capturas de la 0.30.0: el buscado de la foto, en el valle y en la finca.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 2576x1159 --fixed-fps 10 -s herramientas/fotos_treinta.gd -- <toma> ...


func toma_vistas() -> void:
	await _llega(&"despejar")
	var espacio := juego.get_world_3d().direct_space_state
	for r in juego.mundo.ruinas:
		for t in r.troneras:
			var ojo := t.centro - Vector3(t.sale.x, 0, t.sale.y) * 0.9 + Vector3(0, t.repisa + 0.17, 0)
			var ve := []
			for k: Dictionary in juego.mundo.puertas:
				var f: Vector2 = k.p + k.sale * 1.8
				if f.distance_to(Vector2(-190, 120)) > 160.0:
					continue
				var a := Vector3(f.x, juego.mundo.altura(f.x, f.y) + 1.1, f.y)
				if espacio.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, a, 1)).is_empty():
					ve.append([roundi(a.distance_to(ojo)), roundi(f.x), roundi(f.y)])
			if not ve.is_empty():
				print("foto ruina ", r.forma, " ", r.position.snapped(Vector3.ONE), " repisa ", t.repisa, " ve ", ve.size(), " ", ve)


func _empieza(op: StringName, n := 7) -> Identificar:
	Identificar.semilla = n
	await llegar(op, 38.0, 700.0, Operaciones.LISTA[op].hora)
	Ajustes.primera = true
	var e := juego.encargo as Identificar
	var j := juego.jugador
	j.global_position = e.desde_el_boquete(-0.18, 1.42)
	j.velocity = Vector3.ZERO
	j.postura = Jugador.Postura.DE_PIE
	await esperar(0.3)
	e._inicio_mira()
	await esperar(0.5)
	return e


func _datos(e: Identificar) -> void:
	print("foto casas ", e.puertas.map(func(k: Dictionary) -> Array: return [k.nombre, (k.p as Vector2).snapped(Vector2.ONE), (k.plazas as Array).size(), roundi(e.desde_el_boquete(0, 0).distance_to(Vector3(k.p.x, 0, k.p.y)))]))
	print("foto gente ", e.vecinos.map(func(v: Vecino) -> Array: return [v.papel, Vecino.Hace.keys()[v.hace], v.global_position.snapped(Vector3.ONE)]))
	print("foto guardias ", juego.patrullas.guardias.map(func(g: Guardia) -> Vector3: return g.global_position.snapped(Vector3.ONE)))


func _llega_a_ver(e: Identificar, v: Vecino) -> void:
	if v.adentro():
		v._queda = 0.0
	for i in 120:
		await esperar(0.2)
		if v.afuera() and v.hace in [Vecino.Hace.CAMINA, Vecino.Hace.ESPERA] and e.observador_ve_desde(juego.jugador.ojos(), v) and e.observador.ve(v.centro()):
			break


func _sostener(v: Vecino, cuadros_: int) -> void:
	for i in cuadros_:
		juego.jugador.mirar_a(v.centro())
		await esperar(0.1)


func _escena(op: StringName) -> void:
	var e := await _empieza(op)
	_datos(e)
	var c := String(op)
	await esperar(3.5)
	await guardar("30-%s-1-empieza" % c)
	juego._al_tocar(&"ver_foto")
	await esperar(1.0)
	await guardar("30-%s-2-foto" % c)
	juego._al_tocar(&"ver_foto")
	await esperar(0.8)
	juego._al_tocar(&"agacharse")
	await esperar(0.8)
	juego.jugador.mirar_a(e.observador.global_position + Vector3(-0.2, 0.9, -0.3))
	await esperar(0.5)
	await guardar("30-%s-4-observador" % c)


## Por la mira, a 15 y 25 aumentos: el buscado, y cada parecido.
func _por_la_mira(op: StringName) -> void:
	var e := await _empieza(op)
	var c := String(op)
	juego._al_tocar(&"agacharse")
	await esperar(0.8)
	juego._cambiar_vista(Jugador.Vista.MIRA)
	juego.jugador.aumento = 4
	await esperar(0.6)
	var k := 0
	for v in e.vecinos.filter(func(q: Vecino) -> bool: return q.papel != &"civil"):
		await _llega_a_ver(e, v)
		await _sostener(v, 6)
		k += 1
		await guardar("30-%s-m%d-%s" % [c, k, v.papel])
		await _sostener(v, 22)
		await guardar("30-%s-m%d-%s-dice" % [c, k, v.papel])
	print("foto confirmado ", e.confirmado, " ", juego.hud.voz_texto)


func toma_valle() -> void:
	await _escena(&"buscado")


func toma_finca() -> void:
	await _escena(&"finca")


func toma_mira_valle() -> void:
	await _por_la_mira(&"buscado")


func toma_mira_finca() -> void:
	await _por_la_mira(&"finca")


## Por qué se ve o no se ve: qué tapa la línea del ojo y la del telescopio a cada puerta.
func toma_lineas() -> void:
	for op: StringName in [&"buscado", &"finca"]:
		var e := await _empieza(op)
		var j := juego.jugador
		juego._al_tocar(&"agacharse")
		await esperar(1.2)
		juego._cambiar_vista(Jugador.Vista.MIRA)
		await esperar(1.0)
		print("foto ojo ", j.ojos(), " camara ", j.camara_activa().global_position, " repisa ", e.tronera.centro.y + e.tronera.repisa, " lente ", e.observador.lente(), " jugador ", j.global_position, " alza ", e._ojo_del_puesto())
		var esp := juego.get_world_3d().direct_space_state
		for k in e.puertas:
			for q: Vector2 in [k.p + k.sale * 1.7] + (k.plazas as Array).slice(0, 3):
				var a := Vector3(q.x, juego.mundo.altura(q.x, q.y) + 1.1, q.y)
				var r1 := esp.intersect_ray(PhysicsRayQueryParameters3D.create(j.ojos(), a, 1))
				var r2 := esp.intersect_ray(PhysicsRayQueryParameters3D.create(e.observador.lente(), a, 1))
				if not r1.is_empty() or not r2.is_empty():
					print("foto ", k.nombre, " ojo ", (r1.position - j.ojos()) if r1 else "bien", " ", r1.collider if r1 else "", " lente ", (r2.position - e.observador.lente()) if r2 else "bien")


## La finca desde la loma: a simple vista y por la mira, con el lente limpio.
func toma_lejos() -> void:
	var e := await _empieza(&"finca")
	print("foto niebla ", juego.clima.niebla(), " vista ", juego.clima.vista(), " densidad ", (juego.get_node(^"Ambiente") as WorldEnvironment).environment.fog_density)
	juego.hud.hide()
	juego.jugador.en_mano.hide()
	soltar_ojo()
	var o := e._ojo_del_puesto()
	var f := Vector3(Selva.FINCA.x, 4.0, Selva.FINCA.y)
	for k: Array in [["ojo", 60.0], ["x5", 9.0], ["x15", 3.0]]:
		ojo.fov = k[1]
		mirar(o + Vector3(-0.2, 0.1, -1.6), f)
		await esperar(0.3)
		await guardar("30-lejos-%s" % k[0])
	ojo.fov = 60
	mirar(f + Vector3(0, 40, 90), f)
	await esperar(0.3)
	await guardar("30-lejos-encima")


## La foto de cada misión para el mapa de operaciones.
func _sitio(cual: StringName, desde: Vector3, a: Vector3) -> void:
	var e := await _empieza(cual)
	juego.hud.hide()
	juego.jugador.en_mano.hide()
	e.observador.hide()
	juego.poner_hora(16.6 if cual == &"buscado" else 9.0)
	soltar_ojo()
	a.y += juego.mundo.altura(a.x, a.z)
	desde.y += juego.mundo.altura(desde.x, desde.z)
	mirar(desde, a)
	await esperar(1.0)
	await guardar("30-sitio-%s" % cual)
	var im := Image.load_from_file("res://salida/30-sitio-%s.png" % cual)
	var alto := im.get_height()
	im = im.get_region(Rect2i((im.get_width() - alto * 3 / 2) / 2, 0, alto * 3 / 2, alto))
	im.resize(540, 360, Image.INTERPOLATE_LANCZOS)
	im.save_webp("res://fondos/sitios/%s.webp" % cual, true, 0.82)


func toma_sitio_valle() -> void:
	await _sitio(&"buscado", Vector3(-268, 17, 205), Vector3(-212, 2, 142))


func toma_sitio_finca() -> void:
	await _sitio(&"finca", Vector3(12, 13, 505), Vector3(-18, 1, 448))


## El informe de las dos en el mapa de operaciones.
func toma_informe() -> void:
	var b := await _en_la_base()
	for op: StringName in [&"buscado", &"finca"]:
		Principal.campana.operacion = op
		b.ir(&"operaciones")
		await create_timer(1.6).timeout
		await guardar("30-informe-%s" % op)
		b._tocar(&"ver_terreno")
		await create_timer(0.8).timeout
		await guardar("30-informe-%s-terreno" % op)
		b._tocar(&"cerrar_modal")


## Falla el tiro en la finca: humo, y el buscado corre a la camioneta.
func toma_huye() -> void:
	var e := await _empieza(&"finca")
	juego._al_tocar(&"agacharse")
	await esperar(0.8)
	juego._cambiar_vista(Jugador.Vista.MIRA)
	juego.jugador.aumento = 2
	await _llega_a_ver(e, e.buscado)
	e.alarmar("Fallaste: el buscado corre")
	await _sostener(e.buscado, 45)
	await guardar("30-huye-1-humo")
	for i in 200:
		juego.jugador.mirar_a(e.buscado.centro())
		await esperar(0.1)
		if e.camioneta.rapidez > 5.0:
			break
	juego.jugador.mirar_a(e.camioneta.global_position + Vector3.UP)
	await esperar(0.1)
	juego.jugador.mirar_a(e.camioneta.global_position + Vector3.UP)
	await guardar("30-huye-2-camioneta")
	for i in 300:
		await esperar(0.1)
		if juego.hud.hoja == &"abatido":
			break
	await create_timer(0.4).timeout
	await guardar("30-huye-3-fallida")


## La cámara corporal con el cielo quemado: lo de arriba tiene que leerse.
func toma_corporal() -> void:
	await llegar(&"despejar", 38.0, 700.0, 13 * 60)
	Ajustes.primera = true
	Ajustes.corporal = true
	await esperar(1.0)
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	juego.jugador.cabeceo = 0.12
	await esperar(1.2)
	await guardar("30-corporal-si")
	Ajustes.corporal = false
	await esperar(0.6)
	await guardar("30-corporal-no")


## Lo que cuesta dibujar cada puesto, de pie y por la mira, sumando la pantalla y el lente.
func _medir(op: StringName) -> void:
	var e := await _empieza(op)
	for q in 3:
		Ajustes.graficos = q
		juego.aplicar_ajustes()
		for mira: bool in [false, true]:
			juego._cambiar_vista(Jugador.Vista.MIRA if mira else Jugador.Vista.VALLE)
			juego.jugador.postura = Jugador.Postura.AGACHADO if mira else Jugador.Postura.DE_PIE
			juego.jugador.aumento = 2
			await esperar(1.2)
			e._inicio_mira()
			for i in 4:
				await process_frame
			print("foto MEDIDA %s calidad %d mira=%s %d triangulos %d llamadas" % [op, q, mira, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func toma_medir_valle() -> void:
	await _medir(&"buscado")


func toma_medir_finca() -> void:
	await _medir(&"finca")


func toma_humo() -> void:
	var e := await _empieza(&"finca")
	await _llega_a_ver(e, e.buscado)
	e.alarmar("")
	juego.hud.hide()
	soltar_ojo()
	print("foto nubes ", Nube.vivas.map(func(n: Nube) -> Array: return [n.global_position, n.tiempo, n.is_inside_tree()]), " b ", e.buscado.global_position)
	for i in 3:
		await esperar(1.5)
		var p: Vector3 = Nube.vivas[0].global_position if not Nube.vivas.is_empty() else e.buscado.global_position
		mirar(p + Vector3(0, 9, 34), p)
		await esperar(0.2)
		await guardar("30-humo-%d" % i)
		print("foto nubes ", Nube.vivas.size(), " ", Nube.vivas[0].tiempo if Nube.vivas else 0.0)
