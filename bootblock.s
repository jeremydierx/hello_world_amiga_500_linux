; =============================================================================
; Bootblock Amiga - Structure correcte pour Kickstart 1.3
; Ce code est chargé automatiquement par le Kickstart au boot
; =============================================================================

        SECTION bootblock,CODE

        ORG     0                       ; Le bootblock commence à l'offset 0

; -----------------------------------------------------------------------------
; En-tête du bootblock (12 octets obligatoires)
; -----------------------------------------------------------------------------
        dc.b    'D','O','S',0           ; +0: Signature "DOS" + type 0 (OFS)
        dc.l    0                       ; +4: Checksum (sera calculé par fix_checksum.py)
        dc.l    880                     ; +8: Pointeur vers le rootblock

; -----------------------------------------------------------------------------
; Code exécutable (commence à l'offset 12)
; Le Kickstart saute ici avec:
;   A1 = IORequest pour trackdisk.device
;   A6 = ExecBase
; -----------------------------------------------------------------------------

; Offsets exec.library
_LVODoIO            EQU -456

; Constantes trackdisk
TD_READ             EQU 2
TD_MOTOR            EQU 9
IO_COMMAND          EQU 28
IO_LENGTH           EQU 36
IO_DATA             EQU 40
IO_OFFSET           EQU 44
IO_ERROR            EQU 31

; Adresse de chargement du programme (en Chip RAM)
LOAD_ADDR           EQU $20000

; Taille du programme à charger
LOAD_SIZE           EQU 512*24          ; 12Ko

; Offset sur la disquette (après le bootblock = 1024 octets)
LOAD_OFFSET         EQU 1024

Boot:
        ; Sauvegarder les registres
        movem.l d0-d7/a0-a6,-(sp)

        ; A1 = IORequest, A6 = ExecBase (passés par le Kickstart)
        move.l  a1,a5                   ; Sauvegarder IORequest

        ; Lire le programme depuis la disquette
        move.w  #TD_READ,IO_COMMAND(a5)
        move.l  #LOAD_SIZE,IO_LENGTH(a5)
        move.l  #LOAD_ADDR,IO_DATA(a5)
        move.l  #LOAD_OFFSET,IO_OFFSET(a5)
        move.l  a5,a1
        jsr     _LVODoIO(a6)

        ; Vérifier les erreurs
        tst.b   IO_ERROR(a5)
        bne.s   .error

        ; Éteindre le moteur du lecteur
        move.w  #TD_MOTOR,IO_COMMAND(a5)
        clr.l   IO_LENGTH(a5)           ; 0 = éteindre le moteur
        move.l  a5,a1
        jsr     _LVODoIO(a6)

        ; Restaurer les registres
        movem.l (sp)+,d0-d7/a0-a6

        ; Sauter au programme chargé
        lea     LOAD_ADDR,a0
        jmp     (a0)

.error:
        ; En cas d'erreur, restaurer et retourner au Kickstart
        movem.l (sp)+,d0-d7/a0-a6
        moveq   #-1,d0                  ; Code d'erreur
        rts

; -----------------------------------------------------------------------------
; Padding pour remplir exactement 1024 octets
; -----------------------------------------------------------------------------
        CNOP    0,2
PaddingStart:
        dcb.b   1024-PaddingStart,0

        END
