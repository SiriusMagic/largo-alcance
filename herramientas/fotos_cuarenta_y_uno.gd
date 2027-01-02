extends "res://herramientas/fotos_treinta_y_ocho_uno.gd"
## Capturas de la 0.41.0: motos, 4x4 y drones.
##   xvfb-run -a -s "-screen 0 2600x1300x24" godot --path . --resolution 2576x1159 --fixed-fps 10 -s herramientas/fotos_cuarenta_y_uno.gd -- <toma> ...


## Los modelos solos, con gente encima, contra un fondo liso.
func toma_modelos() -> void:
	_estudio()
	var piso := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(40, 40)
	piso.mesh = p
	piso.material_override = Colores.liso(Color("8d8672"), 0.95)
	_mundo.add_child(piso)
	_cam.fov = 30.0
	var cuadros: Array = []
	for clase: StringName in [&"cuatro", &"moto"]:
		for como: StringName in [&"vacio", &"guardia", &"enemigo", &"lejos"]:
			cuadros.append([clase, como])
	var hoja := Image.create(800 * 4, 560 * 4, false, Image.FORMAT_RGB8)
	for i in cuadros.size():
		var clase: StringName = cuadros[i][0]
		var n := Node3D.new()
		_mundo.add_child(n)
		if cuadros[i][1] == &"lejos":
			var l := MeshInstance3D.new()
			l.mesh = Chapas.lejana(clase, i)
			n.add_child(l)
		else:
			Chapas.hacer(clase, n, i)
		var lista: Array = Camioneta.FICHAS[clase].asientos
		for k in lista.size():
			if cuadros[i][1] == &"vacio":
				break
			var g: Node3D
			if cuadros[i][1] == &"lejos":
				g = MeshInstance3D.new()
				g.mesh = FiguraGuardia.lejana_sentada(k, false)
			elif cuadros[i][1] == &"guardia":
				var f := FiguraGuardia.new()
				f.variante = k
				f.monta = lista[k][1]
				g = f
			elif k == 0:
				var o := Operador.new()
				o.monta = lista[k][1]
				g = o
			else:
				var e := FiguraEnemigo.new()
				e.tono = FiguraGuardia.TONOS[k]
				e.traje = FiguraEnemigo.ropa_de(e.tono, false, false)
				e.monta = lista[k][1]
				g = e
			n.add_child(g)
			g.transform = Transform3D(Basis(Vector3.UP, lista[k][2]), lista[k][0])
			if g is Muneco:
				for q in 20:
					(g as Muneco).animar(0.0, 0.05)
		for v in 2:
			var r := 1.0 if clase == &"cuatro" else 0.66
			_cam.look_at_from_position([Vector3(-5.2, 2.6, -6.4), Vector3(6.6, 1.9, 3.6)][v] * r, Vector3(0, 0.75 if clase == &"moto" else 0.9, 0))
			for k in 3:
				await process_frame
			var im: Image = await _imagen()
			im.convert(Image.FORMAT_RGB8)
			im.resize(800, 560)
			hoja.blit_rect(im, Rect2i(0, 0, 800, 560), Vector2i(800 * (i % 4), 560 * ((i / 4) * 2 + v)))
		n.free()
	hoja.save_jpg("res://salida/41-modelos.jpg", 0.88)

