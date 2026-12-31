class_name Cajas
extends Node3D
## Las cajas que baja el helicóptero frente al hospital: tres de munición, dos de curas y una de placas. Los tuyos las cargan hasta el tercer piso.
## De ellas sacas tú, y también ellos cuando se quedan sin vendas o sin placas.

enum En { AIRE, SUELO, BRAZOS, SITIO }

const QUE: Array[StringName] = [&"municion", &"municion", &"municion", &"curas", &"curas", &"placas"]
const NOMBRE := {&"municion": "Caja de munición", &"curas": "Caja de curas", &"placas": "Caja de placas"}
const PATIO := Vector2(8.6, 12.0)          ## dónde bajan, desde el centro del hospital
const LLEGA := 13.0                        ## segundos hasta quedar encima
const BAJA := 10.0                         ## y los que tardan las cajas en tocar el suelo
const ALTO := 24.0
const VENDAS := 16                         ## para los tuyos, en cada caja de curas
const PLACAS := 14                         ## y en la de placas

class Caja:
	var que := &""
	var en := En.AIRE
	var nodo := Node3D.new()
	var bulto := Inventario.Bulto.new()
	var lugar := Vector3.ZERO
	var destino := Vector3.ZERO
	var lleva: Companero
	var quedan := 0                        ## lo que hay para ellos

	func mover(p: Vector3) -> void:
		lugar = p
		nodo.global_position = p
		bulto.lugar = p + Vector3(0, 0.3, 0)

	func levantar() -> void:
		en = En.BRAZOS

	func dejar() -> void:
		en = En.SITIO
		lleva = null
		nodo.rotation = Vector3.ZERO
		mover(destino)

	func caer(p: Vector3) -> void:
		if en == En.BRAZOS:
			en = En.SUELO
			nodo.rotation = Vector3.ZERO
			mover(p)
		lleva = null


var juego: Principal
var hospital: Hospital
var lista: Array[Caja] = []
var tiempo := 0.0
var heli: Helicoptero
var _cuerdas: MeshInstance3D
var _dicho := false


func _ready() -> void:
	for i in QUE.size():
		var c := Caja.new()
		c.que = QUE[i]
		c.quedan = VENDAS if c.que == &"curas" else (PLACAS if c.que == &"placas" else 0)
		_dibujar(c)
		add_child(c.nodo)
		c.destino = hospital.repisas[i]
		c.bulto.mueble = StringName("caja_" + c.que)
		c.bulto.dentro = _llenar(c.que, i)
		lista.append(c)


## Una caja de campaña con sus asas, sus cierres y su letrero.
func _dibujar(c: Caja) -> void:
	var m := Molde.new()
	var tono: Color = {&"municion": Color("4f5838"), &"curas": Color("d5d3c6"), &"placas": Color("4a4f55")}[c.que]
	var pinta := Colores.liso(tono, 0.7)
	var canto := Colores.liso(tono.darkened(0.28), 0.7)
	m.poner(Molde.bloque(Vector3(0.96, 0.46, 0.60), 14.0), pinta, Transform3D(Basis(), Vector3(0, 0.23, 0)))
	m.poner(Molde.bloque(Vector3(1.00, 0.10, 0.64), 14.0), canto, Transform3D(Basis(), Vector3(0, 0.49, 0)))
	var fierro := Colores.metal()
	for x: float in [-0.28, 0.28]:
		m.poner(Molde.bloque(Vector3(0.07, 0.12, 0.03), 6.0), fierro, Transform3D(Basis(), Vector3(x, 0.43, 0.315)))
	for x: float in [-0.505, 0.505]:
		m.poner(Molde.bloque(Vector3(0.03, 0.05, 0.26), 6.0), fierro, Transform3D(Basis(), Vector3(x, 0.30, 0)))
	var franja := Colores.liso({&"municion": Color("d0b45a"), &"curas": Color("2f7d5a"), &"placas": Color("6ec3dd")}[c.que], 0.7)
	for z: float in [-0.303, 0.303]:
		m.poner(Molde.bloque(Vector3(0.90, 0.05, 0.012), 14.0), franja, Transform3D(Basis(), Vector3(0, 0.09, z)))
	m.en(c.nodo)
	for lado: float in [1.0, -1.0]:
		var t := Label3D.new()
		t.text = {&"municion": "MUNICIÓN", &"curas": "CURAS", &"placas": "PLACAS"}[c.que]
		t.font = load("res://letras/RobotoCondensed-Bold.ttf")
		t.font_size = 96
		t.pixel_size = 0.0016
		t.outline_size = 0
		t.modulate = Color("23281c") if c.que == &"curas" else Color("e8e2cc")
		t.position = Vector3(0, 0.26, 0.306 * lado)
		t.rotation.y = 0.0 if lado > 0.0 else PI
		c.nodo.add_child(t)


## Cada una con lo suyo. La munición es para las armas que llevas, ya puesta en los cargadores más grandes que les entran.
func _llenar(que: StringName, i: int) -> Contenedor:
	var c := Contenedor.new(NOMBRE[que], 8, 8)
	var inv := juego.inventario
	match que:
		&"municion":
			var armas: Array[Objeto] = []
			for r: StringName in [&"rifle", &"larga", &"pistola"]:
				if inv.cargado(r) != null:
					armas.append(inv.cargado(r))
			if armas.is_empty():
				armas.append(Objeto.nuevo(&"carabina"))
			# La primera es para el arma principal, la segunda para la otra larga y la tercera lleva de todo un poco
			var para: Array = [[armas[0]], [armas[mini(1, armas.size() - 1)]], armas][i]
			for a: Objeto in para:
				var grande := Objeto.el_mas_grande_de(a.id)
				if grande != &"":
					for k in (4 if para.size() == 1 else 1):
						var o := Objeto.nuevo(grande)          # nace lleno
						if not c.guardar(o):
							break
			for vuelta in 6:
				for a: Objeto in para:
					var caja := Objeto.nuevo(Objeto.BALAS[a.balas_de_siempre()].caja, 1)
					caja.cantidad = caja.dato("max")
					c.guardar(caja)
		&"curas":
			for k: Array in [[&"venda", 6], [&"torniquete", 3], [&"botiquin", 2], [&"primeros_auxilios", 1], [&"analgesico", 4], [&"botella", 2], [&"racion", 2]]:
				var o := Objeto.nuevo(k[0], k[1])
				if k[0] == &"botella":
					o.completar()
				c.guardar(o)
		&"placas":
			for k in 8:
				c.guardar(Objeto.nuevo(&"placa_compuesta").completar())
	c.buscado = true
	return c


## Falso cuando ya no queda nada que mover.
func avanzar(delta: float) -> void:
	tiempo += delta
	if tiempo < LLEGA + BAJA + 14.0:
		_volar(delta)
	elif heli != null:
		heli.queue_free()
		heli = null
	for c in lista:
		if c.en == En.BRAZOS and is_instance_valid(c.lleva):
			c.nodo.global_transform = c.lleva.global_transform * Transform3D(Basis(), Vector3(0, 0.93, -0.52))
			c.lugar = c.lleva.global_position
			c.bulto.lugar = c.lugar + Vector3(0, -50, 0)          # en brazos no se abre
	if lista[0].en != En.AIRE:
		_repartir()


func _patio() -> Vector3:
	var p := hospital.to_global(Vector3(PATIO.x, 0, PATIO.y))
	p.y = juego.mundo.altura(p.x, p.z)
	return p


## Dónde queda cada una en el patio.
func _en_el_patio(i: int) -> Vector3:
	var p := hospital.to_global(Vector3(PATIO.x + (i % 3 - 1) * 1.25, 0, PATIO.y + (i / 3) * 1.0 - 0.5))
	p.y = juego.mundo.altura(p.x, p.z)
	return p


func _volar(delta: float) -> void:
	var base := _patio()
	if heli == null and tiempo < LLEGA + BAJA:
		heli = Helicoptero.new()
		add_child(heli)
		_cuerdas = MeshInstance3D.new()
		_cuerdas.mesh = ImmediateMesh.new()
		_cuerdas.material_override = Colores.liso(Color("2c2b26"), 0.9)
		_cuerdas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_cuerdas)
	if heli == null:
		return
	var llega := clampf(tiempo / LLEGA, 0.0, 1.0)
	var se_va := maxf(0.0, tiempo - LLEGA - BAJA - 0.8)
	var k := pow(1.0 - llega, 2.0)
	var p := base + Vector3(30.0 * k, ALTO + 40.0 * k + 0.25 * sin(tiempo * 1.3), 520.0 * k)
	p += Vector3(-3.0 * se_va, 1.6 * se_va, 1.8 * pow(se_va, 2.0))
	heli.position = p
	heli.rotation = Vector3(0.12 * smoothstep(0.4, 0.8, llega) * (1.0 - smoothstep(0.88, 1.0, llega)) - 0.14 * smoothstep(0.5, 2.5, se_va), PI * smoothstep(0.5, 4.0, se_va), 0.02 * sin(tiempo * 1.1))
	heli.girar(delta, base.y)
	heli.oir(juego.jugador.global_position, delta)
	var baja := smoothstep(0.0, 1.0, clampf((tiempo - LLEGA) / BAJA, 0.0, 1.0))
	var malla := _cuerdas.mesh as ImmediateMesh
	malla.clear_surfaces()
	if lista[0].en != En.AIRE:
		return
	# Cuelgan de cuatro cuerdas, las seis juntas
	var cuelga := p + Vector3(0, 0.4, 0)
	var y := lerpf(p.y - 5.0, base.y, baja)
	var vaiven := (1.0 - baja) * 0.25
	malla.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in lista.size():
		var s := _en_el_patio(i)
		var q := Vector3(lerpf(p.x + (i % 3 - 1) * 1.05, s.x, baja) + vaiven * sin(tiempo * 1.7), y + (s.y - base.y), lerpf(p.z + (i / 3) * 0.7 - 0.35, s.z, baja) + vaiven * cos(tiempo * 1.4))
		lista[i].mover(q)
		if i in [0, 2, 3, 5]:
			malla.surface_add_vertex(cuelga)
			malla.surface_add_vertex(q + Vector3(0, 0.54, 0))
	malla.surface_end()
	if baja >= 1.0:
		for i in lista.size():
			lista[i].en = En.SUELO
			lista[i].mover(_en_el_patio(i))
			juego.inventario.bultos.append(lista[i].bulto)
		malla.clear_surfaces()
		juego.sonar(&"golpe", -10.0, 0.8)
		juego.hud.avisar("Bajaron las cajas: munición, curas y placas", Colores.VERDE, 5.0)


## Una para cada uno, empezando por el que está más cerca. Si vas solo, se quedan en el patio.
func _repartir() -> void:
	if not is_instance_valid(juego.escuadra):
		return
	for c in lista:
		if c.en == En.BRAZOS and (not is_instance_valid(c.lleva) or c.lleva.carga != c):
			c.caer(c.lugar)
		if c.en != En.SUELO or (is_instance_valid(c.lleva) and c.lleva.carga == c):
			continue
		var quien: Companero = null
		for x in juego.escuadra.gente:
			if x.estado == Companero.Estado.SIGUE and x.carga == null and x.tarea == Companero.Tarea.NADA and x.susto <= 0.0 and not x.de_escolta \
					and (quien == null or x.global_position.distance_to(c.lugar) < quien.global_position.distance_to(c.lugar)):
				quien = x
		if quien == null:
			return
		quien.carga = c
		quien.estado = Companero.Estado.CARGA
		c.lleva = quien
		if not _dicho:
			_dicho = true
			juego.escuadra.decir(quien.rol, "Subimos las cajas al tercer piso", true)


func a_datos() -> Dictionary:
	return {"tiempo": tiempo, "lista": lista.map(func(c: Caja) -> Dictionary: return {"en": En.SUELO if c.en == En.BRAZOS else c.en, "quedan": c.quedan, "p": c.lugar, "dentro": c.bulto.dentro.objetos.map(Campana._a_datos)})}


func de_datos(d: Dictionary) -> void:
	tiempo = d.tiempo
	for i in mini(lista.size(), d.lista.size()):
		var c := lista[i]
		var k: Dictionary = d.lista[i]
		c.quedan = k.quedan
		c.bulto.dentro.objetos.assign((k.dentro as Array).map(Campana._de_datos))
		if k.en == En.AIRE:
			continue
		c.en = k.en
		c.mover(c.destino if k.en == En.SITIO else k.p)
		if not c.bulto in juego.inventario.bultos:
			juego.inventario.bultos.append(c.bulto)
	_dicho = arriba() > 0
	# A medio bajar: la bajada empieza otra vez
	if lista[0].en == En.AIRE:
		tiempo = 0.0
	else:
		tiempo = maxf(tiempo, LLEGA + BAJA + 14.0)


func arriba() -> int:
	return lista.filter(func(c: Caja) -> bool: return c.en == En.SITIO).size()


## La caja de donde un compañero puede sacar eso, o nada.
func con(que: StringName) -> Caja:
	for c in lista:
		if c.que == que and c.quedan > 0 and c.en in [En.SUELO, En.SITIO]:
			return c
	return null
