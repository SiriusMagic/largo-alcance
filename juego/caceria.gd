class_name Caceria
extends Encargo
## Buscar a un jefe con 200 hombres. Te dejan a 2 km y se tira desde 1 km. En el camino te encuentran unos pastores: tú decides
## qué haces, y según eso los hombres del jefe se enteran antes o después. El niño avisa siempre que puede y nunca es un blanco.

enum Paso { LEJOS, VIENEN, HABLAN, DECIDIDO }
const CAMPAMENTO := Vector2(50, -1440)
const SALE := 1560.0                      ## metros al jefe desde los que aparecen los pastores
const AVISA := {&"soltar": 200.0, &"atar": 900.0, &"abatir": 95.0}
const TARDA_ATAR := 12.0

var paso := Paso.LEJOS
var decision := &""
var pastor: Civil
var nino: Civil
var _cabras: Array[Dictionary] = []
var _rebano := MultiMeshInstance3D.new()
var _alarma := -1.0                       ## segundos hasta que avisan
var _atando := 0.0
var _telon: ColorRect
var _nada := 0.0
var _huyo := false                        ## el jefe ya cambió de sitio


func _init() -> void:
	total = 200


func desplegar(p: Patrullas) -> void:
	var c := CAMPAMENTO
	var rutas: Array[PackedVector2Array] = [PackedVector2Array([c, c + Vector2(5.0, 1.5), c + Vector2(1.0, 5.0), c + Vector2(-4.0, 2.0)])]
	for r: Array in [[13.0, 4], [38.0, 5], [74.0, 5]]:
		for k: int in r[1]:
			var vuelta := PackedVector2Array()
			for q in 6:
				var a := TAU * (q / 6.0 + float(k) / (r[1] as int)) * (1.0 if k % 2 == 0 else -1.0)
				vuelta.append(c + Vector2(cos(a), sin(a)) * (r[0] as float))
			rutas.append(vuelta)
	for k in 5:
		rutas.append(Patrullas._tramo_del_camino(-1050.0 - k * 60.0, -760.0 - k * 60.0, -11.0 + k * 5.0))
	for i in rutas.size():
		var g := p._nuevo(rutas[i], 31 + i)
		g.es_jefe = i == 0
		g.rol = &"lider" if i in [0, 1] else (&"tirador" if i % 6 == 5 else &"fusilero")
		g.placa = i % 7 == 2
		if i == 0:
			p.jefe = g
		p.add_child(g)
	salieron = rutas.size()


func avance() -> Array:
	var jefe := juego.patrullas.jefe
	return [0 if jefe == null or jefe.en_pie else 1, 1, "objetivo abatido"]


func parte_del_pago() -> float:
	return 0.5 if decision == &"abatir" else 1.0


func guia() -> String:
	if paso == Paso.VIENEN:
		return "Unos pastores vienen hacia ti"
	if _atando > 0.0:
		return "Atándolos: %d s" % ceili(_atando)
	var d := juego.falta_al_objetivo()
	var jefe := juego.patrullas.jefe
	if avance()[0] == 1:
		return ""
	if en_marcha:
		return "Oleada %d de %d • quedan %d • el jefe está a %s m" % [maxi(1, oleada), oleadas(), faltan() + vivos(), Hud.miles(roundi(jefe.global_position.distance_to(juego.jugador.global_position)))]
	if d > 1150.0:
		return "Acércate a 1 km del jefe: faltan %s m" % Hud.miles(roundi(d - 1000.0))
	return "El jefe lleva turbante blanco: está a %s m, junto a la fogata" % Hud.miles(roundi(d))


func por_donde() -> Vector3:
	var de := juego.patrullas
	var va := CAMPAMENTO - Vector2(juego.jugador.global_position.x, juego.jugador.global_position.z)
	de._frente = atan2(-va.x, -va.y)
	return _donde + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)) if _donde != Vector3.INF else de._por_donde_vienen()


func avanzar(delta: float) -> void:
	match paso:
		Paso.LEJOS:
			if en_marcha or juego.descubierto:
				paso = Paso.DECIDIDO            # ya hay guerra: los pastores no se acercan
			elif juego.falta_al_objetivo() < SALE and not juego.jugador.con_lente():
				_aparecer()
		Paso.VIENEN: _acercarse(delta)
		Paso.DECIDIDO: _despues(delta)
	if _rebano.multimesh != null:
		_pastorear(delta)
	if _alarma > 0.0 and not en_marcha:
		_alarma -= delta
		if _alarma <= 0.0:
			_dar_la_alarma({&"soltar": "El niño avisó: vienen por ti", &"atar": "Encontraron a los pastores atados: vienen por ti", &"abatir": "El niño avisó: vienen por ti"}[decision])
	var jefe := juego.patrullas.jefe
	if not en_marcha and ((jefe != null and not jefe.en_pie) or juego.descubierto):
		_dar_la_alarma("Cayó el jefe: todos vienen por ti" if not jefe.en_pie else "Te descubrieron: salen a buscarte")


func _dar_la_alarma(texto: String) -> void:
	_alarma = -1.0
	juego.hud.avisar(texto, Hud.LED, 5.0)
	juego.descubierto = true
	empezar(4.0)
	oleada = 1
	juego.sonar(&"alerta", -8.0)
	var jefe := juego.patrullas.jefe
	for g in juego.patrullas.guardias:
		if not g.en_pie or g.es_jefe or g.a_bordo != null:
			continue
		if jefe != null and jefe.en_pie and g.global_position.distance_to(jefe.global_position) < 22.0:
			continue                       # la escolta se queda con él
		g.oleada = true
		g.acudir(juego.jugador.global_position)
	if jefe != null and jefe.en_pie and not _huyo:
		# Se esconde detrás del campamento, con su escolta
		_huyo = true
		var ruta := PackedVector2Array()
		for q in 4:
			ruta.append(CAMPAMENTO + Vector2(-46.0, -58.0) + Vector2.from_angle(TAU * q / 4.0) * 7.0)
		jefe.ruta = ruta
		jefe._tramo = 0
		jefe._espera = 0.0


# --- Los pastores -------------------------------------------------------------------

func _aparecer() -> void:
	var yo := juego.jugador.global_position
	var frente := juego.jugador.direccion()
	var base := atan2(-frente.x, -frente.z)
	var sitio := Vector3.INF
	for k in 20:
		var a := base + (0.75 + 0.05 * k) * (1.0 if k % 2 == 0 else -1.0)
		var p := yo + Vector3(-sin(a), 0, -cos(a)) * 72.0
		p.y = juego.mundo.altura(p.x, p.z)
		if juego.patrullas._cabe(PackedVector2Array([Vector2(p.x, p.z)])) and not juego.mundo._hay_casa(p.x, p.z, 4.0):
			sitio = p
			break
	if sitio == Vector3.INF:
		return
	paso = Paso.VIENEN
	pastor = _civil(sitio, 0, false)
	nino = _civil(sitio + Vector3(1.6, 0, 1.2), 1, true)
	_hacer_rebano(sitio)
	juego.sonar(&"balido", -14.0)
	var o: StringName = juego.escuadra._quien_habla() if is_instance_valid(juego.escuadra) else &""
	if o != &"":
		juego.escuadra.decir(o, "Civiles: un pastor y un niño, con sus cabras. Vienen hacia aquí")
	else:
		juego.hud.avisar("Civiles: un pastor y un niño vienen hacia ti", Hud.AMBAR, 5.0)


func _civil(p: Vector3, variante: int, chico: bool) -> Civil:
	var c := Civil.new()
	c.mundo = juego.mundo
	c.variante = variante
	c.nino = chico
	c.position = Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)
	add_child(c)
	return c


func _acercarse(delta: float) -> void:
	var yo := juego.jugador.global_position
	pastor.a_donde = yo
	nino.a_donde = pastor.global_position + pastor.global_basis.x * 1.7 + pastor.global_basis.z * 0.6
	nino.rapidez = 1.9 if nino.global_position.distance_to(nino.a_donde) > 3.0 else 1.25
	pastor.rapidez = 1.5 if pastor.global_position.distance_to(yo) > 30.0 else 1.2
	pastor.avanzar(delta)
	nino.avanzar(delta)
	if en_marcha or juego.descubierto:
		_se_van(5.0)
		paso = Paso.DECIDIDO
		return
	if pastor.global_position.distance_to(yo) < 4.8 and not juego.en_escena() and juego.hud.hoja == &"" and not juego.pantalla_mochila.visible:
		paso = Paso.HABLAN
		for c: Civil in [pastor, nino]:
			c.a_donde = Vector3.INF
			c.mira = yo
			c.figura.manos_arriba = true
			c.look_at(Vector3(yo.x, c.global_position.y, yo.z))
		for k in 30:
			pastor._mostrar(0.0, 0.05)
			nino._mostrar(0.0, 0.05)
		# Que se los vea al decidir: tu gente no se pone delante
		if is_instance_valid(juego.escuadra):
			juego.escuadra.visible = false
		pastor.look_at(Vector3(yo.x, pastor.global_position.y, yo.z))
		var al_lado := pastor.global_position + pastor.global_basis.x * -1.25 - pastor.global_basis.z * 0.4
		nino.global_position = Vector3(al_lado.x, juego.mundo.altura(al_lado.x, al_lado.z), al_lado.z)
		nino.look_at(Vector3(yo.x, nino.global_position.y, yo.z))
		if juego.jugador.con_lente():
			juego._cambiar_vista(Jugador.Vista.VALLE)
		var va := pastor.global_position + Vector3(0, 1.0, 0) - juego.jugador.ojos()
		juego.jugador.guinada = atan2(-va.x, -va.z)
		juego.jugador.cabeceo = atan2(va.y, Vector2(va.x, va.z).length())
		juego.jugador.mover(Vector2.ZERO, 0.001)
		hoja_texto = ["TE ENCONTRARON", "Un pastor y un niño. No están armados.", [
			[&"soltar", "DEJARLOS IR", "El niño avisa: salen a buscarte en unos 3 minutos"],
			[&"atar", "ATARLOS", "Tardas 12 s. Los encuentran en unos 15 minutos"],
			[&"abatir", "ABATIR AL PASTOR", "El niño escapa y avisa enseguida. Cobras la mitad"]]]
		juego._abrir(&"pastores")


func responder(cual: StringName) -> void:
	decision = cual
	paso = Paso.DECIDIDO
	juego._abrir(&"")
	if is_instance_valid(juego.escuadra):
		juego.escuadra.visible = true
	match cual:
		&"soltar":
			_alarma = AVISA[cual]
			_se_van(3.2)
			juego.hud.avisar("Los dejaste ir. Muévete: van a avisar", Hud.AMBAR, 5.0)
		&"atar":
			_atando = TARDA_ATAR
		&"abatir":
			_a_oscuras()


func _se_van(rapidez: float) -> void:
	for c: Civil in [pastor, nino]:
		if not is_instance_valid(c) or not c.visible:
			continue
		c.figura.manos_arriba = false
		c.mira = Vector3.INF
		c.rapidez = rapidez * (1.25 if c.nino else 1.0)
		c.a_donde = Vector3(CAMPAMENTO.x, 0, CAMPAMENTO.y)


## No se ve: la pantalla se apaga un momento. Cuando vuelve, el pastor ya no está y el niño corre.
func _a_oscuras() -> void:
	_telon = ColorRect.new()
	_telon.color = Color(0, 0, 0, 0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_STOP
	juego.get_node(^"Pantalla").add_child(_telon)
	var t := _telon.create_tween()
	t.tween_property(_telon, "color:a", 1.0, 0.35)
	t.tween_callback(func() -> void: juego.sonar(&"tiro_sil", -6.0, 0.9))
	t.tween_interval(1.5)
	t.tween_callback(func() -> void:
		pastor.visible = false
		_alarma = AVISA[&"abatir"]
		nino.position += (nino.global_position - juego.jugador.global_position).normalized() * 14.0
		_se_van(4.4)
		juego.hud.avisar("El niño escapó: va a avisar", Hud.LED, 5.0))
	t.tween_property(_telon, "color:a", 0.0, 0.9)
	t.tween_callback(_telon.queue_free)


func _despues(delta: float) -> void:
	if _atando > 0.0:
		var cerca := pastor.global_position.distance_to(juego.jugador.global_position) < 11.0
		if cerca:
			_atando -= delta
			if _atando <= 0.0:
				_alarma = AVISA[&"atar"]
				for c: Civil in [pastor, nino]:
					c.figura.manos_arriba = false
					c.figura.sentado = true
				juego.hud.avisar("Atados y a salvo. Tienes unos 9 minutos", Colores.VERDE, 5.0)
		else:
			juego.hud.avisar("Vuelve con los pastores para terminar de atarlos", Hud.AMBAR, 1.0)
	for c: Civil in [pastor, nino]:
		if not is_instance_valid(c) or not c.visible:
			continue
		if c.global_position.distance_to(juego.jugador.global_position) > 320.0:
			c.visible = false
			continue
		c.avanzar(delta)


# --- Las cabras ---------------------------------------------------------------------

func _hacer_rebano(p: Vector3) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = Bicho.malla(&"cabra")
	multi.instance_count = 8
	_rebano.multimesh = multi
	_rebano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://juego/bicho.gdshader")
	_rebano.material_override = m
	add_child(_rebano)
	var tonos: Array = Bicho.ESPECIES[&"cabra"].tonos
	for i in 8:
		multi.set_instance_color(i, tonos[i % tonos.size()])
		var lado := Vector3(randfn(0.0, 4.0), 0, randfn(0.0, 4.0))
		_cabras.append({"p": p + lado, "giro": randf() * TAU, "sitio": Vector3(randf_range(-7, 7), 0, randf_range(2, 10)), "fase": randf() * TAU, "va": 0.0, "tam": randf_range(0.8, 1.05), "semilla": randf()})


## Siguen al pastor, o al niño si el pastor ya no está.
func _pastorear(delta: float) -> void:
	var guia_: Civil = pastor if is_instance_valid(pastor) and pastor.visible else nino
	if not is_instance_valid(guia_) or not guia_.visible:
		_rebano.visible = false
		return
	var caja := AABB(guia_.global_position, Vector3.ZERO)
	for i in _cabras.size():
		var b := _cabras[i]
		var sitio: Vector3 = guia_.global_position + guia_.global_basis * (b.sitio as Vector3)
		var falta := Vector2(sitio.x - b.p.x, sitio.z - b.p.z)
		var quiere := clampf((falta.length() - 1.2) * 0.8, 0.0, 5.0)
		b.va = move_toward(b.va, quiere, delta * 4.0)
		if b.va > 0.05:
			b.giro = lerp_angle(b.giro, atan2(-falta.x, -falta.y), 1.0 - exp(-3.0 * delta))
			b.p += Vector3(-sin(b.giro), 0, -cos(b.giro)) * (b.va as float) * delta
			b.fase = fposmod(b.fase + (b.va as float) * delta * 5.4 * (1.0 if b.va < 2.5 else 0.42), TAU)
		b.p.y = juego.mundo.altura(b.p.x, b.p.z)
		_rebano.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, b.giro).scaled(Vector3.ONE * (b.tam as float)), b.p))
		_rebano.multimesh.set_instance_custom_data(i, Color(b.fase, clampf(b.va, 0.0, 1.0) * 0.55, 1.0 if b.va < 0.1 else 0.0, b.semilla))
		caja = caja.expand(b.p)
	_rebano.custom_aabb = caja.grow(2.0)
	_nada += delta
	if _nada > 9.0:
		_nada = randf_range(0.0, 5.0)
		juego.sonar(&"balido", -14.0 - guia_.global_position.distance_to(juego.jugador.global_position) / 9.0, randf_range(0.9, 1.1))
