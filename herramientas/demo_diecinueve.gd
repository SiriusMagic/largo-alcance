extends "res://herramientas/fotos_diecinueve.gd"
## Tomas de video de la 0.19.0:
##   xvfb-run godot --path . --resolution 1288x580 --fixed-fps 15 --write-movie salida/x.avi -s herramientas/demo_diecinueve.gd -- v_ruedas|v_manos|v_nieve|v_caza|v_hospital|v_taller|v_tienda


func correr() -> void:
	await super()


func _tiempo(s: float) -> void:
	for i in ceili(s * 15.0):
		await process_frame


## Recorre las opciones de una rueda y la suelta en la que toca.
func _girar_rueda(cual: StringName, en: int) -> void:
	juego.hud.abrir_rueda(cual)
	await _tiempo(0.35)
	for k in en + 1:
		juego.hud._op = juego.hud._ops[k].id
		await _tiempo(0.22)
	await _tiempo(0.3)
	juego.hud._elegir_op()


func toma_v_ruedas() -> void:
	await _salir(&"despejar")
	var inv := Principal.campana.inventario
	for id: StringName in [&"inyector_fuerza", &"inyector_aliento", &"placa_ceramica", &"linterna", &"brujula", &"granada", &"granada_humo", &"granada_gas", &"granada_conmocion", &"granada_cegadora"]:
		inv.guardar(Objeto.nuevo(id).completar())
	con_arma(&"carabina")
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.03)
	await _tiempo(1.0)
	await _girar_rueda(&"placas", 1)
	await _tiempo(0.6)
	await _girar_rueda(&"recarga", 2)
	await _tiempo(0.6)
	await _girar_rueda(&"granadas", 1)
	await _tiempo(0.4)
	juego.jugador.cabeceo = -0.05
	juego._cambio = 0.0
	juego.lanzar_granada()
	await _tiempo(5.0)
	juego.apuntar(true)
	await _tiempo(1.6)
	juego.apuntar(false)
	await _girar_rueda(&"armas", 3)
	await _tiempo(1.6)


func toma_v_manos() -> void:
	await _salir(&"despejar")
	Ajustes.primera = false
	con_arma(&"carabina")
	poner(Vector2(0, 1080), Vector2(-60, 400), -0.06)
	await _tiempo(0.8)
	Ruedas.elegir(juego, &"armas", &"manos")
	await _tiempo(0.8)
	juego.hud.palanca = Vector2(0, -1)
	juego.hud.carrera = true
	await _tiempo(3.0)
	juego.hud.palanca = Vector2.ZERO
	juego.hud.carrera = false


func toma_v_nieve() -> void:
	await llegar(&"nieve_puesto", 0, 1078)
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	Ajustes.primera = false
	poner(Vector2(0, 1110), Vector2(-10, 1000), -0.16)
	juego.hud.palanca = Vector2(0.1, -1.0)
	await _tiempo(3.0)
	juego.hud.palanca = Vector2.ZERO
	poner(Vector2(0, 1078), Vector2(-40, 420), -0.05)
	juego.inventario.guardar(Objeto.nuevo(&"manta_termica"))
	await _tiempo(0.6)
	juego.tender_manta(juego.inventario.todo().filter(func(o: Objeto) -> bool: return o.id == &"manta_termica")[0])
	await _tiempo(4.2)
	juego.jugador.postura = Jugador.Postura.ACOSTADO
	await _tiempo(3.0)
	juego.clima.poner(Clima.Cielo.VENTISCA)
	juego.clima.mezcla = 1.0
	juego.clima.antes = Clima.Cielo.VENTISCA
	juego.poner_hora(10.0)
	await _tiempo(2.6)


func toma_v_caza() -> void:
	await _salir(&"caceria")
	_al_suelo(Vector2(20, 100))
	juego.jugador.cabeceo = -0.03
	await _tiempo(0.4)
	var e := juego.encargo as Caceria
	var va := (e.pastor.global_position - juego.jugador.global_position).normalized()
	juego.jugador.guinada = atan2(-va.x, -va.z)
	e.pastor.position = juego.jugador.global_position + va * 13.0
	e.nino.position = e.pastor.position + Vector3(1.6, 0, 1.0)
	for b in e._cabras:
		b.p = e.pastor.position + va * 6.0 + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	for k in 80:
		await _tiempo(0.1)
		if juego.hud.hoja == &"pastores":
			break
	await _tiempo(3.0)
	juego._al_tocar(&"soltar")
	await _tiempo(4.0)


func toma_v_hospital() -> void:
	await _salir(&"protector")
	var e := juego.encargo as Protector
	var h := e.hospital
	juego.jugador.global_position = h.to_global(Vector3(0, 0.1, 17.0))
	juego.jugador.position.y = juego.mundo.altura(juego.jugador.position.x, juego.jugador.position.z) + 0.1
	juego.jugador.guinada = 0.0
	juego.jugador.cabeceo = 0.10
	await _tiempo(2.0)
	juego.jugador.global_position = h.to_global(Vector3(-10.5, 0.2, 0.2))
	juego.jugador.guinada = -PI * 0.5
	juego.jugador.cabeceo = -0.10
	await _tiempo(2.4)
	juego.jugador.global_position = h.to_global(Vector3(2.5, 7.0, 4.6))
	juego.jugador.guinada = PI
	juego.jugador.cabeceo = -0.10
	e._espera = 0.1
	con_arma(&"ametralladora")
	await _tiempo(4.0)
	juego.apuntar(true)
	await _tiempo(2.0)
	juego.hud._dedos[7] = &"fuego"
	await _tiempo(2.0)
	juego.hud._dedos.erase(7)
	await _tiempo(1.0)


func toma_v_taller() -> void:
	var b := await _en_la_base()
	Principal.campana.vitrina = [&"rifle", &"carabina", &"pistola"]
	b.ir(&"armero", &"mantenimiento")
	await _tiempo(1.6)
	b._tocar(&"pieza_canon")
	await _tiempo(0.8)
	b._tocar(&"opcion_canon_largo")
	await _tiempo(1.2)
	b._tocar(&"cerrar_pieza")
	b._tocar(&"lengueta_aspecto")
	b._tocar(&"aspecto_camo")
	for camo: String in ["pinta_tigre", "pinta_escamas", "pinta_curvas"]:
		b._tocar(StringName(camo))
		await _tiempo(0.9)
	b._tocar(&"equipar_aspecto")
	b._tocar(&"aspecto_amuleto")
	b._tocar(&"pinta_estrella")
	await _tiempo(1.4)
	b._tocar(&"equipar_aspecto")
	await _tiempo(1.0)


func toma_v_tienda() -> void:
	var b := await _en_la_base()
	Principal.campana.presupuesto = 60000
	b.ir(&"suministros", &"comprar")
	b.categoria = &"chalecos"
	for id: StringName in [&"porta_cuatro", &"blindado_completo", &"blindado_explosivos"]:
		b.en_vitrina = id
		await _tiempo(1.3)
	b.categoria = &"mochilas"
	for id: StringName in [&"mochila_municion", &"mochila_expedicion"]:
		b.en_vitrina = id
		await _tiempo(1.3)
	for par: Array in [[&"operaciones", &""], [&"contactos", &""], [&"cuaderno", &""]]:
		b.ir(par[0], par[1])
		await _tiempo(1.8)
