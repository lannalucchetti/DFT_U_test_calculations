from pathlib import Path
from ase.io import read, write

input_xyz = Path("VPc.xyz")

# Output directory for the box-size convergence XYZ files
output_dir = Path("./")
output_dir.mkdir(parents=True, exist_ok=True)

# Read the base structure once
base_atoms = read(input_xyz)
stem = input_xyz.stem  # e.g., "VPc"

# Step down from [26, 26, 16] to [16, 16, 6] (change step to 2.0 if you want fewer files)
step = 1.0
n_steps = int((26.0 - 16.0) / step)

for i in range(n_steps + 1):
    a = 26.0 - i * step
    b = 26.0 - i * step
    c = 16.0 - i * step

    # Copy so each iteration starts fresh from the original coordinates
    atoms = base_atoms.copy()
    atoms.set_cell([a, b, c])
    atoms.center()
    atoms.set_pbc(True)

    output_xyz = output_dir / f"{stem}_{int(a)}x{int(b)}x{int(c)}.xyz"
    write(output_xyz, atoms)
    print(f"[OK] {output_xyz} (cell=[{a}, {b}, {c}], nat={len(atoms)})")

print(f"\nDone. {n_steps + 1} files saved to: {output_dir.resolve()}")