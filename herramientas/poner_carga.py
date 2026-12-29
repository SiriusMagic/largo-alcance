"""Pone una imagen de 16:9 en la pantalla de carga: python3 herramientas/poner_carga.py imagen.jpg
En los teléfonos más anchos no se recorta nada: el borde de la imagen se alarga hacia los lados y se oscurece.
El arranque de Godot solo lee PNG; la barra usa la misma imagen en JPG."""
import sys
from PIL import Image, ImageFilter
im = Image.open(sys.argv[1]).convert("RGB")
ALTO = 1080
W = round(ALTO * 16 / 9)
im = im.resize((W, ALTO), Image.LANCZOS)
lado = round((ALTO * 2.44 - W) / 2)
todo = Image.new("RGB", (W + 2 * lado, ALTO))
borde = round(W * 0.030)
for izq in (True, False):
    t = im.crop((0, 0, borde, ALTO) if izq else (W - borde, 0, W, ALTO))
    t = t.transpose(Image.FLIP_LEFT_RIGHT).resize((lado + 40, ALTO), Image.BICUBIC).filter(ImageFilter.GaussianBlur(9))
    luz = Image.linear_gradient("L").rotate(90 if izq else 270).resize((lado + 40, ALTO)).point(lambda v: 95 + v * 160 // 255)
    t = Image.composite(t, Image.new("RGB", t.size, (9, 10, 10)), luz)
    todo.paste(t, (0 if izq else W + lado - 40, 0))
# La unión se funde en 40 píxeles
m = Image.new("L", (W, ALTO), 255)
for x in range(40):
    v = round(255 * x / 40)
    m.paste(v, (x, 0, x + 1, ALTO)); m.paste(v, (W - 1 - x, 0, W - x, ALTO))
todo.paste(im, (lado, 0), m)
todo.save("pantallas/carga.jpg", quality=89, optimize=True)
todo.resize((round(todo.width * 900 / ALTO), 900), Image.LANCZOS).save("pantallas/arranque.png", optimize=True)
