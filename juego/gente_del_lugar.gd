class_name GenteDelLugar
extends RefCounted
## Cómo se ve cada quien en las misiones de identificar: el buscado, los que se le parecen y la gente que solo vive ahí.
## Todos son inventados. A cada parecido le falta la seña que decide, y entre ellos hay siempre más de una diferencia.

## `sena`: lo que dice el observador al confirmar. `falta`: por qué no es, dicho de cada parecido.
const BUSCADO := {
	&"valle": {"nombre": "Zarif Kandor", "sena": "Canoso, sin gorra y con barba larga", "aspecto": {
		"piel": Color("8a654d"), "pelo": Color("7a746a"), "corte": "entradas", "sombra": 1.0, "barba": "larga", "chaqueta": Color("33363a"), "interior": Color("7d7a70"), "pantalon": Color("4a4338"), "cicatriz": -1, "rostro": Vector3(1.02, 1.01, 1.0)}},
	&"selva": {"nombre": "Baltasar Quimera", "sena": "Canoso, sin sombrero y con perilla", "aspecto": {
		"piel": Color("9a7258"), "pelo": Color("7d7770"), "corte": "atras", "sombra": 0.35, "barba": "perilla", "chaqueta": Color("33383c"), "interior": Color("6f7377"), "pantalon": Color("3d3a35"), "radio": true, "cicatriz": 1, "rostro": Vector3(1.04, 0.99, 1.02)}}}

const PARECIDOS := {
	&"valle": [
		{"falta": "Lleva gorra de lana y lentes", "aspecto": {"piel": Color("8a654d"), "pelo": Color("7a746a"), "corte": "", "sombra": 1.0, "barba": "larga", "chaqueta": Color("3a3b39"), "cierre": true, "charreteras": true, "pantalon": Color("4a4338"),
			"sombrero": "pakol", "tono_sombrero": Color("2b2521"), "lentes": "finas", "rostro": Vector3(1.0, 1.0, 1.02)}},
		{"falta": "Es más joven y lleva pañuelo claro", "aspecto": {"piel": Color("9a7258"), "pelo": Color("2b231d"), "corte": "rapado", "sombra": 0.85, "barba": "", "chaqueta": Color("35393e"), "interior": Color("6f6a60"), "pantalon": Color("3f4043"),
			"panuelo": Color("d8d2c2"), "panuelo_b": Color("6d6a66"), "rostro": Vector3(0.95, 1.0, 0.98)}},
		{"falta": "Lleva turbante claro y túnica", "aspecto": {"piel": Color("7a5641"), "pelo": Color("746e66"), "corte": "", "sombra": 1.0, "barba": "larga", "ropa": Color("4a4a46"), "chaleco": Color("2f3234"), "tunica": true, "pantalon": Color("4a4a46"),
			"sombrero": "turbante", "tono_sombrero": Color("b9ae95"), "rostro": Vector3(0.98, 1.03, 1.0)}}],
	&"selva": [
		{"falta": "Lleva sombrero claro y lentes", "aspecto": {"piel": Color("9a7258"), "pelo": Color("7d7770"), "corte": "", "sombra": 0.35, "barba": "perilla", "chaqueta": Color("3c4246"), "cierre": true, "charreteras": true, "pantalon": Color("3d3a35"),
			"sombrero": "panama", "tono_sombrero": Color("d9cba6"), "lentes": "oscuras", "rostro": Vector3(1.02, 1.0, 1.0)}},
		{"falta": "Lleva gorra y pañuelo oscuro", "aspecto": {"piel": Color("8a654d"), "pelo": Color("3a332d"), "corte": "", "sombra": 0.65, "barba": "", "chaqueta": Color("353a35"), "charreteras": true, "interior": Color("6d6f6c"), "pantalon": Color("3f4043"),
			"sombrero": "gorra", "tono_sombrero": Color("23262a"), "panuelo": Color("3a3f46"), "panuelo_b": Color("8a8d90"), "rostro": Vector3(0.98, 1.0, 1.0)}},
		{"falta": "Pelo negro y sin perilla", "aspecto": {"piel": Color("a27a5f"), "pelo": Color("241c17"), "corte": "atras", "sombra": 0.35, "barba": "bigote", "chaqueta": Color("33383c"), "interior": Color("6f7377"), "pantalon": Color("3d3a35"), "rostro": Vector3(1.0, 1.02, 1.0)}}]}

## La gente que vive ahí: ninguno lleva chaqueta oscura.
const CIVILES := {
	&"valle": [
		{"piel": Color("9a7258"), "pelo": Color("231b16"), "sombra": 0.8, "barba": "media", "ropa": Color("9c8f7b"), "chaleco": Color("6b4a3a"), "tunica": true, "sombrero": "pakol", "tono_sombrero": Color("8e8066")},
		{"piel": Color("8a654d"), "pelo": Color("231b16"), "sombra": 0.5, "ropa": Color("7f8f96"), "chaleco": Color("4a4238"), "tunica": true, "sombrero": "turbante", "tono_sombrero": Color("cfc6b2")},
		{"piel": Color("7a5641"), "pelo": Color("8d8a84"), "sombra": 1.0, "barba": "media", "ropa": Color("a59a88"), "tunica": true, "sombrero": "turbante", "tono_sombrero": Color("7a5a3c")},
		{"piel": Color("9a7258"), "pelo": Color("231b16"), "corte": "corto", "sombra": 0.2, "ropa": Color("6f7d5c"), "tunica": true},
		{"piel": Color("8a654d"), "pelo": Color("3a2f27"), "sombra": 0.9, "barba": "media", "ropa": Color("8a7d66"), "chaleco": Color("54606a"), "tunica": true, "sombrero": "pakol", "tono_sombrero": Color("a88f64")}],
	&"selva": [
		{"piel": Color("8a654d"), "pelo": Color("231b16"), "sombra": 0.2, "ropa": Color("b7a98a"), "pantalon": Color("4b5a6b"), "sombrero": "panama", "tono_sombrero": Color("b89f6c")},
		{"piel": Color("9a7258"), "pelo": Color("231b16"), "corte": "corto", "sombra": 0.3, "ropa": Color("8c4b3c"), "pantalon": Color("4b5a6b")},
		{"piel": Color("7a5641"), "pelo": Color("8d8a84"), "corte": "corto", "sombra": 0.5, "barba": "bigote", "ropa": Color("d0c8b6"), "pantalon": Color("6b5f4c")},
		{"piel": Color("a27a5f"), "pelo": Color("231b16"), "sombra": 0.1, "ropa": Color("5f8a86"), "pantalon": Color("3d4654"), "sombrero": "gorra", "tono_sombrero": Color("a83f30")}]}
