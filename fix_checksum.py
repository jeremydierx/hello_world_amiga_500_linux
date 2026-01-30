#!/usr/bin/env python3
"""
Calcule et corrige le checksum du bootblock Amiga.
Le checksum est à l'offset 4 et doit être tel que la somme
de tous les mots longs (32 bits) du bootblock soit égale à 0.
"""

import sys

def calculate_checksum(data):
    """Calcule le checksum du bootblock Amiga."""
    checksum = 0
    # Parcourir le bootblock par mots longs (4 octets)
    for i in range(0, 1024, 4):
        if i == 4:
            # Ignorer l'emplacement du checksum lui-même
            continue
        word = int.from_bytes(data[i:i+4], byteorder='big')
        checksum += word
        # Gestion du carry (addition modulo 2^32 avec carry)
        if checksum > 0xFFFFFFFF:
            checksum = (checksum & 0xFFFFFFFF) + 1
    
    # Le checksum final est le complément
    checksum = (~checksum) & 0xFFFFFFFF
    return checksum

def main():
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} <fichier.adf>")
        sys.exit(1)
    
    adf_file = sys.argv[1]
    
    # Lire le fichier ADF
    with open(adf_file, 'rb') as f:
        data = bytearray(f.read())
    
    # Calculer le checksum
    checksum = calculate_checksum(data[:1024])
    
    # Écrire le checksum à l'offset 4
    data[4:8] = checksum.to_bytes(4, byteorder='big')
    
    # Réécrire le fichier
    with open(adf_file, 'wb') as f:
        f.write(data)
    
    print(f"Checksum calculé et écrit: 0x{checksum:08X}")

if __name__ == "__main__":
    main()
