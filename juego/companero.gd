class_name Companero
extends Caminante
## Uno de tu escuadra: te sigue en su puesto, copia tu postura y se defiende si los descubren. Si le tiran, busca solo algo que lo tape, se asoma a
## tirar y se vuelve a esconder; ahí también se venda y cambia la placa rota por una de repuesto.
## Si cae, dice que le dieron y queda en el suelo un rato: el médico, otro compañero o tú pueden salvarlo. Si nadie llega, se pierde esa misión.

enum Estado { SIGUE, ATIENDE, HERIDO, CARGA }
enum Tarea { NADA, CURA, PLACA }

const OJOS: Array[float] = [1.55, 1.02, 0.36]
const ALCANCE := 260.0              ## del fusil
const TARDA_EN_CURAR := 4.0
const TARDA := {Tarea.CURA: 4.0, Tarea.PLACA: 3.4}     ## lo que tarda en vendarse y en cambiar la placa
const AGUANTA: Array[float] = [60.0, 42.0, 28.0]       ## segundos en el suelo antes de perderlo: menos cada vez que cae
const LLEVA_PLACAS := 2                                 ## de repuesto, al salir
const CAMBIA_EN := 22.0                                 ## con la placa así de gastada ya la cambia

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
var cada := 1                       ## cada cuántos cuadros mueve los huesos
var _salta := 0
var _debe := 0.0
var repuestos := LLEVA_PLACAS       ## placas enteras que le quedan en la mochila
var agonia := 0.0                   ## segundos que le quedan en el suelo
var caidas := 0
var susto := 0.0                    ## hace poco le tiraron: segundos que le dura
var quien_tira: Guardia             ## el último que le tiró
var cubierta := {}                  ## dónde se tapa: p, asoma (paso al lado para tirar), tira (si desde ahí se puede), fija (un puesto), hacia, tipo
var asomado := false
var tarea := Tarea.NADA
var carga: Cajas.Caja               ## la caja del helicóptero que lleva
var puesto := {}                    ## el suyo en el hospital, mientras defiende
var de_escolta := false             ## se va con la gente: no carga ni defiende
var recado := {}                    ## va a una caja por vendas o placas: {p, que}
var _tarea_t := 0.0
var _ciclo := 0.0
var _expuesto := 0.0                ## cuánto lleva peleando sin nada delante
var no_llega := Vector3.INF         ## la última cubierta a la que no pudo llegar
var _otra_vez := 0.0                ## para no buscar cubierta en cada cuadro
var _calma := 0.0
var _desde := 0.0                   ## a cuántos metros le quedaba al elegirla
var _corre := 0.0
var _sin_tirar := 0.0
var _mira_si := 0.0


func _ready() -> void:
	_azar.seed = hash(rol)
	cosas = (Escuadra.LLEVA[rol] as Dictionary).duplicate()
	_lado = 1.0 if _azar.randf() < 0.5 else -1.0
	figura.traje = Escuadra.traje_de(rol, escuadra.de_noche, mundo.nevado)
	add_child(figura)
	figura.solo_apoyo = true
	figura.empunar(&"larga")
	figura.aligerar()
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
	figura.aligerar()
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


## Ya está en su cubierta.
func en_cubierta() -> bool:
	return not cubierta.is_empty() and _llego(cubierta.p, 1.4 + ((cubierta.asoma as Vector3).length() if asomado else 0.0))


func _llego(p: Vector3, metros: float) -> bool:
	return Vector2(p.x - position.x, p.z - position.z).length() < metros and absf(p.y - position.y) < 1.6


## Desde dónde tiraría: tapado, desde donde se asoma.
func _ojos_de_tiro() -> Vector3:
	if not en_cubierta():
		return ojos()
	var p: Vector3 = cubierta.p
	return p + (cubierta.asoma as Vector3) + Vector3(0, OJOS[2] if cubierta.tipo == &"acostado" else OJOS[0], 0)


func hay_linea(punto: Vector3) -> bool:
	var de := _ojos_de_tiro()
	return not Nube.tapa(de, punto) and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, punto, 1)).is_empty()


## Aparece en un sitio, sin caminar hasta ahí.
func poner(donde: Vector3) -> void:
	position.y = donde.y
	global_position = Vector3(donde.x, _suelo(donde.x, donde.z), donde.z)
	_rodeo = 0.0
	_camino.clear()
	_a_donde = Vector3.INF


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
	susto = maxf(0.0, susto - delta)
	_otra_vez -= delta
	match estado:
		Estado.HERIDO:
			postura = 2
			_quieto(delta, rotation.y)
			if not escuadra.lo_atienden(self):
				agonia -= delta
				if agonia <= 0.0:
					escuadra.se_pierde(self)
		Estado.ATIENDE:
			_atender(delta)
		Estado.CARGA:
			_llevar(delta)
		_:
			_seguir(delta)


## Va a su puesto. Se detiene al llegar y no corrige por cada paso que das.
func _seguir(delta: float) -> void:
	_busca -= delta
	if _busca <= 0.0:
		_busca = 0.4
		blanco = escuadra.a_quien_tira(self)
	if tarea != Tarea.NADA:
		_hacer(delta)
		return
	if not recado.is_empty():
		_ir_por_repuestos(delta)
		return
	if not puesto.is_empty():
		_cuidar_el_puesto()
	if not cubierta.is_empty():
		if _todavia_sirve(delta):
			_cubrirse(delta)
			return
		soltar_cubierta()
	var en_peligro := blanco != null or susto > 0.0
	_expuesto = _expuesto + delta if en_peligro else 0.0
	if en_peligro and _otra_vez <= 0.0 and _quiere_taparse():
		# Le tiran, o pelea a pecho descubierto: a buscar algo que lo tape
		if escuadra.buscar_cubierta(self):
			_cubrirse(delta)
			return
	if blanco != null:
		_pelear(delta)
		return
	if not en_peligro and not _andando and falta_hacer() != Tarea.NADA:
		empezar(falta_hacer())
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
	postura = _postura_mandada() if escuadra.metas.has(rol) else (2 if susto > 0.0 and _expuesto > 2.0 else maxi(1, jugador.postura))
	_andando = false
	_quieto(delta, _rumbo(blanco.global_position))
	_disparar(delta)


func _disparar(delta: float) -> void:
	_gatillo -= delta
	if _gatillo <= 0.0:
		_gatillo = _azar.randf_range(1.5, 2.8) * (1.5 if rol == &"francotirador" else 1.0) if escuadra.sena != &"orden_francotirar" else _azar.randf_range(3.6, 6.0)
		escuadra.tira(self, blanco)


# --- Taparse ------------------------------------------------------------------------

## Con una seña que pide quedarse quieto o callado, solo se mueve si le dan; lo demás lo decide él.
func _quiere_taparse() -> bool:
	if escuadra.metas.has(rol) and (escuadra.tapados.has(rol) or va_en_camino()):
		return vida < 45.0 and not va_en_camino()
	if escuadra.sena in [&"orden_francotirar", &"orden_emboscada"]:
		return vida < 55.0
	if escuadra.sena == &"orden_sigilo":
		return susto > 0.0
	return susto > 0.0 or vida < 60.0 or _expuesto > 1.4


## En el hospital: malherido entra a curarse, y vuelve a su puesto cuando está bien.
func _cuidar_el_puesto() -> void:
	if cubierta.has("adentro"):
		if vida >= 70.0 and falta_hacer() == Tarea.NADA:
			taparse(puesto)
	elif vida < 58.0 and (cubierta.is_empty() or cubierta.get("afuera", false)) and (cosas[&"venda"] as float) >= 1.0:
		escuadra.decir(rol, "Entro a curarme")
		taparse(escuadra.resguardo(self))
	elif cubierta.is_empty():
		taparse(puesto)


## Se le acabaron las vendas o las placas de repuesto y las necesita: a la caja.
func _pedir_repuestos() -> bool:
	for que: StringName in [&"curas", &"placas"]:
		if (que == &"curas" and vida < 70.0 and (cosas[&"venda"] as float) < 1.0) or (que == &"placas" and minf(placas[0], placas[1]) <= CAMBIA_EN and repuestos <= 0):
			var caja := escuadra.caja_para(que)
			if caja != null:
				recado = {"p": caja.lugar, "que": que, "lleva": 0.0}
				escuadra.decir(rol, "Voy por vendas" if que == &"curas" else "Voy por placas")
				return true
	return false


func taparse(donde: Dictionary) -> void:
	cubierta = donde
	_desde = global_position.distance_to(donde.p)
	asomado = false
	_ciclo = _azar.randf_range(0.2, 0.9)
	_calma = 0.0
	_corre = 0.0
	_sin_tirar = 0.0
	_mira_si = 2.5
	_andando = false


func soltar_cubierta() -> void:
	cubierta = {}
	asomado = false
	_expuesto = 0.0


## Se queda mientras haya peligro y lo siga tapando. Un puesto fijo no se suelta: es su sitio.
func _todavia_sirve(delta: float) -> bool:
	if cubierta.fija:
		return true
	if not escuadra.metas.has(rol) and global_position.distance_to(jugador.global_position) > Escuadra.SE_ALEJA:
		return false
	_calma = 0.0 if blanco != null or susto > 0.0 or falta_hacer() != Tarea.NADA else _calma + delta
	if _calma > 4.5 or _corre > 2.5 + global_position.distance_to(cubierta.p) * 0.45 + _desde * 0.35:
		if _corre > 2.0:
			no_llega = cubierta.p              # se trabó con algo: que pruebe otra
			_otra_vez = 0.0
		else:
			_otra_vez = 3.0
		return false
	if not cubierta.tira and en_cubierta() and vida > 55.0 and falta_hacer() == Tarea.NADA:
		_sin_tirar += delta
		if _sin_tirar > 3.5:
			_otra_vez = 5.0                    # ya respiró: vuelve a la pelea
			return false
	_mira_si -= delta
	if _mira_si <= 0.0 and en_cubierta():
		_mira_si = 2.5
		if blanco != null and escuadra.lo_ven(blanco, (cubierta.p as Vector3) + Vector3(0, 0.80, 0)):
			return false                       # se le corrieron a un lado: ya no lo tapa
		if blanco == null and susto > 0.0 and not escuadra.otro_lado(self):
			cubierta.tira = false
	return true


## Corre a su cubierta; ya ahí, se esconde y se asoma por turnos. Escondido se venda y cambia placas.
func _cubrirse(delta: float) -> void:
	var tipo: StringName = cubierta.tipo
	if not _llego(cubierta.p, 0.55 if not asomado else (cubierta.asoma as Vector3).length() + 0.9):
		_corre += delta
		_andando = true
		asomado = false
		postura = 0
		if _corre > 45.0 and cubierta.fija:
			poner(cubierta.p)
		_ir(cubierta.p, 6.2 if blanco != null or susto > 0.0 or cubierta.fija else 4.5, delta, 0.35)
		return
	_andando = false
	_corre = 0.0
	var toca := falta_hacer()
	if toca != Tarea.NADA and not asomado:
		empezar(toca)
		return
	if susto <= 0.0 and _otra_vez <= 0.0:
		_otra_vez = 4.0
		if _pedir_repuestos():
			return
	if blanco == null and susto <= 0.0:
		# Nadie a la vista: en un puesto vigila; si no, espera agachado
		asomado = cubierta.fija
		postura = 2 if tipo == &"acostado" else (0 if cubierta.fija else 1)
		_volver_a(cubierta.p, delta)
		_quieto(delta, cubierta.hacia + sin(_calma * 0.4 + _gatillo) * 0.35 if cubierta.fija else rotation.y)
		_calma += delta
		return
	_ciclo -= delta
	if _ciclo <= 0.0:
		asomado = not asomado and blanco != null
		_ciclo = _azar.randf_range(1.8, 3.2) if asomado else _azar.randf_range(0.8, 1.6) + (0.9 if susto > 1.0 else 0.0) + (0.8 if vida < 50.0 else 0.0)
		if asomado:
			_gatillo = minf(_gatillo, _azar.randf_range(0.25, 0.6))
	var hacia := _rumbo(blanco.global_position) if blanco != null else (_rumbo(quien_tira.global_position) if is_instance_valid(quien_tira) else rotation.y)
	if asomado and blanco != null:
		postura = 2 if tipo == &"acostado" else 0
		_volver_a((cubierta.p as Vector3) + (cubierta.asoma as Vector3), delta)
		_quieto(delta, hacia)
		_disparar(delta)
	else:
		postura = 2 if tipo == &"acostado" else 1
		_volver_a(cubierta.p, delta)
		_quieto(delta, hacia)


## Un paso corto, sin dejar de mirar al frente.
func _volver_a(p: Vector3, delta: float) -> void:
	var falta := Vector2(p.x - position.x, p.z - position.z)
	if falta.length() < 0.05:
		return
	falta = falta.limit_length(3.4 * delta)
	position.x += falta.x
	position.z += falta.y
	position.y = _suelo(position.x, position.z)


# --- Curarse y cambiar la placa -------------------------------------------------------

func falta_hacer() -> Tarea:
	if vida < 70.0 and (cosas.get(&"venda", 0) as float) >= 1.0:
		return Tarea.CURA
	if minf(placas[0], placas[1]) <= CAMBIA_EN and repuestos > 0:
		return Tarea.PLACA
	return Tarea.NADA


func empezar(cual: Tarea) -> void:
	tarea = cual
	_tarea_t = 0.0
	asomado = false
	figura.tomar(&"venda" if cual == Tarea.CURA else &"placa")
	escuadra.decir(rol, "Me estoy vendando. Cúbreme" if cual == Tarea.CURA else "Cambio la placa")


func _hacer(delta: float) -> void:
	postura = 1
	_tarea_t += delta
	_quieto(delta, rotation.y)
	if _tarea_t < (TARDA[tarea] as float):
		return
	if tarea == Tarea.CURA:
		cosas[&"venda"] -= 1
		vida = minf(100.0, vida + 45.0)
	else:
		placas[0 if placas[0] <= placas[1] else 1] = 100.0
		repuestos -= 1
	tarea = Tarea.NADA
	_ciclo = _azar.randf_range(0.2, 0.7)


## Se quedó sin vendas o sin placas de repuesto: va a la caja, si la hay.
func _ir_por_repuestos(delta: float) -> void:
	postura = 0
	_andando = true
	recado.lleva += delta
	if recado.lleva > 60.0 or _ir(recado.p, 5.0, delta, 1.5):
		escuadra.saca_de_la_caja(self, recado.que)
		recado = {}


# --- Cargar una caja -------------------------------------------------------------------

func _llevar(delta: float) -> void:
	if carga == null or carga.lleva != self:
		estado = Estado.SIGUE
		carga = null
		return
	postura = 0
	if carga.en != Cajas.En.BRAZOS:
		if _ir(carga.lugar, 5.4, delta, 1.2):
			carga.levantar()
			figura.tomar(&"caja")
		return
	if _ir(carga.destino, 3.1, delta, 1.35):
		carga.dejar()
		carga = null
		estado = Estado.SIGUE


## Le pasó algo con la caja en brazos: queda donde estaba.
func soltar_carga() -> void:
	if carga != null:
		carga.caer(position)
		carga = null


func _atender(delta: float) -> void:
	var donde := jugador.global_position if paciente == null else paciente.global_position
	if paciente != null and paciente.en_forma():
		estado = Estado.SIGUE
		return
	if Vector2(donde.x - position.x, donde.z - position.z).length() > 1.7 or absf(donde.y - position.y) > 1.6:
		postura = 0
		_curando = 0.0
		_ir(donde, 6.5, delta, 1.6)
		return
	postura = 1
	_quieto(delta, _rumbo(donde))
	_curando += delta
	if _curando >= TARDA_EN_CURAR * (1.0 if escuadra.es_medico(rol) else 1.6):
		_curando = 0.0
		estado = Estado.SIGUE
		escuadra.curo(paciente, self)


## Un tiro que le toca. Verdadero si lo dejó en el suelo.
func herir(dano: float, sin_placa := false) -> bool:
	if not en_forma():
		return false
	# Mientras la placa aguante, para tres cuartas partes del golpe
	var k := 0 if placas[0] > 0.0 else 1
	if sin_placa:
		dano *= 2.6
	elif placas[k] > 0.0:
		placas[k] = maxf(0.0, placas[k] - dano * 2.6)
		dano *= 0.25
		if placas[k] <= 0.0:
			escuadra.sin_placa(self)
	vida = maxf(0.0, vida - dano)
	if vida > 0.0:
		return false
	soltar_carga()
	estado = Estado.HERIDO
	agonia = AGUANTA[mini(caidas, AGUANTA.size() - 1)]
	caidas += 1
	blanco = null
	tarea = Tarea.NADA
	recado = {}
	asomado = false
	return true


func levantar() -> void:
	vida = 70.0
	estado = Estado.SIGUE
	susto = 0.0


const ABANICO: Array[float] = [0.0, 0.35, 0.7, 1.05, 1.4, 1.75, 2.2, 2.7]
var _desvio := 0.0
var _mismo_lado := 0.0

## Camina sin raspar los muros: prueba rumbos cada vez más abiertos y toma el primero por el que cabe, siempre por el mismo lado para no ir y volver.
func _ir(p: Vector3, rapidez: float, delta: float, cerca := 1.5) -> bool:
	if mundo.hospital != null and mundo.hospital.en_zona(position):
		return super(p, rapidez, delta, cerca)
	var falta := Vector2(p.x - position.x, p.z - position.z)
	if falta.length() < cerca:
		_mostrar(0.0, delta)
		return true
	_mismo_lado -= delta
	_paso -= delta
	if _paso <= 0.0:
		_paso = 0.15
		_desvio = _abrirse(Vector3(falta.x, 0, falta.y).normalized(), falta.length())
	var rumbo := _rumbo(p) + _desvio
	rotation.y = lerp_angle(rotation.y, rumbo, 1.0 - exp(-10.0 * delta))
	var paso := minf(rapidez * delta, falta.length())
	position.x -= sin(rumbo) * paso
	position.z -= cos(rumbo) * paso
	position.y = _suelo(position.x, position.z)
	_mostrar(rapidez, delta)
	return false


func _abrirse(hacia: Vector3, lejos: float) -> float:
	var lados: Array = [_lado] if _mismo_lado > 0.0 else [_lado, -_lado]
	for a in ABANICO:
		for s: float in lados:
			if _pasa(hacia.rotated(Vector3.UP, a * s), minf(2.4, lejos)):
				if a > 0.0:
					if _mismo_lado <= 0.0 or s != _lado:
						_mismo_lado = 2.2
					_lado = s
				return a * s
	_mismo_lado = 0.0
	return _azar.randf_range(-PI, PI)          # encerrado: a cualquier lado


## Que quepa el cuerpo, no solo una línea.
func _pasa(hacia: Vector3, lejos: float) -> bool:
	if not _libre(hacia, lejos):
		return false
	var espacio := get_world_3d().direct_space_state
	for d: float in [0.45, 1.1]:
		if d > lejos + 0.3:
			break
		var q := position + hacia * d
		q.y = _suelo(q.x, q.z) + 0.22
		if not Escuadra._cabe_uno(espacio, q):
			return false
	return true


func _mostrar(rapidez: float, delta: float) -> void:
	moviendose = rapidez > 0.3
	figura.usando = move_toward(figura.usando, 1.0 if tarea != Tarea.NADA or (carga != null and carga.en == Cajas.En.BRAZOS) else 0.0, delta * 5.0)
	figura.alzada = blanco != null and (cubierta.is_empty() or asomado)
	if blanco != null:
		var d := blanco.centro() - ojos()
		figura.apunte = atan2(d.y, Vector2(d.x, d.z).length())
	# El que no se ve, o está lejos, mueve los huesos una vez de cada tantas
	_debe += delta
	_salta += 1
	if _salta < cada:
		return
	_salta = 0
	figura.animar(rapidez, _debe, postura)
	_debe = 0.0
	var echado := clampf((1.02 - OJOS[postura]) / 0.66, 0.0, 1.0)
	_sombra.visible = visible
	_sombra.global_transform = mundo.plano_sombra(global_position, 0.34 + 0.4 * echado, OJOS[postura] * 1.1)
