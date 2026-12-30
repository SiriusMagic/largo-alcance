class_name Brazos
extends Node3D
## Los brazos del soldado detallado en primera persona: las mangas, los guantes y el reloj de verdad.
## Los hombros van bajo la cámara y las manos siguen al arma, así que los codos se doblan solos.

const HOMBROS := Transform3D(Basis.IDENTITY, Vector3(0, -1.655, 0.10))
## Del espacio del arma (cañón a lo largo de Y) al de la cámara
const AL_FRENTE := Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))

const LIBRE := 0.150              ## cuánto baja la mano derecha del alza para que el pulgar no asome, en metros

var soldado: Soldado
var _g: Array[Transform3D] = []
var _esfera: Node3D


func _init(traje: Dictionary) -> void:
	soldado = Soldado.new(true, true)
	var van: Array[StringName] = [&"camisa", &"manos"]
	if traje.get(&"guantes", &"finos") != &"sin_guantes":
		van.append(&"guantes")
	if traje.get(&"reloj", &"tactico") != &"sin_reloj":
		van.append(&"reloj")
	soldado.vestir(traje, van)
	for malla: MeshInstance3D in soldado.piezas.values():
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		malla.custom_aabb = AABB(Vector3(-2, -1, -3), Vector3(4, 4, 6))
	add_child(soldado)
	_esfera = Complementos.reloj(traje.get(&"reloj", &"tactico"))
	if _esfera != null:
		add_child(_esfera)
		for malla: MeshInstance3D in _esfera.find_children("*", "MeshInstance3D", true, false):
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_g.resize(14)
	_g.fill(HOMBROS)


## `arma`: dónde está en la cámara. Las manos son las que agarran el .338, corridas a donde cada arma tiene lo suyo.
func agarrar(arma: Transform3D, agarre: Dictionary, corta: bool, apunta: float, izquierda: Transform3D) -> void:
	var r := soldado.reposo
	var suyo: Dictionary = EnMano.AGARRES[&"rifle"]
	# La mano del .338 lleva el pulgar arriba, a 14 cm de la línea de mira. En las armas bajas, al apuntar, la muñeca gira y baja
	# lo que falte: el pulgar se queda por debajo del alza y no tapa
	var falta := maxf(0.0, LIBRE - (agarre.alza as float) + (agarre.der as Vector3).y) * apunta
	var cede := Transform3D(Basis(Vector3.BACK, -falta * (2.0 if corta else 5.5)), Vector3(0.0 if corta else falta * 0.20, -falta * (0.95 if corta else 0.80), 0))
	var a := arma * Transform3D(Basis(), (agarre.der as Vector3) + (Vector3(0.004, -0.024, 0.022) if corta else Vector3.ZERO)) * cede * Transform3D(Basis(), -(suyo.der as Vector3)) * Transform3D(AL_FRENTE, Vector3.ZERO) * Soldado.RIFLE.affine_inverse()
	Operador.doblar(_g, 1, HOMBROS, r, a * r[Soldado.MANO_D].origin, Vector3(0.55, -1.0, 0.15), a.basis, 0.4)
	if corta:
		# La izquierda envuelve a la derecha por delante
		var m := arma * izquierda * Transform3D(Basis(Vector3.BACK, 0.35), (agarre.izq as Vector3) - (suyo.izq as Vector3) + Vector3(0.0, 0.012, 0.035)) * Transform3D(AL_FRENTE, Vector3.ZERO) * Soldado.RIFLE.affine_inverse()
		Operador.doblar(_g, 0, HOMBROS, r, m * r[Soldado.MANO_I].origin, Vector3(-0.6, -1.0, 0.1), m.basis, 0.5)
		return
	var b := arma * izquierda * Transform3D(Basis(), (agarre.izq as Vector3) - (suyo.izq as Vector3)) * Transform3D(AL_FRENTE, Vector3.ZERO) * Soldado.RIFLE.affine_inverse()
	Operador.doblar(_g, 0, HOMBROS, r, b * r[Soldado.MANO_I].origin, Vector3(-0.45, -1.0, 0.1), b.basis, 0.6)


## Sin nada en las manos: suben y bajan al correr, una con cada paso. `cuanto`, de 0 (guardadas abajo) a 1.
func sueltas(fase: float, cuanto: float) -> void:
	var r := soldado.reposo
	for i in 2:
		var va := sin(fase + PI * i)
		var lado := -1.0 if i == 0 else 1.0
		var muneca := Vector3(lado * (0.235 - 0.05 * maxf(0.0, va)), -0.62 + 0.30 * cuanto + 0.10 * va * cuanto, -0.34 - 0.13 * va * cuanto)
		var mano := Basis.from_euler(Vector3(1.05 + 0.35 * va, lado * 0.25, 0.0))
		Operador.doblar(_g, i, HOMBROS, r, muneca, Vector3(lado * 0.8, -0.8, 0.5), mano, 0.5)


func listo(con_izquierda: bool) -> void:
	if not con_izquierda:
		# Guardada bajo la pantalla mientras hace la seña
		for k in [1, 2, 3]:
			_g[k] = Transform3D(Basis(), Vector3(0, -6, 0))
	soldado.poner(_g)
	if _esfera != null:
		_esfera.transform = _g[Soldado.ANTEBRAZO_I]
