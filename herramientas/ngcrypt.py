#!/usr/bin/env python3
# Cifrado de RPF7 de GTA V: hash de nombres, AES (16 pasadas) y NG (17 rondas).
# Verificado línea a línea contra CodeWalker.Core/GameFiles/Utils/GTACrypto.cs (copia en ref/):
#   GetNGKey l.96-101, DecryptNG l.110-132, DecryptNGBlock l.134-157, RoundA l.160-196 (rondas 0,1,16), RoundB l.198- (2..15).
#   AES: DecryptAESData l.47-66, rounds=1 por defecto (UNA pasada; antes había 16: error corregido).
# NG sigue sin prueba numérica (faltan claves reales): primera validación real = TOC con nombres legibles.
import os, struct

ENC_OPEN, ENC_AES, ENC_NG = 0x4E45504F, 0x0FFFFFF9, 0x0FEFFFFF


class Claves:
    def __init__(self, dir_claves=None, aes=None, ng_keys=None, ng_tables=None, lut=None):
        if dir_claves:
            r = lambda n: open(os.path.join(dir_claves, n), "rb").read()
            aes, ng_keys, ng_tables, lut = r("aes.key"), r("ng_keys.bin"), r("ng_tables.bin"), r("lut.bin")
        assert aes is None or len(aes) == 32
        self.aes = aes
        self.ng_keys = [struct.unpack("<68I", ng_keys[i * 272:(i + 1) * 272]) for i in range(101)] if ng_keys else None
        self.T = None
        if ng_tables:
            assert len(ng_tables) == 17 * 16 * 1024
            self.T = [[struct.unpack_from("<256I", ng_tables, (r * 16 + t) * 1024) for t in range(16)] for r in range(17)]
        self.lut = lut or bytes((c + 32 if 65 <= c <= 90 else (47 if c == 92 else c)) for c in range(256))
        self.lut_real = lut is not None


def hash_nombre(nombre, lut):
    h = 0
    for c in nombre.encode("latin-1", "replace"):
        h = (h + lut[c]) & 0xFFFFFFFF
        h = (h + (h << 10)) & 0xFFFFFFFF
        h ^= h >> 6
    h = (h + (h << 3)) & 0xFFFFFFFF
    h ^= h >> 11
    return (h + (h << 15)) & 0xFFFFFFFF


def indice_ng(nombre, largo, lut):
    return (hash_nombre(nombre, lut) + largo + (101 - 40)) % 101


def aes_descifrar(datos, clave, pasadas=1):
    from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
    n = len(datos) & ~15
    d = datos[:n]
    for _ in range(pasadas):
        c = Cipher(algorithms.AES(clave), modes.ECB()).decryptor()
        d = c.update(d) + c.finalize()
    return d + datos[n:]


def aes_cifrar(datos, clave, pasadas=1):  # solo para pruebas
    from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
    d = datos
    for _ in range(pasadas):
        c = Cipher(algorithms.AES(clave), modes.ECB()).encryptor()
        d = c.update(d) + c.finalize()
    return d


def _ra(b, k, t):
    return struct.pack("<4I",
        t[0][b[0]] ^ t[1][b[1]] ^ t[2][b[2]] ^ t[3][b[3]] ^ k[0],
        t[4][b[4]] ^ t[5][b[5]] ^ t[6][b[6]] ^ t[7][b[7]] ^ k[1],
        t[8][b[8]] ^ t[9][b[9]] ^ t[10][b[10]] ^ t[11][b[11]] ^ k[2],
        t[12][b[12]] ^ t[13][b[13]] ^ t[14][b[14]] ^ t[15][b[15]] ^ k[3])


def _rb(b, k, t):
    # GTACrypto.cs DecryptNGRoundB (lineas 198-): la tabla i se indexa con el byte i (cruce de columnas)
    return struct.pack("<4I",
        t[0][b[0]] ^ t[7][b[7]] ^ t[10][b[10]] ^ t[13][b[13]] ^ k[0],
        t[1][b[1]] ^ t[4][b[4]] ^ t[11][b[11]] ^ t[14][b[14]] ^ k[1],
        t[2][b[2]] ^ t[5][b[5]] ^ t[8][b[8]] ^ t[15][b[15]] ^ k[2],
        t[3][b[3]] ^ t[6][b[6]] ^ t[9][b[9]] ^ t[12][b[12]] ^ k[3])


def ng_descifrar(datos, clave68, T):
    sub = [clave68[i * 4:i * 4 + 4] for i in range(17)]
    out = bytearray()
    for o in range(0, len(datos) & ~15, 16):
        b = datos[o:o + 16]
        b = _ra(b, sub[0], T[0]); b = _ra(b, sub[1], T[1])
        for r in range(2, 16):
            b = _rb(b, sub[r], T[r])
        out += _ra(b, sub[16], T[16])
    return bytes(out) + datos[len(datos) & ~15:]


def ng_descifrar_nombre(datos, nombre, largo, claves):
    return ng_descifrar(datos, claves.ng_keys[indice_ng(nombre, largo, claves.lut)], claves.T)
