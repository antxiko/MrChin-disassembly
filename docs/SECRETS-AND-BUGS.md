# Secrets and bugs

## Letting plates fall scores points

Putting a plate up is worth 100. Letting it fall and catching it is worth 200, and then it has to go up again: another 100. **Every plate that falls and is caught is 300 points**, and it can be done over and over as long as none breaks. The one that falls goes back up in the colour it had.

## Dying winds the plates up

Coming back after a death, the 21 poles are gone over and no plate is left with less than some 38 seconds (`cuerda_a_todos`, 0x8996). If several are about to fall at once, losing one life saves them all.

## Six the same are worth three

The bonus looks for threes of the same colour. If one three is followed by another of the same colour, the game does not count it and stops looking at that row (0x8AAD). Seven plates of one colour give 1,000 points; three of one and three of another, 2,000. Checked with 30 rows on the running cartridge.

## The first button press shares out the controls

With two players, the game remembers **what the first button press since the computer was switched on came from** (0xEA49), even if it was in another game:

| The first press came from | Player one plays with | Player two plays with |
|---|---|---|
| the keyboard | anything | anything |
| joystick 1 | joystick 1 or keyboard | anything |
| joystick 2 | joystick 1 or keyboard | joystick 2 or keyboard |

So for each player to have only their own stick, the game has to be started with the second one (`lee_mandos`, 0x94A8). And since it is not cleared until power-off, if somebody starts a game with the keyboard, both sticks work for both players from then on.

## A mushroom erased in the wrong place

When the mushroom is taken the game has to note where the next one is, but at that moment it does not know and notes down whatever was in the register (`quita_premio`, 0x8583). One step later it erases in that wrong place. It does not show: with player one it is a bit of empty air on the top floor, and with player two, which runs off the end of the table, an empty tile at the edge.

## The score goes round

The score has six digits and the last one is always zero. After 999,990 it starts again without a word (0x93B3).

## Ten beeps

When switched on, the cartridge adds up its 8,192 bytes. The answer must be zero. If not, it beeps ten times (`pita`, 0x8028) and starts anyway. Checked by changing one byte.

## Left unused

![unused](imagenes/sin_uso.png)

- Four tiles: two blank ones (0x65 and 0x66) and the two halves of a shorter pole (0x68 and 0x69). No table names them. The poles on screen use the next two, which are full height.
- Five bytes at 0x8F48 that nothing reads.
- The last eight (0x9FF8). Seven are a repeated piece of the program, the same as at 0x9F78; probably what was left in memory when it was recorded. The eighth ought to go on matching and does not: it looks as if it was put there to make the sum come out at zero.
