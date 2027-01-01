class_name Clima
extends RefCounted
## El tiempo del valle: cambia cada ocho minutos. Mueve la lluvia, la niebla, la hierba y el polvo, no la bala.

enum Lluvia { NADA, LIGERA }
enum Cielo { DESPEJADO, NUBLADO, LLUVIA, TORMENTA, NIEBLA, ARENA, NEVADA, VENTISCA }

const RUMBO := deg_to_rad(135.0)     ## hacia dónde va el aire: viene del noroeste
const AVISA := 120.0                 ## segundos antes de cambiar en que ya se sabe qué viene
const DURA := 480.0                  ## segundos de cada tiempo
const NOMBRE := {Cielo.DESPEJADO: "DESPEJADO", Cielo.NUBLADO: "NUBLADO", Cielo.LLUVIA: "LLUVIA", Cielo.TORMENTA: "TORMENTA", Cielo.NIEBLA: "NIEBLA", Cielo.ARENA: "ARENA", Cielo.NEVADA: "NIEVE", Cielo.VENTISCA: "VENTISCA"}
## Metros por segundo, cuánto multiplica la niebla, cuánto se ve (1 = todo) y cuánta luz llega al panel.
const DATOS := {
	Cielo.DESPEJADO: [4.6, 1.0, 1.0, 1.0], Cielo.NUBLADO: [5.8, 1.3, 1.0, 0.55], Cielo.LLUVIA: [6.2, 1.7, 0.85, 0.25],
	Cielo.TORMENTA: [10.5, 3.2, 0.60, 0.05], Cielo.NIEBLA: [1.8, 9.0, 0.45, 0.25], Cielo.ARENA: [12.5, 13.0, 0.35, 0.10],
	Cielo.NEVADA: [4.2, 3.4, 0.80, 0.45], Cielo.VENTISCA: [14.0, 13.0, 0.36, 0.10]}
## En el valle, con buen tiempo, el aire es limpio: 24 km de vista nublado y 32 despejado. Con lo de arriba eran 8, y un poblado a 700 m
## parecía estar a dos kilómetros. Lo demás tapa lo de siempre, y la selva y la nieve también.
const AIRE_LIMPIO := {Cielo.DESPEJADO: 0.34, Cielo.NUBLADO: 0.45}
## Qué suele venir después, según el mapa.
const SIGUE := {&"valle": [Cielo.DESPEJADO, Cielo.DESPEJADO, Cielo.NUBLADO, Cielo.NUBLADO, Cielo.LLUVIA, Cielo.TORMENTA, Cielo.NIEBLA, Cielo.ARENA],
	&"selva": [Cielo.DESPEJADO, Cielo.NUBLADO, Cielo.LLUVIA, Cielo.LLUVIA, Cielo.LLUVIA, Cielo.TORMENTA, Cielo.NIEBLA],
	&"nieve": [Cielo.DESPEJADO, Cielo.NUBLADO, Cielo.NEVADA, Cielo.NEVADA, Cielo.NEVADA, Cielo.VENTISCA, Cielo.NIEBLA]}
## Cuánta nieve cae con cada tiempo.
const CAE := {Cielo.NEVADA: 0.55, Cielo.VENTISCA: 1.0}

var cielo := Cielo.LLUVIA
var mapa := &"valle"
var falta := DURA                    ## segundos hasta que cambie
var fijo := false                    ## lo elegiste en el menú: no cambia solo
var sopla := 1.0                     ## cuánto más o menos corre el aire en ese encargo
var tiempo := 0.0
var grados := 18
var viene := Cielo.DESPEJADO          ## el que sigue: se decide dos minutos antes
var avisado := false
var cola: Array[Cielo] = []           ## lo que viene después, ya echado a suertes: así el pronóstico siempre se cumple
var mezcla := 1.0                    ## de 0 a 1 mientras entra el tiempo nuevo
var antes := Cielo.LLUVIA
var lluvia: Lluvia:
	get:
		return Lluvia.LIGERA if cielo in [Cielo.LLUVIA, Cielo.TORMENTA] else Lluvia.NADA
	set(cual):
		if cual != lluvia:
			poner(Cielo.LLUVIA if cual == Lluvia.LIGERA else Cielo.NUBLADO)
			mezcla = 1.0
var _azar := RandomNumberGenerator.new()


func poner(cual: Cielo) -> void:
	antes = cielo
	cielo = cual
	mezcla = 0.0
	falta = DURA
	avisado = false


## Verdadero cuando acaba de cambiar.
func avanzar(delta: float) -> bool:
	tiempo += delta
	mezcla = minf(1.0, mezcla + delta / 20.0)
	falta -= delta
	if fijo:
		return false
	if falta <= AVISA and not avisado:
		viene = pronostico(1)[0]
		avisado = true
	if falta > 0.0:
		return false
	cola.pop_front()
	poner(viene)
	return true


## Los próximos tiempos, en orden. Cada uno dura DURA.
func pronostico(cuantos: int) -> Array[Cielo]:
	while cola.size() < cuantos:
		var antes_de: Cielo = cielo if cola.is_empty() else cola.back()
		var lista: Array = (SIGUE[mapa] as Array).filter(func(c: Cielo) -> bool: return c != antes_de)
		cola.append(lista[_azar.randi() % lista.size()])
	return cola.slice(0, cuantos)


## Pasa el tiempo de golpe, como al dormir en un vivac.
func saltar(segundos: float) -> void:
	tiempo += segundos
	if fijo:
		return
	while segundos >= falta:
		segundos -= falta
		pronostico(1)
		poner(cola.pop_front())
	falta -= segundos
	mezcla = 1.0
	antes = cielo


func _dato(k: int) -> float:
	return lerpf(DATOS[antes][k], DATOS[cielo][k], mezcla)


## Cuánto se espesa el aire.
func niebla() -> float:
	return lerpf(_espesor(antes), _espesor(cielo), mezcla)


func _espesor(c: Cielo) -> float:
	return AIRE_LIMPIO.get(c, DATOS[c][1]) if mapa == &"valle" else DATOS[c][1]


## Cuánto alcanzan a verte, de 0 a 1.
func vista() -> float:
	return _dato(2)


func luz() -> float:
	return _dato(3)


## Arena en el aire, de 0 a 1.
func arena() -> float:
	return mezcla if cielo == Cielo.ARENA else (1.0 - mezcla if antes == Cielo.ARENA else 0.0)


## Lo que tapa por un lente. Un buen vidrio deja pasar la mitad del mal tiempo, pero no limpia el aire: con cielo bueno, de lejos pierde
## contraste igual que a simple vista.
func niebla_por_el_lente() -> float:
	return lerpf(_por_el_lente(antes), _por_el_lente(cielo), mezcla)


func _por_el_lente(c: Cielo) -> float:
	return _espesor(c) * (1.0 if mapa == &"valle" and c in AIRE_LIMPIO else 0.5)


## Cuánta nieve cae, de 0 a 1.
func nieve() -> float:
	return lerpf(CAE.get(antes, 0.0), CAE.get(cielo, 0.0), mezcla)


## Cuánta ventisca hay, de 0 a 1: blanquea el aire, enfría y borra las huellas.
func ventisca() -> float:
	return (mezcla if cielo == Cielo.VENTISCA else 0.0) + (1.0 - mezcla if antes == Cielo.VENTISCA and cielo != Cielo.VENTISCA else 0.0)


## Cuánta agua cae: 0, 1 o 1,7.
func agua() -> float:
	return 0.0 if lluvia == Lluvia.NADA else (1.7 if cielo == Cielo.TORMENTA else 1.0)


## Metros por segundo en el plano, con rachas suaves. -Z es el norte.
func viento() -> Vector3:
	var rapidez := _dato(0) * sopla * (1.0 + 0.09 * sin(tiempo * 0.21) + 0.05 * sin(tiempo * 0.67 + 1.0))
	return Vector3(sin(RUMBO), 0, -cos(RUMBO)) * rapidez


## Qué cambia para ti con ese tiempo: [cuánto te ven, de 0 a 1, qué más hace].
static func efecto(c: Cielo) -> Array:
	return [DATOS[c][2], {Cielo.DESPEJADO: "sin ventaja", Cielo.NUBLADO: "poca sombra", Cielo.LLUVIA: "tapa tus pasos", Cielo.TORMENTA: "tapa tus pasos, enfría", Cielo.NIEBLA: "también ves menos",
		Cielo.ARENA: "cúbrete la cara", Cielo.NEVADA: "borra tus huellas", Cielo.VENTISCA: "abrígate"}[c]]


func minutos() -> int:
	return maxi(1, ceili(falta / 60.0))


func texto() -> String:
	return "%s • %s m/s NW • %d °C • %s" % [NOMBRE[cielo], Hud.decimal(viento().length()), grados, "FIJO" if fijo else "%d min" % minutos()]
