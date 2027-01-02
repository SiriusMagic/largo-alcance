extends "res://herramientas/fotos_veintinueve.gd"
## Capturas de la 0.40.0: el paracaídas y el traje ardilla.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 1288x580 --fixed-fps 10 -s herramientas/fotos_cuarenta.gd -- <toma> ...


func _volar(entrada: StringName, hora := 600, primera := false, calidad := 2) -> void:
	await salir_a(&"territorio", hora)
	var c := Principal.campana
	c.inventario.salto.objetos.clear()
	c.inventario.salto.poner(Objeto.nuevo(Salto.pide(entrada)), Vector2i.ZERO)
	c.entrada = entrada
	Principal.en_base = false
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	fps = 10.0
	Ajustes.primera = primera
	Ajustes.graficos = calidad
	juego.aplicar_ajustes()
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	juego.clima.mezcla = 1.0
	juego.clima.fijo = true
	juego.poner_lluvia(Clima.Lluvia.NADA)
	juego.poner_hora(c.hora())
	await esperar(1.2)


func _mirando(cabeceo: float, lado := 0.0) -> void:
	juego.jugador.guinada = juego.salto.rumbo + lado
	juego.jugador.cabeceo = cabeceo
	juego.hud.aviso = ""


func toma_puerta() -> void:
	for primera: bool in [false, true]:
		await _volar(&"ardilla", 600, primera)
		_mirando(-0.25, 0.5 if primera else -0.55)
		await esperar(1.0)
		await guardar("40-puerta-%s" % ("1a" if primera else "3a"))


func toma_caida() -> void:
	await _volar(&"paracaidas")
	juego.salto.lanzarse()
	await esperar(5.0)
	_mirando(-0.45, 0.3)
	await esperar(0.3)
	await guardar("40-caida-3a")
	Ajustes.primera = true
	_mirando(-0.9)
	await esperar(0.3)
	await guardar("40-caida-1a")


func toma_ardilla() -> void:
	await _volar(&"ardilla")
	juego.salto.lanzarse()
	await esperar(6.0)
	_mirando(-0.35)
	await esperar(0.3)
	await guardar("40-ardilla-atras")
	_mirando(-0.25, 2.5)
	await esperar(0.3)
	await guardar("40-ardilla-frente")
	juego.hud.palanca = Vector2(1, 0)
	await esperar(1.5)
	_mirando(-0.75)
	await esperar(0.3)
	await guardar("40-ardilla-gira")
	juego.hud.palanca = Vector2.ZERO
	Ajustes.primera = true
	await esperar(1.0)
	_mirando(-0.5)
	await esperar(0.3)
	await guardar("40-ardilla-1a")


func toma_vela() -> void:
	await _volar(&"paracaidas")
	juego.salto.lanzarse()
	await esperar(4.0)
	juego.salto.abrir()
	await esperar(0.9)
	_mirando(0.0)
	await esperar(0.2)
	await guardar("40-abriendo")
	juego.jugador.global_position.y -= 330.0
	await esperar(4.0)
	_mirando(-0.10)
	await esperar(0.3)
	await guardar("40-vela-3a")
	_mirando(0.15, 2.6)
	await esperar(0.3)
	await guardar("40-vela-frente")
	Ajustes.primera = true
	_mirando(-0.45)
	await esperar(0.3)
	await guardar("40-vela-1a")
	_mirando(0.9)
	await esperar(0.3)
	await guardar("40-vela-arriba")


func toma_tierra() -> void:
	await _volar(&"paracaidas")
	juego.escuadra.process_mode = Node.PROCESS_MODE_INHERIT
	juego.salto.lanzarse()
	await esperar(1.0)
	juego.salto.abrir()
	await esperar(3.0)
	juego.jugador.global_position = Vector3(-420, juego.mundo.altura(-420, 1010) + 9.0, 1010)
	juego.hud.palanca = Vector2(0, 1)
	_mirando(-0.15)
	await esperar(1.0)
	await guardar("40-frenando")
	for i in 60:
		if not juego.salto.volando():
			break
		await esperar(0.1)
	juego.hud.palanca = Vector2.ZERO
	await esperar(1.0)
	_mirando(-0.3, PI)
	juego.jugador.guinada = juego.salto.rumbo + PI
	await esperar(1.0)
	await guardar("40-en-tierra")


func toma_noche() -> void:
	await _volar(&"ardilla", 1380)
	juego.salto.lanzarse()
	await esperar(6.0)
	juego.salto.abrir()
	juego.jugador.global_position.y -= 350.0
	await esperar(3.5)
	_mirando(-0.25)
	await esperar(0.3)
	await guardar("40-noche")


func toma_baja() -> void:
	await _volar(&"paracaidas", 600, false, 0)
	juego.salto.lanzarse()
	await esperar(4.0)
	juego.salto.abrir()
	await esperar(3.0)
	_mirando(-0.35)
	await esperar(0.3)
	await guardar("40-baja")


func toma_resumen() -> void:
	await salir_a(&"territorio", 600)
	Principal.en_base = true
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	fps = 10.0
	juego.base.ir(&"operaciones")
	juego.base.modal = &"salida"
	juego.base._tocar(&"entrar_ardilla")
	await esperar(1.5)
	await guardar("40-resumen")
	juego.base.modal = &""
	juego.base.ir(&"personaje", &"equipamiento")
	await esperar(1.5)
	await guardar("40-equipo")


func toma_tienda() -> void:
	await salir_a(&"territorio", 600)
	Principal.en_base = true
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	fps = 10.0
	juego.base.ir(&"suministros")
	juego.base.categoria = &"herramientas"
	juego.base.corrido[&"catalogo"] = 99999.0
	await esperar(2.5)
	await guardar("40-tienda")


## Lo que cuesta dibujar desde arriba en BAJA, contra estar parado en el mismo mapa: triángulos y llamadas.
func toma_medir() -> void:
	await _volar(&"ardilla", 600, false, 0)
	var ver := func(donde: String) -> void:
		await esperar(0.5)
		print("foto medir %s: %d mil triángulos, %d llamadas, %d nodos" % [donde, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	_mirando(-0.5)
	await ver.call("en la puerta")
	juego.salto.lanzarse()
	await esperar(6.0)
	_mirando(-0.5)
	await ver.call("planeando")
	juego.salto.abrir()
	await esperar(3.5)
	_mirando(-0.5)
	await ver.call("con la vela")
	juego.jugador.global_position = Vector3(150, juego.mundo.altura(150, 120) + 25.0, 120)
	await esperar(3.0)
	_mirando(-0.1)
	await ver.call("llegando a la aldea")
	juego.jugador.global_position.y = juego.mundo.altura(juego.jugador.global_position.x, juego.jugador.global_position.z) + 1.0
	await esperar(4.0)
	await ver.call("a pie ahí mismo")
