class_name Campamento
extends Node3D
## La base: una lona sobre el Mirador con sacos, cajas y la mesa del armero, y el valle de verdad al fondo.
## Solo existe mientras se está en la base.

const TOMAS := {        ## cámara: lugar, hacia dónde mira y campo
	&"entrada": [Vector3(-0.55, 1.42, 4.35), Vector3(0.12, 0.92, 0.0), 42.0],
	&"equipar": [Vector3(0.0, 1.16, 5.0), Vector3(0.0, 0.93, 0.0), 30.0],
	&"operador": [Vector3(0.25, 1.22, 4.25), Vector3(0.25, 0.98, 0.0), 32.0],
	&"espalda": [Vector3(1.05, 1.60, 2.1), Vector3(0.95, 1.36, 0.0), 30.0],
	&"mesa": [Vector3(-2.74, 1.42, 2.80), Vector3(-2.70, 1.06, 0.4), 39.0],
	&"rifle": [Vector3(-3.30, 1.42, 2.62), Vector3(-3.26, 1.06, 0.4), 38.0],
	&"vestir": [Vector3(0.86, 1.10, 4.7), Vector3(0.86, 0.92, 0.0), 30.0],
	&"v_cabeza": [Vector3(0.86, 1.74, 1.9), Vector3(0.86, 1.66, 0.0), 28.0],
	&"v_cuello": [Vector3(0.86, 1.58, 1.45), Vector3(0.86, 1.47, 0.0), 26.0],
	&"v_torso": [Vector3(0.86, 1.42, 2.7), Vector3(0.86, 1.24, 0.0), 30.0],
	&"v_reloj": [Vector3(1.42, 1.14, 1.10), Vector3(1.15, 0.95, 0.0), 27.0],
	&"v_guantes": [Vector3(0.42, 1.10, 1.35), Vector3(0.56, 0.92, 0.0), 28.0],
	&"v_pantalon": [Vector3(0.86, 0.85, 2.6), Vector3(0.86, 0.58, 0.0), 30.0],
	&"v_botas": [Vector3(0.62, 0.70, 1.7), Vector3(0.86, 0.14, 0.0), 30.0],
	&"v_muslo": [Vector3(1.10, 0.95, 1.5), Vector3(0.90, 0.72, 0.0), 26.0],
	&"muslo": [Vector3(1.62, 0.95, 1.5), Vector3(1.0, 0.72, 0.0), 26.0],
	&"pecho": [Vector3(0.80, 1.45, 2.0), Vector3(0.80, 1.32, 0.0), 32.0],
}
const SITIO := Vector3(0.0, 0.0, 1083.0)
const OPERADOR := Vector3(0.85, 0.0, 0.0)
const MESA := Vector3(-3.0, 0.0, 0.4)
const ALTO_MESA := 0.86
const BANCO := Vector3(1.02, 0.0, 0.02)          ## donde se sienta en la entrada
const FOGATA := Vector3(-0.08, 0.0, 0.92)
const ALTO_BANCO := 0.44

var juego: Principal
var operador := Operador.new()
var camara := Camera3D.new()
var _rifle := Node3D.new()
var _toma := &"entrada"
var _sombra := MeshInstance3D.new()
var vuelta := PI                 ## hacia dónde mira el operador
var con_rifle := true
var _en_mesa: Objeto
var sentado := false             ## en la entrada, junto a la fogata
var _hogar := Node3D.new()       ## fogata, banco y lo que hay alrededor
var _apoyado := Node3D.new()     ## el rifle, recostado en el banco
var _fuego: OmniLight3D
var _farol: OmniLight3D
var _malvavisco: MeshInstance3D
var _dorado := 0.0               ## cuánto se ha tostado, de 0 a 1
var _tiempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	position = SITIO
	position.y = juego.mundo.altura(SITIO.x, SITIO.z)
	_piso()
	_lona()
	_sacos()
	_cajas()
	_mesa()
	_fogata()
	_luces()
	add_child(_rifle)
	add_child(operador)
	operador.position = OPERADOR + Vector3(0, _suelo(OPERADOR), 0)
	var sombra := _sombra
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
	if sentado:
		# Se quita la mochila y deja el arma al lado
		operador.rehacer(juego.traje().merged({&"mochila": &"", &"capa": &"", &"larga": &"", &"panel": &"", &"rol": &""}, true))
		_malvavisco = operador.sentar()
		_tostar()
	else:
		operador.rehacer(juego.traje())
		operador.posar(con_rifle)
	_acomodar_operador()
	for hijo in _apoyado.get_children():
		_apoyado.remove_child(hijo)
		hijo.queue_free()
	var suyo := Armeria.del_sitio(juego.traje(), &"rifle")
	suyo.basis = Basis(Vector3.BACK, 0.20) * Basis(Vector3.RIGHT, PI - 0.14)
	suyo.position = BANCO + Vector3(0.86, _suelo(BANCO) + 0.68, -0.12)
	_apoyado.add_child(suyo)
	mostrar_arma(_en_mesa if _en_mesa != null else juego.inventario.puesto)


## Pone esa arma en la mesa, con su acabado y su cargador. `prueba`: un acabado que todavía no se compra.
func mostrar_arma(o: Objeto, prueba := &"") -> void:
	_en_mesa = o
	for hijo in _rifle.get_children():
		_rifle.remove_child(hijo)
		hijo.queue_free()
	var t := juego.traje()
	var puesta := o in juego.inventario.arnes.objetos or o in juego.inventario.colgada.objetos or o in juego.inventario.pistolera.objetos
	if not puesta:
		t.merge({&"clip": &"", &"laser": &"", &"rejilla": false}, true)
	var acabado := prueba if prueba != &"" else (o.acabado if o.acabado != &"" else &"fabrica")
	var ranura: StringName = Armeria.ARMAS[o.id].ranura
	var que := "rifle" if ranura == &"principal" else String(ranura)
	t[&"arma" if ranura == &"principal" else StringName("acabado_" + que)] = acabado
	t[StringName("cargador_" + que)] = o.montado
	for cual in Objeto.PIEZAS:
		t[cual] = o.get(cual)
	var r := Armeria.modelo(o.id, t, true)
	# Acostada sobre el bípode o el cargador: la boca a la derecha y la mira arriba
	var escala: float = 1.0 if ranura == &"principal" else (1.12 if ranura == &"larga" else 2.6)
	var alto: float = 0.275 if ranura == &"principal" else (0.30 if ranura == &"larga" else 0.34)
	r.basis = Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)).scaled(Vector3.ONE * escala)
	r.position = MESA + Vector3(-0.05, _suelo(MESA) + ALTO_MESA + alto, 0.02)
	_rifle.add_child(r)


func posar(rifle: bool, en_el_banco := false) -> void:
	if con_rifle != rifle or sentado != en_el_banco:
		con_rifle = rifle
		sentado = en_el_banco
		vestir()


func _acomodar_operador() -> void:
	var donde := BANCO if sentado else OPERADOR
	operador.position = donde + Vector3(0, _suelo(donde) + (ALTO_BANCO if sentado else 0.0), 0)
	_hogar.visible = sentado
	_sombra.visible = not sentado
	operador.rotation.y = _hacia_el_fuego() if sentado else vuelta


func _hacia_el_fuego() -> float:
	return atan2(-(FOGATA.x - BANCO.x), -(FOGATA.z - BANCO.z)) - 0.10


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
	_tiempo += delta
	operador.rotation.y = _hacia_el_fuego() if sentado else vuelta
	operador.animar(0.0, delta)
	var noche := juego.campana.es_noche()
	var late := sin(_tiempo * 9.0) * 0.10 + sin(_tiempo * 23.0 + 1.0) * 0.07 + sin(_tiempo * 4.1) * 0.08
	_fuego.light_energy = (2.1 if noche else 0.9) * (1.0 + late) if sentado else 0.0
	_farol.light_energy = 2.6 if noche else 0.0
	if sentado:
		_dorado = minf(1.0, _dorado + delta / 26.0)
		_tostar()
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


## La fogata del campamento: piedras, leños cruzados, brasas, llamas y chispas. Al lado, un banco de tronco.
func _fogata() -> void:
	add_child(_hogar)
	_hogar.add_child(_apoyado)
	var m := Molde.new()
	var y := _suelo(FOGATA)
	var azar := RandomNumberGenerator.new()
	azar.seed = 21
	for k in 11:
		var a := TAU * k / 11.0
		var r := azar.randf_range(0.075, 0.105)
		m.poner(Molde.bola(r, r * 0.72, r * 0.85), Colores.roca(), Transform3D(Basis(Vector3.UP, azar.randf() * TAU), FOGATA + Vector3(cos(a) * 0.40, y + r * 0.45, sin(a) * 0.40)))
	var carbon := Colores.tela(Color("1a1613"), 6.0)
	m.poner(Molde.tubo([[0.0, 0.34, 0.34], [0.03, 0.30, 0.30], [0.045, 0.12, 0.12]], 2.0, 18), carbon, Transform3D(Basis(), FOGATA + Vector3(0, y, 0)))
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		var tronco := Molde.barra(FOGATA + Vector3(cos(a) * 0.30, y + 0.04, sin(a) * 0.30), FOGATA + Vector3(cos(a) * 0.03, y + 0.30, sin(a) * 0.03), 0.034, 0.026, 9)
		m.poner(tronco[0], Colores.madera() if k % 2 == 0 else carbon, tronco[1])
	# Banco: medio tronco sobre dos tacos
	var suelo := _suelo(BANCO)
	var gira := Basis(Vector3.UP, -0.885)
	var corteza := Colores.tela(Color("4d3b28"), 5.0)
	var tabla := Colores.tela(Color("8a6a45"), 2.4)
	m.poner(Molde.tubo([[-0.72, 0.10, 0.17], [-0.70, 0.11, 0.18], [0.70, 0.11, 0.18], [0.72, 0.10, 0.17]], 2.0, 16), corteza, Transform3D(gira * Basis(Vector3.BACK, PI * 0.5), BANCO + Vector3(0, suelo + ALTO_BANCO - 0.105, 0)))
	m.poner(Molde.bloque(Vector3(1.40, 0.03, 0.30), 10.0), tabla, Transform3D(gira, BANCO + Vector3(0, suelo + ALTO_BANCO - 0.012, 0)))
	for lado: float in [-0.48, 0.48]:
		m.poner(Molde.tubo([[0.0, 0.12, 0.12], [ALTO_BANCO - 0.18, 0.11, 0.11]], 2.0, 14), corteza, Transform3D(Basis(), BANCO + gira * Vector3(lado, 0, 0) + Vector3(0, suelo, 0)))
	# Bolsa de malvaviscos y taza, al alcance
	var al_lado := BANCO + gira * Vector3(0.50, 0, 0.0) + Vector3(0, suelo + ALTO_BANCO, 0)
	m.poner(Molde.bloque(Vector3(0.16, 0.13, 0.09), 4.0), Colores.liso(Color("d9dfe4"), 0.35), Transform3D(Basis(Vector3.UP, 0.3), al_lado + Vector3(0, 0.065, 0)))
	m.poner(Molde.bloque(Vector3(0.165, 0.05, 0.094), 4.0), Colores.liso(Color("b5483c"), 0.4), Transform3D(Basis(Vector3.UP, 0.3), al_lado + Vector3(0, 0.07, 0)))
	for k in 3:
		m.poner(Molde.bola(0.022, 0.020, 0.022), Colores.liso(Color("f4efe6"), 0.9), Transform3D(Basis(), al_lado + Vector3(0.02 * k - 0.02, 0.14 + 0.006 * (k % 2), 0.01 * k)))
	# Leña de repuesto
	for k in 5:
		var p := FOGATA + Vector3(-0.95 + 0.09 * (k % 3), 0.06 + 0.10 * (k / 3), 0.10)
		p.y += _suelo(FOGATA + Vector3(-0.95, 0, 0.1))
		var leno := Molde.barra(p + Vector3(0, 0, -0.24), p + Vector3(0.02, 0, 0.24), 0.050, 0.046, 10)
		m.poner(leno[0], Colores.madera(), leno[1])
	m.en(_hogar)
	var brasas := MeshInstance3D.new()
	brasas.mesh = Molde.tubo([[0.0, 0.24, 0.24], [0.03, 0.16, 0.16], [0.05, 0.05, 0.05]], 2.0, 16)
	var roja := StandardMaterial3D.new()
	roja.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	roja.albedo_color = Color(0.60, 0.13, 0.03)
	roja.disable_fog = true
	brasas.material_override = roja
	brasas.position = FOGATA + Vector3(0, y + 0.03, 0)
	_hogar.add_child(brasas)
	for k in 3:
		var llama := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.62 - k * 0.10, 0.92 - k * 0.17)
		q.center_offset = Vector3(0, q.size.y * 0.5, 0)
		llama.mesh = q
		var material := ShaderMaterial.new()
		material.shader = preload("res://juego/fuego.gdshader")
		material.set_shader_parameter("desfase", k * 3.7)
		material.set_shader_parameter("fuerza", 0.85 - k * 0.12)
		llama.material_override = material
		llama.position = FOGATA + Vector3([0.0, -0.09, 0.08][k], y + 0.05, [0.0, 0.05, -0.04][k])
		llama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hogar.add_child(llama)
	var chispas := CPUParticles3D.new()
	chispas.amount = 14
	chispas.lifetime = 1.8
	chispas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	chispas.emission_sphere_radius = 0.14
	chispas.direction = Vector3.UP
	chispas.spread = 16.0
	chispas.gravity = Vector3(0.10, 0.35, 0.0)
	chispas.initial_velocity_min = 0.35
	chispas.initial_velocity_max = 0.85
	chispas.scale_amount_min = 0.5
	var punto := SphereMesh.new()
	punto.radius = 0.006
	punto.height = 0.012
	punto.radial_segments = 5
	punto.rings = 3
	var arde := roja.duplicate() as StandardMaterial3D
	arde.albedo_color = Color(1.0, 0.62, 0.22)
	punto.material = arde
	chispas.mesh = punto
	chispas.position = FOGATA + Vector3(0, y + 0.35, 0)
	_hogar.add_child(chispas)


## De noche se ve: el fuego y un farol colgado de la viga.
func _luces() -> void:
	_fuego = OmniLight3D.new()
	_fuego.light_color = Color(1.0, 0.62, 0.30)
	_fuego.omni_range = 7.5
	_fuego.omni_attenuation = 1.1
	_fuego.position = FOGATA + Vector3(0.05, _suelo(FOGATA) + 0.62, 0.12)
	add_child(_fuego)
	_farol = OmniLight3D.new()
	_farol.light_color = Color(1.0, 0.86, 0.66)
	_farol.omni_range = 9.0
	_farol.omni_attenuation = 0.9
	_farol.position = Vector3(-0.75, 2.25, 2.3)
	add_child(_farol)
	var m := Molde.new()
	var cuelga := Vector3(-1.75, 2.18, -1.42)
	m.poner(Molde.tubo([[0.0, 0.055, 0.055], [0.02, 0.060, 0.060], [0.03, 0.045, 0.045]], 2.0, 14), Colores.metal(), Transform3D(Basis(), cuelga))
	m.poner(Molde.tubo([[0.17, 0.045, 0.045], [0.19, 0.060, 0.060], [0.24, 0.018, 0.018]], 2.0, 14), Colores.metal(), Transform3D(Basis(), cuelga))
	var cable := Molde.barra(cuelga + Vector3(0, 0.23, 0), cuelga + Vector3(0, 0.44, 0), 0.004, 0.004, 5)
	m.poner(cable[0], Colores.metal(), cable[1])
	m.en(self)
	var vidrio := MeshInstance3D.new()
	vidrio.mesh = Molde.tubo([[0.03, 0.040, 0.040], [0.10, 0.048, 0.048], [0.17, 0.040, 0.040]], 2.0, 14)
	var brilla := StandardMaterial3D.new()
	brilla.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brilla.albedo_color = Color(1.0, 0.85, 0.58)
	vidrio.material_override = brilla
	vidrio.position = cuelga
	add_child(vidrio)


## Del blanco al dorado, y vuelve a empezar con uno nuevo.
func _tostar() -> void:
	if not is_instance_valid(_malvavisco):
		return
	if _dorado >= 1.0:
		_dorado = 0.0
	(_malvavisco.material_override as StandardMaterial3D).albedo_color = Color("f6f0e4").lerp(Color("b97a35"), _dorado * _dorado)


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
