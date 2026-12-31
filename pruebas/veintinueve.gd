class_name Veintinueve
extends Veintitres
## Pruebas de la 0.29.0: la cámara corporal.


func _al_campo() -> void:
	await Diecinueve.new(t)._abrir(&"practica")
	juego = t.juego
	Ajustes.primera = true
	Ajustes.corporal = true
	Ajustes.graficos = 1
	juego.clima.fijo = true


## A dónde apunta de verdad el arma que se ve, contra a dónde dice el juego que apuntas: grados.
func _falta() -> float:
	var j := juego.jugador
	return rad_to_deg((-(j.en_mano.nodo_puesto()).global_basis.z).angle_to(j.direccion()))


func corporal() -> void:
	await _al_campo()
	var j := juego.jugador
	var c := juego.corporal
	var inv := juego.inventario
	for id: StringName in [&"carabina", &"rifle"]:
		if id == &"carabina":
			inv.colgada.objetos.clear()
			inv.colgada.poner(Objeto.nuevo(&"carabina"), Vector2i.ZERO)
			var larga := inv.cargado(&"larga")
			larga.tiros.clear()
			for i in 30:
				larga.tiros.append(&"ligera")
			juego.vestir()
			juego.empunar(&"larga")
		else:
			juego.empunar(&"rifle")
		await t.esperar(1.2)
		t.revisar(c.activa() and c.visible, "%s: la cámara corporal está puesta" % id)
		# El dedo gira primero el arma y después el cuerpo
		var cuerpo := j.rumbo_del_cuerpo()
		var mira := j.guinada
		j._apuntar_mas(deg_to_rad(6.0), 0.0)
		t.revisar(absf(angle_difference(cuerpo, j.rumbo_del_cuerpo())) < 0.0001 and absf(angle_difference(mira, j.guinada) - deg_to_rad(6.0)) < 0.0001, "6° de dedo giran el arma y no el cuerpo")
		j._apuntar_mas(deg_to_rad(6.0), 0.0)
		t.revisar(absf(rad_to_deg(angle_difference(cuerpo, j.rumbo_del_cuerpo())) - 3.5) < 0.01, "a 12°, el arma va 8,5° por delante y el cuerpo giró 3,5°")
		await t.cuadros(2)
		var antes := j.guinada
		var iba := c.suelto.x
		await t.esperar(1.5)
		t.revisar(absf(c.suelto.x) < 0.003 and iba > 0.05 and absf(angle_difference(antes, j.guinada)) < 0.00001, "quieto, el cuerpo la alcanza sin mover la puntería")
		t.revisar(_falta() < 1.0, "el arma que se ve apunta a donde apuntas (%.2f° de respiración)" % _falta())
		# El tiro sale de la boca del arma y por su eje, no del centro
		j.cabeceo = -0.12
		j._apuntar_mas(deg_to_rad(8.0), deg_to_rad(3.0))
		await t.esperar(0.02)
		var boca := j.en_mano.boca()
		var eje := -(j.en_mano.nodo_puesto()).global_basis.z
		var centro := -j.camara_activa().global_basis.z
		t.revisar(rad_to_deg(eje.angle_to(centro)) > 6.0, "con el arma %.1f° fuera del centro de la pantalla" % rad_to_deg(eje.angle_to(centro)))
		if id == &"rifle":
			var bala: Bala = null
			juego.recarga = 0.0
			juego.disparar(true)
			for n in juego.get_children():
				if n is Bala:
					bala = n
			t.revisar(bala != null and bala.origen.distance_to(boca) < 0.05, "la bala nace en la boca del cañón (a %.0f mm)" % (bala.origen.distance_to(boca) * 1000.0))
			t.revisar(rad_to_deg(bala.velocidad.angle_to(eje)) < 1.2, "y sale por el eje del arma (%.2f°)" % rad_to_deg(bala.velocidad.angle_to(eje)))
		else:
			t.revisar(rad_to_deg(j.rumbo_del_arma().angle_to(eje)) < 0.01 and juego._boca_libre().distance_to(boca) < 0.001, "el tiro usa la boca y el eje del arma")
			t.revisar(juego.abertura() < 0.011, "y casi sin azar: %.2f°" % rad_to_deg(juego.abertura()))
			await t.esperar(2.0)
			var sube := j.en_mano.nodo_puesto().global_basis.z
			var camara := j.camara_activa().global_basis.z
			juego.recarga = 0.0
			var quedan := inv.cargado(&"larga").balas
			juego.disparar_apoyo(true)
			await t.esperar(0.02)
			t.revisar(inv.cargado(&"larga").balas == quedan - 1, "disparó")
			var salta := rad_to_deg(sube.angle_to(j.en_mano.nodo_puesto().global_basis.z))
			var vista := rad_to_deg(camara.angle_to(j.camara_activa().global_basis.z))
			t.revisar(salta > vista * 1.5, "el retroceso sube el arma (%.2f°) más que la vista (%.2f°)" % [salta, vista])
		await t.esperar(1.5)
	# Con el arma en la cara, casi sin margen, y las miras en línea con el ojo
	juego.empunar(&"larga")
	await t.esperar(1.2)
	juego.apuntar(true)
	await t.esperar(1.0)
	j._apuntar_mas(deg_to_rad(5.0), 0.0)
	t.revisar(rad_to_deg(c.suelto.x) < 1.6, "con el arma en la cara el margen baja a %.1f°" % rad_to_deg(c.suelto.x))
	await t.cuadros(3)
	var arma := j.en_mano.nodo_puesto()
	var alza: float = j.en_mano._armas[&"larga"].agarre.alza
	var a := arma.global_transform * Vector3(0, alza, 0.05)
	var b := arma.global_transform * Vector3(0, alza, -0.40)
	var ojo := j.camara_activa().global_position
	t.revisar(ojo.direction_to(a).angle_to(ojo.direction_to(b)) < 0.02, "y las miras siguen en línea con el ojo (%.2f°)" % rad_to_deg(ojo.direction_to(a).angle_to(ojo.direction_to(b))))
	juego.apuntar(false)
	await t.esperar(0.8)
	# La curva: lo que marca el Hud cae donde se ve la cosa
	var k := c.curva
	var medio := c.size * 0.5
	var peor := 0.0
	for p: Vector2 in [medio, medio + Vector2(300, 0), medio + Vector2(-500, 200), c.size * 0.98, Vector2(40, 40), Vector2(c.size.x - 30, 200)]:
		var q := c.curvar(p)
		var d := (q - medio) / medio.length()
		peor = maxf(peor, (medio + d * Corporal._estira(d.length(), k) * medio.length()).distance_to(p))
	t.revisar(k > 0.3 and peor < 0.5, "las marcas siguen la curva (se apartan %.2f px)" % peor)
	t.revisar(c.curvar(c.size).distance_to(c.size) < 0.5 and c.curvar(medio) == medio, "las esquinas y el centro quedan en su sitio")
	# Va debajo de los botones, de la mira y de los visores
	t.revisar(c.get_index() < juego.gafas.get_index() and c.get_index() < juego.hud.get_index() and c.get_index() > juego.lluvia.get_index(), "la curva no toca los botones")
	# En la mira de aumento, todo como siempre
	juego.empunar(&"rifle")
	await t.esperar(1.2)
	var hacia := j.direccion()
	juego.apuntar(true)
	await t.esperar(0.8)
	t.revisar(not c.activa() and not c.visible and j.direccion().angle_to(hacia) < 0.0001, "al abrir la mira de aumento se ve como siempre y no cambia a dónde apuntas")
	juego.apuntar(false)
	await t.esperar(0.6)
	# Con BAJA no se copia la pantalla ni se curva
	Ajustes.graficos = 0
	await t.cuadros(3)
	t.revisar(c.curva == 0.0 and not c._copia.visible and c.visible, "en BAJA solo se oscurecen las esquinas")
	Ajustes.graficos = 1
	# En tercera persona o apagada, nada cambia
	Ajustes.primera = false
	await t.esperar(0.1)
	t.revisar(not c.activa() and c.suelto == Vector2.ZERO, "en tercera persona no entra")
	Ajustes.primera = true
	Ajustes.corporal = false
	await t.esperar(0.1)
	t.revisar(not c.visible and j.rumbo_del_cuerpo() == j.guinada, "apagada, todo como antes")
	# Solo en el campo de tiro
	Ajustes.poner(&"corporal", true, &"campo")
	t.revisar(Ajustes.en(&"corporal") == true and Ajustes.valor(&"corporal") == false and Ajustes.valor(&"corporal", &"operaciones") == false, "se puede encender solo para el campo de tiro")
	Ajustes.por_modo.clear()
	Ajustes.corporal = false
