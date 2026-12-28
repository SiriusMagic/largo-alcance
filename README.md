# Largo Alcance (nombre provisional)

Juego de francotirador para Android con stickman y un valle abierto. Buscas las placas con el telémetro, mides con el láser, corriges la caída de la bala y disparas, hasta 2 km.

## Abrirlo

1. Instala [Godot 4.7.2](https://godotengine.org/download) (la versión normal, sin .NET).
2. En Godot toca **Importar** y elige `project.godot`.
3. Presiona **F5**. En la PC, el ratón hace de dedo y las flechas del teclado caminan.

## Dónde está cada cosa

| Archivo | Qué hace |
|---|---|
| `juego/balistica.gd` | Caída y freno de la bala. Cambia aquí la velocidad o el freno |
| `juego/principal.gd` | Láser, torretas, paralaje, munición, disparo y guía |
| `juego/jugador.gd` | Caminar, posturas, cámaras y zoom |
| `juego/hud.gd` | Botones, telémetro, retículo, ruedas y tarjeta de tiro |
| `juego/blanco.gd` | Las placas. Muévelas en `principal.tscn`: se posan solas en el suelo |
| `juego/mundo.gd` | Rocas, árboles, arbustos, hierba, sombras y aldea |
| `juego/*.gdshader` | Suelo suave, sombras pintadas y desenfoque de la mira |
| `herramientas/hornear_mundo.gd` | La forma del valle. Si la cambias, vuelve a correrlo |
| `herramientas/hacer_sonidos.py` | Crea los sonidos por fórmula |

## Probar

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 -s pruebas/probar.gd
```

La prueba juega de verdad: mide cada placa, falla sin corregir y acierta con la tarjeta.

`herramientas/demo.gd` juega sola una partida corta y sirve para sacar videos y capturas.

## APK

GitHub hace uno con cada cambio en `main` (`.github/workflows/apk.yml`) y lo deja en Releases. También compila solo el 1 de enero, cuando se renuevan los minutos.

La firma `pruebas/pruebas.keystore` es pública y solo para pruebas. Para la Tienda hay que usar la de la familia.
