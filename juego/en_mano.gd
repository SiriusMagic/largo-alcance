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
	&"fusil_bullpup": {"alza": 0.076, "der": Vector3(0, -0.076, 0.105), "izq": Vector3(0, -0.036, -0.085), "ojo": 0.34},
	&"carabina_corta": {"alza": 0.070, "der": Vector3(0, -0.068, 0.295), "izq": Vector3(0, -0.034, -0.045), "ojo": 0.44},
	&"carabina_palanca": {"alza": 0.052, "der": Vector3(0, -0.052, 0.290), "izq": Vector3(0, -0.026, -0.10), "ojo": 0.50},
	&"subfusil_45": {"alza": 0.056, "der": Vector3(0, -0.078, 0.205), "izq": Vector3(0, -0.044, 0.02), "ojo": 0.46},
	&"subfusil_compacto": {"alza": 0.044, "der": Vector3(0, -0.072, 0.080), "izq": Vector3(0, -0.050, -0.070), "ojo": 0.42},
	&"ametralladora": {"alza": 0.074, "der": Vector3(0, -0.074, 0.335), "izq": Vector3(0, -0.040, -0.10), "ojo": 0.52},
	&"ametralladora_762": {"alza": 0.074, "der": Vector3(0, -0.074, 0.335), "izq": Vector3(0, -0.040, -0.10), "ojo": 0.52},
	&"escopeta_doble": {"alza": 0.040, "der": Vector3(0, -0.036, 0.255), "izq": Vector3(0, -0.032, -0.10), "ojo": 0.50},
	&"revolver": {"alza": 0.0478, "der": Vector3(0.002, -0.078, 0.074), "izq": Vector3(-0.010, -0.086, 0.060), "ojo": 0.48},
	&"pistola": {"alza": 0.0478, "der": Vector3(0.002, -0.080, 0.070), "izq": Vector3(-0.010, -0.088, 0.055), "ojo": 0.46},
}
## Hasta dónde llega el cañón de cada una
const BOCAS := {&"carabina": -0.485, &"fusil_viejo": -0.485, &"fusil_762": -0.585, &"subfusil": -0.24, &"escopeta": -0.58, &"escopeta_auto": -0.58, &"pistola_sil": -0.27,
	&"fusil_bullpup": -0.40, &"carabina_corta": -0.345, &"carabina_palanca": -0.52, &"subfusil_45": -0.26, &"subfusil_compacto": -0.17, &"ametralladora": -0.56, &"ametralladora_762": -0.62,
	&"escopeta_doble": -0.44, &"pistola_chica": -0.090, &"revolver": -0.150}
const LARGO_A_LA_VISTA := 0.62        ## metros del ojo al medio del arma
const CADERA := Vector3(0.150, -0.185, -0.58)
const CADERA_RIFLE := Vector3(0.165, -0.225, -0.66)
const CADERA_PISTOLA := Vector3(0.115, -0.150, -0.46)

var arma := &"rifle"
var arrastre := Vector2.ZERO      ## cuánto giró la vista: el arma llega un poco después
var recarga := 0.0                ## 1 = empieza, 0 = lista
var _armas := {}                  ## ranura -> {nodo, agarre}
var _brazos: Brazos
var _saque := 1.0
var _corre := 0.0
var _pared := 0.0
var _patada := 0.0
var _demora := Vector2.ZERO
var _fase := 0.0
var _anda := 0.0
var _respira := 0.0
var _sena := &""                  ## la que está haciendo la mano izquierda
var _tiempo_sena := 9.0
var gesto := Gesto.new()          ## comer, beber, curarse
var _manos_sena := {}             ## forma de la mano -> nodo

static var _de_cerca := {}


func rehacer(traje: Dictionary) -> void:
	for hijo in get_children():
		if hijo != gesto:
			remove_child(hijo)
			hijo.queue_free()
	if gesto.get_parent() == null:
		add_child(gesto)
	gesto.vestir(traje)
	_armas.clear()
	for ranura: StringName in [&"rifle", &"larga", &"pistola"]:
		var id: StringName = traje.get(ranura, &"")
		if id == &"":
			continue
		var clave := &"rifle" if Armeria.FORMAS.has(id) else (id if AGARRES.has(id) else &"pistola")
		var agarre: Dictionary = AGARRES[clave].duplicate()
		if id == &"pistola_45":
			agarre.alza *= 1.12
		var nodo := Node3D.new()
		var modelo := Armeria.del_sitio(traje, ranura, true)
		var mira: StringName = traje.get(&"mira" if ranura == &"rifle" else StringName("mira_" + ranura), &"")
		if not Miras.admite(id, mira):
			mira = &""
		agarre = Miras.agarre(id, mira, agarre)
		var patas := Bipode.de(modelo, id, traje.get(&"bipode" if ranura == &"rifle" else StringName("bipode_" + ranura), &"") != &"")
		if patas != null:
			for p: MeshInstance3D in patas.mallas():
				_acercar(p)
		modelo.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI)
		nodo.add_child(modelo)
		for pieza in modelo.get_children():
			if pieza is MeshInstance3D:
				_acercar(pieza as MeshInstance3D)
		add_child(nodo)
		_armas[ranura] = {"nodo": nodo, "agarre": agarre, "boca": Apariencia.boca(id, traje.get(&"apariencia", {}).get(ranura, {}).get("largo", 0), traje.get(&"boca" if ranura == &"rifle" else &"boca_larga", &"") != &""), "amuleto": modelo.get_node_or_null(^"amuleto"), "lente": Armeria.FORMAS.has(id) and Miras.de_aumento(mira), "ocular": Miras.ocular(id, mira), "patas": patas, "vidrio": modelo.get_node_or_null(^"vidrio")}
		if _armas[ranura].vidrio != null:
			Miras.pintar_vidrio(_armas[ranura].vidrio, mira, traje.get(&"apariencia", {}).get(ranura, {}).get("reticula", &""))
	_hacer_manos_sena(traje)
	_brazos = Brazos.new(traje)
	add_child(_brazos)
	for n: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		n.layers = VistaMira.CAPA_ARMA
	_ver()


## Dónde queda el ocular de la mira puesta, en el espacio del arma.
func ocular() -> Vector3:
	return _armas[arma].ocular if _armas.has(arma) else VistaMira.OCULAR


## Las patas del arma de las manos, si lleva.
func patas() -> Bipode:
	return _armas[arma].patas if _armas.has(arma) else null


var _reposa := 0.0                    ## 0 a 1: con el bípode apoyado el arma descansa a la altura de los ojos

## El arma que se ve ahora, o nada.
func nodo_puesto() -> Node3D:
	return _armas[arma].nodo if _armas.has(arma) else null


# --- Señas ----------------------------------------------------------------------

const TARDA_LA_SENA := 1.35
const FORMA_SENA := {&"orden_alto": &"abierta", &"orden_agrupar": &"abierta", &"orden_emboscada": &"puno", &"orden_cubrirse": &"abierta",
	&"orden_retirada": &"abierta", &"orden_flanquear": &"filo", &"orden_sigilo": &"indice", &"orden_avanzar": &"filo", &"orden_francotirar": &"indice"}

func senalar(cual: StringName) -> void:
	if FORMA_SENA.has(cual):
		_sena = cual
		_tiempo_sena = 0.0


## La izquierda suelta, con el antebrazo: abierta, de canto, en puño y con el índice arriba. La muñeca es el origen y los dedos van hacia arriba.
func _hacer_manos_sena(traje: Dictionary) -> void:
	_manos_sena.clear()
	var guante := Operador.tela_guante(traje)
	var oscuro := Colores.tela(Color("26272a"))
	var manga := Operador.tela_torso(traje)
	for forma: StringName in [&"abierta", &"filo", &"puno", &"indice"]:
		var m := Molde.new()
		var anillos := []
		for k in 13:
			var t := k / 12.0
			anillos.append([-0.050 - t * 0.34, lerpf(0.034, 0.056, t) + 0.0028 * sin(k * 2.4), lerpf(0.032, 0.052, t) + 0.0024 * sin(k * 2.1), 0.0018 * sin(k * 1.3), 0.0018 * cos(k * 1.9)])
		anillos.reverse()
		m.poner(Molde.tubo(anillos, 2.0, 18), manga)
		m.poner(Molde.tubo([[-0.062, 0.035, 0.031], [-0.052, 0.0375, 0.034], [-0.022, 0.0365, 0.033], [-0.010, 0.033, 0.026]], 2.0, 18), guante)
		m.poner(Molde.tubo([[-0.012, 0.0325, 0.0225], [0.012, 0.0335, 0.0185]], 2.6, 18), oscuro)
		# Palma: ancha y delgada. La cara de la palma mira a -Z, lejos de ti
		m.poner(Molde.tubo([[0.008, 0.031, 0.0165], [0.034, 0.039, 0.0175], [0.066, 0.042, 0.0165], [0.088, 0.040, 0.0135], [0.094, 0.034, 0.010]], 2.7, 20), guante)
		for i in 4:
			var x := 0.0315 - i * 0.021
			var largo: float = [0.074, 0.083, 0.078, 0.060][i]
			var abre := (1.5 - i) * (0.012 if forma == &"abierta" else 0.001)
			var base := Vector3(x, 0.084, 0.0)
			if forma == &"puno" or (forma == &"indice" and i > 0):
				_dedo(m, guante, [base, base + Vector3(0, 0.026, -0.012), base + Vector3(0, 0.012, -0.040), base + Vector3(0, -0.018, -0.032)], 0.0112)
			else:
				_dedo(m, guante, [base, base + Vector3(abre * 0.5, largo * 0.45, 0.001), base + Vector3(abre * 0.85, largo * 0.76, -0.002), base + Vector3(abre, largo, -0.006)], 0.0108)
			# Nudillo duro sobre el dorso
			m.poner(Molde.bola(0.0098, 0.0125, 0.0062), oscuro, Transform3D(Basis(), base + Vector3(0, -0.004, 0.0125)))
		if forma == &"abierta":
			_dedo(m, guante, [Vector3(0.026, 0.026, -0.004), Vector3(0.056, 0.052, -0.010), Vector3(0.071, 0.080, -0.012)], 0.0125)
		elif forma == &"filo":
			_dedo(m, guante, [Vector3(0.028, 0.026, -0.006), Vector3(0.045, 0.054, -0.012), Vector3(0.042, 0.084, -0.014)], 0.0122)
		else:
			_dedo(m, guante, [Vector3(0.026, 0.030, -0.008), Vector3(0.036, 0.058, -0.034), Vector3(0.008, 0.070, -0.050)], 0.0125)
		var nodo := Node3D.new()
		m.en(nodo)
		for hijo in nodo.get_children():
			_acercar(hijo as MeshInstance3D)
		nodo.visible = false
		add_child(nodo)
		_manos_sena[forma] = nodo


## Sube, hace el gesto dos veces y vuelve al arma. Devuelve cuánto está arriba, de 0 a 1.
func _mover_sena(delta: float) -> float:
	_tiempo_sena += delta
	var u := _tiempo_sena / TARDA_LA_SENA
	var arriba := smoothstep(0.0, 0.20, u) * (1.0 - smoothstep(0.80, 1.0, u))
	for forma: StringName in _manos_sena:
		(_manos_sena[forma] as Node3D).visible = u < 1.0 and FORMA_SENA.get(_sena, &"") == forma
	if u >= 1.0:
		return 0.0
	var g := clampf((u - 0.18) / 0.64, 0.0, 1.0)
	var va := sin(g * TAU * 2.0)
	var ida := 0.5 - 0.5 * cos(g * TAU * 2.0)
	var lugar := Vector3(-0.155, -0.075, -0.44)
	var giro := Vector3(0.10, 0.12, 0.10)
	match _sena:
		&"orden_alto":
			lugar += Vector3(0, 0, -0.035 * smoothstep(0.0, 0.25, g))
		&"orden_agrupar":
			lugar += Vector3(cos(g * TAU * 2.0) * 0.050, 0.035 + sin(g * TAU * 2.0) * 0.030, 0.0)
			giro += Vector3(-0.15, 0, -va * 0.25)
		&"orden_emboscada":
			lugar += Vector3(0.015, -0.02, 0)
		&"orden_cubrirse":
			lugar += Vector3(0.02, 0.030 - ida * 0.095, -0.03)
			giro = Vector3(-1.22, 0.10, 0.12)
		&"orden_retirada":
			lugar += Vector3(-0.02, 0.0, -0.05 + ida * 0.13)
			giro += Vector3(-0.55 + ida * 1.15, 0, 0.12)
		&"orden_flanquear":
			lugar += Vector3(-0.02 + sin(g * PI) * 0.03 + g * 0.09, 0.03 * sin(g * PI), -0.05)
			giro = Vector3(-0.55, 0.9 - g * 1.6, -0.35)
		&"orden_sigilo":
			lugar = Vector3(-0.050, -0.165, -0.33)
			giro = Vector3(0.05, 0.25, -0.10)
		&"orden_francotirar":
			lugar += Vector3(0.03, 0.03, -0.02)
			giro += Vector3(-0.30 - ida * 0.55, 0, 0)
		&"orden_avanzar":
			lugar += Vector3(0.0, 0.0, 0.03 - ida * 0.10)
			giro += Vector3(0.30 - ida * 1.45, 0, 0)
	var nodo: Node3D = _manos_sena[FORMA_SENA[_sena]]
	nodo.transform = Transform3D(Basis.from_euler(giro), lugar + Vector3(-0.10, -0.30, 0.12) * (1.0 - arriba))
	return arriba


static func boca_de(id: StringName, con_supresor := false) -> float:
	if Armeria.FORMAS.has(id):
		return Armeria.FORMAS[id].boca - (0.20 if con_supresor else 0.0)
	return BOCAS.get(id, -0.112)


## Un dedo de tres falanges por los puntos dados.
func _dedo(m: Molde, tela: Material, puntos: Array, grueso := 0.0105) -> void:
	_un_dedo(m, tela, puntos, grueso)


static func _un_dedo(m: Molde, tela: Material, puntos: Array, grueso := 0.0105) -> void:
	for k in puntos.size() - 1:
		var b := Molde.barra(puntos[k], puntos[k + 1], grueso * (1.0 - 0.07 * k), grueso * (0.93 - 0.07 * k), 10)
		m.poner(b[0], tela, b[1])
		m.poner(Molde.bola(grueso * (0.99 - 0.07 * k), grueso * (0.99 - 0.07 * k), grueso * (0.99 - 0.07 * k)), tela, Transform3D(Basis(), puntos[k + 1]))


## De cerca no se borra con la neblina ni con el plano cercano.
static func _acercar(pieza: MeshInstance3D) -> void:
	var de := pieza.material_override as StandardMaterial3D
	if de == null:
		# El rifle nuevo: a un palmo del ojo, el metal negro necesita un poco de luz para que se le vea la forma
		for k in pieza.mesh.get_surface_count():
			var suyo := pieza.get_surface_override_material(k) as ShaderMaterial
			if suyo == null:
				continue
			if not _de_cerca.has(suyo):
				var claro := suyo.duplicate() as ShaderMaterial
				claro.set_shader_parameter("aclara", 0.105)
				_de_cerca[suyo] = claro
			pieza.set_surface_override_material(k, _de_cerca[suyo])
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


## Por donde saltan los casquillos.
func ventana() -> Vector3:
	return (_armas[arma].nodo as Node3D).global_transform * Vector3(0.035, 0.030, 0.05) if _armas.has(arma) else global_position


## El eje del arma, en el mundo. Recogida contra una pared o corriendo no apunta a nada: vale a dónde miras.
func rumbo(j: Jugador) -> Vector3:
	if not _armas.has(arma) or _corre > 0.05 or _pared * (1.0 - j.cuanto_apunta()) > 0.05 or _saque < 0.98 or gesto.activo():
		return j.direccion()
	return -(_armas[arma].nodo as Node3D).global_basis.z.normalized()


## Las manos libres: quietas no se ven, corriendo se balancean a los lados. Las señas y lo que comes salen igual.
func _sin_arma(j: Jugador, corriendo: bool, delta: float) -> void:
	var rapidez := Vector2(j.velocity.x, j.velocity.z).length()
	arrastre = Vector2.ZERO
	_fase += rapidez * delta * PI / Jugador.zancada(rapidez)
	_corre = lerpf(_corre, (1.0 if corriendo else 0.35) if rapidez > 1.8 and j.is_on_floor() else 0.0, 1.0 - exp(-7.0 * delta))
	if gesto.activo():
		_tiempo_sena = 9.0
	_mover_sena(delta)
	_brazos.visible = _corre > 0.03 and not gesto.activo()
	_brazos.sueltas(_fase, _corre)
	_brazos.listo(_tiempo_sena > TARDA_LA_SENA)


var _lejos := 0.2                     ## del ojo al ocular; lo pone la mira

func acercar_ocular(metros: float) -> void:
	_lejos = metros


var _pende := Vector2.ZERO            ## cómo se balancea el amuleto: a lo largo y a lo ancho, en radianes
var _pende_va := Vector2.ZERO

## Un péndulo: tira de él cada giro, cada paso y cada tiro.
func _colgar(nodo: Node3D, delta: float) -> void:
	var tira := Vector2(-arrastre.y * 0.010 - _patada * 5.0 + sin(_fase * 2.0) * _anda * 1.2, arrastre.x * 0.012 + cos(_fase) * _anda * 1.6)
	_pende_va += (tira.limit_length(6.0) * 6.0 - _pende * 120.0 - _pende_va * 3.4) * minf(delta, 0.033)
	_pende = (_pende + _pende_va * minf(delta, 0.033)).limit_length(1.1)
	nodo.rotation = Vector3(_pende.x, clampf(_pende.y, -0.1, 0.9), 0)


# --- Neutralizar por la espalda ---------------------------------------------------------

const AGARRE_FILO := {"alza": 0.05, "der": Vector3(0.0, -0.04, 0.0), "izq": Vector3(-0.010, -0.05, 0.0), "ojo": 0.46}
var _filo: Node3D
var _t_filo := 0.0
var _dura_filo := 0.0

func derribar(id: StringName, dura: float) -> void:
	terminar_derribo()
	_filo = Node3D.new()
	var hoja := Forja.filo(id, &"pavonado")
	hoja.basis = Basis(Vector3.RIGHT, PI * 0.5 + 0.35)
	hoja.position = Vector3(0.0, -0.035, -0.01)
	_filo.add_child(hoja)
	add_child(_filo)
	for n: GeometryInstance3D in _filo.find_children("*", "GeometryInstance3D", true, false):
		n.layers = VistaMira.CAPA_ARMA
	_t_filo = 0.0
	_dura_filo = dura
	for r: StringName in _armas:
		(_armas[r].nodo as Node3D).visible = false


func terminar_derribo() -> void:
	if _filo != null:
		_filo.queue_free()
		_filo = null
		_dura_filo = 0.0
		_saque = -0.2                      # el arma vuelve a subir
		_ver()


## La izquierda va adelante y sujeta; la derecha acompaña. Al final las dos vuelven.
func _mover_derribo(delta: float) -> void:
	_t_filo += delta
	var k := clampf(_t_filo / _dura_filo, 0.0, 1.0)
	var sube := smoothstep(0.0, 0.22, k)
	var sujeta := smoothstep(0.10, 0.34, k)
	var baja := smoothstep(0.74, 0.92, k)
	var vuelve := smoothstep(0.86, 1.0, k)
	var lugar := Vector3(0.24, -0.46, -0.22).lerp(Vector3(0.17, -0.17, -0.42), sube).lerp(Vector3(0.07, -0.15, -0.52), smoothstep(0.34, 0.56, k))
	lugar += Vector3(0.02, -0.16, 0.02) * baja + Vector3(0.12, -0.34, 0.20) * vuelve
	lugar += Vector3(sin(_t_filo * 21.0) * 0.003, cos(_t_filo * 17.0) * 0.003, 0) * sujeta * (1.0 - baja)
	_filo.transform = Transform3D(Basis.from_euler(Vector3(0.10, 0.30 * sube, 0.25 * sube)), lugar)
	var izq := Vector3(-0.10, -0.16, 0.16).lerp(Vector3(-0.150, 0.165, -0.045), sujeta) + Vector3(0.0, -0.06, 0.02) * baja + Vector3(-0.05, -0.16, 0.10) * vuelve
	_brazos.visible = true
	_brazos.agarrar(_filo.transform, AGARRE_FILO, true, 0.0, Transform3D(Basis.from_euler(Vector3(-0.27 * sujeta, -0.23 * sujeta, 0.27 * sujeta)), izq))
	_brazos.listo(true)


func avanzar(j: Jugador, corriendo: bool, delta: float) -> void:
	if _filo != null:
		arrastre = Vector2.ZERO
		gesto.visible = false
		_mover_derribo(delta)
		return
	gesto.visible = gesto.activo()
	if not _armas.has(arma):
		_sin_arma(j, corriendo, delta)
		return
	var a: Dictionary = _armas[arma]
	var nodo: Node3D = a.nodo
	var agarre: Dictionary = a.agarre
	if a.amuleto != null:
		_colgar(a.amuleto, delta)
	var corta := arma == &"pistola"
	var rapidez := Vector2(j.velocity.x, j.velocity.z).length()
	_saque = minf(1.0, _saque + delta / 0.45)
	_respira += delta
	_anda = lerpf(_anda, clampf(rapidez / Jugador.PASO, 0.0, 1.8) if j.is_on_floor() else 0.0, 1.0 - exp(-9.0 * delta))
	_fase += rapidez * delta * PI / Jugador.zancada(rapidez)
	var libre := j.con_corporal()
	_corre = lerpf(_corre, 1.0 if corriendo and rapidez > Jugador.CORRE_DESDE * 0.8 and not (libre and j.encarado > 0.0) else 0.0, 1.0 - exp(-9.0 * delta))
	_patada = lerpf(_patada, 0.0, 1.0 - exp(-13.0 * delta))
	_demora = _demora.lerp(arrastre.limit_length(40.0) * 0.0009, 1.0 - exp(-12.0 * delta))
	arrastre = Vector2.ZERO
	# Con una pared al frente, el arma se recoge en vez de atravesarla
	var largo := 0.42 - (a.boca as float) * 0.7
	var ojo := global_position
	var toca := j.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojo, ojo - global_basis.z * largo, 1))
	var cerca := 0.0 if toca.is_empty() else clampf(1.0 - ojo.distance_to(toca.position) / largo + 0.25, 0.0, 1.0)
	_pared = lerpf(_pared, cerca, 1.0 - exp(-12.0 * delta))
	# Con algo delante, sin apuntar el arma baja; apuntando sigue en la cara, solo un poco más cerca
	var apunta := smoothstep(0.0, 1.0, j._apunta)
	var recoge := _pared * (1.0 - apunta)
	var baja := 1.0 - smoothstep(0.0, 1.0, _saque)
	var mete := sin(PI * clampf(recarga, 0.0, 1.0))
	var hace_sena := _mover_sena(delta) if recarga <= 0.0 else 0.0
	if recarga > 0.0:
		_tiempo_sena = 9.0
		_mover_sena(0.0)
	if gesto.activo():
		_tiempo_sena = 9.0
	nodo.visible = gesto.arriba < 0.98
	_reposa = lerpf(_reposa, 1.0 if j.apoyo != Vector3.INF else 0.0, 1.0 - exp(-8.0 * delta))
	var suelto := (1.0 - apunta * 0.88) * (1.0 - 0.75 * _reposa)
	var lugar := (CADERA_PISTOLA if corta else (CADERA_RIFLE if a.lente else CADERA)).lerp(Vector3(0, -(agarre.alza as float), -(agarre.ojo as float)), apunta)
	# Sobre el bípode, el arma descansa arriba y al frente aunque no apuntes
	lugar = lugar.lerp(Vector3(0.075, -0.150, -0.56), _reposa * (1.0 - apunta))
	var por_la_mira := j.vista == Jugador.Vista.MIRA
	if por_la_mira:
		# El ocular queda justo donde el vidrio mide lo que toca
		var suyo: Vector3 = a.ocular
		lugar = CADERA_RIFLE.lerp(Vector3(0, -suyo.y, -suyo.z - _lejos), apunta)
		suelto *= 0.35
	if libre and not por_la_mira:
		# En el pecho, el arma queda más cerca y más alta: se la ve grande, desde abajo
		lugar += Vector3(-0.055, 0.055, 0.19) * (1.0 - apunta)
		suelto = maxf(0.0, 1.0 - 2.0 * apunta)
	if not libre:
		# Con menos campo de visión todo se agranda: el arma se aleja lo justo para medir en la pantalla lo mismo que con 64 grados
		lugar.z -= LARGO_A_LA_VISTA * maxf(0.0, tan(deg_to_rad(32.0)) / tan(deg_to_rad(Jugador.campo_primera() * 0.5)) - 1.0) * (1.0 - apunta)
	lugar += Vector3(cos(_fase) * 0.011 * _anda, -absf(sin(_fase)) * 0.013 * _anda + sin(_respira * 1.7) * 0.0022, 0) * suelto
	lugar += Vector3(-_demora.x * 0.55, _demora.y * 0.55, 0) * suelto
	lugar += Vector3(0.0, 0.010 * apunta - 0.004, 0.055) * _patada * (0.35 if por_la_mira else 1.0)
	lugar += Vector3(-0.05, -0.07, 0.05) * _corre * (1.0 - apunta)
	lugar += Vector3(-0.02, -0.055, 0.02) * mete
	lugar += Vector3(0.0, -0.30, 0.06) * maxf(baja, gesto.arriba * 1.3)
	lugar += Vector3(0.012, -0.022, 0.01) * hace_sena
	lugar += Vector3(0.0, -0.13, 0.10) * recoge
	if j.saltando:
		lugar.y -= clampf(j.velocity.y * 0.006, -0.03, 0.03)
	# Desde la cadera la boca mira al centro de la pantalla
	var giro := Vector3(0.035, 0.050, 0.0).lerp(Vector3.ZERO, apunta)
	giro += Vector3(-_demora.y * 0.9, -_demora.x * 1.1, -_demora.x * 0.8) * suelto
	giro += Vector3(0.018 if por_la_mira else (0.075 if not corta else 0.16), 0, 0) * _patada
	giro += Vector3(-0.28, 0.75, 0.20) * _corre * (1.0 - apunta)
	giro += Vector3(0.22, 0.10, -0.42) * mete
	giro += Vector3(-0.75, 0.15, 0.2) * maxf(baja, gesto.arriba)
	giro += Vector3(-0.62, 0.45, 0.10) * recoge
	if libre and not por_la_mira:
		# Lo que gira el arma aquí es a dónde va la bala: solo el margen, el retroceso y la respiración, y un ladeo que no la desvía
		giro = Vector3(-0.28, 0.75, 0.20) * _corre * (1.0 - apunta) + Vector3(0.22, 0.10, -0.42) * mete + Vector3(-0.75, 0.15, 0.2) * maxf(baja, gesto.arriba) + Vector3(-0.62, 0.45, 0.10) * recoge
		giro.z += 0.13 * (1.0 - apunta)
		var va := j.corporal.del_arma()
		var gira := Basis.from_euler(Vector3(va.y, va.x, 0))
		# Gira en el hombro desde la cadera, y en el ojo con el arma en la cara: así las miras siguen alineadas
		var eje := Vector3(0.12, -0.16, -0.05).lerp(Vector3.ZERO, apunta)
		nodo.transform = Transform3D(gira, eje) * Transform3D(Basis.from_euler(giro), lugar - eje)
	else:
		nodo.transform = Transform3D(Basis.from_euler(giro), lugar)
	if a.vidrio != null:
		# El punto marca por dónde sale el tiro: el eje del arma con la cámara corporal, y el centro de la vista sin ella
		((a.vidrio as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("rumbo", -nodo.basis.z.normalized() if libre else Vector3.FORWARD)
	if a.patas != null:
		(a.patas as Bipode).avanzar(j.apoyo != Vector3.INF, j.apoyo, delta)
	# La izquierda va por el cargador y vuelve
	var ida := smoothstep(0.15, 0.6, mete)
	_brazos.visible = nodo.visible
	_brazos.agarrar(nodo.transform, agarre, corta, 0.0 if a.lente else apunta, Transform3D(Basis.from_euler(Vector3(-0.35, 0, 0.2) * ida), Vector3(-0.03, -0.20, 0.10) * ida + Vector3(-0.08, -0.24, 0.12) * hace_sena))
	_brazos.listo(hace_sena < 0.55)
