class_name Campamento
extends Node3D
## La base: una lona sobre el Mirador con sacos, cajas y la mesa del armero, y el valle de verdad al fondo.
## Solo existe mientras se está en la base.

const TOMAS := {        ## cámara: lugar, hacia dónde mira y campo
	&"entrada": [Vector3(-0.15, 1.55, 4.3), Vector3(0.10, 1.32, 0.0), 44.0],
	&"equipar": [Vector3(-0.02, 1.16, 4.7), Vector3(-0.02, 0.96, 0.0), 30.0],
	&"operador": [Vector3(0.25, 1.22, 4.25), Vector3(0.25, 0.98, 0.0), 32.0],
	&"espalda": [Vector3(1.05, 1.60, 2.1), Vector3(0.95, 1.36, 0.0), 30.0],
	&"mesa": [Vector3(-2.74, 1.42, 2.80), Vector3(-2.70, 1.06, 0.4), 39.0],
	&"rifle": [Vector3(-3.30, 1.42, 2.62), Vector3(-3.26, 1.06, 0.4), 38.0],
	&"muslo": [Vector3(1.62, 0.95, 1.5), Vector3(1.0, 0.72, 0.0), 26.0],
	&"pecho": [Vector3(0.80, 1.45, 2.0), Vector3(0.80, 1.32, 0.0), 32.0],
}
const SITIO := Vector3(0.0, 0.0, 1083.0)
const OPERADOR := Vector3(0.85, 0.0, 0.0)
const MESA := Vector3(-3.0, 0.0, 0.4)
const ALTO_MESA := 0.86

var juego: Principal
var operador := Operador.new()
var camara := Camera3D.new()
var _rifle := Node3D.new()
var _toma := &"entrada"
var vuelta := PI                 ## hacia dónde mira el operador
var con_rifle := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	position = SITIO
	position.y = juego.mundo.altura(SITIO.x, SITIO.z)
	_piso()
	_lona()
	_sacos()
	_cajas()
	_mesa()
	add_child(_rifle)
	add_child(operador)
	operador.position = OPERADOR + Vector3(0, _suelo(OPERADOR), 0)
	var sombra := MeshInstance3D.new()
	sombra.mesh = Mundo.malla_sombra()
	sombra.material_override = Mundo.material_sombra()
	add_child(sombra)
	sombra.global_transform = juego.mundo.plano_sombra(operador.global_position, 0.42, 0.9)
	camara.near = 0.05
	camara.far = 6000.0
	add_child(camara)
	vestir()
	encuadrar(&"entrada", true)


## Altura del terreno en un punto del campamento, desde su propio suelo.
func _suelo(p: Vector3) -> float:
	return juego.mundo.altura(SITIO.x + p.x, SITIO.z + p.z) - position.y


func vestir() -> void:
	operador.rehacer(juego.traje())
	operador.posar(con_rifle)
	for hijo in _rifle.get_children():
		_rifle.remove_child(hijo)
		hijo.queue_free()
	var r := Armeria.modelo(juego.inventario.puesto.id, juego.traje(), true)
	# Acostado sobre el bípode: la boca a la derecha y la mira arriba
	r.basis = Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0))
	r.position = MESA + Vector3(-0.05, _suelo(MESA) + ALTO_MESA + 0.275, 0.02)
	_rifle.add_child(r)


func posar(rifle: bool) -> void:
	if con_rifle != rifle:
		con_rifle = rifle
		vestir()


func encuadrar(cual: StringName, de_una := false) -> void:
	_toma = cual
	if de_una:
		_mover_camara(1.0)
	camara.make_current()


## Un punto del rifle de la mesa en la pantalla. `y` a lo largo, `z` hacia arriba, como en el modelo.
func en_rifle(p: Vector3) -> Vector2:
	return camara.unproject_position((_rifle.get_child(0) as Node3D).global_transform * p)


func en_operador(p: Vector3) -> Vector2:
	return camara.unproject_position(operador.global_transform * p)


func _process(delta: float) -> void:
	if not visible:
		return
	operador.rotation.y = vuelta
	operador.animar(0.0, delta)
	_mover_camara(1.0 - exp(-6.0 * delta))


func _mover_camara(t: float) -> void:
	var toma: Array = TOMAS[_toma]
	var meta := Transform3D(Basis(), toma[0] as Vector3).looking_at(toma[1])
	camara.transform = camara.transform.interpolate_with(meta, t)
	camara.fov = lerpf(camara.fov, toma[2], t)


# --- Lo que hay -------------------------------------------------------------------

func _piso() -> void:
	# Tierra pisada bajo la lona
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	for iz in n:
		for ix in n:
			var q: Array[Vector3] = []
			for d: Array in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
				var p := Vector3(-5.5 + 11.0 * (ix + d[0]) / n, 0, -3.4 + 7.6 * (iz + d[1]) / n)
				p.y = _suelo(p) + 0.025
				q.append(p)
			for p in q:
				var orilla := minf(minf(p.x + 5.5, 5.5 - p.x), minf(p.z + 3.4, 4.2 - p.z))
				st.set_color(Color(1, 1, 1, smoothstep(0.0, 1.4, orilla) * 0.9))
				st.add_vertex(p)
	st.generate_normals()
	var piso := MeshInstance3D.new()
	piso.mesh = st.commit()
	var tierra := Colores.tela(Color("7d6b52"), 0.8).duplicate() as StandardMaterial3D
	tierra.vertex_color_use_as_albedo = true
	tierra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	piso.material_override = tierra
	add_child(piso)
	var m := Molde.new()
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	for i in 70:
		var p := Vector3(azar.randf_range(-5, 5), 0, azar.randf_range(-3, 3.4))
		var r := azar.randf_range(0.015, 0.07)
		m.poner(Molde.bola(r, r * 0.55, r * 0.8), Colores.roca(), Transform3D(Basis(Vector3.UP, azar.randf() * TAU), p + Vector3(0, _suelo(p) + r * 0.2, 0)))
	m.en(self)


func _lona() -> void:
	var lona := Colores.tela(Color("4b4c38"), 1.6).duplicate() as StandardMaterial3D
	lona.cull_mode = BaseMaterial3D.CULL_DISABLED
	var techo := func(u: float, v: float) -> Vector3:
		# Cuelga entre los palos y baja hacia el frente
		var p := Vector3(lerpf(-5.0, 4.6, u), 0, lerpf(3.6, -1.9, v))
		p.y = 3.05 - 0.50 * v - 0.30 * sin(u * PI) * sin(v * PI) - 0.12 * absf(sin(u * PI * 3.0)) * v + 0.05 * sin(u * 17.0 + v * 9.0)
		return p
	_malla(techo, 26, 12, lona)
	var pared := func(u: float, v: float) -> Vector3:
		return Vector3(-4.75 + 0.16 * sin(u * 13.0) * v + 0.25 * v, lerpf(2.72 - 0.42 * u, 0.0, v), lerpf(3.4, -1.6, u))
	_malla(pared, 22, 8, lona)
	# Faldón enrollado del borde
	var m := Molde.new()
	var madera := Colores.madera()
	var soga := Colores.tela(Color("8a7a58"), 9.0)
	for p: Vector3 in [Vector3(-4.35, 0, -1.55), Vector3(3.75, 0, -1.55), Vector3(4.3, 0, 3.2)]:
		var alto := 2.62 if p.z < 0.0 else 3.05
		var palo := Molde.barra(p + Vector3(0, _suelo(p) - 0.2, 0), p + Vector3(0.05, alto, 0.03), 0.062, 0.050, 10)
		m.poner(palo[0], madera, palo[1])
		for k in 4:
			m.poner(Molde.tubo([[0.0, 0.066, 0.066], [0.018, 0.070, 0.070], [0.036, 0.066, 0.066]], 2.0, 10), soga, Transform3D(Basis(Vector3.BACK, 0.12), p + Vector3(0.04, alto - 0.30 + k * 0.036, 0.02)))
	var viga := Molde.barra(Vector3(-4.7, 2.66, -1.55), Vector3(4.4, 2.56, -1.55), 0.048, 0.042, 10)
	m.poner(viga[0], madera, viga[1])
	for lado: float in [-1.0, 1.0]:
		var a := Vector3(-4.35 if lado < 0.0 else 3.75, 2.5, -1.6)
		var b := a + Vector3(lado * 1.3, -2.5, -1.7)
		b.y = _suelo(b)
		var tensor := Molde.barra(a, b, 0.010, 0.010, 6)
		m.poner(tensor[0], soga, tensor[1])
	m.en(self)


func _malla(forma: Callable, nu: int, nv: int, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in nu:
		for k in nv:
			for d: Array in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
				st.add_vertex(forma.call(float(i + d[0]) / nu, float(k + d[1]) / nv))
	st.generate_normals()
	var pieza := MeshInstance3D.new()
	pieza.mesh = st.commit()
	pieza.material_override = material
	add_child(pieza)


func _sacos() -> void:
	var m := Molde.new()
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	var telas: Array[Material] = [Colores.tela(Color("9b8763"), 5.0), Colores.tela(Color("8d7a58"), 5.0), Colores.tela(Color("a5926e"), 5.0)]
	for fila in 3:
		for i in 17:
			var a := lerpf(-1.18, 1.10, (i + 0.5 * (fila % 2)) / 16.0)
			if fila == 2 and (i < 3 or i > 13):
				continue
			var p := Vector3(sin(a) * 4.0 + 0.2, 0, -cos(a) * 2.5 + 0.55)
			p.y = _suelo(p) + 0.09 + fila * 0.165
			var saco := Molde.tubo([[-0.29, 0.03, 0.05], [-0.26, 0.088, 0.13], [-0.10, 0.104, 0.165], [0.10, 0.104, 0.165], [0.26, 0.088, 0.13], [0.29, 0.03, 0.05]], 2.4, 14)
			var giro := Basis(Vector3.UP, -a * 0.75 + azar.randf_range(-0.08, 0.08)) * Basis(Vector3.BACK, PI * 0.5 + azar.randf_range(-0.05, 0.05))
			m.poner(saco, telas[azar.randi() % 3], Transform3D(giro, p))
	m.en(self)


func _cajas() -> void:
	var m := Molde.new()
	var madera := Colores.madera()
	var tabla := Colores.tela(Color("6d5a40"), 2.0)
	var verde := Colores.liso(Color("414a37"), 0.7)
	var hierro := Colores.metal()
	for c: Array in [[Vector3(2.55, 0, -0.75), Vector3(1.25, 0.62, 0.62), 0.22, tabla], [Vector3(-1.10, 0, -1.10), Vector3(0.95, 0.42, 0.48), -0.18, verde],
			[Vector3(2.45, 0.62, -0.80), Vector3(0.62, 0.30, 0.40), -0.10, verde], [Vector3(3.55, 0, 0.35), Vector3(0.55, 0.44, 0.36), 0.5, verde]]:
		var p: Vector3 = c[0]
		var medida: Vector3 = c[1]
		var t := Transform3D(Basis(Vector3.UP, c[2]), p + Vector3(0, _suelo(p) + medida.y * 0.5, 0))
		m.poner(Molde.bloque(medida, 18.0), c[3], t)
		m.poner(Molde.bloque(Vector3(medida.x * 1.015, medida.y * 0.16, medida.z * 1.03), 18.0), c[3], t.translated_local(Vector3(0, medida.y * 0.44, 0)))
		for x: float in [-0.32, 0.32]:
			m.poner(Molde.bloque(Vector3(0.055, medida.y * 1.02, medida.z * 1.05), 6.0), madera if c[3] == tabla else hierro, t.translated_local(Vector3(x * medida.x, 0, 0)))
			m.poner(Molde.bloque(Vector3(0.07, 0.09, 0.03), 5.0), hierro, t.translated_local(Vector3(x * medida.x, medida.y * 0.30, medida.z * 0.53)))
		if c[3] == tabla:
			for k in 3:
				m.poner(Molde.bloque(Vector3(medida.x * 1.01, 0.012, medida.z * 1.012), 18.0), hierro, t.translated_local(Vector3(0, -medida.y * 0.28 + k * medida.y * 0.24, 0)))
	m.en(self)


func _mesa() -> void:
	var m := Molde.new()
	var tabla := Colores.tela(Color("6e573d"), 2.2)
	var y := _suelo(MESA)
	for k in 5:
		m.poner(Molde.bloque(Vector3(2.55, 0.05, 0.205), 14.0), tabla, Transform3D(Basis(), MESA + Vector3(0, y + ALTO_MESA - 0.03, -0.44 + k * 0.215)))
	for x: float in [-1.15, 1.15]:
		for z: float in [-0.40, 0.40]:
			m.poner(Molde.bloque(Vector3(0.09, ALTO_MESA + 0.2, 0.09), 8.0), tabla, Transform3D(Basis(), MESA + Vector3(x, y + ALTO_MESA * 0.5 - 0.14, z)))
	# Tapete de goma, baqueta, cepillos, aceite, trapos, libreta y balas
	var arriba := MESA + Vector3(0, y + ALTO_MESA, 0)
	m.poner(Molde.bloque(Vector3(1.72, 0.012, 0.66), 14.0), Colores.liso(Color("1f2224"), 0.75), Transform3D(Basis(Vector3.UP, 0.03), arriba + Vector3(0.0, 0.0, 0.10)))
	var baqueta := Molde.barra(arriba + Vector3(-0.52, 0.018, 0.30), arriba + Vector3(0.12, 0.018, 0.22), 0.0055, 0.0045, 8)
	m.poner(baqueta[0], Colores.laton(), baqueta[1])
	var mango := Molde.barra(arriba + Vector3(-0.66, 0.020, 0.317), arriba + Vector3(-0.51, 0.020, 0.299), 0.015, 0.012, 10)
	m.poner(mango[0], Colores.laton(), mango[1])
	for i in 2:
		var cepillo := Molde.barra(arriba + Vector3(-0.20 + i * 0.16, 0.018, 0.375), arriba + Vector3(-0.09 + i * 0.16, 0.018, 0.360), 0.011, 0.011, 8)
		m.poner(cepillo[0], Colores.cobre() if i == 0 else Colores.tela(Color("2c2a26"), 9.0), cepillo[1])
	m.poner(Molde.tubo([[0.0, 0.026, 0.026], [0.095, 0.026, 0.026], [0.110, 0.012, 0.012], [0.118, 0.014, 0.014], [0.150, 0.003, 0.003]], 2.0, 14), Colores.liso(Color("d3cdbb"), 0.5), Transform3D(Basis(), arriba + Vector3(0.10, 0.006, -0.02)))
	m.poner(Molde.tubo([[0.028, 0.0265, 0.0265], [0.070, 0.0265, 0.0265]], 2.0, 14), Colores.liso(Color("9c4028"), 0.6), Transform3D(Basis(), arriba + Vector3(0.10, 0.006, -0.02)))
	for t: Array in [[Vector3(-0.28, 0.010, 0.18), 0.3], [Vector3(0.62, 0.010, 0.06), -0.4]]:
		m.poner(Molde.bloque(Vector3(0.15, 0.012, 0.11), 3.0), Colores.tela(Color("b9ad92"), 9.0), Transform3D(Basis(Vector3.UP, t[1]), arriba + (t[0] as Vector3)))
	for lado: float in [-1.0, 1.0]:
		m.poner(Molde.bloque(Vector3(0.150, 0.016, 0.205), 14.0), Colores.liso(Color("ddd4bb"), 0.9), Transform3D(Basis(Vector3.UP, -0.22) * Basis(Vector3.BACK, lado * 0.06), arriba + Vector3(0.62 + lado * 0.076, 0.018, 0.33 + lado * 0.017)))
	m.poner(Molde.bloque(Vector3(0.335, 0.010, 0.225), 14.0), Colores.liso(Color("5c3c26"), 0.7), Transform3D(Basis(Vector3.UP, -0.22), arriba + Vector3(0.62, 0.006, 0.33)))
	for k in 9:
		m.poner(Molde.bloque(Vector3(0.105, 0.001, 0.0022), 5.0), Colores.liso(Color("6a645a"), 0.9), Transform3D(Basis(Vector3.UP, -0.22) * Basis(Vector3.BACK, -0.06), arriba + Vector3(0.548, 0.0245, 0.255 + k * 0.018)))
	for b: Array in [[Vector3(0.36, 0.0, 0.02), true], [Vector3(0.40, 0.0, 0.05), true], [Vector3(0.44, 0.012, 0.14), false], [Vector3(0.30, 0.012, 0.18), false]]:
		var t := Transform3D(Basis() if b[1] else Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, PI * 0.5), arriba + (b[0] as Vector3))
		m.poner(Molde.tubo([[0.0, 0.0075, 0.0075], [0.062, 0.0073, 0.0073], [0.070, 0.0050, 0.0050]], 2.0, 10), Colores.laton(), t)
		m.poner(Molde.tubo([[0.070, 0.0046, 0.0046], [0.088, 0.0030, 0.0030], [0.098, 0.0004, 0.0004]], 2.0, 10), Colores.cobre(), t)
	m.en(self)
