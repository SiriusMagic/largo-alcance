#!/usr/bin/env python3
"""Dibuja los camuflajes (mundo/camos) y las calcomanías (mundo/calcos). Todo es diseño propio, hecho aquí con ruido y polígonos."""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mundo")
N = 256

def ruido(semilla, celdas, octavas=4, n=N):
    """Ruido suave que se repite sin costura, de 0 a 1."""
    azar = np.random.default_rng(semilla)
    suma = np.zeros((n, n)); peso = 1.0; total = 0.0
    for o in range(octavas):
        c = celdas * 2 ** o
        g = azar.random((c, c))
        x = np.arange(n) * c / n
        i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
        a = g[np.ix_(i % c, i % c)]; b = g[np.ix_(i % c, (i + 1) % c)]
        d = g[np.ix_((i + 1) % c, i % c)]; e = g[np.ix_((i + 1) % c, (i + 1) % c)]
        fx = f[None, :]; fy = f[:, None]
        suma += peso * ((a * (1 - fx) + b * fx) * (1 - fy) + (d * (1 - fx) + e * fx) * fy)
        total += peso; peso *= 0.5
    r = suma / total
    return (r - r.min()) / (r.max() - r.min())

def col(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)

def pinta(capas, base):
    im = np.zeros((N, N, 3)) + col(base)
    for mascara, c in capas:
        m = np.clip(mascara, 0, 1)[..., None]
        im = im * (1 - m) + col(c) * m
    return im

def borde(v, corte, blando=0.02):
    return np.clip((v - corte) / blando + 0.5, 0, 1)

def guardar(nombre, im, carpeta="camos"):
    Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save(os.path.join(RAIZ, carpeta, nombre + ".png"), optimize=True)

def camos():
    y, x = np.mgrid[0:N, 0:N] / N
    # Curvas de nivel: como un mapa de montaña
    r = ruido(3, 3, 3)
    lin = np.abs(((r * 9) % 1) - 0.5) * 2
    guardar("curvas", pinta([(borde(r, 0.52), "7a2f5e"), (borde(lin, 0.62, 0.12), "e6b04c")], "24193f"))
    guardar("curvas_arena", pinta([(borde(r, 0.5), "a58a5c"), (borde(lin, 0.66, 0.12), "4c3b26")], "c9b184"))
    # Manchas de monte, desierto y nieve
    a, b, c = ruido(11, 4), ruido(12, 4), ruido(13, 5)
    guardar("monte", pinta([(borde(a, 0.52), "3d4a2b"), (borde(b, 0.60), "2a2418"), (borde(c, 0.68), "8a8258")], "5f6a3f"))
    guardar("desierto", pinta([(borde(a, 0.55), "b08e5e"), (borde(b, 0.64), "6f5638"), (borde(c, 0.72), "e4d3a8")], "cdb285"))
    guardar("nevado", pinta([(borde(a, 0.56), "c3ccd2"), (borde(b, 0.66), "7f8b93"), (borde(c, 0.76), "4d585f")], "eef1f2"))
    # Pixelado
    def px(v, k=8):
        return np.kron(v[::k, ::k], np.ones((k, k)))
    p, q, s = px(ruido(21, 5)), px(ruido(22, 6)), px(ruido(23, 8))
    guardar("pixel_gris", pinta([(p > 0.52, "5b6468"), (q > 0.60, "33393d"), (s > 0.68, "b9c0c2")], "8b9498"))
    guardar("pixel_mar", pinta([(p > 0.52, "23506e"), (q > 0.60, "0f2436"), (s > 0.68, "8fb8c9")], "3f7a97"))
    # Tigre: rayas rotas
    v = np.sin((y * 7 + ruido(31, 3) * 1.5) * 2 * math.pi) * 0.5 + 0.5
    guardar("tigre", pinta([(borde(v, 0.66 + 0.2 * (ruido(32, 6) - 0.5), 0.05), "1a1712")], "b9712a"))
    guardar("tigre_verde", pinta([(borde(v, 0.60, 0.05), "141a12"), (borde(ruido(33, 4), 0.62), "8a8a55")], "3f5b33"))
    # Fibra de carbono
    k = 16
    t = ((np.arange(N)[:, None] // k + np.arange(N)[None, :] // k) % 2)
    onda = np.where(t == 0, (np.arange(N)[None, :] % k) / k, (np.arange(N)[:, None] % k) / k)
    g = 24 + 34 * np.sin(onda * math.pi)
    guardar("carbono", np.repeat(g[..., None], 3, 2) * np.array([1.0, 1.03, 1.08]))
    # Escamas
    e = np.zeros((N, N)); paso = 32
    for fila in range(-1, N // 16 + 2):
        for colu in range(-1, N // paso + 2):
            cx = colu * paso + (fila % 2) * paso / 2; cy = fila * 16
            d = np.hypot(x * N - cx, (y * N - cy))
            dentro = (d < 20) & (y * N >= cy)
            e = np.where(dentro, 0.25 + 0.75 * (1 - d / 20), e)
    guardar("escamas", (np.array([20, 46, 40]) + e[..., None] * np.array([40, 150, 110])))
    # Óxido y metal cepillado
    o = ruido(41, 6, 5)
    guardar("oxido", pinta([(borde(o, 0.45, 0.25), "8c4a22"), (borde(ruido(42, 12), 0.62, 0.1), "4a2413"), (borde(ruido(43, 9), 0.74, 0.08), "b8b2a6")], "5f6163"))
    lineas = ruido(44, 64, 1); lineas = np.repeat(lineas[:, :1], N, 1)
    guardar("dorado", np.array([196, 148, 52]) * (0.82 + 0.30 * lineas[..., None]) * (0.92 + 0.16 * ruido(45, 3)[..., None]))
    # Cielo de noche
    im = pinta([(borde(ruido(51, 3), 0.5, 0.5), "2f1f5e"), (borde(ruido(52, 4), 0.62, 0.3) * 0.7, "7a3f9a")], "0a1230")
    az = np.random.default_rng(7)
    for _ in range(150):
        px_, py_ = az.integers(1, N - 1, 2); br = az.integers(130, 255)
        im[py_, px_] = br
        if br > 225:
            for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                im[py_ + d[1], px_ + d[0]] = br * 0.55
    guardar("noche_estrellada", im)
    # Brasas: grietas encendidas sobre negro
    gr = np.abs(ruido(61, 5, 3) - 0.5) * 2
    luz = np.clip(1 - gr / 0.10, 0, 1)
    guardar("brasas", np.stack([18 + 235 * luz, 15 + 110 * luz ** 1.8, 14 + 20 * luz ** 3], 2))

def calco(nombre, hacer):
    im = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    hacer(ImageDraw.Draw(im), im)
    im.resize((128, 128), Image.LANCZOS).save(os.path.join(RAIZ, "calcos", nombre + ".png"), optimize=True)

def estrella(c, r, r2, n=5, giro=-math.pi / 2):
    return [(c[0] + (r if i % 2 == 0 else r2) * math.cos(giro + math.pi * i / n), c[1] + (r if i % 2 == 0 else r2) * math.sin(giro + math.pi * i / n)) for i in range(n * 2)]

def calcos():
    ROJO, HUESO, NEGRO, ORO, AZUL, VERDE = "#b8322a", "#efe6cf", "#17181a", "#d9a33a", "#2f6f96", "#5d7a3c"
    def alas(d, im):
        for s in (-1, 1):
            for k in range(5):
                x0 = 256 + s * 36; y0 = 190 + k * 34; largo = 200 - k * 34
                d.polygon([(x0, y0), (x0 + s * largo, y0 - 56 + k * 10), (x0 + s * (largo - 30), y0 - 14 + k * 8), (x0, y0 + 30)], fill=ROJO, outline=HUESO, width=6)
        d.ellipse((206, 180, 306, 330), fill=HUESO); d.polygon(estrella((256, 255), 40, 17), fill=ROJO)
    calco("alas_rojas", alas)
    calco("estrella", lambda d, im: (d.ellipse((36, 36, 476, 476), fill=NEGRO), d.ellipse((56, 56, 456, 456), outline=HUESO, width=14), d.polygon(estrella((256, 262), 180, 72), fill=HUESO)))
    def rayo(d, im):
        d.polygon([(300, 20), (110, 290), (235, 290), (180, 492), (410, 200), (280, 200), (360, 20)], fill=ORO, outline=NEGRO, width=14)
    calco("rayo", rayo)
    def craneo(d, im):
        d.ellipse((96, 50, 416, 350), fill=HUESO); d.rounded_rectangle((166, 300, 346, 430), 24, fill=HUESO)
        for x in (150, 282): d.ellipse((x, 170, x + 82, 262), fill=NEGRO)
        d.polygon([(256, 262), (234, 312), (278, 312)], fill=NEGRO)
        for x in (200, 238, 276, 314): d.line((x, 360, x, 430), fill=NEGRO, width=8)
    calco("craneo", craneo)
    def cumbre(d, im):
        d.ellipse((30, 30, 482, 482), fill=AZUL); d.ellipse((330, 90, 400, 160), fill=ORO)
        d.polygon([(60, 390), (200, 150), (290, 300), (340, 230), (452, 390)], fill="#3a4650")
        d.polygon([(200, 150), (158, 224), (190, 212), (212, 236), (244, 224)], fill=HUESO); d.polygon([(340, 230), (316, 266), (338, 260), (364, 268)], fill=HUESO)
        d.ellipse((30, 30, 482, 482), outline=HUESO, width=14)
    calco("cumbre", cumbre)
    def diana(d, im):
        for r, c in ((226, NEGRO), (206, HUESO), (150, ROJO), (96, HUESO), (44, ROJO)): d.ellipse((256 - r, 256 - r, 256 + r, 256 + r), fill=c)
    calco("diana", diana)
    def balas(d, im):
        for k in range(3):
            x = 116 + k * 100
            d.rounded_rectangle((x, 220, x + 80, 452), 10, fill=ORO, outline=NEGRO, width=8); d.pieslice((x, 80, x + 80, 360), 180, 360, fill="#a35a3a", outline=NEGRO, width=8)
            d.rectangle((x + 4, 424, x + 76, 436), fill=NEGRO)
    calco("tres_balas", balas)
    def huella(d, im):
        d.ellipse((150, 250, 362, 440), fill=NEGRO)
        for x, y in ((70, 180), (168, 90), (276, 90), (374, 180)): d.ellipse((x, y, x + 76, y + 112), fill=NEGRO)
    calco("huella", huella)
    def brujula(d, im):
        d.polygon(estrella((256, 256), 236, 60, 4), fill=NEGRO); d.polygon(estrella((256, 256), 150, 50, 4, -math.pi / 4), fill=ROJO); d.polygon(estrella((256, 256), 196, 40, 4), fill=HUESO)
    calco("rosa_vientos", brujula)
    def galones(d, im):
        for k in range(3):
            y = 120 + k * 100
            d.polygon([(70, y + 110), (256, y), (442, y + 110), (442, y + 170), (256, y + 60), (70, y + 170)], fill=ORO, outline=NEGRO, width=8)
    calco("galones", galones)
    def hoja(d, im):
        d.polygon([(256, 30), (400, 200), (380, 360), (256, 470), (132, 360), (112, 200)], fill=VERDE, outline=NEGRO, width=10)
        d.line((256, 60, 256, 500), fill=HUESO, width=10)
        for k in range(4):
            y = 170 + k * 70
            for s in (-1, 1): d.line((256, y + 40, 256 + s * 92, y - 20), fill=HUESO, width=8)
    calco("hoja", hoja)
    def franja(d, im):
        for k in range(5): d.polygon([(20 + k * 100, 340), (90 + k * 100, 340), (150 + k * 100, 172), (80 + k * 100, 172)], fill=ORO if k % 2 == 0 else NEGRO)
    calco("franja", franja)

if __name__ == "__main__":
    camos(); calcos()
