class_name Campamento
extends Node3D
## La base: una lona sobre el Mirador con sacos, cajas y la mesa del armero, y el valle de verdad al fondo.
## Solo existe mientras se está en la base.

const TOMAS := {        ## cámara: lugar, hacia dónde mira y campo
	&"entrada": [Vector3(0.0, 1.30, 4.0), Vector3(0.0, 1.10, 0.0), 33.6],
	&"equipar": [Vector3(-0.85, 1.16, 4.4), Vector3(-0.85, 0.96, 0.0), 32.0],
	&"operador": [Vector3(-0.60, 1.22, 4.1), Vector3(-0.60, 0.98, 0.0), 32.0],
	&"espalda": [Vector3(0.20, 1.60, 2.1), Vector3(0.10, 1.36, 0.0), 30.0],
	&"mesa": [Vector3(-2.74, 1.42, 2.80), Vector3(-2.70, 1.06, 0.4), 39.0],
	&"cerca": [Vector3(-3.02, 1.50, 1.95), Vector3(-2.98, 1.02, 0.4), 36.0],
	&"rifle": [Vector3(-3.30, 1.42, 2.62), Vector3(-3.26, 1.06, 0.4), 38.0],
	&"vestir": [Vector3(0.0, 1.10, 4.4), Vector3(0.0, 0.94, 0.0), 30.0],
	&"v_cabeza": [Vector3(0.0, 1.80, 1.9), Vector3(0.0, 1.71, 0.0), 24.0],
	&"v_cuello": [Vector3(0.0, 1.62, 1.45), Vector3(0.0, 1.50, 0.0), 26.0],
	&"v_torso": [Vector3(0.0, 1.44, 2.7), Vector3(0.0, 1.27, 0.0), 30.0],
	&"v_reloj": [Vector3(0.62, 1.10, 1.10), Vector3(0.33, 0.96, 0.0), 24.0],
	&"v_guantes": [Vector3(-0.44, 1.04, 1.35), Vector3(-0.30, 0.90, 0.0), 26.0],
	&"v_pantalon": [Vector3(0.0, 0.85, 2.6), Vector3(0.0, 0.58, 0.0), 30.0],
	&"v_botas": [Vector3(-0.24, 0.70, 1.7), Vector3(0.0, 0.14, 0.0), 30.0],
	&"v_muslo": [Vector3(0.24, 0.95, 1.5), Vector3(0.06, 0.74, 0.0), 26.0],
	&"muslo": [Vector3(0.77, 0.95, 1.5), Vector3(0.15, 0.72, 0.0), 26.0],
	&"pecho": [Vector3(-0.05, 1.45, 2.0), Vector3(-0.05, 1.32, 0.0), 32.0],
}
const SITIO := Vector3(0.0, 0.0, 1083.0)
const OPERADOR := Vector3.ZERO
const MESA := Vector3(-3.0, 0.0, 0.4)
const ALTO_MESA := 0.86
const FOGATA := Vector3(0.80, 0.0, -1.55)       ## donde está pintada en el fondo
const FAROL := Vector3(-0.965, 1.86, -1.43)
const BANCO := Vector3(1.42, 0.0, -1.80)        ## la punta del banco del fondo
const ALTO_BANCO := 0.42
const LEJOS := 8.0                              ## del ojo de la entrada al fondo

var juego: Principal
var operador := Operador.new()
var camara := Camera3D.new()
var _rifle := Node3D.new()
var _toma := &"entrada"
var _sombra := MeshInstance3D.new()
var vuelta := PI                 ## hacia dónde mira el operador
var con_rifle := true
var _en_mesa: Objeto
var sentado := false             ## junto a la fogata, con un malvavisco
var _fondo := ShaderMaterial.new()
var _cielo := Environment.new()
var _sol := DirectionalLight3D.new()
var _contra := DirectionalLight3D.new()
var _fuego: OmniLight3D
var _farol: OmniLight3D
var _llamas: Array[ShaderMaterial] = []
var _hogar := Node3D.new()       ## las llamas, las chispas y el humo
var _taller := Node3D.new()      ## la mesa del armero: solo se dibuja cuando se mira
var _lona_mesa: SpotLight3D
var _malvavisco: MeshInstance3D
var _dorado := 0.0               ## cuánto se ha tostado, de 0 a 1
var _tiempo := 0.0
var _borroso := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	position = SITIO
	_telon()
	_fogata()
	_luces()
	add_child(_taller)
	_mesa()
	_taller.add_child(_rifle)
	operador.detallado = not Arranque.seguro
	add_child(operador)
	operador.position = OPERADOR
	var suelo := PlaneMesh.new()
	suelo.size = Vector2(2.4, 2.0)
	_sombra.mesh = suelo
	var pisa := ShaderMaterial.new()
	pisa.shader = preload("res://juego/pisada.gdshader")
	_sombra.material_override = pisa
	_sombra.position.y = 0.004
	add_child(_sombra)
	camara.near = 0.05
	camara.far = 60.0
	_cielo.background_mode = Environment.BG_COLOR
	_cielo.background_color = Color.BLACK
	_cielo.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_cielo.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	camara.environment = _cielo
	add_child(camara)
	vestir()
	encuadrar(&"entrada", true)
	_apagar_el_valle.call_deferred()


## Desde la base no se ve el valle: no se dibuja nada de él, y el teléfono descansa.
func _apagar_el_valle() -> void:
	for hijo in juego.get_children():
		if hijo is Node3D and hijo != self:
			(hijo as Node3D).visible = false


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
	mostrar_arma(_en_mesa if _en_mesa != null else juego.inventario.puesto)


var prueba_de := {}                  ## camuflaje, amuleto o calcomanías que se están probando sin poner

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
	t[&"mira_de"] = o.mira
	var r := Armeria.modelo(o.id, t, true)
	Apariencia.vestir(r, o.id, Apariencia.de(o).merged(prueba_de, true))
	# En la mesa se mira el lado del cerrojo: el amuleto pasa a este costado para que se vea
	var dije := r.get_node_or_null(^"amuleto") as Node3D
	if dije != null:
		dije.position.x = -dije.position.x
		dije.rotation.z = PI
	# Acostada sobre el bípode o el cargador: la boca a la derecha y la mira arriba
	var escala: float = 1.0 if ranura == &"principal" else (1.12 if ranura == &"larga" else 2.6)
	var alto: float = 0.275 if ranura == &"principal" else (0.30 if ranura == &"larga" else 0.34)
	r.basis = Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)).scaled(Vector3.ONE * escala)
	r.position = MESA + Vector3(-0.05, ALTO_MESA + alto, 0.02)
	_rifle.add_child(r)


func posar(rifle: bool, en_el_banco := false) -> void:
	if con_rifle != rifle or sentado != en_el_banco:
		con_rifle = rifle
		sentado = en_el_banco
		vestir()


func _acomodar_operador() -> void:
	operador.position = BANCO + Vector3(0, ALTO_BANCO, 0) if sentado else OPERADOR
	_sombra.visible = not sentado
	operador.rotation.y = _hacia_el_fuego() if sentado else vuelta


func _hacia_el_fuego() -> float:
	return atan2(-(FOGATA.x - BANCO.x), -(FOGATA.z - BANCO.z)) + 0.55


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


## Dónde queda la fogata en la pantalla, para poder tocarla.
func en_fogata() -> Vector2:
	return camara.unproject_position(global_transform * (FOGATA + Vector3(0, 0.25, 0)))


func _process(delta: float) -> void:
	if not visible:
		return
	_tiempo += delta
	operador.rotation.y = _hacia_el_fuego() if sentado else vuelta
	operador.animar(0.0, delta)
	_iluminar()
	if sentado:
		_dorado = minf(1.0, _dorado + delta / 26.0)
		_tostar()
	_mover_camara(1.0 - exp(-6.0 * delta))


## La luz de la hora: el mismo sol para el fondo y para el soldado, y el fuego que tiembla en los dos.
func _iluminar() -> void:
	var hora := juego.campana.hora()
	var dia := smoothstep(5.4, 7.6, hora) * (1.0 - smoothstep(17.2, 19.0, hora))
	var bajo := dia * (1.0 - smoothstep(6.6, 9.0, hora) * (1.0 - smoothstep(15.6, 17.6, hora)))
	var noche := 1.0 - dia
	var gris := 1.0 if juego.campana.lluvia else 0.0
	var late := 1.0 + sin(_tiempo * 9.0) * 0.07 + sin(_tiempo * 23.0 + 1.0) * 0.05 + sin(_tiempo * 4.1) * 0.06
	var pende := 1.0 + sin(_tiempo * 1.7) * 0.02
	var tinte := Color(1, 1, 1).lerp(Color(1.12, 0.84, 0.62), bajo * 0.8)
	_fondo.set_shader_parameter("de_dia", Vector3(tinte.r, tinte.g, tinte.b) * dia)
	_fondo.set_shader_parameter("de_noche", noche * 1.3)
	_fondo.set_shader_parameter("luz_farol", (0.04 + 0.81 * noche) * pende)
	_fondo.set_shader_parameter("luz_fuego", (0.14 + 0.80 * noche) * late)
	_fondo.set_shader_parameter("lluvia", gris)
	_sol.light_energy = (0.56 - 0.20 * gris) * dia + 0.34 * noche
	_sol.light_color = Color(1.0, 0.95, 0.87).lerp(Color(1.0, 0.72, 0.48), bajo).lerp(Color(1.0, 0.70, 0.42), noche)   # de noche, el farol le da de frente
	_contra.light_energy = (0.58 - 0.32 * gris) * dia + 0.07 * noche
	_contra.light_color = Color(1.0, 0.90, 0.76).lerp(Color(1.0, 0.62, 0.36), bajo).lerp(Color(0.55, 0.70, 1.0), noche)
	_cielo.ambient_light_color = Color(0.90, 0.89, 0.86).lerp(Color(0.34, 0.42, 0.62), noche)
	_cielo.ambient_light_energy = 0.35 * dia + 0.30 * noche
	_fuego.light_energy = (0.55 + 1.5 * noche) * late * (1.6 if sentado else 1.0)
	_farol.light_energy = (0.15 + 1.5 * noche) * pende
	_lona_mesa.light_energy = 0.72 + 0.6 * noche
	for m in _llamas:
		m.set_shader_parameter("fuerza", 1.0 + 0.10 * late)


func _mover_camara(t: float) -> void:
	var toma: Array = TOMAS[_toma]
	var meta := Transform3D(Basis(), toma[0] as Vector3).looking_at(toma[1])
	camara.transform = camara.transform.interpolate_with(meta, t)
	camara.fov = lerpf(camara.fov, toma[2], t)
	_taller.visible = camara.position.x < -1.2
	_hogar.visible = not _taller.visible
	operador.visible = camara.position.x > -2.4
	# Cuanto más cerca del soldado, más desenfocado queda el fondo
	var quiere := 0.0 if _toma == &"entrada" else (3.4 if _toma in [&"mesa", &"rifle", &"cerca"] else clampf(4.6 - camara.position.z, 1.4, 4.2))
	_borroso = lerpf(_borroso, quiere, t)
	_fondo.set_shader_parameter("borroso", _borroso)


# --- Lo que hay -------------------------------------------------------------------

## El fondo calculado en Blender (`herramientas/blender/base.py`), puesto donde lo vio su cámara.
func _telon() -> void:
	var ojo: Vector3 = TOMAS[&"entrada"][0]
	var mira: Vector3 = ((TOMAS[&"entrada"][1] as Vector3) - ojo).normalized()
	var alto := 2.0 * LEJOS * tan(deg_to_rad(TOMAS[&"entrada"][2] * 0.5))
	var q := QuadMesh.new()
	q.size = Vector2(alto * 2688.0 / 1152.0 * 1.5, alto * 1.6)
	var telon := MeshInstance3D.new()
	telon.mesh = q
	_fondo.shader = preload("res://juego/fondo_base.gdshader")
	for cual: String in ["dia", "noche", "farol", "fuego"]:
		_fondo.set_shader_parameter(cual, load("res://fondos/base_%s.jpg" % cual))
	_fondo.render_priority = -10
	telon.material_override = _fondo
	telon.transform = Transform3D(Basis(), ojo + mira * LEJOS).looking_at(ojo + mira * (LEJOS * 2.0))
	add_child(telon)


## Las llamas y las chispas de verdad, sobre la leña del fondo.
func _fogata() -> void:
	add_child(_hogar)
	for k in 4:
		var llama := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.60 - k * 0.09, [0.82, 0.60, 0.52, 0.40][k])
		q.center_offset = Vector3(0, q.size.y * 0.5, 0)
		llama.mesh = q
		var material := ShaderMaterial.new()
		material.shader = preload("res://juego/fuego.gdshader")
		material.set_shader_parameter("desfase", k * 3.7)
		llama.material_override = material
		_llamas.append(material)
		llama.position = FOGATA + Vector3([0.0, -0.11, 0.10, 0.02][k], 0.10, [0.0, 0.05, 0.03, 0.10][k])
		llama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hogar.add_child(llama)
	var arde := StandardMaterial3D.new()
	arde.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arde.albedo_color = Color(1.0, 0.62, 0.22)
	var punto := SphereMesh.new()
	punto.radius = 0.006
	punto.height = 0.012
	punto.radial_segments = 5
	punto.rings = 3
	punto.material = arde
	var chispas := _particulas(16, 1.9, punto)
	chispas.spread = 16.0
	chispas.initial_velocity_min = 0.35
	chispas.initial_velocity_max = 0.90
	chispas.position = FOGATA + Vector3(0, 0.40, 0)
	# Humo tenue que se va con el viento
	var nube := QuadMesh.new()
	nube.size = Vector2(0.42, 0.42)
	var gris := StandardMaterial3D.new()
	gris.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gris.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gris.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	gris.vertex_color_use_as_albedo = true
	var suave := GradientTexture2D.new()
	suave.fill = GradientTexture2D.FILL_RADIAL
	suave.fill_from = Vector2(0.5, 0.5)
	suave.fill_to = Vector2(0.5, 0.0)
	suave.gradient = Gradient.new()
	suave.gradient.colors = PackedColorArray([Color(0.62, 0.62, 0.62, 0.16), Color(0.62, 0.62, 0.62, 0.0)])
	suave.width = 64
	suave.height = 64
	gris.albedo_texture = suave
	nube.material = gris
	var humo := _particulas(9, 4.2, nube)
	humo.spread = 10.0
	humo.initial_velocity_min = 0.30
	humo.initial_velocity_max = 0.48
	humo.scale_amount_min = 0.7
	humo.scale_amount_max = 1.7
	var va := Gradient.new()
	va.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	va.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	humo.color_ramp = va
	humo.position = FOGATA + Vector3(0, 0.62, -0.05)


func _particulas(cuantas: int, dura: float, malla: Mesh) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = cuantas
	p.lifetime = dura
	p.preprocess = dura
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.14
	p.direction = Vector3.UP
	p.gravity = Vector3(0.10, 0.30, 0.0)
	p.scale_amount_min = 0.5
	p.mesh = malla
	_hogar.add_child(p)
	return p


func _luces() -> void:
	# De frente y a la derecha, por la boca de la carpa; y a contraluz, el sol del valle
	_sol.transform = Transform3D(Basis(), Vector3(2.6, 3.0, 3.6)).looking_at(Vector3(0, 0.9, 0))
	_sol.shadow_enabled = true
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sol.directional_shadow_max_distance = 9.0
	_sol.shadow_blur = 1.6
	_sol.shadow_opacity = 0.75
	add_child(_sol)
	_contra.transform = Transform3D(Basis(), Vector3(4.0, 3.4, -3.4)).looking_at(Vector3.ZERO)
	add_child(_contra)
	_fuego = OmniLight3D.new()
	_fuego.light_color = Color(1.0, 0.50, 0.20)
	_fuego.omni_range = 5.0
	_fuego.omni_attenuation = 1.3
	_fuego.position = FOGATA + Vector3(0, 0.55, 0.25)
	add_child(_fuego)
	_farol = OmniLight3D.new()
	_farol.light_color = Color(1.0, 0.72, 0.42)
	_farol.omni_range = 6.0
	_farol.omni_attenuation = 1.2
	_farol.position = FAROL
	add_child(_farol)
	# La lámpara de trabajo sobre la mesa del armero
	_lona_mesa = SpotLight3D.new()
	_lona_mesa.light_color = Color(1.0, 0.86, 0.66)
	_lona_mesa.spot_range = 4.0
	_lona_mesa.spot_angle = 48.0
	_lona_mesa.transform = Transform3D(Basis(), MESA + Vector3(-0.5, 2.5, 0.9)).looking_at(MESA + Vector3(0.1, ALTO_MESA, 0))
	_taller.add_child(_lona_mesa)


## Del blanco al dorado, y vuelve a empezar con uno nuevo.
func _tostar() -> void:
	if not is_instance_valid(_malvavisco):
		return
	if _dorado >= 1.0:
		_dorado = 0.0
	(_malvavisco.material_override as StandardMaterial3D).albedo_color = Color("f6f0e4").lerp(Color("b97a35"), _dorado * _dorado)


func _mesa() -> void:
	var m := Molde.new()
	var tabla := Colores.tela(Color("54432f"), 1.6)
	var y := 0.0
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
	m.en(_taller)
