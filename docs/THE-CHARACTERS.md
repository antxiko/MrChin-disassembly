# The characters

## Mr. Chin

![walking](imagenes/anda.gif) ![with a plate](imagenes/anda_plato.gif) ![climbing](imagenes/trepa.gif) ![spinning the plate](imagenes/gira.gif)

*Walking, walking with a plate, climbing and spinning the plate, at their own speed.*

![facing front](imagenes/parado.png) ![bowing](imagenes/saluda.png) ![jumping](imagenes/salta.png) ![crouching](imagenes/agachado.png) ![on the floor](imagenes/cae.png)

*Facing front, bowing, in mid-jump, crouching and down.*

He is two sprites, one white and one blue (`sprites_jugador`, 0x8F67). The plate on his head is a third.

The jump lasts a little over half a second: 16 dots up, 16 down and 32 along (`arco`, 0x901C). With no direction pressed he jumps on the spot.

## The thrower

![the thrower](imagenes/lanzador.png)

*Leaning out, with the knife and with the wheel, facing right and left.*

He comes out from behind the stands. There are six places, two per floor, and **more than half the time he picks the floor Mr. Chin is on** (`sitio_al_azar`, 0x8748). Then he draws lots (`tira`, 0x8778): half the time, a wheel; one time in four, a knife; and the other one, nothing. If something of his is already in play he throws the other thing or hides.

![touching him](imagenes/toca.gif)

**He can be sent away.** If Mr. Chin touches him he vanishes without throwing anything (`toca_lanzador`, 0x8403). Since he comes out right where the plates are, it happens a lot.

## The wheel

![the wheel](imagenes/rueda.gif)

It rolls along the floor at Mr. Chin's own pace. When it reaches the pole that comes up through the floor, or a hole, it drops to the floor below, bounces once and carries on (`rueda_poste`, 0x921F). That is why **the pole between two floors is a dangerous place to climb**: it is where the wheels come down. It is the same drawing as the falling plate, only in white.

![jumping a wheel](imagenes/salto.gif)

*A wheel, jumped.*

## The knife

![the knife](imagenes/cuchillo.png)

*The knife each way, and a broken plate.*

It goes twice as fast, and comes at two heights:

![jumping the knife](imagenes/salta_cuchillo.gif)

*The low one, three times out of four: jump it.*

![crouching](imagenes/agacha.gif)

*The high one, one in four: crouch.*

Nothing else works. The low one hits him even when crouching, and the high one hits him even at the very top of the jump: it would take ten dots between them and there are nine (`mira_cuchillo`, 0x84EF; `cerca`, 0x9214).

## Tiles

![the mushroom, a life and the floors](imagenes/casillas.png)

*The mushroom, a life and the floor of each group of rounds.*
