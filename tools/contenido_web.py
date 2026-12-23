#!/usr/bin/env python3
"""EL CONTENIDO de la web de este cartucho: lo unico que es de este juego.

jekyll.py y make_web.py son la maquinaria y no llevan dentro el nombre de ningun juego: lo leen de aqui.
CODIGO y DATOS los imprime tools/presupuesto.py (make sanity); INSTRUCCIONES, COMENTARIOS y RUTINAS, tools/densidad.py.
"""

NOMBRE = "Mr. Chin"
EDITOR = "HAL Laboratory"
ANIO = 1984
REPOSITORIO = "https://github.com/antxiko/MrChin-disassembly"
SHA1 = "b5d130a50f6939028702c1645426a29ec8ead6e5"          # mrchin.rom

CODIGO = 4960
DATOS = 3232
RUTINAS = 351
INSTRUCCIONES = 2468
COMENTARIOS = 1331


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {
    "es": "<em>Mr. Chin</em> es un juego de HAL Laboratory de 1984 para MSX. Todos los derechos sobre el juego siguen "
          "siendo de sus titulares. Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la imagen de la "
          "ROM no se distribuye.",
    "en": "<em>Mr. Chin</em> is a 1984 HAL Laboratory game for the MSX. All rights in the game remain with their "
          "holders. This is preservation, study and documentation work, and the ROM image is not distributed.",
}

PORTADA = {
    "es": dict(
        titulo="Mr. Chin - desensamblado comentado",
        claim="Diecinueve platos que hay que tener girando a la vez, en tres pisos, y alguien que tira ruedas y cuchillos desde los "
              "lados. Los 8 KB del cartucho, desmontados y comentados: cu&aacute;nto aguanta cada plato, qu&eacute; cambia en cada "
              "ronda, los premios por color y <b>por qu&eacute; compensa dejar caer un plato</b>.",
        ficha=["HAL Laboratory - <b>(c) 1984</b>", "por <b>T. Goto</b> y <b>N. Yamamura</b>", "<b>8 KB</b>", "<b>MSX</b>", "Volcado <b>b5d130a5...</b>"],
        aviso="<b>Aqu&iacute; no hay capturas de otro emulador.</b> Cada imagen sale de <b>leer la ROM</b> o de "
              "<b>ejecutarla</b> en un Z80 escrito en Python, y los GIF est&aacute;n jugados con las teclas.",
    ),
    "en": dict(
        titulo="Mr. Chin - commented disassembly",
        claim="Nineteen plates to keep spinning at once, on three floors, and somebody throwing wheels and knives from the sides. The "
              "cartridge's 8 KB, taken apart and commented: how long each plate lasts, what changes in every round, the colour "
              "bonuses and <b>why it pays to let a plate fall</b>.",
        ficha=["HAL Laboratory - <b>(c) 1984</b>", "by <b>T. Goto</b> and <b>N. Yamamura</b>", "<b>8 KB</b>", "<b>MSX</b>", "Dump <b>b5d130a5...</b>"],
        aviso="<b>There are no screenshots from another emulator here.</b> Every picture comes from <b>reading the ROM</b> or "
              "<b>running it</b> on a Z80 written in Python, and the GIFs are played with the keys.",
    ),
}

PAGINAS = [
    [("THE-GAME.html", "LA-PARTIDA.html", "The game", "La partida",
      "the plates, the three floors, the points and the nine rounds",
      "los platos, los tres pisos, los puntos y las nueve rondas"),
     ("THE-CHARACTERS.html", "LOS-PERSONAJES.html", "The characters", "Los personajes",
      "Mr. Chin, the thrower, the wheel and the two knives", "Mr. Chin, el lanzador, la rueda y los dos cuchillos"),
     ("THE-TEXTS.html", "LOS-TEXTOS.html", "The texts", "Los textos",
      "everything it writes", "todo lo que escribe, traducido"),
     ("THE-SOUND.html", "EL-SONIDO.html", "The sound", "El sonido",
      "the four tunes and the seven effects, in MP3", "las cuatro m&uacute;sicas y los siete efectos, en MP3")],
    [("SECRETS-AND-BUGS.html", "SECRETOS-Y-FALLOS.html", "Secrets and bugs", "Secretos y fallos",
      "points for dropping plates, the controls that depend on the first press and the misplaced mushroom",
      "puntos por dejar caer platos, los mandos que dependen del primer disparo y la seta que se borra donde no es")],
    [("UNDER-THE-HOOD.html", "POR-DENTRO.html", "Under the hood", "Por dentro",
      "rebuilding the ROM, the screen as a map, three plates from one drawing, the memory and the tools",
      "rehacer la ROM, la pantalla como mapa, tres platos con un dibujo, la memoria y las herramientas")],
]

VIEJAS = {}

LOGOTIPO = "titulo.png"
