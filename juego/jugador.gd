class_name Jugador
extends CharacterBody3D
## El operador: camina en primera o en tercera persona con la misma cámara, y mira por el rifle o el telémetro.

## Metros por segundo sin nada encima. Con el equipo de siempre (dos tercios del límite) quedan un 15 % más abajo:
## arrastrarse 0,6, agachado 1,45, caminar 1,3, trote 2,7 y correr 4,6.
const PASO_LENTO := 1.55       ## media palanca: caminar, casi sin ruido
const PASO := 3.2              ## palanca a fondo: trote
const CORRE_DESDE := 3.5       ## de aquí para arriba es correr: se te ve más y el arma va abajo
const LIMITE := 1960.0
enum Vista { VALLE, MIRA, TELEMETRO }
enum Postura { DE_PIE, AGACHADO, ACOSTADO }
const OJOS: Array[float] = [1.62, 1.10, 0.42]        ## altura de los ojos en cada postura
const TOPE: Array[float] = [5.4, 1.9, 0.7]           ## metros por segundo en cada postura; de pie, corriendo
const ASOMO := 0.45                                  ## metros que se corre la cabeza al inclinarse
const AUMENTOS_TELEMETRO: Array[float] = [4.0, 8.0, 16.0]
const CAMPO_BASE := 40.0       ## grados de campo vertical a 1 aumento
const CAMPO_ENCARADO := 46.0   ## a simple vista con el arma en la cara: también lo que se ve alrededor de la mira
const SALTO := 4.6             ## metros por segundo al despegar
const PESO_SALTO := 13.0       ## gravedad mientras dura el salto

var suelo: Callable            ## altura del terreno en (x, z); la pone Principal
var guinada := 0.0             ## hacia dónde mira, en radianes
var cabeceo := -0.08
var vista := Vista.VALLE
var postura := Postura.DE_PIE
var aumento := 0
var aumentos_mira: Array[float] = Armeria.aumentos(&"mira_525")      ## los de la mira que lleva el rifle; los pone Principal
var campo_encarado := CAMPO_ENCARADO     ## al apuntar con un arma sin mira de aumento: cada una acerca lo suyo
var aguante := 1.0             ## cansado, con sed o con hambre se corre menos
var desvio := 0.0              ## cuánto baja el centro de la mira en la pantalla, en fracción del alto
var golpe_retroceso := 0.0     ## radianes que sube la vista tras disparar

var lente := true              ## si el arma en las manos se apunta por la mira
var arma := &"rifle"           ## con la pistola o el fusil de apoyo se dispara desde el valle
var apuntando := false
var disparando := false        ## con el dedo en FUEGO
var encarado := 0.0            ## segundos que el cuerpo sigue a la mirada después de disparar
var _apunta := 0.0

var _figura := Operador.new()
var _afuera := &""              ## el gesto que se ve en tercera persona
var _camara := Camera3D.new()
var _camara_mira := Camera3D.new()
var ladeo := 0.0               ## -1 izquierda, 1 derecha
var _ladeo := 0.0
var mirada := Vector2.ZERO     ## vista libre: cuánto giró la cabeza aparte del cuerpo
var mirando_libre := false
var _paso_acumulado := 0.0
var _sombra := MeshInstance3D.new()
var _ojos := OJOS[0]
var mundo: Mundo
var nado: Nado                ## el agua honda; la pone Principal
var en_duda := false          ## disparaste desde el agua y todavía no saben que fuiste tú
var entre_matas := false      ## agachado o acostado entre arbustos o pasto alto
var delata := 1.0                 ## una bengala encima o el reflejo del panel: te ven desde más lejos
var pegado := 0.0              ## acostado en pasto o barro: cuánto menos lejos te ven, de 0 a 0,65
var tope_oculto := INF        ## metros a los que como mucho te descubren mientras estás tapado en el suelo
var alza := 0.0               ## cuánto suben los ojos con el bípode apoyado en una repisa
var apoyo := Vector3.INF       ## dónde tocan las patas del bípode, en el mundo; INF si va recogido
var _tronera: Ruina.Tronera   ## el boquete tras el que estás, y cuánto te esconde de los de afuera
var _bono := 0.0
var luz := 1.0                 ## cuánta te da encima: 0 a oscuras, 1 a pleno día. A oscuras fallan más
var se_nota := 1.0             ## multiplica los metros a los que te ven: ropa, reflejos y noche

var agarre := 1.0              ## de las botas en la nieve: con poco, frenas tarde y vas más lento
var agarre_hielo := 1.0        ## y en el lago helado
var estorbo := 1.0             ## las raquetas y los crampones frenan fuera de la nieve

signal piso
signal cayo(rapidez: float)
signal aterrizo                ## al terminar un salto

var encara_a := 1.0           ## con el cañón largo se tarda más en apuntar; con el corto, menos
var a_bordo: Camioneta        ## la camioneta que manejas
var volando: Salto              ## en el aire, con el paracaídas o el traje ardilla: él te mueve
var en_la_tableta := false     ## las dos manos sostienen la tableta
var manos_ocupadas := false   ## con el visor de mano
var corporal: Corporal         ## la cámara corporal, si está puesta; la pone Principal
var otra_camara: Camera3D      ## mientras miras por la cámara del dron
var en_mano := EnMano.new()    ## el arma y las manos que se ven en primera persona
var saltando := false
var _salta := false            ## lo pidió, y sale en el próximo paso de física
var _hundido := 0.0            ## la cámara baja un poco al aterrizar
var _paso_fase := 0.0          ## vaivén de los pasos
var _andar := 0.0


func _ready() -> void:
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.75
	forma.shape = capsula
	forma.position.y = 0.88
	add_child(forma)
	collision_layer = 2
	collision_mask = 1 | Sacos.CAPA_RAMPA      # y las rampas de los escalones de sacos, que solo existen para ti
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 1.0
	add_child(_figura)
	# Sombra pintada, igual que las del paisaje
	_sombra.mesh = Mundo.malla_sombra()
	_sombra.material_override = Mundo.material_sombra()
	_sombra.top_level = true
	add_child(_sombra)
	for c: Camera3D in [_camara, _camara_mira]:
		c.top_level = true
		c.far = 6000.0
		add_child(c)
	_camara.near = 0.25
	_camara.fov = 58.0
	_camara_mira.near = 6.0
	_camara_mira.projection = Camera3D.PROJECTION_FRUSTUM
	_camara_mira.cull_mask = 0xFFFFF & ~VistaMira.CAPA_ARMA      # el cañón propio no sale por el vidrio
	_camara.make_current()
	_camara.add_child(en_mano)


func vestir(traje: Dictionary) -> void:
	_figura.rehacer(traje)
	en_mano.rehacer(traje)


var a_la_fuerza := false       ## mientras neutralizas a alguien se ve desde tus ojos, elijas la cámara que elijas

func en_primera() -> bool:
	return Ajustes.primera or a_la_fuerza


## Sale del suelo. Acostado o agachado primero se incorpora.
func saltar() -> bool:
	if volando != null or saltando or not is_on_floor() or en_el_agua():
		return false
	if postura == Postura.ACOSTADO:
		postura = Postura.AGACHADO
		return false
	postura = Postura.DE_PIE
	apuntando = false
	_salta = true
	return true


## El panel solar en la tapa de la mochila.
func mostrar_panel(si: bool) -> void:
	_figura.mostrar_panel(si)


func empunar(cual: StringName) -> void:
	arma = cual
	apuntando = false
	_figura.empunar(cual)
	en_mano.empunar(cual)


func de_apoyo() -> bool:
	return not lente


## De dónde sale el fogonazo del arma de apoyo.
func boca() -> Vector3:
	return global_position + Vector3(0, _ojos - 0.10, 0) + Basis(Vector3.UP, guinada) * Vector3(_ladeo * ASOMO + 0.06, 0, -0.78)


func ojos() -> Vector3:
	return global_position + Vector3(0, _ojos - absf(_ladeo) * 0.05, 0) + Basis(Vector3.UP, guinada) * Vector3(_ladeo * ASOMO, 0, 0)


## Pendiente en el sentido en que avanza: positiva si sube.
func subida() -> float:
	var plana := Vector3(velocity.x, 0, velocity.z)
	if plana.length() < 0.3 or not is_on_floor():
		return 0.0
	var n := get_floor_normal()
	return clampf(-n.dot(plana.normalized()) / maxf(n.y, 0.3), -1.0, 1.0)


## Metros entre un pie y el otro a esa rapidez: paso corto al caminar, zancada larga al correr.
static func zancada(rapidez: float) -> float:
	return 0.45 + 0.235 * rapidez


func poner_cobijo(t: Ruina.Tronera, bono: float) -> void:
	_tronera = t
	_bono = bono


## Lo que queda de la distancia a la que te ve quien está en `p`, si te esconde la sombra de una ruina. Solo vale para los de afuera.
func tras_el_muro(p: Vector3) -> float:
	return 1.0 - _bono if _tronera != null and _tronera.donde(p).x < -2.0 else 1.0


func en_el_agua() -> bool:
	return nado != null and nado.en_agua()


func con_lente() -> bool:
	return vista != Vista.VALLE


## La que mira por la mira o el telémetro, y la de los ojos: con la mira puesta también sirve para lo que se ve alrededor.
func camara_del_lente() -> Camera3D:
	return _camara_mira


func camara_de_afuera() -> Camera3D:
	return _camara


## De 0, el arma en la cadera, a 1, en la cara.
func cuanto_apunta() -> float:
	return _apunta


func camara_activa() -> Camera3D:
	if otra_camara != null:
		return otra_camara
	return _camara_mira if con_lente() else _camara


## Dirección con una elevación extra (radianes) sobre la línea de la mira.
func direccion(elevar := 0.0) -> Vector3:
	return Basis.from_euler(Vector3(cabeceo + elevar, guinada, 0)) * Vector3.FORWARD


func con_corporal() -> bool:
	return corporal != null and corporal.activa()


## Hacia dónde está girado el cuerpo. Con la cámara corporal, el arma va un poco por delante.
func rumbo_del_cuerpo() -> float:
	return guinada - (corporal.suelto.x if corporal != null else 0.0)


## Por dónde sale el tiro desde la cadera o con el arma en la cara: el eje del arma tal como se ve dibujada.
func rumbo_del_arma() -> Vector3:
	return en_mano.rumbo(self)


## En primera persona, desde la cadera: lo que elijas en AJUSTES.
static func campo_primera() -> float:
	return Ajustes.en(&"campo_vista")


func zoom() -> float:
	return aumentos()[mini(aumento, aumentos().size() - 1)] if con_lente() else 1.0


## Los pasos de lo que tiene en el ojo.
func aumentos() -> Array[float]:
	return AUMENTOS_TELEMETRO if vista == Vista.TELEMETRO else aumentos_mira


## En qué parte de su recorrido está la mira: 0 en el aumento más bajo, 1 en el más alto.
func parte_del_zoom() -> float:
	var pasos := aumentos()
	return clampf(inverse_lerp(pasos[0], pasos[-1], zoom()), 0.0, 1.0) if con_lente() and pasos.size() > 1 else 0.0


## Cuánto se mueve el cuerpo al andar, de 0 a 1, y en qué punto del paso va.
func vaiven() -> Vector2:
	return Vector2(cos(_paso_fase), absf(sin(_paso_fase)) * 2.0 - 1.0) * minf(1.0, _andar)


## Con otra mira puesta, el paso en el que estaba puede no existir.
func poner_mira(id: StringName) -> void:
	aumentos_mira = Armeria.aumentos(id)
	if vista == Vista.MIRA:
		aumento = mini(aumento, aumentos_mira.size() - 1)


## A 1 aumento por la mira se ve igual que alrededor de ella.
func campo() -> float:
	return deg_to_rad(CAMPO_ENCARADO if vista == Vista.MIRA and zoom() <= 1.0 else CAMPO_BASE / zoom())


## La mira se ve más limpia que el valle: menos neblina, para distinguir algo a 2 km.
func poner_ambiente(ambiente: Environment) -> void:
	var limpio := ambiente.duplicate() as Environment
	limpio.fog_density = ambiente.fog_density * 0.5
	_camara_mira.environment = limpio


func ambiente_mira() -> Environment:
	return _camara_mira.environment


func cambiar_vista(nueva: Vista) -> void:
	if nueva == vista:
		return
	if vista == Vista.VALLE and not con_corporal():
		# El lente se abre justo sobre lo que estaba en el centro de la pantalla
		var desde := _camara.global_position
		var hacia := -_camara.global_basis.z
		var consulta := PhysicsRayQueryParameters3D.create(desde, desde + hacia * 5000.0, 1)
		var visto := get_world_3d().direct_space_state.intersect_ray(consulta)
		var punto: Vector3 = visto.position if not visto.is_empty() else desde + hacia * 5000.0
		if punto.distance_to(ojos()) > 25.0:
			mirar_a(punto)
		else:
			mirar_a(ojos() + hacia * 1000.0)
	vista = nueva
	aumento = 0
	mirada = Vector2.ZERO
	_sombra.visible = not con_lente()
	_actualizar_camaras()
	camara_activa().make_current()


## Toca la misma postura otra vez para ponerse de pie.
func cambiar_postura(nueva: Postura) -> void:
	if en_el_agua() and (nado.hondo >= Nado.NADA_DESDE or nado.bajo_el_agua()):
		nado.alternar()               # sin pie, bajar es sumergirse
		return
	postura = Postura.DE_PIE if nueva == postura else nueva


func mirar_a(punto: Vector3) -> void:
	var d := punto - ojos()
	guinada = atan2(-d.x, -d.z)
	cabeceo = atan2(d.y, Vector2(d.x, d.z).length())


## `giro` en píxeles de pantalla de 1080 de alto.
func girar(giro: Vector2, delta := 1.0 / 60.0) -> void:
	# Con lente, el dedo mueve la imagen lo mismo a cualquier aumento
	var por_pixel := campo() / 1080.0 * (1.0 if Ajustes.en(&"seguir_zoom") else 0.7) if con_lente() else lerpf(0.0032, 0.0016, _apunta)
	por_pixel *= Ajustes.factor(_apunta, zoom() if con_lente() else 0.0, disparando, giro.length() / maxf(delta, 0.001))
	en_mano.arrastre += giro
	if giro.length_squared() > 1.0:
		_sin_girar = 0.0
	_apuntar_mas(-giro.x * por_pixel, -giro.y * por_pixel * (-1.0 if Ajustes.en(&"invertir_y") else 1.0))


func _apuntar_mas(lado: float, alto: float) -> void:
	var antes := cabeceo
	guinada = wrapf(guinada + lado, -PI, PI)
	cabeceo = clampf(cabeceo + alto, -1.2, 1.0 if volando == null else 1.3)      # volando también se mira la vela
	if con_corporal():
		corporal.arrastrar(Vector2(lado, cabeceo - antes))


## Giroscopio: girar el teléfono, en radianes.
func inclinar_telefono(giro: Vector2) -> void:
	var cuanto := 1.0 / sqrt(zoom()) if con_lente() else 1.0
	_apuntar_mas(giro.x * cuanto, giro.y * cuanto)


## Gira solo la cabeza. Al soltar, vuelve sola al frente.
func mirar_libre(giro: Vector2, tocando: bool) -> void:
	mirando_libre = tocando and not con_lente()
	if mirando_libre:
		mirada = Vector2(clampf(mirada.x - giro.x * 0.0042, -2.2, 2.2), clampf(mirada.y - giro.y * 0.0036, -0.7, 0.7))


## Toca el mismo lado otra vez para enderezarse.
func inclinar(lado: float) -> void:
	ladeo = 0.0 if ladeo == lado else lado


func subir_a(c: Camioneta) -> void:
	a_bordo = c
	_sin_girar = 9.0
	collision_layer = 0
	guinada = c.global_rotation.y
	cabeceo = -0.12
	mirada = Vector2.ZERO


func bajar_en(p: Vector3) -> void:
	a_bordo = null
	_figura.monta = &""
	_figura.rotation = Vector3.ZERO
	_figura.position = Vector3.ZERO
	collision_layer = 2
	global_position = p
	velocity = Vector3.ZERO
	_figura.visible = true
	_sombra.visible = true


var _sin_girar := 9.0          ## segundos sin mover la vista con el dedo: manejando, la cámara vuelve sola atrás

## La cámara gira con el vehículo y, si la dejas quieta, se pone detrás.
func acompanar(giro: float, rumbo: float, rapidez: float, delta: float) -> void:
	_sin_girar += delta
	guinada = wrapf(guinada + giro, -PI, PI)
	if _sin_girar > 1.4 and rapidez > 2.5:
		guinada = lerp_angle(guinada, rumbo, 1.0 - exp(-1.6 * delta))
		cabeceo = lerpf(cabeceo, -0.12, 1.0 - exp(-0.8 * delta))


## Al volante: tu sitio es el del chofer y la cámara va detrás. En la moto y en el 4x4 se te ve manejar.
func _viajar(delta: float) -> void:
	var antes := global_position
	var silla: Vector3 = a_bordo.ficha().asientos[0][0] if a_bordo.se_les_ve() else Vector3(-0.42, 0, -0.1)
	global_position = a_bordo.global_transform * Vector3(silla.x, 0.0, silla.z)
	velocity = (global_position - antes) / maxf(delta, 0.001)
	_figura.visible = a_bordo.se_les_ve()
	if _figura.visible:
		_figura.sin_cabeza = false
		_figura.monta = a_bordo.como_va(0)
		_figura.global_transform = a_bordo.asiento(0)
		_figura.animar(0.0, delta, Postura.DE_PIE, 0.0, Vector2(clampf(angle_difference(a_bordo.global_rotation.y, guinada + mirada.x), -1.0, 1.0), 0.001))
	_sombra.visible = false
	en_mano.visible = false
	_ojos = OJOS[0]
	golpe_retroceso = 0.0
	_apunta = 0.0
	var base := Basis.from_euler(Vector3(clampf(cabeceo + mirada.y, -0.9, 0.5), guinada + mirada.x, 0))
	var va: Vector2 = a_bordo.ficha().camara
	var pivote := a_bordo.global_position + Vector3(0, va.x, 0)
	var lugar := pivote + base * Vector3(0, 0.5 if not a_bordo.se_les_ve() else 0.25, va.y)
	var pared := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pivote, lugar, 1))
	if not pared.is_empty():
		lugar = pared.position + (pivote - pared.position).normalized() * 0.4
	lugar.y = maxf(lugar.y, (suelo.call(lugar.x, lugar.z) as float) + 0.6)
	_camara.near = 0.25
	_camara.fov = 62.0
	_camara.global_transform = Transform3D(base, lugar)


func mover(palanca: Vector2, delta: float, corriendo := false) -> void:
	if a_bordo != null:
		_viajar(delta)
		return
	if volando != null:
		volando.mover(palanca, delta)
		return
	if corporal != null:
		corporal.avanzar(delta)
	var rumbo := Basis(Vector3.UP, rumbo_del_cuerpo()) * Vector3(palanca.x, 0, palanca.y)
	var fuerza := minf(palanca.length(), 1.0)
	# De pie hay tres pasos seguidos: silencioso, normal y carrera
	var tope := TOPE[postura]
	if postura == Postura.DE_PIE and not corriendo:
		tope = PASO_LENTO * fuerza / 0.5 if fuerza < 0.5 else lerpf(PASO_LENTO, PASO, (fuerza - 0.5) / 0.5)
	elif postura != Postura.DE_PIE:
		tope *= fuerza
	var nada := en_el_agua()
	if nada:
		tope = nado.tope(fuerza, apuntando or con_lente())
	# Cuesta arriba se va más lento, como de verdad; en una ladera de 42 %, a poco más de la mitad
	if not nada:
		tope *= 1.0 - 0.45 * clampf(subida(), 0.0, 0.75)
	# Con la mira abierta se camina despacio
	tope *= aguante * (1.0 if nada else 0.36 if vista == Vista.TELEMETRO else (0.45 if apuntando or vista == Vista.MIRA else 1.0))
	var frena := 9.0
	var cede := 0.0
	if mundo != null and mundo.nevado and postura != Postura.ACOSTADO:
		if is_on_floor() and position.y - (suelo.call(position.x, position.z) as float) < 0.3:
			var helado := Nieve.en_el_lago(position.x, position.z) < 1.0
			var a := agarre_hielo if helado else agarre
			frena = lerpf(1.1, 8.0, a) if helado else lerpf(3.0, 9.0, a)
			tope *= lerpf(0.78, 1.0, a)
			cede = (1.0 - a) * 2.4
	elif mundo != null:
		tope *= estorbo
	encarado = maxf(0.0, encarado - delta)
	_apunta = lerpf(_apunta, 1.0 if (apuntando and not con_lente()) or vista == Vista.MIRA else 0.0, 1.0 - exp(-17.0 * encara_a * delta))
	if fuerza > 0.05:
		ladeo = 0.0
	_ladeo = lerpf(_ladeo, ladeo, 1.0 - exp(-9.0 * delta))
	if not mirando_libre:
		mirada = mirada.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * delta)) if mirada.length() > 0.01 else Vector2.ZERO
	var meta := rumbo.normalized() * tope if rumbo.length() > 0.05 else Vector3.ZERO
	if cede > 0.0 and fuerza > 0.05 and get_floor_normal().y < 0.95:
		# De costado en la ladera, la bota mala te lleva cuesta abajo
		var n := get_floor_normal()
		meta += Vector3(n.x, 0, n.z) * cede
	var plana := Vector3(velocity.x, 0, velocity.z).lerp(meta, 1.0 - exp(-frena * delta))
	velocity.x = plana.x
	velocity.z = plana.z
	velocity.y = velocity.y - (PESO_SALTO if saltando else 22.0) * delta if not is_on_floor() else -minf(1.0, 0.05 + 0.19 * plana.length())      # despacio, apretar más contra el suelo te bajaría de las escaleras y las cuestas
	floor_snap_length = 0.0 if nada else 1.0
	if nada:
		# El agua te sostiene: sube o baja hasta su altura, sin caer
		velocity.y = clampf((nado.alto_de_los_pies() - position.y) * 6.0, -3.2, 2.6)
	if _salta:
		_salta = false
		saltando = true
		velocity.y = SALTO
	var en_aire := not is_on_floor()
	var bajando := -velocity.y
	move_and_slide()
	if en_aire and is_on_floor() and bajando > 8.0:
		cayo.emit(bajando)
	if saltando and en_aire and is_on_floor():
		saltando = false
		_hundido = 0.09
		aterrizo.emit()
	_hundido = lerpf(_hundido, 0.0, 1.0 - exp(-7.0 * delta))
	var lejos := LIMITE if mundo == null else mundo.limite
	position.x = clampf(position.x, -lejos, lejos)
	position.z = clampf(position.z, -LIMITE, TerrenoDatos.SUR - 90.0) if not Abierto.puesto else clampf(position.z, -lejos, lejos)
	# Red de seguridad: si algo lo mete bajo el terreno, vuelve a la superficie
	var piso_y: float = suelo.call(position.x, position.z)
	if position.y < piso_y - 0.5:
		position.y = piso_y + 0.1
		velocity.y = 0.0
	var encara := (de_apoyo() and apuntando) or encarado > 0.0
	_figura.alzada = encara or apoyo != Vector3.INF      # sobre el bípode, el arma está arriba aunque no apuntes
	_figura.apunte = cabeceo
	if encara:
		_figura.rotation.y = lerp_angle(_figura.rotation.y, guinada, 1.0 - exp(-16.0 * delta))
	elif plana.length() > 0.4:
		_figura.rotation.y = lerp_angle(_figura.rotation.y, atan2(-plana.x, -plana.z), 1.0 - exp(-10.0 * delta))
	elif _ladeo != 0.0 or postura != Postura.ACOSTADO:
		# Quieto, el cuerpo acompaña a la mirada si se aleja mucho
		var corrido := angle_difference(_figura.rotation.y, guinada)
		if absf(corrido) > 0.9 or absf(ladeo) > 0.0:
			_figura.rotation.y = lerp_angle(_figura.rotation.y, guinada, 1.0 - exp(-5.0 * delta))
	# Acostado, el cuerpo sigue la pendiente del suelo
	var inclinado := Vector2.ZERO
	if postura == Postura.ACOSTADO and is_on_floor():
		var n := get_floor_normal().rotated(Vector3.UP, -_figura.rotation.y)
		inclinado = Vector2(atan2(n.z, n.y), -atan2(n.x, n.y)) * 0.8
	_figura.rotation.x = lerpf(_figura.rotation.x, inclinado.x, 1.0 - exp(-8.0 * delta))
	_figura.rotation.z = lerpf(_figura.rotation.z, inclinado.y, 1.0 - exp(-8.0 * delta))
	var desde_dentro := en_primera() and not con_lente()
	_figura.sin_cabeza = desde_dentro and otra_camara == null
	# Desde los ojos, el cuerpo solo se ve de pie y sin apuntar: agachado, el brazo que sube al hombro quedaba delante de la cámara y tapaba todo
	_figura.visible = otra_camara != null or not con_lente() and not (desde_dentro and (_ojos < 1.45 or _apunta > 0.04 or encara))
	_figura.usando = move_toward(_figura.usando, 1.0 if _afuera != &"" else 0.0, delta * 4.0)
	var echado_en_el_agua := nada and nado.bajo_el_agua()
	_figura.animar(plana.length() * (0.45 if nada else 1.0), delta, Postura.ACOSTADO if echado_en_el_agua else (Postura.DE_PIE if nada else postura), _ladeo, mirada)
	_figura.apoyar(apoyo if _figura.visible and not _figura.sin_cabeza else Vector3.INF, delta)
	_ojos = lerpf(_ojos, nado.alto_de_los_ojos() - position.y if nada else OJOS[postura] + alza, 1.0 - exp(-(9.0 if nada else 14.0) * delta))
	_andar = lerpf(_andar, clampf(plana.length() / PASO, 0.0, 1.8) if is_on_floor() else 0.0, 1.0 - exp(-9.0 * delta))
	_paso_fase += plana.length() * delta * PI / zancada(plana.length())
	# Con la mira puesta, el arma se ve igual que al apuntar con cualquier otra: la dibuja VistaMira
	en_mano.visible = (desde_dentro or vista == Vista.MIRA) and (not manos_ocupadas or arma == &"manos") and not echado_en_el_agua and not en_la_tableta
	# El cuerpo queda un paso atrás de los ojos: al mirar abajo se ven el pecho y las botas
	_figura.position = Vector3(0, nado.alto_de_los_ojos() - 0.42 - position.y, 0) if echado_en_el_agua else Vector3.ZERO
	if nada and desde_dentro:
		_figura.visible = false
	if desde_dentro:
		_figura.rotation.y = rumbo_del_cuerpo()
		_figura.position = Basis(Vector3.UP, rumbo_del_cuerpo()) * Vector3(0, 0, 0.26 + 0.10 * clampf(1.6 - _ojos, 0.0, 0.5))
		en_mano.avanzar(self, corriendo, delta)
	elif vista == Vista.MIRA:
		en_mano.avanzar(self, false, delta)
	_paso_acumulado += plana.length() * delta
	if _paso_acumulado > zancada(plana.length()) and is_on_floor():
		_paso_acumulado = 0.0
		piso.emit()
	if mundo != null and not con_lente():
		var echado := clampf((1.0 - _ojos) / 0.64, 0.0, 1.0)
		_sombra.visible = not nada
		_sombra.global_transform = mundo.plano_sombra(global_position, 0.34 + 0.4 * echado, _ojos * 1.1)
	golpe_retroceso = lerpf(golpe_retroceso, 0.0, 1.0 - exp(-6.0 * delta))
	_actualizar_camaras()


func _actualizar_camaras() -> void:
	if con_lente():
		var giro := Basis.from_euler(Vector3(cabeceo + golpe_retroceso, guinada, 0))
		# Con el plano cercano lejos, la profundidad alcanza para ver nítido a 2 km.
		# Si hay suelo pegado al lente, como al acostarse, se acerca para no atravesarlo
		# Con poco aumento cabe gente a dos pasos: el plano cercano no la puede cortar
		var cerca := 6.0 if zoom() > 4.5 and not en_el_agua() else 0.6
		for baja: float in [0.0, campo() * 0.5]:
			var hacia := Basis.from_euler(Vector3(cabeceo - baja, guinada, 0)) * Vector3.FORWARD
			var suelo_cerca := get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(ojos(), ojos() + hacia * 8.0, 1))
			if not suelo_cerca.is_empty():
				cerca = minf(cerca, maxf(0.15, ojos().distance_to(suelo_cerca.position) * 0.6))
		var alto := 2.0 * cerca * tan(campo() * 0.5)
		_camara_mira.set_frustum(alto, Vector2(0, desvio * alto), cerca, 6000.0)
		_camara_mira.global_transform = Transform3D(giro, ojos())
		_camara.fov = lerpf(campo_primera(), CAMPO_ENCARADO, _apunta)
		_camara.global_transform = _camara_mira.global_transform
		return
	if en_primera():
		_camara_en_los_ojos()
		return
	_camara.near = 0.25
	var base := Basis.from_euler(Vector3(clampf(cabeceo + mirada.y + golpe_retroceso, -1.25, 1.1), guinada + mirada.x, -_ladeo * 0.05))
	var pivote := global_position + Vector3(0, _ojos + 0.15, 0) + Basis(Vector3.UP, guinada) * Vector3(_ladeo * 0.35, 0, 0)
	# Acostado, la cámara se aleja y sube para que las botas no tapen el valle
	var tendido := clampf((1.02 - _ojos) / 0.66, 0.0, 1.0)
	var lugar := pivote + base * Vector3(0.40, 0.10, 2.45).lerp(Vector3(0.70, 0.10, 1.55), _apunta).lerp(Vector3(0.75, 0.62, 3.9), tendido * (1.0 - _apunta * 0.6))
	var techado := false
	if mundo != null:
		for c in mundo.casas:
			techado = techado or c.adentro(pivote)
		techado = techado or mundo.bajo_ruina(pivote)
	# Dentro de una casa la cámara va pegada al hombro y no mira el suelo desde el techo
	if techado and tendido < 0.5:
		lugar = pivote + base * Vector3(0.36, 0.22, 1.45)
	_camara.fov = lerpf(66.0 if techado else 58.0, campo_encarado - 6.0, _apunta)
	var consulta := PhysicsRayQueryParameters3D.create(pivote, lugar, 1)
	var pared := get_world_3d().direct_space_state.intersect_ray(consulta)
	if not pared.is_empty():
		lugar = pared.position + (pivote - pared.position).normalized() * 0.35
	# Y siempre algo por encima del suelo, para no verlo por debajo
	var abajo := PhysicsRayQueryParameters3D.create(lugar + Vector3(0, 0.05 if techado else 2.5, 0), lugar - Vector3(0, 0.75, 0), 1)
	var suelo := get_world_3d().direct_space_state.intersect_ray(abajo)
	if not suelo.is_empty() and suelo.position.y < pivote.y + 1.5:
		lugar.y = maxf(lugar.y, suelo.position.y + 0.75)
	if en_el_agua():
		# La cámara va del mismo lado del agua que tus ojos
		lugar.y = minf(lugar.y, nado.nivel - 0.22) if nado.bajo_el_agua() else maxf(lugar.y, nado.nivel + 0.30)
	_camara.global_transform = Transform3D(base, lugar)


## La misma cámara, puesta en los ojos. El plano cercano se acerca para ver el arma y las manos.
func _camara_en_los_ojos() -> void:
	var sube := absf(sin(_paso_fase)) * 0.026 * _andar
	var lado := cos(_paso_fase) * 0.012 * _andar
	var giro := Vector3(clampf(cabeceo + mirada.y + golpe_retroceso - _hundido * 0.5, -1.35, 1.2), guinada + mirada.x, -_ladeo * 0.10 - lado * 0.25)
	var corporal_va := con_corporal()
	if corporal_va:
		# La cámara va en el cuerpo: el arma apunta por delante y el retroceso casi no la mueve
		giro.x -= corporal.suelto.y + golpe_retroceso * 0.7
		giro.y -= corporal.suelto.x
		giro.z += corporal.ladeo
	var base := Basis.from_euler(giro)
	var centro := global_position + Vector3(0, _ojos, 0)
	var lugar := ojos() + Vector3(0, sube * (1.0 - _apunta) - _hundido - (Corporal.BAJA * (1.0 - _apunta) if corporal_va else 0.0), 0) + base * Vector3(lado, 0, 0)
	# Al asomarse, la cabeza no atraviesa la pared
	if absf(_ladeo) > 0.02:
		var hacia := (lugar - centro).normalized()
		var pared := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(centro, lugar + hacia * 0.15, 1))
		if not pared.is_empty():
			lugar = pared.position - hacia * 0.15
	# Al encarar, lo que queda pegado al ojo (la culata) no se dibuja: solo estorba
	_camara.near = lerpf(0.05, 0.20, _apunta)
	_camara.fov = lerpf(corporal.campo() if corporal_va else campo_primera(), campo_encarado, _apunta)
	_camara.global_transform = Transform3D(base, lugar)


## En tercera persona basta un gesto simple: la mano a la boca, o sobre el brazo.
func gesto_afuera(forma: StringName) -> void:
	_afuera = forma
	if forma != &"":
		_figura.tomar(forma)
