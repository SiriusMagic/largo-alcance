#!/usr/bin/env python3
"""Hace el mapa del mundo en grises de OPERACIONES y sus líneas de costa y fronteras.

Parte de Natural Earth (naturalearthdata.com), que es de dominio público y no pide crédito:
  NE1_50M_SR_W.tif                                 color del suelo con relieve y agua
  ne_50m_coastline.geojson, ne_50m_admin_0_boundary_lines_land.geojson, ne_50m_lakes.geojson

  python3 -I herramientas/hacer_mapa_mundo.py CARPETA_CON_ESO CARPETA_DEL_JUEGO
"""
import json, os, struct, sys
import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
de, a = sys.argv[1], sys.argv[2]
ANCHO, ALTO = 2048, 1024


def buscar(nombre):
    for raiz, _, archivos in os.walk(de):
        if nombre in archivos:
            return os.path.join(raiz, nombre)
    sys.exit("Falta " + nombre)


entero = Image.open(buscar("NE1_50M_SR_W.tif")).convert("RGB")
lo = hi = None


def en_grises(im):
    """Mar casi negro, desierto claro y bosque oscuro."""
    global lo, hi
    c = np.asarray(im).astype(np.float32) / 255.0
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    agua = np.clip((b - r - 0.02) / 0.05, 0, 1)
    luz = 0.45 * r + 0.35 * g + 0.20 * b
    luz = luz - 0.9 * np.clip(g - r, 0, 1) - 0.25 * np.clip(g - b, 0, 1)
    if lo is None:
        lo, hi = np.percentile(luz[agua < 0.5], [3, 98])
    tierra = 0.13 + 0.62 * np.clip((luz - lo) / (hi - lo), 0, 1.1) ** 1.7
    mar = 0.055 + 0.035 * np.clip((luz - 0.5) * 2, 0, 1)
    gris = tierra * (1 - agua) + mar * agua
    return np.clip(np.stack([gris * 0.965, gris * 0.99, gris * 1.02 + 0.006], -1), 0, 1)


def guardar(rgb, nombre):
    Image.fromarray((rgb * 255 + 0.5).astype(np.uint8)).save(os.path.join(a, "fondos", nombre), quality=90, method=6)


guardar(en_grises(entero.resize((ANCHO, ALTO), Image.LANCZOS)), "mapa_mundo.webp")
# Los dos sectores donde se juega, con más detalle, para cuando se acerca. Los bordes se funden con el grande.
# Las mismas medidas están en juego/mapa_mundo.gd (DETALLES): oeste, norte, este, sur
for nombre, o, n, e, s in (("mapa_afganistan.webp", 50, 46, 86, 22), ("mapa_amazonas.webp", -80, 10, -44, -14)):
    k = entero.width / 360.0
    rgb = en_grises(entero.crop((round((o + 180) * k), round((90 - n) * k), round((e + 180) * k), round((90 - s) * k))))
    alto, ancho = rgb.shape[:2]
    y, x = np.mgrid[0:alto, 0:ancho]
    borde = np.minimum(np.minimum(x, ancho - 1 - x), np.minimum(y, alto - 1 - y)) / (alto * 0.16)
    alfa = np.clip(borde, 0, 1)[..., None]
    guardar(np.concatenate([rgb, alfa * alfa * (3 - 2 * alfa)], -1), nombre)


# --- Las líneas: se dibujan aparte, para que sigan finas al acercar ---
def simplificar(p, tol):
    """Douglas y Peucker."""
    if len(p) < 3:
        return p
    queda = np.zeros(len(p), bool)
    queda[0] = queda[-1] = True
    pila = [(0, len(p) - 1)]
    p = np.asarray(p, np.float64)
    while pila:
        i, j = pila.pop()
        if j <= i + 1:
            continue
        d = p[j] - p[i]
        n = np.hypot(*d)
        q = p[i + 1:j] - p[i]
        lejos = np.abs(d[0] * q[:, 1] - d[1] * q[:, 0]) / n if n > 1e-9 else np.hypot(q[:, 0], q[:, 1])
        k = int(np.argmax(lejos))
        if lejos[k] > tol:
            queda[i + 1 + k] = True
            pila += [(i, i + 1 + k), (i + 1 + k, j)]
    return p[queda]


def lineas(x):
    if isinstance(x[0][0], (int, float)):
        yield x
    else:
        for y in x:
            yield from lineas(y)


grupos = []
for archivo, tol in (("ne_50m_coastline.geojson", 0.035), ("ne_50m_admin_0_boundary_lines_land.geojson", 0.03)):
    puntos = []
    for f in json.load(open(buscar(archivo)))["features"]:
        for l in lineas(f["geometry"]["coordinates"]):
            l = np.asarray([q[:2] for q in l])
            if np.ptp(l[:, 0]) + np.ptp(l[:, 1]) < 0.35:
                continue                      # islotes que no se verían
            s = simplificar(l, tol)
            for p, q in zip(s[:-1], s[1:]):
                puntos += [p, q]
    v = np.asarray(puntos)
    grupos.append(np.stack([(v[:, 0] + 180) / 360, (90 - v[:, 1]) / 180], -1).astype("<f4"))
with open(os.path.join(a, "fondos", "mapa_lineas.bin"), "wb") as f:
    for v in grupos:
        f.write(struct.pack("<i", len(v)) + v.tobytes())
print([len(v) // 2 for v in grupos], "tramos")
