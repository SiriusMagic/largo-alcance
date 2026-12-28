extends "res://herramientas/demo.gd"
## Video y capturas de la Base de Operaciones y de la salida al valle:
##   godot --path . --fixed-fps 30 --write-movie salida/base.avi -s herramientas/demo_base.gd -- capturas

var b: PantallaBase


func escena() -> void:
	await esperar(0.1)
	while current_scene == null or not current_scene is Principal or not (current_scene as Principal).is_node_ready():
		await process_frame
	juego = current_scene
	b = juego.base


func toque(p: Vector2, baja: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 3
	e.position = p
	e.pressed = baja
	b._input(e)


func pulsar(id: StringName, luego := 0.9) -> void:
	await process_frame
	if not b._botones.has(id):
		print("no está ", id, " en ", b.seccion, " ", b.sub)
		return
	var p := (b._botones[id] as Rect2).get_center()
	toque(p, true)
	await esperar(0.12)
	toque(p, false)
	await esperar(luego)


func llevar(p0: Vector2, p1: Vector2, dura := 0.8) -> void:
	toque(p0, true)
	await esperar(0.25)
	var pasos := ceili(dura * 30.0)
	var antes := p0
	for i in pasos:
		var p := p0.lerp(p1, smoothstep(0.0, 1.0, float(i + 1) / pasos))
		var e := InputEventScreenDrag.new()
		e.index = 3
		e.position = p
		e.relative = p - antes
		b._input(e)
		antes = p
		await process_frame
	await esperar(0.15)
	toque(p1, false)
	await esperar(0.7)


func en_deposito(id: StringName) -> Vector2:
	for z: Array in b._zonas:
		if z[0] == Principal.campana.deposito:
			for o: Objeto in Principal.campana.deposito.objetos:
				if o.id == id:
					return (z[1] as Vector2) + (Vector2(o.celda) + Vector2(o.medida()) * 0.5) * (z[2] as float)
	return Vector2.ZERO


func en_ranura(c: Contenedor) -> Vector2:
	for z: Array in b._zonas:
		if z[0] == c:
			return (z[3] as Rect2).get_center()
	return Vector2.ZERO


func correr() -> void:
	DirAccess.make_dir_recursive_absolute("res://salida")
	FileAccess.open("res://salida/.gdignore", FileAccess.WRITE).close()
	DirAccess.remove_absolute(Principal.ARCHIVO)
	var c := Campana.new()
	c.operacion = &"reconocer"
	c.inventario.frente.objetos[0].estado = 22.0
	(c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"cargador")[0] as Objeto).tiros.clear()
	Principal.campana = c
	change_scene_to_file("res://juego/principal.tscn")
	await escena()
	await esperar(1.8)
	await foto("base-1-entrada")
	# La placa gastada por una nueva
	await pulsar(&"ir_personaje", 1.0)
	await foto("base-2-equipamiento")
	await llevar(en_deposito(&"placa_ceramica"), en_ranura(c.inventario.frente))
	await esperar(1.6)
	await foto("base-3-placa")
	await pulsar(&"sub_vida", 1.4)
	await foto("base-4-vida")
	await pulsar(&"volver", 0.5)
	# Un cargador vacío, bala a bala
	await pulsar(&"ir_armero", 1.8)
	await foto("base-5-taller")
	await pulsar(&"sub_recarga", 0.6)
	await pulsar(&"cargador_%d" % b._cargadores().find(b._cargadores().filter(func(o: Objeto) -> bool: return o.balas == 0)[0]), 0.4)
	await pulsar(&"bala_perforante", 1.0)
	await pulsar(&"bala_trazadora", 1.0)
	await pulsar(&"cargador_llenar", 2.6)
	await foto("base-6-cargador")
	await pulsar(&"volver", 0.4)
	await pulsar(&"ir_suministros", 1.2)
	await foto("base-7-suministros")
	await pulsar(&"sub_devolver", 0.4)
	b.para_devolver = c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.estado < 50.0 or o.id == &"manta")
	await esperar(0.9)
	await foto("base-8-devolver")
	await pulsar(&"volver", 0.3)
	await pulsar(&"ir_contactos", 1.5)
	await foto("base-9-contactos")
	await pulsar(&"volver", 0.3)
	await pulsar(&"ir_personalizar", 1.5)
	await foto("base-10-personalizar")
	await pulsar(&"tarjeta_uniforme", 1.6)
	await pulsar(&"patron_roca", 1.0)
	await foto("base-11-uniforme")
	await pulsar(&"patron_arido", 0.6)
	await pulsar(&"ojo", 0.6)
	for i in 45:
		juego.campamento.vuelta += 0.07
		await process_frame
	await pulsar(&"luz_1", 1.0)
	await foto("base-12-atardecer")
	await pulsar(&"ojo", 0.4)
	await pulsar(&"volver", 0.3)
	await pulsar(&"volver", 0.3)
	await pulsar(&"ir_operaciones", 1.4)
	await foto("base-13-operaciones")
	await pulsar(&"desplegar", 1.4)
	await foto("base-14-salida")
	var p := (b._botones[&"confirmar"] as Rect2).get_center()
	toque(p, true)
	toque(p, false)
	await escena()
	juego.jugador.guinada = 0.0
	await esperar(2.2)
	await foto("base-15-valle")
	quit()
