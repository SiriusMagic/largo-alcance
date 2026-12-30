"""El rifle largo en detalle, diseño propio: chasis, culata regulable, cerrojo, mira, bípode y supresor, en piezas sueltas.
   python rifle.py <salida.npz>.  A lo largo de Y con la boca en -Y, Z hacia la mira; la derecha del tirador es -X. Metros."""
import sys, os, pickle
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from equipo import *


class R:
    partes = {}
    torso = None
    poner = Taller.poner
    bm = Taller.bm
t = R()
T = Matrix.Translation
def Rx(a): return Matrix.Rotation(a, 4, 'X')
def Ry(a): return Matrix.Rotation(a, 4, 'Y')
def Rz(a): return Matrix.Rotation(a, 4, 'Z')
A_Y = Rx(-math.pi / 2)            # lleva el eje Z de un torno a +Y


def torno_y(pieza, mat, perfil, x=0, z=0, n=36, estria=None):
    """perfil: [radio, y]"""
    q = np.array(perfil, float); a = np.linspace(0, 2 * np.pi, n, endpoint=False); Rr, A = np.meshgrid(q[:, 0], a, indexing='ij'); Y = np.meshgrid(q[:, 1], a, indexing='ij')[0]
    if estria is not None:
        y0, y1, prof, k = estria; Rr = Rr - prof * (np.sin(A * k) > .2) * ((Y > y0) & (Y < y1))
    co, qd, uv = rej(x + Rr * np.cos(A), Y, z + Rr * np.sin(A), True)
    i = qd[len(qd) // 2 // n * n]; nn = np.cross(co[i[1]] - co[i[0]], co[i[3]] - co[i[0]]); c = co[i[0]] - [x, co[i[0]][1], z]
    if np.dot(nn, c) < 0: qd = qd[:, ::-1]
    t.poner(pieza, mat, co, qd, None, 'rifle')


def perfil_y(pieza, mat, secciones, cierra=True, n=None):
    """Lofteo de contornos (x,z) cerrados puestos en cada y."""
    P = np.array([[(x, y, z) for x, z in c] for y, c in secciones]); co, q, uv = rej(P[..., 0], P[..., 1], P[..., 2], True); k = P.shape[1]
    i = q[0]; nn = np.cross(co[i[1]] - co[i[0]], co[i[3]] - co[i[0]]); ce = P[0].mean(0)
    if np.dot(nn, (co[i[0]] + co[i[1]]) / 2 - ce) < 0: q = q[:, ::-1]
    q = [list(x) for x in q]
    if cierra: q.append(list(range(k))); q.append([(len(P) - 1) * k + j for j in range(k)][::-1])
    t.poner(pieza, mat, co, q, None, 'rifle')


def oct_(w, h0, h1, c):
    """Contorno de caja con esquinas cortadas."""
    a = w / 2; return [(-a + c, h0), (a - c, h0), (a, h0 + c), (a, h1 - c), (a - c, h1), (-a + c, h1), (-a, h1 - c), (-a, h0 + c)]


def caj(pieza, mat, m, p, M=None, r=.0015, s=2): t.bm(pieza, mat, caja_bm(m, r, s), T(p) @ (M or Matrix()), 'rifle')
def tornillo(pieza, p, eje, r=.0032): torneado(t, pieza, 'metal', [(0, .0012), (r * .55, .0012), (r * .60, .0024), (r, .0024), (r, 0), (0, 0)][::-1], lugar(p, (0, 1, 0) if abs(eje[1]) < .9 else (1, 0, 0), eje), 12, 'rifle')


# --- Chasis: guardamanos, cajón, brocal y culata ------------------------------------------------
P = 'chasis'
g = lambda y, w, h0, h1, c=.007: (y, oct_(w, h0, h1, c))
perfil_y(P, 'pol', [g(-.262, .040, -.026, .024), g(-.258, .044, -.029, .026), g(.030, .046, -.031, .027), g(.050, .046, -.034, .024)])
for y in np.arange(-.236, .02, .046):                                          # ranuras alargadas a los lados y abajo
    for s in (-1, 1):
        caj(P, 'hueco', (.0016, .031, .0072), (s * .0226, y, -.002), r=.0007); caj(P, 'pol', (.0012, .0355, .0013), (s * .0230, y, .0036), r=.0004); caj(P, 'pol', (.0012, .0355, .0013), (s * .0230, y, -.0076), r=.0004)
    caj(P, 'hueco', (.0072, .031, .0016), (0, y, -.0302), r=.0007)
for y in (-.225, -.20, .012, .034):
    for s in (-1, 1): tornillo(P, (s * .0225, y, .0155), (s, 0, 0))
perfil_y(P, 'pol', [g(.040, .040, -.036, .004, .005), g(.075, .037, -.040, .006, .005), g(.120, .036, -.046, .008, .005), g(.235, .036, -.046, .008, .005), g(.262, .034, -.036, .008, .005), g(.318, .031, -.028, .008, .005), g(.372, .030, -.024, .010, .005)])
perfil_y(P, 'pol', [g(.118, .042, -.060, -.040, .004), g(.124, .044, -.062, -.036, .004), g(.226, .044, -.062, -.036, .004), g(.232, .042, -.058, -.040, .004)])   # brocal
torno_y(P, 'metal', [(0, .052), (.0150, .052), (.0178, .056), (.0178, .300), (.0165, .306), (.0165, .345), (.0145, .352), (0, .352)], z=.0165, n=32)      # acción
caj(P, 'hueco', (.0030, .078, .0150), (-.0168, .178, .0205), r=.001); torno_y(P, 'cromo', [(0, .142), (.0120, .142), (.0120, .214), (0, .214)], z=.0168, n=18)
for y in np.arange(-.252, .362, .0100):                                       # riel de arriba
    caj(P, 'metal', (.0212, .0052, .0034), (0, y, .0385), r=.0007, s=1)
perfil_y(P, 'metal', [(-.258, oct_(.0165, .024, .0372, .002)), (.364, oct_(.0165, .024, .0372, .002))])
# Cerrojo: camisa trasera, manija y perilla
torno_y(P, 'metal', [(0, .344), (.0150, .344), (.0158, .350), (.0158, .384), (.0135, .394), (.0060, .398), (0, .398)], z=.0165, n=26); torno_y(P, 'cromo', [(0, .396), (.0042, .396), (.0042, .403), (0, .403)], z=.0165, n=12)
cuerda3(t, P, 'metal', [(-.012, .322, .0165), (-.024, .324, .012), (-.038, .330, .001), (-.052, .338, -.010)], [.0060, .0050, .0044, .0048], 10, 'rifle', 14)
torneado(t, P, 'metal', [(0, -.002), (.0055, -.001), (.0098, .006), (.0108, .014), (.0098, .022), (.0060, .027), (0, .028)], lugar((-.0505, .3372, -.0088), (0, 1, 0), (-.72, .40, -.56)), 18, 'rifle')
# Guardamonte y gatillo
cuerda3(t, P, 'pol', [(0, .238, -.050), (0, .244, -.066), (0, .258, -.0735), (0, .282, -.0735), (0, .300, -.064), (0, .306, -.046)], .0036, 8, 'rifle', 26); cuerda3(t, P, 'metal', [(0, .280, -.030), (0, .277, -.044), (0, .2715, -.056), (0, .2660, -.062)], [.0036, .0032, .0028, .0024], 8, 'rifle', 14)
caj(P, 'metal', (.010, .012, .004), (0, .238, -.060), Rx(.4))
# Empuñadura con estrías
sec = []
for k in np.linspace(0, 1, 18):
    z = -.024 - k * .098; y = .328 + k * .030 + .005 * math.sin(k * math.pi * 2.2); w = .0150 + .0022 * math.sin(k * math.pi) - .001 * k; d = .0240 - .0030 * math.sin(k * math.pi * 1.6) + .004 * k ** 3; sec.append([(w * np.sign(math.cos(a)) * abs(math.cos(a)) ** .8, y + d * math.sin(a), z) for a in np.linspace(0, 2 * np.pi, 26, endpoint=False)])
S = np.array(sec); S[1:-1:2, :, 0] *= 1.015; co, q, uv = rej(S[..., 0], S[..., 1], S[..., 2], True); i = q[0]; nn = np.cross(co[i[1]] - co[i[0]], co[i[3]] - co[i[0]])
if np.dot(nn, co[i[0]] - S[0].mean(0)) < 0: q = q[:, ::-1]
q = [list(x) for x in q]; q.append([17 * 26 + j for j in range(26)]); t.poner(P, 'goma', co, q, None, 'rifle')
for k in range(9):
    for s in (-1, 1): caj(P, 'goma', (.0016, .026, .0030), (s * .0166, .336 + k * .0026, -.046 - k * .0075), Rx(.1), .0006, 1)
# Culata: bisagra, viga, puntal, carrillera y cantonera regulables
caj(P, 'metal', (.034, .020, .044), (0, .382, -.004), r=.004, s=3); torneado(t, P, 'metal', [(0, -.026), (.0055, -.026), (.0055, .026), (0, .026)], T((.0165, .392, -.004)), 14, 'rifle')
perfil_y(P, 'pol', [g(.390, .030, -.020, .012, .006), g(.420, .031, -.022, .012, .006), g(.560, .031, -.026, .010, .006), g(.640, .032, -.030, .012, .006)])
perfil_y(P, 'pol', [(y, [(x, z + dz) for x, z in oct_(.024, -.010, .010, .004)]) for y, dz in ((.470, -.034), (.520, -.050), (.580, -.074), (.640, -.084))])
perfil_y(P, 'pol', [g(.628, .034, -.100, .016, .007), g(.648, .036, -.104, .018, .007), g(.652, .036, -.104, .018, .007)])
caj(P, 'hueco', (.026, .040, .020), (0, .590, -.046), Rx(-.3), .004)
perfil_y(P, 'goma', [g(.660, .040, -.108, .022, .009), g(.668, .042, -.110, .024, .010), g(.682, .042, -.110, .024, .010), g(.690, .036, -.104, .018, .010)])
for z in np.linspace(-.095, .010, 9): caj(P, 'hueco', (.0425, .010, .0022), (0, .674, z), r=.0006, s=1)
for s in (-1, 1): torno_y(P, 'metal', [(0, .645), (.0036, .645), (.0036, .664), (0, .664)], s * .010, -.02, 10); torno_y(P, 'metal', [(0, .645), (.0036, .645), (.0036, .664), (0, .664)], s * .010, -.07, 10)
sec = []
for y, h, w in ((.476, .028, .010), (.484, .0405, .0155), (.500, .0445, .0175), (.590, .0445, .0175), (.606, .0405, .0155), (.614, .028, .010)): sec.append((y, [(w * math.cos(a) * 1.0, .014 + (h - .014) * max(0, math.sin(a)) ** .75 - .004 * (math.sin(a) < 0)) for a in np.linspace(0, 2 * np.pi, 22, endpoint=False)]))
perfil_y(P, 'pol', sec)
for y in (.512, .578): torneado(t, P, 'metal', [(0, 0), (.0040, 0), (.0040, .026), (0, .026)], T((0, y, .004)), 10, 'rifle')
torneado(t, P, 'metal', [(0, 0), (.0105, 0), (.0115, .002), (.0115, .009), (.0095, .0105), (0, .0105)], lugar((-.0150, .545, -.006), (0, 1, 0), (-1, 0, 0)), 20, 'rifle'); torneado(t, P, 'metal', [(0, 0), (.0085, 0), (.0092, .002), (.0092, .008), (0, .009)], lugar((-.0165, .632, -.060), (0, 1, 0), (-1, 0, 0)), 18, 'rifle')
for s in (-1, 1): torneado(t, P, 'hueco', [(0, 0), (.0060, 0), (.0060, .0008), (0, .0008)], lugar((s * .0156, .455, -.006), (0, 1, 0), (s, 0, 0)), 16, 'rifle'); torneado(t, P, 'metal', [(.0060, 0), (.0078, 0), (.0078, .0016), (.0060, .0016)], lugar((s * .0156, .455, -.006), (0, 1, 0), (s, 0, 0)), 16, 'rifle')

# --- Cañón: de y=0 a y=-1, el juego lo estira hasta la boca -------------------------------------
torno_y('canon', 'metal', [(.0150, .06), (.0150, -.22), (.0142, -.262), (.0128, -.275), (.0118, -.40), (.0110, -.60), (.0110, -.602), (0, -.602)], n=30, estria=(-.585, -.285, .0016, 8))
# --- Freno de boca y supresor, con el origen en la boca -------------------------------------------
torno_y('freno', 'metal', [(.0105, .028), (.0142, .026), (.0142, .020), (.0158, .017), (.0158, -.052), (.0146, -.055), (.0070, -.055), (.0060, -.050)], n=26)
for k in range(3):
    for s in (-1, 1): caj('freno', 'hueco', (.0100, .0095, .0145), (s * .0122, .002 - k * .0185, 0), Rz(-s * .45), .001)
torno_y('supresor', 'pol2', [(.0125, .030), (.0190, .029), (.0205, .026), (.0205, .008), (.0185, .006), (.0185, .003), (.0222, .001), (.0222, -.190), (.0215, -.193), (.0215, -.200), (.0195, -.203), (.0085, -.203), (.0065, -.198)], n=36, estria=(.007, .027, .0010, 12))
for y in (-.030, -.075, -.120, -.165): torno_y('supresor', 'pol2', [(.0221, y + .0060), (.0232, y + .0045), (.0232, y - .0045), (.0221, y - .0060)], n=36)

# --- Miras. El tubo va a 0,088 ---------------------------------------------------------------------
def mira(P, mat, frente, alta, largo0=0.0, chica=False):
    z = .088; f = frente
    torno_y(P, mat, [(f - .0040, largo0 + .003), (f - .0010, largo0), (f, largo0 + .001), (f, largo0 + .012), (f - .0008, largo0 + .0135), (f, largo0 + .015), (f, .066), (f - .0025, .078), (.0186, .108), (.0172, .116), (.0172, .172), (.0205, .176), (.0205, .226), (.0172, .230), (.0172, .282), (.0190, .290), (.0225, .300), (.0225, .316), (.0238, .3175), (.0238, .338), (.0225, .3395), (.0225, .366), (.0232, .368), (.0232, .375), (.0205, .377), (.0190, .373)], z=z, n=40, estria=(.3180, .3375, .0008, 20))
    torno_y(P, 'lente', [(0, largo0 + .0125), (f * .5, largo0 + .0115), (f - .0036, largo0 + .0090)], z=z, n=30); torno_y(P, 'hueco', [(f - .0036, largo0 + .009), (f - .0036, largo0 + .003)], z=z, n=30)
    torno_y(P, 'lente', [(.0192, .3690), (.011, .3680), (0, .3675)], z=z, n=26)
    for eje, a, r in (((0, 0, 1), alta, .0158), ((-1, 0, 0), alta * .86, .0150), ((1, 0, 0), alta * .70, .0150)):
        M = lugar((0, .2010, z), (0, 1, 0), eje); d0 = .018; q = [(0, d0), (r * .80, d0), (r * .86, d0 + .004), (r, d0 + .005), (r, d0 + .010), (r * .94, d0 + .011)]; n_ = 40; pr = np.array(q + [(r * .97, d0 + .012), (r * .97, alta * 0 + a - .004 if a - .004 > d0 + .014 else d0 + .018), (r * .90, a if a > d0 + .018 else d0 + .021), (0, a if a > d0 + .018 else d0 + .021)])
        an = np.linspace(0, 2 * np.pi, n_, endpoint=False); Rr, A = np.meshgrid(pr[:, 0], an, indexing='ij'); H = np.meshgrid(pr[:, 1], an, indexing='ij')[0]; Rr = Rr - .0007 * (np.sin(A * 20) > 0) * ((H > d0 + .0115) & (Rr > r * .92)); X, Y, Z = girar(Rr * np.cos(A), Rr * np.sin(A), H, M); co, qd, uv = rej(X, Y, Z, True); i = qd[n_ * 6]; nn = np.cross(co[i[1]] - co[i[0]], co[i[3]] - co[i[0]]); ce = np.array(M @ Vector((0, 0, float(H[6, 0]))))
        if np.dot(nn, co[i[0]] - ce) < 0: qd = qd[:, ::-1]
        t.poner(P, mat, co, qd, None, 'rifle')
        torneado(t, P, 'marca', [(r + .0002, d0 + .0075), (r + .0003, d0 + .0080), (r + .0002, d0 + .0085)], M, 40, 'rifle')
mira('mira_525', 'metal', .0310, .046); mira('mira_636', 'arena', .0325, .052); mira('mira_110', 'metal', .0240, .040, .045)
perfil_y('montura', 'metal', [(y, oct_(.021, .040, .058, .003)) for y in (.118, .280)])
for y in (.140, .262):
    perfil_y('montura', 'metal', [(yy, [(.0215 * np.sign(math.cos(a)) * abs(math.cos(a)) ** .72, .088 + .0225 * np.sign(math.sin(a)) * abs(math.sin(a)) ** .72 - (.010 if math.sin(a) < -.5 else 0)) for a in np.linspace(0, 2 * np.pi, 28, endpoint=False)]) for yy in (y - .011, y - .010, y + .010, y + .011)])
    for s in (-1, 1):
        for d in (-.006, .006): tornillo('montura', (s * .0165, y + d, .1035), (0, 0, 1), .0030)
        caj('montura', 'metal', (.007, .018, .012), (s * .0215, y, .088), r=.0015)
caj('montura', 'metal', (.010, .030, .014), (.0140, .200, .044), r=.002)

# --- Bípode plegado hacia adelante, y abierto ------------------------------------------------------
def bipode(P, abierto):
    caj(P, 'metal', (.030, .034, .012), (0, -.226, -.037), r=.002); caj(P, 'metal', (.046, .024, .018), (0, -.226, -.050), r=.004, s=3)
    for s in (-1, 1):
        if abierto: a, d = np.array((s * .020, -.226, -.052)), C.uni([s * .40, -.08, -.90])
        else: a, d = np.array((s * .0185, -.228, -.052)), C.uni([s * .035, -1.0, -.035])
        L = .205; q = lambda k: tuple(a + d * L * k)
        cuerda3(t, P, 'metal', [q(0), q(.10)], .0082, 12, 'rifle'); cuerda3(t, P, 'metal', [q(.08), q(.58)], .0068, 12, 'rifle'); cuerda3(t, P, 'metal', [q(.55), q(.61)], .0086, 14, 'rifle'); cuerda3(t, P, 'cromo', [q(.60), q(.93)], .0046, 10, 'rifle'); cuerda3(t, P, 'goma', [q(.91), q(.94), q(1.0), q(1.015)], [.0062, .0088, .0086, .0050], 12, 'rifle')
        for k in np.linspace(.12, .50, 10): cuerda3(t, P, 'metal', [q(k), q(k + .012)], .0076, 10, 'rifle')
        for k in (.66, .74, .82): cuerda3(t, P, 'metal', [q(k), q(k + .008)], .0051, 8, 'rifle')
bipode('bipode', False); bipode('bipode_abierto', True)

# --- Cargadores ---------------------------------------------------------------------------------------
def cargador(P, alto, w=.026, l=.086):
    M = T((0, .172, -.056)); z0 = -alto
    perfil = lambda z, k: [(x, y, z) for x, y in [(p[0] * k, p[1] * k + (z * -.10)) for p in [(-w / 2 + .004, -l / 2), (w / 2 - .004, -l / 2), (w / 2, -l / 2 + .004), (w / 2, l / 2 - .004), (w / 2 - .004, l / 2), (-w / 2 + .004, l / 2), (-w / 2, l / 2 - .004), (-w / 2, -l / 2 + .004)]]]
    S = np.array([perfil(z, k) for z, k in [(.006, 1)] + [(z0 * f, 1) for f in (.15, .9)] + [(z0 * .905, 1.06), (z0, 1.06), (z0 * 1.02, 1.0)]]); co, q, uv = rej(*girar(S[..., 0], S[..., 1], S[..., 2], M), True); i = q[0]; nn = np.cross(co[i[1]] - co[i[0]], co[i[3]] - co[i[0]]); q = q if np.dot(nn, (co[i[0]] + co[i[1]]) / 2 - co[:8].mean(0)) > 0 else q[:, ::-1]; q = [list(x) for x in q]; q.append([40 + j for j in range(8)]); t.poner(P, 'metal', co, q, None, 'rifle')
    for s in (-1, 1):
        for f in np.linspace(.22, .78, max(3, int(alto / .014))): t.bm(P, 'metal', bloque((.0020, l * .74, .0036), .0008), M @ T((s * (w / 2 + .0002), f * alto * .10, z0 * f)), 'rifle')
        t.bm(P, 'hueco', bloque((.0012, .0040, alto * .62), .0004), M @ T((s * (w / 2 + .0004), l * .43 + alto * .05, z0 * .5)), 'rifle')
cargador('cargador', .058); cargador('cargador_largo', .120)
for s in (-1, 1): torneado(t, 'tambor', 'metal', [(0, -.036), (.044, -.036), (.052, -.032), (.054, -.026), (.054, .026), (.052, .032), (.044, .036), (0, .036)], T((s * .050, .172, -.125)) @ Rx(math.pi / 2), 34, 'rifle'); torneado(t, 'tambor', 'metal', [(.020, -.040), (.024, -.040), (.024, -.034), (.020, -.034)], T((s * .050, .172, -.125)) @ Rx(math.pi / 2), 24, 'rifle')
perfil_y('tambor', 'metal', [(y, oct_(.028, -.130, -.050, .004)) for y in (.130, .214)])
# Vendas de arpillera
for k, (y, rx, rz, z) in enumerate([(y, .0262, .0320, -.002) for y in np.arange(-.235, .03, .022)] + [(y, .0205, .0205, .088) for y in ()] + [(y, .0135, .0135, 0) for y in np.arange(-.56, -.29, .020)] + [(y, .0205, .0270, -.008) for y in np.arange(.41, .47, .02)]):
    a = np.linspace(0, 2 * np.pi, 33); P_ = [(rx * 1.03 * math.cos(b), y + .009 * math.sin(b + k) + .004 * math.sin(3 * b + k * 2), z + rz * 1.02 * math.sin(b)) for b in a]; cinta(t, 'arpillera', 'arpillera', P_, [(math.cos(b), 0, math.sin(b)) for b in a], .029, .0024, 'rifle')

if __name__ == '__main__':
    pickle.dump(dict(partes=t.partes), open(sys.argv[1], 'wb')); print({('%s/%s' % k): sum(sum(len(f) - 2 for f in m[1]) for m in v) for k, v in t.partes.items()})
