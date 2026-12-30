"""Sonidos de animales, insectos, selva y explosión, por fórmula. Va aparte para no cambiar los demás.
Uso: python3 herramientas/hacer_sonidos_vivos.py"""
import wave
from pathlib import Path
import numpy as np

F = 22050
az = np.random.default_rng(31)
DEST = Path(__file__).resolve().parent.parent / "sonidos"


def t(seg):
    return np.arange(int(F * seg)) / F


def banda(x, bajo, alto):
    """Deja pasar solo esas frecuencias. Sirve para repetir sin costura."""
    e = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / F)
    e *= np.exp(-((np.clip(f - alto, 0, None) / (alto * .25)) ** 2)) * np.exp(-((np.clip(bajo - f, 0, None) / (bajo * .25 + 1)) ** 2))
    return np.fft.irfft(e, len(x))


def guardar(nombre, x, pico=0.8, repite=False):
    x = x / np.abs(x).max() * pico
    if not repite:
        n = min(len(x) // 4, int(F * 0.02))
        x[-n:] *= np.linspace(1, 0, n)
    with wave.open(str(DEST / f"{nombre}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(F)
        w.writeframes((x * 32767).astype("<i2").tobytes())


# Explosión: golpe seco, bola grave y cascotes
s = t(3.0)
r = az.normal(size=len(s))
x = r * np.exp(-s * 26) * 1.5 + banda(r, 20, 160) * np.exp(-s * 2.6) * 9 + np.sin(2 * np.pi * (38 * s + 6 * (1 - np.exp(-s * 9)))) * np.exp(-s * 4) * 1.6
for i in range(26):
    k = az.uniform(0.25, 1.9)
    x += banda(r, 700, 3000) * np.exp(-np.clip(s - k, 0, None) * 60) * (s > k) * az.uniform(.1, .5) * np.exp(-k)
guardar("explosion", np.tanh(x), 0.95)

# Ladrido: dos golpes de garganta
s = t(0.75)
x = np.zeros_like(s)
for k, a in ((0.0, 1.0), (0.34, .85)):
    u = np.clip(s - k, 0, None)
    f = 420 * np.exp(-u * 6) + 210
    voz = np.sign(np.sin(2 * np.pi * np.cumsum(f) / F)) * .6 + az.normal(size=len(s)) * .5
    x += voz * (1 - np.exp(-u * 180)) * np.exp(-u * 17) * (s >= k) * a
guardar("ladrido", banda(x, 260, 2300), 0.8)

# Balido de cabra: voz que tiembla
s = t(0.9)
f = 470 + 18 * np.sin(2 * np.pi * 11 * s) - 60 * s
v = sum(np.sin(2 * np.pi * np.cumsum(f) / F * n) / n for n in range(1, 9))
guardar("balido", banda(v, 500, 3000) * (.55 + .45 * np.sin(2 * np.pi * 11 * s)) * np.sin(np.pi * s / .9) ** .5, 0.5)

# Aves que levantan vuelo: aleteo de muchas y graznidos
s = t(2.2)
aleteo = np.zeros_like(s)
for i in range(9):
    f = az.uniform(8, 12)
    aleteo += np.clip(np.sin(2 * np.pi * f * s + az.uniform(0, 6)), 0, 1) ** 4
x = banda(az.normal(size=len(s)), 300, 1800) * aleteo * np.exp(-s * 1.3) * 1.2
for i in range(6):
    k = az.uniform(0.05, 1.5)
    u = np.clip(s - k, 0, None)
    f = az.uniform(620, 860) * (1 - .25 * u / .25)
    x += banda(np.sign(np.sin(2 * np.pi * np.cumsum(f) / F)) + az.normal(size=len(s)) * .6, 700, 3200) * np.sin(np.pi * np.clip(u / .24, 0, 1)) * .55
guardar("aves", x, 0.6)

# Moscas: 2 segundos que se repiten
s = t(2.0)
x = np.zeros_like(s)
for f, m, a in ((180, 1.0, 1), (205, 1.5, .8), (166, 2.0, .7)):
    fase = 2 * np.pi * f * s + 5 * np.sin(2 * np.pi * m * s)
    x += (np.sin(fase) + .5 * np.sin(2 * fase) + .3 * np.sin(3 * fase)) * (.5 + .5 * np.sin(2 * np.pi * m * s + f)) * a
guardar("moscas", x, 0.5, True)

# Grillos: 4 segundos que se repiten
s = t(4.0)
x = np.zeros_like(s)
for f, ritmo, a in ((4200, 2.0, 1), (4550, 2.5, .6), (3900, 1.5, .5)):
    pulso = np.clip(np.sin(2 * np.pi * 30 * s), 0, 1) * (np.sin(2 * np.pi * ritmo * s + f) > .1)
    x += np.sin(2 * np.pi * f * s) * pulso * a
guardar("grillos", x, 0.35, True)

# Selva: 8 segundos que se repiten: insectos, hojas y pájaros
s = t(8.0)
x = banda(az.normal(size=len(s)), 3800, 5600) * (.35 + .15 * np.sin(2 * np.pi * .25 * s)) + banda(az.normal(size=len(s)), 200, 900) * .35
for k in (0.7, 1.9, 3.4, 4.1, 5.6, 6.8):
    u = np.clip(s - k, 0, None)
    f0 = az.uniform(1500, 2600)
    for j in range(az.integers(2, 5)):
        w = np.clip(u - j * .16, 0, None)
        x += np.sin(2 * np.pi * (f0 * w + az.uniform(-900, 1600) * w ** 2)) * np.sin(np.pi * np.clip(w / .12, 0, 1)) * az.uniform(.25, .6)
guardar("selva", x, 0.45, True)

# Ranas: 9 segundos que se repiten. Tres voces que se contestan: dos croan a golpes y una silba corto
s = t(9.0)
x = np.zeros_like(s)
for k, f0, golpes, ritmo, a in ((0.4, 780, 7, 21, 1.0), (1.5, 640, 9, 18, .85), (2.7, 780, 6, 21, .9), (4.2, 640, 10, 18, .8), (5.3, 830, 7, 23, .95), (6.6, 640, 8, 18, .8), (7.5, 780, 7, 21, 1.0)):
    for g in range(golpes):
        u = np.clip(s - k - g / ritmo, 0, None)
        dentro = (u > 0) & (u < 1 / ritmo)
        voz = np.sin(2 * np.pi * f0 * u) + .6 * np.sin(2 * np.pi * f0 * 2.02 * u) + .3 * np.sin(2 * np.pi * f0 * 3.1 * u)
        x += voz * np.exp(-u * 62) * (1 - np.exp(-u * 900)) * dentro * a * (.6 + .4 * np.sin(np.pi * (g + .5) / golpes))
for k in (0.9, 2.2, 3.6, 5.0, 6.1, 7.1, 8.3):
    u = np.clip(s - k, 0, None)
    x += np.sin(2 * np.pi * (2350 * u + 1500 * u ** 2)) * np.sin(np.pi * np.clip(u / .11, 0, 1)) * .30
guardar("ranas", x, 0.5, True)

# Guacamayos: gritos roncos que se pisan
s = t(2.4)
x = np.zeros_like(s)
for i in range(7):
    k = az.uniform(0.0, 1.8)
    u = np.clip(s - k, 0, None)
    dura = az.uniform(.22, .42)
    f = az.uniform(640, 820) * (1 + .22 * np.sin(np.pi * np.clip(u / dura, 0, 1)) + .05 * np.sin(2 * np.pi * 55 * u))
    fase = 2 * np.pi * np.cumsum(f) / F
    voz = sum(np.sin(fase * n) / n ** .6 for n in range(1, 7)) + az.normal(size=len(s)) * 1.3
    x += banda(voz, 900, 4200) * np.sin(np.pi * np.clip(u / dura, 0, 1)) ** .7 * (u > 0) * az.uniform(.5, 1)
aleteo = sum(np.clip(np.sin(2 * np.pi * az.uniform(5, 8) * s + az.uniform(0, 6)), 0, 1) ** 4 for i in range(6))
x += banda(az.normal(size=len(s)), 200, 1300) * aleteo * np.exp(-s * 1.4) * 1.2
guardar("guacamayos", x, 0.6)
