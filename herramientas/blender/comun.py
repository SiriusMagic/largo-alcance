"""Ayudas de Blender que comparten los guiones: mallas, materiales y ruido. Se usa con `pip install bpy`."""
import bpy, bmesh, math, random
import numpy as np
from mathutils import Vector, Matrix, Euler, noise


def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def objeto(nombre, malla, mat=None, lugar=(0, 0, 0), giro=(0, 0, 0), escala=(1, 1, 1), en=None):
    o = bpy.data.objects.new(nombre, malla)
    (en or bpy.context.scene.collection).objects.link(o)
    o.location, o.rotation_euler, o.scale = lugar, giro, escala
    if mat is not None and not malla.materials:
        malla.materials.append(mat)
    return o


def malla(nombre, vs, caras, suave=True):
    m = bpy.data.meshes.new(nombre)
    m.from_pydata([tuple(v) for v in vs], [], [tuple(int(i) for i in c) for c in caras])
    m.validate()
    if suave:
        m.shade_smooth()
    m.update()
    return m


def rejilla(nombre, X, Y, Z, suave=True, cierra=False):
    """Malla de una rejilla de puntos (n, m)."""
    n, k = X.shape
    vs = np.stack([X, Y, Z], -1).reshape(-1, 3)
    i = np.arange(n * k).reshape(n, k)
    if cierra:
        i = np.concatenate([i, i[:, :1]], 1)
    q = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    m = bpy.data.meshes.new(nombre)
    m.vertices.add(len(vs))
    m.vertices.foreach_set("co", vs.astype(np.float32).ravel())
    m.loops.add(len(q) * 4)
    m.loops.foreach_set("vertex_index", q.ravel().astype(np.int32))
    m.polygons.add(len(q))
    m.polygons.foreach_set("loop_start", np.arange(0, len(q) * 4, 4, dtype=np.int32))
    m.update(calc_edges=True)
    if suave:
        m.shade_smooth()
    return m


def caja_bm(medida, bisel=0.01, partes=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=medida, verts=bm.verts)
    if bisel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bisel, min(medida) * 0.45), segments=partes, profile=0.6, affect='EDGES')
    return bm


def de_bm(nombre, bm, suave=True):
    m = bpy.data.meshes.new(nombre)
    bm.to_mesh(m)
    bm.free()
    if suave:
        m.shade_smooth()
    return m


def caja(nombre, medida, mat, lugar=(0, 0, 0), giro=(0, 0, 0), bisel=0.01, partes=2, en=None):
    return objeto(nombre, de_bm(nombre, caja_bm(medida, bisel, partes)), mat, lugar, giro, en=en)


def tubo(nombre, puntos, radio, mat, lados=10, en=None):
    """Tubo que sigue una línea de puntos. `radio` puede ser una lista."""
    p = np.array(puntos, float)
    n = len(p)
    r = np.broadcast_to(np.array(radio, float), (n,))
    t = np.gradient(p, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None] + 1e-9
    a = np.array([0, 0, 1.0]) if abs(t[0][2]) < 0.9 else np.array([1.0, 0, 0])
    U = []
    u = np.cross(t[0], a); u /= np.linalg.norm(u)
    for i in range(n):
        u = u - t[i] * u.dot(t[i]); u /= np.linalg.norm(u) + 1e-9
        U.append(u.copy())
    U = np.array(U); V = np.cross(t, U)
    ang = np.linspace(0, 2 * np.pi, lados, endpoint=False)
    P = p[:, None] + (U[:, None] * np.cos(ang)[None, :, None] + V[:, None] * np.sin(ang)[None, :, None]) * r[:, None, None]
    m = rejilla(nombre, P[..., 0], P[..., 1], P[..., 2], cierra=True)
    bm = bmesh.new(); bm.from_mesh(m); bm.verts.ensure_lookup_table()
    bm.faces.new([bm.verts[i] for i in range(lados)][::-1]); bm.faces.new([bm.verts[(n - 1) * lados + i] for i in range(lados)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(m); bm.free(); m.shade_smooth()
    return objeto(nombre, m, mat, en=en)


# --- Ruido con numpy -------------------------------------------------------------------------

def _hash(ix, iy, s):
    h = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + s * 1442695041) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFFFF) / 4294967295.0


def valor(x, y, s=0):
    """Ruido de gradiente 2D, -1..1."""
    x0, y0 = np.floor(x), np.floor(y)
    fx, fy = x - x0, y - y0
    ux, uy = fx * fx * fx * (fx * (fx * 6 - 15) + 10), fy * fy * fy * (fy * (fy * 6 - 15) + 10)
    def g(dx, dy):
        a = _hash(x0 + dx, y0 + dy, s) * 2 * np.pi
        return np.cos(a) * (fx - dx) + np.sin(a) * (fy - dy)
    return 1.5 * ((g(0, 0) * (1 - ux) + g(1, 0) * ux) * (1 - uy) + (g(0, 1) * (1 - ux) + g(1, 1) * ux) * uy)


def fbm(x, y, octavas=5, s=0, gana=0.5, crece=2.03):
    v, a, t = 0, 1.0, 0
    for k in range(octavas):
        v = v + a * valor(x, y, s + k * 17); t += a
        x, y, a = x * crece + 13.7, y * crece - 7.1, a * gana
    return v / t


def crestas(x, y, octavas=6, s=0, gana=0.5, crece=2.05):
    v, a, t, w = 0, 1.0, 0, 1.0
    for k in range(octavas):
        n = (1 - np.abs(valor(x, y, s + k * 31))) ** 2
        v = v + a * n * w; t += a
        w = np.clip(n * 1.6, 0, 1)
        x, y, a = x * crece + 5.3, y * crece + 9.9, a * gana
    return v / t


# --- Materiales por nodos --------------------------------------------------------------------

class Nodos:
    """Arma un material con poco texto: n('TexNoise', Scale=4) devuelve el nodo."""
    def __init__(self, nombre):
        self.mat = bpy.data.materials.new(nombre)
        self.mat.use_nodes = True
        self.t = self.mat.node_tree
        self.t.nodes.clear()
        self.sale = self.t.nodes.new('ShaderNodeOutputMaterial')

    def n(self, tipo, **k):
        o = self.t.nodes.new('ShaderNode' + tipo)
        for a, v in k.items():
            if a.startswith('_'):
                setattr(o, a[1:], v)
            else:
                e = o.inputs[a.replace('_', ' ')] if a.replace('_', ' ') in o.inputs else o.inputs[int(a[1:])]
                if hasattr(v, 'is_output') or isinstance(v, bpy.types.NodeSocket):
                    self.t.links.new(v, e)
                else:
                    e.default_value = v
        return o

    def une(self, a, b):
        self.t.links.new(a, b)

    def mate(self, op, a, b=0.0, c=None, limita=False):
        o = self.t.nodes.new('ShaderNodeMath'); o.operation = op; o.use_clamp = limita
        for i, v in enumerate([a, b] + ([c] if c is not None else [])):
            if isinstance(v, bpy.types.NodeSocket): self.une(v, o.inputs[i])
            else: o.inputs[i].default_value = v
        return o.outputs[0]

    def rampa(self, f, paradas, modo='LINEAR'):
        o = self.t.nodes.new('ShaderNodeValToRGB'); o.color_ramp.interpolation = modo
        e = o.color_ramp.elements
        while len(e) < len(paradas): e.new(0.5)
        for i, (p, c) in enumerate(paradas):
            e[i].position = p; e[i].color = (*(c if hasattr(c, '__len__') else (c, c, c)), 1)[:4]
        self.une(f, o.inputs[0])
        return o.outputs[0]

    def mezcla(self, f, a, b, modo='MIX'):
        o = self.t.nodes.new('ShaderNodeMix'); o.data_type = 'RGBA'; o.blend_type = modo
        ent = [o.inputs[0], [i for i in o.inputs if i.name == 'A' and i.type == 'RGBA'][0], [i for i in o.inputs if i.name == 'B' and i.type == 'RGBA'][0]]
        for e, v in zip(ent, (f, a, b)):
            if isinstance(v, bpy.types.NodeSocket): self.une(v, e)
            elif e.type == 'RGBA': e.default_value = (*v, 1)[:4]
            else: e.default_value = v
        return [s for s in o.outputs if s.type == 'RGBA'][0]

    def coord(self, cual='Object'):
        if cual == 'mundo':
            return self.t.nodes.new('ShaderNodeNewGeometry').outputs['Position']
        return self.t.nodes.new('ShaderNodeTexCoord').outputs[cual]

    def ruido(self, v, escala, detalle=5, aspero=0.55, deforma=0.0):
        o = self.n('TexNoise', Vector=v, Scale=escala, Detail=detalle, Roughness=aspero, Distortion=deforma)
        return o.outputs[0]

    def relieve(self, alto, fuerza=0.3, dist=0.02, antes=None):
        o = self.n('Bump', Height=alto, Strength=fuerza, Distance=dist)
        if antes is not None: self.une(antes, o.inputs['Normal'])
        return o.outputs[0]

    def pbr(self, color, aspero=0.8, metal=0.0, normal=None, **k):
        o = self.t.nodes.new('ShaderNodeBsdfPrincipled')
        for e, v in {'Base Color': color, 'Roughness': aspero, 'Metallic': metal, **{a.replace('_', ' '): b for a, b in k.items()}}.items():
            if isinstance(v, bpy.types.NodeSocket): self.une(v, o.inputs[e])
            elif o.inputs[e].type == 'RGBA': o.inputs[e].default_value = (*v, 1)[:4]
            else: o.inputs[e].default_value = v
        if normal is not None: self.une(normal, o.inputs['Normal'])
        return o.outputs[0]

    def fin(self, s, desplaza=None):
        self.une(s, self.sale.inputs['Surface'])
        if desplaza is not None:
            self.une(desplaza, self.sale.inputs['Displacement'])
        return self.mat


def hexa(h):
    """#rrggbb a lineal"""
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def tela(nombre, color, trama=900.0, mancha=0.35, arruga=0.4, aspero=0.95, sucio=None, escala=1.0, coord='Object'):
    """Lona o cordura: trama fina, arrugas y manchas."""
    N = Nodos(nombre); v = N.coord(coord)
    m = N.ruido(v, 3.0 * escala, 6, 0.6)
    f = N.ruido(v, 28.0 * escala, 4, 0.6)
    c = N.mezcla(N.rampa(m, [(0.3, 0.0), (0.72, 1.0)]), tuple(x * (1 - mancha) for x in color), tuple(min(1, x * (1 + mancha * 0.5)) for x in color))
    c = N.mezcla(N.rampa(f, [(0.45, 0.0), (0.8, 0.5)]), c, sucio or tuple(x * 0.55 for x in color))
    w1 = N.n('TexWave', Vector=v, Scale=trama * 0.31, Distortion=0.4).outputs[1]
    w2 = N.n('TexWave', Vector=v, Scale=trama * 0.31, Distortion=0.4, _bands_direction='Y').outputs[1]
    n1 = N.relieve(N.mate('ADD', w1, w2), 0.18, 0.0006)
    n2 = N.relieve(N.ruido(v, 9 * escala, 5, 0.6, 1.2), arruga, 0.02 / escala, n1)
    return N.fin(N.pbr(c, aspero, normal=n2, Specular_IOR_Level=0.2))


def metal_pintado(nombre, color, aspero=0.55, gasto=0.5, debajo=(0.18, 0.17, 0.16), metal=0.0):
    N = Nodos(nombre); v = N.coord('Object')
    punta = N.t.nodes.new('ShaderNodeNewGeometry').outputs['Pointiness']
    filo = N.rampa(punta, [(0.50, 0.0), (0.56, 1.0)])
    r = N.ruido(v, 40, 6, 0.7)
    q = N.mate('MULTIPLY', filo, N.rampa(r, [(0.45, 0.0), (0.62, 1.0)]))
    q = N.mate('MULTIPLY', q, gasto)
    m = N.ruido(v, 4, 6, 0.65)
    c = N.mezcla(N.rampa(m, [(0.35, 0), (0.7, 1)]), tuple(x * 0.72 for x in color), color)
    polvo = N.rampa(N.ruido(v, 11, 6, 0.7), [(0.56, 0.0), (0.80, 0.30)])
    c = N.mezcla(polvo, c, hexa('#7d6b50'))
    c = N.mezcla(q, c, debajo)
    n = N.relieve(N.ruido(v, 160, 3, 0.6), 0.12, 0.002)
    return N.fin(N.pbr(c, N.mate('ADD', aspero, N.mate('MULTIPLY', polvo, 0.3)), metal, n))


def madera(nombre, claro, oscuro, escala=1.0, eje='X'):
    N = Nodos(nombre); v = N.coord('Object')
    e = {'X': (0.6, 9, 9), 'Y': (9, 0.6, 9), 'Z': (9, 9, 0.6)}[eje]
    azar = N.t.nodes.new('ShaderNodeObjectInfo').outputs['Random']
    mp = N.n('Mapping', Vector=v, Scale=tuple(x * escala for x in e))
    N.une(N.n('CombineXYZ', X=N.mate('MULTIPLY', azar, 40.0)).outputs[0], mp.inputs['Location'])
    a = N.ruido(mp.outputs[0], 3.0, 8, 0.65, 0.6)
    b = N.ruido(mp.outputs[0], 14.0, 6, 0.7)
    c = N.mezcla(N.rampa(a, [(0.3, 0), (0.7, 1)]), oscuro, claro)
    c = N.mezcla(N.rampa(b, [(0.35, 0.8), (0.55, 0)]), c, tuple(x * 0.4 for x in oscuro))
    c = N.mezcla(N.mate('MULTIPLY', azar, 0.45), c, tuple(x * 0.6 for x in oscuro))
    n = N.relieve(b, 0.4, 0.004, N.relieve(a, 0.3, 0.01))
    return N.fin(N.pbr(c, 0.85, normal=n, Specular_IOR_Level=0.25))


def cycles(ancho, alto, muestras, limpia=True):
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.device = 'CPU'
    s.cycles.samples = muestras
    s.cycles.use_adaptive_sampling = True
    s.cycles.adaptive_threshold = 0.02
    s.cycles.use_denoising = limpia
    s.cycles.max_bounces = 5
    s.cycles.diffuse_bounces = 3
    s.cycles.transparent_max_bounces = 6
    s.cycles.sample_clamp_indirect = 4.0
    s.cycles.use_fast_gi = False
    s.render.resolution_x, s.render.resolution_y = ancho, alto
    s.render.resolution_percentage = 100
    s.render.use_persistent_data = True
    s.view_settings.view_transform = 'AgX'
    return s
