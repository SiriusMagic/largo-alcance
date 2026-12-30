class_name FiguraEnemigo
extends Operador
## El enemigo visto de cerca: el mismo cuerpo con huesos de la escuadra, con túnica, pechera y turbante. Solo lo usan los pocos
## que se ven grandes a la vez; los demás siguen con la figura simple.

var tono := {}
var apunta := false


static func ropa_de(t: Dictionary, placa: bool, frio: bool) -> Dictionary:
	var suya := Operador.TRAJE.duplicate()
	suya.merge({&"cabeza": &"", &"bajo_casco": &"nada_bajo", &"oidos": &"", &"cara": &"", &"rifle": &"", &"pistola": &"", &"larga": &"fusil_viejo", &"portaplacas": &"blindado_liso" if placa else &"pechera_cuatro",
		&"filo": &"", &"mochila": &"", &"accesorio": &"sin_accesorio", &"reloj": &"sin_reloj", &"parche": &"sin_parche", &"guantes": &"nieve_g" if frio else &"sin_guantes", &"pantalon": &"termico", &"torso": &"negra", &"bufanda": &"sin_bufanda",
		&"piel": t.get("piel_", Color("8a654d")), &"gafas": &""}, true)
	return suya


func _init() -> void:
	solo_apoyo = true


func _lo_que_lleva() -> Array[StringName]:
	var va: Array[StringName] = [&"camisa", &"pantalon", &"cabeza", &"botas", &"manos", traje[&"portaplacas"]]
	if traje[&"guantes"] != &"sin_guantes":
		va.append(&"guantes")
	return va


func _accesorios() -> void:
	var ropa := Colores.tela(Color(tono.ropa))
	var m := Molde.new()
	FiguraGuardia.poner_tocado(m, tono, ropa)
	# Barba
	var pelo := Colores.tela(Color("231b16"))
	m.poner(Molde.tubo([[-0.092, 0.022, 0.022, 0, -0.070], [-0.050, 0.050, 0.046, 0, -0.056], [-0.004, 0.066, 0.070, 0, -0.030]], 2.2, 14), pelo)
	m.en(_tocado)
	# El faldón de la túnica y la manta al hombro
	var f := Molde.new()
	if not tono.has("gorra") and not tono.has("piel"):
		f.poner(Molde.tubo([[-0.330, 0.232, 0.205], [-0.200, 0.212, 0.180], [-0.040, 0.188, 0.150], [0.060, 0.182, 0.142]], 2.2, 18), ropa)
	f.poner(Molde.tubo([[0.520, 0.150, 0.128], [0.575, 0.112, 0.102], [0.610, 0.098, 0.092]], 2.1, 16), Colores.tela(Color(tono.tocado).darkened(0.12)))
	f.en(_encima)
	var tela := Soldado.tela(Color(tono.ropa))
	for cual: StringName in [&"camisa", &"pantalon"]:
		var malla: MeshInstance3D = soldado.piezas[cual]
		for k in malla.mesh.get_surface_count():
			malla.set_surface_override_material(k, tela)
	var peto: MeshInstance3D = soldado.piezas.get(traje[&"portaplacas"])
	if peto != null:
		for k in peto.mesh.get_surface_count():
			if String(peto.mesh.surface_get_material(k).resource_name) in ["chaleco", "bolsa"]:
				peto.set_surface_override_material(k, Soldado.tela(Color(tono.chaleco)))


func animar(rapidez: float, delta: float, postura := 0, ladear := 0.0, mirada := Vector2.ZERO) -> void:
	alzada = apunta
	if arma != &"larga":
		arma = &"larga"
	super(rapidez, delta, postura, ladear, mirada)
