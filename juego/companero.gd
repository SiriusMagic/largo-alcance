class_name Companero
extends Caminante
## Uno de tu escuadra: te sigue en su puesto, copia tu postura y se defiende si los descubren.
## Si lo hieren queda en el suelo hasta que el médico, o tú, lo atienda.

enum Estado { SIGUE, ATIENDE, HERIDO }

const OJOS: Array[float] = [1.55, 1.02, 0.36]
const ALCANCE := 260.0              ## del fusil
const TARDA_EN_CURAR := 4.0

var rol := &"observador"
var escuadra: Escuadra
var jugador: Jugador
var estado := Estado.SIGUE
var vida := 100.0
var placas: Array[float] = [100.0, 100.0]     ## lo que le queda a la de delante y a la de atrás
var postura := 0
var blanco: Guardia                 ## a quién le está tirando
var paciente: Companero             ## solo el médico; nada = eres tú
var figura := Operador.new()
var cosas := {}                     ## lo que lleva para compartir: qué -> cuánto
var con_panel := false              ## el de la radio, si le diste el tuyo
var _andando := false
var _en_camino := 0.0               ## cuánto lleva yendo a donde lo mandaste
var _curando := 0.0
var _gatillo := 0.0
var _busca := 0.0                   ## turno para buscar blanco
var _sombra := MeshInstance3D.new()
var manta: Tendido                  ## su manta térmica: en la nieve la extiende cuando se acuesta
var _acostado := 0.0


func _ready() -> void:
	_azar.seed = hash(rol)
	cosas = (Escuadra.LLEVA[rol] as Dictionary).duplicate()
	_lado = 1.0 if _azar.randf() < 0.5 else -1.0
	figura.traje = Escuadra.traje_de(rol, escuadra.de_noche, mundo.nevado)
	add_child(figura)
	figura.solo_apoyo = true
	figura.empunar(&"larga")
	_sombra.mesh = Mundo.malla_sombra()
	_sombra.material_override = Mundo.material_sombra()
	_sombra.top_level = true
	add_child(_sombra)


## Con la orden de francotirar todos sacan su rifle de precisión; después vuelven al fusil.
func armar(precision: bool) -> void:
	var t := Escuadra.traje_de(rol, escuadra.de_noche, mundo.nevado)
	if precision:
		t[&"larga"] = &"rifle_308"
	figura.rehacer(t)
	figura.solo_apoyo = true
	figura.arma = &""
	figura.empunar(&"larga")
	blanco = null
	_gatillo = _azar.randf_range(0.8, 2.4)


func alcance() -> float:
	if escuadra.sena == &"orden_francotirar":
		return minf(Escuadra.PRECISION, 340.0 if mundo.selva != null else escuadra.alcance_de_vista())
	return ALCANCE if rol != &"francotirador" else 420.0


func ojos() -> Vector3:
	return global_position + Vector3(0, OJOS[postura], 0)


func en_forma() -> bool:
	return estado != Estado.HERIDO


func hay_linea(punto: Vector3) -> bool:
	return not Nube.tapa(ojos(), punto) and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ojos(), punto, 1)).is_empty()


## Aparece en un sitio, sin caminar hasta ahí.
func poner(donde: Vector3) -> void:
	global_position = Vector3(donde.x, mundo.altura(donde.x, donde.z), donde.z)
	_rodeo = 0.0


## En la nieve, si se queda acostado saca su manta y se echa encima; al levantarse la recoge.
func _usar_manta(delta: float) -> void:
	_acostado = _acostado + delta if postura == 2 and not _andando and estado != Estado.HERIDO else 0.0
	if _acostado > 1.2:
		if manta == null:
			manta = Tendido.new([Objeto.nuevo(&"manta_termica")] as Array[Objeto])
			manta.top_level = true
			add_child(manta)
		if manta.abierto <= 0.0:
			var p := global_position + global_basis.z * Tendido.LARGO * 0.40
			p.y = mundo.altura(p.x, p.z)
			var punta := p - global_basis.z * Tendido.LARGO
			punta.y = mundo.altura(punta.x, punta.z)
			var fondo := (p - punta).normalized()
			var arriba := fondo.cross(global_basis.x).normalized()
			manta.global_transform = Transform3D(Basis(arriba.cross(fondo).normalized(), arriba, fondo), p + arriba * 0.03)
		manta.visible = true
		manta.abierto = minf(1.0, manta.abierto + delta / 1.6)
	elif manta != null and manta.visible and _acostado <= 0.0:
		manta.abierto = maxf(0.0, manta.abierto - delta / 0.8)
		manta.visible = manta.abierto > 0.0


func avanzar(delta: float) -> void:
	if mundo.nevado:
		_usar_manta(delta)
	match estado:
		Estado.HERIDO:
			postura = 2
			_quieto(delta, rotation.y)
		Estado.ATIENDE:
			_atender(delta)
		_:
			_seguir(delta)


## Va a su puesto. Se detiene al llegar y no corrige por cada paso que das.
func _seguir(delta: float) -> void:
	_busca -= delta
	if _busca <= 0.0:
		_busca = 0.4
		blanco = escuadra.a_quien_tira(self)
	if blanco != null:
		_pelear(delta)
		return
	var mandado := escuadra.metas.has(rol)
	var puesto: Vector3 = escuadra.metas[rol] if mandado else escuadra.puesto_de(rol)
	var falta := Vector2(puesto.x - position.x, puesto.z - position.z).length()
	if not mandado and global_position.distance_to(jugador.global_position) > Escuadra.SE_PIERDE:
		poner(puesto)
		falta = 0.0
	if falta > (2.0 if not _andando else 0.8):
		_andando = true
		if mandado:
			_marchar(puesto, falta, delta)
			return
		# Lejos corre de pie; cerca copia tu postura
		var callado := escuadra.sena == &"orden_sigilo"
		postura = 1 if callado else (0 if falta > 14.0 else mini(jugador.postura, 1))
		# Va a tu paso y un poco más, para no quedarse atrás
		var tuyo := Vector2(jugador.velocity.x, jugador.velocity.z).length()
		_ir(puesto, clampf(tuyo * 0.9 + falta * 0.8, 1.5, [13.5, 4.2][postura]), delta, 0.7)
		return
	_andando = false
	if mandado:
		_en_camino = 0.0
		postura = _postura_mandada()
		_quieto(delta, escuadra.cara + (Escuadra.MIRA_HACIA[rol] as float) * 0.35)
		return
	postura = maxi(jugador.postura, 1) if escuadra.sena == &"orden_sigilo" else int(jugador.postura)
	_quieto(delta, jugador.guinada + (Escuadra.MIRA_HACIA[rol] as float))


## Va a donde lo mandó la seña. Si algo no lo deja llegar, se queda en el mejor sitio que alcanzó.
func _marchar(puesto: Vector3, falta: float, delta: float) -> void:
	_en_camino += delta
	if _en_camino > 40.0:
		escuadra.metas[rol] = global_position
		escuadra.tapados.erase(rol)
	postura = 0
	_ir(puesto, clampf(falta * 1.6, 2.0, 6.2), delta, 0.7)


func _postura_mandada() -> int:
	match escuadra.sena:
		&"orden_emboscada", &"orden_francotirar":
			return 2
		&"orden_cubrirse":
			return 1 if escuadra.tapados.has(rol) else 2
	return maxi(int(jugador.postura), 1)


func va_en_camino() -> bool:
	return _andando and escuadra.metas.has(rol)


func nueva_meta() -> void:
	_en_camino = 0.0
	_andando = false


func _pelear(delta: float) -> void:
	postura = _postura_mandada() if escuadra.metas.has(rol) else maxi(1, jugador.postura)
	_andando = false
	_quieto(delta, _rumbo(blanco.global_position))
	_gatillo -= delta
	if _gatillo <= 0.0:
		_gatillo = _azar.randf_range(1.5, 2.8) * (1.5 if rol == &"francotirador" else 1.0) if escuadra.sena != &"orden_francotirar" else _azar.randf_range(3.6, 6.0)
		escuadra.tira(self, blanco)


func _atender(delta: float) -> void:
	var donde := jugador.global_position if paciente == null else paciente.global_position
	if Vector2(donde.x - position.x, donde.z - position.z).length() > 1.7:
		postura = 0
		_curando = 0.0
		_ir(donde, 6.5, delta, 1.6)
		return
	postura = 1
	_quieto(delta, _rumbo(donde))
	_curando += delta
	if _curando >= TARDA_EN_CURAR:
		_curando = 0.0
		estado = Estado.SIGUE
		escuadra.curo(paciente)


## Un tiro que le toca. Verdadero si lo dejó en el suelo.
func herir(dano: float) -> bool:
	if not en_forma():
		return false
	# Mientras la placa aguante, para tres cuartas partes del golpe
	var k := 0 if placas[0] > 0.0 else 1
	if placas[k] > 0.0:
		placas[k] = maxf(0.0, placas[k] - dano * 2.6)
		dano *= 0.25
		if placas[k] <= 0.0:
			escuadra.sin_placa(self)
	vida = maxf(0.0, vida - dano)
	if vida > 0.0:
		return false
	estado = Estado.HERIDO
	blanco = null
	return true


func levantar() -> void:
	vida = 70.0
	estado = Estado.SIGUE


func _mostrar(rapidez: float, delta: float) -> void:
	moviendose = rapidez > 0.3
	figura.alzada = blanco != null
	if blanco != null:
		var d := blanco.centro() - ojos()
		figura.apunte = atan2(d.y, Vector2(d.x, d.z).length())
	figura.animar(rapidez, delta, postura)
	var echado := clampf((1.02 - OJOS[postura]) / 0.66, 0.0, 1.0)
	_sombra.visible = visible
	_sombra.global_transform = mundo.plano_sombra(global_position, 0.34 + 0.4 * echado, OJOS[postura] * 1.1)
