"""Los sonidos de la 0.41.0, hechos con fórmulas: el motor de la moto y el zumbido de los drones. Los dos se repiten sin corte.
   python herramientas/hacer_sonidos_41.py"""
import os, wave
import numpy as np
R = 22050; az = np.random.default_rng(41); DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sonidos')

def guardar(nombre, s, pico):
    s = s / np.abs(s).max() * pico
    with wave.open(os.path.join(DIR, nombre + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((s * 32767).astype(np.int16).tobytes())
    print(nombre, round(len(s) / R, 2), 's')

def banda(s, a, b):
    """Filtra en círculo: el final empalma con el principio"""
    f = np.fft.rfftfreq(len(s), 1 / R); f[0] = 1e-6
    return np.fft.irfft(np.fft.rfft(s) / np.sqrt((1 + (a / f) ** 4) * (1 + (f / b) ** 4)), len(s))

# Un cilindro: una explosión cada dos vueltas, con el escape que resuena y las aletas que cantan. 46 por segundo
T = 2.0; n = int(R * T); veces = 92; s = np.zeros(n)
for k in range(veces):
    i = int((k + az.uniform(-.03, .03)) * n / veces); L = int(R * .045); q = np.arange(L) / R
    golpe = np.exp(-q * 95) * np.sin(2 * np.pi * (150 + az.uniform(-6, 6)) * q) + .55 * np.exp(-q * 170) * np.sin(2 * np.pi * 395 * q) + .30 * np.exp(-q * 260) * az.standard_normal(L)
    s[(i + np.arange(L)) % n] += golpe * az.uniform(.82, 1.0)
t = np.arange(n) / R
s += .05 * banda(az.standard_normal(n), 1400, 4200) + .05 * np.sin(2 * np.pi * 920 * t) * (1 + .5 * np.sin(2 * np.pi * 46 * t))
guardar('moto', banda(s, 70, 3600), .7)
# Cuatro hélices casi iguales: el batido entre ellas es lo que se reconoce
T = 2.0; n = int(R * T); t = np.arange(n) / R; s = np.zeros(n)
for f0 in (182.0, 184.5, 187.0, 190.5):
    fase = az.uniform(0, 6.28)
    for h, a in ((1, .50), (2, 1.0), (3, .45), (4, .60), (6, .30), (8, .18), (11, .08)):
        s += a * np.sin(2 * np.pi * f0 * h * t + fase * h)
s *= 1 + .12 * np.sin(2 * np.pi * 3.5 * t)
guardar('dron', banda(s, 160, 5200) + .9 * banda(az.standard_normal(n), 900, 4200), .6)
