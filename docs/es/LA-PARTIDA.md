# La partida

Mr. Chin hace girar platos encima de unos palos. Hay que llegar a tener **19 girando a la vez**, en tres pisos, mientras alguien se asoma por los lados y le tira cosas.

![el título](../imagenes/titulo.gif)

*La portada, desde que empieza el marco. A los ocho segundos y medio sin tocar nada, sale la demostración.*

![la entrada](../imagenes/entrada.gif)

*Cada ronda empieza así: entra andando y saluda al acabar la música.*

## Los mandos

| | |
|---|---|
| Andar | izquierda y derecha |
| Agarrarse a un poste y trepar; arriba del todo, poner el plato o hacerlo girar | arriba |
| Bajar; en el suelo, agacharse | abajo |
| Saltar | espacio o el botón |

Del poste se suelta con izquierda o derecha, pero solo a la altura de un piso (`deja_poste`, 0x8888). Y al pasar por encima de un poste que atraviesa el suelo, se agarra solo (`mira_poste`, 0x842D).

## Poner un plato

![dos platos](../imagenes/platos.gif)

*Coge un plato, lo pone, vuelve a por otro y lo pone.*

1. El plato se coge pisando una de las tarimas celestes de los extremos. Se pone solo en la cabeza (`mira_tarima`, 0x8386). El color sale al azar entre tres.
2. Se trepa por un poste vacío hasta el final. Al llegar, lo deja y le da vueltas.
3. A por otro.

## Subir de piso

![el poste que sube](../imagenes/sube.gif)

*El séptimo plato. Un poste cualquiera de la fila sube con su plato, y por él se pasa al piso de arriba.*

Abajo hay siete postes. Con los siete puestos, **uno al azar crece hasta el piso de en medio**, y allí aparecen otros seis. Con esos seis pasa lo mismo (`sube_uno`, 0x8945). Al final quedan seis abajo, seis en medio y siete arriba: los 19.

En el momento en que un poste empieza a subir, otro plato al azar de la misma fila se queda con la cuerda a medias.

## Los platos se paran

![firme](../imagenes/plato_firme.gif) ![inclinado](../imagenes/plato_se_inclina.gif) ![a punto de caer](../imagenes/plato_cae_ya.gif)

*Firme, inclinado y a punto de caer.*

Cada plato tiene su cuenta atrás (`gasta_cuerda`, 0x85AC). Recién girado aguanta **entre 90 y 140 segundos**, al azar. Cuando le quedan 64 empieza a inclinarse, y cuando le quedan 25 va a caerse. Hay que volver a trepar y darle más.

![un plato roto](../imagenes/roto.gif)

*Un plato que nadie atiende. Nada tocado en la memoria: hubo que esperar.*

**Un plato roto cuesta una vida.** Pero se puede cazar al vuelo, si no se lleva otro en la cabeza:

![lo caza](../imagenes/caza.gif)

*Cazado: 200 puntos. Ahora hay que volver a ponerlo.*

Si lleva otro, se le rompen encima y también cae. Los platos se caen de uno en uno: mientras cae uno, los demás esperan (`plato_cae`, 0x8603).

## Los puntos

| | |
|---|---|
| Poner un plato | 100 |
| Cazar uno al caer | 200 |
| Salvar uno que estaba a punto de caer, si se le da justo cuando está tumbado del todo | 50 |
| Coger la seta | 500 |
| Tres platos seguidos del mismo color, al acabar la ronda | 1.000 |

A los 20.000 puntos, una vida más. Solo una por partida (`cuenta_puntos`, 0x89AF).

## El final de la ronda

![la ronda hecha](../imagenes/ronda.gif)

*El último plato y el premio.*

Se miran los postes de cada piso, de izquierda a derecha. **Cada tres platos seguidos del mismo color valen 1.000 puntos** (`premio`, 0x8A8F). Como mucho, dos tríos por piso: 6.000. Y no hay forma de elegir el color del plato que toca, pero sí el poste donde se pone.

## Las rondas

![1 a 3](../imagenes/ronda_1.png) ![4 a 6](../imagenes/ronda_4.png) ![7 a 9](../imagenes/ronda_7.png)

*Las tres clases de ronda, compuestas desde la ROM.*

| Ronda | Suelo | Huecos | Seta | El lanzador se asoma |
|---|---|---|---|---|
| 1 | rojo | no | no | 2 segundos |
| 2 | rojo | no | no | 1,5 |
| 3 | rojo | no | no | 1 |
| 4 | verde | cada 2 segundos | no | 2 |
| 5 | verde | cada 2 segundos | no | 1,25 |
| 6 | verde | cada 2 segundos | no | 0,75 |
| 7 | azul | cada segundo | sí | 2 |
| 8 | azul | cada segundo | sí | 1 |
| 9 | azul | cada segundo | sí | 0,5 |

El último dato es lo que tarda en tirar desde que asoma la cabeza: cuanto menos, menos tiempo para verlo venir. Después de la 9 **se repite de la 3 a la 9** sin fin (`ronda_ciclo`, 0x822C). Tras la 99 el marcador vuelve al 1.

Los **huecos** son dos: el del piso de arriba corre hacia la derecha y el de en medio, hacia la izquierda (`mueve_huecos`, 0x8531). Quien se cae por uno pierde la vida, aunque el piso de abajo esté cerca. Se saltan.

![un hueco](../imagenes/hueco.gif)

*Se cae por un hueco. La partida se ha empezado en la ronda 4, a mano.*

La **seta** sale en uno de dieciséis sitios, dura un segundo y vuelve a salir a los seis: doce son los de los huecos y los otros cuatro están abajo. Da 500 puntos y, lo que más vale, **cuerda a todos los platos de ese piso** (`coge_premio`, 0x83D6).

![la seta](../imagenes/seta.gif)

*La seta. La partida se ha empezado en la ronda 7, a mano.*

## Perder

![un golpe](../imagenes/golpe.gif)

*Quieto, hasta que le dan.*

Tres vidas. Al morir **no se pierde lo que estaba puesto**, y además todos los platos reciben cuerda para más de medio minuto (`cuerda_a_todos`, 0x8996).

![dos jugadores](../imagenes/dos.gif)

*Dos jugadores que no se mueven: el turno cambia con cada vida, y cada uno encuentra su pantalla como la dejó.*

![el final](../imagenes/game_over.png)
