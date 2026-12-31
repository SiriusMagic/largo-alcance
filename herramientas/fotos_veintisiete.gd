extends "res://herramientas/fotos_diecinueve.gd"
## Capturas de la 0.27.0: las ruinas, el bípode en la repisa, el cañón tapado y el mapa de operaciones.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 1288x580 --fixed-fps 10 -s herramientas/fotos_veintisiete.gd -- <toma> ...


func _llega(op: StringName, hora := 10 * 60) -> void:
	await llegar(op, 38.0, 700.0, hora)
	Ajustes.primera = true
	if is_instance_valid(juego.insercion):
		juego.insercion.tiempo = 99.0
	await esperar(1.0)


func ruina(i: int) -> Ruina:
	return juego.mundo.ruinas[i]


## La cámara suelta, alrededor de una ruina: afuera de frente, de costado, atrás, adentro y desde lejos.
func _alrededor(r: Ruina, nombre: String) -> void:
	juego.hud.hide()
	if is_instance_valid(juego.escuadra):
		juego.escuadra.hide()
	soltar_ojo()
	var w := r.medio.x
	for v: Array in [["frente", Vector3(w + 3.5, 2.6, 8.5), Vector3(0, 1.4, 0)], ["atras", Vector3(-w - 3.0, 3.4, -9.0), Vector3(0, 1.4, 0)], ["adentro", Vector3(w * 0.5 if w > 3 else 0.6, 1.55, -1.75), Vector3(w * 0.5 if w > 3 else 0.0, 1.25, 2.0)], ["techo", Vector3(1.2, 0.8, 1.2), Vector3(-0.2, 3.0, -0.9)], ["lejos", Vector3(12, 6, 34), Vector3(0, 1.5, 0)]]:
		mirar(r.to_global(v[1]), r.to_global(v[2]))
		await esperar(0.4)
		await guardar("27r-%s-%s" % [nombre, v[0]])


func toma_ruinas() -> void:
	await _llega(&"despejar")
	juego.clima.poner(Clima.Cielo.DESPEJADO)
	for par: Array in [[0, "torre"], [1, "doble"], [2, "cuarto"], [12, "muro"]]:
		await _alrededor(ruina(par[0]), par[1])


func toma_caserio() -> void:
	await _llega(&"despejar")
	juego.hud.hide()
	soltar_ojo()
	for v: Array in [["a", Vector3(222, 40, 215), Vector3(222, 10, 130)], ["b", Vector3(160, 22, 160), Vector3(225, 12, 125)]]:
		mirar(v[1], v[2])
		await esperar(0.4)
		await guardar("27c-%s" % v[0])


func toma_nieve() -> void:
	await _llega(&"nieve_puesto")
	await _alrededor(ruina(1), "nieve")


func toma_selva() -> void:
	await _llega(&"selva_rio")
	await _alrededor(ruina(0), "selva")


## Detrás del boquete de esa ruina, a `hondo` metros, mirando a ese punto del mapa.
func puesto(t: Ruina.Tronera, hondo: float, post: int, mira: Vector2, sube := 1.2) -> void:
	var j := juego.jugador
	j.global_position = t.centro + Vector3(-t.sale.x, 0, -t.sale.y) * hondo + Vector3(0, 0.05, 0)
	j.velocity = Vector3.ZERO
	j.postura = post
	await esperar(0.7)
	j.mirar_a(Vector3(mira.x, juego.mundo.altura(mira.x, mira.y) + sube, mira.y))


func toma_puesto() -> void:
	await _llega(&"despejar", 8 * 60)
	if is_instance_valid(juego.escuadra):
		juego.escuadra.hide()
	var t := ruina(3).troneras[0]
	await puesto(t, 2.2, 0, Vector2(222, 135), 3.0)
	await esperar(0.6)
	await guardar("27p-1-de-pie")
	await puesto(t, 1.35, 1, Vector2(222, 135), 3.0)
	await esperar(0.8)
	await guardar("27p-2-agachado")
	juego._cambiar_vista(Jugador.Vista.MIRA)
	await esperar(1.4)
	await guardar("27p-3-mira")
	juego.jugador.cabeceo = -0.09
	await esperar(0.6)
	await guardar("27p-4-bloqueado")
	juego.recarga = 0.0
	juego.disparar()
	await esperar(0.2)
	await guardar("27p-5-tiro-al-muro")
	juego._cambiar_vista(Jugador.Vista.VALLE)
	t = ruina(2).troneras[0]
	await puesto(t, 1.35, 2, Vector2(222, 135), 3.0)
	await esperar(1.0)
	await guardar("27p-6-acostado")
	Ajustes.primera = false
	await esperar(0.8)
	await guardar("27p-7-tercera")
	await puesto(ruina(3).troneras[0], 2.0, 1, Vector2(222, 135), 3.0)
	await esperar(0.8)
	await guardar("27p-8-tercera")
