class_name Imposible
extends RefCounted
## El paquete «Misión imposible»: lo más grande y lo más caro de cada cosa, con carretes en las dos armas largas.
## Primero lo que no puede faltar, y con los kilos que sobren hasta el tope de la mochila, los extras en orden.

const NOMBRE := "Misión imposible"
const DICE := "Lo más caro de todo: rifle .50 semiautomático y fusil con carrete, traje antiexplosivos, casco pesado, visor, comida, curas y placas. Pesa tanto que no corres"
## Lo que va puesto. El casco pesado no lleva montura: por eso el visor es el de mano, y la mira térmica va en el rifle.
const PUESTO := {&"espaldar": &"mochila_expedicion", &"torso": &"blindado_explosivos", &"cabeza": &"casco_pesado", &"oidos": &"auricular_pro", &"cara": &"mascara_visor",
	&"frente": &"placa_compuesta", &"espalda": &"placa_compuesta", &"costado_izq": &"placa_compuesta", &"costado_der": &"placa_compuesta",
	&"filo": &"daga", &"visor": &"telemetro_3000", &"nocturnas": &"visor_mano_blanco", &"clip": &"clip_termico", &"laser": &"laser_ir"}
const ARMAS := {&"arnes": [&"rifle_50_auto", &"tambor_50g"], &"colgada": [&"fusil_762", &"tambor_762"], &"pistolera": [&"pistola_sil", &"grande_pistola"]}
## [cosa, cuántas]: lo que va siempre
const SIEMPRE: Array = [[&"tambor_50g", 1], [&"tambor_762", 1], [&"placa_compuesta", 1], [&"primeros_auxilios", 1], [&"venda", 4], [&"torniquete", 2], [&"botella", 2], [&"racion", 2], [&"barrita", 4]]
## y lo que entra mientras haya kilos
const EXTRAS: Array = [[&"placa_compuesta", 1], [&"kit_medico", 1], [&"grande_pistola", 1], [&"tambor_762", 1], [&"granada", 2], [&"inyector_coagulante", 2], [&"analgesico", 2], [&"botella", 2], [&"pila_aa", 2], [&"racion", 1], [&"granada_humo", 2], [&"chocolate", 2]]


static func _lleno(id: StringName) -> Objeto:
	return Objeto.nuevo(id)


## El paquete armado, con la misma forma que los que guardas tú.
static func kit(c: Campana) -> Dictionary:
	var p := Campana.new()
	var inv := p.inventario
	for s in inv.sitios():
		s.objetos.clear()
	p.vestuario.puesto = c.vestuario.puesto.duplicate()
	inv.ropa = p.vestuario
	for ranura: StringName in PUESTO:
		(inv.get(ranura) as Contenedor).objetos.append(Objeto.nuevo(PUESTO[ranura]))
		if ranura in [&"espaldar", &"torso"]:
			inv.ajustar_chaleco()
	for ranura: StringName in ARMAS:
		var a := Objeto.nuevo(ARMAS[ranura][0])
		a.montado = ARMAS[ranura][1]
		a.tiros.clear()
		a.llenar_de(a.acepta()[0])
		if a.dato("ranura") == &"principal":
			a.mira = &"mira_525"
			a.montura = &"montura_34"
			a.bipode = &"bipode"
		(inv.get(ranura) as Contenedor).objetos.append(a)
	for grupo: Array in [SIEMPRE, EXTRAS]:
		for f: Array in grupo:
			var tope: int = maxi(1, Objeto.CATALOGO[f[0]].get("max", 1))
			var quedan: int = f[1]
			while quedan > 0:
				var o := Objeto.nuevo(f[0], mini(quedan, tope))
				quedan -= o.cantidad
				if grupo == EXTRAS and inv.kilos() + o.kilos() > inv.aguanta():
					break
				if not inv.guardar(o):
					break
	return p.hacer_kit(NOMBRE)


## Cuántas balas van en total: [para el .50, para el fusil].
static func balas(k: Dictionary) -> Array[int]:
	var n: Array[int] = [0, 0]
	for p: Array in k.piezas:
		for t: StringName in p[1].t:
			if t == &"c50":
				n[0] += 1
			elif t == &"c308":
				n[1] += 1
	return n
