class_name Vestuario
extends RefCounted
## Lo que viste el operador y cómo están pintados el rifle y el chaleco. Cada pieza cambia algo de verdad:
## cuánto te ven, cuánto frío pasas, cuánto te mojas y cuánto suenas.

const TERRENOS: Array = [[&"arido", "Árido"], [&"roca", "Roca / Pedregal"], [&"monte", "Monte / Bosque"], [&"barro", "Lluvia / Barro"], [&"nieve", "Nieve / Altura"], [&"noche", "Noche"]]
## De 0 a 1: cuánto se confunde cada patrón con cada terreno.
const PATRONES := {
	&"arido": {"nombre": "Árido / Mosaico", "tonos": ["857b5c", "5d6142", "4c4130", "a09874"], "va": {&"arido": 1.0, &"roca": 0.6, &"monte": 0.5, &"barro": 0.6, &"nieve": 0.2, &"noche": 0.4}},
	&"roca": {"nombre": "Roca / Ceniza", "tonos": ["77787a", "55585a", "3c3f42", "9b9c9a"], "va": {&"arido": 0.6, &"roca": 1.0, &"monte": 0.4, &"barro": 0.7, &"nieve": 0.6, &"noche": 0.6}},
	&"monte": {"nombre": "Monte / Oliva", "tonos": ["5c6440", "3f4a2d", "33291c", "7d8152"], "va": {&"arido": 0.5, &"roca": 0.4, &"monte": 1.0, &"barro": 0.8, &"nieve": 0.15, &"noche": 0.6}},
	&"nieve": {"nombre": "Nieve / Blanco", "tonos": ["d3d8db", "a9b1b6", "868f95", "eceff0"], "va": {&"arido": 0.2, &"roca": 0.4, &"monte": 0.1, &"barro": 0.15, &"nieve": 1.0, &"noche": 0.1}},
	&"selva": {"nombre": "Selva / Hoja ancha", "tonos": ["4c6a3a", "2f4a28", "1f2b1a", "6f8a4a"], "va": {&"arido": 0.35, &"roca": 0.3, &"monte": 1.0, &"barro": 0.7, &"nieve": 0.05, &"noche": 0.65}},
	&"noche": {"nombre": "Noche / Mate", "tonos": ["2f3236", "212427", "17191b", "3d4146"], "va": {&"arido": 0.15, &"roca": 0.4, &"monte": 0.35, &"barro": 0.5, &"nieve": 0.05, &"noche": 1.0}},
}
## Una sola estructura para todo: ranura, rango de temperatura, impermeabilidad, ruido y reflejo (0 a 100), y peso.
const PIEZAS := {
	&"combate": {"ranura": &"torso", "nombre": "Camisa de combate", "temp": [6, 26], "seco": 10, "ruido": 15, "brillo": 0, "kilos": 0.45, "precio": 90, "para": &"calor"},
	&"polar": {"ranura": &"torso", "nombre": "Polar térmico", "temp": [-4, 16], "seco": 20, "ruido": 10, "brillo": 0, "kilos": 0.65, "precio": 140, "para": &"frio"},
	&"impermeable": {"ranura": &"torso", "nombre": "Capa impermeable", "temp": [2, 20], "seco": 90, "ruido": 45, "brillo": 10, "kilos": 0.55, "precio": 180, "para": &"lluvia"},
	&"finos": {"ranura": &"guantes", "nombre": "Guantes finos", "temp": [2, 26], "seco": 10, "ruido": 0, "brillo": 0, "kilos": 0.10, "precio": 25, "para": &"calor"},
	&"gruesos": {"ranura": &"guantes", "nombre": "Guantes térmicos", "temp": [-10, 14], "seco": 60, "ruido": 0, "brillo": 0, "kilos": 0.22, "precio": 70, "para": &"frio"},
	&"ligero": {"ranura": &"pantalon", "nombre": "Pantalón ligero", "temp": [8, 28], "seco": 10, "ruido": 10, "brillo": 0, "kilos": 0.55, "precio": 60, "para": &"calor"},
	&"reforzado": {"ranura": &"pantalon", "nombre": "Pantalón con rodilleras", "temp": [4, 24], "seco": 20, "ruido": 15, "brillo": 0, "kilos": 0.80, "precio": 130},
	&"lluvia": {"ranura": &"pantalon", "nombre": "Pantalón impermeable", "temp": [2, 20], "seco": 85, "ruido": 40, "brillo": 5, "kilos": 0.70, "precio": 150, "para": &"lluvia"},
	&"suaves": {"ranura": &"botas", "nombre": "Botas de suela blanda", "temp": [6, 28], "seco": 15, "ruido": 5, "brillo": 0, "kilos": 1.10, "precio": 120, "agarre": 0.30, "hielo": 0.10, "para": &"calor"},
	&"montana": {"ranura": &"botas", "nombre": "Botas de montaña", "temp": [0, 24], "seco": 45, "ruido": 25, "brillo": 0, "kilos": 1.50, "precio": 190, "agarre": 0.60, "hielo": 0.25, "para": &"lluvia"},
	&"nieve": {"ranura": &"botas", "nombre": "Botas térmicas", "temp": [-14, 12], "seco": 80, "ruido": 35, "brillo": 0, "kilos": 1.90, "precio": 260, "agarre": 0.72, "hielo": 0.35, "para": &"nieve"},
	# 0.21.0: para que la nieve no te haga resbalar
	&"clavos": {"ranura": &"botas", "nombre": "Botas de nieve con clavos", "temp": [-18, 10], "seco": 85, "ruido": 38, "brillo": 0, "kilos": 2.00, "precio": 320, "para": &"nieve", "agarre": 0.88, "hielo": 0.80},
	&"crampones": {"ranura": &"botas", "nombre": "Botas con crampones", "temp": [-14, 12], "seco": 75, "ruido": 55, "brillo": 5, "kilos": 2.40, "precio": 390, "para": &"nieve", "agarre": 0.95, "hielo": 1.0},
	&"raquetas": {"ranura": &"botas", "nombre": "Raquetas de nieve", "temp": [-12, 14], "seco": 70, "ruido": 42, "brillo": 0, "kilos": 2.80, "precio": 360, "para": &"nieve", "agarre": 1.0, "hielo": 0.45, "flota": true},
	&"polainas": {"ranura": &"botas", "nombre": "Botas altas con polainas", "temp": [-20, 8], "seco": 96, "ruido": 34, "brillo": 0, "kilos": 2.20, "precio": 300, "para": &"nieve", "agarre": 0.78, "hielo": 0.45},
	&"pavonado": {"ranura": &"cuchillo", "nombre": "Pavonado mate", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.32, "precio": 30},
	&"arena": {"ranura": &"cuchillo", "nombre": "Arena mate", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.32, "precio": 30},
	&"azulado": {"ranura": &"cuchillo", "nombre": "Pavonado azul", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.32, "precio": 45},
	&"humo": {"ranura": &"cuchillo", "nombre": "Gris piedra mate", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.32, "precio": 35},
	&"bosque": {"ranura": &"cuchillo", "nombre": "Verde mate", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.32, "precio": 35},
	&"satinado": {"ranura": &"cuchillo", "nombre": "Acero satinado", "temp": [], "seco": 0, "ruido": 0, "brillo": 40, "kilos": 0.30, "precio": 45},
	&"fabrica": {"ranura": &"arma", "nombre": "Verde de fábrica", "temp": [], "seco": 0, "ruido": 0, "brillo": 20, "kilos": 0.0, "precio": 0},
	&"pintura": {"ranura": &"arma", "nombre": "Pintura gastada", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.05, "precio": 120},
	&"cinta": {"ranura": &"arma", "nombre": "Cinta mate", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.12, "precio": 25},
	&"arpillera": {"ranura": &"arma", "nombre": "Vendas de arpillera", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.25, "precio": 40},
	&"bandera": {"ranura": &"parche", "nombre": "Bandera apagada", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 0},
	&"cumbre": {"ranura": &"parche", "nombre": "Cumbre arena", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 12},
	&"brujula": {"ranura": &"parche", "nombre": "Rosa de los vientos", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 12},
	&"sin_parche": {"ranura": &"parche", "nombre": "Sin parche", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 0},
	&"oliva": {"ranura": &"chaleco", "nombre": "Oliva", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 0},
	&"coyote": {"ranura": &"chaleco", "nombre": "Coyote", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 60},
	&"carbon": {"ranura": &"chaleco", "nombre": "Carbón", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 60},
	# Lo que llega con la tienda de ropa
	&"camiseta": {"ranura": &"torso", "nombre": "Camiseta de algodón", "temp": [15, 36], "seco": 0, "ruido": 5, "brillo": 0, "kilos": 0.20, "precio": 35, "para": &"calor"},
	&"ventilada": {"ranura": &"torso", "nombre": "Camisa de selva ventilada", "temp": [12, 36], "seco": 30, "ruido": 10, "brillo": 0, "kilos": 0.32, "precio": 130, "para": &"calor"},
	&"negra": {"ranura": &"torso", "nombre": "Camisa negra de noche", "temp": [4, 22], "seco": 15, "ruido": 5, "brillo": 0, "kilos": 0.48, "precio": 160, "para": &"noche"},
	&"parka": {"ranura": &"torso", "nombre": "Parka de nieve", "temp": [-20, 8], "seco": 75, "ruido": 30, "brillo": 0, "kilos": 1.30, "precio": 420, "para": &"nieve"},
	&"sin_guantes": {"ranura": &"guantes", "nombre": "Manos libres", "temp": [12, 36], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 0},
	&"nieve_g": {"ranura": &"guantes", "nombre": "Guantes de nieve", "temp": [-24, 6], "seco": 85, "ruido": 5, "brillo": 0, "kilos": 0.34, "precio": 130, "para": &"nieve"},
	&"corto": {"ranura": &"pantalon", "nombre": "Pantalón corto", "temp": [18, 38], "seco": 0, "ruido": 5, "brillo": 0, "kilos": 0.32, "precio": 45, "para": &"calor"},
	&"termico": {"ranura": &"pantalon", "nombre": "Pantalón térmico", "temp": [-16, 12], "seco": 45, "ruido": 20, "brillo": 0, "kilos": 1.05, "precio": 240, "para": &"frio"},
	&"negro_p": {"ranura": &"pantalon", "nombre": "Pantalón negro de noche", "temp": [4, 24], "seco": 15, "ruido": 8, "brillo": 0, "kilos": 0.60, "precio": 140, "para": &"noche"},
	&"selva_b": {"ranura": &"botas", "nombre": "Botas de selva", "temp": [10, 36], "seco": 35, "ruido": 12, "brillo": 0, "kilos": 1.25, "precio": 170, "agarre": 0.40, "hielo": 0.12, "para": &"calor"},
	&"sin_reloj": {"ranura": &"reloj", "nombre": "Sin reloj", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 0},
	&"tactico": {"ranura": &"reloj", "nombre": "Reloj táctico negro", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.06, "precio": 0},
	&"digital": {"ranura": &"reloj", "nombre": "Reloj digital arena", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.05, "precio": 85},
	&"altimetro": {"ranura": &"reloj", "nombre": "Reloj con altímetro", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.09, "precio": 340},
	&"acero_r": {"ranura": &"reloj", "nombre": "Reloj de acero", "temp": [], "seco": 0, "ruido": 0, "brillo": 25, "kilos": 0.14, "precio": 260},
	&"cronografo": {"ranura": &"reloj", "nombre": "Cronógrafo negro", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.12, "precio": 290},
	&"campo": {"ranura": &"reloj", "nombre": "Reloj de campo, correa de lona", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.06, "precio": 120},
	&"buceo": {"ranura": &"reloj", "nombre": "Reloj de buceo", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.13, "precio": 310},
	&"inteligente": {"ranura": &"reloj", "nombre": "Reloj inteligente", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.05, "precio": 380},
	&"antiguo": {"ranura": &"reloj", "nombre": "Reloj antiguo de latón", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.08, "precio": 220},
	&"negro_mate": {"ranura": &"arma", "nombre": "Negro mate", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 90},
	&"arena_lisa": {"ranura": &"arma", "nombre": "Arena lisa", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 90},
	&"verde_monte": {"ranura": &"arma", "nombre": "Verde monte", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 90},
	&"blanco_nieve": {"ranura": &"arma", "nombre": "Blanco de nieve", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.05, "precio": 110},
	# 0.17.0: lo que va en la cara, el cuello y debajo del casco
	&"nada_bajo": {"ranura": &"bajo_casco", "nombre": "Nada", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 0},
	&"gorra_visera": {"ranura": &"bajo_casco", "nombre": "Gorra de tu camuflaje", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.10, "precio": 35},
	&"gorra_negra": {"ranura": &"bajo_casco", "nombre": "Gorra negra", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.10, "precio": 30},
	&"pasamontanas": {"ranura": &"bajo_casco", "nombre": "Pasamontañas negro", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.09, "precio": 40},
	&"pasamontanas_a": {"ranura": &"bajo_casco", "nombre": "Pasamontañas arena", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.09, "precio": 40},
	&"pasamontanas_n": {"ranura": &"bajo_casco", "nombre": "Pasamontañas de nieve", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.12, "precio": 55},
	&"sin_accesorio": {"ranura": &"accesorio", "nombre": "Sin accesorio", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 0},
	&"gafas_claras": {"ranura": &"accesorio", "nombre": "Gafas balísticas claras", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.03, "precio": 0},
	&"gafas_sol": {"ranura": &"accesorio", "nombre": "Gafas de sol", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.03, "precio": 65},
	&"gafas_tiro": {"ranura": &"accesorio", "nombre": "Gafas de tiro ámbar", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.04, "precio": 80},
	&"gafas_viento": {"ranura": &"accesorio", "nombre": "Gafas para el viento", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.12, "precio": 110},
	&"gafas_aviador": {"ranura": &"accesorio", "nombre": "Gafas de aviador", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.03, "precio": 120},
	&"gafas_envolventes": {"ranura": &"accesorio", "nombre": "Gafas envolventes", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.04, "precio": 95},
	&"gafas_espejo": {"ranura": &"accesorio", "nombre": "Gafas espejadas rojas", "temp": [], "seco": 0, "ruido": 0, "brillo": 10, "kilos": 0.03, "precio": 110},
	&"gafas_redondas": {"ranura": &"accesorio", "nombre": "Gafas redondas", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.03, "precio": 70},
	&"gafas_lectura": {"ranura": &"accesorio", "nombre": "Lentes de ver", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.03, "precio": 40},
	&"gafas_nieve": {"ranura": &"accesorio", "nombre": "Gafas para la nieve", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.14, "precio": 160},
	&"parche_ojo": {"ranura": &"accesorio", "nombre": "Parche en el ojo", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.01, "precio": 15},
	&"sin_collar": {"ranura": &"collar", "nombre": "Sin collar", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 0},
	&"collar_cuero": {"ranura": &"collar", "nombre": "Cordón de cuero", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.02, "precio": 20},
	&"collar_cadena": {"ranura": &"collar", "nombre": "Cadena de acero", "temp": [], "seco": 0, "ruido": 2, "brillo": 10, "kilos": 0.05, "precio": 90},
	&"collar_cuentas": {"ranura": &"collar", "nombre": "Collar de cuentas", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.04, "precio": 25},
	&"collar_trenzado": {"ranura": &"collar", "nombre": "Cordón trenzado", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.03, "precio": 25},
	&"collar_bolitas": {"ranura": &"collar", "nombre": "Cadena de bolitas", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.03, "precio": 40},
	&"sin_medallon": {"ranura": &"medallon", "nombre": "Sin medallón", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 0},
	&"placa_acero_id": {"ranura": &"medallon", "nombre": "Placas de identidad", "temp": [], "seco": 0, "ruido": 2, "brillo": 5, "kilos": 0.03, "precio": 0},
	&"placa_negra_id": {"ranura": &"medallon", "nombre": "Placas de identidad mate", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.03, "precio": 30},
	&"medalla_id": {"ranura": &"medallon", "nombre": "Medalla de bronce", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.03, "precio": 75},
	&"alas_m": {"ranura": &"medallon", "nombre": "Alas rojas", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.03, "precio": 90},
	&"colmillo": {"ranura": &"medallon", "nombre": "Colmillo", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.02, "precio": 45},
	&"bala_m": {"ranura": &"medallon", "nombre": "Bala colgada", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.02, "precio": 35},
	&"moneda_m": {"ranura": &"medallon", "nombre": "Moneda antigua", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.03, "precio": 60},
	&"brujula_m": {"ranura": &"medallon", "nombre": "Brújula chica", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.04, "precio": 80},
	&"cruz_m": {"ranura": &"medallon", "nombre": "Cruz de acero", "temp": [], "seco": 0, "ruido": 0, "brillo": 5, "kilos": 0.02, "precio": 40},
	&"cumbre_m": {"ranura": &"medallon", "nombre": "Escudo de la cumbre", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.03, "precio": 65},
	&"sin_bufanda": {"ranura": &"bufanda", "nombre": "Sin bufanda", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.0, "precio": 0},
	&"bufanda_arena": {"ranura": &"bufanda", "nombre": "Bufanda arena", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.15, "precio": 30},
	&"bufanda_verde": {"ranura": &"bufanda", "nombre": "Bufanda verde", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.15, "precio": 30},
	&"bufanda_negra": {"ranura": &"bufanda", "nombre": "Bufanda negra", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.15, "precio": 30},
	&"bufanda_roja": {"ranura": &"bufanda", "nombre": "Bufanda roja", "temp": [], "seco": 0, "ruido": 0, "brillo": 10, "kilos": 0.15, "precio": 30},
	&"funda": {"ranura": &"chaleco", "nombre": "Funda del patrón", "temp": [], "seco": 0, "ruido": 0, "brillo": 0, "kilos": 0.15, "precio": 90},
}
## Color de cada bota
const TONO_BOTA := {&"montana": Color("6a563f"), &"suaves": Color("7a6d52"), &"nieve": Color("2e2f2e"), &"selva_b": Color("4a5038"), &"clavos": Color("5b4632"), &"crampones": Color("35383b"), &"raquetas": Color("4c4a3c"), &"polainas": Color("33352f")}
const DE_SERIE := {&"patron": &"arido", &"torso": &"combate", &"guantes": &"finos", &"pantalon": &"reforzado", &"botas": &"montana",
	&"cuchillo": &"pavonado", &"arma": &"fabrica", &"parche": &"bandera", &"chaleco": &"oliva", &"rejilla": false, &"reloj": &"tactico",
	&"bajo_casco": &"nada_bajo", &"accesorio": &"gafas_claras", &"collar": &"sin_collar", &"medallon": &"placa_acero_id", &"bufanda": &"bufanda_verde"}
const PRECIO_PATRON := {&"arido": 0, &"roca": 180, &"monte": 180, &"noche": 220, &"nieve": 260, &"selva": 260}
## Para qué ocasión se compra. [id, nombre, icono]
const OCASIONES: Array = [[&"frio", "Frío", "termometro"], [&"lluvia", "Lluvia", "gota"], [&"calor", "Calor y selva", "sol"], [&"noche", "Noche", "ojo"], [&"nieve", "Nieve y altura", "cumbres"]]
## Con lo que empiezas. Lo que ya existía antes de la tienda de ropa sigue siendo de las partidas viejas.
const DE_ENTRADA: Array[StringName] = [&"combate", &"finos", &"sin_guantes", &"reforzado", &"montana", &"pavonado", &"fabrica", &"bandera", &"sin_parche", &"oliva", &"sin_reloj", &"tactico", &"patron_arido"] + DE_ENTRADA_17
## Lo de siempre de la 0.17.0, que también llega a las partidas viejas
const DE_ENTRADA_17: Array[StringName] = [&"nada_bajo", &"sin_accesorio", &"sin_collar", &"sin_medallon", &"placa_acero_id", &"sin_bufanda", &"bufanda_verde", &"gafas_claras"]
const DE_ANTES: Array[StringName] = [&"combate", &"polar", &"impermeable", &"finos", &"gruesos", &"ligero", &"reforzado", &"lluvia", &"suaves", &"montana", &"nieve", &"pavonado", &"arena", &"satinado",
	&"fabrica", &"pintura", &"cinta", &"arpillera", &"bandera", &"cumbre", &"brujula", &"sin_parche", &"oliva", &"coyote", &"carbon", &"funda", &"patron_arido", &"patron_roca", &"patron_monte", &"patron_noche"]

var puesto := DE_SERIE.duplicate()
var mias: Array = DE_ENTRADA.duplicate()      ## lo comprado: ids de PIEZAS y patron_<id>


func es_mia(id: StringName) -> bool:
	return id in mias


static func precio(id: StringName) -> int:
	return PRECIO_PATRON[StringName(String(id).trim_prefix("patron_"))] if String(id).begins_with("patron_") else PIEZAS[id].precio


static func nombre_de(id: StringName) -> String:
	return "Camuflaje %s" % PATRONES[StringName(String(id).trim_prefix("patron_"))].nombre if String(id).begins_with("patron_") else PIEZAS[id].nombre


## La ropa y los patrones de una ocasión. Sin ocasión, todo lo que se viste.
static func de_ocasion(cual: StringName) -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in PIEZAS:
		var d: Dictionary = PIEZAS[id]
		if d.precio > 0 and d.ranura != &"arma" and (cual == &"" or d.get("para", &"") == cual):
			lista.append(id)
	for p: Array in [[&"noche", &"noche"], [&"nieve", &"nieve"], [&"selva", &"calor"], [&"monte", &"lluvia"], [&"roca", &"frio"]]:
		if cual == &"" or cual == p[1]:
			lista.append(StringName("patron_" + p[0]))
	return lista


## Lo que pide el día: el frío manda, luego la lluvia y la noche.
static func ocasion_de(grados: int, lluvia: bool, noche: bool, selva: bool, nieve := false) -> StringName:
	if grados <= 0 or nieve:
		return &"nieve"
	if selva:
		return &"calor"
	if lluvia:
		return &"lluvia"
	if grados <= 10:
		return &"frio"
	return &"noche" if noche else &"calor"


## Se pone algo tuyo: una pieza o un patrón.
func poner(id: StringName) -> void:
	if String(id).begins_with("patron_"):
		puesto[&"patron"] = StringName(String(id).trim_prefix("patron_"))
	else:
		puesto[PIEZAS[id].ranura] = id


func lleva(id: StringName) -> bool:
	if String(id).begins_with("patron_"):
		return puesto[&"patron"] == StringName(String(id).trim_prefix("patron_"))
	return puesto[PIEZAS[id].ranura] == id


static func de_ranura(cual: StringName) -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in PIEZAS:
		if PIEZAS[id].ranura == cual:
			lista.append(id)
	return lista


func pieza(ranura: StringName) -> Dictionary:
	return PIEZAS[puesto[ranura]]


func _suma(que: String, de: Dictionary) -> float:
	var total := 0.0
	for ranura: StringName in [&"torso", &"guantes", &"pantalon", &"botas", &"cuchillo", &"arma", &"chaleco", &"reloj", &"bajo_casco", &"accesorio", &"collar", &"medallon", &"bufanda"]:
		total += PIEZAS[de[ranura]][que]
	return total


func kilos() -> float:
	return _suma("kilos", puesto) + (0.06 if puesto[&"rejilla"] else 0.0)


## Lo que cambia el peso frente a la ropa de serie, que ya está contada en lo puesto.
func kilos_de_mas() -> float:
	return kilos() - _suma("kilos", DE_SERIE)


## De 0 a 1, contra ese terreno.
func camuflaje(terreno: StringName) -> float:
	return PATRONES[puesto[&"patron"]].va[terreno]


func texto_camuflaje(terreno: StringName) -> String:
	var c := camuflaje(terreno)
	return "ALTO" if c >= 0.8 else ("MEDIO" if c >= 0.5 else "BAJO")


## Multiplica los metros a los que te ven. 1 es la ropa de serie en el valle.
func se_ve(terreno: StringName) -> float:
	var brillo := _suma("brillo", puesto) - _suma("brillo", DE_SERIE)
	return (1.0 + 0.40 * (1.0 - camuflaje(terreno))) * (1.0 + brillo * 0.0025) * (0.96 if puesto[&"rejilla"] else 1.0)


## Multiplica el frío: con ropa de más abrigo, menos. La bufanda y el pasamontañas también cuentan.
func frio() -> float:
	return clampf(1.0 - (0.05 if puesto[&"bufanda"] != &"sin_bufanda" else 0.0) - (0.05 if String(puesto[&"bajo_casco"]).begins_with("pasa") else 0.0) + (rango()[0] - _rango_de(DE_SERIE)[0]) * 0.07, 0.35, 1.5)


## Multiplica lo rápido que te mojas.
func moja() -> float:
	return clampf(1.0 - (_seco(puesto) - _seco(DE_SERIE)) / 90.0, 0.1, 1.2)


static func _seco(de: Dictionary) -> float:
	return PIEZAS[de[&"torso"]].seco * 0.6 + PIEZAS[de[&"pantalon"]].seco * 0.3 + PIEZAS[de[&"botas"]].seco * 0.1


func ruido() -> float:
	return clampf(1.0 + (_suma("ruido", puesto) - _suma("ruido", DE_SERIE)) / 160.0, 0.7, 1.4)


## De 0 a 1: cuánto se agarran las botas a la nieve, y al lago helado.
func agarre(en_hielo := false) -> float:
	return PIEZAS[puesto[&"botas"]].get("hielo" if en_hielo else "agarre", 0.5)


## Fuera de la nieve, lo que es para la nieve frena.
func estorbo() -> float:
	return {&"raquetas": 0.80, &"crampones": 0.93}.get(puesto[&"botas"], 1.0)


static func texto_agarre(a: float) -> String:
	return "muy bueno" if a >= 0.85 else ("bueno" if a >= 0.65 else ("regular" if a >= 0.5 else "resbala"))


func texto_ruido() -> String:
	return "BAJO" if ruido() < 0.95 else ("NORMAL" if ruido() < 1.1 else "ALTO")


func impermeable() -> int:
	return roundi(_seco(puesto))


## Grados entre los que se está cómodo con todo el conjunto.
func rango() -> Array:
	return _rango_de(puesto)


static func _rango_de(de: Dictionary) -> Array:
	var bajo := 0.0
	var alto := 0.0
	for par: Array in [[&"torso", 0.5], [&"pantalon", 0.25], [&"botas", 0.15], [&"guantes", 0.10]]:
		bajo += PIEZAS[de[par[0]]].temp[0] * par[1]
		alto += PIEZAS[de[par[0]]].temp[1] * par[1]
	return [roundi(bajo), roundi(alto)]
