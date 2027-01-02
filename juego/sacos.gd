class_name Sacos
extends Node3D
## Los sacos terreros: se llevan vacíos, se llenan en el sitio y se apilan. Una cama, un parapeto, un parapeto con tronera, sacos de a uno, o
## la plataforma de tiro: sube por filas hasta la altura del muro o la ventana que tienes delante, para disparar acostado por encima.
## Antes de poner se ve la figura, en rojo si ahí no cabe. Paran las balas y tapan como los del hospital. Cada pieza se dibuja con copias.

const ID := &"saco_terrero"
const CAPA_RAMPA := 1 << 7                ## solo te sostiene a ti: ni las balas ni las miradas chocan ahí
const TOPE := 120                         ## sacos puestos a la vez en todo el mapa
const FILA := Trincheras.FILA
const LARGO := Trincheras.SACO
const HONDO := 0.485
const FILAS_MAX := 7                      ## 1,61 m: se dispara acostado por encima de un muro de 1,9
const TARDA := 0.6                        ## segundos en llenar y poner cada uno, a solas
const QUITA := 0.16                       ## y en vaciarlo
const AYUDAN := 0.25                      ## lo que apura cada compañero que tienes cerca
const A_MANO := 9.0
const CANSA := 8.5                        ## piernas por segundo mientras los pones
const RUIDO := 0.34                       ## se oye a unos 24 m
const ALCANZA := 1.3
const SUBE_MAS := 0.20                    ## cuánto queda el borde del muro por encima de la plataforma
const ECHADO := 0.55                      ## acostado, los ojos quedan a esto del frente
const TIPOS := {
	&"plataforma": {"nombre": "PLATAFORMA DE TIRO", "corto": "PLATAFORMA", "la": "La plataforma"},
	&"cama": {"nombre": "CAMA DE SACOS", "corto": "CAMA", "la": "La cama"},
	&"parapeto": {"nombre": "PARAPETO", "corto": "PARAPETO", "la": "El parapeto"},
	&"tronera": {"nombre": "PARAPETO CON TRONERA", "corto": "TRONERA", "la": "La tronera"},
	&"saco": {"nombre": "SACO SUELTO", "corto": "UN SACO", "la": "El saco"}}


## Algo hecho de sacos. Su origen está en el suelo, en medio del frente, y mira hacia -Z.
class Pieza:
	extends Node3D
	var tipo := &""
	var filas := 1
	var escalera := 0                     ## dónde van los escalones: 0 no hay, 1 atrás, 2 a la derecha, 3 a la izquierda
	var lugares: Array[Transform3D] = []  ## cada saco, en el orden en que se ponen
	var puestos := 0
	var muro := Muralla.new()             ## lo que choca
	var rampa: StaticBody3D
	var tronera: Ruina.Tronera
	var estorbos: Array[Dictionary] = []  ## lo que rodean los que caminan: {inv, a, b, y0, y1}
	var _copias := MultiMeshInstance3D.new()
	var _tabla: MeshInstance3D
	var _formas: Array[CollisionShape3D] = []

	func _init(que: StringName, n: int, lado: int, suyos: Array[Transform3D]) -> void:
		tipo = que
		filas = n
		escalera = lado
		lugares = suyos
		add_child(muro)
		add_child(_copias)
		_copias.material_override = Trincheras.arpillera()
		_copias.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_copias.visibility_range_end = 420.0
		_repartir()

	func completa() -> bool:
		return puestos == lugares.size()

	func se_acuesta() -> bool:
		return tipo in [&"cama", &"plataforma"]

	func _repartir() -> void:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.mesh = Trincheras.malla_de_saco()
		m.instance_count = lugares.size()
		for i in lugares.size():
			var t := lugares[i]
			var r := Sacos.azar(i, t.origin)
			m.set_instance_transform(i, t * Transform3D(Basis.from_euler(Vector3((r.x - 0.5) * 0.08, (r.y - 0.5) * 0.13, (r.z - 0.5) * 0.06)).scaled_local(Vector3(0.97 + 0.05 * r.y, 0.98 + 0.05 * r.z, 1.04 + 0.06 * r.x)), Vector3.ZERO))
			var claro := 0.82 + 0.24 * r.x
			m.set_instance_color(i, Color(claro, claro * (0.96 + 0.04 * r.y), claro * (0.88 + 0.10 * r.z)))
		m.visible_instance_count = puestos
		_copias.multimesh = m

	## Pone el choque que toca a los sacos que hay. Terminada, unas pocas cajas; a medias, una por saco.
	func rehacer() -> void:
		for f in _formas:
			muro.remove_child(f)
			f.queue_free()
		_formas.clear()
		estorbos.clear()
		if rampa != null:
			rampa.queue_free()
			rampa = null
		if _tabla != null:
			_tabla.queue_free()
			_tabla = null
		tronera = null
		_copias.multimesh.visible_instance_count = puestos
		if puestos == 0:
			return
		if tipo == &"saco" or not completa():
			for i in puestos:
				_chocar_saco(i)
			_estorbos_de_a_uno()
			return
		for c: Array in Sacos.cajas(tipo, filas, escalera):
			muro.bulto(c[0], c[1], &"saco")
			_formas.append(muro.get_child(-1))
			_estorbo(c[1], c[0])
		if se_acuesta() and escalera > 0:
			_poner_rampa()
		if tipo == &"tronera":
			tronera = Ruina.Tronera.new()
			tronera.centro = global_position
			tronera.sale = Vector2(-global_basis.z.x, -global_basis.z.z).normalized()
			tronera.repisa = filas * FILA + 0.015
			tronera.techada = false
			tronera.abre = 0.56
			tronera.fondo = 0.20
			# La tabla que sostiene los de arriba
			var b := BoxMesh.new()
			b.size = Vector3(1.24, 0.035, 0.40)
			_tabla = MeshInstance3D.new()
			_tabla.mesh = b
			_tabla.material_override = Colores.madera()
			_tabla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_tabla.position = Vector3(0, (filas + 2) * FILA, 0)
			add_child(_tabla)

	func _chocar_saco(i: int) -> void:
		muro.bulto(Vector3(LARGO, FILA, HONDO), lugares[i], &"saco")
		_formas.append(muro.get_child(-1))

	func _estorbo(t: Transform3D, medida: Vector3) -> void:
		var g := global_transform * t
		estorbos.append({"inv": g.affine_inverse(), "m": Vector2(medida.x, medida.z) * 0.5, "y0": g.origin.y - medida.y * 0.5, "y1": g.origin.y + medida.y * 0.5, "g": g})

	## A medias cuenta el bulto entero de lo que hay, para que nadie lo cruce. Los sueltos, uno por uno.
	func _estorbos_de_a_uno() -> void:
		estorbos.clear()
		if tipo == &"saco":
			for i in puestos:
				# El de encima tapa desde el suelo: si no, pasarían por debajo
				var t := lugares[i]
				_estorbo(Transform3D(t.basis, Vector3(t.origin.x, (t.origin.y + FILA * 0.5) * 0.5, t.origin.z)), Vector3(LARGO, maxf(FILA, t.origin.y + FILA * 0.5), HONDO))
			return
		var caja := AABB(lugares[0].origin, Vector3.ZERO)
		for i in puestos:
			var t := lugares[i]
			for s: float in [-0.5, 0.5]:
				caja = caja.expand(t * Vector3(LARGO * s, FILA * 0.5, HONDO * s)).expand(t * Vector3(LARGO * s, -FILA * 0.5, -HONDO * s))
		_estorbo(Transform3D(Basis(), caja.get_center()), caja.size)

	## Uno más: solo se suma su choque.
	func sumar() -> void:
		puestos += 1
		if completa():
			rehacer()
			return
		_chocar_saco(puestos - 1)
		_copias.multimesh.visible_instance_count = puestos
		_estorbos_de_a_uno()

	func _poner_rampa() -> void:
		rampa = StaticBody3D.new()
		rampa.collision_layer = CAPA_RAMPA
		rampa.collision_mask = 0
		var alto := filas * FILA
		var largo := Sacos.huellas(filas) * HONDO
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(0.66, 0.12, Vector2(largo, alto).length())
		forma.shape = caja
		var giro := Basis(Vector3.RIGHT, atan2(alto, largo))
		forma.transform = Sacos.marco_de_escalera(escalera) * Transform3D(giro, Vector3(0, alto * 0.5, largo * 0.5) - giro.y * 0.06)
		rampa.add_child(forma)
		add_child(rampa)

	## Lo alto que está ahora la parte de acostarse.
	func alto() -> float:
		var n := filas
		if not completa():
			n = 0
			for i in puestos:
				if lugares[i].origin.z < 1.94 and absf(lugares[i].origin.x) < LARGO:
					n = maxi(n, roundi((lugares[i].origin.y + FILA * 0.5) / FILA))
		return n * FILA

	## Metros en planta desde `p` a los sacos puestos.
	func lejos(p: Vector3) -> float:
		var menor := INF
		for e in estorbos:
			var l: Vector3 = e.inv * p
			var m: Vector2 = e.m
			menor = minf(menor, Vector2(maxf(0.0, absf(l.x) - m.x), maxf(0.0, absf(l.z) - m.y)).length() + maxf(0.0, maxf(e.y0 - p.y, p.y - e.y1) - 0.6))
		return menor


var juego: Principal
var piezas: Array[Pieza] = []
var troneras: Array[Ruina.Tronera] = []   ## las que ya sirven: las lee Cobijo
var en_mano := &""                        ## la que estás por poner, o nada
var plan := {}                            ## {bien, por, base, filas, escalera, lugares, nota}
var obra := {}                            ## {pieza, quedan, reloj}: lo que se está poniendo
var cerca: Pieza                          ## la que tienes al alcance
var _filas := 0                           ## las que pediste con + y −; 0, las que tocan
var _reloj := 0.0
var _reloj_cerca := 0.0
var _quitando := 0.0
var _sube := {}                           ## {de, a, t, dura, rumbo}
var _figura := MultiMeshInstance3D.new()
var _tinte := StandardMaterial3D.new()
var _desde := Vector3.INF
var _hacia := INF
var _dicho := {}


static func azar(i: int, p: Vector3) -> Vector3:
	return Vector3(fposmod(sin(i * 12.9898 + p.x * 7.1) * 43758.5, 1.0), fposmod(sin(i * 78.233 + p.z * 3.7) * 12543.1, 1.0), fposmod(sin(i * 39.425 + p.y * 9.3) * 24634.6, 1.0))


func _ready() -> void:
	_tinte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tinte.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tinte.vertex_color_use_as_albedo = true
	_figura.material_override = _tinte
	_figura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_figura.visible = false
	_figura.top_level = true
	add_child(_figura)


# --- Las formas --------------------------------------------------------------------------------

## Los tramos de la subida, de arriba abajo, y cuántas filas tiene cada escalón. Quedan por debajo de la rampa que pisas.
static func huellas(filas: int) -> int:
	return ceili((filas + 1) * 0.5)


static func escalones(filas: int) -> Array[int]:
	var n := huellas(filas)
	var lista: Array[int] = []
	for i in range(1, n):
		lista.append(maxi(1, floori(filas * (n - i) / float(n))))
	return lista


## De dónde arranca la escalera y hacia dónde baja (+Z).
static func marco_de_escalera(lado: int) -> Transform3D:
	match lado:
		2: return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(LARGO, 0, 1.50))
		3: return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-LARGO, 0, 1.50))
	return Transform3D(Basis(), Vector3(0, 0, HONDO * 4.0))


## Dónde va cada saco, en el orden en que se ponen: de abajo arriba.
static func trazar(tipo: StringName, filas: int, escalera := 0) -> Array[Transform3D]:
	var lista: Array[Transform3D] = []
	var pon := func(x: float, f: int, z: float, en := Transform3D.IDENTITY) -> void:
		lista.append(en * Transform3D(Basis(), Vector3(x, (f + 0.5) * FILA, z)))
	match tipo:
		&"cama", &"plataforma":
			var sube := escalones(filas) if escalera > 0 else ([] as Array[int])
			for f in filas:
				for k in 4:
					for x: float in [-0.5, 0.5]:
						pon.call(x * LARGO, f, (k + 0.5) * HONDO)
				for i in sube.size():
					if f < sube[i]:
						pon.call(0.0, f, (i + 0.5) * HONDO, marco_de_escalera(escalera))
		&"parapeto":
			for f in filas:
				var n := 4 - f % 2
				for k in n:
					pon.call((k - (n - 1) * 0.5) * LARGO, f, 0.0)
		&"tronera":
			for f in filas:
				var n := 5 - f % 2
				for k in n:
					pon.call((k - (n - 1) * 0.5) * LARGO, f, 0.0)
			for f: int in [filas, filas + 1]:
				for x: float in [-2.0, -1.0, 1.0, 2.0]:
					pon.call(x * LARGO, f, 0.0)
			for k in 4:
				pon.call((k - 1.5) * LARGO, filas + 2, 0.0)
		&"saco":
			pon.call(0.0, 0, 0.0)
	return lista


## El choque de una pieza terminada: [medida, lugar].
static func cajas(tipo: StringName, filas: int, escalera := 0) -> Array:
	var lista: Array = []
	var pon := func(x0: float, x1: float, f0: int, f1: int, z0 := -HONDO * 0.5, z1 := HONDO * 0.5, en := Transform3D.IDENTITY) -> void:
		lista.append([Vector3(x1 - x0, (f1 - f0) * FILA, z1 - z0), en * Transform3D(Basis(), Vector3((x0 + x1) * 0.5, (f0 + f1) * 0.5 * FILA, (z0 + z1) * 0.5))])
	match tipo:
		&"cama", &"plataforma":
			pon.call(-LARGO, LARGO, 0, filas, 0.0, HONDO * 4.0)
			var sube := escalones(filas) if escalera > 0 else ([] as Array[int])
			for i in sube.size():
				pon.call(-LARGO * 0.5, LARGO * 0.5, 0, sube[i], i * HONDO, (i + 1) * HONDO, marco_de_escalera(escalera))
		&"parapeto":
			pon.call(-LARGO * 2.0, LARGO * 2.0, 0, filas)
		&"tronera":
			var w := LARGO * 2.5
			pon.call(-w, w, 0, filas)
			pon.call(-w, -LARGO * 0.5, filas, filas + 2)
			pon.call(LARGO * 0.5, w, filas, filas + 2)
			pon.call(-LARGO * 2.0, LARGO * 2.0, filas + 2, filas + 3)
	return lista


## Lo que ocupa en el suelo sin los escalones: (x0, z0, ancho, fondo).
static func planta(tipo: StringName) -> Rect2:
	match tipo:
		&"cama", &"plataforma": return Rect2(-LARGO, 0, LARGO * 2.0, HONDO * 4.0)
		&"parapeto": return Rect2(-LARGO * 2.0, -HONDO * 0.5, LARGO * 4.0, HONDO)
		&"tronera": return Rect2(-LARGO * 2.5, -HONDO * 0.5, LARGO * 5.0, HONDO)
	return Rect2(-LARGO * 0.5, -HONDO * 0.5, LARGO, HONDO)


static func filas_en_total(tipo: StringName, filas: int) -> int:
	return filas + 3 if tipo == &"tronera" else filas


# --- Los sacos vacíos ----------------------------------------------------------------------------

func _la_del_suelo() -> Contenedor:
	return juego.inventario.fuera.dentro if juego.suelta.hay() and juego.suelta.lejos() < MochilaSuelta.A_MANO else null


## Los que llevas, y los de tu mochila si la dejaste aquí al lado.
func llevas() -> int:
	var n := juego.inventario.cuantos(ID)
	var c := _la_del_suelo()
	if c != null:
		for o in c.todo():
			n += o.cantidad if o.id == ID else 0
	return n


func _gastar() -> bool:
	if juego.inventario.gastar(ID):
		return true
	var c := _la_del_suelo()
	if c != null:
		for o in c.todo():
			if o.id == ID:
				juego.inventario.gastar_de(o)
				return true
	return false


func _devolver() -> bool:
	var o := Objeto.nuevo(ID)
	return juego.inventario.guardar(o) or (_la_del_suelo() != null and _la_del_suelo().guardar(o))


func puestos() -> int:
	return piezas.reduce(func(n: int, p: Pieza) -> int: return n + p.puestos, 0)


func vacio() -> bool:
	return piezas.is_empty()


# --- Elegir y ver antes de poner -----------------------------------------------------------------

func por_que_no() -> String:
	var j := juego.jugador
	if juego.en_base or juego.en_escena():
		return "Aquí no"
	if j.a_bordo != null:
		return "Baja primero de la camioneta"
	if juego.nado.en_agua():
		return "En el agua no se puede"
	if juego.arrastre.activo():
		return "Suelta primero lo que arrastras"
	return ""


func elegir(tipo: StringName) -> bool:
	var no := por_que_no()
	if no == "" and llevas() == 0:
		no = "No llevas sacos terreros: están en SUMINISTROS" if juego.inventario.fuera == null else "Tus sacos están en la mochila, %s" % juego.suelta.donde()
	if no != "":
		juego.hud.avisar(no, Hud.AMBAR, 3.0)
		return false
	parar("")
	if juego.jugador.con_lente():
		juego._cambiar_vista(Jugador.Vista.VALLE)
	juego.jugador.apuntando = false
	juego.hud.carrera = false
	en_mano = tipo
	_filas = 0
	_reloj = 0.0
	_desde = Vector3.INF
	_planear()
	juego.sonar(&"roce", -14.0, 0.9)
	return true


func dejar() -> void:
	en_mano = &""
	plan = {}
	_figura.visible = false


func armando() -> bool:
	return en_mano != &"" or not obra.is_empty()


func _mal(por: String) -> void:
	if plan.bien:
		plan.bien = false
		plan.por = por


## Calcula dónde quedaría, mirando desde donde estás.
func _planear() -> void:
	var j := juego.jugador
	plan = {"bien": true, "por": "", "nota": "", "base": Transform3D.IDENTITY, "filas": 1, "escalera": 0, "lugares": [] as Array[Transform3D]}
	var va := Basis(Vector3.UP, j.guinada)
	match en_mano:
		&"plataforma": _plan_plataforma(va)
		&"cama":
			plan.filas = clampi(_filas, 1, 3) if _filas > 0 else 1
			_plan_suelto(va, j.global_position - va.z * (0.50 + HONDO * 4.0))
		&"parapeto":
			# Acostado, una fila donde apoyar; de rodillas, hasta el pecho; de pie, hasta los hombros
			plan.filas = clampi(_filas, 1, 6) if _filas > 0 else [5, 3, 1][j.postura]
			_plan_suelto(va, j.global_position - va.z * (1.15 if j.postura == Jugador.Postura.ACOSTADO else 0.95))
		&"tronera":
			plan.filas = (1 if _filas < 3 else 3) if _filas > 0 else (1 if j.postura == Jugador.Postura.ACOSTADO else 3)
			_plan_suelto(va, j.global_position - va.z * 0.95)       # a lo que alcanza el bípode
		&"saco": _plan_saco()
	if (plan.lugares as Array).is_empty() and en_mano != &"saco":
		plan.lugares = trazar(en_mano, plan.filas, plan.escalera)
	var n: int = plan.lugares.size()
	if puestos() + n > TOPE:
		_mal("Ya hay %d sacos puestos y el tope es %d: quita algunos" % [puestos(), TOPE])
	if plan.bien and plan.nota == "" and llevas() < n:
		plan.nota = "Te faltan %d: quedará a medias" % (n - llevas())
	# Arrimado al muro, la figura queda a tus pies y no se ve de frente
	var mio := (plan.base as Transform3D).affine_inverse() * j.global_position
	plan.abajo = planta(en_mano).grow(0.2).has_point(Vector2(mio.x, mio.z)) and j.cabeceo > -0.5
	_dibujar_plan()


func _dibujar_plan() -> void:
	var lugares: Array[Transform3D] = plan.lugares
	var m := _figura.multimesh
	if m == null:
		m = MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = Trincheras.malla_de_saco()
		_figura.multimesh = m
	if m.instance_count != lugares.size():
		m.instance_count = lugares.size()
	for i in lugares.size():
		m.set_instance_transform(i, lugares[i])
	_figura.global_transform = plan.base
	_figura.visible = true
	_tinte.albedo_color = Color(0.35, 1.0, 0.45, 0.38) if plan.bien and plan.nota == "" else (Color(1.0, 0.80, 0.25, 0.38) if plan.bien else Color(1.0, 0.22, 0.16, 0.42))


func _rayo(de: Vector3, a: Vector3) -> Dictionary:
	var toca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, a, 1))
	return {} if not toca.is_empty() and toca.collider is Cristal else toca


## La altura de lo que se pisa ahí, cerca de la tuya.
func _piso(p: Vector3) -> float:
	var y := juego.jugador.global_position.y
	var toca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.9, p.z), Vector3(p.x, y - 2.0, p.z), 1))
	return juego.mundo.altura(p.x, p.z) if toca.is_empty() else (toca.position as Vector3).y


## Lo más bajo y lo más alto de un rectángulo del suelo.
func _terreno(t: Transform3D, r: Rect2) -> Vector2:
	var hay := Vector2(INF, -INF)
	for i in 3:
		for k in 4:
			var y := _piso(t * Vector3(lerpf(r.position.x + 0.05, r.end.x - 0.05, i * 0.5), 0, lerpf(r.position.y + 0.06, r.end.y - 0.06, k / 3.0)))
			hay = Vector2(minf(hay.x, y), maxf(hay.y, y))
	return hay


func _choca(t: Transform3D, medida: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var caja := BoxShape3D.new()
	caja.size = (medida - Vector3.ONE * 0.08).max(Vector3.ONE * 0.05)
	q.shape = caja
	q.transform = t
	q.collision_mask = 1
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Alguien en pie donde irían los sacos. Los tuyos no cuentan: se corren.
func _hay_alguien(t: Transform3D, r: Rect2) -> bool:
	var inv := t.affine_inverse()
	for g in juego.patrullas.guardias:
		if g.en_pie and g.a_bordo == null and g.visible:
			var l := inv * g.global_position
			if r.grow(0.35).has_point(Vector2(l.x, l.z)) and absf(l.y) < 2.0:
				return true
	return false


## Lo que vale para todas: suelo parejo y seco, nada en medio y fuera del paso de las camionetas y del helicóptero.
func _revisar(base: Transform3D, r: Rect2, alto: float, desnivel := 0.45) -> float:
	var t := _terreno(base, r)
	if t.y - t.x > desnivel:
		_mal("El suelo no es parejo: busca un sitio más plano")
	var y := t.x + (t.y - t.x) * 0.25
	base.origin.y = y
	var c := base * Vector3(r.get_center().x, 0, r.get_center().y)
	if juego.mundo.nivel_del_agua(c.x, c.z) > y + 0.05:
		_mal("Ahí hay agua")
	if absf(y - juego.jugador.global_position.y) > 1.1:
		_mal("Queda muy arriba o muy abajo de donde estás")
	var libre := maxf(0.12, t.y - y + 0.08)
	if alto > libre + 0.1 and _choca(base * Transform3D(Basis(), Vector3(r.get_center().x, (alto + libre) * 0.5, r.get_center().y)), Vector3(r.size.x, alto - libre, r.size.y)):
		_mal("Hay algo en medio")
	if _hay_alguien(base, r):
		_mal("Hay alguien ahí")
	if juego.en_encargo():
		if Vector2(c.x, c.z).distance_to(Operaciones.recogida(juego.campana.operacion)) < 8.0:
			_mal("Ahí baja el helicóptero")
		if juego.mundo.mapa == &"valle" and not Abierto.puesto and absf(c.x - Mundo.pista(c.z)) < 3.2 and absf(c.y - juego.mundo.altura(c.x, c.z)) < 1.0:
			_mal("Por ahí pasan las camionetas")
	return y


func _plan_suelto(giro: Basis, donde: Vector3) -> void:
	var base := Transform3D(giro, donde)
	var r := planta(en_mano)
	base.origin.y = _revisar(base, r, filas_en_total(en_mano, plan.filas) * FILA, 0.50 if en_mano == &"cama" else 0.42)
	plan.base = base
	if en_mano in [&"cama", &"plataforma"]:
		plan.escalera = _donde_suben(base, plan.filas)


## Los escalones van atrás y, si no caben, a un lado. 0 si en ninguno.
func _donde_suben(base: Transform3D, filas: int) -> int:
	var largo := huellas(filas) * HONDO
	for lado: int in [1, 2, 3]:
		var t := base * marco_de_escalera(lado)
		var r := Rect2(-0.30, 0.02, 0.60, largo + 0.25)
		var hay := _terreno(t, r)
		if hay.x < base.origin.y - 0.30 or hay.y > base.origin.y + 0.30:
			continue
		var libre := maxf(0.12, hay.y - base.origin.y + 0.08)
		if not _choca(t * Transform3D(Basis(), Vector3(0, libre + 0.75, r.get_center().y + 0.05)), Vector3(r.size.x, 1.5, r.size.y - 0.10)):
			return lado
	return 0


## Lo que tienes delante: {cara: donde toca el suelo, dir: hacia el muro, borde: a qué altura se asoma uno}. Vacío si no hay nada.
func _muro() -> Dictionary:
	var j := juego.jugador
	var p := j.global_position
	var va := Basis(Vector3.UP, j.guinada) * Vector3.FORWARD
	var toca := {}
	for h: float in [0.3, 0.6, 0.9, 1.2, 1.5]:
		var r := _rayo(p + Vector3(0, h, 0), p + Vector3(0, h, 0) + va * 3.2)
		if not r.is_empty() and absf((r.normal as Vector3).y) < 0.6 and (toca.is_empty() or p.distance_to(r.position) < p.distance_to(toca.position)):
			toca = r
	if toca.is_empty():
		return {}
	var dir := va
	var n: Vector3 = toca.normal * Vector3(1, 0, 1)
	if n.length() > 0.4 and (-n.normalized()).dot(va) > 0.64:
		dir = -n.normalized()
	var lado := dir.cross(Vector3.UP)
	var cara: Vector3 = toca.position
	cara.y = p.y
	# Justo delante si se ve bien; si no, el sitio más despejado de los lados: el centro de la ventana y no su orilla
	var mejor := {}
	var vale := 0.0
	for corre: float in [0.0, 0.25, -0.25, 0.5, -0.5, 0.75, -0.75]:
		var ini := cara + lado * corre - dir * 0.8
		var b := _borde(ini, dir)
		if b == INF:
			continue
		var ojo := ini + Vector3(0, b + SUBE_MAS, 0)
		var libre := func(s: float) -> bool: return _rayo(ojo + lado * s, ojo + lado * s + dir * 1.9).is_empty()
		if not libre.call(-0.20) or not libre.call(0.20):
			continue
		var tanto := 1.0 - absf(corre)
		for s: float in [-0.48, -0.34, 0.34, 0.48]:
			tanto += 0.5 * float(libre.call(s))
		if tanto > vale:
			vale = tanto
			mejor = {"cara": cara + lado * corre, "dir": dir, "borde": b}
		if tanto >= 2.99:
			break
	return mejor if not mejor.is_empty() else {"cara": cara, "dir": dir, "borde": INF}


## El alto del primer hueco sobre algo que tapa, desde los pies de `ini`. INF si no hay.
func _borde(ini: Vector3, dir: Vector3) -> float:
	var tapado := false
	var libres := 0
	for k in 27:
		var h := 0.20 + k * 0.08
		if not _rayo(ini + Vector3(0, h, 0), ini + Vector3(0, h, 0) + dir * 1.7).is_empty():
			tapado = true
			libres = 0
		elif tapado:
			libres += 1
			if libres == 4:
				var bajo := h - 0.24
				var mejor := bajo - 0.06
				for hondo: float in [0.88, 0.98, 1.10]:
					var de := ini + dir * hondo + Vector3(0, bajo + 0.02, 0)
					var r := _rayo(de, de - Vector3(0, 0.20, 0))
					if not r.is_empty():
						mejor = maxf(mejor, (r.position as Vector3).y - ini.y)
				return mejor
	return INF


func _plan_plataforma(giro: Basis) -> void:
	var j := juego.jugador
	var m := _muro()
	if m.is_empty():
		plan.filas = clampi(_filas, 1, FILAS_MAX) if _filas > 0 else 2
		plan.nota = "No hay un muro delante: irá suelta"
		_plan_suelto(giro, j.global_position - giro.z * (0.50 + HONDO * 4.0))
		return
	var dir: Vector3 = m.dir
	var base := Transform3D(Basis(dir.cross(Vector3.UP), Vector3.UP, -dir), (m.cara as Vector3) - dir * 0.03)
	var t := _terreno(base, planta(&"plataforma"))
	var y := t.x + (t.y - t.x) * 0.25
	var borde: float = j.global_position.y + m.borde - y
	plan.filas = clampi(roundi((borde - SUBE_MAS) / FILA), 1, FILAS_MAX) if m.borde != INF else 4
	if m.borde == INF or borde > FILAS_MAX * FILA + 0.37:
		_mal("El muro es muy alto: no hay por dónde asomarse")
	elif _filas > 0:
		plan.filas = clampi(_filas, 1, FILAS_MAX)
		var ve: float = plan.filas * FILA + Jugador.OJOS[2] - borde
		if ve < Cobijo.BORDE.x:
			plan.nota = "Así el muro te tapa la vista: suma filas"
		elif ve > 0.62:
			plan.nota = "Así quedas muy asomado: quita filas"
	var alto: float = plan.filas * FILA
	base.origin.y = _revisar(base, planta(&"plataforma"), alto)
	var tu := base * Vector3(0, alto + 0.10, ECHADO)
	if plan.bien and not _rayo(tu, tu + Vector3(0, 1.72, 0)).is_empty():
		_mal("No cabes entre los sacos y el techo")
	plan.base = base
	plan.escalera = _donde_suben(base, plan.filas)


## Uno solo, donde miras: en el suelo, o encima y al lado de los que ya hay.
func _plan_saco() -> void:
	var j := juego.jugador
	var ojo := j.ojos()
	var va := j.direccion()
	var toca := _rayo(ojo, ojo + va * 3.0)
	var giro := Basis(Vector3.UP, j.guinada)
	var p: Vector3 = toca.position if not toca.is_empty() else j.global_position - giro.z * 1.1
	if toca.is_empty():
		p.y = _piso(p)
	elif (toca.normal as Vector3).y < 0.7:
		# Miras un costado: va encima de eso
		var de := p + va * Vector3(1, 0, 1) * 0.12 + Vector3(0, 1.0, 0)
		var arriba := _rayo(de, de - Vector3(0, 1.1, 0))
		p = arriba.position if not arriba.is_empty() else p
	# Se acomoda con el más cercano: en la misma fila a un lado, o trabado encima
	var mejor := 0.60
	var pon := Transform3D(giro, p)
	for pieza in piezas:
		for i in pieza.puestos:
			var t := pieza.global_transform * pieza.lugares[i]
			var suelo := t.origin - Vector3(0, FILA * 0.5, 0)
			if suelo.distance_to(p) > 1.2:
				continue
			for c: Vector3 in [Vector3(0, FILA, 0), Vector3(LARGO * 0.5, FILA, 0), Vector3(-LARGO * 0.5, FILA, 0), Vector3(LARGO, 0, 0), Vector3(-LARGO, 0, 0), Vector3(0, 0, HONDO), Vector3(0, 0, -HONDO)]:
				var q := suelo + t.basis.orthonormalized() * c
				if q.distance_to(p) < mejor:
					mejor = q.distance_to(p)
					pon = Transform3D(t.basis.orthonormalized(), q)
	var base := pon
	var sostiene := 0
	for x: float in [-0.20, 0.0, 0.20]:
		var q := base * Vector3(x, 0.10, 0)
		var abajo := _rayo(q, q - Vector3(0, 0.34, 0))
		sostiene += int(not abajo.is_empty())
	if sostiene < 2:
		_mal("Ahí no se sostiene")
	if base.origin.distance_to(j.global_position) > 3.2:
		_mal("Queda muy lejos")
	if base.origin.y - j.global_position.y > 1.7:
		_mal("No alcanzas tan alto")
	if _choca(base * Transform3D(Basis(), Vector3(0, FILA * 0.5 + 0.06, 0)), Vector3(LARGO - 0.04, FILA - 0.02, HONDO - 0.04)):
		_mal("Hay algo en medio")
	var mio := base.affine_inverse() * j.global_position
	if absf(mio.x) < LARGO * 0.5 + 0.28 and absf(mio.z) < HONDO * 0.5 + 0.28 and mio.y < FILA - 0.02 and mio.y > -1.7:
		_mal("Estás parado ahí")
	if _hay_alguien(base, planta(&"saco")):
		_mal("Hay alguien ahí")
	plan.base = base
	plan.lugares = trazar(&"saco", 1)


# --- Los botones -----------------------------------------------------------------------------------

func tocar(que: StringName) -> void:
	match que:
		&"poner": _empezar(9999)
		&"uno":
			if en_mano != &"":
				_empezar(1)
			elif cerca != null and not cerca.completa():
				_seguir(cerca, 1)
		&"seguir":
			if cerca != null:
				_seguir(cerca, 9999)
		&"mas", &"menos":
			if en_mano == &"" or not plan.has("filas"):
				return
			var d := 1 if que == &"mas" else -1
			_filas = clampi((plan.filas as int) + d * (2 if en_mano == &"tronera" else 1), 1, FILAS_MAX)
			_reloj = 0.0
			_desde = Vector3.INF
			juego.sonar(&"clic", -14.0)
		&"dejar": dejar()
		&"parar": parar("")
		&"subir":
			if cerca != null:
				subirse(cerca)
		&"bajar": bajarse()
		&"quitar":
			if cerca != null:
				_quitando = -0.35           # el toque quita uno; si lo mantienes, sigue
				quitar_uno(cerca)


func _empezar(cuantos: int) -> void:
	if en_mano == &"" or not obra.is_empty():
		return
	_planear()
	if not plan.bien:
		juego.hud.avisar(plan.por, Hud.LED, 2.5)
		juego.sonar(&"vacio", -14.0)
		return
	if llevas() == 0:
		juego.hud.avisar("No te quedan sacos", Hud.AMBAR, 2.0)
		dejar()
		return
	if en_mano == &"saco":
		obra = {"suelto": plan.base as Transform3D, "quedan": 1, "reloj": TARDA}
		return
	var p := Pieza.new(en_mano, plan.filas, plan.escalera, plan.lugares)
	_sumar_pieza(p, plan.base)
	dejar()
	_seguir(p, cuantos)


func _sumar_pieza(p: Pieza, base: Transform3D) -> void:
	add_child(p)
	p.global_transform = base
	piezas.append(p)


func _seguir(p: Pieza, cuantos: int) -> void:
	if llevas() == 0:
		juego.hud.avisar("No te quedan sacos", Hud.AMBAR, 2.0)
		return
	juego.jugador.apuntando = false
	juego.hud.carrera = false
	obra = {"pieza": p, "quedan": mini(cuantos, p.lugares.size() - p.puestos), "reloj": TARDA * 0.5}


func parar(por := "Lo dejaste a medias") -> void:
	if obra.is_empty():
		return
	var p: Pieza = obra.get("pieza")
	obra = {}
	if p != null and p.puestos == 0:
		_borrar(p)
	if por != "":
		juego.hud.avisar(por, Hud.AMBAR, 2.0)


func _borrar(p: Pieza) -> void:
	piezas.erase(p)
	if cerca == p:
		cerca = null
	p.queue_free()
	_contar_troneras()


func _contar_troneras() -> void:
	troneras.clear()
	for p in piezas:
		if p.tronera != null:
			troneras.append(p.tronera)


## Cuántos de los tuyos te echan una mano.
func ayudan() -> int:
	if not is_instance_valid(juego.escuadra):
		return 0
	return juego.escuadra.gente.filter(func(c: Companero) -> bool: return c.en_forma() and c.global_position.distance_to(juego.jugador.global_position) < A_MANO).size()


func _trabajar(delta: float) -> void:
	var j := juego.jugador
	var p: Pieza = obra.get("pieza")
	if j.apuntando or j.con_lente() or juego.hud.carrera or juego.recargando > 0.0 or juego.en_escena() or j.a_bordo != null or juego.hud.disparando():
		parar()
		return
	if Vector2(j.velocity.x, j.velocity.z).length() > 1.1 or (p != null and p.puestos > 0 and p.lejos(j.global_position) > 2.6):
		parar("Te moviste: quedó a medias" if p != null else "")
		return
	var v := juego.vida
	v.piernas = maxf(0.0, v.piernas - CANSA * delta)
	v.ruido = maxf(v.ruido, RUIDO)
	obra.reloj -= delta * (1.0 + AYUDAN * ayudan()) * (0.5 if v.piernas < 8.0 else 1.0)
	if obra.reloj > 0.0:
		return
	obra.reloj += TARDA
	if not _gastar():
		parar("Se acabaron los sacos: quedó a medias")
		return
	juego.sonar(&"cascajo", -17.0, randf_range(0.75, 0.9))
	juego.sonar(&"pano", -13.0, randf_range(0.55, 0.7))
	if p == null:
		_poner_suelto(obra.suelto)
		obra = {}
		_desde = Vector3.INF
		if llevas() == 0:
			dejar()
		return
	p.sumar()
	_subir_con(p.global_transform * p.lugares[p.puestos - 1])
	obra.quedan -= 1
	if p.completa():
		obra = {}
		_contar_troneras()
		_terminada(p)
	elif obra.quedan <= 0:
		obra = {}


func _terminada(p: Pieza) -> void:
	juego.hud.avisar({&"plataforma": "Plataforma lista: SUBIR Y ACOSTARTE te deja a la altura del muro", &"cama": "Cama de sacos lista: aquí también se tiende el saco de dormir",
		&"parapeto": "Parapeto listo: tapa y para las balas", &"tronera": "Tronera lista: %s detrás y el bípode se apoya en el hueco" % ("acuéstate" if p.filas == 1 else "agáchate")}.get(p.tipo, ""), Colores.VERDE, 3.5)


## Los sueltos van todos juntos en una sola pieza: así se dibujan de una vez.
func _poner_suelto(donde: Transform3D) -> void:
	var p: Pieza = null
	for q in piezas:
		if q.tipo == &"saco" and q.global_position.distance_to(donde.origin) < 40.0:
			p = q
	if p == null:
		p = Pieza.new(&"saco", 1, 0, [] as Array[Transform3D])
		_sumar_pieza(p, Transform3D(Basis(), donde.origin))
	p.lugares.append(p.global_transform.affine_inverse() * donde * Transform3D(Basis(), Vector3(0, FILA * 0.5, 0)))
	p.puestos = p.lugares.size()
	p._repartir()
	p.rehacer()


## Si el saco quedó bajo tus pies, subes con él: nunca quedas metido dentro.
func _subir_con(t: Transform3D) -> void:
	var j := juego.jugador
	var l := t.affine_inverse() * j.global_position
	if absf(l.x) < LARGO * 0.5 + 0.31 and absf(l.z) < HONDO * 0.5 + 0.31 and l.y < FILA * 0.5 and l.y > -1.75:
		j.global_position.y = t.origin.y + FILA * 0.5 + 0.02
		j.velocity.y = 0.0


func quitar_uno(p: Pieza) -> bool:
	if p.puestos == 0 or not obra.is_empty():
		return false
	var cual := p.puestos - 1
	if p.tipo == &"saco":
		# El que esté más a mano, y de esos el de más arriba
		var menor := INF
		for i in p.puestos:
			var q := p.global_transform * p.lugares[i].origin
			var d := Vector2(q.x - juego.jugador.global_position.x, q.z - juego.jugador.global_position.z).length() - q.y * 1.5
			if d < menor:
				menor = d
				cual = i
	if not _devolver():
		juego.hud.avisar("No tienes sitio para guardar más sacos", Hud.LED, 2.5)
		return false
	if p.tipo == &"saco":
		p.lugares.remove_at(cual)
		p.puestos -= 1
		p._repartir()
	else:
		p.puestos -= 1
	juego.sonar(&"pano", -14.0, randf_range(0.8, 0.95))
	juego.vida.ruido = maxf(juego.vida.ruido, 0.26)
	if p.puestos == 0:
		_borrar(p)
		juego.hud.avisar("Recogiste los sacos: llevas %d" % llevas(), Hud.LETRA, 2.0)
	else:
		p.rehacer()
		_contar_troneras()
	return true


# --- Subir, acostarse y bajar ------------------------------------------------------------------------

## La plataforma o la cama que tienes debajo.
func encima(p: Vector3) -> Pieza:
	for pieza in piezas:
		if not pieza.se_acuesta() or pieza.puestos == 0:
			continue
		var l := pieza.global_transform.affine_inverse() * p
		if absf(l.x) < LARGO + 0.12 and l.z > -0.12 and l.z < HONDO * 4.0 + 0.12 and absf(l.y - pieza.alto()) < 0.20:
			return pieza
	return null


func subirse(p: Pieza) -> bool:
	if not p.se_acuesta() or not p.completa() or not _sube.is_empty() or por_que_no() != "":
		return false
	var j := juego.jugador
	dejar()
	parar("")
	juego.dejar_uso("")
	juego.hud.carrera = false
	j.apuntando = false
	j.postura = Jugador.Postura.ACOSTADO
	_mover_a(p.global_transform * Vector3(0, p.filas * FILA + 0.03, ECHADO), p.global_rotation.y)
	return true


## Al pie de los escalones o, si no hay, al costado que esté libre.
func bajarse() -> bool:
	var p := encima(juego.jugador.global_position)
	if p == null or not _sube.is_empty():
		return false
	var fin := HONDO * 4.0 + 0.45
	var sitios: Array = [Vector3(0, 0, fin), Vector3(LARGO + 0.50, 0, 1.2), Vector3(-LARGO - 0.50, 0, 1.2)]
	if p.escalera > 0:
		sitios.push_front(marco_de_escalera(p.escalera) * Vector3(0, 0, (huellas(p.filas) if p.filas > 1 else 0) * HONDO + 0.45))
	for s: Vector3 in sitios:
		var q := p.global_transform * s
		q.y = juego._piso_en(q + Vector3(0, 0.3, 0))
		if absf(q.y - p.global_position.y) > 0.7 or _choca(Transform3D(Basis(), q + Vector3(0, 0.95, 0)), Vector3(0.55, 1.5, 0.55)):
			continue
		juego.jugador.postura = Jugador.Postura.AGACHADO
		juego.jugador.apuntando = false
		_mover_a(q + Vector3(0, 0.04, 0), juego.jugador.guinada)
		return true
	juego.hud.avisar("No hay sitio para bajar: sal por donde subiste", Hud.AMBAR, 2.5)
	return false


func _mover_a(a: Vector3, rumbo: float) -> void:
	var j := juego.jugador
	_sube = {"de": j.global_position, "a": a, "t": 0.0, "dura": clampf(0.45 + 0.25 * j.global_position.distance_to(a), 0.5, 1.1), "rumbo": rumbo, "era": j.guinada}
	juego.sonar(&"roce", -11.0, 0.75)
	juego.vida.ruido = maxf(juego.vida.ruido, 0.24)


func _moverse(delta: float) -> void:
	var j := juego.jugador
	_sube.t += delta / (_sube.dura as float)
	var k := smoothstep(0.0, 1.0, minf(1.0, _sube.t))
	var de: Vector3 = _sube.de
	var a: Vector3 = _sube.a
	var p := de.lerp(a, k)
	# Primero se sube y luego se avanza, y al bajar al revés: no se cruza el borde
	p.y = lerpf(de.y, a.y, smoothstep(0.0, 0.6, k) if a.y > de.y else smoothstep(0.4, 1.0, k))
	j.global_position = p
	j.velocity = Vector3.ZERO
	j.guinada = lerp_angle(_sube.era, _sube.rumbo, k)
	if _sube.t >= 1.0:
		j.global_position = a
		_sube = {}


## Para tender el saco de dormir encima: los pies y el rumbo de la cama de sacos que tienes al lado. La identidad si no hay.
func cama_para_tender(p: Vector3, _rumbo: float) -> Transform3D:
	for pieza in piezas:
		if pieza.se_acuesta() and pieza.completa() and pieza.filas <= 3 and pieza.lejos(p) < 1.2:
			return Transform3D(pieza.global_basis, pieza.global_transform * Vector3(0, pieza.filas * FILA, HONDO * 4.0 - 0.02))
	return Transform3D.IDENTITY


# --- Cuadro a cuadro ---------------------------------------------------------------------------------

func avanzar(delta: float) -> void:
	var j := juego.jugador
	if not _sube.is_empty():
		_moverse(delta)
	if en_mano != &"":
		if por_que_no() != "" or j.con_lente() or j.apuntando or juego.hud.hoja != &"" or juego.por_el_dron() or juego.con_la_tableta():
			dejar()
		else:
			_reloj -= delta
			var giro := Vector2(j.guinada, j.cabeceo if en_mano == &"saco" else 0.0)
			if _reloj <= 0.0 and (_desde == Vector3.INF or _desde.distance_to(j.global_position) > 0.03 or absf(angle_difference(_hacia, giro.x + giro.y * 3.0)) > 0.012 or _reloj < -0.6):
				_reloj = 0.10
				_desde = j.global_position
				_hacia = giro.x + giro.y * 3.0
				_planear()
	if not obra.is_empty():
		_trabajar(delta)
	_reloj_cerca -= delta
	if _reloj_cerca <= 0.0:
		_reloj_cerca = 0.15
		_buscar_cerca()
		_apartar()
	# Mantener QUITAR sigue quitando
	if cerca != null and juego.hud.tocando(&"sacos_quitar"):
		_quitando += delta
		if _quitando >= QUITA:
			_quitando = 0.0
			quitar_uno(cerca)


func _buscar_cerca() -> void:
	cerca = null
	var menor := ALCANZA
	for p in piezas:
		if p.puestos == 0:
			continue
		var d := p.lejos(juego.jugador.global_position)
		if d < menor:
			menor = d
			cerca = p


# --- Los que caminan ------------------------------------------------------------------------------------

const ANCHO := 0.24                       ## medio cuerpo de quien pasa
const SE_PISA := 0.30                     ## hasta este alto no se rodea: se pisa

## Si yendo derecho de un punto al otro se cruzan unos sacos que no se pisan. Desde adentro siempre se puede salir.
func corta(de: Vector3, a: Vector3) -> bool:
	for p in piezas:
		if p.global_position.distance_squared_to(de) > 144.0:
			continue
		for e in p.estorbos:
			if e.y1 - e.y0 <= SE_PISA or de.y > e.y1 - 0.1 or de.y < e.y0 - 1.6:
				continue
			var m: Vector2 = e.m + Vector2.ONE * ANCHO
			var l0: Vector3 = e.inv * de
			var l1: Vector3 = e.inv * a
			if absf(l0.x) < m.x and absf(l0.z) < m.y:
				continue
			if _cruza(Vector2(l0.x, l0.z), Vector2(l1.x, l1.z), m):
				return true
	return false


static func _cruza(a: Vector2, b: Vector2, m: Vector2) -> bool:
	var entra := 0.0
	var sale := 1.0
	for eje in 2:
		var d := b[eje] - a[eje]
		if absf(d) < 0.0001:
			if absf(a[eje]) > m[eje]:
				return false
			continue
		var t0 := (-m[eje] - a[eje]) / d
		var t1 := (m[eje] - a[eje]) / d
		entra = maxf(entra, minf(t0, t1))
		sale = minf(sale, maxf(t0, t1))
	return entra <= sale


## El mismo punto, o el de al lado si cae dentro de unos sacos.
func afuera(p: Vector3, margen := 0.30) -> Vector3:
	for pieza in piezas:
		if pieza.global_position.distance_squared_to(p) > 64.0:
			continue
		for e in pieza.estorbos:
			if e.y1 - e.y0 <= SE_PISA or p.y > e.y1 + 0.4 or p.y < e.y0 - 1.6:
				continue
			var l: Vector3 = e.inv * p
			var m: Vector2 = e.m + Vector2.ONE * margen
			var dx := m.x - absf(l.x)
			var dz := m.y - absf(l.z)
			if dx <= 0.0 or dz <= 0.0:
				continue
			if dx < dz:
				l.x = (m.x + 0.02) * (1.0 if l.x >= 0.0 else -1.0)
			else:
				l.z = (m.y + 0.02) * (1.0 if l.z >= 0.0 else -1.0)
			var q: Vector3 = e.g * l
			p = Vector3(q.x, p.y, q.z)
	return p


## Lo alto de una fila que se pisa ahí, o muy abajo si no hay.
func alto_en(x: float, z: float, piso: float) -> float:
	for p in piezas:
		for e in p.estorbos:
			if e.y1 - e.y0 > SE_PISA or absf(e.y0 - piso) > 0.6:
				continue
			var l: Vector3 = e.inv * Vector3(x, e.y0, z)
			if absf(l.x) < e.m.x and absf(l.z) < e.m.y:
				return e.y1
	return -INF


## El que quedó donde se están poniendo se hace a un lado.
func _apartar() -> void:
	if piezas.is_empty():
		return
	var todos: Array[Caminante] = []
	for g in juego.patrullas.guardias:
		if g.en_pie and g.a_bordo == null and g.visible:
			todos.append(g)
	if is_instance_valid(juego.escuadra):
		for c in juego.escuadra.gente:
			todos.append(c)
	for c in todos:
		var q := afuera(c.global_position, 0.12)
		if q != c.global_position:
			c.global_position = c.global_position.move_toward(q, 0.22)
			c.global_position.y = c._suelo(c.global_position.x, c.global_position.z)


# --- Guardar la misión a la mitad ------------------------------------------------------------------------

func a_datos() -> Array:
	return piezas.filter(func(p: Pieza) -> bool: return p.puestos > 0).map(func(p: Pieza) -> Dictionary:
		return {"t": p.tipo, "b": p.global_transform, "f": p.filas, "e": p.escalera, "n": p.puestos, "l": p.lugares.slice(0, p.puestos) if p.tipo == &"saco" else []})


func de_datos(lista: Array) -> void:
	for d: Dictionary in lista:
		if not TIPOS.has(d.t):
			continue
		var suyos: Array[Transform3D] = []
		if d.t == &"saco":
			suyos.assign(d.l)
		else:
			suyos = trazar(d.t, d.f, d.e)
		var p := Pieza.new(d.t, d.f, d.e, suyos)
		_sumar_pieza(p, d.b)
		p.puestos = mini(d.n, suyos.size())
		p.rehacer()
	_contar_troneras()
