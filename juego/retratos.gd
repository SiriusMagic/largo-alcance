class_name Retratos
extends Node
## Fotos de una sola vez: los contactos y las tarjetas de PERSONALIZAR. Arma cada escena, la retrata y la desarma.

const CONTACTOS: Array = [
	{"id": &"mando", "nombre": "Tomás Arce", "rol": "Mando de operaciones", "icono": "tablero", "fondo": Color("59626a"),
		"cara": {&"accesorio": &"sin_accesorio", &"bufanda": &"sin_bufanda", &"rostro": Vector3(1.05, 1.0, 1.02), &"cabeza": &"gorra", &"oidos": &"auricular", &"pelo": Color("3a2a1e"), &"piel": Color("9a7357")}},
	{"id": &"medico", "nombre": "Elías Moreno", "rol": "Médico de campaña", "icono": "maletin", "fondo": Color("6f7678"),
		"cara": {&"bufanda": &"sin_bufanda", &"rostro": Vector3(0.97, 1.03, 1.0), &"cabeza": &"", &"oidos": &"", &"pelo": Color("4a4846"), &"piel": Color("5a3d2c"), &"lentes": true, &"barba": true}},
	{"id": &"intendente", "nombre": "Inés Valdivia", "rol": "Intendente de equipo", "icono": "mochila", "fondo": Color("4c463c"),
		"cara": {&"accesorio": &"sin_accesorio", &"bufanda": &"sin_bufanda", &"rostro": Vector3(0.93, 0.96, 0.95), &"cabeza": &"coleta", &"oidos": &"auricular", &"pelo": Color("2f1f17"), &"piel": Color("b08a6e"), &"barba": false, &"patron": &"monte", &"torso": &"impermeable"}},
	{"id": &"armero", "nombre": "Ramiro Haro", "rol": "Armero", "icono": "herramientas", "fondo": Color("42392c"),
		"cara": {&"bufanda": &"bufanda_negra", &"rostro": Vector3(1.07, 0.98, 1.04), &"cabeza": &"gorra", &"oidos": &"", &"pelo": Color("6b6660"), &"piel": Color("a57f63"), &"lentes": true, &"patron": &"noche", &"torso": &"polar"}},
	{"id": &"intel", "nombre": "Darío Vela", "rol": "Inteligencia y rotación", "icono": "reticula", "fondo": Color("46525a"),
		"cara": {&"accesorio": &"sin_accesorio", &"bufanda": &"bufanda_negra", &"rostro": Vector3(0.94, 1.03, 0.99), &"cabeza": &"capucha", &"oidos": &"", &"pelo": Color("4a3626"), &"piel": Color("a27a5f"), &"patron": &"noche", &"torso": &"impermeable"}},
	{"id": &"apoyo", "nombre": "Gonzalo Páez", "rol": "Apoyo y extracción", "icono": "radio", "fondo": Color("66717a"),
		"cara": {&"accesorio": &"gafas_aviador", &"rostro": Vector3(1.03, 0.98, 1.0), &"cabeza": &"rizos", &"oidos": &"auricular", &"pelo": Color("8a4f2a"), &"piel": Color("b58a70")}},
	{"id": &"temporada", "nombre": "Mateo Rivas", "rol": "Suministros de temporada", "icono": "cumbres", "fondo": Color("8a949b"),
		"cara": {&"accesorio": &"sin_accesorio", &"bufanda": &"bufanda_roja", &"rostro": Vector3(0.98, 1.0, 1.02), &"cabeza": &"gorro", &"oidos": &"", &"cara": &"buff", &"pelo": Color("1d1715"), &"piel": Color("8f6446"), &"patron": &"roca", &"torso": &"polar"}},
	{"id": &"francotirador", "nombre": "Marco Salvatierra", "rol": "Francotirador", "icono": "reticula", "fondo": Color("4d4a3a"), "escuadra": true,
		"cara": {&"rostro": Vector3(1.0, 1.0, 1.0), &"cabeza": &"casco", &"oidos": &"auricular", &"cara": &"buff", &"patron": &"arido"}},
	{"id": &"observador", "nombre": "Iván Quiroga", "rol": "Observador de tu escuadra", "icono": "ojo", "fondo": Color("5a5538"), "escuadra": true,
		"cara": {&"accesorio": &"gafas_tiro", &"rostro": Vector3(0.95, 1.02, 0.98), &"cabeza": &"casco_ligero", &"oidos": &"auricular", &"patron": &"arido", &"piel": Color("a57b5e"), &"pelo": Color("6d4a2c")}},
	{"id": &"operador_radio", "nombre": "Samuel Ortega", "rol": "Radio de tu escuadra", "icono": "radio", "fondo": Color("3d5260"), "escuadra": true,
		"cara": {&"accesorio": &"sin_accesorio", &"rostro": Vector3(0.98, 0.98, 1.0), &"cabeza": &"casco", &"oidos": &"auricular", &"patron": &"arido", &"piel": Color("6b4a36"), &"pelo": Color("1b1512"), &"barba": false}},
	{"id": &"medico_campo", "nombre": "Bruno Salas", "rol": "Líder y médico de tu escuadra", "icono": "maletin", "fondo": Color("46583f"), "escuadra": true,
		"cara": {&"bufanda": &"bufanda_arena", &"rostro": Vector3(1.05, 1.02, 1.03), &"cabeza": &"casco", &"oidos": &"auricular", &"patron": &"arido", &"piel": Color("94694f"), &"pelo": Color("55504a"), &"barba": true}},
	{"id": &"mecanico", "nombre": "Andrés Cobo", "rol": "Mecánico de tu escuadra", "icono": "herramientas", "fondo": Color("55483a"), "escuadra": true,
		"cara": {&"accesorio": &"sin_accesorio", &"rostro": Vector3(1.06, 0.97, 1.03), &"cabeza": &"gorra", &"oidos": &"auricular", &"patron": &"monte", &"piel": Color("8a6147"), &"pelo": Color("2a201a"), &"barba": true}},
	{"id": &"meteorologo", "nombre": "Julián Ferro", "rol": "Meteorólogo", "icono": "lluvia", "fondo": Color("3f5563"),
		"cara": {&"bufanda": &"bufanda_arena", &"rostro": Vector3(0.96, 1.03, 1.01), &"cabeza": &"boonie", &"oidos": &"", &"patron": &"monte", &"piel": Color("c09a80"), &"pelo": Color("8d8a84"), &"barba": true, &"lentes": true, &"torso": &"impermeable"}},
]
const TARJETAS: Array = [[&"arma", "Camuflaje de armas"], [&"parche", "Parches y distintivos"], [&"chaleco", "Equipo y chalecos"], [&"cuchillo", "Cuchillos y herramientas"], [&"uniforme", "Uniforme y camuflaje"]]

var fotos := {}                 ## id -> textura
var _pendientes: Array = []
var _ocupado := false


## Pide las fotos que falten de esa lista. Salen de a una por cuadro, para no trabar.
func pedir(ids: Array, traje: Dictionary) -> void:
	for id: StringName in ids:
		if not fotos.has(id) and not _pendientes.any(func(p: Array) -> bool: return p[0] == id):
			_pendientes.append([id, traje])
	_siguiente()


func olvidar(ids: Array) -> void:
	for id: StringName in ids:
		fotos.erase(id)


func _siguiente() -> void:
	if _ocupado or _pendientes.is_empty():
		return
	_ocupado = true
	var p: Array = _pendientes.pop_front()
	var vista := _estudio(p[0], p[1])
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var imagen := vista.get_texture().get_image()
	if imagen != null and not imagen.is_empty():
		fotos[p[0]] = ImageTexture.create_from_image(imagen)
	vista.queue_free()
	_ocupado = false
	_siguiente()


func _estudio(id: StringName, traje: Dictionary) -> SubViewport:
	var v := SubViewport.new()
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var camara := Camera3D.new()
	v.add_child(camara)
	var mundo := WorldEnvironment.new()
	var a := Environment.new()
	a.background_mode = Environment.BG_CLEAR_COLOR
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color(0.74, 0.80, 0.90)
	a.ambient_light_energy = 0.42
	mundo.environment = a
	v.add_child(mundo)
	for luz: Array in [[Vector3(-32, -48, 0), 1.25, Color(1.0, 0.95, 0.88)], [Vector3(-12, 128, 0), 0.75, Color(0.72, 0.83, 1.0)]]:
		var sol := DirectionalLight3D.new()
		sol.rotation_degrees = luz[0]
		sol.light_energy = luz[1]
		sol.light_color = luz[2]
		v.add_child(sol)
	for c: Dictionary in CONTACTOS:
		if c.id == id:
			v.size = Vector2i(420, 420)
			var o := Operador.new()
			var t := Operador.TRAJE.duplicate()
			t[&"parche"] = &"sin_parche"
			t.merge(c.cara, true)
			o.traje = t
			v.add_child(o)
			o.posar(false)
			o.rotation.y = PI - 0.42
			camara.fov = 20.0
			camara.look_at_from_position(Vector3(0, 1.66, 1.95), Vector3(0, 1.58, 0))
			return v
	if String(id).begins_with("ropa_"):
		_prenda(StringName(String(id).trim_prefix("ropa_")), traje, v, camara)
		return v
	_tarjeta(id, traje, v, camara)
	return v


## Una prenda puesta, de cerca. El operador mira a la cámara: su izquierda queda a la derecha.
func _prenda(id: StringName, traje: Dictionary, v: SubViewport, camara: Camera3D) -> void:
	v.size = Vector2i(260, 260)
	var ranura: StringName = Vestuario.PIEZAS[id].ranura
	if ranura == &"cuchillo":
		# El acabado se ve en la hoja: el cuchillo que llevas, solo y de costado
		var filo: StringName = traje.get(&"filo", &"cuchillo")
		var hoja := Forja.filo(&"cuchillo" if filo == &"" else filo, id)
		var largo := 0.13 - (Filos.TALLA[&"cuchillo" if filo == &"" else filo][0] as float)
		hoja.transform = Transform3D(Basis(Vector3.BACK, 0.62) * Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)).scaled(Vector3.ONE / largo), Vector3.ZERO)
		hoja.position = hoja.basis * Vector3(0, (largo - 0.26) * 0.5, 0)
		v.add_child(hoja)
		camara.fov = 22.0
		camara.look_at_from_position(Vector3(0.0, 0.25, 2.5), Vector3.ZERO)
		return
	var o := Operador.new()
	var t := Operador.TRAJE.merged(traje, true)
	t.merge({&"capa": &"", &"larga": &"", &"rol": &"", ranura: id}, true)
	if ranura in [&"torso", &"collar", &"medallon", &"bufanda"]:
		t[&"portaplacas"] = &""
		t[&"cara"] = &""
	if ranura in [&"bajo_casco", &"accesorio"]:
		t.merge({&"cabeza": &"", &"oidos": &"", &"cara": &"", &"gafas": &""}, true)
	if ranura == &"accesorio":
		t[&"bajo_casco"] = &""
	if ranura in [&"collar", &"medallon"]:
		t.merge({&"bufanda": &"sin_bufanda", &"parche": &"sin_parche", &"collar": &"", &"medallon": &""}, true)
		t[ranura] = id
	if ranura == &"parche":
		t[&"mochila"] = &""
	o.traje = t
	v.add_child(o)
	o.posar(false)
	o.rotation.y = PI - 0.3
	var toma: Array = {&"bajo_casco": [Vector3(0, 1.72, 1.35), Vector3(0, 1.70, 0), 15.0], &"accesorio": [Vector3(-0.036, 1.70, 1.0), Vector3(-0.036, 1.69, 0), 14.0], &"bufanda": [Vector3(0, 1.60, 1.5), Vector3(0, 1.49, 0), 15.0],
		&"collar": [Vector3(-0.045, 1.58, 1.1), Vector3(-0.045, 1.48, 0), 13.0], &"medallon": [Vector3(-0.056, 1.47, 0.9), Vector3(-0.056, 1.425, 0), 11.0], &"torso": [Vector3(0, 1.42, 2.5), Vector3(0, 1.20, 0), 20.0], &"reloj": [Vector3(0.55, 1.12, 0.95), Vector3(0.28, 0.955, 0.02), 13.0], &"guantes": [Vector3(-0.42, 1.02, 1.3), Vector3(-0.28, 0.90, 0.05), 13.0],
		&"pantalon": [Vector3(0, 0.80, 2.6), Vector3(0, 0.55, 0), 24.0], &"botas": [Vector3(-0.62, 0.62, 1.55), Vector3(0.215, 0.105, 0.03), 13.5], &"chaleco": [Vector3(0, 1.42, 2.3), Vector3(0, 1.28, 0), 17.0],
		&"parche": [Vector3(0, 1.42, 1.5), Vector3(0, 1.36, 0), 14.0]}.get(ranura, [Vector3(0, 1.4, 2.4), Vector3(0, 1.3, 0), 20.0])
	if ranura == &"parche":
		o.rotation.y = 0.0
	if id == &"raquetas":
		toma[2] = 32.0
	camara.fov = toma[2]
	camara.look_at_from_position(toma[0], toma[1])


func _tarjeta(id: StringName, traje: Dictionary, v: SubViewport, camara: Camera3D) -> void:
	var m := Molde.new()
	var nodo := Node3D.new()
	v.add_child(nodo)
	match id:
		&"arma":
			v.size = Vector2i(960, 520)
			var r := Operador.hacer_rifle(traje.merged({&"arma": &"arpillera", &"rejilla": true}, true), true)
			r.basis = Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, 0))
			r.position = Vector3(0.05, 0.27, 0)
			nodo.add_child(r)
			m.poner(Molde.bloque(Vector3(2.4, 0.03, 1.5), 14.0), Colores.tela(Color("4b4a39"), 2.5), Transform3D(Basis(), Vector3(0, -0.02, 0)))
			camara.fov = 30.0
			camara.look_at_from_position(Vector3(-0.75, 0.95, 1.75), Vector3(0.0, 0.20, 0.0))
		&"parche":
			v.size = Vector2i(520, 520)
			m.poner(Molde.bloque(Vector3(1.5, 1.7, 0.4), 6.0), Colores.tela(Color("4f4e3b"), 3.0), Transform3D(Basis(), Vector3(0, 0, -0.22)))
			for k in 4:
				m.poner(Molde.bloque(Vector3(1.44, 0.10, 0.03), 5.0), Colores.tela(Color("3f3e2f"), 5.0), Transform3D(Basis(), Vector3(0, 0.55 - k * 0.34, -0.005)))
			for x: float in [-0.56, -0.28, 0.28, 0.56]:
				m.poner(Molde.bloque(Vector3(0.02, 1.2, 0.04), 5.0), Colores.tela(Color("34332a"), 5.0), Transform3D(Basis(), Vector3(x, 0.05, 0.0)))
			var q := MeshInstance3D.new()
			var tela := QuadMesh.new()
			var cual: StringName = traje[&"parche"] if traje[&"parche"] != &"sin_parche" else &"cumbre"
			tela.size = Vector2(0.72, 0.42) if cual == &"bandera" else Vector2(0.72, 0.72)
			q.mesh = tela
			q.material_override = Colores.parche_propio(cual)
			q.position = Vector3(0.05, 0.02, 0.03)
			nodo.add_child(q)
			nodo.rotation = Vector3(-0.10, -0.35, 0.05)
			camara.fov = 28.0
			camara.look_at_from_position(Vector3(0, 0.05, 2.7), Vector3(0, 0.0, 0))
		&"cuchillo":
			v.size = Vector2i(820, 520)
			var filo: StringName = traje.get(&"filo", &"cuchillo")
			if filo == &"":
				filo = &"cuchillo"
			for p: Array in [[Forja.filo(filo, traje.get(&"cuchillo", &"pavonado")), 0.62, Vector3(-0.05, 0.16, 0.05)], [Filos.funda(filo), -0.75, Vector3(-0.10, -0.10, -0.12)]]:
				var pieza: Node3D = p[0]
				pieza.transform = Transform3D(Basis(Vector3.BACK, p[1]) * Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)).scaled(Vector3.ONE * minf(8.4, 1.45 / -(Filos.TALLA[filo][0] as float))), p[2])
				nodo.add_child(pieza)
			# Sobre la lona doblada de la mesa
			m.poner(Molde.bloque(Vector3(4.2, 2.8, 0.1), 8.0), Colores.tela(Color("4a4836"), 2.2), Transform3D(Basis(), Vector3(0, 0, -0.34)))
			m.poner(Molde.bloque(Vector3(2.2, 2.8, 0.08), 8.0), Colores.tela(Color("565340"), 2.2), Transform3D(Basis(Vector3.BACK, 0.10), Vector3(-1.25, 0, -0.28)))
			camara.fov = 38.0
			camara.look_at_from_position(Vector3(0.05, -0.15, 3.5), Vector3(0.0, 0.0, 0))
		_:
			var o := Operador.new()
			o.traje = traje
			v.add_child(o)
			o.posar(id == &"uniforme")
			if id == &"uniforme":
				v.size = Vector2i(620, 940)
				o.rotation.y = PI - 0.25
				camara.fov = 22.0
				camara.look_at_from_position(Vector3(0, 1.45, 3.3), Vector3(0, 1.30, 0))
			else:
				v.size = Vector2i(700, 540)
				o.rotation.y = PI + 0.35
				camara.fov = 17.0
				camara.look_at_from_position(Vector3(0, 1.42, 2.3), Vector3(0, 1.32, 0))
	m.en(nodo)
