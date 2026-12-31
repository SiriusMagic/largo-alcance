class_name FiguraVecino
extends Operador
## Un hombre de la calle, sin armas: el mismo cuerpo con huesos de siempre, con la ropa, el pelo y las señas que diga su `aspecto`.
## La foto de papel y el que camina a lo lejos salen de aquí: por eso siempre coinciden.
##
## Un aspecto trae: piel, pelo (color), corte (entradas, atras, corto, rapado), sombra (0 a 1, la barba pintada), barba (larga, corta,
## perilla, bigote), ropa, chaqueta, charreteras, cierre, interior, pantalon, sombrero (pakol, panama, gorra, turbante), tono_sombrero,
## lentes (finas, oscuras), panuelo y panuelo_b, cicatriz (-1 a su izquierda, 1 a su derecha), rostro, tunica, chaleco y radio.

const NEGRO_PELO := Color("211a15")
const PIELES: Array[Color] = [Color("8a654d"), Color("9a7258"), Color("7a5641"), Color("a27a5f")]
## Por dónde cruza la cicatriz en la textura de la cara: de aquí a aquí
const CICATRIZ := {-1: Vector4(0.546, 0.402, 0.618, 0.492), 1: Vector4(0.450, 0.418, 0.372, 0.520)}

var aspecto := {}
var con_hebras := false                   ## para el retrato: pelo suelto encima de la forma lisa


static func ropa_de(a: Dictionary) -> Dictionary:
	var suya := Operador.TRAJE.duplicate()
	suya.merge({&"cabeza": &"", &"bajo_casco": &"nada_bajo", &"oidos": &"", &"cara": &"", &"rifle": &"", &"pistola": &"", &"larga": &"", &"portaplacas": &"", &"filo": &"", &"mochila": &"",
		&"accesorio": &"sin_accesorio", &"reloj": &"sin_reloj", &"parche": &"sin_parche", &"guantes": &"sin_guantes", &"pantalon": &"termico", &"torso": &"negra", &"bufanda": &"sin_bufanda", &"gafas": &"",
		&"piel": a.get("piel", PIELES[0]), &"pelo": a.get("pelo", NEGRO_PELO), &"barba": a.get("sombra", 0.0), &"cicatriz": a.get("cicatriz", 0), &"rostro": a.get("rostro", Vector3.ONE), &"edad": 1.0}, true)
	return suya


func _init(con := {}, de_retrato := false) -> void:
	aspecto = con
	con_hebras = de_retrato
	traje = ropa_de(con)
	arma = &"manos"


func _lo_que_lleva() -> Array[StringName]:
	var va: Array[StringName] = [&"camisa", &"pantalon", &"cabeza", &"botas", &"manos"]
	if aspecto.has("panuelo"):
		va.append(&"bufanda")
	if aspecto.get("corte", "") in ["corto"] or aspecto.get("sombrero", "") != "":
		va.append(&"pelo")
	return va


func _accesorios() -> void:
	_pintar()
	var m := Molde.new()
	_peinar(m)
	_barbar(m)
	_cubrir(m, Color(aspecto.get("tono_sombrero", Color("26231f"))))
	_anteojos(m)
	m.en(_tocado)
	if con_hebras:
		_peluquear()
	var t := Molde.new()
	_vestir(t)
	t.en(_encima)


func _pintar() -> void:
	var tonos := {&"camisa": aspecto.get("chaqueta", aspecto.get("ropa", Color("6a6f73"))), &"pantalon": aspecto.get("pantalon", Color("3c3f42")), &"botas": aspecto.get("calzado", Color("3a2c21"))}
	for cual: StringName in tonos:
		var malla: MeshInstance3D = soldado.piezas.get(cual)
		if malla == null:
			continue
		for k in malla.mesh.get_surface_count():
			if String(malla.mesh.surface_get_material(k).resource_name) in ["camisa", "pantalon", "bota", "bota2"]:
				malla.set_surface_override_material(k, Soldado.tela(tonos[cual], &"", {"hilos": 14.0, "relieve": 0.9, "claro": 0.52}))
	var lazo: MeshInstance3D = soldado.piezas.get(&"bufanda")
	if lazo != null:
		# Estampado: dos tonos en dibujo menudo
		var claro: Color = aspecto.panuelo
		var otro: Color = aspecto.get("panuelo_b", claro.darkened(0.5))
		for k in lazo.mesh.get_surface_count():
			lazo.set_surface_override_material(k, Soldado.tela(claro, &"", {"liso": 0.0, "tono_b": otro, "tono_c": claro.lerp(otro, 0.7), "tono_d": claro.lightened(0.15), "escala": 9.0, "hilos": 11.0, "relieve": 1.4}))


# --- La cabeza: en metros del cuerpo de pie, llevados al eje del tocado --------------------------

static func _a_la_cabeza() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 1.10), Vector3(0, 1.625, 0) + EN_LA_CABEZA).affine_inverse()


## El pelo es una cáscara abierta por delante: la abertura de cada altura dibuja dónde nace.
func _peinar(m: Molde) -> void:
	var a := _a_la_cabeza()
	var tela := Soldado.tela((aspecto.get("pelo", NEGRO_PELO) as Color).darkened(0.45 if con_hebras else 0.20), &"", {"hilos": 9.0, "relieve": 1.6, "aspereza": 0.75, "brillo": 0.3})
	match String(aspecto.get("corte", "")):
		"entradas":
			# Corto y con entradas: nace alto y se retira a los lados
			m.poner(Molde.abierto([[1.655, 0.066, 0.046, -0.006, 1.80], [1.690, 0.086, 0.092, -0.040, 1.80], [1.730, 0.0885, 0.107, -0.052, 1.50], [1.765, 0.0865, 0.108, -0.053, 1.24], [1.790, 0.0815, 0.104, -0.053, 1.05],
				[1.808, 0.073, 0.098, -0.052, 0.86], [1.822, 0.062, 0.086, -0.050, 0.62], [1.832, 0.049, 0.070, -0.047, 0.22], [1.841, 0.028, 0.042, -0.043, 0.0], [1.844, 0.004, 0.005, -0.040, 0.0]], 30), tela, a)
		"atras":
			# Peinado hacia atrás, con volumen arriba
			m.poner(Molde.abierto([[1.660, 0.066, 0.050, -0.004, 1.75], [1.695, 0.087, 0.098, -0.040, 1.72], [1.735, 0.090, 0.112, -0.052, 1.36], [1.768, 0.089, 0.114, -0.053, 1.08], [1.788, 0.087, 0.113, -0.054, 0.84], [1.800, 0.084, 0.112, -0.054, 0.36], [1.808, 0.081, 0.110, -0.054, 0.0],
				[1.828, 0.071, 0.098, -0.050, 0.0], [1.848, 0.046, 0.066, -0.044, 0.0], [1.856, 0.004, 0.005, -0.040, 0.0]], 26), tela, a)


func _barbar(m: Molde) -> void:
	var a := _a_la_cabeza()
	var pelo: Color = (aspecto.get("pelo", NEGRO_PELO) as Color).darkened(0.45 if con_hebras else 0.16)
	var tela := Soldado.tela(pelo, &"", {"hilos": 8.0, "relieve": 1.9, "aspereza": 0.85, "brillo": 0.2})
	var cana := Soldado.tela(pelo.lightened(0.16), &"", {"hilos": 8.0, "relieve": 1.9, "aspereza": 0.85, "brillo": 0.2})
	var cual := String(aspecto.get("barba", ""))
	if cual in ["larga", "media", "perilla", "bigote"]:
		# El bigote, en dos mitades que caen hacia los lados
		for lado: float in [-1.0, 1.0]:
			var antes := Vector3(0, 1.6635, -0.1690)
			for paso: Array in [[0.012, 1.6620, -0.1665, 0.0056], [0.024, 1.6560, -0.1585, 0.0050], [0.033, 1.6440, -0.1500, 0.0034]]:
				var al := Vector3(lado * (paso[0] as float), paso[1], paso[2])
				var b := Molde.barra(antes, al, 0.0054, paso[3], 8)
				m.poner(b[0], tela, a * (b[1] as Transform3D))
				antes = al
	match cual:
		"larga":
			# Densa y hasta el pecho
			m.poner(Molde.tubo([[1.488, 0.008, 0.006, 0, -0.158], [1.510, 0.022, 0.015, 0, -0.154], [1.545, 0.036, 0.026, 0, -0.146], [1.580, 0.050, 0.042, 0, -0.126], [1.610, 0.062, 0.058, 0, -0.102], [1.640, 0.071, 0.058, 0, -0.080], [1.668, 0.0755, 0.045, 0, -0.062]], 2.2, 20), tela, a)
			_mechones(m, a, 34, 1.612, 1.476, 0.052, tela, cana)
		"media":
			m.poner(Molde.tubo([[1.545, 0.024, 0.016, 0, -0.140], [1.565, 0.046, 0.034, 0, -0.130], [1.595, 0.062, 0.056, 0, -0.108], [1.625, 0.070, 0.062, 0, -0.088], [1.660, 0.0755, 0.048, 0, -0.064]], 2.2, 18), tela, a)
		"perilla":
			m.poner(Molde.tubo([[1.566, 0.006, 0.005, 0, -0.147], [1.575, 0.015, 0.010, 0, -0.147], [1.592, 0.021, 0.013, 0, -0.147], [1.606, 0.017, 0.008, 0, -0.151]], 2.3, 14), tela, a)
			for lado: float in [-1.0, 1.0]:
				var b := Molde.barra(Vector3(lado * 0.030, 1.630, -0.152), Vector3(lado * 0.021, 1.588, -0.146), 0.0044, 0.0062, 7)
				m.poner(b[0], tela, a * (b[1] as Transform3D))


## Las hebras, cada una donde nace: la textura de la cara dice qué parte es cada punto.
func _peluquear() -> void:
	var cabeza := (soldado.piezas[&"cabeza"] as MeshInstance3D).mesh
	var pelo: Color = aspecto.get("pelo", NEGRO_PELO)
	var canas := clampf((pelo.v - 0.16) * 1.6, 0.0, 0.62)
	var h := Pelaje.new(pelo, canas, 41)
	var cual := String(aspecto.get("barba", ""))
	# Las cejas: pobladas, hacia afuera
	h.sembrar(cabeza, 0, 420, func(_p: Vector3, _n: Vector3, u: Vector2) -> Array:
		var x := absf(u.x - 0.5)
		var alto := 0.2655 - 0.010 * sin(clampf((x - 0.018) / 0.070, 0.0, 1.0) * 2.6)
		if x < 0.017 or x > 0.088 or absf(u.y - alto - 0.004) > lerpf(0.0105, 0.0045, (x - 0.017) / 0.071):
			return []
		return [Vector3(signf(_p.x), lerpf(0.55, -0.25, (x - 0.017) / 0.071), 0.0), 0.0105, 0.0011, 0.0022, 0.1, 0.18])
	# El bigote cae hacia los lados y tapa el labio de arriba
	if cual in ["larga", "media", "perilla", "bigote"]:
		h.sembrar(cabeza, 0, 1100, func(p: Vector3, _n: Vector3, u: Vector2) -> Array:
			var x := absf(u.x - 0.5)
			var arriba := x < 0.050 and u.y > 0.4515 + x * 0.35 and u.y < 0.484
			var lado := x > 0.034 and x < 0.054 and u.y >= 0.478 and u.y < 0.535
			if not (arriba or lado):
				return []
			return [Vector3(signf(p.x) * (0.75 if arriba else 0.10), -0.8, -0.1), 0.0165 if arriba else 0.014, 0.0012, 0.0062, 0.35, 0.05])
	if cual in ["perilla"]:
		h.sembrar(cabeza, 0, 2200, func(p: Vector3, _n: Vector3, u: Vector2) -> Array:
			var x := absf(u.x - 0.5)
			var mosca := x < 0.012 and u.y > 0.532 and u.y < 0.56
			var menton := x < 0.046 and u.y >= 0.556 and u.y < 0.650
			var union := x > 0.033 and x < 0.050 and u.y >= 0.525 and u.y < 0.60
			if not (mosca or menton or union):
				return []
			return [Vector3(-p.x * 5.0, -1.0, -0.12), 0.012 if mosca or union else 0.030, 0.0012, 0.0050, 0.2, 0.0])
	if cual in ["larga", "media"]:
		var baja := 0.090 if cual == "larga" else 0.030
		h.sembrar(cabeza, 0, 7000 if cual == "larga" else 3000, func(p: Vector3, n: Vector3, u: Vector2) -> Array:
			var x := absf(u.x - 0.5)
			if n.y < -0.45 and x > 0.05 or n.y < -0.62 or absf(p.x) > 0.042 and p.y < 1.602:
				return []                 # por debajo de la quijada saldrían disparadas
			var linea := 0.315 if x > 0.20 else (0.3425 if x > 0.135 else (lerpf(0.482, 0.3425, clampf((x - 0.045) / 0.090, 0.0, 1.0))))
			if x > 0.245 or u.y < linea or u.y > 0.70 or p.y < 1.575 or (x < 0.040 and u.y < 0.535):
				return []
			var menton := (1.0 - smoothstep(0.03, 0.15, x)) * smoothstep(0.50, 0.58, u.y)
			return [Vector3(-p.x * (1.0 + 5.0 * menton), -1.0, -0.30 * menton), lerpf(0.026, baja, menton * (1.0 - smoothstep(0.030, 0.052, absf(p.x)))), 0.0014, lerpf(0.007, 0.018, menton), 0.3, 0.0])
	_tocado.add_child(h.nodo(_a_la_cabeza()))
	# La cabeza, sobre la cáscara del peinado
	var corte := String(aspecto.get("corte", ""))
	if not corte in ["entradas", "atras"]:
		return
	var k := Pelaje.new(pelo, canas * 0.8, 42)
	var caspa := Molde.new()
	_peinar(caspa)
	for material: Material in caspa._partes:
		k.sembrar((caspa._partes[material] as SurfaceTool).commit(), 0, 9000, func(p: Vector3, n: Vector3, _u: Vector2) -> Array:
			var q := _a_la_cabeza().affine_inverse() * p
			var alto := smoothstep(1.70, 1.80, q.y)
			if corte == "atras":
				return [Vector3(p.x * 2.5, -0.55 * (1.0 - alto) + 0.10 * alto, 1.0), 0.034, 0.0013, 0.0035, 0.10, 0.04]
			return [Vector3(p.x * 4.0, -1.0 * (1.0 - alto), -0.65 * alto + 0.25 * (1.0 - alto)), 0.013, 0.0012, 0.0045, 0.0, 0.04])
	_tocado.add_child(k.nodo(Transform3D.IDENTITY))
	# El nacimiento, sobre la piel: así la cáscara no termina en un borde
	var r := Pelaje.new(pelo, canas * 0.6, 43)
	r.sembrar(cabeza, 0, 2600, func(p: Vector3, _n: Vector3, u: Vector2) -> Array:
		var x := absf(u.x - 0.5)
		var hasta := (lerpf(0.128, 0.075, clampf(x / 0.055, 0.0, 1.0)) if x < 0.055 else lerpf(0.075, 0.150, clampf((x - 0.055) / 0.075, 0.0, 1.0))) if corte == "entradas" else (0.118 - 0.10 * x if x < 0.10 else lerpf(0.108, 0.150, clampf((x - 0.10) / 0.04, 0.0, 1.0)))
		if x > 0.130:
			hasta = 0.300
		if u.y > hasta or u.y < hasta - 0.07 or x > 0.24:
			return []
		var arriba := x < 0.13
		return [Vector3(p.x * 2.0, 0.5 if arriba else -0.8, 0.9) if corte == "atras" else Vector3(p.x * 6.0, 0.4 if arriba else -1.0, 0.1), 0.026 if corte == "atras" else 0.012, 0.0011, 0.007, 0.0, 0.10])
	_tocado.add_child(r.nodo(_a_la_cabeza()))


## Mechones de largo parejo que caen por delante de la barba, unos más canosos que otros.
static func _mechones(m: Molde, a: Transform3D, cuantos: int, arriba: float, abajo: float, ancho: float, tela: Material, cana: Material) -> void:
	for k in cuantos:
		var u := (k + 0.5) / cuantos * 2.0 - 1.0
		var alza := 0.016 * absf(sin(k * 5.1))
		var de := Vector3(u * ancho, arriba - 0.030 * (1.0 - u * u) + alza, -0.098 - 0.062 * sqrt(maxf(0.0, 1.0 - u * u)))
		var al := Vector3(u * ancho * 0.36 + 0.004 * sin(k * 3.7), abajo + 0.060 * u * u + alza, -0.166 + 0.018 * u * u)
		var medio := (de + al) * 0.5 + Vector3(u * 0.010, 0, -0.007 + 0.008 * absf(u))
		var suya := cana if k % 3 == 1 else tela
		for tramo: Array in [[de, medio, 0.0052, 0.0060], [medio, al, 0.0060, 0.0016]]:
			var b := Molde.barra(tramo[0], tramo[1], tramo[2], tramo[3], 5)
			m.poner(b[0], suya, a * (b[1] as Transform3D))


func _cubrir(m: Molde, tono: Color) -> void:
	var a := _a_la_cabeza()
	match String(aspecto.get("sombrero", "")):
		"pakol":
			FiguraGuardia.poner_tocado(m, {"tocado": tono.to_html(false), "boina": true}, Colores.tela(tono))
		"turbante":
			FiguraGuardia.poner_tocado(m, {"tocado": tono.to_html(false)}, Colores.tela(tono))
		"gorra":
			var tela := Soldado.tela(tono, &"", {"hilos": 20.0, "relieve": 0.8})
			m.poner(Molde.tubo([[1.752, 0.091, 0.114, 0, -0.052], [1.790, 0.092, 0.115, 0, -0.052], [1.826, 0.081, 0.102, 0, -0.050], [1.850, 0.052, 0.066, 0, -0.048], [1.858, 0.010, 0.012, 0, -0.046]], 2.2, 22), tela, a)
			m.poner(Molde.tubo([[0.0, 0.070, 0.058, 0, 0.0], [0.007, 0.071, 0.060, 0, 0.0]], 2.6, 20), tela, a * Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(0, 1.754, -0.190)))
		"panama":
			var paja := Soldado.tela(tono, &"", {"hilos": 30.0, "relieve": 1.3, "aspereza": 0.9})
			var cinta := Soldado.tela(Color("1e1c1b"), &"", {"hilos": 30.0})
			m.poner(Molde.tubo([[1.764, 0.150, 0.172, 0, -0.052], [1.768, 0.156, 0.180, 0, -0.052], [1.774, 0.150, 0.172, 0, -0.052]], 2.1, 28), paja, a)
			m.poner(Molde.tubo([[1.768, 0.094, 0.117, 0, -0.052], [1.830, 0.090, 0.112, 0, -0.052], [1.872, 0.080, 0.102, 0, -0.052], [1.880, 0.060, 0.086, 0, -0.052]], 2.2, 24), paja, a)
			m.poner(Molde.tubo([[1.776, 0.0960, 0.1190, 0, -0.052], [1.802, 0.0945, 0.1172, 0, -0.052]], 2.2, 24), cinta, a)


func _anteojos(m: Molde) -> void:
	var cual := String(aspecto.get("lentes", ""))
	if cual == "":
		return
	_aros(m)
	if cual == "oscuras":
		var vidrio := Colores.liso(Color("1b2024"), 0.12, 0.3)
		for lado: float in [-1.0, 1.0]:
			m.poner(Molde.tubo([[-0.002, 0.021, 0.0155], [0.002, 0.021, 0.0155]], 2.3, 16), vidrio, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(lado * 0.031, 0.058, -0.1115)))


# --- Del cuello para abajo ----------------------------------------------------------------------

## Un pedazo de tela pegado al frente del torso, `medio` radianes a cada lado.
static func _al_frente(filas: Array, medio: float) -> ArrayMesh:
	var van := []
	for f: Array in filas:
		van.append([f[0], f[1], f[2], -(f[3] as float), PI - medio * (f[4] as float)])
	return Molde.abierto(van, 8)


func _vestir(t: Molde) -> void:
	var atras := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var corrido := -0.030
	if aspecto.has("chaqueta"):
		var tono: Color = aspecto.chaqueta
		var tela := Soldado.tela(tono, &"", {"hilos": 14.0, "relieve": 0.9})
		var filo := Soldado.tela(tono.darkened(0.28), &"", {"hilos": 14.0, "relieve": 0.9})
		var cerrada: bool = aspecto.get("cierre", false)
		# El faldón de la chaqueta, por fuera del pantalón
		t.poner(Molde.tubo([[-0.150, 0.196, 0.152, 0, corrido], [-0.060, 0.192, 0.150, 0, corrido], [0.060, 0.190, 0.146, 0, corrido], [0.110, 0.186, 0.140, 0, corrido]], 2.3, 22), tela)
		if not cerrada:
			# Abierta: se ve la camiseta en una franja, con las dos solapas
			var dentro := Soldado.tela(aspecto.get("interior", Color("b9b6ae")), &"", {"hilos": 20.0, "relieve": 0.5})
			var filas := [[-0.155, 0.199, 0.155, corrido, 0.55], [0.0, 0.196, 0.152, corrido, 0.62], [0.18, 0.206, 0.148, corrido, 0.72], [0.34, 0.212, 0.152, corrido, 0.86], [0.42, 0.212, 0.146, corrido, 0.94], [0.49, 0.196, 0.128, corrido, 1.04], [0.56, 0.130, 0.100, corrido, 1.25], [0.632, 0.078, 0.082, corrido, 1.4]]
			t.poner(_al_frente(filas, 0.34), dentro, atras)
			for lado: float in [-1.0, 1.0]:
				var antes := Vector3.INF
				for f: Array in filas:
					var g: float = 0.34 * (f[4] as float) * lado
					var p := Vector3(sin(g) * (f[1] as float), f[0], -cos(g) * (f[2] as float) + (f[3] as float) - 0.003)
					if antes != Vector3.INF:
						var b := Molde.barra(antes, p, 0.011, 0.011, 6)
						t.poner(b[0], filo, b[1])
					antes = p
		else:
			for k in 2:
				var b := Molde.barra(Vector3(0.006 * (k * 2 - 1), -0.15, corrido - 0.153), Vector3(0.006 * (k * 2 - 1), 0.45, corrido - 0.126), 0.006, 0.006, 6)
				t.poner(b[0], Colores.metal(), b[1])
		# Cuello vuelto
		t.poner(Molde.abierto([[0.545, 0.120, 0.112, -0.022, 0.45], [0.600, 0.100, 0.098, -0.022, 0.55], [0.655, 0.086, 0.086, -0.018, 0.75], [0.640, 0.108, 0.104, -0.020, 0.80], [0.585, 0.128, 0.120, -0.022, 0.62]], 20), filo)
		for lado: float in [-1.0, 1.0]:
			t.poner(Molde.bloque(Vector3(0.095, 0.075, 0.016), 5.0), tela, Transform3D(Basis(Vector3.UP, -lado * 0.34), Vector3(lado * 0.108, 0.385, corrido - 0.114)))
	elif aspecto.has("chaleco"):
		t.poner(Molde.tubo([[0.00, 0.206, 0.162, 0, corrido], [0.05, 0.208, 0.164, 0, corrido], [0.20, 0.206, 0.158, 0, corrido], [0.38, 0.212, 0.154, 0, corrido], [0.47, 0.204, 0.136, 0, corrido], [0.55, 0.150, 0.112, 0, corrido]], 2.4, 20), Soldado.tela(aspecto.chaleco, &"", {"hilos": 14.0, "relieve": 1.1}))
	if aspecto.get("charreteras", false):
		var tono: Color = aspecto.get("chaqueta", aspecto.get("ropa", Color.GRAY))
		var tela := Soldado.tela(tono.lightened(0.10), &"", {"hilos": 14.0})
		for lado: float in [-1.0, 1.0]:
			t.poner(Molde.bloque(Vector3(0.130, 0.014, 0.052), 5.0), tela, Transform3D(Basis(Vector3.BACK, -lado * 0.30), Vector3(lado * 0.150, 0.612, -0.022)))
			t.poner(Molde.bola(0.009, 0.007, 0.009), Colores.metal(), Transform3D(Basis(), Vector3(lado * 0.104, 0.634, -0.022)))
	if aspecto.get("tunica", false):
		t.poner(Molde.tubo([[-0.360, 0.236, 0.205, 0, -0.01], [-0.200, 0.214, 0.180, 0, -0.015], [-0.040, 0.194, 0.157, 0, corrido], [0.110, 0.196, 0.152, 0, corrido], [0.165, 0.186, 0.142, 0, corrido]], 2.2, 18), Soldado.tela(aspecto.ropa, &"", {"hilos": 14.0, "relieve": 0.9}))
	if aspecto.get("radio", false):
		var negro := Colores.liso(Color("1b1d1f"), 0.6)
		t.poner(Molde.bloque(Vector3(0.056, 0.130, 0.036), 6.0), negro, Transform3D(Basis(), Vector3(0.196, 0.030, corrido - 0.050)))
		var antena := Molde.barra(Vector3(0.208, 0.09, corrido - 0.050), Vector3(0.214, 0.25, corrido - 0.046), 0.006, 0.004, 6)
		t.poner(antena[0], negro, antena[1])


func animar(rapidez: float, delta: float, postura := 0, ladear := 0.0, mirada := Vector2.ZERO) -> void:
	arma = &"manos"
	super(rapidez, delta, postura, ladear, mirada)


# --- De lejos ----------------------------------------------------------------------------------

static var _lejanas := {}

## De una sola pieza, para cuando mide pocos píxeles: lo que se reconoce a 600 m es la ropa, el sombrero, la barba y el pañuelo.
static func lejana(a: Dictionary) -> ArrayMesh:
	var clave := hash(a)
	if _lejanas.has(clave):
		return _lejanas[clave]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pon := func(malla: Mesh, color: Color, lugar: Transform3D) -> void:
		st.set_color(color.srgb_to_linear())
		var caras := malla.get_faces()
		for i in range(0, caras.size(), 3):
			var p := lugar * caras[i]
			var q := lugar * caras[i + 1]
			var r := lugar * caras[i + 2]
			var n := (r - p).cross(q - p).normalized()
			for v: Vector3 in [p, q, r]:
				st.set_normal(n)
				st.add_vertex(v)
	var aqui := Transform3D.IDENTITY
	var torso: Color = a.get("chaqueta", a.get("ropa", Color("6a6f73")))
	var pierna: Color = a.ropa if a.get("tunica", false) else a.get("pantalon", Color("3c3f42"))
	for lado: float in [-1.0, 1.0]:
		pon.call(Molde.tubo([[0.0, 0.05, 0.10], [0.12, 0.070, 0.075], [0.86, 0.090, 0.100]], 2.0, 6), pierna, Transform3D(Basis(), Vector3(lado * 0.10, 0, 0)))
		var brazo := Molde.barra(Vector3(lado * 0.20, 1.44, 0), Vector3(lado * 0.27, 1.16, 0.03), 0.062, 0.052, 6)
		pon.call(brazo[0], torso, brazo[1])
		var mano := Molde.barra(Vector3(lado * 0.27, 1.16, 0.03), Vector3(lado * 0.27, 0.90, -0.06), 0.050, 0.036, 6)
		pon.call(mano[0], torso, mano[1])
	if a.get("tunica", false):
		pon.call(Molde.tubo([[0.52, 0.215, 0.18], [0.90, 0.180, 0.14], [1.02, 0.180, 0.14]], 2.0, 9), pierna, aqui)
	pon.call(Molde.tubo([[0.80, 0.180, 0.135], [1.30, 0.195, 0.128], [1.46, 0.185, 0.11], [1.53, 0.08, 0.08]], 2.0, 9), torso, aqui)
	if a.has("chaqueta") and not a.get("cierre", false):
		pon.call(Molde.tubo([[0.82, 0.040, 0.02], [1.30, 0.055, 0.02], [1.48, 0.050, 0.02]], 3.0, 6), a.get("interior", Color("b9b6ae")), Transform3D(Basis(), Vector3(0, 0, -0.122)))
	elif a.has("chaleco"):
		pon.call(Molde.tubo([[0.98, 0.192, 0.148], [1.36, 0.206, 0.148]], 2.4, 9), a.chaleco, aqui)
	if a.has("panuelo"):
		pon.call(Molde.tubo([[1.42, 0.10, 0.10], [1.50, 0.115, 0.115], [1.57, 0.085, 0.085]], 2.0, 8), (a.panuelo as Color).lerp(a.get("panuelo_b", a.panuelo), 0.3), aqui)
	var piel: Color = (a.get("piel", PIELES[0]) as Color).lightened(0.16)
	var pelo: Color = (a.get("pelo", NEGRO_PELO) as Color).lightened(0.14)
	pon.call(Molde.tubo([[1.50, 0.05, 0.055], [1.58, 0.065, 0.082], [1.70, 0.076, 0.094], [1.78, 0.070, 0.084], [1.82, 0.035, 0.042]], 2.0, 10), piel, Transform3D(Basis(), Vector3(0, 0, -0.02)))
	match String(a.get("barba", "")):
		"larga": pon.call(Molde.tubo([[1.46, 0.030, 0.022], [1.54, 0.056, 0.042], [1.62, 0.072, 0.060]], 2.0, 8), pelo, Transform3D(Basis(), Vector3(0, 0, -0.080)))
		"media": pon.call(Molde.tubo([[1.53, 0.040, 0.034], [1.62, 0.072, 0.058]], 2.0, 8), pelo, Transform3D(Basis(), Vector3(0, 0, -0.068)))
		"perilla": pon.call(Molde.tubo([[1.54, 0.020, 0.020], [1.63, 0.032, 0.020]], 2.0, 6), pelo, Transform3D(Basis(), Vector3(0, 0, -0.092)))
	var tono: Color = Color(a.get("tono_sombrero", Color("26231f")))
	match String(a.get("sombrero", "")):
		"pakol": pon.call(Molde.tubo([[1.70, 0.092, 0.112], [1.73, 0.108, 0.128], [1.77, 0.108, 0.128], [1.83, 0.092, 0.11]], 2.0, 9), tono, aqui)
		"turbante": pon.call(Molde.tubo([[1.71, 0.09, 0.11], [1.76, 0.115, 0.13], [1.82, 0.10, 0.12], [1.86, 0.03, 0.04]], 2.0, 9), tono, aqui)
		"gorra":
			pon.call(Molde.tubo([[1.72, 0.086, 0.104], [1.79, 0.082, 0.098], [1.83, 0.03, 0.036]], 2.0, 9), tono, aqui)
			pon.call(Molde.tubo([[1.722, 0.07, 0.06], [1.735, 0.07, 0.06]], 2.4, 8), tono, Transform3D(Basis(), Vector3(0, 0, -0.14)))
		"panama":
			pon.call(Molde.tubo([[1.725, 0.165, 0.19], [1.74, 0.165, 0.19]], 2.0, 12), tono, aqui)
			pon.call(Molde.tubo([[1.74, 0.096, 0.116], [1.765, 0.095, 0.115]], 2.0, 9), Color("1e1c1b"), aqui)
			pon.call(Molde.tubo([[1.765, 0.092, 0.112], [1.85, 0.078, 0.098]], 2.0, 9), tono, aqui)
		_:
			if a.get("corte", "") != "rapado":
				pon.call(Molde.tubo([[1.66, 0.079, 0.080], [1.74, 0.083, 0.086], [1.81, 0.066, 0.078], [1.84, 0.02, 0.025]], 2.0, 9), pelo, Transform3D(Basis(), Vector3(0, 0, 0.012)))
	var malla := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	malla.surface_set_material(0, mat)
	_lejanas[clave] = malla
	return malla
