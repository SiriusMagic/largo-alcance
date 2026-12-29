extends "res://herramientas/demo_tienda.gd"
## Video y capturas de la 0.13.0 en cuatro partes: la base, las señas, la mira térmica y la mochila:
##   godot --path . --fixed-fps 30 --write-movie salida/trece1.avi -s herramientas/demo_trece.gd -- capturas 1


func correr() -> void:
	var parte := int(OS.get_cmdline_user_args()[-1])
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	seed(4)
	Ajustes.leer()
	Ajustes.botones = {}
	var c := Campana.new()
	c.lluvia = false
	c.presupuesto = Campana.DINERO_DE_PRUEBA
	c.operacion = &"despejar"
	c.minutos = (21 if parte in [1, 3] else 10) * 60
	Principal.campana = c
	Principal.en_base = parte == 1
	Principal.con_guardias = true
	if parte == 2:
		c.inventario.arnes.objetos.clear()
		c.inventario.arnes.guardar(Objeto.nuevo(&"rifle_50_auto"))
		var tambor := Objeto.nuevo(&"tambor_50")
		tambor.llenar_de(&"c50")
		c.inventario.montar(c.inventario.arnes.objetos[0], tambor)
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	await process_frame
	await process_frame
	var j := juego.jugador
	var hud := juego.hud
	if parte > 1:
		juego.patrullas.process_mode = Node.PROCESS_MODE_DISABLED
	match parte:
		1:
			await esperar(2.6)
			await foto("trece-1-fogata")
			b.ir(&"personaje", &"rapido")
			await esperar(1.6)
			await foto("trece-2-personaje")
			await pulsar(&"cuadro_torso", 1.4)
			b.tocar_ropa(&"parka")
			await esperar(1.3)
			await foto("trece-3-ropa")
			await pulsar(&"cerrar_cuadro", 0.8)
			await pulsar(&"ranura_primaria", 1.6)
			await foto("trece-4-armeria")
			await pulsar(&"pieza_cargador", 0.9)
			await pulsar(&"opcion_tambor_338", 0.8)
			await pulsar(&"comprar_opcion", 1.6)
			await foto("trece-5-tambor")
			b.ir(&"suministros", &"ropa")
			await esperar(1.2)
			await pulsar(&"ocasion_nieve", 1.4)
			await foto("trece-6-tienda-ropa")
		2:
			poner(Vector2(Mundo.camino(930.0) + 6.0, 930), Vector2(Mundo.camino(700.0), 700), -0.03)
			juego.escuadra.formar()
			await esperar(1.2)
			await foto("trece-7-valle")
			juego._al_tocar(&"ordenes")
			await esperar(0.6)
			hud._marcada = &"orden_avanzar"
			await esperar(0.7)
			await foto("trece-8-rueda")
			hud._marcada = &""
			juego._al_tocar(&"orden_avanzar")
			await esperar(0.5)
			await foto("trece-9-sena")
			await esperar(5.0)
			juego._al_tocar(&"selector")
			await esperar(1.2)
			juego._al_tocar(&"mira")
			await esperar(1.6)
			await foto("trece-10-barrett")
		3:
			var gs: Array = juego.patrullas.guardias.filter(func(x: Guardia) -> bool: return x.en_pie and not x.escondido)
			var g: Guardia = gs[6]
			var de := g.global_position
			for x: Guardia in gs:                  # solo el que miramos y su vecino: nadie dispara
				if x.global_position.distance_to(de) > 25.0:
					x.global_position += Vector3(0, 0, -900)
			_al(&"clip", &"clip_blanco")
			poner(Vector2(de.x + 20, de.z + 150), Vector2(de.x, de.z))
			await esperar(1.0)
			await foto("trece-11-noche")
			juego._al_tocar(&"mira")
			await esperar(1.0)
			_apuntar(g)
			juego._al_tocar(&"gafas")
			await esperar(2.2)
			await foto("trece-12-fosforo")
			_al(&"clip", &"clip_termico")
			await esperar(3.4)
			await foto("trece-13-termica")
		4:
			juego._al_tocar(&"mochila")
			var p := juego.pantalla_mochila
			await esperar(1.2)
			await foto("trece-14-puesto")
			p._tocar(&"riel_chaleco")
			await esperar(1.2)
			await foto("trece-15-chaleco")
			p._tocar(&"riel_mochila")
			await esperar(1.2)
			await foto("trece-16-mochila")
	quit()


func _al(cual: StringName, id: StringName) -> void:
	var c: Contenedor = juego.inventario.get(cual)
	c.objetos.clear()
	var o := Objeto.nuevo(id)
	o.estado = 100.0
	c.guardar(o)
	juego.vestir()


func _apuntar(g: Guardia) -> void:
	var ojo := juego.jugador.camara_activa().global_position
	var va := g.global_position + Vector3(0, 1.0, 0) - ojo
	juego.jugador.guinada = atan2(-va.x, -va.z)
	juego.jugador.cabeceo = atan2(va.y, Vector2(va.x, va.z).length())
