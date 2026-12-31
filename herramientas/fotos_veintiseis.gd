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
