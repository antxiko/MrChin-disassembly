# Secretos y fallos

## Dejar caer los platos da puntos

Poner un plato vale 100. Dejar que se caiga y cazarlo vale 200, y luego hay que ponerlo otra vez: otros 100. **Cada plato que se cae y se caza son 300 puntos**, y se puede repetir mientras no se rompa ninguno. El que se cae vuelve al poste con el color que tenía.

## Morir da cuerda

Al volver de una muerte, los 21 postes se repasan y ningún plato queda con menos de unos 38 segundos (`cuerda_a_todos`, 0x8996). Si varios van a caerse a la vez, perder una vida los salva todos.

## Seis iguales valen como tres

El premio busca tríos del mismo color. Si después de un trío viene otro igual, el juego no lo cuenta y además deja de mirar esa fila (0x8AAD). Siete platos del mismo color dan 1.000 puntos; tres de uno y tres de otro, 2.000. Comprobado con 30 filas en el cartucho en marcha.

## Los mandos se reparten con el primer disparo

Con dos jugadores, el juego recuerda **con qué se pulsó el primer disparo desde que se encendió el ordenador** (0xEA49), aunque fuera en otra partida:

| El primer disparo fue con | El primero juega con | El segundo juega con |
|---|---|---|
| el teclado | cualquiera | cualquiera |
| el joystick 1 | joystick 1 o teclado | cualquiera |
| el joystick 2 | joystick 1 o teclado | joystick 2 o teclado |

O sea que para que cada uno tenga solo su mando hay que empezar con el segundo (`lee_mandos`, 0x94A8). Y como no se borra hasta apagar, si alguien empieza una partida con el teclado, los dos mandos valen para los dos en las siguientes.

## Una seta que se borra donde no es

Al coger la seta, el juego tiene que apuntar dónde está la siguiente, pero en ese momento no lo sabe y apunta lo que hubiera en el registro (`quita_premio`, 0x8583). Un paso después borra en ese sitio equivocado. No se nota: con el primer jugador es un trozo de aire del piso de arriba, y con el segundo, que se sale de la tabla, una casilla vacía del borde.

## Los puntos dan la vuelta

El marcador tiene seis cifras y la última es siempre cero. Después de 999.990 vuelve a empezar sin avisar (0x93B3).

## Diez pitidos

Al encender, el cartucho suma sus 8.192 bytes. Tiene que dar cero. Si no, pita diez veces (`pita`, 0x8028) y arranca igual. Comprobado cambiándole un byte.

## Lo que se quedó sin usar

![sin usar](../imagenes/sin_uso.png)

- Cuatro casillas: dos vacías (0x65 y 0x66) y las dos mitades de un poste más corto (0x68 y 0x69). Ninguna tabla las nombra. Los postes que se ven usan las dos siguientes, enteras.
- Cinco bytes en 0x8F48 que no lee nadie.
- Los ocho últimos (0x9FF8). Siete son un trozo de programa repetido, los mismos que hay en 0x9F78; seguramente es lo que quedaba en la memoria al grabarlo. El octavo tendría que seguir igual y no sigue: parece puesto para que la suma dé cero.
