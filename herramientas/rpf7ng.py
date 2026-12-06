#!/usr/bin/env python3
# RPF7 con TOC OPEN/AES/NG: listar, extraer y reempaquetar (salida OPEN, para mods/). Solo stdlib (+cryptography p/ AES).
# Uso:
#   rpf7ng.py CLAVES list    RPF [-r]
#   rpf7ng.py CLAVES gxt2    RPF DIR_SALIDA          # extrae todos los *.gxt2 (recursivo) y escribe manifiesto.tsv
#   rpf7ng.py CLAVES extraer RPF RUTA_INTERNA SALIDA
#   rpf7ng.py CLAVES empaquetar RPF DIR_REEMPLAZOS SALIDA.rpf   # DIR_REEMPLAZOS/manifiesto.tsv: ruta_interna<TAB>archivo
# CLAVES = directorio de keysearch.py, o '-' si el RPF es OPEN. Nunca modifica el RPF de origen.
import os, sys, struct, zlib, mmap
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ngcrypt import *


class Rpf:
    def __init__(self, buf, base, size, nombre, claves):
        self.buf, self.base, self.size, self.nombre, self.claves = buf, base, size, nombre, claves
        magic, count, nlen, enc = struct.unpack_from("<4sIII", buf, base)
        if magic != b"7FPR":
            raise ValueError(f"{nombre}: no es RPF7")
        self.enc = enc
        toc = bytes(buf[base + 16:base + 16 + count * 16 + nlen])
        if enc == ENC_AES:
            if not claves or not claves.aes: raise ValueError("faltan claves AES")
            toc = aes_descifrar(toc, claves.aes)
        elif enc == ENC_NG:
            if not claves or not claves.ng_keys: raise ValueError("faltan claves NG")
            toc = ng_descifrar_nombre(toc, nombre, size, claves)
        elif enc != ENC_OPEN:
            raise ValueError(f"{nombre}: cifrado desconocido {enc:#x}")
        self.count, self.nlen = count, nlen
        names = toc[count * 16:]
        self.ents = []
        for i in range(count):
            e = toc[i * 16:i * 16 + 16]
            no = struct.unpack_from("<H", e, 0)[0]
            fin = names.find(b"\0", no)
            if fin < 0 or no >= len(names):
                raise ValueError(f"{nombre}: TOC corrupto (¿clave incorrecta?) en entrada {i}")
            nm = names[no:fin].decode("utf-8", "replace")
            if struct.unpack_from("<I", e, 4)[0] == 0x7FFFFF00:
                f, n = struct.unpack_from("<II", e, 8)
                self.ents.append(dict(i=i, name=nm, dir=True, first=f, n=n, raw=e))
            else:
                v = int.from_bytes(e[5:8], "little")
                self.ents.append(dict(i=i, name=nm, dir=False, csize=int.from_bytes(e[2:5], "little"),
                                      page=v & 0x7FFFFF, res=bool(v & 0x800000),
                                      usize=struct.unpack_from("<I", e, 8)[0],
                                      encflag=struct.unpack_from("<I", e, 12)[0], raw=e))
        if not self.ents or not self.ents[0]["dir"]:
            raise ValueError(f"{nombre}: la raíz no es directorio")

    def recorrer(self):
        """Genera (ruta, entrada) de cada archivo."""
        def w(i, pre):
            e = self.ents[i]
            for j in range(e["first"], e["first"] + e["n"]):
                c = self.ents[j]
                p = pre + "/" + c["name"] if pre else c["name"]
                if c["dir"]: yield from w(j, p)
                else: yield p, c
        yield from w(0, "")

    @staticmethod
    def guardado(e):
        return e["csize"] if e["csize"] else e["usize"]

    def crudo(self, e):
        o = self.base + e["page"] * 512
        return bytes(self.buf[o:o + self.guardado(e)])

    def datos(self, e):
        """Contenido final (descifrado y descomprimido) de una entrada binaria."""
        if e["res"]: raise ValueError("entrada de recurso: no soportada aquí")
        raw = self.crudo(e)
        cands = [raw]
        if e["encflag"] == 1:   # RpfFile.cs l.547-556: AES si el archivo es AES; si no, NG con largo = FileUncompressedSize
            if self.enc == ENC_AES: cands = [aes_descifrar(raw, self.claves.aes)]
            else: cands = [ng_descifrar_nombre(raw, e["name"], e["usize"], self.claves)]
        for c in cands:
            if e["csize"]:
                try:
                    d = zlib.decompressobj(-15).decompress(c)
                    if len(d) == e["usize"]: return d
                except zlib.error: pass
            elif e["encflag"] != 1 or not e["name"].lower().endswith(".gxt2") or c[:4] == b"GXT2":
                return c
        raise ValueError(f"{e['name']}: no se pudo descifrar/descomprimir (¿claves o largo de clave incorrectos?)")

    def sub(self, e):
        d = self.crudo(e)
        return Rpf(d, 0, len(d), e["name"], self.claves)


def abrir(ruta, claves):
    f = open(ruta, "rb")
    m = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ)
    return Rpf(m, 0, len(m), os.path.basename(ruta), claves)


def recorrer_rec(rpf, pre=""):
    for p, e in rpf.recorrer():
        yield pre + p, rpf, e
        if e["name"].lower().endswith(".rpf") and not e["res"]:
            try: yield from recorrer_rec(rpf.sub(e), pre + p + "/")
            except ValueError as x: print("aviso:", pre + p, x, file=sys.stderr)


def resolver(rpf, ruta):
    """Devuelve (rpf, entrada) para una ruta interna que puede cruzar RPF anidados."""
    partes = ruta.split("/")
    for k in range(len(partes), 0, -1):
        cur = "/".join(partes[:k])
        for p, e in rpf.recorrer():
            if p == cur:
                if k == len(partes): return rpf, e
                return resolver(rpf.sub(e), "/".join(partes[k:]))
    raise KeyError(ruta)


def empaquetar(rpf, reemplazos):
    """Reconstruye el RPF con TOC OPEN. reemplazos: {ruta_interna: bytes}. Los RPF anidados afectados se
    reconstruyen recursivamente; el resto de entradas se copian tal cual (siguen cifradas como estaban)."""
    nuevos = {}   # índice de entrada -> bytes nuevos
    sub_rep = {}  # índice de RPF anidado -> reemplazos relativos
    for ruta, b in reemplazos.items():
        partes = ruta.split("/")
        for k in range(1, len(partes) + 1):
            cur = "/".join(partes[:k])
            hit = [e for p, e in rpf.recorrer() if p == cur]
            if hit:
                e = hit[0]
                if k == len(partes): nuevos[e["i"]] = b
                else: sub_rep.setdefault(e["i"], {})["/".join(partes[k:])] = b
                break
        else:
            raise KeyError(ruta)
    for i, rep in sub_rep.items():
        nuevos[i] = empaquetar(rpf.sub(rpf.ents[i]), rep)
    n = len(rpf.ents)
    names = b""
    ents = []
    # se conserva el orden y los desplazamientos de nombres del TOC original
    nombres_bytes = {}
    for e in rpf.ents:
        ents.append(bytearray(e["raw"]))
    # nombres: el bloque original completo no se guarda; se reconstruye (nombre -> offset único por entrada)
    offs = []
    for e in rpf.ents:
        offs.append(len(names)); names += e["name"].encode("utf-8") + b"\0"
    cab = 16 + n * 16 + len(names)
    pos = (cab + 511) // 512 * 512
    datos = []
    for e, raw, no in zip(rpf.ents, ents, offs):
        struct.pack_into("<H", raw, 0, no)
        if e["dir"]: continue
        if e["i"] in nuevos:
            b = nuevos[e["i"]]
            raw[2:5] = (0).to_bytes(3, "little")
            struct.pack_into("<II", raw, 8, len(b), 0)
        elif Rpf.guardado(e) == 0:
            continue
        else:
            b = rpf.crudo(e)
        raw[5:8] = ((pos // 512) | (0x800000 if e["res"] else 0)).to_bytes(3, "little")
        datos.append((pos, b))
        pos += (len(b) + 511) // 512 * 512
    out = bytearray(pos)
    out[0:16] = struct.pack("<4sIII", b"7FPR", n, len(names), ENC_OPEN)
    for i, raw in enumerate(ents): out[16 + i * 16:32 + i * 16] = raw
    out[16 + n * 16:16 + n * 16 + len(names)] = names
    for p, b in datos: out[p:p + len(b)] = b
    return bytes(out)


def main():
    a = sys.argv[1:]
    if len(a) < 3: sys.exit(__doc__)
    claves = None if a[0] == "-" else Claves(a[0])
    rpf = abrir(a[2], claves)
    cmd = a[1]
    if cmd == "list":
        it = recorrer_rec(rpf) if "-r" in a else ((p, rpf, e) for p, e in rpf.recorrer())
        for p, r, e in it:
            print(f"{p}\tusize={e['usize']}\tcsize={e['csize']}\tres={int(e['res'])}\tenc={e['encflag']}")
    elif cmd == "extraer":
        r, e = resolver(rpf, a[3]); open(a[4], "wb").write(r.datos(e)); print("ok", a[4])
    elif cmd == "gxt2":
        os.makedirs(a[3], exist_ok=True); man = []
        for p, r, e in recorrer_rec(rpf):
            if p.lower().endswith(".gxt2"):
                fn = p.replace("/", "__")
                open(os.path.join(a[3], fn), "wb").write(r.datos(e)); man.append(f"{p}\t{fn}")
                print("gxt2", p)
        open(os.path.join(a[3], "manifiesto.tsv"), "w").write("\n".join(man) + "\n")
    elif cmd == "empaquetar":
        rep = {}
        for ln in open(os.path.join(a[3], "manifiesto.tsv")):
            if ln.strip():
                p, f = ln.rstrip("\n").split("\t"); rep[p] = open(os.path.join(a[3], f), "rb").read()
        open(a[4], "wb").write(empaquetar(rpf, rep)); print("escrito", a[4])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
