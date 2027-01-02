class_name Punto
extends RefCounted
## La misión larga a la mitad: se guarda en el teléfono con cómo ibas, y al volver sigues desde ahí. Es aparte de la partida: mientras exista, la base
## pregunta primero si la sigues o la dejas. Se guarda solo al cambiar de fase, cada cien hombres y cuando sales de la app.
## Los que estaban en pie vuelven a la cola de los que faltan: al seguir nadie te dispara de entrada.

const ARCHIVO := "user://a_medias.dat"
const VERSION := 1
static var pendiente := {}               ## lo que hay que poner cuando cargue la escena


static func se_puede(j: Principal) -> bool:
	if j.en_base or j.en_escena() or j.jugador.volando != null or j.vida.salud <= 0.0 or j.hud.hoja == &"abatido":
		return false
	if j.encargo is Territorio:
		return not is_instance_valid(j.recogida)
	return j.encargo is Protector and (j.encargo as Protector).fase != Protector.Fase.FIN and not (j.encargo as Protector)._perdido


## Las misiones que se pueden dejar a la mitad.
static func sirve_en(operacion: StringName) -> bool:
	return Operaciones.clase(operacion) in [&"protector", &"territorio"]


static func hay() -> bool:
	return not leer().is_empty()


static func leer() -> Dictionary:
	if not FileAccess.file_exists(ARCHIVO):
		return {}
	var texto := FileAccess.get_file_as_string(ARCHIVO)
	if not texto.strip_edges().ends_with("}"):
		return {}
	var d: Variant = str_to_var(texto)
	return d if d is Dictionary and d.get("version") == VERSION and d.get("encargo") is Dictionary and Campana.sirve(d.get("campana", "")) else {}


static func borrar() -> void:
	if FileAccess.file_exists(ARCHIVO):
		DirAccess.remove_absolute(ARCHIVO)


## Falso si no se pudo: sin espacio, o no es el momento.
static func guardar(j: Principal) -> bool:
	if not se_puede(j):
		return false
	var p := j.jugador
	var d := {"version": VERSION, "campana": j.campana.a_texto(false), "foto": j.foto, "operacion": j.campana.operacion,
		"donde": p.position, "mira": [p.guinada, p.cabeceo], "cuentas": [j.disparos, j.impactos, j.reportados, j.caidos(), j.descubierto, j.clima.tiempo],
		"encargo": j.encargo.a_datos(), "escuadra": j.escuadra.a_datos() if is_instance_valid(j.escuadra) else {},
		"mochila": j.inventario.mochila_a_datos(), "sacos": j.sacos.a_datos()}
	var nuevo := ARCHIVO + ".nuevo"
	var f := FileAccess.open(nuevo, FileAccess.WRITE)
	if f == null:
		return false
	var bien := f.store_string(var_to_str(d))
	f.flush()
	bien = bien and f.get_error() == OK
	f.close()
	return bien and DirAccess.rename_absolute(nuevo, ARCHIVO) == OK


## En pocas palabras, para la pregunta de la base: [fase, cómo va].
static func resumen(d: Dictionary) -> Array[String]:
	var e: Dictionary = d.encargo
	if Operaciones.clase(Operaciones.de_ahora(d.operacion)) == &"territorio":
		return ["Territorio abierto • %d de %d puestos limpios" % [(e.limpios as Array).size(), Abierto.SITIOS.size()], "Sigues desde %s%s" % [Vivac._minuscula(Vivac.datos(e.vivac)[1]), "" if (e.contrato as Dictionary).is_empty() else ", con un contrato"]]
	var fase: String = ["Llegada", "De día", "Evacuación", "Apagón", "Silencio", "Final"][e.fase]
	return ["%s • faltan %d de 800" % [fase, 800 - (e.salieron as int)], "%d de %d civiles a salvo • %d contigo" % [e.salvados + e.adentro.count(true), Hospital.CIVILES, (d.escuadra.get("gente", []) as Array).size()]]


## Vuelve a la misión como estaba.
static func seguir(j: Principal) -> bool:
	var d := leer()
	if d.is_empty():
		return false
	pendiente = d
	Principal.campana = Campana.de_texto(d.campana)
	Principal.campana.operacion = Operaciones.de_ahora(d.operacion)
	Principal.campana.vida.salud = maxf(Principal.campana.vida.salud, 45.0)
	Principal.campana.vida.sangra.clear()
	Principal.campana.inventario.almacen = null
	Principal.foto = d.foto
	Principal.con_guardias = true
	Principal.en_base = false
	j._recargar_escena()
	return true


## Con la escena recién cargada: cada cosa a su sitio.
static func poner(j: Principal) -> void:
	var d := pendiente
	pendiente = {}
	if d.is_empty() or not sirve_en(Operaciones.de_ahora(d.operacion)) or j.encargo == null:
		return
	j.jugador.position = d.donde + Vector3(0, 0.15, 0)
	j.jugador.velocity = Vector3.ZERO
	j.jugador.guinada = d.mira[0]
	j.jugador.cabeceo = d.mira[1]
	j.disparos = d.cuentas[0]
	j.impactos = d.cuentas[1]
	j.reportados = d.cuentas[2]
	j.caidos_antes = d.cuentas[3]
	j.descubierto = d.cuentas[4]
	j.clima.tiempo = d.cuentas[5]
	j.encargo.de_datos(d.encargo)
	j.suelta.volver_a_poner(d.get("mochila", {}))
	j.sacos.de_datos(d.get("sacos", []))
	if is_instance_valid(j.escuadra):
		j.escuadra.de_datos(d.escuadra)
	if j.encargo is Territorio:
		(j.encargo as Territorio).vivac.poner_en(d.encargo.vivac)
	j.poner_hora(j.campana.hora())
