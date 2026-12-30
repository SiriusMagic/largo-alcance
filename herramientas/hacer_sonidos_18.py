"""Los sonidos de la 0.18.0, hechos con fórmulas: lluvia afuera, lluvia sobre la carpa, la fogata de la base y murmullos de radio.
   python herramientas/hacer_sonidos_18.py"""
import os, wave
import numpy as np
from scipy.signal import butter, sosfilt, lfilter
R = 22050; az = np.random.default_rng(18); DIR = os.path.join(os.path.dirname(__file__), '..', 'sonidos')

def guardar(nombre, s, pico):
    s = s / np.abs(s).max() * pico
    with wave.open(os.path.join(DIR, nombre + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((s * 32767).astype(np.int16).tobytes())
    print(nombre, round(len(s) / R, 2), 's')

def banda(s, a, b, orden=2): return sosfilt(butter(orden, [a / (R / 2), min(b / (R / 2), .99)], 'band', output='sos'), s)
def vuelta(s, n, F):
    """Corta a n muestras cruzando la cola con el principio: el bucle no salta."""
    u = np.linspace(0, 1, F); o = s[:n].copy(); o[:F] = s[:F] * np.sqrt(u) + s[n:n + F] * np.sqrt(1 - u); return o
def gotas(n, cuantas, f0, f1, cae, fuerza):
    s = np.zeros(n + 4000)
    for _ in range(cuantas):
        i = az.integers(0, n); L = int(R * az.uniform(.012, .05)); k = np.arange(L) / R
        f = np.exp(az.uniform(np.log(f0), np.log(f1))); g = az.pareto(2.2) * .4 + .25
        s[i:i + L] += min(g, 3) * np.sin(2 * np.pi * f * k * (1 - 2.0 * k)) * np.exp(-k * cae * az.uniform(.7, 1.5)) * np.minimum(k * 3000, 1)
    s[:4000] += s[n:n + 4000]; return s[:n] * fuerza

N, F = R * 8, R; largo = N + F
ola = lambda f, a, p: 1 + a * np.sin(2 * np.pi * f * np.arange(N) / N + p)          # vueltas enteras: no se nota la costura
# Afuera: siseo ancho y brillante, con ráfagas y gotas que pegan en piedra y hojas
b = az.standard_normal(largo); s = vuelta(banda(b, 900, 9500), N, F) + .55 * vuelta(banda(az.standard_normal(largo), 250, 900), N, F)
guardar('lluvia_fuera', s * ola(2, .10, 0) * ola(5, .06, 1) * .32 + gotas(N, 2600, 1300, 5200, 230, .22), .60)
# Bajo techo: lo de afuera llega apagado, y encima el tamborileo sordo de la lona y alguna gotera
b = vuelta(banda(az.standard_normal(largo), 90, 1100), N, F); lona = gotas(N, 3000, 130, 420, 62, .30) + gotas(N, 500, 420, 900, 85, .20)
guardar('lluvia_dentro', b * ola(2, .10, 0) * .26 + lona + gotas(N, 16, 900, 1700, 38, .30), .62)
# Fogata: rumor grave que respira, siseo y chasquidos de leña, y el viento del valle al fondo
b = vuelta(banda(az.standard_normal(largo), 45, 260), N, F) * ola(3, .25, 0) * ola(11, .16, 2); si = vuelta(banda(az.standard_normal(largo), 2500, 7500), N, F) * ola(7, .4, 1)
viento = vuelta(banda(az.standard_normal(largo), 160, 520), N, F) * ola(1, .55, 4)
ch = np.zeros(N + 3000)
for _ in range(58):
    i = az.integers(0, N); L = int(R * az.uniform(.004, .022)); k = np.arange(L) / R; ch[i:i + L] += min(az.pareto(1.6) * .5 + .15, 3) * az.standard_normal(L) * np.exp(-k * 420)
ch[:3000] += ch[N:]; guardar('fogata', b * .55 + si * .035 + viento * .16 + banda(ch[:N], 500, 8000) * .55, .55)
# Murmullo de radio: sílabas sin palabras, con garganta y formantes, por un parlante chico
for q, (tono, cuantas) in enumerate(((112, 7), (96, 6), (128, 8)), 1):
    t = []
    for c in range(cuantas):
        L = int(R * az.uniform(.09, .19)); k = np.arange(L) / R; f0 = tono * az.uniform(.9, 1.14) * (1 - .12 * c / cuantas + .06 * np.sin(2 * np.pi * 4 * k)); fase = np.cumsum(f0) / R
        g = (2 * (fase % 1) - 1) * .8 + .12 * az.standard_normal(L); v = np.zeros(L)
        for f, an in zip([(560, 1100, 2400), (380, 1900, 2500), (620, 1500, 2500), (430, 900, 2300), (300, 2100, 2800)][az.integers(0, 5)], (90, 130, 180)):
            r = np.exp(-np.pi * an / R); v += lfilter([1 - r], [1, -2 * r * np.cos(2 * np.pi * f / R), r * r], g)
        t.append(v * np.sin(np.pi * np.minimum(k / k[-1], 1)) ** .5); t.append(np.zeros(int(R * az.uniform(.012, .06))))
    v = np.concatenate(t); v /= np.abs(v).max(); v = np.tanh(banda(v, 420, 2900) * 4.0) + .05 * banda(az.standard_normal(len(v)), 600, 3000)
    cl = lambda L: banda(az.standard_normal(int(R * L)), 900, 4000) * np.exp(-np.arange(int(R * L)) / R * 60) * 1.6
    guardar('voz_radio_%d' % q, np.concatenate([cl(.05), v, cl(.09)]), .55)
