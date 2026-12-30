"""Del taller al juego: baja triángulos, calcula sombras de contacto por vértice y escribe los GLB.
   python exportar.py <soldado.npz> <rifle.npz> <carpeta de salida>
En las telas COLOR es (sombra, desgaste, sombra con sombrero). En `varios` COLOR es el color ya sombreado y A guarda el brillo."""
import sys, os, pickle, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from equipo import *
import cuerpo as C

sol = pickle.load(open(sys.argv[1], 'rb')); rif = pickle.load(open(sys.argv[2], 'rb')); FUERA = sys.argv[3]; os.makedirs(FUERA, exist_ok=True); t0 = time.time()
SUELTOS = {  # material -> color, aspereza, metal: lo que no cambia con la ropa va en `varios`
    'correa': ('#4a4734', .92, 0), 'metal': ('#2b2c2e', .42, .6), 'polimero': ('#26282a', .58, 0), 'goma': ('#1b1c1d', .88, 0), 'suela': ('#2b2620', .92, 0), 'cordon': ('#57472f', .9, 0), 'boton': ('#35332a', .55, 0),
    'parche': ('#8a3f2c', .9, 0), 'tira': ('#8a8454', .95, 0), 'tira2': ('#666a3c', .95, 0), 'hueco': ('#0b0b0b', .95, 0), 'cromo': ('#8d9092', .28, .8), 'marca': ('#cfc7b0', .8, 0), 'mango': ('#4a4636', .85, 0), 'hoja': ('#2a2c2f', .4, .5), 'colchoneta': ('#4c5139', .95, 0), 'auricular': ('#565340', .72, 0)}
DUROS = {'metal', 'polimero', 'goma', 'suela', 'boton', 'hueco', 'cromo', 'marca', 'mango', 'hoja', 'pol', 'pol2', 'arena', 'auricular', 'vidrio', 'lente', 'reloj_caja', 'casco'}
#                    detallado, ligero (triángulos por pieza y material; lo que no está, se queda o baja al 22 %)
TOPE = {('camisa', 'camisa'): (17000, 2300), ('pantalon', 'pantalon'): (14000, 1900), ('cabeza', 'piel'): (14000, 1500), ('cabeza', 'ojo'): (1200, 160), ('guantes', 'guante'): (11000, 1500), ('manos', 'piel_mano'): (9000, 1400),
        ('botas', 'bota'): (9000, 900), ('botas', 'bota2'): (1900, 300), ('botas', 'suela'): (2584, 420), ('botas', 'cordon'): (4600, 240), ('botas', 'metal'): (1400, 0), ('cinturon', 'chaleco'): (4500, 520), ('cinturon', 'bolsa'): (3600, 480),
        ('boonie', 'sombrero'): (8000, 900), ('boonie', 'correa'): (1200, 120), ('boonie', 'tira'): (3600, 700), ('boonie', 'tira2'): (3600, 700), ('bufanda', 'bufanda'): (8000, 800), ('casco', 'casco'): (6500, 800), ('gorra', 'sombrero'): (4000, 500),
        ('pelo', 'pelo'): (4000, 500), ('mochila', 'mochila'): (9000, 1100), ('rodilleras', 'rodillera'): (4080, 420)}
for v in ('chaleco', 'chaleco_ligero', 'chaleco_pesado', 'blindado_oculto', 'blindado_liso', 'blindado_asalto', 'pechera_cuatro', 'pechera_alforjas'):
    TOPE[(v, 'chaleco')] = (7500, 950); TOPE[(v, 'bolsa')] = (5200, 760); TOPE[(v, 'correa')] = (5200, 420)

limpiar()

def juntar(ms):
    co, fs, uv, ps, n = [], [], [], {}, 0; tot = sum(len(m[0]) for m in ms)
    for c, f, u, w in ms:
        for k, x in w.items(): ps.setdefault(k, np.zeros(tot, np.float32))[n:n + len(c)] = x
        co.append(c); fs.extend([[i + n for i in q] for q in f]); uv.append(u); n += len(c)
    return np.concatenate(co), fs, np.concatenate(uv), ps


def objeto_de(nombre, ms, duro):
    co, fs, uv, ps = juntar(ms); m = malla(nombre, co, fs, True)
    if len(m.loops) == len(uv): m.uv_layers.new(name='uv').data.foreach_set('uv', uv.astype(np.float32).ravel())
    else: m.uv_layers.new(name='uv'); print('   uv perdida', nombre)
    o = objeto(nombre, m)
    for k, w in ps.items():
        g = o.vertex_groups.new(name=k)
        for i in np.nonzero(w > .004)[0]: g.add([int(i)], float(w[i]), 'REPLACE')
    bm = bmesh.new(); bm.from_mesh(m); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(m); bm.free()
    if duro: m.set_sharp_from_angle(angle=math.radians(38))
    return o


def bajar(o, tope, duro):
    n = len(o.data.polygons)
    if tope is None or n <= tope * 1.05: return o
    alto = o.data.copy(); oa = objeto('alto', alto); 
    d = o.modifiers.new('d', 'DECIMATE'); d.ratio = max(tope / n, .004); d.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = o; dg = bpy.context.evaluated_depsgraph_get()
    m = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); o.modifiers.clear(); o.data = m
    if not duro:                        # las normales de la malla fina, para que las arrugas se sigan viendo
        tr = o.modifiers.new('n', 'DATA_TRANSFER'); tr.object = oa; tr.use_loop_data = True; tr.data_types_loops = {'CUSTOM_NORMAL'}; tr.loop_mapping = 'POLYINTERP_NEAREST'
        dg = bpy.context.evaluated_depsgraph_get(); m2 = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); o.modifiers.clear(); o.data = m2
    else: m.set_sharp_from_angle(angle=math.radians(42))
    bpy.data.objects.remove(oa)
    return o


def arbol(piezas, partes):
    vs, fs, n = [], [], 0
    for (p, m), ms in partes.items():
        if p in piezas and m not in ('vidrio',):
            for c, f, u, w in ms: vs.extend(map(tuple, np.asarray(c, float))); fs.extend([[i + n for i in q] for q in f]); n += len(c)
    return BVHTree.FromPolygons(vs, fs)

rng = np.random.default_rng(1); u1, u2 = rng.random(44), rng.random(44); r = np.sqrt(u1); HEM = np.stack([r * np.cos(2 * np.pi * u2), r * np.sin(2 * np.pi * u2), np.sqrt(1 - u1)], 1)

def sombra(o, arboles, largo=.28):
    m = o.data; out = np.ones((len(m.vertices), len(arboles)))
    for i, v in enumerate(m.vertices):
        n = v.normal
        if n.length < .1: continue
        q = n.to_track_quat('Z', 'Y').to_matrix(); p = v.co + n * .0025
        ds = [q @ Vector(h) for h in HEM]
        for k, a in enumerate(arboles):
            oc = 0.0
            for d in ds:
                h = a.ray_cast(p, d, largo)
                if h[0] is not None: oc += (1 - h[3] / largo) ** .6
            out[i, k] = 1 - oc / len(ds)
    return np.clip(out, 0, 1) ** 1.15


def filo(o):
    """Cuánto sobresale cada vértice: donde el uso pela y aclara."""
    m = o.data; out = np.zeros(len(m.vertices)); bm = bmesh.new(); bm.from_mesh(m)
    for v in bm.verts:
        s = 0; 
        for e in v.link_edges: w = e.other_vert(v); d = (w.co - v.co); l = d.length; s += -(d.dot(v.normal) / l) if l > 1e-7 else 0
        out[v.index] = s / max(1, len(v.link_edges))
    bm.free(); return np.clip(out * 2.2 + .5, 0, 1)


def pintar(o, rgba):
    a = o.data.color_attributes.new('Color', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', rgba.astype(np.float32).ravel()); o.data.color_attributes.active_color = a


MAT = {}
def material(n):
    if n not in MAT: MAT[n] = bpy.data.materials.new(n); MAT[n].use_nodes = True
    return MAT[n]

BASE = ['camisa', 'pantalon', 'cabeza', 'guantes', 'botas', 'cinturon', 'pistolera', 'rodilleras']
def oclusores(p):
    q = BASE + (['bufanda', 'auricular'] if p not in ('pelo', 'casco', 'gorra') else [])
    if p.startswith(('chaleco', 'blindado', 'pechera')) or p == 'mochila': return [q + [p], None]
    if p in ('manos',): return [['camisa', 'manos'], None]
    if p in ('casco', 'gorra', 'pelo', 'boonie'): return [['cabeza', p, 'bufanda'], None]
    if p in ('camisa', 'bufanda', 'cinturon', 'pantalon'): return [q + ['chaleco', 'mochila'], None]
    if p in ('cabeza', 'auricular', 'gafas'): return [['cabeza', 'bufanda', 'auricular'], ['cabeza', 'bufanda', 'auricular', 'boonie']]
    return [q + [p], None]

ARB = {}
def procesar(partes, nivel, prefijo, soldado=True):
    """nivel 0 detallado, 1 ligero. Devuelve los objetos ya unidos por pieza y material final."""
    fin = {}
    for (p, m), ms in partes.items():
        top = TOPE.get((p, m), (None, None))[nivel]; duro = m in DUROS; n0 = sum(sum(len(f) - 2 for f in x[1]) for x in ms)
        if top == 0: continue
        if top is None and nivel == 1: top = max(12, int(n0 * (.22 if soldado else .30)))
        o = bajar(objeto_de(p + '_' + m, ms, duro), top, duro)
        occ = oclusores(p) if soldado else [[p], None]
        for q in occ:
            if q is not None and tuple(q) not in ARB: ARB[tuple(q)] = arbol(q, partes)
        s = sombra(o, [ARB[tuple(q)] for q in occ if q is not None], .28 if soldado else .05); a = s[:, 0]; b = s[:, -1]; e = filo(o)
        if m in SUELTOS:
            h, asp, met = SUELTOS[m]; base = np.array(hexa(h)); des = np.clip((e - .62) * 2.2, 0, 1) * (.5 if m in ('metal', 'pol', 'polimero') else .3); rgb = base[None] * (1 - des[:, None]) + (base * 2.4 + .02)[None] * des[:, None]
            sm = (a if p not in ('auricular', 'gafas') else (a + b) / 2)[:, None]; rgba = np.concatenate([rgb * (.22 + .78 * sm), np.full((len(a), 1), 1 - asp if met == 0 else 1 - asp)], 1); final = 'varios'
        else: rgba = np.stack([a, e, b, np.ones(len(a))], 1); final = m
        pintar(o, rgba); o.data.materials.clear(); o.data.materials.append(material(final)); fin.setdefault(p, {}).setdefault(final, []).append(o)
    res = []
    for p, por in fin.items():
        objs = []
        for f, os_ in por.items():
            bpy.ops.object.select_all(action='DESELECT')
            for x in os_: x.select_set(True)
            bpy.context.view_layer.objects.active = os_[0]
            if len(os_) > 1: bpy.ops.object.join()
            objs.append(os_[0])
        bpy.ops.object.select_all(action='DESELECT')
        for x in objs: x.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1: bpy.ops.object.join()
        objs[0].name = p; objs[0].data.name = prefijo + p; res.append(objs[0])
    return res


def girado(partes, G=None, O=None):
    """Media vuelta: en el juego se mira hacia -Z, que aquí es +Y."""
    H = np.array([[-1, 0, 0], [0, -1, 0], [0, 0, 1.0]])
    for k, ms in partes.items(): partes[k] = [((np.asarray(c, float) @ H.T), f, u, w) for c, f, u, w in ms]

ART = sol['articulaciones']; H = np.array([[-1, 0, 0], [0, -1, 0], [0, 0, 1.0]]); art = {k: H @ np.asarray(v) for k, v in ART.items()}
def esqueleto():
    a = bpy.data.armatures.new('esqueleto'); o = bpy.data.objects.new('esqueleto', a); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='EDIT')
    L = {'cuerpo': (None, np.array([0, 0, .93])), 'cabeza': ('cuerpo', np.array([0, art['neck01'][1], 1.615]))}
    for s in 'LR':
        L['brazo.' + s] = ('cuerpo', art['upperarm01.' + s]); L['antebrazo.' + s] = ('brazo.' + s, art['lowerarm01.' + s]); L['mano.' + s] = ('antebrazo.' + s, art['wrist.' + s])
        L['muslo.' + s] = ('cuerpo', art['upperleg01.' + s]); L['pierna.' + s] = ('muslo.' + s, art['lowerleg01.' + s]); L['pie.' + s] = ('pierna.' + s, art['foot.' + s])
    for k, (p, h) in L.items(): b = a.edit_bones.new(k); b.head = h; b.tail = h + np.array([0, .08, 0]); b.roll = 0
    for k, (p, h) in L.items():
        if p: a.edit_bones[k].parent = a.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT'); return o


def escribir(nombre, objs, arm=None):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True); o.data.validate(clean_customdata=False)
        if arm is not None:
            o.parent = arm; md = o.modifiers.new('a', 'ARMATURE'); md.object = arm
        else: o.vertex_groups.clear()
    if arm is not None: arm.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(FUERA, nombre), export_format='GLB', use_selection=True, export_apply=False, export_animations=False, export_skins=arm is not None, export_all_influences=False, export_influence_nb=4, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_normals=True, export_tangents=False, export_materials='EXPORT', export_yup=True, export_morph=False, export_def_bones=False)
    n = sum(len(o.data.polygons) for o in objs); print(nombre, 'tri', n, round(os.path.getsize(os.path.join(FUERA, nombre)) / 1e6, 2), 'MB', round(time.time() - t0), 's', flush=True)
    return n

girado(sol['partes'])
for nivel, nombre in ((0, 'soldado.glb'), (1, 'soldado_ligero.glb')):
    if len(sys.argv) > 4 and str(nivel) not in sys.argv[4]: continue
    objs = procesar(sol['partes'], nivel, 's%d_' % nivel); print({o.name: len(o.data.polygons) for o in objs}); arm = esqueleto(); escribir(nombre, objs, arm)
    for o in objs + [arm]: bpy.data.objects.remove(o)
ARB.clear()
for k in list(rif['partes']):
    if k[0] in ('chasis',): pass
for nivel, nombre in ((0, 'rifle.glb'), (1, 'rifle_ligero.glb')):
    if len(sys.argv) > 4 and str(nivel) not in sys.argv[4]: continue
    objs = procesar(rif['partes'], nivel, 'r%d_' % nivel, False); print({o.name: len(o.data.polygons) for o in objs}); escribir(nombre, objs)
    for o in objs: bpy.data.objects.remove(o)
import json
json.dump({'articulaciones': {k: [float(x) for x in (v[0], v[2], -v[1])] for k, v in art.items()}, 'rifle_origen': (lambda v: [float(v[0]), float(v[2]), float(-v[1])])(H @ C.RIFLE_O), 'rifle_ejes': [[float(q[0]), float(q[2]), float(-q[1])] for q in (H @ C.RIFLE_R).T], 'manos': {k: (lambda v: [float(v[0]), float(v[2]), float(-v[1])])(H @ np.asarray(sol['info'][k])) for k in sol['info']}}, open(os.path.join(FUERA, 'medidas.json'), 'w'), indent=1)
