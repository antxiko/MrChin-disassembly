# The game

Mr. Chin spins plates on top of poles. He has to get **19 spinning at once**, on three floors, while somebody leans out from the sides and throws things at him.

![the title](imagenes/titulo.gif)

*The title screen, from the moment the border starts. After eight and a half seconds with nothing pressed, the demonstration comes on.*

![the entrance](imagenes/entrada.gif)

*Every round starts like this: he walks in and bows when the tune ends.*

## The controls

| | |
|---|---|
| Walk | left and right |
| Grab a pole and climb; at the very top, leave the plate or spin it | up |
| Climb down; on the floor, crouch | down |
| Jump | space or the button |

Left or right lets go of the pole, but only level with a floor (`deja_poste`, 0x8888). And walking over a pole that comes up through the floor makes him grab it (`mira_poste`, 0x842D).

## Putting a plate up

![two plates](imagenes/platos.gif)

*He takes a plate, puts it up, goes back for another and puts that up.*

1. Plates come from the light blue stands at both ends: step on one and the plate is on his head (`mira_tarima`, 0x8386). Its colour is one of three, at random.
2. He climbs an empty pole to the end. When he gets there he leaves the plate and spins it.
3. And back for another.

## Up to the next floor

![the pole that rises](imagenes/sube.gif)

*The seventh plate. One of the poles in the row goes up with its plate, and that is the way to the next floor.*

There are seven poles at the bottom. With all seven filled, **one at random grows up to the middle floor**, where another six appear. The same happens with those six (`sube_uno`, 0x8945). The final count is six at the bottom, six in the middle and seven at the top: the 19.

At the moment a pole starts rising, another plate at random in the same row is left half wound.

## Plates run down

![steady](imagenes/plato_firme.gif) ![tilting](imagenes/plato_se_inclina.gif) ![about to fall](imagenes/plato_cae_ya.gif)

*Steady, tilting and about to fall.*

Each plate has its own countdown (`gasta_cuerda`, 0x85AC). Freshly spun it lasts **between 90 and 140 seconds**, at random. With 64 left it starts to tilt, and with 25 left it is about to fall. He has to climb again and give it another spin.

![a broken plate](imagenes/roto.gif)

*A plate nobody looks after. Nothing touched in memory: it was a matter of waiting.*

**A broken plate costs a life.** But it can be caught in the air, if there is not another one on his head:

![he catches it](imagenes/caza.gif)

*Caught: 200 points. Now it has to go back up.*

If he is carrying one, it breaks on top of him and he goes down as well. Plates fall one at a time: while one is falling, the others wait (`plato_cae`, 0x8603).

## The points

| | |
|---|---|
| Putting a plate up | 100 |
| Catching one as it falls | 200 |
| Saving one that was about to fall, if it is caught just when it is lying right over | 50 |
| Taking the mushroom | 500 |
| Three plates in a row of the same colour, at the end of the round | 1,000 |

One more life at 20,000 points. Only one per game (`cuenta_puntos`, 0x89AF).

## The end of the round

![the round done](imagenes/ronda.gif)

*The last plate and the bonus.*

The poles on each floor are looked at from left to right. **Every three plates in a row of the same colour are worth 1,000 points** (`premio`, 0x8A8F). At most, two threes per floor: 6,000. There is no way to choose the colour of the next plate, but there is a choice of where to put it.

## The rounds

![1 to 3](imagenes/ronda_1.png) ![4 to 6](imagenes/ronda_4.png) ![7 to 9](imagenes/ronda_7.png)

*The three kinds of round, put together from the ROM.*

| Round | Floor | Holes | Mushroom | The thrower leans out |
|---|---|---|---|---|
| 1 | red | no | no | 2 seconds |
| 2 | red | no | no | 1.5 |
| 3 | red | no | no | 1 |
| 4 | green | every 2 seconds | no | 2 |
| 5 | green | every 2 seconds | no | 1.25 |
| 6 | green | every 2 seconds | no | 0.75 |
| 7 | blue | every second | yes | 2 |
| 8 | blue | every second | yes | 1 |
| 9 | blue | every second | yes | 0.5 |

The last column is how long he takes to throw after putting his head out: the shorter it is, the less time there is to see it coming. After round 9 **it goes round from 3 to 9** for ever (`ronda_ciclo`, 0x822C). After 99 the counter goes back to 1.

There are two **holes**: the one on the top floor runs to the right and the one on the middle floor to the left (`mueve_huecos`, 0x8531). Falling through one costs a life, however close the floor below is. They can be jumped.

![a hole](imagenes/hueco.gif)

*Falling through a hole. The game was started at round 4, by hand.*

The **mushroom** comes up in one of sixteen places, lasts one second and is back six seconds later: twelve are the places of the holes and the other four are at the bottom. It gives 500 points and, better still, **winds up every plate on that floor** (`coge_premio`, 0x83D6).

![the mushroom](imagenes/seta.gif)

*The mushroom. The game was started at round 7, by hand.*

## Losing

![a hit](imagenes/golpe.gif)

*Standing still until something hits him.*

Three lives. Dying **does not lose what was already up**, and on top of that every plate is wound up for more than half a minute (`cuerda_a_todos`, 0x8996).

![two players](imagenes/dos.gif)

*Two players who do not move: the turn changes with every life, and each finds the screen as it was left.*

![the end](imagenes/game_over.png)
