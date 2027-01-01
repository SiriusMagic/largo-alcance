class_name SectorDatos
extends Resource
## Lo que hay dentro de un cuadro de 256 m del territorio abierto. Se lee en segundo plano y ya viene listo para dibujar:
## las copias de cada planta son el mismo arreglo que pide el MultiMesh, así que ponerlo en pantalla no exige cuentas.

@export var copias := {}                               ## "planta_cuarto" -> PackedFloat32Array, 12 números por copia
@export var matas := PackedFloat32Array()              ## las fotos del matorral, 16 números por copia
@export var troncos := PackedFloat32Array()            ## x, y, z, radio y alto
@export var piedras := PackedFloat32Array()            ## x, y, z y tamaño
@export var tapan := PackedInt32Array()                ## celdas de 2 m donde el pasto alto esconde: x, z
