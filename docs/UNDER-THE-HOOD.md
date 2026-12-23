# Under the hood

## Rebuilding the ROM

The image is not distributed. With yours in the root as `mrchin.rom` (8,192 bytes, sha1 `b5d130a50f6939028702c1645426a29ec8ead6e5`):

    make comprueba    # the sha256 of the dump
    make              # trace, listing, byte-for-byte reassembly and checks
    make test         # the tests (they need PIL and an MSX BIOS)
    make imagenes     # the pictures on this site (same)
    make gif          # the GIFs (same)
    make musica       # the MP3s (lameenc as well)
    make web          # the pages, with Jekyll

`make verify` reassembles `src/mrchin.asm` with pasmo and compares it with the ROM. `make sanity` checks what reassembling cannot see: that no data is read as code and that no byte is left unassigned.

## The figures

| | |
|---|---|
| bytes of code | 4,960 |
| bytes of data, named | 3,232 |
| unidentified bytes | 0 |
| instructions | 2,468 |
| commented instructions | 1,331 (53.9%) |
| routines and labels | 351 (none below 10%) |

The cartridge lives at 0x8000, not at 0x4000 like almost all of them. It always calls the BIOS through its official entries.

## One step per frame

The loop (`bucle`, 0x80A4) waits for the interrupt and takes one step. What to do is held in a few variables, one inside another: before the game or in it (0xEA40), and how far along each thing is (0xEA41 to 0xEA44). The number picks a routine from a table written **right behind the call** (`elige`, 0x9434): the return address, instead of being used to return, is the address of the table. There are six.

Waiting is done without waiting, too. `espera_reloj` (0x9365) takes one off a counter and, if it is not yet zero, throws its return address away: whoever called it goes no further, and tomorrow is another frame.

## The screen is the map

There is no map of the stage in memory. To know what is in front, above or below, the game **reads the tiles of the screen itself**: six behind Mr. Chin and six behind each thing that moves (`lee_detras`, 0x92A2). The tile number says it all:

| | |
|---|---|
| 0 | nothing: a hole |
| 0x61 | the stand |
| 0x62, 0x63, 0x64 | floor |
| 0x67 | the mushroom |
| 0x6A, 0x6B | a pole |
| 0x6D to 0x85 | the thrower |
| 0xA9 to 0xD8 | a plate |

Reading video memory is slow, so it is shared out: one frame looks at what Mr. Chin is touching and the next one at the collisions (`juega`, 0x8318). The 21 plates take turns as well, one row per frame.

And that is what makes the two-player game simple: on dying, the screen is copied to RAM, and everything is in it (`guarda_pantalla`, 0x8A32).

## Three plates from one drawing

Plates are light blue, yellow or purple. The tiles of the second and third colour are not in the ROM: at start-up the game reads **the end of the same stream** twice more, from 0x96ED, and puts it behind (0x8041). That saves 113 bytes per colour.

## The demonstration

![the demonstration](imagenes/demo.gif)

*The last twenty seconds. Here it ends with something thrown, and that is random.*

It is not a recording of the screen: it is 72 pairs of bytes, what is pressed and for how many frames (`guion`, 0x9D94), and the usual game with those controls. The top floor is erased to make room for the menu. The thrower keeps still until the tenth plate (`demo_juega`, 0x81D4), and always comes out at the same place.

## Chance

It comes from the Z80's R register, which counts instructions, mixed with whatever was in the accumulator and any old byte of memory (`azar`, 0x9406).

It picks one of seven poles with a number from 0 to 7: 7 is no good and is changed to 4 (`poste_al_azar`, 0x8953). The fifth pole comes up twice as often as the others. The same goes for colours: four numbers for three of them, and light blue comes up twice as often (0x83A3).

## The memory

| address | what is there |
|---|---|
| 0xE000 | says that a frame has gone by |
| 0xE00C, 0xE01A, 0xE028 | the three voices |
| 0xE100 | player one: lives, round and points, in ASCII |
| 0xE110 | Mr. Chin: place, drawing, state, controls and plate |
| 0xE124 | how many plates are up |
| 0xE130 | the thrower |
| 0xE140, 0xE150, 0xE160 | the falling plate, the wheel and the knife |
| 0xE170 | the holes and the mushroom |
| 0xE180 | the 21 poles, 16 bytes each |
| 0xE2D0 | the saved screen |
| 0xE5A0 | the same, for player two |
| 0xEA40 | how far along everything is |
| 0xEA4C | the high score |
| 0xEAA2 | the copy of the sprites |

## The tools

- `tools/z80trace.py` follows the program from the entries in `src/mrchin.entries`; `tools/mkasm.py` writes the listing with the notes in `src/mrchin.notes`.
- `tools/cartucho_run.py` runs the cartridge on a Z80 written in Python, with an MSX BIOS.
- `tools/formatos.py` reads the drawings, the rounds and the texts without running anything; `tests/test_juego.py` compares it with the running cartridge.
- `tools/partida.py` plays, `tools/escenas.py` records the GIFs, and `tools/imagenes.py` and `tools/sonidos.py` make the pictures and the MP3s.
