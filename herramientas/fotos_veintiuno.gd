extends "res://herramientas/fotos_diecinueve.gd"
## Capturas de la 0.21.0: igual que fotos_diecinueve, con -- <toma> ...


func _surtido() -> PantallaBase:
	var b := await _en_la_base()
	var c := Principal.campana
	c.presupuesto = 60000
	for id: StringName in [&"venda", &"botella", &"racion", &"botiquin", &"kukri", &"pistola_45", &"carabina", &"casco_pesado", &"mochila_grande", &"tanto", &"cargador", &"caja_balas"]:
		c.deposito.meter(Objeto.nuevo(id).completar()) if c.deposito.has_method("meter") else c.comprar(id)
	return b


func toma_junto() -> void:
	var b := await _surtido()
	b.ir(&"personaje")
	await create_timer(0.8).timeout
	await guardar("junto-1-deposito")
	b.saltar_a(&"mochila")
	await create_timer(0.8).timeout
	b._tocar(&"lado_tienda")
	await create_timer(0.8).timeout
	await guardar("junto-2-tienda")
	b._tocar(&"lado_deposito")
	b.elegido = Principal.campana.deposito.objetos[0]
	await create_timer(0.5).timeout
	await guardar("junto-3-elegido")
	b._tocar(&"ranura_cuchillo")
	await create_timer(0.8).timeout
	await guardar("junto-4-ranura")
	b.cerrar_ranura()
	b.ir(&"personaje", &"ropa")
	await create_timer(1.2).timeout
	await guardar("junto-5-ropa")
	b.ver_todo = true
	b.abrir_cuadro(&"botas")
	await create_timer(3.0).timeout
	await guardar("junto-6-botas")


func toma_mano() -> void:
	await _salir(&"despejar")
	poner(Vector2(38, 700), Vector2(-20, 470), -0.02)
	for id: StringName in _pedidas([&"pistola_45", &"pistola", &"revolver", &"fusil_viejo", &"escopeta", &"subfusil_45"]):
		con_arma(id)
		for modo in 2:
			juego.apuntar(false)
			await esperar(0.7)
			juego.apuntar(modo == 1)
			await esperar(0.8)
			await guardar("mano-%s-%d" % [id, modo])
		juego.apuntar(false)


func toma_botas() -> void:
	await llegar(&"nieve_puesto", 0, 1078)
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	var v := Principal.campana.vestuario
	v.puesto.merge({&"torso": &"parka", &"pantalon": &"termico", &"guantes": &"nieve_g", &"patron": &"nieve", &"accesorio": &"gafas_nieve", &"reloj": &"buceo", &"medallon": &"alas_m"}, true)
	Principal.campana.inventario.cabeza.objetos.clear()
	for id: StringName in [&"crampones", &"raquetas"]:
		v.puesto[&"botas"] = id
		juego.vestir()
		Ajustes.primera = false
		poner(Vector2(0, 1078), Vector2(-40, 420), -0.12)
		await esperar(1.0)
		await guardar("botas-3a-" + id)
		Ajustes.primera = true
		poner(Vector2(0, 1078), Vector2(-40, 420), -1.15)
		await esperar(1.0)
		await guardar("botas-1a-" + id)
