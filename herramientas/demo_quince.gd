extends "res://herramientas/demo_tienda.gd"
## Capturas de la 0.15.0: la vista por la mira, el lente sucio, el cargador en el suelo y la armería con sus piezas:
##   godot --path . --fixed-fps 10 -s herramientas/demo_quince.gd -- capturas [mira | clima | suelo | noche | selva | base]


## Son capturas, no video: con diez cuadros por segundo alcanza y tarda un tercio.
func esperar(segundos: float) -> void:
	for i in ceili(segundos * 10.0):
		await process_frame


func salir_a(op: StringName, minutos: int, llueve := false) -> Campana:
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	seed(4)
	Ajustes.leer()
	Ajustes.botones = {}
	var c := Campana.new()
	c.lluvia = llueve
	c.presupuesto = Campana.DINERO_DE_PRUEBA
	c.operacion = op
	c.minutos = minutos
	Principal.campana = c
	Principal.en_base = false
	Principal.con_guardias = Operaciones.LISTA[op].guardias
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	await process_frame
	await process_frame
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(juego.escuadra):
		juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
	return c


## Un sitio desde donde se vea a un guardia sin nada delante.
func frente_a_uno(metros: float) -> Guardia:
	var g: Guardia = juego.patrullas.guardias.filter(func(x: Guardia) -> bool: return x.en_pie)[0]
	var de := g.global_position
	for k in 24:
		var lado := Vector2.from_angle(TAU * k / 24.0) * metros
		poner(Vector2(de.x, de.z) + lado, Vector2(de.x, de.z))
		await esperar(0.3)
		if g.hay_linea(juego.jugador.ojos()):
			break
	return g


func correr() -> void:
	var que := OS.get_cmdline_user_args()
	if "mira" in que:
		await _mira()
	if "clima" in que:
		await _clima()
	if "suelo" in que:
		await _suelo()
	if "noche" in que:
		await _noche()
	if "selva" in que:
		await _selva()
	if "base" in que:
		await _base()
	quit()


func _mira() -> void:
	var c: Campana = await salir_a(&"despejar", 11 * 60)
	juego.poner_lluvia(Clima.Lluvia.NADA)
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	juego.poner_hora(c.hora())
	var g: Guardia = await frente_a_uno(130.0)
	juego._al_tocar(&"mira")
	await esperar(0.8)
	juego.jugador.mirar_a(g.centro())
	await esperar(1.6)
	await foto("quince-1-mira")
	# Aguantar el aire acerca el lente
	var p := (juego.hud._botones[&"aire"] as Rect2).get_center()
	dedo(0, p, true)
	juego.jugador.aumento = 1
	await esperar(1.2)
	juego.jugador.mirar_a(g.centro())
	await esperar(0.6)
	await foto("quince-2-aire")
	dedo(0, p, false)
	# La sombra se corre al girar
	juego.jugador.aumento = 2
	await esperar(0.8)
	for i in 4:
		juego.jugador.guinada += 0.0048
		juego.jugador.cabeceo += 0.0018
		await process_frame
	await foto("quince-3-sombra")


func _clima() -> void:
	var c: Campana = await salir_a(&"despejar", 11 * 60)
	var g: Guardia = await frente_a_uno(130.0)
	juego._al_tocar(&"mira")
	await esperar(0.8)
	juego.jugador.aumento = 0
	juego.jugador.mirar_a(g.centro())
	juego.poner_lluvia(Clima.Lluvia.LIGERA)
	juego.clima.mezcla = 1.0
	juego.poner_hora(c.hora())
	juego.vista_mira.gotas = 0.75
	juego.vista_mira.vaho = 0.45
	await esperar(0.8)
	await foto("quince-4-lente-mojado")
	juego._al_tocar(&"limpiar_lente")
	await esperar(0.75)
	await foto("quince-5-limpiando")
	await esperar(1.0)
	juego.poner_lluvia(Clima.Lluvia.NADA)
	juego.clima.poner(Clima.Cielo.ARENA)
	juego.clima.mezcla = 1.0
	juego.poner_hora(c.hora())
	juego.vista_mira.polvo = 0.7
	juego.polvo_cerrojo = 0.6
	await esperar(0.8)
	await foto("quince-6-arena")


func _suelo() -> void:
	var c: Campana = await salir_a(&"despejar", 11 * 60)
	juego.poner_lluvia(Clima.Lluvia.NADA)
	# Cargador en el suelo
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	juego.poner_hora(c.hora())
	juego.polvo_cerrojo = 0.0
	juego.recarga = 0.0
	juego.disparar()
	await esperar(2.2)
	juego.empezar_a_recargar()
	await esperar(0.2)
	juego.empezar_a_recargar()
	await esperar(3.0)
	var caido: Vector3 = juego.inventario.bultos[-1].lugar
	juego.jugador.position += (juego.jugador.position - caido).slide(Vector3.UP).normalized() * 1.1 + Vector3(0, 0.1, 0)
	await esperar(0.3)
	juego.jugador.postura = Jugador.Postura.AGACHADO
	await esperar(0.6)
	juego.jugador.mirar_a(caido)
	await esperar(0.4)
	await foto("quince-7-cargador")


func _noche() -> void:
	var c: Campana = await salir_a(&"despejar", 22 * 60)
	var g: Guardia = await frente_a_uno(110.0)
	juego._al_tocar(&"mira")
	await esperar(0.8)
	juego.jugador.mirar_a(g.centro())
	juego._al_tocar(&"gafas")
	await esperar(1.6)
	await foto("quince-8-noche-casco")
	c.inventario.clip.guardar(Objeto.nuevo(&"clip_blanco"))
	juego._al_tocar(&"gafas")
	await esperar(0.2)
	juego._al_tocar(&"gafas")
	await esperar(1.6)
	await foto("quince-9-noche-visor")


func _selva() -> void:
	var c: Campana = await salir_a(&"selva_rio", 12 * 60)
	c.inventario.puesto.mira = &"mira_636"
	var g: Guardia = await frente_a_uno(45.0)
	Ajustes.graficos = 0
	juego._al_tocar(&"mira")
	await esperar(0.8)
	juego.jugador.mirar_a(g.centro())
	await esperar(1.4)
	await foto("quince-10-selva")
	Ajustes.graficos = 2


func _base() -> void:
	var c := Campana.new()
	c.lluvia = false
	c.presupuesto = 24000
	Principal.campana = c
	Principal.en_base = true
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	await esperar(0.8)
	await pulsar(&"ir_armero", 1.2)
	await foto("quince-11-armeria")
	await pulsar(&"pieza_mira", 0.6)
	await foto("quince-12-miras")
	await pulsar(&"volver", 0.4)
	b.categoria = &"precision"
	await pulsar(&"ir_suministros", 1.2)
	await foto("quince-13-rifles")
	await pulsar(&"categoria_piezas", 0.8)
	await foto("quince-14-piezas")
	await pulsar(&"categoria_municion" if b._botones.has(&"categoria_municion") else &"categoria_cargadores", 0.8)
	await foto("quince-15-balas")
	await pulsar(&"volver", 0.4)
	await pulsar(&"ir_operaciones", 1.2)
	await foto("quince-16-encargos")
