; ==========================================================================
; Mr. Chin - ROM de 8 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x08000


; ----------------------------------------------------------------------
; Direcciones que solo aparecen como VALOR -en un `ld`, no en
; un salto-: son punteros que el codigo se pasa o numeros que
; casualmente coinciden con una direccion. No hay nada que
; trazar en ellas; el equ existe para que el listado ensamble.
; ----------------------------------------------------------------------
l9f8ch:	equ 0x09f8c

; ----------------------------------------------------------------------
; DATOS cabecera: "AB", la direccion de INIT (0x8010) y doce ceros
;   0x8000..0x8010  (16 bytes)
DATA_cabecera:
	defb 041h,042h,010h,080h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 8000  AB..............

; ======================================================================
; CODIGO 0x8010..0x80bc  (172 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== ARRANQUE =====
; ----------------------------------------------------------------------
arranque:		; INIT: suma la ROM, saca dibujos y sprites y se queda en el bucle. No vuelve a la BIOS
	call sin_interrupcion		;8010   ; sin interrupcion del VDP mientras prepara
	call prepara		;8013   ; RAM, gancho, sonido, SCREEN 2 y letras; vuelve con A = 0
	ld hl,08000h		;8016   ; desde el primer byte de la ROM
suma_rom:		; Suma los 8.192 bytes
	add a,(hl)			;8019
	inc hl			;801a
	ld b,a			;801b   ; la suma, a salvo
	ld a,h			;801c
	xor 0a0h		;801d   ; 0xA000: el final?
	or l			;801f
	ld a,b			;8020   ; recupera la suma
	jr nz,suma_rom		;8021   ; sigue sumando
	or a			;8023   ; da cero: la ROM esta bien
	jr z,rom_bien		;8024
	ld b,00ah		;8026   ; si no, diez pitidos
pita:
	push bc			;8028
	call 000c0h		;8029   ; BIOS BEEP - Generates beep | BEEP
	pop bc			;802c
	ld hl,08000h		;802d   ; una pausa: de 0x8000 a cero
pita_espera:
	dec hl			;8030
	ld a,h			;8031
	or l			;8032
	jr nz,pita_espera		;8033
	djnz pita		;8035   ; otro. Despues arranca igual, con la ROM mal y todo
rom_bien:
	ld de,0950dh		;8037   ; las casillas propias
	ld hl,0e100h		;803a   ; bufer en RAM
	push hl			;803d
	call desempaqueta		;803e   ; 89 casillas, de la 0x60 a la 0xB8
	ld de,096edh		;8041   ; las 16 ultimas de esa misma ristra: los platos
	push de			;8044   ; la misma ristra, para luego
	call desempaqueta		;8045   ; otra vez: de la 0xB9 a la 0xC8
	pop de			;8048
	call desempaqueta		;8049   ; y otra: de la 0xC9 a la 0xD8. Tres juegos de platos con un solo dibujo
	pop hl			;804c   ; desde el principio del bufer
	ld bc,003c8h		;804d   ; 121 casillas por 8 bytes
	push bc			;8050   ; a salvo
	push hl			;8051
	ld de,00300h		;8052   ; desde la casilla 0x60
	call a_tres_tercios		;8055   ; en los tres tercios de la pantalla
	pop hl			;8058
	push hl			;8059   ; otra vez el mismo bufer
	ld de,0975fh		;805a   ; los colores de las mismas casillas
	call desempaqueta		;805d
	pop hl			;8060
	pop bc			;8061
	push hl			;8062
	ld de,02300h		;8063   ; tabla de colores, casilla 0x60
	ld bc,003c8h		;8066
	call a_tres_tercios		;8069   ; en los tres tercios
	pop hl			;806c
	push hl			;806d
	ld de,09820h		;806e   ; los sprites
	call desempaqueta		;8071   ; a RAM
	pop hl			;8074   ; desde el principio
	ld de,03800h		;8075   ; tabla de sprites
	ld bc,00480h		;8078   ; 36 sprites de 16x16
	call 0005ch		;807b   ; BIOS LDIRVM - Block transfers to VRAM from memory | a la VRAM
	call borra_vars		;807e   ; las variables, a cero
	ld hl,01b00h		;8081   ; los sprites, tal como los dejo CLRSPR
	ld de,0eaa2h		;8084   ; a la copia en RAM
	ld c,014h		;8087   ; cinco fichas de cuatro bytes
	call 00059h		;8089   ; BIOS LDIRMV - Block transfers to memory from VRAM
	ld a,004h		;808c   ; azul oscuro
	ld (0eaa9h),a		;808e   ; el segundo sprite del jugador
	ld a,078h		;8091   ; el dibujo del plato
	ld (0eaach),a		;8093   ; el tercero: el plato que lleva encima
	ld de,08c3ch		;8096   ; el record inicial y los arcos de los saltos
	ld hl,0ea4ch		;8099   ; a su sitio
	call desempaqueta		;809c
	ld a,0ffh		;809f   ; nadie ha pulsado un disparo todavia
	ld (0ea49h),a		;80a1
bucle:		; Una vuelta por cuadro: abre la interrupcion, espera a que pase y hace un paso
	xor a			;80a4
	ld (0e000h),a		;80a5   ; espera a la interrupcion
	call con_interrupcion		;80a8   ; la abre: la propia interrupcion la cierra al entrar
espera_cuadro:
	ld a,(0e000h)		;80ab
	or a			;80ae   ; todavia no
	jr z,espera_cuadro		;80af
	call paso		;80b1   ; un paso de lo que toque
	jr bucle		;80b4   ; sin fin

; ----------------------------------------------------------------------
; ===== EL REPARTO =====
; ----------------------------------------------------------------------
paso:		; Reparte segun 0xEA40: 0 portada y demostracion, 1 partida. Cada tabla va detras de su `call elige`
	ld a,(0ea40h)		;80b6
	call elige		;80b9   ; elige no vuelve aqui: salta a la rutina de la tabla

; ----------------------------------------------------------------------
; DATOS tabla_paso: 0: antes de la partida; 1: en la partida
;   0x80bc..0x80c0  (4 bytes)
DATA_tabla_paso:
	defw 080c0h,080dch	; 80bc  -> antes partida

; ======================================================================
; CODIGO 0x80c0..0x80c6  (6 bytes)
; ======================================================================


antes:		; Segun 0xEA41: prepara la portada, la dibuja, espera, demostracion
	ld a,(0ea41h)		;80c0   ; en que paso va
	call elige		;80c3   ; la tabla va detras

; ----------------------------------------------------------------------
; DATOS tabla_antes: prepara, dibuja, espera al jugador y demostracion
;   0x80c6..0x80ce  (8 bytes)
DATA_tabla_antes:
	defw 08119h,08126h,08185h,080ceh	; 80c6  -> prepara_portada dibuja_marco espera_jugador demostracion

; ======================================================================
; CODIGO 0x80ce..0x80d4  (6 bytes)
; ======================================================================


demostracion:		; Segun 0xEA42
	ld a,(0ea42h)		;80ce   ; en que paso va
	call elige		;80d1   ; la tabla va detras

; ----------------------------------------------------------------------
; DATOS tabla_demo: prepara la ronda, la pone, la juega y acaba
;   0x80d4..0x80dc  (8 bytes)
DATA_tabla_demo:
	defw 0819ch,081a7h,081d4h,089f7h	; 80d4  -> demo_prepara demo_pone demo_juega tras_ronda

; ======================================================================
; CODIGO 0x80dc..0x80e2  (6 bytes)
; ======================================================================


partida:		; Segun 0xEA42, los ocho pasos de una ronda
	ld a,(0ea42h)		;80dc   ; en que paso va
	call elige		;80df   ; la tabla va detras

; ----------------------------------------------------------------------
; DATOS tabla_partida: prepara, READY!, pone la pantalla, entra Mr. Chin,
;   arranca la musica, juega, fin de ronda y espera
;   0x80e2..0x80f2  (16 bytes)
DATA_tabla_partida:
	defw 08206h,08276h,0828ch,080f2h	; 80e2  -> prepara_ronda prepara_listo pone_ronda entra
	defw 0830ch,08318h,0810bh,089f7h	; 80ea  -> arranca_musica juega fin_ronda tras_ronda

; ======================================================================
; CODIGO 0x80f2..0x8105  (19 bytes)
; ======================================================================


entra:		; El jugador entra por la derecha y saluda, al compas de la musica
	ld hl,0e110h		;80f2   ; la ficha del jugador
	call de_quien		;80f5   ; la ficha de quien juega
	push hl			;80f8   ; a IX
	pop ix		;80f9
	call le_toca		;80fb   ; le toca?
	ret nz			;80fe   ; todavia no
	ld a,(0ea43h)		;80ff   ; en que punto de la entrada va
	call elige		;8102   ; la tabla va detras

; ----------------------------------------------------------------------
; DATOS tabla_entra: anda, mira y arranca
;   0x8105..0x810b  (6 bytes)
DATA_tabla_entra:
	defw 08b44h,08b63h,08b76h	; 8105  -> entra_andando entra_mira entra_acaba

; ======================================================================
; CODIGO 0x810b..0x8111  (6 bytes)
; ======================================================================


fin_ronda:		; Segun 0xEA44
	ld a,(0ea44h)		;810b
	call elige		;810e   ; la tabla va detras

; ----------------------------------------------------------------------
; DATOS tabla_fin: guarda y cuenta, premio, vuelve tras morir y fin de la
;   partida
;   0x8111..0x8119  (8 bytes)
DATA_tabla_fin:
	defw 08a1dh,08a8fh,08b0eh,08b39h	; 8111  -> guarda_ronda premio tras_morir fin_partida

; ======================================================================
; CODIGO 0x8119..0x8b81  (2664 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LA PORTADA =====
; ----------------------------------------------------------------------
prepara_portada:		; Copia 37 bytes: el reloj, el recorrido del marco, la ristra del suelo y la demostracion
	ld hl,08c51h		;8119
	ld de,0ea76h		;811c   ; desde 0xEA76
	ld bc,00025h		;811f
	ldir		;8122   ; a su sitio
	jr sigue_antes		;8124   ; siguiente paso
dibuja_marco:		; Pone una casilla del marco cada dos cuadros y, al cerrarlo, el resto de la portada
	call espera_reloj		;8126   ; espera su reloj
	ld (hl),002h		;8129   ; dos cuadros para la siguiente
	ld hl,(0ea78h)		;812b   ; donde va
	ld de,(0ea7ah)		;812e   ; el tramo que recorre
	ld a,0a6h		;8132   ; la casilla del marco
	call 0004dh		;8134   ; BIOS WRTVRM - Writes data in VRAM | la pone
	ex de,hl			;8137   ; HL = el tramo
	ld b,(hl)			;8138   ; el paso: +1, +32, -1 o -32
	inc hl			;8139
	ld c,(hl)			;813a   ; BC = el paso
	inc hl			;813b
	ex de,hl			;813c
	add hl,bc			;813d   ; la siguiente
	ld (0ea78h),hl		;813e   ; la guarda
	ex de,hl			;8141   ; quedan casillas en este tramo?
	dec (hl)			;8142
	ret nz			;8143   ; si
	inc hl			;8144   ; la direccion del tramo siguiente
	ld a,(hl)			;8145   ; el tramo siguiente
	dec a			;8146   ; un 1: el marco esta cerrado
	jr z,pinta_portada		;8147
	ld (0ea7ah),hl		;8149   ; si no, sigue con el
	ret			;814c
pinta_portada:
	ld hl,08c76h		;814d   ; MR. CHIN, 18 por 3 casillas
	ld de,018c7h		;8150   ; fila 6, columna 7
	ld bc,00312h		;8153   ; tres filas de 18
	call rectangulo		;8156   ; un rectangulo
	ld de,019a9h		;8159   ; (C) HAL 1984
	ld c,00ah		;815c   ; diez letras
	call pone_c		;815e   ; HL queda en el texto siguiente
	ld de,019eeh		;8161   ; BY T.GOTO
	dec c			;8164   ; nueve
	call pone_c		;8165
	ld de,01a11h		;8168   ; N.YAMAMURA
	inc c			;816b   ; diez
	call pone_c		;816c
	ld de,01a6ah		;816f   ; la flecha y 1 PLAYER
	call pone_c		;8172
	ld de,01a8ch		;8175   ; 2 PLAYERS
	dec c			;8178   ; nueve
	call 0005ch		;8179   ; BIOS LDIRVM - Block transfers to VRAM from memory
	xor a			;817c
	ld (0ea76h),a		;817d   ; el reloj de 16 bits queda en 0x0200: 512 cuadros
sigue_antes:		; Pasa al paso siguiente de antes de la partida
	ld hl,0ea41h		;8180
	inc (hl)			;8183
	ret			;8184
espera_jugador:		; Menu; a los 512 cuadros sin pulsar nada, la demostracion
	ld de,01a6ah		;8185   ; donde estan las dos lineas del menu
	call menu		;8188   ; mira los mandos
	ld hl,(0ea76h)		;818b   ; el reloj
	dec hl			;818e   ; un cuadro menos
	ld a,h			;818f
	or l			;8190
	jr nz,guarda_reloj		;8191   ; queda tiempo
	call marcadores_nuevos		;8193   ; marcadores nuevos y pantalla limpia
	jr sigue_antes		;8196   ; a la demostracion
guarda_reloj:
	ld (0ea76h),hl		;8198
	ret			;819b

; ----------------------------------------------------------------------
; ===== LA DEMOSTRACION =====
; ----------------------------------------------------------------------
demo_prepara:		; Una ronda normal, sin el suelo de arriba
	call prepara_ronda		;819c   ; prepara la ronda 1
	ld hl,0e370h		;819f   ; el suelo mas alto
	ld c,05fh		;81a2   ; a cero, 96 casillas
	jp borra		;81a4
demo_pone:		; Pone la pantalla, el menu encima y el guion
	call pone_pantalla		;81a7   ; la pantalla
	ld hl,08cc9h		;81aa   ; la flecha y 1 PLAYER
	ld de,0186ah		;81ad   ; en la fila 3
	ld c,00ah		;81b0   ; diez casillas
	call pone_c		;81b2
	ld de,0188ch		;81b5   ; 2 PLAYERS
	dec c			;81b8   ; nueve
	call pone_c		;81b9
	ld de,0e112h		;81bc   ; la ficha del jugador
	ld hl,09d8fh		;81bf   ; empieza en y = 0x9F, x = 0x88
	ld c,005h		;81c2   ; cinco bytes
	ldir		;81c4   ; parado y en su sitio, sin entrada
	ld de,0eacch		;81c6   ; el guion de los mandos
	ld c,090h		;81c9   ; 72 parejas
	ldir		;81cb   ; a RAM: las cuentas se gastan
	xor a			;81cd
	ld (0e130h),a		;81ce   ; el lanzador, apagado de momento
	jp pone_record		;81d1   ; el record
demo_juega:		; Juega con el guion en vez de con los mandos
	ld de,0e11ah		;81d4   ; los mandos
	ld a,(de)			;81d7   ; a salvo
	push af			;81d8   ; los de verdad, a salvo
	push de			;81d9
	ld hl,(0ea99h)		;81da   ; por donde va el guion
	ld a,(hl)			;81dd
	ld (de),a			;81de   ; lo que toca pulsar
	inc hl			;81df
	dec (hl)			;81e0   ; cuantos cuadros mas
	jr nz,demo_sigue		;81e1   ; quedan
	inc hl			;81e3   ; la pareja siguiente
	ld (0ea99h),hl		;81e4   ; la apunta
demo_sigue:
	call juega		;81e7   ; el juego de siempre
	pop hl			;81ea
	pop bc			;81eb
	ld a,(0e124h)		;81ec   ; platos puestos
	cp 00ah		;81ef   ; al decimo
	jr z,demo_lanzador		;81f1   ; sale el lanzador
	cp 00dh		;81f3   ; al decimotercero
	jr nz,demo_mandos		;81f5   ; sigue
	jp sigue_partida		;81f7   ; se acaba
demo_lanzador:
	ld a,001h		;81fa   ; sale el lanzador
	ld (0e130h),a		;81fc   ; 0xE130
demo_mandos:
	ld (hl),b			;81ff   ; devuelve los mandos de verdad
	ld de,0186ah		;8200   ; el menu de la fila 3
	jp menu		;8203   ; un disparo empieza la partida

; ----------------------------------------------------------------------
; ===== PREPARAR LA RONDA =====
; ----------------------------------------------------------------------
prepara_ronda:		; Rehace jugador, postes y suelos para la ronda en curso
	ld hl,0e110h		;8206
	call de_quien		;8209   ; si juega el segundo, 0x4A0 mas alla
	push hl			;820c   ; a IX
	pop ix		;820d
	ld de,08b8eh		;820f   ; la ficha del jugador
	call desempaqueta		;8212   ; y la del sitio donde esta
	inc de			;8215   ; detras del 0xFF, la ristra siguiente
	ld bc,00050h		;8216   ; entre la ficha y los postes hay 0x50 bytes
	add hl,bc			;8219
	push hl			;821a
	call desempaqueta		;821b   ; las 21 fichas de los postes
	pop hl			;821e
	ld de,00030h		;821f   ; el cuarto poste de abajo
	add hl,de			;8222
	ld (ix+012h),h		;8223   ; es el que tiene mas cerca
	ld (ix+013h),l		;8226   ; la parte baja
	ld a,(ix-00eh)		;8229   ; la ronda
ronda_ciclo:		; De la 10 en adelante repite de la 3 a la 9
	cp 00ah		;822c
	jr c,ronda_da		;822e   ; de 1 a 9
	sub 007h		;8230   ; siete menos
	jr ronda_ciclo		;8232
ronda_da:
	dec a			;8234
	ld hl,08dc8h		;8235   ; que huecos y que prisa
	ld e,003h		;8238   ; tres bytes por ronda
	call multiplica		;823a
	ld e,(hl)			;823d
	inc hl			;823e
	ld d,(hl)			;823f
	inc hl			;8240
	push hl			;8241   ; el tercer byte, para luego
	ld hl,0e170h		;8242   ; la ficha de los huecos del suelo
	call de_quien		;8245   ; de quien juega
	call desempaqueta		;8248   ; a su sitio
	inc de			;824b   ; detras del 0xFF
	ld a,(de)			;824c   ; la casilla del suelo de este grupo de rondas
	ld (0ea94h),a		;824d   ; dentro de la ristra que dibuja los suelos
	pop de			;8250   ; a la tabla
	ld a,(de)			;8251   ; cada cuanto sale el lanzador
	ld (hl),a			;8252
	ld de,0ea89h		;8253   ; la ristra de un suelo, en RAM
	ld hl,0e370h		;8256   ; en la pantalla guardada
	call de_quien		;8259   ; de quien juega
	ld b,003h		;825c   ; tres suelos
pone_suelo:
	push bc			;825e
	push de			;825f
	push hl			;8260
	call desempaqueta		;8261
	pop hl			;8264
	pop de			;8265
	ld bc,000e0h		;8266   ; siete filas mas abajo
	add hl,bc			;8269   ; la fila de pantalla del suelo siguiente
	pop bc			;826a
	djnz pone_suelo		;826b
	ld hl,0e180h		;826d   ; los siete postes de abajo
	call activa_siete		;8270   ; en marcha
	jp sigue_partida		;8273   ; siguiente paso
prepara_listo:		; "PLAYER ONE" o "PLAYER TWO", y READY!
	call pone_player		;8276   ; quien juega
	ld hl,08ceeh		;8279   ; READY!
	ld de,019aeh		;827c   ; fila 13, columna 14
	ld c,006h		;827f
	call 0005ch		;8281   ; BIOS LDIRVM - Block transfers to VRAM from memory
espera_dos:		; Dos segundos antes del paso siguiente
	ld a,078h		;8284
	ld (0ea76h),a		;8286   ; 120 cuadros
	jp sigue_partida		;8289
pone_ronda:
	call espera_reloj		;828c   ; cuando acabe la espera
pone_pantalla:		; Vuelca la pantalla guardada y pone marcadores, lanzador y objetos
	ld hl,0e2d0h		;828f   ; la pantalla guardada de quien juega
	call de_quien		;8292   ; de quien juega
	ld de,01840h		;8295   ; desde la fila 2
	ld bc,002a1h		;8298   ; 673 casillas
	call 0005ch		;829b   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld de,08c21h		;829e   ; el lanzador y las tres cosas que caen o ruedan
	ld hl,0e130h		;82a1
	call de_quien		;82a4
	push hl			;82a7   ; a IX
	pop ix		;82a8
	call desempaqueta		;82aa   ; a su sitio
	ld a,(ix+04fh)		;82ad   ; cada cuanto sale el lanzador en esta ronda
	ld (ix+001h),a		;82b0   ; a su ficha
	ld hl,08ce0h		;82b3   ; "HI-"
	ld de,01816h		;82b6
	call tres_casillas		;82b9   ; arriba, columna 22
	ld a,(0ea98h)		;82bc   ; demostracion?
	or a			;82bf
	jr nz,pone_premio		;82c0   ; sin marcadores
	call pone_marca		;82c2   ; "1P-" o "2P-"
	call cambia_jugador		;82c5   ; el otro
	xor a			;82c8
	call pone_marca		;82c9   ; lo mismo
	call cambia_jugador		;82cc   ; vuelve a quien jugaba
	ld hl,08ce9h		;82cf   ; "ROUND"
	ld de,01af6h		;82d2   ; abajo, columna 22
	ld c,005h		;82d5
	call 0005ch		;82d7   ; BIOS LDIRVM - Block transfers to VRAM from memory
	call pone_vidas		;82da   ; las vidas de reserva
	inc hl			;82dd   ; del contador de vidas a las cifras de la ronda
	inc hl			;82de
	inc hl			;82df
	ld b,001h		;82e0
	call acarrea		;82e2   ; las cifras, sin el cero de la izquierda
	ld de,01afch		;82e5   ; la ronda
	ld bc,00002h		;82e8
	call 0005ch		;82eb   ; BIOS LDIRVM - Block transfers to VRAM from memory
pone_premio:
	ld hl,0ea9dh		;82ee   ; el premio, a cero
	ld de,08e1fh		;82f1   ; "0000"
	call desempaqueta		;82f4   ; a RAM
	inc (ix-020h)		;82f7   ; el jugador, en marcha
	bit 7,(ix-01ah)		;82fa   ; entra por el borde?
	jr z,sin_entrada		;82fe   ; no: sigue con una ronda empezada
	ld (ix-01eh),078h		;8300   ; si: espera dos segundos y entra
	jr fin_pone		;8304
sin_entrada:
	call sigue_partida		;8306   ; se salta la entrada
fin_pone:
	jp espera_dos		;8309
arranca_musica:
	call espera_reloj		;830c   ; la espera
	ld hl,09beeh		;830f   ; la melodia de la partida, sin fin
	call suena_a		;8312
	jp sigue_partida		;8315   ; a jugar

; ----------------------------------------------------------------------
; ===== EL JUEGO, CUADRO A CUADRO =====
; ----------------------------------------------------------------------
juega:		; Un cuadro mira al jugador y el siguiente, los objetos: leer la VRAM cuesta. Luego, huecos, platos y lanzador
	ld a,(0ea9ch)		;8318   ; el turno
	bit 0,a		;831b   ; cuadro par o impar?
	jp nz,mira_choques		;831d   ; impar: los choques
	ld hl,0e110h		;8320   ; el jugador
	call de_quien		;8323   ; de quien juega
	push hl			;8326
	pop ix		;8327
	bit 0,(ix+00fh)		;8329   ; muerto?
	jp nz,L_8456		;832d   ; no se mira nada
	push hl			;8330   ; la ficha, a salvo
	call lee_detras		;8331   ; las seis casillas que tiene detras, a su ficha
	pop hl			;8334
	ld c,010h		;8335   ; el poste mas cercano: donde estaba
	add hl,bc			;8337   ; HL = la y del poste cercano
	push de			;8338   ; las casillas, a salvo
	ld a,(ix+007h)		;8339   ; que hace
	or a			;833c
	jr z,mira_lado		;833d   ; anda por el suelo
	cp 002h		;833f   ; o salta: se mueve de lado
	jr nz,mira_alto		;8341   ; si no, de arriba abajo
mira_lado:
	inc hl			;8343
	ld a,(ix+004h)		;8344   ; la x
	sub (hl)			;8347   ; menos la del poste
	ld c,020h		;8348   ; 32 puntos entre postes
	ld de,00010h		;834a   ; 16 bytes entre fichas
	bit 7,a		;834d
	jr z,lado_cerca		;834f   ; va hacia la derecha
	neg		;8351   ; hacia la izquierda
	ld c,0e0h		;8353   ; 32 a la izquierda
	ld de,0fff0h		;8355   ; la ficha de antes
lado_cerca:
	cp 018h		;8358   ; a menos de 24?
	jr c,mira_tarima		;835a   ; sigue siendo el mismo
	jr cambia_poste		;835c
mira_alto:
	ld a,(ix+003h)		;835e   ; la y
	sub (hl)			;8361   ; menos la de la fila
	ld c,038h		;8362   ; 56 puntos entre filas
	ld de,0ff90h		;8364   ; siete fichas atras
	bit 7,a		;8367
	jr z,alto_cerca		;8369   ; baja
	neg		;836b   ; sube
	ld c,0c8h		;836d   ; 56 arriba
	ld de,00070h		;836f   ; siete fichas mas
alto_cerca:
	cp 028h		;8372   ; a menos de 40?
	jr c,mira_tarima		;8374
cambia_poste:
	ld a,c			;8376   ; el poste nuevo
	add a,(hl)			;8377
	ld (hl),a			;8378
	ld h,(ix+012h)		;8379   ; y su ficha
	ld l,(ix+013h)		;837c
	add hl,de			;837f
	ld (ix+012h),h		;8380
	ld (ix+013h),l		;8383
mira_tarima:
	pop de			;8386   ; las casillas de su izquierda y su derecha
	inc de			;8387   ; la fila del medio
	inc de			;8388
	ld b,061h		;8389   ; 0x61: la tarima de los extremos
	ld a,(de)			;838b
	cp b			;838c
	jr nz,baja_tarima		;838d   ; no es
	inc de			;838f
	ld a,(de)			;8390   ; y a la derecha
	cp b			;8391
	jr nz,baja_tarima		;8392
	ld bc,001fch		;8394   ; cuatro puntos arriba: subido a la tarima
	call cambia_altura		;8397   ; una sola vez
	ld a,(ix+00ch)		;839a   ; lleva plato?
	or a			;839d
	jr nz,mira_lanzador		;839e   ; si: nada
	call azar		;83a0   ; de que color
	and 003h		;83a3
	cp 003h		;83a5   ; cuatro casos para tres colores
	jr nz,color_plato		;83a7
	xor a			;83a9   ; el cuarto cuenta como el primero
color_plato:
	ld de,00003h		;83aa
	ld hl,00007h		;83ad   ; 7, 10 o 13
	call multiplica		;83b0   ; siete mas tres por el color
	ld (ix+00ch),l		;83b3   ; se lo queda
	jr mira_lanzador		;83b6
baja_tarima:
	inc de			;83b8   ; la fila de abajo
	push de			;83b9
	inc b			;83ba   ; 0x62: el suelo
	ld a,(de)			;83bb   ; que hay debajo
	cp b			;83bc   ; suelo o mas
	jr nc,pisa_suelo		;83bd
	inc de			;83bf   ; la otra
	ld a,(de)			;83c0
	cp b			;83c1
	jr c,mira_premio		;83c2
pisa_suelo:
	ld bc,00004h		;83c4   ; cuatro puntos abajo, si estaba subido
	call cambia_altura		;83c7
mira_premio:
	pop de			;83ca
	ld a,(de)			;83cb   ; el premio?
	cp 067h		;83cc   ; en una de las dos
	jr z,coge_premio		;83ce   ; si
	inc de			;83d0   ; la otra
	ld a,(de)			;83d1
	cp 067h		;83d2
	jr nz,mira_lanzador		;83d4
coge_premio:
	ld a,(ix-008h)		;83d6   ; 500 puntos
	add a,005h		;83d9
	ld (ix-008h),a		;83db   ; 0xE108
	inc (ix+068h)		;83de   ; avisa: hay que borrarlo
	ld a,(ix+003h)		;83e1   ; en que fila esta
	call que_fila		;83e4
	ld a,b			;83e7
	ld b,007h		;83e8   ; sus siete postes
	call rellena_cuerda		;83ea   ; todos con cuerda
mira_lanzador:
	ld a,(ix+015h)		;83ed   ; las casillas de la cabeza
	cp 06ch		;83f0   ; de 0x6C a 0x85: el lanzador
	jr c,mira_lanzador_2		;83f2
	cp 086h		;83f4
	jr c,toca_lanzador		;83f6
mira_lanzador_2:
	ld a,(ix+016h)		;83f8
	cp 06ch		;83fb   ; la otra
	jr c,mira_suelo		;83fd
	cp 086h		;83ff
	jr nc,mira_suelo		;8401
toca_lanzador:
	inc (ix+02fh)		;8403   ; lo echa
mira_suelo:
	ld a,(ix+007h)		;8406   ; anda?
	or a			;8409
	jr z,mira_poste		;840a
	cp 004h		;840c   ; cae?
	jr nz,L_8456		;840e
	call cambia_turno		;8410   ; para que el cuadro siguiente vuelva a ser suyo
	ld a,(ix+019h)		;8413   ; que tiene debajo
	cp 062h		;8416   ; 0x62, 0x63 o 0x64: suelo
	jr c,L_8456		;8418   ; todavia no
	cp 065h		;841a
	jr nc,L_8456		;841c
	ld hl,09c2ah		;841e   ; el golpe
	call suena_a		;8421   ; voz A
	inc (ix+00fh)		;8424   ; muerto
	ld (ix+002h),07fh		;8427   ; 127 cuadros quieto
	jr L_8456		;842b
mira_poste:
	call mira_tres_postes		;842d   ; tres filas de poste detras?
	jr nz,mira_hueco		;8430   ; no
	call agarra_poste		;8432   ; se agarra
	ld (ix+002h),00ah		;8435
	ld (ix+005h),050h		;8439   ; de espaldas
	jr L_8456		;843d
mira_hueco:
	push ix		;843f
	pop hl			;8441
	ld de,00019h		;8442   ; lo que hay debajo
	add hl,de			;8445
	ld de,08d72h		;8446   ; dos casillas vacias?
	ld b,002h		;8449
	call compara		;844b   ; cero, cero
	jr nz,L_8456		;844e   ; no
	call centra		;8450   ; se centra en el hueco
	call cae		;8453   ; y se cae
L_8456:
	ld de,00040h		;8456   ; la rueda
	add ix,de		;8459   ; a la rueda
	bit 0,(ix+000h)		;845b   ; en marcha?
	jp z,mueve_huecos		;845f   ; no
	bit 7,(ix+006h)		;8462   ; entrando por el borde
	jp nz,mueve_huecos		;8466   ; todavia no se ve
	ld hl,0eac6h		;8469   ; las seis casillas de detras
	call lee_seis		;846c
	inc de			;846f
	inc de			;8470
	inc de			;8471
	inc de			;8472
	ex de,hl			;8473   ; las dos de debajo
	ld de,08d74h		;8474   ; poste?
	ld b,002h		;8477
	push hl			;8479
	call compara		;847a   ; compara
	call rueda_poste		;847d   ; cae o bota
	pop hl			;8480
	ld a,(ix+007h)		;8481   ; que hace
	or a			;8484
	jp nz,mueve_huecos		;8485   ; ya cae
	ld de,08d72h		;8488   ; dos casillas vacias?
	ld b,002h		;848b
	call compara		;848d
	call rueda_hueco		;8490   ; cae por el hueco
	jp mueve_huecos		;8493
mira_choques:		; Cuadro impar: el jugador contra el plato, la rueda y el cuchillo
	ld hl,0e140h		;8496   ; el plato que cae
	call de_quien		;8499   ; de quien juega
	push hl			;849c   ; a IX
	pop ix		;849d
	bit 0,(hl)		;849f   ; en marcha?
	jr z,mira_rueda		;84a1   ; no
	ld hl,0eac0h		;84a3   ; las seis casillas de detras
	call lee_seis		;84a6
	inc de			;84a9
	inc de			;84aa
	inc de			;84ab
	inc de			;84ac
	call toca_y		;84ad   ; toca al jugador?
	ld hl,0eaaeh		;84b0   ; su sprite
	jr nc,plato_suelo		;84b3   ; no
	ld a,(ix-024h)		;84b5   ; lleva un plato?
	or a			;84b8
	jr nz,plato_roto		;84b9   ; si: se rompe en la cabeza
	inc (ix-038h)		;84bb   ; 200 puntos
	inc (ix-038h)		;84be   ; dos centenas
	ld a,(ix+006h)		;84c1   ; se lo queda, con su color
	ld (ix-024h),a		;84c4
	call quita_sprite		;84c7   ; el plato desaparece
	jr mira_rueda		;84ca
plato_suelo:
	ld a,(de)			;84cc   ; lo que tiene debajo
	cp 065h		;84cd   ; 0x65 o mas: todavia no es el suelo
	jr nc,mira_rueda		;84cf
plato_roto:		; Un plato roto cuesta una vida
	inc hl			;84d1   ; el dibujo, en la ficha de sprite
	inc hl			;84d2
	ld (hl),08ch		;84d3   ; el dibujo de los trozos
	dec (ix+000h)		;84d5   ; deja de caer
	ld hl,09c20h		;84d8   ; el ruido
	call suena_c		;84db   ; voz C
	jr cae		;84de
mira_rueda:
	ld de,00010h		;84e0   ; la rueda
	add ix,de		;84e3
	call toca_jugador		;84e5   ; toca al jugador?
	jr nc,mira_cuchillo		;84e8
	ld hl,0eab2h		;84ea   ; su sprite
	jr le_da_y_cae		;84ed
mira_cuchillo:
	ld de,00010h		;84ef   ; el cuchillo
	add ix,de		;84f2
	call toca_jugador		;84f4   ; toca al jugador?
	jr nc,mueve_huecos		;84f7   ; no
	ld a,(ix+008h)		;84f9   ; a que altura va
	cp 010h		;84fc   ; bajo: le da siempre
	jr z,le_da		;84fe   ; le da
	ld a,(ix-04bh)		;8500   ; agachado?
	cp 068h		;8503   ; el alto le pasa por encima
	jr z,mueve_huecos		;8505
le_da:
	ld hl,0eab6h		;8507
le_da_y_cae:
	call quita_sprite		;850a   ; desaparece
	ld hl,09c34h		;850d   ; el golpe
	call suena_b		;8510   ; voz B
cae:		; El jugador cae hasta el suelo
	ld hl,0e110h		;8513
	call de_quien		;8516   ; de quien juega
	push hl			;8519   ; a IX
	pop ix		;851a
	ld bc,00401h		;851c   ; cae: estado 4
	call pone_estado		;851f   ; cada cuadro
	ld a,(ix+003h)		;8522   ; cuadrado en su fila
	and 0f8h		;8525
	ld (ix+003h),a		;8527
	ld (ix+005h),070h		;852a   ; el dibujo de caer
	jp cambia_turno		;852e
mueve_huecos:		; Los huecos del suelo corren: el de arriba a la derecha y el del medio a la izquierda
	call cambia_turno		;8531   ; cambia el turno
	ld hl,0e170h		;8534   ; la ficha de los huecos
	call de_quien		;8537   ; de quien juega
	push hl			;853a   ; a IX
	pop ix		;853b
	bit 0,(ix-051h)		;853d   ; el jugador, muerto?
	jr nz,mueve_platos		;8541   ; quietos
	bit 0,(ix+008h)		;8543   ; ha cogido el premio?
	jr nz,quita_premio		;8547   ; si: lo borra
	call le_toca		;8549   ; toca moverse?
	jr nz,mueve_platos		;854c   ; todavia no
	ld a,(ix+005h)		;854e   ; el hueco de arriba
	ld bc,00001h		;8551   ; sitios 0 a 5, hacia delante
	call corre_hueco		;8554   ; tapa uno y abre el siguiente
	ld (ix+005h),a		;8557   ; lo apunta
	ld a,(ix+006h)		;855a   ; el del medio
	ld bc,00bffh		;855d   ; sitios 11 a 6, hacia atras
	call corre_hueco		;8560
	ld (ix+006h),a		;8563   ; lo apunta
	bit 0,(ix+004h)		;8566   ; hay premios en esta ronda?
	jr z,mueve_platos		;856a   ; no
	cp b			;856c   ; el hueco del medio ha dado la vuelta?
	jr nz,quita_premio		;856d   ; no: quita el que hubiera
	call azar		;856f   ; sitio al azar
	and 00fh		;8572
	cp (ix+005h)		;8574   ; en el hueco de arriba no
	jr z,mueve_platos		;8577   ; no sale
	cp (ix+006h)		;8579   ; ni en el del medio
	jr z,mueve_platos		;857c   ; no sale
	ld b,067h		;857e   ; la casilla del premio
	call pone_premio_en		;8580   ; lo pone
quita_premio:
	ex af,af'			;8583   ; el sitio nuevo, a salvo
	ld a,(ix+007h)		;8584   ; el de antes
	ld b,000h		;8587   ; vacio
	call pone_premio_en		;8589   ; lo borra
	ex af,af'			;858c
	ld (ix+007h),a		;858d   ; recuerda el nuevo
	ld (ix+008h),000h		;8590   ; ya no hay aviso
mueve_platos:		; Una de las tres filas de postes por cuadro
	call fila_de_turno		;8594   ; la fila que toca
	ld b,007h		;8597   ; siete postes
un_plato:
	bit 0,(ix+000h)		;8599   ; hay poste?
	jp z,otro_poste		;859d   ; no
	ld a,(ix+007h)		;85a0   ; dibujado?
	or a			;85a3
	jp z,mueve_lanzador		;85a4   ; no: la fila esta por estrenar
	push bc			;85a7
	dec a			;85a8   ; 1: quieto en su sitio
	jp nz,sube_poste		;85a9   ; 2: subiendo de fila
gasta_cuerda:
	ld a,(ix+006h)		;85ac   ; tiene plato?
	or a			;85af
	jp z,saca_poste		;85b0   ; no
	ld b,(ix+009h)		;85b3   ; la cuerda que le queda
	ld c,(ix+00ah)		;85b6   ; dieciseis bits
	dec bc			;85b9   ; un punto menos
	ld a,b			;85ba
	or c			;85bb
	jr z,plato_cae		;85bc   ; se cae
	ld (ix+009h),b		;85be   ; la guarda
	ld (ix+00ah),c		;85c1
	ld hl,08d1ah		;85c4   ; el dibujo segun la cuerda
	ld e,002h		;85c7
	ld a,b			;85c9   ; la parte alta de la cuerda
	cp 005h		;85ca   ; 0x500 o mas: gira firme
	jr nc,da_dibujo		;85cc
	dec e			;85ce
	cp 002h		;85cf   ; 0x200 o mas: se inclina
	jr nc,da_dibujo		;85d1
	dec e			;85d3   ; menos: a punto de caer
da_dibujo:
	ld a,e			;85d4
	ld de,00004h		;85d5   ; cuatro por fila
	call multiplica		;85d8   ; cuatro dibujos por vaiven
	ld e,(ix+008h)		;85db   ; cual toca
	push de			;85de   ; a salvo
	ld d,000h		;85df
	add hl,de			;85e1   ; el que toca del vaiven
	ld c,(hl)			;85e2
	ld a,(ix+006h)		;85e3   ; el color
	and 00ch		;85e6   ; 7, 10 y 13 dan 1, 2 y 3
	rrca			;85e8
	rrca			;85e9
	dec a			;85ea   ; 0, 1 o 2
	ld e,006h		;85eb   ; seis dibujos por color
	call multiplica		;85ed   ; seis por color
	ld a,c			;85f0   ; mas el del vaiven
	add a,e			;85f1
	ld (ix+005h),a		;85f2   ; el dibujo
	pop de			;85f5
	inc e			;85f6   ; el siguiente
	ld a,e			;85f7
	cp 004h		;85f8
	jr nz,guarda_giro		;85fa   ; cuatro y vuelta
	xor a			;85fc
guarda_giro:
	ld (ix+008h),a		;85fd
	jp saca_poste		;8600
plato_cae:
	ld hl,0e140h		;8603   ; ya cae otro?
	call de_quien		;8606   ; de quien juega
	bit 0,(hl)		;8609   ; solo puede caer uno a la vez
	jr z,suelta_plato		;860b   ; libre
	inc (ix+009h)		;860d   ; espera con la cuerda a uno
	jr saca_poste		;8610
suelta_plato:
	inc (hl)			;8612   ; en marcha
	push hl			;8613   ; la ficha del plato
	call puntos_de		;8614   ; de casilla a puntos
	pop de			;8617
	ex de,hl			;8618
	inc hl			;8619
	inc hl			;861a
	inc hl			;861b
	ld (hl),d			;861c   ; la y
	inc hl			;861d
	ld (hl),e			;861e   ; la x
	inc hl			;861f
	inc hl			;8620
	ld a,(ix+006h)		;8621   ; su color
	ld (hl),a			;8624
	xor a			;8625   ; el poste, sin plato
	ld (ix+006h),a		;8626   ; sin plato
	ld (ix+005h),a		;8629   ; sin dibujo
	ld hl,0e124h		;862c   ; platos puestos
	call de_quien		;862f
	dec (hl)			;8632   ; uno menos
	jr saca_poste		;8633
sube_poste:		; El poste y su plato suben siete casillas, hasta la fila de arriba
	call le_toca		;8635   ; toca?
	jr nz,sigue_cuerda		;8638   ; todavia no
	ld de,0eabah		;863a   ; bufer
	call lee_sitio		;863d   ; donde esta
	call lee_bloque		;8640   ; lee tres filas de dos casillas
	ld bc,0ffe0h		;8643   ; una fila mas arriba
	add hl,bc			;8646
	call pone_sitio		;8647   ; su sitio nuevo
	ex de,hl			;864a
	ld bc,00302h		;864b   ; tres filas de dos
	call rectangulo		;864e   ; las pone una fila mas arriba
	inc (ix+00bh)		;8651   ; cuantas lleva
	ld a,(ix+00bh)		;8654
	cp 007h		;8657   ; siete?
	jr nz,sigue_cuerda		;8659
	ld (ix+00bh),000h		;865b   ; para otra vez
	ld (ix+007h),001h		;865f   ; quieto
	push ix		;8663   ; la ficha
	pop hl			;8665
	push hl			;8666   ; dos veces
	push hl			;8667
	ld c,070h		;8668   ; la ficha de la fila de arriba
	add hl,bc			;866a
	ex de,hl			;866b   ; DE = la de arriba
	pop hl			;866c
	ld c,010h		;866d   ; dieciseis bytes
	ldir		;866f   ; se copia alli
	pop hl			;8671
	ld c,00fh		;8672   ; y la de abajo se borra
	call borra		;8674   ; a cero
	ld hl,0e12bh		;8677   ; cuantas filas van abiertas
	call de_quien		;867a
	ld a,(hl)			;867d
	ld hl,0e1f0h		;867e   ; los postes del segundo piso
	dec a			;8681   ; la primera vez
	jr z,abre_piso		;8682
	ld hl,0e260h		;8684   ; los del tercero
abre_piso:
	call activa_siete		;8687   ; aparecen los siete
sigue_cuerda:
	jp gasta_cuerda		;868a   ; entre tanto, la cuerda corre
saca_poste:
	pop bc			;868d
otro_poste:
	ld de,00010h		;868e   ; el siguiente
	add ix,de		;8691
	dec b			;8693
	jp nz,un_plato		;8694
	ld hl,0e140h		;8697   ; el plato que cae
	call de_quien		;869a   ; de quien juega
	push hl			;869d   ; a IX
	pop ix		;869e
	call le_toca		;86a0   ; en marcha y le toca?
	jr nz,mueve_rueda		;86a3   ; no
	ld bc,00800h		;86a5   ; ocho puntos abajo
	call mueve_ix		;86a8   ; cae
	ld de,0eaaeh		;86ab   ; su sprite
	call pone_sprite		;86ae
mueve_rueda:
	ld de,00010h		;86b1   ; la rueda
	add ix,de		;86b4   ; la ficha siguiente
	call le_toca		;86b6   ; le toca?
	jr nz,mueve_cuchillo		;86b9   ; no
	ld a,(ix+007h)		;86bb   ; que hace
	dec a			;86be
	jr z,rueda_cae		;86bf   ; 1: cae
	dec a			;86c1
	jr z,rueda_bota		;86c2   ; 2: bota
	bit 0,(ix+00bh)		;86c4   ; 0: rueda. Hacia donde
	ld bc,00002h		;86c8   ; dos puntos a la derecha
	jr nz,rueda_anda		;86cb   ; si
	ld c,0feh		;86cd   ; o a la izquierda
	jr rueda_anda		;86cf
rueda_cae:
	ld bc,00800h		;86d1   ; ocho puntos abajo
	jr rueda_anda		;86d4
rueda_bota:
	call arco		;86d6   ; el arco del salto, el mismo que el del jugador
	jr rueda_sprite		;86d9
rueda_anda:
	ld hl,0912fh		;86db   ; sus cuatro dibujos
	ld d,004h		;86de
	call mueve_y_dibuja		;86e0   ; mueve y dibuja
	call mira_borde		;86e3   ; se ha ido por el borde?
rueda_sprite:
	ld de,0eab2h		;86e6   ; su sprite
	call pone_sprite		;86e9
mueve_cuchillo:
	ld de,00010h		;86ec   ; el cuchillo
	add ix,de		;86ef   ; la siguiente
	call le_toca		;86f1   ; le toca?
	jr nz,mueve_lanzador		;86f4   ; no
	bit 0,(ix+00bh)		;86f6   ; hacia donde
	ld d,080h		;86fa   ; hacia la derecha
	ld bc,00002h		;86fc
	jr nz,cuchillo_anda		;86ff   ; si
	ld d,07ch		;8701   ; hacia la izquierda
	ld c,0feh		;8703
cuchillo_anda:
	ld (ix+005h),d		;8705
	call mueve_ix		;8708   ; se mueve
	call mira_borde		;870b   ; se ha ido?
	ld de,0eab6h		;870e   ; su sprite
	call pone_sprite		;8711
mueve_lanzador:		; El lanzador se asoma por un lado, tira algo y se esconde
	ld hl,0e130h		;8714   ; su ficha
	call de_quien		;8717   ; de quien juega
	push hl			;871a   ; a IX
	pop ix		;871b
	bit 0,(ix-011h)		;871d   ; el jugador, muerto?
	jp nz,se_esconde		;8721   ; se esconde
	bit 0,(ix+00fh)		;8724   ; lo han tocado?
	jr z,lanzador_toca		;8728
	dec (ix+00fh)		;872a   ; una vez
	jp se_esconde		;872d   ; y se esconde
lanzador_toca:
	call le_toca		;8730   ; le toca?
	jp nz,fin_juega		;8733   ; no
	ld a,(ix+007h)		;8736   ; en que paso va
	dec a			;8739
	jr z,tira		;873a   ; 1: ya esta asomado
	dec a			;873c
	jr z,se_esconde		;873d   ; 2: ya ha tirado
	ld a,(0ea98h)		;873f   ; demostracion?
	or a			;8742
	jr z,sitio_al_azar		;8743   ; no: juega alguien
	add a,a			;8745   ; siempre el sitio 2
	jr da_sitio		;8746
sitio_al_azar:
	call azar		;8748
	and 00fh		;874b
	cp 006h		;874d   ; seis sitios
	jr c,da_sitio		;874f   ; uno cualquiera
	push af			;8751   ; si salio de 6 a 15, busca al jugador
	ld a,(ix-01dh)		;8752   ; la y del jugador
	call que_fila		;8755   ; en que fila esta
	sla b		;8758   ; dos sitios por fila
	pop af			;875a
	and 001h		;875b   ; izquierda o derecha
	add a,b			;875d
da_sitio:
	ld hl,08d7eh		;875e   ; tres bytes por sitio
	ld de,00003h		;8761
	call multiplica		;8764
	ld e,(hl)			;8767   ; la casilla
	inc hl			;8768
	ld d,(hl)			;8769
	inc hl			;876a
	ld a,(hl)			;876b   ; hacia donde mira
	ld (ix+00bh),a		;876c   ; 1 derecha, 4 izquierda
	ex de,hl			;876f   ; HL = la casilla
	call pone_sitio		;8770   ; a su ficha
	ld hl,08d90h		;8773   ; asomado
	jr sigue_lanzador		;8776
tira:
	call azar		;8778   ; que tira
	and 003h		;877b
	cp 003h		;877d   ; uno de cuatro: nada
	jr z,se_esconde		;877f
	cp 002h		;8781   ; otro: un cuchillo
	jr nz,tira_rueda		;8783   ; los otros dos: la rueda
tira_cuchillo:
	ld hl,0e160h		;8785   ; el cuchillo
	call de_quien		;8788   ; de quien juega
	bit 0,(hl)		;878b   ; ya hay uno
	jr nz,se_esconde		;878d   ; se esconde
	call azar		;878f   ; alto o bajo
	and 003h		;8792
	cp 003h		;8794   ; uno de cuatro
	ld de,08da0h		;8796   ; el dibujo de lanzarlo
	ld bc,00900h		;8799   ; nueve puntos mas abajo: el alto, que se esquiva agachado
	jr z,pone_altura		;879c   ; el alto
	ld b,010h		;879e   ; dieciseis: el bajo, que se salta
pone_altura:
	ld (ix+038h),b		;87a0   ; en la ficha del cuchillo
	jr pone_objeto		;87a3
tira_rueda:
	ld hl,0e150h		;87a5   ; la rueda
	call de_quien		;87a8   ; de quien juega
	bit 0,(hl)		;87ab   ; ya hay una
	jr nz,tira_cuchillo		;87ad   ; entonces, un cuchillo
	ld bc,01000h		;87af   ; dieciseis puntos mas abajo
	ld de,08db0h		;87b2   ; el dibujo de lanzarla
pone_objeto:
	push de			;87b5
	call suelta_objeto		;87b6   ; lo pone en marcha
	pop hl			;87b9
	jr sigue_lanzador		;87ba
se_esconde:
	ld hl,08dc0h		;87bc   ; la tarima, sin nadie
	call pone_en_ix		;87bf
	ld (ix+007h),000h		;87c2   ; vuelta a empezar
	call azar		;87c6   ; tarda lo que diga el azar
	ld (ix+002h),a		;87c9   ; a su reloj
	jr fin_juega		;87cc
sigue_lanzador:
	inc (ix+007h)		;87ce   ; el paso siguiente
	bit 0,(ix+00bh)		;87d1   ; a que lado
	jr z,pone_lanzador		;87d5   ; a la izquierda
	ld de,00008h		;87d7   ; el otro dibujo
	add hl,de			;87da
pone_lanzador:
	call pone_en_ix		;87db   ; cuatro filas de dos
fin_juega:
	call mueve_jugador		;87de   ; ahora, el jugador
	ld a,(0ea98h)		;87e1   ; demostracion?
	or a			;87e4
	ret nz			;87e5   ; no cuenta puntos
	jp cuenta_puntos		;87e6   ; los puntos

; ----------------------------------------------------------------------
; ===== EL JUGADOR =====
; ----------------------------------------------------------------------
mueve_jugador:		; Estados: 0 en el suelo, 1 en un poste, 2 salta, 3 salta contra el borde y 4 cae
	ld hl,0e110h		;87e9
	call de_quien		;87ec   ; de quien juega
	push hl			;87ef   ; a IX
	pop ix		;87f0
	call le_toca		;87f2   ; le toca?
	ret nz			;87f5   ; no
	jr nc,vivo		;87f6   ; vivo
fin_de_ronda:
	ld a,078h		;87f8   ; dos segundos
	ld (0ea76h),a		;87fa
	dec (ix+000h)		;87fd   ; el jugador se para
sigue_partida:		; El paso siguiente de la partida
	ld hl,0ea42h		;8800   ; el paso
	inc (hl)			;8803
	ret			;8804
vivo:
	ld a,(ix+014h)		;8805   ; platos puestos
	cp 013h		;8808   ; 19: la ronda esta hecha
	jr nz,segun_estado		;880a   ; faltan platos
	call baja_poste		;880c   ; baja del poste
	ld a,(ix+007h)		;880f
	or a			;8812
	ret nz			;8813   ; todavia no
	ld (ix+005h),000h		;8814   ; de frente
	call sprites_jugador		;8818   ; sus sprites
	jr fin_de_ronda		;881b   ; fin de la ronda
segun_estado:
	ld c,(ix+007h)		;881d
	ld a,c			;8820
	cp 004h		;8821   ; 4
	jp z,cayendo		;8823   ; cae
	bit 1,c		;8826   ; 2 o 3
	jp nz,salta		;8828   ; salta
	ld b,(ix+00ah)		;882b   ; los mandos
	ld a,b			;882e
	and 005h		;882f   ; derecha o izquierda
	jr z,mira_disparo_1		;8831
	ld (ix+00bh),a		;8833   ; recuerda hacia donde mira
mira_disparo_1:
	ld a,c			;8836
	or a			;8837
	jr nz,mira_mandos		;8838   ; en el poste no se salta
	ld a,b			;883a
	or a			;883b
	jp z,parado		;883c   ; sin pulsar nada: parado
	and 0c0h		;883f   ; disparo
	jr nz,empieza_salto		;8841   ; salta
mira_mandos:
	ld a,b			;8843
	and 005h		;8844   ; derecha o izquierda
	jr nz,anda		;8846
	bit 1,b		;8848   ; arriba
	jr nz,arriba		;884a
	bit 3,b		;884c   ; abajo
	jp nz,abajo		;884e
	ret			;8851
empieza_salto:
	ld a,048h		;8852   ; saltando a la derecha
	bit 0,(ix+00bh)		;8854   ; hacia donde mira
	jr nz,da_salto		;8858
	ld a,040h		;885a   ; a la izquierda
da_salto:
	ld (ix+005h),a		;885c
	ld a,b			;885f
	ld bc,00202h		;8860   ; estado 2
	and 005h		;8863   ; con la direccion pulsada
	jr nz,pone_estado_j		;8865
	inc b			;8867   ; sin ella, estado 3: salta en el sitio
pone_estado_j:
	jp pone_estado		;8868
anda:
	dec c			;886b   ; en un poste
	jr z,deja_poste		;886c
	ld a,(ix+004h)		;886e
	bit 2,b		;8871   ; izquierda?
	ld bc,00000h		;8873   ; sin avanzar
	jr nz,anda_izquierda		;8876
	cp 0e8h		;8878   ; el borde derecho
	jp nc,pies_derecha		;887a   ; mueve las piernas y no avanza
	jp derecha		;887d   ; dos puntos a la derecha
anda_izquierda:
	cp 009h		;8880   ; el borde izquierdo
	jp c,pies_izquierda		;8882
	jp izquierda		;8885   ; dos puntos a la izquierda
deja_poste:		; Del poste al suelo, solo a la altura de un piso
	ld a,(ix+003h)		;8888
	ld d,097h		;888b   ; el piso de abajo
	cp d			;888d
	jr nc,altura_piso		;888e
	ld d,05fh		;8890   ; el del medio
	cp d			;8892
	jr nc,altura_piso		;8893
	ld d,027h		;8895   ; el de arriba
	cp d			;8897
	ret c			;8898   ; mas arriba no hay suelo
altura_piso:
	push af			;8899
	ld a,008h		;889a   ; ocho puntos de margen
	add a,d			;889c
	pop de			;889d
	cp d			;889e
	ret c			;889f   ; entre dos pisos: no se suelta
	ld h,a			;88a0
	ld a,0f8h		;88a1   ; un paso a la izquierda
	bit 2,b		;88a3
	jr nz,suelta		;88a5
	neg		;88a7   ; o a la derecha
suelta:
	ld l,(ix+004h)		;88a9
	add a,l			;88ac
	ld l,a			;88ad
	call pone_sitio		;88ae   ; su sitio nuevo
	call al_suelo		;88b1   ; en el suelo
	jp parado		;88b4   ; parado
arriba:
	dec c			;88b7   ; en un poste
	jr z,trepa		;88b8
	ld a,(ix+016h)		;88ba   ; lo que tiene detras de la cabeza
	cp 06bh		;88bd   ; la mitad derecha de un poste
	ret nz			;88bf
agarra_poste:
	ld (ix+007h),001h		;88c0   ; en el poste
	jp centra		;88c4   ; centrado en el
trepa:
	ld (ix+001h),004h		;88c7   ; un paso cada cuatro cuadros
	ld a,(ix+017h)		;88cb   ; lo que tiene encima
	cp 06ah		;88ce   ; mas poste
	jp z,trepa_paso		;88d0   ; sube
	cp 0a9h		;88d3   ; de 0xA9 a 0xD8: un plato
	jr c,pone_plato		;88d5
	and 00fh		;88d7   ; que dibujo es, sin mirar el color
	jr z,da_cuerda		;88d9   ; ninguno
	cp 009h		;88db   ; firme o algo inclinado
	jr nc,da_cuerda		;88dd
	ld a,(ix-007h)		;88df   ; 50 puntos: estaba a punto de caer y tumbado del todo
	add a,005h		;88e2
	ld (ix-007h),a		;88e4
da_cuerda:
	jp gira_plato		;88e7   ; lo hace girar
pone_plato:
	ld a,(ix+00ch)		;88ea   ; lleva un plato?
	or a			;88ed
	ret z			;88ee   ; no
	inc (ix-008h)		;88ef   ; 100 puntos
	inc (ix+014h)		;88f2   ; un plato mas
	ld h,(ix+012h)		;88f5   ; la ficha del poste
	ld l,(ix+013h)		;88f8
	ld de,00006h		;88fb
	add hl,de			;88fe   ; el color del plato
	ld a,(ix+00ch)		;88ff   ; su color
	ld (hl),a			;8902   ; puesto
	ld (ix+005h),060h		;8903   ; el dibujo de ponerlo
	ld (ix+00ch),000h		;8907   ; ya no lo lleva
	ld a,0d1h		;890b   ; fuera de la pantalla
	ld (0eaaah),a		;890d   ; el sprite del plato
	ld hl,09c16h		;8910   ; la musiquilla
	call suena_b		;8913   ; voz B
	call gira_plato		;8916   ; le da cuerda
	ld a,(ix+01bh)		;8919   ; cuantos pisos van abiertos
	ld b,(ix+014h)		;891c   ; cuantos platos
	or a			;891f
	jr z,primer_piso		;8920   ; solo el de abajo
	dec a			;8922
	jr z,segundo_piso		;8923   ; dos
	jr tercer_piso		;8925   ; los tres
primer_piso:
	ld a,b			;8927
	cp 007h		;8928   ; al septimo
	ret nz			;892a   ; todavia no
	ld hl,0e187h		;892b   ; los postes de abajo: el estado
	ld a,(0ea98h)		;892e   ; demostracion?
	or a			;8931
	jr z,elige_poste		;8932
	ld hl,0e1d7h		;8934   ; siempre el sexto poste
	push hl			;8937
	jr sube_uno		;8938
segundo_piso:
	ld a,b			;893a
	cp 00dh		;893b   ; al decimotercero
	ret nz			;893d   ; todavia no
	ld hl,0e1f7h		;893e   ; los del segundo piso
elige_poste:
	push hl			;8941
	call poste_al_azar		;8942   ; uno al azar
sube_uno:
	ld (hl),002h		;8945   ; sube a la fila de arriba
	inc (ix+01bh)		;8947   ; un piso mas
	pop hl			;894a
	inc hl			;894b   ; dos bytes mas alla: la cuerda
	inc hl			;894c
	call poste_al_azar		;894d   ; otro al azar
	ld (hl),004h		;8950   ; se queda en 0x4xx: corta
	ret			;8952
poste_al_azar:		; HL = HL + 16 veces un numero de 0 a 6. El 4 sale el doble que los demas
	call de_quien		;8953   ; de quien juega
	call azar		;8956   ; al azar
	and 007h		;8959   ; de 0 a 7
	cp 007h		;895b
	jr nz,da_poste		;895d
	ld a,004h		;895f   ; el 7 cuenta como 4
da_poste:
	ld de,00010h		;8961   ; 16 bytes por ficha
	jp multiplica		;8964
tercer_piso:
	ld a,b			;8967
	cp 013h		;8968   ; al decimonoveno
	ret nz			;896a   ; faltan
	ld hl,09c07h		;896b   ; la musica de ronda hecha, tres voces
	call suena_a		;896e   ; voz A
	call suena_b		;8971   ; voz B
	call suena_c		;8974   ; voz C
	ld (ix+002h),03ch		;8977   ; un segundo
	inc (ix+02fh)		;897b   ; el lanzador se va
	ld hl,0e130h		;897e   ; lanzador, plato, rueda, cuchillo y huecos
	call de_quien		;8981   ; de quien juega
	ld b,005h		;8984   ; cinco fichas
apaga_objetos:
	ld (hl),000h		;8986   ; parados
	ld de,00010h		;8988   ; la siguiente
	add hl,de			;898b
	djnz apaga_objetos		;898c
	ld b,004h		;898e   ; sus cuatro sprites
	ld hl,0eaaah		;8990   ; desde el del plato
	call esconde		;8993   ; fuera de la pantalla
cuerda_a_todos:
	xor a			;8996
	ld b,015h		;8997   ; los 21 postes
	jp rellena_cuerda		;8999   ; cuerda de sobra para que no caiga ninguno
abajo:
	dec c			;899c
	jp nz,se_agacha		;899d   ; en el suelo: se agacha
baja_poste:
	ld a,(ix+019h)		;89a0   ; lo que tiene debajo
	cp 065h		;89a3   ; suelo?
	jp c,al_suelo		;89a5   ; deja el poste
	ld (ix+001h),003h		;89a8   ; un paso cada tres cuadros
	jp baja_paso		;89ac   ; baja

; ----------------------------------------------------------------------
; ===== LOS PUNTOS =====
; ----------------------------------------------------------------------
cuenta_puntos:		; Lleva las decenas, da la vida extra y mira el record
	ld hl,0e109h		;89af   ; la cifra de las decenas
	call de_quien		;89b2   ; de quien juega
	push hl			;89b5   ; a IX
	pop ix		;89b6
	ld b,004h		;89b8   ; cuatro cifras
	call acarrea		;89ba   ; arregla las cifras
	push hl			;89bd
	inc hl			;89be   ; la cifra de las decenas de millar
	ld a,(hl)			;89bf
	cp 032h		;89c0   ; un 2: 20.000 puntos
	jr nz,mira_record		;89c2   ; no
	bit 0,(ix+006h)		;89c4   ; ya la ha dado?
	jr nz,mira_record		;89c8   ; si: nada mas
	inc (ix+006h)		;89ca   ; una sola por partida
	inc (ix-008h)		;89cd   ; una vida mas
	call pone_vidas		;89d0   ; la dibuja
	ld hl,09c2fh		;89d3   ; su musiquilla
	call suena_c		;89d6   ; voz C
mira_record:
	pop hl			;89d9
	ex de,hl			;89da   ; DE = los puntos
	ld hl,0ea4ch		;89db   ; el record
	push de			;89de
	push hl			;89df
	ld b,005h		;89e0   ; cinco cifras: la sexta es siempre cero
compara_cifra:
	ld a,(de)			;89e2
	cp (hl)			;89e3
	jr nc,cifra_mayor		;89e4   ; puntos >= record en esta cifra
	pop hl			;89e6   ; menos: nada
	pop de			;89e7
	ret			;89e8
cifra_mayor:
	jr nz,nuevo_record		;89e9   ; mas: es record
	inc hl			;89eb
	inc de			;89ec
	djnz compara_cifra		;89ed   ; la siguiente
nuevo_record:
	pop de			;89ef
	pop hl			;89f0
	ld bc,00005h		;89f1   ; cinco cifras
	ldir		;89f4   ; se copia
	ret			;89f6

; ----------------------------------------------------------------------
; ===== EL FINAL DE LA RONDA =====
; ----------------------------------------------------------------------
tras_ronda:		; Espera a la musica y decide: ronda nueva, seguir, o a la portada
	call espera_musica		;89f7   ; hasta que acabe la voz A
	call espera_reloj		;89fa   ; y el reloj
	ld a,(0ea44h)		;89fd   ; como acabo
	dec a			;8a00   ; 1: hay que preparar la ronda
	jr z,tras_prepara		;8a01
	dec a			;8a03   ; 2: sigue la que tenia
	jr z,tras_sigue		;8a04
	ld hl,0e100h		;8a06   ; 3, o la demostracion: todo a cero
	ld bc,00948h		;8a09   ; hasta 0xEA48: vuelve a la portada
	call borra		;8a0c
	jr tras_limpia		;8a0f
tras_sigue:
	inc a			;8a11
tras_prepara:
	ld hl,0ea42h		;8a12   ; el paso de la partida: 0 o 1
	ld (hl),a			;8a15   ; 0xEA42
	inc hl			;8a16
	inc hl			;8a17
	ld (hl),000h		;8a18   ; 0xEA44: el final, para otra vez
tras_limpia:
	jp limpia_todo		;8a1a
guarda_ronda:		; Ronda hecha: pantalla nueva y ronda mas. Muerto: guarda la pantalla y quita una vida
	ld hl,0e2d0h		;8a1d   ; la pantalla guardada
	call de_quien		;8a20   ; de quien juega
	ld bc,002a0h		;8a23   ; 673 bytes
	bit 0,(ix+016h)		;8a26   ; muerto? IX viene de cuenta_puntos
	push af			;8a2a   ; a salvo
	jr nz,guarda_pantalla		;8a2b
	call borra		;8a2d   ; ronda hecha: la borra
	jr mira_muerte		;8a30
guarda_pantalla:
	ld de,01840h		;8a32
	ex de,hl			;8a35   ; de la VRAM a la RAM
	inc bc			;8a36
	call 00059h		;8a37   ; BIOS LDIRMV - Block transfers to memory from VRAM | 673 casillas
mira_muerte:
	pop af			;8a3a
	jr nz,pierde_vida		;8a3b   ; muerto
	ld hl,0e104h		;8a3d   ; las unidades de la ronda
	call de_quien		;8a40   ; de quien juega
	inc (hl)			;8a43   ; en cifras
	dec hl			;8a44
	dec hl			;8a45
	inc (hl)			;8a46   ; y en numero
	ld a,(hl)			;8a47   ; 100?
	cp 064h		;8a48
	jr nz,sigue_fin		;8a4a   ; no
	ld (hl),001h		;8a4c   ; vuelve a la 1
	inc hl			;8a4e   ; "01"
	ld (hl),030h		;8a4f
	inc hl			;8a51
	ld (hl),031h		;8a52
	jr sigue_fin		;8a54
pierde_vida:
	ld hl,0e101h		;8a56   ; las vidas
	push hl			;8a59
	call de_quien		;8a5a
	dec (hl)			;8a5d   ; una menos
	jr nz,mira_otro		;8a5e   ; quedan
	push hl			;8a60
	call pone_player		;8a61   ; "PLAYER ONE" o "PLAYER TWO"
	ld hl,08cf4h		;8a64   ; " GAME OVER"
	ld de,019abh		;8a67   ; fila 13
	ld c,00ah		;8a6a
	call 0005ch		;8a6c   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop hl			;8a6f
mira_otro:
	ld a,(hl)			;8a70
	pop hl			;8a71
	push af			;8a72
	call cambia_jugador		;8a73   ; el otro jugador, si lo hay
	call de_quien		;8a76   ; sus vidas
	pop af			;8a79   ; le quedan vidas a alguno?
	or (hl)			;8a7a
	jr z,todo_acabado		;8a7b   ; a ninguno
	ld a,(hl)			;8a7d
	or a			;8a7e
	call z,cambia_jugador		;8a7f   ; al otro no: sigue este
	jr dos_mas		;8a82
todo_acabado:
	call sigue_fin		;8a84   ; 3: fin de la partida
dos_mas:
	call sigue_fin		;8a87   ; 2: a seguir
sigue_fin:
	ld hl,0ea44h		;8a8a
	inc (hl)			;8a8d
	ret			;8a8e
premio:		; 1.000 puntos por cada tres platos seguidos del mismo color en una fila
	xor a			;8a8f   ; desde la fila de abajo
	call fila_a		;8a90
	ld b,003h		;8a93   ; tres filas
premio_fila:
	push ix		;8a95
	push bc			;8a97
	ld bc,00000h		;8a98   ; C, trios; L, postes vistos; H, el color anterior
	ld de,00010h		;8a9b
	push bc			;8a9e
	pop hl			;8a9f
premio_poste:
	ld a,(ix+006h)		;8aa0   ; el color
	cp (ix+016h)		;8aa3   ; igual que el siguiente?
	jr nz,premio_uno		;8aa6   ; distinto
	cp (ix+026h)		;8aa8   ; y que el otro?
	jr nz,premio_dos		;8aab   ; solo dos
	cp h			;8aad   ; igual que el trio de antes?
	jr z,premio_suma		;8aae   ; no vale: deja la fila
	inc c			;8ab0   ; un trio
	inc b			;8ab1   ; tres
premio_dos:
	inc b			;8ab2
premio_uno:
	inc b			;8ab3   ; cuantos postes salta
	ld h,a			;8ab4   ; recuerda el color
	ld a,l			;8ab5
	add a,b			;8ab6
	ld l,a			;8ab7
	ld a,004h		;8ab8   ; desde el sexto ya no cabe otro trio
	cp l			;8aba
	jr c,premio_suma		;8abb   ; fila acabada
premio_salta:
	add ix,de		;8abd
	djnz premio_salta		;8abf
	jr premio_poste		;8ac1
premio_suma:
	ld hl,0ea9dh		;8ac3   ; los trios
	ld a,(hl)			;8ac6
	add a,c			;8ac7   ; al total
	ld (hl),a			;8ac8
	pop bc			;8ac9
	pop ix		;8aca
	ld de,00070h		;8acc   ; la fila siguiente
	add ix,de		;8acf
	djnz premio_fila		;8ad1
	ld hl,08d12h		;8ad3   ; "NO BONUS"
	ld c,008h		;8ad6
	or a			;8ad8   ; ninguno?
	push af			;8ad9
	jr z,premio_texto		;8ada
	ld hl,08d15h		;8adc   ; "BONUS"
	ld c,005h		;8adf
premio_texto:
	ld de,0196bh		;8ae1   ; fila 11
	call pone_c		;8ae4   ; en la columna 11
	pop af			;8ae7
	jr z,premio_fin		;8ae8
	ld b,a			;8aea   ; cuantos
premio_da:
	push bc			;8aeb
	ld hl,0e107h		;8aec   ; los puntos
	call de_quien		;8aef   ; los millares
	inc (hl)			;8af2   ; 1.000 puntos
	call cuenta_puntos		;8af3   ; por si da vida o record
	ld hl,0ea9eh		;8af6   ; la cifra que ensena
	inc (hl)			;8af9
	pop bc			;8afa
	djnz premio_da		;8afb
	ld de,01971h		;8afd   ; al lado de BONUS
	ld c,004h		;8b00   ; cuatro cifras
	call pone_c		;8b02   ; "n000"
	call pone_puntos		;8b05   ; los puntos
	call pone_record		;8b08   ; el record
premio_fin:
	jp sigue_partida		;8b0b
tras_morir:
	ld hl,0e110h		;8b0e
	call de_quien		;8b11   ; de quien juega
	push hl			;8b14   ; a IX
	pop ix		;8b15
	bit 0,(ix+00fh)		;8b17   ; viene de morir?
	jr nz,resucita		;8b1b
	ld hl,0ea44h		;8b1d   ; no: su primera ronda, hay que prepararla
	dec (hl)			;8b20
	jr premio_fin		;8b21
resucita:
	dec (ix+003h)		;8b23   ; un punto mas arriba
	ld bc,00008h		;8b26   ; desde el dibujo del vaiven
	add hl,bc			;8b29
	dec bc			;8b2a
	call borra		;8b2b   ; siete campos a cero: plato, cuerda y muerte
	call al_suelo		;8b2e   ; en el suelo
	call parado		;8b31   ; parado
	call cuerda_a_todos		;8b34   ; cuerda a los 21 postes
	jr premio_fin		;8b37
fin_partida:
	ld hl,09bfdh		;8b39   ; la musica de fin, dos voces
	call suena_a		;8b3c   ; voz A
	call suena_b		;8b3f   ; voz B
	jr premio_fin		;8b42

; ----------------------------------------------------------------------
; ===== LA ENTRADA =====
; ----------------------------------------------------------------------
entra_andando:
	call izquierda		;8b44   ; dos puntos a la izquierda
	ld a,(ix+004h)		;8b47   ; la x
	cp 002h		;8b4a   ; al llegar a 2, aun fuera de la pantalla
	jr nz,entra_compas		;8b4c
	ld hl,09bf3h		;8b4e   ; la musica de entrada, dos voces
	call suena_a		;8b51   ; voz A
	jp suena_b		;8b54   ; voz B
entra_compas:
	ld a,(0e010h)		;8b57   ; por donde va la musica
	cp 013h		;8b5a   ; en el byte 0x13
	ret nz			;8b5c   ; todavia no
	ld (ix+005h),000h		;8b5d   ; se para de frente
	jr sigue_entrada		;8b61
entra_mira:
	ld a,(0e010h)		;8b63
	cp 01bh		;8b66   ; al acabar la melodia
	ret nz			;8b68   ; todavia no
	ld (ix+005h),008h		;8b69   ; saluda
	ld (ix+002h),03ch		;8b6d   ; un segundo
sigue_entrada:
	ld hl,0ea43h		;8b71
	inc (hl)			;8b74
	ret			;8b75
entra_acaba:
	ld (ix+005h),000h		;8b76   ; de frente
	call sigue_partida		;8b7a
	inc hl			;8b7d
	ld (hl),000h		;8b7e   ; la entrada, para otra vez
	ret			;8b80

; ----------------------------------------------------------------------
; DATOS ini_marcador: repeticiones: 3 vidas, ronda 1, "01", los puntos y el
;   resto a cero
;   0x8b81..0x8b8e  (13 bytes)

; ----------------------------------------------------------------------
; ===== PLANTILLAS =====
; ----------------------------------------------------------------------
DATA_ini_marcador:
	defb 081h,000h,003h,001h,030h,031h,084h,020h,030h,030h,085h,000h,0ffh	; 8b81  ....01. 00...

; ----------------------------------------------------------------------
; DATOS ini_jugador: repeticiones: 32 bytes, la ficha del jugador y la del
;   poste cercano. Empieza en y = 0x9F, x = 0x10 con el color 0x8F: 16 puntos
;   a la izquierda del borde
;   0x8b8e..0x8ba0  (18 bytes)
DATA_ini_jugador:
	defb 081h,000h,002h,000h,081h,09fh,010h,028h,081h,08fh,089h,000h,081h,09fh,078h,08eh	; 8b8e  .......(......x.
	defb 000h,0ffh	; 8b9e

; ----------------------------------------------------------------------
; DATOS ini_postes: repeticiones: las 21 fichas de 16 bytes. Solo lleva
;   escritas la recarga, el reloj y la casilla de cada poste: filas 16, 9 y 2,
;   columnas 3 a 27
;   0x8ba0..0x8c21  (129 bytes)
DATA_ini_postes:
	defb 081h,000h,002h,001h,01ah,003h,08ch,000h,002h,001h,01ah,007h,08ch,000h,002h,001h	; 8ba0  ................
	defb 01ah,00bh,08ch,000h,002h,001h,01ah,00fh,08ch,000h,002h,001h,01ah,013h,08ch,000h	; 8bb0  ................
	defb 002h,001h,01ah,017h,08ch,000h,002h,001h,01ah,01bh,08ch,000h,002h,001h,019h,023h	; 8bc0  ...............#
	defb 08ch,000h,002h,001h,019h,027h,08ch,000h,002h,001h,019h,02bh,08ch,000h,002h,001h	; 8bd0  .....'.....+....
	defb 019h,02fh,08ch,000h,002h,001h,019h,033h,08ch,000h,002h,001h,019h,037h,08ch,000h	; 8be0  ./.....3.....7..
	defb 002h,001h,019h,03bh,08ch,000h,002h,001h,018h,043h,08ch,000h,002h,001h,018h,047h	; 8bf0  ...;.....C.....G
	defb 08ch,000h,002h,001h,018h,04bh,08ch,000h,002h,001h,018h,04fh,08ch,000h,002h,001h	; 8c00  .....K.....O....
	defb 018h,053h,08ch,000h,002h,001h,018h,057h,08ch,000h,002h,001h,018h,05bh,08bh,000h	; 8c10  .S.....W.....[..
	defb 0ffh	; 8c20

; ----------------------------------------------------------------------
; DATOS ini_objetos: repeticiones: 64 bytes, lanzador, plato, rueda y cuchillo
;   0x8c21..0x8c3c  (27 bytes)
DATA_ini_objetos:
	defb 082h,001h,08fh,000h,002h,001h,000h,000h,081h,088h,08bh,000h,002h,001h,083h,000h	; 8c21  ................
	defb 00fh,08ah,000h,001h,001h,083h,000h,00fh,089h,000h,0ffh	; 8c31  ...........

; ----------------------------------------------------------------------
; DATOS ini_record: repeticiones: el record a cero, los 18 pasos de y del
;   salto (-3, -1, 0, 1, 3) y los 18 de x (1, 2, 1)
;   0x8c3c..0x8c51  (21 bytes)
DATA_ini_record:
	defb 084h,020h,030h,030h,0c4h,07dh,0c4h,07fh,082h,000h,084h,001h,084h,003h,001h,001h	; 8c3c  . 00.}..........
	defb 08eh,002h,001h,001h,0ffh	; 8c4c

; ----------------------------------------------------------------------
; DATOS ini_portada: reloj de 0x0202, primera casilla del marco (0x1822), los
;   cuatro tramos (paso y largo), un 1, la ristra de un suelo, otro 1
;   (demostracion) y la direccion del guion (0xEACC)
;   0x8c51..0x8c76  (37 bytes)
DATA_ini_portada:
	defb 002h,002h,022h,018h,07ch,0eah,000h,001h,01bh,000h,020h,015h,0ffh,0ffh,01bh,0ffh	; 8c51  ..".|..... .....
	defb 0e0h,015h,001h,081h,000h,061h,061h,09ah,000h,061h,061h,020h,020h,09eh,000h,020h	; 8c61  .....aa..aa  .. 
	defb 020h,0ffh,001h,0cch,0eah	; 8c71

; ----------------------------------------------------------------------
; DATOS rotulo: MR. CHIN en 18 por 3 casillas
;   0x8c76..0x8cac  (54 bytes)

; ----------------------------------------------------------------------
; ===== TEXTOS =====
; ----------------------------------------------------------------------
DATA_rotulo:
	defb 086h,089h,08bh,000h,000h,000h,000h,090h,093h,095h,086h,000h,086h,09bh,09eh,086h,0a1h,086h	; 8c76  ..................
	defb 087h,08ah,087h,08ch,08eh,000h,000h,091h,000h,096h,098h,099h,09ah,09ch,09fh,087h,0a2h,0a4h	; 8c88  ..................
	defb 088h,000h,088h,08dh,000h,08fh,000h,092h,094h,097h,088h,000h,088h,09dh,0a0h,088h,0a3h,0a5h	; 8c9a  ..................

; ----------------------------------------------------------------------
; DATOS textos_portada: (C) HAL 1984, BY T.GOTO, N.YAMAMURA, la flecha con 1
;   PLAYER y 2 PLAYERS
;   0x8cac..0x8cdc  (48 bytes)
DATA_textos_portada:
	defb 0a8h,020h,048h,041h,04ch,020h,031h,039h,038h,034h,042h,059h,020h,054h,02eh,047h	; 8cac  . HAL 1984BY T.G
	defb 04fh,054h,04fh,04eh,02eh,059h,041h,04dh,041h,04dh,055h,052h,041h,0a7h,020h,031h	; 8cbc  OTON.YAMAMURA. 1
	defb 020h,050h,04ch,041h,059h,045h,052h,032h,020h,050h,04ch,041h,059h,045h,052h,053h	; 8ccc   PLAYER2 PLAYERS

; ----------------------------------------------------------------------
; DATOS flecha: la flecha en la primera linea y nada en la segunda; dos bytes
;   mas alla, al reves
;   0x8cdc..0x8ce0  (4 bytes)
DATA_flecha:
	defb 0a7h,000h,000h,0a7h	; 8cdc

; ----------------------------------------------------------------------
; DATOS textos: HI-, 1P-, 2P-, ROUND, READY!, " GAME OVER", PLAYER ONE, PLAYER
;   TWO y NO BONUS
;   0x8ce0..0x8d1a  (58 bytes)
DATA_textos:
	defb 048h,049h,02dh,031h,050h,02dh,032h,050h,02dh,052h,04fh,055h,04eh,044h,052h,045h	; 8ce0  HI-1P-2P-ROUNDRE
	defb 041h,044h,059h,021h,020h,047h,041h,04dh,045h,020h,04fh,056h,045h,052h,050h,04ch	; 8cf0  ADY! GAME OVERPL
	defb 041h,059h,045h,052h,020h,04fh,04eh,045h,050h,04ch,041h,059h,045h,052h,020h,054h	; 8d00  AYER ONEPLAYER T
	defb 057h,04fh,04eh,04fh,020h,042h,04fh,04eh,055h,053h	; 8d10  WONO BONUS

; ----------------------------------------------------------------------
; DATOS vaivenes: cuatro dibujos para el plato a punto de caer, el inclinado y
;   el firme
;   0x8d1a..0x8d26  (12 bytes)

; ----------------------------------------------------------------------
; ===== TABLAS DEL JUEGO =====
; ----------------------------------------------------------------------
DATA_vaivenes:
	defb 003h,005h,006h,004h	; 8d1a
	defb 001h,003h,004h,002h	; 8d1e
	defb 001h,002h,001h,002h	; 8d22

; ----------------------------------------------------------------------
; DATOS dibujos_plato: 19 dibujos de dos por dos casillas: sin plato y seis
;   por color
;   0x8d26..0x8d72  (76 bytes)
DATA_dibujos_plato:
	defb 000h,000h,06ah,06bh	; 8d26
	defb 0a9h,0aah,06ah,06bh	; 8d2a
	defb 0abh,0ach,06ah,06bh	; 8d2e
	defb 0adh,0aeh,06ah,06bh	; 8d32
	defb 0afh,0b0h,06ah,06bh	; 8d36
	defb 0b1h,0b2h,0b3h,0b4h	; 8d3a
	defb 0b5h,0b6h,0b8h,0b7h	; 8d3e
	defb 0b9h,0bah,06ah,06bh	; 8d42
	defb 0bbh,0bch,06ah,06bh	; 8d46
	defb 0bdh,0beh,06ah,06bh	; 8d4a
	defb 0bfh,0c0h,06ah,06bh	; 8d4e
	defb 0c1h,0c2h,0c3h,0c4h	; 8d52
	defb 0c5h,0c6h,0c8h,0c7h	; 8d56
	defb 0c9h,0cah,06ah,06bh	; 8d5a
	defb 0cbh,0cch,06ah,06bh	; 8d5e
	defb 0cdh,0ceh,06ah,06bh	; 8d62
	defb 0cfh,0d0h,06ah,06bh	; 8d66
	defb 0d1h,0d2h,0d3h,0d4h	; 8d6a
	defb 0d5h,0d6h,0d8h,0d7h	; 8d6e

; ----------------------------------------------------------------------
; DATOS poste: dos casillas vacias y cinco filas de poste. Tambien se compara
;   con ellas
;   0x8d72..0x8d7e  (12 bytes)
DATA_poste:
	defb 000h,000h	; 8d72
	defb 06ah,06bh	; 8d74
	defb 06ah,06bh	; 8d76
	defb 06ah,06bh	; 8d78
	defb 06ah,06bh	; 8d7a
	defb 06ah,06bh	; 8d7c

; ----------------------------------------------------------------------
; DATOS sitios_lanzador: seis sitios: casilla y hacia donde mira
;   0x8d7e..0x8d90  (18 bytes)
DATA_sitios_lanzador:
	defw 01a41h	; 8d7e
	defb 001h	; 8d80
	defw 01a5dh	; 8d81
	defb 004h	; 8d83
	defb 061h	; 8d84
	defb 019h	; 8d85
	defb 001h	; 8d86
	defb 07dh	; 8d87
	defb 019h	; 8d88
	defb 004h	; 8d89
	defb 081h	; 8d8a
	defb 018h	; 8d8b
	defb 001h	; 8d8c
	defb 09dh	; 8d8d
	defb 018h	; 8d8e
	defb 004h	; 8d8f

; ----------------------------------------------------------------------
; DATOS dibujos_lanzador: asomado, con el cuchillo y con la rueda, a cada
;   lado; y la tarima vacia
;   0x8d90..0x8dc8  (56 bytes)
DATA_dibujos_lanzador:
	defb 000h,06dh,06ch,06eh,000h,000h,061h,061h	; 8d90  .mln..aa
	defb 070h,000h,071h,06fh,000h,000h,061h,061h	; 8d98  p.qo..aa
	defb 000h,073h,078h,074h,07bh,079h,061h,07ah	; 8da0  .sxt{yaz
	defb 07dh,000h,07eh,082h,083h,085h,084h,061h	; 8da8  }.~....a
	defb 000h,073h,072h,074h,077h,075h,061h,076h	; 8db0  .srtwuav
	defb 07dh,000h,07eh,07ch,07fh,081h,080h,061h	; 8db8  }.~|...a
	defb 000h,000h,000h,000h,000h,000h,061h,061h	; 8dc0  ......aa

; ----------------------------------------------------------------------
; DATOS rondas: nueve rondas: que huecos lleva y cada cuantos cuadros sale el
;   lanzador
;   0x8dc8..0x8de3  (27 bytes)
DATA_rondas:
	defw 08de3h	; 8dc8  -> DATA_huecos_1
	defb 078h	; 8dca
	defw 08de3h	; 8dcb  -> DATA_huecos_1
	defb 05ah	; 8dcd
	defw 08de3h	; 8dce  -> DATA_huecos_1
	defb 03ch	; 8dd0
	defb 0e7h	; 8dd1
	defb 08dh	; 8dd2
	defb 078h	; 8dd3
	defb 0e7h	; 8dd4
	defb 08dh	; 8dd5
	defb 04bh	; 8dd6
	defb 0e7h	; 8dd7
	defb 08dh	; 8dd8
	defb 02dh	; 8dd9
	defb 0f3h	; 8dda
	defb 08dh	; 8ddb
	defb 078h	; 8ddc
	defb 0f3h	; 8ddd
	defb 08dh	; 8dde
	defb 03ch	; 8ddf
	defb 0f3h	; 8de0
	defb 08dh	; 8de1
	defb 01eh	; 8de2

; ----------------------------------------------------------------------
; DATOS huecos_1: repeticiones: rondas 1 a 3, sin huecos. Detras del 0xFF, la
;   casilla del suelo (0x62)
;   0x8de3..0x8de7  (4 bytes)
DATA_huecos_1:
	defb 08fh,000h,0ffh,062h	; 8de3

; ----------------------------------------------------------------------
; DATOS huecos_2: repeticiones: rondas 4 a 6, un paso cada 120 cuadros. Suelo
;   0x63
;   0x8de7..0x8df3  (12 bytes)
DATA_huecos_2:
	defb 081h,001h,078h,078h,063h,000h,000h,00bh,088h,000h,0ffh,063h	; 8de7  ..xxc......c

; ----------------------------------------------------------------------
; DATOS huecos_3: repeticiones: rondas 7 a 9, un paso cada 60 cuadros y
;   premios. Suelo 0x64
;   0x8df3..0x8dff  (12 bytes)
DATA_huecos_3:
	defb 081h,001h,03ch,03ch,064h,001h,000h,00bh,088h,000h,0ffh,064h	; 8df3  ..<<d......d

; ----------------------------------------------------------------------
; DATOS sitios_hueco: seis sitios en el piso de arriba, seis en el del medio y
;   cuatro abajo, que solo valen para el premio
;   0x8dff..0x8e1f  (32 bytes)
DATA_sitios_hueco:
	defw 01905h,01909h,0190dh,01911h,01915h,01919h	; 8dff
	defw 019e5h,019e9h,019edh,019f1h,019f5h,019f9h	; 8e0b
	defw 01ac5h,01ac9h,01acdh,01ad1h	; 8e17

; ----------------------------------------------------------------------
; DATOS ini_premio: repeticiones: el contador de trios y "0000"
;   0x8e1f..0x8e24  (5 bytes)
DATA_ini_premio:
	defb 081h,000h,084h,030h,0ffh	; 8e1f

; ======================================================================
; CODIGO 0x8e24..0x8f24  (256 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LA INTERRUPCION =====
; ----------------------------------------------------------------------
interrupcion:		; H.TIMI: sprites, platos de una fila, marcadores, sonido y mandos
	call sin_interrupcion		;8e24   ; cierra la suya: LDIRVM y compania hacen `ei`
	ld hl,0eaa2h		;8e27   ; la copia de los sprites
	ld de,01b00h		;8e2a   ; a la tabla de atributos
	ld bc,00018h		;8e2d   ; seis sprites
	call 0005ch		;8e30   ; BIOS LDIRVM - Block transfers to VRAM from memory | a la VRAM
	ld hl,0e110h		;8e33
	call de_quien		;8e36   ; de quien juega
	push hl			;8e39
	pop ix		;8e3a
	push ix		;8e3c   ; a salvo
	bit 0,(hl)		;8e3e   ; hay jugador en marcha?
	jr z,fin_interrupcion		;8e40   ; no: solo sonido y mandos
	call sprites_jugador		;8e42   ; sus sprites, para el cuadro siguiente
	call fila_de_turno		;8e45   ; la fila de postes que toca
	ld b,007h		;8e48   ; siete
pinta_poste:
	ld a,(ix+000h)		;8e4a   ; hay poste?
	or a			;8e4d
	jr z,poste_siguiente		;8e4e
	push bc			;8e50
	ld a,(ix+007h)		;8e51   ; ya dibujado?
	or a			;8e54   ; no: el poste entero
	jr z,estrena_poste		;8e55
	ld a,(ix+005h)		;8e57   ; el dibujo del plato
	ld de,00004h		;8e5a   ; cuatro casillas
	ld hl,08d26h		;8e5d
	call multiplica		;8e60   ; a la tabla de dibujos
	ex de,hl			;8e63
	call lee_sitio		;8e64
	ex de,hl			;8e67   ; su sitio
	ld bc,00202h		;8e68   ; dos por dos
	jr pone_poste		;8e6b
estrena_poste:
	inc (ix+007h)		;8e6d   ; solo una vez
	call lee_sitio		;8e70
	ex de,hl			;8e73
	ld hl,08d72h		;8e74   ; el poste entero
	ld bc,00602h		;8e77   ; seis filas de dos
pone_poste:
	call rectangulo		;8e7a
	pop bc			;8e7d
poste_siguiente:
	ld de,00010h		;8e7e   ; la ficha siguiente
	add ix,de		;8e81
	djnz pinta_poste		;8e83   ; siete
	ld a,(0ea9bh)		;8e85   ; la fila siguiente, para otro cuadro
	inc a			;8e88
	cp 003h		;8e89   ; tres filas
	jr nz,guarda_fila		;8e8b
	xor a			;8e8d
guarda_fila:
	ld (0ea9bh),a		;8e8e
	ld a,(0ea98h)		;8e91   ; demostracion?
	or a			;8e94
	jr nz,fin_interrupcion		;8e95   ; sin marcadores
	call pone_puntos		;8e97   ; los puntos
	call cambia_jugador		;8e9a   ; del otro jugador, si lo hay
	call pone_puntos		;8e9d   ; sus puntos
	call cambia_jugador		;8ea0   ; vuelve a quien jugaba
	call pone_record		;8ea3   ; el record
	ld hl,0e001h		;8ea6   ; el parpadeo del "1P-"
	dec (hl)			;8ea9
	ld a,(hl)			;8eaa
	call pone_marca		;8eab   ; 32 cuadros si y 32 no
fin_interrupcion:
	call musica		;8eae   ; la musica
	call lee_mandos		;8eb1   ; los mandos
	pop ix		;8eb4   ; la ficha del jugador
	ld (ix+00ah),a		;8eb6   ; se los apunta
	ld hl,0e000h		;8eb9
	inc (hl)			;8ebc   ; avisa al bucle
	ret			;8ebd

; ----------------------------------------------------------------------
; ===== PREPARATIVOS =====
; ----------------------------------------------------------------------
prepara:		; RAM, gancho, sonido, SCREEN 2 y letras
	ld bc,00fffh		;8ebe   ; de 0xE000 a 0xEFFF
	ld hl,0e000h		;8ec1
	call borra		;8ec4   ; a cero
	ld (0f3deh),a		;8ec7   ; CNSDFG: sin teclas de funcion
	dec a			;8eca
	ld (0fca9h),a		;8ecb   ; CSRSW: el cursor
	ld c,00ah		;8ece   ; cinco direcciones
	ld de,0f3c7h		;8ed0   ; GRPNAM y siguientes: las tablas de SCREEN 2
	ld hl,08f24h		;8ed3
	ldir		;8ed6
	ld de,0fd9fh		;8ed8   ; H.TIMI
	ld c,003h		;8edb   ; un `jp`
	ldir		;8edd   ; el gancho
	ex de,hl			;8edf   ; sigue leyendo detras
	ld hl,0e009h		;8ee0   ; las tres voces
	call desempaqueta		;8ee3   ; a sus fichas
	call 00072h		;8ee6   ; BIOS INIGRP - Switches to SCREEN 2 (high resolution screen with 256*192 pixels) | SCREEN 2
	call 00069h		;8ee9   ; BIOS CLRSPR - Initialises all sprites | sprites fuera
	ld bc,00107h		;8eec   ; borde negro
	call 00047h		;8eef   ; BIOS WRTVDP - Writes data in the VDP-register
	ld a,0e1h		;8ef2   ; gris sobre negro
	ld bc,01800h		;8ef4   ; los tres tercios
	ld hl,02000h		;8ef7
	call 00056h		;8efa   ; BIOS FILVRM - Fills VRAM with value
	call limpia		;8efd   ; la pantalla vacia
	ld b,002h		;8f00   ; sprites de 16x16
	call pone_sprites		;8f02   ; escribe R#1
	ld hl,(00004h)		;8f05   ; las letras de la BIOS del propio ordenador
	ld de,00000h		;8f08   ; la casilla 0
	ld bc,00800h		;8f0b   ; 256 casillas
a_tres_tercios:		; Repite lo mismo en los tres tercios de la pantalla
	ld a,003h		;8f0e
un_tercio:
	push af			;8f10
	push bc			;8f11
	push hl			;8f12
	push de			;8f13
	call 0005ch		;8f14   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop hl			;8f17
	ld bc,00800h		;8f18   ; el tercio siguiente
	add hl,bc			;8f1b
	ex de,hl			;8f1c
	pop hl			;8f1d
	pop bc			;8f1e
	pop af			;8f1f
	dec a			;8f20
	jr nz,un_tercio		;8f21   ; tres
	ret			;8f23

; ----------------------------------------------------------------------
; DATOS tablas_vdp: nombres 0x1800, colores 0x2000, dibujos 0x0000, atributos
;   0x1B00 y sprites 0x3800
;   0x8f24..0x8f2e  (10 bytes)
DATA_tablas_vdp:
	defw 01800h,02000h,00000h,01b00h,03800h	; 8f24

; ----------------------------------------------------------------------
; DATOS gancho: `jp 0x8E24`, lo que se copia en H.TIMI
;   0x8f2e..0x8f31  (3 bytes)
DATA_gancho:
	defb 0c3h,024h,08eh	; 8f2e

; ----------------------------------------------------------------------
; DATOS ini_voces: repeticiones: 31 cuadros de silencio y las tres voces con
;   volumen 10, octava 4 y duracion 16
;   0x8f31..0x8f48  (23 bytes)
DATA_ini_voces:
	defb 082h,01fh,086h,000h,007h,00ah,004h,010h,08ah,000h,007h,00ah,004h,010h,08ah,000h	; 8f31  ................
	defb 007h,00ah,004h,010h,085h,000h,0ffh	; 8f41

; ----------------------------------------------------------------------
; DATOS sobra_1: 01 01 00 00 9C: nadie los lee
;   0x8f48..0x8f4d  (5 bytes)
DATA_sobra_1:
	defb 001h,001h,000h,000h,09ch	; 8f48

; ======================================================================
; CODIGO 0x8f4d..0x9125  (472 bytes)
; ======================================================================


sin_interrupcion:		; R#1 sin el bit 5
	ld a,(0f3e0h)		;8f4d
	and 0dfh		;8f50   ; bit 5 a cero
	jr escribe_r1		;8f52
con_interrupcion:		; R#1 con el bit 5
	ld a,(0f3e0h)		;8f54
	or 020h		;8f57   ; bit 5 a uno
	jr escribe_r1		;8f59
pone_sprites:		; R#1 con el tamano de sprite que diga B
	ld a,(0f3e0h)		;8f5b
	and 0fch		;8f5e   ; sin el tamano
	or b			;8f60   ; con el nuevo
escribe_r1:
	ld b,a			;8f61   ; el valor
	ld c,001h		;8f62   ; el registro 1
	jp 00047h		;8f64   ; BIOS WRTVDP - Writes data in the VDP-register | a R#1

; ----------------------------------------------------------------------
; ===== SPRITES DEL JUGADOR =====
; ----------------------------------------------------------------------
sprites_jugador:		; Dos sprites encimados y, si lleva plato, el tercero
	ld de,0eaa2h		;8f67   ; el primero
	call pone_sprite		;8f6a   ; y, x, dibujo y color
	push hl			;8f6d
	ld c,002h		;8f6e   ; la misma y y la misma x
	ldir		;8f70   ; dos bytes
	ld a,(hl)			;8f72
	add a,004h		;8f73   ; el dibujo de al lado
	ld (de),a			;8f75   ; cuatro numeros mas
	inc hl			;8f76
	inc de			;8f77
	call copia_borde		;8f78   ; y el mismo bit del borde
	inc de			;8f7b
	pop hl			;8f7c
	ld a,(ix+00ch)		;8f7d   ; lleva plato?
	or a			;8f80
	ret z			;8f81   ; no
	ld b,a			;8f82   ; su color
	ld a,(ix+005h)		;8f83
	cp 068h		;8f86   ; agachado: el plato va aparte
	ret z			;8f88   ; no la mueve aqui
	ld a,(ix+007h)		;8f89
	cp 004h		;8f8c   ; si cae
	jr nz,plato_encima		;8f8e
	ld a,0d1h		;8f90   ; el plato desaparece
	jr pone_plato_s		;8f92
plato_encima:
	ld a,(hl)			;8f94
	add a,0f0h		;8f95   ; 16 puntos mas arriba
pone_plato_s:
	ld (de),a			;8f97
	inc hl			;8f98
	inc de			;8f99
	ld a,(hl)			;8f9a   ; la misma x
	ld (de),a			;8f9b
	inc hl			;8f9c
	inc hl			;8f9d
	inc de			;8f9e
	inc de			;8f9f
	ld a,b			;8fa0
	ld (de),a			;8fa1   ; el color del plato
copia_borde:		; Copia el bit de los 32 puntos a la izquierda y deja el color
	ld a,(hl)			;8fa2
	and 0f0h		;8fa3   ; los cuatro bits altos
	ld b,a			;8fa5
	ld a,(de)			;8fa6
	and 00fh		;8fa7   ; el color que tenia
	or b			;8fa9
	ld (de),a			;8faa
	ret			;8fab
pone_sprite:		; y, x, dibujo y color de la ficha IX al sprite DE
	push ix		;8fac
	pop hl			;8fae
	inc hl			;8faf   ; desde la y
	inc hl			;8fb0
	inc hl			;8fb1
	push hl			;8fb2
	ld bc,00004h		;8fb3   ; cuatro bytes
	ldir		;8fb6
	pop hl			;8fb8
	ret			;8fb9
suelta_objeto:		; Pone en marcha el objeto HL al lado del lanzador
	inc (hl)			;8fba   ; en marcha
	push hl			;8fbb
	call puntos_de		;8fbc   ; donde esta el lanzador, en puntos
	add hl,bc			;8fbf   ; mas lo que diga B hacia abajo
	pop bc			;8fc0
	ld a,(ix+00bh)		;8fc1   ; hacia donde mira
	push ix		;8fc4
	push bc			;8fc6
	pop ix		;8fc7
	ld (ix+00bh),a		;8fc9   ; hacia donde va
	call pone_sitio		;8fcc   ; su sitio
	pop ix		;8fcf
	ret			;8fd1

; ----------------------------------------------------------------------
; ===== MOVIMIENTO =====
; ----------------------------------------------------------------------
salta:
	cp 003h		;8fd2   ; en el sitio?
	jr z,da_paso		;8fd4   ; si
	ld b,a			;8fd6
	bit 0,(ix+00bh)		;8fd7   ; hacia donde
	ld a,(ix+004h)		;8fdb
	jr nz,salta_derecha		;8fde   ; a la derecha
	cp 009h		;8fe0   ; el borde izquierdo
	jr c,contra_borde		;8fe2
	jr salta_paso		;8fe4
salta_derecha:
	cp 0e8h		;8fe6   ; el derecho
	jr c,salta_paso		;8fe8   ; cabe
contra_borde:
	inc b			;8fea   ; sube y baja sin avanzar
salta_paso:
	ld a,b			;8feb
da_paso:
	call arco		;8fec   ; un paso del arco
	ld a,(ix+009h)		;8fef
	or a			;8ff2
	jp z,parado		;8ff3   ; ha acabado: parado
	dec a			;8ff6   ; el primero
	ret nz			;8ff7
	ld hl,09c25h		;8ff8   ; el ruido del salto
suena_b:		; La voz B con el sonido HL
	ld de,0e01ah		;8ffb
	jr suena		;8ffe
suena_a:		; La voz A con el sonido HL
	ld de,0e00ch		;9000
	jr suena		;9003
suena_c:		; La voz C con el sonido HL
	ld de,0e028h		;9005
suena:		; Copia la direccion y el largo; HL queda en el sonido siguiente
	ld bc,00005h		;9008
	push hl			;900b
	push bc			;900c
	ldir		;900d   ; cinco bytes
	ld hl,00007h		;900f   ; la duracion pendiente
	add hl,de			;9012
	ld (hl),001h		;9013   ; empieza ya
	inc hl			;9015
	ld (hl),000h		;9016   ; y el tramo
	pop bc			;9018
	pop hl			;9019
	add hl,bc			;901a   ; el sonido siguiente
	ret			;901b
arco:		; Un paso del salto: 18 pasos, sube 16 puntos, baja 16 y avanza 32
	ld e,(ix+009h)		;901c   ; el paso
	ld d,000h		;901f
	ld hl,0ea52h		;9021   ; lo que sube o baja
	add hl,de			;9024
	ld b,(hl)			;9025
	ld c,000h		;9026
	cp 003h		;9028   ; en el sitio?
	jr z,arco_sigue		;902a   ; sin avanzar
	ld hl,0ea64h		;902c   ; lo que avanza
	add hl,de			;902f
	ld a,(hl)			;9030
	bit 0,(ix+00bh)		;9031   ; hacia donde
	jr nz,arco_x		;9035
	neg		;9037   ; a la izquierda
arco_x:
	ld c,a			;9039
arco_sigue:
	inc e			;903a
	ld a,012h		;903b   ; 18 pasos
	cp e			;903d
	jr nz,arco_guarda		;903e   ; quedan
	ld (ix+007h),d		;9040   ; en el suelo
	ld e,d			;9043
arco_guarda:
	ld (ix+009h),e		;9044   ; apunta el paso
	jr mueve_ix		;9047
cayendo:
	ld bc,00400h		;9049   ; cuatro puntos abajo
mueve_ix:		; Suma B a la y y C a la x. En el borde izquierdo cambia el bit 7 del color, que corre el sprite 32 puntos
	ld a,(ix+003h)		;904c   ; la y
	add a,b			;904f   ; mas B
	ld (ix+003h),a		;9050
	ld d,020h		;9053   ; 32 puntos
	ld a,(ix+004h)		;9055   ; la x
	bit 7,c		;9058   ; a la izquierda?
	jr nz,mueve_izquierda		;905a
	add a,c			;905c
	jr c,pone_corrido		;905d   ; se pasa de 255
	bit 7,(ix+006h)		;905f   ; corrido?
	jr z,guarda_x		;9063   ; no
	cp d			;9065   ; ya asoma entero
	jr c,guarda_x		;9066   ; todavia no
	sub d			;9068   ; 32 menos
	jr quita_corrido		;9069
mueve_izquierda:
	ld b,a			;906b
	ld a,c			;906c   ; en positivo
	neg		;906d
	ld c,a			;906f
	ld a,b			;9070
	sub c			;9071   ; la x menos lo que avanza
	jr nc,guarda_x		;9072   ; cabe
	bit 7,(ix+006h)		;9074   ; corrido?
	jr nz,quita_corrido		;9078   ; si
	add a,d			;907a   ; 32 mas
pone_corrido:
	set 7,(ix+006h)		;907b
	jr guarda_x		;907f
quita_corrido:
	res 7,(ix+006h)		;9081
guarda_x:
	ld (ix+004h),a		;9085
	ret			;9088
trepa_paso:
	ld bc,0fe00h		;9089   ; dos puntos arriba
	jr poste_dibujo		;908c
baja_paso:
	ld bc,00200h		;908e   ; dos puntos abajo
poste_dibujo:
	ld hl,09125h		;9091   ; dos dibujos: 0x50 y 0x58
	ld d,002h		;9094
	jr mueve_y_dibuja		;9096
izquierda:
	ld bc,000feh		;9098   ; dos puntos a la izquierda
pies_izquierda:
	ld hl,09127h		;909b   ; 0x28, 0x30 y 0x38
	jr pies		;909e
derecha:
	ld bc,00002h		;90a0   ; dos puntos a la derecha
pies_derecha:
	ld hl,0912ah		;90a3   ; 0x10, 0x18 y 0x20
pies:
	ld d,003h		;90a6
mueve_y_dibuja:
	push hl			;90a8
	push de			;90a9
	call mueve_ix		;90aa   ; la mueve
	pop de			;90ad
	pop hl			;90ae
dibuja_siguiente:
	call siguiente_dibujo		;90af
pone_dibujo:
	ld (ix+005h),a		;90b2
	ret			;90b5
gira_plato:		; Cuerda nueva: entre 0x700 y 0xAFF
	ld h,(ix+012h)		;90b6   ; la ficha del poste
	ld l,(ix+013h)		;90b9   ; H y L, al reves que en memoria
	ld de,00009h		;90bc   ; su cuerda
	add hl,de			;90bf
	call azar		;90c0
	and 003h		;90c3   ; de 0 a 3
	add a,007h		;90c5   ; de 7 a 10
	ld (hl),a			;90c7
	inc hl			;90c8
	call azar		;90c9   ; la parte baja, al azar
	ld (hl),a			;90cc
	ld (ix+002h),00ah		;90cd   ; diez cuadros quieto
	ld hl,0912dh		;90d1   ; 0x60 y 0x50: dando vueltas al palo
	ld d,002h		;90d4
	jr dibuja_siguiente		;90d6
se_agacha:
	ld a,068h		;90d8   ; agachado
	call pone_dibujo		;90da   ; 0x68
	ld a,(ix+00ch)		;90dd   ; lleva plato?
	or a			;90e0
	ret z			;90e1   ; no
	ld a,(ix+003h)		;90e2
	ld hl,0eaaah		;90e5   ; el sprite del plato
	sub (hl)			;90e8
	cp 010h		;90e9   ; a 16 puntos: aun no ha bajado
	ret nz			;90eb
	ld a,005h		;90ec   ; cinco puntos abajo
	add a,(hl)			;90ee
	ld (hl),a			;90ef
	ret			;90f0
parado:		; De frente al empezar; luego, de lado
	ld a,(ix+00bh)		;90f1   ; hacia donde mira
	or a			;90f4   ; a ningun lado: el dibujo 0
	jr z,pone_dibujo		;90f5
	bit 0,a		;90f7
	ld a,018h		;90f9   ; parado a la derecha
	jr nz,pone_dibujo		;90fb   ; bit 0: derecha
	rlca			;90fd   ; 0x30: a la izquierda
	jr pone_dibujo		;90fe
activa_siete:		; Pone en marcha siete fichas seguidas
	call de_quien		;9100
	ld b,007h		;9103   ; siete
activa_una:
	ld (hl),001h		;9105
	ld de,00010h		;9107   ; la siguiente
	add hl,de			;910a
	djnz activa_una		;910b
	ret			;910d
mira_borde:		; Al salir por la izquierda, el objeto se acaba
	bit 7,(ix+006h)		;910e   ; corrido?
	ret z			;9112   ; no
	ld a,(ix+004h)		;9113
	cp 010h		;9116   ; aun asoma
	ret nc			;9118   ; todavia no
	dec (ix+000h)		;9119   ; se acaba
	ld (ix+003h),0d1h		;911c   ; fuera de la pantalla
	res 7,(ix+006h)		;9120   ; sin corrido
	ret			;9124

; ----------------------------------------------------------------------
; DATOS pies_tabla: los dibujos: trepar, andar a la izquierda, a la derecha,
;   girar el plato y la rueda
;   0x9125..0x9133  (14 bytes)
DATA_pies_tabla:
	defb 050h,058h,028h,030h,038h,010h,018h,020h,060h,050h,084h,084h,088h,088h	; 9125  PX(08.. `P....

; ======================================================================
; CODIGO 0x9133..0x9504  (977 bytes)
; ======================================================================


al_suelo:		; Estado 0, cada dos cuadros
	ld bc,00002h		;9133
pone_estado:		; B, el estado; C, cada cuantos cuadros
	ld (ix+007h),b		;9136
	ld (ix+001h),c		;9139
	ld (ix+002h),c		;913c
	ret			;913f
siguiente_dibujo:		; El dibujo siguiente de una tabla de D
	ld a,(ix+008h)		;9140   ; el que lleva
	inc a			;9143
	cp d			;9144   ; quedan
	jr c,da_siguiente		;9145   ; todavia no
	xor a			;9147   ; vuelta a empezar
da_siguiente:
	ld (ix+008h),a		;9148
	ld d,000h		;914b
	ld e,a			;914d
	add hl,de			;914e   ; a la tabla
	ld a,(hl)			;914f   ; el dibujo
	ret			;9150
le_toca:		; Cuenta el reloj de la ficha. Z si le toca; con acarreo, si esta muerto
	ld a,(ix+000h)		;9151   ; en marcha?
	or a			;9154
	jr nz,cuenta_reloj		;9155
	inc a			;9157   ; no
	ret			;9158
cuenta_reloj:
	dec (ix+002h)		;9159   ; un cuadro menos
	ret nz			;915c
	xor a			;915d
	ld a,(ix+001h)		;915e   ; la recarga
	ld (ix+002h),a		;9161   ; la repone
	bit 0,(ix+00fh)		;9164   ; muerto?
	ret z			;9168   ; no
	xor a			;9169
	scf			;916a   ; acarreo
	ret			;916b
que_fila:		; B = 0 abajo, 1 en medio y 2 arriba
	ld b,000h		;916c
	cp 088h		;916e   ; 0x88: la fila de abajo
	ret nc			;9170
	cp 050h		;9171   ; 0x50: la del medio
	jr nc,una_fila		;9173
	inc b			;9175
una_fila:
	inc b			;9176
	ret			;9177
rellena_cuerda:		; B postes desde la fila A: la cuerda, a 0x3xx como poco
	push bc			;9178
	call fila_a		;9179
	pop bc			;917c
	ld de,00009h		;917d   ; la cuerda
	add hl,de			;9180
rellena_una:
	ld a,(hl)			;9181   ; la parte alta de la cuerda
	or 003h		;9182   ; los dos bits bajos
	ld (hl),a			;9184
	ld e,010h		;9185   ; la ficha siguiente
	add hl,de			;9187
	djnz rellena_una		;9188
	ret			;918a
fila_de_turno:
	ld a,(0ea9bh)		;918b   ; la que toca en este cuadro
fila_a:		; IX = HL = la fila de postes A
	push af			;918e
	ld hl,0e180h		;918f
	call de_quien		;9192   ; de quien juega
	pop af			;9195
	ld de,00070h		;9196   ; 112 bytes por fila
	call multiplica		;9199   ; la fila A
	push hl			;919c
	pop ix		;919d
	ret			;919f
pone_player:		; "PLAYER ONE" o "PLAYER TWO", en la fila 11
	ld de,0196ch		;91a0
	ld hl,08cfeh		;91a3
	ld bc,0000ah		;91a6   ; diez letras
	ld a,(0ea46h)		;91a9   ; quien juega
	or a			;91ac
	jr z,pone_player_1		;91ad
	add hl,bc			;91af
pone_player_1:
	jr pone_c		;91b0
pone_en_ix:		; Cuatro filas de dos en la casilla de la ficha
	ex de,hl			;91b2
	call lee_sitio		;91b3
	ex de,hl			;91b6
	ld bc,00402h		;91b7
rectangulo:		; HL a la VRAM, B filas de C casillas
	push bc			;91ba
	push de			;91bb
	call pone_c		;91bc
	pop de			;91bf
	push hl			;91c0
	ld hl,00020h		;91c1   ; la fila de abajo
	add hl,de			;91c4
	ex de,hl			;91c5   ; treinta y dos casillas mas alla
	pop hl			;91c6
	pop bc			;91c7
	djnz rectangulo		;91c8
	ret			;91ca
pone_marca:		; "1P-" o "2P-"; con el bit 5 de A, tres casillas vacias
	push af			;91cb
	ld hl,08ce3h		;91cc
	ld de,01802h		;91cf
	ld a,(0ea46h)		;91d2
	or a			;91d5   ; el primero
	jr z,marca_parpadea		;91d6
	ld hl,08ce6h		;91d8
	ld de,0180ch		;91db
marca_parpadea:
	pop af			;91de
	bit 5,a		;91df
	jr z,tres_casillas		;91e1   ; la marca
	ld hl,0e10bh		;91e3   ; tres ceros
tres_casillas:
	ld c,003h		;91e6
pone_c:		; C casillas de HL a la VRAM; HL queda detras
	ld b,000h		;91e8
	push bc			;91ea
	push hl			;91eb
	call 0005ch		;91ec   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop hl			;91ef
	pop bc			;91f0
	add hl,bc			;91f1
	ret			;91f2
toca_jugador:		; Acarreo si la ficha IX toca al jugador
	bit 0,(ix+000h)		;91f3   ; en marcha?
	jr z,no_toca		;91f7   ; no
	bit 7,(ix+006h)		;91f9   ; corrido no cuenta
	jr nz,no_toca		;91fd   ; no
toca_y:
	ld hl,0e113h		;91ff   ; la y del jugador
	call de_quien		;9202   ; de quien juega
	ld b,(ix+003h)		;9205   ; la suya
	call cerca		;9208
	ret nc			;920b   ; lejos
	inc hl			;920c
	ld b,(ix+004h)		;920d   ; la x
	jr cerca		;9210
no_toca:
	xor a			;9212
	ret			;9213
cerca:		; Acarreo si hay menos de diez puntos
	ld a,(hl)			;9214
	sub b			;9215   ; la distancia
	bit 7,a		;9216   ; en positivo
	jr z,cerca_mira		;9218
	neg		;921a   ; sin signo
cerca_mira:
	cp 00ah		;921c
	ret			;921e
rueda_poste:		; La rueda: si rueda sobre un poste, cae; si cae y hay suelo, bota
	push af			;921f
	ld a,(ix+007h)		;9220   ; que hace
	or a			;9223   ; rueda
	jr z,rueda_rueda		;9224
	pop bc			;9226
	dec a			;9227   ; cae
	jr z,rueda_suelo		;9228
	ret			;922a   ; bota: nada
rueda_rueda:
	pop af			;922b
rueda_hueco:
	ret nz			;922c   ; no coinciden
	call centra		;922d   ; se centra
	jr rueda_paso		;9230
rueda_suelo:
	ld a,(0eacah)		;9232   ; lo que tiene debajo
	cp 062h		;9235   ; suelo?
	ret c			;9237
	cp 065h		;9238
	ret nc			;923a
	ld hl,09c1bh		;923b   ; el ruido del bote
	call suena_c		;923e
rueda_paso:
	inc (ix+007h)		;9241
	ret			;9244
quita_sprite:		; Fuera el sprite y parada la ficha
	ld (hl),0d1h		;9245
	dec (ix+000h)		;9247
	ret			;924a
cambia_turno:
	ld hl,0ea9ch		;924b
	inc (hl)			;924e
	ret			;924f
casilla_de:		; La casilla de la pantalla donde esta la ficha IX
	call lee_sitio		;9250
	inc h			;9253   ; los sprites salen un punto mas abajo
	ld a,h			;9254
	ld h,l			;9255
	and 0f8h		;9256   ; la fila
	rrca			;9258   ; entre ocho
	rrca			;9259
	rrca			;925a
	srl a		;925b   ; por 32
	rr l		;925d
	srl a		;925f
	rr l		;9261
	srl a		;9263
	rr l		;9265
	ld d,a			;9267
	ld e,l			;9268
	ld a,h			;9269   ; la x
	and 007h		;926a
	cp 004h		;926c   ; la casilla mas cercana
	jr c,casilla_da		;926e
	inc e			;9270
casilla_da:
	ld hl,01800h		;9271   ; la tabla de nombres
	add hl,de			;9274
	ret			;9275
puntos_de:		; De casilla a puntos: H, la y; L, la x
	call lee_sitio		;9276
	ld de,0e800h		;9279   ; menos 0x1800
	add hl,de			;927c
	ld a,h			;927d
	sla l		;927e
	rla			;9280
	sla l		;9281
	rla			;9283
	sla l		;9284
	rla			;9286
	add a,a			;9287   ; por ocho
	add a,a			;9288
	add a,a			;9289
	dec a			;928a   ; un punto menos
	ld h,a			;928b
	ret			;928c
mira_tres_postes:
	push ix		;928d
	pop hl			;928f
	ld de,00015h		;9290
	add hl,de			;9293
	ld b,006h		;9294
	ld de,08d76h		;9296   ; tres filas de poste
compara:		; B casillas iguales? Z si lo son
	ld a,(de)			;9299
	cp (hl)			;929a
	ret nz			;929b   ; en cuanto una no
	inc hl			;929c
	inc de			;929d
	djnz compara		;929e
	xor a			;92a0
	ret			;92a1
lee_detras:		; Las seis casillas de detras de la ficha, a su final
	push ix		;92a2
	pop hl			;92a4
	ld de,00015h		;92a5   ; al final de la ficha
	add hl,de			;92a8
lee_seis:
	push hl			;92a9
	call casilla_de		;92aa   ; donde esta
	pop de			;92ad
lee_bloque:		; Tres filas de dos casillas de la VRAM a DE
	ld bc,00302h		;92ae
	push hl			;92b1
	push de			;92b2
lee_fila:
	push bc			;92b3
	push hl			;92b4
	push de			;92b5
	ld b,000h		;92b6
	push bc			;92b8
	call 00059h		;92b9   ; BIOS LDIRMV - Block transfers to memory from VRAM | dos casillas
	pop bc			;92bc
	pop hl			;92bd
	add hl,bc			;92be
	ex de,hl			;92bf
	pop hl			;92c0
	ld c,020h		;92c1   ; la fila de abajo
	add hl,bc			;92c3
	pop bc			;92c4
	djnz lee_fila		;92c5
	pop de			;92c7
	pop hl			;92c8
	ret			;92c9
cambia_altura:		; Sube o baja de la tarima, una sola vez
	ld a,(ix+00dh)		;92ca   ; ya estaba?
	cp b			;92cd
	ret z			;92ce   ; si: nada
	ld (ix+00dh),b		;92cf
	ld a,(ix+003h)		;92d2   ; la y
	add a,c			;92d5   ; C puntos
	ld (ix+003h),a		;92d6
centra:		; La x, a la casilla mas cercana
	ld b,(ix+004h)		;92d9
	ld a,b			;92dc
	and 007h		;92dd   ; donde cae dentro de la casilla
	cp 004h		;92df
	jr c,centra_da		;92e1   ; la de su izquierda
	ld a,004h		;92e3   ; la de su derecha
	add a,b			;92e5
	ld b,a			;92e6
centra_da:
	ld a,b			;92e7
	and 0f8h		;92e8   ; multiplo de ocho
	ld (ix+004h),a		;92ea
	ret			;92ed
corre_hueco:		; Tapa el hueco A, pasa al siguiente y lo abre. B, el primero; C, el paso
	ld d,(ix+003h)		;92ee   ; la casilla del suelo
	call pone_hueco		;92f1   ; tapa
	add a,c			;92f4   ; el siguiente
	ld d,a			;92f5   ; desde el primero
	sub b			;92f6
	bit 7,a		;92f7   ; cuantos lleva
	jr z,corre_mira		;92f9
	neg		;92fb
corre_mira:
	cp 006h		;92fd   ; seis sitios
	jr nz,abre_hueco		;92ff   ; no
	ld d,b			;9301   ; vuelta al primero
abre_hueco:
	ld a,d			;9302
	ld d,000h		;9303   ; nada
pone_hueco:		; Dos casillas D en el sitio A
	push af			;9305
	push bc			;9306
	push de			;9307
	call sitio_hueco		;9308   ; donde esta
	pop af			;930b
	ld bc,00002h		;930c   ; dos casillas
	call 00056h		;930f   ; BIOS FILVRM - Fills VRAM with value | las pone
	pop bc			;9312
	pop af			;9313
	ret			;9314
pone_premio_en:		; La casilla B encima del sitio A
	push af			;9315
	push bc			;9316
	call sitio_hueco		;9317
	ld de,0ffe0h		;931a   ; la fila de arriba
	add hl,de			;931d
	pop af			;931e
	call 0004dh		;931f   ; BIOS WRTVRM - Writes data in VRAM | la pone
	pop af			;9322
	ret			;9323
sitio_hueco:
	ld hl,08dffh		;9324
	ld de,00002h		;9327   ; una palabra por sitio
	call multiplica		;932a   ; al sitio A
	ld e,(hl)			;932d
	inc hl			;932e
	ld d,(hl)			;932f
	ex de,hl			;9330
	ret			;9331
lee_sitio:		; HL = y, x (o la casilla) de la ficha
	ld h,(ix+003h)		;9332
	ld l,(ix+004h)		;9335
	ret			;9338
pone_sitio:
	ld (ix+003h),h		;9339
	ld (ix+004h),l		;933c
	ret			;933f
limpia_todo:		; Pantalla vacia y sprites fuera
	call limpia		;9340
	ld hl,0eaa2h		;9343
	ld b,006h		;9346   ; seis sprites
esconde:
	ld a,0d1h		;9348   ; 0xD1: debajo de la pantalla
esconde_uno:
	ld (hl),a			;934a
	inc hl			;934b   ; el sprite siguiente
	inc hl			;934c
	inc hl			;934d
	inc hl			;934e
	djnz esconde_uno		;934f
	ret			;9351
limpia:		; Las 768 casillas, a cero
	xor a			;9352
	ld bc,00300h		;9353
	ld hl,01800h		;9356
	jp 00056h		;9359   ; BIOS FILVRM - Fills VRAM with value
espera_musica:		; Si la voz A no ha acabado, sale tambien de quien la llamo
	ld hl,0e00fh		;935c
	ld a,(hl)			;935f
	inc hl			;9360   ; el largo
	cp (hl)			;9361   ; por donde va, y el largo
	ret z			;9362
	pop bc			;9363   ; tira la vuelta
	ret			;9364
espera_reloj:		; Si el reloj no ha llegado a cero, sale tambien de quien la llamo
	ld hl,0ea76h		;9365
	dec (hl)			;9368
	ret z			;9369
	pop bc			;936a   ; tira la vuelta
	ret			;936b
multiplica:		; HL = HL + A x DE
	push hl			;936c
	ld hl,00000h		;936d
	ld b,008h		;9370   ; ocho bits
multiplica_bit:
	add hl,hl			;9372   ; por dos
	rlca			;9373
	jr nc,multiplica_sigue		;9374   ; bit a cero
	add hl,de			;9376   ; suma DE
multiplica_sigue:
	djnz multiplica_bit		;9377
	ex de,hl			;9379
	pop hl			;937a
	add hl,de			;937b
	ret			;937c
desempaqueta:		; Repeticiones: 0x80-0xBE repite el byte siguiente; 0xC1-0xFE, igual, y le enciende el bit 7 desde ahi; 0xFF acaba
	ld b,000h		;937d   ; sin bit 7
desempaqueta_otro:
	ld c,001h		;937f   ; una vez
	ld a,(de)			;9381
	rlca			;9382
	jr nc,desempaqueta_byte		;9383   ; menos de 0x80: tal cual
	rlca			;9385   ; el bit 6
	ld b,080h		;9386   ; bit 7 encendido
	jr c,desempaqueta_cuantos		;9388
	ld b,000h		;938a   ; o apagado
desempaqueta_cuantos:
	ld a,(de)			;938c
	and 03fh		;938d   ; cuantas veces
	jr z,desempaqueta_sigue		;938f   ; cero: solo cambia el bit
	cp 03fh		;9391   ; el final
	ret z			;9393
	ld c,a			;9394
	inc de			;9395
desempaqueta_byte:
	ld a,(de)			;9396
	or b			;9397   ; con el bit 7 que toque
desempaqueta_repite:
	ld (hl),a			;9398
	inc hl			;9399
	dec c			;939a
	jr nz,desempaqueta_repite		;939b
desempaqueta_sigue:
	inc de			;939d
	jr desempaqueta_otro		;939e

; ----------------------------------------------------------------------
; ===== MARCADORES Y AZAR =====
; ----------------------------------------------------------------------
acarrea:		; Arregla B cifras en ASCII hacia la izquierda y quita los ceros de delante
	push bc			;93a0
acarrea_una:
	ld d,000h		;93a1
	ld a,(hl)			;93a3
	cp 03ah		;93a4   ; pasa de 9?
	jr c,acarrea_suma		;93a6   ; no
	sub 00ah		;93a8   ; diez menos
	ld (hl),a			;93aa
	inc d			;93ab   ; me llevo una
acarrea_suma:
	dec hl			;93ac   ; la cifra de la izquierda
	ld a,(hl)			;93ad
	add a,d			;93ae   ; se la suma
	ld (hl),a			;93af
	djnz acarrea_una		;93b0
	pop bc			;93b2
	ld a,(hl)			;93b3   ; la primera
	cp 03ah		;93b4
	jr c,quita_ceros		;93b6
	sub 00ah		;93b8   ; da la vuelta sin avisar
	ld (hl),a			;93ba
quita_ceros:
	push hl			;93bb
quita_uno:
	ld a,(hl)			;93bc
	cp 030h		;93bd   ; un cero delante?
	jr z,borra_cero		;93bf   ; si
	jr nc,quita_fin		;93c1   ; una cifra: acaba
	cp 020h		;93c3
	jr z,quita_otro		;93c5   ; un espacio
	or 030h		;93c7   ; un espacio con algo sumado: a cifra
	ld (hl),a			;93c9
	jr quita_fin		;93ca
borra_cero:
	ld (hl),020h		;93cc
quita_otro:
	inc hl			;93ce
	djnz quita_uno		;93cf
quita_fin:
	pop hl			;93d1
	ret			;93d2
pone_puntos:		; Los puntos de quien juega
	ld hl,0e105h		;93d3
	call de_quien		;93d6   ; de quien juega
	ld de,01805h		;93d9   ; columna 5
	jr z,seis_cifras		;93dc   ; el primero
	ld de,0180fh		;93de   ; columna 15
seis_cifras:
	ld bc,00006h		;93e1
	jp 0005ch		;93e4   ; BIOS LDIRVM - Block transfers to VRAM from memory
pone_record:
	ld hl,0ea4ch		;93e7   ; el record
	ld de,01819h		;93ea   ; columna 25
	jr seis_cifras		;93ed
pone_vidas:		; Una casilla por vida de reserva
	ld hl,0e101h		;93ef
	call de_quien		;93f2   ; de quien juega
	ld a,(hl)			;93f5
	dec a			;93f6   ; la que se juega no se dibuja
	ret z			;93f7
	push hl			;93f8
	ld hl,01ae3h		;93f9   ; fila 23, columna 3
	ld b,000h		;93fc
	ld c,a			;93fe   ; cuantas
	ld a,060h		;93ff   ; la casilla de la vida
	call 00056h		;9401   ; BIOS FILVRM - Fills VRAM with value
	pop hl			;9404
	ret			;9405
azar:		; El registro R, la A que traiga y un byte de memoria
	push hl			;9406
	ld h,a			;9407
	ld a,r		;9408   ; cambia en cada instruccion
	adc a,h			;940a
	ld h,a			;940b
	add a,(hl)			;940c   ; el byte de la direccion que forma con L
	pop hl			;940d
	ret			;940e
borra_vars:		; De 0xE100 a 0xEFFF
	ld bc,00effh		;940f
	ld hl,0e100h		;9412
borra:		; BC + 1 bytes a cero desde HL
	xor a			;9415   ; A = 0
	ld d,h			;9416
	ld e,l			;9417
	inc de			;9418
	ld (hl),a			;9419   ; el primero
	ldir		;941a   ; y los demas detras
	ret			;941c
de_quien:		; HL + 0x4A0 si juega el segundo
	ld a,(0ea46h)		;941d
	or a			;9420   ; el primero
	ret z			;9421
	ld bc,004a0h		;9422   ; 1.184 bytes por jugador
	add hl,bc			;9425
	ret			;9426
cambia_jugador:		; Solo con dos jugadores
	ld a,(0ea45h)		;9427
	or a			;942a
	ret z			;942b   ; solo uno
	ld a,(0ea46h)		;942c
	cpl			;942f   ; 0 o 0xFF
	ld (0ea46h),a		;9430   ; cambia
	ret			;9433
elige:		; Salta a la rutina A de la tabla que va detras del `call`
	add a,a			;9434   ; dos bytes por rutina
	ld e,a			;9435
	ld d,000h		;9436
	pop hl			;9438   ; la vuelta: ahi empieza la tabla
	add hl,de			;9439
	ld e,(hl)			;943a
	inc hl			;943b   ; DE = la rutina
	ld d,(hl)			;943c
	ex de,hl			;943d
	jp (hl)			;943e   ; sin volver a quien llamo

; ----------------------------------------------------------------------
; ===== MENU Y MANDOS =====
; ----------------------------------------------------------------------
menu:		; Un disparo empieza; cualquier direccion cambia entre uno y dos jugadores
	push de			;943f
	ld a,(0e11ah)		;9440   ; los mandos
	ld b,a			;9443   ; a salvo
	and 0cfh		;9444
	jr nz,menu_pulsado		;9446   ; algo pulsado
	ld hl,0ea48h		;9448   ; suelto: ya vale otra vez
	ld (hl),000h		;944b
	pop de			;944d
	ret			;944e
menu_pulsado:
	ld a,b			;944f
	and 0c0h		;9450   ; bits 6 y 7: disparo
	jr z,menu_direccion		;9452   ; una direccion
	ld a,(0ea47h)		;9454   ; cuantos jugadores
	ld (0ea45h),a		;9457
	ld hl,0ea40h		;945a   ; a la partida
	inc (hl)			;945d
	inc hl			;945e
	xor a			;945f   ; desde el principio
	ld (hl),a			;9460
	inc hl			;9461
	ld (hl),a			;9462
	ld (0ea98h),a		;9463   ; se acabo la demostracion
	ld (0e110h),a		;9466   ; el jugador, parado
	pop de			;9469
marcadores_nuevos:
	call limpia_todo		;946a
	ld de,08b81h		;946d   ; tres vidas, ronda 1
	ld hl,0e100h		;9470   ; el del primero
	push de			;9473
	push hl			;9474
	call desempaqueta		;9475   ; el primero
	pop hl			;9478
	pop de			;9479
	call cambia_jugador		;947a   ; el otro, si lo hay
	call de_quien		;947d   ; 0x4A0 mas alla
	call cambia_jugador		;9480   ; vuelve al primero
	jp desempaqueta		;9483   ; el del segundo
menu_direccion:
	ld a,(0ea48h)		;9486
	cp b			;9489   ; sigue pulsada la misma?
	ld a,(0ea47h)		;948a
	jr z,menu_flecha		;948d   ; no cambia
	ld a,b			;948f
	ld (0ea48h),a		;9490   ; la recuerda
	ld hl,0ea47h		;9493
	ld a,(hl)			;9496
	cpl			;9497   ; cambia
	ld (hl),a			;9498   ; 0 o 0xFF
menu_flecha:
	ld hl,08cdch		;9499   ; la flecha arriba
	or a			;949c
	jr z,menu_pone		;949d   ; un jugador
	inc hl			;949f   ; la flecha abajo
	inc hl			;94a0
menu_pone:
	pop de			;94a1
	ld bc,00201h		;94a2   ; dos filas de una casilla
	jp rectangulo		;94a5
lee_mandos:		; B = direcciones en los bits 0 a 3 y disparo en el 6. Con dos jugadores, cada uno el suyo
	ld b,000h		;94a8   ; nada
	ld a,(0ea45h)		;94aa   ; cuantos jugadores
	and a			;94ad   ; 0: uno
	jr z,mando_2		;94ae   ; uno: valen todos
	ld a,(0ea49h)		;94b0   ; con que se dio el primer disparo
	and a			;94b3
	jr z,mando_2		;94b4   ; con el teclado
	inc a			;94b6
	jr z,mando_2		;94b7   ; con nada todavia
	ld hl,0ea46h		;94b9
	dec a			;94bc
	dec a			;94bd
	jr nz,mandos_joystick		;94be   ; con el joystick 2: cada uno el suyo
	ld a,(hl)			;94c0
	and a			;94c1
	jr z,mando_1		;94c2   ; con el joystick 1: el primero, joystick 1 y teclado; el segundo, los tres
mando_2:
	ld a,002h		;94c4   ; joystick 2
	call lee_uno		;94c6
mando_1:
	ld a,001h		;94c9   ; joystick 1
	call lee_uno		;94cb
mando_teclas:
	xor a			;94ce   ; teclado
	call lee_uno		;94cf
	ld a,b			;94d2
	ret			;94d3
mandos_joystick:
	ld a,(hl)			;94d4
	and a			;94d5
	jr z,mando_1		;94d6   ; el primer jugador: joystick 1 y teclado
	ld a,002h		;94d8   ; el segundo: joystick 2 y teclado
	call lee_uno		;94da
	jr mando_teclas		;94dd
lee_uno:		; Suma a B lo que diga el mando A
	push af			;94df
	push bc			;94e0
	call 000d5h		;94e1   ; BIOS GTSTCK - Returns the joystick status | 0 teclado, 1 y 2 joystick
	ld hl,09504h		;94e4   ; de direccion a bits
	ld c,a			;94e7
	ld b,000h		;94e8
	add hl,bc			;94ea   ; la suya
	pop bc			;94eb
	ld a,b			;94ec   ; con lo que hubiera
	or (hl)			;94ed
	ld b,a			;94ee
	pop af			;94ef
	ld c,a			;94f0
	push bc			;94f1
	call 000d8h		;94f2   ; BIOS GTTRIG - Returns current trigger status | el disparo
	pop bc			;94f5
	and a			;94f6
	ret z			;94f7   ; sin pulsar
	ld a,040h		;94f8   ; bit 6
	or b			;94fa
	ld b,a			;94fb
	ld hl,0ea49h		;94fc   ; el primer disparo?
	ld a,(hl)			;94ff
	inc a			;9500   ; no estaba a 0xFF
	ret nz			;9501   ; ya lo hubo
	ld (hl),c			;9502   ; recuerda con que se dio, hasta apagar
	ret			;9503

; ----------------------------------------------------------------------
; DATOS direcciones: de 0 a 8: 1 derecha, 2 arriba, 4 izquierda y 8 abajo
;   0x9504..0x950d  (9 bytes)
DATA_direcciones:
	defb 000h,002h,003h,001h,009h,008h,00ch,004h,006h	; 9504  .........

; ----------------------------------------------------------------------
; DATOS casillas: repeticiones: 89 casillas, de la 0x60 a la 0xB8. Desde
;   0x96ED, las 16 de los platos se leen dos veces mas
;   0x950d..0x975f  (594 bytes)

; ----------------------------------------------------------------------
; ===== DIBUJOS =====
; ----------------------------------------------------------------------
DATA_casillas:
	defb 081h,03ch,07eh,000h,07eh,0c2h,05bh,081h,07eh,03ch,084h,000h,0c4h,07fh,081h,000h	; 950d  .<~.~.[.~<......
	defb 07eh,042h,07eh,084h,000h,001h,07dh,041h,05fh,040h,083h,000h,000h,081h,0c7h,044h	; 951d  ~B~...}A_@.....D
	defb 07ch,094h,000h,03ch,07eh,0c2h,07fh,053h,082h,018h,01ch,084h,000h,084h,001h,084h	; 952d  |..<~..S........
	defb 000h,0c4h,000h,088h,001h,0c8h,000h,082h,000h,001h,003h,087h,000h,001h,003h,03ah	; 953d  ...............:
	defb 07ch,0c1h,040h,050h,018h,03ch,07eh,05ch,081h,03fh,077h,003h,000h,000h,0c1h,000h	; 954d  |.@P.<~\.?w.....
	defb 040h,087h,000h,0c1h,000h,040h,081h,05ch,03eh,003h,00bh,019h,03dh,07fh,03bh,0c1h	; 955d  @....@.\>...=.;.
	defb 07ch,06eh,040h,083h,000h,001h,003h,087h,000h,001h,001h,07ah,081h,0fch,03fh,00fh	; 956d  |n@........z..?.
	defb 027h,043h,001h,023h,0c1h,063h,047h,081h,00fh,01fh,03fh,07eh,0c1h,07dh,073h,047h	; 957d  'C.#.cG...?~.}sG
	defb 081h,00fh,083h,01fh,01eh,00eh,002h,026h,03fh,084h,000h,010h,081h,08bh,07fh,030h	; 958d  .......&?......0
	defb 083h,000h,001h,003h,003h,007h,00fh,00fh,03eh,00dh,007h,00fh,01fh,03fh,07fh,07fh	; 959d  ........>....?..
	defb 07eh,03eh,01eh,00eh,004h,04ch,07eh,00fh,01ch,018h,020h,070h,068h,040h,040h,083h	; 95ad  ~>...L~... ph@@.
	defb 000h,0c1h,000h,040h,087h,000h,0c2h,000h,081h,05eh,03fh,003h,00fh,01bh,03dh,07fh	; 95bd  ...@.....^?...=.
	defb 03bh,038h,01ch,00fh,0c1h,078h,07ch,081h,07eh,0c1h,03fh,04fh,063h,070h,0c3h,078h	; 95cd  ;8...x|.~.?Ocp.x
	defb 081h,078h,070h,040h,064h,081h,0fch,084h,000h,008h,0c1h,051h,07eh,00ch,083h,000h	; 95dd  .xp@d......Q~...
	defb 0c1h,000h,040h,040h,060h,070h,070h,081h,07ch,0c1h,030h,060h,070h,078h,07ch,07eh	; 95ed  ..@@`pp.|.0`px|~
	defb 07eh,081h,07eh,07ch,078h,070h,020h,032h,07eh,081h,0f0h,038h,018h,004h,00eh,016h	; 95fd  ~.~|xp 2~..8....
	defb 002h,002h,081h,0c0h,070h,07ch,085h,03fh,089h,03eh,07eh,0c1h,07eh,0c3h,07fh,081h	; 960d  ....p|.?.>~.~...
	defb 07fh,03eh,084h,000h,0c1h,000h,041h,063h,077h,07fh,082h,07fh,03eh,03eh,01ch,01ch	; 961d  .>....Acw...>>..
	defb 000h,081h,0c0h,070h,07ch,07fh,0c4h,07fh,081h,03ch,01fh,08ah,00fh,083h,01fh,00eh	; 962d  ...p|....<......
	defb 000h,000h,00eh,07ch,0c1h,078h,070h,060h,040h,081h,000h,018h,03ch,083h,07eh,03ch	; 963d  ...|.xp`@...<.~<
	defb 018h,000h,003h,00fh,01fh,03fh,03fh,07fh,07fh,0c2h,07eh,0c5h,07ch,07eh,082h,07fh	; 964d  .....??...~.|~..
	defb 03fh,03fh,01fh,00fh,003h,000h,0c1h,07ch,0c4h,07fh,061h,000h,081h,001h,0c1h,000h	; 965d  ??.....|..a.....
	defb 070h,0c5h,07fh,07eh,081h,00ch,038h,0c1h,078h,070h,060h,060h,040h,000h,085h,000h	; 966d  p..~..8.xp``@...
	defb 004h,004h,00ch,038h,0c1h,078h,070h,070h,060h,040h,000h,081h,000h,03eh,03eh,086h	; 967d  ...8.xpp`@...>>.
	defb 03fh,000h,000h,0c2h,07fh,07eh,078h,060h,000h,082h,03eh,0c2h,07eh,084h,03eh,00ch	; 968d  ?....~x`..>.~.>.
	defb 007h,007h,08fh,003h,007h,083h,00fh,007h,003h,000h,000h,0c1h,040h,0c5h,070h,0cch	; 969d  ............@.p.
	defb 060h,0c3h,070h,060h,086h,000h,0c1h,000h,040h,060h,081h,070h,078h,03ch,03eh,01fh	; 96ad  `.p`....@`.px<>.
	defb 01fh,00fh,007h,007h,003h,001h,001h,083h,000h,086h,03eh,0c1h,03eh,0c5h,07eh,07fh	; 96bd  ..........>.>.~.
	defb 07fh,081h,07fh,03eh,0c1h,07fh,001h,03dh,025h,025h,03dh,001h,07fh,040h,070h,07ch	; 96cd  ...>...=%%=..@p|
	defb 07fh,07fh,07ch,070h,040h,081h,03ch,042h,0c1h,019h,021h,021h,019h,081h,042h,03ch	; 96dd  ..|p@.<B..!!..B<
	defb 083h,000h,07fh,01dh,007h,001h,001h,084h,000h,0c1h,07eh,070h,000h,000h,084h,000h	; 96ed  ..........~p....
	defb 07fh,00fh,001h,001h,083h,000h,0c1h,07eh,070h,040h,000h,000h,084h,000h,003h,01fh	; 96fd  .......~p@......
	defb 07fh,00eh,000h,00ch,038h,0c2h,070h,060h,000h,082h,000h,030h,01ch,00fh,00fh,007h	; 970d  ....8.p`...0....
	defb 001h,085h,000h,0c1h,040h,078h,07eh,081h,070h,000h,000h,001h,007h,00fh,01fh,03bh	; 971d  ....@x~.p......;
	defb 07ch,000h,078h,0c2h,07ch,078h,038h,081h,070h,081h,0e0h,07fh,03eh,086h,001h,081h	; 972d  |.x.|x8.p...>...
	defb 080h,000h,0c6h,000h,081h,000h,01eh,03fh,03fh,01fh,01dh,00eh,007h,082h,000h,0c1h	; 973d  .......??.......
	defb 000h,060h,070h,078h,05ch,081h,03eh,081h,0feh,07ch,0c6h,000h,081h,001h,000h,086h	; 974d  .`px\.>..|......
	defb 001h,0ffh	; 975d

; ----------------------------------------------------------------------
; DATOS colores: repeticiones: los colores de las 121 casillas, 0x60 a 0xD8
;   0x975f..0x9820  (193 bytes)
DATA_colores:
	defb 0c8h,051h,088h,071h,085h,016h,083h,011h,085h,01ch,083h,011h,085h,015h,0dbh,001h	; 975f  .Q.q............
	defb 0a0h,021h,0c8h,071h,0c7h,051h,0c4h,07dh,0cdh,071h,0c7h,051h,0c4h,07dh,0cdh,071h	; 976f  .!.q.Q.}.q.Q.}.q
	defb 0c8h,051h,0c9h,05fh,0cbh,051h,0c4h,057h,0c8h,051h,0c5h,071h,0c3h,051h,0c1h,05fh	; 977f  .Q._.Q.W.Q.q.Q._
	defb 0cbh,051h,0c4h,057h,0c8h,051h,0c8h,071h,0c8h,051h,0c9h,07dh,0cbh,051h,0c4h,057h	; 978f  .Q.W.Q.q.Q.}.Q.W
	defb 0c8h,051h,0c5h,071h,0c3h,051h,0c1h,05fh,0cbh,051h,0c4h,057h,0c8h,051h,0f0h,001h	; 979f  .Q.q.Q._.Q.W.Q..
	defb 0f0h,001h,0f0h,001h,0f0h,001h,0f0h,001h,0d0h,001h,088h,041h,088h,061h,0c8h,061h	; 97af  ...........A.a.a
	defb 086h,071h,082h,021h,086h,071h,082h,021h,086h,071h,082h,021h,086h,071h,082h,021h	; 97bf  .q.!.q.!.q.!.q.!
	defb 0b2h,071h,086h,021h,082h,071h,086h,021h,092h,071h,086h,021h,082h,071h,086h,021h	; 97cf  .q.!.q.!.q.!.q.!
	defb 0c6h,021h,082h,021h,0c6h,021h,082h,021h,0c6h,021h,082h,021h,0c6h,021h,082h,021h	; 97df  .!.!.!.!.!.!.!.!
	defb 0f2h,021h,086h,021h,0c2h,021h,086h,021h,0d2h,021h,086h,021h,0c2h,021h,086h,021h	; 97ef  .!.!.!.!.!.!.!.!
	defb 0c6h,051h,082h,021h,0c6h,051h,082h,021h,0c6h,051h,082h,021h,0c6h,051h,082h,021h	; 97ff  .Q.!.Q.!.Q.!.Q.!
	defb 0f2h,051h,086h,021h,0c2h,051h,086h,021h,0d2h,051h,086h,021h,0c2h,051h,086h,021h	; 980f  .Q.!.Q.!.Q.!.Q.!
	defb 0ffh	; 981f

; ----------------------------------------------------------------------
; DATOS sprites: repeticiones: 36 sprites de 16x16
;   0x9820..0x9bee  (974 bytes)
DATA_sprites:
	defb 082h,000h,00bh,01fh,01eh,00fh,005h,001h,000h,001h,001h,084h,000h,00fh,000h,000h	; 9820  ................
	defb 0c1h,068h,07ch,03ch,078h,050h,040h,081h,000h,0c2h,040h,084h,000h,078h,007h,00dh	; 9830  .h|<xP@...@..x..
	defb 00bh,00bh,00eh,00eh,03ch,07dh,07dh,07fh,03fh,001h,01fh,01fh,007h,007h,0c1h,070h	; 9840  ....<}}.?......p
	defb 058h,0c4h,000h,05eh,05fh,05fh,07fh,07eh,040h,07ch,078h,082h,070h,087h,000h,008h	; 9850  X..^__.~@|x.p...
	defb 00bh,006h,000h,000h,001h,000h,000h,00fh,087h,000h,008h,0c1h,068h,030h,000h,081h	; 9860  ............h0..
	defb 000h,0c1h,040h,082h,000h,078h,082h,000h,007h,083h,00fh,03fh,07dh,078h,078h,03fh	; 9870  ..@..x.....?}xx?
	defb 01fh,010h,00fh,007h,083h,000h,0c1h,070h,0c3h,078h,07eh,05fh,00fh,00fh,07eh,07ch	; 9880  .......p.x~_..~|
	defb 004h,078h,082h,070h,082h,000h,084h,00fh,084h,000h,0c1h,060h,040h,083h,000h,01eh	; 9890  .x.p.......`@...
	defb 082h,000h,070h,0c1h,050h,078h,070h,081h,060h,004h,006h,006h,060h,004h,004h,00ch	; 98a0  ..p.Pxp.`...`...
	defb 018h,000h,007h,085h,00fh,007h,037h,077h,081h,0efh,083h,00fh,01fh,01ch,01ch,0c1h	; 98b0  ......7w........
	defb 060h,030h,084h,000h,0c2h,060h,078h,078h,000h,070h,078h,078h,084h,000h,083h,00fh	; 98c0  `0...`xx.pxx....
	defb 007h,003h,000h,000h,001h,003h,003h,000h,010h,018h,00dh,000h,000h,070h,0c1h,050h	; 98d0  .............p.P
	defb 078h,070h,060h,082h,000h,0c2h,000h,084h,000h,081h,0e0h,007h,084h,00fh,007h,00fh	; 98e0  xp`.............
	defb 01fh,03fh,03fh,01fh,00fh,00fh,00eh,001h,000h,0c1h,060h,030h,085h,000h,0c1h,060h	; 98f0  .??.......`0...`
	defb 0c4h,070h,081h,070h,0c1h,060h,040h,084h,000h,083h,007h,003h,008h,00ch,00ch,000h	; 9900  .p.p.`@.........
	defb 030h,060h,086h,000h,0c1h,038h,068h,07ch,078h,070h,082h,000h,004h,006h,004h,082h	; 9910  0`...8h|xp......
	defb 000h,081h,0f0h,000h,003h,084h,007h,01fh,083h,03fh,00fh,083h,01fh,00eh,082h,000h	; 9920  .........?......
	defb 0c1h,070h,058h,0c5h,000h,078h,07ch,07eh,07eh,082h,070h,081h,0e0h,083h,000h,00eh	; 9930  .pX..x|~~.p.....
	defb 00bh,01fh,00fh,006h,020h,060h,060h,000h,020h,020h,030h,018h,083h,000h,0c4h,070h	; 9940  .... ``.  0....p
	defb 084h,000h,007h,003h,083h,000h,078h,007h,00dh,084h,000h,001h,007h,01fh,01fh,001h	; 9950  ......x.........
	defb 00fh,01fh,01fh,000h,000h,0c1h,060h,070h,0c4h,000h,060h,06ch,06eh,077h,0c3h,070h	; 9960  ......`p..`lnw.p
	defb 078h,081h,038h,083h,000h,00eh,00bh,01fh,00fh,007h,000h,000h,001h,001h,084h,000h	; 9970  x.8.............
	defb 007h,000h,000h,0c3h,070h,060h,040h,082h,000h,0c1h,000h,040h,040h,081h,000h,008h	; 9980  ....p`@....@@...
	defb 018h,081h,030h,007h,00dh,085h,000h,007h,084h,00fh,00eh,007h,003h,000h,0c1h,060h	; 9990  ..0............`
	defb 070h,0c4h,000h,070h,078h,07ch,07ch,078h,070h,070h,081h,070h,081h,080h,084h,000h	; 99a0  p..px||xpp.p....
	defb 01dh,017h,03fh,01fh,00fh,000h,000h,020h,060h,020h,000h,000h,00fh,083h,000h,0c3h	; 99b0  ..?.... ` ......
	defb 060h,040h,081h,010h,030h,030h,000h,00ch,006h,084h,000h,00fh,01bh,085h,000h,01fh	; 99c0  `@..00..........
	defb 03fh,07fh,07fh,00eh,00eh,007h,000h,000h,0c1h,040h,0c4h,060h,078h,0c3h,07ch,070h	; 99d0  ?........@.`x.|p
	defb 0c3h,078h,081h,070h,083h,000h,016h,056h,0c1h,05fh,04fh,081h,047h,082h,000h,0c2h	; 99e0  .x.p...V._O.G...
	defb 000h,040h,081h,060h,085h,000h,0c1h,064h,066h,067h,081h,040h,082h,000h,004h,006h	; 99f0  .@.`...dfg.@....
	defb 003h,001h,001h,083h,000h,00fh,01fh,000h,000h,020h,020h,028h,01fh,00fh,01fh,07fh	; 9a00  .........  (....
	defb 03fh,01ch,083h,000h,0c1h,040h,0c3h,060h,018h,081h,03ch,078h,0c1h,070h,070h,078h	; 9a10  ?....@.`..<x.ppx
	defb 07ch,07eh,081h,038h,085h,000h,027h,067h,081h,0e7h,002h,000h,000h,020h,060h,0c1h	; 9a20  |~.8..'g..... `.
	defb 040h,000h,000h,085h,000h,068h,06ah,0c1h,07bh,073h,062h,082h,000h,001h,001h,003h	; 9a30  @....hj.{sb.....
	defb 006h,083h,000h,003h,007h,000h,000h,018h,03ch,01eh,00fh,00fh,083h,07fh,01ch,083h	; 9a40  ........<.......
	defb 000h,0c1h,070h,078h,082h,000h,0c2h,004h,014h,078h,070h,078h,07eh,07ch,081h,038h	; 9a50  ..px.....xpx~|.8
	defb 085h,000h,00ch,00eh,00fh,007h,085h,000h,083h,001h,084h,000h,070h,081h,0f0h,070h	; 9a60  ............p..p
	defb 081h,0e0h,085h,000h,0c2h,000h,0c3h,040h,081h,007h,00fh,010h,030h,030h,03fh,01fh	; 9a70  .......@....00?.
	defb 00fh,01fh,083h,03fh,01fh,007h,082h,000h,0c1h,060h,070h,082h,000h,008h,0c4h,07ch	; 9a80  ...?.....`p....|
	defb 070h,078h,0c3h,07ch,070h,083h,000h,00eh,00fh,00eh,007h,087h,000h,083h,001h,000h	; 9a90  px.|p...........
	defb 000h,030h,070h,0c1h,070h,060h,085h,000h,0c3h,040h,000h,000h,081h,007h,00fh,000h	; 9aa0  .0p.p`...@......
	defb 010h,030h,038h,03fh,01fh,00fh,00fh,083h,01fh,00fh,007h,000h,0c1h,060h,070h,000h	; 9ab0  .08?.........`p.
	defb 008h,0c4h,07ch,078h,07ch,0c3h,07eh,07ch,084h,000h,008h,00ch,00ch,006h,0c2h,000h	; 9ac0  ..|x|.~|........
	defb 040h,081h,040h,000h,083h,001h,000h,000h,002h,003h,013h,030h,070h,081h,0e0h,085h	; 9ad0  @.@........0p...
	defb 000h,0c2h,000h,0c3h,040h,081h,007h,083h,00fh,000h,018h,03fh,07fh,02fh,083h,01fh	; 9ae0  ....@......?./..
	defb 00fh,007h,000h,000h,0c1h,060h,070h,064h,04eh,081h,00eh,01ch,07ch,0c1h,078h,070h	; 9af0  .....`pdN...|.xp
	defb 070h,078h,0c3h,07ch,070h,088h,000h,040h,0c1h,040h,048h,04fh,081h,006h,083h,000h	; 9b00  px.|p..@.@HO....
	defb 03ch,087h,000h,002h,003h,013h,0c1h,073h,020h,000h,082h,000h,078h,085h,000h,007h	; 9b10  <......s ...x...
	defb 00fh,00fh,083h,03fh,018h,03dh,03dh,03ch,086h,000h,0c1h,060h,070h,070h,0c3h,07ch	; 9b20  ...?.==<...`pp.|
	defb 010h,078h,078h,070h,088h,000h,018h,030h,063h,001h,000h,040h,0c2h,040h,089h,000h	; 9b30  .xxp...0c..@.@..
	defb 0c1h,018h,04ch,006h,081h,000h,002h,003h,003h,089h,000h,00ch,084h,01fh,02fh,03fh	; 9b40  ..L.........../?
	defb 01bh,089h,000h,0c4h,078h,074h,06ch,058h,08dh,000h,07fh,01fh,007h,08dh,000h,0c1h	; 9b50  ....xtlX........
	defb 07eh,078h,060h,085h,000h,081h,0c0h,078h,03fh,01fh,00fh,003h,08ah,000h,008h,008h	; 9b60  ~x`....x?.......
	defb 0c2h,07fh,068h,008h,08ah,000h,010h,010h,0c2h,07fh,081h,017h,011h,08ah,000h,003h	; 9b70  ..h.............
	defb 01eh,0c1h,07ch,078h,070h,040h,085h,000h,003h,00fh,01fh,03fh,03eh,07bh,077h,077h	; 9b80  ..|xp@.....?>{ww
	defb 083h,07fh,03eh,03fh,01fh,00fh,003h,0c1h,040h,070h,078h,07ch,081h,03ch,0c1h,05eh	; 9b90  ..>?....@px|.<.^
	defb 0c4h,06eh,05eh,081h,03ch,0c1h,07ch,078h,070h,040h,081h,003h,00fh,01fh,03fh,03ch	; 9ba0  .n^.<.|xp@....?<
	defb 07bh,084h,077h,07bh,03ch,03fh,01fh,00fh,003h,0c1h,040h,070h,078h,07ch,081h,07ch	; 9bb0  {.w{<?....@px|.|
	defb 0c3h,07eh,06eh,06eh,05eh,081h,07ch,0c1h,07ch,078h,070h,040h,082h,000h,008h,00ch	; 9bc0  .~nn^.|.|xp@....
	defb 01ch,010h,012h,007h,04fh,061h,038h,001h,00fh,01eh,00eh,006h,000h,000h,010h,042h	; 9bd0  ....Oa8........B
	defb 070h,03ch,00ch,004h,010h,064h,081h,0ech,010h,038h,030h,050h,040h,0ffh	; 9be0  p<...d...80P@.

; ----------------------------------------------------------------------
; DATOS sonidos: quince sonidos de cinco bytes: direccion, un 0xFE que nadie
;   lee, largo y un cero
;   0x9bee..0x9c39  (75 bytes)

; ----------------------------------------------------------------------
; ===== MELODIAS =====
; ----------------------------------------------------------------------
DATA_sonidos:
	defw 09c39h	; 9bee  -> DATA_mel_partida
	defb 0feh,05ah,000h	; 9bf0
	defb 093h,09ch,0feh	; 9bf3
	defb 01bh,000h,0aeh	; 9bf6
	defb 09ch,0feh,01ch	; 9bf9
	defb 000h,0cah,09ch	; 9bfc
	defb 0feh,01ah,000h	; 9bff
	defb 0e4h,09ch,0feh	; 9c02
	defb 017h,000h,0fbh	; 9c05
	defb 09ch,0feh,019h	; 9c08
	defb 000h,014h,09dh	; 9c0b
	defb 0feh,01bh,000h	; 9c0e
	defb 02fh,09dh,0feh	; 9c11
	defb 012h,000h,041h	; 9c14
	defb 09dh,0feh,008h	; 9c17
	defb 000h,049h,09dh	; 9c1a
	defb 0feh,009h,000h	; 9c1d
	defb 052h,09dh,0feh	; 9c20
	defb 009h,000h,05bh	; 9c23
	defb 09dh,0feh,012h	; 9c26
	defb 000h,06dh,09dh	; 9c29
	defb 0feh,010h,000h	; 9c2c
	defb 07dh,09dh,0feh	; 9c2f
	defb 009h,000h,086h	; 9c32
	defb 09dh,0feh,009h	; 9c35
	defb 000h	; 9c38

; ----------------------------------------------------------------------
; DATOS mel_partida: la de la partida, voz A. El 0x90 del final la hace
;   empezar otra vez
;   0x9c39..0x9c93  (90 bytes)
DATA_mel_partida:
	defb 039h,056h,022h,060h,008h,005h,023h,005h,022h,00ch,023h,003h,005h,022h,00ah,00ch	; 9c39  9V"`..#.".#.."..
	defb 00fh,005h,023h,005h,022h,00ah,00ch,00fh,00ch,023h,005h,005h,022h,003h,00fh,008h	; 9c49  ..#."....#.."...
	defb 00ah,00fh,00ah,00ch,00fh,005h,023h,005h,022h,00ah,00ch,00fh,00ch,023h,005h,005h	; 9c59  ......#."....#..
	defb 022h,005h,023h,005h,022h,00ch,023h,003h,005h,022h,00ah,00ch,00fh,008h,023h,008h	; 9c69  ".#.".#.."....#.
	defb 003h,005h,008h,022h,00ah,00ch,00fh,003h,00fh,008h,00ah,00fh,00ah,00ch,00fh,005h	; 9c79  ..."............
	defb 023h,005h,022h,00ch,00fh,00ah,00ch,00ah,008h,090h	; 9c89  #.".......

; ----------------------------------------------------------------------
; DATOS mel_entrada_a: la entrada, voz A
;   0x9c93..0x9cae  (27 bytes)
DATA_mel_entrada_a:
	defb 03ah,056h,024h,088h,01eh,08ah,00fh,088h,00fh,08ah,00fh,088h,00fh,085h,00fh,083h	; 9c93  :V$.............
	defb 00fh,085h,00fh,088h,00fh,085h,00fh,083h,00fh,085h,030h	; 9ca3  ..........0

; ----------------------------------------------------------------------
; DATOS mel_entrada_b: la entrada, voz B
;   0x9cae..0x9cca  (28 bytes)
DATA_mel_entrada_b:
	defb 03ah,056h,024h,083h,01eh,085h,00fh,083h,00fh,085h,00fh,083h,00fh,023h,08ch,00fh	; 9cae  :V$..........#..
	defb 08ah,00fh,08ch,00fh,08fh,00fh,08ch,00fh,08ah,00fh,08ch,030h	; 9cbe  ...........0

; ----------------------------------------------------------------------
; DATOS mel_fin_a: fin de la partida, voz A
;   0x9cca..0x9ce4  (26 bytes)
DATA_mel_fin_a:
	defb 03ah,056h,024h,085h,01eh,083h,01eh,085h,00fh,085h,00fh,083h,01eh,023h,08ch,00fh	; 9cca  :V$..........#..
	defb 08ch,00fh,08ah,00fh,08fh,00fh,08ch,030h,080h,008h	; 9cda  .......0..

; ----------------------------------------------------------------------
; DATOS mel_fin_b: fin de la partida, voz B
;   0x9ce4..0x9cfb  (23 bytes)
DATA_mel_fin_b:
	defb 03ah,056h,023h,08ah,01eh,088h,01eh,08ah,00fh,08ah,00fh,088h,01eh,085h,00fh,085h	; 9ce4  :V#.............
	defb 00fh,083h,00fh,088h,00fh,085h,030h	; 9cf4

; ----------------------------------------------------------------------
; DATOS mel_ronda_a: ronda hecha, voz A
;   0x9cfb..0x9d14  (25 bytes)
DATA_mel_ronda_a:
	defb 03ah,056h,024h,08ah,008h,08ah,008h,088h,008h,08ah,008h,088h,00fh,085h,008h,083h	; 9cfb  :V$.............
	defb 008h,085h,00fh,085h,008h,088h,008h,08ah,01eh	; 9d0b  .........

; ----------------------------------------------------------------------
; DATOS mel_ronda_b: ronda hecha, voz B
;   0x9d14..0x9d2f  (27 bytes)
DATA_mel_ronda_b:
	defb 03ah,056h,024h,085h,008h,085h,008h,083h,008h,085h,008h,083h,00fh,023h,08ch,008h	; 9d14  :V$..........#..
	defb 08ah,008h,08ch,00fh,08ch,008h,024h,083h,008h,085h,01eh	; 9d24  ......$....

; ----------------------------------------------------------------------
; DATOS mel_ronda_c: ronda hecha, voz C
;   0x9d2f..0x9d41  (18 bytes)
DATA_mel_ronda_c:
	defb 03ah,056h,023h,081h,01eh,085h,01eh,022h,088h,008h,08ah,008h,08fh,008h,08ch,008h	; 9d2f  :V#...."........
	defb 08ah,01eh	; 9d3f

; ----------------------------------------------------------------------
; DATOS mel_plato: poner un plato, voz B
;   0x9d41..0x9d49  (8 bytes)
DATA_mel_plato:
	defb 03ah,056h,024h,060h,004h,008h,009h,00bh	; 9d41  :V$`....

; ----------------------------------------------------------------------
; DATOS mel_bote: la rueda bota, voz C
;   0x9d49..0x9d52  (9 bytes)
DATA_mel_bote:
	defb 056h,024h,070h,010h,00fh,0ffh,049h,082h,01eh	; 9d49  V$p...I..

; ----------------------------------------------------------------------
; DATOS mel_roto: un plato roto, voz C
;   0x9d52..0x9d5b  (9 bytes)
DATA_mel_roto:
	defb 056h,025h,070h,010h,00fh,0ffh,049h,083h,020h	; 9d52  V%p...I. 

; ----------------------------------------------------------------------
; DATOS mel_salto: el salto, voz B
;   0x9d5b..0x9d6d  (18 bytes)
DATA_mel_salto:
	defb 03ah,056h,023h,08ch,005h,024h,083h,005h,085h,005h,088h,005h,08ah,005h,088h,005h	; 9d5b  :V#..$..........
	defb 085h,005h	; 9d6b

; ----------------------------------------------------------------------
; DATOS mel_muerte: la caida, voz A
;   0x9d6d..0x9d7d  (16 bytes)
DATA_mel_muerte:
	defb 03ah,056h,023h,08bh,008h,086h,008h,084h,008h,022h,08ch,008h,08ah,008h,089h,01eh	; 9d6d  :V#......"......

; ----------------------------------------------------------------------
; DATOS mel_vida: vida extra, voz C
;   0x9d7d..0x9d86  (9 bytes)
DATA_mel_vida:
	defb 03ah,056h,024h,060h,008h,007h,00bh,007h,00bh	; 9d7d  :V$`.....

; ----------------------------------------------------------------------
; DATOS mel_golpe: un golpe, voz B
;   0x9d86..0x9d8f  (9 bytes)
DATA_mel_golpe:
	defb 056h,024h,070h,010h,00fh,0ffh,049h,08bh,020h	; 9d86  V$p...I. 

; ----------------------------------------------------------------------
; DATOS demo_jugador: un cuadro, y = 0x9F, x = 0x88, dibujo 0 y color 15
;   0x9d8f..0x9d94  (5 bytes)

; ----------------------------------------------------------------------
; ===== EL GUION DE LA DEMOSTRACION =====
; ----------------------------------------------------------------------
DATA_demo_jugador:
	defb 001h,09fh,088h,000h,00fh	; 9d8f

; ----------------------------------------------------------------------
; DATOS guion: 72 parejas: que se pulsa y cuantos cuadros
;   0x9d94..0x9e24  (144 bytes)
DATA_guion:
	defb 001h,062h,004h,070h,002h,04ch,008h,033h	; 9d94  .b.p.L.3
	defb 009h,00fh,001h,062h,004h,04eh,002h,04ch	; 9d9c  ...b.N.L
	defb 008h,030h,009h,009h,001h,046h,004h,02ch	; 9da4  .0...F.,
	defb 002h,04ch,008h,033h,009h,009h,001h,026h	; 9dac  .L.3...&
	defb 004h,00eh,002h,04ch,008h,033h,009h,006h	; 9db4  ...L.3..
	defb 001h,00ch,004h,08eh,002h,04ch,008h,033h	; 9dbc  .....L.3
	defb 00ch,002h,004h,04ch,001h,02ch,002h,04ch	; 9dc4  ...L.,.L
	defb 008h,030h,00ch,004h,004h,02ah,001h,008h	; 9dcc  .0...*..
	defb 002h,050h,008h,036h,00ch,004h,004h,01eh	; 9dd4  .P.6....
	defb 001h,0ach,002h,078h,003h,018h,002h,050h	; 9ddc  ...x...P
	defb 008h,033h,009h,024h,008h,006h,00ch,002h	; 9de4  .3.$....
	defb 004h,01eh,044h,00ah,004h,02ah,006h,002h	; 9dec  ..D..*..
	defb 002h,04ch,008h,030h,009h,00ch,001h,044h	; 9df4  .L.0...D
	defb 004h,03eh,044h,00eh,004h,026h,002h,050h	; 9dfc  .>D..&.P
	defb 008h,036h,00ch,002h,004h,072h,001h,04ch	; 9e04  .6...r.L
	defb 002h,04ch,008h,033h,004h,050h,001h,02ah	; 9e0c  .L.3.P.*
	defb 003h,002h,002h,04ch,008h,033h,00ch,004h	; 9e14  ...L.3..
	defb 004h,02eh,001h,006h,003h,004h,002h,0ffh	; 9e1c  ........

; ======================================================================
; CODIGO 0x9e24..0x9e77  (83 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LA MUSICA =====
; ----------------------------------------------------------------------
musica:		; Se llama en cada interrupcion
	ld hl,0e00ah		;9e24
	dec (hl)			;9e27   ; al arrancar, 31 cuadros de silencio; luego, uno
	call z,musica_paso		;9e28
	ret			;9e2b
musica_paso:
	ld b,002h		;9e2c   ; de la voz C a la A
una_voz:
	call ficha_voz		;9e2e
	push hl			;9e31   ; a IX
	pop ix		;9e32
	ld a,(ix+00ch)		;9e34   ; le queda duracion?
	or a			;9e37   ; no
	jr z,voz_lee		;9e38
	dec (ix+00ch)		;9e3a   ; un cuadro menos
	jr nz,voz_final		;9e3d   ; sigue la nota
	call calla		;9e3f   ; la calla
voz_lee:
	ld c,(ix+004h)		;9e42   ; lo ultimo que leyo
	call lee_orden		;9e45   ; una orden
	jr c,voz_final		;9e48   ; se acabo la melodia
	or a			;9e4a   ; una nota: ya esta
	jr z,voz_lee		;9e4b   ; una orden sin nota: otra
voz_final:
	ld a,(ix+00ch)		;9e4d
	or a			;9e50   ; callada
	jr z,otra_voz		;9e51
	dec (ix+00dh)		;9e53   ; el tramo que suena
	call z,calla		;9e56   ; la calla antes de acabar
otra_voz:
	dec b			;9e59
	jp p,una_voz		;9e5a   ; las tres
	ld a,001h		;9e5d
	ld (0e00ah),a		;9e5f   ; en el cuadro siguiente, otra vez
	ret			;9e62
lee_orden:
	push bc			;9e63
	call lee_byte		;9e64
	jr c,lee_orden_fin		;9e67   ; no queda nada
	ld c,a			;9e69   ; entero
	rrca			;9e6a   ; los cuatro bits altos
	rrca			;9e6b
	rrca			;9e6c
	and 01eh		;9e6d   ; dos bytes por orden
	ld hl,09e77h		;9e6f
	call salta_a		;9e72   ; a su rutina
lee_orden_fin:
	pop bc			;9e75
	ret			;9e76

; ----------------------------------------------------------------------
; DATOS ordenes: 0 y 8 nota, 1 envolvente, 2 octava, 3 volumen, 4 forma, 5
;   tramo que suena, 6 duracion, 7 con envolvente y 9 vuelta a empezar
;   0x9e77..0x9e8b  (20 bytes)
DATA_ordenes:
	defw 09e96h,09ea9h,09f04h,09f0ch,09f17h	; 9e77
	defw 09f1fh,09f27h,09f2fh,09e96h,09f35h	; 9e81

; ======================================================================
; CODIGO 0x9e8b..0x9fb0  (293 bytes)
; ======================================================================


salta_a:		; Salta a la entrada A de la tabla HL
	push de			;9e8b
	ld e,a			;9e8c
	ld d,000h		;9e8d
	add hl,de			;9e8f
	pop de			;9e90   ; DE como estaba
	ld a,(hl)			;9e91
	inc hl			;9e92
	ld h,(hl)			;9e93
	ld l,a			;9e94   ; HL = la rutina
	jp (hl)			;9e95
nota:		; 0xNN: la nota; 0, silencio. Con el bit 7, detras va la duracion
	ld a,c			;9e96
	and 00fh		;9e97
	jr z,silencio		;9e99   ; silencio
	dec a			;9e9b   ; de 0 a 14
	push bc			;9e9c
	ld c,(ix+007h)		;9e9d   ; la octava
	call tono		;9ea0   ; el tono, al PSG
	pop bc			;9ea3
	ld a,(ix+006h)		;9ea4   ; el volumen
	jr nota_volumen		;9ea7
periodo:		; Los dos bytes del periodo de la envolvente
	call lee_byte		;9ea9
	ld (ix+009h),a		;9eac   ; registro 12
	call lee_byte		;9eaf
	ld (ix+00ah),a		;9eb2   ; registro 11
	ld (ix+00bh),0ffh		;9eb5   ; hay que mandarlo con la nota
	xor a			;9eb9
	ret			;9eba
silencio:
	xor a			;9ebb
nota_volumen:
	ld d,c			;9ebc
	push de			;9ebd
	call pone_volumen		;9ebe   ; al registro de volumen
	pop de			;9ec1
	bit 7,d		;9ec2   ; duracion propia?
	ld a,(ix+008h)		;9ec4   ; la de siempre
	call nz,lee_byte		;9ec7   ; o la que venga detras
	ld (ix+00ch),a		;9eca   ; los cuadros
	ld l,a			;9ecd
	ld h,000h		;9ece   ; el tramo que suena: octavos de la duracion
	ld d,h			;9ed0
	ld e,l			;9ed1
	ld a,(ix+005h)		;9ed2   ; el multiplicador
	or a			;9ed5
	jr nz,nota_por		;9ed6
	ld l,a			;9ed8   ; cero: se calla enseguida
nota_octavos:
	ld b,003h		;9ed9   ; entre ocho
nota_entre_dos:
	srl h		;9edb
	rr l		;9edd
	djnz nota_entre_dos		;9edf
	inc l			;9ee1   ; al menos uno
	ld (ix+00dh),l		;9ee2
	ld a,(ix+00bh)		;9ee5   ; lleva envolvente?
	or a			;9ee8
	jr z,nota_fin		;9ee9   ; no
	ld e,(ix+009h)		;9eeb
	ld a,00ch		;9eee   ; registro 12
	call 00093h		;9ef0   ; BIOS WRTPSG - Writes data to PSG-register
	ld e,(ix+00ah)		;9ef3
	ld a,00bh		;9ef6   ; registro 11
	call 00093h		;9ef8   ; BIOS WRTPSG - Writes data to PSG-register
nota_fin:
	xor a			;9efb
	dec a			;9efc   ; no es cero: ha sonado una nota
	ret			;9efd
nota_por:
	dec a			;9efe
	jr z,nota_octavos		;9eff
	add hl,de			;9f01   ; una vez mas
	jr nota_por		;9f02   ; otra vez
octava:
	ld a,c			;9f04
	and 007h		;9f05
	ld (ix+007h),a		;9f07   ; la octava
	xor a			;9f0a
	ret			;9f0b
volumen:
	ld a,c			;9f0c
	and 00fh		;9f0d
	ld (ix+006h),a		;9f0f   ; cuatro bits
	xor a			;9f12
	ld (ix+00bh),a		;9f13   ; y sin envolvente
	ret			;9f16
forma:		; Al registro 13
	ld a,c			;9f17
	and 00fh		;9f18   ; la forma
	ld e,a			;9f1a
	ld a,00dh		;9f1b
	jr al_psg		;9f1d
tramo:
	ld a,c			;9f1f
	and 00fh		;9f20
	ld (ix+005h),a		;9f22   ; el multiplicador
	xor a			;9f25
	ret			;9f26
duracion:
	call lee_byte		;9f27
	ld (ix+008h),a		;9f2a   ; en cuadros
	xor a			;9f2d
	ret			;9f2e
con_envolvente:		; Volumen 16: manda la envolvente
	ld (ix+006h),010h		;9f2f   ; bit 4
	xor a			;9f33
	ret			;9f34
repite:		; Vuelve al principio de la melodia
	ld (ix+004h),000h		;9f35   ; la posicion
	xor a			;9f39
	ret			;9f3a
tono:		; La nota A de la octava C, a la voz B. Dos notas de doce bits en tres bytes
	push bc			;9f3b
	push af			;9f3c
	ld hl,l9f8ch		;9f3d   ; la tabla, menos dos octavas
	sla c		;9f40   ; por dos
	ld a,c			;9f42   ; 18 bytes por octava
	rlca			;9f43
	rlca			;9f44
	rlca			;9f45
	add a,c			;9f46   ; por nueve
	ld c,a			;9f47
	pop af			;9f48
	push af			;9f49
	and 0feh		;9f4a   ; de dos en dos
	ld b,a			;9f4c
	rrca			;9f4d
	add a,b			;9f4e   ; tres bytes cada dos notas
	add a,c			;9f4f   ; mas la octava
	ld c,a			;9f50
	ld b,000h		;9f51
	add hl,bc			;9f53   ; su sitio
	pop af			;9f54   ; par o impar?
	rrca			;9f55
	jr c,tono_impar		;9f56   ; impar
	ld e,(hl)			;9f58   ; los ocho bits bajos
	inc hl			;9f59
	ld a,(hl)			;9f5a
	rlca			;9f5b
	rlca			;9f5c
	rlca			;9f5d
	rlca			;9f5e
	and 00fh		;9f5f   ; los cuatro altos, en el nibble alto
	ld d,a			;9f61
	jr tono_pone		;9f62
tono_impar:
	inc hl			;9f64
	ld a,(hl)			;9f65
	and 00fh		;9f66   ; los cuatro altos, en el bajo
	ld d,a			;9f68
	inc hl			;9f69
	ld e,(hl)			;9f6a   ; los ocho bajos
tono_pone:
	pop bc			;9f6b
	ld a,b			;9f6c   ; dos registros por voz
	add a,b			;9f6d
	push de			;9f6e
	push af			;9f6f
	call 00093h		;9f70   ; BIOS WRTPSG - Writes data to PSG-register | el bajo
	pop af			;9f73
	pop de			;9f74
	ld e,d			;9f75
	inc a			;9f76
	jp 00093h		;9f77   ; BIOS WRTPSG - Writes data to PSG-register | el alto
calla:
	xor a			;9f7a
pone_volumen:
	and 01fh		;9f7b   ; cinco bits
	ld e,a			;9f7d
	ld a,b			;9f7e
	add a,008h		;9f7f   ; registros 8, 9 y 10
al_psg:
	call 00093h		;9f81   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	xor a			;9f84
	ret			;9f85
ficha_voz:		; HL = 0xE00C + 14 x B
	ld a,b			;9f86
	add a,a			;9f87
	add a,a			;9f88
	add a,a			;9f89
	add a,a			;9f8a
	sub b			;9f8b
L_9F8C:
	sub b			;9f8c   ; menos dos veces: catorce
	ld e,a			;9f8d   ; catorce bytes por voz
	ld d,000h		;9f8e   ; b por catorce
	ld hl,0e00ch		;9f90
	add hl,de			;9f93
	ret			;9f94
lee_byte:		; El byte siguiente de la melodia; con acarreo, no quedan
	push bc			;9f95
	push ix		;9f96
	pop hl			;9f98
	ld e,(hl)			;9f99   ; donde empieza
	inc hl			;9f9a
	ld d,(hl)			;9f9b
	inc hl			;9f9c
	inc hl			;9f9d
	ld a,(hl)			;9f9e   ; el largo
	inc hl			;9f9f
	cp (hl)			;9fa0   ; ha llegado?
	scf			;9fa1
	jr z,lee_byte_fin		;9fa2   ; si
	ld c,(hl)			;9fa4   ; la posicion
	ld a,c			;9fa5
	inc a			;9fa6   ; uno mas
	ld (hl),a			;9fa7
	ld b,000h		;9fa8
	ex de,hl			;9faa
	add hl,bc			;9fab   ; su byte
	ld a,(hl)			;9fac
	or a			;9fad
lee_byte_fin:
	pop bc			;9fae
	ret			;9faf

; ----------------------------------------------------------------------
; DATOS tonos: cuatro octavas, 48 notas de doce bits
;   0x9fb0..0x9ff8  (72 bytes)
DATA_tonos:
	defb 057h,033h,027h,0fah,022h,0cfh,0a7h,022h,081h	; 9fb0  W3'."..".
	defb 05dh,022h,03bh,01bh,021h,0fch,0e0h,011h,0c5h	; 9fb9  ]";.!....
	defb 0ach,011h,094h,07dh,011h,068h,053h,011h,040h	; 9fc2  ...}.hS.@
	defb 02eh,011h,01dh,00dh,010h,0feh,0f0h,000h,0e2h	; 9fcb  .........
	defb 0d6h,000h,0cah,0beh,000h,0b4h,0aah,000h,0a0h	; 9fd4  .........
	defb 097h,000h,08fh,087h,000h,07fh,078h,000h,071h	; 9fdd  ......x.q
	defb 06bh,000h,065h,05fh,000h,05ah,055h,000h,050h	; 9fe6  k.e_.ZU.P
	defb 04ch,000h,047h,043h,000h,040h,03ch,000h,039h	; 9fef  L.GC.@<.9

; ----------------------------------------------------------------------
; DATOS sobra_2: 93 00 AF E6 1F 5F 78 y 58: los siete primeros repiten los de
;   0x9F78; nadie los lee
;   0x9ff8..0xa000  (8 bytes)
DATA_sobra_2:
	defb 093h,000h,0afh,0e6h,01fh,05fh,078h,058h	; 9ff8  ....._xX
