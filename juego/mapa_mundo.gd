class_name MapaMundo
extends RefCounted
## El mapa del mundo de OPERACIONES. Viene dentro del juego: no pide internet. La imagen es de Natural Earth, de dominio público, y se hace
## con herramientas/hacer_mapa_mundo.py. Aquí está dónde se mira, cuánto se acerca y dónde cae cada misión; quien lo dibuja le pasa su lienzo.
## Las medidas van en `u, v`: de 0 a 1 de oeste a este y de norte a sur, como la imagen.

const CERCA := 27000.0                    ## píxeles de ancho del mundo entero a lo más cerca
const AL_ABRIR := 1.78                    ## cuántas pantallas mide el mundo al abrirlo
const JUNTAS := 74.0                      ## píxeles entre dos pines para que se vean por separado
const VIAJE := 0.85
## Los dos sectores donde se juega traen su propia imagen, con más detalle: oeste, norte, este, sur
const DETALLES: Array = [["res://fondos/mapa_afganistan.webp", 50.0, 46.0, 86.0, 22.0], ["res://fondos/mapa_amazonas.webp", -80.0, 10.0, -44.0, -14.0]]

var pantalla := Vector2(2400, 1080)
var libre := 0.0                          ## lo que tapa el informe a la derecha
var centro := Vector2(0.5, 0.5)           ## qué punto del mundo está en el medio de la pantalla
var ancho := 2400.0                       ## píxeles que mide el mundo entero
var _viaje := {}
var _mundo: Texture2D
var _detalles: Array = []
var _costas: ArrayMesh
var _fronteras: ArrayMesh


static func punto(lat: float, lon: float) -> Vector2:
	return Vector2((lon + 180.0) / 360.0, (90.0 - lat) / 180.0)


static func de(cual: StringName) -> Vector2:
	var l: Array = Operaciones.LUGARES[cual]
	return punto(l[0], l[1])


func cargar() -> void:
	if _mundo != null:
		return
	_mundo = load("res://fondos/mapa_mundo.webp")
	for d: Array in DETALLES:
		var a := punto(d[2], d[1])
		_detalles.append([load(d[0]), Rect2(a, punto(d[4], d[3]) - a)])
	var f := FileAccess.open("res://fondos/mapa_lineas.bin", FileAccess.READ)
	if f == null:
		return
	_costas = _tramos(f)
	_fronteras = _tramos(f)


## Van aparte de la imagen: así las costas y las fronteras siguen finas a cualquier distancia.
static func _tramos(f: FileAccess) -> ArrayMesh:
	var n := f.get_32()
	var datos: Array = []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 8).to_vector2_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, datos, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return m


# --- Mirar --------------------------------------------------------------------------------------

func lejos() -> float:
	return maxf(pantalla.x, pantalla.y * 2.0)


func escala() -> Vector2:
	return Vector2(ancho, ancho * 0.5)


func a_pantalla(uv: Vector2) -> Vector2:
	return (uv - centro) * escala() + pantalla * 0.5


func a_mundo(p: Vector2) -> Vector2:
	return (p - pantalla * 0.5) / escala() + centro


## Nunca se ve más allá del borde del mapa.
func limitar() -> void:
	ancho = clampf(ancho, lejos(), CERCA)
	var medio := pantalla * 0.5 / escala()
	centro = centro.clamp(medio, Vector2.ONE - medio)


func medir(tam: Vector2, tapa: float) -> void:
	libre = tapa
	if tam != pantalla:
		pantalla = tam
		limitar()


func mover(va: Vector2) -> void:
	_viaje = {}
	centro -= va / escala()
	limitar()


## Acerca o aleja sin que se corra lo que está debajo de `p`.
func acercar(veces: float, p: Vector2) -> void:
	_viaje = {}
	var bajo := a_mundo(p)
	ancho = clampf(ancho * veces, lejos(), CERCA)
	centro = bajo - (p - pantalla * 0.5) / escala()
	limitar()


## Deja ese punto en el medio de lo que no tapa el informe.
func _centro_para(uv: Vector2, a: float) -> Vector2:
	return uv + Vector2(libre * 0.5, 0) / Vector2(a, a * 0.5)


func poner(uv: Vector2, a: float) -> void:
	_viaje = {}
	ancho = clampf(a, lejos(), CERCA)
	centro = _centro_para(uv, ancho)
	limitar()


func ir(uv: Vector2, a: float) -> void:
	a = clampf(a, lejos(), CERCA)
	_viaje = {"de": centro, "a": _centro_para(uv, a), "ancho": ancho, "hasta": a, "t": 0.0}


func viajando() -> bool:
	return not _viaje.is_empty()


func avanzar(delta: float) -> void:
	if _viaje.is_empty():
		return
	_viaje.t = minf(1.0, _viaje.t + delta / VIAJE)
	var t := smoothstep(0.0, 1.0, _viaje.t as float)
	# De un sector al otro se aleja un poco a mitad de camino
	var salto := clampf((_viaje.de as Vector2).distance_to(_viaje.a) * 5.0 - 0.25, 0.0, 1.0)
	ancho = exp(lerpf(log(_viaje.ancho), log(_viaje.hasta), t)) * (1.0 - 0.45 * salto * sin(PI * t))
	centro = (_viaje.de as Vector2).lerp(_viaje.a, t)
	limitar()
	if _viaje.t >= 1.0:
		_viaje = {}


func zoom() -> float:
	return ancho / lejos()


# --- Pines ---------------------------------------------------------------------------------------

## Los pines como se ven ahora: la elegida va sola y las que caen muy juntas se juntan en uno con su número.
## Cada uno: {"p": en pantalla, "ids": las misiones, "uv": su lugar}
func pines(elegida: StringName) -> Array:
	var suya := a_pantalla(de(elegida))
	var grupos: Array = []
	for id: StringName in Operaciones.LISTA:
		if id == elegida:
			continue
		var p := a_pantalla(de(id))
		var g: Variant = null
		for otro: Dictionary in grupos:
			if p.distance_to(otro.p) < JUNTAS:
				g = otro
				break
		if g == null:
			grupos.append({"p": p, "ids": [id], "uv": de(id)})
		else:
			g.ids.append(id)
			var n: int = g.ids.size()
			g.uv = ((g.uv as Vector2) * (n - 1) + de(id)) / n
			g.p = a_pantalla(g.uv)
	# Los que quedarían debajo de la elegida se corren a un lado, siempre al mismo
	for g: Dictionary in grupos:
		var va: Vector2 = g.p - suya
		if va.length() < JUNTAS:
			g.p = suya + (va.normalized() if va.length() > 1.0 else Vector2(-0.8, 0.6)) * JUNTAS
	for i in grupos.size():
		for k in i:
			var va: Vector2 = grupos[i].p - grupos[k].p
			if va.length() < 52.0:
				grupos[i].p = grupos[k].p + (va.normalized() if va.length() > 1.0 else Vector2(1, 0)) * 52.0
	return grupos


## Cuánto hay que acercar para que esas misiones, y la elegida, se separen.
func ancho_para(ids: Array) -> float:
	var menor := INF
	for i in ids.size():
		for k in i:
			menor = minf(menor, ((de(ids[i]) - de(ids[k])) * Vector2(1.0, 0.5)).length())
	return clampf(JUNTAS * 1.7 / menor, lejos(), CERCA) if menor < INF else ancho


# --- Dibujo --------------------------------------------------------------------------------------

func dibujar(d: CanvasItem) -> void:
	cargar()
	var esquina := a_pantalla(Vector2.ZERO)
	d.draw_rect(Rect2(Vector2.ZERO, pantalla), Color(0.043, 0.055, 0.06))
	d.draw_texture_rect(_mundo, Rect2(esquina, escala()), false)
	for k: Array in _detalles:
		var r: Rect2 = k[1]
		var caja := Rect2(a_pantalla(r.position), r.size * escala())
		if caja.intersects(Rect2(Vector2.ZERO, pantalla)):
			d.draw_texture_rect(k[0], caja, false, Color(1, 1, 1, smoothstep(1.2, 2.4, zoom())))
	# La cuadrícula: cada 20 grados, y cada 5 cuando se acerca
	var cada := 20.0 if zoom() < 3.2 else 5.0
	var de_lon := floorf((a_mundo(Vector2.ZERO).x * 360.0 - 180.0) / cada) * cada
	while true:
		de_lon += cada
		var x := a_pantalla(punto(0, de_lon)).x
		if x > pantalla.x or de_lon > 180.0:
			break
		d.draw_line(Vector2(x, 0), Vector2(x, pantalla.y), Color(1, 1, 1, 0.055), 1)
	var de_lat := ceilf((90.0 - a_mundo(Vector2.ZERO).y * 180.0) / cada) * cada
	while true:
		de_lat -= cada
		var y := a_pantalla(punto(de_lat, 0)).y
		if y > pantalla.y or de_lat < -90.0:
			break
		d.draw_line(Vector2(0, y), Vector2(pantalla.x, y), Color(1, 1, 1, 0.055), 1)
	if _costas != null:
		var lugar := Transform2D(0.0, escala(), 0.0, esquina)
		d.draw_mesh(_costas, null, lugar, Color(0.82, 0.86, 0.86, 0.62))
		d.draw_mesh(_fronteras, null, lugar, Color(0.80, 0.84, 0.84, 0.34))
