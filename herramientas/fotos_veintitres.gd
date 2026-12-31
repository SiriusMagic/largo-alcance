extends "res://herramientas/fotos_diecinueve.gd"
## Capturas de las miras, de la 0.23.0 en adelante


func _con(id: StringName, paso := 0) -> void:
	juego.apuntar(false)
	juego.inventario.puesto.mira = id
	juego.vestir()
	juego.empunar(&"rifle")
	juego._cambio = 0.0
	juego.apuntar(true)
	juego.jugador.aumento = paso
	juego.hud.aviso = ""
	await esperar(1.4)


func toma_aumentos() -> void:
	await _salir(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	for d: Array in [[&"mira_110", 0], [&"mira_110", 4], [&"mira_525", 0], [&"mira_525", 4], [&"mira_636", 0], [&"mira_636", 4]]:
		await _con(d[0], d[1])
		await guardar("23-%s-%d" % [d[0], d[1]])


func toma_taller() -> void:
	var b := await _en_la_base()
	b.ir(&"armero")
	b.ver_arma(juego.inventario.puesto)
	await create_timer(1.0).timeout
	b.tocar_pieza(&"mira")
	await create_timer(1.0).timeout
	await guardar("23-taller")


## Cada mira en tres aumentos, solo el vidrio, en una hoja.
func toma_reticulas() -> void:
	await _salir(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), 0.0)
	var hoja: Image = null
	var fila := 0
	for id: StringName in [&"mira_110", &"mira_525", &"mira_636"]:
		await _con(id, 0)
		juego.jugador.mirar_a(Vector3(-30, juego.mundo.altura(-30, 300), 300))
		for k in 3:
			juego.jugador.aumento = [0, 2, 4][k]
			await esperar(0.8)
			var im: Image = await _imagen()
			var lado := int(im.get_height() * 0.52)
			var v := juego.vista_mira.hueco * (im.get_height() / juego.hud.size.y)
			var r := Rect2i(int(v.x) - lado / 2, int(v.y) - lado / 2, lado, lado)
			if hoja == null:
				hoja = Image.create(lado * 3, lado * 3, false, im.get_format())
			hoja.blit_rect(im, r, Vector2i(lado * k, lado * fila))
		fila += 1
	hoja.save_png("res://salida/24-reticulas.png")


func toma_personalizar() -> void:
	var b := await _en_la_base()
	b.ir(&"armero")
	b.ver_arma(juego.inventario.puesto)
	await create_timer(1.0).timeout
	Principal.campana.vitrina.append(juego.inventario.puesto.id)
	b._tocar(&"lengueta_aspecto")
	b._tocar(&"aspecto_reticula")
	await create_timer(1.0).timeout
	await guardar("24-personalizar")


func _vidrio_solo() -> Image:
	var im: Image = await _imagen()
	var lado := int(im.get_height() * 0.52)
	var v := juego.vista_mira.hueco * (im.get_height() / juego.hud.size.y)
	return im.get_region(Rect2i(int(v.x) - lado / 2, int(v.y) - lado / 2, lado, lado))


func _en_hoja(son: Array[Image], columnas: int, nombre: String) -> void:
	var lado := son[0].get_width()
	var hoja := Image.create(lado * columnas, lado * ceili(son.size() / float(columnas)), false, son[0].get_format())
	for i in son.size():
		hoja.blit_rect(son[i], Rect2i(0, 0, lado, lado), Vector2i(i % columnas * lado, i / columnas * lado))
	hoja.save_png("res://salida/%s.png" % nombre)


## Arriba, la luz de menos a más aumento; en el medio, el calor en dos momentos y apagado; abajo, la sombra al girar y al andar.
func toma_vidrio() -> void:
	await _salir(&"despejar")
	Ajustes.graficos = 2
	var mirando := Vector3(-30, juego.mundo.altura(-30, 300) + 2.0, 300)
	var son: Array[Image] = []
	poner(Vector2(0, 1080), Vector2(-60, 400), 0.0)
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	Principal.campana.minutos = 13 * 60
	juego.poner_hora(13.0)
	for k: int in [0, 2, 4]:
		await _con(&"mira_636", k)
		juego.jugador.mirar_a(mirando)
		await esperar(1.0)
		son.append(await _vidrio_solo())
	print("calor ", juego.vista_mira.calor(), " grados ", juego.clima.grados, " luz ", juego.vista_mira.luz_del_vidrio(), " nivel ", Ajustes.nivel())
	await esperar(0.7)
	son.append(await _vidrio_solo())
	juego.clima.grados = 34
	await esperar(0.3)
	son.append(await _vidrio_solo())
	juego.clima.grados = -20
	await esperar(0.3)
	son.append(await _vidrio_solo())
	for i in 4:
		juego.jugador.guinada += 0.010
		await process_frame
	son.append(await _vidrio_solo())
	await esperar(1.0)
	juego.vista_mira.gotas = 0.6
	juego.clima.grados = 34
	await esperar(0.2)
	son.append(await _vidrio_solo())
	juego.vista_mira.gotas = 0.0
	for i in 12:
		juego.hud.palanca = Vector2(0, -1)
		await physics_frame
	son.append(await _vidrio_solo())
	_en_hoja(son, 3, "25-vidrio")


## Los visores de la mira de noche: verde y térmico, con poco y con mucho aumento.
func toma_visores() -> void:
	await _salir(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), 0.0)
	Principal.campana.minutos += 13 * 60
	juego.poner_hora(Principal.campana.hora())
	var son: Array[Image] = []
	for clip: StringName in [&"clip_verde", &"clip_termico"]:
		juego.inventario.clip.objetos.clear()
		juego.inventario.clip.poner(Objeto.nuevo(clip), Vector2i.ZERO)
		juego.vida.pila_gafas = 100.0
		await _con(&"mira_525", 0)
		juego.jugador.mirar_a(Vector3(-30, juego.mundo.altura(-30, 300) + 2.0, 300))
		if not juego.nocturna:
			juego._al_tocar(&"gafas")
		for k: int in [0, 2, 4]:
			juego.jugador.aumento = k
			await esperar(0.7)
			son.append(await _vidrio_solo())
	juego._al_tocar(&"gafas")
	for k: int in [0, 2, 4]:
		juego.jugador.aumento = k
		await esperar(0.7)
		son.append(await _vidrio_solo())
	_en_hoja(son, 3, "25-visores")


## La pantalla entera, con la distancia medida fuera del vidrio.
func toma_distancia() -> void:
	await _salir(&"despejar")
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	await _con(&"mira_525", 2)
	juego.jugador.mirar_a(Vector3(-30, juego.mundo.altura(-30, 300) + 2.0, 300))
	juego.medir()
	await esperar(1.2)
	juego.deriva = 0.4
	await esperar(0.4)
	await guardar("25-distancia")
