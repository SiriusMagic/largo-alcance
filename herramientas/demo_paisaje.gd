extends "res://herramientas/demo_quince.gd"
## Capturas y tomas de la 0.16.0: pasto, rocas, árboles lejanos y animales.
##   godot --path . --fixed-fps 30 [--write-movie salida/toma.avi] -s herramientas/demo_paisaje.gd -- <toma> ...

var ojo: Camera3D
var _alto := 1.6
var fps := 30.0


func esperar(segundos: float) -> void:
	for i in ceili(segundos * fps):
		await process_frame


## Cámara suelta, sin arma ni letreros: solo el paisaje.
func soltar_ojo() -> void:
	ojo = Camera3D.new()
	ojo.fov = 62.0
	ojo.far = 4000.0
	juego.add_child(ojo)
	ojo.make_current()
	juego.hud.hide()
	juego.jugador.en_mano.scale = Vector3.ONE * 0.001
	juego.jugador.hide()
	juego.patrullas.hide()
	if is_instance_valid(juego.escuadra):
		juego.escuadra.hide()


func mirar(de: Vector3, a: Vector3) -> void:
	ojo.global_position = de
	ojo.look_at(a)


func en_suelo(x: float, z: float, alto := 1.6) -> Vector3:
	return Vector3(x, juego.mundo.altura(x, z) + alto, z)


func guardar(nombre: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://salida/%s.png" % nombre)
	print("foto ", nombre)


func llegar(op: StringName, x: float, z: float, minutos := 10 * 60) -> void:
	var c: Campana = await salir_a(op, minutos)
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	juego.clima.fijo = true
	juego.poner_lluvia(Clima.Lluvia.NADA)
	juego.poner_hora(c.hora())
	poner(Vector2(x, z), Vector2(x, z - 10.0))
	await esperar(1.6)


func correr() -> void:
	for que in OS.get_cmdline_user_args():
		if has_method("toma_" + que):
			await call("toma_" + que)
	quit()


func toma_prueba() -> void:
	await llegar(&"despejar", 40.0, 560.0)
	soltar_ojo()
	mirar(en_suelo(40, 560, 1.2), en_suelo(20, 520, 0.5))
	await guardar("p1")
	mirar(en_suelo(40, 560, 0.45), en_suelo(60, 530, 0.5))
	await guardar("p2")
	mirar(en_suelo(40, 560, 9.0), en_suelo(-60, 420, 0.0))
	await guardar("p3")


func toma_prueba2() -> void:
	await llegar(&"selva_rio", Selva.rio(700.0) + 24.0, 706.0)
	soltar_ojo()
	var x := Selva.rio(700.0) + 20.0
	mirar(en_suelo(x, 706, 2.4), en_suelo(x - 14.0, 680, 0.4))
	await guardar("s1")
	mirar(en_suelo(x, 706, 1.6), en_suelo(x + 20.0, 690, 1.0))
	await guardar("s2")
	# Las tres rocas para cubrirse más cercanas
	var rocas: Array = juego.mundo.guaridas.filter(func(r: Vector3) -> bool: return r.z > 0.7)
	print("rocas ", juego.mundo.selva.rocas, ", para cubrirse ", rocas.size())
	rocas.sort_custom(func(a: Vector3, b: Vector3) -> bool: return Vector2(a.x - x, a.y - 706).length() < Vector2(b.x - x, b.y - 706).length())
	for i in 3:
		var r: Vector3 = rocas[i * 4]
		poner(Vector2(r.x + 5.0, r.y + 5.0), Vector2(r.x, r.y))
		await esperar(0.8)
		mirar(en_suelo(r.x + 5.0, r.y + 5.5, 1.7), en_suelo(r.x, r.y, 0.5))
		await guardar("s%d" % (3 + i))


## Uno de cada especie, de cerca, y las aves.
func toma_bichos() -> void:
	await llegar(&"despejar", 40.0, 560.0)
	soltar_ojo()
	juego.fauna.process_mode = Node.PROCESS_MODE_DISABLED
	juego.set_physics_process(false)
	var x := 30.0
	for e: StringName in Bicho.ESPECIES:
		juego.fauna._hacer_manada(e, 2, 0.0)
		var m: Dictionary = juego.fauna.manadas.back()
		print(e, " ", Bicho.malla(e).get_faces().size() / 3, " triángulos")
		for i in 2:
			var b: Dictionary = m.bichos[i]
			b.donde = juego.fauna._suelo(Vector3(x, 0, 545.0 - i * 2.0))
			b.giro = 1.2 - i * 2.2
			b.cabeza = float(i)
			b.va = 5.0 * (1 - i)
			b.fase = 1.3
		juego.fauna._dibujar(m)
		x += 2.1
	mirar(en_suelo(35.5, 550.6, 1.5), en_suelo(35.5, 544.0, 0.35))
	await guardar("b1")
	juego.fauna._posar(Vector3(36, 0, 545))
	for k in 30:
		juego.fauna._volar(0.05)
	mirar(en_suelo(36, 550.0, 1.2), en_suelo(36, 544.0, 0.2))
	await guardar("b2")
	juego.fauna.espantar_aves(false)
	for k in 26:
		juego.fauna._volar(0.05)
	mirar(en_suelo(36, 552.0, 1.4), juego.fauna._nido + Vector3(0, 4.5, 0))
	await guardar("b3")
	juego.fauna.poner_calor(true)
	mirar(en_suelo(35.5, 550.6, 1.5), en_suelo(35.5, 544.0, 0.35))
	await guardar("b4")


## Lo mismo con cada calidad, y por la mira.
func toma_calidades() -> void:
	await llegar(&"despejar", 40.0, 560.0)
	for q in 4:
		Ajustes.graficos = q
		juego.aplicar_ajustes()
		await esperar(1.5)
		await guardar("c%d" % q)


func toma_lente() -> void:
	await llegar(&"despejar", 40.0, 560.0)
	juego.patrullas.guardias.map(func(g: Guardia) -> void: g.hide())
	print("visible ", juego.mundo.cesped.visible, " ", juego.mundo.cesped._cuadros.size())
	juego._al_tocar(&"mira")
	await esperar(1.2)
	await guardar("l1")
	print("visible ", juego.mundo.cesped.visible, " ", juego.mundo.cesped._cuadros.size(), " ", juego.mundo._material_cesped.get_shader_parameter("lejos"))
	juego.mundo._material_cesped.set_shader_parameter("despeje", 0.0)
	juego.mundo._material_hierba.set_shader_parameter("despeje", 0.0)
	await esperar(0.5)
	await guardar("l2")


func toma_calidades2() -> void:
	await llegar(&"selva_rio", -110.0, 640.0)
	for q in 4:
		Ajustes.graficos = q
		juego.aplicar_ajustes()
		await esperar(1.5)
		await guardar("d%d" % q)


func toma_lente2() -> void:
	await llegar(&"selva_rio", 38.0, 700.0)
	juego._al_tocar(&"mira")
	await esperar(1.2)
	await guardar("l3")
	print(juego.vista_mira.visible, " ", juego.jugador.vista)


# --- Video: cada toma en su propio proceso -----------------------------------------------

func _manada_en(cual: int, x: float, z: float, juntos: float, giro := INF) -> Dictionary:
	var m: Dictionary = juego.fauna.manadas[cual]
	for b: Dictionary in m.bichos:
		b.donde = juego.fauna._suelo(Vector3(x + randfn(0.0, juntos), 0, z + randfn(0.0, juntos)))
		b.giro = randf() * TAU if is_inf(giro) else giro + randf_range(-0.5, 0.5)
		b.estado = &"quieta"
		b.come = randf() < 0.7
		b.reloj = randf_range(0.5, 4.0)
	return m


## La cámara va de un punto a otro sin dejar de mirar el blanco.
func pasear(de: Vector3, a: Vector3, m0: Vector3, m1: Vector3, segundos: float) -> void:
	var n := ceili(segundos * fps)
	for i in n:
		var s := smoothstep(0.0, 1.0, float(i) / n)
		mirar(de.lerp(a, s), m0.lerp(m1, s))
		await process_frame


func toma_v1() -> void:
	await llegar(&"despejar", 60.0, 640.0)
	soltar_ojo()
	juego.jugador.position = en_suelo(64, 640, 0.1)
	_manada_en(0, 40.0, 600.0, 4.0)
	juego.fauna._posar(Vector3(28, 0, 606))
	await esperar(2.2)
	juego.clima.poner(Clima.Cielo.NUBLADO)     # un poco más de viento
	juego.clima.mezcla = 1.0
	_manada_en(0, 41.0, 604.0, 2.2)
	juego.fauna._posar(Vector3(33, 0, 600))
	ojo.fov = 46.0
	print("EMPIEZA ", Engine.get_process_frames())
	await pasear(en_suelo(52, 621, 0.8), en_suelo(47, 615, 1.1), en_suelo(41, 604, 0.6), en_suelo(40, 603, 0.6), 6.5)
	await guardar("dieciseis-1-cabras")
	juego.fauna.ruido_fuerte(en_suelo(48, 616), 200.0)
	juego.sonar(&"tiro_308", -6.0)
	for i in ceili(5.0 * fps):
		mirar(en_suelo(47, 615, 1.1 + i * 0.006), en_suelo(40, 603, 0.6).lerp(juego.fauna._nido + Vector3(0, 5.5, 0), smoothstep(10.0, 75.0, i)))
		await process_frame
		if i == 62:
			await guardar("dieciseis-2-despegan")


func toma_v2() -> void:
	await llegar(&"selva_rio", Selva.rio(700.0) + 40.0, 712.0)
	soltar_ojo()
	var r := Selva.rio(690.0)
	juego.jugador.position = en_suelo(r + 44.0, 716, 0.1)
	_manada_en(0, r + 21.0, 690.0, 2.0, 1.2)
	_manada_en(3, r + 25.0, 682.0, 0.5, 0.4)
	ojo.fov = 44.0
	await esperar(1.6)
	_manada_en(0, r + 19.5, 690.0, 1.5, 1.2)
	print("EMPIEZA ", Engine.get_process_frames())
	await pasear(en_suelo(r + 31.0, 700, 2.3), en_suelo(r + 28.0, 697, 2.0), en_suelo(r + 20.0, 689, 0.4), en_suelo(r + 19.0, 689, 0.4), 5.5)
	await guardar("dieciseis-3-capibaras")
	juego.fauna._espantar(juego.fauna.manadas[0], en_suelo(r + 32.0, 690))
	var sigue := en_suelo(r + 19.0, 689, 0.4)
	for i in ceili(4.0 * fps):
		var centro := Vector3.ZERO
		for b: Dictionary in juego.fauna.manadas[0].bichos:
			centro += (b.donde as Vector3) / 4.0
		sigue = sigue.lerp(Vector3(centro.x, maxf(centro.y, Selva.AGUA), centro.z), 0.10)
		mirar(en_suelo(r + 28.0 - i * 0.045, 697 - i * 0.02, 2.0 + i * 0.004), sigue)
		await process_frame
		if i == 95:
			await guardar("dieciseis-4-al-agua")


func toma_v3() -> void:
	await llegar(&"selva_rio", 38.0, 706.0)
	soltar_ojo()
	juego.fauna._posar(Vector3(30, 0, 676))
	juego.fauna._subir(Vector3(30, 0, 720))
	ojo.fov = 34.0
	await esperar(1.6)
	print("EMPIEZA ", Engine.get_process_frames())
	var nido: Vector3 = juego.fauna._nido
	var ojo0 := en_suelo(nido.x + 9.0, nido.z + 15.0, 1.7)
	await pasear(ojo0, ojo0 + Vector3(-1.0, 0.2, -1.5), en_suelo(nido.x, nido.z, 2.0), nido, 3.0)
	await guardar("dieciseis-5-guacamayos")
	juego.fauna.espantar_aves(false)
	for i in ceili(4.0 * fps):
		mirar(ojo0 + Vector3(-1.0, 0.2, -1.5), nido + Vector3(i * 0.03, minf(i * 0.06, 6.0), 0))
		await process_frame
		if i == 45:
			await guardar("dieciseis-6-vuelan")


## A pie y en primera persona: el pasto se aplasta al agacharse.
func toma_v4() -> void:
	await llegar(&"selva_rio", 4.0, 1068.0)
	juego.patrullas.hide()
	var c := Selva.CLARO
	poner(Vector2(c.x + 6.0, c.y - 14.0), Vector2(c.x - 30.0, c.y - 90.0), -0.10)
	await esperar(2.0)
	print("EMPIEZA ", Engine.get_process_frames())
	juego.hud.palanca = Vector2(0, -0.8)
	await esperar(3.0)
	await guardar("dieciseis-7-claro")
	juego._al_tocar(&"acostarse")
	await esperar(3.0)
	juego.hud.palanca = Vector2.ZERO
	await guardar("dieciseis-8-acostado")


## Las rocas grandes y el bosque lejano.
func toma_v5() -> void:
	await llegar(&"selva_rio", 100.0, 640.0)
	soltar_ojo()
	var yo := Vector2(100, 640)
	var grandes: Array = juego.mundo.guaridas.filter(func(r: Vector3) -> bool: return r.z > 1.5)
	grandes.sort_custom(func(a: Vector3, b: Vector3) -> bool: return Vector2(a.x, a.y).distance_to(yo) < Vector2(b.x, b.y).distance_to(yo))
	var r: Vector3 = grandes[0]
	juego.jugador.position = en_suelo(r.x + 8.0, r.y + 10.0, 0.1)
	await esperar(2.0)
	print("EMPIEZA ", Engine.get_process_frames())
	await pasear(en_suelo(r.x + 6.0, r.y + 9.0, 1.9), en_suelo(r.x - 3.0, r.y + 9.5, 1.5), en_suelo(r.x, r.y, 0.8), en_suelo(r.x, r.y, 0.9), 4.0)
	await guardar("dieciseis-9-rocas")


## Cámara fija y mundo quieto: lo que cambia de una foto a otra es el viento. Y el pasto aplastado bajo quien se acuesta.
func toma_viento() -> void:
	await llegar(&"despejar", 40.0, 560.0)
	soltar_ojo()
	juego.fauna.hide()
	mirar(en_suelo(40, 566, 1.3), en_suelo(34, 552, 0.2))
	for i in 4:
		await guardar("w%d" % i)
		await esperar(0.7)
	juego.jugador.cambiar_postura(Jugador.Postura.ACOSTADO)
	await esperar(1.0)
	mirar(en_suelo(43, 564, 2.4), en_suelo(40, 560, 0.0))
	await guardar("w4")
