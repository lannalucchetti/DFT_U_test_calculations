from pathlib import Path
from ase.io import read, write

elements = [
    "Ag", "Co", "Cr", "Cu", "Fe", "Ir", "Mn", "Mo", "Ni", "Os",
    "Pd", "Pt", "Re", "Rh", "Ru", "Tc", "V", "W", "Zn",
]

# Output directory for the centered XYZ files
output_dir = Path("centered_xyz_box")
output_dir.mkdir(parents=True, exist_ok=True)

# Unit cell dimensions in Angstroms (a, b, c)
cell_dims = [22.0, 22.0, 12.0]

for el in elements:
    el_dir = Path(el)

    if not el_dir.is_dir():
        print(f"[SKIP] Directory not found: {el_dir}")
        continue

    # Find the .xyz file inside the directory (takes the first match)
    # xyz_files = sorted(el_dir.glob("*.xyz"))
    # if not xyz_files:
    #     print(f"[SKIP] No .xyz file found in: {el_dir}")
    #     continue

    #input_xyz = xyz_files[0]
    #atoms = read(input_xyz)

    # Find all .xyz files inside the directory
    xyz_files = sorted(el_dir.glob("*.xyz"))
    if not xyz_files:
        print(f"[SKIP] No .xyz file found in: {el_dir}")
        continue
    for input_xyz in xyz_files:
        atoms = read(input_xyz)


    # Set orthorhombic cell and center all atoms inside it
        atoms.set_cell(cell_dims)
        atoms.center()
        atoms.set_pbc(True)  # Optional: mark periodic boundary conditions

    # Export to the new directory as e.g. AgPc.xyz
    #output_xyz = output_dir / f"{el}Pc.xyz"
        output_xyz = output_dir / input_xyz.name
        write(output_xyz, atoms)
        print(f"[OK] {input_xyz} -> {output_xyz} (nat={len(atoms)})")

print(f"\nDone. Centered files saved to: {output_dir.resolve()}")