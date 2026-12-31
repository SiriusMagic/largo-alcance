class_name Veintidos
extends RefCounted
## Pruebas de la 0.22.0: apuntar en primera persona, vida de los enemigos, munición, placas, faltas de los paquetes, personajes y voces.

var t: Object           ## pruebas/probar.gd
var juego: Principal


func _init(de: Object) -> void:
	t = de
	juego = t.juego


func _abrir(operacion: StringName, base := false, cambia := Callable()) -> void:
	await Diecinueve.new(t)._abrir(operacion, base, cambia)
	juego = t.juego


# --- Mira -------------------------------------------------------------------------------------------

func mira() -> void:
	await _abrir(&"despejar", false, func(c: Campana) -> void: c.dificultad = 1)
	for g in juego.patrullas.guardias:
		g.set_physics_process(false)
		g.position.y -= 400.0
	juego.patrullas.set_physics_process(false)
	var h := juego.hud
	var antes := {}
	for id: StringName in [&"fuego", &"mira", &"palanca", &"correr", &"recargar_mano", &"agacharse"]:
		if h._botones.has(id):
			antes[id] = h._botones[id]
	juego.apuntar(true)
	await t.esperar(0.8)
	t.revisar(juego.jugador.con_lente() and juego.jugador.en_mano.visible and juego.jugador.en_mano.nodo_puesto() != null, "con la mira puesta se ven el arma y las manos")
	t.revisar(antes.size() >= 3 and antes.keys().all(func(id: StringName) -> bool: return h._botones.has(id) and (h._botones[id] as Rect2).is_equal_approx(antes[id])), "los botones siguen donde estaban: %s" % [antes.keys()])
	var donde := juego.jugador.global_position
	h.palanca = Vector2(0, -1)
	for i in 90:
		h.palanca = Vector2(0, -1)
		await t.physics_frame
	t.revisar(juego.jugador.con_lente() and juego.jugador.global_position.distance_to(donde) > 1.0, "se camina sin soltar la mira: %.1f m" % juego.jugador.global_position.distance_to(donde))
	juego.apuntar(false)
	await t.esperar(0.4)
	t.revisar(not juego.jugador.con_lente(), "y se suelta")


# --- Vida de los enemigos ------------------------------------------------------------------------------

func _uno(rol := &"fusilero") -> Guardia:
	var g: Guardia = juego.patrullas.guardias.filter(func(x: Guardia) -> bool: return x.en_pie and not x.es_jefe)[0]
	g.placa = false
	g.rol = rol
	g.pierna_mal = false
	g.brazo_mal = false
	g.moral = 1.0
	return g


func vida() -> void:
	await _abrir(&"despejar", false, func(c: Campana) -> void: c.dificultad = 1)
	juego.patrullas.set_physics_process(false)
	for g in juego.patrullas.guardias:
		g.set_physics_process(false)
	for zona: StringName in [&"torso", &"cuello", &"cabeza"]:
		var g := _uno()
		t.revisar(g.recibir_bala(zona, 100.0, true).cayo and not g.en_pie, "rifle de precisión %s: cae al primero" % Guardia.DONDE[zona])
	for zona: StringName in [&"brazo", &"pierna"]:
		var g := _uno()
		var r := g.recibir_bala(zona, 100.0, true)
		t.revisar(not r.cayo and g.en_pie and g.vida < g.vida_llena, "rifle de precisión %s: queda herido" % Guardia.DONDE[zona])
	var malas: Array = []
	var golpes := {}
	for id: StringName in Armeria.ARMAS:
		if not Armeria.ARMAS[id].has("fuerza") or (Armeria.ARMAS[id].ranura == &"principal" and Armeria.de_cerrojo(id)):
			continue
		for zona: StringName in Guardia.ZONAS:
			var g := _uno()
			g.vida = g.vida_llena
			var dano := (Armeria.ARMAS[id].fuerza as float) * 100.0 * (9.0 if Armeria.clase(id) == &"escopeta" else 1.0)
			if g.recibir_bala(zona, dano).cayo:
				malas.append([id, zona])
			golpes[zona] = g.vida
	t.revisar(malas.is_empty(), "ninguna otra arma tumba de un tiro, ni a la cabeza: %s" % [malas])
	var g := _uno()
	var n := 0
	while g.en_pie and n < 20:
		g.recibir_bala(&"torso", 50.0)
		n += 1
	var h := _uno()
	var m := 0
	while h.en_pie and m < 20:
		h.recibir_bala(&"cabeza", 50.0)
		m += 1
	var p := _uno()
	var k := 0
	while p.en_pie and k < 20:
		p.recibir_bala(&"pierna", 50.0)
		k += 1
	t.revisar(m >= 2 and m <= n and n < k and k <= 6, "con la carabina: %d a la cabeza, %d al torso, %d a la pierna" % [m, n, k])
	t.revisar(p.pierna_mal, "y el de la pierna quedó cojo")
	var lider := _uno(&"lider")
	var soldado_lleno := _uno().vida_llena
	lider.rol = &"lider"
	var lleno := lider.vida_llena
	lider.es_jefe = true
	t.revisar(lider.vida_llena > lleno and lleno > 100.0, "el líder aguanta %d y el jefe %d; los demás, 100" % [lleno, lider.vida_llena])
	lider.es_jefe = false
	juego.campana.dificultad = 3
	var duro := _uno()
	t.revisar(duro.vida_llena > 130.0, "en Ranger aguantan más: %d" % duro.vida_llena)
	juego.campana.dificultad = 1
	# La bala de verdad: la carabina a corta distancia
	var ve := _uno()
	juego.hud.dio(Hud.Dio.HERIDO)
	juego._golpear_guardia(ve, 0.5, &"torso", 40, false)
	t.revisar(ve.en_pie and "erido" in juego.hud.aviso, "te dice que quedó herido y dónde: «%s»" % juego.hud.aviso)
	while ve.en_pie:
		juego._golpear_guardia(ve, 0.5, &"torso", 40, false)
	t.revisar(not ve.en_pie and "abatido" in juego.hud.aviso, "y cuando cae: «%s»" % juego.hud.aviso)


# --- Munición ---------------------------------------------------------------------------------------------

func cargar_armas() -> void:
	await _abrir(&"practica", true)
	var b := juego.base
	var c := Principal.campana
	var inv := juego.inventario
	c.presupuesto = 5000
	var a := inv.cargado(&"rifle")
	var antes := inv.censo()
	inv.vaciar_cargador(a)
	t.revisar(a.balas == 0, "el rifle vacío")
	b.ir(&"armero")
	b.ver_arma(a)
	await t.cuadros(3)
	t.revisar(b._botones.has(&"municion"), "en la armería hay botón de munición: %s" % b.texto_municion(a))
	b._tocar(&"municion")
	t.revisar(a.balas == a.caben() and c.presupuesto == 5000 and inv.censo() == antes, "lo llena con lo que ya tienes, gratis y sin perder nada")
	var p := inv.cargado(&"pistola")
	p.tiros.clear()
	b.ir(&"personaje")
	await t.cuadros(3)
	t.revisar(b._botones.has(&"cargar_pistola"), "la casilla de la pistola vacía tiene CARGAR")
	b._tocar(&"cargar_pistola")
	t.revisar(p.balas == p.caben(), "y la llena: %d de %d" % [p.balas, p.caben()])
	# Sin nada en el depósito: se compra
	for o in inv.a_mano():
		if o.tipo_de_caja() in a.acepta() or o.entra_en(a.id):
			inv.contenedor_de(o).quitar(o)
	a.tiros.clear()
	var vale: int = Dotacion.municion_de(c, a).vale
	b.agregar_municion(a)
	t.revisar(a.balas == a.caben() and c.presupuesto == 5000 - vale, "sin balas guardadas las compra por %d y carga" % vale)
	c.presupuesto = 0
	a.tiros.clear()
	for o in inv.a_mano():
		if o.tipo_de_caja() in a.acepta():
			inv.contenedor_de(o).quitar(o)
	b.agregar_municion(a)
	t.revisar(a.balas == 0 and "alcanza" in b._aviso, "sin dinero lo dice y no regala")
	c.presupuesto = 5000
	c.comprar(Objeto.BALAS[a.acepta()[0]].caja)
	b._tocar(&"rellenar")
	t.revisar(a.balas == a.caben(), "Rellenar también carga el arma")


# --- Placas ----------------------------------------------------------------------------------------------------

func placas() -> void:
	await _abrir(&"practica", true)
	var b := juego.base
	var c := Principal.campana
	var inv := juego.inventario
	var cuantas := func() -> int: return (inv.a_mano() + inv.frente.objetos + inv.espalda.objetos + inv.costado_izq.objetos + inv.costado_der.objetos).filter(func(o: Objeto) -> bool: return o.dato("ranura") == &"placa").size()
	var eran: int = cuantas.call()
	t.revisar(not inv.frente.objetos.is_empty() and not inv.espalda.objetos.is_empty(), "con el chaleco, dos placas puestas")
	b.ir(&"personaje")
	t.revisar(b.al_deposito(inv.torso.objetos[0]), "te quitas el chaleco")
	t.revisar(inv.frente.objetos.is_empty() and inv.espalda.objetos.is_empty() and cuantas.call() == eran, "las placas salen con él y siguen en el depósito: %d de %d" % [cuantas.call(), eran])
	var placa: Objeto = c.deposito.todo().filter(func(o: Objeto) -> bool: return o.dato("ranura") == &"placa")[0]
	t.revisar(not b.equipar(placa, &"armadura") and "chaleco" in b._aviso, "sin chaleco no se ponen, y lo dice: «%s»" % b._aviso)
	b._equipar_recomendado(&"valle")
	t.revisar(not inv.torso.objetos.is_empty() and not inv.frente.objetos.is_empty() and not inv.espalda.objetos.is_empty(), "lo recomendado pone primero el chaleco y después las placas")
	# Una partida vieja que se guardó con placas y sin chaleco
	c.deposito.guardar(inv.torso.objetos[0])
	inv.torso.objetos.clear()
	eran = cuantas.call()
	var otra := Campana.de_texto(c.a_texto())
	var o_inv := otra.inventario
	var hay := (o_inv.todo() + otra.deposito.todo() + o_inv.frente.objetos + o_inv.espalda.objetos).filter(func(o: Objeto) -> bool: return o.dato("ranura") == &"placa").size()
	t.revisar(o_inv.frente.objetos.is_empty() and hay == eran, "una partida de antes las pasa al depósito sin perder ninguna: %d de %d" % [hay, eran])


# --- Lo que falta --------------------------------------------------------------------------------------------------

func faltas() -> void:
	await _abrir(&"practica", true)
	var b := juego.base
	var c := Principal.campana
	var inv := juego.inventario
	c.presupuesto = 20000
	b.ir(&"personaje", &"paquetes")
	b._tocar(&"guardar_kit")
	b._tocar(&"kit_0")
	t.revisar(b.modal == &"" and "Equipado" in b._aviso, "un paquete completo se equipa de una vez")
	var saca := [&"venda", &"torniquete"]
	for o in inv.a_mano():
		if o.id in saca:
			inv.contenedor_de(o).quitar(o)
	var texto := c.a_texto()
	b._tocar(&"kit_0")
	await t.cuadros(3)
	t.revisar(b.modal == &"faltas" and c.a_texto() == texto, "si falta algo, lo enseña antes de tocar nada")
	var filas: Array = b._paquete.filas
	t.revisar(filas.size() == 2 and filas.all(func(f: Dictionary) -> bool: return f.id in saca and f.vale > 0 and f.n > 0) and b._paquete.total == filas[0].vale + filas[1].vale, "con cantidad, precio y total: %s" % [filas.map(func(f: Dictionary) -> Array: return [f.nombre, f.n, f.vale])])
	b._tocar(&"cerrar_modal")
	t.revisar(b.modal == &"" and c.a_texto() == texto, "cancelar deja todo igual")
	b._tocar(&"kit_0")
	b._tocar(&"faltas_sin")
	t.revisar(b.modal == &"" and "sin 2" in b._aviso and c.presupuesto == 20000, "seguir sin eso: «%s»" % b._aviso)
	b._tocar(&"kit_0")
	var vale: int = b._paquete.total
	b._tocar(&"faltas_comprar")
	t.revisar(c.falta(c.kits[0]).is_empty() and c.presupuesto == 20000 - vale and inv.cuantos(&"venda") > 0, "comprar y equipar cobra %d y lo pone" % vale)
	# Con poco dinero
	for o in inv.a_mano():
		if o.id in saca:
			inv.contenedor_de(o).quitar(o)
	c.presupuesto = 0
	b._tocar(&"kit_0")
	await t.cuadros(2)
	t.revisar(b._paquete.filas.all(func(f: Dictionary) -> bool: return not f.alcanza) and not b._botones.has(&"faltas_comprar") and b._botones.has(&"faltas_sin"), "sin dinero marca lo que no alcanza y no ofrece comprar")
	b._tocar(&"cerrar_modal")
	c.presupuesto = 60000
	b._tocar(&"kit_nieve")
	t.revisar(b.modal == &"faltas" and b._paquete.filas.any(func(f: Dictionary) -> bool: return f.ropa), "el paquete Nieve usa la misma pantalla")
	b._tocar(&"faltas_comprar")
	t.revisar(b.modal == &"" and c.vestuario.puesto[&"torso"] == &"parka" and inv.cuantos(&"manta_termica") > 0, "y al comprar quedan puestas la parka y la manta: «%s»" % b._aviso)
	t.revisar([&"rifle", &"pistola"].all(func(r: StringName) -> bool: return inv.cargado(r).balas == inv.cargado(r).caben()), "con las armas cargadas")


# --- Personajes ------------------------------------------------------------------------------------------------------

func personajes() -> void:
	await _abrir(&"practica", true)
	var b := juego.base
	var c := Principal.campana
	t.revisar(Escuadra.ROLES.size() == 13 and Retratos.CONTACTOS.size() == 13 and Retratos.CONTACTOS.all(func(d: Dictionary) -> bool: return d.id in Escuadra.ROLES and not d.has("pide")), "trece personas, ninguna bloqueada")
	for tabla: Array in [["NOMBRE", Escuadra.NOMBRE], ["PUESTOS", Escuadra.PUESTOS], ["MIRA_HACIA", Escuadra.MIRA_HACIA], ["VOZ", Escuadra.VOZ], ["LLEVA", Escuadra.LLEVA], ["TOPE_WH", Escuadra.TOPE_WH], ["CALIBRE", Escuadra.CALIBRE], ["PERSONAJES", Gente.PERSONAJES], ["TIMBRE", Voces.TIMBRE], ["CON_ARTICULO", Escuadra.CON_ARTICULO]]:
		t.revisar(Escuadra.ROLES.all(func(r: StringName) -> bool: return tabla[1].has(r)), "%s los tiene a todos" % tabla[0])
	c.personaje = &"francotirador"
	c.escuadra.assign([&"observador", &"operador_radio", &"medico_campo"])
	b.ir(&"personaje", &"elegir")
	await t.cuadros(3)
	t.revisar(Escuadra.ROLES.all(func(r: StringName) -> bool: return b._botones.has(StringName("contacto_" + r)) and (r == c.personaje or b._botones.has(StringName("va_" + r)))), "todos se pueden tocar y llevar")
	b._tocar(&"va_intendente")
	t.revisar(b.modal == &"cambio" and c.escuadra.size() == 3, "con tres, pregunta por quién la cambias")
	await t.cuadros(2)
	b._tocar(&"cambia_operador_radio")
	t.revisar(b.modal == &"" and &"intendente" in c.escuadra and not &"operador_radio" in c.escuadra and c.escuadra.size() == 3, "entra Inés y sale Samuel: siguen tres")
	b._tocar(&"va_intendente")
	b._tocar(&"va_meteorologo")
	t.revisar(&"meteorologo" in c.escuadra and c.escuadra.size() == 3, "con sitio, entra directo")
	for r: StringName in Escuadra.ROLES:
		b._tocar(StringName("elige_" + r))
		if c.personaje != r or r in c.escuadra or c.escuadra.size() > 3:
			t.revisar(false, "jugar como %s" % r)
	t.revisar(c.personaje == &"meteorologo", "se puede jugar con cualquiera")
	var otra := Campana.de_texto(c.a_texto())
	t.revisar(otra.personaje == &"meteorologo" and otra.escuadra == c.escuadra, "y se guarda")
	c.personaje = &"intendente"
	var caro := c.precio(&"botiquin")
	c.personaje = &"mecanico"
	t.revisar(caro < c.precio(&"botiquin"), "con Inés la tienda cobra menos")
	c.vestuario.puesto = c.vestuario.puesto.duplicate()
	# En la partida, con tres de la base
	await _abrir(&"despejar", false, func(n: Campana) -> void:
		n.personaje = &"apoyo"
		n.escuadra.assign([&"medico", &"mando", &"meteorologo"]))
	var e := juego.escuadra
	t.revisar(e.gente.size() == 3 and e.curas == 2 and e.medico() != null and e.medico().rol == &"medico", "salen los tres, y Elías trae dos curas")
	t.revisar(e._con_mando() > 1.0 and juego._con_apoyo() < 1.0, "sus ventajas cuentan")
	juego.vida.salud = 40.0
	e.pedir_cura()
	t.revisar(e.medico().estado == Companero.Estado.ATIENDE, "y Elías viene a curarte")
	juego.clima.fijo = false
	juego.clima.falta = Clima.AVISA + 0.05
	juego.hud.voz_texto = ""
	await t.esperar(0.3)
	t.revisar("dos minutos" in juego.hud.voz_texto and juego.hud.voz_quien == "Meteorólogo", "Julián avisa: «%s»" % juego.hud.voz_texto)
	var viene := juego.clima.viene
	juego.clima.falta = 0.01
	await t.esperar(0.1)
	t.revisar(juego.clima.cielo == viene, "y acierta")


# --- Voces ---------------------------------------------------------------------------------------------------------------

func voces() -> void:
	var todas := Frases.grabadas()
	t.revisar(todas.all(func(x: String) -> bool: return ResourceLoader.exists(Frases.archivo(x))), "las %d frases están grabadas" % todas.size())
	t.revisar(Frases.hablado("Uno a 1 250 m, al norte") == "Uno a 1250 metros, al norte" and Frases.hablado("Vida al 80 %, 5 s y $900") == "Vida al 80 por ciento, 5 segundos y 900 dólares", "los números se leen bien: %s" % Frases.hablado("Vida al 80 %, 5 s y $900"))
	await _abrir(&"despejar", false, func(c: Campana) -> void:
		c.personaje = &"francotirador"
		c.escuadra.assign([&"observador", &"intendente", &"mecanico"]))
	var v := juego.voces
	var e := juego.escuadra
	juego.patrullas.set_physics_process(false)
	for g in juego.patrullas.guardias:
		g.set_physics_process(false)
		g.position.y -= 500.0
	Ajustes.voces = Voces.GRABADAS
	v.callar()
	e.sena = &"orden_agrupar"
	e.quien(&"observador").global_position = juego.jugador.global_position + Vector3(4, 0, 0)
	t.revisar(v.decir(&"observador", "¡Me dieron! No puedo caminar", true, e.quien(&"observador")) and v._cerca.playing and not v._radio.playing, "de cerca, la voz sale de donde está")
	t.revisar(not v.decir(&"mecanico", "Vamos contigo", false, e.quien(&"mecanico")), "nadie habla encima de otro")
	v.callar()
	v.habla_hasta = -100.0
	v.ultima = ""
	e.quien(&"mecanico").global_position = juego.jugador.global_position + Vector3(60, 0, 0)
	t.revisar(v.decir(&"mecanico", "Uno se acerca, a 110 m, al norte", true, e.quien(&"mecanico")) and v._radio.playing and v._sigue != null, "de lejos, por la radio, y dice hacia dónde")
	v.callar()
	v.habla_hasta = v._reloj - 1.0
	t.revisar(not v.decir(&"mecanico", "Uno se acerca, a 110 m, al norte", true), "no repite lo mismo seguido")
	t.revisar(v.decir(&"base", "Sale el primer helicóptero. Son doce: que no se acerquen a la pista", true), "la base también se oye")
	v.callar()
	var tonos := {}
	for r: StringName in Escuadra.ROLES:
		tonos[Voces.TIMBRE[r][3]] = true
	t.revisar(tonos.size() == 13, "trece voces distintas")
	Ajustes.voces = Voces.APAGADAS
	v.ultima = ""
	juego.hud.voz_texto = ""
	e.decir(&"observador", "¡A cubierto!", true)
	t.revisar(not v.hablando() and juego.hud.voz_texto != "", "apagadas, el texto sale igual: «%s»" % juego.hud.voz_texto)
	Ajustes.voces = Voces.GRABADAS
	# Charlas
	juego.hud._voz_tiempo = 0.0
	juego.jugador.apuntando = false
	t.revisar(v.hay_calma(), "sin enemigos cerca hay calma")
	v._falta_charla = 0.0
	juego.hud.voz_texto = ""
	await t.esperar(1.0)
	t.revisar(juego.hud.voz_texto != "", "y conversan: %s: «%s»" % [juego.hud.voz_quien, juego.hud.voz_texto])
	v._charla.clear()
	e.sena = &"orden_sigilo"
	t.revisar(not v.hay_calma(), "en sigilo no")
	e.sena = &"orden_agrupar"
	var g := juego.patrullas.guardias[0]
	g.global_position = juego.jugador.global_position + Vector3(0, 0, -60)
	t.revisar(not v.hay_calma(), "ni con un enemigo cerca")
	v.grito(g)
	t.revisar(v._queja.playing, "un enemigo herido se queja")
	for i in 60:
		var c := v.elegir_charla([&"observador", &"intendente", &"mecanico"])
		if not c.is_empty() and (c.any(func(l: Array) -> bool: return not l[0] in [&"observador", &"intendente", &"mecanico"]) or c[0][0] == c[1][0]):
			t.revisar(false, "habla alguien que no vino: %s" % [c])
	# Las del teléfono, con una lista como la que da Android
	v.ordenar_voces([{"id": "en-us-x-tpf-local", "language": "en_US"}, {"id": "es-es-x-eef-local", "language": "es_ES"}, {"id": "es-us-x-sfb-local", "language": "es_US"}, {"id": "es-us-x-esd-local", "language": "es_US"}, {"id": "es-us-x-esd-network", "language": "es_US"}])
	t.revisar(v.hombres == (["es-us-x-esd-local", "es-es-x-eef-local"] as Array[String]) and v.mujeres == (["es-us-x-sfb-local"] as Array[String]), "del teléfono elige las de español, sin internet: %s y %s" % [v.hombres, v.mujeres])
	v.ordenar_voces([])
	Ajustes.voces = Voces.DEL_TELEFONO
	t.revisar(v.manera() == Voces.GRABADAS, "si el teléfono no tiene, quedan las grabadas")
