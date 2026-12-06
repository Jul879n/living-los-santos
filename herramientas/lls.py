#!/usr/bin/env python3
# Living Los Santos: herramienta del instalador (solo biblioteca estándar de Python 3.8+).
#   lls.py version ARCHIVO.exe|.dll                    versión de archivo PE (p. ej. 1.0.3717.0)
#   lls.py claves --exe GTA5.exe --magic magic.dat --salida DIR
#       Busca la clave AES en TU GTA5.exe (por SHA1 publicado) y deriva las claves NG desde magic.dat
#       (mismo algoritmo que CodeWalker GTA5Keys.UseMagicData). Valida cada bloque por SHA1. No imprime claves.
#   lls.py diff ORIG.gxt2 CL.gxt2 SALIDA.tsv           (solo al construir) parche de cadenas: hash, sha1(es-MX), es-CL
#   lls.py aplicar --juego DIR_JUEGO --textos DIR_TEXTOS [--claves DIR|-] [--euphoria RUTA] [--sin-textos]
#                  [--simular] [--lista SALIDA.tsv]
#       Por cada RPF objetivo: lee mods/<rpf> si existe (conserva otros mods) o el original del juego, aplica el
#       parche de textos (y physicstasks.ymt de Euphoria si se da), escribe mods/<rpf>.lls-nuevo con TOC OPEN y lo
#       verifica: entradas cambiadas = lo pedido; todas las demás idénticas byte a byte al origen. Nunca escribe
#       fuera de mods/ ni toca los RPF originales. El instalador mueve el .lls-nuevo a su lugar tras el respaldo.
#   lls.py terceros --fuente GTA6Hud.oiv|CARPETA --lista terceros/texturas-gta6hud.tsv --destino DIR_SCRIPTS [--simular]
#       Copia desde TU descarga de GTA VI-Inspired HUD 2.8.2 las texturas que usa el mod (verificadas por SHA256).
import os, sys, json, struct, hashlib, zipfile, zlib

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import gxt2  # noqa: E402
import rpf7ng  # noqa: E402
from ngcrypt import Claves, ENC_OPEN  # noqa: E402


def falla(msg, cod=1):
    print("ERROR: " + msg, file=sys.stderr)
    sys.exit(cod)


# ---------------------------------------------------------------- versión PE
def version_pe(ruta):
    d = open(ruta, "rb").read()
    i = d.find(struct.pack("<I", 0xFEEF04BD))   # VS_FIXEDFILEINFO.dwSignature
    if i < 0:
        return None
    ms, ls = struct.unpack_from("<II", d, i + 8)
    return f"{ms >> 16}.{ms & 0xFFFF}.{ls >> 16}.{ls & 0xFFFF}"


# ---------------------------------------------------------------- AES-256 (solo descifrar, ECB), Python puro
def _xt(a):
    return ((a << 1) ^ 0x1B) & 0xFF if a & 0x80 else a << 1


def _mul(a, b):
    r = 0
    while b:
        if b & 1: r ^= a
        a = _xt(a); b >>= 1
    return r


_SB = [0] * 256
_p = _q = 1
while True:  # S-box por la construcción estándar (inverso multiplicativo + transformación afín)
    _p = _p ^ ((_p << 1) & 0xFF) ^ (0x1B if _p & 0x80 else 0)
    _q ^= _q << 1; _q ^= _q << 2; _q ^= _q << 4; _q &= 0xFF
    if _q & 0x80: _q ^= 0x09
    _x = _q ^ ((_q << 1 | _q >> 7) & 0xFF) ^ ((_q << 2 | _q >> 6) & 0xFF) ^ ((_q << 3 | _q >> 5) & 0xFF) ^ ((_q << 4 | _q >> 4) & 0xFF)
    _SB[_p] = _x ^ 0x63
    if _p == 1: break
_SB[0] = 0x63
_ISB = [0] * 256
for _i, _v in enumerate(_SB): _ISB[_v] = _i
_M9, _M11, _M13, _M14 = ([_mul(x, k) for x in range(256)] for k in (9, 11, 13, 14))


def _expandir(clave):
    w = [list(clave[i:i + 4]) for i in range(0, 32, 4)]
    rc = 1
    for i in range(8, 60):
        t = list(w[i - 1])
        if i % 8 == 0:
            t = [_SB[b] for b in t[1:] + t[:1]]; t[0] ^= rc; rc = _xt(rc)
        elif i % 8 == 4:
            t = [_SB[b] for b in t]
        w.append([a ^ b for a, b in zip(w[i - 8], t)])
    return [sum(w[4 * r:4 * r + 4], []) for r in range(15)]


def _desc_bloque(b, rk):
    s = [x ^ k for x, k in zip(b, rk[14])]
    for r in range(13, -1, -1):
        s = [s[(i - 4 * (i % 4)) % 16] for i in range(16)]          # InvShiftRows
        s = [_ISB[x] ^ k for x, k in zip(s, rk[r])]                 # InvSubBytes + AddRoundKey
        if r:
            n = []
            for c in range(0, 16, 4):                                # InvMixColumns
                a0, a1, a2, a3 = s[c:c + 4]
                n += [_M14[a0] ^ _M11[a1] ^ _M13[a2] ^ _M9[a3], _M9[a0] ^ _M14[a1] ^ _M11[a2] ^ _M13[a3],
                      _M13[a0] ^ _M9[a1] ^ _M14[a2] ^ _M11[a3], _M11[a0] ^ _M13[a1] ^ _M9[a2] ^ _M14[a3]]
            s = n
    return bytes(s)


def aes256_ecb_descifrar(datos, clave):
    rk = _expandir(clave)
    return b"".join(_desc_bloque(datos[i:i + 16], rk) for i in range(0, len(datos), 16))


def _autoprueba_aes():  # FIPS-197, apéndice C.3 (AES-256)
    k = bytes(range(32))
    c = bytes.fromhex("8ea2b7ca516745bfeafc49904b496089")
    if aes256_ecb_descifrar(c, k) != bytes.fromhex("00112233445566778899aabbccddeeff"):
        falla("autoprueba AES fallida")


# ---------------------------------------------------------------- claves (como es-cl2/tools/magic_keys.py)
def _jenk(data):
    h = 0
    for b in data:
        h = (h + b) & 0xFFFFFFFF; h = (h + (h << 10)) & 0xFFFFFFFF; h ^= h >> 6
    h = (h + (h << 3)) & 0xFFFFFFFF; h ^= h >> 11
    return (h + (h << 15)) & 0xFFFFFFFF


def _i32(x):
    return (x + (1 << 31)) % (1 << 32) - (1 << 31)


class _NetRandom:  # System.Random de .NET con semilla, con desborde int32 (unchecked) como C#
    def __init__(self, seed):
        M = 2147483647
        seed = seed - (1 << 32) if seed >= 1 << 31 else seed
        sub = M if seed == -(1 << 31) else abs(seed)
        a = [0] * 56; mj = 161803398 - sub; a[55] = mj; mk = 1
        for i in range(1, 55):
            ii = (21 * i) % 55; a[ii] = mk; mk = _i32(mj - mk)
            if mk < 0: mk += M
            mj = a[ii]
        for _ in range(4):
            for i in range(1, 56):
                a[i] = _i32(a[i] - a[1 + (i + 30) % 55])
                if a[i] < 0: a[i] += M
        self.a, self.i, self.j = a, 0, 21

    def next_bytes(self, n):
        a, i, j, M, out = self.a, self.i, self.j, 2147483647, bytearray(n)
        for k in range(n):
            i = 1 if i + 1 >= 56 else i + 1; j = 1 if j + 1 >= 56 else j + 1
            r = _i32(a[i] - a[j])
            if r == M: r -= 1
            if r < 0: r += M
            a[i] = r; out[k] = r & 255
        self.i, self.j = i, j
        return bytes(out)


def buscar_aes(exe, hash_aes):
    d = memoryview(open(exe, "rb").read())
    for paso in (8, 4, 1):
        for p in range(0, len(d) - 32 + 1, paso):
            if hashlib.sha1(d[p:p + 32]).digest() in hash_aes:
                return bytes(d[p:p + 32])
    return None


def cmd_claves(exe, magic, salida):
    _autoprueba_aes()
    H = {k: set(bytes.fromhex(x) for x in v) for k, v in json.load(open(os.path.join(AQUI, "hashes_gta5.json"))).items()}
    print("buscando la clave AES en", exe, "(1-3 min)...", flush=True)
    aes = buscar_aes(exe, H["PC_AES_KEY_HASH"])
    if not aes:
        falla("no se halló la clave AES en GTA5.exe (¿no es la build 3717 Legacy?)", 3)
    m = open(magic, "rb").read()
    rnd = _NetRandom(_jenk(aes))
    rb = [rnd.next_bytes(len(m)) for _ in range(4)]
    db = bytes((x - a - b - c - e) & 255 for x, a, b, c, e in zip(m, *rb))
    n = len(db) - len(db) % 16
    try:
        b = zlib.decompressobj(-15).decompress(aes256_ecb_descifrar(db[:n], aes) + db[n:])
    except zlib.error:
        falla("magic.dat no corresponde (descompresión fallida)", 3)
    if len(b) < 27472 + 278528 + 256:
        falla("magic.dat demasiado corto", 3)
    keys, tabs, lut = b[:27472], b[27472:27472 + 278528], b[27472 + 278528:27472 + 278528 + 256]
    ok_k = sum(hashlib.sha1(keys[i * 272:(i + 1) * 272]).digest() in H["PC_NG_KEY_HASHES"] for i in range(101))
    ok_t = sum(hashlib.sha1(tabs[i * 1024:(i + 1) * 1024]).digest() in H["PC_NG_DECRYPT_TABLE_HASHES"] for i in range(272))
    ok_l = hashlib.sha1(lut).digest() in H["PC_LUT_HASH"]
    print(f"claves NG {ok_k}/101, tablas {ok_t}/272, LUT {int(ok_l)}/1")
    if (ok_k, ok_t, ok_l) != (101, 272, True):
        falla("validación de claves fallida; no se escribe nada", 3)
    os.makedirs(salida, mode=0o700, exist_ok=True)
    for nom, d in (("aes.key", aes), ("ng_keys.bin", keys), ("ng_tables.bin", tabs), ("lut.bin", lut)):
        fd = os.open(os.path.join(salida, nom), os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        os.write(fd, d); os.close(fd)
    print("claves escritas en", salida)


# ---------------------------------------------------------------- parche de textos
def sha1_16(b):
    return hashlib.sha1(b).hexdigest()[:16]


def cmd_diff(orig, cl, salida):
    a = gxt2.analizar(open(orig, "rb").read()); b = gxt2.analizar(open(cl, "rb").read())
    if [h for h, _ in a.entradas] != [h for h, _ in b.entradas]:
        falla("los dos GXT2 no tienen las mismas claves en el mismo orden")
    n = 0
    with open(salida, "w", encoding="utf-8", newline="\n") as f:
        f.write("# Living Los Santos: parche de textos es-CL. hash<TAB>sha1(es-MX original)[:16]<TAB>texto es-CL\n")
        for (h, s), (_, t) in zip(a.entradas, b.entradas):
            if s != t:
                f.write(f"{h:08x}\t{sha1_16(s)}\t{gxt2.esc(t.decode('utf-8', 'surrogateescape'))}\n"); n += 1
    print(n, "cadenas distintas de", len(a.entradas), "->", salida)


def leer_parche(ruta):
    p = {}
    for ln in open(ruta, encoding="utf-8"):
        if ln.startswith("#") or not ln.strip("\n"): continue
        h, s1, t = ln.rstrip("\n").split("\t", 2)
        p[int(h, 16)] = (s1, gxt2.desesc(t).encode("utf-8", "surrogateescape"))
    return p


def aplicar_parche(datos, parche):
    g = gxt2.analizar(datos)
    nuevo, est = [], dict(aplicadas=0, ya=0, conflicto=0)
    vistos = set()
    for h, s in g.entradas:
        if h in parche:
            vistos.add(h); s1, t = parche[h]
            if s == t: est["ya"] += 1
            elif sha1_16(s) == s1: s = t; est["aplicadas"] += 1
            else: est["conflicto"] += 1   # otro mod cambió esta cadena: se respeta
        nuevo.append((h, s))
    est["ausentes"] = len(set(parche) - vistos)
    return gxt2.escribir(gxt2.Gxt2(nuevo, g.relleno, g.largo_orig)), est


def leer_euphoria(ruta, interna):
    if zipfile.is_zipfile(ruta):
        with zipfile.ZipFile(ruta) as z:
            nombre = "content/update/update.rpf/" + interna   # verificado con el .oiv de mAEO v1.1 (assembly.xml: source=...)
            if nombre not in z.namelist():
                falla(f"{ruta}: no contiene {nombre}")
            return z.read(nombre)
    if os.path.isdir(ruta):
        for raiz, _, fs in os.walk(ruta):
            if "physicstasks.ymt" in fs: return open(os.path.join(raiz, "physicstasks.ymt"), "rb").read()
        falla(f"{ruta}: no hay physicstasks.ymt")
    return open(ruta, "rb").read()


def huellas(rpf):
    d = {}
    for p, rp, e in rpf7ng.recorrer_rec(rpf):
        if e["name"].lower().endswith(".rpf") and not e["res"]: continue
        d[p] = (e["usize"], e["csize"], e["res"], e["encflag"], hashlib.sha1(rp.crudo(e)).hexdigest())
    return d


def cmd_aplicar(juego, textos, claves_dir, euphoria, sin_textos, simular, lista):
    meta = json.load(open(os.path.join(textos, "objetivos.json"), encoding="utf-8"))
    claves = None if claves_dir in (None, "-") else Claves(claves_dir)
    eup = None
    if euphoria:
        eup = leer_euphoria(euphoria, meta["euphoria"]["interna"])
        s = hashlib.sha256(eup).hexdigest()
        print("euphoria:", euphoria, "sha256", s, "(v1.1 conocida)" if s == meta["euphoria"]["sha256"] else "(AVISO: no es la v1.1 probada)")
    trabajos = {}
    if not sin_textos:
        for o in meta["textos"]: trabajos.setdefault(o["rpf"], []).append(o)
    if eup is not None: trabajos.setdefault(meta["euphoria"]["rpf"], [])
    salida_lista = []
    for rel, objs in trabajos.items():
        dst = os.path.join(juego, "mods", rel)
        src = dst if os.path.isfile(dst) else os.path.join(juego, rel)
        if not os.path.isfile(src): falla(f"no existe {src}")
        print(f"== {rel}: origen {src}", flush=True)
        try:
            rpf = rpf7ng.abrir(src, claves)
            rep, esperado = {}, {}
            for o in objs:
                r, e = rpf7ng.resolver(rpf, o["interna"])
                orig = r.datos(e)
                nuevo, est = aplicar_parche(orig, leer_parche(os.path.join(textos, o["parche"])))
                so, sn = hashlib.sha256(orig).hexdigest(), hashlib.sha256(nuevo).hexdigest()
                print(f"   {o['interna']}: {est}")
                if so == o["sha256_orig"] and sn != o["sha256_final"]:
                    falla(f"{o['interna']}: el resultado no coincide con el esperado (sha256 {sn})")
                print("   original es-MX de 3717 reconocido; resultado idéntico al probado" if so == o["sha256_orig"]
                      else "   ya tenía textos es-CL de este pack" if so == o["sha256_final"]
                      else "   AVISO: el GXT2 de origen no es el original conocido (otro mod o versión); se aplicó cadena por cadena")
                rep[o["interna"]] = nuevo
            if eup is not None and rel == meta["euphoria"]["rpf"]:
                rep[meta["euphoria"]["interna"]] = eup
            if simular:
                print("   (simulación: no se escribe nada)"); continue
            out = rpf7ng.empaquetar(rpf, rep)
            tmp = dst + ".lls-nuevo"
            os.makedirs(os.path.dirname(tmp), exist_ok=True)
            with open(tmp, "wb") as f: f.write(out)
            del out
            # verificación: lo reemplazado es lo pedido y todo lo demás es idéntico al origen
            nv = rpf7ng.abrir(tmp, claves)
            for ruta, b in rep.items():
                r, e = rpf7ng.resolver(nv, ruta)
                if r.datos(e) != b: falla(f"verificación: {ruta} no quedó como se esperaba")
            a, b2 = huellas(rpf), huellas(nv)
            dif = sorted(p for p in a if p in b2 and a[p] != b2[p])
            if set(a) != set(b2) or set(dif) - set(rep):
                falla(f"verificación: entradas ajenas cambiadas o faltantes en {rel}: {sorted(set(dif) - set(rep))[:5]}")
            print(f"   verificado: {len(a)} entradas; cambian solo {len(dif)} ({', '.join(dif)})")
            nv.buf.close(); rpf.buf.close()
        except ValueError as x:
            if "faltan claves" in str(x) or "TOC corrupto" in str(x):
                falla(f"{src} está cifrado (NG) y hacen falta las claves de TU juego: usa --magic (ver GUIA-INSTALACION.md)", 4)
            raise
        h = hashlib.sha256()
        with open(tmp, "rb") as f:
            for blk in iter(lambda: f.read(1 << 20), b""): h.update(blk)
        salida_lista.append(f"{rel}\t{h.hexdigest()}")
    if lista and not simular:
        with open(lista, "w", encoding="utf-8", newline="\n") as f: f.write("".join(l + "\n" for l in salida_lista))
    print("listo:", len(salida_lista), "RPF nuevos" if not simular else "(simulación)")


# ---------------------------------------------------------------- texturas de terceros desde la descarga del usuario
def cmd_terceros(fuente, lista, destino, simular):
    z = zipfile.ZipFile(fuente) if zipfile.is_zipfile(fuente) else None
    ok = falta = 0
    for ln in open(lista, encoding="utf-8"):
        if ln.startswith("#") or not ln.strip(): continue
        dest, sha, orig = ln.rstrip("\n").split("\t")
        try:
            if z: d = z.read("content/" + orig)
            else:
                base = os.path.join(fuente, "content") if os.path.isdir(os.path.join(fuente, "content")) else fuente
                d = open(os.path.join(base, *orig.split("/")), "rb").read()
        except (KeyError, OSError):
            falta += 1; print("falta en la fuente:", orig); continue
        if hashlib.sha256(d).hexdigest() != sha:
            falta += 1; print("sha256 distinto (otra versión del HUD):", orig); continue
        ok += 1
        if not simular:
            p = os.path.join(destino, *dest.split("/")); os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p, "wb") as f: f.write(d)
    print(f"texturas: {ok} copiadas/verificadas, {falta} sin copiar")
    sys.exit(0 if not falta else 5)


def main():
    a = sys.argv[1:]
    if not a: sys.exit(__doc__)
    op = lambda k, d=None: a[a.index(k) + 1] if k in a else d
    if a[0] == "version":
        v = version_pe(a[1]); print(v or "desconocida"); sys.exit(0 if v else 1)
    elif a[0] == "claves": cmd_claves(op("--exe"), op("--magic"), op("--salida"))
    elif a[0] == "diff": cmd_diff(a[1], a[2], a[3])
    elif a[0] == "aplicar":
        cmd_aplicar(op("--juego"), op("--textos"), op("--claves"), op("--euphoria"), "--sin-textos" in a, "--simular" in a, op("--lista"))
    elif a[0] == "terceros": cmd_terceros(op("--fuente"), op("--lista"), op("--destino"), "--simular" in a)
    else: sys.exit(__doc__)


if __name__ == "__main__":
    main()
