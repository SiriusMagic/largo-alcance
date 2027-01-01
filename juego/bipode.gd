class_name Bipode
extends Node3D
## Las patas del bípode de un arma: se abren, se alargan y apoyan las puntas donde Cobijo encontró suelo, repisa o roca.
## Cuelga del modelo del arma (a lo largo de Y, la boca hacia abajo y la mira hacia +Z) y reemplaza a las patas recogidas que trae dibujadas.

## La bisagra de cada clase, en el modelo
const EN_RIFLE := Vector3(0, -0.235, -0.046)
const EN_LIGERA := Vector3(0, -0.392, -0.030)
const LARGO := Vector2(0.215, 0.47)       ## lo más corta y lo más larga que queda una pata
const FIJO := 0.200                       ## el tramo de arriba; el de abajo sale de adentro
const TARDA := 0.28

var abre := 0.0                           ## 0 recogido, 1 apoyado
var _patas: Array[Node3D] = []
var _tramos: Array[Node3D] = []
var _recogidas: Array[MeshInstance3D] = []


## Se lo pone a ese modelo si el arma lo lleva. Nada si no lleva.
static func de(modelo: Node3D, arma: StringName, con_pieza: bool) -> Bipode:
	if not lo_lleva(arma, con_pieza):
		return null
	var b := Bipode.new()
	b.name = "patas"
	b.position = EN_RIFLE if Armeria.FORMAS.has(arma) else EN_LIGERA
	for p in modelo.get_children():
		if p is MeshInstance3D and (p.name == &"bipode" or p.get_meta(&"grupo", &"") == &"bipode"):
			b._recogidas.append(p)
	b._armar(0.85 if Armeria.FORMAS.has(arma) else 1.0)
	modelo.add_child(b)
	return b


## Las ametralladoras traen el suyo; los rifles de precisión, si se lo compraste.
static func lo_lleva(arma: StringName, con_pieza: bool) -> bool:
	return Armeria.ARMAS.has(arma) and (Armeria.clase(arma) == &"ligera" or (con_pieza and Armeria.FORMAS.has(arma)))


func _armar(grueso: float) -> void:
	visible = false
	var negro := Forja._de(&"pavon", [Color("2c2f32"), 0.50, 0.35])
	var goma := Forja._de(&"plastico", [Color("1c1e20")])
	var g := grueso
	var cabeza := Molde.new()
	cabeza.poner(Molde.bloque(Vector3(0.040, 0.026, 0.020), 6.0), negro, Transform3D(Basis(), Vector3(0, 0, 0.006)))
	cabeza.en(self)
	for lado: float in [-1.0, 1.0]:
		var pata := Node3D.new()
		pata.position = Vector3(lado * 0.014, 0, 0)
		var m := Molde.new()
		m.poner(Perfil.torno([[-FIJO, 0.0070 * g], [-FIJO + 0.002, 0.0080 * g], [-FIJO + 0.018, 0.0080 * g], [-FIJO + 0.020, 0.0066 * g], [-0.004, 0.0066 * g], [0.0, 0.0050 * g]], 12), negro)
		m.en(pata)
		var tramo := Node3D.new()
		var n := Molde.new()
		n.poner(Perfil.torno([[0.0, 0.0044 * g], [0.290, 0.0044 * g]], 10), Forja._de(&"pavon", [Color("6d7175"), 0.40, 0.5]))
		n.poner(Molde.bola(0.0125 * g, 0.0110 * g, 0.0145 * g), goma, Transform3D(Basis(), Vector3(0, 0.006, 0)))
		n.en(tramo)
		pata.add_child(tramo)
		add_child(pata)
		_patas.append(pata)
		_tramos.append(tramo)


func mallas() -> Array:
	return find_children("*", "MeshInstance3D", true, false)


## `punto`: dónde toca, en el mundo, si está apoyado. Las puntas quedan a esa altura, una a cada lado.
func avanzar(apoyado: bool, punto: Vector3, delta: float) -> void:
	abre = move_toward(abre, 1.0 if apoyado else 0.0, delta / TARDA)
	visible = abre > 0.01
	for p in _recogidas:
		p.visible = not visible
	if not visible or not is_visible_in_tree():
		return
	if apoyado:
		_punto = punto
	var suave := smoothstep(0.0, 1.0, abre)
	var base := global_transform
	var inversa := base.affine_inverse()
	var adelante := -base.basis.y
	adelante.y = 0.0
	adelante = adelante.normalized() if adelante.length() > 0.01 else Vector3.FORWARD
	var lado := adelante.cross(Vector3.UP)
	# De la bisagra al suelo: cuánto baja y cuánto hay que inclinarlas para alcanzarlo
	var baja := clampf(base.origin.y - _punto.y, 0.03, LARGO.y * 0.97)
	var corre := clampf((_punto - base.origin).dot(adelante), -0.34, 0.14)
	var aparta := lerpf(0.155, 0.110, clampf((baja - 0.08) / 0.20, 0.0, 1.0))
	var tope := sqrt(maxf(0.0, LARGO.y * LARGO.y - baja * baja - aparta * aparta))
	corre = clampf(corre, -tope, tope)
	var corta := LARGO.x * LARGO.x - baja * baja - aparta * aparta
	if corta > corre * corre:
		corre = sqrt(corta) * (1.0 if corre >= 0.0 else -1.0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var mundo := base.origin + adelante * corre + lado * aparta * s + Vector3.DOWN * baja
		var va := inversa * mundo - _patas[i].position * Vector3(signf(_patas[i].position.x) * s, 1, 1)
		# El lado del modelo está al revés que el del mundo: cada pata va a la punta que le queda de su lado
		var cual := i if signf(va.x) == signf(_patas[i].position.x) or va.x == 0.0 else 1 - i
		var pata := _patas[cual]
		va = inversa * mundo - pata.position
		var recogida := Vector3(signf(pata.position.x) * 0.06, 1.0, -0.12).normalized() * LARGO.x
		var hacia := recogida.normalized().slerp(va.normalized(), suave)
		var largo := lerpf(LARGO.x, clampf(va.length(), LARGO.x * 0.9, LARGO.y), suave)
		pata.basis = Basis(Quaternion(Vector3.DOWN, hacia))
		_tramos[cual].position = Vector3(0, -largo, 0)


var _punto := Vector3.ZERO


## Hasta dónde llegan las puntas ahora, en el mundo.
func puntas() -> Array[Vector3]:
	var dos: Array[Vector3] = []
	for t in _tramos:
		dos.append(t.global_position)
	return dos
