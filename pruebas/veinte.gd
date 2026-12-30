class_name Veinte
extends RefCounted
## Pruebas de la 0.20.0: paredes que quedan con huecos y se caen, puntería por distancia, la noche del hospital, esconderse en el
## suelo, la mochila sin bloqueos y caminar con el telémetro abierto.

var t: Object           ## pruebas/probar.gd
var juego: Principal


func _init(de: Object) -> void:
	t = de
	juego = t.juego


func _abrir(operacion: StringName, base := false, cambia := Callable()) -> void:
	await Diecinueve.new(t)._abrir(operacion, base, cambia)
	juego = t.juego


# --- Paredes ---------------------------------------------------------------------------------------

func paredes() -> void:
	await _abrir(&"despejar", false, func(c: Campana) -> void: c.dificultad = 3)
	var j := juego.jugador
	var casa := juego.mundo.casas[1]
	var m := casa._muros
	var espacio := j.get_world_3d().direct_space_state
	# Un guardia te vio y disparó, y ya estás detrás de la pared
	var g := juego.patrullas.guardias[0]
	for otro in juego.patrullas.guardias:
		otro.set_physics_process(false)
		if otro != g:
			otro.position.y -= 400.0
	juego.patrullas.set_physics_process(false)
	var adentro := casa.to_global(Vector3(-1.5, 0, 1.0))
	adentro.y = casa.global_position.y + 0.1
	var lejos := casa.to_global(Vector3(-60, 0, 1.0))
	g.global_position = Vector3(lejos.x, juego.mundo.altura(lejos.x, lejos.z), lejos.z)
	j.global_position = adentro
	await t.esperar(0.2)
	t.revisar(not g.hay_linea(j.ojos()), "la pared del costado te tapa")
	# Pared entera de adobe y fusil viejo: la primera se queda o sale floja
	juego.vida.salud = 100.0
	juego.recibir_tiro(g, 18.0)
	t.revisar(juego.rotura.cuantos_huecos() >= 1, "el tiro enemigo deja un hueco en la pared: %d" % juego.rotura.cuantos_huecos())
	var perdido := 100.0 - juego.vida.salud
	t.revisar(perdido < 18.0, "y no te pega como si no hubiera pared (%.1f de 18)" % perdido)
	var tiros := 1
	while m.caidos() == 0 and tiros < 60:
		juego.vida.salud = 100.0
		juego.recibir_tiro(g, 18.0)
		tiros += 1
	t.revisar(m.caidos() > 0 and tiros >= 4, "a los %d tiros seguidos se cae un pedazo de adobe" % tiros)
	await t.esperar(0.2)
	while not g.hay_linea(j.ojos()) and tiros < 60:
		juego.vida.salud = 100.0
		juego.recibir_tiro(g, 18.0)
		tiros += 1
		await t.physics_frame
	t.revisar(g.hay_linea(j.ojos()), "y a los %d, por el hueco ya te ve" % tiros)
	# Lo grueso detiene: el hormigón y los sacos
	for caso: Array in [[&"hormigon", 0.6, &"c39", false], [&"ladrillo", 0.28, &"nueve", false], [&"madera", 0.28, &"ligera", true], [&"adobe", 0.28, &"match", true], [&"adobe", 0.28, &"c39", true], [&"ladrillo", 0.28, &"c39", false], [&"saco", 0.4, &"c50", false], [&"ladrillo", 0.28, &"c50", true], [&"metal", 0.05, &"nueve", true]]:
		var muro := Muralla.new()
		juego.add_child(muro)
		muro.global_position = Vector3(0, 700, 0)
		muro.muro(Vector3(-2, -1.5, 0), Vector3(2, 1.5, caso[1]), Colores.madera(), caso[0])
		muro.dibujar()
		await t.physics_frame
		await t.physics_frame
		var r := Muralla.seguir(espacio, Vector3(0.1, 700.2, 6), Vector3(0, 0, -1), 20.0, caso[2], 1)
		t.revisar((r.cruzo == 1) == caso[3], "%s de %d cm contra %s: %s" % [caso[0], roundi(caso[1] * 100.0), caso[2], "la cruza y sale con %d %%" % roundi(r.parte * 100.0) if r.cruzo == 1 else "la para"])
		muro.queue_free()
	# Tu arma pegada a la pared: el tiro sale de este lado y deja hueco
	juego.vida.salud = 100.0
	var afuera := casa.to_global(Vector3(Casa.MEDIDA.x * 0.5 + 0.42, 0, 0.8))
	afuera.y = casa.global_position.y + 0.1
	j.global_position = afuera
	var va := casa.to_global(Vector3(-3, 0, 0.8)) - casa.to_global(Vector3(3, 0, 0.8))
	j.guinada = atan2(-va.x, -va.z)
	j.cabeceo = 0.0
	juego.empunar(&"pistola")
	await t.esperar(1.5)
	var antes := juego.rotura.cuantos_huecos()
	juego.disparar_apoyo(true)
	t.revisar(juego.rotura.cuantos_huecos() > antes, "pegado a la pared, tu tiro también la agujerea (%d)" % (juego.rotura.cuantos_huecos() - antes))
	# Una granada junto a la pared
	var van := m.caidos()
	juego.estallar(casa.to_global(Vector3(Casa.MEDIDA.x * 0.5 + 0.5, 1.0, -1.0)), 6.0, false)
	t.revisar(m.caidos() > van + 3, "una granada abre un boquete: %d pedazos" % (m.caidos() - van))
	t.revisar(juego.rotura.montones.size() > 0, "y deja escombros en el suelo")
	# El tope
	for i in 700:
		juego.rotura.hueco(Vector3(i, 500, 0), Vector3.UP, 0.1, Color.WHITE, [null, -1, -1])
	t.revisar(juego.rotura.cuantos_huecos() <= Rotura.HUECOS[Ajustes.graficos], "los huecos tienen tope: %d" % juego.rotura.cuantos_huecos())
	# Se puede pasar por el boquete
	var hay := false
	for p in m.panos:
		hay = hay or (p.caidos > 2 and p.formas.size() > 0)
	t.revisar(hay, "lo que queda de la pared sigue chocando")
