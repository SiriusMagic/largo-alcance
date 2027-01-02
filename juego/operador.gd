class_name Operador
extends Muneco
## El soldado de verdad: el cuerpo con huesos de `Soldado`, movido por la misma animación de siempre.
## `detallado` antes de entrar a la escena: el de la base. Sin eso es el liviano, para la partida.

const NUEVOS := [&"chaleco", &"chaleco_ligero", &"chaleco_pesado", &"blindado_oculto", &"blindado_liso", &"blindado_asalto", &"pechera_cuatro", &"pechera_alforjas"]
const LADOS := [-1.0, 1.0]
const SUELO := 0.076          ## del tobillo a la suela
## Cómo quedan los accesorios viejos sobre la cabeza nueva
const EN_LA_CABEZA := Vector3(0.0, 0.040, -0.040)

enum Manos {CRUZADO, LADOS_SUELTOS, SENTADO}

var detallado := false
var soldado: Soldado
var _pose := Manos.CRUZADO
var _tocado := Node3D.new()       ## lo que va en la cabeza
var _encima := Node3D.new()       ## lo que va en el torso
var _rifle_modelo: Node3D         ## el rifle largo, uno solo: va de las manos a la espalda
var _hombro_atras := false
var _come: Array = []             ## muñecas mientras come o se cura
var _musleras: Array[Node3D] = [] ## protección de las piernas, si el chaleco la trae
var _esfera: Node3D                ## la del reloj: se esconde con el brazo
var _pegados: Array = []          ## [nodo, hueso]: lo que sigue a un hueso, como el cuchillo del muslo o los crampones
var _g: Array[Transform3D] = []


func rehacer(nuevo: Dictionary) -> void:
	_tocado = Node3D.new()
	_encima = Node3D.new()
	_come = []
	_pose = Manos.CRUZADO
	super(nuevo)


func _armar() -> void:
	add_child(_cuerpo)
	_cuerpo.position.y = CADERA
	_cuello.position.y = 0.695
	_cuerpo.add_child(_cuello)
	_brazos.position.y = 0.50
	_cuerpo.add_child(_brazos)
	for lado: float in LADOS:
		var muslo := Node3D.new()
		_cuerpo.add_child(muslo)
		var rodilla := Node3D.new()
		muslo.add_child(rodilla)
		_muslos.append(muslo)
		_rodillas.append(rodilla)
	_rifle_espalda = Node3D.new()
	_cuerpo.add_child(_rifle_espalda)
	_rifle_manos = Node3D.new()
	_brazos.add_child(_rifle_manos)
	_brazos.add_child(_aparato)
	soldado = Soldado.new(detallado)
	soldado.vestir(traje, _lo_que_lleva())
	add_child(soldado)
	add_child(_tocado)
	add_child(_encima)
	_accesorios()
	_patas.clear()
	_rifle_modelo = Armeria.del_sitio(traje, &"rifle", detallado)
	add_child(_rifle_modelo)
	_poner_patas(_rifle_modelo, &"rifle", &"bipode")
	if traje.get(&"larga", &"") != &"":
		_colgada = Armeria.del_sitio(traje, &"larga", detallado)
		add_child(_colgada)
	for cual: StringName in [&"pistola", &"larga"]:
		if traje.get(cual, &"") == &"":
			continue
		var modelo := Armeria.del_sitio(traje, cual, detallado)
		add_child(modelo)
		_de_apoyo[cual] = modelo
		if cual == &"larga":
			_poner_patas(modelo, cual, &"bipode_larga")
	_g.resize(14)
	animar(0.0, 0.0)


var _patas := {}                 ## ranura -> Bipode, de las armas que lo llevan

func _poner_patas(modelo: Node3D, ranura: StringName, pieza: StringName) -> void:
	var b := Bipode.de(modelo, traje.get(ranura, &"rifle" if ranura == &"rifle" else &""), traje.get(pieza, &"") != &"")
	if b != null:
		_patas[ranura] = b


## Abre las patas del arma que tiene en las manos donde tocan, o las recoge con INF.
func apoyar(punto: Vector3, delta: float) -> void:
	for ranura: StringName in _patas:
		(_patas[ranura] as Bipode).avanzar(punto != Vector3.INF and ranura == arma, punto, delta)


const DE_CERCA: Array[StringName] = [&"parche_brazo", &"parche_brazo_borde", &"parche_pecho", &"parche_pecho_borde", &"reloj", &"auricular", &"pistola_funda"]
const DE_MEDIO: Array[StringName] = [&"cinturon", &"rodilleras", &"pistolera"]


## Con doce a la vista cada pedazo cuenta: lo menudo se dibuja solo de cerca, donde se nota, y el resto se simplifica antes.
func aligerar() -> void:
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var nombre := StringName(malla.name)
		var hasta := 0.0
		if nombre in [&"montura", &"riel"]:
			hasta = 0.0                   # se va con la mira que sostiene
		elif nombre in DE_CERCA or malla.get_parent().name == &"cuchillo":
			hasta = 13.0
		elif nombre in DE_MEDIO:
			hasta = 32.0
		elif malla.get_parent() is not Skeleton3D and malla.mesh != null:
			var grande := malla.mesh.get_aabb().get_longest_axis_size()
			hasta = 13.0 if grande < 0.10 else (30.0 if grande < 0.22 else 0.0)
		malla.visibility_range_end = hasta
		malla.visibility_range_end_margin = 1.0 if hasta > 0.0 else 0.0
		malla.lod_bias = 0.45


func _lo_que_lleva() -> Array[StringName]:
	var cabeza: StringName = traje.get(&"cabeza", &"")
	var cara: StringName = traje.get(&"cara", &"")
	var va: Array[StringName] = [&"camisa", &"pantalon", &"cabeza", &"botas", &"cinturon", &"pistolera", &"manos"]
	if traje.get(&"guantes", &"finos") != &"sin_guantes":
		va.append(&"guantes")
	if traje.get(&"pantalon", &"reforzado") in [&"reforzado", &"negro_p"]:
		va.append(&"rodilleras")
	if Blindaje.modelo(traje.get(&"portaplacas", &"chaleco")) in NUEVOS:
		va.append(Blindaje.modelo(traje.get(&"portaplacas", &"chaleco")))
	match cabeza:
		&"boonie", &"gorra":
			va.append(cabeza)
			va.append(&"pelo")       # la nuca
		&"casco", &"casco_ligero", &"casco_pesado":
			va.append(&"casco")
			va.append(&"pelo")
		&"", &"coleta", &"rizos", &"gorro":
			if traje.get(&"bajo_casco", &"") in [&"", &"nada_bajo"]:
				va.append(&"pelo")
	if _encapuchado():
		va.erase(&"pelo")
	if traje.get(&"oidos", &"") != &"" and traje[&"oidos"] != &"orejeras":
		va.append(&"auricular")
	if not cara in Prendas.MASCARAS:
		if traje.get(&"bufanda", &"bufanda_verde") != &"sin_bufanda" or cara != &"":
			va.append(&"bufanda")
		if traje.get(&"gafas", &"") != &"puestas" and traje.get(&"accesorio", &"gafas_claras") == &"gafas_claras" and not traje.get(&"lentes", false):
			va.append(&"gafas")
	if traje.get(&"mochila", &"mochila_media") != &"":
		va.append(&"mochila")
	if traje.get(&"pistola", &"") != &"":
		va.append(&"pistola_funda")
	if traje.get(&"reloj", &"tactico") != &"sin_reloj":
		va.append(&"reloj")
	if traje.get(&"parche", &"bandera") != &"sin_parche":
		va.append_array([&"parche_brazo", &"parche_brazo_borde"] as Array[StringName])
		if Blindaje.modelo(traje.get(&"portaplacas", &"chaleco")) in [&"chaleco", &"chaleco_pesado", &"blindado_asalto", &"chaleco_ligero", &"blindado_liso"]:
			va.append_array([&"parche_pecho", &"parche_pecho_borde"] as Array[StringName])
	return va


## Lo que sigue siendo de las piezas de antes: máscaras, nocturnas, hojarasca, collares, radio y botiquín.
func _accesorios() -> void:
	var m := Molde.new()
	var cabeza: StringName = traje.get(&"cabeza", &"")
	if not cabeza in ([&"", &"boonie", &"gorra", &"casco", &"casco_ligero", &"casco_pesado"] as Array[StringName]) + (PEINADOS if _encapuchado() else []):
		_sombrero(m)
	if _encapuchado():
		_pasamontanas()
	else:
		Prendas.bajo_casco(m, traje.get(&"bajo_casco", &""), _camo(), cabeza != &"")
	if traje.get(&"cara", &"") in Prendas.MASCARAS:
		Funda.mascara(m, traje[&"cara"], Transform3D(Basis.from_scale(Vector3.ONE * 1.10), Vector3(0, 1.625, 0) + EN_LA_CABEZA).affine_inverse(), Funda.TELA if _encapuchado() else 0.0, not cabeza in ([&""] as Array[StringName]) + PEINADOS)
		for pieza: Array in [[&"auricular", 1.60, 9.0], [&"casco", 0.0, 1.750]]:
			if soldado.piezas.has(pieza[0]):
				soldado.piezas[pieza[0]].mesh = Funda.sin_lo_de_la_cara(soldado.piezas[pieza[0]].mesh, pieza[1], pieza[2])
	else:
		Prendas.accesorio(m, traje.get(&"accesorio", &""))
		if traje.get(&"lentes", false):
			_aros(m)
	_gafas(m)
	m.en(_tocado)
	if traje.get(&"oidos", &"") == &"orejeras":
		_diadema()
	var de_antes := _cuerpo
	_cuerpo = _encima
	var t := Molde.new()
	Prendas.cuello(t, traje.merged({&"bufanda": &""}, true), 0.030)
	var peto: StringName = traje.get(&"portaplacas", &"chaleco")
	Blindaje.piezas(t, peto, _tela_chaleco(), _camo())
	_musleras.clear()
	if Blindaje.nivel(peto, &"piernas") > 0:
		for lado: float in LADOS:
			var eje := Node3D.new()
			add_child(eje)
			var p := Molde.new()
			Blindaje.muslera(p, _tela_chaleco(), lado)
			p.en(eje)
			_musleras.append(eje)
	t.en(_encima)
	_pegados.clear()
	_esfera = null
	if not traje.get(&"filo", &"cuchillo") in [&"", &"navaja"]:
		_pegar(Muneco.envainado(traje), Soldado.MUSLO_I, Transform3D(Basis(Vector3.UP, PI), Vector3(-0.252, 0.915, -0.070)))
	var bota: StringName = traje.get(&"botas", &"montana")
	for i in 2:
		var en_pie := Complementos.pie(bota, LADOS[i])
		if en_pie != null:
			_pegar(en_pie, Soldado.PIE_I + i * 3, en_pie.transform)
		var en_cana := Complementos.cana(bota, LADOS[i])
		if en_cana != null:
			_pegar(en_cana, Soldado.PIERNA_I + i * 3, en_cana.transform)
	var esfera := Complementos.reloj(traje.get(&"reloj", &"tactico"))
	if esfera != null:
		_pegar(esfera, Soldado.ANTEBRAZO_I)
		_esfera = _pegados[-1][0]
	_de_rol()
	_panel_en_la_tapa()
	var cuello := _cuello
	_cuello = _tocado
	_hojarasca()
	_cuello = cuello
	_cuerpo = de_antes


const PEINADOS: Array[StringName] = [&"coleta", &"rizos"]

func _encapuchado() -> bool:
	return String(traje.get(&"bajo_casco", &"")).begins_with("pasamontanas")


## El pasamontañas va en los huesos de la cabeza y el cuello, pegado a la piel y debajo de lo demás.
func _pasamontanas() -> void:
	var suya: MeshInstance3D = soldado.piezas[&"cabeza"]
	var malla := MeshInstance3D.new()
	malla.name = &"pasamontanas"
	malla.mesh = Funda.pasamontanas()
	malla.skin = suya.skin
	malla.material_override = Colores.tela({&"pasamontanas": Color("26282a"), &"pasamontanas_a": Color("a08c66")}.get(traje[&"bajo_casco"], Color("cfd4d6")), 5.0)
	malla.cast_shadow = suya.cast_shadow
	soldado.hueso.add_child(malla)
	malla.skeleton = NodePath("..")
	soldado.piezas[&"pasamontanas"] = malla


## Los gorros y peinados de los contactos, a la medida de la cabeza nueva: van en metros del cuerpo de pie.
func _sombrero(m: Molde) -> void:
	var cual: StringName = traje.get(&"cabeza", &"")
	var a := Transform3D(Basis.from_scale(Vector3.ONE * 1.10), Vector3(0, 1.625, 0) + EN_LA_CABEZA).affine_inverse()
	var pelo := Colores.tela(traje.get(&"pelo", Color("2c211a")))
	match cual:
		&"gorro":
			# De lana, con la vuelta doblada y un poco caído atrás
			var tela := Colores.tela(Color("4a4a40"))
			var caido := a * Transform3D(Basis(Vector3.RIGHT, 0.17), Vector3(0, 1.765, -0.058))
			m.poner(Molde.tubo([[-0.020, 0.088, 0.111], [-0.017, 0.0945, 0.1175], [0.016, 0.0955, 0.1185], [0.020, 0.090, 0.112]], 2.1, 24), Colores.tela(Color("57574b")), caido)
			m.poner(Molde.tubo([[0.012, 0.090, 0.112], [0.040, 0.0885, 0.110], [0.064, 0.077, 0.096], [0.082, 0.055, 0.069], [0.093, 0.026, 0.033], [0.096, 0.006, 0.008]], 2.1, 24), tela, caido)
		&"capucha":
			var tela := _tela_torso()
			var filas := [[1.545, 0.128, 0.118, -0.012, 0.85], [1.590, 0.112, 0.112, -0.028, 0.80], [1.640, 0.106, 0.116, -0.040, 0.82], [1.700, 0.109, 0.124, -0.044, 0.84], [1.755, 0.109, 0.127, -0.046, 0.78], [1.800, 0.101, 0.121, -0.050, 0.62], [1.835, 0.080, 0.100, -0.056, 0.40], [1.857, 0.046, 0.060, -0.060, 0.0], [1.863, 0.004, 0.005, -0.060, 0.0]]
			m.poner(Molde.abierto(filas), tela, a)
			# El borde, enrollado alrededor de la cara
			for lado: float in LADOS:
				for k in 7:
					var de: Array = filas[k]
					var al: Array = filas[k + 1]
					var tramo := Molde.barra(Vector3(sin(de[4]) * de[1] * lado, de[0], -cos(de[4]) * de[2] + de[3]), Vector3(sin(al[4]) * al[1] * lado, al[0], -cos(al[4]) * al[2] + al[3]), 0.0065, 0.0065, 7)
					m.poner(tramo[0], tela, a * (tramo[1] as Transform3D))
		&"rizos":
			# Rizos cortos pegados a la cabeza, sin tapar la frente
			for k in 120:
				var alto := 1.0 - 1.15 * (k + 0.5) / 120.0
				var giro := k * 2.39996
				var ancho := sqrt(1.0 - alto * alto)
				var p := Vector3(cos(giro) * ancho * 0.083, 1.748 + alto * 0.090, -0.056 + sin(giro) * ancho * 0.103)
				if (p.z < -0.075 and p.y < 1.792) or (absf(p.x) > 0.055 and p.z < -0.045 and p.y < 1.765):
					continue
				var t := 0.013 + 0.004 * sin(k * 7.3)
				m.poner(Molde.bola(t, t * 0.9, t), pelo, a * Transform3D(Basis(), p))
		&"coleta":
			# Pelo recogido: el de la cabeza, la liga y la cola que cae a la nuca
			m.poner(Molde.abierto([[1.665, 0.071, 0.052, -0.006, 1.75], [1.700, 0.090, 0.098, -0.040, 1.85], [1.740, 0.0905, 0.110, -0.052, 1.35], [1.775, 0.088, 0.110, -0.054, 0.75], [1.795, 0.083, 0.106, -0.055, 0.0], [1.820, 0.069, 0.088, -0.056, 0.0], [1.838, 0.044, 0.056, -0.056, 0.0], [1.845, 0.004, 0.005, -0.056, 0.0]]), pelo, a)
			m.poner(Molde.bola(0.017, 0.017, 0.012), Colores.liso(Color("1c1c1e"), 0.7), a * Transform3D(Basis(), Vector3(0, 1.775, 0.060)))
			var puntos: Array[Vector3] = [Vector3(0, 1.777, 0.058), Vector3(0, 1.772, 0.088), Vector3(0, 1.735, 0.103), Vector3(0, 1.680, 0.098), Vector3(0, 1.630, 0.088), Vector3(0, 1.600, 0.084)]
			var gruesos: Array[float] = [0.012, 0.020, 0.024, 0.021, 0.013, 0.003]
			for k in 5:
				var tramo := Molde.barra(puntos[k], puntos[k + 1], gruesos[k], gruesos[k + 1], 9)
				m.poner(tramo[0], pelo, a * (tramo[1] as Transform3D))
				m.poner(Molde.bola(gruesos[k + 1], gruesos[k + 1], gruesos[k + 1]), pelo, a * Transform3D(Basis(), puntos[k + 1]))
		_:
			super(m)


## `en`: dónde va con el cuerpo en reposo, de pie y con los pies en el suelo.
func _pegar(nodo: Node3D, hueso: int, en := Transform3D.IDENTITY) -> void:
	var eje := Node3D.new()
	nodo.transform = en
	eje.add_child(nodo)
	add_child(eje)
	_pegados.append([eje, hueso])


## Las gafas nocturnas, a la medida del casco nuevo: la placa del frente, la bisagra y el puente que une los dos tubos. En metros de la cabeza
## de _tocado. Las medidas heredadas eran del casco de antes, más grande, y por eso quedaban a diez centímetros del nuevo, en el aire.
const BISAGRA := Vector3(0, 0.113, -0.148)

func _gafas(m: Molde) -> void:
	var como: StringName = traje.get(&"gafas", &"")
	if como == &"" or not traje.get(&"cabeza", &"") in Inventario.CON_MONTURA:
		return
	var negro := Colores.polimero()
	# La placa entra en el casco, y la bisagra sale de ella
	m.poner(Molde.bloque(Vector3(0.036, 0.044, 0.030), 5.0), negro, Transform3D(Basis(Vector3.RIGHT, -0.12), BISAGRA + Vector3(0, 0.0, 0.020)))
	m.poner(Molde.tubo([[-0.020, 0.0085, 0.0085], [0.020, 0.0085, 0.0085]], 2.0, 12), negro, Transform3D(Basis(Vector3.BACK, PI * 0.5), BISAGRA))
	var base := Transform3D(Basis(Vector3.RIGHT, 0.0 if como == &"puestas" else 2.45), BISAGRA)
	m.poner(Molde.bloque(Vector3(0.026, 0.066, 0.020), 5.0), negro, base * Transform3D(Basis(), Vector3(0, -0.030, -0.002)))
	m.poner(Molde.bloque(Vector3(0.064, 0.016, 0.022), 5.0), negro, base * Transform3D(Basis(), Vector3(0, -0.056, -0.004)))
	for x: float in [-0.029, 0.029]:
		m.poner(Molde.tubo([[-0.026, 0.015, 0.015], [-0.020, 0.0195, 0.0195], [0.026, 0.0185, 0.0185], [0.032, 0.023, 0.023], [0.058, 0.023, 0.023]], 2.0, 14), negro, base * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, -0.066, 0.0)))
		m.poner(Molde.tubo([[0.058, 0.0175, 0.0175], [0.059, 0.0165, 0.0165]], 2.0, 14), Colores.liso(Color("2f6b45"), 0.15, 0.4), base * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, -0.066, 0.0)))


## La de las orejeras, tendida sobre lo que lleve en la cabeza. Con el sombrero de ala pasa por la nuca: por arriba cortaría el ala.
func _diadema() -> void:
	var a := Transform3D(Basis.from_scale(Vector3.ONE * 1.10), Vector3(0, 1.625, 0) + EN_LA_CABEZA)
	var cabeza: StringName = traje.get(&"cabeza", &"")
	var mallas: Array = []
	for que: StringName in [&"cabeza", &"pelo", &"casco", &"gorra", &"pasamontanas"]:
		if soldado.piezas.has(que):
			mallas.append([soldado.piezas[que].mesh, Transform3D(), 0.008 if que == &"gorra" else 0.0])
	for malla: MeshInstance3D in _tocado.find_children("*", "MeshInstance3D", true, false):
		mallas.append([malla.mesh, a * malla.transform, 0.0])
	var con_ala := cabeza == &"boonie"
	var copas := Node3D.new()
	copas.position.y = -Diadema.BAJA / 1.10 if con_ala else 0.0
	_tocado.add_child(copas)
	var c := Molde.new()
	Prendas.auriculares(c, &"orejeras", false)
	c.en(copas)
	var clave := [detallado, cabeza, traje.get(&"bajo_casco", &""), traje.get(&"cara", &""), traje.get(&"accesorio", &""), traje.get(&"lentes", false)]
	var m := Molde.new()
	m.poner(Diadema.cinta(clave, mallas, con_ala), Colores.metal(), a.affine_inverse())
	m.en(_tocado)


func _aros(m: Molde) -> void:
	var aro := Colores.liso(Color("17181a"), 0.4)
	for lado: float in LADOS:
		for k in 12:
			var c := Vector3(lado * 0.031, 0.058, -0.112)
			var arco := Molde.barra(c + Vector3(cos(TAU * k / 12.0) * 0.022, sin(TAU * k / 12.0) * 0.016, 0), c + Vector3(cos(TAU * (k + 1) / 12.0) * 0.022, sin(TAU * (k + 1) / 12.0) * 0.016, 0), 0.0024, 0.0024, 6)
			m.poner(arco[0], aro, arco[1])
		var pata := Molde.barra(Vector3(lado * 0.053, 0.060, -0.110), Vector3(lado * 0.082, 0.062, 0.0), 0.0022, 0.0022, 6)
		m.poner(pata[0], aro, pata[1])
	m.poner(Molde.bloque(Vector3(0.018, 0.004, 0.004), 4.0), aro, Transform3D(Basis(), Vector3(0, 0.062, -0.113)))


## De pie, con el rifle cruzado al pecho; sin rifle, los brazos a los lados.
func posar(con_rifle := true) -> void:
	_posado = true
	_pose = Manos.CRUZADO if con_rifle else Manos.LADOS_SUELTOS
	_seguir()


func sentar() -> MeshInstance3D:
	_sentado = true
	_posado = true
	_pose = Manos.SENTADO
	var m := Molde.new()
	var punta := Vector3(0.20, 0.27, -1.06)
	var palo := Molde.barra(Vector3(0.14, 0.10, -0.24), punta, 0.0075, 0.0045, 7)
	m.poner(palo[0], Colores.madera(), palo[1])
	m.en(_encima)
	var dulce := MeshInstance3D.new()
	dulce.mesh = Molde.tubo([[-0.026, 0.016, 0.016], [-0.020, 0.024, 0.024], [0.020, 0.024, 0.024], [0.026, 0.016, 0.016]], 2.0, 14)
	dulce.material_override = Colores.liso(Color("f6f0e4"), 0.85).duplicate()
	dulce.position = punta
	dulce.rotation = Vector3(PI * 0.5, 0, 0)
	_encima.add_child(dulce)
	animar(0.0, 0.0)
	return dulce


## Lo que come, bebe o se pone. Las manos lo siguen solas.
func tomar(forma: StringName) -> void:
	var antes := _brazos_usa
	super(forma)
	if antes != null and is_instance_valid(antes):
		antes.visible = false
	var a_la_boca := forma in [&"lata", &"racion", &"bocado", &"botella", &"cantimplora", &"pastillas"]
	_come = [Vector3(-0.150, -0.240, -0.265) if a_la_boca else Vector3(-0.040, -0.150, -0.330), Vector3(0.050, 0.075, -0.265) if a_la_boca else Vector3(0.020, -0.075, -0.340)]
	if forma == &"caja":
		_come = [Vector3(-0.300, -0.160, -0.330), Vector3(0.300, -0.160, -0.330)]
	elif forma == &"placa":
		_come = [Vector3(-0.140, -0.110, -0.345), Vector3(0.130, -0.110, -0.345)]


## Aquí no hay brazos de tubo: los pone el esqueleto.
func _par_de_brazos(_en: Node3D, _izquierdo: Array, _derecho: Array, _con_bolsillo := true) -> void:
	pass


func animar(rapidez: float, delta: float, postura := 0, ladear := 0.0, mirada := Vector2.ZERO) -> void:
	# La base mueve los ejes; las armas y los brazos van aparte
	var armas := _de_apoyo
	var colgada := _colgada
	_de_apoyo = {}
	_colgada = null
	super(rapidez, delta, postura, ladear, mirada)
	_de_apoyo = armas
	_colgada = colgada
	_seguir()


# --- Del eje al hueso ----------------------------------------------------------------

static func _en_torno(p: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, p - b * p)


func _seguir() -> void:
	if soldado == null or _g.size() < 14:
		return
	if vuelo != &"":
		_en_el_aire()
		return
	var r := soldado.reposo
	var de_pie := maxf(0.0, 1.0 - _agachado - _acostado)
	var tumbado := _acostado
	var c := _cuerpo.transform * Transform3D(Basis(), Vector3(0, -CADERA, 0))
	if tumbado > 0.0:
		c.origin.y += 0.045 * tumbado
	if _posado and not _sentado:
		c = _en_torno(Vector3(0, 0.95, 0), Basis.from_euler(Vector3(sin(_reposo * 1.5) * 0.004, 0, sin(_reposo * 0.7) * 0.004)))
	_g[Soldado.CUERPO] = c
	_piernas(c, r, de_pie)
	if not _sentado and monta == &"" and tumbado < 1.0:
		# Los pies siempre pisan: se sube o se baja el cuerpo entero hasta que la suela toque
		var bajo := INF
		for i in 2:
			var k := 8 + i * 3
			for p: Vector3 in [Vector3(0, -SUELO, 0.05), Vector3(0, -SUELO, -0.14)]:
				bajo = minf(bajo, (_g[k + 2] * (r[k + 2].origin + p)).y)
			bajo = minf(bajo, (_g[k + 1] * r[k + 1].origin).y - 0.055)
		var sube := Vector3(0, -bajo * (1.0 - tumbado), 0)
		for k in [Soldado.CUERPO, 8, 9, 10, 11, 12, 13]:
			_g[k].origin += sube
		c.origin += sube
	var giro := _cuello.basis if not _posado or _sentado else Basis.from_euler(Vector3(sin(_reposo * 0.41) * 0.02, sin(_reposo * 0.23) * 0.14, 0))
	# Cada quien con su cara: más ancha, más larga o más chica
	_g[Soldado.CABEZA] = c * _en_torno(r[Soldado.CABEZA].origin, giro * Basis.from_scale(traje.get(&"rostro", Vector3.ONE)))
	_tocado.transform = _g[Soldado.CABEZA] * Transform3D(Basis.from_scale(Vector3.ONE * 1.10), Vector3(0, 1.625, 0) + EN_LA_CABEZA)
	_encima.transform = c * Transform3D(Basis(), Vector3(0, CADERA, 0))
	_las_armas(c, r)
	soldado.poner(_g)
	for p: Array in _pegados:
		(p[0] as Node3D).transform = _g[p[1]]
	var se_ve := not sin_cabeza
	for cual: StringName in [&"cabeza", &"boonie", &"casco", &"gorra", &"pelo", &"gafas", &"auricular", &"bufanda", &"manos", &"guantes", &"reloj"]:
		if soldado.piezas.has(cual):
			(soldado.piezas[cual] as Node3D).visible = se_ve
	_tocado.visible = se_ve
	if _esfera != null:
		_esfera.visible = se_ve


func _piernas(c: Transform3D, r: Array[Transform3D], de_pie: float) -> void:
	for i in 2:
		var lado: float = LADOS[i]
		var k := 8 + i * 3
		var muslo := _muslos[i].rotation
		if _posado and not _sentado:
			muslo = Vector3.ZERO
		elif not _sentado and monta == &"":
			muslo.z = _acostado * lado * 0.06 - de_pie * lado * 0.085 * minf(_marcha * 3.0, 1.0)
		var rodilla := 0.0 if _posado and not _sentado else _rodillas[i].rotation.x
		_g[k] = c * _en_torno(r[k].origin, Basis.from_euler(muslo))
		if i < _musleras.size():
			_musleras[i].transform = _g[k]
		_g[k + 1] = _g[k] * _en_torno(r[k + 1].origin, Basis(Vector3.RIGHT, rodilla))
		# El pie se queda plano mientras se puede; atrás, empuja con la punta
		var inclina := -(muslo.x + rodilla + c.basis.get_euler().x)
		if _sentado:
			inclina = clampf(inclina, -0.5, 0.5)
		else:
			inclina = lerpf(clampf(inclina, -0.35, 0.55), -0.9, _acostado)
		_g[k + 2] = _g[k + 1] * _en_torno(r[k + 2].origin, Basis(Vector3.RIGHT, inclina))


## Dónde va cada arma y cómo la toman las manos.
func _las_armas(c: Transform3D, r: Array[Transform3D]) -> void:
	var al_frente := Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI)
	var hay_rifle: bool = traje.get(&"rifle", &"rifle") != &""
	var lista: StringName = arma if _de_apoyo.has(arma) else (&"rifle" if arma != &"manos" and hay_rifle else &"manos")
	if _posado:
		lista = &"rifle" if hay_rifle else (&"larga" if _de_apoyo.has(&"larga") else &"manos")
	var ocupado := usando > 0.02 and not _posado and not _come.is_empty()
	var con_el_largo := lista == &"rifle" and not solo_apoyo and not ocupado
	# En la espalda
	var con_bulto: bool = traje.get(&"mochila", &"mochila_media") != &""
	var atras := c * Transform3D(Basis.from_euler(Vector3(0.06, 0.5, -0.30)), Vector3(-0.12, 1.02, 0.42 if con_bulto else 0.215))
	var atras2 := c * Transform3D(Basis.from_euler(Vector3(0.06, -0.5, 0.36)), Vector3(0.15, 1.05, 0.44 if con_bulto else 0.225))
	_rifle_modelo.visible = not sin_cabeza and not solo_apoyo and (not _posado or _pose == Manos.CRUZADO)
	if monta != &"":
		# Las armas a la espalda y las manos en el manubrio, el volante o el de adelante
		_rifle_modelo.transform = atras
		if _colgada != null:
			_colgada.visible = true
			_colgada.transform = atras2
		for cual: StringName in _de_apoyo:
			(_de_apoyo[cual] as Node3D).visible = false
		if soldado.piezas.has(&"pistola_funda"):
			(soldado.piezas[&"pistola_funda"] as Node3D).visible = true
		for i in 2:
			_brazo(i, c, r, MONTA[monta][4 + i], Vector3(LADOS[i] * 0.9, -0.7, 0.35))
		return
	if _colgada != null:
		_colgada.visible = not sin_cabeza and (lista != &"larga" or ocupado) and _pose != Manos.SENTADO
		_colgada.transform = atras2
	for cual: StringName in _de_apoyo:
		(_de_apoyo[cual] as Node3D).visible = cual == lista and not ocupado and not sin_cabeza
	if soldado.piezas.has(&"pistola_funda"):
		(soldado.piezas[&"pistola_funda"] as Node3D).visible = lista != &"pistola" or ocupado
	if not con_el_largo:
		_rifle_modelo.transform = atras
	if ocupado:
		var va := 0.5 + 0.5 * sin(_reposo * 5.0)
		var boca: bool = _usa in [&"lata", &"racion", &"bocado"]
		var sube := smoothstep(0.0, 1.0, usando)
		if _usa == &"caja":
			va = 0.0
			sube = 1.0
		_brazos_usa.transform = Transform3D(Basis(Vector3.RIGHT, (0.32 * va if boca else 0.05 * va) * sube - (1.0 - sube) * 0.85), Vector3(0, 0.50, 0))
		var h := _cuerpo.transform * _brazos_usa.transform
		_brazo(0, c, r, h * (_come[0] as Vector3))
		_brazo(1, c, r, h * (_come[1] as Vector3))
		return
	if lista == &"manos" and (not _posado or _pose == Manos.CRUZADO):
		_manos_libres(c, r)
		return
	if _posado and _pose != Manos.CRUZADO:
		if _pose == Manos.SENTADO:
			var h := _encima.transform
			_brazo(1, c, r, h * Vector3(0.150, 0.075, -0.235))
			_brazo(0, c, r, h * Vector3(0.060, 0.100, -0.420))
		else:
			for i in 2:
				_brazo(i, c, r, c * Vector3(LADOS[i] * 0.335, 0.930, -0.075), Vector3(LADOS[i] * 0.5, 0.0, 1.0))
		return
	# Baja, cruzada delante del cuerpo; al apuntar sube al hombro y sigue a la vista
	var quieta := c * Soldado.RIFLE
	var bambolea := sin(_fase) * 0.05 * _marcha
	if bambolea != 0.0:
		quieta = c * _en_torno(Vector3(0, 1.35, 0), Basis.from_euler(Vector3(absf(bambolea) * 0.6, bambolea, 0))) * Soldado.RIFLE
	var k := 0.0 if _posado else maxf(_alza, _acostado)
	var alza_ojo := 1.605
	var alto := Transform3D(al_frente, Vector3(0.105, alza_ojo - 0.088, -0.640))
	var corre := 0.0
	var pieza: Node3D = _rifle_modelo
	if lista == &"larga":
		pieza = _de_apoyo[&"larga"]
		alto.origin = Vector3(0.105, alza_ojo - 0.070, -0.600)
	elif lista == &"pistola":
		pieza = _de_apoyo[&"pistola"]
		alto.origin = Vector3(0.020, 1.530, -0.560)
		quieta = c * Transform3D(Basis(Vector3.RIGHT, -0.95) * al_frente, Vector3(0.02, 1.12, -0.40))
	# Al apuntar manda la vista, no el pecho: se gira en torno a los hombros
	var hombros := c * Vector3(0, 1.46, 0)
	var mira := Basis(Vector3.RIGHT, apunte if not _posado else 0.0)
	var arriba := Transform3D(mira * alto.basis, hombros + mira * (alto.origin - Vector3(0, 1.46, 0)))
	var w := quieta.interpolate_with(arriba, smoothstep(0.0, 1.0, k)) if k > 0.0 else quieta
	w = Transform3D(w.basis.orthonormalized(), w.origin + Vector3(0, -(1.0 - smoothstep(0.0, 1.0, _saque)) * 0.12, 0))
	pieza.transform = w
	if k <= 0.001 and lista != &"pistola" and bambolea == 0.0:
		for i in range(1, 7):
			_g[i] = c
		return
	var agarra := w * Soldado.RIFLE.affine_inverse()
	if lista == &"pistola":
		# La derecha en la empuñadura y la izquierda la envuelve
		var d := w * Transform3D(Basis(), Vector3(0, -0.262, 0.030)) * Soldado.RIFLE.affine_inverse()
		_brazo(1, c, r, d * r[Soldado.MANO_D].origin, Vector3.INF, d.basis)
		_brazo(0, c, r, d * r[Soldado.MANO_D].origin + Vector3(-0.085, -0.045, -0.005))
		return
	_brazo(1, c, r, agarra * r[Soldado.MANO_D].origin, Vector3.INF, agarra.basis)
	# La izquierda se acerca por el guardamanos si el brazo no llega
	var corrida := w * Transform3D(Basis(), Vector3(0, 0.10 * k + corre, 0)) * Soldado.RIFLE.affine_inverse()
	_brazo(0, c, r, corrida * r[Soldado.MANO_I].origin, Vector3.INF, corrida.basis)


## Las dos armas a la espalda: los brazos se balancean al caminar; agachado van sobre la rodilla y acostado, delante para arrastrarse.
func _manos_libres(c: Transform3D, r: Array[Transform3D]) -> void:
	for i in 2:
		var va := sin(_fase + PI * i) * minf(_marcha, 1.2)
		var de_pie := Vector3(LADOS[i] * 0.315, 0.940 + 0.16 * maxf(0.0, va) + 0.05 * _marcha, -0.075 - 0.30 * va)
		var agachado := Vector3(LADOS[i] * 0.235, 1.080, -0.330 - 0.06 * va)
		var echado := Vector3(LADOS[i] * 0.270, 1.560, -0.300 - 0.10 * va)
		var p := de_pie.lerp(agachado, _agachado).lerp(echado, _acostado)
		_brazo(i, c, r, c * p, Vector3(LADOS[i] * 0.55, -0.35 * (_agachado + _acostado), 1.0))


## Dos huesos hasta la muñeca. `codo`: hacia dónde dobla (en el cuerpo). Sin `mano`, sigue al antebrazo.
func _brazo(i: int, c: Transform3D, r: Array[Transform3D], muneca: Vector3, codo := Vector3.INF, mano: Variant = null) -> void:
	doblar(_g, i, c, r, muneca, codo, mano)


## `estira`: cuántos metros puede acompañar el hombro si el brazo no llega.
static func doblar(_g: Array[Transform3D], i: int, c: Transform3D, r: Array[Transform3D], muneca: Vector3, codo := Vector3.INF, mano: Variant = null, estira := 0.09) -> void:
	var k := 1 + i * 3
	var h0 := r[k].origin
	var e0 := r[k + 1].origin
	var m0 := r[k + 2].origin
	var h := c * h0
	var a := h0.distance_to(e0)
	var b := e0.distance_to(m0)
	var va := muneca - h
	var largo := va.length()
	var dir := va / maxf(largo, 0.001)
	if largo > (a + b) * 0.985:
		# El hombro acompaña unos centímetros
		var falta := minf(largo - (a + b) * 0.985, estira)
		h += dir * falta
		largo = minf(largo - falta, (a + b) * 0.985)
		muneca = h + dir * largo
	largo = maxf(largo, absf(a - b) + 0.02)
	var hacia := c.basis * (codo if codo != Vector3.INF else Vector3(LADOS[i] * 0.75, -1.0, 0.25))
	hacia = (hacia - dir * hacia.dot(dir)).normalized()
	var x := (a * a - b * b + largo * largo) / (2.0 * largo)
	var y := sqrt(maxf(0.0, a * a - x * x))
	var e := h + dir * x + hacia * y
	var n0 := (e0 - h0).cross(m0 - e0).normalized()
	var n := (e - h).cross(muneca - e).normalized()
	_g[k] = _lleva(h0, e0 - h0, n0, h, e - h, n)
	_g[k + 1] = _lleva(e0, m0 - e0, n0, e, muneca - e, n)
	var bm: Basis = (mano as Basis).orthonormalized() if mano != null else _g[k + 1].basis
	_g[k + 2] = Transform3D(bm, muneca - bm * m0)


static func _marco(d: Vector3, n: Vector3) -> Basis:
	var y := d.normalized()
	var x := (n - y * n.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


static func _lleva(o0: Vector3, d0: Vector3, n0: Vector3, o: Vector3, d: Vector3, n: Vector3) -> Transform3D:
	var b := _marco(d, n) * _marco(d0, n0).inverse()
	return Transform3D(b, o - b * o0)


# --- En el aire (0.40.0) ----------------------------------------------------------------

## Cómo va el cuerpo: &"puerta", &"caida", &"ardilla" o &"vela". Vacío, en el suelo. Quien lo inclina es `Salto`, con el nodo entero.
var vuelo := &""
var freno := 0.0                  ## de 0 a 1, cuánto baja las manos con los mandos de la vela
var _pose_aire := PackedFloat32Array()
var _panel_estaba := false
var _alas: MeshInstance3D         ## las telas del traje ardilla
var _paquete: Node3D              ## el paracaídas plegado, en la espalda
var _por_delante: Node3D          ## la mochila, que en el salto va delante
## muslo hacia adelante, muslo hacia afuera, rodilla, muñeca (x, y, z), codo (x, y, z), cabeza hacia atrás
const POSES_DE_AIRE := {
	&"puerta": [0.55, 0.06, -0.85, 0.30, 1.22, -0.34, 0.8, -0.8, 0.2, 0.0],
	&"caida": [-0.10, 0.34, -0.95, 0.56, 1.70, -0.10, 1.0, 0.1, 0.35, 0.95],
	&"ardilla": [-0.04, 0.33, -0.06, 0.62, 1.11, 0.02, 0.2, 0.6, 1.0, 0.95],
	&"vela": [0.34, 0.05, -0.55, 0.27, 1.90, -0.06, 1.0, -0.5, 0.25, 0.10],
}


## Empieza a volar o cambia de postura. `con_mochila`: la que lleva pasa al frente.
func volar(como: StringName, con_traje := false) -> void:
	if vuelo == &"" and como != &"":
		_pose_aire = PackedFloat32Array(POSES_DE_AIRE[como])
		_panel_estaba = is_instance_valid(_panel) and _panel.visible
		mostrar_panel(false)          # va en la tapa de la mochila, que ahora está delante
		_paquete = Node3D.new()
		var m := Molde.new()
		var tela := Colores.tela(Color("4b4a38"))
		m.poner(Molde.bloque(Vector3(0.34, 0.50, 0.17), 6.0), tela, Transform3D(Basis(), Vector3(0, 1.26, 0.235)))
		m.poner(Molde.bloque(Vector3(0.30, 0.13, 0.05), 5.0), Colores.tela(Color("35352a")), Transform3D(Basis(), Vector3(0, 1.42, 0.325)))
		for lado: float in LADOS:
			for par: Array in [[Vector3(0.13, 1.48, 0.15), Vector3(0.14, 1.50, -0.10)], [Vector3(0.14, 1.50, -0.10), Vector3(0.15, 1.12, -0.20)], [Vector3(0.16, 1.02, 0.14), Vector3(0.17, 0.90, -0.12)]]:
				var correa := Molde.barra((par[0] as Vector3) * Vector3(lado, 1, 1), (par[1] as Vector3) * Vector3(lado, 1, 1), 0.018, 0.018, 6)
				m.poner(correa[0], Colores.tela(Color("2a2b26")), correa[1])
		m.en(_paquete)
		add_child(_paquete)
		if traje.get(&"mochila", &"mochila_media") != &"":
			_por_delante = Node3D.new()
			var b := Molde.new()
			b.poner(Molde.bloque(Vector3(0.34, 0.42, 0.20), 6.0), Colores.tela(Color("5f5a42")), Transform3D(Basis(), Vector3(0, 0.98, -0.30)))
			b.poner(Molde.bloque(Vector3(0.28, 0.17, 0.07), 5.0), Colores.tela(Color("514d39")), Transform3D(Basis(), Vector3(0, 0.90, -0.42)))
			b.en(_por_delante)
			add_child(_por_delante)
		if con_traje:
			_alas = MeshInstance3D.new()
			_alas.mesh = Vela.alas(Vector3(0.20, 1.47, 0.03), Vector3(0.62, 1.11, 0.02), Vector3(0.30, 0.50, 0.02), Vector3(0, 0.90, 0.02), Vector3(0.345, 0.14, 0.03))
			_alas.material_override = Vela.tela_material()
			_alas.visible = false
			add_child(_alas)
	elif como == &"" and vuelo != &"":
		for n: Node3D in [_paquete, _por_delante, _alas]:
			if n != null:
				n.queue_free()
		_paquete = null
		_por_delante = null
		_alas = null
		transform = Transform3D.IDENTITY
		mostrar_panel(_panel_estaba)
		if soldado.piezas.has(&"mochila"):
			(soldado.piezas[&"mochila"] as Node3D).visible = true
	vuelo = como


func _en_el_aire() -> void:
	var r := soldado.reposo
	var quiere := PackedFloat32Array(POSES_DE_AIRE[vuelo])
	if vuelo == &"vela":
		quiere[4] = lerpf(1.90, 1.16, freno)
		quiere[5] = lerpf(-0.06, -0.20, freno)
	if sin_cabeza:
		# Desde los ojos, las manos van un poco más adelante para que se vean
		match vuelo:
			&"caida":
				quiere[3] = 0.34
				quiere[4] = 2.02
				quiere[5] = -0.24
			&"vela":
				quiere[3] = 0.25
				quiere[4] = lerpf(1.76, 1.20, freno)
				quiere[5] = lerpf(-0.40, -0.34, freno)
	for i in quiere.size():
		_pose_aire[i] = lerpf(_pose_aire[i], quiere[i], 0.14)
	var q := _pose_aire
	var tiembla := 0.018 if vuelo in [&"caida", &"ardilla"] else 0.004
	var c := Transform3D.IDENTITY
	_g[Soldado.CUERPO] = c
	for i in 2:
		var lado: float = LADOS[i]
		var k := 8 + i * 3
		_g[k] = c * _en_torno(r[k].origin, Basis.from_euler(Vector3(q[0] + tiembla * sin(_reposo * 19.0 + i * 2.0), 0, lado * q[1])))
		if i < _musleras.size():
			_musleras[i].transform = _g[k]
		_g[k + 1] = _g[k] * _en_torno(r[k + 1].origin, Basis(Vector3.RIGHT, q[2]))
		_g[k + 2] = _g[k + 1] * _en_torno(r[k + 2].origin, Basis(Vector3.RIGHT, -0.85 if vuelo in [&"caida", &"ardilla"] else -0.35))
		var t := tiembla * sin(_reposo * 23.0 + i * 1.7)
		_brazo(i, c, r, c * Vector3(lado * q[3], q[4] + t, q[5] + t), Vector3(lado * q[6], q[7], q[8]))
	_g[Soldado.CABEZA] = c * _en_torno(r[Soldado.CABEZA].origin, Basis(Vector3.RIGHT, q[9]) * Basis.from_scale(traje.get(&"rostro", Vector3.ONE)))
	_tocado.transform = _g[Soldado.CABEZA] * Transform3D(Basis.from_scale(Vector3.ONE * 1.10), Vector3(0, 1.625, 0) + EN_LA_CABEZA)
	_encima.transform = c * Transform3D(Basis(), Vector3(0, CADERA, 0))
	# Las armas largas van amarradas a los lados del paracaídas, con el cañón hacia abajo
	var abajo := Basis(Vector3.RIGHT, 0.04) * Basis(Vector3.BACK, PI)
	_rifle_modelo.visible = not sin_cabeza and not solo_apoyo and traje.get(&"rifle", &"rifle") != &""
	_rifle_modelo.transform = Transform3D(abajo, Vector3(-0.235, 1.02, 0.20))
	if _colgada != null:
		_colgada.visible = not sin_cabeza
		_colgada.transform = Transform3D(abajo, Vector3(0.235, 1.02, 0.20))
	for cual: StringName in _de_apoyo:
		(_de_apoyo[cual] as Node3D).visible = false
	if soldado.piezas.has(&"pistola_funda"):
		(soldado.piezas[&"pistola_funda"] as Node3D).visible = true
	soldado.poner(_g)
	for p: Array in _pegados:
		(p[0] as Node3D).transform = _g[p[1]]
	for cual: StringName in [&"cabeza", &"boonie", &"casco", &"gorra", &"pelo", &"gafas", &"auricular", &"bufanda"]:
		if soldado.piezas.has(cual):
			(soldado.piezas[cual] as Node3D).visible = not sin_cabeza
	for cual: StringName in [&"manos", &"guantes", &"reloj"]:
		if soldado.piezas.has(cual):
			(soldado.piezas[cual] as Node3D).visible = true      # desde los ojos, aquí las manos sí se ven
	if soldado.piezas.has(&"mochila"):
		(soldado.piezas[&"mochila"] as Node3D).visible = false
	_tocado.visible = not sin_cabeza
	_paquete.visible = vuelo != &"vela" or not sin_cabeza
	if _por_delante != null:
		_por_delante.visible = not sin_cabeza
	if _esfera != null:
		_esfera.visible = true
	if _alas != null:
		_alas.visible = vuelo == &"ardilla"
		_alas.scale = Vector3(lerpf(_alas.scale.x, 1.0, 0.12), 1, 1) if _alas.visible else Vector3(0.45, 1, 1)
