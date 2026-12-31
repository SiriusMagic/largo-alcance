class_name Muralla
extends StaticBody3D
## Los muros de una casa. Cada tramo sabe de qué está hecho: una bala deja un hueco, puede salir por el otro lado y, con castigo
## suficiente, el pedazo se cae y por ahí se ve, se pasa y se dispara. Son números de juego, iguales para ti y para ellos.

const LADO := 0.55                         ## metros de cada pedazo que se puede caer
const TRAMO := 5.0                         ## los muros largos se arman en tramos de este largo, para rehacer poco

## frena: lo que le quita a la bala un muro de 28 cm. aguanta: puntos por pedazo. hueco: tamaño del agujero.
const TIPOS := {
	&"madera": {"frena": 0.8, "aguanta": 60.0, "polvo": Color(0.52, 0.38, 0.24, 0.75), "hueco": Color("b98d5e"), "resto": Color("6b4c33"), "tam": 0.85, "nombre": "la madera"},
	&"adobe": {"frena": 1.7, "aguanta": 110.0, "polvo": Color(0.80, 0.62, 0.42, 0.80), "hueco": Color("d8ab7c"), "resto": Color("b98658"), "tam": 1.15, "nombre": "el adobe"},
	&"ladrillo": {"frena": 2.4, "aguanta": 170.0, "polvo": Color(0.80, 0.70, 0.62, 0.80), "hueco": Color("c98a68"), "resto": Color("b0664a"), "tam": 1.0, "nombre": "el ladrillo"},
	&"hormigon": {"frena": 4.0, "aguanta": 340.0, "polvo": Color(0.74, 0.73, 0.70, 0.80), "hueco": Color("b9b7b0"), "resto": Color("8f8d87"), "tam": 0.9, "nombre": "el hormigón"},
	&"metal": {"frena": 1.6, "aguanta": 9999.0, "polvo": Color(1.0, 0.82, 0.40, 0.9), "hueco": Color("8b8e90"), "resto": Color("55585a"), "tam": 0.6, "nombre": "el metal"},
	&"saco": {"frena": 60.0, "aguanta": 9999.0, "polvo": Color(0.72, 0.62, 0.44, 0.75), "hueco": Color("a5906a"), "resto": Color("9b8a63"), "tam": 0.7, "nombre": "los sacos"},
	&"vidrio": {"frena": 0.0, "aguanta": 9999.0, "polvo": Color(0.9, 0.9, 0.85, 0.4), "hueco": Color("c9cdc6"), "resto": Color("d9dcd2"), "tam": 0.5, "nombre": "el vidrio"},
	&"tela": {"frena": 0.05, "aguanta": 9999.0, "polvo": Color(0.8, 0.8, 0.78, 0.3), "hueco": Color("6f7b78"), "resto": Color("8fb3ad"), "tam": 0.5, "nombre": "la tela"},
}
const GROSOR := 0.28

## Con cuánta fuerza llega cada bala a una pared, y cuánto castiga el pedazo. [fuerza, castigo]
const BALAS := {&"nueve": [1.0, 9.0], &"cuarenta": [1.1, 12.0], &"perdigon": [0.7, 5.0], &"posta": [1.6, 34.0], &"ligera": [2.0, 14.0], &"ligera_t": [2.0, 14.0], &"ligera_p": [3.0, 15.0], &"c39": [2.2, 16.0],
	&"c308": [3.2, 26.0], &"c308t": [3.2, 26.0], &"c308p": [4.4, 28.0], &"c300": [3.8, 34.0], &"match": [4.3, 45.0], &"trazadora": [4.3, 45.0], &"perforante": [5.6, 48.0], &"c50": [7.5, 115.0]}


class Pano:
	var a: Vector3
	var b: Vector3
	var tipo: StringName
	var material: Material
	var relleno: Material                  ## lo que se ve en el borde roto
	var firme: bool                        ## se agujerea pero no se cae: techos, losas y columnas
	var eje: int                           ## por dónde es delgado
	var u: int
	var v: int
	var nu: int
	var nv: int
	var dano := PackedFloat32Array()
	var formas: Array[CollisionShape3D] = []
	var malla: MeshInstance3D              ## propia desde que pierde el primer pedazo
	var caidos := 0

	func celda(p: Vector3) -> int:
		var i := clampi(int((p[u] - a[u]) / (b[u] - a[u]) * nu), 0, nu - 1)
		var j := clampi(int((p[v] - a[v]) / (b[v] - a[v]) * nv), 0, nv - 1)
		return j * nu + i

	func centro(c: int) -> Vector3:
		var p := (a + b) * 0.5
		p[u] = lerpf(a[u], b[u], (c % nu + 0.5) / nu)
		p[v] = lerpf(a[v], b[v], (c / nu + 0.5) / nv)
		return p

	func viva(i: int, j: int) -> bool:
		return i >= 0 and j >= 0 and i < nu and j < nv and dano[j * nu + i] >= 0.0


static var todas: Array[Muralla] = []

var panos: Array[Pano] = []
var _mallas := {}                          ## material -> MeshInstance3D con los tramos enteros
var puertas_de: CollisionShape3D           ## la hoja de la puerta: se agujerea, pero no se cae


func _enter_tree() -> void:
	todas.append(self)


func _exit_tree() -> void:
	todas.erase(self)


# --- Armar -----------------------------------------------------------------------

## Un muro recto entre dos esquinas. Los que se pueden romper se parten en tramos.
func muro(a: Vector3, b: Vector3, material: Material, tipo: StringName, firme := false, relleno: Material = null) -> void:
	var m := b - a
	var eje := 0 if m.x <= m.y and m.x <= m.z else (2 if m.z <= m.y else 1)
	var partes := 1
	var largo := 0
	if not firme:
		largo = 2 if eje == 0 else 0
		partes = maxi(1, ceili(m[largo] / TRAMO))
	for k in partes:
		var p := Pano.new()
		p.a = a
		p.b = b
		if partes > 1:
			p.a[largo] = lerpf(a[largo], b[largo], float(k) / partes)
			p.b[largo] = lerpf(a[largo], b[largo], (k + 1.0) / partes)
		p.tipo = tipo
		p.material = material
		p.relleno = relleno if relleno != null else material
		p.firme = firme
		p.eje = eje
		p.v = 1 if eje != 1 else 2
		p.u = 0 if eje != 0 else 2
		var medida := p.b - p.a
		p.nu = maxi(1, roundi(medida[p.u] / LADO))
		p.nv = maxi(1, roundi(medida[p.v] / LADO))
		if not firme:
			p.dano.resize(p.nu * p.nv)
		p.formas.append(_caja(p.a, p.b, panos.size()))
		panos.append(p)


func _caja(a: Vector3, b: Vector3, cual: int) -> CollisionShape3D:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = b - a
	forma.shape = caja
	forma.position = (a + b) * 0.5
	forma.set_meta(&"pano", cual)
	add_child(forma)
	return forma


## Algo macizo que solo choca: un mueble, una escalera o unos sacos.
func bulto(medida: Vector3, lugar: Transform3D, tipo: StringName) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida
	forma.shape = caja
	forma.transform = lugar
	forma.set_meta(&"tipo", tipo)
	add_child(forma)


## Junta los tramos enteros en una malla por material.
func dibujar(de: Array = []) -> void:
	var materiales := de
	if materiales.is_empty():
		for p in panos:
			if not p.material in materiales:
				materiales.append(p.material)
	for material: Material in materiales:
		var t := Trazo.new()
		for p in panos:
			if p.material == material and p.malla == null:
				t.caja(p.a, p.b)
		if not _mallas.has(material):
			var nodo := MeshInstance3D.new()
			nodo.material_override = material
			nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(nodo)
			_mallas[material] = nodo
		(_mallas[material] as MeshInstance3D).mesh = t.malla()


## Va juntando caras planas.
class Trazo:
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()

	func cara(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3) -> void:
		var al_reves := (p1 - p0).cross(p2 - p0).dot(n) > 0.0
		for p: Vector3 in ([p0, p2, p1, p0, p3, p2] if al_reves else [p0, p1, p2, p0, p2, p3]):
			puntos.append(p)
			normales.append(n)

	func caja(a: Vector3, b: Vector3) -> void:
		for eje in 3:
			var u := (eje + 1) % 3
			var v := (eje + 2) % 3
			for lado in 2:
				var n := Vector3.ZERO
				n[eje] = 1.0 if lado == 1 else -1.0
				var p := a
				p[eje] = b[eje] if lado == 1 else a[eje]
				var q := p
				q[u] = b[u]
				var r := q
				r[v] = b[v]
				var s := p
				s[v] = b[v]
				cara(p, q, r, s, n)

	func malla() -> ArrayMesh:
		var m := ArrayMesh.new()
		poner(m)
		return m

	func poner(m: ArrayMesh) -> void:
		if puntos.is_empty():
			return
		var datos := []
		datos.resize(Mesh.ARRAY_MAX)
		datos[Mesh.ARRAY_VERTEX] = puntos
		datos[Mesh.ARRAY_NORMAL] = normales
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)


# --- La bala -----------------------------------------------------------------------

## La muralla de lo que tocó un rayo, o nada.
static func de(golpe: Dictionary) -> Muralla:
	return golpe.collider as Muralla


static func _forma(golpe: Dictionary) -> CollisionShape3D:
	var c := golpe.collider as CollisionObject3D
	if c == null or not golpe.has("shape"):
		return null
	return c.shape_owner_get_owner(c.shape_find_owner(golpe.shape)) as CollisionShape3D


## De qué está hecho lo que tocó el rayo, si es algo construido. Vacío: suelo, roca o árbol.
static func material_de(golpe: Dictionary) -> StringName:
	var forma := _forma(golpe)
	if forma == null:
		return &""
	if forma.has_meta(&"pano"):
		return (golpe.collider as Muralla).panos[forma.get_meta(&"pano")].tipo
	return forma.get_meta(&"tipo", &"")


## La bala llega a una pared con `fuerza` y castiga `castigo`. Deja el hueco y dice si sigue:
## {tipo, pasa, sale: por dónde, queda: fuerza que le queda, rompe}
static func recibir(golpe: Dictionary, va: Vector3, fuerza: float, castigo: float) -> Dictionary:
	var forma := _forma(golpe)
	var r := {"tipo": &"", "pasa": false, "sale": golpe.position, "queda": 0.0, "rompe": false}
	if forma == null:
		return r
	var m := golpe.collider as Muralla
	var pano: Pano = m.panos[forma.get_meta(&"pano")] if forma.has_meta(&"pano") else null
	var tipo: StringName = pano.tipo if pano != null else forma.get_meta(&"tipo", &"")
	if tipo == &"" or not forma.shape is BoxShape3D:
		return r
	r.tipo = tipo
	if golpe.collider is Cristal:
		# Se rompe y la bala sigue como venía
		(golpe.collider as Cristal).romper(golpe.position, va)
		r.pasa = true
		r.queda = fuerza
		r.sale = golpe.position + va * 0.06
		return r
	var datos: Dictionary = TIPOS[tipo]
	# Por dónde sale: la bala cruza la caja del muro entero, aunque ya le falten pedazos
	var nodo: Node3D = m if pano != null else forma
	var al := nodo.global_transform.affine_inverse()
	var p := al * (golpe.position as Vector3)
	var d := (al.basis * va).normalized()
	var medio := (forma.shape as BoxShape3D).size * 0.5
	var a := pano.a if pano != null else -medio
	var b := pano.b if pano != null else medio
	var largo := INF
	for eje in 3:
		if absf(d[eje]) > 0.0001:
			largo = minf(largo, maxf(0.0, ((b[eje] if d[eje] > 0.0 else a[eje]) - p[eje]) / d[eje]))
	if largo == INF:
		largo = 0.0
	var celda := pano.celda(p + d * minf(largo, GROSOR) * 0.5) if pano != null and not pano.firme else -1
	# Un pedazo ya castigado frena menos
	var gasta: float = (datos.frena as float) * largo / GROSOR
	if celda >= 0:
		gasta *= 1.0 - 0.6 * clampf(pano.dano[celda] / (datos.aguanta as float), 0.0, 1.0)
	r.queda = fuerza - gasta
	r.pasa = r.queda > 0.0
	r.sale = golpe.position + va * (largo + 0.02)
	var tam: float = (datos.tam as float) * (0.055 + 0.011 * fuerza + 0.0004 * castigo)
	var de_puerta: bool = m != null and forma == m.puertas_de
	var dueno: Array = [m, forma.get_meta(&"pano") if pano != null else (-2 if de_puerta else -1), celda]
	if Rotura.viva != null and tipo != &"tela":
		Rotura.viva.hueco(golpe.position, golpe.normal, tam, datos.hueco, dueno)
		if r.pasa:
			var fuera := _cara_de_salida(al, p + d * largo, a, b)
			Rotura.viva.hueco(golpe.position + va * largo, fuera, tam * 1.5, datos.hueco, dueno)
		Rotura.viva.polvo(golpe.position, golpe.normal, datos.polvo, tam)
		if r.pasa:
			Rotura.viva.polvo(r.sale, va, datos.polvo, tam * 1.3)
	if celda >= 0:
		r.rompe = m.castigar(pano, celda, castigo, va, p + d * minf(largo, GROSOR) * 0.5)
	return r


static func _cara_de_salida(al: Transform3D, p: Vector3, a: Vector3, b: Vector3) -> Vector3:
	var n := Vector3.ZERO
	var menor := INF
	for eje in 3:
		for lado: float in [-1.0, 1.0]:
			var lejos := absf(p[eje] - (b[eje] if lado > 0.0 else a[eje]))
			if lejos < menor:
				menor = lejos
				n = Vector3.ZERO
				n[eje] = lado
	return (al.basis.inverse() * n).normalized()


## Sigue una bala que llega al instante, atravesando lo que pueda. Devuelve {golpe: lo que la paró o a quién dio, parte: qué parte de
## la fuerza le quedaba, cruzo: cuántas paredes, muro: material del último muro que la paró}.
static func seguir(espacio: PhysicsDirectSpaceState3D, desde: Vector3, va: Vector3, alcance: float, bala: StringName, mascara: int, menos: Array[RID] = []) -> Dictionary:
	var datos: Array = BALAS.get(bala, BALAS[&"c39"])
	var fuerza: float = datos[0]
	var p := desde
	var queda := alcance
	var cruzo := 0
	for paso in 6:
		var q := PhysicsRayQueryParameters3D.create(p, p + va * queda, mascara)
		q.exclude = menos
		var golpe := espacio.intersect_ray(q)
		if golpe.is_empty():
			break
		var r := {} if golpe.collider.has_meta(&"guardia") else recibir(golpe, va, fuerza, datos[1])
		if r.is_empty() or not r.pasa:
			return {"golpe": golpe, "parte": parte(fuerza, datos[0]), "cruzo": cruzo, "muro": r.get("tipo", &"")}
		cruzo += 1 if r.tipo != &"vidrio" else 0
		queda -= p.distance_to(r.sale)
		p = r.sale
		fuerza = r.queda
		if queda <= 0.0:
			break
	return {"golpe": {}, "parte": parte(fuerza, datos[0]), "cruzo": cruzo, "muro": &"", "fin": p + va * maxf(queda, 0.0)}


## Lo que le queda de golpe a una bala que ya cruzó algo.
static func parte(queda: float, tenia: float) -> float:
	return 1.0 if queda >= tenia else 0.35 + 0.65 * clampf(queda / tenia, 0.0, 1.0)


# --- Lo que se cae -------------------------------------------------------------------

## Suma castigo a un pedazo, y algo a los vecinos si pegó cerca del borde. Verdadero si se cayó.
func castigar(p: Pano, celda: int, cuanto: float, va: Vector3, donde := Vector3.INF) -> bool:
	if p.firme or p.dano[celda] < 0.0:
		return false
	var aguanta: float = TIPOS[p.tipo].aguanta
	var antes := p.dano[celda]
	p.dano[celda] += cuanto
	var caen: Array[int] = [celda]
	if donde != Vector3.INF:
		var c := p.centro(celda)
		var i := celda % p.nu
		var j := celda / p.nu
		for k: Array in [[-1, 0, p.u], [1, 0, p.u], [0, -1, p.v], [0, 1, p.v]]:
			if not p.viva(i + k[0], j + k[1]):
				continue
			var eje: int = k[2]
			var mitad := (p.b[eje] - p.a[eje]) / (p.nu if eje == p.u else p.nv) * 0.5
			var hacia := (donde[eje] - c[eje]) / mitad * ((k[0] + k[1]) as float)
			var vecino: int = (j + k[1]) * p.nu + i + k[0]
			if hacia > 0.0:
				p.dano[vecino] = minf(aguanta - 0.1, p.dano[vecino] + cuanto * 0.75 * hacia)
			if p.dano[vecino] > aguanta * 0.42:
				caen.append(vecino)
	if p.dano[celda] >= aguanta:
		_tumbar(p, caen, va)
		return true
	if antes < aguanta * 0.5 and p.dano[celda] >= aguanta * 0.5 and Rotura.viva != null:
		# A medio caer, se raja por los dos lados
		var c := p.centro(celda)
		var n := Vector3.ZERO
		for lado: float in [-1.0, 1.0]:
			n[p.eje] = lado
			c[p.eje] = p.b[p.eje] if lado > 0.0 else p.a[p.eje]
			Rotura.viva.grieta(to_global(c), (global_basis * n).normalized(), 0.62, TIPOS[p.tipo].hueco, [self, panos.find(p), celda])
	return false


func _tumbar(p: Pano, celdas: Array[int], va: Vector3) -> void:
	for c in celdas:
		p.dano[c] = -1.0
	# Lo que queda colgado, sin nada debajo ni a los lados, también se cae
	var cual := panos.find(p)
	if p.eje != 1:
		for j in range(1, p.nv):
			for i in p.nu:
				if p.viva(i, j) and not p.viva(i, j - 1) and not p.viva(i - 1, j) and not p.viva(i + 1, j) and i > 0 and i < p.nu - 1:
					p.dano[j * p.nu + i] = -1.0
					celdas.append(j * p.nu + i)
	p.caidos += celdas.size()
	if Rotura.viva != null:
		for c in celdas:
			Rotura.viva.borrar(self, cual, c)
			Rotura.viva.caer(to_global(p.centro(c)), va, TIPOS[p.tipo], _suelo_de(p, c))
	_rehacer(p, cual)


## A qué altura caen los pedazos: el piso bajo ese tramo.
func _suelo_de(p: Pano, c: int) -> float:
	var arriba := to_global(p.centro(c))
	var q := PhysicsRayQueryParameters3D.create(arriba + global_basis.orthonormalized()[p.eje] * 0.5, arriba + global_basis.orthonormalized()[p.eje] * 0.5 - Vector3(0, 12, 0), 1)
	var toca := get_world_3d().direct_space_state.intersect_ray(q)
	return toca.position.y if not toca.is_empty() else arriba.y - 1.5


## La malla y los choques de un tramo que perdió pedazos.
func _rehacer(p: Pano, cual: int) -> void:
	if p.malla == null:
		p.malla = MeshInstance3D.new()
		p.malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p.malla)
		dibujar([p.material])
	var liso := Trazo.new()
	var borde := Trazo.new()
	var n := Vector3.ZERO
	for j in p.nv:
		for i in p.nu:
			if not p.viva(i, j):
				continue
			for lado in 2:
				n = Vector3.ZERO
				n[p.eje] = 1.0 if lado == 1 else -1.0
				liso.cara(_esquina(p, i, j, lado), _esquina(p, i + 1, j, lado), _esquina(p, i + 1, j + 1, lado), _esquina(p, i, j + 1, lado), n)
			for k: Array in [[-1, 0, 0, 0, 0, 1], [1, 0, 1, 0, 1, 1], [0, -1, 0, 0, 1, 0], [0, 1, 0, 1, 1, 1]]:
				if p.viva(i + k[0], j + k[1]):
					continue
				n = Vector3.ZERO
				n[p.u] = k[0]
				n[p.v] = k[1]
				(borde if i + k[0] >= 0 and i + k[0] < p.nu and j + k[1] >= 0 and j + k[1] < p.nv else liso).cara(_esquina(p, i + k[2], j + k[3], 0), _esquina(p, i + k[4], j + k[5], 0), _esquina(p, i + k[4], j + k[5], 1), _esquina(p, i + k[2], j + k[3], 1), n)
	var malla := ArrayMesh.new()
	liso.poner(malla)
	borde.poner(malla)
	if not liso.puntos.is_empty():
		malla.surface_set_material(0, p.material)
	if malla.get_surface_count() > 1:
		malla.surface_set_material(1, p.relleno)
	p.malla.mesh = malla
	for f in p.formas:
		remove_child(f)
		f.queue_free()
	p.formas.clear()
	# Los pedazos en pie, juntados en cajas: primero por filas y luego hacia arriba
	var usada := PackedByteArray()
	usada.resize(p.nu * p.nv)
	for j in p.nv:
		for i in p.nu:
			if not p.viva(i, j) or usada[j * p.nu + i] == 1:
				continue
			var i1 := i
			while p.viva(i1 + 1, j) and usada[j * p.nu + i1 + 1] == 0:
				i1 += 1
			var j1 := j
			while j1 + 1 < p.nv and range(i, i1 + 1).all(func(x: int) -> bool: return p.viva(x, j1 + 1) and usada[(j1 + 1) * p.nu + x] == 0):
				j1 += 1
			for y in range(j, j1 + 1):
				for x in range(i, i1 + 1):
					usada[y * p.nu + x] = 1
			var a := p.a
			var b := p.b
			a[p.u] = lerpf(p.a[p.u], p.b[p.u], float(i) / p.nu)
			b[p.u] = lerpf(p.a[p.u], p.b[p.u], (i1 + 1.0) / p.nu)
			a[p.v] = lerpf(p.a[p.v], p.b[p.v], float(j) / p.nv)
			b[p.v] = lerpf(p.a[p.v], p.b[p.v], (j1 + 1.0) / p.nv)
			p.formas.append(_caja(a, b, cual))


## La esquina de un pedazo, corrida un poco para que el borde quede quebrado. En la orilla del tramo no se corre: ahí calza con el de al lado.
func _esquina(p: Pano, i: int, j: int, lado: int) -> Vector3:
	var s := p.a
	var au := (p.b[p.u] - p.a[p.u]) / p.nu
	var av := (p.b[p.v] - p.a[p.v]) / p.nv
	var ru := 0.0 if i == 0 or i == p.nu else sin(i * 12.9 + j * 78.2 + p.a.x * 3.1 + p.a.z * 5.7) * 0.30
	var rv := 0.0 if j == 0 or j == p.nv else sin(i * 39.3 + j * 11.1 + p.a.x * 7.3 + p.a.z * 1.9) * 0.30
	# Las dos caras se corren distinto: el canto no queda a escuadra
	if lado == 1 and i > 0 and i < p.nu:
		ru += sin(i * 5.1 + j * 31.7) * 0.10
	s[p.u] = p.a[p.u] + (i + ru) * au
	s[p.v] = p.a[p.v] + (j + rv) * av
	s[p.eje] = p.b[p.eje] if lado == 1 else p.a[p.eje]
	return s


## Una explosión: castiga todo lo que está cerca y tumba lo que no aguanta. Devuelve cuántos pedazos se cayeron.
static func estallar(donde: Vector3, radio: float, cuanto: float) -> int:
	var total := 0
	for m in todas:
		var p := m.to_local(donde)
		for pano in m.panos:
			if pano.firme or p.distance_to(p.clamp(pano.a, pano.b)) > radio:
				continue
			var caen: Array[int] = []
			for c in pano.dano.size():
				var lejos := pano.centro(c).distance_to(p)
				if pano.dano[c] < 0.0 or lejos > radio:
					continue
				pano.dano[c] += cuanto * (1.0 - lejos / radio)
				if pano.dano[c] >= (TIPOS[pano.tipo].aguanta as float):
					caen.append(c)
			if not caen.is_empty():
				total += caen.size()
				m._tumbar(pano, caen, (m.global_basis * (pano.centro(caen[0]) - p)).normalized())
	return total


## Cuántos pedazos le faltan a toda la casa.
func caidos() -> int:
	return panos.reduce(func(n: int, p: Pano) -> int: return n + p.caidos, 0)
