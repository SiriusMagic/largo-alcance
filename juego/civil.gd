class_name Civil
extends Caminante
## Gente del valle: pastores y quienes están en el hospital. Las balas no los tocan: no son un blanco del juego.

const ROPAS: Array[Dictionary] = [
	{"ropa": "8a7d66", "chaleco": "5b4b3a", "tocado": "cfc6b2"}, {"ropa": "6f7f86", "chaleco": "4a4238", "tocado": "7a5a3c", "boina": true},
	{"ropa": "9c8f7b", "chaleco": "6b4a3a", "tocado": "3f4a52"}, {"ropa": "5f6d5c", "chaleco": "70614a", "tocado": "b6a88c", "boina": true},
	{"ropa": "a59a88", "chaleco": "54606a", "tocado": "8c3f34"}, {"ropa": "7a6a78", "chaleco": "463f3a", "tocado": "d8d0bd"}]

var nino := false
var variante := 0
var de_lejos := false                    ## una sola malla: para el hospital, donde hay muchos
var acostado := false
var a_donde := Vector3.INF               ## hacia dónde camina; INF, quieto
var rapidez := 1.25
var mira := Vector3.INF
var figura: FiguraCivil
var _malla := MeshInstance3D.new()


func _ready() -> void:
	_azar.seed = 40 + variante
	if de_lejos:
		_malla.mesh = FiguraCivil.entera(variante, nino, acostado)
		_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_malla)
		return
	figura = FiguraCivil.new()
	figura.variante = variante
	figura.nino = nino
	figura.scale = Vector3.ONE * (0.70 if nino else 1.0)
	add_child(figura)


## Falso cuando ya llegó o está quieto.
func avanzar(delta: float) -> bool:
	if a_donde == Vector3.INF:
		if mira != Vector3.INF:
			_quieto(delta, _rumbo(mira))
		else:
			_mostrar(0.0, delta)
		return false
	if _ir(a_donde, rapidez, delta, 1.0):
		a_donde = Vector3.INF
		return false
	return true


func _mostrar(va: float, delta: float) -> void:
	moviendose = va > 0.2
	if figura != null:
		figura.animar(va, delta, 1 if figura.sentado else 0)
