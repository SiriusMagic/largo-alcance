class_name Arranque
extends RefCounted
## La caja negra de la apertura. Anota en el teléfono por dónde va el juego mientras abre; si se cierra a medias, la próxima vez se sabe
## dónde se quedó. También copia la partida antes de que la lea una versión nueva y borra lo que el teléfono puede volver a hacer solo.
## No nombra ninguna otra clase del juego: tiene que andar aunque lo demás falle.

const ARCHIVO := "user://arranque.cfg"
const COPIAS := "user://copias"
const PARTIDA := "user://campana.dat"
const GUARDADOS: Array[String] = ["campana.dat", "ajustes.cfg", "record.cfg"]
const CABEN := 4                          ## copias de versiones anteriores que se quedan

static var seguro := false                ## gráficos al mínimo y sin lo pesado, solo esta vez
static var fallos := 0                    ## cuántas veces seguidas no terminó de abrir
static var se_quedo := ""                 ## en qué paso se cerró la última vez
static var version_antes := ""
static var _abriendo := false
static var _paso := ""
static var _pasos: Array = []             ## [segundos, paso] de esta vez
static var _antes: Array = []             ## los de la vez que se cerró
static var _desde := 0


## Lo primero que corre. Verdadero si la última vez se cerró sin terminar de abrir.
static func empezar() -> bool:
	var c := ConfigFile.new()
	var hay := c.load(ARCHIVO) == OK
	version_antes = str(c.get_value("arranque", "version", ""))
	var a_medias: bool = hay and c.get_value("arranque", "abriendo", false) == true
	fallos = int(c.get_value("arranque", "fallos", 0)) + 1 if a_medias else 0
	se_quedo = str(c.get_value("arranque", "paso", "")) if a_medias else ""
	var antes: Variant = c.get_value("arranque", "pasos", [])
	_antes = antes if a_medias and antes is Array else []
	seguro = false
	_pasos = []
	_desde = Time.get_ticks_msec()
	if version_antes != version() or fallos > 0:
		copiar(version_antes if version_antes != "" else "anterior", fallos > 0)
		limpiar_sombreadores()
	_abriendo = true
	paso("Abrir la aplicación")
	return fallos > 0


static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


## Se escribe y se cierra cada vez: si el juego se cae en lo que sigue, esto ya está en el teléfono.
static func paso(cual: String) -> void:
	if not _abriendo:
		return
	_paso = cual
	_pasos.append([snappedf((Time.get_ticks_msec() - _desde) / 1000.0, 0.1), cual])
	_anotar(true)


## Ya se ve y se toca: abrió bien.
static func terminar() -> void:
	if not _abriendo:
		return
	_abriendo = false
	fallos = 0
	_anotar(false)


## Saliste tú mientras abría: eso no es un fallo.
static func en_pausa(si: bool) -> void:
	if _abriendo:
		_anotar(not si)


## Mientras lees la hoja del fallo: si sales sin elegir, la próxima vez se ve igual y no cuenta como otro cierre.
static func esperar() -> void:
	var c := ConfigFile.new()
	for par: Array in [["version", version()], ["abriendo", true], ["paso", se_quedo], ["pasos", _antes], ["fallos", fallos - 1]]:
		c.set_value("arranque", par[0], par[1])
	c.save(ARCHIVO)


static func abriendo() -> bool:
	return _abriendo


static func _anotar(sigue: bool) -> void:
	var c := ConfigFile.new()
	c.set_value("arranque", "version", version())
	c.set_value("arranque", "abriendo", sigue)
	c.set_value("arranque", "paso", _paso)
	c.set_value("arranque", "pasos", _pasos)
	c.set_value("arranque", "fallos", fallos)
	c.save(ARCHIVO)


# --- Copias --------------------------------------------------------------------------

## Lo guardado, tal como estaba antes de que esta versión lo toque. De cada versión queda la primera copia.
static func copiar(de: String, por_fallo := false) -> void:
	if not FileAccess.file_exists(PARTIDA):
		return
	var a := COPIAS.path_join(de.validate_filename() + ("-fallo" if por_fallo else ""))
	if FileAccess.file_exists(a.path_join("campana.dat")):
		return
	DirAccess.make_dir_recursive_absolute(a)
	for cual in GUARDADOS:
		if FileAccess.file_exists("user://" + cual):
			DirAccess.copy_absolute("user://" + cual, a.path_join(cual))
	var todas: Array = Array(DirAccess.get_directories_at(COPIAS)).filter(func(d: String) -> bool: return d != "apartada")
	todas.sort_custom(func(x: String, y: String) -> bool: return _fecha(x) > _fecha(y))
	for vieja: String in todas.slice(CABEN):
		for f in DirAccess.get_files_at(COPIAS.path_join(vieja)):
			DirAccess.remove_absolute(COPIAS.path_join(vieja).path_join(f))
		DirAccess.remove_absolute(COPIAS.path_join(vieja))


static func _fecha(carpeta: String) -> int:
	return FileAccess.get_modified_time(COPIAS.path_join(carpeta).path_join("campana.dat"))


## La partida pasa a un lado, entera, y el juego empieza de cero. Se recupera con `recuperar`.
static func apartar() -> bool:
	var a := COPIAS.path_join("apartada")
	DirAccess.make_dir_recursive_absolute(a)
	if hay_apartada():                    # nunca se pisa una que ya espera
		DirAccess.rename_absolute(a.path_join("campana.dat"), a.path_join("campana-%d.dat" % int(Time.get_unix_time_from_system())))
	for cual in GUARDADOS:
		if FileAccess.file_exists("user://" + cual):
			DirAccess.rename_absolute("user://" + cual, a.path_join(cual))
	return hay_apartada()


static func hay_apartada() -> bool:
	return FileAccess.file_exists(COPIAS.path_join("apartada/campana.dat"))


## Vuelve la partida apartada. La que se jugaba mientras tanto queda en una copia.
static func recuperar() -> void:
	if not hay_apartada():
		return
	copiar("mientras-%d" % int(Time.get_unix_time_from_system()))
	for cual in GUARDADOS:
		var suya := COPIAS.path_join("apartada").path_join(cual)
		if FileAccess.file_exists(suya):
			DirAccess.rename_absolute(suya, "user://" + cual)


## Los sombreadores ya preparados se leen sin comprobar si están enteros, y uno dañado puede cerrar el juego. Se vuelven a hacer solos.
static func limpiar_sombreadores(en := "user://shader_cache") -> int:
	var n := 0
	for f in DirAccess.get_files_at(en) if DirAccess.dir_exists_absolute(en) else PackedStringArray():
		if DirAccess.remove_absolute(en.path_join(f)) == OK:
			n += 1
	for d in DirAccess.get_directories_at(en) if DirAccess.dir_exists_absolute(en) else PackedStringArray():
		n += limpiar_sombreadores(en.path_join(d))      # las carpetas se quedan: el motor ya las tiene abiertas
	return n


# --- Lo que se copia para mandarlo -------------------------------------------------------

## Sin nada tuyo: el teléfono, la versión y los pasos.
static func informe() -> String:
	var lineas: Array[String] = ["Red Wings %s (antes: %s)" % [version(), version_antes if version_antes != "" else "sin dato"],
		"Se cerró en: %s" % (se_quedo if se_quedo != "" else "sin dato"), "Veces seguidas: %d" % fallos,
		"Teléfono: %s, %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()],
		"Gráficos: %s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()],
		"Memoria: %d MB libres de %d" % [int(OS.get_memory_info().available) / 1048576, int(OS.get_memory_info().physical) / 1048576],
		"Partida: %d KB" % (FileAccess.get_file_as_bytes(PARTIDA).size() / 1024 if FileAccess.file_exists(PARTIDA) else 0), "Pasos:"]
	for p: Variant in _antes:
		if p is Array and p.size() == 2:
			lineas.append("  %s s  %s" % [p[0], p[1]])
	return "\n".join(lineas)
