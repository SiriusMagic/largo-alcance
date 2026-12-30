"""Pinta la cara: tono, labios, cejas, ojeras, poros y barba. python piel.py <soldado.npz> <carpeta>
RGB es la piel sobre un tono medio (#b98c70); A es cuánta barba hay en cada punto. La textura va por ángulo y altura alrededor de la cabeza."""
import sys, os, pickle
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from equipo import *
from PIL import Image, ImageFilter
Z0, Z1, YC = 1.45, 1.85, -.055                      # las mismas de `uv_cabeza` en soldado.py
d = pickle.load(open(sys.argv[1], 'rb')); co, fs, uv, w = d['partes'][('cabeza', 'piel')][0]
A = BVHTree.FromPolygons([tuple(map(float, p)) for p in co], [tuple(f) for f in fs]); N = 1024
P = np.zeros((N, N, 3)); NN = np.zeros((N, N, 3)); P[..., 2] = -9
for i in range(N):
    z = Z1 - (Z1 - Z0) * (i + .5) / N
    for j in range(0, N, 1):
        a = ((j + .5) / N - .5) * 2 * math.pi; dd = Vector((math.sin(a), -math.cos(a), 0)); h = A.ray_cast(Vector((0, YC, z)) + dd * .3, -dd)
        if h[0] is not None and h[3] < .3: P[i, j] = h[0]; NN[i, j] = h[1]
x, y, z = P[..., 0], P[..., 1], P[..., 2]; ax = np.abs(x); m = z > 0
g = lambda v, c, s: np.exp(-((v - c) / s) ** 2)
S = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
U, V = np.meshgrid(np.arange(N) / N, np.arange(N) / N); n1 = fbm(x * 45 + 9, z * 45 + y * 20, 5, 1); n2 = fbm(x * 160, z * 160 + y * 90, 4, 5); fino = fbm(U * 260, V * 205, 3, 8)
base = np.array(hexa('#b98c70')); C_ = np.ones((N, N, 3)) * base
def tinte(col, k):
    global C_
    C_ = C_ * (1 - k[..., None]) + np.array(hexa(col)) * k[..., None]
frente = S(-.06, -.12, y)
tinte('#c4775f', np.clip(.40 * g(z, 1.684, .014) * g(ax, 0, .017) * frente + .26 * g(z, 1.688, .022) * g(ax, .045, .020) * frente + .40 * S(.076, .086, ax) * g(z, 1.71, .04) + .16 * g(z, 1.62, .02) * g(ax, 0, .02) * frente, 0, 1))
tinte('#a67a60', .30 * S(1.752, 1.775, z)); tinte('#8a6250', np.clip(.42 * g(z, 1.7195, .013) * g(ax, .031, .020) * frente + .30 * g(z, 1.7035, .0045) * g(ax, .030, .013) * frente, 0, 1))
tinte('#7a4d3c', np.clip(.55 * g(z, 1.7262, .0022) * g(ax, .031, .015) * frente, 0, 1))      # pliegue del párpado
tinte('#5b3226', np.clip(1.0 * g(z, 1.6745, .0030) * g(ax, .0066, .0036) * S(-.150, -.166, y), 0, .9))  # fosas nasales
nl = .0125 + (1.683 - z) * .55; tinte('#8f624c', .40 * g(ax, nl, .0032) * S(1.640, 1.655, z) * (1 - S(1.678, 1.690, z)) * frente)
lz = 1.6492 - .0016 * (ax / .02) ** 2; sup = lz + .0068 * np.clip(1 - (ax / .0245) ** 2, 0, 1) - .0016 * g(ax, 0, .004); inf = lz - .0092 * np.clip(1 - (ax / .0225) ** 2, 0, 1)
labio = S(-.0008, .0010, sup - z) * S(-.0010, .0012, z - inf) * (ax < .0245) * frente; tinte('#96584c', .72 * labio); tinte('#4d2720', .85 * g(z, lz, .0011) * (1 - S(.021, .026, ax)) * frente)
for k, zz in enumerate((1.7685, 1.7765, 1.785)): tinte('#96694f', .34 * g(z, zz + .0016 * np.sin(x * 90 + k) + .002 * n1, .0009) * (1 - S(.028, .042, ax)) * frente)
for k in range(4): tinte('#96694f', .30 * g(z, 1.7225 + (k - 1.5) * .0052 + (ax - .056) * (k - 1.5) * .35, .0008) * S(.052, .056, ax) * (1 - S(.064, .069, ax)))
tinte('#8a5f49', .25 * g(ax, .0055 + .001 * n1, .0011) * S(1.735, 1.738, z) * (1 - S(1.748, 1.752, z)) * frente)   # entrecejo
C_ *= (1 + .10 * n1 + .055 * n2 + .05 * fino)[..., None]
# Cejas: trazos inclinados
ce = 1.7395 + .0055 * np.sin(np.clip((ax - .012) / .044, 0, 1) * math.pi * .72) ; gr = .0042 * np.clip(1.15 - (ax - .012) / .055, .25, 1)
tr = .5 + .5 * np.sin((ax * 1900 + (z - ce) * 1100) + 5 * n2 + 2 * fino); q = S(.0105, .0165, ax) * (1 - S(.049, .058, ax)) * np.clip(1.25 - np.abs(z - ce) / gr, 0, 1) * (.45 + .75 * tr) * frente
tinte('#35241a', np.clip(q * 1.15, 0, .93)); tinte('#2a1a13', .75 * g(z, 1.7238, .0011) * S(.017, .021, ax) * (1 - S(.041, .045, ax)) * frente)
# Barba corta: mentón, bigote, quijada, patillas y cuello
linea = np.interp(ax, [0, .012, .022, .035, .050, .062, .072, .080], [1.6385, 1.6400, 1.650, 1.663, 1.676, 1.695, 1.722, 1.735]); b = S(.0055, -.0035, z - linea + .003 * n1)
big = S(1.6565, 1.6590, z) * (1 - S(1.6690, 1.6725, z)) * (1 - S(.024, .031, ax)); b = np.maximum(b, big); b = np.maximum(b, S(.0165, .0205, ax) * (1 - S(.026, .034, ax)) * S(1.632, 1.640, z) * (1 - S(1.660, 1.668, z)))
b = b * (1 - np.clip(labio * 1.6, 0, 1)) * (1 - .75 * g(z, 1.6315, .0035) * S(.004, .010, ax) * (1 - S(.013, .017, ax))) * S(1.548, 1.585, z) * S(.030, -.012, y); b = b * (1 - S(.0785, .083, ax) * (z > 1.67))
pun = np.clip(.62 + .55 * fbm(U * 420, V * 300, 2, 31) + .30 * fbm(U * 90, V * 190, 3, 32), 0, 1); a_ = np.clip(b * pun, 0, 1)
srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 1e-6, 1) ** (1 / 2.4) - .055); im = np.concatenate([srgb(np.clip(C_, 0, 1)), .25 + .75 * a_[..., None]], -1)
im[~m] = im[m].mean(0); im[~m, 3] = .25; os.makedirs(sys.argv[2], exist_ok=True)
Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).save(os.path.join(sys.argv[2], 'piel.png'), optimize=True)
# El ojo, visto de frente: 30 mm de lado, el iris de 11,8 mm
yy, xx = np.mgrid[0:256, 0:256]; dx, dy = (xx - 127.5) / 256 * 30, (yy - 127.5) / 256 * 30; rr = np.hypot(dx, dy); an = np.arctan2(dy, dx)
rayo = .5 + .5 * np.sin(an * 46 + 3 * np.sin(an * 7)) * np.sin(an * 19 + rr * 1.3); P = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]); T = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1)[..., None]
oj = P('#cfc6bb')[None, None] * (1 - .16 * T(6, 14, rr)) + (P('#b98a7c') - P('#cfc6bb')) * .45 * T(8, 14, np.abs(dx))
iris = P('#4a3220') * (1 - rayo[..., None]) + P('#7d5a36') * rayo[..., None]; iris = iris * (1 - .55 * T(4.7, 5.9, rr)); oj = oj + (iris - oj) * (1 - T(5.6, 6.1, rr)); oj = oj + (P('#080605') - oj) * (1 - T(1.9, 2.25, rr))
Image.fromarray((np.clip(oj, 0, 1) * 255).astype(np.uint8)).save(os.path.join(sys.argv[2], 'ojo.png'), optimize=True)
# Camuflaje: cuatro capas de manchas en una sola textura; el juego les pone los tonos de cada patrón
N = 1024; rng = np.random.default_rng(4)
from scipy.ndimage import gaussian_filter, gaussian_filter1d
def liso(sx, sy, s): 
    r = np.random.default_rng(s).normal(size=(N, N)); r = gaussian_filter(r, (sy, sx), mode='wrap'); return (r - r.mean()) / r.std()
def manchas(sx, sy, s, corte, borde, det=.45): r = liso(sx, sy, s) + det * liso(sx * .32, sy * .32, s + 50) + det * .45 * liso(sx * .12, sy * .12, s + 90); r /= r.std(); return np.clip((r - corte) / borde + .5, 0, 1)
A1 = manchas(38, 21, 1, .05, .35); A2 = manchas(27, 13, 2, .55, .16); A3 = manchas(22, 9, 3, 1.05, .10); A4 = manchas(17, 7.5, 4, 1.18, .10)
ram = manchas(5, 11, 7, 1.45, .10, .3); A3 = np.maximum(A3, ram * (A4 < .5))
Image.fromarray((np.stack([A1, A2, A3], -1) * 255).astype(np.uint8)).save(os.path.join(sys.argv[2], 'camuflaje.png'), optimize=True)
# Trama de la tela: normal que se repite cada 16 hilos
n = 256; X, Y = np.meshgrid(np.arange(n), np.arange(n)); k = 32; hx, hy = np.sin(X * 2 * np.pi * k / n), np.sin(Y * 2 * np.pi * k / n); alt = np.where(((X * k // n) + (Y * k // n)) % 2 == 0, np.abs(np.sin(X * np.pi * k / n)), np.abs(np.sin(Y * np.pi * k / n))); alt = alt + .35 * gaussian_filter(np.random.default_rng(2).normal(size=(n, n)), 1.2, mode='wrap') * 2.2
dx = (np.roll(alt, -1, 1) - np.roll(alt, 1, 1)) * .8; dy = (np.roll(alt, -1, 0) - np.roll(alt, 1, 0)) * .8; l = np.sqrt(dx ** 2 + dy ** 2 + 1); 
Image.fromarray(((np.stack([-dx / l, dy / l, 1 / l], -1) * .5 + .5) * 255).astype(np.uint8)).save(os.path.join(sys.argv[2], 'trama.png'), optimize=True)
