class_name Ropero
extends EquipoRapido
## La ropa, dentro de PERSONAJE: los cuadros a la derecha del operador y el panel para cambiarse o comprar.
## Lo tuyo se pone al tocarlo; lo que no tienes se prueba en el operador y se compra con el botón.

## id, nombre, sombra del cuadro y desde dónde se mira
const CUADROS: Array = [
	[&"sombrero", "Sombrero", "casco", &"v_cabeza"], [&"torso", "Camiseta", "camisa", &"v_torso"],
	[&"reloj", "Reloj", "reloj_pulsera", &"v_reloj"], [&"guantes", "Guantes", "guante", &"v_guantes"],
	[&"pantalon", "Pantalón", "pantalon", &"v_pantalon"], [&"botas", "Zapatos", "bota", &"v_botas"],
	[&"patron", "Camuflaje", "hoja", &"vestir"], [&"chaleco", "Color del chaleco", "chaleco", &"v_torso"],
	[&"parche", "Parche", "estrella_llena", &"espalda"], [&"cuchillo", "Hoja del cuchillo", "navaja", &"v_muslo"]]
const LUZ_PRUEBA: Array = [["Ahora", -1.0], ["Nublado", 14.0], ["Atardecer", 18.6], ["Noche", 23.0]]

var retratos := Retratos.new()
var cuadro := &""                    ## el que está abierto
var probando := &""                  ## lo que se prueba sin tenerlo
var terreno := &"arido"
var limpio := false                  ## el ojo: sin paneles
var luz_prueba := 0
var _antes := {}                     ## lo que llevaba antes de probarse algo


func _ropa() -> Vestuario:
	return _c.vestuario


func abrir_cuadro(cual: StringName) -> void:
	_dejar_de_probar()
	cuadro = cual
	corrido[&"ropero"] = 0.0
	var camp := juego.campamento
	camp.posar(false)
	camp.vuelta = PI
	for d: Array in CUADROS:
		if d[0] == cual:
			camp.encuadrar(d[3])
	if cual == &"parche":
		camp.vuelta = 0.25
	elif cual == &"cuchillo":
		camp.vuelta = PI - 1.0
	retratos.pedir(opciones().filter(func(id: StringName) -> bool: return not String(id).begins_with("patron_") and Vestuario.PIEZAS.has(id)).map(func(id: StringName) -> StringName: return StringName("ropa_" + id)), juego.traje())


func cerrar_cuadro() -> void:
	_dejar_de_probar()
	cuadro = &""
	limpio = false
	if luz_prueba != 0:
		luz_prueba = 0
		juego.poner_hora(_c.hora())
	var camp := juego.campamento
	camp.vuelta = PI
	camp.posar(true)
	camp.encuadrar(&"equipar")


func _dejar_de_probar() -> void:
	if probando != &"":
		probando = &""
		_ropa().puesto = _antes
		vestir()


## Lo que se puede poner en ese cuadro.
func opciones(cual := cuadro) -> Array:
	if cual == &"sombrero":
		return Objeto.CATALOGO.keys().filter(func(id: StringName) -> bool: return Objeto.CATALOGO[id].get("ranura") == &"cabeza")
	if cual == &"patron":
		return Vestuario.PATRONES.keys().map(func(p: StringName) -> StringName: return StringName("patron_" + p))
	return Vestuario.de_ranura(cual)


func _mi_gorro(id: StringName) -> Objeto:
	for o in juego.inventario.a_mano():
		if o.id == id:
			return o
	return null


func puesta(id: StringName) -> bool:
	return Inventario.en_ranura(juego.inventario.cabeza) == id if cuadro == &"sombrero" else (_ropa().lleva(id) and probando != id)


func tuya(id: StringName) -> bool:
	return (puesta(id) or _mi_gorro(id) != null) if cuadro == &"sombrero" else _ropa().es_mia(id)


func cuesta(id: StringName) -> int:
	return _c.precio(id) if cuadro == &"sombrero" else Vestuario.precio(id)


func tocar_ropa(id: StringName) -> void:
	_dejar_de_probar()
	if puesta(id):
		return
	if tuya(id):
		if cuadro == &"sombrero":
			ponerse(_mi_gorro(id))
		else:
			_ropa().poner(id)
			vestir()
		_c.guardar()
		return
	probando = id
	if cuadro == &"sombrero":
		return
	_antes = _ropa().puesto.duplicate()
	_ropa().poner(id)
	vestir()


func comprar_probado() -> void:
	var id := probando
	if _c.presupuesto < cuesta(id):
		avisar("No alcanza el presupuesto", LED)
		return
	if cuadro == &"sombrero":
		if not _c.comprar(id):
			avisar(SIN_SITIO + " en el depósito", LED)
			return
		probando = &""
		ponerse(_mi_gorro(id))
	else:
		_c.comprar_ropa(id)
		probando = &""
	juego.sonar(&"recarga", -10.0)
	avisar("%s: tuyo y puesto" % _nombre_ropa(id), VERDE)
	_c.guardar()


func _nombre_ropa(id: StringName) -> String:
	return Objeto.CATALOGO[id].nombre if Objeto.CATALOGO.has(id) and not Vestuario.PIEZAS.has(id) else Vestuario.nombre_de(id)


static func datos_ropa(id: StringName) -> String:
	if String(id).begins_with("patron_"):
		return ""
	if not Vestuario.PIEZAS.has(id):
		return Objeto.CATALOGO[id].hace_ver
	var d: Dictionary = Vestuario.PIEZAS[id]
	if not (d.temp as Array).is_empty():
		return "%d a %d °C • ruido %d%s" % [d.temp[0], d.temp[1], d.ruido, " • tapa la lluvia" if d.seco >= 60 else ""]
	return "Brilla: te ven más" if d.brillo >= 20 else ("%s kg" % _centesimas(d.kilos) if d.kilos > 0.0 else "")


# --- Dibujo ---------------------------------------------------------------------------

func _foto_ropa(id: StringName, caja: Rect2, luz := 1.0) -> void:
	if String(id).begins_with("patron_"):
		var tela := Colores.camuflaje(2.6, StringName(String(id).trim_prefix("patron_"))).albedo_texture
		var lado := minf(caja.size.x, caja.size.y)
		var r := Rect2(caja.get_center() - Vector2.ONE * lado * 0.5, Vector2.ONE * lado)
		draw_texture_rect_region(tela, r, Rect2(0, 0, 110, 110), Color(1, 1, 1, luz))
		draw_rect(r, LINEA, false, 1)
	elif Vestuario.PIEZAS.has(id):
		var foto: Texture2D = retratos.fotos.get(StringName("ropa_" + id))
		if foto != null:
			var lado := minf(caja.size.x, caja.size.y)
			draw_texture_rect(foto, Rect2(caja.get_center() - Vector2.ONE * lado * 0.5, Vector2.ONE * lado), false, Color(1, 1, 1, luz))
	else:
		_foto_en(id, caja.grow(-6), luz)


func _que_lleva(cual: StringName) -> StringName:
	if cual == &"sombrero":
		return Inventario.en_ranura(juego.inventario.cabeza)
	return StringName("patron_" + _ropa().puesto[&"patron"]) if cual == &"patron" else _ropa().puesto[cual]


## Dos columnas de cuadros, pegadas a la derecha.
func _cuadros_de_ropa() -> void:
	var der := size.x - _margen.x
	var w := 212.0
	var alto := (size.y - 104 - 224.0) / 5.0
	for i in CUADROS.size():
		var d: Array = CUADROS[i]
		var caja := Rect2(der - w * 2 - 10 + (i % 2) * (w + 10), 104 + (i / 2) * alto, w, alto - 10)
		_botones[StringName("cuadro_" + d[0])] = caja
		draw_style_box(_borde(Color(0.085, 0.10, 0.112, 0.94), NARANJA if _bajo == StringName("cuadro_" + d[0]) else LINEA, 1, 4), caja)
		var id := _que_lleva(d[0])
		if id != &"" and (retratos.fotos.has(StringName("ropa_" + id)) or not Vestuario.PIEZAS.has(id)):
			_foto_ropa(id, Rect2(caja.position + Vector2(6, 30), caja.size - Vector2(12, 58)))
		else:
			icono(d[2], caja.get_center(), 24, Color(HUESO, 0.45))
		_texto_max_izq(d[1], caja.position + Vector2(10, 18), 21, LETRA, w - 20)
		_texto_max_izq("Nada" if id == &"" else _nombre_ropa(id).trim_prefix("Camuflaje "), Vector2(caja.position.x + 10, caja.end.y - 16), 18, HUESO, w - 20)


func _marco_ropero() -> Rect2:
	return Rect2(size.x * 0.655, 84, size.x * 0.345, size.y - 84)


func _panel_ropa() -> void:
	var p := _marco_ropero()
	if limpio:
		for i in LUZ_PRUEBA.size():
			boton(StringName("luz_%d" % i), Rect2(size.x - _margen.x - (LUZ_PRUEBA.size() - i) * 168, 112, 158, 60), LUZ_PRUEBA[i][0], i == luz_prueba, 25)
		boton(&"ojo", Rect2(size.x - _margen.x - 84, size.y - 120, 84, 84), "", true)
		Iconos.ojo(self, Vector2(size.x - _margen.x - 42, size.y - 78), 28, LETRA)
		return
	draw_rect(p, Color(LISO, 0.97))
	draw_line(p.position, Vector2(p.position.x, p.end.y), Color(NARANJA, 0.7), 2)
	var x := p.position.x + 24
	var w := p.end.x - _margen.x - x
	var titulo := ""
	for d: Array in CUADROS:
		if d[0] == cuadro:
			titulo = d[1]
	var y := p.position.y + 96.0
	if cuadro == &"patron":
		y += 62
	var pie := 264.0 if probando == &"" else 348.0
	var dentro := Rect2(x, y, w, size.y - y - pie)
	var ids := opciones()
	var h := 116.0
	var sube := lista(&"ropero", dentro, ids.size() * (h + 10))
	for i in ids.size():
		var id: StringName = ids[i]
		var caja := Rect2(x, dentro.position.y + i * (h + 10) - sube, w, h)
		if caja.end.y < dentro.position.y or caja.position.y > dentro.end.y:
			continue
		var si := puesta(id)
		var mia := tuya(id)
		boton(StringName("vestir_" + id), caja, "", si or probando == id)
		_recortes[StringName("vestir_" + id)] = dentro
		_foto_ropa(id, Rect2(caja.position + Vector2(8, 8), Vector2(126, h - 16)), 1.0 if mia or probando == id else 0.75)
		var der := "PUESTO" if si else ("TUYO" if mia else dolares(cuesta(id)))
		var ancho_der := _ancho(der, 23) + 24
		_texto_max_izq(_nombre_ropa(id).trim_prefix("Camuflaje "), Vector2(caja.position.x + 148, caja.position.y + 38), 26, LETRA, w - 160)
		var dice := datos_ropa(id) if cuadro != &"patron" else "Aquí te tapa: %s" % _tapa(id).to_lower()
		_texto_max_izq(dice, Vector2(caja.position.x + 148, caja.position.y + 80), 20, APAGADO, w - 160 - ancho_der)
		_texto_der(der, Vector2(caja.end.x - 14, caja.position.y + 80), 23, NARANJA if si else (VERDE if mia else (AMBAR if _c.presupuesto >= cuesta(id) else LED)))
	draw_rect(Rect2(p.position + Vector2(2, 0), Vector2(p.size.x, dentro.position.y - p.position.y - 4)), LISO)
	draw_rect(Rect2(p.position.x + 2, dentro.end.y + 4, p.size.x, 400), LISO)
	_texto_max_izq(titulo, Vector2(x, p.position.y + 42), 34, LETRA, w - 190)
	var cierre := Rect2(x + w - 66, p.position.y + 12, 66, 60)
	boton(&"cerrar_cuadro", cierre)
	Iconos.equis(self, cierre.get_center(), 18, LETRA)
	boton(&"ojo", Rect2(x + w - 142, p.position.y + 12, 66, 60))
	Iconos.ojo(self, Vector2(x + w - 109, p.position.y + 42), 22, LETRA)
	if cuadro == &"patron":
		var nombre := ""
		for t: Array in Vestuario.TERRENOS:
			if t[0] == terreno:
				nombre = t[1]
		boton(&"terreno", Rect2(x, p.position.y + 88, w, 54), "Terreno: %s  (toca para cambiar)" % nombre, false, 23)
	var ry := size.y - pie + 22.0
	draw_line(Vector2(x, ry - 8), Vector2(x + w, ry - 8), LINEA, 1)
	var r := _ropa().rango()
	var cam := _ropa().texto_camuflaje(terreno)
	var filas: Array = [["Abrigo", "%d a %d °C" % r, LETRA if _c.grados >= r[0] and _c.grados <= r[1] else AMBAR], ["Lluvia", "tapa %d %%" % _ropa().impermeable(), LETRA], ["Ruido", _ropa().texto_ruido().to_lower(), LETRA if _ropa().ruido() < 1.1 else AMBAR],
		["Camuflaje", cam.to_lower(), {"ALTO": VERDE, "MEDIO": AMBAR, "BAJO": LED}[cam]], ["Te ven a", "%d m de pie" % roundi(Guardia.VISTA[0] * _ropa().se_ve(&"arido")), LETRA], ["Peso", "%s kg" % decimal(_ropa().kilos()), LETRA]]
	for i in filas.size():
		var en := Vector2(x + (i % 2) * w * 0.5, ry + 24 + (i / 2) * 42)
		_texto_en(filas[i][0], en, 22, APAGADO)
		_texto_max_izq(filas[i][1], en + Vector2(108, 0), 23, filas[i][2], w * 0.5 - 116)
	if probando != &"":
		boton(&"comprar_probado", Rect2(x, size.y - 36 - 146, w, 74), "Comprar y ponerme • %s" % dolares(cuesta(probando)), true, 27)
	boton(&"cerrar_cuadro_2", Rect2(x, size.y - 36 - 60, w, 60), "Listo", false, 27)


func _otro_panel() -> bool:
	if cuadro == &"":
		return false
	_panel_ropa()
	return true


func _tapa(id: StringName) -> String:
	var c: float = Vestuario.PATRONES[StringName(String(id).trim_prefix("patron_"))].va[terreno]
	return "ALTO" if c >= 0.8 else ("MEDIO" if c >= 0.5 else "BAJO")
