"""Foto rápida de las piezas. python revisar.py <soldado.npz> <prefijo> [vista ...] [sin=pieza,pieza]"""
import sys, os, pickle
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *

MATS = {'camisa': ('#7d7458', .95), 'pantalon': ('#6f6a4c', .95), 'chaleco': ('#5b5940', .95), 'bolsa': ('#66623f', .95), 'correa': ('#3f3d2c', .95), 'metal': ('#2a2b2c', .45), 'polimero': ('#26282a', .6), 'goma': ('#1a1b1c', .9), 'piel': ('#a5795c', .5), 'piel_mano': ('#a5795c', .5),
        'ojo': ('#d8d4cc', .2), 'guante': ('#7a6b4e', .9), 'bota': ('#6e5a40', .85), 'bota2': ('#8a7452', .95), 'suela': ('#2a2622', .9), 'cordon': ('#4d3f2d', .9), 'boton': ('#2e2c22', .6), 'rodillera': ('#5d5a42', .7), 'hoja': ('#3a3c3e', .4), 'mango': ('#4a4636', .8), 'sombrero': ('#6d6847', .95), 'tira': ('#7f7a4c', .95), 'tira2': ('#5b5f36', .95), 'auricular': ('#4b4a38', .7), 'vidrio': ('#11150f', .08), 'bufanda': ('#7d7450', .95), 'parche': ('#8a4a40', .9), 'pol': ('#5a5a44', .6), 'pelo': ('#2c211a', .9), 'casco': ('#6d6847', .9), 'lente': ('#203040', .05)}

def armar(partes, sin=()):
    M = {}
    for (pieza, mat), ms in partes.items():
        if pieza in sin: continue
        if mat not in M:
            h, r = MATS.get(mat, ('#ff00ff', .5)); N = Nodos(mat); M[mat] = N.fin(N.pbr(hexa(h), r, 0.0))
        for co, fs, uv, w in ms: objeto(pieza, malla(pieza, co, fs), M[mat])

def luces(esc):
    w = bpy.data.worlds.new('w'); esc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.32, .36, .42, 1)
    for e, a, r, col in ((3.2, .15, (.95, .35, -.75), (1, .93, .84)), (1.2, .3, (1.1, 0, 2.6), (.7, .82, 1))):
        l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.angle = a; l.color = col; q = bpy.data.objects.new('s', l); q.rotation_euler = r; esc.collection.objects.link(q)

VISTAS = {'frente': ((0, -4, 1.3), (0, 0, .95), 28), 'izq': ((2.9, -2.8, 1.3), (0, 0, .95), 28), 'der': ((-2.9, -2.8, 1.3), (0, 0, .95), 28), 'atras': ((.8, 4, 1.4), (0, 0, .95), 28), 'busto': ((.25, -2.0, 1.62), (0, -.05, 1.52), 23), 'pecho': ((0, -2.2, 1.35), (0, 0, 1.25), 18), 'cara': ((.25, -1.5, 1.72), (0, -.1, 1.70), 16), 'pies': ((.5, -1.6, .6), (0, 0, .2), 28), 'mano': ((-.35, -1.6, 1.3), (-.05, -.2, 1.15), 18), 'manoi': ((.55, -1.6, 1.2), (.2, -.2, 1.05), 18), 'lado': ((4, -.3, 1.3), (0, 0, .95), 28)}
if __name__ == '__main__':
    d = pickle.load(open(sys.argv[1], 'rb')); vs = [a for a in sys.argv[3:] if '=' not in a] or ['frente']; sin = [a[4:].split(',') for a in sys.argv if a.startswith('sin=')]
    limpiar(); MATS.update({'pol':('#5a5a44',.55),'pol2':('#4a4a3a',.55),'hueco':('#0a0a0a',.9),'cromo':('#9a9c9e',.3),'arena':('#7d6b50',.5),'marca':('#d0c8b0',.8),'arpillera':('#a08a5e',.95),'mochila':('#5d5a3e',.95),'colchoneta':('#4c5139',.9),'reloj_correa':('#26272a',.8),'reloj_caja':('#26272a',.5),'parche_parche_pecho':('#7a4a44',.95),'parche_parche_brazo':('#7a4a44',.95)})
    armar(d['partes'], sin[0] if sin else ()); rf = [a[6:] for a in sys.argv if a.startswith('rifle=')]
    if rf:
        import cuerpo as C
        p = {}
        for (a, m), v in pickle.load(open(rf[0], 'rb'))['partes'].items():
            if a in ('bipode_abierto', 'mira_636', 'mira_110', 'freno', 'cargador_largo', 'tambor', 'arpillera'): continue
            p[(a, m)] = [((c + (np.array([0, -.6, 0]) if a == 'supresor' else 0)) @ C.RIFLE_R.T + C.RIFLE_O, f, u, w) for c, f, u, w in v]
        armar(p)
    esc = cycles(640, 860, 14); luces(esc)
    for v in vs:
        p, m, f = VISTAS[v]; k = bpy.data.cameras.new('c'); q = bpy.data.objects.new('c', k); esc.collection.objects.link(q); q.location = p; q.rotation_euler = (Vector(m) - Vector(p)).to_track_quat('-Z', 'Y').to_euler(); k.sensor_fit = 'VERTICAL'; k.angle = math.radians(f); k.clip_start = .01; esc.camera = q
        esc.render.filepath = '%s_%s.png' % (sys.argv[2], v); bpy.ops.render.render(write_still=True)
