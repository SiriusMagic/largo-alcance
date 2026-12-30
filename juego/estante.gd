class_name Estante
extends Gente
## La vitrina de los blindajes y las mochilas: a la izquierda qué protege o cuánto carga, en medio la pieza y a la derecha todas las que hay.

const EN_ESTANTE: Array[StringName] = [&"chalecos", &"mochilas"]
const ORDENES := {&"chalecos": ["Precio", "Protección", "Peso"], &"mochilas": ["Precio", "Capacidad", "Peso"]}

var en_vitrina := &""
var orden_tienda := 0
var condicion := &"nuevo"             ## nuevo, seminuevo o gastado: cómo se compra lo que protege
var _del_estante := &""


func _peso_del_orden(id: StringName) -> float:
	var d: Dictionary = Objeto.CATALOGO[id]
	match orden_tienda:
		1: return -(Blindaje.NIVELES[id] as Array).reduce(func(n: int, v: int) -> int: return n + v, 0) - Blindaje.placas(id) if d.ranura == &"chaleco" else -(d.bolsas as Vector2i).x * (d.bolsas as Vector2i).y
		2: return d.kilos
	return _c.precio_de(id)


func _estante(caja: Rect2, ids: Array) -> void:
	var de: StringName = Objeto.nuevo(ids[0]).seccion()
	ids = ids.filter(func(i: StringName) -> bool: return Objeto.CATALOGO[i].has("ranura"))      # la plegada de repuesto no se lleva puesta
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return _peso_del_orden(a) < _peso_del_orden(b))
	if not en_vitrina in ids or _del_estante != de:
		_del_estante = de
		var puesto := Inventario.en_ranura(juego.inventario.torso if de == &"chalecos" else juego.inventario.espaldar)
		en_vitrina = puesto if puesto in ids else ids[0]
	var id := en_vitrina
	var d: Dictionary = Objeto.CATALOGO[id]
	var ancho_lista := clampf(caja.size.x * 0.40, 560.0, 700.0)
	var x := caja.position.x
	var ancho := minf(560.0, caja.size.x - ancho_lista - 280.0)
	# La pieza, grande, en el hueco del medio
	var medio := Rect2(x + ancho + 10, caja.position.y + 20, caja.size.x - ancho_lista - ancho - 40, caja.size.y - 150)
	_foto_en(id, medio.grow(-6))
	_estrellas(id, Vector2(medio.position.x + 30, medio.position.y + 8), 18, medio.grow(20))
	_texto_max_izq(d.nombre, Vector2(x, caja.position.y + 24), 38, LETRA, ancho + 60)
	var y := caja.position.y + 64
	var chapas: Array = [["placa", str(Blindaje.placas(id))], ["", "BLINDAJE" if de == &"chalecos" else "MOCHILA"], ["", "%s kg" % _centesimas(d.kilos)]]
	if de == &"mochilas":
		chapas.pop_front()
		chapas.append(["", "carga hasta %d kg" % roundi(d.limite)])
	else:
		chapas.append(["", "estado %d %%" % roundi(_estado_de_compra())])
	var cx := x
	for k: Array in chapas:
		var w := _ancho(k[1], 20) + (46.0 if k[0] != "" else 22.0)
		draw_style_box(_borde(Color(0.10, 0.12, 0.135, 1), LINEA), Rect2(cx, y, w, 32))
		if k[0] != "":
			Iconos.placa(self, Vector2(cx + 18, y + 16), 10, HUESO)
		_texto_der(k[1], Vector2(cx + w - 11, y + 16), 20, HUESO)
		cx += w + 8
	y += 58
	if de == &"chalecos":
		_blindaje(id, Rect2(x, y, ancho, caja.end.y - y - 100))
	else:
		_carga(id, Rect2(x, y, ancho, caja.end.y - y - 100))
	_lista_del_estante(Rect2(caja.end.x - ancho_lista, caja.position.y, ancho_lista, caja.size.y - 104), ids, de)
	var cuesta := _c.precio_de(id, condicion)
	var alcanza := _c.presupuesto >= cuesta
	var pie := Rect2(caja.end.x - ancho_lista, caja.end.y - 86, ancho_lista, 86)
	boton(&"pedir_vitrina", Rect2(pie.position, Vector2(pie.size.x * 0.5 - 8, 86)), "Pedir • %s" % dolares(cuesta), false, 27)
	boton(&"pedir_y_poner", Rect2(pie.position + Vector2(pie.size.x * 0.5 + 8, 0), Vector2(pie.size.x * 0.5 - 8, 86)), "Pedir y ponerme", alcanza, 27)


func _estado_de_compra() -> float:
	for k: Array in Campana.CONDICIONES:
		if k[0] == condicion:
			return k[2]
	return 100.0


## El cuerpo dibujado con su nivel en cada parte.
func _blindaje(id: StringName, caja: Rect2) -> void:
	var d: Dictionary = Objeto.CATALOGO[id]
	_texto_en("Cantidad máxima de placas: %d" % Blindaje.placas(id), Vector2(caja.position.x, caja.position.y), 25, LETRA)
	var y := caja.position.y + 22
	var alto := minf(caja.size.y - 210, 440.0)
	var cuadro_ := Rect2(caja.position.x, y, caja.size.x, alto)
	draw_style_box(_borde(Color(0.055, 0.066, 0.076, 1), LINEA), cuadro_)
	var c := cuadro_.get_center()
	var u := (alto - 36) / 100.0
	var niveles: Array = Blindaje.NIVELES[id]
	Blindaje.dibujar(self, c, alto - 36, niveles)
	# Cada parte con su línea: tres a la izquierda y tres a la derecha
	var marcas: Array = [[0, -1, -33.0, -2.4, -0.38], [1, -1, -21.0, -8.0, -0.12], [2, -1, -3.0, -8.0, 0.14], [3, 1, -19.0, 16.0, -0.30], [4, 1, 0.0, 19.4, -0.02], [5, 1, 22.0, 7.0, 0.28]]
	for m: Array in marcas:
		var n: int = niveles[m[0]]
		var tinte: Color = Blindaje.color(n) if n > 0 else APAGADO
		var lado: float = m[1]
		var punto := c + Vector2(m[3], m[2]) * u
		var letra := Vector2(cuadro_.position.x + 20 if lado < 0 else cuadro_.end.x - 20, c.y + alto * (m[4] as float))
		var codo := Vector2(letra.x + (150 if lado < 0 else -170), letra.y)
		draw_polyline(PackedVector2Array([codo, Vector2(lerpf(codo.x, punto.x, 0.45), letra.y), punto]), Color(tinte, 0.7), 1.5, true)
		draw_circle(punto, 4, tinte)
		var nombre: String = Blindaje.NOMBRE[Blindaje.ZONAS[m[0]]]
		var nivel := "Nivel %d" % n if n > 0 else "Sin blindaje"
		if lado < 0:
			_texto_en(nombre, letra + Vector2(0, -12), 20, HUESO)
			_texto_en(nivel, letra + Vector2(0, 13), 22, tinte)
		else:
			_texto_der(nombre, letra + Vector2(0, -12), 20, HUESO)
			_texto_der(nivel, letra + Vector2(0, 13), 22, tinte)
	y += alto + 30
	for i in Campana.CONDICIONES.size():
		var k: Array = Campana.CONDICIONES[i]
		boton(StringName("condicion_" + k[0]), Rect2(caja.position.x + i * (caja.size.x + 10) / 3.0, y - 12, (caja.size.x - 20) / 3.0, 48), "%s • %d %%" % [k[1], roundi(k[2])], condicion == k[0], 21)
	y += 66
	y = parrafo(d.hace_ver + ".", Vector2(caja.position.x, y), caja.size.x, 24, HUESO)
	_texto_max_izq("%s • aguanta %d puntos • la tela para el %d %% en el pecho" % [d.material, roundi(d.aguanta), roundi((Blindaje.PARA[niveles[1]] as float) * 100)], Vector2(caja.position.x, y + 6), 21, APAGADO, caja.size.x)


## Cuánto entra de cada tipo: lo que ya tienes sin mochila y, entre paréntesis, lo que suma esta.
func _carga(id: StringName, caja: Rect2) -> void:
	var cap := Blindaje.capacidad(juego.inventario, id)
	var ahora := Blindaje.capacidad(juego.inventario, Inventario.en_ranura(juego.inventario.espaldar))
	var filas: Array = Blindaje.CARGA.filter(func(k: Array) -> bool: return cap.has(k[0]))
	var alto := minf(52.0, (caja.size.y - 120) / filas.size())
	var y := caja.position.y
	for k: Array in filas:
		var n: Array = cap[k[0]]
		var sangra := 34.0 if k[3] else 0.0
		draw_style_box(_borde(Color(0.075, 0.09, 0.10, 0.9), Color(LINEA, 0.3)), Rect2(caja.position.x + sangra, y, caja.size.x - sangra, alto - 6))
		var cy := y + (alto - 6) * 0.5
		icono(k[2], Vector2(caja.position.x + sangra + 26, cy), 14, HUESO)
		_texto_max_izq(k[1], Vector2(caja.position.x + sangra + 56, cy), 24, LETRA, caja.size.x - sangra - 210)
		var mas: int = n[1]
		var cambia: int = mas - (ahora[k[0]][1] as int)
		_texto_der("(+%d)" % mas, Vector2(caja.end.x - 14, cy), 24, VERDE if cambia > 0 else (LED if cambia < 0 else HUESO))
		_texto_der(str(n[0]), Vector2(caja.end.x - 82, cy), 25, LETRA)
		y += alto
	y += 26
	y = parrafo((Objeto.CATALOGO[id].hace_ver as String) + ".", Vector2(caja.position.x, y), caja.size.x, 24, HUESO)
	_texto_max_izq("Lo tuyo sin mochila y, entre paréntesis, lo que suma. Verde: más que la que llevas", Vector2(caja.position.x, y + 6), 20, APAGADO, caja.size.x)


func _lista_del_estante(caja: Rect2, ids: Array, de: StringName) -> void:
	var dentro := Rect2(caja.position + Vector2(0, 64), caja.size - Vector2(12, 64))
	var w := (dentro.size.x - 12) * 0.5
	var h := 176.0
	var sube := lista(&"vitrina", dentro, ceilf(ids.size() / 2.0) * (h + 12))
	for i in ids.size():
		var id: StringName = ids[i]
		var d: Dictionary = Objeto.CATALOGO[id]
		var c := Rect2(dentro.position + Vector2((i % 2) * (w + 12), (i / 2) * (h + 12) - sube), Vector2(w, h))
		if c.end.y < dentro.position.y or c.position.y > dentro.end.y:
			continue
		boton(StringName("vitrina_" + id), c, "", id == en_vitrina)
		_recortes[StringName("vitrina_" + id)] = dentro
		_foto_en(id, Rect2(c.position + Vector2(w * 0.44, 44), Vector2(w * 0.53, h - 58)))
		_texto_max_izq(d.nombre, c.position + Vector2(14, 25), 23, LETRA, w - 28)
		if de == &"chalecos":
			for k in Blindaje.placas(id):
				Iconos.placa(self, c.position + Vector2(24 + k * 24, 66), 10, HUESO)
			_texto_en("Nivel %d" % d.nivel if d.nivel > 0 else "Sin blindaje", c.position + Vector2(14, 98), 20, APAGADO)
		else:
			_texto_en("%d kg" % roundi(d.limite), c.position + Vector2(14, 68), 20, APAGADO)
			var suyo := Blindaje.capacidad(juego.inventario, id)
			_texto_en("+%d celdas" % suyo[&"general"][1], c.position + Vector2(14, 98), 20, APAGADO)
		var cuesta := _c.precio_de(id, condicion)
		Iconos.billete(self, Vector2(c.position.x + 28, c.end.y - 24), 13)
		_texto_en(dolares(cuesta), Vector2(c.position.x + 50, c.end.y - 24), 24, LETRA if _c.presupuesto >= cuesta else LED)
		if id == Inventario.en_ranura(juego.inventario.torso if de == &"chalecos" else juego.inventario.espaldar):
			_texto_der("PUESTO" if de == &"chalecos" else "PUESTA", Vector2(c.end.x - 14, c.end.y - 24), 21, NARANJA, true)
	tapar(dentro)
	boton(&"ordenar_tienda", Rect2(caja.position, Vector2(caja.size.x, 52)), "Ordenar por: %s" % (ORDENES[de][orden_tienda] as String).to_lower(), false, 23)


func _pedir_vitrina(poner: bool) -> void:
	var tenia := _c.deposito.objetos.duplicate()
	if not _c.comprar(en_vitrina, condicion):
		avisar("No alcanza el presupuesto" if _c.presupuesto < _c.precio_de(en_vitrina, condicion) else "No hay espacio en el depósito", LED)
		return
	juego.sonar(&"recarga", -10.0)
	var nuevo: Objeto = null
	for o in _c.deposito.objetos:
		if o.id == en_vitrina and not o in tenia:
			nuevo = o
	var nombre: String = Objeto.CATALOGO[en_vitrina].nombre
	if poner and nuevo != null and juego.inventario.cambiar_pieza(nuevo, juego.inventario.torso if nuevo.dato("ranura") == &"chaleco" else juego.inventario.espaldar):
		vestir()
		avisar("%s: ya va contigo" % nombre, VERDE)
	elif poner:
		avisar("%s: está en el depósito, lo que llevas no cabe en él" % nombre, AMBAR)
	else:
		avisar("%s: ya está en el depósito" % nombre, VERDE)
	_c.guardar()
