class_name Clima
extends RefCounted
## El tiempo del valle. Por ahora es ambiente: mueve la lluvia, la hierba y el polvo, no la bala.

enum Lluvia { NADA, LIGERA }

const TEMPERATURA := 18
const RUMBO := deg_to_rad(135.0)     ## hacia dónde va el aire: viene del noroeste

var lluvia := Lluvia.LIGERA
var tiempo := 0.0


## Metros por segundo en el plano, con rachas suaves. -Z es el norte.
func viento() -> Vector3:
	var rapidez := 5.8 + 0.5 * sin(tiempo * 0.21) + 0.3 * sin(tiempo * 0.67 + 1.0)
	return Vector3(sin(RUMBO), 0, -cos(RUMBO)) * rapidez


func texto() -> String:
	return "LLUVIA: %s  •  VIENTO: %s m/s NW  •  %d °C" % ["LIGERA" if lluvia == Lluvia.LIGERA else "NO", Hud.decimal(viento().length()), TEMPERATURA]
