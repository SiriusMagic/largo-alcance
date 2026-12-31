"""Deja que el juego vea el motor de voz del teléfono. Desde Android 11 una aplicación tiene que decir qué quiere consultar:
   agrega al manifiesto  <queries><intent><action android:name="android.intent.action.TTS_SERVICE"/></intent></queries>
   Uso: python3 herramientas/dejar_ver_voces.py entrada.apk salida.apk   (después hay que alinear y firmar)"""
import struct, sys, zipfile
NS = 'http://schemas.android.com/apk/res/android'

def lee_textos(b, o):
    tipo, cab, largo, n, estilos, marcas, ini, ini_e = struct.unpack_from('<HHIIIIII', b, o)
    assert tipo == 1 and estilos == 0, 'manifiesto con textos que no conozco'
    utf8 = bool(marcas & 0x100); textos = []
    for i in range(n):
        p = o + ini + struct.unpack_from('<I', b, o + cab + 4 * i)[0]
        if utf8:
            for _ in range(2):
                k = b[p]; p += 1
                if k & 0x80: k = (k & 0x7f) << 8 | b[p]; p += 1
            textos.append(b[p:p + k].decode())
        else:
            k = struct.unpack_from('<H', b, p)[0]; p += 2
            if k & 0x8000: k = (k & 0x7fff) << 16 | struct.unpack_from('<H', b, p)[0]; p += 2
            textos.append(b[p:p + 2 * k].decode('utf-16le'))
    return textos, largo

def pone_textos(textos):
    datos = b''; sitios = []
    for t in textos:
        sitios.append(len(datos)); e = t.encode('utf-16le'); datos += struct.pack('<H', len(e) // 2) + e + b'\0\0'
    datos += b'\0' * (-len(datos) % 4)
    ini = 28 + 4 * len(textos)
    return struct.pack('<HHIIIIII', 1, 28, ini + len(datos), len(textos), 0, 0, ini, 0) + struct.pack('<%dI' % len(textos), *sitios) + datos

def arregla(b):
    assert struct.unpack_from('<HH', b, 0) == (3, 8)
    textos, largo = lee_textos(b, 8)
    if 'android.intent.action.TTS_SERVICE' in textos: return b
    def cual(t):
        if t not in textos: textos.append(t)
        return textos.index(t)
    # `name` ya está en la tabla de recursos: se usa ese mismo número
    nombre, ns = textos.index('name'), textos.index(NS)
    N = 0xffffffff
    def abre(que, atributos=()):
        a = b''.join(struct.pack('<IIIHBBI', ns, k, v, 8, 0, 3, v) for k, v in atributos)
        return struct.pack('<HHIIIIIHHHHHH', 0x102, 16, 36 + len(a), 1, N, N, que, 20, 20, len(atributos), 0, 0, 0) + a
    cierra = lambda que: struct.pack('<HHIIIII', 0x103, 16, 24, 1, N, N, que)
    q, i, a, v = cual('queries'), cual('intent'), cual('action'), cual('android.intent.action.TTS_SERVICE')
    nuevo = abre(q) + abre(i) + abre(a, [(nombre, v)]) + cierra(a) + cierra(i) + cierra(q)
    p = 8 + largo; fin_manifiesto = None; manifiesto = textos.index('manifest')
    while p < len(b):
        tipo, _, t = struct.unpack_from('<HHI', b, p)
        if tipo == 0x103 and struct.unpack_from('<I', b, p + 20)[0] == manifiesto: fin_manifiesto = p
        p += t
    cuerpo = pone_textos(textos) + b[8 + largo:fin_manifiesto] + nuevo + b[fin_manifiesto:]
    return struct.pack('<HHI', 3, 8, 8 + len(cuerpo)) + cuerpo

if __name__ == '__main__':
    with zipfile.ZipFile(sys.argv[1]) as de, zipfile.ZipFile(sys.argv[2], 'w') as a:
        for x in de.infolist():
            if x.filename.startswith('META-INF/') and x.filename.rsplit('.', 1)[-1] in ('RSA', 'SF', 'MF', 'DSA', 'EC'): continue
            d = de.read(x)
            if x.filename == 'AndroidManifest.xml': d = arregla(d)
            y = zipfile.ZipInfo(x.filename, x.date_time); y.compress_type = x.compress_type; y.external_attr = x.external_attr
            a.writestr(y, d)
