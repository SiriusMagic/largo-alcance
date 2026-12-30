class_name PruebaAbrir
extends RefCounted
## La apertura: el aviso de la vez que se cerró, las copias y la partida dañada.  probar.gd -- arranque

var t: Object

func _init(de: Object) -> void:
	t = de


func _limpio() -> void:
	for f in DirAccess.get_files_at("user://"):
		DirAccess.remove_absolute("user://" + f)
	_borrar(Arranque.COPIAS)


func _borrar(en: String) -> void:
	if not DirAccess.dir_exists_absolute(en):
		return
	for d in DirAccess.get_directories_at(en):
		_borrar(en.path_join(d))
	for f in DirAccess.get_files_at(en):
		DirAccess.remove_absolute(en.path_join(f))
	DirAccess.remove_absolute(en)


func arranque() -> void:
	print("Abrir después de un cierre")
	_limpio()
	t.revisar(not Arranque.empezar() and Arranque.fallos == 0, "la primera vez abre sin preguntar")
	Arranque.paso("Sembrar el valle")
	t.revisar(Arranque.empezar() and Arranque.fallos == 1 and Arranque.se_quedo == "Sembrar el valle", "si se cierra a medias, la próxima vez dice dónde: %s" % Arranque.se_quedo)
	t.revisar("Sembrar el valle" in Arranque.informe(), "y el informe trae los pasos")
	Arranque.esperar()
	t.revisar(Arranque.empezar() and Arranque.fallos == 1, "salir con la hoja abierta no cuenta como otro cierre")
	Arranque.paso("Montar la base")
	t.revisar(Arranque.empezar() and Arranque.fallos == 2, "la segunda vez seguida se cuenta")
	Arranque.en_pausa(true)
	t.revisar(not Arranque.empezar(), "si saliste tú mientras abría, no es un fallo")
	Arranque.terminar()
	t.revisar(not Arranque.empezar(), "si abrió bien, tampoco")
	Arranque.terminar()
	# La partida
	_limpio()
	var c := Campana.new()
	c.presupuesto = 4321
	c.guardar()
	var texto := FileAccess.get_file_as_string(Campana.ARCHIVO)
	t.revisar(Campana.leer_guardada().presupuesto == 4321 and not FileAccess.file_exists(Campana.ARCHIVO + ".nueva"), "la partida se guarda entera")
	Arranque.empezar()
	Arranque.terminar()
	t.revisar(FileAccess.get_file_as_string(Arranque.COPIAS + "/anterior/campana.dat") == texto, "una versión nueva la copia antes de abrirla")
	var viejas := DirAccess.get_files_at("res://pruebas/partidas")
	t.revisar(Array(viejas).all(func(f: String) -> bool: return Campana.sirve(FileAccess.get_file_as_string("res://pruebas/partidas/" + f))), "las %d partidas de versiones viejas sirven" % viejas.size())
	Campana._con_respaldo = false
	c.presupuesto = 5000
	c.guardar()                                   # la anterior queda en 4321
	for roto: String in [texto.left(texto.length() / 2), "", "\u0001\u0002", "{\"version\": 1}"]:
		var f := FileAccess.open(Campana.ARCHIVO, FileAccess.WRITE)
		f.store_string(roto)
		f.close()
		t.revisar(Campana.leer_guardada().presupuesto == 4321, "con la partida dañada (%d letras) abre la anterior" % roto.length())
	t.revisar(Array(DirAccess.get_files_at("user://")).any(func(n: String) -> bool: return n.begins_with("campana-danada")), "y la dañada queda guardada")
	# Apartarla y recuperarla
	c.presupuesto = 777
	c.guardar()
	t.revisar(Arranque.apartar() and Campana.leer_guardada().presupuesto == 18500, "apartarla empieza de cero")
	c.presupuesto = 111
	c.guardar()
	Arranque.recuperar()
	t.revisar(Campana.leer_guardada().presupuesto == 777 and not Arranque.hay_apartada(), "y recuperarla la devuelve")
	# La hoja
	Arranque.paso("x")
	for alto: int in [1080]:
		var hoja: Control = load("res://juego/carga.tscn").instantiate()
		Arranque.empezar()
		Arranque.paso("Dibujar la base")
		t.root.add_child(hoja)
		await t.cuadros(3)
		t.revisar(hoja._pregunta == &"fallo", "la hoja sale antes de abrir")
		hoja.tocar(&"copiar")
		t.revisar(hoja._copiado and hoja._pregunta == &"fallo", "copiar el informe no la cierra")
		hoja.free()
	Arranque.terminar()
	Arranque.seguro = true
	t.revisar(Ajustes.nivel() == 0, "en modo seguro se dibuja al mínimo sin cambiar tus gráficos (%d)" % Ajustes.graficos)
	Arranque.seguro = false
	_limpio()
