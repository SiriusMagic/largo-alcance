class_name TreintaYTres
extends RefCounted
## Pruebas de la 0.33.0: el dron de reconocimiento, y cómo tiran los enemigos de lejos.

var t: Object           ## pruebas/probar.gd
var juego: Principal


func _init(de: Object) -> void:
	t = de


func _abrir(op: StringName) -> Dron:
	await Diecinueve.new(t)._abrir(op)
	juego = t.juego
	juego.clima.fijo = true
	Ajustes.primera = true
	await t.esperar(0.3)
	return juego.dron


func _dedo(abajo: bool, p: Vector2, n := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = n
	e.position = p
	e.pressed = abajo
	for quien: Node in [juego.dron._hud, juego.hud]:
		quien._input(e)


func _arrastra(p: Vector2, cuanto: Vector2, n := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = n
	e.position = p + cuanto
	e.relative = cuanto
	for quien: Node in [juego.dron._hud, juego.hud]:
		quien._input(e)


## La vuelta, el avión y en qué misiones está.
func dron_vuelo() -> void:
	var con := Operaciones.LISTA.keys().filter(func(op: StringName) -> bool: return Dron.disponible(op))
	var sin := Operaciones.LISTA.keys().filter(func(op: StringName) -> bool: return not Dron.disponible(op))
	print("        con dron: ", con, "\n        sin dron: ", sin)
	t.revisar(con.size() == 12 and &"practica" in sin and &"duelo" in sin and &"protector" in sin and &"orilla" in con, "está en %d misiones de %d" % [con.size(), Operaciones.LISTA.size()])
	var d := await _abrir(&"reconocer")
	var c := Vector3(d.centro.x, juego.mundo.altura(d.centro.x, d.centro.y), d.centro.y)
	var p := d._avion.global_position
	t.revisar(absf(p.y - c.y - 220.0) < 1.0 and absf(Vector2(p.x - c.x, p.z - c.z).length() - 180.0) < 1.0, "vuela a %.0f m de alto y %.0f m del centro" % [p.y - c.y, Vector2(p.x - c.x, p.z - c.z).length()])
	var a := d.angulo
	await t.esperar(2.0)
	t.revisar(absf(angle_difference(a, d.angulo) - 0.16) < 0.02, "gira %.2f rad en 2 s: una vuelta en %.0f s" % [angle_difference(a, d.angulo), TAU / Dron.GIRO])
	var va := d._avion.global_position - p
	t.revisar((-d._avion.global_basis.z).angle_to(va) < 0.25, "vuela hacia adelante")
	var caja := AABB()
	for m: MeshInstance3D in d._avion.find_children("*", "MeshInstance3D", true, false):
		caja = caja.merge(d._avion.global_transform.affine_inverse() * m.global_transform * m.get_aabb())
	t.revisar(caja.size.x > 18.0 and caja.size.x < 22.0 and caja.size.z > 9.0 and caja.size.z < 13.0, "mide %.1f m de ala y %.1f m de largo" % [caja.size.x, caja.size.z])
	var otra := await _abrir(&"duelo")
	t.revisar(otra == null and juego.dron == null, "en el duelo no hay dron")


## La cámara: es la misma vista, el dedo mueve el suelo, el zoom cierra el campo y solo tres botones se quedan el toque.
func dron_camara() -> void:
	var d := await _abrir(&"reconocer")
	var j := juego.jugador
	var hud := juego.hud
	await t.cuadros(2)
	t.revisar(hud._botones.has(&"dron"), "hay botón DRON")
	var cuantas := juego.find_children("*", "SubViewport", true, false).filter(func(v: SubViewport) -> bool: return v.render_target_update_mode == SubViewport.UPDATE_ALWAYS).size()
	juego._al_tocar(&"dron")
	await t.esperar(0.5)
	t.revisar(d.mirando and juego.get_viewport().get_camera_3d() == d.camara and not hud.visible and d._hud.visible, "la pantalla pasa a su cámara")
	t.revisar(juego.find_children("*", "SubViewport", true, false).filter(func(v: SubViewport) -> bool: return v.render_target_update_mode == SubViewport.UPDATE_ALWAYS).size() == cuantas, "sin segunda imagen")
	var pantalla := d._hud.size
	t.revisar(d.camara.unproject_position(d.punto()).distance_to(juego.get_viewport().get_visible_rect().size * 0.5) < 3.0, "mira justo a su punto")
	# Arrastrar
	var medio := pantalla * 0.5
	var suelo := d.punto()
	_dedo(true, medio)
	_arrastra(medio, Vector2(-120, 0))
	await t.cuadros(2)
	var movio := d.punto().distance_to(suelo)
	var queda := d.camara.unproject_position(suelo)
	t.revisar(movio > 2.5 and absf(queda.x - (juego.get_viewport().get_visible_rect().size.x * 0.5 - 120.0)) < 14.0, "el suelo sigue al dedo: %.0f m con 120 px" % movio)
	_dedo(false, medio)
	d.foco = d.centro
	d.paso = 2
	await t.cuadros(2)
	var antes := d.camara.global_position
	suelo = d.punto()
	_dedo(true, medio)
	_arrastra(medio, Vector2(-120, 0))
	await t.cuadros(1)
	t.revisar(absf(d.punto().distance_to(suelo) / movio - 0.4) < 0.08, "con 10× el mismo gesto mueve %.1f m, 4/10 de lo que movía con 4×" % d.punto().distance_to(suelo))
	t.revisar(absf(d.camara.fov - 4.5) < 0.01 and d.camara.global_position.distance_to(antes) < 3.0, "el zoom es campo (%.1f°), la cámara no se acerca" % d.camara.fov)
	for i in 60:
		d.paso = 0
		_arrastra(medio, Vector2(-300, -200))
	_dedo(false, medio)
	await t.cuadros(1)
	t.revisar(absf(d.foco.distance_to(d.centro) - 240.0) < 0.5, "no se aleja de 240 m")
	d.foco = d.centro
	# Los tres botones
	var o := d.optica
	d._hud._ubicar()
	for b: Rect2 in [d._hud._optica, d._hud._zoom]:
		_dedo(true, b.get_center())
		_arrastra(b.get_center(), Vector2(3, 2))
		_dedo(false, b.get_center())
	await t.cuadros(1)
	t.revisar(d.optica != o and d.paso == 1 and d.foco == d.centro, "ÓPTICA y ZOOM no mueven la cámara")
	var vistas := {}
	for i in 3:
		d.cambiar_optica()
		await t.cuadros(3)
		vistas[d.optica] = (d._panel.material as ShaderMaterial).get_shader_parameter("modo")
	t.revisar(vistas.size() == 3 and vistas[0] == 0 and vistas[1] == 1 and vistas[2] == 2, "óptico, gris y térmico")
	# Quieto y sin tirar
	var donde := j.global_position
	var tiros := juego.disparos
	hud.palanca = Vector2(0, -1)
	_dedo(true, Mando.caja(&"fuego", hud.size, hud._margen).get_center())
	await t.esperar(1.0)
	_dedo(false, Mando.caja(&"fuego", hud.size, hud._margen).get_center())
	t.revisar(j.global_position.distance_to(donde) < 0.3 and juego.disparos == tiros, "mientras miras no caminas ni disparas")
	hud.palanca = Vector2.ZERO
	_dedo(true, d._hud._salir.get_center())
	_dedo(false, d._hud._salir.get_center())
	await t.cuadros(3)
	t.revisar(not d.mirando and juego.get_viewport().get_camera_3d() == j._camara and hud.visible and not d._panel.visible and j.en_mano.visible, "SALIR devuelve tus ojos y tus botones")
	juego.apuntar(true)
	await t.esperar(0.8)
	juego._al_tocar(&"dron")
	await t.cuadros(3)
	t.revisar(d.mirando and not j.con_lente(), "desde la mira también entra")


## Sostener a alguien 1,5 s lo deja señalado; con un techo en medio, no.
func dron_senala() -> void:
	var d := await _abrir(&"reconocer")
	juego._al_tocar(&"dron")
	var g: Guardia = null
	for q in juego.patrullas.guardias:
		if q.en_pie and not q.marcado and Vector2(q.global_position.x, q.global_position.z).distance_to(d.centro) < 220.0 and d.a_la_vista(q.global_position + Vector3(0, 1.2, 0)):
			g = q
			break
	t.revisar(g != null, "hay alguien a la vista")
	d.paso = 1
	var seguir := func(quien: Guardia, segundos: float) -> void:
		for i in int(segundos * 60.0):
			d.foco = Vector2(quien.global_position.x, quien.global_position.z)
			await t.cuadros(1)
	await seguir.call(g, 1.0)
	t.revisar(d.en_mira == g and d.progreso > 0.5 and d.progreso < 0.85 and not g.marcado, "al segundo va por el %d %%" % roundi(d.progreso * 100))
	await seguir.call(g, 0.7)
	t.revisar(g.marcado and d.progreso >= 1.0, "a 1,5 s queda señalado")
	var a := d.datos_de(g)
	var va := g.global_position - juego.jugador.global_position
	t.revisar(absf((a[0] as int) - Vector2(va.x, va.z).length()) < 2.0 and Vector2.from_angle(deg_to_rad(a[1]) - PI * 0.5).angle_to(Vector2(va.x, va.z)) < 0.03, "desde ti: %d m, rumbo %03d" % a)
	d.foco = d.centro + Vector2(200, 0)
	await t.esperar(0.5)
	juego._al_tocar(&"dron")
	await t.cuadros(3)
	t.revisar(g.marcado and g.visto, "la marca se queda al salir, también para tu escuadra")
	# Bajo un techo no
	juego._al_tocar(&"dron")
	var casa := juego.mundo.casas[0]
	var h: Guardia = null
	for q in juego.patrullas.guardias:
		if q.en_pie and not q.marcado and q != g:
			h = q
			break
	h.process_mode = Node.PROCESS_MODE_DISABLED
	d.centro = Vector2(casa.global_position.x, casa.global_position.z)
	for i in 100:
		h.global_position = casa.global_position + Vector3(0, 0.1, 0)
		d.foco = d.centro
		await t.cuadros(1)
	t.revisar(not h.marcado and d.en_mira != h, "a través de un techo no señala")


## 90 segundos, aviso al 20 %, vuelve a 0,2 por segundo; si te dan, sueltas la cámara; y abajo te siguen viendo.
func dron_enlace() -> void:
	var d := await _abrir(&"reconocer")
	t.revisar(is_equal_approx(d.bateria, 90.0), "empieza con 90 s")
	juego._al_tocar(&"dron")
	await t.esperar(3.0)
	t.revisar(absf(d.bateria - 87.0) < 0.3, "gasta un segundo por segundo (%.1f)" % d.bateria)
	d.bateria = 1.0
	await t.esperar(1.4)
	t.revisar(not d.mirando and juego.hud.visible, "sin enlace vuelves solo")
	juego._al_tocar(&"dron")
	t.revisar(not d.mirando, "recién gastado no entra")
	var b := d.bateria
	await t.esperar(5.0)
	t.revisar(absf(d.bateria - b - 1.0) < 0.1, "recupera %.1f s en 5" % (d.bateria - b))
	d.bateria = 60.0
	juego._al_tocar(&"dron")
	await t.cuadros(3)
	var j := juego.jugador
	var g := juego.patrullas._nuevo(PackedVector2Array([Vector2(j.global_position.x, j.global_position.z - 14.0)]), 77)
	juego.patrullas.add_child(g)
	g.global_position = j.global_position + Vector3(0, 0.3, -14)
	g.rotation.y = g._rumbo(j.global_position)
	for i in 60:
		await t.esperar(0.1)
		if juego.descubierto:
			break
	t.revisar(juego.descubierto, "mientras miras te pueden descubrir")
	for i in 80:
		if not d.mirando:
			break
		juego.recibir_tiro(g, 5.0)
		await t.esperar(0.1)
	t.revisar(not d.mirando, "si te dan, sueltas la cámara")


## Funciona en los tres mapas, de noche y desde el agua.
func dron_mapas() -> void:
	for op: StringName in [&"selva_pista", &"nieve_puesto", &"infiltrar", &"orilla"]:
		var d := await _abrir(op)
		if is_instance_valid(juego.insercion):
			juego.insercion.tiempo = 99.0
		await t.esperar(1.2)
		var niebla: float = (juego.get_node(^"Ambiente") as WorldEnvironment).environment.fog_density
		juego._al_tocar(&"dron")
		await t.esperar(0.5)
		var ahora: float = (juego.get_node(^"Ambiente") as WorldEnvironment).environment.fog_density
		t.revisar(d.mirando and ahora < niebla * 0.3, "%s: entra y la niebla se abre" % op)
		d.optica = Dron.Optica.TERMICO
		await t.esperar(1.0)
		t.revisar(not juego._tibios.is_empty(), "%s: %d piezas tibias" % [op, juego._tibios.size()])
		juego._al_tocar(&"dron")
		await t.esperar(0.5)
		t.revisar(not d.mirando and absf((juego.get_node(^"Ambiente") as WorldEnvironment).environment.fog_density - niebla) < niebla * 0.02 + 0.0001 and juego._tibios.is_empty(), "%s: al salir todo vuelve" % op)


## De lejos no te siguen con el fusil: tiran a donde te vieron, abriéndose mucho.
func de_lejos() -> void:
	await _abrir(&"despejar")
	var j := juego.jugador
	juego.patrullas.retirar()
	var g := juego.patrullas._nuevo(PackedVector2Array([Vector2(j.global_position.x, j.global_position.z - 200.0)]), 78)
	juego.patrullas.add_child(g)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	var medir := func(d: float) -> float:
		var peor := 0.0
		for i in 300:
			peor = maxf(peor, absf(g.desvio(d).x))
		return peor
	j.postura = Jugador.Postura.DE_PIE
	j.luz = 1.0
	g.moviendose = false
	var lejos: float = medir.call(238.0)
	var cerca: float = medir.call(40.0)
	t.revisar(lejos > 17.0 and lejos < 23.0 and cerca < 0.9, "a 238 m se abre hasta %.0f m, y a 40 m, %.1f m" % [lejos, cerca])
	var fueron: Array = []
	g.tiro.connect(func(_g: Guardia, dano: float, hacia: Vector3) -> void: fueron.append([dano, hacia]))
	var antes := j.global_position
	g._vio.assign([antes + Vector3(6, 0, 0), antes])
	for i in 40:
		g._disparar(200.0)
	t.revisar(fueron.all(func(f: Array) -> bool: return f[0] == 0.0 and (f[1] as Vector3).distance_to(antes + Vector3(6, 1.35, 0)) < 1.2), "a 200 m, si te moviste, las 40 van a donde estabas")
	fueron.clear()
	for i in 20:
		g._disparar(100.0)
	t.revisar(fueron.all(func(f: Array) -> bool: return f[1] == Vector3.INF), "a 100 m sí te siguen")
	fueron.clear()
	g._vio.assign([antes, antes])
	g._disparar(200.0)
	t.revisar(fueron[0][1] == Vector3.INF, "a 200 m, si te quedas quieto, te apuntan a ti")
