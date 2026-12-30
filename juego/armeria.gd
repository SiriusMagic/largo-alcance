class_name Armeria
extends RefCounted
## Todo lo que se pide en SUMINISTROS para la misión: armas, munición, protección, medicina, telémetros y descanso.
## Son números de juego, para que cada cosa se sienta distinta. Las balas de todos los rifles caen igual.

## `ranura` principal: rifle con mira. `larga` y `pistola`: se disparan sin mira, desde el valle.
## cada: segundos entre tiros. fuerza: 1 abate; menos, varios tiros. fuerte: cuánto se oye frente al .338. abre: cuánto se desvía.
const ARMAS := {
	&"rifle": {"nombre": "Rifle .338", "breve": ".338", "ranura": &"principal", "kilos": 6.90, "w": 6, "caben": 5, "tipos": [&"match", &"trazadora", &"perforante"],
		"cada": 1.6, "recarga": 2.2, "fuerza": 1.0, "fuerte": 1.45, "salto": 1.0, "sonido": &"disparo_338", "precio": 6200, "hace": "Equilibrado, con tres tipos de bala. Solo el rifle y un cargador"},
	&"rifle_308": {"nombre": "Rifle .308", "breve": ".308", "ranura": &"principal", "kilos": 5.10, "w": 6, "caben": 10, "tipos": [&"c308", &"c308p", &"c308t"],
		"cada": 1.2, "recarga": 2.0, "fuerza": 1.0, "fuerte": 0.85, "salto": 0.75, "sonido": &"tiro_308", "precio": 900, "hace": "El primer rifle: barato, liviano y con 10 balas. Solo el rifle y un cargador"},
	&"rifle_300": {"nombre": "Rifle .300", "breve": ".300", "ranura": &"principal", "kilos": 6.20, "w": 6, "caben": 5, "tipos": [&"c300"],
		"cada": 1.4, "recarga": 2.1, "fuerza": 1.0, "fuerte": 0.92, "salto": 0.85, "sonido": &"tiro_300", "precio": 3400, "hace": "Más liviano que el .338. Solo el rifle y un cargador"},
	&"rifle_50": {"nombre": "Rifle .50", "breve": ".50", "ranura": &"principal", "kilos": 11.80, "w": 7, "caben": 5, "tipos": [&"c50"],
		"cada": 2.4, "recarga": 3.2, "fuerza": 1.0, "fuerte": 1.6, "salto": 1.8, "sonido": &"tiro_50", "precio": 8900, "hace": "Atraviesa placas y se oye en todo el valle. No admite supresor"},
	&"rifle_50_auto": {"nombre": "Rifle .50 tipo Barrett", "breve": ".50 AUTO", "ranura": &"principal", "kilos": 13.40, "w": 7, "caben": 10, "tipos": [&"c50"],
		"cada": 0.85, "cada_auto": 0.24, "recarga": 3.4, "fuerza": 1.0, "fuerte": 1.7, "salto": 1.9, "sonido": &"tiro_50", "precio": 12500, "selector": true, "hace": "Selector: tiro a tiro o ráfaga. Atraviesa placas y es el más pesado"},
	&"carabina": {"nombre": "Fusil de apoyo", "breve": "FUSIL", "ranura": &"larga", "kilos": 3.40, "w": 6, "caben": 20, "tipos": [&"ligera", &"ligera_p", &"ligera_t"],
		"cada": 0.20, "recarga": 2.2, "fuerza": 0.50, "fuerte": 0.75, "salto": 0.012, "abre": 0.009, "alcance": 280.0, "seguido": true, "punto": true, "sonido": &"tiro_fusil", "precio": 2050, "hace": "Tiros seguidos hasta 280 m"},
	&"fusil_762": {"nombre": "Fusil de combate", "breve": "FUSIL 7,62", "ranura": &"larga", "kilos": 4.40, "w": 6, "caben": 20, "tipos": [&"c308", &"c308p", &"c308t"],
		"cada": 0.28, "recarga": 2.4, "fuerza": 0.70, "fuerte": 0.90, "salto": 0.020, "abre": 0.010, "alcance": 340.0, "seguido": true, "sonido": &"tiro_762", "precio": 2700, "hace": "Pega más fuerte y usa la bala del .308"},
	&"fusil_viejo": {"nombre": "Fusil de asalto 7,62 corto", "breve": "FUSIL VIEJO", "ranura": &"larga", "kilos": 3.80, "w": 6, "caben": 30, "tipos": [&"c39"],
		"cada": 0.17, "recarga": 2.6, "fuerza": 0.55, "fuerte": 0.92, "salto": 0.018, "abre": 0.014, "alcance": 220.0, "seguido": true, "sonido": &"tiro_762", "precio": 1150, "hace": "El de los talibanes: 30 balas y sus cargadores los llevan ellos"},
	&"subfusil": {"nombre": "Subfusil 9 mm", "breve": "SUBFUSIL", "ranura": &"larga", "kilos": 2.70, "w": 4, "caben": 25, "tipos": [&"nueve"],
		"cada": 0.11, "recarga": 1.8, "fuerza": 0.35, "fuerte": 0.45, "salto": 0.008, "abre": 0.016, "alcance": 110.0, "seguido": true, "sonido": &"tiro_subfusil", "precio": 1650, "hace": "Muy rápido, corto y con bala de pistola"},
	&"fusil_bullpup": {"nombre": "Fusil de asalto compacto", "breve": "COMPACTO", "ranura": &"larga", "kilos": 3.60, "w": 5, "caben": 20, "tipos": [&"ligera", &"ligera_p", &"ligera_t"],
		"cada": 0.15, "recarga": 2.6, "fuerza": 0.50, "fuerte": 0.78, "salto": 0.011, "abre": 0.011, "alcance": 260.0, "seguido": true, "punto": true, "sonido": &"tiro_fusil", "precio": 2650, "hace": "El cargador va detrás del gatillo: más corto y con el mismo cañón"},
	&"carabina_corta": {"nombre": "Carabina corta 5,56", "breve": "CARABINA", "ranura": &"larga", "kilos": 2.70, "w": 5, "caben": 20, "tipos": [&"ligera", &"ligera_p", &"ligera_t"],
		"cada": 0.17, "recarga": 2.0, "fuerza": 0.45, "fuerte": 0.82, "salto": 0.013, "abre": 0.012, "alcance": 190.0, "seguido": true, "punto": true, "sonido": &"tiro_fusil", "precio": 1780, "hace": "Ligera y rápida de sacar. Pierde alcance por el cañón corto"},
	&"carabina_palanca": {"nombre": "Carabina de palanca .45", "breve": "PALANCA", "ranura": &"larga", "kilos": 2.90, "w": 6, "caben": 9, "tipos": [&"cuarenta"],
		"cada": 0.72, "recarga": 0.5, "fuerza": 0.62, "fuerte": 0.60, "salto": 0.020, "abre": 0.007, "alcance": 140.0, "seguido": false, "sonido": &"tiro_45", "despues": &"bomba", "precio": 690, "hace": "De madera, precisa y barata. Se llena bala a bala"},
	&"subfusil_45": {"nombre": "Subfusil .45", "breve": "SUBFUSIL .45", "ranura": &"larga", "kilos": 3.10, "w": 5, "caben": 25, "tipos": [&"cuarenta"],
		"cada": 0.13, "recarga": 2.0, "fuerza": 0.46, "fuerte": 0.50, "salto": 0.012, "abre": 0.017, "alcance": 100.0, "seguido": true, "sonido": &"tiro_45", "precio": 1900, "hace": "Más lento que el de 9 mm, pero cada bala pega más"},
	&"subfusil_compacto": {"nombre": "Subfusil compacto 9 mm", "breve": "COMPACTO 9", "ranura": &"larga", "kilos": 1.90, "w": 3, "caben": 25, "tipos": [&"nueve"],
		"cada": 0.075, "recarga": 1.6, "fuerza": 0.32, "fuerte": 0.44, "salto": 0.010, "abre": 0.022, "alcance": 80.0, "seguido": true, "sonido": &"tiro_subfusil", "precio": 1380, "hace": "El más corto: ocupa 3 celdas y vacía el cargador en dos segundos"},
	&"ametralladora": {"nombre": "Ametralladora ligera 5,56", "breve": "LIGERA 5,56", "ranura": &"larga", "kilos": 7.40, "w": 7, "caben": 100, "tipos": [&"ligera", &"ligera_p", &"ligera_t"],
		"cada": 0.095, "recarga": 5.2, "fuerza": 0.50, "fuerte": 1.00, "salto": 0.009, "abre": 0.014, "alcance": 320.0, "seguido": true, "sonido": &"tiro_fusil", "precio": 5400, "hace": "Cinta de 100 balas. Pesa y tarda en recargar"},
	&"ametralladora_762": {"nombre": "Ametralladora 7,62", "breve": "LIGERA 7,62", "ranura": &"larga", "kilos": 9.60, "w": 7, "caben": 60, "tipos": [&"c308", &"c308p", &"c308t"],
		"cada": 0.12, "recarga": 5.8, "fuerza": 0.72, "fuerte": 1.15, "salto": 0.014, "abre": 0.015, "alcance": 380.0, "seguido": true, "sonido": &"tiro_762", "precio": 7900, "hace": "La que más pega de las automáticas. Cinta de 60 balas"},
	&"escopeta_doble": {"nombre": "Escopeta de dos cañones", "breve": "DOS CAÑONES", "ranura": &"larga", "kilos": 2.90, "w": 5, "caben": 2, "tipos": [&"perdigon", &"posta"],
		"cada": 0.28, "recarga": 0.55, "fuerza": 0.23, "fuerte": 1.00, "salto": 0.050, "abre": 0.012, "alcance": 40.0, "seguido": false, "sonido": &"tiro_escopeta", "precio": 340, "hace": "Dos tiros casi juntos y a recargar. La más barata"},
	&"rifle_monte": {"nombre": "Rifle de montaña .308", "breve": "MONTAÑA", "ranura": &"principal", "kilos": 4.60, "w": 6, "caben": 10, "tipos": [&"c308", &"c308p", &"c308t"],
		"cada": 1.35, "recarga": 2.0, "fuerza": 1.0, "fuerte": 0.88, "salto": 0.95, "sonido": &"tiro_308", "precio": 1900, "hace": "De cerrojo, el más liviano. Salta un poco más. Solo el rifle y un cargador"},
	&"rifle_tirador": {"nombre": "Rifle de tirador 7,62", "breve": "TIRADOR", "ranura": &"principal", "kilos": 6.30, "w": 6, "caben": 20, "tipos": [&"c308", &"c308p", &"c308t"],
		"cada": 0.45, "recarga": 2.4, "fuerza": 1.0, "fuerte": 0.95, "salto": 0.85, "semi": true, "sonido": &"tiro_308", "precio": 4600, "hace": "Semiautomático y con 20 balas: no hay que accionar el cerrojo. Solo el rifle y un cargador"},
	&"escopeta": {"nombre": "Escopeta de corredera", "breve": "ESCOPETA", "ranura": &"larga", "kilos": 3.30, "w": 6, "caben": 6, "tipos": [&"perdigon", &"posta"],
		"cada": 0.95, "recarga": 0.6, "fuerza": 0.20, "fuerte": 0.95, "salto": 0.040, "abre": 0.010, "alcance": 45.0, "seguido": false, "sonido": &"tiro_escopeta", "despues": &"bomba", "precio": 520, "hace": "Ocho perdigones por tiro, hasta 45 m"},
	&"escopeta_auto": {"nombre": "Escopeta semiautomática", "breve": "ESCOPETA", "ranura": &"larga", "kilos": 3.80, "w": 6, "caben": 8, "tipos": [&"perdigon", &"posta"],
		"cada": 0.38, "recarga": 0.6, "fuerza": 0.20, "fuerte": 0.95, "salto": 0.034, "abre": 0.011, "alcance": 45.0, "seguido": false, "sonido": &"tiro_escopeta", "precio": 1450, "hace": "Ocho cartuchos sin mover la corredera"},
	&"pistola": {"nombre": "Pistola 9 mm", "breve": "PISTOLA", "ranura": &"pistola", "kilos": 0.80, "w": 2, "caben": 12, "tipos": [&"nueve"],
		"cada": 0.28, "recarga": 1.5, "fuerza": 0.35, "fuerte": 0.40, "salto": 0.022, "abre": 0.016, "alcance": 70.0, "seguido": false, "sonido": &"tiro_pistola", "precio": 620, "hace": "Para cuando los tienes encima"},
	&"pistola_45": {"nombre": "Pistola .45", "breve": "PISTOLA .45", "ranura": &"pistola", "kilos": 1.10, "w": 2, "caben": 8, "tipos": [&"cuarenta"],
		"cada": 0.34, "recarga": 1.6, "fuerza": 0.50, "fuerte": 0.45, "salto": 0.030, "abre": 0.017, "alcance": 65.0, "seguido": false, "sonido": &"tiro_45", "precio": 980, "hace": "Dos tiros bastan, pero lleva 8"},
	&"pistola_chica": {"nombre": "Pistola compacta 9 mm", "breve": "COMPACTA", "ranura": &"pistola", "kilos": 0.58, "w": 2, "caben": 12, "tipos": [&"nueve"],
		"cada": 0.24, "recarga": 1.3, "fuerza": 0.33, "fuerte": 0.42, "salto": 0.026, "abre": 0.020, "alcance": 55.0, "seguido": false, "sonido": &"tiro_pistola", "precio": 480, "hace": "Pesa poco y se recarga más rápido"},
	&"revolver": {"nombre": "Revólver .45", "breve": "REVÓLVER", "ranura": &"pistola", "kilos": 1.20, "w": 2, "caben": 6, "tipos": [&"cuarenta"],
		"cada": 0.42, "recarga": 0.45, "fuerza": 0.62, "fuerte": 0.50, "salto": 0.036, "abre": 0.013, "alcance": 75.0, "seguido": false, "sonido": &"tiro_45", "precio": 760, "hace": "Seis balas, una por una, y las que más pegan de cerca"},
	&"pistola_sil": {"nombre": "Pistola silenciada", "breve": "SILENCIADA", "ranura": &"pistola", "kilos": 1.05, "w": 3, "caben": 12, "tipos": [&"nueve"],
		"cada": 0.32, "recarga": 1.5, "fuerza": 0.35, "fuerte": 0.09, "salto": 0.016, "abre": 0.014, "alcance": 60.0, "seguido": false, "sonido": &"tiro_sil", "precio": 1480, "hace": "Solo se oye a unos 55 m"},
	&"cuchillo": {"nombre": "Cuchillo de campo", "breve": "CUCHILLO", "ranura": &"filo", "kilos": 0.32, "w": 3, "alcance": 2.0, "cada": 0.9, "precio": 160, "hace": "Abate en silencio por la espalda"},
	&"navaja": {"nombre": "Navaja plegable", "breve": "NAVAJA", "ranura": &"filo", "kilos": 0.12, "w": 1, "alcance": 1.7, "cada": 1.5, "precio": 60, "hace": "Casi no pesa, pero tarda más"},
	&"bayoneta": {"nombre": "Bayoneta de servicio", "breve": "BAYONETA", "ranura": &"filo", "kilos": 0.42, "w": 3, "alcance": 2.2, "cada": 0.7, "precio": 260, "hace": "La más rápida"},
	&"machete": {"nombre": "Machete", "breve": "MACHETE", "ranura": &"filo", "kilos": 0.62, "w": 4, "alcance": 2.6, "cada": 1.1, "precio": 190, "hace": "Llega más lejos y pesa el doble"},
}

## Tipos de bala: su caja, su color de punta y para qué sirven. `perfora`: atraviesa placas.
const BALAS := {
	&"match": {"nombre": "Match", "caja": &"caja_balas", "titulo": "Caja munición .338 Lapua", "punta": Color("d08a4e"), "hace": "La de siempre", "kilos": 0.045, "precio": 6.60, "max": 40, "lote": 20, "color": Color("47603a")},
	&"trazadora": {"traza": true, "nombre": "Trazadora", "caja": &"caja_trazadora", "titulo": "Caja .338 Trazadora", "punta": Color("ff5a3c"), "hace": "Ves su vuelo, y ellos ven de dónde salió", "kilos": 0.045, "precio": 7.00, "max": 40, "lote": 20, "color": Color("7a3a2b")},
	&"perforante": {"nombre": "Perforante", "caja": &"caja_perforante", "titulo": "Caja .338 Perforante", "punta": Color("5d6a75"), "hace": "Atraviesa las placas de los talibanes", "kilos": 0.045, "precio": 7.25, "max": 40, "lote": 20, "color": Color("3c454d"), "perfora": true},
	&"c308": {"nombre": "7,62 común", "caja": &"caja_308", "titulo": "Caja .308 / 7,62", "punta": Color("c98a55"), "hace": "Para los rifles .308, el de tirador, el fusil de combate y la ametralladora 7,62", "kilos": 0.024, "precio": 1.40, "max": 60, "lote": 20, "color": Color("5b5233")},
	&"c308p": {"nombre": "7,62 perforante", "caja": &"caja_308p", "titulo": "Caja .308 Perforante", "punta": Color("5d6a75"), "hace": "Atraviesa placas. Entra en las mismas armas que la 7,62 común", "kilos": 0.024, "precio": 2.50, "max": 60, "lote": 20, "color": Color("32393f"), "perfora": true},
	&"c308t": {"traza": true, "nombre": "7,62 trazadora", "caja": &"caja_308t", "titulo": "Caja .308 Trazadora", "punta": Color("ff5a3c"), "hace": "Ves su vuelo, y ellos ven de dónde salió. Entra en las mismas armas que la 7,62 común", "kilos": 0.024, "precio": 2.10, "max": 60, "lote": 20, "color": Color("6a2f22")},
	&"c39": {"nombre": "7,62 corto", "caja": &"caja_39", "titulo": "Balas 7,62 corto", "punta": Color("b9793f"), "hace": "Para el fusil de asalto que llevan los talibanes", "kilos": 0.016, "precio": 0.49, "max": 60, "lote": 30, "color": Color("7a6238")},
	&"c300": {"nombre": ".300 Match", "caja": &"caja_300", "titulo": "Caja .300 Match", "punta": Color("d08a4e"), "hace": "Para el rifle .300", "kilos": 0.030, "precio": 4.20, "max": 40, "lote": 20, "color": Color("2f4a5c")},
	&"c50": {"nombre": ".50", "caja": &"caja_50", "titulo": "Caja .50", "punta": Color("6b5340"), "hace": "Para el rifle .50. Atraviesa placas", "kilos": 0.115, "precio": 5.50, "max": 20, "lote": 10, "color": Color("262a2d"), "perfora": true},
	&"ligera": {"nombre": "5,56", "caja": &"caja_carabina", "titulo": "Caja 5,56 fusil", "punta": Color("b9793f"), "hace": "Para fusiles de asalto, carabinas cortas y la ametralladora ligera", "kilos": 0.013, "precio": 0.60, "max": 60, "lote": 20, "color": Color("6a6a4a")},
	&"ligera_p": {"nombre": "5,56 perforante", "caja": &"caja_carabina_p", "titulo": "Caja 5,56 Perforante", "punta": Color("5d6a75"), "hace": "Atraviesa placas. Entra en las mismas armas que la 5,56", "kilos": 0.013, "precio": 1.20, "max": 60, "lote": 20, "color": Color("32393f"), "perfora": true},
	&"ligera_t": {"traza": true, "nombre": "5,56 trazadora", "caja": &"caja_carabina_t", "titulo": "Caja 5,56 Trazadora", "punta": Color("ff5a3c"), "hace": "Ves su vuelo, y ellos ven de dónde salió. Entra en las mismas armas que la 5,56", "kilos": 0.013, "precio": 1.00, "max": 60, "lote": 20, "color": Color("6a2f22")},
	&"nueve": {"nombre": "9 mm", "caja": &"caja_pistola", "titulo": "Caja 9 mm", "punta": Color("c98a55"), "hace": "Para pistolas y subfusiles de 9 mm", "kilos": 0.012, "precio": 0.32, "max": 50, "lote": 25, "color": Color("8a2f2a")},
	&"cuarenta": {"nombre": ".45", "caja": &"caja_45", "titulo": "Caja .45", "punta": Color("a8703f"), "hace": "Para la pistola, el revólver, el subfusil y la carabina .45", "kilos": 0.021, "precio": 0.55, "max": 50, "lote": 25, "color": Color("3d4a7a")},
	&"perdigon": {"nombre": "Perdigón 12", "caja": &"caja_perdigon", "titulo": "Cartuchos 12 perdigón", "punta": Color("b5372a"), "hace": "Ocho perdigones que se abren. Para escopetas", "kilos": 0.045, "precio": 1.10, "max": 30, "lote": 10, "color": Color("a5432f")},
	&"posta": {"nombre": "Bala única 12", "caja": &"caja_posta", "titulo": "Cartuchos 12 bala única", "punta": Color("2f5a3a"), "hace": "Un solo golpe hasta 90 m. Para escopetas", "kilos": 0.050, "precio": 1.40, "max": 30, "lote": 10, "color": Color("355c3c")},
}

## Cargadores sueltos: cuántas caben, qué tipos aceptan y en qué armas entran.
const CARGADORES := {
	&"cargador": {"nombre": "Cargador .338", "kilos": 0.40, "h": 2, "caben": 5, "tipos": [&"match", &"trazadora", &"perforante"], "armas": [&"rifle"], "precio": 125},
	&"cargador_308": {"nombre": "Cargador .308", "kilos": 0.28, "h": 2, "caben": 10, "tipos": [&"c308", &"c308p", &"c308t"], "armas": [&"rifle_308", &"rifle_monte"], "precio": 36},
	&"cargador_300": {"nombre": "Cargador .300", "kilos": 0.34, "h": 2, "caben": 5, "tipos": [&"c300"], "armas": [&"rifle_300"], "precio": 98},
	&"cargador_50": {"nombre": "Cargador .50", "kilos": 0.95, "h": 2, "caben": 5, "tipos": [&"c50"], "armas": [&"rifle_50", &"rifle_50_auto"], "precio": 140},
	&"cargador_carabina": {"nombre": "Cargador 5,56", "kilos": 0.22, "h": 2, "caben": 20, "tipos": [&"ligera", &"ligera_p", &"ligera_t"], "armas": [&"carabina", &"fusil_bullpup", &"carabina_corta"], "precio": 13},
	&"cargador_762": {"nombre": "Cargador 7,62", "kilos": 0.32, "h": 2, "caben": 20, "tipos": [&"c308", &"c308p", &"c308t"], "armas": [&"fusil_762", &"rifle_tirador"], "precio": 21},
	&"cargador_39": {"nombre": "Cargador 7,62 corto", "kilos": 0.33, "h": 2, "caben": 30, "tipos": [&"c39"], "armas": [&"fusil_viejo"], "precio": 18},
	&"cargador_subfusil": {"nombre": "Cargador subfusil", "kilos": 0.18, "h": 2, "caben": 25, "tipos": [&"nueve"], "armas": [&"subfusil", &"subfusil_compacto"], "precio": 27},
	&"cargador_pistola": {"nombre": "Cargador 9 mm", "kilos": 0.09, "h": 1, "caben": 12, "tipos": [&"nueve"], "armas": [&"pistola", &"pistola_sil", &"pistola_chica"], "precio": 24},
	&"cargador_45": {"nombre": "Cargador .45", "kilos": 0.11, "h": 1, "caben": 8, "tipos": [&"cuarenta"], "armas": [&"pistola_45"], "precio": 28},
	&"cargador_sub45": {"nombre": "Cargador subfusil .45", "kilos": 0.24, "h": 2, "caben": 25, "tipos": [&"cuarenta"], "armas": [&"subfusil_45"], "precio": 30},
	&"cinta_556": {"nombre": "Caja con cinta 5,56", "kilos": 0.60, "h": 2, "caben": 100, "tipos": [&"ligera", &"ligera_p", &"ligera_t"], "armas": [&"ametralladora"], "precio": 95},
	&"cinta_762": {"nombre": "Caja con cinta 7,62", "kilos": 0.75, "h": 2, "caben": 60, "tipos": [&"c308", &"c308p", &"c308t"], "armas": [&"ametralladora_762"], "precio": 120},
	# Los grandes: `de` es el normal al que reemplazan. Mismas celdas, muchas más balas y bastante más peso
	&"grande_338": {"nombre": "Cargador .338 largo", "de": &"cargador", "kilos": 0.78, "h": 2, "caben": 10, "tipos": [&"match", &"trazadora", &"perforante"], "armas": [&"rifle"], "precio": 181},
	&"tambor_338": {"nombre": "Tambor .338", "de": &"cargador", "kilos": 1.90, "h": 2, "caben": 25, "tipos": [&"match", &"trazadora", &"perforante"], "armas": [&"rifle"], "precio": 420},
	&"grande_308": {"nombre": "Cargador .308 largo", "de": &"cargador_308", "kilos": 0.72, "h": 2, "caben": 25, "tipos": [&"c308", &"c308p", &"c308t"], "armas": [&"rifle_308", &"rifle_monte"], "precio": 62},
	&"grande_300": {"nombre": "Cargador .300 largo", "de": &"cargador_300", "kilos": 1.05, "h": 2, "caben": 15, "tipos": [&"c300"], "armas": [&"rifle_300"], "precio": 165},
	&"cargador_50g": {"nombre": "Cargador .50 de diez", "de": &"cargador_50", "kilos": 1.85, "h": 2, "caben": 10, "tipos": [&"c50"], "armas": [&"rifle_50", &"rifle_50_auto"], "precio": 190},
	&"tambor_50": {"nombre": "Tambor .50", "de": &"cargador_50", "kilos": 4.60, "h": 2, "caben": 25, "tipos": [&"c50"], "armas": [&"rifle_50", &"rifle_50_auto"], "precio": 460},
	&"grande_carabina": {"nombre": "Cargador 5,56 largo", "de": &"cargador_carabina", "kilos": 0.48, "h": 2, "caben": 45, "tipos": [&"ligera", &"ligera_p", &"ligera_t"], "armas": [&"carabina", &"fusil_bullpup", &"carabina_corta"], "precio": 32},
	&"grande_762": {"nombre": "Cargador 7,62 largo", "de": &"cargador_762", "kilos": 0.74, "h": 2, "caben": 40, "tipos": [&"c308", &"c308p", &"c308t"], "armas": [&"fusil_762", &"rifle_tirador"], "precio": 48},
	&"tambor_39": {"nombre": "Tambor 7,62 corto", "de": &"cargador_39", "kilos": 1.10, "h": 2, "caben": 75, "tipos": [&"c39"], "armas": [&"fusil_viejo"], "precio": 110},
	&"grande_subfusil": {"nombre": "Cargador subfusil largo", "de": &"cargador_subfusil", "kilos": 0.40, "h": 2, "caben": 50, "tipos": [&"nueve"], "armas": [&"subfusil", &"subfusil_compacto"], "precio": 58},
	&"grande_pistola": {"nombre": "Cargador 9 mm largo", "de": &"cargador_pistola", "kilos": 0.24, "h": 1, "caben": 25, "tipos": [&"nueve"], "armas": [&"pistola", &"pistola_sil", &"pistola_chica"], "precio": 42},
	&"grande_45": {"nombre": "Cargador .45 largo", "de": &"cargador_45", "kilos": 0.29, "h": 1, "caben": 20, "tipos": [&"cuarenta"], "armas": [&"pistola_45"], "precio": 46},
}

## Lo demás. `protege` es la parte del golpe que para y `aguanta`, cuánto daño soporta antes de romperse.
const EQUIPO := {
	&"placa_ceramica": {"nombre": "Placa cerámica", "categoria": &"chaleco", "kilos": 2.60, "w": 2, "h": 2, "ranura": &"placa", "protege": 0.80, "aguanta": 90.0, "cubre": 1.0, "material": "Cerámica", "hace_ver": "Para el 80 % del golpe", "precio": 950, "tono": Color("4a4c3c")},
	&"placa_ligera": {"nombre": "Placa ligera", "categoria": &"chaleco", "kilos": 1.40, "w": 2, "h": 2, "ranura": &"placa", "protege": 0.50, "aguanta": 55.0, "cubre": 1.0, "material": "Polietileno", "hace_ver": "Para el 50 % del golpe", "precio": 480, "tono": Color("6b6450")},
	&"placa_acero": {"nombre": "Placa de acero", "categoria": &"chaleco", "kilos": 4.20, "w": 2, "h": 2, "ranura": &"placa", "protege": 0.70, "aguanta": 230.0, "cubre": 1.0, "material": "Acero", "hace_ver": "Para el 70 % y dura mucho", "precio": 620, "tono": Color("5b5f63")},
	&"placa_compuesta": {"nombre": "Placa compuesta", "categoria": &"chaleco", "kilos": 2.10, "w": 2, "h": 2, "ranura": &"placa", "protege": 0.86, "aguanta": 125.0, "cubre": 1.0, "material": "Cerámica y fibra", "hace_ver": "Para el 86 % y pesa menos", "precio": 1900, "tono": Color("33383a")},
	&"placa_chica": {"nombre": "Placa chica", "categoria": &"chaleco", "kilos": 1.00, "w": 1, "h": 2, "ranura": &"placa", "protege": 0.76, "aguanta": 70.0, "cubre": 0.6, "material": "Cerámica", "hace_ver": "Para el 76 %, pero solo cubre el 60 % del pecho", "precio": 420, "tono": Color("57523c")},
	&"casco": {"nombre": "Casco balístico", "categoria": &"chaleco", "kilos": 1.40, "w": 2, "h": 2, "ranura": &"cabeza", "protege": 0.15, "aguanta": 80.0, "material": "Aramida", "hace_ver": "Un tiro en la cabeza duele 15 % menos. Con montura para gafas nocturnas", "precio": 820},
	&"casco_ligero": {"nombre": "Casco ligero", "categoria": &"chaleco", "kilos": 0.95, "w": 2, "h": 2, "ranura": &"cabeza", "protege": 0.08, "aguanta": 50.0, "material": "Fibra", "hace_ver": "Un tiro en la cabeza duele 8 % menos. Con montura para gafas nocturnas", "precio": 520},
	&"casco_pesado": {"nombre": "Casco reforzado", "categoria": &"chaleco", "kilos": 2.30, "w": 2, "h": 2, "ranura": &"cabeza", "protege": 0.26, "aguanta": 140.0, "material": "Acero y aramida", "hace_ver": "Un tiro en la cabeza duele 26 % menos. Sin montura para gafas nocturnas", "precio": 1650},
	&"chaleco": {"nombre": "Portaplacas", "categoria": &"chaleco", "kilos": 2.10, "w": 3, "h": 3, "ranura": &"chaleco", "protege": 0.15, "aguanta": 110.0, "bolsas": Vector2i(5, 4), "nivel": 2, "material": "Nailon", "hace_ver": "3 portacargadores, una bolsa y 5 bolsillos. Para el 15 % en los costados", "precio": 900},
	&"chaleco_ligero": {"nombre": "Chaleco ligero", "categoria": &"chaleco", "kilos": 1.20, "w": 3, "h": 3, "ranura": &"chaleco", "protege": 0.0, "aguanta": 60.0, "bolsas": Vector2i(5, 3), "nivel": 0, "material": "Nailon fino", "hace_ver": "2 portacargadores, una bolsa y 4 bolsillos. No protege los costados", "precio": 420},
	&"chaleco_pesado": {"nombre": "Chaleco pesado", "categoria": &"chaleco", "kilos": 3.90, "w": 3, "h": 3, "ranura": &"chaleco", "protege": 0.45, "aguanta": 180.0, "bolsas": Vector2i(5, 5), "nivel": 5, "material": "Aramida", "hace_ver": "4 portacargadores, una bolsa y 6 bolsillos. Para el 45 % en los costados", "precio": 1900},
	&"pechera_cuatro": {"nombre": "Pechera de cuatro cargadores", "categoria": &"chaleco", "kilos": 0.70, "w": 3, "h": 2, "ranura": &"chaleco", "protege": 0.0, "aguanta": 60.0, "bolsas": Vector2i(5, 2), "nivel": 0, "material": "Nailon fino", "hace_ver": "4 portacargadores y nada más: sin bolsillos ni protección", "precio": 240, "tono": Color("6d6a55")},
	&"pechera_alforjas": {"nombre": "Pechera con alforjas", "categoria": &"chaleco", "kilos": 0.95, "w": 3, "h": 2, "ranura": &"chaleco", "protege": 0.0, "aguanta": 70.0, "bolsas": Vector2i(5, 3), "nivel": 0, "material": "Lona", "hace_ver": "Un portacargador y dos bolsas grandes a los lados, sin bolsillos", "precio": 310, "tono": Color("7b6c4c")},
	&"blindado_oculto": {"nombre": "Chaleco blindado oculto", "categoria": &"chaleco", "kilos": 1.30, "w": 3, "h": 3, "ranura": &"chaleco", "protege": 0.10, "aguanta": 70.0, "bolsas": Vector2i(3, 1), "nivel": 1, "material": "Aramida fina", "hace_ver": "Liviano y con solo dos bolsillos separados", "precio": 420, "tono": Color("2e3134")},
	&"blindado_liso": {"nombre": "Chaleco blindado liso", "categoria": &"chaleco", "kilos": 3.10, "w": 3, "h": 3, "ranura": &"chaleco", "protege": 0.36, "aguanta": 160.0, "bolsas": Vector2i(2, 2), "nivel": 4, "material": "Aramida", "hace_ver": "Protege bien y es sin bolsillos: solo una bolsa interior de 2×2", "precio": 980, "tono": Color("4f5a3a")},
	&"blindado_asalto": {"nombre": "Chaleco blindado de asalto", "categoria": &"chaleco", "kilos": 5.20, "w": 3, "h": 4, "ranura": &"chaleco", "protege": 0.55, "aguanta": 240.0, "bolsas": Vector2i(5, 4), "nivel": 6, "material": "Aramida y acero", "hace_ver": "El que más protege, con cuello y hombreras. 3 portacargadores, 4 bolsillos y una bolsa ancha", "precio": 2350, "tono": Color("4a4a3c")},
	&"porta_minimo": {"nombre": "Portaplacas mínimo", "categoria": &"chaleco", "kilos": 0.85, "w": 3, "h": 2, "ranura": &"chaleco", "protege": 0.10, "aguanta": 65.0, "bolsas": Vector2i(2, 2), "nivel": 1, "material": "Nailon fino", "hace_ver": "Solo sostiene dos placas y dos cargadores. El más liviano con placas", "precio": 360, "tono": Color("34363a")},
	&"porta_cuatro": {"nombre": "Portaplacas de cuatro placas", "categoria": &"chaleco", "kilos": 2.60, "w": 3, "h": 3, "ranura": &"chaleco", "protege": 0.25, "aguanta": 140.0, "bolsas": Vector2i(5, 4), "nivel": 3, "material": "Nailon y aramida", "hace_ver": "Placas al frente, atrás y en los dos costados. 4 portacargadores", "precio": 1650, "tono": Color("84693f")},
	&"blindado_mangas": {"nombre": "Chaleco con mangas blindadas", "categoria": &"chaleco", "kilos": 4.60, "w": 3, "h": 4, "ranura": &"chaleco", "protege": 0.36, "aguanta": 190.0, "bolsas": Vector2i(5, 3), "nivel": 4, "material": "Aramida", "hace_ver": "Cubre también los hombros y los antebrazos", "precio": 1980, "tono": Color("4f5a3a")},
	&"blindado_completo": {"nombre": "Armadura de asalto completa", "categoria": &"chaleco", "kilos": 7.80, "w": 3, "h": 4, "ranura": &"chaleco", "protege": 0.45, "aguanta": 260.0, "bolsas": Vector2i(5, 4), "nivel": 5, "material": "Aramida y acero", "hace_ver": "Del cuello a las piernas, con cuatro placas. Pesa: vas más lento", "precio": 3900, "tono": Color("34363a")},
	&"blindado_explosivos": {"nombre": "Traje antiexplosivos", "categoria": &"chaleco", "kilos": 14.0, "w": 3, "h": 4, "ranura": &"chaleco", "protege": 0.55, "aguanta": 420.0, "bolsas": Vector2i(2, 1), "nivel": 6, "explosion": 0.75, "material": "Aramida gruesa", "hace_ver": "Lo que más cubre: una explosión cerca duele 75 % menos. Casi sin bolsillos", "precio": 6200, "tono": Color("34363a")},
	&"auricular_basico": {"nombre": "Auricular sencillo", "categoria": &"chaleco", "kilos": 0.22, "w": 2, "h": 2, "ranura": &"oidos", "oye": 25.0, "aisla": 0.15, "hace_ver": "Oyes pasos a 25 m", "precio": 180},
	&"auricular_pro": {"nombre": "Auricular de reconocimiento", "categoria": &"chaleco", "kilos": 0.42, "w": 2, "h": 2, "ranura": &"oidos", "oye": 70.0, "aisla": 0.60, "hace_ver": "Oyes pasos a 70 m, aun con lluvia", "precio": 1250},
	&"orejeras": {"nombre": "Orejeras de tiro", "categoria": &"chaleco", "kilos": 0.30, "w": 2, "h": 2, "ranura": &"oidos", "oye": 0.0, "aisla": 0.80, "hace_ver": "Casi no oyes tus tiros, pero tampoco los pasos", "precio": 95},
	&"mascara_gas": {"nombre": "Máscara antigás de un filtro", "categoria": &"chaleco", "kilos": 0.70, "w": 2, "h": 2, "ranura": &"cara", "hace_ver": "Protege del gas. Abriga la cara como un buff", "precio": 210},
	&"mascara_gas_doble": {"nombre": "Máscara antigás de dos filtros", "categoria": &"chaleco", "kilos": 0.80, "w": 2, "h": 2, "ranura": &"cara", "hace_ver": "Protege del gas. Abriga la cara como un buff", "precio": 290},
	&"mascara_visor": {"nombre": "Máscara antigás panorámica", "categoria": &"chaleco", "kilos": 0.85, "w": 2, "h": 2, "ranura": &"cara", "hace_ver": "Protege del gas, con un visor ancho. Abriga la cara como un buff", "precio": 380},
	&"telemetro_100": {"nombre": "Telémetro 100 m", "categoria": &"tactico", "kilos": 0.15, "w": 1, "h": 1, "ranura": &"telemetro", "alcance": 100.0, "gasta": 0.2, "zoom": 1, "hace_ver": "Mide hasta 100 m con 4 aumentos", "precio": 90},
	&"telemetro_500": {"nombre": "Telémetro 500 m", "categoria": &"tactico", "kilos": 0.24, "w": 1, "h": 1, "ranura": &"telemetro", "alcance": 500.0, "gasta": 0.4, "zoom": 2, "hace_ver": "Mide hasta 500 m con 8 aumentos", "precio": 340},
	&"telemetro_2000": {"nombre": "Telémetro 2000 m", "categoria": &"tactico", "kilos": 0.55, "w": 2, "h": 1, "ranura": &"telemetro", "alcance": 2000.0, "gasta": 0.8, "zoom": 3, "hace_ver": "Mide hasta 2000 m con 16 aumentos", "precio": 2400},
	&"telemetro_3000": {"nombre": "Telémetro 3000 m", "categoria": &"tactico", "kilos": 0.80, "w": 2, "h": 2, "ranura": &"telemetro", "alcance": 3000.0, "gasta": 1.0, "zoom": 3, "hace_ver": "Militar: mide hasta 3000 m con 16 aumentos", "precio": 5200},
	&"gafas_verdes": {"nombre": "Gafas nocturnas, fósforo verde", "categoria": &"tactico", "kilos": 0.59, "w": 2, "h": 1, "ranura": &"nocturnas", "fosforo": Color(0.42, 1.0, 0.46), "ganancia": 3.4, "dura": 2700.0, "hace_ver": "Ves de noche en verde. Van en un casco", "precio": 2900},
	&"gafas_blancas": {"nombre": "Gafas nocturnas, fósforo blanco", "categoria": &"tactico", "kilos": 0.52, "w": 2, "h": 1, "ranura": &"nocturnas", "fosforo": Color(0.80, 0.94, 1.0), "ganancia": 4.2, "dura": 3600.0, "hace_ver": "Más nítidas y la batería dura más. Van en un casco", "precio": 3895},
	&"visor_mano": {"nombre": "Visor nocturno de mano, fósforo verde", "categoria": &"tactico", "kilos": 0.33, "w": 1, "h": 1, "ranura": &"nocturnas", "de_mano": true, "fosforo": Color(0.42, 1.0, 0.46), "ganancia": 3.0, "dura": 3000.0, "hace_ver": "Se sostiene con la mano: no pide casco, pero bajas el arma", "precio": 1150},
	&"visor_mano_blanco": {"nombre": "Visor nocturno de mano, fósforo blanco", "categoria": &"tactico", "kilos": 0.30, "w": 1, "h": 1, "ranura": &"nocturnas", "de_mano": true, "fosforo": Color(0.80, 0.94, 1.0), "ganancia": 3.7, "dura": 3600.0, "hace_ver": "Más nítido. No pide casco, pero bajas el arma", "precio": 2300},
	&"clip_verde": {"nombre": "Visor nocturno de mira, fósforo verde", "categoria": &"tactico", "kilos": 0.42, "w": 2, "h": 1, "ranura": &"clip", "fosforo": Color(0.42, 1.0, 0.46), "ganancia": 3.6, "dura": 3000.0, "hace_ver": "Va delante de la mira: ves de noche por el lente, sin casco", "precio": 3100},
	&"clip_blanco": {"nombre": "Visor nocturno de mira, fósforo blanco", "categoria": &"tactico", "kilos": 0.38, "w": 2, "h": 1, "ranura": &"clip", "fosforo": Color(0.80, 0.94, 1.0), "ganancia": 4.4, "dura": 3900.0, "hace_ver": "Va delante de la mira. Más nítido y la batería dura más", "precio": 6100},
	&"clip_termico": {"nombre": "Mira térmica", "categoria": &"tactico", "kilos": 0.64, "w": 2, "h": 1, "ranura": &"clip", "fosforo": Color(1, 1, 1), "ganancia": 1.0, "dura": 2100.0, "termica": true, "hace_ver": "Va delante de la mira. Las personas y los animales brillan en blanco, de día y con niebla también", "precio": 8900},
	# Las piezas del rifle: se compran sueltas y se ponen en ARMERÍA
	&"mira_525": {"nombre": "Mira 5-25×56", "categoria": &"tactico", "kilos": 1.10, "w": 2, "h": 1, "pieza": &"mira", "corto": "5-25×56", "hace_ver": "Negra. Por ahora, mismos aumentos que las otras", "precio": 3900},
	&"mira_636": {"nombre": "Mira 6-36×56", "categoria": &"tactico", "kilos": 1.35, "w": 2, "h": 1, "pieza": &"mira", "corto": "6-36×56", "hace_ver": "Bronce, torretas altas. Por ahora, mismos aumentos que las otras", "precio": 3000},
	&"mira_110": {"nombre": "Mira 1-10×24", "categoria": &"tactico", "kilos": 0.62, "w": 2, "h": 1, "pieza": &"mira", "corto": "1-10×24", "hace_ver": "La más liviana. Por ahora, mismos aumentos que las otras", "precio": 2500},
	&"montura_34": {"nombre": "Montura de 34 mm", "categoria": &"tactico", "kilos": 0.24, "w": 1, "h": 1, "pieza": &"montura", "corto": "34 mm", "hace_ver": "Las anillas que sujetan la mira al riel. Sin ella no se puede poner una mira", "precio": 230},
	&"bipode": {"nombre": "Bípode plegable", "categoria": &"tactico", "kilos": 0.42, "w": 2, "h": 1, "pieza": &"bipode", "corto": "plegable", "hace_ver": "Acostado, el rifle salta menos y ves el lente más grande", "precio": 340},
	&"supresor": {"nombre": "Supresor", "categoria": &"tactico", "kilos": 0.52, "w": 2, "h": 1, "pieza": &"boca", "corto": "puesto", "hace_ver": "El tiro se oye desde un tercio menos de distancia. No entra en los .50", "precio": 1250},
	&"laser_rojo": {"nombre": "Láser rojo para el arma", "categoria": &"tactico", "kilos": 0.11, "w": 1, "h": 1, "ranura": &"laser", "punto": Color(1.0, 0.13, 0.09), "hace_ver": "Desde la cadera el tiro se abre 40 % menos. Encendido te ven más", "precio": 280},
	&"laser_ir": {"nombre": "Láser infrarrojo para el arma", "categoria": &"tactico", "kilos": 0.14, "w": 1, "h": 1, "ranura": &"laser", "punto": Color(0.95, 1.0, 0.95), "ir": true, "hace_ver": "Solo se ve con visión nocturna: ayuda igual y no te delata", "precio": 1050},
	&"mochila_ligera": {"nombre": "Mochila ligera (25 L)", "categoria": &"mochila", "kilos": 0.90, "w": 2, "h": 3, "ranura": &"mochila", "bolsas": Vector2i(4, 5), "limite": 55.0, "soporte": false, "hace_ver": "4×5: 20 celdas. Pesa poco, pero sin soporte para el panel", "precio": 210},
	&"mochila_media": {"nombre": "Mochila media (35 L)", "categoria": &"mochila", "kilos": 1.50, "w": 3, "h": 3, "ranura": &"mochila", "bolsas": Vector2i(4, 8), "limite": 70.0, "soporte": true, "hace_ver": "28 celdas, bolsillos para granadas y aparatos, y soporte para el panel solar", "precio": 390},
	&"mochila_grande": {"nombre": "Mochila de asalto (50 L)", "categoria": &"mochila", "kilos": 2.40, "w": 3, "h": 4, "ranura": &"mochila", "bolsas": Vector2i(5, 9), "limite": 80.0, "soporte": true, "hace_ver": "35 celdas, una funda de placa y bolsillos. Aguanta 10 kg más", "precio": 760},
	&"mochila_patrulla": {"nombre": "Mochila de patrulla (30 L)", "categoria": &"mochila", "kilos": 1.15, "w": 2, "h": 3, "ranura": &"mochila", "bolsas": Vector2i(4, 7), "limite": 62.0, "soporte": false, "hace_ver": "24 celdas y bolsillos. Alta y angosta, sin soporte para el panel", "precio": 260},
	&"mochila_cuadrada": {"nombre": "Mochila de médico (32 L)", "categoria": &"mochila", "kilos": 1.40, "w": 3, "h": 3, "ranura": &"mochila", "bolsas": Vector2i(5, 6), "limite": 66.0, "soporte": true, "hace_ver": "25 celdas y una fila aparte para lo de curar", "precio": 330},
	&"mochila_municion": {"nombre": "Mochila de munición (40 L)", "categoria": &"mochila", "kilos": 2.00, "w": 3, "h": 3, "ranura": &"mochila", "bolsas": Vector2i(5, 7), "limite": 84.0, "soporte": true, "hace_ver": "Cinco cargadores a mano, granadas y 20 celdas", "precio": 640},
	&"mochila_arma": {"nombre": "Mochila con funda de arma (45 L)", "categoria": &"mochila", "kilos": 2.70, "w": 3, "h": 4, "ranura": &"mochila", "bolsas": Vector2i(5, 8), "limite": 82.0, "soporte": true, "hace_ver": "Llevas un arma larga más, en su propia funda", "precio": 820},
	&"mochila_blindada": {"nombre": "Mochila de placas (38 L)", "categoria": &"mochila", "kilos": 2.20, "w": 3, "h": 3, "ranura": &"mochila", "bolsas": Vector2i(4, 9), "limite": 80.0, "soporte": true, "hace_ver": "Dos placas de repuesto en sus fundas y 24 celdas", "precio": 700},
	&"mochila_expedicion": {"nombre": "Mochila de expedición (80 L)", "categoria": &"mochila", "kilos": 3.60, "w": 3, "h": 4, "ranura": &"mochila", "bolsas": Vector2i(5, 12), "limite": 95.0, "soporte": true, "hace_ver": "La más grande: 45 celdas y de todo en su sitio. Pesa bastante", "precio": 1480},
	&"panel_chico": {"nombre": "Panel solar 6 W", "categoria": &"tactico", "kilos": 0.28, "w": 1, "h": 2, "ranura": &"panel", "vatios": 6.0, "hace_ver": "Va en la tapa de la mochila o puesto al sol", "precio": 240},
	&"panel_solar": {"nombre": "Panel solar 10 W", "categoria": &"tactico", "kilos": 0.45, "w": 1, "h": 2, "ranura": &"panel", "vatios": 10.0, "hace_ver": "Va en la tapa de la mochila o puesto al sol", "precio": 480},
	&"panel_grande": {"nombre": "Panel solar 15 W", "categoria": &"tactico", "kilos": 0.80, "w": 2, "h": 2, "ranura": &"panel", "vatios": 15.0, "hace_ver": "Carga rápido, pero pesa el doble", "precio": 890},
	&"bateria_externa": {"nombre": "Cargador portátil 37 Wh", "categoria": &"tactico", "kilos": 0.35, "w": 1, "h": 2, "max": 1, "wh": 37.0, "hace_ver": "Llena la radio, las gafas y el telémetro unas dos veces", "precio": 320},
	&"bateria_chica": {"nombre": "Cargador portátil 18 Wh", "categoria": &"tactico", "kilos": 0.19, "w": 1, "h": 1, "max": 1, "wh": 18.5, "hace_ver": "La mitad de carga y de peso", "precio": 170},
	&"ghillie_arido": {"nombre": "Traje de hojarasca árido", "categoria": &"chaleco", "kilos": 2.20, "w": 3, "h": 2, "ranura": &"capa", "bioma": &"arido", "hace_ver": "Quieto te ven mucho menos en el valle. Tapa el panel", "precio": 680},
	&"ghillie_selva": {"nombre": "Traje de hojarasca de selva", "categoria": &"chaleco", "kilos": 2.20, "w": 3, "h": 2, "ranura": &"capa", "bioma": &"selva", "hace_ver": "Quieto te ven mucho menos en la selva. Tapa el panel", "precio": 680},
	&"ghillie_nieve": {"nombre": "Traje blanco de nieve", "categoria": &"chaleco", "kilos": 1.40, "w": 3, "h": 2, "ranura": &"capa", "bioma": &"nieve", "hace_ver": "Quieto te ven mucho menos en la nieve. Tapa el panel", "precio": 620},
	&"malla_mira": {"nombre": "Malla antirreflejo", "categoria": &"tactico", "kilos": 0.05, "w": 1, "h": 1, "ranura": &"malla", "hace_ver": "El sol no brilla en el lente: te ven menos al usar la mira", "precio": 95},
	&"shemagh": {"nombre": "Pañuelo shemagh", "categoria": &"chaleco", "kilos": 0.16, "w": 1, "h": 1, "ranura": &"cara", "hace_ver": "Para la arena y el polvo, y abriga de noche", "precio": 40},
	&"granada": {"nombre": "Granada", "categoria": &"municion", "kilos": 0.40, "w": 1, "h": 1, "max": 3, "hace_ver": "Estalla a los 4 segundos: 6 m a la redonda", "precio": 85},
	&"granada_humo": {"nombre": "Granada de humo", "categoria": &"municion", "kilos": 0.45, "w": 1, "h": 1, "max": 3, "hace_ver": "Una nube de 7 m por 24 segundos: no te ven a través de ella", "precio": 60},
	&"granada_gas": {"nombre": "Granada de gas", "categoria": &"municion", "kilos": 0.45, "w": 1, "h": 1, "max": 3, "hace_ver": "Los hace toser y salir de donde se cubren. A ti también, si no llevas máscara antigás", "precio": 110},
	&"granada_conmocion": {"nombre": "Granada de conmoción", "categoria": &"municion", "kilos": 0.40, "w": 1, "h": 1, "max": 3, "hace_ver": "Aturde a 9 m a la redonda y los deja lentos un rato", "precio": 95},
	&"granada_cegadora": {"nombre": "Granada cegadora", "categoria": &"municion", "kilos": 0.35, "w": 1, "h": 1, "max": 3, "hace_ver": "Hasta 16 m, no ven ni apuntan unos segundos. No la mires", "precio": 90},
	&"notas": {"nombre": "Notas de campo", "categoria": &"tactico", "kilos": 0.03, "w": 1, "h": 1, "max": 3, "hace": "Marca a los enemigos a menos de 900 m", "precio": 60},
	&"analgesico": {"nombre": "Analgésicos", "categoria": &"medicina", "grupo": &"medicinas", "kilos": 0.02, "w": 1, "h": 1, "max": 6, "hace": "10 minutos sin cojear", "tarda": 3.2, "precio": 14},
	&"desinfectante": {"nombre": "Desinfectante", "categoria": &"medicina", "grupo": &"lesiones", "kilos": 0.12, "w": 1, "h": 1, "max": 3, "hace": "Limpia las heridas", "tarda": 2.6, "precio": 26},
	&"primeros_auxilios": {"nombre": "Kit de primeros auxilios", "categoria": &"medicina", "grupo": &"kits", "kilos": 0.55, "w": 2, "h": 1, "max": 1, "hace": "160 puntos a 40 por segundo, corta todo sangrado y limpia heridas", "tarda": 4.0, "cura": 40.0, "precio": 320},
	&"antibiotico": {"nombre": "Antibióticos", "categoria": &"medicina", "grupo": &"medicinas", "kilos": 0.03, "w": 1, "h": 1, "max": 4, "hace": "Limpia la herida infectada y el estómago", "pide": "−8 de agua", "tarda": 3.2, "precio": 58},
	&"sales": {"nombre": "Sales de rehidratación", "categoria": &"medicina", "grupo": &"medicinas", "kilos": 0.30, "w": 1, "h": 1, "max": 3, "hace": "+22 de agua y calma el estómago", "tarda": 3.4, "precio": 24},
	&"gasa": {"nombre": "Gasa hemostática", "categoria": &"medicina", "grupo": &"lesiones", "kilos": 0.06, "w": 1, "h": 1, "max": 3, "hace": "Corta cualquier sangrado, también en el tronco. No cura puntos", "tarda": 3.6, "precio": 95},
	&"ferula": {"nombre": "Férula moldeable", "categoria": &"medicina", "grupo": &"lesiones", "kilos": 0.14, "w": 1, "h": 2, "max": 1, "hace": "Quita la torcedura y +40 en un brazo o una pierna", "tarda": 4.2, "precio": 110},
	&"botiquin_chico": {"nombre": "Botiquín de bolsillo", "categoria": &"medicina", "grupo": &"kits", "kilos": 0.16, "w": 1, "h": 1, "max": 2, "usos": true, "hace": "40 puntos a 20 por segundo", "tarda": 2.8, "cura": 20.0, "precio": 88},
	&"inyector_fuerza": {"nombre": "Inyector de esfuerzo", "categoria": &"medicina", "grupo": &"farmacos", "kilos": 0.04, "w": 1, "h": 1, "max": 3, "hace": "+10 kg de límite por 300 s", "pide": "−15 de energía", "tarda": 2.2, "precio": 240},
	&"inyector_aliento": {"nombre": "Inyector de aliento", "categoria": &"medicina", "grupo": &"farmacos", "kilos": 0.04, "w": 1, "h": 1, "max": 3, "hace": "Las piernas y el aire se recuperan al doble por 240 s", "pide": "−12 de agua", "tarda": 2.2, "precio": 210},
	&"inyector_pulso": {"nombre": "Inyector de calma", "categoria": &"medicina", "grupo": &"farmacos", "kilos": 0.04, "w": 1, "h": 1, "max": 3, "hace": "Baja el pulso por 180 s", "pide": "−10 de energía", "tarda": 2.2, "precio": 260},
	&"inyector_coagulante": {"nombre": "Inyector coagulante", "categoria": &"medicina", "grupo": &"farmacos", "kilos": 0.04, "w": 1, "h": 1, "max": 3, "hace": "Corta todo el sangrado de una vez", "pide": "−10 de agua", "tarda": 2.0, "precio": 190},
	&"purificador": {"nombre": "Filtro purificador", "categoria": &"comida", "kilos": 0.10, "w": 1, "h": 1, "max": 1, "hace": "Limpia el agua que recoges. Dura 25 envases", "precio": 85},
	&"colchoneta": {"nombre": "Colchoneta de espuma", "categoria": &"tactico", "kilos": 0.45, "w": 3, "h": 1, "max": 1, "reposo": 88, "hace": "Se tiende en el suelo, con el saco encima: 1 hora da +45 %", "precio": 70},
	&"colchon_inflable": {"nombre": "Colchón inflable", "categoria": &"tactico", "kilos": 0.75, "w": 2, "h": 1, "max": 1, "reposo": 100, "hace": "Se tiende en el suelo, con el saco encima: 1 hora da +55 %", "precio": 260},
	&"recolector": {"nombre": "Recolector de lluvia", "categoria": &"tactico", "kilos": 0.90, "w": 2, "h": 1, "max": 1, "hace": "Se arma en el suelo y junta agua limpia cuando llueve o nieva: una botella cada 22 s, hasta 3 litros", "precio": 140},
	&"manta_termica": {"nombre": "Manta térmica de suelo", "categoria": &"tactico", "kilos": 0.60, "w": 2, "h": 1, "max": 1, "reposo": 85, "hace": "Se extiende en el suelo: acostado encima no pierdes calor, y ahí tiras, recargas y duermes", "precio": 180},
	&"saco": {"nombre": "Saco de dormir", "categoria": &"tactico", "kilos": 1.30, "w": 2, "h": 2, "max": 1, "reposo": 95, "hace": "Sin él no puedes dormir. Tendido en el suelo, 1 hora da +35 %", "precio": 340},
}

## Comida y agua: cuánto suben. `queda`: el envase que deja. `sucia`: hay que purificarla o enferma.
const PROVISIONES := {
	&"snack": {"nombre": "Frutos secos", "kilos": 0.05, "w": 1, "h": 1, "max": 6, "comida": 8, "precio": 8},
	&"pan": {"nombre": "Pan plano", "kilos": 0.12, "w": 1, "h": 1, "max": 3, "comida": 14, "agua": -2, "precio": 4},
	&"chocolate": {"nombre": "Chocolate", "kilos": 0.05, "w": 1, "h": 1, "max": 6, "comida": 7, "descanso": 6, "precio": 10},
	&"galletas": {"nombre": "Galletas saladas", "kilos": 0.09, "w": 1, "h": 1, "max": 4, "comida": 12, "agua": -3, "precio": 7},
	&"carne_seca": {"nombre": "Carne seca", "kilos": 0.08, "w": 1, "h": 1, "max": 4, "comida": 16, "agua": -4, "precio": 19},
	&"lata": {"nombre": "Lata de estofado", "kilos": 0.42, "w": 1, "h": 1, "max": 2, "comida": 24, "precio": 22},
	&"racion": {"nombre": "Ración militar MRE", "kilos": 0.55, "w": 1, "h": 2, "max": 3, "comida": 30, "precio": 35},
	&"barrita": {"nombre": "Barra energética", "kilos": 0.06, "w": 1, "h": 1, "max": 4, "comida": 10, "precio": 12},
	&"botella": {"nombre": "Agua embotellada (500 ml)", "kilos": 0.52, "w": 1, "h": 2, "max": 2, "agua": 20, "queda": &"botella_vacia", "precio": 9},
	&"agua": {"nombre": "Cantimplora de agua (1L)", "kilos": 0.75, "w": 2, "h": 2, "max": 2, "agua": 35, "queda": &"agua_vacia", "precio": 40},
	&"botella_vacia": {"nombre": "Botella vacía", "kilos": 0.02, "w": 1, "h": 2, "max": 2, "llena": &"botella_sucia", "hace_ver": "Rellénala en un pozo o una charca", "precio": 3},
	&"agua_vacia": {"nombre": "Cantimplora vacía", "kilos": 0.12, "w": 2, "h": 2, "max": 2, "llena": &"agua_sucia", "hace_ver": "Rellénala en un pozo o una charca", "precio": 24},
	&"botella_sucia": {"nombre": "Botella sin purificar", "kilos": 0.52, "w": 1, "h": 2, "max": 2, "agua": 20, "sucia": true, "queda": &"botella_vacia", "limpia": &"botella"},
	&"agua_sucia": {"nombre": "Cantimplora sin purificar", "kilos": 0.75, "w": 2, "h": 2, "max": 2, "agua": 35, "sucia": true, "queda": &"agua_vacia", "limpia": &"agua"},
}

## Forma de cada rifle: hasta dónde llega el cañón, qué lleva en la boca y su color.
const FORMAS := {
	&"rifle": {"boca": -0.60, "sil": true, "tono": Color("35332a"), "caja": Vector3(0.026, 0.085, 0.075), "grueso": 1.0},
	&"rifle_308": {"boca": -0.62, "sil": false, "tono": Color("6d6148"), "caja": Vector3(0.024, 0.070, 0.110), "grueso": 0.95},
	&"rifle_monte": {"boca": -0.56, "sil": false, "tono": Color("6b4a2e"), "caja": Vector3(0.022, 0.066, 0.075), "grueso": 0.82},
	&"rifle_tirador": {"boca": -0.60, "sil": false, "tono": Color("4a4d42"), "caja": Vector3(0.026, 0.072, 0.150), "grueso": 0.95, "semi": true},
	&"rifle_300": {"boca": -0.70, "sil": false, "tono": Color("3c4044"), "caja": Vector3(0.026, 0.080, 0.060), "grueso": 1.0},
	&"rifle_50_auto": {"boca": -0.86, "sil": false, "tono": Color("2c2e30"), "caja": Vector3(0.040, 0.125, 0.150), "grueso": 1.5, "auto": true},
	&"rifle_50": {"boca": -0.78, "sil": false, "tono": Color("4a4838"), "caja": Vector3(0.036, 0.115, 0.120), "grueso": 1.35},
}


## Cómo se reparten las celdas de cada chaleco: dónde y para qué. Lo que no está en ninguna bolsa es hueco: cada modelo tiene su silueta.
const BOLSAS := {
	&"chaleco": [[Rect2i(0, 0, 1, 2), &"cargador"], [Rect2i(1, 0, 1, 2), &"cargador"], [Rect2i(2, 0, 1, 2), &"cargador"], [Rect2i(4, 0, 1, 1), &"bolsillo"], [Rect2i(4, 1, 1, 1), &"bolsillo"], [Rect2i(0, 2, 1, 1), &"bolsillo"], [Rect2i(1, 2, 1, 1), &"bolsillo"], [Rect2i(2, 2, 1, 1), &"bolsillo"], [Rect2i(3, 2, 2, 2), &"bolsa"]],
	&"chaleco_ligero": [[Rect2i(1, 0, 1, 2), &"cargador"], [Rect2i(2, 0, 1, 2), &"cargador"], [Rect2i(3, 0, 2, 2), &"bolsa"], [Rect2i(0, 1, 1, 1), &"bolsillo"], [Rect2i(0, 2, 1, 1), &"bolsillo"], [Rect2i(1, 2, 1, 1), &"bolsillo"], [Rect2i(2, 2, 1, 1), &"bolsillo"]],
	&"chaleco_pesado": [[Rect2i(0, 0, 1, 2), &"cargador"], [Rect2i(1, 0, 1, 2), &"cargador"], [Rect2i(2, 0, 1, 2), &"cargador"], [Rect2i(3, 0, 1, 2), &"cargador"], [Rect2i(4, 0, 1, 1), &"bolsillo"], [Rect2i(4, 1, 1, 1), &"bolsillo"], [Rect2i(0, 2, 1, 1), &"bolsillo"], [Rect2i(1, 2, 1, 1), &"bolsillo"], [Rect2i(2, 2, 1, 1), &"bolsillo"], [Rect2i(0, 3, 2, 1), &"bolsillo"], [Rect2i(3, 2, 2, 2), &"bolsa"], [Rect2i(1, 4, 3, 1), &"bolsa"]],
	&"pechera_cuatro": [[Rect2i(0, 0, 1, 2), &"cargador"], [Rect2i(1, 0, 1, 2), &"cargador"], [Rect2i(3, 0, 1, 2), &"cargador"], [Rect2i(4, 0, 1, 2), &"cargador"]],
	&"pechera_alforjas": [[Rect2i(0, 0, 2, 3), &"bolsa"], [Rect2i(2, 0, 1, 2), &"cargador"], [Rect2i(3, 0, 2, 3), &"bolsa"]],
	&"blindado_oculto": [[Rect2i(0, 0, 1, 1), &"bolsillo"], [Rect2i(2, 0, 1, 1), &"bolsillo"]],
	&"porta_minimo": [[Rect2i(0, 0, 1, 2), &"cargador"], [Rect2i(1, 0, 1, 2), &"cargador"]],
	&"porta_cuatro": [[Rect2i(0, 0, 1, 2), &"cargador"], [Rect2i(1, 0, 1, 2), &"cargador"], [Rect2i(2, 0, 1, 2), &"cargador"], [Rect2i(3, 0, 1, 2), &"cargador"], [Rect2i(4, 0, 1, 1), &"bolsillo"], [Rect2i(4, 1, 1, 1), &"bolsillo"], [Rect2i(0, 2, 3, 2), &"bolsa"], [Rect2i(3, 2, 2, 1), &"bolsillo"], [Rect2i(3, 3, 2, 1), &"bolsillo"]],
	&"blindado_mangas": [[Rect2i(0, 0, 1, 2), &"cargador"], [Rect2i(1, 0, 1, 2), &"cargador"], [Rect2i(2, 0, 1, 2), &"cargador"], [Rect2i(3, 0, 2, 2), &"bolsa"], [Rect2i(0, 2, 1, 1), &"bolsillo"], [Rect2i(2, 2, 1, 1), &"bolsillo"], [Rect2i(4, 2, 1, 1), &"bolsillo"]],
	&"blindado_completo": [[Rect2i(0, 0, 1, 2), &"cargador"], [Rect2i(1, 0, 1, 2), &"cargador"], [Rect2i(2, 0, 1, 2), &"cargador"], [Rect2i(3, 0, 1, 2), &"cargador"], [Rect2i(4, 0, 1, 2), &"cargador"], [Rect2i(0, 2, 2, 2), &"bolsa"], [Rect2i(3, 2, 2, 2), &"bolsa"], [Rect2i(2, 2, 1, 1), &"bolsillo"]],
	&"blindado_explosivos": [[Rect2i(0, 0, 1, 1), &"bolsillo"], [Rect2i(1, 0, 1, 1), &"bolsillo"]],
	# Las mochilas: el cuerpo va arriba y los bolsillos con nombre, abajo. Así lo guardado en una partida vieja queda donde estaba
	&"mochila_patrulla": [[Rect2i(0, 0, 4, 6), &"bolsa"], [Rect2i(0, 6, 2, 1), &"arrojadizos"], [Rect2i(2, 6, 2, 1), &"especiales"]],
	&"mochila_cuadrada": [[Rect2i(0, 0, 5, 5), &"bolsa"], [Rect2i(0, 5, 5, 1), &"medicina"]],
	&"mochila_media": [[Rect2i(0, 0, 4, 7), &"bolsa"], [Rect2i(0, 7, 2, 1), &"arrojadizos"], [Rect2i(2, 7, 2, 1), &"especiales"]],
	&"mochila_grande": [[Rect2i(0, 0, 5, 7), &"bolsa"], [Rect2i(0, 7, 2, 2), &"placas"], [Rect2i(2, 7, 3, 1), &"arrojadizos"], [Rect2i(2, 8, 3, 1), &"especiales"]],
	&"mochila_municion": [[Rect2i(0, 0, 5, 4), &"bolsa"], [Rect2i(0, 4, 1, 2), &"cargador"], [Rect2i(1, 4, 1, 2), &"cargador"], [Rect2i(2, 4, 1, 2), &"cargador"], [Rect2i(3, 4, 1, 2), &"cargador"], [Rect2i(4, 4, 1, 2), &"cargador"], [Rect2i(0, 6, 3, 1), &"arrojadizos"], [Rect2i(3, 6, 2, 1), &"especiales"]],
	&"mochila_arma": [[Rect2i(0, 0, 2, 7), &"arma"], [Rect2i(2, 0, 3, 7), &"bolsa"], [Rect2i(0, 7, 2, 1), &"arrojadizos"], [Rect2i(2, 7, 3, 1), &"especiales"]],
	&"mochila_blindada": [[Rect2i(0, 0, 4, 6), &"bolsa"], [Rect2i(0, 6, 2, 2), &"placas"], [Rect2i(2, 6, 2, 2), &"placas"], [Rect2i(0, 8, 2, 1), &"arrojadizos"], [Rect2i(2, 8, 2, 1), &"especiales"]],
	&"mochila_expedicion": [[Rect2i(0, 0, 5, 9), &"bolsa"], [Rect2i(0, 9, 2, 2), &"placas"], [Rect2i(2, 9, 1, 2), &"cargador"], [Rect2i(3, 9, 1, 2), &"cargador"], [Rect2i(4, 9, 1, 2), &"cargador"], [Rect2i(0, 11, 2, 1), &"arrojadizos"], [Rect2i(2, 11, 2, 1), &"especiales"], [Rect2i(4, 11, 1, 1), &"llaves"]],
	&"blindado_liso": [[Rect2i(0, 0, 2, 2), &"bolsa"]],
	&"blindado_asalto": [[Rect2i(0, 0, 1, 2), &"cargador"], [Rect2i(1, 0, 1, 2), &"cargador"], [Rect2i(2, 0, 1, 2), &"cargador"], [Rect2i(3, 0, 2, 1), &"bolsillo"], [Rect2i(3, 1, 1, 1), &"bolsillo"], [Rect2i(4, 1, 1, 1), &"bolsillo"], [Rect2i(0, 2, 3, 2), &"bolsa"], [Rect2i(4, 2, 1, 1), &"bolsillo"]],
}


## En qué apartado va cada arma.
const APARTADO := {&"rifle": &"cerrojo", &"rifle_308": &"cerrojo", &"rifle_300": &"cerrojo", &"rifle_50": &"cerrojo", &"rifle_monte": &"cerrojo", &"rifle_50_auto": &"tirador", &"rifle_tirador": &"tirador",
	&"carabina": &"asalto", &"fusil_762": &"asalto", &"fusil_viejo": &"asalto", &"fusil_bullpup": &"asalto", &"carabina_corta": &"carabina", &"carabina_palanca": &"carabina",
	&"subfusil": &"subfusil", &"subfusil_45": &"subfusil", &"subfusil_compacto": &"subfusil", &"ametralladora": &"ligera", &"ametralladora_762": &"ligera",
	&"escopeta": &"escopeta", &"escopeta_auto": &"escopeta", &"escopeta_doble": &"escopeta"}

static func clase(id: StringName) -> StringName:
	return APARTADO.get(id, ARMAS[id].ranura)          # pistola y filo se llaman igual que su ranura


## Un tiro y accionas a mano: solo así queda la vaina adentro.
static func de_cerrojo(id: StringName) -> bool:
	return clase(id) == &"cerrojo"


static func lleva_laser(id: StringName) -> bool:
	return ARMAS[id].ranura == &"principal" or (clase(id) in [&"asalto", &"subfusil", &"ligera"] or id == &"carabina_corta")


## Cómo dispara: lo que se lee en la tienda, en la armería y al lado de las balas.
static func modo(id: StringName, auto := false) -> String:
	var a: Dictionary = ARMAS[id]
	if a.ranura == &"filo":
		return ""
	if a.has("selector"):
		return "Automática" if auto else "Semiautomática"
	if a.has("semi"):
		return "Semiautomática"
	if a.ranura == &"principal":
		return "De cerrojo"
	if a.has("despues"):
		return "De corredera" if id == &"escopeta" else "De palanca"
	return "Automática" if a.seguido else "Semiautomática"


## Para las fichas: la que tiene selector hace las dos cosas.
static func modos(id: StringName) -> String:
	return "Semi y automática" if ARMAS[id].has("selector") else modo(id)


## El cargador que trae puesto de fábrica. Nada si se llena cartucho a cartucho.
static func cargador_de(arma: StringName) -> StringName:
	if arma == &"rifle_50_auto":
		return &"cargador_50g"
	for id: StringName in CARGADORES:
		if arma in CARGADORES[id].armas and not CARGADORES[id].has("de"):
			return id
	return &""


## Todos los que entran en esa arma, del más chico al más grande.
static func cargadores_de(arma: StringName) -> Array:
	var ids := CARGADORES.keys().filter(func(id: StringName) -> bool: return arma in CARGADORES[id].armas)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return CARGADORES[a].caben < CARGADORES[b].caben)
	return ids


## Lo que pesa el rifle solo. En ARMAS está con la mira, la montura, el bípode y el supresor que traía antes.
static func pelado(id: StringName) -> float:
	var a: Dictionary = ARMAS[id]
	if a.ranura != &"principal":
		return a.kilos
	var quita: float = EQUIPO[&"mira_525"].kilos + EQUIPO[&"montura_34"].kilos + EQUIPO[&"bipode"].kilos
	return snappedf(a.kilos - quita - (EQUIPO[&"supresor"].kilos if FORMAS[id].sil else 0.0), 0.01)


## Cuánto se oye un tiro de esa arma: con supresor, un tercio menos.
const CALLA := 0.69

static func se_oye(o: Objeto) -> float:
	return (ARMAS[o.id].get("fuerte", 1.0) as float) * (CALLA if o.boca != &"" else 1.0)


## Si esa pieza se puede montar en ese rifle.
static func admite(arma: StringName, pieza: StringName) -> bool:
	return ARMAS[arma].ranura == &"principal" and (pieza != &"boca" or not arma in [&"rifle_50", &"rifle_50_auto"])


static func catalogo() -> Dictionary:
	var c := {}
	for id: StringName in ARMAS:
		var a: Dictionary = ARMAS[id]
		c[id] = {"nombre": a.nombre, "categoria": &"arma", "kilos": pelado(id), "w": a.w, "h": 1 if a.ranura == &"filo" else 2, "max": 1, "ranura": a.ranura, "hace_ver": a.hace, "precio": a.precio}
	for id: StringName in CARGADORES:
		var k: Dictionary = CARGADORES[id]
		c[id] = {"nombre": k.nombre, "categoria": &"municion", "kilos": k.kilos, "w": 1, "h": k.h, "max": 1, "precio": k.precio, "hace_ver": "Lleva %d balas" % k.caben}
	for t: StringName in BALAS:
		var b: Dictionary = BALAS[t]
		c[b.caja] = {"nombre": b.titulo, "categoria": &"municion", "kilos": 0.0, "w": 1 if t in [&"nueve", &"cuarenta"] else 2, "h": 1, "max": b.max, "precio": b.precio, "lote": b.lote}
	for id: StringName in PROVISIONES:
		var p: Dictionary = PROVISIONES[id].duplicate()
		p["categoria"] = &"comida"
		var sube: Array[String] = []
		for que: Array in [["comida", "comida"], ["agua", "agua"], ["descanso", "descanso"]]:
			if p.get(que[0], 0) != 0:
				sube.append("%s%d %% de %s" % ["+" if p[que[0]] > 0 else "−", absi(p[que[0]]), que[1]])
		if not sube.is_empty():
			p["hace"] = ", ".join(sube) + (", pero enferma si no la purificas" if p.has("sucia") else "")
		c[id] = p
	for id: StringName in EQUIPO:
		c[id] = EQUIPO[id].duplicate()
		if not c[id].has("max"):
			c[id]["max"] = 1
	return c


# --- Modelos ------------------------------------------------------------------
# A lo largo de Y, con la boca hacia abajo y la mira hacia +Z, como el rifle del operador.

## `de_cerca`: con las miras abiertas, para apuntar por ellas en primera persona.
static func modelo(id: StringName, traje: Dictionary, bipode := false, de_cerca := false) -> Node3D:
	if FORMAS.has(id):
		return Operador.hacer_rifle(traje.merged({&"rifle": id}, true), bipode, bipode or de_cerca)
	var nodo := _modelo(id, de_cerca)
	var que := "pistola" if ARMAS[id].ranura == &"pistola" else "larga"
	_pintar(nodo, traje.get(StringName("acabado_" + que), &"fabrica"), traje.get(&"patron", &"arido"))
	_cargador_grande(nodo, id, traje.get(StringName("cargador_" + que), &""))
	if traje.get(&"laser", &"") != &"" and lleva_laser(id):
		var m := Molde.new()
		_laser_puesto(m, Vector3(0.034, -0.10 if clase(id) != &"subfusil" else -0.02, 0.006))
		m.en(nodo)
	return nodo


## El arma de esa ranura con lo suyo: cualquiera puede ir en el arnés o en la espalda.
static func del_sitio(traje: Dictionary, sitio: StringName, de_cerca := false) -> Node3D:
	var id: StringName = traje.get(sitio, &"rifle")
	if id == &"":
		return Node3D.new()        # esa ranura va vacía
	var t := traje
	if sitio == &"larga" and FORMAS.has(id):
		t = traje.merged({&"arma": traje.get(&"acabado_larga", &"fabrica"), &"cargador_rifle": traje.get(&"cargador_larga", &"")}, true)
		for que in Objeto.PIEZAS:
			if traje.has(StringName(que + "_larga")):
				t[que] = traje[StringName(que + "_larga")]
	elif sitio == &"rifle" and not FORMAS.has(id):
		t = traje.merged({&"acabado_larga": traje.get(&"arma", &"fabrica"), &"cargador_larga": traje.get(&"cargador_rifle", &"")}, true)
	var nodo := modelo(id, t, false, de_cerca)
	Apariencia.vestir(nodo, id, traje.get(&"apariencia", {}).get(sitio, {}))
	return nodo


## Lo que se pinta y lo que es de metal, para cada acabado.
static func pintura(acabado: StringName, patron: StringName) -> Array:
	match acabado:
		&"pintura":
			return [Colores.camuflaje(5.0, patron), Colores.tela(Color(Vestuario.PATRONES[patron].tonos[1]).darkened(0.15), 9.0)]
		&"cinta":
			return [Colores.tela(Color("7c6c4b"), 9.0), Colores.metal()]
		&"arpillera":
			return [Colores.tela(Color("a08a5e"), 12.0), Colores.metal()]
		&"negro_mate":
			return [Colores.liso(Color("1f2123"), 0.85), Colores.metal()]
		&"arena_lisa":
			return [Colores.liso(Color("a08c63"), 0.8), Colores.liso(Color("85734f"), 0.8)]
		&"verde_monte":
			return [Colores.liso(Color("4c5638"), 0.8), Colores.liso(Color("39412b"), 0.8)]
		&"blanco_nieve":
			return [Colores.liso(Color("dfe3e5"), 0.8), Colores.liso(Color("b4bcc1"), 0.8)]
	return [Colores.polimero(), Colores.metal()]


static func _pintar(nodo: Node3D, acabado: StringName, patron: StringName) -> void:
	if acabado in [&"", &"fabrica"]:
		return
	var par := pintura(acabado, patron)
	for pieza in nodo.get_children():
		var malla := pieza as MeshInstance3D
		if malla == null or not malla.material_override is StandardMaterial3D or (malla.material_override as StandardMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		malla.material_override = par[1] if malla.material_override == Colores.metal() else par[0]


## Los cargadores largos y los tambores se ven más grandes.
static func _cargador_grande(nodo: Node3D, id: StringName, puesto: StringName) -> void:
	if puesto == &"":
		return
	var m := Molde.new()
	var negro := Colores.metal()
	var antes := nodo.get_child_count()
	if String(puesto).begins_with("tambor"):
		for lado: float in [-1.0, 1.0]:
			m.poner(Molde.tubo([[-0.034, 0.048, 0.048], [-0.028, 0.054, 0.054], [0.028, 0.054, 0.054], [0.034, 0.048, 0.048]], 2.0, 18), negro, Transform3D(Basis(), Vector3(lado * 0.046, 0.115, -0.115)))
	elif ARMAS[id].ranura == &"pistola":
		m.poner(Molde.bloque(Vector3(0.022, 0.040, 0.085), 6.0), negro, Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 0.076, -0.130)))
	else:
		m.poner(Molde.bloque(Vector3(0.026, 0.062, 0.115), 5.0), negro, Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 0.075, -0.235)))
	m.en(nodo)
	for k in range(antes, nodo.get_child_count()):
		(nodo.get_child(k) as Node3D).position += ArmasNuevas.CORRE.get(id, Vector3.ZERO)


## La cajita del láser, a un costado del guardamanos.
static func _laser_puesto(m: Molde, en: Vector3) -> void:
	m.poner(Molde.bloque(Vector3(0.024, 0.074, 0.026), 6.0), Colores.liso(Color("7a6a4a"), 0.6), Transform3D(Basis(), en))
	m.poner(Molde.tubo([[0.0, 0.0075, 0.0075], [0.010, 0.0075, 0.0075]], 2.0, 12), Colores.metal(), Transform3D(Basis(), en + Vector3(0.002, -0.046, 0.003)))
	m.poner(Molde.bola(0.0055, 0.003, 0.0055), Colores.liso(Color("a02018"), 0.15, 0.3), Transform3D(Basis(), en + Vector3(0.002, -0.046, 0.003)))
	m.poner(Molde.bloque(Vector3(0.010, 0.020, 0.030), 5.0), Colores.metal(), Transform3D(Basis(), en - Vector3(0.014, 0, 0)))


static func _modelo(id: StringName, de_cerca: bool) -> Node3D:
	if ArmasNuevas.tiene(id):
		return ArmasNuevas.modelo(id, de_cerca)
	match id:
		&"carabina":
			return _fusil(Color("3a3c33"), Color("3a3c33"), -0.44, true, de_cerca)
		&"fusil_viejo":
			return _fusil(Color("7a4a26"), Color("7a4a26"), -0.44, false, de_cerca)
		&"fusil_762":
			return _fusil(Color("6b4a2e"), Color("6b4a2e"), -0.54, false, de_cerca)
		&"subfusil":
			return _subfusil(de_cerca)
		&"escopeta", &"escopeta_auto":
			return _escopeta(id == &"escopeta_auto", de_cerca)
	return _pistola(id, de_cerca)


static func _fusil(guarda: Color, culata: Color, boca: float, moderno: bool, de_cerca := false) -> Node3D:
	var nodo := Node3D.new()
	var m := Molde.new()
	var negro := Colores.metal()
	var g := Colores.liso(guarda, 0.75)
	var c := Colores.liso(culata, 0.75)
	m.poner(Molde.tubo([[0.05, 0.020, 0.034], [0.34, 0.021, 0.036]], 4.5), negro)
	m.poner(Molde.tubo([[-0.20, 0.021, 0.027], [0.05, 0.023, 0.032]], 4.0), g)
	m.poner(Molde.tubo([[boca, 0.010, 0.010], [-0.19, 0.012, 0.012]]), negro)
	m.poner(Molde.tubo([[boca - 0.045, 0.014, 0.014], [boca, 0.014, 0.014]]), negro)
	if moderno:
		m.poner(Molde.tubo([[0.34, 0.012, 0.014, 0, 0.006], [0.46, 0.012, 0.014, 0, 0.006]]), negro)
		m.poner(Molde.tubo([[0.44, 0.018, 0.036, 0, -0.006], [0.60, 0.019, 0.058, 0, -0.022]], 4.5), c)
		# Visor de punto rojo
		if de_cerca:
			_ventana(m, negro, 0.068, 0.10, 0.17, 0.0215)
		else:
			m.poner(Molde.tubo([[0.10, 0.021, 0.021, 0, 0.066], [0.18, 0.021, 0.021, 0, 0.066]], 2.0, 14), negro)
		m.poner(Molde.bloque(Vector3(0.022, 0.050, 0.014 if de_cerca else 0.030), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.14, 0.040 if de_cerca else 0.044)))
	else:
		m.poner(Molde.tubo([[0.34, 0.017, 0.030, 0, -0.004], [0.62, 0.021, 0.060, 0, -0.026]], 4.5), c)
		if de_cerca:
			_alza(m, negro, 0.060, 0.16)
		else:
			m.poner(Molde.bloque(Vector3(0.018, 0.030, 0.028), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.30, 0.044)))
	# Cargador curvo
	for k in 4:
		m.poner(Molde.bloque(Vector3(0.026, 0.066, 0.050), 5.0), negro, Transform3D(Basis(Vector3.RIGHT, 0.14 + 0.13 * k), Vector3(0, 0.125 - 0.004 * k * k, -0.055 - 0.042 * k)))
	m.poner(Molde.bloque(Vector3(0.030, 0.045, 0.090), 5.0), c, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 0.30, -0.072)))
	if de_cerca and not moderno:
		_guion(m, negro, 0.060, boca + 0.05)
	elif not de_cerca:
		m.poner(Molde.bloque(Vector3(0.010, 0.012, 0.045), 5.0), negro, Transform3D(Basis(), Vector3(0, boca + 0.05, 0.030)))
	m.en(nodo)
	return nodo


## Aro abierto de un visor: se ve a través. Dentro, un vidrio apenas azulado.
static func _ventana(m: Molde, negro: Material, alto: float, desde: float, hasta: float, r: float) -> void:
	for k in 16:
		var a := TAU * k / 16.0
		var p := Vector3(cos(a) * r, 0, sin(a) * r + alto)
		m.poner(Molde.bloque(Vector3(0.0045, hasta - desde, r * 0.42), 4.0), negro, Transform3D(Basis(Vector3.UP, -a), p + Vector3(0, (desde + hasta) * 0.5, 0)))
	m.poner(Molde.tubo([[0.0, 0.008, 0.008], [0.014, 0.008, 0.008]]), negro, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-r - 0.002, (desde + hasta) * 0.5, alto)))


## Alza con muesca: la línea de mira pasa por `alto`.
static func _alza(m: Molde, negro: Material, alto: float, y: float) -> void:
	m.poner(Molde.bloque(Vector3(0.026, 0.012, alto - 0.036), 5.0), negro, Transform3D(Basis(), Vector3(0, y, (alto + 0.028) * 0.5 - 0.004)))
	for x: float in [-0.0085, 0.0085]:
		m.poner(Molde.bloque(Vector3(0.0085, 0.008, 0.012), 5.0), negro, Transform3D(Basis(), Vector3(x, y, alto - 0.004)))


## Punto de mira adelante, con dos orejas que lo protegen.
static func _guion(m: Molde, negro: Material, alto: float, y: float) -> void:
	m.poner(Molde.bloque(Vector3(0.012, 0.016, alto - 0.022), 5.0), negro, Transform3D(Basis(), Vector3(0, y, (alto - 0.016) * 0.5 + 0.004)))
	m.poner(Molde.bloque(Vector3(0.0036, 0.004, 0.018), 4.0), negro, Transform3D(Basis(), Vector3(0, y, alto - 0.009)))
	for x: float in [-1.0, 1.0]:
		m.poner(Molde.bloque(Vector3(0.0035, 0.012, 0.026), 4.0), negro, Transform3D(Basis(Vector3.UP, x * 0.28), Vector3(x * 0.0125, y, alto - 0.006)))


static func _subfusil(de_cerca := false) -> Node3D:
	var nodo := Node3D.new()
	var m := Molde.new()
	var negro := Colores.metal()
	var p := Colores.polimero()
	m.poner(Molde.tubo([[-0.10, 0.021, 0.030], [0.24, 0.022, 0.034]], 4.5), p)
	m.poner(Molde.tubo([[-0.24, 0.011, 0.011], [-0.10, 0.012, 0.012]]), negro)
	m.poner(Molde.bloque(Vector3(0.022, 0.034, 0.200), 5.0), negro, Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, 0.06, -0.120)))
	m.poner(Molde.bloque(Vector3(0.030, 0.045, 0.090), 5.0), p, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 0.20, -0.070)))
	for x: float in [-0.014, 0.014]:
		m.poner(Molde.bloque(Vector3(0.007, 0.200, 0.010), 5.0), negro, Transform3D(Basis(), Vector3(x, 0.33, 0.004)))
	m.poner(Molde.bloque(Vector3(0.036, 0.018, 0.100), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.43, -0.020)))
	if de_cerca:
		_alza(m, negro, 0.058, 0.17)
		_guion(m, negro, 0.058, -0.15)
	else:
		m.poner(Molde.bloque(Vector3(0.012, 0.020, 0.030), 5.0), negro, Transform3D(Basis(), Vector3(0, 0.20, 0.044)))
		m.poner(Molde.bloque(Vector3(0.010, 0.012, 0.030), 5.0), negro, Transform3D(Basis(), Vector3(0, -0.16, 0.022)))
	m.en(nodo)
	return nodo


static func _escopeta(automatica: bool, de_cerca := false) -> Node3D:
	var nodo := Node3D.new()
	var m := Molde.new()
	var negro := Colores.metal()
	var c := Colores.liso(Color("2b2d2f") if automatica else Color("5e3f27"), 0.7)
	m.poner(Molde.tubo([[0.06, 0.020, 0.036], [0.32, 0.021, 0.036]], 4.5), negro)
	m.poner(Molde.tubo([[-0.58, 0.0125, 0.0125, 0, 0.016], [0.06, 0.0135, 0.0135, 0, 0.016]]), negro)
	m.poner(Molde.tubo([[-0.46 if automatica else -0.40, 0.012, 0.012, 0, -0.014], [0.06, 0.012, 0.012, 0, -0.014]]), negro)
	m.poner(Molde.tubo([[-0.26, 0.019, 0.022, 0, -0.012], [-0.06, 0.021, 0.024, 0, -0.012]], 3.0), c)
	if not automatica:
		for k in 5:
			m.poner(Molde.tubo([[-0.235 + k * 0.038, 0.022, 0.025, 0, -0.012], [-0.222 + k * 0.038, 0.022, 0.025, 0, -0.012]], 3.0), c)
	m.poner(Molde.tubo([[0.32, 0.017, 0.028, 0, -0.008], [0.42, 0.018, 0.032, 0, -0.024], [0.66, 0.021, 0.060, 0, -0.040]], 4.0), c)
	if automatica:
		m.poner(Molde.bloque(Vector3(0.030, 0.045, 0.090), 5.0), c, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 0.33, -0.066)))
	m.poner(Molde.bloque(Vector3(0.026, 0.020, 0.075), 5.0), Colores.tela(Color("26282a")), Transform3D(Basis(), Vector3(0, 0.670, -0.040)))
	if de_cerca:
		_alza(m, negro, 0.047, 0.10)
		m.poner(Molde.bloque(Vector3(0.006, 0.020, 0.012), 4.0), negro, Transform3D(Basis(), Vector3(0, -0.565, 0.035)))
		m.poner(Molde.bola(0.0035, 0.0035, 0.0040), Colores.laton(), Transform3D(Basis(), Vector3(0, -0.565, 0.043)))
	else:
		m.poner(Molde.bola(0.004, 0.004, 0.005), Colores.laton(), Transform3D(Basis(), Vector3(0, -0.570, 0.032)))
	m.en(nodo)
	return nodo


static func _pistola(id: StringName, de_cerca := false) -> Node3D:
	var nodo := Node3D.new()
	var m := Molde.new()
	var grande := 1.12 if id == &"pistola_45" else 1.0
	var negro: Material = Colores.liso(Color("8f9396"), 0.35, 0.6) if id == &"pistola_45" else Colores.metal()
	var p: Material = Colores.liso(Color("5b3f2a"), 0.7) if id == &"pistola_45" else Colores.polimero()
	var g := Transform3D(Basis().scaled(Vector3.ONE * grande), Vector3.ZERO)
	m.poner(Molde.bloque(Vector3(0.027, 0.185, 0.032), 6.0), negro, g * Transform3D(Basis(), Vector3(0, -0.010, 0.022)))
	m.poner(Molde.bloque(Vector3(0.025, 0.150, 0.020), 6.0), negro if id == &"pistola_45" else p, g * Transform3D(Basis(), Vector3(0, -0.002, 0.000)))
	m.poner(Molde.bloque(Vector3(0.027, 0.046, 0.110), 6.0), p, g * Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 0.060, -0.052)))
	m.poner(Molde.tubo([[-0.112, 0.007, 0.007, 0, 0.022], [-0.095, 0.007, 0.007, 0, 0.022]]), negro, g)
	if id == &"pistola_sil":
		m.poner(Molde.tubo([[-0.270, 0.012, 0.012, 0, 0.022], [-0.264, 0.016, 0.016, 0, 0.022], [-0.106, 0.016, 0.016, 0, 0.022], [-0.100, 0.012, 0.012, 0, 0.022]], 2.0, 14), negro)
	for t: Array in [[Vector3(0, -0.030, -0.010), Vector3(0, -0.022, -0.034)], [Vector3(0, -0.022, -0.034), Vector3(0, 0.040, -0.036)]]:
		var aro := Molde.barra(g * (t[0] as Vector3), g * (t[1] as Vector3), 0.003, 0.003, 6)
		m.poner(aro[0], p, aro[1])
	if de_cerca:
		m.poner(Molde.bloque(Vector3(0.0036, 0.006, 0.014), 4.0), negro, g * Transform3D(Basis(), Vector3(0, -0.090, 0.041)))
		m.poner(Molde.bola(0.0014, 0.0014, 0.0014), Colores.liso(Color("f0ead8"), 0.5), g * Transform3D(Basis(), Vector3(0, -0.086, 0.0455)))
		for x: float in [-0.0062, 0.0062]:
			m.poner(Molde.bloque(Vector3(0.0075, 0.008, 0.014), 4.0), negro, g * Transform3D(Basis(), Vector3(x, 0.074, 0.041)))
			m.poner(Molde.bola(0.0013, 0.0013, 0.0013), Colores.liso(Color("f0ead8"), 0.5), g * Transform3D(Basis(), Vector3(x, 0.078, 0.0445)))
	else:
		m.poner(Molde.bloque(Vector3(0.005, 0.006, 0.008), 4.0), negro, g * Transform3D(Basis(), Vector3(0, -0.090, 0.041)))
		m.poner(Molde.bloque(Vector3(0.016, 0.008, 0.008), 4.0), negro, g * Transform3D(Basis(), Vector3(0, 0.074, 0.041)))
	m.en(nodo)
	return nodo


## Las fotos de la tienda que no son armas de fuego. Devuelve falso si esa cosa no es de aquí.
static func maqueta(id: StringName, m: Molde) -> Variant:
	var negro := Colores.metal()
	var blanco := Colores.liso(Color("e6e4dc"), 0.6)
	var rojo := Colores.liso(Color("b5372a"), 0.55)
	if id in [&"cinta_556", &"cinta_762"]:
		var tela := Colores.tela(Color("56573c"), 1.4) if id == &"cinta_556" else Colores.liso(Color("3f4630"), 0.6)
		m.poner(Molde.bloque(Vector3(1.30, 1.25, 0.72), 9.0), tela, Transform3D(Basis(), Vector3(0, -0.36, 0)))
		m.poner(Molde.bloque(Vector3(1.36, 0.14, 0.78), 7.0), negro, Transform3D(Basis(), Vector3(0, 0.26, 0)))
		m.poner(Molde.bloque(Vector3(0.30, 0.42, 0.08), 6.0), negro, Transform3D(Basis(), Vector3(0.30, 0.06, 0.38)))
		for k in 7:
			var sube := Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(), Vector3(-0.44 + k * 0.135, 0.42 + 0.62 * sin(PI * (k + 0.6) / 8.6), -0.34))
			m.poner(Molde.tubo([[0, 0.055, 0.055], [0.46, 0.055, 0.055], [0.50, 0.036, 0.036]], 2.0, 12), Colores.laton(), sube)
			m.poner(Molde.tubo([[0.50, 0.032, 0.032], [0.60, 0.022, 0.022], [0.68, 0.004, 0.004]], 2.0, 12), Colores.liso(BALAS[CARGADORES[id].tipos[0]].punta, 0.35, 0.4), sube)
		return Vector3(20, -30, 0)
	if CARGADORES.has(id) and id != &"cargador":
		var chico: bool = CARGADORES[id].h == 1
		var normal: StringName = CARGADORES[id].get("de", id)
		var tambor := String(id).begins_with("tambor")
		var largo := (1.0 if chico else 1.75) * (1.35 if normal != id and not tambor else 1.0)
		var ancho: float = 0.44 if chico else {&"cargador_308": 0.82, &"cargador_300": 0.86, &"cargador_50": 1.05, &"cargador_subfusil": 0.40, &"cargador": 0.90}.get(normal, 0.62)
		if normal != id:
			ancho *= 0.86
		var curvo := normal in [&"cargador_carabina", &"cargador_762", &"cargador_39"]
		var tono := Colores.liso({&"cargador_762": Color("5a4a36"), &"cargador_39": Color("6b4426"), &"cargador_300": Color("4a4e52"), &"cargador_45": Color("7d8184"), &"cargador_sub45": Color("3a3d40"), &"cargador": Color("3c4034")}.get(normal, Color("2f3236")), 0.5, 0.3)
		for k in 8:
			var corre := pow(k / 7.0, 2.0) * 0.40 if curvo else 0.0
			m.poner(Molde.bloque(Vector3(ancho, largo / 6.6, 0.34), 7.0), tono, Transform3D(Basis(Vector3.BACK, (k / 7.0) * 0.32 if curvo else 0.0), Vector3(corre - (0.12 if curvo else 0.0), largo * (0.5 - (k + 0.5) / 8.0), 0)))
		if not curvo:
			for c: float in [-0.25, 0.25]:
				m.poner(Molde.bloque(Vector3(0.05, largo * 0.8, 0.04), 5.0), Colores.liso(Color("1c1e20"), 0.6), Transform3D(Basis(), Vector3(c * ancho * 1.4, -0.04, 0.17)))
		m.poner(Molde.bloque(Vector3(ancho + 0.10, 0.10, 0.42), 7.0), negro, Transform3D(Basis(Vector3.BACK, 0.34 if curvo else 0.0), Vector3(0.30 if curvo else 0.0, -largo * 0.52, 0)))
		if tambor:
			for lado: float in [-1.0, 1.0]:
				m.poner(Molde.tubo([[-0.24, 0.50, 0.50], [-0.20, 0.56, 0.56], [0.20, 0.56, 0.56], [0.24, 0.50, 0.50]], 2.0, 26), tono, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(lado * 0.52, -largo * 0.34, 0)))
				m.poner(Molde.tubo([[0.24, 0.12, 0.12], [0.30, 0.12, 0.12]], 2.0, 16), negro, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(lado * 0.52, -largo * 0.34, 0)))
		var arriba := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(ancho * 0.48 - (0.12 if curvo else 0.0), largo * 0.55, 0))
		m.poner(Molde.tubo([[0, 0.085, 0.085], [ancho * 0.62, 0.085, 0.085]], 2.0, 14), Colores.laton(), arriba)
		m.poner(Molde.tubo([[ancho * 0.62, 0.070, 0.070], [ancho * 0.86, 0.045, 0.045], [ancho * 0.97, 0.008, 0.008]], 2.0, 14), Colores.liso(BALAS[CARGADORES[id].tipos[0]].punta, 0.35, 0.4), arriba)
		return Vector3(12, -26, 0)
	match id:
		&"mira_525", &"mira_636", &"mira_110":
			var gris: Material = Colores.liso(Color("6d5a44"), 0.55, 0.3) if id == &"mira_636" else negro
			var corta := 0.80 if id == &"mira_110" else 1.0
			var acostada := Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled(Vector3(corta, 1, 1)), Vector3.ZERO)
			var ancha := 0.17 if id == &"mira_110" else 0.30
			m.poner(Molde.tubo([[-1.05, 0.23, 0.23], [-1.02, 0.25, 0.25], [-0.66, 0.24, 0.24], [-0.52, 0.16, 0.16], [0.42, 0.16, 0.16], [0.66, ancha, ancha], [1.05, ancha, ancha]], 2.0, 26), gris, acostada)
			m.poner(Molde.tubo([[1.051, ancha * 0.86, ancha * 0.86], [1.06, ancha * 0.85, ancha * 0.85]], 2.0, 26), Colores.liso(Color("5a7f96"), 0.1, 0.4), acostada)
			for lugar: Array in [[Vector3(0.08, 0.10, 0), Basis(), 0.30 if id == &"mira_636" else 0.24], [Vector3(0.08, 0, 0.10), Basis(Vector3.RIGHT, PI * 0.5), 0.22]]:
				m.poner(Molde.tubo([[0.0, 0.15, 0.15], [0.08, 0.15, 0.15], [0.09, 0.13, 0.13], [lugar[2], 0.13, 0.13]], 2.0, 20), gris, Transform3D(lugar[1], lugar[0]))
			return Vector3(14, -24, 0)
		&"montura_34":
			m.poner(Molde.bloque(Vector3(1.30, 0.16, 0.42), 6.0), negro, Transform3D(Basis(), Vector3(0, -0.42, 0)))
			for x: float in [-0.42, 0.42]:
				for k in 24:
					var a := TAU * k / 24.0
					m.poner(Molde.bloque(Vector3(0.24, 0.10, 0.13), 5.0), negro, Transform3D(Basis(Vector3.RIGHT, -a), Vector3(x, cos(a) * 0.36, -sin(a) * 0.36)))
				for z: float in [-0.44, 0.44]:
					m.poner(Molde.bloque(Vector3(0.28, 0.16, 0.12), 5.0), negro, Transform3D(Basis(), Vector3(x, 0, z)))
			return Vector3(18, -38, 0)
		&"bipode":
			m.poner(Molde.bloque(Vector3(0.44, 0.20, 0.30), 6.0), negro, Transform3D(Basis(), Vector3(0, 0.42, 0)))
			for lado: float in [-1.0, 1.0]:
				var pata := Molde.barra(Vector3(lado * 0.16, 0.36, 0), Vector3(lado * 0.86, -0.42, 0), 0.070, 0.055, 12)
				m.poner(pata[0], negro, pata[1])
				m.poner(Molde.bola(0.11, 0.10, 0.11), Colores.liso(Color("1a1b1c"), 0.9), Transform3D(Basis(), Vector3(lado * 0.88, -0.45, 0)))
			return Vector3(10, -24, 0)
		&"supresor":
			var tendido := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
			m.poner(Molde.tubo([[-1.0, 0.20, 0.20], [-0.97, 0.23, 0.23], [0.80, 0.23, 0.23], [0.83, 0.19, 0.19], [1.0, 0.19, 0.19]], 2.0, 26), Colores.liso(Color("6e6352"), 0.55, 0.3), tendido)
			for k in 3:
				m.poner(Molde.tubo([[0.50 + k * 0.10, 0.236, 0.236], [0.54 + k * 0.10, 0.236, 0.236]], 2.0, 26), negro, tendido)
			m.poner(Molde.tubo([[-1.004, 0.075, 0.075], [-1.001, 0.075, 0.075]], 2.0, 16), Colores.liso(Color("0c0c0c"), 0.9), tendido)
			return Vector3(12, -30, 0)
	for t: StringName in BALAS:
		if BALAS[t].caja != id:
			continue
		var b: Dictionary = BALAS[t]
		var chica := t in [&"nueve", &"cuarenta"]
		var cartucho := t in [&"perdigon", &"posta"]
		var w := 1.15 if chica else 1.7
		m.poner(Molde.bloque(Vector3(w, 0.72, 0.85), 14.0), Colores.liso(b.color, 0.75))
		m.poner(Molde.bloque(Vector3(w + 0.02, 0.26, 0.87), 14.0), Colores.liso(Color("c8b66a"), 0.75), Transform3D(Basis(), Vector3(0, -0.05, 0)))
		m.poner(Molde.bloque(Vector3(w * 0.42, 0.10, 0.88), 14.0), Colores.liso((b.color as Color).darkened(0.4), 0.8), Transform3D(Basis(), Vector3(-w * 0.18, -0.05, 0)))
		var r := 0.13 if cartucho else (0.12 if t == &"c50" else (0.085 if chica else 0.09))
		var l := 0.62 if cartucho else (0.30 if chica else (0.70 if t == &"c50" else 0.52))
		for i in 3:
			var q := Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, 0.12 * i), Vector3(w * 0.5 + 0.10 + l * 1.15, -0.28, 0.35 - i * 0.27))
			if cartucho:
				m.poner(Molde.tubo([[0, r * 1.05, r * 1.05], [0.16, r * 1.05, r * 1.05]], 2.0, 14), Colores.laton(), q)
				m.poner(Molde.tubo([[0.16, r, r], [l, r, r], [l + 0.03, r * 0.7, r * 0.7]], 2.0, 14), Colores.liso(b.punta, 0.5), q)
			else:
				m.poner(Molde.tubo([[0, r, r], [l, r, r], [l + 0.05, r * 0.68, r * 0.68]], 2.0, 12), Colores.laton(), q)
				m.poner(Molde.tubo([[l + 0.05, r * 0.62, r * 0.62], [l + 0.05 + r * 1.6, r * 0.42, r * 0.42], [l + 0.05 + r * 2.9, 0.005, 0.005]], 2.0, 12), Colores.liso(b.punta, 0.35, 0.4), q)
		return Vector3(26, -30, 0)
	match id:
		&"placa_ceramica", &"placa_ligera", &"placa_acero", &"placa_compuesta", &"placa_chica":
			var ancho := 0.58 if id == &"placa_chica" else 1.0
			var tela: Color = EQUIPO[id].tono
			var cara: Material = Colores.liso(tela, 0.38, 0.65) if id == &"placa_acero" else Colores.tela(tela, 1.4)
			var gordo := 0.10 if id == &"placa_acero" else (0.22 if id == &"placa_ligera" else 0.17)
			m.poner(Molde.tubo([[-1.15, 0.86 * ancho, gordo * 0.8], [-1.05, 0.95 * ancho, gordo], [0.45, 0.95 * ancho, gordo], [1.05, 0.58 * ancho, gordo], [1.15, 0.50 * ancho, gordo * 0.7]], 5.0, 26), cara)
			if id == &"placa_acero":
				for p: Vector2 in [Vector2(-0.6, 0.35), Vector2(0.6, 0.35), Vector2(-0.6, -0.85), Vector2(0.6, -0.85)]:
					m.poner(Molde.bola(0.06, 0.06, 0.05), negro, Transform3D(Basis(), Vector3(p.x, p.y, gordo)))
			else:
				m.poner(Molde.bloque(Vector3(0.80 * ancho, 0.46, 0.02), 7.0), blanco, Transform3D(Basis(), Vector3(0, 0.05, gordo + 0.005)))
				for k in 3:
					m.poner(Molde.bloque(Vector3((0.56 - 0.1 * k) * ancho, 0.05, 0.02), 4.0), Colores.liso(Color("2a2d30"), 0.8), Transform3D(Basis(), Vector3(-0.05 * ancho, 0.16 - k * 0.11, gordo + 0.018)))
			if id == &"placa_compuesta":
				for k in 3:
					m.poner(Molde.tubo([[-0.95 + k * 0.12, 0.955 * ancho, gordo + 0.006], [-0.90 + k * 0.12, 0.955 * ancho, gordo + 0.006]], 5.0, 26), Colores.liso(Color("c98d2e"), 0.6))
			return Vector3(8, -24, 0)
		&"telemetro_100", &"telemetro_500":
			var claro := id == &"telemetro_100"
			m.poner(Molde.bloque(Vector3(0.62, 1.05, 1.5), 8.0), Colores.liso(Color("c9a12f") if claro else Color("3d4a3a"), 0.6))
			m.poner(Molde.bloque(Vector3(0.66, 0.30, 1.1), 8.0), negro, Transform3D(Basis(), Vector3(0, -0.30, 0.0)))
			for y: float in [0.22, -0.22]:
				m.poner(Molde.tubo([[0.0, 0.20 if y > 0 else 0.13, 0.20 if y > 0 else 0.13], [0.12, 0.18 if y > 0 else 0.12, 0.18 if y > 0 else 0.12]], 2.0, 18), Colores.liso(Color("27405a"), 0.15, 0.3), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, 0.70)))
			m.poner(Molde.bloque(Vector3(0.20, 0.06, 0.34), 5.0), rojo, Transform3D(Basis(), Vector3(0, 0.55, -0.1)))
			return Vector3(16, -36, 0)
		&"telemetro_2000", &"telemetro_3000":
			var militar := id == &"telemetro_3000"
			var piel := Colores.polimero() if militar else Colores.liso(Color("3a3f44"), 0.6)
			m.poner(Molde.bloque(Vector3(1.9, 0.62, 1.2), 9.0), piel)
			m.poner(Molde.bloque(Vector3(1.2, 0.18, 0.8), 7.0), negro, Transform3D(Basis(), Vector3(0, 0.36, 0)))
			for x: float in [-0.56, 0.56]:
				m.poner(Molde.tubo([[0.0, 0.32, 0.32], [0.34, 0.36, 0.36], [0.40, 0.34, 0.34]], 2.0, 22), negro, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0, 0.55)))
				m.poner(Molde.tubo([[0.40, 0.29, 0.29], [0.41, 0.28, 0.28]], 2.0, 22), Colores.liso(Color("6a2f2a") if militar else Color("27405a"), 0.12, 0.4), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0, 0.55)))
			m.poner(Molde.tubo([[0.0, 0.13, 0.13], [0.30, 0.13, 0.13]], 2.0, 16), Colores.liso(Color("6a2f2a"), 0.12, 0.4), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.10, 0.45)))
			if militar:
				for x: float in [-1.0, 1.0]:
					m.poner(Molde.bloque(Vector3(0.10, 0.70, 0.9), 5.0), Colores.tela(Color("4e4d39"), 1.4), Transform3D(Basis(), Vector3(x, 0, -0.05)))
				m.poner(Molde.bloque(Vector3(0.8, 0.5, 0.7), 6.0), negro, Transform3D(Basis(), Vector3(0, -0.52, -0.1)))
			return Vector3(16, -26, 0)
		&"gafas_verdes", &"gafas_blancas":
			var cuerpo := Colores.polimero() if id == &"gafas_verdes" else Colores.liso(Color("77694c"), 0.65)
			for x: float in [-0.46, 0.46]:
				m.poner(Molde.tubo([[-0.75, 0.27, 0.27], [-0.68, 0.33, 0.33], [-0.30, 0.33, 0.33], [-0.24, 0.27, 0.27], [0.42, 0.27, 0.27], [0.48, 0.34, 0.34], [0.78, 0.35, 0.35], [0.84, 0.32, 0.32]], 2.0, 22), cuerpo, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0, 0)))
				m.poner(Molde.tubo([[0.84, 0.26, 0.26], [0.85, 0.25, 0.25]], 2.0, 22), Colores.liso(Color("2f6b45") if id == &"gafas_verdes" else Color("8fa9b8"), 0.12, 0.4), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0, 0)))
			m.poner(Molde.bloque(Vector3(0.55, 0.26, 0.60), 6.0), negro, Transform3D(Basis(), Vector3(0, 0.22, -0.10)))
			m.poner(Molde.bloque(Vector3(0.26, 0.50, 0.18), 5.0), negro, Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 0.55, -0.28)))
			return Vector3(20, -34, 0)
		&"visor_mano", &"visor_mano_blanco":
			var cuerpo := Colores.polimero() if id == &"visor_mano" else Colores.liso(Color("77694c"), 0.65)
			m.poner(Molde.tubo([[-0.80, 0.20, 0.20], [-0.72, 0.27, 0.27], [-0.42, 0.27, 0.27], [-0.34, 0.24, 0.24], [0.36, 0.26, 0.26], [0.42, 0.34, 0.34], [0.72, 0.35, 0.35], [0.80, 0.31, 0.31]], 2.0, 24), cuerpo, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
			m.poner(Molde.tubo([[0.80, 0.26, 0.26], [0.81, 0.25, 0.25]], 2.0, 24), Colores.liso(Color("2f6b45") if id == &"visor_mano" else Color("8fa9b8"), 0.12, 0.4), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
			m.poner(Molde.bloque(Vector3(0.24, 0.20, 0.44), 6.0), negro, Transform3D(Basis(), Vector3(0, 0.27, -0.05)))
			m.poner(Molde.tubo([[0.0, 0.07, 0.07], [0.07, 0.07, 0.07]], 2.0, 14), Colores.liso(Color("8a2f22"), 0.5), Transform3D(Basis(), Vector3(0, 0.36, 0.05)))
			# La correa de la mano
			for k in 7:
				var a := lerpf(-1.1, 1.1, k / 6.0)
				m.poner(Molde.bloque(Vector3(0.05, 0.22, 0.20), 4.0), Colores.tela(Color("3a392c"), 1.4), Transform3D(Basis(Vector3.BACK, a), Vector3(-sin(a) * 0.36 , -cos(a) * 0.36 + 0.02, -0.02)))
			return Vector3(20, -38, 0)
		&"clip_verde", &"clip_blanco", &"clip_termico":
			var cuerpo := Colores.polimero() if id != &"clip_blanco" else Colores.liso(Color("77694c"), 0.65)
			if id == &"clip_termico":
				m.poner(Molde.bloque(Vector3(0.72, 0.60, 0.80), 7.0), Colores.liso(Color("2a2c2e"), 0.55), Transform3D(Basis(), Vector3(0, 0.06, -0.10)))
				for k in 4:
					m.poner(Molde.bloque(Vector3(0.76, 0.05, 0.06), 4.0), negro, Transform3D(Basis(), Vector3(0, 0.30, -0.36 + k * 0.16)))
			m.poner(Molde.tubo([[-0.92, 0.36, 0.36], [-0.84, 0.43, 0.43], [-0.55, 0.43, 0.43], [-0.47, 0.37, 0.37], [0.48, 0.37, 0.37], [0.56, 0.46, 0.46], [0.88, 0.47, 0.47], [0.95, 0.42, 0.42]], 2.0, 26), cuerpo, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, 0.0), Vector3.ZERO))
			m.poner(Molde.tubo([[0.95, 0.37, 0.37], [0.96, 0.36, 0.36]], 2.0, 26), Colores.liso({&"clip_verde": Color("2f6b45"), &"clip_termico": Color("a5502c")}.get(id, Color("8fa9b8")), 0.12, 0.4), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
			m.poner(Molde.bloque(Vector3(0.30, 0.16, 0.86), 6.0), negro, Transform3D(Basis(), Vector3(0, -0.46, 0)))
			m.poner(Molde.bloque(Vector3(0.46, 0.12, 0.60), 6.0), negro, Transform3D(Basis(), Vector3(0, -0.56, 0)))
			m.poner(Molde.tubo([[0.0, 0.13, 0.13], [0.16, 0.13, 0.13]], 2.0, 16), negro, Transform3D(Basis(), Vector3(0, 0.35, -0.10)))
			m.poner(Molde.tubo([[0.0, 0.11, 0.11], [0.26, 0.11, 0.11]], 2.0, 16), negro, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.34, 0.05, 0.10)))
			return Vector3(16, -58, 0)
		&"laser_rojo", &"laser_ir":
			m.poner(Molde.bloque(Vector3(0.66, 0.52, 1.15), 7.0), Colores.liso(Color("2b2d2f") if id == &"laser_rojo" else Color("7a6a4a"), 0.6))
			for x: float in ([0.0] if id == &"laser_rojo" else [-0.16, 0.16]):
				m.poner(Molde.tubo([[0.0, 0.13, 0.13], [0.14, 0.13, 0.13]], 2.0, 18), negro, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.05, 0.55)))
				m.poner(Molde.tubo([[0.14, 0.09, 0.09], [0.15, 0.085, 0.085]], 2.0, 18), Colores.liso(Color("a3261c") if id == &"laser_rojo" else Color("4a2f52"), 0.12, 0.4), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.05, 0.55)))
			m.poner(Molde.bloque(Vector3(0.78, 0.18, 0.60), 5.0), negro, Transform3D(Basis(), Vector3(0, -0.32, -0.05)))
			m.poner(Molde.tubo([[0.0, 0.12, 0.12], [0.06, 0.12, 0.12]], 2.0, 14), Colores.liso(Color("8a2f22"), 0.5), Transform3D(Basis(), Vector3(0, 0.26, -0.20)))
			return Vector3(24, -36, 0)
		&"botella", &"botella_vacia", &"botella_sucia":
			for i in 2:
				var x := (i - 0.5) * 1.02
				var turbia := id == &"botella_sucia"
				var plastico := Colores.liso(Color("b9d3dc") if id != &"botella_vacia" else Color("cfd8da"), 0.12, 0.1)
				if id == &"botella_vacia":
					plastico = plastico.duplicate()
					plastico.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					plastico.albedo_color.a = 0.45
				elif turbia:
					plastico = Colores.liso(Color("8d8256"), 0.15, 0.1)
				var perfil := [[-1.70, 0.30, 0.30], [-1.62, 0.42, 0.42]]
				for k in 5:
					perfil.append([-1.40 + k * 0.42, 0.44, 0.44])
					perfil.append([-1.22 + k * 0.42, 0.405, 0.405])
				perfil.append_array([[0.75, 0.44, 0.44], [1.10, 0.30, 0.30], [1.30, 0.15, 0.15]])
				m.poner(Molde.tubo(perfil, 2.0, 24), plastico, Transform3D(Basis(), Vector3(x, 0, 0)))
				if not turbia:
					m.poner(Molde.tubo([[-0.55, 0.455, 0.455], [0.35, 0.455, 0.455]], 2.0, 24), Colores.liso(Color("2b6ea3") if id == &"botella" else Color("8fa6b3"), 0.5), Transform3D(Basis(), Vector3(x, 0, 0)))
				m.poner(Molde.tubo([[1.30, 0.19, 0.19], [1.56, 0.19, 0.19], [1.58, 0.16, 0.16]], 2.0, 18), Colores.liso(Color("e8ecee") if id == &"botella" else Color("5f6a70"), 0.5), Transform3D(Basis(), Vector3(x, 0, 0)))
			return Vector3(8, -14, 0)
		&"snack", &"chocolate", &"galletas", &"carne_seca":
			var fondo: Color = {&"snack": Color("2f6b45"), &"chocolate": Color("4b2a1c"), &"galletas": Color("c9a045"), &"carne_seca": Color("7a2a20")}[id]
			var ancho := 0.52 if id == &"chocolate" else 0.70
			m.poner(Molde.tubo([[-0.98, ancho, 0.02], [-0.86, ancho, 0.03], [-0.68, ancho * 0.94, 0.17], [0.0, ancho * 0.94, 0.12 if id == &"chocolate" else 0.24], [0.68, ancho * 0.94, 0.17], [0.86, ancho, 0.03], [0.98, ancho, 0.02]], 3.0, 22), Colores.liso(fondo, 0.35))
			var franja := Colores.liso(Color("e9dfc6"), 0.5)
			m.poner(Molde.bloque(Vector3(ancho * 1.5, 0.34, 0.05), 6.0), franja, Transform3D(Basis(), Vector3(0, 0.28, 0.12 if id == &"chocolate" else 0.22)))
			for k in 4:
				var bolita := Molde.tubo([[-0.12, 0.03, 0.03], [-0.07, 0.11, 0.10], [0.05, 0.12, 0.11], [0.12, 0.03, 0.03]], 2.0, 14)
				if id == &"galletas":
					bolita = Molde.tubo([[-0.02, 0.20, 0.20], [0.02, 0.20, 0.20]], 2.0, 18)
				elif id != &"snack":
					bolita = Molde.bloque(Vector3(0.24, 0.15, 0.05), 5.0)
				var giro := Basis(Vector3.RIGHT, PI * 0.5) if id == &"galletas" else Basis(Vector3.BACK, k * 0.9 if id != &"chocolate" else 0.0)
				m.poner(bolita, Colores.liso({&"snack": Color("b98548"), &"chocolate": Color("2e1810"), &"galletas": Color("e3c07c"), &"carne_seca": Color("4a1a12")}[id], 0.6), Transform3D(giro, Vector3((k % 2 - 0.5) * 0.40, -0.12 - (k / 2) * 0.30, 0.14 if id == &"chocolate" else 0.24)))
			return Vector3(10, -18, -12)
		&"pan":
			for k in 3:
				m.poner(Molde.tubo([[-0.05, 0.80, 0.80], [-0.02, 0.88, 0.88], [0.03, 0.86, 0.86], [0.07, 0.74, 0.74]], 2.0, 26), Colores.liso([Color("c08a4a"), Color("cf9c5c"), Color("d9ab6c")][k], 0.85), Transform3D(Basis(Vector3.BACK, 0.05 * k), Vector3(0.04 * k, k * 0.14, -0.05 * k)))
			for k in 9:
				var a := TAU * k / 9.0
				m.poner(Molde.bola(0.07, 0.015, 0.07), Colores.liso(Color("8a5526"), 0.9), Transform3D(Basis(), Vector3(cos(a) * 0.48 + 0.08, 0.36, sin(a) * 0.48 - 0.1)))
			return Vector3(38, -20, 0)
		&"granada", &"granada_humo", &"granada_gas", &"granada_conmocion", &"granada_cegadora":
			Granada.modelo(m, 22.0, id)
			return Vector3(12, -30, 0)
		&"notas":
			m.poner(Molde.bloque(Vector3(1.15, 1.5, 0.12), 6.0), Colores.liso(Color("4b3a28"), 0.85))
			m.poner(Molde.bloque(Vector3(1.02, 1.38, 0.05), 6.0), Colores.liso(Color("e4d9bb"), 0.9), Transform3D(Basis(Vector3.BACK, 0.06), Vector3(0.05, 0.02, 0.09)))
			for k in 6:
				m.poner(Molde.bloque(Vector3(0.75 - 0.12 * (k % 3), 0.035, 0.02), 3.0), Colores.liso(Color("3a4a6a"), 0.9), Transform3D(Basis(Vector3.BACK, 0.06), Vector3(0.0, 0.46 - k * 0.17, 0.125)))
			m.poner(Molde.tubo([[-0.6, 0.035, 0.035], [0.5, 0.035, 0.035], [0.62, 0.004, 0.004]], 2.0, 10), rojo, Transform3D(Basis(Vector3.BACK, 0.7), Vector3(0.45, -0.35, 0.18)))
			return Vector3(14, -20, 0)
		&"panel_chico", &"panel_solar", &"panel_grande":
			var ancho := 1.7 if id == &"panel_grande" else (0.85 if id == &"panel_solar" else 0.70)
			var filas := 4
			var columnas := 4 if id == &"panel_grande" else 2
			m.poner(Molde.bloque(Vector3(ancho + 0.14, 1.78, 0.12), 6.0), Colores.polimero())
			for i in columnas:
				for k in filas:
					m.poner(Molde.bloque(Vector3(ancho / columnas - 0.04, 0.38, 0.03), 5.0), Colores.liso(Color("16294a"), 0.18, 0.4), Transform3D(Basis(), Vector3((i - (columnas - 1) * 0.5) * ancho / columnas, 0.62 - k * 0.41, 0.065)))
			for p: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
				m.poner(Molde.bola(0.06, 0.06, 0.05), negro, Transform3D(Basis(), Vector3(p.x * (ancho * 0.5 + 0.02), p.y * 0.84, 0.05)))
			return Vector3(10, -28, 0)
		&"bateria_externa", &"bateria_chica":
			var alta := 1.75 if id == &"bateria_externa" else 0.95
			m.poner(Molde.bloque(Vector3(0.88, alta, 0.34), 9.0), Colores.liso(Color("3c4636"), 0.6))
			m.poner(Molde.bloque(Vector3(0.90, 0.16, 0.36), 7.0), negro, Transform3D(Basis(), Vector3(0, alta * 0.44, 0)))
			for k in 4:
				m.poner(Molde.bola(0.035, 0.035, 0.02), Colores.liso(Color("7fe08a"), 0.3), Transform3D(Basis(), Vector3(-0.21 + k * 0.14, alta * 0.26, 0.175)))
			m.poner(Molde.bloque(Vector3(0.22, 0.05, 0.10), 4.0), Colores.liso(Color("aeb3b7"), 0.3, 0.6), Transform3D(Basis(), Vector3(0, alta * 0.52, 0)))
			return Vector3(14, -26, 0)
		&"malla_mira":
			m.poner(Molde.tubo([[-0.35, 0.70, 0.70], [0.35, 0.70, 0.70], [0.36, 0.60, 0.60], [-0.34, 0.60, 0.60]], 2.0, 30), negro, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
			for k in 7:
				var x := -0.45 + k * 0.15
				var l := sqrt(maxf(0.0, 0.36 - x * x))
				m.poner(Molde.bloque(Vector3(0.03, l * 2.0, 0.03), 3.0), Colores.liso(Color("2c2f2a"), 0.9), Transform3D(Basis(), Vector3(x, 0, 0.05)))
				m.poner(Molde.bloque(Vector3(l * 2.0, 0.03, 0.03), 3.0), Colores.liso(Color("2c2f2a"), 0.9), Transform3D(Basis(), Vector3(0, x, 0.05)))
			return Vector3(8, -24, 0)
		&"shemagh":
			m.poner(Molde.tubo([[-0.55, 0.62, 0.46], [-0.40, 0.80, 0.62], [0.05, 0.74, 0.56], [0.40, 0.58, 0.44], [0.48, 0.40, 0.30]], 2.2, 26), Colores.tela(Color("a3936c"), 1.4))
			for k in 4:
				m.poner(Molde.tubo([[-0.46 + k * 0.22, 0.82 - k * 0.055, 0.64 - k * 0.045], [-0.41 + k * 0.22, 0.82 - k * 0.055, 0.64 - k * 0.045]], 2.2, 26), Colores.tela(Color("5a4f38"), 1.4))
			m.poner(Molde.tubo([[-0.95, 0.03, 0.03], [-0.5, 0.36, 0.10], [-0.2, 0.20, 0.10]], 2.0, 16), Colores.tela(Color("8f7f5b"), 1.4), Transform3D(Basis(Vector3.BACK, 0.25), Vector3(0.15, 0, 0.52)))
			return Vector3(14, -24, 0)
		&"ghillie_arido", &"ghillie_selva", &"ghillie_nieve":
			var tonos: Array = [Color("8a7b52"), Color("6e6242"), Color("a3946a")] if id == &"ghillie_arido" else [Color("e6ebee"), Color("c3ccd2"), Color("f4f7f8")] if id == &"ghillie_nieve" else [Color("4a6030"), Color("35491f"), Color("6a7d3f")]
			m.poner(Molde.tubo([[-0.55, 1.15, 0.40], [-0.2, 1.25, 0.55], [0.3, 1.0, 0.50], [0.55, 0.5, 0.3]], 2.4, 26), Colores.tela(tonos[1], 1.4))
			var azar := RandomNumberGenerator.new()
			azar.seed = 3
			for k in 70:
				var p := Vector3(azar.randf_range(-1.15, 1.15), azar.randf_range(-0.6, 0.5), azar.randf_range(0.1, 0.55))
				var hebra := Molde.barra(p, p + Vector3(azar.randf_range(-0.12, 0.12), -azar.randf_range(0.2, 0.42), 0.08), 0.035, 0.012, 4)
				m.poner(hebra[0], Colores.liso(tonos[k % 3], 0.95), hebra[1])
			return Vector3(12, -18, 0)
		&"mochila_cuadrada":
			var tela := Colores.tela(Color("6a5238"), 1.4)
			var correa := Colores.tela(Color("2b2d2a"), 1.4)
			m.poner(Molde.tubo([[-0.92, 0.92, 0.36], [-0.82, 1.02, 0.44], [0.62, 1.02, 0.44], [0.78, 0.92, 0.36]], 6.0, 28), tela)
			m.poner(Molde.tubo([[0.05, 1.035, 0.455], [0.10, 1.035, 0.455]], 6.0, 28), correa)
			m.poner(Molde.bloque(Vector3(1.35, 0.62, 0.24), 8.0), tela, Transform3D(Basis(), Vector3(0, -0.42, 0.48)))
			for t: Vector3 in [Vector3(0.12, 0.40, 0.04), Vector3(0.40, 0.12, 0.04)]:
				m.poner(Molde.bloque(t, 5.0), blanco, Transform3D(Basis(), Vector3(0, -0.42, 0.615)))
			for x: float in [-0.62, 0.62]:
				m.poner(Molde.bloque(Vector3(0.10, 1.5, 0.05), 5.0), correa, Transform3D(Basis(), Vector3(x, -0.08, 0.455)))
			var asa := Molde.barra(Vector3(-0.25, 0.92, 0), Vector3(0.25, 0.92, 0), 0.05, 0.05)
			m.poner(asa[0], correa, asa[1])
			return Vector3(8, -24, 0)
		&"mochila_patrulla":
			var tela := Colores.tela(Color("4c5548"), 1.4)
			var correa := Colores.tela(Color("2b2d2a"), 1.4)
			m.poner(Molde.tubo([[-1.35, 0.50, 0.32], [-1.22, 0.60, 0.40], [0.90, 0.58, 0.38], [1.18, 0.44, 0.28], [1.30, 0.26, 0.16]], 3.2, 26), tela)
			for y: float in [-0.80, -0.10]:
				m.poner(Molde.bloque(Vector3(0.86, 0.56, 0.22), 8.0), tela, Transform3D(Basis(), Vector3(0, y, 0.44)))
				m.poner(Molde.bloque(Vector3(0.90, 0.10, 0.25), 5.0), correa, Transform3D(Basis(), Vector3(0, y + 0.22, 0.45)))
			for k in 3:
				m.poner(Molde.bloque(Vector3(0.80, 0.05, 0.04), 4.0), correa, Transform3D(Basis(Vector3.BACK, 0.6 if k % 2 == 0 else -0.6), Vector3(0, 0.62, 0.40)))
			return Vector3(8, -24, 0)
		&"mochila_ligera", &"mochila_media", &"mochila_grande", &"mochila_municion", &"mochila_arma", &"mochila_blindada", &"mochila_expedicion":
			var g: float = {&"mochila_ligera": 0.80, &"mochila_grande": 1.18, &"mochila_municion": 0.92, &"mochila_expedicion": 1.32}.get(id, 1.0)
			var tela := Colores.tela({&"mochila_ligera": Color("6d6a55"), &"mochila_media": Color("5a5f43"), &"mochila_grande": Color("4b4a3a"), &"mochila_municion": Color("7b6541"), &"mochila_arma": Color("3c4148"), &"mochila_blindada": Color("2f3336"), &"mochila_expedicion": Color("3f5563")}[id], 1.4)
			match id:
				&"mochila_municion":
					for x: float in [-0.56, -0.28, 0.0, 0.28, 0.56]:
						m.poner(Molde.bloque(Vector3(0.22, 0.42, 0.16), 6.0), Colores.metal(), Transform3D(Basis(), Vector3(x, 0.10, 0.62)))
						m.poner(Molde.bloque(Vector3(0.25, 0.42, 0.22), 6.0), Colores.tela(Color("5d4b2e"), 1.4), Transform3D(Basis(), Vector3(x, -0.12, 0.62)))
				&"mochila_arma":
					# La funda del arma, atravesada a lo alto
					m.poner(Molde.tubo([[-1.55, 0.16, 0.13], [-1.40, 0.22, 0.17], [0.80, 0.20, 0.15], [1.70, 0.11, 0.09], [1.78, 0.07, 0.06]], 3.0, 18), Colores.tela(Color("23262a"), 1.4), Transform3D(Basis(Vector3.BACK, 0.10), Vector3(0.40, 0.0, 0.66)))
				&"mochila_blindada":
					for x: float in [-0.30, 0.30]:
						m.poner(Molde.bloque(Vector3(0.52, 0.66, 0.14), 8.0), Colores.liso(Color("5b5f63"), 0.6), Transform3D(Basis(), Vector3(x, 0.02, 0.66)))
				&"mochila_expedicion":
					m.poner(Molde.tubo([[-0.86, 0.22, 0.22], [0.86, 0.22, 0.22]], 2.0, 18), Colores.tela(Color("b0532b"), 1.4), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 1.52, 0.0)))
					m.poner(Molde.tubo([[-0.86, 0.20, 0.20], [0.86, 0.20, 0.20]], 2.0, 18), Colores.tela(Color("6d6a55"), 1.4), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, -1.52, 0.1)))
			var correa := Colores.tela(Color("2b2d2a"), 1.4)
			m.poner(Molde.tubo([[-1.15 * g, 0.66, 0.36], [-1.0 * g, 0.74, 0.44], [0.55 * g, 0.72, 0.42], [0.95 * g, 0.58, 0.34], [1.08 * g, 0.40, 0.22]], 3.6, 26), tela)
			m.poner(Molde.bloque(Vector3(1.05, 0.85 * g, 0.28), 8.0), tela, Transform3D(Basis(), Vector3(0, -0.45 * g, 0.48)))
			for x: float in [-0.36, 0.36]:
				m.poner(Molde.bloque(Vector3(0.10, 2.1 * g, 0.05), 5.0), correa, Transform3D(Basis(), Vector3(x, -0.02, 0.44)))
			if id != &"mochila_ligera":
				for x: float in [-0.82, 0.82]:
					m.poner(Molde.bloque(Vector3(0.24, 0.9 * g, 0.42), 7.0), tela, Transform3D(Basis(), Vector3(x, -0.45 * g, 0.05)))
			if id == &"mochila_grande":
				m.poner(Molde.tubo([[-0.72, 0.20, 0.20], [0.72, 0.20, 0.20]], 2.0, 18), Colores.tela(Color("6d6a55"), 1.4), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, -1.32, 0.1)))
			return Vector3(8, -24, 0)
		&"lata":
			m.poner(Molde.tubo([[-0.72, 0.70, 0.70], [-0.68, 0.74, 0.74], [-0.60, 0.70, 0.70], [0.60, 0.70, 0.70], [0.68, 0.74, 0.74], [0.72, 0.70, 0.70]], 2.0, 32), Colores.liso(Color("a9adb0"), 0.3, 0.7))
			m.poner(Molde.tubo([[-0.54, 0.712, 0.712], [0.54, 0.712, 0.712]], 2.0, 32), Colores.liso(Color("5d6b3a"), 0.6))
			m.poner(Molde.tubo([[-0.20, 0.718, 0.718], [0.22, 0.718, 0.718]], 2.0, 32), Colores.liso(Color("e2d6b2"), 0.6))
			return Vector3(24, -20, 0)
		&"purificador":
			m.poner(Molde.tubo([[-0.72, 0.22, 0.22], [-0.66, 0.30, 0.30], [0.50, 0.30, 0.30], [0.58, 0.22, 0.22]], 2.0, 24), Colores.liso(Color("2d7fb0"), 0.35))
			m.poner(Molde.tubo([[-0.45, 0.306, 0.306], [0.12, 0.306, 0.306]], 2.0, 24), blanco)
			m.poner(Molde.tubo([[0.58, 0.13, 0.13], [0.86, 0.10, 0.10], [0.92, 0.12, 0.12]], 2.0, 16), blanco)
			m.poner(Molde.tubo([[-0.96, 0.17, 0.17], [-0.72, 0.17, 0.17]], 2.0, 16), negro)
			return Vector3(12, -20, -32)
		&"analgesico":
			m.poner(Molde.tubo([[-0.8, 0.46, 0.46], [-0.74, 0.50, 0.50], [0.42, 0.50, 0.50], [0.56, 0.36, 0.36]], 2.0, 26), Colores.liso(Color("d98a2c"), 0.35))
			m.poner(Molde.tubo([[0.56, 0.42, 0.42], [0.86, 0.42, 0.42], [0.90, 0.38, 0.38]], 2.0, 26), blanco)
			m.poner(Molde.tubo([[-0.52, 0.507, 0.507], [0.22, 0.507, 0.507]], 2.0, 26), blanco)
			m.poner(Molde.tubo([[-0.10, 0.512, 0.512], [0.06, 0.512, 0.512]], 2.0, 26), rojo)
			for k in 3:
				m.poner(Molde.tubo([[-0.12, 0.05, 0.05], [-0.08, 0.10, 0.10], [0.08, 0.10, 0.10], [0.12, 0.05, 0.05]], 2.0, 12), rojo if k == 1 else blanco, Transform3D(Basis(Vector3.BACK, 1.2 + k), Vector3(0.66 + k * 0.13, -0.70, 0.30 - k * 0.22)))
			return Vector3(14, -20, 0)
		&"antibiotico":
			m.poner(Molde.bloque(Vector3(1.30, 1.70, 0.16), 6.0), Colores.liso(Color("aeb6ba"), 0.35, 0.5))
			for i in 2:
				for k in 4:
					m.poner(Molde.tubo([[-0.10, 0.12, 0.08], [-0.05, 0.19, 0.12], [0.05, 0.19, 0.12], [0.10, 0.12, 0.08]], 2.2, 16), Colores.liso(Color("3f7f8f"), 0.4) if i == 0 else blanco, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.32 + i * 0.64, -0.60 + k * 0.40, 0.12)))
			return Vector3(12, -22, 6)
		&"sales":
			m.poner(Molde.tubo([[-0.92, 0.32, 0.32], [-0.84, 0.38, 0.38], [0.30, 0.38, 0.38], [0.58, 0.20, 0.20], [0.68, 0.18, 0.18]], 2.0, 26), Colores.liso(Color("f0c878"), 0.2))
			m.poner(Molde.tubo([[-0.52, 0.388, 0.388], [0.14, 0.388, 0.388]], 2.0, 26), Colores.liso(Color("c8642a"), 0.6))
			m.poner(Molde.tubo([[-0.26, 0.393, 0.393], [-0.10, 0.393, 0.393]], 2.0, 26), blanco)
			m.poner(Molde.tubo([[0.66, 0.22, 0.22], [0.88, 0.20, 0.20]], 2.0, 20), blanco)
			return Vector3(12, -20, 0)
		&"gasa":
			m.poner(Molde.bloque(Vector3(1.50, 1.30, 0.22), 5.0), Colores.liso(Color("4d5a46"), 0.5))
			m.poner(Molde.bloque(Vector3(1.10, 0.50, 0.03), 5.0), blanco, Transform3D(Basis(), Vector3(0, 0.10, 0.12)))
			m.poner(Molde.bloque(Vector3(0.10, 0.36, 0.02), 5.0), rojo, Transform3D(Basis(), Vector3(0, 0.10, 0.145)))
			m.poner(Molde.bloque(Vector3(0.36, 0.10, 0.02), 5.0), rojo, Transform3D(Basis(), Vector3(0, 0.10, 0.145)))
			m.poner(Molde.tubo([[-0.55, 0.16, 0.16], [0.55, 0.16, 0.16]], 2.0, 18), Colores.tela(Color("e9e4d4"), 1.4), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.05, -0.62, 0.22)))
			return Vector3(14, -20, 0)
		&"ferula":
			for x: float in [-0.24, 0.24]:
				m.poner(Molde.bloque(Vector3(0.36, 2.40, 0.10), 5.0), Colores.liso(Color("3a6ea0"), 0.7), Transform3D(Basis(Vector3.UP, x * 1.4), Vector3(x, 0, 0)))
			for y: float in [-0.70, 0.70]:
				m.poner(Molde.bloque(Vector3(1.00, 0.22, 0.24), 5.0), Colores.tela(Color("e9e4d4"), 1.4), Transform3D(Basis(), Vector3(0, y, 0)))
			return Vector3(10, -24, 8)
		&"botiquin_chico":
			m.poner(Molde.bloque(Vector3(1.40, 1.10, 0.46), 7.0), Colores.tela(Color("5a6142"), 1.4))
			m.poner(Molde.bloque(Vector3(1.42, 0.05, 0.48), 7.0), negro, Transform3D(Basis(), Vector3(0, 0.24, 0)))
			for tam: Vector3 in [Vector3(0.44, 0.14, 0.03), Vector3(0.14, 0.44, 0.03)]:
				m.poner(Molde.bloque(tam, 5.0), blanco, Transform3D(Basis(), Vector3(0, -0.12, 0.24)))
			return Vector3(16, -24, 0)
		&"inyector_fuerza", &"inyector_aliento", &"inyector_pulso", &"inyector_coagulante":
			var tono: Color = {&"inyector_fuerza": Color("c8642a"), &"inyector_aliento": Color("2f7fb0"), &"inyector_pulso": Color("4c8a4a"), &"inyector_coagulante": Color("a8322c")}[id]
			var lado := Transform3D(Basis(Vector3.BACK, -0.70), Vector3.ZERO)
			m.poner(Molde.tubo([[-0.62, 0.22, 0.22], [0.66, 0.22, 0.22], [0.72, 0.18, 0.18]], 2.0, 24), blanco, lado)
			m.poner(Molde.tubo([[-0.34, 0.226, 0.226], [0.40, 0.226, 0.226]], 2.0, 24), Colores.liso(tono, 0.45), lado)
			m.poner(Molde.tubo([[0.72, 0.13, 0.13], [0.94, 0.13, 0.13]], 2.0, 18), Colores.liso(tono.darkened(0.3), 0.5), lado)
			m.poner(Molde.tubo([[-1.00, 0.17, 0.17], [-0.60, 0.235, 0.235]], 2.0, 20), Colores.liso(Color("d8d4c6"), 0.5), lado)
			return Vector3(12, -20, 0)
		&"desinfectante":
			m.poner(Molde.tubo([[-0.9, 0.44, 0.32], [-0.82, 0.48, 0.35], [0.30, 0.48, 0.35], [0.52, 0.18, 0.16], [0.66, 0.16, 0.16]], 2.6, 24), Colores.liso(Color("6fa3b8"), 0.3))
			m.poner(Molde.tubo([[-0.60, 0.487, 0.357], [0.10, 0.487, 0.357]], 2.6, 24), blanco)
			m.poner(Molde.tubo([[0.66, 0.20, 0.20], [0.92, 0.18, 0.18]], 2.0, 18), Colores.liso(Color("23486b"), 0.5))
			for tam: Vector3 in [Vector3(0.36, 0.12, 0.02), Vector3(0.12, 0.36, 0.02)]:
				m.poner(Molde.bloque(tam, 5.0), Colores.liso(Color("2f8f4e"), 0.6), Transform3D(Basis(), Vector3(0, -0.25, 0.362)))
			return Vector3(12, -20, 0)
		&"primeros_auxilios":
			m.poner(Molde.bloque(Vector3(1.9, 1.0, 0.7), 9.0), Colores.tela(Color("9c2f27"), 1.4))
			m.poner(Molde.bloque(Vector3(1.92, 0.05, 0.72), 9.0), negro, Transform3D(Basis(), Vector3(0, 0.22, 0)))
			for tam: Vector3 in [Vector3(0.50, 0.16, 0.03), Vector3(0.16, 0.50, 0.03)]:
				m.poner(Molde.bloque(tam, 5.0), blanco, Transform3D(Basis(), Vector3(0, -0.12, 0.36)))
			var asa := Molde.barra(Vector3(-0.25, 0.56, 0), Vector3(0.25, 0.56, 0), 0.05, 0.05)
			m.poner(asa[0], negro, asa[1])
			return Vector3(16, -24, 0)
		&"colchoneta", &"colchon_inflable", &"saco":
			var acostado := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
			var tono := Colores.tela({&"colchoneta": Color("5b7a6e"), &"colchon_inflable": Color("b8742f"), &"saco": Color("3f4a38")}[id], 1.4)
			var medio: float = {&"colchoneta": 1.35, &"colchon_inflable": 0.85, &"saco": 0.80}[id]
			var r: float = {&"colchoneta": 0.46, &"colchon_inflable": 0.36, &"saco": 0.66}[id]
			m.poner(Molde.tubo([[-medio, r * 0.92, r * 0.92], [-medio + 0.05, r, r], [medio - 0.05, r, r], [medio, r * 0.92, r * 0.92]], 2.0, 28), tono, acostado)
			# La espiral del rollo en la punta
			for k in 5:
				var q := r * (0.86 - k * 0.17)
				m.poner(Molde.tubo([[medio, q, q], [medio + 0.012 + 0.002 * k, q, q]], 2.0, 26), Colores.liso(Color("2a2d2b"), 0.9) if k % 2 == 0 else tono, acostado)
				m.poner(Molde.tubo([[-medio - 0.012 - 0.002 * k, q, q], [-medio, q, q]], 2.0, 26), Colores.liso(Color("2a2d2b"), 0.9) if k % 2 == 0 else tono, acostado)
			for x: float in [-medio * 0.55, medio * 0.55]:
				m.poner(Molde.tubo([[x - 0.05, r + 0.015, r + 0.015], [x + 0.05, r + 0.015, r + 0.015]], 2.0, 28), Colores.tela(Color("23251f"), 1.4), acostado)
				m.poner(Molde.bloque(Vector3(0.14, 0.14, 0.06), 5.0), negro, Transform3D(Basis(), Vector3(-x, 0.05, r + 0.03)))
			return Vector3(18, -24, 0)
		&"navaja":
			m.poner(Molde.tubo([[-0.75, 0.10, 0.05], [-0.65, 0.17, 0.09], [0.05, 0.15, 0.09], [0.12, 0.10, 0.06]], 3.0, 18), Colores.liso(Color("6a3a2a"), 0.6), Transform3D(Basis(Vector3.BACK, 0.7), Vector3.ZERO))
			m.poner(Molde.tubo([[0.08, 0.11, 0.02], [0.55, 0.11, 0.02], [0.86, 0.01, 0.006, -0.06]], 1.6, 16), Colores.liso(Color("aeb3b7"), 0.3, 0.6), Transform3D(Basis(Vector3.BACK, 0.7), Vector3.ZERO))
			return Vector3(12, -14, 0)
		&"bayoneta", &"machete":
			var machete := id == &"machete"
			var lado := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.05, 0, 0))
			if machete:
				m.poner(Molde.tubo([[0.0, 0.14, 0.03], [1.5, 0.22, 0.03], [2.15, 0.24, 0.03], [2.45, 0.05, 0.02, 0.12]], 1.6, 18), Colores.liso(Color("6d7175"), 0.4, 0.6), lado)
			else:
				m.poner(Molde.tubo([[0.0, 0.13, 0.035], [1.35, 0.13, 0.035], [1.78, 0.01, 0.01, -0.04]], 1.6, 16), Colores.liso(Color("9da2a6"), 0.3, 0.7), lado)
				m.poner(Molde.tubo([[0.0, 0.12, 0.12], [0.06, 0.12, 0.12]], 2.0, 16), negro, Transform3D(Basis(Vector3.RIGHT, 0), Vector3(0.0, 0.20, 0)))
			m.poner(Molde.bloque(Vector3(0.09, 0.42, 0.13), 5.0), negro)
			m.poner(Molde.tubo([[0.0, 0.13, 0.10], [0.5, 0.15, 0.12], [0.95, 0.12, 0.10], [1.02, 0.16, 0.12]], 2.6, 16), Colores.liso(Color("7a5230") if machete else Color("2c2e28"), 0.8), Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.05, 0, 0)))
			return Vector3(10, -10, -5)
	return null
