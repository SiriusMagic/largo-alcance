"""Simula la camisa y el pantalón sobre el cuerpo mientras los brazos suben al rifle: así salen arrugas de verdad.
   python telas.py <salida.npz>"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *
import cuerpo as C

GRUPOS = {'cuerpo': ['root', 'pelvis', 'spine', 'clavicle', 'shoulder01', 'breast'], 'cabeza': ['neck', 'head', 'jaw', 'special', 'levator', 'oculi', 'orbic', 'oris', 'risor', 'temporal', 'tongue', 'eye']}


def pesos_grupo(c):
    """Suma los huesos de MakeHuman en los pocos que mueve el juego."""
    out = {}
    for i, k in enumerate(c.nombres):
        l = '.L' if k.endswith('.L') else '.R'
        g = 'cuerpo'
        if k.startswith('upperarm'): g = 'brazo' + l
        elif k.startswith('lowerarm'): g = 'antebrazo' + l
        elif k.startswith(('wrist', 'finger', 'metacarpal')): g = 'mano' + l
        elif k.startswith('upperleg'): g = 'muslo' + l
        elif k.startswith('lowerleg'): g = 'pierna' + l
        elif k.startswith(('foot', 'toe')): g = 'pie' + l
        elif any(k.startswith(p) for p in GRUPOS['cabeza']): g = 'cabeza'
        out.setdefault(g, np.zeros(len(c.v0))); out[g] = out[g] + c.W[:, i]
    return out


def subdividida(nombre, vs, caras, uvs_c, capas, niveles):
    """Malla con UV y capas de vértice (pesos), subdividida; devuelve posición, caras, uv por esquina y capas."""
    us = sorted({i for f in caras for i in f}); mp = {a: b for b, a in enumerate(us)}
    m = malla(nombre, vs[us], [[mp[i] for i in f] for f in caras])
    uv = m.uv_layers.new(name='uv')
    uv.data.foreach_set('uv', np.array(uvs_c, np.float32).ravel())
    o = objeto(nombre, m)
    for k, w in capas.items():
        g = o.vertex_groups.new(name=k)
        for i, a in enumerate(us):
            if w[a] > 1e-4: g.add([i], float(w[a]), 'REPLACE')
    s = o.modifiers.new('s', 'SUBSURF'); s.levels = niveles; s.render_levels = niveles
    dg = bpy.context.evaluated_depsgraph_get()
    e = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    n = len(e.vertices); co = np.empty(n * 3, np.float32); e.vertices.foreach_get('co', co)
    W = {k: np.zeros(n, np.float32) for k in capas}; nm = [g.name for g in o.vertex_groups]
    for v in e.vertices:
        for g in v.groups: W[nm[g.group]][v.index] = g.weight
    fs = [list(p.vertices) for p in e.polygons]
    u = np.empty(len(e.loops) * 2, np.float32); e.uv_layers[0].data.foreach_get('uv', u)
    bpy.data.objects.remove(o)
    return co.reshape(-1, 3), fs, u.reshape(-1, 2), W


def normales(co, fs):
    m = malla('n', co, fs); n = np.empty(len(co) * 3, np.float32); m.vertices.foreach_get('normal', n); bpy.data.meshes.remove(m)
    return n.reshape(-1, 3)


def interpolar(c, puntos0, giros):
    pass


def simular(nombre, c, co0, fs, Wmh, clavo, cuadros, holgura, cuerpo_o, espesor, corte=None, dobla=0.07):
    """co0: la prenda en reposo. Wmh: pesos por hueso de MakeHuman para que lo clavado siga al cuerpo."""
    m = malla(nombre, co0, fs); o = objeto(nombre, m)
    o.shape_key_add(name='Basis')
    N = 9
    for k in range(1, N):
        g, _ = C.pose_rifle(c, k / (N - 1)); p = c.posar(g, co0, Wmh)
        s = o.shape_key_add(name='k%d' % k); s.data.foreach_set('co', p.astype(np.float32).ravel())
        for q in range(N): s.value = 1.0 if q == k else 0.0; s.keyframe_insert('value', frame=5 + q * cuadros / (N - 1))
    if corte is not None:                       # el patrón, más largo que el brazo o la pierna: lo que sobra se arruga
        o.shape_key_add(name='corte').data.foreach_set('co', corte.astype(np.float32).ravel())
        o.data.shape_keys.key_blocks['corte'].value = 0.0
    g = o.vertex_groups.new(name='clavo')
    for i in np.nonzero(clavo > 0)[0]: g.add([int(i)], float(clavo[i]), 'REPLACE')
    md = o.modifiers.new('tela', 'CLOTH'); s = md.settings
    s.quality = 7; s.mass = 0.25; s.air_damping = 2.5
    s.tension_stiffness = 18; s.compression_stiffness = 18; s.shear_stiffness = 6; s.bending_stiffness = dobla
    s.tension_damping = 12; s.compression_damping = 12; s.shear_damping = 8; s.bending_damping = 0.6
    s.vertex_group_mass = 'clavo'; s.pin_stiffness = 1.0
    s.shrink_min = -holgura; s.use_dynamic_mesh = False
    if corte is not None: s.rest_shape_key = o.data.shape_keys.key_blocks['corte']
    cs = md.collision_settings; cs.collision_quality = 3; cs.distance_min = espesor; cs.use_self_collision = False
    md.point_cache.frame_start = 1; md.point_cache.frame_end = 200
    return o


def correr(objs, hasta):
    e = bpy.context.scene; e.frame_start = 1; e.frame_end = hasta
    for f in range(1, hasta + 1): e.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); r = []
    for o in objs:
        q = o.evaluated_get(dg).to_mesh(); co = np.empty(len(q.vertices) * 3, np.float32); q.vertices.foreach_get('co', co); r.append(co.reshape(-1, 3).copy())
    return r


if __name__ == '__main__':
    import time; t0 = time.time()
    limpiar(); bpy.context.scene.render.fps = 24; bpy.context.scene.gravity = (0, 0, -9.8)
    c = C.Cuerpo(); W = pesos_grupo(c)
    CUADROS = 40
    # Cuerpo que choca, sin cabeza ni manos
    fb = [c.caras[f] for f in c.grupos['body']]
    b0, bf, _, bW = subdividida('cb', c.v0, fb, [c.uv[i] for f in c.grupos['body'] for i in c.cuv[f]], {k: c.W[:, i] for i, k in enumerate(c.nombres)}, 1)
    bWm = np.stack([bW[k] for k in c.nombres], 1); bWm /= np.maximum(bWm.sum(1, keepdims=True), 1e-6)
    cu = objeto('cuerpo', malla('cuerpo', b0, bf)); cu.shape_key_add(name='Basis'); N = 9
    for k in range(1, N):
        g, _ = C.pose_rifle(c, k / (N - 1)); s = cu.shape_key_add(name='k%d' % k); s.data.foreach_set('co', c.posar(g, b0, bWm).astype(np.float32).ravel())
        for q in range(N): s.value = 1.0 if q == k else 0.0; s.keyframe_insert('value', frame=5 + q * CUADROS / (N - 1))
    cm = cu.modifiers.new('c', 'COLLISION'); cu.collision.thickness_outer = 0.004; cu.collision.cloth_friction = 12
    # Prendas, de la malla de mallas de MakeHuman
    T = c.grupos['helper-tights']; z = lambda f: c.v0[c.caras[f], 2].mean()
    arr = lambda f, ks: sum(W[k][c.caras[f]].mean() for k in ks)
    brazos = ['brazo.L', 'brazo.R', 'antebrazo.L', 'antebrazo.R', 'mano.L', 'mano.R']
    fc = [f for f in T if z(f) > 0.93 or arr(f, brazos) > .5]; fp = [f for f in T if .205 < z(f) < 1.055 and arr(f, brazos) < .5]
    res = {}
    objs = []; datos = []
    capas = {**{'g_' + k: v for k, v in W.items()}, **{k: c.W[:, i] for i, k in enumerate(c.nombres)}}
    for nom, caras in (('camisa', fc), ('pantalon', fp)):
        co, fs, uv, w = subdividida(nom, c.v0, [c.caras[f] for f in caras], [c.uv[i] for f in caras for i in c.cuv[f]], capas, 2)
        Wm = np.stack([w[k] for k in c.nombres], 1); Wm /= np.maximum(Wm.sum(1, keepdims=True), 1e-6); Wg = {k: w['g_' + k] for k in W}
        n = normales(co, fs)
        # Orillas de la prenda
        bm = bmesh.new(); me = malla('q', co, fs); bm.from_mesh(me); bm.verts.ensure_lookup_table()
        orilla = np.array([v.is_boundary for v in bm.verts]); ve = [[e.other_vert(v).index for e in v.link_edges] for v in bm.verts]; bm.free()
        clavo = orilla.astype(float)
        for _ in range(5): clavo = np.array([max(clavo[i], max((clavo[j] for j in ve[i]), default=0) * .72) for i in range(len(co))])
        clavo[clavo < .25] = 0
        if nom == 'camisa':
            an = Wg['antebrazo.L'] + Wg['antebrazo.R']; br = Wg['brazo.L'] + Wg['brazo.R']
            afuera = .013 + .010 * br + .009 * an
            holg = .02
            corte = p0 = co + n * afuera[:, None]; corte = corte.copy()
            for l in 'LR':
                a, b = c.cabeza_de('upperarm01.' + l), c.cabeza_de('wrist.' + l); e = C.uni(b - a)
                t = np.clip((co - a) @ e, 0, 9); corte += (t * .13 * (Wg['brazo.' + l] + Wg['antebrazo.' + l] + Wg['mano.' + l]))[:, None] * e
            corte[:, 2] += (co[:, 2] - 1.45) * .05
        else:
            zz = co[:, 2]; afuera = .012 + .014 * np.exp(-((zz - .70) / .22) ** 2) + .022 * np.exp(-((zz - .32) / .17) ** 2)
            holg = .02
            corte = co + n * afuera[:, None]; corte[:, 2] += np.minimum(0, co[:, 2] - .90) * .13
        p = co + n * afuera[:, None]
        o = simular(nom, c, p, fs, Wm, clavo, CUADROS, holg, cu, .005, corte)
        objs.append(o); datos.append((nom, co, fs, uv, Wg, p))
        print(nom, len(co), round(time.time() - t0, 1), flush=True)
    r = correr(objs, 5 + CUADROS + 22)
    print('simulado', round(time.time() - t0, 1))
    for (nom, co, fs, uv, Wg, p), fin in zip(datos, r):
        res[nom + '_co'] = fin; res[nom + '_f'] = np.array(fs, np.int32); res[nom + '_uv'] = uv; res[nom + '_reposo'] = co
        for k, w in Wg.items(): res[nom + '_w_' + k] = w
    np.savez_compressed(sys.argv[1], **res)
