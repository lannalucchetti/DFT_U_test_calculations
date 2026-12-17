import ase
from flask import Flask
from ase.db import connect
from ase.io import write

# Connect to the ASE SQLite database
db = connect("/home/lanna/PycharmProjects/DFT_U_test_calculations/FePcNR.db")

# Option A: Export all systems into a single multi-frame .xyz file
all_atoms = [row.toatoms() for row in db.select()]
write("all_structures.xyz", all_atoms, format="xyz")

# Option B: Export each system to its own .xyz file
for row in db.select():
    atoms = row.toatoms()

    # Build a filename using custom key-value pairs if present, falling back to row.id
    label = row.get("structure_str", f"id_{row.id}")
    filename = f"{row.id}_{label}.xyz"

    # Standard .xyz format writes: natoms, comment line, and [Symbol, X, Y, Z]
    write(filename, atoms, format="xyz")

from ase.db import connect

db_files = [
    "/home/lanna/PycharmProjects/DFT_U_test_calculations/FePcNR.db",
    "/home/lanna/PycharmProjects/DFT_U_test_calculations/second_file.db",  # Update path to your second .db file
]

for db_path in db_files:
    db = connect(db_path)
    db_name = db_path.split("/")[-1]
    print(f"=== {db_name} ===")

    for row in db.select():
        atoms = row.toatoms()
        label = row.get("structure_str", f"id_{row.id}")

        # Extract [a, b, c, alpha, beta, gamma]
        a, b, c, alpha, beta, gamma = atoms.cell.cellpar()

        print(
            f"ID {row.id} ({label}): "
            f"a = {a:.6f} Å, b = {b:.6f} Å, c = {c:.6f} Å | "
            f"alpha = {alpha:.4f}°, beta = {beta:.4f}°, gamma = {gamma:.4f}°"
        )