extends "res://herramientas/fotos_treinta_y_cuatro.gd"
## Capturas de la 0.36.0: las distancias. Sirven igual en la versión de antes, para comparar en el mismo sitio y con el mismo cielo.
##   xvfb-run -a -s "-screen 0 2000x1200x24" godot --path . --resolution 1920x1080 --fixed-fps 10 -s herramientas/fotos_treinta_y_seis.gd -- <toma> ...

const ALDEA := Vector2(150, 50)


func _nublado(cual := Clima.Cielo.NUBLADO) -> void:
	juego.clima.poner(cual)
	juego.clima.mezcla = 1.0
	juego.clima.antes = cual
	juego.clima.fijo = true
	juego.poner_lluvia(juego.clima.lluvia)
	juego.poner_hora(juego.campana.hora())


func _en(x: float, z: float, a: Vector2, cielo := Clima.Cielo.NUBLADO) -> void:
	await _alla(x, z, a)
	_sin_escuadra()
	Ajustes.graficos = 2
	juego.aplicar_ajustes()
	_nublado(cielo)
	await esperar(1.0)


func _por(vista: Jugador.Vista, paso: int, a: Vector3) -> void:
	juego._cambiar_vista(vista)
	juego.jugador.aumento = paso
	for i in 40:
		juego.jugador.mirar_a(a)
		await process_frame


func _al_poblado(a: Vector2, nombre: String) -> void:
	var p := Vector3(a.x, juego.mundo.altura(a.x, a.y) + 2.0, a.y)
	print("foto ", nombre, " a ", roundi(p.distance_to(juego.jugador.ojos())), " m; campo ", juego.jugador.camara_de_afuera().fov, " niebla ", (juego.get_node(^"Ambiente") as WorldEnvironment).environment.fog_density, " lente ", juego.jugador.ambiente_mira().fog_density)
	juego.jugador.mirar_a(p)
	await esperar(1.0)
	await guardar(nombre + "-1-ojo")
	await _por(Jugador.Vista.TELEMETRO, 0, p)
	await guardar(nombre + "-2-telemetro")
	juego.medir()
	await esperar(1.6)
	await guardar(nombre + "-3-medido")
	await _por(Jugador.Vista.MIRA, 3, p)
	await guardar(nombre + "-4-mira")
	juego._cambiar_vista(Jugador.Vista.VALLE)


## Desde la torre en ruinas de sus capturas, mirando la aldea a 750 m.
func toma_torre() -> void:
	await _en(-380, 600, ALDEA)
	var r: Ruina = juego.mundo.ruinas[8]
	juego.jugador.global_position = r.position + Vector3(0, Ruina.PLANTA + 0.3, 0)
	await esperar(1.0)
	await _al_poblado(ALDEA, "36-torre")


func toma_ruina() -> void:
	await _en(-161, 233, ALDEA)
	await _al_poblado(ALDEA, "36-ruina")


## El tiro largo: la aldea a kilómetro y medio.
func toma_lejos_aldea() -> void:
	await _en(1025.0, -1155.0, ALDEA)
	await _al_poblado(ALDEA, "36-largo")


## Los demás cielos, para ver que lo que tapaba siga tapando.
func toma_cielos() -> void:
	await _en(-380, 600, ALDEA)
	for c: Clima.Cielo in [Clima.Cielo.DESPEJADO, Clima.Cielo.LLUVIA, Clima.Cielo.TORMENTA, Clima.Cielo.NIEBLA, Clima.Cielo.ARENA]:
		_nublado(c)
		await esperar(0.5)
		await guardar("36-cielo-%d" % c)


## Por el boquete de cada muro de tiro largo, a 4 y a 20 aumentos.
func toma_muros() -> void:
	await _en(-420, 1005, ALDEA)
	juego.hud.hide()
	for i in range(13, juego.mundo.ruinas.size()):
		await _en_el_muro(i, "36-muro-%d" % i)


func _en_el_muro(i: int, nombre: String) -> void:
	var r: Ruina = juego.mundo.ruinas[i]
	var a: Vector2 = Abierto.RUINAS[i][1]
	var tr := r.troneras[0]
	juego.jugador.global_position = tr.centro - Vector3(tr.sale.x, 0, tr.sale.y) * 1.0 + Vector3(0, 0.25, 0)
	var p := Vector3(a.x, juego.mundo.altura(a.x, a.y) + 1.5, a.y)
	juego.jugador.mirar_a(p)
	await esperar(2.0)
	var eco := juego.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(juego.jugador.ojos(), p, 1))
	print("foto ", nombre, " ", a, " a ", roundi(p.distance_to(juego.jugador.ojos())), " m; tapa a ", "nada" if eco.is_empty() else str(roundi((eco.position as Vector3).distance_to(juego.jugador.ojos()))))
	await guardar(nombre + "-1")
	await _por(Jugador.Vista.MIRA, 0, p)
	await guardar(nombre + "-2")
	await _por(Jugador.Vista.MIRA, 3, p)
	await guardar(nombre + "-3")
	juego._cambiar_vista(Jugador.Vista.VALLE)
