class_name Cesped
extends MultiMeshInstance3D
## Hierba baja alrededor del jugador. Solo existe la que está a menos de 36 m, y siempre sale en el mismo sitio:
## así todo el valle parece cubierto sin cargar al teléfono.

const PASO := 0.95                       ## metros entre matas
const RADIO := 36.0
var mundo: Mundo
var _centro := Vector2.INF
var _ruido := FastNoiseLite.new()


func _init(m: Mundo, material: Material) -> void:
	mundo = m
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ruido.seed = Mundo.SEMILLA
	_ruido.frequency = 0.018
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = m._mechon()
	multimesh.instance_count = int(pow(RADIO * 2.0 / PASO + 2.0, 2.0) * 0.8)
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3(-2100, -50, -2100), Vector3(4200, 500, 6500))


func seguir(donde: Vector3) -> void:
	var c := Vector2(donde.x, donde.z)
	if c.distance_to(_centro) < 7.0:
		return
	_centro = c
	var n := 0
	var medio := ceili(RADIO / PASO)
	var i0 := floori(c.x / PASO)
	var k0 := floori(c.y / PASO)
	for i in range(i0 - medio, i0 + medio + 1):
		for k in range(k0 - medio, k0 + medio + 1):
			var azar := absi(hash(Vector2i(i, k)))
			var x := (i + (azar % 97) / 97.0) * PASO
			var z := (k + (azar / 97 % 89) / 89.0) * PASO
			var d := Vector2(x, z).distance_to(c)
			if d > RADIO or n >= multimesh.instance_count:
				continue
			# Tupida cerca del cauce y a manchas en lo demás. Nada en el agua, el camino ni la roca
			var cauce := absf(x - Mundo.camino(z))
			var tupido := _ruido.get_noise_2d(x, z) * 1.3 + 0.42 * smoothstep(170.0, 25.0, cauce) + 0.12
			if cauce < 5.0 or tupido < (azar / 8633 % 71) / 71.0 * 0.60 or (z < 1035.0 and absf(x - Mundo.pista(z)) < 3.0):
				continue
			var y := mundo.altura(x, z)
			if y > 130.0:
				continue
			# Chica al borde, para que no se note dónde empieza
			var t := (0.20 + 0.24 * ((azar / 613 % 53) / 53.0)) * smoothstep(RADIO, RADIO * 0.72, d)
			multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, float(azar % 628) / 100.0).scaled(Vector3(t * 1.25, t, t * 1.25)), Vector3(x, y - 0.02, z)))
			n += 1
	multimesh.visible_instance_count = n
