class_name TerrenoDatos
extends Resource
## Alturas del valle en una cuadrícula. La malla que se ve y la que choca salen de aquí.

const CELDA := 16.0             ## metros entre puntos
const LADO := 256               ## celdas de oeste a este: 256 x 16 = 4096 m
const LARGO := 400              ## celdas de norte a sur: 6400 m. El valle sigue hacia el sur
const MITAD := LADO * CELDA * 0.5
const CELDAS_TROZO := 16        ## cada trozo mide 256 m
const TROZOS := LADO / CELDAS_TROZO
const TROZOS_LARGO := LARGO / CELDAS_TROZO
const SUR := LARGO * CELDA - MITAD   ## hasta dónde llega el valle por el sur

@export var alturas := PackedFloat32Array()


func en(ix: int, iz: int) -> float:
	return alturas[clampi(iz, 0, LARGO) * (LADO + 1) + clampi(ix, 0, LADO)]


func punto(ix: int, iz: int) -> Vector3:
	return Vector3(ix * CELDA - MITAD, en(ix, iz), iz * CELDA - MITAD)


## Altura exacta sobre los mismos dos triángulos que se dibujan en cada celda.
func altura(x: float, z: float) -> float:
	var gx := clampf((x + MITAD) / CELDA, 0.0, LADO - 0.0001)
	var gz := clampf((z + MITAD) / CELDA, 0.0, LARGO - 0.0001)
	var ix := int(gx)
	var iz := int(gz)
	var fx := gx - ix
	var fz := gz - iz
	var a := en(ix, iz)
	var b := en(ix + 1, iz)
	var c := en(ix, iz + 1)
	var d := en(ix + 1, iz + 1)
	if fx + fz <= 1.0:
		return a + (b - a) * fx + (c - a) * fz
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)
