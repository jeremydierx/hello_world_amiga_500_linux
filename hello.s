; =============================================================================
; Hello, World! graphique pour Amiga 500
; Boot direct depuis disquette - Pas besoin d'AmigaOS
; Affichage blanc sur fond noir, centré à l'écran
; =============================================================================

; -----------------------------------------------------------------------------
; Registres hardware custom chips
; -----------------------------------------------------------------------------
CUSTOM          EQU $DFF000

; Registres d'affichage
DIWSTRT         EQU $08E        ; Display window start
DIWSTOP         EQU $090        ; Display window stop
DDFSTRT         EQU $092        ; Data fetch start
DDFSTOP         EQU $094        ; Data fetch stop
BPLCON0         EQU $100        ; Bitplane control 0
BPLCON1         EQU $102        ; Bitplane control 1
BPLCON2         EQU $104        ; Bitplane control 2
BPL1MOD         EQU $108        ; Bitplane modulo odd
BPL2MOD         EQU $10A        ; Bitplane modulo even
BPL1PTH         EQU $0E0        ; Bitplane 1 pointer high
BPL1PTL         EQU $0E2        ; Bitplane 1 pointer low

; Registres Copper
COP1LCH         EQU $080        ; Copper list 1 pointer high
COP1LCL         EQU $082        ; Copper list 1 pointer low
COPJMP1         EQU $088        ; Copper jump strobe 1

; Registres couleurs
COLOR00         EQU $180        ; Couleur 0 (fond)
COLOR01         EQU $182        ; Couleur 1 (texte)

; Registres DMA
DMACON          EQU $096        ; DMA control write
DMACONR         EQU $002        ; DMA control read

; Registres interruptions
INTENA          EQU $09A        ; Interrupt enable
INTENAR         EQU $01C        ; Interrupt enable read
INTREQ          EQU $09C        ; Interrupt request
INTREQR         EQU $01E        ; Interrupt request read

; Bits DMACON
DMAF_SETCLR     EQU $8000
DMAF_COPPER     EQU $0080
DMAF_RASTER     EQU $0100
DMAF_MASTER     EQU $0200

; Bits pour VBlank
INTF_VERTB      EQU $0020       ; Vertical blank interrupt

; -----------------------------------------------------------------------------
; Constantes écran
; -----------------------------------------------------------------------------
SCREEN_WIDTH    EQU 320
SCREEN_HEIGHT   EQU 256
BYTES_PER_LINE  EQU SCREEN_WIDTH/8      ; 40 octets par ligne
SCREEN_SIZE     EQU BYTES_PER_LINE*SCREEN_HEIGHT

; Position du texte (centré)
; "Hello, World!" = 13 caractères x 8 pixels = 104 pixels de large
; Centre horizontal: (320 - 104) / 2 = 108 pixels = 13 octets + 4 bits
TEXT_X          EQU 14                  ; Octet de départ (colonne)
TEXT_Y          EQU 124                 ; Ligne de départ (centre vertical: (256-8)/2)

; -----------------------------------------------------------------------------
; Point d'entrée (appelé par le bootblock)
; -----------------------------------------------------------------------------
        SECTION code,CODE

Start:
        lea     CUSTOM,a5               ; Base des registres custom

        ; Désactiver les interruptions et DMA
        move.w  #$7FFF,INTENA(a5)       ; Désactiver toutes les interruptions
        move.w  #$7FFF,DMACON(a5)       ; Désactiver tout le DMA

        ; Attendre la fin du frame courant (VBlank)
        bsr     WaitVBlank

        ; Calculer l'adresse absolue de l'écran
        lea     Screen(pc),a0
        move.l  a0,d0
        
        ; Patcher la Copper list avec l'adresse de l'écran
        lea     CopperList(pc),a1
        move.w  d0,6(a1)                ; Partie basse (BPL1PTL)
        swap    d0
        move.w  d0,2(a1)                ; Partie haute (BPL1PTH)

        ; Effacer l'écran (remplir de 1 pour fond noir)
        move.l  #SCREEN_SIZE/4-1,d0
.clear:
        move.l  #$FFFFFFFF,(a0)+        ; Remplir de noir (bits à 1)
        dbf     d0,.clear

        ; Dessiner le texte "Hello, World!"
        bsr     DrawText

        ; Configurer l'affichage
        ; BPLCON0: 1 bitplane, couleur activée
        move.w  #$1200,BPLCON0(a5)      ; 1 bitplane + COLOR
        move.w  #$0000,BPLCON1(a5)      ; Pas de scroll
        move.w  #$0000,BPLCON2(a5)      ; Priorité sprites

        ; Configuration de la fenêtre d'affichage (PAL)
        move.w  #$2C81,DIWSTRT(a5)      ; Display start: ligne $2C, colonne $81
        move.w  #$2CC1,DIWSTOP(a5)      ; Display stop: ligne $2C+256, colonne $C1

        ; Configuration du data fetch
        move.w  #$0038,DDFSTRT(a5)      ; Data fetch start
        move.w  #$00D0,DDFSTOP(a5)      ; Data fetch stop

        ; Modulo (0 pour écran standard)
        move.w  #0,BPL1MOD(a5)
        move.w  #0,BPL2MOD(a5)

        ; Installer la Copper list
        lea     CopperList(pc),a0
        move.l  a0,d0
        move.w  d0,COP1LCL(a5)
        swap    d0
        move.w  d0,COP1LCH(a5)

        ; Forcer le redémarrage du Copper
        move.w  d0,COPJMP1(a5)

        ; Activer le DMA nécessaire
        move.w  #DMAF_SETCLR|DMAF_MASTER|DMAF_RASTER|DMAF_COPPER,DMACON(a5)

        ; Boucle infinie
.loop:
        bsr     WaitVBlank
        bra.s   .loop

; -----------------------------------------------------------------------------
; Attendre le VBlank (synchronisation verticale)
; -----------------------------------------------------------------------------
WaitVBlank:
        ; Attendre la fin du VBlank actuel
.wait1:
        move.w  INTREQR(a5),d0
        btst    #5,d0                   ; INTF_VERTB
        beq.s   .wait1
        
        ; Acquitter l'interruption VBlank
        move.w  #INTF_VERTB,INTREQ(a5)
        
        rts

; -----------------------------------------------------------------------------
; Dessiner le texte "Hello, World!" sur l'écran
; -----------------------------------------------------------------------------
DrawText:
        lea     Screen(pc),a0
        lea     Message(pc),a1
        lea     Font8x8(pc),a2

        ; Calculer l'adresse de départ: Screen + (TEXT_Y * 40) + TEXT_X
        move.l  a0,a3
        add.w   #TEXT_Y*BYTES_PER_LINE+TEXT_X,a3

.nextchar:
        moveq   #0,d0
        move.b  (a1)+,d0                ; Lire le caractère
        beq.s   .done                   ; Fin de chaîne

        ; Calculer l'offset dans la police (caractère - 32) * 8
        sub.w   #32,d0
        lsl.w   #3,d0                   ; x8 (8 octets par caractère)

        ; Copier les 8 lignes du caractère
        lea     (a2,d0.w),a4            ; Pointeur vers le glyphe
        move.l  a3,a0                   ; Position courante à l'écran

        ; Inverser les bits car fond noir (1) et texte blanc (0)
        moveq   #7,d1
.copyline:
        move.b  (a4)+,d2
        not.b   d2                      ; Inverser: 1->0 (blanc), 0->1 (noir)
        and.b   d2,(a0)                 ; Effacer les pixels du texte (mettre à 0)
        add.w   #BYTES_PER_LINE,a0      ; Ligne suivante
        dbf     d1,.copyline

        ; Caractère suivant (1 octet à droite)
        addq.w  #1,a3
        bra.s   .nextchar

.done:
        rts

; -----------------------------------------------------------------------------
; Copper list - doit définir le pointeur du bitplane à chaque frame
; -----------------------------------------------------------------------------
        CNOP    0,4                     ; Alignement sur 4 octets
CopperList:
        ; Définir le pointeur du bitplane (sera patché au démarrage)
        dc.w    BPL1PTH,$0000           ; +0: Partie haute (patchée)
        dc.w    BPL1PTL,$0000           ; +4: Partie basse (patchée)
        
        ; Couleurs
        dc.w    COLOR00,$0FFF           ; Couleur 0 = blanc (pour bits à 0)
        dc.w    COLOR01,$0000           ; Couleur 1 = noir (pour bits à 1)
        
        ; Fin de la Copper list (attendre ligne impossible)
        dc.w    $FFFF,$FFFE

; -----------------------------------------------------------------------------
; Message à afficher
; -----------------------------------------------------------------------------
        CNOP    0,2                     ; Alignement sur mot
Message:
        dc.b    "Hello, World!",0
        CNOP    0,2

; -----------------------------------------------------------------------------
; Police bitmap 8x8 (caractères ASCII 32-127)
; Chaque caractère fait 8 octets (8 lignes de 8 pixels)
; -----------------------------------------------------------------------------
        CNOP    0,2                     ; Alignement sur mot
Font8x8:
        ; Espace (32)
        dc.b    $00,$00,$00,$00,$00,$00,$00,$00
        ; ! (33)
        dc.b    $18,$18,$18,$18,$18,$00,$18,$00
        ; " (34)
        dc.b    $6C,$6C,$6C,$00,$00,$00,$00,$00
        ; # (35)
        dc.b    $6C,$6C,$FE,$6C,$FE,$6C,$6C,$00
        ; $ (36)
        dc.b    $18,$3E,$60,$3C,$06,$7C,$18,$00
        ; % (37)
        dc.b    $00,$C6,$CC,$18,$30,$66,$C6,$00
        ; & (38)
        dc.b    $38,$6C,$38,$76,$DC,$CC,$76,$00
        ; ' (39)
        dc.b    $18,$18,$30,$00,$00,$00,$00,$00
        ; ( (40)
        dc.b    $0C,$18,$30,$30,$30,$18,$0C,$00
        ; ) (41)
        dc.b    $30,$18,$0C,$0C,$0C,$18,$30,$00
        ; * (42)
        dc.b    $00,$66,$3C,$FF,$3C,$66,$00,$00
        ; + (43)
        dc.b    $00,$18,$18,$7E,$18,$18,$00,$00
        ; , (44)
        dc.b    $00,$00,$00,$00,$00,$18,$18,$30
        ; - (45)
        dc.b    $00,$00,$00,$7E,$00,$00,$00,$00
        ; . (46)
        dc.b    $00,$00,$00,$00,$00,$18,$18,$00
        ; / (47)
        dc.b    $06,$0C,$18,$30,$60,$C0,$80,$00
        ; 0 (48)
        dc.b    $7C,$C6,$CE,$DE,$F6,$E6,$7C,$00
        ; 1 (49)
        dc.b    $18,$38,$18,$18,$18,$18,$7E,$00
        ; 2 (50)
        dc.b    $7C,$C6,$06,$1C,$30,$66,$FE,$00
        ; 3 (51)
        dc.b    $7C,$C6,$06,$3C,$06,$C6,$7C,$00
        ; 4 (52)
        dc.b    $1C,$3C,$6C,$CC,$FE,$0C,$1E,$00
        ; 5 (53)
        dc.b    $FE,$C0,$FC,$06,$06,$C6,$7C,$00
        ; 6 (54)
        dc.b    $38,$60,$C0,$FC,$C6,$C6,$7C,$00
        ; 7 (55)
        dc.b    $FE,$C6,$0C,$18,$30,$30,$30,$00
        ; 8 (56)
        dc.b    $7C,$C6,$C6,$7C,$C6,$C6,$7C,$00
        ; 9 (57)
        dc.b    $7C,$C6,$C6,$7E,$06,$0C,$78,$00
        ; : (58)
        dc.b    $00,$18,$18,$00,$00,$18,$18,$00
        ; ; (59)
        dc.b    $00,$18,$18,$00,$00,$18,$18,$30
        ; < (60)
        dc.b    $0C,$18,$30,$60,$30,$18,$0C,$00
        ; = (61)
        dc.b    $00,$00,$7E,$00,$00,$7E,$00,$00
        ; > (62)
        dc.b    $30,$18,$0C,$06,$0C,$18,$30,$00
        ; ? (63)
        dc.b    $7C,$C6,$0C,$18,$18,$00,$18,$00
        ; @ (64)
        dc.b    $7C,$C6,$DE,$DE,$DC,$C0,$7C,$00
        ; A (65)
        dc.b    $38,$6C,$C6,$FE,$C6,$C6,$C6,$00
        ; B (66)
        dc.b    $FC,$C6,$C6,$FC,$C6,$C6,$FC,$00
        ; C (67)
        dc.b    $7C,$C6,$C0,$C0,$C0,$C6,$7C,$00
        ; D (68)
        dc.b    $F8,$CC,$C6,$C6,$C6,$CC,$F8,$00
        ; E (69)
        dc.b    $FE,$C0,$C0,$F8,$C0,$C0,$FE,$00
        ; F (70)
        dc.b    $FE,$C0,$C0,$F8,$C0,$C0,$C0,$00
        ; G (71)
        dc.b    $7C,$C6,$C0,$CE,$C6,$C6,$7E,$00
        ; H (72)
        dc.b    $C6,$C6,$C6,$FE,$C6,$C6,$C6,$00
        ; I (73)
        dc.b    $7E,$18,$18,$18,$18,$18,$7E,$00
        ; J (74)
        dc.b    $1E,$06,$06,$06,$C6,$C6,$7C,$00
        ; K (75)
        dc.b    $C6,$CC,$D8,$F0,$D8,$CC,$C6,$00
        ; L (76)
        dc.b    $C0,$C0,$C0,$C0,$C0,$C0,$FE,$00
        ; M (77)
        dc.b    $C6,$EE,$FE,$D6,$C6,$C6,$C6,$00
        ; N (78)
        dc.b    $C6,$E6,$F6,$DE,$CE,$C6,$C6,$00
        ; O (79)
        dc.b    $7C,$C6,$C6,$C6,$C6,$C6,$7C,$00
        ; P (80)
        dc.b    $FC,$C6,$C6,$FC,$C0,$C0,$C0,$00
        ; Q (81)
        dc.b    $7C,$C6,$C6,$C6,$D6,$DE,$7C,$06
        ; R (82)
        dc.b    $FC,$C6,$C6,$FC,$D8,$CC,$C6,$00
        ; S (83)
        dc.b    $7C,$C6,$C0,$7C,$06,$C6,$7C,$00
        ; T (84)
        dc.b    $7E,$18,$18,$18,$18,$18,$18,$00
        ; U (85)
        dc.b    $C6,$C6,$C6,$C6,$C6,$C6,$7C,$00
        ; V (86)
        dc.b    $C6,$C6,$C6,$C6,$6C,$38,$10,$00
        ; W (87)
        dc.b    $C6,$C6,$C6,$D6,$FE,$EE,$C6,$00
        ; X (88)
        dc.b    $C6,$C6,$6C,$38,$6C,$C6,$C6,$00
        ; Y (89)
        dc.b    $66,$66,$66,$3C,$18,$18,$18,$00
        ; Z (90)
        dc.b    $FE,$06,$0C,$18,$30,$60,$FE,$00
        ; [ (91)
        dc.b    $3C,$30,$30,$30,$30,$30,$3C,$00
        ; \ (92)
        dc.b    $C0,$60,$30,$18,$0C,$06,$02,$00
        ; ] (93)
        dc.b    $3C,$0C,$0C,$0C,$0C,$0C,$3C,$00
        ; ^ (94)
        dc.b    $10,$38,$6C,$C6,$00,$00,$00,$00
        ; _ (95)
        dc.b    $00,$00,$00,$00,$00,$00,$00,$FE
        ; ` (96)
        dc.b    $18,$18,$0C,$00,$00,$00,$00,$00
        ; a (97)
        dc.b    $00,$00,$7C,$06,$7E,$C6,$7E,$00
        ; b (98)
        dc.b    $C0,$C0,$FC,$C6,$C6,$C6,$FC,$00
        ; c (99)
        dc.b    $00,$00,$7C,$C6,$C0,$C6,$7C,$00
        ; d (100)
        dc.b    $06,$06,$7E,$C6,$C6,$C6,$7E,$00
        ; e (101)
        dc.b    $00,$00,$7C,$C6,$FE,$C0,$7C,$00
        ; f (102)
        dc.b    $1C,$36,$30,$7C,$30,$30,$30,$00
        ; g (103)
        dc.b    $00,$00,$7E,$C6,$C6,$7E,$06,$7C
        ; h (104)
        dc.b    $C0,$C0,$FC,$C6,$C6,$C6,$C6,$00
        ; i (105)
        dc.b    $18,$00,$38,$18,$18,$18,$3C,$00
        ; j (106)
        dc.b    $06,$00,$0E,$06,$06,$C6,$C6,$7C
        ; k (107)
        dc.b    $C0,$C0,$C6,$CC,$F8,$CC,$C6,$00
        ; l (108)
        dc.b    $38,$18,$18,$18,$18,$18,$3C,$00
        ; m (109)
        dc.b    $00,$00,$EC,$FE,$D6,$C6,$C6,$00
        ; n (110)
        dc.b    $00,$00,$FC,$C6,$C6,$C6,$C6,$00
        ; o (111)
        dc.b    $00,$00,$7C,$C6,$C6,$C6,$7C,$00
        ; p (112)
        dc.b    $00,$00,$FC,$C6,$C6,$FC,$C0,$C0
        ; q (113)
        dc.b    $00,$00,$7E,$C6,$C6,$7E,$06,$06
        ; r (114)
        dc.b    $00,$00,$DC,$E6,$C0,$C0,$C0,$00
        ; s (115)
        dc.b    $00,$00,$7E,$C0,$7C,$06,$FC,$00
        ; t (116)
        dc.b    $30,$30,$7C,$30,$30,$36,$1C,$00
        ; u (117)
        dc.b    $00,$00,$C6,$C6,$C6,$C6,$7E,$00
        ; v (118)
        dc.b    $00,$00,$C6,$C6,$C6,$6C,$38,$00
        ; w (119)
        dc.b    $00,$00,$C6,$C6,$D6,$FE,$6C,$00
        ; x (120)
        dc.b    $00,$00,$C6,$6C,$38,$6C,$C6,$00
        ; y (121)
        dc.b    $00,$00,$C6,$C6,$C6,$7E,$06,$7C
        ; z (122)
        dc.b    $00,$00,$FE,$0C,$38,$60,$FE,$00
        ; { (123)
        dc.b    $0E,$18,$18,$70,$18,$18,$0E,$00
        ; | (124)
        dc.b    $18,$18,$18,$18,$18,$18,$18,$00
        ; } (125)
        dc.b    $70,$18,$18,$0E,$18,$18,$70,$00
        ; ~ (126)
        dc.b    $76,$DC,$00,$00,$00,$00,$00,$00

; -----------------------------------------------------------------------------
; Écran (bitplane) - doit être aligné sur 8 octets pour le DMA
; -----------------------------------------------------------------------------
        CNOP    0,8                     ; Alignement sur 8 octets
Screen:
        dcb.b   SCREEN_SIZE,0

        END
