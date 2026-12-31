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
	await llegar(&"despejar", 38.0, 700.0, 10 * 60)
	Ajustes.primera = true
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await esperar(1.0)
	if is_instance_valid(juego.escuadra):
		juego.escuadra.hide()
	var j := juego.jugador
	j.guinada = 0.0
	j.postura = Jugador.Postura.AGACHADO
	juego.patrullas.process_mode = Node.PROCESS_MODE_ALWAYS
	var g := juego.patrullas.guardias[0]
	g.sujeto = true
	g.global_position = j.global_position + Vector3(0, 0, -1.7)
	g.global_position.y = juego.mundo.altura(g.global_position.x, g.global_position.z)
	g.rotation = Vector3.ZERO
	juego.inventario.filo.objetos.assign([Objeto.nuevo(&"cuchillo")] as Array[Objeto])
	j.cabeceo = 0.1
	await esperar(0.8)
	await guardar("26s-1-boton")
	juego.recarga = 0.0
	juego._al_tocar(&"filo")
	for k in 4:
		await esperar(0.3)
		await guardar("26s-%d" % (k + 2))
	await esperar(1.6)
	j.cabeceo = -0.6
	await esperar(0.2)
	await guardar("26s-6-caido")
	juego._al_tocar(&"arrastrar")
	for k in 14:
		juego.hud.palanca = Vector2(0, 1)
		await esperar(0.2)
	juego.hud.palanca = Vector2.ZERO
	await esperar(0.3)
	await guardar("26s-7-arrastra")
	juego.hud.hide()
	Ajustes.primera = false
	await esperar(0.2)
	soltar_ojo()
	juego.jugador.show()
	juego.patrullas.show()
	var c := Arrastre._centro(g).lerp(j.global_position, 0.5)
	mirar(c + Vector3(3.6, 1.7, 1.0), c + Vector3(0, 0.4, 0))
	await esperar(0.4)
	await guardar("26s-8-afuera")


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
	b._ir_a_estante(&"g_balas")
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


## La escuadra peleando desde sus puestos, las cajas arriba y las órdenes en pantalla.
func toma_pelea() -> void:
	await _llega()
	juego.campana.dificultad = 0
	e.cajas.tiempo = 60.0
	for c in e.cajas.lista:
		c.en = Cajas.En.SITIO
		c.mover(c.destino)
	juego.escuadra.defender()
	e._puestos_dados = true
	for c in juego.escuadra.gente:
		if not c.puesto.is_empty():
			c.poner(c.puesto.p)
	e._pasar(Protector.Fase.DIA)
	_parar(_en(-2.5, 7.0, 3.6), _en(2.0, 6.9, -3.0))
	for k in 16:
		e._saldra = 0.0
		await esperar(1.0)
		juego.vida.salud = 100.0
	await guardar("26p-tercer-piso")
	juego.hud.hide()
	soltar_ojo()
	juego.escuadra.show()
	juego.patrullas.show()
	var n := 0
	for c in juego.escuadra.gente:
		if c.cubierta.is_empty() or n >= 5:
			continue
		var p := c.global_position
		var va := -c.global_basis.z
		var lado := va.cross(Vector3.UP).normalized()
		mirar(p - va * 1.6 + lado * 2.3 + Vector3(0, 1.7, 0), p + va * 0.8 + Vector3(0, 0.75, 0))
		await esperar(0.5)
		await guardar("26p-cubierto-%d" % n)
		n += 1
	for v: Array in [["cajas", _en(1.0, 8.6, 3.0), _en(-3.0, 7.0, -2.0)], ["conjunto", _en(24, 6, 30), _en(4, 3, 8)]]:
		mirar(v[1], v[2])
		h.alumbrar_piso((v[1] as Vector3) - Vector3(0, 1.4, 0))
		await esperar(0.4)
		await guardar("26p-" + (v[0] as String))
