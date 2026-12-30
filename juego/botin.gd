class_name Botin
extends RefCounted
## Qué lleva encima cada enemigo y qué guarda cada mueble. Se arma una sola vez, cuando hace falta.

const NOMBRES := {&"fusilero": "Fusilero caído", &"tirador": "Tirador caído", &"lider": "Líder caído",
	&"cajones": "Cajones", &"armario": "Armario", &"cama": "Colchón", &"despensa": "Despensa", &"cajon_municion": "Caja de munición", &"camioneta": "Camioneta vieja", &"suministros": "Suministros del hospital"}


## `quien`: dónde le pegó el último tiro decide qué quedó entero.
static func de_enemigo(quien: Guardia, semilla: int) -> Contenedor:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla * 7919 + 13
	var c := _nuevo(NOMBRES[quien.rol], 6, 5)
	var arma := Objeto.nuevo(&"rifle_308" if quien.rol == &"tirador" else &"fusil_viejo")
	# Las balas que de verdad le quedaban
	arma.tiros.resize(clampi(arma.caben() - azar.randi_range(0, arma.caben() / 2) - quien.gastadas * 2, 0, arma.caben()))
	arma.estado = float(azar.randi_range(45, 85))
	c.guardar(arma)
	match quien.rol:
		&"tirador":
			_con(c, &"cargador_308", 1, azar.randi_range(3, 9))
			_con(c, &"caja_308", azar.randi_range(6, 16))
			_con(c, &"venda", azar.randi_range(1, 2))
			_con(c, [&"telemetro_500", &"manta", &"telemetro_100"][azar.randi() % 3])
			_con(c, &"snack", azar.randi_range(1, 3))
			_con(c, &"botella")
			if azar.randf() < 0.5:
				_con(c, &"notas")
		&"lider":
			_con(c, &"cargador_39", 1, azar.randi_range(14, 28))
			_con(c, &"botiquin")
			_con(c, &"pila_aa", azar.randi_range(1, 3))
			_con(c, &"notas")
			_con(c, &"racion")
			_con(c, [&"llave_bodega", &"llave_cuartel", &"llave_taller"][semilla % 3])
			_con(c, &"analgesico", azar.randi_range(1, 3))
			_con(c, &"pila", azar.randi_range(1, 2))
			_con(c, [&"bateria_chica", &"panel_chico", &"cargador_pistola"][azar.randi() % 3])
		_:
			for i in azar.randi_range(1, 2):
				_con(c, &"cargador_39", 1, azar.randi_range(4, 24))
			_con(c, &"caja_39", azar.randi_range(4, 18))
			_con(c, &"pan", azar.randi_range(1, 2))
			if azar.randf() < 0.6:
				_con(c, &"snack", azar.randi_range(1, 2))
			if azar.randf() < 0.55:
				_con(c, &"venda")
			if azar.randf() < 0.45:
				_con(c, &"botella")
			if azar.randf() < 0.15:
				_con(c, &"torniquete")
	# Un tiro a la cabeza deja la placa casi entera; al pecho, no
	if quien.placa or quien.placa_rota:
		var p := Objeto.nuevo(&"placa_ligera" if azar.randf() < 0.6 else &"placa_ceramica")
		p.estado = 90.0 if quien.placa and quien.a_la_cabeza else (float(azar.randi_range(8, 25)) if quien.placa_rota else float(azar.randi_range(35, 55)))
		c.guardar(p)
	_listo(c)
	c.a_simple_vista()
	return c


static func de_mueble(cual: StringName, semilla: int) -> Contenedor:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla * 104729 + 7
	var c := _nuevo(NOMBRES[cual], 6, 4 if cual != &"cama" else 3)
	var elegir := func(lista: Array, cuantos: int) -> void:
		var quedan := lista.duplicate()
		for i in cuantos:
			if quedan.is_empty():
				return
			var k := azar.randi() % quedan.size()
			var cosa: Array = quedan[k]
			quedan.remove_at(k)
			_con(c, cosa[0], azar.randi_range(1, cosa[1]))
	match cual:
		&"cajones":
			elegir.call([[&"pila", 3], [&"pila_aa", 4], [&"venda", 2], [&"caja_39", 25], [&"notas", 1], [&"linterna", 1], [&"analgesico", 4], [&"desinfectante", 1]], azar.randi_range(3, 5))
		&"cajon_municion":
			elegir.call([[&"caja_39", 45], [&"caja_308", 25], [&"caja_balas", 12], [&"caja_carabina", 30], [&"caja_perforante", 6], [&"cargador_39", 1]], azar.randi_range(2, 4))
		&"armario":
			var arma := Objeto.nuevo([&"fusil_viejo", &"escopeta", &"pistola_45", &"rifle_308"][azar.randi() % 4])
			arma.tiros.resize(azar.randi_range(0, arma.caben()))
			c.guardar(arma)
			elegir.call([[&"placa_ligera", 1], [&"shemagh", 1], [&"abrigo", 1], [&"casco_ligero", 1], [&"cargador_39", 1]], azar.randi_range(1, 2))
		&"cama":
			elegir.call([[&"analgesico", 3], [&"notas", 1], [&"bateria_chica", 1], [&"pila_aa", 4], [&"manta", 1], [&"cargador_45", 1]], azar.randi_range(1, 3))
		&"camioneta":
			_con(c, &"llave_bodega" if semilla % 2 == 0 else &"llave_cuartel")
			elegir.call([[&"botella", 2], [&"linterna", 1], [&"caja_39", 30], [&"bateria_externa", 1], [&"kit_limpieza", 1], [&"venda", 2], [&"notas", 1], [&"shemagh", 1], [&"lata", 1]], azar.randi_range(3, 5))
		&"despensa":
			elegir.call([[&"pan", 3], [&"lata", 2], [&"botella", 2], [&"snack", 4], [&"carne_seca", 3], [&"galletas", 2], [&"agua", 1]], azar.randi_range(3, 5))
	return _listo(c)


static func _nuevo(titulo: String, w: int, h: int) -> Contenedor:
	return Contenedor.new(titulo, w, h)


static func _con(c: Contenedor, id: StringName, n := 1, balas := -1) -> void:
	var o := Objeto.nuevo(id, n)
	if balas >= 0:
		o.tiros.resize(mini(balas, o.caben()))
	if o.dato("wh") != null:
		o.estado = randf_range(25.0, 80.0)
	c.guardar(o)          # lo que no cabe, no lo llevaba


static func _listo(c: Contenedor) -> Contenedor:
	c.buscado = c.objetos.is_empty()
	for o in c.todo():
		o.hallado = true
	return c
