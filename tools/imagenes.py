#!/usr/bin/env python3
"""Las pantallas fijas y las figuras, dibujadas desde la ROM con tools/formatos.py. El cartucho no se ejecuta.
Las letras son las de la BIOS del ordenador, que es de donde las coge el juego.

Uso: imagenes.py <carpeta>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
from cartucho_run import bios  # noqa: E402
from vdp import PALETA, Gif  # noqa: E402
from PIL import Image  # noqa: E402

_b = bios()
FUENTE = _b[_b[4] | _b[5] << 8:][:0x800] if _b else bytes(0x800)
NEGRO, AZUL, BLANCO = 1, 4, 15
DIBUJOS = bytearray(FUENTE)
DIBUJOS[8 * F.PRIMERA:8 * F.PRIMERA + len(F.CASILLAS)] = F.CASILLAS
COLORES = bytearray([0xE1] * 0x800)
COLORES[8 * F.PRIMERA:8 * F.PRIMERA + len(F.COLORES)] = F.COLORES


def casilla(im, x, y, n, zoom=1):
    for f in range(8):
        d, c = DIBUJOS[8 * n + f], COLORES[8 * n + f]
        for b in range(8):
            v = c >> 4 if d & (0x80 >> b) else c & 15
            im.paste(PALETA[v or NEGRO], (x + zoom * b, y + zoom * f, x + zoom * b + zoom, y + zoom * f + zoom))


def pinta(t):
    im = Image.new("RGB", (256, 192), PALETA[NEGRO])
    for i, n in enumerate(t):
        casilla(im, 8 * (i % 32), 8 * (i // 32), n)
    return im


def sprite(im, x, y, n, color, zoom=1):
    """x, y: donde empieza a verse. n, como en los atributos: de cuatro en cuatro."""
    d = F.SPRITES[8 * n:8 * n + 32]
    for i in range(32):
        for b in range(8):
            if d[i] & (0x80 >> b):
                px, py = x + zoom * (8 * (i // 16) + b), y + zoom * (i % 16)
                im.paste(PALETA[color], (px, py, px + zoom, py + zoom))


def jugador(im, x, y, dibujo, zoom=1, plato=0):
    """0x8F67: el de delante es blanco y el de detras, azul; el plato va 16 puntos mas arriba."""
    sprite(im, x, y, dibujo + 4, AZUL, zoom)
    sprite(im, x, y, dibujo, BLANCO, zoom)
    if plato:
        sprite(im, x, y - 16 * zoom, 0x78, plato, zoom)


def pon(t, datos, donde, ancho, alto):
    p = donde - 0x1800
    for f in range(alto):
        t[p + 32 * f:p + 32 * f + ancho] = datos[f * ancho:f * ancho + ancho]


def titulo():
    """0x8126 y 0x814D."""
    t = bytearray(768)
    p, a = F.W(0x8C53), 0x8C57
    while F.B(a)[0] != 1 or F.B(a, 3) == bytes((1, 0x81, 0)):
        if F.B(a)[0] == 1:
            break
        paso, n = F.B(a)[0] << 8 | F.B(a + 1)[0], F.B(a + 2)[0]
        for _ in range(n):
            t[p - 0x1800] = 0xA6
            p = p + paso & 0xFFFF
        a += 3
    for d, donde, ancho, alto in ((0x8C76, 0x18C7, 18, 3), (0x8CAC, 0x19A9, 10, 1), (0x8CB6, 0x19EE, 9, 1), (0x8CBF, 0x1A11, 10, 1),
                                  (0x8CC9, 0x1A6A, 10, 1), (0x8CD3, 0x1A8C, 9, 1)):
        pon(t, F.B(d, ancho * alto), donde, ancho, alto)
    return bytes(t)


def suelo(color):
    """0x8253: la ristra de un suelo, con la casilla de esta ronda."""
    return F.desempaqueta(0x8C64, {0x8C6F: color})[0]


def ronda(n, sin_arriba=False):
    """0x8206 y 0x828F: lo que se ve al empezar la ronda n, sin jugador ni marcadores de puntos."""
    t = bytearray(768)
    s = suelo(F.ronda(n)["suelo"])
    for k in range(1 if sin_arriba else 0, 3):
        t[0xE0 * (k + 1):0xE0 * (k + 1) + len(s)] = s
    d = F.desempaqueta(0x8BA0)[0]
    for i in range(7):                                                 # los siete de abajo
        pon(t, F.B(0x8D72, 12), d[16 * i + 3] << 8 | d[16 * i + 4], 2, 6)
    return t


def con_marcadores(t, n, puntos, vidas=3, record=None):
    pon(t, F.B(0x8CE3, 3) + ("%6d" % puntos).encode() if puntos else F.B(0x8CE3, 3) + b"    00", 0x1802, 9, 1)
    pon(t, F.B(0x8CE0, 3) + (("%6d" % (record or puntos)).encode() if record or puntos else b"    00"), 0x1816, 9, 1)
    pon(t, F.B(0x8CE9, 5) + b"\0" + (b"%2d" % n), 0x1AF6, 8, 1)
    pon(t, bytes([0x60]) * (vidas - 1), 0x1AE3, vidas - 1, 1)
    return t


def figura(a, ancho=2, alto=4, zoom=4, fondo=NEGRO):
    im = Image.new("RGB", (8 * ancho * zoom, 8 * alto * zoom), PALETA[fondo])
    for i, n in enumerate(F.B(a, ancho * alto)):
        casilla(im, 8 * zoom * (i % ancho), 8 * zoom * (i // ancho), n, zoom)
    return im


def gif(ruta, cuadros):
    g = Gif()
    for im, n in cuadros:
        g.pon(im, n)
    g.guarda(ruta)


def anda(z, dibujos, cuadros, plato=0):
    v = []
    for d in dibujos:
        q = Image.new("RGB", (20 * z, 28 * z), PALETA[NEGRO])
        jugador(q, 2 * z, 11 * z, d, z, plato)
        v.append((q, cuadros))
    return v


def main(d):
    d = d.rstrip("/") + "/"
    os.makedirs(d, exist_ok=True)
    pinta(titulo()).save(d + "titulo.png")
    for n in (1, 4, 7):
        im = pinta(con_marcadores(ronda(n), n, 0))
        jugador(im, 0x88, 0x9F + 1, 0)
        im.save(d + "ronda_%d.png" % n)
    z = 4
    T = F.B(0x9125, 14)
    gif(d + "anda.gif", anda(z, T[5:8], 2) * 6 + anda(z, T[2:5], 2) * 6)           # cada dos cuadros
    gif(d + "anda_plato.gif", anda(z, T[5:8], 2, 7) * 6 + anda(z, T[2:5], 2, 10) * 6)
    gif(d + "trepa.gif", anda(z, T[0:2], 4))
    gif(d + "gira.gif", anda(z, T[8:10], 10))
    for n, p in (("parado", 0x00), ("saluda", 0x08), ("salta", 0x48), ("agachado", 0x68), ("cae", 0x70)):
        anda(z, [p], 1)[0][0].save(d + n + ".png")
    # los platos: tres colores y tres maneras de girar (0x8D1A), una fila cada tres cuadros
    for k, n in enumerate(("cae_ya", "se_inclina", "firme")):
        v = []
        for paso in F.B(0x8D1A + 4 * k, 4):
            q = Image.new("RGB", (3 * 20 * z, 18 * z), PALETA[NEGRO])
            for c in range(3):
                for i, x in enumerate(F.B(0x8D26 + 4 * (paso + 6 * c), 4)):
                    casilla(q, (2 + 20 * c + 8 * (i % 2)) * z, (1 + 8 * (i // 2)) * z, x, z)
            v.append((q, 3))
        gif(d + "plato_%s.gif" % n, v * 4)
    q = Image.new("RGB", (6 * 19 * z, 34 * z), PALETA[NEGRO])                      # el lanzador: asomado, cuchillo y rueda, a cada lado
    for k in range(6):
        q.paste(figura(0x8D90 + 8 * k), ((1 + 19 * k) * z, z))
    q.save(d + "lanzador.png")
    v = []
    for p in T[10:14]:
        q = Image.new("RGB", (20 * z, 20 * z), PALETA[NEGRO])
        sprite(q, 2 * z, 2 * z, p, BLANCO, z)
        v.append((q, 2))
    gif(d + "rueda.gif", v)
    q = Image.new("RGB", (3 * 20 * z, 20 * z), PALETA[NEGRO])
    for k, (p, c) in enumerate(((0x7C, BLANCO), (0x80, BLANCO), (0x8C, 7))):
        sprite(q, (2 + 20 * k) * z, 2 * z, p, c, z)
    q.save(d + "cuchillo.png")
    q = Image.new("RGB", (5 * 12 * z, 12 * z), PALETA[NEGRO])
    for k, n in enumerate((0x67, 0x60, 0x62, 0x63, 0x64)):
        casilla(q, (2 + 12 * k) * z, 2 * z, n, z)
    q.save(d + "casillas.png")
    q = Image.new("RGB", (4 * 12 * z, 12 * z), PALETA[14])
    for k, n in enumerate((0x68, 0x69, 0x65, 0x66)):
        casilla(q, (2 + 12 * k) * z, 2 * z, n, z)
    q.save(d + "sin_uso.png")


if __name__ == "__main__":
    main(sys.argv[1])
