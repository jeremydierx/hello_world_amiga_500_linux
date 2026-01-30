# Cross-compilation Amiga 500 sous Arch Linux

Ce document décrit la mise en place d'un environnement de développement pour cross-compiler des programmes en assembleur Motorola 68000 destinés à l'Amiga 500, depuis Arch Linux.

[Voir l'article complet sur mon blog](https://blog.code-alchimie.fr/30/01/2026/developper_un_hello_world_bootable_pour_amiga_500_sous_linux/)

## Prérequis

- Arch Linux (ou dérivé)
- Un helper AUR (`yay`, `paru`, etc.)
- `pipx` pour les outils Python

## Outils nécessaires

| Outil | Description | Version testée |
|-------|-------------|----------------|
| vasm | Assembleur Motorola 68000 | 2.0d |
| fs-uae | Émulateur Amiga | - |
| python3 | Pour le script de calcul du checksum | 3.x |

## Installation

### 1. Assembleur et linker (via AUR)

```bash
# Installer vasm (assembleur 68000)
yay -S vasm
```

Vérification :

```bash
vasmm68k_mot -v
vlink -v
```

### 2. Émulateur Amiga

```bash
sudo pacman -S fs-uae fs-uae-launcher
```

## Vérification de l'installation

Une fois tous les outils installés, vous devriez obtenir :

```
$ vasmm68k_mot -v
vasm 2.0d (c) in 2002-2025 Volker Barthelmann
vasm M68k/CPU32/ColdFire cpu backend 2.8 (c) 2002-2025 Frank Wille
vasm motorola syntax module 3.19d (c) 2002-2025 Frank Wille

$ python3 --version
Python 3.x

$ fs-uae --version
FS-UAE ...
```

✓ La chaîne de cross-compilation est prête.

## Programme Hello World (version bootable graphique)

### Structure du projet

```
helloworld/
├── hello.s          # Code source assembleur 68000 (affichage graphique)
├── bootblock.s      # Code du bootblock (chargement au démarrage)
├── Makefile         # Automatisation de la compilation
├── fix_checksum.py  # Script de calcul du checksum bootblock
└── readme.md        # Cette documentation
```

### Fonctionnalités

- Boot automatique depuis la disquette (pas besoin d'AmigaOS)
- Affichage graphique "Hello, World!" au centre de l'écran
- Texte blanc sur fond noir
- Programmation directe du hardware Amiga (bare metal)

### Architecture du programme

#### Bootblock (`bootblock.s`)

Le bootblock est chargé automatiquement par le Kickstart au démarrage. Il :

1. Lit le programme principal depuis la disquette via `trackdisk.device`
2. Le charge en mémoire à l'adresse `$20000`
3. Saute à cette adresse pour exécuter le programme

#### Programme principal (`hello.s`)

Le programme configure directement les registres hardware de l'Amiga :

| Composant | Registres | Description |
|-----------|-----------|-------------|
| Display | DIWSTRT, DIWSTOP | Fenêtre d'affichage PAL 320x256 |
| Bitplane | BPLCON0, BPL1PTH/L | 1 bitplane (2 couleurs) |
| Copper | COP1LCH/L | Liste Copper pour les couleurs |
| Couleurs | COLOR00, COLOR01 | Blanc ($FFF) et Noir ($000) |

Le programme inclut une police bitmap 8x8 (ASCII 32-126) pour le rendu du texte.

### Compilation

```bash
# Compiler et créer l'ADF bootable
make

# Lancer dans fs-uae
make run

# Nettoyer les fichiers générés
make clean
```

### Fichiers générés

| Fichier | Description |
|---------|-------------|
| `bootblock.bin` | Bootblock binaire (1024 octets) |
| `hello.bin` | Programme principal binaire (~11 Ko) |
| `hello.adf` | Disquette Amiga bootable (880 Ko) |

### Exécution

Le programme se lance automatiquement au boot :

1. Insérer la disquette `hello.adf` dans DF0:
2. Allumer/redémarrer l'Amiga
3. "Hello, World!" s'affiche au centre de l'écran (noir sur blanc)

⚠️ fs-uae nécessite une ROM Kickstart 1.3 pour l'émulation A500.

## Workflow de développement

1. Écrire le code assembleur 68000 (fichier `.s`)
2. Assembler avec `vasmm68k_mot` en binaire brut
3. Créer un fichier ADF bootable avec `dd`
4. Calculer le checksum du bootblock avec `fix_checksum.py`
5. Tester avec `fs-uae`
6. Transférer le fichier ADF sur un vrai Amiga 500

## Ressources

- [vasm Documentation](http://sun.hasenbraten.de/vasm/)
- [FS-UAE](https://fs-uae.net/)
- [Amiga Hardware Reference Manual](http://amigadev.elowar.com/)
