class_name Veintiuno
extends RefCounted
## Pruebas de la 0.21.0: armas y cuchillos rehechos, botas para la nieve, relojes, lentes y medallones.

var t: Object           ## pruebas/probar.gd
var juego: Principal


func _init(de: Object) -> void:
	t = de
	juego = t.juego


func _abrir(operacion: StringName, base := false, cambia := Callable()) -> void:
	await Diecinueve.new(t)._abrir(operacion, base, cambia)
	juego = t.juego


func modelos() -> void:
	for id: StringName in Forja.todas():
		var es_filo: bool = Armeria.ARMAS[id].ranura == &"filo"
		t.revisar(ResourceLoader.exists("res://modelos/armas/%s.scn" % id), "%s viene horneado" % id)
		var n := Forja.filo(id) if es_filo else Forja.modelo(id, true)
		var caja := AABB()
		for p: MeshInstance3D in n.get_children():
			caja = caja.merge(p.get_aabb())
		t.revisar(n.get_child_count() > 0 and caja.size.y > 0.10 and caja.size.y < 1.35 and caja.size.x < 0.16, "%s mide lo que debe: %s" % [id, caja.size])
		n.free()
		if not es_filo:
			for puesto: StringName in Armeria.cargadores_de(id):
				var otro := Forja.modelo(id, false, puesto)
				t.revisar(otro.get_child_count() > 0, "%s con %s" % [id, puesto])
				otro.free()
	for id: StringName in Filos.TALLA:
		for acabado: StringName in Filos.ACABADOS:
			t.revisar(Vestuario.PIEZAS.has(acabado), "el acabado %s se vende" % acabado)
	for id: StringName in Vestuario.PIEZAS:
		var d: Dictionary = Vestuario.PIEZAS[id]
		if d.ranura == &"botas":
			t.revisar(d.has("agarre") and Vestuario.TONO_BOTA.has(id), "%s tiene agarre y color" % id)
		if d.ranura == &"cuchillo":
			t.revisar(Filos.ACABADOS.has(id), "%s tiene su pintura" % id)
		if d.ranura == &"reloj" and id != &"sin_reloj":
			t.revisar(Complementos.RELOJES.has(id), "%s tiene esfera" % id)
	# Cada pieza puesta, sin errores, en el cuerpo y en los brazos
	for id: StringName in Vestuario.PIEZAS:
		var traje := Operador.TRAJE.duplicate()
		traje[Vestuario.PIEZAS[id].ranura] = id
		var o := Operador.new()
		o.traje = traje
		juego.add_child(o)
		o.animar(3.0, 0.03)
		o.free()
	for id: StringName in Filos.TALLA:
		var traje := Operador.TRAJE.duplicate()
		traje[&"filo"] = id
		var o := Operador.new()
		o.traje = traje
		juego.add_child(o)
		t.revisar(o._pegados.size() == (1 if id != &"navaja" else 0) + 1, "%s en el muslo y el reloj en la muñeca" % id)
		o.free()


## Correr y soltar la palanca: con malas botas se sigue de largo.
func _frenada(ids: StringName, donde: Vector2) -> Array:
	var j := juego.jugador
	juego.campana.vestuario.puesto[&"botas"] = ids
	juego._medir_ropa()
	j.set_physics_process(false)
	juego.set_physics_process(false)
	j.global_position = Vector3(donde.x, juego.mundo.altura(donde.x, donde.y) + 0.05, donde.y)
	j.velocity = Vector3.ZERO
	j.guinada = 0.0
	j.aguante = 1.0
	for k in 60:
		await t.physics_frame
		j.mover(Vector2(0, -1), 1.0 / 60.0)
	var a := j.global_position
	var rapidez := Vector2(j.velocity.x, j.velocity.z).length()
	for k in 60:
		await t.physics_frame
		j.mover(Vector2.ZERO, 1.0 / 60.0)
	return [rapidez, Vector2(j.global_position.x - a.x, j.global_position.z - a.z).length()]


func nieve() -> void:
	var cual := &""
	for id: StringName in Operaciones.LISTA:
		if Operaciones.mapa(id) == &"nieve":
			cual = id
			break
	await _abrir(cual)
	var llano := Vector2(Nieve.senda(900.0), 900.0)
	var malas: Array = await _frenada(&"suaves", llano)
	var medias: Array = await _frenada(&"montana", llano)
	var buenas: Array = await _frenada(&"crampones", llano)
	t.revisar(malas[1] > medias[1] and medias[1] > buenas[1], "en la nieve frenan en %.2f, %.2f y %.2f m" % [malas[1], medias[1], buenas[1]])
	t.revisar(buenas[0] > malas[0] * 1.08, "y con crampones se va más rápido: %.2f contra %.2f m/s" % [buenas[0], malas[0]])
	var hielo_mal: Array = await _frenada(&"suaves", Nieve.LAGO)
	var hielo_bien: Array = await _frenada(&"crampones", Nieve.LAGO)
	t.revisar(hielo_mal[1] > hielo_bien[1] * 2.0, "en el lago helado se resbala: %.2f contra %.2f m" % [hielo_mal[1], hielo_bien[1]])
	t.revisar(juego.campana.vestuario.estorbo() < 1.0, "fuera de la nieve los crampones estorban")
	juego.campana.vestuario.puesto[&"botas"] = &"suaves"
	juego._aviso_de_botas()


# --- Todo en una pantalla -------------------------------------------------------------------------

func _arrastrar(de: Vector2, a: Vector2) -> void:
	var b := juego.base
	b._bajar(de)
	b._apretado = 1.0
	b._dedo = 0
	for k in 8:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = de.lerp(a, (k + 1) / 8.0)
		e.relative = (a - de) / 8.0
		b._input(e)
		await t.process_frame
	b._soltar(a)
	b._dedo = -1
	await t.process_frame
	await t.process_frame


func _zona_de(c: Contenedor) -> Array:
	return juego.base._zonas.filter(func(z: Array) -> bool: return z[0] == c)[0]


func _en_deposito(o: Objeto) -> Vector2:
	var z := _zona_de(Principal.campana.deposito)
	return (z[1] as Vector2) + (Vector2(o.celda) + Vector2(o.medida()) * 0.5) * (z[2] as float)


func junto() -> void:
	Principal.campana = Campana.new()
	Principal.en_base = true
	await t._abrir_escena()
	juego = t.juego
	var b := juego.base
	var c := Principal.campana
	var inv := juego.inventario
	c.presupuesto = 9000
	b.ir(&"personaje")
	await t.process_frame
	await t.process_frame
	t.revisar(b.sub == &"rapido" and b._botones.has(&"ranura_primaria") and b._botones.has(&"riel_mochila") and b._botones.has(&"filtro_todo"), "ranuras, mochila y depósito se ven a la vez")
	b.ir(&"personaje", &"equipamiento")
	t.revisar(b.sub == &"rapido", "MOCHILA Y DEPÓSITO lleva a la misma pantalla")
	await t.process_frame
	await t.process_frame
	# Del depósito a la ranura
	var gorra: Objeto = c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"gorra")[0]
	var casco: Objeto = inv.cabeza.objetos[0]
	await _arrastrar(_en_deposito(gorra), b._caja_ranura(EquipoRapido.datos_de(&"casco")).get_center())
	t.revisar(inv.cabeza.objetos[0] == gorra and c.deposito.objetos.has(casco), "la gorra se arrastra del depósito a la cabeza y el casco queda guardado")
	# De la ranura al depósito
	await _arrastrar(b._caja_ranura(EquipoRapido.datos_de(&"cuchillo")).get_center(), (_zona_de(c.deposito)[3] as Rect2).get_center() + Vector2(0, 150))
	t.revisar(inv.filo.objetos.is_empty(), "el cuchillo se arrastra de su ranura al depósito")
	# Algo que no va
	await _arrastrar(_en_deposito(casco), b._caja_ranura(EquipoRapido.datos_de(&"pistola")).get_center())
	t.revisar(c.deposito.objetos.has(casco) and inv.pistolera.objetos[0].id == &"pistola", "un casco no entra en la pistolera")
	# Del depósito a la mochila, soltando en la ranura de la mochila y en sus celdas
	c.deposito.guardar(Objeto.nuevo(&"venda")) if c.deposito.has_method("guardar") else c.comprar(&"venda")
	await t.process_frame
	await t.process_frame
	var venda: Objeto = null
	for o in c.deposito.objetos:
		if o.id in [&"venda", &"botiquin", &"racion", &"torniquete"] and _en_deposito(o).y < (_zona_de(c.deposito)[3] as Rect2).end.y:
			venda = o
			break
	if venda != null:
		var habia := inv.cuantos(venda.id)
		await _arrastrar(_en_deposito(venda), b._caja_ranura(EquipoRapido.datos_de(&"mochila")).get_center())
		t.revisar(inv.cuantos(venda.id) > habia, "%s: soltada sobre la mochila, va adentro" % venda.nombre())
	else:
		t.revisar(false, "no hay nada suelto a la vista en el depósito")
	# La lista del medio y la del depósito se deslizan cada una por su lado
	var x_medio := b._caja_lista.get_center().x
	b.corrido[&"equipo"] = 0.0
	b.corrido[&"deposito"] = 0.0
	b._bajar(Vector2(x_medio, b._caja_lista.position.y + 4.0))
	b._agarrado = null
	b._bajo = &""
	b._dedo = 0
	for k in 6:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = Vector2(x_medio, b._caja_lista.position.y + 4.0 - k * 30.0)
		e.relative = Vector2(0, -30)
		b._input(e)
	b._soltar(b._donde)
	b._dedo = -1
	t.revisar((b.corrido[&"equipo"] as float) > 60.0 and (b.corrido[&"deposito"] as float) == 0.0, "la mochila se desliza sin mover el depósito")
	# La tienda al lado
	await t._pulsar(&"lado_tienda")
	t.revisar(b._botones.has(&"articulo_brujula") and not b._zonas.any(func(z: Array) -> bool: return z[0] == c.deposito), "la tienda sale en lugar del depósito")
	await t._pulsar(&"filtro_medicina")
	t.revisar(b._botones.has(&"articulo_venda") and not b._botones.has(&"articulo_casco"), "y se filtra igual")
	await t._pulsar(&"articulo_venda")
	t.revisar(b.modal == &"ficha" and b.articulo == &"venda", "tocar algo abre su ficha")
	var plata := c.presupuesto
	await t._pulsar(&"pedir")
	t.revisar(c.presupuesto < plata, "y se compra sin salir de aquí")
	await t._pulsar(&"cerrar_modal")
	t.revisar(b.seccion == &"personaje" and b.sub == &"rapido", "al cerrar sigues en la misma pantalla")
	# Con el panel de una ranura abierto no se toca lo de abajo
	await t._pulsar(&"ranura_pecho")
	for k in 20:
		await t.process_frame
	t.revisar(b.ranura_abierta == &"pecho" and b._zonas.is_empty() and not b._botones.has(&"rellenar"), "el panel de la ranura tapa la mochila y el depósito %s %d %s" % [b.ranura_abierta, b._zonas.size(), b._abierto])
	b.cerrar_ranura()
	for k in 20:
		await t.process_frame
	t.revisar(b.ranura_abierta == &"" and not b._zonas.is_empty(), "y al cerrarlo vuelven %s %d %s" % [b.ranura_abierta, b._zonas.size(), b._abierto])
