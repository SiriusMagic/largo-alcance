class_name Energia
extends RefCounted
## Panel solar, cargador portátil y equipos, todo en Wh. Se calcula cada 3 segundos: casi no cuesta nada.
## El reloj del valle corre 12 veces más rápido que el real: 5 minutos son una hora.

enum Modo { MOCHILA, AL_SOL, CUBIERTO }

const K_TIEMPO := 12.0
const CADA := 3.0
const RINDE_CARGA := 0.75
const RINDE_SALIDA := 0.85
const SALIDA_MAXIMA := 10.0      ## W por el cable
const CAPTA := {Modo.MOCHILA: 0.65, Modo.AL_SOL: 1.0, Modo.CUBIERTO: 0.0}
const DESTELLA := {Modo.MOCHILA: 0.45, Modo.AL_SOL: 1.0, Modo.CUBIERTO: 0.0}
## Cada equipo: dónde está su batería en Supervivencia, cuántos Wh guarda y a cuántos W carga.
const EQUIPOS := {&"gafas": ["pila_gafas", 3.6, 3.0, "NVG"], &"radio": ["pila_radio", 7.4, 4.5, "Radio"], &"telemetro": ["pila", 1.8, 1.5, "Telémetro"]}

var modo := Modo.MOCHILA
var lugar := Vector3.INF         ## dónde quedó el panel si está al sol
var techo_del_lugar := 1.0
var enchufado := {&"gafas": true, &"radio": true, &"telemetro": true}
var ritmo := 0.0                 ## % del cargador por minuto real
var destello := 0.0              ## 0 a 1: con más de 0,6 te delata
var entra := 0.0                 ## W que llegan del panel
var _falta := 0.0


## 0 de noche y 1 al mediodía.
static func sol(hora: float) -> float:
	return maxf(0.0, sin(PI * (hora - 6.0) / 12.0)) if hora > 6.0 and hora < 18.0 else 0.0


## `cobertura`: 1 a cielo abierto, 0 bajo techo. `tapado`: la capa va encima del panel.
func avanzar(delta: float, inv: Inventario, vida: Supervivencia, hora: float, cielo: float, cobertura: float, tapado: bool) -> void:
	_falta -= delta
	if _falta > 0.0:
		return
	var paso := CADA - _falta
	_falta = CADA
	tick(paso, inv, vida, hora, cielo, cobertura, tapado)


func tick(segundos: float, inv: Inventario, vida: Supervivencia, hora: float, cielo: float, cobertura: float, tapado: bool) -> void:
	var horas := segundos * K_TIEMPO / 3600.0
	var techo := techo_del_lugar if modo == Modo.AL_SOL else (0.0 if tapado else cobertura)
	var luz := sol(hora) * cielo * techo
	var panel: Objeto = null if inv.panel.objetos.is_empty() else inv.panel.objetos[0]
	entra = 0.0 if panel == null else (panel.dato("vatios") as float) * luz * (CAPTA[modo] as float) * (1.0 if panel.estado > 70.0 else (0.8 if panel.estado > 30.0 else 0.6)) * RINDE_CARGA
	destello = 0.0 if panel == null else luz * (DESTELLA[modo] as float)
	var bateria := inv.bateria()
	ritmo = 0.0
	if bateria == null:
		return
	var cabe: float = bateria.dato("wh")
	var hay := minf(cabe, bateria.estado / 100.0 * cabe + entra * horas)
	ritmo = entra * K_TIEMPO / (cabe * 60.0) * 100.0
	# Lo que piden los equipos enchufados, sin pasar de lo que da el cable
	var pide := {}
	var suma := 0.0
	for e: StringName in EQUIPOS:
		if enchufado[e]:
			var tope: float = EQUIPOS[e][1]
			pide[e] = minf(EQUIPOS[e][2] * horas, tope * (1.0 - (vida.get(EQUIPOS[e][0]) as float) / 100.0))
			suma += pide[e]
	if suma > 0.0 and hay > 0.0:
		var parte := minf(1.0, SALIDA_MAXIMA * horas / suma)
		var sale := suma * parte / RINDE_SALIDA
		if sale > hay:
			parte *= hay / sale
			sale = hay
		for e: StringName in pide:
			vida.set(EQUIPOS[e][0], minf(100.0, (vida.get(EQUIPOS[e][0]) as float) + (pide[e] as float) * parte / (EQUIPOS[e][1] as float) * 100.0))
		hay -= sale
	bateria.estado = clampf(hay / cabe * 100.0, 0.0, 100.0)
