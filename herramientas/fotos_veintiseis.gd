extends "res://herramientas/fotos_diecinueve.gd"
## Capturas de la 0.26.0: el hospital de tres pisos, las trincheras, la escuadra a cubierto, las cajas y el paquete.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 1288x580 --fixed-fps 10 -s herramientas/fotos_veintiseis.gd -- <toma> ...

var e: Protector
var h: Hospital


func _llega(cambia := Callable(), segundos := 1.0) -> void:
	await llegar(&"protector", 38.0, 700.0, 11 * 60)
	Ajustes.primera = true
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await esperar(segundos)
	e = juego.encargo as Protector
	h = juego.mundo.hospital
	if cambia.is_valid():
		cambia.call()


func _en(x: float, y: float, z: float) -> Vector3:
	return h.to_global(Vector3(x, y, z))


func _parar(donde: Vector3, hacia: Vector3) -> void:
	var j := juego.jugador
	j.global_position = donde
	j.velocity = Vector3.ZERO
	var v := hacia - (donde + Vector3(0, 1.6, 0))
	j.guinada = atan2(-v.x, -v.z)
	j.cabeceo = atan2(v.y, Vector2(v.x, v.z).length())


## De todo un poco, con la cámara suelta: para mirar cómo queda.
func toma_vistas() -> void:
	await _llega()
	juego.campana.minutos += 5 * 60
	juego.poner_hora(11.0)
	e.set_physics_process(false)
	juego.hud.hide()
	soltar_ojo()
	for v: Array in [["frente", _en(17, 7, 38), _en(0, 4, 5)], ["atras", _en(-26, 9, -30), _en(-4, 4, 0)], ["trinchera", _en(-2.6, 1.6, 13.2), _en(-9.5, 0.6, 17.4)], ["trinchera2", _en(-7.6, 1.5, 22.6), _en(-7.6, 0.7, 17.5)], ["trinchera3", _en(12.5, 1.6, 14.0), _en(7.5, 0.4, 18.0)],
			["piso1", _en(-6.5, 1.7, 3.0), _en(6, 1.0, -2.0)], ["piso1b", _en(8, 1.7, -2.0), _en(-10, 1.2, 1.0)], ["piso2", _en(-8.5, 5.2, 0.8), _en(6, 4.2, -1.0)], ["piso3", _en(-8.8, 8.6, -4.6), _en(6, 7.4, 2.0)], ["azotea", _en(9, 13.0, 5.5), _en(-9, 10.4, -2)]]:
		mirar(v[1], v[2])
		h.alumbrar_piso((v[1] as Vector3) - Vector3(0, 1.4, 0))
		await esperar(0.4)
		await guardar("26v-" + (v[0] as String))


## La neutralización por la espalda, en tres momentos, y arrastrando el cuerpo.
func toma_sigilo() -> void:
	await _llega()
	juego.poner_hora(10.0)
	juego.escuadra.visible = false
	e.set_physics_process(false)
	e.fase = Protector.Fase.DIA
	e._quedan = 5
	var a := _en(27, 0, 3)
	a.y = juego.mundo.altura(a.x, a.z) + 0.1
	_parar(a, a + Vector3(0, 1.4, -6))
	juego.jugador.postura = Jugador.Postura.AGACHADO
	var g := e._nace(Vector2(a.x, a.z - 1.6))
	g.oleada = false
	g.estado = Guardia.Estado.PATRULLA
	g._espera = 60.0
	g.rotation.y = juego.jugador.guinada
	juego.inventario.filo.objetos.assign([Objeto.nuevo(&"cuchillo")] as Array[Objeto])
	await esperar(0.8)
	juego.jugador.cabeceo = 0.1
	await esperar(0.2)
	await guardar("26s-1-boton")
	juego.recarga = 0.0
	juego._al_tocar(&"filo")
	for k in 3:
		await esperar(0.35 if k < 2 else 0.5)
		await guardar("26s-%d" % (k + 2))
	await esperar(1.6)
	await guardar("26s-5-caido")
	juego._al_tocar(&"arrastrar")
	for k in 14:
		juego.hud.palanca = Vector2(0, 1)
		await esperar(0.2)
	juego.hud.palanca = Vector2.ZERO
	juego.jugador.cabeceo = -0.5
	await esperar(0.3)
	await guardar("26s-6-arrastra")
	soltar_ojo()
	var c := Arrastre._centro(g)
	mirar(c + Vector3(3.2, 1.8, 1.0), c + Vector3(0, 0.4, 0.6))
	await esperar(0.4)
	await guardar("26s-7-afuera")


## La base: el paquete, lo que falta, las marcas y la escuadra completa.
func toma_equipo() -> void:
	var b := await _en_la_base()
	var c := Principal.campana
	c.presupuesto = 900000
	c.operacion = &"protector"
	b.ir(&"personaje", &"paquetes")
	await create_timer(0.8).timeout
	await guardar("26e-paquetes")
	b._tocar(&"kit_imposible")
	await create_timer(1.2).timeout
	await guardar("26e-faltan")
	b._tocar(&"faltas_comprar")
	await create_timer(0.6).timeout
	b.ir(&"personaje", &"rapido")
	await create_timer(1.6).timeout
	await guardar("26e-puesto")
	b.ir(&"personaje", &"equipamiento")
	b.filtro = &"municion"
	await create_timer(1.0).timeout
	await guardar("26e-deposito")
	b._ir_a_estante(&"g_municion")
	await create_timer(1.2).timeout
	await guardar("26e-tienda")
	b.ir(&"personaje", &"elegir")
	await create_timer(1.2).timeout
	await guardar("26e-escuadra")
	b.ir(&"operaciones")
	await create_timer(0.8).timeout
	await guardar("26e-mision")
	b._medias = {"encargo": {"fase": 1, "salieron": 312, "salvados": 0, "adentro": [true, true, true, true, true, true, true, true, true, true, true, false]}, "escuadra": {"gente": range(11)}}
	b.modal = &"medias"
	await create_timer(0.4).timeout
	await guardar("26e-medias")
