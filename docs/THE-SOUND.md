# The sound

They come from running the cartridge's own engine 60 times a second and synthesising what it writes to the PSG (`tools/sonidos.py`); they are not recorded from an MSX.

| Music | |
|---|---|
| The game, one voice; it loops (0x9C39) | <audio controls src="audio/partida.mp3"></audio> |
| The entrance, two voices (0x9C93) | <audio controls src="audio/entrada.mp3"></audio> |
| Round done, three voices (0x9CFB) | <audio controls src="audio/ronda.mp3"></audio> |
| GAME OVER, two voices (0x9CCA) | <audio controls src="audio/final.mp3"></audio> |

| Effect | |
|---|---|
| Putting a plate up (0x9D41) | <audio controls src="audio/plato.mp3"></audio> |
| The jump (0x9D5B) | <audio controls src="audio/salto.mp3"></audio> |
| The wheel bounces (0x9D49) | <audio controls src="audio/bote.mp3"></audio> |
| A plate breaks (0x9D52) | <audio controls src="audio/roto.mp3"></audio> |
| A hit (0x9D86) | <audio controls src="audio/golpe.mp3"></audio> |
| He reaches the floor (0x9D6D) | <audio controls src="audio/muerte.mp3"></audio> |
| Extra life (0x9D7D) | <audio controls src="audio/vida.mp3"></audio> |

The music of the game is 64 notes of the same length, and it only uses five: E, G, A, B and D. That is a pentatonic scale, and the entrance and the final tune are made with it too.

Mr. Chin keeps time with the entrance tune: he stops and bows when it reaches certain bytes (`entra_compas`, 0x8B57).

## How it is written

The engine (`musica`, 0x9E24) reads one byte at a time:

| Byte | What it does |
|---|---|
| 0x0n | note n, with the usual length; 0 is a rest |
| 0x8n dd | the note, with its own length |
| 0x1n dd dd | how long the envelope lasts |
| 0x2n | the octave |
| 0x3n | the volume |
| 0x4n | the shape of the envelope |
| 0x5n | how many eighths of its length the note sounds before being cut |
| 0x6n dd | the usual length |
| 0x7n | the envelope drives the volume |
| 0x9n | back to the start |

The music of the game fits in 90 bytes.
