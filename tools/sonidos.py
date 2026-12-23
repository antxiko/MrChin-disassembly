#!/usr/bin/env python3
"""Los once sonidos de Mr. Chin, sacados ejecutando su propio motor: 0x9000, 0x8FFB y 0x9005 para pedirlos y 0x9E24 sesenta
veces por segundo. Lo que escribe en el PSG va a tools/psg_sintesis.py.

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

A, B, C = 0x9000, 0x8FFB, 0x9005
SONIDOS = [("partida", [(0x9BEE, A)]), ("entrada", [(0x9BF3, A), (0x9BF8, B)]), ("ronda", [(0x9C07, A), (0x9C0C, B), (0x9C11, C)]),
           ("final", [(0x9BFD, A), (0x9C02, B)]), ("plato", [(0x9C16, B)]), ("salto", [(0x9C25, B)]), ("bote", [(0x9C1B, C)]),
           ("roto", [(0x9C20, C)]), ("golpe", [(0x9C34, B)]), ("muerte", [(0x9C2A, A)]), ("vida", [(0x9C2F, C)])]
VOCES = (0xE00C, 0xE01A, 0xE028)


def captura(voces, vueltas=1):
    """Las escrituras al PSG, cuadro a cuadro, hasta que callan todas las voces o la que se repite da las vueltas."""
    from cartucho_run import Cartucho
    g = Cartucho()
    g.cuadros(100)
    g.mem[0xE00A] = 1
    g.iff = False

    def llama(d):
        g.sp = 0xF000
        g._push(0xFFF0)
        g.pc = d
        while g.pc != 0xFFF0:
            g.paso()
            g.iff = False
    for ficha, voz in voces:
        g.hl = ficha
        llama(voz)
    out, otra = [], []
    g.avisos[0x9F35] = otra.append                                     # repite
    while True:
        g.psg_escr = []
        llama(0x9E24)
        if len(otra) >= vueltas:
            return out
        out.append(g.psg_escr)
        if all(g.mem[v + 3] == g.mem[v + 4] and not g.mem[v + 12] for v in VOCES):
            return out
        assert len(out) < 6000


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for n, v in SONIDOS:
        c = captura(v)
        assert not ps.sonido_mudo(c), n
        ps.a_mp3(ps.sintetiza(c + [[(8, 0), (9, 0), (10, 0)]] + [[]] * 12, 60, {7: 0xB8}), os.path.join(carpeta, n + ".mp3"))
        print(n, len(c), "cuadros, %.1f s" % (len(c) / 60))


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "docs/audio")
