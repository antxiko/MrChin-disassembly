# Mr. Chin - commented disassembly

*(También [en español](README.es.md).)*

The commented disassembly of **Mr. Chin** (HAL Laboratory, 1984) for the MSX, an 8 KB cartridge.

- **100 %** of the binary explained: 4,960 bytes of code and 3,232 of named data; not one byte unassigned.
- **53.9 %** of the instructions commented, 351 routines and labels.
- The listing reassembles into the dump **byte for byte** (`make verify`).
- How long each plate lasts, the points, the nine rounds and everything that gets thrown: [THE GAME](docs/THE-GAME.md), [THE CHARACTERS](docs/THE-CHARACTERS.md).
- Why it pays to let a plate fall, the controls that depend on the first press and other finds are in [SECRETS AND BUGS](docs/SECRETS-AND-BUGS.md).
- Every picture and sound comes from reading the ROM or running it on a Z80 written in Python.

The site: <https://antxiko.github.io/MrChin-disassembly/>
(in Spanish: <https://antxiko.github.io/MrChin-disassembly/es/>).

## Rebuilding it

The ROM image is not distributed. Put yours in the root as `mrchin.rom` (sha1 `b5d130a5...`) and run `make`. The details are in [UNDER THE HOOD](docs/UNDER-THE-HOOD.md).

## Legal

The game belongs to HAL Laboratory and its rights holders. The licence in `LICENSE` covers only the tools, comments, analysis and documentation here. See [LEGAL-NOTICE.md](LEGAL-NOTICE.md).
