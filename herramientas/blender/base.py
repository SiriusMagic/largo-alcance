"""La Base de Operaciones, para la imagen de fondo del juego. Todo es geometría y ruido propios.
   /tmp/bl/bin/python herramientas/blender/base.py <salida.png> <pasada> [ancho] [muestras] [camara]
   pasada: dia | noche | farol | fuego       camara: entrada | mesa
Cada pasada es solo una de las luces; el juego las suma y hace temblar el fuego."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from comun import *

salida, pasada = sys.argv[1], sys.argv[2]
ancho = int(sys.argv[3]) if len(sys.argv) > 3 else 960
muestras = int(sys.argv[4]) if len(sys.argv) > 4 else 32
camara = sys.argv[5] if len(sys.argv) > 5 else 'entrada'
RAZON = 2688 / 1152
rng = np.random.default_rng(7)
random.seed(7)
limpiar()
esc = cycles(ancho, round(ancho / RAZON), muestras)
LEJOS = pasada in ('dia', 'noche')


# --- Cámara: la misma del juego -------------------------------------------------------------
def poner_camara(pos, mira, fov_v):
    c = bpy.data.cameras.new('c'); o = bpy.data.objects.new('c', c)
    esc.collection.objects.link(o); esc.camera = o
    o.location = pos
    o.rotation_euler = (Vector(mira) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    c.sensor_fit = 'VERTICAL'; c.angle = math.radians(fov_v); c.clip_end = 20000; c.clip_start = 0.02
    return c

if camara == 'entrada':
    cam = poner_camara((0, -4.0, 1.30), (0, 0, 1.10), 33.6)
    cam.dof.use_dof = True; cam.dof.focus_distance = 5.2; cam.dof.aperture_fstop = 5.6; cam.lens  # apenas
else:
    cam = poner_camara((-2.74, -2.80, 1.52), (-2.70, -0.40, 0.98), 39.0)
    cam.dof.use_dof = True; cam.dof.focus_distance = 2.45; cam.dof.aperture_fstop = 2.0


# --- El terreno ------------------------------------------------------------------------------
def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def camino(y):
    return 70 + 95 * np.sin(y / 330.0 + 0.7) + 40 * np.sin(y / 131.0) * suave(150, 500, y)

def altura(x, y):
    """Metros. El campamento está en 0; delante la loma cae al valle."""
    baja = -88 * suave(12, 420, y) - 7 * suave(4.8, 18, y)
    h = baja + 2.2 * fbm(x / 60, y / 60, 5, 3) * suave(6, 60, y) + 0.35 * fbm(x / 7, y / 7, 4, 9) * suave(5, 14, y)
    # Laderas a los lados y cordillera al fondo
    izq = np.maximum(0, -(x + 0.16 * y + 80))
    der = np.maximum(0, x - 0.24 * y - 120)
    fino = crestas(x / 420, y / 420, 7, 21)
    grande = crestas(x / 1500 + 3.1, y / 1500, 7, 5)
    h = h + 150 * suave(0, 620, izq) * (0.35 + 1.0 * fino) + 0.07 * izq * suave(30, 300, izq)
    h = h + 215 * suave(0, 760, der) * (0.35 + 1.0 * crestas(x / 460 + 9, y / 460, 7, 40)) + 0.10 * der * suave(30, 300, der)
    fondo = suave(1900, 4300, y)
    h = h + fondo * (70 + 470 * grande) * (0.62 + 0.38 * np.abs(np.tanh((x - 0.09 * y) / 700)))
    # Una loma con rocas a la izquierda, y otra más baja a la derecha
    h = h + 3.6 * suave(-1.2, -8, x + .10 * y) * suave(4.6, 10, y) * (1 - suave(26, 60, y)) * (1 + .35 * fbm(x / 4, y / 4, 4, 88))
    h = h + 2.4 * suave(4.5, 12, x - .10 * y) * suave(5.5, 12, y) * (1 - suave(26, 60, y))
    return h + 9 * fbm(x / 90, y / 90, 5, 71) * suave(80, 500, y)


def piso_cerca(x, y):
    """El suelo del campamento."""
    return 0.030 * fbm(x * 0.9, y * 0.9, 4, 14) + 0.012 * fbm(x * 5, y * 5, 4, 15)


def tierra(nombre='tierra'):
    N = Nodos(nombre); v = N.coord('mundo')
    a = N.ruido(v, 0.9, 7, 0.62)
    b = N.ruido(v, 14, 7, 0.68)
    c = N.mezcla(N.rampa(a, [(0.32, 0), (0.68, 1)]), hexa('#4a3a2a'), hexa('#8a7152'))
    c = N.mezcla(N.rampa(b, [(0.40, 0.55), (0.62, 0)]), c, hexa('#2f251b'))
    voro = N.n('TexVoronoi', Vector=v, Scale=26.0, Randomness=1.0)
    piedra = N.rampa(voro.outputs['Distance'], [(0.10, 1.0), (0.24, 0.0)])
    sola = N.rampa(N.ruido(v, 6.0, 4, 0.6), [(0.52, 0.0), (0.62, 1.0)])
    piedra = N.mate('MULTIPLY', piedra, sola)
    c = N.mezcla(piedra, c, N.mezcla(0.5, hexa('#8d8578'), voro.outputs['Color'], 'OVERLAY'))
    n = N.relieve(N.ruido(v, 60, 6, 0.7), 0.5, 0.012, N.relieve(piedra, 0.8, 0.012, N.relieve(b, 0.7, 0.035)))
    return N.fin(N.pbr(c, 0.93, normal=n, Specular_IOR_Level=0.2))


def con_bruma(N, bsdf):
    """Lo lejano se aclara con la distancia: aire de verdad, sin volumen que ensucie."""
    d = N.t.nodes.new('ShaderNodeCameraData').outputs['View Distance']
    f = N.mate('SUBTRACT', 1.0, N.mate('EXPONENT', N.mate('MULTIPLY', d, -1 / 13500.0)))
    f = N.mate('MULTIPLY', f, 0.94)
    aire = {'dia': (0.40, 0.45, 0.53), 'noche': (0.016, 0.022, 0.036)}.get(pasada, (0, 0, 0))
    e = N.n('Emission', Color=(*aire, 1), Strength=1.0)
    m = N.t.nodes.new('ShaderNodeMixShader')
    N.une(f, m.inputs[0]); N.une(bsdf, m.inputs[1]); N.une(e.outputs[0], m.inputs[2])
    return m.outputs[0]


def monte():
    N = Nodos('monte'); v = N.coord('mundo')
    g = N.t.nodes.new('ShaderNodeNewGeometry')
    z = N.n('SeparateXYZ', Vector=g.outputs['Normal']).outputs[2]
    r1 = N.ruido(v, 0.012, 9, 0.66)
    r2 = N.ruido(v, 0.11, 8, 0.7)
    empina = N.mate('ADD', z, N.mate('MULTIPLY', N.mate('SUBTRACT', r2, 0.5), 0.42))
    roca = N.mezcla(N.rampa(r2, [(0.30, 0), (0.70, 1)]), hexa('#3b3430'), hexa('#8b7f70'))
    capa = N.n('Mapping', Vector=v, Scale=(0.004, 0.004, 0.085))
    roca = N.mezcla(N.rampa(N.ruido(capa.outputs[0], 1.6, 6, 0.65, 0.5), [(0.42, 0.55), (0.58, 0)]), roca, hexa('#4c423a'))
    pasto = N.mezcla(N.rampa(r1, [(0.36, 0), (0.64, 1)]), hexa('#4d4f2c'), hexa('#8b7d50'))
    pasto = N.mezcla(N.rampa(r2, [(0.42, 0.6), (0.60, 0)]), pasto, hexa('#343a20'))
    c = N.mezcla(N.rampa(empina, [(0.66, 0), (0.86, 1)]), roca, pasto)
    cam = N.n('Attribute', _attribute_name='camino').outputs['Fac']
    c = N.mezcla(cam, c, hexa('#b09a78'))
    n = N.relieve(r2, 0.9, 5.0, N.relieve(N.ruido(v, 0.7, 6, 0.7), 0.7, 0.8))
    return N.fin(con_bruma(N, N.pbr(c, 0.95, normal=n, Specular_IOR_Level=0.1)))


if LEJOS:
    ang = np.radians(np.linspace(-47, 47, 1500))
    dist = np.concatenate([np.geomspace(8.0, 320, 380), np.geomspace(323, 9000, 720)])
    D, A = np.meshgrid(dist, ang, indexing='ij')
    X, Y = D * np.sin(A), D * np.cos(A) - 4.0
    Z = altura(X, Y)
    g = rejilla('monte', X, Y, Z)
    at = g.attributes.new('camino', 'FLOAT', 'POINT')
    ancho_c = 3.2 + Y * 0.0045
    cam_f = suave(1.0, 0.45, np.abs(X - camino(Y)) / ancho_c * 0.5) * suave(60, 130, Y) * (1 - suave(1500, 2300, Y))
    cam2 = suave(1.0, 0.45, np.abs(X + 60 - 0.33 * (Y - 420) - 22 * np.sin(Y / 90)) / 2.6 * 0.5) * suave(300, 420, Y) * (1 - suave(900, 1000, Y))
    at.data.foreach_set('value', np.clip(cam_f + cam2, 0, 1).astype(np.float32).ravel())
    objeto('monte', g, monte())

# Suelo del campamento
u = np.linspace(-9, 9, 420); w = np.linspace(-4.2, 9.5, 340)
X, Y = np.meshgrid(u, w)
Z = piso_cerca(X, Y) + np.where(Y > 4.9, (altura(X, Y)) * suave(4.9, 7.5, Y), 0)
suelo = objeto('suelo', rejilla('suelo', X, Y, Z), tierra())

def en_piso(x, y):
    return float(piso_cerca(np.array([x]), np.array([y]))[0])


# --- Piezas ----------------------------------------------------------------------------------
lona = tela('lona', hexa('#4f4c38'), 700, 0.35, 0.55, escala=0.6)
lona_dentro = lona
verde = metal_pintado('verde', hexa('#3f4a30'), 0.55, 0.55, hexa('#59584a'))
hierro = metal_pintado('hierro', hexa('#24241f'), 0.5, 0.7, (0.3, 0.28, 0.25), 0.4)
tabla = madera('tabla', hexa('#86704f'), hexa('#4c3a26'))
tabla_v = madera('tabla_v', hexa('#766147'), hexa('#423223'), eje='Z')
saco_m = tela('saco', hexa('#8f7a58'), 420, 0.35, 0.5, sucio=hexa('#5a4a33'), escala=2.0, coord='Object')
soga = tela('soga', hexa('#8a7856'), 500, 0.3, 0.3)
piedra_m = None

def hacer_piedra():
    N = Nodos('piedra'); v = N.coord('Object')
    az = N.t.nodes.new('ShaderNodeObjectInfo').outputs['Random']
    a = N.ruido(v, 2.2, 8, 0.66); b = N.ruido(v, 11, 7, 0.7)
    c = N.mezcla(N.rampa(a, [(0.3, 0), (0.7, 1)]), hexa('#4f4a44'), hexa('#8f867a'))
    c = N.mezcla(N.rampa(b, [(0.38, 0.6), (0.58, 0)]), c, hexa('#33302c'))
    c = N.mezcla(N.mate('MULTIPLY', az, 0.5), c, hexa('#6d5d49'))
    return N.fin(N.pbr(c, 0.88, normal=N.relieve(b, 0.7, 0.06, N.relieve(N.ruido(v, 45, 5, 0.7), 0.4, 0.015)), Specular_IOR_Level=0.3))

piedra_m = hacer_piedra()
hollin = None

def malla_piedra(k, filo=0.35):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1.0)
    s = Vector((k * 11.3, k * 5.1, k * 3.7))
    planos = [Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized() for _ in range(9)]
    for v in bm.verts:
        d = v.co.normalized(); r = 1.0
        for p in planos:                       # caras cortadas, como roca partida
            c = d.dot(p)
            if c > 0.25: r = min(r, 0.80 / c * (1 + 0.0))
        r = r * (1 + 0.16 * noise.fractal(d * 1.6 + s, 1.0, 2.1, 5) + 0.05 * noise.fractal(d * 7 + s, 1.0, 2.1, 4))
        v.co = d * r
    return de_bm('piedra%d' % k, bm)

PIEDRAS = [malla_piedra(k) for k in range(7)]

def piedra(x, y, r, aplana=0.7, z=None, mat=None):
    z = en_piso(x, y) if z is None else z
    o = objeto('p', PIEDRAS[random.randrange(7)], piedra_m, (x, y, z + r * aplana * 0.28), (random.uniform(-.3, .3), random.uniform(-.3, .3), random.uniform(0, 6.3)), (r, r * random.uniform(.75, 1.1), r * aplana))
    return o

# Piedras sueltas
libres = [(1.15, -0.55, 0.17), (-1.0, 0.62, 0.15), (-0.62, -0.9, 0.09), (0.62, -1.1, 0.08), (2.1, -0.5, 0.12), (-2.0, -0.2, 0.13), (1.9, 0.75, 0.10), (-0.35, 0.95, 0.06)]
for x, y, r in libres: piedra(x, y, r)
for i in range(420):
    x, y = rng.uniform(-5.5, 5.5), rng.uniform(-2.6, 3.6)
    piedra(x, y, float(rng.gamma(1.4, 0.011)) + 0.007, 0.75)
for i in range(110):                           # afloramientos de la ladera
    y = rng.uniform(6.5, 70); x = rng.uniform(-0.75, 0.75) * (y + 6)
    r = float(rng.gamma(1.6, 0.22)) * (0.6 + y / 40)
    if LEJOS: piedra(x, y, min(r, 2.6), 0.8, z=float(altura(np.array([x]), np.array([y]))[0]))
if LEJOS:
    for x, y, r in [(-3.1, 7.5, .75), (-2.2, 8.4, .55), (-4.4, 9, 1.1), (-3.4, 12, 1.3), (-5.8, 14, 1.9), (-4.2, 15.5, 1.0), (-6.6, 18, 1.6), (-8.2, 17, 2.0), (-7.4, 22, 1.7), (-3.9, 10.2, .6), (5.6, 13, .9), (7.2, 16, 1.3), (8.8, 15, 1.0)]:
        piedra(x, y, r, 0.75, z=float(altura(np.array([x]), np.array([y]))[0]))


# Sacos de arena
def malla_saco(k):
    a = np.linspace(-1, 1, 44); t = np.linspace(0, 2 * np.pi, 40, endpoint=False)
    A, T = np.meshgrid(a, t, indexing='ij')
    e = np.clip(1 - np.abs(A) ** 5.0, 0, 1) ** 0.42
    ry = 0.155 * e * (1 + 0.05 * fbm(A * 2 + k, T, 3, k)); rz = 0.088 * e
    c, s = np.cos(T), np.sin(T)
    sg = lambda q, p: np.sign(q) * np.abs(q) ** p
    X = 0.29 * A + 0.006 * fbm(A * 5, T * 2, 3, k + 4)
    Y = ry * sg(c, 0.85); Z = rz * sg(s, 0.80)
    # Se aplasta y se hunde donde lo pisa el de arriba
    ar = fbm(A * 3.2 + k * 3, np.cos(T) * 1.6 + np.sin(T) * 1.3, 5, k + 9) * 0.013 * e
    borde = np.exp(-((np.abs(A) - 0.93) / 0.05) ** 2)
    ar = ar + 0.007 * np.sin(T * 9 + k) * np.exp(-((np.abs(A) - 0.80) / 0.13) ** 2)
    Y = Y + ar * c; Z = Z + ar * s - 0.010 * (1 - A ** 2) * (s > 0) * 1.0
    Y = np.where(np.abs(A) > 0.94, np.sign(c) * np.abs(c) * 0.115, Y); Z = np.where(np.abs(A) > 0.94, s * 0.012, Z)
    return rejilla('saco%d' % k, X, Y, Z, cierra=True)

SACOS = [malla_saco(k) for k in range(6)]

def muro(puntos, filas, base=0.0):
    p = np.array(puntos, float)
    seg = np.linalg.norm(np.diff(p, axis=0), axis=1); ac = np.concatenate([[0], np.cumsum(seg)])
    for f in range(filas):
        s = 0.27 + (0.26 if f % 2 else 0)
        while s < ac[-1] - 0.15:
            x = np.interp(s, ac, p[:, 0]); y = np.interp(s, ac, p[:, 1])
            q = min(s + 0.05, ac[-1]); dx = np.interp(q, ac, p[:, 0]) - x; dy = np.interp(q, ac, p[:, 1]) - y
            for hondo in ((0, 0.24) if f < filas - 1 else (0.08,)):
                n = math.atan2(dy, dx)
                e = random.uniform(.94, 1.07)
                objeto('s', SACOS[random.randrange(6)], saco_m, (x - math.sin(n) * hondo, y + math.cos(n) * hondo, base + en_piso(x, y) + 0.075 + f * 0.142 + random.uniform(-.008, .008)),
                       (random.uniform(-.05, .05), random.uniform(-.05, .05), n + random.uniform(-.09, .09)), (e, random.uniform(.95, 1.08), random.uniform(.92, 1.08)))
            s += 0.535 + random.uniform(-.01, .02)

muro([(-3.9, 3.0), (-2.4, 3.75), (-0.3, 3.95), (1.4, 3.9)], 3)
muro([(1.15, 3.55), (2.2, 2.75), (3.1, 2.2), (4.6, 1.9), (6.0, 1.2)], 4)
muro([(1.0, 3.9), (2.6, 3.4), (4.4, 2.9)], 4)


# Cajas verdes de campaña, con nervios, broches y asa
def caja_verde(lugar, giro, m):
    padre = bpy.data.objects.new('caja', None); esc.collection.objects.link(padre)
    padre.location = (lugar[0], lugar[1], lugar[2] + en_piso(lugar[0], lugar[1])); padre.rotation_euler = (0, 0, giro)
    a, b, c = m
    P = []
    P.append(caja('b', (a, b, c * 0.66), verde, (0, 0, c * 0.33), bisel=0.028, partes=4))
    P.append(caja('t', (a, b, c * 0.31), verde, (0, 0, c * 0.845), bisel=0.030, partes=4))
    P.append(caja('l', (a * 1.02, b * 1.03, 0.022), verde, (0, 0, c * 0.665), bisel=0.007))
    P.append(caja('l2', (a * 1.02, b * 1.03, 0.016), verde, (0, 0, c * 0.70), bisel=0.006))
    n = max(2, int(a / 0.24))
    for i in range(n):
        x = -a / 2 + a * (i + 0.5) / n
        for d in (-1, 1):
            P.append(caja('n', (0.050, 0.014, c * 0.52), verde, (x, d * (b / 2 + 0.003), c * 0.32), bisel=0.006))
        P.append(caja('n', (0.055, b * 0.86, 0.016), verde, (x, 0, c + 0.002), bisel=0.006))
    for x in (-a * 0.31, a * 0.31):                       # broches
        P.append(caja('h', (0.046, 0.014, 0.095), hierro, (x, -b / 2 - 0.014, c * 0.68), bisel=0.004))
        P.append(caja('h', (0.030, 0.012, 0.050), hierro, (x, -b / 2 - 0.022, c * 0.665), bisel=0.004))
        P.append(tubo('h', [(x - .022, -b / 2 - .024, c * .72), (x, -b / 2 - .030, c * .735), (x + .022, -b / 2 - .024, c * .72)], 0.0035, hierro, 8))
    P.append(tubo('asa', [(-.075, -b / 2 - .008, c * .42), (-.07, -b / 2 - .034, c * .40), (0, -b / 2 - .040, c * .39), (.07, -b / 2 - .034, c * .40), (.075, -b / 2 - .008, c * .42)], 0.0085, hierro, 10))
    for d in (-1, 1):                                     # asas de los costados
        P.append(caja('as', (0.012, 0.16, 0.10), hierro, (d * (a / 2 + 0.004), 0, c * 0.42), bisel=0.004))
        P.append(tubo('asa', [(d * (a / 2 + .010), -.055, c * .45), (d * (a / 2 + .040), -.05, c * .40), (d * (a / 2 + .040), .05, c * .40), (d * (a / 2 + .010), .055, c * .45)], 0.0075, hierro, 8))
        for e in (-1, 1):                                 # esquineras
            for z in (0.035, c * 0.965):
                P.append(caja('q', (0.055, 0.055, 0.055), hierro, (d * (a / 2 - .020), e * (b / 2 - .020), z), bisel=0.012, partes=3))
    for o in P: o.parent = padre


def caja_madera(lugar, giro, m, tablas=4):
    padre = bpy.data.objects.new('cajon', None); esc.collection.objects.link(padre)
    padre.location = (lugar[0], lugar[1], lugar[2] + en_piso(lugar[0], lugar[1])); padre.rotation_euler = (0, 0, giro)
    a, b, c = m; P = []
    P.append(caja('d', (a * .97, b * .95, c * .97), tabla, (0, 0, c / 2), bisel=0.002))
    h = c / tablas
    for i in range(tablas):
        for d in (-1, 1):
            P.append(caja('t', (a, 0.020, h - 0.006), tabla, (0, d * b / 2, h * (i + .5)), (random.uniform(-.01, .01), 0, 0), bisel=0.003))
            t = caja('t', (b, 0.020, h - 0.006), tabla, (d * a / 2, 0, h * (i + .5)), (0, 0, math.pi / 2), bisel=0.003); P.append(t)
    k = max(3, int(b / 0.10))
    for i in range(k):
        P.append(caja('t', (a + .02, b / k - 0.005, 0.020), tabla, (0, -b / 2 + b * (i + .5) / k, c + .008), bisel=0.003))
    for x in (-a * .40, a * .40):
        P.append(caja('r', (0.070, 0.022, c), tabla_v, (x, -b / 2 - .018, c / 2), bisel=0.003))
        P.append(caja('r', (0.070, b + .03, 0.022), tabla, (x, 0, c + .028), bisel=0.003))
        for z in (0.12, 0.5, 0.88):
            P.append(objeto('clavo', CLAVO, hierro, (x + .012, -b / 2 - .030, c * z), (math.pi / 2, 0, 0)))
    P.append(tubo('asa', [(-.09, -b / 2 - .012, c * .55), (-.07, -b / 2 - .035, c * .50), (.07, -b / 2 - .035, c * .50), (.09, -b / 2 - .012, c * .55)], 0.009, soga, 8))
    # Letras pintadas: solo manchas de plantilla, sin texto de nadie
    for f in range(2):
        x = -a * .22
        while x < a * .22:
            w = random.uniform(.010, .022)
            P.append(caja('l', (w, 0.001, .026), hierro, (x, -b / 2 - .0108, c * (.78 - f * .13)), bisel=0))
            x += w + (0.028 if random.random() < .22 else .007)
    for o in P: o.parent = padre

bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=0.007); CLAVO = de_bm('clavo', bm)

caja_madera((-1.42, 2.42, 0), 0.06, (0.84, 0.50, 0.34))
caja_madera((-1.38, 2.46, 0.36), -0.03, (0.80, 0.48, 0.30))
caja_verde((-0.56, 2.95, 0), -0.06, (0.98, 0.52, 0.50))
caja_verde((-2.18, 1.55, 0), 0.32, (0.62, 0.42, 0.46))
caja_verde((-2.55, 0.62, 0), 0.10, (1.15, 0.55, 0.44))
caja_verde((-2.32, -0.62, 0), 0.22, (0.95, 0.55, 0.34))
caja_verde((-2.95, -0.75, 0.0), 0.05, (0.7, 0.55, 0.62))
caja_madera((2.72, 2.05, 0), -0.12, (1.02, 0.52, 0.44))
caja_verde((2.78, 2.05, 0.47), -0.10, (0.74, 0.44, 0.34))
caja_verde((3.35, 0.85, 0), -0.35, (0.85, 0.55, 0.50))
caja_verde((3.05, -0.25, 0), -0.22, (0.80, 0.52, 0.36))


# Mesa plegable a la izquierda, con mochila, radio, y el banco del armero
def mesa(lugar, giro, m, alto, mat):
    padre = bpy.data.objects.new('mesa', None); esc.collection.objects.link(padre)
    padre.location = (lugar[0], lugar[1], lugar[2]); padre.rotation_euler = (0, 0, giro)
    a, b = m; P = [caja('tapa', (a, b, 0.045), mat, (0, 0, alto - .022), bisel=0.012, partes=3)]
    for x in (-a * .42, a * .42):
        for y in (-b * .40, b * .40):
            P.append(tubo('pata', [(x, y, alto - .04), (x * 1.06, y * 1.1, 0)], 0.016, hierro, 10))
        P.append(tubo('tr', [(x * 1.03, -b * .42, .30), (x * 1.03, b * .42, .30)], 0.011, hierro, 8))
        P.append(tubo('tr', [(x, 0, alto - .05), (x * .55, 0, alto - .06), (x * 1.0, 0, alto * .62)], 0.010, hierro, 8))
    for o in P: o.parent = padre
    return padre

plastico = metal_pintado('plastico', hexa('#a39d8d'), 0.7, 0.2, hexa('#6a6558'))
if camara == 'entrada':
    mesa((-2.45, 1.95, 0), 0.03, (1.9, 0.72), 0.74, plastico)


def mochila(lugar, giro, e=1.0):
    camo = tela('mochi', hexa('#5d5a3e'), 800, 0.45, 0.6, sucio=hexa('#3c3a28'), escala=2.0)
    correa = tela('correa', hexa('#38372a'), 900, 0.2, 0.2, escala=3)
    def bulto(m, p, k):
        a = np.linspace(-np.pi / 2, np.pi / 2, 40); t = np.linspace(0, 2 * np.pi, 56, endpoint=False)
        A, T = np.meshgrid(a, t, indexing='ij'); sg = lambda q, n: np.sign(q) * np.abs(q) ** n
        r = 1 + 0.05 * fbm(A * 3 + k, T * 1.5, 5, k) + .02 * fbm(A * 9 + k, T * 5, 4, k)
        X = m[0] / 2 * sg(np.cos(A), .35) * sg(np.cos(T), .42) * r; Y = m[1] / 2 * sg(np.cos(A), .35) * sg(np.sin(T), .42) * r; Z = m[2] / 2 * sg(np.sin(A), .45) * r
        o = objeto('bulto', rejilla('bulto', X, Y, Z, cierra=True), camo, p); o.parent = padre; return o
    padre = bpy.data.objects.new('mochila', None); esc.collection.objects.link(padre)
    padre.location = lugar; padre.rotation_euler = giro; padre.scale = (e, e, e)
    bulto((.36, .22, .52), (0, 0, .27), 1); bulto((.30, .12, .24), (0, -.14, .17), 2); bulto((.27, .08, .16), (0, -.13, .39), 3)
    bulto((.10, .17, .28), (-.21, 0, .18), 4); bulto((.10, .17, .28), (.21, 0, .18), 5); bulto((.34, .20, .13), (0, -.01, .55), 6)
    for x in (-.09, .09):
        q = tubo('c', [(x, -.02, .64), (x, -.13, .57), (x, -.185, .44), (x, -.215, .28), (x, -.205, .06), (x, -.09, .0)], .010, correa, 6); q.scale = (1.0, 1, 1); q.parent = padre
    for z in (.12, .165, .21, .255):
        q = caja('m', (.27, .010, .018), correa, (0, -.207, z), bisel=.003); q.parent = padre

if camara == 'entrada':
    mochila((-2.95, 1.92, 0.745), (0, 0, 0.35))
    # Radio de campaña y libreta
    caja('radio', (.30, .20, .13), verde, (-1.78, 1.88, .81), (0, 0, .15), .012)
    caja('panel', (.27, .012, .10), hierro, (-1.765, 1.782, .81), (0, 0, .15), .004)
    tubo('antena', [(-1.90, 1.95, .86), (-1.93, 1.96, 1.25), (-1.98, 1.97, 1.62)], [.006, .004, .002], hierro, 8)
    # Trípode con catalejo detrás de la mesa
    for a in (0.3, 2.4, 4.5):
        tubo('tri', [(-2.05, 2.75, 1.18), (-2.05 + .42 * math.cos(a), 2.75 + .42 * math.sin(a), .02)], [.012, .010], hierro, 8)
    tubo('cat', [(-2.22, 2.70, 1.30), (-2.02, 2.76, 1.29), (-1.84, 2.81, 1.28)], [.030, .036, .046], hierro, 18)


# Leña cortada
corteza = madera('corteza', hexa('#57432f'), hexa('#2c2017'), 2.2)
N = Nodos('corte'); v = N.coord('Object')
an = N.n('TexWave', Vector=v, Scale=26.0, Distortion=2.2, Detail=3.0, _wave_type='RINGS', _rings_direction='X').outputs[1]
corte = N.fin(N.pbr(N.mezcla(N.rampa(an, [(0.2, 0), (0.8, 1)]), hexa('#7b5a37'), hexa('#c39a67')), 0.85))

def leno(x, y, z, giro, l, r):
    a = np.linspace(-1, 1, 30); t = np.linspace(0, 2 * np.pi, 40, endpoint=False)
    A, T = np.meshgrid(a, t, indexing='ij'); k = random.randrange(99)
    R = r * (1 + .10 * fbm(A * 1.5 + k, np.cos(T) * 1.5 + np.sin(T), 4, k) + .05 * np.abs(np.sin(T * 11 + 2 * fbm(A * 3, T, 3, k))))
    o = objeto('leno', rejilla('leno', A * l / 2, R * np.cos(T), R * np.sin(T), cierra=True), corteza, (x, y, z), (0, 0, giro))
    for d in (-1, 1):
        bm = bmesh.new(); bmesh.ops.create_circle(bm, cap_ends=True, segments=28, radius=r * .99)
        c = objeto('corte', de_bm('corte', bm, False), corte, (d * l / 2 * .999, 0, 0), (0, math.pi / 2, 0)); c.parent = o

for x, z, q in [(-1.12, .085, .10), (-.93, .080, .05), (-.75, .075, .12), (-1.03, .235, .08), (-.85, .225, .04)]:
    leno(x + .0, 1.78 + random.uniform(-.03, .03), en_piso(x, 1.8) + z, math.pi / 2 - .55 + q, .46, .083)


# Fogata: piedras, troncos quemados y brasas
FX, FY = 0.80, 1.55
for k in range(13):
    a = 2 * math.pi * k / 13 + random.uniform(-.07, .07); r = random.uniform(.085, .125)
    piedra(FX + math.cos(a) * .43, FY + math.sin(a) * .40, r, 0.85)
N = Nodos('carbon'); v = N.coord('Object')
b = N.ruido(v, 24, 6, 0.7); vo = N.n('TexVoronoi', Vector=v, Scale=34.0, _feature='DISTANCE_TO_EDGE').outputs[0]
c = N.mezcla(N.rampa(b, [(0.4, 0), (0.7, 1)]), hexa('#14110f'), hexa('#4b4641'))
arde = N.mate('MULTIPLY', N.rampa(vo, [(0.0, 1.0), (0.10, 0.0)]), N.rampa(N.ruido(v, 7, 3, .5), [(0.45, 0), (0.6, 1)]))
s = N.pbr(c, 0.95, normal=N.relieve(vo, 0.7, 0.02), Emission_Color=(1.0, 0.20, 0.03), Emission_Strength=N.mate('MULTIPLY', arde, 9.0 if pasada == 'fuego' else 0.0))
carbon = N.fin(s)
for k in range(7):
    a = 2 * math.pi * k / 7 + .35; l = random.uniform(.9, 1.12)
    tubo('t', [(FX + math.cos(a) * .37 * l, FY + math.sin(a) * .35 * l, .05), (FX + math.cos(a) * .18, FY + math.sin(a) * .17, .18), (FX + math.cos(a) * .015, FY + math.sin(a) * .015, .33 + .03 * math.sin(k * 3))],
         [.044, .040, .030], carbon if k % 2 else corteza, 14)
bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=20, radius=1.0)
for v in bm.verts: v.co *= 1 + .14 * noise.fractal(v.co * 5, 1, 2, 4)
objeto('ceniza', de_bm('ceniza', bm), carbon, (FX, FY, 0.0), (0, 0, 0), (.36, .34, .065))


# Banco de madera a la derecha
def banco(x, y, g, l=1.05, h=.42):
    padre = bpy.data.objects.new('banco', None); esc.collection.objects.link(padre)
    padre.location = (x, y, en_piso(x, y)); padre.rotation_euler = (0, 0, g)
    P = [caja('t', (l, .155, .045), tabla, (0, -.085, h), bisel=.006), caja('t', (l, .155, .045), tabla, (0, .085, h), bisel=.006)]
    for d in (-1, 1):
        for e in (-1, 1): P.append(caja('p', (.075, .055, h), tabla_v, (d * l * .38, e * .13, h / 2 - .01), (e * .16, 0, 0), bisel=.005))
        P.append(caja('p', (.050, .30, .075), tabla, (d * l * .38, 0, h - .07), bisel=.004))
    for o in P: o.parent = padre
banco(1.86, 1.95, -.16)


# La carpa: techo que cuelga, faldón, pared, palos, tensores y el farol
def techo():
    u = np.linspace(0, 1, 200); w = np.linspace(0, 1, 90)
    U, W = np.meshgrid(u, w)
    X = -4.6 + 8.6 * U; Y = -4.6 + 6.15 * W
    frente = 2.34 + .10 * np.abs(np.sin(U * np.pi * 2.0 + .5)) - .16 * np.sin(np.clip((U - .43) / .40, 0, 1) * np.pi) ** 1.0 * 0 - .03 * U
    Z = 2.95 + (frente - 2.95) * W ** 1.2 + .05 * fbm(U * 7, W * 3, 4, 3) + .018 * np.sin(U * 55 + 6 * fbm(U * 3, W * 2, 3, 5)) * W
    Z = Z - .12 * np.sin(np.pi * ((U * 8.6 - .0) % 2.87) / 2.87) * (0.3 + .7 * W)
    return X, Y, Z
X, Y, Z = techo()
objeto('techo', rejilla('techo', X, Y, Z), lona)
# Faldón delantero, enrollado con cintas
u = np.linspace(0, 1, 320); w = np.linspace(0, 1, 16)
U, W = np.meshgrid(u, w)
bx = np.interp(U, np.linspace(0, 1, X.shape[1]), X[-1]); bz = np.interp(U, np.linspace(0, 1, X.shape[1]), Z[-1])
FZ = bz + .02 - (.17 + .035 * np.sin(U * 21) + .03 * fbm(U * 14, U * 0, 3, 8)) * W
FY2 = 1.55 + .035 * np.sin(W * np.pi) + .02 * np.sin(U * 60 + 4 * fbm(U * 8, U * 0, 3, 4)) * W
objeto('faldon', rejilla('faldon', bx, FY2, FZ), lona)
for k in range(9):
    x = -4.2 + k * .98 + random.uniform(-.1, .1); z = float(np.interp(x, X[-1], Z[-1]))
    caja('cinta', (.032, .012, random.uniform(.16, .34)), lona, (x, 1.52, z - .20), (.05, random.uniform(-.06, .06), 0), .003)
# Pared izquierda y trasera
w = np.linspace(0, 1, 120); h = np.linspace(0, 1, 60)
W, H = np.meshgrid(w, h)
objeto('pared', rejilla('pared', -3.55 + .10 * np.sin(W * 34 + 3 * fbm(W * 4, H * 2, 3, 2)) * (.3 + .7 * H) + .05 * fbm(W * 9, H * 4, 4, 6) - .10 * W, -4.4 + 5.9 * W, 2.75 * (1 - H) - .10 * W * (1 - H)), lona)
palo_m = metal_pintado('palo', hexa('#5c5648'), .6, .5, (.25, .23, .2), .2)
def palo(x, y, alto, r=.030):
    tubo('palo', [(x, y, -.05), (x + .004, y, alto * .5), (x, y, alto)], r, palo_m, 18)
    for z in (alto * .47, alto - .10): tubo('aro', [(x, y, z), (x, y, z + .05)], r * 1.28, hierro, 18)
palo(-1.12, 1.50, 2.42); palo(2.33, 1.50, 2.36); palo(-3.45, 1.45, 2.5); palo(-3.4, -.6, 2.7, .026)
tubo('viga', [(-3.6, 1.50, 2.42), (-1.12, 1.50, 2.43), (.6, 1.50, 2.44), (2.33, 1.50, 2.38), (4.1, 1.5, 2.34)], .024, palo_m, 14)
tubo('viga', [(-1.12, 1.50, 2.42), (-1.0, -1.2, 2.72), (-.9, -4.4, 2.95)], .022, palo_m, 12)
tubo('viga', [(2.33, 1.50, 2.36), (2.25, -1.2, 2.68), (2.2, -4.4, 2.92)], .022, palo_m, 12)
tubo('viga', [(-3.45, 1.45, 2.5), (-3.4, -.6, 2.7), (-3.4, -4.4, 2.9)], .022, palo_m, 12)
def cuerda(a, b, cae=.05):
    a, b = Vector(a), Vector(b)
    tubo('cuerda', [tuple(a.lerp(b, t) + Vector((0, 0, -cae * math.sin(t * math.pi)))) for t in np.linspace(0, 1, 12)], .0055, soga, 7)
cuerda((-1.12, 1.52, 2.36), (-1.62, 3.3, .55), .02); cuerda((2.33, 1.52, 2.32), (2.95, 3.2, .75), .02)
cuerda((2.33, 1.52, 2.0), (2.52, 1.7, .02), .03); cuerda((-3.5, 1.5, 2.4), (-3.2, 3.6, .4), .03)

FAROL = Vector((-.965, 1.43, 1.83))
def farol(p):
    tubo('cable', [(p.x - .14, 1.50, 2.40), (p.x - .03, p.y + .02, 2.16), (p.x, p.y, 2.06)], .003, hierro, 6)
    tubo('asa', [(p.x - .062, p.y, p.z + .08), (p.x - .058, p.y, p.z + .17), (p.x, p.y, p.z + .235), (p.x + .058, p.y, p.z + .17), (p.x + .062, p.y, p.z + .08)], .0032, hierro, 6)
    def torno(perfil, mat, n=36):
        t = np.linspace(0, 2 * np.pi, n, endpoint=False); q = np.array(perfil)
        R, T = np.meshgrid(q[:, 0], t, indexing='ij'); H, _ = np.meshgrid(q[:, 1], t, indexing='ij')
        return objeto('torno', rejilla('torno', p.x + R * np.cos(T), p.y + R * np.sin(T), p.z + H, cierra=True), mat)
    torno([(0, -.13), (.058, -.13), (.066, -.12), (.066, -.065), (.058, -.052), (.040, -.045), (.040, -.030), (.052, -.022), (.052, -.014), (0, -.014)], hierro)
    torno([(.050, .108), (.066, .112), (.066, .122), (.050, .140), (.034, .150), (.034, .168), (.040, .172), (.024, .188), (0, .190)], hierro)
    for k in range(4):
        a = k * math.pi / 2 + .4; tubo('v', [(p.x + math.cos(a) * .053, p.y + math.sin(a) * .053, p.z - .02), (p.x + math.cos(a) * .058, p.y + math.sin(a) * .058, p.z + .045), (p.x + math.cos(a) * .053, p.y + math.sin(a) * .053, p.z + .112)], .0028, hierro, 6)
    N = Nodos('vidrio'); 
    vid = N.fin(N.pbr((1, .97, .9), .05, Transmission_Weight=1.0, IOR=1.05, Alpha=.35))
    v = torno([(.040, -.014), (.047, .03), (.047, .06), (.042, .108)], vid); v.visible_shadow = False
    N = Nodos('mecha'); m = N.fin(N.n('Emission', Color=(1, .62, .28, 1), Strength={'farol': 60.0, 'dia': 14.0}.get(pasada, 0.0)).outputs[0])
    torno([(0, -.012), (.012, .0), (.016, .025), (.009, .055), (0, .080)], m, 16)
farol(FAROL)


# --- Plantas ---------------------------------------------------------------------------------
def pino(k, detalle=1.0):
    """Un abeto: tronco y pisos de ramas que caen, con agujas de verdad."""
    r = np.random.default_rng(100 + k); vs, cs, ms = [], [], []
    def tri(a, b, c, m): i = len(vs); vs.extend([a, b, c]); cs.append((i, i + 1, i + 2)); ms.append(m)
    alto = 1.0; pisos = int(26 * detalle) + 6
    for i in range(8):
        a0, a1 = i * math.pi / 4, (i + 1) * math.pi / 4
        p = lambda a, rr, z: np.array([math.cos(a) * rr, math.sin(a) * rr, z])
        tri(p(a0, .016, 0), p(a1, .016, 0), p(a0, .003, .97), 1); tri(p(a1, .016, 0), p(a1, .003, .97), p(a0, .003, .97), 1)
    for q in range(pisos):
        t = q / pisos; z = .10 + .88 * t; largo = (.235 * (1 - t) ** .82 + .012) * r.uniform(.72, 1.15)
        for b in range(int(r.integers(5, 9))):
            a = r.uniform(0, 2 * np.pi); l = largo * r.uniform(.7, 1.12)
            d = np.array([math.cos(a), math.sin(a), 0]); lat = np.array([-d[1], d[0], 0])
            n = int(13 * detalle * (l / .2) ** .6) + 5
            for j in range(n):
                s = (j + r.uniform(0, .9)) / n
                c = d * l * s + np.array([0, 0, z - l * (.30 * s + .22 * s * s)])
                w = (.052 * (1 - s) + .014) * r.uniform(.7, 1.3)
                for lado in (-1, 1):
                    p1 = c + d * w * .75 + lat * lado * w + np.array([0, 0, -.014 - w * r.uniform(.15, .55)])
                    e = .0052 / detalle
                    tri(c + lat * 0 + np.array([0, 0, e]), p1, c + d * e * 1.7 - np.array([0, 0, e]), 0)
                    if detalle >= 1:
                        p2 = c + d * w * .35 + lat * lado * w * .8 + np.array([0, 0, -.02 - w * .5]); tri(c, p2, c + d * e * 1.4, 0)
    m = malla('pino%d' % k, vs, cs, False); m.polygons.foreach_set('material_index', ms)
    N = Nodos('aguja'); az = N.t.nodes.new('ShaderNodeObjectInfo').outputs['Random']
    c = N.mezcla(az, hexa('#26331c'), hexa('#4b5630')); c = N.mezcla(N.rampa(N.ruido(N.coord('Object'), 9, 3), [(.4, 0), (.6, .6)]), c, hexa('#1a2414'))
    aguja = N.fin(con_bruma(N, N.pbr(c, .8, Specular_IOR_Level=.15)))
    N = Nodos('tronco'); tr = N.fin(con_bruma(N, N.pbr(hexa('#3e3124'), .9)))
    m.materials.append(aguja); m.materials.append(tr)
    return m


def mata_pasto(k, n=60, alto=.22):
    r = np.random.default_rng(300 + k); vs, cs = [], []
    for i in range(n):
        a = r.uniform(0, 6.28); rr = r.gamma(1.3, .030); x, y = rr * math.cos(a), rr * math.sin(a)
        h = alto * r.uniform(.45, 1.15); q = a + r.uniform(-.8, .8); cae = h * r.uniform(.15, .8); w = r.uniform(.0011, .0024)
        d = np.array([math.cos(q), math.sin(q), 0]); l = np.array([-d[1], d[0], 0]) * w
        pr = None
        for s in np.linspace(0, 1, 6):
            c = np.array([x, y, 0]) + d * cae * s * s + np.array([0, 0, h * (s - .28 * s * s * (cae / h))]); e = l * (1 - s * .92)
            i0 = len(vs); vs.extend([c - e, c + e])
            if pr is not None: cs.append((pr, pr + 1, i0 + 1, i0))
            pr = i0
    return malla('pasto%d' % k, vs, cs)

N = Nodos('hierba'); az = N.t.nodes.new('ShaderNodeObjectInfo').outputs['Random']
zz = N.n('SeparateXYZ', Vector=N.coord('Object')).outputs[2]
c = N.mezcla(az, hexa('#8b7a48'), hexa('#5e6034')); c = N.mezcla(N.rampa(zz, [(0.0, .75), (.10, 0)]), c, hexa('#3a3420'))
tl = N.t.nodes.new('ShaderNodeBsdfTranslucent'); N.une(c, tl.inputs[0]); mx = N.t.nodes.new('ShaderNodeMixShader'); mx.inputs[0].default_value = .35
N.une(N.pbr(c, .85, Specular_IOR_Level=.15), mx.inputs[1]); N.une(tl.outputs[0], mx.inputs[2]); hierba_m = N.fin(mx.outputs[0])
PASTOS = [mata_pasto(k, 70, .16 + .035 * k) for k in range(5)]
def pasto(x, y, z, e):
    objeto('g', PASTOS[random.randrange(5)], hierba_m, (x, y, z), (0, 0, random.uniform(0, 6.3)), (e, e, e * random.uniform(.8, 1.25)))
# En el campamento: al pie de los sacos, de las cajas y en primer plano
for i in range(260):
    x = rng.uniform(-3.6, 5.5); y = rng.uniform(3.0, 3.6) if x < 1.2 else 3.4 - (x - 1.2) * .55 + rng.uniform(-.45, .1)
    pasto(x, y - .05, en_piso(x, y), rng.uniform(.6, 1.25))
for cx, cy, n in [(-1.55, -.65, 46), (-1.75, -1.2, 40), (-1.15, -1.25, 16), (.95, -1.15, 14), (1.75, .35, 22), (-1.7, 1.1, 22), (.25, 2.6, 26), (1.4, 2.6, 26), (2.5, .5, 30), (-.35, 2.4, 18), (2.2, -1.0, 26)]:
    for i in range(n):
        x, y = cx + rng.normal(0, .22), cy + rng.normal(0, .15); pasto(x, y, en_piso(x, y), rng.uniform(.55, 1.1))
if LEJOS:
    n = 26000                                 # la ladera detrás de los sacos
    d = 9.0 * (115 / 9.0) ** rng.random(n); a = np.radians(rng.uniform(-40, 40, n))
    xs, ys = d * np.sin(a), d * np.cos(a) - 4; ok = fbm(xs / 5, ys / 5, 3, 55) > -.28; xs, ys, d = xs[ok], ys[ok], d[ok]; zs = altura(xs, ys)
    for x, y, z, q in zip(xs, ys, zs, d): pasto(float(x), float(y), float(z) - .01, float(1.1 + q * .022) * random.uniform(.7, 1.3))
    PINOS = [pino(k, 1.0) for k in range(3)]; PINOL = [pino(10 + k, .55) for k in range(3)]
    cerca = [(-7.4, 23, 6.2), (-10.6, 30, 8.0), (-9.2, 44, 9.0), (-15, 38, 9.5), (-20, 52, 12), (-13, 60, 10), (-17, 78, 11), (-24, 84, 12), (12.6, 24, 8.2), (16.5, 31, 10), (14.5, 44, 8.5), (22, 44, 12), (19, 62, 10), (27, 66, 12), (24, 86, 11), (10.2, 27, 3.0)]
    for x, y, h in cerca:
        objeto('pino', PINOS[random.randrange(3)], None, (x, y, float(altura(np.array([x]), np.array([y]))[0]) - .1), (0, 0, random.uniform(0, 6)), (h * 1.05, h * 1.05, h))
    n = 15000; d = 150 * (4200 / 150) ** (rng.random(n) ** .75); a = np.radians(rng.uniform(-44, 44, n)); xs, ys = d * np.sin(a), d * np.cos(a) - 4
    zs = altura(xs, ys); e = 4.0; pen = np.hypot(altura(xs + e, ys) - zs, altura(xs, ys + e) - zs) / e
    bosque = fbm(xs / 260, ys / 260, 4, 91) + .45 * fbm(xs / 60, ys / 60, 3, 92)
    ok = (pen < .85) & (bosque > .16 - .24 * suave(.10, .45, pen)) & (np.abs(xs - camino(ys)) > 14 + ys * .006) & (zs < 330)
    for x, y, z in zip(xs[ok], ys[ok], zs[ok]):
        h = random.uniform(5, 11); objeto('pino', PINOL[random.randrange(3)], None, (float(x), float(y), float(z) - .3), (0, 0, random.uniform(0, 6)), (h * 1.15, h * 1.15, h))
    print('pinos', int(ok.sum()))


# --- Luz -------------------------------------------------------------------------------------
w = bpy.data.worlds.new('cielo'); esc.world = w; w.use_nodes = True
t = w.node_tree; t.nodes.clear()
class NM(Nodos):
    def __init__(self, t): self.t = t; self.sale = t.nodes.new('ShaderNodeOutputWorld')
N = NM(t)
if LEJOS:
    d = N.t.nodes.new('ShaderNodeTexCoord').outputs['Generated']
    s = N.n('SeparateXYZ', Vector=d); z = N.mate('MAXIMUM', s.outputs[2], 0.0)
    q = N.mate('ADD', z, 0.10)
    p = N.n('CombineXYZ', X=N.mate('DIVIDE', s.outputs[0], q), Y=N.mate('DIVIDE', s.outputs[1], q), Z=0.0).outputs[0]
    p2 = N.n('Mapping', Vector=p, Location=(3.0, 1.7, 0), Scale=(1.0, .75, 1)).outputs[0]
    a = N.ruido(p2, .95, 9, .56, .35)
    corrida = N.n('Mapping', Vector=p2, Location=(.05, -.10, 0)).outputs[0]
    b = N.ruido(corrida, .95, 9, .56, .35)
    cubre = N.rampa(a, [(.34, 0), (.56, 1)])
    volumen = N.rampa(N.mate('ADD', .5, N.mate('MULTIPLY', N.mate('SUBTRACT', b, a), 3.2)), [(.30, 0), (.70, 1)])
    if pasada == 'dia':
        claro, medio, oscuro = (.62, .65, .70), (.33, .36, .41), (.13, .15, .185)
        horizonte, cielo = (.92, .80, .68), (.50, .60, .74)
    else:
        claro, medio, oscuro = (.030, .038, .058), (.016, .021, .034), (.005, .007, .012)
        horizonte, cielo = (.030, .040, .062), (.006, .010, .022)
    nube = N.mezcla(volumen, oscuro, medio); nube = N.mezcla(N.rampa(a, [(.60, .75), (.42, 0)]) if False else N.rampa(a, [(.36, .85), (.56, 0)]), nube, claro)
    az = N.mezcla(N.rampa(z, [(0, 1), (.30, 0)]), cielo, horizonte)
    c = N.mezcla(cubre, az, nube)
    # Resplandor cálido a la derecha, sobre el horizonte
    lado = N.mate('ADD', N.mate('MULTIPLY', s.outputs[0], .55), N.mate('MULTIPLY', s.outputs[1], .85))
    calor = N.mate('MULTIPLY', N.rampa(z, [(0, 1), (.20, 0)]), N.rampa(lado, [(.55, 0), (.95, 1)]))
    c = N.mezcla(N.mate('MULTIPLY', calor, .75), c, (1.0, .74, .50) if pasada == 'dia' else (.035, .045, .070))
    f = N.n('Background', Color=c, Strength=1.0 if pasada == 'dia' else 1.0)
    N.une(f.outputs[0], N.sale.inputs[0])
    luz = bpy.data.lights.new('sol', 'SUN'); o = bpy.data.objects.new('sol', luz); esc.collection.objects.link(o)
    if pasada == 'dia':
        luz.energy = 1.5; luz.angle = math.radians(9); luz.color = (1.0, .87, .72); o.rotation_euler = (math.radians(58), 0, math.radians(128))
        # Relleno suave de la derecha, donde está abierto: despega las cosas del fondo
        a = bpy.data.lights.new('relleno', 'AREA'); a.energy = 75; a.size = 3.0; a.color = (1, .93, .84); q = bpy.data.objects.new('r', a); esc.collection.objects.link(q)
        q.location = (3.4, -3.6, 2.3); q.rotation_euler = (Vector((-.4, 1.5, .4)) - q.location).to_track_quat('-Z', 'Y').to_euler()
    else:
        luz.energy = .16; luz.angle = math.radians(2); luz.color = (.62, .76, 1.0); o.rotation_euler = (math.radians(48), 0, math.radians(-150))
else:
    N.une(N.n('Background', Color=(0, 0, 0, 1), Strength=0.0).outputs[0], N.sale.inputs[0])
if pasada in ('farol', 'dia'):
    l = bpy.data.lights.new('f', 'POINT'); l.energy = 120 if pasada == 'farol' else 5; l.shadow_soft_size = .03; l.color = (1, .66, .34); o = bpy.data.objects.new('f', l); esc.collection.objects.link(o); o.location = FAROL + Vector((0, 0, .03))
if pasada in ('fuego', 'dia'):
    for z, e in ((.30, 1.0), (.58, .6)):
        l = bpy.data.lights.new('f', 'POINT'); l.energy = (125 if pasada == 'fuego' else 9) * e; l.shadow_soft_size = .16; l.color = (1, .42, .13); o = bpy.data.objects.new('f', l); esc.collection.objects.link(o); o.location = (FX, FY - .05, z)
esc.view_settings.view_transform = 'Standard' if pasada != 'dia' else 'AgX'
if pasada == 'dia': esc.view_settings.look = 'AgX - Medium High Contrast'; esc.view_settings.exposure = 1.15
elif pasada == 'noche': esc.view_settings.exposure = 1.0
esc.render.image_settings.file_format = 'PNG'
esc.render.filepath = os.path.abspath(salida)
if camara == 'mesa':
    import mesa_armero; mesa_armero.poner(globals())
bpy.ops.render.render(write_still=True)
