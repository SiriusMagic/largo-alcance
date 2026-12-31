class_name Dificultad
extends RefCounted
## Cuatro niveles: cuánto ven y aciertan, cuántos tiran a la vez, con qué ganas te persiguen y se cubren, y cuánto paga el encargo.
## En los cuatro disparan, se cubren y te buscan; cambia lo bien que lo hacen. MEDIA es como jugaba la 0.18.0, con enemigos que se mueven más.

const NOMBRE: Array[String] = ["FÁCIL", "MEDIA", "DIFÍCIL", "RANGER"]
const DICE: Array[String] = ["Ven menos, fallan más y te pierden pronto. Paga ×0,8", "Se cubren, avanzan y te buscan un rato. Paga normal",
	"Tiran en ráfagas, te rodean y no te sueltan. Paga ×1,3", "Sin marcas de la escuadra ni vida que vuelva sola: te persiguen hasta encontrarte. Paga ×1,7"]
## vista y oido: metros que multiplican. punteria, dano y vida (la de ellos): lo que multiplican. tiran: a la vez. rafaga: tiros seguidos. espera: entre ráfagas.
## suprimen: cuántos tiran a donde te vieron por última vez. persigue: segundos que corre tras de ti sin verte. busca: cuánto dura la búsqueda. mueve: qué tan seguido cambia de cubierta.
const DATOS: Array[Dictionary] = [
	{"vista": 0.75, "oido": 0.75, "punteria": 0.60, "dano": 0.65, "vida": 0.8, "tiran": 2, "suprimen": 1, "rafaga": 1, "espera": 1.5, "persigue": 5.0, "busca": 0.7, "mueve": 0.20, "prisa": 0.90, "miedo": 1.3, "marcas": true, "sana": true, "paga": 0.8},
	{"vista": 1.0, "oido": 1.0, "punteria": 1.0, "dano": 1.0, "vida": 1.0, "tiran": 4, "suprimen": 2, "rafaga": 1, "espera": 1.0, "persigue": 7.0, "busca": 1.0, "mueve": 0.40, "prisa": 1.0, "miedo": 1.0, "marcas": true, "sana": true, "paga": 1.0},
	{"vista": 1.15, "oido": 1.15, "punteria": 1.25, "dano": 1.2, "vida": 1.2, "tiran": 5, "suprimen": 2, "rafaga": 2, "espera": 0.85, "persigue": 22.0, "busca": 1.8, "mueve": 0.65, "prisa": 1.12, "miedo": 0.7, "marcas": true, "sana": true, "paga": 1.3},
	{"vista": 1.30, "oido": 1.30, "punteria": 1.45, "dano": 1.45, "vida": 1.4, "tiran": 6, "suprimen": 3, "rafaga": 3, "espera": 0.70, "persigue": 60.0, "busca": 3.0, "mueve": 0.85, "prisa": 1.22, "miedo": 0.45, "marcas": false, "sana": false, "paga": 1.7}]


static func nivel() -> int:
	return clampi(Principal.campana.dificultad, 0, 3) if Principal.campana != null else 1


static func de(cual: String) -> Variant:
	return DATOS[nivel()][cual]
