class_name Miras
extends RefCounted
## Las miras que admite cada arma y dónde va montada cada una. `Objeto.mira` vacío es la que trae de fábrica: hierro, o el punto rojo de
## las que ya lo traían. Las de aumento (Armeria.AUMENTOS) se usan por el ocular; las demás, con el arma en la cara. Son números de juego.

const HIERRO := &"hierro"
const PUNTO := &"punto_rojo"
const HOLO := &"holografica"
const X4 := &"mira_14"
const X8 := &"mira_8"
const NUEVAS: Array[StringName] = [HIERRO, PUNTO, HOLO, X4, X8]
## Los modelos que hace Forja, con su base en z = 0 y a lo largo de Y
const MODELOS: Array[StringName] = [&"v_alza", &"v_guion", &"v_punto", &"v_punto_chico", &"v_holo", &"v_14", &"v_8"]

## De la base del montaje al centro de la mira, en metros
const ALTO := {&"v_alza": 0.027, &"v_guion": 0.027, &"v_punto": 0.036, &"v_punto_chico": 0.0195, &"v_holo": 0.038, &"v_14": 0.042, &"v_8": 0.045}
## El vidrio: medio ancho y medio alto
const VIDRIO := {&"v_punto": Vector2(0.0165, 0.0130), &"v_punto_chico": Vector2(0.0125, 0.0095), &"v_holo": Vector2(0.0190, 0.0150)}
## Del centro de la mira de aumento a su ocular, hacia el hombro
const OCULAR := {X4: 0.100, X8: 0.112}

## Dónde se apoya en cada arma: [a lo largo, alto del riel o del cajón]. El resto de rifles de precisión usa `RIFLE`
const SITIO := {
	&"carabina": Vector2(0.150, 0.0330), &"carabina_corta": Vector2(0.150, 0.0330), &"fusil_bullpup": Vector2(0.085, 0.0440),
	&"fusil_762": Vector2(0.222, 0.0330), &"fusil_viejo": Vector2(0.190, 0.0330), &"carabina_palanca": Vector2(0.120, 0.0300),
	&"subfusil": Vector2(0.060, 0.0325), &"subfusil_45": Vector2(0.060, 0.0335), &"subfusil_compacto": Vector2(0.050, 0.0265),
	&"ametralladora": Vector2(0.135, 0.0490), &"ametralladora_762": Vector2(0.135, 0.0490),
	&"escopeta": Vector2(0.170, 0.0305), &"escopeta_auto": Vector2(0.170, 0.0305), &"escopeta_doble": Vector2(0.086, 0.0285),
	&"pistola": Vector2(0.046, 0.0378), &"pistola_sil": Vector2(0.046, 0.0378), &"pistola_chica": Vector2(0.036, 0.0378),
	&"pistola_45": Vector2(0.048, 0.0424), &"revolver": Vector2(-0.010, 0.0352)}
const RIFLE := Vector2(0.200, 0.0400)
## Las de hierro que se ponen aparte: dónde van el alza y el guion
const DE_HIERRO := {&"carabina": Vector2(0.275, -0.172), &"carabina_corta": Vector2(0.275, -0.106), &"fusil_bullpup": Vector2(0.180, -0.040)}
const HIERRO_RIFLE := Vector2(0.325, 0.068)

## Lo rápido que llega a la cara, frente a la de fábrica, y cuánto se abre el tiro apuntando por ella
const ENCARA := {PUNTO: 1.0, HIERRO: 1.06, HOLO: 0.95, X4: 0.80, X8: 0.68}
const CIERRA := {PUNTO: 0.92, HOLO: 0.90, X4: 0.80, X8: 0.68}
const CON_RIFLE := 0.0016            ## lo que abre un rifle de precisión apuntando sin aumento, en radianes


## Las que se le pueden poner, sin contar la de fábrica.
static func de(arma: StringName) -> Array[StringName]:
	if not Armeria.ARMAS.has(arma) or Armeria.ARMAS[arma].ranura == &"filo":
		return []
	if Armeria.ARMAS[arma].ranura == &"principal":
		return [&"mira_525", &"mira_636", &"mira_110", &"mira_4", X8, PUNTO, HIERRO]
	if Armeria.ARMAS[arma].ranura == &"pistola":
		return [PUNTO]
	var van: Array[StringName] = [HIERRO if trae_punto(arma) else PUNTO, HOLO]
	if Armeria.clase(arma) in [&"asalto", &"ligera"] or arma == &"carabina_corta":
		van.append_array([X4, X8])
	return van


static func admite(arma: StringName, mira: StringName) -> bool:
	return mira in de(arma)


## Las que ya venían con su punto rojo.
static func trae_punto(arma: StringName) -> bool:
	return Armeria.ARMAS[arma].has("punto")


## Por su ocular, con aumentos.
static func de_aumento(mira: StringName) -> bool:
	return Armeria.AUMENTOS.has(mira)


## De las de vidrio, con un punto encendido: la que tiene puesta o la de fábrica.
static func con_punto(arma: StringName, mira: StringName) -> bool:
	return mira in [PUNTO, HOLO] or (mira == &"" and trae_punto(arma))


static func de_fabrica(arma: StringName) -> String:
	return "Punto rojo de fábrica" if trae_punto(arma) else "Miras de hierro"


static func _modelo_de(arma: StringName, mira: StringName) -> StringName:
	return {PUNTO: &"v_punto_chico" if Armeria.ARMAS[arma].ranura == &"pistola" else &"v_punto", HOLO: &"v_holo", X4: &"v_14", X8: &"v_8"}.get(mira, &"")


static func sitio(arma: StringName) -> Vector2:
	return SITIO.get(arma, RIFLE)


## Dónde queda el ocular en las manos: x a la derecha, y arriba, z hacia el hombro.
static func ocular(arma: StringName, mira: StringName) -> Vector3:
	if Armeria.FORMAS.has(arma) or not OCULAR.has(mira):
		return VistaMira.OCULAR
	var s := sitio(arma)
	return Vector3(0, s.y + (ALTO[_modelo_de(arma, mira)] as float), s.x + (OCULAR[mira] as float))


## Lo que cambia al encarar por ella: el alto de la línea de mira y los metros del ojo al origen del arma.
static func agarre(arma: StringName, mira: StringName, suyo: Dictionary) -> Dictionary:
	var a := suyo.duplicate()
	var s := sitio(arma)
	match mira:
		HIERRO:
			a.alza = s.y + (ALTO[&"v_alza"] as float)
			a.ojo = (HIERRO_RIFLE if Armeria.FORMAS.has(arma) else DE_HIERRO[arma] as Vector2).x + 0.23
		PUNTO, HOLO:
			a.alza = s.y + (ALTO[_modelo_de(arma, mira)] as float)
			a.ojo = s.x + (0.35 if Armeria.ARMAS[arma].ranura == &"pistola" else 0.27)
	return a


## Monta la mira en el modelo del arma (a lo largo de Y, con la boca hacia abajo). De cerca, el vidrio lleva su punto.
static func poner(nodo: Node3D, arma: StringName, mira: StringName, de_cerca: bool) -> void:
	if mira == HIERRO:
		var va := HIERRO_RIFLE if Armeria.FORMAS.has(arma) else (DE_HIERRO.get(arma, Vector2(0.20, -0.10)) as Vector2)
		_pieza(nodo, &"v_alza", Vector3(0, va.x, sitio(arma).y), de_cerca)
		_pieza(nodo, &"v_guion", Vector3(0, va.y, sitio(arma).y), de_cerca)
	elif mira in NUEVAS and not (Armeria.FORMAS.has(arma) and de_aumento(mira)):
		var cual := _modelo_de(arma, mira)
		var s := sitio(arma)
		_pieza(nodo, cual, Vector3(0, s.x, s.y), de_cerca)
		if de_cerca and VIDRIO.has(cual):
			nodo.add_child(_vidrio(Vector3(0, s.x, s.y + (ALTO[cual] as float)), VIDRIO[cual], false))
	elif mira == &"" and de_cerca and Armeria.ARMAS.has(arma) and trae_punto(arma):
		var t: Vector3 = TUBO[arma]
		nodo.add_child(_vidrio(Vector3(0, t.x, t.y), Vector2.ONE * t.z, true))


## El tubo de las que traen punto rojo: [a lo largo, alto, radio libre]
const TUBO := {&"carabina": Vector3(0.135, 0.068, 0.0195), &"carabina_corta": Vector3(0.140, 0.070, 0.0195), &"fusil_bullpup": Vector3(0.085, 0.076, 0.0195)}


static func _pieza(nodo: Node3D, cual: StringName, en: Vector3, de_cerca: bool) -> void:
	var m := Forja.modelo(cual, de_cerca)
	for p: MeshInstance3D in m.get_children():
		m.remove_child(p)
		p.owner = null
		p.position = en
		p.set_meta(&"de_mira", true)
		nodo.add_child(p)
	m.free()


## El vidrio con su punto. El punto se dibuja por dirección (ver colimado.gdshader): EnMano le dice por dónde sale el tiro.
static func _vidrio(en: Vector3, medio: Vector2, redondo: bool) -> MeshInstance3D:
	var v := MeshInstance3D.new()
	v.name = "vidrio"
	var q := QuadMesh.new()
	q.size = medio * 2.0
	v.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://juego/colimado.gdshader")
	m.set_shader_parameter("redondo", 1.0 if redondo else 0.0)
	v.material_override = m
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# La cara hacia el hombro (+Y del modelo), con el alto en +Z
	v.transform = Transform3D(Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP), en)
	return v


const FORMAS := {&"punto": 0, &"aro": 1, &"cruz": 2, &"galon": 3, &"te": 4, &"esquinas": 5, &"triangulo": 6, &"doble": 7, &"holo": 8}

## Qué dibuja el vidrio: la retícula que elegiste para esa arma o, sin elegir, un punto en el punto rojo y un aro con su punto en la holográfica.
static func pintar_vidrio(v: MeshInstance3D, mira: StringName, elegida: StringName) -> void:
	var suya := Apariencia.partir_reticula(elegida)
	var m := v.material_override as ShaderMaterial
	m.set_shader_parameter("forma", FORMAS[&"holo"] if mira == HOLO and elegida == &"" else FORMAS[suya[0]])
	m.set_shader_parameter("color", suya[1])


static func maqueta(id: StringName, en: Node3D) -> Vector3:
	var nodo := Node3D.new()
	if id == HIERRO:
		_pieza(nodo, &"v_alza", Vector3(0, 0.040, 0), false)
		_pieza(nodo, &"v_guion", Vector3(0, -0.040, 0), false)
	else:
		_pieza(nodo, _modelo_de(&"carabina", id), Vector3.ZERO, false)
	nodo.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	en.add_child(nodo)
	return Vector3(14, -40 if not de_aumento(id) else -24, 0)
