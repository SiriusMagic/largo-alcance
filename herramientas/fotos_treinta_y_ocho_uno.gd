extends "res://herramientas/fotos_treinta_y_ocho.gd"
## Capturas de cerca de la 0.38.1: las gafas en el casco y la mira del arma a la espalda. Sin -- nombre: todas.
##   godot --path . --resolution 1280x720 -s herramientas/fotos_treinta_y_ocho_uno.gd -- cerca

var _mundo: Node3D
var _cam: Camera3D


func _estudio() -> void:
	_mundo = Node3D.new()
	root.add_child(_mundo)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("aab3b8")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("c9d2d8")
	e.environment.ambient_light_energy = 0.8
	_mundo.add_child(e)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 0.6, 0)
	sol.light_energy = 1.4
	_mundo.add_child(sol)
	_cam = Camera3D.new()
	_cam.fov = 24.0
	_mundo.add_child(_cam)
	_cam.make_current()


func _quien(traje: Dictionary, postura := 0, detallado := false, ligero := false, arma := &"") -> Operador:
	var o := Operador.new()
	o.detallado = detallado
	_mundo.add_child(o)
	o.rehacer(Operador.TRAJE.merged(traje, true))
	if ligero:
		o.aligerar()
	if arma != &"":
		o.empunar(arma)
	for i in 40:
		o.animar(0.0, 0.05, postura)
	return o


## Una hoja de cuadros: cada uno es [traje, postura, detallado, ligero, arma, de dónde, a dónde]
func _hoja_de(nombre: String, cuadros: Array, ancho := 3) -> void:
	var hoja: Image = null
	for i in cuadros.size():
		var c: Array = cuadros[i]
		var o := _quien(c[0], c[1], c[2], c[3], c[4])
		_cam.look_at_from_position(c[5], c[6])
		for k in 3:
			await process_frame
		var im: Image = await _imagen()
		im.resize(640, 360)
		if hoja == null:
			hoja = Image.create(640 * ancho, 360 * ceili(float(cuadros.size()) / ancho), false, im.get_format())
		hoja.blit_rect(im, Rect2i(0, 0, 640, 360), Vector2i(640 * (i % ancho), 360 * (i / ancho)))
		o.free()
	hoja.save_jpg("res://salida/%s%s.jpg" % [nombre, OS.get_environment("CUAL")], 0.9)
	print("hoja ", nombre)


func toma_cerca() -> void:
	_estudio()
	var cara := Vector3(0, 1.74, -0.10)
	_cam.fov = 14.0
	var cascos: Array = []
	for casco: StringName in [&"casco", &"casco_ligero"]:
		for como: StringName in [&"arriba", &"puestas"]:
			for de: Vector3 in [Vector3(1.9, 1.85, -0.4), Vector3(0.9, 1.80, -1.7), Vector3(0.0, 1.75, -2.0)]:
				cascos.append([{&"cabeza": casco, &"gafas": como}, 0, false, false, &"", de, cara])
	await _hoja_de("381-casco", cascos)
	var mas: Array = []
	for cabeza: StringName in [&"casco_pesado", &"boonie", &"gorra"]:
		mas.append([{&"cabeza": cabeza, &"gafas": &"arriba"}, 0, false, false, &"", Vector3(1.9, 1.85, -0.4), cara])
	for que: Dictionary in [{&"cara": &"balaclava"}, {&"oidos": &"orejeras"}, {&"bufanda": &"sin_bufanda", &"oidos": &""}]:
		mas.append([{&"gafas": &"arriba"}.merged(que), 0, false, false, &"", Vector3(1.2, 1.80, -1.5), cara])
	for c: Dictionary in Retratos.CONTACTOS.slice(0, 3):
		mas.append([(c.cara as Dictionary).merged({&"gafas": &"puestas" if c == Retratos.CONTACTOS[0] else &"arriba"}, true), 0, true, false, &"", Vector3(1.2, 1.80, -1.5), cara])
	await _hoja_de("381-otros", mas)
	_cam.fov = 20.0
	var espalda: Array = []
	for m: StringName in [&"mira_525", &"mira_636", &"mira_110", &"mira_4", &"mira_8", &"punto_rojo", &"hierro", &""]:
		espalda.append([{&"larga": &"ametralladora", &"mira": m, &"montura": &"montura_34"}, 0, false, false, &"larga", Vector3(-2.2, 1.5, 0.3), Vector3(-0.12, 1.15, 0.40)])
	espalda.append([{&"larga": &"ametralladora", &"mira": &"mira_525", &"montura": &"montura_34"}, 2, false, true, &"larga", Vector3(2.4, 0.9, 1.0), Vector3(0, 0.45, 0.3)])
	await _hoja_de("381-espalda", espalda)
	var armas: Array = []
	for d: Array in [[&"rifle_308", &"mira_636"], [&"rifle_50", &"mira_110"], [&"rifle_50_auto", &"mira_525"], [&"rifle_tirador", &"mira_8"]]:
		armas.append([{&"rifle": d[0], &"mira": d[1], &"montura": &"montura_34", &"larga": &"carabina"}, 0, false, false, &"larga", Vector3(-2.2, 1.5, 0.3), Vector3(-0.12, 1.15, 0.40)])
	for d: Array in [[&"ametralladora", &"mira_8"], [&"fusil_762", &"mira_14"], [&"carabina", &"holografica"], [&"subfusil", &"punto_rojo"], [&"carabina", &""]]:
		armas.append([{&"larga": d[0], &"mira_larga": d[1]}, 0, false, false, &"rifle", Vector3(2.2, 1.5, 0.3), Vector3(0.15, 1.10, 0.40)])
	await _hoja_de("381-armas", armas)
	var lejos: Array = []
	for d: float in [4.0, 9.0, 18.0]:
		for det: bool in [false, true]:
			lejos.append([{&"larga": &"carabina", &"gafas": &"arriba", &"mira": &"mira_525", &"montura": &"montura_34"}, 0, det, not det, &"larga", Vector3(-0.6 * d, 1.6, 0.8 * d), Vector3(0, 1.3, 0.2)])
	_cam.fov = 12.0
	await _hoja_de("381-lejos", lejos, 2)


## De pie, agachado y acostado, como se ve en la partida: las gafas arriba y el rifle de precisión a la espalda.
func toma_posturas() -> void:
	_estudio()
	_cam.fov = 26.0
	var van: Array = []
	for d: Array in [[0, Vector3(-3.4, 1.5, 0.5), Vector3(0, 1.35, 0.1)], [1, Vector3(-3.4, 1.2, 0.5), Vector3(0, 0.95, 0.1)], [2, Vector3(3.6, 1.0, 0.3), Vector3(0, 0.40, 0.1)]]:
		van.append([{&"cabeza": &"casco", &"gafas": &"arriba", &"larga": &"ametralladora", &"mira": &"mira_525", &"montura": &"montura_34"}, d[0], false, true, &"larga", d[1], d[2]])
	await _hoja_de("381-posturas", van)


## La mira color arena en la partida y en la base: el mismo tono.
func toma_arena() -> void:
	_estudio()
	_cam.fov = 20.0
	var van: Array = []
	for det: bool in [false, true]:
		for acabado: StringName in [&"fabrica", &"pintura"]:
			van.append([{&"larga": &"ametralladora", &"mira": &"mira_636", &"montura": &"montura_34", &"arma": acabado}, 0, det, false, &"larga", Vector3(-2.2, 1.5, 0.3), Vector3(-0.12, 1.15, 0.40)])
	await _hoja_de("381-arena", van, 2)


## De la 0.38.2: las orejeras con cada cosa que se puede llevar en la cabeza, de frente, de lado y de atrás.
func toma_diadema() -> void:
	_estudio()
	_cam.fov = 14.0
	var cara := Vector3(0, 1.76, -0.06)
	var van: Array = []
	for que: Dictionary in [{&"cabeza": &"casco", &"gafas": &"arriba"}, {&"cabeza": &"casco_pesado"}, {&"cabeza": &""}, {&"cabeza": &"gorra"}, {&"cabeza": &"boonie"}, {&"cabeza": &"", &"bajo_casco": &"pasamontanas"}, {&"cabeza": &"", &"bajo_casco": &"gorra_visera"}, {&"cabeza": &"coleta"}, {&"cabeza": &"rizos"}]:
		for de: Vector3 in [Vector3(0.0, 1.80, -2.1), Vector3(1.3, 1.95, -1.4), Vector3(1.2, 1.90, 1.6)]:
			van.append([{&"oidos": &"orejeras"}.merged(que), 0, false, false, &"", de, cara])
	await _hoja_de("382-diadema", van)
	var fino: Array = []
	for cabeza: StringName in [&"casco", &"", &"gorra", &"boonie"]:
		for de: Vector3 in [Vector3(0.0, 1.80, -2.1), Vector3(1.3, 1.95, -1.4), Vector3(1.2, 1.90, 1.6)]:
			fino.append([{&"oidos": &"orejeras", &"cabeza": cabeza}, 0, true, false, &"", de, cara])
	await _hoja_de("382-base", fino)
	var mas: Array = []
	for que: Dictionary in [{&"cabeza": &"casco", &"bajo_casco": &"pasamontanas"}, {&"cabeza": &"casco", &"cara": &"mascara_gas"}, {&"cabeza": &"", &"cara": &"mascara_visor"}]:
		for de: Vector3 in [Vector3(0.0, 1.80, -2.1), Vector3(1.3, 1.95, -1.4), Vector3(1.2, 1.90, 1.6)]:
			mas.append([{&"oidos": &"orejeras"}.merged(que), 0, false, false, &"", de, cara])
	for cual: StringName in [&"auricular", &"auricular_basico", &"auricular_pro"]:
		mas.append([{&"oidos": cual, &"cabeza": &""}, 0, false, false, &"", Vector3(1.3, 1.95, -1.4), cara])
	await _hoja_de("382-mas", mas)


## De la 0.38.3: el pasamontañas y las tres máscaras de gas, de frente, en tres cuartos, de lado y de atrás.
func toma_cara() -> void:
	_estudio()
	_cam.fov = 12.0
	var cara := Vector3(0, 1.71, -0.06)
	var de: Array[Vector3] = [Vector3(0.0, 1.74, -2.1), Vector3(1.25, 1.80, -1.6), Vector3(2.05, 1.74, -0.1), Vector3(1.2, 1.88, 1.6)]
	for hoja: Array in [
			["383-pasamontanas", false, [{&"cabeza": &"", &"bufanda": &"sin_bufanda"}, {&"cabeza": &"casco", &"gafas": &"arriba"}, {&"cabeza": &"casco_pesado"}, {&"cabeza": &"gorra"}, {&"cabeza": &"boonie"}, {&"cabeza": &"coleta", &"bajo_casco": &"pasamontanas_n"}]],
			["383-mascaras", false, [{&"cara": &"mascara_gas"}, {&"cara": &"mascara_gas_doble"}, {&"cara": &"mascara_visor"}]],
			["383-mascaras-con", false, [{&"cara": &"mascara_gas", &"cabeza": &"casco", &"gafas": &"arriba", &"oidos": &"auricular"}, {&"cara": &"mascara_gas_doble", &"cabeza": &"casco_ligero", &"gafas": &"puestas", &"oidos": &"auricular_pro"}, {&"cara": &"mascara_visor", &"cabeza": &"casco_pesado", &"oidos": &"auricular_pro"}, {&"cara": &"mascara_visor", &"cabeza": &"casco", &"bajo_casco": &"pasamontanas_a"}, {&"cara": &"mascara_gas", &"bajo_casco": &"pasamontanas", &"oidos": &"orejeras"}, {&"cara": &"mascara_gas_doble", &"cabeza": &"boonie"}]],
			["383-base", true, [{&"bajo_casco": &"pasamontanas", &"cabeza": &"casco", &"bufanda": &"sin_bufanda"}, {&"bajo_casco": &"pasamontanas_a", &"bufanda": &"sin_bufanda"}, {&"cara": &"mascara_visor", &"cabeza": &"casco_pesado", &"oidos": &"auricular_pro"}]]]:
		var van: Array = []
		for que: Dictionary in hoja[2]:
			for d in de:
				var t: Dictionary = {&"cabeza": &"", &"oidos": &""}.merged(que, true)
				if hoja[0] == "383-pasamontanas":
					t = {&"bajo_casco": &"pasamontanas"}.merged(t, true)
				van.append([t, 0, hoja[1], false, &"", d, cara])
		await _hoja_de(hoja[0], van, 4)
