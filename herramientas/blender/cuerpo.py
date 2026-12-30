"""El cuerpo humano de partida (MakeHuman, recursos CC0), con su esqueleto y puesto en la pose del rifle cruzado.
Aquí Z es arriba y el soldado mira hacia -Y. Su izquierda es +X. Metros."""
import json, os
import numpy as np

MH = os.environ.get('MAKEHUMAN', '/home/claude/makehumancommunity/makehuman/makehuman') + '/data/'
ALTO = 1.83                      # sin botas


def _obj():
    vs, uvs, caras, cuvs, grupos, g = [], [], [], [], {}, None
    for l in open(MH + '3dobjs/base.obj'):
        p = l.split()
        if not p: continue
        if p[0] == 'v': vs.append([float(x) for x in p[1:4]])
        elif p[0] == 'vt': uvs.append([float(x) for x in p[1:3]])
        elif p[0] == 'g': g = p[1]
        elif p[0] == 'f':
            t = [q.split('/') for q in p[1:]]
            grupos.setdefault(g, []).append(len(caras)); caras.append([int(q[0]) - 1 for q in t]); cuvs.append([int(q[1]) - 1 for q in t])
    return np.array(vs), np.array(uvs), caras, cuvs, grupos


def _meta(v, nombre, cuanto):
    for l in open(MH + 'targets/' + nombre + '.target'):
        if l[0] != '#' and l.strip():
            p = l.split(); v[int(p[0])] += cuanto * np.array([float(x) for x in p[1:4]])


RASGOS = {
    'macrodetails/caucasian-male-young': 1.0,
    'macrodetails/universal-male-young-maxmuscle-averageweight': 0.62,
    'macrodetails/universal-male-young-averagemuscle-averageweight': 0.38,
    'macrodetails/proportions/male-young-maxmuscle-averageweight-idealproportions': 0.35,
    'macrodetails/caucasian-male-old': 0.0,
    'head/head-rectangular': 0.45, 'head/head-age-incr': 0.35, 'head/head-fat-decr': 0.15,
    'chin/chin-width-incr': 0.45, 'chin/chin-bones-incr': 0.55, 'chin/chin-prominent-incr': 0.25,
    'cheek/l-cheek-bones-incr': 0.5, 'cheek/r-cheek-bones-incr': 0.5, 'cheek/l-cheek-inner-decr': 0.35, 'cheek/r-cheek-inner-decr': 0.35,
}


def rot(eje, a):
    e = np.asarray(eje, float); e = e / np.linalg.norm(e); K = np.array([[0, -e[2], e[1]], [e[2], 0, -e[0]], [-e[1], e[0], 0]])
    return np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K


def uni(v): v = np.asarray(v, float); return v / np.linalg.norm(v)
def marco(d, n):
    """Base con el primer eje en d y el segundo lo más cerca de n."""
    d = uni(d); n = uni(np.asarray(n, float) - d * np.dot(n, d)); return np.stack([d, n, np.cross(d, n)], 1)


class Cuerpo:
    def __init__(s, rasgos=None):
        v, s.uv, s.caras, s.cuv, s.grupos = _obj()
        for k, c in {**RASGOS, **(rasgos or {})}.items():
            if c: _meta(v, k, c)
        v = np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)           # a Z arriba, mirando a -Y
        cuerpo = sorted({i for f in s.grupos['body'] for i in s.caras[f]})
        s.escala = ALTO / (v[cuerpo, 2].max() - v[cuerpo, 2].min())
        v = v * s.escala; v[:, 2] -= v[cuerpo, 2].min(); s.v0 = v
        d = json.load(open(MH + 'rigs/default.mhskel')); w = json.load(open(MH + 'rigs/default_weights.mhw'))['weights']
        s.j = {k: v[i].mean(0) for k, i in d['joints'].items()}
        s.huesos = {k: (b['parent'], s.j[b['head']], s.j[b['tail']]) for k, b in d['bones'].items()}
        s.nombres = list(s.huesos); s.idx = {k: i for i, k in enumerate(s.nombres)}
        s.W = np.zeros((len(v), len(s.nombres)), np.float32)
        for k, l in w.items():
            for i, x in l: s.W[i, s.idx[k]] += x
        s.W /= np.maximum(s.W.sum(1, keepdims=True), 1e-6)
        s.giro = {}                                             # hueso -> rotación en el mundo que se suma a la del padre

    def cabeza_de(s, k): return s.huesos[k][1]

    def matrices(s, giros):
        """giros: hueso -> matriz 3x3 en ejes del mundo, aplicada en su articulación ya colocada."""
        R, T = {}, {}
        def ir(k):
            if k in R: return
            p, h, _ = s.huesos[k]
            if p is None: Rp, Tp = np.eye(3), np.zeros(3)
            else: ir(p); Rp, Tp = R[p], T[p]
            donde = Rp @ h + Tp
            G = giros.get(k)
            Rn = G @ Rp if G is not None else Rp
            R[k] = Rn; T[k] = donde - Rn @ h
        for k in s.nombres: ir(k)
        return R, T

    def posar(s, giros, v=None, W=None):
        v = s.v0 if v is None else v; W = s.W if W is None else W
        R, T = s.matrices(giros)
        A = np.stack([R[k] for k in s.nombres]); B = np.stack([T[k] for k in s.nombres])
        out = np.zeros_like(v)
        for i in range(len(s.nombres)):
            w = W[:, i]
            m = w > 0
            if m.any(): out[m] += w[m, None] * (v[m] @ A[i].T + B[i])
        return out

    # --- Brazos con dos huesos: dónde va la muñeca, hacia dónde el codo, y cómo mira la mano
    def brazo(s, giros, L, muneca, codo_hacia, mano_dir, mano_palma, dedos, pulgar=0.5):
        R, T = s.matrices(giros)
        k1, k2, k3 = 'upperarm01.' + L, 'lowerarm01.' + L, 'wrist.' + L
        p1 = R[k1] @ s.huesos[k1][1] + T[k1]
        h1, h2, h3 = s.huesos[k1][1], s.huesos[k2][1], s.huesos[k3][1]
        a, b = np.linalg.norm(h2 - h1), np.linalg.norm(h3 - h2)
        d = np.asarray(muneca, float) - p1; D = min(np.linalg.norm(d), (a + b) * .995); d = uni(d)
        c = (a * a + D * D - b * b) / (2 * a * D); al = np.sqrt(max(0, 1 - c * c))
        lado = np.asarray(codo_hacia, float); lado = uni(lado - d * np.dot(lado, d))
        codo = p1 + d * a * c + lado * a * al
        muneca = p1 + d * D
        n0 = np.cross(uni(h2 - h1), uni(h3 - h2)); n0 = n0 if np.linalg.norm(n0) > .02 else np.array([0, 0, 1.0])
        n1 = np.cross(uni(codo - p1), uni(muneca - codo))
        G1 = marco(codo - p1, n1) @ marco(h2 - h1, n0).T
        G2 = marco(muneca - codo, n1) @ marco(h3 - h2, n0).T
        giros[k1] = G1 @ np.linalg.inv(R[k1]) if False else G1 @ R[k1].T
        giros[k2] = G2 @ G1.T
        # Mano
        m0 = s.huesos['finger3-1.' + L][1] - h3
        ind, men = s.huesos['finger2-1.' + L][1], s.huesos['finger5-1.' + L][1]
        palma0 = np.cross(uni(m0), uni(men - ind)) * (1 if L == 'R' else -1)
        # palma0 debe salir por la palma: los dedos se doblan hacia ahí
        G3 = marco(mano_dir, mano_palma) @ marco(m0, palma0).T
        giros[k3] = G3 @ G2.T
        # El antebrazo reparte la torsión de la muñeca
        eje = uni(muneca - codo); Rel = G3 @ G2.T
        v = np.cross(eje, [0.3, 0.2, 0.9]); v = uni(v); q = Rel @ v; q = q - eje * np.dot(q, eje)
        tor = np.arctan2(np.dot(np.cross(v, q), eje), np.dot(v, q))
        giros['lowerarm02.' + L] = rot(eje, tor * .6)
        giros[k3] = G3 @ (rot(eje, tor * .6) @ G2).T
        ej = uni(np.cross(mano_palma, mano_dir))           # doblar los dedos hacia la palma
        for f in range(2, 6):
            for i, x in enumerate(dedos): giros['finger%d-%d.%s' % (f, i + 1, L)] = rot(ej, -x * (1 + .05 * (f - 3)))
        lat = uni(mano_dir)
        giros['finger1-1.' + L] = rot(lat, (1 if L == 'R' else -1) * pulgar) @ rot(ej, -.15)
        giros['finger1-2.' + L] = rot(ej, -.35); giros['finger1-3.' + L] = rot(ej, -.35)
        return codo, muneca


# Dónde queda el rifle cruzado en el pecho: su origen y sus ejes (y: hacia la culata, z: hacia la mira)
D = uni([1.04, -0.22, -0.80]); CULATA = np.array([-0.315, -0.215, 1.465])
RY = -D
RZ = uni(np.array([0.34, -0.66, 0.62]) - RY * np.dot(RY, [0.34, -0.66, 0.62]))
RX = np.cross(RY, RZ)
RIFLE_O = CULATA - RY * 0.672
RIFLE_R = np.stack([RX, RY, RZ], 1)


def en_rifle(p): return RIFLE_O + RIFLE_R @ np.asarray(p, float)


def pose_rifle(c, t=1.0):
    """t de 0 (brazos en A) a 1 (rifle en las manos)."""
    g = {}
    g['upperleg01.L'] = rot([0, 0, 1], .16); g['upperleg01.R'] = rot([0, 0, 1], -.16)
    g['clavicle.R'] = rot([0, 0, 1], .10); g['clavicle.L'] = rot([0, 0, 1], -.10)
    F, U, S = -RY, RZ, np.cross(-RY, RZ)              # boca, mira, derecha del rifle
    aga = uni(F * .97 - U * .22)                      # la empuñadura va inclinada
    palma = -S
    muneca = en_rifle([0, 0.330, -0.075]) + S * .030 - aga * .092 - U * .004
    cR, wR = c.brazo(g, 'R', muneca, [-1.0, .35, -.75], aga, palma, (1.05, 1.0, .75), .55)
    d2 = uni(S * .86 + F * .42 + U * .18)
    m2 = en_rifle([0, -0.015, -0.030]) - U * .040 - d2 * .098
    cL, wL = c.brazo(g, 'L', m2, [1.0, .35, -.85], d2, U, (.85, .95, .7), .5)
    if t < 1.0:
        for k in list(g):
            M = g[k]; a = np.arccos(np.clip((np.trace(M) - 1) / 2, -1, 1))
            if a < 1e-4: continue
            e = np.array([M[2, 1] - M[1, 2], M[0, 2] - M[2, 0], M[1, 0] - M[0, 1]]); g[k] = rot(e, a * t)
    return g, dict(codoR=cR, manoR=wR, codoL=cL, manoL=wL)
