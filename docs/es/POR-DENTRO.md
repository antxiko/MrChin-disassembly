# Por dentro

## Rehacer la ROM

La imagen no se distribuye. Con la tuya en la raíz como `mrchin.rom` (8.192 bytes, sha1 `b5d130a50f6939028702c1645426a29ec8ead6e5`):

    make comprueba    # el sha256 del volcado
    make              # trazado, listado, reensamblado byte a byte y comprobaciones
    make test         # las pruebas (necesitan PIL y una BIOS de MSX)
    make imagenes     # las imágenes de la web (lo mismo)
    make gif          # los GIF (lo mismo)
    make musica       # los MP3 (además, lameenc)
    make web          # las páginas, con Jekyll

`make verify` reensambla `src/mrchin.asm` con pasmo y lo compara con la ROM. `make sanity` comprueba lo que el reensamblado no ve: que ningún dato se lee como código y que no queda un byte sin asignar.

## Las cifras

| | |
|---|---|
| bytes de código | 4.960 |
| bytes de datos, con nombre | 3.232 |
| bytes sin identificar | 0 |
| instrucciones | 2.468 |
| instrucciones comentadas | 1.331 (53,9 %) |
| rutinas y etiquetas | 351 (ninguna por debajo del 10 %) |

El cartucho vive en 0x8000, no en 0x4000 como casi todos. A la BIOS la llama siempre por sus entradas oficiales.

## Un paso por cuadro

El bucle (`bucle`, 0x80A4) espera la interrupción y da un paso. Qué toca lo dicen unas variables, una dentro de otra: antes de la partida o en ella (0xEA40), y en qué punto va cada cosa (0xEA41 a 0xEA44). Con el número se elige una rutina de una tabla escrita **justo detrás de la llamada** (`elige`, 0x9434): la dirección de vuelta, en vez de servir para volver, es la de la tabla. Hay seis.

La espera también se hace sin esperar. `espera_reloj` (0x9365) resta uno a un contador y, si no ha llegado a cero, tira su dirección de vuelta: quien la llamó no sigue, y mañana será otro cuadro.

## La pantalla es el mapa

No hay mapa del escenario en la memoria. Para saber qué tiene delante, encima o debajo, el juego **lee las casillas de la propia pantalla**: seis detrás de Mr. Chin y seis detrás de cada cosa que se mueve (`lee_detras`, 0x92A2). El número de casilla lo dice todo:

| | |
|---|---|
| 0 | nada: un hueco |
| 0x61 | la tarima |
| 0x62, 0x63, 0x64 | suelo |
| 0x67 | la seta |
| 0x6A, 0x6B | un poste |
| 0x6D a 0x85 | el lanzador |
| 0xA9 a 0xD8 | un plato |

Leer la memoria de vídeo es lento, así que se reparte: un cuadro mira lo que toca a Mr. Chin y el siguiente, los choques (`juega`, 0x8318). También los 21 platos van por turnos, una fila en cada cuadro.

Y por eso mismo la partida a dos es sencilla: al morir se copia la pantalla a la RAM, y ahí está todo (`guarda_pantalla`, 0x8A32).

## Tres platos con un dibujo

Los platos son celestes, amarillos o morados. Las casillas del segundo y del tercer color no están en la ROM: al arrancar, el juego vuelve a leer dos veces **el final de la misma ristra**, desde 0x96ED, y las pone detrás (0x8041). Así se ahorra 113 bytes por color.

## La demostración

![la demostración](../imagenes/demo.gif)

*Los últimos veinte segundos. Aquí acaba con un cuchillo o una rueda, que son al azar.*

No es una grabación de la pantalla: son 72 parejas de bytes, qué se pulsa y durante cuántos cuadros (`guion`, 0x9D94), y el juego de siempre con esos mandos. Para que quepa el menú se borra el piso de arriba. El lanzador está quieto hasta el décimo plato (`demo_juega`, 0x81D4), y sale siempre por el mismo sitio.

## El azar

Sale del registro R del Z80, que cuenta instrucciones, mezclado con lo que hubiera en el acumulador y un byte cualquiera de la memoria (`azar`, 0x9406).

Elige entre siete postes con un número de 0 a 7: el 7 no vale y lo cambia por el 4 (`poste_al_azar`, 0x8953). El quinto poste sale el doble que los demás. Con los colores pasa igual: son cuatro números para tres, y el celeste sale el doble (0x83A3).

## La memoria

| dirección | qué hay |
|---|---|
| 0xE000 | avisa de que ha pasado un cuadro |
| 0xE00C, 0xE01A, 0xE028 | las tres voces |
| 0xE100 | el primer jugador: vidas, ronda y puntos, en ASCII |
| 0xE110 | Mr. Chin: sitio, dibujo, estado, mandos y plato |
| 0xE124 | cuántos platos hay puestos |
| 0xE130 | el lanzador |
| 0xE140, 0xE150, 0xE160 | el plato que cae, la rueda y el cuchillo |
| 0xE170 | los huecos y la seta |
| 0xE180 | los 21 postes, 16 bytes cada uno |
| 0xE2D0 | la pantalla guardada |
| 0xE5A0 | lo mismo, del segundo jugador |
| 0xEA40 | en qué paso va todo |
| 0xEA4C | el récord |
| 0xEAA2 | la copia de los sprites |

## Las herramientas

- `tools/z80trace.py` sigue el programa desde las entradas de `src/mrchin.entries`; `tools/mkasm.py` escribe el listado con las notas de `src/mrchin.notes`.
- `tools/cartucho_run.py` ejecuta el cartucho en un Z80 escrito en Python, con la BIOS de un MSX.
- `tools/formatos.py` lee los dibujos, las rondas y los textos sin ejecutar nada; `tests/test_juego.py` lo compara con el cartucho en marcha.
- `tools/partida.py` juega, `tools/escenas.py` graba los GIF, y `tools/imagenes.py` y `tools/sonidos.py` hacen las imágenes y los MP3.
