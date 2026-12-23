"""El cartucho en marcha contra lo que dicen el listado y la web. Hace falta la ROM y la BIOS de un MSX1; tarda unos minutos."""

import os
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402
from cartucho_run import Cartucho, bios  # noqa: E402
from partida import Partida  # noqa: E402

J = 0xE110                                                             # la ficha del jugador


def llama(g, d, **r):
    """Ejecuta una rutina suelta y vuelve."""
    for k, v in r.items():
        setattr(g, k, v)
    g.iff = False
    g.sp = 0xF100
    g._push(0xFFF0)
    g.pc = d
    while g.pc != 0xFFF0:
        g.paso()
        g.iff = False


def arrancado():
    g = Cartucho()
    g.cuadros(100)
    return g


def trios(fila):
    """0x8A8F, tal y como lo cuenta el juego."""
    n = i = antes = 0
    while i <= 4:
        a = fila[i]
        if a == fila[i + 1] == fila[i + 2]:
            if a == antes:
                break
            n, i, antes = n + 1, i + 3, a
        else:
            i, antes = i + (2 if a == fila[i + 1] else 1), a
    return n


class EnMarcha(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        assert bios(), "falta la BIOS de un MSX1 (variable MSX_BIOS)"

    def test_los_dibujos_y_el_titulo(self):
        import imagenes
        g = arrancado()
        v = bytes(g.vdp.vram)
        for tercio in (0, 0x800, 0x1000):
            self.assertEqual(v[tercio:tercio + 8 * 0xD9], bytes(imagenes.DIBUJOS[:8 * 0xD9]))
            self.assertEqual(v[0x2000 + tercio:0x2000 + tercio + 8 * 0xD9], bytes(imagenes.COLORES[:8 * 0xD9]))
        self.assertEqual(v[0x3800:0x3C80], F.SPRITES)
        while g.mem[0xEA41] != 2:
            g.un_cuadro()
        g.cuadros(2)
        self.assertEqual(bytes(g.vdp.vram[0x1800:0x1B00]), imagenes.titulo())

    def test_las_pantallas_de_las_rondas(self):
        import imagenes
        for n in (1, 4, 7, 12):
            g = Partida(espera=5, ronda=n)
            while g.mem[0xEA42] != 3:
                g.un_cuadro()
            g.cuadros(8)
            t = bytearray(g.vdp.vram[0x1800:0x1B00])
            e = imagenes.con_marcadores(imagenes.ronda(n), n, 0)
            t[0x02:0x05] = e[0x02:0x05]                                # "1P-" parpadea
            self.assertEqual(bytes(t), bytes(e), n)

    def test_las_rondas(self):
        g = arrancado()
        for n in range(1, 25):
            llama(g, 0x940F)
            g.mem[0xEA76:0xEA9B] = F.B(0x8C51, 37)
            g.mem[0xE102] = n
            llama(g, 0x8206)
            r = F.ronda(n)
            self.assertEqual((g.mem[0xE17F], g.mem[0xEA94], g.mem[0xE171], g.mem[0xE174] & 1), (r["lanzador"], r["suelo"], r["huecos"], r["premio"]), n)

    def test_la_suma_mala_pita_diez_veces(self):
        g = Cartucho()
        g.mem[0x9FFF] ^= 1
        n = []
        g.avisos[0x8029] = n.append
        g.avisos[0x80A4] = lambda g: n.append(None)
        while None not in n:
            g.un_cuadro()
        self.assertEqual(n.index(None), 10)

    def test_el_premio(self):
        """Tres iguales seguidos valen; seis iguales, solo una vez."""
        import random
        azar = random.Random(1984)
        g = arrancado()
        filas = [[7] * 7, [7] * 6 + [10], [7, 7, 7, 10, 10, 10, 13], [7, 7, 10, 10, 10, 7, 7], [7, 10, 13, 7, 10, 13, 7], [7, 7, 7, 7, 10, 10, 10]]
        self.assertEqual([trios(f) for f in filas], [1, 1, 2, 1, 0, 2])
        filas += [[azar.choice((7, 10, 13)) for _ in range(7)] for _ in range(24)]
        for k in range(0, len(filas), 3):
            for f in range(3):
                for i in range(7):
                    g.mem[0xE186 + 0x70 * f + 16 * i] = filas[k + f][i]
            g.mem[0xE105:0xE10B] = b"  1900"                           # lo menos que se lleva con 19 platos
            g.mem[0xEA9D:0xEAA2] = b"\0" + b"0000"
            llama(g, 0x8A8F)
            n = sum(trios(f) for f in filas[k:k + 3])
            self.assertEqual(g.mem[0xEA9D], n)
            self.assertEqual(int(bytes(g.mem[0xE105:0xE10B]).decode()), 1900 + 1000 * n)

    def test_la_vida_extra_una_vez(self):
        g = arrancado()
        m = g.mem
        m[0xE101], m[0xE10F] = 3, 0
        for puntos, vidas in ((b" 19950", 3), (b" 20000", 4), (b" 20050", 4), (b"120000", 4)):
            m[0xE105:0xE10B] = puntos
            llama(g, 0x89AF)
            self.assertEqual(m[0xE101], vidas, puntos)

    def test_el_marcador_da_la_vuelta(self):
        g = arrancado()
        m = g.mem
        m[0xE105:0xE10B] = b"999990"
        m[0xE109] += 1
        llama(g, 0x89AF)
        self.assertEqual(bytes(m[0xE105:0xE10B]), b"    00")

    def test_la_ronda_cien_es_la_uno(self):
        g = arrancado()
        m = g.mem
        m[0xE102:0xE105] = bytes((99,)) + b"99"
        m[0xE11F] = 0
        llama(g, 0x8A1D, ix=0xE109)
        self.assertEqual(bytes(m[0xE102:0xE105]), b"\x0101")

    def test_agachado_solo_del_alto(self):
        g = arrancado()
        m = g.mem
        for altura, y, dibujo, cae in ((9, 0x98, 0, 1), (9, 0x98, 0x68, 0), (0x10, 0x9F, 0, 1), (0x10, 0x9F, 0x68, 1), (9, 0x98, 0x40, 1)):
            m[0xE110:0xE180] = bytes(0x70)
            m[0xE110], m[0xE113], m[0xE114], m[0xE115] = 1, 0x9F, 0x50, dibujo
            m[0xE160], m[0xE163], m[0xE164], m[0xE168] = 1, y, 0x54, altura
            m[0xEA9C] = 1
            llama(g, 0x8496)
            self.assertEqual(m[0xE117] == 4, bool(cae), (altura, hex(dibujo)))

    def test_el_salto_libra_del_bajo_y_no_del_alto(self):
        """En lo mas alto, 16 puntos: 16 sobre el bajo y 9 sobre el alto. Hacen falta diez."""
        self.assertEqual(min(sum(v - 256 if v > 127 else v for v in F.desempaqueta(0x8C3C)[0][6:6 + n]) for n in range(19)), -16)
        g = arrancado()
        m = g.mem
        for altura, y, cae in ((0x10, 0x9F, 0), (9, 0x98, 1)):
            m[0xE110:0xE180] = bytes(0x70)
            m[0xE110], m[0xE113], m[0xE114], m[0xE117] = 1, 0x8F, 0x50, 2
            m[0xE160], m[0xE163], m[0xE164], m[0xE168] = 1, y, 0x50, altura
            m[0xEA9C] = 1
            llama(g, 0x8496)
            self.assertEqual(m[0xE117] == 4, bool(cae), altura)

    def test_los_mandos(self):
        """Con dos jugadores, quien pueda usar cada mando depende de con cual se dio el primer disparo desde que se encendio."""
        g = arrancado()
        m = g.mem

        def direccion(g):
            leidos.append(g.a)
            g.a, g.pc = 0, 0x94E4

        def disparo(g):
            g.a, g.pc = 0, 0x94F5
        g.avisos[0x94E1], g.avisos[0x94F2] = direccion, disparo
        for con, uno, dos in ((0xFF, [2, 1, 0], [2, 1, 0]), (0, [2, 1, 0], [2, 1, 0]), (1, [1, 0], [2, 1, 0]), (2, [1, 0], [2, 0])):
            for quien, espera in ((0, uno), (0xFF, dos)):
                leidos = []
                m[0xEA45], m[0xEA46], m[0xEA49] = 0xFF, quien, con
                llama(g, 0x94A8)
                self.assertEqual(leidos, espera, (con, quien))
        leidos = []
        m[0xEA45] = 0
        llama(g, 0x94A8)
        self.assertEqual(leidos, [2, 1, 0])

    def test_el_premio_borrado_fuera_de_sitio(self):
        """Al coger la seta se apunta el sitio 0 (o el 255, si juega el segundo), y la vez siguiente se borra ahi."""
        g = arrancado()
        m = g.mem
        for quien, base, sitio, casilla in ((0, 0, 0, 0x18E5), (0xFF, 0x4A0, 0xFF, 0x18C0)):
            f = 0xE170 + base
            m[0xEA46] = quien
            m[f:f + 16] = bytes((1, 60, 60, 0x64, 1, 2, 8, 4, 1)) + bytes(7)
            m[0xE11F + base] = 0
            llama(g, 0x8531)
            self.assertEqual((m[f + 7], m[f + 8]), (sitio, 0))
            llama(g, 0x9324, a=sitio)
            self.assertEqual(g.hl - 32, casilla)

    def test_los_puntos_de_un_plato(self):
        """Ponerlo, 100; cogerlo al caer, 200; tumbado del todo, 50."""
        g = Partida(espera=30)
        while not g.ha("pone"):
            g.cuadro_jugado()
        g.cuadros(4)
        self.assertEqual(g.puntos(), 100)
        a = next(0xE180 + 16 * i for i in range(7) if g.mem[0xE186 + 16 * i])
        self.assertIn(g.mem[a + 9], (6, 7, 8, 9, 10))
        self.assertEqual(g.mem[0xE124], 1)
        # solo dan 50 los dibujos quinto y sexto de cada color
        dan = [n for n in range(1, 19) if 0 < (F.B(0x8D26 + 4 * n)[0] & 15) < 9]
        self.assertEqual(dan, [5, 6, 11, 12, 17, 18])
        self.assertEqual([[p in (5, 6) for p in F.B(0x8D1A + 4 * k, 4)].count(True) for k in range(3)], [2, 0, 0])


if __name__ == "__main__":
    unittest.main()
