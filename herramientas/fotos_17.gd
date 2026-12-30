extends SceneTree
## Capturas de las pantallas de la base para mirarlas:
## xvfb-run -a godot --path . --resolution 2400x1080 -s herramientas/fotos_17.gd -- <carpeta> <foto> [<foto>...]

var juego: Principal


func _init() -> void:
	correr.call_deferred()


func espera(n := 6) -> void:
	for i in n:
		await process_frame


func correr() -> void:
	var a := OS.get_cmdline_user_args()
	Principal.campana = Campana.de_texto(FileAccess.get_file_as_string("res://pruebas/partidas/0.16.0.txt"))
	Principal.campana.presupuesto = 340000
	Principal.en_base = true
	juego = (load("res://juego/principal.tscn") as PackedScene).instantiate()
	root.add_child(juego)
	await espera(12)
	for foto in a.slice(1):
		await call(foto)
		await espera(10)
		root.get_texture().get_image().save_png("%s/%s.png" % [a[0], foto])
	quit()


func deposito() -> void:
	var c := Principal.campana
	for id: StringName in [&"kit_limpieza", &"kit_limpieza", &"venda", &"racion", &"estuche_optica", &"caja_herramientas", &"mochila_ligera"]:
		c.comprar(id)
	c.deposito.ordenar()
	juego.base.ir(&"personaje", &"equipamiento")
	juego.base.elegido = c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"kit_limpieza")[0]


func arrastre() -> void:
	var b := juego.base
	b.ir(&"personaje", &"equipamiento")
	b.corrido[&"equipo"] = 900.0
	await espera()
	var o: Objeto = Principal.campana.deposito.objetos[0]
	b._agarrado = o
	b._moviendo = true
	b._agarre = Vector2.ONE * 30
	for z: Array in b._zonas:
		if z[0] == juego.inventario.chaleco:
			b._donde = (z[1] as Vector2) + Vector2(3.5, 0.5) * b._celda
	b.elegido = o


func filas() -> void:
	juego.base._moviendo = false
	juego.base._agarrado = null
	juego.base.ir(&"personaje", &"equipamiento")
	juego.base.corrido[&"deposito"] = 99999.0


func estuche() -> void:
	var c := Principal.campana
	juego.base.ir(&"personaje", &"equipamiento")
	var e: Objeto = c.deposito.objetos.filter(func(o: Objeto) -> bool: return o.id == &"estuche_optica")[0]
	for id: StringName in [&"telemetro_3000", &"telemetro_2000", &"telemetro_500", &"mira_636", &"mira_525"]:
		e.dentro.guardar(Objeto.nuevo(id))
	juego.base.abierta = e


func salida() -> void:
	var b := juego.base
	var inv := juego.inventario
	b.ir(&"entrada")
	Principal.campana.operacion = &"infiltrar"
	inv.mochila.objetos.clear()
	inv.nocturnas.objetos.clear()
	Principal.campana.deposito.objetos = Principal.campana.deposito.objetos.filter(func(o: Objeto) -> bool: return not o.id in [&"botella", &"agua", &"pila"])
	b._tocar(&"desplegar")


func listo() -> void:
	juego.base._tocar(&"equipar_faltas")
	juego.base._tocar(&"comprar_faltas")


func tienda() -> void:
	juego.base.ir(&"suministros")


func ficha() -> void:
	juego.base.ir(&"suministros")
	juego.base._tocar(&"articulo_estuche_optica")


# --- Bloque 3 -------------------------------------------------------------------------------------

func personaje() -> void:
	juego.base.ir(&"personaje", &"rapido")
	Principal.campana.vestuario.puesto.merge({&"bajo_casco": &"nada_bajo", &"accesorio": &"gafas_tiro", &"collar": &"collar_cuentas", &"medallon": &"placa_acero_id", &"bufanda": &"bufanda_arena"}, true)
	juego.base.vestir()
	await espera(30)


func medallon() -> void:
	juego.base.abrir_cuadro(&"medallon")
	juego.base.ver_todo = true
	juego.base._ropa().puesto[&"bufanda"] = &"sin_bufanda"
	juego.base._ropa().puesto[&"bajo_casco"] = &"pasamontanas"
	juego.base.vestir()
	await espera(40)


func equipo() -> void:
	juego.base.cerrar_cuadro()
	juego.base.ir(&"personaje", &"equipamiento")
	await espera()
	juego.base.ver(juego.inventario.torso)


func equipo_mochila() -> void:
	juego.base.ver(juego.inventario.espaldar)


func equipo_pesado() -> void:
	var c := Principal.campana
	c.comprar(&"blindado_asalto")
	c.comprar(&"mochila_cuadrada")
	for o: Objeto in c.deposito.objetos.duplicate():
		if o.id in [&"blindado_asalto", &"mochila_cuadrada"]:
			juego.base.equipar(o)
	juego.base.ver(juego.inventario.torso)


func tienda_armas() -> void:
	juego.base.ir(&"suministros")
	juego.base.categoria = &"subfusil"
	Principal.campana.favoritos.append(&"subfusil_45")
	Principal.campana.vitrina.append(&"subfusil")


func tienda_chalecos() -> void:
	juego.base.categoria = &"chalecos"
	juego.base.condicion = &"seminuevo"


func tienda_oidos() -> void:
	juego.base.categoria = &"auriculares"


func tienda_mascaras() -> void:
	juego.base.ir(&"suministros")
	juego.base.categoria = &"mascaras"


func tienda_mochilas() -> void:
	juego.base.categoria = &"mochilas"


func ficha_chaleco() -> void:
	juego.base.articulo = &"blindado_asalto"
	juego.base.modal = &"ficha"


func tienda_farmacos() -> void:
	juego.base.ir(&"suministros")
	juego.base.categoria = &"farmacos"


func tienda_medicina() -> void:
	juego.base.ir(&"suministros")
	juego.base.categoria = &"g_medicina"


func ficha_inyector() -> void:
	juego.base.ir(&"suministros")
	juego.base.articulo = &"inyector_fuerza"
	juego.base.modal = &"ficha"


func ficha_botiquin() -> void:
	juego.base.ir(&"suministros")
	juego.base.articulo = &"botiquin"
	juego.base.modal = &"ficha"
