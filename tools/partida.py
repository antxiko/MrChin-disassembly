#!/usr/bin/env python3
"""Un jugador que sigue las reglas del listado, para grabar partidas de verdad con las teclas. Mira en la memoria donde esta cada cosa.

De donde sale cada regla:
  0x8389   el plato se coge al pisar la tarima de un extremo, y solo si no lleva otro
  0x88BA   arriba, delante de un poste, se agarra; 0x88EA: arriba del todo deja el plato, o hace girar el que haya (0x88E7)
  0x842D   al pisar un poste que atraviesa el suelo, se agarra solo; 0x8888: se suelta con izquierda o derecha, a la altura de un piso
  0x8852   el salto: 18 pasos de dos cuadros, 16 puntos de alto y 32 de largo
  0x9214   un choque es estar a menos de diez puntos en las dos direcciones; 0x8500: el cuchillo alto pasa por encima si se agacha
  0x83FA   tocar al lanzador con la cabeza lo esconde
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
from cartucho_run import Cartucho  # noqa: E402

SUELO = (0x9F, 0x67, 0x2F)
ARCO = [v - 256 if v > 127 else v for v in F.desempaqueta(0x8C3C)[0][6:24]]
SUCESOS = {0x8902: "pone", 0x84BB: "caza", 0x84D1: "roto", 0x850A: "golpe", 0x8450: "hueco", 0x83D6: "premio", 0x8403: "toca", 0x89CA: "vida",
           0x8AF2: "trio", 0x896B: "ronda", 0x8612: "se cae", 0x88DF: "cincuenta", 0x8941: "sube", 0x8934: "sube", 0x841E: "muerto",
           0x8785: "cuchillo", 0x87AF: "rueda", 0x8A84: "fin", 0x88E7: "gira"}


class Partida(Cartucho):
    def __init__(self, espera=30, jugadores=1, ronda=1, cada=None):
        super().__init__()
        self.sucesos = []
        for d, t in SUCESOS.items():
            self.avisos[d] = lambda g, t=t: g.sucesos.append((g.cuadro, t))
        while self.mem[0xEA41] != 2:
            self.un_cuadro()
        self.cuadros(espera)
        for _ in range(jugadores - 1):
            self.toca("abajo")
        self.toca("espacio", cada=cada)
        self.lado = 1
        if ronda > 1:                                                  # a mano, antes de que se prepare: lo dice la web
            self.mem[0xE102], self.mem[0xE103:0xE105] = ronda, b"%02d" % ronda
            self.mem[0xEA42] = 0

    def toca(self, *t, cada=None):
        for x in (t, ()):
            self.pulsa(*x)
            for _ in range(5):
                self.un_cuadro()
                if cada:
                    cada(self)

    # ------------------------------------------------------------- lo que hay en la memoria
    @property
    def base(self):
        return 0xE100 + (0x4A0 if self.mem[0xEA46] else 0)

    def j(self, n):
        return self.mem[self.base + 0x10 + n]

    def jugando(self):
        return self.mem[0xEA40] == 1 and self.mem[0xEA42] == 5

    def ronda(self):
        return self.mem[self.base + 2]

    def vidas(self):
        return self.mem[self.base + 1]

    def puntos(self):
        return int(bytes(self.mem[self.base + 5:self.base + 11]).decode("ascii"))

    def ha(self, que):
        return [s for s in self.sucesos if s[1] == que]

    def poste(self, f, i):
        a = self.base + 0x80 + 0x70 * f + 16 * i
        r = self.mem[a:a + 16]
        return dict(hay=r[0] and r[7], color=r[6], cuerda=r[9] << 8 | r[10], estado=r[7])

    def postes(self):
        return {(f, i): self.poste(f, i) for f in range(3) for i in range(7)}

    def enlace(self, f):
        """La columna del poste que une el piso f con el de encima: el que falta en la fila."""
        for i in range(7):
            if not self.mem[self.base + 0x80 + 0x70 * f + 16 * i]:
                return i
        return None

    def piso(self):
        y = self.j(3)
        return 0 if y >= 0x88 else 1 if y >= 0x50 else 2

    def peligros(self, n=48):
        """Donde estaran la rueda, el cuchillo y el plato que cae en los n cuadros siguientes: listas de (y, x, alto?)."""
        v = []
        for k in (0x40, 0x50, 0x60):
            m = self.mem[self.base + k:self.base + k + 16]
            if not m[0]:
                continue
            y, x, d = m[3], m[4] - 32 * (m[6] >> 7), 1 if m[0xB] & 1 else -1
            if k == 0x40:
                if self.j(12):                                         # sin plato, se caza
                    v.append([(y + 4 * t, x, False) for t in range(n)])
                continue
            if k == 0x60:
                v.append([(y, x + 2 * d * t, m[8] == 9) for t in range(n)])
                continue
            e, p, r = m[7], m[9], []
            for t in range(n):                                         # 0x921F y 0x8456: rueda, cae y bota
                r.append((y, x, False))
                if e == 0:
                    x += d
                    f = self.piso_de(y)
                    if f and self.enlace(f - 1) is not None and abs(x - 24 - 32 * self.enlace(f - 1)) < 2 or t % 8 == 0 and self.vacio(y, x):
                        e = 1
                elif e == 1:
                    y += 4
                    if y in SUELO or y - 1 in SUELO or y - 2 in SUELO or y - 3 in SUELO:
                        y = SUELO[self.piso_de(y)]
                        e, p = 2, 0
                elif t % 2:
                    y += ARCO[min(p, 17)]
                    x += 2 * d
                    p += 1
                    if p >= 18:
                        e = 0
            v.append(r)
        return v

    def vacio(self, y, x):
        f = {0x9F: 22, 0x67: 15, 0x2F: 8}.get(y)
        c = (x + 4) >> 3
        v = self.vdp.vram
        return f is not None and 1 <= c <= 29 and not v[0x1800 + 32 * f + c] and not v[0x1801 + 32 * f + c]

    def choca(self, que, cuadros=44):
        """Que pasa si hace que: 'der', 'izq', 'quieto', 'agacha', 'arriba', 'abajo', 'salta der', 'salta izq'."""
        y, x = self.j(3), self.j(4)
        d = 2 if "der" in que else -2 if "izq" in que else 0
        pel = self.peligros(cuadros)
        sube = {"arriba": -0.5, "abajo": 0.67}.get(que, 0)
        for t in range(cuadros):
            p = t // 2
            yy, xx = y + sube * t, x + d * p
            if "salta" in que:
                if p < 18:
                    yy = y + sum(ARCO[:p + 1])
                else:
                    xx = x + d * 17
            xx = min(0xE8, max(8, xx))
            for r in pel:
                hy, hx, alto = r[t]
                if alto and que == "agacha":
                    continue
                if abs(hy - yy) < 11 and abs(hx - xx) < 12:
                    return True
            if "salta" not in que and d and self.hueco(xx):
                return True
        if "salta" in que and self.hueco(x + d * 17):
            return True
        return False

    def hueco(self, x):
        """Las dos casillas de debajo, vacias. Los huecos se mueven: un margen a cada lado."""
        f = {0x9F: 22, 0x67: 15, 0x2F: 8}.get(self.j(3) + (4 if self.j(13) == 1 else 0))
        if f is None:
            return False
        v = self.vdp.vram
        for e in (x - 4, x, x + 4):
            c = (e >> 3) + (1 if e & 7 >= 4 else 0)
            if 1 <= c <= 29 and v[0x1800 + 32 * f + c] == 0 and v[0x1800 + 32 * f + c + 1] == 0:
                return True
        return False

    # ------------------------------------------------------------- que hacer
    def objetivo(self):
        """(piso, columna) de un poste, o (piso, 'tarima')."""
        p = self.postes()
        mal = [(v["cuerda"], k) for k, v in p.items() if v["hay"] and v["color"] and v["estado"] == 1 and v["cuerda"] < 0x240]
        if mal and not self.sin_cuerda:
            return min(mal)[1]
        libres = [k for k, v in p.items() if v["hay"] and not v["color"]]
        if not libres:
            return None
        f = min(k[0] for k in libres)
        x = self.j(4)
        if not self.j(12):
            return f, "tarima"
        lib = [k for k in libres if k[0] == f]
        if self.colores:                                              # tres iguales seguidos: 0x8A8F
            c = self.j(12)
            q = [k for k in lib if self.colores[k[1]] == c]
            lib = q or lib
        return min(lib, key=lambda k: abs(24 + 32 * k[1] - x))

    def seta(self):
        """La x del premio, si esta en su piso y le da tiempo a llegar."""
        b = self.base + 0x70
        f = self.piso()
        n = 32 * (21, 14, 7)[f] + 0x1800
        for c in range(3, 29):
            if self.vdp.vram[n + c] == 0x67 and abs(8 * c - self.j(4)) < self.mem[b + 2] + 8:
                return 8 * c
        return None

    sin_cuerda = False
    colores = None

    def decide(self):
        """Las teclas de este cuadro."""
        e = self.j(7)
        if e >= 2:
            return self.antes if e in (2, 3) else ()
        o = self.quiere if self.quiere else self.objetivo()
        h = self.seta()
        if e == 0 and h is not None:
            return self.esquiva("der" if h > self.j(4) else "izq")
        if o is None:
            return ()
        f, c = o
        y, x = self.j(3), self.j(4)
        if e == 1:                                                     # en un poste
            i = (x - 24) // 32
            q = self.en_poste(f, c, i, x, y)
            if q in (("arriba",), ("abajo",)) and self.choca(q[0]):
                for r in (("abajo", "arriba")[q[0] == "abajo"], "quieto"):
                    if not self.choca(r):
                        return (r,) if r != "quieto" else ()
            return q
        aqui = self.piso()
        if aqui != f:
            k = self.enlace(min(aqui, f)) if abs(aqui - f) == 1 else self.enlace(0 if aqui == 0 else 1)
            meta = 24 + 32 * k
        elif c == "tarima":
            if x < 0x18:
                self.lado = -1
            elif x > 0xD8:
                self.lado = 1
            else:
                self.lado = self.lado if getattr(self, "fijo", None) == (f, self.j(0x14)) else (1 if x > 0x80 else -1)
                self.fijo = (f, self.j(0x14))
            meta = 0xE8 if self.lado > 0 else 8
            m = self.mem[self.base + 0x30:self.base + 0x40]            # el lanzador, asomado ahi mismo: o llega a tocarlo o espera lejos
            if m[7] == 1 and (m[3] - 0x18, (m[4] & 31) < 16) == ({0: 2, 1: 1, 2: 0}[f], self.lado < 0):
                lejos = abs(x - (0xD8 if self.lado > 0 else 0x14))
                if m[2] < lejos + 4 and lejos < 70:
                    return self.esquiva("izq" if self.lado > 0 else "der")
        else:
            meta = 24 + 32 * c
        if abs(x - meta) < 3 and (c != "tarima" or aqui < f) and not self.choca("quieto", 16):
            return ("arriba",)
        return self.esquiva("der" if meta > x else "izq")

    def en_poste(self, f, c, i, x, y):
        if (f, i) == (f, c):                                       # es el suyo, o el que sube hasta el
            return ("arriba",) if not self.hecho(f, c) else self.baja(f, i, y)
        ya = next((k for k in (0, 1, 2) if SUELO[k] - 8 <= y <= SUELO[k]), None)
        sube = self.enlace(0) == i and f > 0 and y > SUELO[1] or self.enlace(1) == i and f == 2 and y > SUELO[2]
        if ya == f:
            return self.esquiva("der" if (c == "tarima" and self.lado > 0) or (c != "tarima" and 24 + 32 * c > x) else "izq")
        if sube and not (self.enlace(1) != i and ya == 1):
            return ("arriba",)
        if ya == 1 and f == 2:                                     # al piso del medio, camino del otro enlace
            return self.esquiva("der" if self.enlace(1) > i else "izq")
        if ya == 0:
            k = self.enlace(0)
            return self.esquiva("der" if k > i else "izq")
        return ("abajo",)

    @staticmethod
    def piso_de(y):
        return 0 if y >= 0x88 else 1 if y >= 0x50 else 2

    def hecho(self, f, c):
        v = self.poste(f, c)
        return v["color"] and v["cuerda"] >= 0x680

    def baja(self, f, i, y):
        return ("abajo",)

    def esquiva(self, d):
        """d: 'der' o 'izq'. Lo que quiere hacer si no choca; si no, saltar, agacharse o esperar."""
        o = "izq" if d == "der" else "der"
        for q in (d, "salta " + d, "agacha", "salta " + o, "quieto", o):
            if not self.choca(q):
                return {"agacha": ("abajo",), "quieto": ()}.get(q) if q in ("agacha", "quieto") else tuple(
                    ("espacio" if p == "salta" else p) for p in q.split())
        return (d,)

    antes = ()
    quiere = None

    def cuadro_jugado(self, cada=None):
        t = ()
        if self.jugando() and not self.j(15):
            t = self.decide()
            self.antes = t
        self.pulsa(*t)
        self.un_cuadro()
        if cada:
            cada(self)


if __name__ == "__main__":
    g = Partida(int(sys.argv[1]) if len(sys.argv) > 1 else 30)
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 6000
    k = 0
    while g.cuadro < n and not g.ha("fin"):
        g.cuadro_jugado()
        for s in g.sucesos[k:]:
            if s[1] not in ("gira", "cuchillo", "rueda"):
                print(s, "ronda", g.ronda(), "vidas", g.vidas(), "puntos", bytes(g.mem[g.base + 5:g.base + 11]).decode(), "en", g.j(3), g.j(4))
        k = len(g.sucesos)
    g.foto(2).save("work/partida.png")
