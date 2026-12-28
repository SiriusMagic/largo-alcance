# Largo Alcance (nombre provisional)

Juego de francotirador para Android en un valle abierto, con lluvia y niebla. Buscas las placas con el telémetro, mides con el láser, corriges la caída de la bala y disparas, hasta 2 km.

## Abrirlo

1. Instala [Godot 4.7.2](https://godotengine.org/download) (la versión normal, sin .NET).
2. En Godot toca **Importar** y elige `project.godot`.
3. Presiona **F5**. En la PC, el ratón hace de dedo y las flechas del teclado caminan.

## Dónde está cada cosa

| Archivo | Qué hace |
|---|---|
| `juego/balistica.gd` | Caída y freno de la bala. Cambia aquí la velocidad o el freno |
| `juego/principal.gd` | Láser, torretas, paralaje, munición, disparo, guía y menú |
| `juego/jugador.gd` | Caminar, posturas, cámaras y zoom |
| `juego/hud.gd` | Pantalla inicial, brújula, botones, telémetro, retículo y tarjeta de tiro |
| `juego/iconos.gd` | Los iconos, dibujados con líneas |
| `juego/operador.gd` | El personaje: uniforme, casco, mochila y rifle, hechos por código |
| `juego/supervivencia.gd` | Descanso, agua, comida, pila y peso de la mochila |
| `juego/clima.gd` | Lluvia y viento. El viento es solo ambiente: no mueve la bala |
| `juego/colores.gd` | Materiales PBR hechos con ruido (tela, metal, roca, madera) |
| `juego/blanco.gd` | Las placas. Muévelas en `principal.tscn`: se posan solas en el suelo |
| `juego/mundo.gd` | Rocas, árboles, arbustos, hierba, sombras y aldea |
| `juego/planta.gd` | Árboles y arbustos |
| `juego/*.gdshader` | Suelo, cielo, lluvia, hierba, sombras y desenfoque de la mira |
| `herramientas/hornear_mundo.gd` | La forma del valle. Si la cambias, vuelve a correrlo |
| `herramientas/hacer_sonidos.py` | Crea los sonidos por fórmula |

## Probar

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 -s pruebas/probar.gd
```

La prueba juega de verdad: mide cada placa, falla sin corregir y acierta con la tarjeta. También revisa brújula, menú, provisiones y botones.

`herramientas/demo_inicio.gd` recorre la pantalla inicial y `herramientas/demo.gd` juega sola una partida corta. Sirven para sacar videos y capturas.

## APK

GitHub hace uno con cada cambio en `main` (`.github/workflows/apk.yml`) y lo deja en Releases. También compila solo el 1 de enero, cuando se renuevan los minutos.

La firma `pruebas/pruebas.keystore` es pública y solo para pruebas. Para la Tienda hay que usar la de la familia.
