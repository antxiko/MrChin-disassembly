#!/usr/bin/env python3
"""Los formatos de los datos de Mr. Chin, leidos de la ROM con las mismas reglas que el juego. Aqui no se ejecuta nada."""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class ROM:
    b = open(os.path.join(RAIZ, "mrchin.rom"), "rb").read()


def B(a, n=1):
    return ROM.b[a - 0x8000:a - 0x8000 + n]


def W(a):
    return B(a)[0] | B(a + 1)[0] << 8


def desempaqueta(a, cambia=None):
    """La rutina de 0x937D. Un byte < 0x80 es un dato suelto, con el bit 7 de la ultima cuenta. 10nnnnnn v = v repetido n veces, y desde
    ahi el bit 7 va a cero; 11nnnnnn v = lo mismo con el bit 7 a uno. Con n = 0 solo cambia el bit; con n = 0x3F se acabo.
    cambia: bytes que el juego sobrescribe en la copia de RAM. Devuelve los datos y la direccion del byte final."""
    s, alto = bytearray(), 0
    cambia = cambia or {}

    def b(x):
        return cambia.get(x, B(x)[0])
    while True:
        v, n = b(a), 1
        if v & 0x80:
            n, alto = v & 0x3F, 0x80 if v & 0x40 else 0
            if n == 0x3F:
                return bytes(s), a
            if n == 0:
                a += 1
                continue
            a += 1
        s += bytes([b(a) | alto]) * n
        a += 1


# ------------------------------------------------------------------ dibujos
PRIMERA = 0x60                                               # la primera casilla propia
SPRITES = desempaqueta(0x9820)[0]
COLORES = desempaqueta(0x975F)[0]
CASILLAS = desempaqueta(0x950D)[0] + desempaqueta(0x96ED)[0] * 2


# ------------------------------------------------------------------ rondas
def ronda(n):
    """0x8206. Los huecos: cada cuantos cuadros, casilla del suelo y si hay premios; y cada cuanto se asoma el lanzador."""
    while n >= 10:
        n -= 7
    a = 0x8DC8 + 3 * (n - 1)
    d, f = desempaqueta(W(a))
    return dict(huecos=d[1] if d[0] else 0, suelo=B(f + 1)[0], premio=d[4] & 1 if d[0] else 0, lanzador=B(a + 2)[0])


# ------------------------------------------------------------------ textos: direccion, casillas, en pantalla, castellano, ingles
TEXTOS = [
    (0x8C76, 0, "MR. CHIN", "el nombre del juego, dibujado", "the name of the game, as a drawing"),
    (0x8CAC, 10, "© HAL 1984", "(C) HAL, 1984", "(C) HAL, 1984"),
    (0x8CB6, 9, None, "por T. Goto", "by T. Goto"),
    (0x8CBF, 10, None, "N. Yamamura", "N. Yamamura"),
    (0x8CCA, 9, None, "un jugador", "one player"),
    (0x8CD3, 9, None, "dos jugadores", "two players"),
    (0x8CE0, 3, None, "el récord", "the high score"),
    (0x8CE3, 3, None, "los puntos del primer jugador", "the first player's points"),
    (0x8CE6, 3, None, "los puntos del segundo", "the second player's points"),
    (0x8CE9, 5, None, "ronda", "round"),
    (0x8CEE, 6, None, "¡preparado!", "get ready"),
    (0x8CF4, 10, None, "fin de la partida", "game over"),
    (0x8CFE, 10, None, "primer jugador", "first player"),
    (0x8D08, 10, None, "segundo jugador", "second player"),
    (0x8D12, 8, None, "sin premio", "no bonus"),
    (0x8D15, 5, None, "premio (son las últimas letras del anterior)", "bonus (the last letters of the one above)"),
]


def texto(a, n, puesto=None):
    return puesto or " ".join(B(a, n).decode("ascii").split())


# ------------------------------------------------------------------ sonido
SONIDOS = 0x9BEE                                             # 15 de cinco bytes


def ficha(n):
    """donde esta la melodia y lo que mide."""
    a = SONIDOS + 5 * n
    return W(a), B(a + 3)[0]


def periodo(octava, nota):
    """0x9F3B; nota de 0 (do) a 11."""
    a = 0x9F8C + 18 * octava + 3 * (nota >> 1)
    x, y, z = B(a, 3)
    return (y & 15) << 8 | z if nota & 1 else (y >> 4) << 8 | x


def guion():
    """Las 72 parejas de la demostracion: que se pulsa y cuantos cuadros."""
    d = B(0x9D94, 144)
    return [(d[i], d[i + 1]) for i in range(0, 144, 2)]


if __name__ == "__main__":
    print(len(CASILLAS) // 8, "casillas", len(SPRITES) // 32, "sprites")
    for n in range(1, 18):
        print(n, ronda(n))
    print(sum(n for _, n in guion()), "cuadros de guion")
