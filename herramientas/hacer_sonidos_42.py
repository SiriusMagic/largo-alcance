"""El silbido del misil que cae, hecho con fórmulas.
   python herramientas/hacer_sonidos_42.py"""
import os, wave
import numpy as np
R = 22050; az = np.random.default_rng(42); DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sonidos')

def guardar(nombre, s, pico):
    s = s / np.abs(s).max() * pico
    with wave.open(os.path.join(DIR, nombre + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((s * 32767).astype(np.int16).tobytes())
    print(nombre, round(len(s) / R, 2), 's')

def banda(s, a, b):
    """Filtra en círculo: el final empalma con el principio"""
    f = np.fft.rfftfreq(len(s), 1 / R); f[0] = 1e-6
    return np.fft.irfft(np.fft.rfft(s) / np.sqrt((1 + (a / f) ** 4) * (1 + (f / b) ** 4)), len(s))

# 2,6 segundos: crece, y el tono baja al acercarse
T = 2.6; n = int(R * T); t = np.arange(n) / R; u = t / T
f = 1500 - 820 * u ** 1.6; fase = 2 * np.pi * np.cumsum(f) / R
s = .45 * np.sin(fase) + .18 * np.sin(2.01 * fase) + 1.3 * banda(az.standard_normal(n), 500, 2600) * (.4 + .6 * u)
s *= (.06 + .94 * u ** 2.2) * np.minimum(1, (T - t) / .02)
guardar('silbido', s, .75)
