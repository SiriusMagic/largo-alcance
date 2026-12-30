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
