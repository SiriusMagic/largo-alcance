class_name Orilla
extends Encargo
## La casa de la orilla: de noche, solo y por el río. Llegas nadando, buscas al del sombrero y el puro detrás del vidrio, un tiro, y te vas
## por donde viniste: tu bote espera río abajo. Si fallas, él se esconde y después sale por atrás hacia su camioneta.

static var semilla := 0                   ## para las pruebas: siempre la misma partida. En 0, al azar

const NOMBRE := "Dámaso Quillabrava"
const ASPECTO := {"piel": Color("8a654d"), "pelo": Color("6f6a62"), "corte": "", "sombra": 0.45, "barba": "bigote", "ropa": Color("d9d3c2"), "chaqueta": Color("ded8c8"), "interior": Color("7a3a30"), "pantalon": Color("cfc7b2"), "sombrero": "panama", "tono_sombrero": Color("d9cba6"), "rostro": Vector3(1.05, 0.98, 1.03)}
const COCINERO := {"piel": Color("9a7258"), "pelo": Color("231b16"), "corte": "corto", "sombra": 0.15, "ropa": Color("6f8f8a"), "pantalon": Color("3d4654")}
## Por dónde sale la camioneta. Un tramo se ve desde el río.
const RUTA: Array[Vector2] = [Vector2(-120, 997), Vector2(-114, 980), Vector2(-111, 962), Vector2(-106, 946), Vector2(-97, 931), Vector2(-82, 919), Vector2(-58, 911), Vector2(-30, 906), Vector2(0, 904), Vector2(30, 904)]
const CARRO := Vector2(-130, 1009)
const SUBE := 4.6                         ## metros desde los que se sube al bote
const FALLOS := {
	&"civil": ["Le diste a alguien que solo trabaja ahí.", "El que buscas lleva sombrero y fuma."],
	&"escapo": ["Quillabrava se fue en su camioneta.", "Dispara cuando se pare en la ventana, o dale al motor."]}

enum Linea { NADA, LIBRE, TAPADA }

var quinta: Quinta
var blanco: Huesped
var cocinero: Huesped
var gente: Array[Huesped] = []
var camioneta: Camioneta
var bote := Node3D.new()
var alarma := false
var fallo := &""
var linea := Linea.NADA                   ## lo que hay entre tu cañón y quien tienes en la cruz
var _roto := Vector3.INF
var _termina := 0.0
var _reloj_linea := 0.0
var _reloj_ver := 0.0
var _telon: ColorRect
var _se_va := -1.0
var _calor := false
var _acercate := false
var _azar := RandomNumberGenerator.new()


func solo() -> bool:
	return true


func sale_por_su_cuenta() -> bool:
	return true


func por_que_fallo() -> Array:
	return FALLOS.get(fallo, [])


func parte_del_pago() -> float:
	return 0.0 if fallo != &"" else (0.6 if juego.descubierto else 1.0)


func avance() -> Array:
	return [1 if blanco != null and not blanco.en_pie else 0, 1, "objetivo"]


func alumbra(p: Vector3) -> float:
	return quinta.alumbra(p) if quinta != null else 0.0


func donde_se_rompio() -> Vector3:
	return _roto


func con_calor() -> Array:
	return gente.filter(func(v: Huesped) -> bool: return v.visible) + ([camioneta] if is_instance_valid(camioneta) else [])


func bienvenida() -> String:
	return "La casa está río abajo, en la orilla derecha. Nada despacio"


# --- Al empezar -------------------------------------------------------------------------------------

func desplegar(p: Patrullas) -> void:
	if semilla == 0:
		_azar.randomize()
	else:
		_azar.seed = semilla
	quinta = juego.mundo.selva.quinta
	var j := juego.jugador
	var a := Selva.LLEGADA
	j.global_position = Vector3(a.x, Selva.AGUA - 1.35, a.y)
	j.velocity = Vector3.ZERO
	j.mirar_a(Vector3(Selva.rio(1130.0), Selva.AGUA + 0.6, 1130.0))
	juego._inicio = j.position
	_vidrios()
	_poblar()
	_guardias(p)
	_hacer_bote()


func _vidrios() -> void:
	for c in quinta.cristales:
		c.roto.connect(_se_rompio.bind(c))


func _poblar() -> void:
	var sitios := [Quinta.CUARTO, Quinta.VENTANA_A, Quinta.VENTANA_B, Quinta.MESA, Quinta.PUERTA_ATRAS, Quinta.PATIO]
	var fila: Array[Vector2] = []
	for s: Vector2 in sitios:
		fila.append(quinta.planta(s))
	fila.append(CARRO + Vector2(-1.8, 0.6))
	# Al río se mira hacia el oeste: 90 grados
	blanco = _huesped({"aspecto": ASPECTO}, &"buscado", 820)
	blanco.fila = fila
	blanco.hasta = 4
	blanco.se_queda = [Vector2(11, 17), Vector2(9, 14), Vector2(9, 14), Vector2(6, 9), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	blanco.mira_en = [PI, PI * 0.5 + 0.2, PI * 0.5 - 0.2, -PI * 0.5, -PI * 0.5, 0.0, 0.0]
	blanco.fuma = true
	blanco.empezar_en(3)
	cocinero = _huesped({"aspecto": COCINERO}, &"civil", 840)
	cocinero.fila = [quinta.planta(Vector2(-5.0, 1.8)), quinta.planta(Vector2(-1.9, 1.5)), quinta.planta(Vector2(1.6, 0.9)), quinta.planta(Vector2(2.2, -2.2))]
	cocinero.hasta = 4
	cocinero.se_queda = [Vector2(8, 16), Vector2(1, 3), Vector2(2, 5), Vector2(8, 15)]
	cocinero.mira_en = [PI, 0.0, PI * 0.5, -PI * 0.5]
	cocinero.empezar_en(3)
	for v in gente:
		add_child(v)
		v.armar()
		v.cambio.connect(_al_cambiar)
		v.cayo.connect(_al_caer)
	camioneta = Camioneta.new()
	camioneta.juego = juego
	camioneta.sitio = CARRO
	camioneta.ruta_libre = RUTA.duplicate()
	add_child(camioneta)
	camioneta.llego.connect(_escapo)
	camioneta.se_paro.connect(_se_quedo)


func _huesped(ficha: Dictionary, papel: StringName, n: int) -> Huesped:
	var v := Huesped.new()
	v.mundo = juego.mundo
	v.jugador = juego.jugador
	v.papel = papel
	v.ficha = ficha
	v.preparar(PackedVector2Array([Vector2.ZERO]), n)
	v._azar.seed = _azar.randi()
	v.variante = n
	v.position.y = quinta.position.y
	gente.append(v)
	return v


## Dos adentro, dos en el muelle, dos por la orilla, uno en la terraza y tres por atrás.
func _guardias(p: Patrullas) -> void:
	var e := Selva.EMBARCADERO
	var orilla := func(z: float, mas := 0.0) -> Vector2: return Vector2(Selva.rio(z) + 28.5 + mas, z)
	var rutas: Array = [
		[[quinta.planta(Vector2(6.1, 2.4)), quinta.planta(Vector2(6.1, -0.8))], false, &"fusilero"],
		[[quinta.planta(Vector2(-1.4, -2.6)), quinta.planta(Vector2(0.2, -1.6))], false, &"lider"],
		[[e + Vector2(-6.5, 0.2), e + Vector2(5.5, 0.0), e + Vector2(12, 1), e + Vector2(5.5, 0.0)], false, &"fusilero"],
		[[orilla.call(984.0), orilla.call(966.0), orilla.call(944.0), orilla.call(966.0)], true, &"fusilero"],
		[[orilla.call(1034.0), orilla.call(1018.0), orilla.call(1002.0), orilla.call(1018.0)], true, &"fusilero"],
		[[orilla.call(1064.0, 2.0), orilla.call(1082.0, 3.0), orilla.call(1050.0, 1.0)], true, &"fusilero"],
		[[quinta.planta(Vector2(-4.6, 6.3)), quinta.planta(Vector2(4.8, 6.3))], false, &"tirador"],
		[[Vector2(-126, 1022), Vector2(-124, 1000), Vector2(-134, 990)], false, &"fusilero"],
		[[Vector2(-117, 990), Vector2(-112, 966), Vector2(-107, 950), Vector2(-112, 966)], true, &"fusilero"],
		[[Vector2(-146, 948), Vector2(-150, 958), Vector2(-160, 952)], false, &"fusilero"]]
	for i in rutas.size():
		var camino := PackedVector2Array(rutas[i][0])
		var g := p._nuevo(camino, 51 + i)
		g.de_selva = true
		g.linterna = rutas[i][1]
		g.rol = rutas[i][2]
		if i in [0, 1, 6]:
			g.position.y = quinta.position.y
		elif i == 2:
			g.position.y = quinta.muelle_en
		p.add_child(g)
		if i in [0, 1, 6]:
			g.position.y = quinta.position.y
		elif i == 2:
			g.position.y = quinta.muelle_en


## Un bote de goma chico, con una luz verde muy tenue. Queda pegado a la otra orilla.
func _hacer_bote() -> void:
	var m := Molde.new()
	var goma := Colores.liso(Color("23282a"), 0.75)
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.tubo([[-1.6, 0.17, 0.17], [-1.5, 0.21, 0.21], [1.2, 0.21, 0.21], [1.5, 0.10, 0.10]], 2.0, 12), goma, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(lado * 0.62, 0.14, 0)))
	m.poner(Molde.tubo([[-0.72, 0.18, 0.18], [0.72, 0.18, 0.18]], 2.0, 12), goma, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 0.20, -1.30)))
	m.poner(Molde.bloque(Vector3(1.1, 0.05, 2.9), 8.0), Colores.liso(Color("31373a"), 0.9), Transform3D(Basis(), Vector3(0, 0.04, 0)))
	m.poner(Molde.bloque(Vector3(1.0, 0.34, 0.06), 6.0), Colores.liso(Color("5a5f62"), 0.6), Transform3D(Basis(), Vector3(0, 0.24, 1.42)))
	m.poner(Molde.bloque(Vector3(0.24, 0.42, 0.30), 4.0), Colores.liso(Color("16191a"), 0.5), Transform3D(Basis(), Vector3(0, 0.50, 1.60)))
	for lado: float in [-1.0, 1.0]:
		var remo := Molde.barra(Vector3(lado * 0.35, 0.16, -0.9), Vector3(lado * 0.30, 0.16, 0.8), 0.02, 0.02, 6)
		m.poner(remo[0], Colores.madera(), remo[1])
	m.en(bote)
	var luz := MeshInstance3D.new()
	luz.mesh = Molde.bola(0.035, 0.07, 0.035)
	luz.material_override = Quinta._brillo(Color(0.35, 1.0, 0.45))
	luz.position = Vector3(0, 0.46, -1.1)
	bote.add_child(luz)
	bote.position = Vector3(Selva.BOTE.x, Selva.AGUA, Selva.BOTE.y)
	bote.rotation.y = 0.4
	add_child(bote)


# --- Cada cuadro --------------------------------------------------------------------------------------

func avanzar(delta: float) -> void:
	if _se_va >= 0.0:
		_irse(delta)
		return
	if _termina > 0.0:
		_termina -= delta
		if _termina <= 0.0:
			juego.fallar()
		return
	for v in gente:
		v.avanzar(delta)
	bote.position.y = Selva.AGUA + 0.02 * sin(juego.clima.tiempo * 1.3)
	bote.rotation.z = 0.02 * sin(juego.clima.tiempo * 1.1)
	_reloj_ver -= delta
	if _reloj_ver <= 0.0:
		_reloj_ver = 0.2
		_detallar()
	var ve := juego.termica()
	if ve != _calor:
		_calor = ve
		for c in quinta.cristales:
			if c.entero:
				c.ver_a_traves(ve)
		blanco.con_calor(ve)
	_reloj_linea -= delta
	if _reloj_linea <= 0.0:
		_reloj_linea = 0.1
		linea = _medir_linea()
	if fallo != &"" or not blanco.en_pie:
		return
	if not alarma and juego.descubierto:
		alarmar("Te descubrieron: Quillabrava se esconde")
	if not _acercate and lejos_de(Selva.QUINTA) < 90.0:
		_acercate = true
		juego.charlie_bravo("Es la casa del vidrio. Sombrero y puro. El cocinero no tiene nada que ver")
	if blanco.hace == Vecino.Hace.CORRE:
		_a_la_camioneta()


func lejos_de(p: Vector2) -> float:
	return Vector2(juego.jugador.global_position.x, juego.jugador.global_position.z).distance_to(p)


func _detallar() -> void:
	var j := juego.jugador
	var camara := j.camara_activa()
	var campo := j.campo() if j.con_lente() else deg_to_rad(camara.fov)
	var por_metro := 1080.0 / (2.0 * tan(campo * 0.5))
	for v in gente:
		var d := camara.global_position.distance_to(v.global_position)
		var se_ve := v.afuera() and camara.is_position_in_frustum(v.global_position + Vector3.UP)
		v.detallar(1.8 * por_metro / maxf(d, 0.5), se_ve)


## Si entre tu cañón y alguien solo hay vidrio, el tiro llega. Con una pared en medio, no.
func _medir_linea() -> Linea:
	var j := juego.jugador
	if j.vista != Jugador.Vista.MIRA or juego.nado.bajo_el_agua():
		return Linea.NADA
	var ojo := j.ojos()
	var va := j.direccion()
	var espacio := juego.get_world_3d().direct_space_state
	var menos: Array[RID] = []
	for paso in 5:
		var q := PhysicsRayQueryParameters3D.create(ojo, ojo + va * 400.0, 1 | Guardia.CAPA)
		q.exclude = menos
		var toca := espacio.intersect_ray(q)
		if toca.is_empty():
			return Linea.NADA
		if toca.collider is Cristal:
			menos.append(toca.rid)
			continue
		if toca.collider.has_meta(&"guardia"):
			return Linea.LIBRE
		# Algo macizo: ¿hay alguien justo detrás?
		var detras := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(toca.position, toca.position + va * 12.0, Guardia.CAPA))
		return Linea.TAPADA if not detras.is_empty() and toca.collider is Muralla else Linea.NADA
	return Linea.NADA


# --- Los tiros ------------------------------------------------------------------------------------------

func _se_rompio(donde: Vector3, _c: Cristal) -> void:
	_roto = donde
	var metros := donde.distance_to(juego.jugador.global_position)
	get_tree().create_timer(metros / Principal.SONIDO, false).timeout.connect(func() -> void: juego.sonar(&"vidrio_roto", -5.0 - metros / 12.0))
	# Los de cerca miran el vidrio, no el río
	for g in juego.patrullas.guardias:
		if g.en_pie and g.estado in [Guardia.Estado.PATRULLA, Guardia.Estado.SOSPECHA] and g.global_position.distance_to(donde) < 45.0:
			g.sospechar_de(donde, 70.0)
	# Si el tiro no lo tumbó, no se queda a ver
	get_tree().create_timer(0.7, false).timeout.connect(func() -> void:
		if blanco.en_pie:
			alarmar("Rompiste el vidrio: Quillabrava se esconde"))


func dieron(v: Vecino, zona: StringName, dano: float, metros: int, de_precision: bool, perfora: bool) -> void:
	if fallo != &"":
		return
	if v.papel == &"civil":
		_le_diste_a_un_civil(v)
		return
	var r := v.recibir_bala(zona, dano, de_precision, perfora)
	juego.hud.dio(Hud.Dio.CAYO if r.cayo else Hud.Dio.HERIDO)
	if r.cayo:
		juego.metros_al_jefe = metros
		juego.hud.avisar("%s, abatido a %s m" % [NOMBRE, Hud.miles(metros)], Colores.VERDE, 5.0)
	else:
		juego.hud.avisar("Herido %s: sigue en pie" % Guardia.DONDE[zona], Hud.AMBAR, 3.0)
		alarmar("")


func _al_caer(g: Guardia) -> void:
	if g != blanco:
		return
	cocinero.alarmar()
	if blanco._brasa != null:
		blanco._brasa.visible = false
	var p := blanco.global_position
	for q in juego.patrullas.guardias:
		if not q.en_pie or q.global_position.distance_to(p) > 45.0 or not q.hay_linea(p + Vector3(0, 0.8, 0)):
			continue
		if juego.nado.engana():
			q.sospechar_de(juego.nado.lo_que_creen(q.global_position), 80.0)
		else:
			q.oir_tiro(juego.jugador.global_position, 30.0, 85.0)
	juego.charlie_bravo("Cayó. Tu bote está río abajo, a %d m, en la otra orilla. Sal sin ruido" % roundi(lejos_de(Selva.BOTE)))


func alarmar(texto: String) -> void:
	if alarma or fallo != &"" or not blanco.en_pie:
		return
	alarma = true
	if texto != "":
		juego.hud.avisar(texto, Hud.LED, 5.0)
	for v in gente:
		v.alarmar()


func _al_cambiar(v: Vecino) -> void:
	if v != blanco or fallo != &"" or not alarma:
		return
	if blanco.saliendo():
		juego.charlie_bravo("Sale del cuarto. Cruza el salón y se va por atrás")


## Llegó a la camioneta: sube y arranca. Si no tiene motor, sigue a pie por el camino.
func _a_la_camioneta() -> void:
	if blanco.has_meta(&"a_pie"):
		if not blanco.huye_por.is_empty():
			if blanco._ir(Vecino._a3(blanco.huye_por[0]), Vecino.CORRE_A, get_physics_process_delta_time(), 2.2):
				blanco.huye_por.remove_at(0)
		else:
			_escapo()
		return
	if camioneta.motor > 0.0:
		blanco.subir()
		camioneta.irse()
		juego.charlie_bravo("Subió a la camioneta. ¡Al motor!")
	else:
		_a_pie(CARRO)


func _a_pie(p: Vector2) -> void:
	blanco.set_meta(&"a_pie", true)
	var por: Array[Vector2] = []
	por.assign(camioneta.ruta_libre)
	blanco.bajar_a_pie(p, por)
	juego.charlie_bravo("Sigue a pie por el camino")


func _se_quedo() -> void:
	if blanco.hace == Vecino.Hace.SUBIDO:
		var c := camioneta.global_position + camioneta.global_basis.x * 1.8
		_a_pie(Vector2(c.x, c.z))


func _escapo() -> void:
	if fallo != &"" or not blanco.en_pie:
		return
	fallo = &"escapo"
	blanco.visible = false
	juego.hud.avisar("Quillabrava escapó", Hud.LED, 4.0)
	_termina = 2.6


func _le_diste_a_un_civil(v: Vecino) -> void:
	fallo = &"civil"
	v.hace = Vecino.Hace.SE_FUE
	v.visible = false
	v._cuerpo.collision_layer = 0
	juego.hud.avisar("Le diste a un civil", Hud.LED, 4.0)
	_oscurecer(0.94, 0.25)
	_termina = 1.6


func _oscurecer(cuanto: float, en: float) -> void:
	_telon = ColorRect.new()
	_telon.color = Color(0, 0, 0, 0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	juego.get_node(^"Pantalla").add_child(_telon)
	juego.get_node(^"Pantalla").move_child(_telon, juego.hud.get_index())
	_telon.create_tween().tween_property(_telon, "color:a", cuanto, en)


# --- Salir -------------------------------------------------------------------------------------------------

func puede_salir() -> bool:
	return _se_va < 0.0 and fallo == &"" and not blanco.en_pie and juego.jugador.global_position.distance_to(bote.global_position) < SUBE and not juego.nado.bajo_el_agua()


func salir() -> void:
	if not puede_salir():
		return
	_se_va = 0.0
	if juego.jugador.con_lente():
		juego._cambiar_vista(Jugador.Vista.VALLE)
	juego.sonar(&"brazada", -8.0)
	_oscurecer(1.0, 1.5)


func _irse(delta: float) -> void:
	_se_va += delta
	if _se_va > 2.0:
		_se_va = -1.0
		juego.volver_a_base(true)


func guia() -> String:
	if fallo != &"" or _se_va >= 0.0:
		return ""
	var al_bote := roundi(lejos_de(Selva.BOTE))
	if not blanco.en_pie:
		return "Cumplido: tu bote está río abajo, a %d m, en la orilla izquierda" % al_bote if al_bote > 5 else "Sube al bote"
	if alarma:
		if blanco.hace == Vecino.Hace.SUBIDO:
			return "¡Se va en la camioneta! Dale al motor"
		return "Se escondió. Saldrá por atrás, hacia la camioneta" if not blanco.saliendo() else "¡Sale! Cruza el salón hacia la puerta de atrás"
	var d := lejos_de(Selva.QUINTA)
	if d > 95.0:
		return "La casa está río abajo, a %d m" % roundi(d)
	return "Busca al del sombrero y el puro detrás del vidrio"
