# =============================================================================
# Makefile pour cross-compilation Amiga 500 - Version bootable
# =============================================================================

# Outils
ASM = vasmm68k_mot

# Fichiers
SOURCE = hello.s
BOOTBLOCK_SRC = bootblock.s
BOOTBLOCK_BIN = bootblock.bin
PROGRAM_BIN = hello.bin
ADF = hello.adf

# =============================================================================
# Cibles
# =============================================================================

.PHONY: all clean run

# Cible par défaut : créer l'ADF bootable
all: $(ADF)

# Assembler le programme principal en binaire brut
$(PROGRAM_BIN): $(SOURCE)
	$(ASM) -Fbin -m68000 -nosym -quiet -o $@ $<

# Assembler le bootblock
$(BOOTBLOCK_BIN): $(BOOTBLOCK_SRC)
	$(ASM) -Fbin -m68000 -nosym -quiet -o $@ $<

# Créer le fichier ADF bootable
$(ADF): $(BOOTBLOCK_BIN) $(PROGRAM_BIN)
	@echo "Création de l'ADF bootable..."
	# Créer un fichier ADF vide (880 Ko)
	dd if=/dev/zero of=$(ADF) bs=512 count=1760 2>/dev/null
	# Écrire le bootblock (premiers 1024 octets)
	dd if=$(BOOTBLOCK_BIN) of=$(ADF) bs=512 count=2 conv=notrunc 2>/dev/null
	# Écrire le programme après le bootblock (à partir de l'offset 1024)
	dd if=$(PROGRAM_BIN) of=$(ADF) bs=512 seek=2 conv=notrunc 2>/dev/null
	# Calculer et écrire le checksum du bootblock
	python3 fix_checksum.py $(ADF)
	@echo "ADF bootable créé: $(ADF)"

# Lancer dans l'émulateur fs-uae
run: $(ADF)
#	fs-uae --amiga-model=A500 --floppy-drive-0=$(ADF)
	fs-uae \
    --amiga_model=A500 \
    --floppy_drive_0=$(ADF) \
    --window_width=1170 \
    --window_height=900 \
    --window_resizable=1 \
    --keep_aspect=1

# Nettoyer les fichiers générés
clean:
	rm -f $(ADF) $(BOOTBLOCK_BIN) $(PROGRAM_BIN)
