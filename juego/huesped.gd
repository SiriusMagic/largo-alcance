class_name Huesped
extends Vecino
## Quien está dentro de la casa de la orilla, sin armas: el que se busca, que fuma y va de una ventana a otra, o quien trabaja ahí.
## Anda por una fila de sitios, siempre del uno al de al lado, así nunca cruza una pared. Si hay alarma, el buscado se esconde y después sale por atrás.

const APURO := 3.6

var fila: Array[Vector2] = []             ## sitios, en el mundo
var se_queda: Array[Vector2] = []         ## cuánto para en cada uno, de y a; en cero pasa de largo
var mira_en: Array[float] = []            ## hacia dónde mira ahí
var hasta := 0                            ## los que recorre en calma: los demás son para huir
var fuma := false
var _en := 0
var _meta := 0
var _paciencia := 0.0
var _huye := 0                            ## 0 en calma, 1 corre al cuarto, 2 escondido, 3 sale
var _brasa: MeshInstance3D
var _humo: CPUParticles3D
var _pita := 0.0
var _sentido := -1


func _ready() -> void:
	super()
	_poner_en(fila[_en])
	_paciencia = _azar.randf_range(3.0, 7.0)
	_meta = _en
	if fuma:
		_encender()


## El suelo de la casa, no el del terreno.
func _poner_en(p: Vector2) -> void:
	position = Vector3(p.x, _suelo(p.x, p.y), p.y)


func empezar_en(cual: int) -> void:
	_en = cual


## La punta del puro: se ve a través del vidrio, y con la térmica es lo más caliente.
func _encender() -> void:
	_brasa = MeshInstance3D.new()
	_brasa.mesh = Molde.bola(0.022, 0.022, 0.022)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.render_priority = 2
	m.disable_fog = true
	_brasa.material_override = m
	_brasa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_brasa.position = Vector3(0.03, 1.60, -0.24)
	_pose.add_child(_brasa)


func brasa_en() -> Vector3:
	return _brasa.global_position if _brasa != null else ojos()


func con_calor(si: bool) -> void:
	if _brasa == null:
		return
	(_brasa.material_override as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX if si else BaseMaterial3D.BLEND_MODE_ADD
	_brasa.set_meta(&"calor", si)


func en_el_cuarto() -> bool:
	return _en == 0 and _meta == 0


func avanzar(delta: float, _oido := 0.0, _tapa := 0.0) -> void:
	if not en_pie or hace in [Hace.SE_FUE, Hace.SUBIDO]:
		return
	visto_desde += delta
	if _brasa != null:
		# Cada pocos segundos le da una calada y la brasa se aviva
		_pita += delta
		var fuerte := 0.45 + 0.55 * pow(maxf(0.0, sin(_pita * 0.9)), 6.0)
		var con: bool = _brasa.get_meta(&"calor", false)
		(_brasa.material_override as StandardMaterial3D).albedo_color = Color(1, 0, 1, 1) if con else Color(1.0, 0.42, 0.12, fuerte)
		var ojo := get_viewport().get_camera_3d()
		var lejos := ojo.global_position.distance_to(_brasa.global_position) if ojo != null else 10.0
		_brasa.scale = Vector3.ONE * clampf(lejos * 0.022, 1.0, 3.0) * (1.35 if con else 0.8 + 0.5 * fuerte)
	if hace == Hace.CORRE:
		return                               # afuera lo lleva Orilla
	if _en != _meta:
		var paso := signi(_meta - _en)
		if _recto(fila[_en + paso], APURO if en_panico else PASO, delta):
			_en += paso
			if _en == _meta:
				_llego()
		return
	_quieto(delta, mira_en[_en] + 0.22 * sin(visto_desde * 0.6 + variante))
	_paciencia -= delta
	if _paciencia > 0.0:
		return
	if _huye == 2:
		_huye = 3
		_meta = fila.size() - 1
		cambio.emit(self)
	elif _huye == 0 and not en_panico:
		# De punta a punta, y a veces se arrepiente y vuelve
		if _azar.randf() < 0.15:
			_sentido = -_sentido
		if _en + _sentido < 0 or _en + _sentido >= hasta:
			_sentido = -_sentido
		_meta = _en + _sentido


func _llego() -> void:
	var q := se_queda[_en]
	_paciencia = _azar.randf_range(q.x, q.y)
	if _huye == 1:
		_huye = 2
		_paciencia = _azar.randf_range(7.0, 10.0)
		cambio.emit(self)
	elif _huye == 3:
		huye_por.clear()
		hace = Hace.CORRE
		cambio.emit(self)


## El buscado se mete al cuarto y, cuando cree que pasó, corre a la camioneta. Los demás se quedan agachados donde no se ven.
func alarmar() -> void:
	if not en_pie or en_panico or hace == Hace.SE_FUE:
		return
	en_panico = true
	_meta = 0
	_huye = 1
	if _en == 0:
		_llego()
	if papel != &"buscado":
		_huye = 4
	cambio.emit(self)


func saliendo() -> bool:
	return _huye == 3
