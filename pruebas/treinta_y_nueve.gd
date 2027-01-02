class_name TreintaYNueve
extends TreintaYOcho
## Pruebas de la 0.39.0: dejar tu mochila en el suelo y los sacos terreros.
##   godot --headless --path . --fixed-fps 60 -s pruebas/probar.gd -- mochila_suelo mochila_te_vas sacos_plan sacos_armar sacos_tiro sacos_tronera sacos_pasar sacos_guarda sacos_casas


func _boton(id: StringName) -> bool:
	return juego.hud._botones.has(id)


func _sacos(n: int) -> void:
	var inv := juego.inventario
	for o in inv.todo():
		while o.id == Sacos.ID and o.cantidad > 0:
			inv.gastar_de(o)
	while n > 0:
		inv.guardar(Objeto.nuevo(Sacos.ID, mini(n, 40)))
		n -= 40


## Un muro de verdad, de los que paran balas: `alto` en metros, con una ventana si se pide.
func _muro(p: Vector3, va: Vector3, alto: float, ventana := Vector2.ZERO, largo := 5.0) -> Muralla:
	var m := Muralla.new()
	juego.add_child(m)
	m.global_transform = Transform3D(Basis(va.cross(Vector3.UP), Vector3.UP, -va), p)
	if ventana == Vector2.ZERO:
		m.bulto(Vector3(largo, alto + 1.0, 0.30), Transform3D(Basis(), Vector3(0, (alto - 1.0) * 0.5, 0)), &"ladrillo")
		return m
	m.bulto(Vector3(largo, ventana.x + 1.0, 0.30), Transform3D(Basis(), Vector3(0, (ventana.x - 1.0) * 0.5, 0)), &"ladrillo")
	m.bulto(Vector3(largo, alto - ventana.y, 0.30), Transform3D(Basis(), Vector3(0, (alto + ventana.y) * 0.5, 0)), &"ladrillo")
	for s: float in [-1.0, 1.0]:
		m.bulto(Vector3(largo * 0.5 - 0.55, ventana.y - ventana.x, 0.30), Transform3D(Basis(), Vector3(s * (largo * 0.25 + 0.275), (ventana.x + ventana.y) * 0.5, 0)), &"ladrillo")
	return m


## Un piso parejo y a cielo abierto, lejos de todo, para medir con calma.
func _plaza() -> Vector3:
	var j := juego.jugador
	var p := j.global_position + Vector3(0, 30.0, 0)
	_caja(p - Vector3(0, 0.5, 0), Vector3(40, 1, 40))
	j.set_physics_process(true)
	j.global_position = p + Vector3(0, 0.02, 0)
	j.velocity = Vector3.ZERO
	return p


func _armar(tope := 90.0) -> float:
	juego.sacos.tocar(&"poner")
	var va := 0.0
	while not juego.sacos.obra.is_empty() and va < tope:
		await t.esperar(0.25)
		va += 0.25
	return va


# --- La mochila ------------------------------------------------------------------------------------------

func mochila_suelo() -> void:
	await _abrir(&"despejar")
	var inv := juego.inventario
	var j := juego.jugador
	j.set_physics_process(true)
	await t.esperar(0.5)
	inv.guardar(Objeto.nuevo(&"saco_terrero", 20))
	var todo := inv.todo().size()
	var antes := inv.kilos()
	var limite := inv.limite()
	var dentro := inv.mochila.todo().size()
	var pesa := juego.suelta.kilos()
	t.revisar(dentro > 3 and pesa > 3.0, "sales con %d cosas en la mochila: %.1f kg con ella" % [dentro, pesa])
	# Con el dedo: mantener MOCHILA abre la rueda y arriba está dejarla
	var en: Vector2 = t.en_boton(&"mochila")
	t.dedo(0, en, true)
	await t.esperar(0.5)
	t.revisar(juego.hud.rueda_de == &"mochila" and not juego.get_tree().paused, "mantener MOCHILA abre su rueda, sin detener el juego")
	t.revisar(juego.hud._ops[0].id == &"soltar" and juego.hud._ops[0].viva, "arriba: AL SUELO, %s" % juego.hud._ops[0].dato)
	t.arrastrar(0, en + Vector2(0, -90), Vector2(0, -90))
	await t.cuadros(2)
	t.dedo(0, en + Vector2(0, -90), false)
	await t.esperar(0.4)
	t.revisar(juego.suelta.hay() and inv.espaldar.objetos.is_empty(), "un gesto hacia arriba y queda en el suelo: «%s»" % juego.hud.aviso)
	var b := inv.fuera
	t.revisar(b.nodo != null and b.nodo.find_children("*", "MeshInstance3D", true, false).any(func(m: MeshInstance3D) -> bool: return m.mesh.get_aabb().size.y > 0.3), "se ve la misma mochila de la espalda, no una caja")
	t.revisar(not juego.jugador._figura.soldado.piezas.has(&"mochila") or not (juego.jugador._figura.soldado.piezas[&"mochila"] as Node3D).visible, "y de la espalda desaparece")
	t.revisar(absf(antes - inv.kilos() - pesa) < 0.02 and inv.limite() == limite, "pesas %.1f kg menos y corres hasta los mismos %d" % [antes - inv.kilos(), roundi(inv.limite())])
	t.revisar(inv.todo().size() == todo - dentro and b.dentro.todo().size() == dentro, "lo de adentro se queda con ella: %d cosas" % dentro)
	t.revisar(absf(b.lugar.y - juego._piso_en(b.lugar)) < 0.1 and b.lugar.distance_to(j.global_position) < 1.2, "a tu lado, sobre el suelo")
	t.revisar(not juego.suelta.soltar(), "no se puede dejar dos veces")
	# Lo que lleva dentro no se usa de lejos, pero ahí mismo se abre
	await t.cuadros(3)
	t.revisar(_boton(&"ponersela") and _boton(&"registrar"), "al lado salen PONÉRTELA y ABRIR TU MOCHILA")
	juego._al_tocar(&"mochila")
	await t.cuadros(3)
	t.revisar(juego.pantalla_mochila.visible and juego.pantalla_mochila.ventana_bulto == b, "MOCHILA la abre en el suelo")
	juego.pantalla_mochila._tocar(&"cerrar")
	await t.cuadros(3)
	t.revisar(juego.suelta.hay() and not juego.get_tree().paused, "al cerrarla sigue ahí")
	# De lejos
	await _pone(j.global_position + Vector3(70, 0.3, 0), j.global_position, Jugador.Postura.DE_PIE, 0.5)
	j.global_position.y = juego.mundo.altura(j.global_position.x, j.global_position.z) + 0.05
	await t.esperar(0.5)
	t.revisar(juego.suelta._avisos == 1, "a más de 60 m avisa una vez: «%s»" % juego.hud.aviso)
	t.revisar(not _boton(&"ponersela") and not juego.suelta.ponersela(), "de lejos no se puede poner")
	t.revisar(not inv.todo().any(func(o: Objeto) -> bool: return o in b.dentro.todo()), "ni usar lo que tiene")
	# Y de vuelta
	await _pone(b.lugar + Vector3(0.8, 0.1, 0), b.lugar, Jugador.Postura.DE_PIE, 0.5)
	juego._al_tocar(&"ponersela")
	await t.esperar(0.8)
	t.revisar(juego.suelta.hay(), "ponérsela toma un momento")
	await t.esperar(1.4)
	t.revisar(not juego.suelta.hay() and inv.fuera == null, "y queda puesta: «%s»" % juego.hud.aviso)
	t.revisar(inv.todo().size() == todo and absf(inv.kilos() - antes) < 0.02, "con todo: %d cosas y %.1f kg" % [inv.todo().size(), inv.kilos()])
	t.revisar(not inv.bultos.has(b), "y del suelo desaparece")
	# Acostado también, y sin ella te ven menos
	j.postura = Jugador.Postura.ACOSTADO
	await t.esperar(0.8)
	var ven := j.delata
	t.revisar(juego.suelta.soltar(), "acostado también se deja")
	await t.esperar(0.5)
	t.revisar(j.delata < ven, "y asomas menos: %.2f contra %.2f" % [j.delata, ven])


func mochila_te_vas() -> void:
	await _abrir(&"despejar")
	var inv := juego.inventario
	var j := juego.jugador
	j.set_physics_process(true)
	await t.esperar(0.5)
	var cosas := inv.todo().size()
	juego.suelta.soltar()
	var b := inv.fuera
	# Cerca: al subir te la cuelgas
	t.revisar(juego.suelta.puede_irse() and not juego.suelta.hay(), "cerca, al subir te la cuelgas: «%s»" % juego.hud.aviso)
	juego.suelta.soltar()
	b = inv.fuera
	await _pone(j.global_position + Vector3(50, 0.5, 0), j.global_position, Jugador.Postura.DE_PIE, 0.3)
	t.revisar(not juego.suelta.puede_irse(), "lejos, el primer SUBIR avisa: «%s»" % juego.hud.aviso)
	t.revisar(juego.suelta.confirmando() and juego.suelta.puede_irse(), "y el segundo te lleva")
	# Guardar la partida con ella en el suelo no la pierde
	var c := Campana.de_texto(Principal.campana.a_texto())
	t.revisar(c.inventario.todo().size() + c.deposito.todo().size() >= cosas + Principal.campana.deposito.todo().size() - 1, "la partida que se escribe con la mochila afuera no pierde nada: %d de %d" % [c.inventario.todo().size() + c.deposito.todo().size(), cosas + Principal.campana.deposito.todo().size()])
	# El punto de la misión a la mitad
	var d: Variant = str_to_var(var_to_str(inv.mochila_a_datos()))
	t.revisar(d is Dictionary and not d.is_empty(), "y el punto guarda la mochila y dónde quedó")
	var n := b.dentro.todo().size()
	juego.volver_a_base(true)
	await t._otra_escena()
	var ahora := Principal.campana.inventario
	t.revisar(ahora.fuera == null and not ahora.espaldar.objetos.is_empty() and ahora.mochila.todo().size() >= n, "en la base la tienes puesta, con sus %d cosas" % ahora.mochila.todo().size())
	t.revisar(ahora.todo().size() >= cosas, "no se perdió nada: %d de %d" % [ahora.todo().size(), cosas])


# --- Los sacos -------------------------------------------------------------------------------------------

func sacos_plan() -> void:
	# Las formas: lo que se dibuja cabe en lo que choca, y las filas suben parejas
	for tipo: StringName in Sacos.TIPOS:
		for f in range(1, 8):
			var lug := Sacos.trazar(tipo, f, 1)
			var cajas := Sacos.cajas(tipo, f, 1)
			var mal := 0
			for l in lug:
				if tipo != &"saco" and not cajas.any(func(c: Array) -> bool:
						var p: Vector3 = (c[1] as Transform3D).affine_inverse() * l.origin
						return absf(p.x) <= c[0].x * 0.5 and absf(p.y) <= c[0].y * 0.5 and absf(p.z) <= c[0].z * 0.5):
					mal += 1
			if mal > 0 or f == 7:
				t.revisar(mal == 0, "%s: %d sacos con %d filas, todos con su choque" % [tipo, lug.size(), f])
	await _abrir()
	var j := juego.jugador
	var s := juego.sacos
	var p := _plaza()
	await t.esperar(0.4)
	_sacos(0)
	t.revisar(not s.elegir(&"plataforma") and "SUMINISTROS" in juego.hud.aviso, "sin sacos dice dónde están: «%s»" % juego.hud.aviso)
	_sacos(80)
	t.revisar(s.llevas() == 80, "llevas 80, %.1f kg" % (80 * 0.07))
	var va := Vector3.FORWARD
	for caso: Array in [[0.60, Vector2.ZERO], [1.00, Vector2.ZERO], [1.40, Vector2.ZERO], [1.80, Vector2.ZERO], [2.9, Vector2(1.0, 2.1)], [2.9, Vector2(1.45, 2.3)]]:
		var con: bool = caso[1] != Vector2.ZERO
		var m := _muro(p + va * 3.0, va, caso[0], caso[1])
		await _pone(p + Vector3(0.3 if con else 0.0, 0.02, -1.4), p + va * 30.0, Jugador.Postura.DE_PIE, 0.4)
		t.revisar(s.elegir(&"plataforma"), "con un muro de %.2f%s" % [caso[0], " y ventana a %.2f" % caso[1].x if con else ""])
		var borde: float = caso[1].x if con else caso[0]
		var queda: float = s.plan.filas * Sacos.FILA + Jugador.OJOS[2] - borde
		t.revisar(s.plan.bien and s.plan.nota == "" and queda > Cobijo.BORDE.x and queda < 0.60, "%d filas, %d sacos: los ojos quedan %.2f sobre el borde%s" % [s.plan.filas, s.plan.lugares.size(), queda, "" if s.plan.bien else " MAL: " + s.plan.por])
		var base: Transform3D = s.plan.base
		t.revisar(absf(base.origin.z - (p.z - 2.85)) < 0.12 and (not con or absf(base.origin.x - p.x) < 0.45) and s.plan.escalera > 0, "pegada al muro%s y con escalones" % (", centrada en la ventana" if con else ""))
		s.tocar(&"menos")
		await t.esperar(0.2)
		t.revisar(s.plan.filas < 2 or s.plan.nota != "" or s.plan.filas * Sacos.FILA + 0.42 - borde >= Cobijo.BORDE.x, "con una fila menos: «%s»" % s.plan.nota)
		s.dejar()
		m.free()
		await t.cuadros(2)
	# Lo que no cabe sale en rojo y no gasta sacos
	var alto := _muro(p + va * 3.0, va, 3.2)
	await _pone(p + Vector3(0, 0.02, -1.4), p + va * 30.0, Jugador.Postura.DE_PIE, 0.4)
	s.elegir(&"plataforma")
	t.revisar(not s.plan.bien and s._tinte.albedo_color.r > 0.9 and s._tinte.albedo_color.g < 0.4, "un muro de 3,2 sin ventana: rojo, «%s»" % s.plan.por)
	s.tocar(&"poner")
	await t.esperar(0.5)
	t.revisar(s.piezas.is_empty() and s.llevas() == 80, "y PONER no hace nada")
	s.dejar()
	alto.free()
	var bulto := _caja(p + va * 2.0 + Vector3(0, 0.5, 0), Vector3(1, 1, 1))
	await _pone(p + Vector3(0, 0.02, 0), p + va * 30.0, Jugador.Postura.DE_PIE, 0.4)
	s.elegir(&"cama")
	t.revisar(not s.plan.bien, "con algo en medio, rojo: «%s»" % s.plan.por)
	bulto.free()
	await t.esperar(0.9)
	t.revisar(s.plan.bien and s.plan.filas == 1 and s.plan.lugares.size() == 8, "sin eso, verde: la cama es 1 fila, %d sacos" % s.plan.lugares.size())
	t.revisar(s._figura.visible and s._figura.multimesh.instance_count == s.plan.lugares.size(), "y se ve cómo quedaría")
	await t.cuadros(3)
	t.revisar([&"sacos_poner", &"sacos_dejar", &"sacos_mas", &"sacos_menos", &"sacos_uno"].all(_boton), "con sus cinco botones a la vista")
	for medida: Vector2i in [Vector2i(1920, 1080), Vector2i(2400, 1080), Vector2i(1920, 1440)]:
		t.root.size = medida
		for tipo: StringName in [&"cama", &"saco"]:
			s.en_mano = tipo
			await t.cuadros(3)
			t.revisar(t.sin_encimar(juego.hud._botones, [], Rect2(Vector2.ZERO, juego.hud.size)), "en %s, armando %s, ningún botón se encima" % [medida, tipo])
	s.en_mano = &"cama"
	s.dejar()
	for caso: Array in [[Jugador.Postura.DE_PIE, 5], [Jugador.Postura.AGACHADO, 3], [Jugador.Postura.ACOSTADO, 1]]:
		await _pone(p, p + va * 30.0, caso[0], 0.5)
		s.elegir(&"parapeto")
		t.revisar(s.plan.bien and s.plan.filas == caso[1], "el parapeto sale a tu altura: %d filas" % s.plan.filas)
		s.dejar()


func sacos_armar() -> void:
	await _abrir()
	var j := juego.jugador
	var s := juego.sacos
	var p := _plaza()
	_sacos(80)
	await _pone(p, p + Vector3.FORWARD * 30.0, Jugador.Postura.DE_PIE, 0.6)
	juego.vida.piernas = 100.0
	s.elegir(&"parapeto")
	s.tocar(&"poner")
	await t.esperar(1.0)
	t.revisar(not s.obra.is_empty() and s.piezas.size() == 1 and s.puestos() in range(1, 4), "se ponen de a uno: van %d" % s.puestos())
	t.revisar(juego.vida.ruido >= Sacos.RUIDO - 0.05 and juego.vida.ruido < 0.5, "hace algo de ruido, no un tiro: %.2f" % juego.vida.ruido)
	await t.cuadros(2)
	t.revisar(_boton(&"sacos_parar"), "sale PARAR")
	s.tocar(&"parar")
	var van := s.puestos()
	await t.esperar(1.2)
	t.revisar(s.puestos() == van and s.llevas() == 80 - van, "PARAR lo deja a medias: %d puestos, llevas %d" % [van, s.llevas()])
	await t.cuadros(12)
	t.revisar(_boton(&"sacos_seguir") and _boton(&"sacos_quitar"), "y al lado salen SEGUIR y QUITAR SACO")
	var tardo := 0.0
	s.tocar(&"seguir")
	while not s.obra.is_empty() and tardo < 60.0:
		await t.esperar(0.25)
		tardo += 0.25
	var pieza := s.piezas[0]
	t.revisar(pieza.completa() and pieza.lugares.size() == 18, "SEGUIR lo termina: %d sacos en %.0f s" % [pieza.puestos, tardo])
	t.revisar(juego.vida.piernas < 75.0, "y cansa: piernas al %d" % roundi(juego.vida.piernas))
	# Para balas y miradas
	var espacio := juego.get_world_3d().direct_space_state
	for h: float in [0.15, 0.6, 1.05]:
		var toca := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0.1, h, -6), p + Vector3(0.1, h, 0), 1))
		t.revisar(not toca.is_empty() and toca.collider is Muralla and (toca.collider as Muralla).shape_owner_get_owner(toca.shape).get_meta(&"tipo", &"") == &"saco", "a %.2f m tapa y es de saco" % h)
	t.revisar(espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0.1, 1.3, -6), p + Vector3(0.1, 1.3, 0), 1)).is_empty(), "y por encima se ve")
	# No se atraviesa
	juego.hud.palanca = Vector2(0, -1.0)
	await t.esperar(2.0)
	juego.hud.palanca = Vector2.ZERO
	t.revisar(j.global_position.z > p.z - 0.75, "no pasas a través: quedaste a %.2f" % (p.z - j.global_position.z))
	# Moverse corta el trabajo
	await _pone(p + Vector3(6, 0.02, 0), p + Vector3(6, 0, -30), Jugador.Postura.DE_PIE, 0.4)
	s.elegir(&"cama")
	s.tocar(&"poner")
	await t.esperar(1.0)
	juego.hud.palanca = Vector2(1.0, 0)
	await t.esperar(0.5)
	juego.hud.palanca = Vector2.ZERO
	t.revisar(s.obra.is_empty() and not s.piezas[-1].completa(), "caminar corta: «%s»" % juego.hud.aviso)
	# Quitar los devuelve
	var suma := s.puestos() + s.llevas()
	var guardia := 0
	while s.piezas.size() > 1 and guardia < 40:
		s.quitar_uno(s.piezas[-1])
		guardia += 1
	t.revisar(s.puestos() + s.llevas() == suma and suma == 80, "quitarlos los devuelve todos: %d" % suma)
	# Sin piernas va a la mitad; con alguien al lado, más rápido: aquí solo que haya tope
	_sacos(40)
	for i in 12:
		var q := Sacos.Pieza.new(&"parapeto", 3, 0, Sacos.trazar(&"parapeto", 3))
		s._sumar_pieza(q, Transform3D(Basis(), p + Vector3(-15 + i * 2.5, 0, 12)))
		q.puestos = q.lugares.size()
		q.rehacer()
	await _pone(p + Vector3(6, 0.02, 0), p + Vector3(6, 0, -30), Jugador.Postura.DE_PIE, 0.4)
	s.elegir(&"plataforma")
	t.revisar(not s.plan.bien and "tope" in s.plan.por, "con %d puestos ya no deja más: «%s»" % [s.puestos(), s.plan.por])
	s.dejar()
	# Sueltos, uno encima del otro
	while not s.piezas.is_empty():
		s._borrar(s.piezas[0])
	await t.cuadros(3)
	await _pone(p + Vector3(6, 0.02, 0), p + Vector3(6, 0, -30), Jugador.Postura.DE_PIE, 0.5)
	j.cabeceo = -0.95
	s.elegir(&"saco")
	for i in 3:
		await t.esperar(0.3)
		t.revisar(s.plan.bien, "saco suelto %d: %s" % [i + 1, "cabe" if s.plan.bien else s.plan.por])
		await _armar(3.0)
	var altos := s.piezas[0].lugares.map(func(l: Transform3D) -> float: return s.piezas[0].global_position.y + l.origin.y - p.y)
	t.revisar(s.piezas.size() == 1 and s.puestos() == 3 and altos.max() > 0.5, "tres sueltos se apilan en una sola pieza: hasta %.2f m" % (altos.max() + 0.115))
	s.dejar()


## Acostado encima, como sobre la tierra: no resbala, el bípode se abre en el muro y se ve y se dispara por encima.
func sacos_tiro() -> void:
	await _abrir()
	var j := juego.jugador
	var s := juego.sacos
	var c := juego.cobijo
	var p := _plaza()
	var va := Vector3.FORWARD
	for caso: Array in [[1.00, Vector2.ZERO, &"rifle"], [1.40, Vector2.ZERO, &"ametralladora"], [1.80, Vector2.ZERO, &"rifle"], [2.9, Vector2(1.0, 2.1), &"rifle"], [2.9, Vector2(1.3, 2.2), &"ametralladora_762"], [0.0, Vector2.ZERO, &"rifle"]]:
		var con: bool = caso[1] != Vector2.ZERO
		var hay: bool = caso[0] > 0.0
		var m := _muro(p + va * 3.0, va, caso[0], caso[1]) if hay else null
		_sacos(80)
		_con(caso[2])
		await _pone(p + Vector3(0, 0.02, -1.4 if hay else 1.0), p + va * 30.0, Jugador.Postura.DE_PIE, 0.4)
		juego.vida.piernas = 100.0
		s.elegir(&"plataforma")
		var tardo := await _armar()
		var pieza: Sacos.Pieza = s.piezas[-1]
		var dice := "sin muro" if not hay else ("ventana a %.2f" % caso[1].x if con else "muro de %.2f" % caso[0])
		t.revisar(pieza.completa(), "%s: %d filas, %d sacos, %.0f s a solas" % [dice, pieza.filas, pieza.puestos, tardo])
		await t.esperar(0.3)
		var b: Transform3D = pieza.global_transform
		var dentro := b.affine_inverse() * j.global_position
		t.revisar(j.is_on_floor() and (absf(dentro.y) < 0.1 or dentro.y > pieza.alto() - 0.05 or dentro.z > Sacos.HONDO * 4.0), "no quedas metido: a %.2f del suelo" % dentro.y)
		# Por los escalones, andando
		await _pone(b * (Sacos.marco_de_escalera(pieza.escalera) * Vector3(0, 0.05, Sacos.huellas(pieza.filas) * Sacos.HONDO + 0.7)), b.origin, Jugador.Postura.DE_PIE, 0.3)
		var hacia := (b.basis * Sacos.marco_de_escalera(pieza.escalera).basis) * Vector3.FORWARD
		j.guinada = atan2(-hacia.x, -hacia.z)
		juego.vida.piernas = 100.0
		juego.hud.palanca = Vector2(0, -0.7)
		for i in 160:
			await t.esperar(0.05)
			if s.encima(j.global_position) == pieza and pieza.completa() and absf(j.global_position.y - b.origin.y - pieza.alto()) < 0.08 and (b.affine_inverse() * j.global_position).z < 1.6:
				break
		juego.hud.palanca = Vector2.ZERO
		await t.esperar(0.2)
		t.revisar(s.encima(j.global_position) == pieza, "se sube andando por los escalones: a %.2f m" % (j.global_position.y - b.origin.y))
		# Y de un toque
		await _pone(b * Vector3(0, 0.05, Sacos.HONDO * 4.0 + 0.6 + (Sacos.huellas(pieza.filas) * Sacos.HONDO if pieza.escalera == 1 else 0.0)), b.origin, Jugador.Postura.DE_PIE, 0.4)
		t.revisar(s.cerca == pieza and _boton(&"sacos_subir"), "al lado sale ACOSTARTE ENCIMA")
		s.tocar(&"subir")
		await t.esperar(2.0)
		var donde := j.global_position
		t.revisar(j.postura == Jugador.Postura.ACOSTADO and s.encima(donde) == pieza and absf(donde.y - b.origin.y - pieza.alto()) < 0.06, "quedas acostado a %.2f m del suelo" % (donde.y - b.origin.y))
		await t.esperar(2.0)
		t.revisar(j.global_position.distance_to(donde) < 0.03, "y no resbalas: %.3f m en 2 s" % j.global_position.distance_to(donde))
		t.revisar(c.apoyado and (not hay or c.sobre == Cobijo.Sobre.BORDE), "el bípode se abre %s" % ("en el muro" if hay else "en los sacos"))
		if hay and c.apoyado:
			var borde: float = b.origin.y - b.origin.y + (caso[1].x if con else caso[0])
			t.revisar(absf(c.punto.y - p.y - borde) < 0.07 and _tocan(0.06), "las patas tocan el borde: %.2f de %.2f" % [c.punto.y - p.y, borde])
		var ojo := j.ojos()
		t.revisar(juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, ojo + va * 15.0 + Vector3(0, -0.5, 0), 1)).is_empty(), "y por encima se ve")
		juego.apuntar(true)
		await t.esperar(1.0)
		t.revisar(not c.bloqueado, "con el cañón libre")
		if hay:
			# Bajando la mira hay una franja en que se ve por encima, pero el cañón da en el muro
			var tapa := false
			for k in 30:
				j.cabeceo = -0.02 * k
				await t.cuadros(1)
				if not c.canon_tapado(j.ojos(), j.direccion(), juego.hacia_el_tiro()).is_empty():
					await t.esperar(0.5)
					tapa = c.bloqueado
					break
			t.revisar(tapa or not juego.de_mira(), "y bajando la mira avisa que el cañón da en el muro: a %.0f grados" % rad_to_deg(j.cabeceo))
			j.cabeceo = 0.0
		juego.apuntar(false)
		if j.con_lente():
			juego._cambiar_vista(Jugador.Vista.VALLE)
		await t.esperar(0.4)
		await t.cuadros(10)
		t.revisar(_boton(&"sacos_bajar"), "sale BAJAR")
		s.tocar(&"bajar")
		await t.esperar(1.6)
		t.revisar(s.encima(j.global_position) == null and j.is_on_floor() and absf(j.global_position.y - p.y) < 0.15, "BAJAR te deja en el suelo")
		while not s.piezas.is_empty():
			s._borrar(s.piezas[0])
		if m != null:
			m.free()
		await t.cuadros(3)


func sacos_tronera() -> void:
	await _abrir()
	var j := juego.jugador
	var s := juego.sacos
	var c := juego.cobijo
	var p := _plaza()
	for caso: Array in [[Jugador.Postura.ACOSTADO, 1], [Jugador.Postura.AGACHADO, 3]]:
		_sacos(40)
		_con(&"rifle")
		await _pone(p + Vector3(0, 0.02, 0), p + Vector3.FORWARD * 30.0, caso[0], 0.6)
		juego.vida.piernas = 100.0
		s.elegir(&"tronera")
		t.revisar(s.plan.bien and s.plan.filas == caso[1], "la tronera sale a tu altura: hueco a %.2f m, %d sacos%s" % [s.plan.filas * Sacos.FILA, s.plan.lugares.size(), "" if s.plan.bien else " MAL " + s.plan.por])
		var tardo := await _armar()
		t.revisar(s.piezas.size() == 1 and s.piezas[0].completa() and s.troneras.size() == 1, "armada en %.0f s, y el cobijo la conoce" % tardo)
		await t.esperar(1.0)
		t.revisar(c.apoyado and c.sobre == Cobijo.Sobre.TRONERA, "detrás, el bípode se apoya en el hueco (está %s)" % c.sobre)
		var ojo := j.ojos()
		var espacio := juego.get_world_3d().direct_space_state
		t.revisar(espacio.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, ojo + Vector3.FORWARD * 12.0, 1)).is_empty(), "por el hueco se ve")
		t.revisar(not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(ojo + Vector3(0.8, 0, 0), ojo + Vector3(0.8, 0, -12), 1)).is_empty() and not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, s.piezas[0].filas * Sacos.FILA + 0.55, 0), p + Vector3(0, s.piezas[0].filas * Sacos.FILA + 0.55, -12), 1)).is_empty(), "y a los lados y arriba hay sacos")
		t.revisar(c.en != Cobijo.En.NADA and c.bono > 0.0, "con su sombra: te ven %d %% menos lejos" % roundi(c.bono * 100.0))
		while not s.piezas.is_empty():
			s._borrar(s.piezas[0])
		await t.esperar(0.6)
		t.revisar(s.troneras.is_empty() and c.sobre != Cobijo.Sobre.TRONERA, "sin ella, se suelta")


## El saco de dormir se tiende encima de la cama de sacos.
func sacos_cama() -> void:
	await _abrir()
	var s := juego.sacos
	var p := _plaza()
	_sacos(20)
	await _pone(p, p + Vector3.FORWARD * 30.0, Jugador.Postura.DE_PIE, 0.5)
	s.elegir(&"cama")
	await _armar()
	t.revisar(s.piezas.size() == 1 and s.piezas[0].completa() and juego.ambiente().suelo == 0.0, "la cama de sacos queda lista")
	var inv := juego.inventario
	if inv.cuantos(&"saco") == 0:
		for o in inv.mochila.todo():
			if inv.cuantos(&"saco") == 0 and o.id != Sacos.ID:
				inv.mochila.quitar(o)
			if inv.guardar(Objeto.nuevo(&"saco")):
				break
	var saco: Objeto = inv.todo().filter(func(o: Objeto) -> bool: return o.id == &"saco")[0]
	t.revisar(juego.tender(saco), "se tiende el saco de dormir: «%s»" % juego.hud.aviso)
	await t.esperar(4.0)
	var q := s.piezas[0].global_transform.affine_inverse() * juego.tendido.global_position
	t.revisar(q.y > Sacos.FILA - 0.05 and q.y < Sacos.FILA + 0.10 and absf(q.x) < 0.1 and q.z > 1.5 and q.z < Sacos.HONDO * 4.0, "encima de los sacos y a lo largo: %s" % q.snapped(Vector3.ONE * 0.01))
	t.revisar(juego.tendido.global_basis.y.y > 0.99, "parejo")


## Nadie los cruza ni se queda pegado.
func sacos_pasar() -> void:
	await _abrir(&"despejar")
	var s := juego.sacos
	var j := juego.jugador
	var m := juego.mundo
	# Un llano de verdad, sin nada en medio
	var base := j.global_position
	var azar := RandomNumberGenerator.new()
	azar.seed = 39
	var espacio := juego.get_world_3d().direct_space_state
	var p := Vector3.INF
	for i in 400:
		var q := Vector3(base.x + azar.randf_range(-250, 250), 0, base.z + azar.randf_range(-250, 250))
		q.y = m.altura(q.x, q.z)
		var plano := true
		for a in 8:
			var r := q + Vector3(cos(a * PI / 4), 0, sin(a * PI / 4)) * 9.0
			plano = plano and absf(m.altura(r.x, r.z) - q.y) < 0.9 and espacio.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.8, 0), Vector3(r.x, m.altura(r.x, r.z) + 0.8, r.z), 1)).is_empty()
		if plano and m.nivel_del_agua(q.x, q.z) < q.y - 0.3:
			p = q
			break
	t.revisar(p != Vector3.INF, "hay un llano para probar")
	var g: Guardia = juego.patrullas.guardias[0]
	j.global_position = p + Vector3(0, 0.1, 60)
	var pon := func(tipo: StringName, filas: int, en: Vector3, giro: float) -> Sacos.Pieza:
		var q := Sacos.Pieza.new(tipo, filas, 1 if tipo == &"plataforma" else 0, Sacos.trazar(tipo, filas, 1 if tipo == &"plataforma" else 0))
		en.y = m.altura(en.x, en.z)
		s._sumar_pieza(q, Transform3D(Basis(Vector3.UP, giro), en))
		q.puestos = q.lugares.size()
		q.rehacer()
		return q
	for caso: Array in [["un parapeto", [[&"parapeto", 4, Vector3(0, 0, 0), 0.0]]], ["una plataforma", [[&"plataforma", 5, Vector3(0, 0, -1.0), 0.0]]], ["una plataforma de lado", [[&"plataforma", 5, Vector3(0.4, 0, 0), 1.2]]],
			["dos parapetos en ángulo", [[&"parapeto", 4, Vector3(0, 0, 0), 0.0], [&"parapeto", 4, Vector3(1.3, 0, 1.3), PI * 0.5]]], ["una tronera", [[&"tronera", 3, Vector3(0, 0, 0), 0.1]]], ["una cama de 1 fila", [[&"cama", 1, Vector3(0, 0, -1.0), 0.0]]]]:
		for d: Array in caso[1]:
			pon.call(d[0], d[1], p + d[2], d[3])
		await t.cuadros(3)
		g.position = p + Vector3(0.1, 0, 7.5)
		g.position.y = m.altura(g.position.x, g.position.z)
		var meta := p + Vector3(0, 0, -7.5)
		meta.y = m.altura(meta.x, meta.z)
		var toca := 0
		var tarda := 0.0
		var sube := 0.0
		while tarda < 30.0 and not g._ir(meta, 1.5, 1.0 / 30.0):
			tarda += 1.0 / 30.0
			sube = maxf(sube, g.position.y - m.altura(g.position.x, g.position.z))
			for q in s.piezas:
				for e in q.estorbos:
					var l: Vector3 = e.inv * g.global_position
					if e.y1 - e.y0 > Sacos.SE_PISA and absf(l.x) < e.m.x and absf(l.z) < e.m.y:
						toca += 1
		t.revisar(tarda < 30.0 and toca == 0, "un enemigo rodea %s: %.0f s, %d veces adentro" % [caso[0], tarda, toca])
		if caso[1][0][1] == 1:
			t.revisar(sube > 0.2 and sube < 0.30, "la de una fila la pisa: sube %.2f" % sube)
		while not s.piezas.is_empty():
			s._borrar(s.piezas[0])
		await t.cuadros(2)
	# Una meta adentro: se queda al lado
	pon.call(&"plataforma", 5, p, 0.0)
	await t.cuadros(4)
	g.position = p + Vector3(0.1, 0, 8)
	g.position.y = m.altura(g.position.x, g.position.z)
	for i in 400:
		g._ir(p + Vector3(0, 0, 0.9), 1.5, 1.0 / 30.0)
	t.revisar(s.piezas[0].lejos(g.global_position) < 1.7 and not s.corta(g.global_position, g.global_position + Vector3(0, 0, 0.01)), "si su meta cae adentro, llega al lado: a %.2f m" % s.piezas[0].lejos(g.global_position))
	# Ven a través del aire, no de los sacos
	var ojo := g.global_position + Vector3(0, 1.0, 0)
	ojo = p + Vector3(0, 0.7, 6)
	t.revisar(not espacio.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, p + Vector3(0, 0.7, -6), 1)).is_empty(), "y los sacos les tapan la vista")


func sacos_guarda() -> void:
	await _abrir()
	var s := juego.sacos
	var p := _plaza()
	var j := juego.jugador
	_sacos(40)
	await _pone(p, p + Vector3.FORWARD * 30.0, Jugador.Postura.AGACHADO, 0.5)
	s.elegir(&"tronera")
	await _armar()
	await _pone(p + Vector3(6, 0.02, 0), p + Vector3(6, 0, -30), Jugador.Postura.DE_PIE, 0.5)
	s.elegir(&"cama")
	s.tocar(&"poner")
	await t.esperar(1.5)
	s.tocar(&"parar")
	j.cabeceo = -0.9
	await _pone(p + Vector3(-6, 0.02, 0), p + Vector3(-6, 0, -30), Jugador.Postura.DE_PIE, 0.5)
	s.elegir(&"saco")
	await t.esperar(0.3)
	await _armar(3.0)
	s.dejar()
	var n := s.puestos()
	var texto := var_to_str(s.a_datos())
	var era := s.piezas.map(func(q: Sacos.Pieza) -> Array: return [q.tipo, q.filas, q.puestos, q.completa(), q.global_position.snapped(Vector3.ONE * 0.01)])
	while not s.piezas.is_empty():
		s._borrar(s.piezas[0])
	s.de_datos(str_to_var(texto))
	var es := s.piezas.map(func(q: Sacos.Pieza) -> Array: return [q.tipo, q.filas, q.puestos, q.completa(), q.global_position.snapped(Vector3.ONE * 0.01)])
	t.revisar(es == era and s.puestos() == n and n > 15, "guardar y seguir deja %d sacos en %d piezas, igual: %s" % [n, es.size(), es == era])
	t.revisar(s.troneras.size() == 1, "y la tronera sigue sirviendo")
	# La mochila
	var inv := juego.inventario
	var cosas := inv.mochila.todo().size()
	juego.suelta.soltar()
	var donde := inv.fuera.lugar
	var d: Dictionary = str_to_var(var_to_str(inv.mochila_a_datos()))
	inv.recuperar_mochila(Principal.campana.deposito)
	t.revisar(inv.fuera == null and inv.mochila.todo().size() == cosas, "recuperarla la devuelve con sus %d cosas" % cosas)
	juego.suelta.volver_a_poner(d)
	t.revisar(inv.fuera != null and inv.fuera.lugar.is_equal_approx(donde) and inv.fuera.dentro.todo().size() == cosas and inv.fuera.nodo != null, "y al seguir la partida queda donde estaba")
	# Las partidas de antes estrenan dos atados
	for v in ["0.18.0", "0.19.0"]:
		var vieja := FileAccess.get_file_as_string("res://pruebas/partidas/%s.txt" % v)
		var c := Campana.de_texto(vieja)
		var hay: int = c.deposito.todo().reduce(func(k: int, o: Objeto) -> int: return k + (o.cantidad if o.id == Sacos.ID else 0), 0) as int
		t.revisar(hay == 80, "una partida de la %s encuentra %d sacos en el depósito" % [v, hay])
		hay = Campana.de_texto(c.a_texto()).deposito.todo().reduce(func(k: int, o: Objeto) -> int: return k + (o.cantidad if o.id == Sacos.ID else 0), 0) as int
		t.revisar(hay == 80, "y solo una vez")


## Frente a las paredes y ventanas de verdad de los mapas.
func sacos_casas() -> void:
	for op: StringName in [&"despejar", &"escombros"]:
		await _abrir(op)
		_sacos(80)
		_con(&"rifle")
		var j := juego.jugador
		var s := juego.sacos
		j.set_physics_process(true)
		var centros: Array[Vector3] = []
		for m: Muralla in juego.mundo.find_children("*", "StaticBody3D", true, false).filter(func(n: Node) -> bool: return n is Muralla):
			for f in m.get_children():
				if f is CollisionShape3D and f.shape is BoxShape3D and f.shape.size.y > 0.7 and maxf(f.shape.size.x, f.shape.size.z) > 1.4 and f.global_position.y - juego.mundo.altura(f.global_position.x, f.global_position.z) < 2.2:
					centros.append(f.global_position)
		var azar := RandomNumberGenerator.new()
		azar.seed = 39
		var son := 0
		var bien := 0
		var sirve := 0
		var por := {}
		for i in mini(60, centros.size() * 2):
			if sirve + 0 >= 6 and bien >= 10:
				break
			var en := centros[azar.randi() % centros.size()]
			var ang := azar.randf() * TAU
			var de := en + Vector3(cos(ang), 0, sin(ang)) * azar.randf_range(1.8, 2.8)
			de.y = juego._piso_en(Vector3(de.x, en.y, de.z)) + 0.04
			await _pone(de, en, Jugador.Postura.DE_PIE, 0.25)
			if not j.is_on_floor() or j.global_position.distance_to(de) > 0.5:
				continue
			if not s.elegir(&"plataforma"):
				continue
			son += 1
			if not s.plan.bien or s.plan.nota != "":
				var dice: String = s.plan.por + s.plan.nota
				por[dice] = por.get(dice, 0) + 1
				s.dejar()
				continue
			bien += 1
			if sirve < 6:
				var q := Sacos.Pieza.new(&"plataforma", s.plan.filas, s.plan.escalera, s.plan.lugares)
				s._sumar_pieza(q, s.plan.base)
				s.dejar()
				q.puestos = q.lugares.size()
				q.rehacer()
				await t.cuadros(2)
				s.subirse(q)
				await t.esperar(2.0)
				var c := juego.cobijo
				if c.apoyado and c.sobre == Cobijo.Sobre.BORDE and s.encima(j.global_position) == q:
					sirve += 1
				else:
					print("        no se apoya: %d filas en %s, sobre %s, a %.2f" % [q.filas, q.global_position, c.sobre, j.global_position.y - q.global_position.y - q.alto()])
					son += 100
				s._borrar(q)
				await t.cuadros(2)
			s.dejar()
		print("        ", op, ": ", por)
		t.revisar(bien >= 3 and sirve >= mini(6, bien) - 1, "%s: cabe en %d de %d sitios; acostado encima, apoyado en %d" % [op, bien, son % 100, sirve])
