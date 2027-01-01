class_name Personalizar
extends Taller
## La segunda lengüeta de la armería: el aspecto de tus armas con estrella. Camuflaje, amuleto, retícula y cuatro calcomanías,
## señalados con una línea al arma. Al tocar uno sale abajo la tira de opciones; se prueba en el arma y EQUIPAR lo deja puesto.

var en_prueba := &""                  ## la opción en prueba; "nada" es de fábrica


func personalizable(o: Objeto) -> bool:
	return o != null and (o.id in _c.vitrina or o.id in _c.favoritos)


func ver_arma(o: Objeto) -> void:
	_cerrar_aparte()
	super(o)


func _puesto_en(cual: StringName) -> StringName:
	var o := arma_vista
	if String(cual).begins_with("calco"):
		return o.calcos[int(String(cual).right(1))]
	return o.get(cual)


## [id, nombre, descripción]
func _opciones_de_aspecto() -> Array:
	match aparte:
		&"camo":
			return Apariencia.CAMUFLAJES.keys().map(func(id: StringName) -> Array: return [id, Apariencia.CAMUFLAJES[id][0], Apariencia.CAMUFLAJES[id][1]])
		&"amuleto":
			return Apariencia.AMULETOS.keys().map(func(id: StringName) -> Array: return [id, Apariencia.AMULETOS[id][0], Apariencia.AMULETOS[id][1]])
		&"reticula":
			return Apariencia.RETICULAS.keys().map(func(id: StringName) -> Array: return [id, Apariencia.RETICULAS[id][0], Apariencia.RETICULAS[id][1]])
	return Apariencia.CALCOS.keys().map(func(id: StringName) -> Array: return [id, Apariencia.CALCOS[id], "Se pega a los dos lados del arma"])


func _forma_y_color() -> Array:
	var s := String(en_prueba if en_prueba != &"nada" else &"").split(":")
	return [StringName(s[0]) if s[0] != "" else &"punto", StringName(s[1]) if s.size() > 1 else &"rojo"]


func _abrir_aparte(cual: StringName) -> void:
	aparte = cual
	var hay := _puesto_en(cual)
	en_prueba = hay if hay != &"" else (&"punto:rojo" if cual == &"reticula" else &"nada")
	juego.campamento.encuadrar(&"cerca")
	_probar()


func _cerrar_aparte() -> void:
	aparte = &""
	en_prueba = &""
	juego.campamento.prueba_de = {}
	if seccion_de_mesa():
		juego.campamento.encuadrar(&"mesa")


## Verdadero mientras se mira la mesa del armero.
func seccion_de_mesa() -> bool:
	return juego.campamento._toma == &"cerca"


func _probar() -> void:
	var p := {}
	var id := &"" if en_prueba == &"nada" else en_prueba
	if aparte in [&"camo", &"amuleto"]:
		p[String(aparte)] = id
	elif aparte != &"reticula" and aparte != &"":
		var c := arma_vista.calcos.duplicate()
		c[int(String(aparte).right(1))] = id
		p["calcos"] = c
	juego.campamento.prueba_de = p
	juego.campamento.mostrar_arma(arma_vista)


func _equipar_aspecto() -> void:
	var id := &"" if en_prueba == &"nada" else en_prueba
	if String(aparte).begins_with("calco"):
		arma_vista.calcos[int(String(aparte).right(1))] = id
	else:
		arma_vista.set(aparte, id)
	juego.sonar(&"recarga_corta", -8.0)
	_cerrar_aparte()
	vestir()
	juego.campamento.mostrar_arma(arma_vista)
	_c.guardar()
	avisar("Listo: así sale a la misión", VERDE)


## Verdadero si el toque era de esta pantalla.
func tocar_aspecto(id: StringName) -> bool:
	var t := String(id)
	if id in [&"lengueta_piezas", &"lengueta_aspecto"]:
		de_aspecto = id == &"lengueta_aspecto"
		pieza = &""
		elegida = &""
		_cerrar_aparte()
		juego.campamento.mostrar_arma(arma_vista)
	elif t.begins_with("aspecto_"):
		_abrir_aparte(StringName(t.trim_prefix("aspecto_")))
	elif t.begins_with("pinta_"):
		en_prueba = StringName(t.trim_prefix("pinta_"))
		if aparte == &"reticula" and en_prueba != &"nada":
			en_prueba = StringName("%s:%s" % [en_prueba, _color_puesto])
		_probar()
	elif t.begins_with("tinta_"):
		_color_puesto = StringName(t.trim_prefix("tinta_"))
		en_prueba = StringName("%s:%s" % [_forma_y_color()[0], _color_puesto])
	elif id == &"equipar_aspecto":
		_equipar_aspecto()
	elif id == &"cerrar_aspecto":
		_cerrar_aparte()
		juego.campamento.mostrar_arma(arma_vista)
	elif id == &"dar_estrella":
		if not arma_vista.id in _c.vitrina:
			_c.vitrina.append(arma_vista.id)
		_c.guardar()
	else:
		return false
	return true


var _color_puesto := &"rojo"


# --- Dibujo ---------------------------------------------------------------------------------

func _lenguetas(x: float) -> void:
	for i in 2:
		var id: StringName = [&"lengueta_piezas", &"lengueta_aspecto"][i]
		var si := de_aspecto == (i == 1)
		var caja := Rect2(x, 104 + i * 168, 62, 160)
		boton(id, caja, "", si)
		var c := caja.get_center()
		if i == 0:
			Iconos.herramientas(self, c, 21, NARANJA if si else HUESO)
		else:
			# Un pincel
			draw_line(c + Vector2(15, -17), c + Vector2(-3, 3), NARANJA if si else HUESO, 7, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -1), c + Vector2(1, 8), c + Vector2(-16, 19)]), NARANJA if si else HUESO)


func _apariencia(medio: Rect2, der: Rect2) -> void:
	var o := arma_vista
	var camp := juego.campamento
	if not personalizable(o):
		var aviso := Rect2(medio.get_center() - Vector2(330, 92), Vector2(660, 184))
		panel(aviso, 0.95)
		_texto_max("La personalización es para tus favoritas", aviso.position + Vector2(330, 46), 29, LETRA, 620)
		boton(&"dar_estrella", Rect2(aviso.position + Vector2(110, 88), Vector2(440, 72)), "Marcarla con estrella", true, 27)
		return
	var corta: bool = Armeria.ARMAS[o.id].ranura == &"pistola"
	if aparte == &"":
		var w := minf(320.0, medio.size.x * 0.30)
		for d: Array in [[&"camo", "CAMUFLAJE", _nombre_de(&"camo"), Rect2(medio.position, Vector2(w, 88)), Vector3(0, 0.02, 0.01) if not corta else Vector3(0, -0.02, 0.02)],
				[&"reticula", "RETÍCULA", _nombre_de(&"reticula"), Rect2(medio.end.x - w, medio.position.y, w, 88), Vector3(0, 0.12, 0.10) if not corta else Vector3(0, 0.07, 0.04)],
				[&"amuleto", "AMULETO", _nombre_de(&"amuleto"), Rect2(medio.position.x, medio.end.y - 88, w, 88), Vector3(0, 0.12, -0.04) if not corta else Vector3(0, 0.02, -0.01)]]:
			var caja: Rect2 = d[3]
			var p := camp.en_rifle(d[4])
			var arriba := caja.position.y < size.y * 0.4
			draw_line(p, Vector2(clampf(p.x, caja.position.x + 14, caja.end.x - 14), caja.end.y if arriba else caja.position.y), Color(LETRA, 0.55), 2, true)
			draw_circle(p, 6, LETRA)
			boton(StringName("aspecto_" + d[0]), caja, "", _puesto_en(d[0]) != &"")
			_texto_max_izq(d[1], caja.position + Vector2(16, 27), 25, LETRA, w - 28)
			_texto_max_izq(d[2], caja.position + Vector2(16, 62), 22, NARANJA if _puesto_en(d[0]) != &"" else APAGADO, w - 28)
		# Calcomanías: cuatro huecos
		var marco := Rect2(medio.end.x - 452, medio.end.y - 148, 452, 148)
		panel(marco, 0.92)
		_texto_en("CALCOMANÍAS", marco.position + Vector2(16, 24), 24, LETRA)
		for i in Apariencia.HUECOS:
			var caja := Rect2(marco.position + Vector2(14 + i * 108, 44), Vector2(98, 92))
			boton(StringName("aspecto_calco_%d" % i), caja, "", o.calcos[i] != &"")
			if o.calcos[i] == &"":
				_texto("+", caja.get_center(), 40, APAGADO)
			else:
				draw_texture_rect(Apariencia.dibujo("res://mundo/calcos/%s.png" % o.calcos[i]), Rect2(caja.position + Vector2(12, 9), Vector2(74, 74)), false)
		return
	var lista_o := _opciones_de_aspecto()
	# La retícula se ve en grande, dentro de un lente
	if aparte == &"reticula":
		var c := Vector2(medio.get_center().x, medio.position.y + medio.size.y * 0.40)
		var r := medio.size.y * 0.33
		draw_circle(c, r + 26, Color("15181a"), true, -1.0, true)
		draw_circle(c, r, Color("6f7f86"), true, -1.0, true)
		var suelo := PackedVector2Array()
		for k in 41:
			suelo.append(c + Vector2.from_angle(lerpf(0.22, PI - 0.22, k / 40.0)) * r)
		draw_colored_polygon(suelo, Color("7f7c66"))
		draw_arc(c, r + 12, 0, TAU, 80, Color("33393d"), 22, true)
		draw_arc(c, r + 1, 0, TAU, 80, Color(0, 0, 0, 0.5), 5, true)
		var suya := _forma_y_color()
		if arma_vista.de_aumento():
			var suyos := Armeria.aumentos(arma_vista.mira)
			Reticula.dibujar(self, c, r, arma_vista.mira, suyos[-1] * 0.5, Hud.TINTA_MIRA, Apariencia.COLORES[suya[1]], PackedFloat32Array([r * 0.40, r * 0.58, r * 0.74]))
		if arma_vista.mira != Reticula.CON_ESCALA:       # esa trae su propio centro; el color sí es el tuyo
			Apariencia.reticula(self, c, r * (0.14 if arma_vista.de_aumento() else 0.36), suya[0], Apariencia.COLORES[suya[1]])
		var k := 0
		for color: StringName in Apariencia.COLORES:
			var caja := Rect2(medio.position.x + 8, medio.position.y + 8 + k * 70, 62, 62)
			boton(StringName("tinta_" + color), caja, "", suya[1] == color)
			draw_circle(caja.get_center(), 18, Apariencia.COLORES[color], true, -1.0, true)
			k += 1
	# La tira de opciones, abajo
	var n := lista_o.size() + 1
	var hueco := 10.0
	var filas := ceili(n * (88.0 + hueco) / medio.size.x)
	var por := ceili(n / float(filas))
	var lado := minf(128.0, (medio.size.x - (por - 1) * hueco) / por)
	var y0 := medio.end.y - filas * (lado + hueco) + hueco
	draw_rect(Rect2(medio.position.x - 12, y0 - 14, medio.size.x + 24, size.y - y0 + 14), Color(0.05, 0.06, 0.07, 0.88))
	for i in n:
		var id: StringName = &"nada" if i == 0 else lista_o[i - 1][0]
		var caja := Rect2(medio.position.x + (i % por) * (lado + hueco), y0 + (i / por) * (lado + hueco), lado, lado)
		var suya: bool = en_prueba == id or (aparte == &"reticula" and id != &"nada" and _forma_y_color()[0] == id and en_prueba != &"nada")
		boton(StringName("pinta_" + id), caja, "", suya)
		_muestra(id, caja.grow(-6))
		var puesta := _puesto_en(aparte)
		if puesta == id or (id == &"nada" and puesta == &"") or (aparte == &"reticula" and String(puesta).begins_with(String(id) + ":")):
			draw_circle(caja.position + Vector2(lado - 16, 16), 12, VERDE, true, -1.0, true)
			Iconos.visto(self, caja.position + Vector2(lado - 16, 16), 7, Color("10201a"))
	# A la derecha, qué es
	panel(der, 0.95)
	var x := der.position.x + 26
	var w2 := der.size.x - 52
	var elegido_o: Array = lista_o.filter(func(d: Array) -> bool: return d[0] == en_prueba or (aparte == &"reticula" and d[0] == _forma_y_color()[0]))
	var nombre_o: String = "De fábrica" if en_prueba == &"nada" or elegido_o.is_empty() else elegido_o[0][1]
	_texto_max_izq({&"camo": "CAMUFLAJE", &"amuleto": "AMULETO", &"reticula": "RETÍCULA"}.get(aparte, "CALCOMANÍA %d" % (int(String(aparte).right(1)) + 1)), Vector2(x, der.position.y + 40), 25, APAGADO, w2 - 70)
	var cierre := Rect2(der.end.x - 78, der.position.y + 12, 62, 58)
	boton(&"cerrar_aspecto", cierre)
	Iconos.equis(self, cierre.get_center(), 17, LETRA)
	_texto_max_izq(nombre_o, Vector2(x, der.position.y + 98), 34, LETRA, w2)
	draw_line(Vector2(x, der.position.y + 128), Vector2(x + w2, der.position.y + 128), LINEA, 1)
	parrafo("Como salió de la caja" if en_prueba == &"nada" or elegido_o.is_empty() else elegido_o[0][2], Vector2(x, der.position.y + 166), w2, 25, LETRA)
	var ya := _puesto_en(aparte) == (&"" if en_prueba == &"nada" else en_prueba)
	boton(&"equipar_aspecto", Rect2(x, der.end.y - 104, w2, 80), "EQUIPADO" if ya else "EQUIPAR", not ya, 32)
	boton(&"pinta_nada", Rect2(x, der.end.y - 194, w2, 72), "Predeterminado", en_prueba == &"nada", 26)


func _nombre_de(cual: StringName) -> String:
	var id := _puesto_en(cual)
	if id == &"":
		return "Predeterminado"
	match cual:
		&"camo": return Apariencia.CAMUFLAJES[id][0] if Apariencia.CAMUFLAJES.has(id) else "Predeterminado"
		&"amuleto": return Apariencia.AMULETOS[id][0] if Apariencia.AMULETOS.has(id) else "Predeterminado"
	return Apariencia.RETICULAS[Apariencia.de_reticula(arma_vista)[0]][0]


func _muestra(id: StringName, r: Rect2) -> void:
	if id == &"nada":
		draw_arc(r.get_center(), r.size.x * 0.28, 0, TAU, 40, APAGADO, 4, true)
		draw_line(r.get_center() + Vector2(-1, 1) * r.size.x * 0.2, r.get_center() + Vector2(1, -1) * r.size.x * 0.2, APAGADO, 4, true)
		return
	match aparte:
		&"camo": draw_texture_rect_region(Apariencia.dibujo("res://mundo/camos/%s.png" % id), r, Rect2(0, 0, 150, 150))
		&"amuleto": Callable(Iconos, Apariencia.AMULETOS[id][2]).call(self, r.get_center(), r.size.x * 0.27, HUESO)
		&"reticula": Apariencia.reticula(self, r.get_center(), r.size.x * 0.32, id, Apariencia.COLORES[_forma_y_color()[1]])
		_: draw_texture_rect(Apariencia.dibujo("res://mundo/calcos/%s.png" % id), r.grow(-4), false)
