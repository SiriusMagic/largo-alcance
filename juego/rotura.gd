class_name Rotura
extends Node3D
## Lo que las balas dejan en las paredes: huecos, grietas y escombros. Todo va en tres mallas repetidas y con tope: al llegar, lo más
## viejo se borra. Así no pesa por mucho que se dispare.

const HUECOS: Array[int] = [70, 120, 190, 260]           ## según la calidad de gráficos
const GRIETAS: Array[int] = [14, 24, 36, 48]
const RESTOS: Array[int] = [40, 80, 130, 180]
const POLVOS := 26                                       ## nubecitas a la vez

static var viva: Rotura

var juego: Principal
var montones: Array[Vector3] = []                        ## dónde cayeron escombros: sirven para esconderse
var _huecos := MultiMeshInstance3D.new()
var _grietas := MultiMeshInstance3D.new()
var _restos := MultiMeshInstance3D.new()
var _dueno_h: Array = []
var _dueno_g: Array = []
var _va_h := 0
var _va_g := 0
var _va_r := 0
var _volando: Array[Dictionary] = []                     ## los pedazos que todavía caen
var _nubes := 0


func _ready() -> void:
	viva = self
	top_level = true
	var q: int = clampi(Ajustes.graficos, 0, 3)
	_preparar(_huecos, _cuadro(), _calca(false), HUECOS[q])
	_preparar(_grietas, _cuadro(), _calca(true), GRIETAS[q])
	var piedra := Molde.bloque(Vector3(1.0, 0.62, 0.8), 3.4)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	_preparar(_restos, piedra, m, RESTOS[q])
	_dueno_h.resize(HUECOS[q])
	_dueno_g.resize(GRIETAS[q])


func _exit_tree() -> void:
	if viva == self:
		viva = null


func _preparar(nodo: MultiMeshInstance3D, malla: Mesh, material: Material, cuantos: int) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = malla
	multi.instance_count = cuantos
	for i in cuantos:
		multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -900, 0)))
		multi.set_instance_color(i, Color.WHITE)
	nodo.multimesh = multi
	nodo.material_override = material
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.custom_aabb = AABB(Vector3(-2100, -1000, -2100), Vector3(4200, 2400, 6400))
	nodo.visible = false
	add_child(nodo)


static func _cuadro() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	return q


static var _calcas := {}

## El dibujo del hueco, o el de la grieta, hecho punto por punto.
static func _calca(rajada: bool) -> StandardMaterial3D:
	if _calcas.has(rajada):
		return _calcas[rajada]
	var lado := 96 if rajada else 64
	var img := Image.create_empty(lado, lado, false, Image.FORMAT_RGBA8)
	var ruido := FastNoiseLite.new()
	ruido.seed = 31
	ruido.frequency = 0.07
	ruido.fractal_octaves = 3
	for y in lado:
		for x in lado:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / lado * 2.0 - Vector2.ONE
			var a := p.angle()
			var r := p.length()
			var c := Color(1, 1, 1, 0)
			if rajada:
				# Rayos quebrados que salen del centro y un par de anillos rotos
				var n := ruido.get_noise_2d(x * 1.5, y * 1.5)
				var rayo := absf(sin(a * 3.5 + n * 2.6 + r * 1.4))
				var filo := (0.10 + 0.05 * r) * (1.0 - r)
				if rayo < filo * 1.6 and r < 0.96:
					c = Color(0.10, 0.09, 0.08, 0.85 * (1.0 - r * 0.7))
				elif absf(r - 0.42 - n * 0.3) < 0.018 and sin(a * 5.0 + 1.0) > 0.0:
					c = Color(0.12, 0.10, 0.09, 0.7)
				elif r < 0.55 + n * 0.5:
					c = Color(0.82, 0.80, 0.78, 0.30 * (1.0 - r))
			else:
				var orilla := 0.60 + 0.24 * ruido.get_noise_2d(cos(a) * 22.0 + 40.0, sin(a) * 22.0 + 40.0) * 2.0
				var hondo := 0.30 + 0.10 * ruido.get_noise_2d(cos(a) * 30.0, sin(a) * 30.0) * 2.0
				if r < hondo:
					c = Color(0.035, 0.03, 0.028, 1.0)
				elif r < orilla:
					# Lo que saltó alrededor: más claro arriba, en sombra abajo
					var t := (r - hondo) / maxf(orilla - hondo, 0.01)
					var luz := lerpf(0.40, 0.95, t) * (1.0 + 0.25 * p.y / maxf(r, 0.01))
					c = Color(luz, luz, luz, 1.0 if t < 0.8 else (1.0 - t) * 5.0)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.render_priority = 1 if not rajada else 0
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
	_calcas[rajada] = m
	return m


static func _contra(n: Vector3) -> Basis:
	var arriba := Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT
	return Basis.looking_at(-n, arriba).rotated(n, randf() * TAU)


## `dueno`: [muralla, tramo, pedazo], para borrarlo si ese pedazo se cae.
func hueco(p: Vector3, n: Vector3, tam: float, color: Color, dueno: Array) -> void:
	_huecos.visible = true
	_huecos.multimesh.set_instance_transform(_va_h, Transform3D(_contra(n).scaled(Vector3.ONE * tam * randf_range(0.85, 1.2)), p + n * (0.004 + 0.00002 * _va_h)))
	_huecos.multimesh.set_instance_color(_va_h, color * randf_range(0.88, 1.06))
	_dueno_h[_va_h] = dueno
	_va_h = (_va_h + 1) % _dueno_h.size()


func grieta(p: Vector3, n: Vector3, tam: float, color: Color, dueno: Array) -> void:
	_grietas.visible = true
	_grietas.multimesh.set_instance_transform(_va_g, Transform3D(_contra(n).scaled(Vector3.ONE * tam), p + n * 0.003))
	_grietas.multimesh.set_instance_color(_va_g, color)
	_dueno_g[_va_g] = dueno
	_va_g = (_va_g + 1) % _dueno_g.size()


## Quita lo pintado en un pedazo. `celda` -1: en todo el tramo.
func borrar(m: Muralla, pano: int, celda := -1) -> void:
	var nada := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -900, 0))
	for par: Array in [[_huecos, _dueno_h], [_grietas, _dueno_g]]:
		var lista: Array = par[1]
		for i in lista.size():
			if lista[i] != null and lista[i][0] == m and lista[i][1] == pano and (celda < 0 or lista[i][2] == celda):
				(par[0] as MultiMeshInstance3D).multimesh.set_instance_transform(i, nada)
				lista[i] = null


func cuantos_huecos() -> int:
	return _dueno_h.filter(func(d: Variant) -> bool: return d != null).size()


## Una nubecita que sale de la pared. Con tope, para que una ráfaga no llene la pantalla.
func polvo(p: Vector3, n: Vector3, color: Color, tam: float) -> void:
	if _nubes >= POLVOS or juego == null:
		return
	_nubes += 1
	juego._bola(p + n * 0.10, 0.05 + tam * 1.3, color, 0.9, 0.12)
	get_tree().create_timer(0.9, false).timeout.connect(func() -> void: _nubes -= 1)


## Un pedazo que se viene abajo: siete trozos que caen, ruedan un poco y se quedan.
func caer(p: Vector3, va: Vector3, datos: Dictionary, suelo: float) -> void:
	_restos.visible = true
	var cuantos := 4 + clampi(Ajustes.graficos, 0, 3)
	for i in cuantos:
		var tam := randf_range(0.07, 0.19)
		var c: Color = (datos.resto as Color) * randf_range(0.8, 1.15)
		c.a = 1.0
		_restos.multimesh.set_instance_color(_va_r, c)
		var pieza := {"i": _va_r, "p": p + Vector3(randf_range(-0.24, 0.24), randf_range(-0.22, 0.22), randf_range(-0.24, 0.24)), "v": va * randf_range(0.4, 2.2) + Vector3(randf_range(-0.8, 0.8), randf_range(0.0, 1.4), randf_range(-0.8, 0.8)),
			"b": Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)), "gira": Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), "tam": tam, "y": suelo + tam * 0.28}
		_volando = _volando.filter(func(x: Dictionary) -> bool: return x.i != pieza.i)
		_volando.append(pieza)
		_va_r = (_va_r + 1) % _restos.multimesh.instance_count
	polvo(p, va, datos.polvo, 0.30)
	polvo(p - Vector3(0, 0.2, 0), -va, datos.polvo, 0.26)
	var monton := Vector3(p.x, suelo, p.z)
	if not montones.any(func(q: Vector3) -> bool: return q.distance_to(monton) < 0.8):
		montones.append(monton)
		if montones.size() > 40:
			montones.pop_front()
	if juego != null:
		juego.sonar(&"polvo", clampf(-4.0 - p.distance_to(juego.jugador.global_position) / 14.0, -40.0, -4.0), randf_range(0.55, 0.75))


func _physics_process(delta: float) -> void:
	if _volando.is_empty():
		return
	var quedan: Array[Dictionary] = []
	for x in _volando:
		x.v.y -= 9.8 * delta
		x.p += x.v * delta
		x.b = Basis.from_euler(x.gira * delta) * (x.b as Basis)
		var listo: bool = x.p.y <= x.y and x.v.y < 0.0
		if listo:
			x.p.y = x.y
			if x.v.y < -2.2:
				x.v = Vector3(x.v.x * 0.45, -x.v.y * 0.22, x.v.z * 0.45)
				x.gira *= 0.5
				listo = false
		_restos.multimesh.set_instance_transform(x.i, Transform3D((x.b as Basis).orthonormalized().scaled(Vector3.ONE * (x.tam as float)), x.p))
		if not listo:
			quedan.append(x)
	_volando = quedan
