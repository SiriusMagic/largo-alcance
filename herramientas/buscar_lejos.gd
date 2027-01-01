extends SceneTree
## Busca desde dónde se ve cada puesto del territorio abierto a 1.400-1.800 m: llano, lejos de otros puestos y con el terreno despejado.
##   godot --headless --path . -s herramientas/buscar_lejos.gd
func _init() -> void:
	var t := Abierto.datos().terreno
	for s: Array in Abierto.SITIOS:
		var c: Vector2 = s[2]
		var lista: Array = []
		for k in 180:
			for d in range(1400, 1801, 20):
				var p := c + Vector2.from_angle(TAU * k / 180.0) * d
				if maxf(absf(p.x), absf(p.y)) > 1170.0 or Abierto.al_camino(p.x, p.y) < 12.0:
					continue
				var y := t.altura(p.x, p.y)
				var lomo := 0.0
				for q in 8:
					var b := p + Vector2.from_angle(TAU * q / 8.0) * 4.0
					lomo = maxf(lomo, absf(t.altura(b.x, b.y) - y))
				if lomo > 1.7 or Abierto.SITIOS.any(func(o: Array) -> bool: return p.distance_to(o[2]) < (o[3] as float) + 130.0):
					continue
				var ve := 0
				var holgura := INF
				for q in 9:
					var a := c + (Vector2.ZERO if q == 8 else Vector2.from_angle(TAU * q / 8.0) * (s[3] as float) * 0.6)
					var de := Vector3(p.x, y + 2.0, p.y)
					var va := Vector3(a.x, t.altura(a.x, a.y) + 1.2, a.y)
					var n := int(de.distance_to(va) / 8.0)
					var libre := true
					for i in range(1, n):
						var w := de.lerp(va, float(i) / n)
						if t.altura(w.x, w.z) > w.y:
							libre = false
							break
					if libre:
						ve += 1
				if ve >= 4:
					lista.append([ve * 10.0 - lomo * 8.0, p.round(), d, roundi(y - t.altura(c.x, c.y)), ve, snappedf(lomo, 0.1)])
		lista.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print(s[0], " n=", lista.size(), " ", lista.slice(0, 6))
	quit()
