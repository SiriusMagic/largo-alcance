class_name Gente
extends Personalizar
## Una sola pantalla para todos: con quién juegas, quiénes van contigo y los contactos de la base. Y el cuaderno de lo que hiciste.
## Elegir a uno nunca te quita un arma ni una acción: solo te suma lo que él sabe hacer mejor.

const FIJOS: Array[StringName] = [&"francotirador", &"observador", &"operador_radio", &"medico_campo", &"mecanico"]
const VAN := 3                        ## cuántos caben contigo en el helicóptero
## [lo que hace, su ventaja si juegas con él, otra ventaja, lo que hace si va contigo]
const PERSONAJES := {
	&"francotirador": ["Tira de lejos", "+2 de precisión: la mira se mueve la mitad y el tiro se abre menos", "Acciona el cerrojo 10 % más rápido", "Si los descubren, tira hasta 420 m y falla menos"],
	&"observador": ["Encuentra a los enemigos", "+2 de vista: los que tengas de frente se marcan solos en el mapa", "Las lecturas del telémetro gastan la mitad", "Marca a los que ve, dice a cuántos metros están y avisa si uno viene por detrás"],
	&"operador_radio": ["Sostiene la señal", "+2 de señal: 25 puntos más, con la radio grande", "La radio gasta la mitad de batería", "Cerca de él la señal sube 25 puntos"],
	&"medico_campo": ["Mantiene a todos de pie", "+2 de curación: vendas, inyectores y botiquines en la mitad de tiempo", "Cuatro curas para ti o para el que caiga", "Tiene cuatro curas por salida: +45 % de vida y limpia heridas"],
	&"mecanico": ["Arregla lo que rueda", "+2 de velocidad al reparar vehículos: la mitad de tiempo", "Al volante frena y dobla mejor", "Si está a tu lado, reparan el vehículo entre los dos: la mitad de tiempo"],
	&"mando": ["Reparte los blancos", "Los encargos pagan 15 % más", "Tu escuadra acierta 20 % más", "La escuadra acierta 20 % más tiros"],
	&"medico": ["Cirujano de campaña", "Lo que te cura rinde la mitad más", "Sangras 40 % más despacio", "Trae dos curas: +45 % de vida y limpia heridas. Se suman a las del médico"],
	&"intendente": ["Que no falte nada", "Cargas 12 kg más sin cansarte", "La tienda te cobra 10 % menos, menos en la ropa", "Lleva el doble de balas, vendas, comida y agua para pasarte"],
	&"armero": ["Las armas, siempre listas", "Tus armas se ensucian la mitad", "Recargas 15 % más rápido", "Tus armas se ensucian la mitad"],
	&"intel": ["Sabe dónde están", "Al llegar, los jefes y los cuatro más cercanos salen en el mapa", "Los enemigos te notan 12 % menos", "Al llegar marca en el mapa a los jefes y a los cuatro más cercanos"],
	&"apoyo": ["El helicóptero, cerca", "El helicóptero llega casi en la mitad de tiempo", "El alijo te sale gratis", "El helicóptero llega casi en la mitad de tiempo"],
	&"temporada": ["Aguanta cualquier clima", "El frío te pega la mitad", "La comida y el agua te duran un tercio más", "El frío te pega un tercio menos"],
	&"meteorologo": ["Lee el cielo", "Sabe qué tiempo viene dos minutos antes", "Con lluvia, nieve o niebla te ven todavía menos", "Avisa dos minutos antes de que cambie el tiempo"]}


var seccion := &"entrada"
var sub := &""
var contacto := &"mando"


func _elegir() -> void:
	_gente("PERSONAJE", PantallaBase.PESTANAS_PERSONAJE, &"elegir")


func _contactos() -> void:
	_gente("ESCUADRA Y CONTACTOS", [], &"")


func _casilla(caja: Rect2, puesta: bool, texto: String, tam := 23, color := LETRA) -> void:
	var lado := minf(30.0, caja.size.y - 12)
	var cuadro := Rect2(caja.position + Vector2(12, (caja.size.y - lado) * 0.5), Vector2(lado, lado))
	draw_style_box(_borde(Color(0.30, 0.17, 0.09, 1) if puesta else Color(0.08, 0.09, 0.10, 1), NARANJA if puesta else HUESO, 2, 4), cuadro)
	if puesta:
		Iconos.visto(self, cuadro.get_center(), lado * 0.42, NARANJA)
	_texto_max_izq(texto, Vector2(cuadro.end.x + 12, caja.get_center().y), tam, color, caja.end.x - cuadro.end.x - 20)


func _tarjeta_de(d: Dictionary, caja: Rect2, alto_foto: float) -> void:
	draw_style_box(_borde(Color(d.fondo as Color).darkened(0.58), LINEA, 1, 6), caja)
	for k in 6:
		draw_rect(Rect2(caja.position.x + 2, caja.position.y + 2 + k * caja.size.y * 0.09, caja.size.x - 4, caja.size.y * 0.09), Color(d.fondo, 0.44 * (1.0 - k / 6.0)))
	if alto_foto > 0.0 and retratos.fotos.has(d.id):
		draw_texture_rect(retratos.fotos[d.id], Rect2(caja.position.x + 4, caja.end.y - 4 - alto_foto, alto_foto, alto_foto), false)


func _gente(titulo: String, pestanas: Array, cual: StringName) -> void:
	velo(0.80)
	var m := _margen.x
	var det_ancho := 500.0
	var hueco := 14.0
	var ancho := size.x - m * 2 - det_ancho - 22.0
	var van := _c.grupo()
	var solo := van.is_empty()
	# Arriba, con quién juegas y quién va contigo
	_texto_en("Tu escuadra", Vector2(m, 126), 29, LETRA)
	_texto_en("%d de %d van contigo" % [_c.grupo().size(), caben()], Vector2(m + 16 + _ancho("Tu escuadra", 29), 127), 23, APAGADO)
	var lobo := Rect2(m + ancho - 430, 102, 430, 52)
	_botones[&"lobo_solitario"] = lobo
	draw_style_box(_borde(Color(0.30, 0.17, 0.09, 0.9) if solo else Color(0.08, 0.095, 0.105, 0.94), NARANJA if solo else LINEA, 2 if solo else 1, 4), lobo)
	_casilla(lobo, solo, "Lobo solitario: vas sin nadie", 25)
	var n := FIJOS.size()
	var w := (ancho - hueco * (n - 1)) / n
	var alto := (size.y - 164 - 30) * 0.50
	for i in n:
		var id: StringName = FIJOS[i]
		var d := quien_es(id)
		var caja := Rect2(m + i * (w + hueco), 164, w, alto)
		var suyo: bool = id == _c.personaje
		var va: bool = id in van and not suyo
		_botones[StringName("contacto_" + id)] = caja
		var lado := minf(w - 8, alto - 150)
		_tarjeta_de(d, caja, 0.0)
		if retratos.fotos.has(id):
			draw_texture_rect(retratos.fotos[id], Rect2(caja.get_center().x - lado * 0.5, caja.position.y + 6, lado, lado), false, Color.WHITE)
		icono(d.icono, caja.position + Vector2(28, 30), 17)
		var y := caja.end.y - 146
		draw_rect(Rect2(caja.position.x + 2, y, w - 4, 144), Color(0.045, 0.054, 0.062, 0.93))
		_texto_max_izq(nombre_del_rol(id), Vector2(caja.position.x + 14, y + 24), 27, NARANJA if suyo else LETRA, w - 24)
		_texto_max_izq(d.nombre, Vector2(caja.position.x + 14, y + 54), 21, APAGADO, w - 24)
		_pie_de(id, Rect2(caja.position.x + 8, caja.end.y - 68, w - 16, 58), suyo, va)
		if id == contacto:
			draw_style_box(_borde(Color(0, 0, 0, 0), NARANJA, 3, 6), caja.grow(2))
	# Abajo, los contactos de la base
	var otros: Array = Retratos.CONTACTOS.filter(func(c: Dictionary) -> bool: return not c.id in FIJOS)
	var y0 := 164 + alto + 40
	_texto_en("Contactos", Vector2(m, y0 - 16), 27, LETRA)
	var columnas := ceili(otros.size() / 2.0)
	var cw := (ancho - hueco * (columnas - 1)) / columnas
	var ch := (size.y - 30 - y0 - hueco) * 0.5
	for i in otros.size():
		var d: Dictionary = otros[i]
		var caja := Rect2(m + (i % columnas) * (cw + hueco), y0 + (i / columnas) * (ch + hueco), cw, ch)
		_botones[StringName("contacto_" + d.id)] = caja
		var lado := minf(ch - 8, cw * 0.40)
		_tarjeta_de(d, caja, lado)
		var x := caja.position.x + lado + 12
		var suyo: bool = d.id == _c.personaje
		_texto_max_izq(d.nombre, Vector2(x, caja.position.y + 30), 25, NARANJA if suyo else LETRA, caja.end.x - x - 40)
		_texto_max_izq(d.rol, Vector2(x, caja.position.y + 60), 20, APAGADO, caja.end.x - x - 12)
		_pie_de(d.id, Rect2(x, caja.end.y - 64, caja.end.x - x - 8, 56), suyo, d.id in van and not suyo)
		if d.id in _c.favoritos:
			Iconos.estrella(self, Vector2(caja.end.x - 22, caja.position.y + 22), 10, DORADO)
		if d.id == contacto:
			draw_style_box(_borde(Color(0, 0, 0, 0), NARANJA, 3, 6), caja.grow(1))
	_detalle_de(Rect2(size.x - m - det_ancho, 108, det_ancho, size.y - 108 - 30))
	cabecera(titulo, pestanas, cual)


## La casilla para llevarlo, o el letrero si juegas con él.
func _pie_de(id: StringName, pie: Rect2, suyo: bool, va: bool) -> void:
	if suyo:
		draw_style_box(_caja_estilo(Color(0.42, 0.24, 0.08, 0.95), 4), pie)
		_texto_max("JUEGAS CON ESTE", pie.get_center(), 24, LETRA, pie.size.x - 12)
		return
	_botones[StringName("va_" + id)] = pie
	draw_style_box(_borde(Color(0.10, 0.12, 0.13, 0.95), VERDE if va else LINEA, 1, 4), pie)
	_casilla(pie, va, "Va contigo", 23, LETRA if va else HUESO)


static func quien_es(id: StringName) -> Dictionary:
	return Retratos.CONTACTOS.filter(func(c: Dictionary) -> bool: return c.id == id)[0]


static func nombre_del_rol(id: StringName) -> String:
	return "FRANCOTIRADOR" if id == &"francotirador" else (Escuadra.NOMBRE[id] as String).to_upper()


## A la derecha: quién es, su confianza y lo que te da.
func _detalle_de(det: Rect2) -> void:
	panel(det, 1.0)
	var quien := quien_es(contacto)
	var x := det.position.x + 26
	var y := det.position.y + 42
	var w := det.size.x - 52
	_texto_max_izq(quien.nombre, Vector2(x, y), 35, LETRA, w - 70)
	boton(&"contacto_favorito", Rect2(det.end.x - 76, det.position.y + 14, 62, 60))
	Iconos.estrella(self, Vector2(det.end.x - 45, det.position.y + 44), 17, DORADO if contacto in _c.favoritos else HUESO, contacto in _c.favoritos)
	_texto_max_izq(quien.rol, Vector2(x, y + 38), 24, APAGADO, w - 70)
	y += 84
	_texto_en("Confianza", Vector2(x, y), 23, APAGADO)
	for k in 5:
		draw_rect(Rect2(x + 130 + k * 40, y - 6, 33, 12), AMBAR if k < _c.confianza.get(contacto, 0) else Color(1, 1, 1, 0.12))
	y += 48
	var p: Array = PERSONAJES[contacto]
	var de_base: bool = not contacto in FIJOS
	if de_base and seccion == &"contactos":
		# En la base sigue con lo suyo; abajo, si juegas con él o lo llevas
		var ofrece := _ofrece(contacto)
		y = parrafo(ofrece[0], Vector2(x, y), w, 24, LETRA) + 14
		for b: Array in ofrece[1]:
			boton(b[0], Rect2(x, y, w, 66), b[1], b[2], 25)
			y += 76
		y += 12
	_texto_en("Si juegas con %s" % _el(), Vector2(x, y), 24, NARANJA)
	y += 36
	for texto: String in p.slice(1, 3):
		draw_circle(Vector2(x + 5, y), 4, NARANJA)
		y = parrafo(texto, Vector2(x + 20, y), w - 24, 23, LETRA) + 6
	y += 10
	_texto_en("Si va contigo", Vector2(x, y), 24, VERDE)
	y += 36
	draw_circle(Vector2(x + 5, y), 4, VERDE)
	y = parrafo(p[3], Vector2(x + 20, y), w - 24, 23, LETRA) + 14
	var abajo := det.end.y - 90.0
	if y < abajo - 100:
		_texto_max_izq("Puedes usar cualquier arma y hacer de todo con cualquiera.", Vector2(x, y + 4), 21, APAGADO, w)
	var suyo: bool = contacto == _c.personaje
	var va: bool = contacto in _c.grupo() and not suyo
	if suyo:
		boton(StringName("elige_" + contacto), Rect2(x, abajo, w, 70), "JUEGAS CON %s" % ("ESTA" if _el() == "ella" else "ESTE"), true, 27)
		return
	boton(StringName("elige_" + contacto), Rect2(x, abajo, w * 0.5 - 6, 70), "JUGAR", false, 26)
	boton(StringName("va_" + contacto), Rect2(x + w * 0.5 + 6, abajo, w * 0.5 - 6, 70), "VA CONTIGO" if va else "LLEVAR", va, 26)


func _el() -> String:
	return "ella" if contacto == &"intendente" else "él"


## La llena pantalla_base, que sabe qué ofrece cada contacto.
func _ofrece(_quien: StringName) -> Array:
	return ["", []]


## Cuántos caben en el encargo elegido: tres, y en Protector todos.
func caben() -> int:
	return Escuadra.ROLES.size() - 1 if _c.van_todos() else VAN


## Quien va contigo, o no.
func alternar_va(id: StringName) -> void:
	if id == _c.personaje:
		return
	if _c.van_todos():
		if _c.escuadra.is_empty():
			# Ibas solo: entra él, y los demás cuando los marques
			_c.escuadra.append(id)
			_c.se_quedan.assign(Escuadra.ROLES.filter(func(r: StringName) -> bool: return r != id))
		elif id in _c.se_quedan:
			_c.se_quedan.erase(id)
		else:
			_c.se_quedan.append(id)
		_c.guardar()
		return
	if id in _c.escuadra:
		_c.escuadra.erase(id)
	elif _c.escuadra.size() >= VAN:
		# Ya van tres: pregunta por quién lo cambias
		_entra = id
		modal = &"cambio"
		return
	else:
		_c.escuadra.append(id)
	_c.guardar()


var _entra := &""                      ## quien quiere entrar cuando la escuadra está completa

func _pantalla_cambio(marco: Rect2) -> void:
	var quien := quien_es(_entra)
	_texto_max_izq("Caben %d. ¿Por quién cambias a %s?" % [VAN, quien.nombre], marco.position + Vector2(36, 122), 28, LETRA, marco.size.x - 72)
	var w := (marco.size.x - 72 - 32) / 3.0
	var y := marco.position.y + 156
	var alto := marco.end.y - 116 - y - 14
	for i in _c.escuadra.size():
		var id: StringName = _c.escuadra[i]
		var caja := Rect2(marco.position.x + 36 + i * (w + 16), y, w, alto)
		var boton_c := StringName("cambia_" + id)
		_botones[boton_c] = caja
		_tarjeta_de(quien_es(id), caja, 0.0)
		draw_style_box(_borde(Color(0, 0, 0, 0), NARANJA if _bajo == boton_c else LINEA, 2, 6), caja)
		var lado := minf(w - 8, alto - 96)
		if retratos.fotos.has(id):
			draw_texture_rect(retratos.fotos[id], Rect2(caja.get_center().x - lado * 0.5, caja.end.y - 92 - lado, lado, lado), false)
		draw_rect(Rect2(caja.position.x + 2, caja.end.y - 92, w - 4, 90), Color(0.045, 0.054, 0.062, 0.93))
		_texto_max(quien_es(id).nombre, Vector2(caja.get_center().x, caja.end.y - 64), 25, LETRA, w - 20)
		_texto_max("Se queda en la base", Vector2(caja.get_center().x, caja.end.y - 30), 21, NARANJA, w - 20)
	boton(&"cerrar_modal", Rect2(marco.get_center().x - 180, marco.end.y - 104, 360, 78), "DEJARLO COMO ESTÁ", false, 26)


## El que entra toma el lugar del que sale.
func _cambiar_por(sale: StringName) -> void:
	modal = &""
	var i: int = _c.escuadra.find(sale)
	if i < 0 or _entra == &"" or _entra == _c.personaje or _entra in _c.escuadra:
		return
	_c.escuadra[i] = _entra
	_c.guardar()
	avisar("%s va contigo. %s se queda en la base" % [quien_es(_entra).nombre, quien_es(sale).nombre], VERDE)


## Lobo solitario: te quedas sin escuadra. Al quitarlo vuelven los que iban.
func alternar_lobo() -> void:
	if _c.grupo().is_empty():
		_c.se_quedan.clear()
		for id: StringName in _c.escuadra_antes:
			if id != _c.personaje and _c.escuadra.size() < VAN and not id in _c.escuadra:
				_c.escuadra.append(id)
		if _c.escuadra.is_empty():
			for id: StringName in FIJOS:
				if id != _c.personaje and id != &"mecanico" and _c.escuadra.size() < VAN:
					_c.escuadra.append(id)
		avisar("Van todos contigo" if _c.van_todos() else "Tu escuadra va contigo", VERDE)
	else:
		_c.escuadra_antes = _c.escuadra.duplicate()
		_c.escuadra.clear()
		avisar("Lobo solitario: vas sin nadie", NARANJA)
	_c.guardar()


# --- El cuaderno ------------------------------------------------------------------------------------------

const PESTANAS_CUADERNO: Array = [[&"bajas", "Bajas confirmadas"], [&"especiales", "Operaciones especiales"], [&"mercenario", "Mercenario"], [&"datos", "Datos generales"]]
const PAPEL := Color("d9cfb4")
const TINTA_AZUL := Color("26324a")

func _hoja_de_papel(caja: Rect2, renglon: float) -> void:
	draw_style_box(_caja_estilo(Color("4b3a28"), 10), caja.grow(10))
	draw_style_box(_caja_estilo(PAPEL, 4), caja)
	var y := caja.position.y + renglon
	while y < caja.end.y - 6:
		draw_line(Vector2(caja.position.x + 8, y), Vector2(caja.end.x - 8, y), Color("9fb0bf", 0.45), 1)
		y += renglon
	draw_line(Vector2(caja.position.x + 92, caja.position.y), Vector2(caja.position.x + 92, caja.end.y), Color("b5564a", 0.55), 2)
	for k in int(caja.size.y / 74.0):
		draw_circle(Vector2(caja.position.x + 30, caja.position.y + 46 + k * 74), 8, Color("2a221a"))


func _cuaderno() -> void:
	velo(0.86)
	var m := _margen.x
	var hoja := Rect2(m + 10, 116, size.x - m * 2 - 20, size.y - 116 - 40)
	var alto := 54.0
	_hoja_de_papel(hoja, alto)
	var x := hoja.position.x + 116
	var der := hoja.end.x - 34
	var filas: Array = []
	var titulos: Array = []
	var ancho := der - x
	match sub:
		&"especiales", &"mercenario":
			titulos = [["Fecha", 0.0], ["Operación", 0.17], ["Mapa", 0.44], ["Bajas", 0.60], ["Resultado", 0.69], ["Pago", 1.0]]
			for o: Dictionary in Cuaderno.operaciones(_c, sub == &"mercenario"):
				filas.append([Cuaderno.fecha(o.t), o.nombre, Cuaderno.LUGAR[o.mapa], str(o.bajas), o.como, "+%s" % dolares(o.pago) if o.pago > 0 else "—"])
		&"datos":
			for d: Array in Cuaderno.datos(_c):
				filas.append([d[0], d[1]])
			titulos = [["Desde el primer día", 0.0]]
		_:
			titulos = [["Fecha", 0.0], ["Distancia", 0.20], ["Arma", 0.36], ["Dónde le diste", 0.62], ["Mapa", 0.82]]
			for b: Array in Cuaderno.bajas(_c):
				filas.append([Cuaderno.fecha(b[0]), "cuchillo" if b[1] < 0 else "%s m" % miles(b[1]), Cuaderno.arma(b[2]), Cuaderno.DONDE[b[4]], Cuaderno.LUGAR[b[3]]])
	for t: Array in titulos:
		var p := Vector2(x + ancho * (t[1] as float), hoja.position.y + alto * 0.55)
		if t[1] == 1.0:
			_texto_der(t[0], Vector2(der, p.y), 25, Color("8a3b2e"))
		else:
			_texto_en(t[0], p, 25, Color("8a3b2e"))
	var dentro := Rect2(hoja.position.x, hoja.position.y + alto, hoja.size.x - 8, hoja.size.y - alto - 6)
	var sube := lista(StringName("cuaderno_" + sub), dentro, filas.size() * alto + 20)
	for i in filas.size():
		var y := dentro.position.y + (i + 0.55) * alto - sube
		if y < dentro.position.y + 16 or y > dentro.end.y - 12:
			continue
		var f: Array = filas[i]
		for k in f.size():
			if sub == &"datos":
				if k == 0:
					_texto_max_izq(f[0], Vector2(x, y), 27, TINTA_AZUL, ancho * 0.6)
				else:
					_texto_der(f[1], Vector2(x + ancho * 0.74, y), 28, Color("20242c"))
			elif titulos[k][1] == 1.0:
				_texto_der(f[k], Vector2(der, y), 26, Color("2f6b35"))
			else:
				var hasta: float = titulos[k + 1][1] if k + 1 < titulos.size() else 1.0
				_texto_max_izq(f[k], Vector2(x + ancho * (titulos[k][1] as float), y), 25, TINTA_AZUL, ancho * (minf(hasta, 0.93 if hasta == 1.0 and titulos.size() == 6 else 1.0) - (titulos[k][1] as float)) - 14)
	if filas.is_empty():
		_texto({&"bajas": "Aquí se anota cada baja: fecha, distancia, arma y mapa.", &"especiales": "Aquí quedan las operaciones que hagas.", &"mercenario": "Aquí quedan los encargos que te pagaron."}.get(sub, ""), dentro.get_center(), 28, Color(TINTA_AZUL, 0.75))
	cabecera("CUADERNO", PESTANAS_CUADERNO, sub)
