"""Los sonidos de la 0.20.0, hechos con fórmulas: pisar vidrio y cascajo, el combate a lo lejos y la luz que se corta.
   python herramientas/hacer_sonidos_20.py"""
import os, wave
import numpy as np
from scipy.signal import butter, sosfilt
R = 22050; az = np.random.default_rng(20); DIR = os.path.join(os.path.dirname(__file__), '..', 'sonidos')

def guardar(nombre, s, pico):
    s = s / np.abs(s).max() * pico
    with wave.open(os.path.join(DIR, nombre + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((s * 32767).astype(np.int16).tobytes())
    print(nombre, round(len(s) / R, 2), 's')

def banda(s, a, b, orden=2): return sosfilt(butter(orden, [a / (R / 2), min(b / (R / 2), .99)], 'band', output='sos'), s)

# Vidrio: muchos trocitos que suenan agudos y se apagan enseguida, sobre un crujido
n = int(R * .42); s = np.zeros(n + 6000)
for _ in range(46):
    i = int(abs(az.normal(.05, .07)) * R) % n; L = int(R * az.uniform(.02, .11)); k = np.arange(L) / R
    f = az.uniform(2600, 8200); s[i:i + L] += az.uniform(.1, .9) * (np.sin(2 * np.pi * f * k) + .5 * np.sin(2 * np.pi * f * 1.53 * k)) * np.exp(-k * az.uniform(45, 150))
t = np.arange(n) / R
guardar('cristal', s[:n] * .7 + banda(az.standard_normal(n), 1800, 9000) * np.exp(-t * 26) * 1.1, .62)
# Cascajo: piedras que ruedan bajo la bota
s = np.zeros(n + 3000)
for _ in range(34):
    i = int(abs(az.normal(.06, .08)) * R) % n; L = int(R * az.uniform(.008, .035)); k = np.arange(L) / R
    s[i:i + L] += az.uniform(.2, 1.0) * az.standard_normal(L) * np.exp(-k * az.uniform(120, 300))
guardar('cascajo', banda(s[:n], 380, 3400) + banda(az.standard_normal(n), 200, 1400) * np.exp(-t * 20) * .5, .62)
# El combate a lo lejos: ráfagas y golpes graves que el valle devuelve, en bucle
N = R * 14; s = np.zeros(N + R * 3)
def tiro(i, g, corte):
    L = int(R * .5); k = np.arange(L) / R; x = banda(az.standard_normal(L), 70, corte) * np.exp(-k * 16)
    for eco, baja in ((0, 1), (.19, .45), (.43, .28), (.81, .15)):
        j = i + int(eco * R); s[j:j + L] += x * g * baja
for _ in range(9):
    i = az.integers(0, N); cada = az.uniform(.09, .14); g = az.uniform(.35, 1.0); corte = az.uniform(420, 900)
    for q in range(az.integers(3, 9)): tiro(int(i + q * cada * R) % N, g * az.uniform(.8, 1.1), corte)
for _ in range(14): tiro(az.integers(0, N), az.uniform(.3, .8), 1100)
for _ in range(4):
    i = az.integers(0, N); L = R * 2; k = np.arange(L) / R; s[i:i + L] += banda(az.standard_normal(L), 28, 130) * np.exp(-k * 2.6) * 2.6
s[:R * 3] += s[N:]; guardar('combate_lejos', s[:N], .5)
# La luz que se corta: el zumbido de los tubos cae y queda el chasquido
n = int(R * 1.3); k = np.arange(n) / R; f = 120 * np.exp(-k * 1.6); z = np.sin(2 * np.pi * np.cumsum(f) / R)
s = np.tanh(z * 3) * np.exp(-k * 2.4) * .5; L = int(R * .06); s[:L] += az.standard_normal(L) * np.exp(-np.arange(L) / R * 90) * 1.4
guardar('apagon', s, .55)
