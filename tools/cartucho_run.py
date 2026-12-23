#!/usr/bin/env python3
"""Mr. Chin ejecutado entero en un Z80 escrito en Python (tools/z80run.py), con los ciclos de tools/ciclos.py.

La ROM son 8 KB en 0x8000-0x9FFF. El bucle (0x80A4) da una vuelta por interrupcion. Hace falta la ROM de una BIOS de MSX1
(variable MSX_BIOS, o la de la carpeta de abajo), que se ejecuta instruccion a instruccion: de ella salen las letras.

Un cuadro: 262 lineas de 228 ciclos (59.736, 60 Hz) y una interrupcion.
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
sys.path.insert(0, AQUI)
from bios import Msx  # noqa: E402
from ciclos import ciclos  # noqa: E402

CICLOS_CUADRO = 228 * 262
TECLA = {"espacio": (8, 0), "izq": (8, 4), "arriba": (8, 5), "abajo": (8, 6), "der": (8, 7)}


def bios():
    """Los 16 KB de una BIOS de MSX1, o None."""
    f = "FERPECT/FERPECT MSX1/MSX MSX - Firmware/National Matsushita CF-3300 MSX BIOS + BASIC v1.0 (1984)(Matsushita Electric Industrial)(JP)[MSX1.rom].rom"
    for r in (os.environ.get("MSX_BIOS"), os.path.expanduser("~/Documents/" + f),
              os.path.join(RAIZ, "..", "..", "..", f)):                # el make de msys no pasa USERPROFILE
        if r and os.path.exists(r):
            with open(r, "rb") as f:
                return f.read()[:0x4000]
    return None


class Cartucho(Msx):
    def __init__(self, con_bios=True):
        with open(os.path.join(RAIZ, 'mrchin.rom'), 'rb') as f:
            super().__init__(f.read(), 0x8000)
        self.mem[0xFD9A:0xFFCA] = bytes([0xC9]) * (0xFFCA - 0xFD9A)      # los ganchos
        self.mem[0xFCC1:0xFCC9] = bytes(8)                              # ninguna ranura expandida
        self.mem[0x0006] = self.mem[0x0007] = 0x98
        self.mem[0xF3E0] = 0xE0
        # lo que el arranque de la BIOS deja en RAM: las tres rutinas de cambio de ranura y de donde salen las letras
        self.mem[0xF380:0xF39A] = bytes.fromhex("D3A85E1803D3A8737AD3A8C9D3A808CD98F308F1D3A808C9DDE9")
        self.mem[0xF91F:0xF922] = bytes([0x00, 0xBF, 0x1B])
        b = bios() if con_bios else None
        self.real = b is not None
        if self.real:
            self.mem[:0x4000] = b
        self.iff = True
        self.pend = False
        self.ciclos = self.total = 0
        self.cuadro = 0
        self.avisos = {}                                               # direccion -> funcion, antes de ejecutarla
        self.psg_escr = []                                             # lo escrito en el PSG en este cuadro
        self.psg_todo = []                                             # (ciclo, registro, valor): las esperas del juego no van por cuadros
        self.estado = 0
        self.ranuras = 0xD4                                            # BIOS, el cartucho en la 1 y RAM en la 3
        self._psg_reg = 0
        maq, escribe, lee = self.maq, self.maq.escribe, self.maq.lee

        def sale(p, v):
            p &= 0xFF
            if p == 0xA8:
                self.ranuras = v
            elif p == 0xA0:
                self._psg_reg = v & 15
            elif p == 0xA1 and self._psg_reg < 14:
                self.psg_escr.append((self._psg_reg, v))
                self.psg_todo.append((self.cuadro * CICLOS_CUADRO + self.ciclos, self._psg_reg, v))
            escribe(p, v)

        def entra(p):
            p &= 0xFF
            if p == 0x99:
                self.vdp.medio = None
                v, self.estado = self.estado, 0
                return v
            if p == 0xA8:
                return self.ranuras
            if p == 0xAA:
                return maq.fila
            return lee(p)
        maq.escribe, maq.lee = sale, entra
        self.sp = 0xF380
        self._push(0)
        self.pc = 0x8010

    def _escribir(self, d, v):
        d &= 0xFFFF
        if d >= 0xC000:
            self.mem[d] = v & 0xFF

    def _bios(self):
        pc = self.pc
        if pc == 0x0024:                                               # ENASLT
            self.pc = self._pop()
        elif pc == 0x0141:
            self.a = self.maq.teclado[self.a]
            self.pc = self._pop()
        elif pc == 0x00D5:                                             # GTSTCK: solo los cursores
            f = 0
            if self.a == 0:
                t = ~self.maq.teclado[8] >> 4
                f = {1: 7, 2: 1, 4: 5, 8: 3, 3: 8, 10: 2, 12: 4, 5: 6}.get(t & 15, 0)
            self.a = f
            self.pc = self._pop()
        elif pc == 0x00D8:
            self.a = 0
            self.pc = self._pop()
        else:
            super()._bios()
            if pc in (0x0047, 0x0050, 0x0053):
                self.iff = True

    def paso(self):
        pc = self.pc
        if pc < 0x4000 and not self.real:
            self._bios()
            return
        op = self.mem[pc]
        if op == 0xF3:
            self.iff = False
        elif op == 0xFB:
            self.iff = True
        if pc >= 0x4000:
            f = self.avisos.get(pc)
            if f:
                f(self)
        bc = self.bc
        self._una()
        if op == 0xED:                                                 # cada vuelta de ldir y otir son otros dos M1
            q = self.mem[(pc + 1) & 0xFFFF]
            if q in (0xB0, 0xB8):
                self.refresco = (self.refresco + 2 * (((bc - 1) & 0xFFFF))) & 0x7F
            elif q in (0xB3, 0xBB):
                self.refresco = (self.refresco + 2 * (((bc >> 8) - 1) & 0xFF)) & 0x7F
        self.ciclos += ciclos(self.mem, pc, self.pc, bc, self.bc)

    def interrumpe(self):
        self.iff = False
        self.refresco = (self.refresco + 1) & 0x7F
        self.estado = 0x80
        self._push(self.pc)
        if self.real:
            self.pc = 0x0038
            return
        af = self.a << 8 | self.f                                      # lo que apila la BIOS antes de H.KEYI
        for v in (self.hl, self.de, self.bc, af, self.hl_, self.de_, self.bc_, self.af_, self.iy, self.ix):
            self._push(v)
        self._push(0)
        self.pc = 0xFD9A

    def puede(self):
        """Detras de un ei, una instruccion mas; y nada si R#1 tiene el bit 5 a cero."""
        return self.iff and self.vdp.regs[1] & 0x20 and self.mem[(self.pc - 1) & 0xFFFF] != 0xFB

    def un_cuadro(self):
        self.psg_escr = []
        while self.ciclos < CICLOS_CUADRO:
            if self.pend and self.puede():                             # el aviso espera a que lo dejen entrar
                self.pend = False
                self.interrumpe()
            self.paso()
        self.ciclos -= CICLOS_CUADRO
        self.cuadro += 1
        self.pend = True

    def cuadros(self, n, cada=None):
        for _ in range(n):
            self.un_cuadro()
            if cada:
                cada(self)

    def pulsa(self, *teclas):
        self.maq.teclado[:] = bytes([0xFF]) * 12
        for t in teclas:
            f, b = TECLA[t]
            self.maq.teclado[f] &= ~(1 << b) & 0xFF

    def foto(self, escala=1):
        import vdp
        return vdp.imagen(bytes(self.vdp.vram), bytes(self.vdp.regs), escala)


if __name__ == "__main__":
    g = Cartucho()
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 60
    g.cuadros(n)
    g.foto(2).save(sys.argv[2] if len(sys.argv) > 2 else "work/cuadro.png")
    print("cuadro", g.cuadro, "pc %04X" % g.pc, "regs", bytes(g.vdp.regs).hex(" "), "BIOS" if g.real else "")
