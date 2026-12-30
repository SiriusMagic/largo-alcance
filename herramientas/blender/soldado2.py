"""Chaleco, cuello, cabeza y mochila. Lo llama soldado.py con sus variables."""
from equipo import *


def sombrero(t, G):
    """Sombrero de ala con tiras de camuflaje."""
    HC = np.array([0, -.046, 1.783]); inc = Matrix.Rotation(.05, 4, 'X')
    base = Matrix.Translation(Vector(HC)) @ inc
    a = np.linspace(0, 2 * np.pi, 96, endpoint=False)
    # Copa
    perfil = [(0.000, .1015), (.012, .1035), (.030, .1035), (.052, .1000), (.066, .0920), (.074, .0800), (.0785, .060), (.0800, .030), (.0805, .001)]
    Z_ = np.interp(np.linspace(0, 8, 34), range(9), [p[0] for p in perfil]); R_ = np.interp(np.linspace(0, 8, 34), range(9), [p[1] for p in perfil])
    R, A = np.meshgrid(R_, a, indexing='ij'); H = np.meshgrid(Z_, a, indexing='ij')[0]
    ar = 1 + .030 * fbm(np.cos(A) * 2.2 + 3, np.sin(A) * 2.2 + H * 22, 4, 3) + .012 * fbm(np.cos(A) * 7, np.sin(A) * 7 + H * 60, 3, 9)
    X, Y, Z = R * np.cos(A) * .90 * ar, R * np.sin(A) * 1.11 * ar, H + .004 * fbm(np.cos(A) * R * 30, np.sin(A) * R * 30, 4, 12) * (R < .09)
    co, q, uv = rej(*girar(X, Y, Z, base), True); t.poner('boonie', 'sombrero', co, q, uv, 'cabeza')
    # Costura y cinta con presillas
    def aro(z, r, w, g, mat, n=96, alza=None):
        P, N = [], []
        for k in range(n + 1):
            b = 2 * math.pi * k / n; s = 0 if alza is None else alza(b); p = Vector(((r + s) * math.cos(b) * .90, (r + s) * math.sin(b) * 1.11, z)); P.append(tuple(base @ p)); N.append(tuple(base.to_3x3() @ Vector((math.cos(b), math.sin(b), .1))))
        cinta(t, 'boonie', mat, P, N, w, g, 'cabeza')
    aro(.019, .1045, .022, .0022, 'correa', 120, lambda b: .0035 * max(0, math.sin(b * 11)) ** .5 if math.sin(b * 11) > 0 else 0)
    # Ala ondulada y caída
    rr = np.linspace(0, 1, 16); R, A = np.meshgrid(rr, a, indexing='ij')
    onda = .012 * np.sin(A * 2 + .9) + .007 * np.sin(A * 3 + 2.2) + .006 * np.sin(A * 5 + .4)
    ra = .100 + R * (.056 + .004 * np.sin(A * 4 + 1)); X = ra * np.cos(A) * (.90 + .06 * R); Y = ra * np.sin(A) * (1.11 - .06 * R); Z = .002 - .026 * R ** 1.25 + onda * R ** 1.4 + .0022 * fbm(X * 40, Y * 40, 3, 4) - .006 * R * (np.sin(A) < -.5)
    for s, inv in ((.0016, False), (-.0016, True)):
        co, q, uv = rej(*girar(X, Y, Z + s, base), True); co_n = np.cross(co[q[300][1]] - co[q[300][0]], co[q[300][3]] - co[q[300][0]])
        if (co_n[2] < 0) != inv: q = q[:, ::-1]; uv = uv.reshape(-1, 4, 2)[:, ::-1].reshape(-1, 2)
        t.poner('boonie', 'sombrero', co, q, uv, 'cabeza')
    P, N = [], []
    for k in range(97):
        b = k % 96; P.append(tuple(base @ Vector((X[-1, b], Y[-1, b], Z[-1, b])))); N.append(tuple(base.to_3x3() @ Vector((math.cos(a[b]), math.sin(a[b]), -.35))))
    cuerda3(t, 'boonie', 'sombrero', P, .0026, 6, 'cabeza')
    for k in (3, 6, 9, 12): cinta(t, 'boonie', 'correa', [tuple(base @ Vector((X[k, b % 96], Y[k, b % 96], Z[k, b % 96] + .0016))) for b in range(97)], [(0, 0, 1)] * 97, .0014, .0006, 'cabeza')
    # Tiras: retazos de tela atados a la cinta y a la copa, con puntas que sobresalen
    r = np.random.default_rng(12)
    for k in range(150):
        b = r.uniform(0, 2 * np.pi); h = abs(r.normal(.018, .030)); h = min(h, .084); R0 = float(np.interp(h, Z_, R_)) + .003; fuera = Vector((math.cos(b), math.sin(b), .10 + max(0, h - .03) * 16)).normalized(); tan = Vector((-math.sin(b), math.cos(b), 0))
        p = Vector((R0 * math.cos(b) * .90, R0 * math.sin(b) * 1.11, h)); l = r.uniform(.026, .062); d = (tan * r.uniform(-1, 1) + fuera * r.uniform(.05, .75) + Vector((0, 0, r.uniform(-.55, .65)))).normalized(); w = r.uniform(.006, .013); cae = r.uniform(.2, 1.1)
        P, N, An = [], [], []
        for s in np.linspace(0, 1, 7):
            q = p + d * l * s + Vector((0, 0, -cae * .022 * s * s)) + fuera * (.006 * math.sin(s * 2.6)); P.append(tuple(base @ q)); N.append(tuple(base.to_3x3() @ (fuera + tan * .3 * math.sin(s * 5 + k)))); An.append(w * (1 - .75 * s ** 2.5) * (1 + .25 * math.sin(s * 9 + k)))
        cinta(t, 'boonie', ('tira', 'tira2', 'sombrero')[k % 3], P, N, An, .0009, 'cabeza')


def auriculares(t, G):
    for s in (-1, 1):
        M = lugar((s * .0885, -.040, 1.706), (0, -s, 0), (0, .05, 1)) @ Matrix.Rotation(0, 4, 'Z')
        S = Matrix.Translation((s * .088, -.040, 1.704)) @ Matrix.Rotation(s * math.pi / 2, 4, 'Y') @ Matrix.Rotation(0, 4, 'Z')
        def copa(perfil, mat, e=(1, 1), n=36):
            q = np.array(perfil); a = np.linspace(0, 2 * np.pi, n, endpoint=False); R, A = np.meshgrid(q[:, 0], a, indexing='ij'); H = np.meshgrid(q[:, 1], a, indexing='ij')[0]; sg = lambda v: np.sign(v) * np.abs(v) ** .72
            X, Y, Z = girar(R * sg(np.cos(A)) * 1.22 * e[0], R * sg(np.sin(A)) * .92 * e[1], H, S); co, qd, uv = rej(X, Y, Z, True); t.poner('auricular', mat, co, qd, None, 'cabeza')
        copa([(.020, -.004), (.034, -.005), (.0365, .000), (.0355, .008), (.030, .010)], 'goma')
        copa([(.0325, .008), (.0345, .010), (.0350, .020), (.0325, .028), (.0245, .0335), (.012, .0350), (0, .0352)], 'auricular')
        copa([(.0215, .0335), (.0215, .0368), (.0195, .0380), (0, .0380)], 'polimero', (1.0, .9))
        for dz in (-.012, .0, .012): t.bm('auricular', 'polimero', bloque((.003, .024, .0022), .0008), S @ Matrix.Translation((dz, 0, .0385)), 'cabeza')
        torneado(t, 'auricular', 'goma', [(0, 0), (.0055, 0), (.0058, .006), (.0045, .008), (0, .008)], S @ Matrix.Translation((-.024, .018, .030)), 14, 'cabeza')
        # Brazo hacia el sombrero
        cuerda3(t, 'auricular', 'metal', [(s * .118, -.040, 1.722), (s * .121, -.037, 1.750), (s * .112, -.034, 1.782), (s * .098, -.033, 1.800)], .0026, 8, 'cabeza', 14)
        t.bm('auricular', 'polimero', bloque((.010, .020, .026), .003), Matrix.Translation((s * .119, -.040, 1.728)), 'cabeza')
        # Mechón y patilla: pelo corto que asoma
    cuerda3(t, 'auricular', 'polimero', [(.112, -.058, 1.684), (.105, -.098, 1.664), (.080, -.140, 1.648), (.047, -.1735, 1.642)], [.0036, .0026, .0024, .0024], 8, 'cabeza', 20)
    M = Matrix.Translation((.043, -.1765, 1.642)) @ Matrix.Rotation(.7, 4, 'Z') @ Matrix.Rotation(math.pi / 2, 4, 'X')
    torneado(t, 'auricular', 'goma', [(0, -.010), (.0055, -.0095), (.0078, -.004), (.0080, .003), (.0060, .0085), (0, .0100)], M, 16, 'cabeza')
    cuerda3(t, 'auricular', 'goma', [(.115, -.030, 1.672), (.112, -.020, 1.62), (.105, -.045, 1.565), (.095, -.110, 1.50), (.088, -.158, 1.43), (.084, -.185, 1.36)], .0022, 7, 'cuerpo', 34)


def gafas(t, G):
    """Lentes balísticos de una pieza, claros, con varillas."""
    a = np.linspace(-1, 1, 41); h = np.linspace(-1, 1, 13); A, H = np.meshgrid(a, h)
    # Curva alrededor de la cara
    th = A * 1.12; X = .0735 * np.sin(th) / math.sin(1.12); Y = -.170 + .058 * (1 - np.cos(th)) / (1 - math.cos(1.12)) * 1.0 - .004 * (1 - np.abs(A)) ** 2 * 0
    corte = .0185 - .010 * np.exp(-(A / .13) ** 2) * (H < 0) - .008 * np.clip((np.abs(A) - .72) / .28, 0, 1) ** 1.6
    Z = 1.7185 + H * corte
    co, q, uv = rej(X, Y, Z); q = q if np.cross(co[q[5][1]] - co[q[5][0]], co[q[5][3]] - co[q[5][0]])[1] < 0 else q[:, ::-1]
    t.poner('gafas', 'vidrio', co, q, None, 'cabeza')
    for fila, r in ((-1, .0021), (0, .0009)): cuerda3(t, 'gafas', 'polimero', np.stack([X[fila], Y[fila], Z[fila]], 1), r, 7, 'cabeza')
    for s in (-1, 1): cinta(t, 'gafas', 'polimero', [(s * .0735, -.113, 1.7255), (s * .079, -.095, 1.7255), (s * .084, -.060, 1.722), (s * .086, -.030, 1.716)], [(s, -.3, 0), (s, -.2, 0), (s, 0, 0), (s, 0, 0)], [.012, .010, .007, .006], .0026, 'cabeza', pasos=14)
    t.bm('gafas', 'goma', bloque((.013, .006, .010), .003, 3), Matrix.Translation((0, -.171, 1.7135)), 'cabeza')


def bufanda(t, G):
    """Pañuelo de cuello: vueltas flojas con pliegues que se cruzan."""
    n, k = 60, 180; v = np.linspace(0, 1, n); a = np.linspace(0, 2 * np.pi, k, endpoint=False); A, V = np.meshgrid(a, v)
    cx, cy = 0.0, -.030
    rad = np.interp(V, [0, .10, .26, .45, .66, .85, 1.0], [.090, .118, .121, .108, .093, .080, .072]); z = np.interp(V, [0, .10, .26, .45, .66, .85, 1.0], [1.487, 1.494, 1.522, 1.556, 1.592, 1.618, 1.622])
    fr = np.exp(-((np.arctan2(np.sin(A + np.pi / 2), np.cos(A + np.pi / 2))) / .85) ** 2)
    pl = 0
    for i, (f, inc, amp) in enumerate(((7.0, 1.1, .0068), (11.0, -.8, .0050), (17.0, 1.7, .0028), (27, -.4, .0014))):
        fase = f * V * 3.0 + inc * np.sin(A + i * 1.3) * 2.2 + 1.4 * fbm(np.cos(A) * 1.7 + i, np.sin(A) * 1.7 + V * 2.2, 4, 20 + i); w = np.sin(fase); pl = pl + amp * (np.sign(w) * np.abs(w) ** .7)
    rad = rad + pl * np.clip(np.minimum(V, 1 - V) / .08, 0, 1) + .012 * fr * np.exp(-((V - .22) / .18) ** 2)
    z = z - .040 * fr * np.exp(-((V - .15) / .22) ** 2) + .010 * np.sin(A * 1 + .5) * (1 - V) - .012 * fr * (V > .6) * 1.0
    X = cx + rad * np.cos(A) * 1.03; Y = cy + rad * np.sin(A) * np.where(np.sin(A) < 0, 1.06, .98) - .014 * (1 - V); 
    co, q, uv = rej(X, Y, z, True); i = q[k * 30]; nn = np.cross(co[i[1]] - co[i[0]], co[i[3]] - co[i[0]])
    if np.dot(nn, co[i[0]] - [cx, cy, co[i[0]][2]]) < 0: q = q[:, ::-1]; uv = uv.reshape(-1, 4, 2)[:, ::-1].reshape(-1, 2)
    p = np.clip((co[:, 2] - 1.55) / .07, 0, 1) * .55; t.poner('bufanda', 'bufanda', co, q, uv, pesos={'cabeza': p.astype(np.float32), 'cuerpo': (1 - p).astype(np.float32)})


def chaleco(t, G, nombre, cfg):
    """El portaplacas y sus variantes. cfg dice qué bolsas lleva y dónde."""
    forma = lambda W: np.interp(W, [0, .56, .80, 1.0], [1.0, 1.0, .86, .66])
    x1 = cfg.get('medio', .148); z0, z1 = cfg.get('alto', (1.135, 1.462)); g = cfg.get('grueso', .026)
    yf = panel(t, nombre, 'chaleco', -x1, x1, z0, z1, .010, g, -1, forma); ya = panel(t, nombre, 'chaleco', -x1, x1, z0, z1 + .005, .010, g, 1, forma)
    for s in (-1, 1):
        P = tirante(t, nombre, 'chaleco', s * .092, .060, z1 - .020, z1 - .015, yf, ya, .012)
        cinta(t, nombre, 'correa', P[1:-1] + np.array([0, 0, .013]), [(0, -math.cos(a), math.sin(a) + .3) for a in np.linspace(0, math.pi, len(P) - 2)], .025, .0022, pasos=30)
        hebilla(t, nombre, (s * .092, yf(s * .092, z1 - .030) - .012, z1 - .024), e=1.0)
    # Fajas laterales con cintas
    if cfg.get('faja', True):
        zc = (z0 + z0 + .125) / 2
        for s in (-1, 1):
            a0, a1 = (-.98, .98) if s > 0 else (math.pi - .98, math.pi + .98)
            f = vuelta(t, nombre, 'chaleco', zc + .004, a0, a1, .128, .008, .0085, t.tronco, (0, .0), suave=14)
            for dz in (-.042, -.004, .034): vuelta(t, nombre, 'correa', zc + dz, a0 + .05, a1 - .05, .025, .0175, .0020, t.tronco, (0, .0), suave=14)
    if cfg.get('molle', True):
        molle(t, nombre, 'correa', yf, -x1 + .012, x1 - .012, [z0 + .030 + k * .040 for k in range(3)]); molle(t, nombre, 'correa', ya, -x1 + .012, x1 - .012, [z0 + .030 + k * .040 for k in range(6)], 1)
    # Panel de velcro con ribete, arriba
    if cfg.get('velcro', True):
        zz = np.linspace(z1 - .125, z1 - .045, 9); xx = np.linspace(-.098, .098, 21); Xv, Zv = np.meshgrid(xx, zz); Yv = np.array([[yf(a, b) - .0030 for a, b in zip(m, n)] for m, n in zip(Xv, Zv)]); co, q, uv = rej(Xv, Yv, Zv)
        if np.cross(co[q[0][1]] - co[q[0][0]], co[q[0][3]] - co[q[0][0]])[1] > 0: q = q[:, ::-1]
        t.poner(nombre, 'correa', co, q, None)
        for z in (z1 - .128, z1 - .042): cinta(t, nombre, 'chaleco', [(x, yf(x, z) - .001, z) for x in np.linspace(-.105, .105, 16)], [(0, -1, 0)] * 16, .010, .0034)
    sup = lambda x, z, e=0: (x, yf(x, z) - .0005 - e, z)
    k = 0
    for p in cfg.get('piezas', []):
        k += 1; q = p[0]
        if q == 'porta': porta(t, nombre, sup(p[1], p[2]), p[3], p[4], p[5], p[6] if len(p) > 6 else 'bolsa', True, k)
        elif q == 'porta_solapa': porta(t, nombre, sup(p[1], p[2]), p[3], p[4], p[5], 'bolsa', False, k, solapa=True)
        elif q == 'bolsa':
            M = lugar(sup(p[1], p[2])) @ Matrix.Translation((0, -p[5] / 2, 0)); t.bm(nombre, p[6] if len(p) > 6 else 'bolsa', bolsa((p[3], p[5], p[4]), .012, .10, .002, k, 13), M)
            t.bm(nombre, 'chaleco', bolsa((p[3] * 1.03, p[5] * 1.08, p[4] * .34), .010, .05, .0015, k + 30, 10), M @ Matrix.Translation((0, -.002, p[4] * .36)))
            for dx in ((-p[3] * .28, p[3] * .28) if p[3] > .12 else (0,)): cinta(t, nombre, 'correa', [tuple(M @ Vector(v)) for v in [(dx, -p[5] * .58, p[4] * .46), (dx, -p[5] * .64, p[4] * .2), (dx, -p[5] * .64, -p[4] * .1)]], [(0, -1, 0)] * 3, .020, .0022); hebilla(t, nombre, tuple(M @ Vector((dx, -p[5] * .68, p[4] * .12))), e=.75)
        elif q == 'radio':
            M = lugar(sup(p[1], p[2])) @ Matrix.Translation((0, -.017, 0)); t.bm(nombre, 'bolsa', bolsa((.052, .032, .105), .008, .06, .0014, k, 12), M); t.bm(nombre, 'polimero', caja_bm((.044, .025, .080), .005, 3), M @ Matrix.Translation((0, 0, .055)))
            for dx, r, h in ((-.010, .0060, .016), (.010, .0050, .012)): torneado(t, nombre, 'polimero', [(0, 0), (r, 0), (r, h), (r * .8, h + .002), (0, h + .002)], M @ Matrix.Translation((dx, 0, .094)), 14)
            cuerda3(t, nombre, 'goma', [tuple(M @ Vector(v)) for v in [(-.010, 0, .108), (-.008, -.002, .16), (.004, -.004, .215), (.030, .002, .262)]], [.0042, .0034, .0026, .0020], 9, suave=22); cinta(t, nombre, 'correa', [tuple(M @ Vector(v)) for v in [(-.029, 0, .040), (-.018, -.0185, .044), (.018, -.0185, .044), (.029, 0, .040)]], [(-1, -.2, 0), (0, -1, 0), (0, -1, 0), (1, -.2, 0)], .014, .002)
        elif q == 'ptt':
            M = lugar(sup(p[1], p[2])) @ Matrix.Translation((0, -.010, 0)); t.bm(nombre, 'polimero', caja_bm((.034, .018, .052), .006, 3), M); torneado(t, nombre, 'goma', [(0, .0), (.011, .0), (.011, .004), (.009, .006), (0, .006)], M @ Matrix.Translation((0, -.009, .006)) @ Matrix.Rotation(math.pi / 2, 4, 'X'), 18); cuerda3(t, nombre, 'goma', [tuple(M @ Vector(v)) for v in [(.0, 0, -.026), (.012, -.006, -.055), (.035, -.004, -.07), (.055, .004, -.05)]], .0021, 7, suave=16)
        elif q == 'torniquete':
            M = lugar(sup(p[1], p[2])) @ Matrix.Rotation(p[3], 4, 'Y') @ Matrix.Translation((0, -.013, 0)); t.bm(nombre, 'goma', bolsa((.036, .022, .120), .008, .05, .001, k, 10), M); torneado(t, nombre, 'polimero', [(0, -.050), (.0045, -.050), (.0045, .050), (0, .050)], M @ Matrix.Translation((0, -.014, 0)), 12)
            for dz in (-.030, .030): cinta(t, nombre, 'parche', [tuple(M @ Vector(v)) for v in [(-.018, .004, dz), (-.017, -.012, dz), (.017, -.012, dz), (.018, .004, dz)]], [(-1, -.3, 0), (-.2, -1, 0), (.2, -1, 0), (1, -.3, 0)], .020, .002)
        elif q == 'parche_luz':
            M = lugar(sup(p[1], p[2])) @ Matrix.Translation((0, -.012, 0)); t.bm(nombre, 'polimero', caja_bm((.022, .020, .060), .006, 3), M); torneado(t, nombre, 'metal', [(0, 0), (.0105, 0), (.0115, .012), (.0085, .014), (0, .013)], M @ Matrix.Translation((0, -.002, .030)), 16)
        elif q == 'linterna_t':
            pass
    if cfg.get('lisa'):
        for z in cfg['lisa']: cinta(t, nombre, 'correa', [(x, yf(x, z) - .001, z) for x in np.linspace(-x1 * .95, x1 * .95, 24)], [(0, -1, 0)] * 24, .032, .003)
    if cfg.get('hombreras'):
        for s, H in ((-1, 'brazo.R'), (1, 'brazo.L')):
            o = G['hueso']('upperarm01.' + ('L' if s > 0 else 'R')); e = C.uni(G['hueso']('lowerarm01.' + ('L' if s > 0 else 'R')) - o); lat = C.uni(np.array([s, -.15, .35]) - e * np.dot(e, [s, -.15, .35])); tr = np.cross(e, lat); F = []
            for v in np.linspace(-.035, .125, 20):
                fila = []
                for b in np.linspace(-1.25, 1.25, 23):
                    dd = lat * math.cos(b) + tr * math.sin(b); p0 = o + e * v; h = t.torso.ray_cast(Vector(p0 + dd * .22), Vector(-dd)); r = .22 - h[3] if h[0] is not None else .08; ee = min(1, min(1.25 - abs(b), (v + .035) * 12, (.125 - v) * 12) / .22); fila.append(p0 + dd * (min(r, .125) + .004 + .016 * math.sqrt(max(0, 1 - (1 - ee) ** 2))))
                F.append(fila)
            A = np.array(F)
            for _ in range(8): Q = np.pad(A, ((1, 1), (1, 1), (0, 0)), mode='edge'); A = (Q[:-2, 1:-1] + Q[2:, 1:-1] + Q[1:-1, :-2] + Q[1:-1, 2:]) / 4
            co, q, uv = rej(A[..., 0], A[..., 1], A[..., 2]); i = q[200]; nn = np.cross(co[i[1]] - co[i[0]], co[i[3]] - co[i[0]]); q = q if np.dot(nn, lat) > 0 else q[:, ::-1]
            w = np.clip((np.arange(len(co)) // 23) / 14, 0, 1).astype(np.float32) * .8 + .1; t.poner(nombre, 'chaleco', co, q, None, pesos={H: w, 'cuerpo': 1 - w})
            for v in (6, 13): cinta(t, nombre, 'correa', A[v] + lat * .0015, A[v] - (o + e * (v * .0084 - .035)), .022, .0022, pesos=None, hueso=H)
    if cfg.get('cuello'):
        A = np.linspace(-math.pi * 1.5 + .55, math.pi * .5 - .55, 60); P = np.array([(math.cos(a) * .128, -.012 + math.sin(a) * .112, 1.522 + .020 * math.sin(a)) for a in A]); cinta(t, nombre, 'chaleco', P, [(math.cos(a), math.sin(a), .25) for a in A], .062, .014)
    if cfg.get('faldon'):
        z = np.linspace(0, 1, 16); u = np.linspace(-1, 1, 20); U, V = np.meshgrid(u, z); X = U * (.088 - .012 * V); Z_ = z0 - .005 - V * .185; Y = -.158 - .012 * (1 - U ** 2) - .012 * np.sin(V * 2.2) + .003 * fbm(X * 20, Z_ * 20, 3, 3)
        for dy, inv in ((-.010, False), (.010, True)):
            co, q, uv = rej(X, Y + dy, Z_); bad = np.cross(co[q[0][1]] - co[q[0][0]], co[q[0][3]] - co[q[0][0]])[1] > 0; q = q[:, ::-1] if bad != inv else q; t.poner(nombre, 'chaleco', co, q, None)
    return yf, ya


VARIANTES = {
    # Los mismos nombres de armeria.gd: cada uno con su reparto de bolsas
    'chaleco': dict(piezas=[('porta', -.088, 1.225, .078, .128, .030), ('porta', -.004, 1.225, .078, .128, .030), ('porta', .080, 1.225, .078, .128, .030), ('radio', .118, 1.345), ('ptt', .045, 1.400), ('torniquete', -.122, 1.330, .10), ('parche_luz', -.100, 1.425)]),
    'chaleco_ligero': dict(piezas=[('porta', -.046, 1.215, .078, .125, .028), ('porta', .046, 1.215, .078, .125, .028), ('ptt', .070, 1.400)], faja=True, medio=.138),
    'chaleco_pesado': dict(piezas=[('porta', -.090, 1.215, .078, .128, .032), ('porta', -.004, 1.215, .078, .128, .032), ('porta', .082, 1.215, .078, .128, .032), ('radio', .122, 1.345), ('bolsa', -.108, 1.335, .070, .085, .034), ('ptt', .040, 1.402), ('torniquete', -.045, 1.312, 1.57)], hombreras=True, cuello=True, faldon=True, grueso=.034, medio=.158),
    'blindado_oculto': dict(piezas=[], molle=False, velcro=False, grueso=.012, medio=.142, lisa=(1.20, 1.30)),
    'blindado_liso': dict(piezas=[('ptt', .080, 1.40)], molle=False, grueso=.034, medio=.156, lisa=(1.175, 1.235, 1.295)),
    'blindado_asalto': dict(piezas=[('porta', -.105, 1.300, .074, .115, .030), ('porta', -.026, 1.300, .074, .115, .030), ('porta', .053, 1.300, .074, .115, .030), ('bolsa', -.010, 1.170, .24, .095, .050), ('radio', .125, 1.335), ('torniquete', -.120, 1.415, .3)], hombreras=True, cuello=True, faldon=True, grueso=.036, medio=.160),
}


def pechera(t, G, nombre, grandes):
    """Arnés sin placas: faja al frente, tirantes y bolsas."""
    f = vuelta(t, nombre, 'chaleco', 1.205, -math.pi - .15, .15, .150, .008, .009, t.tronco, (0, 0), n=80, suave=16); f2 = vuelta(t, nombre, 'correa', 1.205, 0, math.pi, .038, .008, .003, t.tronco, (0, 0), n=60, suave=12)
    def sup(x, z): a = -math.pi / 2 + math.asin(max(-1, min(1, x / .172))); q = f(a); return (q[0], q[1], z), (-math.sin(a), math.cos(a), 0)
    for s in (-1, 1):
        P, N = [], []
        for zz in np.linspace(1.27, 1.46, 8): y = t.frente(s * .095, zz); P.append((s * .095, y - .006, zz)); N.append((0, -1, .1))
        for k in np.linspace(.12, .95, 10):
            y0, y1 = P[7][1], .11; y = y0 + (y1 - y0) * k; h = t.tronco.ray_cast(Vector((s * .098, y, 2)), Vector((0, 0, -1))); P.append((s * .098, y, h[0].z + .010)); N.append((0, -math.cos(k * math.pi), math.sin(k * math.pi) + .2))
        for k in np.linspace(0, 1, 9): x = s * .098 + (-s * .185) * k; z = 1.42 - .18 * k; y = t.frente(x, z, None, 1.0, -1.0); P.append((x, y + .008, z)); N.append((0, 1, 0))
        for i in range(3): P_ = np.array(P); P_[1:-1] = (P_[:-2] + 2 * P_[1:-1] + P_[2:]) / 4; P = [tuple(v) for v in P_]
        cinta(t, nombre, 'correa', P, N, [.050] * 18 + [.032] * 9, .006, pasos=60); hebilla(t, nombre, (P[4][0], P[4][1] - .010, P[4][2]), e=1.1)
    if not grandes:
        for k, x in enumerate((-.128, -.044, .044, .128)): p, tx = sup(x, 1.205); porta(t, nombre, p, .078, .130, .030, 'bolsa', True, k, x=tx)
    else:
        p, tx = sup(0, 1.205); porta(t, nombre, p, .078, .130, .030, 'bolsa', True, 3, x=tx)
        for s in (-1, 1):
            p, tx = sup(s * .118, 1.200); M = lugar(p, tx) @ Matrix.Translation((0, -.032, 0)); t.bm(nombre, 'bolsa', bolsa((.125, .062, .165), .014, .12, .0024, 5 + s, 14), M); t.bm(nombre, 'chaleco', bolsa((.130, .068, .060), .012, .05, .0016, 8 + s, 11), M @ Matrix.Translation((0, -.002, .060)))
            for dx in (-.034, .034): cinta(t, nombre, 'correa', [tuple(M @ Vector(v)) for v in [(dx, -.037, .078), (dx, -.041, .03), (dx, -.041, -.03)]], [tuple(M.to_3x3() @ Vector((0, -1, 0)))] * 3, .020, .0022); hebilla(t, nombre, tuple(M @ Vector((dx, -.043, .010))), tx, e=.8)


def casco(t, G):
    """Casco de corte alto con funda, rieles, montura y visera."""
    n = 40; v = np.linspace(0, 1, n); a = np.linspace(0, 2 * np.pi, 96, endpoint=False); V, A = np.meshgrid(v, a, indexing='ij')
    fr = np.clip(-np.sin(A), 0, 1); la = np.abs(np.cos(A)); at = np.clip(np.sin(A), 0, 1)
    borde = 1.752 + .004 * fr + .034 * la ** 6 - .048 * at ** 1.5; techo = 1.8515; t_ = V * np.pi / 2
    X = .1135 * np.cos(t_) ** .80 * np.cos(A); Y = -.040 + .1370 * np.cos(t_) ** .80 * np.sin(A) * np.where(np.sin(A) < 0, .97, 1.0); Z = borde + (techo - borde) * np.sin(t_) ** .92
    X = X * (1 + .010 * fbm(np.cos(A) * 3, np.sin(A) * 3 + V * 4, 3, 5)); 
    for esc_, inv in ((1.0, False), (.95, True)):
        co, q, uv = rej(X * esc_, -.040 + (Y + .040) * esc_, Z - (.004 if inv else 0), True); i = q[96 * 10]; nn = np.cross(co[i[1]] - co[i[0]], co[i[3]] - co[i[0]]); mal = np.dot(nn, co[i[0]] - [0, -.04, 1.75]) < 0
        if mal != inv: q = q[:, ::-1]; uv = uv.reshape(-1, 4, 2)[:, ::-1].reshape(-1, 2)
        t.poner('casco', 'casco', co, q, uv, 'cabeza')
    P = [(X[0, k % 96], Y[0, k % 96], Z[0, k % 96]) for k in range(97)]; cuerda3(t, 'casco', 'goma', P, .0036, 7, 'cabeza')
    sup = lambda ang, z: next(((X[i, k], Y[i, k], Z[i, k]) for i in range(n) for k in [int(round(ang / (2 * math.pi) * 96)) % 96] if Z[i, k] >= z), (0, 0, z))
    for s, ang in ((1, 0), (-1, math.pi)):
        P = []; N = []
        for da in np.linspace(-.75, .80, 16): p = sup((ang + s * da) % (2 * math.pi), 1.795 + .006 * math.cos(da * 2)); P.append((p[0] + s * .002, p[1], p[2])); N.append((s, .0, .15))
        cinta(t, 'casco', 'polimero', P, N, .022, .0085, 'cabeza')
        for k in (3, 7, 11): t.bm('casco', 'metal', bloque((.004, .010, .010), .002), Matrix.Translation((P[k][0] + s * .0095, P[k][1], P[k][2])), 'cabeza')
    p = sup(1.5 * math.pi, 1.800); M = Matrix.Translation((0, p[1] - .004, 1.803)) @ Matrix.Rotation(-.22, 4, 'X'); t.bm('casco', 'polimero', caja_bm((.052, .014, .048), .006, 3), M, 'cabeza'); t.bm('casco', 'metal', caja_bm((.030, .012, .030), .004, 3), M @ Matrix.Translation((0, -.009, 0)), 'cabeza')
    for zz, w in ((1.835, .060),): cinta(t, 'casco', 'correa', [(x, sup(1.5 * math.pi + x * 5, 1.830)[1] * .0 - .040 + y, 1.8535 - abs(y) * .13 - abs(x) * .1) for x, y in [(0, -.05), (0, -.02), (0, .02), (0, .05)]], [(0, 0, 1)] * 4, w, .0022, 'cabeza', pasos=10)
    p = sup(.5 * math.pi, 1.785); t.bm('casco', 'casco', bolsa((.085, .026, .050), .010, .10, .0016, 4, 10), Matrix.Translation((0, p[1] + .010, 1.785)) @ Matrix.Rotation(math.pi, 4, 'Z') @ Matrix.Rotation(-.2, 4, 'X'), 'cabeza')
    # Barboquejo
    for s in (-1, 1): cinta(t, 'casco', 'correa', [(s * .100, -.075, 1.765), (s * .088, -.100, 1.70), (s * .062, -.128, 1.640), (s * .022, -.140, 1.607), (0, -.140, 1.604)], [(s, -.4, 0), (s, -.5, 0), (s * .8, -.7, -.3), (s * .3, -.6, -.8), (0, -.5, -.9)], .015, .0022, 'cabeza', pasos=22)


def gorra(t, G):
    HC = Matrix.Translation((0, -.046, 1.765)); a = np.linspace(0, 2 * np.pi, 80, endpoint=False); R_ = [.1000, .1015, .1000, .0930, .0780, .0550, .0280, .001]; Z_ = [0, .020, .042, .062, .077, .086, .0905, .0915]; k = np.linspace(0, 7, 26); R, A = np.meshgrid(np.interp(k, range(8), R_), a, indexing='ij'); H = np.meshgrid(np.interp(k, range(8), Z_), a, indexing='ij')[0]
    ar = 1 + .012 * fbm(np.cos(A) * 3, np.sin(A) * 3 + H * 30, 4, 8) - .010 * np.abs(np.sin(A * 3)) ** .3 * 0; co, q, uv = rej(*girar(R * np.cos(A) * .89 * ar, R * np.sin(A) * 1.10 * ar, H, HC), True); t.poner('gorra', 'sombrero', co, q, uv, 'cabeza')
    for i in range(6):
        b = i * math.pi / 3 + .0; cinta(t, 'gorra', 'sombrero', [tuple(HC @ Vector((r * math.cos(b) * .89, r * math.sin(b) * 1.10, z + .0006))) for r, z in zip(R_[1:], Z_[1:])], [(math.cos(b) * (1 - j / 7), math.sin(b) * (1 - j / 7), j / 7 + .05) for j in range(1, 8)], .009, .0014, 'cabeza', pasos=18)
    u = np.linspace(-1, 1, 30); v = np.linspace(0, 1, 12); U, V = np.meshgrid(u, v); an = -math.pi / 2 + U * 1.02; r0x, r0y = .1000 * .89, .1000 * 1.10; X = r0x * np.cos(an) * (1 + .02 * V); Y = r0y * np.sin(an) - V * .068 * (1 - np.abs(U) ** 2.6) ** .55; Zv = .004 - .022 * U ** 2 - V * .020
    for s, inv in ((.0018, False), (-.0018, True)):
        co, q, uv = rej(*girar(X, Y, Zv + s, HC)); mal = np.cross(co[q[150][1]] - co[q[150][0]], co[q[150][3]] - co[q[150][0]])[2] < 0
        if mal != inv: q = q[:, ::-1]
        t.poner('gorra', 'sombrero', co, q, None, 'cabeza')
    torneado(t, 'gorra', 'sombrero', [(0, .094), (.006, .0935), (.007, .0915), (0, .090)], HC, 14, 'cabeza')


def pelo(t, G):
    """Pelo corto: una capa pegada al cráneo, con mechones."""
    co, fs = G['CABEZA']; z = co[:, 2]; y = co[:, 1]; x = np.abs(co[:, 0]); n = G['normales'](co, fs)
    linea = np.interp(y, [-.16, -.125, -.09, -.05, -.02, .03, .08], [1.786, 1.780, 1.757, 1.715, 1.700, 1.655, 1.645]); d = np.clip((z - linea) / .012, 0, 1); oreja = (x > .0705) & (z < 1.742) & (y > -.085) & (y < .012); d = np.where(oreja, 0, d)
    f = np.array([noise.fractal(Vector((p[0] * 70, p[1] * 30, p[2] * 30)), 1, 2, 3) for p in co]); p = co + n * ((.0015 + d * .0075) + .0016 * f * d)[:, None]; ok = [k for k in fs if d[k].min() > .02]; us = sorted({i for k in ok for i in k}); mp = {a: b for b, a in enumerate(us)}
    t.poner('pelo', 'pelo', p[us], [[mp[i] for i in k] for k in ok], None, 'cabeza')


def mochila(t, G):
    yb = lambda z: (t.frente(0, z, None, 1.0, -1.0) or .13) + .050
    y0 = max(yb(1.2), yb(1.35)); Mb = Matrix.Translation((0, y0, 1.255)) @ Matrix.Rotation(math.pi, 4, 'Z')
    def b(m, p, mat, s, inf=.10, r=.03, n=18): t.bm('mochila', mat, bolsa(m, r, inf, .0042, s, n), Mb @ Matrix.Translation((p[0], -m[1] / 2 - p[1], p[2])))
    b((.320, .175, .470), (0, 0, 0), 'mochila', 1, .10, .045, 22); b((.255, .075, .235), (0, .170, -.095), 'mochila', 2); b((.235, .055, .150), (0, .165, .110), 'mochila', 3); b((.325, .185, .085), (0, -.004, .225), 'mochila', 4, .16, .04)
    for s in (-1, 1): b((.075, .130, .240), (s * .185, .020, -.100), 'mochila', 6 + s)
    for x in (-.085, .085): cinta(t, 'mochila', 'correa', [tuple(Mb @ Vector(v)) for v in [(x, .01, .272), (x, -.10, .278), (x, -.190, .245), (x, -.232, .16), (x, -.262, .03), (x, -.262, -.12), (x, -.18, -.232)]], [tuple(Mb.to_3x3() @ Vector(v)) for v in [(0, .3, 1), (0, -.2, 1), (0, -1, .8), (0, -1, .2), (0, -1, 0), (0, -1, -.2), (0, -.4, -1)]], .025, .0024, pasos=40); hebilla(t, 'mochila', tuple(Mb @ Vector((x, -.262, .060))), tuple(Mb.to_3x3() @ Vector((1, 0, 0))), e=1.0)
    for z in (-.165, -.125, -.085, -.045): cinta(t, 'mochila', 'correa', [tuple(Mb @ Vector((x, -.2475 - .0085 * (1 - (x / .12) ** 2), z))) for x in np.linspace(-.115, .115, 13)], [tuple(Mb.to_3x3() @ Vector((0, -1, 0)))] * 13, .022, .0022)
    M = Mb @ Matrix.Translation((-.20, -.075, -.275)) @ Matrix.Rotation(math.pi / 2, 4, 'Y'); torneado(t, 'mochila', 'colchoneta', [(0, 0), (.012, 0), (.014, .003), (.026, 0), (.028, .003), (.042, 0), (.044, .003), (.058, 0), (.066, .006), (.068, .02), (.068, .38), (.066, .394), (.058, .40), (0, .40)], M, 32)
    for z in (.09, .31): torneado(t, 'mochila', 'correa', [(.069, z), (.0715, z), (.0715, z + .025), (.069, z + .025)], M, 32)
    # Tirantes por delante de los hombros
    for s in (-1, 1):
        P, N = [], []
        for k in np.linspace(0, 1, 16): 
            y = y0 - .01 + (-.17 - y0) * k; x = s * (.085 + .030 * math.sin(k * math.pi)); h = t.tronco.ray_cast(Vector((x, y, 2)), Vector((0, 0, -1))); z = (h[0].z if h[0] is not None else 1.46) + .026; P.append((x, y, min(z, 1.60))); N.append((0, -math.cos((1 - k) * math.pi) * -1 if False else -math.cos((1 - k) * math.pi), 1))
        for zz in np.linspace(1.42, 1.18, 9): x = s * (.128 + .030 * (1.42 - zz) / .24); y = t.frente(x, zz) or -.1; P.append((x, y - .030 - .010 * (zz > 1.3), zz)); N.append((s * .3, -1, .1))
        P = np.array(P)
        for _ in range(4): P[1:-1] = (P[:-2] + 2 * P[1:-1] + P[2:]) / 4
        cinta(t, 'mochila', 'mochila', P, N, [.062] * 16 + [.050] * 9, .011, pasos=50)


def reloj(t, G):
    L = 'L'; m = G['hueso']('wrist.L'); e = C.uni(G['hueso']('lowerarm01.L') - m); P = []; N = []; o = m + e * .030; u = C.uni(np.cross(e, [0, 0, 1])); v = np.cross(e, u)
    for a in np.linspace(0, 2 * np.pi, 33):
        d = u * math.cos(a) + v * math.sin(a); h = t.torso.ray_cast(Vector(o + d * .12), Vector(-d)); r = .12 - h[3] if h[0] is not None else .035; r = min(r, .045); P.append(o + d * (r + .001)); N.append(d)
    cinta(t, 'reloj', 'reloj_correa', P, N, .022, .0026, 'antebrazo.L'); k = int(np.argmax([n[2] - .35 * n[1] for n in N])); M = lugar(P[k] + N[k] * .004, np.cross(N[k], e), N[k]); torneado(t, 'reloj', 'reloj_caja', [(0, 0), (.0195, 0), (.0205, .003), (.0205, .009), (.0180, .0115), (.0165, .0105), (0, .0105)], M, 28, 'antebrazo.L'); torneado(t, 'reloj', 'vidrio', [(0, .0112), (.0162, .0110), (.0162, .0100)], M, 24, 'antebrazo.L')


def codera_y_parches(t, G):
    """Cuadros de parche: el juego les pone la bandera o el escudo."""
    yf = G['YF']
    def cuadro(nombre, M, w, h, hueso):
        n = 9; X, Z = np.meshgrid(np.linspace(-w / 2, w / 2, n), np.linspace(-h / 2, h / 2, 5)); co, q, uv = rej(*girar(X, np.zeros_like(X), Z, M)); nn = np.cross(co[q[0][1]] - co[q[0][0]], co[q[0][3]] - co[q[0][0]]); fr = np.array(M.to_3x3() @ Vector((0, -1, 0)))
        U = (X / w + .5).ravel(); V = (.5 - Z / h).ravel(); 
        if np.dot(nn, fr) < 0: q = q[:, ::-1]
        uv = np.stack([U[q].ravel(), V[q].ravel()], 1); t.poner(nombre, 'parche_' + nombre, co, q, uv, hueso); t.bm(nombre + '_borde', 'correa', caja_bm((w * 1.06, .0022, h * 1.09), .001, 2), M @ Matrix.Translation((0, .0016, 0)), hueso)
    cuadro('parche_pecho', lugar((-.030, yf(-.030, 1.378) - .0062, 1.378)), .080, .048, 'cuerpo')
    o = G['hueso']('upperarm01.L'); e = C.uni(G['hueso']('lowerarm01.L') - o); d = C.uni(np.array([.85, -.55, .1]) - e * np.dot(e, [.85, -.55, .1])); p = o + e * .115; h = t.torso.ray_cast(Vector(p + d * .25), Vector(-d)); q = np.array(h[0]) + d * .0045; cuadro('parche_brazo', lugar(q, np.cross(d, e), -e), .070, .042, 'brazo.L')


def hacer(G):
    t = G['t']
    sombrero(t, G); auriculares(t, G); gafas(t, G); bufanda(t, G); print('cabeza')
    for nombre, cfg in VARIANTES.items():
        yf, ya = chaleco(t, G, nombre, cfg)
        if nombre == 'chaleco': G['YF'] = yf
    pechera(t, G, 'pechera_cuatro', False); pechera(t, G, 'pechera_alforjas', True); print('chalecos')
    casco(t, G); gorra(t, G); pelo(t, G); mochila(t, G); reloj(t, G); codera_y_parches(t, G)
