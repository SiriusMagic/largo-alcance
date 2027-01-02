class_name TreintaYOcho
extends RefCounted
## Pruebas de la 0.38.0: las miras de cada clase de arma, el punto que se queda sobre el blanco y el bípode que se abre solo.
##   godot --headless --path . --fixed-fps 60 -s pruebas/probar.gd -- miras_de_cada miras_taller punto_fijo fusil_con_lente bipode_suelo bipode_bordes bipode_mapas sin_flotar diadema peso cara

var t: Object
var juego: Principal


func _init(de: Object) -> void:
	t = de
	juego = t.juego


func _abrir(op := &"practica", cambia := Callable()) -> void:
	await Diecinueve.new(t)._abrir(op, false, func(c: Campana) -> void:
		c.escuadra = []
		if cambia.is_valid():
			cambia.call(c))
	juego = t.juego
	juego.patrullas.set_physics_process(false)
	for g in juego.patrullas.guardias:
		g.position.y -= 400.0
		g.set_physics_process(false)


func _con(id: StringName, mira := &"") -> Objeto:
	var inv := juego.inventario
	var ranura: StringName = Armeria.ARMAS[id].ranura
	var c: Contenedor = {&"pistola": inv.pistolera, &"principal": inv.arnes}.get(ranura, inv.colgada)
	c.objetos.clear()
	var o := Objeto.nuevo(id).completar()
	if mira != &"" or ranura != &"principal":
		o.mira = mira
	c.objetos.append(o)
	juego.apuntar(false)
	juego.vestir()
	juego.empunar({&"pistola": &"pistola", &"principal": &"rifle"}.get(ranura, &"larga"))
	juego.vestir()
	juego._cambio = 0.0
	return o


# --- Qué admite cada una -----------------------------------------------------------------------

func miras_de_cada() -> void:
	await _abrir()
	var clases := {&"pistola": [Miras.PUNTO], &"subfusil": [Miras.PUNTO, Miras.HOLO], &"escopeta": [Miras.PUNTO, Miras.HOLO], &"fusil_762": [Miras.PUNTO, Miras.HOLO, Miras.X4, Miras.X8],
		&"ametralladora": [Miras.PUNTO, Miras.HOLO, Miras.X4, Miras.X8], &"carabina": [Miras.HIERRO, Miras.HOLO, Miras.X4, Miras.X8]}
	for id: StringName in clases:
		t.revisar(Miras.de(id) == Array(clases[id], TYPE_STRING_NAME, &"", null), "%s admite %s" % [Armeria.ARMAS[id].nombre, Miras.de(id)])
	var todas := true
	for id: StringName in Armeria.FORMAS:
		for m: StringName in [&"mira_4", &"mira_110", &"mira_525", &"mira_636", Miras.X8]:
			todas = todas and Miras.admite(id, m)
	t.revisar(todas, "los rifles de precisión conservan sus cuatro y ganan la 4-8")
	t.revisar(Miras.de(&"cuchillo").is_empty(), "un cuchillo no lleva mira")
	for m in Miras.NUEVAS:
		var d: Dictionary = Objeto.CATALOGO[m]
		t.revisar(d.kilos > 0.0 and Campana.PRECIO[m] > 0 and d.hace_ver != "", "%s pesa %.2f kg y cuesta $%d" % [d.nombre, d.kilos, Campana.PRECIO[m]])
	# Cada arma con cada una: se monta, se ve y queda alineada con el ojo
	var j := juego.jugador
	j.set_physics_process(true)
	var malas: Array = []
	var cuantas := 0
	for id: StringName in Armeria.ARMAS:
		if Armeria.ARMAS[id].ranura == &"filo":
			continue
		for m: StringName in ([&""] if Armeria.ARMAS[id].ranura != &"principal" else []) + Array(Miras.de(id)):
			var pelada := Objeto.nuevo(id).completar()
			pelada.mira = &""
			var o := _con(id, m)
			cuantas += 1
			juego.apuntar(true)
			await t.esperar(0.05)
			j._apunta = 1.0
			j.en_mano._saque = 1.0
			await t.esperar(0.05)
			var con_lente := Miras.de_aumento(m)
			if j.con_lente() != con_lente:
				malas.append([id, m, "lente"])
			if m != &"" and absf(o.kilos() - pelada.kilos() - (Objeto.CATALOGO[m].kilos as float)) > 0.001:
				malas.append([id, m, "peso"])
			var a: Dictionary = j.en_mano._armas[j.en_mano.arma]
			if (a.vidrio != null) != Miras.con_punto(id, m):
				malas.append([id, m, "vidrio"])
			if a.vidrio != null:
				# El vidrio queda delante del ojo y en el centro
				var v: Vector3 = j.en_mano.global_transform.affine_inverse() * (a.vidrio as Node3D).global_position
				if Vector2(v.x, v.y).length() > 0.006 or v.z > -0.12 or v.z < -0.75:
					malas.append([id, m, "centro", v])
			if not con_lente:
				var fov := j.camara_activa().fov
				if fov > 80.0 or fov < 20.0:
					malas.append([id, m, "campo", fov])
	t.revisar(malas.is_empty() and cuantas > 80, "las %d combinaciones de arma y mira se montan, pesan y quedan en el ojo%s" % [cuantas, "" if malas.is_empty() else ": %s" % [malas]])
	# Lo que cambia al apuntar
	_con(&"fusil_762")
	juego._ver_que_tienes()
	var hierro := j.encara_a
	_con(&"fusil_762", Miras.X8)
	juego._ver_que_tienes()
	t.revisar(j.encara_a < hierro * 0.75, "la 4-8 tarda más en llegar al ojo (%.2f y %.2f)" % [j.encara_a, hierro])
	_con(&"rifle")
	juego._ver_que_tienes()
	t.revisar(is_equal_approx(j.encara_a, Apariencia.rapidez_al_apuntar(0)), "el rifle de precisión encara igual que antes")


# --- El taller y la partida guardada -------------------------------------------------------------

func miras_taller() -> void:
	var c := Campana.new()
	c.presupuesto = 20000
	Principal.campana = c
	Principal.en_base = true
	await t._abrir_escena()
	juego = t.juego
	var b := juego.base
	for id: StringName in [&"subfusil", &"carabina", &"ametralladora", &"pistola"]:
		var o := Objeto.nuevo(id)
		c.deposito.guardar(o)
		if not id in c.vitrina:
			c.vitrina.append(id)
		if id == &"subfusil":
			await t._pulsar(&"ir_armero")
		b.ver_arma(o)
		await t._pulsar(&"pieza_mira")
		var hay: Array = b.opciones_de(&"mira").map(func(x: Array) -> StringName: return x[0])
		t.revisar(hay.size() == Miras.de(id).size() + 1 and hay[0] == &"nada", "%s: el taller ofrece la de fábrica y %s" % [Armeria.ARMAS[id].nombre, hay.slice(1)])
		var tenia := c.presupuesto
		var quiere: StringName = Miras.de(id)[0]
		await t._pulsar(StringName("opcion_" + quiere))
		await t._pulsar(&"comprar_opcion")
		t.revisar(o.mira == quiere and c.presupuesto == tenia - c.precio(quiere), "comprada y puesta, sin montura: %s" % Objeto.CATALOGO[quiere].nombre)
		await t._pulsar(&"opcion_nada")
		t.revisar(o.mira == &"" and t._hay(quiere) == 1, "y se vuelve a la de fábrica, gratis")
		await t._pulsar(StringName("opcion_" + quiere))
		t.revisar(o.mira == quiere and t._hay(quiere) == 0, "la que ya es tuya se pone sin pagar")
		await t._pulsar(&"cerrar_pieza")
	var texto := c.a_texto()
	var otra := Campana.de_texto(texto)
	t.revisar(otra.a_texto() == texto and otra.deposito.todo().filter(func(o: Objeto) -> bool: return o.mira in Miras.NUEVAS).size() >= 4, "se guardan y se abren con su mira")
	# Las partidas de antes
	for v: String in ["0.14.0"]:
		var vieja: Campana = t._leer(v)
		t.revisar(vieja != null and vieja.inventario.puesto.mira == &"mira_525" and Campana.de_texto(vieja.a_texto()).a_texto() == vieja.a_texto(), "una partida de la %s abre con su mira de siempre" % v)
		for o: Objeto in vieja.deposito.todo():
			if Armeria.ARMAS.has(o.id) and o.mira != &"" and not Miras.admite(o.id, o.mira):
				t.revisar(false, "%s trae una mira que no admite: %s" % [o.id, o.mira])


# --- El punto ------------------------------------------------------------------------------------

## A dónde cae el punto, en píxeles, y a dónde va el tiro.
func _punto_y_tiro() -> Array[Vector2]:
	var j := juego.jugador
	var cam := j.camara_activa()
	var v: MeshInstance3D = j.en_mano._armas[j.en_mano.arma].vidrio
	var r: Vector3 = (v.material_override as ShaderMaterial).get_shader_parameter("rumbo")
	var eje := j.en_mano.global_basis * r
	var tiro := j.rumbo_del_arma() if j.con_corporal() else -cam.global_basis.z
	return [cam.unproject_position(cam.global_position + eje * 100.0), cam.unproject_position(cam.global_position + tiro * 100.0)]


func punto_fijo() -> void:
	await _abrir()
	var j := juego.jugador
	j.set_physics_process(true)
	for corporal: bool in [false, true]:
		Ajustes.corporal = corporal
		juego.aplicar_ajustes()
		for m: StringName in [&"", Miras.HOLO]:
			_con(&"carabina", m)
			juego.apuntar(true)
			await t.esperar(1.0)
			var peor := 0.0
			var corre := 0.0
			for paso in 40:
				j._apuntar_mas(deg_to_rad(0.9 * sin(paso * 0.5)), deg_to_rad(0.5 * cos(paso * 0.4)))
				await t.cuadros(1)
				var d := _punto_y_tiro()
				peor = maxf(peor, d[0].distance_to(d[1]))
				corre = maxf(corre, d[0].distance_to(juego.hud.size * 0.5))
			t.revisar(peor < 2.5, "%s, %s: el punto se aparta del tiro %.1f píxeles como mucho%s" % ["cámara corporal" if corporal else "cámara normal", "holográfica" if m != &"" else "punto de fábrica", peor, " y recorre %d" % corre if corporal else ""])
	# Corriendo la cabeza, el punto no se corre: se dibuja por dirección
	Ajustes.corporal = false
	juego.aplicar_ajustes()
	var codigo := (load("res://juego/colimado.gdshader") as Shader).code
	t.revisar("rumbo" in codigo and "VERTEX" in codigo, "el dibujo sale de la dirección y no de un sitio del vidrio")
	juego.apuntar(false)


# --- Un fusil con mira de aumento ----------------------------------------------------------------------

func fusil_con_lente() -> void:
	await _abrir()
	var j := juego.jugador
	j.set_physics_process(true)
	for caso: Array in [[&"fusil_762", Miras.X4, [1.0, 2.0, 4.0]], [&"ametralladora", Miras.X8, [4.0, 8.0]]]:
		var o := _con(caso[0], caso[1])
		juego.apuntar(true)
		await t.esperar(1.2)
		t.revisar(j.vista == Jugador.Vista.MIRA and juego.con_aumento() and not juego.de_mira(), "%s con %s apunta por el ocular" % [Armeria.ARMAS[caso[0]].nombre, Objeto.CATALOGO[caso[1]].nombre])
		for k in 6:
			juego._al_tocar(&"menos")
		var ve: Array[float] = [j.zoom()]
		for k in 5:
			juego._al_tocar(&"mas")
			if j.zoom() != ve[-1]:
				ve.append(j.zoom())
		t.revisar(ve == Array(caso[2], TYPE_FLOAT, &"", null), "sus aumentos: %s" % [ve])
		var b: Dictionary = juego.hud._botones
		t.revisar(b.has(&"mas") and b.has(&"menos") and not b.has(&"subir") and not b.has(&"izquierda"), "en pantalla solo está el aumento, sin torretas")
		var quedan := o.balas
		juego.recarga = 0.0
		juego.disparar_apoyo(true)
		await t.esperar(0.05)
		t.revisar(o.balas == quedan - 1 and j.vista == Jugador.Vista.MIRA, "dispara sin salir del ocular")
		t.revisar(juego.get_children().filter(func(n: Node) -> bool: return n is Bala).is_empty(), "y su tiro sigue siendo el de siempre, directo")
		juego.apuntar(false)
		await t.esperar(0.5)
		t.revisar(j.vista == Jugador.Vista.VALLE, "y al soltar vuelve")
	# Un rifle de precisión con punto rojo y con hierro
	for m: StringName in [Miras.PUNTO, Miras.HIERRO]:
		var o := _con(&"rifle_308", m)
		juego.apuntar(true)
		await t.esperar(1.0)
		t.revisar(j.vista == Jugador.Vista.VALLE and j.apuntando and juego.abertura() < 0.004, "el rifle .308 con %s apunta con el arma en la cara" % Objeto.CATALOGO[m].nombre)
		var quedan := o.balas
		juego.recarga = 0.0
		juego.disparar()
		await t.esperar(0.05)
		t.revisar(o.balas == quedan - 1, "y dispara")
		juego.apuntar(false)
		await t.esperar(2.0)
	# La pistola también
	_con(&"pistola", Miras.PUNTO)
	juego.apuntar(true)
	await t.esperar(0.8)
	t.revisar(j.apuntando and j.en_mano._armas[&"pistola"].vidrio != null, "la pistola lleva su punto rojo chico")
	juego.apuntar(false)


# --- El bípode ------------------------------------------------------------------------------------------------

func _pone(p: Vector3, mira: Vector3, postura: int, espera := 0.7) -> void:
	var j := juego.jugador
	j.global_position = p
	j.velocity = Vector3.ZERO
	j.postura = postura as Jugador.Postura
	var va := mira - p
	j.guinada = atan2(-va.x, -va.z)
	j.cabeceo = 0.0
	await t.esperar(espera)


## Las patas que se ven tocan lo que dice el cobijo, con las dos puntas a esa altura.
func _tocan(tolera := 0.03) -> bool:
	var patas := juego.jugador.en_mano.patas()
	if patas == null or not patas.visible:
		return false
	for p in patas.puntas():
		if absf(p.y - juego.cobijo.punto.y) > tolera or Vector2(p.x - juego.cobijo.punto.x, p.z - juego.cobijo.punto.z).length() > 0.60:
			return false
	return true


func _caja(centro: Vector3, medida: Vector3) -> StaticBody3D:
	var s := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = medida
	f.shape = b
	s.add_child(f)
	s.position = centro
	juego.add_child(s)
	return s


func bipode_suelo() -> void:
	await _abrir()
	var j := juego.jugador
	j.set_physics_process(true)
	var c := juego.cobijo
	var aqui := j.global_position
	var frente := Vector3(-60, aqui.y, 400)
	for caso: Array in [[&"ametralladora", true], [&"ametralladora_762", true], [&"rifle", true], [&"rifle_308", true], [&"carabina", false]]:
		var o := _con(caso[0])
		await _pone(aqui, frente, Jugador.Postura.DE_PIE)
		t.revisar(not c.apoyado, "%s: de pie y sin nada delante, recogido" % Armeria.ARMAS[caso[0]].nombre)
		await _pone(aqui, frente, Jugador.Postura.ACOSTADO, 1.2)
		t.revisar(c.apoyado == caso[1] and (not caso[1] or c.sobre == Cobijo.Sobre.SUELO), "acostado, %s" % ("se abre solo" if caso[1] else "no lleva patas"))
		if not caso[1]:
			continue
		t.revisar(_tocan(), "y las patas tocan el suelo")
		t.revisar(c.texto().ends_with("BÍPODE APOYADO"), "lo dice bajo el camuflaje")
		if Armeria.ARMAS[caso[0]].ranura == &"principal":
			o.bipode = &""
			juego.vestir()
			await t.esperar(0.5)
			t.revisar(not c.apoyado, "sin la pieza, no")
	# Se recoge solo
	_con(&"ametralladora")
	for que: String in ["se levanta", "salta", "camina"]:
		await _pone(aqui, frente, Jugador.Postura.ACOSTADO, 1.2)
		var estaba := c.apoyado
		match que:
			"se levanta": j.postura = Jugador.Postura.DE_PIE
			"salta": j.saltando = true
			"camina":
				for k in 40:
					j.velocity.x = 2.5
					j.move_and_slide()
					await t.physics_frame
		await t.esperar(0.05)
		var ya := c.apoyado
		j.saltando = false
		t.revisar(estaba and not ya, "si %s, se recoge" % que)
	# A rastras, a la velocidad de verdad, se recoge; al parar se abre donde quedaste
	await _pone(aqui, frente, Jugador.Postura.ACOSTADO, 1.2)
	var abierto := c.apoyado
	var iba := j.global_position
	var visto := 0
	juego.hud.palanca = Vector2(0, -0.5)
	for k in 90:
		await t.physics_frame
		if k > 20 and c.apoyado:
			visto += 1
	juego.hud.palanca = Vector2.ZERO
	var anduvo := Vector2(j.global_position.x - iba.x, j.global_position.z - iba.z).length()
	t.revisar(abierto and visto == 0 and anduvo > 0.2, "a rastras, con media palanca, va recogido (%.1f m en 1,5 s)" % anduvo)
	await t.esperar(1.2)
	t.revisar(c.apoyado and _tocan(), "y al parar se abre otra vez, en el sitio nuevo")
	# Lo que pesa: el equipo de siempre con cada arma larga y su mira más pesada, frente al límite para correr
	for id: StringName in [&"fusil_762", &"ametralladora", &"ametralladora_762"]:
		_con(id)
		var sin := juego.inventario.kilos()
		_con(id, Miras.X8)
		var con := juego.inventario.kilos()
		t.revisar(absf(con - sin - 0.66) < 0.001, "%s: %.1f kg, y %.1f con la 4-8; corre hasta %.0f" % [Armeria.ARMAS[id].nombre, sin, con, juego.inventario.limite()])
	_con(&"ametralladora")
	# Salta y se mueve menos
	var salto := {}
	for apoya: bool in [true, false]:
		var o := _con(&"ametralladora")
		await _pone(aqui, frente, Jugador.Postura.ACOSTADO, 1.2)
		if not apoya:
			c.apoyado = false
		j.golpe_retroceso = 0.0
		juego.recarga = 0.0
		o.balas = maxi(o.balas, 10)
		juego.disparar_apoyo(true)
		salto[apoya] = [j.golpe_retroceso, juego.abertura()]
		await t.esperar(0.5)
	t.revisar(salto[true][0] < salto[false][0] * 0.6 and salto[true][0] > 0.0, "sobre las patas salta %.4f y sin ellas %.4f" % [salto[true][0], salto[false][0]])
	# Cuántos rayos gasta
	await _pone(aqui, frente, Jugador.Postura.ACOSTADO, 1.0)
	var r0 := c.rayos
	await t.esperar(2.0)
	t.revisar(c.rayos - r0 <= 10, "apoyado gasta %.1f rayos por segundo" % ((c.rayos - r0) / 2.0))
	await _pone(aqui, frente, Jugador.Postura.DE_PIE, 1.0)
	r0 = c.rayos
	await t.esperar(2.0)
	t.revisar(c.rayos - r0 <= 50, "buscando de pie, %.1f" % ((c.rayos - r0) / 2.0))


func bipode_bordes() -> void:
	await _abrir()
	var j := juego.jugador
	j.set_physics_process(true)
	var c := juego.cobijo
	var aqui := j.global_position
	var va := Vector3(-60, aqui.y, 400) - aqui
	va.y = 0.0
	va = Vector3(0, 0, signf(va.z))
	var mira := aqui + va * 50.0
	for id: StringName in [&"ametralladora", &"rifle"]:
		_con(id)
		# Un muro bajo: se apoya a la altura que le toca a cada postura
		for caso: Array in [[1.25, Jugador.Postura.DE_PIE, true], [1.25, Jugador.Postura.AGACHADO, false], [0.75, Jugador.Postura.AGACHADO, true], [0.75, Jugador.Postura.DE_PIE, false], [2.2, Jugador.Postura.DE_PIE, false]]:
			var muro := _caja(aqui + va * 0.85 + Vector3(0, (caso[0] as float) * 0.5 - 0.5, 0), Vector3(3.0, (caso[0] as float) + 1.0, 0.35))
			await _pone(aqui, mira, caso[1], 1.1)
			var dice: String = ["de pie", "agachado", "acostado"][caso[1]]
			t.revisar(c.apoyado == caso[2] and (not caso[2] or c.sobre == Cobijo.Sobre.BORDE and absf(c.punto.y - aqui.y - (caso[0] as float)) < 0.06 and _tocan(0.05)), "%s, %s frente a un muro de %.2f m: %s" % [Armeria.ARMAS[id].nombre, dice, caso[0], "apoyado" if caso[2] else "no"])
			if caso[2]:
				var sobre := j.ojos().y - c.punto.y
				t.revisar(sobre > 0.12 and sobre < 0.50, "con los ojos %.2f m por encima" % sobre)
				juego.apuntar(true)
				await t.esperar(0.7)
				t.revisar(c.apoyado and not c.bloqueado, "apuntando sigue apoyado y el cañón libre")
				juego.apuntar(false)
				await t.esperar(0.3)
				j.guinada += PI
				await t.esperar(0.6)
				t.revisar(not c.apoyado, "de espaldas se recoge")
			muro.free()
		# Una ventana: pared abajo y arriba, con el hueco en medio
		var partes := [_caja(aqui + va * 0.85 + Vector3(0, 0.1, 0), Vector3(3.0, 1.9, 0.30)), _caja(aqui + va * 0.85 + Vector3(0, 2.6, 0), Vector3(3.0, 1.0, 0.30)), _caja(aqui + va * 0.85 + Vector3(1.1, 1.5, 0), Vector3(0.9, 3.0, 0.30)), _caja(aqui + va * 0.85 + Vector3(-1.1, 1.5, 0), Vector3(0.9, 3.0, 0.30))]
		await _pone(aqui, mira, Jugador.Postura.DE_PIE, 0.9)
		var de_pie := c.apoyado
		await _pone(aqui, mira, Jugador.Postura.AGACHADO, 0.9)
		t.revisar((de_pie or c.apoyado), "en una ventana de 1,05 m de repisa se apoya (%s)" % ("de pie" if de_pie else "agachado"))
		for s: Node in partes:
			s.free()
		# Una roca
		var roca := StaticBody3D.new()
		var f := CollisionShape3D.new()
		var e := SphereShape3D.new()
		e.radius = 0.95
		f.shape = e
		roca.add_child(f)
		roca.position = aqui + va * 1.05 + Vector3(0, 0.30, 0)
		juego.add_child(roca)
		await _pone(aqui - va * 0.1, mira, Jugador.Postura.DE_PIE, 0.9)
		de_pie = c.apoyado
		await _pone(aqui - va * 0.1, mira, Jugador.Postura.AGACHADO, 0.9)
		t.revisar(de_pie or (c.apoyado and _tocan(0.05)), "sobre una roca de 1,25 m también")
		roca.free()
	# Quitar lo que lo sostiene lo suelta
	_con(&"ametralladora")
	var bajo := _caja(aqui + va * 0.85 + Vector3(0, 0.125, 0), Vector3(3.0, 2.25, 0.35))
	await _pone(aqui, mira, Jugador.Postura.DE_PIE, 1.0)
	t.revisar(c.apoyado, "sobre el muro, abierto")
	for d: Array in [["caminando", -0.5], ["al trote", -1.0]]:
		j.guinada += PI * 0.5                 # de lado, a lo largo del muro
		j.global_position = aqui
		juego.hud.palanca = Vector2(0, d[1])
		await t.esperar(0.5)
		t.revisar(not c.apoyado, "%s a %.1f m/s, recogido" % [d[0], Vector2(j.velocity.x, j.velocity.z).length()])
		juego.hud.palanca = Vector2.ZERO
		await _pone(aqui, mira, Jugador.Postura.DE_PIE, 1.0)
		t.revisar(c.apoyado, "y al volver se abre")
	juego.hud.carrera = true
	await t.physics_frame
	await t.physics_frame
	t.revisar(not c.apoyado, "si corre, se recoge")
	juego.hud.carrera = false
	await t.esperar(1.0)
	var estaba := c.apoyado
	bajo.free()
	await t.esperar(0.6)
	t.revisar(estaba and not c.apoyado and j.alza == 0.0, "si el muro desaparece, se suelta y los ojos vuelven a su altura")


## Los mapas de verdad: acostado en cualquier parte, y las rocas que alcanzan la altura.
func bipode_mapas() -> void:
	for op: StringName in [&"despejar", &"nieve_puesto", &"selva_rio", &"escombros"]:
		await _abrir(op)
		_con(&"ametralladora")
		var j := juego.jugador
		j.set_physics_process(true)
		var c := juego.cobijo
		var m := juego.mundo
		var base := j.global_position
		var azar := RandomNumberGenerator.new()
		azar.seed = 38
		var son := 0
		var abre := 0
		for i in 14:
			var p := Vector2(base.x + azar.randf_range(-180, 180), base.z + azar.randf_range(-180, 180))
			if m.agua_en(p.x, p.y) if m.has_method(&"agua_en") else false:
				continue
			var lugar := Vector3(p.x, m.altura(p.x, p.y) + 0.05, p.y)
			await _pone(lugar, lugar + Vector3(azar.randf_range(-1, 1), 0, azar.randf_range(-1, 1)) * 30.0, Jugador.Postura.ACOSTADO, 0.8)
			if not j.is_on_floor() or j.en_el_agua() or j.get_floor_normal().y < 0.86:
				continue
			son += 1
			abre += 1 if c.apoyado and _tocan(0.08) else 0
		t.revisar(son >= 4 and abre >= son * 0.8, "%s: acostado se abre en %d de %d sitios" % [op, abre, son])
		# Las rocas con cuerpo
		var hay := 0
		var sirve := 0
		for f: CollisionShape3D in m.find_children("*", "CollisionShape3D", true, false):
			if not f.shape is SphereShape3D or hay >= 14:
				continue
			var r := (f.shape as SphereShape3D).radius
			var en := f.global_position
			var suelo := m.altura(en.x, en.z)
			var alto := en.y + r - suelo
			if alto < 0.72 or alto > 1.50 or Vector2(en.x - base.x, en.z - base.z).length() > 900.0:
				continue
			hay += 1
			var antes := sirve
			var nota := ""
			for k in 4:
				var ang := TAU * k / 4.0
				var de := en + Vector3(cos(ang), 0, sin(ang)) * (r + 0.42)
				de.y = m.altura(de.x, de.z) + 0.05
				await _pone(de, en, Jugador.Postura.DE_PIE if alto > 1.1 else Jugador.Postura.AGACHADO, 0.45)
				if c.apoyado and c.sobre == Cobijo.Sobre.BORDE:
					sirve += 1
					break
				nota += " [%.2f de la roca, pie %+.2f, rayo %s]" % [Vector2(j.global_position.x - en.x, j.global_position.z - en.z).length() - r, j.global_position.y - suelo, _bajo(en, j)]
			if sirve == antes:
				print("        roca de %.2f m, radio %.2f:%s" % [alto, r, nota])
		if hay > 0:
			t.revisar(sirve >= hay * 0.5, "%s: se apoya en %d de %d rocas de esa altura" % [op, sirve, hay])


func _bajo(en: Vector3, j: Jugador) -> String:
	var ojos := j.global_position + Vector3(0, Jugador.OJOS[j.postura], 0)
	var va := Vector3(en.x - ojos.x, 0, en.z - ojos.z).normalized()
	var s := ""
	for d: float in Cobijo.AL_FRENTE:
		var toca := juego.cobijo._rayo(ojos + va * d + Vector3(0, 0.06, 0), ojos + va * d - Vector3(0, 1.0, 0))
		s += "nada " if toca.is_empty() else "%.2f/%.2f " % [ojos.y - toca.position.y, toca.normal.y]
	return s


func _puntos(nodo: Node, hasta: Node3D) -> PackedVector3Array:
	var va := PackedVector3Array()
	var mallas: Array = nodo.find_children("*", "MeshInstance3D", true, false)
	if nodo is MeshInstance3D:
		mallas.append(nodo)
	for malla: MeshInstance3D in mallas:
		var en := Transform3D()
		var sube: Node = malla
		while sube != hasta and sube is Node3D:
			en = (sube as Node3D).transform * en
			sube = sube.get_parent()
		for s in malla.mesh.get_surface_count():
			va.append_array(en * (malla.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return va


## De la 0.38.1: las gafas salen del casco y la mira se sostiene en el riel, de cerca y de lejos.
func sin_flotar() -> void:
	var mundo := Node3D.new()
	juego.add_child(mundo)
	for casco: StringName in [&"casco", &"casco_ligero", &"casco_pesado", &"boonie"]:
		for como: StringName in [&"arriba", &"puestas"]:
			var o := Operador.new()
			mundo.add_child(o)
			o.rehacer(Operador.TRAJE.merged({&"cabeza": casco, &"gafas": como}, true))
			var solas := Node3D.new()
			mundo.add_child(solas)
			var m := Molde.new()
			o._gafas(m)
			m.en(solas)
			var suyas := _puntos(solas, solas)
			if not casco in Inventario.CON_MONTURA:
				t.revisar(suyas.is_empty(), "%s no lleva gafas" % casco)
			else:
				# El casco, en la pose de su modelo, igual que _tocado en reposo
				var a := Transform3D(Basis.from_scale(Vector3.ONE * 1.10), Vector3(0, 1.625, 0) + Operador.EN_LA_CABEZA)
				var frente := INF
				var suyo := o.soldado.find_child("casco", true, false) as MeshInstance3D
				for p in _puntos(suyo, suyo):
					if absf(p.x) < 0.03 and p.y > 1.74 and p.y < 1.81:
						frente = minf(frente, p.z)
				var atras := -INF
				for p in suyas:
					atras = maxf(atras, (a * p).z if absf((a * p).y - 1.775) < 0.03 else -INF)
				t.revisar(frente < 0.0 and atras >= frente, "%s, gafas %s: el soporte entra en el casco (%.1f mm)" % [casco, como, (atras - frente) * 1000.0])
			o.free()
			solas.free()
	for arma: StringName in [&"rifle", &"rifle_308", &"rifle_50", &"rifle_50_auto", &"rifle_tirador"]:
		for cual: StringName in [&"mira_525", &"mira_636", &"mira_110", &"mira_4", &"mira_8", &"punto_rojo", &"hierro"]:
			for fino: bool in [false, true]:
				var o := Operador.new()
				o.detallado = fino
				mundo.add_child(o)
				o.rehacer(Operador.TRAJE.merged({&"rifle": arma, &"mira": cual, &"montura": &"montura_34", &"larga": &"carabina"}, true))
				if not fino:
					o.aligerar()
				var nota := "%s con %s, %s" % [arma, cual, "en la base" if fino else "en la partida"]
				var anillas := o._rifle_modelo.find_child("montura", true, false) as MeshInstance3D
				if cual in [&"punto_rojo", &"hierro"]:
					t.revisar(anillas == null, nota + ": sin anillas vacías")
					o.free()
					continue
				var tubo: MeshInstance3D = null
				for que: StringName in MiraLigera.TUBO:
					if tubo == null:
						tubo = o._rifle_modelo.find_child(que, true, false)
				if anillas == null or tubo == null:
					t.revisar(false, nota + ": tiene mira y anillas")
					o.free()
					continue
				var de := INF
				var a := -INF
				for p in _puntos(anillas, anillas.get_parent()):
					de = minf(de, p.z)
					a = maxf(a, p.z)
				var bajo := INF
				for p in _puntos(tubo, tubo.get_parent()):
					if p.y > 0.13 and p.y < 0.27:
						bajo = minf(bajo, p.z)
				t.revisar(de <= 0.0403 and a >= bajo, "%s: las anillas van del riel (%.1f mm) al tubo (%.1f mm)" % [nota, de * 1000.0, bajo * 1000.0])
				var junto := anillas.visibility_range_end == 0.0 or (tubo.visibility_range_end > 0.0 and anillas.visibility_range_end >= tubo.visibility_range_end)
				if fino:
					t.revisar(junto and anillas.lod_bias >= 4.0, nota + ": no se deshacen al alejarse")
				else:
					t.revisar(junto and anillas.mesh is ArrayMesh and _puntos(anillas, anillas.get_parent()).size() > 100 and (RenderingServer.mesh_get_surface(anillas.mesh.get_rid(), 0).get("lods", []) as Array).is_empty(), nota + ": se ven tan lejos como la mira")
				o.free()
	mundo.free()


## De la 0.38.2: la diadema de las orejeras, pegada a lo que se lleve en la cabeza y sin atravesarlo.
func diadema() -> void:
	var mundo := Node3D.new()
	juego.add_child(mundo)
	var a := Transform3D(Basis.from_scale(Vector3.ONE * 1.10), Vector3(0, 1.625, 0) + Operador.EN_LA_CABEZA)
	for fino: bool in [false, true]:
		for que: Array in [[&"casco", &""], [&"casco_ligero", &""], [&"casco_pesado", &""], [&"", &""], [&"gorra", &""], [&"coleta", &""], [&"rizos", &""], [&"", &"gorra_negra"], [&"", &"pasamontanas"], [&"casco", &"pasamontanas"], [&"boonie", &""]]:
			var traje := Operador.TRAJE.merged({&"cabeza": que[0], &"bajo_casco": que[1], &"oidos": &""}, true)
			var sin := Operador.new()
			sin.detallado = fino
			mundo.add_child(sin)
			sin.rehacer(traje)
			var alto := -INF              # lo más alto que hay debajo de la cinta
			for pieza: StringName in [&"cabeza", &"pelo", &"casco", &"gorra", &"boonie"]:
				if sin.soldado.piezas.has(pieza):
					for p in _puntos(sin.soldado.piezas[pieza], sin.soldado.piezas[pieza]):
						if absf(p.z - Diadema.COPA.z) < 0.011:
							alto = maxf(alto, p.y + (0.008 if pieza == &"gorra" else 0.0))
			for p in _puntos(sin._tocado, sin._tocado):
				p = a * p
				if absf(p.z - Diadema.COPA.z) < 0.011:
					alto = maxf(alto, p.y)
			var con := Operador.new()
			con.detallado = fino
			mundo.add_child(con)
			var antes := Time.get_ticks_usec()
			con.rehacer(traje.merged({&"oidos": &"orejeras"}, true))
			var tarda := (Time.get_ticks_usec() - antes) / 1000.0
			var suya: ArrayMesh = Diadema._hechas[[fino, que[0], que[1], traje.get(&"cara", &""), traje.get(&"accesorio", &""), traje.get(&"lentes", false)]]
			var caja := suya.get_aabb()
			var nota := "%s %s%s" % [que[0] if que[0] != &"" else &"sin casco", que[1], ", en la base" if fino else ""]
			if que[0] == &"boonie":
				t.revisar(caja.end.y < 1.74 and caja.end.z > 0.05, "%s: pasa por la nuca, debajo del ala (%.0f ms)" % [nota, tarda])
			else:
				var libre := (caja.end.y - Diadema.GRUESO - alto) * 1000.0
				t.revisar(libre > 0.0 and libre < 9.0, "%s: la diadema queda a %.1f mm (%.0f ms)" % [nota, libre, tarda])
			sin.free()
			con.free()
	mundo.free()


## De la 0.38.2: el peso es la suma de lo que se ve, el desglose suma lo mismo y nada queda escondido al quitarse o romperse una prenda.
func peso() -> void:
	# El equipo de las capturas: el de Misión imposible sin una sola bala y con la mochila vacía
	var inv := Inventario.new()
	for c in inv.sitios():
		c.objetos.clear()
	for ranura: StringName in Imposible.PUESTO:
		if ranura != &"filo":
			(inv.get(ranura) as Contenedor).objetos.append(Objeto.nuevo(Imposible.PUESTO[ranura]))
	inv.ajustar_chaleco()
	for d: Array in [[inv.arnes, &"arnes"], [inv.colgada, &"colgada"]]:
		var o := Objeto.nuevo(Imposible.ARMAS[d[1]][0])
		o.montado = Imposible.ARMAS[d[1]][1]
		o.tiros.clear()
		if d[1] == &"arnes":
			o.mira = &"mira_525"
			o.montura = &"montura_34"
			o.bipode = &"bipode"
		(d[0] as Contenedor).objetos.append(o)
	var va := inv.desglose()
	print("        ", va)
	t.revisar(absf(inv.kilos() - 55.48) < 0.01, "el traje, las placas y las dos armas sin balas: %.2f kg" % inv.kilos())
	t.revisar(absf(va[&"armas"] - 24.03) < 0.01 and va[&"balas"] == 0.0 and absf(va[&"proteccion"] - 24.70) < 0.01 and absf(va[&"equipo"] - 6.75) < 0.01, "24,0 de armas, 24,7 de protección y 6,8 de equipo")
	inv.arnes.objetos[0].montado = &"cargador_50g"
	t.revisar(inv.kilos() < inv.limite(), "con el cargador de diez baja a %.1f kg y ya se corre" % inv.kilos())
	# Poner, quitar y romper al azar: lo que pesa se ve, y el desglose cuadra
	var azar := RandomNumberGenerator.new()
	azar.seed = 382
	var mal := {}
	var hechos := 0
	for vuelta in 24:
		inv = Inventario.new()
		inv.ropa = Vestuario.new()
		inv.almacen = Contenedor.new("Depósito", 12, 40) if vuelta % 3 != 0 else null
		for paso in 30:
			var ids := [&"blindado_explosivos", &"chaleco_ligero", &"porta_cuatro", &"porta_minimo", &"pechera_cuatro", &"mochila_expedicion", &"mochila_ligera", &"mochila_media", &"placa_compuesta", &"placa_acero", &"casco_pesado", &"tambor_50g", &"botella", &"caja_50"]
			var antes := inv.censo()
			match azar.randi_range(0, 3):
				0:
					var en: Contenedor = [inv.torso, inv.espaldar][azar.randi_range(0, 1)]
					if not en.objetos.is_empty() and inv.quitar_pieza(en, inv.almacen, Vector2i(-1, -1)):
						hechos += 1
						if inv.censo() != antes:
							mal["se pierde algo al quitar"] = true
				1:
					inv.guardar(Objeto.nuevo(ids[azar.randi_range(0, ids.size() - 1)]))
				2:
					var o := Objeto.nuevo(ids[azar.randi_range(0, 7)])
					if inv.almacen != null and inv.almacen.guardar(o):
						antes = inv.censo()
						hechos += 1 if inv.cambiar_pieza(o, inv.torso if o.dato("ranura") == &"chaleco" else inv.espaldar) else 0
						if inv.censo() != antes:
							mal["se pierde algo al cambiar"] = true
				3:
					if not inv.torso.objetos.is_empty() and azar.randf() < 0.3:
						inv.torso.objetos[0].estado = 0.0
						inv.quitar_rotas([] as Array[Objeto])
			for c in inv.sitios():
				if c.objetos.is_empty():
					continue
				if not c.sostiene():
					mal["placa sin chaleco que la sostenga"] = true
				for o in c.objetos:
					if c.ranura == &"" and not Rect2i(0, 0, c.ancho, c.alto).encloses(Rect2i(o.celda, o.medida())):
						mal["%s guarda algo fuera de la vista" % c.nombre] = true
			va = inv.desglose()
			if absf((va.values() as Array).reduce(func(a: float, b: float) -> float: return a + b, 0.0) - inv.kilos()) > 0.001:
				mal["el desglose no suma lo mismo"] = true
			var suma := 0.0
			for r in PantallaMochila.renglones_de_peso(inv):
				suma += r
			if absf(suma - snappedf(inv.kilos(), 0.1)) > 0.001:
				mal["los renglones redondeados no suman lo mismo"] = true
	t.revisar(mal.is_empty() and hechos > 60, "%d cambios de chaleco y mochila: nada escondido, nada perdido y el desglose cuadra %s" % [hechos, mal.keys()])


## De la 0.38.3: el pasamontañas va pegado a la cabeza y cabe debajo de todo, y ninguna máscara deja pasar la cara.
func cara() -> void:
	var mundo := Node3D.new()
	juego.add_child(mundo)
	var antes := Time.get_ticks_usec()
	Funda.campo()
	Funda.campo(true)
	var mide := (Time.get_ticks_usec() - antes) / 1000.0
	antes = Time.get_ticks_usec()
	var tela := Funda.pasamontanas()
	t.revisar(mide + (Time.get_ticks_usec() - antes) / 1000.0 < 900.0, "medir la cabeza %.0f ms y coser el pasamontañas %.0f ms, una sola vez" % [mide, (Time.get_ticks_usec() - antes) / 1000.0])
	var suyo := PackedVector3Array()
	for s in tela.get_surface_count():
		suyo.append_array(tela.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
	var alto := -INF
	for p in suyo:
		alto = maxf(alto, p.y)
	for fino: bool in [false, true]:
		for que: StringName in [&"casco", &"casco_ligero", &"casco_pesado", &"gorra", &"boonie", &"", &"coleta", &"rizos"]:
			for tipo: StringName in [&"pasamontanas", &"pasamontanas_a", &"pasamontanas_n"]:
				var o := Operador.new()
				o.detallado = fino
				mundo.add_child(o)
				o.rehacer(Operador.TRAJE.merged({&"cabeza": que, &"bajo_casco": tipo}, true))
				var bien := o.soldado.piezas.has(&"pasamontanas") and not o.soldado.piezas.has(&"pelo") and (o.soldado.piezas[&"pasamontanas"] as MeshInstance3D).skin != null
				var nota := "%s con %s%s" % [tipo, que if que != &"" else &"la cabeza sola", ", en la base" if fino else ""]
				var encima: MeshInstance3D = o.soldado.piezas.get(&"casco", o.soldado.piezas.get(que))
				if encima == null:
					if tipo == &"pasamontanas":
						t.revisar(bien and alto < 1.845, nota + ": sin pelo por fuera, llega a %.3f m" % alto)
					o.free()
					continue
				# Por vuelta y altura, lo de encima queda siempre más afuera que la tela
				var fuera := {}
				for s in encima.mesh.get_surface_count():
					for p in encima.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
						var k := _gajo(p)
						fuera[k] = maxf(fuera.get(k, 0.0), _lejos(p))
				var asoma := 0
				for p in suyo:
					var k := _gajo(p)
					if p.y > 1.785 and fuera.has(k) and _lejos(p) > (fuera[k] as float) + (0.008 if que == &"gorra" else 0.0):
						asoma += 1
				if tipo == &"pasamontanas" or asoma > 0 or not bien:
					t.revisar(bien and asoma == 0, "%s: no asoma por ningún lado (%d puntos)" % [nota, asoma])
				o.free()
	# Las máscaras: la cara entera queda detrás de la goma
	var a := Transform3D(Basis.from_scale(Vector3.ONE * 1.10), Vector3(0, 1.625, 0) + Operador.EN_LA_CABEZA)
	for cual: StringName in Prendas.MASCARAS:
		for bajo: StringName in [&"nada_bajo", &"pasamontanas"]:
			for fino: bool in [false, true]:
				var o := Operador.new()
				o.detallado = fino
				mundo.add_child(o)
				o.rehacer(Operador.TRAJE.merged({&"cabeza": &"casco", &"cara": cual, &"bajo_casco": bajo, &"oidos": &"auricular_pro"}, true))
				var goma := {}
				for p in _puntos(o._tocado, o._tocado):
					p = a * p
					var k := _gajo(p)
					goma[k] = maxf(goma.get(k, 0.0), _lejos(p))
				# Por arriba, la goma se mete debajo del casco
				var casco := {}
				for s in o.soldado.piezas[&"casco"].mesh.get_surface_count():
					for p in o.soldado.piezas[&"casco"].mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
						casco[_gajo(p)] = maxf(casco.get(_gajo(p), 0.0), _lejos(p))
				var choca := 0
				for p in _puntos(o._tocado, o._tocado):
					p = a * p
					if p.y > 1.762 and casco.has(_gajo(p)) and _lejos(p) > (casco[_gajo(p)] as float):
						choca += 1
				var sale := 0
				var mira := 0
				var cara_y: Array = [o.soldado.piezas[&"cabeza"].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], o.soldado.piezas[&"cabeza"].mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]]
				if bajo == &"pasamontanas":
					cara_y.append(suyo)
				for v: PackedVector3Array in cara_y:
					for p in v:
						if p.y > 1.605 and p.y < 1.752 and p.z < -0.085 and absf(p.x) < 0.07 and _gajo(p).y > -7:      # la papada, por debajo, queda libre
							mira += 1
							sale += 1 if _lejos(p) > (goma.get(_gajo(p), 0.0) as float) + 0.0005 else 0
				var orden := 0
				for s in o.soldado.piezas[&"auricular"].mesh.get_surface_count():
					var de: Array = o.soldado.piezas[&"auricular"].mesh.surface_get_arrays(s)
					for i: int in de[Mesh.ARRAY_INDEX]:
						var p: Vector3 = de[Mesh.ARRAY_VERTEX][i]
						orden += 1 if p.y > 1.60 and p.z < -0.066 else 0
				t.revisar(mira > 60 and sale == 0 and orden == 0 and choca == 0, "%s%s%s: %d puntos de la cara, %d por fuera; %d de la goma atraviesan el casco" % [cual, " sobre el pasamontañas" if bajo == &"pasamontanas" else "", ", en la base" if fino else "", mira, sale, choca])
				o.free()
	mundo.free()


func _gajo(p: Vector3) -> Vector2i:
	return Vector2i(roundi(atan2(p.x, -(p.z - Funda.EJE_Z)) / 0.12), roundi(atan2(p.y - 1.70, Vector2(p.x, p.z - Funda.EJE_Z).length()) / 0.12))


func _lejos(p: Vector3) -> float:
	return p.distance_to(Vector3(0, 1.70, Funda.EJE_Z))
