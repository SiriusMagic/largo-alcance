class_name EnMano
extends Node3D
## El arma y las manos en primera persona. Cuelga de la cámara: -Z es el frente, abajo a la derecha está la cadera.
## Todo está en metros de verdad; al apuntar, el arma sube hasta que el alza queda en la línea del ojo.

## De cada arma: alto de la línea de mira, y dónde van la mano derecha y la izquierda, en el espacio del arma
## (x a la derecha, y arriba, z hacia el hombro). `ojo`: metros del ojo al origen al apuntar.
const AGARRES := {
	&"rifle": {"alza": 0.088, "der": Vector3(0, -0.078, 0.335), "izq": Vector3(0, -0.030, -0.13), "ojo": 0.42},
	&"carabina": {"alza": 0.068, "der": Vector3(0, -0.070, 0.300), "izq": Vector3(0, -0.028, -0.10), "ojo": 0.46},
	&"fusil_762": {"alza": 0.060, "der": Vector3(0, -0.070, 0.300), "izq": Vector3(0, -0.028, -0.12), "ojo": 0.52},
	&"fusil_viejo": {"alza": 0.060, "der": Vector3(0, -0.070, 0.300), "izq": Vector3(0, -0.028, -0.10), "ojo": 0.52},
	&"subfusil": {"alza": 0.058, "der": Vector3(0, -0.068, 0.200), "izq": Vector3(0, -0.030, -0.03), "ojo": 0.46},
	&"escopeta": {"alza": 0.047, "der": Vector3(0, -0.040, 0.370), "izq": Vector3(0, -0.036, -0.15), "ojo": 0.58},
	&"escopeta_auto": {"alza": 0.047, "der": Vector3(0, -0.066, 0.330), "izq": Vector3(0, -0.036, -0.15), "ojo": 0.56},
	&"pistola": {"alza": 0.0478, "der": Vector3(0, -0.050, 0.060), "izq": Vector3(-0.010, -0.060, 0.045), "ojo": 0.46},
}
const CADERA := Vector3(0.150, -0.185, -0.58)
const CADERA_RIFLE := Vector3(0.165, -0.225, -0.66)
const CADERA_PISTOLA := Vector3(0.115, -0.150, -0.46)

var arma := &"rifle"
var arrastre := Vector2.ZERO      ## cuánto giró la vista: el arma llega un poco después
var recarga := 0.0                ## 1 = empieza, 0 = lista
var _armas := {}                  ## ranura -> {nodo, izquierda, agarre}
var _saque := 1.0
var _corre := 0.0
var _pared := 0.0
var _patada := 0.0
var _demora := Vector2.ZERO
var _fase := 0.0
var _anda := 0.0
var _respira := 0.0

static var _de_cerca := {}


func rehacer(traje: Dictionary) -> void:
	for hijo in get_children():
		remove_child(hijo)
		hijo.queue_free()
	_armas.clear()
	for ranura: StringName in [&"rifle", &"larga", &"pistola"]:
		var id: StringName = traje.get(ranura, &"")
		if id == &"":
			continue
		var clave := &"rifle" if ranura == &"rifle" else (&"pistola" if ranura == &"pistola" else id)
		var agarre: Dictionary = AGARRES[clave].duplicate()
		if id == &"pistola_45":
			agarre.alza *= 1.12
		var nodo := Node3D.new()
		var modelo := Armeria.modelo(id, traje, false, true)
		modelo.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI)
		nodo.add_child(modelo)
		for pieza in modelo.get_children():
			_acercar(pieza as MeshInstance3D)
		var derecha := Node3D.new()
		_brazo(derecha, 1.0, agarre.der, ranura, traje)
		nodo.add_child(derecha)
		var izquierda := Node3D.new()
		_brazo(izquierda, -1.0, agarre.izq, ranura, traje)
		nodo.add_child(izquierda)
		add_child(nodo)
		_armas[ranura] = {"nodo": nodo, "izquierda": izquierda, "agarre": agarre, "boca": _boca(id)}
	_ver()


static func _boca(id: StringName) -> float:
	if Armeria.FORMAS.has(id):
		return Armeria.FORMAS[id].boca - (0.20 if Armeria.FORMAS[id].sil else 0.0)
	return {&"carabina": -0.485, &"fusil_viejo": -0.485, &"fusil_762": -0.585, &"subfusil": -0.24, &"escopeta": -0.58, &"escopeta_auto": -0.58, &"pistola_sil": -0.27}.get(id, -0.112)


## Antebrazo con la manga arrugada, puño del guante y una mano que de verdad agarra.
func _brazo(en: Node3D, lado: float, mano: Vector3, ranura: StringName, traje: Dictionary) -> void:
	var m := Molde.new()
	var manga := Operador.tela_torso(traje)
	var guante := Operador.tela_guante(traje)
	var oscuro := Colores.tela(Color("26272a"))
	var corta := ranura == &"pistola"
	var codo := mano + (Vector3(0.13, -0.20, 0.27) if lado > 0.0 else Vector3(-0.21, -0.24, 0.27))
	var muneca := mano + (codo - mano).normalized() * 0.075 + Vector3(lado * 0.004, 0.006, 0)
	var hacia := (codo - muneca).normalized()
	# Manga: se ensancha hacia el codo y hace pliegues
	var anillos := []
	var largo := muneca.distance_to(codo) + 0.12
	for k in 15:
		var t := k / 14.0
		var r := lerpf(0.034, 0.060, t) + 0.0028 * sin(k * 2.4) * (1.0 - t * 0.5)
		anillos.append([0.028 + t * largo, r, r * 0.92, 0.0018 * sin(k * 1.3), 0.0018 * cos(k * 1.9)])
	var eje := Transform3D(Basis(Quaternion(Vector3.UP, hacia)), muneca)
	m.poner(Molde.tubo(anillos, 2.0, 18), manga, eje)
	m.poner(Molde.tubo([[0.016, 0.0335, 0.031], [0.024, 0.0365, 0.034], [0.044, 0.0365, 0.034], [0.050, 0.034, 0.032]], 2.0, 18), guante, eje)
	m.poner(Molde.tubo([[0.004, 0.0315, 0.0275], [0.022, 0.0325, 0.029]], 2.0, 18), oscuro, eje)
	if lado < 0.0:
		# Reloj sobre la manga
		m.poner(Molde.tubo([[0.066, 0.0405, 0.0385], [0.086, 0.0415, 0.0395]], 2.0, 18), oscuro, eje)
		m.poner(Molde.tubo([[0.0, 0.017, 0.017], [0.008, 0.017, 0.017], [0.009, 0.014, 0.014]], 2.0, 18), Colores.metal(), Transform3D(Basis(Quaternion(Vector3.UP, (Vector3.UP * 0.8 + Vector3(-0.3, 0, 0.35)).normalized())), eje * Vector3(0, 0.076, 0) + Vector3(-0.010, 0.036, 0.010)))
	if lado > 0.0:
		_mano_derecha(m, mano, guante, oscuro)
	elif corta:
		_mano_de_apoyo(m, mano, guante, oscuro)
	else:
		_mano_izquierda(m, mano, guante, oscuro)
	# Dorso hasta la muñeca
	var dorso := Molde.barra(mano + Vector3(lado * 0.012, -0.004, 0.012), muneca + hacia * 0.02, 0.031, 0.0285, 14)
	m.poner(dorso[0], guante, dorso[1])
	m.en(en)
	for hijo in en.get_children():
		_acercar(hijo as MeshInstance3D)


## Un dedo de tres falanges por los puntos dados.
func _dedo(m: Molde, tela: Material, puntos: Array, grueso := 0.0105) -> void:
	for k in puntos.size() - 1:
		var b := Molde.barra(puntos[k], puntos[k + 1], grueso * (1.0 - 0.07 * k), grueso * (0.93 - 0.07 * k), 10)
		m.poner(b[0], tela, b[1])
		m.poner(Molde.bola(grueso * (0.99 - 0.07 * k), grueso * (0.99 - 0.07 * k), grueso * (0.99 - 0.07 * k)), tela, Transform3D(Basis(), puntos[k + 1]))


## En la empuñadura: tres dedos la rodean, el índice va al gatillo y el pulgar cruza por detrás.
func _mano_derecha(m: Molde, c: Vector3, guante: Material, oscuro: Material) -> void:
	m.poner(Molde.bola(0.024, 0.042, 0.030), guante, Transform3D(Basis(Vector3.RIGHT, -0.35), c + Vector3(0.016, 0.004, 0.024)))
	for k in 3:
		var y := 0.016 - k * 0.022
		_dedo(m, guante, [c + Vector3(0.030, y, 0.012), c + Vector3(0.026, y - 0.002, -0.026), c + Vector3(0.002, y - 0.004, -0.038), c + Vector3(-0.020, y - 0.004, -0.020)], 0.0112)
	_dedo(m, guante, [c + Vector3(0.028, 0.034, 0.006), c + Vector3(0.026, 0.042, -0.034), c + Vector3(0.014, 0.043, -0.060)], 0.0105)
	_dedo(m, guante, [c + Vector3(0.012, 0.040, 0.034), c + Vector3(-0.012, 0.046, 0.026), c + Vector3(-0.027, 0.040, 0.000)], 0.0118)
	for k in 3:
		m.poner(Molde.bola(0.0135, 0.008, 0.009), oscuro, Transform3D(Basis(), c + Vector3(0.035, 0.016 - k * 0.022, 0.002)))


## Por debajo del guardamanos: la palma lo sostiene y los dedos suben por la derecha.
func _mano_izquierda(m: Molde, c: Vector3, guante: Material, oscuro: Material) -> void:
	m.poner(Molde.bola(0.032, 0.020, 0.046), guante, Transform3D(Basis(Vector3.BACK, -0.25), c + Vector3(-0.004, -0.018, 0.004)))
	for k in 4:
		var z := -0.036 + k * 0.0225
		_dedo(m, guante, [c + Vector3(-0.006, -0.026, z), c + Vector3(0.024, -0.020, z - 0.002), c + Vector3(0.034, 0.008, z - 0.004), c + Vector3(0.024, 0.026, z - 0.004)], 0.0112)
	_dedo(m, guante, [c + Vector3(-0.024, -0.014, 0.028), c + Vector3(-0.036, 0.008, 0.004), c + Vector3(-0.031, 0.022, -0.028)], 0.0122)
	for k in 4:
		m.poner(Molde.bola(0.010, 0.0075, 0.0095), oscuro, Transform3D(Basis(), c + Vector3(0.036, -0.004, -0.038 + k * 0.0225)))


## Con la pistola: envuelve a la derecha por delante.
func _mano_de_apoyo(m: Molde, c: Vector3, guante: Material, oscuro: Material) -> void:
	m.poner(Molde.bola(0.020, 0.040, 0.032), guante, Transform3D(Basis(Vector3.RIGHT, -0.3), c + Vector3(-0.022, 0.0, 0.012)))
	for k in 4:
		var y := 0.022 - k * 0.020
		_dedo(m, guante, [c + Vector3(-0.030, y, 0.004), c + Vector3(-0.022, y - 0.004, -0.040), c + Vector3(0.012, y - 0.006, -0.054), c + Vector3(0.036, y - 0.006, -0.036)], 0.0108)
	_dedo(m, guante, [c + Vector3(-0.018, 0.036, 0.014), c + Vector3(-0.024, 0.052, -0.014), c + Vector3(-0.020, 0.054, -0.040)], 0.0115)
	for k in 4:
		m.poner(Molde.bola(0.009, 0.0075, 0.010), oscuro, Transform3D(Basis(), c + Vector3(-0.034, 0.022 - k * 0.020, -0.008)))


## De cerca no se borra con la neblina ni con el plano cercano.
static func _acercar(pieza: MeshInstance3D) -> void:
	var de := pieza.material_override as StandardMaterial3D
	if de == null:
		return
	if not _de_cerca.has(de):
		var copia := de.duplicate() as StandardMaterial3D
		copia.uv1_world_triplanar = false
		copia.disable_fog = true
		if copia.metallic > 0.3:
			# De cerca el metal negro necesita reflejar algo para que se le vea la forma
			copia.metallic = 0.25
			copia.metallic_specular = 0.6
			copia.roughness = 0.62
			copia.albedo_color = copia.albedo_color.lightened(0.16)
		elif copia.albedo_texture == null and copia.albedo_color.s > 0.5:
			copia.albedo_color = Color.from_hsv(copia.albedo_color.h, copia.albedo_color.s * 0.80, copia.albedo_color.v * 0.72)
		_de_cerca[de] = copia
	pieza.material_override = _de_cerca[de]


func empunar(cual: StringName) -> void:
	if cual != arma:
		arma = cual
		_saque = 0.0
		recarga = 0.0
	_ver()


## Mientras lanza algo, el arma baja y vuelve.
func esconder() -> void:
	_saque = -0.4


func _ver() -> void:
	for r: StringName in _armas:
		(_armas[r].nodo as Node3D).visible = r == arma


func patear(cuanto: float) -> void:
	_patada = minf(1.0, _patada + cuanto)


## La boca del arma, en el mundo.
func boca() -> Vector3:
	if not _armas.has(arma):
		return global_position
	var a: Dictionary = _armas[arma]
	return (a.nodo as Node3D).global_transform * Vector3(0, 0.0, a.boca)


func avanzar(j: Jugador, corriendo: bool, delta: float) -> void:
	if not _armas.has(arma):
		return
	var a: Dictionary = _armas[arma]
	var nodo: Node3D = a.nodo
	var agarre: Dictionary = a.agarre
	var corta := arma == &"pistola"
	var rapidez := Vector2(j.velocity.x, j.velocity.z).length()
	_saque = minf(1.0, _saque + delta / 0.45)
	_respira += delta
	_anda = lerpf(_anda, clampf(rapidez / Jugador.PASO, 0.0, 1.8) if j.is_on_floor() else 0.0, 1.0 - exp(-9.0 * delta))
	_fase += rapidez * delta * 1.45
	_corre = lerpf(_corre, 1.0 if corriendo and rapidez > 5.0 else 0.0, 1.0 - exp(-9.0 * delta))
	_patada = lerpf(_patada, 0.0, 1.0 - exp(-13.0 * delta))
	_demora = _demora.lerp(arrastre.limit_length(40.0) * 0.0009, 1.0 - exp(-12.0 * delta))
	arrastre = Vector2.ZERO
	# Con una pared al frente, el arma se recoge en vez de atravesarla
	var largo := 0.42 - (a.boca as float) * 0.7
	var ojo := global_position
	var toca := j.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, ojo - global_basis.z * largo, 1))
	var cerca := 0.0 if toca.is_empty() else clampf(1.0 - ojo.distance_to(toca.position) / largo + 0.25, 0.0, 1.0)
	_pared = lerpf(_pared, cerca, 1.0 - exp(-12.0 * delta))
	var apunta := smoothstep(0.0, 1.0, j._apunta) * (1.0 - _pared)
	var baja := 1.0 - smoothstep(0.0, 1.0, _saque)
	var mete := sin(PI * clampf(recarga, 0.0, 1.0))
	var suelto := 1.0 - apunta * 0.88
	var lugar := (CADERA_PISTOLA if corta else (CADERA_RIFLE if arma == &"rifle" else CADERA)).lerp(Vector3(0, -(agarre.alza as float), -(agarre.ojo as float)), apunta)
	lugar += Vector3(cos(_fase) * 0.011 * _anda, -absf(sin(_fase)) * 0.013 * _anda + sin(_respira * 1.7) * 0.0022, 0) * suelto
	lugar += Vector3(-_demora.x * 0.55, _demora.y * 0.55, 0) * suelto
	lugar += Vector3(0.0, 0.010 * apunta - 0.004, 0.055) * _patada
	lugar += Vector3(-0.05, -0.07, 0.05) * _corre * (1.0 - apunta)
	lugar += Vector3(-0.02, -0.055, 0.02) * mete
	lugar += Vector3(0.0, -0.30, 0.06) * baja
	lugar += Vector3(0.02, -0.04, 0.16) * _pared
	if j.saltando:
		lugar.y -= clampf(j.velocity.y * 0.006, -0.03, 0.03)
	# Desde la cadera la boca mira al centro de la pantalla
	var giro := Vector3(0.035, 0.050, 0.0).lerp(Vector3.ZERO, apunta)
	giro += Vector3(-_demora.y * 0.9, -_demora.x * 1.1, -_demora.x * 0.8) * suelto
	giro += Vector3(0.075 if not corta else 0.16, 0, 0) * _patada
	giro += Vector3(-0.28, 0.75, 0.20) * _corre * (1.0 - apunta)
	giro += Vector3(0.22, 0.10, -0.42) * mete
	giro += Vector3(-0.75, 0.15, 0.2) * baja
	giro += Vector3(0.85, 0.35, 0.0) * _pared
	nodo.transform = Transform3D(Basis.from_euler(giro), lugar)
	# La izquierda va por el cargador y vuelve
	(a.izquierda as Node3D).position = Vector3(-0.03, -0.20, 0.10) * smoothstep(0.15, 0.6, mete)
	(a.izquierda as Node3D).rotation = Vector3(-0.35, 0, 0.2) * smoothstep(0.15, 0.6, mete)
