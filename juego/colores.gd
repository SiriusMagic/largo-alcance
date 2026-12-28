class_name Colores
extends RefCounted
## Materiales sencillos, guardados para no repetirlos.

const TINTA := Color("141414")
const ROJO := Color("ff4b33")
const CREMA := Color("f3e6cf")
const VERDE := Color("9fd66b")

static var _guardados := {}


static func mate(color: Color, sin_luz := false) -> StandardMaterial3D:
	var clave := [color, sin_luz]
	if not _guardados.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 1.0
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if sin_luz:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_guardados[clave] = m
	return _guardados[clave]
