#!/bin/bash
#SBATCH --job-name=qe-test-VPc
#SBATCH --output=test_VPc_%j.out
#SBATCH --error=test_VPc_%j.err
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=32
#SBATCH --ntasks-per-core=1
#SBATCH --mem-per-cpu=3000M
#SBATCH --account=lu_hpc_latvijas-1-17
#SBATCH --partition=power

set -euo pipefail
module load singularity

# Verify allocated CPUs match requested MPI ranks
cpu_list=$(awk '/^Cpus_allowed_list:/ {print $2}' /proc/self/status)
cpu_count=$(awk -v list="$cpu_list" 'BEGIN {
    n = split(list, ranges, ",")
    for (i = 1; i <= n; i++) {
        fields = split(ranges[i], ends, "-")
        count += (fields == 2 ? ends[2] - ends[1] + 1 : 1)
    }
    print count
}')
if (( cpu_count < SLURM_NTASKS )); then
    printf 'Batch shell has %s CPUs for %s MPI ranks. Stopping.\n' "$cpu_count" "$SLURM_NTASKS" >&2
    exit 1
fi

export SINGULARITYENV_OMP_NUM_THREADS=1
export SINGULARITYENV_OMP_PROC_BIND=false
export SINGULARITYENV_OPENBLAS_NUM_THREADS=1
export SINGULARITYENV_MKL_NUM_THREADS=1

el="V"
job_dir="$SLURM_SUBMIT_DIR"
run_dir="$job_dir/${el}Pc"
container="/home/BioPhoT-DB/CONTAINERS/QE/qe_7.6_2026.12_cpu_x8664_ollosc.sif"
pseudo_base="/home/BioPhoT-DB/Hubbard/pseudos"

if [[ ! -d "$run_dir" ]]; then
    printf 'Directory %s not found.\n' "$run_dir" >&2
    exit 1
fi

# 1. Run SCF calculation (pw.x)
printf 'Starting pw.x for %sPc at %s\n' "$el" "$(date)"
singularity exec \
    --bind "$job_dir:$job_dir,$pseudo_base:$pseudo_base" \
    --pwd "$run_dir" \
    "$container" \
    mpirun --mca plm isolated --bind-to none -np "$SLURM_NTASKS" \
    pw.x -nk 4 -in "$el.scf.in" > "$run_dir/$el.scf.out" 2> "$run_dir/$el.scf.err"

if ! (grep -q 'convergence has been achieved' "$run_dir/$el.scf.out" && grep -q 'JOB DONE' "$run_dir/$el.scf.out"); then
    printf 'SCF failed or did not converge for %sPc\n' "$el" >&2
    exit 1
fi
printf 'pw.x finished successfully at %s\n' "$(date)"

# 2. Run Hubbard U linear-response calculation (hp.x)
printf 'Starting hp.x for %sPc at %s\n' "$el" "$(date)"
singularity exec \
    --bind "$job_dir:$job_dir,$pseudo_base:$pseudo_base" \
    --pwd "$run_dir" \
    "$container" \
    mpirun --mca plm isolated --bind-to none -np "$SLURM_NTASKS" \
    hp.x -nk 4 -in "$el.hp.in" > "$run_dir/$el.hp.out" 2> "$run_dir/$el.hp.err"

if ! grep -q 'JOB DONE' "$run_dir/$el.hp.out"; then
    printf 'HP calculation failed for %sPc\n' "$el" >&2
    exit 1
fi
printf 'hp.x finished successfully at %s\n' "$(date)"

# Clean up heavy wavefunction scratch files after hp.x finishes
rm -rf -- "$run_dir/out"
