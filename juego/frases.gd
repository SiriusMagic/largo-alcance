class_name Frases
extends RefCounted
## Lo que se dicen: otras formas de decir lo mismo, y las charlas de cuando no pasa nada.

## Lo que se repite mucho se dice de varias maneras.
const VARIAS := {
	"¡Me dieron! No puedo caminar": ["¡Me dieron! No puedo caminar", "¡Estoy herido! Ayúdenme", "¡Me dieron! Sigo aquí, en el suelo"],
	"¡Me dieron!": ["¡Me dieron!", "¡Me dieron! Sigo vivo", "¡Me dieron! Vengan rápido", "¡Me dieron! No me dejen"],
	"¡Me cubro!": ["¡Me cubro!", "¡Voy a cubierto!", "¡Me tapo!"],
	"Me estoy vendando. Cúbreme": ["Me estoy vendando. Cúbreme", "Me curo y sigo"],
	"Cambio la placa": ["Cambio la placa", "Placa nueva. Un segundo"],
	"Lo perdimos": ["Lo perdimos", "No llegamos a tiempo"],
	"Me rompieron la placa": ["Me rompieron la placa", "La placa aguantó, pero se rompió"],
	"¡Me quedé sin placas!": ["¡Me quedé sin placas!", "¡Ya no tengo placas!"],
	"Voy. Quédate quieto": ["Voy. Quédate quieto", "Ya voy. No te muevas"],
	"Ya puedo seguir. Gracias": ["Ya puedo seguir. Gracias", "Estoy bien. Sigamos"],
	"Gracias. Ya puedo seguir": ["Gracias. Ya puedo seguir", "Te debo una. Vamos"],
	"¡A cubierto!": ["¡A cubierto!", "¡Cúbranse!"],
	"Vamos contigo": ["Vamos contigo", "Te seguimos"],
	"Alto. Esperamos aquí": ["Alto. Esperamos aquí", "Aquí nos quedamos"],
	"En silencio, pegados a ti": ["En silencio, pegados a ti", "Callados y pegados a ti"],
	"¡Ahora!": ["¡Ahora!", "¡Fuego!"],
	"Estoy contigo. Te marco a los que vea": ["Estoy contigo. Te marco a los que vea", "Yo miro, tú tiras"],
	"Aquí estamos, contigo": ["Aquí estamos, contigo", "Listos. Tú dices"]}

## Un golpe bien dado también se comenta: [cómo empieza, otras formas]. El resto de la frase se queda igual.
const COMIENZOS := {"Cayó uno": ["Cayó uno", "Uno menos"], "Uno se acerca": ["Uno se acerca", "Viene uno"]}

## Lo que grita un compañero cuando le dan y sigue en pie.
const LE_DIERON: Array[String] = ["¡Me dieron! Sigo en pie", "¡Me rozó una!", "¡Me están tirando a mí!"]
## Y lo que dice cuando a ti te dan.
const TE_DIERON: Array[String] = ["¡Te dieron! Cúbrete", "¡Cuidado! Te están tirando"]

## Charlas de a dos, en calma. [quién empieza, quién contesta, líneas alternadas]. &"" = cualquiera.
const CHARLAS: Array = [
	[&"", &"", ["¿Trajiste café?", "Traje agua. Es casi lo mismo", "No es ni parecido"]],
	[&"", &"", ["Qué silencio hay aquí", "Disfrútalo mientras dure"]],
	[&"", &"", ["Cuando volvamos, cocino yo", "Entonces como antes de llegar"]],
	[&"", &"", ["Me duelen los pies", "A mí la espalda. Vamos empatados"]],
	[&"", &"", ["¿Cuántas cuestas quedan?", "Una menos que hace un rato"]],
	[&"", &"", ["Mi hija ya sabe escribir su nombre", "Qué bueno. Guárdale una piedra de aquí"]],
	[&"", &"", ["¿Oíste eso?", "Fue mi estómago"]],
	[&"", &"", ["Buen lugar para acampar", "Sin nadie tirando, sería perfecto"]],
	[&"", &"", ["¿Sigues despierto?", "Con un ojo sí"]],
	[&"", &"", ["Revisa tus cargadores", "Ya los revisé dos veces"]],
	[&"observador", &"", ["Desde aquí se ve todo el valle", "Avísame si ves una panadería"]],
	[&"observador", &"operador_radio", ["¿Hay señal?", "Poca. Habla bonito a ver si sube"]],
	[&"operador_radio", &"", ["La radio pesa más que ayer", "Lo que pesa es el cansancio"]],
	[&"operador_radio", &"", ["Charlie Bravo pregunta si comimos", "Dile que mande el almuerzo"]],
	[&"medico_campo", &"", ["Tomen agua, aunque no tengan sed", "Sí, doctor"]],
	[&"medico_campo", &"", ["Hoy no quiero trabajar", "Yo tampoco quiero que trabajes"]],
	[&"mecanico", &"", ["Extraño mi taller", "¿Y el ruido?", "El ruido más que nada"]],
	[&"francotirador", &"", ["El secreto es respirar despacio", "El mío es no correr"]],
	[&"mando", &"", ["Vamos bien de tiempo", "Eso dijiste la otra vez, jefe"]],
	[&"medico", &"", ["¿Quién no se vacunó?", "Yo vi a Andrés esconderse"]],
	[&"intendente", &"", ["Traje de todo. Pidan sin pena", "¿Trajiste una cama?"]],
	[&"armero", &"", ["Ese cerrojo suena seco", "Ya lo limpio, Ramiro"]],
	[&"intel", &"", ["Hay más huellas que ayer", "¿Eso es bueno o malo?", "Es información"]],
	[&"apoyo", &"", ["El piloto dice que hay buen viento", "Que no se quede dormido"]],
	[&"temporada", &"", ["Abríguense, que esto baja más", "¿Más todavía?"]],
	[&"meteorologo", &"", ["Esas nubes no me gustan", "A ti no te gusta ninguna nube"]]]

## Si va uno solo, te habla a ti.
const SOLOS: Array[String] = ["Todo tranquilo por aquí", "Qué silencio hay aquí", "Vamos bien de tiempo", "Tomen agua, aunque no tengan sed", "Cuando volvamos, cocino yo"]

## Para las voces grabadas: lo que cambia (metros, cuántos) se dice con la frase más parecida. [pedazo del texto, lo que suena]
const PARECIDAS: Array = [
	["talibanes a ", "Veo a varios"], ["Un talibán a ", "Veo a uno"], ["Cayó uno", "Cayó uno"], ["Uno menos", "Uno menos"], ["¡Nos tiran por detrás!", "¡Nos tiran por detrás!"], ["¡Detrás de nosotros!", "¡Detrás de nosotros!"],
	["Uno nos busca", "Uno nos busca. Al suelo"], ["Uno se acerca", "Uno se acerca"], ["Viene uno", "Viene uno"], ["Viene", "Vienen más"], ["¡Nos replegamos", "¡Nos replegamos!"], ["Avanzamos al", "Avanzamos"],
	["Abrimos por el", "Abrimos por un lado"], ["Blanco marcado", "Blanco marcado"], ["Punto marcado", "Punto marcado"], ["Listo: vida", "Listo. Ya estás mejor"], ["Voy con ", "Voy con el herido"], ["Tengo a ", "Los tengo en el mapa"],
	["En dos minutos", "En dos minutos cambia el tiempo"], ["Fuego libre", "Fuego libre"], ["Emboscada", "Emboscada. Tiramos cuando entren"], ["Más lejos te perdemos", "Más lejos te perdemos. Acércate"], ["Civiles", "Civiles. No disparen"],
	["Confirmo", "Confirmado"], ["Recibido", "Recibido"], ["Copiado", "Copiado"], ["Te recojo", "Te recojo. Aguanta"], ["Te tengo", "Te tengo"], ["Ahí no puede bajar", "Ahí no puede bajar"], ["Apagón", "Apagón. Ponte las gafas"],
	["Mucho fuego", "Mucho fuego en la zona"], ["Sale el primer", "Sale el primer helicóptero"], ["Cae la noche", "Cae la noche. Sale el primer helicóptero"], ["Va a contar lo que vio", "Va a contar lo que vio. Llama al helicóptero"], ["salió con ellos", "Salió con ellos. Está bien"]]
const RUMBOS: Array[String] = ["al norte", "al noreste", "al este", "al sureste", "al sur", "al suroeste", "al oeste", "al noroeste"]
## Más frases sueltas que también se graban.
const SUELTAS: Array[String] = ["Entro a curarme", "Voy por vendas", "Voy por placas", "Subimos las cajas al tercer piso", "Cada uno a su puesto",
	"No pueden volver a aterrizar. Los que quedan bajan al sótano: ahí están a salvo", "Quedan veinte dando vueltas al hospital. De a uno y en silencio", "Vas sin escolta para la gente: los enfermeros los llevan. Tú cubre la pista",
	"Ahí no veo nada que medir", "Voy con ellos. Nos vemos en la base", "Te alejas mucho. Volvemos contigo", "Ya no me quedan curas", "Estás bien, no hace falta", "Solo tiramos si nos ven", "No hay dónde cubrirse. ¡Al suelo!",
	"Todos con el rifle de precisión. Que vengan", "Gracias, doc. Ya puedo seguir", "Ya va en camino", "Está en tierra. Sube", "Pasada rasante. ¡Cúbranse!", "Negativo, estoy sin reservas", "No me queda", "¡Ay!", "¡Ah, mi pierna!", "¡Ah, mi brazo!", "¡Me hirieron!"]


## Otra forma de decir lo mismo, distinta de la última.
static func variar(texto: String, ultima: String) -> String:
	if VARIAS.has(texto):
		var otras: Array = (VARIAS[texto] as Array).filter(func(t: String) -> bool: return t != ultima)
		return otras.pick_random()
	for c: String in COMIENZOS:
		if texto.begins_with(c):
			return (COMIENZOS[c] as Array).pick_random() + texto.trim_prefix(c)
	return texto


## Todo lo que se graba, una vez cada cosa.
static func grabadas() -> Array[String]:
	var lista: Array[String] = []
	for v: Array in VARIAS.values():
		lista.append_array(v)
	lista.append_array(LE_DIERON)
	lista.append_array(TE_DIERON)
	for c: Array in CHARLAS:
		lista.append_array(c[2])
	lista.append_array(SOLOS)
	for p: Array in PARECIDAS:
		lista.append(p[1])
	lista.append_array(RUMBOS)
	lista.append_array(SUELTAS)
	var una: Array[String] = []
	for t in lista:
		if not t in una:
			una.append(t)
	return una


static func archivo(texto: String) -> String:
	return "res://sonidos/voces/%s.ogg" % texto.md5_text().left(10)


## Como se lee en voz alta: sin símbolos ni abreviaturas.
static func hablado(texto: String) -> String:
	var t := texto
	var junta := RegEx.create_from_string("(\\d) (\\d{3})")
	t = junta.sub(t, "$1$2", true)
	for par: Array in [[" m/s", " metros por segundo"], [" kg", " kilos"], [" °C", " grados"], [" %", " por ciento"]]:
		t = t.replace(par[0], par[1])
	t = RegEx.create_from_string("(\\d) m\\b").sub(t, "$1 metros", true)
	t = RegEx.create_from_string("(\\d) s\\b").sub(t, "$1 segundos", true)
	t = RegEx.create_from_string("\\$ ?(\\d+)").sub(t, "$1 dólares", true)
	return t.replace("km", "kilómetros").replace("•", ",").replace("×", " por ")
