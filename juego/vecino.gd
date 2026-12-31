class_name Vecino
extends Guardia
## Alguien del lugar en las misiones de identificar: el buscado, los que se le parecen o quien solo vive ahí. No lleva fusil ni te busca.
## Sigue su rutina: sale de una casa, se queda un rato a la vista y entra en otra. Si hay alarma, corre.

enum Hace { ADENTRO, SALE, CAMINA, ESPERA, ENTRA, CORRE, SUBIDO, SE_FUE }

signal cambio(quien: Vecino)             ## salió, entró, corrió o se fue
signal le_dieron(quien: Vecino)

const HONDO := 0.55                      ## metros pasando el umbral donde deja de verse
const AFUERA := 1.7                      ## metros delante de la puerta
const PASO := 1.25
const CORRE_A := 5.0

var papel := &"civil"                    ## buscado, parecido o civil
var ficha := {}                          ## su aspecto y lo que se dice de él
var hace := Hace.ESPERA
var puertas: Array[Dictionary] = []      ## las casas por las que anda
var plazas: Array[Vector2] = []          ## dónde se queda parado a la vista
var a_la_vista := Vector2(15.0, 20.0)    ## segundos entre que sale y vuelve a entrar
var escondido_por := Vector2(15.0, 20.0) ## y los que pasa adentro
var casa := -1                           ## en cuál está o a cuál va
var huye_por: Array[Vector2] = []        ## hacia dónde corre si hay alarma
var espera_al_final := false             ## al llegar no desaparece: lo recogen
var visto_desde := 0.0                   ## segundos que lleva a la vista en esta salida
var mirado := 0.0                        ## segundos que le has sostenido la mira
var juzgado := false                     ## el observador ya dijo si es o no
var acompana: Vecino                     ## anda con otro
var _de_cerca: FiguraVecino
var _va := Vector2.ZERO
var _queda := 0.0
var _tope := 0.0
var _rodando := 0.0


func _ready() -> void:
	super()
	_lejos.mesh = FiguraVecino.lejana(ficha.aspecto)


## Su figura con huesos se arma antes de empezar, para que no trabe al apuntarle.
func armar() -> void:
	if _de_cerca == null:
		_de_cerca = FiguraVecino.new(ficha.aspecto)
		_pose.add_child(_de_cerca)
		_de_cerca.aligerar()
		_de_cerca.visible = false


func detallar(alto: float, se_ve: bool) -> void:
	var cerca := se_ve and alto > (24.0 if _de_cerca != null and _de_cerca.visible else 28.0)
	if cerca:
		armar()
	if _de_cerca != null:
		_de_cerca.visible = cerca
	_lejos.visible = alto > 1.2 and not cerca


func _mostrar(rapidez: float, delta: float) -> void:
	moviendose = rapidez > 0.3
	if _de_cerca != null and _de_cerca.visible:
		_de_cerca.animar(rapidez, delta, _postura)
	else:
		_vaiven += rapidez * delta * 1.45
		_lejos.rotation = Vector3(-0.05 * rapidez, 0, sin(_vaiven) * 0.035)
	_forma.position.y = _capsula.height * 0.5


func adentro() -> bool:
	return hace == Hace.ADENTRO


## Se lo puede ver y le puede dar una bala.
func afuera() -> bool:
	return en_pie and visible and not hace in [Hace.ADENTRO, Hace.SE_FUE]


## Está en una casa desde el principio, y sale en `en` segundos.
func empezar_adentro(cual: int, en: float) -> void:
	casa = cual
	_poner_en(_umbral(cual))
	_esconder()
	_queda = en


func empezar_afuera(p: Vector2) -> void:
	_poner_en(p)
	hace = Hace.ESPERA
	_queda = _azar.randf_range(3.0, 9.0)
	_tope = _azar.randf_range(a_la_vista.x, a_la_vista.y)


func _poner_en(p: Vector2) -> void:
	position = Vector3(p.x, mundo.altura(p.x, p.y), p.y)


func _umbral(cual: int) -> Vector2:
	var k := puertas[cual]
	return (k.p as Vector2) - (k.sale as Vector2) * HONDO


func _delante(cual: int) -> Vector2:
	var k := puertas[cual]
	return (k.p as Vector2) + (k.sale as Vector2) * AFUERA


func _esconder() -> void:
	hace = Hace.ADENTRO
	visible = false
	_cuerpo.collision_layer = 0
	mirado = 0.0


func _asomar() -> void:
	hace = Hace.SALE
	visible = true
	_cuerpo.collision_layer = CAPA
	visto_desde = 0.0
	_tope = _azar.randf_range(a_la_vista.x, a_la_vista.y)
	var k := puertas[casa]
	rotation.y = atan2(-(k.sale as Vector2).x, -(k.sale as Vector2).y)
	cambio.emit(self)


## Recto, sin esquivar: para cruzar una puerta.
func _recto(p: Vector2, rapidez: float, delta: float) -> bool:
	var falta := p - Vector2(position.x, position.z)
	var paso := rapidez * delta
	if falta.length() <= paso:
		_poner_en(p)
		return true
	rotation.y = lerp_angle(rotation.y, atan2(-falta.x, -falta.y), 1.0 - exp(-9.0 * delta))
	_poner_en(Vector2(position.x, position.z) + falta.normalized() * paso)
	_mostrar(rapidez, delta)
	return false


func avanzar(delta: float, _oido := 0.0, _tapa := 0.0) -> void:
	if not en_pie or hace in [Hace.SE_FUE, Hace.SUBIDO]:
		return
	if afuera():
		visto_desde += delta
	match hace:
		Hace.ADENTRO:
			_queda -= delta
			if _queda <= 0.0:
				_asomar()
		Hace.SALE:
			if _recto(_delante(casa), PASO, delta):
				_ir_a_una_plaza()
		Hace.CAMINA:
			_queda -= delta
			if acompana != null and acompana.afuera():
				_va = Vector2(acompana.position.x, acompana.position.z) + Vector2(acompana.global_basis.x.x, acompana.global_basis.x.z) * 1.6
			if _ir(Vector3(_va.x, 0, _va.y), PASO, delta, 0.9) or _queda <= 0.0:
				hace = Hace.ESPERA
				_queda = _azar.randf_range(4.5, 7.5)
				if papel != &"civil":
					_queda = maxf(_queda, _tope - visto_desde - 5.0)      # con lo que tarda en volver, completa su tiempo afuera
		Hace.ESPERA:
			_queda -= delta
			_quieto(delta, _mira_a(delta))
			if _queda <= 0.0:
				if puertas.is_empty() or (visto_desde < _tope and not plazas.is_empty() and papel == &"civil"):
					_ir_a_una_plaza()
				elif not puertas.is_empty():
					_ir_a_una_casa()
				else:
					_queda = 6.0
		Hace.ENTRA:
			if _rodando > 0.0:
				_rodando -= delta
				if _ir(_a3(_delante(casa)), PASO if not en_panico else CORRE_A, delta, 1.1):
					_rodando = 0.0
				elif _rodando <= 0.0:
					_poner_en(_delante(casa))      # algo no lo dejó llegar
			elif _recto(_umbral(casa), PASO if not en_panico else 3.5, delta):
				_esconder()
				_queda = INF if en_panico and papel != &"parecido" else _azar.randf_range(escondido_por.x, escondido_por.y)
				cambio.emit(self)
		Hace.CORRE:
			_rodando -= delta
			if huye_por.is_empty() and espera_al_final:
				_quieto(delta, rotation.y)
			elif huye_por.is_empty():
				hace = Hace.SE_FUE
				visible = false
				_cuerpo.collision_layer = 0
				cambio.emit(self)
			elif _ir(_a3(huye_por[0]), CORRE_A, delta, 2.2) or _rodando <= 0.0:
				huye_por.remove_at(0)
				_rodando = 30.0


static func _a3(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)


## Parado mira despacio a los lados; si anda con otro, le habla de frente.
func _mira_a(_delta: float) -> float:
	if acompana != null and acompana.afuera() and acompana.global_position.distance_to(global_position) < 6.0:
		return _rumbo(acompana.global_position)
	return rotation.y + sin(visto_desde * 0.7 + variante) * 0.02


func _ir_a_una_plaza() -> void:
	var plazas := self.plazas
	if papel != &"civil" and casa >= 0:
		plazas = puertas[casa].plazas          # estos no se alejan de la puerta
	if plazas.is_empty():
		hace = Hace.ESPERA
		_queda = 6.0
		return
	hace = Hace.CAMINA
	_va = plazas[_azar.randi() % plazas.size()] + Vector2(_azar.randf_range(-1.2, 1.2), _azar.randf_range(-1.2, 1.2))
	_queda = 14.0                       # lo que camina como mucho antes de quedarse


## A la puerta más cercana, o a otra, para que no siempre entre donde salió.
func _ir_a_una_casa() -> void:
	var aqui := Vector2(position.x, position.z)
	var orden := range(puertas.size())
	orden.sort_custom(func(a: int, b: int) -> bool: return aqui.distance_squared_to(puertas[a].p) < aqui.distance_squared_to(puertas[b].p))
	casa = orden[0] if en_panico or orden.size() == 1 or _azar.randf() < 0.6 else orden[1]
	hace = Hace.ENTRA
	_rodando = 60.0 if not en_panico else 25.0


## Hay alarma. El que tiene por dónde irse corre; los demás se meten en la casa más cercana.
func alarmar() -> void:
	if not en_pie or en_panico or hace == Hace.SE_FUE:
		return
	en_panico = true
	if hace == Hace.ADENTRO:
		if huye_por.is_empty():
			_queda = INF
			return
		_asomar()
	if huye_por.is_empty():
		if puertas.is_empty():
			huye_por = [Vector2(position.x, position.z) + Vector2.from_angle(_azar.randf() * TAU) * 160.0]
		elif hace != Hace.ENTRA:
			_ir_a_una_casa()
			return
		else:
			return
	hace = Hace.CORRE
	_rodando = 30.0
	cambio.emit(self)


## Sube a la camioneta: va en la cabina y no se le ve.
func subir() -> void:
	hace = Hace.SUBIDO
	visible = false
	_cuerpo.collision_layer = 0
	cambio.emit(self)


## La camioneta se detuvo: sigue a pie.
func bajar_a_pie(p: Vector2, por: Array[Vector2]) -> void:
	_poner_en(p)
	visible = true
	_cuerpo.collision_layer = CAPA
	huye_por = por
	espera_al_final = false
	hace = Hace.CORRE
	_rodando = 30.0
	cambio.emit(self)


# --- Lo que hace un guardia y él no --------------------------------------------------------------

func oir_tiro(_origen: Vector3, _error: float, _cuanto: float, _tope_e := 45.0) -> void:
	pass


func asustar(_cuanto: float, _desde: Vector3, _segundos: float) -> void:
	pass


func alertar(_donde: Vector3, _avisar: bool) -> void:
	pass


func acudir(_donde: Vector3) -> void:
	pass


func recibir_bala(zona: StringName, dano: float, de_precision := false, perforante := false) -> Dictionary:
	var r := super(zona, dano, de_precision, perforante)
	le_dieron.emit(self)
	return r


func huir(_de: Vector3, _segundos: float) -> void:
	pass


func cubrirse(_desde: Vector3, _segundos: float) -> void:
	pass
