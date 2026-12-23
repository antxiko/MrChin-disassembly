# Mr. Chin - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Mr. Chin** (HAL Laboratory, 1984) para MSX, un cartucho de 8 KB.

- **100 %** del binario explicado: 4.960 bytes de código y 3.232 de datos con nombre; ni un byte sin asignar.
- **53,9 %** de las instrucciones comentadas, 351 rutinas y etiquetas.
- El listado reensambla en el volcado **byte a byte** (`make verify`).
- Cuánto aguanta cada plato, los puntos, las nueve rondas y todo lo que tiran: [LA PARTIDA](docs/es/LA-PARTIDA.md), [LOS PERSONAJES](docs/es/LOS-PERSONAJES.md).
- Por qué compensa dejar caer un plato, los mandos que dependen del primer disparo y otros hallazgos están en [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md).
- Cada imagen y cada sonido sale de leer la ROM o de ejecutarla en un Z80 escrito en Python.

La web: <https://antxiko.github.io/MrChin-disassembly/es/>
(en inglés: <https://antxiko.github.io/MrChin-disassembly/>).

## Rehacerlo

La imagen de la ROM no se distribuye. Pon la tuya en la raíz como `mrchin.rom` (sha1 `b5d130a5...`) y ejecuta `make`. Los detalles están en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de HAL Laboratory y de sus titulares. La licencia de `LICENSE` cubre solo las herramientas, los comentarios, el análisis y la documentación. Lee [AVISO-LEGAL.md](AVISO-LEGAL.md).
