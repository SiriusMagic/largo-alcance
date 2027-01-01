class_name Supervivencia
extends RefCounted
## El cuerpo del operador: temperatura, pulso, descanso, agua, comida, piernas, aire y el ruido que hace.
## Números de juego, para que se entiendan rápido. No son una guía médica.

const COLOR_BIEN := Color("8fc27a")
const COLOR_AVISO := Color("e0a04a")
const COLOR_MAL := Color("e2553d")
const COLOR_FRIO := Color("86b8dd")

## Las siete zonas del cuerpo y sus puntos: 445 en total.
const ZONAS := {&"cabeza": ["Cabeza", 37.0], &"torax": ["Tórax", 88.0], &"estomago": ["Estómago", 70.0], &"brazo_izq": ["Brazo izq.", 60.0], &"brazo_der": ["Brazo der.", 60.0], &"pierna_izq": ["Pierna izq.", 65.0], &"pierna_der": ["Pierna der.", 65.0]}
const TOTAL := 445.0
const PUNTOS_POR_DANO := 1.9
enum Sangra { NO, LEVE, GRAVE }

var zonas := _enteras()
var sangra := {}                 ## zona -> Sangra; lo que no está, no sangra
var coagula := {}                ## zona -> segundos hasta que una herida leve se cierra sola
const TARDA_EN_CERRAR := 60.0
## La vida entera, de 0 a 100. Al cambiarla se reparte entre las zonas.
var salud: float:
	get:
		var suma := 0.0
		for z: StringName in zonas:
			suma += zonas[z]
		return 100.0 * suma / TOTAL
	set(n):
		var ahora := salud
		if n >= ahora:
			var falta := 100.0 - ahora
			var parte := 1.0 if falta < 0.001 else minf(1.0, (n - ahora) / falta)
			for z: StringName in zonas:
				zonas[z] += ((ZONAS[z][1] as float) - zonas[z]) * parte
		else:
			for z: StringName in zonas:
				zonas[z] *= maxf(0.0, n) / ahora
var descanso := 82.0
var agua := 100.0
var comida := 85.0
var pila := 100.0                ## la del telémetro
var pila_radio := 100.0          ## la de la radio: gasta un poco encendida y más al hablar
var pila_gafas := 100.0          ## la de las gafas nocturnas: solo gasta encendida
var temperatura := 36.4          ## °C
var pulso := 64.0                ## latidos por minuto
var piernas := 100.0             ## aguante para correr y subir
var aire := 100.0                ## para aguantar la respiración
var torcedura := 0.0             ## 0 a 100: cojea hasta vendarse
var humedad := 0.0               ## ropa mojada, de 0 a 1
var sucia := 0.0                 ## 0 a 100: heridas sin limpiar, que empeoran
var estomago := 0.0              ## segundos mal del estómago por agua sin purificar
var calmante := 0.0              ## segundos sin cojear
var abrigo := 0.0                ## segundos de abrigo que quedan
var fuerza := 0.0                ## segundos con más límite de peso
var aliento := 0.0               ## segundos recuperándose al doble
var calma := 0.0                 ## segundos con el pulso bajo
var cura_falta := 0.0            ## puntos que todavía van a entrar
var cura_ritmo := 0.0            ## puntos por segundo
var cura_zona := &""
var aguantando := false
var ropa_frio := 1.0            ## lo que visten multiplica el frío, el agua que cala y los pasos
var ropa_moja := 1.0
var gasto := 1.0                ## comida y agua: con quien sabe racionarlas duran más
var sangrado := 1.0             ## y con el doctor sangras más despacio
var rinde := 1.0                ## y te cura más lo mismo
var ropa_ruido := 1.0
var ruido := 0.0                 ## lo que oiría alguien, de 0 a 1
var fase := 0.0                  ## por dónde va el latido, para dibujarlo


const SIN_ALIENTO := 10.0        ## con menos piernas que esto se deja de correr
const PARA_ARRANCAR := 25.0      ## y hacen falta estas para echar a correr otra vez

## Lo que cuesta moverse a esa rapidez, de 0 (quieto) a 1 (corriendo): caminar, casi nada; el trote, un tercio.
static func brio(rapidez: float) -> float:
	return pow(clampf(rapidez / 5.0, 0.0, 1.1), 1.75)


static func _enteras() -> Dictionary:
	var d := {}
	for z: StringName in ZONAS:
		d[z] = ZONAS[z][1]
	return d


## `carga` es peso entre límite, `subida` la pendiente a favor (+) o en contra, `ambiente` {lluvia, viento, grados, cota}.
func avanzar(rapidez: float, postura: int, carga: float, subida: float, ambiente: Dictionary, delta: float) -> void:
	var corre := smoothstep(3.0, 4.0, rapidez)
	# Lo que se gasta subiendo depende de cuánto subes por segundo
	var trepa := maxf(subida, 0.0) * minf(rapidez / 3.4, 1.0)
	var esfuerzo := clampf(brio(rapidez) * (0.6 + 0.6 * carga) + trepa * 0.6, 0.0, 1.4)
	agua = maxf(0.0, agua - delta * (0.013 + 0.075 * esfuerzo) * gasto)
	comida = maxf(0.0, comida - delta * (0.007 + 0.028 * esfuerzo) * gasto)
	if postura == 2 and rapidez < 0.2:
		descanso = minf(100.0, descanso + delta * 0.25)
	else:
		descanso = maxf(0.0, descanso - delta * (0.006 + 0.09 * esfuerzo))
	# Ropa y temperatura: la lluvia moja, el viento y la altura enfrían, el esfuerzo calienta
	var llueve: float = ambiente.lluvia
	humedad = clampf(humedad + delta * (llueve / 420.0 * ropa_moja if abrigo <= 0.0 else 0.0) - delta * (0.0 if llueve > 0.0 else 1.0 / 300.0), 0.0, 1.0)
	abrigo = maxf(0.0, abrigo - delta)
	fuerza = maxf(0.0, fuerza - delta)
	aliento = maxf(0.0, aliento - delta)
	calma = maxf(0.0, calma - delta)
	_ir_curando(delta)
	var doble := 2.0 if aliento > 0.0 else 1.0
	var frio: float = 0.9 * humedad + 0.035 * ambiente.viento + 0.0009 * maxf(0.0, ambiente.cota - 1400.0) + 0.02 * maxf(0.0, 20.0 - ambiente.grados)
	frio *= ropa_frio
	# La nieve bajo el cuerpo se lleva el calor; la manta térmica lo guarda
	frio += 0.75 * (ambiente.get("suelo", 0.0) as float) * ropa_frio
	if ambiente.get("manta", false):
		frio *= 0.18
	elif ambiente.get("fuego", false):
		frio *= 0.10
	elif (ambiente.get("techo", 0.0) as float) > 0.5:
		frio *= 0.55
	if abrigo > 0.0:
		frio *= 0.25
	var meta := 36.75 - frio + 1.9 * esfuerzo + (0.4 if agua < 20.0 and esfuerzo > 0.4 else 0.0)
	temperatura = lerpf(temperatura, clampf(meta, 34.5, 39.2), 1.0 - exp(-delta / 150.0))
	# Aire y piernas
	if aguantando:
		aire = maxf(0.0, aire - delta * 9.0)
		aguantando = aire > 0.0
	else:
		aire = minf(100.0, aire + doble * delta * (14.0 - 12.0 * minf(esfuerzo, 1.0)))
	# Con más del 60 % del límite, las cuestas y la carrera cansan más
	var pesado := maxf(0.0, carga - 0.6)
	# Correr vacía las piernas en segundos: unos 20 con poco peso, 14 con el equipo de siempre y 10 al límite
	var cansa := corre * (3.8 + 4.4 * carga + 4.0 * pesado) + trepa * (6.0 + 9.0 * pesado)
	if ambiente.get("arena", 0.0) > 0.3 and corre > 0.0:
		cansa *= 1.0 + 0.45 * (ambiente.arena as float)
	piernas = clampf(piernas + delta * (-cansa if cansa > 0.6 else 5.0 * doble * (0.5 + descanso / 200.0) * lerpf(1.0, 0.25, minf(rapidez / 3.0, 1.0))), 0.0, 100.0)
	torcedura = maxf(0.0, torcedura - delta * 0.03)
	calmante = maxf(0.0, calmante - delta)
	if estomago > 0.0:
		estomago = maxf(0.0, estomago - delta)
		agua = maxf(0.0, agua - delta * 0.05)
		comida = maxf(0.0, comida - delta * 0.03)
		descanso = maxf(0.0, descanso - delta * 0.02)
	if sucia > 0.0:
		sucia = minf(100.0, sucia + delta * 0.03)
	# Pulso
	var tranquilo := 60.0 + 5.5 * carga + (0.0 if agua > 25.0 else 12.0) + 10.0 * absf(temperatura - 36.4)
	var latidos := tranquilo + 95.0 * minf(esfuerzo, 1.1) - (5.0 if aguantando else 0.0)
	# Sin aliento, el corazón sigue a tope aunque ya te hayas parado
	latidos += 30.0 * (1.0 - smoothstep(0.0, 45.0, piernas))
	if calma > 0.0:
		latidos = lerpf(58.0, latidos, 0.62)
	pulso = lerpf(pulso, latidos, 1.0 - exp(-delta / (4.0 if latidos > pulso else 9.0 + 12.0 * pesado)))
	fase = fposmod(fase + delta * pulso / 60.0, 1000.0)
	# Vida: solo baja si algo está muy mal, y vuelve sola si todo está bien
	var dano := 0.0
	if agua <= 0.0:
		dano += 0.30
	if comida <= 0.0:
		dano += 0.15
	if temperatura < 35.0 or temperatura > 38.8:
		dano += 0.35
	if sucia > 60.0:
		dano += 0.05
	if dano > 0.0:
		salud = maxf(minf(salud, 5.0), salud - dano * delta)
	elif not sangra.is_empty():
		_desangrar(delta)
	elif sucia < 1.0 and agua > 40.0 and comida > 40.0 and Dificultad.de("sana"):
		salud = minf(100.0, salud + 0.05 * delta)
	# Ruido propio menos lo que tapan la lluvia y el viento
	var pasos: float = minf(brio(rapidez), 1.0) * ([1.0, 0.6, 0.5][postura] as float) * (0.75 + 0.5 * carga)
	pasos *= ropa_ruido
	if cojera() > 20.0:
		pasos *= 1.35
	if aguantando:
		pasos -= 0.05
	ruido = lerpf(ruido, clampf(0.10 + pasos - tapa(ambiente), 0.0, 1.0), 1.0 - exp(-4.0 * delta))


## Cuánto tapan tus pasos la lluvia y el viento.
static func tapa(ambiente: Dictionary) -> float:
	return 0.22 * (ambiente.lluvia as float) + 0.025 * (ambiente.viento as float)


var por_el_agua := -1.0          ## metros a los que se te oye nadando; -1 si no estás en el agua

## Metros a los que se oyen tus pasos.
func alcance_ruido() -> float:
	if por_el_agua >= 0.0:
		return por_el_agua
	return 2.0 + 85.0 * pow(ruido, 1.25)


## Pierdes puntos en la zona que sangra y, si ya no le quedan, en el tórax.
## Una herida leve gotea poco y se cierra sola en un minuto; la grave no para hasta que la aprietas.
func _desangrar(delta: float) -> void:
	for z: StringName in sangra.keys():
		if sangra[z] == Sangra.LEVE:
			coagula[z] = (coagula.get(z, TARDA_EN_CERRAR) as float) - delta
			if coagula[z] <= 0.0:
				sangra.erase(z)
				coagula.erase(z)
				continue
		var va := delta * (1.1 if sangra[z] == Sangra.GRAVE else 0.07) * sangrado
		var de: StringName = z if zonas[z] > 0.5 else &"torax"
		zonas[de] = maxf(0.0 if sangra[z] == Sangra.GRAVE else minf(zonas[de], 6.0), zonas[de] - va)


## Por qué baja la vida ahora mismo, o está por bajar, de lo más urgente a lo menos. Cada uno: {id, texto, icono, baja, cura}.
## `baja`: ya está quitando vida. `cura`: lo que lo arregla, de lo que más conviene a lo que menos.
func motivos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var grave := sangra.values().has(Sangra.GRAVE)
	if grave:
		lista.append({"id": &"sangre", "texto": "HEMORRAGIA", "icono": "gota", "baja": true, "color": COLOR_MAL, "cura": [&"torniquete", &"gasa", &"inyector_coagulante", &"botiquin", &"primeros_auxilios", &"kit_medico"]})
	if agua < 15.0:
		lista.append({"id": &"sed", "texto": "SIN AGUA" if agua <= 0.0 else "SED", "icono": "botella", "baja": agua <= 0.0, "color": COLOR_FRIO, "cura": [&"botella", &"agua", &"sales"]})
	if temperatura < 35.6:
		lista.append({"id": &"frio", "texto": "CONGELÁNDOTE" if temperatura < 35.0 else "FRÍO", "icono": "termometro", "baja": temperatura < 35.0, "color": COLOR_FRIO, "cura": [&"manta_termica", &"abrigo", &"manta"]})
	elif temperatura > 38.3:
		lista.append({"id": &"calor", "texto": "GOLPE DE CALOR" if temperatura > 38.8 else "CALOR", "icono": "termometro", "baja": temperatura > 38.8, "color": COLOR_MAL, "cura": [&"sales", &"botella", &"agua"]})
	if comida < 15.0:
		lista.append({"id": &"hambre", "texto": "SIN COMER" if comida <= 0.0 else "HAMBRE", "icono": "muslo", "baja": comida <= 0.0, "color": COLOR_AVISO, "cura": [&"racion", &"lata", &"carne_seca", &"barrita", &"galletas", &"chocolate", &"snack"]})
	if sucia > 60.0:
		lista.append({"id": &"infeccion", "texto": "HERIDA SUCIA", "icono": "cruz", "baja": true, "color": COLOR_AVISO, "cura": [&"desinfectante", &"antibiotico", &"primeros_auxilios", &"kit_medico"]})
	if not grave and not sangra.is_empty():
		lista.append({"id": &"sangre", "texto": "SANGRAS UN POCO", "icono": "gota", "baja": true, "color": COLOR_AVISO, "cura": [&"venda", &"gasa", &"botiquin", &"primeros_auxilios", &"kit_medico"]})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.baja and not b.baja)
	return lista


## Fuera de combate: sin vida, o sin puntos en la cabeza o el tórax.
func abatido() -> bool:
	return zonas[&"cabeza"] <= 0.0 or zonas[&"torax"] <= 0.0 or salud <= 0.0


## Dónde pega un tiro: casi siempre al bulto.
static func zona_al_azar(azar := randf()) -> StringName:
	for par: Array in [[&"torax", 0.42], [&"estomago", 0.22], [&"brazo_izq", 0.07], [&"brazo_der", 0.07], [&"pierna_izq", 0.07], [&"pierna_der", 0.07]]:
		azar -= par[1]
		if azar < 0.0:
			return par[0]
	return &"cabeza"


## Un disparo que te da. Verdadero si te dejó fuera de combate.
func herir(dano: float, zona := &"torax") -> bool:
	var puntos := dano * PUNTOS_POR_DANO
	var toma := minf(puntos, zonas[zona])
	zonas[zona] -= toma
	# Lo que sobra en una zona sin puntos lo siente el tórax
	if puntos > toma and zona != &"torax":
		zonas[&"torax"] = maxf(0.0, zonas[&"torax"] - (puntos - toma) * 0.6)
	if dano > 6.0:
		var miembro := String(zona).begins_with("brazo") or String(zona).begins_with("pierna")
		var suerte := randf()
		if miembro and suerte < 0.22:
			sangra[zona] = Sangra.GRAVE
		elif suerte < 0.62:
			sangra[zona] = maxi(sangra.get(zona, 0), Sangra.LEVE)
			coagula.erase(zona)
	if abatido():
		salud = 0.0
	if dano > 2.0:
		sucia = minf(100.0, sucia + dano * 0.6)
	pulso = minf(pulso + 25.0, 185.0)
	return salud <= 0.0


## Un golpe al caer: torcedura y algo de vida.
func caida(rapidez: float) -> void:
	if rapidez > 10.0:
		torcedura = minf(100.0, torcedura + (rapidez - 10.0) * 9.0)
		salud = maxf(minf(salud, 5.0), salud - (rapidez - 10.0) * 2.5)


# --- Efectos ---------------------------------------------------------------

## Velocidad de movimiento, de 0,3 a 1: peso, cansancio, sed, hambre, frío y torcedura.
func velocidad(carga: float) -> float:
	var v := 1.0 - 0.2 * minf(carga, 1.0) - 0.15 * clampf(carga - 0.6, 0.0, 0.4)
	if carga > 1.0:
		# De más se anda igual, pero despacio: con 91 kg, a paso de caminar
		v *= maxf(0.55, 0.80 - 0.45 * (carga - 1.0))
	v *= lerpf(0.55, 1.0, smoothstep(0.0, 30.0, minf(descanso, minf(agua, comida))))
	if temperatura < 35.6:
		v *= 0.85
	# Sin aliento se frena hasta recuperarlo
	v *= lerpf(0.72, 1.0, smoothstep(0.0, 25.0, piernas))
	return maxf(0.3, v * (1.0 - 0.45 * smoothstep(15.0, 80.0, cojera())) * (1.0 - 0.40 * pierna_herida()))


## La torcedura que se nota: con un analgésico, casi nada.
func cojera() -> float:
	return torcedura * (0.25 if calmante > 0.0 else 1.0)


func puede_correr(carga: float) -> bool:
	return carga <= 1.0 and piernas > SIN_ALIENTO and cojera() < 50.0 and pierna_herida() < 0.6


## Cuánto le falta a la peor de esas zonas, de 0 a 1. Un analgésico lo disimula.
func _peor_de(a: StringName, b: StringName) -> float:
	return (1.0 - minf(zonas[a] / (ZONAS[a][1] as float), zonas[b] / (ZONAS[b][1] as float))) * (0.25 if calmante > 0.0 else 1.0)


func pierna_herida() -> float:
	return _peor_de(&"pierna_izq", &"pierna_der")


func brazo_herido() -> float:
	return _peor_de(&"brazo_izq", &"brazo_der")


## Con los brazos fríos o cansados se recarga más lento.
func torpeza() -> float:
	return 1.0 + 0.5 * brazos_mal() + 0.8 * brazo_herido()


func brazos_mal() -> float:
	return clampf(smoothstep(36.0, 35.2, temperatura) + smoothstep(30.0, 5.0, descanso) * 0.7, 0.0, 1.0)


func piernas_mal(carga: float) -> float:
	return clampf(maxf(maxf(cojera() / 60.0, pierna_herida()), maxf(1.0 - piernas / 35.0, 1.0 if carga > 1.0 else 0.0)), 0.0, 1.0)


# --- Palabras y colores ----------------------------------------------------

func texto_temperatura() -> String:
	if temperatura < 35.0:
		return "HIPOTERMIA"
	if temperatura < 35.9:
		return "FRÍO"
	if temperatura <= 37.6:
		return "NORMAL"
	return "CALOR" if temperatura < 38.5 else "GOLPE DE CALOR"


func color_temperatura() -> Color:
	if temperatura < 35.9:
		return COLOR_FRIO
	if temperatura <= 37.6:
		return COLOR_BIEN
	return COLOR_AVISO if temperatura < 38.5 else COLOR_MAL


func texto_pulso() -> String:
	return "ESTABLE" if pulso < 100.0 else ("ALTO" if pulso < 145.0 else "MUY ALTO")


func color_pulso() -> Color:
	return COLOR_BIEN if pulso < 100.0 else (COLOR_AVISO if pulso < 145.0 else COLOR_MAL)


func texto_ruido() -> String:
	return "BAJO" if ruido < 0.30 else ("MEDIO" if ruido < 0.60 else "ALTO")


func color_ruido() -> Color:
	return COLOR_BIEN if ruido < 0.30 else (COLOR_AVISO if ruido < 0.60 else COLOR_MAL)


static func color_barra(valor: float, normal: Color) -> Color:
	return normal if valor > 30.0 else (COLOR_AVISO if valor > 12.0 else COLOR_MAL)


## Altura del trazo del latido en el instante `f` (0 a 1): onda P, pico QRS y onda T.
static func latido(f: float) -> float:
	var t := fposmod(f, 1.0)
	return 0.12 * exp(-pow((t - 0.18) / 0.035, 2)) - 0.16 * exp(-pow((t - 0.265) / 0.012, 2)) + 1.0 * exp(-pow((t - 0.30) / 0.018, 2)) \
		- 0.30 * exp(-pow((t - 0.345) / 0.016, 2)) + 0.24 * exp(-pow((t - 0.56) / 0.055, 2))


# --- Comer y beber ---------------------------------------------------------

func _comer(p: Dictionary) -> Array:
	var da_agua: float = p.get("agua", 0)
	var da_comida: float = p.get("comida", 0)
	if da_agua <= 0.0 and da_comida <= 0.0:
		return [false, p.get("hace_ver", "Está vacía")]
	if da_agua > 0.0 and agua > 95.0:
		return [false, "No tienes sed"]
	if da_comida > 0.0 and comida > 95.0:
		return [false, "No tienes hambre"]
	agua = clampf(agua + da_agua, 0.0, 100.0)
	comida = minf(100.0, comida + da_comida)
	descanso = minf(100.0, descanso + (p.get("descanso", 0) as float))
	if p.get("sucia", false):
		estomago = 480.0
		return [true, "Agua: +%d %%, pero te cayó mal" % da_agua]
	return [true, "Agua: +%d %%" % da_agua if da_agua > 0.0 else "Comida: +%d %%" % da_comida]


# --- Usar cosas ------------------------------------------------------------

## Devuelve ["se gastó", texto].
## `zona`: dónde ponerlo. Sin decir nada, va a la que más lo necesita.
func usar(cual: StringName, zona := &"") -> Array:
	if Armeria.PROVISIONES.has(cual):
		return _comer(Armeria.PROVISIONES[cual])
	match cual:
		&"pila":
			if pila > 95.0:
				return [false, "El telémetro ya tiene pila"]
			pila = 100.0
			return [true, "Telémetro al 100 %"]
		&"pila_aa":
			# Van a lo que tenga menos: la radio o las gafas nocturnas
			if minf(pila_radio, pila_gafas) > 95.0:
				return [false, "La radio y las gafas ya tienen batería"]
			if pila_gafas < pila_radio:
				pila_gafas = 100.0
				return [true, "Gafas nocturnas al 100 %"]
			pila_radio = 100.0
			return [true, "Radio al 100 %"]
		&"venda":
			var z := zona if zona != &"" else _la_que_pide(Sangra.LEVE)
			if zonas[z] >= (ZONAS[z][1] as float) - 0.5 and not sangra.has(z):
				if torcedura < 1.0:
					return [false, "%s no necesita venda" % ZONAS[z][0]]
				torcedura = 0.0
				return [true, "Torcedura vendada"]
			_curar_zona(z, 30.0 * rinde)
			if String(z).begins_with("pierna"):
				torcedura = 0.0
			if sangra.get(z, 0) == Sangra.GRAVE:
				return [true, "%s vendado, pero sigue sangrando: usa torniquete" % ZONAS[z][0]]
			var paro := sangra.erase(z)
			return [true, "%s: +%d%s" % [ZONAS[z][0], roundi(30.0 * rinde), " y ya no sangra" if paro else ""]]
		&"torniquete":
			var z := zona if sangra.get(zona, 0) == Sangra.GRAVE else &""
			for otra: StringName in sangra:
				if z == &"" and sangra[otra] == Sangra.GRAVE:
					z = otra
			if z == &"":
				return [false, "Es solo para hemorragias graves"]
			sangra.erase(z)
			return [true, "%s: hemorragia detenida" % ZONAS[z][0]]
		&"botiquin_chico", &"botiquin", &"primeros_auxilios":
			var z := zona if zona != &"" else _la_que_pide(Sangra.GRAVE)
			if salud > 99.0 and torcedura < 1.0 and sucia < 1.0 and sangra.is_empty():
				return [false, "No te hace falta"]
			var puntos: float = {&"botiquin_chico": 40.0, &"botiquin": 75.0, &"primeros_auxilios": 160.0}[cual]
			_curar_de_a_poco(puntos, Objeto.CATALOGO[cual].cura, z)
			if cual == &"botiquin_chico":
				return [true, "Curando %s: %d puntos" % [(ZONAS[z][0] as String).to_lower(), roundi(40.0 * rinde)]]
			sangra.erase(z)
			torcedura = 0.0
			if cual == &"primeros_auxilios":
				sangra.clear()
				sucia = 0.0
				estomago = 0.0
			return [true, "Curando: %d puntos, primero %s" % [roundi(puntos * rinde), (ZONAS[z][0] as String).to_lower()]]
		&"analgesico":
			if torcedura < 1.0 and salud > 80.0 and pierna_herida() < 0.2 and brazo_herido() < 0.2:
				return [false, "No te duele nada"]
			calmante = 600.0
			return [true, "Sin dolor por 10 minutos"]
		&"desinfectante":
			if sucia < 1.0:
				return [false, "No tienes heridas que limpiar"]
			sucia = 0.0
			return [true, "Heridas limpias"]
		&"kit_medico":
			if salud > 99.0 and torcedura < 1.0 and sucia < 1.0 and estomago <= 0.0 and sangra.is_empty():
				return [false, "No te hace falta"]
			_curar_de_a_poco(TOTAL, Objeto.CATALOGO[cual].cura, &"")
			sangra.clear()
			torcedura = 0.0
			sucia = 0.0
			estomago = 0.0
			return [true, "Curando todo"]
		&"antibiotico":
			if sucia < 1.0 and estomago <= 0.0:
				return [false, "No tienes ninguna infección"]
			sucia = 0.0
			estomago = 0.0
			agua = maxf(0.0, agua - 8.0)
			return [true, "Infección controlada"]
		&"sales":
			if agua > 95.0 and estomago <= 0.0:
				return [false, "No te hace falta"]
			agua = minf(100.0, agua + 22.0)
			estomago = 0.0
			return [true, "Agua: +22 %"]
		&"gasa":
			if sangra.is_empty():
				return [false, "No estás sangrando"]
			var z := zona if sangra.has(zona) else &""
			for otra: StringName in sangra:
				if z == &"" or (zona == &"" and sangra[otra] > sangra[z]):
					z = otra
			sangra.erase(z)
			return [true, "%s: ya no sangra" % ZONAS[z][0]]
		&"ferula":
			var peor := &"pierna_izq"
			for otra: StringName in [&"pierna_der", &"brazo_izq", &"brazo_der"]:
				if zonas[otra] / (ZONAS[otra][1] as float) < zonas[peor] / (ZONAS[peor][1] as float):
					peor = otra
			var z: StringName = zona if String(zona).begins_with("brazo") or String(zona).begins_with("pierna") else peor
			if torcedura < 1.0 and zonas[z] >= (ZONAS[z][1] as float) - 0.5:
				return [false, "No tienes nada que entablillar"]
			torcedura = 0.0
			_curar_zona(z, 40.0)
			return [true, "%s con férula: +40" % ZONAS[z][0]]
		&"inyector_fuerza":
			fuerza = 300.0
			descanso = maxf(0.0, descanso - 15.0)
			return [true, "+10 kg de límite por 300 s"]
		&"inyector_aliento":
			aliento = 240.0
			agua = maxf(0.0, agua - 12.0)
			return [true, "Te recuperas al doble por 240 s"]
		&"inyector_pulso":
			calma = 180.0
			descanso = maxf(0.0, descanso - 10.0)
			return [true, "Pulso bajo por 180 s"]
		&"inyector_coagulante":
			if sangra.is_empty():
				return [false, "No estás sangrando"]
			sangra.clear()
			agua = maxf(0.0, agua - 10.0)
			return [true, "Se cortó todo el sangrado"]
		&"manta":  # Abriga, pero para dormir hace falta el saco
			temperatura = lerpf(temperatura, 36.6, 0.8)
			humedad *= 0.5
			return [false, "Entraste en calor"]
		&"colchoneta", &"colchon_inflable", &"saco":  # No se gasta, pero pasa una hora
			descanso = minf(100.0, descanso + ({&"colchoneta": 30.0, &"colchon_inflable": 40.0, &"saco": 35.0}[cual] as float))
			agua = maxf(0.0, agua - 4.0)
			comida = maxf(0.0, comida - 3.0)
			temperatura = lerpf(temperatura, 36.6, 0.8)
			humedad *= 0.4
			piernas = 100.0
			return [false, "Descansaste 1 hora"]
		&"abrigo":
			abrigo = 600.0
			return [false, "Abrigado por 10 minutos"]
	return [false, "Esto no se usa así"]


## Los puntos entran de a poco, a tantos por segundo. Si ya había una cura en marcha, se suma.
func _curar_de_a_poco(puntos: float, ritmo: float, zona: StringName) -> void:
	puntos *= rinde
	cura_falta += puntos
	cura_ritmo = maxf(ritmo, cura_ritmo if cura_falta > puntos else 0.0)
	cura_zona = zona


func _ir_curando(delta: float) -> void:
	if cura_falta <= 0.0:
		return
	var toca := minf(cura_falta, cura_ritmo * delta)
	cura_falta -= toca
	while toca > 0.01:
		var z := cura_zona
		if z == &"" or zonas[z] >= (ZONAS[z][1] as float) - 0.01:
			cura_zona = &""
			z = _la_mas_baja()
		if zonas[z] >= (ZONAS[z][1] as float) - 0.01:
			cura_falta = 0.0
			return
		toca = _curar_zona(z, toca)


func _la_mas_baja() -> StringName:
	var peor := &"torax"
	for z: StringName in zonas:
		if zonas[z] / (ZONAS[z][1] as float) < zonas[peor] / (ZONAS[peor][1] as float):
			peor = z
	return peor


## Lo que falta por entrar, de una vez: en la base no hay que esperar.
func terminar_cura() -> void:
	_ir_curando(cura_falta / maxf(cura_ritmo, 0.001) + 1.0)


## Qué pasaría al usarlo, sin tocar nada.
func probar(cual: StringName, zona := &"") -> Array:
	var como := {}
	for p: Dictionary in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.name != "salud":
			var v: Variant = get(p.name)
			como[p.name] = (v as Dictionary).duplicate() if v is Dictionary else v
	var que := usar(cual, zona)
	for n: String in como:
		set(n, como[n])
	return que


## Devuelve los puntos que sobraron.
func _curar_zona(z: StringName, puntos: float) -> float:
	var falta: float = (ZONAS[z][1] as float) - zonas[z]
	zonas[z] += minf(falta, puntos)
	return maxf(0.0, puntos - falta)


## Primero lo que sangra hasta ese grado; después, la que más puntos perdió.
func _la_que_pide(hasta: Sangra) -> StringName:
	var mejor := &"torax"
	var peor := -1.0
	for z: StringName in zonas:
		var urge: float = 1.0 - (zonas[z] as float) / (ZONAS[z][1] as float)
		if sangra.get(z, 0) > 0 and sangra[z] <= hasta:
			urge += 10.0 * (sangra[z] as float)
		if urge > peor:
			peor = urge
			mejor = z
	return mejor
