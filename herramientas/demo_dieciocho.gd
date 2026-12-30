extends "res://herramientas/demo_paisaje.gd"
## Tomas de la 0.18.0:  godot --path . --fixed-fps 15 --write-movie salida/x.avi -s herramientas/demo_dieciocho.gd -- base|ajustes|baja|selva|partida|lluvia
## Con «fotos» delante, guarda además las capturas en salida/.

var _fotos := false


func correr() -> void:
	_fotos = "fotos" in OS.get_cmdline_user_args()
	fps = 5.0 if _fotos else 15.0
	await super()


func _foto(nombre: String) -> void:
	if _fotos:
		await guardar(nombre)


func _campana(op: StringName, minutos: int, base: bool) -> void:
	var c := Campana.de_texto(FileAccess.get_file_as_string("res://pruebas/partidas/0.16.0.txt"))
	c.presupuesto = 340000
	c.operacion = op
	c.minutos = minutos
	c.lluvia = false
	var inv := c.inventario
	inv.cabeza.objetos.clear()
	inv.cabeza.objetos.append(Objeto.nuevo(&"boonie"))
	inv.nocturnas.objetos.clear()
	Principal.campana = c
	Principal.en_base = base
	Principal.con_guardias = Operaciones.LISTA[op].guardias
	paused = false
	change_scene_to_file("res://juego/principal.tscn")
	await process_frame
	await process_frame
	await escena()
	await process_frame


func toma_base() -> void:
	await _campana(&"despejar", 11 * 60 + 3, true)
	await esperar(1.2)
	await _foto("01-base-de-operaciones")
	# Girarlo con un dedo
	var parte := juego.campamento.vuelta
	for i in 45:
		juego.campamento.vuelta = parte + TAU * smoothstep(0.0, 1.0, i / 44.0)
		if i == 22:
			await _foto("02-soldado-de-espaldas")
		await process_frame
	juego.campamento.vuelta = parte
	await esperar(0.4)
	Principal.campana.minutos = 17 * 60 + 25
	await esperar(1.0)
	Principal.campana.minutos = 20 * 60
	juego.base._tocar(&"fogata")
	await esperar(2.2)
	await _foto("03-junto-a-la-fogata")


func toma_ajustes() -> void:
	await _campana(&"despejar", 11 * 60 + 3, true)
	await esperar(0.6)
	juego.base._tocar(&"ajustes")
	var p := juego.panel_ajustes
	p.tocar(&"pes_campana")
	await esperar(1.0)
	await _foto("04-ajustes-sensibilidad")
	for i in 15:
		Ajustes.sensibilidad = 65 + i
		await process_frame
	Ajustes.sensibilidad = 65
	for cual: String in ["sonido", "controles", "graficos"]:
		p.tocar(StringName("cat_" + cual))
		await esperar(1.0)
		await _foto("05-ajustes-" + cual)
	p.tocar(&"cat_cuenta")
	await esperar(1.0)
	p.tocar(&"guardar")
	await esperar(0.4)
	juego.base.ir(&"personaje")
	await esperar(1.4)
	await _foto("06-personaje")
	juego.base.ir(&"armero")
	await esperar(1.4)
	await _foto("07-armeria")


func toma_baja() -> void:
	await _campana(&"despejar", 11 * 60, false)
	juego.insercion.tiempo = 3.4
	await esperar(2.4)
	await _foto("08-helicoptero-de-dia")
	await esperar(4.0)
	Ajustes.primera = true
	await esperar(2.4)
	await _foto("09-a-2-km-de-la-aldea")
	juego.hud.moviendose = true
	juego.hud.palanca = Vector2(0, -1)
	juego._al_tocar(&"marcha")
	juego.hud.carrera = true
	await esperar(2.4)
	juego.hud.carrera = false
	juego.hud.palanca = Vector2.ZERO


func toma_selva() -> void:
	await _campana(&"selva_rio", 10 * 60, false)
	juego.insercion.tiempo = 4.2
	await esperar(1.6)
	await _foto("10-helicoptero-en-la-selva")
	await esperar(4.4)
	Ajustes.primera = true
	await esperar(1.6)
	await _foto("11-a-2-km-del-campamento")


func toma_partida() -> void:
	await _campana(&"despejar", 11 * 60, false)
	juego.insercion.tiempo = 27.0
	await process_frame
	juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	juego.jugador.global_position = juego._inicio
	juego.jugador.guinada = 0.0
	juego.escuadra.formar()
	Ajustes.primera = true
	await esperar(2.0)
	await _foto("12-primera-persona")
	juego._al_tocar(&"menu")
	await esperar(1.4)
	await _foto("13-pausa")
	juego._al_tocar(&"config")
	await esperar(1.2)
	await _foto("14-ajustes-en-la-partida")
	juego.panel_ajustes.tocar(&"cerrar")
	await esperar(0.5)
	juego._al_tocar(&"seguir")
	juego.empunar(&"larga")
	await esperar(1.4)
	await _foto("15-fusil-en-mano")
	Ajustes.primera = false
	await esperar(1.6)
	await _foto("16-tercera-persona")


func toma_lluvia() -> void:
	await _campana(&"practica", 11 * 60, false)
	juego.clima.poner(Clima.Cielo.LLUVIA)
	juego.clima.mezcla = 1.0
	juego.clima.fijo = true
	juego.poner_lluvia(Clima.Lluvia.LIGERA)
	juego.poner_hora(11.0)
	var c: Casa = juego.mundo.casas[0]
	Ajustes.primera = true
	var fuera := c.to_global(Vector3(Casa.PUERTA.x, 0.3, 6.5))
	var dentro := c.to_global(Vector3(Casa.PUERTA.x, 0.3, 0.6))
	c.mover_puerta(true, true)
	var va := dentro - fuera
	juego.jugador.guinada = atan2(-va.x, -va.z)
	for i in 60:
		juego.jugador.global_position = fuera.lerp(dentro, smoothstep(0.2, 0.8, i / 59.0))
		await process_frame
	await esperar(0.8)
	await _foto("17-lluvia-bajo-techo")
	juego.jugador.guinada += PI
	await esperar(1.6)
