class_name Supervivencia
extends RefCounted
## Descanso, agua, comida y peso de la mochila. Todo baja despacio y se repone desde PROVISIONES.

const PROVISIONES := {
	&"agua": {"nombre": "Agua", "hace": "+35 % de agua", "kilos": 0.75},
	&"racion": {"nombre": "Ración", "hace": "+30 % de comida", "kilos": 0.55},
	&"manta": {"nombre": "Colchoneta", "hace": "Descansar 1 hora", "kilos": 1.10},
	&"pila": {"nombre": "Pila", "hace": "Telémetro al 100 %", "kilos": 0.10},
}
const KILOS_FIJOS := 4.50        ## mochila, abrigo y botiquín
const KILOS_BALA := 0.06

var descanso := 82.0
var agua := 74.0
var comida := 85.0
var pila := 100.0                ## la del telémetro
var cantidad := {&"agua": 3, &"racion": 3, &"manta": 1, &"pila": 2}


func avanzar(rapidez: float, acostado: bool, delta: float) -> void:
	var esfuerzo := rapidez / 13.0
	agua = maxf(0.0, agua - delta * (0.020 + 0.10 * esfuerzo))
	comida = maxf(0.0, comida - delta * (0.012 + 0.04 * esfuerzo))
	if acostado and rapidez < 0.2:
		descanso = minf(100.0, descanso + delta * 0.25)
	else:
		descanso = maxf(0.0, descanso - delta * (0.010 + 0.16 * esfuerzo))


## Sin descanso, agua o comida se corre menos: de 1 a 0,55.
func aguante() -> float:
	return lerpf(0.55, 1.0, smoothstep(0.0, 30.0, minf(descanso, minf(agua, comida))))


func usar(cual: StringName) -> String:
	if cantidad[cual] <= 0:
		return "Ya no te queda"
	match cual:
		&"agua":
			if agua > 95.0:
				return "No tienes sed"
			agua = minf(100.0, agua + 35.0)
		&"racion":
			if comida > 95.0:
				return "No tienes hambre"
			comida = minf(100.0, comida + 30.0)
		&"manta":  # No se gasta, pero pasa una hora
			descanso = minf(100.0, descanso + 25.0)
			agua = maxf(0.0, agua - 4.0)
			comida = maxf(0.0, comida - 3.0)
			return "Descansaste 1 hora"
		&"pila":
			if pila > 95.0:
				return "La pila está llena"
			pila = 100.0
	cantidad[cual] -= 1
	return "%s: %s" % [PROVISIONES[cual].nombre, PROVISIONES[cual].hace]


func kilos(balas: int) -> float:
	var total := KILOS_FIJOS + balas * KILOS_BALA
	for cual: StringName in cantidad:
		total += cantidad[cual] * (PROVISIONES[cual].kilos as float)
	return total
