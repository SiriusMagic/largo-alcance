class_name AbiertoDatos
extends Resource
## Lo que el territorio abierto tiene siempre cargado: relieve, caminos, la malla del suelo y las fotos de los árboles.
## Lo hace herramientas/hornear_abierto.gd. Lo de cada sector va aparte, en SectorDatos.

@export var terreno: TerrenoDatos
@export var caminos: Array[PackedVector2Array] = []
@export var huella: Image                              ## a cuántos metros queda el camino: 0 encima, 255 a 16 m o más
@export var suelos: Array[ArrayMesh] = []
@export var lugares := PackedVector3Array()            ## el centro de cada malla del suelo
@export var fotos := {}                                ## sector -> [copias listas, caja] de sus árboles vistos de lejos
@export var guaridas := PackedVector3Array()           ## rocas grandes, para cubrirse: x, z y radio
