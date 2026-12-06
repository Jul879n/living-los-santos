#!/usr/bin/env python3
# GXT2 de GTA V: analizar, escribir, exportar a tabla (hash | es-MX | es-CL) y reconstruir.
# Disposición supuesta (a confirmar con un GXT2 real con 'verificar'):
#   'GXT2' | u32 cantidad | cantidad x (u32 hash, u32 desplazamiento absoluto) | 'GXT2' | u32 fin | cadenas UTF-8 con \0
# Uso:
#   gxt2.py verificar ARCH.gxt2              # analiza y comprueba que escribir(analizar(x)) == x
#   gxt2.py exportar ARCH.gxt2 SALIDA.tsv    # hash<TAB>es-MX<TAB>es-CL (es-CL vacío = sin traducir)
#   gxt2.py reconstruir ORIG.gxt2 TABLA.tsv SALIDA.gxt2 [--forzar]
import struct, sys, re

TAG = re.compile(r"~[^~]*~|\{\d+\}|%[sdif]|\\[nr]")


class Gxt2:
    def __init__(self, entradas, relleno=b"2TXG\0\0\0\0", largo_orig=None):
        self.entradas = entradas      # lista [(hash, bytes_utf8)] en el orden del archivo
        self.relleno = relleno        # los 8 bytes entre la tabla y las cadenas
        self.largo_orig = largo_orig


def analizar(d):
    if d[:4] not in (b"2TXG", b"GXT2"):
        raise ValueError("no es GXT2")
    n = struct.unpack_from("<I", d, 4)[0]
    fin_tabla = 8 + 8 * n
    if fin_tabla > len(d):
        raise ValueError("tabla fuera del archivo")
    tabla = [struct.unpack_from("<II", d, 8 + 8 * i) for i in range(n)]
    ini = min((o for _, o in tabla), default=len(d))
    if ini < fin_tabla:
        raise ValueError("desplazamiento dentro de la tabla")
    relleno = d[fin_tabla:ini]
    ents = []
    for h, o in tabla:
        if o >= len(d):
            raise ValueError(f"desplazamiento {o} fuera del archivo (hash {h:08x})")
        f = d.find(b"\0", o)
        if f < 0:
            raise ValueError("cadena sin terminador")
        ents.append((h, d[o:f]))
    g = Gxt2(ents, relleno, len(d)); g.magia = d[:4]; return g


def escribir(g):
    d0 = getattr(g, 'magia', b'2TXG')
    n = len(g.entradas)
    fin_tabla = 8 + 8 * n
    rel = bytearray(g.relleno)
    cuerpo = bytearray()
    tabla = bytearray()
    ini = fin_tabla + len(rel)
    for h, s in g.entradas:
        tabla += struct.pack("<II", h, ini + len(cuerpo))
        cuerpo += s + b"\0"
    total = ini + len(cuerpo)
    if len(rel) == 8 and rel[:4] in (b"2TXG", b"GXT2"):
        v = struct.unpack_from("<I", rel, 4)[0]
        if g.largo_orig is not None and v == g.largo_orig:   # el campo era el largo total: se actualiza
            struct.pack_into("<I", rel, 4, total)
    return d0 + struct.pack("<I", n) + bytes(tabla) + bytes(rel) + bytes(cuerpo)


def esc(s):
    return s.replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r")


def desesc(s):
    return re.sub(r"\\(.)", lambda m: {"t": "\t", "n": "\n", "r": "\r", "\\": "\\"}.get(m.group(1), m.group(0)), s)


def exportar(g, ruta, previa=None):
    previa = previa or {}
    with open(ruta, "w", encoding="utf-8", newline="\n") as f:
        f.write("# hash\tes-MX\tes-CL\n")
        for h, s in g.entradas:
            f.write(f"{h:08x}\t{esc(s.decode('utf-8', 'surrogateescape'))}\t{esc(previa.get(h, ''))}\n")


def leer_tabla(ruta):
    t = {}
    for ln in open(ruta, encoding="utf-8"):
        if ln.startswith("#") or not ln.strip("\n"):
            continue
        p = ln.rstrip("\n").split("\t")
        if len(p) < 2:
            raise ValueError("línea mal formada: " + ln[:60])
        t[int(p[0], 16)] = (desesc(p[1]), desesc(p[2]) if len(p) > 2 else "")
    return t


def etiquetas_ok(mx, cl):
    return sorted(TAG.findall(mx)) == sorted(TAG.findall(cl))


def reconstruir(g, tabla, forzar=False):
    nuevo, cambios, malas = [], 0, []
    for h, s in g.entradas:
        mx, cl = tabla.get(h, (None, ""))
        if cl:
            orig = s.decode("utf-8", "surrogateescape")
            if not etiquetas_ok(orig, cl) and not forzar:
                malas.append((h, orig, cl)); nuevo.append((h, s)); continue
            nuevo.append((h, cl.encode("utf-8", "surrogateescape"))); cambios += 1
        else:
            nuevo.append((h, s))
    g2 = Gxt2(nuevo, g.relleno, g.largo_orig)
    return g2, cambios, malas


def main():
    a = sys.argv[1:]
    if len(a) < 2: sys.exit(__doc__)
    if a[0] == "verificar":
        d = open(a[1], "rb").read(); g = analizar(d); w = escribir(g)
        print(len(g.entradas), "entradas; relleno", g.relleno.hex(), "; idéntico al original:", w == d)
        hs = [h for h, _ in g.entradas]
        print("ordenado por hash:", hs == sorted(hs), "; hashes duplicados:", len(hs) - len(set(hs)))
        sys.exit(0 if w == d else 1)
    elif a[0] == "exportar":
        exportar(analizar(open(a[1], "rb").read()), a[2])
    elif a[0] == "reconstruir":
        g = analizar(open(a[1], "rb").read())
        g2, c, malas = reconstruir(g, leer_tabla(a[2]), "--forzar" in a)
        for h, o, cl in malas: print(f"ETIQUETAS DISTINTAS {h:08x}: {o!r} -> {cl!r}", file=sys.stderr)
        open(a[3], "wb").write(escribir(g2)); print(c, "cadenas traducidas,", len(malas), "rechazadas")
        sys.exit(1 if malas else 0)
    else: sys.exit(__doc__)


if __name__ == "__main__":
    main()
