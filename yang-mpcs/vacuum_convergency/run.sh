#!/bin/bash

# Match only directories following the VPc_<a>x<b>x<c> pattern
shopt -s nullglob
dirs=(VPc_*x*x*/)
shopt -u nullglob

if (( ${#dirs[@]} == 0 )); then
    echo "ERROR: No VPc_*x*x*/ directories found in $(pwd)" >&2
    exit 1
fi

for dir in "${dirs[@]}"; do
    d="${dir%/}"

    # Verify the input file exists before submitting
    if [[ ! -f "$d/$d.in" ]]; then
        echo "[SKIP] Missing input file: $d/$d.in"
        continue
    fi

    # Write a standalone SLURM script inside each directory
    cat > "$d/run.sh" << EOF
#!/bin/bash
#SBATCH --job-name=qe-mpcs-hp
#SBATCH --output=%x_%A_%a.out
#SBATCH --error=%x_%A_%a.err
#SBATCH --time=72:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=32
#SBATCH --ntasks-per-core=1
#SBATCH --mem-per-cpu=2600M
#SBATCH --account=lu_hpc_latvijas-1-17
#SBATCH --partition=power

module load gcc/gcc-11.2.0 fftw/3.3.8

mpirun -np "$SLURM_NTASKS" /home/lu_hpc_100984/qe-7.4.1/bin/pw.x < $d/$d.in > $d/$d.out


EOF

sbatch "$d/run.sh"

done
