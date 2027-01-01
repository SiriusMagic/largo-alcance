class_name Encargo
extends Node3D
## Los encargos grandes, con su propia historia: cientos de hombres que salen de 20 en 20. Nunca hay más de 20 vivos a la vez.

const A_LA_VEZ := 20
const RESTO := 3                          ## con tan pocos en pie, sale la oleada que sigue

var juego: Principal
var total := 200                          ## todos los que van a venir, contando a los del principio
var salieron := 0
var oleada := 0
var en_marcha := false                    ## ya vienen por ti
var _por_salir := 0
var _reloj := 0.0
var _pausa := 0.0
var _donde := Vector3.INF
var hoja_texto: Array = []
var escondites: Array = []                ## [lugar, con qué]: escombros y caídos junto a los que te puedes tapar
var vidrios: Array[Vector3] = []          ## donde el piso cruje


## Cuánta luz da el encargo en ese punto, de 0 a 1: ventanas, focos, incendios.
func alumbra(_p: Vector3) -> float:
	return 0.0


static func de(j: Principal) -> Encargo:
	if not j.en_encargo():
		return null
	match Operaciones.clase(j.campana.operacion):
		&"caceria": return Caceria.new()
		&"protector": return Protector.new()
		&"identificar": return Identificar.new()
		&"duelo": return Duelo.new()
		&"orilla": return Orilla.new()
		&"territorio": return Territorio.new()
	return null


## Vas sin escuadra, y empiezas ya en el sitio: sin helicóptero.
func solo() -> bool:
	return false


## No te recoge el helicóptero: hay otra manera de irse, con su propio botón.
func sale_por_su_cuenta() -> bool:
	return false


func puede_salir() -> bool:
	return false


func salir() -> void:
	pass


## Lo que dice la hoja MISIÓN FALLIDA: [qué pasó, qué hacer]. Vacío: es que te abatieron.
func por_que_fallo() -> Array:
	return []


## Lo que la térmica marca además de los guardias.
func con_calor() -> Array:
	return []


## Los del principio.
func desplegar(_p: Patrullas) -> void:
	pass


func avance() -> Array:
	return [0, 1, ""]


## Ya puedes irte cobrando, aunque quede por hacer.
func basta() -> bool:
	return false


func guia() -> String:
	return ""


## Lo primero que se lee al bajar del helicóptero. Vacío: lo de siempre.
func bienvenida() -> String:
	return ""


## Al volver a la base, termine como termine.
func al_volver(_cumplio: bool) -> void:
	pass


## Cuánto se cobra, de 0 a 1.
func parte_del_pago() -> float:
	return 1.0


## Lo que se cobra, si no es la cuenta de siempre. -1: la de siempre.
func cobra() -> int:
	return -1


## Lo que hay que recordar para seguir otro día, y cómo se vuelve a poner.
func a_datos() -> Dictionary:
	return {}


func de_datos(_d: Dictionary) -> void:
	pass


## Minutos de más que pasan por cada segundo.
func apura() -> float:
	return 0.0


## Una bala dio en el suelo o en un muro, por ahí.
func pego_cerca(_punto: Vector3) -> void:
	pass


## Dónde se rompió un vidrio, si se rompió: los guardias de cerca miran hacia ahí.
func donde_se_rompio() -> Vector3:
	return Vector3.INF


func responder(_cual: StringName) -> void:
	pass


func vivos() -> int:
	return juego.patrullas.guardias.filter(func(g: Guardia) -> bool: return g.en_pie).size()


func oleadas() -> int:
	return ceili(total / float(A_LA_VEZ))


func faltan() -> int:
	return total - salieron


## Hacia dónde van los que salen.
func meta() -> Vector3:
	return juego.jugador.global_position


## Por dónde sale el siguiente grupo.
func por_donde() -> Vector3:
	return juego.patrullas._por_donde_vienen()


func al_salir(_g: Guardia) -> void:
	pass


func empezar(primera_en: float) -> void:
	if en_marcha:
		return
	en_marcha = true
	juego.patrullas.oleada = true
	_pausa = primera_en


func _oleadas(delta: float) -> void:
	if not en_marcha or faltan() <= 0:
		return
	if _por_salir <= 0:
		if vivos() > RESTO:
			return
		_pausa -= delta
		if _pausa > 0.0:
			return
		oleada += 1
		_por_salir = mini(A_LA_VEZ, faltan())
		_donde = Vector3.INF
		_reloj = 0.0
		_avisar_oleada()
	_reloj -= delta
	if _reloj > 0.0:
		return
	_reloj = 1.1
	var cuantos := mini(mini(3, _por_salir), A_LA_VEZ - vivos())
	if cuantos <= 0:
		return
	var p := por_donde()
	if p == Vector3.INF:
		return
	_donde = p
	for i in cuantos:
		var c := Vector2(p.x, p.z) + Vector2.from_angle(TAU * i / 3.0) * 3.4
		var g := juego.patrullas._nuevo(PackedVector2Array([c, c + Vector2(9, 0), c + Vector2(4, 8)]), 500 + randi() % 5000)
		g.oleada = true
		g.placa = oleada > 2 and randf() < 0.15
		g.rol = &"tirador" if randf() < 0.18 else (&"lider" if randf() < 0.05 else &"fusilero")
		juego.patrullas.add_child(g)
		g.acudir(meta())
		salieron += 1
		_por_salir -= 1
		al_salir(g)
	if _por_salir <= 0:
		_pausa = randf_range(6.0, 10.0)


func _avisar_oleada() -> void:
	juego.hud.avisar("Oleada %d de %d" % [oleada, oleadas()], Hud.LED, 4.0)
	juego.sonar(&"alerta", -12.0, 0.8)


func _physics_process(delta: float) -> void:
	if juego.insercion_activa():
		return
	avanzar(delta)
	_oleadas(delta)


func avanzar(_delta: float) -> void:
	pass
