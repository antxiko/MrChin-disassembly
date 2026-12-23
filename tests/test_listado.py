"""Lo que se afirma del cartucho, comprobado contra sus bytes y su listado."""

import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402

INS = {}
with open(os.path.join(RAIZ, "src", "mrchin.asm"), encoding="utf-8") as _f:
    for _ln in _f:
        _g = re.match(r"^\t(\S.*?)\s*;([0-9a-f]{4})", _ln)
        if _g and not _g.group(1).startswith("def"):
            INS[int(_g.group(2), 16)] = re.sub(r"\s+", " ", _g.group(1)).strip()


def quien(texto):
    return sorted(a for a, i in INS.items() if texto in i)


class Cartucho(unittest.TestCase):
    def test_cabecera_y_suma(self):
        self.assertEqual(F.B(0x8000, 4), b"AB\x10\x80")
        self.assertEqual(len(F.ROM.b), 8192)
        self.assertEqual(sum(F.ROM.b) & 255, 0)

    def test_saltos_indirectos_y_tablas(self):
        self.assertEqual(quien("jp (hl)"), [0x943E, 0x9E95])
        self.assertEqual(len(quien("call elige")), 6)
        self.assertEqual(F.B(0x8F2E, 3), b"\xC3\x24\x8E")

    def test_la_bios_por_sus_entradas(self):
        bajas = {int(m.group(1), 16) for m in (re.match(r"(?:call|jp) (?:\w+,)?0?(00[0-9a-f]{2})h$", i) for i in INS.values()) if m}
        self.assertEqual(bajas, {0x47, 0x4D, 0x56, 0x59, 0x5C, 0x69, 0x72, 0x93, 0xC0, 0xD5, 0xD8})


class Datos(unittest.TestCase):
    def test_las_repeticiones_acaban_donde_deben(self):
        for a, n, fin in ((0x8B81, 16, 0x8B8D), (0x8B8E, 32, 0x8B9F), (0x8BA0, 336, 0x8C20), (0x8C21, 64, 0x8C3B), (0x8C3C, 42, 0x8C50),
                          (0x8C64, 65, 0x8C72), (0x8F31, 45, 0x8F47), (0x950D, 712, 0x975E), (0x96ED, 128, 0x975E), (0x975F, 968, 0x981F),
                          (0x9820, 1152, 0x9BED)):
            d, f = F.desempaqueta(a)
            self.assertEqual((len(d), f), (n, fin), hex(a))
        self.assertEqual(F.desempaqueta(0x950D)[0][-128:], F.desempaqueta(0x96ED)[0])
        self.assertEqual(0x975E - 0x96ED, 113)

    def test_melodias_pegadas(self):
        a = 0x9C39
        for n in range(15):
            d, largo = F.ficha(n)
            self.assertEqual(d, a)
            self.assertEqual(F.B(F.SONIDOS + 5 * n + 2)[0], 0xFE)
            a += largo
        self.assertEqual(a, 0x9D8F)

    def test_la_musica_de_la_partida(self):
        a, n = F.ficha(0)
        self.assertEqual(n, 90)
        notas, i, octava, d = [], 0, 4, F.B(a, n)
        while i < n:
            c = d[i]
            i += 1 + (c >> 4 in (6, 8))
            if c >> 4 == 2:
                octava = c & 15
            elif c >> 4 == 0:
                notas.append((12 * octava + (c & 15) - 1) % 12)
        self.assertEqual((len(notas), set(notas)), (64, {4, 7, 9, 11, 2}))          # mi, sol, la, si, re

    def test_tonos(self):
        self.assertAlmostEqual(1789772.5 / 16 / F.periodo(3, 9), 440, delta=1)
        self.assertEqual(0x9F8C + 6 * 18, 0x9FF8)

    def test_el_guion(self):
        g = F.guion()
        self.assertEqual(len(g), 72)
        self.assertTrue(all(b & 0xB0 == 0 for b, _ in g))

    def test_los_pasos_del_salto(self):
        d = [v - 256 if v > 127 else v for v in F.desempaqueta(0x8C3C)[0]]
        self.assertEqual((sum(d[6:24]), min(sum(d[6:6 + n]) for n in range(19)), sum(d[24:42])), (0, -16, 32))

    def test_las_rondas_de_la_web(self):
        with open(os.path.join(RAIZ, "docs", "es", "LA-PARTIDA.md"), encoding="utf-8") as f:
            es = f.read()
        for n in range(1, 10):
            r = F.ronda(n)
            fila = re.search(r"(?m)^\| %d \| (.*) \|$" % n, es).group(1).split(" | ")
            self.assertEqual(fila[0], {0x62: "rojo", 0x63: "verde", 0x64: "azul"}[r["suelo"]])
            self.assertEqual(fila[1], {0: "no", 120: "cada 2 segundos", 60: "cada segundo"}[r["huecos"]])
            self.assertEqual(fila[2], "sí" if r["premio"] else "no")
            self.assertEqual(float(fila[3].split()[0].replace(",", ".")), r["lanzador"] / 60)
        self.assertEqual([F.ronda(n) for n in range(10, 17)], [F.ronda(n) for n in range(3, 10)])


class Secretos(unittest.TestCase):
    def test_cuanto_dura_un_plato(self):
        self.assertEqual((INS[0x90C3], INS[0x90C5]), ("and 003h", "add a,007h"))
        self.assertEqual([round(v * 3 / 60) for v in (0x700, 0xAFF, 0x500, 0x200, 0x300)], [90, 141, 64, 26, 38])

    def test_las_casillas_sin_uso(self):
        tablas = F.B(0x8C64, 15) + F.B(0x8C76, 54) + F.B(0x8CAC, 110) + F.B(0x8D26, 88) + F.B(0x8D90, 56) + bytes([0x62, 0x63, 0x64])
        self.assertEqual({n for n in range(0x60, 0xD9) if n not in tablas}, {0x60, 0x65, 0x66, 0x67, 0x68, 0x69, 0xA6})
        self.assertEqual((INS[0x93FF], INS[0x857E], INS[0x8132]), ("ld a,060h", "ld b,067h", "ld a,0a6h"))
        for n in (0x65, 0x66, 0x68, 0x69):                             # ni en una comparacion ni en un ld que vaya a la pantalla
            self.assertEqual([a for a in quien("0%02xh" % n) if not INS[a].startswith(("cp", "call")) and "ix" not in INS[a]], [0x90D8] if n == 0x68 else [])
        self.assertEqual(INS[0x90DA], "call pone_dibujo")               # ese 0x68 es un sprite

    def test_sobras(self):
        self.assertEqual(F.B(0x9FF8, 7), F.B(0x9F78, 7))
        self.assertNotEqual(F.B(0x9FFF), F.B(0x9F7F))
        self.assertEqual(quien("08f4%s" % "8h") + quien("09ff8h"), [])

    def test_el_primer_disparo_no_se_borra(self):
        self.assertEqual(quien("0ea49h"), [0x80A1, 0x94B0, 0x94FC])
        self.assertEqual((INS[0x8A06], INS[0x8A09]), ("ld hl,0e100h", "ld bc,00948h"))
        self.assertEqual(0xE100 + 0x948, 0xEA48)


if __name__ == "__main__":
    unittest.main()
