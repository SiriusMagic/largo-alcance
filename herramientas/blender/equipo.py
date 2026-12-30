"""El equipo del soldado: todo por código, pegado a la ropa ya simulada. Cada pieza es un objeto con su material y sus huesos."""
from comun import *
import cuerpo as C
from mathutils.bvhtree import BVHTree


class Taller:
    """Junta las piezas. Una pieza es (nombre, material) -> mallas; cada malla lleva los pesos de los huesos."""
    def __init__(s, c, g, telas):
        s.c, s.g, s.d = c, g, telas
        s.R, s.T = c.matrices(g)
        s.partes = {}                                   # (pieza, material) -> [ (co, caras, uv, pesos) ]
        s.torso = BVHTree.FromPolygons([tuple(p) for p in telas['camisa_co']], [tuple(f) for f in telas['camisa_f']])
        s.tronco = s.torso
        s.pant = BVHTree.FromPolygons([tuple(p) for p in telas['pantalon_co']], [tuple(f) for f in telas['pantalon_f']])

    def poner(s, pieza, mat, co, caras, uv=None, hueso='cuerpo', pesos=None):
        """uv: por esquina, en metros. Sin uv, se proyecta en caja."""
        co = np.asarray(co, np.float32); caras = [list(map(int, f)) for f in caras]
        if uv is None: uv = caja_uv(co, caras)
        if pesos is None: pesos = {hueso: np.ones(len(co), np.float32)}
        s.partes.setdefault((pieza, mat), []).append((co, caras, np.asarray(uv, np.float32), pesos))

    def bm(s, pieza, mat, bm, M=None, hueso='cuerpo', pesos=None):
        if M is not None: bm.transform(M if isinstance(M, Matrix) else Matrix(M))
        bm.verts.index_update()
        co = np.array([v.co[:] for v in bm.verts]); fs = [[v.index for v in f.verts] for f in bm.faces]; bm.free()
        s.poner(pieza, mat, co, fs, None, hueso, pesos)

    # --- Rayos contra la ropa
    def frente(s, x, z, arbol=None, desde=-1.0, hacia=1.0):
        h = (arbol or s.tronco).ray_cast(Vector((x, desde, z)), Vector((0, hacia, 0)))
        return None if h[0] is None else h[0].y

    def hacia_afuera(s, ang, z, arbol, centro):
        d = Vector((math.cos(ang), math.sin(ang), 0)); h = arbol.ray_cast(Vector((centro[0], centro[1], z)), d)
        return h[3] if h[0] is not None and h[3] < .16 else None

    def alrededor(s, ang, z, arbol, centro=(0, 0), r=.8):
        d = Vector((math.cos(ang), math.sin(ang), 0)); o = Vector((centro[0], centro[1], z)) + d * r
        h = arbol.ray_cast(o, -d)
        return None if h[0] is None else r - h[3]


def caja_uv(co, caras):
    uv = []
    for f in caras:
        p = co[f]; n = np.cross(p[1] - p[0], p[2] - p[0]) if len(f) < 4 else np.cross(p[2] - p[0], p[3] - p[1]); k = int(np.argmax(np.abs(n)))
        a, b = [(1, 2), (0, 2), (0, 1)][k]
        uv.extend(np.stack([p[:, a] + .37 * k, p[:, b]], 1))
    return np.array(uv, np.float32)


def rej(X, Y, Z, cierra=False, U=None, V=None):
    """(puntos, caras, uv) de una rejilla."""
    n, k = X.shape; co = np.stack([X, Y, Z], -1).reshape(-1, 3); i = np.arange(n * k).reshape(n, k)
    P = np.stack([X, Y, Z], -1)
    if U is None:
        du = np.linalg.norm(np.diff(P, axis=1, append=P[:, :1] if cierra else P[:, -1:]), axis=2).mean(0); U = np.broadcast_to(np.concatenate([[0], np.cumsum(du)])[None], (n, k + 1))
        dv = np.linalg.norm(np.diff(P, axis=0), axis=2).mean(1); V = np.broadcast_to(np.concatenate([[0], np.cumsum(dv)])[:, None], (n, k + 1))
    if cierra: i = np.concatenate([i, i[:, :1]], 1)
    m = i.shape[1]
    q = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    W = np.stack([U[:, :m], V[:, :m]], -1); uv = np.stack([W[:-1, :-1], W[:-1, 1:], W[1:, 1:], W[1:, :-1]], -2).reshape(-1, 2)
    return co, q, uv


def bolsa(m, redondo=.012, infla=.10, arruga=.0022, semilla=0, n=14):
    """Bolsa de tela: caja con esquinas suaves, hinchada y arrugada. Centrada; el frente es -Y y la espalda queda plana."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=n, use_grid_fill=True)
    a, b, c = m[0] / 2, m[1] / 2, m[2] / 2; r = min(redondo, a * .9, b * .9, c * .9)
    for v in bm.verts:
        p = np.array([v.co.x * 2 * a, v.co.y * 2 * b, v.co.z * 2 * c]); u, w = p[0] / a, p[2] / c
        q = np.clip(p, [-a + r, -b + r, -c + r], [a - r, b - r, c - r]); d = p - q; l = np.linalg.norm(d)
        if l > 1e-9: p = q + d / l * r
        f = (1 - abs(u) ** 2.4) * (1 - abs(w) ** 2.4)
        if p[1] < b * .5: p[1] -= infla * b * 2 * f * (p[1] < 0)
        p[0] *= 1 + infla * .22 * (1 - abs(w) ** 2.2); p[2] *= 1 + infla * .10 * (1 - abs(u) ** 2.2)
        z = Vector((p[0] * 22 + semilla * 7, p[1] * 22, p[2] * 22 + semilla)); k = noise.fractal(z, 1.0, 2.1, 4)
        d = Vector(p).normalized(); p += np.array(d[:]) * k * arruga * (1.5 if p[1] < 0 else .3)
        v.co = p
    return bm


def bloque(m, r=.003, p=2):
    return caja_bm(m, r, p)


def lugar(pos, x=(1, 0, 0), z=(0, 0, 1)):
    """Matriz con ese origen; x a la derecha y z hacia arriba de la pieza."""
    z = Vector(z).normalized(); x = Vector(x); x = (x - z * x.dot(z)).normalized(); y = z.cross(x)
    return Matrix.Translation(Vector(pos)) @ Matrix((x, y, z)).transposed().to_4x4()


def cinta(t, pieza, mat, puntos, normales_, ancho, grueso=.0022, hueso='cuerpo', pesos=None, pasos=None, bordes=True):
    """Cinta plana que sigue los puntos; las normales dicen hacia dónde mira."""
    P = np.array(puntos, float); N = np.array(normales_, float)
    if pasos:
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); u = np.linspace(0, s[-1], pasos)
        P = np.stack([np.interp(u, s, P[:, i]) for i in range(3)], 1); N = np.stack([np.interp(u, s, N[:, i]) for i in range(3)], 1)
    N /= np.linalg.norm(N, axis=1)[:, None]; T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9
    L = np.cross(T, N); L /= np.linalg.norm(L, axis=1)[:, None]
    an_ = np.atleast_1d(np.array(ancho, float))
    if len(an_) not in (1, len(P)): an_ = np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(an_)), an_)
    w = np.broadcast_to(an_, (len(P),))[:, None] / 2; g = grueso
    perfil = [(-1, 0), (-1, .75), (-.86, 1), (0, 1.0), (.86, 1), (1, .75), (1, 0)]
    A = np.stack([P + L * w * a + N * g * b for a, b in perfil], 1)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    U = np.broadcast_to(np.array([a for a, b in perfil])[None] * w, (len(P), len(perfil))); V = np.broadcast_to(s[:, None], U.shape)
    co, q, uv = rej(A[..., 0], A[..., 1], A[..., 2], False, U, V)
    n0 = np.cross(co[q[2][1]] - co[q[2][0]], co[q[2][2]] - co[q[2][0]])
    if np.dot(n0, N[0]) < 0: q = q[:, ::-1]; uv = uv.reshape(-1, 4, 2)[:, ::-1].reshape(-1, 2)
    t.poner(pieza, mat, co, q, uv, hueso, pesos)


def cuerda3(t, pieza, mat, puntos, radio, lados=8, hueso='cuerpo', suave=0, pesos=None):
    P = np.array(puntos, float)
    if suave:
        s = np.linspace(0, len(P) - 1, suave); i = np.clip(s.astype(int), 0, len(P) - 2); f = s - i
        g = lambda k: P[np.clip(k, 0, len(P) - 1)]; f = f[:, None]
        P = .5 * (2 * g(i) + (g(i + 1) - g(i - 1)) * f + (2 * g(i - 1) - 5 * g(i) + 4 * g(i + 1) - g(i + 2)) * f ** 2 + (-g(i - 1) + 3 * g(i) - 3 * g(i + 1) + g(i + 2)) * f ** 3)
    n = len(P); r = np.broadcast_to(np.array(radio, float), (n,)) if np.ndim(radio) == 0 or len(radio) == n else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(radio)), radio)
    T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9
    a = np.array([0, 0, 1.0]) if abs(T[0][2]) < .9 else np.array([1.0, 0, 0]); u = np.cross(T[0], a); Us = []
    for i in range(n):
        u = u - T[i] * u.dot(T[i]); u /= np.linalg.norm(u) + 1e-9; Us.append(u.copy())
    Us = np.array(Us); Vs = np.cross(T, Us); ang = np.linspace(0, 2 * np.pi, lados, endpoint=False)
    A = P[:, None] + (Us[:, None] * np.cos(ang)[None, :, None] + Vs[:, None] * np.sin(ang)[None, :, None]) * r[:, None, None]
    co, q, uv = rej(A[..., 0], A[..., 1], A[..., 2], True); q = [list(x) for x in q]; q.append(list(range(lados))[::-1]); q.append([(n - 1) * lados + k for k in range(lados)])
    uv = np.concatenate([uv, np.zeros((2 * lados, 2))]); t.poner(pieza, mat, co, q, uv, hueso, pesos)


def torno(perfil, n=28, arruga=0, sem=0, ovalo=1.0):
    q = np.array(perfil, float); a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    R, A = np.meshgrid(q[:, 0], a, indexing='ij'); H, _ = np.meshgrid(q[:, 1], a, indexing='ij')
    return R * np.cos(A), R * np.sin(A) * ovalo, H


def girar(X, Y, Z, M):
    p = np.stack([X, Y, Z, np.ones_like(X)], -1) @ np.array(M).T
    return p[..., 0], p[..., 1], p[..., 2]


def torneado(t, pieza, mat, perfil, M, n=28, hueso='cuerpo', pesos=None, ovalo=1.0):
    X, Y, Z = girar(*torno(perfil, n, ovalo=ovalo), M); co, q, uv = rej(X, Y, Z, True); t.poner(pieza, mat, co, q, uv, hueso, pesos)


# ------------------------------------------------------------------------------------------------ Chaleco

def panel(t, pieza, mat, x0, x1, z0, z1, sale, grueso, lado, forma, n=(34, 40), suaviza=26):
    """Panel del chaleco: copia la curva del pecho o la espalda, muy alisada, y le da grosor. lado -1 frente, 1 espalda."""
    u = np.linspace(-1, 1, n[0]); w = np.linspace(0, 1, n[1]); W, U = np.meshgrid(w, u, indexing='ij')
    medio = forma(W) * (x1 - x0) / 2; X = (x0 + x1) / 2 + U * medio; Z = z0 + (z1 - z0) * W
    Y = np.array([[t.frente(x, z, None, lado * 1.0, -lado) if t.frente(x, z, None, lado * 1.0, -lado) is not None else np.nan for x, z in zip(a, b)] for a, b in zip(X, Z)])
    Y = np.where(np.isnan(Y), np.nanmean(Y), Y)
    Y = lado * np.maximum.accumulate(np.maximum.accumulate((lado * Y), 0)[::-1], 0)[::-1] * 0 + Y
    for _ in range(suaviza):
        Q = np.pad(Y, 1, mode='edge'); Y = (Q[:-2, 1:-1] + Q[2:, 1:-1] + Q[1:-1, :-2] + Q[1:-1, 2:]) / 4
    # Nunca por dentro de la camisa
    base = Y + lado * sale
    borde = np.minimum(1 - np.abs(U), np.minimum(W, 1 - W) * (z1 - z0) / (x1 - x0) * 2); e = np.clip(borde / .10, 0, 1); e = np.sqrt(1 - (1 - e) ** 2)
    ar = .0016 * fbm(X * 24 + 3, Z * 24, 4, 5)
    F = base + lado * (grueso * e + ar)
    for S, vuelta in ((F, False), (base, True)):
        co, q, uv = rej(X, S, Z, False, X, Z)
        if (lado < 0) == vuelta: q = q[:, ::-1]; uv = uv.reshape(-1, 4, 2)[:, ::-1].reshape(-1, 2)
        if not vuelta: t.poner(pieza, mat, co, q, uv)
        else: t.poner(pieza, mat, co, q, uv)
    from scipy.interpolate import RegularGridInterpolator
    f = RegularGridInterpolator((w, u), F, bounds_error=False, fill_value=None)
    def y_en(x, z):
        ww = np.clip((z - z0) / (z1 - z0), 0, 1); m = float(np.interp(ww, w, forma(w[:, None])[:, 0] * (x1 - x0) / 2)); return float(f((ww, np.clip((x - (x0 + x1) / 2) / m, -1, 1))))
    return y_en


def molle(t, pieza, mat, y_en, x0, x1, zs, lado=-1, paso=.0385):
    """Cintas cosidas: entre puntada y puntada la cinta se levanta un poco."""
    for z in zs:
        n = max(2, round((x1 - x0) / paso)); xs = []; al = []
        for k in range(n):
            for f, a in ((0, 0), (.12, .0014), (.5, .0026), (.88, .0014)): xs.append(x0 + (x1 - x0) * (k + f) / n); al.append(a)
        xs.append(x1); al.append(0)
        cinta(t, pieza, mat, [(x, y_en(x, z) + lado * (a + .0006), z) for x, a in zip(xs, al)], [(0, lado, .0)] * len(xs), .025, .0016)


def hebilla(t, pieza, pos, x=(1, 0, 0), z=(0, 0, 1), e=1.0, hueso='cuerpo', mat='polimero'):
    M = lugar(pos, x, z)
    t.bm(pieza, mat, bloque((.034 * e, .010 * e, .030 * e), .004), M, hueso)
    for d in (-1, 1): t.bm(pieza, mat, bloque((.006 * e, .012 * e, .040 * e), .002), M @ Matrix.Translation((d * .018 * e, 0, 0)), hueso)
    t.bm(pieza, mat, bloque((.022 * e, .013 * e, .008 * e), .002), M @ Matrix.Translation((0, -.001, .006 * e)), hueso)


def porta(t, pieza, pos, ancho=.076, alto=.135, hondo=.030, mat='bolsa', cargador=True, sem=0, x=(1, 0, 0), z=(0, 0, 1), solapa=False, hueso='cuerpo'):
    """Portacargador abierto, con el cargador asomado, elástico y tirador. `pos`: centro de la espalda de la bolsa."""
    M = lugar(pos, x, z) @ Matrix.Translation((0, -hondo / 2, 0))
    t.bm(pieza, mat, bolsa((ancho, hondo, alto), .009, .10, .0016, sem, 12), M, hueso)
    if cargador:
        c = caja_bm((ancho * .80, hondo * .62, .085), .004, 3)
        t.bm(pieza, 'metal', c, M @ Matrix.Translation((0, .001, alto / 2 + .012)) @ Matrix.Rotation(-.05, 4, 'X'), hueso)
        t.bm(pieza, 'goma', bloque((ancho * .84, hondo * .72, .014), .004, 3), M @ Matrix.Translation((0, .0, alto / 2 + .056)) @ Matrix.Rotation(-.05, 4, 'X'), hueso)
        for d in (-1, 1): t.bm(pieza, 'metal', bloque((.006, hondo * .70, .070), .002), M @ Matrix.Translation((d * ancho * .22, 0, alto / 2 + .010)), hueso)
        # Elástico cruzado sobre el cargador
        A = [(-ancho * .46, -.004, alto * .28), (-ancho * .30, -hondo * .52, alto * .46), (0, -hondo * .50, alto * .62), (ancho * .30, -hondo * .52, alto * .46), (ancho * .46, -.004, alto * .28)]
        cuerda3(t, pieza, 'correa', [tuple(M @ Vector(p)) for p in A], .0021, 6, hueso, 18)
        cinta(t, pieza, 'correa', [tuple(M @ Vector(p)) for p in [(0, -hondo * .53, alto * .64), (0, -hondo * .62, alto * .52), (0, -hondo * .66, alto * .36)]], [tuple(M.to_3x3() @ Vector((0, -1, .2)))] * 3, .013, .0018, hueso)
    if solapa:
        s = bolsa((ancho * 1.05, hondo * 1.12, alto * .36), .008, .06, .0014, sem + 5, 10); t.bm(pieza, mat, s, M @ Matrix.Translation((0, -.0015, alto * .36)), hueso)
        cinta(t, pieza, 'correa', [tuple(M @ Vector(p)) for p in [(0, -hondo * .60, alto * .50), (0, -hondo * .70, alto * .30), (0, -hondo * .72, alto * .10)]], [tuple(M.to_3x3() @ Vector((0, -1, 0)))] * 3, .020, .002, hueso)
        t.bm(pieza, 'metal', caja_bm((.012, .004, .012), .0035, 3), M @ Matrix.Translation((0, -hondo * .74, alto * .16)), hueso)
    # Ribetes cosidos
    for f in (-.32, .02): cinta(t, pieza, 'correa' if False else mat, [tuple(M @ Vector((d * ancho * .5, -hondo * (.42 + .16 * (1 - abs(d) ** 2)), alto * f))) for d in np.linspace(-1, 1, 9)], [tuple(M.to_3x3() @ Vector((0, -1, 0)))] * 9, .022, .0018, hueso)


def tirante(t, pieza, mat, x, ancho, z_frente, z_atras, yf, ya, grueso=.012, hueso='cuerpo'):
    """Del panel de adelante al de atrás, sobre el hombro."""
    pts, nor = [], []
    y0 = yf(x, z_frente); y1 = ya(x, z_atras)
    pts.append((x, y0 - .002, z_frente)); nor.append((0, -1, 0))
    for k in np.linspace(0, 1, 13):
        y = y0 + (y1 - y0) * k; xx = x + math.copysign(.012, x) * math.sin(k * math.pi)
        h = t.tronco.ray_cast(Vector((xx, y, 2.0)), Vector((0, 0, -1)))
        z = h[0].z if h[0] is not None else 1.45
        if k in (0, 1): z = min(z, (z_frente if k == 0 else z_atras) + .03)
        pts.append((xx, y, z + .010)); a = k * math.pi; nor.append((0, -math.cos(a) * .9, math.sin(a) + .25))
    pts.append((x, y1 + .002, z_atras)); nor.append((0, 1, 0))
    P = np.array(pts)
    for _ in range(3): P[1:-1] = P[1:-1] * .5 + (P[:-2] + P[2:]) * .25
    P[1:-1, 2] += .008
    cinta(t, pieza, mat, P, nor, ancho, grueso, hueso, pasos=40)
    return P


def vuelta(t, pieza, mat, z, a0, a1, ancho, sale, grueso, arbol, centro=(0, 0), hueso='cuerpo', n=60, pesos=None, cae=0.0, suave=4, dentro=False):
    """Faja que rodea el cuerpo a esa altura entre dos ángulos."""
    A = np.linspace(a0, a1, n); r = []
    for a in A:
        q = [t.alrededor(a, z + dz, arbol, centro) if not dentro else t.hacia_afuera(a, z + dz, arbol, centro) for dz in (-ancho * .4, 0, ancho * .4)]; q = [x for x in q if x is not None and x < .5]; r.append(max(q) if q else np.nan)
    r = np.array(r); ok = ~np.isnan(r); r = np.interp(A, A[ok], r[ok]); cerrado = abs(a1 - a0) > 6.2
    for _ in range(suave):
        q = np.concatenate([r[-3:-1], r, r[1:3]]) if cerrado else np.pad(r, 2, mode='edge'); r = np.maximum(r, (q[:-4] + q[1:-3] + q[2:-2] + q[3:-1] + q[4:]) / 5) * .5 + .5 * (q[:-4] + q[1:-3] + q[2:-2] + q[3:-1] + q[4:]) / 5
    r = r + sale
    P = [(centro[0] + math.cos(a) * x, centro[1] + math.sin(a) * x, z + cae * math.sin(a)) for a, x in zip(A, r)]
    cinta(t, pieza, mat, P, [(math.cos(a), math.sin(a), 0) for a in A], ancho, grueso, hueso, pesos)
    return lambda a: (centro[0] + math.cos(a) * (np.interp(a, A, r) + grueso), centro[1] + math.sin(a) * (np.interp(a, A, r) + grueso))
