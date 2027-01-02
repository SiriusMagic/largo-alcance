"""Los sonidos de la 0.40.0, hechos con fórmulas: el viento de la caída (da la vuelta sin corte), la vela que se abre y la tela al tocar suelo.
   python herramientas/hacer_sonidos_40.py"""
import os, wave
import numpy as np
R = 22050; az = np.random.default_rng(40); DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sonidos')

def guardar(nombre, s, pico):
    s = s / np.abs(s).max() * pico
    with wave.open(os.path.join(DIR, nombre + '.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((s * 32767).astype(np.int16).tobytes())
    print(nombre, round(len(s) / R, 2), 's')

def banda(s, a, b):
    f = np.fft.rfftfreq(len(s), 1 / R); f[0] = 1e-6
    return np.fft.irfft(np.fft.rfft(s) / np.sqrt((1 + (a / f) ** 4) * (1 + (f / b) ** 4)), len(s))

# El viento: filtrado en círculo, así el final pega con el principio. Las ráfagas también dan vueltas enteras
n = R * 4; t = np.arange(n) / n * 2 * np.pi
ronco = banda(az.standard_normal(n), 70, 420) * (1 + .22 * np.sin(3 * t) + .12 * np.sin(7 * t + 1))
silba = banda(az.standard_normal(n), 700, 2600) * (1 + .35 * np.sin(5 * t + 2) + .2 * np.sin(11 * t))
tela = banda(az.standard_normal(n), 180, 900) * (.5 + .5 * np.sin(92 * t)) ** 3
guardar('viento_caida', ronco / ronco.std() + silba / silba.std() * .38 + tela / tela.std() * .22, .6)
# La vela: el roce de las cuerdas que salen, el golpe de la tela y el temblor que queda
n = int(R * 1.9); t = np.arange(n) / R
sale = banda(az.standard_normal(n), 900, 5200) * np.exp(-((t - .28) / .17) ** 2) * .7
pum = banda(az.standard_normal(n), 60, 620) * np.exp(-np.maximum(0, t - .55) * 6.5) * (t > .55) * 2.6
tiembla = banda(az.standard_normal(n), 220, 1500) * np.exp(-np.maximum(0, t - .6) * 3.2) * (t > .6) * (.5 + .5 * np.sin(2 * np.pi * 17 * t)) ** 2
guardar('vela_abre', sale + pum + tiembla, .7)
# La tela que cae al suelo
n = int(R * 1.3); t = np.arange(n) / R
guardar('vela_cae', banda(az.standard_normal(n), 300, 2600) * (np.exp(-((t - .2) / .12) ** 2) + .5 * np.exp(-((t - .62) / .22) ** 2)), .4)
