"""Los sonidos de la 0.32.0, hechos con fórmulas: zambullirse, una brazada, el vidrio que se rompe y el agua por encima de la cabeza.
   python herramientas/hacer_sonidos_32.py"""
import os, wave
import numpy as np
R = 22050; az = np.random.default_rng(32); DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sonidos')

def guardar(nombre, s, pico):
    s = s / np.abs(s).max() * pico
    with wave.open(os.path.join(DIR, nombre + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((s * 32767).astype(np.int16).tobytes())
    print(nombre, round(len(s) / R, 2), 's')

def banda(s, a, b):
    f = np.fft.rfftfreq(len(s), 1 / R); f[0] = 1e-6
    return np.fft.irfft(np.fft.rfft(s) / np.sqrt((1 + (a / f) ** 4) * (1 + (f / b) ** 4)), len(s))

def burbujas(n, cuantas, desde, hasta, grave, agudo):
    """Cada burbuja es un tono corto que sube un poco"""
    s = np.zeros(n + R)
    for _ in range(cuantas):
        i = int(az.uniform(desde, hasta) * R); L = int(R * az.uniform(.02, .07)); k = np.arange(L) / R
        f = az.uniform(grave, agudo); fase = 2 * np.pi * (f * k + f * 2.2 * k ** 2)
        s[i:i + L] += az.uniform(.15, .8) * np.sin(fase) * np.exp(-k * az.uniform(40, 90)) * np.minimum(1, k * 900)
    return s[:n]

# Zambullirse: el golpe grave del agua que se cierra, la espuma y las burbujas que quedan
n = int(R * 1.15); t = np.arange(n) / R
golpe = banda(az.standard_normal(n), 90, 520) * np.exp(-t * 9) * np.minimum(1, t * 60) * 1.8
espuma = banda(az.standard_normal(n), 900, 5200) * np.exp(-((t - .10) / .11) ** 2) * .9 + banda(az.standard_normal(n), 600, 2600) * np.exp(-t * 5) * .35 * np.minimum(1, t * 20)
guardar('zambullida', golpe + espuma + burbujas(n, 46, .12, .95, 320, 1100) * .55, .62)
# Una brazada: el agua que se aparta despacio
n = int(R * .8); t = np.arange(n) / R
suave = banda(az.standard_normal(n), 350, 2300) * np.exp(-((t - .26) / .16) ** 2)
guardar('brazada', suave + burbujas(n, 16, .2, .65, 500, 1500) * .4, .5)
# El vidrio grande que se quiebra: el golpe seco y la lluvia de pedazos
n = int(R * 1.5); s = np.zeros(n + R)
for _ in range(150):
    i = int(min(abs(az.normal(.02, .30)), 1.2) * R); L = int(R * az.uniform(.02, .16)); k = np.arange(L) / R
    f = az.uniform(2200, 8600); s[i:i + L] += az.uniform(.05, .7) * (np.sin(2 * np.pi * f * k) + .5 * np.sin(2 * np.pi * f * 1.47 * k)) * np.exp(-k * az.uniform(30, 120))
t = np.arange(n) / R
guardar('vidrio_roto', s[:n] * .6 + banda(az.standard_normal(n), 1500, 9000) * np.exp(-t * 34) * 2.2 + banda(az.standard_normal(n), 250, 1200) * np.exp(-t * 45), .66)
