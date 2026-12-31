"""Graba las voces de reserva con SVOX Pico (licencia Apache 2.0, paquete libttspico-utils), en español.
   godot --headless -s herramientas/lista_voces.gd && python3 herramientas/hacer_voces.py
   El tono de cada quien se le da en el juego: aquí sale más rápida, para que al bajarla quede a ritmo normal."""
import os, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
os.makedirs(os.path.join(RAIZ, 'sonidos/voces'), exist_ok=True)

def graba(linea):
    archivo, texto = linea.rstrip('\n').split('\t')
    fuerte = '¡' in texto
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, 'v.wav')
        subprocess.run(['pico2wave', '-l', 'es-ES', '-w', w, '<pitch level="%d"><speed level="%d">%s</speed></pitch>' % (88 if fuerte else 80, 128 if fuerte else 118, texto)], check=True)
        # Sin silencios en las puntas, pareja, y con la aspereza de alguien que habla al aire libre
        f = 'silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse,highpass=f=110,equalizer=f=2600:t=q:w=1:g=3,acompressor=threshold=-20dB:ratio=3:attack=5:release=60:makeup=2,alimiter=limit=0.8,apad=pad_dur=0.05'
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', w, '-af', f, '-ar', '22050', '-ac', '1', '-c:a', 'libvorbis', '-q:a', '1', os.path.join(RAIZ, archivo)], check=True)

lineas = open(os.path.join(RAIZ, 'salida/voces.txt'), encoding='utf-8').readlines()
with ThreadPoolExecutor(4) as p: list(p.map(graba, lineas))
print(len(lineas), 'frases')
