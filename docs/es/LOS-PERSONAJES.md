# Los personajes

## Mr. Chin

![anda](../imagenes/anda.gif) ![con un plato](../imagenes/anda_plato.gif) ![trepa](../imagenes/trepa.gif) ![gira el plato](../imagenes/gira.gif)

*Anda, anda con un plato, trepa y hace girar el plato, a su velocidad.*

![de frente](../imagenes/parado.png) ![saluda](../imagenes/saluda.png) ![salta](../imagenes/salta.png) ![agachado](../imagenes/agachado.png) ![en el suelo](../imagenes/cae.png)

*De frente, saludando, en pleno salto, agachado y caído.*

Son dos sprites, uno blanco y otro azul (`sprites_jugador`, 0x8F67). El plato de la cabeza es un tercero.

El salto dura poco más de medio segundo: sube 16 puntos, baja 16 y avanza 32 (`arco`, 0x901C). Sin dirección, salta en el sitio.

## El lanzador

![el lanzador](../imagenes/lanzador.png)

*Asomado, con el cuchillo y con la rueda, a la derecha y a la izquierda.*

Sale por detrás de las tarimas. Hay seis sitios, dos por piso, y **más de la mitad de las veces elige el piso donde está Mr. Chin** (`sitio_al_azar`, 0x8748). Luego lo echa a suertes (`tira`, 0x8778): la mitad de las veces, una rueda; una de cada cuatro, un cuchillo; y la otra, nada. Si ya hay algo suyo en el aire, tira lo otro o se esconde.

![tocarlo](../imagenes/toca.gif)

**Se le puede echar.** Si Mr. Chin lo toca, desaparece sin tirar nada (`toca_lanzador`, 0x8403). Como sale justo donde se cogen los platos, pasa a menudo.

## La rueda

![la rueda](../imagenes/rueda.gif)

Rueda por el suelo al mismo paso que Mr. Chin. Al llegar al poste que atraviesa el suelo, o a un hueco, cae al piso de abajo, bota una vez y sigue (`rueda_poste`, 0x921F). Por eso **trepar por el poste que une dos pisos tiene su peligro**: por ahí bajan las ruedas. Es el mismo dibujo que el plato que cae, pero en blanco.

![saltar una rueda](../imagenes/salto.gif)

*Una rueda, saltada.*

## El cuchillo

![el cuchillo](../imagenes/cuchillo.png)

*El cuchillo a cada lado, y un plato roto.*

Va al doble de velocidad, y viene a dos alturas:

![saltar el cuchillo](../imagenes/salta_cuchillo.gif)

*El bajo, tres de cada cuatro: se salta.*

![agacharse](../imagenes/agacha.gif)

*El alto, uno de cada cuatro: hay que agacharse.*

No vale de otra manera. El bajo da aunque se esté agachado, y el alto da aunque se esté en lo más alto del salto: harían falta diez puntos de distancia y quedan nueve (`mira_cuchillo`, 0x84EF; `cerca`, 0x9214).

## Casillas

![la seta, una vida y los suelos](../imagenes/casillas.png)

*La seta, una vida y el suelo de cada grupo de rondas.*
