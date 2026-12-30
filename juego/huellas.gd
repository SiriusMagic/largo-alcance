class_name Huellas
extends MultiMeshInstance3D
## Las huellas en la nieve: las tuyas, las de tu escuadra y las de los enemigos. Son un solo dibujo y las viejas se van borrando.
## Quien te busca y encuentra las tuyas las sigue; tú también puedes seguir las de ellos.

const CABEN := 420
const TRANCO := 0.72                      ## metros entre una y otra
const SE_VEN := 85.0                      ## las de los demás, solo a esta distancia

var mundo: Mundo
var _cual := 0
var _ultima := {}                         ## quién -> [dónde dejó la última, qué pie]
var _mias: Array[Vector3] = []            ## las tuyas, de la más vieja a la más nueva
var _reloj := 0.0
var _lejos := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -900, 0))


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = Mundo.malla_sombra()
	multimesh.instance_count = CABEN
	for i in CABEN:
		multimesh.set_instance_transform(i, _lejos)
	var m := ShaderMaterial.new()
	m.shader = preload("res://juego/huella.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-2500, -50, -2500), Vector3(5000, 900, 6500))


## Alguien va por ahí. Deja una huella cada tranco, un pie y luego el otro.
func pasa(quien: Object, donde: Vector3, rumbo: float, mia := false, arrastra := false) -> void:
	var id := quien.get_instance_id()
	if not _ultima.has(id):
		_ultima[id] = [donde, 1.0]
		return
	var antes: Array = _ultima[id]
	if (antes[0] as Vector3).distance_squared_to(donde) < TRANCO * TRANCO:
		return
	antes[1] = -(antes[1] as float)
	antes[0] = donde
	if mundo.cielo_abierto(donde) < 0.5 or Nieve.en_el_lago(donde.x, donde.z) < 0.95:
		return
	var lado := Vector3(cos(rumbo), 0, -sin(rumbo)) * (antes[1] as float) * (0.13 if not arrastra else 0.0)
	var p := donde + lado
	p.y = mundo.altura(p.x, p.z) + 0.025
	var e := 0.5
	var dx := (mundo.altura(p.x + e, p.z) - mundo.altura(p.x - e, p.z)) / (2.0 * e)
	var dz := (mundo.altura(p.x, p.z + e) - mundo.altura(p.x, p.z - e)) / (2.0 * e)
	var arriba := Vector3(-dx, 1.0, -dz).normalized()
	var frente := Vector3(-sin(rumbo), 0, -cos(rumbo)).slide(arriba).normalized()
	var medida := Vector3(0.17, 1.0, 0.40) if not arrastra else Vector3(0.62, 1.0, 1.05)
	multimesh.set_instance_transform(_cual, Transform3D(Basis(frente.cross(arriba) * medida.x, arriba, -frente * medida.z), p))
	_cual = (_cual + 1) % CABEN
	if mia:
		_mias.append(p)
		if _mias.size() > 130:
			_mias.pop_front()


## Nevando se tapan solas, y con ventisca mucho antes.
func avanzar(delta: float, nieve: float) -> void:
	_reloj -= delta * (0.12 + 3.0 * nieve * nieve)
	if _reloj > 0.0:
		return
	_reloj = 1.0
	# Se va la más vieja de todas, que es la que toca pisar después
	multimesh.set_instance_transform(_cual, _lejos)
	_cual = (_cual + 1) % CABEN
	if not _mias.is_empty() and nieve > 0.0:
		_mias.pop_front()


## Si alguien está encima de tus huellas, por dónde siguen: unos trancos más adelante. INF si no encuentra ninguna.
func siguen(desde: Vector3) -> Vector3:
	var mejor := -1
	for i in _mias.size():
		if _mias[i].distance_squared_to(desde) < 81.0:
			mejor = i
	if mejor < 0 or mejor >= _mias.size() - 1:
		return Vector3.INF
	return _mias[mini(mejor + 14, _mias.size() - 1)]
