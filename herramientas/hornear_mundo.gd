extends SceneTree
## Crea el valle y lo guarda en mundo/. Solo hace falta correrlo si cambias la forma del terreno:
##   godot --headless --path . -s herramientas/hornear_mundo.gd
## Cada trozo de 256 m es un archivo aparte: así, cuando el mundo crezca, se podrán
## cargar solo los trozos cercanos sin rehacer nada.

const D := preload("res://juego/terreno_datos.gd")
const SEMILLA := 2026

var ruido_suave := FastNoiseLite.new()
var ruido_sierra := FastNoiseLite.new()
var ruido_lomas := FastNoiseLite.new()
var ruido_quebradas := FastNoiseLite.new()


func _init() -> void:
	ruido_suave.seed = SEMILLA
	ruido_suave.frequency = 1.0 / 420.0
	ruido_sierra.seed = SEMILLA + 1
	ruido_sierra.frequency = 1.0 / 900.0
	ruido_sierra.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ruido_sierra.fractal_octaves = 5
	ruido_lomas.seed = SEMILLA + 2
	ruido_lomas.frequency = 1.0 / 230.0
	ruido_lomas.fractal_octaves = 3

	ruido_quebradas.seed = SEMILLA + 3
	ruido_quebradas.frequency = 1.0 / 260.0
	ruido_quebradas.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ruido_quebradas.fractal_octaves = 3

	var datos := D.new()
	datos.alturas.resize((D.LADO + 1) * (D.LARGO + 1))
	for iz in D.LARGO + 1:
		for ix in D.LADO + 1:
			var x := ix * D.CELDA - D.MITAD
			var z := iz * D.CELDA - D.MITAD
			datos.alturas[iz * (D.LADO + 1) + ix] = forma(x, z)
	DirAccess.make_dir_recursive_absolute("res://mundo/trozos")
	ResourceSaver.save(datos, "res://mundo/alturas.res", ResourceSaver.FLAG_COMPRESS)

	for tz in D.TROZOS_LARGO:
		for tx in D.TROZOS:
			ResourceSaver.save(malla_trozo(datos, tx, tz),
				"res://mundo/trozos/t_%d_%d.res" % [tx, tz], ResourceSaver.FLAG_COMPRESS)
	print("Valle listo: ", D.TROZOS * D.TROZOS_LARGO, " trozos")
	quit()


## Por dónde pasa el fondo del valle (un cauce seco que serpentea de norte a sur).
static func eje(z: float) -> float:
	return 130.0 * sin(z / 520.0) + 60.0 * sin(z / 210.0 + 1.0)


func forma(x: float, z: float) -> float:
	var lejos := absf(x - eje(z))
	var suave := ruido_suave.get_noise_2d(x, z)
	var h := 10.0 + suave * 9.0
	# Lomas bajas a los lados del cauce
	h += maxf(0.0, ruido_lomas.get_noise_2d(x, z)) * 26.0 * smoothstep(90.0, 320.0, lejos)
	# Sierra: cierra el valle por los cuatro costados
	var pared := smoothstep(420.0, 1500.0, lejos)
	pared = maxf(pared, (smoothstep(1500.0, 2048.0, -z) if z < 0.0 else smoothstep(D.SUR - 548.0, D.SUR, z)) * 0.8)
	h += pared * (260.0 + 330.0 * (ruido_sierra.get_noise_2d(x, z) * 0.5 + 0.5))
	# Barrancos en las laderas, lejos del fondo donde se dispara
	h += smoothstep(480.0, 760.0, lejos) * 46.0 * ruido_quebradas.get_noise_2d(x, z)
	# Cauce seco
	h -= 6.0 * exp(-pow(lejos / 26.0, 2.0))
	# El Mirador: una meseta donde empieza la partida
	var r := Vector2(x, z - 1100.0).length()
	# El borde baja parejo desde el inicio, para que la propia meseta no tape los blancos cercanos
	h = lerpf(h, 74.0, 1.0 - clampf((r - 22.0) / 165.0, 0.0, 1.0))
	return h


## Malla con vértices compartidos y normales suaves: el suelo se ve continuo, sin caras marcadas.
func malla_trozo(datos: D, tx: int, tz: int) -> ArrayMesh:
	var origen := Vector3((tx + 0.5) * 256.0 - D.MITAD, 0, (tz + 0.5) * 256.0 - D.MITAD)
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	var indices := PackedInt32Array()
	var n := D.CELDAS_TROZO + 1
	for j in n:
		for i in n:
			var ix := tx * D.CELDAS_TROZO + i
			var iz := tz * D.CELDAS_TROZO + j
			var p := datos.punto(ix, iz)
			var normal := Vector3(datos.en(ix - 1, iz) - datos.en(ix + 1, iz), 2.0 * D.CELDA,
				datos.en(ix, iz - 1) - datos.en(ix, iz + 1)).normalized()
			puntos.append(p - origen)
			normales.append(normal)
			colores.append(color_de(p, normal))
			if i < n - 1 and j < n - 1:
				var a := j * n + i
				indices.append_array(PackedInt32Array([a, a + 1, a + n, a + 1, a + n + 1, a + n]))
	var partes := []
	partes.resize(Mesh.ARRAY_MAX)
	partes[Mesh.ARRAY_VERTEX] = puntos
	partes[Mesh.ARRAY_NORMAL] = normales
	partes[Mesh.ARRAY_COLOR] = colores
	partes[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	return malla


func color_de(p: Vector3, normal: Vector3) -> Color:
	var arena := Color("c7a57b")
	var ocre := Color("ab8762")
	var roca := Color("7d6a59")
	var cumbre := Color("e8dccb")
	var verde := Color("9b9468")
	var lejos := absf(p.x - eje(p.z))
	var color := arena.lerp(ocre, smoothstep(20.0, 150.0, p.y))
	color = verde.lerp(color, clampf(smoothstep(30.0, 150.0, lejos) + smoothstep(18.0, 40.0, p.y), 0.35, 1.0))
	color = color.lerp(Color("e6cfa6"), smoothstep(34.0, 12.0, lejos))
	color = color.lerp(roca, smoothstep(0.90, 0.70, normal.y))
	color = color.lerp(cumbre, smoothstep(400.0, 470.0, p.y) * smoothstep(0.6, 0.8, normal.y))
	# Manchas grandes y suaves, para que el suelo no sea de un solo color
	return color * (1.0 + 0.10 * ruido_lomas.get_noise_2d(p.x * 1.7 + 500.0, p.z * 1.7))
