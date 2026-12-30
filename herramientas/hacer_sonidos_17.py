"""Los sonidos de la 0.17.0, también por fórmula: la bengala y los gestos de comer, beber, curarse y tender la cama.
Uso: python3 herramientas/hacer_sonidos_17.py"""
import wave
from pathlib import Path
import numpy as np

F = 44100
az = np.random.default_rng(17)
DEST = Path(__file__).resolve().parent.parent / "sonidos"


def t(seg):
    return np.arange(int(F * seg)) / F


def ruido(seg):
    return az.normal(size=int(F * seg))


def banda(x, bajo, alto):
    """Deja solo lo que está entre esas dos frecuencias."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / F)
    X *= 1 / (1 + (bajo / np.maximum(f, 1)) ** 4) / (1 + (f / alto) ** 4)
    return np.fft.irfft(X, len(x))


def campana(s, centro, ancho):
    return np.exp(-(((s - centro) / ancho) ** 2))


def guardar(nombre, x, pico=0.85):
    x = x / np.abs(x).max() * pico
    n = int(F * 0.012)
    x[:80] *= np.linspace(0, 1, 80)
    x[-n:] *= np.linspace(1, 0, n)
    with wave.open(str(DEST / f"{nombre}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(F)
        w.writeframes((x * 32767).astype("<i2").tobytes())


# Bengala: el golpe de salida, el silbido que sube y el chasquido al encenderse
s = t(3.0)
x = 2.2 * banda(ruido(3.0), 60, 700) * np.exp(-s * 16)
x += 0.55 * banda(ruido(3.0), 900, 4200) * np.clip(s / 0.1, 0, 1) * np.exp(-s * 1.5) * (0.7 + 0.3 * np.sin(2 * np.pi * 23 * s))
x += 0.10 * np.sin(2 * np.pi * (700 * s + 260 * s ** 1.6)) * np.exp(-s * 1.9)
k = np.clip(s - 2.05, 0, None)
x += 1.3 * banda(ruido(3.0), 300, 3000) * (s > 2.05) * np.exp(-k * 13)
guardar("bengala", x)

# Lata: la anilla salta y la tapa se despega
s = t(1.25)
x = 1.4 * np.sin(2 * np.pi * 3100 * s) * np.exp(-np.clip(s - 0.10, 0, None) * 70) * (s > 0.10)
x += banda(ruido(1.25), 1500, 8000) * (campana(s, 0.11, 0.015) * 1.6 + campana(s, 0.62, 0.22) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 46 * s))))
x += 0.7 * sum(np.sin(2 * np.pi * f * s) for f in (1870, 2790, 4210)) * np.exp(-np.clip(s - 0.95, 0, None) * 26) * (s > 0.95) * 0.4
guardar("lata", x, 0.7)

# Masticar: tres bocados apagados
s = t(1.3)
guardar("masticar", banda(ruido(1.3), 180, 1500) * sum(campana(s, c, 0.055) for c in (0.16, 0.56, 0.95)) + 0.5 * banda(ruido(1.3), 1500, 3800) * sum(campana(s, c + 0.04, 0.025) for c in (0.16, 0.56, 0.95)), 0.55)

# Cuchara contra la lata
s = t(0.45)
guardar("cuchara", sum(a * np.sin(2 * np.pi * f * s) * np.exp(-s * d) for f, a, d in ((2380, 1, 24), (3720, 0.7, 32), (5610, 0.4, 44))) + 0.5 * ruido(0.45) * np.exp(-s * 160), 0.45)

# Tapa de rosca
s = t(0.7)
x = banda(ruido(0.7), 1200, 6000) * sum(campana(s, c, 0.028) for c in (0.08, 0.20, 0.32, 0.43)) + 1.6 * banda(ruido(0.7), 500, 5000) * campana(s, 0.56, 0.02)
guardar("tapa", x, 0.55)

# Tragar: tres tragos
s = t(1.5)
x = np.zeros_like(s)
for c in (0.18, 0.66, 1.14):
    k = np.clip(s - c, 0, None)
    x += np.sin(2 * np.pi * (170 * k + 520 * k ** 2)) * campana(s, c + 0.09, 0.055)
    x += 0.35 * banda(ruido(1.5), 500, 2200) * campana(s, c + 0.03, 0.03)
guardar("tragar", x, 0.6)

# Pastilla: el aluminio que cruje y cede
s = t(0.6)
guardar("blister", banda(ruido(0.6), 2500, 11000) * (0.7 * campana(s, 0.10, 0.03) + 0.5 * campana(s, 0.19, 0.02)) + 1.6 * banda(ruido(0.6), 900, 6000) * campana(s, 0.32, 0.010), 0.55)

# Venda: tela que se desenrolla en tres vueltas
s = t(1.6)
guardar("venda", banda(ruido(1.6), 900, 5200) * sum(campana(s, c, 0.13) for c in (0.25, 0.75, 1.25)) * (0.75 + 0.25 * np.sin(2 * np.pi * 31 * s)), 0.5)

# Tender el colchón: la lona cae y se estira
s = t(1.8)
guardar("tender", 1.5 * banda(ruido(1.8), 70, 520) * campana(s, 0.35, 0.10) + banda(ruido(1.8), 500, 3600) * (0.6 * campana(s, 0.40, 0.16) + 0.7 * campana(s, 1.05, 0.28)), 0.6)

# Inyectable: el clic y el émbolo
s = t(0.7)
guardar("inyectar", 1.2 * np.sin(2 * np.pi * 1900 * s) * np.exp(-np.clip(s - 0.08, 0, None) * 120) * (s > 0.08) + banda(ruido(0.7), 2500, 9000) * (campana(s, 0.08, 0.008) + 0.35 * campana(s, 0.32, 0.12)), 0.5)

# Radio: el clic al abrir el canal, un soplido corto y el clic al cerrarlo
s = t(0.34)
x = banda(ruido(0.34), 700, 3200) * (0.5 * (s > 0.03) * (s < 0.25))
x += 1.8 * banda(ruido(0.34), 1200, 6000) * (campana(s, 0.02, 0.004) + campana(s, 0.26, 0.005))
guardar("clic_radio", x, 0.5)
