#!/usr/bin/env python3
"""Los GIF: el cartucho ejecutado y jugado con las teclas (tools/partida.py). Donde se cambia algo en la memoria para que
una escena salga antes, lo dice la descripcion de la escena, y tambien la web.

Uso: escenas.py <carpeta> [escena ...]
"""
import os
import sys
from collections import deque

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from partida import Partida  # noqa: E402
from cartucho_run import Cartucho  # noqa: E402
from vdp import Gif  # noqa: E402

CADA = 3                                    # un fotograma cada tres cuadros: 20 por segundo


class Camara:
    """Guarda los ultimos fotogramas; al acabar escribe los que se pidan."""
    def __init__(self, tope=1200, cada=CADA):
        self.cada = cada
        self.t = deque(maxlen=tope // cada)
        self.n = 0

    def __call__(self, g):
        if self.n % self.cada == 0:
            self.t.append(g.foto(1))
        self.n += 1

    def guarda(self, ruta, quieto=0):
        gf = Gif()
        for im in self.t:
            gf.pon(im, self.cada)
        if quieto:
            gf.pon(self.t[-1], quieto)
        gf.guarda(ruta)
        print(os.path.basename(ruta), len(self.t), "fotogramas,", os.path.getsize(ruta) // 1024, "KB", flush=True)


def hasta(g, cam, que, tope=20000):
    for _ in range(tope):
        g.cuadro_jugado(cam)
        if que(g):
            return
    raise RuntimeError("no pasa")


def sigue(g, cam, n):
    for _ in range(n):
        g.cuadro_jugado(cam)


def titulo(d):
    g, cam = Cartucho(), Camara(5000)
    while g.mem[0xEA41] != 1:
        g.un_cuadro()
    while g.mem[0xEA41] != 2:
        g.un_cuadro()
        cam(g)
    for t in ("abajo", "arriba"):
        g.pulsa()
        g.cuadros(50, cam)
        g.pulsa(t)
        g.cuadros(9, cam)
    g.pulsa()
    g.cuadros(60, cam)
    cam.guarda(d + "titulo.gif")


def demo(d):
    """La demostracion, sin tocar nada: los ultimos veinte segundos."""
    g, cam = Cartucho(), Camara(1200)
    while not (g.mem[0xEA41] == 3 and g.mem[0xEA42] == 2):
        g.un_cuadro()
    n = 0
    while g.mem[0xEA41] == 3 and g.mem[0xEA42] == 2:
        g.un_cuadro()
        cam(g)
        n += 1
    print("demo", n, "cuadros, platos", g.mem[0xE124], "muerto", g.mem[0xE11F])
    cam.guarda(d + "demo.gif")


def entrada(d):
    cam = Camara(3000)
    g = Partida(espera=20)
    while not g.jugando():
        g.un_cuadro()
        cam(g)
    g.cuadros(20, cam)
    cam.guarda(d + "entrada.gif")


def platos(d):
    """Coge un plato, lo pone, coge otro y lo pone."""
    g, cam = Partida(espera=30), Camara(900)
    hasta(g, cam, lambda g: len(g.ha("pone")) == 2)
    sigue(g, cam, 90)
    cam.guarda(d + "platos.gif")


def sube(d):
    """El septimo plato, el poste que sube y el paso al piso del medio."""
    g, cam = Partida(espera=30), Camara(1100)
    hasta(g, None, lambda g: len(g.ha("pone")) == 6)
    hasta(g, cam, lambda g: g.piso() == 1 and g.j(7) == 0)
    sigue(g, cam, 30)
    cam.guarda(d + "sube.gif")


def _pasa(d, nombre, que, semillas, **k):
    """Juega hasta que pase que(g), y guarda lo de alrededor."""
    for s in semillas:
        g, cam = Partida(espera=s, **k), Camara(330)
        for _ in range(9000):
            g.cuadro_jugado(cam)
            if que(g):
                n = len(g.ha("golpe"))
                sigue(g, cam, 110)
                if len(g.ha("golpe")) == n:
                    print(nombre, "semilla", s, "cuadro", g.cuadro)
                    cam.guarda(d + nombre + ".gif")
                    return
            if g.ha("fin"):
                break
    raise RuntimeError(nombre)


def _cerca(g, k, margen=9):
    m = g.mem[g.base + k:g.base + k + 16]
    return m[0] and abs(m[4] - 32 * (m[6] >> 7) - g.j(4)) < margen and abs(m[3] - g.j(3)) < 30 and m


def salto(d):
    _pasa(d, "salto", lambda g: g.j(7) == 2 and _cerca(g, 0x50), range(30, 60))


def salta_cuchillo(d):
    _pasa(d, "salta_cuchillo", lambda g: g.j(7) == 2 and _cerca(g, 0x60) and _cerca(g, 0x60)[8] == 0x10, range(31, 60))


def agacha(d):
    _pasa(d, "agacha", lambda g: g.j(5) == 0x68 and _cerca(g, 0x60) and _cerca(g, 0x60)[8] == 9, range(32, 60))


def toca(d):
    visto = [0]

    def que(g):
        antes, visto[0] = visto[0], visto[0] + 1 if g.mem[g.base + 0x37] == 1 else 0      # cuantos cuadros lleva asomado
        return antes > 25 and g.sucesos and g.sucesos[-1] == (g.cuadro - 1, "toca")
    _pasa(d, "toca", que, range(33, 60))


def golpe(d):
    """Quieto hasta que le den."""
    g, cam = Partida(espera=34), Camara(500)
    while not g.ha("muerto"):
        g.pulsa()
        g.un_cuadro()
        cam(g)
    g.cuadros(100, cam)
    cam.guarda(d + "golpe.gif")


def _solo_uno(g, cam, bajo):
    """Pone dos platos y no vuelve a darles cuerda. bajo: espera debajo del primero que se vaya a caer."""
    hasta(g, None, lambda g: len(g.ha("pone")) == 2)
    while not g.ha("se cae"):
        p = {k: v for k, v in g.postes().items() if v["color"]}
        k = min(p, key=lambda k: p[k]["cuerda"])
        x = 24 + 32 * k[1] if bajo and p[k]["cuerda"] < 70 else 0x78        # en medio, lejos del lanzador
        t = ()
        if g.jugando():
            if g.j(7) == 1:
                t = ("abajo",)
            elif g.j(7) in (2, 3):
                t = g.antes
            elif abs(g.j(4) - x) > 3:
                t = g.esquiva("der" if x > g.j(4) else "izq")
            elif g.choca("quieto"):
                t = next(({"agacha": ("abajo",)}.get(q, tuple("espacio" if w == "salta" else w for w in q.split()))
                          for q in ("salta der", "salta izq", "agacha", "der", "izq") if not g.choca(q)), ())
            g.antes = t
        g.pulsa(*t)
        g.un_cuadro()
        cam(g)
        assert not g.ha("muerto")


def roto(d):
    """Un plato que se queda sin cuerda. Nada tocado: hay que esperar mas de un minuto."""
    for s in range(35, 50):
        g, cam = Partida(espera=s), Camara(560)
        try:
            _solo_uno(g, cam, False)
        except AssertionError:
            continue
        g.pulsa()
        g.cuadros(130, cam)
        if g.ha("roto"):
            print("roto semilla", s, g.sucesos[-4:])
            cam.guarda(d + "roto.gif")
            return


def caza(d):
    """Lo mismo, pero esperandolo debajo: 200 puntos."""
    for s in range(38, 50):
        g, cam = Partida(espera=s), Camara(560)
        try:
            _solo_uno(g, cam, True)
        except AssertionError:
            continue
        g.pulsa()
        g.cuadros(24, cam)
        if g.ha("caza") and not g.ha("golpe"):
            print("caza semilla", s, g.puntos())
            cam.guarda(d + "caza.gif")
            return


def hueco(d):
    """A mano: empieza en la ronda 4. En el piso del medio, va derecho a un hueco."""
    for s in range(37, 60):
        g, cam = Partida(espera=s, ronda=4), Camara(420)
        try:
            hasta(g, None, lambda g: g.piso() == 1 and g.j(7) == 0 or g.ha("fin"), 9000)
        except RuntimeError:
            continue
        if g.ha("fin"):
            continue
        x = g.j(4)
        while g.jugando() and not g.ha("hueco") and not g.j(15):
            v = [c for c in range(3, 29) if not g.vdp.vram[0x19E0 + c] and not g.vdp.vram[0x19E1 + c]]
            t = ("der" if v and 8 * v[0] > g.j(4) else "izq",) if g.j(7) in (0, 1) else ()
            g.pulsa(*t)
            g.un_cuadro()
            cam(g)
        n = len(g.ha("hueco"))
        g.pulsa()
        g.cuadros(130, cam)
        if n:
            print("hueco semilla", s, "desde", x)
            cam.guarda(d + "hueco.gif")
            return


def seta(d):
    """A mano: empieza en la ronda 7."""
    _pasa(d, "seta", lambda g: g.sucesos and g.sucesos[-1] == (g.cuadro - 1, "premio"), range(38, 60), ronda=7)


def ronda(d):
    """La ronda entera hasta el final, sin tocar nada; se guarda desde el ultimo plato."""
    for s in range(30, 60):
        g, cam = Partida(espera=s), Camara(1000)
        while not g.ha("ronda") and not g.ha("fin"):
            g.cuadro_jugado(cam if len(g.ha("pone")) >= 18 else None)
        if g.ha("fin"):
            print("ronda", s, "no", len(g.ha("pone")), flush=True)
            continue
        while g.mem[0xEA42] != 2:
            g.un_cuadro()
            cam(g)
        g.cuadros(60, cam)
        print("ronda semilla", s, "cuadro", g.cuadro, "trios", len(g.ha("trio")), "puntos", g.puntos(), flush=True)
        if not g.ha("trio"):
            continue
        cam.guarda(d + "ronda.gif")
        return


def dos(d):
    """Dos jugadores, los dos quietos: el turno pasa con cada vida, y al final GAME OVER."""
    g, cam = Partida(espera=39, jugadores=2), Camara(700)
    while not (g.mem[0xEA46] and g.mem[0xEA42] == 3):
        g.un_cuadro()
        cam(g)
    cam.guarda(d + "dos.gif")
    while not g.ha("fin"):
        g.un_cuadro()
    g.cuadros(60)
    print("dos: vidas", g.mem[0xE101], g.mem[0xE5A1])
    g.foto(1).save(d + "game_over.png")


TODAS = [titulo, demo, entrada, platos, sube, salto, salta_cuchillo, agacha, toca, golpe, roto, caza, hueco, seta, ronda, dos]

if __name__ == "__main__":
    dd = sys.argv[1].rstrip("/") + "/"
    os.makedirs(dd, exist_ok=True)
    for f in TODAS:
        if len(sys.argv) < 3 or f.__name__ in sys.argv[2:]:
            f(dd)
