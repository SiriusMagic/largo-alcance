extends "res://herramientas/fotos_treinta_y_seis.gd"
## Capturas de la 0.37.0: el anemómetro de mano y los kilos.


func toma_anemo() -> void:
	await _en(-161, 238, ALDEA)
	juego.inventario.guardar(Objeto.nuevo(&"anemometro"))
	var v := juego.clima.viento()
	juego.jugador.guinada = atan2(v.x, v.z)
	juego.jugador.cabeceo = -0.05
	juego.anemometro.alternar()
	await esperar(5.0)
	await guardar("37-anemo")
	juego.poner_hora(22.0)
	juego.campana.minutos = 22 * 60
	await esperar(1.0)
	await guardar("37-anemo-noche")


func toma_rueda() -> void:
	await _en(-161, 238, ALDEA)
	juego.inventario.guardar(Objeto.nuevo(&"anemometro"))
	juego.hud.abrir_rueda(&"herramientas")
	await esperar(0.6)
	await guardar("37-rueda")


## El paquete más pesado, en la mochila y en la barra.
func toma_kilos() -> void:
	await _en(-161, 238, ALDEA)
	juego.inventario.espaldar.objetos.clear()
	juego.inventario.espaldar.poner(Objeto.nuevo(&"mochila_expedicion"), Vector2i.ZERO)
	juego.inventario.ajustar_chaleco()
	for i in 9:
		juego.inventario.guardar(Objeto.nuevo(&"placa_acero"))
	juego._al_tocar(&"mochila")
	await esperar(1.0)
	await guardar("37-mochila")
