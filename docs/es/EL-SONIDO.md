# El sonido

Salen de ejecutar el motor del cartucho 60 veces por segundo y sintetizar lo que escribe en el PSG (`tools/sonidos.py`); no están grabados de un MSX.

| Música | |
|---|---|
| La partida, a una voz; se repite (0x9C39) | <audio controls src="../audio/partida.mp3"></audio> |
| La entrada, a dos voces (0x9C93) | <audio controls src="../audio/entrada.mp3"></audio> |
| Ronda hecha, a tres voces (0x9CFB) | <audio controls src="../audio/ronda.mp3"></audio> |
| GAME OVER, a dos voces (0x9CCA) | <audio controls src="../audio/final.mp3"></audio> |

| Efecto | |
|---|---|
| Poner un plato (0x9D41) | <audio controls src="../audio/plato.mp3"></audio> |
| El salto (0x9D5B) | <audio controls src="../audio/salto.mp3"></audio> |
| La rueda bota (0x9D49) | <audio controls src="../audio/bote.mp3"></audio> |
| Un plato se rompe (0x9D52) | <audio controls src="../audio/roto.mp3"></audio> |
| Un golpe (0x9D86) | <audio controls src="../audio/golpe.mp3"></audio> |
| Llega al suelo (0x9D6D) | <audio controls src="../audio/muerte.mp3"></audio> |
| Vida extra (0x9D7D) | <audio controls src="../audio/vida.mp3"></audio> |

La música de la partida son 64 notas de la misma duración, y solo usa cinco: mi, sol, la, si y re. Es una escala pentatónica, de cinco notas, y con ella están hechas también la de entrada y la del final.

Mr. Chin anda al compás en la entrada: se para y saluda cuando la melodía llega a ciertos bytes (`entra_compas`, 0x8B57).

## Cómo se escribe

El motor (`musica`, 0x9E24) lee un byte cada vez:

| Byte | Qué hace |
|---|---|
| 0x0n | la nota n, con la duración de siempre; 0 es silencio |
| 0x8n dd | la nota, con su propia duración |
| 0x1n dd dd | lo que dura la envolvente |
| 0x2n | la octava |
| 0x3n | el volumen |
| 0x4n | la forma de la envolvente |
| 0x5n | cuántos octavos de la duración suena la nota antes de cortarse |
| 0x6n dd | la duración de siempre |
| 0x7n | el volumen lo lleva la envolvente |
| 0x9n | vuelta al principio |

La música de la partida cabe en 90 bytes.
