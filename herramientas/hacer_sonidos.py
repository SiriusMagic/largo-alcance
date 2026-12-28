"""Crea todos los sonidos del juego por fórmula. Así son propios y no dependen de nadie.
Uso: python3 herramientas/hacer_sonidos.py"""
import wave
from pathlib import Path
import numpy as np

F = 44100
az = np.random.default_rng(7)
DEST = Path(__file__).resolve().parent.parent / "sonidos"


def t(seg):
    return np.arange(int(F * seg)) / F


def grave(x, corte):
    """Filtro pasa bajos de un polo."""
    a = 1 - np.exp(-2 * np.pi * corte / F)
    y = np.empty_like(x)
    v = 0.0
    for i, s in enumerate(x):
        v += a * (s - v)
        y[i] = v
    return y


def guardar(nombre, x, pico=0.9):
    x = x / np.abs(x).max() * pico
    n = min(len(x) // 4, int(F * 0.01))
    if nombre not in ("ambiente", "lluvia"):
        x[-n:] *= np.linspace(1, 0, n)
    with wave.open(str(DEST / f"{nombre}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(F)
        w.writeframes((x * 32767).astype("<i2").tobytes())


# Disparo: chasquido, golpe grave y eco que rueda por el valle
s = t(2.8)
r = az.normal(size=len(s))
tiro = r * np.exp(-s * 55) + 1.6 * grave(r, 420) * np.exp(-s * 11) * 4
tiro += 1.2 * np.sin(2 * np.pi * (48 * s + 5 * (1 - np.exp(-s * 18)))) * np.exp(-s * 9)
cola = grave(az.normal(size=len(s)), 260) * 5
for retardo, fuerza in ((0.38, 0.42), (0.83, 0.30), (1.35, 0.18)):
    k = np.clip(s - retardo, 0, None)
    tiro += cola * fuerza * (1 - np.exp(-k * 25)) * np.exp(-k * 4.5) * (s > retardo)
guardar("disparo", np.tanh(tiro * 1.1))

# Acero: parciales que no son armónicos, como una placa colgada
s = t(2.2)
acero = sum(a * np.sin(2 * np.pi * f * s) * np.exp(-s * d) for f, a, d in
            ((742, 1, 2.2), (1187, .8, 3), (1963, .7, 4), (2871, .5, 6), (4120, .35, 9), (5533, .2, 14)))
guardar("acero", acero + az.normal(size=len(s)) * np.exp(-s * 220) * 1.2)

s = t(0.05)
guardar("clic", (np.sin(2 * np.pi * 2600 * s) + az.normal(size=len(s))) * np.exp(-s * 190), 0.6)

s = t(0.42)
pitido = np.sin(2 * np.pi * 1950 * s) * (s < 0.05) + np.sin(2 * np.pi * 2600 * s) * ((s > 0.34) & (s < 0.41))
guardar("laser", pitido, 0.5)

s = t(0.75)
cerrojo = np.zeros_like(s)
for cuando, f in ((0.0, 1500), (0.16, 900), (0.42, 1100), (0.56, 1900)):
    k = np.clip(s - cuando, 0, None)
    cerrojo += (s >= cuando) * (np.sin(2 * np.pi * f * k) + 1.5 * az.normal(size=len(s))) * np.exp(-k * 75)
guardar("cerrojo", cerrojo, 0.7)

s = t(0.5)
guardar("polvo", grave(az.normal(size=len(s)), 500) * np.exp(-s * 12))
s = t(0.16)
guardar("paso", grave(az.normal(size=len(s)), 900) * np.exp(-s * 34) * (1 - np.exp(-s * 300)), 0.6)

# Aire del valle: ruido grave que sube y baja; empieza y termina igual para repetirse sin corte
s = t(12)
base = grave(grave(az.normal(size=len(s) + F), 480), 700)
union = np.linspace(0, 1, F)
aire = base[:len(s)].copy()
aire[:F] = base[:F] * np.sqrt(union) + base[len(s):] * np.sqrt(1 - union)
guardar("ambiente", aire * (1 + 0.5 * np.sin(2 * np.pi * s / 6)), 0.6)

# Recarga: sale el cargador, entra el nuevo y corre el cerrojo
s = t(2.2)
recarga = np.zeros_like(s)
for cuando, f, fuerza in ((0.05, 700, .6), (0.30, 420, .8), (1.05, 520, 1), (1.22, 1300, .7), (1.70, 1000, .9), (1.92, 1700, 1)):
    k = np.clip(s - cuando, 0, None)
    recarga += (s >= cuando) * fuerza * (np.sin(2 * np.pi * f * k) + 1.3 * az.normal(size=len(s))) * np.exp(-k * 60)
guardar("recarga", recarga, 0.7)

s = t(0.09)
guardar("vacio", (np.sin(2 * np.pi * 1200 * s) + .8 * az.normal(size=len(s))) * np.exp(-s * 90), 0.6)

# Lluvia ligera: siseo suave y gotas sueltas. Empieza y termina igual, para repetirse sin corte
s = t(10)
siseo = az.normal(size=len(s) + F)
siseo = siseo - grave(siseo, 2200)
lluvia = siseo[:len(s)].copy()
lluvia[:F] = siseo[:F] * np.sqrt(union) + siseo[len(s):] * np.sqrt(1 - union)
lluvia *= 0.35
for cuando in az.uniform(0.1, 9.8, 420):
    n = int(cuando * F)
    k = np.arange(int(F * 0.02)) / F
    lluvia[n:n + len(k)] += az.uniform(.4, 1.6) * np.sin(2 * np.pi * az.uniform(1400, 4200) * k) * np.exp(-k * 320)
guardar("lluvia", lluvia, 0.6)

# Alerta: dos golpes graves de aviso
s = t(0.7)
alerta = np.zeros(len(s))
for cuando in (0.0, 0.22):
    q = np.clip(s - cuando, 0, None)
    alerta += (s >= cuando) * np.sin(2 * np.pi * (150 - 60 * q) * q) * np.exp(-q * 11)
guardar("alerta", np.tanh(alerta * 2), 0.8)

# Bala que pasa cerca: chasquido seco y silbido que baja
s = t(0.35)
silba = np.sin(2 * np.pi * (3200 * s - 3000 * s ** 2)) * np.exp(-s * 16) * .5
guardar("roce", az.normal(size=len(s)) * np.exp(-s * 160) * 1.4 + silba, 0.8)

# Golpe en el cuerpo: sordo
s = t(0.4)
guardar("golpe", np.sin(2 * np.pi * (95 - 80 * s) * s) * np.exp(-s * 15) + grave(az.normal(size=len(s)), 700) * np.exp(-s * 40) * 2, 0.9)
