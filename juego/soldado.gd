class_name Soldado
extends Node3D
## El cuerpo detallado: una malla con huesos hecha en `herramientas/blender`, con cada prenda aparte.
## Hay dos niveles, el de la base y el liviano de la partida. Quien lo mueve es `Operador`.
## La cabeza, las manos y el esqueleto parten de la figura de MakeHuman (CC0); el resto es propio.

enum {CUERPO, BRAZO_I, ANTEBRAZO_I, MANO_I, BRAZO_D, ANTEBRAZO_D, MANO_D, CABEZA, MUSLO_I, PIERNA_I, PIE_I, MUSLO_D, PIERNA_D, PIE_D}

const PADRE := [-1, 0, 1, 2, 0, 4, 5, 0, 0, 8, 9, 0, 11, 12]
## El rifle cruzado al pecho, como quedó en las manos al modelarlas.
const RIFLE := Transform3D(Vector3(-0.5162962, 0.4752660, 0.7124328), Vector3(0.7817119, 0.6013168, 0.1653621), Vector3(-0.3498068, 0.6422930, -0.6819787), Vector3(-0.2103104, 1.0609151, -0.3261233))
## El modelo del rifle llega acostado; aquí el cañón va a lo largo de Y y la mira hacia Z.
const DE_PIE := Transform3D(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3.ZERO)
const TELAS := [&"camisa", &"pantalon", &"chaleco", &"bolsa", &"sombrero", &"guante", &"bota", &"bota2", &"rodillera", &"bufanda", &"mochila", &"casco", &"reloj_correa", &"pelo"]

var hueso: Skeleton3D
var reposo: Array[Transform3D] = []     ## dónde está cada hueso en el modelo
var piezas := {}                        ## nombre -> malla
var _antes: Array[Transform3D] = []

static var _escenas := {}
static var _hechos := {}


static func escena(cual: String) -> PackedScene:
	if not _escenas.has(cual):
		_escenas[cual] = load("res://modelos/%s.glb" % cual)
	return _escenas[cual]


func _init(detallado := false, solo_brazos := false) -> void:
	var todo := escena("soldado" if detallado else "soldado_ligero").instantiate()
	hueso = todo.find_children("*", "Skeleton3D", true, false)[0]
	hueso.get_parent().remove_child(hueso)
	hueso.owner = null
	todo.free()
	add_child(hueso)
	for i in hueso.get_bone_count():
		reposo.append(hueso.get_bone_global_rest(i))
		_antes.append(Transform3D.IDENTITY)
	for malla: MeshInstance3D in hueso.get_children():
		if solo_brazos:
			# Los de la primera persona: ver herramientas/cortar_brazos.gd
			var corte := "res://modelos/brazos_%s.res" % malla.name
			if not ResourceLoader.exists(corte):
				hueso.remove_child(malla)
				malla.free()
				continue
			malla.mesh = load(corte)
		malla.owner = null
		piezas[StringName(malla.name)] = malla
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if detallado else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Pone cada hueso: `g` lleva del modelo en reposo al lugar donde va.
func poner(g: Array[Transform3D]) -> void:
	for i in g.size():
		var suyo: Transform3D = g[i] * reposo[i]
		var p: int = PADRE[i]
		if p >= 0:
			suyo = (g[p] * reposo[p]).affine_inverse() * suyo
		hueso.set_bone_pose_position(i, suyo.origin)
		hueso.set_bone_pose_rotation(i, suyo.basis.get_rotation_quaternion())


## Deja solo lo que lleva puesto y lo pinta. Las piezas que no van se borran: no gastan ni memoria ni dibujo.
func vestir(t: Dictionary, van: Array[StringName]) -> void:
	for cual: StringName in piezas.keys():
		var malla: MeshInstance3D = piezas[cual]
		if not cual in van:
			piezas.erase(cual)
			malla.queue_free()
			continue
		for k in malla.mesh.get_surface_count():
			malla.set_surface_override_material(k, material(StringName(malla.mesh.surface_get_material(k).resource_name), t))


static func _textura(cual: String) -> Texture2D:
	return load("res://modelos/%s.png" % cual)


static func _guardar(clave: Array, hace: Callable) -> Material:
	if not _hechos.has(clave):
		_hechos[clave] = hace.call()
	return _hechos[clave]


## Tela de un color, o con las manchas de un patrón.
static func tela(tono: Color, patron := &"", con := {}) -> ShaderMaterial:
	return _guardar(["tela", tono, patron, con], func() -> Material:
		var m := ShaderMaterial.new()
		m.shader = preload("res://juego/tela.gdshader")
		m.set_shader_parameter("manchas", _textura("camuflaje"))
		m.set_shader_parameter("trama", _textura("trama"))
		m.set_shader_parameter("liso", 1.0 if patron == &"" else 0.0)
		m.set_shader_parameter("tono_a", tono)
		if patron != &"":
			var tonos: Array = Vestuario.PATRONES[patron].tonos
			for k in 4:
				m.set_shader_parameter(["tono_a", "tono_b", "tono_c", "tono_d"][k], Color(tonos[k]))
		for que: String in con:
			m.set_shader_parameter(que, con[que])
		return m)


static func duro(tono: Color, con := {}) -> ShaderMaterial:
	return _guardar(["duro", tono, con], func() -> Material:
		var m := ShaderMaterial.new()
		m.shader = preload("res://juego/duro.gdshader")
		m.set_shader_parameter("manchas", _textura("camuflaje"))
		m.set_shader_parameter("pintado", 1.0)
		m.set_shader_parameter("tono", tono)
		for que: String in con:
			m.set_shader_parameter(que, con[que])
		return m)


## Lo que no cambia de color con la ropa: metal, correas, goma, suela.
static func varios() -> ShaderMaterial:
	return _guardar(["varios"], func() -> Material:
		var m := ShaderMaterial.new()
		m.shader = preload("res://juego/duro.gdshader")
		m.set_shader_parameter("manchas", _textura("camuflaje"))
		return m)


static func correas() -> ShaderMaterial:
	return _guardar(["correas"], func() -> Material:
		var m := varios().duplicate() as ShaderMaterial
		m.set_shader_parameter("correas", 1.0)
		return m)


static func lente() -> StandardMaterial3D:
	return _guardar(["lente"], func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.045, 0.035, 0.075)
		m.metallic = 0.75
		m.roughness = 0.08
		return m)


static func _es_ala(t: Dictionary) -> float:
	return 1.0 if t.get(&"cabeza", &"") in [&"boonie", &"gorra"] else 0.0


static func material(cual: StringName, t: Dictionary) -> Material:
	var patron: StringName = t.get(&"patron", &"arido")
	var tonos: Array = Vestuario.PATRONES[patron].tonos
	match cual:
		&"varios":
			return correas()
		&"camisa":
			match t.get(&"torso", &"combate"):
				&"polar":
					return tela(Color(tonos[1]).lerp(Color("5a5a4c"), 0.4), &"", {"hilos": 14.0, "relieve": 1.4})
				&"impermeable":
					return tela(Color(tonos[1]).darkened(0.12), &"", {"aspereza": 0.55, "brillo": 0.4, "relieve": 0.25})
				&"camiseta":
					return tela(Color("8c8567"))
				&"negra":
					return tela(Color("24282c"))
				&"parka":
					return tela(Color("d5dadd"))
			return tela(Color.WHITE, patron)
		&"pantalon":
			match t.get(&"pantalon", &"reforzado"):
				&"lluvia":
					return tela(Color(tonos[1]).darkened(0.18), &"", {"aspereza": 0.45, "brillo": 0.45, "relieve": 0.25})
				&"termico":
					return tela(Color(tonos[2]).lerp(Color("4a4d50"), 0.5), &"", {"hilos": 14.0, "relieve": 1.2})
				&"negro_p":
					return tela(Color("1f2327"))
				&"corto":
					return tela(Color.WHITE, patron, {"piel": t.get(&"piel", Color("8a654d"))})
			return tela(Color.WHITE, patron)
		&"chaleco", &"bolsa":
			var apaga := 0.0 if cual == &"chaleco" else 0.10
			match t.get(&"chaleco", &"oliva"):
				&"coyote":
					return tela(Color("84693f").darkened(apaga), &"", {"hilos": 17.0, "relieve": 1.1})
				&"carbon":
					return tela(Color("34363a").darkened(apaga), &"", {"hilos": 17.0, "relieve": 1.1})
				&"funda":
					return tela(Color.WHITE, patron, {"escala": 2.6, "hilos": 17.0, "relieve": 1.1})
			return tela(Color("6b6549").darkened(apaga), &"", {"hilos": 17.0, "relieve": 1.1})
		&"sombrero":
			return tela(Color.WHITE, patron, {"escala": 2.4, "encoge": -0.008 if t.get(&"cabeza", &"") == &"gorra" else 0.0})
		&"casco":
			match t.get(&"cabeza", &"casco"):
				&"casco_ligero":
					return duro(Color("6d6a4d"), {"aspereza": 0.7})
				&"casco_pesado":
					return duro(Color("3f4238"), {"aspereza": 0.7})
			return tela(Color.WHITE, patron, {"escala": 2.2})
		&"guante":
			return tela({&"gruesos": Color("33342f"), &"nieve_g": Color("c9cfd3")}.get(t.get(&"guantes", &"finos"), Color("6b5c45")), &"", {"hilos": 40.0})
		&"bota", &"bota2":
			var b: Color = Vestuario.TONO_BOTA.get(t.get(&"botas", &"montana"), Color("6a563f"))
			return tela(b if cual == &"bota" else b.darkened(0.22), &"", {"hilos": 52.0, "relieve": 0.45, "aspereza": 0.82})
		&"rodillera":
			return duro(Color("443f30"), {"aspereza": 0.86})
		&"bufanda":
			var u: StringName = t.get(&"bufanda", &"")
			return tela({&"bufanda_arena": Color("b49a6c"), &"bufanda_verde": Color("5f5d43"), &"bufanda_negra": Color("2a2c2e"), &"bufanda_roja": Color("8a2f2a")}.get(u, Color("6f6a4e")), &"", {"hilos": 11.0, "relieve": 1.5})
		&"mochila":
			return tela(Color.WHITE, patron, {"escala": 2.2, "hilos": 17.0, "relieve": 1.1}) if t.get(&"mochila", &"") != &"mochila_simple" else tela(Color("5c5a42"), &"", {"hilos": 17.0})
		&"piel", &"piel_mano":
			var piel: Color = t.get(&"piel", Color("8a654d"))
			return _guardar([cual, piel, t.get(&"pelo", Color("2c211a")), t.get(&"barba", true), _es_ala(t), t.get(&"cicatriz", 0), t.get(&"edad", 0.0)], func() -> Material:
				var m := ShaderMaterial.new()
				m.shader = preload("res://juego/piel.gdshader")
				m.set_shader_parameter("facciones", _textura("piel"))
				m.set_shader_parameter("con_facciones", 1.0 if cual == &"piel" else 0.0)
				m.set_shader_parameter("tono", piel.lightened(0.14))
				m.set_shader_parameter("pelo", t.get(&"pelo", Color("2c211a")))
				m.set_shader_parameter("barba", float(t.get(&"barba", true)))
				m.set_shader_parameter("edad", t.get(&"edad", 0.0) if cual == &"piel" else 0.0)
				if cual == &"piel" and t.get(&"cicatriz", 0) != 0:
					m.set_shader_parameter("cicatriz", FiguraVecino.CICATRIZ[t[&"cicatriz"]])
				m.set_shader_parameter("sombrero", _es_ala(t) if cual == &"piel" else 0.0)
				return m)
		&"ojo":
			return _guardar([cual], func() -> Material:
				var m := StandardMaterial3D.new()
				m.albedo_texture = _textura("ojo")
				m.albedo_color = Color(0.62, 0.62, 0.60)
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR   # la córnea del modelo es transparente
				m.roughness = 0.15
				return m)
		&"vidrio":
			return _guardar([cual], func() -> Material:
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.55, 0.60, 0.62, 0.16)
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.roughness = 0.05
				m.metallic_specular = 0.9
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				return m)
		&"lente":
			return lente()
		&"pelo":
			return tela(t.get(&"pelo", Color("2c211a")), &"", {"hilos": 9.0, "relieve": 1.6, "aspereza": 0.7, "brillo": 0.35, "encoge": 0.002 if t.get(&"cabeza", &"") == &"gorra" else 0.0})
		&"reloj_correa":
			return tela(Complementos.tono_reloj(t.get(&"reloj", &"tactico"), 0, Color("26272a")), &"", {"hilos": 40.0})
		&"reloj_caja":
			return duro(Complementos.tono_reloj(t.get(&"reloj", &"tactico"), 1, Color("2b2d30")), {"aspereza": 0.35})
		&"parche_parche_pecho", &"parche_parche_brazo":
			return _guardar(["parche", t.get(&"parche", &"bandera")], func() -> Material:
				var m := Colores.parche_propio(t.get(&"parche", &"bandera")).duplicate() as StandardMaterial3D
				m.uv1_scale = Vector3(1, -1, 1)
				m.uv1_offset = Vector3(0, 1, 0)
				return m)
	return Colores.liso(Color("8a4a7a"))


# --- El rifle largo ---------------------------------------------------------------

## Arma el rifle con sus piezas: mira, bípode, cargador y boca. `fino`, el que se ve de cerca.
static func rifle(con: Dictionary, abierto := false, fino := false) -> Node3D:
	var nodo := Node3D.new()
	var forma: Dictionary = Armeria.FORMAS[con.get(&"rifle", &"rifle")]
	var acabado: StringName = con.get(&"arma", &"fabrica")
	var patron: StringName = con.get(&"patron", &"arido")
	var tonos: Array = Vestuario.PATRONES[patron].tonos
	var pol := duro(forma.tono, {"aspereza": 0.68})
	var pol2 := duro(Color(forma.tono).darkened(0.10), {"aspereza": 0.60})
	var resto: Material = varios()
	match acabado:
		&"pintura":
			pol = duro(Color(tonos[0]), {"aspereza": 0.86, "camuflado": 1.0, "tono_b": Color(tonos[1]), "tono_c": Color(tonos[2])})
			pol2 = pol
		&"cinta":
			pol = duro(Color("7c6c4b"), {"aspereza": 0.92})
		&"negro_mate":
			pol = duro(Color("1f2123"), {"aspereza": 0.85})
			pol2 = pol
		&"arena_lisa":
			pol = duro(Color("a08c63"), {"aspereza": 0.8})
			pol2 = duro(Color("85734f"), {"aspereza": 0.8})
		&"verde_monte":
			pol = duro(Color("4c5638"), {"aspereza": 0.8})
			pol2 = duro(Color("39412b"), {"aspereza": 0.8})
		&"blanco_nieve":
			pol = duro(Color("dfe3e5"), {"aspereza": 0.8})
			pol2 = duro(Color("b4bcc1"), {"aspereza": 0.8})
	var mira: StringName = con.get(&"mira", &"mira_525")
	var boca: float = forma.boca
	var grueso: float = forma.grueso
	var puesto: StringName = con.get(&"cargador_rifle", &"")
	var van := {&"chasis": Transform3D()}
	var estira := (boca + 0.25) / -0.35
	van[&"canon"] = Transform3D(Basis.from_scale(Vector3(grueso, estira, grueso)), Vector3(0, -0.25 + 0.25 * estira, 0))
	var suprime: bool = con.get(&"boca", &"supresor" if forma.sil else &"") != &""
	van[&"supresor" if suprime else &"freno"] = Transform3D(Basis.from_scale(Vector3(grueso, 1, grueso) if not suprime else Vector3.ONE), Vector3(0, boca, 0))
	if mira != &"" and Armeria.AUMENTOS.has(mira):
		if mira in [&"mira_4", &"mira_8"]:
			mira = &"mira_110"            # el mismo tubo corto
		van[mira if mira in [&"mira_525", &"mira_636", &"mira_110"] else &"mira_525"] = Transform3D()
	# Las anillas solo estorbarían delante de un punto rojo o de las miras de hierro
	if con.get(&"montura", &"montura_34") != &"" and not (con.get(&"mira", &"mira_525") in [Miras.PUNTO, Miras.HIERRO]):
		van[&"montura"] = Transform3D()
	if con.get(&"bipode", &"bipode") != &"":
		van[&"bipode_abierto" if abierto else &"bipode"] = Transform3D()
	var cual: StringName = &"tambor" if String(puesto).begins_with("tambor") else (&"cargador_largo" if puesto != &"" else &"cargador")
	var ancho: float = forma.caja.x / 0.026
	van[cual] = Transform3D(Basis.from_scale(Vector3(ancho, forma.caja.y / 0.085, 1.0)), Vector3(0, 0.17 * (1.0 - forma.caja.y / 0.085), 0))
	if acabado == &"arpillera":
		van[&"arpillera"] = Transform3D()
	var todo := escena("rifle" if fino else "rifle_ligero").instantiate()
	for malla: MeshInstance3D in todo.get_children():
		if not van.has(StringName(malla.name)):
			continue
		if not fino and (malla.name == &"montura" or malla.name in MiraLigera.TUBO):
			continue                      # en la partida, las de MiraLigera
		todo.remove_child(malla)
		malla.owner = null
		malla.transform = van[StringName(malla.name)] * DE_PIE
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in malla.mesh.get_surface_count():
			var m: Material = resto
			match StringName(malla.mesh.surface_get_material(k).resource_name):
				&"pol":
					m = pol
				&"pol2":
					m = pol2
				&"arena":
					m = duro(Color("7d6a50"), {"aspereza": 0.55}) if acabado != &"pintura" else pol
				&"lente":
					m = lente()
				&"arpillera":
					m = tela(Color("a08a5e"), &"", {"hilos": 9.0, "relieve": 1.6})
			malla.set_surface_override_material(k, m)
		if malla.name in [&"montura", &"chasis"] or malla.name in MiraLigera.TUBO:
			malla.lod_bias = 4.0          # que las anillas no se deshagan al alejarse la cámara de la base
		nodo.add_child(malla)
	todo.free()
	if not fino:
		nodo.add_child(MiraLigera.riel())
		for que: StringName in van:
			if que in MiraLigera.TUBO:
				var tubo := MiraLigera.mira(que)
				if que == MiraLigera.ARENA and acabado == &"pintura":
					tubo.set_surface_override_material(0, pol)
				nodo.add_child(tubo)
			elif que == &"montura":
				nodo.add_child(MiraLigera.montura())
	return nodo
