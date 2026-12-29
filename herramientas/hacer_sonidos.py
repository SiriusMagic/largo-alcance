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

# Vaina de latón: dos golpecitos agudos y un rebote
s = t(0.5)
vaina = np.zeros(len(s))
for cuando, fuerza in ((0.0, 1.0), (0.11, 0.55), (0.18, 0.30), (0.225, 0.16)):
    k = np.clip(s - cuando, 0, None)
    vaina += fuerza * (s >= cuando) * sum(a * np.sin(2 * np.pi * f * k) * np.exp(-k * d) for f, a, d in ((3950, 1, 34), (6120, .7, 46), (8730, .4, 60)))
guardar("vaina", vaina, 0.7)

# Paño contra el vidrio: tres pasadas suaves
s = t(1.5)
pano = grave(np.random.default_rng(15).normal(size=len(s)), 2600) - grave(np.random.default_rng(15).normal(size=len(s)), 500)
guardar("pano", pano * np.sin(np.pi * np.clip(s / 1.5, 0, 1)) * (0.25 + 0.75 * np.abs(np.sin(np.pi * s / 0.5))), 0.5)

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

# --- Cada arma con su voz -----------------------------------------------------

def tiro_de(nombre, dura, seco, cuerpo, tono, eco, brillo=0, pico=0.9, silbido=0.0):
    """seco: rapidez del chasquido. cuerpo: [corte, fuerza, caída]. tono: golpe grave en Hz. eco: cuánto rueda por el valle."""
    q = t(dura)
    ruido = az.normal(size=len(q))
    x = ruido * np.exp(-q * seco) * (1 + brillo)
    x += cuerpo[1] * grave(ruido, cuerpo[0]) * np.exp(-q * cuerpo[2]) * 4
    if tono:
        x += 1.2 * np.sin(2 * np.pi * (tono * q + 5 * (1 - np.exp(-q * 18)))) * np.exp(-q * cuerpo[2] * .85)
    if silbido:
        x += silbido * np.sin(2 * np.pi * (1500 * q + 900 * q * q)) * np.exp(-q * 45)
    rueda = grave(az.normal(size=len(q)), 300) * 5
    for retardo, parte in ((0.30, 1), (0.72, .65), (1.2, .4)):
        if eco and retardo < dura:
            k = np.clip(q - retardo, 0, None)
            x += rueda * eco * parte * (1 - np.exp(-k * 25)) * np.exp(-k * 4.5) * (q > retardo)
    guardar(nombre, np.tanh(x * 1.1), pico)


tiro_de("tiro_308", 2.4, 60, (560, 1.7, 13), 62, .36, .3)
tiro_de("tiro_300", 2.6, 52, (480, 1.7, 12), 55, .40, .4)
tiro_de("tiro_50", 3.2, 38, (300, 2.4, 6.5), 34, .62, .5, 0.97)
tiro_de("tiro_fusil", 1.5, 85, (900, 1.3, 22), 95, .20, .6, 0.8)
tiro_de("tiro_762", 1.9, 70, (650, 1.6, 17), 72, .28, .5, 0.88)
tiro_de("tiro_subfusil", 0.7, 120, (1100, 1.0, 34), 130, 0, .3, 0.65)
tiro_de("tiro_escopeta", 2.0, 34, (420, 2.2, 13), 58, .32, .2, 0.92)
tiro_de("tiro_pistola", 1.0, 105, (1300, 1.1, 28), 140, .12, .5, 0.75)
tiro_de("tiro_45", 1.1, 80, (800, 1.5, 22), 100, .14, .2, 0.8)
tiro_de("tiro_sil", 0.35, 60, (700, .9, 40), 0, 0, 0, 0.32, .25)


def golpes(nombre, dura, lista, seco, pico=0.7):
    q = t(dura)
    x = np.zeros_like(q)
    for cuando, f, fuerza in lista:
        k = np.clip(q - cuando, 0, None)
        x += (q >= cuando) * fuerza * (np.sin(2 * np.pi * f * k) + 1.3 * az.normal(size=len(q))) * np.exp(-k * seco)
    guardar(nombre, x, pico)


golpes("corredera", 0.6, ((0.02, 620, 1), (0.12, 380, .7), (0.30, 760, 1), (0.36, 520, .8)), 55)
golpes("cartucho", 0.4, ((0.03, 900, .7), (0.16, 480, 1)), 70, 0.6)
golpes("recarga_corta", 1.3, ((0.05, 1100, .6), (0.45, 700, 1), (0.95, 1500, .8), (1.02, 1000, .9)), 75, 0.65)

# Cuchillo: roce de tela, muy bajo
s = t(0.35)
tela = az.normal(size=len(s))
guardar("tajo", (tela - grave(tela, 1800)) * np.sin(np.pi * s / 0.35) ** 2 * np.exp(-s * 6), 0.35)

# Agua que entra en una botella: el tono sube según se llena
s = t(1.8)
sube = 300 + 700 * (s / 1.8) ** 1.5
burbuja = np.sin(2 * np.pi * np.cumsum(sube) / F) * (0.5 + 0.5 * np.sin(2 * np.pi * 13 * s + 2 * np.sin(2 * np.pi * 5 * s)))
guardar("agua", (burbuja * .5 + grave(az.normal(size=len(s)), 2500) * 1.5) * np.clip(s * 12, 0, 1) * np.clip((1.8 - s) * 6, 0, 1), 0.5)

# Helicóptero: 2 segundos que se repiten sin corte. Palas a 17 golpes por segundo y silbido de turbina
s = t(2.0)
fase = (s * 17) % 1.0
pala = np.exp(-fase * 7) * np.sin(2 * np.pi * 62 * s) * 1.6 + np.exp(-fase * 12) * np.sin(2 * np.pi * 124 * s) * .7
aire = az.normal(size=len(s))
aire = np.fft.irfft(np.fft.rfft(aire) * np.exp(-np.fft.rfftfreq(len(s), 1 / F) / 700), len(s)) * 4   # sin costura al repetir
turbina = .10 * np.sin(2 * np.pi * 1250 * s) + .06 * np.sin(2 * np.pi * 1870 * s)
guardar("helicoptero", np.tanh(pala + aire * (.25 + .75 * np.exp(-fase * 5)) + turbina), 0.8)

# Camioneta: 2 segundos que se repiten sin corte. Diésel a 34 explosiones por segundo, cada una un poco distinta
s = t(2.0)
fase = (s * 34) % 1.0
desigual = 1 + .22 * np.sin(2 * np.pi * 8.5 * s) + .12 * np.sin(2 * np.pi * 17 * s + 1)
golpe = np.exp(-fase * 5) * (np.sin(2 * np.pi * 68 * s) + .6 * np.sin(2 * np.pi * 136 * s) + .3 * np.sin(2 * np.pi * 272 * s)) * desigual
aire = az.normal(size=len(s))
aire = np.fft.irfft(np.fft.rfft(aire) * np.exp(-np.fft.rfftfreq(len(s), 1 / F) / 900), len(s)) * 3
guardar("camioneta", np.tanh(golpe * 1.5 + aire * (.12 + .6 * np.exp(-fase * 9))), 0.8)

# Estática de la radio: ruido de banda angosta que se corta
s = t(1.1)
ruido = az.normal(size=len(s))
ruido = grave(ruido, 3200) - grave(ruido, 700)
corte = (np.sin(2 * np.pi * 7 * s + 3 * np.sin(2 * np.pi * 2.3 * s)) > -0.35) * 1.0
guardar("estatica", ruido * (0.25 + 0.75 * grave(corte, 90)) + .05 * np.sin(2 * np.pi * 1400 * s), 0.55)
