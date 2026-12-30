"""El soldado completo. python soldado.py <telas.npz> <salida.npz>
Guarda las piezas (malla, uv en metros, material y pesos) para revisar.py (foto) y exportar.py (GLB)."""
import sys, os, pickle
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from equipo import *
from telas import subdividida, pesos_grupo, normales

limpiar(); random.seed(3); rng = np.random.default_rng(3)
d = np.load(sys.argv[1]); c = C.Cuerpo(); g, inf = C.pose_rifle(c); W = pesos_grupo(c); posado = c.posar(g)
t = Taller(c, g, d); R, T_ = t.R, t.T
def hueso(k): return R[k] @ c.huesos[k][1] + T_[k]
def en_pose(k, p): return R[k] @ np.asarray(p, float) + T_[k]


def suaviza(co, fs, veces, peso=None, fijo=None):
    n = len(co); a = np.concatenate([[(f[i], f[(i + 1) % len(f)]) for i in range(len(f))] for f in fs]); a = np.concatenate([a, a[:, ::-1]])
    k = np.bincount(a[:, 0], minlength=n)[:, None]; co = co.copy().astype(float)
    for _ in range(veces):
        s = np.stack([np.bincount(a[:, 0], co[a[:, 1], j], n) for j in range(3)], 1) / np.maximum(k, 1)
        q = 1.0 if peso is None else peso[:, None]; co = co * (1 - .5 * q) + s * .5 * q
    return co


# --- Ropa simulada, con arrugas menudas encima ------------------------------------------------
def arrugar(co, fs, fuerza, sem):
    n = normales(co, fs); out = co.copy()
    for i, p in enumerate(co):
        v = Vector((p[0] * 15, p[1] * 15, p[2] * 21 + sem)); a = 1 - abs(noise.noise(v + 1.1 * noise.noise_vector(v * .7))) * 2
        b = noise.fractal(v * 3.1, 1.0, 2.1, 3); out[i] = p + n[i] * (max(0, a) ** 3 * .0045 + b * .0011) * fuerza[i]
    return out

for nom in ('camisa', 'pantalon'):
    co = d[nom + '_co'].astype(float); fs = d[nom + '_f']; w = {k: d[nom + '_w_' + k] for k in W}
    w = {k: v for k, v in w.items() if v.max() > .01}; tot = sum(w.values()); w = {k: v / np.maximum(tot, 1e-6) for k, v in w.items()}
    co = suaviza(co, fs, 1); f = np.ones(len(co))
    if nom == 'pantalon':
        co = suaviza(co, fs, 12, np.clip((.262 - co[:, 2]) / .03, 0, 1)); f = np.clip((co[:, 2] - .22) / .06, .1, 1)
    if nom == 'camisa':
        for l in 'LR':
            a_, b_ = hueso('wrist.' + l), hueso('lowerarm01.' + l); e_ = C.uni(b_ - a_); v_ = co - a_; s_ = v_ @ e_; r_ = v_ - s_[:, None] * e_; l_ = np.linalg.norm(r_, axis=1); m_ = (w.get('antebrazo.' + l, 0) + w.get('mano.' + l, 0) > .5) & (l_ < .12)
            tope = np.interp(s_, [-.05, 0, .025, .034, .075, .11], [.031, .0345, .0385, .0365, .048, .09]); k_ = np.where(m_ & (l_ > tope), tope / np.maximum(l_, 1e-6), 1.0); co = a_ + s_[:, None] * e_ + r_ * k_[:, None] if False else np.where(m_[:, None], a_ + s_[:, None] * e_ + r_ * k_[:, None], co)
    if nom == 'camisa': f = .35 + 1.5 * np.clip(sum(w.get(k, 0) for k in ('brazo.L', 'brazo.R', 'antebrazo.L', 'antebrazo.R')), 0, 1)
    co = arrugar(co, fs, f, 3 if nom == 'camisa' else 50)
    esc_uv = 1.0
    uv = d[nom + '_uv']; # las UV de MakeHuman a metros
    P = co[fs]; U = uv.reshape(-1, 4, 2); k = np.median(np.linalg.norm(P[:, 1] - P[:, 0], axis=1) / np.maximum(np.linalg.norm(U[:, 1] - U[:, 0], axis=1), 1e-9))
    ok = co[fs][:, :, 2].max(1) > (1.035 if nom == 'camisa' else 0)          # lo que va metido en el pantalón no se dibuja
    if nom == 'camisa': ok |= (np.abs(co[fs][:, :, 0]).mean(1) > .225)
    us = np.unique(fs[ok]); mp = np.zeros(len(co), int); mp[us] = np.arange(len(us)); uv = (uv * k).reshape(-1, 4, 2)[ok].reshape(-1, 2)
    t.poner(nom, 'camisa' if nom == 'camisa' else 'pantalon', co[us], mp[fs[ok]], uv, pesos={a: b[us] for a, b in w.items()})
    if nom == 'camisa': CAM, CAMF = co, fs
    else: PAN, PANF = co, fs
    # Costuras gruesas en puños
t.torso = BVHTree.FromPolygons([tuple(map(float, p)) for p in CAM], [tuple(map(int, f)) for f in CAMF]); t.pant = BVHTree.FromPolygons([tuple(map(float, p)) for p in PAN], [tuple(map(int, f)) for f in PANF])
bz_ = sum(d['camisa_w_' + k] for k in W if 'brazo' in k or 'mano' in k); t.tronco = BVHTree.FromPolygons([tuple(map(float, p)) for p in CAM], [tuple(map(int, f)) for f in CAMF if bz_[f].mean() < .45])


# --- Cabeza, ojos y manos ---------------------------------------------------------------------
def region(filtro, niveles, grupo='body'):
    fs = [f for f in c.grupos[grupo] if filtro(c.caras[f])]
    return subdividida('r', c.v0, [c.caras[f] for f in fs], [c.uv[i] for f in fs for i in c.cuv[f]], {**W, **{'mh_' + k: c.W[:, i] for i, k in enumerate(c.nombres)}}, niveles)

def posar_region(co, w):
    M = np.stack([w['mh_' + k] for k in c.nombres], 1); M /= np.maximum(M.sum(1, keepdims=True), 1e-6)
    p = c.posar(g, co, M); q = {k: w[k] for k in W if w[k].max() > .01}; s = sum(q.values()); return p, {k: v / np.maximum(s, 1e-6) for k, v in q.items()}

co, fs, uv, w = region(lambda f: c.v0[f, 2].mean() > 1.475 and abs(c.v0[f, 0]).mean() < .16, 1)
p, q = posar_region(co, w); CABEZA = (p, fs)
def uv_cabeza(p, fs):
    """Por ángulo y altura alrededor de la cabeza; la costura queda en la nuca. Igual que en piel.py"""
    a = np.arctan2(p[:, 0], -(p[:, 1] + .055)) / (2 * np.pi) + .5; v = (p[:, 2] - 1.45) / .40; out = []
    for f in fs:
        u = a[f].copy()
        if u.max() - u.min() > .5: u[u < .5] += 1.0
        out.extend(np.stack([u, v[f]], 1))
    return np.array(out, np.float32)
t.poner('cabeza', 'piel', p, fs, uv_cabeza(p, fs), pesos=q)
arbol_cabeza = BVHTree.FromPolygons([tuple(map(float, x)) for x in p], [tuple(f) for f in fs])
OJOS = {}
for l in 'lr':
    co, fs, uv, w = region(lambda f: True, 2, 'helper-%s-eye' % l); p, q = posar_region(co, w); OJOS[l] = p.mean(0); uv = np.array([[.5 + (p[i][0] - p[:, 0].mean()) / .030, .5 + (p[i][2] - 1.7186) / .030] for f in fs for i in f], np.float32); t.poner('cabeza', 'ojo', p, fs, uv, pesos={'cabeza': np.ones(len(p))})
print('ojos', OJOS, 'cabeza z', CABEZA[0][:, 2].min(), CABEZA[0][:, 2].max(), 'x', CABEZA[0][CABEZA[0][:, 2] > 1.7][:, 0].max(), 'y', CABEZA[0][CABEZA[0][:, 2] > 1.68][:, 1].min(), CABEZA[0][:, 1].max())

for L in 'LR':
    m = W['mano.' + L] + 0
    co, fs, uv, w = region(lambda f: (W['mano.' + L] + W['antebrazo.' + L])[f].mean() > .9 and W['mano.' + L][f].max() > .02, 1)
    p, q = posar_region(co, w); t.poner('manos', 'piel_mano', p, fs, uv, pesos=q)
    n = normales(p, fs); mw = w['mano.' + L]
    # Guante: un poco más grueso, con costuras y pliegues en los nudillos
    gr = np.array([noise.fractal(Vector((x * 60, y * 60, z * 60)), 1, 2, 3) for x, y, z in p])
    pg = p + n * (.0020 + .0007 * gr)[:, None]
    t.poner('guantes', 'guante', pg, fs, None, pesos=q)
    # Nudillera dura, protecciones de los dedos y puño con cierre
    dirm = C.uni(hueso('finger3-1.' + L) - hueso('wrist.' + L)); an = C.uni(hueso('finger2-1.' + L) - hueso('finger5-1.' + L)); arr = C.uni(np.cross(dirm, an) * (1 if L == 'R' else -1))
    arr = arr if np.dot(arr, R['wrist.' + L] @ np.array([0, 0, 1.0])) > 0 else -arr     # hacia el dorso
    G = BVHTree.FromPolygons([tuple(map(float, x)) for x in pg], [tuple(f) for f in fs])
    def dorso(p0, alto=.05):
        h = G.ray_cast(Vector(p0 + arr * alto), Vector(-arr)); return np.array(h[0]) if h[0] is not None else p0 + arr * .012
    a, b = hueso('finger2-1.' + L), hueso('finger5-1.' + L)
    X, Y, Z = [], [], []
    for u in np.linspace(-.12, 1.12, 26):
        fila = []
        for v in np.linspace(-1, 1, 11):
            q0 = a + (b - a) * u + dirm * (v * .013 - .004); s = dorso(q0); s = s + arr * (.0055 * max(0, 1 - abs(v) ** 3) * (1 - max(0, abs(u - .5) * 2 - .95) * 4) + .0022 * abs(math.sin((u * 3 + .5) * math.pi)) * (1 - v * v) + .0004); fila.append(s)
        X.append(fila)
    A = np.array(X); co, qd, uvq = rej(A[..., 0], A[..., 1], A[..., 2])
    if np.dot(np.cross(co[qd[0][1]] - co[qd[0][0]], co[qd[0][2]] - co[qd[0][0]]), arr) < 0: qd = qd[:, ::-1]
    t.poner('guantes', 'polimero', co, qd, None, 'mano.' + L)
    for k in range(2, 6):
        for tramo in (2,):
            a1, b1 = hueso('finger%d-%d.%s' % (k, tramo, L)), hueso('finger%d-%d.%s' % (k, tramo + 1, L)); e = C.uni(b1 - a1); nn = R['finger%d-%d.%s' % (k, tramo - 1, L)] @ np.linalg.inv(R['wrist.' + L]) @ arr; nn = C.uni(nn - e * np.dot(nn, e))
            for f_ in (.25, .6):
                h = G.ray_cast(Vector(a1 + (b1 - a1) * f_ + nn * .03), Vector(-nn)); 
                if h[0] is not None: t.bm('guantes', 'polimero', bloque((.0135, .0040, .0085), .0015), lugar(np.array(h[0]) + nn * .0006, np.cross(nn, e) * -1, e) @ Matrix.Rotation(0, 4, 'X'), 'mano.' + L)
    mu, e = hueso('wrist.' + L), C.uni(hueso('wrist.' + L) - hueso('lowerarm01.' + L))
    # Puño del guante sobre la muñeca
    P_, N_ = [], []
    u1 = C.uni(np.cross(e, arr)); u2 = np.cross(e, u1); S = BVHTree.FromPolygons([tuple(map(float, x)) for x in np.concatenate([pg])], [tuple(f) for f in fs])
    for a_ in np.linspace(0, 2 * np.pi, 33):
        dd = u1 * math.cos(a_) + u2 * math.sin(a_); o_ = mu - e * .004; h = S.ray_cast(Vector(o_ + dd * .09), Vector(-dd)); rr = .09 - h[3] if h[0] is not None else .031; P_.append(o_ + dd * (min(rr, .040) + .0012)); N_.append(dd)
    P_ = np.array(P_); cinta(t, 'guantes', 'correa', P_, N_, .026, .0024, 'mano.' + L)
    t.bm('guantes', 'polimero', bloque((.020, .004, .024), .002), lugar(P_[8] + N_[8] * .003, np.cross(N_[8], e), e), 'mano.' + L)
print('manos')


# --- Pantalón: bolsillos de carga, rodilleras, costuras -------------------------------------
def en_pierna(L, ang, z):
    """Punto del pantalón alrededor del eje de esa pierna, y su normal."""
    s = 1 if L == 'L' else -1; a, b, e = hueso('upperleg01.' + L), hueso('lowerleg01.' + L), hueso('foot.' + L)
    k = np.interp(z, [e[2], b[2], a[2]], [0, 1, 2]); eje = np.array([np.interp(z, [e[2], b[2], a[2]], [e[i], b[i], a[i]]) for i in range(2)])
    dd = Vector((math.cos(ang), math.sin(ang), 0)); h = t.pant.ray_cast(Vector((eje[0], eje[1], z)) + dd * .30, -dd)
    q = np.array(h[0]) if h[0] is not None and h[3] < .30 else np.array([eje[0] + dd.x * .08, eje[1] + dd.y * .08, z]); return q, np.array(dd)

def parche_en(L, a0, a1, z0, z1, alto, n=(22, 22), sup=2.4, forma=None, suav=6):
    """Pieza acolchada pegada a la pierna: rejilla de ángulo y altura, levantada en el centro."""
    A, Z = np.meshgrid(np.linspace(a0, a1, n[0]), np.linspace(z0, z1, n[1])); P = np.zeros((*A.shape, 3)); N = np.zeros_like(P)
    for i in range(A.shape[0]):
        for j in range(A.shape[1]): P[i, j], N[i, j] = en_pierna(L, A[i, j], Z[i, j])
    for _ in range(suav): Q = np.pad(P, ((1, 1), (1, 1), (0, 0)), mode='edge'); P = (Q[:-2, 1:-1] + Q[2:, 1:-1] + Q[1:-1, :-2] + Q[1:-1, 2:]) / 4
    U = np.linspace(-1, 1, n[0])[None] * np.ones((n[1], 1)); V = np.linspace(-1, 1, n[1])[:, None] * np.ones((1, n[0]))
    return P, N, U, V

for L in 'LR':
    s = 1 if L == 'L' else -1; fuera = 0 if L == 'L' else math.pi; frente = -math.pi / 2
    # Bolsillo de carga con fuelle y solapa
    a0, a1 = (fuera - 1.05, fuera + .42) if L == 'L' else (fuera - .42, fuera + 1.05)
    for (z0, z1, al, sem) in ((.665, .835, .021, 1), (.795, .862, .028, 2)):
        P, N, U, V = parche_en(L, a0, a1, z0, z1, al)
        e = np.minimum(1 - np.abs(U), 1 - np.abs(V)); h = al * np.sqrt(1 - (1 - np.clip(e / .16, 0, 1)) ** 2) * (1 + .25 * fbm(U * 2 + sem + s, V * 2, 4, 6)) - .002
        S = P + N * h[..., None]; co, qd, uvq = rej(S[..., 0], S[..., 1], S[..., 2]); n0 = np.cross(co[qd[200][1]] - co[qd[200][0]], co[qd[200][3]] - co[qd[200][0]])
        if np.dot(n0, N.reshape(-1, 3)[qd[200][0]]) < 0: qd = qd[:, ::-1]; uvq = uvq.reshape(-1, 4, 2)[:, ::-1].reshape(-1, 2)
        t.poner('pantalon', 'pantalon', co, qd, uvq + 3.1 * sem, 'muslo.' + L)
    for a_ in (a0 + .35, a1 - .35):
        q0, n0 = en_pierna(L, a_, .812); t.bm('pantalon', 'boton', caja_bm((.012, .003, .012), .0028, 3), lugar(q0 + n0 * .0295, np.cross(n0, [0, 0, 1]) * -1), 'muslo.' + L)
    # Costura del costado
    for a_ in (fuera,): cinta(t, 'pantalon', 'pantalon', [en_pierna(L, a_, z)[0] + en_pierna(L, a_, z)[1] * .0006 for z in np.linspace(.98, .56, 26)], [en_pierna(L, a_, z)[1] for z in np.linspace(.98, .56, 26)], .010, .0016, 'muslo.' + L)
    # Rodillera
    zr = hueso('lowerleg01.' + L)[2] - .005; fr = frente + s * .10
    P, N, U, V = parche_en(L, fr - .95, fr + .95, zr - .115, zr + .105, .03, (31, 35), suav=14)
    r = (np.abs(U) ** 3.2 + np.abs(V) ** 3.6); e = np.clip((1 - r) / .28, 0, 1); al = .020 * np.sqrt(1 - (1 - e) ** 2)
    nerv = .0032 * np.clip(np.cos(V * math.pi * 2.6) * 3, -1, 1) * np.clip((.62 - np.abs(U)) / .12, 0, 1) * np.clip((.78 - np.abs(V)) / .1, 0, 1)
    hondo = -.0035 * np.exp(-((np.abs(U) - .72) / .045) ** 2) * (np.abs(V) < .8)
    S = P + N * (al + (nerv + hondo) * (e > .5) - .004 * (e <= 0))[..., None]; co, qd, uvq = rej(S[..., 0], S[..., 1], S[..., 2]); n0 = np.cross(co[qd[400][1]] - co[qd[400][0]], co[qd[400][3]] - co[qd[400][0]])
    if np.dot(n0, N.reshape(-1, 3)[qd[400][0]]) < 0: qd = qd[:, ::-1]
    # Se reparte entre muslo y pierna para que doble con la rodilla
    pz = np.clip((co[:, 2] - zr + .02) / .10, 0, 1) * .45; t.poner('rodilleras', 'rodillera', co, qd, None, pesos={'muslo.' + L: pz.astype(np.float32), 'pierna.' + L: (1 - pz).astype(np.float32)})
    ce = (np.array(hueso('lowerleg01.' + L)[:2]));
    for dz, hu in ((.070, 'muslo.' + L), (-.080, 'pierna.' + L)):
        vuelta(t, 'rodilleras', 'correa', zr + dz, 0, 2 * math.pi, .030, .0016, .0024, t.pant, tuple(hueso('lowerleg01.' + L)[:2]), hu, 48, dentro=True)
print('pantalon')


# --- Botas -----------------------------------------------------------------------------------
for L in 'LR':
    s = 1 if L == 'L' else -1
    co, fs, uv, w = region(lambda f: c.v0[f, 2].mean() < .285 and s * c.v0[f, 0].mean() > 0, 1)
    p, q = posar_region(co, w); n = normales(p, fs)
    tobillo = hueso('foot.' + L); ejey = C.uni((hueso('toe2-1.' + L) if 'toe2-1.' + L in c.huesos else hueso('toe1-1.' + L)) - tobillo); ejey[2] = 0; ejey = C.uni(ejey); ejex = np.array([-ejey[1], ejey[0], 0])
    a = (p - tobillo) @ ejey; b = (p - tobillo) @ ejex
    dedos = np.clip((a - .075) / .05, 0, 1)
    p2 = suaviza(p, fs, 22, dedos); p2 = suaviza(p2, fs, 5)            # los dedos se funden en una puntera
    n = normales(p2, fs); z = p2[:, 2]
    gordo = .0085 - .002 * dedos + .002 * np.clip((z - .10) / .05, 0, 1) - .009 * np.clip((z - .165) / .05, 0, 1)
    p3 = p2 + n * gordo[:, None]
    # La puntera sube y queda redonda; la caña es algo más ancha arriba
    alto_min = np.interp(a, [-.09, .02, .10, .19], [.09, .115, .078, .060]); top = (n[:, 2] > .2)
    p3 = suaviza(p3, fs, 2); p3[:, 2] = np.maximum(p3[:, 2], .004)
    # Pliegues del cuero en el empeine y el tobillo
    ple = np.exp(-((a - .055) / .035) ** 2) * (z > .05) * .0022 * np.sin(a * 420 + 2 * np.sin(b * 60)) + np.exp(-((z - .135) / .03) ** 2) * .0016 * np.sin(z * 480 + b * 30)
    n = normales(p3, fs); p3 = p3 + n * ple[:, None]
    # Solo la bota, sin lo que tapa el pantalón
    ok = [f for f in fs if p3[f, 2].max() < .285]; us = sorted({i for f in ok for i in f}); mp = {x: k for k, x in enumerate(us)}
    B = p3[us]; Bf = [[mp[i] for i in f] for f in ok]; Bw = {k: (v[us]) for k, v in q.items()}
    B[:, 2] += .022                                                                       # sitio para la suela
    pesob = {'pierna.' + L: np.clip((B[:, 2] - .105) / .06, 0, 1).astype(np.float32)}; pesob['pie.' + L] = 1 - pesob['pierna.' + L]
    t.poner('botas', 'bota', B, Bf, None, pesos=pesob)
    ab = BVHTree.FromPolygons([tuple(map(float, x)) for x in B], [tuple(f) for f in Bf])
    # Suela: el contorno del pie, con tacos
    bajo = B[B[:, 2] < .050]; A_, B_ = (bajo - tobillo) @ ejey, (bajo - tobillo) @ ejex
    from scipy.spatial import ConvexHull
    H = np.stack([A_, B_], 1); H = H[ConvexHull(H).vertices]; ce = H.mean(0); ang = np.arctan2(H[:, 1] - ce[1], H[:, 0] - ce[0]); o_ = np.argsort(ang); H = H[o_]; ang = ang[o_]
    th = np.linspace(-np.pi, np.pi, 72, endpoint=False); rr = np.interp(th, np.concatenate([ang - 2 * np.pi, ang, ang + 2 * np.pi]), np.tile(np.linalg.norm(H - ce, axis=1), 3)); 
    for _ in range(3): rr = (np.roll(rr, 1) + rr * 2 + np.roll(rr, -1)) / 4
    CX, CY = ce[0] + rr * np.cos(th), ce[1] + rr * np.sin(th)
    # Cintura del arco
    CY = ce[1] + (CY - ce[1]) * (1 - .10 * np.exp(-((CX - .015) / .035) ** 2))
    niv = [(0.0, .93), (.002, .985), (.012, 1.0), (.020, 1.0), (.0215, 1.035), (.028, 1.045), (.036, 1.03), (.041, .99), (.0415, .93)]
    X = np.stack([ce[0] + (CX - ce[0]) * k + 0 * z_ for z_, k in niv]); Y = np.stack([ce[1] + (CY - ce[1]) * k for z_, k in niv]); Z = np.stack([np.full(72, z_) + .010 * np.clip((X[0] - .12) / .09, 0, 1) ** 2 for z_, k in niv])
    taco = (np.sin(np.arange(72) * 2 * np.pi / 72 * 24) > 0); X[1:4] += (np.cos(th) * .0030)[None] * taco; Y[1:4] += (np.sin(th) * .0030)[None] * taco
    Pw = tobillo[None, None] * np.array([1, 1, 0]) + X[..., None] * ejey + Y[..., None] * ejex + Z[..., None] * np.array([0, 0, 1.0])
    co, qd, uvq = rej(Pw[..., 0], Pw[..., 1], Pw[..., 2], True)
    cd = np.cross(co[qd[0][1]] - co[qd[0][0]], co[qd[0][3]] - co[qd[0][0]]); fuera_ = co[qd[0][0]] - (tobillo * [1, 1, 0] + ce[0] * ejey + ce[1] * ejex)
    if np.dot(cd, fuera_) < 0: qd = qd[:, ::-1]
    qd = [list(x) for x in qd]; m_ = len(niv); qd.append(list(range(72))); qd.append([(m_ - 1) * 72 + k for k in range(72)][::-1])
    t.poner('botas', 'suela', co, qd, None, 'pie.' + L)
    # Puntera y contrafuerte: del contorno de la suela hacia arriba, hasta juntarse con la caña
    def ancho_en(aa):
        k = np.abs(CX - aa) < .010; izq_ = CY[k & (CY < ce[1])]; de_ = CY[k & (CY >= ce[1])]
        return (izq_.mean() if len(izq_) else ce[1], de_.mean() if len(de_) else ce[1])
    fin = CX.max() - .002; ini = .035; filas = []
    for u_ in np.linspace(0, 1, 30):
        aa = ini + (fin - ini) * (1 - (1 - u_) ** 1.6); i_, d_ = ancho_en(min(aa, fin - .012)); f_ = math.sqrt(max(0, 1 - max(0, (aa - (fin - .060)) / .060) ** 2.6)); cy = (i_ + d_) / 2; me = (d_ - i_) / 2 * .955 * max(f_, .02) if aa > fin - .060 else (d_ - i_) / 2 * .955
        h_ = ab.ray_cast(Vector(tobillo * [1, 1, 0] + ejey * aa + ejex * cy + np.array([0, 0, .3])), Vector((0, 0, -1))); H_ = float(np.interp(aa, [.02, .05, .09, .14, fin - .035], [.108, .094, .078, .071, .066]))
        if aa < .085 and h_[0] is not None: H_ = max(H_, h_[0].z - .001)
        H_ = .036 + (H_ - .036) * max(f_, .0); fila = []
        for ph in np.linspace(0, np.pi, 25):
            cs, sn = math.cos(ph), math.sin(ph); x_ = -math.copysign(abs(cs) ** .78, cs) * me; z_ = .034 + (H_ - .034) * abs(sn) ** .72
            z_ += .0010 * math.sin(aa * 390) * math.exp(-((aa - .070) / .016) ** 2) * sn
            fila.append(tobillo * [1, 1, 0] + ejey * aa + ejex * (cy + x_) + np.array([0, 0, z_]))
        filas.append(fila)
    A = np.array(filas); co, qd, uvq = rej(A[..., 0], A[..., 1], A[..., 2]); k_ = qd[24 * 15 + 12]; n0 = np.cross(co[k_[1]] - co[k_[0]], co[k_[3]] - co[k_[0]])
    if n0[2] < 0: qd = qd[:, ::-1]
    t.poner('botas', 'bota', co, qd, None, 'pie.' + L)
    A = []
    for z_, k_ in ((.034, .975), (.050, .965), (.066, .93), (.084, None), (.105, None)):
        fila = []
        for q_ in range(72):
            base = tobillo * [1, 1, 0] + ejey * (ce[0] + (CX[q_] - ce[0]) * (k_ or .93)) + ejex * (ce[1] + (CY[q_] - ce[1]) * (k_ or .93))
            if k_ is None:
                o = tobillo * [1, 1, 0] + ejey * min(CX[q_], .05) * .2; dd = base - o; dd[2] = 0; l_ = np.linalg.norm(dd); dd /= l_; h_ = ab.ray_cast(Vector(o + dd * .16 + np.array([0, 0, z_])), Vector(-dd)); base = np.array(h_[0]) + dd * (.0022 if z_ < .1 else -.001) if h_[0] is not None else base
            base[2] = z_; fila.append(base)
        A.append(fila)
    A = np.array(A); sel = [q_ for q_ in range(72) if CX[q_] < .075]; i0 = next(k for k in range(72) if CX[k] < .075 and CX[k - 1] >= .075); orden = [(i0 + k) % 72 for k in range(len(sel))]; A = A[:, orden]
    for _ in range(3): A[1:-1] = (A[:-2] + 2 * A[1:-1] + A[2:]) / 4
    co, qd, uvq = rej(A[..., 0], A[..., 1], A[..., 2]); k_ = qd[len(orden) // 2]; n0 = np.cross(co[k_[1]] - co[k_[0]], co[k_[3]] - co[k_[0]])
    if np.dot(n0, co[k_[0]] - tobillo) < 0: qd = qd[:, ::-1]
    t.poner('botas', 'bota2', co, qd, None, 'pie.' + L)
    # Lengüeta y cordones
    def sobre(aa, bb, zz, dd):
        o = tobillo * [1, 1, 0] + ejey * aa + ejex * bb + np.array([0, 0, zz]); h = ab.ray_cast(Vector(o - np.array(dd) * .2), Vector(dd)); return (np.array(h[0]), np.array(h[1])) if h[0] is not None else (None, None)
    # Lengüeta, ojales y cordones: sube por el empeine y la caña
    fr = []
    for k in np.linspace(0, 1, 15):
        if k < .5: aa, zz, dd = .098 - k * .115, .22, (0, 0, -1)
        else: aa, zz, dd = .3, .098 + .022 + (k - .5) * .19, tuple(-ejey)
        if k < .5: o = tobillo * [1, 1, 0] + ejey * aa + np.array([0, 0, .3]); h = ab.ray_cast(Vector(o), Vector((0, 0, -1)))
        else: o = tobillo * [1, 1, 0] + ejey * .3 + np.array([0, 0, zz]); h = ab.ray_cast(Vector(o), Vector(-ejey))
        if h[0] is not None: fr.append((np.array(h[0]), aa, k))
    F_ = np.array([x[0] for x in fr]); 
    for _ in range(2): F_[1:-1] = (F_[:-2] + 2 * F_[1:-1] + F_[2:]) / 4
    tg = np.gradient(F_, axis=0); tg /= np.linalg.norm(tg, axis=1)[:, None]; nr = np.cross(ejex, tg); nr = nr * np.sign((nr @ (ejey * .7 + np.array([0, 0, .7]))))[:, None]
    hu = lambda k: 'pie.' + L if F_[k][2] < .13 else 'pierna.' + L
    peso_f = lambda P: {'pierna.' + L: np.clip((P[:, 2] - .105) / .06, 0, 1).astype(np.float32), 'pie.' + L: 1 - np.clip((P[:, 2] - .105) / .06, 0, 1).astype(np.float32)}
    cinta(t, 'botas', 'bota2', F_ - nr * .0010, nr, .046, .0025, 'pierna.' + L)
    t.partes[('botas', 'bota2')][-1] = (*t.partes[('botas', 'bota2')][-1][:3], peso_f(t.partes[('botas', 'bota2')][-1][0]))
    for lado in (-1, 1):
        Q = []; 
        for k in range(len(F_)):
            o = F_[k] + ejex * lado * .026 + nr[k] * .03; h = ab.ray_cast(Vector(o), Vector(-nr[k])); Q.append(np.array(h[0]) if h[0] is not None else F_[k] + ejex * lado * .026)
        Q = np.array(Q); cinta(t, 'botas', 'bota', Q + nr * .001, nr + ejex * lado * .45, .019, .0030, 'pie.' + L); u_ = t.partes[('botas', 'bota')][-1]; t.partes[('botas', 'bota')][-1] = (*u_[:3], peso_f(u_[0]))
        if lado < 0: Q1 = Q
        else: Q2 = Q
    for k in range(1, len(F_) - 1):
        for x_, y_ in ((Q1[k], Q2[min(k + 1, len(F_) - 1)]), (Q2[k], Q1[min(k + 1, len(F_) - 1)])):
            med = (F_[k] + F_[min(k + 1, len(F_) - 1)]) / 2 + nr[k] * .0062; cuerda3(t, 'botas', 'cordon', [x_ + nr[k] * .0055, med, y_ + nr[k] * .0055], .0021, 6, hu(k), 9)
        for x_ in (Q1[k], Q2[k]): torneado(t, 'botas', 'metal', [(0, .001), (.0038, .001), (.0042, .003), (.0022, .0042), (0, .0036)], lugar(x_ + nr[k] * .003, ejex, nr[k]), 10, hu(k))
    # Lazo
    q0 = F_[-3] + nr[-3] * .008
    for lado in (-1, 1): cuerda3(t, 'botas', 'cordon', [q0, q0 + ejex * lado * .018 + np.array([0, 0, .006]) + nr[-3] * .006, q0 + ejex * lado * .030 + np.array([0, 0, -.012]) + nr[-3] * .008, q0 + ejex * lado * .012 + np.array([0, 0, -.006]) + nr[-3] * .006, q0], .0017, 6, 'pierna.' + L, 16); cuerda3(t, 'botas', 'cordon', [q0, q0 + ejex * lado * .012 + np.array([0, 0, -.022]) + nr[-3] * .006, q0 + ejex * lado * .016 + np.array([0, 0, -.045]) + nr[-3] * .002], .0016, 6, 'pierna.' + L, 8)
    # Cuello acolchado y tira del talón
    vuelta_z = .196
    P_ = []; N_ = []
    for a_ in np.linspace(0, 2 * np.pi, 41):
        dd = Vector((math.cos(a_), math.sin(a_), 0)); o = Vector((*(hueso('foot.' + L)[:2] * .72 + hueso('lowerleg01.' + L)[:2] * .28), vuelta_z)); h = ab.ray_cast(o + dd * .15, -dd); rr_ = .15 - h[3] if h[0] is not None else .06; P_.append(np.array(o + dd * rr_)); N_.append(np.array(dd))
    cinta(t, 'botas', 'bota2', np.array(P_), N_, .040, .0050, 'pierna.' + L)
    P_ = []; N_ = []
    for zz in np.linspace(.095, .205, 12):
        o = Vector(tobillo * [1, 1, 0] - ejey * .25 + np.array([0, 0, zz])); h = ab.ray_cast(o, Vector(ejey)); 
        if h[0] is not None: P_.append(np.array(h[0])); N_.append(-ejey)
    if len(P_) > 3: cinta(t, 'botas', 'bota2', np.array(P_) , N_, .030, .0030, 'pierna.' + L); u_ = t.partes[('botas', 'bota2')][-1]; t.partes[('botas', 'bota2')][-1] = (*u_[:3], peso_f(u_[0]))
print('botas')


# --- Cinturón, pistolera y cuchillo ------------------------------------------------------------
ZC = 1.040
cen = (0, .02)
Pc = vuelta(t, 'cinturon', 'chaleco', ZC, 0, 2 * math.pi, .066, .006, .0070, t.pant, cen, n=90, suave=10)
Pc2 = vuelta(t, 'cinturon', 'correa', ZC, 0, 2 * math.pi, .040, .0135, .0026, t.pant, cen, n=90, suave=10)
xh, yh = Pc2(1.5 * math.pi); hebilla(t, 'cinturon', (0, yh - .004, ZC), e=1.55, mat='metal')
def en_faja(ang, sale=0): x, y = Pc(ang % (2 * math.pi)); return (x + math.cos(ang) * sale, y + math.sin(ang) * sale, 0), (-math.sin(ang), math.cos(ang), 0)
def bolsa_faja(ang, m, dz, mat, sem, solapa=True):
    p0, tx = en_faja(ang); x = Vector(tx); fr = Vector((math.cos(ang), math.sin(ang), 0)); M = lugar((p0[0], p0[1], ZC + dz), x) 
    # `lugar` pone y = z × x; el frente de la bolsa es -y
    if (M.to_3x3() @ Vector((0, -1, 0))).dot(fr) < 0: M = lugar((p0[0], p0[1], ZC + dz), -x)
    M = M @ Matrix.Translation((0, -m[1] / 2, 0)); t.bm('cinturon', mat, bolsa(m, .012, .12, .002, sem, 12), M)
    if solapa:
        t.bm('cinturon', mat, bolsa((m[0] * 1.05, m[1] * 1.10, m[2] * .40), .010, .06, .0016, sem + 9, 10), M @ Matrix.Translation((0, -.002, m[2] * .34)))
        cinta(t, 'cinturon', 'correa', [tuple(M @ Vector(q)) for q in [(0, -m[1] * .62, m[2] * .40), (0, -m[1] * .66, m[2] * .15), (0, -m[1] * .66, -m[2] * .08)]], [tuple(M.to_3x3() @ Vector((0, -1, 0)))] * 3, .022, .0022)
        hebilla(t, 'cinturon', tuple(M @ Vector((0, -m[1] * .70, m[2] * .06))), tuple(M.to_3x3() @ Vector((1, 0, 0))), e=.8)
bolsa_faja(-.35, (.100, .055, .125), -.030, 'bolsa', 11); bolsa_faja(-.85, (.080, .042, .110), -.022, 'chaleco', 12)
bolsa_faja(-2.42, (.078, .040, .105), -.020, 'bolsa', 13); bolsa_faja(.35, (.110, .065, .150), -.035, 'chaleco', 14); bolsa_faja(math.pi - .55, (.12, .07, .15), -.035, 'bolsa', 15); bolsa_faja(1.35, (.13, .06, .12), -.02, 'chaleco', 16)

L = 'R'; q0, n0 = en_pierna(L, math.pi + .12, .845); h0 = hueso('upperleg01.R')
M = lugar(q0 + n0 * .012, (0, -1, 0), (0, .06, 1))
t.bm('pistolera', 'polimero', bolsa((.105, .012, .150), .006, .15, .0005, 21, 10), lugar(q0 + n0 * .010, (0, -1, 0), (.03, 0, 1)))
MF = lugar(q0 + n0 * .036, (0, -1, 0), (.02, -.10, 1))
for m_, ps, r_ in (((.044, .034, .150), (0, 0, -.010), .008), ((.040, .036, .050), (0, 0, -.095), .010), ((.062, .030, .070), (.012, 0, .030), .009)): t.bm('pistolera', 'polimero', caja_bm(m_, r_, 4), MF @ Matrix.Translation(ps))
t.bm('pistola_funda', 'metal', caja_bm((.030, .024, .075), .005, 3), MF @ Matrix.Translation((-.006, 0, .095)) @ Matrix.Rotation(.28, 4, 'Y')); t.bm('pistola_funda', 'metal', caja_bm((.058, .023, .026), .004, 3), MF @ Matrix.Translation((.006, 0, .066)))
for dz in (.045, -.050): vuelta(t, 'pistolera', 'correa', .845 + dz, 0, 2 * math.pi, .034, .0022, .0026, t.pant, tuple((hueso('upperleg01.R') * .65 + hueso('lowerleg01.R') * .35)[:2]), 'muslo.R', 56, dentro=True)
cinta(t, 'pistolera', 'correa', [en_faja(math.pi + .15, .004)[0][:2] + (ZC - .02,), tuple(q0 + n0 * .020 + np.array([0, 0, .13])), tuple(q0 + n0 * .017 + np.array([0, 0, .06]))], [(-1, 0, .1)] * 3, .042, .003, pasos=14)
for k in list(t.partes):
    if k[0] in ('pistolera', 'pistola_funda'): t.partes[k] = [(a, b, cc, {'muslo.R': np.clip((1.00 - a[:, 2]) / .07, 0, 1).astype(np.float32), 'cuerpo': 1 - np.clip((1.00 - a[:, 2]) / .07, 0, 1).astype(np.float32)}) for a, b, cc, e in t.partes[k]]
q0, n0 = en_pierna('L', -.55, .895); MK = lugar(q0 + n0 * .040, (-n0[1], n0[0], 0), (.03, 0, 1))
t.bm('cuchillo', 'polimero', caja_bm((.036, .013, .165), .005, 3), MK @ Matrix.Translation((0, 0, -.06)), 'muslo.L'); t.bm('cuchillo', 'hoja', caja_bm((.052, .016, .010), .003, 2), MK @ Matrix.Translation((0, 0, .028)), 'muslo.L')
torneado(t, 'cuchillo', 'mango', [(0, .030), (.0125, .030), (.0135, .045), (.0115, .062), (.0140, .085), (.0125, .110), (.0145, .125), (.010, .134), (0, .135)], MK, 18, 'muslo.L', ovalo=.72)
print('cinturon')

pickle.dump(dict(partes=t.partes, info={k: np.array(v) for k, v in inf.items()}, articulaciones={k: hueso(k) for k in ('upperarm01.L', 'upperarm01.R', 'lowerarm01.L', 'lowerarm01.R', 'wrist.L', 'wrist.R', 'upperleg01.L', 'upperleg01.R', 'lowerleg01.L', 'lowerleg01.R', 'foot.L', 'foot.R', 'head', 'neck01', 'root', 'spine01')}, ojos=OJOS), open(sys.argv[2] + '.1', 'wb'))
import soldado2; soldado2.hacer(globals())
pickle.dump(dict(partes=t.partes, info={k: np.array(v) for k, v in inf.items()}, articulaciones={k: hueso(k) for k in ('upperarm01.L', 'upperarm01.R', 'lowerarm01.L', 'lowerarm01.R', 'wrist.L', 'wrist.R', 'upperleg01.L', 'upperleg01.R', 'lowerleg01.L', 'lowerleg01.R', 'foot.L', 'foot.R', 'head', 'neck01', 'root', 'spine01')}, ojos=OJOS), open(sys.argv[2], 'wb'))
tot = {k: sum(sum(len(f) - 2 for f in m[1]) for m in v) for k, v in t.partes.items()}
print('triángulos', sum(tot.values()), {('%s/%s' % k): v for k, v in tot.items()})
