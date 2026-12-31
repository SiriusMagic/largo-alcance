class_name TreintaYDos
extends RefCounted
## Pruebas de la 0.32.0: los tres estados del agua y la casa de la orilla.

var t: Object           ## pruebas/probar.gd
var juego: Principal


func _init(de: Object) -> void:
	t = de


func _abrir(op: StringName, cambia := Callable()) -> void:
	await Diecinueve.new(t)._abrir(op, false, cambia)
	juego = t.juego
	juego.clima.fijo = true
	Ajustes.primera = true
	await t.esperar(0.3)


## El sitio del río con más de `minimo` metros de agua, cerca de esa z.
func _hondo(z: float, minimo := 1.6) -> Vector3:
	var mejor := Vector3.ZERO
	var tiene := 0.0
	for dz in range(-40, 41, 2):
		for dx in range(-8, 9, 2):
			var x := Selva.rio(z + dz) + dx
			var d := juego.mundo.nivel_del_agua(x, z + dz) - juego.mundo.altura(x, z + dz)
			if d > tiene:
				tiene = d
				mejor = Vector3(x, Selva.AGUA - 1.3, z + dz)
	t.revisar(tiene > minimo, "en z %d hay %.1f m de agua" % [z, tiene])
	return mejor


func _guardia(p: Vector3, mira: Vector3) -> Guardia:
	var g := juego.patrullas._nuevo(PackedVector2Array([Vector2(p.x, p.z)]), 900 + randi() % 90)
	juego.patrullas.add_child(g)
	g.global_position = Vector3(p.x, juego.mundo.altura(p.x, p.z), p.z)
	g.rotation.y = g._rumbo(mira)
	return g


## En tierra, semisumergido y sumergido: cuánto se te ve, se te oye y qué se puede hacer.
func agua() -> void:
	await _abrir(&"selva_rio")
	juego.patrullas.retirar()
	if is_instance_valid(juego.escuadra):
		juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
	var j := juego.jugador
	var n := juego.nado
	var en := _hondo(700.0)
	j.guinada = 0.0
	t._poner_en(en)
	await t.esperar(1.5)
	t.revisar(n.estado == Nado.SEMI and absf(j.ojos().y - (Selva.AGUA + Nado.ASOMA)) < 0.06, "en lo hondo flotas: los ojos quedan %.2f m sobre el agua" % (j.ojos().y - Selva.AGUA))
	var quieto := juego.vida.alcance_ruido()
	juego.hud.palanca = Vector2(0, -0.55)
	await t.esperar(1.5)
	var lento := juego.vida.alcance_ruido()
	var va := Vector2(j.velocity.x, j.velocity.z).length()
	t.revisar(quieto <= 3.2 and lento <= 5.1 and va > 0.4 and va < 1.3, "despacio: %.1f m/s y te oyen a %.1f m (quieto, %.1f)" % [va, lento, quieto])
	juego.hud.palanca = Vector2(0, -1)
	await t.esperar(1.5)
	va = Vector2(j.velocity.x, j.velocity.z).length()
	var fuerte := juego.vida.alcance_ruido()
	t.revisar(fuerte > 14.0 and fuerte <= 20.0, "chapoteando: %.1f m/s y te oyen a %.1f m" % [va, fuerte])
	juego.hud.palanca = Vector2.ZERO
	await t.esperar(1.0)
	var visto := juego.exposicion.camuflaje
	t.revisar(n.bono() >= 0.44 and n.bono() <= 0.61 and visto > 0.6, "de día el agua suma %.2f y quedas %d %% oculto" % [n.bono(), roundi(visto * 100)])
	juego.exposicion.luz = 0.05
	t.revisar(absf(n.bono() - 0.60) < 0.01, "a oscuras suma 0,60")
	j.saltar()
	juego.saltar()
	t.revisar(n.estado == Nado.SEMI, "en el agua no se salta")
	# Un guardia en la orilla
	var orilla := n.orilla_cerca(j.global_position)
	t.revisar(orilla.distance_to(j.global_position) < 40.0, "la orilla más cercana está a %d m" % orilla.distance_to(j.global_position))
	var g := _guardia(orilla + (orilla - j.global_position).normalized() * 5.0, j.global_position)
	var semi := g._limite(0.0)
	juego._al_tocar(&"sumergirse")
	await t.esperar(1.2)
	t.revisar(n.bajo_el_agua() and j.ojos().y < Selva.AGUA - 0.4, "SUMERGIRSE te lleva abajo: los ojos a %.2f m" % (Selva.AGUA - j.ojos().y))
	t.revisar(g._limite(0.0) == 3.0 and juego.vida.alcance_ruido() < 0.5 and semi > 20.0, "sumergido te ven a 3 m y no se te oye (a flote, a %d m)" % semi)
	t.revisar(juego.exposicion.camuflaje >= 0.94, "camuflaje %.2f" % juego.exposicion.camuflaje)
	var antes := juego.disparos
	juego._al_tocar(&"fuego")
	juego.disparar()
	juego._al_tocar(&"mira")
	await t.esperar(0.3)
	t.revisar(juego.disparos == antes and not juego.apunta_ya(), "abajo no se dispara ni se apunta")
	var niebla: float = (juego.get_node(^"Ambiente") as WorldEnvironment).environment.fog_density
	t.revisar(niebla > 0.1, "abajo se ve turbio")
	n.aire = 0.03
	await t.esperar(2.0)
	t.revisar(n.estado == Nado.SEMI and n.aire < 0.4, "sin aire sales a flote")
	niebla = (juego.get_node(^"Ambiente") as WorldEnvironment).environment.fog_density
	t.revisar(niebla < 0.05, "y afuera la vista vuelve a ser la de siempre")
	await t.esperar(10.5)
	t.revisar(n.aire > 0.99, "en 10 s recuperas el aire")
	# Salir caminando
	j.guinada = atan2(-(orilla.x - j.global_position.x), -(orilla.z - j.global_position.z))
	g.queue_free()
	juego.patrullas.guardias.clear()
	juego.hud.palanca = Vector2(0, -1)
	for i in 60:
		await t.esperar(0.5)
		if n.estado == Nado.TIERRA and j.is_on_floor():
			break
	juego.hud.palanca = Vector2.ZERO
	t.revisar(n.estado == Nado.TIERRA and j.is_on_floor(), "nadando hacia la orilla sales caminando")
	t.revisar(juego.vida.por_el_agua < 0.0, "y tus pasos vuelven a sonar como siempre")


## Disparar desde el agua y hundirse antes de 1,5 s: buscan en la orilla, sin dar la alarma.
func ventana() -> void:
	for caso: Array in [[true, true], [true, false], [false, true]]:
		await _abrir(&"selva_rio")
		juego.patrullas.retirar()
		if is_instance_valid(juego.escuadra):
			juego.escuadra.process_mode = Node.PROCESS_MODE_DISABLED
		var j := juego.jugador
		var n := juego.nado
		t._poner_en(_hondo(700.0))
		await t.esperar(1.2)
		juego.inventario.puesto.boca = &"supresor" if caso[0] else &""
		var orilla := n.orilla_cerca(j.global_position)
		var a := orilla + (orilla - j.global_position).normalized() * 4.0
		var g := _guardia(a, j.global_position)
		var g2 := _guardia(a + Vector3(3, 0, 6), a + Vector3(60, 0, 60))
		j.cabeceo = 0.6
		juego.empunar_la_de_mira()
		await t.esperar(1.6)
		for q: Guardia in [g, g2]:
			q.sospecha = 0.0
			q._pasar(Guardia.Estado.PATRULLA)
		juego.descubierto = false
		juego.disparar()
		await t.esperar(0.4)
		if caso[1]:
			juego._al_tocar(&"sumergirse")
		await t.esperar(2.4)
		var estados := [g.estado, g2.estado]
		if caso[0] and caso[1]:
			t.revisar(n.bajo_el_agua() and not juego.descubierto and estados == [Guardia.Estado.SOSPECHA, Guardia.Estado.SOSPECHA], "con silenciador y hundido a tiempo: sospechan, sin alarma %s" % [estados])
			t.revisar(g.ultimo.distance_to(orilla) < 3.0, "y creen que estabas en la orilla (a %.1f m de ella)" % g.ultimo.distance_to(orilla))
			await t.esperar(6.0)
			t.revisar(not juego.descubierto and g.global_position.distance_to(orilla) < 6.0, "van a mirar ahí")
		elif caso[0]:
			t.revisar(juego.descubierto, "si te quedas a flote delante de él, te descubre")
		else:
			t.revisar(juego.descubierto or estados.has(Guardia.Estado.BUSCA) or estados.has(Guardia.Estado.ALERTA), "sin silenciador no hay engaño %s" % [estados])


# --- La casa de la orilla ------------------------------------------------------------------------------

func _casa(calor := false) -> Orilla:
	Orilla.semilla = 7
	await _abrir(&"orilla", func(c: Campana) -> void: c.minutos = 1440 + 90)
	Orilla.semilla = 0
	if calor:
		juego.inventario.clip.objetos.clear()
		juego.inventario.clip.poner(Objeto.nuevo(&"clip_termico"), Vector2i.ZERO)
	return juego.encargo as Orilla


func _al_rio(z := 1010.0, lado := -9.0) -> void:
	t._poner_en(Vector3(Selva.rio(z) + lado, Selva.AGUA - 1.35, z))
	await t.esperar(1.0)


## Quieto frente a una ventana, con el cuerpo donde se quiera.
func _parar(v: Huesped, p: Vector2) -> void:
	v._en = 1
	v._meta = 1
	v._paciencia = 999.0
	var q: Vector2 = (juego.encargo as Orilla).quinta.planta(p)
	v._poner_en(q)


func _apunta(p: Vector3) -> void:
	for i in 4:
		juego.jugador.mirar_a(p)
		await t.esperar(0.1)


## El terreno, la casa, quiénes están y por dónde andan.
func ribera() -> void:
	var o := await _casa()
	var j := juego.jugador
	var m := juego.mundo
	t.revisar(juego.nado.estado == Nado.SEMI and Vector2(j.global_position.x, j.global_position.z).distance_to(Selva.LLEGADA) < 4.0, "empiezas flotando en el río, a %d m de la casa" % o.lejos_de(Selva.QUINTA))
	t.revisar(not is_instance_valid(juego.escuadra) or juego.escuadra.gente.is_empty(), "vas solo")
	t.revisar(juego.campana.es_noche() and not is_instance_valid(juego.insercion), "es de noche y sin helicóptero")
	var menos := INF
	for z in range(int(Selva.BOTE.y), int(Selva.LLEGADA.y), 4):
		menos = minf(menos, Selva.AGUA - m.altura(Selva.rio(z), z))
	t.revisar(menos > Nado.NADA_DESDE + 0.6, "el río se nada entero (lo menos hondo, %.1f m)" % menos)
	var dentro := 0
	for g in juego.patrullas.guardias:
		var p := g.global_position
		if o.quinta.adentro(p):
			dentro += 1
		t.revisar(p.y > Selva.AGUA - 0.6, "guardia en %s sobre firme" % p.snapped(Vector3.ONE)) if p.y <= Selva.AGUA - 0.6 else null
	t.revisar(juego.patrullas.guardias.size() == 10 and dentro == 2, "%d guardias, %d adentro" % [juego.patrullas.guardias.size(), dentro])
	t.revisar(o.quinta.adentro(o.blanco.global_position) and o.quinta.adentro(o.cocinero.global_position), "él y el cocinero están en la casa")
	# Un rato de rutina: nadie cruza paredes ni cae del muelle, y él pasa por la ventana
	var asoma := 0
	var fuera := 0
	var mojados := 0
	var visto := false
	var espacio := juego.get_world_3d().direct_space_state
	var ojo := Vector3(Selva.rio(1010.0) - 9.0, Selva.AGUA + 0.2, 1010.0)
	for i in 360:
		await t.esperar(0.25)
		if not o.quinta.adentro(o.blanco.global_position) or not o.quinta.adentro(o.cocinero.global_position):
			fuera += 1
		for g in juego.patrullas.guardias:
			if g.global_position.y < Selva.AGUA - 0.5:
				mojados += 1
		var q := PhysicsRayQueryParameters3D.create(ojo, o.blanco.centro(), 1)
		q.exclude = o.quinta.cristales.map(func(c: Cristal) -> RID: return c.get_rid())
		if espacio.intersect_ray(q).is_empty():
			asoma += 1
			if espacio.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, o.blanco.centro(), 1)).is_empty():
				visto = true
	t.revisar(fuera == 0 and mojados == 0, "en 90 s nadie atraviesa paredes ni cae al agua (%d, %d)" % [fuera, mojados])
	t.revisar(asoma > 60 and asoma < 340 and not visto, "desde el río queda detrás del vidrio %d %% del tiempo" % (asoma * 100 / 360))
	t.revisar(not juego.descubierto, "a flote y lejos nadie te descubre")
	# Los mapas la conocen
	t.revisar(Operaciones.salida(&"orilla") == "bote", "la salida es el bote")


## El vidrio: tapa a simple vista, la térmica lo cruza, avisa la línea libre y se rompe de un tiro.
func vidrio_casa() -> void:
	var o := await _casa(true)
	juego.patrullas.retirar()
	await _al_rio()
	_parar(o.blanco, Vector2(3.1, 2.7))
	_parar(o.cocinero, Vector2(-5.0, 1.8))
	juego.apuntar(true)
	await t.esperar(1.0)
	await _apunta(o.blanco.centro())
	var c := o.quinta.cristales[1]
	t.revisar(is_equal_approx(c._material.get_shader_parameter("velo") if c._material.get_shader_parameter("velo") != null else Cristal.TAPA, Cristal.TAPA), "a simple vista el vidrio tapa")
	t.revisar(o.linea == Orilla.Linea.LIBRE, "con él en la cruz y vidrio de por medio: línea libre")
	juego._al_tocar(&"gafas")
	await t.esperar(0.6)
	t.revisar(juego.termica() and is_equal_approx(c._material.get_shader_parameter("velo"), Cristal.CON_CALOR), "con la térmica se ve a través")
	_parar(o.blanco, Vector2(-5.2, 2.2))
	await t.esperar(0.2)
	await _apunta(o.blanco.centro())
	t.revisar(o.linea == Orilla.Linea.TAPADA, "en el cuarto lo tapa la pared")
	await _apunta(o.quinta.to_global(Vector3(3.0, 1.2, 0)))
	t.revisar(o.linea == Orilla.Linea.NADA, "sin nadie en la cruz no dice nada")
	# La bala de verdad
	_parar(o.blanco, Vector2(3.1, 2.7))
	juego.inventario.puesto.boca = &"supresor"
	await t.esperar(0.3)
	juego.empunar_la_de_mira()
	await _apunta(o.blanco.centro())
	juego.disparar()
	await t.esperar(1.2)
	t.revisar(not c.entero and c._forma.disabled, "el tiro rompe el vidrio")
	t.revisar(not o.blanco.en_pie, "y la bala sigue y lo alcanza")
	t.revisar(o.donde_se_rompio().distance_to(c.global_position) < 3.0, "se recuerda dónde se rompió")
	t.revisar(o.cocinero.en_panico and o.cocinero.en_pie, "el cocinero se asusta y sigue vivo")


## Como se pide: llegar por el agua, un tiro con silenciador, hundirse, y salir en el bote.
func orilla() -> void:
	var o := await _casa(true)
	juego.inventario.puesto.boca = &"supresor"
	await _al_rio()
	juego.empunar_la_de_mira()
	_parar(o.blanco, Vector2(3.1, 2.7))
	juego.apuntar(true)
	await t.esperar(1.0)
	await _apunta(o.blanco.centro())
	t.revisar(not juego.descubierto, "frente a la casa, a flote, nadie te ve")
	for g in juego.patrullas.guardias:
		print("        a %d m, te ve a %d m, sospecha %d" % [g.global_position.distance_to(juego.jugador.global_position), g._limite(0.0), g.sospecha])
	juego.disparar()
	await t.esperar(0.5)
	juego._al_tocar(&"sumergirse")
	await t.esperar(3.0)
	t.revisar(not o.blanco.en_pie and juego.nado.bajo_el_agua(), "un tiro, y abajo del agua")
	var sospechan := juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.sospecha > 35.0)
	var alarmados := juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.estado == Guardia.Estado.ALERTA)
	t.revisar(not juego.descubierto and sospechan.size() >= 2 and alarmados.is_empty(), "%d sospechan, %d en alarma" % [sospechan.size(), alarmados.size()])
	var cerca := sospechan.filter(func(g: Guardia) -> bool: return g.ultimo.distance_to(o.donde_se_rompio()) < 12.0 or g.ultimo.y > Selva.AGUA - 1.2 and juego.mundo.altura(g.ultimo.x, g.ultimo.z) > Selva.AGUA - 0.7)
	t.revisar(cerca.size() == sospechan.size(), "miran la ventana o la orilla, no donde estás (%d de %d)" % [cerca.size(), sospechan.size()])
	t.revisar(Operaciones.cumplida(&"orilla", juego), "objetivo cumplido")
	t.revisar(juego.paso_de_salida() == &"", "lejos del bote no hay con qué irse")
	t.revisar(o.guia().contains("bote"), "te dice: %s" % o.guia())
	# Río abajo, buceando y saliendo a respirar
	juego.jugador.mirar_a(Vector3(Selva.rio(960.0), Selva.AGUA - 0.5, 960.0))
	juego.hud.palanca = Vector2(0, -1)
	await t.esperar(12.0)
	t.revisar(not juego.descubierto, "buceando te alejas sin que te vean (a %d m)" % o.lejos_de(Selva.QUINTA))
	juego.hud.palanca = Vector2.ZERO
	t._poner_en(o.bote.global_position + Vector3(2.0, -1.2, 0))
	if juego.nado.bajo_el_agua():
		juego._al_tocar(&"sumergirse")
	await t.esperar(1.5)
	t.revisar(juego.paso_de_salida() == &"bote", "junto al bote sale SUBIR AL BOTE")
	var paga := o.parte_del_pago()
	t.revisar(is_equal_approx(paga, 1.0), "sin que te descubran paga completo")


## Lo que puede salir mal: se esconde y sale por atrás, escapa, o le das al cocinero.
func orilla_mal() -> void:
	var o := await _casa()
	juego.patrullas.retirar()
	await _al_rio()
	_parar(o.blanco, Vector2(-1.1, 2.6))
	juego.empunar_la_de_mira()
	juego.apuntar(true)
	await t.esperar(1.0)
	await _apunta(o.quinta.to_global(Vector3(3.6, 1.6, 4.4)))
	juego.disparar()
	await t.esperar(1.6)
	t.revisar(o.alarma and o.blanco.en_pie and o.blanco.en_panico, "un tiro fallado al vidrio lo alarma")
	var cuarto := false
	var cruza := false
	var ventana := 0.0
	for i in 240:
		await t.esperar(0.25)
		cuarto = cuarto or o.blanco.en_el_cuarto()
		if o.blanco.saliendo():
			cruza = true
			ventana += 0.25
		if o.blanco.hace == Vecino.Hace.SUBIDO:
			break
	t.revisar(cuarto and cruza and o.blanco.hace == Vecino.Hace.SUBIDO, "se esconde, sale (%.1f s a la vista de quien lo espere) y sube a la camioneta" % ventana)
	o.camioneta.motor = 0.0
	await t.esperar(4.0)
	t.revisar(o.blanco.hace == Vecino.Hace.CORRE and o.blanco.visible, "sin motor sigue a pie (%s)" % Vecino.Hace.keys()[o.blanco.hace])
	for i in 400:
		await t.esperar(0.25)
		if o.fallo != &"":
			break
	t.revisar(o.fallo == &"escapo", "si nadie lo para, escapa (%s)" % o.fallo)
	t.revisar(o.por_que_fallo().size() == 2, "y la hoja dice por qué")
	o = await _casa()
	await _al_rio()
	TreintaYDos._bala(juego, o.cocinero)
	await t.esperar(0.3)
	t.revisar(o.fallo == &"civil", "darle al cocinero falla la misión")
	await t.esperar(3.0)
	t.revisar(juego.hud.hoja != &"", "y sale la hoja (%s)" % juego.hud.hoja)


static func _bala(juego_: Principal, v: Vecino) -> void:
	var bala := Bala.new()
	bala.origen = juego_.jugador.ojos()
	bala.tipo = juego_.inventario.cargado(&"rifle").tiros.back()
	bala.arma = &"rifle"
	juego_._al_chocar(bala, v.centro(), Vector3.BACK, v._cuerpo, "")
	bala.free()


## Subir al bote y volver a la base con el pago.
func bote() -> void:
	var o := await _casa()
	juego.patrullas.retirar()
	var tenia := juego.campana.presupuesto
	t._poner_en(o.bote.global_position + Vector3(2.0, -1.2, 0))
	await t.esperar(1.2)
	t.revisar(juego.paso_de_salida() == &"", "sin cumplir, el bote no sale")
	for k in 3:
		if o.blanco.en_pie:
			TreintaYDos._bala(juego, o.blanco)
	await t.esperar(1.0)
	t.revisar(not o.blanco.en_pie and juego.paso_de_salida() == &"bote", "cumplido, aparece SUBIR AL BOTE")
	juego._al_tocar(&"bote")
	var campana := juego.campana
	for i in 60:
		await t.cuadros(10)
		if Principal.en_base:
			break
	t.revisar(Principal.en_base, "vuelves a la base")
	t.revisar(campana.presupuesto > tenia and campana.informe.cumplida, "y cobras (%d más)" % (campana.presupuesto - tenia))
	await t.esperar(1.0)
